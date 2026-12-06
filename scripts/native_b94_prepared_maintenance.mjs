// B94 CP2d2: one independent real prepared-request native scenario.
// Prior messages form a synthetic canonical turn with actual product reads, not prior model evidence.
// Reuse the existing Tauri runner, transport observation, database readers and native input owner.
import assert from "node:assert/strict";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createHash } from "node:crypto";
import { NativeScenarioHarness, ensureWorkSelected, isVisibleNode } from "./lib/native_ui/scenario_driver.mjs";
import {
  all, withDb, read, write, seedFields, productionFingerprint,
  assertCommonEvidence, assertProviderAndWire, requestIdentity, requestReplies,
  frameBody, readProviderObservation, writeNativeSummary,
} from "./lib/native_ui/scenario_evidence.mjs";
import { readAutoMaintenanceDbFacts, scanAuthorVisibleFiles } from "./lib/native_ui/authoring_auto_maintenance_evidence.mjs";
import { assertRuntimeFacts, getRuntimeProfile, PREPARED_MAINTENANCE_PROFILE_ID } from "./lib/native_ui/request_cost_runtime_recipe.mjs";
import { wireTerminal } from "./lib/native_ui/live_run_wait.mjs";
import { closedSseData } from "./native_provider_stream_proxy.mjs";

export const SLICE = "b94-prepared-maintenance";
export const INPUT = "先只讨论张小葵下一步行动的取舍，用两句话给出建议，不改任何设定，不写正文。";
const PROFILE = getRuntimeProfile(PREPARED_MAINTENANCE_PROFILE_ID);
const STRIP = "查看已整理的较早创作过程";
const seedCalls = priorRun => Array.from({length: 6}, (_, i) => priorRun + "-call-" + (i + 1));
const PRIOR_AUTHOR = "结合第03章正文，核对张小葵与韩岳勋的现有角色资料，暂不修改设定。";
const PRIOR_REPLY = "已核对第03章正文及张小葵、韩岳勋的角色资料，暂不修改设定。";
const object = v => typeof v === "string" ? JSON.parse(v) : v;
const sha = bytes => createHash("sha256").update(bytes).digest("hex");
const values = node => [node?.title, node?.desc, node?.value].filter(v => typeof v === "string");
const turnText = m => (m.blocks ?? []).map(b => b.text ?? "").join("");
const one = (items, reason) => { assert.equal(items.length, 1, reason); return items[0]; };
const integer = v => Number.isSafeInteger(v) && v >= 0;
const epoch = v => Date.parse(/[zZ]|[+-]\d\d:\d\d$/u.test(v ?? "") ? v : String(v).replace(" ", "T") + "Z");

function config(dir) {
  const ready = read(dir, "native-driver-ready.json"), seed = seedFields(dir);
  const runtime = read(dir, "runtime-facts.json");
  assert.equal(ready.slice_id, SLICE);
  assert.equal(ready.provider, PROFILE.provider);
  assertRuntimeFacts(runtime, PREPARED_MAINTENANCE_PROFILE_ID);
  assert.equal(Number(runtime.pid), ready.backend_owner.backend_pid);
  assert.equal(seed("fixture"), "tianlong-r18-cp1");
  assert.equal(seed("evidence_kind"), "synthetic_canonical_product_reads");
  const workId = seed("work_id"), sessionId = seed("session_id");
  const work = withDb(dir, db => one(all(db, "SELECT id,title FROM works WHERE id=?", [workId]), "seed work missing"));
  assert(workId && sessionId && work.title);
  return {workId, sessionId, title: work.title, priorRun: seed("prior_run_id"), priorTurn: seed("prior_turn_id")};
}

function inputAck(wire, sent, c) {
  const input = frameBody(sent);
  assert.equal(input.text, INPUT);
  assert.equal(input.work_id, c.workId);
  assert.equal(input.session_id, c.sessionId);
  const request = requestIdentity(sent);
  const replies = requestReplies(wire, request, sent.at);
  assert(replies.length <= 1, "input ACK ambiguous");
  if (!replies.length) return null;
  const ack = frameBody(replies[0]);
  assert.equal(ack.status, "ok");
  assert(ack.response?.run_id && input.turn_id);
  assert.equal(ack.response.turn_id, input.turn_id);
  return {topic: request.topic, turnId: input.turn_id, runId: ack.response.run_id,
    workId: c.workId, sessionId: c.sessionId, since: sent.at};
}

const findStrip = nodes => nodes.find(n => n.role === "AXButton" && n.enabled !== false && values(n).includes(STRIP));

async function drive(dir) {
  const h = new NativeScenarioHarness(dir);
  try {
    const c = config(dir);
    write(dir, "production-sources-before.json", productionFingerprint());
    await h.runStep("maintenance", "launch_app", () => h.rawLaunchApp());
    await h.runStep("maintenance", "workbench_ready", () => h.rawWaitWorkbenchSettled(SLICE));
    await ensureWorkSelected(h, c.title, SLICE);
    // Confirm the actual selected session before sending any author input.
    await h.runStep("maintenance", "session_joined", () => h.pollWire(wire => {
      const join = wire.find(e => e.frame?.[3] === "phx_join" &&
        e.frame?.[4]?.work_id === c.workId && e.frame?.[4]?.session_id === c.sessionId);
      return join && requestReplies(wire, requestIdentity(join), join.at)
        .some(reply => frameBody(reply)?.status === "ok");
    }, 30_000, "b94_session_joined"));
    h.capture("01-workbench", {allowFullScreenFallback: false});
    write(dir, "before-db.json", readAutoMaintenanceDbFacts(dir, c));

    await h.runStep("maintenance", "input_ready", () => h.rawWaitInputReady(SLICE));
    const sent = await h.runStep("input", "author_input", () => h.rawTypeAndSend(INPUT, SLICE));
    const identity = await h.runStep("ack", "author_ack", () =>
      h.pollWire(wire => inputAck(wire, sent, c), 60_000, "b94_author_ack"));
    const terminal = await h.runStep("turn", "settled_reply", () => h.pollWire(wire =>
      wireTerminal(wire, {...identity, requireWireTerminal: true, resultPosition: "last"}),
      330_000, "b94_author_terminal"));
    assert.equal(terminal.kind, "completed", "business reply did not complete");

    const found = await h.runStep("maintenance", "maintenance_strip", () =>
      h.pollAx((_text, nodes) => Boolean(findStrip(nodes)), 30_000, "b94_strip"));
    if (!isVisibleNode(findStrip(found.nodes)))
      await h.runStep("input", "strip_scroll", () => h.ensureInput().scrollTo(findStrip(found.nodes).path));
    h.capture("02-maintenance", {allowFullScreenFallback: false});
    await h.runStep("input", "expand_maintenance", () => {
      const strip = findStrip(h.dumpNodes());
      assert(strip && isVisibleNode(strip), "maintenance strip is not visible");
      return h.safeClick(strip, "b94_expand");
    });
    await h.runStep("maintenance", "expanded_record", () => h.pollAx(text =>
      text.includes("已整理的较早记录") && text.includes("原始记录仍然保留") &&
      text.includes("查看完整记录"), 30_000, "b94_expanded"));
    h.capture("03-expanded", {allowFullScreenFallback: false});
    write(dir, "after-db.json", readAutoMaintenanceDbFacts(dir, c));
    h.writeDriverLog("native-b94-prepared.json", {slice_id: SLICE, identity});
    h.writeUiComplete(SLICE);
  } catch (error) {
    await h.fail(error);
    throw error;
  }
}

function completedExchange(observation, registered) {
  const events = observation.events.filter(e => e.request_id === registered.request_id);
  const forwarded = one(events.filter(e => e.event === "upstream_request_forwarded"), "physical forwarding absent or repeated");
  const header = one(events.filter(e => e.event === "response_headers"), "response header absent or repeated");
  const complete = one(events.filter(e => e.event === "transparent_complete"), "response did not complete transparently");
  assert.equal(forwarded.forwarded, true);
  assert(header.response_status >= 200 && header.response_status < 300, "provider response not successful");
  assert(registered.sequence < forwarded.sequence && forwarded.sequence < complete.sequence);
  const request = observation.readBytes(registered.request_id + ".bin");
  const received = observation.readBytes(registered.request_id + ".received.bin");
  const delivered = observation.readBytes(registered.request_id + ".delivered.bin");
  assert.equal(sha(request), registered.request_sha256, "request bytes mismatch");
  assert.equal(sha(received), complete.received_sha256, "response bytes mismatch");
  assert.equal(sha(delivered), complete.delivered_sha256, "delivered bytes mismatch");
  assert.deepEqual(received, delivered, "proxy rewrote response");
  assert.equal(received.length, complete.received_bytes);
  assert.equal(delivered.length, complete.delivered_bytes);
  assert.equal(complete.response_complete, true);
  return {registered, complete, request, response: received};
}

// No cross-turn usage comparison: the persisted receipt must bind both actual
// count-only requests and the one final generation to the same physical route/body.
function verifyPreparedWire(observation, run, checkpointEvent, block, seedCallIds, expectedPrior) {
  const metadata = object(run.metadata), capacity = metadata.request_capacity;
  const receipt = metadata.maintenance_preflight, policy = metadata.context_pressure;
  assert.equal(run.provider_id, PROFILE.provider);
  assert.equal(run.model, PROFILE.model);
  assert.equal(run.status, "completed");
  assert.equal(capacity.quality, "exact");
  assert.equal(capacity.provider, run.provider_id);
  assert.equal(capacity.model, run.model);
  assert.equal(capacity.wire, "chat_completions");
  assert.equal(capacity.context_window, PROFILE.context_window);
  assert.equal(capacity.output_reserve, PROFILE.max_tokens);
  assert.equal(policy.window, PROFILE.maintenance_window);
  assert.equal(policy.maintenance_trigger, 22_400);
  assert.equal(policy.maintenance_target, 19_200);
  assert.equal(policy.hard_status, "within_reported_limit");
  // This fixture has one deterministic eligible-prefix selection per prepared
  // request; a new exploration may change the protection set for the next request.
  assert.equal(receipt.iterations, 1);
  assert(integer(receipt.before_input_tokens) && receipt.before_input_tokens >= policy.maintenance_trigger);
  assert(integer(receipt.after_input_tokens) && receipt.after_input_tokens < receipt.before_input_tokens);
  if (receipt.after_input_tokens <= policy.maintenance_target) {
    assert.equal(receipt.status, "compacted");
  } else {
    assert.equal(receipt.status, "partially_compacted");
    assert.equal(receipt.stop_reason, "no_deterministic_candidate");
  }
  assert.equal(capacity.input_tokens, receipt.after_input_tokens);
  assert.equal(receipt.body_sha256, capacity.body_sha256);
  assert.notEqual(receipt.before_body_sha256, capacity.body_sha256);
  assert.equal(observation.ready.mode, "observe");
  assert.equal(observation.ready.max_upstream_requests, 32);
  assert.equal(capacity.endpoint_sha256, sha(observation.ready.endpoint.replace(/\/$/u, "") + "/chat/completions"));
  const rows = observation.events.filter(e => e.event === "request_registered");
  const generationPath = new URL(observation.ready.endpoint).pathname.replace(/\/$/u, "") + "/chat/completions";
  const countPath = generationPath + "/count_tokens";
  const locate = (p, hash) => one(rows.filter(e => e.method === "POST" && e.path === p &&
    e.request_sha256 === hash), "actual prepared request absent or ambiguous:" + p);
  const before = completedExchange(observation, locate(countPath, receipt.before_body_sha256));
  const after = completedExchange(observation, locate(countPath, capacity.body_sha256));
  const sent = completedExchange(observation, locate(generationPath, capacity.body_sha256));
  assert(before.complete.sequence < after.registered.sequence && after.complete.sequence < sent.registered.sequence,
    "count/recount must complete before generation");
  assert.deepEqual(after.request, sent.request, "measured body differs from actual generation");
  assert.equal(JSON.parse(before.response).input_tokens, receipt.before_input_tokens);
  assert.equal(JSON.parse(after.response).input_tokens, receipt.after_input_tokens);
  const beforeBody = JSON.parse(before.request), finalBody = JSON.parse(sent.request);
  assert.equal(beforeBody.model, PROFILE.model);
  assert.equal(finalBody.model, beforeBody.model);
  assert.equal(finalBody.max_tokens, PROFILE.max_tokens);
  const otherFields = ({messages: _messages, ...rest}) => rest;
  assert.deepEqual(otherFields(finalBody), otherFields(beforeBody), "candidate changed route parameters/tools");
  const oldCalls = body => body.messages.filter(m => m.role === "tool" && seedCallIds.includes(m.tool_call_id)).map(m => m.tool_call_id);
  assert.deepEqual(oldCalls(beforeBody), expectedPrior, "previous committed history was restored or lost");
  const authors = body => body.messages.filter(m => m.role === "user" && [INPUT, PRIOR_AUTHOR].includes(m.content)).map(m => m.content);
  assert.deepEqual(authors(beforeBody), [PRIOR_AUTHOR, INPUT]);
  assert.deepEqual(authors(finalBody), authors(beforeBody));
  const authorIndex = beforeBody.messages.findIndex(m => m.role === "user" && m.content === INPUT);
  const current = beforeBody.messages.slice(authorIndex + 1);
  const currentCalls = current.flatMap(m => m.tool_calls ?? []);
  const currentResults = current.filter(m => m.role === "tool").map(m => m.tool_call_id);
  assert.deepEqual(currentResults, currentCalls.map(c => c.id), "current exchange is not closed");
  assert(currentCalls.every(c => c.function.name === "judgment_decision" &&
    JSON.parse(c.function.arguments).action === "explore"), "discussion performed a non-read operation");

  // Recent items = the synthetic prior reply, recent closed seed exchanges,
  // and newly completed current-turn reads. The current turn is never eligible.
  // Compute the coverage independently from the actual BEFORE request.
  const keep = PROFILE.auto_maintenance.keep_recent_items;
  assert(currentResults.length < keep, "prior discussion is no longer protected; outside deterministic fixture");
  const retained = Math.max(keep - currentResults.length - 1, 0);
  const selected = expectedPrior.slice(0, Math.max(expectedPrior.length - retained, 0));
  assert(selected.length > 0, "no eligible old exchange was available");
  assert.deepEqual(block.covers.call_ids, selected);
  assert.deepEqual(block.covers.message_refs, []);
  const counts = {tool_exchanges: selected.length, scope_updates: 0, discussion_messages: 0};
  assert.deepEqual(receipt.covered_counts, counts);
  assert.deepEqual(object(checkpointEvent.payload).covered_counts, counts);
  const remaining = expectedPrior.slice(selected.length);
  assert.deepEqual(oldCalls(finalBody), remaining);
  assert(remaining.length <= retained, "legal deterministic material remains");

  const priorCalls = beforeBody.messages.flatMap(m => m.tool_calls ?? []).filter(c => seedCallIds.includes(c.id));
  assert.deepEqual(priorCalls.map(c => c.id), expectedPrior);
  assert(priorCalls.every(c => c.function.name === "judgment_decision" &&
    JSON.parse(c.function.arguments).action === "explore"), "non-production tool history");
  const preserved = beforeBody.messages.filter(m =>
    !selected.includes(m.tool_call_id) && !(m.tool_calls ?? []).some(c => selected.includes(c.id)));
  assert.equal(preserved.length, beforeBody.messages.length - selected.length * 2);
  assert.deepEqual(finalBody.messages.slice(0, -1), preserved, "non-covered message changed or disappeared");
  const added = finalBody.messages.at(-1);
  assert.equal(added.role, "user");
  assert(added.content.startsWith("【应用数据 · checkpoint · 非作者原话】"));
  assert(selected.every(id => added.content.includes(id)), "checkpoint not in actual generation request");
  assert(finalBody.messages.some(m => m.role === "assistant" && m.content === PRIOR_REPLY), "recent reply missing");
  assert.equal(sha(sent.request), capacity.body_sha256);
  assert(Number.isFinite(epoch(checkpointEvent.inserted_at)) &&
    epoch(after.complete.at) <= epoch(checkpointEvent.inserted_at) &&
    epoch(checkpointEvent.inserted_at) <= epoch(sent.registered.at), "checkpoint not committed between recount and actual send");
  const data = closedSseData(sent.response);
  assert(data.includes("[DONE]"), "actual generation lacks SSE terminal");
  const chunks = data.filter(x => x !== "[DONE]").map(x => JSON.parse(x));
  const usage = chunks.findLast(x => integer(x.usage?.prompt_tokens))?.usage;
  assert.equal(usage?.prompt_tokens, capacity.input_tokens, "actual usage differs from count");
  return {provider_run_ref: run.id, provider_call_ref: run.provider_call_ref,
    before_input_tokens: receipt.before_input_tokens, after_input_tokens: receipt.after_input_tokens,
    before_request: before.registered.request_id, after_request: after.registered.request_id,
    generation_request: sent.registered.request_id, body_sha256: capacity.body_sha256,
    status: receipt.status, stop_reason: receipt.stop_reason ?? null, covered_calls: selected,
    retained_seed_calls: remaining};
}

// Also consumed by read-only audits of sealed real request evidence. This
// verifies the wire/checkpoint sequence only, never signs a failed UI batch.
export function verifyPreparedSequence(observation, after, c, rootId) {
  const events = after.agent_events.filter(e => e.run_id === rootId && e.event_type === "checkpoint_created")
    .sort((a, b) => a.sequence - b.sequence);
  const checkpoints = after.authoring_session_messages.filter(r => r.run_id === rootId && r.role === "checkpoint")
    .sort((a, b) => a.run_sequence - b.run_sequence);
  const calls = after.provider_runs.filter(r => r.agent_run_id === rootId)
    .sort((a, b) => a.inserted_at.localeCompare(b.inserted_at));
  assert(calls.every(r => object(r.owner_refs)?.operation !== "transcript_compaction"), "unnecessary summary dispatched");
  const measured = calls.filter(r => object(r.metadata)?.maintenance_preflight?.iterations > 0);
  assert(measured.length > 0 && calls[0] === measured[0], "initial prepared maintenance receipt missing");
  assert.equal(events.length, measured.length, "checkpoint events do not match prepared requests");
  assert.equal(checkpoints.length, measured.length, "canonical checkpoints do not match prepared requests");
  const seedIds = seedCalls(c.priorRun);
  let remaining = seedIds;
  const result = [];
  for (const [i, run] of measured.entries()) {
    const event = events[i];
    assert.equal(event.visibility, "author");
    assert.deepEqual(object(event.payload).history_target, {session_id: c.sessionId, turn_id: c.priorTurn});
    const block = one(object(checkpoints[i].message).blocks, "checkpoint block cardinality");
    const evidence = verifyPreparedWire(observation, run, event, block, seedIds, remaining);
    remaining = evidence.retained_seed_calls;
    result.push(evidence);
  }
  return result;
}

function verify(dir) {
  const c = config(dir);
  assertCommonEvidence(dir, {sliceId: SLICE, minScreenshots: 3, minimumWaits: 7});
  const {wire, userMessages} = assertProviderAndWire(dir, {expectProviders: ["splash"]});
  const identity = inputAck(wire, one(userMessages, "exactly one real author input"), c);
  assert(identity);
  assert.equal(wireTerminal(wire, {...identity, requireWireTerminal: true, resultPosition: "last"})?.kind, "completed");
  assert.deepEqual(productionFingerprint(), read(dir, "production-sources-before.json"), "production source changed");
  const before = read(dir, "before-db.json"), after = read(dir, "after-db.json");
  assert.deepEqual(readAutoMaintenanceDbFacts(dir, c), after, "after-state no longer matches database");
  const seedRows = rows => rows.filter(r => r.run_id === c.priorRun).sort((a,b) => a.run_sequence-b.run_sequence);
  assert.equal(seedRows(before.authoring_session_messages).filter(r => r.role === "tool").length, 6);
  assert.deepEqual(seedRows(after.authoring_session_messages), seedRows(before.authoring_session_messages));
  assert.deepEqual(after.mutations, before.mutations, "discussion changed production content");
  assert.equal(after.all_mutation_count, before.all_mutation_count, "discussion changed the global mutation count");
  const root = one(after.agent_runs.filter(r => r.id === identity.runId), "root run missing");
  assert.equal(root.status, "completed");
  assert.equal(root.parent_turn_ref, identity.turnId);
  assert.equal(root.session_id, c.sessionId);
  assert(after.authoring_session_messages.some(r => r.run_id === root.id && r.role === "user" &&
    turnText(object(r.message)) === INPUT), "current original missing");
  const evidence = verifyPreparedSequence(readProviderObservation(dir), after, c, root.id);
  const scan = scanAuthorVisibleFiles(dir);
  assert(scan.ok && scan.files.length > 0, "author-visible scan failed");
  const summary = writeNativeSummary(dir, {sliceId: SLICE, provider: "splash",
    scope: "cp2d2-prepared-deterministic-native",
    checks: {real_native_input_and_ack: true, exact_same_route_count_and_dispatch: true,
      committed_before_dispatch: true, protected_history_and_original_bytes: true,
      author_safe_maintenance_ui: true, no_unnecessary_summary: true},
    measured: evidence,
    boundary: "Real Tauri/AX, live local Splash count and generation; seeded prior model proposals are synthetic, and their observations come from actual product reads; they are not historical model evidence. Does not sign CP3/CP4/CP5 or R19.",
    extra: {not_signed: ["CP3", "CP4", "CP5", "R19"], synthetic_prestate: true}});
  console.log("B94 native prepared maintenance verified:", summary.measured);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [mode, dir] = process.argv.slice(2);
  assert(dir && ["drive","verify"].includes(mode), "usage: native_b94_prepared_maintenance.mjs drive|verify DIR");
  if (mode === "drive") await drive(path.resolve(dir));
  else verify(path.resolve(dir));
}
