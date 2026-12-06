/* eslint-disable @typescript-eslint/no-floating-promises, @typescript-eslint/unbound-method */

import { beforeEach, afterEach, describe, expect, it, vi } from "vitest";
import type { Channel, Push } from "phoenix";
import {
  UserMessageSubmissionSchema,
  type UserMessageSubmission,
} from "../../generated/foundation/user_message_submission";

const tauriOutboxState = vi.hoisted(() => ({
  store: new Map<string, string>(),
  failSave: false,
}));

function immutableSubmission(message: UserMessageSubmission): string {
  const payload = UserMessageSubmissionSchema.parse(message);
  delete payload.delivery_status;
  delete payload.rejection_reason;
  return JSON.stringify(payload);
}

vi.mock("@tauri-apps/api/core", () => ({
  invoke: vi.fn((command: string, args?: Record<string, unknown>) => {
    if (command === "save_user_message") {
      if (tauriOutboxState.failSave) {
        return Promise.reject(new Error("disk full"));
      }
      const message = UserMessageSubmissionSchema.parse(args?.message);
      const key = `${message.work_id}.${message.session_id}.${message.turn_id}`;
      const existing = tauriOutboxState.store.get(key);
      if (
        existing &&
        immutableSubmission(UserMessageSubmissionSchema.parse(JSON.parse(existing))) !==
          immutableSubmission(message)
      ) {
        return Promise.reject(new Error("message identity conflict"));
      }
      if (!existing || message.delivery_status === "rejected") {
        tauriOutboxState.store.set(key, JSON.stringify(message));
      }
      return Promise.resolve();
    }
    if (command === "list_user_messages") {
      const prefix = `${String(args?.workId)}.${String(args?.sessionId)}.`;
      const entries: unknown[] = [];
      for (const [key, value] of tauriOutboxState.store.entries()) {
        if (key.startsWith(prefix)) entries.push(JSON.parse(value));
      }
      return Promise.resolve(entries);
    }
    if (command === "remove_user_message") {
      const key = `${String(args?.workId)}.${String(args?.sessionId)}.${String(args?.turnId)}`;
      tauriOutboxState.store.delete(key);
      return Promise.resolve();
    }
    return Promise.reject(new Error(`unexpected command: ${command}`));
  }),
}));

import {
  createSocket,
  joinWorkspace,
  sendMessage,
  getReviewReport,
  sendSteerMessage,
  pendingUserMessages,
  saveUserMessage,
  transmitUserMessage,
  submissionIsSettled,
  sendAuthorAction,
  sendAgentCommand,
  onAgentEvent,
  onActionResult,
  fetchAgentEventsSince,
  onAgentRunState,
  getToc,
  getChapterContent,
  getCharacters,
  getForeshadowing,
  getRules,
  getWorkProfile,
  getWorkStats,
  exportWork,
  LLM_TURN_TIMEOUT_MS,
} from "../socket";

// 注：完整的 connect / ping-pong 端到端验证依赖 Phoenix server 在跑（mix phx.server）+
// 浏览器 WebSocket。本文件只覆盖 helper 的纯逻辑（socket / channel 对象构造），
// 端到端步骤记录在 tasks 决策日志的 manual verification 段。

// Mock Push object that Phoenix Channel.push returns
function mockPush(): Push {
  return {
    receive: vi.fn(() => mockPush()),
  } as unknown as Push;
}

function mockChannel(): Channel {
  return {
    push: vi.fn((_event: string, _payload: Record<string, unknown>) => mockPush()),
    on: vi.fn(() => 42),
    off: vi.fn(),
    topic: "workspace:lobby",
  } as unknown as Channel;
}

describe("createSocket", () => {
  it("默认 endpoint 为同源 /socket", () => {
    const socket = createSocket();
    expect(socket.endPointURL()).toContain("/socket");
  });

  it("覆盖 endpoint", () => {
    const socket = createSocket({ endpoint: "wss://example.com/socket" });
    expect(socket.endPointURL()).toContain("wss://example.com/socket");
  });
});

describe("joinWorkspace", () => {
  it("创建 channel 但不立即连接", () => {
    const socket = createSocket();
    const channel = joinWorkspace(socket, "workspace:lobby");
    expect(channel.topic).toBe("workspace:lobby");
  });

  it("默认 topic = workspace:lobby", () => {
    const socket = createSocket();
    const channel = joinWorkspace(socket);
    expect(channel.topic).toBe("workspace:lobby");
  });
});

it("读取原会话的多个修订回执，最后一项裁决后报告为空仍可重开", async () => {
  const receipts = ["修订设定", "修订正文"].map((signal, index) => ({
    receipt_id: "receipt-" + index,
    report_id: "report-a",
    finding_index: index,
    disposition: index === 0 ? "revise_design" : "revise_prose",
    signal,
  }));
  const view = { report: null, revision_follow_ups: receipts };
  const channel = mockChannel();
  vi.mocked(channel.push).mockReturnValue({
    receive(event: string, callback: (payload: unknown) => void) {
      if (event === "ok") callback(view);
      return this;
    },
  } as unknown as Push);
  await expect(getReviewReport(channel, "work-a", "session-a")).resolves.toEqual(view);
  expect(channel.push).toHaveBeenCalledWith("get_review_report", {
    work_id: "work-a",
    session_id: "session-a",
  });
});

describe("sendMessage", () => {
  beforeEach(() => {
    tauriOutboxState.store = new Map();
    tauriOutboxState.failSave = false;
  });
  afterEach(() => vi.unstubAllGlobals());

  it("先持久原文，再把稳定身份与参数发上 wire", async () => {
    const ch = mockChannel();
    void sendMessage(ch, "  原文\n第二行  ", "work-123", "session-123", null, "message-1");
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalled());
    const [saved] = await pendingUserMessages("work-123", "session-123");
    expect(saved.text).toBe("  原文\n第二行  ");
    expect(ch.push).toHaveBeenCalledWith("user_message", saved, LLM_TURN_TIMEOUT_MS);
    expect(saved.turn_id).toBe("message-1");
    expect(saved.run_mode).toBe("bounded");
    expect(saved).not.toHaveProperty("generate_micro_plan");
    expect(saved.finding_receipt_ref).toBeUndefined();
  });

  it("显式恢复选择与原话同一持久提交，重传不丢失且不可换模式", async () => {
    const ch = mockChannel();
    const text = "  请讨论持久运行，不自动执行。 ";
    void sendMessage(
      ch,
      text,
      "work-a",
      "session-a",
      null,
      "mode-message",
      { max_steps: 1 },
      undefined,
      undefined,
      undefined,
      "durable",
    );
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(1));
    const [saved] = await pendingUserMessages("work-a", "session-a");
    expect(saved).toMatchObject({ text, run_mode: "durable", author_limits: { max_steps: 1 } });
    expect(await pendingUserMessages("work-a", "session-b")).toEqual([]);
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("user_message", saved, LLM_TURN_TIMEOUT_MS);
    await expect(saveUserMessage({ ...saved, run_mode: "bounded" })).rejects.toMatchObject({
      kind: "storage",
    });
    await expect(
      saveUserMessage({ ...saved, author_limits: { max_steps: 2 } }),
    ).rejects.toMatchObject({ kind: "storage" });
    await expect(saveUserMessage({ ...saved, author_limits: undefined })).rejects.toMatchObject({
      kind: "storage",
    });
  });

  it("作者改写的字节与裁决来源一起保存和重传，作用域仍为原会话", async () => {
    const ch = mockChannel();
    const receipt = "44444444-4444-4444-8444-444444444444";
    const edited = "  保留我的修订\n及空白  ";
    void sendMessage(
      ch,
      edited,
      "work-a",
      "session-a",
      null,
      "message-revision",
      null,
      undefined,
      receipt,
    );
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(1));
    const [saved] = await pendingUserMessages("work-a", "session-a");
    expect(saved).toMatchObject({
      text: edited,
      finding_receipt_ref: receipt,
    });
    expect(saved.draft_chapter_ref).toBeUndefined();
    expect(await pendingUserMessages("work-a", "session-b")).toEqual([]);
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("user_message", saved, LLM_TURN_TIMEOUT_MS);
  });

  it("章节卡片的作者目标随原文入 outbox，重传不丢失", async () => {
    const ch = mockChannel();
    const ref = "chapter:44444444-4444-4444-8444-444444444444";
    void sendMessage(ch, "生成正文草稿", "work-123", "session-123", null, "draft-1", null, ref);
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(1));
    const [saved] = await pendingUserMessages("work-123", "session-123");
    expect(saved.draft_chapter_ref).toBe(ref);
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("user_message", saved, LLM_TURN_TIMEOUT_MS);
  });

  it("下一卷实际范围随作者编辑原话持久投递，重传不得替换", async () => {
    const ch = mockChannel();
    const range = {
      next_seq: 3,
      current_volume_seq: 2,
      current_volume_title: "第二卷",
      next_chapter_seq: 13,
      existing_volume_count: 2,
      existing_chapter_count: 12,
    };
    const text = "  我的第三卷构思\n原话保留  ";
    void sendMessage(
      ch,
      text,
      "work-a",
      "session-a",
      null,
      "volume-msg",
      null,
      undefined,
      undefined,
      range,
    );
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(1));
    const [saved] = await pendingUserMessages("work-a", "session-a");
    expect(saved).toMatchObject({ text, volume_scope: range });
    expect(await pendingUserMessages("work-a", "session-b")).toEqual([]);
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("user_message", saved, LLM_TURN_TIMEOUT_MS);
    await expect(
      saveUserMessage({ ...saved, volume_scope: { ...range, next_seq: 4 } }),
    ).rejects.toMatchObject({ kind: "storage" });
  });

  it("候选继续的引用原样保存，刷新/重传复用身份，作者新发送另建身份", async () => {
    const ch = mockChannel();
    const candidate = {
      source_turn_ref: "turn-1",
      candidate_set_ref: "candidate_set:turn-1",
      candidate_ref: "dir-1",
    };
    void sendMessage(ch, "继续", "work-123", "session-123", candidate);
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(1));
    const [saved] = await pendingUserMessages("work-123", "session-123");
    expect(saved.candidate_selection).toEqual(candidate);
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("user_message", saved, LLM_TURN_TIMEOUT_MS);
    void sendMessage(ch, "继续", "work-123", "session-123", candidate);
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(3));
    expect(
      new Set((await pendingUserMessages("work-123", "session-123")).map((entry) => entry.turn_id))
        .size,
    ).toBe(2);
  });

  it("引导命令与原运行绑定，重传不换消息身份", async () => {
    const ch = mockChannel();
    void sendSteerMessage(
      ch,
      "run-existing",
      "增加心理描写",
      "work-a",
      "session-a",
      "steer-message-1",
      3,
    );
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(1));
    const [saved] = await pendingUserMessages("work-a", "session-a");
    expect(saved.command).toBe("steer");
    expect(saved.run_id).toBe("run-existing");
    expect(saved.expected_goal_version).toBe(3);
    expect(ch.push).toHaveBeenNthCalledWith(1, "agent_command", saved, undefined);
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("agent_command", saved, undefined);
  });

  it("问题回复沿 author_action 投递，刷新重传保留问题、原话与 submission 身份", async () => {
    const ch = mockChannel();
    const action = {
      action_id: "answer:1",
      action_type: "author_choice" as const,
      source_turn_ref: "turn:question",
      target_ref: "run:question",
      idempotency_key: "idem:answer",
      payload: {
        submission_id: "question-message-1",
        question_ref: "q:1",
        expected_goal_version: 3,
        text: "  保留悬念\n不改开头  ",
      },
    };
    await saveUserMessage({
      turn_id: "question-message-1",
      work_id: "work-a",
      session_id: "session-a",
      text: action.payload.text,
      command: "author_choice",
      run_id: "run:question",
      author_action: action,
      created_at: "2026-10-24T00:00:00Z",
    });
    const [saved] = await pendingUserMessages("work-a", "session-a");
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("author_action", { action }, LLM_TURN_TIMEOUT_MS);
    void transmitUserMessage(ch, saved);
    expect(ch.push).toHaveBeenLastCalledWith("author_action", { action }, LLM_TURN_TIMEOUT_MS);
    await expect(
      saveUserMessage({
        ...saved,
        author_action: { ...action, payload: { ...action.payload, text: "改写" } },
      }),
    ).rejects.toMatchObject({ kind: "storage" });
  });

  it("本机保存失败或身份冲突不发送；待投递按作品和会话隔离", async () => {
    const ch = mockChannel();
    void sendMessage(ch, "原文", "work-a", "session-a", null, "message-a");
    await vi.waitFor(() => expect(ch.push).toHaveBeenCalledTimes(1));
    const [saved] = await pendingUserMessages("work-a", "session-a");
    await expect(saveUserMessage({ ...saved, text: "覆盖" })).rejects.toMatchObject({
      kind: "storage",
    });
    expect(await pendingUserMessages("work-b", "session-a")).toEqual([]);
    expect(await pendingUserMessages("work-a", "session-b")).toEqual([]);
    tauriOutboxState.failSave = true;
    await expect(sendMessage(ch, "保留", "work-a", "session-a")).rejects.toMatchObject({
      kind: "storage",
    });
    expect(ch.push).toHaveBeenCalledTimes(1);
  });

  it("明确拒绝仍保留原文，但不再自动投递", async () => {
    const callbacks = new Map<string, (arg?: unknown) => void>();
    const push = {
      receive(event: string, fn: (arg?: unknown) => void) {
        callbacks.set(event, fn);
        return this;
      },
    };
    const ch = { push: vi.fn(() => push) } as unknown as Channel;
    const receipt = "33333333-3333-4333-8333-333333333333";
    const result = sendMessage(
      ch,
      "未被接受的原文",
      "work-a",
      "session-a",
      null,
      "message-rejected",
      null,
      undefined,
      receipt,
    );
    const rejected = expect(result).rejects.toMatchObject({ kind: "rejected" });
    await vi.waitFor(() => expect(callbacks.has("error")).toBe(true));
    callbacks.get("error")!({ reason: "finding_revision_source_unavailable" });
    await rejected;
    const [saved] = await pendingUserMessages("work-a", "session-a");
    expect(saved.text).toBe("未被接受的原文");
    expect(saved.finding_receipt_ref).toBe(receipt);
    expect(saved.rejection_reason).toBe("finding_revision_source_unavailable");
    expect(saved.delivery_status).toBe("rejected");
    await expect(transmitUserMessage(ch, saved)).rejects.toMatchObject({ kind: "rejected" });
    expect(ch.push).toHaveBeenCalledTimes(1);
  });

  it("回执丢失保留原身份；完成/失败/失活回执可收束，运行中不收束", async () => {
    const callbacks = new Map<string, (arg?: unknown) => void>();
    const push = {
      receive(event: string, fn: (arg?: unknown) => void) {
        callbacks.set(event, fn);
        return this;
      },
    };
    const ch = { push: vi.fn(() => push) } as unknown as Channel;
    const result = sendMessage(ch, "原文", "work-a", "session-a", null, "message-a");
    const rejected = expect(result).rejects.toMatchObject({ kind: "transport" });
    await vi.waitFor(() => expect(callbacks.has("timeout")).toBe(true));
    callbacks.get("timeout")!();
    await rejected;
    const [saved] = await pendingUserMessages("work-a", "session-a");
    const retry = transmitUserMessage(ch, saved);
    callbacks.get("ok")!({
      received: true,
      turn_id: "message-a",
      runtime_live: false,
      agent_run_state: { status: "failed" },
    });
    expect((await retry).agent_run_state?.status).toBe("failed");
    await vi.waitFor(() => expect(tauriOutboxState.store.size).toBe(0));
    expect(submissionIsSettled({ received: true, runtime_live: true })).toBe(false);
    expect(submissionIsSettled({ received: true, runtime_live: false })).toBe(true);
  });
});

describe("sendAuthorAction", () => {
  it("pushes author_action with source turn and action identity", () => {
    const ch = mockChannel();
    sendAuthorAction(ch, {
      source_turn_ref: "turn-1",
      action_id: "act-confirm",
      action_type: "confirm_before_execute",
      target_ref: "target-1",
      behavior_ref: "bh-1",
      idempotency_key: "ik-1",
    });
    expect(ch.push).toHaveBeenCalledWith(
      "author_action",
      {
        action: {
          source_turn_ref: "turn-1",
          action_id: "act-confirm",
          action_type: "confirm_before_execute",
          target_ref: "target-1",
          behavior_ref: "bh-1",
          idempotency_key: "ik-1",
        },
      },
      LLM_TURN_TIMEOUT_MS,
    );
  });

  it("resolves with duplicate flag passthrough on idempotent ok reply", async () => {
    const okPush = {
      receive: vi.fn(function (this: Push, event: string, cb: (r: unknown) => void) {
        if (event === "ok") cb({ received: true, action_status: "accepted", duplicate: true });
        return okPush;
      }),
    } as unknown as Push;
    const ch = {
      push: vi.fn(() => okPush),
      topic: "workspace:lobby",
    } as unknown as Channel;

    const result = await sendAuthorAction(ch, {
      source_turn_ref: "turn-1",
      action_id: "act-confirm",
      action_type: "confirm_before_execute",
      target_ref: "target-1",
      idempotency_key: "ik-dup",
    });

    expect(result.duplicate).toBe(true);
  });
});

describe("agent run socket helpers", () => {
  it("registers agent event and state listeners", () => {
    const ch = mockChannel();
    const eventCallback = vi.fn();
    const stateCallback = vi.fn();

    onAgentEvent(ch, eventCallback);
    onAgentRunState(ch, stateCallback);

    expect(ch.on).toHaveBeenCalledWith("agent_event", expect.any(Function));
    expect(ch.on).toHaveBeenCalledWith("agent_run_state", expect.any(Function));
  });

  it("registers action_result listener and forwards receipt", () => {
    const ch = mockChannel();
    const callback = vi.fn();

    onActionResult(ch, callback);

    expect(ch.on).toHaveBeenCalledWith("action_result", expect.any(Function));
    const handler = (
      ch.on as unknown as { mock: { calls: [string, (p: unknown) => void][] } }
    ).mock.calls.find(([event]) => event === "action_result")?.[1];
    handler?.({ received: true, action_status: "accepted" });
    expect(callback).toHaveBeenCalledWith({ received: true, action_status: "accepted" });
  });

  it("fetches agent events since a sequence for gap recovery", async () => {
    const ch = mockChannel();
    const events = [
      { event_id: "e2", run_ref: "run-1", event_type: "provider_progress", sequence: 2 },
    ];
    const push = {
      receive(event: string, fn: (arg?: unknown) => void) {
        if (event === "ok") fn({ events });
        return this;
      },
    };
    (ch.push as unknown as { mockImplementation: (fn: unknown) => void }).mockImplementation(
      () => push,
    );

    await expect(fetchAgentEventsSince(ch, "run-1", 1)).resolves.toEqual(events);
    expect(ch.push).toHaveBeenCalledWith("agent_events_since", {
      run_id: "run-1",
      since_sequence: 1,
    });
  });

  it("pushes agent_command with run id and command", () => {
    const ch = mockChannel();

    sendAgentCommand(ch, "run-1", "cancel");

    expect(ch.push).toHaveBeenCalledWith("agent_command", {
      run_id: "run-1",
      command: "cancel",
    });
  });
});

describe("getToc", () => {
  it("pushes get_toc with work_id", () => {
    const ch = mockChannel();
    getToc(ch, "work-1");
    expect(ch.push).toHaveBeenCalledWith("get_toc", { work_id: "work-1" });
  });
});

describe("getChapterContent", () => {
  it("pushes get_chapter_content with chapter_id", () => {
    const ch = mockChannel();
    getChapterContent(ch, "chapter-1");
    expect(ch.push).toHaveBeenCalledWith("get_chapter_content", { chapter_id: "chapter-1" });
  });
});

describe("getCharacters", () => {
  it("pushes get_characters with work_id", () => {
    const ch = mockChannel();
    getCharacters(ch, "work-2");
    expect(ch.push).toHaveBeenCalledWith("get_characters", { work_id: "work-2" });
  });
});

describe("getForeshadowing", () => {
  it("pushes get_foreshadowing with work_id", () => {
    const ch = mockChannel();
    getForeshadowing(ch, "work-2");
    expect(ch.push).toHaveBeenCalledWith("get_foreshadowing", { work_id: "work-2" });
  });
});

describe("getRules", () => {
  it("pushes get_rules with work_id", () => {
    const ch = mockChannel();
    getRules(ch, "work-2");
    expect(ch.push).toHaveBeenCalledWith("get_rules", { work_id: "work-2" });
  });
});

describe("getWorkProfile", () => {
  it("pushes get_work_profile with work_id", () => {
    const ch = mockChannel();
    getWorkProfile(ch, "work-profile-1");
    expect(ch.push).toHaveBeenCalledWith("get_work_profile", { work_id: "work-profile-1" });
  });
});

describe("getWorkStats", () => {
  it("pushes get_work_stats with work_id", () => {
    const ch = mockChannel();
    getWorkStats(ch, "work-3");
    expect(ch.push).toHaveBeenCalledWith("get_work_stats", { work_id: "work-3" });
  });
});

describe("exportWork", () => {
  it("pushes export_work with work_id only when no directory is provided", () => {
    const ch = mockChannel();
    exportWork(ch, "work-1");
    expect(ch.push).toHaveBeenCalledWith("export_work", { work_id: "work-1" });
  });

  it("pushes export_work with work_id and export_dir when directory is provided", () => {
    const ch = mockChannel();
    exportWork(ch, "work-1", { exportDir: "/tmp/exports" });
    expect(ch.push).toHaveBeenCalledWith("export_work", {
      work_id: "work-1",
      export_dir: "/tmp/exports",
    });
  });

  it("delivers progress updates from task_state events", async () => {
    const onProgress = vi.fn();
    const listeners = new Map<string, Array<(payload: unknown) => void>>();

    const ch = {
      push: vi.fn(() => ({
        receive: vi.fn(function (this: unknown, event: string, cb: (r: unknown) => void) {
          if (event === "ok") {
            // 模拟 task_state 先到达，ok 回复后到。
            const taskStates = [
              {
                task_id: "t1",
                task_type: "export_work",
                phase: "RUNNING",
                progress: 10,
                step: "准备",
              },
              {
                task_id: "t1",
                task_type: "export_work",
                phase: "CHECKPOINT",
                progress: 50,
                step: "导出中",
              },
            ];
            setTimeout(() => {
              for (const state of taskStates) {
                listeners.get("task_state")?.forEach((handler) => handler(state));
              }
              cb({ path: "/tmp/export.md", format: "markdown" });
            }, 0);
          }
          return this;
        }),
      })),
      on: vi.fn((event: string, handler: (payload: unknown) => void) => {
        const existing = listeners.get(event) ?? [];
        listeners.set(event, [...existing, handler]);
        return 42;
      }),
      off: vi.fn(),
    } as unknown as import("phoenix").Channel;

    const result = await exportWork(ch, "work-1", { onProgress });

    expect(onProgress).toHaveBeenCalledWith({ phase: "RUNNING", progress: 10, step: "准备" });
    expect(onProgress).toHaveBeenCalledWith({ phase: "CHECKPOINT", progress: 50, step: "导出中" });
    expect(result.path).toBe("/tmp/export.md");
    expect(ch.off).toHaveBeenCalledWith("task_state", 42);
  });

  it("ignores task_state events from other task types", async () => {
    const onProgress = vi.fn();
    const listeners = new Map<string, Array<(payload: unknown) => void>>();

    const ch = {
      push: vi.fn(() => ({
        receive: vi.fn(function (this: unknown, event: string, cb: (r: unknown) => void) {
          if (event === "ok") {
            setTimeout(() => {
              listeners.get("task_state")?.forEach((handler) =>
                handler({
                  task_id: "t1",
                  task_type: "world_building",
                  phase: "RUNNING",
                  progress: 10,
                }),
              );
              cb({ path: "/tmp/export.md", format: "markdown" });
            }, 0);
          }
          return this;
        }),
      })),
      on: vi.fn((event: string, handler: (payload: unknown) => void) => {
        const existing = listeners.get(event) ?? [];
        listeners.set(event, [...existing, handler]);
        return 7;
      }),
      off: vi.fn(),
    } as unknown as import("phoenix").Channel;

    await exportWork(ch, "work-1", { onProgress });
    expect(onProgress).not.toHaveBeenCalled();
  });
});
