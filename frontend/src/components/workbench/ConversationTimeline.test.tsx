// Direct production timeline regression. No browser or desktop claim.
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { ConversationTimeline } from "./ConversationTimeline";
import type { ChatMessageFromTranscript } from "../../lib/sessions";
import type { AgentEventData } from "../../lib/socket";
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

function render(
  messages: ChatMessageFromTranscript[],
  events: AgentEventData[],
  running = true,
  readOnly = false,
) {
  return renderToStaticMarkup(
    <ConversationTimeline
      workTitle="合成作品"
      sessionId="session-1"
      aroundTurnId={null}
      readOnlySession={readOnly}
      factsReady={true}
      factsLoading={false}
      factsError={false}
      hasOlderPages={false}
      fetchingOlder={false}
      messages={messages}
      adoptionsByInteraction={new Map()}
      pendingActionKey={null}
      isRunning={running}
      runtimeRunId="run-1"
      runtimeEvents={events}
      latestActivity={undefined}
      compactionView={null}
      compactionExpanded={false}
      onToggleCompaction={() => {}}
      onReturnLatest={() => {}}
      onLoadOlder={() => {}}
      onSelectStarterPrompt={() => {}}
      onAdoption={() => {}}
    />,
  );
}

const count = (html: string) => (html.match(/唯一来源回复/g) ?? []).length;

describe("ConversationTimeline source handoff", () => {
  it("does not render a committed public reply again as a live preview", () => {
    expect(count(render([row("a")], [delta(1, "a"), committed(2, "a")]))).toBe(1);
  });

  it("preserves a different physical call even when the wording is identical", () => {
    expect(count(render([row("a")], [delta(1, "a"), committed(2, "a"), delta(3, "b")]))).toBe(2);
  });

  it("does not erase a successful reply while the terminal HTTP refresh is still pending", () => {
    const events = [delta(1, "a"), committed(2, "a"), event(3, "run_completed")];
    expect(count(render([], events, false))).toBe(1);
    expect(count(render([row("a")], events, false))).toBe(1);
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
    const cancelled = render([], [...events, event(6, "run_cancelled")], false);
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
    expect(render([], events, true, true)).not.toContain("第一行");
  });

  it("a structured question does not consume an independent public narrative from the same call", () => {
    const question = row("a", "请确定方向");
    question.turnResult!.assistant_message = { text: "请确定方向" };
    const html = render(
      [question],
      [delta(1, "a"), committed(2, "a"), event(3, "awaiting_author")],
      false,
    );
    expect(count(html)).toBe(1);
    expect(html.match(/请确定方向/g)).toHaveLength(1);
  });
});
