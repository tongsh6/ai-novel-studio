defmodule NovelAgent.Tools.CreativeToolAdapter do
  @moduledoc false

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.Contracts.CreativeProviderResult
  alias NovelCommon.Contracts.CreativeRequest
  alias NovelCommon.Contracts.ToolOutputContract
  alias NovelCommon.Contracts.ToolRequest
  alias NovelCommon.Contracts.ToolResult

  @companion_artifact_order [
    :character_seed,
    :foreshadowing_seed,
    :world_rule_seed,
    :constraint_seed
  ]

  @spec execute_with_session(ToolRequest.t(), atom(), Execution.dependency(), module(), keyword()) ::
          {ToolResult.t(), map()}
  def execute_with_session(
        %ToolRequest{} = req,
        artifact_type,
        provider_execution,
        provider_module,
        opts \\ []
      ) do
    result_id = NovelFoundation.ID.unique("tr")
    now = DateTime.utc_now()

    with {:ok, _max_provider_calls} <- NativeToolExchange.validate_options(opts),
         {:ok, task} <- authoring_task(req.input),
         {:ok, normalized_type} <- ToolOutputContract.normalize_artifact_type(artifact_type) do
      request = build_request(req, normalized_type, task)
      exchange_opts = provider_exchange_opts(opts, req, result_id, now, normalized_type)

      {result, session} =
        receive_or_generate(request, provider_execution, provider_module, opts, exchange_opts)

      {provider_result_to_tool_result(result, req, result_id, now, normalized_type), session}
    else
      {:error, code, message} when is_binary(code) ->
        {failed_tool_result(req, result_id, now, [%{code: code, message: message}]),
         %{tool_call_count: 0}}

      {:error, %{code: code, message: message}} ->
        {failed_tool_result(req, result_id, now, [%{code: code, message: message}]), %{}}
    end
  end

  # 已接收的原生候选不再启动模型交换。仍使用共同接收与现本地/application validator。
  defp receive_or_generate(request, execution, provider, opts, exchange_opts) do
    case Keyword.fetch(opts, :native_candidate) do
      :error ->
        provider.generate_with_session(request, execution, exchange_opts)

      {:ok, %{provider_result: raw, actual_request: %NovelCommon.RequestIR{} = actual} = native} ->
        raw
        |> CreativeProviderResult.from_native_response(
          request,
          actual,
          Map.get(native, :source_observation_refs)
        )
        |> validate_received_candidate(exchange_opts[:validate_result])

      {:ok, _} ->
        {CreativeProviderResult.error(
           "native_candidate_invalid",
           "invalid native candidate source"
         ), %{}}
    end
  end

  defp validate_received_candidate(%CreativeProviderResult{status: :ok} = result, validator) do
    case validator.(result) do
      :ok ->
        {result, %{}}

      {:error, feedback} ->
        {CreativeProviderResult.error(feedback.reason_code, feedback.message), %{}}
    end
  end

  defp validate_received_candidate(result, _validator), do: {result, %{}}

  # 本地输出/ToolResult 契约先校验，再调用 application 的纯 validator。任何本地失败
  # 都变成具体 feedback，由 NativeToolExchange 在原 call_id 上回流；不调用 app validator。
  defp provider_exchange_opts(opts, req, result_id, now, artifact_type) do
    app_validator = Keyword.get(opts, :validate_result)

    opts
    |> Keyword.take([:max_provider_calls])
    |> Keyword.put(:validate_result, fn parsed ->
      validate_provider_parsed(parsed, req, result_id, now, artifact_type, app_validator)
    end)
  end

  defp validate_provider_parsed(
         %CreativeProviderResult{} = parsed,
         req,
         result_id,
         now,
         artifact_type,
         app_validator
       ) do
    case provider_result_to_tool_result(parsed, req, result_id, now, artifact_type) do
      %ToolResult{status: :succeeded} = tool_result ->
        case ToolResult.validate(tool_result) do
          [] -> invoke_app_validator(app_validator, tool_result)
          errors -> tool_result_contract_feedback(errors)
        end

      %ToolResult{status: :failed, errors: errors} ->
        tool_errors_feedback(errors)
    end
  end

  defp validate_provider_parsed(
         _other,
         _req,
         _result_id,
         _now,
         _artifact_type,
         _app_validator
       ) do
    {:error,
     %{
       reason_code: "creative_provider_result_invalid",
       detail: %{},
       message: "creative provider result must be a CreativeProviderResult"
     }}
  end

  defp invoke_app_validator(nil, _tool_result), do: :ok

  defp invoke_app_validator(validator, %ToolResult{} = tool_result)
       when is_function(validator, 1),
       do: validator.(tool_result)

  # 入口已校验 nil/arity1；此分支只是防御。返回坏形状让 Native 走程序契约故障，
  # 不重试、也不把回调返回值 inspect 后回流模型。
  defp invoke_app_validator(_other, _tool_result), do: :invalid_validation_callback_result

  defp tool_result_contract_feedback(errors) do
    {:error,
     %{
       reason_code: "tool_result_contract_invalid",
       detail: %{errors: errors},
       message: "ToolResult contract invalid: #{Enum.join(errors, "; ")}"
     }}
  end

  defp tool_errors_feedback([%{code: code, message: message} | _] = errors) do
    {:error,
     %{
       reason_code: to_string(code),
       detail: %{errors: Enum.map(errors, &tool_error_detail/1)},
       message: if(is_binary(message), do: message, else: inspect(message))
     }}
  end

  defp tool_errors_feedback(_errors) do
    {:error,
     %{
       reason_code: "creative_output_invalid",
       detail: %{},
       message: "creative output did not satisfy the tool contract"
     }}
  end

  defp tool_error_detail(%{code: code} = error) do
    message = Map.get(error, :message)
    %{code: to_string(code), message: if(is_binary(message), do: message, else: inspect(message))}
  end

  defp tool_error_detail(error), do: %{code: "unknown_error", message: inspect(error)}

  @spec execute(ToolRequest.t(), atom(), Execution.dependency(), module()) ::
          ToolResult.t()
  def execute(%ToolRequest{} = req, artifact_type, provider_execution, provider_module) do
    result_id = NovelFoundation.ID.unique("tr")
    now = DateTime.utc_now()

    with {:ok, task} <- authoring_task(req.input),
         {:ok, normalized_type} <- ToolOutputContract.normalize_artifact_type(artifact_type) do
      req
      |> build_request(normalized_type, task)
      |> provider_module.generate(provider_execution)
      |> provider_result_to_tool_result(req, result_id, now, normalized_type)
    else
      {:error, %{code: code, message: message}} ->
        failed_tool_result(req, result_id, now, [%{code: code, message: message}])
    end
  end

  defp build_request(%ToolRequest{} = req, artifact_type, task) do
    %CreativeRequest{
      request_id: "cr_#{req.tool_request_id}",
      tool_name: req.tool_name,
      artifact_type: artifact_type,
      creative_brief: Map.get(req.input, "creative_brief") || Map.get(req.input, "text", ""),
      context_text: Map.get(req.input, "context_text", ""),
      material_coverage: Map.get(req.input, "material_coverage", %{}),
      source_turn_ref: req.turn_id,
      source_input_ref: Map.get(req.input, "source_input_ref"),
      # VS-00E：application 把已渲染的场级执行简述文本放入 input["execution_brief"]，
      # 透传给 provider；缺省 nil 时 provider message 不变（兼容三锚点）。
      execution_brief: optional_text(Map.get(req.input, "execution_brief")),
      # VS-00F CP1：账面投影文本（progress_state_packet 传输载体）同型透传。
      progress_state: optional_text(Map.get(req.input, "progress_state")),
      # WR02：规划前推理结论文本同型透传（仅 plot_outline 路径非空）。
      planning_mission: optional_text(Map.get(req.input, "planning_mission")),
      decision_packet: optional_map(Map.get(req.input, "decision_packet")),
      # VS-00E CP3：按质量发现重写的要求文本放入 input["revision"]，同样透传给 provider。
      revision: optional_text(Map.get(req.input, "revision")),
      # B27 CP3b：专业调用共同任务语义（application 组装、common 校验后由本 adapter 恢复）。
      # `authoring_task/1` 缺失即在本函数早返回错误，因此这里的 task 恒非 nil。
      task: task,
      run: Map.get(req.input, "agent_run"),
      request_ir: Map.get(req.input, "request_ir"),
      provider_hints: Map.get(req.input, "provider_hints", %{})
    }
  end

  # 从 ToolRequest.input["authoring_task"]（JSON-safe map）恢复并校验 task。
  # B27 CP3d：creative 调用强制携带 task；缺失/校验失败返回可解释错误，不静默回退。
  defp authoring_task(input) when is_map(input) do
    case Map.get(input, "authoring_task") || Map.get(input, :authoring_task) do
      nil -> {:error, authoring_task_required_error()}
      %AuthoringTask{} = task -> validate_authoring_task(task)
      map when is_map(map) -> map |> AuthoringTask.from_map() |> validate_authoring_task()
      _other -> {:error, authoring_task_error(:not_a_task)}
    end
  end

  defp authoring_task(_input), do: {:error, authoring_task_required_error()}

  defp authoring_task_required_error do
    %{
      code: "authoring_task_required",
      message: "creative calls require ToolRequest.input[\"authoring_task\"]"
    }
  end

  defp validate_authoring_task(nil), do: {:error, authoring_task_error(:not_a_task)}

  defp validate_authoring_task(%AuthoringTask{} = task) do
    case AuthoringSemantics.validate(task) do
      {:ok, task} -> {:ok, task}
      {:error, reason} -> {:error, authoring_task_error(reason)}
    end
  end

  defp authoring_task_error(reason) do
    %{code: "authoring_task_invalid", message: "invalid authoring task: #{inspect(reason)}"}
  end

  defp optional_text(value) when is_binary(value) do
    if String.trim(value) == "", do: nil, else: value
  end

  defp optional_text(_value), do: nil

  defp optional_map(value) when is_map(value), do: value
  defp optional_map(_value), do: nil

  defp provider_result_to_tool_result(
         %CreativeProviderResult{
           status: :ok,
           items: items,
           companion_artifacts: companion_artifacts,
           self_report: self_report
         },
         req,
         result_id,
         now,
         artifact_type
       ) do
    case validate_provider_output(req, artifact_type, items, companion_artifacts) do
      {:ok, normalized_items, normalized_companions} ->
        succeeded_tool_result(
          req,
          result_id,
          now,
          artifact_type,
          normalized_items,
          normalized_companions,
          self_report
        )

      {:error, %{code: code, message: message}} ->
        failed_tool_result(req, result_id, now, [%{code: code, message: message}])
    end
  end

  defp provider_result_to_tool_result(
         %CreativeProviderResult{status: :error, errors: errors},
         req,
         result_id,
         now,
         _artifact_type
       ),
       do: failed_tool_result(req, result_id, now, errors)

  defp validate_provider_output(req, artifact_type, items, companion_artifacts) do
    with {:ok, normalized_items} <- ToolOutputContract.validate_creative_items(items),
         {:ok, normalized_companions} <-
           ToolOutputContract.validate_prose_companion_artifacts(companion_artifacts),
         :ok <- validate_companion_scope(req.tool_name, normalized_companions),
         :ok <-
           ToolOutputContract.validate_artifact_shape(
             artifact_type,
             normalized_items,
             normalized_companions,
             map_get(req.input, :authoring_task)
           ),
         :ok <-
           ToolOutputContract.validate_unique_item_ids(normalized_items, normalized_companions) do
      {:ok, normalized_items, normalized_companions}
    end
  end

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil

  defp validate_companion_scope("prose_writing", _companion_artifacts), do: :ok
  defp validate_companion_scope(_tool_name, []), do: :ok

  defp validate_companion_scope(_tool_name, _companion_artifacts) do
    {:error,
     %{
       code: "unexpected_companion_artifacts",
       message: "companion artifacts are only allowed for prose_writing"
     }}
  end

  defp succeeded_tool_result(
         req,
         result_id,
         now,
         artifact_type,
         items,
         companion_artifacts,
         self_report
       ) do
    companion_groups = companion_groups(companion_artifacts)
    all_items = items ++ companion_artifacts

    %ToolResult{
      tool_result_id: result_id,
      tool_request_ref: req.tool_request_id,
      tool_name: req.tool_name,
      status: :succeeded,
      output:
        %{
          output_contract_ref: ToolOutputContract.creative_output_contract_ref(),
          artifact_type: artifact_type,
          item_count: length(items),
          items: items,
          companion_item_count: length(companion_artifacts),
          companion_artifacts: companion_groups
        }
        |> maybe_put_self_report(self_report),
      state_delta:
        ([%{type: :tentative_artifact, key: req.tool_name, artifact_type: artifact_type}] ++
           Enum.map(companion_groups, fn group ->
             %{
               type: :tentative_artifact,
               key: req.tool_name,
               artifact_type: group.artifact_type
             }
           end))
        |> maybe_add_self_report_delta(self_report),
      artifact_refs: Enum.map(all_items, & &1.item_id),
      warnings: self_report_warnings(self_report),
      usage: %{duration_ms: 0, tool: req.tool_name, version: req.tool_version},
      trace_refs: ["tool_trace:#{result_id}"],
      completed_at: now
    }
  end

  defp companion_groups(items) when is_list(items) do
    grouped = Enum.group_by(items, & &1.artifact_type)

    @companion_artifact_order
    |> Enum.flat_map(fn artifact_type ->
      case Map.get(grouped, artifact_type, []) do
        [] ->
          []

        grouped_items ->
          [
            %{
              artifact_type: artifact_type,
              items: Enum.map(grouped_items, &Map.delete(&1, :artifact_type))
            }
          ]
      end
    end)
  end

  defp maybe_put_self_report(output, nil), do: output
  defp maybe_put_self_report(output, self_report), do: Map.put(output, :self_report, self_report)

  defp maybe_add_self_report_delta(state_delta, nil), do: state_delta

  defp maybe_add_self_report_delta(state_delta, self_report) do
    state_delta ++
      [%{type: :observation, key: "creative_output_self_report", value: self_report}]
  end

  defp self_report_warnings(nil), do: []

  defp self_report_warnings(%{risk_flags: []}), do: []

  defp self_report_warnings(%{risk_flags: flags, quality_action: action}) do
    [
      %{
        code: "creative_output_self_report",
        message: "creative output self_report contains non-authoritative risk flags",
        quality_action: action,
        risk_flags: flags
      }
    ]
  end

  defp self_report_warnings(_self_report), do: []

  defp failed_tool_result(req, result_id, now, errors) do
    %ToolResult{
      tool_result_id: result_id,
      tool_request_ref: req.tool_request_id,
      tool_name: req.tool_name,
      status: :failed,
      output: nil,
      errors: errors,
      artifact_refs: [],
      state_delta: [],
      completed_at: now
    }
  end
end
