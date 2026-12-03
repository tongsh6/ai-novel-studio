// AU12 A 原生验收证据核验（外部 AX/CGEvent 驱动真实 Tauri 窗口）。
//
// 驱动：scripts/native_au12_drive.mjs。本文件只消费隔离批次证据：
// native-driver-ready.json / native-ui-complete.json / native-transport.jsonl /
// app-log / llm-calls / AX 文本截图 / 只读 SQLite；断言与浏览器 canonical 场景同源，
// 只把驱动面从 Chromium 换为原生窗口。产品代码不读取本文件。
//
// 模式：
//   prepare <dir>  通过产品 HTTP API 创建带立项字段的作品并标记最近打开
//   capture <dir> <checkpoint>  记录只读 DB 生产表计数（start/final）
//   verify <dir>   写 summary.json（surface=tauri, driver=ax-native-system-ui）
import { pathToFileURL } from "node:url";
import { AUTHORING_REQUEST_IR, requestFactsFromRecord } from "./lib/native_ui/authoring_request_facts.mjs";
import { assertCapturedNodes } from "./lib/native_ui/authoring_live_evidence.mjs";
import { isMainComposer } from "./lib/native_ui/input_target.mjs";
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { isDeepStrictEqual } from "node:util";
import {
  all,
  broadcastFrames,
  assertCommonEvidence,
  assertProviderAndWire,
  axText,
  evidenceBoundary,
  productionTableCounts,
  read,
  seedFields,
  requestIdentity,
  requestReplies,
  readProviderReadOnlySnapshot,
  turnFacts,
  rewrite,
  write,
  writeNativeSummary,
  withDb,
} from "./lib/native_ui/scenario_evidence.mjs";

const SLICE = "au12-correction-intent-roundtrip";
const FIELD = "main_goal";
const VALUE = "在巡检收网前拿到暗抽主账";
const TITLE = "主线目标";
const BODY = "让沈砚从被动卷入转向主动查账，在巡检收网前拿到暗抽主账。";
const USER_TEXT = "我想修订当前作品的立项设定，包括题材、核心卖点、目标读者和基调。请先生成一份待采纳的设定修订草稿，不要直接写入作品档案。";

async function createWork(dir, ready) {
  const nonce = Date.now();
  const title = `AU12原生修订作品-${nonce}`;
  const response = await fetch(`${ready.api_url}/api/works`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      title,
      genre: "赛博修仙",
      core_selling_point: `灵气账单追债-${nonce}`,
      target_reader: "喜欢设定驱动剧情的读者",
      tone_preference: "冷峻悬疑",
    }),
  });
  assert(response.ok, `创建作品失败: HTTP ${response.status}`);
  const body = await response.json();
  assert(body?.work?.id, "创建作品响应缺少 work id");
  return { workId: body.work.id, workTitle: String(body.work.title ?? title) };
}

export async function prepare(dir) {
  const ready = read(dir, "native-driver-ready.json");
  assert.equal(ready.slice_id, SLICE, "原生 ready.slice_id 与 AU12 场景不一致");
  assert.equal(ready.driver, "external-system-ui", "原生批次驱动标识错误");
  assert.equal(ready.browser_driver_started, false, "原生批次不得启动 Chromium");
  assert.equal(ready.provider, "slice_verify", "AU12 原生批次必须使用 slice_verify");

  const created = await createWork(dir, ready);
  const seed = seedFields(dir);
  const findingWork = withDb(dir, db => all(db,"SELECT id,title,planned_volumes FROM works WHERE id=?",[seed("work_id")])[0]);
  assert(findingWork?.planned_volumes===2 && seed("session_id"),"审读作品缺少已立计划与会话");
  const actualVolumes = withDb(dir,db=>all(db,"SELECT count(*) AS count FROM volumes WHERE work_id=?",[findingWork.id])[0].count);
  assert.equal(actualVolumes,1,"普通审读以计划两卷/实有一卷为来源");

  const config = {
    slice_id: SLICE,
    provider: ready.provider,
    target: { work_id: created.workId, work_title: created.workTitle },
    finding: {work_id:findingWork.id, work_title:findingWork.title, session_id:seed("session_id"),
      draft:"保留这段没有发送的原文。\n第二行暂不提交。",
      edited:"我想修订当前作品的立项设定。先保留两卷，请给我一份能承接两卷的主线目标修订草稿，等我采纳。"},
    user_text: USER_TEXT,
    expected: { field: FIELD, value: VALUE, title: TITLE, body: BODY },
    captures: ["01-workbench", "01b-goal-draft", "02-pending", "03-adopted-overview", "03b-fresh-session", "04-followup"],
    baseline: productionTableCounts(dir),
  };
  write(dir, "native-au12-config.json", config);
  return config;
}

export function capture(dir, checkpoint) {
  const config = read(dir, "native-au12-config.json");
  if (["finding-before","finding-restored","finding-after"].includes(checkpoint)) {
    const {work_id,session_id} = config.finding;
    const snapshot = withDb(dir,db=>({
      reports: all(db,"SELECT id,work_id,adoption_status,findings FROM reconciliation_reports WHERE work_id=? ORDER BY id",[work_id]),
      receipts: all(db,"SELECT id,work_id,session_id,source_turn_ref,action_id,action_type,idempotency_key,status,result FROM author_action_receipts WHERE work_id=? AND session_id=? AND action_type='adjudicate_finding' ORDER BY id",[work_id,session_id]),
      work:all(db,"SELECT revision,main_goal,planned_volumes FROM works WHERE id=?",[work_id]),
      volumes:all(db,"SELECT * FROM volumes WHERE work_id=? ORDER BY id",[work_id]),
      drafts:all(db,"SELECT * FROM drafts WHERE work_id=? ORDER BY id",[work_id]),
    }));
    return write(dir,"au12-"+checkpoint+".json",{...snapshot,at:new Date().toISOString(),provider:readProviderReadOnlySnapshot(dir)});
  }
  assert(checkpoint === "start" || checkpoint === "final" || config.captures.includes(checkpoint),
    `未知 AU12 原生 capture checkpoint: ${checkpoint}`);
  const counts = productionTableCounts(dir);
  const file = path.join(dir, "native-au12-db.json");
  const existing = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, "utf8")) : {};
  rewrite(dir, "native-au12-db.json", { ...existing, [checkpoint]: counts });
}

const latestLogs = (dir, sub) => {
  const base = path.join(dir, sub);
  if (!fs.existsSync(base)) return [];
  return fs.readdirSync(base).filter((name) => name.endsWith(".jsonl")).sort().flatMap((name) =>
    fs.readFileSync(path.join(base, name), "utf8").split("\n").filter(Boolean).map((line) => JSON.parse(line)));
};

const frameOf = (record) => Array.isArray(record?.frame) && record.frame.length >= 5 ? record.frame : null;

// The read must originate in this run and reach a later actual request.
// Historical proposal text and historical observations cannot prove current canon.
export function verifyCurrentProfileRead(records, { workId, sessionId, turnId, text, value, revision, submittedAt }) {
  const calls = records
    .filter(record => record.work_id === workId && record.session_id === sessionId &&
      record.request_body?.run?.parent_turn_ref === turnId)
    .map(record => ({ record, facts: requestFactsFromRecord(record) }));
  assert(calls.length >= 2, "采纳后任务未实际读档并继续");
  assert.equal(new Set(calls.map(({record}) => record.provider_call_ref)).size, calls.length,
    "后续调用身份重复");
  const runId = calls[0].facts.run?.run_id;
  assert(runId, "后续请求缺 run 身份");
  for (const { record, facts } of calls) {
    assert(facts.ok && facts.format === AUTHORING_REQUEST_IR && facts.run?.run_id === runId &&
      facts.run.work_id === workId && facts.run.session_id === sessionId &&
      record.provider_call_ref && record.provider_run_ref && Date.parse(record.ts) >= Date.parse(submittedAt),
      "后续实际请求身份、格式或时序不合格");
    assert.equal(facts.authorMessages.at(-1)?.text, text, "后续作者原话不一致");
    const scope = facts.scopeMessages.filter(message => !message.raw.session_history_run_id).at(-1);
    assert.equal(scope?.scopeContent?.facts?.work?.work_id, workId, "当前作品 scope 错绑");
    assert.equal(Number(scope?.scopeContent?.facts?.work?.version), revision, "当前作品版本不一致");
  }
  const observed = [];
  for (let i = 0; i < calls.length; i++) {
    const { record, facts } = calls[i];
    const lastAuthor = facts.authorMessages.at(-1)?.index;
    for (const result of facts.toolResults) {
      const b = result.raw;
      if (result.messageIndex <= lastAuthor || facts.messages[result.messageIndex]?.session_history_run_id ||
        facts.messages[result.messageIndex]?.role !== "tool" ||
        facts.messages[result.messageIndex]?.provenance !== "tool_result" ||
        b.type !== "observation" || b.status !== "ok" ||
        b.content?.tool !== "archive_read" || b.content?.query !== "profile" ||
        b.coverage?.work_id !== workId || b.coverage?.facet !== "profile" ||
        b.coverage?.summary?.offset !== 0 || b.next_offset !== null ||
        b.coverage?.summary?.returned_graphemes !== b.coverage?.summary?.total_graphemes ||
        !Number.isInteger(b.coverage?.summary?.returned_graphemes) ||
        !b.source_refs?.includes("archive:profile") ||
        !b.content?.summary?.split("\n").includes(`主线目标：${value}`) ||
        !b.content?.observation_ref) continue;
      const producer = calls.slice(0, i).find(({record: source}) =>
        source.response?.status === "ok" && source.response?.body?.tool_calls?.some(call =>
          call.id === b.call_id && call.name === "judgment_decision" &&
          call.arguments?.action === "explore" &&
          call.arguments?.explore_request?.tool === "archive_read" &&
          call.arguments?.explore_request?.query === "profile") &&
        facts.messageFacts.some(message => message.index > lastAuthor && message.index < result.messageIndex &&
          !message.raw.session_history_run_id && message.role === "assistant" && message.provenance === "model" &&
          message.raw.provider_call_ref === source.provider_call_ref &&
          message.raw.provider_run_ref === source.provider_run_ref &&
          message.toolCalls.some(call => call.callId === b.call_id && call.name === "judgment_decision" &&
            call.arguments?.explore_request?.tool === "archive_read" &&
            call.arguments?.explore_request?.query === "profile")));
      if (producer && record.response?.status === "ok" &&
        record.response?.body?.content?.includes(value)) {
        observed.push({ readCall: producer.record.provider_call_ref, consumeCall: record.provider_call_ref,
          observationRef: b.content.observation_ref, reply: record.response.body.content });
      }
    }
  }
  assert(observed.length > 0, "没有绑定本轮真实档案读取、当前权威值与后续回复的证据");
  return { runId, ...observed.at(-1) };
}

function successfulReply(wire, sent, until) {
  const replies = requestReplies(wire, requestIdentity(sent), sent.at);
  if (replies.length !== 1) return null;
  const [reply] = replies;
  const payload = frameOf(reply)[4];
  if (until && reply.at > until) return null;
  return payload.status === "ok" ? payload.response : null;
}

// 前一次连接的 join_ref 即使随后又出现在传输记录里，也不能证明当前会话的审读范围。
function ownsReviewRead(wire, request, target) {
  const preceding = wire.slice(0, wire.indexOf(request));
  const join = preceding.findLast(row => row.direction === "sent" && frameOf(row)?.[3] === "phx_join");
  if (!join) return false;
  const [joinRef, joinRequest, topic, , body] = frameOf(join);
  const identity = requestIdentity(request);
  const scope = [target.work_id, target.session_id];
  if (!isDeepStrictEqual([joinRef, joinRequest, topic, body.work_id, body.session_id],
    [identity.joinRef, identity.joinRef, identity.topic, ...scope])) return false;
  const accepted = successfulReply(preceding, join, request.at);
  return isDeepStrictEqual([accepted?.joined, accepted?.work_id, accepted?.session_id], [true, ...scope]);
}

export function reviewView(wire, target, since, until = null) {
  const topic = "workspace:" + target.work_id;
  const reads = broadcastFrames(wire, {topic, at:since, event:"get_review_report", direction:"sent"});
  const request = reads.findLast(row => !until || row.at <= until);
  if (!request || !ownsReviewRead(wire, request, target)) return null;
  const query = frameOf(request)[4];
  if (!isDeepStrictEqual([query.work_id,query.session_id], [target.work_id,target.session_id])) return null;
  const view = successfulReply(wire, request, until);
  return Array.isArray(view?.revision_follow_ups) ? view : null;
}

export function verifyFindingGoalRequests(records, rows, owner, source) {
  assert(records.length>0,"修订来源缺本次物理调用");
  assert.deepEqual(records.map(r=>[r.provider_run_ref,r.provider_call_ref]).sort(),rows.map(r=>[r.id,r.provider_call_ref]).sort(),
    "实际请求与持久物理调用不匹配");
  for (const record of records) {
    const facts=requestFactsFromRecord(record);
    assert(facts.ok && facts.format===AUTHORING_REQUEST_IR,"实际请求缺少合法作者会话");
    const run=facts.run;
    assert.deepEqual([record.work_id,record.session_id,run.run_id,run.work_id,run.session_id,run.parent_turn_ref],
      [owner.work_id,owner.session_id,owner.run_id,owner.work_id,owner.session_id,owner.turn_id]);
    const author=facts.authorMessages.findLast(m=>!m.raw.session_history_run_id);
    assert.deepEqual([author?.text,author?.sourceRefs.map(r=>r.ref)],[owner.text,[owner.turn_id]],"来源文字不得混入作者原话");
    const scope=facts.scopeMessages.findLast(m=>!m.raw.session_history_run_id)?.scopeContent;
    assert.deepEqual([scope?.work_id,scope?.goal?.source_input_ref,scope?.goal?.finding_source],
      [owner.work_id,owner.turn_id,source],"当前应用 scope 没有原裁决来源");
  }
  return records.map(r=>r.provider_call_ref);
}

function only(rows, message) {
  assert.equal(rows.length,1,message);
  return rows[0];
}

function findingViews(wire,driver,config) {
  function viewed(label,target) {
    const step="open_ledger:"+label;
    const from=only(driver.log.filter(e=>e.op==="step_begin" && e.label===step),"缺档案打开动作");
    const to=only(driver.log.filter(e=>e.op==="step_end" && e.label===step),"缺档案结果");
    const view=reviewView(wire,target,from.at,to.at);
    assert(view,"缺同连接/会话的真实审读视图："+label);
    return view;
  }
  const target=config.finding;
  const initial=viewed("review_start",target);
  assert.deepEqual([initial.report,initial.revision_follow_ups],[null,[]]);
  const active=viewed("adjudicate",target);
  const ready=active.report;
  assert.deepEqual([ready.work_id,ready.adoption_status,active.revision_follow_ups],[target.work_id,"TENTATIVE",[]]);
  const finding=only(ready.findings,"本案须裁决唯一的普通偏离");
  assert.equal(finding.rule,"volume_plan_mismatch");
  assert.deepEqual(finding.source_refs,["work:planned_volumes=2","volumes:actual=1"]);
  const restored=viewed("restored_receipt",target);
  assert.equal(restored.report,null,"末项裁决后仍有活动报告");
  const source=only(restored.revision_follow_ups,"重开后缺少原裁决或出现重复");
  assert.deepEqual(source,{receipt_id:driver.finding.receipt_id,report_id:ready.id,finding_index:0,
    disposition:"revise_design",signal:finding.signal});
  assert.deepEqual(viewed("reopen_receipt",target).revision_follow_ups,[source],"解除来源后原裁决不可重新准备");
  const remote=viewed("foreign_work",{...config.target,session_id:driver.followup_session_id});
  const fresh=viewed("foreign_session",{...target,session_id:driver.finding.fresh_session});
  assert.notEqual(driver.finding.fresh_session,target.session_id);
  assert.notEqual(config.target.work_id,target.work_id);
  assert.deepEqual([remote.revision_follow_ups,fresh.revision_follow_ups],[[],[]],"裁决超出所属作品或会话");
  return source;
}

function findingReceiptSources(wire,config,source,before,restored,after) {
  const target=config.finding, topic="workspace:"+target.work_id;
  const actionFrames=wire.filter(r=>r.direction==="sent" && frameOf(r)?.[2]===topic && frameOf(r)[3]==="author_action");
  const action=only(actionFrames.filter(r=>frameOf(r)[4].action.action_type==="adjudicate_finding"),"普通修订应只裁决一次");
  const scan=only(actionFrames.filter(r=>frameOf(r)[4].action.action_type==="start_full_review"),"须从工作台发起一次真实审读");
  const scanAck=only(requestReplies(wire,requestIdentity(scan),scan.at),"全书审读缺所属回执");
  const scanRun=frameOf(scanAck)[4].response.run_id;
  assert(scanRun && wire.some(r=>r.direction==="received" && r.at>=scan.at && r.at<=before.at &&
    frameOf(r)?.[3]==="turn_result" && frameOf(r)[4].agent_run?.run_id===scanRun &&
    frameOf(r)[4].agent_run.profile_ref==="ledger_reconciliation_v1" && frameOf(r)[4].status==="completed"),"扫描没有同 run 的真实完成结果");
  const command=frameOf(action)[4].action;
  assert.deepEqual([command.payload.report_id,command.payload.finding_index,command.payload.disposition],
    [source.report_id,0,source.disposition]);
  const ack=only(requestReplies(wire,requestIdentity(action),action.at),"裁决缺同连接的唯一 ACK");
  assert.equal(frameOf(ack)[4].status,"ok");
  const response=frameOf(ack)[4].response;
  assert.deepEqual([response.received,response.action_status,response.receipt_id,response.report_status,response.follow_up],
    [true,"applied",source.receipt_id,"ACCEPTED",source.disposition]);
  const broadcast=only(wire.filter(r=>r.direction==="received" && r.at>=action.at && frameOf(r)?.[2]===topic &&
    frameOf(r)[3]==="action_result" && frameOf(r)[4].action_id===command.action_id),"裁决缺唯一广播");
  const applied=frameOf(broadcast)[4];
  assert.deepEqual([applied.receipt_id,applied.report_id,applied.finding_index,applied.dispositioned_by],
    [source.receipt_id,source.report_id,0,"author"]);
  assert.deepEqual(before.receipts,[]);
  const entry=only(restored.receipts,"缺持久裁决回执"), content=JSON.parse(entry.result);
  assert.deepEqual([entry.id,entry.work_id,entry.session_id,entry.action_id,entry.idempotency_key,entry.status],
    [source.receipt_id,target.work_id,target.session_id,command.action_id,command.idempotency_key,"applied"]);
  assert.deepEqual([content.report_id,content.finding_index,content.disposition,content.follow_up,content.dispositioned_at],
    [source.report_id,0,source.disposition,source.disposition,applied.dispositioned_at]);
  const report=only(before.reports,"扫描须生成独立报告"), closed=only(restored.reports,"接受后缺原报告");
  const prior=only(JSON.parse(report.findings).items,"原报告条目不唯一"), last=only(JSON.parse(closed.findings).items,"末项消失");
  assert.deepEqual([report.id,closed.id,report.adoption_status,closed.adoption_status,prior.signal,last.signal,last.disposition,last.dispositioned_at],
    [source.report_id,source.report_id,"TENTATIVE","ACCEPTED",source.signal,source.signal,source.disposition,applied.dispositioned_at]);
  assert.deepEqual(restored.provider,before.provider,"裁决、恢复、准备期间发生了模型调用");
  assert.deepEqual(after.receipts,restored.receipts);
  assert.deepEqual(after.reports,restored.reports);
  for(const table of ["work","volumes","drafts"]) {
    assert.deepEqual(restored[table],before[table],"准备阶段改写了 "+table);
    assert.deepEqual(after[table],before[table],"未采纳的修订改写了 "+table);
  }
  return {scan_run:scanRun,action_id:command.action_id,adjudicated_at:applied.dispositioned_at};
}

function findingGoalOutcome(dir,evidence,config,source,driver) {
  const target=config.finding, topic="workspace:"+target.work_id;
  const messages=evidence.wire.filter(r=>r.direction==="sent" && frameOf(r)?.[2]===topic && frameOf(r)[3]==="user_message");
  const sent=only(messages,"此作品只允许显式提交的一次作者消息");
  const body=frameOf(sent)[4], turn=turnFacts(evidence.wire,sent);
  assert.equal(frameOf(turn.ack)?.[4].status,"ok");
  const ack=frameOf(turn.ack)[4].response;
  assert.deepEqual([body.work_id,body.session_id,body.text,body.finding_receipt_ref,body.turn_id,ack.received],
    [target.work_id,target.session_id,target.edited,source.receipt_id,driver.finding.sent_turn,true]);
  assert(!Object.hasOwn(body,"generate_micro_plan"),"修订提交不携带退役规划标记");
  const owner={...target,text:body.text,turn_id:turn.turnId,run_id:ack.run_id};
  assert(owner.run_id,"修订缺执行身份");
  const stored=withDb(dir,db=>all(db,"SELECT role,content FROM interactions WHERE workspace_id=? AND session_id=? AND turn_id=? AND role IN ('user','assistant')",
    [owner.work_id,owner.session_id,owner.turn_id]));
  const author=JSON.parse(only(stored.filter(r=>r.role==="user"),"缺唯一作者消息").content);
  assert.deepEqual([author.text,author.finding_receipt_ref,author.agent_run_id],[owner.text,source.receipt_id,owner.run_id]);
  const calls=evidence.llmRecords.filter(r=>r.request_body?.run?.run_id===owner.run_id);
  const rows=withDb(dir,db=>all(db,"SELECT id,provider_call_ref FROM provider_runs WHERE agent_run_id=?",[owner.run_id]));
  const refs=verifyFindingGoalRequests(calls,rows,owner,source);
  assert(calls.every(r=>Date.parse(r.ts)>=Date.parse(sent.at)),"发送前发生修订调用");
  const result=only(turn.results.map(r=>frameOf(r)[4]).filter(b=>b.turn_id===owner.turn_id &&
    b.adoption_state?.pending?.length),"缺来源作者的真实修订候选");
  const saved=JSON.parse(only(stored.filter(r=>r.role==="assistant"),"缺唯一落盘交付").content).turn_result;
  const [candidate]=result.adoption_state.pending;
  assert.deepEqual(saved.adoption_state.pending,result.adoption_state.pending);
  assert.deepEqual([result.agent_run.run_id,result.work_id,result.session_id,result.truthfulness.production_write_performed,
    result.truthfulness.artifact_adopted,candidate.artifact_type,candidate.adoption_status],
    [owner.run_id,owner.work_id,owner.session_id,false,false,"work_skeleton_suggestion","TENTATIVE"]);
  const item=only(candidate.payload.items,"修订候选条目必须唯一");
  const model=only(calls.filter(c=>c.provider_call_ref===item.provider_call_ref),"候选缺同源真实调用");
  const proposal=only(model.response.body.tool_calls.filter(c=>c.name==="propose_work_profile_revision"),"模型未提出立项调整");
  assert.equal(candidate.source_tool_result_ref,"judgment_tool:"+proposal.id);
  assert.deepEqual([item.title,item.body,item.skeleton_field,item.skeleton_value],
    [proposal.arguments.title,proposal.arguments.body,proposal.arguments.field,proposal.arguments.value]);
  return {run_id:owner.run_id,turn_id:turn.turnId,provider_calls:refs,artifact_id:candidate.artifact_id,body:item.body,sent_at:sent.at};
}

function verifyFindingRevision(dir,evidence,config,driver,common) {
  const source=findingViews(evidence.wire,driver,config);
  const snapshots=["before","restored","after"].map(tag=>read(dir,"au12-finding-"+tag+".json"));
  const receipt=findingReceiptSources(evidence.wire,config,source,...snapshots);
  const outcome=findingGoalOutcome(dir,evidence,config,source,driver);
  const captures=name=>{
    const nodes=read(dir,name+".ax.json");
    const capture=assertCapturedNodes(dir,name,nodes,driver,common);
    return {at:capture.at,text:axText(dir,name),composer:nodes.find(n=>isMainComposer(n))};
  };
  const draft=captures("05-original-draft"), other=captures("06-other-work"), detached=captures("07-detached");
  const prepared=captures("08-finding-goal"), edited=captures("09-edited-finding"), candidate=captures("10-review-candidate");
  const fresh=captures("11-other-session");
  const submit=only(driver.log.filter(e=>e.op==="step_begin" && e.label==="submit_finding_goal"),"缺显式发送");
  const relaunch=only(driver.log.filter(e=>e.op==="step_end" && e.label==="relaunch_finding_work"),"缺真实重开");
  assert(draft.at<other.at && other.at<relaunch.at && relaunch.at<detached.at && detached.at<prepared.at &&
    prepared.at<edited.at && edited.at<submit.at && submit.at<=outcome.sent_at && outcome.sent_at<candidate.at && candidate.at<fresh.at);
  assert.equal(draft.composer.value,config.finding.draft);
  const badge="修订来源："+source.signal;
  assert(!draft.text.includes(badge) && !draft.text.includes("解除修订来源，返回原输入方式"),"已存在草稿被套用新的修订目标");
  assert(!other.text.includes("准备修订") && !fresh.text.includes("准备修订"),"其它作用域出现准备修订动作");
  assert(prepared.text.includes(badge) && prepared.composer.value.includes(source.signal));
  assert.equal(detached.composer.value,prepared.composer.value);
  assert(!detached.text.includes(badge) && edited.text.includes(badge));
  assert.equal(edited.composer.value,config.finding.edited);
  assert.notEqual(prepared.composer.value,config.finding.edited);
  assert(candidate.text.includes(outcome.body) && candidate.text.includes("采纳为全书规划"));
  return {...source,...receipt,...outcome};
}

export function verify(dir) {
  const config = read(dir, "native-au12-config.json");
  const { ready, ui } = assertCommonEvidence(dir, {
    sliceId: SLICE,
    minScreenshots: 3,
    minimumWaits: 8,
    requiredKinds: ["input", "ack", "turn", "maintenance", "adoption"],
  });
  assert.equal(ready.slice_id, SLICE);
  const wire = assertProviderAndWire(dir, {
    minUserMessages: 1,
    minTurnResults: 2,
    minProviderStarts: 1,
  });

  const driver = read(dir, "native-au12-driver-log.json");
  const draftNodes = read(dir, "01b-goal-draft.ax.json");
  const draftCapture = assertCapturedNodes(dir, "01b-goal-draft", draftNodes, driver, { ready, ui });
  const submit = driver.log.find((entry) => entry.op === "step_begin" && entry.label === "submit_prepared_goal");
  assert(submit && draftCapture.at <= submit.at, "缺少提交前的真实目标草稿证据");
  assert(draftNodes.some((node) => isMainComposer(node) && node.value === config.user_text),
    "目标草稿未在真实输入框中完整展示");
  assert(axText(dir, "01b-goal-draft").includes("新讨论：编辑并发送后才会开始"), "缺少新讨论路由提示");
  const goalMessages = wire.userMessages.filter((record) => {
    const body = frameOf(record)?.[4] ?? {};
    return body.text === config.user_text && body.work_id === config.target.work_id;
  });
  assert.equal(goalMessages.length, 1, "目标只允许显式提交一次");
  const userMessage = goalMessages[0];
  assert(userMessage.at >= submit.at, "档案准备阶段错误发送了请求");
  assert(!Object.hasOwn(frameOf(userMessage)[4], "generate_micro_plan"), "目标提交不携带退役规划标记");

  const turnResult = wire.turnResults.find((record) => {
    const body = frameOf(record)?.[4] ?? {};
    const pending = body.adoption_state?.pending ?? [];
    return body.turn_id === frameOf(userMessage)[4].turn_id &&
      pending.some((entry) => entry.artifact_type === "work_skeleton_suggestion");
  });
  assert(turnResult, "未收到 pending work_skeleton_suggestion 的 turn_result");
  const turnBody = frameOf(turnResult)[4];
  const pending = (turnBody.adoption_state?.pending ?? []).find(
    (entry) => entry.artifact_type === "work_skeleton_suggestion");
  const item = pending?.payload?.items?.[0] ?? pending?.items?.[0] ?? null;
  assert.equal(item?.skeleton_field, config.expected.field, "pending skeleton_field 错误");
  assert.equal(item?.skeleton_value, config.expected.value, "pending skeleton_value 错误");
  assert.equal(String(item?.body ?? ""), config.expected.body, "pending body 与显式提案不一致");
  assert.equal(turnBody.truthfulness?.production_write_performed, false, "pending 轮直接写入作品");
  assert.equal(turnBody.frame_summary?.frame_type, "execution_candidate", "pending 帧类型错误");
  assert.equal(turnBody.orchestrator_decision?.decision_type, "exploration", "pending 决策类型错误");

  const actionResult = wire.wire.find((record) => {
    const frame = frameOf(record);
    return frame?.[0] !== undefined && frame?.[3] === "action_result" &&
      frame[4]?.status === "accepted" && frame[4]?.action_type === "adopt";
  });
  assert(actionResult, "缺少真实 accept action_result");

  const adoptedTurn = wire.turnResults.find((record) => {
    const body = frameOf(record)?.[4] ?? {};
    return body.truthfulness?.artifact_adopted === true;
  });
  assert(adoptedTurn, "缺少 artifact_adopted 的采纳 turn_result");

  const appRecords = latestLogs(dir, "app-log");
  const judgment = appRecords.find(
    (record) => record.event === "judgment.decided.done" && record.action === "work_profile_revision");
  assert(judgment, "app-log 缺少 work_profile_revision 判断决策");
  const adoption = appRecords.find(
    (record) => record.event === "adoption.evaluate.done" && record.decision_type === "adopt_tentative");
  assert(adoption, "app-log 缺少 adopt_tentative 采纳评估");

  const work = withDb(dir, (db) => all(db, "SELECT main_goal, revision FROM works WHERE id = ?",
    [config.target.work_id])[0]);
  assert(work, "隔离 DB 中作品不存在");
  assert.equal(String(work.main_goal ?? ""), config.expected.value, "采纳后 works.main_goal 未回写");
  assert(Number(work.revision) >= 2, "采纳后 works.revision 未递增");

  const leaked = withDb(dir, (db) => all(db,
    "SELECT id FROM memory_items WHERE work_id = ? AND (content LIKE ? OR summary LIKE ?)",
    [config.target.work_id, `%${config.expected.value}%`, `%${config.expected.title}%`]));
  assert.equal(leaked.length, 0, "立项修订采纳产生了 world_setting 记忆副作用");

  const axFinal = `${axText(dir, "03-adopted-overview")}\n${axText(dir, "02-pending")}`;
  assert(axFinal.includes(config.expected.value), "原生窗口概览未显示采纳后的 main_goal");
  assert(axFinal.includes("全书规划建议") || axFinal.includes("采纳为全书规划"),
    "原生窗口未显示 pending 候选/采纳动作");

  const followups = wire.userMessages.filter(record =>
    frameOf(record)?.[4]?.turn_id === driver.followup_turn_id &&
    frameOf(record)?.[4]?.work_id === config.target.work_id &&
    frameOf(record)?.[4]?.text === "请围绕刚刚修订的主线目标，继续推进下一段冲突。");
  assert.equal(followups.length, 1, "缺少唯一后续作者请求");
  const followup = followups[0], followupBody = frameOf(followup)[4];
  assert(followup.at >= adoptedTurn.at, "后续作者请求早于采纳");
  const sourceSessionId = frameOf(userMessage)[4].session_id;
  assert(followupBody.session_id && followupBody.session_id !== sourceSessionId &&
    followupBody.session_id === driver.followup_session_id, "采纳后必须从真实新会话验证权威值");
  const freshSession = appRecords.filter(record => record.event === "work_session.create.done" &&
    record.work_id === config.target.work_id && record.session_id === followupBody.session_id &&
    !record.source_session_ref && !record.source_turn_ref);
  assert.equal(freshSession.length, 1, "缺少同作品的新会话持久创建证据");
  const freshNodes = read(dir, "03b-fresh-session.ax.json");
  const freshCapture = assertCapturedNodes(dir, "03b-fresh-session", freshNodes, driver, { ready, ui });
  assert(freshCapture.at >= adoptedTurn.at && freshCapture.at <= followup.at, "新会话截图时序不合格");

  const consumed = verifyCurrentProfileRead(wire.llmRecords, {
    workId: config.target.work_id, sessionId: followupBody.session_id,
    turnId: followupBody.turn_id, text: followupBody.text,
    value: config.expected.value, revision: Number(work.revision), submittedAt: followup.at,
  });
  const delivered = wire.turnResults.find(record =>
    frameOf(record)?.[4]?.turn_id === followupBody.turn_id &&
    frameOf(record)?.[4]?.assistant_message?.text === consumed.reply);
  assert(delivered && frameOf(delivered)[4].truthfulness?.production_write_performed === false,
    "后续读档回复未实际交付或发生意外写入");
  assert(axText(dir, "04-followup").includes(consumed.reply), "真实窗口未呈现已求证的回复");

  const finding=verifyFindingRevision(dir,wire,config,driver,{ready,ui});
  for(const record of wire.llmRecords.filter(r=>r.work_id===config.target.work_id)) {
    assert(!requestFactsFromRecord(record).scopeMessages.some(s=>s.scopeContent?.goal?.finding_source),"普通讨论携带了别的裁决");
  }
  const baseline = config.baseline ?? {};
  const finalCounts = productionTableCounts(dir);
  const newTabes = Object.keys(baseline).filter((table) =>
    (finalCounts[table] ?? 0) < (baseline[table] ?? 0));
  assert.equal(newTabes.length, 0, `生产表计数回退: ${newTabes.join(",")}`);

  const checks = {
    last_finding_receipt_recovered_and_sent_explicitly: Boolean(finding.receipt_id && finding.artifact_id),
    real_tauri_window_launched: ui.driver === "ax-native-system-ui" && ready.browser_driver_started === false,
    profile_correction_sent_from_visible_action: Boolean(userMessage),
    explicit_field_proposal_pending: Boolean(pending && item),
    no_direct_production_write_before_accept: turnBody.truthfulness?.production_write_performed === false,
    real_accept_action_resolved: Boolean(actionResult && adoptedTurn),
    works_main_goal_written_only: String(work.main_goal ?? "") === config.expected.value,
    revision_incremented: Number(work.revision) >= 2,
    no_world_setting_memory_side_effect: leaked.length === 0,
    archive_overview_shows_adopted_value: axFinal.includes(config.expected.value),
    draft_prepared_before_explicit_submit: draftCapture.at <= submit.at && userMessage.at >= submit.at,
    fresh_session_authoritative_read: freshSession.length === 1 && sourceSessionId !== followupBody.session_id,
    adopted_value_enters_model_request: Boolean(consumed.readCall && consumed.consumeCall && delivered),
    no_production_table_regression: newTabes.length === 0,
  };
  const summary = writeNativeSummary(dir, {
    sliceId: SLICE,
    checks,
    measured: {
      work_id: config.target.work_id,
      work_title: config.target.work_title,
      turn_id: frameOf(turnResult)[4]?.turn_id,
      adopted_turn_id: frameOf(adoptedTurn)[4]?.turn_id,
      pending_field: item?.skeleton_field,
      pending_value: item?.skeleton_value,
      works_main_goal: work.main_goal,
      works_revision: Number(work.revision),
      current_profile_read: consumed,
      finding_revision: finding,
      driver: ui.driver,
      surface: "tauri",
    },
    extra: {
      behavior: {
        name: "work_profile_correction_explicit_field_proposal_adopted_into_works",
        assertions: Object.keys(checks).filter((key) => checks[key]),
      },
      turn_ids: [frameOf(turnResult)[4]?.turn_id, frameOf(adoptedTurn)[4]?.turn_id].filter(Boolean),
      key_events: ["channel.user_message.start", "judgment.decided.done",
        "channel.author_action.start", "adoption.evaluate.start", "adoption.evaluate.done",
        "channel.author_action.done", "channel.user_message.done"],
      evidence_boundary: evidenceBoundary(),
    },
  });
  assert.equal(summary.all_checks_passed, true, `AU12 原生断言失败: ${JSON.stringify(checks)}`);
  return summary;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [mode, dir, extra] = process.argv.slice(2);
  if (!dir) throw new Error("usage: node scripts/native_au12_evidence.mjs <prepare|capture|verify> <dir> [checkpoint]");
  if (mode === "prepare") await prepare(dir);
  else if (mode === "capture") capture(dir, extra);
  else if (mode === "verify") verify(dir);
  else throw new Error(`unknown mode: ${mode}`);
}
