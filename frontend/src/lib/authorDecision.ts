// Design: 07 §2.6 / B46. A local wait consumes the existing committed facts;
// it is neither another adoption state nor permission to replay a command.
import type { InfiniteData, QueryClient } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { WORKBENCH } from "./copy";
import { workTocQuery } from "./readingProjectionQuery";
import type { AdoptionEdit, AuthorActionResult, AuthorDecisionAction, TocData } from "./schemas";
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

function receiptNotice(result: TransportResult, correction: boolean): string {
  if ("reason" in result) {
    return correction
      ? WORKBENCH.structureCorrectionFailureNotice(result.reason)
      : WORKBENCH.adoptionFailureNotice(result.reason);
  }
  if (!result.receipt.received)
    return correction ? WORKBENCH.structureCorrectionUnknown : WORKBENCH.adoptionUnknownNotice;
  const status = result.receipt.action_status;
  if (correction)
    return status === "corrected"
      ? WORKBENCH.structureCorrectionSucceeded
      : WORKBENCH.structureCorrectionUnknown;
  if (status === "adopted") return WORKBENCH.adoptionAdoptedNotice;
  if (status === "discarded") return WORKBENCH.adoptionDiscardedNotice;
  if (status === "deferred") return WORKBENCH.adoptionDeferredNotice;
  if (status === "resumed") return WORKBENCH.adoptionResumedNotice;
  if (status === "closed") return WORKBENCH.adoptionClosedNotice;
  if (status === "discussion_required") return WORKBENCH.adoptionDiscussionRequired;
  if (status === "discussion_started") return WORKBENCH.adoptionDiscussionStarted;
  return status === "already_resolved"
    ? WORKBENCH.adoptionAlreadyResolvedNotice
    : WORKBENCH.adoptionUnknownNotice;
}

/** Wait for this actual decision or the authoritative read that supersedes its transport wait. */
export function submitAuthorDecision(
  client: QueryClient,
  scope: DecisionScope,
  action: AuthorDecisionAction,
  editedContent: AdoptionEdit | undefined,
  signal: AbortSignal,
  discussionSubmissionId?: string,
): Promise<string | null> {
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

    const finish = (notice: string | null) => {
      if (finished) return;
      finished = true;
      unsubscribe();
      signal.removeEventListener("abort", abandon);
      transport.abort();
      resolve(notice);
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
            // The current directory proves the old action has ended, not who
            // changed it. Only a real successful receipt proves this correction.
            const notice = result
              ? receiptNotice(result, true)
              : WORKBENCH.structureCorrectionUnknown;
            finish(
              notice === WORKBENCH.structureCorrectionUnknown
                ? WORKBENCH.structureCorrectionUnavailable
                : notice,
            );
            return;
          }
        } else {
          const head = client.getQueryData<SessionPages>(sessionKey)?.pages[0];
          const snapshot = head && "inbox_resolved_adoptions" in head ? head : null;
          // A transferred adoption is a committed author input, not a resolved candidate.
          if (
            discussionSubmissionId &&
            snapshot?.work_id === workId &&
            snapshot.session.id === sessionId &&
            snapshot.transcript.some((entry) => {
              const intent = entry.author_adoption_intent;
              return (
                entry.role === "user" &&
                entry.turn_id === discussionSubmissionId &&
                entry.submission_id === discussionSubmissionId &&
                Boolean(entry.agent_run_id) &&
                intent != null &&
                intent.candidate_ref === "artifact:" + action.target_ref &&
                intent.source_turn_ref === action.source_turn_ref &&
                intent.action_id === action.action_id &&
                intent.action_type === action.action_type &&
                (typeof editedContent === "string"
                  ? intent.author_edit?.edited_content === editedContent
                  : editedContent === undefined && intent.author_edit === undefined)
              );
            })
          ) {
            finish(WORKBENCH.adoptionDiscussionStarted);
            return;
          }
          // A real attention receipt is distinct from the literary decision.
          if (action.action_type === "defer_candidate" || action.action_type === "resume_candidate" || action.action_type === "close_candidate") {
            const attention = snapshot?.inbox_pending_adoptions.find(
              (entry) => entry.artifact_id === action.target_ref &&
                entry.source_turn_ref === action.source_turn_ref,
            )?.author_attention;
            if (snapshot?.work_id === workId && snapshot.session.id === sessionId &&
                attention?.session_id === sessionId && attention.action_id === action.action_id &&
                attention.action_type === action.action_type &&
                attention.deferred === (action.action_type === "defer_candidate") &&
                (action.action_type !== "close_candidate" ||
                  (attention.solution?.artifact_ref === action.solution?.artifact_ref &&
                   attention.solution?.decision_ref === action.solution?.decision_ref))) {
              finish(action.action_type === "close_candidate" ? WORKBENCH.adoptionClosedNotice
                : attention.deferred ? WORKBENCH.adoptionDeferredNotice : WORKBENCH.adoptionResumedNotice);
              return;
            }
          }
          const resolved = snapshot?.inbox_resolved_adoptions.find(
            (entry) =>
              entry.artifact_id === action.target_ref &&
              entry.source_turn_ref === action.source_turn_ref,
          );
          if (snapshot?.work_id === workId && snapshot.session.id === sessionId && resolved) {
            finish(
              resolved.adoption_status === "ACCEPTED"
                ? WORKBENCH.adoptionAdoptedNotice
                : resolved.adoption_status === "EDITED_ACCEPTED"
                  ? WORKBENCH.adoptionEditedNotice
                  : resolved.adoption_status === "DISCARDED"
                    ? WORKBENCH.adoptionDiscardedNotice
                    : WORKBENCH.adoptionAlreadyResolvedNotice,
            );
            return;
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
        finish(receiptNotice(result, correction));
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
