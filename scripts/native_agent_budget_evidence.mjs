// Independent D5 oracle: real wire identities + SQLite receipts/event sequence + native UI evidence.
import assert from "node:assert/strict";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { all, assertCommonEvidence, assertProviderAndWire, axText, broadcastFrames, frameBody,
  frameEvent, requestIdentity, requestReplies, withDb, writeNativeSummary, evidenceBoundary } from "./lib/native_ui/scenario_evidence.mjs";
import { actionResultBindsArtifact } from "./lib/native_ui/adoption_contract.mjs";

export const SLICE = "agentic-loop-budget-deviation-replan";
export const AUTHOR_TEXT = "设计角色、大纲和正文改写计划，测试预算余量不足";
export const SELECTED_ACTION = "agent_run_budget_selected_steps";
const nextAction = "agent_run_budget_next_step";
const actionByType = (turn, type) => turn.available_actions.find((a) => a.action_type === type);
const json = (value) => typeof value === "string" ? JSON.parse(value) : value;
function one(items, label) {
  assert.equal(items.length, 1, `expected one ${label}, got ${items.length}`);
  return items[0];
}
function reply(wire, sent) {
  const ack = frameBody(one(requestReplies(wire, requestIdentity(sent), sent.at), "scoped ACK"));
  assert.equal(ack.status, "ok");
  return ack.response;
}
function sameAction(input, action) {
  return ["action_id", "action_type", "source_turn_ref", "target_ref", "idempotency_key"]
    .every((key) => input[key] === action[key]);
}

// A checkpoint can aggregate an artifact whose exact offered action lives on its child card.
export function verifyAdoptionBinding({ checkpoint, sourceTurn, input, ack, result }) {
  const original = sourceTurn?.available_actions?.find((a) => sameAction(input, a));
  return !!original && sourceTurn.turn_id === input.source_turn_ref &&
    input.action_type === "accept" &&
    checkpoint.available_actions.some((a) => a.action_id === input.action_id &&
      a.target_ref === input.target_ref && a.action_type === "accept" &&
      a.trace_ref === original.trace_ref && !!a.trace_ref) &&
    checkpoint.available_actions.some((a) => a.target_ref === input.target_ref && a.action_type === "discard") &&
    checkpoint.adoption_state.pending.some((entry) => entry.artifact_id === input.target_ref &&
      entry.artifact_type === "outline_draft") &&
    ack.received === true && ["accepted", "applied"].includes(ack.action_status) &&
    ["accepted", "applied"].includes(result.status) && actionResultBindsArtifact(result, input) &&
    result.persistence?.persisted === true && result.persistence.memory_status === "CONFIRMED" &&
    result.persistence.mutation_status === "APPLIED";
}

export function verifyMainchain({ records, input, runId, actionAt, childTurnIds }) {
  const inScope = (r) => r.work_id === input.work_id && r.session_id === input.session_id;
  const tools = records.filter((r) => r.event === "toolbox.execute.start");
  return records.some((r) => r.event === "channel.user_message.done" && r.run_id === runId &&
      r.turn_id === input.turn_id && inScope(r)) &&
    !records.some((r) => r.event?.startsWith("channel.sync_turn.")) &&
    records.filter((r) => r.event?.startsWith("toolbox.execute."))
      .every((r) => inScope(r) && Date.parse(r.timestamp) >= Date.parse(actionAt)) &&
    tools.length === 2 && tools.map((r) => r.tool_name).join(",") === "plot_outline,prose_writing" &&
    tools.every((r) => childTurnIds.includes(r.turn_id)) &&
    new Set(tools.map((r) => r.turn_id)).size === 2;
}

export function verifyRoundBinding({ runId, source, grant, next, receipt, offered, input, ack }) {
  const payload = grant.payload;
  const result = json(receipt.result);
  return {
    stopped_round_identity: source.payload.round_boundary === "stopped" &&
      source.payload.round_start_sequence < source.sequence &&
      offered.action_id === `${SELECTED_ACTION}:${runId}:${source.payload.round_start_sequence}` &&
      sameAction(input, offered),
    receipt_and_round_atomic_join: receipt.id === ack.receipt_id && receipt.action_id === input.action_id &&
      receipt.idempotency_key === input.idempotency_key && receipt.action_type === SELECTED_ACTION &&
      receipt.source_turn_ref === input.source_turn_ref && result.run_id === runId &&
      result.source_round_start_sequence === source.payload.round_start_sequence &&
      result.round_start_sequence === grant.sequence &&
      json(grant.refs).includes(receipt.id) && payload.round_boundary === "started" &&
      payload.round_start_sequence === grant.sequence &&
      payload.source_round_start_sequence === source.payload.round_start_sequence &&
      payload.author_action_ref === input.action_id,
    next_round_identity: next.payload.round_boundary === "stopped" &&
      next.payload.round_start_sequence === grant.sequence &&
      source.sequence < grant.sequence && grant.sequence < next.sequence,
  };
}

export function verify(dir) {
  const { ready, ui, ledger } = assertCommonEvidence(dir, { sliceId: SLICE, minScreenshots: 5, minimumWaits: 10 });
  assert.equal(ready.slice_id, SLICE);
  const { wire, userMessages, appRecords } = assertProviderAndWire(dir, { minTurnResults: 2 });
  const sent = one(userMessages.filter((r) => frameBody(r).text === AUTHOR_TEXT), "D5 author input");
  const input = frameBody(sent);
  const ack = reply(wire, sent);
  const runId = ack.run_id;
  assert(runId);
  const topic = requestIdentity(sent).topic;
  const events = broadcastFrames(wire, { topic, at: sent.at, event: "agent_event", runRef: runId });
  const turns = broadcastFrames(wire, { topic, at: sent.at, event: "turn_result", agentRunId: runId });
  const states = broadcastFrames(wire, { topic, at: sent.at, event: "agent_run_state" })
    .filter((r) => frameBody(r).run_id === runId);
  const awaiting = one(events.filter((r) => frameBody(r).event_type === "awaiting_author" &&
    frameBody(r).reason_codes.includes("plan_budget_shortfall") && !frameBody(r).reason_codes.includes("scope_checkpoint")), "initial waiting event");
  const first = frameBody(one(turns.filter((r) => frameBody(r).status === "awaiting_author" &&
    !frameBody(r).assistant_message?.text?.includes("已执行选中的步骤")), "first budget TurnResult"));
  const offer = actionByType(first, SELECTED_ACTION);
  assert(offer && actionByType(first, nextAction) && actionByType(first, "agent_run_budget_remaining_plan"));
  const action = one(broadcastFrames(wire, { topic, at: sent.at, direction: "sent", event: "author_action" })
    .filter((r) => frameBody(r).action?.action_type === SELECTED_ACTION), "budget selection");
  const actionInput = frameBody(action).action;
  const actionAck = reply(wire, action);
  const grantWire = one(events.filter((r) => frameBody(r).event_type === "budget_expanded"), "budget grant");
  const secondWire = one(events.filter((r) => r.at >= grantWire.at && frameBody(r).event_type === "awaiting_author" &&
    frameBody(r).reason_codes.includes("scope_checkpoint")), "selected scope checkpoint");
  const second = frameBody(one(turns.filter((r) => r.at >= grantWire.at && frameBody(r).status === "awaiting_author" &&
    frameBody(r).assistant_message?.text?.includes("已执行选中的步骤")), "second budget TurnResult"));
  const before = frameBody(states.find((r) => r.at < action.at && frameBody(r).status === "awaiting_author"));
  assert(before, "missing pre-action state");
  const beforeEvents = events.filter((r) => r.at < action.at);
  const plan = frameBody(one(beforeEvents.filter((r) => frameBody(r).event_type === "plan_drafted"), "initial plan"));
  const adoption = one(broadcastFrames(wire, { topic, at: secondWire.at, direction: "sent", event: "author_action" })
    .filter((r) => frameBody(r).action?.action_type === "accept"), "checkpoint adoption");
  const adoptedInput = frameBody(adoption).action;
  const adoptionSource = frameBody(one(turns.filter((r) => r.at <= adoption.at &&
    frameBody(r).turn_id === adoptedInput.source_turn_ref &&
    frameBody(r).available_actions?.some((a) => sameAction(adoptedInput, a))), "actual adoption source"));
  const childTurnIds = turns.filter((r) => r.at >= action.at && r.at <= secondWire.at &&
    frameBody(r).turn_id !== input.turn_id).map((r) => frameBody(r).turn_id);
  const adoptAck = reply(wire, adoption);
  const adoptResult = one(broadcastFrames(wire, { topic, at: adoption.at, event: "action_result" })
    .filter((r) => ["accepted", "applied"].includes(frameBody(r).status) &&
      actionResultBindsArtifact(frameBody(r), adoptedInput)), "adoption result");

  const facts = withDb(dir, (db) => ({
    run: one(all(db, "SELECT id,work_id,session_id,parent_turn_ref,status,budget,consumed_budget FROM agent_runs WHERE id=?", [runId]), "run row"),
    events: all(db, "SELECT sequence,event_type,reason_codes,refs,payload FROM agent_events WHERE run_id=? ORDER BY sequence", [runId])
      .map((r) => ({ ...r, payload: json(r.payload) })),
    receipt: one(all(db, "SELECT id,action_id,action_type,idempotency_key,source_turn_ref,result FROM author_action_receipts WHERE work_id=? AND session_id=? AND source_turn_ref=? AND action_type=?", [input.work_id,input.session_id,offer.source_turn_ref,SELECTED_ACTION]), "budget receipt"),
  }));
  const fromWire = (record) => {
    const body = frameBody(record);
    return one(facts.events.filter((e) => e.sequence === body.sequence && e.event_type === body.event_type), "persisted event");
  };
  const source = fromWire(awaiting), grant = fromWire(grantWire), next = fromWire(secondWire);
  const expectedRefs = first.plan_step_selection.slice(0, 2).map((step) => step.step_ref);
  const checks = {
    native_window_and_screenshots: ui.driver === "ax-native-system-ui" && ledger.waits >= 10,
    explicit_author_step_limit: input.author_limits?.max_steps === 1 && ack.run_mode === "bounded" &&
      before.budget.max_steps === 1 && before.consumed_budget.execution_steps === 1,
    multi_step_plan: plan.payload.plan_steps.length > 1 && first.plan_step_selection.length >= 3 &&
      before.consumed_budget.steps >= before.consumed_budget.execution_steps,
    no_early_dispatch_or_completion: beforeEvents.filter((r) => frameBody(r).event_type === "tool_started").length <= 1 &&
      !beforeEvents.some((r) => ["budget_expanded", "plan_revised", "run_completed"].includes(frameBody(r).event_type)) &&
      !turns.some((r) => r.at < action.at && frameBody(r).status === "completed"),
    scope_and_same_run: facts.run.parent_turn_ref === input.turn_id && facts.run.work_id === input.work_id &&
      facts.run.session_id === input.session_id && actionInput.target_ref === runId && actionAck.run_id === runId &&
      source.sequence < grant.sequence && grant.sequence < next.sequence &&
      events.filter((r) => frameBody(r).event_type === "run_started").length === 1,
    visible_selection: axText(dir, "01-limit").includes("已设为只做一步") &&
      axText(dir, "02-first-wait").includes("选择要执行的步骤") &&
      axText(dir, "03-two-selected").includes("执行选中的 2 步"),
    selected_scope_and_grant: sameAction(actionInput, offer) &&
      JSON.stringify(actionInput.payload.step_refs) === JSON.stringify(expectedRefs) &&
      grant.payload.mode === "selected_steps" && grant.payload.step_count === 2 &&
      grant.payload.budget.max_steps >= 3,
    ...verifyRoundBinding({ runId, source, grant, next, receipt: facts.receipt, offered: offer,
      input: actionInput, ack: actionAck }),
    next_checkpoint_action_changed: actionByType(first, nextAction).action_id !== actionByType(second, nextAction).action_id &&
      actionByType(second, nextAction).action_id === `${nextAction}:${runId}:${grant.sequence}` &&
      JSON.stringify(second.plan_step_selection.map((step) => step.step_ref)) ===
        JSON.stringify(first.plan_step_selection.slice(2).map((step) => step.step_ref)),
    cumulative_units: facts.events.filter((e) => e.event_type === "execution_unit_admitted" && e.sequence < source.sequence).length === 1 &&
      facts.events.filter((e) => e.event_type === "execution_unit_admitted" && e.sequence > grant.sequence && e.sequence < next.sequence).length === 2 &&
      json(facts.run.consumed_budget).execution_steps >= 3,
    checkpoint_adoption: axText(dir, "04-second-wait").includes("保存到大纲") &&
      verifyAdoptionBinding({ checkpoint: second, sourceTurn: adoptionSource,
        input: adoptedInput, ack: adoptAck, result: frameBody(adoptResult) }),
    existing_mainchain: verifyMainchain({ records: appRecords, input, runId, actionAt: action.at, childTurnIds }),
  };
  const summary = writeNativeSummary(dir, { sliceId: SLICE, checks, measured: {
    work_id: input.work_id, session_id: input.session_id, run_id: runId, turn_id: input.turn_id,
    receipt_id: facts.receipt.id, source_round: source.payload.round_start_sequence,
    resumed_round: grant.sequence, selected_refs: expectedRefs, final_consumed_budget: json(facts.run.consumed_budget),
  }, boundary: evidenceBoundary() });
  assert(summary.all_checks_passed, JSON.stringify(checks));
  return summary;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  verify(path.resolve(process.argv[2]));
}
