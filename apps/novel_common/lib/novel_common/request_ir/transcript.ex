defmodule NovelCommon.RequestIR.Transcript do
  @moduledoc """
  核对会话历史的消息归属、工具交换和覆盖范围，再选出本次实际供给。
  历史可含待处理的调用，发给模型的请求必须完成配对。已选请求不能作为历史重写。
  """

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Compaction
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.Observation
  alias NovelCommon.RequestIR.Scope
  alias NovelCommon.RequestIR.SystemEnvelope
  alias NovelCommon.RequestIR.ToolCalls
  alias NovelCommon.RequestIR.Tools

  @roles ~w(application_base scope_update user assistant tool checkpoint)
  @provenances ~w(product application author model tool_result)
  @block_types ~w(text scope tool_call observation checkpoint)
  @forbidden_tool_names ~w(adopt canon_write accept_candidate confirm_candidate self_approve)

  @doc "Materialize the selected request once, before transport preparation. The source stays canonical."
  def select_supply(%RequestIR{supply: %{}} = request), do: {:ok, request}

  def select_supply(%RequestIR{supply: nil} = source) do
    with :ok <- validate(source),
         :ok <- validate_request_ready(source.messages) do
      selected =
        source.messages
        |> Compaction.project()
        |> Scope.workset(source)
        |> Scope.select_current_work_direction()

      active = Scope.current_base_supply(source.messages, source.run[:run_id])
      active_base_index = Enum.find_index(selected, &(&1 == active))
      base_refs = Scope.usable_refs(source, selected)

      coverage =
        source.messages
        |> Scope.observation_coverage()
        |> Map.take(MapSet.to_list(Observation.supplied_identities(selected)))

      messages =
        Enum.map(selected, fn message ->
          message |> Scope.supply_message() |> Observation.supply_message(coverage)
        end)

      registered_bases = messages |> Enum.flat_map(&Map.get(&1, :base_refs, [])) |> Enum.uniq()

      request = %{
        source
        | messages: messages,
          supply: %{
            base_refs: base_refs,
            observation_coverage: coverage,
            active_base_index: active_base_index
          },
          refs: %{
            base_refs: registered_bases,
            observation_refs: Map.get(source.refs, :observation_refs, [])
          }
      }

      {:ok, put_in(request.refs.observation_refs, Observation.usable_refs(request))}
    end
  end

  @doc "Extend the canonical source and derive its next supply as one pure operation."
  def extend_supply(%RequestIR{supply: nil} = source, message) do
    extended = %{source | messages: source.messages ++ [message]}

    with {:ok, selected} <- select_supply(extended), do: {:ok, extended, selected}
  end

  @doc """
  数据边界校验（进入投影前一次）。返回 :ok | {:error, reason}。

  覆盖 VS-00L 中可机械检查的部分：envelope、消息顺序/provenance、作者字节、
  call_id 唯一与关联、禁止工具、真实 Base 绑定和 checkpoint 覆盖字段。
  """
  @spec validate(RequestIR.t()) :: :ok | {:error, term()}
  def validate(%RequestIR{supply: nil} = ir) do
    cond do
      ir.ir_version != %RequestIR{}.ir_version ->
        {:error, {:unsupported_ir_version, ir.ir_version}}

      not is_map(ir.run) or ir.run == %{} ->
        {:error, :missing_run_envelope}

      ir.context_scope not in [:session, :operation] ->
        {:error, :invalid_context_scope}

      ir.context_scope == :session and RequestIR.session_scope(ir.run) != :session ->
        {:error, :invalid_session_context_owner}

      not is_map(ir.projection) ->
        {:error, :missing_projection}

      true ->
        with :ok <- SystemEnvelope.validate(ir.system),
             :ok <- validate_messages(ir.messages),
             :ok <- Scope.validate_bindings(ir),
             :ok <- validate_tools(ir.tools),
             :ok <- validate_call_bindings(ir.messages) do
          Compaction.validate(ir.messages)
        end
    end
  end

  # A selected request has rendered checkpoint/application material, not
  # canonical coverage facts. Never accept it as a history source.
  def validate(%RequestIR{supply: %{}}), do: {:error, :selected_request_not_history}
  def validate(_other), do: {:error, :invalid_ir}

  defp validate_messages([]), do: {:error, :missing_messages}

  defp validate_messages(messages) when is_list(messages) do
    Enum.reduce_while(messages, :ok, fn message, :ok ->
      case validate_message(message) do
        :ok -> {:cont, :ok}
        error -> {:halt, error}
      end
    end)
  end

  defp validate_message(%{role: role, provenance: provenance, blocks: blocks} = message) do
    cond do
      role not in @roles ->
        {:error, {:invalid_message_role, role}}

      provenance not in @provenances ->
        {:error, {:invalid_message_provenance, provenance}}

      not is_list(blocks) ->
        {:error, :invalid_message_blocks}

      role == "checkpoint" and
          (blocks == [] or not Enum.all?(blocks, &match?(%{type: "checkpoint"}, &1))) ->
        {:error, :invalid_checkpoint_message}

      true ->
        with {:ok, _refs} <- MessageCoverage.execution_refs(message),
             :ok <- validate_blocks(blocks),
             do: Scope.validate_owner(message)
    end
  end

  defp validate_message(_message), do: {:error, :malformed_message}

  defp validate_blocks([]), do: :ok

  defp validate_blocks(blocks) do
    Enum.reduce_while(blocks, :ok, fn block, :ok ->
      case validate_block(block) do
        :ok -> {:cont, :ok}
        error -> {:halt, error}
      end
    end)
  end

  defp validate_block(%{type: type} = block) when type in @block_types do
    with :ok <- validate_result_context(block) do
      case type do
        "text" -> validate_text_block(block)
        "scope" -> Scope.validate_block(block)
        "tool_call" -> ToolCalls.validate_block(block)
        "observation" -> Observation.validate(block)
        "checkpoint" -> validate_checkpoint_block(block)
      end
    end
  end

  defp validate_block(%{type: type}), do: {:error, {:unknown_block_type, type}}
  defp validate_block(_block), do: {:error, :malformed_block}

  # 当时的恢复事实由执行 owner 供应；缺失保持未知，不从当前 Scope 补算。
  defp validate_result_context(%{type: "observation"} = block) do
    retryable = Map.get(block, :retryable)
    budget_after = Map.get(block, :budget_after)

    if (is_nil(retryable) or is_boolean(retryable)) and
         (is_nil(budget_after) or is_map(budget_after)),
       do: :ok,
       else: {:error, :invalid_tool_result_context}
  end

  defp validate_result_context(_block), do: :ok

  defp validate_text_block(%{text: text}) when is_binary(text) and text != "", do: :ok
  defp validate_text_block(_block), do: {:error, :invalid_text_block}

  defp validate_checkpoint_block(%{covers: covers, summary: summary} = block)
       when is_binary(summary) and summary != "" do
    with true <- is_list(Map.get(block, :source_refs, [])),
         true <- is_map(Map.get(block, :versions, %{})),
         true <- is_list(Map.get(block, :omissions, [])),
         :ok <- Compaction.require_selection(covers) do
      :ok
    else
      _ -> {:error, :invalid_checkpoint_block}
    end
  end

  defp validate_checkpoint_block(_block), do: {:error, :invalid_checkpoint_block}

  defp validate_tools(tools) when is_list(tools) do
    names = Enum.map(tools, &Tools.name/1)

    cond do
      Enum.any?(names, &is_nil/1) -> {:error, :malformed_tool_schema}
      Enum.any?(names, &(&1 in @forbidden_tool_names)) -> {:error, :forbidden_tool_schema}
      not Enum.all?(tools, &Tools.valid_input_schema?/1) -> {:error, :malformed_tool_schema}
      true -> :ok
    end
  end

  defp validate_tools(_tools), do: {:error, :invalid_tools}

  defp validate_call_bindings(messages) do
    calls = RequestIR.call_ids(messages)
    results = result_call_ids(messages)

    cond do
      length(calls) != length(Enum.uniq(calls)) ->
        {:error, :duplicate_call_id}

      Enum.any?(results, &(&1 not in calls)) ->
        {:error, :orphan_tool_result}

      length(results) != length(Enum.uniq(results)) ->
        {:error, :duplicate_tool_result_for_call}

      true ->
        case pending_calls(messages) do
          {:ok, _pending} -> :ok
          error -> error
        end
    end
  end

  defp pending_calls(messages) do
    Enum.reduce_while(messages, {:ok, []}, fn message, {:ok, pending} ->
      case advance_exchange(message, pending) do
        {:ok, next} -> {:cont, {:ok, next}}
        error -> {:halt, error}
      end
    end)
  end

  defp advance_exchange(%{role: "tool"} = message, pending) do
    results = result_call_ids([message])

    if Enum.all?(results, &(&1 in pending)),
      do: {:ok, pending -- results},
      else: {:error, :tool_result_before_call}
  end

  defp advance_exchange(%{role: "checkpoint"}, pending), do: {:ok, pending}
  defp advance_exchange(_message, [_ | _]), do: {:error, :interrupted_tool_exchange}
  defp advance_exchange(message, []), do: {:ok, RequestIR.call_ids([message])}

  defp validate_request_ready(messages) do
    case pending_calls(messages) do
      {:ok, []} -> :ok
      {:ok, pending} -> {:error, {:pending_tool_calls, pending}}
      error -> error
    end
  end

  defp result_call_ids(messages) do
    for %{role: "tool"} = message <- messages,
        block <- Map.get(message, :blocks, []),
        Map.get(block, :type) == "observation",
        do: Map.get(block, :call_id)
  end
end
