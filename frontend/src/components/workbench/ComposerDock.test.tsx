// Direct rendering of the production composer; native desktop acceptance is separate.
import { createRef } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it, vi } from "vitest";
import { orderedQuestions } from "../../lib/agentRunStateWire";
import { AgentRunStateSchema, SessionCompactionStateSchema } from "../../lib/schemas";
import { ComposerDock, type ComposerDockProps } from "./ComposerDock";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { MaterialReader } from "./MaterialReader";

type Compaction = NonNullable<ComposerDockProps["compactionState"]>;

function render(
  state: Compaction | null,
  readOnlySession = false,
  overrides: Partial<ComposerDockProps> = {},
) {
  const canCompact = !readOnlySession && !state?.runtime_live;
  return renderToStaticMarkup(
    <ComposerDock
      composerRef={createRef<HTMLTextAreaElement>()}
      inputText=""
      creationTarget={null}
      onInputChange={() => {}}
      statusNotice={null}
      runtimeNotice={null}
      onDismissStatusNotice={() => {}}
      openQuestions={[]}
      onQuestionReplyChange={() => {}}
      readOnlySession={readOnlySession}
      socketConnected={true}
      runLive={false}
      isCancelling={false}
      sending={false}
      canSend={canCompact}
      compactionState={state}
      canCompact={canCompact}
      onCompact={() => {}}
      onSend={() => {}}
      onCancel={() => {}}
      {...overrides}
    />,
  );
}

const terminal = (result: Compaction["operation_result"]) =>
  SessionCompactionStateSchema.parse({
    run_id: "compact-1",
    operation_kind: "compaction",
    state_sequence: 2,
    work_id: "work-1",
    session_id: "session-1",
    status: "completed",
    phase: "completed",
    runtime_live: false,
    operation_result: result,
  });

describe("ComposerDock live questions", () => {
  it("等题期间持续保留主输入和原稿，补充与回答分开", () => {
    const html = render(null, false, {
      inputText: "原来的要求",
      runLive: true,
      waitingForAnswer: true,
    });
    expect(html).toContain("<textarea");
    expect(html).toContain("原来的要求");
    expect(html).toContain('role="status"');
    expect(html).toContain('aria-label="停止创作"');
    const ordinary = render(null, false, { runLive: true, inputText: "原来的要求" });
    expect(ordinary).toContain("原来的要求");
    expect(ordinary).toContain("补充");
  });

  it("同名互斥原稿按题内真实引用顺序编号，与选择按钮对应", () => {
    const sources: NonNullable<ComposerDockProps["draftSources"]> = new Map(
      ["two", "three"].map((id, index) => [
        "artifact:" + id,
        {
          artifact_id: id,
          artifact_type: "work_profile" as const,
          title: "未命名作品",
          pending: true,
          outcome: null,
          source_interaction_id: "source-" + id,
          source_session_id: "session",
          source_turn_ref: "source-turn",
          source_delivered_at: "2026-12-23T06:00:00Z",
          available_actions: [],
          payload: { planned_volumes: index + 2 },
        },
      ]),
    );
    const html = renderToStaticMarkup(
      <MaterialReader
        active="artifact:three"
        refs={["artifact:three", "artifact:two"]}
        sources={sources}
        question
        allowQuote={false}
        onClose={() => {}}
      />,
    );
    expect(html).toContain('value="artifact:three" selected="">原稿 1 · 未命名作品');
    expect(html).toContain('value="artifact:two">原稿 2 · 未命名作品');
  });

  it("正文和同组人物在原题内取舍，卡内手改与主对话草稿相互独立", () => {
    const ref = "q-material";
    const effect = {
      action_id: "accept:draft",
      action_type: "accept" as const,
      source_turn_ref: "source-turn",
      target_ref: "draft",
      enabled: true as const,
    };
    const result: WireTurnResult = {
      turn_id: "turn",
      phase: "thinking",
      status: "running",
      assistant_message: { text: "是否采用这段正文？" },
      author_question: {
        question_ref: ref,
        run_id: "run",
        goal_version: 1,
        source_turn_ref: "turn",
        question: "是否采用这段正文？",
        material_refs: ["artifact:draft"],
        options: [
          { label: "确认写入「渡口」", value: "choice:q-material:1", candidate_effect: effect },
        ],
        status: "open",
        provider_call_ref: "provider",
      },
      available_actions: [
        {
          action_id: "choice:q-material:1",
          action_type: "author_choice",
          source_turn_ref: "turn",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "choice",
          label: "确认写入「渡口」",
          candidate_ref: "choice:q-material:1",
        },
        {
          action_id: "reply:q-material",
          action_type: "author_choice",
          source_turn_ref: "turn",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "free_text",
        },
      ],
    };
    const sources: NonNullable<ComposerDockProps["draftSources"]> = new Map([
      [
        "artifact:draft",
        {
          artifact_id: "draft",
          artifact_type: "prose_fragment",
          title: "渡口",
          pending: true,
          outcome: null,
          source_interaction_id: "source",
          source_session_id: "session",
          source_turn_ref: "source-turn",
          source_delivered_at: "2026-12-15T01:00:00Z",
          available_actions: [effect],
          payload: { body: "沈砚站在渡口，望着江面。" },
        },
      ],
    ]);
    const props = {
      runLive: true,
      openQuestions: [{ result, waiting: true, reply: "" }],
    };
    const html = render(null, false, { ...props, draftSources: sources });
    expect(html).toContain("查看原稿");
    expect(html).not.toContain("沈砚站在渡口，望着江面。");
    expect(html).not.toContain('aria-label="更多操作"');
    expect(html).toContain('aria-label="停止创作"');
    expect(html).not.toContain("开始新讨论");
    const opened = render(null, false, {
      ...props,
      inputText: "这两字指什么？",
      canSend: true,
      canAnswer: false,
      draftSources: sources,
      manuscripts: {
        channel: null,
        workId: "w",
        controller: {
          ready: true,
          error: undefined,
          pages: {},
          changePage: vi.fn(),
          open: vi.fn(),
          attach: vi.fn(),
          reading: "artifact:draft",
          material: {
            candidate_ref: "artifact:draft",
            source_turn_ref: "source-turn",
            byte_range: [0, 6],
          },
        },
      },
    });
    expect(opened).toContain("沈砚站在渡口，望着江面。");
    expect(opened).toContain("收起原稿");
    expect(opened).toContain(">引用<");
    expect(opened).toContain("取消引用");
    expect(opened.slice(opened.lastIndexOf("<button"))).not.toContain("disabled");
    expect(opened).toContain("确认写入「渡口」");
    expect(opened.match(/<textarea/g)).toHaveLength(2);
    expect(html).toContain("确认写入「渡口」");
    expect(html.match(/<textarea/g)).toHaveLength(2);
    expect(html).not.toContain(">采纳<");
    const discussion = { label: "继续讨论", value: "discuss:q-material" };
    const discard = {
      label: "不采用「渡口」",
      value: "choice:q-material:3",
      candidate_effect: { ...effect, action_id: "discard:draft", action_type: "discard" as const },
    };
    const single = {
      ...result,
      author_question: {
        ...result.author_question!,
        options: [...result.author_question!.options, discussion, discard],
      },
      available_actions: [
        ...result.available_actions!,
        {
          ...result.available_actions![0],
          action_id: "choice:q-material:2",
          label: discussion.label,
          candidate_ref: discussion.value,
        },
        {
          ...result.available_actions![0],
          action_id: discard.value,
          label: discard.label,
          candidate_ref: discard.value,
        },
      ],
    };
    const writing = (edit?: string, chapterTitle?: string, mode = "create") =>
      render(null, false, {
        ...props,
        inputText: "主对话草稿",
        openQuestions: [{ result: single, waiting: true, reply: "" }],
        draftSources: new Map([
          [
            "artifact:draft",
            {
              ...sources.get("artifact:draft")!,
              payload: { ...sources.get("artifact:draft")!.payload, mode },
              editable_chapter_title: chapterTitle === undefined ? undefined : "渡口",
            },
          ],
        ]),
        manuscripts: {
          channel: null,
          workId: "w",
          controller: {
            ready: true,
            error: undefined,
            pages: { draft: { edit, chapterTitle } },
            changePage: vi.fn(),
            open: vi.fn(),
            attach: vi.fn(),
            reading: undefined,
            material: undefined,
          },
        },
      });
    expect(writing(undefined, undefined, "replace_scope")).toContain(">替换整章<");
    expect(writing("改稿。", undefined, "replace_scope")).toContain(">修改并替换整章<");
    expect(writing(undefined, undefined, "append")).toContain(">追加到章末<");
    const setting = render(null, false, {
      ...props,
      openQuestions: [{ result: single, waiting: true, reply: "" }],
      draftSources: new Map([
        [
          "artifact:draft",
          {
            ...sources.get("artifact:draft")!,
            artifact_type: "world_setting",
            payload: { content: "子夜不得渡河。" },
          },
        ],
      ]),
      manuscripts: {
        channel: null,
        workId: "w",
        controller: {
          ready: true,
          error: undefined,
          pages: { draft: { edit: "钟响三下后不得渡河。" } },
          changePage: vi.fn(),
          open: vi.fn(),
          attach: vi.fn(),
          reading: undefined,
          material: undefined,
        },
      },
    });
    expect(setting).toContain('aria-label="修改原稿内容"');
    expect(setting).toContain("钟响三下后不得渡河。");
    expect(setting).toContain(">确认修改<");
    expect(setting).not.toContain("修改章名");

    const workProfile = render(null, false, {
      ...props,
      openQuestions: [{ result: single, waiting: true, reply: "" }],
      draftSources: new Map([
        [
          "artifact:draft",
          {
            ...sources.get("artifact:draft")!,
            artifact_type: "work_profile",
            payload: { planned_volumes: 2, synopsis: "渡口药商。" },
          },
        ],
      ]),
      manuscripts: {
        channel: null,
        workId: "w",
        controller: {
          ready: true,
          error: undefined,
          pages: { draft: { profileEdit: { planned_volumes: 3 } } },
          changePage: vi.fn(),
          open: vi.fn(),
          attach: vi.fn(),
          reading: undefined,
          material: undefined,
        },
      },
    });
    expect(workProfile).toContain("预计卷数");
    expect(workProfile).toContain('value="3"');
    expect(workProfile).toContain("渡口药商。");
    expect(workProfile).not.toContain(">书名<");
    expect(workProfile).not.toContain(">笔名<");
    expect(workProfile).toContain(">确认修改<");

    const original = writing();
    expect(original).toContain("沈砚站在渡口，望着江面。");
    expect(original).toContain("主对话草稿");
    expect(original).toMatch(/>确认<.*>修改后确认<.*>舍弃<.*>继续讨论</s);
    expect(original).not.toContain("查看原稿");
    expect(original.match(/<textarea/g)).toHaveLength(1);
    const edited = writing("沈砚回到渡口。");
    expect(edited).toContain("沈砚回到渡口。");
    expect(edited).toContain("确认修改");
    expect(edited).not.toContain("沈砚站在渡口，望着江面。");
    expect(edited.match(/<textarea/g)).toHaveLength(2);
    expect(edited).not.toContain("修改章名和正文");
    const titled = writing("沈砚站在渡口，望着江面。", "回程");
    expect(titled).toContain('aria-label="修改章名和正文"');
    expect(titled).toContain('value="回程"');
    expect(titled).toContain("随这条消息发送当前手改");
    expect(writing(undefined, "渡口")).toContain("确认新章《渡口》和正文？");
    expect(writing("沈砚站在渡口，望着江面。", "  ")).toMatch(
      /<button[^>]*disabled=""[^>]*>确认修改/,
    );

    const chapters = Array.from(
      { length: 30 },
      (_, index) => "江船经过第" + (index + 1) + "座桥。",
    );
    const plan = { title: "夜渡", chapters };
    const outline = (volumePlan?: typeof plan, reading?: string, submitted?: typeof plan) =>
      render(null, false, {
        ...props,
        openQuestions: reading ? [] : [{ result: single, waiting: true, reply: "" }],
        draftSources: new Map([
          [
            "artifact:draft",
            {
              ...sources.get("artifact:draft")!,
              artifact_type: "outline",
              payload: { main_outline: { volume_plans: [plan] } },
              edited_volume_plan: submitted,
              volume_changes: {
                2: [["prior", chapters[2]]],
                11: [
                  ["same", "江船"],
                  ["current", "经过第12座桥。"],
                ],
              },
            },
          ],
        ]),
        manuscripts: {
          channel: null,
          workId: "w",
          controller: {
            ready: true,
            error: undefined,
            pages: { draft: { volumePlan } },
            changePage: vi.fn(),
            open: vi.fn(),
            attach: vi.fn(),
            reading,
            material: undefined,
          },
        },
      });
    const submitted = {
      title: "手改卷名",
      chapters: chapters.map((line, i) => (i === 11 ? "灯灭了。" : line)),
    };
    const retained = outline(undefined, undefined, submitted);
    expect(retained).toContain("灯灭了。");
    expect(retained).toContain("确认修改");
    expect(retained).not.toContain("经过第12座桥。");
    expect(retained).not.toContain("随这条消息发送当前手改");
    const delivered = outline(undefined, "artifact:draft", submitted);
    expect(delivered).toContain("夜渡");
    expect(delivered).toContain("查看手改大纲");
    expect(delivered).not.toContain("手改卷名");
    const whole = outline();
    expect(whole).toContain("《夜渡》 · 30 章大纲");
    expect(whole).toContain("只写入规划，不创建目录或正文");
    expect(whole).toContain("此前修改");
    expect(whole).toContain("本轮修改");
    expect(whole).toContain(chapters[29]);
    expect(whole.match(/>确认</g)).toHaveLength(1);
    expect(whole).not.toContain("查看原稿");
    const hand = outline({
      ...plan,
      chapters: chapters.map((line, i) => (i === 2 ? "船停了。" : line)),
    });
    expect(hand).toContain("船停了。");
    expect(hand).toContain(chapters[29]);
    expect(hand).toContain("随这条消息发送当前手改");
    expect(outline({ ...plan, title: " " })).toMatch(/<button[^>]*disabled=""[^>]*>确认修改/);

    const designView = (reading?: string) =>
      render(null, false, {
        ...props,
        openQuestions: reading ? [] : [{ result: single, waiting: true, reply: "" }],
        draftSources: new Map([
          [
            "artifact:draft",
            {
              ...sources.get("artifact:draft")!,
              artifact_type: "structure",
              payload: { preview: "目录操作", operations: [{ object_ref: "chapter:immutable" }] },
              editable_design_fields: [
                {
                  id: "operations/0/position/kind",
                  label: "目录变更 · 位置",
                  value: "first",
                  nullable: false,
                  choices: [
                    { value: "first", label: "最前" },
                    { value: "last", label: "最后" },
                  ],
                },
                {
                  id: "operations/1/object/title",
                  label: "目录变更 · 标题",
                  value: "原章名",
                  nullable: false,
                  choices: [],
                },
              ],
              edited_design_fields: { "operations/0/position/kind": "last" },
            },
          ],
        ]),
        manuscripts: {
          channel: null,
          workId: "w",
          controller: {
            ready: true,
            error: undefined,
            pages: {},
            changePage: vi.fn(),
            open: vi.fn(),
            attach: vi.fn(),
            reading,
            material: undefined,
          },
        },
      });
    const editedDesign = designView();
    expect(editedDesign).toContain("目录变更 · 位置");
    expect(editedDesign).toContain('value="last" selected=""');
    expect(editedDesign).toContain("原章名");
    expect(editedDesign).not.toContain("chapter:immutable");
    expect(editedDesign).toContain(">确认修改<");
    const originalDesign = designView("artifact:draft");
    expect(originalDesign).toContain("目录操作");
    expect(originalDesign).toContain("查看手改设计");
    expect(originalDesign).not.toContain("chapter:immutable");

    // 同一套选择用于同组人物。默认可直接阅读，只有作者主动编辑才展开字段。
    const person = {
      ...single,
      author_question: {
        ...single.author_question,
        confirmation_ref: ref,
        question: "人物 1/2 · 陈钟（确认即入档）",
      },
    };
    const profile = (
      profileEdit?: { name: string },
      submitted?: { name: string },
      reading?: string,
    ) =>
      render(null, false, {
        ...props,
        inputText: "主对话草稿",
        openQuestions: reading ? [] : [{ result: person, waiting: true, reply: "" }],
        draftSources: new Map([
          [
            "artifact:draft",
            {
              ...sources.get("artifact:draft")!,
              artifact_type: "character_seed",
              edited_profile_fields: submitted,
              title: "陈钟",
              proposal_note: "他为何只修午夜的钟暂时留白。",
              payload: {
                mode: "create",
                name: "陈钟",
                role: "钟匠",
                summary: "只修午夜停摆的钟。",
              },
            },
          ],
        ]),
        manuscripts: {
          channel: null,
          workId: "w",
          controller: {
            ready: true,
            error: undefined,
            pages: { draft: { profileEdit }, other: { profileEdit: { name: "别人的手改" } } },
            changePage: vi.fn(),
            open: vi.fn(),
            attach: vi.fn(),
            reading,
            material: undefined,
          },
        },
      });
    const reading = profile();
    expect(reading).toContain("只修午夜停摆的钟。");
    expect(reading).toMatch(/>确认<.*>修改后确认<.*>舍弃<.*>继续讨论</s);
    expect(reading).not.toContain("别人的手改");
    expect(reading.match(/<textarea/g)).toHaveLength(1);
    const changing = profile({ name: "陈时" });
    expect(changing).toContain('value="陈时"');
    expect(changing).toContain('value="钟匠"');
    expect(changing).toContain("确认修改");
    expect(changing).toContain("主对话草稿");
    const retainedProfile = profile(undefined, { name: "陈时" });
    expect(retainedProfile).toContain('value="陈时"');
    expect(retainedProfile).toContain('value="钟匠"');
    expect(retainedProfile).toContain("确认修改");
    const pastProfile = profile(undefined, { name: "陈时" }, "artifact:draft");
    expect(pastProfile).toContain("查看手改资料");
    expect(pastProfile).toContain("陈钟");
    expect(pastProfile).toContain("钟匠");
    expect(pastProfile).toContain("稿外说明（不入档）");
    expect(pastProfile).toContain("他为何只修午夜的钟暂时留白。");

    const missing = render(null, false, props);
    expect(missing).not.toContain("沈砚站在渡口，望着江面。");
    expect(missing).toContain("原稿尚未加载完整，暂时无法答复。");
    expect(missing).toMatch(
      /<button(?=[^>]*disabled="")(?=[^>]*aria-label="确认写入「渡口」")[^>]*>/,
    );
  });

  it("中断时显示原问题和未发意见，旧按钮不可执行，恢复也不算回答", () => {
    const html = render(null, false, {
      recovery: {
        run_id: "prior",
        origin_ref: "original",
        question: "谁来接船？",
        changed: false,
        remaining: 1,
        reply: "先让柳三娘去",
        resume: vi.fn(),
      },
    });
    expect(html).toContain("谁来接船？");
    expect(html).toContain("继续回答");
    expect(html).not.toContain("改做别的");
    expect(html).not.toContain("开始新讨论");
    expect(html).toContain('aria-label="停止创作"');
    expect(html).toContain("<textarea");
    expect(html).toContain("先让柳三娘去");
    expect(html).not.toContain("回答并继续");
  });
  it("原取舍已在别处处理时，需要按最新内容核对，不能把旧意见发给新问题", () => {
    const html = render(null, false, {
      runLive: true,
      recovery: {
        run_id: "prior",
        origin_ref: "original",
        question: "船家是否改期？",
        changed: true,
        remaining: 1,
        reply: "没改",
        resume: vi.fn(),
      },
    });
    expect(html).toContain("重新核对");
    expect(html).not.toContain("回复此问题");
    expect(html).toContain("没改");
    expect(html).not.toContain("改做别的");
    expect(html).not.toContain("开始新讨论");
    expect(html.match(/aria-label="停止创作"/g)).toHaveLength(1);
  });
  it("重提的必答选择只保留一个输入区，不能再搁置后照原样继续", () => {
    const ref = "q-1";
    const result: WireTurnResult = {
      turn_id: "turn",
      phase: "thinking",
      status: "running",
      assistant_message: { text: "船期定了吗？" },
      author_question: {
        question_ref: ref,
        run_id: "run",
        goal_version: 1,
        source_turn_ref: "turn",
        question: "船期定了吗？",
        options: [],
        status: "open",
        provider_call_ref: "provider",
        later_ref: "work_decision:a",
        later_version: "a",
        later_statement: "船家是否改期，以后再定。",
      },
      available_actions: [
        {
          action_id: "inquire:q-1",
          action_type: "author_choice",
          source_turn_ref: "turn",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "inquire",
        },
        {
          action_id: "reply:q-1",
          action_type: "author_choice",
          source_turn_ref: "turn",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "free_text",
        },
      ],
    };
    const html = render(null, false, {
      runLive: true,
      inputText: "保留的普通草稿",
      openQuestions: [{ result, waiting: true, reply: "船家答应改期。" }],
    });
    expect(html.match(/<textarea/g)).toHaveLength(2);
    expect(html).toContain("船期定了吗？");
    expect(html).toContain("船家答应改期。");
    // 作者原话要和模型说明、用途标签分开展示。
    expect(html).toMatch(/<(\w+)[^>]*>船家是否改期，以后再定。<\/\1>/);
    expect(html).toContain("明确的决定可记入「已定取舍」");
    expect(html).toContain("提交答复");
    expect(html).toContain("先查证");
    expect(html).toContain('aria-label="停止本轮，保留问题"');
    expect(html).not.toContain("改做别的");
    expect(html).not.toContain("开始新讨论");
    expect(html).toContain("保留的普通草稿");
    expect(html).not.toContain(">稍后决定<");
    expect(html).not.toContain("跳过本题");

    const sameQuestion = {
      ...result,
      author_question: { ...result.author_question!, later_statement: "船期定了吗？" },
    };
    const reasked = render(null, false, {
      runLive: true,
      openQuestions: [{ result: sameQuestion, waiting: true, reply: "" }],
    });
    expect(reasked.match(/>船期定了吗？</g)).toHaveLength(1);

    const trial = render(null, false, {
      runLive: true,
      openQuestions: [
        {
          result: {
            ...result,
            author_question: {
              ...result.author_question!,
              answer_scope: "current_goal",
              preview_only: true,
            },
          },
          waiting: true,
          reply: "",
        },
      ],
    });
    expect(trial).toContain("船家是否改期，以后再定。");
    expect(trial).toContain("只用于本次试读，原问题保留");
    expect(trial).toContain("按此试读");
    expect(trial).not.toContain("已定取舍");
  });

  it("只展示当前题，有可跳过的授权就提供跳过，不提供换题或固定题数", () => {
    const question = (ref: string, text: string): WireTurnResult => ({
      turn_id: "turn-1",
      phase: "thinking",
      status: "running",
      assistant_message: { text },
      author_question: {
        question_ref: ref,
        run_id: "run-1",
        goal_version: 1,
        source_turn_ref: "turn-1",
        question: text,
        options: [],
        status: "open",
        provider_call_ref: "call-1",
      },
      available_actions: [
        {
          action_id: "reply:" + ref,
          action_type: "author_choice",
          source_turn_ref: "turn-1",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "free_text",
        },
      ],
    });
    const run = AgentRunStateSchema.parse({
      run_id: "run-1",
      state_sequence: 1,
      status: "awaiting_author",
      phase: "awaiting_author",
      work_id: "w",
      session_id: "s",
      goal: { text: "开篇", version: 1 },
      runtime_live: true,
      open_question_refs: ["q1", "q2"],
      waiting_question_refs: ["q1", "q2"],
      available_actions: [
        { action_type: "skip_question", question_ref: "q1", expected_goal_version: 1 },
      ],
    });
    const first = question("q1", "第一问");
    first.author_question!.origin_ref = "old";
    const second = question("q2", "第二问");
    const replies = { old: "保留第一问草稿", q2: "保留第二问草稿" };
    // 服务端题序优先于交付时间。当前题尚未到达或版本已变，不能抢答下一题。
    expect(orderedQuestions(run, [second], replies)).toEqual([]);
    const openQuestions = orderedQuestions(run, [second, first], replies);
    expect(openQuestions[0].skip?.question_ref).toBe("q1");
    expect(openQuestions[1].skip).toBeUndefined();
    expect(orderedQuestions({ ...run, run_id: "reopened" }, [second, first], replies)).toEqual([]);
    const stale = { ...run.available_actions![0], expected_goal_version: 2 };
    expect(
      orderedQuestions({ ...run, available_actions: [stale] }, [first], replies)[0].skip,
    ).toBeUndefined();
    expect(
      orderedQuestions({ ...run, goal: { text: "另写", version: 2 } }, [second, first], replies),
    ).toEqual([]);
    const html = render(null, false, {
      inputText: "补充整体要求",
      runLive: true,
      openQuestions,
      onSkip: openQuestions[0].skip ? vi.fn() : undefined,
    });
    expect(html).toContain("第一问");
    expect(html).toContain("答齐后一起提交");
    const resumed = AgentRunStateSchema.parse({
      ...run,
      open_question_refs: ["q2"],
      waiting_question_refs: ["q2"],
      saved_answer_count: 1,
    });
    const last = render(null, false, {
      runLive: true,
      openQuestions: orderedQuestions(resumed, [second], replies),
    });
    expect(last).toContain("前面的答案已保存");
    expect(last).toContain("提交整组");
    expect(last).not.toContain("第一问");
    const middle = render(null, false, {
      runLive: true,
      openQuestions: orderedQuestions({ ...run, saved_answer_count: 1 }, [first, second], replies),
    });
    expect(middle).toContain("前面的答案已保存，答齐后一起提交");
    expect(middle).toContain("下一题");
    const single = orderedQuestions({ ...resumed, saved_answer_count: 0 }, [second]);
    expect(single[0].progress).toBeUndefined();
    expect(orderedQuestions({ ...run, status: "running" }, [first])[0].progress).toBeUndefined();
    expect(html).not.toContain("第二问");
    expect(html).toContain("跳过本题");
    expect(html).not.toContain("换一题");
    expect(html).not.toContain("还有 1 个问题");
    expect(html).toContain("需要你决定");
    expect(html).not.toContain("可稍后回答");
    expect(html).toContain("保留第一问草稿");
    expect(html).not.toContain("保留第二问草稿");
    expect(html.match(/>下一题<\/button>/g)).toHaveLength(1);
    expect(html).not.toContain('aria-label="更多操作"');
    expect(html).toContain('aria-label="停止创作"');
    expect(html).not.toContain("开始新讨论");
    expect(html).toContain("补充整体要求");
    expect(html).not.toContain("改做别的");
    expect(html.match(/<textarea/g)).toHaveLength(2);
    expect(html).not.toContain(">整理上下文</button>");
  });
});

describe("ComposerDock writing position context", () => {
  const target = {
    position_label: "第4章",
    title: "登门警告",
    goal_version: 1,
    relative_position: {
      prior_empty: 0,
      prior_unwritten: 2,
      following_with_prose: 1,
      unknown_volumes_before: 0,
      unknown_volumes_after: 0,
      nearest_prior_prose: { position_label: "第3章" },
      nearest_following_prose: { position_label: "第7章" },
    },
  };

  it("places non-linear context inside the existing composer without changing its actions", () => {
    const html = render(null, false, { creationTarget: target, runLive: true, canCompact: false });
    expect(html).toContain("前方 2 章暂无正文");
    expect(html).toContain("最近前文：第3章");
    expect(html).toContain("后方 1 章已有正文（最近：第7章）");
    expect(html).toContain("aria-describedby=");
    expect(html).toContain('aria-label="停止创作"');
    expect(html).not.toContain(">整理上下文</button>");
  });

  it("distinguishes unknown chapter counts from known empty positions and omits ordinary context", () => {
    const unknown = render(null, false, {
      creationTarget: {
        ...target,
        relative_position: {
          ...target.relative_position,
          prior_empty: 1,
          prior_unwritten: 0,
          unknown_volumes_before: 1,
        },
      },
      runLive: true,
      canCompact: false,
    });
    expect(unknown).toContain("前方 1 个空章位");
    expect(unknown).toContain("前方 1 个空卷的章数未定");
    expect(unknown).not.toContain("前方 2 章暂无正文");
    const sequential = render(null, false, {
      creationTarget: {
        ...target,
        relative_position: {
          ...target.relative_position,
          prior_unwritten: 0,
          following_with_prose: 0,
          nearest_following_prose: null,
        },
      },
      runLive: true,
      canCompact: false,
    });
    expect(sequential).not.toContain("最近前文：");
    expect(render(null)).not.toContain("最近前文：");
  });
});

describe("ComposerDock manual compaction", () => {
  it("shows the actual successful outcome and re-enables the operation", () => {
    const html = render(terminal("compacted"));
    expect(html).toContain("上下文已整理，原始讨论记录仍然保留。");
    expect(html).not.toContain('aria-label="停止整理"');
    const button = html.match(/<button\b[^>]*>整理上下文<\/button>/)?.[0];
    expect(button).toBeDefined();
    expect(button).not.toContain("disabled");
  });

  it("shows a repeat without net benefit or unavailable measurement as no change, not success", () => {
    const repeat = render(terminal("no_change"));
    expect(repeat).toContain("没有可安全整理且能节省上下文空间的内容。");
    expect(repeat).not.toContain("上下文已整理");
    const unavailable = render(terminal("count_unavailable"));
    expect(unavailable).toContain("当前模型无法提供可靠的上下文计量，本次未整理。");
    expect(unavailable).not.toContain("上下文已整理");
  });

  it("offers only stop while measuring and no compaction action in read-only history", () => {
    const running = render(
      SessionCompactionStateSchema.parse({
        ...terminal(null),
        status: "running",
        phase: "compacting",
        state_sequence: 1,
        runtime_live: true,
      }),
    );
    expect(running).toContain("正在整理上下文…");
    expect(running).toContain('aria-label="停止整理"');
    expect(running).not.toMatch(/<button\b[^>]*>整理上下文<\/button>/);
    expect(render(terminal("no_change"), true)).not.toMatch(/<button\b[^>]*>整理上下文<\/button>/);
  });
});
