defmodule NovelAgent.Toolbox do
  @moduledoc """
  Agent-side toolbox runtime.

  The toolbox validates registry/grants/options, runs runtime tool admission, and
  dispatches directly to creative tool adapters through one internal
  `{ToolResult, session}` pipeline. `execute/1,2` projects only the ToolResult,
  while `execute_with_session/2,3` returns the complete tuple for application
  orchestration. Artifact assembly, UI cards, available actions, and adoption
  semantics remain application responsibilities.
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.CreativeProvider.Real
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelAgent.Tools.CreativeToolAdapter
  alias NovelCommon.CapabilityRegistry
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.Contracts.ToolOutputContract
  alias NovelCommon.Contracts.ToolRequest
  alias NovelCommon.Contracts.ToolResult
  alias NovelTelemetry.LogContext

  @creative_tools ~w(character_design character_evolution plot_outline prose_writing world_building)

  @spec execute(ToolRequest.t()) :: ToolResult.t()
  def execute(%ToolRequest{} = req), do: req |> execute_with_session(nil) |> elem(0)

  @spec execute(ToolRequest.t(), Execution.dependency()) :: ToolResult.t()
  def execute(%ToolRequest{} = req, provider_execution) do
    req |> execute_with_session(provider_execution) |> elem(0)
  end

  @spec execute_with_session(ToolRequest.t(), Execution.dependency(), keyword()) ::
          {ToolResult.t(), map()}
  def execute_with_session(%ToolRequest{} = req, provider_execution, opts \\ []) do
    t0 = System.monotonic_time(:millisecond)
    LogContext.put_tool_request(req.tool_request_id)

    LogEmit.emit(:toolbox, :execute, :start, %{
      tool_name: req.tool_name,
      tool_request_id: req.tool_request_id
    })

    {result, session} =
      cond do
        is_nil(CapabilityRegistry.get(req.tool_name)) ->
          {failed(req, "unknown_tool", "tool not found in production registry"),
           %{tool_call_count: 0}}

        not CapabilityRegistry.dispatchable?(req.tool_name) ->
          {failed(req, "tool_not_dispatchable", "tool is disabled or deprecated"),
           %{tool_call_count: 0}}

        not CapabilityRegistry.grants_valid?(
          req.tool_name,
          req.read_scope_grants,
          req.write_scope_grants
        ) ->
          {failed(req, "grant_scope_violation", "requested grants exceed registry scopes"),
           %{tool_call_count: 0}}

        true ->
          LogContext.with_step("tool.#{req.tool_name}", fn ->
            dispatch(req, provider_execution, opts)
          end)
      end

    emit_done(req, result, System.monotonic_time(:millisecond) - t0)
    {result, session}
  end

  defp dispatch(%ToolRequest{tool_name: tool_name} = req, provider_execution, opts) do
    if tool_name in @creative_tools do
      run_admitted(req, opts, fn clean_opts ->
        CreativeToolAdapter.execute_with_session(
          req,
          creative_artifact_type(tool_name, req),
          provider_execution,
          Real,
          clean_opts
        )
      end)
    else
      {failed(req, "no_handler", "no adapter registered for tool"), %{tool_call_count: 0}}
    end
  end

  defp run_admitted(req, opts, invoke) do
    with {:ok, _max_provider_calls} <- NativeToolExchange.validate_options(opts),
         :ok <- admit_dispatch(req, opts) do
      opts
      |> Keyword.delete(:tool_admission)
      |> invoke.()
      |> record_dispatch()
      |> ensure_contract(req)
    else
      {:error, code, message} ->
        {failed(req, code, message), %{tool_call_count: 0}}
    end
  end

  # The application supplies the current runtime owner callback. This runs after
  # registry/grant/options validation, before actual adapter invocation.
  defp admit_dispatch(req, opts) do
    case Keyword.get(opts, :tool_admission) do
      nil ->
        :ok

      admit when is_function(admit, 1) ->
        case admit.([
               %{
                 ref: req.tool_request_id,
                 tool_name: req.tool_name,
                 decision_ref: req.decision_ref
               }
             ]) do
          :ok ->
            :ok

          {:error, {:tool_budget_exhausted, _}} ->
            {:error, "tool_budget_exhausted", "tool call budget exhausted"}

          {:error, reason} ->
            {:error, "tool_admission_rejected", "tool admission rejected: #{inspect(reason)}"}
        end

      _ ->
        {:error, "invalid_tool_admission", "invalid runtime tool admission callback"}
    end
  end

  # 创作工具名到产物类型的统一映射（world_building 类型由 AuthoringTask.output_contract 决定）。
  defp creative_artifact_type("character_design", _req), do: :character_seed
  defp creative_artifact_type("character_evolution", _req), do: :character_evolution_seed
  defp creative_artifact_type("plot_outline", _req), do: :outline_draft

  defp creative_artifact_type("prose_writing", %ToolRequest{input: input}) do
    if is_map(input) and input["artifact_type"] == "prose_formatting_plan",
      do: :prose_formatting_plan,
      else: :prose_fragment
  end

  defp creative_artifact_type("world_building", %ToolRequest{input: input}) when is_map(input) do
    with %{} = map <- Map.get(input, "authoring_task") || Map.get(input, :authoring_task),
         %AuthoringTask{output_contract: contract} <- AuthoringTask.from_map(map),
         type when not is_nil(type) <-
           Map.get(contract, :artifact_type) || Map.get(contract, "artifact_type"),
         {:ok, artifact_type} <- ToolOutputContract.normalize_world_artifact_type(type) do
      artifact_type
    else
      _ -> nil
    end
  end

  defp creative_artifact_type("world_building", _req), do: nil

  # 只有真正进入 adapter 派发才记 1；registry/授权/grant/选项前置拒绝均为 0。
  defp record_dispatch({result, session}) when is_map(session),
    do: {result, Map.put(session, :tool_call_count, 1)}

  defp record_dispatch({result, _session}), do: {result, %{tool_call_count: 1}}

  # B45 CP3：工具适配器返回后先校验本地契约；不合格转失败结果，绝不把坏 output
  # 当成功事实继续组装/采纳。malformed adapter 仍保留其已发生的派发 session（tool_call_count=1）。
  defp ensure_contract({result, session}, req) do
    {ensure_contract_result(result, req), session}
  end

  defp ensure_contract(_other, req) do
    {failed(req, "tool_result_contract_invalid", "tool_result must be a ToolResult struct"),
     %{tool_call_count: 0}}
  end

  defp ensure_contract_result(%ToolResult{} = result, req) do
    case ToolResult.validate(result) do
      [] -> result
      errors -> failed(req, "tool_result_contract_invalid", Enum.join(errors, "; "))
    end
  end

  defp ensure_contract_result(_other, req) do
    failed(req, "tool_result_contract_invalid", "tool_result must be a ToolResult struct")
  end

  defp failed(%ToolRequest{} = req, code, message) do
    %ToolResult{
      tool_result_id: NovelFoundation.ID.unique("tr"),
      tool_request_ref: req.tool_request_id,
      tool_name: req.tool_name,
      status: :failed,
      output: nil,
      errors: [%{code: code, message: message}],
      artifact_refs: [],
      state_delta: [],
      completed_at: DateTime.utc_now()
    }
  end

  defp emit_done(req, %ToolResult{status: :succeeded}, duration) do
    LogEmit.emit(:toolbox, :execute, :done, %{
      tool_name: req.tool_name,
      tool_outcome: :succeeded,
      duration_ms: duration
    })
  end

  defp emit_done(req, %ToolResult{} = result, duration) do
    error_code =
      case result.errors do
        [%{code: code} | _] -> code
        _ -> "unknown"
      end

    LogEmit.emit(:toolbox, :execute, :error, %{
      tool_name: req.tool_name,
      tool_outcome: result.status,
      reason_code: error_code,
      duration_ms: duration
    })
  end
end
