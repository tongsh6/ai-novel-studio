// AU10 / R08 UI09: committed interactions have their actual row identity.
// An optimistic author message retains its submission key across acceptance.
export interface MessageRenderIdentity {
  role: string;
  turnId?: string | null;
  clientMessageId?: string;
  interactionId?: string;
  sessionId?: string | null;
  turnResult?: { turn_id?: string | null; interaction_id?: string | null } | null;
}

export function sameMessageIdentity(a: MessageRenderIdentity, b: MessageRenderIdentity): boolean {
  if (a.role !== b.role) return false;
  if (a.sessionId && b.sessionId && a.sessionId !== b.sessionId) return false;
  const aId = a.interactionId ?? a.turnResult?.interaction_id;
  const bId = b.interactionId ?? b.turnResult?.interaction_id;
  if (aId && bId) return aId === bId;

  // Only an uncommitted author submission can acquire its persisted identity.
  return a.role === "user" && Boolean(a.clientMessageId && a.clientMessageId === b.clientMessageId);
}

export function messageRenderKey(message: MessageRenderIdentity, index: number): string {
  const identity =
    message.clientMessageId ??
    message.interactionId ??
    message.turnResult?.interaction_id ??
    message.turnId ??
    message.turnResult?.turn_id ??
    String(index);
  return `${message.role}:${identity}`;
}
