import assert from "node:assert/strict";
import test from "node:test";
import { liveInventoryRequest, summaryCandidate, assertSummaryConfirmationBeforeWrite } from "../../native_r17_auxiliary.mjs";
import { CANON_TABLES } from "./authoring_canon_evidence.mjs";

const rules = "产品身份\n本次你承担小说设定盘点助手的角色。\n结合本轮作者原话、目标、对象身份与真实材料推进";
const material = "【应用数据 · application_base · 非作者原话】\n实际已采纳正文。";
const record = () => ({request:{body:{messages:[{role:"system",content:rules},{role:"user",content:material}]}}});
const raw = {failed:false,finish:"stop",hasTools:false,text:"[]"};
const observation = records => ({responses:new Map(records.map(r=>[r,raw]))});
test("live inventory binds its distinct current role, material and correction", () => {
  const a=record(), b=record();
  assert.equal(liveInventoryRequest([a],observation([a])).material,"实际已采纳正文。");
  b.request.body.messages.push({role:"user",content:"【应用数据 · scope_update · 后续范围更新优先；版本号不跨运行排序】\n版本：{}\n来源：[]\n{\"context\":{\"prior_result\":{\"reason_code\":\"inventory_json_invalid\"}}}"});
  assert.equal(liveInventoryRequest([a,b],observation([a,b])).rules,rules);
  b.request.body.messages[1].content += "另一个材料";
  assert.throws(()=>liveInventoryRequest([a,b],observation([a,b])));
});
for (const [name,mutate] of [
  ["duplicate shared rules",b=>b.messages[0].content+="结合本轮作者原话、目标、对象身份与真实材料推进"],
  ["material disguised as author",b=>b.messages[1].content="伪作者原话"],
  ["dynamic material in system",b=>b.messages[0].content+="## 对象与范围"],
  ["unexpected tool",b=>b.tools=[{}]],
  ["inherited judgment contract",b=>b.messages[0].content+="单个创作产物用 judgment_decision.execute"],
  ["invented author message",b=>b.messages.push({role:"user",content:"新作者原话"})]
]) test("live inventory rejects "+name,()=>{
  const a=record();mutate(a.request.body);assert.throws(()=>liveInventoryRequest([a],observation([a])));
});
test("live inventory rejects unobserved or incomplete SSE",()=>{
  const a=record();
  assert.throws(()=>liveInventoryRequest([a],{responses:new Map()}));
  assert.throws(()=>liveInventoryRequest([a],{responses:new Map([[a,{...raw,finish:null}]])}));
});

// The existing summary consumer needs one actual, current whole-chapter candidate.
const summaryScope = { topic: "workspace:summary", workId: "work", sessionId: "session",
  turnId: "author-turn", runId: "run", since: "2026-12-04T13:00:00.000Z" };
const target = { chapter_id: "chapter-target" };
const received = (event, body, at = "2026-12-04T13:00:01.000Z") => ({
  direction: "received", at, frame: [null, null, summaryScope.topic, event, body],
});
function candidateFixture() {
  const artifact = { artifact_id: "candidate", artifact_type: "prose_fragment", adoption_status: "TENTATIVE",
    target_chapter_ref: "chapter:chapter-target", payload: { modification_scope: "whole_chapter",
      adoption_effect: { mode: "replace_scope" }, items: [{ title: "修订", body: "实际候选正文。" }] } };
  const result = { turn_id: "result", status: "conversational", work_id: "work", session_id: "session",
    agent_run: { run_id: "run", parent_turn_ref: "author-turn" }, adoption_state: { pending: [artifact] } };
  const state = { run_id: "run", workspace_id: "summary", work_id: "work", session_id: "session",
    parent_turn_ref: "author-turn", goal: { version: 1 }, status: "completed", pending_artifact_refs: ["candidate"] };
  return { artifact, result, state, wire: [received("turn_result", result), received("agent_run_state", state)] };
}
test("summary source requires the one current completed replacement, not merely a candidate card", () => {
  const f = candidateFixture();
  assert.equal(summaryCandidate(f.wire, summaryScope, target).artifact, f.artifact);
  assert.equal(summaryCandidate([f.wire[0]], summaryScope, target), null);
});
for (const [name, mutate] of [
  ["foreign chapter", f => { f.artifact.target_chapter_ref = "chapter:other"; }],
  ["wrong replacement effect", f => { f.artifact.payload.adoption_effect.mode = "replace_segments"; }],
  ["extra pending candidate", f => { f.result.adoption_state.pending.push({ ...f.artifact, artifact_id: "other" }); }],
  ["historical artifact ref", f => { f.state.pending_artifact_refs = ["old-candidate"]; }],
  ["open author question", f => { f.result.author_question = { status: "open" }; }],
  ["empty material", f => { f.artifact.payload.items[0].body = ""; }],
]) test("summary source rejects " + name, () => {
  const f = candidateFixture();
  mutate(f);
  assert.throws(() => summaryCandidate(f.wire, summaryScope, target));
});

function openingFixture() {
  const at = offset => new Date(Date.parse(summaryScope.since) + offset).toISOString();
  const action = { action_id: "accept", action_type: "accept", source_turn_ref: "result",
    idempotency_key: "accept-key" };
  const receipt = { receipt_id: "receipt", status: "needs_confirmation", persistence: { persisted: false } };
  const opened = { turn_id: "confirmation", interaction_id: "interaction", work_id: "work", session_id: "session",
    status: "needs_confirmation" };
  const opening = { action, opened, send: { at: at(2) },
    openedRecord: received("turn_result", opened, at(3)), receiptRecord: received("action_result", receipt, at(4)) };
  const canon = { at: at(1), memory_reference_logs: [], tables: Object.fromEntries(CANON_TABLES.map(table =>
    [table, { canon_sha256: "a".repeat(64), row_count: 0 }])) };
  const before = { at: at(0), authoring_canon: canon, drafts: [], mutations: [], memory_items: [], versions: [],
    chapter_summaries: [], ledger_entries: [], author_action_receipts: [], interactions: [] };
  const after = structuredClone(before);
  after.at = at(5);
  after.authoring_canon.at = at(6);
  after.authoring_canon.tables.author_action_receipts.row_count = 1;
  after.author_action_receipts.push({ id: "receipt", work_id: "work", session_id: "session",
    source_turn_ref: action.source_turn_ref, action_id: action.action_id, action_type: action.action_type,
    idempotency_key: action.idempotency_key, status: "needs_confirmation",
    result: { status: receipt.status, persistence: receipt.persistence } });
  after.interactions.push({ id: opened.interaction_id, role: "assistant", workspace_id: "summary",
    session_id: "session", turn_id: opened.turn_id, content: { turn_result: opened } });
  return { before, after, opening };
}
test("summary confirmation admits only the new action receipt and committed Interaction", () => {
  const f = openingFixture();
  assert.doesNotThrow(() => assertSummaryConfirmationBeforeWrite(f.before, f.after, f.opening, summaryScope));
});
for (const [name, mutate] of [
  ["missing receipt", f => { f.after.author_action_receipts = []; }],
  ["wrong receipt identity", f => { f.after.author_action_receipts[0].action_id = "different"; }],
  ["unpersisted confirmation", f => { f.after.interactions = []; }],
  ["changed canon signature", f => { f.after.authoring_canon.tables.drafts.canon_sha256 = "b".repeat(64); }],
  ["unaccounted draft write", f => { f.after.drafts.push({ id: "unexpected" }); }],
  ["premature summary", f => { f.after.chapter_summaries.push({ id: "unexpected" }); }],
  ["checkpoint outside actual action window", f => { f.after.at = f.before.at; }],
]) test("summary confirmation rejects " + name, () => {
  const f = openingFixture();
  mutate(f);
  assert.throws(() => assertSummaryConfirmationBeforeWrite(f.before, f.after, f.opening, summaryScope));
});
