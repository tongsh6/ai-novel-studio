defmodule NovelCommon.Contracts.CreativeProviderResult do
  @moduledoc """
  Structured provider result for creative tools.

  Provider results contain creative items and provider metadata only. UI cards
  and available actions are assembled later by application-level projection.
  """

  @type item :: %{
          required(:item_id) => String.t(),
          required(:title) => String.t(),
          required(:body) => String.t(),
          required(:rationale) => String.t() | nil,
          optional(:provider_call_ref) => String.t() | nil
        }

  @type companion_artifact :: %{
          required(:artifact_type) => atom(),
          required(:item_id) => String.t(),
          required(:title) => String.t(),
          required(:body) => String.t(),
          required(:rationale) => String.t() | nil,
          optional(:provider_call_ref) => String.t() | nil
        }

  @type t :: %__MODULE__{
          status: :ok | :error,
          items: [item()],
          companion_artifacts: [companion_artifact()],
          self_report: map() | nil,
          provider_call_ref: String.t() | nil,
          errors: [map()],
          raw_usage: map()
        }

  defstruct status: :ok,
            items: [],
            companion_artifacts: [],
            self_report: nil,
            provider_call_ref: nil,
            errors: [],
            raw_usage: %{}

  alias NovelCommon.Contracts.{
    AuthoringTask,
    CreativeItemAttributes,
    CreativeRequest,
    CreativeSelfReport,
    ToolArgumentSchema,
    ToolOutputContract
  }

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Tools

  @candidate_tool "submit_tentative_artifact"
  @candidate_response_guidance "只返回本次开放的候选工具调用；content 必须为 null 或空字符串，纯空白也不允许。"

  @doc "候选原生响应的共同正文边界；供实际请求描述和接收反馈复用。"
  def response_guidance, do: @candidate_response_guidance

  @doc """
  Receive a native candidate from an already-bound task and the actual sent IR.
  This pure operation neither generates text nor grants execution/adoption.
  The caller owns original ProviderOutput binding and actual runtime admission.
  """
  @spec from_native_response(map(), CreativeRequest.t(), RequestIR.t(), [String.t()] | nil) :: t()
  def from_native_response(result, request, actual_request, source_observation_refs \\ nil)

  def from_native_response(
        %{tool_calls: [call]} = result,
        %CreativeRequest{task: %AuthoringTask{}} = request,
        %RequestIR{} = actual_request,
        source_observation_refs
      ) do
    with name when is_binary(name) <- map_get(call, :name),
         {:ok, task_schema} <- candidate_schema(name, request, actual_request),
         {:ok, active_schema} <- active_candidate_schema(actual_request, name) do
      parse_native_result(
        result,
        request,
        actual_request,
        ToolOutputContract.native_candidate_schema(name, task_schema),
        active_schema,
        source_observation_refs
      )
    else
      _ -> error("provider_response_invalid", @candidate_response_guidance)
    end
  end

  def from_native_response(_result, _request, _actual_request, _source_observation_refs),
    do: error("provider_response_invalid", @candidate_response_guidance)

  defp candidate_schema(@candidate_tool, request, _actual_request),
    do: {:ok, ToolOutputContract.creative_output_schema(request.artifact_type, request.task)}

  defp candidate_schema(
         "world_building",
         %CreativeRequest{
           tool_name: "world_building",
           task:
             %AuthoringTask{kind: :world_building, operation_effect: :create_candidate} = task,
           artifact_type: type
         },
         _actual_request
       ) do
    with {:ok, type} <- ToolOutputContract.normalize_world_artifact_type(type),
         {:ok, ^type} <-
           ToolOutputContract.normalize_world_artifact_type(
             map_get(task.output_contract, :artifact_type)
           ) do
      {:ok, ToolOutputContract.world_creation_schema(type)}
    end
  end

  defp candidate_schema(
         "character_design",
         %CreativeRequest{
           tool_name: "character_design",
           artifact_type: :character_seed,
           task: %AuthoringTask{kind: :character_design, operation_effect: :design_object} = task
         },
         actual_request
       ) do
    with work_id when is_binary(work_id) <- map_get(actual_request.run, :work_id),
         ref = "work:" <> work_id,
         [^ref] <- map_get(task.scope, :refs),
         {:ok, :character_seed} <-
           ToolOutputContract.normalize_artifact_type(
             map_get(task.output_contract, :artifact_type)
           ),
         :ok <- RequestIR.validate_used_refs(actual_request, [ref]) do
      {:ok, ToolOutputContract.character_creation_schema()}
    else
      _ -> {:error, :candidate_tool_not_bound}
    end
  end

  defp candidate_schema(
         "character_evolution",
         %CreativeRequest{
           tool_name: "character_evolution",
           artifact_type: :character_evolution_seed,
           task:
             %AuthoringTask{kind: :character_evolution, operation_effect: :create_candidate} =
               task
         },
         actual_request
       ) do
    with work_id when is_binary(work_id) <- map_get(actual_request.run, :work_id),
         ref = "work:" <> work_id,
         [^ref] <- map_get(task.scope, :refs),
         {:ok, :character_evolution_seed} <-
           ToolOutputContract.normalize_artifact_type(
             map_get(task.output_contract, :artifact_type)
           ),
         :ok <- RequestIR.validate_used_refs(actual_request, [ref]) do
      {:ok, ToolOutputContract.creative_output_schema(:character_evolution_seed, task)}
    else
      _ -> {:error, :candidate_tool_not_bound}
    end
  end

  defp candidate_schema(
         "plot_outline",
         %CreativeRequest{
           tool_name: "plot_outline",
           artifact_type: :outline_draft,
           task: %AuthoringTask{kind: :outline, operation_effect: :create_candidate} = task
         },
         actual_request
       ) do
    with work_id when is_binary(work_id) <- map_get(actual_request.run, :work_id),
         ref = "work:" <> work_id,
         [^ref] <- map_get(task.scope, :refs),
         {:ok, :outline_draft} <-
           ToolOutputContract.normalize_artifact_type(
             map_get(task.output_contract, :artifact_type)
           ),
         :ok <- RequestIR.validate_used_refs(actual_request, [ref]) do
      {:ok, ToolOutputContract.creative_output_schema(:outline_draft, task)}
    else
      _ -> {:error, :candidate_tool_not_bound}
    end
  end

  defp candidate_schema(
         "prose_writing",
         %CreativeRequest{
           tool_name: "prose_writing",
           artifact_type: :prose_fragment,
           task:
             %AuthoringTask{
               kind: kind,
               operation_effect: :create_candidate,
               scope: scope,
               output_contract: contract
             } = task
         },
         actual_request
       )
       when kind in [:first_draft, :continuation] do
    with {:ok, ref} <- prose_creation_scope(task, actual_request),
         [^ref] <- map_get(scope, :refs),
         nil <- map_get(scope, :modification_scope),
         {:ok, :prose_fragment} <-
           ToolOutputContract.normalize_artifact_type(map_get(contract, :artifact_type)),
         :ok <- RequestIR.validate_used_refs(actual_request, [ref]) do
      schema = ToolOutputContract.prose_creation_schema(task)

      schema =
        if explicit_draft_scope?(actual_request, ref),
          do: Map.update!(schema, :required, &List.delete(&1, "target_chapter_ref")),
          else: schema

      {:ok, schema}
    else
      _ -> {:error, :candidate_tool_not_bound}
    end
  end

  defp candidate_schema(
         "revise_pending_artifact",
         %CreativeRequest{
           tool_name: "prose_writing",
           artifact_type: :prose_fragment,
           task:
             %AuthoringTask{kind: :revision, operation_effect: :revise_candidate, scope: scope} =
               task
         },
         _actual_request
       ) do
    if map_get(scope, :modification_scope) in [:target_segments, :whole_candidate] and
         is_binary(map_get(scope, :base_ref)),
       do: {:ok, ToolOutputContract.pending_prose_revision_schema(task)},
       else: {:error, :candidate_tool_not_bound}
  end

  defp candidate_schema(_name, _request, _actual_request), do: {:error, :candidate_tool_not_bound}

  # The selected target is already bound by application authority in the actual IR.
  # Omission only removes the repeated parameter requirement, not the exact enum.
  defp explicit_draft_scope?(request, "chapter:" <> _ = ref) do
    operation =
      request.messages
      |> RequestIR.Compaction.project()
      |> Enum.reverse()
      |> Enum.find_value(fn
        %{
          role: "scope_update",
          provenance: "application",
          blocks: [%{type: "scope", content: content}]
        } ->
          content["operation"] || %{}

        _ ->
          nil
      end)

    get_in(operation || %{}, ["runtime", "authority_scope", "draft_chapter_ref"]) == ref and
      map_get(request.run[:goal], :version) == 1
  end

  defp explicit_draft_scope?(_request, _ref), do: false

  defp prose_creation_scope(task, actual_request) do
    case {map_get(task.scope, :object_kind), map_get(task.scope, :target_chapter_ref)} do
      {:chapter, "chapter:" <> id = ref} when id != "" ->
        {:ok, ref}

      {:prose_fragment, nil} when task.kind == :first_draft ->
        case map_get(actual_request.run, :work_id) do
          id when is_binary(id) and id != "" -> {:ok, "work:" <> id}
          _ -> {:error, :candidate_tool_not_bound}
        end

      _ ->
        {:error, :candidate_tool_not_bound}
    end
  end

  defp active_candidate_schema(request, name) do
    if Tools.tool_choice(request) in [nil, "auto", "required", name] do
      case Enum.filter(Tools.tool_specs(request), &(&1.name == name)) do
        [%{input_schema: schema}] -> {:ok, schema}
        _ -> {:error, :candidate_tool_not_open}
      end
    else
      {:error, :candidate_tool_not_open}
    end
  end

  defp enforce_artifact_shape(%__MODULE__{status: :ok} = result, request) do
    case ToolOutputContract.validate_artifact_shape(
           request.artifact_type,
           result.items,
           result.companion_artifacts,
           request.task
         ) do
      :ok -> result
      {:error, error} -> error(error.code, error.message)
    end
  end

  defp enforce_artifact_shape(result, _request), do: result

  defp enforce_companion_scope(
         %__MODULE__{status: :ok, companion_artifacts: companions} = result,
         %CreativeRequest{tool_name: "prose_writing"}
       )
       when is_list(companions),
       do: result

  defp enforce_companion_scope(
         %__MODULE__{status: :ok, companion_artifacts: []} = result,
         _request
       ),
       do: result

  defp enforce_companion_scope(%__MODULE__{status: :ok}, _request) do
    error(
      "unexpected_companion_artifacts",
      "only prose_writing may return companion_artifacts"
    )
  end

  defp enforce_companion_scope(result, _request), do: result

  def feedback(%__MODULE__{errors: [error | _] = errors}) do
    %{
      reason_code: error.code,
      detail: %{errors: Enum.map(errors, &Map.take(&1, [:code, :message]))},
      message: Enum.map_join(errors, "\n", & &1.message)
    }
  end

  # 候选结构与真实材料资格各有独立输入；同一响应已证的错误一次回流，
  # 不让条目失败隐藏合法形状的引用问题，也不让坏形状进入资格推断。
  defp parse_native_result(
         %{tool_calls: [call]} = result,
         request,
         actual_request,
         task_schema,
         active_schema,
         source_observation_refs
       ) do
    report = call |> map_get(:arguments) |> map_get(:self_report)
    refs_shape = CreativeSelfReport.validate_creative_self_report_refs(report)

    parsed =
      result
      |> decode_native_result(request, refs_shape, task_schema, active_schema)
      |> enforce_companion_scope(request)
      |> enforce_artifact_shape(request)

    errors =
      used_context_ref_errors(refs_shape, report, actual_request) ++
        source_claim_errors(refs_shape, report, actual_request, source_observation_refs)

    case errors do
      [] -> parsed
      errors -> %__MODULE__{status: :error, errors: parsed.errors ++ errors}
    end
  end

  defp used_context_ref_errors(:ok, report, actual_request) when is_map(report) do
    with used when is_list(used) <- map_get(report, :used_context_refs),
         {:error, _reason} <- RequestIR.validate_used_refs(actual_request, used) do
      [
        %{
          code: "used_context_refs_invalid",
          message: "used_context_refs 必须来自本次实际供应的 Base 或 Observation；作者消息来源、未读及其它调用的引用不具备资格"
        }
      ]
    else
      _ -> []
    end
  end

  defp used_context_ref_errors(_refs_shape, _report, _actual_request), do: []

  # The source-dependent operation's actual read proof is supplied by the
  # application, not by the model. The declaration is still only a claim.
  defp source_claim_errors(_shape, _report, _request, nil), do: []
  defp source_claim_errors({:error, _}, _report, _request, _refs), do: []

  defp source_claim_errors(:ok, report, request, refs) do
    eligible =
      request
      |> RequestIR.usable_observation_refs()
      |> Enum.map(fn ref -> if is_map(ref), do: map_get(ref, :ref), else: ref end)

    used = if is_map(report), do: map_get(report, :used_context_refs), else: nil

    cond do
      not qualified_source_refs?(refs, eligible) ->
        [%{code: "source_evidence_unavailable", message: "当前目标没有可核定的实际读页身份；须重新核对目标材料，不可补造引用。"}]

      is_list(used) and Enum.any?(used, &(&1 in refs)) ->
        []

      true ->
        [
          %{
            code: "source_context_claim_required",
            message:
              "此任务依赖实际目标读页；请依据原读页完成创作，并在 self_report.used_context_refs 中如实声明真正使用的目标观察身份。仅目录、无关材料、空或缺失声明不能证明来源；不可补造或复制全部供应引用。"
          }
        ]
    end
  end

  defp qualified_source_refs?(refs, eligible) when is_list(refs) and refs != [] do
    Enum.all?(
      refs,
      &(is_binary(&1) and String.starts_with?(&1, "observation:") and &1 in eligible)
    )
  end

  defp qualified_source_refs?(_refs, _eligible), do: false

  # 已通过共同接收口的单具名调用资格；不接收 JSON 文本或二次生成。
  defp decode_native_result(
         %{tool_calls: [call]} = result,
         request,
         refs_shape,
         task_schema,
         active_schema
       ) do
    arguments = map_get(call, :arguments)

    with :ok <- validate_native_content(result),
         :ok <- refs_shape,
         true <- ToolArgumentSchema.valid?(arguments, task_schema),
         true <- ToolArgumentSchema.valid?(arguments, active_schema),
         :ok <- validate_raw_references(arguments),
         {:ok, items} <- ToolOutputContract.validate_creative_items(map_get(arguments, :items)),
         {:ok, companions} <-
           ToolOutputContract.validate_prose_companion_artifacts(
             map_get(arguments, :companion_artifacts)
           ),
         :ok <- ToolOutputContract.validate_unique_item_ids(items, companions),
         {:ok, self_report} <-
           CreativeSelfReport.normalize_creative_self_report(map_get(arguments, :self_report)) do
      call_ref = provider_call_ref(result)

      %__MODULE__{
        status: :ok,
        items: put_provider_call_ref(items, call_ref),
        companion_artifacts: put_provider_call_ref(companions, call_ref),
        self_report: self_report,
        provider_call_ref: call_ref
      }
    else
      false ->
        invalid_native_schema(arguments, request)

      {:error, %{code: code, message: message}} ->
        error(code, message)
    end
  end

  defp invalid_native_schema(arguments, request) do
    case ToolOutputContract.validate_task_primary_item_count(
           request.artifact_type,
           map_get(arguments, :items),
           request.task
         ) do
      {:error, %{code: "invalid_primary_item_count" = code, message: message}} ->
        error(code, message)

      _ ->
        error(
          "provider_response_invalid",
          "原始候选参数不符合本次工具 schema；只提交已声明字段，并遵守字段类型、必填项和嵌套形状。" <> @candidate_response_guidance
        )
    end
  end

  defp validate_native_content(result) do
    if Map.get(result, :content, Map.get(result, "content")) in [nil, ""],
      do: :ok,
      else: {:error, %{code: "provider_response_invalid", message: @candidate_response_guidance}}
  end

  defp validate_raw_references(arguments) do
    items = map_get(arguments, :items) ++ (map_get(arguments, :companion_artifacts) || [])

    Enum.find_value(items, fn item ->
      case CreativeItemAttributes.validate_raw_references(item) do
        :ok -> nil
        error -> error
      end
    end) || :ok
  end

  defp map_get(map, key) when is_map(map), do: Map.get(map, key) || Map.get(map, to_string(key))
  defp map_get(_, _), do: nil

  defp provider_call_ref(result) when is_map(result) do
    Map.get(result, :provider_call_ref) || Map.get(result, "provider_call_ref") ||
      Map.get(result, :provider_call_id) || Map.get(result, "provider_call_id") ||
      map_get(map_get(result, :provider_output), :provider_call_ref)
  end

  defp put_provider_call_ref(items, nil), do: items

  defp put_provider_call_ref(items, provider_call_ref) do
    Enum.map(items, &Map.put(&1, :provider_call_ref, provider_call_ref))
  end

  def error(code, message, type \\ nil) do
    error = %{code: code, message: message}
    error = if is_nil(type), do: error, else: Map.put(error, :type, type)

    %__MODULE__{
      status: :error,
      errors: [error]
    }
  end
end
