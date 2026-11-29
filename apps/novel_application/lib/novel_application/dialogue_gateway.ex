defmodule NovelApplication.DialogueGateway do
  @moduledoc """
  v3 对话入口。完整主链：AuthorInput → Frame → Plan → Decision → Action/Tool/Behavior → TurnResult。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.Execution
  alias NovelApplication.ActionValidator
  alias NovelApplication.ProseRevisionService
  alias NovelDomain.AuthorActionInput

  def persist_turn_trace(result, ws_id, session_id, trace_persister) do
    maybe_persist_trace(
      result,
      ws_id,
      session_id,
      trace_persister || NovelApplication.persistence_tracer()
    )
  end

  # ── trace persistence ─────────────────────────

  defp maybe_persist_trace(
         {:ok, _turn_result, _trace, _candidates, _context},
         _ws_id,
         _session_id,
         nil
       ),
       do: :ok

  defp maybe_persist_trace(
         {:ok, _turn_result, trace, _candidates, _context},
         ws_id,
         session_id,
         persister
       ) do
    with attrs <- trace_to_attrs(trace, ws_id, session_id),
         :ok <- persister.(ws_id, attrs) do
      :ok
    else
      {:error, reason} ->
        LogEmit.emit(:dialogue_gateway, :persist_trace, :error, %{
          reason_code: :persistence_failed,
          outcome_detail: changeset_error_summary(reason)
        })

        :ok
    end
  end

  defp maybe_persist_trace(_, _ws_id, _session_id, _persister), do: :ok

  @doc false
  # 持久化/广播前把 turn_result 规范化为 JSON 安全形态：confirmation 路径的 turn_result
  # 内嵌 MicroPlan 等 domain struct，而 Interaction.content 是 Ecto :map（JSON）、channel
  # broadcast 走 Jason 序列化，二者都不接受无 Encoder 的嵌套 struct（Ecto.ChangeError /
  # Protocol.UndefinedError）。只展开 Jason 不能原生编码的 struct（impl 落 Encoder.Any）；
  # DateTime/Date 等有专属 Encoder 的标量 struct 原样保留（展开反而丢 ISO8601 编码）。
  # 纯 map 路径（allow_tool/reply）经此不变。公开仅为可测（@doc false，内部用途）。
  def jsonable(value) when is_struct(value) do
    case Jason.Encoder.impl_for(value) do
      Jason.Encoder.Any -> value |> Map.from_struct() |> jsonable()
      _native_encoder -> value
    end
  end

  def jsonable(value) when is_map(value), do: Map.new(value, fn {k, v} -> {k, jsonable(v)} end)
  def jsonable(value) when is_list(value), do: Enum.map(value, &jsonable/1)
  def jsonable(value), do: value

  @doc false
  def trace_to_attrs(trace, ws_id, session_id) do
    %{
      workspace_id: ws_id,
      session_id: session_id,
      trace_id: trace.trace_id,
      turn_id: trace.turn_id,
      frame_ref: trace.frame_ref,
      plan_ref: trace.plan_ref,
      decision_type: to_string(trace.decision_type),
      no_tool_reason: trace.no_tool_reason,
      no_behavior_reason: trace.no_behavior_reason,
      no_write_reason: trace.no_write_reason,
      turn_result_ref: trace.turn_result_ref,
      replay_policy: trace.replay_policy,
      redaction_level: to_string(trace.redaction_level),
      gate_order_version: trace.gate_order_version,
      gate_result_refs: jsonable(trace.gate_result_refs),
      tool_trace_refs: jsonable(trace.tool_trace_refs),
      behavior_trace_refs: jsonable(trace.behavior_trace_refs),
      state_trace_refs: jsonable(trace.state_trace_refs),
      event_order: Enum.map(trace.event_order, &to_string/1)
    }
  end

  # ── action ingestion (VS-05) ──────────────────

  @doc """
  处理作者动作输入。

  `confirm_before_execute` / `reject_or_cancel_confirmation` 的旧同步执行支路
  已退役（VS-00L §16.14）：确认与拒绝必须经统一作者动作受理
  （`WorkspaceChannel → AuthorActionAdmission/AuthorActionConfirmation`），
  由该事务创建独立作者动作 run 并提交行为关闭事实。本入口对这些动作明确拒绝，
  不再委托受理、不同步写作品事实、不发起工具调用。
  """
  @spec handle_action(AuthorActionInput.t(), map()) ::
          {:ok, map()} | {:ok, map(), map()} | {:error, String.t()}
  def handle_action(action_input, source_turn_result) do
    handle_action(action_input, source_turn_result, Execution.dependency(purpose: :tool))
  end

  @spec handle_action(AuthorActionInput.t(), map(), Execution.dependency()) ::
          {:ok, map()} | {:ok, map(), map()} | {:error, String.t()}
  def handle_action(%AuthorActionInput{}, _source_turn_result, nil), do: provider_boundary_error()

  def handle_action(
        %AuthorActionInput{action_type: "confirm_before_execute"},
        _source_turn_result,
        _provider_execution
      ) do
    # 旧同步确认执行已退役；真实入口见 WorkspaceChannel → AuthorActionConfirmation。
    {:error, :retired_synchronous_confirmation}
  end

  def handle_action(
        %AuthorActionInput{action_type: "choose_candidate"} = action_input,
        source_turn_result,
        _provider_execution
      ) do
    NovelApplication.WorkDirectionAdoption.apply(action_input, source_turn_result)
  end

  def handle_action(
        %AuthorActionInput{action_type: "reject_or_cancel_confirmation"},
        _source_turn_result,
        _provider_execution
      ) do
    # 拒绝同样经统一作者动作受理；旧同步入口不再接受该动作。
    {:error, :retired_synchronous_confirmation}
  end

  def handle_action(
        %AuthorActionInput{action_type: "revise_from_findings"} = action_input,
        source_turn_result,
        provider_execution
      ) do
    # VS-00E CP3：按质量发现重写——校验动作非 stale/invented 后，由 ProseRevisionService
    # 调用 prose writer 产出新的 tentative 修订草稿（原草稿保留、不自动采纳，不自我递归评估）。
    case ActionValidator.validate(action_input, source_turn_result) do
      :ok -> ProseRevisionService.revise(source_turn_result, action_input, provider_execution)
      {:error, reason} -> {:error, reason}
    end
  end

  # Validating an offered payload is not execution authority. This synchronous
  # helper cannot acknowledge an action without a dedicated implementation.
  def handle_action(%AuthorActionInput{} = action_input, source_turn_result, _provider_execution) do
    case ActionValidator.validate(action_input, source_turn_result) do
      :ok -> {:error, :unsupported_author_action}
      {:error, reason} -> {:error, reason}
    end
  end

  defp provider_boundary_error do
    {:error,
     "provider execution must be explicit: inject provider execution or use the real Gateway entry"}
  end

  defp changeset_error_summary(%Ecto.Changeset{errors: errors}) when errors != [] do
    errors |> Enum.map_join("; ", fn {field, {msg, _}} -> "#{field}: #{msg}" end)
  end

  defp changeset_error_summary(other), do: inspect(other)
end
