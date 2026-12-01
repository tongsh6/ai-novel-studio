import { describe, expect, it } from "vitest";

import { toAuthorTraceSummary } from "../traceSummaryView";

describe("traceSummaryView", () => {
  it("shows actual profile coverage without claiming that skipped rules passed", () => {
    const view = toAuthorTraceSummary({
      decision_type: "tool_dispatched",
      no_tool_reason: "profile_tool_admitted_and_executed",
      tool_trace_refs: [
        {
          trace_status: "profile_execution",
          run_ref: "run_internal",
          result_summary: {
            provider_call_count: 0,
            rules_evaluated: ["arc_stalled"],
            rules_skipped: [{ rule: "volume_plan_mismatch", reason: "missing_input" }],
            finding_count: 0,
          },
        },
      ],
    });
    expect(view?.detailLines).toContain("审读规则：已执行 1 项，未执行 1 项。");
    expect(view?.detailLines).toContain("未执行的规则不构成已检查且无偏离的结论。");
    expect(view?.detailLines).toContain("本次操作实际调用模型 0 次。");
    expect(view?.detailLines).toContain("已执行的规则发现 0 项偏离。");
    expect(JSON.stringify(view)).not.toContain("run_internal");
  });

  it("shows actual inventory materials and failure notification without inventing plan failure", () => {
    const view = toAuthorTraceSummary({
      tool_trace_refs: [
        {
          trace_status: "profile_execution",
          result_summary: {
            provider_call_count: 2,
            material_count: 3,
            material_batch_fallback: true,
          },
        },
      ],
    });
    expect(view?.detailLines).toContain("本轮盘点读取了 3 项材料。");
    expect(view?.detailLines).toContain("本次操作实际调用模型 2 次。");
    expect(view?.detailLines).toContain("本轮采用分批盘点，结论按实际分批材料范围解释。");

    const failed = toAuthorTraceSummary({
      decision_type: "fail_with_recovery",
      execution_counts: { tool_calls: 0 },
      no_tool_reason: "no formal tool result delivered; actual execution facts retained separately",
    });
    expect(failed?.primaryReason).toContain("本轮运行失败");
    expect(failed?.primaryReason).not.toContain("执行计划生成失败");
  });

  it("does not assert profile execution when replay cannot verify its step", () => {
    const view = toAuthorTraceSummary({
      decision_type: "tool_dispatched",
      no_tool_reason: "profile_tool_admitted_and_executed",
      replay_result_status: "partial",
      tool_trace_refs: [],
    });
    expect(view?.primaryReason).toBe("系统保留了本轮的安全解释摘要。");
  });

  it("distinguishes the recorded run total from the producing step and hides duplicate local counts", () => {
    const view = toAuthorTraceSummary({
      execution_counts: { provider_calls: 1, tool_calls: 1 },
      execution_count_scope: { kind: "agent_step", step_ref: "step-internal" },
      run_execution_counts: { provider_calls: 2, tool_calls: 2 },
      tool_trace_refs: [
        {
          trace_status: "profile_execution",
          result_summary: { provider_call_count: 1, material_count: 3 },
        },
      ],
    });
    expect(view?.detailLines).toContain("该运行已记录累计调用模型 2 次。");
    expect(view?.detailLines).toContain("生成此结果的步骤实际调用模型 1 次。");
    expect(view?.detailLines).not.toContain("本次操作实际调用模型 1 次。");
    expect(view?.detailLines).not.toContain("本轮实际调用模型 1 次。");
    expect(view?.detailLines).toContain("本轮盘点读取了 3 项材料。");
    expect(JSON.stringify(view)).not.toContain("step-internal");
  });

  it("keeps known zero separate from unknown and never calls a local count a run total", () => {
    const zero = toAuthorTraceSummary({
      run_execution_counts: { provider_calls: 0 },
      execution_counts: { provider_calls: 0 },
      execution_count_scope: { kind: "agent_step" },
    });
    expect(zero?.detailLines).toContain("该运行已记录累计调用模型 0 次。");
    expect(zero?.detailLines).toContain("生成此结果的步骤实际调用模型 0 次。");
    const local = toAuthorTraceSummary({
      execution_counts: { provider_calls: 1 },
      run_execution_counts: { provider_calls: null },
    });
    expect(local?.detailLines).toContain("本次操作实际调用模型 1 次。");
    expect(local?.detailLines?.some((line) => line.includes("累计调用模型"))).toBe(false);
    const unknown = toAuthorTraceSummary({ run_execution_counts: { provider_calls: -1 } });
    expect(unknown?.detailLines?.some((line) => line.includes("调用模型"))).toBe(false);
  });

  it("maps reply-only trace summaries to author-safe Chinese explanations", () => {
    const view = toAuthorTraceSummary({
      trace_ref: "trace_1",
      decision_type: "reply_only",
      dialogue_goal: "讨论角色动机",
      no_tool_reason: "no_tool_needed",
      context_refs: [
        { context_ref: "ctx_1", source_type: "current_work", summary: "灵源纪元 / 林烬" },
        {
          context_ref: "mem_1",
          source_type: "memory",
          summary: "林瑶失踪指向灵源矿区，林烬去矿区追查线索。",
        },
        {
          context_ref: "conv_1",
          source_type: "conversation",
          summary: "作者：前一轮讨论动机。 AI：可以加强亲情线。",
        },
      ],
    });

    expect(view?.decisionLabel).toBe("AI 回应");
    expect(view?.primaryReason).toContain("AgentRun 对话模式");
    expect(view?.goal).toBe("讨论角色动机");
    expect(view?.contextSources.map((source) => source.label)).toEqual([
      "当前作品背景",
      "已确认设定",
      "近期对话",
    ]);
    expect(view?.contextSources.map((source) => source.summary)).toEqual([
      "灵源纪元 / 林烬",
      "林瑶失踪指向灵源矿区，林烬去矿区追查线索。",
      "上一轮围绕「前一轮讨论动机。」展开，AI 已给出回应。",
    ]);
    expect(JSON.stringify(view)).not.toContain("trace_1");
    expect(JSON.stringify(view)).not.toContain("ctx_1");
    expect(JSON.stringify(view)).not.toContain("mem_1");
  });

  it("drops unsafe context summaries from author trace text", () => {
    const view = toAuthorTraceSummary({
      decision_type: "reply_only",
      context_refs: [
        { context_ref: "ctx_1", source_type: "memory", summary: "raw prompt: ctx_1 debug" },
      ],
    });

    expect(view?.contextSources[0]?.label).toBe("已确认设定");
    expect(view?.contextSources[0]?.summary).toBeNull();
    expect(JSON.stringify(view)).not.toContain("raw prompt");
    expect(JSON.stringify(view)).not.toContain("ctx_1");
  });

  it("retires the old session_transcript source type (CP6, ADR-0035 决策 9)", () => {
    // 旧 session_transcript 材料类型已退役：不再有专门标签/对话摘要归一化，
    // 历史数据降级为通用作者安全来源（不暴露内部名/技术词）。
    const view = toAuthorTraceSummary({
      decision_type: "reply_only",
      context_refs: [
        {
          context_ref: "ctx_session",
          source_type: "session_transcript",
          summary: "作者：确认当前蓝桥计划 AI：已记录当前蓝桥计划",
        },
      ],
    });

    expect(view?.contextSources).toEqual([
      {
        key: "session_transcript",
        label: "其他安全来源",
        summary: "作者：确认当前蓝桥计划 AI：已记录当前蓝桥计划",
      },
    ]);
    expect(JSON.stringify(view)).not.toContain("ctx_session");
  });

  it("does not expose unknown machine reason codes as primary author text", () => {
    const view = toAuthorTraceSummary({
      decision_type: "downgrade",
      no_tool_reason: "internal_provider_policy",
      first_blocking_gate: "action_scope",
      reason_codes: ["unknown_raw_code"],
    });

    const visibleText = JSON.stringify(view);
    expect(view?.primaryReason).toBe("系统保留了本轮的安全解释摘要。");
    expect(visibleText).toContain("当前请求超出本轮可执行范围。");
    expect(visibleText).not.toContain("internal_provider_policy");
    expect(visibleText).not.toContain("unknown_raw_code");
  });

  it("normalizes or hides low-value model-generated dialogue goals", () => {
    expect(
      toAuthorTraceSummary({
        decision_type: "reply_only",
        dialogue_goal: "用户想讨论并确定气质氛围",
      })?.goal,
    ).toBe("讨论气质氛围");

    expect(
      toAuthorTraceSummary({
        decision_type: "reply_only",
        dialogue_goal: "气质氛围",
      })?.goal,
    ).toBeNull();
  });

  it("hides low-value current work sources", () => {
    const view = toAuthorTraceSummary({
      decision_type: "reply_only",
      context_refs: [
        { context_ref: "ctx_1", source_type: "current_work", summary: "未命名作品" },
        { context_ref: "ctx_2", source_type: "memory", summary: "林烬要去灵源矿区。" },
      ],
    });

    expect(view?.contextSources.map((source) => source.label)).toEqual(["已确认设定"]);
  });

  it("uses author-safe labels for internal tool names", () => {
    const view = toAuthorTraceSummary({
      decision_type: "tool_dispatched",
      no_tool_reason: "tool_was_dispatched",
      tool_name: "internal_story_generation_v9",
      tool_status: "succeeded",
    });

    const visibleText = JSON.stringify(view);
    expect(visibleText).toContain("本轮使用了工具：创作操作");
    expect(visibleText).toContain("已完成");
    expect(visibleText).not.toContain("internal_story_generation_v9");
  });

  it.each([
    ["succeeded", "已完成"],
    ["failed", "执行失败"],
    ["partial", "部分完成"],
    ["cancelled", "已取消"],
  ])("renders the canonical ToolResult status %s without a running fallback", (status, label) => {
    const view = toAuthorTraceSummary({
      decision_type: "tool_dispatched",
      no_tool_reason: "tool_was_dispatched",
      tool_name: "prose_writing",
      tool_status: status,
      execution_counts: { tool_calls: 1 },
    });

    expect(view?.detailLines.join("\n")).toContain(label);
    expect(view?.detailLines.join("\n")).not.toContain("处理中");
    expect(view?.detailLines.join("\n")).not.toContain(status);
  });

  it.each(["unrecognized", "ok", "success"])(
    "reports an unknown tool status %s as unknown",
    (status) => {
      const view = toAuthorTraceSummary({
        decision_type: "tool_dispatched",
        tool_name: "prose_writing",
        tool_status: status,
        execution_counts: { tool_calls: 1 },
      });

      expect(view?.detailLines.join("\n")).toContain("状态未知");
      expect(view?.detailLines.join("\n")).not.toMatch(/处理中|已完成/);
    },
  );

  it("does not describe a rejected request as a tool that was used", () => {
    const view = toAuthorTraceSummary({
      decision_type: "tool_allowed",
      no_tool_reason: "authoring_task_invalid",
      tool_name: "prose_writing",
      tool_status: "failed",
      execution_counts: { tool_calls: 0, provider_calls: 0 },
    });

    const visibleText = JSON.stringify(view);
    expect(visibleText).toContain("未调用");
    expect(visibleText).not.toContain("本轮使用了工具");
    expect(visibleText).not.toContain("已调用工具");
  });

  it("labels a cancelled confirmation replay as cancelled", () => {
    const view = toAuthorTraceSummary({
      decision_type: "cancel_waiting",
      no_tool_reason: "author_action_decision_does_not_call_tool",
      behavior_trace_refs: [{ event_type: "close", next_status: "CANCELLED" }],
      replay_result_status: "complete",
      replay_provider_called: false,
    });
    const waiting = toAuthorTraceSummary({ decision_type: "confirmation_required" });
    const unknown = toAuthorTraceSummary({ decision_type: "unknown" });

    expect(waiting?.decisionLabel).toBe("需要确认");
    expect(unknown?.decisionLabel).toBe("已记录");
    expect(view?.decisionLabel).toBe("已取消");
    expect(view?.decisionLabel).not.toContain("处理中");
    expect(view?.detailLines).toContain("回放只读取已保存记录，不会重新调用模型。");
  });

  it.each([
    ["agent_run_allowed", "允许开始创作"],
    ["author_confirmed_action", "已确认操作"],
    ["gate_blocked", "本次操作未执行"],
    ["run_failed", "本轮未完成"],
    ["plan_budget_shortfall", "本轮执行额度不足"],
    ["adopt_persistence_failed", "保存失败"],
    ["cancel_confirmation", "已取消确认"],
    ["discard_artifact", "已放弃待采纳内容"],
    ["edit_then_accept", "修改后已保存"],
    ["revise_from_findings", "修订稿待采纳"],
    ["chapter_structure_maintenance", "章节结构维护"],
    ["character_profile_revision", "角色资料核对与修订"],
  ])("labels persisted decision %s accurately", (decisionType, label) => {
    const view = toAuthorTraceSummary({
      decision_type: decisionType,
      replay_result_status: "complete",
      replay_provider_called: false,
    });

    expect(view?.decisionLabel).toBe(label);
    expect(view?.decisionLabel).not.toContain("处理中");
    expect(view?.detailLines).toContain("回放只读取已保存记录，不会重新调用模型。");
  });

  it("adds persisted replay integrity without exposing trace ids", () => {
    const view = toAuthorTraceSummary({
      trace_ref: "trace_secret",
      decision_type: "reply_only",
      no_tool_reason: "no_tool_needed",
      replay_result_status: "complete",
      replay_provider_called: false,
    });

    expect(view?.detailLines).toContain("基于本轮已保存的推理记录生成回放。");
    expect(view?.detailLines).toContain("回放只读取已保存记录，不会重新调用模型。");
    expect(JSON.stringify(view)).not.toContain("trace_secret");
  });

  it("renders B39/B87 Base vs Observation counts, omission notes, and quality review status without raw refs", () => {
    const view = toAuthorTraceSummary({
      decision_type: "tool_dispatched",
      tool_name: "prose_writing",
      tool_status: "succeeded",
      execution_counts: { tool_calls: 1, provider_calls: 2 },
      request_base_refs: ["memory:base-1", "memory:base-2"],
      request_observation_refs: ["chapter:obs-1"],
      used_context_refs: ["memory:base-1", "chapter:obs-1"],
      unbound_context_refs: [],
      used_context_refs_validation: "ok",
      execution_source_observation_refs: ["observation:actual-page"],
      quality_review_status: "completed",
      quality_policy_action: "proceed_with_warning",
      omission_notes: ["memory：超出本轮上下文预算，已省略（以 第02章摘要 替代）"],
    });

    const visibleText = JSON.stringify(view);
    expect(view?.detailLines).toContain("本次操作实际调用模型 2 次。");
    expect(view?.detailLines).toContain("本轮供给材料：基础背景 2 项，按需求证观察 1 项。");
    expect(view?.detailLines).toContain("证据引用核对：模型声明使用 2 项，全部在已供给范围内。");
    expect(view?.detailLines).toContain(
      "执行来源：系统核定目标材料的真实读取依据 1 项（不等同于模型使用声明）。",
    );
    expect(visibleText).not.toContain("observation:actual-page");
    expect(view?.detailLines).toContain("正文质量复核：已完成，已随草稿附上复核提示。");
    expect(view?.detailLines).toContain(
      "材料裁剪说明：已确认设定：超出本轮上下文预算，已省略（以 第02章摘要 替代）。",
    );
    expect(visibleText).not.toContain("memory:base-1");
    expect(visibleText).not.toContain("chapter:obs-1");
  });

  it("distinguishes missing and explicitly empty model claims from qualified execution evidence", () => {
    const facts = {
      decision_type: "tool_dispatched",
      tool_name: "prose_writing",
      request_observation_refs: ["observation:actual-page"],
      execution_source_observation_refs: ["observation:actual-page"],
    };
    const missing = toAuthorTraceSummary({ ...facts, used_context_refs_validation: "unknown" });
    const empty = toAuthorTraceSummary({
      ...facts,
      used_context_refs_validation: "no_claim",
      used_context_refs: [],
    });
    expect(missing?.detailLines).toContain(
      "材料使用声明：尚无可核定的声明，不能据此判断模型实际使用了哪些材料。",
    );
    expect(empty?.detailLines).toContain(
      "材料使用声明：模型明确提交了空声明，不代表系统证明未使用材料。",
    );
    for (const view of [missing, empty]) {
      expect(view?.detailLines).toContain(
        "执行来源：系统核定目标材料的真实读取依据 1 项（不等同于模型使用声明）。",
      );
      expect(JSON.stringify(view)).not.toContain("observation:actual-page");
    }
  });

  it("flags unbound_context_refs and renders replay_report missing_trace_refs in author-safe Chinese", () => {
    const view = toAuthorTraceSummary(
      {
        decision_type: "tool_dispatched",
        tool_name: "prose_writing",
        execution_counts: { tool_calls: 1 },
        request_base_refs: ["memory:base-1"],
        request_observation_refs: [],
        used_context_refs: ["memory:base-1", "chapter:forged-9"],
        unbound_context_refs: ["chapter:forged-9"],
        used_context_refs_validation: "partial",
        quality_review_status: "unavailable",
        quality_policy_action: "quality_review_unavailable",
      },
      {
        result_status: "partial",
        provider_called: false,
        missing_trace_refs: ["turn_result_ref", "tool_trace_refs", "unknown_internal_slot"],
      },
    );

    const visibleText = JSON.stringify(view);
    expect(view?.detailLines).toContain(
      "证据引用核对：发现 1 项超出本轮供给范围的引用，系统已标记未绑定。",
    );
    expect(view?.detailLines).toContain("正文质量复核：未能完成，不影响原稿审阅。");
    expect(view?.detailLines).toContain("这轮运行记录不完整，只展示已保存的部分说明。");
    expect(view?.detailLines).toContain("回放只读取已保存记录，不会重新调用模型。");
    expect(view?.detailLines).toContain("回放缺失项：本轮结果快照、工具执行记录、部分运行记录。");
    expect(visibleText).not.toContain("chapter:forged-9");
    expect(visibleText).not.toContain("turn_result_ref");
    expect(visibleText).not.toContain("tool_trace_refs");
    expect(visibleText).not.toContain("unknown_internal_slot");
  });

  it("returns null when there is no trace summary", () => {
    expect(toAuthorTraceSummary(null)).toBeNull();
    expect(toAuthorTraceSummary(undefined)).toBeNull();
  });

  it("B64：展示作品事实按目标章过滤的适用性说明", () => {
    const applied = toAuthorTraceSummary({
      decision_type: "tool_dispatched",
      tool_name: "prose_writing",
      memory_window: {
        target_chapter_ref: "chapter:abc",
        target_chapter: "第3章",
        applied: true,
        position: "explicit_target",
      },
    });
    expect(applied?.detailLines).toContain("作品事实已按目标章过滤：第3章。");
    expect(JSON.stringify(applied)).not.toContain("chapter:abc");

    const noTarget = toAuthorTraceSummary({
      decision_type: "tool_dispatched",
      tool_name: "prose_writing",
      memory_window: { applied: false, position: "unknown_or_no_target" },
    });
    expect(noTarget?.detailLines).toContain("本轮未定位目标章，作品事实未按有效窗过滤。");
  });

  it("shows canonical compaction without internal refs or enum codes", () => {
    const view = toAuthorTraceSummary({
      decision_type: "reply_only",
      authoring_history: [
        {
          summary: "已保留确认过的作品背景。",
          omissions: ["较早的工具调用细节已省略。"],
          source_names: ["第03章：旧誓"],
          source_refs: ["chapter:internal-03"],
        },
      ],
      approvals: [
        {
          approval_policy_ref: "approval_policy.internal_v9",
          risk_class: "INTERNAL_HIGH_V9",
          decided_by: "author",
        },
      ],
    });

    expect(view?.detailLines).toContain("较早创作过程：已保留确认过的作品背景。");
    expect(view?.detailLines).toContain("省略说明：较早的工具调用细节已省略。");
    expect(view?.detailLines).toContain("参考来源：第03章：旧誓。");
    const visibleText = JSON.stringify(view);
    expect(visibleText).not.toContain("chapter:internal-03");
    expect(visibleText).not.toContain("approval_policy.internal_v9");
    expect(visibleText).not.toContain("INTERNAL_HIGH_V9");
  });

  it("B58：Why 补充说明展示 author-safe 批准依据，不泄漏内部 ref", () => {
    const view = toAuthorTraceSummary({
      decision_type: "reply_only",
      approvals: [
        {
          approval_record_id: "receipt-internal-id",
          approval_policy_ref: "approval_policy.high_risk_canon_change",
          risk_class: "HIGH",
          decision: "ACCEPTED",
          decided_by: "author",
          target_type: "chapter_draft",
        },
        {
          approval_policy_ref: "approval_policy.long_run_budget_gate",
          risk_class: "HIGH",
          decided_by: "author",
        },
      ],
    });

    expect(view?.detailLines).toContain("批准依据：作品变更采纳 · 已采纳（作者，高风险）");
    expect(view?.detailLines).toContain("批准依据：高预算执行确认 · 已记录（作者，高风险）");
    expect(JSON.stringify(view)).not.toContain("receipt-internal-id");
  });
});
