defmodule NovelApplication.AuthoringAgent do
  @moduledoc """
  统一单主 Agent 运行时（Codex-isomorphic 原生循环）。

  每轮对话启动一个受 `NovelApplication.AgentRunSupervisor` 监督的 GenServer：
  1. 从 `SessionHistory` 加载会话级 canonical 历史 + 最小可信底座 + 本轮作者原话；
  2. 按真实模型反馈继续派发受监督、与本运行链接的 Provider Task，控制进程不等待 I/O；
  3. 原生执行模型返回的 tool_calls（只读探索 / 暂定提案 / 向作者提问）；
  4. 实时通过 `AgentEventRegistry` 推送 `%AgentEvent{}` 与 `agent_run_state`；
  5. 在真实输入、闭合工具交换、等待作者及终态边界提交事实；提交后广播。
  """

  use GenServer, restart: :temporary

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.{CancellationToken, Execution, InferenceParams}
  alias NovelApplication.AuthorVisible.Presenter
  alias NovelApplication.{AgentTools, SessionHistory, WorkSessionService, WorkDecisionBatch}
  alias NovelCommon.Contracts.AgentEvent
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.ToolCalls
  alias NovelFoundation.ID
  alias NovelPersistence.InteractionRepo

  alias NovelApplication.{
    LaterQuestion,
    DraftDiscussion,
    DecisionDependencies,
    QuestionWait,
    QuestionReview
  }

  @defer NovelDomain.WorkDecision.defer_operation()
  @inquire LaterQuestion.inquiry()
  @decision_review NovelDomain.WorkDecision.review_reason()
  @awaiting_author_timeout_ms 30 * 60 * 1_000

  defstruct [
    :run_id,
    :work_id,
    :session_id,
    :turn_id,
    :goal_text,
    :goal_source_ref,
    :creation_target,
    :execution,
    :waiting,
    :wait_timer,
    :inquiry,
    :question_review,
    :discussion_scope,
    :collecting_questions,
    :draft_review,
    :preview_only,
    :operation_kind,
    :operation_result,
    decision_checks: %{},
    skipped_questions: %{},
    answer_refs: [],
    goal_version: 1,
    open_questions: [],
    status: "running",
    phase: "thinking",
    tool_called: false,
    event_seq: 0,
    state_sequence: 0,
    events: []
  ]

  # ── Public API ────────────────────────────────────────────────

  @doc "订阅指定作品的实时运行事件与已提交事实变化（`:agent_event` / `:agent_run_state` / `:turn_result` / `:session_facts_changed`）。"
  @spec subscribe(String.t()) :: {:ok, pid()} | {:error, term()}
  def subscribe(work_id) when is_binary(work_id) do
    Registry.register(NovelApplication.AgentEventRegistry, {:workspace, work_id}, [])
  end

  @doc "发起新一轮主 Agent 创作对话。"
  @spec start_turn(map()) :: {:ok, map()} | {:error, term()}
  def start_turn(params) when is_map(params) do
    work_id = field(params, :work_id)
    text = to_string(field(params, :text) || "")
    turn_id = field(params, :turn_id) || ID.unique("turn")

    with true <- (is_binary(work_id) and work_id != "") || {:error, :work_id_required},
         true <- String.trim(text) != "" || {:error, :empty_message},
         {:ok, session_id} <- resolve_session_id(work_id, field(params, :session_id)) do
      start_author_turn(
        work_id,
        session_id,
        turn_id,
        text,
        DraftDiscussion.submission(field(params, :draft_review)),
        nil
      )
    end
  end

  @doc "Receive an actual validated author adoption action requiring a new dialogue, not another write."
  def start_adoption_discussion(work_id, session_id, turn_id, %{"work_id" => work_id} = source) do
    with true <-
           (is_binary(turn_id) and Regex.match?(~r/^[A-Za-z0-9_-]{1,128}$/, turn_id)) ||
             {:error, :invalid_submission_id},
         {:ok, session_id} <- resolve_session_id(work_id, session_id) do
      # This is the visible action label, not a fabricated free-text instruction.
      label =
        cond do
          is_map(source["author_edit"]) ->
            "带着修改讨论"

          source["action_type"] == "discuss_candidate" ->
            "重新讨论"

          source["reason"] in ["formal_context_basis_changed", "formal_context_basis_unknown"] ->
            "重新讨论"

          true ->
            "采纳"
        end

      text = "【候选操作】#{label}：" <> source["title"]
      submission = %{"kind" => "adoption_reconsideration", "source" => source}
      start_author_turn(work_id, session_id, turn_id, text, submission, source)
    end
  end

  defp start_author_turn(work_id, session_id, turn_id, text, submission, action_context) do
    submit_author({work_id, session_id}, turn_id, nil, text, submission, fn ->
      run_id = ID.unique("run")

      init_args = %{
        run_id: run_id,
        work_id: work_id,
        session_id: session_id,
        turn_id: turn_id,
        text: text,
        submission: submission,
        action_context: action_context
      }

      with {:ok, review} <- DraftDiscussion.bind(work_id, submission),
           {:ok, _pid, state} <- start_owner(Map.put(init_args, :draft_review, review)) do
        {:ok, %{run_id: run_id, turn_id: turn_id, session_id: session_id, agent_run_state: state}}
      end
    end)
  end

  @doc "Start a count-only session operation using the same exclusive owner as authoring."
  def start_compaction(work_id, session_id) do
    with {:ok, session_id} <- resolve_session_id(work_id, session_id),
         operation_id = ID.unique("compact"),
         {:ok, pid, state} <-
           start_owner(%{
             run_id: operation_id,
             work_id: work_id,
             session_id: session_id,
             operation_kind: :compaction
           }) do
      {:ok, %{operation_id: operation_id, pid: pid, state: state}}
    end
  end

  defp start_owner(args) do
    case DynamicSupervisor.start_child(NovelApplication.AgentRunSupervisor, {__MODULE__, args}) do
      {:ok, pid} -> {:ok, pid, GenServer.call(pid, :begin)}
      {:error, {:already_started, _pid}} -> {:error, :session_busy}
      {:error, reason} -> {:error, reason}
    end
  end

  def skip_question(run_id, action, scope),
    do: command(run_id, scope, {:skip_question, action}, 30_000)

  @doc "回复当前 Run 已真实交付、尚未关闭的问题。"
  def answer_question(run_id, answer, scope) when is_binary(run_id) and is_map(answer) do
    turn_id = field(answer, :turn_id) || ID.unique("turn")
    answer = Map.put(answer, :turn_id, turn_id)

    submit_author(scope, turn_id, run_id, answer_text(answer), answer_submission(answer), fn ->
      command(run_id, scope, {:answer_question, answer}, 30_000)
    end)
  end

  @doc "向运行中的 Agent 注入作者补充引导。"
  def steer(run_id, text, opts, scope) when is_binary(run_id) and is_binary(text) do
    if String.trim(text) == "" do
      {:error, :steer_requires_text}
    else
      turn_id = field(opts, :turn_id) || ID.unique("turn")
      opts = Map.put(opts, :turn_id, turn_id)

      submit_author(scope, turn_id, run_id, text, steer_submission(opts), fn ->
        command(run_id, scope, {:steer, text, opts}, 10_000)
      end)
    end
  end

  @doc "按作者点击接回停在问答处的目标。运行仍在时，只允许重新核对已经变动的依据。"
  def resume_questions(prior, {work, session} = scope) when is_binary(prior) do
    case runtime_owner(scope) do
      nil ->
        with {:ok, _pid, view} <-
               start_owner(%{
                 work_id: work,
                 session_id: session,
                 run_id: ID.unique("run"),
                 resume_from: prior
               }) do
          {:ok, view}
        end

      {pid, ^prior} ->
        call_owner(pid, :recheck_questions, 30_000)

      _ ->
        {:error, :question_changed}
    end
  end

  @doc "接受取消意图，不把接收命令冒充已经退出。"
  def cancel(run_id, scope) when is_binary(run_id),
    do: command(run_id, scope, :cancel, 10_000)

  @doc "唯一会话所有者；以现 Registry 注册事实确定身份，不扫描运行列表。"
  def runtime_owner({work_id, session_id} = scope)
      when is_binary(work_id) and is_binary(session_id) do
    case Registry.lookup(NovelApplication.AgentRunRegistry, scope) do
      [{pid, run_id}] -> if Process.alive?(pid), do: {pid, run_id}
      [] -> nil
    end
  end

  @doc "对已定位的所有者，在同一处理边界读取状态与已发生的有序活动。"
  def runtime_snapshot(pid) when is_pid(pid), do: call_owner(pid, :runtime_snapshot, 2_000)

  # ── GenServer Lifecycle ───────────────────────────────────────

  def start_link(init_args) do
    via =
      {:via, Registry,
       {NovelApplication.AgentRunRegistry, {init_args.work_id, init_args.session_id},
        init_args.run_id}}

    GenServer.start_link(__MODULE__, init_args, name: via)
  end

  @impl true
  def init(args) do
    Process.flag(:trap_exit, true)

    case build_initial_state(args) do
      {:ok, state} -> {:ok, state}
      {:error, reason} -> {:stop, reason}
    end
  end

  @impl true
  def handle_call(:begin, _from, %{status: "awaiting_author"} = state) do
    {:noreply, waiting} = continue_run({:awaiting_author, state})
    {:reply, run_state_dto(waiting), waiting}
  end

  def handle_call(:begin, _from, state) do
    send(self(), :execute_step)
    {:reply, run_state_dto(state), state}
  end

  def handle_call(:recheck_questions, _from, %{status: "awaiting_author"} = state) do
    with {:ok, %{changed: true} = source} <-
           NovelPersistence.WorkSessionRepo.question_wait(
             state.work_id,
             state.session_id,
             state.run_id
           ),
         {:ok, next} <- resume_wait(state, source, []) do
      send(self(), :execute_step)
      {:reply, {:ok, run_state_dto(next)}, next}
    else
      _ -> {:reply, {:error, :question_changed}, state}
    end
  end

  def handle_call(:recheck_questions, _from, state),
    do: {:reply, {:error, :question_changed}, state}

  def handle_call(:runtime_snapshot, _from, state) do
    events = state.events |> Enum.reverse() |> Enum.map(&serialize_event(&1, state))
    {:reply, %{state: run_state_dto(state), events: events}, state}
  end

  # Preparation facts and selected checkpoints share the owner mailbox,
  # phase/worker admission and exact session-prefix commit boundary.
  def handle_call(
        {:commit_preparation_message, tail, %{role: role} = message},
        {pid, _},
        %{phase: "calling_model", execution: %{task: %Task{pid: pid}}} = state
      )
      when role in ["checkpoint", "scope_update"] do
    scope = Map.put(run_scope(state), :expected_sequence, tail)

    case SessionHistory.persist_messages(scope, [message], %{status: state.status}) do
      {:ok, 1} = result when role == "checkpoint" ->
        [block] = message.blocks

        payload = %{
          covered_counts: %{
            tool_exchanges: length(block.covers.call_ids),
            scope_updates: 0
          },
          sources: ["已查阅的创作资料"]
        }

        {:reply, result, emit_event(state, :checkpoint_created, "已整理较早的创作记录。", payload)}

      {:ok, 1} = result ->
        {:reply, result, state}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  def handle_call({:commit_preparation_message, _tail, _message}, _from, state),
    do: {:reply, {:error, :cancelled}, state}

  # Live author display consumes the same actually selected material.
  def handle_call(
        {:supplied_creation_target, target},
        {pid, _},
        %{phase: "calling_model", execution: %{task: %Task{pid: pid}}} = state
      ) do
    if state.creation_target == target do
      {:reply, :ok, state}
    else
      {:reply, :ok, broadcast_run_state(%{state | creation_target: target})}
    end
  end

  def handle_call({:supplied_creation_target, _}, _, state),
    do: {:reply, {:error, :cancelled}, state}

  def handle_call(:cancel, _from, %{phase: "cancelling"} = state),
    do: {:reply, {:ok, run_state_dto(state)}, state}

  def handle_call(:cancel, _from, %{execution: %{token: token}} = state) do
    :ok = CancellationToken.cancel(token, :author_cancelled)

    LogEmit.emit(:authoring_agent, :interrupt, :done, %{
      run_id: state.run_id,
      reason: "author_cancelled"
    })

    next = %{state | phase: "cancelling"}

    next =
      if state.operation_kind == :compaction,
        do: next,
        else: emit_event(next, :interrupt_requested, "正在停止本轮创作。", %{reason: "author_cancelled"})

    next = broadcast_run_state(next)

    {:reply, {:ok, run_state_dto(next)}, next}
  end

  def handle_call(:cancel, _from, state) do
    next = finalize_cancelled(state, :author_cancelled)
    {:stop, :normal, {:ok, run_state_dto(next)}, next}
  end

  def handle_call({:steer, _text, _opts}, _from, %{operation_kind: :compaction} = state),
    do: {:reply, {:error, :session_busy}, state}

  def handle_call({:steer, text, opts}, _from, %{status: status, phase: phase} = state)
      when status in ["running", "awaiting_author"] and phase != "cancelling" do
    turn_id = field(opts, :turn_id) || ID.unique("turn")

    # A new goal supersedes its unresolved questions, in the same author-input commit.
    case {field(opts, :expected_goal_version), submission_unused?(state, turn_id)} do
      {version, true} when version == state.goal_version ->
        resolutions = close_questions(state.open_questions, "superseded")

        next = %{
          state
          | goal_text: text,
            draft_review: nil,
            preview_only: false,
            discussion_scope: nil,
            decision_checks: %{},
            skipped_questions: %{},
            answer_refs: [],
            goal_source_ref: "author_input:#{turn_id}",
            creation_target: nil,
            goal_version: state.goal_version + 1,
            status: "running",
            open_questions: []
        }

        metadata = %{"submission" => steer_submission(opts)}

        case persist_author(
               next,
               [author_message(text, turn_id)],
               turn_id,
               text,
               resolutions,
               metadata
             ) do
          {:ok, _} ->
            next = next |> clear_wait() |> steer_execution()

            next =
              if status == "awaiting_author" do
                send(self(), :execute_step)
                emit_event(next, :run_resumed, "正在按你补充的要求继续创作。")
              else
                next
              end

            {:reply,
             {:ok,
              %{
                run_id: next.run_id,
                goal_version: next.goal_version,
                agent_run_state: run_state_dto(next)
              }}, next}

          {:error, reason} ->
            {:reply, {:error, reason}, state}
        end

      {_, false} ->
        {:reply, {:error, :submission_conflict}, state}

      _ ->
        {:reply, {:error, :goal_version_changed}, state}
    end
  end

  def handle_call({:steer, _text, _opts}, _from, state) do
    {:reply, {:error, :run_not_running}, state}
  end

  def handle_call({:skip_question, action}, _from, state) do
    with {:ok, next, moved, event} <- QuestionWait.skip(state, action),
         resolutions = close_questions(moved, "transferred"),
         messages = [event | question_resolution_messages(state, resolutions)],
         effects = question_resolution_interactions(state, resolutions),
         {:ok, _} <- persist_facts(next, messages, effects, wait_reason(next)) do
      next =
        if next.status == "running" do
          send(self(), :execute_step)
          clear_wait(next)
        else
          next
        end

      broadcast(state.work_id, {:session_facts_changed, state.session_id})
      next = broadcast_run_state(next)
      {:reply, {:ok, run_state_dto(next)}, next}
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  def handle_call({:answer_question, answer}, _from, %{status: status, phase: phase} = state)
      when status in ["running", "awaiting_author"] and phase != "cancelling" do
    turn_id = field(answer, :turn_id) || ID.unique("turn")

    with true <- submission_unused?(state, turn_id) || {:error, :submission_conflict},
         {:ok, question, action, text} <- question_answer(state, answer) do
      if action["response_kind"] == @inquire do
        inquire(state, question, answer, turn_id, text)
      else
        apply_answer(state, question, action, answer, turn_id, text)
      end
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  def handle_call({:answer_question, _answer}, _from, state) do
    {:reply, {:error, :question_changed}, state}
  end

  # 追问只临时收窄工具，保留原题、原目标和未回答的依赖。
  defp inquire(%{status: "awaiting_author"} = state, q, answer, turn_id, text) do
    ref = q["question_ref"]

    metadata = %{
      "submission" => answer_submission(answer),
      "inquiry_about" => ref,
      "answer_scope" => NovelApplication.AuthorInput.goal_only()
    }

    messages = [author_message(text, turn_id), LaterQuestion.scope(state.work_id, q)]
    target = %{state | status: "running", phase: "thinking", inquiry: ref, wait_timer: nil}

    case persist_author(target, messages, turn_id, text, [], metadata) do
      {:ok, _} ->
        if state.wait_timer, do: Process.cancel_timer(elem(state.wait_timer, 0))
        send(self(), :execute_step)
        {:reply, {:ok, answer_receipt(target)}, broadcast_run_state(target)}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  defp inquire(state, _, _, _, _), do: {:reply, {:error, :question_changed}, state}

  defp apply_answer(state, question, action, answer, turn_id, text) do
    ref = question["question_ref"]

    defer? = action["response_kind"] == @defer

    resolution =
      if(defer?,
        do: question_resolution(question, "closed", "deferred"),
        else: question_resolution(question, "answered", "answered")
      )
      |> Map.merge(%{
        "submission_id" => turn_id,
        "action_id" => action["action_id"],
        "response_kind" => action["response_kind"],
        "candidate_ref" => action["candidate_ref"]
      })

    next = %{
      state
      | collecting_questions: false,
        preview_only: state.preview_only || LaterQuestion.preview?(action),
        decision_checks: DecisionDependencies.answer(state, question),
        answer_refs:
          if(defer? || question["answer_scope"],
            do: state.answer_refs,
            else: [turn_id | state.answer_refs]
          ),
        open_questions: Enum.reject(state.open_questions, &(&1["question_ref"] == ref))
    }

    metadata = %{
      "author_question_ref" => ref,
      "action_id" => action["action_id"],
      "candidate_ref" => action["candidate_ref"],
      "submission_id" => turn_id,
      "submission" => answer_submission(answer)
    }

    metadata = Map.merge(metadata, Map.take(question, ["answer_scope"]))

    metadata =
      if answer_text(answer) != text,
        do: Map.put(metadata, "submitted_text", answer_text(answer)),
        else: metadata

    messages =
      [author_message(text, turn_id)] ++
        LaterQuestion.continuation(question, action, state)

    if (defer? and next.open_questions == []) or
         (next.status == "awaiting_author" and pending_wait_refs(next) == [] and
            next.waiting["after_answer"] == "finish" and next.open_questions == []) do
      effects =
        [author_interaction(next, turn_id, text, metadata)] ++
          question_resolution_interactions(next, [resolution])

      finished =
        finish_questions(
          next,
          defer?,
          messages ++ question_resolution_messages(next, [resolution]),
          effects
        )

      if finished.status == "completed" do
        if defer?, do: broadcast(state.work_id, {:work_decisions_changed, state.work_id})
        {:stop, :normal, {:ok, answer_receipt(finished)}, finished}
      else
        {:stop, :normal, {:error, :persistence_failed}, finished}
      end
    else
      review = QuestionReview.start(next, action, turn_id)

      resume? =
        next.status == "awaiting_author" and (pending_wait_refs(next) == [] or not is_nil(review))

      target =
        if resume?,
          do: %{next | status: "running", phase: "thinking", question_review: review},
          else: next

      case persist_author(target, messages, turn_id, text, [resolution], metadata) do
        {:ok, _} ->
          if defer? || question["later_ref"],
            do: broadcast(state.work_id, {:work_decisions_changed, state.work_id})

          next =
            cond do
              resume? ->
                send(self(), :execute_step)

                if(review, do: stop_wait_timer(target), else: answered_wait(target))
                |> emit_event(:run_resumed, "已收到答复。")
                |> broadcast_run_state()

              target.status == "awaiting_author" ->
                broadcast_run_state(target)

              true ->
                # New author input invalidates an in-flight unaccepted response,
                # but does not change the goal or invalidate its other questions.
                steer_execution(target)
            end

          {:reply, {:ok, answer_receipt(next)}, next}

        {:error, reason} ->
          {:reply, {:error, reason}, state}
      end
    end
  end

  defp finish_questions(next, defer?, messages, effects) do
    # 只收集回答或作者明确搁置时直接提交，不再让模型为本题推理。
    receipt_text = if defer?, do: "这件事已放到「稍后决定」，随时可以再议。", else: "已记录你的答复，本轮讨论已结束。"

    result =
      build_turn_result(next, %{
        status: "completed",
        phase: "completed",
        assistant_text: receipt_text,
        runtime_live: false
      })

    persist_transition(
      next,
      result,
      messages,
      :run_completed,
      receipt_text,
      if(defer?,
        do: :author_question_deferred,
        else: {:author_answers_recorded, next.waiting}
      ),
      [],
      effects
    )
  end

  defp review_questions(state, request, calls, message) do
    case QuestionReview.assess(state.question_review, request, calls) do
      {:correct, review, results} ->
        retry = %{state | question_review: review}

        case persist_facts(retry, [message, results], []) do
          {:ok, _} -> {:continue, broadcast_run_state(%{retry | phase: "thinking"})}
          {:error, reason} -> {:done, persistence_failed(state, reason)}
        end

      {:ok, review, results} ->
        apply_review(state, review, message, results)
    end
  end

  defp apply_review(state, %{covered: covered, ready: ready, updates: updates}, message, results) do
    {done, remaining} = Enum.split_with(state.open_questions, &(&1["question_ref"] in covered))
    next = %{state | question_review: nil, open_questions: remaining}

    {next, ready, retired, renewed} =
      QuestionReview.renew(next, updates, ready, message.provider_call_ref)

    resolutions = close_questions(done, "covered") ++ close_questions(retired, "transferred")
    effects = question_resolution_interactions(next, resolutions)
    messages = [message, results] ++ question_resolution_messages(next, resolutions)
    finish? = state.waiting["after_answer"] == "finish"

    case pending_wait_refs(next) do
      [] when remaining == [] and finish? ->
        {:done, finish_questions(next, false, messages, effects)}

      [] ->
        next = answered_wait(next)

        case persist_facts(next, messages, effects) do
          {:ok, _} ->
            broadcast(next.work_id, {:session_facts_changed, next.session_id})
            {:continue, broadcast_run_state(next)}

          {:error, reason} ->
            {:done, persistence_failed(state, reason)}
        end

      refs ->
        wait_for_reply(
          next,
          QuestionWait.schedule(next, refs, ready),
          messages,
          question_results(next, renewed),
          effects
        )
    end
  end

  # Only the run owner receives control commands and adopts results.
  # The linked Task owns physical execution; its monitor is the exit authority.
  @impl true
  def handle_info(:execute_step, %{operation_kind: :compaction, execution: nil} = state) do
    scope = run_scope(state)

    {:noreply,
     start_task(state, "compacting", fn token ->
       SessionHistory.prepare_compaction(scope, AgentTools.specs(), token)
     end)}
  end

  def handle_info(:execute_step, %{status: "running", execution: nil} = state) do
    {:noreply, start_execution(state)}
  end

  def handle_info(:execute_step, state), do: {:noreply, state}

  def handle_info(
        {:provider_progress, pid, call_ref, delta},
        %{execution: %{task: %Task{pid: pid}}, phase: "calling_model"} = state
      ) do
    {:noreply,
     emit_event(state, :provider_progress, "正在生成回复", %{
       provider_call_ref: call_ref,
       delta: delta
     })}
  end

  # A previously dispatched chunk may arrive after the author interrupted its execution.
  def handle_info({:provider_progress, _pid, _call_ref, _delta}, state), do: {:noreply, state}

  def handle_info({ref, result}, %{execution: %{task: %Task{ref: ref}} = execution} = state) do
    {:noreply, %{state | execution: %{execution | result: result}}}
  end

  def handle_info(
        {:DOWN, ref, :process, pid, reason},
        %{execution: %{task: %Task{ref: ref, pid: pid}, token: token, result: result}} = state
      ) do
    GenServer.stop(token)
    next = %{state | execution: nil}

    cond do
      next.phase in ["cancelling", "steering"] ->
        next |> consume_execution(result) |> continue_run()

      reason == :normal and result != nil ->
        next |> consume_execution(result) |> continue_run()

      true ->
        {:stop, :normal, finalize_failed(next, {:execution_exit, reason})}
    end
  end

  # Task EXIT and DOWN refer to the same process. Only DOWN resolves execution.
  # The linked token is distinct: losing it while a request is live is a real failure.
  def handle_info({:EXIT, token, reason}, %{execution: %{token: token, task: task}} = state) do
    Task.shutdown(task, :brutal_kill)

    {:stop, :normal,
     finalize_failed(%{state | execution: nil}, {:cancellation_token_exit, reason})}
  end

  def handle_info({:EXIT, _pid, _reason}, state), do: {:noreply, state}

  def handle_info(
        {:author_wait_timeout, tag},
        %{status: "awaiting_author", wait_timer: {_, tag}} = state
      ) do
    {:stop, :normal, finalize_cancelled(state, :awaiting_author_timeout)}
  end

  def handle_info({:author_wait_timeout, _tag}, state), do: {:noreply, state}

  @impl true
  def terminate(_reason, %{execution: %{task: task, token: token}}) do
    CancellationToken.cancel(token, :owner_stopped)
    Task.shutdown(task, :brutal_kill)
    if Process.alive?(token), do: GenServer.stop(token)
    :ok
  end

  def terminate(_reason, _state), do: :ok

  defp continue_run({:continue, state}) do
    send(self(), :execute_step)
    {:noreply, state}
  end

  defp continue_run({:awaiting_author, state}) do
    NovelApplication.ReviewDispatch.waiting()
    tag = make_ref()
    timer = Process.send_after(self(), {:author_wait_timeout, tag}, @awaiting_author_timeout_ms)
    {:noreply, %{state | wait_timer: {timer, tag}}}
  end

  defp continue_run({:done, state}), do: {:stop, :normal, state}

  # ── Core Native Tool-Calling Loop ─────────────────────────────

  defp build_initial_state(%{operation_kind: :compaction} = args) do
    {:ok,
     %__MODULE__{
       run_id: args.run_id,
       work_id: args.work_id,
       session_id: args.session_id,
       operation_kind: :compaction,
       phase: "compacting"
     }
     |> broadcast_run_state()}
  end

  defp build_initial_state(%{resume_from: prior} = args) do
    with {:ok, source} <-
           NovelPersistence.WorkSessionRepo.question_wait(args.work_id, args.session_id, prior),
         {:ok, review} <- DraftDiscussion.bind(args.work_id, source.submission) do
      saved = source.checkpoint

      state = %__MODULE__{
        work_id: args.work_id,
        session_id: args.session_id,
        run_id: args.run_id,
        turn_id: source.segment.parent_turn_ref,
        goal_text: source.goal_text,
        goal_source_ref: saved["goal_source_ref"],
        goal_version: saved["goal_version"],
        draft_review: review,
        preview_only: saved["preview_only"],
        answer_refs: saved["answer_refs"],
        decision_checks: DecisionDependencies.restore(saved["checks"]),
        skipped_questions: saved["skipped"],
        tool_called: true
      }

      resume_wait(state, source, [{:take_over_questions, prior}])
    end
  end

  defp build_initial_state(args) do
    state = %__MODULE__{
      run_id: args.run_id,
      work_id: args.work_id,
      session_id: args.session_id,
      turn_id: args.turn_id,
      goal_text: args.text,
      draft_review: args.draft_review,
      preview_only: DraftDiscussion.consulting?(args.draft_review),
      goal_source_ref: "author_input:#{args.turn_id}"
    }

    messages =
      SessionHistory.minimal_base_messages(args.work_id, args.turn_id) ++
        DraftDiscussion.scope(args.work_id, args.draft_review) ++
        adoption_intent_messages(args) ++ [author_message(args.text, args.turn_id)]

    metadata = %{"submission" => args.submission}

    with {:ok, _} <- persist_author(state, messages, args.turn_id, args.text, [], metadata) do
      {:ok,
       state
       |> emit_event(:run_started, "正在根据你的要求开展本轮创作。")
       |> broadcast_run_state()}
    end
  end

  # 原记录只作为来源。只有新提交的实际问题和当前所有者可以收答复。
  defp resume_wait(state, source, effects) do
    prior = source.segment.run_id
    old = %{state | run_id: prior}
    open = Enum.filter(source.questions, &(&1["status"] == "open"))
    closed = close_questions(open, if(source.changed, do: "superseded", else: "transferred"))
    effects = effects ++ question_resolution_interactions(old, closed)
    history = question_resolution_messages(old, closed)

    if source.changed do
      next = %{
        state
        | open_questions: [],
          status: "running",
          phase: "thinking",
          decision_checks: %{},
          inquiry: nil
      }

      messages =
        history ++
          SessionHistory.minimal_base_messages(state.work_id, state.turn_id) ++
          [QuestionWait.transfer_message(next, prior, [])]

      with {:ok, _} <- persist_facts(next, messages, effects) do
        broadcast(state.work_id, {:session_facts_changed, state.session_id})
        {:ok, next |> clear_wait() |> broadcast_run_state()}
      end
    else
      {wait, renewed} = QuestionWait.reissue(source.checkpoint, source.questions, state.run_id)
      next = %{state | open_questions: renewed}
      messages = history ++ [QuestionWait.transfer_message(next, prior, renewed)]

      case pause_for_author(next, wait, messages, question_results(next, renewed), effects) do
        %{status: "awaiting_author"} = paused -> {:ok, paused}
        _ -> {:error, :question_changed}
      end
    end
  end

  defp adoption_intent_messages(%{action_context: nil}), do: []

  defp adoption_intent_messages(%{action_context: source} = args) do
    [
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            "work_id" => args.work_id,
            "turn_id" => args.turn_id,
            "context" => %{
              "author_adoption_intent" => source,
              "current_effect" => adoption_discussion_effect(source["reason"])
            }
          })
        ],
        %{
          source_refs: [%{ref: source["candidate_ref"]}, %{ref: source["source_interaction_ref"]}]
        }
      )
    ]
  end

  defp adoption_discussion_effect("prose_creation_target_occupied"),
    do: "所选候选拟创建的场已存在正式正文，原采纳未执行。按需读取原候选与当前正式章，协作处理采用意愿；不得重复创建或把待采纳稿当正式事实。"

  defp adoption_discussion_effect("prose_base_changed"),
    do:
      "原稿所依据的正文版本与当前章不匹配，作者要求重新讨论。按需用 read_prose_candidate 对照原稿、read_chapter 核对当前正式章。如要另拟可采纳方案，须基于当前正式章；修订原候选仍沿用旧版本。重议未授权写入。"

  defp adoption_discussion_effect("character_revision_target_changed"),
    do:
      "作者要求重新讨论原句。提案对应的人物档案版本已不匹配，原句未写入。按 candidate_ref 查阅原件，按原目标身份核对当前人物档案。保留作者原话，旧对照不能作为当前档案，讨论不授权写入。"

  defp adoption_discussion_effect(@decision_review),
    do:
      "这份稿件实际采用的取舍已调整或撤销。保留原稿，按 candidate_ref 查原稿和取材依据，通过 read_archive 的 decisions 对照当前有效项。结合作者意图讨论是否另拟，未执行采纳。"

  defp adoption_discussion_effect("work_profile_review_required"),
    do:
      "原作品概况或全书规划的版本已变化或无法核定，旧稿不能直接采纳。请从 read_archive 的 pending 读取原稿，对照 profile 当前概况讨论，未获得新的写入授权。"

  defp adoption_discussion_effect("setting_revision_target_changed"),
    do: "这份替换稿的目标已变化，未写入作品。按 candidate_ref 读取原件，核对当前有效规则，与作者讨论。旧稿保留，不能用旧目标覆盖新规则。"

  defp adoption_discussion_effect("setting_category_required"),
    do: "旧设定的入档类别未明确，未写入作品。按 candidate_ref 从 pending 读取原件，与作者厘清用途。保留原文和未定之处，只有明确提出新方案后才能由作者另行采纳。"

  defp adoption_discussion_effect("candidate_execution_unqualified"),
    do:
      "该人物或设定候选没有当前直接执行资格，作者要求重新讨论。用 read_archive 的 pending 和实际 candidate_ref 定点读取原件，按需求证当前正式事实；原候选不是正式文学依据，不自动采纳或舍弃，不把已成立事实重复物化为新决策。"

  defp adoption_discussion_effect("formal_context_basis_changed"),
    do:
      "候选提出时的正式作品事实与当前不同，changed_scopes 是应用能确认的变化范围，并非已发现文学冲突。按实际 candidate_ref 定点读取原候选，结合当前相关正式材料求证其采用意愿；原采纳未执行，不能只刷新依据或自动修改历史。"

  defp adoption_discussion_effect("formal_context_basis_unknown"),
    do: "缺少可核定的候选判断时正式事实依据，适用性未知，并不代表有冲突。定点读取真实原候选和当前相关正式作品材料，协作形成明确的当前方案；原采纳未执行。"

  defp adoption_discussion_effect("author_resolved_by_successor"),
    do:
      "作者希望重新讨论一个曾明确结束的事项。原候选并未采纳，历史关闭回执与已采纳方案保留。按实际类型读取原候选（正文使用 read_prose_candidate，人物/设定使用 read_archive pending），查证当前正式作品；若需改变作品，形成新的明确方案，不恢复原写入或自动修改历史。"

  defp start_execution(state) do
    owner = self()
    scope = run_scope(state)

    start_task(state, "calling_model", fn token ->
      messages = SessionHistory.load_messages(scope.work_id, scope.session_id)

      {tools, choice} =
        if state.question_review do
          QuestionReview.tools(state.question_review)
        else
          DecisionDependencies.tools(
            state,
            AgentTools.specs(state.draft_review)
          )
        end

      ir = SessionHistory.build_request_ir(scope, messages, tools, tool_choice: choice)

      call_provider(ir, scope, token, owner)
    end)
  end

  defp start_task(state, phase, fun) do
    NovelApplication.ReviewDispatch.foreground()
    {:ok, token} = CancellationToken.start_link(%{run_id: state.run_id})
    task = Task.Supervisor.async(NovelApplication.BackgroundTaskSupervisor, fn -> fun.(token) end)

    %{state | execution: %{task: task, token: token, result: nil}, phase: phase}
    |> broadcast_run_state()
  end

  defp steer_execution(%{execution: %{token: token}, phase: phase} = state) do
    if phase != "steering", do: CancellationToken.cancel(token, :author_steer)

    LogEmit.emit(:authoring_agent, :interrupt, :done, %{
      run_id: state.run_id,
      reason: "author_steer",
      goal_version: state.goal_version
    })

    %{state | phase: "steering"}
    |> emit_event(:interrupt_requested, "已收到你的补充要求，正在调整这轮创作。", %{
      reason: "author_steer",
      goal_version: state.goal_version
    })
    |> broadcast_run_state()
  end

  defp steer_execution(state) do
    %{state | phase: "thinking"}
    |> emit_event(:interrupt_requested, "已收到你的补充要求，将按新的要求继续。", %{
      reason: "author_steer",
      goal_version: state.goal_version
    })
    |> broadcast_run_state()
  end

  defp consume_execution(%{operation_kind: :compaction, phase: "cancelling"} = state, _result),
    do: {:done, finish_compaction(state, "cancelled", "cancelled")}

  defp consume_execution(%{operation_kind: :compaction} = state, {:ok, candidate}) do
    scope = Map.put(run_scope(state), :expected_sequence, candidate.tail)

    header = %{
      status: "completed",
      before_tokens: candidate.before_tokens,
      after_tokens: candidate.after_tokens
    }

    case SessionHistory.persist_messages(scope, [candidate.message], header) do
      {:ok, 1} -> {:done, finish_compaction(state, "completed", "compacted")}
      {:error, reason} -> {:done, finalize_failed(state, reason)}
    end
  end

  defp consume_execution(%{operation_kind: :compaction} = state, :none),
    do: {:done, finish_compaction(state, "completed", "no_change")}

  defp consume_execution(%{operation_kind: :compaction} = state, :unavailable),
    do: {:done, finish_compaction(state, "completed", "count_unavailable")}

  defp consume_execution(%{operation_kind: :compaction} = state, {:error, :count_unavailable}),
    do: {:done, finish_compaction(state, "completed", "count_unavailable")}

  defp consume_execution(%{operation_kind: :compaction} = state, {:error, reason}),
    do: {:done, finalize_failed(state, reason)}

  defp consume_execution(%{phase: "cancelling"} = state, _result),
    do: {:done, finalize_cancelled(state, :author_cancelled)}

  defp consume_execution(%{phase: "steering"} = state, _result) do
    {:continue,
     %{state | phase: "thinking"}
     |> emit_event(:run_resumed, "正在按你补充的要求继续创作。")
     |> broadcast_run_state()}
  end

  defp consume_execution(state, {:ok, execution}),
    do: handle_model_result(state, execution)

  defp consume_execution(state, {:error, %{provider_run: %{status: :cancelled}}}),
    do: {:done, finalize_cancelled(state, :cancelled)}

  defp consume_execution(state, {:error, %{error: reason}}),
    do: {:done, finalize_failed(state, reason)}

  defp call_provider(ir, scope, token, owner) do
    worker = self()

    event_sink = fn
      {:ok,
       %{provider_run: %{provider_call_ref: call_ref, provider_run_id: run_ref}, events: events}} ->
        Enum.each(events, fn
          %{
            event_type: :chunk,
            visibility: :author,
            provider_run_ref: ^run_ref,
            payload: %{author_narrative_delta: delta}
          }
          when is_binary(call_ref) and call_ref != "" and is_binary(delta) and delta != "" ->
            send(owner, {:provider_progress, worker, call_ref, delta})

          _ ->
            :ok
        end)

      _ ->
        :ok
    end

    adopt = fn tail, message ->
      GenServer.call(owner, {:commit_preparation_message, tail, message}, :infinity)
    end

    with {:ok, selected, preflight} <- SessionHistory.prepare_execution(ir, adopt),
         target <- SessionHistory.supplied_creation_target(ir, selected),
         :ok <- GenServer.call(owner, {:supplied_creation_target, target}, :infinity),
         {:ok, %{result: result, actual_request: actual_request} = execution} <-
           Execution.execute(
             selected,
             params: InferenceParams.new(),
             request_preflight: preflight,
             purpose: :conversation,
             content_visibility: :author,
             owner_refs: Map.take(scope, [:work_id, :session_id, :run_id]),
             event_sink:
               if(RequestIR.Tools.tool_choice(selected) == "required",
                 do: fn _ -> :ok end,
                 else: event_sink
               ),
             cancellation_token: token
           ) do
      call_blocks =
        ToolCalls.blocks(actual_request, RequestIR.call_ids(ir.messages), result.tool_calls)

      {:ok, Map.put(execution, :call_blocks, call_blocks)}
    else
      {:error, %{error: _}} = error ->
        error

      {:error, reason} ->
        {:error, %{error: %{type: :provider_execution_not_admitted, reason: reason}}}
    end
  end

  defp handle_model_result(state, %{
         result: result,
         provider_run: provider_run,
         actual_request: actual_request,
         call_blocks: call_blocks
       }) do
    content = result.content || ""
    text_blocks = if content == "", do: [], else: [RequestIR.text_block(content)]

    assistant_msg =
      RequestIR.message(:assistant, :model, text_blocks ++ call_blocks, %{
        provider_call_ref: provider_run.provider_call_ref,
        provider_run_ref: provider_run.provider_run_id,
        provider_state: result.provider_state
      })

    cond do
      not is_nil(state.question_review) and call_blocks != [] ->
        review_questions(state, actual_request, call_blocks, assistant_msg)

      not is_nil(state.question_review) ->
        wait_for_reply(
          %{state | question_review: nil},
          QuestionWait.schedule(state, pending_wait_refs(state), []),
          [assistant_msg],
          [],
          []
        )

      call_blocks != [] ->
        execute_tool_calls(
          state,
          content,
          call_blocks,
          provider_run,
          actual_request,
          assistant_msg
        )

      DecisionDependencies.checking?(state) ->
        {:done, finalize_failed(state, :decision_use_unresolved, [assistant_msg], [])}

      state.inquiry && String.trim(content) != "" &&
          field(result.termination, :completion) != "incomplete" ->
        response =
          build_turn_result(state, %{
            status: "running",
            phase: "thinking",
            assistant_text: content,
            provider_call_ref: provider_run.provider_call_ref,
            runtime_live: true
          })

        wait_for_reply(%{state | inquiry: nil}, state.waiting, [assistant_msg], [response], [])

      true ->
        {:done,
         finalize_model_response(
           state,
           content,
           result.termination,
           provider_run.provider_call_ref,
           assistant_msg
         )}
    end
  end

  defp execute_tool_calls(
         state,
         content,
         call_blocks,
         provider_run,
         actual_request,
         assistant_msg
       ) do
    permitted =
      DecisionDependencies.permitted(
        state,
        LaterQuestion.permitted_calls(state, call_blocks)
      )

    batch =
      WorkDecisionBatch.prepare(if(permitted == :all, do: call_blocks, else: []), %{
        answer_refs: state.answer_refs,
        work_id: state.work_id,
        session_id: state.session_id,
        actual_request: actual_request
      })

    {state, obs_blocks, artifacts, questions, wait} =
      Enum.reduce(call_blocks, {state, [], [], [], nil}, fn tc,
                                                            {acc_state, obs, arts, qs, wait} ->
        label = Presenter.tool_label(tc.name)
        acc_state = emit_event(acc_state, :tool_started, "正在执行：#{label}", %{tool: tc.name})

        tool_out =
          AgentTools.execute(tc.name, tc.arguments, tc.call_id, %{
            work_id: acc_state.work_id,
            session_id: acc_state.session_id,
            actual_request: actual_request,
            discussion_scope: acc_state.discussion_scope,
            decision_batch: batch,
            permitted_calls: permitted,
            draft_review: acc_state.draft_review,
            decision_checks: acc_state.decision_checks,
            answer_refs: acc_state.answer_refs,
            skipped_questions: acc_state.skipped_questions,
            goal_text: acc_state.goal_text,
            new_artifacts: arts,
            turn_id: acc_state.turn_id,
            deciding: Enum.any?(qs, &Map.has_key?(&1, "later_ref")),
            open_question_refs: Enum.map(acc_state.open_questions ++ qs, & &1["question_ref"]),
            wait_requested: not is_nil(wait)
          })

        acc_state = emit_event(acc_state, :tool_completed, "已完成：#{label}", %{tool: tc.name})

        acc_state =
          if tool_out[:preview_only], do: %{acc_state | preview_only: true}, else: acc_state

        block = RequestIR.observation_block(tc.call_id, tool_out.observation)
        next_arts = arts ++ List.wrap(tool_out.artifact)
        next_qs = qs ++ List.wrap(tool_out.question)
        {acc_state, obs ++ [block], next_arts, next_qs, wait || Map.get(tool_out, :wait)}
      end)

    {obs_blocks, no_progress} =
      AgentTools.repeat_feedback(actual_request, call_blocks, obs_blocks)

    tool_msg = RequestIR.message(:tool, :tool_result, obs_blocks)

    new_questions =
      Enum.map(
        questions,
        &Map.merge(
          LaterQuestion.scope_answer(
            QuestionWait.restore_origin(&1, state.skipped_questions),
            state.preview_only
          ),
          %{
            "run_id" => state.run_id,
            "goal_version" => state.goal_version,
            "source_turn_ref" => state.turn_id,
            "status" => "open",
            "provider_call_ref" => provider_run.provider_call_ref
          }
        )
      )

    checks = DecisionDependencies.advance(state.decision_checks, obs_blocks, new_questions)

    next = %{
      state
      | tool_called: true,
        decision_checks: checks,
        open_questions: state.open_questions ++ new_questions
    }

    messages = [assistant_msg, tool_msg]

    # A closed native exchange delivers its own candidates together with
    # actual public narration, never the accumulated run history.
    # A tool-only proposal has no fictional assistant text or stream ref.
    has_narration = String.trim(content) != ""

    delivery =
      if has_narration or artifacts != [] or batch.receipts != [] do
        build_turn_result(next, %{
          status: "running",
          phase: "thinking",
          assistant_text: if(has_narration, do: content, else: ""),
          provider_call_ref: if(has_narration, do: provider_run.provider_call_ref),
          artifacts: artifacts,
          runtime_live: true
        })
        |> WorkDecisionBatch.attach(batch)
        |> LaterQuestion.contextualize(new_questions)
      end

    question_results = question_results(next, new_questions)

    wait = LaterQuestion.wait(new_questions, wait)
    deliveries = List.wrap(delivery) ++ question_results
    effects = WorkDecisionBatch.effects(batch)
    review = QuestionReview.plan(next.open_questions, wait)

    cond do
      wait && is_nil(review) ->
        wait_for_reply(next, wait, messages, deliveries, effects)

      no_progress != nil and deliveries == [] and next.open_questions == [] ->
        {:done, finalize_failed(next, {:no_progress, no_progress}, messages, [])}

      true ->
        interactions = effects ++ Enum.map(deliveries, &result_interaction(next, &1))

        next = %{
          next
          | collecting_questions: new_questions != [],
            question_review: review,
            waiting: wait || state.waiting
        }

        messages =
          if review, do: messages ++ [QuestionReview.scope(state.work_id, review)], else: messages

        case persist_facts(next, messages, interactions) do
          {:ok, _} ->
            next = Enum.reduce(deliveries, next, &publish_delivery(&2, &1))
            {:continue, broadcast_run_state(%{next | phase: "thinking"})}

          {:error, reason} ->
            {:done, persistence_failed(state, reason)}
        end
    end
  end

  defp question_results(next, new_questions) do
    Enum.map(new_questions, fn question ->
      build_turn_result(next, %{
        status: "running",
        phase: "thinking",
        assistant_text: question["question"],
        available_actions: build_question_actions(question),
        author_question: question,
        runtime_live: true
      })
    end)
  end

  defp wait_for_reply(state, wait, messages, deliveries, effects) do
    paused = pause_for_author(state, wait, messages, deliveries, effects)
    if paused.status == "awaiting_author", do: {:awaiting_author, paused}, else: {:done, paused}
  end

  defp pause_for_author(state, wait, messages, deliveries, effects) do
    state = %{
      state
      | waiting: wait,
        collecting_questions: false,
        open_questions: QuestionWait.ordered(state.open_questions, wait)
    }

    result =
      build_turn_result(state, %{
        status: "awaiting_author",
        phase: "awaiting_author",
        assistant_text: "本轮创作正在等待你的答复。",
        runtime_live: true
      })

    persist_transition(
      state,
      result,
      messages,
      :awaiting_author,
      "等待作者答复。",
      {:author_decision_required, wait},
      deliveries,
      effects
    )
  end

  defp finalize_model_response(state, content, termination, provider_call_ref, message) do
    if String.trim(content) == "" do
      finalize_failed(state, :invalid_response)
    else
      if field(termination, :completion) == "incomplete" do
        # Keep the actual partial model text, but the execution did not finish normally.
        narration =
          build_turn_result(state, %{
            status: "running",
            phase: "thinking",
            assistant_text: content,
            provider_call_ref: provider_call_ref,
            runtime_live: true
          })

        finalize_failed(state, {:incomplete_model_response, termination}, [message], [narration])
      else
        turn_result =
          build_turn_result(state, %{
            status: "completed",
            phase: "completed",
            assistant_text: content,
            provider_call_ref: provider_call_ref,
            runtime_live: false
          })

        persist_transition(
          state,
          turn_result,
          [message],
          :run_completed,
          "本轮模型回复已结束。",
          {:model_response, termination}
        )
      end
    end
  end

  defp finalize_cancelled(%{operation_kind: :compaction} = state, _reason),
    do: finish_compaction(state, "cancelled", "cancelled")

  defp finalize_cancelled(state, reason) do
    text = Presenter.error_message(reason)

    turn_result =
      build_turn_result(state, %{
        status: "cancelled",
        phase: "cancelled",
        assistant_text: text,
        runtime_live: false
      })

    persist_transition(state, turn_result, [], :run_cancelled, text, reason)
  end

  defp finalize_failed(%{operation_kind: :compaction} = state, reason) do
    LogEmit.emit(:authoring_agent, :compaction, :error, %{
      operation_ref: state.run_id,
      reason: inspect(reason)
    })

    result = if reason == :session_read_only, do: "session_read_only", else: "failed"
    finish_compaction(state, "failed", result)
  end

  defp finalize_failed(state, reason), do: finalize_failed(state, reason, [], [])

  defp finalize_failed(state, reason, messages, preceding) do
    LogEmit.emit(:authoring_agent, :run, :error, %{
      run_id: state.run_id,
      work_id: state.work_id,
      reason: inspect(reason)
    })

    text = Presenter.error_message(reason)

    turn_result =
      build_turn_result(state, %{
        status: "failed",
        phase: "failed",
        assistant_text: text,
        runtime_live: false
      })

    persist_transition(state, turn_result, messages, :run_failed, text, reason, preceding)
  end

  # ── Helpers ───────────────────────────────────────────────────

  defp finish_compaction(state, status, result) do
    %{state | status: status, phase: status, operation_result: result}
    |> broadcast_run_state()
  end

  defp run_scope(%{operation_kind: :compaction} = state) do
    %{
      work_id: state.work_id,
      workspace_id: state.work_id,
      session_id: state.session_id,
      run_id: state.run_id,
      parent_turn_ref: nil,
      operation_kind: "compaction"
    }
  end

  defp run_scope(state) do
    %{
      work_id: state.work_id,
      workspace_id: state.work_id,
      session_id: state.session_id,
      run_id: state.run_id,
      parent_turn_ref: state.turn_id,
      goal: %{
        text: state.goal_text,
        version: state.goal_version,
        source_ref: state.goal_source_ref
      }
    }
  end

  defp author_message(text, turn_id) do
    RequestIR.message(:user, :author, [RequestIR.text_block(text)], %{
      source_refs: [%{ref: "author_input:#{turn_id}"}]
    })
  end

  defp author_interaction(state, turn_id, text, metadata) do
    {:author,
     %{
       work_id: state.work_id,
       session_id: state.session_id,
       turn_id: turn_id,
       text: text,
       metadata:
         Map.merge(%{"submission" => %{"kind" => "start"}}, metadata)
         |> Map.merge(%{"agent_run_id" => state.run_id, "submission_id" => turn_id})
     }}
  end

  defp wait_reason(%{status: "awaiting_author"} = state) do
    transition_reason(
      {:author_decision_required,
       Map.put(state.waiting, "question_refs", pending_wait_refs(state))}
    )
  end

  defp wait_reason(_), do: nil

  defp review_scope(%{question_review: nil}), do: []
  defp review_scope(state), do: [QuestionReview.scope(state.work_id, state.question_review)]

  defp persist_author(state, messages, turn_id, text, resolutions, metadata) do
    interactions =
      [author_interaction(state, turn_id, text, metadata)] ++
        question_resolution_interactions(state, resolutions)

    reason = wait_reason(state)

    case persist_facts(
           state,
           messages ++ question_resolution_messages(state, resolutions) ++ review_scope(state),
           interactions,
           reason
         ) do
      {:ok, _} = committed ->
        broadcast(state.work_id, {:session_facts_changed, state.session_id})
        committed

      error ->
        error
    end
  end

  defp persist_facts(state, messages, interaction, transition_reason \\ nil) do
    SessionHistory.persist_messages(
      run_scope(state),
      messages,
      %{
        status: state.status,
        transition_reason: transition_reason,
        question_wait: QuestionWait.checkpoint(state, transition_reason)
      },
      interaction
    )
  end

  defp result_interaction(state, turn_result) do
    {:result,
     %{
       work_id: state.work_id,
       session_id: state.session_id,
       turn_id: state.turn_id,
       turn_result: turn_result
     }}
  end

  defp publish_delivery(state, turn_result) do
    if Map.has_key?(turn_result, "work_decisions"),
      do: broadcast(state.work_id, {:work_decisions_changed, state.work_id})

    state
    |> mark_narration_committed(turn_result)
    |> broadcast_turn_result(turn_result)
  end

  defp mark_narration_committed(state, turn_result) do
    case get_in(turn_result, ["assistant_message", "provider_call_ref"]) do
      ref when is_binary(ref) and ref != "" ->
        emit_event(state, :turn_result_ready, "回复已保存", %{provider_call_ref: ref})

      _ ->
        state
    end
  end

  defp persist_transition(
         state,
         turn_result,
         messages,
         event,
         summary,
         reason,
         preceding \\ [],
         effects \\ []
       ) do
    reason = transition_reason(reason)
    turn_result = put_in(turn_result, ["agent_run", "transition_reason"], reason)

    fact = %{
      "run_id" => state.run_id,
      "source_turn_ref" => state.turn_id,
      "goal_version" => state.goal_version,
      "status" => turn_result["status"],
      "reason" => reason
    }

    message =
      RequestIR.message(
        :scope_update,
        :application,
        [RequestIR.scope_block(%{"work_id" => state.work_id, "run_transition" => fact})],
        %{
          versions: %{"change_reason" => "run_transition_committed"},
          source_refs: [%{ref: "run:#{state.run_id}"}]
        }
      )

    next = %{
      state
      | status: turn_result["status"],
        phase: turn_result["phase"]
    }

    terminal? = next.status in ["completed", "cancelled", "failed"]

    resolutions =
      if terminal?,
        do:
          close_questions(
            state.open_questions,
            if(next.status == "cancelled", do: "cancelled", else: "terminal")
          ),
        else: []

    interactions =
      effects ++
        Enum.map(preceding ++ [turn_result], &result_interaction(state, &1)) ++
        question_resolution_interactions(state, resolutions)

    messages = messages ++ question_resolution_messages(state, resolutions) ++ [message]

    case persist_facts(next, messages, interactions, reason) do
      {:ok, _} ->
        next = if terminal?, do: clear_wait(%{next | open_questions: []}), else: next

        next
        |> then(fn saved -> Enum.reduce(preceding, saved, &publish_delivery(&2, &1)) end)
        |> mark_narration_committed(turn_result)
        |> emit_event(event, summary)
        |> broadcast_turn_result(turn_result)
        |> broadcast_run_state()

      {:error, reason} ->
        persistence_failed(state, reason)
    end
  end

  # Only stable codes and actual provider termination facts enter author history.
  # Raw transport error details remain in diagnostics, not in a model prompt.
  defp transition_reason({code, termination})
       when code in [:model_response, :incomplete_model_response] do
    %{
      "code" => Atom.to_string(code),
      "provider_completion" => field(termination, :completion),
      "provider_reason" => field(termination, :reason)
    }
  end

  defp transition_reason({code, wait})
       when code in [:author_decision_required, :author_answers_recorded],
       do: Map.put(wait, "code", Atom.to_string(code))

  defp transition_reason({:no_progress, repeated_calls}),
    do: %{"code" => "no_progress", "repeated_calls" => repeated_calls}

  defp transition_reason(%{type: :provider_execution_not_admitted, reason: reason}),
    do: transition_reason(reason)

  defp transition_reason(%{type: :timeout, details: %{timeout_kind: kind}}),
    do: %{"code" => "timeout", "timeout_kind" => to_string(kind)}

  defp transition_reason(%{type: type}), do: transition_reason(type)

  defp transition_reason({kind, :shutdown})
       when kind in [:execution_exit, :cancellation_token_exit],
       do: %{"code" => Atom.to_string(kind), "detail" => "shutdown"}

  defp transition_reason({kind, _}), do: transition_reason(kind)
  defp transition_reason(reason) when is_atom(reason), do: %{"code" => Atom.to_string(reason)}
  defp transition_reason(_), do: %{"code" => "unknown"}

  # Storage errors must not publish an uncommitted success or author action.
  defp persistence_failed(state, reason) do
    LogEmit.emit(:authoring_agent, :persist, :error, %{
      run_id: state.run_id,
      work_id: state.work_id,
      reason: inspect(reason)
    })

    text = "这次创作记录未能保存，请确认工作台能够正常保存记录后再继续。"

    %{state | status: "failed", phase: "failed"}
    |> emit_event(:run_failed, text, %{uncommitted: true})
    |> broadcast_run_state()
  end

  defp build_turn_result(state, opts) do
    artifacts = Map.get(opts, :artifacts, [])

    base = %{
      "schema_version" => "3.0",
      "turn_id" => state.turn_id,
      "phase" => opts.phase,
      "status" => opts.status,
      "assistant_message" =>
        case Map.get(opts, :provider_call_ref) do
          ref when is_binary(ref) and ref != "" ->
            %{"text" => opts.assistant_text, "provider_call_ref" => ref}

          _ ->
            %{"text" => opts.assistant_text}
        end,
      "available_actions" =>
        Map.get(opts, :available_actions, []) ++ build_adoption_actions(state.turn_id, artifacts),
      "adoption_state" => %{
        "pending" => artifacts,
        "resolved" => []
      },
      "agent_run" => %{
        "run_id" => state.run_id,
        "run_mode" => "bounded",
        "status" => opts.status,
        "phase" => opts.phase,
        "parent_turn_ref" => state.turn_id,
        "session_id" => state.session_id,
        "runtime_live" => opts.runtime_live
      },
      "truthfulness" => %{
        "tool_called" => state.tool_called,
        "artifact_adopted" => false,
        "production_write_performed" => false
      },
      "produced_at" => DateTime.utc_now() |> DateTime.truncate(:second) |> DateTime.to_iso8601()
    }

    case Map.get(opts, :author_question) do
      nil -> base
      q -> Map.put(base, "author_question", q)
    end
  end

  defp build_adoption_actions(turn_id, artifacts) do
    Enum.flat_map(artifacts, fn art ->
      art_id = art["artifact_id"]

      [
        %{
          "action_id" => "accept:#{art_id}",
          "action_type" => "accept",
          "label_key" => "adoption.accept",
          "source_turn_ref" => turn_id,
          "target_ref" => art_id,
          "enabled" => true,
          "idempotency_key" => "accept:#{turn_id}:#{art_id}"
        },
        %{
          "action_id" => "edit_then_accept:#{art_id}",
          "action_type" => "edit_then_accept",
          "label_key" => "adoption.edit_then_accept",
          "source_turn_ref" => turn_id,
          "target_ref" => art_id,
          "enabled" => true,
          "idempotency_key" => "edit_accept:#{turn_id}:#{art_id}"
        },
        %{
          "action_id" => "discard:#{art_id}",
          "action_type" => "discard",
          "label_key" => "adoption.discard",
          "source_turn_ref" => turn_id,
          "target_ref" => art_id,
          "enabled" => true,
          "idempotency_key" => "discard:#{turn_id}:#{art_id}"
        }
      ]
      |> Enum.reject(fn action ->
        action["action_type"] == "edit_then_accept" and
          NovelPersistence.AdoptionRepository.editable_field(art) == nil
      end)
    end)
  end

  defp question_answer(%{question_review: review}, _) when not is_nil(review),
    do: {:error, :question_changed}

  defp question_answer(%{inquiry: ref}, _) when is_binary(ref), do: {:error, :question_changed}

  defp question_answer(state, answer) do
    question = QuestionWait.current(state)

    action =
      if question && field(answer, :question_ref) == question["question_ref"] &&
           field(answer, :expected_goal_version) == question["goal_version"] &&
           state.goal_version == question["goal_version"] &&
           field(answer, :target_ref) == question["question_ref"] &&
           field(answer, :source_turn_ref) == question["source_turn_ref"] do
        Enum.find(build_question_actions(question), fn action ->
          action["action_id"] == field(answer, :action_id) and
            action["candidate_ref"] == field(answer, :candidate_ref)
        end)
      end

    cond do
      is_nil(action) ->
        {:error, :question_changed}

      action["response_kind"] in ["choice", @defer] ->
        if is_binary(answer_text(answer)) and
             answer_text(answer) in [action["label"], action["candidate_ref"]],
           do: {:ok, question, action, action["label"]},
           else: {:error, :question_changed}

      true ->
        text = answer_text(answer)

        if is_binary(text) and String.trim(text) != "",
          do: {:ok, question, action, text},
          else: {:error, :answer_text_required}
    end
  end

  defp pending_wait_refs(%{waiting: nil}), do: []

  defp pending_wait_refs(state) do
    open = MapSet.new(state.open_questions, & &1["question_ref"])
    Enum.filter(state.waiting["question_refs"], &MapSet.member?(open, &1))
  end

  defp answered_wait(%{open_questions: []} = state) do
    scope = QuestionWait.next_scope(state.waiting, state.preview_only)
    clear_wait(%{state | discussion_scope: scope})
  end

  defp answered_wait(state), do: clear_wait(state)

  defp stop_wait_timer(state) do
    if state.wait_timer, do: Process.cancel_timer(elem(state.wait_timer, 0))
    %{state | wait_timer: nil}
  end

  defp clear_wait(state),
    do: %{
      stop_wait_timer(state)
      | waiting: nil,
        inquiry: nil,
        question_review: nil,
        collecting_questions: false
    }

  defp answer_receipt(state), do: %{run_id: state.run_id, agent_run_state: run_state_dto(state)}

  defp question_resolution(question, status, reason) do
    question
    |> Map.take(["question_ref", "source_tool_result_ref", "source_turn_ref", "goal_version"])
    |> Map.merge(%{"status" => status, "close_reason" => reason})
  end

  defp close_questions(questions, reason),
    do: Enum.map(questions, &question_resolution(&1, "closed", reason))

  defp question_resolution_messages(_state, []), do: []

  defp question_resolution_messages(state, resolutions) do
    [
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            "work_id" => state.work_id,
            "run_id" => state.run_id,
            "author_question_resolutions" => resolutions
          })
        ],
        %{
          versions: %{"change_reason" => "author_question_resolved"},
          source_refs: Enum.map(resolutions, &%{ref: "question:#{&1["question_ref"]}"})
        }
      )
    ]
  end

  defp question_resolution_interactions(_state, []), do: []

  defp question_resolution_interactions(state, resolutions),
    do: [{:question_resolutions, Map.put(run_scope(state), :resolutions, resolutions)}]

  defp build_question_actions(question) do
    q_ref = question["question_ref"]

    option_actions =
      question["options"]
      |> Enum.with_index(1)
      |> Enum.map(fn {opt, idx} ->
        %{
          "action_id" => "choice:#{q_ref}:#{idx}",
          "action_type" => "author_choice",
          "label_key" => "author_question.option",
          "source_turn_ref" => question["source_turn_ref"],
          "target_ref" => q_ref,
          "enabled" => true,
          "idempotency_key" => "choice:#{q_ref}:#{idx}",
          "question_ref" => q_ref,
          "expected_goal_version" => question["goal_version"],
          "response_kind" => "choice",
          "label" => opt["label"],
          "candidate_ref" => opt["value"]
        }
      end)

    reply_action = %{
      "action_id" => "reply:#{q_ref}",
      "action_type" => "author_choice",
      "label_key" => "author_question.reply",
      "source_turn_ref" => question["source_turn_ref"],
      "target_ref" => q_ref,
      "enabled" => true,
      "idempotency_key" => "reply:#{q_ref}",
      "question_ref" => q_ref,
      "expected_goal_version" => question["goal_version"],
      "response_kind" => "free_text"
    }

    LaterQuestion.actions(question, option_actions, reply_action)
  end

  defp emit_event(state, event_type, summary, payload \\ %{}) do
    seq = state.event_seq + 1

    {:ok, event} =
      AgentEvent.new(%{
        event_id: ID.unique("evt"),
        run_ref: state.run_id,
        sequence: seq,
        event_type: event_type,
        visibility: :author,
        summary: summary,
        payload: payload,
        emitted_at: DateTime.utc_now()
      })

    broadcast(state.work_id, {:agent_event, serialize_event(event, state)})
    %{state | event_seq: seq, events: [event | state.events]}
  end

  defp broadcast_run_state(state) do
    next = %{state | state_sequence: state.state_sequence + 1}
    broadcast(next.work_id, {:agent_run_state, run_state_dto(next)})
    next
  end

  defp broadcast_turn_result(state, turn_result) do
    broadcast(state.work_id, {:turn_result, turn_result})
    state
  end

  defp broadcast(work_id, message) do
    Registry.dispatch(NovelApplication.AgentEventRegistry, {:workspace, work_id}, fn entries ->
      for {pid, _} <- entries, do: send(pid, message)
    end)
  end

  # run_id is the existing physical owner cursor. This state is an operation,
  # never a creative run: there is no turn, goal, step or TurnResult.
  defp run_state_dto(%{operation_kind: :compaction} = state) do
    %{
      "run_id" => state.run_id,
      "operation_kind" => "compaction",
      "state_sequence" => state.state_sequence,
      "status" => state.status,
      "phase" => state.phase,
      "work_id" => state.work_id,
      "session_id" => state.session_id,
      "runtime_live" => state.status == "running",
      "operation_result" => state.operation_result
    }
  end

  defp run_state_dto(state) do
    %{
      "run_id" => state.run_id,
      "run_mode" => "bounded",
      "state_sequence" => state.state_sequence,
      "status" => state.status,
      "phase" => state.phase,
      "workspace_id" => state.work_id,
      "work_id" => state.work_id,
      "session_id" => state.session_id,
      "parent_turn_ref" => state.turn_id,
      "goal" => %{
        "text" => state.goal_text,
        "version" => state.goal_version,
        "target" => state.creation_target
      },
      "open_question_refs" =>
        if(state.question_review || state.collecting_questions,
          do: [],
          else: Enum.map(state.open_questions, & &1["question_ref"])
        ),
      "available_actions" => QuestionWait.actions(state),
      "waiting_question_refs" => pending_wait_refs(state),
      "runtime_live" => state.status in ["running", "awaiting_author"]
    }
  end

  defp serialize_event(%AgentEvent{} = e, state) do
    %{
      event_id: e.event_id,
      run_id: e.run_ref,
      run_ref: e.run_ref,
      session_id: state.session_id,
      sequence: e.sequence,
      event_type: Atom.to_string(e.event_type),
      visibility: Atom.to_string(e.visibility),
      summary: e.summary,
      payload: e.payload,
      emitted_at: e.emitted_at && DateTime.to_iso8601(e.emitted_at)
    }
  end

  defp answer_text(answer),
    do: field(answer, :text) || get_in(answer, ["payload", "text"]) || ""

  defp answer_submission(answer) do
    Map.new(
      [
        :question_ref,
        :source_turn_ref,
        :target_ref,
        :action_id,
        :candidate_ref,
        :expected_goal_version
      ],
      &{Atom.to_string(&1), field(answer, &1)}
    )
    |> Map.put("kind", "answer")
  end

  defp steer_submission(opts),
    do: %{"kind" => "steer", "expected_goal_version" => field(opts, :expected_goal_version)}

  defp submission_unused?(state, turn_id),
    do: is_nil(InteractionRepo.author_submission({state.work_id, state.session_id}, turn_id))

  # Exact retransmission returns the actual committed identity, not another execution.
  # The same write transaction also rejects an occupied identity.
  defp submit_author(scope, turn_id, run_id, text, submission, execute) do
    case replay_author(scope, turn_id, run_id, text, submission) do
      :new ->
        case execute.() do
          {:error, _} = error ->
            case replay_author(scope, turn_id, run_id, text, submission) do
              :new -> error
              receipt -> receipt
            end

          receipt ->
            receipt
        end

      receipt ->
        receipt
    end
  end

  defp replay_author({_, session_id} = scope, turn_id, run_id, text, submission) do
    case InteractionRepo.author_submission(scope, turn_id) do
      nil ->
        :new

      %{content: %{"agent_run_id" => committed_run, "submission" => ^submission} = content}
      when is_binary(committed_run) and (is_nil(run_id) or run_id == committed_run) ->
        if Map.get(content, "submitted_text", content["text"]) == text do
          state =
            case runtime_owner(scope) do
              {pid, ^committed_run} ->
                case runtime_snapshot(pid) do
                  %{state: current} -> current
                  _ -> nil
                end

              _ ->
                nil
            end

          {:ok,
           %{
             run_id: committed_run,
             turn_id: turn_id,
             session_id: session_id,
             goal_version: get_in(state, ["goal", "version"]),
             agent_run_state: state
           }}
        else
          {:error, :submission_conflict}
        end

      _ ->
        {:error, :submission_conflict}
    end
  end

  # Registry is the existing authority for the run's work/session ownership.
  defp command(run_id, scope, request, timeout) do
    case runtime_owner(scope) do
      {pid, ^run_id} -> call_owner(pid, request, timeout)
      _ -> {:error, :not_found}
    end
  end

  defp call_owner(pid, request, timeout) do
    GenServer.call(pid, request, timeout)
  catch
    :exit, {reason, {GenServer, :call, _}} when reason in [:noproc, :normal, :shutdown] ->
      {:error, :not_found}

    :exit, {:timeout, {GenServer, :call, _}} ->
      {:error, :control_timeout}

    :exit, {_reason, {GenServer, :call, _}} ->
      {:error, :runtime_unavailable}
  end

  defp resolve_session_id(work_id, sid) when is_binary(sid) and sid != "" do
    case WorkSessionService.get(work_id, sid) do
      nil -> {:error, :session_not_found}
      %{status: "ACTIVE"} = session -> {:ok, session.id}
      _ -> {:error, :session_read_only}
    end
  end

  defp resolve_session_id(work_id, _sid) do
    case WorkSessionService.ensure_active(work_id) do
      {:ok, session} -> {:ok, session.id}
      error -> error
    end
  end

  defp field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp field(_, _), do: nil
end
