import { describe, it, expect, vi } from "vitest";
import type { Channel } from "phoenix";
import {
  agentCommandErrorReason,
  MessageDeliveryError,
  onAgentRuntime,
  sendMessage,
  sendSteerMessage,
  sendAgentCommand,
  sendAuthorAction,
  getToc,
  getWorkStats,
  exportWork,
} from "../socket";
import { WORKBENCH } from "../copy";
import { applyAgentRuntimeFrame, type AgentRuntimeView } from "../agentRunStateWire";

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

    const compactMock = mockChannel("ok", { received: true, operation_id: "compact-1" });
    const res = await sendAgentCommand(compactMock.channel, null, "compact", {
      work_id: "w1",
      session_id: "s1",
    });
    expect(res).toEqual({ received: true, operation_id: "compact-1" });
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

describe("创作控制的作者反馈", () => {
  it("补充要求已过时，不把内部版本号和错误码展示给作者", async () => {
    const { channel } = mockChannel("error", { reason: "goal_version_changed" });
    await expect(
      sendSteerMessage(channel, "run-1", "改得更紧凑", "work-1", "session-1", "turn-steer", 1),
    ).rejects.toSatisfy(
      (error: unknown) =>
        WORKBENCH.creationControlNotice(agentCommandErrorReason(error), "send") ===
        "这轮创作的要求已经变化，请根据最新讨论继续提出要求。",
    );
  });

  it("停止命令未确认送达时不声称创作已经停止或已经失败", async () => {
    const { channel } = mockChannel("timeout");
    await expect(sendAgentCommand(channel, "run-1", "cancel")).rejects.toSatisfy(
      (error: unknown) =>
        WORKBENCH.creationControlNotice(agentCommandErrorReason(error), "stop") ===
        "暂时无法确认本轮创作是否已经停止，请查看当前创作状态。",
    );
  });

  it("运行状态未知和实际没有创作是不同的事实", () => {
    const { channel, listeners } = mockChannel("ok");
    let view: AgentRuntimeView | null = null;
    onAgentRuntime(channel, (frame) => {
      view = applyAgentRuntimeFrame(view, frame);
    });
    expect(view).toBeNull();
    listeners.get("agent_runtime")?.({ kind: "snapshot", state: null, events: [] });
    expect(view).toEqual({ state: null, events: [] });
  });

  it("手动整理使用独立操作事实，只有终态才确认整理结果", () => {
    const state = {
      run_id: "compact-1",
      operation_kind: "compaction",
      state_sequence: 1,
      work_id: "w1",
      session_id: "s1",
      status: "running",
      phase: "compacting",
      runtime_live: true,
      operation_result: null,
    };
    const view = applyAgentRuntimeFrame(null, { kind: "snapshot", state, events: [] });
    expect(view).toEqual({ state, events: [] });
    const terminal = {
      ...state,
      state_sequence: 2,
      status: "completed",
      phase: "completed",
      runtime_live: false,
      operation_result: "no_change",
    };
    expect(applyAgentRuntimeFrame(view, { kind: "state", state: terminal })).toEqual({
      state: terminal,
      events: [],
    });
    expect(
      applyAgentRuntimeFrame(null, {
        kind: "snapshot",
        state: { ...state, operation_result: "unknown" },
        events: [],
      }),
    ).toBeNull();
  });

  it("同源快照、后续活动与终态进入同一个视图，下一轮替换旧活动", () => {
    const { channel, listeners, pushes } = mockChannel("ok");
    let view: AgentRuntimeView | null = null;
    onAgentRuntime(channel, (frame) => {
      view = applyAgentRuntimeFrame(view, frame);
    });
    const state = {
      run_id: "run-1",
      run_mode: "bounded",
      state_sequence: 2,
      work_id: "w1",
      session_id: "s1",
      status: "running",
      phase: "calling_model",
      runtime_live: true,
      goal: { text: "讨论开篇", version: 1 },
    };
    const started = {
      event_id: "e1",
      run_ref: "run-1",
      sequence: 1,
      event_type: "run_started",
      visibility: "author",
      summary: "开始讨论",
    };
    const progress = {
      event_id: "e2",
      run_ref: "run-1",
      sequence: 2,
      event_type: "provider_progress",
      visibility: "author",
      summary: "正在生成",
      payload: { delta: "开篇" },
    };
    listeners.get("agent_runtime")?.({ kind: "snapshot", state, events: [started] });
    listeners.get("agent_runtime")?.({ kind: "event", event: progress });
    const terminal = {
      ...state,
      state_sequence: 3,
      status: "completed",
      phase: "completed",
      runtime_live: false,
    };
    listeners.get("agent_runtime")?.({ kind: "state", state: terminal });
    expect(view).toMatchObject({ state: terminal, events: [started, progress] });
    expect(pushes).toEqual([]);
    const next = { ...state, run_id: "run-2", state_sequence: 1 };
    listeners.get("agent_runtime")?.({ kind: "snapshot", state: next, events: [] });
    expect(view).toEqual({ state: next, events: [] });
  });

  it("未能确认实时进度时不声称本轮已结束", () => {
    expect(WORKBENCH.creationControlNotice("control_timeout", "restore")).toBe(
      "暂时无法恢复创作进度，请重新打开当前会话查看。",
    );
  });

  it("本机保存失败时明确说明这条要求尚未发送", () => {
    const error = new MessageDeliveryError("storage", "internal storage error");
    expect(WORKBENCH.creationControlNotice(agentCommandErrorReason(error), "send")).toBe(
      "这条创作要求未能保存，尚未发送。请确认工作台能够正常保存记录后再试。",
    );
  });
});
