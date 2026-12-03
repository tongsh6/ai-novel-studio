// B71 原生证据核验：只消费隔离批次的真实请求、AX/截图、WS 和只读 DB。
//
// 本文件保持既有 CLI/导出入口，只做薄组合：
// - authoring_capture_evidence：启动前后 prepare/capture 与只读 DB 快照
// - authoring_run_evidence：批次证据读取、纯判据输入归一与结果落盘
// - authoring_scenario_evidence：无 I/O 的场景判据
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { createHash } from "node:crypto";
import { isDeepStrictEqual } from "node:util";
import { scanAuthorVisibleTexts } from "./lib/author_visible/leak_scan.mjs";
import { CANON_TABLES, compareAuthoringCanonSnapshots } from "./lib/native_ui/authoring_canon_evidence.mjs";
import { actionAck, actionFrame, actionResult, actionTurnResult, resolvedEntry, selectPendingAction, writerArtifactMatch } from "./lib/native_ui/authoring_pending_evidence.mjs";
import { requestFactsFromRecord } from "./lib/native_ui/authoring_request_facts.mjs";
import { assertProgressWaitLedger, readBackendRestartReceipt } from "./native_ui_wait.mjs";
import { resumeCapture, sessionShowCapture } from "./lib/native_ui/native_http_evidence.mjs";
import { readProviderRuns, scopeForProviderCall } from "./lib/native_ui/authoring_call_evidence.mjs";
import {
  LAST_PAGE_ANCHOR,
  nativeCallFailureSummary,
} from "./lib/native_ui/authoring_scenario_evidence.mjs";
import { verifyRevisionBatch } from "./lib/native_ui/authoring_revision_run_evidence.mjs";
import {
  capturePending,
  restorePendingSource,
  verifyRestoredPending,
  verifyPendingBatch,
} from "./lib/native_ui/authoring_pending_run_evidence.mjs";
import { auditG2Batch, auditR05Batch, verifyLiveBatch, verifyMissionBatch } from "./lib/native_ui/authoring_live_evidence.mjs";
import { verifyBehaviorBatch } from "./lib/native_ui/authoring_behavior_evidence.mjs";
import { verifyConfirmationBatch } from "./lib/native_ui/authoring_confirmation_evidence.mjs";
import { verifyAutoMaintenanceBatch } from "./lib/native_ui/authoring_auto_maintenance_evidence.mjs";
import { verifyMemoryDetailBatch } from "./lib/native_ui/authoring_memory_detail_evidence.mjs";
import { verifyAnswerModeBatch } from "./lib/native_ui/authoring_answer_mode_evidence.mjs";
import {
  characterRequestChecks,
  characterOutcomeChecks,
  continuationOutcomeChecks,
  continuationDeliveryChecks,
  continuationRecoveryChecks,
  continuationRequestChecks,
  fullReadOutcomeChecks,
  nativeRequestChecks,
  nativeStageHistoryPreserved,
  planningOutcomeChecks,
  planningRequestOwnership,
  planningRestoreChecks,
  planningIsolationChecks,
  requestBodiesOf,
} from "./lib/native_ui/authoring_scenario_evidence.mjs";
import { authoringScope, readAuthoringHistory } from "./lib/native_ui/authoring_history_evidence.mjs";
import { COMPLETE_PLAN_MESSAGE, OWNER_LOSS_MESSAGE, STEER_PLAN_MESSAGE, providerFreeInterval, planningOwnerLossState, planningSteerEvidence, planningCreativeDeliveryChecks, planningPauseEvidence, planningProtocolEvidence } from "./lib/native_ui/authoring_planning_evidence.mjs";
import {
  capture,
  planningCanonSnapshot,
  prepare,
  readConfig,
} from "./lib/native_ui/authoring_capture_evidence.mjs";
import {
  authoringRunFacts,
  assertExplicitRunMode,
  authoringVisibleText,
  collectAuthoringRun,
  explorationFacts,
  fingerprintUnchanged,
  finishVerification,
  readCheckpoint,
  verificationExtra,
} from "./lib/native_ui/authoring_run_evidence.mjs";
import {
  all,
  assertProviderAndWire,
  withDb,
  broadcastFrames,
  frameBody,
  frameOf,
  requestIdentity,
  requestReplies,
  sentUserMessages,
  transport,
  turnFacts,
} from "./lib/native_ui/scenario_evidence.mjs";

export {
  capture,
  characterRequestChecks,
  continuationRequestChecks,
  nativeStageHistoryPreserved,
  planningCanonSnapshot,
  prepare,
};

const MESSAGE = "「灰烬中的手印」这章我怀疑有重复，请把全章核对一遍。";
const CONTINUATION_MESSAGE = "先写第01章正文草稿，再做质量复核；这是一项可恢复的长任务。";
const PLANNING_MESSAGE = "请按先核对再补齐计划设计一个角色，再设计相关世界设定；这是一项可恢复的长任务。";
const CHARACTER_MESSAGE = "先看看当前已有角色阵容，然后设计一个与主角形成镜像冲突的主要反派；这是一项可恢复的长任务。";

const CONTINUATION_SPEC = Object.freeze({
  common: {
    sliceId: "b71-authoring-transcript",
    minScreenshots: 3,
    minimumWaits: 9,
    allowVerificationFailureMarker: true,
  },
  wire: { minUserMessages: 1, minTurnResults: 1, minProviderStarts: 3 },
  message: CONTINUATION_MESSAGE,
  missingInput: "缺少正文创作作者输入",
  missingAck: "真实输入 ack 缺 run_id",
  missingCompleted: "缺少同一 run 的完成结果",
  completedTurn: "last",
  requireRunMode: "durable",
  requireSubmissionMode: "durable",
});

const CHARACTER_SPEC = Object.freeze({
  common: {
    sliceId: "b71-authoring-profiles",
    minScreenshots: 2,
    minimumWaits: 9,
    allowVerificationFailureMarker: true,
  },
  wire: { minUserMessages: 1, minTurnResults: 1, minProviderStarts: 2 },
  message: CHARACTER_MESSAGE,
  missingInput: "缺少角色设计作者输入",
  missingAck: "真实输入 ack 缺 run_id",
  missingCompleted: "缺少角色设计同一 run 的完成结果",
  completedTurn: "last",
  requireRunMode: "durable",
  requireSubmissionMode: "durable",
});

const PLANNING_SPEC = Object.freeze({
  common: {
    sliceId: "b71-authoring-planning",
    minScreenshots: 3,
    minimumWaits: 9,
    allowVerificationFailureMarker: true,
  },
  wire: { minUserMessages: 1, minTurnResults: 3, minProviderStarts: 6 },
  message: PLANNING_MESSAGE,
  missingInput: "缺少计划/重规划真实作者输入",
  missingAck: "真实输入 ack 缺 run_id",
  missingCompleted: "缺少同一计划 run 的完成结果",
  completedTurn: "last",
  requireRunMode: "durable",
  requireSubmissionMode: "durable",
});

const FULL_READ_SPEC = Object.freeze({
  common: {
    sliceId: "b71-first-consumer",
    minScreenshots: 2,
    minimumWaits: 6,
    allowVerificationFailureMarker: true,
  },
  wire: { minUserMessages: 1, minTurnResults: 1, minProviderStarts: 3 },
  message: MESSAGE,
  missingInput: "缺少全章核对作者输入",
  missingAck: "真实输入 ack 缺 run_id",
  missingCompleted: "缺少同一 bounded run 的完成结果",
  completedTurn: "first",
  requireRunMode: "bounded",
});

const failureLabel = (label, gap) => (gap ? `${label} (${gap})` : label);

function continuationRecovery(dir, run) {
  const { wire } = run.evidence;
  const commands = broadcastFrames(wire, { topic: run.scope.topic, at: run.sent.at,
    event: "agent_command", direction: "sent" }).filter(entry => frameBody(entry)?.command === "steer");
  const steer = commands.length === 1 ? frameBody(commands[0]) : {};
  const reply = commands.length === 1 ? frameBody(turnFacts(wire, commands[0]).ack)?.response : null;
  const db = withDb(dir, database => ({
    events: all(database, "SELECT sequence,event_type,visibility,reason_codes,payload FROM agent_events WHERE run_id=? ORDER BY sequence",
      [run.runId]).map(row => ({...row, reasons: JSON.parse(row.reason_codes), data: JSON.parse(row.payload)})),
    errors: all(database, "SELECT p.id,p.provider_call_ref,p.status,o.status AS output_status,o.error_summary FROM provider_runs p JOIN provider_outputs o ON o.provider_run_id=p.id AND o.provider_call_ref=p.provider_call_ref AND o.agent_run_id=p.agent_run_id WHERE p.agent_run_id=? AND p.status='failed'",
      [run.runId]),
  }));
  const checks = continuationRecoveryChecks({
    commands: commands.map(frameBody), reply, runId: run.runId, parent: frameBody(run.sent),
    events: db.events, timeoutUi: authoringVisibleText(dir, "02-awaiting")
  });
  return {steer: {...steer, source_turn_ref: reply?.source_turn_ref}, errors: db.errors, checks};
}

export function verifyContinuation(dir) {
  const run = collectAuthoringRun(dir, CONTINUATION_SPEC);
  const recovery = continuationRecovery(dir, run);
  const request = continuationRequestChecks(run.calls.records, run.history.transcript, recovery.steer, readProviderRuns(dir, run.scope));
  const start = readCheckpoint(dir, "start");
  const final = readCheckpoint(dir, "final");
  const canon = compareAuthoringCanonSnapshots(start.authoring_canon, final.authoring_canon);
  const driver = JSON.parse(readTextFile(dir, "native-b71-driver-log.json"));
  const gap = nativeCallFailureSummary(run.calls);
  const checks = {
    ...continuationOutcomeChecks({
      visible: authoringVisibleText(dir, "03-final"),
      turnResult: run.completed,
      runId: run.runId,
      start: start.db_production_counts,
      final: final.db_production_counts,
      fingerprintUnchanged: fingerprintUnchanged(dir),
    }),
    ...canon.checks,
    ...recovery.checks,
    ...continuationDeliveryChecks(run, request.measured, recovery.errors, driver),
    ...request.checks,
    ...run.calls.checks,
  };
  const measured = {
    parent_turn_id: run.facts.turnId,
    run_id: run.runId,
    recovered_turn_id: run.completed.turn_id,
    ...request.measured,
    native_call: run.calls.measured,
  };
  return finishVerification(dir, {
    checks,
    measured,
    sliceId: "b71-authoring-transcript",
    label: failureLabel("B71 CP4a 原生续行创作", gap),
    successPrefix: "B71 CP4a 原生验收通过",
    extra: verificationExtra({
      checks,
      common: run.common,
      turnId: run.completed.turn_id,
      turnIds: [run.facts.turnId, run.completed.turn_id],
      behavior: {
        native_request: request.measured,
        native_call: run.calls.measured,
      },
    }),
  });
}

export function verifyCharacterDesign(dir) {
  const run = collectAuthoringRun(dir, CHARACTER_SPEC);
  const driver = JSON.parse(readTextFile(dir, "native-b71-driver-log.json"));
  assert.equal(driver.run_id, run.runId);
  assert.equal(driver.parent_turn_id, run.facts.turnId);
  assert.equal(driver.turn_id, run.completed.turn_id, "候选结果须与实际驱动所见末次结果一致");
  const request = characterRequestChecks(run.calls.records, run.history.transcript);
  const gap = nativeCallFailureSummary(run.calls);
  const checks = {
    ...characterOutcomeChecks({
      visible: authoringVisibleText(dir, "03-candidate"),
      why: authoringVisibleText(dir, "03-final"),
      turnResult: run.completed,
      ackBody: run.ackBody,
      runId: run.runId,
      start: readCheckpoint(dir, "start").db_production_counts,
      final: readCheckpoint(dir, "final").db_production_counts,
      fingerprintUnchanged: fingerprintUnchanged(dir),
      request,
    }),
    ...run.calls.checks,
  };
  const measured = {
    parent_turn_id: run.facts.turnId,
    run_id: run.runId,
    recovered_turn_id: run.completed.turn_id,
    ...request.measured,
    native_call: run.calls.measured,
  };
  return finishVerification(dir, {
    checks,
    measured,
    sliceId: "b71-authoring-profiles",
    label: failureLabel("B71 CP4b 原生角色创作", gap),
    successPrefix: "B71 CP4b 原生角色创作验收通过",
    extra: verificationExtra({
      checks,
      common: run.common,
      turnId: run.completed.turn_id,
      turnIds: [run.facts.turnId, run.completed.turn_id],
      behavior: {
        native_request: request.measured,
        native_call: run.calls.measured,
      },
    }),
  });
}

// AU09/R08 uses the same canonical run/provider and actual author-action evidence.
export function verifyCharacterEvolution(dir) {
  const sliceId = "au09-character-evolution-roundtrip";
  const message = "记录林烬的当前状态：矿区冲突后右臂重伤，只生成一个待采纳角色演化事件。";
  assert.equal(readConfig(dir).message, message, "evolution author input differs from registered scenario");
  const run = collectAuthoringRun(dir, {
    common: { sliceId, minScreenshots: 3, minimumWaits: 9, allowVerificationFailureMarker: true },
    wire: { minUserMessages: 1, minTurnResults: 1, minProviderStarts: 1 },
    message, missingInput: "缺少角色演化作者输入", missingAck: "缺少实际 run",
    missingCompleted: "缺少实际角色演化交付", completedTurn: "last", requireRunMode: "bounded",
  });

  const pending = run.completed.adoption_state?.pending;
  assert.equal(pending?.length, 1, "演化只允许一个候选");
  const artifact = pending[0], items = artifact.payload?.items;
  assert.equal(items?.length, 1, "演化候选只允许一个事件");
  const item = items[0];
  const action = selectPendingAction(run.completed, { artifactId: artifact.artifact_id, actionType: "accept" });
  const wire = run.evidence.wire;
  const identity = { topic: frameOf(run.sent)[2], since: run.sent.at, action };
  const sent = actionFrame(wire, identity);
  actionAck(wire, sent, { actionStatus: "accepted" });
  const receipt = frameBody(actionResult(wire, { ...identity, since: sent.at, actionStatus: "accepted" }));
  const actionTurn = frameBody(actionTurnResult(wire, {
    topic: identity.topic, since: sent.at, parentTurnRef: run.completed.turn_id,
  }));
  const resolved = resolvedEntry(actionTurn, artifact.artifact_id, "ACCEPTED");
  const persisted = receipt.persistence;
  const [start, candidate, afterWhy, final] = ["start", "after-source", "after-why", "final"]
    .map(name => readCheckpoint(dir, name));
  const canonical = run.history.transcript;
  const calls = canonical.messages.flatMap(m => m.role === "assistant" && m.provenance === "model"
    ? m.blocks.filter(b => b.type === "tool_call" && b.name === "character_evolution") : []);
  const requests = run.calls.records.map(requestFactsFromRecord);
  const memory = final.evolution_facts.memory_items[0];
  const receipts = final.evolution_facts.action_receipts;
  const candidateVisible = authoringVisibleText(dir, "after-source");
  const whyVisible = authoringVisibleText(dir, "why");
  const protectedTables = CANON_TABLES.filter(table => !["memory_items", "author_action_receipts"].includes(table));

  const checks = {
    actual_source_main_agent: run.history.record.profile_ref === "judgment_loop_v1" &&
      requests.length > 0 && requests.every(f => f.ok && f.run?.run_id === run.runId &&
        f.run.profile_ref === "judgment_loop_v1" && isDeepStrictEqual(f.system, requests[0].system)),
    exactly_one_native_evolution_event: calls.length === 1 && calls[0].arguments?.items?.length === 1 &&
      calls[0].arguments.items[0].memory_subtype === "CURRENT_STATE" &&
      item.memory_subtype === "CURRENT_STATE" && artifact.artifact_type === "character_evolution_seed" &&
      artifact.adoption_status === "TENTATIVE" && writerArtifactMatch({ artifact, records: run.calls.records }).ok,
    actual_requested_event_preserved: item.title.includes("林烬") && item.body.includes("右臂重伤"),
    no_automatic_adoption: run.completed.truthfulness?.production_write_performed === false &&
      run.completed.truthfulness?.artifact_adopted === false,
    ...compareAuthoringCanonSnapshots(start.authoring_canon, candidate.authoring_canon).checks,
    candidate_and_why_visible: candidateVisible.includes("角色演化记忆草稿") &&
      candidateVisible.includes(item.title) && candidateVisible.includes(item.body) &&
      candidateVisible.includes("保存到作品档案") && whyVisible.includes("不会重新调用模型"),
    author_safe_visible_copy: scanAuthorVisibleTexts([candidateVisible, whyVisible, authoringVisibleText(dir, "final")]).ok,
    why_and_adoption_provider_free: isDeepStrictEqual(candidate.provider_facts, afterWhy.provider_facts) &&
      isDeepStrictEqual(candidate.provider_facts, final.provider_facts),
    why_canon_unchanged: compareAuthoringCanonSnapshots(candidate.authoring_canon, afterWhy.authoring_canon).checks.no_canon_write,
    exactly_one_memory_after_author_accept: start.evolution_facts.memory_items.length === 0 &&
      candidate.evolution_facts.memory_items.length === 0 && final.evolution_facts.memory_items.length === 1 &&
      memory?.work_id === run.workId && memory.type === "CURRENT_STATE" && memory.status === "CONFIRMED" &&
      memory.source_type === "AUTHOR_CONFIRMED" && memory.content === `${item.title}: ${item.body}` &&
      memory.source_id === persisted?.mutation_id && persisted?.persisted === true &&
      persisted.memory_item_id === memory.id && resolved.adopted_state_ref === memory.id,
    original_character_and_protected_canon_unchanged: start.evolution_facts.characters.length === 1 &&
      start.evolution_facts.characters[0].name === "林烬" &&
      isDeepStrictEqual(start.evolution_facts.characters, final.evolution_facts.characters) &&
      protectedTables.every(table => isDeepStrictEqual(start.authoring_canon.tables[table], final.authoring_canon.tables[table])),
    explicit_adoption_receipt_bound: receipts.length === start.evolution_facts.action_receipts.length + 1 &&
      receipts.some(row => row.work_id === run.workId && row.session_id === run.scope.session_id &&
        row.action_id === action.action_id && row.idempotency_key === action.idempotency_key &&
        row.source_turn_ref === action.source_turn_ref && row.status === "accepted"),
    production_sources_unchanged: fingerprintUnchanged(dir),
    ...run.calls.checks,
  };
  return finishVerification(dir, {
    checks, sliceId, label: "AU09 原生角色演化",
    successPrefix: "AU09 原生角色演化验收通过",
    measured: { run_id: run.runId, artifact_id: artifact.artifact_id, memory_type: memory?.type,
      memory_id: memory?.id, native_call: run.calls.measured },
    extra: verificationExtra({ checks, common: run.common, turnId: run.completed.turn_id,
      turnIds: [run.facts.turnId, run.completed.turn_id, actionTurn.turn_id],
      behavior: { native_call: run.calls.measured } }),
  });
}

function planningCommand(wire, scope, command) {
  const rows = broadcastFrames(wire, {topic:scope.topic, event:"agent_command", direction:"sent"})
    .filter(row => frameBody(row).run_id === scope.run_id && frameBody(row).command === command);
  if (rows.length !== 1) return null;
  const [sent] = rows;
  const replies = requestReplies(wire, requestIdentity(sent, command), sent.at);
  if (replies.length !== 1 || frameBody(replies[0]).status !== "ok") return null;
  return {sent:frameBody(sent), sentAt:sent.at, ack:frameBody(replies[0]).response, ackAt:replies[0].at};
}

function planningEvents(dir, runId) {
  return withDb(dir, db => all(db,
    "SELECT sequence,event_type,step_id,refs,reason_codes,payload FROM agent_events WHERE run_id=? ORDER BY sequence",
    [runId]).map(row => ({...row,refs:JSON.parse(row.refs), reasons:JSON.parse(row.reason_codes),data:JSON.parse(row.payload)})));
}

function planningPauseFacts(dir, run) {
  const events = planningEvents(dir, run.runId);
  const wire=run.evidence.wire;
  return {
    run:run.history.record, records:run.calls.records, appRecords:run.evidence.appRecords, events,
    commands:{pause:planningCommand(wire,run.scope,"pause"), resume:planningCommand(wire,run.scope,"resume")},
    marker:JSON.parse(readTextFile(path.join(dir,"planning-control"),"planning-character-ready.json")),
    release:JSON.parse(readTextFile(path.join(dir,"planning-control"),"planning-character-release")),
    visible:authoringVisibleText(dir,"02-plan-paused"),
    paused:readCheckpoint(dir,"plan-paused"), beforeResume:readCheckpoint(dir,"plan-before-resume"),
  };
}

function secondaryPlan(dir, evidence, target, message) {
  const source = authoringRunFacts(dir, evidence, {...PLANNING_SPEC, workId:target.work_id, message, requireRunMode:"bounded", requireSubmissionMode:"bounded"});
  assert.equal(source.scope.session_id, target.session_id, "计划须属于实际发送的隔离作品会话");
  return {...source, events:planningEvents(dir, source.runId)};
}

function planRequestOwners(dir, run, adjustment = null) {
  const source = frameBody(run.sent);
  const authors = [{version:1,source:source.turn_id,text:source.text}];
  if (adjustment) authors.push({version:adjustment.ack.goal_version,source:adjustment.ack.source_turn_ref,text:adjustment.sent.text});
  return planningRequestOwnership(run.calls.records,run.history,readProviderRuns(dir,run.scope),authors);
}

function verifyCompletePlan(dir, evidence, target, driver) {
  const full = secondaryPlan(dir, evidence, target, COMPLETE_PLAN_MESSAGE);
  const outcome = planningProtocolEvidence({
    planCase:"complete", bodies:requestBodiesOf(full.calls.records), messages:full.history.transcript.messages,
    run:full.history.transcript.run, planVersion:full.history.record.plan_version,
    replans:full.history.budget.replans, providerCalls:full.history.budget.provider_calls
  });
  const delivery = planningCreativeDeliveryChecks({events:full.events,records:full.calls.records,results:full.results,
    expectedTools:["character_design","world_building"]});
  const visible = authoringVisibleText(dir,"07-complete-plan");
  return {checks:{...outcome.checks,...delivery,...full.calls.checks,...planRequestOwners(dir,full),
    complete_plan_bound_to_its_native_input: full.runId === driver.complete_run && full.completed.turn_id === driver.complete_turn &&
      full.history.record.status === "completed" && full.history.record.goal_version === 1 &&
      full.history.pending.length === 2 && visible.includes("角色设定草稿") && visible.includes("世界设定草稿")},
    measured:{run_id:full.runId,...outcome.measured}};
}

function verifyAdjustedPlan(dir, evidence, target, driver) {
  const adjusted = secondaryPlan(dir, evidence, target, STEER_PLAN_MESSAGE);
  const stored = withDb(dir, db => all(db, "SELECT content FROM interactions WHERE workspace_id=? AND session_id=? AND role='assistant' AND turn_id=?",
    [target.work_id,target.session_id,adjusted.results.find(r=>r.adoption_state?.pending?.length)?.turn_id]));
  const capture = name => JSON.parse(readTextFile(path.join(dir,"planning-control"),name));
  const command = planningCommand(evidence.wire, adjusted.scope, "steer");
  const outcome = planningSteerEvidence({
    run:adjusted.history.record,pendingIds:adjusted.history.pending,records:adjusted.calls.records,events:adjusted.events,
    results:adjusted.results, completed:adjusted.completed,marker:capture("planning-world-ready.json"),release:capture("planning-world-release"),
    command, before:readCheckpoint(dir,"plan-before-steer"),after:readCheckpoint(dir,"plan-after-steer"),
    storedCandidate:stored.length===1 ? JSON.parse(stored[0].content) : null,visible:authoringVisibleText(dir,"08-adjusted-plan")
  });
  const delivery = planningCreativeDeliveryChecks({events:adjusted.events,records:adjusted.calls.records,results:adjusted.results,expectedTools:["character_design"]});
  return {checks:{...outcome.checks,...delivery,...adjusted.calls.checks,...planRequestOwners(dir,adjusted,command),
    adjusted_run_bound_to_its_native_input: adjusted.runId === driver.adjusted_run && adjusted.completed.turn_id === driver.adjusted_turn &&
      command?.sent.turn_id === driver.steer_turn && command.ack.source_turn_ref === driver.steer_source},
    measured:outcome.measured};
}

// 用原 socket 的输入和 ACK 锚定任务；自动重连后，Outbox 可能重送同一个 turn。
function ownerLossChannel(wire, sent, restart, driver, taskId) {
  const input = frameBody(sent), topic = requestIdentity(sent).topic;
  const actions = broadcastFrames(wire,{topic,at:restart.accepted_at,direction:"sent"});
  const responseFor = row => {
    const replies = requestReplies(wire,requestIdentity(row),row.at);
    if (replies.length === 1 && frameBody(replies[0]).status === "ok") return replies[0];
  };
  const joined = actions.filter(row=>frameOf(row)[3]==="phx_join").map(responseFor).filter(Boolean);
  const restored = broadcastFrames(wire,{topic,at:restart.accepted_at,event:"agent_run_state"})
    .find(row=>row.at===driver.checkpoint_frame_at && frameBody(row).run_id===driver.run_id);
  const expected = [true,input.turn_id,driver.run_id,"durable",taskId];
  function ackBound(row,live) {
    const ack = frameBody(responseFor(row))?.response ?? {};
    return isDeepStrictEqual([ack.received,ack.turn_id,ack.run_id,ack.run_mode,ack.long_run_task_ref,ack.runtime_live],[...expected,live]);
  }
  const changes = actions.filter(row=>["user_message","agent_command","author_action"].includes(frameOf(row)[3]));
  const join = joined.find(row=>{
    const body = frameBody(row).response;
    return row.at <= restored?.at && isDeepStrictEqual([body.joined,body.work_id,body.session_id],[true,input.work_id,input.session_id]);
  });
  return {state:frameBody(restored) ?? {},checks:{
    same_window_rejoined_owning_channel: Boolean(join) && !driver.log.some(e=>e.at>=restart.accepted_at && e.op==="target_bound"),
    original_input_acknowledged_and_only_idempotent_resends: ackBound(sent,true) && changes.every(row=>
      frameOf(row)[3]==="user_message" && isDeepStrictEqual(frameBody(row),input) && ackBound(row,false)),
  }};
}

export function verifyPlanningOwnerLoss(dir, evidence=assertProviderAndWire(dir), target=readConfig(dir).isolation_target) {
  const driver = JSON.parse(readTextFile(dir,"planning-owner-loss.json"));
  const marker = JSON.parse(readTextFile(path.join(dir,"planning-control"),"planning-owner-loss-ready.json"));
  const restart = readBackendRestartReceipt(dir);
  const [before,recovered,after] = ["before","recovered","after"].map(key=>readCheckpoint(dir,`plan-${key}-owner-loss`));
  const messages = sentUserMessages(evidence.wire,OWNER_LOSS_MESSAGE);
  assert.equal(messages.length,1,"后台重启场景的原始作者输入必须唯一");
  const [sent] = messages;
  const source = {...authoringScope(evidence.wire,sent,{workId:target.work_id,parentTurnId:driver.parent_turn_id}),run_id:driver.run_id};
  assertExplicitRunMode(dir, evidence.wire, sent, "durable", driver.run_id);
  assert.equal(source.session_id,target.session_id,"后台重启场景必须绑定隔离会话");
  const channel = ownerLossChannel(evidence.wire,sent,restart,driver,before.task.id);
  const history = readAuthoringHistory(dir,source,{requireMode:"durable"});
  const rows = readProviderRuns(dir,source);
  const refs = new Set(rows.map(row=>row.provider_call_ref));
  const records = evidence.llmRecords.filter(r=>refs.has(r.provider_call_ref) || r.request_body?.run?.run_id===source.run_id);
  const result = before.deliveries.map(row=>{
    const interaction = JSON.parse(row.content);
    const result = interaction.turn_result;
    assert.deepEqual([interaction.agent_run_id,result.interaction_id,result.turn_id,result.work_id,result.session_id],
      [source.run_id,row.id,row.turn_id,source.work_id,source.session_id],"已提交候选须属于原作者输入的同一活动");
    return result;
  });
  const events = planningEvents(dir,source.run_id);
  const ownership = planningRequestOwnership(records,history,rows.filter(row=>row.status==="completed"),
    [{version:1,source:source.parent_turn_ref,text:OWNER_LOSS_MESSAGE}]);
  const delivery = planningCreativeDeliveryChecks({events,records,results:result,expectedTools:["character_design"]});
  const screen = "09-inactive-checkpoint";
  const buttons = JSON.parse(readTextFile(dir,screen+".ax.json")).filter(n=>n.role==="AXButton" && n.enabled).map(n=>n.title);
  return {checks:{
    owned_backend_replaced_under_held_call: restart.request_id===driver.restart_request_id &&
      before.at<restart.requested_at && sent.at<before.at && restart.completed_at<=recovered.at && driver.checkpoint_frame_at<=recovered.at && recovered.at<after.at &&
      !fs.existsSync(path.join(dir,"planning-control/planning-owner-loss-release")),
    provider_free_during_reconnect: providerFreeInterval({...evidence,start:restart.accepted_at,end:after.at}),
    ...channel.checks, ...planningOwnerLossState({before,recovered,after,marker,source,state:channel.state,records}),
    ...ownership,...delivery,
    inactive_checkpoint_visible: authoringVisibleText(dir,screen).includes("已从检查点恢复，实时控制不可用。") &&
      buttons.includes("重新发起任务") && !buttons.some(title=>["暂停","继续","发送调整"].includes(title)),
  },measured:{run_id:source.run_id,long_run_task_ref:before.task.id,previous_pid:restart.previous_backend_pid,new_pid:restart.backend_pid,
    checkpoint_at:driver.checkpoint_frame_at,completed_provider_calls:records.length,dispatched_calls:before.dispatches.length,
    held_provider_call:marker.provider_call_ref,committed_steps:before.steps.length,pending_ids:JSON.parse(before.run.pending_artifact_refs)}};
}

export function verifyPlanning(dir) {
  const run = collectAuthoringRun(dir, PLANNING_SPEC);
  const pauseFacts = planningPauseFacts(dir, run);
  const pause = planningPauseEvidence(pauseFacts);
  const protocol = planningProtocolEvidence({
    bodies: requestBodiesOf(run.calls.records),
    messages: run.history.transcript.messages,
    run: run.history.transcript.run,
    interruptedCall: pauseFacts.marker,
    planVersion: run.history.record.plan_version,
    replans: run.history.budget.replans,
    providerCalls: run.history.budget.provider_calls,
  });
  const outcome = planningOutcomeChecks({
    visible: authoringVisibleText(dir, "03-candidate"),
    why: authoringVisibleText(dir, "03-final"),
    ackBody: run.ackBody,
    facts: run.facts,
    results: run.results,
    durable: run.history,
    wire: run.wire,
    start: readCheckpoint(dir, "start"),
    final: readCheckpoint(dir, "final"),
    beforeWhy: readCheckpoint(dir, "before-why"),
    afterWhy: readCheckpoint(dir, "after-why"),
    appRecords: run.evidence.appRecords,
    llmRecords: run.evidence.llmRecords,
    fingerprintUnchanged: fingerprintUnchanged(dir),
  });
  const beforeRestore = readCheckpoint(dir, "before-restore");
  const afterRestore = readCheckpoint(dir, "after-restore");
  const restored = resumeCapture(run.evidence.wire, { workId: run.workId,
    from: beforeRestore.at, to: afterRestore.at });
  const planNarratives = run.wire.filter(entry => entry.direction === "received" &&
    entry.event === "agent_event" && entry.body?.run_ref === run.runId &&
    ["plan_drafted", "plan_revised"].includes(entry.body.event_type));
  const narratives = [...new Map(planNarratives.map(entry => [entry.body.event_id, entry.body.payload?.author_narrative])).values()];
  const restorationInput = { results: run.results, durable: run.history, planNarratives: narratives,
    appRecords: run.evidence.appRecords, llmRecords: run.evidence.llmRecords };
  const restoration = planningRestoreChecks({ ...restorationInput,
    resume: restored, restoredVisible: authoringVisibleText(dir, "04-restored"),
    before: beforeRestore, after: afterRestore });
  const afterIsolation = readCheckpoint(dir, "after-isolation");
  const afterReturn = readCheckpoint(dir, "after-return");
  const isolationTarget = readConfig(dir).isolation_target;
  const isolation = planningIsolationChecks({ ...restorationInput, target: isolationTarget,
    resume: resumeCapture(run.evidence.wire, { workId: isolationTarget?.work_id,
      from: afterRestore.at, to: afterIsolation.at }),
    visible: authoringVisibleText(dir, "05-isolated-work") });
  const returned = planningRestoreChecks({ ...restorationInput,
    resume: resumeCapture(run.evidence.wire, { workId: run.workId,
      from: afterIsolation.at, to: afterReturn.at }),
    restoredVisible: authoringVisibleText(dir, "06-returned"),
    before: afterRestore, after: afterReturn });
  const driver = JSON.parse(readTextFile(dir,"planning-variants.json"));
  const target = readConfig(dir).isolation_target;
  const ownerLoss = verifyPlanningOwnerLoss(dir,run.evidence,target);
  const full = verifyCompletePlan(dir,run.evidence,target,driver);
  const adjusted = verifyAdjustedPlan(dir,run.evidence,target,driver);
  const delivery = planningCreativeDeliveryChecks({events:pauseFacts.events,records:run.calls.records,results:run.results,
    expectedTools:["character_design","world_building"]});
  const checks = { ...outcome.checks, ...protocol.checks, ...run.calls.checks, ...restoration, ...isolation, ...pause.checks, ...delivery, ...planRequestOwners(dir,run),
    ...Object.fromEntries(Object.entries(full.checks).map(([key,value])=>["upfront_"+key,value])),
    ...Object.fromEntries(Object.entries(ownerLoss.checks).map(([key,value])=>["owner_loss_"+key,value])),
    ...Object.fromEntries(Object.entries(adjusted.checks).map(([key,value])=>["steer_"+key,value])),

    ...Object.fromEntries(Object.entries(returned).map(([key, value]) => [`return_${key}`, value])) };
  const gap = nativeCallFailureSummary(run.calls);
  const measured = {
    parent_turn_id: run.facts.turnId,
    run_id: run.runId,
    completed_turn_id: run.completed.turn_id,
    pause:pause.measured, complete_plan:full.measured, adjusted_plan:adjusted.measured, owner_loss:ownerLoss.measured,
    ...outcome.measured,
    ...protocol.measured,
    native_call: run.calls.measured,
  };
  return finishVerification(dir, {
    checks,
    measured,
    sliceId: "b71-authoring-planning",
    label: failureLabel("B71 计划与重规划原生消费链", gap),
    extra: verificationExtra({
      checks,
      common: run.common,
      turnId: run.completed.turn_id,
      turnIds: [...new Set([run.facts.turnId, ...run.results.map((result) => result.turn_id)])],
      behavior: {
        native_request: protocol.measured,
        native_call: run.calls.measured,
      },
    }),
  });
}

function verifyFullRead(dir) {
  const run = collectAuthoringRun(dir, FULL_READ_SPEC);
  // 探索证据只认本 run 的 owning scope：同 topic、接收方向、实际 run_ref；
  // 同 parent 的其它 bounded run 不贡献探索计数或 queries。
  const exploration = explorationFacts(run.evidence.wire, {
    topic: run.scope.topic,
    runId: run.scope.run_id,
  });
  // 请求规则只消费真实 ACK 的 bounded run 经 pcall 绑定的记录，
  // 不再按 parent turn 文本从整批 LLM 日志中筛选。
  const request = nativeRequestChecks(requestBodiesOf(run.calls.records));
  const gap = nativeCallFailureSummary(run.calls);
  const checks = {
    latest_scope_bound_to_canonical:
      scopeForProviderCall(run.calls.records.at(-1), { messages: run.history.sessionMessages }) !== null,
    ...fullReadOutcomeChecks({
      visible: authoringVisibleText(dir, "02-final"),
      lastPageAnchor: LAST_PAGE_ANCHOR,
      explorations: exploration.events,
      turnResult: run.completed,
      start: readCheckpoint(dir, "start").db_production_counts,
      final: readCheckpoint(dir, "final").db_production_counts,
      fingerprintUnchanged: fingerprintUnchanged(dir),
      request,
    }),
    ...run.calls.checks,
  };
  const measured = {
    turn_id: run.facts.turnId,
    completed_turn_id: run.completed.turn_id,
    run_id: run.runId,
    exploration_observed_count: exploration.count,
    page_queries: exploration.queries,
    ...request.measured,
    native_call: run.calls.measured,
  };
  return finishVerification(dir, {
    checks,
    measured,
    sliceId: "b71-first-consumer",
    label: failureLabel("B71 原生全章核对", gap),
    successPrefix: "B71 原生验收通过",
    extra: verificationExtra({
      checks,
      common: run.common,
      turnId: run.completed.turn_id,
      turnIds: [...new Set([run.facts.turnId, run.completed.turn_id])],
      behavior: {
        native_request: request.measured,
        native_call: run.calls.measured,
      },
    }),
  });
}

const JOURNEY_VERIFIERS = Object.freeze({
  continuation: verifyContinuation,
  "character-design": verifyCharacterDesign,
  "character-evolution": verifyCharacterEvolution,
  planning: verifyPlanning,
  "full-read": verifyFullRead,
  revision: verifyRevisionBatch,
  pending: verifyPendingBatch,
  live: verifyLiveBatch,
  mission: verifyMissionBatch,
  behavior: verifyBehaviorBatch,
  confirmation: verifyConfirmationBatch,
  "auto-maintenance": verifyAutoMaintenanceBatch,
  "memory-detail": verifyMemoryDetailBatch,
  "answer-mode": verifyAnswerModeBatch,
});

export function verify(dir) {
  if (fs.existsSync(path.join(dir, "restored-pending.json"))) return verifyRestoredPending(dir);
  const config = readConfig(dir);
  if (config.run_wait_policy) assertProgressWaitLedger(dir);
  // B71 R2 后续 checkpoint：流式预览页面证据（确定性 test-support provider 经
  // 真实 SSE 发送写作正文）。它不套用 continuation 的 writer-timeout/steer 判据，
  // 只验证「生成中正文预览来自真实正文增量」这一独立事实。
  if (config.provider === "streaming_slice_verify") return verifyStreamPreview(dir);
  return JOURNEY_VERIFIERS[config.journey](dir);
}

function readTextFile(dir, name) {
  const file = path.join(dir, name);
  assert(fs.existsSync(file), `缺少证据文件: ${name}`);
  return fs.readFileSync(file, "utf8");
}

// 产品 turn_result 的 turn_id 可能是发送 turn 的后续步（`<turn>:agent:N` /
// `<turn>:steer:N`）；与驱动侧同一匹配语义，不要求与发送 turn 逐字相等。
function turnIdMatches(actual, expected) {
  return (
    typeof actual === "string" &&
    typeof expected === "string" &&
    expected !== "" &&
    (actual === expected || actual.startsWith(`${expected}:`))
  );
}

const isNonBlank = (value) => typeof value === "string" && value !== "";
const PREVIEW_PROSE_MIN_CHARS = 12;

// 候选已限定在同一 owning topic、终局前、目标 run 的 writer/text chunk。
// 这里只保留同组事件身份与真实 sequence 顺序；正文的连续长度不由 JS 的
// UTF-16 长度推断（Elixir 侧累计长度按 grapheme 计数）。
function writerChunkFacts(record) {
  const body = frameBody(record);
  const payload = body?.payload ?? {};
  assert(isNonBlank(body?.event_id), "writer 增量缺 event_id");
  assert(Number.isInteger(body?.sequence) && body.sequence > 0, "writer 增量缺 sequence");
  assert(isNonBlank(payload.provider_call_ref), "writer 增量缺 provider_call_ref");
  assert(isNonBlank(payload.provider_run_ref), "writer 增量缺 provider_run_ref");
  assert(isNonBlank(payload.author_content_delta), "writer 增量缺 author_content_delta");
  return {
    eventId: body.event_id,
    sequence: body.sequence,
    runId: body.run_id,
    providerCallRef: payload.provider_call_ref,
    providerRunRef: payload.provider_run_ref,
    delta: payload.author_content_delta,
  };
}

// 同一 run 允许存在独立 writer 调用/重试：按 provider_call_ref/provider_run_ref
// 分组，各组的正文只按本组真实 sequence 排列。组间不拼接；是否跨组混用由
// AX 前缀的唯一匹配判定，不额外要求各组 sequence 区间不相交。
function writerChunkGroups(records) {
  const groups = new Map();
  for (const record of records) {
    const chunk = writerChunkFacts(record);
    const key = `${chunk.providerCallRef}\u0000${chunk.providerRunRef}`;
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(chunk);
  }
  const ordered = [...groups.values()].map((chunks) => {
    chunks.sort((left, right) => left.sequence - right.sequence);
    assert.equal(
      new Set(chunks.map((chunk) => chunk.eventId)).size,
      chunks.length,
      "同组 writer 增量 event_id 重复",
    );
    for (let index = 1; index < chunks.length; index += 1) {
      assert(chunks[index].sequence > chunks[index - 1].sequence, "同组 writer 增量 sequence 顺序冲突");
    }
    return {
      providerCallRef: chunks[0].providerCallRef,
      providerRunRef: chunks[0].providerRunRef,
      chunks,
      prose: chunks.map((chunk) => chunk.delta).join(""),
    };
  });
  return ordered;
}

const previewProseMatched = (group, preview) => {
  const snippet = group.prose.slice(0, PREVIEW_PROSE_MIN_CHARS);
  return snippet.length === PREVIEW_PROSE_MIN_CHARS && preview.includes(snippet);
};

function verifyStreamPreview(dir) {
  const config = readConfig(dir);
  const ready = JSON.parse(readTextFile(dir, "native-driver-ready.json"));
  assert.equal(ready.provider, "streaming_slice_verify", "预览批次 provider 必须显式注入 streaming_slice_verify");

  const driverLog = JSON.parse(readTextFile(dir, "native-b71-driver-log.json"));
  assert.equal(driverLog.preview_captured, true, "缺少生成中预览采样完成标记");
  assert.equal(driverLog.provider, "streaming_slice_verify", "driver log provider 不一致");

  // 生成中预览：来自真实窗口 AX 文本的「正文生成中」容器 + 未保存提示 + 真实正文片段。
  const previewText = readTextFile(dir, "02-prose-preview.text.txt");
  const previewAx = readTextFile(dir, "02-prose-preview.ax.txt");
  assert(previewText.includes("正文生成中"), "生成中预览容器缺失");
  assert(previewText.includes("生成中，尚未保存为候选。"), "生成中未保存提示缺失");
  assert(!previewText.includes("submit_tentative_artifact"), "预览泄漏工具/协议标识");
  assert(!previewText.includes("item_id"), "预览泄漏 JSON 协议字段");
  assert(previewAx.length > 0, "预览 AX 快照为空");
  assert(fs.existsSync(path.join(dir, "03-final.jpg")), "缺少最终页面截图");

  // 2026-11-08 复审 P1-1：最终完成态必须来自真实 turn_result 事实。旧实现只看
  // b71-final.json 存在，而该文件是 checkpoint 计数快照（无 turn_result），
  // 会用「文件存在」冒充「最终 turn 完成」。这里直接消费 driver 等待到的真实
  // WS turn_result 帧，并交叉核对 driver log 与 assistant 文本。
  const sendTurnId = String(driverLog.turn_id ?? "");
  assert(sendTurnId !== "", "driver log 缺发送 turn_id：无法证明最终 turn_result");

  const wire = transport(dir);
  const message = String(config.message ?? "");
  assert(message !== "", "批次 config 缺作者输入文本，无法绑定发送 turn");
  const sends = sentUserMessages(wire, message);
  assert.equal(sends.length, 1, `发送 turn 必须唯一绑定作者输入，实测: ${sends.length}`);

  // 发送 turn → ACK run → 终局 run 必须闭合在同一 owning topic 上。
  const facts = turnFacts(wire, sends[0]);
  const identity = requestIdentity(sends[0]);
  assert.equal(String(driverLog.turn_id ?? ""), facts.turnId, "driver log turn_id 与真实发送 turn 不一致");
  assert(facts.ack, "真实输入 ACK 缺失或未成功");
  const ackRunId = String(frameBody(facts.ack)?.response?.run_id ?? "");
  assert(ackRunId !== "", "真实输入 ACK 缺 run_id");

  const turnResults = facts.results.filter(
    (entry) => turnIdMatches(String(frameBody(entry)?.turn_id ?? ""), sendTurnId),
  );

  assert.equal(
    turnResults.length,
    1,
    `最终 turn_result 帧必须唯一且绑定发送 turn，实测: ${turnResults.length}`,
  );

  const turnResult = frameBody(turnResults[0]);
  assert.equal(typeof turnResult?.turn_id, "string", "turn_result 缺 turn_id");
  const finalRunId = String(turnResult?.agent_run?.run_id ?? "");
  assert(finalRunId !== "", "最终 turn_result 缺 agent_run.run_id");
  assert.equal(finalRunId, ackRunId, "终局 run 与 ACK run 不一致");
  const assistantText = String(turnResult?.assistant_message?.text ?? "");
  assert(assistantText.trim() !== "", "turn_result 缺 assistant_message.text（完成态无真实回复）");

  if (String(driverLog.assistant_text ?? "") !== "") {
    assert.equal(
      driverLog.assistant_text,
      assistantText,
      "driver log assistant_text 与真实 turn_result 不一致",
    );
  }

  // 预览正文只取同一 owning topic、终局前、目标 run 的 writer/text 正文 chunk。
  // 外来 run、非 writer 或不含作者正文的合法 chunk 全部忽略，不参与拼接。
  // 终局前按 transport 输入顺序切片，避免同毫秒时间戳把先到的 chunk 误判为终局后。
  const finalIndex = wire.indexOf(turnResults[0]);
  assert(finalIndex >= 0, "终局 turn_result 不在传输记录中");
  const progress = broadcastFrames(wire.slice(0, finalIndex), {
    topic: identity.topic,
    at: sends[0].at,
    event: "agent_event",
  }).filter((record) => {
    const body = frameBody(record);
    const payload = body?.payload ?? {};
    return (
      body?.event_type === "provider_progress" &&
      body?.run_id === finalRunId &&
      body?.run_ref === finalRunId &&
      payload.purpose === "writer" &&
      payload.provider_event_type === "chunk" &&
      payload.output_type === "text" &&
      isNonBlank(payload.author_content_delta)
    );
  });
  assert(progress.length > 0, "缺少目标 run 终局前含正文的 writer chunk");

  const groups = writerChunkGroups(progress);
  const chunks = groups.flatMap((group) => group.chunks);
  const matchingGroups = groups.filter((group) => previewProseMatched(group, previewText));
  assert.equal(
    matchingGroups.length,
    1,
    `同源 writer 正文前缀必须唯一命中 AX 采样，实测: ${matchingGroups.length}`,
  );
  const matched = matchingGroups[0];
  const streamedProse = matched.prose;
  const proseSnippet = streamedProse.slice(0, PREVIEW_PROSE_MIN_CHARS);

  // checks 由实际事实计算（不再硬编码 true）；任一缺失即 fail。
  const checks = {
    provider_injected: ready.provider === "streaming_slice_verify",
    preview_captured_during_generation: driverLog.preview_captured === true,
    preview_label_visible: previewText.includes("正文生成中"),
    preview_not_saved_hint_visible: previewText.includes("生成中，尚未保存为候选。"),
    preview_stream_bound_to_final_run:
      finalRunId === ackRunId && chunks.every((chunk) => chunk.runId === finalRunId),
    preview_stream_one_matching_source: matchingGroups.length === 1,
    preview_shows_real_prose:
      proseSnippet.length === PREVIEW_PROSE_MIN_CHARS && previewText.includes(proseSnippet),
    preview_hides_protocol_bytes:
      !previewText.includes("submit_tentative_artifact") && !previewText.includes("item_id"),
    final_turn_result_present:
      turnResults.length === 1 && String(turnResult?.turn_id ?? "") !== "" &&
        assistantText.trim() !== "",
  };

  assert.equal(
    Object.keys(checks).length,
    9,
    "预览 checks 集合不完整：必须覆盖 9 项真实判据",
  );
  assert(
    Object.values(checks).every((value) => value === true),
    `预览证据 checks 未全部成立: ${JSON.stringify(checks)}`,
  );

  const summary = {
    slice_id: config.slice_id,
    surface: "tauri-native",
    driver: "ax-native-system-ui",
    provider: "streaming_slice_verify",
    model: null,
    verified_at: new Date().toISOString(),
    // 判据来源（可审计）：发送 turn/ACK run/终局 run + 命中 AX 的同源 writer 组。
    turn_id: String(turnResult.turn_id),
    run_id: finalRunId,
    provider_call_ref: matched.providerCallRef,
    provider_run_ref: matched.providerRunRef,
    streamed_prose_bytes: Buffer.byteLength(streamedProse, "utf8"),
    preview_prefix_chars: PREVIEW_PROSE_MIN_CHARS,
    checks,
    not_signed: [
      "real_model_streaming_behavior_not_signed",
      "responses_anthropic_real_stream_not_signed",
      "I10_literary_quality_not_signed",
    ],
  };

  fs.writeFileSync(path.join(dir, "summary.json"), JSON.stringify(summary, null, 2));
  console.log(JSON.stringify(summary.checks));
}


async function captureBehaviorCheckpoint(dir, checkpoint, config) {
  const ready = JSON.parse(readTextFile(dir, "native-driver-ready.json"));
  const origin = new URL(ready.api_url);
  const ports = ready.owned_ports;
  assert(origin.protocol === "http:" && origin.hostname === "127.0.0.1" &&
    Number.isInteger(ports?.backend) && Number(origin.port) === ports.backend,
  "behavior session capture 缺少同回环后端归属");
  assert(Number.isInteger(ports.transport) && ports.transport > 0 && ports.transport < 65536,
    "behavior session capture 缺少已归属 transport 端口");
  origin.port = String(ports.transport);
  const { work_id: workId, session_id: sessionId } = config.target;
  const requestPath = `/api/works/${encodeURIComponent(workId)}/sessions/${encodeURIComponent(sessionId)}`;
  const priorRecords = transport(dir).length;
  const startedAt = new Date().toISOString();
  const response = await fetch(new URL(requestPath, origin), { method: "GET", signal: AbortSignal.timeout(10_000) });
  const bytes = Buffer.from(await response.arrayBuffer());
  const completedAt = new Date().toISOString();
  assert.equal(response.status, 200, "behavior session show HTTP 失败");
  const records = transport(dir);
  assert(records.length >= priorRecords, "behavior session capture 原 transport 被截断");
  const observed = sessionShowCapture(records.slice(priorRecords), {
    workId, sessionId, from: startedAt, to: completedAt,
  });
  assert(observed.ok, `behavior session capture 无效: ${observed.reason}`);
  const bodyHash = createHash("sha256").update(bytes).digest("hex");
  assert.equal(observed.record.body_state.sha256, bodyHash, "behavior session capture 原响应字节 hash 不符");
  assert.deepEqual(JSON.parse(bytes.toString("utf8")), observed.body,
    "behavior session capture 记录 body 与原响应不符");
  capture(dir, checkpoint, {
    sessionCapture: observed.record,
    sessionCaptureWindow: { started_at: startedAt, completed_at: completedAt, body_sha256: bodyHash },
  });
}

const MODES = Object.freeze({
  prepare: (dir) => prepare(dir),
  "restore-pending": (dir, source, planFile) => restorePendingSource(dir, source, planFile),
  // 支持一次传多个 checkpoint（cp4b-confirmation-01f 缺陷：final 是第二个参数时被丢弃）。
  capture: async (dir, ...checkpoints) => {
    const config = readConfig(dir);
    assert(checkpoints.length > 0, "capture 需要至少一个 checkpoint");
    for (const checkpoint of checkpoints) {
      if (config.journey === "pending") capturePending(dir, checkpoint);
      else if (config.journey === "behavior") await captureBehaviorCheckpoint(dir, checkpoint, config);
      else capture(dir, checkpoint);
    }
  },
  verify: (dir) => verify(dir),
  "audit-g2": (dir) => auditG2(dir),
  "audit-r05": (dir) => auditR05(dir),
});

// 事后技术审计只读冻结批次：stdout 单一 JSON，失败以 exit 1 收口；不写任何批次文件。
export function auditG2(dir) {
  const report = auditG2Batch(dir);
  console.log(JSON.stringify(report, null, 2));
  if (!report.ok) process.exitCode = 1;
  return report;
}

export function auditR05(dir) {
  const report = auditR05Batch(dir);
  console.log(JSON.stringify(report, null, 2));
  if (!report.ok) process.exitCode = 1;
  return report;
}

export function modeHandler(mode, artifact) {
  assert(Object.hasOwn(MODES, mode), `unknown mode: ${mode}`);
  assert(artifact, "usage: node scripts/native_b71_evidence.mjs <prepare|capture|verify|audit-g2|audit-r05> <dir> [checkpoint...]");
  return MODES[mode];
}

export async function main([mode, artifact, ...rest]) {
  return modeHandler(mode, artifact)(path.resolve(artifact), ...rest);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main(process.argv.slice(2)).catch((error) => {
    console.error(error);
    process.exitCode = 1;
  });
}
