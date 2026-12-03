// B71 纯场景判据：只消费外部采集的结构化事实，不做文件/DB I/O。
//
// 这里集中四类判定：全章核对请求、续航/角色的原生调用阶段、计划/canon 结果、
// 作者可见结果与 Why 面板。缺失字段或不合法形状必须让对应检查为 false，
// 不能以空集合、默认值或备用字段代签。
import { isDeepStrictEqual } from "node:util";
import { createHash } from "node:crypto";
import { scanAuthorVisibleTexts } from "../author_visible/leak_scan.mjs";
import { frameBody } from "./scenario_evidence.mjs";
import { compareAuthoringCanonSnapshots } from "./authoring_canon_evidence.mjs";
import { canonicalReplyForProviderCall, canonicalRequestBindingsForProviderCall } from "./authoring_call_evidence.mjs";
import { writerArtifactMatch } from "./authoring_pending_evidence.mjs";
import { providerFreeInterval } from "./authoring_planning_evidence.mjs";
import {
  observationRefOf,
  requestFactsFromBody,
  requestFactsFromRecord,
} from "./authoring_request_facts.mjs";

const same = (left, right) => JSON.stringify(left) === JSON.stringify(right);
const list = (value) => (Array.isArray(value) ? value : []);
const text = (value) => (typeof value === "string" ? value : "");

// 作者可见文案内部 token 检查的唯一实现来自 `author_visible/leak_scan.mjs`
// （同一数据源 SSOT，全类别扫描），不再逐场景维护手写 token 列表。
const authorVisibleCopySafe = (values) =>
  scanAuthorVisibleTexts(values.map((value) => text(value))).ok;

export const LAST_PAGE_ANCHOR = "井底浮现第七枚手印";

// ── 全章核对请求 ──────────────────────────────────────────────────────────────

// 记录 → 实际 source format 的请求事实。fixture IR 与真实原生 wire 都按各自格式
// 读取；未知/退役/坏 body 保留为不可判定项，不静默过滤成空集合。
export function requestFacts(records, turnId) {
  return requestFactsOf(records)
    .filter((facts) => String(facts.record?.turn_id ?? "") === turnId);
}

export function requestFactsOf(records) {
  return list(records).map((record) => requestFactsFromRecord(record));
}

// 原始 body 只作为事实的只读快照交给既有纯判据；调用方需要可读性时用 requestFactsOf。
export function requestBodies(records, turnId) {
  return requestFacts(records, turnId)
    .filter((facts) => facts.ok)
    .map((facts) => facts.rawBody);
}

export function requestBodiesOf(records) {
  return requestFactsOf(records)
    .filter((facts) => facts.ok)
    .map((facts) => facts.rawBody);
}

function parseJson(value) {
  try {
    return JSON.parse(value);
  } catch {
    return null;
  }
}

function isObject(value) {
  return Boolean(value) && typeof value === "object" && !Array.isArray(value);
}

function nonBlankId(value) {
  return typeof value === "string" && value.trim() !== "";
}

// 七字段 wire 只由共享 request reader 解析；场景只消费还原的 typed canonical 视图。
function toolResult(message) {
  if (!isObject(message) || message.role !== "tool" || typeof message.content !== "string") return null;
  const facts = requestFactsFromBody({ messages: [message] });
  return facts.ok && facts.malformedToolMessages === 0 ? facts.toolResults[0]?.payload ?? null : null;
}

export function observation(message) {
  const payload = toolResult(message);
  return payload?.type === "observation" ? payload : null;
}

export function observationQuery(payload) {
  if (!payload || !payload.content) return null;
  const query = parseJson(payload.content.query);
  if (query === null || typeof query !== "object" || Array.isArray(query)) return null;
  return query;
}

// 一条消息只归类一次：assistant 贡献有序调用，tool 贡献响应，其它角色不参与绑定。
// 畸形 tool_calls/结果在 facts 中显式计数，不能经 list() 降级为空集合。
function exchangeMessage(message) {
  const calls = list(message.toolCalls).map((call, index) => {
    if (!isObject(call) || !nonBlankId(call.callId)) return null;
    return { id: call.callId, index };
  });
  const responses = list(message.toolResults).map((result) => ({
    index: message.index,
    message: result.raw,
    type: result.type,
    payload: result.payload,
    toolCallId: result.toolCallId,
    callId: result.callId,
  }));
  return {
    calls: calls.filter(Boolean),
    responses,
    malformed: calls.some((call) => call === null),
  };
}

// 顺序消费：响应只对照此前消息中已出现的调用，未来调用不能回填因果。
function responsesBoundInOrder(parsed) {
  const seenCalls = [];
  return parsed.every((entry) => {
    seenCalls.push(...entry.calls);
    return entry.responses.every((response) => {
      const matches = seenCalls.filter(
        (call) => call.id === response.toolCallId && call.id === response.callId,
      );
      return matches.length === 1;
    });
  });
}

// 单一纯 exchange 索引：每个请求按 source format 读取一次，按原消息顺序记录调用与结果。
// 未知、畸形或重复响应使该请求不可判定，而不是被 filter 丢弃。
function requestExchange(facts) {
  const parsed = list(facts.messageFacts).map((message) => exchangeMessage(message));
  const calls = parsed.flatMap((entry) => entry.calls);
  const responses = parsed.flatMap((entry) => entry.responses);
  const unique = (values) => new Set(values).size === values.length;
  return {
    calls,
    responses,
    valid:
      facts.ok &&
      facts.malformedCalls === 0 &&
      facts.malformedToolMessages === 0 &&
      !parsed.some((entry) => entry.malformed) &&
      unique(calls.map((call) => call.id)) &&
      unique(responses.map((response) => response.callId)) &&
      responsesBoundInOrder(parsed),
  };
}

function requestExchanges(factsList) {
  return list(factsList).map((facts) => ({ facts, ...requestExchange(facts) }));
}

function observationsOf(exchanges) {
  return exchanges.flatMap(({ facts, responses }) =>
    responses
      .filter(({ type }) => type === "observation")
      .map(({ message, payload }) => ({ facts, message, payload })),
  );
}

function continuationFacts(observations) {
  const previousIndex = observations.findIndex(({ payload }) => payload.next_offset === 6000);
  if (previousIndex < 0) return { previous: null, continuation: null, query: null };
  const previous = observations[previousIndex].payload;
  const found = observations
    .slice(previousIndex + 1)
    .find(({ payload }) => {
      const query = observationQuery(payload);
      return query !== null && query.offset === previous.next_offset;
    });
  const continuation = found ? found.payload : null;
  return { previous, continuation, query: observationQuery(continuation) };
}

function observationsLinkedAndEnough(exchanges, observations) {
  return observations.length >= 2 && exchanges.every((exchange) => exchange.valid);
}

// 续调用必须是前一真实请求之后追加的原调用；不能从未来请求或任意旧 Scope 借资格。
function continuationRequestContext(exchanges, continuation) {
  const index = exchanges.findIndex((exchange) =>
    exchange.responses.some((response) => response.payload === continuation));
  if (index < 1) return null;
  const exchange = exchanges[index];
  const supplied = exchanges[index - 1];
  const calls = list(exchange.facts.toolCalls).filter((call) => call.callId === continuation.call_id);
  const call = calls.length === 1 ? calls[0] : null;
  const previous = supplied.responses.filter((response) => response.type === "observation").at(-1);
  const scope = list(supplied.facts.scopeMessages).at(-1);
  const suppliedMessages = list(supplied.facts.messages);
  if (!exchange.valid || !supplied.valid || !call || !previous || !scope ||
      call.messageIndex !== suppliedMessages.length || scope.index <= previous.index ||
      !same(list(exchange.facts.messages).slice(0, call.messageIndex), suppliedMessages)) return null;
  const argumentsValue = typeof call.arguments === "string" ? parseJson(call.arguments) : call.arguments;
  return { call, argumentsValue, previous: previous.payload, exploration: scope.scopeContent?.operation?.exploration };
}

function continuationQueryIsVerbatim(exchanges, previous, continuation, query) {
  if (!previous || !continuation || !query || !nonBlankId(query.chapter_ref) ||
      query.offset !== previous.next_offset) return false;
  const context = continuationRequestContext(exchanges, continuation);
  if (!context || !isDeepStrictEqual(context.previous, previous)) return false;
  const { call, argumentsValue, exploration } = context;
  const budget = exploration?.budget;
  const target = budget?.continuation;
  const chapterRef = query.chapter_ref;
  return previous.status === "ok" && continuation.status === "ok" &&
    previous.content?.tool === "chapter_read" && continuation.content?.tool === "chapter_read" &&
    previous.coverage?.chapter_ref === chapterRef && continuation.coverage?.chapter_ref === chapterRef &&
    previous.coverage?.prose_range?.end === previous.next_offset &&
    list(previous.source_refs).includes(chapterRef) && list(continuation.source_refs).includes(chapterRef) &&
    isObject(previous.versions) && Object.keys(previous.versions).length > 0 &&
    isDeepStrictEqual(previous.versions, continuation.versions) &&
    exploration?.allowed === true && list(exploration.tools).includes("chapter_read") &&
    budget?.["open?"] === true && budget["continuation_open?"] === true &&
    target?.tool === "chapter_read" && target.chapter_ref === chapterRef &&
    target.next_offset === previous.next_offset &&
    target.read_end === previous.coverage.prose_range.end &&
    target.total === previous.coverage.prose_total_chars &&
    call.name === "judgment_decision" && argumentsValue?.action === "explore" &&
    argumentsValue.explore_request?.tool === "chapter_read" &&
    argumentsValue.explore_request?.query === continuation.content.query;
}

function chapterRefObserved(continuation, query) {
  if (!query) return false;
  return Array.isArray(continuation.source_refs) && continuation.source_refs.includes(query.chapter_ref);
}

function scopeReflectsExplorationGrant(finalScope) {
  const exploration = finalScope?.scopeContent?.operation?.exploration;
  const budget = exploration?.budget;
  const remaining = budget?.remaining_tool_calls;
  if (!Number.isInteger(remaining) || remaining < 0 || !Array.isArray(exploration.tools)) return false;
  const open = remaining > 0;
  return budget["open?"] === open && exploration.allowed === open &&
    (open ? exploration.tools.includes("chapter_read") : exploration.tools.length === 0) &&
    finalScope.versions.change_reason === (open ? "run_scope_refreshed" : "exploration_budget_exhausted");
}

function applicationBaseIsClean(bases) {
  return bases.length > 0 && bases.every((message) => !text(message.text).includes(LAST_PAGE_ANCHOR));
}

function nativeRequestMeasurement(factsList, observations, previous, continuation, query) {
  return {
    request_count: factsList.length,
    unreadable_request_count: factsList.filter((facts) => !facts.ok).length,
    observation_count: observations.length,
    continuation_call_id: continuation ? continuation.call_id : null,
    continuation_chapter_ref: query ? query.chapter_ref ?? null : null,
    continuation_next_offset: previous ? previous.next_offset : null,
  };
}

function normalizeRequestFacts(input) {
  return list(input).map((entry) =>
    entry && entry.format !== undefined && entry.rawBody !== undefined
      ? entry
      : requestFactsFromBody(entry));
}

function strictRequestPrefix(factsList) {
  return factsList.slice(1).every((facts, index) => {
    const previous = factsList[index];
    if (!facts?.ok || !previous?.ok) return false;
    const previousMessages = list(previous.messages);
    return (
      same(list(facts.messages).slice(0, previousMessages.length), previousMessages) &&
      same(facts.tools, previous.tools)
    );
  });
}

export function nativeRequestChecks(input) {
  const factsList = normalizeRequestFacts(input);
  const exchanges = requestExchanges(factsList);
  const observations = observationsOf(exchanges);
  const { previous, continuation, query } = continuationFacts(observations);
  const finalScope = list(factsList.at(-1)?.scopeMessages).at(-1) ?? null;
  const bases = factsList.flatMap((facts) => list(facts.applicationBases));

  return {
    checks: {
      at_least_three_native_model_calls: factsList.length >= 3 && factsList.every((facts) => facts.ok),
      every_observation_links_original_tool_call: observationsLinkedAndEnough(exchanges, observations),
      continuation_observation_has_next_offset: Boolean(previous && continuation),
      continuation_query_is_verbatim: continuationQueryIsVerbatim(exchanges, previous, continuation, query),
      observation_has_real_chapter_ref: chapterRefObserved(continuation, query),
      request_messages_keep_strict_prefix: strictRequestPrefix(factsList),
      latest_scope_reflects_exploration_grant: scopeReflectsExplorationGrant(finalScope),
      application_base_does_not_duplicate_observation: applicationBaseIsClean(bases),
    },
    measured: nativeRequestMeasurement(factsList, observations, previous, continuation, query),
    terminalExchange: exchanges.at(-1) ?? null,
  };
}

// ── 续航/角色的真实请求阶段 ────────────────────────────────────────────────────

export function bodyToolNames(body) {
  if (!body) return [];
  return list(body.tools)
    .filter((tool) => tool !== null && tool !== undefined)
    .map((tool) => (tool.name ?? (tool.function ? tool.function.name : undefined)))
    .filter(Boolean);
}

function canonicalToolCalls(message) {
  return list(message?.blocks)
    .filter((block) => block?.type === "tool_call")
    .map((block) => ({ id: block.call_id ?? null, name: block.name ?? null }));
}

function wireToolCalls(message) {
  if (message?.tool_calls !== undefined && !Array.isArray(message.tool_calls)) {
    return [{ id: null, name: null }];
  }
  return list(message?.tool_calls).map((call) => {
    // 空调用是坏证据：保留为不可匹配的占位，让阶段顺序失败而不是静默丢弃。
    if (!call) return { id: null, name: null };
    return {
      id: call.id ?? null,
      name: call.function ? call.function.name ?? call.name : call.name,
    };
  });
}

function messageToolCalls(message) {
  return Array.isArray(message?.blocks)
    ? canonicalToolCalls(message)
    : wireToolCalls(message);
}

export function nativeCalls(messages) {
  return list(messages).flatMap((message) => messageToolCalls(message).map((call) => call.name))
    .filter(Boolean);
}

export function resultBlocks(messages, type) {
  return list(messages).flatMap((message) => {
    if (Array.isArray(message?.blocks)) {
      return message.blocks.filter((block) => block?.type === type);
    }
    const payload = toolResult(message);
    return payload?.type === type ? [payload] : [];
  });
}

export function canonicalCalls(messages) {
  return list(messages).flatMap((message) =>
    list(message?.blocks)
      .filter((block) => block?.type === "tool_call")
      .map((block) => block.name),
  );
}

export function canonicalValidations(messages) {
  return list(messages).flatMap((message) =>
    list(message?.blocks).filter((block) => block?.type === "validation_result"),
  );
}

function persistedStageCalls(messages) {
  return list(messages).flatMap((message) => {
    if (!message) return [];
    return list(message.blocks)
      .filter((block) => block && block.type === "tool_call")
      .map((block) => ({ id: block.call_id, name: block.name }));
  });
}

function observedStageCalls(qualityMessages) {
  return list(qualityMessages).flatMap((message) => messageToolCalls(message));
}

export function nativeStageHistoryPreserved(messages, qualityMessages) {
  const all = persistedStageCalls(messages);
  const before = observedStageCalls(qualityMessages);
  const qualityIndex = all.findIndex(call => call.name === "report_quality_findings");
  return qualityIndex > 0 && all.filter(call => call.name === "report_quality_findings").length === 1 &&
    before.at(-1)?.name === "prose_writing" && before.every(call => nonBlankId(call.id)) &&
    isDeepStrictEqual(all.slice(0, qualityIndex), before);
}

const strictPrefix = (previous, next) => previous?.ok && next?.ok &&
  isDeepStrictEqual(list(next.messages).slice(0, previous.messages.length), previous.messages);

function requestResults(facts, type) {
  return list(facts?.toolResults).filter(result => result.type === type).map(result => result.payload);
}

function passedValidationBoundary(result) {
  return result?.status === "passed" && result.detail?.execution_authorized === false &&
    result.detail?.canon_written === false;
}

function exactReceipt(results, callId, reason, checkBoundary = false) {
  const linked = results.filter(result => result.call_id === callId);
  return nonBlankId(callId) && linked.length === 1 && linked[0].status === "passed" &&
    linked[0].reason_code === reason && (!checkBoundary || passedValidationBoundary(linked[0]));
}

function single(values) {
  return values.length === 1 ? values[0] : null;
}

function timeoutDiagnostics(response) {
  if (!response) return null;
  const body = response.body;
  if (response.status === "error" && body?.error?.type === "timeout") return body.error.details;
  if (response.status === 0 && body?.source === "event_stream") return body.diagnostics;
  return null;
}

function timeoutIdentity(record) {
  const details = timeoutDiagnostics(record.response);
  if (!["stream_interrupted", "deadline"].includes(details?.timeout_kind)) return null;
  const partial = details.observed_tool_call;
  return partial?.name === "prose_writing" && nonBlankId(partial.id) ? partial : null;
}

function responseCalls(record) {
  const response = record?.response;
  if (!response || !(response.status === "ok" || (response.status >= 200 && response.status < 300))) return [];
  return list(response.body?.tool_calls).filter(isObject).map(call => typeof call.arguments === "string"
    ? { ...call, arguments: parseJson(call.arguments) } : call);
}

function nativeProseItemOrder(record) {
  const call = single(responseCalls(record));
  if (call?.name !== "prose_writing") return null;
  const items = list(call.arguments?.items);
  const valid = items.every(item =>
    nonBlankId(item.item_id) && typeof item.title === "string" && typeof item.body === "string");
  return valid ? items.map(item => item.item_id) : null;
}

export function recoveredProseMatches(artifact, records, providerCallRef) {
  if (artifact?.artifact_type !== "prose_fragment" || artifact.adoption_status !== "TENTATIVE") return false;
  const match = writerArtifactMatch({artifact, records});
  if (!match.ok || match.provider_call_ref !== providerCallRef) return false;

  const record = records.find(entry => entry.provider_call_ref === providerCallRef);
  const deliveredOrder = artifact.payload.items.map(item => item.item_id);
  return isDeepStrictEqual(nativeProseItemOrder(record), deliveredOrder);
}

function failedOutputMatches(errors, measured) {
  const failed = single(errors.filter(row => row.provider_call_ref === measured.failed_provider_call_ref));
  if (!failed || !nonBlankId(measured.failed_provider_run_ref)) return false;
  const reason = parseJson(failed.error_summary);
  return isDeepStrictEqual([failed.id, failed.output_status, reason?.type],
    [measured.failed_provider_run_ref, "error", "timeout"]);
}

function recoveredDeliveryPersisted(run, measured) {
  const artifact = single(pendingArtifacts(run.completed));
  if (!artifact || !nonBlankId(artifact.artifact_id)) return false;
  const deliveries = run.results.flatMap(pendingArtifacts).map(candidate => candidate.artifact_id);
  const expected = [artifact.artifact_id];
  const truth = run.completed.truthfulness ?? {};
  return isDeepStrictEqual(deliveries, expected) && isDeepStrictEqual(run.history.pending, expected) &&
    truth.artifact_adopted === false && truth.production_write_performed === false &&
    recoveredProseMatches(artifact, run.calls.records, measured.prose_provider_call_ref);
}

export function continuationDeliveryChecks(run, measured, errors, driver) {
  return {
    failed_provider_output_is_same_native_timeout: failedOutputMatches(errors, measured),
    terminal_result_matches_native_driver: isDeepStrictEqual(
      [driver.run_id, driver.turn_id, driver.parent_turn_id],
      [run.runId, run.completed.turn_id, run.facts.turnId]),
    exactly_one_persisted_prose_delivery: recoveredDeliveryPersisted(run, measured),
  };
}

// 响应的 id 可能由供应商跨轮复用。按 pcall/prun 找到所属 assistant，再关联真实原生 id。
function canonicalCallFor(durable, request, call) {
  const owner = canonicalReplyForProviderCall(request.record, durable);
  if (!owner || !call || !nonBlankId(call.id)) return null;
  return single(list(owner.blocks).filter(block => block.type === "tool_call" && block.name === call.name &&
    (block.provider_call_id ?? block.call_id) === call.id));
}

const planReceipts = new Map([
  ["agent_plan_draft", "agent_plan_validated"],
  ["agent_plan_revision", "agent_plan_validated"],
  ["chapter_mission", "chapter_mission_validated"],
]);

const scopedRetryText = "缩小范围重试：先只写当前章的第一个场景，500 字以内；写完就停，不要一次写完整章，等我确认后再继续下一个场景。";

function scopedSteerMatches(steer, parent, runId) {
  return Boolean(steer && nonBlankId(steer.turn_id) && isDeepStrictEqual(
    [steer.run_id, steer.work_id, steer.session_id, steer.expected_goal_version, steer.text],
    [runId, parent.work_id, parent.session_id, 1, scopedRetryText]));
}

function scopedAckMatches(ack, steer, runId) {
  if (!ack || !nonBlankId(ack.source_turn_ref)) return false;
  return isDeepStrictEqual(
    [ack.received, ack.command, ack.run_id, ack.resolved_run_id, ack.binding_source, ack.turn_id, ack.goal_version],
    [true, "steer", runId, runId, "explicit_steer", steer.turn_id, steer.expected_goal_version + 1]);
}

function boundedGrantBetweenWaitAndCompletion(events) {
  const byReason = (type, reason) =>
    single(events.filter(event => event.event_type === type && event.reasons.includes(reason)));
  const waiting = byReason("awaiting_author", "writer_timeout");
  const grant = byReason("budget_expanded", "steer_budget_granted");
  const completed = single(events.filter(event => event.event_type === "run_completed"));
  if ([waiting, grant, completed].includes(null)) return false;
  if (!(waiting.sequence < grant.sequence && grant.sequence < completed.sequence)) return false;

  const expected = ["developer", "writer_timeout", {max_replans: 1, max_provider_calls: 3, max_tool_calls: 1}];
  return grant.reasons.includes("writer_timeout") &&
    isDeepStrictEqual([grant.visibility, grant.data.retry_reason, grant.data.added], expected);
}

export function continuationRecoveryChecks({commands, reply, runId, parent, events, timeoutUi}) {
  const steer = single(commands);
  return {
    real_ui_offers_scoped_retry: timeoutUi.includes("正文写作调用超时") && timeoutUi.includes("先写第一场（500 字）"),
    exactly_one_author_scoped_steer_ack: scopedSteerMatches(steer, parent, runId) && scopedAckMatches(reply, steer, runId),
    author_wait_grants_one_bounded_retry: boundedGrantBetweenWaitAndCompletion(events),
  };
}

function requestGoalVersion(request) {
  const goal = request.run ? request.run.goal : request.scopeMessages.at(-1)?.scopeContent?.goal;
  return goal?.version ?? null;
}

function continuationExchange(request, index, durable) {
  const record = request.record ?? {};
  const returned = responseCalls(record);
  const call = single(returned);
  const block = canonicalCallFor(durable, request, call);
  const partial = timeoutIdentity(record);
  const bindings = request.ok && !request.run && !partial ? canonicalRequestBindingsForProviderCall(record, durable) : null;

  return { index, request, call, returned, block, partial, bindings,
    callId: block?.call_id, providerCallRef: record.provider_call_ref, providerRunRef: record.provider_run_ref,
    goalVersion: requestGoalVersion(request), offered: bodyToolNames(request),
    observations: requestResults(request, "observation"), validations: requestResults(request, "validation_result") };
}

function continuationStages(records, durable) {
  const exchanges = requestFactsOf(records).map((request, index) => continuationExchange(request, index, durable));
  const timed = single(exchanges.filter(exchange => exchange.partial));
  const writer = single(exchanges.filter(exchange => exchange.call?.name === "prose_writing"));
  const quality = single(exchanges.filter(exchange => exchange.call?.name === "report_quality_findings"));
  const ordered = Boolean(timed && writer && quality && timed.index > 0 && timed.index < writer.index && writer.index < quality.index);
  return { exchanges, timed, writer, quality, ordered };
}

function readForTarget(exchange, target) {
  const args = exchange.call?.arguments;
  if (exchange.call?.name !== "judgment_decision" || args?.action !== "explore") return false;
  const read = args.explore_request;
  return read?.tool === "chapter_read" && parseJson(read.query)?.chapter_ref === target;
}

function linkedChapterObservation(read, observation, target) {
  return nonBlankId(read.block?.call_id) && observation.call_id === read.block.call_id &&
    observation.status === "ok" && observation.content?.tool === "chapter_read" &&
    observation.coverage?.chapter_ref === target && nonBlankId(observation.content.observation_ref);
}

function chapterReadReachesRecovery({exchanges, timed, writer, ordered}) {
  if (!ordered) return false;
  const args = writer.call.arguments;
  const target = args?.target_chapter_ref;
  if (!nonBlankId(target)) return false;
  const reads = exchanges.slice(0, timed.index).filter(exchange => readForTarget(exchange, target));
  const used = list(args.self_report?.used_context_refs);
  return timed.observations.some(observation => reads.some(read => linkedChapterObservation(read, observation, target)) &&
    used.includes(observation.content.observation_ref) &&
    writer.observations.some(result => isDeepStrictEqual(result, observation)));
}

function timeoutWithoutDelivery({timed, ordered}, durable) {
  if (!ordered || !timed.offered.includes("prose_writing")) return false;
  const {provider_call_ref, provider_run_ref} = timed.request.record;
  if (!nonBlankId(provider_call_ref) || !nonBlankId(provider_run_ref)) return false;
  return !list(durable?.messages).some(message => message.role === "assistant" &&
    (message.provider_call_ref === provider_call_ref || message.provider_run_ref === provider_run_ref));
}

function optionalPlanningReceipts({exchanges, quality}) {
  if (!quality) return false;
  for (const exchange of exchanges) {
    for (const call of exchange.returned.filter(call => planReceipts.has(call.name))) {
      if (!exchange.block || !exactReceipt(quality.validations, exchange.block.call_id, planReceipts.get(call.name), true)) return false;
    }
  }
  return true;
}

function identityForExchange(row, exchange, runId) {
  if (!row || ![exchange.providerRunRef, exchange.providerCallRef].every(nonBlankId)) return null;
  if (!isDeepStrictEqual([row.agent_run_id, row.provider_call_ref], [runId, exchange.providerCallRef])) return null;
  const metadata = typeof row.metadata === "string" ? parseJson(row.metadata) : row.metadata;
  const identity = metadata?.system_identity_ref;
  if (!nonBlankId(identity?.version) || !/^[a-f0-9]{64}$/u.test(identity.content_hash)) return null;
  return identity;
}

function identityForRun(exchanges, rows, run) {
  if (run?.profile_ref !== "judgment_loop_v1" || !nonBlankId(run.run_id)) return null;
  if (rows.length !== exchanges.length) return null;
  const remaining = new Map(rows.map(row => [row.id, row]));
  let identity = null;
  for (const exchange of exchanges) {
    const current = identityForExchange(remaining.get(exchange.providerRunRef), exchange, run.run_id);
    if (!current || (identity && !isDeepStrictEqual(current, identity))) return null;
    remaining.delete(exchange.providerRunRef);
    identity = current;
  }
  return identity;
}

// Chat 首条 System 来自身份原文、版本行及角色规则；DB 只持久身份摘要，逐字核对其余部分。
function wireSystemMatches(request, rules, identity) {
  const first = request.messages[0];
  if (first?.role !== "system" || !nonBlankId(first.content)) return false;
  const versions = ["constitution_version", "output_protocol_version", "output_schema_ref"]
    .filter(key => Object.hasOwn(rules, key))
    .map(key => key + ": " + rules[key]).join("\n");
  const suffix = "\n\n" + [versions, rules.instructions].filter(Boolean).join("\n\n");
  if (!first.content.endsWith(suffix)) return false;
  const productIdentity = first.content.slice(0, -suffix.length);
  return nonBlankId(productIdentity) && createHash("sha256").update(productIdentity).digest("hex") === identity.content_hash;
}

function mainAgentRequestMatches(exchange, durable, identity) {
  const {request, partial, bindings} = exchange;
  if (!request.ok) return false;
  if (!request.run) {
    return Boolean(partial || bindings) && wireSystemMatches(request, durable.system, identity);
  }
  const owner = [request.run.run_id, request.run.profile_ref];
  if (!isDeepStrictEqual(owner, [durable.run.run_id, durable.run.profile_ref]) || !isObject(request.system)) return false;
  const {identity_ref, ...rules} = request.system;
  return isDeepStrictEqual(identity_ref, identity) && isDeepStrictEqual(rules, durable.system);
}

function mainSystemsMatch(exchanges, durable, providerRuns) {
  const rules = durable?.system;
  if (rules?.run_role !== "judgment" || !nonBlankId(rules.instructions)) return false;

  const identity = identityForRun(exchanges, providerRuns, durable.run);
  if (!identity) return false;
  const format = exchanges[0].request.format;
  return exchanges.every(exchange => exchange.request.format === format &&
    mainAgentRequestMatches(exchange, durable, identity));
}

function mainRequestHistory({exchanges}, durable, providerRuns) {
  return mainSystemsMatch(exchanges, durable, providerRuns) &&
    exchanges.slice(1).every((exchange, i) => strictPrefix(exchanges[i].request, exchange.request));
}

function planningGoalBound(exchange, physical, durable, authors) {
  const owner = typeof physical?.owner_refs === "string" ? parseJson(physical.owner_refs) : physical?.owner_refs;
  const author = authors.find(input => input.version === owner?.goal_version);
  if (!author || !nonBlankId(author.text) || !nonBlankId(author.source) || !exchange.bindings) return false;
  const keys = ["workspace_id", "work_id", "session_id", "parent_turn_ref"];
  const expected = keys.map(key => durable.run[key]);
  if (!expected.every(nonBlankId) || !isDeepStrictEqual(keys.map(key => owner[key]), expected)) return false;

  const run = exchange.request.run;
  if (run && (!isDeepStrictEqual(keys.map(key => run[key]), expected) ||
      !isDeepStrictEqual([run.goal?.source_ref, run.goal?.version, run.goal?.text], [author.source, author.version, author.text]))) return false;
  const scope = exchange.bindings.findLast(binding => binding.canonical.role === "scope_update")?.actual.scopeContent;
  const message = single(exchange.bindings.filter(binding => binding.canonical.role === "user" &&
    binding.canonical.provenance === "author" && binding.canonical.sourceRefs.some(ref => ref.ref === author.source)));
  return scope?.work_id === durable.run.work_id && scope.goal?.version === author.version &&
    scope.goal.source_input_ref === author.source && message?.actual.text === author.text;
}

// 计划的每次物理调用都已真实返回；即使候选在暂停或换目标时被拒收，也按原 pcall/prun 核全会话请求。
export function planningRequestOwnership(records, history, providerRuns, authors) {
  const durable = {...history.transcript, messages:history.sessionMessages};
  const exchanges = requestFactsOf(records).map(request => ({
    request, providerRunRef:request.record?.provider_run_ref, providerCallRef:request.record?.provider_call_ref,
    bindings:canonicalRequestBindingsForProviderCall(request.record,durable)
  }));
  const providers = new Map(providerRuns.map(row => [row.id,row]));
  return {
    main_identity_preserved: mainSystemsMatch(exchanges,durable,providerRuns),
    actual_requests_match_committed_session_messages: exchanges.length > 0 && exchanges.every(exchange => exchange.bindings !== null),
    each_request_preserves_author_goal_and_ownership: exchanges.length > 0 &&
      exchanges.every(exchange => planningGoalBound(exchange,providers.get(exchange.providerRunRef),durable,authors)),
  };
}

function boundAuthorMessage(message, steer) {
  return message.text === steer.text && message.sourceRefs.some(source => source.ref === steer.source_turn_ref);
}

function nativeWireGoal(bindings, steer) {
  if (!bindings) return false;
  const scope = bindings.findLast(entry => entry.canonical.role === "scope_update")?.actual.scopeContent;
  const goal = scope?.goal;
  return goal?.version === steer.expected_goal_version + 1 && goal.source_input_ref === steer.source_turn_ref &&
    bindings.some(({actual, canonical}) => canonical.role === "user" && canonical.provenance === "author" &&
      boundAuthorMessage({text: actual.text, sourceRefs: canonical.sourceRefs}, steer));
}

function authorGoalInRequest({request, bindings}, steer) {
  if (!request.run) return nativeWireGoal(bindings, steer);
  const goal = request.run.goal;
  return goal?.version === steer.expected_goal_version + 1 && goal.text === steer.text &&
    goal.source_ref === steer.source_turn_ref && request.authorMessages.some(message => boundAuthorMessage(message, steer));
}

function scopedRecoveryChecks(stages, durable, steer, providerRuns) {
  const {ordered, timed, exchanges} = stages;
  const startsAtExpectedVersion = ordered && Number.isSafeInteger(steer.expected_goal_version) &&
    timed.goalVersion === steer.expected_goal_version;
  const hasAuthorSource = nonBlankId(steer.text) && nonBlankId(steer.source_turn_ref);
  return {
    same_main_agent_request_history: mainRequestHistory(stages, durable, providerRuns),
    chapter_read_reaches_timeout_and_recovered_draft: chapterReadReachesRecovery(stages),
    interrupted_native_prose_is_not_a_completed_call: timeoutWithoutDelivery(stages, durable),
    recovered_request_consumes_exact_author_goal: startsAtExpectedVersion && hasAuthorSource &&
      exchanges.slice(timed.index + 1).every(exchange => authorGoalInRequest(exchange, steer)),
  };
}

function submissionMatchesStages({writer, exchanges, ordered}) {
  if (!ordered || !writer.offered.includes("prose_writing") || !nonBlankId(writer.call.id)) return false;
  return list(writer.call.arguments?.items).length > 0 && exchanges.every(exchange => !exchange.offered.includes("submit_tentative_artifact"));
}

function deliveryReceiptChecks(stages, durable) {
  const {writer, quality} = stages;
  const messages = list(durable?.messages);
  const validations = canonicalValidations(messages);
  const proseId = writer?.callId;
  const reviewId = quality?.callId;
  return {
    observed_plan_and_mission_receipts_reach_quality: optionalPlanningReceipts(stages),
    recovered_main_uses_native_prose_tool: submissionMatchesStages(stages),
    quality_stage_only_offers_quality_tool: isDeepStrictEqual(quality?.offered, ["report_quality_findings"]),
    durable_checkpoint_keeps_native_stage_order: Boolean(quality && nativeStageHistoryPreserved(messages, quality.request.messages)),
    prose_receipt_precedes_quality_request: Boolean(quality && exactReceipt(quality.validations, proseId, "tentative_artifact_validated")),
    durable_checkpoint_closes_prose_and_quality: exactReceipt(validations, proseId, "tentative_artifact_validated") &&
      exactReceipt(validations, reviewId, "quality_findings_validated"),
  };
}

function continuationMeasurements({exchanges, timed, writer, quality}, durable) {
  const {partial = null, providerCallRef: failedCall = null, providerRunRef: failedRun = null} = timed ?? {};
  const {providerCallRef: proseCall = null, goalVersion = null} = writer ?? {};
  const {providerCallRef: reviewCall = null} = quality ?? {};
  return {
    request_count: exchanges.length,
    unreadable_request_count: exchanges.filter(exchange => !exchange.request.ok).length,
    partial_call: partial, failed_provider_call_ref: failedCall, failed_provider_run_ref: failedRun,
    prose_provider_call_ref: proseCall, quality_provider_call_ref: reviewCall,
    recovered_goal_version: goalVersion, native_tool_history: canonicalCalls(durable?.messages),
  };
}

export function continuationRequestChecks(records, durable, steer = {}, providerRuns = []) {
  const stages = continuationStages(records, durable);
  return { checks: { ...scopedRecoveryChecks(stages, durable, steer, providerRuns), ...deliveryReceiptChecks(stages, durable) },
    measured: continuationMeasurements(stages, durable) };
}

export function characterRequestChecks(records, durable) {
  const factsList = requestFactsOf(records);
  const [read, design] = factsList;
  const calls = canonicalCalls(durable?.messages);
  const validations = canonicalValidations(durable?.messages);
  const [readCall, designCall] = factsList.map((facts) => {
    const response = facts.record?.response;
    const calls = list(response?.body?.tool_calls);
    return response?.status === "ok" && calls.length === 1 ? calls[0] : null;
  });
  const sameRun =
    factsList.length === 2 && read?.ok && design?.ok &&
    nonBlankId(read.run?.run_id) && read.run.run_id === design.run?.run_id &&
    read.run.profile_ref === "judgment_loop_v1" &&
    design.run?.profile_ref === "judgment_loop_v1";
  const observations = requestResults(design, "observation");
  const observation = observations.find((result) =>
    result.call_id === readCall?.id && result.status === "ok" &&
    result.content?.tool === "archive_read" && result.content?.query === "characters" &&
    result.coverage?.kind === "directory" && result.coverage?.facet === "characters" &&
    result.coverage?.work_id === read?.run?.work_id &&
    Array.isArray(result.content?.facts?.characters),
  );
  const expectedCalls = [
    { id: readCall?.id, name: "judgment_decision" },
    { id: designCall?.id, name: "character_design" },
  ];
  const readFirst = Boolean(sameRun && readCall?.name === "judgment_decision" &&
    readCall.arguments?.action === "explore" &&
    readCall.arguments?.explore_request?.tool === "archive_read" &&
    readCall.arguments?.explore_request?.query === "characters" && observation &&
    same(observedStageCalls(design.messages), expectedCalls.slice(0, 1)));

  return {
    checks: {
      character_read_and_design_keep_strict_prefix: Boolean(sameRun &&
        strictPrefix(read, design) && design.messages.length > read.messages.length &&
        isObject(read.system) && isDeepStrictEqual(read.system, design.system)),
      main_agent_reads_directory_before_design: readFirst,
      main_agent_submits_character_without_writer: Boolean(sameRun &&
        bodyToolNames(design).includes("character_design") &&
        factsList.every((facts) => !bodyToolNames(facts).includes("submit_tentative_artifact")) &&
        designCall?.name === "character_design" &&
        list(designCall.arguments?.items).length > 0),
      durable_checkpoint_keeps_read_and_design: Boolean(readFirst &&
        nonBlankId(designCall?.id) &&
        same(persistedStageCalls(durable?.messages), expectedCalls) &&
        isDeepStrictEqual(resultBlocks(durable?.messages, "observation"), resultBlocks(design.messages, "observation"))),
      durable_checkpoint_closes_character_design: Boolean(sameRun &&
        designCall?.name === "character_design" &&
        validations.length === 1 && validations[0].call_id === designCall.id &&
        validations[0].reason_code === "tentative_artifact_validated" &&
        validations[0].status === "passed"),
    },
    measured: {
      request_count: factsList.length,
      unreadable_request_count: factsList.filter((facts) => !facts.ok).length,
      native_tool_history: calls,
      durable_validation_reasons: validations.map((result) => result.reason_code),
    },
  };
}

// ── 结果判据（真实 UI 文本、run 结果、DB 计数、源码指纹、canon）────────────────

function pendingArtifacts(turnResult) {
  if (!turnResult || !turnResult.adoption_state) return [];
  return list(turnResult.adoption_state.pending);
}

export function continuationOutcomeChecks({
  visible,
  turnResult,
  runId,
  start,
  final,
  fingerprintUnchanged,
}) {
  const visibleText = text(visible);
  return {
    real_native_window_shows_tentative_candidate:
      visibleText.includes("正文草稿") && visibleText.includes("保存为章节正文"),
    author_visible_copy_has_no_internal_protocol_codes:
      authorVisibleCopySafe([visibleText]),
    recovered_same_run: turnResult?.agent_run?.run_id === runId,
    pending_prose_remains_tentative: pendingArtifacts(turnResult).length > 0 &&
      pendingArtifacts(turnResult).every(
        (artifact) =>
          artifact.artifact_type === "prose_fragment" &&
          artifact.adoption_status === "TENTATIVE",
      ),
    quality_review_completed: turnResult?.quality_review?.review_status === "completed",
    no_production_write: same(start, final),
    production_sources_unchanged: fingerprintUnchanged === true,
  };
}

function pendingCharacterRemainsTentative(pending) {
  return (
    pending.length > 0 &&
    pending.every(
      (artifact) =>
        artifact.artifact_type === "character_seed" &&
        artifact.adoption_status === "TENTATIVE",
    )
  );
}

function whyPanelAuthorSafe(value) {
  const why = text(value);
  return (
    why.includes("回放只读取已保存记录，不会重新调用模型") &&
    authorVisibleCopySafe([why])
  );
}

export function characterOutcomeChecks({
  visible,
  why,
  turnResult,
  ackBody,
  runId,
  start,
  final,
  fingerprintUnchanged,
  request,
}) {
  const visibleText = text(visible);
  return {
    real_native_window_shows_tentative_character:
      visibleText.includes("角色设定草稿") &&
      visibleText.includes("保存到作品档案"),
    author_visible_copy_has_no_internal_protocol_codes:
      authorVisibleCopySafe([visibleText]),
    recovered_same_durable_run:
      turnResult?.agent_run?.run_id === runId &&
      ackBody?.response?.run_mode === "durable",
    pending_character_remains_tentative: pendingCharacterRemainsTentative(
      pendingArtifacts(turnResult),
    ),
    no_production_write: same(start, final),
    production_sources_unchanged: fingerprintUnchanged === true,
    why_panel_is_provider_free_and_author_safe: whyPanelAuthorSafe(why),
    ...request.checks,
  };
}

export function planningPendingResults(results, durableRefs) {
  const pending = list(results).flatMap((result) =>
    result && result.adoption_state ? list(result.adoption_state.pending) : []);
  const unique = [...new Map(pending.map((item) => [item.artifact_id, item])).values()];
  return (
    pending.every(
      (item) => typeof item.artifact_id === "string" && item.adoption_status === "TENTATIVE",
    ) &&
    same([...new Set(unique.map((item) => item.artifact_type))].sort(), [
      "character_seed",
      "world_setting",
    ]) &&
    new Set(unique.map((item) => item.source_tool_result_ref).filter(Boolean)).size === 2 &&
    same(unique.map((item) => item.artifact_id).sort(), list(durableRefs).slice().sort())
  );
}

export function planningUiChecks({ visible, why }) {
  const visibleText = text(visible);
  const whyText = text(why);
  return {
    real_native_window_shows_both_candidates:
      ["角色设定草稿", "世界设定草稿"].every(value => visibleText.includes(value)) &&
      visibleText.split("\n").filter(line => line.startsWith("保存到作品档案")).length >= 2,
    author_visible_copy_has_no_internal_protocol_codes: authorVisibleCopySafe([
      visibleText,
      whyText,
    ]),
    why_panel_is_author_safe: whyPanelAuthorSafe(whyText),
  };
}

// A completed durable run must recover the exact already-delivered candidates,
// not regenerate them or silently attach another work's pending projection.
export function planningRestoreChecks({ resume, results, durable, restoredVisible, planNarratives,
  before, after, appRecords, llmRecords }) {
  const record = durable?.record;
  const body = resume?.body;
  const expected = new Map();
  for (const result of list(results)) {
    for (const artifact of pendingArtifacts(result)) {
      if (artifact?.artifact_id && !expected.has(artifact.artifact_id))
        expected.set(artifact.artifact_id, { artifact, turn: result.turn_id });
    }
  }
  const exactArtifact = (entry) => {
    const source = expected.get(entry?.artifact_id);
    return !!source && entry.adoption_status === "TENTATIVE" &&
      entry.artifact_type === source.artifact.artifact_type &&
      entry.source_session_id === record?.session_id &&
      entry.source_turn_ref === source.turn &&
      entry.source_tool_result_ref === source.artifact.source_tool_result_ref &&
      isDeepStrictEqual(entry.payload, source.artifact.payload);
  };
  const exactPending = (entries) => Array.isArray(entries) &&
    entries.length === expected.size && new Set(entries.map(entry => entry?.artifact_id)).size === expected.size &&
    entries.every(exactArtifact);
  const sameDelivery = (entry, source) => entry?.artifact_id === source.artifact.artifact_id &&
    entry.adoption_status === "TENTATIVE" &&
    entry.artifact_type === source.artifact.artifact_type &&
    entry.source_tool_result_ref === source.artifact.source_tool_result_ref &&
    isDeepStrictEqual(entry.payload, source.artifact.payload);
  const exactTurns = (turns) => Array.isArray(turns) && turns.length === expected.size &&
    new Set(turns.map(turn => turn?.turn_id)).size === expected.size &&
    [...expected.values()].every(source => turns.some(turn =>
      turn?.turn_id === source.turn && turn.work_id === record?.work_id &&
      turn.session_id === record?.session_id && turn.agent_run?.run_id === record?.id &&
      pendingArtifacts(turn).length === 1 && sameDelivery(pendingArtifacts(turn)[0], source)));
  const visible = text(restoredVisible);
  const identitiesPresent = (facts) => Array.isArray(facts?.identities?.completed_calls) &&
    facts.identities.completed_calls.length > 0 &&
    Array.isArray(facts.identities.provider_run_ids) && facts.identities.provider_run_ids.length > 0;

  return {
    restore_actual_scoped_resume: resume?.ok === true &&
      resume.record?.body_state?.truncated === false &&
      typeof resume.record?.request_id === "string" &&
      body?.work?.id === record?.work_id &&
      body?.active_session?.id === record?.session_id &&
      body?.active_session?.work_id === record?.work_id,
    restore_exact_pending_and_turns: expected.size === 2 &&
      planningPendingResults(results, durable?.pending) &&
      exactPending(body?.pending_adoptions) && exactPending(body?.inbox_pending_adoptions) &&
      exactTurns(body?.pending_adoption_turn_results) &&
      exactTurns(body?.inbox_pending_adoption_turn_results) &&
      [body?.resolved_adoptions, body?.inbox_resolved_adoptions].every(entries =>
        Array.isArray(entries) && entries.every(entry => !expected.has(entry?.artifact_id))),
    restore_both_candidates_visible: planningUiChecks({ visible, why: "" }).real_native_window_shows_both_candidates &&
      [...expected.values()].every(({ artifact }) => Array.isArray(artifact.payload?.items) &&
        artifact.payload.items.length > 0 && artifact.payload.items.every(item =>
          typeof item?.title === "string" && item.title.trim().length > 0 && visible.includes(item.title.trim()))),
    restore_plan_narrative_visible: Array.isArray(planNarratives) && planNarratives.length === 2 &&
      planNarratives.every(narrative => typeof narrative === "string" && narrative.trim().length > 0 &&
        visible.includes(narrative.trim())),
    restore_no_provider: identitiesPresent(before?.provider_facts) &&
      identitiesPresent(after?.provider_facts) &&
      isDeepStrictEqual(before.provider_facts, after.provider_facts) &&
      providerFreeInterval({ appRecords: list(appRecords), llmRecords: list(llmRecords),
        start: before.at, end: after.at }),
    restore_author_safe_copy: authorVisibleCopySafe([visible]),
  };
}

// A seeded empty work must not expose the completed run's pending deliveries or plan.
export function planningIsolationChecks({ resume, target, durable, results, planNarratives, visible }) {
  const record = durable?.record;
  const body = resume?.body;
  const pendingKeys = ["pending_adoptions", "inbox_pending_adoptions",
    "pending_adoption_turn_results", "inbox_pending_adoption_turn_results",
    "resolved_adoptions", "inbox_resolved_adoptions"];
  const titles = list(results).flatMap(result => pendingArtifacts(result))
    .flatMap(artifact => list(artifact.payload?.items)).map(item => item?.title?.trim());
  const ax = text(visible);
  return {
    isolation_actual_scoped_resume: resume?.ok === true &&
      resume.record?.body_state?.truncated === false &&
      typeof resume.record?.request_id === "string" && resume.record.request_id.length > 0 &&
      typeof target?.work_id === "string" && target.work_id.length > 0 &&
      typeof target?.session_id === "string" && target.session_id.length > 0 &&
      !!record && target.work_id !== record.work_id && target.session_id !== record.session_id &&
      body?.work?.id === target.work_id && body?.active_session?.id === target.session_id &&
      body?.active_session?.work_id === target.work_id,
    isolation_empty_pending_and_inbox: pendingKeys.every(key =>
      Array.isArray(body?.[key]) && body[key].length === 0),
    isolation_no_original_plan_or_candidates_visible:
      typeof target?.work_title === "string" && target.work_title.length > 0 && ax.includes(target.work_title) &&
      titles.length >= 2 && Array.isArray(planNarratives) && planNarratives.length === 2 &&
      [...titles, ...planNarratives].every(value => typeof value === "string" && value.trim().length > 0 &&
        !ax.includes(value.trim())) &&
      !["角色设定草稿", "世界设定草稿", "保存到作品档案"].some(label => ax.includes(label)),
  };
}

export function completedDurableRun(ackBody, record) {
  if (!ackBody || !record || !ackBody.response) return false;
  return ackBody.response.run_mode === "durable" &&
    record.run_mode === "durable" &&
    record.status === "completed";
}

function planRevisionEvents(wire, runId) {
  return list(wire).filter((entry) => {
    if (!entry || !entry.body) return false;
    return entry.event === "agent_event" &&
      entry.body.run_ref === runId &&
      entry.body.event_type === "plan_revised";
  });
}

export function singleRevisionEvent(wire, runId) {
  const revised = planRevisionEvents(wire, runId);
  if (revised.length !== 1) return false;
  const payload = revised[0].body.payload;
  return Boolean(payload) && Number(payload.plan_version) === 2;
}

function replayPathsFor(facts, results, durable) {
  const record = durable && durable.record ? durable.record : {};
  const replayPrefix = `/api/works/${record.work_id}/sessions/${record.session_id}/turns/`;
  return new Set(
    [facts ? facts.turnId : undefined, ...list(results).map((result) => result && result.turn_id)]
      .filter(Boolean)
      .map((turnId) => `${replayPrefix}${encodeURIComponent(turnId)}/replay`),
  );
}

function replayObservedInWindow(wire, replayPaths, before, after) {
  return list(wire).some((entry) => {
    if (!entry) return false;
    return entry.direction === "http" &&
      entry.status === 200 &&
      replayPaths.has(entry.path) &&
      entry.at >= before &&
      entry.at <= after;
  });
}

export function planningWhyChecks({
  facts,
  results,
  durable,
  wire,
  beforeWhy,
  afterWhy,
  appRecords,
  llmRecords,
}) {
  const before = beforeWhy ? beforeWhy.at : undefined;
  const after = afterWhy ? afterWhy.at : undefined;
  return {
    why_uses_scoped_persisted_replay: replayObservedInWindow(
      wire,
      replayPathsFor(facts, results, durable),
      before,
      after,
    ),
    why_does_not_call_provider: providerFreeInterval({
      appRecords: list(appRecords),
      llmRecords: list(llmRecords),
      start: before,
      end: after,
    }),
  };
}

function planningRunChecks({ ackBody, results, durable, wire }) {
  const record = durable && durable.record ? durable.record : null;
  return {
    planning_run_is_durable_and_completed: completedDurableRun(ackBody, record),
    two_types_remain_tentative: planningPendingResults(results, durable ? durable.pending : null),
    exactly_one_plan_revision_event: singleRevisionEvent(wire, record ? record.id : undefined),
  };
}

const checkpointCanon = (checkpoint) => (checkpoint ? checkpoint.authoring_canon : undefined);
const checkpointCounts = (checkpoint) => (checkpoint ? checkpoint.db_production_counts : undefined);

function planningCanonFacts(start, final) {
  const canon = compareAuthoringCanonSnapshots(checkpointCanon(start), checkpointCanon(final));
  return {
    canon,
    no_canon_write: same(checkpointCounts(start), checkpointCounts(final)) && canon.checks.no_canon_write,
    memory_reference_updates_accounted: canon.checks.memory_reference_updates_accounted,
  };
}

export function planningOutcomeChecks({
  visible,
  why,
  ackBody,
  facts,
  results,
  durable,
  wire,
  start,
  final,
  beforeWhy,
  afterWhy,
  appRecords,
  llmRecords,
  fingerprintUnchanged,
}) {
  const canonFacts = planningCanonFacts(start, final);
  return {
    checks: {
      ...planningUiChecks({ visible, why }),
      ...planningRunChecks({ ackBody, results, durable, wire }),
      ...planningWhyChecks({
        facts,
        results,
        durable,
        wire,
        beforeWhy,
        afterWhy,
        appRecords,
        llmRecords,
      }),
      no_canon_write: canonFacts.no_canon_write,
      memory_reference_updates_accounted: canonFacts.memory_reference_updates_accounted,
      production_sources_unchanged: fingerprintUnchanged === true,
    },
    measured: { authoring_canon: canonFacts.canon.measured },
  };
}

// 事件沿既有帧解析取原 payload；观察和调用只取已验证的末次 request exchange。
function readingEventMatchesObservation(event, response, exchange) {
  const body = frameBody(event);
  const payload = body?.payload;
  const observation = response?.payload;
  const content = observation?.content;
  const calls = list(exchange?.facts?.toolCalls).filter((call) => call.callId === response?.callId);
  const call = calls.length === 1 ? calls[0] : null;
  const argumentsValue = typeof call?.arguments === "string"
    ? parseJson(call.arguments) : call?.arguments;
  if (body?.event_type !== "exploration_observed" || !isObject(payload) ||
      !isObject(content) || observation.status !== "ok" ||
      !isObject(payload.coverage) || !isObject(observation.coverage) ||
      !isObject(payload.versions) || !isObject(observation.versions) ||
      !Array.isArray(observation.source_refs)) return false;
  const observationRef = observationRefOf(observation);
  return observationRef !== null && payload.observation_ref === observationRef &&
    payload.stage === "exploration_observed" && payload.outcome === "observed" &&
    call?.name === "judgment_decision" && argumentsValue?.action === "explore" &&
    argumentsValue.explore_request?.tool === content.tool &&
    argumentsValue.explore_request?.query === content.query &&
    nonBlankId(content.query) && nonBlankId(content.summary) &&
    payload.tool === content.tool && payload.query === content.query &&
    payload.summary === content.summary &&
    isDeepStrictEqual(payload.refs, observation.source_refs) &&
    isDeepStrictEqual(payload.source_refs, observation.source_refs) &&
    isDeepStrictEqual(payload.versions, observation.versions) &&
    isDeepStrictEqual(payload.facts, content.facts) &&
    payload.next_offset === observation.next_offset &&
    Object.entries(payload.coverage).every(([key, value]) =>
      Object.hasOwn(observation.coverage, key) && isDeepStrictEqual(value, observation.coverage[key]));
}

function fullReadPageMatches(event, observation, chapterRef, offset, nextOffset) {
  const payload = frameBody(event)?.payload;
  const query = observationQuery(observation);
  const coverage = observation.coverage;
  const end = nextOffset ?? 7000;
  return observation.content.tool === "chapter_read" &&
    query?.chapter_ref === chapterRef && query.offset === offset &&
    coverage.chapter_ref === chapterRef && coverage.prose_total_chars === 7000 &&
    isDeepStrictEqual(coverage.prose_range, { start: offset + 1, end }) &&
    payload.chapter_ref === chapterRef && payload.prose_total_chars === 7000 &&
    isDeepStrictEqual(payload.prose_range, coverage.prose_range) &&
    observation.next_offset === nextOffset &&
    observation.source_refs.includes(chapterRef) &&
    Object.keys(observation.versions).length > 0;
}

function completeReadingEventsAreBound(explorations, request) {
  const events = list(explorations);
  const exchange = request?.terminalExchange;
  if (!isObject(request?.checks) || Object.keys(request.checks).length === 0 ||
      !Object.values(request.checks).every((value) => value === true) ||
      exchange?.valid !== true || events.length !== 3) return false;
  const responses = list(exchange.responses).filter((response) => response.type === "observation");
  if (responses.length !== 3 ||
      !events.every((event, index) => readingEventMatchesObservation(event, responses[index], exchange))) {
    return false;
  }
  const observations = responses.map((response) => response.payload);
  if (new Set(observations.map(observationRefOf)).size !== 3) return false;
  const [directory, first, last] = observations;
  const coverage = directory.coverage;
  const chapterRef = observationQuery(first)?.chapter_ref;
  const refs = directory.source_refs;
  // 目录 query 可为实际 bare "chapters"；类别由读取 coverage 确认，原 query 已逐字绑定。
  return directory.content.tool === "archive_read" && coverage.kind === "directory" &&
    coverage.facet === "chapters" && nonBlankId(coverage.work_id) &&
    coverage.offset === 0 && coverage.offset_unit === "item" &&
    coverage.returned_items === 2 && coverage.total_items === 2 &&
    refs.length === 2 && new Set(refs).size === 2 &&
    refs.every((ref) => nonBlankId(ref) && ref.startsWith("chapter:")) &&
    directory.next_offset === null && nonBlankId(chapterRef) && refs.includes(chapterRef) &&
    fullReadPageMatches(events[1], first, chapterRef, 0, 6000) &&
    fullReadPageMatches(events[2], last, chapterRef, 6000, null) &&
    isDeepStrictEqual(first.versions, last.versions);
}

export function fullReadOutcomeChecks({
  visible,
  lastPageAnchor,
  explorations,
  turnResult,
  start,
  final,
  fingerprintUnchanged,
  request,
}) {
  const visibleText = text(visible);
  return {
    real_native_window_shows_last_page_fact: visibleText.includes(String(lastPageAnchor)),
    real_native_window_shows_reading_activity: visibleText.includes("已阅读章节正文"),
    complete_reading_events_are_bound: completeReadingEventsAreBound(explorations, request),
    turn_result_has_no_pending_artifacts: pendingArtifacts(turnResult).length === 0,
    no_production_write: same(start, final),
    production_sources_unchanged: fingerprintUnchanged === true,
    ...request.checks,
  };
}

export function nativeCallFailureSummary(joined) {
  return [
    ...new Set(
      list(joined?.failures).map((failure) => `${failure.reason}:${failure.phase}`),
    ),
  ].join(",");
}
