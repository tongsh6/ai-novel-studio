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

  alias NovelAgent.Provider.{CancellationToken, Execution}
  alias NovelApplication.AuthorVisible.Presenter

  alias NovelApplication.{
    AgentTools,
    AuthorInput,
    ProseReview,
    SessionHistory,
    WorkSessionService,
    WorkDecisionBatch
  }

  alias NovelCommon.Contracts.AgentEvent
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.ToolCalls
  alias NovelFoundation.ID
  alias NovelPersistence.InteractionRepo

  alias NovelApplication.{
    LaterQuestion,
    DraftDiscussion,
    QuestionAnswers,
    QuestionWait
  }

  @defer NovelDomain.WorkDecision.defer_operation()
  @inquire LaterQuestion.inquiry()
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
    :supplement,
    :collecting_questions,
    :material_reference,
    :preview_only,
    :operation_kind,
    :operation_result,
    saved_answers: [],
    skipped_questions: %{},
    presented_questions: MapSet.new(),
    answer_refs: [],
    goal_version: 1,
    open_questions: [],
    status: "running",
    phase: "thinking",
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
    text = field(params, :text)

    with true <- (is_binary(work_id) and work_id != "") || {:error, :work_id_required},
         true <- (is_binary(text) and String.trim(text) != "") || {:error, :empty_message},
         {:ok, session_id} <- resolve_session_id(work_id, field(params, :session_id)) do
      input = AuthorInput.start({work_id, session_id}, params)
      submit_author(input, fn -> start_author_turn(input) end)
    end
  end

  defp start_author_turn(input) do
    run_id = ID.unique("run")

    with {:ok, review} <- DraftDiscussion.bind(input),
         {:ok, _pid, state} <-
           start_owner(%{
             run_id: run_id,
             work_id: input.work_id,
             session_id: input.session_id,
             input: input,
             material_reference: review
           }) do
      {:ok,
       %{
         run_id: run_id,
         turn_id: input.turn_id,
         session_id: input.session_id,
         agent_run_state: state
       }}
    end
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
    with {:ok, pid} <- register_owner(args), do: {:ok, pid, GenServer.call(pid, :begin)}
  end

  defp register_owner(args) do
    case DynamicSupervisor.start_child(NovelApplication.AgentRunSupervisor, {__MODULE__, args}) do
      {:ok, pid} -> {:ok, pid}
      {:error, {:already_started, _pid}} -> {:error, :session_busy}
      {:error, reason} -> {:error, reason}
    end
  end

  def skip_question(run_id, action, scope),
    do: command(run_id, scope, {:skip_question, action}, 30_000)

  @doc "回复当前 Run 已真实交付、尚未关闭的问题。"
  def answer_question(run_id, answer, scope) when is_binary(run_id) and is_map(answer) do
    input = AuthorInput.answer(scope, run_id, answer)
    submit_author(input, fn -> command(run_id, scope, {:answer_question, input}, 30_000) end)
  end

  @doc "向运行中的主创提交作者补充。"
  def steer(run_id, params, scope) when is_binary(run_id) and is_map(params) do
    input = AuthorInput.steer(scope, run_id, params)

    if is_binary(input.text) and String.trim(input.text) != "" do
      submit_author(input, fn -> command(run_id, scope, {:steer, input}, 10_000) end)
    else
      {:error, :steer_requires_text}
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
  def cancel(run_id, {work, session} = scope) when is_binary(run_id) do
    case runtime_owner(scope) do
      {pid, ^run_id} ->
        call_owner(pid, :cancel, 10_000)

      nil ->
        # 只接管尚未结束的原等待，不签发新题，也不启动推理或提交暂存答案。
        args = %{work_id: work, session_id: session, run_id: run_id, stop_wait: true}
        with {:ok, pid} <- register_owner(args), do: call_owner(pid, :cancel, 10_000)

      _ ->
        {:error, :not_found}
    end
  end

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
            scope_updates: length(block.covers.message_refs)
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

  def handle_call({:steer, _input}, _from, %{operation_kind: :compaction} = state),
    do: {:reply, {:error, :session_busy}, state}

  def handle_call(
        {:steer, %AuthorInput{turn_id: turn_id, submission: submission} = input},
        _from,
        %{status: status, phase: phase} = state
      )
      when status in ["running", "awaiting_author"] and phase != "cancelling" do
    with true <- submission_unused?(state, turn_id) || {:error, :submission_conflict},
         true <-
           submission["expected_goal_version"] == state.goal_version ||
             {:error, :goal_version_changed},
         {:ok, review} <- DraftDiscussion.bind(input),
         next = steer_target(state, input, review),
         messages =
           QuestionAnswers.supplement_scope(next) ++
             DraftDiscussion.scope(state.work_id, review) ++
             [AuthorInput.message(input, "steer", %{"prior_author_ref" => state.goal_source_ref})],
         {:ok, _} <- persist_author(next, messages, input) do
      next = next |> stop_wait_timer() |> steer_execution()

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
          turn_id: turn_id,
          run_id: next.run_id,
          goal_version: next.goal_version,
          agent_run_state: run_state_dto(next)
        }}, next}
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  def handle_call({:steer, _input}, _from, state) do
    {:reply, {:error, :run_not_running}, state}
  end

  def handle_call({:skip_question, action}, _from, state) do
    case QuestionWait.skip(state, action) do
      {:ok, next} ->
        case save_progress(state, next) do
          {:reply, {:ok, receipt}, saved} -> {:reply, {:ok, receipt.agent_run_state}, saved}
          error -> error
        end

      error ->
        {:reply, error, state}
    end
  end

  def handle_call(
        {:answer_question, %AuthorInput{turn_id: turn_id} = input},
        _from,
        %{status: status, phase: phase} = state
      )
      when status in ["running", "awaiting_author"] and phase != "cancelling" do
    with true <- submission_unused?(state, turn_id) || {:error, :submission_conflict},
         {:ok, question, action} <- question_answer(state, input) do
      if action["response_kind"] == @inquire do
        inquire(state, question, input)
      else
        apply_answer(state, question, action, input)
      end
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  def handle_call({:answer_question, _answer}, _from, state) do
    {:reply, {:error, :question_changed}, state}
  end

  # 追问只临时收窄工具，保留原题、原目标和未回答的依赖。
  defp inquire(%{status: "awaiting_author"} = state, q, input) do
    ref = q["question_ref"]

    metadata = %{
      "inquiry_about" => ref,
      "answer_scope" => NovelApplication.AuthorInput.goal_only()
    }

    messages = [
      AuthorInput.message(input, "inquiry", %{
        "prior_author_ref" => state.goal_source_ref,
        "question_ref" => ref
      }),
      LaterQuestion.scope(state.work_id, q)
    ]

    target = %{state | status: "running", phase: "thinking", inquiry: ref, wait_timer: nil}

    case persist_author(target, messages, input, metadata) do
      {:ok, _} ->
        if state.wait_timer, do: Process.cancel_timer(elem(state.wait_timer, 0))
        send(self(), :execute_step)
        {:reply, {:ok, answer_receipt(target)}, broadcast_run_state(target)}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  defp inquire(state, _, _), do: {:reply, {:error, :question_changed}, state}

  defp apply_answer(state, question, action, input) do
    entry = QuestionAnswers.capture(question, action, input)

    case QuestionAnswers.advance(state, entry) do
      {:saved, next} -> save_progress(state, next)
      {:submit, next, replies} -> submit_answers(state, next, replies)
    end
  end

  # “已展示”按桌面实际呈现的当前题记录：只有当时可见的当前题才算给作者看过。
  defp mark_presented(%{presented_questions: presented} = state) do
    case QuestionAnswers.visible(state) do
      [%{"question_ref" => ref} | _] -> %{state | presented_questions: MapSet.put(presented, ref)}
      _ -> state
    end
  end

  # 进度只写到等待快照，历史回查、临时查证和后继模型均看不到未交的答案。
  defp save_progress(state, next) do
    next = mark_presented(next)

    case persist_facts(next, [], [{:check_questions, next.open_questions}], wait_reason(next)) do
      {:ok, _} ->
        broadcast(state.work_id, {:session_facts_changed, state.session_id})
        saved = broadcast_run_state(next)
        {:reply, {:ok, saved_receipt(saved)}, saved}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  defp submit_answers(state, next, replies) do
    resolutions = Enum.map(replies, &answer_resolution/1)

    messages =
      Enum.flat_map(replies, fn %{input: input} = reply ->
        case reply do
          # 原题的裁决与实际业务回执已经供给后续请求。操作标签不能再次作为作者原话。
          %{effect_option: %{} = option} ->
            edits =
              Map.take(input.submission, ~w(profile_edit content_edit outline_edit))

            if map_size(edits) > 0 do
              [
                RequestIR.Scope.question_progress(
                  next.work_id,
                  Map.merge(edits, %{
                    "reply_to" => reply.question["question_ref"],
                    "material_refs" => reply.question["material_refs"],
                    "author_input_ref" => "author_input:" <> input.turn_id,
                    "decision" => option["candidate_effect"]["action_type"],
                    "effect" => "本次作者实际提交的手改与决定。是否写入以及具体结果以同次业务回执为准。"
                  })
                )
              ]
            else
              []
            end

          %{deferred: true} ->
            []

          %{action: %{"candidate_ref" => "discuss:" <> _}} ->
            [
              RequestIR.Scope.question_progress(next.work_id, %{
                "reply_to" => reply.question["question_ref"],
                "material_refs" => reply.question["material_refs"],
                "content_edit" => input.submission["content_edit"],
                "author_input_ref" => "author_input:" <> input.turn_id,
                "profile_edit" => input.submission["profile_edit"],
                "outline_edit" => input.submission["outline_edit"],
                "candidate_base_hash" => text_edit_version(input),
                "effect" => "作者选择回到主对话，尚未确认写入。后续讨论沿用所指稿件及手改。"
              })
            ]

          _ ->
            action = Map.put(reply.action, "submission_id", input.turn_id)

            [
              AuthorInput.message(input, action["response_kind"], %{
                "prior_author_ref" => next.goal_source_ref,
                "question_ref" => reply.question["question_ref"]
              })
              | answer_continuation(reply, action, next)
            ]
        end
      end) ++
        QuestionAnswers.sequence(next, replies) ++ question_resolution_messages(next, resolutions)

    inputs = Enum.map(replies, &AuthorInput.interaction(&1.input, next.run_id, &1.metadata))

    effects = inputs ++ question_resolution_interactions(next, resolutions)

    deferred = Enum.any?(replies, & &1.deferred)

    chosen_effects =
      for %{effect_option: %{} = option} = reply <- replies do
        case reply.input.submission do
          %{"outline_edit" => %{"volume_plan" => %{"title" => title}}} ->
            Map.put(option, "label", "按你的修改采用「#{title}」整卷大纲")

          _ ->
            option
        end
      end

    # 题内裁决与答复同事务提交。结束与继续两条路径都在成功后刷新作品。
    notify =
      chosen_effects != [] or deferred or
        Enum.any?(replies, &Map.has_key?(&1.question, "later_ref"))

    semantic_reply? =
      Enum.any?(replies, &(&1.action["response_kind"] == "free_text")) or
        QuestionAnswers.interleaved?(replies)

    discussing = Enum.any?(replies, &match?("discuss:" <> _, &1.action["candidate_ref"]))

    finish =
      not semantic_reply? and (discussing or deferred or next.waiting["after_answer"] == "finish") and
        next.open_questions == []

    group = hd(replies).question["confirmation_ref"]
    pending = pending_wait_refs(next)

    cond do
      state.status == "awaiting_author" and pending != [] and not discussing ->
        target =
          %{next | waiting: Map.put(next.waiting, "question_refs", pending)}
          |> mark_presented()

        case persist_facts(target, messages, effects, wait_reason(target)) do
          {:ok, _} ->
            if notify, do: broadcast(state.work_id, {:work_decisions_changed, state.work_id})
            broadcast(state.work_id, {:session_facts_changed, state.session_id})
            saved = broadcast_run_state(target)
            {:reply, {:ok, answer_receipt(saved)}, saved}

          {:error, reason} ->
            {:reply, {:error, reason}, state}
        end

      finish or (is_binary(group) and discussing) ->
        # 末项与中间答复一致。原子提交未生效时，保留提交前的等待及已确认版本。
        case finish_questions(
               next,
               deferred,
               messages,
               effects,
               chosen_effects,
               discussing,
               group
             ) do
          {:ok, finished} ->
            if notify, do: broadcast(state.work_id, {:work_decisions_changed, state.work_id})
            {:stop, :normal, {:ok, answer_receipt(finished)}, finished}

          {:error, reason} ->
            {:reply, {:error, reason}, state}
        end

      true ->
        resume_answers(state, next, messages, effects, notify)
    end
  end

  defp answer_continuation(reply, action, state) do
    effects = Enum.flat_map(reply.question["options"], &List.wrap(&1["candidate_effect"]))

    if action["response_kind"] == "free_text" and effects != [] and
         is_nil(reply.metadata["answer_scope"]) do
      [
        RequestIR.Scope.question_progress(state.work_id, %{
          "reply_to" => reply.question["question_ref"],
          "question" => reply.question["question"],
          "answer_source" => "author_input:" <> reply.input.turn_id,
          "candidate_effects" =>
            Enum.map(effects, fn effect ->
              %{
                "artifact_ref" => "artifact:" <> effect["target_ref"],
                "action_type" => effect["action_type"]
              }
            end),
          "effect" =>
            "核对作者原话全文与原题。明确授权某一项才调用 accept_delivery 或 discard_delivery；含糊、条件、评价、改稿均不能视为正式采用。按实际回执回应，无需重复确认。"
        })
      ]
    else
      LaterQuestion.continuation(reply.question, action, state)
    end
  end

  defp answer_resolution(reply) do
    resolved =
      if reply.deferred,
        do: question_resolution(reply.question, "closed", "deferred"),
        else: question_resolution(reply.question, "answered", "answered")

    resolved
    |> Map.merge(Map.take(reply.action, ~w(action_id response_kind candidate_ref)))
    |> Map.put("submission_id", reply.input.turn_id)
    |> Map.merge(Map.take(reply.metadata, ~w(answer_scope)))
  end

  defp resume_answers(state, next, messages, effects, notify) do
    resume? = state.status == "awaiting_author"
    target = if resume?, do: %{next | status: "running", phase: "thinking"}, else: next

    case persist_facts(target, messages, effects) do
      {:ok, _} ->
        broadcast(state.work_id, {:session_facts_changed, state.session_id})
        if notify, do: broadcast(state.work_id, {:work_decisions_changed, state.work_id})

        saved =
          if resume? do
            send(self(), :execute_step)

            target
            |> clear_wait()
            |> emit_event(:run_resumed, "已收到答复。")
            |> broadcast_run_state()
          else
            steer_execution(target)
          end

        {:reply, {:ok, answer_receipt(saved)}, saved}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  defp finish_questions(next, defer?, messages, effects, chosen_effects, discussing, group) do
    # 效果、答复和此结果在同一事务提交；失败不发布成功提示。
    receipt_text =
      case chosen_effects do
        _ when is_binary(group) and discussing ->
          "这份稿件已保留，可以接着讨论。此前的决定保持生效。"

        [%{"candidate_effect" => %{"action_type" => "discard"}}] when is_binary(group) ->
          "已舍弃这份稿件。"

        [_] when is_binary(group) ->
          "这份稿件已按确认写入。"

        [] when discussing ->
          "可以接着讨论这份稿件。"

        [] ->
          "已记录你的答复，本轮讨论已结束。"

        options ->
          "已执行你的决定：" <> Enum.map_join(options, "；", & &1["label"]) <> "。"
      end

    receipt_text =
      if defer?,
        do: if(chosen_effects == [], do: "", else: receipt_text) <> "已将你暂缓的问题放到「稍后决定」，随时可以再议。",
        else: receipt_text

    result =
      build_turn_result(next, %{
        status: "completed",
        phase: "completed",
        assistant_text: receipt_text
      })

    commit_transition(
      next,
      result,
      messages,
      %{
        event: :run_completed,
        summary: receipt_text,
        cause:
          if(defer?,
            do: :author_question_deferred,
            else: {:author_answers_recorded, next.waiting}
          )
      },
      [],
      effects
    )
  end

  # Only the run owner receives control commands and adopts results.
  # The linked Task owns physical execution; its monitor is the exit authority.
  @impl true
  def handle_info(:execute_step, %{operation_kind: :compaction, execution: nil} = state) do
    scope = run_scope(state)

    {:noreply,
     start_task(state, "compacting", fn token ->
       SessionHistory.prepare_compaction(scope, AgentTools.specs(nil, [], scope), token)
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

  defp build_initial_state(%{stop_wait: true} = args) do
    with {:ok, source} <-
           NovelPersistence.WorkSessionRepo.question_wait(
             args.work_id,
             args.session_id,
             args.run_id
           ) do
      open = Enum.filter(source.questions, &(&1["status"] == "open"))
      {:ok, %{waiting_state(args, source) | open_questions: open}}
    end
  end

  defp build_initial_state(%{resume_from: prior} = args) do
    with {:ok, source} <-
           NovelPersistence.WorkSessionRepo.question_wait(args.work_id, args.session_id, prior),
         "author_input:" <> turn <- source.checkpoint["goal_source_ref"],
         {:ok, review} <-
           DraftDiscussion.bind(%{
             work_id: args.work_id,
             session_id: args.session_id,
             turn_id: turn,
             submission: source.submission
           }) do
      state = %{waiting_state(args, source) | material_reference: review}
      resume_wait(state, source, [{:take_over_questions, prior}])
    end
  end

  defp build_initial_state(%{input: input} = args) do
    state = %__MODULE__{
      run_id: args.run_id,
      work_id: args.work_id,
      session_id: args.session_id,
      turn_id: input.turn_id,
      goal_text: input.text,
      material_reference: args.material_reference,
      preview_only: DraftDiscussion.consulting?(args.material_reference),
      goal_source_ref: "author_input:#{input.turn_id}"
    }

    messages =
      SessionHistory.minimal_base_messages(args.work_id, input.turn_id) ++
        DraftDiscussion.scope(args.work_id, args.material_reference) ++
        [AuthorInput.message(input, "start")]

    with {:ok, _} <- persist_author(state, messages, input) do
      {:ok,
       state
       |> emit_event(:run_started, "正在根据你的要求开展本轮创作。")
       |> broadcast_run_state()}
    end
  end

  defp waiting_state(args, source) do
    saved = source.checkpoint

    %__MODULE__{
      work_id: args.work_id,
      session_id: args.session_id,
      run_id: args.run_id,
      turn_id: source.segment.parent_turn_ref,
      goal_text: source.goal_text,
      goal_source_ref: saved["goal_source_ref"],
      goal_version: saved["goal_version"],
      preview_only: saved["preview_only"],
      answer_refs: saved["answer_refs"],
      saved_answers: Map.get(saved, "saved_answers", []),
      skipped_questions: saved["skipped"],
      presented_questions: MapSet.new(Map.get(saved, "presented", []))
    }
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
          saved_answers: [],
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
      {wait, renewed, presented} =
        QuestionWait.reissue(source.checkpoint, source.questions, state.run_id)

      next = %{state | open_questions: renewed, presented_questions: MapSet.new(presented)}
      messages = history ++ [QuestionWait.transfer_message(next, prior, renewed)]

      case pause_for_author(next, wait, messages, question_results(next, renewed), effects) do
        %{status: "awaiting_author"} = paused -> {:ok, paused}
        _ -> {:error, :question_changed}
      end
    end
  end

  defp start_execution(state) do
    owner = self()
    scope = run_scope(state)

    start_task(state, "calling_model", fn token ->
      messages = SessionHistory.load_messages(scope.work_id, scope.session_id)

      request = request_scope(state)
      open_refs = QuestionWait.eligible_refs(request, QuestionAnswers.visible(request))

      tools =
        LaterQuestion.tools(
          request,
          AgentTools.specs(request.material_reference, open_refs, request)
        )

      ir = SessionHistory.build_request_ir(scope, messages, tools)

      manuscript = %{
        material: request.material_reference,
        source_ref:
          if(state.supplement && is_map(state.supplement.material),
            do: "author_input:" <> state.supplement.input.turn_id,
            else: state.goal_source_ref
          ),
        questions: QuestionAnswers.visible(request),
        answer_refs: state.answer_refs,
        supplement: state.supplement && state.supplement.input.turn_id,
        saved_answers: state.saved_answers,
        preview_only: state.preview_only || request.preview_only
      }

      call_provider(ir, scope, token, owner, manuscript)
    end)
  end

  defp start_task(state, phase, fun) do
    {:ok, token} = CancellationToken.start_link(%{run_id: state.run_id})
    task = Task.Supervisor.async(NovelApplication.BackgroundTaskSupervisor, fn -> fun.(token) end)

    %{state | execution: %{task: task, token: token, result: nil}, phase: phase}
    |> broadcast_run_state()
  end

  # 等题期间的补充是独立原话。原目标、已答内容和题目顺序均继续有效。
  defp steer_target(%{open_questions: [_ | _]} = state, input, review) do
    waiting =
      state.waiting ||
        %{
          "question_refs" => Enum.map(state.open_questions, & &1["question_ref"]),
          "after_answer" => "continue"
        }

    %{
      state
      | status: "running",
        supplement: %{
          input: input,
          material: review,
          visible: input.submission["visible_material_ref"],
          ordinary: QuestionAnswers.ordinary_refs(state)
        },
        waiting: waiting,
        saved_answers: QuestionAnswers.note_input(state.saved_answers, input.turn_id)
    }
  end

  defp steer_target(state, input, review) do
    %{
      clear_wait(state)
      | goal_text: input.text,
        goal_source_ref: "author_input:#{input.turn_id}",
        goal_version: state.goal_version + 1,
        creation_target: nil,
        material_reference: review,
        preview_only: DraftDiscussion.consulting?(review),
        answer_refs: [],
        status: "running"
    }
  end

  # 题外引用只约束本次补充。回到原题时沿用原目标的底稿和权限。
  defp request_scope(%{supplement: %{material: review}} = state) when is_map(review) do
    %{
      state
      | material_reference: review,
        preview_only: state.preview_only || DraftDiscussion.consulting?(review)
    }
  end

  defp request_scope(state), do: state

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

  defp call_provider(ir, scope, token, owner, manuscript) do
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

    with {:ok, selected, preflight} <- SessionHistory.prepare_execution(ir, adopt, manuscript),
         target <- SessionHistory.supplied_creation_target(ir, selected),
         :ok <- GenServer.call(owner, {:supplied_creation_target, target}, :infinity),
         {:ok, %{result: result, actual_request: actual_request} = execution} <-
           Execution.execute(
             selected,
             request_preflight: preflight,
             purpose: :conversation,
             content_visibility: :author,
             owner_refs: Map.take(scope, [:work_id, :session_id, :run_id]),
             event_sink: event_sink,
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
      call_blocks != [] ->
        execute_tool_calls(
          state,
          content,
          call_blocks,
          provider_run,
          actual_request,
          assistant_msg
        )

      state.waiting && (state.inquiry || state.supplement) && String.trim(content) != "" &&
          field(result.termination, :completion) != "incomplete" ->
        response =
          build_turn_result(state, %{
            status: "running",
            phase: "thinking",
            assistant_text: content,
            provider_call_ref: provider_run.provider_call_ref
          })

        wait_for_reply(
          %{state | inquiry: nil, supplement: nil},
          state.waiting,
          [assistant_msg],
          [response],
          []
        )

      is_nil(state.inquiry) and LaterQuestion.waiting_for_choice?(state) ->
        wait = %{
          "question_refs" => Enum.map(state.open_questions, & &1["question_ref"]),
          "after_answer" => "continue"
        }

        wait_for_reply(state, wait, [assistant_msg], [], [])

      ProseReview.current(actual_request) != nil ->
        {:done, finalize_failed(state, :prose_review_incomplete, [assistant_msg], [])}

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
    request = request_scope(state)

    permitted =
      LaterQuestion.permitted_calls(
        request,
        call_blocks,
        NovelApplication.AuthorQuestionTool.visible_confirmation(request)
      )

    {execution_calls, rejected} = AgentTools.prepare_calls(actual_request, call_blocks, permitted)

    new_question_count = AgentTools.question_count(execution_calls)
    open_refs = QuestionWait.eligible_refs(request, QuestionAnswers.visible(request))
    replaceable = NovelApplication.QuestionInput.replaceable(request)

    admitted =
      if permitted == :all,
        do: Enum.reject(call_blocks, &Map.has_key?(rejected, &1.call_id)),
        else: []

    batch =
      WorkDecisionBatch.prepare(admitted, %{
        answer_refs: state.answer_refs,
        work_id: state.work_id,
        session_id: state.session_id,
        actual_request: actual_request
      })

    {state, obs_blocks, artifacts, questions, wait, resolutions, replacements, updates} =
      Enum.reduce(execution_calls, {state, [], [], [], nil, [], [], []}, fn tc,
                                                                            {acc_state, obs, arts,
                                                                             qs, wait,
                                                                             resolutions,
                                                                             replacements,
                                                                             updates} ->
        label = Presenter.tool_label(tc.name)
        acc_state = emit_event(acc_state, :tool_started, "正在执行：#{label}", %{tool: tc.name})

        tool_out =
          rejected[tc.call_id] ||
            AgentTools.execute(tc.name, tc.arguments, tc.call_id, %{
              work_id: acc_state.work_id,
              session_id: acc_state.session_id,
              actual_request: actual_request,
              new_question_count: new_question_count,
              preview_only: acc_state.preview_only || request.preview_only,
              decision_batch: batch,
              supplement: acc_state.supplement && acc_state.supplement.input.turn_id,
              sent_refs: if(acc_state.supplement, do: acc_state.supplement.ordinary, else: []),
              ordinary_refs: QuestionAnswers.ordinary_refs(acc_state),
              replacement: NovelApplication.AuthorQuestionTool.visible_confirmation(acc_state),
              waiting_refs: pending_wait_refs(acc_state),
              saved_answers: acc_state.saved_answers,
              presented_questions: acc_state.presented_questions,
              replaceable: replaceable,
              waiting: acc_state.waiting || wait,
              permitted_calls: permitted,
              material_reference: request.material_reference,
              open_questions: acc_state.open_questions ++ qs,
              answer_refs: acc_state.answer_refs,
              goal_text: acc_state.goal_text,
              new_artifacts: arts,
              turn_id: acc_state.turn_id,
              open_question_refs: open_refs,
              wait_requested: not is_nil(wait) or not is_nil(acc_state.waiting)
            })

        if tool_out[:author_effect_committed] do
          broadcast(state.work_id, {:session_facts_changed, state.session_id})
          broadcast(state.work_id, {:work_decisions_changed, state.work_id})
        end

        block = RequestIR.Observation.block(tc.call_id, tool_out.observation)

        acc_state =
          emit_event(
            acc_state,
            :tool_completed,
            Presenter.tool_result_message(label, block.status),
            %{
              tool: tc.name,
              observation_status: block.status
            }
          )

        acc_state =
          if tool_out[:author_effect_committed] && acc_state.supplement do
            # 当前原件已随回执在事务中办结，后续题各自等待授权。
            [_current | remaining] = acc_state.open_questions
            next = %{acc_state | open_questions: remaining}

            case pending_wait_refs(next) do
              [] -> clear_wait(next)
              pending -> %{next | waiting: Map.put(next.waiting, "question_refs", pending)}
            end
          else
            acc_state
          end

        next_arts = arts ++ List.wrap(tool_out.artifact)
        next_qs = qs ++ List.wrap(tool_out.question)
        settled = Map.get(tool_out, :resolutions, [])
        settlement = if tool_out[:replace], do: [], else: settled

        {settle_questions(acc_state, settlement), obs ++ [block], next_arts, next_qs,
         wait || Map.get(tool_out, :wait), resolutions ++ settled,
         replacements ++ List.wrap(tool_out[:replace]),
         updates ++ List.wrap(Map.get(tool_out, :question_updates, []))}
      end)

    {obs_blocks, no_progress} =
      AgentTools.repeat_feedback(actual_request, call_blocks, obs_blocks)

    tool_msg = RequestIR.message(:tool, :tool_result, obs_blocks)

    replaced = MapSet.new(replacements, & &1["question_ref"])

    new_questions =
      Enum.map(questions, fn question ->
        scoped =
          if MapSet.member?(replaced, question["question_ref"]),
            do: question,
            else: LaterQuestion.scope_answer(question, state.preview_only || request.preview_only)

        Map.merge(scoped, %{
          "run_id" => state.run_id,
          "goal_version" => state.goal_version,
          "source_turn_ref" => state.turn_id,
          "status" => "open",
          "provider_call_ref" => provider_run.provider_call_ref
        })
      end)

    {open_questions, waiting} =
      place_questions(state.open_questions, state.waiting, new_questions, replacements)

    open_questions = apply_question_updates(open_questions, updates)

    next = %{state | open_questions: open_questions, waiting: waiting}

    resolution_records =
      resolutions ++ Enum.map(updates, &Map.take(&1, ["question_ref", "options", "actions"]))

    {artifacts, publications} =
      Enum.map_reduce(artifacts, [], &reviewed_publication(next, &1, &2))

    messages =
      [assistant_msg, tool_msg] ++
        Enum.reverse(publications) ++ question_resolution_messages(next, resolution_records)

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
          presentation: if(has_narration, do: "process"),
          artifacts: artifacts
        })
        |> WorkDecisionBatch.attach(batch)
      end

    question_results = question_results(next, new_questions)

    deliveries = List.wrap(delivery) ++ question_results

    effects =
      WorkDecisionBatch.effects(batch) ++
        question_resolution_interactions(next, resolution_records)

    cond do
      wait ->
        wait_for_reply(
          next,
          wait,
          messages,
          deliveries,
          effects
        )

      no_progress != nil and deliveries == [] and next.open_questions == [] ->
        {:done, finalize_failed(next, {:no_progress, no_progress}, messages, [])}

      true ->
        interactions = effects ++ Enum.map(deliveries, &result_interaction(next, &1))

        next = %{
          next
          | collecting_questions: QuestionWait.collecting?(next, new_questions)
        }

        case persist_facts(next, messages, interactions) do
          {:ok, _} ->
            if resolution_records != [],
              do: broadcast(next.work_id, {:session_facts_changed, next.session_id})

            next = Enum.reduce(deliveries, next, &publish_delivery(&2, &1))
            {:continue, broadcast_run_state(%{next | phase: "thinking"})}

          {:error, reason} ->
            {:done, persistence_failed(state, reason)}
        end
    end
  end

  defp reviewed_publication(state, artifact, messages) do
    case Map.pop(artifact, "reviewed_delivery") do
      {nil, artifact} ->
        {artifact, messages}

      {receipt, artifact} ->
        fact =
          Map.take(artifact, ~w(artifact_id source_tool_result_ref))
          |> Map.put("receipt", receipt)

        message =
          RequestIR.message(
            :scope_update,
            :application,
            [RequestIR.Scope.block(%{"work_id" => state.work_id, "reviewed_delivery" => fact})],
            %{
              source_refs: [%{ref: "artifact:" <> artifact["artifact_id"]}],
              versions: %{"change_reason" => "prose_delivery_committed"}
            }
          )

        {artifact, [message | messages]}
    end
  end

  # 未展示题的选项修正直接更新原题，不改其位置、等待与引用。
  defp apply_question_updates(open, []), do: open

  defp apply_question_updates(open, updates) do
    by_ref = Map.new(updates, &{&1["question_ref"], &1["question"]})
    Enum.map(open, fn question -> Map.get(by_ref, question["question_ref"], question) end)
  end

  # 换题的新题接替旧题在未答列表与等待范围中的原顺位，其余新题按原方式附在后。
  defp place_questions(open, waiting, new_questions, []), do: {open ++ new_questions, waiting}

  defp place_questions(open, waiting, new_questions, replacements) do
    by_ref = Map.new(new_questions, &{&1["question_ref"], &1})

    {open, placed} =
      Enum.reduce(replacements, {open, MapSet.new()}, fn %{
                                                           "replaced_question_ref" => old,
                                                           "question_ref" => new
                                                         },
                                                         {open, placed} ->
        case by_ref do
          %{^new => question} ->
            replaced =
              Enum.flat_map(open, fn
                %{"question_ref" => ^old} -> [question]
                other -> [other]
              end)

            {replaced, MapSet.put(placed, new)}

          _ ->
            {open, placed}
        end
      end)

    waiting =
      Enum.reduce(replacements, waiting, fn %{
                                              "replaced_question_ref" => old,
                                              "question_ref" => new
                                            },
                                            waiting ->
        case waiting do
          %{"question_refs" => refs} = current ->
            if old in refs,
              do:
                Map.put(
                  current,
                  "question_refs",
                  Enum.map(refs, fn
                    ^old -> new
                    ref -> ref
                  end)
                ),
              else: current

          _ ->
            waiting
        end
      end)

    kept = Enum.reject(new_questions, &MapSet.member?(placed, &1["question_ref"]))
    {open ++ kept, waiting}
  end

  defp settle_questions(state, []), do: state

  defp settle_questions(state, resolutions) do
    refs = Enum.map(resolutions, & &1["question_ref"])
    remaining = Enum.reject(state.open_questions, &(&1["question_ref"] in refs))
    next = %{state | open_questions: remaining}

    case pending_wait_refs(next) do
      [] ->
        case resolutions do
          [%{"outcome" => "discuss_only", "question_ref" => q}] ->
            %{clear_wait(request_scope(next)) | inquiry: q}

          [%{"outcome" => "withdraw_confirmation", "question_ref" => q}] ->
            case {NovelApplication.AuthorQuestionTool.visible_confirmation(state),
                  state.supplement} do
              {{^q, _}, %{input: input, material: review}} ->
                steer_target(next, input, review)

              _ ->
                clear_wait(next)
            end

          _ ->
            clear_wait(next)
        end

      pending ->
        %{next | waiting: Map.put(state.waiting, "question_refs", pending)}
    end
  end

  defp question_results(next, new_questions) do
    Enum.map(new_questions, fn question ->
      build_turn_result(next, %{
        status: "running",
        phase: "thinking",
        assistant_text: question["question"],
        available_actions: build_question_actions(question),
        author_question: question
      })
    end)
  end

  defp wait_for_reply(state, wait, messages, deliveries, effects) do
    paused = pause_for_author(state, wait, messages, deliveries, effects)
    if paused.status == "awaiting_author", do: {:awaiting_author, paused}, else: {:done, paused}
  end

  defp pause_for_author(state, wait, messages, deliveries, effects) do
    state =
      mark_presented(%{
        state
        | waiting: wait,
          supplement: nil,
          collecting_questions: false,
          open_questions: QuestionWait.ordered(state.open_questions, wait)
      })

    result =
      build_turn_result(state, %{
        status: "awaiting_author",
        phase: "awaiting_author",
        assistant_text: "本轮创作正在等待你的答复。"
      })

    persist_transition(
      state,
      result,
      messages,
      %{event: :awaiting_author, summary: "等待作者答复。", cause: {:author_decision_required, wait}},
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
            provider_call_ref: provider_call_ref
          })

        finalize_failed(state, {:incomplete_model_response, termination}, [message], [narration])
      else
        turn_result =
          build_turn_result(state, %{
            status: "completed",
            phase: "completed",
            assistant_text: content,
            provider_call_ref: provider_call_ref
          })

        persist_transition(
          state,
          turn_result,
          [message],
          %{event: :run_completed, summary: "本轮模型回复已结束。", cause: {:model_response, termination}}
        )
      end
    end
  end

  defp finalize_cancelled(%{operation_kind: :compaction} = state, _reason),
    do: finish_compaction(state, "cancelled", "cancelled")

  defp finalize_cancelled(state, reason),
    do: persist_interruption(state, "cancelled", :run_cancelled, reason, [], [])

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

    persist_interruption(state, "failed", :run_failed, reason, messages, preceding)
  end

  defp persist_interruption(state, status, event, reason, messages, preceding) do
    receipts =
      case state.goal_source_ref do
        "author_input:" <> submission ->
          NovelPersistence.AdoptionRepository.dialogue_receipts(
            state.work_id,
            state.session_id,
            submission
          )

        _ ->
          []
      end

    delivery_refs =
      InteractionRepo.run_delivery_refs(
        state.work_id,
        state.session_id,
        state.turn_id,
        state.run_id
      )

    text = Presenter.stopped_message(reason, receipts, delivery_refs)

    result = build_turn_result(state, %{status: status, phase: status, assistant_text: text})

    progress =
      %{
        "goal_source_ref" => state.goal_source_ref,
        "delivered_artifact_refs" => delivery_refs,
        "committed_delivery_decisions" =>
          if(receipts != [],
            do:
              Enum.map(
                receipts,
                &Map.take(&1, ~w(decision_ref action_status target_artifact_ref))
              )
          )
      }
      |> Map.reject(fn {_key, value} -> is_nil(value) end)

    persist_transition(
      state,
      result,
      messages,
      %{event: event, summary: text, cause: reason, progress: progress},
      preceding
    )
  end

  # ── Helpers ───────────────────────────────────────────────────

  defp finish_compaction(state, status, result) do
    %{state | status: status, phase: status, operation_result: result}
    |> broadcast_run_state()
  end

  defp run_scope(%{operation_kind: :compaction} = state) do
    %{
      work_id: state.work_id,
      session_id: state.session_id,
      run_id: state.run_id,
      parent_turn_ref: nil,
      operation_kind: "compaction"
    }
  end

  defp run_scope(state) do
    %{
      work_id: state.work_id,
      session_id: state.session_id,
      run_id: state.run_id,
      parent_turn_ref: state.turn_id,
      goal: %{
        text: state.goal_text,
        version: state.goal_version,
        source_ref: state.goal_source_ref,
        target: state.creation_target
      }
    }
  end

  defp wait_reason(%{status: "awaiting_author"} = state) do
    transition_reason(
      {:author_decision_required,
       Map.put(state.waiting, "question_refs", pending_wait_refs(state))}
    )
  end

  defp wait_reason(_), do: nil

  defp persist_author(state, messages, input, metadata \\ %{}) do
    author = AuthorInput.interaction(input, state.run_id, metadata)

    case persist_facts(state, messages, [author], wait_reason(state)) do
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
         transition,
         preceding \\ [],
         effects \\ []
       ) do
    case commit_transition(
           state,
           turn_result,
           messages,
           transition,
           preceding,
           effects
         ) do
      {:ok, saved} -> saved
      {:error, error} -> persistence_failed(state, error)
    end
  end

  defp commit_transition(state, turn_result, messages, transition, preceding, effects) do
    %{event: event, summary: summary, cause: cause} = transition
    reason = transition_reason(cause)
    turn_result = put_in(turn_result, ["agent_run", "transition_reason"], reason)

    fact =
      Map.merge(Map.get(transition, :progress, %{}), %{
        "run_id" => state.run_id,
        "source_turn_ref" => state.turn_id,
        "goal_version" => state.goal_version,
        "status" => turn_result["status"],
        "reason" => reason
      })

    message =
      RequestIR.message(
        :scope_update,
        :application,
        [RequestIR.Scope.block(%{"work_id" => state.work_id, "run_transition" => fact})],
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

    with {:ok, _} <- persist_facts(next, messages, interactions, reason) do
      next = if terminal?, do: clear_wait(%{next | open_questions: []}), else: next

      saved =
        Enum.reduce(preceding, next, &publish_delivery(&2, &1))
        |> mark_narration_committed(turn_result)
        |> emit_event(event, summary)
        |> broadcast_turn_result(turn_result)
        |> broadcast_run_state()

      {:ok, saved}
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

  defp put_assistant_field(message, key, value) when is_binary(value) and value != "",
    do: Map.put(message, key, value)

  defp put_assistant_field(message, _key, _value), do: message

  defp build_turn_result(state, opts) do
    artifacts = Map.get(opts, :artifacts, [])

    base = %{
      "schema_version" => "3.0",
      "turn_id" => state.turn_id,
      "phase" => opts.phase,
      "status" => opts.status,
      "assistant_message" =>
        %{"text" => opts.assistant_text}
        |> put_assistant_field("provider_call_ref", Map.get(opts, :provider_call_ref))
        |> put_assistant_field("presentation", Map.get(opts, :presentation)),
      "available_actions" => Map.get(opts, :available_actions, []),
      "deliveries" => artifacts,
      "agent_run" => %{
        "run_id" => state.run_id,
        "status" => opts.status,
        "phase" => opts.phase,
        "parent_turn_ref" => state.turn_id,
        "session_id" => state.session_id
      },
      "produced_at" => DateTime.utc_now() |> DateTime.truncate(:second) |> DateTime.to_iso8601()
    }

    case Map.get(opts, :author_question) do
      nil -> base
      q -> Map.put(base, "author_question", q)
    end
  end

  defp question_answer(%{inquiry: ref}, _) when is_binary(ref), do: {:error, :question_changed}

  defp question_answer(state, %AuthorInput{submission: answer, text: text}) do
    question = QuestionWait.current(state)

    action =
      if question && answer["question_ref"] == question["question_ref"] &&
           answer["expected_goal_version"] == question["goal_version"] &&
           state.goal_version == question["goal_version"] &&
           answer["target_ref"] == question["question_ref"] &&
           answer["source_turn_ref"] == question["source_turn_ref"] do
        Enum.find(build_question_actions(question), fn action ->
          action["enabled"] != false and action["action_id"] == answer["action_id"] and
            action["candidate_ref"] == answer["candidate_ref"]
        end)
      end

    cond do
      is_nil(action) ->
        {:error, :question_changed}

      not is_nil(answer["outline_edit"]) and
          (answer["profile_edit"] != nil or answer["content_edit"] != nil or
             not valid_outline_edit?(state, question, action, answer["outline_edit"])) ->
        {:error, :question_changed}

      not is_nil(answer["profile_edit"]) and
          (answer["content_edit"] != nil or
             not valid_profile_edit?(
               state.work_id,
               question,
               action,
               answer["profile_edit"]
             )) ->
        {:error, :question_changed}

      not is_nil(answer["content_edit"]) and
          not valid_content_edit?(state.work_id, question, action, answer["content_edit"]) ->
        {:error, :question_changed}

      action["response_kind"] in ["choice", @defer] ->
        {:ok, question, action}

      is_binary(text) and String.trim(text) != "" ->
        {:ok, question, action}

      true ->
        {:error, :answer_text_required}
    end
  end

  defp valid_outline_edit?(
         state,
         %{"material_refs" => ["artifact:" <> id], "options" => options},
         action,
         %{"artifact_ref" => "artifact:" <> id, "source_turn_ref" => turn, "volume_plan" => edit} =
           submitted
       )
       when map_size(submitted) == 3 do
    with true <- accepts_edit?(action, options, id, turn),
         {:ok, %{"source_turn_ref" => ^turn, "payload" => payload}} <-
           NovelPersistence.AdoptionRepository.pending_volume_plan(state.work_id, id),
         {:ok, _} <- NovelDomain.OutlineProposal.edit_volume(payload, edit) do
      true
    else
      _ -> false
    end
  end

  defp valid_outline_edit?(
         state,
         %{"material_refs" => ["artifact:" <> id], "options" => options},
         action,
         %{
           "artifact_ref" => "artifact:" <> id,
           "source_turn_ref" => turn,
           "design_fields" => fields
         } = submitted
       )
       when map_size(submitted) == 3 do
    with true <- accepts_edit?(action, options, id, turn),
         {:ok, %{"source_session_id" => session}, _} when session == state.session_id <-
           NovelPersistence.AdoptionRepository.pending_design_edit(
             state.work_id,
             id,
             turn,
             fields
           ) do
      true
    else
      _ -> false
    end
  end

  defp valid_outline_edit?(_, _, _, _), do: false

  defp valid_profile_edit?(
         work,
         %{"material_refs" => ["artifact:" <> id], "options" => options},
         action,
         %{"artifact_ref" => "artifact:" <> id, "source_turn_ref" => source, "fields" => fields} =
           edit
       )
       when map_size(edit) == 3 do
    accepts_edit?(action, options, id, source) and
      match?(
        {:ok, _},
        NovelPersistence.AdoptionRepository.pending_profile_edit(work, id, source, fields)
      )
  end

  defp valid_profile_edit?(_, _, _, _), do: false

  defp valid_content_edit?(
         work,
         %{"material_refs" => ["artifact:" <> id], "options" => options},
         action,
         %{
           "artifact_ref" => "artifact:" <> id,
           "source_turn_ref" => source,
           "edited_content" => text
         } = edit
       )
       when is_binary(text) do
    with true <- String.trim(text) != "",
         {:ok, %{"source_turn_ref" => ^source} = entry} <-
           NovelPersistence.AdoptionRepository.pending_text_candidate(work, id),
         true <- accepts_edit?(action, options, id, source) do
      valid_extra_edit?(entry, Map.drop(edit, ~w(artifact_ref source_turn_ref edited_content)))
    else
      _ -> false
    end
  end

  defp valid_content_edit?(_, _, _, _), do: false

  defp accepts_edit?(action, options, id, source) do
    Enum.any?(options, fn option ->
      (option["value"] == action["candidate_ref"] or
         match?("discuss:" <> _, action["candidate_ref"])) and
        match?(
          %{"action_type" => "accept", "target_ref" => ^id, "source_turn_ref" => ^source},
          option["candidate_effect"]
        )
    end)
  end

  defp valid_extra_edit?(_, extra) when map_size(extra) == 0, do: true

  defp valid_extra_edit?(
         %{"artifact_type" => "prose_fragment", "payload" => payload},
         %{"edited_chapter_title" => title} = extra
       )
       when map_size(extra) == 1 do
    match?({:ok, _}, NovelDomain.ProseCreation.retitle(payload, title))
  end

  defp valid_extra_edit?(_, _), do: false

  defp text_edit_version(
         %AuthorInput{submission: %{"content_edit" => %{"artifact_ref" => "artifact:" <> id}}} =
           input
       ) do
    case NovelPersistence.AdoptionRepository.pending_prose_candidate(input.work_id, id) do
      {:ok, _} -> NovelDomain.CandidateVersion.submitted_key(id, input.session_id, input.turn_id)
      _ -> nil
    end
  end

  defp text_edit_version(_), do: nil

  defp pending_wait_refs(%{waiting: nil}), do: []

  defp pending_wait_refs(state) do
    open = MapSet.new(state.open_questions, & &1["question_ref"])
    Enum.filter(state.waiting["question_refs"], &MapSet.member?(open, &1))
  end

  defp stop_wait_timer(state) do
    if state.wait_timer, do: Process.cancel_timer(elem(state.wait_timer, 0))
    %{state | wait_timer: nil}
  end

  defp clear_wait(state),
    do: %{
      stop_wait_timer(state)
      | waiting: nil,
        supplement: nil,
        inquiry: nil,
        saved_answers: [],
        skipped_questions: %{},
        collecting_questions: false
    }

  defp saved_receipt(state), do: Map.put(answer_receipt(state), :action_status, "saved")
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
          RequestIR.Scope.block(%{
            "work_id" => state.work_id,
            "run_id" => state.run_id,
            "author_question_resolutions" => resolutions
          })
        ],
        %{
          versions: %{"change_reason" => "author_question_resolved"},
          source_refs: Enum.map(resolutions, &%{ref: &1["question_ref"]})
        }
      )
    ]
  end

  defp question_resolution_interactions(_state, []), do: []

  defp question_resolution_interactions(state, resolutions),
    do: [{:question_resolutions, Map.put(run_scope(state), :resolutions, resolutions)}]

  defp build_question_actions(question), do: QuestionAnswers.question_actions(question)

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
      "state_sequence" => state.state_sequence,
      "status" => state.status,
      "phase" => state.phase,
      "work_id" => state.work_id,
      "session_id" => state.session_id,
      "parent_turn_ref" => state.turn_id,
      "goal" => %{
        "text" => state.goal_text,
        "version" => state.goal_version,
        "target" => state.creation_target
      },
      "open_question_refs" =>
        if(state.collecting_questions,
          do: [],
          else: Enum.map(QuestionAnswers.visible(state), & &1["question_ref"])
        ),
      "saved_answer_count" => length(state.saved_answers),
      "available_actions" => QuestionWait.actions(state),
      "waiting_question_refs" => QuestionWait.submission_refs(state),
      "runtime_live" => state.status in ["running", "awaiting_author"]
    }
  end

  defp serialize_event(%AgentEvent{} = e, state) do
    %{
      event_id: e.event_id,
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

  # 发送只接收新投递。会话进程内再核对同时到达的补充和暂存答复。
  defp submission_unused?(state, turn_id) do
    not QuestionAnswers.saved?(state.saved_answers, turn_id) and
      is_nil(InteractionRepo.author_submission({state.work_id, state.session_id}, turn_id))
  end

  defp submit_author(input, execute) do
    case persisted_receipt(AuthorInput.scope(input), input.turn_id) do
      {:error, :not_found} -> execute.()
      _ -> {:error, :submission_conflict}
    end
  end

  @doc "只按原投递身份查已收或暂存的结果。查询不执行作者操作。"
  def submission_receipt(scope, turn) when is_binary(turn) and turn != "" do
    owner = runtime_owner(scope)

    case persisted_receipt(scope, turn) do
      {:error, :not_found} when is_tuple(owner) ->
        {pid, _run} = owner

        # 前一次提交可能还在邮箱中。等它处理后再查，无法确认时保持待核。
        case runtime_snapshot(pid) do
          {:error, reason} when reason in [:control_timeout, :runtime_unavailable] ->
            {:error, :submission_pending}

          _ ->
            persisted_receipt(scope, turn)
        end

      receipt ->
        receipt
    end
  end

  def submission_receipt(_, _), do: {:error, :submission_conflict}

  defp persisted_receipt({work, session} = scope, turn) do
    case InteractionRepo.author_submission(scope, turn) do
      %{content: %{"agent_run_id" => run}} ->
        {:ok, %{turn_id: turn, run_id: run, action_status: "received"}}

      nil ->
        segment = NovelPersistence.AuthoringSessionLog.last_creative_segment(work, session)
        saved = if segment, do: get_in(segment.header, ["question_wait", "saved_answers"])

        if QuestionAnswers.saved?(saved || [], turn),
          do: {:ok, %{turn_id: turn, action_status: "saved"}},
          else: {:error, :not_found}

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
