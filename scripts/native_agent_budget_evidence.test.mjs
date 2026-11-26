// Independent fixtures for the D5 authorization evidence join.
import test from "node:test";
import assert from "node:assert/strict";
import { verifyRoundBinding, verifyAdoptionBinding, verifyMainchain, SELECTED_ACTION } from "./native_agent_budget_evidence.mjs";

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
    checkpoint: {available_actions: [{...original, source_turn_ref: "parent", idempotency_key: "parent-key"},
      {action_type: "discard", target_ref: "artifact"}], adoption_state: {pending: [
        {artifact_id: "artifact", artifact_type: "outline_draft"}]}},
    ack: {received: true, action_status: "accepted"},
    result: {status: "accepted", action_id: "adopt:artifact", action_type: "adopt", artifact_id: "artifact",
      persistence: {persisted: true, memory_status: "CONFIRMED", mutation_status: "APPLIED"}}};
  assert.equal(verifyAdoptionBinding(f), true);
  assert.equal(verifyAdoptionBinding({...f, sourceTurn: {...f.sourceTurn, turn_id: "wrong"}}), false);
  assert.equal(verifyAdoptionBinding({...f, result: {...f.result, artifact_id: "wrong"}}), false);
  assert.equal(verifyAdoptionBinding({...f, result: {...f.result, persistence: {persisted: false}}}), false);
});

test("mainchain prohibits tools before authorization and requires two authorized child tools", () => {
  const input = {work_id: "work", session_id: "session", turn_id: "parent"};
  const common = {work_id: input.work_id, session_id: input.session_id};
  const records = [{...common, event: "channel.user_message.done", turn_id: "parent", run_id: "run"},
    {...common, event: "toolbox.execute.start", timestamp: "2026-11-26T10:00:01.100001Z", tool_name: "plot_outline", turn_id: "child1"},
    {...common, event: "toolbox.execute.start", timestamp: "2026-11-26T10:00:02.100001Z", tool_name: "prose_writing", turn_id: "child2"}];
  const f = {records, input, runId: "run", actionAt: "2026-11-26T10:00:01.000Z",
    childTurnIds: ["child1", "child2"]};
  assert.equal(verifyMainchain(f), true);
  assert.equal(verifyMainchain({...f, actionAt: "2026-11-26T10:00:01.500Z"}), false);
  assert.equal(verifyMainchain({...f, childTurnIds: ["child1"]}), false);
  assert.equal(verifyMainchain({...f, records: records.slice(0, 2)}), false);
});
