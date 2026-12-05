// AU02 / R08 UI09: one real direction action, its committed receipt, and reopen.
// The existing native supervisor owns all window/transport/SQLite resources.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { DatabaseSync, databasePathForEvidence } from "./lib/database_resource.mjs";
import { NativeScenarioHarness, frameBody, frameEvent, isVisibleNode } from "./lib/native_ui/scenario_driver.mjs";
import { assertScreenshots, requestIdentity, requestReplies, transport } from "./lib/native_ui/scenario_evidence.mjs";

const SLICE = "au02-candidate-adoption-bridge";
const [mode, directory] = process.argv.slice(2);
const dir = path.resolve(directory);
const read = name => JSON.parse(fs.readFileSync(path.join(dir, name), "utf8"));
const write = (name, value) => fs.writeFileSync(path.join(dir, name), JSON.stringify(value, null, 2));
const ready = read("native-driver-ready.json");
assert.equal(ready.slice_id, SLICE);
assert.equal(ready.provider, "slice_verify");
assert.equal(ready.app_mode, "embedded-native");
assert.equal(ready.browser_driver_started, false);
assert(ready.owned_ports.transport);
assert.equal(fs.realpathSync(ready.backend_owner.database_path), fs.realpathSync(databasePathForEvidence(dir)));

async function api(url, body) {
  const response = await fetch(ready.api_url + url, {
    method: body ? "POST" : "GET",
    signal: AbortSignal.timeout(10000),
    ...(body ? { headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) } : {}),
  });
  assert(response.ok, url + ": " + response.status);
  return response.json();
}
const actual = row => row.direction === "received" && !row.synthetic && !row.dropped;
const actionFrame = row => row.direction === "sent" && frameEvent(row) === "author_action" &&
  frameBody(row)?.action?.action_type === "choose_candidate";
const exactReply = (wire, sent) => requestReplies(wire, requestIdentity(sent, frameEvent(sent)), sent.at).find(actual);
const matchingText = (nodes, value) => nodes.filter(node => node.role === "AXStaticText" && node.value === value);
function resultRow(scope, id) {
  const db = new DatabaseSync(ready.backend_owner.database_path, { readOnly: true });
  try {
    const row = db.prepare("SELECT id, turn_id, workspace_id, session_id, content FROM interactions WHERE id=? AND role='assistant'").get(id);
    assert(row, "missing committed interaction");
    assert.equal(row.workspace_id, scope.work_id);
    assert.equal(row.session_id, scope.session_id);
    return { ...row, content: JSON.parse(row.content) };
  } finally { db.close(); }
}
function proveCommit(scope, action, ack, result) {
  const db = new DatabaseSync(ready.backend_owner.database_path, { readOnly: true });
  try {
    const receipt = db.prepare("SELECT * FROM author_action_receipts WHERE id=?").get(ack.receipt_id);
    assert(receipt, "missing committed author action receipt");
    assert.equal(receipt.work_id, scope.work_id);
    assert.equal(receipt.session_id, scope.session_id);
    assert.equal(receipt.source_turn_ref, action.source_turn_ref);
    assert.equal(receipt.action_id, action.action_id);
    assert.equal(receipt.action_type, action.action_type);
    assert.equal(receipt.idempotency_key, action.idempotency_key);
    assert.equal(receipt.status, "accepted");
    const facts = JSON.parse(receipt.result);
    assert.equal(facts.turn_id, result.turn_id);
    const decision = result.adoption_decision;
    assert.deepEqual(facts.adoption_decision, decision);
    const memory = db.prepare("SELECT * FROM memory_items WHERE id=?").get(decision.adopted_state_ref);
    const mutation = db.prepare("SELECT * FROM mutations WHERE id=?").get(result.truthfulness.mutation_ref);
    assert(memory && mutation, "missing real adoption memory/mutation");
    assert.equal(memory.work_id, scope.work_id);
    assert.equal(memory.status, "CONFIRMED");
    assert.equal(memory.source_id, mutation.id);
    assert.equal(mutation.target_object_ref, action.candidate_ref);
    assert.equal(facts.persistence.memory_item_id, memory.id);
    assert.equal(db.prepare("SELECT count(*) AS n FROM author_action_receipts WHERE work_id=? AND session_id=? AND action_id=?").get(scope.work_id, scope.session_id, action.action_id).n, 1);
  } finally { db.close(); }
}
function proveIdentity(scope, source, sent, ack, broadcast) {
  const offered = source.available_actions.find(a => a.action_id === sent.action.action_id);
  assert(offered && offered.enabled !== false);
  assert.equal(offered.action_type, "choose_candidate");
  assert.equal(sent.action.source_turn_ref, source.turn_id);
  for (const key of ["target_ref", "candidate_ref", "candidate_set_ref", "idempotency_key"]) {
    assert.equal(sent.action[key], offered[key]);
  }
  assert.equal(ack.action_status, "accepted");
  assert.equal(ack.received, true);
  assert.equal(ack.source_turn_ref, source.turn_id);
  assert.equal(typeof ack.receipt_id, "string");
  assert.equal(ack.turn_results.length, 1);
  const result = ack.turn_results[0];
  assert.equal(result.turn_id, ack.turn_id);
  assert.equal(result.parent_turn_id, source.turn_id);
  assert.equal(result.work_id, scope.work_id);
  assert.equal(result.session_id, scope.session_id);
  assert.equal(result.truthfulness.candidate_selected, true);
  assert.equal(result.truthfulness.production_write_performed, false);
  assert.deepEqual(broadcast, result, "ACK and broadcast must carry the same committed result");
  const row = resultRow(scope, result.interaction_id);
  assert.equal(row.turn_id, result.turn_id);
  assert.deepEqual(row.content.turn_result, result);
  proveCommit(scope, sent.action, ack, result);
  return result;
}
async function drive() {
  const h = new NativeScenarioHarness(dir);
  await h.runJourney(async () => {
    const title = "AU02 方向回执 " + ready.run_ref.slice(0, 8);
    const { work } = await api("/api/works", { title, genre: "悬疑", core_selling_point: "故事方向", tone_preference: "克制" });
    const resume = await api(`/api/works/${work.id}/sessions/resume`);
    const scope = { work_id: work.id, session_id: resume.active_session.id };
    const snapshot = () => api(`/api/works/${scope.work_id}/sessions/${scope.session_id}`);
    write("au02-scope.json", scope);
    await h.runStep("maintenance", "launch", () => h.rawLaunchApp());
    await h.runStep("maintenance", "workbench", () => h.rawWaitWorkbenchSettled("au02"));
    await h.runStep("maintenance", "switch_work", () => h.rawSwitchWork(title, "au02"));
    const text = "给我两个小说创作方向。";
    const input = await h.runStep("input", "direction:send", async () => {
      await h.rawWaitInputReady("direction");
      return h.rawTypeAndSend(text, "direction");
    });
    assert.equal(frameBody(input).text, text);
    const inputAck = await h.runStep("ack", "direction:ack", () => h.pollWire(w => h.ackFor(w, input), 30000, "direction:ack"));
    const run = frameBody(inputAck).response.run_id;
    const sourceFrame = await h.runStep("turn", "direction:result", () => h.pollWire(w => w.find(r =>
      actual(r) && r.at >= input.at && frameEvent(r) === "turn_result" &&
      frameBody(r)?.agent_run?.run_id === run && frameBody(r).candidate_directions?.length >= 2), 60000, "direction:result"));
    const source = frameBody(sourceFrame);
    const buttons = nodes => nodes.filter(n => n.role === "AXButton" && n.enabled !== false &&
      [n.title, n.desc, n.value].includes("设为后续方向"));
    const visible = await h.runStep("candidate", "direction:visible", () => h.pollAx((_, nodes) => buttons(nodes).some(isVisibleNode), 30000, "direction:visible"));
    h.capture("direction-before");
    const clickAt = h.nowIso();
    await h.runStep("input", "direction:choose", () => h.safeClick(buttons(visible.nodes).find(isVisibleNode), "direction:choose"));
    const sent = await h.runStep("ack", "action:send", () => h.pollWire(w => w.find(r => r.at >= clickAt && actionFrame(r)), 30000, "action:send"));
    const receipt = await h.runStep("ack", "action:receipt", () => h.pollWire(w => exactReply(w, sent), 30000, "action:receipt"));
    assert.equal(frameBody(receipt).status, "ok");
    const ack = frameBody(receipt).response;
    const broadcast = await h.runStep("turn", "action:result", () => h.pollWire(w => w.find(r =>
      actual(r) && r.at >= sent.at && frameEvent(r) === "turn_result" && frameBody(r)?.turn_id === ack.turn_id), 30000, "action:result"));
    const result = proveIdentity(scope, source, frameBody(sent), ack, frameBody(broadcast));
    const resultText = result.assistant_message.text;
    async function visibleOnce(label) {
      const found = await h.runStep("maintenance", label + ":row", () => h.pollAx((_, nodes) => matchingText(nodes, resultText).length > 0, 30000, label + ":row"));
      assert.equal(matchingText(found.nodes, resultText).length, 1, "duplicate result in actual AX tree");
      await h.runStep("input", label + ":scroll", () => h.ensureInput().scrollTo(matchingText(found.nodes, resultText)[0].path));
      await h.runStep("maintenance", label + ":visible", () => h.pollAx((_, nodes) =>
        matchingText(nodes, resultText).length === 1 && matchingText(nodes, resultText).some(isVisibleNode), 30000, label + ":visible"));
      h.capture(label);
    }
    await visibleOnce("direction-committed");
    const before = await snapshot();
    const previousPid = h.target.pid;
    await h.runStep("restore", "direction:reopen", () => h.rawCloseAppAndRelaunch());
    assert.notEqual(h.target.pid, previousPid);
    await visibleOnce("direction-restored");
    const after = await snapshot();
    write("au02-before-reopen.json", before);
    write("au02-after-reopen.json", after);
    h.writeDriverLog("au02-native-driver-log.json", { slice_id: SLICE, scope, previous_pid: previousPid, current_pid: h.target.pid });
    h.writeUiComplete(SLICE);
  });
}
function verify() {
  const done = read("native-ui-complete.json"), scope = read("au02-scope.json"), wire = transport(dir);
  assert.equal(done.harness_run_ref, ready.run_ref);
  assert.equal(done.driver, "ax-native-system-ui");
  assert.equal(done.scope, SLICE);
  assertScreenshots(dir, done.screenshots, ready.ready_at, 3);
  const actions = wire.filter(actionFrame);
  assert.equal(actions.length, 1, "one actual author action, no reopen re-execution");
  const [sent] = actions;
  const source = wire.filter(actual).find(r => frameEvent(r) === "turn_result" &&
    frameBody(r)?.turn_id === frameBody(sent).action.source_turn_ref);
  assert(source);
  const response = exactReply(wire, sent);
  assert(response);
  assert.equal(frameBody(response).status, "ok");
  const ack = frameBody(response).response;
  const broadcast = wire.find(r => actual(r) && frameEvent(r) === "turn_result" && frameBody(r)?.turn_id === ack.turn_id);
  assert(broadcast);
  const result = proveIdentity(scope, frameBody(source), frameBody(sent), ack, frameBody(broadcast));
  const actionResults = wire.filter(r => actual(r) && frameEvent(r) === "action_result" && frameBody(r)?.receipt_id === ack.receipt_id);
  assert.equal(actionResults.length, 1);
  const actionResult = frameBody(actionResults[0]);
  assert.equal(actionResult.action_id, frameBody(sent).action.action_id);
  assert.equal(actionResult.status, ack.action_status);
  assert.equal(actionResult.turn_id, result.turn_id);
  const before = read("au02-before-reopen.json"), after = read("au02-after-reopen.json");
  for (const snapshot of [before, after]) {
    const rows = snapshot.transcript.filter(row => row.id === result.interaction_id);
    assert.equal(rows.length, 1);
    assert.equal(rows[0].session_id, scope.session_id);
    assert.equal(rows[0].turn_result.interaction_id, result.interaction_id);
    assert.equal(rows[0].turn_result.turn_id, result.turn_id);
    assert.equal(rows[0].text, result.assistant_message.text);
    assert.equal(snapshot.transcript.filter(row => row.role === "user").length, 1);
  }
  for (const label of ["direction-committed", "direction-restored"]) {
    const nodes = read(label + ".ax.json");
    const matches = matchingText(nodes, result.assistant_message.text);
    assert.equal(matches.length, 1);
    assert(isVisibleNode(matches[0]));
  }
  const driver = read("au02-native-driver-log.json");
  assert.notEqual(driver.previous_pid, driver.current_pid);
  write("summary.json", { slice_id: SLICE, surface: "tauri", driver: done.driver,
    all_checks_passed: true, screenshots: done.screenshots, work_id: scope.work_id, session_id: scope.session_id,
    interaction_id: result.interaction_id, receipt_id: ack.receipt_id,
    assertions: ["real_native_direction_choice", "offered_action_bound", "no_production_write", "ack_and_broadcast_same_persisted_identity", "reopen_retains_one_visible_result_without_reexecution"] });
  console.log("AU02 native direction action and committed identity verified");
}
if (mode === "drive") await drive();
else if (mode === "verify") verify();
else throw new Error("usage: native_au02_direction.mjs drive|verify <artifact-dir>");
