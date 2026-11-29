import { mergeResumedTranscript } from "../sessions";
import {
  pendingAdoptionTurnResults,
  pendingAdoptionQueryKey,
  snapshotPendingAdoptions,
  snapshotResolvedAdoptions,
} from "../sessions";
import { afterEach, describe, expect, it, vi } from "vitest";

import {
  createWorkSession,
  createSessionPath,
  archiveSessionPath,
  getSessionTranscriptPage,
  getTurnAgentRunActivity,
  getTurnProviderRuns,
  sessionTranscriptPagePath,
  sessionSnapshotPath,
  resumeSessionPath,
  searchSessionsPath,
  shouldInsertWorkspaceWelcome,
  turnAgentRunActivityPath,
  transcriptToMessages,
  turnProviderRunsPath,
  type SessionTranscriptEntry,
} from "../sessions";
import { WORKBENCH } from "../copy";

afterEach(() => {
  vi.unstubAllGlobals();
});

describe("session API helpers", () => {
  it("builds resume path for a work", () => {
    expect(resumeSessionPath("work-1")).toBe("/api/works/work-1/sessions/resume");
  });

  it("builds encoded search path", () => {
    expect(searchSessionsPath("work-1", "妹妹 林瑶")).toBe(
      "/api/works/work-1/sessions?query=%E5%A6%B9%E5%A6%B9+%E6%9E%97%E7%91%B6",
    );
  });

  it("builds encoded session snapshot path", () => {
    expect(sessionSnapshotPath("work 1", "session/1")).toBe(
      "/api/works/work%201/sessions/session%2F1",
    );
  });

  it.each([
    [{ beforeId: "msg:1", limit: 12 }, "before_id=msg%3A1&limit=12"],
    [{ aroundTurnId: "turn:early 1", limit: 12 }, "around_turn_id=turn%3Aearly+1&limit=12"],
  ])("builds encoded session transcript page path for %j", (options, query) => {
    expect(sessionTranscriptPagePath("work 1", "session/1", options)).toBe(
      `/api/works/work%201/sessions/session%2F1/transcript?${query}`,
    );
  });

  it("builds encoded provider run activity path", () => {
    expect(turnProviderRunsPath("work 1", "session/1", "turn:1")).toBe(
      "/api/works/work%201/sessions/session%2F1/turns/turn%3A1/provider-runs",
    );
  });

  it("builds encoded agent run activity path", () => {
    expect(turnAgentRunActivityPath("work 1", "session/1", "turn:1")).toBe(
      "/api/works/work%201/sessions/session%2F1/turns/turn%3A1/agent-run-activity",
    );
  });

  it("builds create session path", () => {
    expect(createSessionPath("work 1")).toBe("/api/works/work%201/sessions");
  });

  it("creates a work session through the sessions API", async () => {
    const response = {
      session: {
        id: "session-1",
        work_id: "work-1",
        title: WORKBENCH.sessionNewTitle,
        summary: null,
        status: "ACTIVE",
        source_session_ref: null,
        source_turn_ref: null,
        last_opened_at: null,
        updated_at: null,
        inserted_at: null,
      },
    };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(response),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(
      createWorkSession("work-1", { title: WORKBENCH.sessionNewTitle }),
    ).resolves.toEqual(response.session);

    expect(fetchMock).toHaveBeenCalledWith(expect.stringContaining("/api/works/work-1/sessions"), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title: WORKBENCH.sessionNewTitle }),
    });
  });

  it("builds archive session path", () => {
    expect(archiveSessionPath("work 1", "session/1")).toBe(
      "/api/works/work%201/sessions/session%2F1/archive",
    );
  });

  it("loads provider run activity through the sessions API", async () => {
    const response = {
      work_id: "work-1",
      session_id: "session-1",
      turn_id: "turn-1",
      provider_runs: [{ provider_run_ref: "prun-1", provider_call_ref: "pcall-1" }],
      agent_runs: [{ run_id: "run-1" }],
      totals: { provider_run_count: 1, total_tokens: 12 },
    };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(response),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(getTurnProviderRuns("work-1", "session-1", "turn-1")).resolves.toEqual(response);

    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining("/api/works/work-1/sessions/session-1/turns/turn-1/provider-runs"),
    );
  });

  it("loads agent run activity through the sessions API", async () => {
    const response = {
      work_id: "work-1",
      session_id: "session-1",
      turn_id: "turn-1",
      provider_runs: [{ provider_run_ref: "prun-1", provider_call_ref: "pcall-1" }],
      agent_runs: [{ run_id: "run-1", events: [{ event_id: "evt-1" }] }],
      totals: { provider_run_count: 1, total_tokens: 12 },
    };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(response),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(getTurnAgentRunActivity("work-1", "session-1", "turn-1")).resolves.toEqual(
      response,
    );

    expect(fetchMock).toHaveBeenCalledWith(
      expect.stringContaining(
        "/api/works/work-1/sessions/session-1/turns/turn-1/agent-run-activity",
      ),
    );
  });

  it.each([
    [{ beforeId: "interaction-2" }, "before_id=interaction-2"],
    [{ aroundTurnId: "turn:early 1" }, "around_turn_id=turn%3Aearly+1"],
  ])(
    "loads the selected transcript page through the sessions API for %j",
    async (options, query) => {
      const response = {
        work_id: "work-1",
        session: {
          id: "session-1",
          work_id: "work-1",
          title: "默认会话",
          summary: null,
          status: "ACTIVE",
          source_session_ref: null,
          source_turn_ref: null,
          last_opened_at: null,
          updated_at: null,
          inserted_at: null,
        },
        read_only: false,
        transcript: [{ role: "user", text: "更早对话", turn_id: "turn-1", turn_result: null }],
        transcript_page: {
          limit: 30,
          returned_count: 1,
          has_more_before: false,
          before_id: "interaction-1",
          after_id: "interaction-1",
        },
      };
      const fetchMock = vi.fn().mockResolvedValue({
        ok: true,
        json: vi.fn().mockResolvedValue(response),
      });
      vi.stubGlobal("fetch", fetchMock);

      await expect(getSessionTranscriptPage("work-1", "session-1", options)).resolves.toEqual(
        response,
      );

      expect(fetchMock).toHaveBeenCalledTimes(1);
      expect(fetchMock).toHaveBeenCalledWith(
        expect.stringContaining(`/api/works/work-1/sessions/session-1/transcript?${query}`),
      );
    },
  );

  it("converts transcript entries to chat messages and keeps turn_result", () => {
    const transcript: SessionTranscriptEntry[] = [
      {
        role: "user",
        text: "第一句",
        turn_id: "turn-1",
        candidate_selection: {
          source_turn_ref: "turn-candidates",
          candidate_set_ref: "candidate_set:turn-candidates",
          candidate_ref: "dir-1",
        },
        turn_result: null,
      },
      {
        role: "assistant",
        text: "第二句",
        turn_id: "turn-1",
        turn_result: {
          schema_version: "3.0-draft",
          turn_id: "turn-1",
          phase: "completed",
          status: "conversational",
          next_action: "continue",
          assistant_message: { text: "第二句" },
          produced_at: "2026-05-15T00:00:00Z",
        },
      },
    ];

    expect(transcriptToMessages(transcript)).toEqual([
      {
        role: "user",
        text: "第一句",
        turnId: "turn-1",
        candidateSelection: transcript[0].candidate_selection,
      },
      {
        role: "assistant",
        text: "第二句",
        turnId: "turn-1",
        turnResult: transcript[1].turn_result,
      },
    ]);
  });

  it("does not insert the workspace welcome after restoring transcript messages", () => {
    expect(shouldInsertWorkspaceWelcome(true, 0)).toBe(false);
    expect(shouldInsertWorkspaceWelcome(false, 1)).toBe(false);
    expect(shouldInsertWorkspaceWelcome(false, 0)).toBe(true);
  });
});

describe("跨分页待采纳操作凭据", () => {
  it("独立于 transcript 恢复并通过线格式校验，保留真实动作与来源", () => {
    const result = {
      turn_id: "old-source",
      available_actions: [
        { action_id: "old-action", target_ref: "old-artifact", action_type: "accept" },
      ],
    };
    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    const restored = pendingAdoptionTurnResults({
      pending_adoption_turn_results: [result as never],
    });
    expect(restored[0]).toBe(result);
    expect(restored[0].available_actions?.[0].action_id).toBe("old-action");
    expect(warn).toHaveBeenCalled();
    warn.mockRestore();
    expect(pendingAdoptionTurnResults({})).toEqual([]);
  });

  it("B46：优先 work-wide inbox，旧快照回退 session 字段", () => {
    const sessionResult = {
      schema_version: "3.0-draft",
      turn_id: "turn-session",
      phase: "completed",
      status: "conversational",
      assistant_message: { text: "session" },
    } as never;
    const inboxResult = {
      schema_version: "3.0-draft",
      turn_id: "turn-inbox",
      phase: "completed",
      status: "conversational",
      assistant_message: { text: "inbox" },
    } as never;

    expect(
      pendingAdoptionTurnResults({
        pending_adoption_turn_results: [sessionResult],
        inbox_pending_adoption_turn_results: [inboxResult],
      })[0],
    ).toBe(inboxResult);
    expect(pendingAdoptionTurnResults({ pending_adoption_turn_results: [sessionResult] })[0]).toBe(
      sessionResult,
    );

    expect(
      snapshotPendingAdoptions({
        pending_adoptions: [{ artifact_id: "session" }],
        inbox_pending_adoptions: [{ artifact_id: "inbox" }],
      }),
    ).toEqual([{ artifact_id: "inbox" }]);
    expect(snapshotPendingAdoptions({ pending_adoptions: [{ artifact_id: "session" }] })).toEqual([
      { artifact_id: "session" },
    ]);
    expect(
      snapshotResolvedAdoptions({
        resolved_adoptions: [{ artifact_id: "session" }],
        inbox_resolved_adoptions: [{ artifact_id: "inbox" }],
      }),
    ).toEqual([{ artifact_id: "inbox" }]);
  });

  it("不同作品及会话使用不同缓存身份", () => {
    expect(pendingAdoptionQueryKey("work-a", "session-a")).not.toEqual(
      pendingAdoptionQueryKey("work-b", "session-a"),
    );
    expect(pendingAdoptionQueryKey("work-a", "session-a")).not.toEqual(
      pendingAdoptionQueryKey("work-a", "session-b"),
    );
  });
});

it("引导消息恢复时同时保留内部来源与客户端投递身份，避免重复气泡", () => {
  const [message] = transcriptToMessages([
    {
      role: "user",
      turn_id: "parent:steer:2",
      submission_id: "message-stable",
      text: "增加心理描写",
      agent_run_id: "run-parent",
      turn_result: null,
    },
  ]);
  expect(message.turnId).toBe("parent:steer:2");
  expect(message.clientMessageId).toBe("message-stable");
  expect(message.agentRunId).toBe("run-parent");
});

it("重连恢复把旧回复插回引导之前，不追加到新消息之后", () => {
  const original = {
    role: "user" as const,
    interactionId: "input",
    turnId: "parent",
    text: "请继续",
  };
  const waiting = {
    role: "assistant" as const,
    interactionId: "waiting",
    turnId: "parent",
    text: "请补充",
  };
  const steer = {
    role: "user" as const,
    turnId: "parent:steer:2",
    clientMessageId: "steer-id",
    text: "增加心理描写",
  };
  const result = {
    role: "assistant" as const,
    interactionId: "result",
    turnId: "parent",
    text: "已处理",
  };
  const later = {
    role: "user" as const,
    interactionId: "later",
    turnId: "later",
    text: "新的问题",
  };
  const merged = mergeResumedTranscript(
    [original, steer, result, later],
    [original, waiting, steer, result],
  );
  expect(merged.map((message) => message.text)).toEqual([
    "请继续",
    "请补充",
    "增加心理描写",
    "已处理",
    "新的问题",
  ]);
  expect(mergeResumedTranscript(merged, [original, waiting, steer, result])).toEqual(merged);
});

it("UI09 preserves the actual interaction and session identity from the transcript", () => {
  const rows: SessionTranscriptEntry[] = [
    {
      id: "interaction-a",
      session_id: "session-a",
      turn_id: "same-turn",
      role: "assistant",
      text: "旧文",
      turn_result: null,
    },
    {
      id: "interaction-b",
      session_id: "session-a",
      turn_id: "same-turn",
      role: "assistant",
      text: "旧文",
      turn_result: null,
    },
  ];
  expect(transcriptToMessages(rows)).toMatchObject([
    { interactionId: "interaction-a", sessionId: "session-a" },
    { interactionId: "interaction-b", sessionId: "session-a" },
  ]);
});
it("UI09 reconciles by committed identity, not identical text or shared turn", () => {
  const first = {
    role: "assistant" as const,
    interactionId: "a",
    sessionId: "session-a",
    turnId: "turn-a",
    text: "same",
  };
  const second = { ...first, interactionId: "b" };
  const updated = { ...first, text: "updated" };
  expect(mergeResumedTranscript([first, second], [updated, second])).toEqual([updated, second]);
  expect(mergeResumedTranscript([first], [first, second])).toEqual([first, second]);
});
it("UI09 does not match two different committed user ids merely by equal submission or text", () => {
  const a = {
    role: "user" as const,
    interactionId: "a",
    sessionId: "session-a",
    clientMessageId: "s",
    text: "same",
  };
  const b = { ...a, interactionId: "b", sessionId: "session-b" };
  expect(mergeResumedTranscript([a], [b])).toEqual([a, b]);
  const pending = {
    role: "user" as const,
    sessionId: "session-a",
    clientMessageId: "s",
    text: "same",
  };
  expect(mergeResumedTranscript([pending], [a])).toEqual([a]);
});
