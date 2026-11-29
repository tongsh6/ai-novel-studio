import { displayName } from "./authorVisible";
import { TRACE } from "./copy";
import {
  booleanValue,
  objectValue,
  stringArray,
  stringValue,
  unique,
  type TraceSummaryLike,
} from "./traceViewValues";

// Project only the recorded request envelope and material-selection facts.
export function aiMessageEnvelopeLines(value: unknown): string[] {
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
