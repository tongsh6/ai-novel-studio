import { describe, it, expect, vi } from "vitest";
import type { Channel } from "phoenix";
import {
  agentCommandErrorReason,
  MessageDeliveryError,
  onAgentRuntime,
  sendMessage,
  sendSteerMessage,
  sendQuestionReply,
  checkSubmission,
  sendAgentCommand,
  sendStructureCorrection,
  getToc,
  getCharacters,
  getChapterContent,
  getCandidateMaterials,
  getWorkStats,
  exportWork,
} from "../socket";
import { WORKBENCH } from "../copy";
import { AgentRunStateSchema } from "../schemas";
import {
  applyAgentRuntimeFrame,
  currentCreationTarget,
  type AgentRuntimeView,
} from "../agentRunStateWire";
function mockChannel(replyStatus: "ok" | "error" | "timeout", replyPayload: unknown = {}) {
  const listeners = new Map<string, (payload: unknown) => void>();
  const pushes: Array<{ event: string; payload: unknown }> = [];
  const channel = {
    state: "joined",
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
  it("重连只查原投递，其他消息的回执不能结清它", async () => {
    const message = {
      work_id: "w",
      session_id: "s",
      turn_id: "t",
      created_at: "now",
      text: "讨论结尾",
    };
    const { channel, pushes } = mockChannel("ok", { turn_id: "other", action_status: "received" });
    await expect(checkSubmission(channel, message)).rejects.toThrow();
    expect(pushes).toEqual([{ event: "get_submission_receipt", payload: message }]);
    const saved = mockChannel("ok", { turn_id: "t", action_status: "saved" });
    await expect(checkSubmission(saved.channel, message)).resolves.toMatchObject({
      action_status: "saved",
    });
  });
  it("重开只通知本会话已核实的主输入，未确认、拒绝和题内回答不清主输入", async () => {
    const base = { work_id: "w", session_id: "s", created_at: "now", text: "讨论结尾" };
    const entries = [
      { ...base, turn_id: "main" },
      { ...base, turn_id: "supplement", command: "steer", run_id: "run" },
      { ...base, turn_id: "answer", command: "author_choice" },
      { ...base, turn_id: "unknown" },
      { ...base, turn_id: "rejected", delivery_status: "rejected" },
      { ...base, turn_id: "other", session_id: "other" },
    ];
    const removed: string[] = [];
    const received: string[] = [];
    const invoke = (cmd: string, args: { turnId: string }) => {
      if (cmd === "list_user_messages") return entries;
      if (cmd === "remove_user_message") removed.push(args.turnId);
    };
    vi.resetModules();
    vi.doMock("../env", () => ({ isTauri: true, wsBaseUrl: "ws://localhost" }));
    vi.doMock("@tauri-apps/api/core", () => ({ invoke }));
    try {
      const { reconcileOutbox } = await import("../socket");
      const { channel } = mockChannel("ok");
      channel.push = (event, payload) => {
        const { turn_id } = payload as { turn_id: string };
        const reply = {
          turn_id: turn_id === "unknown" ? "other" : turn_id,
          action_status: "received",
        };
        return mockChannel("ok", reply).channel.push(event, payload);
      };
      const done = await reconcileOutbox(channel, "w", "s", (id) => received.push(id));
      expect(done).toBe(false);
      expect(received).toEqual(["main", "supplement"]);
      expect(removed).toEqual(["main", "supplement", "answer"]);
    } finally {
      vi.doUnmock("../env");
      vi.doUnmock("@tauri-apps/api/core");
      vi.resetModules();
    }
  });
  it("重开后只有作者再次按原操作，才用原提交重试未送达的手改；改稿后另发", async () => {
    const action = (id: string, body: string) => ({
      source_turn_ref: "source",
      action_id: "confirm",
      target_ref: "question:q",
      action_type: "author_choice" as const,
      idempotency_key: "confirm",
      payload: {
        question_ref: "question:q",
        submission_id: id,
        text: "采用",
        run_id: "run",
        expected_goal_version: 1,
        content_edit: {
          artifact_ref: "artifact:one",
          source_turn_ref: "source",
          edited_content: body,
        },
      },
    });
    const original = {
      work_id: "w",
      session_id: "s",
      turn_id: "old",
      text: "采用",
      command: "author_choice",
      run_id: "run",
      expected_goal_version: 1,
      created_at: "before",
      author_action: action("old", "纸船朝着来路。"),
    };
    const submitted: unknown[] = [];
    const stored: unknown[] = [];
    const invoke = (cmd: string, args: { message: unknown }) => {
      if (cmd === "list_user_messages") return [original];
      if (cmd === "save_user_message") stored.push(args.message);
    };
    vi.resetModules();
    vi.doMock("../env", () => ({ isTauri: true, wsBaseUrl: "ws://localhost" }));
    vi.doMock("@tauri-apps/api/core", () => ({ invoke }));
    try {
      const { sendQuestionReply } = await import("../socket");
      const { channel } = mockChannel("ok");
      channel.push = (event, payload) => {
        submitted.push([event, payload]);
        const reply =
          event === "get_submission_receipt"
            ? mockChannel("error", { reason: "not_found" })
            : mockChannel("ok", {
                received: true,
                turn_id: (payload as { action: ReturnType<typeof action> }).action.payload
                  .submission_id,
              });
        return reply.channel.push(event, payload);
      };
      await sendQuestionReply(channel, "w", "s", "new", "采用", action("new", "纸船朝着来路。"));
      expect(submitted).toEqual([
        ["get_submission_receipt", original],
        ["author_action", { action: original.author_action }],
      ]);
      expect(stored).toHaveLength(0);
      const changed = action("changed", "纸船朝着车门。");
      await sendQuestionReply(channel, "w", "s", "changed", "采用", changed);
      expect(submitted.at(-1)).toEqual(["author_action", { action: changed }]);
      expect(stored).toEqual([
        expect.objectContaining({ turn_id: "changed", author_action: changed }),
      ]);
    } finally {
      vi.doUnmock("../env");
      vi.doUnmock("@tauri-apps/api/core");
      vi.resetModules();
    }
  });

  it("主输入原样重试先查回执，超时不重派，已收仅清原投递，重新输入的同文用新编号", async () => {
    const pending = {
      work_id: "w",
      session_id: "s",
      turn_id: "first",
      created_at: "then",
      text: "车票呢？",
    };
    const invoke = vi.fn((cmd: string) => (cmd === "list_user_messages" ? [pending] : undefined));
    vi.resetModules();
    vi.doMock("../env", () => ({ isTauri: true, wsBaseUrl: "ws://localhost" }));
    vi.doMock("@tauri-apps/api/core", () => ({ invoke }));
    try {
      const { sendMessage } = await import("../socket");
      const submitting = vi.fn();
      const draft = { submittedTurnId: pending.turn_id, submitting };
      const lost = mockChannel("timeout");
      await expect(
        sendMessage(lost.channel, pending.text, "w", "s", "retry", undefined, draft),
      ).rejects.toMatchObject({ reason: "timeout" });
      expect(lost.pushes).toEqual([{ event: "get_submission_receipt", payload: pending }]);
      expect(invoke.mock.calls.map(([cmd]) => cmd)).toEqual(["list_user_messages"]);
      const late = mockChannel("ok", { turn_id: "first", action_status: "received" });
      const result = await sendMessage(
        late.channel,
        pending.text,
        "w",
        "s",
        "retry",
        undefined,
        draft,
      );
      expect(late.pushes).toEqual(lost.pushes);
      expect(result.turn_id).toBe("first");
      expect(invoke).toHaveBeenCalledWith("remove_user_message", {
        workId: "w",
        sessionId: "s",
        turnId: "first",
      });
      expect(submitting).not.toHaveBeenCalled();

      const fresh = mockChannel("ok", { received: true, turn_id: "second" });
      await sendMessage(fresh.channel, pending.text, "w", "s", "second", undefined, { submitting });
      expect(submitting).toHaveBeenCalledWith("second");
      expect(fresh.pushes[0]).toMatchObject({
        event: "user_message",
        payload: { turn_id: "second" },
      });
    } finally {
      vi.doUnmock("../env");
      vi.doUnmock("@tauri-apps/api/core");
      vi.resetModules();
    }
  });

  it("reads only the requested candidate material and rejects mismatched responses", async () => {
    const reply = {
      work_id: "work-1",
      artifact_id: "art-1",
      evidence: [
        {
          available: true,
          kind: "chapter",
          recorded_at: "2026-12-10T05:30:22.013901Z",
          label: "第二章",
          read_status: "partial",
          coverage: { offset: 0, returned: 5, total: 20 },
          text: "原文片段",
          chapter_context: "摘要",
        },
        {
          available: true,
          kind: "chapter",
          recorded_at: "2026-12-12T12:50:02.742905Z",
          label: "第二章",
          read_status: "ok",
          coverage: { offset: 0, returned: 20, total: 20 },
          text: "原文片段与后来补全的内容",
          chapter_context: "《第二章》",
        },
      ],
    };
    const { channel, pushes } = mockChannel("ok", reply);
    expect(await getCandidateMaterials(channel, "work-1", "art-1")).toEqual(reply);
    expect(pushes).toEqual([
      { event: "get_candidate_materials", payload: { work_id: "work-1", artifact_id: "art-1" } },
    ]);
    const wrong = mockChannel("ok", { ...reply, artifact_id: "art-2" });
    await expect(getCandidateMaterials(wrong.channel, "work-1", "art-1")).rejects.toThrow();
  });

  it("preserves structured asset evidence instead of requiring a rendered text duplicate", async () => {
    const facts = [
      {
        ref: "character:actual",
        material_version: "v1",
        data: { name: "同名", summary: "原文\r\n**字面量**", aliases: ["甲、乙", ""], role: null },
      },
    ];
    const evidence = {
      available: true,
      kind: "character",
      label: null,
      read_status: "ok",
      recorded_at: "2026-12-10T12:00:00Z",
      coverage: { kind: "archive_fact_range", offset: 0, returned: 1, total: 1 },
      facts,
      chapter_context: null,
    };
    const reply = { work_id: "work-1", artifact_id: "art-1", evidence: [evidence] };
    const { channel } = mockChannel("ok", reply);
    expect(await getCandidateMaterials(channel, "work-1", "art-1")).toEqual(reply);
    const duplicate = mockChannel("ok", {
      ...reply,
      evidence: [{ ...evidence, text: "重复文本" }],
    });
    await expect(getCandidateMaterials(duplicate.channel, "work-1", "art-1")).rejects.toThrow();
  });

  it("preserves nested outline nodes and their original content in author evidence", async () => {
    const facts = [
      {
        ref: "main_outline:work-1",
        material_version: "outline-v",
        data: {
          owner_ref: "main_outline:work-1",
          design_state: "present",
          design: {
            synopsis: "原始大纲\r\n",
            plot_points: [
              { ref: "plot_point:a", content: "同名节点" },
              { ref: "plot_point:b", content: "同名节点" },
            ],
          },
        },
      },
    ];
    const reply = {
      work_id: "work-1",
      artifact_id: "art-1",
      evidence: [
        {
          available: true,
          kind: "outline",
          label: null,
          read_status: "ok",
          recorded_at: "2026-12-11T12:00:00Z",
          coverage: { kind: "archive_fact_range", offset: 0, returned: 1, total: 1 },
          facts,
          chapter_context: null,
        },
      ],
    };
    const { channel } = mockChannel("ok", reply);
    expect(await getCandidateMaterials(channel, "work-1", "art-1")).toEqual(reply);
  });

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
      "artifact:draft",
    );
    expect(res.received).toBe(true);
    expect(pushes[0].event).toBe("agent_command");
    expect(pushes[0].payload).toMatchObject({
      command: "steer",
      run_id: "run-1",
      visible_material_ref: "artifact:draft",
    });
  });

  it("等答时按原投递发送选段和只读范围", async () => {
    const { channel, pushes } = mockChannel("ok", { received: true, turn_id: "turn-quote" });
    const material = {
      candidate_ref: "artifact:draft",
      source_turn_ref: "turn-draft",
      byte_range: [9, 15] as [number, number],
      read_only: true,
    };
    await sendSteerMessage(
      channel,
      "run",
      "这里指什么？",
      "work",
      "session",
      "turn-quote",
      1,
      undefined,
      material,
    );
    expect(pushes).toHaveLength(1);
    expect(pushes[0].payload).toMatchObject({
      command: "steer",
      expected_goal_version: 1,
      material,
    });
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

  it("rejects old standalone artifact commands before dispatch", async () => {
    const { channel, pushes } = mockChannel("ok", {
      received: true,
      action_status: "corrected",
      duplicate: false,
      receipt_id: "receipt:corrected",
    });
    for (const type of ["accept", "edit_then_accept", "discard", "discuss_candidate"]) {
      await expect(
        sendStructureCorrection(channel, {
          action_id: type + ":art-1",
          action_type: type,
          target_ref: "art-1",
          source_turn_ref: "turn-1",
        } as never),
      ).rejects.toThrow();
    }
    expect(pushes).toEqual([]);
  });

  it("rejects missing directory facts and a different work or chapter rather than normalizing them into an empty view", async () => {
    const wrong = mockChannel("ok", {
      work_id: "other",
      work_title: "测试",
      total_word_count: 0,
      known_chapter_positions: 0,
      unknown_volume_positions: 0,
      volumes: [],
    });
    await expect(getToc(wrong.channel, "w1")).rejects.toMatchObject({ reason: "scope_mismatch" });
    const missing = mockChannel("ok", { work_id: "w1", volumes: [] });
    await expect(getToc(missing.channel, "w1")).rejects.toThrow();
    const directory = mockChannel("ok", { work_id: "other", profiles: [], settings: [] });
    await expect(getCharacters(directory.channel, "w1")).rejects.toMatchObject({
      reason: "scope_mismatch",
    });
    const wrongChapter = mockChannel("ok", {
      id: "c2",
      work_id: "w1",
      title: "正文",
      position_label: "第2章",
      reachable: true,
      word_count: 0,
      has_prose: false,
      content: "",
      source_hash: "source",
    });
    await expect(getChapterContent(wrongChapter.channel, "c1")).rejects.toMatchObject({
      reason: "scope_mismatch",
    });
  });

  it("submits the exact server-issued direct structure action without inventing a candidate or turn", async () => {
    const { channel, pushes } = mockChannel("ok", {
      received: true,
      action_status: "corrected",
      duplicate: false,
      receipt_id: "interaction:decision-1",
      decision_ref: "interaction:decision-1",
    });
    const action = {
      action_type: "remove_empty_chapter" as const,
      action_id: "actual-action",
      work_id: "w1",
      target_ref: "chapter:c1",
      payload: { slot_ref: "slot:chapter:p1", owner_ref: "volume:v1", binding_revision: 1 },
    };
    expect((await sendStructureCorrection(channel, action)).action_status).toBe("corrected");
    expect(pushes).toEqual([{ event: "author_action", payload: { action } }]);
  });

  it("导出写入失败及时结束等待并给作者可操作的反馈", async () => {
    const { channel } = mockChannel("error", { reason: "export_write_failed", detail: "eacces" });
    await expect(exportWork(channel, "w1")).rejects.toThrow(
      "无法写入导出文件，请检查目录、磁盘空间和权限后重试。",
    );
    expect(channel.off).toHaveBeenCalledWith("task_state", 1);
  });

  it("getToc, getWorkStats, and exportWork resolve channel replies", async () => {
    const tocMock = mockChannel("ok", {
      work_id: "w1",
      work_title: "测试",
      total_word_count: 100,
      known_chapter_positions: 0,
      unknown_volume_positions: 0,
      volumes: [],
    });
    expect((await getToc(tocMock.channel, "w1")).total_word_count).toBe(100);

    const statsMock = mockChannel("ok", {
      words_total: 100,
      words_today: 100,
      volumes: 1,
      chapters: 1,
      volume_positions: 1,
      chapter_positions: 2,
      empty_chapter_positions: 1,
      unknown_volume_positions: 0,
      chapters_with_prose: 1,
      drafts_total: 1,
      drafts_accepted: 1,
      characters: 2,
      memory_items: 1,
      settings: 1,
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

  it.each([
    [
      "adoption_action_unavailable",
      "这份稿已不满足本次写入条件，未写入作品。此前已确认的内容不受影响，可以继续讨论。",
    ],
    [
      "creative_material_stale",
      "这份稿所依据的作品内容已变化，本次没有写入。此前已确认的内容不受影响，可以继续讨论。",
    ],
  ])("明确写入拒绝 %s 不冒充消息送达不确定", async (reason, notice) => {
    const { channel, pushes } = mockChannel("error", { reason });
    const action = {
      source_turn_ref: "source",
      action_id: "choice:question:q:1",
      target_ref: "question:q",
      action_type: "author_choice" as const,
      candidate_ref: "choice:question:q:1",
      idempotency_key: "choice:question:q:1",
      payload: {
        question_ref: "question:q",
        submission_id: "confirm",
        text: "确认写入「林舟」",
        run_id: "run",
        expected_goal_version: 1,
      },
    };
    await expect(
      sendQuestionReply(channel, "work", "session", "confirm", action.payload.text, action),
    ).rejects.toSatisfy(
      (error: unknown) =>
        error instanceof MessageDeliveryError &&
        error.kind === "rejected" &&
        agentCommandErrorReason(error) === reason &&
        WORKBENCH.creationControlNotice(agentCommandErrorReason(error), "send") === notice,
    );
    expect(pushes).toEqual([{ event: "author_action", payload: { action } }]);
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

  it("创作位置由当前目标的同源运行快照取得，切换、目标更新和结束立即清除", () => {
    const target = {
      goal_version: 1,
      position_label: "第4章",
      title: "登门警告",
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
    const state = {
      run_id: "run-position",
      state_sequence: 1,
      work_id: "w1",
      session_id: "s1",
      status: "running",
      phase: "calling_model",
      runtime_live: true,
      goal: { text: "补写", version: 1, target },
    };
    const view = applyAgentRuntimeFrame(null, { kind: "snapshot", state, events: [] });
    expect(currentCreationTarget(view?.state ?? null, "w1", "s1")).toEqual(target);
    expect(currentCreationTarget(view?.state ?? null, "w2", "s1")).toBeNull();
    expect(currentCreationTarget(view?.state ?? null, "w1", "s2")).toBeNull();
    const prospective = { goal_version: 1, position_label: "第27章", title: "灰墙巷" };
    const prospectiveState = AgentRunStateSchema.parse({
      ...state,
      goal: { text: "写新章", version: 1, target: prospective },
    });
    expect(currentCreationTarget(prospectiveState, "w1", "s1")).toEqual(prospective);
    expect(
      WORKBENCH.creationPositionHint(prospectiveState.goal.target?.relative_position),
    ).toBeNull();
    const stale = AgentRunStateSchema.parse({
      ...prospectiveState,
      goal: { ...prospectiveState.goal, target: { ...prospective, stale: true } },
    });
    expect(currentCreationTarget(stale, "w1", "s1")?.stale).toBe(true);
    const steered = applyAgentRuntimeFrame(view, {
      kind: "state",
      state: { ...state, state_sequence: 2, goal: { ...state.goal, version: 2 } },
    });
    expect(currentCreationTarget(steered?.state ?? null, "w1", "s1")).toBeNull();
    const terminal = applyAgentRuntimeFrame(view, {
      kind: "state",
      state: { ...state, state_sequence: 3, status: "completed", runtime_live: false },
    });
    expect(currentCreationTarget(terminal?.state ?? null, "w1", "s1")).toBeNull();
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
