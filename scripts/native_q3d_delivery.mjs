// Q3D/R08: real desktop message delivery and recovery. B31 owns steer replay.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { DatabaseSync, databasePathForEvidence } from "./lib/database_resource.mjs";
import { NativeScenarioHarness, frameBody, frameEvent, isVisibleNode } from "./lib/native_ui/scenario_driver.mjs";
import { sleep } from "./lib/native_ui/driver.mjs";
import { nativeOutboxPath } from "./lib/native_ui/workbench.mjs";
import { assertScreenshots, requestIdentity, requestReplies, transport } from "./lib/native_ui/scenario_evidence.mjs";
import { BACKEND_RESTART_LABEL, requestBackendRestart, readBackendRestartReceipt } from "./native_ui_wait.mjs";

const SLICE = "q3d-message-delivery-recovery";
const [mode, directory] = process.argv.slice(2);
const dir = path.resolve(directory);
const read = file => JSON.parse(fs.readFileSync(path.join(dir,file),"utf8"));
const write = (file, value) => fs.writeFileSync(path.join(dir,file),JSON.stringify(value,null,2));
const ready = read("native-driver-ready.json");
assert.equal(ready.slice_id,SLICE);
assert.equal(ready.provider,"slice_verify");
assert.equal(ready.app_mode,"embedded-native");
assert.equal(ready.browser_driver_started,false);
assert(ready.owned_ports.transport);
assert.equal(fs.realpathSync(ready.backend_owner.database_path),fs.realpathSync(databasePathForEvidence(dir)));

async function api(url, body) {
  const response = await fetch(ready.api_url + url,{ method:body ? "POST":"GET", signal:AbortSignal.timeout(10000),
    ...(body ? {headers:{"Content-Type":"application/json"},body:JSON.stringify(body)}:{}) });
  assert(response.ok, url + ": " + response.status);
  return response.json();
}
function dbFacts(submission) {
  const db = new DatabaseSync(ready.backend_owner.database_path,{readOnly:true});
  try {
    const inputs = db.prepare("SELECT id, turn_id, workspace_id, session_id, content FROM interactions WHERE role='user' AND turn_id=?")
      .all(submission.turn_id).map(row => ({...row,content:JSON.parse(row.content)}));
    const runs = db.prepare("SELECT id, work_id, session_id, goal_version, status, parent_turn_ref FROM agent_runs WHERE parent_turn_ref=?")
      .all(submission.turn_id).map(row => ({...row}));
    return {inputs,runs};
  } finally {db.close();}
}
function checkFacts(facts, submission, runId) {
  assert.equal(facts.inputs.length,1);
  assert.equal(facts.runs.length,1);
  const [input] = facts.inputs, [run] = facts.runs;
  assert.equal(input.workspace_id,submission.work_id);
  assert.equal(input.session_id,submission.session_id);
  assert.equal(input.content.text,submission.text);
  assert.equal(input.content.submission_id,submission.turn_id);
  assert.equal(input.content.agent_run_id,runId);
  assert.equal(run.id,runId);
  assert.equal(run.work_id,submission.work_id);
  assert.equal(run.session_id,submission.session_id);
  assert.equal(run.goal_version,1);
  assert.equal(run.parent_turn_ref,submission.turn_id);
}
const sendsFor = (wire, id) => wire.filter(row => row.direction === "sent" && frameEvent(row) === "user_message" && frameBody(row)?.turn_id === id);
const visibleCount = (nodes, text) => nodes.filter(n => n.role === "AXStaticText" && n.value === text && isVisibleNode(n)).length;
const exactReply = (wire, sent) => requestReplies(wire, requestIdentity(sent), sent.at)
  .find(row => !row.dropped && !row.synthetic);
const terminalStates = new Set(["completed","failed"]);
function checkReceipt(receipt, submission, runId) {
  assert.equal(receipt.received,true);
  assert.equal(receipt.run_id,runId);
  assert.equal(receipt.turn_id,submission.turn_id);
  assert.equal(receipt.agent_run_state?.run_id,runId);
}
async function drive() {
  const h = new NativeScenarioHarness(dir);
  return h.runJourney(async () => {
    const nonce = ready.run_ref.slice(0,8);
    const title = "Q3D 桌面投递 " + nonce;
    const {work} = await api("/api/works",{title,genre:"悬疑",core_selling_point:"输入恢复",tone_preference:"克制"});
    const resume = await api(`/api/works/${work.id}/sessions/resume`);
    const scope = {work_id:work.id,session_id:resume.active_session.id};
    const snapshot = () => api(`/api/works/${scope.work_id}/sessions/${scope.session_id}`);
    const cases = [];
    write("q3d-native-setup.json",{scope,title});
    await h.runStep("maintenance","launch",() => h.rawLaunchApp());
    await h.runStep("maintenance","workbench",() => h.rawWaitWorkbenchSettled("delivery"));
    await h.runStep("maintenance","select_work",() => h.rawSwitchWork(title,"delivery"));
    async function send(text,label) {
      const record = await h.runStep("input",label+":send",async () => {
        await h.rawWaitInputReady(label);
        return h.rawTypeAndSend(text,label);
      });
      const payload = frameBody(record);
      assert.equal(payload.work_id,scope.work_id);
      assert.equal(payload.session_id,scope.session_id);
      assert.equal(payload.text,text);
      return {record,payload};
    }
    async function waitDb(submission, status, label) {
      return h.runStep("maintenance",label,async () => {
        const deadline = Date.now()+30000;
        while(Date.now()<deadline) {
          h.checkSupervisor();
          const facts=dbFacts(submission);
          if(facts.runs[0]?.status===status) return facts;
          await sleep(100);
        }
        throw new Error("persisted_status_not_observed:"+label);
      });
    }
    async function fileGone(submission,label) {
      const file=nativeOutboxPath(ready,submission);
      await h.runStep("maintenance",label+":outbox_cleared",async () => {
        const deadline=Date.now()+15000;
        while(fs.existsSync(file) && Date.now()<deadline) {h.checkSupervisor();await sleep(150);}
        assert(!fs.existsSync(file),"outbox not cleared: "+label);
      });
    }
    async function oneVisible(text,label,count=1) {
      await h.runStep("maintenance",label+":visible",() =>
        h.pollAx((ax,nodes) => ax.includes("同步已连接") && visibleCount(nodes,text)===count,30000,label+":visible"));
      h.capture(label);
    }
    async function reopen(label) {
      const pid=h.target.pid;
      await h.runStep("restore",label,()=>h.rawCloseAppAndRelaunch());
      assert.notEqual(h.target.pid,pid);
      return {previous_pid:pid,current_pid:h.target.pid};
    }
    async function recover(text,label,expected,method) {
      const faultMode=method==="disconnect"?"disconnect":"hold";
      write("transport-control.json",{drop_next_message_ack:{...scope,mode:faultMode}});
      const {record,payload}=await send(text,label);
      const loss=await h.runStep("ack",label+":lost_ack",()=>h.pollWire(w=>w.find(r=>
        ["message_ack_lost_until_close","ack_lost_and_disconnected"].includes(r.fault) &&
        r.message_fault===true && r.submission_id===payload.turn_id),15000,label+":lost_ack"));
      assert.equal(loss.response.status,"ok");
      const initial=loss.response.response, runId=initial.run_id;
      checkReceipt(initial,payload,runId);
      const file=nativeOutboxPath(ready,payload);
      const evidence={label,method,expected,submission:payload,run_id:runId,initial_receipt:initial};
      if(method!=="disconnect") {
        const stored=JSON.parse(fs.readFileSync(file,"utf8"));
        assert.deepEqual(stored,payload);
        evidence.outbox_before={path:file,payload:stored};
      }
      if(method==="reopen") {
        evidence.before=await waitDb(payload,expected,label+":terminal_before_reopen");
        checkFacts(evidence.before,payload,runId);
        evidence.reopen=await reopen(label+":reopen");
      } else if(method==="restart") {
        evidence.before=dbFacts(payload);
        checkFacts(evidence.before,payload,runId);
        assert.equal(evidence.before.runs[0].status,"running");
        assert.equal(initial.runtime_live,true);
        evidence.restart=await h.runStep("restore",BACKEND_RESTART_LABEL,()=>requestBackendRestart(dir));
      } else {
        // The proxy closes the actual connection as soon as the initial real ACK arrives.
        assert.equal(initial.runtime_live,true);
        assert.equal(initial.agent_run_state.status,"running");
      }
      const replay=await h.runStep("ack",label+":replay",()=>h.pollWire(w=>{
        const resent=sendsFor(w,payload.turn_id).filter(r=>r.at>=loss.at);
        for(const row of resent) {
          const reply=exactReply(w,row);
          if(reply && frameBody(reply)?.status==="ok" && frameBody(reply).response?.turn_id===payload.turn_id) return reply;
        }
        return null;
      },60000,label+":replay"));
      const receipt=frameBody(replay).response;
      checkReceipt(receipt,payload,runId);
      if(method==="reopen") {
        assert.equal(receipt.agent_run_state.status,expected);
        assert(receipt.turn_results.length>0);
      } else if(method==="restart") {
        assert.equal(receipt.runtime_live,false);
        assert.equal(receipt.agent_run_state.status,"failed");
      } else {
        assert.equal(receipt.runtime_live,true,"reconnected before the slow original run completed");
        assert.equal(receipt.agent_run_state.status,"running");
      }
      const settled=await waitDb(payload,method==="restart"?"failed":expected,label+":settled");
      checkFacts(settled,payload,runId);
      await fileGone(payload,label);
      if(method==="restart") await h.runStep("maintenance",label+":expired_ui",()=>h.pollAx((ax,nodes)=>
        ax.includes("原任务已失效") && nodes.some(n=>n.role==="AXButton" && n.title==="重新发起任务" && n.enabled!==false && isVisibleNode(n)),
        20000,label+":expired_ui"));
      await oneVisible(text,label);
      const after=sendsFor(h.transport(),payload.turn_id);
      assert(after.length>=2);
      for(const row of after) assert.deepEqual(frameBody(row),payload);
      const s=await snapshot();
      assert.equal(s.transcript.filter(row=>row.submission_id===payload.turn_id && row.role==="user").length,1);
      evidence.receipt=receipt;
      evidence.after=settled;
      cases.push(evidence);
      write("q3d-case-"+label+".json",evidence);
      return evidence;
    }
    const text=`先只记录这份资料，不要生成候选：雨港清晨开门，Q3D-${nonce}。`;
    const completed=await recover(text,"completed","completed","reopen");
    const fresh=await send(text,"fresh");
    assert.notEqual(fresh.payload.turn_id,completed.submission.turn_id);
    const freshAck=await h.runStep("ack","fresh:ack",()=>h.pollWire(w=>h.ackFor(w,fresh.record),30000,"fresh:ack"));
    const freshRun=frameBody(freshAck).response.run_id;
    assert.notEqual(freshRun,completed.run_id);
    const freshFacts=await waitDb(fresh.payload,"completed","fresh:completed");
    checkFacts(freshFacts,fresh.payload,freshRun);
    await fileGone(fresh.payload,"fresh");
    await oneVisible(text,"fresh",2);
    write("q3d-fresh.json",{submission:fresh.payload,run_id:freshRun,facts:freshFacts});
    await recover(`SU02SLOW-${nonce} AU12SLOW：请回一句收到，Q3D断连。`,"live","completed","disconnect");
    await recover(`SU02SLOW-${nonce}-restart AU12SLOW：请回一句收到，Q3D后端换代。`,"restart","failed","restart");
    const rejectText=`拒绝后仍须保留的原文 Q3D-${nonce}。`;
    write("transport-control.json",{reject_next_message_scope:scope});
    const rejected=await send(rejectText,"rejected");
    const error=await h.runStep("ack","rejected:receipt",()=>h.pollWire(w=>{
      const reply=exactReply(w,rejected.record);
      return reply && frameBody(reply).status==="error"?reply:null;
    },30000,"rejected:receipt"));
    assert.equal(frameBody(error).response.reason,"message_scope_mismatch");
    const rejectedPath=nativeOutboxPath(ready,rejected.payload);
    const stored=await h.runStep("maintenance","rejected:retained",async()=>{
      const deadline=Date.now()+15000;
      while(Date.now()<deadline){
        h.checkSupervisor();
        if(fs.existsSync(rejectedPath)){
          const value=JSON.parse(fs.readFileSync(rejectedPath,"utf8"));
          if(value.delivery_status==="rejected")return value;
        }
        await sleep(100);
      }
      throw new Error("rejected_outbox_not_retained");
    });
    const {delivery_status,rejection_reason,...immutable}=stored;
    assert.deepEqual(immutable,rejected.payload);
    assert.equal(rejection_reason,"message_scope_mismatch");
    const rejectedReopen=await reopen("rejected:reopen");
    await h.runStep("maintenance","rejected:visible_warning",()=>h.pollAx((ax,nodes)=>
      ax.includes("有消息未被接受，原文已保留；系统不会自动重试这些消息，请修改后重新发送。") &&
      visibleCount(nodes,rejectText)===1,30000,"rejected:visible_warning"));
    h.capture("rejected");
    assert.deepEqual(JSON.parse(fs.readFileSync(rejectedPath,"utf8")),stored);
    assert.deepEqual(dbFacts(rejected.payload),{inputs:[],runs:[]});
    assert.equal(sendsFor(h.transport(),rejected.payload.turn_id).length,1);
    write("q3d-rejected.json",{submission:rejected.payload,stored,path:rejectedPath,reopen:rejectedReopen});
    // Existing deterministic provider failure, not the obsolete missing-source capability gap.
    // Run last so a retained failure stimulus cannot contaminate later ordinary replies.
    await recover(`请回一句收到。UA01PROVIDERFAIL Q3D-${nonce}。`,"failed","failed","reopen");
    write("q3d-final-transcript.json",await snapshot());
    h.writeDriverLog("q3d-native-driver-log.json",{slice_id:SLICE,cases:cases.map(c=>c.label),scope});
    h.writeUiComplete(SLICE);
  });
}
function verify() {
  const completed=read("native-ui-complete.json");
  assert.equal(completed.harness_run_ref,ready.run_ref);
  assert.equal(completed.driver,"ax-native-system-ui");
  assert.equal(completed.app_bundle,ready.bundle_identifier);
  assert.equal(completed.scope,SLICE);
  assert(!fs.existsSync(path.join(dir,"ui-frames.json")));
  assertScreenshots(dir,completed.screenshots,ready.ready_at,6);
  const {scope}=read("q3d-native-setup.json"), wire=transport(dir);
  const cases=[];
  for(const [label,method,status] of [["completed","reopen","completed"],["failed","reopen","failed"],["live","disconnect","completed"],["restart","restart","failed"]]){
    const c=read("q3d-case-"+label+".json"),p=c.submission;
    assert.equal(c.label,label);assert.equal(c.method,method);assert.equal(c.expected,status);
    assert.equal(p.work_id,scope.work_id);assert.equal(p.session_id,scope.session_id);
    const rows=sendsFor(wire,p.turn_id);
    assert(rows.length>=2);
    for(const row of rows) assert.deepEqual(frameBody(row),p);
    const lost=wire.find(r=>r.message_fault===true && r.submission_id===p.turn_id &&
      r.fault===(method==="disconnect"?"ack_lost_and_disconnected":"message_ack_lost_until_close"));
    assert.equal(lost?.response?.status,"ok");
    checkReceipt(lost.response.response,p,c.run_id);
    assert.deepEqual(lost.response.response,c.initial_receipt);
    const replies=rows.slice(1).map(row=>exactReply(wire,row)).filter(Boolean);
    const replay=replies.find(row=>frameBody(row)?.status==="ok" && frameBody(row).response?.turn_id===p.turn_id);
    assert(replay);
    const receipt=frameBody(replay).response;
    checkReceipt(receipt,p,c.run_id);
    assert.deepEqual(receipt,c.receipt);
    if(method==="reopen"){
      assert.equal(c.before.runs[0].status,status);
      checkFacts(c.before,p,c.run_id);
      assert.equal(receipt.agent_run_state.status,status);
      assert(receipt.turn_results.length>0);
      assert.notEqual(c.reopen.previous_pid,c.reopen.current_pid);
      assert(wire.some(r=>r.dropped && frameEvent(r)==="turn_result" && r.at>=lost.at &&
        frameBody(r)?.agent_run?.run_id===c.run_id));
    } else if(method==="disconnect"){
      assert.equal(lost.response.response.runtime_live,true);
      assert.equal(receipt.runtime_live,true);
      assert.equal(receipt.agent_run_state.status,"running");
    } else {
      assert.deepEqual(c.restart,readBackendRestartReceipt(dir));
      assert.equal(c.before.runs[0].status,"running");
      checkFacts(c.before,p,c.run_id);
      assert.equal(receipt.runtime_live,false);
      assert.equal(receipt.agent_run_state.status,"failed");
    }
    if(method!=="disconnect"){
      assert.equal(c.outbox_before.path,nativeOutboxPath(ready,p));
      assert.deepEqual(c.outbox_before.payload,p);
    }
    assert(!fs.existsSync(nativeOutboxPath(ready,p)));
    const actual=dbFacts(p);
    checkFacts(actual,p,c.run_id);
    assert.equal(actual.runs[0].status,status);
    const nodes=read(label+".ax.json");
    assert.equal(visibleCount(nodes,p.text),1);
    cases.push({label,turn_id:p.turn_id,run_id:c.run_id,status,receipt_status:receipt.agent_run_state.status,runtime_live:receipt.runtime_live,replay_count:rows.length});
  }
  const fresh=read("q3d-fresh.json");
  assert(!cases.some(c=>c.turn_id===fresh.submission.turn_id || c.run_id===fresh.run_id));
  assert.equal(fresh.submission.text,read("q3d-case-completed.json").submission.text);
  checkFacts(dbFacts(fresh.submission),fresh.submission,fresh.run_id);
  assert.equal(dbFacts(fresh.submission).runs[0].status,"completed");
  assert.equal(visibleCount(read("fresh.ax.json"),fresh.submission.text),2);
  assert(!fs.existsSync(nativeOutboxPath(ready,fresh.submission)));
  const rejected=read("q3d-rejected.json"),p=rejected.submission;
  const rows=sendsFor(wire,p.turn_id);
  assert.equal(rows.length,1);
  assert.deepEqual(frameBody(rows[0]),p);
  const tamper=wire.find(r=>r.fault==="tampered_message_scope" && r.submission_id===p.turn_id);
  assert(tamper);
  assert.deepEqual(tamper.upstream_frame[4],{...p,work_id:"external-wrong-work"});
  const rejection=exactReply(wire,rows[0]);
  assert.equal(frameBody(rejection)?.status,"error");
  assert.equal(frameBody(rejection).response.reason,"message_scope_mismatch");
  assert.equal(rejected.path,nativeOutboxPath(ready,p));
  assert.deepEqual(JSON.parse(fs.readFileSync(rejected.path,"utf8")),rejected.stored);
  const {delivery_status,rejection_reason,...original}=rejected.stored;
  assert.equal(delivery_status,"rejected");assert.equal(rejection_reason,"message_scope_mismatch");
  assert.deepEqual(original,p);
  assert.deepEqual(dbFacts(p),{inputs:[],runs:[]});
  assert.notEqual(rejected.reopen.previous_pid,rejected.reopen.current_pid);
  assert.equal(visibleCount(read("rejected.ax.json"),p.text),1);
  // UI09: use persisted row identity as an independent oracle for the actual
  // desktop delivery, replay receipt and restored history, not the turn/text.
  const db=new DatabaseSync(ready.backend_owner.database_path,{readOnly:true});
  let persisted;
  try {
    persisted=db.prepare("SELECT id,turn_id,content FROM interactions WHERE role='assistant' AND workspace_id=? AND session_id=?").all(scope.work_id,scope.session_id)
      .map(row=>({...row,content:JSON.parse(row.content)}));
  } finally {db.close();}
  const byId=new Map(persisted.map(row=>[row.id,row]));
  const checkIdentity=result=>{
    const row=byId.get(result?.interaction_id);
    assert(row,"formal result must identify an actual committed assistant row");
    assert.equal(result.turn_id,row.turn_id);
    assert.equal(result.work_id,scope.work_id);
    assert.equal(result.session_id,scope.session_id);
    assert.equal(row.content.turn_result.interaction_id,row.id);
  };
  const delivered=wire.filter(r=>r.direction==="received" && frameEvent(r)==="turn_result").map(frameBody)
    .filter(result=>[...cases.map(c=>c.run_id),fresh.run_id].includes(result?.agent_run?.run_id));
  assert(delivered.length>0,"actual result frames are required");
  for(const result of delivered) checkIdentity(result);
  const receiptResults=["completed","failed","live","restart"].flatMap(label=>read("q3d-case-"+label+".json").receipt.turn_results??[]);
  assert(receiptResults.length>=2,"actual replay receipts must contain committed results");
  for(const result of receiptResults) checkIdentity(result);
  const restored=read("q3d-final-transcript.json").transcript.filter(row=>row.role==="assistant" && byId.has(row.id) && row.turn_result);
  assert(restored.length>0,"actual persisted results must survive restoration");
  for(const row of restored){
    assert.equal(row.id,row.turn_result.interaction_id);
    checkIdentity(row.turn_result);
  }
  for(const runId of [cases[0].run_id,fresh.run_id]){
    assert(restored.some(row=>row.turn_result.agent_run?.run_id===runId),"both intentional submissions must retain their separate results");
  }
  write("q3d-result-identity.json",{delivered:delivered.map(r=>r.interaction_id),receipts:receiptResults.map(r=>r.interaction_id),restored:restored.map(r=>r.id)});
  write("summary.json",{slice_id:SLICE,surface:"tauri",driver:completed.driver,provider:"slice_verify",all_checks_passed:true,
    harness_run_ref:ready.run_ref,cases,fresh_turn_id:fresh.submission.turn_id,rejected_turn_id:p.turn_id,
    screenshots:completed.screenshots,scope:"ordinary submission delivery, terminal/live/dead recovery and rejection; steer shared with B31"});
  console.log("Q3D actual native delivery and recovery verified");
}
if(mode==="drive") await drive();
else if(mode==="verify") verify();
else throw new Error("usage: native_q3d_delivery.mjs drive|verify <artifact-dir>");
