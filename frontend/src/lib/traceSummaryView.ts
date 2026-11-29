import { displayName } from "./authorVisible";
import { TRACE } from "./copy";

export interface TraceContextSourceView {
  key: string;
  label: string;
  summary: string | null;
}

export interface TraceMissionItemView {
  text: string;
  basisLabel: string | null;
}

// WR01c：why 弹窗的结构化使命区块（本章使命 / 本轮规划使命）。
export interface TraceMissionView {
  label: string;
  statement: string;
  statusLabel: string | null;
  mustAdvance: TraceMissionItemView[];
  mustAvoid: TraceMissionItemView[];
}

export interface TraceSummaryView {
  primaryReason: string;
  decisionLabel: string;
  goal: string | null;
  contextSources: TraceContextSourceView[];
  missions: TraceMissionView[];
  detailLines: string[];
  integrityNote: string;
}

type TraceSummaryLike = Record<string, unknown>;

const authorRoleTextPattern =
  /(?:^|\s)(?:作者|user)[:：]\s*(.*?)(?=\s(?:作者|AI|user|assistant)[:：]|$)/gu;
const assistantRoleTextPattern =
  /(?:^|\s)(?:AI|assistant)[:：]\s*(.*?)(?=\s(?:作者|AI|user|assistant)[:：]|$)/gu;

const noToolReasons: Record<string, string> = {
  no_tool_needed: TRACE.reasons.noToolNeeded,
  exploratory_only: TRACE.reasons.exploratoryOnly,
  user_requested_discussion: TRACE.reasons.userRequestedDiscussion,
  profile_tool_admitted_and_executed: TRACE.reasons.profileExecution,
  "no formal tool result delivered; actual execution facts retained separately": TRACE.reasons.runFailed,
  tool_was_dispatched: TRACE.reasons.toolWasDispatched,
  micro_plan_evaluated_by_orchestrator: TRACE.reasons.microPlanEvaluated,
  micro_plan_generation_failed: TRACE.reasons.microPlanFailed,
};

export function toAuthorTraceSummary(
  traceSummary: TraceSummaryLike | null | undefined,
): TraceSummaryView | null {
  if (!traceSummary || typeof traceSummary !== "object") return null;

  const decisionType = stringValue(traceSummary.decision_type);
  const noToolReason = stringValue(traceSummary.no_tool_reason);
  let primaryReason = reasonText(noToolReason, decisionType);
  if (
    noToolReason === "profile_tool_admitted_and_executed" &&
    traceSummary.replay_result_status === "partial" &&
    Array.isArray(traceSummary.tool_trace_refs) &&
    traceSummary.tool_trace_refs.length === 0
  ) {
    primaryReason = TRACE.reasons.safeFallback;
  } else if (
    noToolReason !== "no formal tool result delivered; actual execution facts retained separately" &&
    toolDispatchFact(traceSummary) === false
  ) {
    primaryReason = TRACE.reasons.toolNotDispatched;
  }
  const contextSources = contextSourceViews(traceSummary.context_refs);
  const details = [...detailLines(traceSummary), ...approvalLines(traceSummary.approvals)];

  return {
    primaryReason,
    decisionLabel: decisionLabel(decisionType),
    goal: authorSafeGoal(traceSummary.dialogue_goal) || authorSafeGoal(traceSummary.plan_goal),
    contextSources,
    missions: missionViews(traceSummary),
    detailLines: details,
    integrityNote: TRACE.integrityNote,
  };
}

// B58 CP3：author-safe 批准记录 → Why 补充说明；缺字段如实保留“已记录”，不补造 decision。
function approvalLines(value: unknown): string[] {
  if (!Array.isArray(value)) return [];

  return value.flatMap((entry) => {
    if (!entry || typeof entry !== "object") return [];
    const approval = entry as Record<string, unknown>;
    const policyRef = stringValue(approval.approval_policy_ref);
    if (!policyRef) return [];
    const policyLabel = TRACE.approvals.policies[policyRef] ?? TRACE.approvals.policyFallback;
    const decision = stringValue(approval.decision);
    const decisionLabel = decision
      ? (TRACE.approvals.decisions[decision] ?? TRACE.approvals.fallback)
      : TRACE.approvals.fallback;
    const risk = stringValue(approval.risk_class);
    const by = stringValue(approval.decided_by);
    const meta = [
      by === "author" ? "作者" : null,
      risk ? (TRACE.approvals.riskLabels[risk.toUpperCase()] ?? "已记录风险等级") : null,
    ]
      .filter((part): part is string => Boolean(part))
      .join("，");
    return [
      `${TRACE.approvals.prefix}：${policyLabel} · ${decisionLabel}${meta ? `（${meta}）` : ""}`,
    ];
  });
}

// WR01c：结构化使命 payload → 区块视图；缺 payload 时回退一句话 statement（旧 trace 兼容）。
function missionViews(summary: TraceSummaryLike): TraceMissionView[] {
  const views: TraceMissionView[] = [];
  const chapter = missionView(
    TRACE.missionSection.chapterLabel,
    summary.chapter_mission,
    stringValue(summary.chapter_mission_statement),
  );
  if (chapter) views.push(chapter);
  const planning = missionView(
    TRACE.missionSection.planningLabel,
    summary.planning_mission,
    stringValue(summary.planning_mission_statement),
  );
  if (planning) views.push(planning);
  return views;
}

function missionView(
  label: string,
  payload: unknown,
  fallbackStatement: string | null,
): TraceMissionView | null {
  const record =
    payload && typeof payload === "object" ? (payload as Record<string, unknown>) : null;
  const statement = stringValue(record?.statement) ?? fallbackStatement;
  if (!statement) return null;

  const status = stringValue(record?.status);
  return {
    label,
    statement,
    statusLabel: status ? displayName("status", status) : null,
    mustAdvance: missionItems(record?.must_advance),
    mustAvoid: missionItems(record?.must_avoid),
  };
}

function missionItems(value: unknown): TraceMissionItemView[] {
  if (!Array.isArray(value)) return [];
  return value.flatMap((item) => {
    const record = item && typeof item === "object" ? (item as Record<string, unknown>) : null;
    const text = stringValue(record?.text);
    return text ? [{ text, basisLabel: stringValue(record?.basis_label) }] : [];
  });
}

function reasonText(noToolReason: string | null, decisionType: string | null): string {
  if (noToolReason && noToolReasons[noToolReason]) return noToolReasons[noToolReason];
  if (decisionType === "tool_dispatched") return TRACE.reasons.toolWasDispatched;
  if (decisionType === "confirmation_required") return TRACE.reasons.confirmationRequired;
  if (decisionType === "clarification_required") return TRACE.reasons.clarificationRequired;
  if (decisionType === "rejected") return TRACE.reasons.rejected;
  if (decisionType === "recovery" || decisionType === "fail_with_recovery") {
    return TRACE.reasons.microPlanFailed;
  }

  return TRACE.reasons.safeFallback;
}

function decisionLabel(decisionType: string | null): string {
  return displayName("decision", decisionType ?? "unknown");
}

function contextSourceViews(value: unknown): TraceContextSourceView[] {
  if (!Array.isArray(value)) return [];

  const seen = new Set<string>();
  const views: TraceContextSourceView[] = [];

  for (const item of value) {
    if (!item || typeof item !== "object") continue;
    const sourceType = stringValue((item as TraceSummaryLike).source_type);
    if (!sourceType || seen.has(sourceType)) continue;
    const summary = authorSafeSummary((item as TraceSummaryLike).summary, sourceType);
    if (shouldHideContextSource(sourceType, summary)) continue;

    seen.add(sourceType);
    views.push({
      key: sourceType,
      label: displayName("context_source", sourceType),
      summary,
    });
  }

  return views;
}

function authorSafeGoal(value: unknown): string | null {
  const goal = authorSafeText(value);
  if (!goal) return null;

  const normalized = goal
    .replace(/^(用户|作者|你)\s*(想要|希望|想|要求|需要|打算|正在|提出)?\s*/u, "")
    .replace(/^讨论并确定/u, "讨论")
    .trim();

  if (!normalized) return null;
  if (isLowValueGoal(normalized)) return null;

  return normalized.slice(0, 72);
}

function authorSafeSummary(value: unknown, sourceType: string): string | null {
  const summary = authorSafeText(value);
  if (!summary) return null;
  if (sourceType === "conversation" || sourceType === "recent_dialogue") {
    return summarizeConversation(summary);
  }

  return summary;
}

function authorSafeText(value: unknown): string | null {
  const summary = stringValue(value);
  if (!summary) return null;

  const normalized = summary.replace(/\s+/g, " ").trim().slice(0, 180);
  if (!normalized) return null;
  if (/(trace_|ctx_|mem_|raw prompt|provider raw|hidden policy|debug)/i.test(normalized)) {
    return null;
  }

  return normalized;
}

function summarizeConversation(summary: string): string {
  if (!/(^|\s)(作者|AI|user|assistant)：?/u.test(summary)) return summary;

  const authorText = latestRoleText(summary, authorRoleTextPattern);
  const assistantText = latestRoleText(summary, assistantRoleTextPattern);

  if (authorText && assistantText) return TRACE.previousDialogueSummary(authorText);
  if (authorText) return TRACE.previousAuthorMention(authorText);
  if (assistantText) return TRACE.previousAssistantReply;

  return TRACE.previousAssistantReply;
}

function latestRoleText(summary: string, pattern: RegExp): string | null {
  pattern.lastIndex = 0;
  const matches = [...summary.matchAll(pattern)];
  const last = matches.at(-1)?.[1]?.trim();
  return last ? last.slice(0, 48) : null;
}

function shouldHideContextSource(sourceType: string, summary: string | null): boolean {
  if (sourceType !== "current_work") return false;
  if (!summary) return true;
  return summary === "当前作品背景" || summary === "未命名作品";
}

function isLowValueGoal(goal: string): boolean {
  if (/^(气质氛围|讨论并确定|用户意图|作者意图)$/u.test(goal)) return true;
  if (
    goal.length <= 8 &&
    !/(讨论|探索|回答|解释|整理|确认|生成|创作|补充|规划|分析|澄清|继续|构思|完善|推进|比较|选择|复盘|修改|改写)/u.test(
      goal,
    )
  ) {
    return true;
  }

  return false;
}

function detailLines(summary: TraceSummaryLike): string[] {
  const lines: string[] = [];

  const gate = stringValue(summary.first_blocking_gate);
  if (gate) lines.push(displayName("gate", gate));

  const reasonCodes = Array.isArray(summary.reason_codes) ? summary.reason_codes : [];
  for (const code of reasonCodes) {
    const key = stringValue(code);
    if (!key) continue;
    lines.push(displayName("reason_code", key));
  }

  const toolName = stringValue(summary.tool_name);
  const toolStatus = stringValue(summary.tool_status);
  if (toolName) {
    const label = displayName("tool", toolName);
    const dispatched = toolDispatchFact(summary);
    if (dispatched === false) {
      lines.push(TRACE.toolNotCalled(label));
    } else if (dispatched === true) {
      lines.push(
        toolStatus
          ? TRACE.toolWithStatus(label, toolStatusLabel(toolStatus))
          : TRACE.toolUsed(label),
      );
    }
  }

  lines.push(...profileExecutionLines(summary.tool_trace_refs));

  const recovery = stringValue(summary.recovery);
  if (recovery) lines.push(TRACE.recoveryApplied);

  // WR01c：使命从 detailLines 一句话行升级为独立结构化区块（missions），不再重复进明细行。
  lines.push(...aiMessageEnvelopeLines(summary.ai_message_envelope));
  lines.push(...memoryWindowLines(summary.memory_window));
  lines.push(...authoringHistoryLines(summary.authoring_history));
  lines.push(...replayIntegrityLines(summary));

  return unique(lines);
}

function profileExecutionLines(value: unknown): string[] {
  if (!Array.isArray(value)) return [];

  return value.flatMap((entry) => {
    const ref = objectValue(entry);
    if (ref?.trace_status !== "profile_execution") return [];
    const result = objectValue(ref.result_summary);
    if (!result) return [];

    const lines: string[] = [];
    const count = result.provider_call_count;
    if (typeof count === "number" && Number.isInteger(count) && count >= 0) {
      lines.push(TRACE.profileExecution.providerCalls(count));
    }
    const materials = result.material_count;
    if (typeof materials === "number" && Number.isInteger(materials) && materials >= 0) {
      lines.push(TRACE.profileExecution.materials(materials));
    }
    if (result.material_batch_fallback === true) lines.push(TRACE.profileExecution.batchFallback);
    if (Array.isArray(result.rules_evaluated) && Array.isArray(result.rules_skipped)) {
      lines.push(TRACE.profileExecution.coverage(result.rules_evaluated.length, result.rules_skipped.length));
      if (result.rules_skipped.length > 0) lines.push(TRACE.profileExecution.incompleteCoverage);
    }
    const findings = result.finding_count;
    if (typeof findings === "number" && Number.isInteger(findings) && findings >= 0) {
      lines.push(TRACE.profileExecution.findings(findings));
    }
    return lines;
  });
}

// B64：Why 面板与 writer/evaluator 同源说明——本轮事实是否按明确目标章过滤。
function memoryWindowLines(value: unknown): string[] {
  const window = objectValue(value);
  if (!window) return [];

  const applied = booleanValue(window.applied);
  const target = stringValue(window.target_chapter);
  const position = stringValue(window.position);

  if (applied === true)
    return [TRACE.memoryWindow.applied(target ?? TRACE.memoryWindow.unknownTarget)];
  if (position === "unknown_or_no_target") return [TRACE.memoryWindow.noTarget];
  return [];
}

function authoringHistoryLines(value: unknown): string[] {
  if (!Array.isArray(value)) return [];

  return value.flatMap((entry) => {
    const history = objectValue(entry);
    if (!history) return [];
    const summary = stringValue(history.summary);
    const omissions = stringArray(history.omissions).join("；");
    const sources = stringArray(history.source_names).join("、");
    return [
      summary ? TRACE.authoringHistory.summary(summary) : null,
      omissions ? TRACE.authoringHistory.omissions(omissions) : null,
      sources ? TRACE.authoringHistory.sources(sources) : null,
    ].filter((line): line is string => Boolean(line));
  });
}

function replayIntegrityLines(summary: TraceSummaryLike): string[] {
  const lines: string[] = [];
  const replayStatus = stringValue(summary.replay_result_status);
  const providerCalled = booleanValue(summary.replay_provider_called);

  if (replayStatus === "complete") lines.push(TRACE.replayComplete);
  if (replayStatus === "partial") lines.push(TRACE.replayPartial);
  if (providerCalled === false) lines.push(TRACE.replayNoProvider);

  return lines;
}

function aiMessageEnvelopeLines(value: unknown): string[] {
  const envelope = objectValue(value);
  if (!envelope) return [];

  const guidance = objectValue(envelope.turn_guidance_layer);
  const novelLayer = objectValue(envelope.novel_layer);
  const workState = objectValue(envelope.work_state_layer);
  const lines: string[] = [];

  const guidanceMode = stringValue(guidance?.guidance_mode);
  if (guidanceMode === "quality") lines.push(TRACE.guidance.qualityDiagnosis);

  const focus = stringArray(guidance?.element_focus).map(qualityFocusLabel);
  if (focus.length > 0) lines.push(TRACE.guidance.qualityFocus(focus.join("、")));

  const gates = stringArray(novelLayer?.quality_gates).map(qualityFocusLabel);
  if (gates.length > 0) lines.push(TRACE.guidance.qualityGates(gates.join("、")));

  const sources = workStateSources(workState?.context_refs);
  if (sources.length > 0) {
    lines.push(TRACE.guidance.workStateSources(sources.join("、")));
  }
  if (workStateMissing(workState)) {
    lines.push(TRACE.guidance.workStateMissing);
  }

  const missingQuestions = stringArray(guidance?.missing_questions);
  if (missingQuestions.some((question) => question.includes("正文片段"))) {
    lines.push(TRACE.guidance.missingLimit);
  }

  return lines;
}

function objectValue(value: unknown): TraceSummaryLike | null {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  return value as TraceSummaryLike;
}

function stringArray(value: unknown): string[] {
  if (!Array.isArray(value)) return [];

  return value.map((item) => stringValue(item)).filter((item): item is string => Boolean(item));
}

function workStateSources(value: unknown): string[] {
  if (!Array.isArray(value)) return [];

  const labels: string[] = [];
  for (const item of value) {
    const source = objectValue(item);
    const sourceType = stringValue(source?.source_type);
    if (!sourceType) continue;
    labels.push(displayName("context_source", sourceType));
  }

  return unique(labels);
}

function workStateMissing(workState: TraceSummaryLike | null): boolean {
  if (!workState) return true;
  return (
    missingStatus(workState.snapshot_summary) ||
    missingStatus(workState.chapter_state) ||
    missingStatus(workState.chapter_summary)
  );
}

function missingStatus(value: unknown): boolean {
  const object = objectValue(value);
  return stringValue(object?.status) === "missing";
}

function qualityFocusLabel(value: string): string {
  const labels: Record<string, string> = {
    conflict_pressure: "冲突压力",
    cost_visibility: "代价可见",
    reader_payoff: "读者回报",
    protagonist_agency: "主角能动性",
  };

  return labels[value] ?? "创作质量";
}

function unique(values: string[]): string[] {
  return [...new Set(values)];
}

function toolDispatchFact(summary: TraceSummaryLike): boolean | null {
  const count = objectValue(summary.execution_counts)?.tool_calls;
  if (typeof count === "number" && Number.isInteger(count) && count >= 0) return count > 0;

  const decision = stringValue(summary.decision_type);
  if (decision === "tool_dispatched") return true;
  if (decision === "tool_allowed") return false;
  return null;
}

function toolStatusLabel(status: string): string {
  return displayName("tool_status", status);
}

function stringValue(value: unknown): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function booleanValue(value: unknown): boolean | null {
  if (typeof value === "boolean") return value;
  if (value === "true") return true;
  if (value === "false") return false;
  return null;
}
