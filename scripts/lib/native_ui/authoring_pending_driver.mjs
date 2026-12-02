// B71 CP4b pending 对话候选作者边界的外部原生用户步骤。
//
// 只通过真实 Tauri 窗口的可见语义（作品菜单/AX 文本/按钮/输入框）与真实
// WS/HTTP 传输帧推进；不做 Channel/HTTP 业务写入，不读取产品验收开关。
// 候选的保存/放弃/Why 按可见标题+正文定位；采纳动作的 Why 按真实动作回复、
// 当前作者轮与可见助手消息段定位。按钮必须唯一，缺失/多义失败，不用全局 first/last。
import assert from "node:assert/strict";
import { frameBody, frameEvent, frameOf } from "./scenario_driver.mjs";
import { broadcastFrames } from "./scenario_evidence.mjs";
import { chapterDraftTarget } from "./authoring_revision_evidence.mjs";
import { wireTerminal } from "./live_run_wait.mjs";
import { authorVisibleScenarioSpec } from "./authoring_capture_evidence.mjs";
import { authorBoundary, countAxAuthorMessages } from "./authoring_g2_evidence.mjs";
import { r05ReplyMatch } from "./authoring_r05_evidence.mjs";
import { textOf } from "./driver.mjs";
import { replayCapture } from "./native_http_evidence.mjs";

import { turnIdMatches } from "./scenario_driver.mjs";
import {
  actionAck,
  adoptionMaintenanceOutcome,
  actionFrame,
  actionLabelsFor,
  actionResult,
  actionTurnResult,
  isPendingWaitMiss,
  locatePendingItem,
  locateScopedButton,
  locateWhyButton,
  locateActionWhyButton,
  pendingSourceMessage,
  PENDING_REVISION_MESSAGE,
  PENDING_FOLLOWUP_MESSAGE,
  selectPendingAction,
} from "./authoring_pending_evidence.mjs";

const list = (value) => (Array.isArray(value) ? value : []);
const nonBlank = (value) => typeof value === "string" && value.trim() !== "";

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function sameMessageScope(body, identity) {
  return body?.work_id === identity.workId && body?.session_id === identity.sessionId;
}

function sameTurnIdentity(body, identity) {
  return (
    sameMessageScope(body, identity) &&
    turnIdMatches(body?.turn_id, identity.turnId) &&
    body?.agent_run?.run_id === identity.runId &&
    body?.agent_run?.parent_turn_ref === identity.turnId
  );
}

// 只保留本候选流程额外的身份/唯一性约束；完成事实由共同 owner 唯一组合。
export function turnOutcome(wire, identity) {
  const results = broadcastFrames(wire, {
    topic: identity.topic, at: identity.since, agentRunId: identity.runId, event: "turn_result",
  });
  const mismatched = results.filter((record) => !sameTurnIdentity(frameBody(record), identity));
  if (mismatched.length > 0)
    return { kind: "conflict", reason: "turn_identity_mismatch", records: mismatched };
  const terminal = wireTerminal(wire, { ...identity, requireWireTerminal: true });
  if (terminal?.kind === "completed" && terminal.results.length > 1)
    return { kind: "conflict", reason: "turn_completed_duplicate", records: terminal.results };
  return terminal;
}

// 调用方选择当前候选；从真实采纳链绑定目标后等维护结算，不凭日志单独签来源或语义成功。
export async function waitAdoptionMaintenance({
  driver, turnResult, identity, artifact, since, deadline, label, readRecords, now = Date.now,
}) {
  const pending = list(turnResult?.adoption_state?.pending).filter((entry) => entry?.artifact_id === artifact?.artifact_id);
  assert(sameTurnIdentity(turnResult, identity) && pending.length === 1 &&
    ["prose_fragment", "prose_formatting_plan"].includes(artifact?.artifact_type),
    "maintenance_source_not_selected:" + label);
  assert.deepEqual(pending[0], artifact, "maintenance_source_not_selected:" + label);
  const action = selectPendingAction(turnResult, { artifactId: artifact.artifact_id, actionType: "accept" });
  const wire = driver.transport();
  const sent = actionFrame(wire, { topic: identity.topic, since, action });
  actionAck(wire, sent, { actionStatus: "accepted" });
  const receipt = frameBody(actionResult(wire, {
    topic: identity.topic, since: sent.at, action, actionStatus: "accepted",
  }));
  const projection = receipt.persistence?.reading_projection;
  if (!projection || !nonBlank(projection.chapter_id) ||
      artifact.target_chapter_ref !== "chapter:" + projection.chapter_id ||
      receipt.persistence?.persisted !== true || !nonBlank(projection.source_revision_ref)) {
    throw new Error("maintenance_projection_not_bound:" + label);
  }
  return driver.runStep("maintenance", "summary_ledger:" + label, () => {
    const remaining = deadline - now();
    if (!Number.isFinite(remaining) || remaining <= 0) throw new Error("maintenance_turn_budget_exhausted:" + label);
    return driver.pollWire(() => adoptionMaintenanceOutcome(readRecords(), {
      workId: identity.workId, chapterId: projection.chapter_id,
      since: sent.at, until: new Date(Math.min(now(), deadline)).toISOString(),
    }), remaining, "summary_ledger:" + label);
  });
}

function assertSentIdentity(sent, config, label) {
  assert.equal(frameEvent(sent), "user_message", `${label}: 发送帧不是 user_message`);
  const body = frameBody(sent);
  assert.equal(body?.work_id, config.target?.work_id, `${label}: user_message 错 work`);
  assert.equal(body?.session_id, config.target?.session_id, `${label}: user_message 错 session`);
  assert(nonBlank(body?.turn_id), `${label}: user_message 缺 turn_id`);
  assert(nonBlank(frameOf(sent)?.[2]), `${label}: user_message 缺 owning topic`);
}

async function sendMessage(harness, text, label, config) {
  const sent = await harness.runStep("input", label, () => harness.rawTypeAndSend(text, "b71"));
  assertSentIdentity(sent, config, label);
  const turnId = String(frameBody(sent).turn_id);
  const ack = await harness.runStep("ack", `${label}_ack`, () =>
    harness.pollWire((wire) => harness.ackFor(wire, sent), config.budget?.input_timeout_ms ?? 30_000, `b71:${label}:ack`),
  );
  const runId = String(frameBody(ack)?.response?.run_id ?? "");
  if (!runId) throw new Error(`${label}: ACK 缺 run_id`);
  return { sent, topic: frameOf(sent)[2], turnId, ack, runId };
}

async function awaitCompleted(harness, identity, label, timeoutMs = 240_000) {
  return harness.runStep("turn", `${label}_completed`, () =>
    harness.pollWire(
      (wire) => {
        const outcome = turnOutcome(wire, identity);
        if (!outcome) return null;
        if (outcome.kind === "completed") return outcome.record;
        throw new Error(`pending_turn_${outcome.kind}:${outcome.status ?? outcome.reason}:${label}`);
      },
      timeoutMs,
      `b71:${label}:completed`,
    ),
  );
}

async function awaitVisible(harness, values, label, timeoutMs = 45_000) {
  return harness.runStep("maintenance", `${label}_visible`, () =>
    harness.pollAx(
      (text) => values.filter(nonBlank).every((value) => text.includes(value)),
      timeoutMs,
      `b71:${label}`,
    ),
  );
}

function itemOf(artifact, label) {
  const items = list(artifact?.payload?.items);
  assert.equal(items.length, 1, `${label}: item 必须恰好一条，实测 ${items.length}`);
  return items[0];
}

function pendingArtifact(turnResult, label) {
  const pending = list(turnResult?.adoption_state?.pending);
  assert.equal(pending.length, 1, `${label}: 待采纳候选必须恰好一条，实测 ${pending.length}`);
  return pending[0];
}

const SCROLL_UNSUPPORTED = new Set(["axscrolltovisible_failed", "ax_action_unsupported"]);

export function isScrollUnsupported(error) {
  return SCROLL_UNSUPPORTED.has(error?.reason);
}

export async function revealItem(harness, itemTitle, itemBody) {
  const nodes = harness.dumpNodes();
  const item = locatePendingItem(nodes, { itemTitle, itemBody });
  if (item.ok) {
    try {
      harness.ensureInput().scrollTo(item.scope.path);
      await sleep(300);
    } catch (error) {
      // 只容忍产品明确返回的“不支持滚动”；目标缺失/权限/归属错误必须上抛。
      if (!isScrollUnsupported(error)) throw error;
    }
  }
}

// 只观察未采纳候选：入口与所属动作分屏采集，不点击保存。
export async function capturePendingItemViews(harness, {
  itemTitle, itemBody, artifact, knownArtifacts, message, baselineAuthorCount, prefix, buttonLabel,
}) {
  if (!nonBlank(message) || !Number.isInteger(baselineAuthorCount) || baselineAuthorCount < 0) {
    throw new Error("pending_view_author_context_missing");
  }
  const optionsFor = (nodes) => ({ itemTitle, itemBody, artifact, knownArtifacts,
    authorBoundary: authorBoundary(nodes, message, baselineAuthorCount) });
  await harness.pollAx((_text, nodes) => {
    const located = locatePendingItem(nodes, optionsFor(nodes));
    if (located.ok) return true;
    if (located.reason !== "item_missing") throw new Error(`pending_view_target:${located.reason}:entry`);
    return false;
  }, 10_000, `${prefix}:item_rendered`);
  await revealItem(harness, itemTitle, itemBody);
  const views = [];
  for (const kind of ["entry", "action"]) {
    const nodes = harness.dumpNodes();
    const located = kind === "entry"
      ? locatePendingItem(nodes, optionsFor(nodes))
      : locateScopedButton(nodes, { ...optionsFor(nodes), label: buttonLabel });
    if (!located.ok) throw new Error(`pending_view_target:${located.reason}:${kind}`);
    const target = kind === "entry"
      ? nodes.find((node) => node.path?.startsWith(located.scope.path + "/") && textOf(node) === itemTitle)
      : located.button;
    if (!target) throw new Error(`pending_view_target_missing:${kind}`);
    try { harness.ensureInput().scrollTo(target.path); }
    catch (error) { if (!isScrollUnsupported(error)) throw error; }
    await sleep(300);
    const capture = `${prefix}-${kind}`;
    views.push({ capture, nodes: harness.capture(capture, { allowFullScreenFallback: false }) });
  }
  return views;
}

// 离屏不等于缺失：唯一归属按钮只用于滚动，实际点击必须重新定位且可见。
async function revealOwnedButton(harness, locate) {
  const located = locate();
  if (located.reason !== "action_not_visible" || !located.scroll_target?.path) return located;
  try {
    harness.ensureInput().scrollTo(located.scroll_target.path);
    await sleep(300);
  } catch (error) {
    if (!isScrollUnsupported(error)) throw error;
  }
  return locate();
}

async function clickScopedAction(harness, {
  itemTitle, itemBody, artifact, knownArtifacts, message, baselineAuthorCount, label, step,
}) {
  const locate = () => {
    const nodes = harness.dumpNodes();
    return locateScopedButton(nodes, { itemTitle, itemBody, artifact, knownArtifacts, label,
      authorBoundary: authorBoundary(nodes, message, baselineAuthorCount) });
  };
  let located = await revealOwnedButton(harness, locate);
  if (!located.ok) {
    await revealItem(harness, itemTitle, itemBody);
    located = await revealOwnedButton(harness, locate);
  }
  if (!located.ok) {
    throw new Error(`pending_action_target:${located.reason}:${step}:${label}`);
  }
  harness.log.push({
    op: "pending_action_target",
    at: harness.nowIso(),
    step,
    item_title: itemTitle,
    item_body_length: itemBody.length,
    label,
    button: { path: located.button.path, title: located.button.title, frame: located.button.frame ?? null },
    scope_path: located.scope_path,
  });
  return harness.runStep("input", step, () => harness.safeClick(located.button, step));
}

async function awaitActionFrame(harness, identity) {
  return harness.runStep("ack", `${identity.step}_frame`, () =>
    harness.pollWire(
      (wire) => {
        try {
          return actionFrame(wire, identity);
        } catch (error) {
          if (isPendingWaitMiss(error)) return null;
          throw error;
        }
      },
      20_000,
      `b71:${identity.step}:frame`,
    ),
  );
}

async function awaitActionAck(harness, frame, actionStatus, label) {
  return harness.runStep("ack", label, () =>
    harness.pollWire((wire) => {
      try {
        actionAck(wire, frame, { actionStatus });
        return true;
      } catch (error) {
        if (isPendingWaitMiss(error)) return null;
        throw error;
      }
    }, 20_000, `b71:${label}`),
  );
}

async function awaitActionResult(harness, identity, label) {
  return harness.runStep("ack", label, () =>
    harness.pollWire((wire) => {
      try {
        actionResult(wire, identity);
        return true;
      } catch (error) {
        if (isPendingWaitMiss(error)) return null;
        throw error;
      }
    }, 20_000, `b71:${label}`),
  );
}

async function awaitActionTurn(harness, identity, label) {
  return harness.runStep("turn", label, () =>
    harness.pollWire((wire) => {
      try {
        return actionTurnResult(wire, identity);
      } catch (error) {
        if (isPendingWaitMiss(error)) return null;
        throw error;
      }
    }, 30_000, `b71:${label}`),
  );
}

async function openRevisionWhy(harness, {
  itemTitle, itemBody, artifact, knownArtifacts, message, baselineAuthorCount,
}) {
  const located = await revealOwnedButton(harness, () => {
    const nodes = harness.dumpNodes();
    return locateWhyButton(nodes, { itemTitle, itemBody, artifact, knownArtifacts,
      authorBoundary: authorBoundary(nodes, message, baselineAuthorCount) });
  });
  if (!located.ok) throw new Error(`pending_why_target:${located.reason}`);
  await harness.runStep("maintenance", "open_why", () => harness.safeClick(located.button, "b71:why"));
  return harness.runStep("maintenance", "why_visible", () =>
    harness.pollAx(
      (text) => text.includes("参考来源") && text.includes("不会重新调用模型"),
      30_000,
      "b71:why",
    ),
  );
}


async function openActionWhy(harness, acceptTurn, { message, baselineAuthorCount }) {
  const body = frameBody(acceptTurn);
  const locate = nodes => locateActionWhyButton(nodes, { assistantText: body?.assistant_message?.text,
    authorBoundary: authorBoundary(nodes, message, baselineAuthorCount) });
  const rendered = await harness.runStep("maintenance", "accept_why_target", () =>
    harness.pollAx((_text, nodes) => locate(nodes).ok, 30_000, "b71:accept-why-target"));
  const located = locate(rendered.nodes);
  await harness.runStep("maintenance", "open_accept_why", () => harness.safeClick(located.button, "b71:accept-why"));
  const why = await harness.runStep("maintenance", "accept_why_visible", () =>
    harness.pollAx(text => text.includes("参考来源") && text.includes("不会重新调用模型"), 30_000, "b71:accept-why"));
  await harness.runStep("maintenance", "accept_why_replay", () => harness.pollWire(wire => {
    const replay = replayCapture(wire, { workId: body.work_id, sessionId: body.session_id,
      turnId: body.turn_id, from: acceptTurn.at });
    if (replay.ok) return replay;
    if (replay.reason === "capture_missing") return null;
    throw new Error("pending_accept_why_replay:" + replay.reason);
  }, 30_000, "b71:accept-why-replay"));
  return why;
}

async function closeWhy(harness) {
  await harness.runStep("maintenance", "close_why", async () => {
    harness.ensureInput().key("escape", { focusRequired: false });
    return harness.pollAx((text) => !text.includes("不会重新调用模型"), 15_000, "b71:why-closed");
  });
}

function assertResolvedNotActionable(harness, knownArtifacts, resolved) {
  const nodes = harness.dumpNodes();
  for (const item of resolved) {
    for (const label of [item.accept, item.discard]) {
      const located = locateScopedButton(nodes, {
        itemTitle: item.itemTitle,
        itemBody: item.itemBody,
        label,
        artifact: item.artifact,
        knownArtifacts,
        authorBoundary: authorBoundary(nodes, item.message, item.baselineAuthorCount),
      });
      if (located.ok) throw new Error(`pending_restore_actionable:${item.itemTitle}:${label}`);
    }
  }
}

async function restorePhase(harness, config, {
  knownArtifacts, sourceItem, revisionItem, sourceArtifact, revisionArtifact, sourceBody, revisionBody,
  sourceText, sourceBaselineAuthorCount, revisionText, revisionBaselineAuthorCount,
}) {
  await harness.runStep("restore", "close_app_and_relaunch", () => harness.rawCloseAppAndRelaunch());
  await harness.runStep("maintenance", "workbench_ready_restored", () =>
    harness.rawWaitWorkbenchSettled("b71:pending:restored"),
  );
  const selected = await harness.runStep("maintenance", "work_selected_restored", () =>
    harness.rawTrySelectWork(config.target.work_title, "b71:pending:restored"),
  );
  if (!selected) throw new Error(`pending_restore_work_not_selected:${config.target.work_title}`);
  await awaitVisible(harness, [revisionItem.body], "accepted_visible_after_restore");
  assertResolvedNotActionable(harness, knownArtifacts, [
    {
      itemTitle: sourceItem.title,
      itemBody: sourceItem.body,
      artifact: sourceArtifact, message: sourceText, baselineAuthorCount: sourceBaselineAuthorCount,
      accept: actionLabelsFor(sourceArtifact, sourceBody).accept,
      discard: actionLabelsFor(sourceArtifact, sourceBody).discard,
    },
    {
      itemTitle: revisionItem.title,
      itemBody: revisionItem.body,
      artifact: revisionArtifact, message: revisionText, baselineAuthorCount: revisionBaselineAuthorCount,
      accept: actionLabelsFor(revisionArtifact, revisionBody).accept,
      discard: actionLabelsFor(revisionArtifact, revisionBody).discard,
    },
  ]);
  harness.capture("after-restore");
  return { resolved_non_actionable: true, revision_body_visible: true };
}

async function followupPhase(harness, config, followupText) {
  await harness.runStep("maintenance", "input_ready_restored", () =>
    harness.rawWaitInputReady("b71:pending:restored"),
  );
  const baselineAuthorCount = countAxAuthorMessages(harness.dumpNodes(), followupText);
  const followup = await sendMessage(harness, followupText, "followup", config);
  const followupResult = await awaitCompleted(harness, {
    topic: followup.topic,
    since: followup.sent.at,
    runId: followup.runId,
    turnId: followup.turnId,
    workId: config.target.work_id,
    sessionId: config.target.session_id,
  }, "followup", config.budget?.turn_timeout_ms);
  const replyText = String(frameBody(followupResult)?.assistant_message?.text ?? "");
  if (!replyText) throw new Error("followup assistant reply missing");
  await harness.runStep("maintenance", "followup_reply_visible", () =>
    harness.pollAx(
      (_text, nodes) => r05ReplyMatch({
        reply: replyText, nodes, message: followupText, baselineAuthorCount,
      }).ok,
      45_000,
      "b71:followup_reply",
    ),
  );
  harness.capture("final");
  return { followup, followupResult, replyText };
}

// 已冻结且真实交付的候选恢复后只进行一次原生作者采纳；不重新发送创作输入。
export async function driveRestoredPending(harness, restored, { capture }) {
  const { plan, turn, artifact, action, message, topic } = restored;
  const item = itemOf(artifact, "restored pending");
  const labels = actionLabelsFor(artifact, turn);
  const options = { itemTitle: item.title, itemBody: item.body, artifact,
    knownArtifacts: [artifact], message, baselineAuthorCount: 0 };
  await awaitVisible(harness, [item.title, item.body], "restored_pending");
  await revealItem(harness, item.title, item.body);
  harness.capture("restored-pending");
  capture("restored-before-why");
  await openRevisionWhy(harness, options);
  await harness.runStep("maintenance", "restored_why_counts", () =>
    harness.pollAx(text => text.includes(`该运行已记录累计调用模型 ${plan.expected.run_provider_calls} 次。`) &&
      text.includes(`生成此结果的步骤实际调用模型 ${plan.expected.step_provider_calls} 次。`),
    30_000, "restored:why_counts"));
  harness.capture("restored-why");
  await closeWhy(harness);
  capture("restored-after-why");
  const since = harness.nowIso();
  await clickScopedAction(harness, { ...options, label: labels.accept, step: "accept_restored" });
  const identity = { topic, since, action, step: "restored_accept" };
  const sent = await awaitActionFrame(harness, identity);
  await awaitActionAck(harness, sent, "accepted", "restored_accept_ack");
  await awaitActionResult(harness, { ...identity, actionStatus: "accepted" }, "restored_accept_result");
  await awaitActionTurn(harness, { topic, since: sent.at, parentTurnRef: turn.turn_id }, "restored_accept_turn");
  await awaitVisible(harness, [item.title, item.body], "restored_accepted");
  await harness.runStep("maintenance", "restored_resolved", () => harness.pollAx((_text, nodes) => {
    const opts = { ...options, authorBoundary: authorBoundary(nodes, message, 0) };
    if (!locatePendingItem(nodes, opts).ok) return false;
    return [labels.accept, labels.discard].every(label => {
      const located = locateScopedButton(nodes, { ...opts, label });
      return !located.ok && ["action_missing", "action_disabled"].includes(located.reason);
    });
  }, 20_000, "restored:resolved"));
  harness.capture("restored-accepted");
  capture("restored-after-accept");
  harness.writeDriverLog("native-b71-driver-log.json", {
    slice_id: "b71-first-consumer", provider: harness.provider, resolved_non_actionable: true,
  });
  harness.writeUiComplete("b71-first-consumer");
}

// AU09/R08: one existing role's state event, through the same real pending/adoption path.
export async function driveCharacterEvolution(harness, config, { capture }) {
  const message = config.message;
  const baselineAuthorCount = countAxAuthorMessages(harness.dumpNodes(), message);
  const source = await sendMessage(harness, message, "evolution", config);
  const result = await awaitCompleted(harness, {
    topic: source.topic, since: source.sent.at, runId: source.runId, turnId: source.turnId,
    workId: config.target.work_id, sessionId: config.target.session_id,
  }, "evolution");
  const turn = frameBody(result);
  const artifact = pendingArtifact(turn, "evolution");
  const item = itemOf(artifact, "evolution");
  assert.equal(artifact.artifact_type, "character_evolution_seed");
  assert.equal(item.memory_subtype, "CURRENT_STATE");
  await awaitVisible(harness, ["角色演化记忆草稿", item.title, item.body], "evolution_candidate");
  harness.capture("after-source");
  capture("after-source");

  const options = { itemTitle: item.title, itemBody: item.body, artifact, knownArtifacts: [artifact],
    message, baselineAuthorCount };
  await openRevisionWhy(harness, options);
  harness.capture("why");
  await closeWhy(harness);
  capture("after-why");

  const action = selectPendingAction(turn, { artifactId: artifact.artifact_id, actionType: "accept" });
  const labels = actionLabelsFor(artifact, turn);
  const since = harness.nowIso();
  await clickScopedAction(harness, { ...options, label: labels.accept, step: "accept_evolution" });
  const identity = { topic: source.topic, since, action, step: "evolution_accept" };
  const sent = await awaitActionFrame(harness, identity);
  await awaitActionAck(harness, sent, "accepted", "evolution_accept_ack");
  await awaitActionResult(harness, { ...identity, actionStatus: "accepted" }, "evolution_accept_result");
  await awaitActionTurn(harness, { topic: source.topic, since: sent.at, parentTurnRef: turn.turn_id },
    "evolution_accept_turn");
  await awaitVisible(harness, [item.title, item.body], "evolution_accepted");
  harness.capture("final");
  capture("final");
  harness.writeDriverLog("native-b71-driver-log.json", {
    slice_id: config.slice_id, provider: harness.provider, run_id: source.runId,
    parent_turn_id: source.turnId, turn_id: turn.turn_id, artifact_id: artifact.artifact_id,
  });
  harness.writeUiComplete(config.slice_id);
}

export async function drivePending(harness, config, { capture }) {
  const sourceText = config.message;
  const revisionText = config.revision_message;
  const followupText = config.followup_message;
  assert.equal(sourceText, pendingSourceMessage(config.nonce), "pending 源输入必须携带本批 nonce 原文");
  assert.equal(revisionText, PENDING_REVISION_MESSAGE, "pending 修订输入与冻结原文不符");
  assert.equal(followupText, PENDING_FOLLOWUP_MESSAGE, "pending followup 与冻结原文不符");
  assert(["slice_verify", "streaming_slice_verify", "splash"].includes(harness.provider), "pending provider 未注册");
  if (config.provider !== undefined) assert.equal(config.provider, harness.provider, "pending provider 与配置不符");
  if (harness.provider === "splash") {
    assert.equal(config.provider, "splash", "pending provider 缺冻结来源");
    assert.deepEqual(config.budget, authorVisibleScenarioSpec("b87-r08-pending").budget, "pending 预算与冻结场景不符");
  }

  await harness.runStep("maintenance", "input_ready", () => harness.rawWaitInputReady("b71:pending"));

  const sourceBaselineAuthorCount = countAxAuthorMessages(harness.dumpNodes(), sourceText);
  const source = await sendMessage(harness, sourceText, "source", config);
  const sourceResult = await awaitCompleted(harness, {
    topic: source.topic,
    since: source.sent.at,
    runId: source.runId,
    turnId: source.turnId,
    workId: config.target.work_id,
    sessionId: config.target.session_id,
  }, "source", config.budget?.turn_timeout_ms);
  const sourceBody = frameBody(sourceResult);
  const sourceArtifact = pendingArtifact(sourceBody, "source");
  const sourceItem = itemOf(sourceArtifact, "source");
  await awaitVisible(harness, [sourceItem.title, sourceItem.body], "source_candidate");
  harness.capture("after-source");
  capture("after-source");

  const revisionBaselineAuthorCount = countAxAuthorMessages(harness.dumpNodes(), revisionText);
  const revision = await sendMessage(harness, revisionText, "revision", config);
  const revisionResult = await awaitCompleted(harness, {
    topic: revision.topic,
    since: revision.sent.at,
    runId: revision.runId,
    turnId: revision.turnId,
    workId: config.target.work_id,
    sessionId: config.target.session_id,
  }, "revision", config.budget?.turn_timeout_ms);
  const revisionBody = frameBody(revisionResult);
  const revisionArtifact = pendingArtifact(revisionBody, "revision");
  const revisionItem = itemOf(revisionArtifact, "revision");
  const knownArtifacts = [
    ...list(sourceBody.adoption_state?.pending),
    ...list(revisionBody.adoption_state?.pending),
  ];
  await awaitVisible(
    harness,
    [sourceItem.title, sourceItem.body, revisionItem.title, revisionItem.body],
    "both_candidates",
  );
  harness.capture("after-revision");
  capture("after-revision");
  capture("before-why");
  const why = await openRevisionWhy(harness, {
    itemTitle: revisionItem.title, itemBody: revisionItem.body, artifact: revisionArtifact, knownArtifacts,
    message: revisionText, baselineAuthorCount: revisionBaselineAuthorCount,
  });
  harness.capture("why");
  capture("after-why");
  await closeWhy(harness);

  const acceptAction = selectPendingAction(revisionBody, {
    artifactId: revisionArtifact.artifact_id,
    actionType: "accept",
  });
  const acceptLabels = actionLabelsFor(revisionArtifact, revisionBody);
  await clickScopedAction(harness, {
    itemTitle: revisionItem.title,
    itemBody: revisionItem.body,
    label: acceptLabels.accept,
    step: "accept_revision",
    artifact: revisionArtifact, knownArtifacts,
    message: revisionText, baselineAuthorCount: revisionBaselineAuthorCount,
  });
  const acceptIdentity = {
    topic: source.topic,
    since: revisionResult.at,
    action: acceptAction,
    step: "accept",
  };
  const acceptFrame = await awaitActionFrame(harness, acceptIdentity);
  await awaitActionAck(harness, acceptFrame, "accepted", "accept_ack");
  await awaitActionResult(harness, { ...acceptIdentity, actionStatus: "accepted" }, "accept_action_result");
  const acceptTurn = await awaitActionTurn(
    harness,
    { topic: source.topic, since: acceptFrame.at, parentTurnRef: revisionBody.turn_id },
    "accept_turn_result",
  );
  await awaitVisible(
    harness,
    [sourceItem.title, sourceItem.body, revisionItem.body, actionLabelsFor(sourceArtifact, sourceBody).discard],
    "original_still_pending",
  );
  harness.capture("after-accept");
  capture("after-accept");
  harness.capture("before-accept-why");
  capture("before-accept-why");
  const acceptWhy = await openActionWhy(harness, acceptTurn, {
    message: revisionText, baselineAuthorCount: revisionBaselineAuthorCount,
  });
  harness.capture("accept-why");
  await closeWhy(harness);
  harness.capture("after-accept-why");
  capture("after-accept-why");

  const discardAction = selectPendingAction(sourceBody, {
    artifactId: sourceArtifact.artifact_id,
    actionType: "discard",
  });
  const discardLabels = actionLabelsFor(sourceArtifact, sourceBody);
  await clickScopedAction(harness, {
    itemTitle: sourceItem.title,
    itemBody: sourceItem.body,
    label: discardLabels.discard,
    step: "discard_original",
    artifact: sourceArtifact, knownArtifacts,
    message: sourceText, baselineAuthorCount: sourceBaselineAuthorCount,
  });
  const confirmation = await harness.tryPollAx(
    (text) => text.includes("放弃这份候选？") && text.includes("确认放弃"),
    4_000,
  );
  if (confirmation) {
    const confirm = harness.findButton(confirmation.nodes, "确认放弃");
    if (!confirm) throw new Error("discard_confirmation_button_missing");
    await harness.runStep("input", "discard_confirm", () => harness.safeClick(confirm, "discard-confirm"));
  }
  const discardIdentity = {
    topic: source.topic,
    since: acceptFrame.at,
    action: discardAction,
    step: "discard",
  };
  const discardFrame = await awaitActionFrame(harness, discardIdentity);
  await awaitActionAck(harness, discardFrame, "discarded", "discard_ack");
  await awaitActionResult(harness, { ...discardIdentity, actionStatus: "discarded" }, "discard_action_result");
  await awaitActionTurn(
    harness,
    { topic: source.topic, since: discardFrame.at, parentTurnRef: sourceBody.turn_id },
    "discard_turn_result",
  );
  await awaitVisible(harness, [revisionItem.body], "accepted_content_after_discard");
  harness.capture("after-discard");
  capture("after-discard");

  const restoreFacts = await restorePhase(harness, config, {
    knownArtifacts,
    sourceText, sourceBaselineAuthorCount, revisionText, revisionBaselineAuthorCount,
    sourceItem,
    revisionItem,
    sourceArtifact,
    revisionArtifact,
    sourceBody,
    revisionBody,
  });
  capture("after-restore");

  const { followup, followupResult, replyText } = await followupPhase(harness, config, followupText);
  capture("final");

  harness.writeDriverLog("native-b71-driver-log.json", {
    slice_id: config.slice_id,
    provider: harness.provider,
    ...(harness.provider === "splash" ? { model: config.preregistration?.model,
      budget: config.budget, runtime_profile: config.runtime?.profile } : {}),
    source_turn_id: source.turnId,
    source_run_id: source.runId,
    source_artifact_id: sourceArtifact.artifact_id,
    revision_turn_id: revisionBody.turn_id,
    revision_run_id: revision.runId,
    revision_artifact_id: revisionArtifact.artifact_id,
    accept_action_id: acceptAction.action_id,
    accept_turn_id: frameBody(acceptTurn).turn_id,
    accept_why_text: acceptWhy.text,
    discard_action_id: discardAction.action_id,
    followup_turn_id: followup.turnId,
    followup_run_id: followup.runId,
    why_text: why.text,
    assistant_text: replyText,
    restore: restoreFacts,
  });
  harness.writeUiComplete(config.slice_id);
  console.log(
    `B71 pending 原生驱动完成: source=${source.runId} revision=${revision.runId} followup=${followup.runId}`,
  );
}

async function openArchiveOutline(harness, chapterTitle) {
  const opened = await harness.runStep("maintenance", "open_archive", async () => {
    const nodes = await harness.pollAx(
      (_text, current) =>
        current.some(
          (node) =>
            node.role === "AXButton" && (node.title === "打开档案" || node.value === "打开档案"),
        ),
      30_000,
      "b71:archive-entry",
    );
    const entry = nodes.nodes.find(
      (node) => node.role === "AXButton" && (node.title === "打开档案" || node.value === "打开档案"),
    );
    await harness.safeClick(entry, "b71:open-archive");
    return nodes;
  });
  void opened;
  const tabbed = await harness.runStep("maintenance", "archive_outline_tab", async () => {
    const nodes = await harness.pollAx(
      (_text, current) =>
        current.some(
          (node) =>
            node.role === "AXRadioButton" &&
            (node.title === "大纲与结构" || node.value === "大纲与结构"),
        ),
      30_000,
      "b71:archive-outline-tab",
    );
    const tab = nodes.nodes.find(
      (node) =>
        node.role === "AXRadioButton" &&
        (node.title === "大纲与结构" || node.value === "大纲与结构"),
    );
    await harness.safeClick(tab, "b71:archive-outline");
    return nodes;
  });
  void tabbed;
  const target = await harness.runStep("maintenance", "chapter_row_target", () =>
    harness.pollAx(
      (_text, nodes) => Boolean(chapterDraftTarget(nodes, chapterTitle)),
      45_000,
      "b71:chapter-row",
    ),
  );
  const button = chapterDraftTarget(target.nodes, chapterTitle);
  if (!button) throw new Error("chapter_draft_button_missing");
  harness.log.push({
    op: "chapter_draft_target",
    at: harness.nowIso(),
    chapter_title: chapterTitle,
    button: { path: button.path, title: button.title, frame: button.frame ?? null },
  });
  return button;
}

export async function prepareChapterDraft(harness, chapterTitle) {
  const button = await openArchiveOutline(harness, chapterTitle);
  const countAuthorMessages = () =>
    harness.transport().filter(
      (record) => record.direction === "sent" && frameEvent(record) === "user_message",
    ).length;
  const beforePrepare = countAuthorMessages();
  return harness.runStep("input", "prepare_chapter_goal", async () => {
    await harness.safeClick(button, "b71:chapter-draft");
    const result = await harness.pollAx(
      (text, nodes) =>
        text.includes("目标章节：") &&
        text.includes(chapterTitle) &&
        Boolean(harness.findComposer(nodes)?.value) &&
        Boolean(harness.findButton(nodes, "开始新讨论")),
      30_000,
      "b71:prepared-chapter-goal",
    );
    await harness.capture("01b-chapter-goal-draft");
    if (countAuthorMessages() !== beforePrepare) {
      throw new Error("chapter_selection_sent_before_author_confirmation");
    }
    return result;
  });
}
