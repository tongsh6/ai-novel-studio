// Direct production timeline regression. No browser or desktop claim.
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { ConversationTimeline, type ConversationTimelineProps } from "./ConversationTimeline";
import type { ChatMessageFromTranscript, WorkCreationOverview } from "../../lib/sessions";
import type { AgentEventData } from "../../lib/socket";
import type { AdoptionInboxEntry } from "../../lib/schemas";
import { narrativePreviews } from "../../lib/agentRunStateWire";

const text = "唯一来源回复";
const event = (
  sequence: number,
  event_type: string,
  payload: Record<string, unknown> = {},
): AgentEventData => ({
  event_id: "event-" + sequence,
  run_ref: "run-1",
  sequence,
  event_type,
  visibility: "author",
  summary: "状态",
  payload,
});
const delta = (sequence: number, callRef: string, value = text) =>
  event(sequence, "provider_progress", { provider_call_ref: callRef, delta: value });
const committed = (sequence: number, callRef: string) =>
  event(sequence, "turn_result_ready", { provider_call_ref: callRef });
const row = (callRef: string, value = text): ChatMessageFromTranscript => ({
  interactionId: "interaction-" + callRef,
  sessionId: "session-1",
  role: "assistant",
  text: value,
  turnResult: {
    turn_id: "turn-1",
    status: "running",
    phase: "thinking",
    assistant_message: { text: value, provider_call_ref: callRef },
    agent_run: { run_id: "run-1" },
  },
});

const emptyOverview: WorkCreationOverview = {
  title: "合成作品",
  genre: null,
  profile_configured: false,
  volumes: 0,
  volume_positions: 0,
  chapters: 0,
  chapter_positions: 0,
  unknown_volume_positions: 0,
  chapters_with_prose: 0,
  characters: 0,
  memory_items: 0,
};

function render(
  messages: ChatMessageFromTranscript[],
  events: AgentEventData[],
  options: Partial<ConversationTimelineProps> = {},
) {
  return renderToStaticMarkup(
    <ConversationTimeline
      workTitle="合成作品"
      workOverview={emptyOverview}
      sessionId="session-1"
      aroundTurnId={null}
      followLatestRequest={0}
      readOnlySession={false}
      factsReady={true}
      onReview={() => {}}
      factsLoading={false}
      factsError={false}
      hasOlderPages={false}
      fetchingOlder={false}
      messages={messages}
      adoptionsByInteraction={new Map()}
      isRunning={true}
      runtimeRunId="run-1"
      runtimeEvents={events}
      latestActivity={undefined}
      compactionView={null}
      compactionExpanded={false}
      onToggleCompaction={() => {}}
      onReturnLatest={() => {}}
      onLoadOlder={() => {}}
      onSelectStarterPrompt={() => {}}
      {...options}
    />,
  );
}

const count = (html: string) => (html.match(/唯一来源回复/g) ?? []).length;

describe("ConversationTimeline source handoff", () => {
  it("展示真实工具返回的未完成反馈，不替换成成功或本轮创作失败", () => {
    const latestActivity = {
      ...event(1, "tool_completed", {
        tool: "propose_structure",
        observation_status: "unavailable",
      }),
      summary: "本次未完成：交付作品结构",
    };
    const html = render([], [latestActivity], { latestActivity });
    expect(html).toContain("本次未完成：交付作品结构");
    expect(html).not.toContain("已完成：交付作品结构");
  });
  it("当前问答区已接管的问题不在对话里重复铺开，历史记录仍能回查", () => {
    const item = row("provider", "船家是否改期？");
    Object.assign(item.turnResult!, {
      author_question: { status: "open", run_id: "run-1", question_ref: "q1" },
    });
    expect(render([item], [])).not.toContain("船家是否改期？");
    expect(render([item], [], { isRunning: false, readOnlySession: true })).toContain(
      "船家是否改期？",
    );
    const wait = row("wait", "等待答复");
    Object.assign(wait.turnResult!.agent_run!, {
      transition_reason: { code: "author_decision_required" },
    });
    expect(render([wait], [])).not.toContain("等待答复");
  });
  it("原题收起后能回看本机草稿，当前题和没看过的题不重复展示", () => {
    const original = row("q1", "橘子放在哪儿？");
    original.turnResult!.author_question = {
      question_ref: "q1",
      run_id: "run-1",
      source_turn_ref: "turn-1",
      goal_version: 1,
      question: original.text,
      options: [{ value: "drawer", label: "抽屉", effect: "他看不见了" }],
      provider_call_ref: "q1",
      status: "closed",
      close_reason: "covered",
    };
    const next = row("q2", "下一站呢？");
    next.turnResult!.author_question = {
      ...original.turnResult!.author_question,
      question_ref: "q2",
      question: next.text,
      status: "open",
      close_reason: null,
    };
    const unseen = row("q3", "何时出发？");
    unseen.turnResult!.author_question = {
      ...original.turnResult!.author_question,
      question_ref: "q3",
      question: unseen.text,
    };
    const html = render([original, next, unseen], [], {
      replies: { q1: "先放柜台。\n**再想想**", q2: "下一题草稿" },
    });
    expect(html).toContain(original.text);
    expect(html).toContain("此问题已结束");
    expect(html).toContain("抽屉");
    expect(html).toContain("他看不见了");
    expect(html).toContain("本机回答草稿");
    expect(html).toContain("先放柜台。\n**再想想**");
    expect(html).not.toContain("已收到回复");
    expect(html).not.toContain(next.text);
    expect(html).not.toContain("下一题草稿");
    expect(html).not.toContain(unseen.text);
    expect(html).not.toMatch(/<button|<textarea/);
  });

  it("接回后主输入答题，原草稿只在接回的题下出现一次", () => {
    const old = row("q1", "渡口在哪？");
    old.turnResult!.author_question = {
      question_ref: "q1",
      run_id: "old",
      source_turn_ref: "turn-1",
      goal_version: 1,
      question: old.text,
      options: [],
      provider_call_ref: "q1",
      status: "closed",
      close_reason: "transferred",
    };
    const resumed = row("q2", old.text);
    resumed.turnResult!.author_question = {
      ...old.turnResult!.author_question,
      question_ref: "q2",
      origin_ref: "q1",
      run_id: "run-1",
      status: "answered",
      close_reason: "answered",
    };
    const html = render([old, resumed], [], { replies: { q1: "河口老街。" } });
    expect(html.match(/河口老街。/g)).toHaveLength(1);
    expect(html).toContain("已收到回复");
    expect(render([resumed], [])).not.toContain("本机回答草稿");
  });

  it("does not render a committed public reply again as a live preview", () => {
    expect(count(render([row("a")], [delta(1, "a"), committed(2, "a")]))).toBe(1);
  });

  it("preserves a different physical call even when the wording is identical", () => {
    expect(count(render([row("a")], [delta(1, "a"), committed(2, "a"), delta(3, "b")]))).toBe(2);
  });

  it("does not erase a successful reply while the terminal HTTP refresh is still pending", () => {
    const events = [delta(1, "a"), committed(2, "a"), event(3, "run_completed")];
    expect(count(render([], events, { isRunning: false }))).toBe(1);
    expect(count(render([row("a")], events, { isRunning: false }))).toBe(1);
  });

  it("keeps a committed earlier reply while cancelling or steering an unfinished call", () => {
    const events = [
      delta(1, "a"),
      committed(2, "a"),
      delta(3, "b", "未完成内容"),
      event(4, "interrupt_requested"),
      delta(5, "c", "新的内容"),
    ];
    const html = render([row("a")], events);
    expect(count(html)).toBe(1);
    expect(html).not.toContain("未完成内容");
    expect(html).toContain("新的内容");
    const cancelled = render([], [...events, event(6, "run_cancelled")], { isRunning: false });
    expect(count(cancelled)).toBe(1);
    expect(cancelled).not.toContain("新的内容");
  });

  it("retains exact whitespace, filters missing identity and foreign run, and never adds previews to history", () => {
    const events = [
      delta(1, "a", "第一行"),
      delta(2, "a", "\n\n"),
      delta(3, "a", "    第二行"),
      event(4, "provider_progress", { delta: "未知来源" }),
      { ...delta(5, "b"), run_ref: "other-run" },
    ];
    expect(narrativePreviews("session-1", "run-1", true, events, [])).toEqual([
      { providerCallRef: "a", text: "第一行\n\n    第二行", committed: false },
    ]);
    expect(render([], events, { readOnlySession: true })).not.toContain("第一行");
  });

  it("shows a single link to the delivered original with no duplicate decision controls", () => {
    const delivery = row("candidate", "");
    delivery.turnResult!.assistant_message = { text: "" };
    const candidate: AdoptionInboxEntry = {
      artifact_id: "artifact-a",
      artifact_type: "prose_fragment",
      pending: true,
      outcome: null,
      source_interaction_id: delivery.interactionId,
      source_session_id: "session-1",
      source_turn_ref: "turn-1",
      source_delivered_at: "2026-12-11T04:32:49.109729Z",
      title: "雨夜正文候选",
      payload: { mode: "create", body: "灯影落在石阶上。" },
      available_actions: [
        {
          action_id: "accept:artifact-a",
          action_type: "accept",
          source_turn_ref: "turn-1",
          target_ref: "artifact-a",
          enabled: true,
        },
      ],
    };
    const entries = new Map([[delivery.interactionId, [candidate]]]);

    const running = render([delivery], [], { adoptionsByInteraction: entries });
    expect(running).not.toContain("灯影落在石阶上。");
    expect(running.match(/查看原稿/g)).toHaveLength(1);
    expect(running).not.toContain(">采纳</button>");
    expect(running).toContain("交付原件");
    expect(running).not.toContain("待采纳");
    expect(running).toContain("<button");

    const final = row("final", "本轮回复结束。");
    final.turnResult!.status = "completed";
    final.turnResult!.phase = "completed";
    const resolved = new Map<string, AdoptionInboxEntry[]>([
      [
        delivery.interactionId,
        [{ ...candidate, pending: false, outcome: "accepted", available_actions: [] }],
      ],
    ]);
    const finished = render([delivery, final], [], {
      isRunning: false,
      adoptionsByInteraction: resolved,
    });
    expect(finished.match(/查看原稿/g)).toHaveLength(1);
    expect(finished).toContain("本轮回复结束。");
    expect(finished).toContain("已确认写入");
    expect(finished).not.toContain("交付原件");
  });

  it("a structured question does not consume an independent public narrative from the same call", () => {
    const question = row("a", "请确定方向");
    question.turnResult!.assistant_message = { text: "请确定方向" };
    const html = render(
      [question],
      [delta(1, "a"), committed(2, "a"), event(3, "awaiting_author")],
      { isRunning: false },
    );
    expect(count(html)).toBe(1);
    expect(html.match(/请确定方向/g)).toHaveLength(1);
  });
  it("uses actual work facts for an empty conversation instead of assuming a new novel", () => {
    const existing = {
      ...emptyOverview,
      volumes: 1,
      volume_positions: 1,
      chapters: 4,
      chapter_positions: 4,
      chapters_with_prose: 4,
    };
    const continued = render([], [], { isRunning: false, workOverview: existing });
    expect(continued).toContain("继续《合成作品》的创作");
    expect(continued).toContain("梳理创作进度");
    expect(continued).not.toContain("讨论故事开篇");

    const fresh = render([], [], { isRunning: false });
    expect(fresh).toContain("讨论故事开篇");
    expect(fresh).not.toContain("回看之前的稿件");

    const unknown = render([], [], { isRunning: false, workOverview: null });
    expect(unknown).not.toContain("讨论故事开篇");
    expect(unknown).toContain("梳理创作进度");
  });
});

describe("作者可见过程与正式回复", () => {
  it("仅将实际工具批次中的公开过程折叠，最终回复不折叠且历史仍保留原文", () => {
    const process = row("process", "正在核对旧稿");
    process.turnResult!.assistant_message.presentation = "process";
    const final = row("final", "这一章已经写好了");
    final.turnResult!.status = "completed";
    const live = render([process], []);
    expect(live).toContain("<details");
    expect(live).toContain("open=");
    expect(live).toContain("正在核对旧稿");
    const done = render([process, final], [], { isRunning: false, runtimeRunId: null });
    expect(done).toContain("创作过程");
    expect(done).toContain("正在核对旧稿");
    expect(done).not.toContain("open=");
    expect(done.indexOf("这一章已经写好了")).toBeGreaterThan(done.indexOf("</details>"));
  });
  it("只含内部失败回执的消息在执行中不产生空通知，正常回复仍保留", () => {
    const message = row("failure", "");
    message.turnResult!.work_decisions = [{ outcome: "unresolved", reason: "no_selection" }];
    const final = row("final", "我继续写");
    expect(render([message, final], [])).not.toContain("discussion-interaction-failure");
    expect(render([message, final], [])).toContain("我继续写");
    expect(render([message, final], [], { isRunning: false })).toContain(
      "discussion-interaction-failure",
    );
  });
});
