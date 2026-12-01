import { WORKBENCH } from "./copy";
import type { AgentEventData } from "./socket";
import type { WireTurnResult } from "./turnResultWire";

// 运行事件只有一个客户端视图；HTTP activity 与 WS 都归并到它，消息回执不持有事件。
export function isAgentEventData(event: unknown): event is AgentEventData {
  return (
    Boolean(event) &&
    typeof event === "object" &&
    typeof (event as AgentEventData).event_id === "string" &&
    typeof (event as AgentEventData).run_ref === "string" &&
    typeof (event as AgentEventData).event_type === "string" &&
    typeof (event as AgentEventData).visibility === "string" &&
    typeof (event as AgentEventData).summary === "string" &&
    typeof (event as AgentEventData).sequence === "number"
  );
}

export function mergeAgentRunEvents(
  current: AgentEventData[],
  incoming: AgentEventData[],
): AgentEventData[] {
  const byId = new Map<string, AgentEventData>();
  for (const event of [...current, ...incoming]) byId.set(event.event_id, event);
  return Array.from(byId.values()).sort((a, b) => {
    if (a.sequence !== b.sequence) return a.sequence - b.sequence;
    return (a.emitted_at ?? "").localeCompare(b.emitted_at ?? "");
  });
}

export function agentRunEventsFor(events: AgentEventData[], runId: string): AgentEventData[] {
  return events.filter((event) => event.run_ref === runId);
}
/**
 * Activity is partitioned by the actual persisted delivery identity, not the
 * number of assistant messages or their text. The remaining tail is owned by
 * exactly one current anchor. Events for unloaded deliveries stay in the map.
 */
export function partitionAgentRunActivity(events: AgentEventData[], runId: string) {
  const ordered = mergeAgentRunEvents([], agentRunEventsFor(events, runId));
  const deliveries = new Map<string, AgentEventData[]>();
  let tail: AgentEventData[] = [];
  for (const event of ordered) {
    tail.push(event);
    const identity = event.payload?.interaction_id;
    if (
      (event.event_type === "artifact_created" || event.event_type === "turn_result_ready") &&
      typeof identity === "string" &&
      identity.length > 0 &&
      !deliveries.has(identity)
    ) {
      deliveries.set(identity, tail);
      tail = [];
    }
  }
  return { deliveries, tail };
}

export type AgenticLoopPlanStepStatus = "pending" | "active" | "done" | "skipped";

export interface AgenticLoopPlanStep {
  stepRef: string;
  kind: "explore" | "act";
  status: AgenticLoopPlanStepStatus;
  description: string;
}

export interface AgenticLoopNarrativeEvent {
  key: string;
  eventType: string;
  label: string;
  narrative: string;
  sequence: number;
  streaming?: boolean;
}

export interface AgenticLoopReasoningFlow {
  planRef: string | null;
  planVersion: number | null;
  planSteps: AgenticLoopPlanStep[];
  narrativeEvents: AgenticLoopNarrativeEvent[];
}

// 判断正文只按已校验的 ProviderOutput 来源归属；同一 call 的不同字段互不接管。
function narrativeSourceKey(runId: unknown, value: unknown): string | null {
  const source = recordValue(value);
  const type = source?.source_type;
  if (type !== "provider_output" && type !== "provider_output_tool_narrative") return null;
  const identity = [
    runId,
    type,
    source?.provider_run_ref,
    source?.provider_call_ref,
    source?.provider_output_ref,
    source?.source_hash,
    source?.narrative_hash,
  ];
  if (type === "provider_output_tool_narrative") {
    identity.push(source?.tool_call_name, source?.tool_call_narrative_field);
  }
  if (!identity.every((part) => typeof part === "string" && part.trim() !== "")) return null;
  const range = recordValue(source?.source_byte_range);
  const start = range?.start;
  const length = range?.length;
  if (
    typeof start !== "number" ||
    !Number.isSafeInteger(start) ||
    start < 0 ||
    typeof length !== "number" ||
    !Number.isSafeInteger(length) ||
    length <= 0
  )
    return null;
  return JSON.stringify([...identity, start, length]);
}

function contentStreamSourceKey(runId: unknown, value: unknown): string | null {
  const source = recordValue(value);
  return source?.source_type === "provider_output" && narrativeSourceKey(runId, source) !== null
    ? JSON.stringify([runId, source.provider_run_ref, source.provider_call_ref])
    : null;
}

function deliveredNarrativeSources(results: ReadonlyArray<WireTurnResult>) {
  const sources = new Set<string>();
  const contentStreams = new Set<string>();
  for (const result of results) {
    if (!result.assistant_message?.text) continue;
    const record = recordValue(result.trace_summary?.reply_record);
    const source = record?.author_narrative_source;
    const key = narrativeSourceKey(result.agent_run?.run_id, source);
    if (key !== null) sources.add(key);
    const streamKey = contentStreamSourceKey(result.agent_run?.run_id, source);
    if (streamKey !== null) contentStreams.add(streamKey);
  }
  return { sources, contentStreams };
}

interface AgentRunDialogueStatusVisibility {
  status?: string | null;
  runMode?: string | null;
  triggerKind?: string | null;
  narrativeCount: number;
  planStepCount: number;
  pendingArtifactCount: number;
  draftCharCount?: number | null;
}

export function shouldShowAgentRunDialogueStatus({
  status,
  runMode,
  triggerKind,
  narrativeCount,
  planStepCount,
  pendingArtifactCount,
  draftCharCount,
}: AgentRunDialogueStatusVisibility): boolean {
  if (status !== "completed") return true;

  return (
    narrativeCount > 0 ||
    planStepCount > 0 ||
    pendingArtifactCount > 0 ||
    (draftCharCount ?? 0) > 0 ||
    runMode === "durable" ||
    triggerKind === "author_action"
  );
}

function stringPayloadValue(
  payload: Record<string, unknown> | undefined,
  key: string,
): string | null {
  const value = payload?.[key];
  return typeof value === "string" && value.trim() !== "" ? value.trim() : null;
}

function rawStringPayloadValue(
  payload: Record<string, unknown> | undefined,
  key: string,
): string | null {
  const value = payload?.[key];
  return typeof value === "string" && value !== "" ? value : null;
}

function numberPayloadValue(
  payload: Record<string, unknown> | undefined,
  key: string,
): number | null {
  const value = payload?.[key];
  return typeof value === "number" && Number.isFinite(value) ? value : null;
}

export function agentRunReasoningFlow(
  events: AgentEventData[],
  deliveredResults: ReadonlyArray<WireTurnResult> = [],
): AgenticLoopReasoningFlow {
  const delivered = deliveredNarrativeSources(deliveredResults);
  const reasoningEvents = events
    .filter(isAgenticLoopReasoningEvent)
    .sort((a, b) => a.sequence - b.sequence);
  const streamedEvents = streamedAuthorReasoningEvents(
    events,
    boundContentStreams(reasoningEvents, delivered.contentStreams),
  );
  const narrativeEvents = [
    ...streamedEvents,
    ...narrativeEventsFromReasoning(reasoningEvents, delivered.sources),
  ].sort((a, b) => a.sequence - b.sequence);
  const latestPlanEvent =
    [...reasoningEvents]
      .reverse()
      .find((event) => planStepsFromPayload(event.payload).length > 0) ?? null;
  return {
    planRef: latestPlanEvent ? stringPayloadValue(latestPlanEvent.payload, "plan_ref") : null,
    planVersion: latestPlanEvent
      ? numberPayloadValue(latestPlanEvent.payload, "plan_version")
      : null,
    planSteps: latestPlanEvent ? planStepsFromPayload(latestPlanEvent.payload) : [],
    narrativeEvents,
  };
}

// 46§9.4.4：活动行仅承担进行中指示。最后一个 tool_started 之后若没有对应的
// tool_completed / tool_failed，视为有进行中的工具动作；文案按工具类别取结构词
//（不叙述、不复述完成动作）。
const READING_TOOL_NAMES = new Set([
  "archive_read",
  "chapter_read",
  "character_roster",
  "context_assemble",
  "explore",
  "fact_inventory",
  "ledger_reconciliation",
  "memory_recall",
  "prose_search",
  "read_character",
  "session_adoptions",
  "session_transcript",
  "text_analysis",
  "work_profile",
]);

const DRAFTING_TOOL_NAMES = new Set([
  "character_design",
  "character_evolution",
  "maintain_chapter_structure",
  "plot_outline",
  "propose_work_profile_revision",
  "prose_writing",
  "revise_character_profile",
  "world_building",
]);

export type AgenticLoopActivityKind =
  | "drafting"
  | "reading"
  | "working"
  | "reasoning"
  | "reviewing";

// The same live call may be observed first through a chunk after reconnect.
// An observed terminal call cannot be reopened by a late chunk.
function activeProviderCalls(ordered: AgentEventData[]): Map<string, string | null> {
  const open = new Map<string, string | null>();
  const closed = new Set<string>();

  for (const event of ordered) {
    if (event.event_type !== "provider_progress") continue;
    const callRef =
      stringPayloadValue(event.payload, "provider_call_ref") ??
      stringPayloadValue(event.payload, "provider_run_ref");
    if (!callRef) continue;
    const key = JSON.stringify([event.run_ref, callRef]);
    const reasons = Array.isArray(event.reason_codes) ? event.reason_codes : [];
    if (
      reasons.some((code) =>
        ["provider_final_output", "provider_error", "provider_cancelled"].includes(String(code)),
      )
    ) {
      open.delete(key);
      closed.add(key);
      continue;
    }
    if (closed.has(key)) continue;
    const chunkLength = event.payload?.chunk_content_length;
    const actualChunk =
      reasons.includes("provider_chunk") &&
      typeof chunkLength === "number" &&
      Number.isSafeInteger(chunkLength) &&
      chunkLength > 0;
    if (reasons.includes("provider_started") || actualChunk) {
      open.set(key, stringPayloadValue(event.payload, "purpose") ?? open.get(key) ?? null);
    }
  }

  return open;
}

export function activeToolActivity(events: AgentEventData[]): AgenticLoopActivityKind | null {
  const ordered = [...events].sort((a, b) => a.sequence - b.sequence);
  let active: AgentEventData | null = null;
  let terminal = false;

  for (const event of ordered) {
    if (event.event_type === "tool_started") active = event;
    if (["tool_completed", "tool_failed"].includes(event.event_type)) active = null;
    if (["run_completed", "run_failed", "run_cancelled"].includes(event.event_type)) {
      active = null;
      terminal = true;
    }
  }

  if (terminal) return null;

  const providerCalls = activeProviderCalls(ordered);
  if ([...providerCalls.values()].includes("evaluator")) return "reviewing";

  if (active) {
    const toolName = stringPayloadValue(active.payload, "tool_name") ?? "";
    if (READING_TOOL_NAMES.has(toolName)) return "reading";
    if (DRAFTING_TOOL_NAMES.has(toolName)) return "drafting";
    return "working";
  }

  // 工具窗口之外：AI 接口调用进行中（计划结构化、回应生成、模型思考期）。
  return providerCalls.size > 0 ? "reasoning" : null;
}

function isAgenticLoopReasoningEvent(event: AgentEventData): boolean {
  if (event.visibility !== "author") return false;

  if (event.event_type === "judgment_decided") {
    return (
      stringPayloadValue(event.payload, "author_narrative") !== null &&
      narrativeSourceKey(event.run_ref, event.payload?.author_narrative_source) !== null
    );
  }

  if (
    ![
      "plan_drafted",
      "plan_revised",
      "exploration_observed",
      "evaluation_made",
      "mission_derived",
    ].includes(event.event_type)
  ) {
    return false;
  }
  if (stringPayloadValue(event.payload, "author_narrative") !== null) return true;
  // 判断纪元探索观察（ADR-0025 CP5a）：机械检索的结构词摘要（无模型叙事，
  // N-NARR 叙事族不适用），以事件 summary 渲染探索状态行。
  return event.event_type === "exploration_observed" && typeof event.summary === "string";
}

function narrativeEventsFromReasoning(
  events: AgentEventData[],
  delivered: ReadonlySet<string>,
): AgenticLoopNarrativeEvent[] {
  const owned = new Set(delivered);
  return events.flatMap((event) => {
    const source = narrativeSourceKey(event.run_ref, event.payload?.author_narrative_source);
    if (source !== null) {
      if (owned.has(source)) return [];
      owned.add(source);
    }
    return [
      {
        key: event.event_id,
        eventType: event.event_type,
        label: WORKBENCH.agenticLoopEventLabels[event.event_type] ?? event.event_type,
        narrative: rawStringPayloadValue(event.payload, "author_narrative") ?? event.summary ?? "",
        sequence: event.sequence,
      },
    ];
  });
}

function streamSourceKey(event: AgentEventData): string {
  return JSON.stringify([
    event.run_ref,
    rawStringPayloadValue(event.payload, "provider_run_ref") ??
      rawStringPayloadValue(event.payload, "provider_call_ref") ??
      event.event_id,
    rawStringPayloadValue(event.payload, "provider_call_ref") ??
      rawStringPayloadValue(event.payload, "provider_run_ref") ??
      event.event_id,
  ]);
}

function streamedAuthorReasoningEvents(
  events: AgentEventData[],
  boundContentSources: ReadonlySet<string>,
): AgenticLoopNarrativeEvent[] {
  const ended = new Set(
    events
      .filter(
        (event) =>
          event.event_type === "provider_progress" &&
          (event.reason_codes ?? []).some((code) =>
            ["provider_final_output", "provider_error", "provider_cancelled"].includes(code),
          ),
      )
      .map(streamSourceKey),
  );
  const groups = new Map<string, { sequence: number; parts: string[] }>();
  for (const event of events
    .filter(isAuthorReasoningDeltaEvent)
    .sort((a, b) => a.sequence - b.sequence)) {
    const groupKey = streamSourceKey(event);
    if (boundContentSources.has(groupKey)) continue;
    const delta = rawStringPayloadValue(event.payload, "author_narrative_delta");
    if (delta === null) continue;
    const group = groups.get(groupKey) ?? { sequence: event.sequence, parts: [] };
    group.parts.push(delta);
    groups.set(groupKey, group);
  }
  return [...groups.entries()]
    .map(([key, group]) => ({
      key: `stream:${key}`,
      eventType: "provider_progress",
      label: WORKBENCH.agenticLoopEventLabels.provider_progress ?? "推理",
      narrative: group.parts.join(""),
      sequence: group.sequence,
      streaming: !ended.has(key),
    }))
    .filter((event) => event.narrative.trim() !== "");
}

export interface AgentRunProseStream {
  /** 已到达的正文增量拼接结果（作者可见预览，未保存）。 */
  text: string;
  /** 是否仍在生成（run 非终态且已有正文增量）。 */
  active: boolean;
  key: string | null;
}

function proseStreamGroupKey(event: AgentEventData): string {
  return (
    rawStringPayloadValue(event.payload, "provider_call_ref") ??
    rawStringPayloadValue(event.payload, "provider_run_ref") ??
    event.run_ref
  );
}

function hasDeliveredProseCall(
  event: AgentEventData,
  results: ReadonlyArray<WireTurnResult>,
): boolean {
  const callRef = rawStringPayloadValue(event.payload, "provider_call_ref");
  if (callRef === null) return false;

  return results.some((result) => {
    if (result.agent_run?.run_id !== event.run_ref) return false;
    return [
      ...(result.adoption_state?.pending ?? []),
      ...(result.adoption_state?.resolved ?? []),
    ].some((artifact) => {
      const items = recordValue(recordValue(artifact)?.payload)?.items;
      return (
        Array.isArray(items) &&
        items.some((item) => recordValue(item)?.provider_call_ref === callRef)
      );
    });
  });
}

/**
 * 正文流式预览（B71 / 双向审核：正文 token 流开放）：
 * 写作类 Provider 的 JSON 流经后端 `AuthorProseStream` 提取出 `author_content_delta`，
 * 这里按当前最新 provider_call 累加成作者可见的正文预览；候选卡已交付或终态后不重复占屏。
 */
export function agentRunProseStream(
  events: AgentEventData[],
  runStatus?: string | null,
  deliveredResults: ReadonlyArray<WireTurnResult> = [],
): AgentRunProseStream {
  const relevant = events.filter(isAuthorContentDeltaEvent).sort((a, b) => a.sequence - b.sequence);
  if (relevant.length === 0) {
    return { text: "", active: false, key: null };
  }

  const terminal = ["completed", "failed", "cancelled"].includes(String(runStatus ?? ""));
  if (terminal || hasDeliveredProseCall(relevant.at(-1)!, deliveredResults)) {
    return { text: "", active: false, key: null };
  }

  const latestGroupKey = proseStreamGroupKey(relevant.at(-1)!);
  const currentCallEvents = relevant.filter(
    (event) => proseStreamGroupKey(event) === latestGroupKey,
  );
  const parts = currentCallEvents
    .map((event) => rawStringPayloadValue(event.payload, "author_content_delta"))
    .filter((delta): delta is string => delta !== null);

  const text = parts.join("");

  return {
    text,
    active: text.trim() !== "" && runStatus !== undefined && !terminal,
    key: currentCallEvents.at(-1)?.event_id ?? null,
  };
}

function isAuthorContentDeltaEvent(event: AgentEventData): boolean {
  return (
    event.event_type === "provider_progress" &&
    rawStringPayloadValue(event.payload, "author_content_delta") !== null
  );
}

function isAuthorReasoningDeltaEvent(event: AgentEventData): boolean {
  if (event.visibility !== "author") return false;

  return (
    event.event_type === "provider_progress" &&
    rawStringPayloadValue(event.payload, "author_narrative_delta") !== null
  );
}

function boundContentStreams(
  events: AgentEventData[],
  delivered: ReadonlySet<string>,
): Set<string> {
  const refs = new Set(delivered);
  for (const event of events) {
    const key = contentStreamSourceKey(event.run_ref, event.payload?.author_narrative_source);
    if (key !== null) refs.add(key);
  }
  return refs;
}

function planStepsFromPayload(payload: Record<string, unknown> | undefined): AgenticLoopPlanStep[] {
  const value = payload?.plan_steps;
  if (!Array.isArray(value)) return [];

  return value
    .map((item) => recordValue(item))
    .filter((item): item is Record<string, unknown> => item !== null)
    .map((item) => {
      const stepRef = stringRecordValue(item, "step_ref");
      const description = stringRecordValue(item, "description");
      if (!stepRef || !description) return null;

      return {
        stepRef,
        kind: stringRecordValue(item, "kind") === "act" ? "act" : "explore",
        status: normalizePlanStepStatus(stringRecordValue(item, "status")),
        description,
      };
    })
    .filter((item): item is AgenticLoopPlanStep => item !== null);
}

function normalizePlanStepStatus(status: string | null): AgenticLoopPlanStepStatus {
  if (status === "active" || status === "done" || status === "skipped") return status;
  return "pending";
}

function recordValue(value: unknown): Record<string, unknown> | null {
  return value && typeof value === "object" && !Array.isArray(value)
    ? (value as Record<string, unknown>)
    : null;
}

function stringRecordValue(
  record: Record<string, unknown> | null | undefined,
  key: string,
): string | null {
  const value = record?.[key];
  return typeof value === "string" && value.trim() !== "" ? value.trim() : null;
}
