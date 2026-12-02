// B26: actual desktop composer, current question selection and paged recovery.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { NativeScenarioHarness, frameBody, frameEvent, isVisibleNode } from "./lib/native_ui/scenario_driver.mjs";
import { sleep, isMainComposer, composerExpectation } from "./lib/native_ui/driver.mjs";
import { nativeOutboxPath } from "./lib/native_ui/workbench.mjs";
import { requestIdentity, requestReplies } from "./lib/native_ui/scenario_evidence.mjs";

const dir = path.resolve(process.argv[2] ?? "");
const h = new NativeScenarioHarness(dir);
assert.equal(h.ready.slice_id, "b26-author-question-roundtrip");
assert.equal(h.ready.app_mode, "embedded-native");
assert.equal(h.ready.browser_driver_started, false);
assert.equal(h.provider, "slice_verify");
assert(h.ready.owned_ports.transport);
const rounds = [];
let transportReplay, crossRunRejection;
let workId, sessionId;
async function request(url, body) {
  const response = await fetch(h.ready.api_url + url, { method: body ? "POST" : "GET",
    signal: AbortSignal.timeout(10000), ...(body ? { headers: { "Content-Type": "application/json" }, body: JSON.stringify(body) } : {}) });
  assert(response.ok, url + ": " + response.status);
  return response.json();
}
const snapshot = () => request(`/api/works/${workId}/sessions/${sessionId}`);
const write = (name, value) => fs.writeFileSync(path.join(dir, name), JSON.stringify(value, null, 2));
function named(nodes, role, title, { enabled = true } = {}) {
  const matches = nodes.filter(n => n.role === role && isVisibleNode(n) &&
    (!enabled || n.enabled !== false) && [n.title, n.desc, n.value].includes(title));
  assert(matches.length <= 1, "ambiguous visible target: " + title);
  return matches[0] ?? null;
}
const button = (nodes, name, options) => named(nodes, "AXButton", name, options);
const answerField = nodes => nodes.find(n => isMainComposer(n, "回答当前问题") && isVisibleNode(n));
const received = r => r.direction === "received" && !r.dropped;
const topic = () => "workspace:" + workId;
const scoped = r => r.frame?.[2] === topic();
function goalLabel(state) {
  const goal = state.goal.text.split("\n").map(x => x.trim()).find(Boolean);
  assert(goal);
  return goal.length > 40 ? goal.slice(0,40) + "…" : goal;
}
async function newDiscussion(label) {
  const nodes = h.dumpNodes();
  if (answerField(nodes)) {
    const leave = button(nodes, "开始新讨论");
    assert(leave, "question composer must expose the new discussion action");
    h.safeClick(leave, label + ":explicit_new_discussion");
  }
  await h.pollAx((text, items) => text.includes("同步已连接") &&
    h.findComposer(items) && h.findSendButton(items) && !answerField(items), 20000, label + ":new_discussion");
}
async function send(text, label) {
  const sent = await h.runStep("input", label + ":send", async () => {
    await newDiscussion(label);
    return h.rawTypeAndSend(text, label);
  });
  const body = frameBody(sent);
  assert.equal(body.work_id, workId);
  assert.equal(body.session_id, sessionId);
  assert.equal(body.text, text);
  const ack = await h.runStep("ack", label + ":ack", () => h.pollWire(w => h.ackFor(w, sent), 30000, label + ":ack"));
  const runId = frameBody(ack).response.run_id;
  assert(runId);
  return { sent, body, runId };
}
async function ask(text, label, optionCount) {
  const input = await send(text, label);
  const source = await h.runStep("turn", label + ":question", () => h.pollWire(w => w.find(r =>
    received(r) && scoped(r) && r.at >= input.sent.at && frameEvent(r) === "turn_result" &&
    frameBody(r)?.author_question?.run_id === input.runId && frameBody(r).author_question.status === "open"),
    60000, label + ":question"));
  const body = frameBody(source), q = body.author_question;
  assert.equal(q.source_turn_ref, body.turn_id);
  assert.equal(q.goal_version, 1);
  assert.equal(q.options.length, optionCount);
  const state = await h.runStep("maintenance", label + ":live", () => h.pollWire(w => w.findLast(r =>
    received(r) && scoped(r) && r.at >= input.sent.at && frameEvent(r) === "agent_run_state" &&
    frameBody(r)?.run_id === input.runId && frameBody(r).runtime_live === true &&
    frameBody(r).status === "awaiting_author" && frameBody(r).goal?.version === q.goal_version), 20000, label + ":live"));
  const s = await snapshot();
  assert(s.open_author_question_turn_results.some(r => r.turn_id === body.turn_id &&
    r.author_question?.question_ref === q.question_ref));
  return { input, source, body, q, label: goalLabel(frameBody(state)) };
}
async function reopen(questions, label) {
  const at = h.nowIso();
  const previousPid = h.target.pid;
  await h.runStep("restore", label, () => h.rawCloseAppAndRelaunch());
  assert.notEqual(h.target.pid, previousPid);
  await h.runStep("maintenance", label + ":restore", () => h.pollWire(w => w.find(r =>
    received(r) && scoped(r) && r.at >= at && frameEvent(r) === "phx_reply" &&
    questions.every(q => (frameBody(r)?.response?.open_author_question_turn_results ?? []).some(t =>
      t.turn_id === q.body.turn_id && t.author_question?.question_ref === q.q.question_ref &&
      t.author_question?.goal_version === q.q.goal_version))), 30000, label + ":restored_join"));
  await h.runStep("maintenance", label + ":connected", () =>
    h.pollAx((text) => text.includes("同步已连接"), 30000, label + ":connected"));
}
async function selectQuestion(q, label, requireSelector = false) {
  await h.runStep("input", label + ":select_question", async () => {
    if (requireSelector) {
      const {nodes} = await h.pollAx((text, items) => text.includes("选择要继续的任务") &&
        button(items, q.label), 20000, label + ":selector");
      h.safeClick(button(nodes, q.label), label + ":selected");
    }
    await h.pollAx((text, nodes) => text.includes("同步已连接") &&
      answerField(nodes) && button(nodes, "开始新讨论") &&
      !button(nodes, "回复此问题", {enabled:false}), 20000, label + ":answer_mode");
  });
}
async function awaitCompleted(runId, at, label) {
  return h.runStep("turn", label, () => h.pollWire(w => w.find(r => received(r) && scoped(r) &&
    r.at >= at && frameEvent(r) === "agent_run_state" && frameBody(r)?.run_id === runId &&
    frameBody(r).status === "completed"), 60000, label));
}
async function blankReply() {
  const start = h.nowIso();
  h.capture("blank-empty");
  await h.runStep("input", "blank_reply", async () => {
    const nodes = h.dumpNodes(), field = answerField(nodes);
    assert(field);
    assert.equal(button(nodes,"回答并继续",{enabled:false})?.enabled, false);
    const expected = composerExpectation(field);
    const input = h.ensureInput();
    input.activate();
    input.focus(field.path, expected);
    input.type("   ", expected);
    await h.pollAx((_text, items) => String(answerField(items)?.value ?? "") === "   " &&
      button(items,"回答并继续",{enabled:false})?.enabled === false, 8000,"whitespace_disabled");
    h.capture("blank-whitespace");
    input.key("return",{focusRequired:true, expected});
    await sleep(400);
    input.clear(expected);
  });
  write("blank-reply-window.json", {start_at:start,end_at:h.nowIso(),whitespace:"   ",
    empty_ax:"blank-empty.ax.json",whitespace_ax:"blank-whitespace.ax.json"});
}
async function reply(q, kind, text, label, { replay = false, rejectTarget } = {}) {
  const sourceAction = q.body.available_actions.find(a => a.action_type === "author_choice" &&
    a.response_kind === kind && a.enabled !== false && a.question_ref === q.q.question_ref &&
    a.expected_goal_version === q.q.goal_version && a.target_ref === q.q.run_id &&
    (kind !== "choice" || a.label === text));
  assert(sourceAction, "missing source reply action");
  const scope = {work_id:workId, run_id:q.q.run_id, question_ref:q.q.question_ref};
  const before = rejectTarget ? await snapshot() : null;
  if (replay) write("transport-control.json", {drop_next_author_ack:scope});
  if (rejectTarget) write("transport-control.json", {tamper_next_author_action:{
    ...scope, target_ref:rejectTarget.q.run_id}});

  const sent = await h.runStep("input", label + ":answer", async () => {
    const at = h.nowIso();
    if (kind === "choice") {
      const {nodes} = await h.pollAx((_text, items) => button(items,text),15000,label + ":choice");
      h.safeClick(button(nodes,text),label + ":choice");
    } else {
      await h.rawSubmitAuthorText(text,label,{composerLabel:"回答当前问题",sendLabel:"回答并继续"});
    }
    return h.pollWire(w => w.find(r => r.direction === "sent" && scoped(r) &&
      r.at >= at && frameEvent(r) === "author_action"),15000,label + ":action");
  });
  const action = frameBody(sent).action;
  assert.equal(action.action_type, "author_choice");
  assert.equal(action.action_id, sourceAction.action_id);
  assert.equal(action.source_turn_ref, q.body.turn_id);
  assert.equal(action.target_ref, q.q.run_id);
  assert.equal(action.payload.question_ref, q.q.question_ref);
  assert.equal(action.payload.expected_goal_version, q.q.goal_version);
  if (kind === "free_text") assert.equal(action.payload.text,text);
  else assert.equal(action.candidate_ref,sourceAction.candidate_ref);
  const submission = action.payload.submission_id;
  const file = nativeOutboxPath(h.ready,{work_id:workId,session_id:sessionId,turn_id:submission});
  const exactReply = (w, request) => requestReplies(w,requestIdentity(request,"author_action"),request.at)
    .find(r => !r.dropped && !r.synthetic);
  if (rejectTarget) {
    const ack = await h.runStep("ack",label+":rejected",()=>h.pollWire(w=>exactReply(w,sent),30000,label+":rejected"));
    assert.equal(frameBody(ack).status,"error");
    assert.equal(frameBody(ack).response.submission_id,submission);
    const tamper = h.transport().find(r=>r.fault==="tampered_source_binding" && r.submission_id===submission);
    assert.equal(tamper?.upstream_frame?.[4]?.action?.target_ref,rejectTarget.q.run_id);
    const rejected = await snapshot();
    for (const question of [q,rejectTarget]) {
      const find = s => s.open_author_question_turn_results.find(t=>t.author_question?.question_ref===question.q.question_ref);
      assert(find(before));
      assert.deepEqual(find(rejected),find(before));
    }
    assert(!rejected.transcript.some(t=>t.submission_id===submission));
    await h.runStep("maintenance",label+":rejected_outbox",async()=>{
      const deadline=Date.now()+15000;
      while(Date.now()<deadline){
        h.checkSupervisor();
        if(fs.existsSync(file) && JSON.parse(fs.readFileSync(file,"utf8")).delivery_status==="rejected") return;
        await sleep(100);
      }
      assert.fail("rejected author reply was not retained in desktop outbox");
    });
    write("native-before-rejected-session.json",before);
    write("native-rejected-session.json",rejected);
    crossRunRejection={submission_id:submission,question_ref:q.q.question_ref,source_run_id:q.q.run_id,
      target_run_id:rejectTarget.q.run_id,other_question_ref:rejectTarget.q.question_ref,
      rejected_outbox:JSON.parse(fs.readFileSync(file,"utf8"))};
    h.capture(label+"-rejected");
    return;
  }
  let ack;
  if (replay) {
    const lost = await h.runStep("ack",label+":lost_ack",()=>h.pollWire(w=>w.find(r=>
      r.fault==="author_ack_lost_until_close" && r.submission_id===submission),15000,label+":lost_ack"));
    assert.equal(lost.response.status,"ok");
    assert.equal(lost.response.response.status,"accepted");
    assert.equal(lost.response.response.duplicate,false);
    assert.equal(lost.response.response.goal_version,q.q.goal_version+1);
    const stored=JSON.parse(fs.readFileSync(file,"utf8"));
    assert.equal(stored.work_id,workId);
    assert.equal(stored.session_id,sessionId);
    assert.equal(stored.turn_id,submission);
    assert.equal(stored.command,"author_choice");
    assert.equal(stored.run_id,q.q.run_id);
    assert.equal(stored.text,text);
    assert.deepEqual(stored.author_action,action);
    await h.runStep("turn",label+":terminal_before_reopen",()=>h.pollWire(w=>w.find(r=>
      r.direction==="received" && scoped(r) && r.at>=sent.at && frameEvent(r)==="agent_run_state" &&
      frameBody(r)?.run_id===q.q.run_id && frameBody(r).status==="completed" &&
      frameBody(r).goal?.version===q.q.goal_version+1),60000,label+":terminal_before_reopen"));
    const previousPid=h.target.pid;
    await h.runStep("restore",label+":reopen",()=>h.rawCloseAppAndRelaunch());
    assert.notEqual(h.target.pid,previousPid);
    const resent=await h.runStep("maintenance",label+":resend",()=>h.pollWire(w=>w.find(r=>
      r.direction==="sent" && scoped(r) && r.at>sent.at && frameEvent(r)==="author_action" &&
      frameBody(r)?.action?.payload?.submission_id===submission),30000,label+":resend"));
    assert.deepEqual(frameBody(resent),frameBody(sent));
    ack=await h.runStep("ack",label+":duplicate_receipt",()=>h.pollWire(w=>exactReply(w,resent),30000,label+":duplicate_receipt"));
    assert.equal(frameBody(ack).response.duplicate,true);
    assert.equal(frameBody(ack).response.agent_run_state?.status,"completed");
    await h.runStep("maintenance",label+":outbox_cleared",async()=>{
      const deadline=Date.now()+15000;
      while(Date.now()<deadline && fs.existsSync(file)){h.checkSupervisor();await sleep(100);}
      assert(!fs.existsSync(file),"accepted reply outbox not cleared");
    });
    const matchingReply = nodes=>nodes.filter(n=>n.role==="AXStaticText" && n.value===text);
    const restored=await h.runStep("maintenance",label+":restored_reply",()=>h.pollAx((_,nodes)=>
      matchingReply(nodes).length>0,30000,label+":restored_reply"));
    assert.equal(matchingReply(restored.nodes).length,1,"restored reply is duplicated in AX tree");
    await h.runStep("input",label+":scroll_to_restored_reply",()=>h.ensureInput().scrollTo(matchingReply(restored.nodes)[0].path));
    await h.runStep("maintenance",label+":visible_once",()=>h.pollAx((_,nodes)=>{
      const matches=matchingReply(nodes);
      return matches.length===1 && isVisibleNode(matches[0]);
    },30000,label+":visible_once"));
    h.capture("replay-visible-once");
    transportReplay={submission_id:submission,outbox_before:stored,previous_pid:previousPid,current_pid:h.target.pid};
  } else {
    ack=await h.runStep("ack",label+":receipt",()=>h.pollWire(w=>exactReply(w,sent),30000,label+":receipt"));
    await awaitCompleted(q.q.run_id,sent.at,label+":completed");
  }
  assert.equal(frameBody(ack).status,"ok");
  const receipt=frameBody(ack).response;
  assert.equal(receipt.status,"accepted");
  assert.equal(receipt.submission_id,submission);
  assert.equal(receipt.run_id,q.q.run_id);
  assert.equal(receipt.goal_version,q.q.goal_version+1);
  const end = h.nowIso();
  assert(!h.transport().some(r => scoped(r) && r.direction === "sent" && r.at >= sent.at &&
    r.at <= end && ["user_message","agent_command"].includes(frameEvent(r))));
  const s = await snapshot();
  assert(!s.open_author_question_turn_results.some(t => t.author_question?.question_ref === q.q.question_ref));
  rounds.push({reply_kind:kind, run_id:q.q.run_id, question_ref:q.q.question_ref, action_id:action.action_id,
    submission_id:action.payload.submission_id, answer_text:text, option_count:q.q.options.length});
  h.capture(label + "-answered");
}
await h.runJourney(async () => {
  const title = "B26 当前原生问题 " + h.ready.run_ref.slice(0,8);
  const {work} = await request("/api/works",{title,genre:"悬疑",core_selling_point:"结尾选择",tone_preference:"克制"});
  workId = work.id;
  const resume = await request(`/api/works/${workId}/sessions/resume`);
  sessionId = resume.active_session.id;
  await h.runStep("maintenance","launch",() => h.rawLaunchApp());
  await h.runStep("maintenance","workbench",() => h.rawWaitWorkbenchSettled("question"));
  await h.runStep("maintenance","select_work",() => h.rawSwitchWork(title,"question"));
  const a = await ask("结尾有两个方向，先让我选择。","q1",3);
  await selectQuestion(a,"q1");
  h.capture("q1-before-reopen");
  await reopen([a],"q1-reopen");
  await selectQuestion(a,"q1-restored");
  h.capture("q1-restored");
  const b = await ask("结尾还没想清楚，请先问我一个问题。","q2",0);
  assert.notEqual(a.q.run_id,b.q.run_id);
  const multi = await snapshot();
  for (const q of [a,b]) assert(multi.open_author_question_turn_results.some(t =>
    t.author_question?.question_ref === q.q.question_ref && t.author_question.goal_version === q.q.goal_version));
  for (let i=1;i<=16;i++) {
    const text = `分页讨论 ${i}：关于故事节奏，只交流观点，不生成候选。`;
    const ordinary = await send(text,`page-${i}`);
    assert(![a.q.run_id,b.q.run_id].includes(ordinary.runId));
    await awaitCompleted(ordinary.runId,ordinary.sent.at,`page-${i}:completed`);
  }
  const paged = await snapshot();
  for (const q of [a,b]) {
    assert(!paged.transcript.some(t => t.turn_result?.author_question?.question_ref === q.q.question_ref));
    assert(paged.open_author_question_turn_results.some(t => t.author_question?.question_ref === q.q.question_ref));
  }
  write("native-paged-session.json",paged);
  await reopen([a,b],"multi-reopen");
  await selectQuestion(a,"older",true);
  h.capture("multi-older-selected");
  await reply(a,"choice","保留悬念","wrong-run",{rejectTarget:b});
  await selectQuestion(a,"older-after-rejection");
  await reply(a,"choice","保留悬念","older");
  const after = await snapshot();
  assert(after.open_author_question_turn_results.some(t => t.turn_id === b.body.turn_id &&
    t.author_question?.question_ref === b.q.question_ref && t.author_question.goal_version === 1));
  write("b26-other-question-after-answer.json",after);
  await selectQuestion(b,"newer");
  await blankReply();
  await reply(b,"free_text","  留下一点希望，但不要改动开头。  ","newer");
  const c = await ask("结尾有两个方向，先让我选择。","q3",3);
  await selectQuestion(c,"q3");
  await reply(c,"free_text","结尾有希望，也保留悬念。","q3",{replay:true});
  const final = await snapshot();
  assert.equal(final.open_author_question_turn_results.length,0);
  h.capture("all-questions-closed");
  h.writeDriverLog("b26-native-driver-log.json",{slice_id:h.ready.slice_id,work_id:workId,session_id:sessionId,
    roundtrips:rounds,paged_question_refs:[a.q.question_ref,b.q.question_ref],blank_reply:true,
    transport_replay:transportReplay,cross_run_rejection:crossRunRejection});
  h.writeUiComplete(h.ready.slice_id);
});
