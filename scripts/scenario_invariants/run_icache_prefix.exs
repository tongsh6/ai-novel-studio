# I-CACHE prefix-sharing driver (VS-00I §6.1)
#
# Run:
#   MIX_ENV=test mix run scripts/scenario_invariants/run_icache_prefix.exs
#
# 每个样本都走生产 canonical IR 构造器/真实入口 → 真实 Gateway 边界（实际 adapter
# 投影，system 含固定身份）→ 测试捕获 provider 按声明的 wire target 投影 IR，
# 再按固定序列化做字节级公共前缀比较。三类 pair_kind：
#   - cross_run      ：同一调用点跨 run（CP-D：共享前缀须覆盖 L1）
#   - consecutive    ：同一调用点连续两轮（CP-C：共享前缀须覆盖 L0–L2）
#
# I-CACHE-1 在 CP-C 完成后升 CI 阻断；本脚本自 CP-D 起对已迁移调用点做
# `covers_required_prefix` 硬断言（enforce=true 行）。

defmodule ICachePrefixDriver do
  @moduledoc false

  alias NovelAgent.Provider.Gateway
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection

  alias NovelAgent.CreativeProvider.Real
  alias NovelAgent.Provider.Execution

  alias NovelApplication.{
    AuthoringTranscript,
    AuthoringTaskBuilder,
    AgentRunFlows.ChapterMissionStep,
    DialoguePlanningService,
    JudgmentProtocol
  }

  alias NovelCommon.Contracts.{CreativeRequest, ProviderOutput, QualityEvaluationRequest}
  alias NovelDomain.{AgentRun, DialogueContext}
  alias NovelAgent.ProseQualityEvaluator

  @chapter_titles [
    "第01章：底层灵气账单",
    "第02章：旧服务器里的残诀",
    "第03章：黑市调频师",
    "第04章：巡检队的诱捕"
  ]

  defmodule CaptureProvider do
    @behaviour NovelAgent.Provider

    alias NovelAgent.Provider.{AdapterExecution, Result}
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Projection

    defstruct []

    @impl true
    def execute(state, _model, %RequestIR{} = ir, params, ctx) do
      target = projection_target(state)

      case Projection.project(ir, target) do
        {:ok, body} ->
          send(self(), {:icache_prompt, body, params})
          AdapterExecution.materialize_result({:ok, Result.new("captured")}, ctx)

        {:error, reason} ->
          raise "icache capture projection failed for #{target}: #{inspect(reason)}"
      end
    end

    @impl true
    def health_check(_state), do: :ok

    # capture 替身按测试场景模拟传输能力与 wire 目标，仅用于通过测试注入下的 IR gate；
    # 这些能力位不代表真实 provider 的传输能力。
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
    def projection_target(_state),
      do: Application.get_env(:novel_agent, :icache_capture_target, "chat_completions")

    @impl true
    def name, do: "icache_capture"
  end

  def run do
    artifact_dir =
      System.get_env("SCENARIO_INVARIANT_ARTIFACT_DIR") || "artifacts/scenario-invariants"

    File.mkdir_p!(artifact_dir)
    restore = install_capture_provider()

    try do
      rows =
        single_call_rows() ++
          cp_d_rows() ++
          cp_c_rows() ++
          wire_projection_rows() ++
          professional_rows()

      assert_enforced_rows!(rows)

      markdown = render_markdown(rows)
      File.write!(Path.join(artifact_dir, "icache.md"), markdown)
      File.write!(Path.join(artifact_dir, "icache.json"), Jason.encode!(rows, pretty: true))

      IO.puts("\nI-CACHE prefix sharing (VS-00I §6.1 measurement):")

      Enum.each(rows, fn row ->
        IO.puts(format_row(row) <> coverage_suffix(row))
      end)
    after
      restore.()
    end
  end

  # B26：同 profile 连续请求保持 auto 与固定工具 schema，旧调用对不再存在。
  defp single_call_rows do
    run = agent_run("run_icache_revision", "写第一章", 1)
    revised = %{run | goal: %{text: "写第二章", version: 2}}
    a = plan_ir(run, :revision, "已有前半章，尚缺结尾")
    b = plan_ir(revised, :revision, "新观察，作者调整目标")

    [
      shared_prefix_row(
        "plan_revision",
        "consecutive",
        a,
        b,
        "【应用数据 · scope_update",
        ["当前计划是工作组织，不是执行授权"],
        true
      )
    ]
  end

  # ── CP-D：起草 / 修订 / 章节使命跨 run ────────────────

  defp cp_d_rows do
    run_a = agent_run("run_icache_cp_d_a", "接着第01章往下写一段正文", 1)
    run_b = agent_run("run_icache_cp_d_b", "接着第02章往下写，并保持既有文风", 2)

    revision_a =
      agent_run("run_icache_cp_d_rev_a", "接着第01章往下写一段正文", 1,
        plan_version: 1,
        plan: plan_fixture(1)
      )

    revision_b =
      agent_run("run_icache_cp_d_rev_b", "接着第02章往下写，并保持既有文风", 2,
        plan_version: 2,
        plan: plan_fixture(2)
      )

    revision_reason_a = "质量复核发现第01章段落节奏偏慢，需要补一个推进步骤。"
    revision_reason_b = "执行观察显示上下文读取完成但缺少质量复核步骤，需要补足。"

    mission_a = mission_ir(3, "第03章：巡检收网", "伏笔：旧账牌", "把这一章写得更紧凑")
    mission_b = mission_ir(4, "第04章：霓虹地牢试炼", "伏笔：断链标记", "保持文风继续推进")
    {main, _} = judgment_consecutive_irs()

    unless mission_a.system == main.system and mission_b.system == main.system do
      raise "I-CACHE chapter mission must use the main Agent System"
    end

    draft_a = plan_ir(run_a, :draft, "请先起草计划。")
    draft_b = plan_ir(run_b, :draft, "请基于已读章节起草计划。")
    revised_a = plan_ir(revision_a, :revision, revision_reason_a)
    revised_b = plan_ir(revision_b, :revision, revision_reason_b)

    # CP-D 比较完整 L1；章节材料位于带版本的动态 scope，逐请求检查真实携带。
    # 不把不同目标/计划版本放进静态层，也不为共享前缀删除章节材料。
    Enum.each([draft_a, draft_b, revised_a, revised_b], fn ir ->
      text = ir_text(ir)

      Enum.each(@chapter_titles, fn chapter ->
        unless String.contains?(text, chapter),
          do: raise("I-CACHE planning material missing: #{chapter}")
      end)
    end)

    [
      shared_prefix_row(
        "draft",
        "cross_run",
        draft_a,
        draft_b,
        "【应用数据 · scope_update",
        ["真实结果返回后自主选择下一行动"],
        true
      ),
      shared_prefix_row(
        "revision",
        "cross_run",
        revised_a,
        revised_b,
        "【应用数据 · scope_update",
        ["当前计划有未交付义务时不得声称完成。"],
        true
      ),
      shared_prefix_row(
        "chapter_mission",
        "cross_run",
        mission_a,
        mission_b,
        "【应用数据 · scope_update",
        ["依据真实 mission_inputs 推导", "所有动作均须经系统门禁放行。"],
        true
      )
    ]
  end

  defp judgment_consecutive_irs do
    author_a = "接着第02章往下写一段正文"
    author_b = "把第02章写得更紧凑些"

    context_a = dialogue_context("上一轮采纳了第01章草稿，作者准备继续推进正文。")
    context_b = dialogue_context("上一轮采纳了第02章草稿，作者要求回头把第02章写紧。")

    input_a = %{
      author_text: author_a,
      source_input_ref: "author-icache-judgment-one",
      scope: DialoguePlanningService.judgment_scope(context_a),
      supplied_context_refs: dialogue_refs(context_a),
      options: [
        plan_run:
          agent_run("run_icache_judgment_a", author_a, 1,
            profile_ref: "judgment_loop_v1",
            parent_turn_ref: "author-icache-judgment-one"
          )
      ]
    }

    input_b = %{
      author_text: author_b,
      source_input_ref: "author-icache-judgment-two",
      scope: DialoguePlanningService.judgment_scope(context_b),
      supplied_context_refs: dialogue_refs(context_b),
      options: [
        plan_run:
          agent_run("run_icache_judgment_b", author_b, 1,
            profile_ref: "judgment_loop_v1",
            parent_turn_ref: "author-icache-judgment-two"
          )
      ]
    }

    # 两个输入各自走真实生产入口；连续轮语义来自调用序列，不在此伪造前一轮 transcript。
    irs = {judgment_ir(input_a), judgment_ir(input_b)}
    Enum.each(Tuple.to_list(irs), &assert_minimal_judgment_supply!/1)
    irs
  end

  # VS-00I §4.3：独立的实际供给判据，不从 projector 的结果反推所需材料。
  defp assert_minimal_judgment_supply!(ir) do
    [%{blocks: [%{type: "scope", content: scope}]}] =
      Enum.filter(ir.messages, &(&1.role == "scope_update"))

    expected_work = %{
      "ref" => "work:work_icache_prefix",
      "work_id" => "work_icache_prefix",
      "title" => "前缀度量样书",
      "version" => 1
    }

    unless scope["facts"] == %{"work" => expected_work} and
             scope["coverage"]["chapters"] == %{"status" => "not_read"} do
      raise "I-CACHE judgment minimal supplied work facts differ from the declared fixture"
    end

    unless Enum.map(ir.refs.base_refs, & &1.ref) == ["work:work_icache_prefix"] do
      raise "I-CACHE judgment Base must not claim unread chapter references"
    end
  end

  defp cp_c_rows do
    {ir_a, ir_b} = judgment_consecutive_irs()

    [
      shared_prefix_row(
        "judgment_consecutive",
        "consecutive",
        ir_a,
        ir_b,
        "前缀度量样书",
        [
          "所有动作均须经系统门禁放行。",
          "前缀度量样书",
          "work_icache_prefix"
        ],
        # L0–L2：静态能力/规则与实际供应的完整作品身份、标题（VS-00I §4.3）。
        true
      )
    ]
  end

  # B71 R2：三 wire 投影的上游缓存共享前缀（同一组真实判断 IR 分别经
  # Chat/Anthropic/Responses 投影；capture 仍经 Gateway 边界与真实 provider 路由）。
  # 字节表示使用确定性 canonical JSON（map 键排序），仅用于新增三投影度量；
  # 既有 Chat §6.1 判据（single/cp_d/cp_c）保持原序列化与阈值不变。
  defp wire_projection_rows do
    {ir_a, ir_b} = judgment_consecutive_irs()

    Enum.map(["chat_completions", "anthropic_messages", "responses_api"], fn target ->
      call_site = "judgment_consecutive_#{target}"
      assert_native_tool_choice!(call_site, ir_a, ir_b)

      {first, tools_a} = capture_wire(target, ir_a, call_site <> "-a")
      {second, tools_b} = capture_wire(target, ir_b, call_site <> "-b")
      if tools_a != tools_b, do: raise("I-CACHE profile schema drift at #{call_site}")

      shared = shared_prefix_bytes(first, second)
      total = min(byte_size(first), byte_size(second))
      boundary = marker_offset!(first, "前缀度量样书", call_site)

      required_tail_ends =
        Enum.map(
          [
            "所有动作均须经系统门禁放行。",
            "前缀度量样书",
            "work_icache_prefix"
          ],
          fn tail -> marker_offset!(first, tail, call_site) + byte_size(tail) end
        )

      covers = shared >= boundary and Enum.all?(required_tail_ends, &(shared >= &1))

      %{
        call_site: call_site,
        pair_kind: "consecutive",
        shared_prefix_bytes: shared,
        total_bytes: total,
        ratio: ratio(shared, total),
        boundary_marker: "前缀度量样书",
        boundary_bytes: boundary,
        covers_required_prefix: covers,
        enforce: true,
        tools_equal: true
      }
    end)
  end

  defp capture_wire(target, %RequestIR{} = ir, label) do
    previous = Application.get_env(:novel_agent, :icache_capture_target)
    Application.put_env(:novel_agent, :icache_capture_target, target)

    try do
      {:ok, selected} = RequestIR.select_supply(ir)
      assert_ok(Gateway.execute(selected, "capture-model", purpose: :planner), label)
    after
      if previous,
        do: Application.put_env(:novel_agent, :icache_capture_target, previous),
        else: Application.delete_env(:novel_agent, :icache_capture_target)
    end

    receive do
      {:icache_prompt, body, _params} ->
        {wire_bytes(target, body), canonical(Map.get(body, :tools, Map.get(body, "tools", [])))}
    after
      5_000 -> raise "capture provider did not receive #{label}"
    end
  end

  # 按该 wire 的真实投影顺序生成确定性字节流：稳定 system 前缀必须在流首，才能
  # 度量上游缓存共享前缀；不能按 JSON 键排序（键序会把 messages 排到 system 前）。
  defp wire_bytes("chat_completions", body), do: serialize(body)

  defp wire_bytes("anthropic_messages", body) do
    system_text =
      body
      |> Map.get(:system, [])
      |> List.wrap()
      |> Enum.map_join("", fn block -> Map.get(block, :text, "") end)

    messages =
      body
      |> Map.get(:messages, [])
      |> Enum.map_join("", fn message ->
        "#{message.role}\n#{canonical(message.content)}"
      end)

    system_text <> "\n" <> messages
  end

  defp wire_bytes("responses_api", body) do
    instructions = Map.get(body, :instructions) || ""
    input = body |> Map.get(:input, []) |> Enum.map_join("", &canonical/1)
    instructions <> "\n" <> input
  end

  # ── canonical IR 取数（真实入口的 result_fn 只做捕获，响应为最小合法结构）──

  defp judgment_ir(input), do: JudgmentProtocol.request_for_production(input)

  defp plan_ir(run, operation, context_note) do
    tool = if operation == :draft, do: "agent_plan_draft", else: "agent_plan_revision"
    run = if operation == :revision, do: with_current_plan(run, context_note), else: run
    context = dialogue_context(nil)

    input = %{
      author_text: run.goal.text,
      source_input_ref: run.parent_turn_ref,
      scope: DialoguePlanningService.judgment_scope(context),
      supplied_context_refs: dialogue_refs(context),
      options: [
        plan_run: run,
        capabilities: ["prose_writing"],
        explore: true,
        explore_tools: ["archive_read"],
        plan_proposal: {run.profile_ref, ["prose_writing"]}
      ]
    }

    {:ok, initial} = JudgmentProtocol.transcript_for_production(input)
    query = "chapters"
    call = "read-directory-#{run.run_id}"

    transcript =
      initial
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block(
          "judgment_decision",
          %{action: "explore", explore_request: %{tool: "archive_read", query: query}},
          call
        )
      ])
      |> JudgmentProtocol.observation_transcript(
        %{tool_call_id: call},
        %{
          tool: "archive_read",
          query: query,
          outcome: :observed,
          summary: "受控章节目录返回 #{length(chapter_entries())} 章。",
          facts: %{chapters: chapter_entries()},
          refs: Enum.map(chapter_entries(), &("chapter:" <> &1.id))
        }
      )

    options = Map.put(input, :transcript, transcript)

    ir =
      capture_entry_ir(
        run.run_id,
        fn execution ->
          {:ok, %{action: "plan", plan_result: %{meta: %{tool_name: ^tool}}}} =
            JudgmentProtocol.request_judgment(execution, %{}, options)
        end,
        tool,
        plan_arguments()
      )

    names = Enum.map(RequestIR.Tools.tool_specs(ir), & &1.name)
    other = if operation == :draft, do: "agent_plan_revision", else: "agent_plan_draft"
    scope = AuthoringTranscript.current_scope(ir).content
    plan = get_in(scope, ["operation", "current_plan"])

    expected =
      if operation == :revision,
        do: RequestIR.json_value(NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run))

    unless tool in names and other not in names and ir.system == judgment_ir(input).system and
             plan == expected and scope["goal"]["version"] == run.goal.version and
             Enum.any?(ir.messages, fn m ->
               Enum.any?(m.blocks, &(&1.type == "observation" and &1.call_id == call))
             end),
           do: raise("I-CACHE main planning request lacks its stage, goal or actual read receipt")

    ir
  end

  defp with_current_plan(run, reason) do
    version = max(run.plan_version || 1, 1)

    plan =
      Map.merge(plan_fixture(version), %{run_ref: run.run_id, goal_version: run.goal.version})

    [step] = plan.steps
    plan = %{plan | steps: [%{step | description: reason}]}
    %{run | plan: plan, plan_version: version, plan_ref: plan.plan_id}
  end

  defp mission_ir(seq, title, label, author_text) do
    source = "author-icache-mission-#{seq}"
    id = "icache_chapter_#{seq}"
    chapter_ref = "chapter:#{id}"

    run =
      agent_run("run_icache_mission_#{seq}", author_text, 1,
        parent_turn_ref: source,
        profile_ref: "judgment_loop_v1",
        trigger: %{kind: "user_message"},
        goal: %{text: author_text, version: 1, source_ref: source},
        authority_scope: %{
          production_write: false,
          allowed_tools: ["judgment", "prose_writing"],
          draft_chapter_ref: chapter_ref
        }
      )

    chapter = %{
      id: id,
      seq: seq,
      title: title,
      has_prose: false,
      plan_direction: %{"chapter_role" => "推进章", "plot_progress" => "推进当前卷主线"}
    }

    entry = %{
      ledger: "information",
      subject_ref: "foreshadow_#{seq}",
      subject_label: label,
      status: "HIDDEN",
      payload: %{"planned_reveal" => %{"kind" => "chapter", "seq" => seq - 1}}
    }

    context = %{dialogue_context(nil) | structured_chapters: [chapter]}

    spec = %{
      context_fetcher: fn _, _, _ -> {:ok, context} end,
      character_reader: fn _ -> [] end,
      ledger_reader: fn _ -> [entry] end,
      written_progress_reader: fn _ -> %{chapter_seq: seq - 1, volume_seq: 1} end
    }

    {:ok, %{mission: nil} = draft} = ChapterMissionStep.prepare_draft(run, spec, nil, nil, source)
    refs = ChapterMissionStep.scope_refs(draft)

    input = %{
      author_text: author_text,
      source_input_ref: source,
      scope: DialoguePlanningService.judgment_scope(context),
      supplied_context_refs: dialogue_refs(context) ++ refs,
      options: [
        plan_run: run,
        capabilities: ["prose_writing"],
        chapter_draft: draft,
        chapter_draft_spec: spec
      ]
    }

    basis_ref = "ledger:information:foreshadow_#{seq}"

    args = %{
      "author_reasoning" => "根据已供给的伏笔推导使命。",
      "statement" => "按材料推进本章。",
      "must_advance" => [%{"text" => "推进当前已列出的伏笔。", "basis_ref" => basis_ref}],
      "must_avoid" => [],
      "confidence" => 0.5
    }

    ir =
      capture_entry_ir(
        run.run_id,
        fn execution ->
          {:ok, %{action: "derive_chapter_mission", mission: mission}} =
            JudgmentProtocol.request_judgment(execution, %{}, input)

          unless Enum.any?(mission.must_advance, &(&1["basis_ref"] == basis_ref)),
            do: raise("I-CACHE mission material missing")
        end,
        "chapter_mission",
        args
      )

    names = Enum.map(ir.tools, & &1.name)

    unless "chapter_mission" in names and "planning_mission" not in names and
             "prose_writing" not in names and
             Enum.all?(
               [chapter_ref, title, label, author_text],
               &String.contains?(ir_text(ir), &1)
             ) do
      raise "I-CACHE chapter mission source or authorized tools differ"
    end

    ir
  end

  defp capture_entry_ir(label, entry, tool_name, arguments) do
    parent = self()
    ref = make_ref()

    execution = %Execution{
      result_fn: fn %RequestIR{} = ir ->
        send(parent, {ref, ir})

        calls = [%{id: "#{label}-capture", name: tool_name, arguments: arguments}]

        {:ok, output} =
          ProviderOutput.new(%{
            provider_run_ref: "#{label}-provider",
            provider_call_ref: "#{label}-request",
            status: :ok,
            output_type: :text,
            content: %{text: "", tool_calls: calls}
          })

        {:ok,
         %{
           content: "",
           tool_calls: calls,
           provider_output: output
         }}
      end
    }

    _result = entry.(execution)

    receive do
      {^ref, ir} -> ir
    after
      5_000 -> raise "I-CACHE #{label} canonical IR not captured"
    end
  end

  defp plan_arguments do
    %{
      "author_reasoning" => "受控最小计划：先读取正文写作上下文。",
      "plan" => %{
        "steps" => [
          %{
            "step_id" => "s1",
            "kind" => "act",
            "description" => "提交待审续写候选",
            "success_criteria" => ["待审正文"],
            "depends_on" => [],
            "target_tool_ref" => "prose_writing",
            "write_intent" => "tentative",
            "risk_hint" => "low"
          }
        ]
      },
      "reason_codes" => ["agent_plan_drafted"],
      "confidence" => 0.9
    }
  end

  defp ir_text(%RequestIR{} = ir) do
    ir.messages
    |> Enum.map(&Projection.content_of(Map.get(&1, :blocks, [])))
    |> Enum.join("\n")
  end

  # ── CP3：writer / evaluator 专业调用连续轮前缀 ────────────────
  # 生产渲染路径：CreativeRequest.task → Real/Evaluator 的 result_fn 取得 canonical IR，
  # capture provider 按声明的 wire target 投影；静态段（角色句+shared/operation/output
  # 规则）必须在连续轮字节恒定，L3 动态段随后变化。
  defp professional_rows do
    writer_input_a =
      writer_task("接着第01章往下写一段正文", "chapter:one", "第01章：底层灵气账单", "author-icache-writer-one")

    writer_a = writer_prompt(writer_input_a)

    writer_b =
      writer_prompt(
        writer_task(
          "接着第02章往下写，并保持既有文风",
          "chapter:two",
          "第02章：旧服务器里的残诀",
          "author-icache-writer-two"
        )
      )

    evaluator_a = evaluator_prompt(evaluator_task("biz_icache_eval_a", "chapter:one"))
    evaluator_b = evaluator_prompt(evaluator_task("biz_icache_eval_b", "chapter:two"))

    # Evaluator-specific obligations now belong to the stable native tool, not System.
    # Keep the full wire tool equality check below and fail if the contract was lost.
    for ir <- [evaluator_a, evaluator_b] do
      tool = Enum.find(RequestIR.Tools.tool_specs(ir), &(&1.name == "report_quality_findings"))

      for marker <- ["任务 A：局部形式候选的语义判定", "任务 B：章节级叙事节奏独立评审", "输出契约（调用 report_quality_findings"] do
        marker_offset!(tool.description, marker, "evaluator_tool_contract")
      end
    end

    [
      shared_prefix_row(
        "writer",
        "consecutive",
        writer_a,
        writer_b,
        elem(writer_input_a, 0).author_words,
        ["## 创作协作共同规则", "## 本轮任务语义"],
        true
      ),
      shared_prefix_row(
        "evaluator",
        "consecutive",
        evaluator_a,
        evaluator_b,
        "【应用数据 · scope_update",
        ["## 创作协作共同规则", "## 作者说明"],
        true
      )
    ]
  end

  defp writer_task(goal, chapter_ref, chapter_title, source_input_ref) do
    {:ok, task} =
      AuthoringTaskBuilder.new(:continuation, %{
        author_goal: goal,
        author_words: goal,
        source: %{kind: :author_action, ref: source_input_ref},
        scope:
          AuthoringTaskBuilder.scope([chapter_ref],
            coverage: :chapter,
            target_chapter_ref: chapter_ref
          ),
        materials: [
          AuthoringTaskBuilder.material(:prior_prose, chapter_ref, complete?: true, version: 1),
          AuthoringTaskBuilder.material(:target_structure, "#{chapter_ref}:structure",
            complete?: true
          )
        ],
        output_contract:
          AuthoringTaskBuilder.output_contract(:json,
            required_keys: ["items", "companion_artifacts", "self_report"],
            allow_companions: true
          )
      })

    {task, chapter_title}
  end

  defp writer_prompt({task, chapter_title}) do
    request = %CreativeRequest{
      request_id: "icache_writer_#{task.author_goal}",
      tool_name: "prose_writing",
      artifact_type: :prose_fragment,
      creative_brief: task.author_goal,
      context_text: "目标章：#{chapter_title}",
      source_turn_ref: "turn_icache_writer",
      source_input_ref: task.source.ref,
      task: task
    }

    parent = self()

    execution = %Execution{
      result_fn: fn %RequestIR{} = ir ->
        send(parent, {:icache_professional_prompt, ir})

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "writer-capture",
               name: "submit_tentative_artifact",
               arguments: %{
                 "items" => [
                   %{"item_id" => "i1", "title" => "片段", "body" => "正文", "rationale" => nil}
                 ],
                 "companion_artifacts" => [],
                 "self_report" => %{
                   "assumptions" => [],
                   "intended_reader_effect" => nil,
                   "used_context_refs" => [],
                   "risk_flags" => []
                 }
               }
             }
           ]
         }}
      end
    }

    case Real.generate(request, execution) do
      %NovelCommon.Contracts.CreativeProviderResult{status: :ok} -> :ok
      other -> raise "writer generate failed for I-CACHE capture: #{inspect(other)}"
    end

    receive do
      {:icache_professional_prompt, captured} -> captured
    after
      5_000 -> raise "writer prompt not captured"
    end
  end

  defp evaluator_task(request_id, chapter_ref) do
    {:ok, task} =
      AuthoringTaskBuilder.new(:quality_evaluation, %{
        author_goal: nil,
        author_words: nil,
        source: %{kind: :author_action, ref: "act_icache_eval"},
        scope: AuthoringTaskBuilder.scope([chapter_ref], coverage: :single),
        materials: [
          AuthoringTaskBuilder.material(:prose, "#{chapter_ref}:fragment",
            complete?: false,
            omission_note: "仅本轮生成片段"
          )
        ],
        output_contract: AuthoringTaskBuilder.output_contract(:json, required_keys: ["findings"])
      })

    {request_id, task}
  end

  defp evaluator_prompt({request_id, task}) do
    request = %QualityEvaluationRequest{
      request_id: request_id,
      source_turn_ref: "turn_icache_eval",
      source_ref: "as_icache",
      prose_text: "巷口的灯在雨里晃，他把账牌塞进袖口。",
      task: task
    }

    parent = self()

    execution = %Execution{
      result_fn: fn %RequestIR{} = ir ->
        send(parent, {:icache_professional_prompt, ir})

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "evaluator-capture",
               name: "report_quality_findings",
               arguments: %{"findings" => []}
             }
           ]
         }}
      end
    }

    case ProseQualityEvaluator.evaluate(request, execution) do
      %NovelCommon.Contracts.QualityEvaluationResult{status: :ok} -> :ok
      other -> raise "evaluator failed for I-CACHE capture: #{inspect(other)}"
    end

    receive do
      {:icache_professional_prompt, captured} -> captured
    after
      5_000 -> raise "evaluator prompt not captured"
    end
  end

  defp shared_prefix_row(
         call_site,
         pair_kind,
         ir_a,
         ir_b,
         boundary_marker,
         required_tails,
         enforce?
       ) do
    assert_native_tool_choice!(call_site, ir_a, ir_b)

    {first, tools_a} = capture(ir_a, call_site <> "-a")
    {second, tools_b} = capture(ir_b, call_site <> "-b")
    if tools_a != tools_b, do: raise("I-CACHE profile schema drift at #{call_site}")

    shared = shared_prefix_bytes(first, second)
    total = min(byte_size(first), byte_size(second))
    boundary = marker_offset!(first, boundary_marker, call_site)

    required_tail_ends =
      Enum.map(required_tails, fn tail ->
        marker_offset!(first, tail, call_site) + byte_size(tail)
      end)

    covers = shared >= boundary and Enum.all?(required_tail_ends, &(shared >= &1))

    %{
      call_site: call_site,
      pair_kind: pair_kind,
      shared_prefix_bytes: shared,
      total_bytes: total,
      ratio: ratio(shared, total),
      boundary_marker: boundary_marker,
      boundary_bytes: boundary,
      covers_required_prefix: covers,
      enforce: enforce?,
      tools_equal: true
    }
  end

  defp assert_native_tool_choice!(call_site, ir_a, ir_b) do
    expected = native_tool_choice(call_site)

    actual =
      {NovelCommon.RequestIR.Tools.tool_choice(ir_a),
       NovelCommon.RequestIR.Tools.tool_choice(ir_b)}

    unless actual == {expected, expected} do
      raise(
        "I-CACHE native stage tool drift at #{call_site}: " <>
          "expected=#{inspect(expected)} actual=#{inspect(actual)}"
      )
    end
  end

  defp native_tool_choice("writer"), do: "submit_tentative_artifact"
  defp native_tool_choice("evaluator"), do: "report_quality_findings"
  defp native_tool_choice(_call_site), do: "auto"

  defp marker_offset!(text, marker, call_site) do
    case :binary.matches(text, marker) do
      [match | _] -> elem(match, 0)
      [] -> raise "I-CACHE marker not found for #{call_site}: #{inspect(marker)}"
    end
  end

  defp assert_enforced_rows!(rows) do
    failures =
      rows
      |> Enum.filter(& &1.enforce)
      |> Enum.reject(& &1.covers_required_prefix)

    if failures != [] do
      details =
        Enum.map_join(failures, "\n", fn row ->
          "  #{row.call_site}: shared=#{row.shared_prefix_bytes} " <>
            "boundary=#{row.boundary_bytes}/marker=#{inspect(row.boundary_marker)}"
        end)

      raise "I-CACHE-1 coverage violation:\n" <> details
    end
  end

  defp ratio(_shared, 0), do: 0.0
  defp ratio(shared, total), do: Float.round(shared / total, 4)

  # ── 样本上下文（生产构造器输入） ───────────────────────

  defp agent_run(run_id, goal_text, goal_version, opts \\ []) do
    {:ok, run} =
      AgentRun.new(%{
        run_id: run_id,
        workspace_id: "ws_icache_prefix",
        work_id: "work_icache_prefix",
        session_id: "session_icache_prefix",
        parent_turn_ref: "turn_icache_prefix",
        origin_frame_ref: "frame_icache_prefix",
        profile_ref: "judgment_loop_v1",
        goal: %{text: goal_text, version: goal_version},
        authority_scope: %{production_write: false, allowed_tools: ["prose_writing"]}
      })

    Enum.reduce(opts, run, fn {key, value}, acc -> Map.put(acc, key, value) end)
  end

  defp plan_fixture(version) do
    %{
      plan_id: "plan_icache",
      version: version,
      steps: [
        %{
          step_id: "s1",
          kind: "explore",
          description: "读取正文写作上下文",
          success_criteria: ["上下文观察"],
          depends_on: [],
          target_tool_ref: "context_assemble",
          write_intent: "none",
          risk_hint: "low"
        }
      ]
    }
  end

  defp dialogue_context(conversation_summary) do
    %DialogueContext{
      work_id: "work_icache_prefix",
      current_work_snapshot: %{
        title: "前缀度量样书",
        revision: 1,
        genre: "赛博修仙",
        tone_preference: "克制、紧张、具象"
      },
      conversation_summary: conversation_summary,
      interaction_state: %{},
      current_chapters: @chapter_titles,
      structured_chapters: chapter_entries(),
      source_status: %{work: :ok, chapters: :ok, interaction: :empty, behavior: :empty},
      assembled_at: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end

  defp chapter_entries do
    @chapter_titles
    |> Enum.with_index(1)
    |> Enum.map(fn {title, seq} ->
      %{id: "icache_chapter_#{seq}", seq: seq, title: title, has_prose: true}
    end)
  end

  defp dialogue_refs(context), do: ["work:#{context.work_id}"]

  # ── 捕获与序列化 ───────────────────────────────────────

  defp capture(%RequestIR{} = ir, label) do
    {:ok, selected} = RequestIR.select_supply(ir)
    assert_ok(Gateway.execute(selected, "capture-model", purpose: :planner), label)

    receive do
      {:icache_prompt, body, _params} ->
        {serialize(body), canonical(Map.get(body, :tools, []))}
    after
      5_000 -> raise "capture provider did not receive #{label}"
    end
  end

  defp assert_ok({:ok, _}, _label), do: :ok
  defp assert_ok(other, label), do: raise("gateway failed for #{label}: #{inspect(other)}")

  # Fixed serialization from VS-00I §6.1: role + "\n" + content in order, then
  # canonical JSON tools at the end (map keys sorted).
  defp serialize(%{messages: messages} = prompt) do
    Enum.map_join(messages, "", fn message ->
      "#{message.role}\n#{message.content}"
    end) <> canonical(Map.get(prompt, :tools, []))
  end

  defp serialize(messages) when is_list(messages) do
    Enum.map_join(messages, "", fn message -> "#{message.role}\n#{message.content}" end)
  end

  defp canonical(map) when is_map(map) do
    keys = map |> Map.keys() |> Enum.sort_by(&to_string/1)

    "{" <>
      Enum.map_join(keys, ",", fn key ->
        Jason.encode!(to_string(key)) <> ":" <> canonical(Map.get(map, key))
      end) <> "}"
  end

  defp canonical(list) when is_list(list),
    do: "[" <> Enum.map_join(list, ",", &canonical/1) <> "]"

  defp canonical(value), do: Jason.encode!(value)

  defp shared_prefix_bytes(left, right) do
    left
    |> :binary.bin_to_list()
    |> Enum.zip(:binary.bin_to_list(right))
    |> Enum.take_while(fn {a, b} -> a == b end)
    |> length()
  end

  # ── 报告 ───────────────────────────────────────────────

  defp render_markdown(rows) do
    lines = [
      "# I-CACHE prefix sharing (VS-00I §6.1 measurement)",
      "",
      "Generated: #{DateTime.utc_now() |> DateTime.to_iso8601()}",
      "Provider: test-only capture at Gateway boundary (identity injected)",
      "",
      "| call_site | pair_kind | shared_prefix_bytes | total_bytes | ratio | boundary_bytes | required_covered |",
      "|---|---|---:|---:|---:|---:|---|"
    ]

    rows_md =
      Enum.map(rows, fn row ->
        "| #{row.call_site} | #{row.pair_kind} | #{row.shared_prefix_bytes} | " <>
          "#{row.total_bytes} | #{row.ratio} | #{row.boundary_bytes || "-"} | " <>
          "#{row.covers_required_prefix || "-"} |"
      end)

    Enum.join(lines ++ rows_md, "\n") <> "\n"
  end

  defp format_row(row) do
    "#{row.call_site} #{row.pair_kind}: #{row.shared_prefix_bytes}/#{row.total_bytes} (#{row.ratio})"
  end

  defp coverage_suffix(%{pair_kind: "call_pair", boundary_bytes: nil}), do: ""

  defp coverage_suffix(row) do
    " boundary=#{row.boundary_bytes} covered=#{row.covers_required_prefix} enforced=#{row.enforce}"
  end

  defp install_capture_provider do
    old_extra = Application.get_env(:novel_agent, :extra_providers)
    old_provider = Application.get_env(:novel_agent, :provider)

    extra =
      (old_extra || %{})
      |> Map.put(:icache_capture, CaptureProvider)

    Application.put_env(:novel_agent, :extra_providers, extra)
    Application.put_env(:novel_agent, :provider, default: :icache_capture)
    Application.delete_env(:novel_agent, :icache_capture_target)
    NovelAgent.Provider.RuntimeConfig.reset()

    fn ->
      NovelAgent.Provider.RuntimeConfig.reset()
      Application.delete_env(:novel_agent, :icache_capture_target)

      if old_extra,
        do: Application.put_env(:novel_agent, :extra_providers, old_extra),
        else: Application.delete_env(:novel_agent, :extra_providers)

      if old_provider,
        do: Application.put_env(:novel_agent, :provider, old_provider),
        else: Application.delete_env(:novel_agent, :provider)
    end
  end
end

ICachePrefixDriver.run()
