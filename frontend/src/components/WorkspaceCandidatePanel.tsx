// Design: docs/design/ui/41-workbench-layout.md §3 (candidate discussion)
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi), 41§3.1-candidate-discussion-collapsed (oFt1j)
import { BookOpen, Check, ChevronDown, MessageCircle } from "lucide-react";
import { findCandidateAvailableAction } from "../lib/candidateSelection";
import { WORKBENCH, candidateDiscussionCollapsedText } from "../lib/copy";
import type { CandidateDirection } from "../lib/schemas";
import type { WireTurnResult as TurnResult } from "../lib/turnResultWire";
import type { AvailableActionLike } from "../lib/workbenchActions";
import styles from "./WorkspaceChat.module.css";

export interface WorkspaceCandidatePanelProps {
  turnResult: TurnResult;
  candidates: CandidateDirection[];
  loading: boolean;
  socketConnected: boolean;
  continuedCandidateRef?: string | null;
  onCandidateContinue: (turnResult: TurnResult, candidate: CandidateDirection) => void;
  onCandidateAdopt: (turnResult: TurnResult, action: AvailableActionLike) => void;
}

export function WorkspaceCandidatePanel({
  turnResult,
  candidates,
  loading,
  socketConnected,
  continuedCandidateRef = null,
  onCandidateContinue,
  onCandidateAdopt,
}: WorkspaceCandidatePanelProps) {
  const continuedCandidate =
    candidates.find((candidate) => candidate.direction_id === continuedCandidateRef) ?? null;

  const panelContent = (
    <>
      <div className={styles.candidateHeader}>{WORKBENCH.candidatePanelTitle}</div>
      <div className={styles.candidateList}>
        {candidates.map((candidate) => {
          const candidateAction = findCandidateAvailableAction({
            availableActions: turnResult.available_actions ?? [],
            candidate,
            sourceTurnRef: turnResult.turn_id,
          });
          const unavailableReason = candidateAction?.disabled_reason ?? WORKBENCH.actionUnavailable;
          const adoptionUnavailable =
            !candidateAction || candidateAction.enabled === false || !socketConnected;

          return (
            <div key={candidate.direction_id} className={styles.candidateCard}>
              <div className={styles.candidateTitle}>{candidate.title}</div>
              <div className={styles.candidatePitch}>{candidate.pitch}</div>
              {candidate.tone_tags && candidate.tone_tags.length > 0 && (
                <div className={styles.candidateTags}>
                  {candidate.tone_tags.map((tag) => (
                    <span key={tag} className={styles.tag}>
                      {tag}
                    </span>
                  ))}
                </div>
              )}
              <div className={styles.candidateActions}>
                <button
                  className={styles.candidateButton}
                  disabled={loading || !socketConnected}
                  title={
                    !socketConnected
                      ? WORKBENCH.actionUnavailable
                      : WORKBENCH.candidateContinueTitle
                  }
                  onClick={() => {
                    if (!socketConnected) return;
                    onCandidateContinue(turnResult, candidate);
                  }}
                >
                  <MessageCircle size={14} aria-hidden="true" />
                  <span>{WORKBENCH.candidateContinueLabel}</span>
                </button>
                {candidateAction && (
                  <button
                    className={styles.candidateButton}
                    disabled={loading || adoptionUnavailable}
                    title={adoptionUnavailable ? unavailableReason : WORKBENCH.candidateAdoptTitle}
                    onClick={() => {
                      if (candidateAction.enabled === false) return;
                      onCandidateAdopt(turnResult, candidateAction);
                    }}
                  >
                    <BookOpen size={14} aria-hidden="true" />
                    <span>{WORKBENCH.candidateAdoptLabel}</span>
                  </button>
                )}
              </div>
            </div>
          );
        })}
      </div>
    </>
  );

  if (continuedCandidate) {
    return (
      <details className={styles.candidatePanel}>
        <summary className={styles.candidateCollapsedSummary}>
          <span className={styles.candidateCollapsedStatus}>
            <Check size={16} aria-hidden="true" />
            <span>{candidateDiscussionCollapsedText(continuedCandidate.title)}</span>
          </span>
          <span className={styles.candidateCollapsedDisclosure}>
            <span>{WORKBENCH.candidateCollapsedExpandLabel}</span>
            <ChevronDown size={14} aria-hidden="true" />
          </span>
        </summary>
        <div className={styles.candidateExpandedBody}>{panelContent}</div>
      </details>
    );
  }

  return <div className={styles.candidatePanel}>{panelContent}</div>;
}
