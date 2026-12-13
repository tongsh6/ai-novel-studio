import { useMemo, useRef, useState } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { workFactQuery, refreshWorkFacts } from "../lib/works";
import {
  changeWorkDecision,
  getWorkDecisions,
  getDecisionSource,
  newUserMessageId,
  agentCommandErrorReason,
} from "../lib/socket";
import type { WorkDecisionAction } from "../lib/schemas";
import type { ChatMessageFromTranscript } from "../lib/sessions";
import { WorkDecisionBook, type DecisionSelection } from "../lib/workDecisions";
import { WORK_DECISIONS as copy } from "../lib/copy";

type Attempt = {
  work: string;
  session: string;
  action: WorkDecisionAction;
  text?: string;
  id: string;
};

function submission(
  previous: Attempt | null,
  work: string,
  session: string,
  action: WorkDecisionAction,
  text?: string,
) {
  if (
    previous?.work === work &&
    previous.session === session &&
    previous.action.action_id === action.action_id &&
    previous.text === text
  )
    return previous;
  return { id: newUserMessageId(), action, work, session, text };
}

function errorText(error: unknown) {
  return agentCommandErrorReason(error) === "work_decision_changed" ? copy.conflict : copy.error;
}
type Feedback = { work: string; session: string; message: string };

function decisionReads(channel: Channel | null, work: string | null, session: string | null) {
  function read(selection: DecisionSelection | null) {
    return workFactQuery(
      session && selection ? channel : null,
      work,
      ["decisions", session, JSON.stringify(selection)],
      (ch, id) => getWorkDecisions(ch, id, session!, selection!),
    );
  }
  function source(revision: string) {
    return workFactQuery(channel, work, ["decision_source", revision], (ch, id) =>
      getDecisionSource(ch, id, revision),
    );
  }
  return { read, source };
}

function scopedFeedback(feedback: Feedback | null, work: string | null, session: string | null) {
  return feedback && feedback.work === work && feedback.session === session
    ? feedback.message
    : null;
}

export function useWorkDecisions(
  channel: Channel | null,
  work: string | null,
  session: string | null,
  writable: boolean,
) {
  const client = useQueryClient();
  const reads = decisionReads(channel, work, session);
  const scope = writable && channel && work && session ? { channel, work, session } : null;
  const pending = useRef(false);
  const attempt = useRef<Attempt | null>(null);
  const [busy, setBusy] = useState(false);
  const [feedback, setFeedback] = useState<Feedback | null>(null);
  const enabled = !!scope && !busy;
  async function submit(action: WorkDecisionAction, text?: string) {
    if (!scope || pending.current) return false;
    const { channel, work, session } = scope;
    pending.current = true;
    setBusy(true);
    setFeedback(null);
    attempt.current = submission(attempt.current, work, session, action, text);
    const { id } = attempt.current;
    try {
      await changeWorkDecision(channel, work, session, action, id, text);
      attempt.current = null;
      return true;
    } catch (error) {
      const message = errorText(error);
      setFeedback({ work, session, message });
      return false;
    } finally {
      await refreshWorkFacts(client, work);
      pending.current = false;
      setBusy(false);
    }
  }
  return {
    ...reads,
    enabled,
    busy,
    submit,
    notice: scopedFeedback(feedback, work, session),
  };
}

export type WorkDecisionsController = ReturnType<typeof useWorkDecisions>;

export function useDecisionView(
  controller: WorkDecisionsController,
  selection: DecisionSelection | null,
) {
  const facts = useQuery(controller.read(selection));
  const book = useMemo(() => new WorkDecisionBook(facts.data?.decisions), [facts.data]);
  return {
    ...controller,
    book,
    enabled: controller.enabled && facts.isSuccess && !facts.isStale && !facts.isFetching,
    loading: !!selection && facts.isPending,
    failed: facts.isError,
    refresh: facts.refetch,
    more: facts.data?.more,
  };
}

export type DecisionView = ReturnType<typeof useDecisionView>;

// 只核对已加载的消息。对话没涉及作者取舍时无需额外读取。
export function useDecisionReceipts(
  controller: WorkDecisionsController,
  messages: ChatMessageFromTranscript[],
) {
  const refs = useMemo(
    () =>
      WorkDecisionBook.references(messages.flatMap((msg) => msg.turnResult?.work_decisions ?? [])),
    [messages],
  );
  return useDecisionView(controller, refs.length ? { refs } : null);
}
