import { afterEach, describe, expect, it, vi } from "vitest";

import { parseIncomingTurnResult, validateTurnResultPayload } from "../turnResultWire";

const validPayload = {
  schema_version: "3.0-draft",
  turn_id: "turn_wire_ok",
  phase: "completed",
  status: "conversational",
  assistant_message: { text: "hello" },
  ui_cards: [{ card_type: "result_card", title: "done" }],
};

describe("validateTurnResultPayload", () => {
  const artifact = {
    artifact_id: "artifact",
    artifact_type: "character_seed",
    requires_adoption: true,
    payload: { items: [{ title: "林九" }] },
  };

  it("接收真实候选与历史处置，保留投影身份和额外事实", () => {
    const payload = {
      ...validPayload,
      ui_cards: [
        {
          card_type: "candidate_set",
          priority: "high",
          visibility: "always",
          title: "待保存草稿",
          body: "确认保存后进入作品档案。",
          artifact_refs: ["artifact"],
          candidate_set_ref: "artifact",
          artifact_type: "character_seed",
          items: [{ item_id: "item_1", title: "林九", body: "散修" }],
          tentative: true,
        },
        {
          card_type: "confirmation_card",
          title: "需要确认",
          body: "此操作需要作者确认。",
          behavior_ref: "bhv_001",
          target_ref: "artifact",
        },
        { card_type: "result_card", title: "已设为后续方向" },
      ],
      adoption_state: {
        pending: [{ ...artifact, adoption_status: "TENTATIVE" }],
        resolved: [{ ...artifact, artifact_id: "previous", adoption_status: "ACCEPTED" }],
      },
      projection_refs: [
        {
          projection_type: "reading_projection_toc",
          projection_id: "proj_002",
          source_revision_refs: ["rev_2"],
          refresh_status: "STALE",
          projection_hint_id: "hint_001",
          reason: "adoption_refresh",
          source_state_trace_ref: "state_trace:turn_2",
        },
      ],
      frame_ref: "frame_turn_001",
    };

    expect(validateTurnResultPayload(payload)).toEqual([]);
    expect(parseIncomingTurnResult(payload)).toBe(payload);
  });

  it.each(["pending", "resolved"])(
    "%s 旧状态、未知状态、缺失状态与缺 payload 均有明确 issue",
    (group) => {
      for (const status of ["tentative", "accepted", "PENDING", "UNKNOWN", "", undefined]) {
        const payload = {
          ...validPayload,
          adoption_state: {
            pending: [],
            resolved: [],
            [group]: [{ ...artifact, adoption_status: status }],
          },
        };

        expect(validateTurnResultPayload(payload).map((issue) => issue.path)).toContain(
          `adoption_state.${group}.0.adoption_status`,
        );
      }

      const { payload: _omit, ...withoutPayload } = artifact;
      void _omit;
      expect(
        validateTurnResultPayload({
          ...validPayload,
          adoption_state: {
            pending: [],
            resolved: [],
            [group]: [{ ...withoutPayload, adoption_status: "TENTATIVE" }],
          },
        }).map((issue) => issue.path),
      ).toContain(`adoption_state.${group}.0.payload`);
    },
  );

  it("接收七种当前 canonical 处置状态，不依赖另一份枚举映射", () => {
    const statuses = [
      "TENTATIVE",
      "ACCEPTED",
      "EDITED_ACCEPTED",
      "DISCARDED",
      "SUPERSEDED",
      "INVALIDATED",
      "ARCHIVED",
    ];
    expect(
      validateTurnResultPayload({
        ...validPayload,
        adoption_state: {
          pending: [],
          resolved: statuses.map((adoption_status, index) => ({
            ...artifact,
            artifact_id: `artifact-${index}`,
            adoption_status,
          })),
        },
      }),
    ).toEqual([]);
  });

  it("缺 turn_id 或卡片冒充操作来源时报告真实路径", () => {
    const { turn_id: _omit, ...withoutId } = validPayload;
    void _omit;
    expect(validateTurnResultPayload(withoutId).map((issue) => issue.path)).toContain("turn_id");
    expect(
      validateTurnResultPayload({
        ...validPayload,
        ui_cards: [{ card_type: "result_card", title: "done", actions: [] }],
      }).some((issue) => issue.path.startsWith("ui_cards")),
    ).toBe(true);
  });

  it("候选方向的身份、状态和空集合由实际 wire 入口消费", () => {
    const direction = {
      direction_id: "dir_001",
      title: "赛博公司垄断流",
      pitch: "底层散修对抗大厂灵气垄断",
      tone_tags: ["压抑", "反叛"],
      risk_hint: "high",
      adoption_status: "not_adopted",
    };

    for (const candidates of [[direction], [], undefined]) {
      const payload = { ...validPayload, candidate_directions: candidates };
      expect(validateTurnResultPayload(payload)).toEqual([]);
      expect(parseIncomingTurnResult(payload)).toBe(payload);
    }

    for (const adoption_status of ["TENTATIVE", undefined]) {
      expect(
        validateTurnResultPayload({
          ...validPayload,
          candidate_directions: [{ ...direction, adoption_status }],
        }).map((issue) => issue.path),
      ).toContain("candidate_directions.0.adoption_status");
    }
  });

  it("真实自由回答动作必须绑定问题与目标版本", () => {
    const question = {
      question_ref: "q:1",
      run_id: "run:1",
      goal_version: 1,
      source_turn_ref: "turn:question",
      question: "要保留悬念吗？",
      options: [],
      status: "open",
      provider_call_ref: "call:1",
    };
    const reply = {
      action_id: "answer:1",
      action_type: "author_choice",
      label_key: "author_question.reply",
      source_turn_ref: "turn:question",
      target_ref: "run:1",
      question_ref: "q:1",
      expected_goal_version: 1,
      response_kind: "free_text",
      idempotency_key: "idem:1",
      enabled: true,
    };
    const payload = { ...validPayload, author_question: question, available_actions: [reply] };

    expect(validateTurnResultPayload(payload)).toEqual([]);
    expect(parseIncomingTurnResult(payload)).toBe(payload);

    const { question_ref: _q, ...unbound } = reply;
    void _q;
    for (const action of [
      unbound,
      { ...reply, candidate_ref: "invented" },
      { ...reply, expected_goal_version: 0 },
    ]) {
      expect(
        validateTurnResultPayload({
          ...payload,
          available_actions: [action],
        }).some((issue) => issue.path.startsWith("available_actions")),
      ).toBe(true);
    }
  });

  it("合法普通回复无 issue，实际展示来源不被剥除", () => {
    const payload = {
      ...validPayload,
      frame_summary: {
        frame_type: "casual_reply",
        frame_origin: "application_display_default",
        goal_origin: "author_input",
        model_interpretation_status: "not_provided",
      },
    };
    expect(validateTurnResultPayload(payload)).toEqual([]);
    expect(parseIncomingTurnResult(payload)).toBe(payload);
  });

  it("B45/B43：合法 orchestrator_decision（reply_only）无 issue", () => {
    const payload = {
      ...validPayload,
      orchestrator_decision: {
        decision_id: "decision_1",
        decision_type: "reply_only",
        decision_status: "decided",
        first_blocking_gate: null,
        required_author_action: null,
        decision_trace_ref: "trace_1",
      },
    };
    expect(validateTurnResultPayload(payload)).toEqual([]);
  });

  it("B45 CP2：trace_summary/truthfulness 已知键 typed 校验通过", () => {
    const payload = {
      ...validPayload,
      trace_summary: { decision_type: "reply_only", trace_ref: "trace_1" },
      truthfulness: { tool_called: false, production_write_performed: false },
    };
    expect(validateTurnResultPayload(payload)).toEqual([]);
  });

  it("B45 CP2：truthfulness 已知键类型错误被拒绝", () => {
    const payload = {
      ...validPayload,
      truthfulness: { tool_called: "yes" },
    };
    const issues = validateTurnResultPayload(payload);
    expect(issues.some((issue) => issue.path.startsWith("truthfulness"))).toBe(true);
  });

  it("B45/B43：未知 decision_type 产生 path 漂移 issue，不冒充通过", () => {
    const payload = {
      ...validPayload,
      orchestrator_decision: {
        decision_id: "decision_bad",
        decision_type: "mystery_decision",
        decision_status: "decided",
        decision_trace_ref: null,
      },
    };
    const issues = validateTurnResultPayload(payload);
    expect(issues.some((issue) => issue.path.startsWith("orchestrator_decision"))).toBe(true);
  });

  it("漂移 payload 返回带 path 的 issue", () => {
    const issues = validateTurnResultPayload({
      ...validPayload,
      ui_cards: [{ card_type: "escalation_card" }],
    });
    expect(issues.length).toBeGreaterThan(0);
    expect(issues[0].path).toContain("ui_cards");
  });
});

describe("parseIncomingTurnResult", () => {
  afterEach(() => {
    vi.restoreAllMocks();
  });

  it("漂移 payload 原样透传（容错渲染），并 console.warn 告警", () => {
    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    const drifted = {
      ...validPayload,
      turn_id: "turn_wire_drift",
      ui_cards: [{ card_type: "unknown_card", title: "?", actions: [] }],
    };

    const result = parseIncomingTurnResult(drifted);

    expect(result).toBe(drifted);
    expect(warn).toHaveBeenCalledTimes(1);
    expect(warn.mock.calls[0][1]).toMatchObject({ turn_id: "turn_wire_drift" });
  });

  it("同一 turn_id 只告警一次", () => {
    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    const drifted = {
      ...validPayload,
      turn_id: "turn_wire_once",
      ui_cards: [{ card_type: "unknown_card" }],
    };

    parseIncomingTurnResult(drifted);
    parseIncomingTurnResult(drifted);

    expect(warn).toHaveBeenCalledTimes(1);
  });

  it("合法 payload 透传且不告警", () => {
    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    const result = parseIncomingTurnResult(validPayload);
    expect(result).toBe(validPayload);
    expect(warn).not.toHaveBeenCalled();
  });
});
