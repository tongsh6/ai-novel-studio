// B31/R08: desktop task selection and real persisted steer replay (Q3D shared obligation).
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { createRequire } from "node:module";
import { randomUUID } from "node:crypto";
import { nativeOutboxPath } from "./lib/native_ui/workbench.mjs";
import { DatabaseSync } from "node:sqlite";
import { NativeScenarioHarness, frameBody, frameEvent, isVisibleNode } from "./lib/native_ui/scenario_driver.mjs";
import { sleep, textOf } from "./lib/native_ui/driver.mjs";

const [mode, artifact] = process.argv.slice(2), dir = path.resolve(artifact);
const read = (file) => JSON.parse(fs.readFileSync(path.join(dir, file), "utf8"));
const write = (file, value) => fs.writeFileSync(path.join(dir, file), JSON.stringify(value, null, 2));
const lines = (file) => fs.readFileSync(path.join(dir, file), "utf8").split("\n").filter(Boolean).map(JSON.parse);
const ready = read("native-driver-ready.json"), base = ready.api_url;
const request = async (url, body) => {
  const response = await fetch(base + url, { method: body ? "POST" : "GET", signal: AbortSignal.timeout(10_000),
    ...(body ? { headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) } : {}) });
  assert(response.ok, `${url}: ${response.status}`); return response.json();
};

async function seed(trial, ordered) {
  const front = createRequire(new URL("../frontend/package.json", import.meta.url));
  const pw = createRequire(front.resolve("playwright/package.json"));
  const { ws: WebSocket } = pw("playwright-core/lib/utilsBundle");
  const url = base.replace("http:", "ws:") + "/socket/websocket?vsn=2.0.0";
  const ws = new WebSocket(url), received = [];
  ws.on("message", (data) => {
    const frame = JSON.parse(data.toString()); received.push(frame);
    fs.appendFileSync(path.join(dir, "protocol-seed.jsonl"), JSON.stringify({ at: new Date().toISOString(), trial: trial.id, direction: "received", frame }) + "\n");
  });
  const wait = async (predicate, budget = 30_000, runId = null) => {
    const deadline = Date.now() + budget;
    while (Date.now() < deadline) {
      const match = received.find(predicate); if (match) return match;
      const terminal = received.find((f) => f[3] === "agent_run_state" && f[4].run_id === runId && ["failed", "cancelled"].includes(f[4].status));
      if (terminal) throw new Error(`seed_run_${terminal[4].status}:${runId}`);
      if (fs.existsSync(path.join(dir, "failure.json"))) throw new Error("external_driver_failed");
      if (ws.readyState === WebSocket.CLOSED) throw new Error("seed_socket_closed");
      await new Promise((resolve) => setTimeout(resolve, 100));
    }
    throw new Error("seed_wait_timeout");
  };
  try {
    await new Promise((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("seed_connect_timeout")), 10_000);
      ws.once("open", () => { clearTimeout(timer); resolve(); }); ws.once("error", reject);
    });
    const topic = `workspace:${trial.work_id}`;
    const push = (ref, event, body) => {
      const frame = ["1", ref, topic, event, body];
      fs.appendFileSync(path.join(dir, "protocol-seed.jsonl"), JSON.stringify({ at: new Date().toISOString(), trial: trial.id, direction: "sent", frame }) + "\n");
      ws.send(JSON.stringify(frame));
    };
    push("1", "phx_join", { work_id: trial.work_id, session_id: trial.session_id });
    const joined = await wait((f) => f[3] === "phx_reply" && f[1] === "1"); assert.equal(joined[4].status, "ok");
    for (const [index, kind] of ordered.entries()) {
      const ref = String(index + 2);
      push(ref, "user_message", { work_id: trial.work_id, session_id: trial.session_id, text: trial.inputs[kind],
        turn_id: `message_${randomUUID()}`, generate_micro_plan: false });
      const ack = await wait((f) => f[3] === "phx_reply" && f[1] === ref); assert.equal(ack[4].status, "ok");
      const runId = ack[4].response.run_id;
      const state = await wait((f) => f[3] === "agent_run_state" && f[4].run_id === runId && f[4].status === "awaiting_author", 120_000, runId);
      assert.equal(state[4].runtime_live, true);
      assert.equal(state[4].goal.version, 1);
      assert(received.some(f => f[3] === "agent_event" && f[4].run_ref === runId &&
        f[4].event_type === "awaiting_author" && f[4].reason_codes.includes("no_progress")));
      assert(!received.some(f => f[3] === "turn_result" && f[4].author_question?.run_id === runId));
      const goal = state[4].goal.text.split("\n").map(s => s.trim()).find(Boolean);
      trial.seed_runs[kind] = { run_id: runId, label: goal.length > 40 ? `${goal.slice(0, 40)}…` : goal };
    }
  } finally { ws.close(); }
}

function scope() {
  assert.equal(ready.slice_id, "b31-author-reply-run-binding");
  assert.equal(ready.provider, "slice_verify");
  assert.equal(ready.browser_driver_started, false);
  assert.equal(ready.app_mode, "embedded-native");
  assert.equal(ready.bundle_identifier, "com.ai-novel-studio.app");
  assert(ready.owned_ports.transport);
  assert(/^b26-native-\d+$/.test(ready.desktop_profile));
  assert.equal(fs.realpathSync(ready.backend_owner.database_path),
    fs.realpathSync(path.join(dir, "database", "ai_novel_studio_test.sqlite3")));
}

function outbox(trial, turnId) {
  return nativeOutboxPath(ready, { ...trial, turn_id: turnId });
}

function facts(trial, submissionId = null) {
  const db = new DatabaseSync(ready.backend_owner.database_path, { readOnly: true });
  try {
    const runs = Object.values(trial.seed_runs).map(({ run_id }) => {
      const row = db.prepare("SELECT id, work_id, session_id, goal_version, status FROM agent_runs WHERE id=?").get(run_id);
      assert.equal(row?.work_id, trial.work_id);
      assert.equal(row?.session_id, trial.session_id);
      // Normalize SQLite's null-prototype rows at the evidence boundary; the saved JSON has ordinary object prototypes.
      return { ...row };
    });
    const inputs = submissionId ? db.prepare("SELECT content FROM interactions WHERE workspace_id=? AND session_id=? AND role='user' AND json_extract(content, '$.submission_id')=?")
      .all(trial.work_id, trial.session_id, submissionId).map(row => JSON.parse(row.content)) : [];
    return { runs, inputs };
  } finally { db.close(); }
}
function byName(nodes, title) {
  const found = nodes.filter(n => n.role === "AXButton" && n.enabled !== false && isVisibleNode(n) &&
    [n.title, n.value, n.desc].includes(title));
  assert(found.length <= 1, "ambiguous button: " + title);
  return found[0];
}

async function drive() {
  scope();
  const h = new NativeScenarioHarness(dir);
  return h.runJourney(async () => {
    const token = ready.run_ref.slice(0, 8);
    const title = "B31 当前桌面输入 " + token;
    const { work } = await request("/api/works", { title, genre: "赛博修仙",
      core_selling_point: "稳定任务绑定", tone_preference: "冷静、清晰" });
    const resume = await request(`/api/works/${work.id}/sessions/resume`);
    const trial = { id: "native-binding", title, work_id: work.id, session_id: resume.active_session.id,
      seed_runs: {}, inputs: {
        a: `请核对作品档案的简介面是否一致；诊断标记 UA01NOPROGRESS-A-${token}。`,
        b: `请核对作品档案的简介面有无矛盾；诊断标记 UA01NOPROGRESS-B-${token}。`,
        plain: `关于故事节奏，只交流观点，不生成候选。B31-${token}`,
        steer: `关于故事节奏，这轮只交流观点，不生成候选。B31-STEER-${token}`,
      } };
    await seed(trial, ["a", "b"]);
    const ids = Object.values(trial.seed_runs).map(x => x.run_id);
    const snapshot = await request(`/api/works/${work.id}/sessions/${trial.session_id}`);
    assert.equal(snapshot.open_author_question_turn_results.length, 0);
    const before = facts(trial);
    assert(before.runs.every(r => r.goal_version === 1 && r.status === "awaiting_author"));
    write("b31-native-setup.json", { trial, before });
    await h.runStep("maintenance", "launch", () => h.rawLaunchApp());
    await h.runStep("maintenance", "workbench", () => h.rawWaitWorkbenchSettled("binding"));
    await h.runStep("maintenance", "select_work", () => h.rawSwitchWork(title, "binding"));
    const selected = trial.seed_runs.a;
    async function waitAmbiguous(label) {
      return h.pollAx((text, nodes) => text.includes("同步已连接") &&
        ids.length === 2 && byName(nodes, trial.seed_runs.a.label) &&
        byName(nodes, trial.seed_runs.b.label) && !h.findButton(nodes, "发送调整"),
        30_000, label);
    }
    await h.runStep("maintenance", "ambiguous", () => waitAmbiguous("ambiguous"));
    h.capture("01-ambiguous");
    const plain = await h.runStep("input", "new_discussion", () => h.rawTypeAndSend(trial.inputs.plain, "plain"));
    const plainAck = await h.runStep("ack", "plain_ack", () => h.pollWire(w => h.ackFor(w, plain), 30_000, "plain_ack"));
    const plainRun = frameBody(plainAck).response.run_id;
    assert(!ids.includes(plainRun));
    await h.runStep("turn", "plain_complete", () => h.pollWire(w => w.find(r =>
      r.direction === "received" && !r.dropped && r.at >= plain.at && frameEvent(r) === "agent_run_state" &&
      frameBody(r)?.run_id === plainRun && frameBody(r)?.status === "completed"), 60_000, "plain_complete"));
    assert.deepEqual(facts(trial), before);
    // Reopening is the actual desktop lifecycle, not a browser reload.
    await h.runStep("restore", "reopen_before_selection", () => h.rawCloseAppAndRelaunch());
    const restored = await h.runStep("maintenance", "restored_selector", () => waitAmbiguous("restored_selector"));
    h.capture("02-restored");
    await h.runStep("input", "select_old_task", async () => {
      h.safeClick(byName(restored.nodes, selected.label), "selected_task");
      await h.pollAx((text) => text.includes(`将发给：「${selected.label}」`), 15_000, "visible_target");
    });
    h.capture("03-selected");
    const beforePid = h.target.pid;
    write("transport-control.json", { drop_next_steer_ack: {
      work_id: trial.work_id, session_id: trial.session_id, run_id: selected.run_id } });
    const steer = await h.runStep("input", "send_selected_steer", async () => {
      const at = await h.rawSubmitAuthorText(trial.inputs.steer, "steer",
        { composerLabel: "调整当前任务", sendLabel: "发送调整" });
      return h.pollWire(w => w.find(r => r.direction === "sent" && r.at >= at &&
        frameEvent(r) === "agent_command" && frameBody(r)?.command === "steer" &&
        frameBody(r)?.text === trial.inputs.steer), 15_000, "steer_sent");
    });
    const sent = frameBody(steer);
    assert.equal(sent.run_id, selected.run_id);
    assert.equal(sent.expected_goal_version, 1);
    assert.equal(sent.work_id, trial.work_id);
    assert.equal(sent.session_id, trial.session_id);
    const lost = await h.runStep("ack", "committed_receipt_lost", () => h.pollWire(w =>
      w.find(r => r.fault === "steer_ack_lost_until_close" && r.submission_id === sent.turn_id),
      30_000, "receipt_lost"));
    assert.equal(lost.response.status, "ok");
    assert.equal(lost.response.response.goal_version, 2);
    const file = outbox(trial, sent.turn_id);
    const stored = readAbsolute(file);
    assert.deepEqual(stored, sent, "native Rust outbox differs from first wire submission");
    write("b31-native-outbox-before.json", { path: file, payload: stored, pid: beforePid });
    const committed = facts(trial, sent.turn_id);
    assert.equal(committed.inputs.length, 1);
    assert.equal(committed.runs[0].goal_version, 2);
    assert.deepEqual(committed.runs[1], before.runs[1]);
    write("b31-native-committed.json", committed);
    await h.runStep("restore", "reopen_lost_receipt", () => h.rawCloseAppAndRelaunch());
    assert.notEqual(h.target.pid, beforePid);
    const replay = await h.runStep("ack", "replay_receipt", () => h.pollWire(w => w.find(r =>
      r.direction === "received" && !r.dropped && r.at > lost.at && frameEvent(r) === "phx_reply" &&
      frameBody(r)?.status === "ok" && frameBody(r)?.response?.turn_id === sent.turn_id),
      60_000, "replay_ack"));
    assert.equal(frameBody(replay).response.run_id, selected.run_id);
    assert.equal(frameBody(replay).response.goal_version, 2);
    await h.runStep("maintenance", "outbox_cleared", async () => {
      const deadline = Date.now() + 15_000;
      while (fs.existsSync(file) && Date.now() < deadline) { h.checkSupervisor(); await sleep(200); }
      assert(!fs.existsSync(file), "accepted submission still in actual outbox");
      await h.pollAx(text => text.includes("同步已连接") && text.includes(trial.inputs.steer), 30_000, "recovered_input");
    });
    h.capture("04-restored-after-replay");
    write("b31-native-final.json", { after: facts(trial, sent.turn_id),
      outbox_cleared: !fs.existsSync(file), before_pid: beforePid, after_pid: h.target.pid });
    h.writeDriverLog("b31-native-driver-log.json", { slice_id: ready.slice_id, measured: { plain_turn: frameBody(plain).turn_id, steer_turn: sent.turn_id } });
    h.writeUiComplete(ready.slice_id);
  });
}

function readAbsolute(file) { return JSON.parse(fs.readFileSync(file, "utf8")); }

async function verify() {
  scope();
  const completed = read("native-ui-complete.json");
  assert.equal(completed.harness_run_ref, ready.run_ref);
  assert.equal(completed.scope, ready.slice_id);
  assert.equal(completed.app_bundle, ready.bundle_identifier);
  assert.equal(completed.driver, "ax-native-system-ui");
  assert(!fs.existsSync(path.join(dir, "ui-frames.json")));
  const { trial, before } = read("b31-native-setup.json");
  const saved = read("b31-native-outbox-before.json");
  const final = read("b31-native-final.json");
  const wire = lines("native-transport.jsonl");
  const sent = saved.payload, selected = trial.seed_runs.a.run_id;
  const steerRows = wire.filter(r => r.direction === "sent" && frameEvent(r) === "agent_command" &&
    frameBody(r)?.turn_id === sent.turn_id);
  assert(steerRows.length >= 2);
  for (const row of steerRows) assert.deepEqual(frameBody(row), sent);
  assert.equal(sent.run_id, selected);
  assert.equal(sent.expected_goal_version, before.runs[0].goal_version);
  assert.equal(sent.text, trial.inputs.steer);
  assert.equal(saved.path, outbox(trial, sent.turn_id));
  assert.equal(saved.pid, final.before_pid);
  assert.notEqual(final.before_pid, final.after_pid);
  const loss = wire.find(r => r.fault === "steer_ack_lost_until_close" && r.submission_id === sent.turn_id);
  const receipt = wire.find(r => r.direction === "received" && !r.dropped && r.at > loss?.at &&
    frameEvent(r) === "phx_reply" && frameBody(r)?.response?.turn_id === sent.turn_id);
  assert.equal(loss?.response?.status, "ok");
  for (const body of [loss.response.response, frameBody(receipt)?.response]) {
    assert.equal(body?.received, true);
    assert.equal(body?.run_id, selected);
    assert.equal(body?.resolved_run_id, selected);
    assert.equal(body?.binding_source, "explicit_steer");
    assert.equal(body?.goal_version, 2);
  }
  const plain = wire.filter(r => r.direction === "sent" && frameEvent(r) === "user_message" &&
    frameBody(r)?.text === trial.inputs.plain);
  assert.equal(plain.length, 1);
  const plainId = frameBody(plain[0]).turn_id;
  const plainReceipt = wire.find(r => r.direction === "received" && !r.dropped &&
    frameEvent(r) === "phx_reply" && frameBody(r)?.response?.turn_id === plainId);
  assert(frameBody(plainReceipt)?.response?.run_id);
  assert(!Object.values(trial.seed_runs).some(x => x.run_id === frameBody(plainReceipt).response.run_id));
  const persisted = facts(trial, sent.turn_id);
  assert.equal(persisted.inputs.length, 1);
  const input = persisted.inputs[0];
  assert.equal(input.text, trial.inputs.steer);
  assert.equal(input.agent_run_id, selected);
  assert.equal(input.goal_version, 2);
  assert.equal(persisted.runs[0].goal_version, 2);
  assert.deepEqual(persisted.runs[1], before.runs[1]);
  assert(final.outbox_cleared && !fs.existsSync(saved.path));
  const visible = name => fs.readFileSync(path.join(dir, name + ".ax.txt"), "utf8");
  assert(visible("01-ambiguous").includes("选择要继续的任务"));
  assert(visible("02-restored").includes("选择要继续的任务"));
  assert(visible("03-selected").includes(trial.seed_runs.a.label));
  assert(visible("04-restored-after-replay").includes(trial.inputs.steer));
  assert(completed.screenshots.length >= 4);
  write("summary.json", { slice_id: ready.slice_id, surface: "tauri", driver: completed.driver,
    provider: "slice_verify", all_checks_passed: true, harness_run_ref: ready.run_ref,
    work_id: trial.work_id, session_id: trial.session_id, submission: sent, before, persisted,
    plain_turn: plainId, replay_count: steerRows.length, dropped_committed_ack: true,
    native_outbox_verified: true, outbox_cleared: true, app_pids: [final.before_pid, final.after_pid],
    screenshots: completed.screenshots,
    scope: "B31 native selection + Q3D steer replay only; B26 and Q3D other fault cases not certified" });
  console.log("B31 desktop selection and native steer replay verified");
}

if (mode === "drive") await drive();
else if (mode === "verify") await verify();
else throw new Error("usage: node scripts/native_b31_evidence.mjs drive|verify <artifact-dir>");
