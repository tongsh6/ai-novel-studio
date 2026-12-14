// Design: docs/design/07-workbench-ui-contract.md §2.6、VS-04。
// 等待当前裁决的回执或已提交事实，断线后不重放指令。
import type { InfiniteData, QueryClient } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { WORKBENCH } from "./copy";
import { workTocQuery } from "./readingProjectionQuery";
import { CandidateAction, CandidateStatus, fulfilledByWork } from "./schemas";
import type { AdoptionAction, AdoptionEdit, AdoptionInboxEntry, AuthorActionResult, AuthorDecisionAction, AuthorEdit, TocData } from "./schemas";
import {
  refreshSessionFacts,
  sessionFactsQuery,
  type WorkspaceSessionSnapshot,
  type WorkspaceSessionTranscriptPage,
} from "./sessions";
import { agentCommandErrorReason, sendAuthorAction } from "./socket";
import { refreshWorkFacts } from "./works";

type DecisionScope = {
  channel: Channel;
  workId: string;
  sessionId: string;
  aroundTurnId: string | null;
};
type TransportResult = { receipt: AuthorActionResult } | { reason: string };
type SessionPages = InfiniteData<WorkspaceSessionSnapshot | WorkspaceSessionTranscriptPage>;

type DecisionFeedback = {
  notice: string;
  followDiscussion: boolean;
  focus?: "deferred"|"resumed";
  resolved?: "adopted" | "discarded" | "already_resolved";
};

// 采纳回执只定位新稿。结束原事项的权限仍来自当前原稿交付的动作。
export interface OriginalOffer {
  original: AdoptionInboxEntry;
  action: AdoptionAction;
}

export function closuresAfterAdoption(
  pending: AdoptionInboxEntry[],
  adoptedId: string,
  draftFor: (id: string) => AdoptionEdit | undefined,
) {
  const offers: OriginalOffer[] = [];
  for (const original of pending) {
    if (original.attention_reason || draftFor(original.artifact_id) !== undefined) continue;
    const action = original.available_actions.find((item) =>
      item.action_type === CandidateAction.close_candidate && item.solution?.artifact_ref === "artifact:" + adoptedId);
    if (action) offers.push({ original, action });
  }
  return offers;
}

export function closeOriginals([{ action }, ...rest]: OriginalOffer[]): AdoptionAction {
  if (rest.length === 0) return action;
  return {
    ...action,
    also_close: rest.map(({ action: { action_id, source_turn_ref, target_ref } }) =>
      ({ action_id, source_turn_ref, target_ref })),
  };
}

function noticeOnly(notice: string): DecisionFeedback {
  return { notice, followDiscussion: false };
}

function adoptionFeedback(status: AuthorActionResult["action_status"]): DecisionFeedback {
  if (status === "discussion_started") {
    return { notice: WORKBENCH.adoptionDiscussionStarted, followDiscussion: true };
  }
  const notices = {
    adopted: WORKBENCH.adoptionAdoptedNotice,
    discarded: WORKBENCH.adoptionDiscardedNotice,
    deferred: WORKBENCH.adoptionDeferredNotice,
    resumed: WORKBENCH.adoptionResumedNotice,
    closed: WORKBENCH.adoptionClosedNotice,
    joined: WORKBENCH.joinedRevision,
    separated: WORKBENCH.separatedRevision,
    discussion_required: WORKBENCH.adoptionDiscussionRequired,
    already_resolved: WORKBENCH.adoptionAlreadyResolvedNotice,
    corrected: WORKBENCH.adoptionUnknownNotice,
  };
  const feedback = noticeOnly(notices[status]);
  if(status==="deferred"||status==="resumed")feedback.focus=status;
  if (status === "adopted" || status === "already_resolved" || status === "discarded") {
    feedback.resolved = status;
  }
  return feedback;
}

// 目录里原动作消失，只证明不能再操作。只有本次成功回执能说明是谁改了目录。
function correctionFeedback(result: TransportResult | null, unavailable: boolean): DecisionFeedback {
  const fallback = unavailable
    ? WORKBENCH.structureCorrectionUnavailable
    : WORKBENCH.structureCorrectionUnknown;
  if (result && "reason" in result) {
    return noticeOnly(WORKBENCH.structureCorrectionFailureNotice(result.reason) ?? fallback);
  }
  const corrected = result?.receipt.received && result.receipt.action_status === "corrected";
  return noticeOnly(corrected ? WORKBENCH.structureCorrectionSucceeded : fallback);
}

function receiptFeedback(result: TransportResult, correction: boolean): DecisionFeedback {
  if (correction) return correctionFeedback(result, false);
  if ("reason" in result) return noticeOnly(WORKBENCH.adoptionFailureNotice(result.reason));
  return result.receipt.received
    ? adoptionFeedback(result.receipt.action_status)
    : noticeOnly(WORKBENCH.adoptionUnknownNotice);
}

function sameAuthorEdit(sent?: AdoptionEdit, received?: AuthorEdit): boolean {
  if (sent === undefined || !received) return sent === undefined && received === undefined;
  if (typeof sent === "string") return "edited_content" in received && received.edited_content === sent;
  return "edited_items" in received && sent.length === received.edited_items.length &&
    sent.every((item, index) => {
      const saved = received.edited_items[index];
      return saved.item_id === item.item_id && saved.body === item.body;
    });
}

function recoveredAdoption(
  snapshot: WorkspaceSessionSnapshot,
  action: AdoptionAction,
  editedContent: AdoptionEdit | undefined,
  discussionSubmissionId?: string,
): DecisionFeedback | null {
  // 转入对话保留原候选。核对实际提交与作者手改内容，不能只看对话里出现的提示。
  if (discussionSubmissionId && snapshot.transcript.some((entry) => {
    const intent = entry.author_adoption_intent;
    return entry.role === "user" &&
      entry.turn_id === discussionSubmissionId &&
      entry.submission_id === discussionSubmissionId &&
      Boolean(entry.agent_run_id) &&
      intent?.candidate_ref === "artifact:" + action.target_ref &&
      intent.source_turn_ref === action.source_turn_ref &&
      intent.action_id === action.action_id &&
      intent.action_type === action.action_type &&
      sameAuthorEdit(editedContent, intent.author_edit);
  })) {
    return adoptionFeedback("discussion_started");
  }

  const matches = (entry: AdoptionInboxEntry) =>
    entry.artifact_id === action.target_ref && entry.source_turn_ref === action.source_turn_ref;
  if (action.action_type === CandidateAction.close_candidate) {
    const pending = new Map(snapshot.inbox_pending_adoptions.map((item) => [item.artifact_id, item]));
    const complete = [action, ...(action.also_close ?? [])].every((choice) => {
      const original = pending.get(choice.target_ref);
      const attention = original?.author_attention;
      return original?.source_turn_ref === choice.source_turn_ref &&
        attention?.session_id === snapshot.session.id &&
        attention.action_id === choice.action_id && attention.action_type === CandidateAction.close_candidate &&
        attention.solution?.artifact_ref === action.solution?.artifact_ref &&
        attention.solution?.decision_ref === action.solution?.decision_ref;
    });
    return complete ? adoptionFeedback("closed") : null;
  }
  if (action.action_type === CandidateAction.defer_candidate || action.action_type === CandidateAction.resume_candidate ||
      action.action_type === CandidateAction.join_revision || action.action_type === CandidateAction.separate_revision) {
    const attention = snapshot.inbox_pending_adoptions.find(matches)?.author_attention;
    if (attention?.session_id === snapshot.session.id &&
        attention.action_id === action.action_id &&
        attention.action_type === action.action_type &&
        attention.deferred === (action.action_type === CandidateAction.defer_candidate)) {
      if(action.review){
        const batch=attention.review;
        if(!batch || batch.base!==action.review.base_id || batch.viewing!==action.target_ref ||
            !action.review.also.every(other=>snapshot.inbox_pending_adoptions.some(entry=>
              entry.artifact_id===other.target_ref&&entry.source_turn_ref===other.source_turn_ref&&
              entry.author_attention?.action_id===other.action_id&&entry.author_attention.review?.ref===batch.ref)))return null;
      }
      if (action.action_type === CandidateAction.join_revision) return adoptionFeedback("joined");
      if (action.action_type === CandidateAction.separate_revision) return adoptionFeedback("separated");
      return adoptionFeedback(attention.deferred ? "deferred" : "resumed");
    }
  }

  const resolved = snapshot.inbox_resolved_adoptions.find(matches);
  if (!resolved) return null;
  if (fulfilledByWork(resolved)) return adoptionFeedback("already_resolved");
  switch (resolved.adoption_status) {
    case CandidateStatus.ACCEPTED: return adoptionFeedback("adopted");
    case CandidateStatus.EDITED_ACCEPTED: return { ...noticeOnly(WORKBENCH.adoptionEditedNotice), resolved: "adopted" };
    case CandidateStatus.DISCARDED: return adoptionFeedback("discarded");
    default: return adoptionFeedback("already_resolved");
  }
}

export function submitAuthorDecision(
  client: QueryClient,
  scope: DecisionScope,
  action: AuthorDecisionAction,
  editedContent: AdoptionEdit | undefined,
  signal: AbortSignal,
  discussionSubmissionId?: string,
): Promise<DecisionFeedback | null> {
  if (signal.aborted) return Promise.resolve(null);
  const { channel, workId, sessionId, aroundTurnId } = scope;
  const correction = action.action_type === "remove_empty_chapter";
  const sessionKey = sessionFactsQuery(workId, sessionId, aroundTurnId, true).queryKey;
  const tocKey = workTocQuery(channel, workId).queryKey;
  const factKey = correction ? tocKey : sessionKey;
  const initialVersion = client.getQueryState(factKey)?.dataUpdateCount ?? 0;

  return new Promise((resolve) => {
    const transport = new AbortController();
    let finished = false;
    let result: TransportResult | null = null;
    let readVersion = initialVersion;
    let errorVersion = 0;
    let readInvalidated = false;
    let unsubscribe = () => {};

    const finish = (feedback: DecisionFeedback | null) => {
      if (finished) return;
      finished = true;
      unsubscribe();
      signal.removeEventListener("abort", abandon);
      transport.abort();
      resolve(feedback);
    };
    const abandon = () => finish(null);

    const inspect = () => {
      if (finished) return;
      const state = client.getQueryState(factKey);
      if (result && state?.isInvalidated) readInvalidated = true;
      const fresh =
        state?.status === "success" && state.fetchStatus === "idle" && !state.isInvalidated;
      if (fresh && state.dataUpdateCount > initialVersion) {
        if (correction) {
          const toc = client.getQueryData<TocData>(tocKey);
          if (
            toc?.work_id === workId &&
            !toc.volumes.some((volume) =>
              volume.chapters.some((chapter) =>
                chapter.available_actions.some(
                  (available) => available.action_id === action.action_id,
                ),
              ),
            )
          ) {
            finish(correctionFeedback(result, true));
            return;
          }
        } else {
          const head = client.getQueryData<SessionPages>(sessionKey)?.pages[0];
          if (head && "inbox_resolved_adoptions" in head &&
              head.work_id === workId && head.session.id === sessionId) {
            const feedback = recoveredAdoption(head, action, editedContent, discussionSubmissionId);
            if (feedback) {
              finish(feedback);
              return;
            }
          }
        }
      }
      if (!result || !readInvalidated) return;
      // A new successful read or a real read failure ends reconciliation.
      // A still-pending candidate never proves that an interrupted action failed.
      if (
        (fresh && state.dataUpdateCount > readVersion) ||
        (state?.status === "error" &&
          state.fetchStatus === "idle" &&
          state.errorUpdateCount > errorVersion)
      ) {
        finish(receiptFeedback(result, correction));
      }
    };

    const settleTransport = (outcome: TransportResult) => {
      if (finished) return;
      result = outcome;
      const state = client.getQueryState(factKey);
      readVersion = state?.dataUpdateCount ?? 0;
      errorVersion = state?.errorUpdateCount ?? 0;
      readInvalidated = state?.isInvalidated === true;
      inspect();
      if (finished) return;
      // A live connection can explicitly reconcile a missed notification or a
      // rejected action. Rejoin already invalidates and reads the same facts.
      if (channel.state === "joined") {
        void refreshSessionFacts(client, workId);
        void refreshWorkFacts(client, workId);
      }
    };

    unsubscribe = client.getQueryCache().subscribe(inspect);
    signal.addEventListener("abort", abandon, { once: true });
    void sendAuthorAction(channel, action, editedContent, transport.signal, discussionSubmissionId).then(
      (receipt) => settleTransport({ receipt }),
      (error: unknown) => settleTransport({ reason: agentCommandErrorReason(error) }),
    );
  });
}
