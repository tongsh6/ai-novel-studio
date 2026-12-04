// B28-SCOPE：冻结作者原话，经真实 Tauri / AX / CGEvent 执行既有章范围验收。
// 等待、失败与澄清原样留证；不补话、不重发、不代选作者答案，不操作外部模型生命周期。
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { readJson } from "./lib/native_ui/driver.mjs";
import {
  NativeScenarioHarness, ROOT, ensureWorkSelected, runEvidenceMode,
} from "./lib/native_ui/scenario_driver.mjs";
import {
  broadcastFrames, frameBody, logs, requestIdentity, requestReplies,
} from "./lib/native_ui/scenario_evidence.mjs";
import { wireTerminal } from "./lib/native_ui/live_run_wait.mjs";
import { authorBoundary, countAxAuthorMessages } from "./lib/native_ui/authoring_g2_evidence.mjs";
import {
  actionAck, actionFrame, actionLabelsFor, actionResult, isPendingWaitMiss,
  locateScopedButton, selectPendingAction,
  scopedReplacement, adoptionOpeningWire, adoptionDecisionWire, locateAdoptionConfirmationButton,
} from "./lib/native_ui/authoring_pending_evidence.mjs";
import { capturePendingItemViews, waitAdoptionMaintenance } from "./lib/native_ui/authoring_pending_driver.mjs";
import { committedTurnResultMatchesRows } from "./lib/native_ui/adoption_contract.mjs";
import { scopePendingArtifacts, adoptionOpeningCheckpointChecks, cancelledCandidateView } from "./native_b28_scope_evidence.mjs";

const EVIDENCE = path.join(ROOT, "scripts/native_b28_scope_evidence.mjs");
const CONFIG = "native-b28-scope-config.json";
const nowIso = () => new Date().toISOString();
const nonBlank = (value) => typeof value === "string" && value.trim() !== "";

// 声明边界，不以空 loaded/不可用服务伪造卸载成功。
export function observeExternalModelService(config) {
  return {
    at: nowIso(), provider: config.provider, model: config.model, endpoint: config.endpoint,
    ownership: "external", read_only: true, lifecycle_action: "none",
    status: "not_observed", reason: "external_service_lifecycle_not_queried",
  };
}

async function sendAuthorInput(harness, config, scenario) {
  const label = scenario.id;
  await harness.runStep("maintenance", `input_ready:${label}`, () => harness.rawWaitInputReady(label));
  const baselineAuthorCount = countAxAuthorMessages(harness.dumpNodes(), scenario.input);
  const message = await harness.runStep("input", `type_send:${label}`, () =>
    harness.rawTypeAndSend(scenario.input, label));
  const body = frameBody(message);
  assert(nonBlank(body?.turn_id) && body.text === scenario.input, `author_input_mismatch:${label}`);
  assert(body.work_id === config.target.work_id && nonBlank(body.session_id) &&
    (!config.target.session_id || body.session_id === config.target.session_id), `author_scope_mismatch:${label}`);
  const request = requestIdentity(message);
  const ack = await harness.runStep("ack", `ack:${label}`, () => harness.pollWire((wire) => {
    const replies = requestReplies(wire, request, message.at);
    assert(replies.length <= 1, `author_ack_ambiguous:${label}`);
    return replies[0] ?? null;
  }, config.budget.ack_timeout_ms, `ack:${label}`));
  const response = frameBody(ack);
  assert(response?.status === "ok" && response.response?.turn_id === body.turn_id &&
    nonBlank(response.response.run_id), `author_ack_invalid:${label}`);
  return {
    message, baselineAuthorCount,
    identity: { topic: request.topic, turnId: body.turn_id, runId: response.response.run_id,
      workId: body.work_id, sessionId: body.session_id, since: message.at },
  };
}

function judgments(wire, identity) {
  return broadcastFrames(wire, {
    topic: identity.topic, at: identity.since, runRef: identity.runId, event: "agent_event",
  }).filter((record) => frameBody(record)?.event_type === "judgment_decided")
    .map((record) => frameBody(record).payload);
}

async function waitScopeTurn(harness, identity, scenario, budget) {
  const terminal = await harness.runStep("turn", `turn_result:${scenario.id}`, () =>
    harness.pollWire((wire) => wireTerminal(wire, {
      ...identity, resultPosition: "last", requireWireTerminal: true,
    }), budget.turn_timeout_ms, `${scenario.id}:turn_outcome`));
  const result = terminal.kind === "completed" ? terminal.body : null;
  const question = result?.author_question;
  const openQuestion = Boolean(question && !["answered", "closed"].includes(question.status));
  const kind = terminal.kind !== "completed" ? terminal.kind
    : openQuestion ? "author_question"
    : result?.status === "failed" ? "failed" : "turn_result";
  return { terminal, result, kind, openQuestion };
}

async function waitCancelledCandidate(harness, config, scenario, adoption, baselineAuthorCount = 0) {
  await harness.pollAx((_text, nodes) => {
    const view = cancelledCandidateView(nodes, { cancelled: adoption.confirmation.committed,
      artifactId: adoption.artifact_id, input: scenario.input, baselineAuthorCount });
    if (view.ok) return true;
    if (view.scroll_target) {
      try { harness.ensureInput().scrollTo(view.scroll_target.path); } catch { /* verify actual view */ }
    }
    return false;
  }, config.budget.ack_timeout_ms, scenario.id + ":cancelled_candidate_visible");
}

async function adoptPending(harness, config, scenario, turnResult, identity, baselineAuthorCount, captureEvidence) {
  const pending = scopePendingArtifacts(harness.transport(), identity, turnResult);
  assert(Array.isArray(pending) && pending.length === 1, `pending_target_not_unique:${scenario.id}`);
  const artifact = pending[0];
  assert.equal(artifact.payload?.adoption_effect?.mode, scenario.expect.effect, `adoption_effect_not_registered:${scenario.id}`);
  const action = selectPendingAction(turnResult, { artifactId: artifact.artifact_id, actionType: "accept" });
  const item = artifact.payload?.items?.[0];
  assert(item && nonBlank(item.title) && nonBlank(item.body), `pending_item_missing:${scenario.id}`);
  const label = actionLabelsFor(artifact, turnResult).accept;
  const views = await capturePendingItemViews(harness, {
    itemTitle: item.title, itemBody: item.body, artifact, knownArtifacts: turnResult.adoption_state.pending,
    message: scenario.input, baselineAuthorCount, prefix: `${scenario.id}-pending`, buttonLabel: label,
  });
  const nodes = harness.dumpNodes();
  const located = locateScopedButton(nodes, {
    itemTitle: item.title, itemBody: item.body, artifact, knownArtifacts: turnResult.adoption_state.pending,
    authorBoundary: authorBoundary(nodes, scenario.input, baselineAuthorCount), label,
  });
  assert(located.ok, `adopt_button_not_unique:${scenario.id}:${located.reason}`);
  const before = await captureEvidence(scenario.id + "-before-adoption");
  assert(committedTurnResultMatchesRows(turnResult, before?.scope_rows?.interactions, identity),
    `committed_source_not_bound:${scenario.id}`);
  const clickedAt = nowIso();
  harness.safeClick(located.button, `${scenario.id}:adopt:${label}`);
  const waitFor = (reader, suffix) => harness.pollWire((wire) => {
    try { return reader(wire); }
    catch (error) { if (isPendingWaitMiss(error)) return null; throw error; }
  }, config.budget.ack_timeout_ms, `${scenario.id}:${suffix}`);
  const send = await waitFor((wire) =>
    actionFrame(wire, { topic: identity.topic, since: clickedAt, action }), "author_action");
  const needsConfirmation = scopedReplacement(artifact);
  const actionStatus = needsConfirmation ? "needs_confirmation" : "accepted";
  const ack = await waitFor((wire) => actionAck(wire, send, { actionStatus }), "author_action_ack");
  const result = await waitFor((wire) =>
    actionResult(wire, { topic: identity.topic, since: send.at, action, actionStatus }), "action_result");
  const evidence = {
    artifact_id: artifact.artifact_id, button: label, clicked_at: clickedAt, views,
    send: frameBody(send), ack: frameBody(ack.reply), receipt: frameBody(result),
  };
  if (!needsConfirmation) return evidence;
  const opening = await waitFor(wire => adoptionOpeningWire(wire, {
    topic: identity.topic, since: clickedAt, turnResult, artifact,
  }), "confirmation_opened");
  const preConfirmation = await captureEvidence(scenario.id + "-before-confirmation");
  const checks = adoptionOpeningCheckpointChecks(before, preConfirmation, opening, identity);
  assert(Object.values(checks).every(Boolean), "confirmation_before_write:" + JSON.stringify(checks));
  const confirmationAction = scenario.expect.confirmation_action ?? "confirm_before_execute";
  const cancel = confirmationAction === "reject_or_cancel_confirmation";
  const confirmLabel = cancel ? "拒绝" : "确认执行";
  const locate = nodes => locateAdoptionConfirmationButton(nodes, {
    opened: opening.opened, artifact, label: confirmLabel,
    authorBoundary: authorBoundary(nodes, scenario.input, baselineAuthorCount),
  });
  await harness.pollAx((_text, nodes) => {
    const target = locate(nodes);
    if (target.ok) return true;
    if (target.scroll_target) {
      try { harness.ensureInput().scrollTo(target.scroll_target.path); } catch { /* recheck actual visibility */ }
    }
    if (["confirmation_notice_ambiguous", "item_ambiguous", "action_ambiguous"].includes(target.reason)) {
      throw new Error("confirmation_button_ambiguous:" + target.reason);
    }
    return false;
  }, config.budget.ack_timeout_ms, scenario.id + ":confirmation_visible");
  harness.capture(scenario.id + "-confirmation");
  const confirmButton = locate(harness.dumpNodes());
  assert(confirmButton.ok, "confirmation_button_not_owned:" + confirmButton.reason);
  const confirmationClickedAt = nowIso();
  harness.safeClick(confirmButton.button, scenario.id + (cancel ? ":cancel" : ":confirm"));
  const committed = await waitFor(wire => adoptionDecisionWire(wire, {
    topic: identity.topic, since: clickedAt, turnResult, artifact, confirmationAction,
  }), cancel ? "confirmation_cancelled" : "confirmation_commit");
  evidence.confirmation = {
    button: confirmLabel, clicked_at: confirmationClickedAt, opened: opening.opened,
    send: frameBody(committed.send), ack: frameBody(committed.ack.reply),
    receipt: committed.receipt, committed: frameBody(committed.committedRecord),
  };
  return evidence;
}

// 真实 main 直接使用这一消费者；测试注入内存 harness 和只记录的 checkpoint 回调。
export async function runScopeScenario(harness, config, scenario, { captureEvidence, readMaintenanceRecords, now = Date.now } = {}) {
  assert.equal(typeof captureEvidence, "function", "scope scenario 必须有真实 checkpoint 消费者");
  const sent = await sendAuthorInput(harness, config, scenario);
  const outcome = await waitScopeTurn(harness, sent.identity, scenario, config.budget);
  const pending = outcome.kind === "turn_result"
    ? scopePendingArtifacts(harness.transport(), sent.identity, outcome.result) : [];
  assert(Array.isArray(pending), "scope_pending_identity_missing:" + scenario.id);
  let adoption = null;
  if (outcome.kind === "turn_result" && scenario.expect.adopt === true && pending.length > 0) {
    adoption = await harness.runStep("adoption", `adopt:${scenario.id}`, () =>
      adoptPending(harness, config, scenario, outcome.result, sent.identity, sent.baselineAuthorCount, captureEvidence));
    // 只有实际采纳才触发后台维护；取消没有正文写入或摘要维护授权。
    if (scenario.expect.confirmation_action !== "reject_or_cancel_confirmation") {
      adoption.maintenance = await waitAdoptionMaintenance({
        driver: harness, turnResult: outcome.result, identity: sent.identity, artifact: pending[0],
        since: adoption.clicked_at, deadline: Date.parse(sent.message.at) + config.budget.turn_timeout_ms,
        label: scenario.id, readRecords: readMaintenanceRecords, now,
      });
    }
  }
  if (scenario.expect.confirmation_action === "reject_or_cancel_confirmation") {
    assert(adoption?.confirmation, "registered cancellation did not execute");
    await waitCancelledCandidate(harness, config, scenario, adoption, sent.baselineAuthorCount);
  }
  harness.capture(`${scenario.id}-after`);
  await captureEvidence(scenario.id);
  const result = {
    id: scenario.id, kind: scenario.kind, input: scenario.input,
    turn_id: sent.identity.turnId, run_id: sent.identity.runId,
    topic: sent.identity.topic, session_id: sent.identity.sessionId, message_at: sent.message.at,
    final_kind: outcome.kind, turn_status: outcome.result?.status ?? outcome.terminal.status,
    questions: outcome.openQuestion || outcome.kind === "awaiting_author" ? 1 : 0,
    author_supplements: 0,
    assistant_text: outcome.result?.assistant_message?.text ?? "",
    outcome_kind: outcome.kind !== "turn_result" ? outcome.kind : pending.length > 0 ? "candidate" : "reply",
    pending_count: pending.length,
    judgment_events: judgments(harness.transport(), sent.identity),
    adoption, captured_at: nowIso(),
  };
  if (outcome.kind !== "turn_result") harness.log.push({
    op: "scenario_stopped", id: scenario.id, kind: outcome.kind, at: result.captured_at,
  });
  return result;
}

export async function main(artifact) {
  assert(nonBlank(artifact), "usage: node scripts/native_b28_scope_drive.mjs <batch-run-dir>");
  const dir = path.resolve(artifact);
  const harness = new NativeScenarioHarness(dir);
  const results = [];
  let config;
  let failure = null;
  const writeDriverLog = () => config && harness.writeDriverLog("b28-scope-native-driver-log.json", {
    slice_id: config.slice_id, provider: config.provider, model: config.model, endpoint: config.endpoint,
    budget: config.budget, runtime: config.runtime, work_id: config.target.work_id,
    work_title: config.target.work_title, scenario_order: config.scenarios.map(({ id }) => id),
    full_matrix: config.full_matrix, scenarios: results,
    incomplete: Boolean(failure), failure_reason: failure?.message ?? null,
    transport_frames: harness.transport().length,
  });
  try {
    runEvidenceMode(EVIDENCE, "prepare", dir);
    config = readJson(path.join(dir, CONFIG));
    assert.equal(config.budget.max_harness_retries, 0, "本批禁止 harness 重试");
    assert.equal(config.budget.max_author_inputs, config.scenarios.length, "本批作者输入预算不一致");
    fs.writeFileSync(path.join(dir, "model-service-ownership.json"),
      JSON.stringify(observeExternalModelService(config), null, 2));
    await harness.runStep("maintenance", "launch_app", () => harness.rawLaunchApp());
    await harness.runStep("maintenance", "workbench_ready:initial", () => harness.rawWaitWorkbenchSettled("initial"));
    await ensureWorkSelected(harness, config.target.work_title, "initial");
    harness.capture("01-workbench");
    runEvidenceMode(EVIDENCE, "capture", dir, ["start"]);
    for (const scenario of config.scenarios) {
      const result = await runScopeScenario(harness, config, scenario, {
        captureEvidence: (checkpoint) => {
          runEvidenceMode(EVIDENCE, "capture", dir, [checkpoint]);
          return readJson(path.join(dir, `b28-${checkpoint}.json`));
        },
        readMaintenanceRecords: () => logs(path.join(dir, "app-log")),
      });
      results.push(result);
      writeDriverLog();
      assert.equal(result.final_kind, "turn_result", `scenario_incomplete:${scenario.id}:${result.final_kind}`);
    }
    await harness.runStep("restore", "close_relaunch_after_adoptions", () => harness.rawCloseAppAndRelaunch());
    await harness.runStep("maintenance", "workbench_ready:final", () => harness.rawWaitWorkbenchSettled("final"));
    await ensureWorkSelected(harness, config.target.work_title, "final");
    if (config.scenarios.length === 1 &&
        config.scenarios[0].expect.confirmation_action === "reject_or_cancel_confirmation") {
      await waitCancelledCandidate(harness, config, config.scenarios[0], results[0].adoption);
    }
    harness.capture("02-final");
    runEvidenceMode(EVIDENCE, "capture", dir, ["final"]);
    writeDriverLog();
    harness.writeUiComplete(config.slice_id);
    console.log(`B28-SCOPE 原生驱动完成: scenarios=${results.map(({ id }) => id).join(",")} provider=${config.provider}`);
  } catch (error) {
    failure = error;
    writeDriverLog();
    harness.fail(error);
    throw error;
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main(process.argv[2]).catch((error) => { console.error(error); process.exitCode = 1; });
}
