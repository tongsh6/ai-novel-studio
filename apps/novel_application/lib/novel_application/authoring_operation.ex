defmodule NovelApplication.AuthoringOperation do
  @moduledoc """
  B71：应用操作的角色、材料与结果统一进入 canonical 会话（VS-00L §16.6）。

  仅构造和校验请求事实，不调用 Provider，也不决定业务执行或采纳。
  已有会话只追加阶段 scope；应用目标不会被当成新的作者消息。
  """

  alias NovelAgent.Provider.NativeToolExchange
  alias NovelApplication.AgentRunBudget
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AuthoringSessionHistory
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.ExecutionOrchestrator
  alias NovelApplication.ObservationQualification
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Operation

  @type specification :: %{
          required(:role) => String.t(),
          required(:instructions) => String.t(),
          required(:scope) => map(),
          required(:tool) => map(),
          optional(:source_refs) => [map()],
          optional(:base_refs) => [map()],
          optional(:versions) => map(),
          optional(:author_text) => String.t() | nil,
          optional(:source_input_ref) => String.t() | nil
        }

  @spec prepare(map() | nil, map(), specification()) :: {:ok, RequestIR.t()} | {:error, term()}
  def prepare(run, snapshot, %{role: role, instructions: rules, scope: scope, tool: tool} = spec)
      when is_binary(role) and is_binary(rules) and is_map(scope) and is_map(tool) do
    with {:ok, previous} <- previous_ir(snapshot),
         {:ok, previous} <-
           AuthoringSession.record_author_input(
             previous,
             explicit_author_input(spec),
             Map.get(run || %{}, :author_turn)
           ),
         {:ok, ir} <-
           Operation.prepare(previous, run, %{spec | scope: runtime_scope(scope, run)}),
         {:ok, ir} <- include_initial_history(ir, snapshot) do
      qualify_observations(ir)
    end
  end

  def prepare(_run, _snapshot, _spec), do: {:error, :invalid_authoring_operation}

  @doc "Append current read qualification without altering the original read or author messages."
  def qualify_observations(nil), do: {:ok, nil}

  def qualify_observations(%RequestIR{} = ir) do
    coverage =
      ObservationQualification.coverage(
        ir.run[:work_id],
        RequestIR.visible_observations(ir),
        ir.run[:session_id]
      )

    known = RequestIR.Scope.observation_coverage(ir.messages)
    changes = Map.reject(coverage, fn {ref, entry} -> known[ref] == entry["status"] end)

    apply_qualification_changes(ir, changes)
  end

  defp apply_qualification_changes(ir, changes) when map_size(changes) == 0, do: {:ok, ir}

  defp apply_qualification_changes(ir, changes) do
    with {:ok, transcript} <- AuthoringTranscript.from_request_ir(ir) do
      scope = AuthoringTranscript.current_scope(transcript)
      {content, versions, sources, bases} = qualification_scope(scope, ir.run[:work_id])

      updated =
        RequestIR.append_scope_update(
          ir,
          Map.update(content, "coverage", changes, &Map.merge(&1, changes)),
          Map.merge(versions, %{
            "scope_revision" => RequestIR.next_scope_revision(ir),
            "change_reason" => "observation_qualification_changed"
          }),
          sources,
          bases
        )

      updated = %{
        updated
        | messages: RequestIR.MessageCoverage.annotate(updated.messages, updated.run)
      }

      with :ok <- RequestIR.validate(updated), do: {:ok, updated}
    end
  end

  # Do not duplicate the original planned read leaf by copying its operation Scope.
  defp qualification_scope(
         %{content: %{"operation" => %{"role" => "planned_exploration"}}},
         work_id
       ),
       do: {%{"work_id" => work_id}, %{}, [], []}

  defp qualification_scope(
         %{content: %{} = content, versions: versions, source_refs: sources, base_refs: bases},
         _work_id
       ),
       do: {content, versions, sources, bases}

  defp qualification_scope(_scope, work_id), do: {%{"work_id" => work_id}, %{}, [], []}

  defp explicit_author_input(%{author_text: text, source_input_ref: ref})
       when is_binary(text) and text != "" and is_binary(ref) and ref != "",
       do: %{turn_id: ref, text: text}

  defp explicit_author_input(_spec), do: nil

  defp include_initial_history(ir, %{initial_session_history: history}) do
    with {:ok, segment} <- AuthoringTranscript.from_request_ir(ir) do
      segment
      |> AuthoringSessionHistory.compose(history)
      |> AuthoringTranscript.to_request_ir()
    end
  end

  defp include_initial_history(ir, _snapshot), do: {:ok, ir}

  defp previous_ir(snapshot) do
    case AuthoringSession.transcript(snapshot) do
      nil -> {:ok, nil}
      transcript -> AuthoringTranscript.to_request_ir(transcript)
    end
  end

  @doc "把真实 run 的权限与预算投影到操作 Scope；定义目录与材料引用不产生权限。"
  @spec runtime_scope(map(), map() | nil) :: map()
  def runtime_scope(scope, run) do
    scope = RequestIR.json_value(scope)
    operation = Map.get(scope, "operation", %{})

    runtime =
      run
      |> then(&Map.take(&1 || %{}, [:authority_scope, :budget, :consumed_budget]))
      |> RequestIR.json_value()

    if is_map(operation),
      do: Map.put(scope, "operation", Map.put(operation, "runtime", runtime)),
      else: scope
  end

  @doc """
  记录已经完成的应用校验，闭合当前真实响应的原生调用；这不是执行批准。
  """
  @spec complete(map(), String.t(), map()) :: map()
  def complete(session, reason_code, detail) when is_map(detail) do
    detail = Map.merge(detail, %{execution_authorized: false, canon_written: false})

    session
    |> AuthoringSession.validate_provider_result("passed", reason_code, detail)
    |> metadata()
  end

  @doc "成功和失败都携带同一会话与实际调用数，供下一步、终局和 durable checkpoint 消费。"
  @spec metadata(map()) :: map()
  def metadata(session), do: AuthoringSession.provider_metadata(session)

  @doc """
  Runtime-owned exchanges defer actual capacity to Gateway admission. The native
  exchange retains its independent per-operation limit; no stale run consumption
  is used as dispatch authority. Detached bounded operations retain an explicit
  local allowance derived from their supplied budget.
  """
  @spec tool_execution_options(map(), map()) :: keyword()
  def tool_execution_options(run, snapshot \\ %{}) when is_map(run) do
    if AgentRunBudget.provider_owner?(snapshot) do
      []
    else
      remaining =
        run
        |> ExecutionOrchestrator.gate_context_for_run()
        |> get_in([:budget, :remaining, :provider_calls])

      {:ok, limit} =
        NativeToolExchange.validate_options(
          max_provider_calls: if(is_integer(remaining), do: max(remaining, 0), else: 0)
        )

      [max_provider_calls: limit]
    end
  end
end
