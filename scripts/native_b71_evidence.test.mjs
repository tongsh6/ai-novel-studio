import { createHash } from "node:crypto";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { DatabaseSync } from "node:sqlite";
import {
  createWorkingCopy,
  materializeFixture,
  openTestRunScope,
} from "./lib/test_env.mjs";
import { main, nativeStageHistoryPreserved, planningCanonSnapshot, continuationRequestChecks, characterRequestChecks } from "./native_b71_evidence.mjs";
import { joinNativeCallEvidence } from "./lib/native_ui/authoring_call_evidence.mjs";
import {
  CANON_TABLES,
  buildAuthoringCanonSnapshot,
} from "./lib/native_ui/authoring_canon_evidence.mjs";
import { STOP_WORLD_MESSAGE, planningOwnerLossStability, planningCreativeDeliveryChecks, planningSteerEvidence, planningPauseEvidence, planningProtocolEvidence, providerFreeInterval } from "./lib/native_ui/authoring_planning_evidence.mjs";
import { evaluateAnswerMode } from "./lib/native_ui/authoring_answer_mode_evidence.mjs";
import { irBodyFromWire, toolResultContent } from "./lib/native_ui/fixtures/authoring_request_ir.mjs";
import {
  PREVIEW_CALL,
  PREVIEW_DELTAS,
  PREVIEW_PROSE,
  PREVIEW_PROVIDER_RUN,
  PREVIEW_RUN,
  PREVIEW_TOPIC,
  PREVIEW_TRANSPORT,
  PREVIEW_TEXT,
  previewText,
  streamPreviewRecords,
} from "./lib/native_ui/fixtures/native_b71_stream_preview_facts.mjs";
import { streamPreviewFixtureSpec } from "./lib/native_ui/fixtures/native_b71_stream_preview_io_fixture.mjs";
import { driveBehavior } from "./native_b71_behavior_drive.mjs";

let runScope;

test.before(() => {
  runScope = openTestRunScope();
});

test.after(() => {
  runScope?.close();
});

const history = [
  ["judge", "judgment_decision"],
  ["continue-1", "agent_plan_revision"],
  ["continue-2", "agent_plan_revision"],
  ["writer", "prose_writing"],
];
const canonical = (calls) => calls.map(([call_id, name]) => ({
  role: "assistant", blocks: [{ type: "tool_call", call_id, name }],
}));
const wire = (calls) => calls.map(([id, name]) => ({
  role: "assistant", tool_calls: [{ id, function: { name } }],
}));
const quality = ["quality", "report_quality_findings"];

test("多次真实续行完整留存时通过，不要求固定次数", () => {
  assert.equal(nativeStageHistoryPreserved(canonical([...history, quality]), wire(history)), true);
});

test("丢失、交换或伪造任何前序调用都不能通过", () => {
  for (const changed of [
    history.slice(1),
    history.filter(([id]) => id !== "continue-1"),
    [history[0], history[2], history[1], history[3]],
    [...history.slice(0, 3), ["invented-writer", "prose_writing"]],
  ]) {
    assert.equal(nativeStageHistoryPreserved(canonical([...changed, quality]), wire(history)), false);
  }
});

test("缺少最终质量调用或把工具阶段顺序颠倒时拒绝", () => {
  assert.equal(nativeStageHistoryPreserved(canonical(history), wire(history)), false);
  assert.equal(nativeStageHistoryPreserved(canonical([...history, ["other", "judgment_decision"]]), wire(history)), false);
  const reversed = [history[3], ...history.slice(0, 3)];
  assert.equal(nativeStageHistoryPreserved(canonical([...reversed, quality]), wire(reversed)), false);
});

// 以下固定夹具表达真实单槽请求顺序；负例只改一项已观察事实。

function planningFixture(mode = "short") {
  const names = ["agent_plan_draft", "judgment_decision", "agent_plan_revision", "character_design", "world_building"];
  if (mode === "pause") names.splice(3, 0, "character_design");
  if (mode === "complete") names.splice(2, 1);
  const messages = [{ role: "user", blocks: [{ type: "text", text: "设计角色和相关世界设定" }] }];
  const projected = [{ role: "user", content: "设计角色和相关世界设定" }];
  const bodies = [];
  for (const [index, name] of names.entries()) {
    const id = `call-${index}`;
    bodies.push(structuredClone({
      messages: projected,
      tools: [...new Set(["judgment_decision", index === 0 ? "agent_plan_draft" : "agent_plan_revision", "character_design", "world_building"])]
        .map((toolName) => ({ type: "function", function: { name: toolName } })),
      tool_choice: "auto",
    }));
    messages.push({ role: "assistant", provider_call_ref:"pc-"+index,provider_run_ref:"pr-"+index,blocks: [{ type: "tool_call", name, call_id: id, arguments: {} }] });
    const result = { type: "validation_result", call_id: id, status: "passed", reason_code: name.startsWith("agent_plan_") ? "agent_plan_validated" : "tentative_artifact_validated", detail: { execution_authorized: false, canon_written: false } };
    if (mode === "pause" && index === 3) Object.assign(result, {status:"failed", retryable:false,
      reason_code:"creative_result_rejected", detail:{adoption_required:true,artifact_refs:[],canon_written:false}});
    messages.push({ role: "tool", blocks: [result] });
    projected.push({ role: "assistant", content: "", tool_calls: [{ id, function: { name, arguments: "{}" } }] });
    projected.push({ role: "tool", tool_call_id: id, content: toolResultContent(result) });
  }
  bodies.push(structuredClone({ messages: projected, tools: bodies.at(-1).tools, tool_choice: "auto" }));
  return { bodies, messages, planVersion: mode === "complete" ? 1 : 2, replans:mode === "complete" ? 0 : 1,
    providerCalls: names.length+1, planCase:mode,
    ...(mode === "pause" ? {interruptedCall:{provider_call_ref:"pc-3", provider_run_ref:"pr-3", tool_call_id:"call-3"}} : {}) };
}

// 列的序列化形状与隔离 SQLite 原件一致；确认旧调用用量后，再次只读恢复不能重放。
function ownerLossSnapshots() {
  const completed = { provider_run_id: "pr-character", provider_call_ref: "pc-character" };
  const held = { provider_run_id: "pr-world", provider_call_ref: "pc-world" };
  const plan = { plan_id: "plan", run_ref: "run", version: 1, goal_version: 1,
    steps: [{ step_id: "character", status: "done" }, { step_id: "world", status: "pending" }] };
  const item = { item_id: "one", provider_call_ref: completed.provider_call_ref, body: "  潮汐来时，点灯。\r\n" };
  const pending = { artifact_id: "draft", source_tool_result_ref: "tool-result", payload: { items: [item] } };
  const budget = { steps: 4, execution_steps: 2, provider_calls: 3, tool_calls: 2, replans: 0 };
  const checkpoint = { run_id: "run", plan_ref: "plan", plan_version: 1, completed_step_refs: ["s1"],
    pending_artifact_refs: ["draft"], consumed_budget: budget, status: "running", phase: "executing" };
  const before = {
    checkpoint: "plan-before-owner-loss", at: "2030-01-01T00:00:00Z",
    run: { id: "run", goal_version: 1, plan: JSON.stringify(plan), plan_ref: "plan", plan_version: 1,
      consumed_budget: JSON.stringify(budget), status: "running", phase: "executing", failure_ref: null },
    task: { id: "task", plan_ref: "plan", checkpoint_data: JSON.stringify({ agent_run: checkpoint }),
      consumed_budget: JSON.stringify(budget), status: "RUNNING", phase: "RUNNING" },
    steps: [{ id: "s1", status: "completed", sequence: 1, tool_result_ref: "tool-result" }],
    canonical: [{ run_sequence: 1, role: "assistant", message: JSON.stringify({
      ...completed, blocks: [{ type: "tool_call", call_id: "create", name: "character_design", arguments: { items: [item] } }]
    }) }],
    deliveries: [{ id: "delivery", turn_id: "turn", content: JSON.stringify({
      agent_run_id: "run", turn_result: { adoption_state: { pending: [pending] } }
    }) }],
    provider_runs: [completed, held].map((p, i) => ({ id: p.provider_run_id, provider_call_ref: p.provider_call_ref,
      status: i === 0 ? "completed" : "running", step_id: i === 0 ? "s1" : "s2" })),
    provider_outputs: [{ ...completed, status: "ok" }], dispatches: [completed, held],
    events: [{ sequence: 1, event_type: "artifact_created" }],
    provider_facts: { counts: { provider_runs: 4, llm_records: 3 }, identities: { completed_calls: [completed] } },
  };
  const recovered = structuredClone(before);
  const accounted = { ...budget, provider_calls: 4 };
  Object.assign(recovered.run, { status: "awaiting_author", phase: "stopped", failure_ref: "durable_runtime_not_live", consumed_budget: JSON.stringify(accounted) });
  Object.assign(recovered.task, { status: "PAUSED", phase: "CHECKPOINT", consumed_budget: JSON.stringify(accounted),
    checkpoint_data: JSON.stringify({ agent_run: { ...checkpoint, status: "awaiting_author", phase: "stopped",
      consumed_budget: accounted, stale_resume: true, stale_reason: "durable_runtime_not_live" } }) });
  recovered.events.push({ sequence: 2, event_type: "awaiting_author" });
  recovered.checkpoint = "plan-recovered-owner-loss";
  const after = { ...structuredClone(recovered), checkpoint: "plan-after-owner-loss", at: "2030-01-01T00:00:02Z" };
  return { before, recovered, after };
}

test("后台丢失只结算已派发的调用，交付字节、来源和静止后的证据保持同一份", () => {
  const { before, recovered, after } = ownerLossSnapshots();
  assert.equal(planningOwnerLossStability(before, recovered, after), true);
  const changes = [
    ["候选原字节被去空白", s => { s.deliveries[0].content = s.deliveries[0].content.replace("  潮", "潮"); }],
    ["候选冒用另一份工具结果", s => { s.deliveries[0].content = s.deliveries[0].content.replace("tool-result", "other-result"); }],
    ["旧请求换了 Provider 来源", s => { s.canonical[0].message = s.canonical[0].message.replace("pc-character", "pc-foreign"); }],
    ["自动派发一次", s => { s.dispatches.push({ provider_run_id: "pr-replay", provider_call_ref: "pc-replay" }); }],
    ["未返回的调用多出输出", s => { s.provider_outputs.push({ ...s.dispatches[1], status: "ok" }); }],
    ["回放新增已完成步骤", s => { s.steps.push({ ...s.steps[0], id: "s2" }); }],
    ["替换已签收的计划", s => { s.run.plan = s.run.plan.replace('"version":1', '"version":2'); }],
  ];
  for (const [label, change] of changes) {
    const snapshots = ownerLossSnapshots();
    change(snapshots.recovered);
    change(snapshots.after);
    assert.equal(planningOwnerLossStability(snapshots.before, snapshots.recovered, snapshots.after), false, label);
  }
  for (const key of ["run", "task"]) {
    const s = ownerLossSnapshots();
    const budget = JSON.parse(s.after[key].consumed_budget);
    s.after[key].consumed_budget = JSON.stringify({ ...budget, provider_calls: budget.provider_calls + 1 });
    assert.equal(planningOwnerLossStability(s.before, s.recovered, s.after), false, `只读后重复计费 ${key}`);
  }
  const replayed = ownerLossSnapshots();
  replayed.after.events.push({ sequence: 3, event_type: "run_resumed" });
  assert.equal(planningOwnerLossStability(replayed.before, replayed.recovered, replayed.after), false, "静止期间再次续行");
  const cursor = ownerLossSnapshots();
  for (const s of Object.values(cursor)) {
    const checkpoint = JSON.parse(s.task.checkpoint_data);
    checkpoint.agent_run.agent_plan_cursor = 2;
    s.task.checkpoint_data = JSON.stringify(checkpoint);
  }
  assert.equal(planningOwnerLossStability(cursor.before, cursor.recovered, cursor.after), false, "三份共同伪造游标");
});

function planningPauseFixture() {
  const at = s => new Date(Date.UTC(2026, 11, 3, 2, 0, s)).toISOString();
  const run = {id:"run", work_id:"work", session_id:"session", goal_version:1, plan_version:2};
  const marker = {schema:"b71-planning-control/v1",run_id:"run",work_id:"work",session_id:"session",goal_version:1,
    provider_call_ref:"pc",provider_run_ref:"pr",tool_name:"character_design",tool_call_id:"held"};
  const snapshot = {run:{...run,status:"paused",pending_artifact_refs:[]},
    provider_facts:{counts:{provider_runs:4,llm_records:4},identities:{provider_run_ids:["p1","p2","p3","pr"]}}};
  const command = (name,t) => ({sentAt:at(t),ackAt:at(t+1),sent:{command:name,run_id:run.id},
    ack:{received:true,command:name,run_id:run.id,resolved_run_id:run.id,binding_source:"active_run"}});
  const read = {kind:"explore",status:"pending",step_ref:"read",target_tool_ref:"archive_read",description:"核对已有角色。"};
  const events = [
    {event_type:"plan_drafted",data:{plan_ref:"plan",plan_version:1,plan_steps:[read]}},
    {event_type:"plan_revised",data:{plan_ref:"plan",plan_version:2,plan_steps:[{...read,status:"done"},
      {kind:"act",target_tool_ref:"character_design"},{kind:"act",target_tool_ref:"world_building"}]}},
    {event_type:"interrupt_requested",reasons:["pause_requested"]},
    {event_type:"run_paused"}, {event_type:"run_resumed"}
  ];
  for(const name of ["character_design","world_building"]) {
    events.push({event_type:"gate_decided",step_id:name,data:{decision_type:"allow_tool",decision_ref:"d-"+name,first_blocking_gate:null}},
      {event_type:"tool_admitted",step_id:name,refs:["req-"+name],data:{actions:[{tool_name:name,decision_ref:"d-"+name,ref:"req-"+name}] }});
  }
  events.push({event_type:"run_completed"});
  return {run,marker,release:{...marker,released_at:at(5)},commands:{pause:command("pause",2),resume:command("resume",11)},
    events:events.map((e,index)=>({sequence:index+1,reasons:[],refs:[],data:{},...e})),
    records:[{provider_call_ref:"pc",provider_run_ref:"pr",ts:at(6),response:{status:"ok",
      body:{tool_calls:[{id:"held",name:"character_design"}]}}}],
    appRecords:[{event:"provider_gateway.complete.start",timestamp:at(1)}],
    paused:{...structuredClone(snapshot),at:at(8)},beforeResume:{...structuredClone(snapshot),at:at(10)},visible:"已暂停\n继续"};
}

test("计划的暂停与继续须绑定在途真实调用、同 run 回执、停等快照与两次实际工具准入", () => {
  const evaluate = input => planningPauseEvidence(input).checks;
  assert.ok(Object.values(evaluate(planningPauseFixture())).every(Boolean));
  for(const [key,mutate] of [
    ["planning_native_pause_resume_ack", f=>{f.commands.resume.ack.resolved_run_id="foreign";}],
    ["planning_native_pause_resume_ack", f=>{f.commands.pause=null;}],
    ["held_character_call_released_after_pause", f=>{f.marker.provider_call_ref="foreign";}],
    ["held_character_call_released_after_pause", f=>{f.release.tool_call_id="foreign";}],
    ["held_character_call_released_after_pause", f=>{f.records[0].response.body.tool_calls[0].name="world_building";}],
    ["held_character_call_released_after_pause", f=>{f.release.released_at=f.commands.pause.sentAt;}],
    ["cooperative_pause_resumes_without_false_terminal", f=>{f.events.splice(3,0,{event_type:"run_failed",sequence:3.5});}],
    ["cooperative_pause_resumes_without_false_terminal", f=>{f.events[4].sequence=3;}],
    ["paused_plan_checkpoint_preserved", f=>{f.paused.run.goal_version=2;}],
    ["paused_plan_checkpoint_preserved", f=>{f.beforeResume.run.pending_artifact_refs=["invented"];}],
    ["paused_interval_has_no_provider_activity", f=>{f.beforeResume.provider_facts.counts.provider_runs++;}],
    ["paused_interval_has_no_provider_activity", f=>{f.appRecords[0].timestamp=f.paused.at;}],
    ["completed_read_prefix_survives_plan_revision", f=>{f.events[1].data.plan_steps[0].description="另一个步骤";}],
    ["resumed_creative_tools_pass_their_own_gates", f=>{f.events[6].data.actions[0].decision_ref="unrelated";}],
    ["resumed_creative_tools_pass_their_own_gates", f=>{f.events[6].sequence=3;}],
  ]) {
    const fixture=planningPauseFixture();mutate(fixture);
    assert.equal(evaluate(fixture)[key],false,key);
  }
});

test("暂停前已返回但尚未准入的原生候选只记一次拒收和实际调用", () => {
  const check = fixture => planningProtocolEvidence(fixture).checks;
  const fixture = planningFixture("pause");
  const accepted = check(fixture);
  assert.equal(accepted.canonical_exchanges_closed, true);
  assert.equal(accepted.planning_stage_order, true);
  assert.equal(accepted.provider_budget_matches_requests, true);
  for (const change of [
    f=>{f.interruptedCall.provider_run_ref="other";},f=>{f.interruptedCall.tool_call_id="call-4";},
    f=>{f.messages.find(m=>m.blocks[0].status==="failed").blocks[0].status="passed";},
    f=>{f.messages.find(m=>m.blocks[0].status==="failed").blocks[0].detail.artifact_refs=["invented"];},
  ]) {
    const f=structuredClone(fixture);change(f);assert.equal(check(f).canonical_exchanges_closed,false);
  }
  assert.equal(check({...fixture,providerCalls:6}).provider_budget_matches_requests,false);
  const complete = planningFixture("complete");
  assert.equal(check(complete).complete_plan_needs_no_revision, true);
  assert.equal(check({...complete,replans:1}).complete_plan_needs_no_revision,false);
});

test("计划说明与定义和模型来自同一响应，候选的真实 gate、工具回执和字节逐件对应", () => {
  const narrative="先查，再设计。";
  const step={step_id:"character",kind:"act",description:"设计角色",target_tool_ref:"character_design"};
  const source={provider_call_ref:"pc-plan",provider_run_ref:"pr-plan",provider_output_ref:"pr-plan",
    tool_call_name:"agent_plan_draft",narrative_hash:createHash("sha256").update(narrative).digest("hex"),
    source_byte_range:{start:0,length:Buffer.byteLength(narrative)}};
  const item={item_id:"item",title:"角色",body:"原文",rationale:null};
  const artifact={artifact_id:"candidate",artifact_type:"character_seed",adoption_status:"TENTATIVE",
    source_tool_result_ref:"tr",payload:{items:[{...item,provider_call_ref:"pc-character"}]}};
  const {step_id,...definition}=step;
  const f={expectedTools:["character_design"],events:[
    {sequence:1,event_type:"plan_drafted",data:{author_narrative_source:source,author_narrative:narrative,
      plan_steps:[{...definition,step_ref:step_id,status:"pending"}]}},
    {sequence:2,event_type:"gate_decided",step_id:"s",data:{decision_ref:"d",decision_type:"allow_tool",first_blocking_gate:null}},
    {sequence:3,event_type:"tool_admitted",step_id:"s",refs:["tq"],data:{actions:[{ref:"tq",decision_ref:"d",tool_name:"character_design"}]}},
    {sequence:4,event_type:"tool_completed",step_id:"s",data:{tool_result_ref:"tr",tool_name:"character_design"}},
    {sequence:5,event_type:"artifact_created",refs:["candidate"]}],
    records:[{provider_call_ref:"pc-plan",provider_run_ref:"pr-plan",response:{status:"ok",body:{tool_calls:[{
      name:"agent_plan_draft",arguments:{author_reasoning:narrative,plan:{steps:[step]}}}]}}},
      {provider_call_ref:"pc-character",response:{status:"ok",body:{tool_calls:[{name:"character_design",arguments:{items:[item]}}]}}}],
    results:[{adoption_state:{pending:[artifact]},trace_summary:{decision_ref:"d"},
      tool_result:{status:"succeeded",tool_name:"character_design",tool_result_id:"tr"},
      truthfulness:{production_write_performed:false,artifact_adopted:false}}]};
  assert.ok(Object.values(planningCreativeDeliveryChecks(f)).every(Boolean));
  for(const [key,mutate] of [
    ["all_plan_narratives_are_actual_native_responses", a=>{a.events[0].data.author_narrative+=" ";}],
    ["all_plan_narratives_are_actual_native_responses", a=>{a.events[0].data.author_narrative_source.provider_output_ref="foreign";}],
    ["all_plan_narratives_are_actual_native_responses", a=>{a.events[0].data.plan_steps[0].description="替换";}],
    ["each_plan_delivery_has_gate_tool_result_and_exact_native_bytes", a=>{a.events[1].data.first_blocking_gate="denied";}],
    ["each_plan_delivery_has_gate_tool_result_and_exact_native_bytes", a=>{a.events[3].step_id="other";}],
    ["each_plan_delivery_has_gate_tool_result_and_exact_native_bytes", a=>{a.events[4].refs=["other"]; }],
    ["each_plan_delivery_has_gate_tool_result_and_exact_native_bytes", a=>{a.results[0].truthfulness.artifact_adopted=true;}],
    ["each_plan_delivery_has_gate_tool_result_and_exact_native_bytes", a=>{a.records[1].response.body.tool_calls[0].arguments.items[0].body+=" ";}],
  ]) {const a=structuredClone(f);mutate(a);assert.equal(planningCreativeDeliveryChecks(a)[key],false,key);}
});

function planSteerFixture() {
  const f=planningPauseFixture();
  const at=n=>new Date(Date.UTC(2026,11,3,2,0,n)).toISOString();
  const run={...f.run,goal_version:2,plan_version:1,status:"completed",consumed_budget:'{"provider_calls":5}'};
  const marker={...f.marker,tool_name:"world_building",provider_call_ref:"pc3",provider_run_ref:"pr3",tool_call_id:"c3"};
  const release={...marker,released_at:at(7)};
  const command={sentAt:at(5),ackAt:at(6),sent:{command:"steer",run_id:"run",work_id:"work",session_id:"session",
    text:STOP_WORLD_MESSAGE,turn_id:"steer-msg",expected_goal_version:1},
    ack:{command:"steer",received:true,run_id:"run",resolved_run_id:"run",binding_source:"explicit_steer",
      goal_version:2,turn_id:"steer-msg",source_turn_ref:"new-goal"}};
  const role={artifact_id:"role",artifact_type:"character_seed",adoption_status:"TENTATIVE",
    source_tool_result_ref:"tr-role",payload:{items:[{body:"保留的角色。"}]}};
  const delivered={turn_id:"role-turn",adoption_state:{pending:[role]}};
  const completed={turn_id:"new-goal",assistant_message:{text:"已按调整保留角色并停止世界设定。"}};
  const records=["agent_plan_draft","judgment_decision","character_design","world_building",null].map((name,i)=>({
    provider_call_ref:"pc"+i,provider_run_ref:"pr"+i,ts:at(i===3?8:i+1),request_body:{run:{
      run_id:"run",profile_ref:"judgment_loop_v1",goal:{version:i===4?2:1}},messages:[]},
    response:{status:"ok",body:{content:name?"":completed.assistant_message.text,tool_calls:name?[{id:"c"+i,name}]:[]}}}));
  const current=records[4].request_body;
  Object.assign(current.run.goal,{source_ref:"new-goal",text:STOP_WORLD_MESSAGE});
  current.messages=[
    {role:"assistant",provider_call_ref:"pc3",provider_run_ref:"pr3",blocks:[{type:"tool_call",name:"world_building",call_id:"c3"}]},
    {role:"tool",blocks:[{type:"validation_result",call_id:"c3",status:"failed",reason_code:"creative_result_rejected",
      retryable:false,detail:{canon_written:false,artifact_refs:[]}}]},
    {role:"user",provenance:"author",source_refs:[{ref:"new-goal"}],blocks:[{text:STOP_WORLD_MESSAGE}]},
    {role:"scope_update",blocks:[{content:{goal:{source_input_ref:"new-goal",version:2},operation:{}}}]}
  ];
  return {run,pendingIds:["role"],records,results:[delivered,completed],completed,marker,release,command,
    events:[{event_type:"artifact_created",sequence:5,reasons:[],data:{}},
      {event_type:"plan_adjusted",sequence:6,reasons:["steer_requested"],data:{}},
      {event_type:"evaluation_made",sequence:7,reasons:["goal_version_superseded"],data:{goal_version:1,current_goal_version:2}},
      {event_type:"run_completed",sequence:8,reasons:[],data:{goal_version:2}}],
    before:{at:at(4),run:{...run,status:"running",goal_version:1,pending_artifact_refs:["role"]}},
    after:{at:at(10),run:{...run,pending_artifact_refs:["role"]}},storedCandidate:{turn_result:structuredClone(delivered)},
    visible:STOP_WORLD_MESSAGE+"\n"+completed.assistant_message.text};
}

test("目标在途换代必须保住原候选字节，迟到世界设定只能留下失败的原生回执", () => {
  const checks=f=>planningSteerEvidence(f).checks;
  assert.ok(Object.values(checks(planSteerFixture())).every(Boolean));
  for(const [key,change] of [
    ["explicit_steer_reaches_held_world_call", f=>{f.command.ack.run_id="foreign";}],
    ["explicit_steer_reaches_held_world_call", f=>{f.marker.tool_call_id="foreign";}],
    ["source_character_survives_goal_change", f=>{f.storedCandidate=null;}],
    ["source_character_survives_goal_change", f=>{f.pendingIds=[];}],
    ["source_character_survives_goal_change", f=>{f.results[0].adoption_state.pending=[];}],
    ["source_character_survives_goal_change", f=>{f.storedCandidate.turn_result.adoption_state.pending[0].artifact_type="world_setting";}],
    ["source_character_survives_goal_change", f=>{f.before.run.pending_artifact_refs=[];}],
    ["source_character_survives_goal_change", f=>{f.before.run.work_id="other";}],
    ["source_character_survives_goal_change", f=>{f.after.run.session_id="other";}],
    ["source_character_survives_goal_change", f=>{f.storedCandidate.turn_result.adoption_state.pending[0].payload.items[0].body+=" ";}],
    ["superseded_world_has_no_business_effect", f=>{f.events.push({event_type:"tool_admitted",data:{actions:[{tool_name:"world_building"}]}});}],
    ["superseded_world_has_no_business_effect", f=>{f.events[2].data.current_goal_version=1;}],
    ["late_native_world_preserved_as_rejected_in_next_request", f=>{f.records[4].request_body.messages[1].blocks[0].status="passed";}],
    ["late_native_world_preserved_as_rejected_in_next_request", f=>{f.records[4].request_body.messages[1].blocks[0].call_id="other";}],
    ["current_goal_replies_to_exact_author_text", f=>{f.records[4].request_body.messages[3].blocks[0].content.operation.current_plan={version:1};}],
    ["current_goal_replies_to_exact_author_text", f=>{f.records[4].request_body.messages[2].blocks[0].text="另一请求";}],
    ["current_goal_replies_to_exact_author_text", f=>{f.completed.assistant_message.text="改写的答复";}],
    ["all_observed_calls_match_goal_versions_and_budget", f=>{f.run.consumed_budget='{"provider_calls":4}';}],
  ]) {const f=planSteerFixture();change(f);assert.equal(checks(f)[key],false,key);}
});

function planningResponseRejectionFixture() {
  const fixture = planningFixture();
  const refs = { provider_call_ref: "pcall-planning-rejected", provider_run_ref: "prun-planning-rejected" };
  const block = {
    type: "validation_result", status: "failed", reason_code: "native_tool_call_required",
    detail: { message: "本次响应未通过接收，未作为作者回复发布；仍在处理原作者输入。\n请使用现有计划工具。" },
    retryable: true, budget_after: { exchange: { provider_call_budget: 2, provider_call_count: 1 } },
  };
  const source = { role: "assistant", provenance: "model", ...refs,
    blocks: [{ type: "text", text: "  这是一份尚未调用工具的首稿。\r\n" }] };
  const notice = { role: "application_notice", provenance: "application", ...refs, blocks: [block] };
  const envelope = {
    ok: false,
    data: { type: block.type, status: block.status, reason_code: block.reason_code, detail: block.detail },
    error_code: block.reason_code, message: block.detail.message,
    retryable: true, observation_ref: null, budget_after: block.budget_after,
  };
  const wirePair = [
    { role: "assistant", content: source.blocks[0].text },
    { role: "user", content: "【应用数据 · application_notice · 非作者原话】\n" + JSON.stringify(envelope) },
  ];
  // 首次请求真的产生失败响应；重试及后续四阶段完整带回这份事实。
  const initialRequest = structuredClone(fixture.bodies[0]);
  for (const body of fixture.bodies) body.messages.splice(1, 0, ...structuredClone(wirePair));
  fixture.bodies.unshift(initialRequest);
  fixture.providerCalls = 7;
  fixture.messages[0].provenance = "author";
  fixture.messages[0].source_refs = [{ ref: "author-planning-r08" }];
  fixture.messages.splice(1, 0, source, notice);
  const owner = { workspace_id: "ws-planning", work_id: "work-planning", session_id: "session-planning",
    run_id: "run-planning", parent_turn_ref: "author-planning-r08" };
  fixture.messages.forEach((message, index) => {
    message.provenance ??= message.role === "tool" ? "tool_result" : "model";
    message.canonical_ref = { ...owner, run_sequence: index + 1, run_status: "completed" };
  });
  return fixture;
}

test("R08 planning response rejection: 第七次真实调用可读，固定六调用场景仍明确预算失败", () => {
  const fixture = planningResponseRejectionFixture();
  const original = structuredClone(fixture);
  let result;
  assert.doesNotThrow(() => { result = planningProtocolEvidence(fixture); });
  assert.equal(result.measured.request_count, 7);
  assert.equal(result.measured.provider_calls, 7);
  assert.deepEqual(result.measured.canonical_calls, [
    { id: "call-0", name: "agent_plan_draft" },
    { id: "call-1", name: "judgment_decision" },
    { id: "call-2", name: "agent_plan_revision" },
    { id: "call-3", name: "character_design" },
    { id: "call-4", name: "world_building" },
  ]);
  assert.equal(result.checks.canonical_exchanges_closed, true);
  assert.equal(result.checks.plan_validation_does_not_authorize_execution, true);
  assert.equal(result.checks.provider_budget_matches_requests, false);
  assert.equal(result.checks.canonical_history_matches_requests, false);
  assert.equal(result.checks.planning_request_prefix, false);
  assert.deepEqual(fixture, original);
});

test("R08 planning response rejection: 错绑或重复typed回执不能按非工具消息跳过校验", () => {
  for (const mutate of [
    fixture => { fixture.messages[2].provider_run_ref = "another-provider-run"; },
    fixture => { fixture.messages.splice(3, 0, structuredClone(fixture.messages[2])); },
  ]) {
    const fixture = planningResponseRejectionFixture();
    mutate(fixture);
    assert.throws(() => planningProtocolEvidence(fixture), /invalid_planning_evidence/);
  }
});

test("R08 planning response rejection: 原生tool结果缺call_id仍失败，不把缺失当作响应回执", () => {
  const fixture = planningFixture();
  delete fixture.messages[2].blocks[0].call_id;
  assert.throws(() => planningProtocolEvidence(fixture), /invalid_planning_evidence/);
});

test("计划→重规划→两个独立创作请求保持历史并逐call闭合", () => {
  const { checks } = planningProtocolEvidence(planningFixture());
  assert.equal(checks.planning_stage_order, true);
  assert.equal(checks.planning_request_prefix, true);
  assert.equal(checks.planning_stage_tools, true);
  assert.equal(checks.canonical_history_matches_requests, true);
  assert.equal(checks.canonical_exchanges_closed, true);
  assert.equal(checks.plan_revision_committed_once, true);
  assert.equal(checks.provider_budget_matches_requests, true);
});

test("新请求删除或改写任何前序消息必须失败", () => {
  for (const mutate of [
    (fixture) => fixture.bodies[3].messages.splice(1, 1),
    (fixture) => { fixture.bodies[3].messages[0].content = "被改写的作者输入"; },
  ]) {
    const fixture = planningFixture(); mutate(fixture);
    assert.equal(planningProtocolEvidence(fixture).checks.planning_request_prefix, false);
  }
});

test("阶段倒序、开放历史工具或错绑tool_choice必须失败", () => {
  const reordered = planningFixture();
  [reordered.bodies[1], reordered.bodies[2]] = [reordered.bodies[2], reordered.bodies[1]];
  assert.equal(planningProtocolEvidence(reordered).checks.planning_stage_order, false);
  for (const mutate of [
    (fixture) => fixture.bodies[3].tools.push({ function: { name: "agent_plan_draft" } }),
    (fixture) => { fixture.bodies[3].tool_choice = { type: "function", function: { name: "agent_plan_revision" } }; },
  ]) {
    const fixture = planningFixture(); mutate(fixture);
    assert.equal(planningProtocolEvidence(fixture).checks.planning_stage_tools, false);
  }
});

test("缺失、重复、错绑或跨scope的原生结果不能冒充已闭合", () => {
  for (const mutate of [
    (fixture) => fixture.messages.pop(),
    (fixture) => fixture.messages.push(structuredClone(fixture.messages.at(-1))),
    (fixture) => { fixture.messages.at(-1).blocks[0].call_id = "unknown-call"; },
    (fixture) => fixture.messages.splice(2, 0, { role: "scope_update", blocks: [{ type: "text", text: "过早切阶段" }] }),
    (fixture) => { fixture.messages.at(-1).blocks[0].status = "failed"; },
  ]) {
    const fixture = planningFixture(); mutate(fixture);
    assert.equal(planningProtocolEvidence(fixture).checks.canonical_exchanges_closed, false);
  }
});

test("durable不能丢失、重排或虚构实际请求中的call_id", () => {
  for (const mutate of [
    (fixture) => { fixture.messages[1].blocks[0].call_id = "invented"; },
    (fixture) => fixture.messages.splice(1, 2),
    (fixture) => { fixture.messages[3].blocks[0].name = "agent_plan_draft"; },
  ]) {
    const fixture = planningFixture(); mutate(fixture);
    assert.equal(planningProtocolEvidence(fixture).checks.canonical_history_matches_requests, false);
  }
});

test("版本、重规划预算、实际调用数不得以默认值或空证据代签", () => {
  for (const patch of [{ planVersion: 1 }, { replans: 0 }, { replans: 2 }]) {
    assert.equal(planningProtocolEvidence({ ...planningFixture(), ...patch }).checks.plan_revision_committed_once, false);
  }
  assert.equal(planningProtocolEvidence({ ...planningFixture(), providerCalls: 5 }).checks.provider_budget_matches_requests, false);
  const empty = planningProtocolEvidence({ bodies: [], messages: [], planVersion: 2, replans: 1, providerCalls: 0 });
  assert.equal(empty.checks.planning_stage_order, false);
  assert.equal(empty.checks.canonical_exchanges_closed, false);
});


test("计划校验不能被改成执行批准或canon写入证明", () => {
  const fixture = planningFixture();
  assert.equal(planningProtocolEvidence(fixture).checks.plan_validation_does_not_authorize_execution, true);
  fixture.messages[6].blocks[0].detail.execution_authorized = true;
  assert.equal(planningProtocolEvidence(fixture).checks.plan_validation_does_not_authorize_execution, false);
});

test("Why 观察窗按发生时间拒绝新Provider调用，未知时间也不能签PASS", () => {
  const before = "2026-11-01T08:00:00.000Z";
  const during = "2026-11-01T08:00:02.000Z";
  const interval = {
    appRecords: [{ event: "provider_gateway.complete.start", timestamp: before }],
    llmRecords: [{ ts: before }],
    start: "2026-11-01T08:00:01.000Z", end: "2026-11-01T08:00:03.000Z",
  };
  assert.equal(providerFreeInterval(interval), true);
  assert.equal(providerFreeInterval({ ...interval, llmRecords: [{ ts: during }] }), false);
  assert.equal(providerFreeInterval({ ...interval, appRecords: [{ event: "provider_gateway.complete.start", timestamp: during }] }), false);
  assert.equal(providerFreeInterval({ ...interval, llmRecords: [{}] }), false);
  assert.equal(providerFreeInterval({ ...interval, appRecords: [] }), false);
  assert.equal(providerFreeInterval({ ...interval, end: before }), false);
});

test("空调用号、重复模型调用、空结果块和非结果块均不能闭合", () => {
  const mutations = [
    (fixture) => { fixture.messages[1].blocks[0].call_id = ""; fixture.messages[2].blocks[0].call_id = ""; },
    (fixture) => fixture.messages.push(structuredClone(fixture.messages[1])),
    (fixture) => fixture.messages.splice(2, 0, { role: "tool", blocks: [] }),
    (fixture) => fixture.messages.splice(2, 0, { role: "tool", blocks: [{ type: "text", text: "伪装结果" }] }),
  ];
  for (const mutate of mutations) {
    const fixture = planningFixture(); mutate(fixture);
    assert.equal(planningProtocolEvidence(fixture).checks.canonical_exchanges_closed, false);
  }
});

test("同样长的重复请求不是严格追加，缺失选择与校验权限字段也不能代签", () => {
  const repeated = planningFixture();
  repeated.bodies[3].messages = structuredClone(repeated.bodies[2].messages);
  assert.equal(planningProtocolEvidence(repeated).checks.planning_request_prefix, false);
  for (const choice of [undefined, { type: "other" }]) {
    const fixture = planningFixture(); fixture.bodies[3].tool_choice = choice;
    assert.equal(planningProtocolEvidence(fixture).checks.planning_stage_tools, false);
  }
  const missing = planningFixture(); delete missing.messages[6].blocks[0].detail;
  assert.equal(planningProtocolEvidence(missing).checks.plan_validation_does_not_authorize_execution, false);
});

test("原生通用工具形状可读，但显式空名称不能被备用名称掩盖", () => {
  const fixture = planningFixture();
  for (const body of fixture.bodies) {
    body.tools = body.tools.map((tool) => ({ name: tool.function.name }));
    for (const message of body.messages) {
      if (message.tool_calls) message.tool_calls = message.tool_calls.map((call) => ({ id: call.id, name: call.function.name }));
    }
  }
  assert.equal(planningProtocolEvidence(fixture).checks.planning_stage_tools, true);
  assert.equal(planningProtocolEvidence(fixture).checks.canonical_history_matches_requests, true);
  fixture.bodies[1].tools[0].function = { name: "" };
  assert.equal(planningProtocolEvidence(fixture).checks.planning_stage_tools, false);
  fixture.bodies[2].messages[1].tool_calls[0].function = { name: "" };
  assert.equal(planningProtocolEvidence(fixture).checks.canonical_history_matches_requests, false);
});

test("Why边界时刻发生调用仍算新增；未知时间边界不得忽略", () => {
  const interval = {
    appRecords: [{ event: "provider_gateway.complete.start", timestamp: "2026-11-01T08:00:00.000Z" }],
    llmRecords: [{ ts: "2026-11-01T08:00:00.000Z" }],
    start: "2026-11-01T08:00:01.000Z", end: "2026-11-01T08:00:03.000Z",
  };
  for (const ts of [interval.start, interval.end]) {
    assert.equal(providerFreeInterval({ ...interval, llmRecords: [{ ts }] }), false);
  }
  assert.equal(providerFreeInterval({ ...interval, end: interval.start }), true);
  assert.equal(providerFreeInterval({ ...interval, start: "unknown", end: "2026-10-31T08:00:00.000Z" }), false);
  assert.equal(providerFreeInterval({ ...interval, end: "unknown" }), false);
});

test("首判断请求必须真实开放判断与单工具计划且选择auto", () => {
  for (const mutate of [
    (fixture) => { fixture.bodies[0].tools = []; },
    (fixture) => { fixture.bodies[0].tools[0].function.name = "reply"; },
    (fixture) => { fixture.bodies[0].tools[1].function.name = "reply"; },
    (fixture) => { fixture.bodies[0].tool_choice = "none"; },
    (fixture) => { fixture.bodies[0].tool_choice = { type: "function", function: { name: "judgment_decision" } }; },
  ]) {
    const fixture = planningFixture(); mutate(fixture);
    assert.equal(planningProtocolEvidence(fixture).checks.planning_stage_tools, false);
  }
});

test("原生证据错误类型在入口统一拒绝，不能被空数组fallback吞掉", () => {
  for (const mutate of [
    (fixture) => { fixture.bodies = false; },
    (fixture) => { fixture.messages = {}; },
    (fixture) => { fixture.bodies[0].messages = false; },
    (fixture) => { fixture.bodies[0].tools = false; },
    (fixture) => { fixture.messages[0].blocks = false; },
    (fixture) => { fixture.bodies[1].messages[1].tool_calls = {}; },
    (fixture) => { fixture.bodies[1].tools[0].function = false; },
    (fixture) => { fixture.bodies[1].messages[1].tool_calls[0].id = 1; },
    (fixture) => { fixture.messages[1].blocks[0].name = false; },
    (fixture) => { fixture.messages[2].blocks[0].detail = false; },
    (fixture) => { fixture.messages[1].blocks[0].call_id = 7; },
    (fixture) => { fixture.bodies[3].tool_choice = { type: "function" }; },
  ]) {
    const fixture = planningFixture(); mutate(fixture);
    assert.throws(() => planningProtocolEvidence(fixture), /invalid_planning_evidence/);
  }
});

test("实际wire结果错绑不能用正确的durable结果代签", () => {
  const fixture = planningFixture();
  for (const body of fixture.bodies) {
    for (const message of body.messages) {
      if (message.role === "tool" && message.tool_call_id === "call-0") {
        message.tool_call_id = "foreign-call";
      }
    }
  }
  assert.equal(planningProtocolEvidence(fixture).checks.canonical_history_matches_requests, false);
});

test("请求内工具调用不能冒充user，结果data不能重复承载call身份", () => {
  for (const mutate of [
    (message) => { message.role = "user"; },
  ]) {
    const fixture = planningFixture(); mutate(fixture.bodies[1].messages[1]);
    assert.throws(() => planningProtocolEvidence(fixture), /invalid_planning_evidence/);
  }
  const fixture = planningFixture();
  const result = fixture.bodies[1].messages[2];
  const envelope = JSON.parse(result.content);
  envelope.data.call_id = "wrong";
  result.content = JSON.stringify(envelope);
  assert.throws(() => planningProtocolEvidence(fixture), /invalid_planning_evidence/);
});

test("主 Agent 每轮均使用 auto，拒绝具名强制、required、none 与缺失选择", () => {
  for (let index = 0; index < 6; index++) {
    for (const choice of ["agent_plan_revision", "required", "none", null, "", "AUTO",
      { type: "function", function: { name: "character_design" } }]) {
      const fixture = planningFixture(); fixture.bodies[index].tool_choice = choice;
      assert.equal(planningProtocolEvidence(fixture).checks.planning_stage_tools, false);
    }
    const fixture = planningFixture(); delete fixture.bodies[index].tool_choice;
    assert.equal(planningProtocolEvidence(fixture).checks.planning_stage_tools, false);
  }
});

test("实际请求的校验内容必须来自持久原生结果，不只比call_id和status", () => {
  const fixture = planningFixture();
  for (const body of fixture.bodies) {
    for (const message of body.messages) {
      if (message.role === "tool" && message.tool_call_id === "call-2") {
        const payload = JSON.parse(message.content);
        payload.data.detail.execution_authorized = true;
        message.content = JSON.stringify(payload);
      }
    }
  }
  assert.equal(planningProtocolEvidence(fixture).checks.canonical_history_matches_requests, false);
});

const uuidFromHex = (hex) =>
  `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
const bytesFromHex = (hex) => Buffer.from(hex, "hex");

test("真实 TEXT 列中的 16-byte UUID 在捕获边界无损投影，旧 JS 解码仍拒绝", () => {
  const dir = fs.mkdtempSync(path.join(runScope.workDir, "b71-canon-capture-"));
  const dbFile = path.join(dir, "database", "ai_novel_studio_test.sqlite3");
  fs.mkdirSync(path.dirname(dbFile), { recursive: true });
  const memory = "11111111-1111-4111-8111-111111111111";
  const work = "22222222-2222-4222-8222-222222222222";
  const memoryHex = memory.replaceAll("-", "");
  const workHex = work.replaceAll("-", "");
  // 真实失败形状：SQLite TEXT 列存 16 原始字节，含非法 UTF-8 与 NUL。
  const rawLogHex = "ff004142434445464748494a4b4c4d4e";
  const rawLogId = uuidFromHex(rawLogHex);
  const legalLogId = "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb";
  const legalTaskId = "cccccccc-cccc-4ccc-8ccc-cccccccccccc";
  const blobLogHex = "dddddddddddd4ddd8ddddddddddddddd";
  const blobLogId = uuidFromHex(blobLogHex);
  const blobConversationHex = "eeeeeeeeeeee4eee8eeeeeeeeeeeeeee";
  const columns = "id, memory_id, work_id, task_id, conversation_id, reference_scene, " +
    "reference_reason, inserted_at, future_note, future_blob";
  try {
    const db = new DatabaseSync(dbFile);
    try {
      db.exec("PRAGMA journal_mode = DELETE");
      for (const table of CANON_TABLES) {
        if (table === "memory_items") {
          db.exec(
            "CREATE TABLE memory_items (id TEXT PRIMARY KEY, work_id TEXT, content TEXT, " +
              "reference_count INTEGER, last_referenced_at TEXT, future_column TEXT)",
          );
          db.prepare(
            "INSERT INTO memory_items (id, work_id, content, reference_count, last_referenced_at, future_column) " +
              "VALUES (?, ?, ?, ?, ?, ?)",
          ).run(memory, work, "作者已采纳的章计划", 1, null, "unknown-canon-column");
        } else if (table === "chapters") {
          db.exec(
            "CREATE TABLE chapters (id TEXT PRIMARY KEY, work_id TEXT, volume_id TEXT, title TEXT, " +
              "seq INTEGER, status TEXT, inserted_at TEXT, updated_at TEXT, summary TEXT, plan_direction TEXT)",
          );
          db.prepare(
            "INSERT INTO chapters (id, work_id, title, seq, status, inserted_at, updated_at, summary, plan_direction) " +
              "VALUES (?, ?, ?, 1, 'PLANNED', ?, ?, '', ?)",
          ).run(
            "chapters-row",
            work,
            "第01章",
            "2026-11-01T08:00:00.000000Z",
            "2026-11-01T08:00:00.000000Z",
            JSON.stringify({ chapter_role: "开篇" }),
          );
        } else {
          db.exec(`CREATE TABLE ${table} (id TEXT PRIMARY KEY, title TEXT)`);
          db.prepare(`INSERT INTO ${table} (id, title) VALUES (?, ?)`).run(`${table}-row`, table);
        }
      }
      db.exec(
        "CREATE TABLE memory_reference_logs (id TEXT, memory_id TEXT, work_id TEXT, task_id TEXT, " +
          "conversation_id TEXT, reference_scene TEXT, reference_reason TEXT, inserted_at TEXT, " +
          "future_note TEXT, future_blob BLOB)",
      );
      db.prepare(
        `INSERT INTO memory_reference_logs (${columns}) VALUES ` +
          "(CAST(? AS TEXT), CAST(? AS TEXT), CAST(? AS TEXT), ?, ?, ?, ?, ?, ?, ?)",
      ).run(
        bytesFromHex(rawLogHex),
        bytesFromHex(memoryHex),
        bytesFromHex(workHex),
        null,
        null,
        "dialogue_context",
        "dialogue context recall",
        "2026-11-01 08:00:01.000000",
        "未知原值",
        Buffer.from([1, 2, 255]),
      );
      db.prepare(
        `INSERT INTO memory_reference_logs (${columns}) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      ).run(
        legalLogId,
        memory,
        work,
        legalTaskId,
        null,
        "dialogue_context",
        "dialogue context recall",
        "2026-11-01 08:00:02.000000",
        "合法文本",
        null,
      );
      db.prepare(
        `INSERT INTO memory_reference_logs (${columns}) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      ).run(
        bytesFromHex(blobLogHex),
        bytesFromHex(memoryHex),
        bytesFromHex(workHex),
        null,
        bytesFromHex(blobConversationHex),
        "dialogue_context",
        "dialogue context recall",
        "2026-11-01 08:00:03.000000",
        "BLOB行",
        Buffer.from([9, 8, 7]),
      );

      const rawShape = db.prepare(
        "SELECT typeof(id) AS storage, length(CAST(id AS BLOB)) AS byte_length, hex(id) AS hex " +
          "FROM memory_reference_logs WHERE inserted_at = ?",
      ).get("2026-11-01 08:00:01.000000");
      assert.equal(rawShape.storage, "text");
      assert.equal(rawShape.byte_length, 16);
      assert.equal(rawShape.hex, rawLogHex.toUpperCase());
      const rawRows = db.prepare("SELECT * FROM memory_reference_logs ORDER BY inserted_at, id").all();
      assert.notEqual(rawRows[0].id, rawLogId);
      assert.throws(
        () => buildAuthoringCanonSnapshot({
          tables: Object.fromEntries(
            CANON_TABLES.map((table) => [table, db.prepare(`SELECT * FROM ${table} ORDER BY id`).all()]),
          ),
          referenceLogs: rawRows,
          at: "2026-11-01T08:00:10.000Z",
        }),
        (error) => error.message ===
          "invalid_authoring_canon_snapshot: memory_reference_logs[0].id must be a UUID",
      );
    } finally {
      db.close();
    }

    const value = planningCanonSnapshot(dir);
    assert.deepEqual(Object.keys(value.tables).sort(), [...CANON_TABLES].sort());
    assert.equal(value.tables.author_action_receipts.row_count, 1);
    assert.equal(value.memory_items[memory].reference_count, 1);
    assert.deepEqual(
      value.memory_reference_logs.map((log) => log.id),
      [rawLogId, legalLogId, blobLogId],
    );
    const logs = new Map(value.memory_reference_logs.map((log) => [log.id, log]));
    const rawLog = logs.get(rawLogId);
    assert.equal(rawLog.memory_id, memory);
    assert.equal(rawLog.work_id, work);
    assert.equal(rawLog.task_id, null);
    assert.equal(rawLog.conversation_id, null);
    assert.equal(rawLog.future_note, "未知原值");
    assert.deepEqual(rawLog.future_blob, { $blob: "0102ff" });
    const legalLog = logs.get(legalLogId);
    assert.equal(legalLog.memory_id, memory);
    assert.equal(legalLog.work_id, work);
    assert.equal(legalLog.task_id, legalTaskId);
    assert.equal(legalLog.conversation_id, null);
    assert.equal(legalLog.future_note, "合法文本");
    assert.equal(legalLog.future_blob, null);
    const blobLog = logs.get(blobLogId);
    assert.equal(blobLog.memory_id, memory);
    assert.equal(blobLog.work_id, work);
    assert.equal(blobLog.task_id, null);
    assert.equal(blobLog.conversation_id, uuidFromHex(blobConversationHex));
    assert.equal(blobLog.future_note, "BLOB行");
    assert.deepEqual(blobLog.future_blob, { $blob: "090807" });
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

// ── §16.9 三 consumer 使用已绑定请求集合，而不是 parent turn 字符串 ─────────────
const CALL_RUN = "run-call";
const CALL_WORK = "work-call";
const CALL_WORKSPACE = "workspace-call";
const CALL_SESSION = "session-call";
const CALL_PARENT = "turn-call";

const callScope = {
  run_id: CALL_RUN,
  workspace_id: CALL_WORKSPACE,
  work_id: CALL_WORK,
  session_id: CALL_SESSION,
  parent_turn_ref: CALL_PARENT,
};

const callRun = (n) => ({
  id: `prun-${n}`,
  provider_call_ref: `pcall-${n}`,
  agent_run_id: CALL_RUN,
  workspace_id: CALL_WORKSPACE,
  work_id: CALL_WORK,
  session_id: CALL_SESSION,
  parent_turn_ref: CALL_PARENT,
  status: "completed",
});

const wireBody = (messages, names) => ({
  messages,
  tools: names.map((name) => ({ type: "function", function: { name } })),
});
const wireCall = (id, name) => ({ id, function: { name, arguments: "{}" } });
const wireAssistant = (calls) => ({ role: "assistant", tool_calls: calls });
const wireTool = (payload) => ({ role: "tool", tool_call_id: payload.call_id, content: toolResultContent(payload) });
const passedValidation = (callId, reason) => ({
  type: "validation_result",
  call_id: callId,
  status: "passed",
  reason_code: reason,
  detail: { execution_authorized: false, canon_written: false },
});
const fixtureCall = (id, name) => ({ id, name, arguments: {} });
const canonicalAssistant = (n, blocks) => ({
  role: "assistant",
  provenance: "model",
  provider_call_ref: `pcall-${n}`,
  provider_run_ref: `prun-${n}`,
  blocks,
});
const callExchange = (n, requestBody, calls, turnId = `${CALL_PARENT}:agent:unrelated-${n}`) => ({
  provider: "slice_verify",
  request_format: "authoring-request-ir/v1",
  response_format: "fixture_provider_result/v1",
  provider_call_ref: `pcall-${n}`,
  provider_run_ref: `prun-${n}`,
  work_id: CALL_WORK,
  session_id: CALL_SESSION,
  turn_id: turnId,
  request_body: irBodyFromWire({
    messages: requestBody.messages,
    tools: requestBody.tools,
    tool_choice: requestBody.tool_choice,
    run: callScope,
  }),
  response: { status: "ok", body: { content: "", tool_calls: calls } },
});

test("character consumer 使用 refs 绑定集合：同 parent 外来记录不得替换本 run 阶段", () => {
  const authorMessages = [{ role: "user", content: "角色设计" }];
  const read = { id: "call-character", name: "judgment_decision",
    arguments: { action: "explore", explore_request: { tool: "archive_read", query: "characters" } } };
  const design = { id: "call-writer", name: "character_design",
    arguments: { items: [{ item_id: "role-1", title: "林舟", body: "地图师", narrative_role: "PROTAGONIST" }] } };
  const observation = {
    type: "observation", call_id: read.id, status: "ok", retryable: false,
    content: { tool: "archive_read", query: "characters", facts: { characters: [] },
      observation_ref: "observation:characters" },
    coverage: { kind: "directory", facet: "characters", work_id: CALL_WORK }, source_refs: [],
    budget_after: null,
  };
  const firstBody = wireBody(authorMessages, ["judgment_decision", "character_design"]);
  const secondBody = wireBody([...authorMessages,
    wireAssistant([{ id: read.id, function: { name: read.name, arguments: JSON.stringify(read.arguments) } }]),
    wireTool(observation),
  ], ["judgment_decision", "character_design"]);
  const records = [
    callExchange(1, firstBody, [read]),
    callExchange(9, wireBody([{ role: "user", content: "外来 run" }], ["character_design"]),
      [fixtureCall("call-foreign", "character_design")], CALL_PARENT),
    callExchange(2, secondBody, [design]),
  ];
  for (const record of records) {
    record.request_body.run = { ...callScope, profile_ref: "judgment_loop_v1" };
  }
  const durable = { run: callScope, messages: [
    canonicalAssistant(1, [{ type: "tool_call", call_id: read.id, name: read.name, arguments: read.arguments }]),
    { role: "tool", blocks: [observation] },
    canonicalAssistant(2, [{ type: "tool_call", call_id: design.id, name: design.name, arguments: design.arguments }]),
    { role: "tool", blocks: [passedValidation(design.id, "tentative_artifact_validated")] },
  ] };
  const joined = joinNativeCallEvidence({ scope: callScope, transcript: durable,
    providerRuns: [callRun(1), callRun(2)], records, consumedProviderCalls: 2 });
  assert.deepEqual(Object.values(joined.checks), [true, true, true, true, true]);
  assert.deepEqual(joined.records.map(record => record.provider_run_ref), ["prun-1", "prun-2"]);
  const { checks: consumerChecks } = characterRequestChecks(joined.records, durable);
  assert.equal(Object.values(consumerChecks).every(Boolean), true, JSON.stringify(consumerChecks));
});

test("旧 Writer 提交无法代签当前主 Agent 的超时恢复、正文交付和质量调用", () => {
  const body = wireBody([{role:"user",content:"先写一场"}], ["submit_tentative_artifact"]);
  const records = [callExchange(1, body, [fixtureCall("old","submit_tentative_artifact")])];
  const {checks} = continuationRequestChecks(records,{messages:canonical([["old","submit_tentative_artifact"]])});
  assert.equal(checks.interrupted_native_prose_is_not_a_completed_call, false);
  assert.equal(checks.recovered_main_uses_native_prose_tool, false);
});

test("CLI 未知模式、缺批次目录与有效模式分发都在入口显式失败", async () => {
  await assert.rejects(() => main(["unknown-mode", "/tmp/b71"]), /unknown mode: unknown-mode/);
  await assert.rejects(() => main(["verify"]), /usage: node scripts\/native_b71_evidence\.mjs/);
  const dir = fs.mkdtempSync(path.join(runScope.workDir, "b71-cli-"));
  try {
    await assert.rejects(() => main(["verify", dir]), /native-b71-config/);
  } finally {
    fs.rmSync(dir, { recursive: true, force: true });
  }
});

test("D2 正反例：回答前基线必须非 null 且 waitRunPauseOrTerminal 后严格增量，resumed 仍必需", () => {
  const evaluate = (afterSteer) =>
    evaluateAnswerMode({
      dbFacts: {
        agent_runs: [],
        agent_events: [],
        provider_runs: [{ id: "prun-1" }, { id: "prun-2" }, { id: "prun-3" }],
        authoring_session_messages: [],
      },
      driverLog: { answer_mode: { multi_turn: { after_steer: afterSteer } } },
      scan: { ok: true, files: [], hits: [] },
      cleanup: { remaining: [] },
      runtime: { app_processes: 0, ports: { backend_4657: false, transport_4661: false }, llm_calls: 0 },
      llmCalls: 0,
    }).checks.D2_run_continued;

  assert.equal(
    evaluate({ index: 1, resumed: true, provider_calls_before: 1, provider_calls_after: 3 }).ok,
    true,
  );
  for (const invalid of [
    { index: 1, resumed: true, provider_calls_before: null, provider_calls_after: 2 },
    { index: 1, resumed: true, provider_calls_before: 2, provider_calls_after: 2 },
    { index: 1, resumed: false, provider_calls_before: 1, provider_calls_after: 2 },
    { index: 1, resumed: true, provider_calls: 2 },
  ]) {
    assert.equal(evaluate(invalid).ok, false);
  }
});

const streamChunkBodies = (records) =>
  records.map((record) => record.frame?.[4]).filter((body) => body?.event_type === "provider_progress");

function previewFixture() {
  return materializeFixture(streamPreviewFixtureSpec(), { scope: runScope });
}

// 反例只改隔离副本：重写 wire 或预览文本，模板本身不动。
function previewCopy(t, mutate = (records) => records, previewProse = PREVIEW_PROSE) {
  const copy = createWorkingCopy(previewFixture(), { context: t });
  if (previewProse !== PREVIEW_PROSE) {
    fs.writeFileSync(copy.files.get(PREVIEW_TEXT), previewText(previewProse));
  }
  fs.writeFileSync(
    copy.files.get(PREVIEW_TRANSPORT),
    `${mutate(streamPreviewRecords()).map((record) => JSON.stringify(record)).join("\n")}\n`,
  );
  return copy.dir;
}

async function rejectsStreamPreview(t, mutate, pattern, previewProse = PREVIEW_PROSE) {
  const dir = previewCopy(t, mutate, previewProse);
  await assert.rejects(() => main(["verify", dir]), pattern);
}

test("流式预览正例：终局 run 的连续 writer 增量出现在 AX 采样时通过", async (t) => {
  const dir = previewCopy(t);
  await main(["verify", dir]);
  const summary = JSON.parse(fs.readFileSync(path.join(dir, "summary.json"), "utf8"));
  assert.equal(summary.run_id, PREVIEW_RUN);
  assert.equal(summary.provider_call_ref, PREVIEW_CALL);
  assert.deepEqual(
    Object.values(summary.checks),
    Array(Object.keys(summary.checks).length).fill(true),
  );
});

test("流式预览拒绝外来 run/purpose 的增量，不按全帧拼接", async (t) => {
  await rejectsStreamPreview(t, (records) => {
    for (const body of streamChunkBodies(records)) {
      body.run_id = "run_foreign";
      body.run_ref = "run_foreign";
      body.payload.purpose = "evaluator";
      body.payload.provider_call_ref = "pcall_foreign";
      body.payload.provider_run_ref = "prun_foreign";
    }
    return records;
  }, /writer|增量|归属|run/);
});

test("流式预览拒绝同一 run 内混用不同 Provider call 或缺失归属", async (t) => {
  // 让 AX 里显示的前 12 字跨在两组正文之间：任一组单独都匹配不到。
  const splitPreview = `${PREVIEW_DELTAS[0].slice(-6)}${PREVIEW_DELTAS[1].slice(0, 6)}`;
  for (const [mutate, pattern] of [
    [(records) => {
      streamChunkBodies(records)[1].payload.provider_call_ref = "pcall_other";
      return records;
    }, /匹配|前缀/],
    [(records) => {
      streamChunkBodies(records)[1].payload.provider_run_ref = "prun_other";
      return records;
    }, /匹配|前缀/],
    [(records) => {
      delete streamChunkBodies(records)[1].event_id;
      return records;
    }, /event_id|归属/],
  ]) {
    await rejectsStreamPreview(t, mutate, pattern, splitPreview);
  }
});

test("流式预览正例：独立 writer、外来 run、非正文与 Unicode 不破坏同源前缀", async (t) => {
  const at = (second) => `2026-01-01T00:00:${String(second).padStart(2, "0")}.000Z`;
  const extraChunk = ({
    second,
    sequence,
    runId = PREVIEW_RUN,
    callRef = PREVIEW_CALL,
    providerRunRef = PREVIEW_PROVIDER_RUN,
    outputType = "text",
    delta = "",
  }) => ({
    at: at(second),
    direction: "received",
    frame: [null, null, PREVIEW_TOPIC, "agent_event", {
      payload: {
        status: "running",
        provider_call_ref: callRef,
        provider_run_ref: providerRunRef,
        purpose: "writer",
        output_type: outputType,
        ...(outputType === "text"
          ? { author_content_delta: delta, chunk_content_length: delta.length }
          : {}),
        provider_event_type: "chunk",
      },
      run_id: runId,
      run_ref: runId,
      event_type: "provider_progress",
      event_id: `evt_extra_${sequence}`,
      sequence,
    }],
  });
  const dir = previewCopy(t, (records) => {
    // Unicode 让 Elixir grapheme 累计长度与 JS UTF-16 长度不同。
    streamChunkBodies(records).at(-1).payload.author_content_delta += "🔥符纸燃尽。";
    const extras = [
      extraChunk({ second: 6, sequence: 6, outputType: "tool" }),
      extraChunk({
        second: 7,
        sequence: 10,
        callRef: "pcall_second",
        providerRunRef: "prun_second",
        delta: "另一路独立 writer 正文，",
      }),
      extraChunk({
        second: 8,
        sequence: 11,
        callRef: "pcall_second",
        providerRunRef: "prun_second",
        delta: "不应参与匹配。",
      }),
      extraChunk({ second: 9, sequence: 12, runId: "run_foreign", delta: "外来 run 正文。" }),
    ];
    const finalIndex = records.findIndex((record) => record.frame?.[3] === "turn_result");
    const ordered = [
      ...records.slice(0, finalIndex),
      ...extras,
      ...records.slice(finalIndex),
    ];
    // 终局与 chunk 同毫秒：是否属于终局前由 wire 输入顺序决定。
    const finalAt = ordered.find((record) => record.frame?.[3] === "turn_result").at;
    for (const record of ordered) {
      if (record.frame?.[4]?.event_type === "provider_progress") record.at = finalAt;
    }
    return ordered;
  });
  await main(["verify", dir]);
  const summary = JSON.parse(fs.readFileSync(path.join(dir, "summary.json"), "utf8"));
  assert.equal(summary.provider_call_ref, PREVIEW_CALL);
  assert.equal(summary.provider_run_ref, PREVIEW_PROVIDER_RUN);
  assert.deepEqual(
    Object.values(summary.checks),
    Array(Object.keys(summary.checks).length).fill(true),
  );
});

test("流式预览只接受终局之前、owning topic 上的增量", async (t) => {
  for (const mutate of [
    (records) => {
      const chunks = records.filter((record) => record.frame?.[4]?.event_type === "provider_progress");
      const rest = records.filter((record) => record.frame?.[4]?.event_type !== "provider_progress");
      return [...rest, ...chunks];
    },
    (records) => {
      for (const record of records) {
        if (record.frame?.[4]?.event_type === "provider_progress") {
          record.frame[2] = "workspace:foreign";
        }
      }
      return records;
    },
  ]) {
    await rejectsStreamPreview(t, mutate, /writer|增量|topic/);
  }
});
function behaviorDriverFixture({ status = "completed", changedSession = false } = {}) {
  const events = [];
  const frames = [];
  const rows = new Map();
  const config = {
    journey: "behavior", provider: "splash", slice_id: "b71-first-consumer",
    target: { work_id: "work-driver", session_id: "session-driver", work_title: "冻结作品" },
    budget: { author_sends: 2, manual_retries: 0, input_timeout_ms: 120000, turn_timeout_ms: 360000 },
    steps: [
      { case_id: "step-first", journey_id: "journey-unit", sequence: 0, expression: "同一段作者原文。", expected: {} },
      { case_id: "step-second", journey_id: "journey-unit", sequence: 1, expression: "同一段作者原文。", expected: {} },
    ],
  };
  let index = 0;
  const harness = {
    log: [], nowIso: () => "2026-11-23T00:00:00.000Z",
    ready: { ready_at: new Date(Date.now() - 1_000).toISOString() },
    transport: () => frames,
    runStep: async (kind, label, action, runScope) => {
      if (kind === "turn") events.push({ op: "turn_wait", label, runScope });
      return action();
    },
    rawLaunchApp: async () => { events.push({ op: "launch" }); },
    rawWaitWorkbenchSettled: async () => true,
    rawTrySelectWork: async (title) => { events.push({ op: "select_work", title }); return true; },
    rawWaitInputReady: async () => true,
    rawTypeAndSend: async (text) => {
      const current = index++;
      const turnId = `turn-${current}`;
      const runId = `run-${current}`;
      const sessionId = changedSession && current === 1 ? "session-foreign" : config.target.session_id;
      const topic = "workspace:work-driver";
      const at = `2026-11-23T00:00:${String(current * 10).padStart(2, "0")}.000Z`;
      const sent = { at, direction: "sent", frame: ["join", `send-${current}`, topic, "user_message",
        { text, turn_id: turnId, work_id: config.target.work_id, session_id: sessionId }] };
      const reply = { at, direction: "received", frame: ["join", `send-${current}`, topic, "phx_reply",
        { status: "ok", response: { turn_id: turnId, run_id: runId, goal_version: 1,
          agent_run_state: { workspace_id: "work-driver", work_id: config.target.work_id,
            session_id: sessionId, run_id: runId, parent_turn_ref: turnId, goal: { version: 1 } } } }] };
      const terminal = { at: at.replace(".000Z", ".100Z"), direction: "received",
        frame: [null, null, topic, "turn_result", {
          turn_id: turnId, work_id: config.target.work_id, session_id: sessionId, status: "conversational",
          agent_run: { run_id: runId, status: current === 0 ? status : "completed" },
          assistant_message: { text: current === 0 && status === "awaiting_author" ? "请选择一个对象。" : "已记录。" },
          adoption_state: { pending: [] }, available_actions: [],
        }] };
      rows.set(runId, { id: runId, parent_turn_ref: turnId, status: current === 0 ? status : "completed",
        work_id: config.target.work_id, session_id: sessionId, workspace_id: "work-driver", run_mode: "bounded" });
      const waiting = current === 0 && ["awaiting_author", "needs_confirmation"].includes(status);
      if (waiting) {
        const body = terminal.frame[4];
        body.author_question = { question_ref: `question-${current}`, run_id: runId,
          source_turn_ref: turnId, goal_version: 1, question: body.assistant_message.text,
          options: [], status: "open", provider_call_ref: `pcall-${current}` };
        body.phase = "awaiting_author";
        body.next_action = "waiting_for_author";
        body.available_actions = [{ action_type: "author_choice", enabled: true,
          question_ref: `question-${current}`, target_ref: runId, source_turn_ref: turnId,
          expected_goal_version: 1, trace_ref: `pcall-${current}` }];
      }
      const runState = { at: at.replace(".000Z", ".200Z"), direction: "received",
        frame: [null, null, topic, "agent_run_state", { run_id: runId, workspace_id: "work-driver",
          work_id: config.target.work_id, session_id: sessionId, parent_turn_ref: turnId,
          status: current === 0 ? status : "completed", goal: { version: 1 } }] };
      frames.push(sent, reply, terminal, runState);
      events.push({ op: "send", text, turnId, runId, sessionId });
      return sent;
    },
    ackFor: (wire, sent) => wire.find((entry) => entry.direction === "received" &&
      entry.frame[3] === "phx_reply" && entry.frame[1] === sent.frame[1] && entry.frame[2] === sent.frame[2]),
    pollWire: async (predicate, timeoutMs, label) => {
      if (label === "b71-behavior:terminal") events.push({ op: "poll_terminal", timeoutMs });
      const value = predicate(frames);
      assert(value, "fake-harness 当前真实身份应已有终局证据");
      return value;
    },
    capture: (name) => events.push({ op: "ui_capture", name }),
    writeDriverLog: (_name, value) => events.push({ op: "driver_log", value }),
    writeUiComplete: () => events.push({ op: "complete" }),
    rawAnswerQuestion: async () => { throw new Error("不得自动回答"); },
    rawAcceptAction: async () => { throw new Error("不得自动采纳"); },
  };
  const hooks = {
    capture: async (name, identity) => events.push({ op: "checkpoint", name, identity }),
    readRunRow: (identity) => {
      events.push({ op: "read_run", ...identity });
      return rows.get(identity.runId) ?? null;
    },
    collectModelBehavior: async () => ({ provider_calls: 1, tool_call_count: 0 }),
    observeWhy: async () => ({ opened: false, reason: "not_observed" }),
  };
  return { config, harness, hooks, events };
}

test("R08 behavior driver 逐步沿冻结顺序发送同文字节并保留不同身份、每步前后快照", async () => {
  const fixture = behaviorDriverFixture();
  await driveBehavior(fixture.harness, fixture.config, fixture.hooks);
  const sends = fixture.events.filter((entry) => entry.op === "send");
  assert.deepEqual(sends.map((entry) => entry.text), ["同一段作者原文。", "同一段作者原文。"]);
  assert.deepEqual(sends.map((entry) => entry.turnId), ["turn-0", "turn-1"]);
  assert.deepEqual(sends.map((entry) => entry.runId), ["run-0", "run-1"]);
  assert.deepEqual([...new Set(sends.map((entry) => entry.sessionId))], ["session-driver"]);
  const order = fixture.events.filter((entry) => entry.op === "send" ||
    (entry.op === "checkpoint" && /^step-\d+-(before|after)$/u.test(entry.name)));
  assert.deepEqual(order.map((entry) => entry.op === "send" ? entry.turnId : entry.name),
    ["step-0-before", "turn-0", "step-0-after", "step-1-before", "turn-1", "step-1-after"]);
  const bound = fixture.events.filter((entry) => entry.op === "read_run");
  assert(bound.some((entry) => entry.turnId === "turn-0" && entry.runId === "run-0"));
  assert(bound.some((entry) => entry.turnId === "turn-1" && entry.runId === "run-1"));
});

test("R08 behavior driver uses each ACK scope and the same root instead of the old fixed timeout", async () => {
  const fixture = behaviorDriverFixture();
  fixture.config.run_wait_policy = { kind: "run_progress_v1", silence_ms: 360_000, total_ms: 1_800_000 };
  await driveBehavior(fixture.harness, fixture.config, fixture.hooks);
  const scopes = fixture.events.filter(entry => entry.op === "turn_wait").map(entry => entry.runScope);
  assert.deepEqual(scopes.map(scope => [scope.turnId, scope.runId, scope.goalVersion]),
    [["turn-0", "run-0", 1], ["turn-1", "run-1", 1]]);
  const timeouts = fixture.events.filter(entry => entry.op === "poll_terminal").map(entry => entry.timeoutMs);
  assert.equal(timeouts.length, 2);
  assert(timeouts.every(ms => ms > 360_000 && ms <= 1_800_000));
  assert(timeouts[1] <= timeouts[0]);
});

test("R08 behavior 中途待答保留真实状态并停止未冻结后继，不把澄清判成失败", async () => {
  for (const status of ["awaiting_author", "needs_confirmation"]) {
    const fixture = behaviorDriverFixture({ status });
    const result = await driveBehavior(fixture.harness, fixture.config, fixture.hooks);
    assert.equal(result.steps.length, 1);
    assert.equal(result.steps[0].turn.terminal_status, status);
    assert.equal(fixture.events.filter((entry) => entry.op === "send").length, 1);
    assert.equal(fixture.events.some((entry) => entry.op === "complete"), false);
  }
});

test("R08 behavior 最后一步合法澄清可采集，awaiting_author不能被改写成completed", async () => {
  const fixture = behaviorDriverFixture({ status: "awaiting_author" });
  fixture.config.steps = [fixture.config.steps[0]];
  fixture.config.budget.author_sends = 1;
  const result = await driveBehavior(fixture.harness, fixture.config, fixture.hooks);
  assert.equal(result.steps.length, 1);
  assert.equal(result.steps[0].turn.terminal_status, "awaiting_author");
  assert.equal(fixture.events.filter((entry) => entry.op === "send").length, 1);
});

test("R08 behavior 实际失败或取消停止后继，不自动恢复或补发", async () => {
  for (const status of ["failed", "cancelled"]) {
    const fixture = behaviorDriverFixture({ status });
    await assert.rejects(() => driveBehavior(fixture.harness, fixture.config, fixture.hooks),
      /failed|cancelled|未完成|终局|停止|失败/u);
    assert.equal(fixture.events.filter((entry) => entry.op === "send").length, 1);
    assert.equal(fixture.events.some((entry) => entry.op === "complete"), false);
  }
});

test("R08 behavior 同组第二步换session必须停止，不能把另一个会话算连续历史", async () => {
  const fixture = behaviorDriverFixture({ changedSession: true });
  await assert.rejects(() => driveBehavior(fixture.harness, fixture.config, fixture.hooks),
    /session|会话|scope|作用域/u);
  assert.equal(fixture.events.some((entry) => entry.op === "complete"), false);
});
