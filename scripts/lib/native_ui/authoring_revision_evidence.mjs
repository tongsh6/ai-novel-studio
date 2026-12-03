// B71 质量发现→局部修订原生场景的纯判据与语义定位。
//
// 本模块只消费外部驱动采集到的 AX 节点、真实 WS 帧、fixture 同次请求/响应与
// 只读 DB 行；不做文件/DB I/O，也不把“时间顺序”“最新一行”当作身份。
// - 章节草稿入口必须按可见章标题定位其行内按钮，不能盲点第 n 个“生成正文草稿”。
// - author_action 的 ACK 只按同 join_ref/request_ref/topic 的唯一 phx_reply 绑定。
// - 修订 child 的两次原生调用按 canonical assistant 顺序定位；第二请求必须严格
//   继承第一请求并只追加 assistant+tool(native result)，不允许伪 user 纠错。
// - artifact 字节由当前授权原文与最后合法 native patch 独立重组验证。
import { wireTerminal } from "./live_run_wait.mjs";
import { scanAuthorVisibleTexts } from "../author_visible/leak_scan.mjs";
import { isDeepStrictEqual } from "node:util";
import { scopeForProviderCall, providerResponseForCanonicalCall, canonicalRequestBindingsForProviderCall, providerTurnMatchesParent, canonicalReplyForProviderCall } from "./authoring_call_evidence.mjs";
import { createHash } from "node:crypto";
import {
  broadcastFrames,
  frameBody,
  frameEvent,
  frameOf,
  requestIdentity,
  requestReplies,
} from "./scenario_evidence.mjs";

import {
  AUTHORING_REQUEST_IR,
  requestFactsFromRecord,
  observationFacts, usableObservationFact, observationRefOf, proseObservationBodyReason,
} from "./authoring_request_facts.mjs";
const isObject = (value) =>
  value !== null && typeof value === "object" && !Array.isArray(value);
const nonBlank = (value) => typeof value === "string" && value.trim() !== "";
const list = (value) => (Array.isArray(value) ? value : []);
const text = (value) => (typeof value === "string" ? value : "");
const same = (left, right) => JSON.stringify(left) === JSON.stringify(right);
const allTrue = (...values) => values.every(Boolean);

function get(value, key) {
  return value !== null && typeof value === "object" ? value[key] : undefined;
}

function getIn(value, keys) {
  return keys.reduce((current, key) => get(current, key), value);
}

function nullIfUndefined(value) {
  return value === undefined ? null : value;
}

function stringLength(value) {
  return typeof value === "string" ? value.length : null;
}

export const SOURCE_PROFILE = "judgment_loop_v1";
export const REVISION_CHAPTER_TITLE = "第02章：矿区追击战";
export const REVISION_BUTTON = "局部修订所选问题";

// AX 节点可见文本：title/desc/value 三者都是作者可见语义；按钮文案通常只在 title。
export function nodeText(node) {
  return [node?.title, node?.desc, node?.value]
    .filter((part) => part !== null && part !== undefined && String(part).trim() !== "")
    .join(" ");
}

const CHAPTER_TITLE = /^第\s*[0-9一二三四五六七八九十百千两]+\s*章/u;

function generateButton(node) {
  if (node?.role !== "AXButton") return null;
  return node.title === "生成正文草稿" || node.value === "生成正文草稿" ? node : null;
}

function chapterButtonAfter(nodes, start, title) {
  const following = nodes.slice(start);
  following.shift();
  for (const node of following) {
    const label = nodeText(node);
    if (CHAPTER_TITLE.test(label) && label !== title) return null;
    const button = generateButton(node);
    if (button) return button;
  }
  return null;
}

// 在同一章节卡内定位“生成正文草稿”：从目标章标题之后的第一个生成按钮；
// 若先遇到下一章标题则拒绝，不能把后续章节的按钮当成目标章。
export function chapterDraftTarget(nodes, title) {
  if (!Array.isArray(nodes) || !nonBlank(title)) return null;
  const start = nodes.findIndex((node) => nodeText(node) === title);
  return start < 0 ? null : chapterButtonAfter(nodes, start, title);
}

// 章节卡仅准备可编辑草稿；作者确认发送后才有 user_message。
// 本批次按未修改的可见模板（copy.ts）与章标题边界识别来源请求。
const SOURCE_REQUEST_PREFIX = "请根据已采纳章节计划生成";
const SOURCE_REQUEST_SUFFIX = "正文草稿，保持为待采纳草稿。";
const CHAPTER_BRIEF_BOUNDARY = /^[：:。，,、\s]/u;

function sourceEnvelopeMatches(record, since) {
  return allTrue(
    get(record, "direction") === "sent",
    frameEvent(record) === "user_message",
    typeof get(record, "at") === "string",
    get(record, "at") >= since,
  );
}

function sourceBriefMatches(brief, chapterTitle) {
  return (
    brief === chapterTitle ||
    (brief.startsWith(chapterTitle) &&
      CHAPTER_BRIEF_BOUNDARY.test(brief.slice(chapterTitle.length)))
  );
}

function sourceMessageMatches(record, chapterTitle, since) {
  if (!sourceEnvelopeMatches(record, since)) return false;
  const body = frameBody(record);
  if (!isObject(body) || Object.hasOwn(body, "generate_micro_plan")) return false;
  const message = text(body.text);
  if (!message.startsWith(SOURCE_REQUEST_PREFIX) || !message.endsWith(SOURCE_REQUEST_SUFFIX)) {
    return false;
  }
  const brief = message.slice(
    SOURCE_REQUEST_PREFIX.length,
    -SOURCE_REQUEST_SUFFIX.length,
  );
  return sourceBriefMatches(brief, chapterTitle);
}

export function isSourceGenerationMessage(record, { chapterTitle, since }) {
  return sourceMessageMatches(record, chapterTitle, since);
}

export function sourceGenerationMessage(wire, { chapterTitle, since }) {
  const messages = list(wire).filter((record) =>
    isSourceGenerationMessage(record, { chapterTitle, since }),
  );
  if (messages.length !== 1) {
    throw new Error(`revision_source_message: 目标章真实输入必须恰好一条，实测 ${messages.length}`);
  }
  return messages[0];
}

function sentActionMatches(record, { topic, since, sourceTurnRef, targetRef }) {
  if (record?.direction !== "sent" || frameEvent(record) !== "author_action") return false;
  if (typeof record.at !== "string" || record.at < since) return false;
  if (frameOf(record)[2] !== topic) return false;
  const action = get(frameBody(record), "action");
  if (!isObject(action)) return false;
  return allTrue(
    action.action_type === "revise_from_findings",
    action.source_turn_ref === sourceTurnRef,
    action.target_ref === targetRef,
  );
}

export function revisionActionFrame(wire, identity) {
  assertIdentityWindow(identity, "revision_action_frame", "since");
  const matches = list(wire).filter((record) => sentActionMatches(record, identity));
  if (matches.length !== 1) {
    throw new Error(`revision_action_frame: author_action 必须恰好一条，实测 ${matches.length}`);
  }
  return matches[0];
}

function successfulActionResponse(reply) {
  const body = frameBody(reply);
  if (!isObject(body)) return null;
  const response = get(body, "response");
  if (!isObject(response)) return null;
  return allTrue(body.status === "ok", response.received === true) ? response : null;
}

// 作者动作 ACK 与 author 消息共用同一 Phoenix 请求回复边界；此处只解析动作成功形状。
export function authorActionAck(wire, actionFrame) {
  const identity = requestIdentity(actionFrame, "author_action");
  const replies = requestReplies(wire, identity, actionFrame.at);
  if (replies.length !== 1) {
    throw new Error(`revision_action_ack: 同请求 ACK 必须唯一，实测 ${replies.length}`);
  }
  const response = successfulActionResponse(replies[0]);
  if (!response) throw new Error("revision_action_ack: ACK 未确认受理");
  return { reply: replies[0], response, identity };
}

function actionResultMatches(body, { receiptId, runId, sourceTurnRef, targetRef }) {
  return allTrue(
    isObject(body),
    body?.receipt_id === receiptId,
    body?.run_id === runId,
    body?.source_turn_ref === sourceTurnRef,
    body?.target_artifact_ref === targetRef,
  );
}

// 同一次 author_action 的广播回执：topic/at 定广播归属，body 定动作身份。
export function actionResultFor(wire, identity) {
  assertIdentityWindow(identity, "revision_action_result", "at");
  const matches = broadcastFrames(wire, {
    topic: identity.topic,
    at: identity.at,
    event: "action_result",
  }).filter((record) => actionResultMatches(frameBody(record), identity));
  if (matches.length !== 1) {
    throw new Error(`revision_action_result: 回执广播必须恰好一条，实测 ${matches.length}`);
  }
  return frameBody(matches[0]);
}

function assertIdentityWindow(identity, label, key) {
  if (!nonBlank(identity?.topic)) throw new Error(`${label}: 缺 owning topic`);
  if (typeof identity[key] !== "string" || identity[key] === "") {
    throw new Error(`${label}: 缺 ${key}`);
  }
}

function childBoundRecords(wire, runId, scope, event) {
  assertIdentityWindow(scope, `child_${event}`, "at");
  if (!nonBlank(runId)) throw new Error(`child_${event}: 缺 run_id`);
  return broadcastFrames(wire, { topic: scope.topic, at: scope.at, event });
}

export function childRunStates(wire, runId, scope) {
  return childBoundRecords(wire, runId, scope, "agent_run_state")
    .filter((record) => frameBody(record)?.run_id === runId)
    .map((record) => ({ at: record.at, body: frameBody(record) }));
}

export function childTurnResults(wire, runId, scope) {
  return childBoundRecords(wire, runId, scope, "turn_result")
    .filter((record) => frameBody(record)?.agent_run?.run_id === runId)
    .map((record) => ({ at: record.at, body: frameBody(record) }));
}

// canonical assistant tool_call 与 tool validation_result 的唯一读取边界。
export function assistantCalls(transcript) {
  const calls = [];
  for (const [messageIndex, message] of list(transcript?.messages).entries()) {
    if (!isObject(message) || message.role !== "assistant") continue;
    for (const [blockIndex, block] of list(message.blocks).entries()) {
      if (!isObject(block) || block.type !== "tool_call") continue;
      calls.push({
        call_id: block.call_id,
        name: block.name,
        arguments: block.arguments,
        pcall: message.provider_call_ref,
        prun: message.provider_run_ref,
        messageIndex,
        blockIndex,
      });
    }
  }
  return calls;
}

export function validations(transcript) {
  const results = [];
  for (const [messageIndex, message] of list(transcript?.messages).entries()) {
    if (!isObject(message) || message.role !== "tool") continue;
    for (const [blockIndex, block] of list(message.blocks).entries()) {
      if (!isObject(block) || block.type !== "validation_result") continue;
      results.push({
        call_id: block.call_id,
        status: block.status,
        reason_code: block.reason_code,
        messageIndex,
        blockIndex,
      });
    }
  }
  return results;
}

// Judgment is proved by its own request, accepted native call, receipt and persisted event.
// A direct judgment result has its own reply record; a dispatched execution may deliver
// independent author-visible text and does not need to repeat the judgment record.
export function scopeJudgmentEvidence({ events, broadcasts, history, records, result }) {
  const transcript = history?.transcript, run = transcript?.run;
  if (!run || !Array.isArray(events) || events.length !== 1 || !Array.isArray(broadcasts)) return null;
  const event = events[0], payload = event?.payload;
  if (event?.run_id !== run.run_id || !payload || payload.stage !== "judgment_decided" ||
      payload.goal_version !== run.goal?.version) return null;

  if (event.visibility === "author") {
    return broadcasts.length === 1 && isDeepStrictEqual(broadcasts[0], payload) ? payload : null;
  }
  if (event.visibility !== "developer" || broadcasts.length !== 0 ||
      payload.action !== "execute" || payload.author_narrative !== null ||
      payload.author_narrative_source !== null || !nonBlank(run.goal?.source_ref) ||
      !Number.isInteger(run.goal?.version) || run.goal.version <= 0) return null;

  const calls = assistantCalls(transcript), receipts = validations(transcript);
  const accepted = calls.filter(call =>
    call.name === "judgment_decision" && call.arguments?.action === "execute" &&
    receipts.some(receipt => receipt.call_id === call.call_id && receipt.status === "passed"));
  if (accepted.length !== 1) return null;
  const call = accepted[0];
  const owned = receipts.filter(receipt => receipt.call_id === call.call_id);
  if (!nonBlank(call.call_id) || calls.filter(c => c.call_id === call.call_id).length !== 1 ||
      call.arguments.capability !== payload.capability || owned.length !== 1 ||
      owned[0].reason_code !== "judgment_validated" || owned[0].messageIndex <= call.messageIndex ||
      transcript.messages[owned[0].messageIndex]?.provenance !== "tool_result") return null;

  const detail = transcript.messages[owned[0].messageIndex].blocks[owned[0].blockIndex].detail;
  if (detail?.execution_authorized !== false || detail?.canon_written !== false) return null;
  // The existing direct-prose receipt contract explicitly binds the input and goal version.
  if (call.arguments.capability === "prose_writing" ||
      Object.hasOwn(detail, "direct_prose_source_input_ref") || Object.hasOwn(detail, "direct_prose_goal_version")) {
    if (detail.direct_prose_source_input_ref !== run.goal.source_ref ||
        detail.direct_prose_goal_version !== run.goal.version) return null;
  }

  const message = transcript.messages[call.messageIndex];
  if (list(message.blocks).some(block => block.type === "text" && block.text !== "")) return null;
  const matches = list(records).filter(record =>
    record.provider_call_ref === call.pcall && record.provider_run_ref === call.prun);
  if (matches.length !== 1) return null;
  const record = matches[0];
  if (record.work_id !== run.work_id || record.session_id !== run.session_id) return null;
  const scope = scopeForProviderCall(record, transcript);
  const goal = scope?.scopeContent?.goal;
  if (scope?.scopeContent?.work_id !== run.work_id || goal?.provenance !== "application" ||
      goal.source_input_ref !== run.goal.source_ref || goal.version !== run.goal.version ||
      scope.versions?.goal !== run.goal.version) return null;
  const source = providerResponseForCanonicalCall(record, message, call.blockIndex);
  if (!source || source.toolCallCount !== 1 || !isDeepStrictEqual(source.arguments, call.arguments) ||
      (source.contentObserved && source.content !== "")) return null;

  // Delivery identity remains mandatory, but delivery text is not evidence of judgment text.
  if (result?.agent_run?.run_id !== run.run_id || result?.work_id !== run.work_id ||
      result?.session_id !== run.session_id || typeof result?.assistant_message?.text !== "string") return null;
  const trace = result.trace_summary, reply = trace?.reply_record;
  const dispatched = trace?.decision_type === "tool_dispatched" && trace.tool_status === "succeeded" &&
    [trace.tool_name, trace.tool_request_id, trace.tool_result_id].every(nonBlank);
  if (reply != null) {
    if (reply.source_input_ref !== run.goal.source_ref || reply.provider_call_ref !== call.pcall ||
        reply.raw_content !== null || reply.author_narrative_source !== null ||
        !isDeepStrictEqual(call.arguments, reply.model_interpretation)) return null;
  } else if (!dispatched) return null;
  if (!dispatched && result.assistant_message.text !== "") return null;
  return payload;
}

// Proof of the direct native prose operation, independent of final reply text.
// The caller binds the selected delivery to the persisted interaction and
// checks actual author adoption separately.
function nativeProseDispatchMatches(run, result) {
  const trace = result?.trace_summary, tool = result?.tool_result, truth = result?.truthfulness;
  const decision = result?.orchestrator_decision;
  if (!run || ![run.run_id, run.work_id, run.session_id, run.workspace_id, run.parent_turn_ref,
    run.goal?.source_ref].every(nonBlank) || !Number.isSafeInteger(run.goal.version) || run.goal.version < 1 ||
    result?.agent_run?.run_id !== run.run_id || result.agent_run.parent_turn_ref !== run.parent_turn_ref ||
    result.work_id !== run.work_id || result.session_id !== run.session_id ||
    result.workspace_id !== run.workspace_id || !nonBlank(result.interaction_id) ||
    !providerTurnMatchesParent(result.turn_id, run.parent_turn_ref, run.run_id)) return false;
  if (trace?.decision_type !== "tool_dispatched" || trace.tool_name !== "prose_writing" ||
      trace.tool_status !== "succeeded" || ![trace.decision_ref, trace.plan_ref, trace.tool_request_id,
        trace.tool_result_id, trace.writer_provider_call_ref].every(nonBlank) ||
      decision?.decision_id !== trace.decision_ref || decision.decision_type !== "allow_tool" ||
      decision.first_blocking_gate !== null || tool?.tool_name !== trace.tool_name ||
      tool.status !== "succeeded" || tool.tool_request_ref !== trace.tool_request_id ||
      tool.tool_result_id !== trace.tool_result_id || truth?.tool_called !== true ||
      truth.tool_name !== trace.tool_name || truth.tool_status !== "succeeded" ||
      truth.decision_type !== "allow_tool" || truth.production_write_performed !== false ||
      truth.artifact_adopted !== false) return false;
  return true;
}

function boundAuthorEvent(events, broadcasts, run, kind, predicate) {
  if (!Array.isArray(events) || !Array.isArray(broadcasts)) return null;
    const selected = events.filter(event => event.event_type === kind && predicate(event.payload));
    if (selected.length !== 1) return null;
    const event = selected[0], copies = broadcasts.filter(row => row.event_id === event.id);
    if (event.run_id !== run.run_id || event.visibility !== "author" || !nonBlank(event.id) ||
        !Number.isSafeInteger(event.sequence) || event.sequence <= 0 || copies.length !== 1) return null;
    const wire = copies[0];
    return wire.run_id === run.run_id && wire.workspace_id === run.workspace_id &&
      wire.work_id === run.work_id && wire.session_id === run.session_id &&
      wire.event_type === event.event_type && wire.visibility === event.visibility &&
      wire.sequence === event.sequence && (wire.step_ref ?? null) === (event.step_id ?? null) &&
      isDeepStrictEqual(wire.payload, event.payload) ? event : null;
}

export function nativeProseExecutionEvidence({ events, broadcasts, history, records, result, artifact,
  expectedIntent = "none" }) {
  const transcript = history?.transcript, run = transcript?.run;
  if (!nativeProseDispatchMatches(run, result)) return null;
  const trace = result.trace_summary, tool = result.tool_result;

  const receipts = validations(transcript);
  const accepted = assistantCalls(transcript).filter(call => call.name === "prose_writing" &&
    receipts.some(receipt => receipt.call_id === call.call_id && receipt.status === "passed" &&
      receipt.reason_code === "tentative_artifact_validated"));
  if (accepted.length !== 1) return null;
  const call = accepted[0], args = call.arguments;
  if (!nonBlank(call.call_id) || call.pcall !== trace.writer_provider_call_ref ||
      !sourceNativeReceipt(transcript, call, "tentative_artifact_validated") ||
      args?.authoring_intent !== expectedIntent || !nonBlank(artifact?.target_chapter_ref) ||
      (expectedIntent === "continuation" && args.target_chapter_ref !== artifact.target_chapter_ref) ||
      (args.target_chapter_ref !== undefined && args.target_chapter_ref !== artifact.target_chapter_ref)) return null;
  const receipt = receipts.find(entry => entry.call_id === call.call_id);
  const receiptMessage = transcript.messages[receipt.messageIndex];
  const detail = receiptMessage.blocks[receipt.blockIndex].detail;
  if (receiptMessage.provenance !== "tool_result" || detail?.adoption_required !== true ||
      detail.canon_written !== false) return null;
  const matches = list(records).filter(record => record.provider_call_ref === call.pcall &&
    record.provider_run_ref === call.prun);
  if (matches.length !== 1) return null;
  const record = matches[0], scope = scopeForProviderCall(record, { messages: history.sessionMessages ?? transcript.messages });
  const goal = scope?.scopeContent?.goal;
  const source = providerResponseForCanonicalCall(record, transcript.messages[call.messageIndex], call.blockIndex);
  const request = requestFactsFromRecord(record);
  if (record.work_id !== run.work_id || record.session_id !== run.session_id ||
      !providerTurnMatchesParent(record.turn_id, run.parent_turn_ref, run.run_id) ||
      scope?.scopeContent?.work_id !== run.work_id || goal?.provenance !== "application" ||
      goal.source_input_ref !== run.goal.source_ref || goal.version !== run.goal.version ||
      scope.versions?.goal !== run.goal.version || !source ||
      !isDeepStrictEqual(source.arguments, args) || !request.ok ||
      list(request.tools).filter(tool => (tool.function?.name ?? tool.name) === "prose_writing").length !== 1) return null;

  const pending = pendingOf(result), primary = pending.filter(entry => entry.artifact_type === "prose_fragment");
  const normalize = item => ({ ...item, rationale: item.rationale ?? null });
  const refSet = (left, right) => Array.isArray(left) && Array.isArray(right) &&
    left.every(nonBlank) && right.every(nonBlank) && new Set(left).size === left.length &&
    new Set(right).size === right.length && sameRefSet(left, right);
  if (primary.length !== 1 || !isDeepStrictEqual(primary[0], artifact) ||
      !pending.every(entry => entry.adoption_status === "TENTATIVE" && entry.requires_adoption === true &&
        entry.source_tool_result_ref === trace.tool_result_id &&
        artifactItems(entry).every(item => item.provider_call_ref === call.pcall)) ||
      !artifactItemsMatch(list(args.items).map(normalize), artifact) ||
      !artifactItemsMatch(list(tool.output?.items).map(normalize), artifact)) return null;
  const companions = list(args.companion_artifacts).map(normalize);
  const delivered = pending.filter(entry => entry !== primary[0]).flatMap(entry => artifactItems(entry)
    .map(item => ({ ...item, artifact_type: entry.artifact_type })));
  const outputCompanions = list(tool.output?.companion_artifacts).flatMap(group => list(group.items)
    .map(item => ({ ...normalize(item), artifact_type: group.artifact_type })));
  const matchesCompanions = items => items.length === delivered.length &&
    refSet(items.map(itemIdOf), delivered.map(itemIdOf)) &&
    delivered.every(item => items.filter(expected =>
      expected.artifact_type === item.artifact_type && sameItemBytes(expected, item)).length === 1);
  if (!matchesCompanions(companions) || !matchesCompanions(outputCompanions) ||
      !refSet(detail.artifact_refs, [...artifactItems(artifact), ...delivered].map(itemIdOf))) return null;

  const one = (kind, predicate) => boundAuthorEvent(events, broadcasts, run, kind, predicate);
  const gate = one("gate_decided", payload => payload?.decision_ref === trace.decision_ref);
  const start = one("tool_started", payload => payload?.decision_ref === trace.decision_ref);
  const complete = one("tool_completed", payload => payload?.tool_result_ref === trace.tool_result_id);
  const created = one("artifact_created", payload => payload?.interaction_id === result.interaction_id);
  if (!gate || !start || !complete || !created || !nonBlank(gate.step_id) ||
      start.step_id !== gate.step_id || complete.step_id !== gate.step_id ||
      !(gate.sequence < start.sequence && start.sequence < complete.sequence && complete.sequence < created.sequence)) return null;
  const [g, b, c] = [gate.payload, start.payload, complete.payload];
  if (![g,b,c].every(payload => payload.goal_version === run.goal.version) ||
      g.stage !== "orchestrator_decided" || g.decision_type !== "allow_tool" || g.first_blocking_gate !== null ||
      !nonBlank(g.gate_order_version) || g.gate_order_version !== trace.gate_order_version ||
      !isDeepStrictEqual(g.gate_results, trace.gate_results) || !Array.isArray(g.gate_results) ||
      !g.gate_results.every(row => ["pass", "pass_with_note"].includes(row.outcome)) ||
      !["authority","write_boundary"].every(name => g.gate_results.filter(row => row.gate === name).length === 1) ||
      b.stage !== "prose_writing_started" || b.tool_name !== trace.tool_name || b.plan_ref !== trace.plan_ref ||
      c.stage !== "prose_writing_completed" || c.tool_name !== trace.tool_name ||
      !refSet(c.artifact_refs, pending.map(entry => entry.artifact_id))) return null;
  return { kind: "native_prose_execution", action: "execute", capability: "prose_writing",
    call_id: call.call_id, provider_call_ref: call.pcall, decision_ref: trace.decision_ref,
    tool_result_ref: trace.tool_result_id, artifact_ref: artifact.artifact_id };
}

function recordByPcall(records) {
  const map = new Map();
  for (const record of list(records)) {
    const pcall = record?.provider_call_ref;
    if (!nonBlank(pcall)) continue;
    if (map.has(pcall)) return { error: "duplicate" };
    map.set(pcall, record);
  }
  return { map };
}

function responseCalls(record) {
  const calls = record?.response?.body?.tool_calls;
  return Array.isArray(calls) ? calls : [];
}

function argumentObject(call) {
  const supplied = call?.arguments;
  if (isObject(supplied)) return supplied;
  if (typeof supplied !== "string") return null;
  try {
    const parsed = JSON.parse(supplied);
    return isObject(parsed) ? parsed : null;
  } catch {
    return null;
  }
}

function requestFacts(record) {
  const facts = requestFactsFromRecord(record);
  return facts.ok ? facts : null;
}

function appendedValidation(appendedFact) {
  if (!isObject(appendedFact) || appendedFact.role !== "tool") return null;
  return appendedFact.toolResults.length === 1 ? appendedFact.toolResults[0] : null;
}

function exchangeShape(calls, validationBlocks, bound, expected, transportErrors, reviewed) {
  const total = expected + Number(reviewed);
  return allTrue(
    calls.length === total,
    validationBlocks.length === total,
    calls.slice(0, expected).every((call) => call.name === "revise_pending_artifact"),
    !reviewed || calls[expected]?.name === "report_quality_findings",
    new Set(calls.map((call) => call.pcall)).size === total,
    new Set(calls.map((call) => call.prun)).size === total,
    bound.map?.size === total + transportErrors,
    bound.map && [...bound.map.values()].filter((record) => record?.response?.status === "error").length === transportErrors,
  );
}

function rejectedResponse(call, argumentsValue, validation, expectedArguments) {
  if (!isObject(call) || !isObject(argumentsValue)) return false;
  return allTrue(
    sameJson(argumentsValue, expectedArguments),
    validation?.status === "failed",
    validation?.reason_code === "capability_not_available",
    validation?.call_id === call.call_id,
  );
}
export function strictPrefix(firstRequest, secondRequest) {
  return allTrue(
    firstRequest !== null,
    secondRequest !== null,
    secondRequest?.length === firstRequest?.length + 2,
    same(secondRequest?.slice(0, firstRequest?.length), firstRequest),
  );
}

function stableValue(value) {
  if (Array.isArray(value)) return value.map(stableValue);
  if (!isObject(value)) return value;
  return Object.fromEntries(
    Object.keys(value)
      .sort()
      .map((key) => [key, stableValue(value[key])]),
  );
}

function sameJson(left, right) {
  return same(stableValue(left), stableValue(right));
}

function argumentsMatch(left, right) {
  if (typeof left === "string" && typeof right === "string") return left === right;
  const leftArguments = argumentObject({ arguments: left });
  const rightArguments = argumentObject({ arguments: right });
  return allTrue(
    isObject(leftArguments),
    isObject(rightArguments),
    sameJson(leftArguments, rightArguments),
  );
}

function nativeCallId(firstResponseCall, first) {
  return nonBlank(firstResponseCall?.id) ? firstResponseCall.id : first.call_id;
}

function appendedCallMatches(call, first, firstResponseCall, format) {
  if (!isObject(call)) return false;
  const expectedId = nativeCallId(firstResponseCall, first);
  const idMatches = format === AUTHORING_REQUEST_IR
    ? (call.hasProviderCallId
        ? call.nativeId === (firstResponseCall?.id ?? null)
        : call.callId === expectedId)
    : call.callId === expectedId;
  return allTrue(
    idMatches,
    call.name === first.name,
    call.name === firstResponseCall?.name,
    argumentsMatch(call.arguments, first.arguments),
    argumentsMatch(call.arguments, firstResponseCall?.arguments),
  );
}

export function appendedAssistantMatches(assistant, first, firstResponseCall, format) {
  return allTrue(
    get(assistant, "role") === "assistant",
    list(get(assistant, "toolCalls")).length === 1,
    appendedCallMatches(list(get(assistant, "toolCalls"))[0], first, firstResponseCall, format),
  );
}

function appendedValidationMatches(toolFact, failedPayload, first, expectedId, format) {
  const result = appendedValidation(toolFact);
  return allTrue(
    get(toolFact, "role") === "tool",
    isObject(result),
    format === AUTHORING_REQUEST_IR || result?.toolCallId === expectedId,
    result?.callId === first.call_id,
    get(result?.payload, "type") === "validation_result",
    get(result?.payload, "call_id") === first.call_id,
    get(result?.payload, "status") === "failed",
    get(result?.payload, "reason_code") === "capability_not_available",
    get(failedPayload, "type") === "validation_result",
    get(failedPayload, "call_id") === first.call_id,
    get(failedPayload, "status") === "failed",
    get(failedPayload, "reason_code") === "capability_not_available",
  );
}

// 第二请求追加的 assistant/tool 事实必须逐项复述第一轮原生响应：
// id/name/参数结构/数量一致，且关联 validation 仍指向同一调用。
function appendedNativeResult(appendedFacts, first, firstResponseCall, format) {
  if (!isObject(first)) return false;
  const expectedId = nativeCallId(firstResponseCall, first);
  const assistant = appendedFacts[0];
  const tool = appendedFacts[1];
  const failedPayload = appendedValidation(tool)?.payload;
  return allTrue(
    appendedFacts.length === 2,
    appendedAssistantMatches(assistant, first, firstResponseCall, format),
    appendedValidationMatches(tool, failedPayload, first, expectedId, format),
    !appendedFacts.some((message) => get(message, "role") === "user"),
  );
}

function requestCarries(scope, originalBody, findingInstruction) {
  const operation = scope?.scopeContent?.operation;
  const grant = operation?.quality_revision;
  return allTrue(
    nonBlank(originalBody),
    grant?.base_body === originalBody,
    grant?.base_hash === (nonBlank(originalBody) ? createHash("sha256").update(originalBody, "utf8").digest("hex") : null),
    !nonBlank(findingInstruction) || list(grant?.findings).some(f => f?.suggested_revision?.instruction === findingInstruction),
  );
}

function itemHasRevisionBytes(item) {
  if (!isObject(item)) return false;
  return allTrue(
    nonBlank(item.item_id),
    typeof item.title === "string",
    typeof item.body === "string",
    item.rationale == null || typeof item.rationale === "string",
  );
}

function legalItems(argumentsValue) {
  const items = list(get(argumentsValue, "items"));
  return allTrue(items.length > 0, items.every(itemHasRevisionBytes));
}

function callRecordFor(bound, call) {
  if (!call || !bound.map) return null;
  return bound.map.get(call.pcall);
}

function responseStep(bound, calls, validationBlocks, index) {
  const call = calls[index];
  const record = callRecordFor(bound, call);
  const responseCall = responseCalls(record)[0];
  return {
    call, record, responseCall,
    arguments: argumentObject(responseCall),
    facts: requestFacts(record),
    validation: validationBlocks[index],
  };
}

function feedbackPair(prior, next) {
  const previousRequest = prior.facts?.messages ?? null;
  const nextRequest = next.facts?.messages ?? null;
  const appended = prior.facts && next.facts
    ? next.facts.messageFacts.slice(previousRequest.length)
    : [];
  return {
    prefix: strictPrefix(previousRequest, nextRequest),
    nativeResult: appendedNativeResult(appended, prior.call, prior.responseCall, next.facts?.format),
  };
}

// The explicit quality-review stage is required by the desktop revision scenario.
// Its call, receipt, candidate and actual reviewed bytes must all agree.
function reviewedRevisionMatches(review, last, turn, sessionMessages) {
  const source = turn?.trace_summary?.quality_review_source;
  const pending = list(turn?.adoption_state?.pending);
  const candidate = pending.find(item => item.artifact_id === source?.artifact_ref);
  const body = candidate?.payload?.items?.[0]?.body;
  const scope = scopeForProviderCall(review.record, { messages: sessionMessages })?.scopeContent;
  return allTrue(
    turn?.quality_review?.review_status === "completed",
    pending.length === 1,
    nonBlank(source?.artifact_ref),
    nonBlank(body),
    candidate?.source_tool_result_ref === source?.source_tool_result_ref,
    candidate?.target_chapter_ref === source?.target_chapter_ref,
    source?.prose_sha256 === (nonBlank(body) ? createHash("sha256").update(body, "utf8").digest("hex") : null),
    same(turn?.quality_review?.findings, review.arguments?.findings),
    review.call?.name === "report_quality_findings",
    review.call?.pcall === turn?.trace_summary?.evaluator_provider_call_ref,
    review.call?.messageIndex > last.validation?.messageIndex,
    review.validation?.call_id === review.call?.call_id,
    review.validation?.status === "passed",
    review.validation?.reason_code === "quality_findings_validated",
    review.validation?.messageIndex > review.call?.messageIndex,
    review.record?.response?.status === "ok",
    review.responseCall?.name === "report_quality_findings",
    Array.isArray(review.arguments?.findings),
    scope?.authoring_task?.kind === "quality_evaluation",
    same(scope?.authoring_task?.scope?.refs, [source?.artifact_ref]),
    scope?.authoring_task?.scope?.target_chapter_ref === source?.target_chapter_ref,
    scope?.operation?.prose_text === body,
  );
}

// Each logical response and feedback receipt is independently bound to the
// actual call, with a fixed scenario expectation rather than the observed count.
export function retryExchangeChecks({
  transcript, sessionMessages, records, originalBody, findingInstruction,
  expectedInvalidArguments = [{}], expectedTransportErrors = 0,
  reviewedTurn = null,
}) {
  const calls = assistantCalls(transcript);
  const validationBlocks = validations(transcript);
  const bound = recordByPcall(records);
  const expected = expectedInvalidArguments.length + 1;
  const steps = Array.from({ length: expected }, (_, index) =>
    responseStep(bound, calls, validationBlocks, index));
  const first = steps[0];
  const last = steps.at(-1);
  const reviewed = reviewedTurn !== null;
  const review = reviewed ? responseStep(bound, calls, validationBlocks, expected) : null;
  const rejected = steps.slice(0, -1);
  const feedback = rejected.map((prior, index) => feedbackPair(prior, steps[index + 1]));
  const lastClosed = allTrue(
    last.validation?.status === "passed",
    last.validation?.call_id === last.call?.call_id,
  );

  return {
    lastLegalResponse: last.record,
    lastLegalArguments: last.arguments,
    lastGrant: scopeForProviderCall(last.record, { messages: sessionMessages })?.scopeContent?.operation?.quality_revision,
    checks: {
      revision_exchange_has_expected_calls: exchangeShape(calls, validationBlocks, bound, expected, expectedTransportErrors, reviewed),
      ...(reviewed ? { revision_review_matches_new_candidate: reviewedRevisionMatches(review, last, reviewedTurn, sessionMessages) } : {}),
      rejected_responses_have_expected_invalid_arguments_and_receipts:
        rejected.every((step, index) => rejectedResponse(step.call, step.arguments, step.validation, expectedInvalidArguments[index])),
      each_retry_request_preserves_strict_prefix: feedback.every((pair) => pair.prefix),
      each_retry_request_appends_only_native_result: feedback.every((pair) => pair.nativeResult),
      last_response_is_legal_local_revision: allTrue(
        isObject(last.call),
        isObject(last.arguments),
        legalItems(last.arguments),
        get(last.responseCall, "name") === "revise_pending_artifact",
        lastClosed,
      ),
      last_validation_is_closed: lastClosed,
      revision_request_carries_source_bytes_and_findings:
        requestCarries(scopeForProviderCall(first.record, { messages: sessionMessages }), originalBody, findingInstruction),
    },
    measured: {
      revision_call_count: calls.slice(0, expected).length,
      revision_physical_attempts: bound.map ? bound.map.size - Number(reviewed) : null,
      revision_pcalls: calls.slice(0, expected).map((call) => call.pcall),
      revision_pruns: calls.slice(0, expected).map((call) => call.prun),
      ...(reviewed ? { review_pcall: review.call?.pcall ?? null, review_prun: review.call?.prun ?? null } : {}),
      first_reason_code: nullIfUndefined(get(first.validation, "reason_code")),
      last_status: nullIfUndefined(get(last.validation, "status")),
      revision_item_ids: list(get(last.arguments, "items")).map((item) => get(item, "item_id")),
      request_message_counts: steps.map((step) => step.facts?.messages?.length ?? null),
    },
  };
}
function pendingOf(turnResult) {
  return list(turnResult?.adoption_state?.pending);
}

function artifactById(turnResult, artifactId) {
  const found = pendingOf(turnResult).find((artifact) => artifact?.artifact_id === artifactId);
  if (!found) return null;
  return found;
}

// 调用方已用 isObject 关闭缺失项；这里只比较真实 item 的字段字节。
function sameItemBytes(left, right) {
  return allTrue(
    left.item_id === right.item_id,
    left.title === right.title,
    left.body === right.body,
    left.rationale === right.rationale,
  );
}

function selectedFindingRefs(actionPayload) {
  return list(actionPayload?.quality_finding_refs).filter(nonBlank);
}

function sameRefSet(left, right) {
  const leftSet = [...new Set(left)].sort();
  const rightSet = [...new Set(right)].sort();
  return same(leftSet, rightSet);
}

function pendingIdSet(turnResult) {
  return new Set(pendingOf(turnResult).map((artifact) => artifact?.artifact_id).filter(nonBlank));
}

function evidenceSpans(finding) {
  return list(finding?.evidence_spans);
}

// Independent D3 proof: rebuild the sibling from exact persisted source bytes,
// bound finding intervals and the actual native response, not from the generated
// candidate or the application's segment allocator.
export function mappedLocalRevisionMatches({ originalItem, revisedItem, spans, scope, argumentsValue }) {
  const original = originalItem?.body;
  const segments = list(scope?.target_segments);
  const items = list(argumentsValue?.items);
  if (!nonBlank(original) || !nonBlank(revisedItem?.body) || !segments.length || !items.length) return false;
  const bytes = Buffer.from(original, "utf8");
  const hash = value => createHash("sha256").update(value).digest("hex");
  const read = (start, end) => {
    if (!Number.isInteger(start) || !Number.isInteger(end) || start < 0 || end <= start || end > bytes.length) return null;
    const raw = bytes.subarray(start, end);
    const value = raw.toString("utf8");
    return Buffer.from(value, "utf8").equals(raw) ? value : null;
  };
  if (scope.base_body !== original || scope.base_hash !== hash(bytes) ||
      scope.modification_scope !== "target_segments" ||
      argumentsValue?.modification_scope !== "target_segments" ||
      !nonBlank(scope.target_artifact_ref) ||
      argumentsValue.pending_artifact_ref !== scope.target_artifact_ref) return false;

  const merge = ranges => {
    const merged = [];
    for (const [start, end] of [...ranges].sort((a, b) => a[0] - b[0] || a[1] - b[1])) {
      const prior = merged.at(-1);
      if (prior && start <= prior[1]) prior[1] = Math.max(prior[1], end);
      else merged.push([start, end]);
    }
    return merged;
  };
  const evidence = [];
  for (const span of list(spans)) {
    const start = span?.start_offset, end = span?.end_offset;
    if (!nonBlank(span?.text) || read(start, end) !== span.text) return false;
    evidence.push([start, end]);
  }
  if (!evidence.length) return false;

  const byId = new Map();
  let priorEnd = -1, priorIndex = -1;
  for (const segment of segments) {
    const start = segment?.byte_start, end = segment?.byte_end;
    const raw = read(start, end);
    if (raw === null || raw !== segment.raw || hash(raw) !== segment.sha256 ||
        !nonBlank(segment.segment_id) || byId.has(segment.segment_id) ||
        !Number.isInteger(segment.index) || segment.index <= priorIndex || start < priorEnd) return false;
    byId.set(segment.segment_id, segment);
    priorEnd = end;
    priorIndex = segment.index;
  }
  if (!same(merge(segments.map(s => [s.byte_start, s.byte_end])), merge(evidence))) return false;
  const ids = list(argumentsValue.target_segment_ids);
  if (ids.length !== byId.size || new Set(ids).size !== ids.length || ids.some(id => !byId.has(id))) return false;
  const consumed = new Set(), itemIds = new Set(), patches = [];
  for (const item of items) {
    const mapped = list(item?.target_segment_ids);
    if (!itemHasRevisionBytes(item) || !nonBlank(item.body) || !mapped.length || itemIds.has(item.item_id)) return false;
    itemIds.add(item.item_id);
    const region = [];
    for (const id of mapped) {
      const segment = byId.get(id), prior = region.at(-1);
      if (!segment || consumed.has(id) ||
          (prior && (segment.index !== prior.index + 1 || segment.byte_start !== prior.byte_end))) return false;
      consumed.add(id);
      region.push(segment);
    }
    // The existing mapping contract keeps a region's original trailing paragraph separator.
    const last = region.at(-1);
    const separator = last.raw.match(/(?:(?:\r\n|\n|\r)[ \t]*){2,}$/u)?.[0] ?? "";
    patches.push({ start: region[0].byte_start, end: last.byte_end, body: item.body + separator });
  }
  if (consumed.size !== byId.size) return false;
  patches.sort((a, b) => a.start - b.start);
  const output = [];
  let cursor = 0;
  for (const patch of patches) {
    if (patch.start < cursor) return false;
    output.push(bytes.subarray(cursor, patch.start), Buffer.from(patch.body, "utf8"));
    cursor = patch.end;
  }
  output.push(bytes.subarray(cursor));
  const reconstructed = Buffer.concat(output);
  return !reconstructed.equals(bytes) &&
    reconstructed.equals(Buffer.from(revisedItem.body, "utf8")) &&
    revisedItem.title === originalItem.title &&
    revisedItem.item_id === items[0].item_id && revisedItem.rationale === (items[0].rationale ?? null) &&
    !Object.hasOwn(revisedItem, "target_segment_ids");
}

function referencedRevisionArtifact(childTurnResult) {
  const referenced = getIn(childTurnResult, ["trace_summary", "quality_review_source", "artifact_ref"]);
  if (!referenced) return null;
  return artifactById(childTurnResult, referenced);
}

function revisionArtifactOf(childTurnResult) {
  return referencedRevisionArtifact(childTurnResult);
}

function siblingTentative(revisionArtifact, sourceArtifactId, childTurnResult) {
  return allTrue(
    isObject(revisionArtifact),
    revisionArtifact?.artifact_type === "prose_fragment",
    revisionArtifact?.adoption_status === "TENTATIVE",
    revisionArtifact?.artifact_id !== sourceArtifactId,
    pendingOf(childTurnResult).length === 1,
    !pendingIdSet(childTurnResult).has(sourceArtifactId),
  );
}

function provenanceBound({
  childTurnResult,
  actionPayload,
  selectedRefs,
  sourceTurnId,
  sourceArtifactId,
  sourceOriginal,
  revisionArtifact,
}) {
  if (!isObject(childTurnResult)) return false;
  return allTrue(
    getIn(revisionArtifact, ["payload", "revision_of"]) === sourceArtifactId,
    nonBlank(sourceOriginal?.source_tool_result_ref),
    getIn(revisionArtifact, ["payload", "registration_source_ref"]) === sourceOriginal?.source_tool_result_ref,
    revisionArtifact?.target_chapter_ref === sourceOriginal?.target_chapter_ref,
    sameRefSet(selectedFindingRefs(actionPayload), selectedRefs),
    sameRefSet(list(getIn(childTurnResult, ["agent_run", "trigger", "quality_finding_refs"])), selectedRefs),
    getIn(childTurnResult, ["agent_run", "trigger", "target_artifact_ref"]) === sourceArtifactId,
    getIn(childTurnResult, ["agent_run", "trigger", "source_turn_ref"]) === sourceTurnId,
  );
}

function uniqueItemsById(items) {
  const ids = list(items).map(itemIdOf);
  return allTrue(
    items.length > 0,
    ids.every(nonBlank),
    new Set(ids).size === ids.length,
  );
}

// Ordinary source prose still binds its complete provider items one to one.
function artifactItemsMatch(responseItems, artifact) {
  const items = artifactItems(artifact);
  const responses = list(responseItems);
  return uniqueItemsById(items) && uniqueItemsById(responses) && items.length === responses.length &&
    items.every(item => {
      const matches = responses.filter(response => itemIdOf(response) === itemIdOf(item));
      return matches.length === 1 && sameItemBytes(item, matches[0]);
    });
}

// 原稿保留同样核验完整 item 集合，不能只核首项。
function originalPreserved(sourceOriginal, sourceWireOriginal) {
  const sourceItems = artifactItems(sourceOriginal);
  const originalItems = artifactItems(sourceWireOriginal);
  if (!uniqueItemsById(sourceItems) || !uniqueItemsById(originalItems)) return false;
  if (sourceItems.length !== originalItems.length) return false;
  return allTrue(
    sourceOriginal.adoption_status === "TENTATIVE",
    sourceItems.every((sourceItem) => {
      const matches = originalItems.filter(
        (originalItem) => itemIdOf(originalItem) === itemIdOf(sourceItem),
      );
      return matches.length === 1 && sameItemBytes(sourceItem, matches[0]);
    }),
  );
}

function noAutoDecision(childTurnResult) {
  if (!isObject(childTurnResult)) return false;
  return allTrue(
    getIn(childTurnResult, ["truthfulness", "artifact_adopted"]) !== true,
    getIn(childTurnResult, ["truthfulness", "production_write_performed"]) !== true,
    list(getIn(childTurnResult, ["adoption_state", "resolved"])).length === 0,
  );
}

function actionsTargetRevision(childTurnResult, revisionArtifact) {
  const actions = list(get(childTurnResult, "available_actions"));
  const target = get(revisionArtifact, "artifact_id");
  return allTrue(
    actions.length > 0,
    actions.every((action) => get(action, "target_ref") === target),
  );
}

function artifactItems(artifact) {
  return list(getIn(artifact, ["payload", "items"]));
}

function firstItem(artifact) {
  return artifactItems(artifact)[0];
}

function itemIdOf(item) {
  return get(item, "item_id");
}

function revisionScopeOf(finding) {
  const scope = get(finding, "revision_scope") || get(finding, "impact_scope");
  return text(scope).toLowerCase();
}

function artifactFacts(input) {
  const revisionArtifact = revisionArtifactOf(input.childTurnResult);
  const exactMapping = artifactItems(input.sourceOriginal).length === 1 &&
    artifactItems(revisionArtifact).length === 1 && list(input.sourceFindings).length > 0 &&
    list(input.sourceFindings).every(finding => revisionScopeOf(finding) === "local") &&
    nonBlank(input.lastLegalResponse?.provider_call_ref) &&
    firstItem(revisionArtifact)?.provider_call_ref === input.lastLegalResponse.provider_call_ref &&
    mappedLocalRevisionMatches({ originalItem: firstItem(input.sourceOriginal), revisedItem: firstItem(revisionArtifact),
      spans: list(input.sourceFindings).flatMap(evidenceSpans), scope: input.lastGrant, argumentsValue: input.lastLegalArguments });
  return {
    exactMapping,
    revisionArtifact,
    revisionItem: firstItem(revisionArtifact),
    responseItems: list(get(input.lastLegalArguments, "items")),
    scope: revisionScopeOf(list(input.sourceFindings)[0] || input.sourceFinding),
  };
}

function artifactChecksFor(input, facts) {
  return {
    revision_artifact_is_sibling_tentative:
      siblingTentative(facts.revisionArtifact, input.sourceArtifactId, input.childTurnResult),
    revision_provenance_binds_source_and_findings:
      provenanceBound({
        childTurnResult: input.childTurnResult,
        actionPayload: input.actionPayload,
        selectedRefs: input.selectedRefs,
        sourceTurnId: input.sourceTurnId,
        sourceArtifactId: input.sourceArtifactId,
        sourceOriginal: input.sourceOriginal,
        revisionArtifact: facts.revisionArtifact,
      }),
    artifact_items_match_last_legal_response_bytes:
      facts.exactMapping,
    original_artifact_unchanged_and_tentative:
      originalPreserved(input.sourceOriginal, input.sourceWireOriginal),
    out_of_scope_bytes_preserved:
      facts.exactMapping,
    no_auto_adopt_discard_supersede: noAutoDecision(input.childTurnResult),
    revision_actions_target_revision_only:
      actionsTargetRevision(input.childTurnResult, facts.revisionArtifact),
  };
}

function artifactMeasuredFor(input, facts) {
  const sourceItem = firstItem(input.sourceOriginal);
  return {
    source_artifact_id: input.sourceArtifactId,
    revision_artifact_id: nullIfUndefined(get(facts.revisionArtifact, "artifact_id")),
    revision_item_ids: artifactItems(facts.revisionArtifact).map(itemIdOf).filter(nonBlank),
    response_item_ids: facts.responseItems.map(itemIdOf).filter(nonBlank),
    original_body_length: stringLength(get(sourceItem, "body")),
    revision_body_length: stringLength(get(facts.revisionItem, "body")),
    revision_scope: facts.scope || null,
  };
}

export function revisionArtifactChecks(input) {
  const facts = artifactFacts(input);
  return {
    revisionArtifact: facts.revisionArtifact,
    checks: artifactChecksFor(input, facts),
    measured: artifactMeasuredFor(input, facts),
  };
}

function eventTypesAfter(wire, topic, since, eventTypes) {
  return list(wire).filter((record) => {
    if (record?.direction !== "received" || frameEvent(record) !== "agent_event") return false;
    const frame = frameOf(record);
    if (!frame || frame[2] !== topic || record.at < since) return false;
    return eventTypes === null || eventTypes.has(text(frameBody(record)?.event_type));
  });
}

export function revisionDecisionEvents(wire, topic, since) {
  return eventTypesAfter(
    wire,
    topic,
    since,
    new Set(["artifact_adopted", "artifact_discarded", "artifact_superseded"]),
  );
}

// 同次 source run 的公开事件只沿既有 frame reader 定位，不重建 wire 协议。
function sourceRunEvents(wire, options = {}) {
  const { topic, since, runId } = options ?? {};
  if (!nonBlank(topic) || typeof since !== "string" || since === "" || !nonBlank(runId)) return [];
  return eventTypesAfter(wire, topic, since, null).filter(record => frameBody(record)?.run_ref === runId);
}
export function sourceMissionEvents(wire, options = {}) {
  return sourceRunEvents(wire, options).filter(record => frameBody(record).event_type === "mission_derived");
}

// 展示核对的上下文见证：只提供本 run 已发布的完整原叙述；不复制 UI 的显示/去重决策。
// renderedNarrativeNodes 可省略已在主回复交付的其它来源，但使命本身必须完整出现。
export function sourceMissionNarrativeContext(wire, options = {}) {
  const byId = new Map();
  for (const record of sourceRunEvents(wire, options)) {
    const event = frameBody(record);
    if (event.visibility !== "author" || !nonBlank(event.event_id) || !Number.isInteger(event.sequence)) continue;
    const narrative = nonBlank(event.payload?.author_narrative) ? event.payload.author_narrative :
      event.event_type === "exploration_observed" && nonBlank(event.summary) ? event.summary : null;
    if (narrative === null) continue;
    const previous = byId.get(event.event_id);
    if (previous && (previous.narrative !== narrative || previous.sequence !== event.sequence)) {
      return { narratives: [], targetIndex: -1 };
    }
    byId.set(event.event_id, { event_id: event.event_id, sequence: event.sequence, narrative });
  }
  const events = [...byId.values()].sort((a, b) => a.sequence - b.sequence);
  return { narratives: events.map(event => event.narrative),
    targetIndex: events.findIndex(event => event.event_id === options.missionEventId) };
}
function qualityCardVisible(quality) {
  return [
    "质量复核：发现",
    "原句",
    "位置",
    "判断理由",
    "影响范围",
    "置信度",
    REVISION_BUTTON,
  ].every((value) => quality.includes(value));
}

function revisionCandidateVisible(revision) {
  return allTrue(revision.includes("修订稿"), revision.includes("保存修订稿"));
}

// 作者可见 token 检查唯一实现来自 `author_visible/leak_scan.mjs`（同一 SSOT，全类别扫描）。
function authorSafeTexts(texts) {
  return scanAuthorVisibleTexts(list(texts).map((value) => text(value))).ok;
}

export function revisionUiChecks({ qualityVisible, revisionVisible, why, userMessages }) {
  const quality = text(qualityVisible);
  const revision = text(revisionVisible);
  const whyText = text(why);
  return {
    quality_card_shows_evidence_and_scope: qualityCardVisible(quality),
    revision_candidate_visible_independently: revisionCandidateVisible(revision),
    revision_kept_original_action_visible: revision.includes("原稿"),
    author_visible_copy_has_no_internal_protocol_codes:
      authorSafeTexts([quality, revision, whyText]),
    why_panel_is_author_safe:
      whyText.includes("回放只读取已保存记录，不会重新调用模型") &&
      whyText.includes("基于本轮已保存的推理记录生成回放") &&
      authorSafeTexts([whyText]),
    no_second_user_message_after_action: list(userMessages).length === 1,
  };
}

// The revision journey starts from a real selected, initially empty chapter.
// Match the actual calls in persisted assistant order, not stage names or a
// provider log timestamp. The shared call verifier owns the full pair count,
// response comparison and current session history binding.
function sourceExchangeFacts(history, records) {
  const transcript = history?.transcript;
  const messages = list(transcript?.messages);
  const model = messages.filter(message => message?.role === "assistant" && message.provenance === "model");
  return model.map(message => {
    const matches = list(records).filter(record => record.provider_call_ref === message.provider_call_ref &&
      record.provider_run_ref === message.provider_run_ref);
    const record = matches.length === 1 ? matches[0] : null;
    const facts = requestFactsFromRecord(record);
    const bindings = record && canonicalRequestBindingsForProviderCall(record, { messages: history.sessionMessages });
    const calls = list(message.blocks).flatMap((block, index) => block.type === "tool_call" ?
      [{ ...block, response: providerResponseForCanonicalCall(record, message, index) }] : []);
    return { record, facts, bindings, calls, scope: facts.scopeMessages?.at(-1)?.scopeContent };
  });
}

function sourceRequestIdentity(exchange, run) {
  const { record, facts, bindings } = exchange;
  const actual = facts.run;
  return Boolean(record && facts.ok && facts.format === AUTHORING_REQUEST_IR && bindings &&
    actual?.profile_ref === SOURCE_PROFILE && actual.run_id === run.run_id &&
    actual.work_id === run.work_id && actual.workspace_id === run.workspace_id &&
    actual.session_id === run.session_id && actual.parent_turn_ref === run.parent_turn_ref &&
    isDeepStrictEqual(actual.goal, run.goal) &&
    record.work_id === run.work_id && record.session_id === run.session_id);
}

function exactSourceTool(exchange, name) {
  return exchange?.calls.length === 1 && exchange.calls[0].name === name &&
    Boolean(exchange.calls[0].response) &&
    exchange.facts.tools.filter(tool => tool.name === name).length === 1;
}

function sourceNativeReceipt(transcript, call, reason) {
  const receipts = validations(transcript).filter(receipt => receipt.call_id === call?.call_id);
  const calls = assistantCalls(transcript).filter(entry => entry.call_id === call?.call_id);
  return receipts.length === 1 && calls.length === 1 &&
    receipts[0].status === "passed" && receipts[0].reason_code === reason &&
    receipts[0].messageIndex > calls[0].messageIndex;
}

function sourceChapterRead(read, prose, target, workId) {
  const call = read?.calls[0];
  if (call?.arguments?.action !== "explore" || call.arguments.explore_request?.tool !== "chapter_read") return false;
  let query;
  try { query = JSON.parse(call.arguments.explore_request.query); } catch { return false; }
  const observation = list(prose?.facts?.toolResults).filter(result => result.callId === call.call_id &&
    result.payload?.type === "observation");
  const leaf = observation[0]?.payload;
  return isObject(query) && query.chapter_ref === target && query.offset === 0 &&
    observation.length === 1 && leaf?.status === "ok" && leaf.content?.tool === "chapter_read" &&
    leaf.coverage?.chapter_ref === target && leaf.coverage?.work_id === workId &&
    leaf.content?.facts?.prose_chars === 0 && leaf.next_offset == null &&
    nonBlank(leaf.content?.observation_ref) &&
    list(prose.calls[0]?.arguments?.self_report?.used_context_refs).includes(leaf.content.observation_ref);
}

function sourceCandidateMatches(prose, result, artifact, persisted) {
  const call = prose?.calls[0], args = call?.response?.arguments;
  const ref = prose?.record?.provider_call_ref;
  // Optional rationale is represented as null by the persisted candidate.
  const items = list(args?.items).map(item => ({ ...item, rationale: item.rationale ?? null }));
  return Boolean(args && args.authoring_intent === "none" &&
    (args.target_chapter_ref === undefined || args.target_chapter_ref === artifact.target_chapter_ref) &&
    artifact.adoption_status === "TENTATIVE" && artifact.requires_adoption === true &&
    artifact.artifact_type === "prose_fragment" && artifactItemsMatch(items, artifact) &&
    originalPreserved(persisted, artifact) &&
    artifactItems(artifact).every(item => item.provider_call_ref === ref) &&
    result.trace_summary?.writer_provider_call_ref === ref &&
    result.truthfulness?.production_write_performed === false &&
    result.truthfulness?.artifact_adopted === false);
}

function sourceQualityMatches(quality, feedback, result, artifact) {
  const scope = quality?.scope, next = feedback?.scope?.operation?.quality_feedback;
  const ref = quality?.record?.provider_call_ref;
  const review = result.quality_review, source = result.trace_summary?.quality_review_source;
  const body = firstItem(artifact)?.body;
  const findings = list(quality?.calls[0]?.response?.arguments?.findings);
  const accepted = list(review?.findings);
  return typeof body === "string" && artifactItems(artifact).length === 1 &&
    scope?.operation?.prose_text === body &&
    isDeepStrictEqual(scope.authoring_task?.scope?.refs, [artifact.artifact_id]) &&
    scope.authoring_task?.scope?.target_chapter_ref === artifact.target_chapter_ref &&
    review?.review_status === "completed" && accepted.length > 0 &&
    findings.length === accepted.length && findings.every(f => nonBlank(f?.quality_finding_id)) &&
    new Set(findings.map(f => f.quality_finding_id)).size === findings.length &&
    sameRefSet(findings.map(f => f.quality_finding_id), accepted.map(f => f?.quality_finding_id)) &&
    source?.artifact_ref === artifact.artifact_id && source.source_tool_result_ref === artifact.source_tool_result_ref &&
    source.target_chapter_ref === artifact.target_chapter_ref &&
    source.prose_sha256 === createHash("sha256").update(body, "utf8").digest("hex") &&
    result.trace_summary?.evaluator_provider_call_ref === ref &&
    next?.candidate_available === true && next.evaluator_provider_call_ref === ref &&
    isDeepStrictEqual(next.source, source) && isDeepStrictEqual(next.review, review);
}

function sourceAuthorityMatches(history, run, target, exchanges) {
  const record = history?.record;
  let authority;
  try { authority = typeof record?.authority_scope === "string" ? JSON.parse(record.authority_scope) : record?.authority_scope; }
  catch { return false; }
  if (!record || record.id !== run.run_id || record.profile_ref !== SOURCE_PROFILE ||
      record.work_id !== run.work_id || record.session_id !== run.session_id ||
      record.workspace_id !== run.workspace_id || record.parent_turn_ref !== run.parent_turn_ref ||
      record.goal_version !== 1 || authority?.draft_chapter_ref !== target || authority.production_write !== false) return false;
  // The source read and candidate exchanges must still hold the original goal's exact chapter grant.
  return exchanges.filter(exchange => exchange.calls.some(call => ["chapter_mission", "judgment_decision", "prose_writing"].includes(call.name)))
    .every(exchange => {
      const scope = exchange.scope, grant = scope?.operation?.runtime?.authority_scope;
      return scope?.goal?.source_input_ref === run.parent_turn_ref && scope.goal.version === 1 &&
        scope.goal.provenance === "application" && scope.work_id === run.work_id &&
        grant?.draft_chapter_ref === target && grant.production_write === false;
    });
}

function sourceSystemMatches(exchanges, persistedRules) {
  // AuthoringTranscript.system_run_rules/1 persists the run's role rules and
  // protocol versions; RequestIR.SystemEnvelope adds the runtime product identity.
  const first = exchanges[0]?.facts.system;
  if (!isObject(first) || !isObject(persistedRules)) return false;
  const { identity_ref: identity, ...rules } = first;
  return isObject(identity) && nonBlank(identity.version) &&
    typeof identity.content_hash === "string" && /^[a-f0-9]{64}$/u.test(identity.content_hash) &&
    rules.run_role === "judgment" && nonBlank(rules.instructions) &&
    isDeepStrictEqual(rules, persistedRules) &&
    exchanges.every(exchange => isDeepStrictEqual(exchange.facts.system, first));
}

export function sourceMainAgentChecks({ history, records, authorTarget, result, artifact, persisted, mission }) {
  const run = history?.transcript?.run;
  const exchanges = sourceExchangeFacts(history, records);
  const authorMission = mission?.source === "author";
  const [derive, read, prose, quality, feedback] = authorMission ? [null, ...exchanges] : exchanges;
  const target = artifact?.target_chapter_ref;
  const identity = Boolean(run?.profile_ref === SOURCE_PROFILE && run.goal?.version === 1 &&
    run.goal.source_ref === run.parent_turn_ref && target === authorTarget && nonBlank(target) &&
    exchanges.length === (authorMission ? 4 : 5) &&
    sourceAuthorityMatches(history, run, target, exchanges) &&
    sourceSystemMatches(exchanges, history.transcript.system) &&
    exchanges.every(exchange => sourceRequestIdentity(exchange, run) &&
      !exchange.facts.tools.some(tool => ["submit_tentative_artifact", "agent_plan_draft", "agent_plan_revision"].includes(tool.name))) &&
    result?.agent_run?.run_id === run.run_id && result.agent_run.profile_ref === SOURCE_PROFILE &&
    result.work_id === run.work_id && result.session_id === run.session_id);
  const missionUsed = Boolean(mission && !mission.degraded && prose?.scope?.operation?.chapter_mission &&
    ["mission_id", "statement", "must_advance", "must_avoid", "provider_call_ref"].every(key =>
      isDeepStrictEqual(prose.scope.operation.chapter_mission[key], mission[key])) &&
    result?.trace_summary?.chapter_mission_statement === mission.statement);
  const missionCall = authorMission ? derive === null :
    exactSourceTool(derive, "chapter_mission") &&
    sourceNativeReceipt(history.transcript, derive.calls[0], "chapter_mission_validated") &&
    mission?.provider_call_ref === derive.record.provider_call_ref;
  const native = identity && Boolean(missionCall) && exactSourceTool(read, "judgment_decision") &&
    exactSourceTool(prose, "prose_writing") && exactSourceTool(quality, "report_quality_findings") &&
    feedback?.calls.length === 0 && feedback.facts.tools.some(tool => tool.name === "revise_pending_artifact");
  return {
    checks: {
      source_main_agent_owns_all_exchanges: identity,
      source_native_mission_read_prose_quality_order: Boolean(native),
      source_native_mission_is_consumed: Boolean(native && missionUsed),
      source_native_prose_uses_actual_chapter_read: Boolean(native && sourceChapterRead(read, prose, target, run.work_id)),
      source_native_candidate_matches_provider_bytes: Boolean(native && sourceCandidateMatches(prose, result, artifact, persisted)),
      source_native_prose_and_review_are_closed: Boolean(native &&
        sourceNativeReceipt(history.transcript, prose.calls[0], "tentative_artifact_validated") &&
        sourceNativeReceipt(history.transcript, quality.calls[0], "quality_findings_validated")),
      source_main_agent_consumes_real_quality_feedback: Boolean(native && sourceQualityMatches(quality, feedback, result, artifact)),
    },
    measured: { profile_ref: run?.profile_ref ?? null, provider_call_refs: exchanges.map(exchange => exchange.record?.provider_call_ref ?? null),
      calls: exchanges.map(exchange => exchange.calls.map(call => call.name)), target_chapter_ref: target ?? null },
  };
}

// The action's real receipt, not invented user text, grants one exact native revision.
// Source and child share the same main System; only current tool catalog is narrowed.
export function childMainAgentChecks({ history, records, sourceHistory, sourceRecords, receiptId, sourceTurnId, sourceArtifact, sourceFindings, selectedRefs }) {
  const run = history?.transcript?.run;
  const exchanges = sourceExchangeFacts(history, records);
  const sourceExchanges = sourceExchangeFacts(sourceHistory, sourceRecords);
  const actionRef = "author_action:" + receiptId;
  const findings = list(sourceFindings);
  const selected = list(selectedRefs);
  const original = firstItem(sourceArtifact);
  const patchExchanges = exchanges.filter(e => e.calls.some(c => c.name === "revise_pending_artifact"));
  const reviewExchanges = exchanges.filter(e => e.calls.some(c => c.name === "report_quality_findings"));
  const allowed = new Set(["judgment_decision", "ask_author", "report_capability_gap", "revise_pending_artifact"]);
  const grantMatches = e => {
    const scope = e.scope, op = scope?.operation, grant = op?.quality_revision;
    const current = e.facts.scopeMessages?.at(-1);
    const sourceRefs = list(current?.sourceRefs).map(v => v?.ref ?? v);
    const baseRefs = list(current?.baseRefs).map(v => v?.ref ?? v);
    return Boolean(scope?.work_id === run?.work_id && scope?.goal?.version === 1 &&
      scope.goal.source_input_ref === actionRef && scope.goal.provenance === "application" &&
      op?.author_action?.kind === "revise_from_findings" && op.author_action.ref === actionRef &&
      grant?.source?.kind === "author_action" && grant.source.ref === actionRef &&
      grant.target_artifact_ref === sourceArtifact?.artifact_id &&
      grant.target_chapter_ref === sourceArtifact?.target_chapter_ref && grant.source_turn_ref === sourceTurnId &&
      selected.length > 0 && new Set(selected).size === selected.length &&
      findings.length === selected.length && findings.every(f => selected.includes(f.quality_finding_id)) &&
      sameRefSet(list(grant.quality_finding_refs), selected) &&
      list(grant.findings).length === findings.length &&
      findings.every(f => list(grant.findings).some(g => isDeepStrictEqual(g, f))) &&
      nonBlank(original?.body) && grant.base_body === original.body &&
      grant.base_hash === createHash("sha256").update(original.body, "utf8").digest("hex") &&
      grant.modification_scope === "target_segments" &&
      sourceRefs.includes(actionRef) && !baseRefs.includes(actionRef) &&
      [sourceArtifact?.artifact_id, ...selected].every(ref => sourceRefs.includes(ref) && baseRefs.includes(ref)) &&
      e.facts.tools.some(t => t.name === "revise_pending_artifact") &&
      e.facts.tools.every(t => allowed.has(t.name)));
  };
  const lastPatch = patchExchanges.at(-1);
  const used = list(lastPatch?.calls[0]?.response?.arguments?.self_report?.used_context_refs);
  const usedMatches = used.length === selected.length + 1 && new Set(used).size === used.length &&
    [sourceArtifact?.artifact_id, ...selected].every(ref => nonBlank(ref) && used.includes(ref));
  const system = Boolean(run?.profile_ref === SOURCE_PROFILE && run?.goal?.version === 1 &&
    run.goal.source_ref === sourceTurnId && run.parent_turn_ref === sourceTurnId &&
    history.record?.goal_version === 1 && exchanges.length > 0 && sourceExchanges.length > 0 &&
    sourceSystemMatches(exchanges, history.transcript.system) &&
    sourceSystemMatches(sourceExchanges, sourceHistory.transcript.system) &&
    isDeepStrictEqual(exchanges[0].facts.system, sourceExchanges[0].facts.system) &&
    exchanges.every(e => sourceRequestIdentity(e, run)));
  return {
    child_main_agent_owns_all_exchanges: system,
    child_action_has_no_fabricated_user_message: Boolean(run && !list(history.transcript.messages).some(m => m.role === "user")),
    child_native_revision_consumes_exact_grant: Boolean(system && patchExchanges.length >= 2 &&
      patchExchanges.every(grantMatches) && usedMatches),
    child_review_is_read_only_and_terminal: Boolean(system && reviewExchanges.length === 1 &&
      exchanges.at(-1) === reviewExchanges[0] && reviewExchanges[0].facts.tools.length === 1 &&
      reviewExchanges[0].facts.tools[0].name === "report_quality_findings" &&
      exactSourceTool(reviewExchanges[0], "report_quality_findings") &&
      list(reviewExchanges[0].calls[0].response.arguments.findings).length === 0),
  };
}

function sourceRunBound(sourceRecord, sourceRunId, sourceUserTurnId) {
  if (!isObject(sourceRecord)) return false;
  return allTrue(
    sourceRecord.id === sourceRunId,
    sourceRecord.profile_ref === SOURCE_PROFILE,
    sourceRecord.status === "completed",
    sourceRecord.parent_turn_ref === sourceUserTurnId,
  );
}

function childRunBound(childRecord, { childRunId, sourceRunId, sourceTurnId, sourceRecord }) {
  if (!isObject(childRecord)) return false;
  return allTrue(
    nonBlank(childRunId),
    childRunId !== sourceRunId,
    childRecord.id === childRunId,
    childRecord.run_mode === "bounded",
    childRecord.profile_ref === SOURCE_PROFILE,
    childRecord.status === "completed",
    childRecord.parent_turn_ref === sourceTurnId,
    childRecord.workspace_id === get(sourceRecord, "workspace_id"),
    childRecord.work_id === get(sourceRecord, "work_id"),
    childRecord.session_id === get(sourceRecord, "session_id"),
  );
}

function ackBound(ackResponse, { childRunId, sourceTurnId, receiptId }) {
  if (!isObject(ackResponse)) return false;
  return allTrue(
    ackResponse.received === true,
    ackResponse.run_id === childRunId,
    ackResponse.source_turn_ref === sourceTurnId,
    ackResponse.receipt_id === receiptId,
    ackResponse.action_status !== "failed",
    ackResponse.action_status !== "cancelled",
  );
}

function actionResultBound(actionResult, { childRunId, receiptId, sourceTurnId }) {
  if (!isObject(actionResult)) return false;
  return allTrue(
    actionResult.run_id === childRunId,
    actionResult.receipt_id === receiptId,
    actionResult.source_turn_ref === sourceTurnId,
    actionResult.run_mode === "bounded",
    actionResult.profile_ref === SOURCE_PROFILE,
  );
}

function childStateBound(childState, { childRunId, sourceRecord, sourceTurnId, receiptId }) {
  if (!isObject(childState)) return false;
  return allTrue(
    childState.status === "completed",
    childState.run_id === childRunId,
    childState.workspace_id === get(sourceRecord, "workspace_id"),
    childState.work_id === get(sourceRecord, "work_id"),
    childState.session_id === get(sourceRecord, "session_id"),
    childState.parent_turn_ref === sourceTurnId,
    childState.run_mode === "bounded",
    childState.profile_ref === SOURCE_PROFILE,
    getIn(childState, ["trigger", "kind"]) === "author_action",
    getIn(childState, ["trigger", "receipt_id"]) === receiptId,
    getIn(childState, ["trigger", "source_turn_ref"]) === sourceTurnId,
  );
}

// 新批次只接受真实 v2 受理回执：run/receipt 身份必须存在且与 row/source/child 一致。
function receiptBound(receiptRow, { receiptId, childRunId, sourceRecord, sourceTurnId }) {
  if (!isObject(receiptRow)) return false;
  const stored = get(receiptRow, "result");
  const receiptResult = isObject(stored) ? stored : {};
  return allTrue(
    nonBlank(receiptId),
    receiptRow.id === receiptId,
    receiptRow.source_turn_ref === sourceTurnId,
    receiptRow.action_type === "revise_from_findings",
    receiptRow.session_id === get(sourceRecord, "session_id"),
    receiptRow.work_id === get(sourceRecord, "work_id"),
    receiptResult.admission_version === 2,
    receiptResult.run_id === childRunId,
    receiptResult.receipt_id === receiptId,
  );
}

function oneWorkTurn({
  wire,
  childRecord,
  childTurnResultsCount,
  childTurnId,
  sourceTurnId,
  sourceUserTurnId,
  childTurnResult,
  childRunId,
  sourceTurnRef,
}) {
  if (!isObject(childTurnResult) || !isObject(childRecord)) return false;
  const terminal = wireTerminal(wire, { turnId: sourceTurnRef, runId: childRunId, runRow: childRecord,
    topic: "workspace:" + childRecord.workspace_id, workId: childRecord.work_id, sessionId: childRecord.session_id });
  return allTrue(
    terminal?.kind === "completed" && same(terminal.body, childTurnResult),
    childTurnResultsCount === 1,
    nonBlank(childTurnId),
    childTurnId !== sourceTurnId,
    childTurnId !== sourceUserTurnId,
    getIn(childTurnResult, ["agent_run", "run_id"]) === childRunId,
    getIn(childTurnResult, ["agent_run", "parent_turn_ref"]) === sourceTurnRef,
  );
}

function childTraceBound(childInteraction, decisionTrace, childTurnResult, childRunId, childTurnId) {
  if (!isObject(childInteraction) || !isObject(decisionTrace)) return false;
  const traceRef = getIn(childTurnResult, ["trace_summary", "trace_ref"]);
  return allTrue(
    childInteraction.agent_run_id === childRunId,
    getIn(childInteraction, ["turn_result", "turn_id"]) === childTurnId,
    getIn(childInteraction, ["turn_result", "trace_summary", "trace_ref"]) === traceRef,
    decisionTrace.trace_id === traceRef,
    decisionTrace.turn_id === childTurnId,
  );
}

export function revisionRunChecks({
  wire,
  sourceRunId,
  childRunId,
  sourceTurnId,
  childTurnId,
  sourceUserTurnId,
  sourceRecord,
  childRecord,
  childState,
  childTurnResult,
  receiptId,
  receiptRow,
  ackResponse,
  actionResult,
  actionAck,
  childInteraction,
  decisionTrace,
  childTurnResultsCount,
  actionEvents,
}) {
  return {
    source_run_binds_real_generation_ack:
      sourceRunBound(sourceRecord, sourceRunId, sourceUserTurnId),
    child_run_is_new_bounded_revision:
      childRunBound(childRecord, { childRunId, sourceRunId, sourceTurnId, sourceRecord }),
    action_ack_binds_same_join_and_child_run:
      ackBound(ackResponse, { childRunId, sourceTurnId, receiptId }),
    action_result_is_scoped_and_stable:
      actionResultBound(actionResult, { childRunId, receiptId, sourceTurnId }),
    child_state_matches_parent_scope:
      childStateBound(childState, { childRunId, sourceRecord, sourceTurnId, receiptId }),
    receipt_stable_and_persisted:
      receiptBound(receiptRow, { receiptId, childRunId, sourceRecord, sourceTurnId }),
    one_work_turn_per_child_run:
      oneWorkTurn({
        wire,
        childRecord,
        childTurnResultsCount,
        childTurnId,
        sourceTurnId,
        sourceUserTurnId,
        childTurnResult,
        childRunId,
        sourceTurnRef: sourceTurnId,
      }),
    child_result_and_trace_are_committed:
      childTraceBound(childInteraction, decisionTrace, childTurnResult, childRunId, childTurnId),
    no_auto_decision_events: list(actionEvents).length === 0,
    source_and_child_runs_are_distinct: sourceRunId !== childRunId,
    action_ack_is_unique: actionAck?.identity !== undefined,
  };
}

export function replayPathFor({ workId, sessionId, turnId }) {
  return `/api/works/${workId}/sessions/${sessionId}/turns/${encodeURIComponent(turnId)}/replay`;
}

export function revisionWhyChecks({ wire, workId, sessionId, childTurnId, beforeWhy, afterWhy }) {
  const path = replayPathFor({ workId, sessionId, turnId: childTurnId });
  const from = beforeWhy?.at;
  const to = afterWhy?.at;
  const replay = list(wire).some(
    (record) =>
      record?.direction === "http" &&
      record.status === 200 &&
      record.path === path &&
      typeof record.at === "string" &&
      record.at >= from &&
      record.at <= to,
  );
  return { why_uses_scoped_persisted_replay: replay };
}
// One current continuation obligation, not one physical draft. Only real,
// independently evidenced quality descendants can extend its pending lineage.
const continuationHash = value => createHash("sha256").update(value, "utf8").digest("hex");
const continuationBody = artifact => artifactItems(artifact).map(item => item.body).join("\n\n");

function continuationCall(input, call, reason, requireGoal = true) {
  const { history, records } = input, transcript = history.transcript, run = transcript.run;
  if (!call || !sourceNativeReceipt(transcript, call, reason)) return null;
  const receipt = validations(transcript).find(row => row.call_id === call.call_id);
  const receiptMessage = transcript.messages[receipt.messageIndex];
  if (receiptMessage?.provenance !== "tool_result") return null;
  const matched = records.filter(row => row.provider_call_ref === call.pcall && row.provider_run_ref === call.prun);
  if (matched.length !== 1) return null;
  const record = matched[0];
  const request = requestFactsFromRecord(record);
  const scope = scopeForProviderCall(record, { messages: history.sessionMessages ?? transcript.messages });
  const response = providerResponseForCanonicalCall(record, transcript.messages[call.messageIndex], call.blockIndex);
  if (!request.ok || !response || response.toolCallCount !== 1 ||
      record.work_id !== run.work_id || record.session_id !== run.session_id ||
      !providerTurnMatchesParent(record.turn_id, run.parent_turn_ref, run.run_id) ||
      scope?.scopeContent?.work_id !== run.work_id ||
      request.tools.filter(tool => (tool.function?.name ?? tool.name) === call.name).length !== 1) return null;
  if (requireGoal && !continuationGoal(scope, run)) return null;
  return { record, request, scope: scope.scopeContent, response, call, receipt,
    detail: receiptMessage.blocks[receipt.blockIndex].detail };
}

function continuationGoal(scope, run) {
  const goal = scope?.scopeContent?.goal;
  return goal?.provenance === "application" && goal.source_input_ref === run.goal.source_ref &&
    goal.version === run.goal.version && scope.versions?.goal === run.goal.version;
}

function completeContinuationPage(payload, body, workId) {
  const chars = Array.from(new Intl.Segmenter("zh", { granularity: "grapheme" }).segment(body)).length;
  return payload.status === "ok" && payload.next_offset == null &&
    payload.coverage?.work_id === workId && payload.coverage.prose_total_chars === chars &&
    isDeepStrictEqual(payload.coverage.prose_range, { start: 1, end: chars }) &&
    isDeepStrictEqual(payload.coverage.prose_byte_range, { start: 0, end: Buffer.byteLength(body) }) &&
    payload.content?.source_hash === continuationHash(body) && nonBlank(observationRefOf(payload));
}

function continuationRead(input, request, { artifact, sourceTurn, refs } = {}) {
  const { baseline, history } = input, run = history.transcript.run;
  const body = artifact ? continuationBody(artifact) : baseline.prose;
  const matching = observationFacts(request.messageFacts).filter(usableObservationFact).filter(unit => {
    const page = unit.payload;
    if (!completeContinuationPage(page, body, run.work_id)) return false;
    const ref = observationRefOf(page);
    if (refs && !refs.includes(ref)) return false;
    if (artifact) {
      const fact = page.content.facts?.artifact;
      return page.content.tool === "session_adoptions" &&
        page.coverage.session_id === run.session_id && page.coverage.artifact_ref === artifact.artifact_id &&
        list(page.source_refs).includes(artifact.artifact_id) && isDeepStrictEqual(page.versions, {}) &&
        page.content.summary === body && fact?.artifact_ref === artifact.artifact_id &&
        fact.status === "TENTATIVE" && fact.artifact_type === "prose_fragment" &&
        fact.source_turn_ref === sourceTurn && fact.content_source_ref === artifact.source_tool_result_ref &&
        fact.target_chapter_ref === baseline.chapter_ref;
    }
    return page.content.tool === "chapter_read" && page.coverage.chapter_ref === baseline.chapter_ref &&
      list(page.source_refs).includes(baseline.chapter_ref) &&
      isDeepStrictEqual(page.versions, baseline.versions) &&
      isDeepStrictEqual(page.content.draft_version_facts, baseline.draft_version_facts) &&
      proseObservationBodyReason(page, body) === null && page.content.summary.endsWith(body);
  }).map(unit => observationRefOf(unit.payload));
  return [...new Set(matching)];
}

function continuationDelivery(input, bound, previous) {
  const { turns, interactions, pending, events, broadcasts, history, baseline } = input;
  const run = history.transcript.run, call = bound.call, args = bound.response.arguments;
  const deliveries = turns.filter(turn => turn.trace_summary?.writer_provider_call_ref === call.pcall);
  if (deliveries.length !== 1) return null;
  const turn = deliveries[0], artifacts = pendingOf(turn);
  if (artifacts.length !== 1 || !nativeProseDispatchMatches(run, turn) || !noAutoDecision(turn) ||
      !Array.isArray(turn.trace_summary.gate_results) ||
      !turn.trace_summary.gate_results.every(row => ["pass", "pass_with_note"].includes(row.outcome)) ||
      !["authority", "write_boundary"].every(name =>
        turn.trace_summary.gate_results.filter(row => row.gate === name).length === 1)) return null;
  const artifact = artifacts[0], items = artifactItems(artifact), trace = turn.trace_summary;
  const normalize = item => ({ ...item, rationale: item.rationale ?? null });
  const expectedParent = previous?.artifact.artifact_id ?? null;
  if (!nonBlank(artifact.artifact_id) || artifact.artifact_type !== "prose_fragment" ||
      artifact.adoption_status !== "TENTATIVE" || artifact.requires_adoption !== true ||
      artifact.target_chapter_ref !== baseline.chapter_ref || artifact.authoring_intent !== "continuation" ||
      !isDeepStrictEqual(artifact.payload?.adoption_effect, { mode: "append" }) ||
      (artifact.payload?.revision_of ?? null) !== expectedParent ||
      artifact.source_tool_result_ref !== trace.tool_result_id ||
      !artifactItemsMatch(list(args.items).map(normalize), artifact) ||
      !artifactItemsMatch(list(turn.tool_result.output?.items).map(normalize), artifact) ||
      !items.every(item => nonBlank(item.body) && item.provider_call_ref === call.pcall) ||
      bound.detail?.adoption_required !== true || bound.detail.canon_written !== false) return null;

  const stored = pending.filter(entry => entry.artifact_id === artifact.artifact_id);
  const row = interactions.filter(entry => entry.row?.id === turn.interaction_id);
  if (stored.length !== 1 || row.length !== 1 ||
      !originalPreserved(stored[0], artifact) || stored[0].source_turn_ref !== turn.turn_id ||
      !["artifact_type", "adoption_status", "requires_adoption", "authoring_intent", "target_chapter_ref",
        "source_tool_result_ref", "payload"].every(key => isDeepStrictEqual(stored[0][key], artifact[key])) ||
      row[0].row.role !== "assistant" || row[0].row.turn_id !== turn.turn_id ||
      row[0].row.workspace_id !== run.workspace_id || row[0].row.session_id !== run.session_id ||
      row[0].content?.agent_run_id !== run.run_id || !isDeepStrictEqual(row[0].content.turn_result, turn)) return null;
  const created = boundAuthorEvent(events, broadcasts, run, "artifact_created",
    payload => payload?.interaction_id === turn.interaction_id);
  if (!created || (previous && created.sequence <= previous.created.sequence)) return null;
  return { artifact, turn, created, call };
}

function continuationRevision(input, bound, previous, current, calls) {
  const { history } = input, run = history.transcript.run;
  const args = bound.response.arguments, source = previous.artifact, trace = current.turn.trace_summary;
  const feedback = bound.scope.operation?.quality_feedback;
  if (args.pending_artifact_ref !== source.artifact_id || args.modification_scope !== "whole_candidate" ||
      bound.detail.execution_authorized !== false ||
      continuationBody(source) === continuationBody(current.artifact) ||
      feedback?.revision_allowed !== true || feedback.revision_scope !== "whole_candidate" ||
      !isDeepStrictEqual(bound.scope.operation?.pending_prose_revision_targets, [source.artifact_id])) return null;
  const qualityCalls = calls.filter(call => call.name === "report_quality_findings" &&
    call.pcall === previous.turn.trace_summary.evaluator_provider_call_ref);
  if (qualityCalls.length !== 1) return null;
  const quality = continuationCall(input, qualityCalls[0], "quality_findings_validated", false);
  if (!quality || quality.call.messageIndex <= previous.call.messageIndex ||
      quality.receipt.messageIndex >= bound.call.messageIndex ||
      quality.detail?.review_status !== "completed" ||
      quality.detail.finding_count !== list(previous.turn.quality_review?.findings).length ||
      !sourceQualityMatches({ ...quality, calls: [{ response: quality.response }] }, { scope: bound.scope },
        previous.turn, source)) return null;
  const refs = list(trace.execution_source_observation_refs);
  const read = continuationRead(input, bound.request, { artifact: source, sourceTurn: previous.turn.turn_id, refs });
  if (!refs.length || !sameRefSet(read, refs) ||
      !read.every(ref => list(args.self_report?.used_context_refs).includes(ref))) return null;
  return { artifact_ref: current.artifact.artifact_id, revision_of: source.artifact_id,
    provider_call_ref: bound.call.pcall, quality_provider_call_ref: quality.call.pcall,
    observation_refs: read, interaction_id: current.turn.interaction_id, goal_version: run.goal.version };
}

function continuationReply(input) {
  const { history, records, turns } = input, transcript = history.transcript, run = transcript.run;
  const text = turns.at(-1)?.assistant_message?.text;
  if (!nonBlank(text)) return null;
  const matches = records.filter(record => {
    const reply = canonicalReplyForProviderCall(record, transcript);
    return reply && list(reply.blocks).filter(block => block.type === "text").map(block => block.text).join("") === text;
  });
  if (matches.length !== 1) return null;
  const record = matches[0], request = requestFactsFromRecord(record);
  const scope = scopeForProviderCall(record, { messages: history.sessionMessages ?? transcript.messages });
  if (!request.ok || record.work_id !== run.work_id || record.session_id !== run.session_id ||
      !providerTurnMatchesParent(record.turn_id, run.parent_turn_ref, run.run_id) || !continuationGoal(scope, run)) return null;
  const refs = continuationRead(input, request);
  return refs.length ? { observation_refs: refs, provider_call_ref: record.provider_call_ref } : null;
}

export function continuationLineageEvidence(input = {}) {
  const fail = (code, detail = {}) => ({ ok: false, errors: [code], ...detail });
  const { history, baseline, pending, turns, records, interactions, events, broadcasts } = input;
  const run = history?.transcript?.run;
  if (!run || !nonBlank(run.goal?.source_ref) || !Number.isSafeInteger(run.goal?.version) ||
      !nonBlank(baseline?.chapter_ref) || !nonBlank(baseline?.prose) ||
      !isObject(baseline.versions) || !isObject(baseline.draft_version_facts) ||
      !Object.keys(baseline.versions).length ||
      !sameRefSet(Object.keys(baseline.versions), Object.keys(baseline.draft_version_facts)) ||
      !Object.values(baseline.draft_version_facts).every(fact => isObject(fact) &&
        fact.revision_kind === "optimistic_lock_token" && fact.author_version_ordinal === null) ||
      ![pending, turns, records, interactions, events, broadcasts].every(Array.isArray)) return fail("missing_continuation_evidence");
  if (new Set(pending.map(entry => entry.artifact_id)).size !== pending.length ||
      !turns.every(noAutoDecision)) return fail("duplicate_or_auto_adopted_candidate");
  const calls = assistantCalls(history.transcript);
  const receipts = validations(history.transcript);
  const creative = calls.filter(call => ["prose_writing", "revise_pending_artifact"].includes(call.name));
  const accepted = [];
  for (const call of creative) {
    const closure = receipts.filter(row => row.call_id === call.call_id);
    if (closure.length !== 1) return fail("unclosed_creative_call");
    if (closure[0].status === "failed") continue;
    const bound = continuationCall(input, call, "tentative_artifact_validated");
    if (!bound) return fail("unbound_creative_call");
    accepted.push(bound);
  }
  if (accepted.length === 0) {
    const read = continuationReply(input);
    return pending.length === 0 && turns.every(turn => pendingOf(turn).length === 0) && read
      ? { ok: true, errors: [], root: null, revisions: [], read, artifact_ids: [] }
      : fail("unproved_current_version_reply");
  }
  if (accepted[0].call.name !== "prose_writing" ||
      accepted.filter(entry => entry.call.name === "prose_writing").length !== 1 ||
      pending.length !== accepted.length) return fail("continuation_requires_one_root");
  const rootBound = accepted[0], root = continuationDelivery(input, rootBound, null);
  if (!root) return fail("unbound_root_delivery");
  const native = nativeProseExecutionEvidence({ events, broadcasts, history, records, result: root.turn,
    artifact: root.artifact, expectedIntent: "continuation" });
  if (!native) return fail("unproved_native_root_execution");
  const refs = list(root.turn.trace_summary.execution_source_observation_refs);
  const read = continuationRead(input, rootBound.request, { refs });
  if (!refs.length || !sameRefSet(read, refs) ||
      !read.every(ref => list(rootBound.response.arguments.self_report?.used_context_refs).includes(ref)))
    return fail("unproved_current_version_read");

  const revisions = [], seen = new Set([root.artifact.artifact_id]);
  let previous = root;
  for (const bound of accepted.slice(1)) {
    const current = continuationDelivery(input, bound, previous);
    if (!current || seen.has(current.artifact.artifact_id)) return fail("unbound_revision_delivery");
    const revision = continuationRevision(input, bound, previous, current, calls);
    if (!revision) return fail("unproved_quality_revision");
    revisions.push(revision);
    seen.add(current.artifact.artifact_id);
    previous = current;
  }
  if (!sameRefSet([...seen], pending.map(entry => entry.artifact_id)) ||
      turns.filter(turn => pendingOf(turn).length > 0).length !== accepted.length ||
      interactions.length !== accepted.length) return fail("unaccounted_candidate_delivery");
  return { ok: true, errors: [], root: { ...native, interaction_id: root.turn.interaction_id },
    revisions, read: { observation_refs: read, versions: baseline.versions }, artifact_ids: [...seen] };
}
