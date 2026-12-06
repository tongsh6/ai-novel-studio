defmodule NovelApplication.JudgmentToolContract do
  @moduledoc "B26：固定判断工具 schema 与同源字段校验，合法对象在派发前另行验证。"

  alias NovelApplication.AuthoringTaskPolicy
  alias NovelApplication.JudgmentDecisionToolContract
  alias NovelCommon.AuthorVisible.Text
  alias NovelCommon.Contracts.ToolArgumentSchema
  alias NovelCommon.Contracts.ToolOutputContract

  @version "b26-tools-v29"
  def version, do: @version

  # 判断调用唯一合法工具组合的文案真源：产品 prompt 与 invalid_tool_combination
  # 纠错回执共用，避免两处各写一份而导致漂移（B27 CP4 task-16）。
  @narrative_guidance "普通回复不调用工具，作者正文使用原生 content；judgment_decision.execute 和 register_author_content 的操作参数独立校验，原生 content 仅为可选过程说明，未提供时使用 null 或空字符串，不影响合法执行。其他会话控制工具的作者正文仍使用同次原生 content，工具参数只承载操作。ask_author 只使用 question；agent_plan_draft/revision 的领域计划说明和 chapter_mission/ planning_mission 的使命说明只使用 author_reasoning；直接 explore 不提供作者正文；world_building、character_design、character_evolution、plot_outline、prose_writing 和 revise_pending_artifact 使用候选 items，不另写正文。这些操作的 content 必须为 null 或空字符串。"
  @legal_combination_guidance "工具组合规则：独立只读请求可以在同一次响应中提交一个或多个 judgment_decision.explore，每项必须符合本轮可用读取工具、当前额度和已取得的续页资格；不可把依赖同组尚未返回结果的后续读取提前提交。其它操作每次只能调用一个工具；读取组不得混入执行、计划、提问或其它控制工具。首次需要计划时只调用 agent_plan_draft，调整已接收的当前计划只调用 agent_plan_revision。计划不是执行授权，实际读写须另行选择原生工具。#{@narrative_guidance}"

  @question_response_guidance "ask_author 的 question 是唯一完整作者正文；说明和理由写入 question，content 必须为 null 或空字符串。不要再输出第二份正文，也不要把同一句话同时放入 content 和 question。选择按钮标签必须非空且可区分，不能只靠首尾或重复空白；仅用已知事实区分，材料仍不可辨认时提出开放问题并用空 options，不追加内部引用或序号制造区分。"

  @work_profile_revision_fields ~w(
    premise theme main_goal core_selling_point target_reader tone_preference
    target_length planned_volumes serial_form
  )
  @work_profile_numeric_fields ~w(target_length planned_volumes)

  @text %{type: "string", minLength: 1}
  @strings %{type: "array", items: %{type: "string"}}

  def tools(:judgment) do
    [
      JudgmentDecisionToolContract.tool(),
      ToolOutputContract.world_creation_tool(),
      ToolOutputContract.character_creation_tool(),
      ToolOutputContract.character_evolution_tool(),
      ToolOutputContract.outline_creation_tool(),
      ToolOutputContract.prose_creation_tool(),
      NovelApplication.ChapterMissionService.mission_tool(),
      NovelApplication.ChapterMissionService.mission_tool(:planning),
      ToolOutputContract.pending_prose_revision_tool(),
      question(),
      NovelApplication.AgentPlanToolContract.tool(),
      NovelApplication.AgentPlanToolContract.tool("agent_plan_revision"),
      registration(),
      directions(),
      work_profile_revision(),
      gap()
    ]
  end

  @doc "判断调用合法工具组合的唯一文案真源（prompt 与纠错回执共用）。"
  def legal_combination_guidance, do: @legal_combination_guidance

  @doc "按工具职责固定正文位置，不读取正文值来择优或回退。"
  def narrative_location("judgment_decision", args) do
    case field(args, :action) do
      "execute" -> :optional_content
      "explore" -> :none
      _ -> :invalid
    end
  end

  def narrative_location("world_building", _args), do: :none
  def narrative_location("character_design", _args), do: :none
  def narrative_location("character_evolution", _args), do: :none
  def narrative_location("plot_outline", _args), do: :none
  def narrative_location("prose_writing", _args), do: :none
  def narrative_location("revise_pending_artifact", _args), do: :none

  def narrative_location("register_author_content", _args), do: :optional_content

  def narrative_location("ask_author", _args), do: {:tool_field, :question}

  def narrative_location(name, _args)
      when name in ~w(agent_plan_draft agent_plan_revision chapter_mission planning_mission),
      do: {:tool_field, :author_reasoning}

  def narrative_location(name, _args)
      when name in ~w(propose_creative_directions propose_work_profile_revision report_capability_gap),
      do: :content

  def narrative_location(_name, _args), do: :invalid

  def narrative_guidance, do: @narrative_guidance

  @doc "提问正文契约的唯一文案真源，供工具描述、prompt 和纠错回执共用。"
  def question_response_guidance, do: @question_response_guidance

  @doc "校验已经过 schema 的提问选项；可见资格只比较投影，原字段不改写。"
  def validate_question_options(options) do
    values = Enum.map(options, &field(&1, :value))

    labels =
      options
      |> Enum.reject(&(field(&1, :kind) == "free_text"))
      |> Enum.map(&Text.html_normal(field(&1, :label)))

    cond do
      Enum.any?(options, &(Text.validate_narrative(field(&1, :label)) != :ok)) ->
        {:error, :author_visible_narrative_invalid}

      not (values == Enum.uniq(values) and Enum.all?(values, &(&1 == String.trim(&1)))) ->
        {:error, :question_option_values_invalid}

      labels != Enum.uniq(labels) ->
        {:error, :question_option_labels_invalid}

      true ->
        :ok
    end
  end

  @doc "工具 schema 参数纠错与对应字段约束同属固定工具契约。"
  def invalid_arguments_guidance(detail) do
    disallowed = format_fields(Map.get(detail, :disallowed, []))
    missing = format_fields(Map.get(detail, :missing, []))
    allowed = format_fields(Map.get(detail, :allowed, []))

    fields = Enum.map_join(Map.get(detail, :field_errors, []), "", &"字段错误：#{&1}。")

    "本次响应的工具参数未通过 schema 校验：只填该工具当前分支声明的字段。参数类型和非空要求也须符合契约。" <>
      "上次未允许字段：#{disallowed}；缺少必填字段：#{missing}；#{Map.get(detail, :tool)} 允许字段：#{allowed}。" <>
      fields <>
      JudgmentDecisionToolContract.specific_guidance(detail) <>
      "保留原任务、目标、来源与范围，只纠正工具参数结构。"
  end

  defp format_fields([]), do: "无"
  defp format_fields(fields), do: Enum.join(fields, "、")

  defp question do
    option =
      object(
        %{
          label: @text,
          value: @text,
          kind: %{type: "string", enum: ~w(choice free_text)},
          recommended: %{type: "boolean"}
        },
        ~w(label value)
      )

    tool(
      "ask_author",
      "只用于需要作者裁决方向/对象/范围且材料无法消歧；#{@question_response_guidance}能力缺口必须用 report_capability_gap，不能用本工具代替或封装。",
      %{
        question: @text,
        options: %{type: "array", items: option},
        reason_codes: @strings
      },
      ~w(question options)
    )
  end

  defp registration do
    tool(
      "register_author_content",
      "按明确来源逐字登记作者原文为待采纳候选，不重写；原生 content 可选，提供时只说明登记材料及其用途，不声称已被采纳。",
      %{
        author_content_source_ref:
          Map.put(
            @text,
            :description,
            "原样使用紧邻独立作者原话之前的【应用数据·作者原文来源】标识中的 JSON ref，或实际完整读取 session_message_read 的 facts.source_refs 中的作者来源 ref。本轮来源另由 Scope.goal.source_input_ref 绑定；摘要、目录命中及未完整读取的原文不能登记。"
          ),
        dialogue_goal: @text
      },
      ~w(author_content_source_ref dialogue_goal)
    )
  end

  defp directions do
    item = object(%{title: @text, pitch: @text, tone_tags: @strings}, ~w(title pitch))

    tool(
      "propose_creative_directions",
      "给出可选择的小说内容方向，不是保存/查看等流程菜单；在原生 content 中说明方向的依据与区别，保留作者选择。",
      %{candidate_directions: %{type: "array", minItems: 1, items: item}},
      ~w(candidate_directions)
    )
  end

  defp work_profile_revision do
    tool(
      "propose_work_profile_revision",
      "作者明确要求修订作品立项字段时，给出一个显式字段级修订提案（title/body/field/value），等待作者逐项采纳；不直接写 works，不用 world_setting 泛化覆盖。原生 content 说明当前字段为何需要调整，不声称提案已生效。",
      %{
        title: @text,
        body: @text,
        field: %{type: "string", enum: @work_profile_revision_fields},
        value: %{anyOf: [%{type: "string", minLength: 1}, %{type: "integer", minimum: 1}]}
      },
      ~w(title body field value)
    )
  end

  @doc "立项字段提案的同源值约束；不读取作品、不授权采纳。"
  @spec validate_work_profile_revision(map()) :: :ok | {:error, term()}
  def validate_work_profile_revision(args) do
    field = field(args, :field)
    value = field(args, :value)

    with :ok <- validate_work_profile_field(field),
         :ok <- validate_work_profile_text(args, :title, :work_profile_revision_title_missing),
         :ok <- validate_work_profile_text(args, :body, :work_profile_revision_body_missing) do
      validate_work_profile_value(field, value)
    end
  end

  defp validate_work_profile_field(field) when field in @work_profile_revision_fields, do: :ok
  defp validate_work_profile_field(field), do: {:error, {:invalid_work_profile_field, field}}

  defp validate_work_profile_text(args, key, error) do
    value = field(args, key)
    if is_binary(value) and String.trim(value) != "", do: :ok, else: {:error, error}
  end

  defp validate_work_profile_value(field, value) when field in @work_profile_numeric_fields do
    if is_integer(value) and value > 0,
      do: :ok,
      else: {:error, {:invalid_work_profile_value, field}}
  end

  defp validate_work_profile_value(field, value) do
    if is_binary(value) and String.trim(value) != "",
      do: :ok,
      else: {:error, {:invalid_work_profile_value, field}}
  end

  defp gap do
    guidance = AuthoringTaskPolicy.capability_gap_guidance()

    tool(
      "report_capability_gap",
      "所需效果不在本轮可用操作目录时必须用它说明缺失效果；不派发近似工具，也不以 ask_author 代替。原生 content 向作者说明目标缺少的效果，不把建议说成已执行。\n" <>
        guidance,
      %{
        dialogue_goal: @text,
        missing_effect: @text,
        alternative_operation_refs: @strings
      },
      ~w(dialogue_goal missing_effect)
    )
  end

  defp tool(name, description, properties, required),
    do: %{name: name, description: description, input_schema: object(properties, required)}

  defp object(properties, required),
    do: %{type: "object", properties: properties, required: required, additionalProperties: false}

  @doc "先校验整个响应；未知字段、错误类型或错 profile 工具均拒绝。"
  def validate(calls, profile) when is_list(calls) do
    schemas = Map.new(tools(profile), &{&1.name, &1.input_schema})

    Enum.reduce_while(calls, :ok, fn call, :ok ->
      validation_step(validate_call(call, schemas))
    end)
  end

  def validate(_, _), do: {:error, :invalid_tool_calls}
  defp validation_step(:ok), do: {:cont, :ok}
  defp validation_step(error), do: {:halt, error}

  defp validate_call(call, schemas) do
    name = field(call, :name)
    args = field(call, :arguments)

    case Map.fetch(schemas, name) do
      {:ok, schema} ->
        schema = argument_schema(name, args, schema)

        if is_map(schema) and ToolArgumentSchema.valid?(args, schema),
          do: :ok,
          else: {:error, :invalid_tool_arguments}

      :error ->
        {:error, :tool_not_in_profile}
    end
  end

  defp argument_schema("judgment_decision", args, _wire_schema),
    do: JudgmentDecisionToolContract.schema_for_action(field(args, :action))

  defp argument_schema(_name, _args, schema), do: schema

  @doc "字段级纠错消费与实际接收相同的 action 分支；未知 action 不选择默认分支。"
  def invalid_tool_arguments_detail(calls, profile) do
    schemas = Map.new(tools(profile), &{&1.name, &1.input_schema})

    call =
      Enum.find(calls, &(field(&1, :name) == "judgment_decision")) ||
        List.first(calls)

    name = field(call, :name)
    args = field(call, :arguments)
    wire_schema = Map.get(schemas, name)
    schema = argument_schema(name, args, wire_schema)

    # 无合法 action 时仅呈现公开字段与可选动作；该 wire schema 不用于接收。
    detail =
      with %{properties: properties, required: required} <- schema || wire_schema,
           true <- is_map(args) do
        allowed = properties |> Map.keys() |> Enum.map(&to_string/1) |> Enum.sort()
        present = args |> Map.keys() |> Enum.map(&to_string/1)

        %{
          tool: name,
          allowed: allowed,
          required: required,
          disallowed: Enum.reject(present, &(&1 in allowed)),
          missing: Enum.reject(required, &(&1 in present)),
          action: field(args, :action),
          capability: field(args, :capability)
        }
      else
        _ -> %{tool: name, allowed: [], required: [], disallowed: [], missing: []}
      end

    detail =
      case wire_schema do
        %{properties: %{action: %{enum: actions}}} -> Map.put(detail, :allowed_actions, actions)
        _ -> detail
      end

    detail =
      if name in ~w(agent_plan_draft agent_plan_revision) do
        errors = NovelApplication.AgentPlanToolContract.validation_errors(args)
        Map.put(detail, :field_errors, Enum.take(errors, 12))
      else
        detail
      end

    {:error, {:invalid_tool_arguments, detail}}
  end

  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, to_string(key)))
  defp field(_map, _key), do: nil
end
