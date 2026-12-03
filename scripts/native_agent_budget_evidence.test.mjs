// Independent fixtures for the D5 authorization evidence join.
import test from "node:test";
import assert from "node:assert/strict";
import { verifySelectionProof, verifyRoundBinding, verifyAdoptionBinding, verifyMainchain, SELECTED_ACTION } from "./native_agent_budget_evidence.mjs";

function fixture() {
  const input = {
    action_id: `${SELECTED_ACTION}:run-fixture:1`,
    action_type: SELECTED_ACTION,
    target_ref: "run-fixture",
    source_turn_ref: "turn-fixture",
    idempotency_key: "budget-action-fixture",
  };
  return {
    runId: "run-fixture",
    source: { sequence: 4, payload: { round_boundary: "stopped", round_start_sequence: 1 } },
    grant: { sequence: 5, refs: '["receipt-fixture"]', payload: {
      round_boundary: "started", round_start_sequence: 5,
      source_round_start_sequence: 1, author_action_ref: input.action_id,
    } },
    next: { sequence: 10, payload: { round_boundary: "stopped", round_start_sequence: 5 } },
    receipt: { id: "receipt-fixture", ...input, result: JSON.stringify({
      run_id: "run-fixture", source_round_start_sequence: 1, round_start_sequence: 5,
    }) },
    offered: { ...input }, input, ack: { receipt_id: "receipt-fixture" },
  };
}
test("same stopped round, committed receipt and actual next round", () => {
  assert.deepEqual(verifyRoundBinding(fixture()), {
    stopped_round_identity: true, receipt_and_round_atomic_join: true, next_round_identity: true,
  });
});
test("reject a stale offer even with the same run identity", () => {
  const f = fixture();
  f.source.payload.round_start_sequence = 2;
  assert.equal(verifyRoundBinding(f).stopped_round_identity, false);
});
test("reject an unrelated receipt or absent event reference", () => {
  const f = fixture();
  f.ack.receipt_id = "other-receipt";
  assert.equal(verifyRoundBinding(f).receipt_and_round_atomic_join, false);
  f.ack.receipt_id = f.receipt.id;
  f.grant.refs = "[]";
  assert.equal(verifyRoundBinding(f).receipt_and_round_atomic_join, false);
});
test("reject a second stop bound to the old round", () => {
  const f = fixture();
  f.next.payload.round_start_sequence = 1;
  assert.equal(verifyRoundBinding(f).next_round_identity, false);
});

test("checkpoint adoption requires actual child offer and committed same artifact", () => {
  const input = {action_id: "accept:artifact", action_type: "accept", target_ref: "artifact",
    source_turn_ref: "child", idempotency_key: "child-key"};
  const original = {...input, trace_ref: "tool-result"};
  const f = { input, sourceTurn: {turn_id: "child", available_actions: [original]},
    checkpoint: {available_actions: [{...original},
      {action_type: "discard", target_ref: "artifact"}], adoption_state: {pending: [
        {artifact_id: "artifact", artifact_type: "outline_draft", source_turn_ref: "child"}]}},
    ack: {received: true, action_status: "accepted"},
    result: {status: "accepted", action_id: "adopt:artifact", action_type: "adopt", artifact_id: "artifact",
      persistence: {persisted: true, memory_status: "CONFIRMED", mutation_status: "APPLIED"}}};
  assert.equal(verifyAdoptionBinding(f), true);
  const [accept, discard] = f.checkpoint.available_actions;
  const replaced = { ...accept, source_turn_ref: "parent", idempotency_key: "parent-key" };
  assert.equal(verifyAdoptionBinding({...f, checkpoint: {...f.checkpoint, available_actions: [replaced, discard]}}), false);
  assert.equal(verifyAdoptionBinding({...f, checkpoint: {...f.checkpoint, adoption_state: {pending: [
    {...f.checkpoint.adoption_state.pending[0], source_turn_ref: "parent"}]}}}), false);

  assert.equal(verifyAdoptionBinding({...f, sourceTurn: {...f.sourceTurn, turn_id: "wrong"}}), false);
  assert.equal(verifyAdoptionBinding({...f, result: {...f.result, artifact_id: "wrong"}}), false);
  assert.equal(verifyAdoptionBinding({...f, result: {...f.result, persistence: {persisted: false}}}), false);
});

test("mainchain distinguishes a rejected admission attempt from dispatched child effects", () => {
  const input = {work_id: "work", session_id: "session", turn_id: "parent"};
  const common = {work_id: input.work_id, session_id: input.session_id};
  const log = (event, tool_name, tool_request_id, turn_id, timestamp, extra = {}) =>
    ({...common, event: "toolbox.execute." + event, tool_name, tool_request_id, decision_id: "d-" + tool_request_id, turn_id, timestamp, ...extra});
  const start = (name, id, turn, time) => log("start", name, id, turn, time);
  const done = (name, id, turn, time) => log("done", name, id, turn, time, {tool_outcome: "succeeded"});
  const at = ms => "2026-11-26T10:00:0" + ms + "Z";
  const rejected = log("error", "plot_outline", "r0", "blocked", at("0.200"), {reason_code: "tool_admission_rejected", tool_outcome: "failed"});
  const records = [{...common, event: "channel.user_message.done", turn_id: "parent", run_id: "run"},
    start("plot_outline", "r0", "blocked", at("0.100")), rejected,
    start("plot_outline", "r1", "child1", at("1.100")), done("plot_outline", "r1", "child1", at("1.200")),
    start("prose_writing", "r2", "child2", at("1.300")), done("prose_writing", "r2", "child2", at("1.400"))];
  const children = ["plot_outline", "prose_writing"].map((tool, i) => ({turn_id: "child" + (i+1),
    tool_result: {status: "succeeded", tool_name: tool, tool_request_ref: "r" + (i+1)}}));
  const selectedAdmissions = [
    {ref: "r1", decision_ref: "d-r1", tool_name: "plot_outline"},
    {ref: "r2", decision_ref: "d-r2", tool_name: "prose_writing"},
  ];
  const f = {records, input, runId: "run", actionAt: at("1.000"), childTurns: children, selectedAdmissions};
  assert.equal(verifyMainchain(f), true);
  assert.equal(verifyMainchain({...f, records: [records[0], ...records.slice(3)]}), true);
  const replace = (index, extra) => records.map((row, i) => i === index ? {...row, ...extra} : row);
  for (const broken of [
    records.filter(r => r !== rejected), replace(2, {reason_code: "provider_failed"}),
    replace(2, {tool_request_id: "other"}), replace(2, {event: "toolbox.execute.done", tool_outcome: "succeeded"}),
    replace(4, {turn_id: "parent"}), replace(5, {turn_id: "parent"}), replace(5, {tool_request_id: "r0"}),
    replace(4, {session_id: "another"}), replace(6, {tool_outcome: "failed"}), records.slice(0,-1),
  ]) assert.equal(verifyMainchain({...f, records: broken}), false);
  assert.equal(verifyMainchain({...f, childTurns: children.slice(0,1)}), false);
  const [outline, prose] = selectedAdmissions;
  for (const changed of [
    [outline, {...prose, ref: "another-request"}],
    [outline, {...prose, decision_ref: "another-decision"}],
    [outline, {...prose, tool_name: "character_evolution"}],
    [prose, outline], [outline], [outline, prose, prose],
  ]) assert.equal(verifyMainchain({...f, selectedAdmissions: changed}), false);
});

test("selection binds the two authorized effects to one plan version and its actual admissions", () => {
  const tools = ["archive_read", "plot_outline", "prose_writing", "character_evolution"];
  const selected = ["outline", "draft"];
  const refs = ["read", ...selected, "character"];
  const binding = {plan_ref: "p", plan_version: 1, goal_version: 1, selected_step_refs: selected};
  const value = {
    run: {...binding, profile_ref: "judgment_loop_v1", status: "awaiting_author",
      plan: {steps: refs.map((step_id, i) => ({step_id, status: i < 3 ? "done" : "pending"}))}},
    granted: binding, receipt: binding, stages: tools.map((target_tool_ref, i) => ({target_tool_ref, step_ref: refs[i]})),
    first: refs.slice(1), second: refs.slice(3), selected,
    admitted: {before: tools.slice(0, 1), after: tools.slice(1, 3)},
  };
  assert.equal(verifySelectionProof(value), true);
  for (const bad of [
    {...value, first: refs}, {...value, selected: [...selected].reverse()}, {...value, second: []},
    {...value, granted: {...binding, plan_version: 2}}, {...value, receipt: {...binding, selected_step_refs: ["read", "draft"]}},
    {...value, admitted: {...value.admitted, after: ["plot_outline", "character_evolution"]}},
  ]) assert.equal(verifySelectionProof(bad), false);
});
