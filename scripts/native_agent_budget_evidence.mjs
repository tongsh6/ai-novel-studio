// Independent D5 oracle: real wire identities + SQLite receipts/event sequence + native UI evidence.
import assert from "node:assert/strict";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { isDeepStrictEqual } from "node:util";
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
    checkpoint.available_actions.some((a) => sameAction(input, a) &&
      a.trace_ref === original.trace_ref && !!a.trace_ref) &&
    checkpoint.available_actions.some((a) => a.target_ref === input.target_ref && a.action_type === "discard") &&
    checkpoint.adoption_state.pending.some((entry) => entry.artifact_id === input.target_ref &&
      entry.artifact_type === "outline_draft" && entry.source_turn_ref === sourceTurn.turn_id) &&
    ack.received === true && ["accepted", "applied"].includes(ack.action_status) &&
    ["accepted", "applied"].includes(result.status) && actionResultBindsArtifact(result, input) &&
    result.persistence?.persisted === true && result.persistence.memory_status === "CONFIRMED" &&
    result.persistence.mutation_status === "APPLIED";
}

export function verifyMainchain({ records, input, runId, actionAt, childTurns, selectedAdmissions }) {
  const inScope = row => row.work_id === input.work_id && row.session_id === input.session_id;
  if (!records.some(row => row.event === "channel.user_message.done" && inScope(row) &&
      row.run_id === runId && row.turn_id === input.turn_id) ||
      records.some(row => row.event?.startsWith("channel.sync_turn."))) return false;

  const attempts = new Map();
  for (const row of records.filter(item => item.event?.startsWith("toolbox.execute."))) {
    if (!inScope(row) || !row.tool_request_id || !row.decision_id || !row.turn_id ||
        !Number.isFinite(Date.parse(row.timestamp))) return false;
    const group = attempts.get(row.tool_request_id) ?? [];
    group.push(row);
    attempts.set(row.tool_request_id, group);
  }

  const dispatched = [];
  for (const [request, pair] of attempts) {
    if (pair.length !== 2) return false;
    const [start, end] = pair;
    if (start.event !== "toolbox.execute.start" || end.tool_name !== start.tool_name ||
        end.turn_id !== start.turn_id || end.decision_id !== start.decision_id ||
        Date.parse(end.timestamp) < Date.parse(start.timestamp)) return false;
    if (Date.parse(start.timestamp) < Date.parse(actionAt)) {
      if (end.event !== "toolbox.execute.error" || end.reason_code !== "tool_admission_rejected" ||
          end.tool_outcome !== "failed" || Date.parse(end.timestamp) >= Date.parse(actionAt) ||
          childTurns.some(turn => turn.tool_result?.tool_request_ref === request)) return false;
      continue;
    }
    if (end.event !== "toolbox.execute.done" || end.tool_outcome !== "succeeded" ||
        !childTurns.some(turn => turn.turn_id === start.turn_id &&
          turn.tool_result?.tool_request_ref === request && turn.tool_result.status === "succeeded" &&
          turn.tool_result.tool_name === start.tool_name)) return false;
    dispatched.push(start);
  }

  const executed = dispatched.map(row => [row.tool_name, row.tool_request_id, row.decision_id]);
  const admitted = selectedAdmissions.map(action => [action.tool_name, action.ref, action.decision_ref]);
  return isDeepStrictEqual(executed, admitted) &&
    sameList(dispatched.map(row => row.tool_name), ["plot_outline", "prose_writing"]) &&
    new Set(dispatched.map(row => row.turn_id)).size === 2;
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

const sameList = (left, right) => Array.isArray(left) && Array.isArray(right) &&
  left.length === right.length && left.every((value, index) => value === right[index]);

export function verifySelectionProof({ run, granted, receipt, stages, first, second, selected, admitted }) {
  const steps = json(run.plan)?.steps ?? [];
  const refs = steps.map(step => step.step_id);
  const expected = ["archive_read", "plot_outline", "prose_writing", "character_evolution"];
  const bound = [granted, receipt].every(value => value.plan_ref === run.plan_ref &&
    value.plan_version === run.plan_version && value.goal_version === run.goal_version &&
    sameList(value.selected_step_refs, selected));
  return run.profile_ref === "judgment_loop_v1" && run.status === "awaiting_author" &&
    sameList(stages.map(step => step.target_tool_ref), expected) &&
    sameList(stages.map(step => step.step_ref), refs) &&
    sameList(steps.map(step => step.status), ["done", "done", "done", "pending"]) &&
    sameList(first, refs.slice(1)) && sameList(selected, refs.slice(1, 3)) &&
    sameList(second, refs.slice(3)) && sameList(admitted.before, expected.slice(0, 1)) &&
    sameList(admitted.after, expected.slice(1, 3)) && bound;
}

function admittedActions(events) {
  return events.filter(event => event.event_type === "tool_admitted")
    .flatMap(event => event.payload.actions);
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
  const childTurns = turns.filter((r) => r.at >= action.at && r.at <= secondWire.at &&
    frameBody(r).turn_id !== input.turn_id).map(frameBody);
  const adoptAck = reply(wire, adoption);
  const adoptResult = one(broadcastFrames(wire, { topic, at: adoption.at, event: "action_result" })
    .filter((r) => ["accepted", "applied"].includes(frameBody(r).status) &&
      actionResultBindsArtifact(frameBody(r), adoptedInput)), "adoption result");

  const facts = withDb(dir, (db) => ({
    run: one(all(db, "SELECT id,work_id,session_id,parent_turn_ref,profile_ref,status,plan,plan_ref,plan_version,goal_version,budget,consumed_budget FROM agent_runs WHERE id=?", [runId]), "run row"),
    mutation: all(db, "SELECT id,actor_ref,source_turn_ref,target_scope,target_object_ref,status FROM mutations WHERE id=?", [frameBody(adoptResult).persistence?.mutation_id])[0],
    memory: all(db, "SELECT id,work_id,status FROM memory_items WHERE id=?", [frameBody(adoptResult).persistence?.memory_item_id])[0],
    events: all(db, "SELECT sequence,event_type,reason_codes,refs,payload FROM agent_events WHERE run_id=? ORDER BY sequence", [runId])
      .map((r) => ({ ...r, payload: json(r.payload) })),
    authorInput: one(all(db, "SELECT content FROM interactions WHERE workspace_id=? AND session_id=? AND turn_id=? AND role='user'", [input.work_id,input.session_id,input.turn_id]), "author input receipt"),
    receipt: one(all(db, "SELECT id,action_id,action_type,idempotency_key,source_turn_ref,result FROM author_action_receipts WHERE work_id=? AND session_id=? AND source_turn_ref=? AND action_type=?", [input.work_id,input.session_id,offer.source_turn_ref,SELECTED_ACTION]), "budget receipt"),
  }));
  const fromWire = (record) => {
    const body = frameBody(record);
    return one(facts.events.filter((e) => e.sequence === body.sequence && e.event_type === body.event_type), "persisted event");
  };
  const source = fromWire(awaiting), grant = fromWire(grantWire), next = fromWire(secondWire);
  const expectedRefs = first.plan_step_selection.slice(0, 2).map((step) => step.step_ref);
  const selectedAdmissions = admittedActions(facts.events.filter(e => e.sequence > grant.sequence && e.sequence < next.sequence));
  const checks = {
    native_window_and_screenshots: ui.driver === "ax-native-system-ui" && ledger.waits >= 10,
    explicit_author_step_limit: input.author_limits?.max_steps === 1 && ack.run_mode === "bounded" &&
      before.budget.max_steps === 1 && before.consumed_budget.execution_steps === 1 &&
      json(facts.authorInput.content).text === input.text &&
      json(facts.authorInput.content).agent_run_id === runId &&
      json(facts.authorInput.content).author_limits?.max_steps === 1,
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
    selected_plan_evidence: verifySelectionProof({
      run: facts.run, granted: grant.payload, receipt: json(facts.receipt.result), stages: plan.payload.plan_steps,
      first: first.plan_step_selection.map(step => step.step_ref), second: second.plan_step_selection.map(step => step.step_ref),
      selected: actionInput.payload.step_refs, admitted: {
        before: admittedActions(facts.events.filter(e => e.sequence < source.sequence)).map(action => action.tool_name),
        after: selectedAdmissions.map(action => action.tool_name),
      },
    }),
    persisted_adoption_effect: facts.mutation?.actor_ref === "author" &&
      facts.mutation?.status === "APPLIED" && facts.mutation?.target_object_ref === adoptedInput.target_ref &&
      facts.mutation?.source_turn_ref === adoptionSource.turn_id && facts.mutation?.target_scope === `work:${input.work_id}` &&
      facts.memory?.work_id === input.work_id && facts.memory?.status === "CONFIRMED",
    cumulative_units: facts.events.filter((e) => e.event_type === "execution_unit_admitted" && e.sequence < source.sequence).length === 1 &&
      facts.events.filter((e) => e.event_type === "execution_unit_admitted" && e.sequence > grant.sequence && e.sequence < next.sequence).length === 2 &&
      json(facts.run.consumed_budget).execution_steps >= 3,
    checkpoint_adoption: axText(dir, "04-second-wait").includes("保存到大纲") &&
      verifyAdoptionBinding({ checkpoint: second, sourceTurn: adoptionSource,
        input: adoptedInput, ack: adoptAck, result: frameBody(adoptResult) }),
    existing_mainchain: verifyMainchain({ records: appRecords, input, runId, actionAt: action.at, childTurns, selectedAdmissions }),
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
