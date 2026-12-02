// B71 CP4b pending 对话候选作者边界的真实 wire/DB/log 归集与核验编排。
//
// 本模块只读取隔离批次目录：真实 WS/HTTP 帧、AX/截图、llm-calls、app-log
// 与只读 SQLite；判据全部委托 authoring_pending_evidence。身份读取只按
// 作者消息自己的 join/request 生命周期 + ACK run + 精确 run/session/turn 绑定，
// 不按“最新 run/最新候选/时间就近”猜取。
import assert from "node:assert/strict";
import { isDeepStrictEqual } from "node:util";
import { recordResponseBody, wireTerminal } from "./live_run_wait.mjs";
import fs from "node:fs";
import path from "node:path";
import {
  all,
  assertCommonEvidence,
  assertProviderAndWire,
  axText,
  checkProductionFingerprint,
  evidenceBoundary,
  frameBody,
  frameOf,
  logs,
  productionTableCounts,
  read,
  requestReplies,
  seedFields,
  sha256,
  ROOT,
  dbPath,
  regularEvidencePath,
  shaFile,
  transport,
  productionFingerprint,
  readProviderReadOnlySnapshot,
  assertAllChecks,
  writeNativeSummary,
  withDb,
  write,
} from "./scenario_evidence.mjs";
import { NATIVE_CHAT_WIRE, parseIrMessage, requestFactsFromRecord } from "./authoring_request_facts.mjs";
import { COMPACTION_RUNTIME_PROFILE_ID, getRuntimeProfile } from "./request_cost_runtime_recipe.mjs";
import { authoringScope, readAuthoringHistory } from "./authoring_history_evidence.mjs";
import { canonicalReplyForProviderCall, canonicalRequestBindingsForProviderCall, joinNativeCallEvidence,
  providerOperation, providerTurnMatchesParent, readProviderRuns, scopeForProviderCall } from "./authoring_call_evidence.mjs";
import { planningCanonSnapshot, readConfig } from "./authoring_capture_evidence.mjs";
import { countAxAuthorMessages } from "./authoring_g2_evidence.mjs";
import { r05ReplyMatch } from "./authoring_r05_evidence.mjs";
import {
  assistantCalls,
  replayPathFor,
  revisionWhyChecks,
} from "./authoring_revision_evidence.mjs";
import { actionResultIdentityFor } from "./adoption_contract.mjs";
import {
  httpPathname,
  replayCapture,
  resumeCapture,
  resumeProjectionChecks,
} from "./native_http_evidence.mjs";
import {
  finishVerification,
  readAssistantInteraction,
  readDecisionTrace,
} from "./authoring_run_evidence.mjs";
import {
  PENDING_CHECKPOINTS,
  PENDING_PROFILE,
  actionAck,
  actionFrame,
  actionLabelsFor,
  actionResult,
  actionTurnResult,
  followupReplyChecks,
  pendingCanonChecks,
  restoredPendingCanonChecks,
  resolvedEntry,
  scopeFactsChecks,
  scopeFactsFromRequest,
  selectPendingAction,
  writerArtifactMatch,
} from "./authoring_pending_evidence.mjs";

const SLICE_ID = "b71-authoring-pending";
const list = (value) => (Array.isArray(value) ? value : []);
const nonBlank = (value) => typeof value === "string" && value.trim() !== "";
const allOf = (...values) => values.every(Boolean);
const get = (value, key) => (value !== null && typeof value === "object" ? value[key] : undefined);

function checkpointPath(dir, name) {
  return path.join(dir, `b71-${name}.json`);
}

export function readPendingCheckpoint(dir, name) {
  return read(dir, `b71-${name}.json`);
}

function countRows(db, sql, params) {
  return Number(all(db, sql, params)[0].n);
}

function uuidText(value) {
  if (value instanceof Uint8Array && value.byteLength === 16) {
    const hex = Buffer.from(value).toString("hex");
    return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20)}`;
  }
  return value;
}

function normalizeMemoryRow(row) {
  return {
    ...row,
    id: uuidText(row.id),
    work_id: uuidText(row.work_id),
    source_id: uuidText(row.source_id),
    tags: typeof row.tags === "string" ? parseJsonField(row.tags) : row.tags,
  };
}

function uuidPredicate(column) {
  return `(${column} = ? OR (length(CAST(${column} AS BLOB)) = 16 AND lower(hex(${column})) = ?))`;
}

function uuidParams(value) {
  return [value, String(value).replaceAll("-", "").toLowerCase()];
}

function parseJsonField(value) {
  if (typeof value !== "string") return value;
  return JSON.parse(value);
}

function readDbFacts(dir, workId, sessionId) {
  return withDb(dir, (db) => ({
    memory_items: all(
      db,
      `SELECT * FROM memory_items WHERE ${uuidPredicate("work_id")} ORDER BY id`,
      uuidParams(workId),
    ).map(normalizeMemoryRow),
    receipts: all(
      db,
      `SELECT * FROM author_action_receipts WHERE ${uuidPredicate("work_id")} AND ${uuidPredicate("session_id")} ORDER BY inserted_at, id`,
      [...uuidParams(workId), ...uuidParams(sessionId)],
    ).map((row) => ({ ...row, result: parseJsonField(row.result) })),
    db_counts: {
      agent_runs: countRows(db, `SELECT COUNT(*) AS n FROM agent_runs WHERE ${uuidPredicate("work_id")} AND ${uuidPredicate("session_id")}`, [...uuidParams(workId), ...uuidParams(sessionId)]),
      provider_runs: countRows(db, `SELECT COUNT(*) AS n FROM provider_runs WHERE ${uuidPredicate("work_id")} AND ${uuidPredicate("session_id")}`, [...uuidParams(workId), ...uuidParams(sessionId)]),
      interactions: countRows(db, `SELECT COUNT(*) AS n FROM interactions WHERE ${uuidPredicate("workspace_id")} AND ${uuidPredicate("session_id")}`, [...uuidParams(workId), ...uuidParams(sessionId)]),
      decision_traces: countRows(db, `SELECT COUNT(*) AS n FROM decision_traces WHERE ${uuidPredicate("session_id")}`, uuidParams(sessionId)),
    },
  }));
}

function logFacts(dir) {
  const llm = logs(path.join(dir, "llm-calls"));
  const app = logs(path.join(dir, "app-log"));
  return {
    llm_count: llm.length,
    provider_start_count: app.filter((record) => record.event === "provider_gateway.complete.start").length,
  };
}

// pending checkpoint 的唯一写入边界：严格顺序、不得覆盖；每段都保存真实能力事实。
export function capturePending(dir, name) {
  const config = readConfig(dir);
  assert.equal(config.journey, "pending", "pending capture 只属于 b71-authoring-pending");
  const index = PENDING_CHECKPOINTS.indexOf(name);
  assert(index >= 0, `未知 pending checkpoint: ${name}`);
  assert(!fs.existsSync(checkpointPath(dir, name)), `pending checkpoint 不得覆盖: ${name}`);
  if (index > 0) {
    const previous = PENDING_CHECKPOINTS[index - 1];
    assert(fs.existsSync(checkpointPath(dir, previous)), `${name} 必须在 ${previous} 之后登记`);
  }
  const workId = config.target?.work_id;
  const sessionId = config.target?.session_id;
  assert(nonBlank(workId) && nonBlank(sessionId), "pending config 缺 work_id/session_id");
  const facts = readDbFacts(dir, workId, sessionId);
  return write(dir, `b71-${name}.json`, {
    checkpoint: name,
    at: new Date().toISOString(),
    db_production_counts: productionTableCounts(dir),
    canon: planningCanonSnapshot(dir),
    memory_items: facts.memory_items,
    receipts: facts.receipts,
    db_counts: facts.db_counts,
    ...logFacts(dir),
  });
}

// 已结束的原生候选批次是事实来源；只复制完整、已封存的测试 DB，不再次 seed 或生成。
const RESTORE_CHECKPOINTS = ["restored-before-why", "restored-after-why", "restored-after-accept"];
const RESTORE_PLAN = "restored-pending.json";

function checkedRestoreSource(plan) {
  assert.equal(plan.schema, "b71-restored-pending/v1");
  assert.deepEqual(plan.budget, { author_sends: 0, author_actions: 1, manual_retries: 0 });
  const source = regularEvidencePath(plan.source_batch, "directory");
  assert(source.startsWith(path.join(ROOT, "artifacts", "slice-verify") + path.sep));
  const native = regularEvidencePath(path.join(source, "native"), "directory");
  assert(/^owned-native\/[a-z0-9-]+\.json$/u.test(plan.termination_file));
  const files = [
    "batch-summary.json", plan.termination_file, "native/summary.json",
    "native/native-driver-ready.json", "native/native-app-cleanup.json",
    "native/native-ui-complete.json", "native/native-b71-config.json",
    "native/native-transport.jsonl", "native/b71-step-0-after.json",
    "native/database/ai_novel_studio_test.sqlite3",
  ];
  assert.deepEqual(Object.keys(plan.source_hashes).sort(), files.slice().sort());
  for (const name of files) {
    const file = regularEvidencePath(path.join(source, name), "file");
    assert.equal(shaFile(file), plan.source_hashes[name], `restored source hash mismatch: ${name}`);
  }
  const batch = read(source, "batch-summary.json"), owned = read(source, plan.termination_file);
  assert(batch.mechanism_pass === true && batch.source_match === true && batch.runner_exit === 0);
  assert.equal(batch.summary_sha256, plan.source_hashes["native/summary.json"]);
  assert(owned.tree_finalized === true && owned.exitCode === 0 && owned.scope_removed === true);
  assert(read(native, "summary.json").mechanism_pass === true);
  const ready = read(native, "native-driver-ready.json");
  assert(ready.driver === "external-system-ui" && ready.browser_driver_started === false);
  assert.equal(read(native, "native-ui-complete.json").harness_run_ref, ready.run_ref);
  assert.deepEqual(read(native, "native-app-cleanup.json").remaining, []);
  for (const suffix of ["-wal", "-shm"]) assert(!fs.existsSync(dbPath(native) + suffix), "source DB not fully closed");

  const config = read(native, "native-b71-config.json");
  assert.equal(config.journey, "behavior");
  assert.deepEqual(config.target, plan.target);
  const matches = transport(native).filter(r => r.direction === "received" &&
    frameOf(r)?.[3] === "turn_result" && frameBody(r)?.turn_id === plan.turn_id);
  assert.equal(matches.length, 1, "source delivered TurnResult must be unique");
  const turn = frameBody(matches[0]);
  assert.equal(turn.work_id, plan.target.work_id);
  assert.equal(turn.session_id, plan.target.session_id);
  assert.equal(turn.agent_run?.run_id, plan.run_id);
  const pending = turn.adoption_state.pending;
  assert.equal(pending.length, 1);
  const [artifact] = pending;
  assert(artifact.artifact_id === plan.artifact_id && artifact.adoption_status === "TENTATIVE");
  assert.equal(artifact.artifact_type, "world_rule_seed");
  assert.equal(artifact.payload.adoption_effect.mode, "append");
  assert.equal(artifact.payload.items.length, 1);
  const action = selectPendingAction(turn, { artifactId: artifact.artifact_id, actionType: "accept" });
  const prior = read(native, "b71-step-0-after.json").session_capture.body;
  assert.equal(prior.session.id, plan.target.session_id);
  assert.equal(prior.pending_adoptions.length, 1);
  assert.deepEqual(prior.pending_adoptions[0].payload.items, artifact.payload.items);
  const offers = prior.pending_adoption_turn_results.filter(t => t.turn_id === turn.turn_id);
  assert.equal(offers.length, 1);
  assert.deepEqual(selectPendingAction(offers[0], { artifactId: artifact.artifact_id, actionType: "accept" }), action);
  return { source, native, turn, artifact, action, message: config.message, topic: frameOf(matches[0])[2] };
}

export function restorePendingSource(dir, sourceDir, planFile) {
  const plan = JSON.parse(fs.readFileSync(regularEvidencePath(path.resolve(planFile), "file"), "utf8"));
  const source = checkedRestoreSource(plan);
  assert.equal(fs.realpathSync(sourceDir), source.native);
  assert(fs.realpathSync(dir).startsWith(path.join(ROOT, "artifacts") + path.sep));
  assert(!fs.existsSync(dbPath(dir)) && !fs.existsSync(path.join(dir, RESTORE_PLAN)));
  fs.copyFileSync(dbPath(source.native), dbPath(dir), fs.constants.COPYFILE_EXCL);
  assert.equal(shaFile(dbPath(dir)), plan.source_hashes["native/database/ai_novel_studio_test.sqlite3"]);
  const stored = readAssistantInteraction(dir, { workId: plan.target.work_id,
    sessionId: plan.target.session_id, turnId: plan.turn_id });
  assert.equal(stored.content.agent_run_id, plan.run_id);
  assert.deepEqual(stored.content.turn_result.adoption_state.pending[0].payload.items, source.artifact.payload.items);
  const [run] = withDb(dir, db => all(db, "SELECT * FROM agent_runs WHERE id = ?", [plan.run_id]));
  assert(run?.status === "completed" && run.work_id === plan.target.work_id && run.session_id === plan.target.session_id);
  assert.equal(JSON.parse(run.consumed_budget).provider_calls, plan.expected.run_provider_calls);
  assert.equal(source.turn.trace_summary.execution_counts.provider_calls, plan.expected.step_provider_calls);
  write(dir, RESTORE_PLAN, plan);
  write(dir, "production-sources-before.json", productionFingerprint());
}

export function restoredPendingInput(dir) {
  const plan = read(dir, RESTORE_PLAN);
  return { plan, ...checkedRestoreSource(plan) };
}

export function captureRestoredPending(dir, name) {
  const plan = read(dir, RESTORE_PLAN);
  const index = RESTORE_CHECKPOINTS.indexOf(name);
  assert(index >= 0 && !fs.existsSync(checkpointPath(dir, name)));
  if (index > 0) assert(fs.existsSync(checkpointPath(dir, RESTORE_CHECKPOINTS[index - 1])));
  const facts = readDbFacts(dir, plan.target.work_id, plan.target.session_id);
  write(dir, `b71-${name}.json`, {
    at: new Date().toISOString(), ...facts, ...logFacts(dir),
    canon: planningCanonSnapshot(dir), provider_snapshot: readProviderReadOnlySnapshot(dir),
  });
}

export function verifyRestoredPending(dir) {
  const { plan, turn, artifact, action, topic } = restoredPendingInput(dir);
  const scope = { workId: plan.target.work_id, sessionId: plan.target.session_id };
  const { ready } = assertCommonEvidence(dir, { sliceId: "b71-first-consumer", minScreenshots: 3, minimumWaits: 8 });
  assert.equal(ready.provider, "slice_verify");
  const before = readPendingCheckpoint(dir, RESTORE_CHECKPOINTS[0]);
  const why = readPendingCheckpoint(dir, RESTORE_CHECKPOINTS[1]);
  const after = readPendingCheckpoint(dir, RESTORE_CHECKPOINTS[2]);
  const wire = transport(dir);
  const identity = { topic, since: why.at, action, actionStatus: "accepted" };
  const sent = actionFrame(wire, identity);
  const ack = actionAck(wire, sent, { actionStatus: "accepted" });
  const accepted = frameBody(actionResult(wire, identity));
  const delivered = frameBody(actionTurnResult(wire, { topic, since: sent.at, parentTurnRef: turn.turn_id }));
  const resolved = resolvedEntry(delivered, artifact.artifact_id, "ACCEPTED");
  const replay = replayCapture(wire, { ...scope, turnId: turn.turn_id, from: before.at, to: why.at });
  const counts = replay.body?.trace_summary;
  const whyText = fs.readFileSync(path.join(dir, "restored-why.text.txt"), "utf8");
  const resultRows = readAssistantInteraction(dir, { ...scope, turnId: delivered.turn_id });
  const checks = {
    restored_candidate_why_scoped: replay.ok && replay.body.turn_id === turn.turn_id,
    run_and_step_counts: counts?.run_execution_counts?.provider_calls === plan.expected.run_provider_calls &&
      counts?.execution_counts?.provider_calls === plan.expected.step_provider_calls &&
      counts?.execution_count_scope?.kind === "agent_step" &&
      replay.body?.replay_report?.provider_called === false &&
      whyText.includes(`该运行已记录累计调用模型 ${plan.expected.run_provider_calls} 次。`) &&
      whyText.includes(`生成此结果的步骤实际调用模型 ${plan.expected.step_provider_calls} 次。`),
    why_no_canon_writes: isDeepStrictEqual(whyCanonFacts(before), whyCanonFacts(why)),
    only_one_action_no_generation: wire.filter(r => r.direction === "sent" && frameOf(r)?.[3] === "author_action").length === 1 &&
      wire.every(r => r.direction !== "sent" || frameOf(r)?.[3] !== "user_message") &&
      isDeepStrictEqual(before.provider_snapshot, why.provider_snapshot) &&
      isDeepStrictEqual(why.provider_snapshot, after.provider_snapshot) &&
      after.llm_count === 0 && after.provider_start_count === 0,
    actual_action_bound: ack.response.action_status === "accepted" &&
      accepted.artifact_id === artifact.artifact_id && accepted.persistence?.persisted === true &&
      accepted.persistence?.memory_item_id === resolved.adopted_state_ref &&
      delivered.work_id === scope.workId && delivered.session_id === scope.sessionId &&
      delivered.truthfulness?.artifact_adopted === true && delivered.truthfulness?.production_write_performed === true &&
      resultRows.content.turn_result.turn_id === delivered.turn_id,
    ...restoredPendingCanonChecks(why, after, { ...scope, artifact, action, memoryType: "WORLD_RULE" }),
    ui_resolved: read(dir, "native-b71-driver-log.json").resolved_non_actionable === true,
    production_sources_unchanged: checkProductionFingerprint(dir).unchanged,
  };
  writeNativeSummary(dir, { sliceId: "b71-first-consumer", provider: ready.provider, checks,
    measured: { source_turn: turn.turn_id, artifact_id: artifact.artifact_id,
      action_turn: delivered.turn_id, memory_id: resolved.adopted_state_ref, provider_calls_delta: 0 },
    boundary: "restored real candidate, native Why and accept; no generation" });
  assertAllChecks(checks, "restored pending");
}

function oneUserMessage(wire, text, label) {
  const matches = list(wire).filter(
    (record) =>
      record?.direction === "sent" &&
      Array.isArray(record.frame) &&
      record.frame.length >= 5 &&
      record.frame[3] === "user_message" &&
      frameBody(record)?.text === text,
  );
  assert.equal(matches.length, 1, `${label}: 真实作者输入必须恰好一条，实测 ${matches.length}`);
  return matches[0];
}

function completedForRun(wire, identity, label) {
  const terminal = wireTerminal(wire, identity);
  assert(terminal?.kind === "completed", `${label}: 缺同运行业务结果与真实完成状态`);
  assert.equal(terminal.results.length, 1, `${label}: 同一 run 的业务 TurnResult 必须恰好一条`);
  return terminal.body;
}

function ackForMessage(wire, sent, label) {
  const identity = frameOf(sent);
  assert(nonBlank(identity[0]) && nonBlank(identity[1]) && nonBlank(identity[2]), `${label}: 作者输入缺请求身份`);
  // 复用共享读取边界：回复必须与本请求同 socket 连接段（join_ref/request_ref 在重连后
  // 会复用，真实批次 cp4b-pending-04 的 restore 后 followup 与 source 都是 5/9）。
  const matches = requestReplies(
    wire,
    { joinRef: identity[0], requestRef: identity[1], topic: identity[2] },
    sent.at,
  );
  assert.equal(matches.length, 1, `${label}: 同请求 ACK 必须唯一，实测 ${matches.length}`);
  return matches[0];
}

function readPhaseFacts(dir, evidence, { sent, ackBody, runId, topic, label, workId }) {
  const turnId = String(frameBody(sent)?.turn_id ?? "");
  const scope = {
    ...authoringScope(evidence.wire, sent, { workId, parentTurnId: turnId }),
    run_id: runId,
    topic,
  };
  const history = readAuthoringHistory(dir, scope, { requireMode: "bounded" });
  const completed = completedForRun(evidence.wire, { turnId, runId, topic, workId,
    sessionId: scope.session_id, since: sent.at, runRow: history.record }, label);
  const providerRuns = readProviderRuns(dir, scope, { includeOutputs: true });
  const calls = joinNativeCallEvidence({
    scope,
    transcript: history.transcript,
    providerRuns,
    records: evidence.llmRecords,
    consumedProviderCalls: history.budget?.provider_calls,
  });
  const interaction = readAssistantInteraction(dir, {
    workId,
    sessionId: scope.session_id,
    turnId: completed.turn_id,
  });
  assert.equal(
    interaction.content?.agent_run_id,
    runId,
    `${label}: assistant Interaction 的 agent_run_id 与 ACK run 不一致`,
  );
  assert.equal(
    interaction.content?.turn_result?.turn_id,
    completed.turn_id,
    `${label}: Interaction 内 TurnResult 与本轮不一致`,
  );
  return { sent, topic, turnId, runId, completed, scope, history, calls, providerRuns, interaction, ackBody };
}

function acceptedAckRun(evidence, sent, label) {
  const ack = ackForMessage(evidence.wire, sent, label);
  const ackBody = frameBody(ack);
  assert.equal(ackBody?.status, "ok", `${label}: ACK 未成功`);
  const runId = String(ackBody?.response?.run_id ?? "");
  assert(nonBlank(runId), `${label}: ACK 缺 run_id`);
  return { ack, ackBody, runId };
}

function collectPhase(dir, evidence, { text, workId, label }) {
  const sent = oneUserMessage(evidence.wire, text, label);
  const topic = frameOf(sent)[2];
  const turnId = String(frameBody(sent)?.turn_id ?? "");
  assert(nonBlank(turnId), `${label}: 作者输入缺 turn_id`);
  const { ackBody, runId } = acceptedAckRun(evidence, sent, label);
  return readPhaseFacts(dir, evidence, { sent, ackBody, runId, topic, label, workId });
}

function onlyPending(completed, label) {
  const pending = list(completed?.adoption_state?.pending);
  assert.equal(pending.length, 1, `${label}: 必须恰好一个待采纳候选，实测 ${pending.length}`);
  return pending[0];
}

function onlyItem(artifact, label) {
  const items = list(artifact?.payload?.items);
  assert.equal(items.length, 1, `${label}: item 必须恰好一条，实测 ${items.length}`);
  return items[0];
}

function receiptFor(checkpoint, action, label) {
  const matches = list(checkpoint?.receipts).filter((row) => row.action_id === action.action_id);
  assert.equal(matches.length, 1, `${label}: receipt 必须恰好一条，实测 ${matches.length}`);
  return matches[0];
}

function allTrue(checks) {
  return Object.values(checks).every(Boolean);
}

// authority_scope 由 DialoguePlanningService 生成并作为 Ecto map 持久化到
// agent_runs；读取边界只做一次 JSON 解码，后续直接消费 producer 结构。
function parseAuthority(history) {
  return parseJsonField(history.record.authority_scope);
}

function forbiddenTool(name) {
  return /adopt|accept|discard|production|write|register_author_content/iu.test(String(name ?? ""));
}

function runAuthorityChecks(phase, { followup = false } = {}) {
  const authority = parseAuthority(phase.history);
  const record = phase.history.record;
  const allowed = authority.allowed_tools;
  return {
    [`${phase.label}_production_write_disabled`]: authority.production_write === false,
    [`${phase.label}_no_adopt_tool`]: allowed.every((name) => !forbiddenTool(name)),
    [`${phase.label}_profile_bound`]:
      record.profile_ref === PENDING_PROFILE &&
      authority.profile_selection.profile_ref === PENDING_PROFILE,
    ...(followup
      ? { followup_judgment_only: allowed.length === 1 && allowed[0] === "judgment" }
      : {}),
  };
}

function checkpointCountsEqual(before, after) {
  return before.llm_count === after.llm_count &&
    before.provider_start_count === after.provider_start_count &&
    before.db_counts.provider_runs === after.db_counts.provider_runs &&
    before.db_counts.agent_runs === after.db_counts.agent_runs;
}

function canonicalNames(history) {
  return assistantCalls(history.transcript).map((call) => call.name);
}

// 只授信实际返回候选的 Writer；前次失败仍记账，不能阻断后续合法纠错或为它代签。
export function writerValidationPassed(history, providerCallRef) {
  if (!nonBlank(providerCallRef)) return false;
  const writerCalls = assistantCalls(history.transcript)
    .filter((call) => call.name === "submit_tentative_artifact" && call.pcall === providerCallRef);
  const validations = list(history.transcript.messages)
    .filter((message) => message?.role === "tool")
    .flatMap((message) => list(message.blocks))
    .filter((block) => block?.type === "validation_result");
  return writerCalls.length > 0 && writerCalls.every((call) => {
    const matches = validations.filter((block) => block.call_id === call.call_id);
    return matches.length === 1 && matches[0].status === "passed";
  });
}

function providerRecordFor(records, assistant) {
  const byCall = list(records).filter(record => record.provider_call_ref === assistant.provider_call_ref);
  const byRun = list(records).filter(record => record.provider_run_ref === assistant.provider_run_ref);
  return byCall.length === 1 && byRun.length === 1 && byCall[0] === byRun[0] ? byCall[0] : null;
}

// 正文期望来自本轮可见回复；解码正文的独立字节 SHA 来自已持久 ProviderOutput，
// 不将 canonical 自己派生的摘要或 tool-only 日志里后补的 content 当成原输出。
export function providerContentFor(history, records, providerRuns, expectedReply) {
  if (!nonBlank(expectedReply)) return null;
  const candidates = list(history?.transcript?.messages).filter(message => {
    const parsed = parseIrMessage(message, 0);
    return !parsed.malformed && parsed.message.role === "assistant" &&
      parsed.message.provenance === "model" && parsed.message.text === expectedReply &&
      nonBlank(message.provider_call_ref) && nonBlank(message.provider_run_ref);
  });
  if (candidates.length !== 1) return null;
  const assistant = candidates[0], record = providerRecordFor(records, assistant);
  if (!record || canonicalReplyForProviderCall(record, history.transcript) !== assistant) return null;
  const status = record.response?.status;
  if (!(status === "ok" || (Number.isInteger(status) && status >= 200 && status < 300))) return null;
  const body = recordResponseBody(record);
  if (body?.source !== "sse_decoder") {
    const content = body?.content ?? body?.choices?.[0]?.message?.content;
    return content === expectedReply ? content : null;
  }
  const byCall = list(providerRuns).filter(row => row.provider_call_ref === assistant.provider_call_ref);
  const byRun = list(providerRuns).filter(row => row.id === assistant.provider_run_ref);
  if (byCall.length !== 1 || byRun.length !== 1 || byCall[0] !== byRun[0]) return null;
  const row = byRun[0], run = history.record;
  if (!run || run.status !== "completed" || !nonBlank(run.id) || row.agent_run_id !== run.id ||
      row.status !== "completed" || !["workspace_id", "work_id", "session_id", "parent_turn_ref"]
        .every(field => nonBlank(run[field]) && row[field] === run[field]) ||
      record.work_id !== run.work_id || record.session_id !== run.session_id ||
      (Object.hasOwn(record, "agent_run_id") && record.agent_run_id !== run.id) ||
      (Object.hasOwn(record, "workspace_id") && record.workspace_id !== run.workspace_id) ||
      !providerTurnMatchesParent(record.turn_id, run.parent_turn_ref, run.id)) return null;
  const outputs = list(row.recorded_outputs);
  if (outputs.length !== 1) return null;
  const output = outputs[0];
  if (output?.status !== "ok" || output.provider_run_id !== row.id ||
      output.provider_call_ref !== row.provider_call_ref || output.agent_run_id !== run.id) return null;
  let summary;
  try { summary = parseJsonField(output.content_summary); } catch { return null; }
  const hash = summary?.content_sha256;
  return typeof hash === "string" && /^[a-f0-9]{64}$/.test(hash) && hash === sha256(expectedReply)
    ? expectedReply : null;
}

function completedBusinessRecords(phase) {
  return phase.calls.records.filter(record => phase.providerRuns.some(row =>
    row.id === record.provider_run_ref && row.provider_call_ref === record.provider_call_ref &&
    row.status === "completed" && !(row.purpose === "other" && providerOperation(row) === "transcript_compaction")));
}

function authorInputBound(phase, record) {
  const bindings = canonicalRequestBindingsForProviderCall(record, { messages: phase.history.sessionMessages });
  if (!bindings) return false;
  const current = bindings.filter(binding => binding.canonical.role === "user" &&
    binding.canonical.provenance === "author" &&
    binding.canonical.raw?.canonical_ref?.run_id === phase.runId);
  const text = frameBody(phase.sent)?.text;
  return current.length === 1 && nonBlank(text) &&
    current[0].canonical.text === text && current[0].actual.text === text &&
    current[0].canonical.sourceRefs.some(source => source !== null && typeof source === "object" &&
      !Array.isArray(source) && source.ref === phase.turnId);
}

function phaseAuthorInputBound(phase) {
  const records = completedBusinessRecords(phase);
  return records.length > 0 && records.every(record => authorInputBound(phase, record));
}

// 当前候选必须由同一次 Writer 的最新应用 Scope 完整供给；历史原文不能代签。
function revisionSourceCandidateBound(phase, writer, artifact, sourceItem) {
  if (!writer.ok || !nonBlank(artifact?.artifact_id) || !nonBlank(sourceItem?.body)) return false;
  const records = phase.calls.records.filter(record => record.provider_call_ref === writer.provider_call_ref);
  if (records.length !== 1) return false;
  const record = records[0];
  const bindings = canonicalRequestBindingsForProviderCall(record, { messages: phase.history.sessionMessages });
  const binding = bindings?.findLast(item => item.canonical.role === "scope_update");
  if (!binding || binding.canonical.raw?.canonical_ref?.run_id !== phase.runId ||
      !authorInputBound(phase, record)) return false;
  const content = binding.actual.scopeContent;
  const task = content?.authoring_task, operation = content?.operation, scope = task?.scope;
  const materials = list(task?.materials).filter(material => material?.kind === "baseline_body");
  return allOf(
    content?.work_id === phase.history.record.work_id,
    task?.kind === "revision",
    task?.operation_effect === "revise_candidate",
    task?.source?.kind === "author_action",
    task?.source?.ref === phase.turnId,
    scope?.base_ref === artifact.artifact_id,
    scope?.base_hash === sha256(sourceItem.body),
    scope?.coverage === "single",
    isDeepStrictEqual(scope?.refs, [artifact.artifact_id]),
    materials.length === 1,
    materials[0]?.ref === artifact.artifact_id,
    materials[0]?.["complete?"] === true,
    operation?.role === "creative_execution",
    operation?.artifact_type === artifact.artifact_type,
    operation?.context_text === "原候选全文（仅供修订，不是已确认作品事实）：\n" + sourceItem.body,
  );
}

// 本冻结场景只有一次指定姓名替换；其余正文逐字保留，标题/理由仍按 Writer 全字段核对。
export function revisionBodyPreserved(sourceBody, revisionBody) {
  return typeof sourceBody === "string" && sourceBody.split("沈砚").length === 2 &&
    revisionBody === sourceBody.replace("沈砚", "林渡");
}

function decisionTracePresent(dir, completed) {
  const traceRef = completed?.trace_summary?.trace_ref;
  if (nonBlank(traceRef)) {
    try {
      readDecisionTrace(dir, { traceId: traceRef, turnId: completed.turn_id });
      return true;
    } catch {
      return false;
    }
  }
  return false;
}

function textIncludes(dir, name, values) {
  const text = axText(dir, name);
  return values.filter(nonBlank).every((value) => text.includes(value));
}

function readActionEvidence(evidence, checkpoints, source, revision, sourceArtifact, revisionArtifact) {
  const acceptAction = selectPendingAction(revision.completed, {
    artifactId: revisionArtifact.artifact_id,
    actionType: "accept",
  });
  const discardAction = selectPendingAction(source.completed, {
    artifactId: sourceArtifact.artifact_id,
    actionType: "discard",
  });
  const acceptFrame = actionFrame(evidence.wire, {
    topic: revision.topic,
    since: checkpoints["after-revision"].at,
    action: acceptAction,
  });
  const acceptAck = actionAck(evidence.wire, acceptFrame, { actionStatus: "accepted" });
  const acceptResult = actionResult(evidence.wire, {
    topic: revision.topic,
    since: acceptFrame.at,
    action: acceptAction,
    actionStatus: "accepted",
  });
  const acceptTurn = actionTurnResult(evidence.wire, {
    topic: revision.topic,
    since: acceptFrame.at,
    parentTurnRef: revision.completed.turn_id,
  });
  const acceptedEntry = resolvedEntry(frameBody(acceptTurn), revisionArtifact.artifact_id, "ACCEPTED");
  const discardFrame = actionFrame(evidence.wire, {
    topic: source.topic,
    since: checkpoints["after-accept"].at,
    action: discardAction,
  });
  const discardAck = actionAck(evidence.wire, discardFrame, { actionStatus: "discarded" });
  const discardResult = actionResult(evidence.wire, {
    topic: source.topic,
    since: discardFrame.at,
    action: discardAction,
    actionStatus: "discarded",
  });
  const discardTurn = actionTurnResult(evidence.wire, {
    topic: source.topic,
    since: discardFrame.at,
    parentTurnRef: source.completed.turn_id,
  });
  const discardedEntry = resolvedEntry(frameBody(discardTurn), sourceArtifact.artifact_id, "DISCARDED");
  return {
    acceptAction,
    discardAction,
    acceptFrame,
    acceptAck,
    acceptResult,
    acceptTurn,
    acceptedEntry,
    discardFrame,
    discardAck,
    discardResult,
    discardTurn,
    discardedEntry,
  };
}

function readFollowupEvidence(followup, sourceArtifact, revisionArtifact, sourceItem, revisionItem) {
  const records = completedBusinessRecords(followup);
  assert(records.length > 0, "followup 缺少同次已完成的真实请求");
  const requests = records.map(requestFactsFromRecord);
  assert(requests.every(request => request.ok), "followup 请求事实缺失");
  const bodies = requests.map(request => request.rawBody);
  const factsList = requests.map(request => {
    const facts = scopeFactsFromRequest(request.rawBody);
    assert(facts, "followup scope facts 必须来自每次真实请求");
    assert(scopeForProviderCall(request.record, { messages: followup.history.sessionMessages }),
      "followup Scope 必须绑定同次 pcall/prun 的 canonical 应用来源");
    return facts;
  });
  const expected = {
    source: { artifact_id: sourceArtifact.artifact_id, status: "DISCARDED",
      title: sourceItem.title, revision_of: null },
    revision: { artifact_id: revisionArtifact.artifact_id, status: "ACCEPTED",
      title: revisionItem.title, revision_of: sourceArtifact.artifact_id },
  };
  const reports = factsList.map(facts => scopeFactsChecks(facts, expected));
  const scopeChecks = {
    checks: Object.fromEntries(Object.keys(reports[0].checks).map(key =>
      [key, reports.every(report => report.checks[key])])),
    measured: { ...reports[0].measured, request_count: reports.length },
  };
  const providerContent = providerContentFor(followup.history, followup.calls.records,
    followup.providerRuns, followup.completed?.assistant_message?.text);
  const replyChecks = followupReplyChecks({
    turnResult: followup.completed,
    providerContent,
  });
  return { bodies, facts: factsList.at(-1), scopeChecks, replyChecks };
}

function runIdentityChecks({ source, revision, followup, sourceItem, revisionItem, writer, sourceArtifact, revisionArtifact, discardAction, config }) {
  return {
    source_run_calls_owned: allTrue(source.calls.checks),
    revision_run_calls_owned: allTrue(revision.calls.checks),
    followup_run_calls_owned: allTrue(followup.calls.checks),
    source_author_input_bound: phaseAuthorInputBound(source),
    revision_author_input_bound: phaseAuthorInputBound(revision),
    followup_author_input_bound: phaseAuthorInputBound(followup),
    source_run_has_provider_call: source.calls.counts.provider_runs > 0,
    revision_run_has_provider_calls: revision.calls.counts.provider_runs > 0,
    followup_run_has_provider_call: followup.calls.counts.provider_runs > 0,
    source_source_bytes_exact:
      sourceItem.body === config.message &&
      sourceItem.provider_call_ref === `author_input:${source.turnId}`,
    source_has_no_creative_writer: !canonicalNames(source.history).includes("submit_tentative_artifact"),
    revision_writer_bytes_exact: writer.ok,
    revision_source_candidate_bound: revisionSourceCandidateBound(revision, writer, sourceArtifact, sourceItem),
    revision_body_preserved: revisionBodyPreserved(sourceItem.body, revisionItem.body),
    revision_writer_validation_passed: writerValidationPassed(revision.history, writer.provider_call_ref),
    revision_of_source: revisionArtifact.payload.revision_of === sourceArtifact.artifact_id,
    revision_pending_only_revision:
      revision.completed.adoption_state.pending.length === 1 &&
      revision.completed.adoption_state.pending[0].artifact_id === revisionArtifact.artifact_id,
    source_action_available_after_revision: discardAction.source_turn_ref === source.completed.turn_id,
    runs_are_distinct: new Set([source.runId, revision.runId, followup.runId]).size === 3,
    ...runAuthorityChecks(source),
    ...runAuthorityChecks(revision),
    ...runAuthorityChecks(followup, { followup: true }),
  };
}

function acceptActionChecks(actions, checkpoints, revisionArtifact, acceptReceipt) {
  const expected = actionResultIdentityFor(actions.acceptAction);
  const result = get(acceptReceipt, "result");
  return {
    accept_action_ack_bound: allOf(
      actions.acceptAck.response.action_status === "accepted",
      actions.acceptResult.frame[4].action_id === expected?.action_id,
      actions.acceptResult.frame[4].action_type === expected?.action_type,
    ),
    accept_action_result_exact: allOf(
      actions.acceptResult.frame[4].artifact_id === revisionArtifact.artifact_id,
      actions.acceptedEntry.artifact_id === revisionArtifact.artifact_id,
    ),
    accept_receipt_bound: allOf(
      acceptReceipt.status === "accepted",
      get(result, "action_id") === expected?.action_id,
      get(result, "action_type") === expected?.action_type,
      get(result, "decision") === "ACCEPTED",
      get(result, "artifact_id") === revisionArtifact.artifact_id,
      get(get(result, "persistence"), "memory_status") === "CONFIRMED",
      get(get(result, "persistence"), "persisted") === true,
    ),
    accept_zero_provider_calls: checkpointCountsEqual(checkpoints["after-revision"], checkpoints["after-accept"]),
  };
}

function discardActionChecks(actions, checkpoints, sourceArtifact, discardReceipt) {
  const expected = actionResultIdentityFor(actions.discardAction);
  const result = get(discardReceipt, "result");
  return {
    discard_action_ack_bound: allOf(
      actions.discardAck.response.action_status === "discarded",
      actions.discardResult.frame[4].action_id === expected?.action_id,
      actions.discardResult.frame[4].action_type === expected?.action_type,
    ),
    discard_action_result_exact: allOf(
      actions.discardResult.frame[4].artifact_id === sourceArtifact.artifact_id,
      actions.discardedEntry.artifact_id === sourceArtifact.artifact_id,
    ),
    discard_receipt_bound: allOf(
      discardReceipt.status === "discarded",
      get(result, "action_id") === expected?.action_id,
      get(result, "action_type") === expected?.action_type,
      get(result, "decision") === "DISCARDED",
      get(result, "artifact_id") === sourceArtifact.artifact_id,
    ),
    discard_zero_provider_calls: checkpointCountsEqual(checkpoints["after-accept"], checkpoints["after-discard"]),
  };
}

function actionChecks(actions, checkpoints, sourceArtifact, revisionArtifact) {
  const acceptReceipt = receiptFor(checkpoints["after-accept"], actions.acceptAction, "accept");
  const discardReceipt = receiptFor(checkpoints["after-discard"], actions.discardAction, "discard");
  return {
    checks: {
      ...acceptActionChecks(actions, checkpoints, revisionArtifact, acceptReceipt),
      ...discardActionChecks(actions, checkpoints, sourceArtifact, discardReceipt),
    },
    acceptReceipt,
    discardReceipt,
  };
}

function whyReplayBound(evidence, checkpoints, revision, workId, sessionId) {
  const from = checkpoints["after-revision"].at;
  const to = checkpoints["after-why"].at;
  const expectedPath = replayPathFor({
    workId,
    sessionId,
    turnId: revision.completed.turn_id,
  });
  const existing = revisionWhyChecks({
    wire: evidence.wire,
    workId,
    sessionId,
    childTurnId: revision.completed.turn_id,
    beforeWhy: { at: from },
    afterWhy: { at: to },
  });
  const capture = replayCapture(evidence.wire, {
    workId,
    sessionId,
    turnId: revision.completed.turn_id,
    from,
    to,
  });
  return (
    existing.why_uses_scoped_persisted_replay &&
    capture.ok &&
    capture.body?.work_id === workId &&
    capture.body?.session_id === sessionId &&
    capture.body?.turn_id === revision.completed.turn_id &&
    httpPathname(capture.record.path) === expectedPath
  );
}


function whyCanonFacts(checkpoint) {
  const { at: _at, ...canon } = checkpoint.canon;
  return { canon, memory_items: checkpoint.memory_items, receipts: checkpoint.receipts };
}

// 采纳 Replay 必须由真实动作轮、持久状态与 receipt 交叉对账；生成轮 Why 不能代签。
export function acceptWhyChecks({ wire, checkpoints, action, turnResult, receipt, workId, sessionId }) {
  const before = checkpoints["before-accept-why"], after = checkpoints["after-accept-why"];
  const turnId = turnResult.turn_id, artifactId = action.target_ref;
  const capture = replayCapture(wire, { workId, sessionId, turnId, from: before.at, to: after.at });
  const replay = capture.body?.trace_summary;
  const refs = list(replay?.state_trace_refs), sourceRefs = list(turnResult.trace_summary?.state_trace_refs);
  const state = refs.length === 1 ? refs[0] : null;
  const resolved = list(turnResult.adoption_state?.resolved);
  const entry = resolved.length === 1 ? resolved[0] : null;
  const result = receipt.result, persistence = result?.persistence;
  const expected = actionResultIdentityFor(action);
  const actionBound = nonBlank(turnId) && turnId !== action.source_turn_ref &&
    turnResult.work_id === workId && turnResult.session_id === sessionId &&
    turnResult.parent_turn_id === action.source_turn_ref &&
    entry?.artifact_id === artifactId && entry?.adoption_status === "ACCEPTED";
  const receiptBound = receipt.work_id === workId && receipt.session_id === sessionId &&
    receipt.action_id === action.action_id && receipt.action_type === "accept" &&
    receipt.idempotency_key === action.idempotency_key && receipt.source_turn_ref === action.source_turn_ref &&
    receipt.status === "accepted" && result?.status === "accepted" && result?.decision === "ACCEPTED" &&
    result?.action_id === expected?.action_id && result?.action_type === expected?.action_type &&
    result?.artifact_id === artifactId && persistence?.persisted === true && persistence?.memory_status === "CONFIRMED";
  return {
    accept_why_action_turn_bound: actionBound,
    accept_why_replay_scoped_http: capture.ok && capture.body.work_id === workId &&
      capture.body.session_id === sessionId && capture.body.turn_id === turnId,
    accept_why_state_trace_bound: actionBound && receiptBound && refs.length === 1 && sourceRefs.length === 1 &&
      isDeepStrictEqual(refs, sourceRefs) && state?.event_type === "candidate_adopted" &&
      state?.production_write_performed === true && state?.kind == null &&
      state?.action_turn_ref === turnId && state?.source_turn_ref === action.source_turn_ref &&
      state?.artifact_id === artifactId && state?.candidate_ref === artifactId &&
      nonBlank(state?.adopted_state_ref) && state.adopted_state_ref === persistence.memory_item_id &&
      state.adopted_state_ref === entry.adopted_state_ref &&
      nonBlank(state.state_trace_ref) && state.state_trace_ref === entry.state_trace_ref &&
      state.state_trace_ref === turnResult.trace_summary.state_trace_ref &&
      nonBlank(state.mutation_ref) && state.mutation_ref === persistence.mutation_id &&
      state.mutation_ref === entry.mutation_ref &&
      nonBlank(state.source_revision_ref) && state.source_revision_ref === persistence.source_revision_ref,
    accept_why_receipt_bound: receiptBound,
    accept_why_zero_provider_calls: checkpointCountsEqual(before, after) && replay?.replay_provider_called === false,
    accept_why_zero_canon_writes: isDeepStrictEqual(whyCanonFacts(before), whyCanonFacts(after)),
  };
}

function uiAndWhyChecks(dir, evidence, checkpoints, source, revision, sourceItem, revisionItem, sourceArtifact, workId, sessionId) {
  const whyText = axText(dir, "why");
  const whyRefs = [
    ...revision.calls.refs.provider_call_refs,
    ...revision.calls.refs.provider_run_refs,
  ];
  return {
    why_replay_persisted:
      whyText.includes("参考来源") &&
      whyText.includes("不会重新调用模型") &&
      whyRefs.every((ref) => !whyText.includes(ref)),
    why_replay_scoped_http: whyReplayBound(evidence, checkpoints, revision, workId, sessionId),
    why_zero_provider_calls: checkpointCountsEqual(checkpoints["before-why"], checkpoints["after-why"]),
    accept_after_why_zero_provider_calls:
      checkpointCountsEqual(checkpoints["after-why"], checkpoints["after-accept"]),
    source_visible_before_revision: textIncludes(dir, "after-source", [sourceItem.title, sourceItem.body]),
    both_candidates_visible_after_revision: textIncludes(dir, "after-revision", [
      sourceItem.title,
      sourceItem.body,
      revisionItem.title,
      revisionItem.body,
    ]),
    original_visible_after_accept: textIncludes(dir, "after-accept", [
      sourceItem.title,
      sourceItem.body,
      revisionItem.body,
      actionLabelsFor(sourceArtifact, source.completed).discard,
    ]),
    accepted_visible_after_discard: textIncludes(dir, "after-discard", [revisionItem.body]),
    accepted_visible_after_restore: textIncludes(dir, "after-restore", [revisionItem.body]),
  };
}

function restoreDriverFacts(dir) {
  try {
    return read(dir, "native-b71-driver-log.json");
  } catch {
    return null;
  }
}

function restoreProjection(resume, { workId, sessionId, sourceArtifact, revisionArtifact, sourceItem, revisionItem }) {
  if (!resume.ok) return {};
  return resumeProjectionChecks(resume.body, {
    workId,
    sessionId,
    source: {
      artifact_id: sourceArtifact.artifact_id,
      status: "DISCARDED",
      title: sourceItem.title,
      body: sourceItem.body,
      revision_of: null,
    },
    revision: {
      artifact_id: revisionArtifact.artifact_id,
      status: "ACCEPTED",
      title: revisionItem.title,
      body: revisionItem.body,
      revision_of: sourceArtifact.artifact_id,
    },
  });
}

function restoreUiChecks(dir, driver, revisionItem) {
  return {
    restore_ui_resolved_not_actionable: driver?.restore?.resolved_non_actionable === true,
    restore_ui_visible_resolved:
      driver?.restore?.revision_body_visible === true &&
      textIncludes(dir, "after-restore", [revisionItem.body]),
  };
}

function restoreRuntimeChecks(dir, checkpoints, followup) {
  const afterDiscard = checkpoints["after-discard"];
  const afterRestore = checkpoints["after-restore"];
  const final = checkpoints.final;
  const followupReply = followup.completed.assistant_message?.text ?? "";
  const message = frameBody(followup.sent)?.text;
  const baselineAuthorCount = countAxAuthorMessages(read(dir, "after-restore.ax.json"), message);
  const replyMatch = r05ReplyMatch({
    reply: followupReply, nodes: read(dir, "final.ax.json"), message, baselineAuthorCount,
  });
  return {
    restore_zero_provider_calls: checkpointCountsEqual(afterDiscard, afterRestore),
    followup_new_run_and_provider:
      final.db_counts.agent_runs === afterRestore.db_counts.agent_runs + 1 &&
      final.db_counts.provider_runs > afterRestore.db_counts.provider_runs,
    followup_reply_visible: replyMatch.ok,
    production_fingerprint_unchanged: checkProductionFingerprint(dir).unchanged,
  };
}

function restoreChecks(dir, evidence, checkpoints, followup, sessionId, workId, sourceArtifact, revisionArtifact, sourceItem, revisionItem) {
  const resume = resumeCapture(evidence.wire, {
    workId,
    from: checkpoints["after-discard"].at,
    to: followup.sent.at,
  });
  return {
    restore_resume_http: resume.ok,
    restore_resume_body_complete: resume.ok && resume.record.body_state?.json === "valid",
    restore_same_session:
      frameBody(followup.sent)?.session_id === sessionId &&
      followup.scope.session_id === sessionId,
    ...restoreProjection(resume, {
      workId,
      sessionId,
      sourceArtifact,
      revisionArtifact,
      sourceItem,
      revisionItem,
    }),
    ...restoreUiChecks(dir, restoreDriverFacts(dir), revisionItem),
    ...restoreRuntimeChecks(dir, checkpoints, followup),
  };
}

function followupChecks(followup, followupEvidence, source, revision) {
  const followupCalls = assistantCalls(followup.history.transcript);
  const followupCallNames = followupCalls.map(call => call.name);
  return {
    followup_request_is_new_boundary:
      phaseAuthorInputBound(followup) &&
      !followupCalls.some(call => call.name === "judgment_decision" && call.arguments?.action === "execute") &&
      !followupCallNames.includes("submit_tentative_artifact") &&
      !followupCallNames.some((name) => forbiddenTool(name)),
    // TurnResultBuilder 对未变化字段按设计省略：followup 无待采纳候选时 adoption_state
    // 可能整体缺省（真实 cp4b-pending-04）。缺省=无 pending；出现但非数组/非空则失败关闭。
    followup_pending_empty: (() => {
      const pending = followup.completed?.adoption_state?.pending;
      return pending === undefined || (Array.isArray(pending) && pending.length === 0);
    })(),
    followup_decision_trace_present: decisionTracePresent(followup.dir, followup.completed),
    followup_run_distinct: followup.runId !== source.runId && followup.runId !== revision.runId,
  };
}

export function pendingRuntimeChecks(config, ready, driverLog, phases) {
  const checks = { pending_provider_identity_bound:
    ready?.provider === config.provider && driverLog?.provider === config.provider };
  if (config.provider !== "splash") return checks;
  const profile = getRuntimeProfile(COMPACTION_RUNTIME_PROFILE_ID);
  const actual = config.runtime?.observed?.provider;
  checks.pending_runtime_bound = config.runtime?.profile === profile.id &&
    actual?.selected === profile.provider && actual.model === profile.model &&
    nonBlank(actual.endpoint) && config.preregistration?.model === profile.model &&
    driverLog.model === profile.model && driverLog.runtime_profile === profile.id &&
    isDeepStrictEqual(driverLog.budget, config.budget);
  checks.pending_provider_model_bound = phases.length === 3 && phases.every(phase =>
    phase.providerRuns.length > 0 && allTrue(phase.calls.checks) &&
    phase.providerRuns.every(row => row.provider_id === profile.provider && row.model === profile.model));
  checks.pending_request_runtime_bound = phases.length === 3 && phases.every(phase =>
    phase.calls.records.length > 0 && phase.calls.records.every(record => {
      const byRun = phase.providerRuns.filter(row => row.id === record.provider_run_ref);
      const byCall = phase.providerRuns.filter(row => row.provider_call_ref === record.provider_call_ref);
      if (byRun.length !== 1 || byCall.length !== 1 || byRun[0] !== byCall[0]) return false;
      const row = byRun[0], facts = requestFactsFromRecord(record);
      const compaction = row.purpose === "other" && providerOperation(row) === "transcript_compaction";
      return facts.ok && facts.format === NATIVE_CHAT_WIRE && record.provider === profile.provider &&
        facts.rawBody.model === profile.model && facts.rawBody.reasoning_effort === profile.reasoning_effort &&
        facts.rawBody.max_tokens === (compaction ? 8192 : profile.max_tokens) &&
        record.request?.url === `${actual?.endpoint?.replace(/\/+$/u, "")}/chat/completions`;
    }));
  return checks;
}

export function verifyPendingBatch(dir) {
  const config = readConfig(dir);
  assert.equal(config.slice_id, SLICE_ID, "pending verifier 只接受 b71-authoring-pending");
  assert.equal(config.journey, "pending", "pending verifier 只接受 pending journey");
  const common = assertCommonEvidence(dir, {
    sliceId: SLICE_ID,
    minScreenshots: 8,
    minimumWaits: 12,
    requiredKinds: ["input", "ack", "turn", "maintenance", "restore"],
  });
  assert.equal(common.ready.provider, config.provider, "pending ready 与冻结 provider 不符");
  const evidence = assertProviderAndWire(dir, {
    minUserMessages: 3,
    minTurnResults: 5,
    minProviderStarts: 3,
    expectProviders: [config.provider],
  });
  const workId = config.target?.work_id;
  assert.equal(evidence.userMessages.length, 3, "pending 只允许冻结的三条作者输入，不能自动补答或重发");
  const sessionId = config.target?.session_id;
  assert(nonBlank(workId) && nonBlank(sessionId), "pending config 缺 work_id/session_id");
  const checkpoints = Object.fromEntries(
    PENDING_CHECKPOINTS.map((name) => [name, readPendingCheckpoint(dir, name)]),
  );
  const source = { ...collectPhase(dir, evidence, { text: config.message, workId, label: "source" }), label: "source" };
  const revision = { ...collectPhase(dir, evidence, { text: config.revision_message, workId, label: "revision" }), label: "revision" };
  const followup = { ...collectPhase(dir, evidence, { text: config.followup_message, workId, label: "followup" }), label: "followup", dir };
  const sourceArtifact = onlyPending(source.completed, "source");
  const revisionArtifact = onlyPending(revision.completed, "revision");
  const sourceItem = onlyItem(sourceArtifact, "source artifact");
  const revisionItem = onlyItem(revisionArtifact, "revision artifact");
  const writer = writerArtifactMatch({ artifact: revisionArtifact, records: revision.calls.records });
  const actions = readActionEvidence(evidence, checkpoints, source, revision, sourceArtifact, revisionArtifact);
  const canon = pendingCanonChecks(checkpoints, {
    workId,
    sourceArtifact,
    revisionArtifact,
    acceptAction: actions.acceptAction,
    discardAction: actions.discardAction,
  });
  const followupEvidence = readFollowupEvidence(followup, sourceArtifact, revisionArtifact, sourceItem, revisionItem);
  const action = actionChecks(actions, checkpoints, sourceArtifact, revisionArtifact);

  const ownedCalls = [source, revision, followup].flatMap(phase => phase.calls.records);
  const checks = {
    ...runIdentityChecks({ source, revision, followup, sourceItem, revisionItem, writer, sourceArtifact, revisionArtifact, discardAction: actions.discardAction, config }),
    ...pendingRuntimeChecks(config, common.ready, read(dir, "native-b71-driver-log.json"), [source, revision, followup]),
    pending_all_calls_accounted: ownedCalls.length === evidence.llmRecords.length &&
      evidence.llmRecords.every(record => ownedCalls.filter(call =>
        call.provider_call_ref === record.provider_call_ref && call.provider_run_ref === record.provider_run_ref).length === 1),
    ...action.checks,
    ...acceptWhyChecks({ wire: evidence.wire, checkpoints, action: actions.acceptAction,
      turnResult: frameBody(actions.acceptTurn), receipt: action.acceptReceipt, workId, sessionId }),
    accept_why_replay_visible: textIncludes(dir, "accept-why", ["参考来源", "不会重新调用模型"]),
    ...canon.checks,
    ...uiAndWhyChecks(dir, evidence, checkpoints, source, revision, sourceItem, revisionItem, sourceArtifact, workId, sessionId),
    ...restoreChecks(dir, evidence, checkpoints, followup, sessionId, workId, sourceArtifact, revisionArtifact, sourceItem, revisionItem),
    ...followupChecks(followup, followupEvidence, source, revision),
    ...followupEvidence.scopeChecks.checks,
    ...Object.fromEntries(Object.entries(followupEvidence.replyChecks).map(([key, value]) => [`followup_${key}`, value])),
  };

  const failed = Object.keys(checks).filter((key) => !checks[key]);
  assert.equal(failed.length, 0, `B71 pending 原生断言失败: ${failed.join(", ")}`);
  const semantics = {
    semantic_review: {
      status: "pending_independent_review",
      reply: followup.completed.assistant_message.text,
      expected: followupEvidence.facts,
    },
    not_signed: ["model_semantic_correctness"],
    verdict: { mechanism: "pass", model_semantics: "pending_independent_review" },
  };
  const measured = {
    ...semantics,
    work_id: workId,
    provider: config.provider,
    ...(config.runtime ? { runtime: config.runtime, model: config.preregistration.model } : {}),
    session_id: sessionId,
    runs: { source: source.runId, revision: revision.runId, followup: followup.runId },
    turn_results: {
      source: source.completed.turn_id,
      revision: revision.completed.turn_id,
      followup: followup.completed.turn_id,
      accept: frameBody(actions.acceptTurn).turn_id,
      discard: frameBody(actions.discardTurn).turn_id,
    },
    source_artifact_id: sourceArtifact.artifact_id,
    revision_artifact_id: revisionArtifact.artifact_id,
    accept_action_id: actions.acceptAction.action_id,
    discard_action_id: actions.discardAction.action_id,
    receipt_ids: { accept: action.acceptReceipt.id, discard: action.discardReceipt.id },
    provider_calls: {
      source: source.calls.counts,
      revision: revision.calls.counts,
      followup: followup.calls.counts,
    },
    writer_match: writer,
    canon: canon.measured,
    followup_scope: followupEvidence.scopeChecks.measured,
    followup_reply: followupEvidence.replyChecks,
    checkpoints: Object.fromEntries(
      PENDING_CHECKPOINTS.map((name) => [name, checkpoints[name].at]),
    ),
  };
  return finishVerification(dir, {
    checks,
    measured,
    sliceId: SLICE_ID,
    label: "B71 CP4b 对话候选作者边界",
    successPrefix: "B71 CP4b 候选链机制核验通过，回复语义待独立审读",
    extra: {
      ...semantics,
      turn_id: source.completed.turn_id,
      provider: config.provider,
      turn_ids: [
        source.completed.turn_id,
        revision.completed.turn_id,
        frameBody(actions.acceptTurn).turn_id,
        frameBody(actions.discardTurn).turn_id,
        followup.completed.turn_id,
      ],
      behavior: {
        assertions: Object.keys(checks).filter((key) => checks[key]),
        native_request: { followup_scope: followupEvidence.scopeChecks.measured },
        native_call: measured.provider_calls,
      },
      evidence_boundary: (config.provider === "splash"
        ? "真实 Tauri UI + 三条冻结作者原文 + Splash 实模 + WS/HTTP/持久调用事实；" +
          "SSE 回复仅签持久 ProviderOutput SHA→canonical→本轮可见回复，raw SSE 原件/终结另核；" +
          "本批只签当前短作者原文与普通候选链，不覆盖完整 R08 历史/分页/引用矩阵。"
        : evidenceBoundary()) + " 自然语言对状态、对象与作者动作归属的解释须独立审读，机制结果不签模型语义。",
      wait_ledger: common.ledger,
      screenshots: common.ui.screenshots,
    },
  });
}
