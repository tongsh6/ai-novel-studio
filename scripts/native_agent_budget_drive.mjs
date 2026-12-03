// D5: existing budget decision surface, driven by real macOS AX/CGEvent only.
import assert from "node:assert/strict";
import path from "node:path";
import { NativeScenarioHarness, frameBody, frameEvent, isVisibleNode } from "./lib/native_ui/scenario_driver.mjs";
import { textOf } from "./lib/native_ui/driver.mjs";
import { requestIdentity, requestReplies, broadcastFrames } from "./lib/native_ui/scenario_evidence.mjs";
import { actionResultBindsArtifact } from "./lib/native_ui/adoption_contract.mjs";
import { SLICE, AUTHOR_TEXT, SELECTED_ACTION } from "./native_agent_budget_evidence.mjs";

const dir = path.resolve(process.argv[2]);
const h = new NativeScenarioHarness(dir);

function named(nodes, role, title) {
  const candidates = nodes.filter((n) => n.role === role && n.enabled !== false && isVisibleNode(n) &&
    [n.title, n.desc, n.value].some((v) => typeof v === "string" && v.trim() === title));
  assert(candidates.length <= 1, `ambiguous visible ${role}: ${title}`);
  return candidates[0] ?? null;
}

async function clickNamed(role, title, label) {
  const { nodes } = await h.pollAx((_text, items) => Boolean(named(items, role, title)), 15_000, label);
  h.safeClick(named(nodes, role, title), label);
}

function runFrames(wire, message, runId, event) {
  return broadcastFrames(wire, { topic: requestIdentity(message).topic, at: message.at, event,
    ...(event === "agent_event" ? { runRef: runId } : { agentRunId: runId }) });
}

function budgetTurn(wire, message, runId, after = message.at) {
  return runFrames(wire, message, runId, "turn_result").find((r) =>
    r.at >= after && frameBody(r).status === "awaiting_author" &&
    frameBody(r).next_action === "author_budget_recovery");
}

async function run() {
  assert.equal(h.ready.slice_id, SLICE);
  assert.equal(h.provider, "slice_verify");
  await h.runStep("maintenance", "launch", () => h.rawLaunchApp());
  await h.runStep("maintenance", "workbench_ready", () => h.rawWaitWorkbenchSettled("budget"));
  await h.runStep("input", "author_limit", async () => {
    await clickNamed("AXCheckBox", "本次只做一步", "limit");
    await h.pollAx((text) => text.includes("已设为只做一步"), 10_000, "limit_selected");
  });
  h.capture("01-limit");
  const sent = await h.runStep("input", "budget_message", () => h.rawTypeAndSend(AUTHOR_TEXT, "budget"));
  assert.equal(frameBody(sent).author_limits?.max_steps, 1);
  const ack = await h.runStep("ack", "budget_message_ack", () => h.pollWire((wire) => h.ackFor(wire, sent), 25_000, "ack"));
  const runId = frameBody(ack).response?.run_id;
  assert(runId);
  const first = await h.runStep("turn", "first_wait", () => h.pollWire((wire) => {
    const checkpoint = budgetTurn(wire, sent, runId);
    if (checkpoint) return checkpoint;
    const terminal = runFrames(wire, sent, runId, "agent_event").map(frameBody)
      .find(e => ["run_failed", "run_cancelled", "run_completed"].includes(e.event_type));
    if (terminal) throw new Error(`budget_run_ended_before_checkpoint:${terminal.event_type}:${terminal.reason_codes.join(",")}`);
    return null;
  }, 110_000, "first_wait"));
  const firstBody = frameBody(first);
  const options = firstBody.plan_step_selection;
  assert(options.length >= 3, "original D5 requires two selected and one remaining step");
  const selected = firstBody.available_actions.find((a) => a.action_type === SELECTED_ACTION);
  assert(selected, "no actual selection action");
  await h.runStep("maintenance", "budget_visible", () => h.pollAx(
    (text) => text.includes("选择要执行的步骤") && text.includes("允许执行剩余计划"), 25_000, "budget_visible"));
  h.capture("02-first-wait");
  const choices = options.slice(0, 2);
  await h.runStep("input", "select_two_steps", async () => {
    for (let i = 0; i < choices.length; i++) {
      const title = `${i + 1}. ${choices[i].description}`;
      const match = (nodes) => nodes.filter((n) => n.role === "AXCheckBox" && n.enabled !== false &&
        isVisibleNode(n) && textOf(n).includes(title));
      const { nodes } = await h.pollAx((_text, items) => match(items).length === 1, 10_000, title);
      h.safeClick(match(nodes)[0], title);
      await h.pollAx((text) => text.includes(`执行选中的 ${i + 1} 步`), 8_000, "selection_count");
    }
  });
  h.capture("03-two-selected");
  const actionSent = await h.runStep("input", "authorize_selected_steps", async () => {
    const at = h.nowIso();
    await clickNamed("AXButton", "执行选中的 2 步", "authorize");
    return h.pollWire((wire) => wire.find((r) => r.direction === "sent" && r.at >= at &&
      frameEvent(r) === "author_action" && frameBody(r)?.action?.action_id === selected.action_id),
    10_000, "selection_sent");
  });
  assert.deepEqual(frameBody(actionSent).action.payload.step_refs, choices.map((step) => step.step_ref));
  await h.runStep("ack", "selection_ack", () => h.pollWire((wire) => {
    const replies = requestReplies(wire, requestIdentity(actionSent, "author_action"), actionSent.at);
    return replies.find((r) => frameBody(r)?.status === "ok" && frameBody(r)?.response?.receipt_id);
  }, 25_000, "selection_ack"));
  const grant = await h.runStep("turn", "budget_grant", () => h.pollWire((wire) =>
    runFrames(wire, sent, runId, "agent_event").find((r) => r.at >= actionSent.at &&
      frameBody(r).event_type === "budget_expanded" && frameBody(r).payload?.mode === "selected_steps"),
  110_000, "grant"));
  const checkpoint = await h.runStep("turn", "second_wait", () => h.pollWire((wire) =>
    runFrames(wire, sent, runId, "turn_result").find((r) => r.at >= grant.at &&
      frameBody(r).status === "awaiting_author" && frameBody(r).assistant_message?.text?.includes("已执行选中的步骤")),
  110_000, "checkpoint"));
  const checkpointBody = frameBody(checkpoint);
  const accepts = checkpointBody.available_actions.filter((a) => a.action_type === "accept" &&
    checkpointBody.adoption_state?.pending?.some((item) => item.artifact_id === a.target_ref &&
      item.artifact_type === "outline_draft"));
  assert.equal(accepts.length, 1, "checkpoint must offer exactly one outline adoption");
  const [accept] = accepts;
  await h.runStep("maintenance", "checkpoint_visible", () => h.pollAx(
    (text) => text.includes("已执行选中的步骤") && text.includes("保存到大纲"), 30_000, "checkpoint_visible"));
  h.capture("04-second-wait");
  const adoptSent = await h.runStep("adoption", "accept_outline", async () => {
    const at = h.nowIso();
    await clickNamed("AXButton", "保存到大纲", "adopt");
    return h.pollWire((wire) => wire.find((r) => r.direction === "sent" && r.at >= at &&
      frameEvent(r) === "author_action" &&
      frameBody(r)?.action?.action_id === accept.action_id &&
      frameBody(r)?.action?.action_type === "accept" &&
      frameBody(r)?.action?.target_ref === accept.target_ref), 20_000, "adoption_sent");
  });
  await h.runStep("ack", "adoption_ack", () => h.pollWire((wire) => {
    const ack = requestReplies(wire, requestIdentity(adoptSent, "author_action"), adoptSent.at)
      .map(frameBody).find(body => body?.status === "error");
    if (ack) throw new Error(`budget_adoption_rejected:${ack.response?.reason ?? "unknown"}`);
    return wire.find(r => r.direction === "received" && r.at >= adoptSent.at && frameEvent(r) === "action_result" &&
      ["accepted", "applied"].includes(frameBody(r)?.status) && actionResultBindsArtifact(frameBody(r), frameBody(adoptSent).action));
  }, 30_000, "adoption_ack"));
  h.capture("05-accepted");
  h.writeDriverLog("native-budget-report.json", { slice_id: SLICE, run_id: runId });
  h.writeUiComplete(SLICE);
}

run().catch((error) => h.fail(error));
