import { describe, it, expect, vi } from "vitest";
import type { Channel } from "phoenix";
import {
  sendMessage,
  sendSteerMessage,
  sendAgentCommand,
  sendAuthorAction,
  getToc,
  getWorkStats,
  exportWork,
} from "../socket";

function mockChannel(replyStatus: "ok" | "error" | "timeout", replyPayload: unknown = {}) {
  const listeners = new Map<string, (payload: unknown) => void>();
  const pushes: Array<{ event: string; payload: unknown }> = [];
  const channel = {
    push: vi.fn((event: string, payload: unknown) => {
      pushes.push({ event, payload });
      const chain = {
        receive: (status: string, cb: (res: unknown) => void) => {
          if (status === replyStatus) cb(replyPayload);
          return chain;
        },
      };
      return chain;
    }),
    on: vi.fn((event: string, cb: (payload: unknown) => void) => {
      listeners.set(event, cb);
      return 1;
    }),
    off: vi.fn(),
  } as unknown as Channel;
  return { channel, pushes, listeners };
}

describe("socket client", () => {
  it("sendMessage pushes user_message with work_id, session_id, and turn_id", async () => {
    const { channel, pushes } = mockChannel("ok", {
      received: true,
      turn_id: "turn-1",
      run_id: "run-1",
      runtime_live: true,
    });

    const res = await sendMessage(channel, "写第一章", "work-1", "session-1", "turn-1");
    expect(res.received).toBe(true);
    expect(res.turn_id).toBe("turn-1");
    expect(pushes[0].event).toBe("user_message");
    expect(pushes[0].payload).toMatchObject({
      text: "写第一章",
      work_id: "work-1",
      session_id: "session-1",
      turn_id: "turn-1",
    });
  });

  it("sendSteerMessage pushes agent_command with steer command", async () => {
    const { channel, pushes } = mockChannel("ok", {
      received: true,
      turn_id: "turn-steer",
      run_id: "run-1",
    });

    const res = await sendSteerMessage(
      channel,
      "run-1",
      "改得更紧凑",
      "work-1",
      "session-1",
      "turn-steer",
      1,
    );
    expect(res.received).toBe(true);
    expect(pushes[0].event).toBe("agent_command");
    expect(pushes[0].payload).toMatchObject({ command: "steer", run_id: "run-1" });
  });

  it("sendAgentCommand supports cancel and compact", async () => {
    const { channel, pushes } = mockChannel("ok", { received: true, command: "cancel" });
    await sendAgentCommand(channel, "run-1", "cancel");
    expect(pushes[0]).toEqual({
      event: "agent_command",
      payload: { run_id: "run-1", command: "cancel" },
    });

    const compactMock = mockChannel("ok", { received: true, compacted: true });
    const res = await sendAgentCommand(compactMock.channel, null, "compact", {
      work_id: "w1",
      session_id: "s1",
    });
    expect(res.compacted).toBe(true);
  });

  it("sendAuthorAction wraps payload under action key", async () => {
    const { channel, pushes } = mockChannel("ok", {
      received: true,
      action_status: "adopted",
    });

    const res = await sendAuthorAction(channel, {
      source_turn_ref: "turn-1",
      action_id: "accept:art-1",
      action_type: "accept",
      target_ref: "art-1",
    });
    expect(res.action_status).toBe("adopted");
    expect(pushes[0].event).toBe("author_action");
  });

  it("getToc, getWorkStats, and exportWork resolve channel replies", async () => {
    const tocMock = mockChannel("ok", { work_id: "w1", total_word_count: 100, volumes: [] });
    expect((await getToc(tocMock.channel, "w1")).total_word_count).toBe(100);

    const statsMock = mockChannel("ok", {
      words_total: 100,
      words_today: 100,
      volumes: 1,
      chapters: 1,
      drafts_total: 1,
      drafts_accepted: 1,
      characters: 2,
      memory_items: 1,
    });
    expect((await getWorkStats(statsMock.channel, "w1")).chapters).toBe(1);

    const expMock = mockChannel("ok", {
      path: "/tmp/book.md",
      format: "markdown",
      work_title: "测试",
      chapter_count: 1,
      total_word_count: 100,
      exported_at: "2026-12-06T00:00:00Z",
    });
    expect((await exportWork(expMock.channel, "w1")).path).toBe("/tmp/book.md");
  });
});
