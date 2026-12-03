// B71 原生外部驱动：真实窗口中请求全章核对，不写验收结论、不执行作品写入。
import fs from "node:fs";
import path from "node:path";
import { readJson, textOf } from "./lib/native_ui/driver.mjs";
import {
  NativeScenarioHarness,
  ROOT,
  ensureWorkSelected,
  frameBody,
  frameEvent,
  runEvidenceMode,
} from "./lib/native_ui/scenario_driver.mjs";
import { broadcastFrames, frameOf, requestIdentity, requestReplies } from "./lib/native_ui/scenario_evidence.mjs";
import {
  actionResultFor,
  authorActionAck,
  isSourceGenerationMessage,
  revisionActionFrame,
} from "./lib/native_ui/authoring_revision_evidence.mjs";
import { prepareChapterDraft, driveCharacterEvolution, drivePending, driveRestoredPending } from "./lib/native_ui/authoring_pending_driver.mjs";
import { restoredPendingInput, captureRestoredPending } from "./lib/native_ui/authoring_pending_run_evidence.mjs";
import { wireTerminal } from "./lib/native_ui/live_run_wait.mjs";
import { COMPLETE_PLAN_MESSAGE, STEER_PLAN_MESSAGE, STOP_WORLD_MESSAGE, OWNER_LOSS_MESSAGE } from "./lib/native_ui/authoring_planning_evidence.mjs";
import { BACKEND_RESTART_LABEL, requestBackendRestart } from "./native_ui_wait.mjs";
import { resumeCapture } from "./lib/native_ui/native_http_evidence.mjs";

const dir = path.resolve(process.argv[2] ?? "");
if (!dir) {
  console.error("usage: node scripts/native_b71_drive.mjs <batch-run-dir>");
  process.exit(64);
}

const evidence = path.join(ROOT, "scripts/native_b71_evidence.mjs");
const harness = new NativeScenarioHarness(dir);

async function run() {
  if (fs.existsSync(path.join(dir, "restored-pending.json"))) {
    const restored = restoredPendingInput(dir);
    await harness.runStep("maintenance", "launch_restored_app", () => harness.rawLaunchApp());
    await harness.runStep("maintenance", "restored_workbench_ready", () => harness.rawWaitWorkbenchSettled("b71:restored"));
    await ensureWorkSelected(harness, restored.plan.target.work_title, "b71:restored");
    return driveRestoredPending(harness, restored, { capture: name => captureRestoredPending(dir, name) });
  }

  runEvidenceMode(evidence, "prepare", dir);
  const config = readJson(path.join(dir, "native-b71-config.json"));
  await harness.runStep("maintenance", "launch_app", () => harness.rawLaunchApp());
  await harness.runStep("maintenance", "workbench_ready", () =>
    harness.rawWaitWorkbenchSettled("b71"),
  );
  await ensureWorkSelected(harness, config.target.work_title, "b71");
  harness.capture("01-workbench");
  // start 快照由公共 run 在作品选定后、首轮业务动作前唯一负责；各 journey 只消费该基线。
  runEvidenceMode(evidence, "capture", dir, ["start"]);

  await harness.runStep("maintenance", "input_ready", () => harness.rawWaitInputReady("b71"));
  // B71 R2 后续 checkpoint：确定性流式替身（显式注入）经真实 OpenAI-compatible
  // SSE 发送写作正文；独立 journey 在 run 生成过程中从真实窗口 AX 采样
  // 「正文生成中」预览，再等待真实 turn_result（不读产品内部状态）。
  if (harness.provider === "streaming_slice_verify") return await driveStreamPreview(config);

  if (config.journey === "character-evolution") return driveCharacterEvolution(harness, config, {
    capture: checkpoint => runEvidenceMode(evidence, "capture", dir, [checkpoint]),
  });

  const journey = { continuation: driveContinuation, "character-design": driveCharacterDesign, planning: drivePlanning, revision: driveRevision, pending: drivePendingJourney }[config.journey];
  if (journey) return await journey(config);

  const sent = await harness.runStep("input", "whole_chapter_review", () =>
    harness.rawTypeAndSend(config.message, "b71"),
  );
  const turnId = String(frameBody(sent)?.turn_id ?? "");
  if (!turnId) throw new Error("user_message_without_turn_id");

  const ack = await harness.runStep("ack", "user_message_ack", () =>
    harness.pollWire((wire) => harness.ackFor(wire, sent), 25_000, "b71:ack"),
  );

  const result = await pollRecoveredResult(completionIdentity(sent, frameBody(ack)?.response?.run_id),
    { timeoutMs: 90_000, label: "full_chapter_reply" });

  await harness.runStep("maintenance", "reply_visible", () =>
    harness.pollAx((text) => text.includes("井底浮现第七枚手印"), 45_000, "b71:reply"),
  );
  harness.capture("02-final");
  runEvidenceMode(evidence, "capture", dir, ["final"]);
  harness.writeDriverLog("native-b71-driver-log.json", {
    slice_id: config.slice_id,
    provider: harness.provider,
    turn_id: turnId,
    assistant_text: String(frameBody(result)?.assistant_message?.text ?? ""),
  });
  harness.writeUiComplete(config.slice_id);
  console.log(`B71 原生驱动完成: turn=${turnId} screenshots=${harness.screenshots.length}`);
}

function completionIdentity(sent, runId, turnId = frameBody(sent)?.turn_id) {
  return { turnId, runId, topic: frameOf(sent)?.[2], since: sent.at,
    workId: frameBody(sent)?.work_id, sessionId: frameBody(sent)?.session_id };
}

async function sendRun(config, runMode = "bounded") {
  await harness.runStep("maintenance", "new_run_input_ready", () => harness.rawWaitInputReady("b71:new-run"));
  const modeLabel = runMode === "durable" ? "已选可恢复运行" : "可恢复运行";
  const modeControl = (nodes, label, pressed) => nodes.find(node =>
    node.role === "AXCheckBox" && node.title === label && String(node.value) === String(pressed ? 1 : 0));
  const choice = await harness.runStep("input", "choose_run_recovery_policy", async () => {
    const before = await harness.pollAx((_text, nodes) => Boolean(modeControl(nodes, "可恢复运行", false)), 15_000, "b71:default-bounded");
    const startedAt = harness.nowIso();
    if (runMode === "durable") {
      const button = modeControl(before.nodes, "可恢复运行", false);
      harness.safeClick(button, "b71:select-durable");
    }
    await harness.pollAx((_text, nodes) => Boolean(modeControl(nodes, modeLabel, runMode === "durable")), 12_000, "b71:chosen-mode");
    const capture = `mode-${harness.screenshots.length}-${runMode}`;
    harness.capture(capture);
    if (harness.transport().some(row => row.direction === "sent" && row.at >= startedAt &&
      ["user_message","agent_command","author_action"].includes(frameEvent(row)))) {
      throw new Error("recovery_choice_must_not_submit");
    }
    return { startedAt, capture };
  });
  const sent = await harness.runStep("input", "prose_draft", () =>
    harness.rawTypeAndSend(config.message, "b71"),
  );
  const parentTurnId = String(frameBody(sent)?.turn_id ?? "");
  const ack = await harness.runStep("ack", "run_ack", () =>
    harness.pollWire((wire) => harness.ackFor(wire, sent), 25_000, "b71:ack"),
  );
  const response = frameBody(ack)?.response;
  const runId = String(response?.run_id ?? "");
  if (!parentTurnId || !runId || frameBody(sent)?.run_mode !== runMode ||
      response?.run_mode !== runMode) throw new Error("run_mode_identity_mismatch");
  harness.writeDriverLog(`run-mode-${parentTurnId}.json`, {
    message: config.message, turn_id: parentTurnId, mode: runMode, choice_at: choice.startedAt,
    mode_capture: choice.capture, sent_at: sent.at,
  });
  return { parentTurnId, runId, identity: completionIdentity(sent, runId) };
}

function pollWriterTimeout(runId) {
  return harness.runStep("turn", "writer_timeout", () =>
    harness.pollWire(
      runWirePredicate(runId, (wire) =>
        wire.find(
          (entry) =>
            entry.direction === "received" &&
            frameEvent(entry) === "agent_run_state" &&
            String(frameBody(entry)?.run_id ?? "") === runId &&
            frameBody(entry)?.status === "awaiting_author",
        ) ?? null),
      120_000,
      "b71:awaiting_author",
    ),
  );
}

async function retryTimedOutWriter(runId) {
  await pollWriterTimeout(runId);
  const awaiting = await harness.runStep("maintenance", "retry_visible", () =>
    harness.pollAx(
      (text) => text.includes("正文写作调用超时") && text.includes("先写第一场（500 字）"),
      30_000,
      "b71:retry",
    ),
  );
  harness.capture("02-awaiting");
  const retry = awaiting.nodes.find(
    (node) => node.role === "AXButton" && textOf(node) === "先写第一场（500 字）",
  );
  if (!retry) throw new Error("scoped_retry_button_missing");
  await harness.runStep("input", "scoped_retry", async () => harness.safeClick(retry, "scoped-retry"));
}

function pollRecoveredResult(identity, { timeoutMs = 120_000, label = "recovered_candidate" } = {}) {
  return harness.runStep("turn", label, () => harness.pollWire((wire) => {
    const terminal = wireTerminal(wire, { ...identity, requireWireTerminal: true, resultPosition: "last" });
    if (terminal?.kind === "failed") throw new Error("b71_run_failed:" + terminal.status);
    return terminal?.kind === "completed" ? terminal.record : null;
  }, timeoutMs, "b71:" + label));
}

function failedRunFrame(wire, runId, scope) {
  const frames = scope
    ? broadcastFrames(wire, {
        topic: scope.topic,
        at: scope.at,
        event: "agent_event",
        runRef: runId,
      })
    : wire.filter(
        (entry) =>
          entry.direction === "received" &&
          frameEvent(entry) === "agent_event" &&
          frameBody(entry)?.run_ref === runId,
      );
  return frames.find((entry) => frameBody(entry)?.event_type === "run_failed") ?? null;
}

function runWirePredicate(runId, predicate, scope = null) {
  return (wire) => {
    const failed = failedRunFrame(wire, runId, scope);
    if (failed) throw new Error(`b71_run_failed:${frameBody(failed).reason_codes?.join(",") ?? "unknown"}`);
    return predicate(wire);
  };
}

async function awaitRecoveredCandidate(identity) {
  const result = await pollRecoveredResult(identity);
  await harness.runStep("maintenance", "candidate_visible", () =>
    harness.pollAx(
      (text) => text.includes("正文草稿") && text.includes("保存为章节正文"),
      45_000,
      "b71:candidate",
    ),
  );
  return result;
}

function completeContinuation(config, parentTurnId, runId, result, finalCapture = "03-final") {
  if (finalCapture) harness.capture(finalCapture);
  runEvidenceMode(evidence, "capture", dir, ["final"]);
  harness.writeDriverLog("native-b71-driver-log.json", {
    slice_id: config.slice_id,
    provider: harness.provider,
    parent_turn_id: parentTurnId,
    turn_id: String(frameBody(result)?.turn_id ?? ""),
    run_id: runId,
    assistant_text: String(frameBody(result)?.assistant_message?.text ?? ""),
  });
  harness.writeUiComplete(config.slice_id);
  console.log(`B71 原生驱动完成: run=${runId} screenshots=${harness.screenshots.length}`);
}

async function drivePendingJourney(config) {
  return drivePending(harness, config, {
    capture: (checkpoint) => runEvidenceMode(evidence, "capture", dir, [checkpoint]),
  });
}

async function driveStreamPreview(config) {
  const sent = await harness.runStep("input", "prose_draft", () =>
    harness.rawTypeAndSend(config.message, "b71"),
  );
  const turnId = String(frameBody(sent)?.turn_id ?? "");
  if (!turnId) throw new Error("user_message_without_turn_id");

  const ack = await harness.runStep("ack", "bounded_run_ack", () =>
    harness.pollWire((wire) => harness.ackFor(wire, sent), 25_000, "b71:ack"),
  );

  // 生成中采样：预览容器文案只出现在真实流式正文渲染路径；正文片段断言确保
  // 渲染的是作品正文而非 JSON/协议字节/工具参数。
  await harness.runStep("turn", "prose_stream_visible", () =>
    harness.pollAx(
      (text) =>
        text.includes("正文生成中") &&
        text.includes("生成中，尚未保存为候选。") &&
        /夜色压在|灵气账单|雨幕|开场/.test(text),
      100_000,
      "b71:prose_preview",
    ),
  );
  harness.capture("02-prose-preview");

  const result = await pollRecoveredResult(completionIdentity(sent, frameBody(ack)?.response?.run_id),
    { label: "turn_result" });

  harness.capture("03-final");
  runEvidenceMode(evidence, "capture", dir, ["final"]);
  harness.writeDriverLog("native-b71-driver-log.json", {
    slice_id: config.slice_id,
    provider: harness.provider,
    turn_id: turnId,
    assistant_text: String(frameBody(result)?.assistant_message?.text ?? ""),
    preview_captured: true,
  });
  harness.writeUiComplete(config.slice_id);
  console.log(`B71 streaming preview 驱动完成: turn=${turnId} screenshots=${harness.screenshots.length}`);
}

async function driveContinuation(config) {
  const { parentTurnId, runId, identity } = await sendRun(config, "durable");
  await retryTimedOutWriter(runId);
  const result = await awaitRecoveredCandidate(identity);
  completeContinuation(config, parentTurnId, runId, result);
}

async function driveCharacterDesign(config) {
  const { parentTurnId, runId, identity } = await sendRun(config, "durable");
  const result = await pollRecoveredResult(identity);
  await harness.runStep("maintenance", "character_candidate_visible", () =>
    harness.pollAx(
      (text) => text.includes("角色设定草稿") && text.includes("保存到作品档案"),
      45_000,
      "b71:character-candidate",
    ),
  );
  harness.capture("03-candidate");
  await showWhyEvidence();
  completeContinuation(config, parentTurnId, runId, result);
}

async function clickPlanningControl(label, identity, command) {
  const nodesFor = nodes => nodes.filter(node => node.role === "AXButton" &&
    node.enabled !== false && [node.title, node.desc, node.value].includes(label));
  const view = await harness.pollAx((_text, nodes) => nodesFor(nodes).length === 1, 30_000, "planning:" + command);
  harness.safeClick(nodesFor(view.nodes)[0], "planning:" + command);
  return harness.pollWire(wire => {
    const sent = broadcastFrames(wire, {topic: identity.topic, at: identity.since, direction: "sent", event: "agent_command"})
      .filter(row => frameBody(row).command === command && frameBody(row).run_id === identity.runId);
    if (sent.length > 1) throw new Error("duplicate_planning_command:" + command);
    if (!sent.length) return null;
    const replies = requestReplies(wire, requestIdentity(sent[0], command), sent[0].at);
    if (!replies.length) return null;
    const ack = frameBody(replies[0]);
    if (replies.length !== 1 || ack.status !== "ok" || ack.response?.run_id !== identity.runId ||
        ack.response.command !== command || ack.response.received !== true) throw new Error("planning_command_rejected:" + command);
    return sent[0];
  }, 30_000, "planning:" + command + ":ack");
}

function waitForPlanEvent(identity, type, reason, from) {
  return harness.pollWire(runWirePredicate(identity.runId, wire =>
    broadcastFrames(wire, {topic: identity.topic, runRef: identity.runId, event: "agent_event", at: from})
      .find(row => frameBody(row).event_type === type && frameBody(row).reason_codes?.includes(reason)),
    {topic: identity.topic, at: from}), 45_000, "planning:" + type);
}

async function heldPlanningCall(controlDir, identity, stage, toolName) {
  return harness.runStep("turn", stage + "_call_in_flight", () =>
    harness.pollWire(runWirePredicate(identity.runId, () => {
      const file = path.join(controlDir, `planning-${stage}-ready.json`);
      if (!fs.existsSync(file)) return null;
      const call = readJson(file);
      if (call.run_id !== identity.runId || call.tool_name !== toolName) throw new Error("planning_control_identity_mismatch");
      return call;
    }, {topic: identity.topic, at: identity.since}), 90_000, "planning:" + stage + "-call"));
}

function releasePlanningCall(controlDir, stage, call) {
  fs.writeFileSync(path.join(controlDir, `planning-${stage}-release`), JSON.stringify({
    run_id: call.run_id, provider_call_ref: call.provider_call_ref, provider_run_ref: call.provider_run_ref,
    tool_call_id: call.tool_call_id, released_at: new Date().toISOString()
  }) + "\n", {flag: "wx"});
}

async function pauseAndResumePlan(controlDir, identity) {
  const ready = await heldPlanningCall(controlDir, identity, "character", "character_design");
  const pause = await harness.runStep("input", "planning_pause", () => clickPlanningControl("暂停", identity, "pause"));
  await harness.runStep("turn", "planning_pause_requested", () =>
    waitForPlanEvent(identity, "interrupt_requested", "pause_requested", pause.at));
  releasePlanningCall(controlDir, "character", ready);
  await harness.runStep("turn", "planning_paused", () => waitForPlanEvent(identity, "run_paused", "pause_completed", pause.at));
  runEvidenceMode(evidence, "capture", dir, ["plan-paused"]);
  await harness.runStep("maintenance", "paused_control_visible", () =>
    harness.pollAx((_text, nodes) => nodes.some(node => node.role === "AXButton" && node.enabled !== false &&
      [node.title,node.desc,node.value].includes("继续")), 30_000, "planning:paused"));
  harness.capture("02-plan-paused");
  runEvidenceMode(evidence, "capture", dir, ["plan-before-resume"]);
  const resume = await harness.runStep("input", "planning_resume", () => clickPlanningControl("继续", identity, "resume"));
  await harness.runStep("turn", "planning_resumed", () =>
    waitForPlanEvent(identity, "run_resumed", "resume_requested", resume.at));
}

async function submitWorldSteer(commandRun) {
  const {identity} = commandRun;
  const sent = await harness.runStep("input", "adjust_in_flight_plan", async () => {
    const since = await harness.rawSubmitAuthorText(STOP_WORLD_MESSAGE, "planning:steer", {
      composerLabel:"调整当前任务", sendLabel:"发送调整"
    });
    return harness.pollWire(wire => broadcastFrames(wire, {topic:identity.topic, direction:"sent", event:"agent_command", at:since})
      .find(row => frameBody(row).command === "steer" && frameBody(row).text === STOP_WORLD_MESSAGE),
      30_000, "planning:steer:sent");
  });
  if (frameBody(sent).run_id !== identity.runId) throw new Error("planning_steer_went_to_wrong_run");
  const ack = await harness.runStep("ack", "adjusted_plan_target", () =>
    harness.pollWire(wire => {
      const replies = requestReplies(wire,requestIdentity(sent,"steer"),sent.at);
      if (!replies.length) return null;
      const body = frameBody(replies[0]);
      if (replies.length !== 1 || body.status !== "ok" || body.response?.run_id !== identity.runId ||
          body.response.turn_id !== frameBody(sent).turn_id || body.response.goal_version !== 2) {
        throw new Error("planning_steer_ack_mismatch");
      }
      return body.response;
    }, 30_000, "planning:steer:ack"));
  return {source:ack.source_turn_ref, turn:ack.turn_id};
}

async function drivePlanningVariants(config, controlDir) {
  const target = config.isolation_target;
  await ensureWorkSelected(harness, target.work_title, "b71:planning:complete-plan-work");
  const complete = await sendRun({message:COMPLETE_PLAN_MESSAGE});
  const fullResult = await pollRecoveredResult(complete.identity);
  await harness.runStep("maintenance","upfront_plan_delivery_visible", () =>
    harness.pollAx(text => text.includes("角色设定草稿") && text.includes("世界设定草稿"), 30_000, "planning:complete-plan"));
  harness.capture("07-complete-plan");

  fs.writeFileSync(path.join(controlDir,"planning-world-arm.json"), JSON.stringify({
    work_id: target.work_id, session_id: target.session_id
  })+"\n", {flag:"wx"});
  const controlled = await sendRun({message:STEER_PLAN_MESSAGE});
  const held = await heldPlanningCall(controlDir, controlled.identity, "world", "world_building");
  runEvidenceMode(evidence, "capture", dir, ["plan-before-steer"]);
  const adjustment = await submitWorldSteer(controlled);
  releasePlanningCall(controlDir, "world", held);
  const adjustedResult = await pollRecoveredResult(controlled.identity);
  runEvidenceMode(evidence, "capture", dir, ["plan-after-steer"]);
  const reply = frameBody(adjustedResult)?.assistant_message?.text;
  if (typeof reply !== "string" || reply.trim() === "") throw new Error("planning_adjustment_has_no_visible_reply");
  await harness.runStep("maintenance","adjusted_plan_delivery_visible", () =>
    harness.pollAx(text => text.includes(reply.trim().split("\n")[0]) && text.includes("角色设定草稿"), 30_000, "planning:adjusted-plan"));
  harness.capture("08-adjusted-plan");
  harness.writeDriverLog("planning-variants.json", {complete_run:complete.runId,complete_turn:frameBody(fullResult).turn_id,
    adjusted_run:controlled.runId,adjusted_turn:frameBody(adjustedResult).turn_id,
    steer_turn:adjustment.turn,steer_source:adjustment.source});
}

async function driveDurableOwnerLoss(config, controlDir) {
  const target = config.isolation_target;
  fs.writeFileSync(path.join(controlDir,"planning-owner-loss-arm.json"),JSON.stringify({
    work_id:target.work_id,session_id:target.session_id
  })+"\n",{flag:"wx"});
  const {identity, runId, parentTurnId} = await sendRun({message:OWNER_LOSS_MESSAGE}, "durable");
  await heldPlanningCall(controlDir,identity,"owner-loss","world_building");
  runEvidenceMode(evidence,"capture",dir,["plan-before-owner-loss"]);
  const restart = await harness.runStep("restore",BACKEND_RESTART_LABEL,()=>requestBackendRestart(dir));
  const recovered = await harness.runStep("restore","recover_durable_checkpoint",() =>
    harness.pollWire(wire => broadcastFrames(wire,{topic:identity.topic, at:restart.requested_at, event:"agent_run_state"})
      .find(row=>frameBody(row).run_id===runId && frameBody(row).runtime_live===false && frameBody(row).recovered===true),
    60_000,"planning:dead-durable-checkpoint"));
  runEvidenceMode(evidence,"capture",dir,["plan-recovered-owner-loss"]);
  await harness.runStep("maintenance","lost_owner_checkpoint_visible",() =>
    harness.pollAx((text,nodes)=>text.includes("已从检查点恢复，实时控制不可用。") && nodes.some(n=>
      n.role==="AXButton" && [n.title,n.desc,n.value].includes("重新发起任务")),45_000,"planning:checkpoint-ui"));
  harness.capture("09-inactive-checkpoint");
  runEvidenceMode(evidence,"capture",dir,["plan-after-owner-loss"]);
  harness.writeDriverLog("planning-owner-loss.json",{run_id:runId,parent_turn_id:parentTurnId,
    checkpoint_frame_at:recovered.at,restart_request_id:restart.request_id});
}

async function drivePlanning(config) {
  const controlDir = path.join(dir, "planning-control");
  fs.mkdirSync(controlDir);
  const { parentTurnId, runId, identity } = await sendRun(config, "durable");
  await pauseAndResumePlan(controlDir, identity);
  const result = await pollRecoveredResult(identity);
  await harness.runStep("maintenance", "planning_candidates_visible", () =>
    harness.pollAx((text) => ["角色设定草稿", "世界设定草稿"].every(label => text.includes(label)) &&
      text.split("\n").filter(line => line.startsWith("保存到作品档案")).length >= 2,
      45_000, "b71:planning-candidates"),
  );
  harness.capture("03-candidate");
  runEvidenceMode(evidence, "capture", dir, ["before-why"]);
  await showWhyEvidence();
  runEvidenceMode(evidence, "capture", dir, ["after-why"]);
  harness.capture("03-final");
  runEvidenceMode(evidence, "capture", dir, ["before-restore"]);
  await harness.runStep("restore", "close_app_and_relaunch", () => harness.rawCloseAppAndRelaunch());
  await harness.runStep("maintenance", "planning_workbench_restored", () =>
    harness.rawWaitWorkbenchSettled("b71:planning:restored"));
  await ensureWorkSelected(harness, config.target.work_title, "b71:planning:restored");
  await harness.runStep("maintenance", "planning_candidates_restored", () =>
    harness.pollAx(text => ["角色设定草稿", "世界设定草稿"].every(label => text.includes(label)) &&
      text.split("\n").filter(line => line.startsWith("保存到作品档案")).length >= 2,
      45_000, "b71:planning:restored-candidates"));
  harness.capture("04-restored");
  runEvidenceMode(evidence, "capture", dir, ["after-restore"]);

  async function switchAndObserve(target, previous, label) {
    const { at } = readJson(path.join(dir, `b71-${previous}.json`));
    await ensureWorkSelected(harness, target.work_title, label);
    await harness.runStep("maintenance", `${label}:resume`, () =>
      harness.pollWire(wire => {
        const observed = resumeCapture(wire, { workId: target.work_id, from: at });
        return observed.ok ? observed : null;
      }, 45_000, `${label}:resume`));
  }

  await switchAndObserve(config.isolation_target, "after-restore", "b71:planning:isolation");
  await harness.runStep("maintenance", "planning_other_work_empty", () =>
    harness.pollAx((text, nodes) => harness.visibleWorkTitle(nodes) === config.isolation_target.work_title &&
      !["角色设定草稿", "世界设定草稿", "保存到作品档案"].some(label => text.includes(label)),
    45_000, "b71:planning:no-leaked-candidates"));
  harness.capture("05-isolated-work");
  runEvidenceMode(evidence, "capture", dir, ["after-isolation"]);

  await switchAndObserve(config.target, "after-isolation", "b71:planning:return");
  await harness.runStep("maintenance", "planning_original_candidates_returned", () =>
    harness.pollAx(text => ["角色设定草稿", "世界设定草稿"].every(label => text.includes(label)) &&
      text.split("\n").filter(line => line.startsWith("保存到作品档案")).length >= 2,
    45_000, "b71:planning:returned-candidates"));
  runEvidenceMode(evidence, "capture", dir, ["after-return"]);
  harness.capture("06-returned");
  await drivePlanningVariants(config, controlDir);
  await driveDurableOwnerLoss(config, controlDir);
  completeContinuation(config, parentTurnId, runId, result, null);
}

async function showWhyEvidence() {
  const candidate = await harness.pollAx((text) => text.includes("为什么"), 15_000, "b71:why-button");
  const button = candidate.nodes.filter(
    (node) => node.role === "AXButton" && textOf(node).includes("为什么"),
  ).at(-1);
  if (!button) throw new Error("why_button_missing");
  await harness.runStep("maintenance", "open_why", () => harness.safeClick(button, "why"));
  const dialog = await harness.runStep("maintenance", "why_visible", () =>
    harness.pollAx(
      (text) => text.includes("回放只读取已保存记录，不会重新调用模型"),
      30_000,
      "b71:why-dialog",
    ),
  );
  harness.writeDriverLog("native-b71-why.json", { text: dialog.text });
}

// ── B71 质量发现局部修订：真实档案章行 → 源正文/质量卡 → 修订动作 → 子 run/Why ──
function sourceGenerationFrame(wire, identity) {
  return wire.find((entry) => isSourceGenerationMessage(entry, identity)) ?? null;
}

function actionFrameOrNull(wire, identity) {
  try {
    return revisionActionFrame(wire, identity);
  } catch (error) {
    if (String(error.message).includes("实测 0")) return null;
    throw error;
  }
}

function ackOrNull(wire, actionFrame) {
  try {
    return authorActionAck(wire, actionFrame);
  } catch (error) {
    if (String(error.message).includes("实测 0")) return null;
    throw error;
  }
}

function actionResultOrNull(wire, identity) {
  try {
    return actionResultFor(wire, identity);
  } catch (error) {
    if (String(error.message).includes("实测 0")) return null;
    throw error;
  }
}

function sourceQualityFrame(wire, identity) {
  const terminal = wireTerminal(wire, { ...identity, requireWireTerminal: true });
  if (terminal?.kind !== "completed") return null;
  return terminal.results.find((entry) => {
    const body = frameBody(entry);
    return body?.quality_review?.review_status === "completed" &&
      (body?.adoption_state?.pending ?? []).some((artifact) => artifact?.artifact_type === "prose_fragment") &&
      (body?.available_actions ?? []).some((action) => action?.action_type === "revise_from_findings");
  }) ?? null;
}

async function driveRevision(config) {
  const chapterTitle = String(config.chapter_title ?? "");
  if (!chapterTitle) throw new Error("revision_chapter_title_missing");
  const countAuthorMessages = () =>
    harness.transport().filter(record => record.direction === "sent" && frameEvent(record) === "user_message").length;
  const beforePrepare = countAuthorMessages();
  const prepared = await prepareChapterDraft(harness, chapterTitle);
  const preparedText = harness.findComposer(prepared.nodes).value;
  const since = new Date().toISOString();
  const sent = await harness.runStep("input", "generate_source_draft", async () => {
    await harness.safeClick(harness.findButton(prepared.nodes, "开始新讨论"), "b71:confirm-chapter-goal");
    const record = await harness.pollWire(
      (wire) => sourceGenerationFrame(wire, { chapterTitle, since }),
      15_000,
      "b71:source-message",
    );
    if (frameBody(record)?.text !== preparedText || countAuthorMessages() !== beforePrepare + 1) {
      throw new Error("chapter_goal_confirmation_must_send_exactly_the_prepared_author_message");
    }
    return record;
  });
  const topic = frameOf(sent)?.[2];
  if (!topic) throw new Error("revision_source_topic_missing");
  const sourceTurnId = String(frameBody(sent)?.turn_id ?? "");
  if (!sourceTurnId) throw new Error("revision_source_turn_missing");
  const sourceAck = await harness.runStep("ack", "source_ack", () =>
    harness.pollWire((wire) => harness.ackFor(wire, sent), 30_000, "b71:source-ack"),
  );
  const sourceRunId = String(frameBody(sourceAck)?.response?.run_id ?? "");
  if (!sourceRunId) throw new Error("revision_source_run_missing");
  const sourceResult = await harness.runStep("turn", "source_quality", () =>
    harness.pollWire(
      (wire) => sourceQualityFrame(wire, completionIdentity(sent, sourceRunId)),
      240_000,
      "b71:source-quality",
    ),
  );
  const sourceBody = frameBody(sourceResult);
  const sourceResultTurnId = String(sourceBody?.turn_id ?? "");
  const sourceArtifact = (sourceBody?.adoption_state?.pending ?? []).find(
    (artifact) => artifact?.artifact_type === "prose_fragment",
  );
  const sourceArtifactId = String(sourceArtifact?.artifact_id ?? "");
  if (!sourceResultTurnId || !sourceArtifactId) throw new Error("revision_source_identity_missing");

  await harness.runStep("maintenance", "quality_card_visible", () =>
    harness.pollAx(
      (text) =>
        text.includes("质量复核：发现") &&
        text.includes("局部修订所选问题") &&
        text.includes("原句") &&
        text.includes("判断理由"),
      45_000,
      "b71:quality-card",
    ),
  );
  harness.capture("02-quality");
  // source terminal 已到、质量卡已可见、作者动作尚未点击：唯一 before-revision 边界。
  runEvidenceMode(evidence, "capture", dir, ["before-revision"]);

  const actionFrame = await harness.runStep("input", "revision_action", async () => {
    const nodes = harness.dumpNodes();
    const action = harness.findButton(nodes, "局部修订所选问题");
    if (!action) throw new Error("revision_action_button_missing");
    await harness.safeClick(action, "b71:revision-action");
    return harness.pollWire(
      (wire) =>
        actionFrameOrNull(wire, {
          topic,
          since,
          sourceTurnRef: sourceResultTurnId,
          targetRef: sourceArtifactId,
        }),
      20_000,
      "b71:revision-action-frame",
    );
  });
  const ack = await harness.runStep("ack", "revision_ack", () =>
    harness.pollWire((wire) => ackOrNull(wire, actionFrame), 30_000, "b71:revision-ack"),
  );
  const childRunId = String(ack?.response?.run_id ?? "");
  const receiptId = String(ack?.response?.receipt_id ?? "");
  if (!childRunId || !receiptId) throw new Error("revision_child_identity_missing");
  const actionResult = await harness.runStep("ack", "revision_action_result", () =>
    harness.pollWire(
      (wire) =>
        actionResultOrNull(wire, {
          receiptId,
          runId: childRunId,
          sourceTurnRef: sourceResultTurnId,
          targetRef: sourceArtifactId,
          topic,
          at: actionFrame.at,
        }),
      30_000,
      "b71:revision-action-result",
    ),
  );
  void actionResult;
  const childResult = await pollRecoveredResult({
    ...completionIdentity(sent, childRunId, sourceResultTurnId), since: actionFrame.at,
  }, { timeoutMs: 240_000, label: "revision_run_completed" });
  const childTurnId = String(frameBody(childResult)?.turn_id ?? "");
  if (!childTurnId) throw new Error("revision_child_turn_missing");

  await harness.runStep("maintenance", "revision_candidate_visible", () =>
    harness.pollAx(
      (text) => text.includes("修订稿") && text.includes("保存修订稿") && text.includes("原稿"),
      45_000,
      "b71:revision-candidate",
    ),
  );
  harness.capture("03-revision");
  runEvidenceMode(evidence, "capture", dir, ["before-why"]);
  const why = await harness.runStep("maintenance", "revision_why", () =>
    harness.rawOpenWhy("b71:revision-why"),
  );
  harness.capture("04-why");
  runEvidenceMode(evidence, "capture", dir, ["after-why"]);
  runEvidenceMode(evidence, "capture", dir, ["final"]);
  harness.writeDriverLog("native-b71-driver-log.json", {
    slice_id: config.slice_id,
    provider: harness.provider,
    source_turn_id: sourceTurnId,
    source_result_turn_id: sourceResultTurnId,
    source_run_id: sourceRunId,
    source_artifact_id: sourceArtifactId,
    child_run_id: childRunId,
    child_turn_id: childTurnId,
    receipt_id: receiptId,
    assistant_text: String(frameBody(childResult)?.assistant_message?.text ?? ""),
    why_text: why.text,
  });
  harness.writeUiComplete(config.slice_id);
  console.log(
    `B71 修订原生驱动完成: source=${sourceRunId} child=${childRunId} screenshots=${harness.screenshots.length}`,
  );
}

await harness.runJourney(run);
