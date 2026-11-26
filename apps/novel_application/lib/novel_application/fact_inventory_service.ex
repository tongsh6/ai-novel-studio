defmodule NovelApplication.FactInventoryService do
  require NovelTelemetry.LogEmit

  @moduledoc """
  设定盘点提炼引擎（VS-00G CP4b / §3.3）：读作品现状材料（正文/摘要）→ 模型提炼
  "事实上已存在"的设定 → 结构化提案（角色/世界规则/伏笔）。

  提炼可行性经 live 探针实证（`scripts/vs00g_inventory_probe.exs`，2026-07-23：
  真实 LM Studio 从百章标本正文提炼主角+配角+世界规则+伏笔全带依据章）。

  运行态反馈纠错共享实际 Gateway 准入与进展政策；独立操作保持有限策略。
  只对已校验的完整材料提案返回成功，不以重发、分批或失败回退冒充进展。
  Provider 直接返回既有 creative item canonical 字段（item_id/title/body/rationale），
  application 只按 artifact_type 分组，不修补创作字节（I1 因果绑定）。
  提案是 tentative 材料，落位走既有 seed 采纳边界（06 §4.5.2），本服务不写权威层。
  """

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelApplication.AuxTaskBuilder
  alias NovelApplication.FactInventoryRequest
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.Contracts.ToolOutputContract
  alias NovelCommon.RequestIR
  alias NovelDomain.TentativeArtifactSet

  @type material_item :: %{
          required(:seq) => non_neg_integer(),
          required(:title) => String.t(),
          required(:prose) => String.t(),
          optional(:kind) => :chapter_summary | :chapter_prose | atom(),
          optional(:version) => String.t() | nil,
          optional(:truncated) => boolean()
        }
  @type proposal :: %{
          characters: [map()],
          world_rules: [map()],
          foreshadowings: [map()]
        }

  @skeleton_fields ~w(target_length planned_volumes serial_form)

  # B27 CP3c：artifact_type 词表白名单单一真源（prompt / 解析分组 / 合并 / artifact_sets
  # 全从本模块取；不散落在 flow 里另写副本）。提案家族仍走既有 seed 采纳边界。
  @inventory_seed_types ["character_seed", "world_rule_seed", "foreshadowing_seed"]
  @skeleton_suggestion_type "work_skeleton_suggestion"
  @foreshadowing_resolution_type "foreshadowing_resolution"

  # artifact_type → proposal bucket 的单一真源（有序：决定 artifact_set 的 canonical 顺序）。
  @proposal_bucket_pairs [
    {"character_seed", :characters},
    {"world_rule_seed", :world_rules},
    {"foreshadowing_seed", :foreshadowings},
    {"work_skeleton_suggestion", :skeleton_suggestions},
    {"foreshadowing_resolution", :foreshadowing_resolutions}
  ]
  @proposal_buckets Map.new(@proposal_bucket_pairs)

  # AU12 回归修复：artifact_type 字符串 → 固定 atom 的显式真源（仅编译期字面量）。
  # 禁止 String.to_existing_atom/动态建 atom：artifact_sets 在首轮盘点时若依赖模块未加载，
  # 会 badarg（work_skeleton_suggestion）。未知类型返回 :error，由调用方跳过/报错，不 crash。
  @artifact_type_atoms %{
    "character_seed" => :character_seed,
    "world_rule_seed" => :world_rule_seed,
    "foreshadowing_seed" => :foreshadowing_seed,
    "work_skeleton_suggestion" => :work_skeleton_suggestion,
    "foreshadowing_resolution" => :foreshadowing_resolution
  }

  @doc "artifact_type 字符串 → 固定 atom（显式白名单；未知返回 :error，不动态建 atom）。"
  @spec artifact_type_atom(term()) :: {:ok, atom()} | :error
  def artifact_type_atom(type) when is_binary(type), do: Map.fetch(@artifact_type_atoms, type)
  def artifact_type_atom(_type), do: :error

  @doc "artifact_type → proposal bucket 的单一真源（解析与 flow 分组共用）。"
  def proposal_buckets, do: @proposal_buckets

  @doc "有序 artifact_type/bucket 对（artifact_sets canonical 顺序单一真源，供测试/审计）。"
  def proposal_bucket_pairs, do: @proposal_bucket_pairs

  @doc "提案分组的 canonical keys（flow 合并/摘要遍历共用）。"
  def proposal_keys, do: @proposal_bucket_pairs |> Enum.map(&elem(&1, 1)) |> Enum.uniq()

  @doc "本轮允许的 artifact_type 词表（按缺位规划字段/未回收伏笔条件展开）。"
  @spec inventory_artifact_types(keyword()) :: [String.t()]
  def inventory_artifact_types(opts \\ []) do
    types = @inventory_seed_types

    types
    |> maybe_add_type(
      Keyword.get(opts, :missing_skeleton_fields, []) != [],
      @skeleton_suggestion_type
    )
    |> maybe_add_type(
      Keyword.get(opts, :unresolved_foreshadows, []) != [],
      @foreshadowing_resolution_type
    )
  end

  defp maybe_add_type(types, true, type), do: types ++ [type]
  defp maybe_add_type(types, _false, _type), do: types

  @doc """
  盘点提炼：材料 → 提案。`materials` 为 `[%{seq, title, prose}]`（application 装配
  时从章正文读端口读取并截断）。返回结构化提案或错误。
  """
  @spec inventory([material_item()], Execution.dependency(), keyword()) ::
          {:ok, proposal()} | {:error, term()}
  def inventory(materials, provider_execution, opts \\ []) when is_list(materials) do
    case inventory_with_meta(materials, provider_execution, opts) do
      {:ok, proposal, _meta} -> {:ok, proposal}
      {:error, reason, _meta} -> {:error, reason}
    end
  end

  @doc """
  与 `inventory/3` 相同，同时返回局部请求统计（成功与失败均保留）。
  资源授权和累计消费由真实 Gateway/ProviderRunLog 裁决，不采用本地统计补账。

  `opts[:missing_skeleton_fields]`（VS-00G CP4d）：当前作品缺位的全书规划字段
  （target_length/planned_volumes/serial_form 子集）。非空时提炼额外产出
  `work_skeleton_suggestion` 建议（每字段一条，采纳=立项字段回写）；只建议
  缺位字段，不覆盖作者已立值。
  """
  @spec inventory_with_meta([material_item()], Execution.dependency(), keyword()) ::
          {:ok, proposal(), map()} | {:error, term(), map()}
  def inventory_with_meta(materials, provider_execution, opts \\ []) when is_list(materials) do
    missing_fields = normalize_missing_fields(Keyword.get(opts, :missing_skeleton_fields, []))
    known_characters = normalize_known_characters(Keyword.get(opts, :known_characters, []))

    unresolved_foreshadows =
      normalize_unresolved_foreshadows(Keyword.get(opts, :unresolved_foreshadows, []))

    with {:ok, task} <- inventory_task(materials, opts),
         result_fn when is_function(result_fn, 1) <- Execution.result_fn(provider_execution),
         {:ok, limit} <- NativeToolExchange.effective_limit(provider_execution) do
      request =
        FactInventoryRequest.build(
          materials,
          task,
          missing_fields,
          known_characters,
          unresolved_foreshadows,
          inventory_artifact_types(
            missing_skeleton_fields: missing_fields,
            unresolved_foreshadows: unresolved_foreshadows
          ),
          opts
        )

      exchange = %{
        fun: result_fn,
        runtime_owned?: Execution.admission_bound?(provider_execution),
        limit: limit,
        rejected: MapSet.new(),
        count: 0
      }

      do_extract(request, exchange)
    else
      nil -> extraction_error(:provider_execution_missing, 0)
      {:error, reason} -> extraction_error(reason, 0)
      {:error, code, message} -> extraction_error({code, message}, 0)
    end
  end

  # B27 CP3c：材料 → AuthoringTask（范围/版本/完整度/省略由真实材料字段组装）。
  # D5 降批时每批材料重新组装 task，禁止静默沿用全量材料语义。
  defp inventory_task(materials, opts) do
    case Keyword.get(opts, :task) do
      %AuthoringTask{} = task ->
        {:ok, task}

      nil ->
        AuxTaskBuilder.for_fact_inventory(%{
          work_id: Keyword.get(opts, :work_id),
          materials: materials,
          author_goal: Keyword.get(opts, :author_goal),
          author_words: Keyword.get(opts, :author_words)
        })

      _other ->
        {:error, :invalid_authoring_task}
    end
  end

  # 已在档角色名单（M4 实锤）：盘点材料此前只有正文，模型看不到档案已有谁，
  # 每次盘点都把已在档角色当「新发现」重提，采纳后堆出重复档案行。盘点的语义是
  # 补全缺口——已经有的不算缺口。
  defp normalize_known_characters(names) when is_list(names) do
    names
    |> Enum.map(fn
      name when is_binary(name) ->
        String.trim(name)

      %{} = character ->
        character
        |> Map.get(:name, Map.get(character, "name", ""))
        |> to_string()
        |> String.trim()

      other ->
        other |> to_string() |> String.trim()
    end)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp normalize_known_characters(_names), do: []

  # 未回收伏笔清单（VS00F 刀④ CP3）：注入账面引用（foreshadow_<id>）与标签，
  # 让回收提案能身份锚定账面条目，不臆造目标。
  defp normalize_unresolved_foreshadows(items) when is_list(items) do
    items
    |> Enum.map(fn
      %{} = item ->
        ref = item |> Map.get(:ref, Map.get(item, "ref", "")) |> to_string() |> String.trim()

        label =
          item |> Map.get(:label, Map.get(item, "label", "")) |> to_string() |> String.trim()

        %{ref: ref, label: label}

      _other ->
        %{ref: "", label: ""}
    end)
    |> Enum.reject(&(&1.ref == "" or &1.label == ""))
  end

  defp normalize_unresolved_foreshadows(_items), do: []

  defp normalize_missing_fields(fields) when is_list(fields) do
    fields
    |> Enum.map(&to_string/1)
    |> Enum.filter(&(&1 in @skeleton_fields))
    |> Enum.uniq()
  end

  defp normalize_missing_fields(_fields), do: []

  defp do_extract(request, exchange) do
    case RequestIR.prepare_request(request, tool_names: []) do
      {:ok, prepared} ->
        consume_extraction(exchange.fun.(prepared), prepared, %{
          exchange
          | count: exchange.count + 1
        })

      {:error, reason} ->
        extraction_error(reason, exchange.count)
    end
  end

  defp consume_extraction({:ok, %{content: content} = result}, request, exchange) do
    parsed =
      if Map.get(result, :tool_calls, []) == [],
        do: parse_proposal(content, provider_call_ref(result)),
        else: {:error, :unexpected_inventory_tool_call}

    case parsed do
      {:ok, proposal} ->
        {:ok, proposal, %{provider_call_count: exchange.count}}

      {:error, reason} ->
        correct_extraction(request, result, reason, exchange)
    end
  end

  defp consume_extraction(
         {:error, %{type: :provider_execution_not_admitted} = reason},
         _request,
         exchange
       ),
       do: extraction_error(reason, exchange.count - 1)

  defp consume_extraction({:error, reason}, request, exchange) do
    if not exchange.runtime_owned? and retryable_independent_error?(reason) and
         NativeToolExchange.capacity_possible?(exchange.limit, exchange.count) do
      NovelTelemetry.LogEmit.emit(:fact_inventory, :retry, :start, %{
        reason: "independent_transport_retry"
      })

      do_extract(request, exchange)
    else
      extraction_error(reason, exchange.count)
    end
  end

  defp consume_extraction(_other, _request, exchange),
    do: extraction_error(:invalid_inventory_response, exchange.count)

  defp retryable_independent_error?(%{retryable: false}), do: false
  defp retryable_independent_error?(_reason), do: true

  defp correct_extraction(request, result, reason, exchange) do
    feedback = %{
      reason_code: "inventory_json_invalid",
      detail: %{reason: inspect(reason) |> String.slice(0, 500)},
      message: "你上一次的输出不是合法 JSON 提案。保持原任务、材料范围与输出契约不变，只修正 JSON 协议格式。"
    }

    signature = NativeToolExchange.rejection_signature(result, feedback)

    outcome =
      NativeToolExchange.correction_outcome(
        exchange.runtime_owned?,
        exchange.limit,
        exchange.count,
        exchange.rejected,
        signature
      )

    case outcome do
      :retry ->
        request = correction_request(request, result, feedback, exchange)
        do_extract(request, %{exchange | rejected: MapSet.put(exchange.rejected, signature)})

      :no_progress ->
        extraction_error({:inventory_no_progress, reason}, exchange.count)

      :exhausted ->
        extraction_error(reason, exchange.count)
    end
  end

  defp extraction_error(reason, count), do: {:error, reason, %{provider_call_count: count}}

  @doc """
  从 provider 原文解析提案。顶层是 canonical item 数组，每项用 `artifact_type`
  指向既有 seed 家族；title/body/rationale 原样保留，只补 provider_call_ref。
  """
  @spec parse_proposal(String.t()) :: {:ok, proposal()} | {:error, term()}
  def parse_proposal(content), do: parse_proposal(content, nil)

  @doc false
  @spec parse_proposal(String.t(), String.t() | nil) :: {:ok, proposal()} | {:error, term()}
  def parse_proposal(content, provider_call_ref) when is_binary(content) do
    with [json | _] <- Regex.run(~r/\[.*\]/su, content),
         {:ok, decoded} when is_list(decoded) <- Jason.decode(json),
         {:ok, grouped} <- validate_and_group(decoded, provider_call_ref) do
      {:ok, grouped}
    else
      nil -> {:error, :no_json}
      {:ok, _other} -> {:error, :invalid_proposal_shape}
      {:error, reason} -> {:error, reason}
    end
  end

  def parse_proposal(_content, _provider_call_ref), do: {:error, :invalid_content}

  @doc """
  把盘点提案按既有 seed 家族分成 TentativeArtifactSet。只分组并加运行期 envelope，
  item_id/title/body/rationale/provider_call_ref 原样保留，不生成新 artifact 类型。
  """
  @spec artifact_sets(proposal(), map()) :: [TentativeArtifactSet.t()]
  def artifact_sets(proposal, attrs) when is_map(proposal) and is_map(attrs) do
    # artifact_type → proposal bucket 的映射唯一真源是 @proposal_buckets：
    # 这里反转得到 {artifact_type, items}，不另写第二份类型清单。
    @proposal_bucket_pairs
    |> Enum.flat_map(fn {artifact_type, bucket} ->
      case artifact_type_atom(artifact_type) do
        {:ok, atom_type} -> [{atom_type, Map.get(proposal, bucket, [])}]
        :error -> []
      end
    end)
    |> Enum.reject(fn {_type, items} -> items == [] end)
    |> Enum.map(fn {artifact_type, items} ->
      %TentativeArtifactSet{
        artifact_set_id: NovelFoundation.ID.unique("as_inventory"),
        artifact_type: artifact_type,
        items: items,
        source_turn_ref: Map.fetch!(attrs, :source_turn_ref),
        source_tool_result_ref: Map.fetch!(attrs, :source_tool_result_ref),
        context_refs: List.wrap(Map.get(attrs, :context_refs))
      }
    end)
  end

  defp correction_request(request, result, feedback, exchange) do
    if is_binary(Map.get(request.run, :run_id)) and is_binary(Map.get(result, :provider_run_ref)) and
         is_binary(Map.get(result, :provider_call_ref)) do
      {request, result} = RequestIR.append_assistant_result(request, result)

      NativeToolExchange.reject_response(
        request,
        result,
        feedback,
        NativeToolExchange.feedback_receipt_context(exchange.limit, exchange.count, true)
      )
    else
      # An independent injected callback may provide text without physical identity.
      # Retain its actual feedback, never fabricate Provider references.
      RequestIR.append_scope_update(
        request,
        %{
          context: %{
            prior_result: %{
              status: "rejected",
              reason_code: feedback.reason_code,
              output_excerpt: String.slice(result.content || "", 0, 500),
              correction: feedback.message
            }
          }
        },
        %{
          scope_revision: RequestIR.next_scope_revision(request),
          change_reason: "inventory_correction"
        }
      )
    end
  end

  defp validate_and_group(decoded, provider_call_ref) do
    decoded
    |> Enum.reduce_while(
      %{
        characters: [],
        world_rules: [],
        foreshadowings: [],
        skeleton_suggestions: [],
        foreshadowing_resolutions: []
      },
      fn raw, grouped ->
        with {:ok, bucket} <- proposal_bucket(raw),
             {:ok, [item]} <- ToolOutputContract.validate_creative_items([raw]),
             {:ok, item} <- ensure_skeleton_slots(bucket, item) do
          item = maybe_put_provider_call_ref(item, provider_call_ref)
          {:cont, Map.update!(grouped, bucket, &(&1 ++ [item]))}
        else
          {:error, reason} -> {:halt, {:error, reason}}
        end
      end
    )
    |> case do
      {:error, _reason} = error ->
        error

      %{
        characters: [],
        world_rules: [],
        foreshadowings: [],
        skeleton_suggestions: [],
        foreshadowing_resolutions: []
      } ->
        {:error, :empty_proposal}

      grouped ->
        {:ok, grouped}
    end
  end

  # 全书规划建议必须带合法结构化槽位（字段名+可落库的值），否则视为坏输出走重试——
  # 不静默丢弃、不代模型补值（I1：结构化槽位与创作字节同样不修补）。
  defp ensure_skeleton_slots(:skeleton_suggestions, item) do
    if is_binary(Map.get(item, :skeleton_field)) and Map.has_key?(item, :skeleton_value) do
      {:ok, item}
    else
      {:error, :invalid_skeleton_suggestion}
    end
  end

  defp ensure_skeleton_slots(_bucket, item), do: {:ok, item}

  defp proposal_bucket(raw) when is_map(raw) do
    type = Map.get(raw, "artifact_type") || Map.get(raw, :artifact_type)

    case Map.fetch(@proposal_buckets, to_string(type || "")) do
      {:ok, bucket} -> {:ok, bucket}
      :error -> {:error, {:unsupported_inventory_artifact_type, type}}
    end
  end

  defp proposal_bucket(_raw), do: {:error, :invalid_inventory_item}

  defp provider_call_ref(result) do
    Map.get(result, :provider_call_ref) || Map.get(result, "provider_call_ref") ||
      Map.get(result, :provider_call_id) || Map.get(result, "provider_call_id")
  end

  defp maybe_put_provider_call_ref(item, ref) when is_binary(ref),
    do: Map.put(item, :provider_call_ref, ref)

  defp maybe_put_provider_call_ref(item, _ref), do: item
end
