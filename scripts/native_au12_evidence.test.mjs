import assert from "node:assert/strict";
import test from "node:test";
import { AUTHORING_REQUEST_IR } from "./lib/native_ui/authoring_request_facts.mjs";
import { reviewView, verifyFindingGoalRequests, verifyCurrentProfileRead } from "./native_au12_evidence.mjs";

const expected = {
  workId: "work-a",
  sessionId: "session-a",
  turnId: "followup-a",
  text: "请围绕刚刚修订的主线目标，继续推进下一段冲突。",
  value: "夺回矿脉",
  revision: 2,
  submittedAt: "2026-12-01T12:00:00Z",
};

function fixture() {
  const run = { run_id: "run-a", parent_turn_ref: expected.turnId,
    work_id: expected.workId, session_id: expected.sessionId };
  const args = { action: "explore", explore_request: { tool: "archive_read", query: "profile" } };
  const scope = { role: "scope_update", provenance: "application", versions: { work: 2 },
    source_refs: [], blocks: [{ type: "scope", content: { facts: { work: { work_id: expected.workId, version: 2 } } } }] };
  const author = { role: "user", provenance: "author", blocks: [{ type: "text", text: expected.text }] };
  const read = { role: "assistant", provenance: "model", provider_call_ref: "pcall-read",
    provider_run_ref: "prun-read",
    blocks: [{ type: "tool_call", call_id: "read-1", name: "judgment_decision", arguments: args }] };
  const observation = { role: "tool", provenance: "tool_result", blocks: [{
    type: "observation", status: "ok", call_id: "read-1", source_refs: ["archive:profile"],
    coverage: { work_id: expected.workId, facet: "profile",
      summary: { offset: 0, returned_graphemes: 10, total_graphemes: 10 } },
    next_offset: null,
    content: { tool: "archive_read", query: "profile", summary: "主线目标：夺回矿脉", observation_ref: "observation:read-1" },
  }] };
  const record = (id, messages, body) => ({
    request_format: AUTHORING_REQUEST_IR,
    work_id: expected.workId, session_id: expected.sessionId,
    provider_call_ref: "pcall-" + id, provider_run_ref: "prun-" + id,
    ts: "2026-12-01T12:00:01Z",
    request_body: { ir_version: AUTHORING_REQUEST_IR, run, messages, tools: [] },
    response: { status: "ok", body },
  });
  return structuredClone([
    record("read", [scope, author], { content: "", tool_calls: [{ id: "read-1", name: "judgment_decision", arguments: args }] }),
    record("consume", [scope, author, read, observation], { content: "已查阅：夺回矿脉。", tool_calls: [] }),
  ]);
}

test("AU12 正例：本轮真实读档结果进入后续实际模型请求", () => {
  assert.deepEqual(verifyCurrentProfileRead(fixture(), expected), {
    runId: "run-a", readCall: "pcall-read", consumeCall: "pcall-consume",
    observationRef: "observation:read-1", reply: "已查阅：夺回矿脉。",
  });
});

for (const [name, mutate] of [
  ["只有历史提案或正文回显，没有真实读档", r => { r[1].request_body.messages.pop(); }],
  ["历史观察在作者输入之前", r => {
    const messages = r[1].request_body.messages;
    messages.splice(1, 0, messages.pop());
  }],
  ["观察标记为历史 run", r => { r[1].request_body.messages.at(-1).session_history_run_id = "old-run"; }],
  ["错误作品的观察", r => { r[1].request_body.messages.at(-1).blocks[0].coverage.work_id = "other"; }],
  ["观察过期", r => { r[1].request_body.messages.at(-1).blocks[0].status = "stale"; }],
  ["错误版本", r => { r[1].request_body.messages[0].blocks[0].content.facts.work.version = 1; }],
  ["只有旧值", r => { r[1].request_body.messages.at(-1).blocks[0].content.summary = "主线目标：离开矿区"; }],
  ["不完整读取", r => { r[1].request_body.messages.at(-1).blocks[0].coverage.summary.total_graphemes = 100; }],
  ["调用 ID 错绑", r => { r[1].request_body.messages.at(-1).blocks[0].call_id = "wrong"; }],
  ["伪造 assistant 调用", r => { r[1].request_body.messages[2].provider_call_ref = "other"; }],
  ["缺少实际 provider 探索响应", r => { r[0].response.body.tool_calls = []; }],
  ["后续回复未消费目标", r => { r[1].response.body.content = "泛化回复。"; }],
  ["跨会话", r => { r[1].session_id = "other-session"; }],
]) {
  test("AU12 拒绝：" + name, () => {
    const records = fixture();
    mutate(records);
    assert.throws(() => verifyCurrentProfileRead(records, expected));
  });
}

const findingSource = {
  receipt_id:"9dda97f8-9a6c-414d-920d-ce6a3cbe0c24",report_id:"report-1",finding_index:0,
  disposition:"revise_design",signal:"预计两卷，已有一卷。",
};
const reviewOwner = {work_id:"work-a",session_id:"session-a",run_id:"run-a",turn_id:"turn-a",text:"先保留两卷，给我一份待采纳的主线建议。"};
function findingCalls() {
  const run = {run_id:reviewOwner.run_id,work_id:reviewOwner.work_id,session_id:reviewOwner.session_id,parent_turn_ref:reviewOwner.turn_id};
  const goal = {source_input_ref:reviewOwner.turn_id,version:1,finding_source:findingSource};
  const scope = {role:"scope_update",provenance:"application",source_refs:[],versions:{},
    blocks:[{type:"scope",content:{work_id:run.work_id,goal}}]};
  const author = {role:"user",provenance:"author",source_refs:[{ref:reviewOwner.turn_id}],
    blocks:[{type:"text",text:reviewOwner.text}]};
  return structuredClone([{provider_call_ref:"pcall",provider_run_ref:"prun",work_id:run.work_id,session_id:run.session_id,
    request_format:AUTHORING_REQUEST_IR,request_body:{ir_version:AUTHORING_REQUEST_IR,run,messages:[scope,author],tools:[]}}]);
}

test("AU12 审读修订：实际作者原话和独立的应用裁决来源必须进入同一请求",()=>{
  const rows=[{id:"prun",provider_call_ref:"pcall"}];
  assert.deepEqual(verifyFindingGoalRequests(findingCalls(),rows,reviewOwner,findingSource),["pcall"]);
  assert.throws(()=>verifyFindingGoalRequests([],[],reviewOwner,findingSource),"缺所有物理证据不能签收");
  for(const mutate of [
    r=>r.request_body.messages[0].blocks[0].content.goal.finding_source.receipt_id="foreign",
    r=>r.request_body.messages[0].blocks[0].content.goal.finding_source.signal="另一偏离",
    r=>r.request_body.messages[0].session_history_run_id="old-run",
    r=>r.request_body.messages[1].blocks[0].text+="（机器附加）",
    r=>r.request_body.messages[1].source_refs[0].ref="foreign-turn",
    r=>r.request_body.run.session_id="foreign-session",
    r=>r.provider_run_ref="foreign-prun",
  ]) {
    const records=findingCalls();mutate(records[0]);
    assert.throws(()=>verifyFindingGoalRequests(records,rows,reviewOwner,findingSource));
  }
});


test("AU12 审读视图只认当前作品、会话、请求回执和操作时间窗",()=>{
  const topic="workspace:work-a", target={work_id:"work-a",session_id:"one"};
  const row=(at,dir,id,event,payload)=>({at,direction:dir,frame:["5",id,topic,event,payload]});
  const view={report:null,revision_follow_ups:[findingSource]};
  const wire=[
    row("10","sent","5","phx_join",target),
    row("11","received","5","phx_reply",{status:"ok",response:{joined:true,...target}}),
    row("12","sent","9","get_review_report",target),
    row("13","received","9","phx_reply",{status:"ok",response:view})];
  const switched=structuredClone(wire);
  const foreign={...target,session_id:"two"};
  switched.splice(2,0,
    {at:"11.1",direction:"sent",frame:["8","8",topic,"phx_join",foreign]},
    {at:"11.2",direction:"received",frame:["8","8",topic,"phx_reply",{status:"ok",response:{joined:true,...foreign}}]});
  assert.equal(reviewView(switched,target,"12","13"),null,"已换会话的旧 join_ref 不可复用");
  const unread = structuredClone(wire);
  unread.push(row("14","sent","10","get_review_report",target));
  assert.equal(reviewView(unread,target,"12","15"),null,"不能拿前一次成功读掩盖末次读取缺回执");
  assert.deepEqual(reviewView(wire,target,"12","13"),view);
  assert.equal(reviewView(wire,target,"14"),null,"打开视图前的读取不属于这次操作");
  assert.equal(reviewView(wire,target,"12","12"),null);
  for(const change of [
    w=>w[0].frame[4].session_id="other",
    w=>w[0].frame[4].work_id="other",
    w=>w[0].frame[1]="7",
    w=>w.splice(1,1),
    w=>w[1].at="12.1",
    w=>w[1].frame[4].response.joined=false,
    w=>w[2].frame[3]="get_ledger_threads",
    w=>w[3].frame[4].status="error",
    w=>w[1].frame[4].response.work_id="other",
    w=>w[2].frame[4].session_id="other",
    w=>w[3].frame[1]="other",
    w=>w.push(structuredClone(w[3])),
    w=>w[3].frame[4]={status:"ok",response:{report:null}},
  ]) {
    const wrong=structuredClone(wire);change(wrong);
    assert.equal(reviewView(wrong,target,"12","13"),null);
  }
});
