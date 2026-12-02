// B26：原生系统 UI 操作记录与真实持久化/业务日志对账，不能把 Chromium 标为 Tauri。
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import {
  assertScreenshots, broadcastFrames, frameBody, frameEvent, requestIdentity, requestReplies, transport,
} from "./lib/native_ui/scenario_evidence.mjs";
import { nativeOutboxPath } from "./lib/native_ui/workbench.mjs";
import { isMainComposer } from "./lib/native_ui/input_target.mjs";


const [dirArg, logsArg] = process.argv.slice(2);
const dir = path.resolve(dirArg);
const read = (name) => JSON.parse(fs.readFileSync(path.join(dir, name), "utf8"));
const ready = read("native-driver-ready.json");
const completed = read("native-ui-complete.json");
const evidence = { ...read("b26-native-driver-log.json"), ...completed };
assert.equal(completed.scope, "b26-author-question-roundtrip");
assert.equal(evidence.harness_run_ref, ready.run_ref, "原生证据必须属于本次启动");
assert.equal(ready.browser_driver_started, false);
assert.equal(fs.existsSync(path.join(dir, "ui-frames.json")), false, "原生证据不能混入 Chromium driver");
assert.equal(evidence.driver, "ax-native-system-ui");
assert.equal(evidence.app_bundle, "com.ai-novel-studio.app");
assert.equal(evidence.roundtrips?.length, 3, "当前 B26 须覆盖三种回答");
assert.equal(evidence.blank_reply, true, "缺少真实空白回复反例");
assert.equal(evidence.paged_question_refs?.length, 2, "缺少两问题分页恢复");
assert(evidence.transport_replay, "缺少真实 author_choice 回执丢失重传");
assert(evidence.cross_run_rejection, "缺少真实跨 run 回复拒绝");
assert(evidence.roundtrips.some(r=>r.submission_id===evidence.transport_replay.submission_id), "重传必须属于本次真实回答");

const answerModes = new Set();
for (const key of ["question_ref", "submission_id", "action_id", "run_id"]) {
  const values = evidence.roundtrips.map((round) => round[key]);
  assert(values.every((value) => typeof value === "string" && value.trim() !== ""), `回复缺少 ${key}`);
  if (key === "question_ref" || key === "submission_id") {
    assert.equal(new Set(values).size, values.length, `回复 ${key} 重复`);
  }
}
assertScreenshots(dir, evidence.screenshots, ready.ready_at);
const wire = transport(dir);
const scopedResults = wire.filter(row => row.direction === "received" && !row.synthetic &&
  row.frame?.[2] === "workspace:" + evidence.work_id && frameEvent(row) === "turn_result");
assert(scopedResults.length > 0, "缺少本次作品真实结果");
assert(scopedResults.every(row => frameBody(row)?.truthfulness?.production_write_performed === false),
  "问题回答与只讨论不得执行正式作品写入");
const records = fs.readdirSync(logsArg).filter((name) => name.endsWith(".jsonl"))
  .flatMap((name) => fs.readFileSync(path.join(logsArg, name), "utf8").split("\n").filter(Boolean).map(JSON.parse));
const response = await fetch(`${ready.api_url}/api/works/${evidence.work_id}/sessions/${evidence.session_id}`);
assert(response.ok);
const snapshot = await response.json();
const transcript = [...snapshot.transcript];
let page = snapshot.transcript_page;
for (let index = 0; page.has_more_before; index += 1) {
  assert(index < 20, "分页恢复未收敛");
  const history = await fetch(`${ready.api_url}/api/works/${evidence.work_id}/sessions/${evidence.session_id}/transcript?before_id=${encodeURIComponent(page.before_id)}`);
  assert(history.ok);
  const older = await history.json();
  transcript.unshift(...older.transcript);
  page = older.transcript_page;
}
assert.equal(new Set(transcript.map((entry) => entry.id)).size, transcript.length, "对账分页出现重复记录");

for (const round of evidence.roundtrips) {
  const questionRows = transcript.filter((entry) => entry.turn_result?.author_question?.question_ref === round.question_ref);
  assert.equal(questionRows.length, 1, "原生源问题必须唯一持久化");
  const [questionRow] = questionRows;
  assert.equal(questionRow.turn_result.author_question.status, "answered");
  const source = questionRow.turn_result.author_question;
  assert(Array.isArray(source.options), "持久问题缺少选项事实");
  assert.equal(source.options.length, round.option_count);
  answerModes.add(round.reply_kind + ":" + (source.options.length > 0 ? "options" : "none"));
  assert.equal(source.run_id, round.run_id);
  assert.equal(source.submission_id, round.submission_id, "源问题必须由本次提交回答");
  const sourceActions = questionRow.turn_result.available_actions.filter((action) => action.action_id === round.action_id);
  assert.equal(sourceActions.length, 1, "回复必须绑定唯一真实源动作");
  const [sourceAction] = sourceActions;
  assert.equal(sourceAction.action_type, "author_choice");
  assert.equal(sourceAction.target_ref, round.run_id);
  assert.equal(sourceAction.response_kind, round.reply_kind, "回复类型必须来自真实源动作");
  const inputRows = transcript.filter((entry) => entry.submission_id === round.submission_id);
  assert.equal(inputRows.length, 1, "原生回复重复或丢失");
  assert.equal(inputRows[0].role, "user", "回复必须来自作者输入");
  assert.equal(inputRows[0].text, round.answer_text, "原生输入字节变化");
  assert.equal(inputRows[0].agent_run_id, round.run_id);
  assert(records.some((r) => r.event === "channel.author_action.done" && r.action_id === round.action_id && r.target_ref === round.run_id && r.action_status === "accepted"), "缺少真实作者动作日志");
  assert(!snapshot.open_author_question_turn_results.some((tr) => tr.author_question?.question_ref === round.question_ref));
  const sent = wire.find((row) => row.direction === "sent" && !row.dropped && frameEvent(row) === "author_action" &&
    frameBody(row)?.action?.payload?.submission_id === round.submission_id);
  assert(sent, "缺少本次回复的真实作者动作帧");
  const { topic } = requestIdentity(sent, "author_action");
  assert.equal(topic, "workspace:"+evidence.work_id);

  const action = frameBody(sent).action;
  assert.equal(action.action_type, "author_choice");
  assert.equal(action.action_id, round.action_id);
  assert.equal(action.target_ref, round.run_id);
  assert.equal(action.source_turn_ref, source.source_turn_ref);
  assert.equal(action.payload.question_ref, round.question_ref);
  if (round.reply_kind === "free_text") {
    assert.equal(action.payload.text, round.answer_text, "发送的自由回复原文字节变化");
  } else {
    assert.equal(round.reply_kind, "choice", "未知回复类型");
    assert.equal(action.candidate_ref, sourceAction.candidate_ref, "选项回复必须绑定源候选");
    assert.equal(sourceAction.label, round.answer_text, "选项回复必须保留源动作文字");
  }
  const expectedVersion = action.payload.expected_goal_version;
  assert(Number.isInteger(expectedVersion) && expectedVersion >= 1, "作者回复缺少有效目标版本");
  assert.equal(expectedVersion, source.goal_version, "回复版本必须绑定源问题");
  assert(Date.parse(sent.at) >= Date.parse(ready.ready_at), "作者回复早于本次窗口就绪");
  assert(Date.parse(inputRows[0].inserted_at) >= Date.parse(sent.at), "历史作者输入不能冒充本次回复");
  const states = broadcastFrames(wire.slice(wire.indexOf(sent) + 1), {
    topic, at: sent.at, event: "agent_run_state",
  }).filter(row => !row.synthetic && frameBody(row)?.run_id === round.run_id &&
    (!row.dropped || round.submission_id===evidence.transport_replay.submission_id));
  const terminal = frameBody(states.at(-1));
  assert(terminal, "缺少本次回复之后同 run 的真实状态帧");
  assert.equal(terminal.status, "completed", "原生回复之后同 run 必须完成");
  assert.equal(terminal.goal?.version, expectedVersion + 1, "回复终局必须消费本次目标版本");

}
assert.deepEqual([...answerModes].sort(), ["choice:options", "free_text:none", "free_text:options"]);
const extraAssertions = [];
if (evidence.blank_reply) {
  const window = read("blank-reply-window.json");
  assert(Date.parse(window.start_at) >= Date.parse(ready.ready_at));
  assert(Date.parse(window.end_at) > Date.parse(window.start_at));
  assert(window.whitespace.length > 0 && window.whitespace.trim().length === 0);
  assert.equal(window.empty_ax, "blank-empty.ax.json");
  assert.equal(window.whitespace_ax, "blank-whitespace.ax.json");
  for (const [file, value] of [[window.empty_ax, ""], [window.whitespace_ax, window.whitespace]]) {
    const nodes = read(file);
    const visible = n => Array.isArray(n.frame) && n.frame[2] > 0 && n.frame[3] > 0;
    const buttons = nodes.filter(n => n.role === "AXButton" && n.title === "回答并继续" && visible(n));
    const fields = nodes.filter(n => isMainComposer(n, "回答当前问题") && visible(n));
    assert.equal(buttons.length, 1);
    assert.equal(buttons[0].enabled, false, "空白回复的提交按钮必须禁用");
    assert.equal(fields.length, 1);
    assert.equal(fields[0].value, value, "空白反例必须读取实际输入内容");
  }
  const requests = wire.filter((row) => row.at >= window.start_at && row.at <= window.end_at && row.direction === "sent" && ["author_action", "agent_command", "user_message"].includes(row.frame?.[3]));
  assert.equal(requests.length, 0, "空回复期间不应发出作者请求");
  extraAssertions.push("native_empty_and_whitespace_reply_disabled_without_request");
}
{
  const proof = evidence.transport_replay;
  const submission = proof.submission_id;
  const round = evidence.roundtrips.find(r=>r.submission_id===submission);
  const sends = wire.filter(row=>row.direction==="sent" && !row.dropped && !row.synthetic &&
    frameEvent(row)==="author_action" && frameBody(row)?.action?.payload?.submission_id===submission);
  assert.equal(sends.length,2,"一次实际发送与一次真实重传");
  const [first,second]=sends;
  assert(second.at>first.at);
  assert.deepEqual(frameBody(second),frameBody(first),"重传改写了源动作或输入字节");
  assert.equal(first.frame[2],"workspace:"+evidence.work_id);
  assert.equal(second.frame[2],first.frame[2]);
  const action=frameBody(first).action;
  const expectedVersion=action.payload.expected_goal_version+1;
  const lost=wire.find(r=>r.fault==="author_ack_lost_until_close" && r.submission_id===submission);
  const firstReplies=requestReplies(wire,requestIdentity(first,"author_action"),first.at);
  assert.equal(firstReplies.length,1);
  assert.equal(firstReplies[0].dropped,true);
  assert(!firstReplies[0].synthetic);
  assert(lost,"缺少真实丢回执原件");
  assert.deepEqual(lost.response,frameBody(firstReplies[0]));
  const secondReplies=requestReplies(wire,requestIdentity(second,"author_action"),second.at);
  assert.equal(secondReplies.length,1);
  assert(!secondReplies[0].dropped && !secondReplies[0].synthetic);
  const replay=frameBody(secondReplies[0]);
  for(const [body,duplicate] of [[lost.response,false],[replay,true]]){
    assert.equal(body.status,"ok");
    assert.equal(body.response.status,"accepted");
    assert.equal(body.response.duplicate,duplicate);
    assert.equal(body.response.submission_id,submission);
    assert.equal(body.response.run_id,round.run_id);
    assert.equal(body.response.goal_version,expectedVersion);
  }
  assert.equal(replay.response.agent_run_state?.status,"completed");
  assert(wire.some(r=>r.direction==="received" && r.dropped && !r.synthetic &&
    r.frame?.[2]===first.frame[2] && frameEvent(r)==="agent_run_state" &&
    r.at>=first.at && r.at<second.at && frameBody(r)?.run_id===round.run_id &&
    frameBody(r).status==="completed" && frameBody(r).goal?.version===expectedVersion),
    "缺少重开前已完成的真实上游状态");
  assert(Number.isInteger(proof.previous_pid) && proof.previous_pid>0);
  assert(Number.isInteger(proof.current_pid) && proof.current_pid>0);
  assert.notEqual(proof.previous_pid,proof.current_pid);
  const stored=proof.outbox_before;
  assert.equal(stored.work_id,evidence.work_id);
  assert.equal(stored.session_id,evidence.session_id);
  assert.equal(stored.turn_id,submission);
  assert.equal(stored.command,"author_choice");
  assert.equal(stored.run_id,round.run_id);
  assert.equal(stored.text,round.answer_text);
  assert.deepEqual(stored.author_action,action);
  assert(!fs.existsSync(nativeOutboxPath(ready,stored)),"已受理回复 Outbox 未清除");
  const nodes=read("replay-visible-once.ax.json");
  const restoredReplies=nodes.filter(n=>n.role==="AXStaticText" && n.value===round.answer_text);
  assert.equal(restoredReplies.length,1,"重开后 AX 树中作者回复必须唯一");
  assert(Array.isArray(restoredReplies[0].frame) && restoredReplies[0].frame[1]>0 &&
    restoredReplies[0].frame[2]>0 && restoredReplies[0].frame[3]>0,"重开后作者回复必须进入可视区域");
  assert.equal(transcript.filter(entry=>entry.submission_id===submission).length,1);
  extraAssertions.push("native_ack_loss_same_submission_replayed_once");
}
if (evidence.paged_question_refs) {
  const paged = read("native-paged-session.json");
  assert.equal(evidence.paged_question_refs.length, 2);
  for (const ref of evidence.paged_question_refs) {
    assert(!paged.transcript.some(row => row.turn_result?.author_question?.question_ref === ref));
    assert(paged.open_author_question_turn_results.some(row => row.author_question?.question_ref === ref));
    assert(evidence.roundtrips.some(round => round.question_ref === ref));
  }
  const ordinary = transcript.filter(row => row.role === "user" && row.text.startsWith("分页讨论 "));
  assert.equal(ordinary.length, 16);
  for (const input of ordinary) {
    const reply = transcript.find((row) => row.role === "assistant" && row.agent_run_id === input.agent_run_id);
    assert(reply?.turn_result && !["failed", "failed_recoverable"].includes(reply.turn_result.status), "普通分页讨论失败");
    assert.equal(reply.turn_result.available_actions?.some((action) => action.action_type === "choose_candidate") ?? false, false);
  }
  const afterOlder = read("b26-other-question-after-answer.json");
  const [older, newer] = evidence.paged_question_refs;
  const original = paged.open_author_question_turn_results.find(r => r.author_question?.question_ref === newer);
  const preserved = afterOlder.open_author_question_turn_results.filter(r => r.author_question?.question_ref === newer);
  assert.equal(preserved.length, 1);
  assert.equal(preserved[0].turn_id, original.turn_id);
  assert.deepEqual(preserved[0].author_question, original.author_question);
  assert(!afterOlder.open_author_question_turn_results.some(r => r.author_question?.question_ref === older));
  assert.equal(evidence.roundtrips[0].question_ref, older, "必须先明确选择较早问题");
  extraAssertions.push("native_older_answer_preserves_other_open_question");
  extraAssertions.push("native_two_questions_recovered_beyond_transcript_page");
}
{
  const before=read("native-before-rejected-session.json");
  const rejected=read("native-rejected-session.json");
  const negative=evidence.cross_run_rejection;
  const sends=wire.filter(row=>row.direction==="sent" && frameEvent(row)==="author_action" &&
    frameBody(row)?.action?.payload?.submission_id===negative.submission_id);
  assert.equal(sends.length,1,"明确被拒的回复不得自动重传");
  const [sent]=sends;
  assert.equal(sent.frame[2],"workspace:"+evidence.work_id);
  assert.equal(sent.forwarded,false);
  assert(!sent.synthetic && !sent.dropped);
  const action=frameBody(sent).action;
  assert.equal(action.target_ref,negative.source_run_id);
  assert.equal(action.payload.question_ref,negative.question_ref);
  assert.notEqual(negative.source_run_id,negative.target_run_id);
  const tamper=wire.find(r=>r.fault==="tampered_source_binding" && r.submission_id===negative.submission_id);
  assert(tamper,"缺少实际错误上游帧");
  const expected=structuredClone(sent.frame);
  expected[4].action.target_ref=negative.target_run_id;
  assert.deepEqual(tamper.upstream_frame,expected);
  const replies=requestReplies(wire,requestIdentity(sent,"author_action"),sent.at);
  assert.equal(replies.length,1);
  assert(!replies[0].synthetic && !replies[0].dropped);
  const response=frameBody(replies[0]);
  assert.equal(response.status,"error");
  assert.equal(response.response.submission_id,negative.submission_id);
  assert(!rejected.transcript.some(row=>row.submission_id===negative.submission_id));
  assert(!transcript.some(row=>row.submission_id===negative.submission_id));
  for(const [ref,run] of [[negative.question_ref,negative.source_run_id],[negative.other_question_ref,negative.target_run_id]]){
    const find=s=>s.open_author_question_turn_results.filter(r=>r.author_question?.question_ref===ref);
    const originals=find(before);
    assert.equal(originals.length,1);
    assert.equal(originals[0].author_question.run_id,run);
    assert.equal(originals[0].author_question.status,"open");
    assert.deepEqual(find(rejected),originals,"错绑改变了问题、版本或动作");
  }
  const stored=negative.rejected_outbox;
  assert.equal(stored.work_id,evidence.work_id);
  assert.equal(stored.session_id,evidence.session_id);
  assert.equal(stored.turn_id,negative.submission_id);
  assert.equal(stored.run_id,negative.source_run_id);
  assert.equal(stored.command,"author_choice");
  assert.equal(stored.delivery_status,"rejected");
  assert.deepEqual(stored.author_action,action);
  const rejectedPath=nativeOutboxPath(ready,stored);
  assert(fs.existsSync(rejectedPath),"已拒回复重开后未留存");
  assert.deepEqual(JSON.parse(fs.readFileSync(rejectedPath,"utf8")),stored);
  extraAssertions.push("native_cross_run_rejection_preserves_source_question");
}
if (evidence.scope_switch) {
  const scope = evidence.scope_switch;
  const history = read("scope-readonly-session.json");
  assert.equal(history.read_only, true);
  const historicalQuestion = history.transcript.find(row => row.turn_result?.author_question?.question_ref === scope.question_ref)?.turn_result;
  assert(historicalQuestion);
  assert(historicalQuestion.available_actions.length > 0);
  assert(historicalQuestion.available_actions.every(action => action.enabled === false), "历史会话问题仍可提交");
  assert.notEqual(scope.other_work_id, evidence.work_id);
  const otherResponse = await fetch(`${ready.api_url}/api/works/${scope.other_work_id}/sessions/${scope.other_session_id}`);
  assert(otherResponse.ok);
  const other = await otherResponse.json();
  assert(!other.transcript.some((row) => row.submission_id === scope.rejected_submission_id));
  assert(!transcript.some((row) => row.submission_id === scope.rejected_submission_id));
  const unchanged = transcript.find((row) => row.turn_result?.author_question?.question_ref === scope.question_ref)?.turn_result;
  assert.equal(unchanged.author_question.goal_version, historicalQuestion.author_question.goal_version);
  assert.equal(unchanged.author_question.status, historicalQuestion.author_question.status);
  const sent = wire.find((row) => row.direction === "sent" && row.frame?.[3] === "author_action" && row.frame?.[4]?.action?.payload?.submission_id === scope.rejected_submission_id);
  assert(sent);
  assert(sent.frame[2].includes(scope.other_work_id));
  assert.equal(sent.frame[4].action.target_ref, historicalQuestion.author_question.run_id);
  const rejection = wire.find((row) => row.direction === "received" && row.frame?.[3] === "phx_reply" && row.frame?.[4]?.response?.submission_id === scope.rejected_submission_id);
  assert.equal(rejection?.frame[4].status, "error");
  fs.writeFileSync(path.join(dir, "verified-other-session.json"), JSON.stringify(other, null, 2));
  extraAssertions.push("native_historical_question_readonly", "native_cross_work_rejection_preserves_both_scopes");
}
fs.writeFileSync(path.join(dir, "verified-session.json"), JSON.stringify(snapshot, null, 2));
const summary = { slice_id: "b26-author-question-roundtrip", surface: "tauri", driver: "ax-native-system-ui",
  verified_at: new Date().toISOString(), harness_run_ref: ready.run_ref, work_id: evidence.work_id,
  session_id: evidence.session_id, roundtrips: evidence.roundtrips, screenshots: evidence.screenshots,
  all_checks_passed: true, scope: "current native composer: three answer modes, blank rejection, multi-question paged recovery, author_choice delivery replay and cross-run rejection",
  assertions: ["native_window_operated", "no_chromium_driver", "real_author_action", "answer_bytes_persisted_once", "answered_questions_closed", "reply_run_completed_after_submission", ...extraAssertions] };
fs.writeFileSync(path.join(dir, "summary.json"), JSON.stringify(summary, null, 2));
console.log("native-question: 原生窗口、源动作和持久字节对账通过");
