defmodule NovelCommon.Contracts.ToolOutputContract do
  @moduledoc """
  Validation helpers for creative tool output contracts.
  """

  alias NovelCommon.AuthorVisible.Text
  alias NovelCommon.Contracts.CreativeItemAttributes
  alias NovelCommon.Contracts.CreativeSelfReport
  alias NovelCommon.Contracts.ToolArgumentSchema

  @world_artifact_types [
    :world_setting,
    :foreshadowing_seed,
    :world_rule_seed,
    :style_rule_seed,
    :constraint_seed
  ]

  @creative_artifact_types [
                             :character_seed,
                             :character_evolution_seed,
                             :plot_direction,
                             :outline_draft,
                             :scene_draft,
                             :prose_fragment,
                             :prose_formatting_plan
                           ] ++ @world_artifact_types

  @prose_companion_artifact_types [
    :character_seed,
    :foreshadowing_seed,
    :world_rule_seed,
    :constraint_seed
  ]

  # AU-09 / VS-00M 6.5.3: independent creative and inventory items.
  # This is the business-unit policy, not a display or persistence heuristic.
  @independent_item_types @world_artifact_types ++
                            [
                              :character_seed,
                              :work_skeleton_suggestion,
                              :foreshadowing_resolution
                            ]
  @independent_item_type_names Enum.map(@independent_item_types, &Atom.to_string/1)

  defp describe_item_units(schema, type) do
    if independent_items?(type) do
      Map.put(schema, :description, "每个 item 是独立可供作者采纳的完整候选；需要共同成立的复合内容写在同一 item 的 body 中。")
    else
      schema
    end
  end

  @doc "Whether each item represents an independent author adoption unit."
  def independent_items?(type) when is_atom(type), do: type in @independent_item_types
  def independent_items?(type) when is_binary(type), do: type in @independent_item_type_names
  def independent_items?(_type), do: false

  @doc "An already materialized independent candidate cannot contain multiple items."
  def validate_adoption_unit(type, items)
      when type in [:character_evolution_seed, "character_evolution_seed"] do
    case validate_evolution_shape(type, items, []) do
      :ok -> :ok
      {:error, _} -> {:error, :invalid_adoption_unit}
    end
  end

  def validate_adoption_unit(type, items) do
    if independent_items?(type) and is_list(items) and length(items) != 1,
      do: {:error, :invalid_adoption_unit},
      else: :ok
  end

  @doc "Closed native candidate arguments; the receiver validates this same schema."
  def creative_output_schema(type, task) do
    companions =
      Enum.map(@prose_companion_artifact_types, fn companion_type ->
        schema = CreativeItemAttributes.schema(companion_type)

        %{
          schema
          | required: ["artifact_type" | schema.required],
            properties:
              Map.put(schema.properties, :artifact_type, %{enum: [Atom.to_string(companion_type)]})
        }
      end)

    %{
      type: "object",
      required: ["items"],
      additionalProperties: false,
      properties: %{
        items:
          type
          |> primary_item_cardinality(revision_modification_scope(task))
          |> describe_item_units(type)
          |> Map.put(
            :items,
            CreativeItemAttributes.schema(type, target_segment_mapping_required?(type, task))
          ),
        companion_artifacts: companion_schema(type, companions),
        self_report: CreativeSelfReport.schema()
      }
    }
  end

  defp companion_schema(type, companions) do
    schema = %{type: "array", items: %{anyOf: companions}}

    if type in [:character_evolution_seed, "character_evolution_seed"],
      do: Map.put(schema, :maxItems, 0),
      else: schema
  end

  @spec creative_output_contract_ref() :: String.t()
  def creative_output_contract_ref, do: "tentative_artifact_v2"

  @spec creative_artifact_types() :: [atom()]
  def creative_artifact_types, do: @creative_artifact_types

  @doc "世界设定能力的合法产物类型，判断、计划和实际任务共用。"
  def world_artifact_types, do: @world_artifact_types

  def world_artifact_field_schema do
    %{
      type: "string",
      enum: Enum.map(@world_artifact_types, &Atom.to_string/1),
      description: "world_building 候选、执行或计划步必填；依据作者实际目标选择产物类型，其它能力不提供（包括 null）。"
    }
  end

  @doc "Main Agent delivery control; a plan step identifies an obligation, never an authorization."
  def native_candidate_schema(name, schema)
      when name in ~w(world_building character_design character_evolution plot_outline prose_writing) do
    update_in(
      schema.properties,
      &Map.merge(&1, %{
        plan_step_ref: %{
          type: "string",
          minLength: 1,
          description: "当前计划的真实未交付 step_id。多项相同能力义务必须明确选择；无计划不填。此引用不是执行授权。"
        },
        continue_after_delivery: %{
          type: "boolean",
          description: "无计划且还有后续工作时填 true；单项直接交付可省略。已有计划的交付均返回主 Agent 再决定下一行动。"
        }
      })
    )
  end

  def native_candidate_schema(_name, schema), do: schema

  @doc "主 Agent 的稳定世界设定创建工具；类型选择与候选形状沿现有产物契约。"
  def world_creation_tool do
    schema = world_creation_schema(:world_setting)

    items =
      Enum.map(@world_artifact_types, &CreativeItemAttributes.schema/1)
      |> Enum.uniq()

    schema =
      schema
      |> put_in([:properties, :artifact_type], world_artifact_field_schema())
      |> put_in([:properties, :items, :items], %{anyOf: items})

    %{
      name: "world_building",
      description:
        "提出供作者审阅的世界设定、伏笔、世界规则、风格规则或创作约束候选。" <>
          "artifact_type 按真实作者目标选择；不登记作者原文、不修订或采纳既有对象、不写作品事实。" <>
          "只返回该原生工具调用，content 必须为 null 或空字符串。",
      input_schema: native_candidate_schema("world_building", schema)
    }
  end

  @doc "新角色候选使用现有角色产物的闭合契约，不授予已有角色修改权。"
  def character_creation_tool do
    %{
      name: "character_design",
      description:
        "设计供作者审阅的新角色候选；每个 item 独立可采纳。角色身份使用 narrative_role，" <>
          "需要既有角色材料时按需 archive_read，未读材料不能冒充事实。不得修改、替代已有角色主档案、采纳或写入作品。content 必须为 null 或空字符串。",
      input_schema: native_candidate_schema("character_design", character_creation_schema())
    }
  end

  def character_creation_schema do
    creative_output_schema(:character_seed, nil)
    |> put_in([:properties, :companion_artifacts], %{type: "array", maxItems: 0})
  end

  @doc "角色演化复用单事件记忆候选契约，不授予主档案修改权。"
  def character_evolution_tool do
    %{
      name: "character_evolution",
      description:
        "基于作者给出的事件和实际读取的已有角色/剧情，提出一个待采纳演化记忆事件；" <>
          "只记录这次变化、原因和影响，使用 memory_subtype 标记长期弧光、当前状态或关系变化。" <>
          "角色身份不清或缺必要材料时先读取档案或澄清，不创建新角色、不替换主档案、不采纳。content 必须为 null 或空字符串。",
      input_schema:
        native_candidate_schema(
          "character_evolution",
          creative_output_schema(:character_evolution_seed, nil)
        )
    }
  end

  @doc "主 Agent 的大纲候选沿用既有大纲条目与采纳合同。"
  def outline_creation_tool do
    %{
      name: "plot_outline",
      description:
        "根据当前作者目标、真实规划使命和实际材料提交完整待采纳大纲；只产出要求的卷/章层级和数量。" <>
          "若 Scope 存在 volume_scope，严格限定在该下一卷和新章范围。不得直接修改或采纳作品。content 必须为 null 或空字符串。\n" <>
          outline_guidance(),
      input_schema:
        native_candidate_schema("plot_outline", creative_output_schema(:outline_draft, nil))
    }
  end

  def outline_guidance do
    """
    每个条目是 JSON 对象，必须包含以下键：
    - "item_id"：你生成的短标识符（不含空格）
    - "title"：本条目的大纲对象标题，按下述对应层级的形状填写
    - "body"：本条目的结构化规划内容
    - "rationale"：一句话说明该条目在整体结构中的作用（或 null）

    根据 authoring_task.author_goal 与 scope 确定本轮规划层级，只产出目标要求的对象。
    卷级规划可以仅包含卷蓝图，不必附带章计划；作者未要求新增章节时不得另造章节。

    卷蓝图条目：title 必须为“卷蓝图”；body 必须为单行，子槽用｜分隔：
    卷标题｜序号：N｜目标冲突：…｜弧光阶段：…｜地图边界：…｜支线启动：…｜支线推进：…｜支线收束：…｜高潮章：…｜爽点密度：…｜缓冲章：…｜新人物：…｜新设定：…｜新地图：…
    序号从 1 起并遵守已有卷顺序；没有依据的子槽可以省略，标签不要改写。
    高潮章/缓冲章只引用已有或本轮实际规划的章标题；仅规划卷蓝图时不得为填槽新建章节。

    章计划条目：title 为章节标题，格式建议为“第NN章：标题”；body 逐行包含以下标签：
      章功能定位：推进章 / 铺垫章 / 高潮章 / 过渡章 / 转折章之一或自然语言等价描述
      情节推进：本章推进什么外部事件
      人物变化：本章人物状态或关系发生什么变化
      信息释放：本章向读者释放什么信息
      伏笔动作：本章新埋、推进或回收什么伏笔
      情绪定位：本章读者应感受到的情绪
      章首拉力：开章吸引读者继续读的钩子
      章尾断章：章尾悬念、危机或期待断点
      字数与场次：建议字数与场次划分
      另可按叙事需要给出逐场计划（每场一行，1-3 行；没把握就省略场次行）：
      场次：场名｜目标：该场必须发生的改变｜议程：出场人物各自想要什么｜情绪：该场情绪基调
      可选的逐场子槽（与场次同在一行、用｜分隔；按叙事需要任选，没把握可省略，不要求每场都有）：
      阻力：该场阻力或两难｜转折：该场转折｜后果：该场后果
      读者得知：本场读者得知什么｜主角得知：本场主角得知什么｜仍隐藏：本场仍对读者/主角隐藏什么
      对白表面：对白表面在谈什么｜潜台词：对白暗里争什么
      感官：该场时空与感官锚点（如潮湿霉味、风扇噪音）
    - "chapter_ref"（可选）：若该章在上下文「作品章节」索引中已存在，**逐字复制**该条目的
      `chapter_ref`（形如 `chapter:<uuid>`）；新规划的章省略该字段；不得自行编造、改写 ref，
      也不得把 ref 拼进 title 或 body。只有确实复制的 ref 才能填。
    """
    |> String.trim()
  end

  @doc "普通首稿和续写使用同一个稳定原生工具，正文条目仍由现有产物契约定义。"
  def prose_creation_tool do
    %{
      name: "prose_writing",
      description:
        "生成待作者审阅的正文候选。章目标使用实际读取的 target_chapter_ref；作者明确选章且本次 Scope 已绑定时可省略重复的 target_chapter_ref，提供时必须与作者选章一致；" <>
          "章首稿 authoring_intent=none 须核当前空章，续写 authoring_intent=continuation 须读当前已采纳正文及章设计。" <>
          "章绑定任务在 self_report.used_context_refs 中如实声明实际使用的目标章读页 observation_ref；仅目录或无关材料不成立。" <>
          "未指定章且不依赖章正文的首稿不提供 target_chapter_ref，不建章或自动归章。作者明确篇幅时提交 target_word_count；无要求不虚构。" <>
          "items 是正文候选，伴生候选沿原契约；不重写、修订、排版、登记作者原文或采纳。content 必须为 null 或空字符串。",
      input_schema: native_candidate_schema("prose_writing", prose_creation_schema(nil))
    }
  end

  @doc "宽目录与已绑定任务的精确接收共用正文 schema。"
  def prose_creation_schema(nil) do
    :prose_fragment
    |> creative_output_schema(nil)
    |> Map.update!(:required, &(&1 ++ ["authoring_intent"]))
    |> put_in([:properties, :target_chapter_ref], %{type: "string", minLength: 1})
    |> put_in([:properties, :authoring_intent], %{type: "string", enum: ~w(none continuation)})
    |> put_in([:properties, :target_word_count], %{type: "integer", minimum: 1})
  end

  def prose_creation_schema(task) do
    chapter_ref = map_get(task.scope, :target_chapter_ref)
    intent = if task.kind == :continuation, do: "continuation", else: "none"

    schema =
      prose_creation_schema(nil)
      |> put_in([:properties, :authoring_intent, :enum], [intent])

    schema =
      if is_binary(chapter_ref) do
        schema
        |> Map.update!(:required, &(&1 ++ ["target_chapter_ref"]))
        |> put_in([:properties, :target_chapter_ref, :enum], [chapter_ref])
      else
        update_in(schema.properties, &Map.delete(&1, :target_chapter_ref))
      end

    case map_get(task.output_contract, :target_word_count) do
      nil ->
        update_in(schema.properties, &Map.delete(&1, :target_word_count))

      count ->
        schema
        |> Map.update!(:required, &(&1 ++ ["target_word_count"]))
        |> put_in([:properties, :target_word_count, :enum], [count])
    end
  end

  @doc "普通待采纳正文修订的稳定主 Agent 工具；精确接收以实际任务绑定为准。"
  def pending_prose_revision_tool do
    %{
      name: "revise_pending_artifact",
      description:
        "修订普通待采纳正文候选（不是已采纳章的范围替换或排版计划）。先读取同一候选的 session_adoptions 详情；局部修订用 target_segments，填写本轮实际读页中的目标存储片段 ID，items 仅提交授权段的映射替换。自然段定位使用读页 target_segments[].natural_paragraph.ordinal（全正文从1起），不是行号或 segment_id 数字；长段可对应多个存储片段，按真实范围取得完整读页后再选段；整份修订用 whole_candidate，须已读全份候选，items 提交完整正文。self_report.used_context_refs 如实声明实际使用的目标读页 observation_ref；仅目录或无关材料不成立。不要改变未选区间或新建伴生候选。候选仍待作者采纳；content 必须为 null 或空字符串。",
      input_schema: pending_prose_revision_schema(nil)
    }
  end

  @doc "共用现 creative item schema，不重复定义正文或映射字段。"
  def pending_prose_revision_schema(task) do
    scope = revision_modification_scope(task)
    base_ref = map_get(map_get(task || %{}, :scope) || %{}, :base_ref)
    scoped? = scope in [:target_segments, "target_segments"]
    directory? = is_nil(task)
    scopes = if directory?, do: ~w(target_segments whole_candidate), else: [to_string(scope)]
    ref_schema = %{type: "string", minLength: 1}

    ref_schema =
      if is_binary(base_ref), do: Map.put(ref_schema, :enum, [base_ref]), else: ref_schema

    schema =
      creative_output_schema(:prose_fragment, task)
      |> Map.update!(:required, &(&1 ++ ~w(pending_artifact_ref modification_scope)))
      |> put_in([:properties, :pending_artifact_ref], ref_schema)
      |> put_in([:properties, :modification_scope], %{type: "string", enum: scopes})
      |> put_in([:properties, :companion_artifacts], %{type: "array", maxItems: 0})

    apply_pending_revision_scope(schema, directory?, scoped?)
  end

  defp apply_pending_revision_scope(schema, false, false), do: schema

  defp apply_pending_revision_scope(schema, directory?, _scoped?) do
    schema =
      put_in(schema, [:properties, :target_segment_ids], %{
        type: "array",
        minItems: 1,
        uniqueItems: true,
        items: %{type: "string", minLength: 1}
      })

    if directory? do
      put_in(schema, [:properties, :items, :items], %{
        anyOf: [
          CreativeItemAttributes.schema(:prose_fragment, true),
          CreativeItemAttributes.schema(:prose_fragment)
        ]
      })
    else
      Map.update!(schema, :required, &(&1 ++ ["target_segment_ids"]))
    end
  end

  @doc "世界创建候选的类型精确接收 schema；不以宽目录 schema 扩大绑定任务。"
  def world_creation_schema(type) when type in @world_artifact_types do
    schema = creative_output_schema(type, nil)

    schema
    |> Map.update!(:required, &["artifact_type" | &1])
    |> put_in([:properties, :artifact_type], %{
      type: "string",
      enum: [Atom.to_string(type)]
    })
    |> put_in([:properties, :companion_artifacts], %{type: "array", maxItems: 0})
  end

  def normalize_world_artifact_type(type) do
    case normalize_artifact_type(type) do
      {:ok, type} when type in @world_artifact_types -> {:ok, type}
      _ -> {:error, {:invalid_world_artifact_type, type}}
    end
  end

  @doc "原始结构字段资格：非世界能力不允许 artifact_type，包括 null。"
  def validate_world_artifact_field(target, attrs) when is_map(attrs) do
    present? = Map.has_key?(attrs, :artifact_type) or Map.has_key?(attrs, "artifact_type")
    value = Map.get(attrs, :artifact_type, Map.get(attrs, "artifact_type"))

    cond do
      target == "world_building" and not present? ->
        {:error, :world_artifact_type_required}

      target == "world_building" ->
        case normalize_world_artifact_type(value) do
          {:ok, _} -> :ok
          {:error, _} = error -> error
        end

      present? ->
        {:error, :world_artifact_type_field_conflict}

      true ->
        :ok
    end
  end

  @spec known_creative_artifact_type?(atom() | String.t()) :: boolean()
  def known_creative_artifact_type?(type) do
    case normalize_artifact_type(type) do
      {:ok, _} -> true
      {:error, _} -> false
    end
  end

  @spec normalize_artifact_type(atom() | String.t()) :: {:ok, atom()} | {:error, map()}
  def normalize_artifact_type(type) when is_atom(type) do
    if type in @creative_artifact_types do
      {:ok, type}
    else
      {:error,
       %{code: "unknown_artifact_type", message: "unknown artifact_type: #{inspect(type)}"}}
    end
  end

  def normalize_artifact_type(type) when is_binary(type) do
    type
    |> String.to_existing_atom()
    |> normalize_artifact_type()
  rescue
    ArgumentError ->
      {:error, %{code: "unknown_artifact_type", message: "unknown artifact_type: #{type}"}}
  end

  def normalize_artifact_type(type) do
    {:error, %{code: "invalid_artifact_type", message: "invalid artifact_type: #{inspect(type)}"}}
  end

  @spec validate_creative_items(term()) :: {:ok, [map()]} | {:error, map()}
  def validate_creative_items(items) when is_list(items) and items != [] do
    items
    |> Enum.reduce_while([], fn raw, acc ->
      case normalize_item(raw) do
        {:ok, item} -> {:cont, [item | acc]}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
    |> case do
      {:error, _} = error -> error
      normalized -> normalized |> Enum.reverse() |> validate_unique_chapter_refs()
    end
  end

  def validate_creative_items([]) do
    {:error, %{code: "empty_items", message: "creative tool output must contain items"}}
  end

  def validate_creative_items(_items) do
    {:error,
     %{code: "invalid_items", message: "creative tool output items must be a non-empty list"}}
  end

  # The business unit, not the number of paragraphs or the shape of a
  # particular model response, determines the item cardinality.
  defp primary_item_cardinality(type, modification_scope)
       when type in [:prose_fragment, "prose_fragment"] and
              modification_scope in [:whole_chapter, "whole_chapter"],
       do: %{type: "array", minItems: 1, maxItems: 1}

  defp primary_item_cardinality(type, _scope)
       when type in [:character_evolution_seed, "character_evolution_seed"],
       do: %{type: "array", minItems: 1, maxItems: 1}

  defp primary_item_cardinality(_type, _modification_scope),
    do: %{type: "array", minItems: 1}

  @doc "Validate the primary item count using the actual task supplied to the native tool."
  def validate_task_primary_item_count(type, items, task),
    do: validate_primary_item_count(type, items, revision_modification_scope(task))

  @doc "Validate the same primary item count used by the native output schema."
  def validate_primary_item_count(type, items, modification_scope) do
    schema = primary_item_cardinality(type, modification_scope)

    if ToolArgumentSchema.valid?(items, schema) do
      :ok
    else
      {:error,
       %{code: primary_item_count_code(schema), message: primary_item_count_message(schema)}}
    end
  end

  defp primary_item_count_code(%{maxItems: 1}), do: "invalid_primary_item_count"
  defp primary_item_count_code(_), do: "provider_response_invalid"

  defp primary_item_count_message(%{maxItems: 1}),
    do: "本次产物必须恰好包含一个完整主 item，不能将多份候选拼成一个采纳单位。"

  defp primary_item_count_message(_), do: "主产物必须包含非空 items 列表。"

  @doc "Validate the item fields allowed by the actual task and artifact type."
  def validate_artifact_shape(type, items, companions, task) do
    with :ok <- validate_task_primary_item_count(type, items, task),
         :ok <- validate_segment_mapping(type, items, companions, task),
         :ok <- validate_evolution_shape(type, items, companions) do
      validate_formatting_shape(type, items, companions)
    end
  end

  @doc "A character evolution event must have one item, its own canonical subtype and no companions."
  def validate_evolution_shape(type, items, companions)
      when type in [:character_evolution_seed, "character_evolution_seed"] do
    case {items, companions} do
      {[%{} = item], []} ->
        if CreativeItemAttributes.valid_evolution_subtype?(map_get(item, :memory_subtype)),
          do: :ok,
          else: invalid_evolution_event()

      _ ->
        invalid_evolution_event()
    end
  end

  def validate_evolution_shape(_type, _items, _companions), do: :ok

  defp invalid_evolution_event do
    {:error,
     %{code: "invalid_evolution_event", message: "角色演化须恰好一个事件 item，明确合法 memory_subtype，且无伴生产物。"}}
  end

  defp validate_segment_mapping(type, items, companions, task) do
    mapping_required? = target_segment_mapping_required?(type, task)

    cond do
      Enum.any?(companions, &Map.has_key?(&1, :target_segment_ids)) ->
        unexpected_target_segment_ids()

      mapping_required? and not Enum.all?(items, &Map.has_key?(&1, :target_segment_ids)) ->
        {:error,
         %{
           code: "missing_target_segment_ids",
           message: "each target_segments prose item must declare its source segment IDs"
         }}

      not mapping_required? and Enum.any?(items, &Map.has_key?(&1, :target_segment_ids)) ->
        unexpected_target_segment_ids()

      true ->
        :ok
    end
  end

  @doc "Whether the actual task requires explicit source intervals on its prose items."
  @spec target_segment_mapping_required?(atom() | String.t(), map() | nil) :: boolean()
  def target_segment_mapping_required?(type, task)
      when type in [:prose_fragment, "prose_fragment"],
      do: revision_modification_scope(task) in [:target_segments, "target_segments"]

  def target_segment_mapping_required?(_type, _task), do: false

  defp revision_modification_scope(task) when is_map(task) do
    case {map_get(task, :kind), map_get(task, :operation_effect), map_get(task, :scope)} do
      {kind, effect, scope}
      when kind in [:revision, "revision"] and effect in [:revise_candidate, "revise_candidate"] and
             is_map(scope) ->
        map_get(scope, :modification_scope)

      _ ->
        nil
    end
  end

  defp revision_modification_scope(_task), do: nil

  defp unexpected_target_segment_ids do
    {:error,
     %{
       code: "unexpected_target_segment_ids",
       message: "target_segment_ids is only allowed on target_segments prose items"
     }}
  end

  # ADR-0029：分段方案只有一项，必须携带换行计划，不产生伴生事实。
  defp validate_formatting_shape(type, items, companions)
       when type in [:prose_formatting_plan, "prose_formatting_plan"] do
    case {items, companions} do
      {[%{line_break_changes: [_ | _]}], []} -> :ok
      _ -> invalid_formatting_plan()
    end
  end

  defp validate_formatting_shape(_type, _items, _companions), do: :ok

  @doc """
  Validate the optional seed items emitted alongside one prose fragment.

  Each entry keeps the canonical creative item fields and adds one of the four
  existing prose companion artifact types. An empty list is valid because not
  every passage introduces a durable fact.
  """
  @spec validate_prose_companion_artifacts(term()) :: {:ok, [map()]} | {:error, map()}
  def validate_prose_companion_artifacts(nil), do: {:ok, []}
  def validate_prose_companion_artifacts([]), do: {:ok, []}

  def validate_prose_companion_artifacts(items) when is_list(items) do
    items
    |> Enum.reduce_while([], fn raw, acc ->
      with true <- is_map(raw),
           {:ok, artifact_type} <- normalize_artifact_type(map_get(raw, :artifact_type)),
           true <- artifact_type in @prose_companion_artifact_types,
           {:ok, [item]} <- validate_creative_items([raw]) do
        {:cont, [Map.put(item, :artifact_type, artifact_type) | acc]}
      else
        false ->
          {:halt,
           {:error,
            %{
              code: "invalid_companion_artifact",
              message: "prose companion artifact must use an allowed seed type"
            }}}

        {:error, _reason} = error ->
          {:halt, error}
      end
    end)
    |> case do
      {:error, _reason} = error -> error
      normalized -> {:ok, Enum.reverse(normalized)}
    end
  end

  def validate_prose_companion_artifacts(_items) do
    {:error,
     %{
       code: "invalid_companion_artifacts",
       message: "prose companion_artifacts must be a list"
     }}
  end

  @doc false
  @spec validate_unique_item_ids([map()], [map()]) :: :ok | {:error, map()}
  def validate_unique_item_ids(primary_items, companion_artifacts)
      when is_list(primary_items) and is_list(companion_artifacts) do
    ids = Enum.map(primary_items ++ companion_artifacts, &map_get(&1, :item_id))

    if length(ids) == length(Enum.uniq(ids)) do
      :ok
    else
      {:error,
       %{
         code: "duplicate_item_id",
         message: "creative primary and companion item_id values must be unique"
       }}
    end
  end

  defp validate_unique_chapter_refs(items) do
    refs = items |> Enum.map(&Map.get(&1, :chapter_ref)) |> Enum.reject(&is_nil/1)

    if length(refs) == length(Enum.uniq(refs)),
      do: {:ok, items},
      else: {:error, %{code: "duplicate_chapter_ref", message: "同一已存在章不能被多个条目重复绑定 chapter_ref。"}}
  end

  defp normalize_item(raw) when is_map(raw) do
    with {:ok, item_id} <- fetch_string(raw, :item_id),
         {:ok, title} <- fetch_string(raw, :title),
         {:ok, body} <- fetch_string(raw, :body),
         {:ok, rationale} <-
           validate_rationale(Map.get(raw, :rationale, Map.get(raw, "rationale"))),
         :ok <- CreativeItemAttributes.validate_chapter_ref(map_get(raw, :chapter_ref)),
         {:ok, changes} <- normalize_line_break_changes(map_get(raw, :line_break_changes)),
         {:ok, segment_mapping} <- normalize_target_segment_ids(raw) do
      item = %{item_id: item_id, title: title, body: body, rationale: rationale}

      item = if is_nil(changes), do: item, else: Map.put(item, :line_break_changes, changes)

      {:ok,
       item
       |> Map.merge(CreativeItemAttributes.normalize(raw))
       |> Map.merge(segment_mapping)}
    end
  end

  defp normalize_item(_raw) do
    {:error, %{code: "invalid_item", message: "creative item must be a map"}}
  end

  defp validate_rationale(nil), do: {:ok, nil}

  defp validate_rationale(text) when is_binary(text) do
    case Text.validate_narrative(text) do
      :ok ->
        {:ok, text}

      {:error, :author_visible_narrative_invalid} ->
        {:error,
         %{
           code: "author_visible_narrative_invalid",
           message: "creative item rationale must use author-visible language"
         }}
    end
  end

  defp validate_rationale(_),
    do: {:error, %{code: "invalid_item_field", message: "invalid field: rationale"}}

  defp normalize_line_break_changes(nil), do: {:ok, nil}

  defp normalize_line_break_changes(changes) when is_list(changes) do
    Enum.reduce_while(changes, {:ok, []}, fn change, {:ok, acc} ->
      with true <- is_map(change) and map_size(change) == 2,
           id when is_binary(id) and id != "" <- map_get(change, :boundary_id),
           lines when is_integer(lines) and lines in [0, 1, 2] <- map_get(change, :lines) do
        {:cont, {:ok, acc ++ [%{boundary_id: id, lines: lines}]}}
      else
        _ -> {:halt, invalid_formatting_plan()}
      end
    end)
  end

  defp normalize_line_break_changes(_), do: invalid_formatting_plan()

  defp invalid_formatting_plan do
    {:error, %{code: "invalid_formatting_plan", message: "分段方案须含一个条目及有效换行计划，不允许伴生产物"}}
  end

  defp normalize_target_segment_ids(raw) do
    value =
      case Map.fetch(raw, :target_segment_ids) do
        :error -> Map.fetch(raw, "target_segment_ids")
        found -> found
      end

    case value do
      :error -> {:ok, %{}}
      {:ok, ids} -> normalize_target_segment_id_list(ids)
    end
  end

  defp normalize_target_segment_id_list(ids) when is_list(ids) and ids != [] do
    if Enum.all?(ids, &(is_binary(&1) and String.trim(&1) != "")) and
         length(ids) == length(Enum.uniq(ids)) do
      {:ok, %{target_segment_ids: ids}}
    else
      invalid_target_segment_ids()
    end
  end

  defp normalize_target_segment_id_list(_ids), do: invalid_target_segment_ids()

  defp invalid_target_segment_ids do
    {:error,
     %{
       code: "invalid_target_segment_ids",
       message: "target_segment_ids must be a non-empty list of unique non-empty strings"
     }}
  end

  defp fetch_string(map, key) do
    case map_get(map, key) do
      value when is_binary(value) and byte_size(value) > 0 ->
        {:ok, value}

      _ ->
        {:error, %{code: "invalid_item_field", message: "missing or invalid field: #{key}"}}
    end
  end

  defp map_get(map, key), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
end
