// B71：从实际请求与持久 canonical 事实核验计划消费链；本模块无 I/O。
import { createHash } from "node:crypto";
import { writerArtifactMatch } from "./authoring_pending_evidence.mjs";
import { isDeepStrictEqual } from "node:util";
import { canonicalToolResult, requestFactsFromBody, responseRejectionsOf } from "./authoring_request_facts.mjs";
export const COMPLETE_PLAN_MESSAGE = "请按另行起草计划设计一个角色，再设计相关世界设定。";
export const STEER_PLAN_MESSAGE = "请按同批计划设计一个角色，再设计相关世界设定。";
export const OWNER_LOSS_MESSAGE = "请按同批计划设计一个角色，再设计相关世界设定；这是一项可恢复的长任务。";
export const STOP_WORLD_MESSAGE = "取消尚未交付的世界设定，保留已给出的角色候选。只用一句话确认这次调整。";

const CALLS = Object.freeze([
  "agent_plan_draft", "judgment_decision", "agent_plan_revision",
  "character_design", "world_building",
]);
const UPFRONT_CALLS = Object.freeze(CALLS.filter(name => name !== "agent_plan_revision"));
const PAUSED_CALLS = Object.freeze([...CALLS.slice(0, 3), "character_design", ...CALLS.slice(3)]);
const same = (left, right) => JSON.stringify(left) === JSON.stringify(right);
function invalid(path, expected) {
  throw new TypeError(`invalid_planning_evidence: ${path} must be ${expected}`);
}

function requireArray(value, path) {
  if (!Array.isArray(value)) invalid(path, "an array");
  return value;
}

function requireRecord(value, path) {
  if (value === null || typeof value !== "object" || Array.isArray(value)) invalid(path, "an object");
  return value;
}

function requireString(value, path) {
  if (typeof value !== "string") invalid(path, "a string");
  return value;
}

function optionalRecord(value, path) {
  return value == null ? {} : requireRecord(value, path);
}

function parseToolName(value, path) {
  const tool = requireRecord(value, path);
  if (tool.function == null) return requireString(tool.name, `${path}.name`);
  return requireString(requireRecord(tool.function, `${path}.function`).name, `${path}.function.name`);
}

const CONTROL_CHOICES = Object.freeze(["auto", "required", "none"]);

// provider 中立桥把具名 choice 发成裸工具名，OpenAI 形状发成 function 对象；
// 两者在此统一为 named，控制词保持 literal，工具身份仍由阶段检查精确匹配。
function parseChoice(value, path) {
  if (value == null) return { kind: "missing" };
  if (typeof value === "string") {
    return CONTROL_CHOICES.includes(value)
      ? { kind: "literal", value }
      : { kind: "named", value };
  }
  const choice = requireRecord(value, path);
  if (requireString(choice.type, `${path}.type`) !== "function") return { kind: "other" };
  const fn = requireRecord(choice.function, `${path}.function`);
  return { kind: "named", value: requireString(fn.name, `${path}.function.name`) };
}

function parseBody(value, index) {
  const path = `bodies[${index}]`;
  requireRecord(value, path);
  requireArray(value.tools, `${path}.tools`);
  const facts = requestFactsFromBody(value);
  if (!facts.ok) invalid(path, "a readable canonical IR or native wire request");
  if (facts.malformedCalls > 0 || facts.malformedToolMessages > 0) {
    invalid(path, "a complete tool exchange");
  }
  const calls = facts.toolCalls.map((call, ordinal) => ({
    id: requireString(call.callId, `${path}.toolCalls[${ordinal}].id`),
    name: requireString(call.name, `${path}.toolCalls[${ordinal}].name`),
  }));
  const results = facts.toolResults.map((result, ordinal) => {
    const resultPath = `${path}.toolResults[${ordinal}]`;
    const payload = requireRecord(result.payload, `${resultPath}.payload`);
    requireString(payload.type, `${resultPath}.type`);
    requireString(payload.status, `${resultPath}.status`);
    if (payload.call_id !== result.toolCallId) {
      invalid(`${resultPath}.call_id`, "the original tool_call_id");
    }
    return { ...payload, detail: optionalRecord(payload.detail, `${resultPath}.detail`) };
  });
  return {
    messages: facts.messages,
    run: facts.run,
    system: facts.system,
    calls,
    results,
    names: facts.tools.map((tool, ordinal) => parseToolName(tool, `${path}.tools[${ordinal}]`)),
    choice: parseChoice(facts.toolChoice, `${path}.tool_choice`),
  };
}

function parseCanonicalBlock(value, path, role) {
  const block = requireRecord(value, path);
  requireString(block.type, `${path}.type`);
  if (block.type === "tool_call") {
    requireString(block.call_id, `${path}.call_id`);
    requireString(block.name, `${path}.name`);
  }
  if (["validation_result", "observation"].includes(block.type)) {
    if (role === "application_notice" && block.type === "validation_result") return block;
    if (role !== "tool") invalid(path, "a tool result owned by a tool message");
    requireString(block.call_id, `${path}.call_id`);
    requireString(block.status, `${path}.status`);
    return { ...canonicalToolResult(block), detail: optionalRecord(block.detail, `${path}.detail`) };
  }
  return block;
}

function parseCanonicalMessage(value, index) {
  const path = `messages[${index}]`;
  const message = requireRecord(value, path);
  requireString(message.role, `${path}.role`);
  const blocks = requireArray(message.blocks, `${path}.blocks`)
    .map((block, ordinal) => parseCanonicalBlock(block, `${path}.blocks[${ordinal}]`, message.role));
  return { ...message, blocks };
}

// 边界只解析一次；调用判定不再用空数组或备用名称掩盖类型错误。
function parseEvidence(value) {
  const evidence = requireRecord(value, "evidence");
  const messages = requireArray(evidence.messages, "messages").map(parseCanonicalMessage);
  const hasResponseReceipt = messages.some(message =>
    message.role === "application_notice" &&
      message.blocks.some(block => block.type === "validation_result"));
  if (hasResponseReceipt &&
      responseRejectionsOf(messages, optionalRecord(evidence.run, "run")) === null) {
    invalid("messages", "valid response rejection bindings");
  }
  return {
    ...evidence,
    bodies: requireArray(evidence.bodies, "bodies").map(parseBody),
    messages,
  };
}

const toolNames = (body) => body.names;
const canonicalCalls = (messages) => messages.flatMap((message) =>
  message.blocks.filter((block) => block.type === "tool_call")
    .map((block) => ({ id: block.call_id, name: block.name })),
);

const canonicalResults = (messages) => messages.flatMap((message) =>
  message.role === "tool"
    ? message.blocks.filter((block) => ["validation_result", "observation"].includes(block.type))
    : [],
);

function requestPrefixPreserved(bodies, expectedCount) {
  return bodies.length === expectedCount && bodies.slice(1).every((body, index) => {
    const previous = bodies[index].messages;
    return body.messages.length > previous.length &&
      same(body.messages.slice(0, previous.length), previous);
  });
}

function judgmentCatalogMatches(body) {
  return body.names.includes("judgment_decision") && body.names.includes("agent_plan_draft") &&
    new Set(body.names).size === body.names.length &&
    body.choice.kind === "literal" && body.choice.value === "auto";
}

function stageToolsMatch(bodies, expectedCalls) {
  return bodies.length === expectedCalls.length + 1 && judgmentCatalogMatches(bodies[0]) &&
    bodies.every((body, index) => {
      const expected = expectedCalls[index];
      return body.names.includes("judgment_decision") &&
        (!expected || body.names.includes(expected)) &&
        new Set(body.names).size === body.names.length &&
        !body.names.includes("submit_tentative_artifact") &&
        (index === 0 ? !body.names.includes("agent_plan_revision") : !body.names.includes("agent_plan_draft")) &&
        body.choice.kind === "literal" && body.choice.value === "auto";
    });
}

function historyMatchesRequests(bodies, calls, results, expectedCalls) {
  return same(calls.map((call) => call.name), expectedCalls) &&
    bodies.length === expectedCalls.length + 1 && results.length === calls.length && bodies.every((body, index) =>
      same(body.calls, calls.slice(0, index)) && isDeepStrictEqual(body.results, results.slice(0, index)),
    );
}

function acceptCalls(state, blocks) {
  const calls = blocks.filter((block) => block.type === "tool_call");
  return calls.every((call) => {
    if (!call.call_id || state.seen.has(call.call_id)) return false;
    state.seen.add(call.call_id);
    state.pending.add(call.call_id);
    return true;
  });
}

function acceptResults(state, blocks) {
  return blocks.length > 0 && blocks.every((result) => {
    if (!["validation_result", "observation"].includes(result.type)) return false;
    if (!state.pending.has(result.call_id)) return false;
    if (result.call_id === state.interruptedId) {
      if (result.type !== "validation_result" || result.status !== "failed" ||
          result.reason_code !== "creative_result_rejected" || result.retryable !== false ||
          result.detail?.canon_written !== false || !isDeepStrictEqual(result.detail.artifact_refs, [])) return false;
    } else if (!["passed", "ok"].includes(result.status)) return false;
    state.pending.delete(result.call_id);
    return true;
  });
}

function acceptMessage(state, message) {
  const blocks = message.blocks;
  if (message.role === "tool") return acceptResults(state, blocks);
  if (state.pending.size > 0) return false;
  if (message.role === "assistant") return acceptCalls(state, blocks);
  return !blocks.some((block) => block.type === "tool_call");
}

function exchangesClosed(messages, expectedCalls, interruptedId) {
  const state = { seen: new Set(), pending: new Set(), interruptedId };
  return messages.every((message) => acceptMessage(state, message)) &&
    state.seen.size === expectedCalls.length && state.pending.size === 0;
}

function planValidationBoundary(messages, calls, count) {
  const planIds = calls.filter((call) => call.name.startsWith("agent_plan_")).map((call) => call.id);
  const results = messages.flatMap((message) => message.blocks).filter((block) =>
    block.type === "validation_result" && planIds.includes(block.call_id),
  );
  return planIds.length === count && results.length === count && results.every((result) =>
    result.status === "passed" && result.detail.execution_authorized === false &&
    result.detail.canon_written === false,
  );
}

export function planningProtocolEvidence(evidence) {
  const { bodies, messages, run, planVersion, replans, providerCalls, interruptedCall } = parseEvidence(evidence);
  const calls = canonicalCalls(messages);
  const upfront = evidence.planCase === "complete";
  const expected = upfront ? UPFRONT_CALLS : interruptedCall ? PAUSED_CALLS : CALLS;
  const expectedCount = expected.length + 1;
  const heldMessage = interruptedCall && exactlyOne(messages.filter(message => message.role === "assistant" &&
    message.provider_call_ref === interruptedCall.provider_call_ref && message.provider_run_ref === interruptedCall.provider_run_ref));
  const held = heldMessage && exactlyOne(heldMessage.blocks.filter(block => block.type === "tool_call" &&
    block.name === "character_design" && (block.provider_call_id ?? block.call_id) === interruptedCall.tool_call_id));
  return {
    checks: {
      planning_stage_order: same(calls.map(call => call.name), expected) &&
        bodies.length === expectedCount &&
        bodies.every((body, index) => same(body.calls, calls.slice(0, index))),
      planning_request_prefix: requestPrefixPreserved(bodies, expectedCount),
      planning_stage_tools: stageToolsMatch(bodies, expected),
      canonical_history_matches_requests: historyMatchesRequests(bodies, calls, canonicalResults(messages), expected),
      canonical_exchanges_closed: (!interruptedCall || held?.call_id === calls[3]?.id) &&
        exchangesClosed(messages, expected, held?.call_id),
      plan_validation_does_not_authorize_execution: planValidationBoundary(messages, calls, upfront ? 1 : 2),
      ...(upfront ? {complete_plan_needs_no_revision: planVersion === 1 && replans === 0} :
        {plan_revision_committed_once: planVersion === 2 && replans === 1}),
      provider_budget_matches_requests: bodies.length === expectedCount && providerCalls === bodies.length,
    },
    measured: {
      request_count: bodies.length,
      stage_tools: bodies.map(toolNames),
      canonical_calls: calls,
      plan_version: planVersion,
      replans,
      provider_calls: providerCalls,
    },
  };
}

// 以事件发生时间核对，避免异步日志晚落盘被误认为 Why 触发了新调用。
export function providerFreeInterval({ appRecords, llmRecords, start, end }) {
  const from = Date.parse(start);
  const until = Date.parse(end);
  if (!Number.isFinite(from) || !Number.isFinite(until) || until < from) return false;
  const starts = appRecords.filter((record) => record.event === "provider_gateway.complete.start");
  if (starts.length === 0 || llmRecords.length === 0) return false;
  const timestamps = [...starts.map((record) => record.timestamp), ...llmRecords.map((record) => record.ts)];
  return timestamps.every((value) => {
    const time = Date.parse(value);
    return Number.isFinite(time) && (time < from || time > until);
  });
}

function exactlyOne(rows) {
  return rows.length === 1 ? rows[0] : null;
}

function inOrder(values) {
  return values.every((v, i) => Number.isFinite(v) && (i === 0 || values[i - 1] < v));
}

function pausedCommandMatches(command, name, runId) {
  if (!command) return false;
  const {sent, ack, sentAt, ackAt} = command;
  return Date.parse(sentAt) <= Date.parse(ackAt) && sent.command === name && sent.run_id === runId &&
    ack.received === true && ack.command === name && ack.run_id === runId &&
    ack.resolved_run_id === runId && ack.binding_source === "active_run";
}

function heldProviderReply(marker, release, records, run, tool = "character_design") {
  if (marker.schema !== "b71-planning-control/v1" || marker.run_id !== run.id ||
      marker.work_id !== run.work_id || marker.session_id !== run.session_id || marker.goal_version !== 1) return null;
  const refs = ["run_id", "provider_call_ref", "provider_run_ref", "tool_call_id"];
  if (!refs.every(key => typeof marker[key] === "string" && marker[key].length > 0 && release[key] === marker[key])) return null;
  const record = exactlyOne(records.filter(r =>
    r.provider_call_ref === marker.provider_call_ref && r.provider_run_ref === marker.provider_run_ref));
  const call = exactlyOne(record?.response?.body?.tool_calls ?? []);
  if (marker.tool_name !== tool || record?.response.status !== "ok" ||
      call?.name !== marker.tool_name || call.id !== marker.tool_call_id) return null;
  return record;
}

function planPrefixPreserved(events, run) {
  const draft = exactlyOne(events.filter(e => e.event_type === "plan_drafted"))?.data;
  const revision = exactlyOne(events.filter(e => e.event_type === "plan_revised"))?.data;
  if (draft?.plan_version !== 1 || revision?.plan_version !== 2 || draft.plan_ref !== revision.plan_ref ||
      run.plan_version !== 2 || draft.plan_steps?.length !== 1 || revision.plan_steps?.length !== 3) return false;
  const [{status: initial, ...definition}] = draft.plan_steps;
  const [{status: revised, ...prefix}, ...tail] = revision.plan_steps;
  return initial === "pending" && revised === "done" && isDeepStrictEqual(definition, prefix) &&
    isDeepStrictEqual(tail.map(step => [step.kind,step.target_tool_ref]), [["act","character_design"],["act","world_building"]]);
}

const CREATIVE_TOOLS = ["character_design", "world_building"];

function gateForAction(events, admission, action) {
  if (!action.ref || !action.decision_ref || !admission.refs.includes(action.ref)) return null;
  const gate = exactlyOne(events.filter(event => event.event_type === "gate_decided" &&
    event.step_id === admission.step_id && event.data.decision_ref === action.decision_ref));
  if (!gate || gate.sequence >= admission.sequence) return null;
  return gate.data.decision_type === "allow_tool" && gate.data.first_blocking_gate === null ? gate : null;
}

function creativeAdmissions(events) {
  const admissions = [];
  for (const event of events.filter(e => e.event_type === "tool_admitted")) {
    for (const action of event.data.actions) {
      if (CREATIVE_TOOLS.includes(action.tool_name)) {
        admissions.push({event, action, gate:gateForAction(events, event, action)});
      }
    }
  }
  return admissions;
}

function creativeToolsAdmittedOnce(events, resumedAt) {
  const admissions = creativeAdmissions(events);
  return isDeepStrictEqual(admissions.map(a => a.action.tool_name), CREATIVE_TOOLS) &&
    admissions.every(a => a.gate && a.event.sequence > resumedAt);
}

export function planningPauseEvidence({run, marker, release, commands, events, records, appRecords,
  paused, beforeResume, visible}) {
  const byType = type => exactlyOne(events.filter(event => event.event_type === type));
  const interrupt = exactlyOne(events.filter(event => event.event_type === "interrupt_requested" && event.reasons.includes("pause_requested")));
  const stopped = byType("run_paused"), resumed = byType("run_resumed"), terminal = byType("run_completed");
  const held = heldProviderReply(marker, release, records, run);
  const pause = commands.pause, resume = commands.resume;
  const captures = [paused, beforeResume];
  const checks = {
    planning_native_pause_resume_ack: pausedCommandMatches(pause, "pause", run.id) && pausedCommandMatches(resume, "resume", run.id),
    held_character_call_released_after_pause: Boolean(held && pause && resume &&
      inOrder([Date.parse(pause.sentAt), Date.parse(release.released_at), Date.parse(resume.sentAt)]) &&
      Date.parse(pause.ackAt) <= Date.parse(release.released_at) && Date.parse(release.released_at) <= Date.parse(held.ts)),
    cooperative_pause_resumes_without_false_terminal: inOrder([interrupt?.sequence, stopped?.sequence, resumed?.sequence, terminal?.sequence]) &&
      !events.some(event => ["run_failed", "run_cancelled"].includes(event.event_type)),
    paused_plan_checkpoint_preserved: captures.every(checkpoint => checkpoint?.run?.id === run.id &&
      checkpoint.run.work_id === run.work_id && checkpoint.run.session_id === run.session_id &&
      checkpoint.run.status === "paused" && checkpoint.run.goal_version === 1 && checkpoint.run.plan_version === 2 &&
      isDeepStrictEqual(checkpoint.run.pending_artifact_refs, [])) &&
      visible.split("\n").some(line => line.trim() === "继续"),
    paused_interval_has_no_provider_activity: Boolean(resume && Date.parse(beforeResume.at) <= Date.parse(resume.sentAt) &&
      isDeepStrictEqual(paused.provider_facts, beforeResume.provider_facts) &&
      providerFreeInterval({appRecords, llmRecords: records, start:paused.at, end:beforeResume.at})),
    completed_read_prefix_survives_plan_revision: planPrefixPreserved(events, run),
    resumed_creative_tools_pass_their_own_gates: Boolean(resumed && creativeToolsAdmittedOnce(events, resumed.sequence)),
  };
  return {checks, measured:{run_id:run.id, held_provider_call_ref:marker.provider_call_ref,
    held_provider_run_ref:marker.provider_run_ref, held_tool_call_id:marker.tool_call_id,
    interrupt_sequence:interrupt?.sequence, paused_sequence:stopped?.sequence, resumed_sequence:resumed?.sequence}};
}

function planSourceBound(event, toolName, records) {
  const data = event.data;
  const source = data.author_narrative_source;
  if (!source || source.provider_output_ref !== source.provider_run_ref) return false;
  const record = exactlyOne(records.filter(r => r.provider_call_ref === source.provider_call_ref &&
    r.provider_run_ref === source.provider_run_ref));
  const call = exactlyOne(record?.response?.body?.tool_calls ?? []);
  if (call?.name !== toolName || record.response.status !== "ok" || source.tool_call_name !== toolName) return false;
  const proposed = call.arguments.plan?.steps;
  if (!Array.isArray(proposed) || !Array.isArray(data.plan_steps) || proposed.length !== data.plan_steps.length) return false;
  const faithful = proposed.every((step, index) => {
    const {status,step_ref,...definition} = data.plan_steps[index];
    return isDeepStrictEqual({step_id:step_ref,...definition},step);
  });
  if (!faithful) return false;
  const narrative = call.arguments.author_reasoning;
  if (typeof narrative !== "string" || !narrative.trim() || narrative !== data.author_narrative) return false;
  return source.narrative_hash === createHash("sha256").update(narrative).digest("hex") &&
    isDeepStrictEqual(source.source_byte_range, {start:0,length:Buffer.byteLength(narrative)});
}

function hasDeliveryReceipts(events, admission, artifact) {
  if (!admission?.gate || !admission.event.step_id) return false;
  const completed = exactlyOne(events.filter(e => e.event_type === "tool_completed" &&
    e.step_id === admission.event.step_id && e.data.tool_name === admission.action.tool_name &&
    e.data.tool_result_ref === artifact.source_tool_result_ref));
  const created = exactlyOne(events.filter(e => e.event_type === "artifact_created" && e.refs.includes(artifact.artifact_id)));
  return inOrder([admission.gate.sequence, admission.event.sequence, completed?.sequence, created?.sequence]);
}

function deliveredByTool({result, artifact}, admissions, records, events) {
  const decision = result.trace_summary?.decision_ref;
  const tool = result.tool_result;
  if (!decision || !tool || !artifact.source_tool_result_ref || !artifact.artifact_id) return false;
  const admission = exactlyOne(admissions.filter(a => a.action.tool_name === tool.tool_name && a.action.decision_ref === decision));
  if (!hasDeliveryReceipts(events, admission, artifact)) return false;

  const match = writerArtifactMatch({artifact, records});
  if (!match.ok) return false;
  const record = exactlyOne(records.filter(r => r.provider_call_ref === match.provider_call_ref));
  const original = exactlyOne(record.response.body.tool_calls);
  const truth = result.truthfulness ?? {};
  return isDeepStrictEqual(
    [original?.name, tool.tool_result_id, tool.status, artifact.adoption_status, truth.production_write_performed, truth.artifact_adopted],
    [tool.tool_name, artifact.source_tool_result_ref, "succeeded", "TENTATIVE", false, false]);
}

// 广播结果与持久 Interaction 使用同一候选结构，保留所属 turn 以便核对来源。
function candidateDeliveries(results) {
  return results.flatMap(result => (result?.adoption_state?.pending ?? []).map(artifact => ({result, artifact})));
}

export function planningCreativeDeliveryChecks({events, records, results, expectedTools}) {
  const plans = events.filter(e => ["plan_drafted","plan_revised"].includes(e.event_type));
  const delivered = candidateDeliveries(results);
  const admissions = creativeAdmissions(events);
  return {
    all_plan_narratives_are_actual_native_responses: plans.some(e => e.event_type === "plan_drafted") &&
      plans.every(e => planSourceBound(e, e.event_type === "plan_drafted" ? "agent_plan_draft" : "agent_plan_revision", records)),
    each_plan_delivery_has_gate_tool_result_and_exact_native_bytes:
      isDeepStrictEqual(delivered.map(({result}) => result.tool_result?.tool_name), expectedTools) &&
      delivered.every(entry => deliveredByTool(entry, admissions, records, events)),
  };
}

function checkpointRetains(snapshot, run, status, version, ids) {
  const actual = snapshot?.run ?? {};
  return isDeepStrictEqual([actual.id, actual.work_id, actual.session_id, actual.status, actual.goal_version, actual.pending_artifact_refs],
    [run.id, run.work_id, run.session_id, status, version, ids]);
}

function protectedCandidate(before, after, run, delivery, stored, ids) {
  const saved = exactlyOne(candidateDeliveries([stored?.turn_result]));
  if (!delivery || !saved) return false;
  const original = delivery.artifact;
  const id = original.artifact_id;
  if (!id || !isDeepStrictEqual(ids, [id])) return false;

  const fields = ["artifact_id","artifact_type","adoption_status","source_tool_result_ref","payload"];
  const expected = [id,"character_seed","TENTATIVE",original.source_tool_result_ref,original.payload];
  const intact = [original, saved.artifact].every(value => isDeepStrictEqual(fields.map(key => value[key]), expected));
  return intact && checkpointRetains(before, run, "running", 1, ids) && checkpointRetains(after, run, "completed", 2, ids);
}

function authorSteerBound(command, run, marker, release) {
  if (!command || command.ack.binding_source !== "explicit_steer" || command.ack.received !== true) return false;
  const {sent, ack} = command;
  return sent.command === "steer" && ack.command === "steer" && sent.run_id === run.id &&
    sent.work_id === run.work_id && sent.session_id === run.session_id &&
    sent.text === STOP_WORLD_MESSAGE && sent.expected_goal_version === marker.goal_version &&
    typeof sent.turn_id === "string" && sent.turn_id.length > 0 && ack.turn_id === sent.turn_id &&
    ack.run_id === run.id && ack.resolved_run_id === run.id && ack.goal_version === 2 &&
    typeof ack.source_turn_ref === "string" && ack.source_turn_ref.length > 0 &&
    Date.parse(command.sentAt) <= Date.parse(command.ackAt) && Date.parse(command.ackAt) <= Date.parse(release.released_at);
}

function staleReceiptBound(held, request, marker) {
  if (!held || !request || request.response.status !== "ok") return false;
  const messages = request.request_body.messages;
  const responseIndex = messages.findIndex(message => message.role === "assistant" &&
    message.provider_call_ref === marker.provider_call_ref && message.provider_run_ref === marker.provider_run_ref);
  if (responseIndex < 0) return false;
  const block = exactlyOne(messages[responseIndex].blocks.filter(b => b.type === "tool_call" && b.name === "world_building" &&
    (b.provider_call_id ?? b.call_id) === marker.tool_call_id));
  if (!block) return false;
  const closure = exactlyOne(messages[responseIndex+1]?.blocks ?? []);
  return closure?.call_id === block.call_id && closure.type === "validation_result" && closure.status === "failed" &&
    closure.reason_code === "creative_result_rejected" && closure.retryable === false &&
    closure.detail?.canon_written === false && isDeepStrictEqual(closure.detail.artifact_refs, []);
}

function adjustedAuthorGoalMatches(record, ack, completed, visible) {
  if (!record || !ack || !visible.includes(STOP_WORLD_MESSAGE)) return false;
  const ir = record.request_body;
  const goal = ir.run.goal;
  const matches = ir.messages.filter(m => m.role === "user" && m.provenance === "author" &&
    m.source_refs.some(ref => ref.ref === ack.source_turn_ref));
  const scope = ir.messages.findLast(m => m.role === "scope_update")?.blocks?.[0]?.content;
  const reply = record.response.body;
  return goal.version === 2 && goal.source_ref === ack.source_turn_ref && goal.text === STOP_WORLD_MESSAGE &&
    matches.length === 1 && matches[0].blocks.map(b => b.text).join("") === STOP_WORLD_MESSAGE &&
    scope?.goal?.source_input_ref === ack.source_turn_ref && scope.goal.version === 2 &&
    scope.operation.current_plan == null && scope.operation.delivered_candidates == null &&
    Array.isArray(reply.tool_calls) && reply.tool_calls.length === 0 &&
    typeof reply.content === "string" && reply.content.trim() !== "" && reply.content === completed.assistant_message?.text &&
    completed.turn_id === ack.source_turn_ref && visible.includes(reply.content.trim());
}

function supersededWorldBoundary(events) {
  const one = (type, reason) => exactlyOne(events.filter(event =>
    event.event_type === type && (!reason || event.reasons.includes(reason))));
  const created = one("artifact_created");
  const adjusted = one("plan_adjusted", "steer_requested");
  const discarded = one("evaluation_made", "goal_version_superseded");
  const completed = one("run_completed");
  return {created, adjusted, discarded, completed};
}

function supersededWorldHasNoEffect(boundary, events) {
  const {created, adjusted, discarded, completed} = boundary;
  if (!inOrder([created?.sequence, adjusted?.sequence, discarded?.sequence, completed?.sequence])) return false;
  const versions = [discarded.data.goal_version, discarded.data.current_goal_version, completed.data.goal_version];
  const outcomes = events.map(event => event.event_type);
  return isDeepStrictEqual(versions, [1,2,2]) &&
    !["run_failed","run_cancelled"].some(type => outcomes.includes(type)) &&
    !creativeAdmissions(events).some(admission => admission.action.tool_name === "world_building");
}

function adjustedPlanCallsMatch(run, records) {
  const names = records.flatMap(record => record.response?.body?.tool_calls?.map(call => call.name) ?? []);
  const requests = records.map(record => record.request_body.run);
  const owner = [run.id,"judgment_loop_v1"];
  return isDeepStrictEqual([run.status,run.goal_version], ["completed",2]) &&
    isDeepStrictEqual(names, ["agent_plan_draft","judgment_decision","character_design","world_building"]) &&
    isDeepStrictEqual(requests.map(request => request.goal.version), [1,1,1,1,2]) &&
    requests.every(request => isDeepStrictEqual([request.run_id,request.profile_ref],owner)) &&
    JSON.parse(run.consumed_budget).provider_calls === records.length;
}

function steerDuringHeldCall(command, run, marker, release, held, before) {
  if (!held || !authorSteerBound(command,run,marker,release)) return false;
  return Date.parse(before.at) <= Date.parse(command.sentAt) && Date.parse(held.ts) >= Date.parse(release.released_at);
}

export function planningSteerEvidence({run, pendingIds, records, events, results, completed, marker, release,
  command, before, after, storedCandidate, visible}) {
  const held = heldProviderReply(marker, release, records, run, "world_building");
  const current = exactlyOne(records.filter(record => record.request_body?.run?.goal?.version === 2));
  const delivered = exactlyOne(candidateDeliveries(results));
  const checks = {
    explicit_steer_reaches_held_world_call: steerDuringHeldCall(command,run,marker,release,held,before),
    source_character_survives_goal_change: protectedCandidate(before,after,run,delivered,storedCandidate,pendingIds),
    superseded_world_has_no_business_effect: supersededWorldHasNoEffect(supersededWorldBoundary(events), events),
    late_native_world_preserved_as_rejected_in_next_request: staleReceiptBound(held,current,marker),
    current_goal_replies_to_exact_author_text: adjustedAuthorGoalMatches(current,command?.ack,completed,visible),
    all_observed_calls_match_goal_versions_and_budget: adjustedPlanCallsMatch(run,records),
  };
  return {checks,measured:{run_id:run.id,source_turn:delivered?.result.turn_id,retained_artifact:pendingIds[0],goal_version:run.goal_version,
    superseded_call_ref:held?.provider_call_ref,final_provider_call_ref:current?.provider_call_ref}};
}

// 失活可更新状态、恢复说明及已发出的物理调用用量。其余持久身份、字节和货架内容均保留。
function committedWork(snapshot) {
  const {status,phase,failure_ref,updated_at,consumed_budget,...run} = snapshot.run;
  const {status:taskStatus,phase:taskPhase,consumed_budget:usage,updated_at:time,checkpoint_data,...task} = snapshot.task;
  const {status:checkpointStatus,phase:checkpointPhase,consumed_budget:checkpointUsage,stale_reason,stale_resume,...checkpoint} =
    JSON.parse(checkpoint_data).agent_run;
  const {steps,canonical,deliveries,provider_runs,provider_outputs,dispatches,provider_facts} = snapshot;
  return {run,task,checkpoint,steps,canonical,deliveries,provider_runs,provider_outputs,dispatches,provider_facts};
}

export function planningOwnerLossStability(before, recovered, after) {
  const initial = committedWork(before);
  const {at,checkpoint,...recoveryRows} = recovered;
  const {at:lastAt,checkpoint:lastCheckpoint,...lastRows} = after;
  return !Object.hasOwn(initial.checkpoint,"agent_plan_cursor") &&
    isDeepStrictEqual(initial,committedWork(recovered)) && isDeepStrictEqual(recoveryRows,lastRows);
}

function dispatchedWorld(snapshot, marker, records) {
  const {provider_runs:runs,dispatches,provider_outputs:outputs} = snapshot;
  const pairs = runs.map(row => ({provider_run_id:row.id,provider_call_ref:row.provider_call_ref}));
  const held = exactlyOne(runs.filter(row => row.status === "running"));
  const completed = runs.filter(row => row.status === "completed");
  const completedPairs = completed.map(row => [row.id,row.provider_call_ref]);
  return isDeepStrictEqual(pairs,dispatches) && runs.length === 4 && completed.length === 3 &&
    isDeepStrictEqual([held?.id,held?.provider_call_ref,held?.step_id,marker.tool_name],
      [marker.provider_run_ref,marker.provider_call_ref,snapshot.run.current_step_ref,"world_building"]) &&
    typeof marker.tool_call_id === "string" && marker.tool_call_id.length > 0 &&
    isDeepStrictEqual(outputs,completedPairs.map(([provider_run_id,provider_call_ref])=>({provider_run_id,provider_call_ref,status:"ok"}))) &&
    isDeepStrictEqual(records.map(r=>[r.provider_run_ref,r.provider_call_ref]),completedPairs);
}

function durableStateMatches(snapshot, state, source) {
  const {run,task} = snapshot;
  const checkpoint = JSON.parse(task.checkpoint_data);
  const saved = checkpoint.agent_run;
  const pending = JSON.parse(run.pending_artifact_refs), completed = snapshot.steps.map(step=>step.id);
  const identity = [source.run_id,source.work_id,source.session_id,source.parent_turn_ref];
  const expected = [task.id,"PAUSED","CHECKPOINT",run.current_step_ref,completed,pending];
  const units = state.long_run_task ?? {};
  return isDeepStrictEqual([run.id,run.work_id,run.session_id,run.parent_turn_ref],identity) &&
    isDeepStrictEqual([state.run_id,state.work_id,state.session_id,state.parent_turn_ref],identity) &&
    isDeepStrictEqual([state.recovered,state.runtime_live,state.current_task,state.remaining_steps],[true,false,false,0]) &&
    isDeepStrictEqual([state.status,state.phase,state.run_mode,state.goal,state.plan_ref,state.plan_version],
      ["awaiting_author","stopped","durable",JSON.parse(run.goal),run.plan_ref,run.plan_version]) &&
    isDeepStrictEqual([run.status,run.phase,run.failure_ref,checkpoint.stale_reason,checkpoint.stale_resume],
      ["awaiting_author","stopped","durable_runtime_not_live","durable_runtime_not_live",true]) &&
    run.long_run_task_ref === task.id && state.long_run_task_ref === task.id &&
    isDeepStrictEqual([task.id,task.status,task.phase,task.current_unit_ref,JSON.parse(task.completed_unit_refs),JSON.parse(task.pending_artifact_refs)],expected) &&
    isDeepStrictEqual([units.task_id,units.status,units.phase,units.current_unit_ref,units.completed_unit_refs,units.pending_artifact_refs],expected) &&
    isDeepStrictEqual([saved.run_id,saved.current_step_ref,saved.completed_step_refs,saved.pending_artifact_refs,saved.status,saved.stale_reason,saved.stale_resume],
      [run.id,run.current_step_ref,completed,pending,run.status,run.failure_ref,true]) &&
    isDeepStrictEqual([state.current_step_ref,state.completed_step_refs,state.pending_artifact_refs],[run.current_step_ref,completed,pending]);
}

function durableUsageMatches(before, recovered, state) {
  const prior = JSON.parse(before.run.consumed_budget);
  const expected = {...prior,provider_calls:before.dispatches.length};
  const charged = [JSON.parse(recovered.run.consumed_budget),JSON.parse(recovered.task.consumed_budget),
    JSON.parse(recovered.task.checkpoint_data).agent_run.consumed_budget,state.consumed_budget];
  const limit = JSON.parse(before.run.budget).max_provider_calls;
  return prior.provider_calls === before.provider_outputs.length && charged.every(usage=>isDeepStrictEqual(usage,expected)) &&
    isDeepStrictEqual(state.provider_usage,{consumed:expected.provider_calls,available:limit-expected.provider_calls,reserved:0});
}

export function planningOwnerLossState({before,recovered,after,marker,source,state,records}) {
  const {run,task} = before;
  const plan = JSON.parse(run.plan);
  const added = recovered.events.slice(before.events.length);
  const turn = exactlyOne(before.deliveries.map(row=>JSON.parse(row.content).turn_result));
  const messages = before.canonical.map(row=>JSON.parse(row.message));
  const calls = canonicalCalls(messages), observation = exactlyOne(canonicalResults(messages).filter(b=>b.type==="observation"));
  const completedTools = ["agent_plan_draft","judgment_decision","character_design"];
  return {
    existing_durable_work_owned_by_author: isDeepStrictEqual([marker.run_id,marker.work_id,marker.session_id,marker.goal_version],
      [source.run_id,source.work_id,source.session_id,1]) &&
      isDeepStrictEqual([run.status,run.phase,run.run_mode,run.profile_ref,task.id,task.status,JSON.parse(run.goal)],
        ["running","executing","durable","judgment_loop_v1",run.long_run_task_ref,"RUNNING",{source_ref:source.parent_turn_ref,text:OWNER_LOSS_MESSAGE,version:1}]) &&
      isDeepStrictEqual([plan.run_ref,plan.plan_id,plan.version,plan.goal_version],[run.id,run.plan_ref,1,1]) &&
      isDeepStrictEqual(plan.steps.map(s=>[s.target_tool_ref,s.status]),[["archive_read","done"],["character_design","done"],["world_building","pending"]]) &&
      isDeepStrictEqual(JSON.parse(run.completed_step_refs),before.steps.map(s=>s.id)) && before.steps.every(s=>s.status==="completed") &&
      isDeepStrictEqual(JSON.parse(run.pending_artifact_refs),[exactlyOne(turn?.adoption_state.pending ?? [])?.artifact_id]),
    submitted_archive_read_and_character_have_closed_native_receipts: exchangesClosed(messages,completedTools,null) &&
      isDeepStrictEqual(calls.map(call=>call.name),completedTools) && calls.every(call=>call.id!==marker.tool_call_id) &&
      isDeepStrictEqual([observation?.call_id,observation?.content?.tool,observation?.content?.query,observation?.coverage?.work_id],
        [calls[1]?.id,"archive_read","characters",source.work_id]),
    loss_during_dispatched_world_without_an_output: dispatchedWorld(before,marker,records),
    recovered_same_task_waits_for_author: durableStateMatches(recovered,state,source),
    reconciled_only_the_inflight_physical_call: durableUsageMatches(before,recovered,state),
    preserved_committed_rows_and_no_replay: planningOwnerLossStability(before,recovered,after),
    only_stale_recovery_recorded: isDeepStrictEqual(recovered.events.slice(0,before.events.length),before.events) &&
      isDeepStrictEqual(added.map(e=>e.event_type),["awaiting_author","run_resumed"]) &&
      added.every(e=>JSON.parse(e.refs).includes(task.id) && JSON.parse(e.reason_codes).includes("durable_runtime_not_live")),
  };
}
