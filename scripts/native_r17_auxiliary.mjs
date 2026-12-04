// R17 CP2 scoped mechanism acceptance. Two independent single-work journeys;
// Use existing AX/CGEvent, author-action and maintenance evidence owners.
import assert from "node:assert/strict";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { NativeScenarioHarness } from "./lib/native_ui/scenario_driver.mjs";
import { textOf } from "./lib/native_ui/driver.mjs";
import { all, withDb, read, write, seedFields, productionFingerprint,
  checkProductionFingerprint, assertCommonEvidence, assertProviderAndWire,
  requestIdentity, requestReplies, frameBody, frameOf, logs, sentUserMessages, writeNativeSummary, evidenceBoundary,
  checkedScenarioPreregistration, readProviderObservation
} from "./lib/native_ui/scenario_evidence.mjs";
import { scopeRowValues, chapterSummaryMaterial, observedProviderResponses } from "./lib/native_ui/chapter_summary_maintenance_evidence.mjs";
import { assertRuntimeFacts, RUNTIME_PROFILE_ID } from "./lib/native_ui/request_cost_runtime_recipe.mjs";
import { authoringScope, readBatchAuthoringHistory } from "./lib/native_ui/authoring_history_evidence.mjs";
import { wireTerminal } from "./lib/native_ui/live_run_wait.mjs";
import { authorBoundary, countAxAuthorMessages } from "./lib/native_ui/authoring_g2_evidence.mjs";
import { capturePendingItemViews, waitAdoptionMaintenance } from "./lib/native_ui/authoring_pending_driver.mjs";
import { actionLabelsFor, adoptionOpeningWire, adoptionDecisionWire, adoptionMaintenanceOutcome,
  canonTableSignature, isPendingWaitMiss, locateScopedButton, locateAdoptionConfirmationButton
} from "./lib/native_ui/authoring_pending_evidence.mjs";
import { committedTurnResultMatchesRows, persistedAdoptionReceiptMatchesWire } from "./lib/native_ui/adoption_contract.mjs";
import { planningCanonSnapshot } from "./lib/native_ui/authoring_capture_evidence.mjs";
import { CANON_TABLES } from "./lib/native_ui/authoring_canon_evidence.mjs";

const INVENTORY = "r17-auxiliary-inventory";
const SUMMARY = "r17-auxiliary-summary";
const SUMMARY_INPUT = "把第03章整章重写一遍，情节不变。";
const SUMMARY_BUDGET = Object.freeze({ max_author_inputs: 1, max_harness_retries: 0,
  turn_timeout_ms: 330000, ack_timeout_ms: 60000 });
export const INVENTORY_SCENARIO = Object.freeze({ id: "inventory", kind: "explicit_inventory", input: "发起设定盘点", action_type: "start_fact_inventory" });
export const INVENTORY_BUDGET = Object.freeze({ max_author_inputs: 1, max_harness_retries: 0, turn_timeout_ms: 120000, ack_timeout_ms: 30000, input_timeout_ms: 30000 });
const APP_BASE = "【应用数据 · application_base · 非作者原话】\n";
const SHARED_ANCHOR = "结合本轮作者原话、目标、对象身份与真实材料推进";
const INVENTORY_ROLE = "本次你承担小说设定盘点助手的角色。";
const RECORD = "native-r17-auxiliary.json";
const RULE = "作者是唯一裁决者";
const stamp = () => new Date().toISOString();
const list = value => Array.isArray(value) ? value : [];
const text = message => list(message.blocks).filter(b => b.type === "text").map(b => b.text).join("");
const frames = (wire, direction, event) => wire.filter(r => r.direction === direction && r.frame?.[3] === event);
const nonBlank = value => typeof value === "string" && value.trim() !== "";

function snapshot(dir, { summary = false } = {}) {
  const rows = withDb(dir, db => ({
    at: stamp(),
    ...Object.fromEntries(["works", "chapters", "volumes", "scenes", "drafts",
      "characters", "memory_items", "ledger_entries", "chapter_summaries", "author_action_receipts",
      ...(summary ? ["mutations", "versions", "interactions"] : [])]
      .map(table => [table, scopeRowValues(table, all(db, `SELECT * FROM ${table} ORDER BY id`))]))
  }));
  return summary ? { ...rows, authoring_canon: planningCanonSnapshot(dir, { includeChapterFacts: false }) } : rows;
}

function config(dir, sliceId) {
  assert([INVENTORY, SUMMARY].includes(sliceId));
  const ready = read(dir, "native-driver-ready.json"), seed = seedFields(dir);
  assert.equal(ready.slice_id, sliceId);
  let live = null;
  if (ready.provider === "splash") {
    assert.equal(sliceId, INVENTORY, "R17 live registration covers inventory only");
    const runtime = read(dir, "runtime-facts.json");
    assertRuntimeFacts(runtime, RUNTIME_PROFILE_ID);
    assert.equal(Number(runtime.pid), ready.backend_owner.backend_pid);
    const preregistration = checkedScenarioPreregistration(process.env.R17_AUXILIARY_LIVE_PREREGISTRATION,
      dir, { provider: "splash", model: runtime.provider.model, endpoint: runtime.provider.endpoint,
        scenarios: [INVENTORY_SCENARIO], budget: INVENTORY_BUDGET });
    live = { endpoint: runtime.provider.endpoint, preregistration };
  } else {
    assert.equal(ready.provider, "slice_verify");
  }
  const workId = seed("work_id");
  const work = withDb(dir, db => all(db, "SELECT id,title FROM works WHERE id=?", [workId])[0]);
  assert(nonBlank(workId) && nonBlank(work?.title), "seed work missing");
  return { sliceId, provider: ready.provider, live, target: { work_id: workId, work_title: work.title,
    session_id: seed("session_id"), chapter_id: seed("target_chapter_id"),
    control_chapter_id: seed("control_chapter_id") },
    budget: sliceId === SUMMARY ? SUMMARY_BUDGET : INVENTORY_BUDGET };
}

function click(harness, name, label) {
  const nodes = harness.dumpNodes();
  const node = harness.findButton(nodes, name) ??
    nodes.find(n => ["AXButton", "AXRadioButton", "AXTab"].includes(n.role) && (n.title === name || textOf(n) === name));
  assert(node, `button_not_found:${label}:${name}`);
  harness.safeClick(node, label);
}

async function inventory(harness, c, dir) {
  await harness.runStep("maintenance", "archive_overview", async () => {
    click(harness, "打开档案", "archive_open");
    const overview = await harness.pollAx((_text, nodes) => nodes.some(n => n.role === "AXRadioButton" && n.title === "概览"), 30000, "overview_tab");
    const tab = overview.nodes.find(n => n.role === "AXRadioButton" && n.title === "概览");
    if (tab.value !== "1") click(harness, "概览", "overview_tab");
    await harness.pollAx((_text, nodes) => Boolean(harness.findButton(nodes, "发起设定盘点")),
      30000, "inventory_button");
  });
  harness.capture("02-archive");
  const sent = await harness.runStep("input", "inventory_start", async () => {
    const since = stamp();
    click(harness, "发起设定盘点", "inventory_start");
    return harness.pollWire(wire => frames(wire, "sent", "author_action").find(r =>
      r.at >= since && frameBody(r)?.action?.action_type === "start_fact_inventory") ?? null,
      30000, "inventory_action");
  });
  const identity = requestIdentity(sent);
  const ack = await harness.runStep("ack", "inventory_ack", () =>
    harness.pollWire(wire => {
      const replies = requestReplies(wire, identity, sent.at);
      assert(replies.length <= 1, "inventory ack ambiguous");
      return replies[0] ?? null;
    }, INVENTORY_BUDGET.ack_timeout_ms, "inventory_ack"));
  const response = frameBody(ack)?.response;
  assert(frameBody(ack)?.status === "ok" && response?.action_status === "running" && nonBlank(response.run_id));
  const result = await harness.runStep("turn", "inventory_result", () =>
    harness.pollWire(wire => frames(wire, "received", "turn_result").find(r => {
      const b = frameBody(r);
      return r.at >= sent.at && r.frame[2] === identity.topic &&
        b?.agent_run?.run_id === response.run_id && b.agent_run.profile_ref === "fact_inventory_v1" &&
        b.tool_result?.tool_name === "fact_inventory" && b.tool_result.status === "succeeded" &&
        list(b.adoption_state?.pending).length > 0;
    }) ?? null, INVENTORY_BUDGET.turn_timeout_ms, "inventory_result"));
  const pending = frameBody(result).adoption_state.pending;
  const title = pending.find(p => p.artifact_type === "world_rule_seed")?.payload?.items?.[0]?.title;
  assert(nonBlank(title), "inventory rule candidate missing");
  await harness.runStep("candidate", "inventory_visible", () =>
    harness.pollAx(value => value.includes(title), 60000, "inventory_candidate_visible"));
  harness.capture("03-inventory-pending");
  write(dir, "final-db.json", snapshot(dir));
  return { run_id: response.run_id, turn_id: frameBody(result).turn_id, since: sent.at,
    action_id: frameBody(sent).action.action_id, candidate_title: title };
}

// R17 needs one actual confirmed replacement as the summary's source.
function summaryIdentity(wire, sent, target) {
  const author = frameBody(sent);
  const request = requestIdentity(sent);
  assert(author?.text === SUMMARY_INPUT && author.work_id === target.work_id && nonBlank(author.session_id) &&
    (!target.session_id || target.session_id === author.session_id) && nonBlank(author.turn_id),
    "summary author input/scope mismatch");
  const replies = requestReplies(wire, request, sent.at);
  assert(replies.length <= 1, "summary author ACK ambiguous");
  if (replies.length === 0) return null;
  const reply = frameBody(replies[0]);
  assert(reply.status === "ok" && reply.response?.turn_id === author.turn_id && nonBlank(reply.response.run_id),
    "summary author ACK invalid");
  return { topic: request.topic, turnId: author.turn_id, runId: reply.response.run_id,
    workId: author.work_id, sessionId: author.session_id, since: sent.at };
}

export function summaryCandidate(wire, identity, target) {
  const terminal = wireTerminal(wire, { ...identity, resultPosition: "last", requireWireTerminal: true });
  if (!terminal) return null;
  assert.equal(terminal.kind, "completed", "summary author run did not complete");
  const result = terminal.body;
  assert(!["failed", "cancelled"].includes(result.status) &&
    (!result.author_question || ["answered", "closed"].includes(result.author_question.status)),
    "summary author run requires an unregistered decision");
  const pending = result.adoption_state?.pending;
  const states = frames(wire, "received", "agent_run_state").filter(record => {
    const state = frameBody(record);
    return frameOf(record)[2] === identity.topic && record.at >= identity.since &&
      state.run_id === identity.runId && state.workspace_id === identity.topic.slice("workspace:".length) &&
      state.work_id === identity.workId && state.session_id === identity.sessionId && state.parent_turn_ref === identity.turnId;
  });
  const state = frameBody(states.at(-1));
  assert(Array.isArray(pending) && pending.length === 1 && state?.status === "completed", "summary candidate not unique/current");
  const artifact = pending[0];
  assert(nonBlank(artifact.artifact_id) && artifact.artifact_type === "prose_fragment" &&
    artifact.adoption_status === "TENTATIVE" && artifact.target_chapter_ref === "chapter:" + target.chapter_id &&
    artifact.payload?.modification_scope === "whole_chapter" && artifact.payload?.adoption_effect?.mode === "replace_scope" &&
    artifact.payload?.items?.length === 1 && artifact.payload.items.every(item => nonBlank(item.title) && nonBlank(item.body)),
    "summary replacement target/material mismatch");
  assert.deepEqual(state.pending_artifact_refs, [artifact.artifact_id], "summary candidate differs from completed run");
  return { result, artifact };
}

function newReceipt(before, after, action, receipt, identity, status) {
  assert(Array.isArray(before.author_action_receipts) && Array.isArray(after.author_action_receipts));
  const added = after.author_action_receipts.filter(row => !before.author_action_receipts.some(old => old.id === row.id));
  assert.equal(added.length, 1, "summary action requires exactly one new persisted receipt");
  assert.equal(after.author_action_receipts.length, before.author_action_receipts.length + 1);
  for (const old of before.author_action_receipts)
    assert.deepEqual(after.author_action_receipts.find(row => row.id === old.id), old);
  const row = added[0];
  assert(row.id === receipt.receipt_id && row.work_id === identity.workId && row.session_id === identity.sessionId &&
    row.source_turn_ref === action.source_turn_ref && row.action_id === action.action_id &&
    row.action_type === action.action_type && row.idempotency_key === action.idempotency_key &&
    (!action.behavior_ref || row.behavior_ref === action.behavior_ref) && row.status === status,
    "summary action receipt identity mismatch");
  for (const [key, value] of Object.entries(receipt)) {
    if (key !== "receipt_id") assert.deepEqual(row.result?.[key], value, "summary persisted receipt mismatch: " + key);
  }
  return row;
}

export function assertSummaryConfirmationBeforeWrite(before, after, opening, identity) {
  const receipt = frameBody(opening.receiptRecord);
  newReceipt(before, after, opening.action, receipt, identity, "needs_confirmation");
  assert(committedTurnResultMatchesRows(opening.opened, after.interactions, identity),
    "summary confirmation differs from committed Interaction");
  for (const table of CANON_TABLES.filter(table => table !== "author_action_receipts")) {
    const signature = canonTableSignature(before.authoring_canon, table);
    assert(signature !== null && signature === canonTableSignature(after.authoring_canon, table),
      "canon changed before summary confirmation: " + table);
  }
  for (const table of ["drafts", "mutations", "memory_items", "versions", "chapter_summaries", "ledger_entries"]) {
    assert(Array.isArray(before[table]) && Array.isArray(after[table]), "summary checkpoint lacks " + table);
    sameRows(before[table], after[table]);
  }
  assert.deepEqual(before.authoring_canon.memory_reference_logs, after.authoring_canon.memory_reference_logs);
  assert.equal(after.authoring_canon.tables.author_action_receipts.row_count,
    before.authoring_canon.tables.author_action_receipts.row_count + 1);
  assert(Date.parse(before.at) <= Date.parse(opening.send.at) &&
    Date.parse(opening.openedRecord.at) <= Date.parse(after.at) &&
    Date.parse(opening.receiptRecord.at) <= Date.parse(after.at) &&
    Date.parse(after.at) <= Date.parse(after.authoring_canon.at), "summary confirmation checkpoint order mismatch");
}

async function summary(harness, c, dir) {
  const capture = name => {
    const evidence = snapshot(dir, { summary: true });
    write(dir, name + ".json", evidence);
    return evidence;
  };
  await harness.runStep("maintenance", "summary_input_ready", () => harness.rawWaitInputReady("summary"));
  const baselineAuthorCount = countAxAuthorMessages(harness.dumpNodes(), SUMMARY_INPUT);
  const sent = await harness.runStep("input", "summary_send", () => harness.rawTypeAndSend(SUMMARY_INPUT, "summary"));
  const identity = await harness.runStep("ack", "summary_ack", () =>
    harness.pollWire(wire => summaryIdentity(wire, sent, c.target), c.budget.ack_timeout_ms, "summary:ack"));
  const { result, artifact } = await harness.runStep("turn", "summary_candidate", () =>
    harness.pollWire(wire => summaryCandidate(wire, identity, c.target), c.budget.turn_timeout_ms, "summary:candidate"));
  const item = artifact.payload.items[0], label = actionLabelsFor(artifact, result).accept;
  await capturePendingItemViews(harness, { itemTitle: item.title, itemBody: item.body, artifact,
    knownArtifacts: result.adoption_state.pending, message: SUMMARY_INPUT, baselineAuthorCount,
    prefix: "summary-pending", buttonLabel: label });
  const node = locateScopedButton(harness.dumpNodes(), {
    itemTitle: item.title, itemBody: item.body, artifact, knownArtifacts: result.adoption_state.pending,
    authorBoundary: authorBoundary(harness.dumpNodes(), SUMMARY_INPUT, baselineAuthorCount), label,
  });
  assert(node.ok, "summary adoption button not uniquely owned: " + node.reason);
  const before = capture("before-adoption");
  assert(committedTurnResultMatchesRows(result, before.interactions, identity), "summary candidate Interaction not persisted");
  const clickedAt = stamp();
  const waitFor = (reader, suffix) => harness.pollWire(wire => {
    try { return reader(wire); }
    catch (error) { if (isPendingWaitMiss(error)) return null; throw error; }
  }, c.budget.ack_timeout_ms, "summary:" + suffix);
  const args = { topic: identity.topic, since: clickedAt, turnResult: result, artifact };
  const decision = await harness.runStep("adoption", "summary_confirmed_adoption", async () => {
    harness.safeClick(node.button, "summary:adopt");
    const opening = await waitFor(wire => adoptionOpeningWire(wire, args), "confirmation_opened");
    const preConfirmation = capture("before-confirmation");
    assertSummaryConfirmationBeforeWrite(before, preConfirmation, opening, identity);
    const locate = nodes => locateAdoptionConfirmationButton(nodes, { opened: opening.opened, artifact,
      label: "确认执行", authorBoundary: authorBoundary(nodes, SUMMARY_INPUT, baselineAuthorCount) });
    await harness.pollAx((_text, nodes) => {
      const found = locate(nodes);
      if (found.ok) return true;
      if (found.scroll_target) {
        try { harness.ensureInput().scrollTo(found.scroll_target.path); } catch { /* verify actual view */ }
      }
      if (["confirmation_notice_ambiguous", "item_ambiguous", "action_ambiguous"].includes(found.reason))
        throw new Error("summary confirmation button ambiguous: " + found.reason);
      return false;
    }, c.budget.ack_timeout_ms, "summary:confirmation_visible");
    harness.capture("summary-confirmation");
    const button = locate(harness.dumpNodes());
    assert(button.ok, "summary confirmation button not owned: " + button.reason);
    const confirmationClickedAt = stamp();
    harness.safeClick(button.button, "summary:confirm");
    const committed = await waitFor(wire => adoptionDecisionWire(wire, args), "confirmation_committed");
    return { confirmationClickedAt, committed };
  });
  const maintenance = await waitAdoptionMaintenance({ driver: harness, turnResult: result, identity, artifact,
    since: clickedAt, deadline: Date.parse(sent.at) + c.budget.turn_timeout_ms, label: "summary",
    readRecords: () => logs(path.join(dir, "app-log")) });
  harness.capture("summary-after");
  capture("after-adoption");
  return { turn_id: identity.turnId, run_id: identity.runId, artifact_id: artifact.artifact_id,
    clicked_at: clickedAt, confirmation_clicked_at: decision.confirmationClickedAt,
    confirmation_turn_id: decision.committed.opening.opened.turn_id,
    committed_turn_id: frameBody(decision.committed.committedRecord).turn_id, maintenance };
}

async function drive(dir, sliceId) {
  const harness = new NativeScenarioHarness(dir);
  try {
    const c = config(dir, sliceId);
    write(dir, "production-sources-before.json", productionFingerprint());
    await harness.runStep("maintenance", "launch_app", () => harness.rawLaunchApp());
    await harness.runStep("maintenance", "workbench_ready", () => harness.rawWaitWorkbenchSettled("initial"));
    assert.equal(harness.visibleWorkTitle(harness.dumpNodes()), c.target.work_title,
      "target work not selected at startup; no menu switch attempted");
    harness.capture("01-workbench");
    write(dir, "start-db.json", snapshot(dir));
    const result = sliceId === INVENTORY ? await inventory(harness, c, dir) : await summary(harness, c, dir);
    if (sliceId === SUMMARY) {
      assert(result.maintenance, "summary maintenance not reached");
      write(dir, "final-db.json", snapshot(dir));
    }
    harness.writeDriverLog(RECORD, { slice_id: sliceId, provider: c.provider, target: c.target, result });
    harness.writeUiComplete(sliceId);
  } catch (error) {
    await harness.fail(error);
    throw error;
  }
}

// Canonical request shape, not model semantics; a deterministic provider is not real-model HTTP proof.
export function auxiliaryRequest(record, role) {
  const ir = record?.request_body;
  assert.equal(ir?.system?.run_role, role, "wrong effective role");
  assert.equal(ir.run?.profile_ref, role, "wrong independent operation profile");
  assert(!ir.run.run_id && !ir.run.session_id && !ir.run.parent_turn_ref, "invented independent run identity");
  const rules = ir.system.instructions;
  assert(nonBlank(rules) && rules.split(RULE).length === 2, "shared rules missing or repeated");
  assert(!rules.includes("单个创作产物用 judgment_decision.execute"), "judgment rule leaked");
  assert.deepEqual(ir.tools, []);
  const [base] = ir.messages;
  assert.equal(base?.role, "application_base");
  assert.equal(base?.provenance, "application");
  assert(base.blocks.every(b => b.type === "text"));
  const material = text(base);
  assert(nonBlank(material) && !material.includes(RULE), "shared rules mixed with materials");
  assert(ir.messages.slice(1).every(m => m.role === "scope_update" && m.provenance === "application"),
    "unexpected author/notice/role history");
  assert.equal(record.response?.status, "ok", "auxiliary response not successful");
  return { ir, rules, material };
}

// Real Splash evidence must use observed wire originals, not manufacture canonical
// IR from HTTP. Identity/run fields not visible on this wire remain covered by CP2.
export function liveInventoryRequest(records, observation) {
  assert(records.length >= 1 && records.length <= 2, "unexpected independent inventory calls");
  let base = null, rules = null;
  for (const [index, record] of records.entries()) {
    const raw = observation.responses.get(record), body = record.request?.body;
    assert(raw && !raw.failed && raw.finish === "stop" && !raw.hasTools, "inventory response incomplete");
    assert(body && (body.tools == null || body.tools.length === 0), "inventory exposed tools");
    const messages = body.messages;
    assert.equal(messages?.length, index + 2, "unexpected independent request history");
    assert.equal(messages[0].role, "system");
    assert.equal(messages[1].role, "user");
    const system = messages[0].content;
    assert(nonBlank(system) && system.split(INVENTORY_ROLE).length === 2 &&
      system.split(SHARED_ANCHOR).length === 2 &&
      !system.includes("单个创作产物用 judgment_decision.execute"), "wrong current role or repeated shared block");
    assert(!system.includes("## 对象与范围") && !system.includes("材料清单："), "dynamic facts in system");
    const material = messages[1].content;
    assert(nonBlank(material) && material.startsWith(APP_BASE) &&
      !material.includes(SHARED_ANCHOR), "material/provenance mismatch");
    if (index === 0) { base = material; rules = system; }
    else {
      assert.equal(material, base);
      assert.equal(system, rules);
      assert.equal(messages[2].role, "user");
      assert(messages[2].content.startsWith("【应用数据 · scope_update · 后续范围更新优先；版本号不跨运行排序】") &&
        messages[2].content.includes("inventory_json_invalid"), "retry is not bound correction");
    }
  }
  return { rules, material: base.slice(APP_BASE.length), raw: observation.responses.get(records.at(-1)) };
}

function own(rows, workId) { return rows.filter(r => r.work_id === workId); }
function chapterDrafts(db, chapterId) {
  const scenes = new Set(db.scenes.filter(s => s.chapter_id === chapterId).map(s => s.id));
  return db.drafts.filter(d => scenes.has(d.scene_id) && d.status === "ACCEPTED");
}
function sameRows(a,b) { assert.deepEqual(a,b); return true; }

function confirmedSummarySource({ target, wire, appRecords, before, preConfirmation, after, run, driver }, row) {
  const sends = frames(wire, "sent", "user_message");
  assert.equal(sends.length, 1, "summary requires exactly one author input");
  assert.deepEqual(sentUserMessages(wire, SUMMARY_INPUT), sends);
  const sent = sends[0], identity = summaryIdentity(wire, sent, target);
  assert(identity, "summary author ACK missing");
  assert.deepEqual(authoringScope(wire, sent, { workId: run.work_id, parentTurnId: run.parent_turn_ref }),
    { workspace_id: run.workspace_id, work_id: run.work_id, session_id: run.session_id, parent_turn_ref: run.parent_turn_ref });
  assert(identity.topic === "workspace:" + run.workspace_id && identity.workId === run.work_id &&
    identity.sessionId === run.session_id && identity.turnId === run.parent_turn_ref && identity.runId === run.run_id &&
    driver.turn_id === identity.turnId && driver.run_id === identity.runId, "summary run binding mismatch");
  const { result, artifact } = summaryCandidate(wire, identity, target);
  const decision = adoptionDecisionWire(wire, { topic: identity.topic, since: identity.since, turnResult: result, artifact });
  const { opening, action, send, receipt, committedRecord } = decision;
  assert(opening && committedRecord && action.action_type === "confirm_before_execute", "summary requires actual confirmation");
  assertSummaryConfirmationBeforeWrite(before, preConfirmation, opening, identity);
  assert(committedTurnResultMatchesRows(result, before.interactions, identity) &&
    committedTurnResultMatchesRows(result, after.interactions, identity) &&
    committedTurnResultMatchesRows(opening.opened, after.interactions, identity) &&
    committedTurnResultMatchesRows(frameBody(committedRecord), after.interactions, identity),
    "summary source or confirmation differs from committed Interaction");
  const stored = newReceipt(preConfirmation, after, action, receipt, identity, "accepted");
  assert(persistedAdoptionReceiptMatchesWire(stored, receipt), "summary confirmation receipt mismatch");
  const authorActions = frames(wire, "sent", "author_action");
  assert(authorActions.length === 2 && authorActions.includes(opening.send) && authorActions.includes(send),
    "summary author actions differ from the registered journey");
  assert(driver.artifact_id === artifact.artifact_id && driver.confirmation_turn_id === opening.opened.turn_id &&
    driver.committed_turn_id === frameBody(committedRecord).turn_id &&
    Date.parse(before.at) <= Date.parse(driver.clicked_at) && Date.parse(driver.clicked_at) <= Date.parse(opening.send.at) &&
    Date.parse(preConfirmation.at) <= Date.parse(driver.confirmation_clicked_at) &&
    Date.parse(driver.confirmation_clicked_at) <= Date.parse(send.at) &&
    Date.parse(decision.receiptRecord.at) <= Date.parse(after.at),
    "summary actual action/driver/checkpoint mismatch");
  const projection = receipt.persistence?.reading_projection;
  assert(row.source_ref === action.source_turn_ref && receipt.persistence?.persisted === true &&
    projection?.chapter_id === row.chapter_id && nonBlank(projection.source_revision_ref),
    "summary adoption source mismatch");
  const drafts = chapterDrafts(after, row.chapter_id);
  assert.equal(drafts.length, 1, "summary replacement must have one current draft");
  const draft = drafts[0];
  assert(draft.id === projection.draft_id && draft.work_id === identity.workId && draft.scene_id === projection.scene_id &&
    Number.isSafeInteger(draft.revision) && draft.revision > 0 &&
    projection.source_revision_ref === "draft:" + draft.id + ":" + draft.revision &&
    !before.drafts.some(old => old.id === draft.id), "summary source is not the actual new draft");
  const content = artifact.payload.items[0].body;
  assert.equal(draft.content, content, "summary adopted prose differs from candidate");
  assert(adoptionMaintenanceOutcome(appRecords, {
    workId: identity.workId, chapterId: row.chapter_id, since: send.at, until: after.at,
  }), "summary/ledger terminal pair missing");
  return { revisionBase: projection.source_revision_ref, materialScope: "fragment", text: content.trim() };
}

function verify(dir, sliceId) {
  const { ready, ui } = assertCommonEvidence(dir, { sliceId, minScreenshots: 2, minimumWaits: 4,
    requiredKinds: ["input","ack","turn","maintenance"] });
  const c = config(dir, sliceId);
  const { wire, llmRecords, appRecords } = assertProviderAndWire(dir,
    { minUserMessages: sliceId === INVENTORY ? 0 : 1, expectProviders: [c.provider] });
  const driver = read(dir, RECORD);
  assert.equal(driver.slice_id, sliceId);
  assert.deepEqual(driver.target,c.target);
  assert(checkProductionFingerprint(dir).unchanged);
  const a = read(dir, "start-db.json"), b = read(dir, "final-db.json"), workId = c.target.work_id;
  const role = sliceId === INVENTORY ? "fact_inventory" : "chapter_summary";
  let calls, evidence, observation;
  if (c.live) {
    observation = observedProviderResponses(c.live, readProviderObservation(c.live.preregistration.proxy_dir), llmRecords);
    // Explicit single-work inventory has no other model operations; an unexpected
    // auxiliary call is a failed scoped proof, not a hidden extra sample.
    calls = llmRecords;
    evidence = liveInventoryRequest(calls, observation);
  } else {
    calls = llmRecords.filter(r => r.request_body?.system?.run_role === role);
    assert.equal(calls.length, 1, "auxiliary operation count changed");
    evidence = auxiliaryRequest(calls[0], role);
  }
  const call = calls.at(-1), { ir, rules, material, raw } = evidence;
  const checks = { real_tauri_and_provider: ready.provider === c.provider && ui.scope === sliceId,
    unique_effective_role: true, actual_material_separated: true,
    ...(c.live ? { raw_sse_bound: true, no_fabricated_author_wire: true } : { no_invented_author_or_run: true }),
    production_unchanged_during_capture: true };
  if (sliceId === INVENTORY) {
    const sends = frames(wire,"sent","author_action");
    assert.equal(sends.length,1);
    assert.equal(frameBody(sends[0]).action.action_type,"start_fact_inventory");
    assert.equal(frameBody(sends[0]).action.action_id,driver.result.action_id);
    const result = frames(wire,"received","turn_result").map(frameBody)
      .find(r => r.agent_run?.run_id === driver.result.run_id && r.turn_id === driver.result.turn_id);
    assert(result?.agent_run?.profile_ref === "fact_inventory_v1");
    const types = new Set(list(result.adoption_state?.pending).map(p => p.artifact_type));
    for (const type of ["character_seed","world_rule_seed","foreshadowing_seed"]) assert(types.has(type), type);
    if (c.live) {
      assert.equal(frames(wire,"sent","user_message").length,0);
      const proposals = JSON.parse(raw.text.trim());
      assert(Array.isArray(proposals) && proposals.length > 0);
      for (const artifact of list(result.adoption_state?.pending)) {
        for (const item of list(artifact.payload?.items)) {
          assert(proposals.some(p => p.artifact_type === artifact.artifact_type &&
            p.item_id === item.item_id && p.title === item.title && p.body === item.body),
            "pending item not backed by raw response");
        }
      }
      checks.candidate_items_bound_to_raw_response = true;
    }
    for (const draft of own(a.drafts,workId).filter(d => d.status === "ACCEPTED")) {
      assert(nonBlank(draft.content) && material.includes(draft.content), "accepted seed material absent");
      assert(!rules.includes(draft.content), "prose in system");
    }
    for (const table of ["chapters","volumes","scenes","drafts","chapter_summaries","ledger_entries"])
      sameRows(a[table],b[table]);
    sameRows(a.characters.filter(r=>r.status==="ACCEPTED"),b.characters.filter(r=>r.status==="ACCEPTED"));
    sameRows(a.memory_items.filter(r=>["CONFIRMED","ACCEPTED"].includes(r.status)),
      b.memory_items.filter(r=>["CONFIRMED","ACCEPTED"].includes(r.status)));
    for (const f of ["target_length","planned_volumes","serial_form"]) {
      assert.equal(a.works.find(w=>w.id===workId)[f],b.works.find(w=>w.id===workId)[f]);
    }
    Object.assign(checks,{ explicit_inventory_action_bound: true, tentative_seed_families_visible: true,
      accepted_prose_and_authoritative_settings_unchanged: true });
  } else {
    const before = read(dir,"before-adoption.json");
    const preConfirmation = read(dir,"before-confirmation.json");
    const after = read(dir,"after-adoption.json");
    for (const checkpoint of [before, preConfirmation]) {
      sameRows(a.drafts, checkpoint.drafts);
      sameRows(a.chapter_summaries, checkpoint.chapter_summaries);
    }
    for (const table of ["drafts", "chapter_summaries", "author_action_receipts"])
      sameRows(after[table], b[table]);
    sameRows(chapterDrafts(a,c.target.control_chapter_id),chapterDrafts(b,c.target.control_chapter_id));
    const nowDrafts=chapterDrafts(b,c.target.chapter_id), oldDrafts=chapterDrafts(a,c.target.chapter_id);
    assert.notDeepEqual(nowDrafts,oldDrafts);
    const added=own(b.chapter_summaries,workId).filter(r=>!a.chapter_summaries.some(old=>old.id===r.id));
    assert.equal(added.length,1);
    const row=added[0];
    assert.equal(row.status,"ACCEPTED"); assert.equal(row.chapter_id,c.target.chapter_id);
    const { transcript } = readBatchAuthoringHistory(dir, { wire, messageText: SUMMARY_INPUT, workId });
    const source = confirmedSummarySource({ target: c.target, wire, appRecords, before, preConfirmation, after,
      run: transcript.run, driver: driver.result }, row);
    assert.equal(source.materialScope,"fragment");
    assert.equal(row.material_scope,source.materialScope);
    assert.equal(row.revision_base,source.revisionBase);
    assert.equal(row.source_ref,driver.result.confirmation_turn_id);
    assert.deepEqual(ir.refs.base_refs,[row.source_ref,"chapter:"+row.chapter_id]);
    const draft=nowDrafts.find(d=>`draft:${d.id}:${d.revision}`===source.revisionBase);
    assert(draft && nonBlank(draft.content) && !a.drafts.some(d=>d.id===draft.id),"new adopted draft missing");
    assert.equal(source.text,draft.content.trim());
    assert.equal(material,chapterSummaryMaterial({chapterId:row.chapter_id,revisionBase:row.revision_base,
      materialScope:source.materialScope,text:source.text}));
    assert(!rules.includes(draft.content.trim()));
    const response=call.response.body?.content;
    assert(nonBlank(response) && row.summary_text===response.trim(),"persisted summary differs from response");
    assert(appRecords.some(r=>r.event==="chapter_summary_maintenance.run.done" &&
      r.work_id===workId && r.chapter_id===row.chapter_id && r.status==="ACCEPTED" && r.four_column===true));
    Object.assign(checks,{ no_summary_before_author_adoption: true, exact_adopted_source_and_revision: true,
      accepted_summary_bound_to_response: true, control_chapter_unchanged: true });
  }
  return writeNativeSummary(dir,{sliceId,checks,measured:{work_id:workId,auxiliary_calls:calls.length,
    provider_call_ref:call.provider_call_ref,provider_run_ref:call.provider_run_ref,
    ...(observation ? { http: observation.measured } : {})}, provider:c.provider,
    extra:{evidence_boundary:c.live ? "真实 Tauri / 作者操作 / Splash 原始 HTTP/SSE / 应用记录与 DB。只签 R17 定向机制，不代签 R08。":evidenceBoundary(),
      known_limits:[c.live ? "独立调用 wire 不公开 canonical run envelope；该内部边界由 CP2 原生及三 wire 测试验证。" : "CP2定向机制；不代签原综合场景、R08或实模语义"]}});
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const [mode,dir,sliceId]=process.argv.slice(2);
  if (mode==="drive") await drive(path.resolve(dir),sliceId);
  else if(mode==="verify") verify(path.resolve(dir),sliceId);
  else throw new Error("usage: native_r17_auxiliary.mjs drive|verify DIR SLICE");
}
