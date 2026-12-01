import { displayCodes, displayName } from "./authorVisible";
import { TRACE } from "./copy";
import {
  booleanValue,
  objectValue,
  stringArray,
  stringValue,
  unique,
  type TraceSummaryLike,
} from "./traceViewValues";

const KNOWN_CONTEXT_SOURCES = new Set(displayCodes("context_source"));
const INTERNAL_NOTE_TOKEN = /(trace_|ctx_|mem_|chapter:|memory:|character:|pcall:|prun:)/i;

// B64：Why 面板与 writer/evaluator 同源说明——本轮事实是否按明确目标章过滤。
export function memoryWindowLines(value: unknown): string[] {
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

// VS-00C / 06 §5.3：省略说明（OmissionNote.author_safe_summary）。
export function omissionNoteLines(value: unknown): string[] {
  const notes = stringArray(value);
  if (notes.length === 0) return [];

  const lines: string[] = [];
  for (const raw of notes) {
    const trimmed = raw.trim().replace(/。$/u, "");
    if (!trimmed || INTERNAL_NOTE_TOKEN.test(trimmed)) continue;
    const colonIdx = trimmed.indexOf("：");
    let normalized = trimmed;
    if (colonIdx > 0) {
      const head = trimmed.slice(0, colonIdx).trim();
      const tail = trimmed.slice(colonIdx + 1).trim();
      if (KNOWN_CONTEXT_SOURCES.has(head)) {
        normalized = `${displayName("context_source", head)}：${tail}`;
      }
    }
    lines.push(TRACE.omissionPrefix(normalized));
  }
  return unique(lines);
}

// B39 / B87：Base 与按需求证观察计数及 used_context_refs 越界核对（仅展示计数与结论，不暴露内部 ref）。
export function evidenceUsageLines(summary: TraceSummaryLike): string[] {
  const lines: string[] = [];
  const hasBase = Array.isArray(summary.request_base_refs);
  const hasObs = Array.isArray(summary.request_observation_refs);
  if (hasBase || hasObs) {
    const baseCount = hasBase ? (summary.request_base_refs as unknown[]).length : 0;
    const obsCount = hasObs ? (summary.request_observation_refs as unknown[]).length : 0;
    if (baseCount > 0 || obsCount > 0) {
      lines.push(TRACE.evidenceUsage.supplyCounts(baseCount, obsCount));
    }
  }

  const unboundCount = Array.isArray(summary.unbound_context_refs)
    ? summary.unbound_context_refs.length
    : 0;
  const validation = stringValue(summary.used_context_refs_validation);
  if (unboundCount > 0 || validation === "all_unbound" || validation === "partial") {
    lines.push(TRACE.evidenceUsage.unboundDetected(Math.max(unboundCount, 1)));
  } else if (validation === "ok" && Array.isArray(summary.used_context_refs)) {
    lines.push(TRACE.evidenceUsage.usedValid(summary.used_context_refs.length));
  } else if (validation === "unknown") {
    lines.push(TRACE.evidenceUsage.unknown);
  } else if (validation === "no_claim") {
    lines.push(TRACE.evidenceUsage.noClaim);
  }
  if (
    Array.isArray(summary.execution_source_observation_refs) &&
    summary.execution_source_observation_refs.length > 0
  ) {
    lines.push(
      TRACE.evidenceUsage.executionSource(summary.execution_source_observation_refs.length),
    );
  }

  return lines;
}

// VS-00E CP2：正文质量复核状态留痕。
export function qualityReviewTraceLines(summary: TraceSummaryLike): string[] {
  const status = stringValue(summary.quality_review_status);
  const policyAction = stringValue(summary.quality_policy_action);
  if (!status && !policyAction) return [];

  if (status === "unavailable" || policyAction === "quality_review_unavailable") {
    return [TRACE.qualityReview.unavailable];
  }
  if (status === "completed") {
    if (policyAction === "proceed") return [TRACE.qualityReview.passed];
    return [TRACE.qualityReview.warnings];
  }
  return [];
}

// AU-07 / TraceReplayService：综合 trace_summary 与 /replay 的 replay_report 生成回放说明。
export function replayReportLines(
  summary: TraceSummaryLike,
  replayReport?: TraceSummaryLike | null,
): string[] {
  const lines: string[] = [];
  const report = objectValue(replayReport);
  const replayStatus =
    stringValue(report?.result_status) ?? stringValue(summary.replay_result_status);
  const providerCalled =
    booleanValue(report?.provider_called) ?? booleanValue(summary.replay_provider_called);

  if (replayStatus === "complete") lines.push(TRACE.replayComplete);
  if (replayStatus === "partial") lines.push(TRACE.replayPartial);
  if (providerCalled === false) lines.push(TRACE.replayNoProvider);

  const missingRefs = stringArray(report?.missing_trace_refs);
  if (missingRefs.length > 0) {
    const labels = unique(
      missingRefs.map((ref) => TRACE.replayMissing.labels[ref] ?? TRACE.replayMissing.fallback),
    );
    lines.push(TRACE.replayMissing.prefix(labels.join("、")));
  }

  return lines;
}
