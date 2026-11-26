defmodule NovelApplication.FactInventoryRequest do
  @moduledoc """
  Builds the single fact-inventory request from supplied material, task and allowed
  output types. Material rendering, source coverage, and the actual author/run
  envelope stay together; no provider calls, retries, parsing or writes here.
  """

  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Operation
  alias NovelFoundation.Enums.NarrativeRole

  @material_prose_clip 700

  @doc false
  @spec build_material_text([map()]) :: String.t()
  def build_material_text(materials) do
    Enum.map_join(materials, "\n\n", fn material ->
      %{seq: seq, title: title, prose: prose} = material
      kind = Map.get(material, :kind) || :chapter_prose
      version = Map.get(material, :version)
      raw = to_string(prose)

      truncated =
        Map.get(material, :truncated) == true or String.length(raw) > @material_prose_clip

      # B27 CP3c：逐章标注材料真实来源/版本/截断，不再把所有材料统称「正文摘录」。
      "【第#{seq}章 #{title}#{material_meta(kind, version, truncated)}】\n" <>
        String.slice(raw, 0, @material_prose_clip)
    end)
  end

  defp material_meta(kind, version, truncated) do
    parts =
      [
        material_kind_label(kind),
        version && "版本 #{version}",
        truncated && "摘录已截断"
      ]
      |> Enum.reject(&(&1 in [nil, false]))

    if parts == [], do: "", else: "｜" <> Enum.join(parts, "｜")
  end

  defp material_kind_label(:chapter_summary), do: "章摘要（非正文全文）"
  defp material_kind_label(_kind), do: "正文摘录"

  # 唯一生产请求构造：固定角色/输出纪律与实际材料、当前允许类型各归其位。
  def build(
        materials,
        task,
        missing_fields,
        known_characters,
        unresolved_foreshadows,
        artifact_types,
        opts
      ) do
    run = Keyword.get(opts, :run)
    author = Keyword.get(opts, :author_input) || %{}
    role_values = NarrativeRole.values() |> Enum.join(" / ")

    instructions = """
    本次你承担小说设定盘点助手的角色。请从实际供应的正文摘录或章摘要中反向提炼
    作品"事实上已经存在"的设定，整理成结构化提案供作者采纳登记。

    #{AuthoringSemantics.static_block(task)}

    ## 盘点映射要求
    - 主角：找出材料中的核心视角人物/主角（可多个），narrative_role 取 #{role_values} 之一。
    - 世界规则：材料中反复出现、支撑剧情的世界观规则或设定。
    - 伏笔：材料中埋下但尚未回收的线索。
    - 每项标注依据（出现的章）。

    ## 输出契约
    只返回 JSON 数组，不要附加任何额外文字。每项必须包含：
    - "artifact_type"：只能使用材料中本轮允许的类型。
    - "item_id"：你生成的短标识符（不含空格）
    - "title"：角色名、规则短名或伏笔短名
    - "body"：从材料提炼出的具体设定
    - "rationale"：依据章节；没有则 null
    - character_seed 另带 "narrative_role"：#{role_values} 之一
    - character_seed 可带 "role"：一句话身份描述（用作品语境写）；材料没有依据就省略
    - character_seed 可带 "aliases"：字符串数组，材料中实际出现过的别称/化名/旧名；
      没有就省略，不要编造
    - foreshadowing_seed 可带 "planned_reveal"：该伏笔的预期回收时机，仅当材料或
      设定明确暗示时给出，形如 {"kind":"chapter","seq":12} / {"kind":"volume","seq":2} /
      {"kind":"whole_book"}；没把握就省略——不要发明预期

    示例形状：
    [
      {"artifact_type":"character_seed","item_id":"char_x","title":"人物名",
       "body":"人物设定","rationale":"依据第N章","narrative_role":"PROTAGONIST",
       "role":"身份一句话","aliases":["别称"]},
      {"artifact_type":"world_rule_seed","item_id":"rule_x","title":"规则短名",
       "body":"规则内容","rationale":"依据第N章"},
      {"artifact_type":"foreshadowing_seed","item_id":"foreshadow_x","title":"伏笔短名",
       "body":"伏笔内容","rationale":"依据第N章"}
    ]
    """

    material = """
    #{AuthoringSemantics.dynamic_block(task)}

    本轮材料 #{length(materials)} 条，逐章来源/版本/截断见「材料清单」。
    本轮允许的 artifact_type：#{Enum.join(artifact_types, " / ")}
    #{material_coverage_note(materials)}#{known_characters_section(known_characters)}#{unresolved_foreshadows_section(unresolved_foreshadows)}
    #{skeleton_prompt_section(missing_fields)}

    材料清单：
    #{build_material_text(materials)}
    """

    request =
      Operation.text_operation(%{
        profile_ref: "fact_inventory",
        run: if(is_map(run), do: RequestIR.run_envelope(run)),
        text: String.trim(material),
        author_text: Map.get(author, :text),
        source_input_ref: Map.get(author, :turn_id),
        system: [
          run_role: "fact_inventory",
          instructions: String.trim(instructions),
          constitution_version: NovelApplication.AuthoringTaskPolicy.version(),
          output_protocol_version: AuthoringSemantics.version()
        ]
      })

    if is_map(run) and map_size(author) == 0 do
      RequestIR.append_scope_update(
        request,
        %{
          work_id: run.work_id,
          operation: %{role: "fact_inventory", material_count: length(materials)}
        },
        %{
          scope_revision: RequestIR.next_scope_revision(request),
          change_reason: "inventory_material_scope"
        }
      )
    else
      request
    end
  end

  # 材料覆盖说明（B27 CP3c / I1）：只陈述真实材料范围与缺口，不虚构总章数。
  defp material_coverage_note([]), do: ""

  defp material_coverage_note(materials) do
    seqs =
      materials
      |> Enum.map(&Map.get(&1, :seq))
      |> Enum.filter(&is_integer/1)
      |> Enum.sort()
      |> Enum.uniq()

    gaps =
      seqs
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.flat_map(fn [left, right] ->
        if right - left > 1, do: Enum.to_list((left + 1)..(right - 1)), else: []
      end)

    coverage =
      case seqs do
        [] ->
          "材料清单为空。"

        list ->
          gap_text = if gaps == [], do: "", else: "；缺材料/未列出的章 seq：#{Enum.join(gaps, ", ")}"
          "本轮材料覆盖 seq：#{Enum.join(list, ", ")}#{gap_text}。未列出的章不在本轮材料内，不得假设其内容。"
      end

    "## 材料覆盖说明\n" <> coverage <> "\n"
  end

  # 已在档角色段：盘点=补全缺口，已登记的角色不该被当成新发现重提（M4 实锤：
  # 同一主角被反复提案采纳，档案堆出 4 行重复）。同名不同人是创作判断，仍由
  # 采纳边界交作者裁决，此处只消除「系统自己制造的重复」。
  # 未回收伏笔核对段（VS00F 刀④ CP3）：回收是语义判断——模型只提议、作者采纳
  # 才落账。resolution_target 必须原样引用账面 ref，防臆造目标。
  defp unresolved_foreshadows_section([]), do: ""

  defp unresolved_foreshadows_section(items) do
    """

    ## 未回收伏笔核对（仅当正文材料里已实际回收时才提案，不要臆断）
    #{Enum.map_join(items, "\n", fn item -> "- [#{item.ref}] #{item.label}" end)}

    如判断上列某条伏笔已在正文中回收，产出 foreshadowing_resolution 提案：
    {"artifact_type":"foreshadowing_resolution","item_id":"resolution_x","title":"伏笔短名",
     "body":"正文如何回收它的描述","rationale":"依据第N章","resolution_target":"foreshadow_…",
     "resolved_at_seq":N}
    resolution_target 必须原样使用上列中括号内的引用；没有已回收的就不产出此类提案。
    """
  end

  defp known_characters_section([]), do: ""

  defp known_characters_section(names) do
    """

    ## 作品档案中已登记的角色（不要重复提案）
    #{Enum.map_join(names, "、", & &1)}

    上列角色已在档案中（含已登记的别名），**不要再作为新角色提案**。如果正文里有
    关于他们的重要新信息，也不要重复提交同名或同别名角色——本次只提案档案中尚未
    登记的角色。
    """
  end

  # 全书规划建议指令段（VS-00G CP4d）：只在存在缺位字段时出现，且只列缺位字段——
  # 作者已立的规划值不重复建议、不覆盖。
  defp skeleton_prompt_section([]), do: ""

  defp skeleton_prompt_section(missing_fields) do
    field_lines =
      Enum.map_join(missing_fields, "\n", fn
        "target_length" ->
          "  - target_length：目标总字数（正整数，skeleton_value 填数字）"

        "planned_volumes" ->
          "  - planned_volumes：预计卷数（正整数，skeleton_value 填数字）"

        "serial_form" ->
          "  - serial_form：连载形态（如 连载 / 买断 / 短篇集，skeleton_value 填文本）"
      end)

    """
    - 全书规划：这本书还没有登记以下规划字段。请按已写正文的体量、节奏和结构推断合理值，
      每个字段产出一条 work_skeleton_suggestion（不要建议下面列表以外的字段）：
    #{field_lines}
      每条另带 "skeleton_field"（字段名）与 "skeleton_value"（建议值）；title 用字段的
      中文名（目标体量/预计卷数/连载形态），body 写建议值与推断说明。
    """
  end
end
