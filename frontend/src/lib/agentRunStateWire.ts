// Design: docs/design/07-workbench-ui-contract.md §2.6
// One channel-owned runtime stream: a mailbox-consistent snapshot, followed by
// deltas already ordered by the channel's owner and delivery cursors.
import {
  AgentRuntimeStateSchema,
  QuestionStatus,
  type AgentRunState,
  type AgentRuntimeState,
  type CreationTarget,
} from "./schemas";
import type { AgentEventData } from "./socket";
import type { WireTurnResult } from "./turnResultWire";
import type { ChatMessageFromTranscript } from "./sessions";

export type AgentRuntimeFrame =
  | { kind: "snapshot"; state: unknown; events: AgentEventData[] }
  | { kind: "state"; state: unknown }
  | { kind: "event"; event: AgentEventData };

export type AnswerProgress = { saved: number; remaining: number };

function groupProgress(saved = 0, remaining: number): AnswerProgress | undefined {
  if (saved + remaining > 1) return { saved, remaining };
}

function currentOffer(
  run: AgentRunState,
  result: WireTurnResult,
  q: NonNullable<WireTurnResult["author_question"]>,
  replies: Readonly<Record<string, string>>,
) {
  if (
    q.status !== QuestionStatus.open ||
    q.run_id !== run.run_id ||
    q.goal_version !== run.goal.version
  )
    return;
  const refs = run.waiting_question_refs ?? [];
  const waiting = run.status === "awaiting_author" && refs.includes(q.question_ref);
  return {
    result,
    runId: run.run_id,
    waiting,
    progress: waiting ? groupProgress(run.saved_answer_count, refs.length) : undefined,
    reply: replies[q.origin_ref ?? q.question_ref] ?? "",
    skip: run.available_actions?.find(
      (a) => a.question_ref === q.question_ref && a.expected_goal_version === q.goal_version,
    ),
  };
}

// 运行给出顺序，会话快照只提供题目。当前题未到达时不能抢先展示下一题。
export function orderedQuestions(
  run: AgentRunState | null | undefined,
  results: WireTurnResult[],
  replies: Readonly<Record<string, string>> = {},
) {
  if (!run?.runtime_live || run.phase === "cancelling") return [];
  const byRef = new Map(
    results.flatMap((result) => {
      const q = result.author_question;
      return q ? [[q.question_ref, { result, q }] as const] : [];
    }),
  );
  const ordered = [];
  for (const ref of run.open_question_refs ?? []) {
    const item = byRef.get(ref);
    const offer = item && currentOffer(run, item.result, item.q, replies);
    if (!offer) break;
    ordered.push(offer);
  }
  return ordered;
}

export interface AgentRuntimeView {
  state: AgentRuntimeState | null;
  events: AgentEventData[];
}

// The top bar and composer consume the same live, session-scoped goal.
export function currentCreationTarget(
  state: AgentRuntimeState | null | undefined,
  workId: string | null,
  sessionId: string | null,
): CreationTarget | null {
  if (
    !state?.runtime_live ||
    state.operation_kind === "compaction" ||
    state.work_id !== workId ||
    state.session_id !== sessionId
  ) {
    return null;
  }
  const target = state.goal.target;
  return target?.goal_version === state.goal.version ? target : null;
}

interface NarrativePreview {
  providerCallRef: string;
  text: string;
  committed: boolean;
}

// The runtime owns temporary bytes; the persisted transcript owns delivered
// replies. Handoff is by physical call identity in the same session and run,
// not by text equality, terminal timing, or the presence of a candidate.
export function narrativePreviews(
  sessionId: string | null,
  runId: string | null,
  isRunning: boolean,
  events: AgentEventData[],
  messages: ChatMessageFromTranscript[],
): NarrativePreview[] {
  if (!sessionId || !runId) return [];

  const previews = new Map<string, NarrativePreview>();
  for (const event of events) {
    if (event.run_ref !== runId || event.visibility !== "author") continue;
    const ref = event.payload?.provider_call_ref;
    if (event.event_type === "provider_progress" && typeof ref === "string" && ref !== "") {
      const delta = event.payload?.delta;
      if (typeof delta !== "string" || delta === "") continue;
      const preview = previews.get(ref);
      if (!preview?.committed) {
        previews.set(ref, {
          providerCallRef: ref,
          text: (preview?.text ?? "") + delta,
          committed: false,
        });
      }
    } else if (event.event_type === "turn_result_ready" && typeof ref === "string") {
      const preview = previews.get(ref);
      if (preview) preview.committed = true;
    } else if (
      [
        "interrupt_requested",
        "run_completed",
        "run_cancelled",
        "run_failed",
        "awaiting_author",
      ].includes(event.event_type)
    ) {
      // Earlier successful deliveries survive an interruption until their
      // actual HTTP rows arrive. Uncommitted output is not a formal reply.
      for (const [key, preview] of previews) {
        if (!preview.committed) previews.delete(key);
      }
    }
  }

  const delivered = new Set(
    messages.flatMap((message) => {
      const result = message.turnResult;
      const ref = result?.assistant_message?.provider_call_ref;
      return message.role === "assistant" &&
        message.sessionId === sessionId &&
        result?.agent_run?.run_id === runId &&
        typeof ref === "string"
        ? [ref]
        : [];
    }),
  );

  return [...previews.values()].filter(
    (preview) => (preview.committed || isRunning) && !delivered.has(preview.providerCallRef),
  );
}

// null view = unknown; a view with state:null = confirmed absence of an owner.
// The channel has already filtered duplicate and superseded deliveries.
export function applyAgentRuntimeFrame(
  view: AgentRuntimeView | null,
  frame: AgentRuntimeFrame,
): AgentRuntimeView | null {
  switch (frame.kind) {
    case "snapshot": {
      if (frame.state === null) return { state: null, events: [] };
      const parsed = AgentRuntimeStateSchema.safeParse(frame.state);
      return parsed.success ? { state: parsed.data, events: frame.events } : null;
    }
    case "state": {
      if (!view) return null;
      const parsed = AgentRuntimeStateSchema.safeParse(frame.state);
      return parsed.success ? { state: parsed.data, events: view.events } : null;
    }
    case "event":
      return view ? { ...view, events: [...view.events, frame.event] } : null;
  }
}
