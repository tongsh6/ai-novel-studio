// 实模 run 终局等待与模型行为分类的纯函数测试：只认 owning turn/run 的终态，
// 不轮询固定文本；模型行为如实分类，未触发切片进 not_signed。
import assert from "node:assert/strict";
import test from "node:test";
import { WaitLedger, budgetsFor, verifyProgressWaitEvidence } from "../../native_ui_wait.mjs";
import {
  wireTerminal,
  dbTerminal,
  classifyTurnBody,
  summarizeModelBehavior,
  notSignedSlices,
} from "./live_run_wait.mjs";

const TOPIC = "workspace:test";
const TURN = "message_turn_1";
const RUN = "run_live_1";

const received = (event, body, at = "2026-11-03T10:00:02.000Z") => ({
  at,
  direction: "received",
  frame: [null, null, TOPIC, event, body],
});

const completedTurn = (overrides = {}) => ({
  turn_id: TURN,
  status: "conversational",
  work_id: "work-test",
  session_id: "session-test",
  agent_run: { run_id: RUN, status: "running", parent_turn_ref: TURN },
  assistant_message: { text: "已生成候选，请审阅。" },
  adoption_state: { pending: [] },
  available_actions: [],
  ...overrides,
});

const identity = { turnId: TURN, runId: RUN, topic: TOPIC, workId: "work-test", sessionId: "session-test" };
const runRow = (status = "completed", extra = {}) => ({ id: RUN, workspace_id: "test", work_id: "work-test",
  session_id: "session-test", parent_turn_ref: TURN, goal_version: 2, status, ...extra });
const state = (status = "completed", extra = {}) => received("agent_run_state", {
  run_id: RUN, workspace_id: "test", work_id: "work-test", session_id: "session-test", parent_turn_ref: TURN,
  goal: { version: 2 }, status, ...extra });
const result = (extra = {}) => received("turn_result", completedTurn(extra));

// Synthetic clock, independently fixed expected behavior. Exact ACK/source scope shapes mirror the wire contract.
const clock = Date.parse("2026-11-03T10:00:00.000Z");
const iso = (ms) => new Date(clock + ms).toISOString();
const sent = { at: iso(1), direction: "sent", frame: ["5", "9", TOPIC, "user_message", {
  turn_id: TURN, work_id: identity.workId, session_id: identity.sessionId, text: "原作者输入",
}] };
const ack = { at: iso(2), direction: "received", frame: ["5", "9", TOPIC, "phx_reply", {
  status: "ok", response: { turn_id: TURN, run_id: RUN, goal_version: 1, agent_run_state: {
    workspace_id: "test", work_id: identity.workId, session_id: identity.sessionId,
    run_id: RUN, parent_turn_ref: TURN, goal: { version: 1 },
  }},
}] };
const progressIdentity = { ...identity, since: sent.at, goalVersion: 1 };
const milestone = (sequence, ms, patch = {}) => received("agent_event", {
  run_ref: RUN, run_id: RUN, workspace_id: "test", work_id: identity.workId,
  session_id: identity.sessionId, sequence, event_id: "evt-fixture-" + sequence,
  event_type: "tool_completed", emitted_at: iso(ms), payload: { goal_version: 1 }, ...patch,
}, iso(ms));

test("scoped run wait crosses 360s only with actual progress and never beyond original root", async () => {
  const { runProgressWindow } = await import("./live_run_wait.mjs");
  const wire = [sent, ack, milestone(1, 120_000), milestone(2, 350_000), milestone(3, 620_000)];
  const options = { identity: progressIdentity, startedAt: clock + 10,
    silenceMs: 360_000, hardDeadline: clock + 900_000 };
  const fact = runProgressWindow(wire, { ...options, now: clock + 800_000 });
  assert.deepEqual(fact.progress.map(p => p.sequence), [1, 2, 3]);
  assert.equal(fact.last_progress_at, clock + 620_000);
  assert.equal(fact.max_silence_ms, 270_000);
  assert.equal(fact.crossed_original_turn_budget, true);
  assert.throws(() => runProgressWindow(wire, { ...options, now: clock + 900_000 }), /turn_total_timeout/);
});

test("unrelated traffic, stale replay and repeated chunk cannot rescue an expired run wait", async () => {
  const { runProgressWindow } = await import("./live_run_wait.mjs");
  const first = milestone(1, 10_000);
  const chunk = { goal_version: 1, provider_event_type: "chunk", provider_call_ref: "call", provider_run_ref: "physical",
    chunk_index: 1, accumulated_content_length: 20, chunk_content_length: 20, output_type: "text" };
  const wire = [sent, ack, first, milestone(2, 20_000, {event_type:"provider_progress", payload:chunk}),
    received("agent_run_state", frameBodyForTest(), iso(350_000)),
    { ...first, at: iso(351_000) },
    milestone(3, 352_000, {run_id:"foreign",run_ref:"foreign"}),
    milestone(4, 353_000, {session_id:"foreign"}),
    milestone(5, 354_000, {event_type:"provider_progress", payload:{...chunk,provider_event_type:"progress"}}),
    milestone(6, 355_000, {event_type:"provider_progress", payload:chunk}),
    milestone(7, 356_000, {emitted_at:iso(5)}),
    milestone(8, 381_000)];
  const options = {identity:progressIdentity,startedAt:clock+10,silenceMs:360_000,hardDeadline:clock+900_000};
  const fact = runProgressWindow(wire, {...options,now:clock+370_000});
  assert.deepEqual(fact.progress.map(p=>p.sequence),[1,2]);
  assert.throws(()=>runProgressWindow(wire,{...options,now:clock+382_000}),/turn_silence_timeout/);
  assert.throws(()=>runProgressWindow(wire,{...options,identity:{...progressIdentity,runId:"other"},now:clock+50}),/run_wait_identity/);
});
test("the same ledger replays a long completed wait, rejects tampered evidence and cannot start a second scope", () => {
  const wire = [sent, ack, milestone(1, 120_000), milestone(2, 350_000), milestone(3, 620_000)];
  const observation = { policy: () => ({kind:"run_progress_v1",silence_ms:360_000,total_ms:900_000,author_sends:1}), wire: () => wire };
  const ledger = () => new WaitLedger(clock, budgetsFor("splash"), observation);
  const command = {op:"begin",id:"run-wait",kind:"turn",label:"actual run",at:clock+10,run_scope:progressIdentity};
  const end = {op:"finish",id:command.id,at:clock+800_000};
  const active = ledger();
  active.accept(command);
  active.check(clock+400_000);
  active.accept(end);
  assert.equal(active.events[1].duration_ms,799_990);
  assert.equal(active.events[1].run_progress.progress.length,3);
  assert.equal(verifyProgressWaitEvidence(ledger(),[command,end],active.events)[0].crossed_original_turn_budget,true);
  const forged = structuredClone(active.events);
  forged[1].run_progress.progress[0].sequence = 99;
  assert.throws(()=>verifyProgressWaitEvidence(ledger(),[command,end],forged),/progress_wait_evidence_mismatch/);
  assert.throws(()=>active.accept({...command,id:"another",at:clock+800_001}),/run_wait_already_observed/);
  assert.throws(()=>new WaitLedger(clock,budgetsFor("splash")).accept(command),/run_wait_policy_not_registered/);
});

test("frozen multi-run progress wait binds each actual send exactly once to one shared deadline", () => {
  const secondSent = structuredClone(sent), secondAck = structuredClone(ack);
  secondSent.at = iso(410_000);
  secondSent.frame[1] = "10";
  secondSent.frame[4].turn_id = "turn-two";
  secondAck.at = iso(410_002);
  secondAck.frame[1] = "10";
  secondAck.frame[4].response.turn_id = "turn-two";
  secondAck.frame[4].response.run_id = "run-two";
  secondAck.frame[4].response.agent_run_state.run_id = "run-two";
  secondAck.frame[4].response.agent_run_state.parent_turn_ref = "turn-two";
  const secondIdentity = { ...progressIdentity, since: secondSent.at, turnId: "turn-two", runId: "run-two" };
  const wire = [sent, ack, milestone(1, 340_000), secondSent, secondAck,
    milestone(1, 750_000, { run_id: "run-two", run_ref: "run-two", event_id: "evt-second" })];
  const observation = { policy: () => ({ kind: "run_progress_v1", silence_ms: 360_000,
    total_ms: 900_000, author_sends: 2, author_inputs: ["first author input", "second author input"] }),
    wire: () => [
      { ...wire[0], frame: [...wire[0].frame.slice(0, 4), { ...wire[0].frame[4], text: "first author input" }] },
      ...wire.slice(1, 3), secondSent, ...wire.slice(4),
    ] };
  secondSent.frame[4].text = "second author input";
  const ledger = () => new WaitLedger(clock, budgetsFor("splash"), observation);
  const begin = (id, at, run_scope) => ({ op: "begin", id, at: clock + at, kind: "turn", label: id, run_scope });
  const end = (id, at) => ({ op: "finish", id, at: clock + at });
  const first = begin("first", 10, progressIdentity), second = begin("second", 410_010, secondIdentity);
  const commands = [first, end("first", 400_000), second, end("second", 800_000)];
  const active = ledger();
  commands.forEach(command => active.accept(command));
  const result = verifyProgressWaitEvidence(ledger(), commands, active.events);
  assert.equal(result.length, 2);
  assert(result.every(fact => fact.crossed_original_turn_budget && fact.hard_deadline_at === clock + 900_000));
  assert.deepEqual(result.map(fact => fact.progress.map(event => event.event_id)), [["evt-fixture-1"], ["evt-second"]]);
  const incomplete = ledger();
  commands.slice(0, 2).forEach(command => incomplete.accept(command));
  assert.throws(() => verifyProgressWaitEvidence(ledger(), commands.slice(0, 2), incomplete.events), /progress_wait_count/);
  assert.throws(() => incomplete.accept(begin("repeat", 410_010, progressIdentity)), /run_wait_already_observed/);
  const skipped = ledger();
  for (const [id, start, finish] of [["setup-a", 5, 200_000], ["setup-b", 200_010, 400_000]]) {
    skipped.accept({ op: "begin", id, kind: "maintenance", label: id, at: clock + start });
    skipped.accept(end(id, finish));
  }
  assert.throws(() => skipped.accept(second), /run_wait_send_order/);
  const incorrectInput = ledger();
  commands.slice(0, 2).forEach(command => incorrectInput.accept(command));
  secondSent.frame[4].text = "a different author input";
  assert.throws(() => incorrectInput.accept(second), /run_wait_input_mismatch/);
  secondSent.frame[4].text = "second author input";
  const root = ledger();
  commands.slice(0, 3).forEach(command => root.accept(command));
  assert.throws(() => root.check(clock + 900_000), /turn_total_timeout/);
  const forged = structuredClone(active.events);
  forged.at(-1).run_progress.progress[0].event_id = "evt-fixture-1";
  assert.throws(() => verifyProgressWaitEvidence(ledger(), commands, forged), /progress_wait_evidence_mismatch/);
  wire.push({ ...secondSent, at: iso(800_001), frame: [...secondSent.frame.slice(0,4),
    { ...secondSent.frame[4], turn_id: "unregistered-third" }] });
  assert.throws(() => verifyProgressWaitEvidence(ledger(), commands, active.events), /progress_wait_count/);
});

test("after an actual stop, late events cannot keep the acceptance wait alive", async () => {
  const { runProgressWindow } = await import("./live_run_wait.mjs");
  const wire=[sent,ack,milestone(1,20_000,{event_type:"awaiting_author"}),milestone(2,350_000)];
  const options={identity:progressIdentity,startedAt:clock+10,silenceMs:360_000,hardDeadline:clock+900_000};
  assert.deepEqual(runProgressWindow(wire,{...options,now:clock+360_000}).progress.map(p=>p.sequence),[1]);
  assert.throws(()=>runProgressWindow(wire,{...options,now:clock+380_000}),/turn_silence_timeout/);
});

test("R08 P6 redacted tool_calls chunks advance runProgressWindow without accepting progress or duplicate chunks", async () => {
  const { runProgressWindow } = await import("./live_run_wait.mjs");
  const toolChunk1 = {
    goal_version: 1,
    provider_lifecycle: "advancing",
    provider_event_type: "chunk",
    provider_call_ref: "pcall_eval_1",
    provider_run_ref: "prun_eval_1",
    output_type: "tool_calls",
    chunk_index: 1,
    chunk_content_length: 256,
    accumulated_content_length: 256,
  };
  const toolChunk2 = { ...toolChunk1, chunk_index: 2, accumulated_content_length: 512 };
  const wire = [
    sent,
    ack,
    milestone(1, 20_000, { event_type: "tool_started" }),
    milestone(2, 260_000, { event_type: "provider_progress", visibility: "developer", payload: toolChunk1 }),
    milestone(3, 265_000, { event_type: "provider_progress", visibility: "developer", payload: toolChunk1 }),
    milestone(4, 520_000, { event_type: "provider_progress", visibility: "developer", payload: toolChunk2 }),
  ];
  const options = { identity: progressIdentity, startedAt: clock + 10, silenceMs: 330_000, hardDeadline: clock + 900_000 };
  const fact = runProgressWindow(wire, { ...options, now: clock + 700_000 });
  assert.deepEqual(fact.progress.map((p) => p.sequence), [1, 2, 4]);
  assert.equal(fact.last_progress_at, clock + 520_000);
});

test("R08 P6 one call can advance separate text and tool argument counters without replaying the global chunk index", async () => {
  const { runProgressWindow } = await import("./live_run_wait.mjs");
  const p = { goal_version: 1, provider_event_type: "chunk", provider_call_ref: "mixed-call",
    provider_run_ref: "mixed-run", provider_lifecycle: "advancing" };
  const chunk = (sequence, ms, type, index, length, total) => milestone(sequence, ms, {
    event_type: "provider_progress", payload: { ...p, output_type: type, chunk_index: index,
      chunk_content_length: length, accumulated_content_length: total },
  });
  const wire = [sent, ack,
    chunk(1, 100_000, "text", 1, 1500, 1500),
    chunk(2, 350_000, "tool_calls", 2, 512, 512),
    chunk(3, 360_000, "text", 2, 200, 1700), // repeated global chunk index
    chunk(4, 600_000, "tool_calls", 3, 512, 1024),
    chunk(5, 610_000, "tool_calls", 4, 512, 1024), // repeated per-type cumulative length
  ];
  const options = {identity: progressIdentity, startedAt: clock+10,
    silenceMs: 330_000, hardDeadline: clock+900_000};
  const fact = runProgressWindow(wire, {...options, now: clock+820_000});
  assert.deepEqual(fact.progress.map(p => p.sequence), [1,2,4]);
  assert.equal(fact.last_progress_at, clock+600_000);
  assert.throws(() => runProgressWindow(wire, {...options, now: clock+900_000}), /turn_total_timeout/);
});

function frameBodyForTest() { return {run_id:RUN,workspace_id:"test",work_id:identity.workId,session_id:identity.sessionId}; }

test("成功必须独立具有同run业务结果与实际终态，running业务回复不能预测或阻挡完成", () => {
  const predicted = result({ agent_run: { run_id: RUN, parent_turn_ref: TURN, status: "completed" } });
  assert.equal(wireTerminal([predicted], identity), null);
  assert.equal(wireTerminal([state()], identity), null);
  assert.equal(wireTerminal([predicted, state("running")], identity), null);
  const delivered = result({ agent_run: { run_id: RUN, parent_turn_ref: TURN, status: "running" } });
  const terminal = wireTerminal([delivered, state()], identity);
  assert.equal(terminal.kind, "completed");
  assert.equal(terminal.status, "completed");
  assert.equal(terminal.body.agent_run.status, "running");
  assert.equal(terminal.record, delivered);
  assert.equal(terminal.run_body.status, "completed");
  assert.equal(terminal.results.length, 1);
  assert.equal(wireTerminal([state(), delivered], identity).kind, "completed");
  assert.equal(wireTerminal([delivered, received("agent_event", { run_ref: RUN, event_type: "run_completed" })], identity).kind, "completed");

  const latest = result({ turn_id: TURN + ":step:2" });
  assert.equal(wireTerminal([delivered, latest, state()], { ...identity, resultPosition: "last" }).record, latest);
});

test("缺作用域、错run/parent/topic/作品/会话和旧时间的结果不能借他处终态完成", () => {
  const wire = [result(), state()];
  for (const key of ["turnId", "runId", "topic", "workId", "sessionId"])
    assert.equal(wireTerminal(wire, { ...identity, [key]: "" }), null, key);
  for (const body of [
    { agent_run: { run_id: "foreign", parent_turn_ref: TURN, status: "completed" } },
    { agent_run: { run_id: RUN, parent_turn_ref: "foreign", status: "completed" } },
    { work_id: "foreign" }, { session_id: "foreign" },
  ]) assert.equal(wireTerminal([result(body), state()], identity), null);
  const foreignTopic = result();
  foreignTopic.frame[2] = "workspace:foreign";
  assert.equal(wireTerminal([foreignTopic, state()], identity), null);
  assert.equal(wireTerminal([result(), state("completed", { run_id: "foreign" })], identity), null);
  assert.equal(wireTerminal(wire, { ...identity, since: "2026-11-03T10:00:03.000Z" }), null);
});

test("离线DB终态仍要业务交付，在线必须等实际运行回包且新鲜running压住旧完成", () => {
  const delivered = result({ agent_run: { run_id: RUN, parent_turn_ref: TURN, status: "running" } });
  const offline = { ...identity, runRow: runRow() };
  assert.equal(wireTerminal([delivered], offline).kind, "completed");
  assert.equal(wireTerminal([], offline), null);
  assert.equal(wireTerminal([delivered], { ...offline, requireWireTerminal: true }), null);
  assert.equal(wireTerminal([delivered, state()], { ...offline, requireWireTerminal: true }).kind, "completed");
  assert.equal(wireTerminal([delivered, state()], { ...offline, runRow: runRow("running") }), null);
  for (const extra of [{ id: "foreign" }, { parent_turn_ref: "foreign" },
    { workspace_id: "foreign" }, { work_id: "foreign" }, { session_id: "foreign" }])
    assert.equal(wireTerminal([delivered], { ...offline, runRow: runRow("completed", extra) }), null);
});

test("回答后的版本门核实际DB与state.goal.version，不借旧版本或无版本event完成", () => {
  const resumed = { ...identity, runRow: runRow(), minimumGoalVersion: 2, requireWireTerminal: true };
  assert.equal(wireTerminal([result(), state("completed", { goal: { version: 1 } })], resumed), null);
  assert.equal(wireTerminal([result(), state("completed", { goal: null })], resumed), null);
  assert.equal(wireTerminal([result(), received("agent_event", { run_ref: RUN, event_type: "run_completed" })], resumed), null);
  assert.equal(wireTerminal([result(), state()], { ...resumed, runRow: runRow("completed", { goal_version: 1 }) }), null);
  assert.equal(wireTerminal([result(), state()], resumed).kind, "completed");
});

test("失败/停等只由实际运行事实分类，后续running不借旧停等推进", () => {
  const failed = wireTerminal([received("agent_event", { run_ref: RUN, event_type: "run_failed" })], identity);
  assert.equal(failed.kind, "failed");
  assert.deepEqual(failed.results, []);
  assert.equal(wireTerminal([state("awaiting_author")], identity).kind, "awaiting_author");
  assert.equal(wireTerminal([state("awaiting_author"), state("running")], identity), null);
  assert.equal(wireTerminal([], identity), null);
  assert.equal(dbTerminal({ status: "completed" }).kind, "completed");
  assert.equal(dbTerminal({ status: "failed" }).kind, "failed");
  assert.equal(dbTerminal({ status: "awaiting_author" }).kind, "awaiting_author");
  assert.equal(dbTerminal({ status: "running" }), null);
  assert.equal(dbTerminal(null), null);
});

test("classifyTurnBody 记录候选/停等/回复事实，不要求固定文本", () => {
  const body = classifyTurnBody(
    completedTurn({
      adoption_state: { pending: [{ artifact_id: "a1", artifact_type: "world_setting", adoption_status: "TENTATIVE" }] },
      available_actions: [{ action_type: "author_choice" }],
    }),
  );
  assert.equal(body.status, "conversational");
  assert.equal(body.run_id, RUN);
  assert.equal(body.pending_artifact_count, 1);
  assert.equal(body.needs_author_choice, true);
  assert.equal(body.assistant_text_present, true);
  assert.equal(body.assistant_text_length > 0, true);
  const awaiting = classifyTurnBody({ turn_id: TURN, status: "needs_confirmation" });
  assert.equal(awaiting.needs_confirmation, true);
});

test("summarizeModelBehavior 汇总真实调用/工具/候选/停等，未触发不伪造", () => {
  const behavior = summarizeModelBehavior({
    turnBody: completedTurn(),
    runStatus: "completed",
    llmRecords: [
      {
        provider_call_ref: "pcall_1",
        response: { body: { tool_calls: [], content: "了解。" } },
      },
      {
        provider_call_ref: "pcall_2",
        response: { body: { tool_calls: [{ id: "call_1", function: { name: "read_work_context", arguments: "{}" } }] } },
      },
    ],
  });
  assert.equal(behavior.schema, "b71-live-run/v1");
  assert.equal(behavior.provider_calls, 2);
  assert.equal(behavior.tool_call_count, 1);
  assert.deepEqual(behavior.tool_names, ["read_work_context"]);
  assert.equal(behavior.replay_only_tool_calls, 0);
  assert.equal(behavior.ask_author, false);
  assert.equal(behavior.pending_artifact_count, 0);
  const silent = summarizeModelBehavior({ turnBody: null, runStatus: "awaiting_author", llmRecords: [] });
  assert.equal(silent.ask_author, true);
  assert.equal(silent.provider_calls, 0);
});

test("notSignedSlices 按未触发事实列出 G2/G3/G4/G5/G6 与 I10", () => {
  const behavior = summarizeModelBehavior({ turnBody: completedTurn(), runStatus: "completed", llmRecords: [] });
  const slices = notSignedSlices(behavior);
  assert(slices.includes("G2_observation_roundtrip_not_triggered"));
  assert(slices.includes("G4_tentative_candidate_not_triggered"));
  assert(slices.includes("G5_author_boundary_not_triggered"));
  assert(slices.includes("I10_literary_quality_not_signed"));
  const candidate = summarizeModelBehavior({
    turnBody: completedTurn({
      adoption_state: { pending: [{ artifact_id: "a1", adoption_status: "TENTATIVE" }] },
    }),
    runStatus: "completed",
    llmRecords: [],
  });
  assert(!notSignedSlices(candidate).includes("G4_tentative_candidate_not_triggered"));
});

test("tool_call 事实源=实时响应：messages 回放不放大调用次数，缺响应时显式标 replay_only", () => {
  const call = { id: "call_1", function: { name: "read_chapter", arguments: "{}" } };
  const replayMessages = [
    { role: "user", content: "u" },
    { role: "assistant", content: "", tool_calls: [call] },
    { role: "tool", tool_call_id: "call_1", content: "观察" },
  ];
  const verified = summarizeModelBehavior({
    turnBody: null,
    runStatus: "completed",
    llmRecords: [
      { provider_call_ref: "pcall_1", response: { body: { tool_calls: [call] } }, request_body: { messages: [] } },
      { provider_call_ref: "pcall_2", response: { body: { tool_calls: [] } }, request_body: { messages: replayMessages } },
      { provider_call_ref: "pcall_3", response: { body: { tool_calls: [] } }, request_body: { messages: replayMessages } },
    ],
  });
  // 回放两次不产生新调用：真实调用数仍为 1，回放观测单独记录。
  assert.equal(verified.tool_call_count, 1);
  assert.equal(verified.replay_only_tool_calls, 0);
  assert.equal(verified.tool_call_replay_observations.call_1, 2);
  const replayOnly = summarizeModelBehavior({
    turnBody: null,
    runStatus: "completed",
    llmRecords: [
      { provider_call_ref: "pcall_2", response: { body: { tool_calls: [] } }, request_body: { messages: replayMessages } },
    ],
  });
  // 缺实时响应证据时不把回放当模型真实发起：tool_call_count=0 且显式标记。
  assert.equal(replayOnly.tool_call_count, 0);
  assert.equal(replayOnly.replay_only_tool_calls, 1);
});
