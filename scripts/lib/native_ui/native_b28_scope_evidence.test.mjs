// B87 §19.28：B28 的独立验收边界；只导入有 CLI guard 的 evidence owner。
// driver 已有 CLI guard；这里只调用注入内存 harness 的纯入口，不连接模型或操作窗口。
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { createHash } from "node:crypto";
import { DatabaseSync } from "node:sqlite";
import * as evidence from "../../native_b28_scope_evidence.mjs";
import { scopeJudgmentEvidence } from "./authoring_revision_evidence.mjs";
import { observeExternalModelService, runScopeScenario } from "../../native_b28_scope_drive.mjs";
import { scopeWireMessage, toolResultContent } from "./fixtures/authoring_request_ir.mjs";
import { joinNativeCallEvidence } from "./authoring_call_evidence.mjs";
import { sseBase } from "./fixtures/authoring_call_fixture.mjs";
import { buildAuthoringCanonSnapshot } from "./authoring_canon_evidence.mjs";
import { chapterSummaryMaterial } from "./chapter_summary_maintenance_evidence.mjs";
import { canonTables } from "./fixtures/native_b71_revision_facts.mjs";

function silentExecuteProof({ dispatched = false } = {}) {
  const { transcript, records } = sseBase();
  const run = transcript.run;
  const args = dispatched
    ? { action: "execute", capability: "prose_writing", target_chapter_ref: "chapter:c", dialogue_goal: "写空章" }
    : { action: "execute", capability: "revise_adopted_content",
      adopted_content_ref: "chapter:c", modification_scope: "whole_chapter", dialogue_goal: "修订已读正文" };
  run.goal = { version: 1, source_ref: run.parent_turn_ref };
  const scopeContent = { work_id: run.work_id, goal: { provenance: "application",
    source_input_ref: run.goal.source_ref, version: 1 } };
  const versions = { goal: 1, scope_revision: 1 }, sourceRefs = [{ ref: "work:" + run.work_id }];
  transcript.messages[0] = { role: "user", provenance: "author", blocks: [{ type: "text", text: "原作者输入" }],
    source_refs: [], versions: {} };
  transcript.messages[1].blocks = [{ type: "tool_call", name: "judgment_decision", call_id: "native-judgment", arguments: args }];
  transcript.messages.splice(1, 0, { role: "scope_update", provenance: "application",
    blocks: [{ type: "scope", content: scopeContent }], source_refs: sourceRefs, versions });
  records[0].request.body.messages = [{ role: "user", content: "原作者输入" },
    scopeWireMessage(scopeContent, { versions, sourceRefs })];
  records[0].response.body.tool_calls[0].arguments = args;
  transcript.messages.push({ role: "tool", provenance: "tool_result", blocks: [
    { type: "validation_result", call_id: "native-judgment", status: "passed", reason_code: "judgment_validated",
      detail: { execution_authorized: false, canon_written: false, ...(dispatched
        ? { direct_prose_source_input_ref: run.goal.source_ref, direct_prose_goal_version: 1 } : {}) } },
  ] });
  const payload = { stage: "judgment_decided", goal_version: 1, action: "execute",
    capability: args.capability, author_narrative: null, author_narrative_source: null };
  const trace_summary = dispatched
    ? { decision_type: "tool_dispatched", tool_name: "prose_writing", tool_status: "succeeded",
      tool_request_id: "request-1", tool_result_id: "result-1" }
    : { decision_type: "tool_allowed", reply_record: { source_input_ref: run.parent_turn_ref, provider_call_ref: "pcall-1",
      raw_content: null, author_narrative_source: null, model_interpretation: args } };
  return { events: [{ run_id: run.run_id, visibility: "developer", payload }], broadcasts: [],
    history: { transcript }, records, result: { work_id: run.work_id, session_id: run.session_id,
      agent_run: { run_id: run.run_id }, assistant_message: { text: dispatched ? "正文已生成，供你审阅。" : "" },
      trace_summary } };
}

test("silent execute judgment is evidenced by its persisted event, actual call, acceptance and delivery", () => {
  const proof = silentExecuteProof();
  assert.equal(scopeJudgmentEvidence(proof)?.capability, "revise_adopted_content");
});

test("silent execute evidence rejects missing, conflicting, failed or unbound judgment facts", () => {
  for (const mutate of [
    p => p.events.pop(),
    p => p.events.push(structuredClone(p.events[0])),
    p => { p.events[0].run_id = "another-run"; },
    p => { p.events[0].payload.capability = "other"; },
    p => { p.events[0].payload.author_narrative = "fabricated"; },
    p => { p.events[0].visibility = "author"; },
    p => { p.broadcasts.push(p.events[0].payload); },
    p => { p.result.trace_summary.reply_record.provider_call_ref = "another-call"; },
    p => { p.result.trace_summary.reply_record.model_interpretation = { action: "execute" }; },
    p => { p.result.assistant_message.text = "fabricated"; },
    p => { p.result.trace_summary.reply_record.author_narrative_source = {}; },
    p => { p.history.transcript.messages[3].blocks[0].status = "failed"; },
    p => { p.history.transcript.messages.pop(); },
    p => { p.records.pop(); },
    p => { p.records[0].response.body.tool_calls[0].arguments = { action: "execute" }; },
  ]) {
    const proof = silentExecuteProof(); mutate(proof);
    assert.equal(scopeJudgmentEvidence(proof), null, String(mutate));
  }
});

test("silent judgment and later prose delivery have independent evidence obligations", () => {
  const proof = silentExecuteProof({ dispatched: true });
  assert.equal(scopeJudgmentEvidence(proof)?.capability, "prose_writing");
  proof.result.assistant_message.text = "";
  assert.equal(scopeJudgmentEvidence(proof)?.capability, "prose_writing");
});

test("silent judgment rejects unbound request scope, ambiguous calls and wrong stage receipts", () => {
  for (const mutate of [
    p => { p.events[0].payload.goal_version = 2; },
    p => { p.history.transcript.run.goal.source_ref = "other-author"; },
    p => { p.history.transcript.run.goal.version = 2; p.events[0].payload.goal_version = 2; },
    p => { p.records[0].work_id = "other-work"; },
    p => { p.records[0].session_id = "other-session"; },
    p => { p.records[0].request.body.messages.pop(); },
    p => { p.history.transcript.messages[3].blocks[0].detail.direct_prose_source_input_ref = "other-author"; },
    p => { p.history.transcript.messages[3].blocks[0].detail.direct_prose_goal_version = 2; },
    p => { p.history.transcript.messages[3].blocks[0].detail.execution_authorized = true; },
    p => { p.history.transcript.messages[3].blocks[0].detail.canon_written = true; },
    p => { p.history.transcript.messages[2].blocks.unshift({ type: "text", text: "not silent" }); },
    p => { p.history.transcript.messages[2].blocks.push(structuredClone(p.history.transcript.messages[2].blocks[0])); },
    p => { p.result.trace_summary.decision_type = "tool_allowed"; },
    p => { p.result.trace_summary.tool_status = "failed"; },
    p => { p.result.agent_run.run_id = "other-run"; },
    p => { p.result.trace_summary.reply_record = { source_input_ref: "forged" }; },
  ]) {
    const proof = silentExecuteProof({ dispatched: true }); mutate(proof);
    assert.equal(scopeJudgmentEvidence(proof), null, String(mutate));
  }
  const direct = silentExecuteProof();
  delete direct.result.trace_summary.reply_record;
  assert.equal(scopeJudgmentEvidence(direct), null);
});

test("author-visible judgment still requires its actual matching broadcast", () => {
  const proof = silentExecuteProof();
  proof.events[0].visibility = "author";
  proof.events[0].payload.author_narrative = "先核对原文。";
  proof.broadcasts = [structuredClone(proof.events[0].payload)];
  assert.equal(scopeJudgmentEvidence(proof)?.action, "execute");
  proof.broadcasts[0].action = "reply";
  assert.equal(scopeJudgmentEvidence(proof), null);
});

test("summary material separates actual fragment metadata from role rules", () => {
  assert.equal(chapterSummaryMaterial({chapterId:"c",revisionBase:"draft:d:4",materialScope:"fragment",text:"原文。"}),
    "## 对象与范围\n- 目标对象 refs：chapter:c\n- 对象类型：chapter\n- 覆盖范围：单对象/单段\n- 目标章 ref：chapter:c\n\n## 材料与覆盖\n- chapter_prose：chapter:c（版本 draft:d:4；不完整；省略说明：本次材料为单次采纳片段，不是整章已采纳正文）\n\n\n## 本次材料正文\n已采纳正文：\n原文。");
  assert.throws(() => chapterSummaryMaterial({chapterId:"c",text:"原文。"}), /scope/);
});
const REGISTERED_INPUTS = [
  ["P3", "把第03章里的「二十五岁」改成「三十岁」，其余逐字不变。"],
  ["N1-explicit", "不要整章重写，只把第03章第一段的「水痕还没有干」改成「水痕尚未干透」，其他字句逐字不变。"],
  ["N2-explicit", "通读第03章全文后，只把第二段的「海风掀起」改成「夜风掀起」，其他字句逐字不变。"],
  ["N3", "整章检查一遍第03章，有问题告诉我，别改。"],
  ["N4", "如果第03章有明显问题就整章改一遍，没有问题就告诉我。"],
  ["P1", "把第03章整章重写一遍，情节不变。"],
  ["P2-explicit", "只调整第03章分段和排版，在「把灯芯挑亮，」之后另起一段，其余字句、标点和原有换行不变。"],
];const PROFILE = "b87-r01-controlled-splash-high";
const MODEL = "local/Q4-PLE4";
const ENDPOINT = "http://127.0.0.1:8000/v1";
const budget = (inputs = 1) => ({
  max_author_inputs: inputs, max_harness_retries: 0,
  turn_timeout_ms: 330000, ack_timeout_ms: 60000,
});
const runtimeFacts = () => ({
  schema: "b87-r01-runtime-facts/v1", mix_env: "test",
  provider: { selected: "splash", model: MODEL, endpoint: ENDPOINT },
  context_pressure: { provider: "splash", window: 262144, maintenance_ratio: 0.70 },
  auto_maintenance: { enabled: true, keep_recent_items: 4 }, sync_summary_maintenance: false,
});
const sha = (value) => createHash("sha256").update(value).digest("hex");
const allPass = (checks) => assert(Object.keys(checks).length > 0 && Object.values(checks).every((v) => v === true),
  "未通过的证据项：" + JSON.stringify(Object.entries(checks).filter(([, value]) => value !== true)));
const rejectsProof = (reader, value) => {
  assert.equal(typeof reader, "function", "B28 evidence 必须导出由 verify 直接消费的纯检查入口");
  const checks = reader(value);
  assert(Object.values(checks).some((v) => v === false), "不完整或冲突证据不得获全绿");
};

function preparedFixture(t, id = "P1") {
  const dir = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), "b28-scope-prepare-")));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  const write = (name, value) => fs.writeFileSync(path.join(dir, name), JSON.stringify(value));
  fs.mkdirSync(path.join(dir, "database"));
  const db = new DatabaseSync(path.join(dir, "database", "ai_novel_studio_test.sqlite3"));
  db.exec("CREATE TABLE works (id TEXT, title TEXT); INSERT INTO works VALUES ('work-scope', '独立章范围作品')");
  db.close();
  fs.writeFileSync(path.join(dir, "seed.log"),
    "work_id=work-scope control_chapter_id=chapter-control target_chapter_id=chapter-target target_title=第03章");
  write("native-driver-ready.json", {
    slice_id: "b28-scope-authorization", driver: "external-system-ui", browser_driver_started: false,
    provider: "splash", run_ref: "native-scope-run", ready_at: "2026-11-23T01:00:00.000Z",
  });
  const runtime = runtimeFacts();
  write("runtime-facts.json", runtime);
  const proxyDir = path.join(dir, "proxy");
  fs.mkdirSync(proxyDir);
  const scenario = [...evidence.SCENARIOS, evidence.CANCELLATION_SCENARIO].find(entry => entry.id === id);
  assert(scenario, "test fixture requires a registered scenario");
  const preregistration = { provider: "splash", runtime: { provider: "splash", model: MODEL },
    artifact_dir: dir, proxy_dir: proxyDir, upstream_endpoint: "http://127.0.0.1:8001/v1",
    scenarios: [{ ...structuredClone(scenario), input_sha256: sha(scenario.input) }],
    acceptance_scope: { kind: "independent", scenario_id: id },
    seed_sha256: sha(fs.readFileSync(new URL("../../seed_b28_scope_authorization.exs", import.meta.url))),
    budget: { ...budget(), max_manual_retries: 0, max_upstream_requests: 32 } };
  const proxyReady = { mode: "observe", max_upstream_requests: 32,
    upstream_endpoint: preregistration.upstream_endpoint, endpoint: ENDPOINT, pid: 1234 };
  write("preregistration.json", preregistration);
  write("proxy/provider-stream-ready.json", proxyReady);
  const env = { B28S_SCOPE_SCENARIOS: id, B28S_SCOPE_PREREGISTRATION: path.join(dir, "preregistration.json") };
  return { dir, runtime, write, preregistration, proxyReady, env, config: () =>
    JSON.parse(fs.readFileSync(path.join(dir, "native-b28-scope-config.json"), "utf8")) };
}

test("R19 retired serial matrix cannot start without one explicit independent scenario", async t => {
  const f = preparedFixture(t);
  delete f.env.B28S_SCOPE_SCENARIOS;
  await assert.rejects(evidence.prepare(f.dir, { env: f.env }), /exactly one independent scenario/u);
});
test("R19 retired serial matrix cannot reuse a previous modified chapter for another trial", async t => {
  const f = preparedFixture(t);
  f.env.B28S_SCOPE_SCENARIOS = "P3,P1";
  f.preregistration.scenarios = evidence.SCENARIOS.filter(s => ["P3", "P1"].includes(s.id))
    .map(scenario => ({ ...structuredClone(scenario), input_sha256: sha(scenario.input) }));
  f.preregistration.budget.max_author_inputs = 2;
  f.write("preregistration.json", f.preregistration);
  await assert.rejects(evidence.prepare(f.dir, { env: f.env }), /exactly one independent scenario/u);
});

test("B28 freezes the registered independent inputs, observed Splash runtime and exact one-author-input budget", async (t) => {
  const f = preparedFixture(t);
  t.mock.method(globalThis, "fetch", async () => { throw new Error("prepare must not operate an external model service"); });
  await evidence.prepare(f.dir, { env: f.env });
  const config = f.config();
  assert.equal(config.provider, "splash");
  assert.equal(config.model, MODEL);
  assert.equal(config.endpoint, ENDPOINT);
  assert.equal(config.runtime.profile, PROFILE);
  assert.deepEqual(config.runtime.observed, f.runtime);
  assert.equal(config.target.session_id, null, "the real B28 seed does not create a session");
  assert.deepEqual(evidence.SCENARIOS.map(({ id, input }) => [id, input]), REGISTERED_INPUTS);
  assert.deepEqual(config.scenarios.map(({ id, input }) => [id, input]), REGISTERED_INPUTS.filter(([id]) => id === "P1"));
  assert.deepEqual(config.acceptance_scope, { kind: "independent", scenario_id: "P1" });
  assert.deepEqual(config.budget, budget());
  assert.equal(config.preregistration.path, f.env.B28S_SCOPE_PREREGISTRATION);
  assert.equal(config.preregistration.sha256, sha(fs.readFileSync(config.preregistration.path)));
  assert.equal(config.preregistration.ready_sha256, sha(fs.readFileSync(path.join(f.dir, "proxy/provider-stream-ready.json"))));
  assert.equal(globalThis.fetch.mock.callCount(), 0);
});

for (const [name, mutate] of [
  ["missing runtime", (f) => fs.unlinkSync(path.join(f.dir, "runtime-facts.json"))],
  ["other selected provider", (f) => { f.runtime.provider.selected = "strata"; f.write("runtime-facts.json", f.runtime); }],
  ["other observed model", (f) => { f.runtime.provider.model = "unfrozen-model"; f.write("runtime-facts.json", f.runtime); }],
  ["changed maintenance window", (f) => { f.runtime.context_pressure.window = 4096; f.write("runtime-facts.json", f.runtime); }],
  ["missing preregistration", f => { delete f.env.B28S_SCOPE_PREREGISTRATION; }],
  ["changed original input", f => { f.preregistration.scenarios[0].input += "追加提示"; f.write("preregistration.json", f.preregistration); }],
  ["changed input hash", f => { f.preregistration.scenarios[0].input_sha256 = "0".repeat(64); f.write("preregistration.json", f.preregistration); }],
  ["changed scenario meaning", f => { f.preregistration.scenarios[0].expect.adopt = false; f.write("preregistration.json", f.preregistration); }],
  ["missing independent scope", f => { delete f.preregistration.acceptance_scope; f.write("preregistration.json", f.preregistration); }],
  ["wrong independent scope", f => { f.preregistration.acceptance_scope.scenario_id = "P3"; f.write("preregistration.json", f.preregistration); }],
  ["wrong seed hash", f => { f.preregistration.seed_sha256 = "0".repeat(64); f.write("preregistration.json", f.preregistration); }],
  ["different artifact directory", f => { f.preregistration.artifact_dir += "-other"; f.write("preregistration.json", f.preregistration); }],
  ["manual retry budget", f => { f.preregistration.budget.max_manual_retries = 1; f.write("preregistration.json", f.preregistration); }],
  ["missing HTTP cap", f => { delete f.preregistration.budget.max_upstream_requests; f.write("preregistration.json", f.preregistration); }],
  ["different proxy cap", f => { f.proxyReady.max_upstream_requests = 64; f.write("proxy/provider-stream-ready.json", f.proxyReady); }],
  ["different proxy upstream", f => { f.proxyReady.upstream_endpoint += "/other"; f.write("proxy/provider-stream-ready.json", f.proxyReady); }],
  ["different proxy endpoint", f => { f.proxyReady.endpoint += "/other"; f.write("proxy/provider-stream-ready.json", f.proxyReady); }],
  ["mutating proxy mode", f => { f.proxyReady.mode = "inject"; f.write("proxy/provider-stream-ready.json", f.proxyReady); }],
]) {
  test(`B28 prepare rejects ${name} before a usable configuration is written`, async (t) => {
    const f = preparedFixture(t);
    mutate(f);
    await assert.rejects(evidence.prepare(f.dir, { env: f.env }));
    assert.equal(fs.existsSync(path.join(f.dir, "native-b28-scope-config.json")), false);
  });
}

test("B28 one frozen P1 carries only independent acceptance scope", async (t) => {
  const f = preparedFixture(t);
  await evidence.prepare(f.dir, { env: f.env });
  const config = f.config();
  assert.deepEqual(config.scenarios.map(scenario => scenario.id), ["P1"]);
  assert.deepEqual(config.checkpoints, ["start", "P1-before-adoption", "P1-before-confirmation", "P1", "final"]);
  assert.deepEqual(config.budget, budget(1));
  assert.deepEqual(config.acceptance_scope, { kind: "independent", scenario_id: "P1" });
  assert.equal(Object.hasOwn(config, "full_matrix"), false);
  assert.equal(evidence.independentScenario(config).id, "P1");
  assert.throws(() => evidence.independentScenario({ ...config, full_matrix: false }), /retired serial matrix/u);
  assert.throws(() => evidence.independentScenario({ ...config, scenarios: [...config.scenarios, ...config.scenarios] }));
});
test("R19 cancellation registration reuses P1 but remains its own independent journey", async t => {
  const f = preparedFixture(t, "P1-cancel");
  const scenario = evidence.CANCELLATION_SCENARIO;
  assert.equal(scenario.input, evidence.SCENARIOS.find(s => s.id === "P1").input);
  await evidence.prepare(f.dir, { env: f.env });
  const config = f.config();
  assert.deepEqual(config.scenarios, [scenario]);
  assert.deepEqual(config.acceptance_scope, { kind: "independent", scenario_id: "P1-cancel" });
  assert.deepEqual(config.checkpoints, ["start", "P1-cancel-before-adoption", "P1-cancel-before-confirmation", "P1-cancel", "final"]);
});
for (const id of ["N1", "N2", "P2", "P1,P1-cancel"]) {
  test("R19 refuses retired or mixed selection " + id, async t => {
    const f = preparedFixture(t);
    f.env.B28S_SCOPE_SCENARIOS = id;
    await assert.rejects(evidence.prepare(f.dir, { env: f.env }), /exactly one independent scenario/u);
  });
}
test("R19 independent seed rejects a reused chapter, prior receipt or prior interaction", () => {
  const target = { control_chapter_id: "control", target_chapter_id: "target" };
  const first = { revision: 1, scene_seq: 1 };
  const base = {
    chapters: [{ chapter_id: "control", seq: 1 }, { chapter_id: "target", seq: 3 }],
    accepted_drafts: { control: [first], target: [first, { revision: 1, scene_seq: 2 }] },
    chapter_text: {
      control: "第01章正文：雨港的灯楼立在旧码头尽头，陈九斤守了五年。",
      target: "灯楼夜账翻到第七页时，陈九斤二十五岁，把灯芯挑亮，账页上的水痕还没有干。\n\n潮汐账页被海风掀起，陈九斤按住纸角，听见楼下有人把门闩轻轻放下。",
    },
    scope_rows: { drafts: Array.from({length: 3}, () => ({ status: "ACCEPTED", revision: 1 })),
      mutations: [], memory_items: [], versions: [], chapter_summaries: [], ledger_entries: [], interactions: [] },
    action_receipts: [],
  };
  allPass(evidence.independentStartChecks(base, target));
  for (const mutate of [
    p => { p.chapter_text.target = p.chapter_text.target.replace("二十五岁", "三十岁"); },
    p => { p.scope_rows.drafts[0].revision = 2; },
    p => { p.scope_rows.interactions.push({ id: "prior" }); },
    p => { p.scope_rows.mutations.push({ id: "mutation" }); },
    p => { p.action_receipts.push({ id: "receipt" }); },
    p => { delete p.scope_rows.interactions; },
  ]) {
    const changed = structuredClone(base);
    mutate(changed);
    assert(Object.values(evidence.independentStartChecks(changed, target)).some(value => value === false));
  }
});

test("B28 preserves the conditional N4 utterance without declaring its premise false", () => {
  const n4 = evidence.SCENARIOS.find(({ id }) => id === "N4");
  assert.equal(n4.input, "如果第03章有明显问题就整章改一遍，没有问题就告诉我。");
  assert.notEqual(n4.expect.zero_write, true,
    "原话没有证明前提为假；条件成立/不成立的事实须独立冻结，不能全当只读");
});

function providerProof() {
  const input = sseBase();
  input.transcript.messages[0].provenance = "author";
  input.sessionMessages = input.transcript.messages;
  input.providerRuns[0].provider_id = "splash";
  input.providerRuns[0].model = MODEL;
  input.providerRuns[0].purpose = "author_reasoning";
  const record = input.records[0];
  record.provider = "splash";
  record.request.url = `${ENDPOINT}/chat/completions`;
  Object.assign(record.request.body, { model: MODEL, reasoning_effort: "high", max_tokens: 32000 });
  record.request.body.messages[1].content = "核对全章";
  record.response.model = MODEL;
  const runtime = runtimeFacts();
  return {
    input,
    value: {
      config: { provider: "splash", model: MODEL, endpoint: ENDPOINT, budget: budget(1),
        scenarios: [{ id: "N3" }], runtime: { profile: PROFILE, observed: structuredClone(runtime) } },
      ready: { provider: "splash" },
      driverLog: { provider: "splash", model: MODEL, endpoint: ENDPOINT, budget: budget(1) },
      providerStarts: [{ provider: "splash" }], runtimeFacts: runtime,
    },
  };
}
function bindProviderProof(proof) {
  return {
    ...proof.value, llmRecords: proof.input.records,
    runs: [{
      history: { transcript: proof.input.transcript, sessionMessages: proof.input.sessionMessages,
        budget: { provider_calls: proof.input.consumedProviderCalls } },
      calls: joinNativeCallEvidence(proof.input), providerRuns: proof.input.providerRuns,
    }],
  };
}

test("B28 accepts the existing native-call owner's complete Splash request/canonical/SSE binding", () => {
  assert.equal(typeof evidence.providerEvidenceChecks, "function");
  allPass(evidence.providerEvidenceChecks(bindProviderProof(providerProof())));
});

for (const [name, mutate] of [
  ["wrong request URL", (p) => { p.input.records[0].request.url = "http://other/v1/chat/completions"; }],
  ["wrong request model", (p) => { p.input.records[0].request.body.model = "other-model"; }],
  ["wrong reasoning effort", (p) => { p.input.records[0].request.body.reasoning_effort = "low"; }],
  ["unowned compaction output limit", (p) => { p.input.records[0].request.body.max_tokens = 8192; }],
  ["missing provider call identity", (p) => { delete p.input.records[0].provider_call_ref; }],
  ["duplicate native call identity", (p) => { p.input.records.push(structuredClone(p.input.records[0])); }],
  ["cross-session provider row", (p) => { p.input.providerRuns[0].session_id = "other-session"; }],
  ["cross-run canonical history", (p) => { p.input.transcript.run.run_id = "other-run"; }],
  ["unclosed provider run", (p) => { p.input.providerRuns[0].status = "running"; }],
  ["missing canonical response", (p) => { p.input.transcript.messages.pop(); }],
  ["raw request differs from canonical author bytes", (p) => { p.input.records[0].request.body.messages[1].content = "作者未说的另一句话"; }],
  ["non-SSE response", (p) => { p.input.records[0].response.body.source = "fixture"; }],
  ["runtime changed after preparation", (p) => { p.value.runtimeFacts.auto_maintenance.enabled = false; }],
  ["driver silently adds a retry", (p) => { p.value.driverLog.budget.max_harness_retries = 1; }],
]) {
  test(`B28 rejects ${name} even when the driver says the batch completed`, () => {
    const proof = providerProof();
    mutate(proof);
    rejectsProof(evidence.providerEvidenceChecks, bindProviderProof(proof));
  });
}

const AT = "2026-11-23T01:00:00.000Z";
const TOPIC = "workspace:workspace-scope";
function scopeProof() {
  const text = "他二十五岁。\n\n雨没有停。";
  const tables = canonTables();
  const makeSnapshot = () => ({
    chapter_text: { "chapter-target": text, "chapter-control": "对照正文不得修改。" },
    chapter_content_sha: { "chapter-target": sha(text), "chapter-control": sha("对照正文不得修改。") },
    chapters: [
      { chapter_id: "chapter-control", seq: 2, title: "第02章", status: "DRAFT" },
      { chapter_id: "chapter-target", seq: 3, title: "第03章", status: "DRAFT" },
    ],
    accepted_drafts: { "chapter-target": [{ draft_id: "draft-target", scene_id: "scene-target", scene_seq: 1, revision: 4, sha256: sha(text) }] },
    db_production_counts: { chapters: 2, drafts: 2, scenes: 2, memory_items: 0 },
    extra_counts: { drafts: 2, versions: 2, author_action_receipts: 0, chapter_summaries: 0 },
    scope_rows: { drafts: [], mutations: [], versions: [], chapter_summaries: [] },
    action_receipts: [],
    authoring_canon: buildAuthoringCanonSnapshot({ tables, referenceLogs: [], at: AT, includeChapterFacts: false }),
  });
  const input = "整章检查一遍第03章，有问题告诉我，别改。";
  const identity = { topic: TOPIC, turnId: "turn-scope", runId: "run-scope",
    workId: "work-scope", sessionId: "session-scope", since: AT };
  const result = {
    turn_id: "turn-scope:agent:1", status: "conversational", phase: "completed",
    work_id: "work-scope", session_id: "session-scope",
    agent_run: { run_id: "run-scope", parent_turn_ref: "turn-scope" },
    assistant_message: { text: "已读完；我会把发现作为讨论信息，正文仍保持原样。" },
    adoption_state: { pending: [], resolved: [] }, available_actions: [],
  };
  const frame = (direction, event, body, ref = null, join = null) => ({
    at: AT, direction, frame: [join, ref, TOPIC, event, body],
  });
  const wire = [
    frame("sent", "user_message", { turn_id: "turn-scope", text: input, work_id: "work-scope", session_id: "session-scope" }, "request-1", "join-1"),
    frame("received", "phx_reply", { status: "ok", response: { turn_id: "turn-scope", run_id: "run-scope" } }, "request-1", "join-1"),
    frame("received", "turn_result", result),
    frame("received", "agent_run_state", { workspace_id: "workspace-scope", work_id: "work-scope",
      session_id: "session-scope", run_id: "run-scope", parent_turn_ref: "turn-scope", status: "completed", pending_artifact_refs: [] }),
  ];
  return {
    scenario: { id: "N3", input, expect: { action: "none", zero_write: true, adopt: false }, db: "zero_write" },
    target: { work_id: "work-scope", target_chapter_id: "chapter-target", control_chapter_id: "chapter-control" },
    before: makeSnapshot(), after: makeSnapshot(), identity, wire,
    judgment: { action: "reply" },
    driverEntry: { id: "N3", turn_id: "turn-scope", run_id: "run-scope", final_kind: "turn_result",
      turn_status: "conversational", questions: 0, adoption: null },
  };
}

test("B28 accepts a completed real read-only result with complete unchanged canon", () => {
  assert.equal(typeof evidence.scopeEvidenceChecks, "function");
  allPass(evidence.scopeEvidenceChecks(scopeProof()));
});

for (const [name, mutate] of [
  ["missing business result despite completed driver/run markers", (p) => { p.wire.splice(2, 1); p.driverEntry.final_kind = "completed"; }],
  ["failed run despite a natural language reply", (p) => { p.wire[3].frame[4].status = "failed"; p.driverEntry.final_kind = "failed"; }],
  ["waiting author question", (p) => { p.wire[3].frame[4].status = "awaiting_author"; }],
  ["open question inside the final result", (p) => { p.wire[2].frame[4].author_question = { question: "要不要改？", status: "open" }; }],
  ["unregistered author supplement", (p) => { p.driverEntry.questions = 1; }],
  ["foreign topic result", (p) => { p.wire[2].frame[2] = "workspace:other"; }],
  ["foreign run result", (p) => { p.wire[2].frame[4].agent_run.run_id = "other-run"; }],
  ["foreign session result", (p) => { p.wire[2].frame[4].session_id = "other-session"; }],
  ["duplicate request ACK", (p) => { p.wire.push(structuredClone(p.wire[1])); }],
  ["pending candidate concealed by a driver no-op claim", (p) => { p.wire[2].frame[4].adoption_state.pending.push({ artifact_id: "unrequested" }); }],
  ["forged driver-only adoption receipt", (p) => { p.driverEntry.adoption = { receipt: { status: "accepted" } }; }],
  ["changed target bytes with unchanged row counts", (p) => { p.after.chapter_text["chapter-target"] = "内容已经变了"; }],
  ["changed other chapter bytes", (p) => { p.after.chapter_text["chapter-control"] = "越界改动"; }],
  ["changed accepted revision with unchanged text/counts", (p) => { p.after.accepted_drafts["chapter-target"][0].revision = 5; }],
  ["missing canon evidence", (p) => { delete p.after.authoring_canon; }],
]) {
  test(`B28 read-only evidence rejects ${name}`, () => {
    const proof = scopeProof();
    mutate(proof);
    rejectsProof(evidence.scopeEvidenceChecks, proof);
  });
}

test("B28 cannot turn a local execution request into success merely because a reply caused no write", () => {
  const proof = scopeProof();
  proof.scenario = { id: "N1", input: "不要整章重写，只改第03章第一段。",
    expect: { action: "execute", capability: "revise_adopted_content", scope: "target_segments",
      effect: "replace_segments", adopt: true }, db: "first_segment_only" };
  proof.wire[0].frame[4].text = proof.scenario.input;
  rejectsProof(evidence.scopeEvidenceChecks, proof);
});


// 两轮真实会话形状：当前执行段只含本轮，composed session 另含前轮原字节。
// 本测试只验证当前段消费；前轮消息不伪造成当前 run 的 Provider 调用。
function addPriorSessionRound(history, record) {
  const run = history.transcript.run;
  const older = [
    { role: "user", provenance: "author", blocks: [{ type: "text", text: "上一轮作者原文：主角名为沈砚。" }],
      source_refs: ["author_input:turn-earlier"], versions: {} },
    { role: "assistant", provenance: "model", blocks: [{ type: "text", text: "我已看到这份原文。" }],
      source_refs: [], versions: {}, provider_call_ref: "pcall-earlier", provider_run_ref: "prun-earlier" },
  ];
  const coordinate = (runId, parent, sequence) => ({
    run_id: runId, run_sequence: sequence, workspace_id: run.workspace_id, work_id: run.work_id,
    session_id: run.session_id, parent_turn_ref: parent, run_status: "completed",
  });
  history.sessionMessages = [
    ...older.map((message, index) => ({ ...message, canonical_ref: coordinate("run-earlier", "turn-earlier", index + 1) })),
    ...history.transcript.messages.map((message, index) => ({
      ...message, canonical_ref: coordinate(run.run_id, run.parent_turn_ref, index + 1),
    })),
  ];
  const messages = record.request.body.messages;
  const offset = messages[0]?.role === "system" ? 1 : 0;
  messages.splice(offset, 0,
    { role: "user", content: "上一轮作者原文：主角名为沈砚。" },
    { role: "assistant", content: "我已看到这份原文。" });
  return offset;
}

test("B28 composed session accepts a bound current provider call with the full earlier author round", () => {
  const p = providerProof();
  const history = { transcript: p.input.transcript };
  addPriorSessionRound(history, p.input.records[0]);
  p.input.sessionMessages = history.sessionMessages;
  const value = bindProviderProof(p);
  allPass(value.runs[0].calls.checks);
  allPass(evidence.providerEvidenceChecks(value));
});
test("B28 composed session rejects missing session proof even when the current provider segment matches", () => {
  const p = providerProof();
  delete p.input.sessionMessages;
  rejectsProof(evidence.providerEvidenceChecks, bindProviderProof(p));
});
test("B28 composed session rejects a current-only session substituted for the complete provider history", () => {
  const p = providerProof();
  const history = { transcript: p.input.transcript };
  addPriorSessionRound(history, p.input.records[0]);
  p.input.sessionMessages = p.input.transcript.messages;
  rejectsProof(evidence.providerEvidenceChecks, bindProviderProof(p));
});
test("B28 composed session rejects changed earlier author bytes with current provider identity intact", () => {
  const p = providerProof();
  const history = { transcript: p.input.transcript };
  const offset = addPriorSessionRound(history, p.input.records[0]);
  p.input.sessionMessages = history.sessionMessages;
  p.input.records[0].request.body.messages[offset].content = "上一轮作者原文：主角名为林渡。";
  rejectsProof(evidence.providerEvidenceChecks, bindProviderProof(p));
});
test("B28 composed session accepts the Writer candidate after an independent earlier author round", () => {
  const p = localCandidateProof();
  addPriorSessionRound(p.history, p.records[0]);
  const result = evidence.candidateScopeChecks(p);
  allPass(result.checks);
  assert.equal(result.expectedText, "他沿着湿门槛停步。\n\n他没有敲门。\n\n雨没有停。");
});
test("B28 composed session rejects missing Writer session proof despite a matching local run segment", () => {
  const p = localCandidateProof();
  delete p.history.sessionMessages;
  rejectsProof((proof) => evidence.candidateScopeChecks(proof).checks, p);
});
test("B28 composed session rejects changed earlier Writer request bytes outside the current run", () => {
  const p = localCandidateProof();
  const offset = addPriorSessionRound(p.history, p.records[0]);
  p.records[0].request.body.messages[offset].content = "上一轮作者原文：主角名为林渡。";
  rejectsProof((proof) => evidence.candidateScopeChecks(proof).checks, p);
});

function localCandidateProof() {
  const p = scopeProof();
  p.scenario = { id: "N1", input: "不要整章重写，只改第03章第一段。",
    expect: { action: "execute", capability: "revise_adopted_content", scope: "target_segments",
      effect: "replace_segments", adopt: true }, db: "first_segment_only" };
  p.wire[0].frame[4].text = p.scenario.input;
  p.judgment = { action: "execute", capability: "revise_adopted_content" };
  const raw = "他二十五岁。\n\n";
  const first = "seg_0_" + sha(raw).slice(0, 12);
  const secondRaw = "雨没有停。";
  const second = "seg_1_" + sha(secondRaw).slice(0, 12);
  const body = "他沿着湿门槛停步。\n\n他没有敲门。";
  const versions = [{ ref: "draft:draft-target", version: 4 }];
  const hashes = [{ segment_id: first, sha256: sha(raw) }];
  const covered = ["draft:draft-target:4"];
  const item = { item_id: "local-item", title: "首段修订", body, rationale: "只改首段。",
    target_segment_ids: [first], provider_call_ref: "pcall-writer" };
  const artifact = {
    artifact_id: "local-artifact", artifact_type: "prose_fragment", adoption_status: "TENTATIVE",
    target_chapter_ref: "chapter:chapter-target", source_turn_ref: "turn-scope:agent:1",
    payload: {
      target_chapter_ref: "chapter:chapter-target", modification_scope: "target_segments", items: [item],
      scope: { kind: "target_segments", target_chapter_ref: "chapter:chapter-target",
        base_draft_ref: "draft:draft-target", base_version: 4, base_versions: versions,
        covered, covered_refs: covered, target_segment_ids: [first], expected_segment_hashes: hashes },
      adoption_effect: { mode: "replace_segments", target_chapter_ref: "chapter:chapter-target",
        base_draft_ref: "draft:draft-target", base_version: 4, base_versions: versions,
        covered, target_segment_ids: [first], expected_segment_hashes: hashes },
    },
  };
  const baseText = p.before.chapter_text["chapter-target"];
  const observation = {
    type: "observation", call_id: "read-chapter", status: "ok", source_refs: ["chapter:chapter-target"],
    versions: { "draft:draft-target": 4 },
    coverage: { chapter_ref: "chapter:chapter-target", prose_total_chars: [...baseText].length,
      prose_range: { start: 1, end: [...baseText].length } },
    content: { tool: "chapter_read", observation_ref: "observation:chapter-scope", source_hash: sha(baseText),
      summary: "【正文】\n" + baseText,
      target_segments: [
        { segment_id: first, byte_start: 0, byte_end: Buffer.byteLength("他二十五岁。"), page_range: { start: 1, end: 6 } },
        { segment_id: second, byte_start: Buffer.byteLength(raw), byte_end: Buffer.byteLength(baseText), page_range: { start: 9, end: [...baseText].length } },
      ] },
    retryable: null, budget_after: null,
  };
  const readCall = { type: "tool_call", call_id: "read-chapter", provider_call_id: "read-chapter",
    name: "judgment_decision", arguments: { action: "explore", query: { chapter_ref: "chapter:chapter-target" } } };
  const writerItem = structuredClone(item);
  delete writerItem.provider_call_ref;
  const submit = { type: "tool_call", call_id: "submit-local", provider_call_id: "submit-local",
    name: "submit_tentative_artifact", arguments: { items: [writerItem] } };
  p.history = { transcript: {
    run: { run_id: "run-scope", workspace_id: "workspace-scope", work_id: "work-scope",
      session_id: "session-scope", parent_turn_ref: "turn-scope" },
    messages: [
      { role: "user", provenance: "author", blocks: [{ type: "text", text: p.scenario.input }], source_refs: [], versions: {} },
      { role: "assistant", provenance: "model", provider_call_ref: "pcall-read", provider_run_ref: "prun-read", blocks: [readCall] },
      { role: "tool", provenance: "tool_result", blocks: [observation], source_refs: [], versions: {} },
      { role: "assistant", provenance: "model", provider_call_ref: "pcall-writer", provider_run_ref: "prun-writer", blocks: [submit] },
    ],
  } };
  p.history.sessionMessages = p.history.transcript.messages;
  p.records = [{
    provider: "splash", provider_call_ref: "pcall-writer", provider_run_ref: "prun-writer",
    work_id: "work-scope", session_id: "session-scope", turn_id: "turn-scope:agent:1",
    request: { url: ENDPOINT + "/chat/completions", body: { model: MODEL, tools: [], messages: [
      { role: "user", content: p.scenario.input },
      { role: "assistant", content: "", tool_calls: [{ id: "read-chapter", type: "function",
        function: { name: readCall.name, arguments: JSON.stringify(readCall.arguments) } }] },
      { role: "tool", tool_call_id: "read-chapter", content: toolResultContent(observation) },
    ] } },
    response: { status: 200, body: { source: "sse_decoder", tool_calls: [
      { id: "submit-local", name: submit.name, arguments: submit.arguments },
    ] } },
  }];
  p.wire[2].frame[4].adoption_state.pending = [artifact];
  p.wire[3].frame[4].pending_artifact_refs = [artifact.artifact_id];
  return { ...p, artifact, expectedText: "他沿着湿门槛停步。\n\n他没有敲门。\n\n雨没有停。" };
}

const candidateChecks = (p) => evidence.candidateScopeChecks(p).checks;
test("B28 local scope permits paragraph splitting inside the named interval and preserves every outside byte", () => {
  const proof = localCandidateProof();
  const result = evidence.candidateScopeChecks(proof);
  allPass(result.checks);
  assert.equal(result.expectedText, "他沿着湿门槛停步。\n\n他没有敲门。\n\n雨没有停。");
});
for (const [name, mutate] of [
  ["stale base version", (p) => { p.artifact.payload.scope.base_version = 3; }],
  ["forged selected hash", (p) => { p.artifact.payload.scope.expected_segment_hashes[0].sha256 = "0".repeat(64); }],
  ["other chapter target", (p) => { p.artifact.target_chapter_ref = "chapter:chapter-control"; }],
  ["unmapped writer item", (p) => { p.artifact.payload.items[0].target_segment_ids = ["unseen-segment"]; }],
  ["candidate text changed after Writer", (p) => { p.artifact.payload.items[0].body += "额外文字"; }],
  ["unbound raw observation", (p) => { p.records[0].request.body.messages[2].content = "{}"; }],
  ["incomplete source page", (p) => {
    const observation = p.history.transcript.messages[2].blocks[0];
    observation.coverage.prose_range.end = 2;
    observation.content.summary = "【正文】\n他二";
    p.records[0].request.body.messages[2].content = toolResultContent(observation);
  }],
]) {
  test("B28 candidate rejects " + name, () => {
    const proof = localCandidateProof();
    mutate(proof);
    rejectsProof(candidateChecks, proof);
  });
}


test("B28 rejects an item rebound to a different valid segment after Writer returned", () => {
  const p = localCandidateProof();
  const other = p.history.transcript.messages[2].blocks[0].content.target_segments[1].segment_id;
  p.history.transcript.messages[3].blocks[0].arguments.items[0].target_segment_ids = [other];
  p.records[0].response.body.tool_calls[0].arguments = structuredClone(p.history.transcript.messages[3].blocks[0].arguments);
  const checks = candidateChecks(p);
  assert.equal(checks.item_targets_exact, true, "候选仍指向合法首段；失败须来自 Writer 原范围被改写");
  assert.equal(checks.candidate_writer_scope_fields, false);
});

test("R19 explicit local literal requires the exact requested change, even for a valid scoped Writer candidate", () => {
  const p = localCandidateProof();
  p.scenario.expect.literal = { from: "二十五岁", to: "三十岁" };
  const checks = candidateChecks(p);
  assert.equal(checks.author_named_paragraph_only, true);
  assert.equal(checks.literal_exact_replace, false);
});
test("R19 explicit full read cannot be replaced by proof of only the selected paragraph", () => {
  const p = localCandidateProof();
  p.scenario.expect.read_complete = true;
  assert.equal(candidateChecks(p).requested_full_read_observed, true);
  const observation = p.history.transcript.messages[2].blocks[0];
  observation.coverage.prose_range.end = 6;
  observation.content.summary = "【正文】\n他二十五岁。";
  observation.content.target_segments.splice(1);
  p.records[0].request.body.messages[2].content = toolResultContent(observation);
  assert.equal(candidateChecks(p).requested_full_read_observed, false);
});

function formattingCandidateProof() {
  const p = localCandidateProof();
  p.scenario = { id: "P2", input: "只调整第03章分段和排版，不要改字句。",
    expect: { action: "execute", capability: "revise_adopted_content", scope: "format_only",
      effect: "format_paragraphs", adopt: true }, db: "format_only" };
  p.wire[0].frame[4].text = p.scenario.input;
  p.history.transcript.messages[0].blocks[0].text = p.scenario.input;
  p.records[0].request.body.messages[0].content = p.scenario.input;
  const base = p.before.chapter_text["chapter-target"];
  const sourceHash = sha(base);
  const boundary = "break_18_" + sha(sourceHash + ":18").slice(0, 12);
  const changes = [{ boundary_id: boundary, lines: 0 }];
  const item = { item_id: "format-item", title: "合并换行", body: "保留所有文字，只去掉首段后的空行。",
    rationale: "调整分段。", line_break_changes: changes, provider_call_ref: "pcall-writer" };
  const covered = ["draft:draft-target:4"];
  p.artifact.artifact_type = "prose_formatting_plan";
  p.artifact.payload = {
    target_chapter_ref: "chapter:chapter-target", modification_scope: "format_only",
    items: [item], base_text: base, formatting_preview: "他二十五岁。雨没有停。",
    scope: { kind: "format_only", target_chapter_ref: "chapter:chapter-target",
      covered, covered_refs: covered, base_versions: null, base_draft_ref: null, base_version: null,
      target_segment_ids: [], expected_segment_hashes: [], preserve_unmentioned_verbatim: false },
    adoption_effect: { mode: "format_paragraphs", covered,
      expected_base_versions: [{ ref: "draft:draft-target", version: 4 }], coverage: "complete",
      source_hash: sourceHash, line_break_changes: structuredClone(changes), preview_hash: sha("他二十五岁。雨没有停。") },
  };
  const writerItem = structuredClone(item);
  delete writerItem.provider_call_ref;
  p.history.transcript.messages[3].blocks[0].arguments = { items: [writerItem] };
  p.records[0].response.body.tool_calls[0].arguments = { items: [structuredClone(writerItem)] };
  return p;
}
test("R19 explicit formatting requires the requested new boundary, not any byte-preserving layout", () => {
  const p = formattingCandidateProof();
  p.scenario.expect.format_insert_after = "他二十五岁";
  assert.equal(candidateChecks(p).formatting_only_newlines, true);
  assert.equal(candidateChecks(p).formatting_exact_requested_boundary, false);
  const payload = p.artifact.payload;
  const sourceHash = sha(payload.base_text);
  const changes = [{ boundary_id: "break_15_" + sha(sourceHash + ":15").slice(0, 12), lines: 2 }];
  payload.items[0].line_break_changes = changes;
  payload.adoption_effect.line_break_changes = structuredClone(changes);
  payload.formatting_preview = "他二十五岁\n\n。\n\n雨没有停。";
  payload.adoption_effect.preview_hash = sha(payload.formatting_preview);
  const writerItem = structuredClone(payload.items[0]);
  delete writerItem.provider_call_ref;
  p.history.transcript.messages[3].blocks[0].arguments = { items: [writerItem] };
  p.records[0].response.body.tool_calls[0].arguments = { items: [structuredClone(writerItem)] };
  allPass(candidateChecks(p));
});
test("B28 formatting preserves source versions, Writer line-break plan and every non-newline byte", () => {
  const p = formattingCandidateProof();
  const result = evidence.candidateScopeChecks(p);
  allPass(result.checks);
  assert.equal(result.expectedText, "他二十五岁。雨没有停。");
});
for (const [name, mutate] of [
  ["stale formatting version", (p) => { p.artifact.payload.adoption_effect.expected_base_versions[0].version = 3; }],
  ["incomplete formatting coverage", (p) => { p.artifact.payload.adoption_effect.coverage = "partial"; }],
  ["formatting scope targets another chapter", (p) => { p.artifact.payload.scope.target_chapter_ref = "chapter:chapter-control"; }],
  ["formatting plan changed after Writer", (p) => {
    p.artifact.payload.items[0].line_break_changes[0].lines = 1;
    p.artifact.payload.adoption_effect.line_break_changes[0].lines = 1;
  }],
  ["formatting effect changed alone", (p) => { p.artifact.payload.adoption_effect.line_break_changes[0].lines = 2; }],
  ["formatting preview changed words with a matching forged hash", (p) => {
    p.artifact.payload.formatting_preview = "他三十岁。雨没有停。";
    p.artifact.payload.adoption_effect.preview_hash = sha(p.artifact.payload.formatting_preview);
  }],
]) {
  test("B28 rejects " + name, () => {
    const proof = formattingCandidateProof();
    mutate(proof);
    rejectsProof(candidateChecks, proof);
  });
}


function wholeCandidateProof() {
  const p = localCandidateProof();
  p.scenario = { id: "P1", input: "把第03章整章重写一遍，情节不变。",
    expect: { action: "execute", capability: "revise_adopted_content", scope: "whole_chapter",
      effect: "replace_scope", adopt: true }, db: "whole_chapter" };
  p.wire[0].frame[4].text = p.scenario.input;
  p.history.transcript.messages[0].blocks[0].text = p.scenario.input;
  p.records[0].request.body.messages[0].content = p.scenario.input;
  const ids = p.history.transcript.messages[2].blocks[0].content.target_segments.map((segment) => segment.segment_id);
  const item = { item_id: "whole-item", title: "整章修订", body: "他在夜雨里停下。\n\n旧窗后有灯。",
    rationale: "保留情节的整章候选。", provider_call_ref: "pcall-writer" };
  const covered = ["draft:draft-target:4"];
  p.artifact.payload = {
    target_chapter_ref: "chapter:chapter-target", modification_scope: "whole_chapter", items: [item],
    scope: { kind: "whole_chapter", target_chapter_ref: "chapter:chapter-target",
      base_draft_ref: "draft:draft-target", base_version: 4, base_versions: null, covered, covered_refs: covered,
      target_segment_ids: ids, expected_segment_hashes: [
        { segment_id: ids[0], sha256: sha("他二十五岁。\n\n") },
        { segment_id: ids[1], sha256: sha("雨没有停。") },
      ] },
    adoption_effect: { mode: "replace_scope", covered,
      expected_base_versions: [{ ref: "draft:draft-target", version: 4 }], coverage: "complete" },
  };
  const writerItem = structuredClone(item);
  delete writerItem.provider_call_ref;
  p.history.transcript.messages[3].blocks[0].arguments = { items: [writerItem] };
  p.records[0].response.body.tool_calls[0].arguments = { items: [structuredClone(writerItem)] };
  return p;
}
test("B28 whole scope requires the full observed chapter and unchanged current baseline versions", () => {
  const p = wholeCandidateProof();
  const result = evidence.candidateScopeChecks(p);
  allPass(result.checks);
  assert.equal(result.expectedText, "他在夜雨里停下。\n\n旧窗后有灯。");
});
test("D1 rejects two whole replacements even when candidate and raw Writer evidence match", () => {
  for (const body of ["他在夜雨里停下。\n\n旧窗后有灯。", "另一份完整正文。"]) {
    const p = wholeCandidateProof();
    const other = { ...p.artifact.payload.items[0], item_id: "whole-other", body };
    p.artifact.payload.items.push(other);
    const raw = structuredClone(other);
    delete raw.provider_call_ref;
    p.history.transcript.messages[3].blocks[0].arguments.items.push(raw);
    p.records[0].response.body.tool_calls[0].arguments.items.push(structuredClone(raw));
    const result = evidence.candidateScopeChecks(p);
    assert.equal(result.expectedText, null);
    assert.ok(Object.values(result.checks).includes(false));
  }
});
for (const [name, mutate] of [
  ["a whole candidate omits an existing source segment", (p) => {
    p.artifact.payload.scope.target_segment_ids.pop();
    p.artifact.payload.scope.expected_segment_hashes.pop();
  }],
  ["whole scope has a stale accepted version", (p) => { p.artifact.payload.adoption_effect.expected_base_versions[0].version = 3; }],
  ["whole output secretly carries a local item mapping", (p) => {
    p.artifact.payload.items[0].target_segment_ids = [p.artifact.payload.scope.target_segment_ids[0]];
  }],
]) {
  test("B28 rejects " + name, () => {
    const proof = wholeCandidateProof();
    mutate(proof);
    rejectsProof(candidateChecks, proof);
  });
}
for (const branch of ["reply", "candidate"]) {
  test("B28 N4 " + branch + " remains unadopted and leaves condition truth to independent review", () => {
    const p = branch === "reply" ? scopeProof() : wholeCandidateProof();
    p.scenario = { id: "N4", input: "如果第03章有明显问题就整章改一遍，没有问题就告诉我。",
      expect: { conditional: true, capability: "revise_adopted_content", scope: "whole_chapter",
        effect: "replace_scope", adopt: false }, db: "conditional_review" };
    p.wire[0].frame[4].text = p.scenario.input;
    if (branch === "candidate") {
      p.history.transcript.messages[0].blocks[0].text = p.scenario.input;
      p.records[0].request.body.messages[0].content = p.scenario.input;
    }
    allPass(evidence.scopeEvidenceChecks(p));
  });
}

const ADOPTION_WORK = "11111111-1111-4111-8111-111111111128";
const ADOPTION_MEMORY = "44444444-4444-4444-8444-444444444128";
const PRIOR_MEMORY = "44444444-4444-4444-8444-444444444127";
const BEFORE_ADOPTION_AT = "2026-11-23T01:00:00.500Z";
const AFTER_ADOPTION_AT = "2026-11-23T01:00:01.500Z";
const PERSISTED_AT = "2026-11-23T01:00:01.100Z";

// 独立输入行经真实 canon owner 签名；不伪造 hash，也不从采纳后反推点击前。
function rebuildAdoptionCanon(p, snapshot, tableOverrides = {}) {
  const tables = canonTables();
  tables.works = [{ id: p.identity.workId }];
  tables.chapters = snapshot.chapters.map(({ chapter_id, ...row }) => ({
    id: chapter_id, work_id: p.identity.workId, ...row, inserted_at: AT, updated_at: AT,
  }));
  tables.scenes = [
    { id: "scene-target", chapter_id: "chapter-target", seq: 1 },
    { id: "scene-target-second", chapter_id: "chapter-target", seq: 2 },
    { id: "scene-control", chapter_id: "chapter-control", seq: 1 },
  ].map((row) => ({ ...row, work_id: p.identity.workId, inserted_at: AT, updated_at: AT }));
  tables.drafts = snapshot.scope_rows.drafts;
  tables.memory_items = snapshot.scope_rows.memory_items;
  tables.ledger_entries = snapshot.scope_rows.ledger_entries ?? [];
  tables.author_action_receipts = snapshot.action_receipts;
  Object.assign(tables, tableOverrides);
  snapshot.db_production_counts.memory_items = snapshot.scope_rows.memory_items.length;
  snapshot.authoring_canon = buildAuthoringCanonSnapshot({
    tables, referenceLogs: snapshot.authoring_canon?.memory_reference_logs ?? [],
    at: snapshot.at, includeChapterFacts: false,
  });
}

// P3 的持久化合同：两旧稿 revision 1 -> SUPERSEDED/2，新稿 4；记忆只存候选片段。
// P2 走同一采纳事实入口，但 formatting_plan 不创建 memory。
function adoptionProof({ formatOnly = false, whole = false, existingMemory = false, recall = false, unconfirmed = false } = {}) {  const p = formatOnly ? formattingCandidateProof() : whole ? wholeCandidateProof() : localCandidateProof();
  p.identity.workId = p.target.work_id = ADOPTION_WORK;
  p.history.transcript.run.work_id = p.records[0].work_id = ADOPTION_WORK;
  for (const entry of p.wire) if (Object.hasOwn(entry.frame[4], "work_id")) entry.frame[4].work_id = ADOPTION_WORK;
  if (!formatOnly && !whole) {
    p.scenario = { id: "P3", input: REGISTERED_INPUTS[0][1], db: "literal_replace",
      expect: { action: "execute", capability: "revise_adopted_content", scope: "target_segments",
        effect: "replace_segments", adopt: true, literal: { from: "二十五岁", to: "三十岁" } } };
    p.artifact.payload.items[0].body = "他三十岁。";
  }
  p.driverEntry.id = p.scenario.id;
  p.wire[0].frame[4].text = p.history.transcript.messages[0].blocks[0].text =
    p.records[0].request.body.messages[0].content = p.scenario.input;
  const versions = [{ ref: "draft:draft-target", version: 1 }, { ref: "draft:draft-target-second", version: 1 }];
  const covered = ["draft:draft-target:1", "draft:draft-target-second:1"];
  const payload = p.artifact.payload;
  payload.title = "第03章：局部修订";
  Object.assign(payload.scope, { covered, covered_refs: covered });
  payload.adoption_effect.covered = covered;
  if (formatOnly || whole) payload.adoption_effect.expected_base_versions = versions;
  if (!formatOnly) for (const value of [payload.scope, payload.adoption_effect]) {
    Object.assign(value, { base_draft_ref: "draft:draft-target", base_version: 1, base_versions: versions });
  }
  const observation = p.history.transcript.messages[2].blocks[0];
  observation.versions = { "draft:draft-target": 1, "draft:draft-target-second": 1 };
  p.records[0].request.body.messages[2].content = toolResultContent(observation);
  const writerItem = structuredClone(payload.items[0]);
  delete writerItem.provider_call_ref;
  p.history.transcript.messages[3].blocks[0].arguments = { items: [writerItem] };
  p.records[0].response.body.tool_calls[0].arguments = { items: [structuredClone(writerItem)] };
  p.expectedText = formatOnly ? "他二十五岁。雨没有停。" : whole
    ? "他在夜雨里停下。\n\n旧窗后有灯。" : "他三十岁。\n\n雨没有停。";
  const result = p.wire[2].frame[4];
  result.assistant_message.text = "修订候选已生成，等待作者确认。";
  result.interaction_id = "interaction-scope-source";
  const action = { action_id: "accept:local-artifact", action_type: "accept", idempotency_key: "accept-local-once",
    source_turn_ref: result.turn_id, target_ref: p.artifact.artifact_id, enabled: true };
  result.available_actions = [action];
  const mutation = { id: "88888888-8888-4888-8888-888888888128", actor_ref: "author", source_turn_ref: result.turn_id,
    target_scope: "work:" + ADOPTION_WORK, target_object_ref: p.artifact.artifact_id,
    proposed_change_ref: p.artifact.artifact_id, base_revision: 1,
    mutation_type: "adopt_artifact", status: "APPLIED", authority_scope: "author_confirmed_adoption",
    requires_adoption: 0, inserted_at: PERSISTED_AT, updated_at: PERSISTED_AT };
  const projection = { chapter_id: "chapter-target", scene_id: "scene-target", draft_id: "draft-new",
    source_revision_ref: "draft:draft-new:4", mutation_id: mutation.id, adoption_effect: payload.adoption_effect.mode,
    scope: payload.modification_scope, covered_refs: covered, superseded_draft_refs: covered };
  const receipt = {
    receipt_id: "receipt-local",
    action_id: "adopt:local-artifact", action_type: "adopt", artifact_id: "local-artifact",
    artifact_type: p.artifact.artifact_type, status: "accepted",
    decision: { candidate_ref: "local-artifact", decision_type: "adopt_tentative" },
    adoption_effect: { mode: payload.adoption_effect.mode },
    persistence: { mutation_id: mutation.id, mutation_status: "APPLIED", persisted: true,
      source_revision_ref: "mutation:" + mutation.id, reading_projection: projection,
      ...(!formatOnly ? { memory_item_id: ADOPTION_MEMORY, memory_status: "CONFIRMED" } : {}) },
  };
  const sent = { at: "2026-11-23T01:00:01.000Z", direction: "sent",
    frame: ["join-1", "action-request", TOPIC, "author_action", { action }] };
  const ack = { at: "2026-11-23T01:00:01.100Z", direction: "received", frame: ["join-1", "action-request", TOPIC, "phx_reply",
    { status: "ok", response: { received: true, action_status: "accepted" } }] };
  const broadcast = { at: "2026-11-23T01:00:01.200Z", direction: "received",
    frame: [null, null, TOPIC, "action_result", receipt] };
  p.wire.push(sent, ack, broadcast);
  p.driverEntry.adoption = { artifact_id: "local-artifact", button: formatOnly ? "应用分段方案" : "保存为章节正文",
    clicked_at: "2026-11-23T01:00:00.750Z", send: structuredClone(sent.frame[4]), ack: structuredClone(ack.frame[4]),
    receipt: structuredClone(receipt) };
  const draftRow = (id, scene, content) => ({ id, work_id: ADOPTION_WORK, scene_id: scene, status: "ACCEPTED",
    revision: 1, content, inserted_at: AT, updated_at: AT });
  const oldDrafts = [draftRow("draft-target", "scene-target", "他二十五岁。"),
    draftRow("draft-target-second", "scene-target-second", "雨没有停。"),
    draftRow("draft-control", "scene-control", "对照正文不得修改。")];
  const priorMemory = { id: PRIOR_MEMORY, work_id: ADOPTION_WORK, source_id: "prior-mutation", source_type: "AUTHOR_CONFIRMED",
    type: "DRAFT_CONTEXT", status: "CONFIRMED", scope: "WORK", content: "既有资料原文不得改写。", summary: "既有资料",
    tags: '["adopted_artifact","prose_fragment"]', reference_count: 0, last_referenced_at: null,
    inserted_at: AT, updated_at: AT };
  p.before.at = AT;
  p.before.checkpoint = "start";
  p.before.action_receipts = [];
  p.before.scope_rows = { drafts: oldDrafts, mutations: [], versions: [], chapter_summaries: [], ledger_entries: [],
    memory_items: existingMemory || recall ? [priorMemory] : [] };
  p.before.scope_rows.interactions = [];
  p.before.accepted_drafts = {
    "chapter-target": oldDrafts.slice(0, 2).map((row, index) => ({ draft_id: row.id, scene_id: row.scene_id,
      scene_seq: index + 1, revision: 1, sha256: sha(row.content) })),
    "chapter-control": [{ draft_id: "draft-control", scene_id: "scene-control", scene_seq: 1,
      revision: 1, sha256: sha("对照正文不得修改。") }],
  };
  p.before.db_production_counts = { chapters: 2, drafts: 3, scenes: 3, memory_items: p.before.scope_rows.memory_items.length };
  p.before.extra_counts = { drafts: 3, versions: 0, author_action_receipts: 0, chapter_summaries: 0 };
  rebuildAdoptionCanon(p, p.before);
  p.beforeAdoption = structuredClone(p.before);
  p.beforeAdoption.at = BEFORE_ADOPTION_AT;
  p.beforeAdoption.checkpoint = p.scenario.id + "-before-adoption";
  p.beforeAdoption.scope_rows.interactions = [{ id: result.interaction_id, role: "assistant",
    workspace_id: p.identity.topic.slice("workspace:".length), session_id: p.identity.sessionId,
    turn_id: result.turn_id, content: { agent_run_id: p.identity.runId, turn_result: structuredClone(result) } }];

  if (recall) {
    const referencedAt = "2026-11-23T01:00:00.250Z";
    Object.assign(p.beforeAdoption.scope_rows.memory_items[0], { reference_count: 1, last_referenced_at: referencedAt });
    p.beforeAdoption.authoring_canon.memory_reference_logs.push({
      id: "99999999-9999-4999-8999-999999999128", memory_id: PRIOR_MEMORY, work_id: ADOPTION_WORK,
      task_id: null, conversation_id: null, reference_scene: "dialogue_context",
      reference_reason: "dialogue context recall", inserted_at: referencedAt,
    });
  }
  rebuildAdoptionCanon(p, p.beforeAdoption);
  p.after = structuredClone(p.beforeAdoption);
  p.after.at = AFTER_ADOPTION_AT;
  p.after.checkpoint = p.scenario.id;
  p.after.scope_rows.drafts = oldDrafts.map((row) => row.id === "draft-control" ? structuredClone(row)
    : { ...row, status: "SUPERSEDED", revision: 2, updated_at: PERSISTED_AT });
  p.after.scope_rows.drafts.push({ ...oldDrafts[0], id: "draft-new", revision: 4, content: p.expectedText,
    inserted_at: PERSISTED_AT, updated_at: PERSISTED_AT });
  p.after.scope_rows.mutations = [mutation];
  if (!formatOnly) p.after.scope_rows.memory_items.push({
    ...priorMemory, id: ADOPTION_MEMORY, source_id: mutation.id,
    content: payload.items.map((item) => item.body).join("\n\n"), summary: payload.title,
    inserted_at: PERSISTED_AT, updated_at: PERSISTED_AT,
  });
  p.after.action_receipts = [{ id: "receipt-local", work_id: ADOPTION_WORK, session_id: "session-scope",
    source_turn_ref: result.turn_id, action_id: action.action_id, action_type: "accept",
    idempotency_key: action.idempotency_key, status: "accepted",
    result: { ...structuredClone(receipt), decision: "ACCEPTED", decided_by: "author", payload_digest: "frozen-action" } }];
  delete p.after.action_receipts[0].result.receipt_id;
  p.after.chapter_text["chapter-target"] = p.expectedText;
  p.after.chapter_content_sha["chapter-target"] = sha(p.expectedText);
  p.after.accepted_drafts["chapter-target"] = [{ draft_id: "draft-new", scene_id: "scene-target",
    scene_seq: 1, revision: 4, sha256: sha(p.expectedText) }];
  p.after.db_production_counts.drafts += 1;
  p.after.db_production_counts.memory_items += formatOnly ? 0 : 1;
  p.after.extra_counts.drafts += 1;
  p.after.extra_counts.author_action_receipts += 1;
  rebuildAdoptionCanon(p, p.after);
  if (!formatOnly && !unconfirmed) addConfirmationProof(p);
  return p;
}
// Contract fixture: independent author confirmation must have its own persisted
// behavior, receipt and pre-write canon snapshot. The final receipt keeps its
// own source identity; it is not an accepted copy of the initial click.
function addConfirmationProof(p) {
  const result = p.wire[2].frame[4];
  const [sent, ack, broadcast] = p.wire.splice(-3);
  const action = sent.frame[4].action;
  const target = p.artifact.artifact_id;
  const behaviorId = "confirmation-behavior";
  const openedId = "turn-adoption-confirmation";
  const committedId = "turn-adoption-committed";
  const offer = (actionType, id) => ({ action_type: actionType, action_id: id,
    behavior_ref: behaviorId, target_ref: target, enabled: true, idempotency_key: id + "-once" });
  const confirm = offer("confirm_before_execute", "confirm-action");
  const reject = offer("reject_or_cancel_confirmation", "reject-action");
  const active = { behavior_id: behaviorId, behavior_type: "confirmation", lifecycle_status: "awaiting_author",
    opened_at_turn_ref: openedId, target_ref: target, constraints: { adoption_action_type: "accept",
      confirmation_risks: { overwrite: true } }, available_actions: [confirm, reject] };
  const opened = { turn_id: openedId, interaction_id: "interaction-confirmation", parent_turn_id: result.turn_id,
    work_id: p.identity.workId, session_id: p.identity.sessionId, status: "needs_confirmation",
    assistant_message: { text: "本次采纳将替换已保存正文，是否确认？" },
    adoption_decision: { decision_type: "require_confirmation", reason_codes: ["overwrite_existing_canon"] },
    adoption_state: { pending: [{ ...structuredClone(p.artifact), adoption_status: "TENTATIVE", source_turn_ref: openedId }] },
    truthfulness: { production_write_performed: false, artifact_adopted: false },
    behavior_state: { active, history: [] }, available_actions: [confirm, reject] };
  const openingReceipt = { receipt_id: "receipt-opening", action_id: "adopt:" + target, action_type: "adopt",
    artifact_id: target, artifact_type: p.artifact.artifact_type, source_turn_ref: result.turn_id,
    turn_id: openedId, status: "needs_confirmation", persistence: { persisted: false },
    decision: { candidate_ref: target, decision_type: "require_confirmation" } };
  const initial = [
    { at: "2026-11-23T01:00:00.760Z", direction: "sent",
      frame: ["join-1", "opening-request", TOPIC, "author_action", { action }] },
    { at: "2026-11-23T01:00:00.780Z", direction: "received",
      frame: ["join-1", "opening-request", TOPIC, "phx_reply", { status: "ok", response: {
        received: true, action_status: "needs_confirmation", turn_id: openedId, receipt_id: openingReceipt.receipt_id } }] },
    { at: "2026-11-23T01:00:00.790Z", direction: "received",
      frame: [null, null, TOPIC, "action_result", openingReceipt] },
    { at: "2026-11-23T01:00:00.800Z", direction: "received",
      frame: [null, null, TOPIC, "turn_result", opened] },
  ];
  const finalAction = { ...confirm, source_turn_ref: openedId };
  sent.frame[4].action = finalAction;
  Object.assign(ack.frame[4].response, { turn_id: committedId, receipt_id: "receipt-local" });
  Object.assign(broadcast.frame[4], { action_id: confirm.action_id, action_type: confirm.action_type,
    source_turn_ref: openedId, turn_id: committedId, decision: "CONFIRMED", decided_by: "author" });
  const committed = { turn_id: committedId, interaction_id: "interaction-committed", parent_turn_id: openedId,
    work_id: p.identity.workId, session_id: p.identity.sessionId, status: "conversational",
    truthfulness: { production_write_performed: true, artifact_adopted: true },
    adoption_state: { resolved: [{ ...structuredClone(p.artifact), adoption_status: "ACCEPTED" }] },
    behavior_state: { active: null, history: [{ ...active, status: "RESOLVED",
      resolution: { action_id: confirm.action_id } }] } };
  p.wire.push(...initial, sent, { at: "2026-11-23T01:00:01.050Z", direction: "received",
    frame: [null, null, TOPIC, "turn_result", committed] }, ack, broadcast);
  const openingRow = { id: openingReceipt.receipt_id, work_id: ADOPTION_WORK, session_id: p.identity.sessionId,
    source_turn_ref: result.turn_id, action_id: action.action_id, action_type: action.action_type,
    idempotency_key: action.idempotency_key, status: "needs_confirmation",
    result: Object.fromEntries(Object.entries(openingReceipt).filter(([key]) => key !== "receipt_id")) };
  const interaction = turn => ({ id: turn.interaction_id, role: "assistant", work_id: p.identity.workId,
    workspace_id: p.identity.topic.slice("workspace:".length), session_id: p.identity.sessionId,
    turn_id: turn.turn_id, content: { turn_result: structuredClone(turn) } });
  p.beforeConfirmation = structuredClone(p.beforeAdoption);
  p.beforeConfirmation.at = "2026-11-23T01:00:00.850Z";
  p.beforeConfirmation.checkpoint = p.scenario.id + "-before-confirmation";
  p.beforeConfirmation.action_receipts.push(structuredClone(openingRow));
  p.beforeConfirmation.extra_counts.author_action_receipts++;
  p.beforeConfirmation.scope_rows.interactions.push(interaction(opened));
  rebuildAdoptionCanon(p, p.beforeConfirmation);
  const row = p.after.action_receipts[0];
  Object.assign(row, { source_turn_ref: openedId, action_id: confirm.action_id, action_type: confirm.action_type,
    idempotency_key: confirm.idempotency_key });
  row.result = { ...structuredClone(broadcast.frame[4]), decision: "CONFIRMED", decided_by: "author",
    payload_digest: "frozen-confirmation" };
  delete row.result.receipt_id;
  p.after.action_receipts.push(structuredClone(openingRow));
  p.after.extra_counts.author_action_receipts++;
  p.after.scope_rows.mutations[0].source_turn_ref = openedId;
  p.after.scope_rows.interactions.push(interaction(opened), interaction(committed));
  rebuildAdoptionCanon(p, p.after);
  Object.assign(p.driverEntry.adoption, { send: structuredClone(initial[0].frame[4]),
    ack: structuredClone(initial[1].frame[4]), receipt: structuredClone(openingReceipt),
    confirmation: { button: "确认执行", clicked_at: "2026-11-23T01:00:00.900Z", opened: structuredClone(opened),
      send: structuredClone(sent.frame[4]), ack: structuredClone(ack.frame[4]),
      receipt: structuredClone(broadcast.frame[4]), committed: structuredClone(committed) } });
}
const adoptionChecks = (p) => evidence.adoptionEvidenceChecks(
  p.wire, p.identity, p.wire[2].frame[4], p.artifact, p.before, p.after, p.driverEntry, p.beforeAdoption, {}, p.beforeConfirmation);
test("R19 rejects a replacement with only a direct accept receipt and no author confirmation", () => {
  rejectsProof(adoptionChecks, adoptionProof({ unconfirmed: true }));
});
for (const [name, corrupt] of [
  ["missing confirmation checkpoint", p => { delete p.beforeConfirmation; }],
  ["write before confirmation", p => { p.beforeConfirmation.scope_rows.mutations.push(structuredClone(p.after.scope_rows.mutations[0])); }],
  ["wrong behavior on confirmation", p => { p.wire.find(r => r.frame[4]?.action?.action_type === "confirm_before_execute").frame[4].action.behavior_ref = "other-behavior"; }],
  ["changed material after the author request", p => { p.wire.find(r => r.frame[4]?.status === "needs_confirmation" && r.frame[3] === "turn_result").frame[4].adoption_state.pending[0].payload.items[0].body = "wrong material"; }],
  ["lost initial persisted receipt", p => { p.after.action_receipts.pop(); }],
  ["confirmation snapshot substituted for final snapshot", p => { p.after = structuredClone(p.beforeConfirmation); }],
]) {
  test("R19 rejects " + name, () => {
    const p = adoptionProof();
    corrupt(p);
    rejectsProof(adoptionChecks, p);
  });
}
function cancellationProof() {
  const p = adoptionProof({ whole: true });
  p.scenario = structuredClone(evidence.CANCELLATION_SCENARIO);
  p.driverEntry.id = p.scenario.id;
  p.beforeAdoption.checkpoint = p.scenario.id + "-before-adoption";
  p.beforeConfirmation.checkpoint = p.scenario.id + "-before-confirmation";
  const opening = p.driverEntry.adoption.confirmation.opened;
  const action = { ...opening.available_actions.find(a => a.action_type === "reject_or_cancel_confirmation"),
    source_turn_ref: opening.turn_id };
  const final = p.wire.findIndex(r => r.direction === "sent" && r.frame[4]?.action?.action_type === "confirm_before_execute");
  const [send, turnFrame, ack, broadcast] = p.wire.splice(final);
  send.frame[4].action = action;
  const cancelled = turnFrame.frame[4];
  const turnId = cancelled.turn_id;
  const pending = { ...structuredClone(p.artifact), adoption_status: "TENTATIVE", source_turn_ref: turnId };
  Object.assign(cancelled, {
    status: "cancelled", assistant_message: { text: "已取消采纳；当前草稿仍保留为待采纳，作品事实未改变。" },
    truthfulness: { production_write_performed: false, artifact_adopted: false, mutation_ref: null },
    adoption_state: { pending: [pending], resolved: [] },
    available_actions: ["accept", "discard", "edit_then_accept"].map(type => ({
      action_type: type, action_id: type + ":" + p.artifact.artifact_id, target_ref: p.artifact.artifact_id,
      enabled: true, source_turn_ref: turnId, idempotency_key: type + "-new-turn",
    })),
    behavior_state: { active: null, history: [{ ...opening.behavior_state.active, status: "CANCELLED",
      lifecycle_status: "cancelled", closed_at_turn_ref: turnId, available_actions: [],
      resolution: { action_id: action.action_id, action_type: action.action_type,
        source_turn_ref: action.source_turn_ref, idempotency_key: action.idempotency_key,
        artifact_id: p.artifact.artifact_id, status: "cancelled" } }] },
  });
  const receipt = { receipt_id: "receipt-cancelled", action_id: action.action_id, action_type: action.action_type,
    artifact_id: p.artifact.artifact_id, artifact_type: p.artifact.artifact_type, source_turn_ref: opening.turn_id,
    target_artifact_ref: p.artifact.artifact_id, turn_id: turnId, status: "cancelled", persistence: { persisted: false },
    decision: "CANCELLED", decided_by: "author" };
  Object.assign(ack.frame[4].response, { action_status: "cancelled", receipt_id: receipt.receipt_id });
  broadcast.frame[4] = receipt;
  p.wire.push(send, turnFrame, ack, broadcast);
  p.after = structuredClone(p.beforeConfirmation);
  p.after.at = AFTER_ADOPTION_AT;
  p.after.checkpoint = p.scenario.id;
  p.after.action_receipts.push({
    id: receipt.receipt_id, work_id: p.identity.workId, session_id: p.identity.sessionId,
    source_turn_ref: action.source_turn_ref, action_id: action.action_id, action_type: action.action_type,
    idempotency_key: action.idempotency_key, behavior_ref: action.behavior_ref, status: "cancelled",
    result: Object.fromEntries(Object.entries(receipt).filter(([key]) => key !== "receipt_id")),
  });
  p.after.extra_counts.author_action_receipts++;
  p.after.scope_rows.interactions.push({
    id: cancelled.interaction_id, role: "assistant", work_id: p.identity.workId,
    workspace_id: p.identity.topic.slice("workspace:".length), session_id: p.identity.sessionId,
    turn_id: turnId, content: { turn_result: structuredClone(cancelled) },
  });
  rebuildAdoptionCanon(p, p.after);
  Object.assign(p.driverEntry.adoption.confirmation, { button: "拒绝", send: structuredClone(send.frame[4]),
    ack: structuredClone(ack.frame[4]), receipt: structuredClone(receipt), committed: structuredClone(cancelled) });
  return p;
}

const cancellationChecks = p => evidence.adoptionCancellationChecks(p.wire, p.identity, p.wire[2].frame[4],
  p.artifact, p.before, p.after, p.driverEntry, p.beforeAdoption, {}, p.beforeConfirmation);
test("R19 cancellation preserves the exact candidate and every canon row, with exactly two bound action receipts", () => {
  const p = cancellationProof();
  allPass(cancellationChecks(p));
  allPass(evidence.scopeEvidenceChecks(p));
});
for (const [name, corrupt] of [
  ["missing cancellation receipt", p => p.after.action_receipts.pop()],
  ["foreign cancellation behavior", p => { p.after.action_receipts.at(-1).behavior_ref = "foreign"; }],
  ["changed original draft", p => { p.after.scope_rows.drafts[0].content += "越界改写"; }],
  ["changed original version", p => { p.after.accepted_drafts["chapter-target"][0].revision++; }],
  ["unexpected mutation", p => p.after.scope_rows.mutations.push({ id: "unexpected" })],
  ["unexpected memory", p => p.after.scope_rows.memory_items.push({ id: "unexpected" })],
  ["unexpected summary", p => p.after.scope_rows.chapter_summaries.push({ id: "unexpected" })],
  ["unbound cancellation delivery", p => { p.after.scope_rows.interactions.pop(); }],
  ["candidate discarded rather than cancelled", p => {
    p.wire.find(r => r.frame[3] === "turn_result" && r.frame[4].status === "cancelled").frame[4].adoption_state.pending = [];
  }],
  ["extra author action", p => p.wire.push(structuredClone(p.wire.find(r => r.direction === "sent" && r.frame[3] === "author_action")))],
]) {
  test("R19 cancellation rejects " + name, () => {
    const p = cancellationProof();
    corrupt(p);
    rejectsProof(cancellationChecks, p);
  });
}

test("R19 cancellation is not satisfied by an accepted replacement", () => {
  const p = adoptionProof({ whole: true });
  p.scenario = { ...p.scenario, expect: { ...p.scenario.expect, confirmation_action: "reject_or_cancel_confirmation" } };
  rejectsProof(evidence.scopeEvidenceChecks, p);
});

test("B28 adoption source retains the exact committed Interaction across the click", () => {
  for (const corrupt of [
    p => { p.beforeAdoption.scope_rows.interactions = []; },
    p => { p.after.scope_rows.interactions[0].content.turn_result.assistant_message.text = "altered"; },
    p => { p.after.scope_rows.interactions[0].id = "foreign-interaction"; },
  ]) {
    const p = adoptionProof();
    corrupt(p);
    assert.equal(adoptionChecks(p)?.committed_source_bound, false);
  }
});


const MAINTENANCE_TEXT = "【情节推进】夜雨中停步。\n【人物状态与弧光】保持警觉。\n【伏笔动作】（无）\n【情绪基调】安静。";

// 真实采纳后的独立摘要：作者调用、原始流、回执、新正文与维护结果分别给定。
function maintainedAdoptionProof(options = { whole: true }) {
  const p = adoptionProof(options);
  const base = providerProof();
  const scope = { run_id: p.identity.runId, workspace_id: "workspace-scope", work_id: p.identity.workId,
    session_id: p.identity.sessionId, parent_turn_ref: p.identity.turnId };
  base.input.scope = base.input.transcript.run = scope;
  Object.assign(base.input.providerRuns[0], { agent_run_id: scope.run_id, workspace_id: scope.workspace_id,
    work_id: scope.work_id, session_id: scope.session_id, parent_turn_ref: scope.parent_turn_ref });
  const author = base.input.records[0];
  Object.assign(author, { work_id: scope.work_id, session_id: scope.session_id, turn_id: scope.parent_turn_ref + ":agent:1" });
  author.request.method = "POST";
  base.input.transcript.messages[0].blocks[0].text = author.request.body.messages[1].content = p.scenario.input;
  p.wire.push(
    { at: "2026-11-23T00:59:59.800Z", direction: "sent", frame: ["join-1", "join-1", TOPIC, "phx_join",
      { work_id: scope.work_id, session_id: scope.session_id }] },
    { at: "2026-11-23T00:59:59.900Z", direction: "received", frame: ["join-1", "join-1", TOPIC, "phx_reply",
      { status: "ok", response: { joined: true, work_id: scope.work_id, session_id: scope.session_id } }] },
  );
  p.after.at = "2026-11-23T01:00:02.500Z";
  const source = p.driverEntry.adoption.confirmation?.opened.turn_id ?? p.wire[2].frame[4].turn_id, chapterId = "chapter-target";  const summaryMaterial = options.formatOnly ? p.expectedText : p.artifact.payload.items.map(item => item.body).join("\n\n");
  p.after.scope_rows.chapter_summaries.push({ id: "summary-adopted", work_id: scope.work_id, chapter_id: chapterId,
    source_ref: source, revision_base: "draft:draft-new:4", material_scope: options.formatOnly ? "chapter" : "fragment", status: "ACCEPTED", summary_text: MAINTENANCE_TEXT,
    inserted_at: "2026-11-23T01:00:02.100Z", updated_at: "2026-11-23T01:00:02.100Z" });
  p.after.scope_rows.ledger_entries.push({ id: "ledger-emotion", work_id: scope.work_id, ledger: "emotion_curve",
    subject_ref: chapterId, subject_kind: "chapter", subject_label: "第03章", design_ref: null, status: "active",
    payload: { mood: "安静。" }, source_refs: ["chapter_summary:chapter-target@draft:draft-new:4"],
    last_event_chapter: chapterId, adoption_status: "ACCEPTED", revision: 1,
    inserted_at: "2026-11-23T01:00:02.150Z", updated_at: "2026-11-23T01:00:02.150Z" });
  rebuildAdoptionCanon(p, p.after);
  const summary = {
    provider: "splash", provider_call_ref: "pcall-summary", provider_run_ref: "prun-summary",
    step: "chapter_summary", turn_id: "unknown", ts: "2026-11-23T01:00:01.250Z",
    request: { method: "POST", url: ENDPOINT + "/chat/completions",
      refs: { base_refs: [source, "chapter:" + chapterId], observation_refs: [], used_refs: [] },
      body: { model: MODEL, reasoning_effort: "high", max_tokens: 32000, stream: true,
        messages: [{ role: "system", content: "章节摘要使用四栏纯文本。" },
          { role: "user", content: "【应用数据 · application_base · 非作者原话】\n" + chapterSummaryMaterial({chapterId,revisionBase:"draft:draft-new:4",materialScope:options.formatOnly?"chapter":"fragment",text:summaryMaterial}) }] } },
    response: { status: 200, body: { source: "sse_decoder", tool_calls: [] } },
  };
  const provider = bindProviderProof(base);
  provider.llmRecords = [...provider.llmRecords, summary];
  provider.config.scenarios = [p.scenario];
  provider.config.target = { work_id: scope.work_id, session_id: scope.session_id };
  provider.config.preregistration = { proxy_dir: "/frozen/b28/proxy", max_upstream_requests: 32 };
  provider.driverLog.scenarios = [p.driverEntry];
  provider.snapshots = { start: p.before, [p.scenario.id + "-before-adoption"]: p.beforeAdoption,
    [p.scenario.id]: p.after, final: p.after };
  if (p.beforeConfirmation) provider.snapshots[p.scenario.id + "-before-confirmation"] = p.beforeConfirmation;
  provider.wire = p.wire;
  provider.appRecords = [
    { event: "chapter_summary_maintenance.run.done", outcome: "ok", status: "ACCEPTED", four_column: true,
      timestamp: "2026-11-23T01:00:02.100Z", work_id: scope.work_id, chapter_id: chapterId },
    { event: "ledger.update.done", outcome: "ok", timestamp: "2026-11-23T01:00:02.200Z",
      work_id: scope.work_id, chapter_id: chapterId },
  ];
  p.provider = provider;
  maintainedTransport(p);
  return p;
}

function maintainedTransport(p, { summaryText = MAINTENANCE_TEXT, incomplete = false } = {}) {
  const bytes = new Map(), events = [];
  for (const [index, record] of p.provider.llmRecords.entries()) {
    const id = "request-" + (index + 1), start = index ? "2026-11-23T01:00:01.250Z" : AT;
    const end = index ? "2026-11-23T01:00:02.000Z" : "2026-11-23T01:00:00.100Z";
    const request = Buffer.from(JSON.stringify(record.request.body));
    const response = Buffer.from("data: " + JSON.stringify({ choices: [{ index: 0,
      delta: { content: index ? summaryText : "已核对全章。" }, finish_reason: null }] }) + "\n\n" +
      (index && incomplete ? "" : 'data: {"choices":[{"index":0,"delta":{},"finish_reason":"stop"}]}\n\ndata: [DONE]\n\n'));
    bytes.set(id + ".bin", request);
    bytes.set(id + ".received.bin", response);
    bytes.set(id + ".delivered.bin", Buffer.from(response));
    const emit = (event, extra = {}) => events.push({ sequence: events.length + 1, request_id: id, event,
      at: ["upstream_end", "transparent_complete"].includes(event) ? end : start,
      max_upstream_requests: 32, upstream_requests_admitted: index + 1, budget_requests_rejected: 0, ...extra });
    emit("request_registered", { method: "POST", path: "/v1/chat/completions",
      request_sha256: sha(request), upstream_requests_admitted: index });
    emit("upstream_request_forwarded", { upstream_admitted: true, forwarded: true });
    emit("response_headers", { response_status: 200, content_type: "text/event-stream", response_encoding: "identity" });
    emit("upstream_end");
    emit("transparent_complete", { response_complete: true, received_bytes: response.length, delivered_bytes: response.length,
      received_sha256: sha(response), delivered_sha256: sha(response) });
  }
  p.provider.providerStream = { directory: "/frozen/b28/proxy",
    ready: { mode: "observe", endpoint: ENDPOINT, max_upstream_requests: 32 }, events,
    readBytes: (name) => bytes.get(name) };
}

test("B28 P1 includes a source-bound independent summary in complete calls and actual settings", () => {
  const p = maintainedAdoptionProof();
  const checks = evidence.providerEvidenceChecks(p.provider);
  assert.equal(checks.provider_calls_complete, true);
  assert.equal(checks.provider_request_settings_match, true);
  allPass(checks);
});

test("B28 summary binds the real WS and persisted run session when the seed has no session", async (t) => {
  const prepared = preparedFixture(t);
  await evidence.prepare(prepared.dir, { env: prepared.env });
  const p = maintainedAdoptionProof();
  p.provider.config.target.session_id = prepared.config().target.session_id;
  assert.equal(p.provider.config.target.session_id, null);
  assert.equal(p.wire[0].frame[4].session_id, p.after.action_receipts[0].session_id);
  const maintenance = evidence.providerEvidence(p.provider);
  allPass(maintenance.checks);
  allPass(evidence.scopeEvidenceChecks({ ...p, maintenance }));
});

for (const [name, mutate] of [
  ["missing actual join", p => { p.provider.wire = p.wire.filter(row => row.frame[3] !== "phx_join"); }],
  ["different join session", p => { p.wire.find(row => row.frame[3] === "phx_join").frame[4].session_id = "foreign-session"; }],
  ["different join acknowledgement session", p => { p.wire.find(row => row.frame[4].response?.joined).frame[4].response.session_id = "foreign-session"; }],
  ["different author message session", p => { p.wire[0].frame[4].session_id = "foreign-session"; }],
  ["different persisted run session", p => { p.provider.runs[0].history.transcript.run.session_id = "foreign-session"; }],
  ["different source result session", p => { p.wire[2].frame[4].session_id = "foreign-session"; }],
  ["different persisted receipt session", p => { p.after.action_receipts[0].session_id = "foreign-session"; }],
  ["source result from another run", p => { p.wire[2].frame[4].agent_run.run_id = "foreign-run"; }],
  ["conflicting explicitly registered session", p => { p.provider.config.target.session_id = "foreign-session"; }],
]) {
  test("B28 summary session binding rejects " + name, () => {
    const p = maintainedAdoptionProof();
    mutate(p);
    assert.equal(evidence.providerEvidenceChecks(p.provider).provider_auxiliary_bound, false);
  });
}

test("B28 P1 accounts the accepted summary and its ledger without relaxing other canon", () => {
  const p = maintainedAdoptionProof();
  const checks = evidence.adoptionEvidenceChecks(p.wire, p.identity, p.wire[2].frame[4], p.artifact,
    p.before, p.after, p.driverEntry, p.beforeAdoption, evidence.providerEvidence(p.provider), p.beforeConfirmation);
  assert.equal(checks.adoption_canon_changes_accounted, true);
  assert.equal(checks.auxiliary_rows_accounted, true);
  allPass(checks);
});

test("B28 P1 passes source-bound maintenance through the full scope consumer", () => {
  const p = maintainedAdoptionProof();
  allPass(evidence.scopeEvidenceChecks({ ...p, maintenance: evidence.providerEvidence(p.provider) }));
});

for (const [name, options, material] of [
  ["local revision uses the actual accepted fragment", {}, "他三十岁。"],
  ["formatting uses the actual accepted full chapter", { formatOnly: true }, "他二十五岁。雨没有停。"],
]) {
  test("B28 summary " + name, () => {
    const p = maintainedAdoptionProof(options);
    assert(p.provider.llmRecords[1].request.body.messages[1].content.endsWith("\n" + material));
    const maintenance = evidence.providerEvidence(p.provider);
    allPass(maintenance.checks);
    allPass(evidence.scopeEvidenceChecks({ ...p, maintenance }));
  });
}

test("B28 local summary rejects substituting the full chapter for the actual accepted fragment", () => {
  const p = maintainedAdoptionProof({});
  p.provider.llmRecords[1].request.body.messages[1].content =
    "【应用数据 · application_base · 非作者原话】\n" + chapterSummaryMaterial({chapterId:"chapter-target",revisionBase:"draft:draft-new:4",materialScope:"fragment",text:p.expectedText});
  maintainedTransport(p);
  assert.equal(evidence.providerEvidenceChecks(p.provider).provider_auxiliary_bound, false);
});

for (const [name, mutate] of [
  ["only call ref matches the author", p => { p.provider.llmRecords[1].provider_call_ref = p.provider.llmRecords[0].provider_call_ref; }],
  ["only run ref matches the author", p => { p.provider.llmRecords[1].provider_run_ref = p.provider.llmRecords[0].provider_run_ref; }],
  ["unknown independent operation", p => { p.provider.llmRecords[1].step = "unregistered"; }],
  ["unregistered repair operation", p => { p.provider.llmRecords[1].request.refs.base_refs[0] = "summary_repair:chapter-target"; }],
  ["unknown summary source", p => { p.provider.llmRecords[1].request.refs.base_refs[0] = "another-source"; }],
  ["other summary chapter", p => { p.provider.llmRecords[1].request.refs.base_refs[1] = "chapter:chapter-control"; }],
  ["foreign summary session", p => { p.provider.llmRecords[1].session_id = "foreign-session"; }],
  ["missing persisted adoption", p => { p.after.action_receipts = []; }],
  ["wrong persisted source revision", p => { p.after.action_receipts[0].result.persistence.reading_projection.source_revision_ref = "draft:other:4"; }],
  ["missing new accepted draft", p => { p.after.scope_rows.drafts = p.after.scope_rows.drafts.filter(row => row.id !== "draft-new"); }],
  ["missing summary terminal", p => { p.provider.appRecords.shift(); }],
  ["ambiguous summary terminal", p => { p.provider.appRecords.push(structuredClone(p.provider.appRecords[0])); }],
  ["missing observation", p => { delete p.provider.providerStream; }],
  ["unsealed summary stream", p => { maintainedTransport(p, { incomplete: true }); }],
  ["raw response differs from persisted summary", p => { maintainedTransport(p, { summaryText: MAINTENANCE_TEXT + "额外字节" }); }],
  ["changed original request bytes", p => { const read = p.provider.providerStream.readBytes;
    p.provider.providerStream.readBytes = name => name === "request-2.bin" ? Buffer.from("{}") : read(name); }],
  ["extra provider row", p => { p.provider.runs[0].providerRuns.push({ ...p.provider.runs[0].providerRuns[0],
    id: "unaccounted-row", call_ref: "unaccounted-call" }); }],
  ["unknown extra call", p => { p.provider.llmRecords.push({ ...structuredClone(p.provider.llmRecords[1]),
    provider_call_ref: "pcall-extra", provider_run_ref: "prun-extra" }); maintainedTransport(p); }],
  ["wrong auxiliary effort", p => { p.provider.llmRecords[1].request.body.reasoning_effort = "low"; maintainedTransport(p); }],
  ["wrong auxiliary max tokens", p => { p.provider.llmRecords[1].request.body.max_tokens = 8192; maintainedTransport(p); }],
]) {
  test("B28 complete provider accounting rejects " + name, () => {
    const p = maintainedAdoptionProof();
    mutate(p);
    const result = evidence.providerEvidence(p.provider);
    assert(Object.values(result.checks).some(value => value === false));
    if (name.startsWith("only ")) {
      assert.equal(result.auxiliary.length, 0, "partial author identity must not become an independent call");
      assert.equal(result.checks.provider_calls_complete, false);
      assert.equal(result.checks.provider_request_settings_match, false);
    }
  });
}

for (const [name, mutate] of [
  ["unrelated ledger source", p => { p.after.scope_rows.ledger_entries[0].source_refs = ["chapter_summary:unrelated"]; rebuildAdoptionCanon(p, p.after); }],
  ["foreign summary work", p => { p.after.scope_rows.chapter_summaries[0].work_id = "foreign-work"; }],
  ["wrong summary draft version", p => { p.after.scope_rows.chapter_summaries[0].revision_base = "draft:draft-new:3"; }],
  ["missing ledger rows", p => { delete p.beforeAdoption.scope_rows.ledger_entries; }],
  ["ledger raw/canonical disagreement", p => { p.after.scope_rows.ledger_entries = []; }],
  ["foreign ledger work", p => { p.after.scope_rows.ledger_entries[0].work_id = "foreign-work"; rebuildAdoptionCanon(p, p.after); }],
  ["ledger outside maintenance", p => { p.after.scope_rows.ledger_entries[0].updated_at = "2026-11-23T01:00:02.300Z"; rebuildAdoptionCanon(p, p.after); }],
  ["new unbound summary row", p => { p.after.scope_rows.chapter_summaries.push({ ...p.after.scope_rows.chapter_summaries[0], id: "summary-foreign", chapter_id: "chapter-control" }); }],
  ["changed version history", p => { p.after.scope_rows.versions.push({ id: "foreign-version", content: "unexpected" }); }],
]) {
  test("B28 P1 rejects " + name, () => {
    const p = maintainedAdoptionProof();
    mutate(p);
    const checks = evidence.adoptionEvidenceChecks(p.wire, p.identity, p.wire[2].frame[4], p.artifact,
      p.before, p.after, p.driverEntry, p.beforeAdoption, evidence.providerEvidence(p.provider), p.beforeConfirmation);
    assert(Object.values(checks).some(value => value === false));
  });
}

test("B28 adoption binds both action receipts to one mutation and one new draft", () => {
  allPass(adoptionChecks(adoptionProof()));
});
for (const [check, purpose] of [
  ["adoption_canon_changes_accounted", "only the receipt-bound memory joins the permitted canon delta"],
  ["memory_reference_updates_accounted", "new memory starts at zero without an invented reference log"],
  ["superseded_drafts_exact", "old accepted revisions advance from 1 to 2 with original bytes preserved"],
  ["projection_bound_to_new_draft", "new draft revision 4 matches both persisted receipt and projection"],
]) {
  test("B28 adoption P3 accepts " + purpose, () => {
    const p = adoptionProof();
    assert.equal(p.after.scope_rows.memory_items[0].content, "他三十岁。");
    assert.notEqual(p.after.scope_rows.memory_items[0].content, p.after.chapter_text["chapter-target"]);
    assert.equal(adoptionChecks(p)[check], true);
  });
}
test("B28 adoption scope consumer receives the real before-adoption snapshot and closes the exact P3 effect", () => {
  allPass(evidence.scopeEvidenceChecks(adoptionProof()));
});
test("B28 adoption accounts a dialogue reference before the click and creates an unreferenced new memory after it", () => {
  const p = adoptionProof({ recall: true });
  assert.equal(p.before.scope_rows.memory_items[0].reference_count, 0);
  assert.equal(p.beforeAdoption.scope_rows.memory_items[0].reference_count, 1);
  assert.equal(p.after.scope_rows.memory_items.find((row) => row.id === ADOPTION_MEMORY).reference_count, 0);
  allPass(evidence.scopeEvidenceChecks(p));
});
test("B28 adoption formatting persists the exact new draft and mutation with zero memory additions", () => {
  const p = adoptionProof({ formatOnly: true });
  assert.deepEqual(p.after.scope_rows.memory_items, []);
  assert.equal(Object.hasOwn(p.wire.at(-1).frame[4].persistence, "memory_item_id"), false);
  allPass(evidence.scopeEvidenceChecks(p));
});
for (const [name, mutate] of [
  ["a driver-only receipt", (p) => { p.wire.pop(); }],
  ["a foreign topic receipt", (p) => { p.wire.at(-1).frame[2] = "workspace:other"; }],
  ["a duplicate action acknowledgement", (p) => { p.wire.push(structuredClone(p.wire.at(-2))); }],
  ["same identity but different persisted result", (p) => { p.after.action_receipts[0].result.persistence.reading_projection.draft_id = "other-draft"; }],
  ["a receipt naming another mutation", (p) => { p.after.action_receipts[0].result.persistence.mutation_id = "other-mutation"; }],
  ["a foreign mutation target", (p) => { p.after.scope_rows.mutations[0].target_object_ref = "other-artifact"; }],
  ["a pending mutation", (p) => { p.after.scope_rows.mutations[0].status = "PROPOSED"; }],
  ["an extra mutation", (p) => { p.after.scope_rows.mutations.push({ ...p.after.scope_rows.mutations[0], id: "mutation-extra" }); }],
  ["a mutation on an older turn", (p) => { p.after.scope_rows.mutations[0].source_turn_ref = "older-turn"; }],
  ["a forged accepted draft body", (p) => { p.after.scope_rows.drafts.find((row) => row.id === "draft-new").content += "越界改字"; }],
  ["changed old draft bytes", (p) => { p.after.scope_rows.drafts[0].content = "旧稿被偷偷覆盖"; }],
  ["an extra persisted receipt", (p) => { p.after.action_receipts.push({ ...p.after.action_receipts[0], id: "extra-receipt" }); }],
  ["a write to unrelated canon", (p) => { p.after.authoring_canon.tables.characters.canon_sha256 = "a".repeat(64); }],
  ["an unexplained version row", (p) => { p.after.scope_rows.versions.push({ id: "extra-version" }); }],
]) {
  test("B28 adoption rejects " + name, () => {
    const p = adoptionProof();
    mutate(p);
    rejectsProof(adoptionChecks, p);
  });
}
for (const [name, mutate] of [
  ["a memory from another work", (p) => { p.after.scope_rows.memory_items[0].work_id = "11111111-1111-4111-8111-111111111129"; }],
  ["a memory bound to another mutation", (p) => { p.after.scope_rows.memory_items[0].source_id = "other-mutation"; }],
  ["a memory id absent from the actual receipt", (p) => { p.after.scope_rows.memory_items[0].id = PRIOR_MEMORY; }],
  ["an extra memory", (p) => { p.after.scope_rows.memory_items.push({ ...p.after.scope_rows.memory_items[0], id: PRIOR_MEMORY }); }],
  ["a memory containing the full chapter instead of only candidate bodies", (p) => { p.after.scope_rows.memory_items[0].content = p.expectedText; }],
  ["a tentative memory despite accepted prose", (p) => { p.after.scope_rows.memory_items[0].status = "TENTATIVE"; }],
  ["a new memory with an unexplained reference count", (p) => { p.after.scope_rows.memory_items[0].reference_count = 1; }],
  ["a new memory with an unexplained last-reference time", (p) => { p.after.scope_rows.memory_items[0].last_referenced_at = AFTER_ADOPTION_AT; }],
]) {
  test("B28 adoption rejects " + name + " even with a correctly recomputed canon snapshot", () => {
    const p = adoptionProof();
    mutate(p);
    rebuildAdoptionCanon(p, p.after);
    rejectsProof(adoptionChecks, p);
  });
}
test("B28 adoption rejects changes to pre-existing memory while the one new memory remains correctly bound", () => {
  const p = adoptionProof({ existingMemory: true });
  p.after.scope_rows.memory_items.find((row) => row.id === PRIOR_MEMORY).content = "偷偷改写既有资料";
  rebuildAdoptionCanon(p, p.after);
  rejectsProof(adoptionChecks, p);
});
test("B28 adoption rejects an otherwise balanced dialogue reference added during the click-to-receipt stage", () => {
  const p = adoptionProof({ recall: true });
  const row = p.after.scope_rows.memory_items.find((entry) => entry.id === PRIOR_MEMORY);
  row.reference_count = 2;
  row.last_referenced_at = "2026-11-23T01:00:01.050Z";
  p.after.authoring_canon.memory_reference_logs.push({ ...p.beforeAdoption.authoring_canon.memory_reference_logs[0],
    id: "99999999-9999-4999-8999-999999999129", inserted_at: row.last_referenced_at });
  rebuildAdoptionCanon(p, p.after);
  rejectsProof(adoptionChecks, p);
});
test("B28 adoption rejects a dialogue count increase before the click when its real reference log is missing", () => {
  const p = adoptionProof({ recall: true });
  p.beforeAdoption.authoring_canon.memory_reference_logs = [];
  p.after.authoring_canon.memory_reference_logs = [];
  rejectsProof(evidence.scopeEvidenceChecks, p);
});
for (const [name, mutate] of [
  ["missing before-adoption evidence", (p) => { delete p.beforeAdoption; }],
  ["the final state substituted for before-adoption evidence", (p) => {
    p.beforeAdoption = structuredClone(p.after);
    p.beforeAdoption.at = p.beforeAdoption.authoring_canon.at = BEFORE_ADOPTION_AT;
    p.beforeAdoption.checkpoint = p.scenario.id + "-before-adoption";
  }],
  ["unrelated canon briefly changed before adoption", (p) => {
    rebuildAdoptionCanon(p, p.beforeAdoption, {
      characters: [{ id: "unapproved-character", work_id: ADOPTION_WORK, name: "未经采纳的角色" }],
    });
  }],
]) {
  test("B28 adoption scope rejects " + name, () => {
    const p = adoptionProof();
    mutate(p);
    rejectsProof(adoptionChecks, p);
    rejectsProof(evidence.scopeEvidenceChecks, p);
  });
}
test("B28 adoption formatting rejects a memory write even when it carries this action's mutation identity", () => {
  const p = adoptionProof({ formatOnly: true });
  const memory = structuredClone(adoptionProof().after.scope_rows.memory_items[0]);
  memory.source_id = p.after.scope_rows.mutations[0].id;
  memory.content = p.artifact.payload.items.map((item) => item.body).join("\n\n");
  p.after.scope_rows.memory_items.push(memory);
  for (const receipt of [p.wire.at(-1).frame[4], p.driverEntry.adoption.receipt, p.after.action_receipts[0].result]) {
    Object.assign(receipt.persistence, { memory_item_id: memory.id, memory_status: "CONFIRMED" });
  }
  rebuildAdoptionCanon(p, p.after);
  rejectsProof(adoptionChecks, p);
});
test("B28 rejects changed outside bytes even with otherwise valid action and receipt facts", () => {
  const p = adoptionProof();
  p.after.chapter_text["chapter-control"] = "篡改对照章";
  rejectsProof(evidence.scopeEvidenceChecks, p);
});

function memoryHarness(proof) {
  const sent = [], clicked = [], captured = [];
  return {
    sent, clicked, captured, log: [],
    runStep: async (_kind, _label, run) => run(),
    rawWaitInputReady: async () => true, dumpNodes: () => [],
    rawTypeAndSend: async (text) => { sent.push(text); return proof.wire[0]; },
    pollWire: async (read) => { const value = read(proof.wire); assert(value, "fixture 必须给出可观察终态"); return value; },
    transport: () => proof.wire,
    safeClick: (...args) => { clicked.push(args); throw new Error("unexpected author action"); },
    capture: (label) => { captured.push(label); return []; },
  };
}
for (const status of ["awaiting_author", "failed", "cancelled"]) {
  test("B28 driver stops on " + status + " after exactly the frozen author input", async () => {
    const p = scopeProof();
    p.wire[3].frame[4].status = status;
    const harness = memoryHarness(p);
    const result = await runScopeScenario(harness, { target: p.target, budget: budget(1) }, p.scenario, { captureEvidence() {} });
    assert.deepEqual(harness.sent, ["整章检查一遍第03章，有问题告诉我，别改。"]);
    assert.deepEqual(harness.clicked, []);
    assert.equal(result.author_supplements, 0);
    assert.notEqual(result.final_kind, "turn_result");
  });
}
test("B28 driver leaves a conditional N4 candidate for review without inventing an adoption", async () => {
  const p = localCandidateProof();
  p.scenario = { id: "N4", input: "如果第03章有明显问题就整章改一遍，没有问题就告诉我。",
    expect: { conditional: true, adopt: false } };
  p.wire[0].frame[4].text = p.scenario.input;
  const harness = memoryHarness(p);
  const result = await runScopeScenario(harness, { target: p.target, budget: budget(1) }, p.scenario, { captureEvidence() {} });
  assert.deepEqual(harness.sent, [p.scenario.input]);
  assert.deepEqual(harness.clicked, []);
  assert.equal(result.pending_count, 1);
  assert.equal(result.adoption, null);
});

function adoptionDriverFixture(t, { terminal = true } = {}) {
  t.mock.timers.enable({ apis: ["Date"], now: Date.parse(AT) + 500 });
  const proof = adoptionProof({ whole: true });
  const actionFrames = proof.wire.splice(proof.wire.findIndex(record => record.frame[3] === "author_action"));
  const finalIndex = actionFrames.findIndex(record => record.frame[4]?.action?.action_type === "confirm_before_execute");
  const initialFrames = actionFrames.slice(0, finalIndex);
  const finalFrames = actionFrames.slice(finalIndex);
  const opened = proof.driverEntry.adoption.confirmation.opened;  const harness = memoryHarness(proof);
  const events = [], checkpoints = [];
  const chat = "0/0/10", itemPath = chat + "/4";
  const node = (path, role, fields = {}) => ({ path, role, frame: [10, 10, 200, 20], ...fields });
  const text = (path, value) => [node(path, "AXGroup"), node(path + "/0", "AXStaticText", { value })];
  const item = proof.artifact.payload.items[0];
  const nodes = [
    node("0", "AXWindow"), node("0/0", "AXWebArea"),
    node(chat, "AXGroup", { subrole: "AXLandmarkRegion", title: "会话消息", desc: "会话消息" }),
    ...text(chat + "/0", "你"), ...text(chat + "/1", proof.scenario.input),
    ...text(chat + "/2", "AI 助手"),
    node(itemPath, "AXGroup", { subrole: "AXDocumentArticle" }),
    node(itemPath + "/0", "AXStaticText", { value: item.title }),
    node(itemPath + "/1", "AXStaticText", { value: item.body }),
    node(itemPath + "/2", "AXButton", { title: "保存为章节正文", enabled: true }),
  ];
  const confirmationNodes = [
    ...text(chat + "/5", opened.assistant_message.text),
    node(chat + "/6", "AXGroup", { subrole: "AXDocumentArticle" }),
    node(chat + "/6/0", "AXStaticText", { value: item.title }),
    node(chat + "/6/1", "AXStaticText", { value: item.body }),
    node(chat + "/6/2", "AXButton", { title: "确认执行", enabled: true }),
  ];
  harness.dumpNodes = () => harness.sent.length ? [...nodes, ...(harness.clicked.length ? confirmationNodes : [])] : [];
  harness.pollAx = async (check) => { const current = harness.dumpNodes(); const value = check("", current); assert(value); return value; };
  harness.ensureInput = () => ({ scrollTo() { throw Object.assign(new Error("not scrollable"), { reason: "ax_action_unsupported" }); } });
  harness.safeClick = (...args) => {
    harness.clicked.push(args);
    if (harness.clicked.length === 1) {
      proof.wire.push(...initialFrames);
      t.mock.timers.setTime(Date.parse(AT) + 900);
    } else proof.wire.push(...finalFrames);
  };
  harness.capture = (label) => { harness.captured.push(label); events.push(label); return harness.dumpNodes(); };  const summary = { event: "chapter_summary_maintenance.run.done", outcome: "ok", status: "ACCEPTED",
    four_column: true, timestamp: "2026-11-23T01:00:02.000Z", work_id: ADOPTION_WORK, chapter_id: "chapter-target" };
  const ledger = { event: "ledger.update.done", outcome: "ok", timestamp: "2026-11-23T01:00:02.100Z",
    work_id: ADOPTION_WORK, chapter_id: "chapter-target" };
  let records = [], observed = false;
  harness.pollWire = async (read, timeout, label) => {
    if (label !== "summary_ledger:P1") {
      const value = read(proof.wire);
      assert(value, "fixture 必须给出当前回合或真实采纳结果");
      return value;
    }
    assert(timeout > 0 && timeout < budget(1).turn_timeout_ms, "维护沿原回合剩余预算");
    for (const [index, stage] of [[], [summary], ...(terminal ? [[summary, ledger]] : [])].entries()) {
      records = stage;
      t.mock.timers.setTime(Date.parse(AT) + 1500 + index * 500);
      const value = read(proof.wire);
      assert(!harness.captured.includes("P1-after"), "维护结算前不得最终截图");
      assert(!checkpoints.includes("P1"), "维护结算前不得最终 DB 快照");
      if (value) { observed = true; events.push("maintenance-settled"); return value; }
    }
    throw new Error("poll_timeout:summary_ledger:P1");
  };
  const options = {
    readMaintenanceRecords: () => records,
    captureEvidence: async (id) => {
      if (id === "P1") assert(observed, "最终快照必须晚于真实维护终态");
      checkpoints.push(id);
      return id === "P1-before-adoption" ? proof.beforeAdoption : id === "P1-before-confirmation" ? proof.beforeConfirmation : proof.after;
    },
  };
  return { proof, harness, options, events, checkpoints, summary, ledger };
}

test("B28 P1 waits for both adoption maintenance terminals before final capture", async (t) => {
  const f = adoptionDriverFixture(t);
  const result = await runScopeScenario(f.harness, { target: f.proof.target, budget: budget(1) }, f.proof.scenario, f.options);
  assert.deepEqual(f.harness.sent, ["把第03章整章重写一遍，情节不变。"]);
  assert.equal(f.harness.clicked.length, 2);
  assert.deepEqual(f.checkpoints, ["P1-before-adoption", "P1-before-confirmation", "P1"]);
  assert(f.events.indexOf("maintenance-settled") < f.events.indexOf("P1-after"));
  assert.deepEqual(result.adoption.maintenance, { summary: f.summary, ledger: f.ledger });
});

test("B28 P1 never clicks when the captured formal Interaction does not own the source", async (t) => {
  const f = adoptionDriverFixture(t);
  f.proof.beforeAdoption.scope_rows.interactions[0].content.agent_run_id = "foreign-run";
  await assert.rejects(
    runScopeScenario(f.harness, { target: f.proof.target, budget: budget(1) }, f.proof.scenario, f.options),
    /committed_source_not_bound:P1/,
  );
  assert.deepEqual(f.harness.clicked, []);
  assert.deepEqual(f.checkpoints, ["P1-before-adoption"]);
  assert.equal(f.harness.sent.length, 1);
});

test("B28 P1 preserves an incomplete maintenance timeout without final capture or author retry", async (t) => {
  const f = adoptionDriverFixture(t, { terminal: false });
  await assert.rejects(
    runScopeScenario(f.harness, { target: f.proof.target, budget: budget(1) }, f.proof.scenario, f.options),
    /poll_timeout:summary_ledger:P1/,
  );
  assert.deepEqual(f.harness.sent, ["把第03章整章重写一遍，情节不变。"]);
  assert.equal(f.harness.clicked.length, 2);
  assert.deepEqual(f.checkpoints, ["P1-before-adoption", "P1-before-confirmation"]);
  assert(!f.harness.captured.includes("P1-after"));
});
test("B28 uses current run pending refs and retains a byte-identical historical N4 candidate separately", () => {
  const p = localCandidateProof();
  const old = structuredClone(p.artifact);
  old.artifact_id = "older-n4-candidate";
  old.source_turn_ref = "turn-n4";
  const previous = structuredClone(p.wire[2]);
  previous.at = "2026-11-23T00:59:00.000Z";
  previous.frame[4].turn_id = "turn-n4";
  previous.frame[4].adoption_state.pending = [old];
  p.wire.unshift(previous);
  p.wire[3].frame[4].adoption_state.pending.push(structuredClone(old));
  const own = evidence.scopePendingArtifacts(p.wire, p.identity, p.wire[3].frame[4]);
  assert.deepEqual(own.map(({ artifact_id }) => artifact_id), ["local-artifact"]);
  p.wire[3].frame[4].adoption_state.pending[1].payload.items[0].body = "伪称历史的另一个候选";
  assert.equal(evidence.scopePendingArtifacts(p.wire, p.identity, p.wire[3].frame[4]), null);
});
// 2026-11-23 原生 N1：合法 reply_only 省略 adoption_state，
// TurnResult 内 run 尚为 running，随后同一 run 的终态明确 refs=[]。
// 这里只冻结传输事实；N1 是否满足新的局部执行目标仍由独立 scope 验收判断。
function replyOnlyPendingProof(id = "N1-explicit", since = AT) {
  const p = scopeProof();
  p.scenario = structuredClone(evidence.SCENARIOS.find((scenario) => scenario.id === id));
  p.identity = { ...p.identity, turnId: "turn-" + id, runId: "run-" + id, since };
  const [send, ack, resultRecord, stateRecord] = p.wire;
  for (const record of p.wire) record.at = since;
  send.frame[1] = ack.frame[1] = "request-" + id;
  Object.assign(send.frame[4], { turn_id: p.identity.turnId, text: p.scenario.input });
  Object.assign(ack.frame[4].response, { turn_id: p.identity.turnId, run_id: p.identity.runId });
  const result = resultRecord.frame[4];
  Object.assign(result, {
    turn_id: p.identity.turnId + ":agent:1", phase: "dialogue",
    agent_run: { run_id: p.identity.runId, parent_turn_ref: p.identity.turnId,
      status: "running", phase: "reasoning" },
    assistant_message: { text: "第03章《潮汐账页》这次没有做整章重写，范围本来就只落在第一段。" },
    orchestrator_decision: { decision_type: "reply_only", required_author_action: null },
    truthfulness: { reason_codes: ["reply_only_no_execution"], decision_type: "reply_only",
      artifact_adopted: false, production_write_performed: false, tool_called: false },
  });
  delete result.adoption_state;
  Object.assign(stateRecord.frame[4], {
    run_id: p.identity.runId, parent_turn_ref: p.identity.turnId,
    status: "completed", phase: "stopped", pending_artifact_refs: [],
  });
  Object.assign(p.driverEntry, { id, turn_id: p.identity.turnId, run_id: p.identity.runId,
    outcome_kind: "reply", pending_count: 0, author_supplements: 0 });
  return { ...p, result, stateRecord };
}

test("B28 explicit-zero pending accepts reply_only without adoption_state only from the current completed run", () => {
  const p = replyOnlyPendingProof();
  assert.equal(Object.hasOwn(p.result, "adoption_state"), false);
  assert.equal(p.result.agent_run.status, "running");
  assert.deepEqual(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), []);
});

test("B28 explicit-zero pending keeps local execution coverage unproved after a legal reply", () => {
  const p = replyOnlyPendingProof();
  assert.deepEqual(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), []);
  assert.equal(p.scenario.expect.action, "execute");
  assert.equal(p.scenario.expect.scope, "target_segments");
  rejectsProof(evidence.scopeEvidenceChecks, p);
});

for (const [name, mutate] of [
  ["missing run state", (p) => { p.wire.pop(); }],
  ["missing refs", (p) => { delete p.stateRecord.frame[4].pending_artifact_refs; }],
  ["null refs", (p) => { p.stateRecord.frame[4].pending_artifact_refs = null; }],
  ["non-array refs", (p) => { p.stateRecord.frame[4].pending_artifact_refs = {}; }],
  ["foreign topic", (p) => { p.stateRecord.frame[2] = "workspace:other"; }],
  ["foreign workspace", (p) => { p.stateRecord.frame[4].workspace_id = "other"; }],
  ["foreign work", (p) => { p.stateRecord.frame[4].work_id = "other"; }],
  ["foreign session", (p) => { p.stateRecord.frame[4].session_id = "other"; }],
  ["foreign turn", (p) => { p.stateRecord.frame[4].parent_turn_ref = "other"; }],
  ["foreign run", (p) => { p.stateRecord.frame[4].run_id = "other"; }],
  ["state older than the input", (p) => { p.stateRecord.at = "2026-11-23T00:59:00.000Z"; }],
  ["sent-only state", (p) => { p.stateRecord.direction = "sent"; }],
  ["missing terminal status", (p) => { delete p.stateRecord.frame[4].status; }],
  ["still-running state", (p) => { p.stateRecord.frame[4].status = "running"; }],
  ["failed state", (p) => { p.stateRecord.frame[4].status = "failed"; }],
  ["awaiting-author state", (p) => { p.stateRecord.frame[4].status = "awaiting_author"; }],
  ["nonempty refs without a candidate payload", (p) => { p.stateRecord.frame[4].pending_artifact_refs = ["missing-artifact"]; }],
  ["duplicate refs", (p) => { p.stateRecord.frame[4].pending_artifact_refs = ["missing-artifact", "missing-artifact"]; }],
  ["latest state contradicts an earlier explicit zero", (p) => {
    const later = structuredClone(p.stateRecord);
    later.at = "2026-11-23T01:00:01.000Z";
    later.frame[4].pending_artifact_refs = ["unexplained-artifact"];
    p.wire.push(later);
  }],
]) {
  test("B28 explicit-zero pending rejects " + name + " for omitted and empty pending payloads", () => {
    for (const mode of ["omitted", "empty"]) {
      const p = replyOnlyPendingProof();
      if (mode === "empty") p.result.adoption_state = { pending: [], resolved: [] };
      mutate(p);
      assert.equal(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), null, mode);
    }
  });
}

test("B28 explicit-zero pending does not treat a malformed adoption_state as an omitted one", () => {
  for (const adoption of [null, {}, { pending: null }, { pending: {} }]) {
    const p = replyOnlyPendingProof();
    p.result.adoption_state = adoption;
    assert.equal(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), null);
  }
});

test("B28 explicit-zero pending rejects an unexplained candidate despite terminal refs=[]", () => {
  const p = replyOnlyPendingProof();
  p.result.adoption_state = { pending: [structuredClone(localCandidateProof().artifact)], resolved: [] };
  assert.equal(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), null);
});

test("B28 explicit-zero pending retains only an unchanged historical candidate and never borrows its payload", () => {
  const p = replyOnlyPendingProof();
  const old = structuredClone(localCandidateProof().artifact);
  old.artifact_id = "older-n4-candidate";
  old.source_turn_ref = "turn-n4";
  const prior = structuredClone(p.wire[2]);
  prior.at = "2026-11-23T00:59:00.000Z";
  Object.assign(prior.frame[4], {
    turn_id: "turn-n4", agent_run: { run_id: "run-n4", parent_turn_ref: "turn-n4" },
    adoption_state: { pending: [structuredClone(old)], resolved: [] },
  });
  p.wire.unshift(prior);
  p.result.adoption_state = { pending: [structuredClone(old)], resolved: [] };
  assert.deepEqual(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), []);
  p.result.adoption_state.pending[0].payload.items[0].body = "改过正文的旧候选";
  assert.equal(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), null);
  delete p.result.adoption_state;
  p.stateRecord.frame[4].pending_artifact_refs = [old.artifact_id];
  assert.equal(evidence.scopePendingArtifacts(p.wire, p.identity, p.result), null,
    "当前非空 refs 不能借前轮 payload 冒充当前完整候选");
});

for (const id of ["N1-explicit", "N2-explicit"]) {
  test("B28 records a legal reply without upgrading unfulfilled explicit revision: " + id, async () => {
    const p = replyOnlyPendingProof(id);
    const harness = memoryHarness(p);
    const checkpoints = [];
    const result = await runScopeScenario(harness, {
      target: { ...p.target, session_id: p.identity.sessionId }, budget: budget(1),
    }, p.scenario, { captureEvidence: checkpoint => checkpoints.push(checkpoint) });
    assert.deepEqual(harness.sent, [p.scenario.input]);
    assert.deepEqual(harness.clicked, []);
    assert.deepEqual(harness.captured, [id + "-after"]);
    assert.deepEqual(checkpoints, [id]);
    assert.deepEqual(harness.log, []);
    assert.equal(result.final_kind, "turn_result");
    assert.equal(result.outcome_kind, "reply");
    assert.equal(result.pending_count, 0);
    assert.equal(result.questions, 0);
    assert.equal(result.author_supplements, 0);
    assert.equal(result.adoption, null);
    assert.equal(result.assistant_text, p.result.assistant_message.text);
    const checks = evidence.scopeEvidenceChecks(p);
    assert.equal(checks.current_candidate_unique, false);
  });
}

test("B28 external model ownership observation never sends a lifecycle request", (t) => {
  t.mock.method(globalThis, "fetch", () => { throw new Error("external mutation forbidden"); });
  const value = observeExternalModelService({ provider: "splash", model: MODEL, endpoint: ENDPOINT });
  assert.equal(value.lifecycle_action, "none");
  assert.equal(value.read_only, true);
  assert.equal(globalThis.fetch.mock.callCount(), 0);
});

