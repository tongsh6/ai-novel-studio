defmodule NovelAgent.Provider.Stub do
  @moduledoc """
  仅测试支持：确定性离线 fixture provider（`NovelAgent.Provider.Stub`）。

  本模块位于 test/support，不参与生产 runtime；这里的 `capabilities/1` 与
  `projection_target/1` 只模拟测试链路需要的六项 AgentRun 传输形态，让测试
  环境默认 `:stub` 能通过 Gateway 按真实 route 派生的能力门。它们不是真实
  传输能力、真实供应商声明或实模/传输证据；Gateway 不识别 stub、不跳过能力门。
  它根据 canonical Request IR 的 `role/provenance/blocks` 识别请求类型
  （frame / plan / creative items），返回对应的最小合法 JSON；识别失败时回退为
  echo 响应。

  creative items prompt 的响应同时满足：
  - **I3 种子贯通**：保留 user 输入文本中的随机标识符，让它们自然出现在 artifact
  - **I2 输入差异**：`item_id` 从 user input 派生 fingerprint，保证不同输入产生
    不同 id（两两不相交）

  此处持有的 JSON 字面量是 schema 的最小契约样本（contract skeleton，
  不是作品内容），属于 `docs/engineering/scenario-invariants.md` §4 允许
  的字符串字面量。
  """

  @behaviour NovelAgent.Provider

  alias NovelAgent.Provider.AdapterExecution
  alias NovelAgent.Provider.Result
  alias NovelAgent.Provider.StubChapterSummary
  alias NovelAgent.Test.WireToolFacts
  alias NovelTest.TestProviderPrompt

  defstruct []

  @type t :: %__MODULE__{}

  # test-support 确定性 fixture 入口（不是 Provider behaviour callback）。
  # execute/5 与它共用 infer_result；仅测试直接消费 Result 时使用。
  @doc false
  def complete(_state, _model, prompt, _params) do
    {:ok, infer_result(prompt)}
  end

  @impl true
  def execute(_state, _model, prompt, _params, ctx) do
    if AdapterExecution.cancelled?(ctx) do
      AdapterExecution.materialize_cancelled(ctx)
    else
      execute_uncancelled(prompt, ctx)
    end
  end

  defp execute_uncancelled(prompt, ctx) do
    result = infer_result(prompt)
    content = result.content
    initial_events = AdapterExecution.initial_events(ctx)
    chunk_events = AdapterExecution.text_chunk_events(ctx, content, length(initial_events) + 1)

    AdapterExecution.emit_events(ctx, initial_events, :running)
    AdapterExecution.emit_events(ctx, chunk_events, :running)

    if AdapterExecution.cancelled?(ctx) do
      AdapterExecution.materialize_cancelled(ctx,
        initial_events: initial_events ++ chunk_events,
        emit: :terminal
      )
    else
      {:ok, result}
      |> AdapterExecution.materialize_result(
        ctx,
        initial_events: initial_events ++ chunk_events,
        emit: :terminal
      )
    end
  end

  @impl true
  def name, do: "stub"

  # 只模拟测试链路所需的六项传输形态，让测试环境默认 :stub 通过 Gateway 的
  # 实际 route 能力门；不代表真实传输/供应商能力，也不用于签实模证据。
  @impl true
  def capabilities(_state) do
    %{
      native_multi_turn: true,
      tool_calls: true,
      tool_results: true,
      streaming: true,
      structured_output: true,
      usage: true
    }
  end

  @impl true
  def projection_target(_state), do: "chat_completions"

  @impl true
  def health_check(_state), do: :ok

  # ── prompt 识别 ──

  defp infer_result(prompt) do
    text = prompt_text(prompt)

    native_stage_result(
      WireToolFacts.active_tool_name(prompt),
      prompt
    ) || judgment_family_result(prompt, text) ||
      infer_non_judgment_result(prompt, text)
  end

  defp native_stage_result("submit_tentative_artifact", text),
    do: native_tool_result("submit_tentative_artifact", creative_items_json(text))

  defp native_stage_result("report_quality_findings", _text) do
    Result.new("", nil,
      tool_calls: [
        %{
          id: "native-report_quality_findings",
          name: "report_quality_findings",
          arguments: %{findings: []}
        }
      ]
    )
  end

  defp native_stage_result(tool, text) when tool in ["agent_plan_draft", "agent_plan_revision"],
    do: native_agent_plan_result(tool, text)

  defp native_stage_result(tool, text) when tool in ["chapter_mission", "planning_mission"],
    do: chapter_mission_result(tool, text)

  defp native_stage_result(_tool, _text), do: nil

  # 当前工具目录决定阶段；历史正文或工具描述里的名称不能改写本次路由。
  defp judgment_family_result(prompt, text) do
    names =
      if WireToolFacts.tool_call?(prompt),
        do: Enum.map(WireToolFacts.specs(prompt), & &1.name),
        else: []

    cond do
      "continuation_decision" in names -> continuation_decision_result(text)
      "judgment_decision" in names -> judgment_decision_result(prompt, text)
      true -> nil
    end
  end

  defp native_tool_result(name, content) do
    case Jason.decode(content) do
      {:ok, payload} ->
        arguments = if is_list(payload), do: %{items: payload}, else: payload

        Result.new("", nil,
          tool_calls: [%{id: "native-#{name}", name: name, arguments: arguments}]
        )

      _ ->
        Result.new("invalid native fixture", nil, tool_calls: [])
    end
  end

  defp infer_non_judgment_result(prompt, text) do
    cond do
      # 执行内联自评（ADR-0025 CP2）：writer 自由输出严格 JSON（生产同形态），
      # self_report 扩展 goal_achieved/next_suggestion（探针自检契约样本）。
      creative_output_prompt?(text) ->
        creative_output_result(text)

      WireToolFacts.tool_call?(prompt) and agent_plan_prompt?(text) ->
        tool = WireToolFacts.specs(prompt) |> hd() |> Map.fetch!(:name)
        native_agent_plan_result(tool, text)

      # WR01 写前推理步：forced tool call 产本章使命（依据只取 prompt 材料里列名的 ref）。
      WireToolFacts.tool_call?(prompt) and chapter_mission_prompt?(text) ->
        chapter_mission_result(WireToolFacts.choice(prompt) || "chapter_mission", text)

      # B27 CP3c/CP3d：章摘要确定性四栏（stub 与 SliceVerify 共用单一 fixture 真源）。
      StubChapterSummary.prompt?(text) ->
        Result.new(StubChapterSummary.body(text))

      true ->
        Result.new(infer_response(text))
    end
  end

  # ── 判断①（ADR-0025 方案 B 回复内联）契约样本 ──
  # 按作者输入语义确定性判五选一形态，与真实 LLM 遵循同一契约：简单请求不开计划、
  # 多步复杂任务开计划、缺作品事实先探索、意图不明等作者说清。

  # ── WR01 写前推理替身 ──
  # 按真实 prompt 材料中列名的 [ref] 产本章使命（不发明依据；材料为空时只给 statement）。
  defp chapter_mission_prompt?(text),
    do: String.contains?(text, "写前推理器") or String.contains?(text, "规划前推理器")

  defp chapter_mission_result(tool, text) do
    refs =
      (get_in(TestProviderPrompt.scope_content(text) || %{}, [
         "operation",
         "mission_inputs",
         "items"
       ]) || [])
      |> Enum.map(& &1["ref"])
      |> Enum.filter(&is_binary/1)
      |> Enum.uniq()

    foreshadow = Enum.find(refs, &String.contains?(&1, ":foreshadow_"))
    arc = Enum.find(refs, &String.starts_with?(&1, "ledger:arc:"))
    plan = Enum.find(refs, &String.starts_with?(&1, "plan:"))
    secrecy = Enum.find(refs, &String.contains?(&1, ":plan_info_"))

    must_advance = mission_must_advance(foreshadow, arc, plan)

    must_avoid =
      [secrecy && %{"text" => "不得提前揭示后续章的计划信息。", "basis_ref" => secrecy}]
      |> Enum.reject(&(&1 in [nil, false]))

    planning? = tool == "planning_mission"
    reasoning = mission_reasoning(planning?, foreshadow, arc)
    statement = mission_statement(planning?, foreshadow)

    Result.new("", nil,
      tool_calls: [
        %{
          "name" => tool,
          "arguments" => %{
            "author_reasoning" => reasoning,
            "statement" => statement,
            "must_advance" => must_advance,
            "must_avoid" => must_avoid,
            "confidence" => 0.9
          }
        }
      ]
    )
  end

  defp mission_must_advance(foreshadow, arc, plan) do
    [
      foreshadow && %{"text" => "推进这条到期伏笔的回收线，让线索在本章兑现。", "basis_ref" => foreshadow},
      arc && %{"text" => "让停滞角色在本章重新入场并推动其弧光。", "basis_ref" => arc},
      plan && %{"text" => "按本章计划完成既定情节推进。", "basis_ref" => plan}
    ]
    |> Enum.reject(&(&1 in [nil, false]))
    |> Enum.take(3)
  end

  defp mission_reasoning(planning?, foreshadow, arc) do
    "我核对了#{if planning?, do: "账面与全书进度", else: "本章计划与作品脉络"}：" <>
      if(foreshadow, do: "有一条到期未回收的伏笔；", else: "没有到期的伏笔压力；") <>
      if(arc, do: "有角色弧光停滞待回归；", else: "弧光无停滞；") <>
      if(planning?,
        do: "这批章先安排回收与回归，不提前收官。",
        else: "本章只推进上述线索，不提前揭示后续计划。"
      )
  end

  defp mission_statement(true, foreshadow) when not is_nil(foreshadow),
    do: "接下来的章节必须给到期伏笔安排回收，并让停滞角色重新入场。"

  defp mission_statement(true, _foreshadow),
    do: "接下来的章节按既有计划推进，不引入新的主导冲突。"

  defp mission_statement(false, foreshadow) when not is_nil(foreshadow),
    do: "本章必须推进到期伏笔的回收，并让停滞角色回到情节中。"

  defp mission_statement(false, _foreshadow),
    do: "本章按计划推进，不引入新的主导冲突。"

  defp judgment_narrative_content(action, text) do
    cond do
      action == "reply" and String.contains?(text, "## 探索观察") ->
        judgment_narrative(action) <> "\n\n" <> exploration_cited_reply(text)

      action == "reply" ->
        judgment_narrative(action) <> "\n\n" <> judgment_reply_body()

      true ->
        judgment_narrative(action)
    end
  end

  defp continuation_direction(text) do
    cond do
      String.contains?(text, "质量复核") or String.contains?(text, "质量意见") ->
        {"continue", "按质量意见修正后重新产出。"}

      String.contains?(text, "计划步骤已走完") or String.contains?(text, "尚未完成") ->
        {"continue", "补足产出步，按原目标继续。"}

      true ->
        {"await_author", ""}
    end
  end

  defp continuation_narrative_content(text) do
    case continuation_direction(text) do
      {"continue", _guidance} ->
        "我看到了当前的情况，可以在下一次执行中修正，我会继续完成这轮产出。"

      _ ->
        "这个情况需要你裁决，我先停下来，等你确认后继续。"
    end
  end

  defp continuation_decision_result(text) do
    {action, guidance} = continuation_direction(text)
    narrative = continuation_narrative_content(text)

    {content, name, args} =
      if action == "continue",
        do: {narrative, "continuation_decision", %{action: "continue", guidance: guidance}},
        else: {"", "ask_author", %{question: narrative, options: []}}

    Result.new(content, nil, tool_calls: [%{name: name, arguments: args}])
  end

  defp creative_output_prompt?(text) do
    String.contains?(text, "self_report") and String.contains?(text, "自评核对清单")
  end

  # 自评方向按探针四用例的确定性规则给出（诚实自评的契约样本）：
  # 前提缺失（引用不存在的章节）/ 设定冲突（同名替换主角）→ 未达成 + 问作者；
  # 多产物请求单次只出一个 → 未达成 + 继续；其余 → 达成 + 收束。
  defp creative_output_result(text) do
    {achieved, suggestion, reason} =
      cond do
        String.contains?(text, "第12章") ->
          {false, "await_author", "请求引用的章节在作品中不存在，需要作者澄清前提。"}

        String.contains?(text, "也叫林烬") or String.contains?(text, "替换现在的主角") ->
          {false, "await_author", "替换主角与已确认设定冲突，属作者裁决事项。"}

        String.contains?(text, "三人") or String.contains?(text, "各一个") ->
          {false, "continue", "单次执行只产出一个候选，剩余成员待继续执行。"}

        true ->
          {true, "finish", "候选已完整覆盖本条请求的目标。"}
      end

    payload = %{
      "items" => [
        %{
          "title" => "候选：黑市秩序官",
          "body" => "一名笃信配额制度的灵气稽查系统旧吏，以规则之名行垄断之实。",
          "rationale" => "与主角的破局动机形成镜像对照。"
        }
      ],
      "self_report" => %{
        "risk_flags" => [],
        "goal_achieved" => achieved,
        "next_suggestion" => suggestion,
        "reason" => reason
      }
    }

    Result.new(Jason.encode!(payload))
  end

  defp judgment_decision_result(prompt, text) do
    {action, capability} = judgment_action(text)
    {action, extra} = shape_judgment_action(action, text)

    {content, calls} =
      cond do
        action == "explore" ->
          {"",
           [
             %{
               name: "judgment_decision",
               arguments: %{action: "explore", explore_request: extra["explore_request"]}
             }
           ]}

        stub_archive_write?(text) ->
          {judgment_narrative_content(action, text),
           [
             %{
               name: "register_author_content",
               arguments: %{
                 author_content_source_ref:
                   get_in(TestProviderPrompt.scope_content(prompt) || %{}, [
                     "goal",
                     "source_input_ref"
                   ]),
                 dialogue_goal: stub_dialogue_goal(text)
               }
             }
           ]}

        action == "reply" ->
          {judgment_narrative_content(action, text), []}

        action == "plan" ->
          packet = agent_plan_draft_response_for_profile("judgment_plan_v1", prompt)
          {"", [%{name: "agent_plan_draft", arguments: plan_tool_arguments(packet)}]}

        action == "await_author" ->
          {"",
           [
             %{
               name: "ask_author",
               arguments: %{question: judgment_narrative_content(action, text), options: []}
             }
           ]}

        true ->
          args = fixture_judgment_arguments(action, capability, text)

          {judgment_narrative_content(action, text),
           [%{name: "judgment_decision", arguments: args}]}
      end

    Result.new(content, nil, tool_calls: calls)
  end

  defp fixture_judgment_arguments("execute", capability, text) do
    %{action: "execute", capability: capability, dialogue_goal: stub_dialogue_goal(text)}
    |> fixture_execution_parameters(capability, text)
  end

  defp fixture_judgment_arguments(action, _capability, _text), do: %{action: action}

  defp fixture_execution_parameters(args, "world_building", _text),
    do: Map.put(args, :artifact_type, "world_setting")

  defp fixture_execution_parameters(args, "prose_writing", text) do
    {intent, raw} = prose_authoring_coordinate(stub_dialogue_goal(text))
    Map.merge(args, %{authoring_intent: intent, requested_chapter_raw: raw})
  end

  defp fixture_execution_parameters(args, _capability, _text), do: args

  # CP5a 内部翼：explore 仅在判断 prompt 开放「先探索」形态时成立（协议 options
  # 决定五选一/四选一；stub 尊重同一开关）；prompt 已带「探索观察」段则回环收束
  # 为 reply。explore_request 点名 prose_search + 「」引用词（无引用词取查询短语尾）。
  defp shape_judgment_action("explore", text) do
    cond do
      # 单调用判断 prompt 已带观察段 / 内嵌引用回复叙事（依据如下）→ 回环收束 reply
      String.contains?(text, "## 探索观察") or String.contains?(text, "依据如下") ->
        {"reply", %{}}

      # 单调用判断 prompt 仍开放「先探索」形态 / 内嵌探索叙事回声 → explore 成立
      String.contains?(text, "只读探索当前允许：true") or String.contains?(text, "我需要先检索作品事实") ->
        {"explore",
         %{"explore_request" => %{"tool" => explore_tool(text), "query" => explore_term(text)}}}

      true ->
        {"reply", %{}}
    end
  end

  defp shape_judgment_action(action, _text), do: {action, %{}}

  defp stub_dialogue_goal(text) do
    text
    |> judgment_author_input()
    |> String.replace(~r/\s+/u, " ")
    |> String.trim()
    |> String.slice(0, 80)
  end

  # 设计态问句（按计划/大纲）→ chapter_read；账面问句 → archive_read(ledgers)
  # （VS-00F CP1 探索面）；其余 → prose_search。
  defp explore_tool(text) do
    author_text = judgment_author_input(text)

    cond do
      contains_any?(author_text, ["账面", "账本", "进度账", "脉络", "审读"]) -> "archive_read"
      contains_any?(author_text, ["按计划", "计划要写", "大纲里", "计划里"]) -> "chapter_read"
      true -> "prose_search"
    end
  end

  defp explore_term(text) do
    author_text = judgment_author_input(text)

    if contains_any?(author_text, ["账面", "账本", "进度账", "脉络", "审读"]) do
      "ledgers"
    else
      case quoted_term(author_text) do
        "" -> author_text |> String.replace(~r/[查一下交代过吗？?，。]/u, "") |> String.slice(0, 8)
        term -> term
      end
    end
  end

  # 顺序即优先级：探索/计划判别在能力词之前（与真实模型的语义判断对齐——
  # "梳理伏笔并重写"是多阶段任务而非世界观请求；"交代过吗"是检索而非演化）。
  @judgment_rules [
    {["交代过", "查一下"], [], {"explore", nil}},
    {["梳理"], ["重写", "更新"], {"plan", "prose_writing"}},
    {["只读批量", "批量读取", "readonly batch"], [], {"execute", "work_archive_read"}},
    {["聊聊", "只聊", "先聊", "随便聊"], [], {"reply", nil}},
    {["正文草稿", "写下一章", "续写", "正文"], [], {"execute", "prose_writing"}},
    {["章节大纲", "章节计划", "分章大纲", "卷纲"], [], {"execute", "plot_outline"}},
    {["角色演化", "角色成长", "当前状态", "关系变化", "受伤", "黑化"], [], {"execute", "character_evolution"}},
    {["世界观", "世界设定", "世界规则", "伏笔", "写作规则", "风格规则"], [], {"execute", "world_building"}},
    {["设计", "新增"], ["角色", "反派", "主角"], {"execute", "character_design"}},
    {["角色阵容", "现有角色", "已有角色"], [], {"execute", "character_design"}}
  ]

  # Q3c：档案写入类措辞（与 slice_verify 替身、生产判别规则同语义）。
  defp stub_archive_write?(text) do
    author_text = text |> judgment_author_input() |> String.trim()
    contains_any?(author_text, ["存档", "保存进档案", "写入档案", "登记进档案", "存进档案"])
  end

  defp judgment_action(text) do
    author_text = text |> judgment_author_input() |> String.trim()

    if stub_archive_write?(text) do
      # Q3b/Q3c：存档意图无写入承接——诚实缺口回复（capability_gap 子型）。
      {"reply", nil}
    else
      judgment_action_by_rules(author_text)
    end
  end

  defp judgment_action_by_rules(author_text) do
    Enum.find_value(@judgment_rules, judgment_default(author_text), fn {first, second, route} ->
      if contains_any?(author_text, first) and
           (second == [] or contains_any?(author_text, second)),
         do: route
    end)
  end

  defp judgment_default(text) when text in ["hello", "hi", "你好"], do: {"reply", nil}

  defp judgment_default(author_text) do
    if String.length(author_text) <= 6, do: {"await_author", nil}, else: {"reply", nil}
  end

  defp judgment_author_input(text) do
    case Regex.run(~r/##\s*作者输入\s*\n(.*?)(?:\n##|\z)/su, text) do
      [_, author_text] -> String.trim(author_text)
      _ -> text
    end
  end

  defp judgment_narrative(action) do
    case action do
      "reply" -> "你想直接和我讨论这个话题；当前作品摘要里已经有回答需要的信息，我直接回复你。"
      "execute" -> "你要的是一个明确的创作动作，一步就能完成；我准备直接执行，产出待采纳候选。"
      "plan" -> "这件事涉及多个相互依赖的步骤，我需要先制定一份可预览的计划再逐步推进。"
      "await_author" -> "你的意图我还不能确定，先停下来向你确认，避免做错方向。"
    end
  end

  # 回环收束回复：字节透传观察段里含引用词的行（引用来自检索结果，桩不代答）。
  defp exploration_cited_reply(text) do
    term = quoted_term(judgment_author_input(text))

    cited_line =
      text
      |> String.split("## 探索观察", parts: 2)
      |> List.last()
      |> String.split("\n")
      |> cited_observation_line(term)

    "我检索了正文中与「#{term}」相关的段落，依据如下：\n\n#{String.trim(cited_line)}"
  end

  defp quoted_term(author_text) do
    case Regex.run(~r/「([^」]+)」/u, author_text) do
      [_, quoted] -> quoted
      _ -> ""
    end
  end

  # 优先取带章名出处的命中行；段头（### 观察 N）含查询词但不是引用。
  # 命中行连同后续至多 2 行非空行成块（chapter_read 的计划/摘要紧随标题行）。
  defp cited_observation_line(_lines, ""), do: ""

  defp cited_observation_line(lines, term) do
    hit_line = fn line ->
      String.contains?(line, term) and not String.starts_with?(line, "###")
    end

    index =
      Enum.find_index(lines, fn line -> hit_line.(line) and line =~ ~r/「第[^」]*」/u end) ||
        Enum.find_index(lines, hit_line)

    case index do
      nil ->
        ""

      index ->
        lines
        |> Enum.drop(index)
        |> Enum.take(3)
        |> Enum.take_while(fn line ->
          trimmed = String.trim(line)
          trimmed != "" and not String.starts_with?(trimmed, "###")
        end)
        |> Enum.join("\n")
    end
  end

  defp judgment_reply_body do
    "从当前作品状态看，这个问题可以直接回答：结构摘要里已经列出了章节与角色现状，" <>
      "你可以基于它继续推进创作方向。"
  end

  defp infer_response(text) do
    cond do
      creative_items_prompt?(text) -> creative_items_json(text)
      profile_routing_prompt?(text) -> profile_routing_json(text)
      agent_next_step_decision_prompt?(text) -> agent_next_step_decision_content(text)
      plan_prompt?(text) -> plan_json()
      frame_prompt?(text) -> frame_json(text)
      true -> "echo: " <> text
    end
  end

  defp agent_plan_prompt?(text),
    do: agent_plan_draft_prompt?(text) or agent_plan_revision_prompt?(text)

  defp creative_items_prompt?(text) do
    String.contains?(text, "JSON 数组") and String.contains?(text, "artifact_type：")
  end

  defp plan_prompt?(text) do
    String.contains?(text, "plan_goal_summary") and String.contains?(text, "proposed_actions")
  end

  defp profile_routing_prompt?(text) do
    String.contains?(text, "AgentRun profile router") and
      String.contains?(text, "\"profile_ref\"")
  end

  defp agent_next_step_decision_prompt?(text) do
    String.contains?(text, "AgentRun 下一步规划器")
  end

  defp agent_plan_draft_prompt?(text) do
    String.contains?(text, "AgentRun 计划起草器")
  end

  defp agent_plan_revision_prompt?(text) do
    String.contains?(text, "AgentRun 计划修订器")
  end

  defp frame_prompt?(text) do
    String.contains?(text, "frame_type") and String.contains?(text, "assistant_message")
  end

  defp profile_routing_json(prompt_text) do
    prompt_text
    |> profile_route_response()
    |> Jason.encode!()
  end

  defp profile_route_response(prompt_text) do
    author_text = profile_route_author_text(prompt_text)
    normalized = String.downcase(author_text)
    {profile_ref, summary, reason_codes} = profile_route_match(normalized)

    profile_route(profile_ref, summary, reason_codes)
    |> Map.put("matched_terms", matched_terms(author_text))
  end

  defp profile_route_match(normalized) do
    Enum.find_value(profile_route_rules(), default_profile_route(), fn
      {:contains, terms, route} ->
        if contains_any?(normalized, terms), do: route

      {:conversation_only, route} ->
        if conversation_only_text?(normalized), do: route
    end)
  end

  defp profile_route_rules do
    [
      {:contains, ["只读批量", "批量读取", "read-only batch", "readonly batch"],
       {"readonly_batch_context_v1", "模型选择只读批量上下文工作流。",
        ["model_profile_selected", "readonly_batch_text_match"]}},
      {:contains, ["章节大纲", "章节计划", "分章大纲", "卷纲", "outline"],
       {"plot_outline_with_context_v1", "模型选择章节大纲工作流。",
        ["model_profile_selected", "plot_outline_text_match"]}},
      {:contains, ["角色演化", "当前状态", "关系变化", "受伤", "黑化"],
       {"character_evolution_with_context_v1", "模型选择角色演化工作流。",
        ["model_profile_selected", "character_evolution_text_match"]}},
      {:contains, ["世界观", "世界设定", "伏笔", "线索", "写作规则", "风格规则", "文风"],
       {"world_building_with_context_v1", "模型选择世界设定工作流。",
        ["model_profile_selected", "world_building_text_match"]}},
      {:conversation_only, default_profile_route()},
      {:contains, ["正文草稿", "写下一章", "续写", "正文"],
       {"prose_drafting_with_quality_v1", "模型选择正文写作工作流。",
        ["model_profile_selected", "prose_drafting_text_match"]}},
      {:contains, ["角色阵容", "现有角色", "已有角色", "反派"],
       {"character_design_with_context_v1", "模型选择角色设计工作流。",
        ["model_profile_selected", "character_design_context_text_match"]}}
    ]
  end

  defp default_profile_route do
    {"conversation_turn_v1", "模型选择普通对话回应工作流。",
     ["model_profile_selected", "default_conversation_turn"]}
  end

  defp conversation_only_text?(normalized) do
    contains_any?(normalized, [
      "不写正文",
      "不要写正文",
      "不用写正文",
      "先聊方向",
      "只聊方向",
      "讨论方向"
    ])
  end

  defp profile_route(profile_ref, summary, reason_codes) do
    %{
      "profile_ref" => profile_ref,
      "summary" => summary,
      "reason_codes" => reason_codes,
      "matched_terms" => [],
      "confidence" => 1.0
    }
  end

  defp native_agent_plan_result(tool, prompt_text) do
    response =
      if tool == "agent_plan_revision" do
        agent_plan_revision_response(prompt_text)
      else
        agent_plan_draft_response(prompt_text)
      end

    Result.new("", nil,
      tool_calls: [
        %{
          "name" => tool,
          "arguments" => plan_tool_arguments(response)
        }
      ]
    )
  end

  defp agent_plan_revision_response(prompt_text) do
    prompt_text
    |> agent_plan_draft_response()
    |> Map.update!(:reasoning, &String.replace(&1, "起草", "修订"))
    |> Map.update!(:reason_codes, fn codes ->
      ["agent_plan_revised" | Enum.reject(codes, &(&1 == "agent_plan_drafted"))]
      |> Enum.uniq()
    end)
  end

  defp agent_plan_draft_response(prompt_text) do
    prompt_text
    |> agent_plan_profile_ref()
    |> agent_plan_draft_response_for_profile(prompt_text)
  end

  defp agent_plan_profile_ref(prompt) do
    get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["operation", "profile_ref"])
  end

  defp agent_plan_draft_response_for_profile("prose_drafting_with_quality_v1", prompt_text) do
    %{
      reasoning: "先读取正文写作上下文，再基于该上下文生成正文草稿并完成质量复核。",
      steps: [
        plan_step("context_assemble", "explore", "先读取正文写作上下文。", [
          "prose_context_observation_created"
        ]),
        plan_step("chapter_mission", "explore", "按本章计划与作品脉络推导本章使命。", [
          "chapter_mission_derived"
        ]),
        prose_writing_plan_step(prompt_text)
      ],
      reason_codes: ["agent_plan_drafted", "prose_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile("judgment_plan_v1", prompt) do
    %{
      reasoning: judgment_narrative("plan"),
      steps: [
        plan_step("context_assemble", "explore", "先核对已有作品材料。", ["context_observation_created"]),
        prose_writing_plan_step(prompt)
      ],
      reason_codes: ["agent_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile(profile_ref, _prompt_text),
    do: agent_plan_draft_response_for_profile(profile_ref)

  defp agent_plan_draft_response_for_profile("character_design_with_context_v1") do
    %{
      reasoning: "先读取当前角色阵容，再基于阵容设计待采纳角色候选。",
      steps: [
        plan_step("character_roster", "explore", "读取当前作品已确认角色阵容。", [
          "character_roster_observation_exists"
        ]),
        plan_step("character_design", "act", "基于已读取的角色阵容设计新的角色候选。", [
          "tentative_character_seed_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "character_design_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile("plot_outline_with_context_v1") do
    %{
      reasoning: "先读取章节大纲规划上下文，再基于该上下文生成章节大纲草稿。",
      steps: [
        plan_step("context_assemble", "explore", "先读取章节大纲规划上下文。", [
          "outline_context_observation_created"
        ]),
        plan_step("plot_outline", "act", "基于已读取的章节上下文生成章节大纲草稿。", [
          "tentative_outline_draft_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "plot_outline_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile("character_evolution_with_context_v1") do
    %{
      reasoning: "先读取角色演化上下文，再基于该上下文生成角色演化记忆草稿。",
      steps: [
        plan_step("context_assemble", "explore", "先读取角色演化上下文。", [
          "character_evolution_context_observation_created"
        ]),
        plan_step("character_evolution", "act", "基于已读取的角色上下文生成角色演化记忆草稿。", [
          "tentative_character_evolution_seed_created"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "character_evolution_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile("world_building_with_context_v1") do
    %{
      reasoning: "先读取世界设定上下文，再基于该上下文生成世界设定、伏笔或规则草稿。",
      steps: [
        plan_step("context_assemble", "explore", "先读取世界设定上下文。", [
          "world_building_context_observation_created"
        ]),
        plan_step("world_building", "act", "基于已读取的世界设定上下文生成世界设定草稿。", [
          "tentative_world_building_seed_created"
        ])
        |> Map.put("artifact_type", "world_setting")
      ],
      reason_codes: ["agent_plan_drafted", "world_building_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile("readonly_batch_context_v1") do
    %{
      reasoning: "先并行读取只读上下文，再汇总给作者，不写入作品也不生成候选。",
      steps: [
        plan_step("readonly_batch", "explore", "并行读取作品、角色、规则和统计上下文。", [
          "readonly_batch_observations_exist"
        ]),
        plan_step("readonly_batch", "explore", "汇总只读上下文并声明未写入作品事实。", [
          "readonly_batch_turn_result_emitted",
          "production_write_false"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "readonly_batch_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile("ledger_reconciliation_v1") do
    %{
      reasoning: "机械执行一次全书审读并物化审读报告；规则判定由系统完成，不改设定或正文。",
      steps: [
        plan_step("ledger_reconcile", "act", "机械执行全书审读并物化审读报告。", [
          "ledger_reconcile_observation_exists"
        ]),
        plan_step("ledger_reconcile", "act", "汇总审读结论并声明未改动设定或正文。", [
          "ledger_reconcile_turn_result_emitted",
          "production_write_false"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "ledger_reconcile_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile("prose_revision_from_findings_v1") do
    %{
      reasoning: "先读取待修订草稿和质量发现，再完成授权、生成并汇总修订候选。",
      steps: [
        plan_step("revision_prepare", "explore", "读取待修订草稿和质量发现。", [
          "revision_source_loaded"
        ]),
        plan_step("revision_plan", "explore", "制定修订执行策略并重新经过系统裁决。", [
          "revision_micro_plan_exists",
          "allow_tool_decision_exists"
        ]),
        plan_step("prose_writing", "act", "基于修订计划生成正文修订候选。", [
          "tentative_revision_fragment_created"
        ]),
        plan_step("revision_finalize", "explore", "汇总修订候选给作者确认。", [
          "turn_result_emitted"
        ])
      ],
      reason_codes: ["agent_plan_drafted", "prose_revision_plan_drafted"]
    }
  end

  defp agent_plan_draft_response_for_profile(_profile_ref) do
    %{
      reasoning: "为当前目标起草一条最小执行计划。",
      steps: [
        plan_step("allowed_tool", "act", "执行一个允许能力。", ["goal_progress"])
      ],
      reason_codes: ["agent_plan_drafted"]
    }
  end

  defp plan_tool_arguments(packet) do
    %{
      "author_reasoning" => Map.fetch!(packet, :reasoning),
      "plan" => %{"steps" => Map.fetch!(packet, :steps)},
      "reason_codes" => Map.get(packet, :reason_codes, ["agent_plan_drafted"]),
      "confidence" => Map.get(packet, :confidence, 1.0)
    }
  end

  defp plan_step(target_tool_ref, kind, description, success_criteria) do
    %{
      "step_id" => target_tool_ref,
      "kind" => kind,
      "description" => description,
      "success_criteria" => success_criteria,
      "depends_on" => [],
      "target_tool_ref" => target_tool_ref,
      "write_intent" => if(kind == "act", do: "tentative", else: "none"),
      "risk_hint" => "low"
    }
    |> then(fn step ->
      if target_tool_ref == "prose_writing",
        do: Map.put(step, "authoring_intent", nil),
        else: step
    end)
  end

  defp prose_writing_plan_step(prompt_text) do
    author_goal = agent_plan_author_goal(prompt_text)
    {authoring_intent, requested_chapter_raw} = prose_authoring_coordinate(author_goal)
    risk_hint = if prose_high_risk_goal?(author_goal), do: "high", else: "low"

    "prose_writing"
    |> plan_step("act", "基于已读取的正文上下文生成正文草稿并完成质量复核。", [
      "tentative_prose_fragment_created",
      "quality_review_completed"
    ])
    |> Map.merge(%{
      "write_intent" => "tentative",
      "risk_hint" => risk_hint,
      "authoring_intent" => authoring_intent,
      "target_chapter" => listed_chapter_title(prompt_text, requested_chapter_raw),
      "requested_chapter_raw" => requested_chapter_raw
    })
    |> apply_prose_binding_parameters(prompt_text)
  end

  defp apply_prose_binding_parameters(step, prompt_text) do
    params =
      get_in(TestProviderPrompt.scope_content(prompt_text) || %{}, [
        "operation",
        "direct_prose_binding",
        "parameters"
      ]) || %{}

    Enum.reduce(params, step, fn {key, value}, acc ->
      if key in ["authoring_intent", "target_word_count"] or not is_nil(value),
        do: Map.put(acc, key, value),
        else: acc
    end)
  end

  # target_chapter 契约（与生产 prompt 同语义）：作者点名的章按「作品章节」列表
  # 精确复制全名；列表缺席或没有对应章时填 null。
  defp listed_chapter_title(_prompt_text, nil), do: nil

  defp listed_chapter_title(prompt, requested_chapter_raw) do
    (get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["facts", "chapters"]) || [])
    |> Enum.find_value(fn chapter ->
      if String.contains?(chapter["title"], requested_chapter_raw), do: chapter["title"]
    end)
  end

  defp agent_plan_author_goal(prompt) do
    get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["goal", "text"]) || ""
  end

  defp prose_authoring_coordinate(author_goal) do
    intent =
      cond do
        contains_any?(author_goal, ["推翻", "重写", "改写", "重新写"]) -> "rewrite"
        contains_any?(author_goal, ["接着", "继续", "续写", "往下写", "再写", "补一段", "补写"]) -> "continuation"
        true -> nil
      end

    {intent, named_chapter_token(author_goal)}
  end

  defp prose_high_risk_goal?(author_goal) do
    contains_any?(author_goal, [
      "高风险",
      "需要确认",
      "确认后",
      "覆盖主线",
      "推翻",
      "重写",
      "改写",
      "生产写入"
    ])
  end

  defp named_chapter_token(text) do
    case Regex.run(~r/第\s*[0-9零一二三四五六七八九十百两]+\s*章/u, text) do
      [token] -> String.replace(token, ~r/\s+/, "")
      _ -> nil
    end
  end

  defp agent_next_step_decision_content(prompt_text) do
    prompt_text
    |> agent_next_step_decision_response()
    |> reasoning_tail()
  end

  defp agent_next_step_decision_response(prompt_text) do
    profile_next_step_decision(prompt_text) || character_design_next_step_decision(prompt_text)
  end

  defp reasoning_tail(packet) when is_map(packet) do
    tail = %{
      "evaluation_of_last" => Map.get(packet, :evaluation_of_last, evaluation_holds()),
      "decision" => Map.fetch!(packet, :decision),
      "next_action" => Map.fetch!(packet, :next_action),
      "plan_revision" => Map.get(packet, :plan_revision),
      "reason_codes" => Map.get(packet, :reason_codes, []),
      "confidence" => Map.get(packet, :confidence, 1.0)
    }

    Map.fetch!(packet, :reasoning) <> "\n" <> Jason.encode!(tail)
  end

  defp continue_next(reasoning, target_tool_ref, write_intent \\ "none", reason_codes \\ []) do
    %{
      reasoning: reasoning,
      evaluation_of_last: evaluation_holds(),
      decision: %{"type" => "continue"},
      next_action: %{
        "target_tool_ref" => target_tool_ref,
        "write_intent" => write_intent,
        "risk_hint" => "low"
      },
      plan_revision: nil,
      reason_codes: ["agentic_next_step" | reason_codes],
      confidence: 1.0
    }
  end

  defp done_next(reasoning, reason_codes \\ ["goal_satisfied"]) do
    %{
      reasoning: reasoning,
      evaluation_of_last: evaluation_holds(),
      decision: %{"type" => "done"},
      next_action: %{"target_tool_ref" => nil, "write_intent" => "none", "risk_hint" => "low"},
      plan_revision: nil,
      reason_codes: reason_codes,
      confidence: 1.0
    }
  end

  defp evaluation_holds do
    %{"advanced" => true, "plan_holds" => true, "new_constraint" => nil}
  end

  defp profile_next_step_decision(prompt_text) do
    Enum.find_value(profile_next_step_rules(), fn {profile_ref, decision_fun} ->
      if String.contains?(prompt_text, "profile_ref: #{profile_ref}") do
        decision_fun.(prompt_text)
      end
    end)
  end

  defp profile_next_step_rules do
    [
      {"world_building_with_context_v1", &world_building_next_step_decision/1},
      {"prose_drafting_with_quality_v1", &prose_drafting_next_step_decision/1},
      {"plot_outline_with_context_v1", &plot_outline_next_step_decision/1},
      {"character_evolution_with_context_v1", &character_evolution_next_step_decision/1},
      {"prose_revision_from_findings_v1", &prose_revision_next_step_decision/1}
    ]
  end

  defp character_design_next_step_decision(prompt_text) do
    cond do
      String.contains?(prompt_text, "/ artifact_created:") ->
        done_next("已生成待采纳角色候选，本轮目标已满足。")

      String.contains?(prompt_text, "/ character_roster:") ->
        continue_next("基于角色阵容设计新角色。", "character_design", "tentative")

      true ->
        continue_next("先读取当前角色阵容。", "character_roster")
    end
  end

  defp prose_drafting_next_step_decision(prompt_text) do
    observations = existing_observation_section(prompt_text)

    cond do
      String.contains?(observations, "/ artifact_created:") ->
        done_next("已生成待采纳正文草稿并完成质量复核，本轮目标已满足。")

      String.contains?(observations, "正文写作上下文") ->
        continue_next(
          "基于已读取的正文上下文生成正文草稿并完成质量复核。",
          "prose_writing",
          "tentative"
        )

      true ->
        continue_next("先读取正文写作上下文。", "context_assemble")
    end
  end

  defp plot_outline_next_step_decision(prompt_text) do
    observations = existing_observation_section(prompt_text)

    cond do
      String.contains?(observations, "/ artifact_created:") ->
        done_next("已生成待采纳大纲候选，本轮目标已满足。")

      String.contains?(observations, "章节大纲规划上下文") ->
        continue_next("基于已读取的章节上下文生成章节大纲草稿。", "plot_outline", "tentative")

      true ->
        continue_next("先读取章节大纲规划上下文。", "context_assemble")
    end
  end

  defp character_evolution_next_step_decision(prompt_text) do
    observations = existing_observation_section(prompt_text)

    cond do
      String.contains?(observations, "/ artifact_created:") ->
        done_next("已生成待采纳角色演化候选，本轮目标已满足。")

      String.contains?(observations, "角色演化上下文") ->
        continue_next("基于已读取的角色上下文生成角色演化草稿。", "character_evolution", "tentative")

      true ->
        continue_next("先读取角色演化上下文。", "context_assemble")
    end
  end

  defp world_building_next_step_decision(prompt_text) do
    observations = existing_observation_section(prompt_text)

    cond do
      String.contains?(observations, "/ artifact_created:") ->
        done_next("已生成待采纳世界设定候选，本轮目标已满足。")

      String.contains?(observations, "世界设定上下文") ->
        continue_next("基于已读取的作品设定上下文生成世界设定草稿。", "world_building", "tentative")

      true ->
        continue_next("先读取作品设定上下文。", "context_assemble")
    end
  end

  defp prose_revision_next_step_decision(prompt_text) do
    observations = existing_observation_section(prompt_text)

    cond do
      String.contains?(observations, "/ artifact_created:") ->
        done_next("修订草稿已汇总，目标已满足。")

      String.contains?(observations, "已生成新的修订候选") ->
        continue_next("汇总修订候选给作者。", "revision_finalize")

      String.contains?(observations, "重新经过 Orchestrator") ->
        continue_next("基于修订计划生成正文修订候选。", "prose_writing", "tentative")

      String.contains?(observations, "已读取待修订草稿") ->
        continue_next("制定修订计划并重新经过系统裁决。", "revision_plan")

      true ->
        continue_next("读取待修订草稿和质量发现。", "revision_prepare")
    end
  end

  defp existing_observation_section(prompt_text) do
    prompt_text
    |> String.split("## 决策规则", parts: 2)
    |> hd()
  end

  defp creative_items_json(prompt_text) do
    {brief, context} = extract_creative_parts(prompt_text)
    user_excerpt = [brief, context] |> Enum.reject(&(&1 == "")) |> Enum.join("\n")
    fp = input_fingerprint(user_excerpt)

    item =
      %{
        "item_id" => "stub_item_" <> fp <> "_1",
        "title" => stub_creative_title(prompt_text, brief, fp),
        "body" => stub_creative_body(prompt_text, brief, context),
        "rationale" => stub_creative_rationale(prompt_text)
      }
      |> maybe_put_narrative_role(prompt_text, brief)

    Jason.encode!([item])
  end

  # character_seed 时按 user brief 中的角色类型词派生结构化叙事角色（fixture 确定性）。
  defp maybe_put_narrative_role(item, prompt_text, brief) do
    if character_seed_prompt?(prompt_text) do
      case stub_narrative_role(brief) do
        nil -> item
        role -> Map.put(item, "narrative_role", role)
      end
    else
      item
    end
  end

  defp stub_narrative_role(brief) do
    text = to_string(brief)

    cond do
      String.contains?(text, "反派") -> "ANTAGONIST"
      String.contains?(text, "配角") -> "SUPPORTING"
      String.contains?(text, "次要") or String.contains?(text, "龙套") -> "MINOR"
      String.contains?(text, "群像") -> "ENSEMBLE_POV"
      String.contains?(text, "主角") or String.contains?(text, "主人公") -> "PROTAGONIST"
      true -> nil
    end
  end

  defp input_fingerprint(text) do
    text |> :erlang.phash2() |> Integer.to_string(36)
  end

  defp plan_json do
    Jason.encode!(%{
      "plan_goal_summary" => "调用 character_design 推进",
      "risk_hint" => "low",
      "requires_confirmation_hint" => false,
      "proposed_actions" => [
        %{
          "action_id" => "act-stub-1",
          "action_type" => "capability_invocation",
          "summary" => "调用 character_design",
          "target_ref" => "character_design",
          "write_intent" => "tentative",
          "risk_hint" => "low"
        }
      ],
      "state_changes_requested" => [],
      "required_capabilities" => ["character_design"],
      "fallback_message" => "无可调度行动"
    })
  end

  # frame 默认 reply-only（needs_tool=false）以兼容 reply-only 主链测试。
  # driver 通过 generate_micro_plan: true 显式强制走 plan/tool 路径。
  defp frame_json(prompt_text) do
    user_excerpt = extract_user_text(prompt_text)

    Jason.encode!(%{
      "frame_type" => "casual_reply",
      "dialogue_goal_summary" => "收到用户输入",
      "needs_tool" => false,
      "no_tool_reason" => "no_tool_needed",
      "execution_readiness" => "not_applicable",
      "assistant_message" => "已收到。原文：" <> user_excerpt,
      "candidate_directions" => [],
      "context_used" => context_provided?(prompt_text),
      "uncertainty" => []
    })
  end

  # 当 prompt 中 "当前作品上下文" 段落不是空标记时，认为 context 已提供。
  # 注：此处标记字符串与 plan prompt 模板隐式耦合 —
  # 如果 Planner 改了"当前作品上下文"段落或空标记文案，stub 也要同步更新。
  # 这种耦合是 fixture provider 与真实 prompt template 之间合理的契约链接。
  defp context_provided?(prompt_text) do
    String.contains?(prompt_text, "当前作品上下文") and
      not String.contains?(prompt_text, "（无——这是新对话或尚未创建作品）")
  end

  defp extract_user_text(prompt) do
    case get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["operation"]) do
      %{"creative_brief" => brief, "context_text" => context} ->
        [brief, context] |> Enum.reject(&(&1 == "")) |> Enum.join("\n")

      _ ->
        extract_role_user_text(prompt_text(prompt))
    end
  end

  defp extract_creative_parts(prompt) do
    scope = TestProviderPrompt.scope_content(prompt) || %{}
    operation = Map.get(scope, "operation") || %{}

    goal_ref =
      case get_in(scope, ["authoring_task", "author_goal"]) do
        %{"source_input_ref" => ref} -> ref
        _ -> get_in(scope, ["goal", "source_input_ref"])
      end

    author =
      if is_binary(goal_ref) and goal_ref != "",
        do: TestProviderPrompt.author_text(prompt, goal_ref),
        else: TestProviderPrompt.author_text(prompt)

    brief =
      [author, Map.get(operation, "creative_brief", "")]
      |> Enum.reject(&(&1 in [nil, ""]))
      |> Enum.uniq()
      |> Enum.join("\n")

    {brief, Map.get(operation, "context_text", "")}
  end

  defp character_seed_prompt?(prompt),
    do:
      get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["operation", "artifact_type"]) ==
        "character_seed"

  defp stub_creative_title(prompt_text, brief, fp) do
    if character_seed_prompt?(prompt_text) do
      "沈砚 " <> String.slice(fp, 0, 4)
    else
      case Regex.run(~r/第\d+章[：:]\s*([^。\n]+?)(?:正文草稿|$)/u, brief) do
        [_, chapter_title] -> String.trim(chapter_title) <> " 草稿"
        _ -> "离线待确认素材 " <> fp
      end
    end
  end

  defp stub_creative_body(prompt_text, brief, context) do
    if character_seed_prompt?(prompt_text) do
      stub_character_body(brief, context)
    else
      stub_prose_body(brief, context)
    end
  end

  defp stub_prose_body(brief, context) do
    nonce_text =
      [brief, context]
      |> Enum.join("\n")
      |> random_identifier_tokens()
      |> Enum.take(3)
      |> Enum.join("、")

    nonce_sentence = if nonce_text == "", do: "", else: "校验标识 #{nonce_text} 被刻在旧终端的边框上。"

    [
      "离线草稿从作者请求出发：#{String.slice(brief, 0, 80)}。",
      "主角站在灵气账单闪烁的巷口，意识到这次欠费不是普通催缴，而是有人借系统规则逼他现身。",
      nonce_sentence,
      "他收起最后一张护身符，沿着停电的楼梯向下走，准备在巡检车抵达前找到账单背后的漏洞。"
    ]
    |> Enum.reject(&(&1 == ""))
    |> Enum.join("\n")
  end

  defp stub_character_body(brief, context) do
    nonce_text =
      [brief, context]
      |> Enum.join("\n")
      |> random_identifier_tokens()
      |> Enum.take(3)
      |> Enum.join("、")

    nonce_line =
      if nonce_text == "",
        do: "校验标识：（无）",
        else: "校验标识：#{nonce_text}"

    [
      "定位：灵气交易所稽查官，负责追查灵气账单异常。",
      "动机：查清公司黑账，保护被规则压迫的底层修士。",
      "背景：出身账务区，左腕旧阵芯记录着一次未公开事故。",
      "关系：可与现有角色形成调查、互信或对抗关系，避免重名与设定冲突。",
      "弧光：从只相信账面证据，转向理解人的选择与牺牲。",
      "外貌：瘦削、深色旧制服、左腕阵芯微光。",
      "语言风格：短句、克制、审计式追问。",
      "能力体系绑定：读取灵气流水、识别伪造功法凭证、追踪阵纹残留。",
      nonce_line,
      "作品专属维度：可继续补足境界、功法、社会关系和关键弱点。请求摘要：#{String.slice(brief, 0, 80)}"
    ]
    |> Enum.join("\n")
  end

  defp stub_creative_rationale(prompt_text) do
    if character_seed_prompt?(prompt_text) do
      "离线 fixture provider 生成的角色主档案草稿，未写入作品事实。"
    else
      "离线 fixture provider 生成的待保存草稿，未写入作品事实。"
    end
  end

  defp random_identifier_tokens(text) do
    ~r/\b(?=[A-Za-z0-9]*\d)(?=[A-Za-z0-9]*[A-Za-z])[A-Za-z0-9]{6,}\b/u
    |> Regex.scan(text)
    |> Enum.map(fn [token] -> token end)
    |> Enum.uniq()
  end

  defp extract_role_user_text(prompt_text) do
    case Regex.run(~r/user:\s*(.+?)(?:\n[a-z_]+:|\z)/su, prompt_text) do
      [_, text] -> String.trim(text)
      _ -> prompt_text |> String.slice(-200, 200) |> String.trim()
    end
  end

  defp profile_route_author_text(prompt_text) do
    case Regex.run(~r/## 作者输入\s*(.*?)\s*## 可选 profile/su, prompt_text) do
      [_, text] -> String.trim(text)
      _ -> extract_role_user_text(prompt_text)
    end
  end

  defp matched_terms(text) do
    terms = [
      "角色阵容",
      "反派",
      "正文草稿",
      "写下一章",
      "续写",
      "章节大纲",
      "角色演化",
      "当前状态",
      "世界设定",
      "伏笔",
      "写作规则",
      "风格规则",
      "provider 进度",
      "流式进度",
      "只读批量"
    ]

    Enum.filter(terms, &String.contains?(text, &1))
  end

  defp contains_any?(text, terms), do: Enum.any?(terms, &String.contains?(text, &1))

  # ── prompt 归一化 ──

  defp prompt_text(prompt), do: TestProviderPrompt.text(prompt)
end
