defmodule NovelApplication.AgentRunServer do
  @moduledoc """
  受监督的 AgentRun 进程。Provider/工具步骤运行于 AgentStepTaskSupervisor；
  消息接收与结果发布边界同步保存 Interaction，防止 UI 成功但会话记录缺失。
  """

  use GenServer

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentEventPublisher
  alias NovelApplication.AgentFinalizer
  alias NovelApplication.AgenticNextStepPlanner
  alias NovelApplication.AgentNarrativeSource
  alias NovelApplication.AgentRunBudget
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AgentRunFlows.ChapterMissionStep
  alias NovelApplication.AgentRunFlows.TurnBinding
  alias NovelApplication.AgentRunMaintenance
  alias NovelApplication.AgentRunPersistence
  alias NovelApplication.AgentRunRecovery
  alias NovelApplication.AgentRunRecoveryPolicy
  alias NovelApplication.AgentRunService
  alias NovelApplication.AgentRunStartup
  alias NovelApplication.AuthorActionAdmission
  alias NovelApplication.AuthorContentRegistration
  alias NovelApplication.TraceWriter
  alias NovelApplication.TurnInteractionService
  alias NovelCommon.Contracts.AgentEvent
  alias NovelDomain.AgentNextStepDecision
  alias NovelDomain.AgentObservation
  alias NovelDomain.AgentRun
  alias NovelDomain.AgentStep
  alias NovelPersistence.AgentRunLog

  @type step_snapshot :: %{
          required(:observations) => [AgentObservation.t()],
          required(:events) => [AgentEvent.t()],
          required(:stage_state) => map(),
          optional(:provider_cancellation_token) => pid(),
          optional(:stage_sink) => (map() -> :ok)
        }
  @type step_result :: {:ok, map()} | {:error, term()} | {:error, term(), map()}
  @type step_fun ::
          (AgentRun.t(), pos_integer() -> step_result())
          | (AgentRun.t(), pos_integer(), step_snapshot() -> step_result())
  @type next_step_result ::
          {:execute, step_fun(), AgentNextStepDecision.t()}
          | {:execute, step_fun(), AgentNextStepDecision.t(), map()}
          | {:complete, AgentNextStepDecision.t()}
          | {:complete, AgentNextStepDecision.t(), map()}
          | {:await_author, AgentNextStepDecision.t()}
          | {:await_author, AgentNextStepDecision.t(), map()}
          | {:error, term()}
  @type next_step_planner ::
          (AgentRun.t(), pos_integer(), step_snapshot() -> next_step_result())

  @typedoc "作者预算恢复动作（`author_budget_action` 入参；外部动作串归一化后的内部形态）。"
  @type recovery_mode ::
          :next_step
          | :remaining_plan
          | {:steps, pos_integer()}
          | {:single_step, pos_integer()}
          | {:selected_steps, [String.t()]}

  defstruct run: nil,
            next_step_planner: nil,
            provider_execution: nil,
            next_sequence: 1,
            current_task_ref: nil,
            current_task_pid: nil,
            current_task_kind: nil,
            current_task_admission_block: nil,
            recovery_hold: nil,
            event_sequence: 0,
            events: [],
            observations: [],
            stage_state: %{},
            progress_signatures: MapSet.new(),
            final_turn_result: nil,
            defer_delivery: false,
            interaction_store: nil,
            provider_cancellation_token: nil,
            author_action_receipt: nil

  @spec start_link(keyword()) :: GenServer.on_start()
  def start_link(opts) do
    run = Keyword.fetch!(opts, :run)
    GenServer.start_link(__MODULE__, opts, name: via(run.run_id))
  end

  @spec child_spec(keyword()) :: Supervisor.child_spec()
  def child_spec(opts) do
    run = Keyword.fetch!(opts, :run)

    %{
      id: {__MODULE__, run.run_id},
      start: {__MODULE__, :start_link, [opts]},
      restart: :temporary,
      type: :worker
    }
  end

  # Supervisor 的原始 init 参数不是 checkpoint。两种 run 都不得在 owner
  # 异常退出后以旧目标、预算与 cursor 重建；durable 只走既有核验恢复入口。

  @spec command(GenServer.server(), :pause | :cancel) :: :ok
  def command(server, command), do: GenServer.cast(server, {:command, command})

  @doc """
  作者显式压缩命令（VS-00L §16.2/§16.4）。

  调用方只表达整理意图；覆盖范围、来源证据、摘要与省略说明全部由
  `TranscriptCompaction` 从 canonical 事实派生。只在没有执行中任务的安全点受理，
  持久化成功提交后才推进内存并回报；作者可见回执经 `AuthoringReplay` 投影。
  """
  @spec compact_transcript(GenServer.server(), timeout()) :: {:ok, map()} | {:error, term()}
  def compact_transcript(server, timeout \\ :infinity),
    do: GenServer.call(server, {:command, :compact_transcript}, timeout)

  @spec resume(GenServer.server(), timeout()) ::
          :ok | {:error, :awaiting_author_requires_input | :not_resumable}
  def resume(server, timeout \\ 5_000), do: GenServer.call(server, {:command, :resume}, timeout)

  @spec steer(GenServer.server(), String.t(), timeout()) ::
          {:ok,
           %{run_id: String.t(), parent_turn_ref: String.t() | nil, goal_version: pos_integer()}}
          | {:error, :not_steerable}
  def steer(server, text, timeout \\ 5_000),
    do: GenServer.call(server, {:command, {:steer, text}}, timeout)

  @doc "B31 CP1 Q03：带 expected_goal_version 的 steer；nil/缺省保持旧行为。"
  def steer(server, text, expected_goal_version, timeout)
      when is_integer(expected_goal_version) or is_nil(expected_goal_version) do
    GenServer.call(server, {:command, {:steer, text, nil, expected_goal_version}}, timeout)
  end

  def steer_submission(server, text, submission_id, expected_goal_version \\ nil)
      when is_binary(text),
      do: GenServer.call(server, {:command, {:steer, text, submission_id, expected_goal_version}})

  @doc """
  回答模型问题（46 §9.7 等待即回答）：作者回合经 steer 机制注入同一 run。

  与文本 steer 显式区分——回答携带完整的问题受理请求（question_ref /
  expected_goal_version / receipt 键）；受理校验与幂等仍由 AuthorQuestionRepo /
  AuthorQuestion.validate_reply 负责，本入口只负责原子注入与恢复执行。
  """
  @spec submit_author_question_reply(GenServer.server(), map(), String.t(), timeout()) ::
          {:ok, map()} | {:error, atom()}
  def submit_author_question_reply(server, request, submission_id, timeout \\ 5_000),
    do: GenServer.call(server, {:author_question_reply, request, submission_id}, timeout)

  @spec author_budget_action(
          GenServer.server(),
          NovelDomain.AuthorActionInput.t(),
          map(),
          timeout()
        ) ::
          {:ok, map()} | {:error, term()}
  def author_budget_action(server, input, scope, timeout \\ 5_000),
    do: GenServer.call(server, {:author_budget_action, input, scope}, timeout)

  @spec state(GenServer.server(), timeout()) :: map()
  def state(server, timeout \\ 5_000), do: GenServer.call(server, :state, timeout)
  def recover_live(server, opts), do: GenServer.call(server, {:recover_live, opts}, 15_000)

  @doc "拥有者的已提交受理回执；非作者动作 run 为 nil。"
  @spec author_action_receipt(GenServer.server(), timeout()) :: map() | nil
  def author_action_receipt(server, timeout \\ 5_000),
    do: GenServer.call(server, :author_action_receipt, timeout)

  @doc """
  源运行 owner 串行交接确认/拒绝动作（VS-00L §16.14）。

  受理事务在调用进程内完成；child owner 只在提交成功后启动，初始事件不重复生成。
  """
  @spec handoff_author_action(GenServer.server(), map(), keyword(), timeout()) ::
          {:ok, map()}
          | {:duplicate, struct()}
          | {:conflict, struct()}
          | {:behavior_consumed, struct()}
          | {:error, term()}
  def handoff_author_action(server, plan, opts \\ [], timeout \\ 15_000),
    do: GenServer.call(server, {:handoff_author_action, plan, opts}, timeout)

  @impl true
  def init(opts) do
    run = Keyword.fetch!(opts, :run)
    {:ok, provider_cancellation_token} = Execution.start_cancellation_token(%{run_id: run.run_id})

    admission = Keyword.get(opts, :author_action_admission)

    case prepare_author_action_admission(run, admission) do
      {:committed, receipt, startup} ->
        state =
          startup
          |> startup_state(opts, provider_cancellation_token)
          |> Map.put(:author_action_receipt, receipt)
          |> publish_startup_events()

        {:ok, state, {:continue, :run_next_step}}

      {:ok, run, plan} ->
        state =
          run
          |> AgentRunStartup.new()
          |> startup_state(opts, provider_cancellation_token)
          |> Map.put(:defer_delivery, not is_nil(plan))

        finish_author_action_admission(state, plan)

      {:error, reason} ->
        stop_cancellation_token(provider_cancellation_token)
        {:stop, {:author_action_admission_failed, reason}}
    end
  end

  defp startup_state(%{run: run} = startup, opts, provider_cancellation_token) do
    %__MODULE__{
      run: run,
      next_step_planner: Keyword.get(opts, :next_step_planner),
      provider_execution: Keyword.get(opts, :provider_execution),
      interaction_store: Keyword.get(opts, :interaction_store) || TurnInteractionService.store(),
      provider_cancellation_token: provider_cancellation_token,
      events: startup.events,
      event_sequence: startup.event_sequence,
      stage_state: startup.stage_state
    }
  end

  defp prepare_author_action_admission(_run, {:committed, receipt, startup}),
    do: {:committed, receipt, startup}

  defp prepare_author_action_admission(run, nil), do: {:ok, run, nil}

  defp prepare_author_action_admission(run, spec) when is_map(spec) do
    case AuthorActionAdmission.prepare(run, spec) do
      {:ok, plan} -> {:ok, plan.run, plan}
      {:error, reason} -> {:error, reason}
    end
  end

  defp prepare_author_action_admission(_run, _spec),
    do: {:error, :invalid_author_action_admission}

  # 普通 run 沿用既有启动时序；作者动作 run 的 receipt/run/run_started 已由
  # AuthorActionAdmission 在同一事务提交，成功后才发布启动事件并继续执行。
  defp finish_author_action_admission(state, nil) do
    {:ok, persist_run_state(publish_startup_events(state)), {:continue, :run_next_step}}
  end

  defp finish_author_action_admission(state, plan) do
    case AuthorActionAdmission.admit(plan, state) do
      {:ok, receipt, run} ->
        state = %{state | run: run, author_action_receipt: receipt}
        state = publish_startup_events(state)

        {:ok, state, {:continue, :run_next_step}}

      {:duplicate, receipt} ->
        stop_cancellation_token(state.provider_cancellation_token)
        {:stop, {:author_action_duplicate, receipt}}

      {:conflict, receipt} ->
        stop_cancellation_token(state.provider_cancellation_token)
        {:stop, {:author_action_conflict, receipt}}

      {:error, reason} ->
        stop_cancellation_token(state.provider_cancellation_token)
        {:stop, {:author_action_admission_failed, reason}}
    end
  end

  defp stop_cancellation_token(token) do
    if is_pid(token) and Process.alive?(token), do: GenServer.stop(token, :normal, 1_000)
  catch
    :exit, _reason -> :ok
  end

  @impl true
  def handle_continue(:run_next_step, state), do: run_next_step(state)
  def handle_continue(:run_after_maintenance, state), do: run_next_step(state, false)

  @impl true
  def handle_call({:command, :compact_transcript}, from, state),
    do: AgentRunMaintenance.start(state, from, :explicit)

  @impl true
  def handle_call(:state, _from, state) do
    {:reply, snapshot(state), state}
  end

  def handle_call({:recover_live, opts}, _from, state) do
    case AgentRunRecovery.live(state, opts) do
      {:ok, {next, event, task, usage}} ->
        next = publish_recovery_transitions(state, next)

        reply =
          Map.merge(snapshot(next), %{
            recovered?: is_nil(next.recovery_hold),
            runtime_live?: true,
            long_run_task: task,
            recovery_event: event,
            provider_usage: usage
          })

        {:reply, {:ok, reply}, next}

      {:error, _reason} = error ->
        {:reply, error, state}
    end
  end

  def handle_call(
        {:commit_request_maintenance, expected, transcript, plan, candidate},
        {caller, _},
        state
      ) do
    {reply, next} =
      AgentRunMaintenance.commit_prepared(state, caller, expected, transcript, plan, candidate)

    {:reply, reply, next}
  end

  def handle_call(
        {:admit_provider, expected, initialized, context, source_check},
        {caller, _},
        state
      ) do
    outcome =
      AgentRunBudget.admit_provider(state, caller, expected, initialized, context, source_check)

    state =
      case {state.current_task_kind, outcome} do
        {%{type: :step}, {:error, :provider_budget_exhausted}} ->
          %{state | current_task_admission_block: :provider_budget_exhausted}

        {%{type: :step}, :ok}
        when state.current_task_admission_block == :provider_budget_exhausted ->
          %{state | current_task_admission_block: nil}

        _ ->
          state
      end

    case outcome do
      {:error, :provider_run_interrupted} = error -> admission_error_reply(error, state)
      _ -> {:reply, outcome, state}
    end
  end

  def handle_call({:admit_execution_unit, expected, decision, meta}, {caller, _}, state) do
    case AgentRunBudget.admit_execution_unit(state, caller, expected) do
      {:ok, run} ->
        commit_execution_admission(state, run, decision, meta)

      {:error, :execution_budget_exhausted} = error ->
        {:reply, error, apply_plan_navigation(state, meta)}

      {:error, _} = error ->
        admission_error_reply(error, state)
    end
  end

  def handle_call({:admit_tools, expected, actions}, {caller, _}, state) do
    case AgentRunBudget.admit_tool_actions(state, caller, expected, actions) do
      {:ok, run} ->
        commit_tool_admission(state, run, actions)

      {:error, :execution_budget_exhausted} = error ->
        {:reply, error, %{state | current_task_admission_block: :execution_budget_exhausted}}

      {:error, {:tool_budget_exhausted, demand}} = error ->
        {:reply, error, %{state | current_task_admission_block: {:tool_budget_exhausted, demand}}}

      {:error, _} = error ->
        admission_error_reply(error, state)
    end
  end

  def handle_call({:record_plan_decision, expected, decision, meta}, {caller, _}, state) do
    case AgentRunBudget.require_execution_owner(state, caller, expected) do
      :ok -> record_plan_decision(state, decision, meta)
      {:error, _} = error -> admission_error_reply(error, state)
    end
  end

  def handle_call(:author_action_receipt, _from, state) do
    {:reply, state.author_action_receipt, state}
  end

  def handle_call({:handoff_author_action, plan, opts}, _from, state) do
    if state.run.status != :awaiting_author do
      {:reply, {:error, :source_run_not_awaiting_author}, state}
    else
      store = Keyword.get(opts, :interaction_store) || state.interaction_store

      case AuthorActionAdmission.admit_handoff(plan, state, interaction_store: store) do
        {:ok, result} ->
          source_state = %{state | run: result.source_run || state.run}
          start_handoff_child_reply(result, opts, source_state)

        other ->
          {:reply, other, state}
      end
    end
  end

  # resume 是同步 call：命令被拒绝必须对作者可见（DS03）。awaiting_author 是系统
  # 缺作者输入的决策点，裸 resume 只会重放旧 settled 判断，必须走非空 steer 或
  # 绑定 action；resume 仅服务作者主动暂停（paused）的原地恢复。
  def handle_call({:command, :resume}, _from, state) do
    cond do
      state.run.status == :awaiting_author ->
        {:reply, {:error, :awaiting_author_requires_input}, state}

      not resumable?(state) ->
        {:reply, {:error, :not_resumable}, state}

      true ->
        next =
          %{state | defer_delivery: true}
          |> clear_interrupt()
          |> put_run_status(:running)
          |> put_run_phase(:executing)
          |> emit(:run_resumed, "AgentRun 已恢复。", ["resume_requested"])

        commit_author_reply(state, {:reply, :ok, next, {:continue, :run_next_step}})
    end
  end

  # steer 是同步 call（DS03）：拒绝可见，且回执携带 run_id / parent_turn_ref /
  # goal_version，供调用方把作者补充持久化为 session Interaction（刷新可恢复）。
  def handle_call({:command, {:steer, text}}, from, state) when is_binary(text),
    do: handle_call({:command, {:steer, text, nil}}, from, state)

  def handle_call(
        {:author_question_reply, request, submission_id},
        _from,
        state
      ) do
    alias NovelPersistence.AuthorQuestionRepo

    source =
      AuthorQuestionRepo.source(request.workspace_id, request.session_id, request.source_turn_ref)

    source = source && source.content["turn_result"]

    case AuthorQuestionRepo.receipt(request.receipt_key, request.payload_digest) do
      {:ok, receipt} ->
        {:reply, {:ok, Map.put(receipt, "duplicate", true)}, state}

      {:error, reason} ->
        {:reply, {:error, reason}, state}

      :new ->
        case NovelApplication.AuthorQuestion.validate_reply(
               state.run,
               request,
               source,
               AgentRunRecoveryPolicy.latest_awaiting_reason_codes(state.events)
             ) do
          :ok -> commit_question_answer(state, request, submission_id)
          {:error, reason} -> {:reply, {:error, reason}, state}
        end
    end
  end

  def handle_call({:command, {:steer, text, submission_id}}, from, state) when is_binary(text),
    do: handle_call({:command, {:steer, text, submission_id, nil}}, from, state)

  def handle_call(
        {:command, {:steer, text, submission_id, expected_goal_version}},
        _from,
        state
      )
      when is_binary(text) do
    current = state.run.goal.version

    cond do
      terminal?(state) ->
        {:reply, {:error, :not_steerable}, state}

      state.recovery_hold ->
        {:reply, {:error, :durable_recovery_pending_safe_point}, state}

      # B31 CP1 Q03：客户端声明版本与当前不符 → 可解释冲突；不推进 goal、不写 steer。
      is_integer(expected_goal_version) and expected_goal_version != current ->
        {:reply, {:error, {:goal_version_conflict, current, expected_goal_version}}, state}

      true ->
        do_apply_steer(state, text, submission_id, current)
    end
  end

  def handle_call(
        {:author_budget_action, %NovelDomain.AuthorActionInput{target_ref: run_id} = input,
         %{work_id: work, session_id: session} = scope},
        _from,
        %{run: %{run_id: run_id, work_id: work, session_id: session}} = state
      ) do
    case NovelApplication.ActionIdempotencyService.budget_receipt(input, scope) do
      {:ok, receipt} -> {:reply, {:ok, %{receipt_id: receipt.id, duplicate: true}}, state}
      {:error, _} = error -> {:reply, error, state}
      :miss -> authorize_budget_action(state, input)
    end
  end

  def handle_call({:author_budget_action, _input, _scope}, _from, state),
    do: {:reply, {:error, :run_scope_mismatch}, state}

  defp authorize_budget_action(state, input) do
    mode = AgentRunRecoveryPolicy.budget_mode(input)

    cond do
      mode == :invalid_recovery_mode ->
        {:reply, {:error, :invalid_recovery_mode}, state}

      state.run.status != :awaiting_author ->
        {:reply, {:error, :not_awaiting_author}, state}

      AgentRunRecoveryPolicy.stale_waiting?(state.events) ->
        {:reply, {:error, :stale_recovery_requires_direction}, state}

      not budget_recovery_checkpoint?(state) and not scope_checkpoint?(state) ->
        {:reply, {:error, :budget_not_exhausted}, state}

      true ->
        case AgentRunRecoveryPolicy.validate_budget_action(state, input, mode) do
          :ok -> execute_budget_action(state, mode, input)
          {:error, _} = error -> {:reply, error, state}
        end
    end
  end

  defp execute_budget_action(state, {:selected_steps, refs}, input),
    do: selected_steps_recovery(state, refs, input)

  defp execute_budget_action(state, {:single_step, index}, input),
    do: single_step_recovery(state, index, input)

  defp execute_budget_action(state, mode, input) do
    plan_steps = remaining_plan_steps(state)

    case AgentRunBudget.authorized_expand(state.run, plan_steps, mode, required_tool_calls(state)) do
      {:error, reason} ->
        {:reply, {:error, reason}, state}

      {:ok, budget} ->
        next = %{state | run: %{state.run | budget: budget}}

        continue_with_budget(state, next, AgentRunRecoveryPolicy.continuation(mode), input)
    end
  end

  defp do_apply_steer(state, text, submission_id, current_version) do
    run = put_author_goal(state.run, text, current_version + 1)
    applied = apply_author_steer(%{state | defer_delivery: true}, run)

    commit_author_reply(state, applied, fn ->
      TurnInteractionService.record_steer(run, text, state.interaction_store, submission_id)
    end)
  end

  defp commit_author_reply(state, applied, receive_input \\ fn -> {:ok, :new} end) do
    case TurnInteractionService.commit_author_transition(elem(applied, 2), receive_input) do
      {:ok, :committed} ->
        put_elem(applied, 2, publish_committed_events(state, elem(applied, 2)))

      {:ok, {:duplicate, receipt}} ->
        {:ok, reply} = elem(applied, 1)
        {:reply, {:ok, %{reply | goal_version: receipt.goal_version}}, state}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  defp put_author_goal(run, text, version) do
    scope =
      Map.drop(run.authority_scope, [
        :draft_chapter_ref,
        "draft_chapter_ref",
        :volume_scope,
        "volume_scope"
      ])

    run = %{
      run
      | goal: %{run.goal | text: text, version: version},
        failure_ref: nil,
        authority_scope: scope
    }

    %{run | goal: Map.put(run.goal, :source_ref, TurnInteractionService.input_ref(run))}
  end

  defp commit_question_answer(state, request, submission_id) do
    run =
      state.run
      |> put_author_goal(request.text, state.run.goal.version + 1)
      |> Map.put(:author_turn, %{origin: "author_choice", question_ref: request.question_ref})

    applied = apply_author_steer(%{state | defer_delivery: true}, run)
    next = elem(applied, 2)

    result = %{
      status: "accepted",
      run_id: run.run_id,
      question_ref: request.question_ref,
      submission_id: submission_id,
      goal_version: run.goal.version,
      payload_digest: request.payload_digest
    }

    case AgentRunPersistence.snapshot(next.run, next, :question_answer, before: state) do
      {:ok, snapshot} ->
        commit_question_answer(
          state,
          next,
          applied,
          request,
          submission_id,
          result,
          snapshot
        )

      {:error, _reason} ->
        {:reply, {:error, :checkpoint_persistence_failed}, state}
    end
  end

  defp commit_question_answer(
         state,
         next,
         applied,
         request,
         submission_id,
         result,
         snapshot
       ) do
    run = next.run

    attrs =
      Map.merge(
        request,
        Map.merge(snapshot, %{
          result: result,
          input: %{
            workspace_id: request.workspace_id,
            session_id: request.session_id,
            run_id: run.run_id,
            status: run.status,
            goal_version: run.goal.version,
            turn_id: "#{run.parent_turn_ref}:steer:#{run.goal.version}",
            submission_id: submission_id,
            text: request.text,
            message_kind: "steer",
            author_question_ref: request.question_ref,
            author_action_ref: request.action_input.action_id,
            author_choice_value: request.choice_value,
            source_question_turn_ref: request.source_turn_ref
          }
        })
      )

    case TurnInteractionService.commit_question(
           :question_answer,
           attrs,
           state.interaction_store
         ) do
      {:ok, receipt} ->
        next = publish_committed_events(state, next)
        reply = {:reply, {:ok, receipt}, next}

        if tuple_size(applied) == 4,
          do: Tuple.insert_at(reply, 3, elem(applied, 3)),
          else: reply

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  defp apply_author_steer(state, run) do
    # 等待作者时的后台维护不占用新作者方向；先排队恢复，task guard 保持串行。
    maintenance? = match?(%{type: :transcript_maintenance}, state.current_task_kind)

    resume? =
      state.run.status == :awaiting_author and (is_nil(state.current_task_ref) or maintenance?)

    {run, grant} = maybe_grant_writer_timeout_retry(run, state.events)

    state =
      %{state | run: run}
      |> maybe_emit_steer_budget_grant(grant)
      |> maybe_prepare_awaiting_author_steer(resume?)
      |> put_interrupt(:steer_requested)
      |> emit(:plan_adjusted, "已收到新的创作方向。", ["steer_requested"])
      |> maybe_resume_after_steer(resume?)

    reply =
      {:ok,
       %{run_id: run.run_id, parent_turn_ref: run.parent_turn_ref, goal_version: run.goal.version}}

    if resume?,
      do: {:reply, reply, state, {:continue, :run_next_step}},
      else: {:reply, reply, state}
  end

  # B23 CP5：steer 预算追加同步一条 developer AgentEvent（visibility 非 author，
  # 不进作者活动轨迹），与 LogEmit `agent_run.steer_budget_granted.done` 同源，
  # 持久层可按 run_id 查证「作者补充后同一 run 获得一次有界重试预算」。
  defp maybe_emit_steer_budget_grant(state, nil), do: state

  defp maybe_emit_steer_budget_grant(state, grant) do
    emit(
      state,
      :budget_expanded,
      :developer,
      "作者补充后为停等 run 追加一次有界重试预算。",
      ["steer_budget_granted", grant.retry_reason],
      [],
      %{
        retry_reason: grant.retry_reason,
        reason_codes: grant.reason_codes,
        added: grant.added,
        budget: grant.budget
      }
    )
  end

  defp start_handoff_child_reply(result, opts, source_state) do
    case start_handoff_child(result, opts) do
      {:ok, _pid} -> {:reply, {:ok, result}, source_state}
      {:error, reason} -> {:reply, {:error, {:child_run_start_failed, reason}}, source_state}
    end
  end

  defp start_handoff_child(result, opts) do
    if result.receipt.action_type == "confirm_before_execute" do
      action_input = %NovelDomain.AuthorActionInput{
        input_id: result.receipt.id,
        source_turn_ref: result.receipt.source_turn_ref,
        action_id: result.receipt.action_id,
        action_type: result.receipt.action_type,
        target_ref: result.behavior.target_ref,
        behavior_ref: result.behavior_ref,
        idempotency_key: result.receipt.idempotency_key
      }

      start_opts =
        NovelApplication.AuthorActionConfirmation.child_runtime_opts(result, action_input, opts)

      AgentRunService.start_committed_author_action(
        result.child_startup,
        start_opts,
        result.receipt
      )
    else
      {:ok, :no_child_owner_required}
    end
  end

  @impl true
  def handle_cast({:command, :pause}, state) do
    cond do
      terminal?(state) ->
        {:noreply, state}

      state.current_task_ref ->
        state =
          state
          |> put_interrupt(:pause_requested)
          |> put_run_status(:pausing)
          |> emit(:interrupt_requested, "正在请求暂停。", ["pause_requested"])
          |> persist_run_state()

        {:noreply, state}

      true ->
        state =
          state
          |> put_interrupt(:pause_requested)
          |> put_run_status(:pausing)
          |> emit(:interrupt_requested, "正在请求暂停。", ["pause_requested"])

        {:noreply, pause_now(state)}
    end
  end

  def handle_cast({:command, :cancel}, state) do
    cond do
      terminal?(state) ->
        {:noreply, state}

      state.current_task_ref ->
        state =
          state
          |> request_provider_cancellation(:author_cancelled)
          |> put_interrupt(:cancel_requested)
          |> put_run_status(:cancelling)
          |> emit(
            :interrupt_requested,
            "正在取消当前 AgentRun 执行。",
            ["cancel_requested", "provider_execution_cancel_requested"],
            [],
            %{
              cancel_strategy: :provider_execution_cancel,
              supports_cancellation: true,
              current_task_active: true
            }
          )
          |> persist_run_state()

        {:noreply, state}

      true ->
        state =
          state
          |> put_interrupt(:cancel_requested)
          |> put_run_status(:cancelled)
          |> emit(:interrupt_requested, "正在取消 AgentRun。", [
            "cancel_requested",
            "safe_point_available"
          ])

        {:noreply, cancel_now(state)}
    end
  end

  # M0 缺陷修复（2026-07-19）：作者采纳 = 该候选的作者终局。从 pending 摘除 +
  # stage_state 旗标（单候选 flow 在下一 planner 迭代边界按旗标机械收束）+
  # 一等事件留痕。已终局/非 pending 引用一律无害 no-op（channel 侧不须精确判定）。
  def handle_cast({:command, {:artifact_resolved, artifact_ref}}, state)
      when is_binary(artifact_ref) do
    if terminal?(state) or artifact_ref not in state.run.pending_artifact_refs do
      {:noreply, state}
    else
      run = %{
        state.run
        | pending_artifact_refs: List.delete(state.run.pending_artifact_refs, artifact_ref)
      }

      adopted =
        (Map.get(state.stage_state, :author_adopted_refs) || []) ++ [artifact_ref]

      state =
        %{state | run: run}
        |> merge_stage_state(%{author_adopted_refs: adopted})
        |> emit(:artifact_resolved, "作者已采纳本轮候选。", ["artifact_resolved", "author_adopted"], [
          artifact_ref
        ])
        |> persist_run_state()

      {:noreply, state}
    end
  end

  @impl true
  def handle_info(
        {:DOWN, ref, :process, _pid, _reason},
        %{current_task_ref: ref, current_task_kind: %{type: :transcript_maintenance} = owner} =
          state
      ) do
    finish_maintenance(state, owner, {:error, :maintenance_task_down})
  end

  def handle_info(
        {ref, result},
        %{current_task_ref: ref, current_task_kind: %{type: :transcript_maintenance} = owner} =
          state
      ) do
    Process.demonitor(ref, [:flush])
    finish_maintenance(state, owner, result)
  end

  # 真实执行 Task 的 DOWN 和结果以同一 owner / goal.version 结算。
  def handle_info({:DOWN, ref, :process, _pid, reason}, %{current_task_ref: ref} = state) do
    state =
      settle_finished_step(state, nil, fn settled, _result ->
        settle_run_failed(settled, {:step_task_down, reason}, ["step_task_down"])
      end)

    if terminal?(state), do: {:noreply, state}, else: after_finished_step(state)
  end

  def handle_info({ref, result}, %{current_task_ref: ref} = state) do
    Process.demonitor(ref, [:flush])
    state |> settle_finished_step(result, &handle_step_result/2) |> after_finished_step()
  end

  def handle_info(
        {:agent_stage_event, {pid, version, step_ref, round}, attrs},
        %{current_task_pid: pid, run: %{goal: %{version: version}}} = state
      )
      when is_pid(pid) and is_map(attrs) do
    state =
      case normalize_stage_event(attrs) do
        {:ok, type, visibility, summary, reason_codes, refs, payload} ->
          visibility =
            if cancel_requested?(state) or terminal?(state) or state.recovery_hold,
              do: :developer,
              else: visibility

          payload = AgentEventPublisher.bind_stage_payload(payload, version, round)

          event_state = %{state | run: %{state.run | current_step_ref: step_ref}}

          %{
            emit(event_state, type, visibility, summary, reason_codes, refs, payload)
            | run: state.run
          }

        :ignore ->
          state
      end

    {:noreply, state}
  end

  def handle_info(_message, state), do: {:noreply, state}

  defp admission_error_reply({:error, reason} = error, %{run: %{status: :pausing}} = state)
       when reason in [:execution_run_interrupted, :provider_run_interrupted] do
    {:reply, error, %{state | current_task_admission_block: :paused_before_admission}}
  end

  defp admission_error_reply(error, state), do: {:reply, error, state}

  defp after_finished_step(state) do
    cond do
      blocking_interrupt_requested?(state) or state.recovery_hold ->
        {:noreply, finish_interrupt(state)}

      state.run.status == :awaiting_author ->
        # VS-00L §16.16 第 2 类入口：进入等待作者前是无执行中任务的安全点，
        # 按真实上下文压力自动维护（只整理更早工作回合；失败静默）。
        {:noreply, AgentRunMaintenance.maybe_start(state)}

      terminal?(state) ->
        {:noreply, state}

      true ->
        {:noreply, state, {:continue, :run_next_step}}
    end
  end

  defp settle_step_provider_usage(state, finish, result) do
    step_ref = AgentFinalizer.execution_step_ref(result, state.run.current_step_ref, state.events)

    case AgentRunBudget.reconcile_step_usage(state.run, step_ref) do
      {:ok, run, step_usage} ->
        result =
          AgentFinalizer.attach_step_execution(
            result,
            step_ref,
            step_usage,
            state.events
          )

        finish.(%{state | run: run}, result)

      {:error, reason} ->
        state
        |> receive_step_facts(result)
        |> settle_run_failed(reason, ["provider_accounting_unavailable"])
    end
  end

  defp finish_maintenance(state, owner, result) do
    received =
      state
      |> Map.put(:current_task_ref, nil)
      |> Map.put(:current_task_pid, nil)
      |> Map.put(:current_task_kind, nil)

    {reply, next} =
      case AgentRunBudget.reconcile_provider_usage(received.run) do
        {:ok, run, _usage} ->
          AgentRunMaintenance.finish(%{received | run: run}, owner, result)

        {:error, reason} ->
          failed = settle_run_failed(received, reason, ["provider_accounting_unavailable"])
          {{:error, reason}, failed}
      end

    # 成功路径的 checkpoint 事务已提交本次计费；失败仍须保存实调用预算。
    next = if match?({:ok, _}, reply), do: next, else: persist_run_state(next)

    next = finish_interrupt(next)

    # 回执不能越过计费或取消/暂停的必要收尾。
    if owner.from, do: GenServer.reply(owner.from, reply)

    if next.run.status in [:awaiting_author, :paused, :completed, :cancelled, :failed],
      do: {:noreply, next},
      else: {:noreply, next, {:continue, :run_after_maintenance}}
  end

  defp run_next_step(state), do: run_next_step(state, true)

  defp run_next_step(state, maintenance?) do
    cond do
      not is_nil(state.current_task_ref) ->
        {:noreply, state}

      blocking_interrupt_requested?(state) ->
        {:noreply, state}

      not is_function(state.next_step_planner, 3) ->
        state =
          state
          |> put_run_phase(:stopped)
          |> settle_run_failed(:next_step_planner_required, ["next_step_planner_required"])

        {:noreply, state}

      true ->
        # 已持久接收的响应先完成零调用恢复；新摘要仍在维护 owner 内检查预算。
        state = if maintenance?, do: AgentRunMaintenance.maybe_start(state), else: state
        continue_after_maintenance(state)
    end
  end

  defp continue_after_maintenance(state) do
    if state.current_task_ref != nil,
      do: {:noreply, state},
      else: start_dynamic_next_step(state)
  end

  defp start_dynamic_next_step(state) do
    planner = state.next_step_planner

    start_step_task(state, planner, fn planner, run, sequence, snapshot ->
      execute_dynamic_next_step(planner, run, sequence, snapshot)
    end)
  end

  defp start_step_task(state, step_fun, executor) do
    sequence = state.next_sequence
    step_ref = step_ref(state.run.run_id, sequence)
    run_for_step = %{state.run | current_step_ref: step_ref}
    server = self()

    task =
      Task.Supervisor.async_nolink(NovelApplication.AgentStepTaskSupervisor, fn ->
        # 先等 server 把 running/executing 状态提交完成，再开始实际 step。这样
        # “step 已开始执行”与“run 状态已持久”不会互相穿越：外部在收到 step 的
        # provider 观察时，server 不会仍停在持久化回调里。
        receive do
          :step_task_start -> :ok
        after
          5_000 -> :ok
        end

        # ADR-0018 / LogContext：Task 进程不继承 run server 的进程日志关联键，而
        # next_step_planner 内的独立计划起草/修订 provider 调用发生在该 step 的
        # TurnBinding.bind 之前。先按本 run 的源 turn 绑定，保证 provider 调用与
        # run 事件可被同一 turn 归因；后续 step 执行仍由 TurnBinding.bind 覆盖。
        NovelTelemetry.LogContext.put_turn(
          run_for_step.workspace_id,
          run_for_step.work_id,
          run_for_step.parent_turn_ref,
          run_for_step.session_id
        )

        state
        |> step_snapshot(server, run_for_step)
        |> AuthoringSession.with_request_view(fn snapshot ->
          executor.(step_fun, run_for_step, sequence, snapshot)
        end)
      end)

    state =
      %{
        state
        | run: run_for_step,
          next_sequence: sequence + 1,
          current_task_ref: task.ref,
          current_task_pid: task.pid,
          current_task_kind: %{type: :step, goal_version: run_for_step.goal.version},
          current_task_admission_block: nil
      }
      |> put_run_status(:running)
      |> put_run_phase(:executing)
      |> persist_run_state()

    send(task.pid, :step_task_start)
    {:noreply, state}
  end

  defp step_ref(run_id, sequence), do: "step_#{run_id}_#{sequence}"

  defp settle_finished_step(state, result, finish) do
    %{type: :step, goal_version: version} = state.current_task_kind

    state
    |> Map.put(:current_task_ref, nil)
    |> Map.put(:current_task_pid, nil)
    |> Map.put(:current_task_kind, nil)
    |> settle_step_provider_usage(
      fn settled, facts ->
        cond do
          cancel_requested?(settled) -> receive_step_facts(settled, facts)
          settled.recovery_hold -> retain_received_history(settled, facts)
          version != settled.run.goal.version -> settle_superseded_step(settled, facts, version)
          true -> finish.(settled, facts)
        end
      end,
      result
    )
  end

  # 旧目标的真实消费与 canonical 历史仍归原 run，但未提交的交付不再有当前目标授权。
  defp settle_superseded_step(state, result, version) do
    state
    |> retain_received_history(result)
    |> emit(:evaluation_made, :developer, "旧目标执行已结束，按新方向继续。", ["goal_version_superseded"], [], %{
      goal_version: version,
      current_goal_version: state.run.goal.version
    })
    |> persist_run_state()
  end

  defp retain_received_history(state, result) do
    received = receive_step_facts(state, result)
    merge_stage_state(state, Map.take(received.stage_state, [:judgment_transcript]))
  end

  # 协作暂停在准入前挡住了这一步。保留已发生的交换，恢复时由主 Agent 再决定。
  defp handle_step_result(
         %{current_task_admission_block: :paused_before_admission} = state,
         result
       )
       when elem(result, 0) == :error do
    retain_received_history(state, result)
  end

  defp handle_step_result(
         %{current_task_admission_block: :execution_budget_exhausted} = state,
         result
       ) do
    state |> receive_step_facts(result) |> settle_step_error(:execution_budget_exhausted)
  end

  defp handle_step_result(
         %{current_task_admission_block: {:tool_budget_exhausted, demand}} = state,
         result
       ) do
    state |> receive_step_facts(result) |> settle_step_error({:tool_budget_exhausted, demand})
  end

  defp handle_step_result(
         %{current_task_admission_block: {:tool_admission_failed, reason}} = state,
         result
       ) do
    state |> receive_step_facts(result) |> settle_step_error(reason)
  end

  defp handle_step_result(state, {:ok, %{turn_result: %{author_question: _}} = result}) do
    working =
      state
      |> receive_step_facts(result)
      |> Map.put(:defer_delivery, true)

    {next, steps} =
      prepare_recorded_result(
        working,
        result,
        result[:artifact_refs] || [],
        result.turn_result,
        nil
      )

    next =
      next
      |> put_run_status(:awaiting_author)
      |> put_run_phase(:stopped)
      |> emit(
        :awaiting_author,
        result.turn_result.author_question.question,
        Enum.uniq([
          "model_question"
          | if(result[:loop_decision], do: result.loop_decision.reason_codes, else: [])
        ]),
        [
          result.turn_result.author_question.question_ref
        ]
      )

    case commit_question_delivery(working, next, steps, result[:decision_trace]) do
      {:ok, committed} ->
        publish_committed_events(working, committed)

      {:error, _reason} ->
        settle_commit_failed(working, :interaction_persistence_failed, [
          "question_persistence_failed"
        ])
    end
  end

  defp handle_step_result(state, {:ok, result}) when is_map(result) do
    # received 只含已归集的真实历史/消耗；staged 才叠加本步待提交的交付效果
    # （pending/progress 等）。事务失败必须退回 received 基线，不能把未提交的交付写成事实。
    baseline =
      state
      |> receive_step_facts(result)
      |> Map.put(:defer_delivery, true)

    working =
      baseline
      |> apply_progress_signature(
        Map.get(result, :progress_signature),
        Map.get(result, :observations, [])
      )

    case stage_accepted_plan_budget(working, result) do
      {:ok, staged} -> commit_step_result(staged, baseline, result)
      {:error, reason} -> settle_step_error(baseline, reason)
    end
  end

  defp handle_step_result(state, {:error, reason, step_state} = result) when is_map(step_state) do
    state
    |> receive_step_facts(result)
    |> settle_step_error(reason)
  end

  defp handle_step_result(state, {:error, reason}), do: settle_step_error(state, reason)

  defp handle_step_result(state, other) do
    handle_step_result(state, {:error, {:unexpected_step_result, other}})
  end

  defp stage_accepted_plan_budget(state, %{
         plan_decision: %AgentNextStepDecision{target_tool_ref: "agent_plan_revision"}
       }) do
    case AgentRunBudget.consume_replan(state.run) do
      {:ok, run} -> {:ok, %{state | run: run}}
      {:error, _} = error -> error
    end
  end

  defp stage_accepted_plan_budget(state, _), do: {:ok, state}

  defp commit_step_result(working, baseline, result) do
    no_progress_stopped? = no_progress_stopped?(working)

    {artifact_refs, turn_result, loop_status} =
      if no_progress_stopped?,
        do: {[], nil, nil},
        else:
          {Map.get(result, :artifact_refs, []), Map.get(result, :turn_result),
           Map.get(result, :loop_status)}

    prepare = fn committed, effective, persisted ->
      # 持久化裁决复用了既有候选时，不得把旧候选重复广播/重写。
      refs = if persisted, do: [], else: artifact_refs
      prepare_recorded_result(committed, result, refs, effective, loop_status)
    end

    case commit_result(
           working,
           working.run,
           turn_result,
           result[:decision_trace],
           prepare,
           baseline,
           if(no_progress_stopped?, do: nil, else: result[:mission_write]),
           if(no_progress_stopped?, do: nil, else: result[:quality_revision_guard])
         ) do
      {:ok, committed} ->
        committed

      {:error, _reason} ->
        settle_commit_failed(baseline, :interaction_persistence_failed, [
          "interaction_persistence_failed"
        ])
    end
  end

  defp settle_step_error(state, :execution_budget_exhausted) do
    {summary, reason_codes} = budget_exhausted_outcome(state)
    settle_budget_shortfall(state, summary, reason_codes)
  end

  defp settle_step_error(state, reason) do
    case action_budget_block(state, reason) do
      nil ->
        settle_run_failed(state, reason, ["step_failed" | failure_family_reason_codes(reason)])

      {code, summary, required_tools} ->
        settle_budget_shortfall(state, summary, ["budget_exhausted", code], required_tools)
    end
  end

  # 真实 Provider 准入拒绝在 task owner 命令序记录；不从模型自报错误推测耗尽。
  defp action_budget_block(%{current_task_admission_block: :provider_budget_exhausted}, _reason),
    do: {"provider_budget_exhausted", "当前模型调用缺少可用额度（含未决占用），请选择继续授权或停止。", 0}

  defp action_budget_block(_state, {:agent_step_blocked, _tool, :budget}),
    do: {"tool_budget_exhausted", "当前工具动作缺少可用额度，请选择继续授权或停止。", 1}

  defp action_budget_block(_state, {:tool_budget_exhausted, demand}),
    do: {"tool_budget_exhausted", "当前批量工具动作需要 #{demand} 个调用额度，请选择继续授权或停止。", demand}

  defp action_budget_block(_state, _reason), do: nil

  # 事务开始前归集本步 canonical；消费已在实际准入/物理派发事实边界结算。
  # ok 的 canonical 在 :stage_state；error3 的直接 meta 本身就是本步事实，不能只读
  # :stage_state 而丢掉 judgment_transcript。取消晚到结果同样走这里，只归集不发布。
  defp receive_step_facts(state, {:ok, facts}) when is_map(facts) do
    state
    |> merge_stage_state(Map.get(facts, :stage_state))
  end

  defp receive_step_facts(state, {:error, _reason, facts}) when is_map(facts) do
    state
    |> merge_stage_state(Map.get(facts, :stage_state))
    |> merge_stage_state(Map.delete(facts, :stage_state))
  end

  # bare error 没有 step 事实；物理调用已由统一结算处理。
  defp receive_step_facts(state, {:error, _reason}), do: state

  defp receive_step_facts(state, result) when is_map(result) do
    state
    |> merge_stage_state(Map.get(result, :stage_state))
  end

  defp receive_step_facts(state, _result), do: state

  # 纯状态归并：不写库、不广播。实际持久化裁决（persisted）作为唯一起点。
  defp prepare_recorded_result(state, result, artifact_refs, turn_result, loop_status) do
    step = Map.get(result, :step)

    observations =
      result
      |> Map.get(:observations, [])
      |> NovelApplication.AgentObservationAssembler.confirm_plan_delivery(turn_result)
      |> NovelApplication.AgentObservationAssembler.bind_plan_reads(state.run, state.stage_state)

    common =
      %{state | run: AgentRun.apply_step_patch(state.run, result[:run_patch])}
      |> maybe_mark_step_completed(step)
      |> add_observations(observations)
      |> refresh_main_plan_progress()
      |> maybe_emit_accepted_plan(Map.get(result, :plan_decision))
      |> add_pending_artifacts(artifact_refs)
      |> collect_selection_artifact_result(turn_result)
      |> emit_observations(observations)

    steps = step_attrs_list(step, observations)

    if scope = completed_selection(common, loop_status, turn_result) do
      staged =
        if scope[:main_plan] do
          common
          |> maybe_store_final_turn_result(turn_result)
          |> maybe_emit_artifact_created(artifact_refs, turn_result)
          |> maybe_emit_turn_result(artifact_refs, turn_result)
        else
          common
        end

      {prepare_selection_checkpoint(staged, scope), steps}
    else
      next =
        common
        |> maybe_store_final_turn_result(turn_result)
        |> maybe_emit_artifact_created(artifact_refs, turn_result)
        |> maybe_emit_turn_result(artifact_refs, turn_result)
        |> maybe_emit_loop_decision(Map.get(result, :loop_decision))
        |> maybe_apply_loop_status(loop_status, Map.get(result, :loop_decision))

      {next, steps}
    end
  end

  defp step_attrs_list(%AgentStep{} = step, observations),
    do: [AgentRunPersistence.step_attrs(step, observations)]

  defp step_attrs_list(_step, _observations), do: []

  # ── 结果交付的唯一事务路径 ───────────────────────────────────────────────
  #
  # 交互登记给出实际持久化裁决 → 纯状态归并 → run/step/事件/私有历史/durable
  # checkpoint 同一事务 → 提交成功后才发布。模型/工具执行与作者等待都不进来。
  defp commit_result(
         state,
         run,
         turn_result,
         trace,
         prepare,
         publish_from \\ nil,
         mission_write \\ nil,
         quality_revision_guard \\ nil
       ) do
    before = %{state | run: run, defer_delivery: true}
    turn_result = TurnInteractionService.delivery_result(turn_result, run)
    publish_from = publish_from || before

    result =
      AgentRunLog.transaction(fn ->
        with :ok <-
               NovelApplication.ProseRevisionService.revalidate_delivery(
                 run,
                 quality_revision_guard
               ),
             {:ok, mission_outcome} <-
               ChapterMissionStep.commit_mission_write(
                 run,
                 mission_write
               ),
             {:ok, persisted} <- persist_result_decision(run, turn_result, trace, before),
             effective = persisted || turn_result,
             {next, steps} = prepare.(before, effective, persisted),
             {:ok, next} <- persist_delivery_decision(next, effective, before),
             {:ok, next} <- sync_delivery_status(next, before),
             {:ok, committed} <- commit_units(next, steps) do
          {:ok, {committed, mission_outcome}}
        end
      end)

    case result do
      {:ok, {committed, mission_outcome}} ->
        ChapterMissionStep.log_committed_mission(
          mission_write,
          mission_outcome
        )

        {:ok, publish_committed_events(publish_from, committed)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp persist_result_decision(_run, nil, _trace, _state), do: {:ok, nil}

  defp persist_result_decision(run, turn_result, trace, state) when is_map(turn_result) do
    attrs = TurnInteractionService.result_attrs(run, turn_result, trace)

    case TurnInteractionService.persist_result(attrs, state.interaction_store, turn_result) do
      :ok -> {:ok, nil}
      {:ok, persisted} -> {:ok, persisted}
      {:error, reason} -> {:error, reason}
    end
  end

  # 只登记本次新产生/变更的派生出口；继承的旧 final_turn_result 不是本次交付，
  # 即使它非空也不能被重新登记或覆盖旧作者输入。
  defp persist_delivery_decision(next, effective, state) do
    next = finalize_delivery(next, state)
    delivery = next.final_turn_result

    if is_map(delivery) and delivery != effective and delivery != state.final_turn_result do
      attrs = TurnInteractionService.result_attrs(next.run, delivery)

      case TurnInteractionService.persist_result(attrs, state.interaction_store, delivery) do
        :ok ->
          {:ok, next}

        {:ok, persisted} ->
          {:ok,
           %{next | final_turn_result: AgentFinalizer.attach_run_summary(persisted, next.run)}}

        {:error, reason} ->
          {:error, reason}
      end
    else
      {:ok, next}
    end
  end

  # 只投影本次新交付/事件；历史前缀和继承的旧 final 不随本次状态追溯改写。
  defp finalize_delivery(next, before) do
    {historical, fresh} = Enum.split(next.events, length(before.events))

    fresh =
      Enum.map(fresh, fn
        %{payload: %{turn_result: result} = payload} = event when is_map(result) ->
          %{
            event
            | payload:
                Map.put(
                  payload,
                  :turn_result,
                  TurnInteractionService.delivery_result(result, next.run)
                )
          }

        event ->
          event
      end)

    delivery =
      if next.final_turn_result == before.final_turn_result,
        do: next.final_turn_result,
        else: TurnInteractionService.delivery_result(next.final_turn_result, next.run)

    %{next | events: historical ++ fresh, final_turn_result: delivery}
  end

  # 去重裁决已在 persist_result_decision 先发生；状态推进后再把作者输入的处置状态
  # 对齐本事务最终的 run 状态，避免发布时 assistant Interaction 已终态而 user 仍 running。
  defp sync_delivery_status(next, before) do
    if next.run.status == before.run.status do
      {:ok, next}
    else
      case TurnInteractionService.record_status(next.run, next.interaction_store) do
        :ok -> {:ok, next}
        {:error, reason} -> {:error, reason}
      end
    end
  end

  defp commit_units(next, steps) do
    with {:ok, snapshot} <-
           AgentRunPersistence.snapshot(next.run, next, :delivery, steps: steps),
         {:ok, _run} <- AgentRunPersistence.commit(snapshot) do
      {:ok, next}
    end
  end

  # Commit the admitted unit before returning execution authority to the worker.
  # No completion, tool effect or artifact is claimed here.
  defp commit_execution_admission(state, run, decision, meta) do
    next = apply_plan_navigation(%{state | run: run, defer_delivery: true}, meta)

    navigation =
      case AgenticNextStepPlanner.checkpoint_cursor(next.run, next.stage_state) do
        nil ->
          %{}

        cursor ->
          step = Enum.at(plan_steps_from_plan(next.run.plan), cursor)
          %{plan_step_ref: plan_step_ref(step), agent_plan_cursor: cursor}
      end

    next = emit_execution_admission(next, [decision.decision_id], navigation)

    case commit_units(next, []) do
      {:ok, committed} ->
        {:reply, {:ok, AgentRun.execution_steps(committed.run)},
         publish_committed_events(state, committed)}

      {:error, _reason} ->
        {:reply, {:error, :execution_admission_persistence_failed}, state}
    end
  end

  defp emit_execution_admission(state, refs, extra) do
    run = state.run

    emit(
      state,
      :execution_unit_admitted,
      :internal,
      "执行单位已准入。",
      ["execution_unit_admitted"],
      refs,
      Map.merge(
        %{
          execution_steps: AgentRun.execution_steps(run),
          goal_version: run.goal.version,
          plan_ref: run.plan_ref,
          plan_version: run.plan_version
        },
        extra
      )
    )
  end

  defp commit_tool_admission(state, run, actions) do
    refs = Enum.map(actions, & &1.ref)

    next = %{state | run: run, defer_delivery: true}

    next =
      if AgentRun.execution_steps(run) > AgentRun.execution_steps(state.run),
        do: emit_execution_admission(next, refs, %{}),
        else: next

    next =
      next
      |> emit(:tool_admitted, :internal, "工具动作已准入。", ["tool_admitted"], refs, %{
        actions: actions,
        tool_calls: run.consumed_budget.tool_calls,
        goal_version: run.goal.version
      })

    case commit_units(next, []) do
      {:ok, committed} ->
        committed = publish_committed_events(state, committed)
        {:reply, :ok, clear_tool_budget_block(committed)}

      {:error, _} ->
        reason = :tool_admission_persistence_failed

        {:reply, {:error, reason},
         %{state | current_task_admission_block: {:tool_admission_failed, reason}}}
    end
  end

  defp clear_tool_budget_block(
         %{current_task_admission_block: {:tool_budget_exhausted, _}} = state
       ),
       do: %{state | current_task_admission_block: nil}

  defp clear_tool_budget_block(state), do: state

  defp apply_plan_navigation(state, meta) do
    cursor = AgenticNextStepPlanner.checkpoint_cursor(state.run, meta)

    stage_state =
      if is_integer(cursor) and cursor >= 0,
        do: Map.put(state.stage_state, :agent_plan_cursor, cursor),
        else: state.stage_state

    %{state | run: plan_event_run(state, meta), stage_state: stage_state}
  end

  defp commit_question_delivery(working, next, steps, trace) do
    next = finalize_delivery(next, working)

    with {:ok, attrs} <- question_delivery_attrs(next, steps, trace) do
      deliver_question(attrs, next, working.interaction_store)
    end
  end

  defp question_delivery_attrs(next, steps, trace) do
    with {:ok, snapshot} <-
           AgentRunPersistence.snapshot(next.run, next, :question_delivery, steps: steps) do
      {:ok,
       Map.merge(snapshot, %{
         workspace_id: next.run.work_id,
         session_id: next.run.session_id,
         run_id: next.run.run_id,
         status: :awaiting_author,
         goal_version: next.run.goal.version,
         turn_result: AgentRunPersistence.json_safe(next.final_turn_result),
         decision_trace:
           if(trace,
             do:
               NovelApplication.DialogueGateway.trace_to_attrs(
                 trace,
                 next.run.work_id,
                 next.run.session_id
               )
           )
       })}
    end
  end

  defp deliver_question(attrs, next, store) do
    AgentRunLog.transaction(fn -> commit_question_once(attrs, next, store) end)
  end

  defp commit_question_once(attrs, next, store) do
    case TurnInteractionService.commit_question(:question_delivery, attrs, store) do
      {:ok, _receipt} -> {:ok, next}
      {:error, reason} -> {:error, reason}
    end
  end

  # 事务失败：run 诚实失败，live 保留已收到历史/消耗；只发布安全失败通知。
  # 连失败事实也无法落库时不再递归重试，也不伪称已保存。
  defp settle_commit_failed(state, reason, reason_codes, log? \\ true) do
    if log?, do: log_run_failed(state, reason, reason_codes)

    turn_result =
      state.run |> safe_failure_turn_result(reason) |> preserve_committed_results(state)

    before = %{state | defer_delivery: true, run: %{state.run | status: :failed, phase: :stopped}}

    next =
      before
      |> maybe_store_final_turn_result(turn_result)
      |> emit(:run_failed, failure_author_summary(reason), reason_codes, [], %{
        turn_result: turn_result
      })
      |> finalize_delivery(before)

    result =
      case commit_failure_delivery(next, next.final_turn_result) do
        {:ok, committed} ->
          publish_committed_events(before, committed)

        {:error, safe_next} ->
          publish_events_only(before, safe_next)
      end

    _ =
      TurnInteractionService.record_status(%{next.run | status: :failed}, next.interaction_store)

    result
  end

  # 失败事实也必须与 run/事件同事务。失败结果无法保存时退化为不含 TurnResult 的
  # 安全通知；不重试同一失败结果，也不把未提交结果广播成已保存。
  defp commit_failure_delivery(next, turn_result) do
    case commit_failure_units(next, turn_result) do
      {:ok, committed} -> {:ok, committed}
      {:error, _reason} -> commit_safe_failure(next)
    end
  end

  defp commit_failure_units(next, turn_result) do
    AgentRunLog.transaction(fn ->
      with {:ok, _persisted} <- persist_result_decision(next.run, turn_result, nil, next) do
        commit_units(next, [])
      end
    end)
  end

  defp commit_safe_failure(next) do
    safe_next = without_failure_turn_result(next)

    case AgentRunLog.transaction(fn -> commit_units(safe_next, []) end) do
      {:ok, committed} -> {:ok, committed}
      {:error, _reason} -> {:error, safe_next}
    end
  end

  defp without_failure_turn_result(state) do
    events =
      Enum.map(state.events, fn
        %{event_type: :run_failed} = event ->
          %{event | payload: Map.drop(event.payload || %{}, [:turn_result, "turn_result"])}

        event ->
          event
      end)

    %{state | final_turn_result: nil, events: events}
  end

  defp log_run_failed(state, reason, reason_codes) do
    LogEmit.emit(:agent_run, :run_failed, :error, %{
      run_id: state.run.run_id,
      workspace_id: state.run.workspace_id,
      work_id: state.run.work_id,
      session_id: state.run.session_id,
      turn_id: state.run.parent_turn_ref,
      reason_code: List.last(reason_codes),
      outcome_detail: reason |> inspect() |> String.slice(0, 300)
    })
  end

  defp publish_events_only(before, after_state) do
    after_state.events
    |> Enum.drop(length(before.events))
    |> Enum.each(&publish_event(&1, after_state))

    %{after_state | defer_delivery: false}
  end

  # ── S7（ADR-0024 #121）：对话流中不允许存在「run 停了但没有下文」的终局 ──
  #
  # 失败终局统一收口：
  # ① 作者可见摘要只用系统结构词——原始失败载荷（provider 错误 message、进程退出原因）
  #    永不进入 author 事件（N-NARR/47 文案红线）；细节走业务日志（developer JSONL）。
  # ② 附带安全兜底 TurnResult（说明 + 全 false truthfulness），作者在对话流中始终有下文；
  #    恢复动作族（steer/resume available_actions）由 ADR-0024 CP3 扩展。
  defp settle_run_failed(state, reason, reason_codes) do
    log_run_failed(state, reason, reason_codes)

    turn_result =
      state.run |> safe_failure_turn_result(reason) |> preserve_committed_results(state)

    {turn_result, trace} = TraceWriter.record_run_failure(state.run, turn_result)

    prepare = fn committed, effective, _persisted ->
      next =
        committed
        |> put_run_status(:failed)
        |> put_run_phase(:stopped)
        |> maybe_store_final_turn_result(effective)
        |> emit(:run_failed, failure_author_summary(reason), reason_codes, [], %{
          turn_result: effective
        })

      {next, []}
    end

    case commit_result(state, %{state.run | status: :failed}, turn_result, trace, prepare) do
      {:ok, committed} -> committed
      {:error, _commit_reason} -> settle_commit_failed(state, reason, reason_codes, false)
    end
  end

  defp preserve_committed_results(result, state) do
    refs =
      state.events
      |> Enum.filter(&(&1.event_type in [:artifact_created, :turn_result_ready]))
      |> Enum.map(
        &(get_in(&1.payload, [:turn_result, :turn_id]) ||
            get_in(&1.payload, ["turn_result", "turn_id"]))
      )
      |> Enum.reject(&is_nil/1)
      |> Enum.uniq()

    current =
      TurnBinding.checkpoint_turn_id(
        state.run,
        :failure,
        TurnInteractionService.input_ref(state.run)
      )

    result = Map.put(result, :turn_id, current)
    preserve_result_refs(result, state, refs)
  end

  defp preserve_result_refs(result, _state, []), do: result

  defp preserve_result_refs(result, state, refs) do
    turn =
      if result.turn_id in refs,
        do: "#{result.turn_id}:failure:#{state.next_sequence}",
        else: result.turn_id

    result
    |> Map.put(:turn_id, turn)
    |> Map.put(:assistant_message, %{text: "本次操作未完成，运行已停止。此前已提交的结果仍保留，请查看原记录后决定下一步。"})
    |> Map.update!(
      :trace_summary,
      &Map.merge(&1, %{
        effect_scope: "current_operation",
        prior_committed_result_refs: refs,
        no_write_reason: "failed operation did not revoke prior committed results"
      })
    )
  end

  # provider 错误契约形状（Gateway execution_error：%{type:, message:}）判定失败家族。
  # 判断结构不可解析（ADR-0025 判断①单调用纠错重试后仍坏）= provider 输出契约违约，
  # 与帧纪元 :frame_contract_invalid 同格——作者应得到"格式不符合契约，请重试"。
  defp provider_failure_reason?({:judgment_decision_unparseable, _fragment}), do: true

  # Q3a：语义矛盾重试后仍矛盾 = 同族输出违约（缺口诚实律降级，不裸崩 run）。
  defp provider_failure_reason?({:judgment_semantic_conflict, _fragment}), do: true

  defp provider_failure_reason?(reason),
    do: is_map(reason) and is_atom(Map.get(reason, :type))

  defp failure_family_reason_codes({family, _reason})
       when family in [:judgment_protocol_violation, :agent_plan_protocol_violation],
       do: ["protocol_violation", Atom.to_string(family)]

  defp failure_family_reason_codes({:author_content_registration_invalid, reason}),
    do: ["author_content_registration_invalid", Atom.to_string(reason)]

  defp failure_family_reason_codes({:judgment_output_conflict, reason}),
    do: ["judgment_output_conflict", Atom.to_string(reason)]

  defp failure_family_reason_codes({:pending_artifact_execution_failed, _tool, _trace}),
    do: ["pending_artifact_execution_failed"]

  # B22：超时按"哪一层没有进展"给出可检索的原因码（作者安全：只用结构类别）。
  defp failure_family_reason_codes(%{type: :timeout, details: %{timeout_kind: kind}})
       when kind in [:connection_stall, :stream_interrupted, :deadline] do
    ["provider_error", "provider_timeout_#{kind}"]
  end

  defp failure_family_reason_codes(reason) do
    if provider_failure_reason?(reason), do: ["provider_error"], else: []
  end

  defp failure_author_summary({family, _reason})
       when family in [:judgment_protocol_violation, :agent_plan_protocol_violation],
       do: "模型输出未通过操作契约校验，本轮已安全停止。"

  defp failure_author_summary({:author_content_registration_invalid, _}),
    do: "原文登记未通过校验，本轮已安全停止。"

  defp failure_author_summary({:judgment_output_conflict, _}),
    do: "回复与本轮要求不一致，已停止生成候选。"

  # B22：作者可见摘要只讲结构性事实（无进展类别/字数），不携带 provider 原始载荷。
  defp failure_author_summary(%{type: :timeout, details: %{timeout_kind: :connection_stall}}) do
    "模型在限定的等待时间内没有任何输出（可能仍在排队或预填充），本轮运行已安全停止。"
  end

  defp failure_author_summary(%{
         type: :timeout,
         details: %{timeout_kind: :stream_interrupted, output_chars: chars}
       })
       when is_integer(chars) do
    "模型输出中途中断（已生成 #{chars} 字），本轮运行已安全停止。"
  end

  defp failure_author_summary(%{type: :timeout, details: %{timeout_kind: :deadline}}) do
    "模型调用超过部署侧配置的总时长上限，本轮运行已安全停止。"
  end

  defp failure_author_summary(reason) do
    if provider_failure_reason?(reason) do
      "模型调用失败，本轮运行已安全停止。"
    else
      "本轮运行执行失败，已安全停止。"
    end
  end

  defp safe_failure_turn_result(
         %AgentRun{} = run,
         {:pending_artifact_execution_failed, tool, trace}
       ) do
    run
    |> safe_failure_turn_result({:pending_artifact_invalid, :revision_failed})
    |> put_in([:truthfulness, :tool_called], true)
    |> put_in([:truthfulness, :tool_name], tool)
    |> put_in([:trace_summary, :trace_ref], trace)
    |> put_in([:assistant_message, :text], "修订未能生成有效的新稿。你的输入已保留，本次没有改变原稿或写入作品事实，可以稍后重试。")
  end

  defp safe_failure_turn_result(%AgentRun{} = run, reason) do
    %{
      schema_version: "3.0-draft",
      turn_id: TurnBinding.checkpoint_turn_id(run, :failure),
      assistant_message: %{text: failure_fallback_message(reason)},
      ui_cards: [],
      phase: "failed",
      # ADR-0006 #2（B13b BB-4，2026-10-23 作者拍板方案 A）：run 失败兜底 TurnResult
      # 是「失败但可恢复」（作者可重试/继续对话）；phase 仍 failed、run 级 status
      # 仍 :failed——重试是新一轮 run，不是恢复同一 run。
      status: "failed_recoverable",
      trace_summary: %{
        decision_type: :run_failed,
        no_write_reason: "run failed before producing any adoptable output"
      },
      truthfulness: %{
        tool_called: false,
        artifact_adopted: false,
        production_write_performed: false
      }
    }
  end

  defp failure_fallback_message(:interaction_persistence_failed),
    do: "本轮结果未能保存，已停止发布成功结果。请稍后重试。"

  defp failure_fallback_message({family, _reason})
       when family in [:judgment_protocol_violation, :agent_plan_protocol_violation],
       do: "模型返回的操作或来源没有通过校验，纠正后仍不符合约束。原请求已保留；没有生成候选或写入作品事实，可以调整请求后重试。"

  defp failure_fallback_message({:author_content_registration_invalid, reason}),
    do: AuthorContentRegistration.author_registration_failure_message(reason)

  defp failure_fallback_message({:judgment_output_conflict, _}),
    do: "模型回复与本轮要求不一致，纠正后仍未通过校验。你的输入已保留；没有生成候选或写入作品事实，可以继续对话。"

  defp failure_fallback_message({:pending_artifact_invalid, _}),
    do: "这次候选处理未完成，目标可能已被处理或修订未成功。没有据此采纳或写入作品事实，请核对当前候选后继续。"

  defp failure_fallback_message(reason) do
    if provider_failure_reason?(reason) do
      NovelApplication.Planner.provider_failure_fallback_message(reason)
    else
      "本轮运行遇到内部错误，已安全停止。没有创建待采纳内容，也没有写入作品事实。你可以重试，或继续对话。"
    end
  end

  defp refresh_main_plan_progress(state) do
    run =
      NovelApplication.AgentObservationAssembler.refresh_main_plan(state.run, state.observations)

    %{state | run: run}
  end

  # The accepted plan and its author-visible event share the result transaction.
  defp maybe_emit_accepted_plan(state, %AgentNextStepDecision{} = decision),
    do: emit_plan_event(state, state, decision)

  defp maybe_emit_accepted_plan(state, _decision), do: state

  defp maybe_emit_loop_decision(state, %AgentNextStepDecision{} = decision) do
    emit(
      state,
      :evaluation_made,
      reasoning_visibility(decision),
      decision.summary,
      ["agent_step_evaluated" | decision.reason_codes],
      [decision.decision_id],
      reasoning_payload(
        state.run,
        decision,
        :evaluation_made,
        AgenticNextStepPlanner.plan_cursor(state.stage_state)
      )
    )
  end

  defp maybe_emit_loop_decision(state, _decision), do: state

  defp maybe_apply_loop_status(state, :completed, %AgentNextStepDecision{} = decision) do
    state
    |> put_run_status(:completed)
    |> put_run_phase(:stopped)
    |> emit(
      :run_completed,
      "AgentRun 已完成。",
      if(decision.decision_type == :goal_satisfied,
        do: ["goal_satisfied", "agent_loop_completed"],
        else: ["agent_loop_completed"]
      ),
      [
        decision.decision_id
      ]
    )
  end

  defp maybe_apply_loop_status(state, :awaiting_author, %AgentNextStepDecision{} = decision) do
    state
    |> put_run_status(:awaiting_author)
    |> put_run_phase(:stopped)
    |> emit(
      :awaiting_author,
      decision.summary,
      Enum.uniq(["agent_loop_awaiting_author" | List.wrap(decision.reason_codes)]),
      [decision.decision_id]
    )
  end

  defp maybe_apply_loop_status(state, _status, _decision), do: state

  defp maybe_mark_step_completed(state, %AgentStep{} = step) do
    consumed = state.run.consumed_budget

    run = %{
      state.run
      | current_step_ref: nil,
        completed_step_refs: state.run.completed_step_refs ++ [step.step_id],
        consumed_budget: %{consumed | steps: consumed.steps + 1}
    }

    %{state | run: run}
  end

  defp maybe_mark_step_completed(state, _step), do: state

  # B28 T4 R10：no_progress 停等不能只留泛化句。作者可见 summary 由最后可用观察
  # 机械派生（缺什么/为何不能执行/可做什么）；无可用观察时退化为既有诚实兜底句。
  # 只替换终止文案，不改变 no_progress 语义（状态/零写入/零候选均不变）。
  defp apply_progress_signature(state, signature, observations)
       when is_binary(signature) and signature != "",
       do: apply_progress_signature(state, [signature], observations)

  # A batch advances only if at least one actual observation supplies new evidence.
  defp apply_progress_signature(state, signatures, observations)
       when is_list(signatures) and signatures != [] do
    signatures = MapSet.new(signatures)

    if MapSet.subset?(signatures, state.progress_signatures) do
      clarification =
        NovelApplication.NoProgressClarification.derive(observations, state.events)

      state
      |> put_run_status(:awaiting_author)
      |> put_run_phase(:stopped)
      |> emit(
        :awaiting_author,
        clarification.summary,
        Enum.uniq(["no_progress" | clarification.reason_codes]),
        [],
        no_progress_event_payload(clarification)
      )
      |> persist_run_state()
    else
      %{state | progress_signatures: MapSet.union(state.progress_signatures, signatures)}
    end
  end

  defp apply_progress_signature(state, _signature, _observations), do: state

  defp no_progress_event_payload(%{source: :observation, observation: observation}) do
    %{
      stage: :no_progress_stopped,
      clarification_source: "last_exploration_observation",
      observation_tool: observation.tool,
      observation_outcome: observation.outcome
    }
  end

  defp no_progress_event_payload(_clarification) do
    %{stage: :no_progress_stopped, clarification_source: "generic"}
  end

  defp no_progress_stopped?(state) do
    state.run.status == :awaiting_author and state.run.phase == :stopped
  end

  defp steer_revision(%{run: %{interrupt_state: %{status: :steer_requested}} = run}, decision) do
    if not plan_revised?(decision) and
         AgentNarrativeSource.provider_output_source?(decision.narrative_source) do
      %{
        decision
        | reason_codes: Enum.uniq(["steer_replan" | decision.reason_codes]),
          evaluation_of_last: %{advanced: false, plan_holds: false, new_constraint: run.goal.text},
          plan_revision: %{revision_reason: decision.summary}
      }
    else
      decision
    end
  end

  defp steer_revision(_state, decision), do: decision

  defp add_observations(state, observations) when is_list(observations) do
    valid = Enum.filter(observations, &match?(%AgentObservation{}, &1))
    %{state | observations: state.observations ++ valid}
  end

  defp merge_stage_state(state, stage_state) when is_map(stage_state) do
    delta =
      Map.drop(stage_state, [
        :provider_call_count,
        "provider_call_count",
        :tool_call_count,
        "tool_call_count"
      ])

    %{state | stage_state: Map.merge(state.stage_state, delta)}
  end

  defp merge_stage_state(state, _stage_state), do: state

  defp maybe_store_final_turn_result(state, turn_result) when is_map(turn_result),
    do: %{state | final_turn_result: turn_result}

  defp maybe_store_final_turn_result(state, _turn_result), do: state

  defp emit_observations(state, observations) when is_list(observations) do
    Enum.reduce(observations, state, fn
      %AgentObservation{} = observation, acc ->
        emit(
          acc,
          :exploration_observed,
          :developer,
          observation.summary,
          ["exploration_observed", "agent_observation_fact"],
          [observation.observation_id],
          %{
            stage: :exploration_observed,
            observation_ref: observation.observation_id,
            observation_type: observation.observation_type,
            source_ref: observation.source_ref,
            evidence_refs: observation.evidence_refs,
            confidence: observation.confidence
          }
        )

      _observation, acc ->
        acc
    end)
  end

  defp add_pending_artifacts(state, refs) when is_list(refs) do
    run = %{state.run | pending_artifact_refs: Enum.uniq(state.run.pending_artifact_refs ++ refs)}
    %{state | run: run}
  end

  defp maybe_emit_artifact_created(state, [_ | _] = refs, turn_result) when is_map(turn_result) do
    emit(
      state,
      :artifact_created,
      "已生成待采纳候选。",
      ["artifact_created"],
      refs,
      delivery_event_payload(turn_result)
    )
  end

  defp maybe_emit_artifact_created(state, _refs, _turn_result), do: state

  defp maybe_emit_turn_result(state, [], turn_result) when is_map(turn_result) do
    emit(
      state,
      :turn_result_ready,
      "本轮回应已完成。",
      ["turn_result_ready"],
      [],
      delivery_event_payload(turn_result)
    )
  end

  defp maybe_emit_turn_result(state, _refs, _turn_result), do: state

  # The result is already bound by the existing delivery transaction. Keep only
  # its actual row identity beside the private result for the public event view.
  defp delivery_event_payload(result) do
    identity = Map.get(result, :interaction_id) || Map.get(result, "interaction_id")

    if is_binary(identity) and identity != "",
      do: %{turn_result: result, interaction_id: identity},
      else: %{turn_result: result}
  end

  defp put_interrupt(state, status) do
    %{
      state
      | run: %{
          state.run
          | interrupt_state: %{
              status: status,
              requested_at: DateTime.utc_now() |> DateTime.to_iso8601()
            }
        }
    }
  end

  defp clear_interrupt(state) do
    %{
      state
      | run: %{
          state.run
          | interrupt_state: %{status: :none, requested_at: nil}
        }
    }
  end

  defp put_run_status(state, status), do: %{state | run: %{state.run | status: status}}
  defp put_run_phase(state, phase), do: %{state | run: %{state.run | phase: phase}}

  defp pause_now(state) do
    state
    |> put_run_status(:paused)
    |> put_run_phase(:stopped)
    |> emit(:run_paused, "AgentRun 已暂停。", ["pause_completed"])
    |> persist_run_state()
  end

  defp cancel_now(state) do
    before =
      %{state | defer_delivery: true, recovery_hold: nil}
      |> put_run_status(:cancelled)
      |> put_run_phase(:stopped)

    next =
      emit(before, :run_cancelled, "AgentRun 已取消。", [
        "cancel_completed",
        "provider_execution_cancelled"
      ])

    result =
      case commit_units(next, []) do
        {:ok, committed} ->
          publish_committed_events(before, committed)

        {:error, _reason} ->
          publish_events_only(before, next)
      end

    _ = TurnInteractionService.record_status(next.run, next.interaction_store)
    result
  end

  defp request_provider_cancellation(state, reason) do
    Execution.cancel(state.provider_cancellation_token, reason)
    state
  end

  defp pause_requested?(state), do: state.run.interrupt_state.status == :pause_requested
  defp cancel_requested?(state), do: state.run.interrupt_state.status == :cancel_requested

  defp blocking_interrupt_requested?(state),
    do: pause_requested?(state) or cancel_requested?(state)

  # 仅 paused 可 resume（DS03）：awaiting_author 的恢复入口是非空 steer / 绑定
  # action（见 handle_call resume 分支的拒绝语义与 steer 的 resume_after_steer）。
  defp resumable?(state),
    do: state.run.status == :paused and is_nil(state.current_task_ref)

  # awaiting_author 是系统主动交还作者的决策点。作者补充新方向后，同一 run 必须
  # 重新进入判断，而不是继续消费上一次的 settled/context/checkpoint；goal.version
  # 已变化，旧 progress signature 也不能把新目标误判为重复空转。已完成 steps、
  # observations 与 pending artifacts 保留，符合 steer 的 Observation 保留语义。
  # B17：writer 连续超时导致计划耗尽后，作者点「先写第一场（500 字）」的 scoped
  # steer 必须能让同一 run 重新走一次有界判断/产出；否则继续按旧预算重放
  # “计划耗尽”只会再次停等。这里只在最近一次 awaiting 事件确为 writer_timeout 时
  # 追加一次 replan 预算，且由作者显式操作触发，不自动重试、不新建 run。
  # B23 CP5：计划耗尽停等（plan_exhausted_without_completion，无 writer_timeout）
  # 同样会让同一 run 的下一步判断立刻撞回同一停等点。作者显式给出方向后，在同一
  # run 内追加一次有界 replan/provider/tool 预算（同 writer_timeout 做法），使补充
  # 后能真正重试一次；仍不自动重试、不新建 run。grant 留结构化业务日志，供外部
  # 验收用 app JSONL 证明「作者补充后同一 run 获得重试预算」。
  defp maybe_grant_writer_timeout_retry(%AgentRun{status: :awaiting_author} = run, events)
       when is_list(events) do
    reason_codes = AgentRunRecoveryPolicy.latest_awaiting_reason_codes(events)

    with retry_reason when is_binary(retry_reason) <- retry_grant_reason(reason_codes),
         {:ok, budget, added} <- AgentRunBudget.authorized_steer_retry(run) do
      {%{run | budget: budget},
       %{retry_reason: retry_reason, reason_codes: reason_codes, added: added, budget: budget}}
    else
      _ -> {run, nil}
    end
  end

  defp maybe_grant_writer_timeout_retry(run, _events), do: {run, nil}

  defp retry_grant_reason(reason_codes) when is_list(reason_codes) do
    cond do
      "writer_timeout" in reason_codes -> "writer_timeout"
      "plan_exhausted_without_completion" in reason_codes -> "plan_exhausted_without_completion"
      "replan_budget_exhausted" in reason_codes -> "replan_budget_exhausted"
      true -> nil
    end
  end

  defp retry_grant_reason(_reason_codes), do: nil

  defp maybe_prepare_awaiting_author_steer(state, true) do
    stage_state =
      state.stage_state
      |> Map.drop([
        :judgment_settled,
        "judgment_settled",
        :quality_feedback,
        "quality_feedback",
        :judgment_context,
        :pending_artifact_request,
        "pending_artifact_request",
        :pending_artifact_tool,
        "pending_artifact_tool",
        "judgment_context",
        :judgment_input,
        "judgment_input"
      ])

    %{
      state
      | stage_state: stage_state,
        progress_signatures: MapSet.new(),
        final_turn_result: nil
    }
  end

  defp maybe_prepare_awaiting_author_steer(state, false), do: state

  defp maybe_resume_after_steer(state, true) do
    state
    |> put_run_status(:running)
    |> put_run_phase(:executing)
    |> emit(
      :run_resumed,
      "已收到调整，正在按新方向继续。",
      ["steer_requested", "resume_after_steer"]
    )
  end

  defp maybe_resume_after_steer(state, false), do: state

  defp terminal?(state), do: state.run.status in [:completed, :cancelled, :failed]

  defp emit(state, type, summary, reason_codes),
    do: emit(state, type, summary, reason_codes, [], %{})

  defp emit(state, type, summary, reason_codes, refs),
    do: emit(state, type, summary, reason_codes, refs, %{})

  defp emit(state, type, summary, reason_codes, refs, payload) do
    emit(state, type, :author, summary, reason_codes, refs, payload)
  end

  defp emit(state, type, visibility, summary, reason_codes, refs, payload) do
    sequence = state.event_sequence + 1

    {:ok, event} =
      AgentEvent.new(%{
        event_id: "evt_#{state.run.run_id}_#{sequence}",
        run_ref: state.run.run_id,
        step_ref: state.run.current_step_ref,
        sequence: sequence,
        event_type: type,
        visibility: visibility,
        summary: summary,
        reason_codes: reason_codes,
        refs: refs,
        payload:
          AgentEvent.round_payload(
            type,
            sequence,
            reason_codes,
            payload,
            state.events,
            state.run.goal.version
          ),
        emitted_at: DateTime.utc_now()
      })

    unless state.defer_delivery do
      publish_event(event, state)
      persist_event(event)
    end

    %{state | event_sequence: sequence, events: state.events ++ [event]}
  end

  # 唯一发布边界：按真实 run 的 work/session 分发，不再由 run 持有 sink。
  defp publish_event(event, state) do
    AgentEventPublisher.publish(event, state.run)
  end

  defp publish_startup_events(state) do
    Enum.each(state.events, &publish_event(&1, state))
    %{state | defer_delivery: false}
  end

  defp publish_committed_events(before, after_state) do
    after_state.events
    |> Enum.drop(length(before.events))
    |> Enum.each(&publish_event(&1, after_state))

    %{after_state | defer_delivery: false}
  end

  # Reconnect notice is sent by the joining channel; actual transitions reach all subscribers.
  defp publish_recovery_transitions(before, next) do
    next.events
    |> Enum.drop(length(before.events))
    |> Enum.reject(&(&1.event_type == :run_resumed))
    |> Enum.each(&publish_event(&1, next))

    next
  end

  defp finish_interrupt(state) do
    cond do
      cancel_requested?(state) -> cancel_now(state)
      state.recovery_hold -> finish_recovery_hold(state)
      pause_requested?(state) and not terminal?(state) -> pause_now(state)
      true -> state
    end
  end

  defp finish_recovery_hold(state) do
    case AgentRunRecovery.live(state, %{}) do
      {:ok, {next, _event, _task, _usage}} -> publish_committed_events(state, next)
      {:error, _reason} -> state
    end
  end

  defp persist_run_state(%{defer_delivery: true} = state), do: state

  defp persist_run_state(%{run: %AgentRun{} = run} = state) do
    TurnInteractionService.record_status(run, state.interaction_store)

    # 运行快照按 GenServer 命令序同步写入，避免旧异步快照覆盖已提交的问题/答复版本。
    # 这里是普通非结果快照，仍只保留既有 best-effort 语义；结果交付的完整事件
    # 由 commit_units/2 与同一事务提交。
    with {:ok, snapshot} <- AgentRunPersistence.snapshot(run, state, :status_snapshot),
         :ok <- persist(fn -> AgentRunPersistence.commit(snapshot) end) do
      state
    else
      _reason -> state
    end
  end

  defp persist_run_state(state), do: state

  defp persist_event(%AgentEvent{}), do: :ok

  defp persist(fun) when is_function(fun, 0) do
    case fun.() do
      {:ok, _record} -> :ok
      _other -> :error
    end
  rescue
    _error -> :error
  catch
    :exit, _reason -> :error
  end

  defp snapshot(state) do
    %{
      run: state.run,
      events: state.events,
      observations: state.observations,
      stage_state: state.stage_state,
      final_turn_result: state.final_turn_result,
      current_task?: state.current_task_ref != nil,
      remaining_steps: remaining_steps(state.run)
    }
  end

  defp remaining_steps(%AgentRun{} = run), do: AgentRun.remaining_steps(run)

  defp budget_exhausted_outcome(state) do
    run = state.run
    plan_steps = budget_plan_steps(run)

    if plan_steps == [] do
      {"AgentRun 已达到预算上限。", ["budget_exhausted"]}
    else
      remaining_lines = remaining_step_lines(remaining_plan_steps(state))

      summary =
        "AgentRun 预算不足：计划 #{length(plan_steps)} 步，执行预算剩余 #{remaining_steps(run)} 步。" <>
          remaining_steps_section(remaining_lines) <>
          "请选择接下来执行几步，或终止任务。"

      {summary, ["budget_exhausted", "plan_budget_shortfall"]}
    end
  end

  defp budget_plan_steps(%{profile_ref: "judgment_loop_v1"} = run),
    do: plan_steps_from_plan(NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run))

  defp budget_plan_steps(run), do: plan_steps_from_plan(run.plan)

  defp remaining_plan_steps(%{run: %{profile_ref: "judgment_loop_v1"} = run} = state) do
    current =
      NovelApplication.AgentObservationAssembler.refresh_main_plan(run, state.observations)

    selected =
      NovelApplication.AgentObservationAssembler.budget_selection(current, state.stage_state)

    case NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(current) do
      nil -> []
      plan -> (selected || plan.steps) |> Enum.reject(&(&1.status == "done"))
    end
  end

  defp remaining_plan_steps(state) do
    state.run.plan
    |> plan_steps_from_plan()
    |> Enum.drop(AgenticNextStepPlanner.plan_cursor(state.stage_state))
  end

  defp remaining_steps_section([]), do: ""

  defp remaining_steps_section(lines) do
    "\n接下来可选步骤：\n" <> Enum.join(lines, "\n") <> "\n"
  end

  defp remaining_step_options(plan_steps) do
    Enum.map(plan_steps, fn step ->
      %{
        step_ref: plan_step_ref(step),
        description: map_value(step, :description) || plan_step_ref(step)
      }
    end)
  end

  defp remaining_step_lines(plan_steps) do
    plan_steps
    |> Enum.take(5)
    |> Enum.with_index(1)
    |> Enum.map(fn {step, index} ->
      description =
        map_value(step, :description) || map_value(step, :step_id) ||
          map_value(step, :step_ref) || "下一步"

      "#{index}. #{description}"
    end)
  end

  defp collect_selection_artifact_result(state, turn_result) when is_map(turn_result) do
    pending = get_in(turn_result, [:adoption_state, :pending]) || []

    if selection_scope(state) && pending != [] do
      results = Map.get(state.stage_state, :selection_artifact_results, [])

      %{
        state
        | stage_state:
            Map.put(state.stage_state, :selection_artifact_results, results ++ [turn_result])
      }
    else
      state
    end
  end

  defp collect_selection_artifact_result(state, _turn_result), do: state

  defp selection_scope(%{run: %{profile_ref: "judgment_loop_v1"} = run, stage_state: stage}) do
    if is_list(NovelApplication.AgentObservationAssembler.budget_selection(run, stage)),
      do: stage.selection_scope
  end

  defp selection_scope(state) do
    case Map.get(state.stage_state, :selection_scope) do
      %{remaining_steps: [_ | _]} = scope -> scope
      _ -> nil
    end
  end

  defp completed_selection(%{run: %{profile_ref: "judgment_loop_v1"} = run} = state, _, _) do
    if NovelApplication.AgentObservationAssembler.budget_selection(run, state.stage_state) == [] do
      remaining =
        remaining_plan_steps(%{
          state
          | stage_state: Map.delete(state.stage_state, :selection_scope)
        })

      if remaining != [], do: %{remaining_steps: remaining, main_plan: true}
    end
  end

  defp completed_selection(state, loop_status, turn_result) do
    if loop_status == :completed or turn_result_status(turn_result) == "completed",
      do: selection_scope(state)
  end

  defp turn_result_status(result) when is_map(result) do
    result[:status] || result["status"]
  end

  defp turn_result_status(_result), do: nil

  defp prepare_selection_checkpoint(state, %{remaining_steps: remaining} = scope) do
    artifact_results = Map.get(state.stage_state, :selection_artifact_results, [])

    stage =
      state.stage_state
      |> Map.drop([:selection_scope, :selection_artifact_results])
      |> Map.put(:scope_checkpoint, true)

    state =
      if Map.get(scope, :main_plan),
        do: %{state | stage_state: Map.drop(stage, [:quality_feedback, :judgment_settled])},
        else: %{
          state
          | run: replace_plan_steps(state.run, remaining),
            stage_state: Map.put(stage, :agent_plan_cursor, 0)
        }

    summary =
      "已执行选中的步骤。\n" <>
        remaining_steps_section(remaining_step_lines(remaining))

    turn_result =
      state
      |> budget_shortfall_turn_result(summary)
      |> merge_checkpoint_artifacts(artifact_results)

    state
    |> put_run_status(:awaiting_author)
    |> put_run_phase(:stopped)
    |> maybe_store_final_turn_result(turn_result)
    |> emit(:awaiting_author, summary, ["scope_checkpoint", "plan_budget_shortfall"], [], %{
      turn_result: turn_result
    })
  end

  defp merge_checkpoint_artifacts(turn_result, []), do: turn_result

  defp merge_checkpoint_artifacts(turn_result, artifact_results) do
    pending =
      for result <- artifact_results,
          entry <- get_in(result, [:adoption_state, :pending]) || [] do
        Map.put(entry, :source_turn_ref, map_value(entry, :source_turn_ref) || result.turn_id)
      end

    cards = Enum.flat_map(artifact_results, fn result -> Map.get(result, :ui_cards, []) end)

    actions =
      artifact_results
      |> Enum.flat_map(fn result -> Map.get(result, :available_actions, []) end)
      |> Enum.filter(&(Map.get(&1, :action_type) in ["accept", "discard", "edit_then_accept"]))

    message =
      if pending == [] do
        turn_result.assistant_message.text
      else
        turn_result.assistant_message.text <> "\n选中步骤已生成待采纳草稿，请审阅。"
      end

    turn_result
    |> Map.put(:assistant_message, %{text: message})
    |> Map.put(:ui_cards, turn_result.ui_cards ++ cards)
    |> Map.put(:adoption_state, %{pending: pending, resolved: []})
    |> Map.update(:available_actions, actions, fn existing ->
      (existing ++ actions) |> Enum.uniq_by(& &1.action_id)
    end)
  end

  # S7（ADR-0024）：预算缺口不是「run 停了但没有下文」。同一 await 事件携带
  # 作者决策面 TurnResult；动作只做显式预算授权，不自动扩预算，不绕过绝对硬上限。
  defp settle_budget_shortfall(state, summary, reason_codes, required_tools \\ 0) do
    run = %{state.run | status: :awaiting_author}
    turn_result = budget_shortfall_turn_result(state, summary, required_tools)

    prepare = fn committed, effective, _persisted ->
      next =
        committed
        |> put_run_status(:awaiting_author)
        |> put_run_phase(:stopped)
        |> maybe_store_final_turn_result(effective)
        |> emit(:awaiting_author, summary, reason_codes, [], %{turn_result: effective})

      {next, []}
    end

    case commit_result(state, run, turn_result, nil, prepare) do
      {:ok, committed} ->
        committed

      {:error, _reason} ->
        settle_commit_failed(state, :interaction_persistence_failed, [
          "budget_checkpoint_persistence_failed"
        ])
    end
  end

  defp budget_shortfall_turn_result(state, summary, required_tools \\ 0) do
    run = state.run
    plan_steps = budget_plan_steps(run)
    remaining = remaining_plan_steps(state)

    %{
      schema_version: "3.0-draft",
      turn_id: TurnBinding.checkpoint_turn_id(run, :budget),
      assistant_message: %{text: summary},
      ui_cards: [],
      phase: "awaiting_author",
      status: "awaiting_author",
      next_action: "author_budget_recovery",
      plan_step_selection: remaining_step_options(remaining),
      available_actions: budget_recovery_actions(state, remaining, required_tools),
      trace_summary: %{
        decision_type: :plan_budget_shortfall,
        plan_step_count: length(plan_steps),
        required_tool_calls: required_tools,
        remaining_steps: remaining_steps(run)
      },
      truthfulness: %{
        tool_called: false,
        artifact_adopted: false,
        production_write_performed: false
      }
    }
  end

  defp budget_recovery_actions(state, plan_steps, required_tools) do
    run = state.run
    anchor = AgentEvent.round_start_sequence(state.events)

    case AgentRunBudget.provider_usage(run.run_id, run.budget) do
      {:ok, usage} ->
        pending = length(plan_steps)

        selection_actions =
          if pending > 1 and selectable_recovery?(run, usage, plan_steps, required_tools),
            do: [:selected_steps],
            else: []

        expansion_actions =
          pending
          |> budget_modes()
          |> Enum.uniq()
          |> Enum.flat_map(
            &authorized_recovery_action(run, usage, plan_steps, &1, required_tools)
          )

        Enum.map(
          selection_actions ++ expansion_actions,
          &AgentRunRecoveryPolicy.budget_action(run, anchor, &1)
        )

      {:error, _reason} ->
        []
    end
  end

  # 显式整数分档（不用 min/range 推导），否则 dialyzer 会把 modes 元素类型收窄成
  # 仅 atom，误判 tuple 模式分支不可达；分档口径与 §agentRunBudget 动作契约一致。
  defp budget_modes(pending) do
    [:next_step] ++
      Enum.map(steps_count_modes(pending), &{:steps, &1}) ++
      Enum.map(single_step_count_modes(pending), &{:single_step, &1}) ++
      if(pending > 1, do: [:remaining_plan], else: [])
  end

  defp steps_count_modes(pending) do
    cond do
      pending > 3 -> [2, 3]
      pending == 3 -> [2]
      true -> []
    end
  end

  defp single_step_count_modes(pending) do
    cond do
      pending > 2 -> [2, 3]
      pending > 1 -> [2]
      true -> []
    end
  end

  defp authorized_recovery_action(run, usage, plan_steps, mode, required_tools) do
    {scope, grant_mode, demand} = recovery_grant_scope(plan_steps, mode, required_tools)

    case AgentRunBudget.authorized_expand(
           run.budget,
           run.consumed_budget,
           usage,
           scope,
           grant_mode,
           demand
         ) do
      {:ok, _budget} -> [mode]
      {:error, _reason} -> []
    end
  end

  defp selectable_recovery?(run, usage, plan_steps, required_tools) do
    Enum.any?(Enum.with_index(plan_steps, 1), fn {_step, index} ->
      authorized_recovery_action(run, usage, plan_steps, {:single_step, index}, required_tools) !=
        []
    end)
  end

  defp recovery_grant_scope(plan_steps, {:single_step, index}, required_tools) do
    selected = single_step_selection(plan_steps, index)
    {selected, :remaining_plan, selected_tool_demand(plan_steps, selected, required_tools)}
  end

  defp recovery_grant_scope(plan_steps, mode, required_tools),
    do: {plan_steps, mode, required_tools}

  defp single_step_selection(plan_steps, index) do
    case Enum.at(plan_steps, index - 1) do
      step when is_map(step) -> expand_selected_steps(plan_steps, [step])
      _ -> []
    end
  end

  defp selected_tool_demand([blocked_step | _], selected, required_tools) do
    if Enum.any?(selected, &(plan_step_ref(&1) == plan_step_ref(blocked_step))),
      do: required_tools,
      else: 0
  end

  defp selected_tool_demand([], _selected, _required_tools), do: 0

  defp required_tool_calls(state),
    do:
      state.final_turn_result |> meta_value(:trace_summary) |> meta_value(:required_tool_calls) ||
        0

  defp selected_steps_recovery(state, refs, input) when is_list(refs) do
    remaining = remaining_plan_steps(state)
    wanted = MapSet.new(Enum.map(refs, &to_string/1))
    selected = Enum.filter(remaining, &MapSet.member?(wanted, plan_step_ref(&1)))

    selected_refs = MapSet.new(Enum.map(selected, &plan_step_ref/1))

    if selected == [] or MapSet.size(wanted) != MapSet.size(selected_refs) do
      {:reply, {:error, :step_selection_invalid}, state}
    else
      selected = expand_selected_steps(remaining, selected)
      remaining_steps = remaining_steps_after(remaining, selected)

      apply_selection_recovery(
        state,
        selected,
        remaining_steps,
        "selected_steps",
        length(selected),
        input
      )
    end
  end

  defp expand_selected_steps(plan_steps, selected) do
    wanted = MapSet.new(selected, &plan_step_ref/1)
    expanded = expand_dependencies(plan_steps, wanted)

    plan_steps
    |> Enum.filter(&MapSet.member?(expanded, plan_step_ref(&1)))
  end

  defp remaining_steps_after(plan_steps, selected_steps) do
    selected = MapSet.new(selected_steps, &plan_step_ref/1)
    Enum.reject(plan_steps, &MapSet.member?(selected, plan_step_ref(&1)))
  end

  defp apply_selection_recovery(state, selected_steps, remaining_steps, mode, step_count, input) do
    required_tools =
      selected_tool_demand(
        remaining_plan_steps(state),
        selected_steps,
        required_tool_calls(state)
      )

    case AgentRunBudget.authorized_expand(
           state.run,
           selected_steps,
           :remaining_plan,
           required_tools
         ) do
      {:error, reason} ->
        {:reply, {:error, reason}, state}

      {:ok, budget} ->
        {run, stage} = select_plan_steps(state, selected_steps, remaining_steps)

        next = %{
          state
          | run: %{run | budget: budget},
            stage_state: Map.put(stage, :scope_checkpoint, false)
        }

        action = AgentRunRecoveryPolicy.selection(mode, step_count)

        binding =
          Map.take(stage.selection_scope, [
            :selected_step_refs,
            :plan_ref,
            :plan_version,
            :goal_version
          ])

        action = %{action | payload: Map.merge(action.payload, binding), summary: "已收到本轮选步授权。"}
        continue_with_budget(state, next, action, input)
    end
  end

  defp select_plan_steps(%{run: %{profile_ref: "judgment_loop_v1"} = run} = state, selected, _) do
    scope = %{
      goal_version: run.goal.version,
      plan_ref: run.plan_ref,
      plan_version: run.plan_version,
      selected_step_refs: Enum.map(selected, &plan_step_ref/1)
    }

    {run, Map.put(state.stage_state, :selection_scope, scope)}
  end

  defp select_plan_steps(state, selected, remaining) do
    stage =
      state.stage_state
      |> Map.put(:agent_plan_cursor, 0)
      |> Map.put(:selection_scope, %{remaining_steps: remaining})

    {replace_plan_steps(state.run, selected), stage}
  end

  defp continue_with_budget(state, next, action, input) do
    budget = next.run.budget
    receipt_id = Ecto.UUID.generate()
    source_round = AgentEvent.round_start_sequence(state.events)

    next =
      %{next | defer_delivery: true, final_turn_result: nil}
      |> clear_interrupt()
      |> put_run_status(:running)
      |> put_run_phase(:executing)
      |> emit(
        :budget_expanded,
        action.summary,
        ["author_budget_expanded" | action.reasons],
        [receipt_id],
        Map.merge(action.payload, %{
          budget: budget,
          author_action_ref: input.action_id,
          source_round_start_sequence: source_round
        })
      )

    result = %{
      run_id: next.run.run_id,
      mode: action.label,
      step_count: action.step_count,
      status: "running",
      budget: budget,
      receipt_id: receipt_id,
      source_round_start_sequence: source_round,
      round_start_sequence: next.event_sequence
    }

    result =
      Map.merge(
        result,
        Map.take(action.payload, [:selected_step_refs, :plan_ref, :plan_version, :goal_version])
      )

    commit_author_reply(state, {:reply, {:ok, result}, next, {:continue, :run_next_step}}, fn ->
      NovelApplication.ActionIdempotencyService.record_budget_receipt(input, next.run, result)
    end)
  end

  defp single_step_recovery(state, index, input) do
    remaining = remaining_plan_steps(state)

    case single_step_selection(remaining, index) do
      [_ | _] = selected ->
        rest = remaining_steps_after(remaining, selected)

        apply_selection_recovery(
          state,
          selected,
          rest,
          {:single_step, index},
          length(selected),
          input
        )

      _ ->
        {:reply, {:error, :step_index_out_of_range}, state}
    end
  end

  defp expand_dependencies(plan_steps, wanted) do
    next =
      plan_steps
      |> Enum.filter(&MapSet.member?(wanted, plan_step_ref(&1)))
      |> Enum.flat_map(fn step -> List.wrap(map_value(step, :depends_on)) end)
      |> Enum.map(&to_string/1)
      |> Enum.reject(&(&1 == ""))

    expanded = Enum.reduce(next, wanted, &MapSet.put(&2, &1))

    if MapSet.size(expanded) == MapSet.size(wanted),
      do: expanded,
      else: expand_dependencies(plan_steps, expanded)
  end

  defp replace_plan_steps(%AgentRun{} = run, steps) do
    version = run.plan_version + 1

    plan =
      run.plan
      |> Map.drop(["steps", "version"])
      |> Map.put(:steps, steps)
      |> Map.put(:version, version)

    %{run | plan: plan, plan_version: version}
  end

  defp budget_recovery_checkpoint?(state) do
    case state.final_turn_result do
      %{next_action: "author_budget_recovery"} -> true
      %{"next_action" => "author_budget_recovery"} -> true
      _ -> false
    end
  end

  defp scope_checkpoint?(state), do: Map.get(state.stage_state, :scope_checkpoint) == true

  defp execute_step_fun(step_fun, run, sequence, snapshot) when is_function(step_fun, 3),
    do: step_fun.(run, sequence, snapshot)

  defp execute_step_fun(step_fun, run, sequence, _snapshot) when is_function(step_fun, 2),
    do: step_fun.(run, sequence)

  defp execute_dynamic_next_step(planner, run, sequence, snapshot) when is_function(planner, 3) do
    planner.(run, sequence, snapshot)
    |> handle_next_step_result(run, sequence, snapshot)
  end

  defp handle_next_step_result(
         {:execute, step_fun, %AgentNextStepDecision{} = decision},
         run,
         sequence,
         snapshot
       )
       when is_function(step_fun) do
    execute_or_complete_for_candidate_budget(
      step_fun,
      decision,
      %{},
      run,
      sequence,
      snapshot
    )
  end

  defp handle_next_step_result(
         {:execute, step_fun, %AgentNextStepDecision{} = decision, meta},
         run,
         sequence,
         snapshot
       )
       when is_function(step_fun) do
    execute_or_complete_for_candidate_budget(step_fun, decision, meta, run, sequence, snapshot)
  end

  defp handle_next_step_result(
         {:complete, %AgentNextStepDecision{} = decision},
         run,
         sequence,
         snapshot
       ),
       do: handle_next_step_result({:complete, decision, %{}}, run, sequence, snapshot)

  defp handle_next_step_result(
         {:complete, %AgentNextStepDecision{} = decision, meta},
         _run,
         _sequence,
         snapshot
       ),
       do: record_terminal_decision(snapshot, decision, meta, :completed)

  defp handle_next_step_result(
         {:await_author, %AgentNextStepDecision{} = decision},
         run,
         sequence,
         snapshot
       ),
       do: handle_next_step_result({:await_author, decision, %{}}, run, sequence, snapshot)

  defp handle_next_step_result(
         {:await_author, %AgentNextStepDecision{} = decision, meta},
         _run,
         _sequence,
         snapshot
       ),
       do: record_terminal_decision(snapshot, decision, meta, :awaiting_author)

  defp handle_next_step_result({:error, reason, step_state}, _run, _sequence, _snapshot),
    do: {:error, reason, step_state}

  defp handle_next_step_result({:error, reason}, _run, _sequence, _snapshot), do: {:error, reason}

  defp handle_next_step_result(other, _run, _sequence, _snapshot),
    do: {:error, {:invalid_next_step_result, other}}

  defp execute_or_complete_for_candidate_budget(
         step_fun,
         decision,
         meta,
         _run,
         sequence,
         snapshot
       ) do
    with_recorded_plan(snapshot, decision, meta, fn accepted, accepted_meta, live_run ->
      execute_admitted_plan(step_fun, accepted, accepted_meta, live_run, sequence, snapshot)
    end)
  end

  defp execute_admitted_plan(step_fun, decision, meta, run, sequence, snapshot) do
    snapshot = AuthoringSession.execution_snapshot(%{snapshot | run: run}, meta)

    if decision.write_intent == :tentative and AgentRun.pending_artifact_budget_reached?(run) do
      stop_for_pending_artifact_budget(run, sequence, decision)
    else
      with {:ok, admitted} <- admit_step_unit(run, snapshot, decision, meta) do
        step_fun
        |> execute_step_fun(admitted, sequence, snapshot)
        |> attach_loop_decision(decision, meta)
        |> NovelApplication.AgentObservationAssembler.bind_step_delivery(
          plan_event_run(%{run: admitted}, meta),
          decision
        )
      end
    end
    |> AuthoringSession.inherit_result(meta)
  end

  defp record_terminal_decision(snapshot, decision, meta, status) do
    if plan_revised?(decision) do
      with_recorded_plan(snapshot, decision, meta, fn accepted, accepted_meta, _run ->
        terminal_decision_result(accepted, accepted_meta, status)
      end)
    else
      terminal_decision_result(decision, meta, status)
    end
  end

  defp terminal_decision_result(decision, meta, status) do
    decision
    |> terminal_next_step_result(status)
    |> attach_terminal_plan_meta(decision, meta)
  end

  defp with_recorded_plan(snapshot, decision, meta, proceed) do
    result =
      if meta_value(meta, :suppress_plan_event) == true and not plan_revised?(decision),
        do: {:ok, decision, meta, snapshot.run},
        else: snapshot.plan_admission.(decision, meta)

    case result do
      {:ok, accepted, accepted_meta, live_run} -> proceed.(accepted, accepted_meta, live_run)
      {:error, :replan_budget_exhausted} -> replan_budget_stop(decision, meta)
      {:error, reason} -> AuthoringSession.inherit_result({:error, reason}, meta)
    end
  end

  defp replan_budget_stop(decision, meta) do
    %{
      decision
      | decision_type: :await_author,
        plan_revision: nil,
        summary: "当前重规划额度已用完，请确认下一方向。",
        reason_codes: ["replan_budget_exhausted"],
        narrative_source: %{}
    }
    |> terminal_next_step_result(:awaiting_author)
    |> AuthoringSession.inherit_result(meta)
  end

  # Initial context preparation and judgment are not admitted AgentPlan units.
  # This metadata is set by the application entry point, never model output.
  defp admit_step_unit(run, _snapshot, _decision, %{execution_unit?: false}), do: {:ok, run}

  defp admit_step_unit(run, snapshot, decision, meta) do
    with {:ok, consumed} <- snapshot.execution_admission.(decision, meta) do
      {:ok, put_in(run.consumed_budget.execution_steps, consumed)}
    end
  end

  defp terminal_next_step_result(%AgentNextStepDecision{} = decision, status) do
    {:ok, %{loop_decision: decision, loop_status: status}}
  end

  defp attach_terminal_plan_meta({:ok, result}, %AgentNextStepDecision{}, meta)
       when is_map(meta) do
    {:ok,
     result
     |> maybe_attach_plan_run_patch(meta)
     |> Map.merge(Map.take(meta, [:turn_result, :decision_trace, :stage_state]))
     |> AuthoringSession.inherit_result(meta)}
  end

  defp attach_terminal_plan_meta(result, _decision, _meta), do: result

  # Only the current owner commits an accepted revision, before any revised action.
  defp record_plan_decision(state, decision, meta) do
    event_decision = decision |> decorate_plan_decision(meta) |> then(&steer_revision(state, &1))

    if plan_revised?(event_decision) do
      commit_plan_revision(state, decision, event_decision, meta)
    else
      proposed = apply_plan_navigation(state, meta)
      next = emit_plan_event(state, proposed, event_decision)
      {:reply, {:ok, decision, meta, proposed.run}, next}
    end
  end

  defp decorate_plan_decision(decision, meta) do
    %{
      decision
      | summary: meta_value(meta, :summary) || decision.summary,
        reason_codes: meta_value(meta, :reason_codes) || decision.reason_codes,
        confidence: meta_value(meta, :confidence) || decision.confidence
    }
    |> maybe_put_decision_narrative_source(meta_value(meta, :author_narrative_source))
  end

  defp commit_plan_revision(state, decision, event_decision, meta) do
    with false <- revision_committed?(state, decision),
         {:ok, run} <- AgentRunBudget.consume_replan(state.run) do
      persist_plan_revision(state, run, decision, event_decision, meta)
    else
      true -> {:reply, {:error, :replan_already_committed}, state}
      {:error, _} = error -> {:reply, error, state}
    end
  end

  defp revision_committed?(state, decision) do
    Enum.any?(
      state.events,
      &(&1.event_type == :plan_revised and
          &1.step_ref == state.run.current_step_ref and decision.decision_id in &1.refs)
    )
  end

  defp persist_plan_revision(state, run, decision, event_decision, meta) do
    version = run.plan_version + 1

    event_decision = %{
      event_decision
      | plan_revision: Map.put(event_decision.plan_revision, :plan_version, version)
    }

    meta = versioned_plan_meta(state, meta, version)

    next =
      %{
        state
        | run: %{
            run
            | plan_version: version,
              interrupt_state: %{status: :none, requested_at: nil}
          },
          defer_delivery: true
      }
      |> apply_plan_navigation(meta)
      |> AuthoringSession.execution_snapshot(meta)
      |> then(&emit_plan_event(&1, &1, event_decision))

    case commit_units(next, []) do
      {:ok, committed} ->
        accepted = %{
          decision
          | plan_revision: event_decision.plan_revision,
            evaluation_of_last: event_decision.evaluation_of_last
        }

        {:reply, {:ok, accepted, meta, committed.run}, publish_committed_events(state, committed)}

      {:error, _} ->
        {:reply, {:error, :replan_admission_persistence_failed}, state}
    end
  end

  defp versioned_plan_meta(state, meta, version) do
    plan = plan_event_run(state, meta).plan

    if is_map(plan),
      do: Map.put(meta, :agent_plan, plan |> Map.delete("version") |> Map.put(:version, version)),
      else: meta
  end

  defp plan_event_run(%{run: %AgentRun{} = run}, meta) do
    case meta_value(meta, :agent_plan) do
      plan when is_map(plan) ->
        %{
          run
          | plan: plan,
            plan_ref: plan_ref(plan) || run.plan_ref,
            plan_version: plan_version(plan) || run.plan_version
        }

      _ ->
        run
    end
  end

  defp maybe_put_decision_narrative_source(%AgentNextStepDecision{} = decision, source)
       when is_map(source) do
    %{decision | narrative_source: source}
  end

  defp maybe_put_decision_narrative_source(%AgentNextStepDecision{} = decision, _source),
    do: decision

  defp emit_plan_event(state, %{run: run, stage_state: stage_state}, decision) do
    event_type = plan_event_type(decision)

    emit(
      state,
      event_type,
      reasoning_visibility(decision),
      decision.summary,
      [plan_event_reason_code(event_type) | decision.reason_codes],
      [decision.decision_id],
      reasoning_payload(
        run,
        decision,
        event_type,
        AgenticNextStepPlanner.plan_cursor(stage_state)
      )
    )
  end

  defp plan_event_type(%AgentNextStepDecision{} = decision) do
    if plan_revised?(decision), do: :plan_revised, else: :plan_drafted
  end

  defp plan_event_reason_code(:plan_revised), do: "agent_plan_revised"
  defp plan_event_reason_code(_event_type), do: "agent_plan_drafted"

  defp reasoning_payload(%AgentRun{} = run, %AgentNextStepDecision{} = decision, stage, cursor) do
    steps = plan_steps(run, stage, cursor)

    %{
      stage: stage,
      plan_ref: run.plan_ref || plan_ref(run.plan),
      plan_version: payload_plan_version(run, decision),
      current_plan_step_ref: current_plan_step_ref(steps),
      plan_steps: steps,
      loop_decision_ref: decision.decision_id,
      loop_decision_type: decision.decision_type,
      target_tool_ref: decision.target_tool_ref,
      observation_refs: decision.observation_refs,
      evaluation_of_last: decision.evaluation_of_last,
      plan_revision: decision.plan_revision,
      revision_reason: revision_reason(decision),
      confidence: decision.confidence
    }
    |> maybe_put_author_narrative(decision)
    |> Enum.reject(fn {_key, value} -> is_nil(value) end)
    |> Map.new()
  end

  defp maybe_put_author_narrative(payload, %AgentNextStepDecision{} = decision) do
    if AgentNarrativeSource.provider_output_source?(decision.narrative_source) do
      payload
      |> Map.put(:author_narrative, decision.summary)
      |> Map.put(:author_narrative_source, decision.narrative_source)
    else
      payload
    end
  end

  defp reasoning_visibility(%AgentNextStepDecision{} = decision) do
    if AgentNarrativeSource.provider_output_source?(decision.narrative_source),
      do: :author,
      else: :developer
  end

  defp plan_revised?(%AgentNextStepDecision{
         evaluation_of_last: %{plan_holds: false},
         plan_revision: %{revision_reason: reason}
       })
       when is_binary(reason) and reason != "",
       do: true

  defp plan_revised?(_decision), do: false

  defp revision_reason(%AgentNextStepDecision{plan_revision: %{revision_reason: reason}}),
    do: reason

  defp revision_reason(_decision), do: nil

  defp payload_plan_version(_run, %AgentNextStepDecision{
         plan_revision: %{plan_version: version}
       })
       when is_integer(version) and version > 0,
       do: version

  defp payload_plan_version(run, _decision),
    do: run.plan_version || plan_version(run.plan)

  defp plan_steps(%AgentRun{} = run, stage, cursor) do
    steps = plan_steps_from_plan(run.plan)

    active_index =
      if run.profile_ref == "judgment_loop_v1",
        do: nil,
        else: active_plan_step_index(cursor, steps, stage)

    steps
    |> Enum.with_index()
    |> Enum.map(fn {step, index} ->
      %{
        step_ref: plan_step_ref(step),
        kind: step |> map_value(:kind) |> AgentRunPersistence.atom_string(),
        status: projected_plan_step_status(run, step, index, active_index, stage),
        target_tool_ref: map_value(step, :target_tool_ref),
        description: map_value(step, :description),
        success_criteria: string_list(map_value(step, :success_criteria)),
        depends_on: string_list(map_value(step, :depends_on)),
        write_intent: step |> map_value(:write_intent) |> AgentRunPersistence.atom_string(),
        risk_hint: step |> map_value(:risk_hint) |> AgentRunPersistence.atom_string(),
        exploration_query: map_value(step, :exploration_query)
      }
      |> Map.merge(AgentNextStepDecision.execution_parameters(step))
      |> Map.update(:authoring_intent, nil, &optional_atom_string/1)
      |> Enum.reject(fn {_key, value} -> is_nil(value) end)
      |> Map.new()
    end)
  end

  defp projected_plan_step_status(
         %{profile_ref: "judgment_loop_v1"},
         step,
         _index,
         _active,
         _stage
       ),
       do: AgentRunPersistence.atom_string(map_value(step, :status) || :pending)

  defp projected_plan_step_status(_run, _step, index, active, stage),
    do: AgentRunPersistence.atom_string(step_status(index, active, stage))

  defp plan_steps_from_plan(plan) when is_map(plan) do
    case Map.get(plan, :steps) || Map.get(plan, "steps") do
      steps when is_list(steps) -> steps
      _ -> []
    end
  end

  defp plan_steps_from_plan(_plan), do: []

  defp active_plan_step_index(_cursor, [], _stage), do: nil

  defp active_plan_step_index(cursor, plan_steps, :plan_drafted) do
    min(cursor, length(plan_steps) - 1)
  end

  defp active_plan_step_index(cursor, plan_steps, _stage) do
    min(max(cursor - 1, 0), length(plan_steps) - 1)
  end

  defp step_status(index, active_index, :plan_drafted) do
    cond do
      is_nil(active_index) -> :pending
      index < active_index -> :done
      index == active_index -> :active
      true -> :pending
    end
  end

  defp step_status(index, active_index, _stage) do
    cond do
      is_nil(active_index) -> :pending
      index <= active_index -> :done
      true -> :pending
    end
  end

  defp current_plan_step_ref(steps) do
    steps
    |> Enum.find(fn step -> Map.get(step, :status) == "active" end)
    |> case do
      nil -> nil
      step -> Map.get(step, :step_ref)
    end
  end

  defp plan_step_ref(step), do: map_value(step, :step_id) || map_value(step, :step_ref)

  defp plan_ref(plan) when is_map(plan), do: Map.get(plan, :plan_id) || Map.get(plan, "plan_id")
  defp plan_ref(_plan), do: nil

  defp plan_version(plan) when is_map(plan),
    do: Map.get(plan, :version) || Map.get(plan, "version")

  defp plan_version(_plan), do: nil

  defp map_value(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_value(_map, _key), do: nil

  defp optional_atom_string(nil), do: nil
  defp optional_atom_string(value), do: AgentRunPersistence.atom_string(value)

  defp meta_value(meta, key) when is_map(meta),
    do: Map.get(meta, key) || Map.get(meta, Atom.to_string(key))

  defp meta_value(_meta, _key), do: nil

  defp attach_loop_decision({:ok, result}, %AgentNextStepDecision{} = decision, meta)
       when is_map(result) do
    {:ok,
     result
     |> Map.put_new(:loop_decision, decision)
     |> maybe_attach_plan_run_patch(meta)}
  end

  defp attach_loop_decision(other, _decision, _meta), do: other

  defp maybe_attach_plan_run_patch(result, meta) when is_map(result) and is_map(meta) do
    case meta_value(meta, :agent_plan) do
      plan when is_map(plan) ->
        Map.update(result, :run_patch, plan_run_patch(plan), fn patch ->
          Map.merge(patch || %{}, plan_run_patch(plan))
        end)

      _ ->
        result
    end
  end

  defp maybe_attach_plan_run_patch(result, _meta), do: result

  defp plan_run_patch(plan) when is_map(plan) do
    %{
      plan: plan,
      plan_ref: plan_ref(plan),
      plan_version: plan_version(plan)
    }
  end

  defp stop_for_pending_artifact_budget(
         %AgentRun{} = run,
         sequence,
         %AgentNextStepDecision{} = proposed_decision
       ) do
    {:ok, decision} =
      AgentNextStepDecision.new(%{
        decision_id: "and_#{run.run_id}_#{sequence}_candidate_budget_await_author",
        run_ref: run.run_id,
        sequence: sequence,
        decision_type: :await_author,
        summary: "待采纳候选已达上限，请先处理已有候选，再决定是否继续。",
        target_tool_ref: proposed_decision.target_tool_ref,
        write_intent: :none,
        risk_hint: proposed_decision.risk_hint,
        reason_codes:
          ["candidate_budget_exhausted", "model_requested_extra_candidate"] ++
            proposed_decision.reason_codes,
        observation_refs: proposed_decision.observation_refs,
        evaluation_of_last: %{
          advanced: false,
          plan_holds: false,
          new_constraint: "pending_artifact_budget_reached"
        },
        confidence: 1.0
      })

    {:ok,
     %{
       loop_decision: decision,
       loop_status: :awaiting_author
     }}
  end

  defp step_snapshot(state, server, run_for_step) do
    %{
      run: run_for_step,
      observations: state.observations,
      events: state.events,
      stage_state: state.stage_state,
      final_turn_result: state.final_turn_result,
      provider_cancellation_token: state.provider_cancellation_token,
      provider_admission: AgentRunBudget.admission_callback(server, run_for_step),
      maintenance_commit: fn transcript, plan, candidate ->
        GenServer.call(
          server,
          {:commit_request_maintenance, run_for_step, transcript, plan, candidate},
          :infinity
        )
      end,
      tool_admission: fn actions ->
        GenServer.call(server, {:admit_tools, run_for_step, actions}, :infinity)
      end,
      execution_admission: fn decision, meta ->
        GenServer.call(server, {:admit_execution_unit, run_for_step, decision, meta}, :infinity)
      end,
      plan_admission: fn decision, meta ->
        GenServer.call(server, {:record_plan_decision, run_for_step, decision, meta}, :infinity)
      end,
      stage_sink: AgentEventPublisher.stage_sink(server, run_for_step, state.events)
    }
  end

  @stage_event_types [
    :goal_understood,
    :judgment_decided,
    :exploration_observed,
    :evaluation_made,
    :mission_derived,
    :preparation_decided,
    :gate_decided,
    :tool_started,
    :tool_completed,
    :provider_progress,
    :quality_review_started,
    :quality_finding_created
  ]

  defp normalize_stage_event(attrs) do
    type = stage_event_type(Map.get(attrs, :event_type) || Map.get(attrs, "event_type"))

    visibility =
      stage_event_visibility(Map.get(attrs, :visibility) || Map.get(attrs, "visibility"))

    summary = normalized_stage_summary(attrs)

    if type in @stage_event_types and is_binary(summary) do
      {:ok, type, visibility, summary,
       string_list(Map.get(attrs, :reason_codes) || Map.get(attrs, "reason_codes")),
       string_list(Map.get(attrs, :refs) || Map.get(attrs, "refs")),
       map_payload(Map.get(attrs, :payload) || Map.get(attrs, "payload"))}
    else
      :ignore
    end
  end

  defp normalized_stage_summary(attrs) do
    case Map.get(attrs, :summary) || Map.get(attrs, "summary") do
      summary when is_binary(summary) ->
        summary = String.trim(summary)
        if summary == "", do: nil, else: summary

      _ ->
        nil
    end
  end

  defp stage_event_type(value) when value in @stage_event_types, do: value

  defp stage_event_type(value) when is_binary(value) do
    Enum.find(@stage_event_types, &(Atom.to_string(&1) == value))
  end

  defp stage_event_type(_value), do: nil

  defp stage_event_visibility(value) when value in [:author, :developer, :internal], do: value
  defp stage_event_visibility("developer"), do: :developer
  defp stage_event_visibility("internal"), do: :internal
  defp stage_event_visibility(_), do: :author

  defp string_list(values) when is_list(values) do
    values
    |> Enum.map(&to_string/1)
    |> Enum.map(&String.trim/1)
    |> Enum.reject(&(&1 == ""))
  end

  defp string_list(_values), do: []

  defp map_payload(payload) when is_map(payload), do: payload
  defp map_payload(_payload), do: %{}

  defp via(run_id), do: {:via, Registry, {NovelApplication.AgentRunRegistry, run_id}}
end
