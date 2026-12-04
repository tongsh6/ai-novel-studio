import { isDeepStrictEqual } from "node:util";

const list = (value) => (Array.isArray(value) ? value : []);

function firstPresent(...values) {
  const found = values.find((value) => value != null);
  return found ?? null;
}

export function pendingText(entry) {
  const items = [...list(entry?.payload?.items), ...list(entry?.items)];
  return [
    entry?.payload?.content,
    entry?.content,
    ...items.flatMap((item) => [item?.body, item?.content]),
  ]
    .filter((value) => value != null)
    .map(String)
    .join("\n");
}

export function revisionOf(entry) {
  const payload = entry?.payload;
  const item = payload?.items?.[0];
  return firstPresent(
    payload?.revision_of,
    item?.revision_of,
    entry?.revision_of_ref,
    payload?.revision_of_ref,
    entry?.revision_of,
  );
}

const OVERWRITE_VALUES = new Set([
  "needs_confirmation",
  "requires_confirmation",
  "require_confirmation",
]);

export function isOverwriteConfirmation(body) {
  const values = [body?.status, body?.adoption_decision?.decision_type, body?.decision_type];
  return (
    values.some((value) => OVERWRITE_VALUES.has(value)) ||
    list(body?.truthfulness?.reason_codes).includes("overwrite_existing_canon")
  );
}

export function actionMatchesArtifact(body, artifactId, actionId = null) {
  if (!body || typeof body !== "object") return false;
  if (actionId && body.action_id === actionId) return true;
  const decision = body.decision;
  return [
    body.artifact_id,
    body.target_ref,
    decision?.candidate_ref,
    decision?.target_ref,
  ].some((value) => value === artifactId || value === `artifact:${artifactId}`);
}

// 作者动作请求与广播回执按现行契约绑定：accept -> adopt；discard、独立确认与取消保留其动作身份。
// 这里不提供别名或前缀猜测。
export function actionResultIdentityFor(action) {
  const artifactId = action?.target_ref;
  if (typeof artifactId !== "string" || artifactId.trim() === "") return null;
  if (action?.action_type === "accept") {
    return { action_id: `adopt:${artifactId}`, action_type: "adopt" };
  }
  if (action?.action_type === "discard") {
    return { action_id: `discard:${artifactId}`, action_type: "discard" };
  }
  if (["confirm_before_execute", "reject_or_cancel_confirmation"].includes(action?.action_type) &&
      typeof action.action_id === "string" && action.action_id.length > 0 &&
      typeof action.behavior_ref === "string" && action.behavior_ref.length > 0) {
    return { action_id: action.action_id, action_type: action.action_type };
  }
  return null;
}

export function actionResultBindsArtifact(body, action) {
  const expected = actionResultIdentityFor(action);
  return Boolean(
    expected &&
      body?.action_id === expected.action_id &&
      body?.action_type === expected.action_type &&
      body?.artifact_id !== undefined &&
      body.artifact_id === action.target_ref &&
      actionMatchesArtifact(body, action.target_ref),
  );
}

// InteractionLifecycle owns formal delivery identity. The actual channel topic
// owns workspace scope; the committed result must match the exact persisted row.
// Neither a subscriber-stamped workspace field nor a stripped body is proof.
export function committedTurnResultMatchesRows(body, rows, identity) {
  const nonBlank = value => typeof value === "string" && value.trim() !== "";
  const topic = identity?.topic;
  const workspaceId = typeof topic === "string" && topic.startsWith("workspace:")
    ? topic.slice("workspace:".length) : null;
  if (![workspaceId, identity?.workId, identity?.sessionId, body?.interaction_id, body?.turn_id].every(nonBlank) ||
      !Array.isArray(rows) ||
      (identity.workspaceId !== undefined && identity.workspaceId !== workspaceId) ||
      body.work_id !== identity.workId || body.session_id !== identity.sessionId ||
      (Object.hasOwn(body, "workspace_id") && body.workspace_id !== workspaceId)) return false;

  const ownedTurn = row => row?.role === "assistant" && row.workspace_id === workspaceId &&
    row.session_id === identity.sessionId && row.turn_id === body.turn_id;
  const matches = rows.filter(row => row?.id === body.interaction_id || ownedTurn(row));
  if (matches.length !== 1) return false;
  const row = matches[0];
  return ownedTurn(row) && row.id === body.interaction_id &&
    isDeepStrictEqual(row.content?.turn_result, body) &&
    (body.agent_run == null || (nonBlank(body.agent_run.run_id) &&
      row.content.agent_run_id === body.agent_run.run_id));
}

// ShortAuthorActionReceipt persists semantic result first, then adds the row's ID to the wire.
export function persistedAdoptionReceiptMatchesWire(row, receipt) {
  const persisted = row?.result;
  const id = receipt?.receipt_id;
  const confirmed = receipt?.action_type === "confirm_before_execute";
  const expectedDecision = confirmed ? "CONFIRMED" : "ACCEPTED";
  return Boolean(
    typeof id === "string" && id.trim() !== "" && row?.id === id &&
      persisted?.decision === expectedDecision && persisted.decided_by === "author" &&
      (!confirmed || (receipt.decision === expectedDecision && row.action_type === receipt.action_type &&
        receipt.status === "accepted" && row.status === "accepted")) &&
      (!Object.hasOwn(persisted, "receipt_id") || persisted.receipt_id === id) &&
      Object.entries(receipt).filter(([key]) => !["decision", "receipt_id"].includes(key))
        .every(([key, value]) => Object.hasOwn(persisted, key) && isDeepStrictEqual(persisted[key], value)),
  );
}

export function turnMatchesMessage(body, turnId) {
  return body?.turn_id === turnId || body?.agent_run?.parent_turn_ref === turnId;
}
