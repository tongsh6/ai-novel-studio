import assert from "node:assert/strict";
import test from "node:test";
import {
  actionMatchesArtifact,
  actionResultBindsArtifact,
  actionResultIdentityFor,
  committedTurnResultMatchesRows,
  persistedAdoptionReceiptMatchesWire,
  isOverwriteConfirmation,
  pendingText,
  revisionOf,
  turnMatchesMessage,
} from "./adoption_contract.mjs";

test("formal TurnResult binds the exact committed Interaction, without a redundant workspace field", () => {
  const identity = { topic: "workspace:workspace-1", workspaceId: "workspace-1",
    workId: "work-1", sessionId: "session-1" };
  const body = { interaction_id: "interaction-1", turn_id: "turn-1", work_id: "work-1", session_id: "session-1",
    agent_run: { run_id: "run-1", parent_turn_ref: "parent-1" },
    assistant_message: { text: "实际正文。" } };
  const row = { id: "interaction-1", workspace_id: "workspace-1", session_id: "session-1",
    turn_id: "turn-1", role: "assistant", content: { agent_run_id: "run-1", turn_result: structuredClone(body) } };
  assert(committedTurnResultMatchesRows(body, [row], identity));
  const adopted = { interaction_id: "interaction-2", turn_id: "action-turn-2", work_id: "work-1",
    session_id: "session-1", adoption_state: { pending: [], resolved: [{ artifact_id: "a" }] } };
  const actionRow = { ...row, id: "interaction-2", turn_id: adopted.turn_id,
    content: { turn_result: structuredClone(adopted) } };
  assert(committedTurnResultMatchesRows(adopted, [row, actionRow], identity));

  for (const [label, mutate] of [
    ["missing id", p => { delete p.body.interaction_id; }],
    ["wrong id", p => { p.body.interaction_id = "other"; }],
    ["wrong row scope", p => { p.rows[0].workspace_id = "other"; }],
    ["wrong result scope", p => { p.body.work_id = "other"; p.rows[0].content.turn_result.work_id = "other"; }],
    ["wrong row session", p => { p.rows[0].session_id = "other"; }],
    ["wrong role", p => { p.rows[0].role = "user"; }],
    ["wrong turn", p => { p.rows[0].turn_id = "other"; }],
    ["wrong run", p => { p.rows[0].content.agent_run_id = "other"; }],
    ["missing body", p => { delete p.rows[0].content.turn_result; }],
    ["altered body", p => { p.rows[0].content.turn_result.assistant_message.text = "other"; }],
    ["duplicate id", p => { p.rows.push(structuredClone(p.rows[0])); }],
    ["duplicate same scoped turn", p => { p.rows.push({ ...structuredClone(p.rows[0]), id: "other" }); }],
    ["conflicting explicit workspace", p => { p.body.workspace_id = "other"; p.rows[0].content.turn_result.workspace_id = "other"; }],
    ["wrong topic", p => { p.identity.topic = "workspace:other"; }],
  ]) {
    const proof = structuredClone({ body, rows: [row], identity });
    mutate(proof);
    assert.equal(committedTurnResultMatchesRows(proof.body, proof.rows, proof.identity), false, label);
  }
});

test("短事务正式回执的 wire receipt_id 绑定数据库行身份，其他业务字段原样", () => {
  const wire = { receipt_id: "receipt-1", decision: "ACCEPTED", decided_by: "author",
    action_id: "adopt:a", persistence: { persisted: true, mutation_id: "m" } };
  const row = { id: "receipt-1", result: { decision: "ACCEPTED", decided_by: "author",
    action_id: "adopt:a", persistence: { persisted: true, mutation_id: "m" },
    admission_version: 1, semantic_digest: "digest" } };
  assert.equal(persistedAdoptionReceiptMatchesWire(row, wire), true);
  for (const [r, w] of [
    [{ ...row, id: "other" }, wire],
    [row, { ...wire, receipt_id: undefined }],
    [row, { ...wire, receipt_id: "" }],
    [{ ...row, result: { ...row.result, receipt_id: "other" } }, wire],
    [{ ...row, result: { ...row.result, decision: "REJECTED" } }, wire],
    [{ ...row, result: { ...row.result, persistence: { persisted: true, mutation_id: "wrong" } } }, wire],
    [null, wire],
  ]) assert.equal(persistedAdoptionReceiptMatchesWire(r, w), false);
});

test("独立覆盖确认要求实际 CONFIRMED 决策，不得将 ACCEPTED 当成确认", () => {
  const wire = { receipt_id: "receipt-confirmed", decision: "CONFIRMED", decided_by: "author",
    status: "accepted", action_type: "confirm_before_execute", action_id: "confirm:b",
    persistence: { persisted: true, mutation_id: "m" } };
  const row = { id: wire.receipt_id, action_type: wire.action_type, status: wire.status,
    result: Object.fromEntries(Object.entries(wire).filter(([key]) => key !== "receipt_id")) };
  assert.equal(persistedAdoptionReceiptMatchesWire(row, wire), true);
  for (const [r, w] of [
    [{ ...row, result: { ...row.result, decision: "ACCEPTED" } }, wire],
    [row, { ...wire, decision: "ACCEPTED" }],
    [{ ...row, action_type: "accept" }, wire],
    [{ ...row, status: "cancelled" }, wire],
    [row, { ...wire, action_type: "adopt" }],
  ]) assert.equal(persistedAdoptionReceiptMatchesWire(r, w), false);
});

test("pendingText 合并 payload/top-level items 与正文，忽略空值", () => {
  assert.equal(
    pendingText({
      payload: { content: "payload-content", items: [{ body: "b1", content: "c1" }] },
      content: "top-content",
      items: [{ body: "b2" }],
    }),
    "payload-content\ntop-content\nb1\nc1\nb2",
  );
  assert.equal(pendingText(null), "");
});

test("revisionOf 保持既有字段优先级并返回 null 缺省", () => {
  assert.equal(revisionOf({ payload: { revision_of: "payload" } }), "payload");
  assert.equal(revisionOf({ payload: { items: [{ revision_of: "item" }] } }), "item");
  assert.equal(revisionOf({ revision_of_ref: "ref" }), "ref");
  assert.equal(revisionOf({ payload: { revision_of_ref: "payload-ref" } }), "payload-ref");
  assert.equal(revisionOf({ revision_of: "plain" }), "plain");
  assert.equal(revisionOf(null), null);
});

test("isOverwriteConfirmation 覆盖 status/decision/reason_codes", () => {
  assert.equal(isOverwriteConfirmation({ status: "needs_confirmation" }), true);
  assert.equal(isOverwriteConfirmation({ status: "requires_confirmation" }), true);
  assert.equal(isOverwriteConfirmation({ adoption_decision: { decision_type: "require_confirmation" } }), true);
  assert.equal(isOverwriteConfirmation({ decision_type: "require_confirmation" }), true);
  assert.equal(isOverwriteConfirmation({ truthfulness: { reason_codes: ["overwrite_existing_canon"] } }), true);
  assert.equal(isOverwriteConfirmation({ status: "accepted" }), false);
  assert.equal(isOverwriteConfirmation(null), false);
});

test("actionMatchesArtifact 只按现有 artifact/candidate/target 语义匹配", () => {
  assert.equal(actionMatchesArtifact({ artifact_id: "a" }, "a"), true);
  assert.equal(actionMatchesArtifact({ target_ref: "a" }, "a"), true);
  assert.equal(actionMatchesArtifact({ decision: { candidate_ref: "a" } }, "a"), true);
  assert.equal(actionMatchesArtifact({ decision: { target_ref: "artifact:a" } }, "a"), true);
  assert.equal(actionMatchesArtifact({ decision: { target_ref: "a" } }, "a"), true);
  assert.equal(actionMatchesArtifact({ action_id: "act" }, "a", "act"), true);
  assert.equal(actionMatchesArtifact({ artifact_id: "other" }, "a"), false);
  assert.equal(actionMatchesArtifact(null, "a"), false);
});

test("actionResultIdentityFor 只产生 accept→adopt 与 discard 两条合法身份", () => {
  assert.deepEqual(actionResultIdentityFor({ action_type: "accept", target_ref: "a" }), {
    action_id: "adopt:a",
    action_type: "adopt",
  });
  assert.deepEqual(actionResultIdentityFor({ action_type: "discard", target_ref: "a" }), {
    action_id: "discard:a",
    action_type: "discard",
  });
  assert.equal(actionResultIdentityFor({ action_type: "accept", target_ref: " " }), null);
  assert.equal(actionResultIdentityFor({ action_type: "other", target_ref: "a" }), null);
});

test("actionResultBindsArtifact 拒绝别名、错类型与错 artifact", () => {
  const accept = { action_type: "accept", target_ref: "a" };
  assert.equal(actionResultBindsArtifact({ action_id: "adopt:a", action_type: "adopt", artifact_id: "a" }, accept), true);
  assert.equal(actionResultBindsArtifact({ action_id: "accept:a", action_type: "accept", artifact_id: "a" }, accept), false);
  assert.equal(actionResultBindsArtifact({ action_id: "adopt:a", action_type: "adopt", artifact_id: "other" }, accept), false);
  assert.equal(actionResultBindsArtifact({ action_id: "adopt:a", action_type: "discard", artifact_id: "a" }, accept), false);
  const discard = { action_type: "discard", target_ref: "a" };
  assert.equal(actionResultBindsArtifact({ action_id: "discard:a", action_type: "discard", artifact_id: "a" }, discard), true);
});

test("turnMatchesMessage 绑定 turn_id 或 agent_run.parent_turn_ref", () => {
  assert.equal(turnMatchesMessage({ turn_id: "t" }, "t"), true);
  assert.equal(turnMatchesMessage({ agent_run: { parent_turn_ref: "t" } }, "t"), true);
  assert.equal(turnMatchesMessage({ turn_id: "other" }, "t"), false);
  assert.equal(turnMatchesMessage(null, "t"), false);
});

test("空 payload/空 items/空 entry 不崩溃且保持缺省", () => {
  assert.equal(pendingText({ payload: {}, items: [null, { body: null }] }), "");
  assert.equal(pendingText({ payload: null, items: null }), "");
  assert.equal(revisionOf({ payload: {}, revision_of_ref: null, revision_of: null }), null);
  assert.equal(revisionOf({ payload: { items: [] } }), null);
  assert.equal(actionMatchesArtifact({ decision: null, artifact_id: null, target_ref: null }, "a"), false);
  assert.equal(actionMatchesArtifact({ action_id: null, artifact_id: "a" }, "a", null), true);
  assert.equal(actionResultBindsArtifact(null, { action_type: "accept", target_ref: "a" }), false);
  assert.equal(actionResultIdentityFor({ action_type: "accept" }), null);
  assert.equal(turnMatchesMessage({ agent_run: null }, "t"), false);
});
