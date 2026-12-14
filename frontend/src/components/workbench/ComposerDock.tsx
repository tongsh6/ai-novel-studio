// Design: docs/design/ui/41-workbench-layout.md §6.3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { useId, type RefObject } from "react";
import type { OriginalOffer } from "../../lib/authorDecision";
import { OriginalDraftsAction, OriginalDraftsNotice } from "../shared/OriginalDrafts";
import { Send, Square } from "lucide-react";
import type { AgentRuntimeState, CreationTarget } from "../../lib/schemas";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { DRAFT_REVIEW, COMMON, WORKBENCH } from "../../lib/copy";
import { isImeComposing } from "../../lib/ime";
import { Banner, Button } from "../ui";
import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import { DraftReviewPanel, type ReviewProps } from "./DraftReviewPanel";
import styles from "./ComposerDock.module.css";

type QuestionAction = NonNullable<WireTurnResult["available_actions"]>[number];

export interface ComposerDockProps {
  manuscripts?: ReviewProps;
  composerRef: RefObject<HTMLTextAreaElement | null>;
  inputText: string;
  creationTarget: CreationTarget | null;
  onInputChange: (value: string) => void;
  statusNotice: string | null;
  originals?: OriginalOffer[];
  onCloseOriginals?: (selection: OriginalOffer[]) => void;
  runtimeNotice: string | null;
  onDismissStatusNotice: () => void;
  openQuestions: {
    result: WireTurnResult;
    waiting: boolean;
    showQuestion: boolean;
    reply: string;
  }[];
  onQuestionReplyChange: (questionRef: string, text: string) => void;
  readOnlySession: boolean;
  socketConnected: boolean;
  runLive: boolean;
  isCancelling: boolean;
  sending: boolean;
  canSend: boolean;
  compactionState: Extract<AgentRuntimeState, { operation_kind: "compaction" }> | null;
  canCompact: boolean;
  onCompact: () => void;
  onSend: (answer?: {
    questionRef: string;
    actionId: string;
    candidateRef?: string | null;
    text: string;
  }) => void;
  onCancel: () => void;
  onStartNewDiscussion: () => void;
}

export function ComposerDock({
  manuscripts,
  composerRef,
  inputText,
  creationTarget,
  onInputChange,
  statusNotice,
  originals = [],
  onCloseOriginals,
  runtimeNotice,
  onDismissStatusNotice,
  openQuestions,
  onQuestionReplyChange,
  readOnlySession,
  socketConnected,
  runLive,
  isCancelling,
  sending,
  canSend,
  compactionState,
  canCompact,
  onCompact,
  onSend,
  onCancel,
  onStartNewDiscussion,
}: ComposerDockProps) {
  const isCompacting = compactionState?.runtime_live === true;
  const compactionNotice = isCompacting
    ? isCancelling
      ? WORKBENCH.compactSessionStopping
      : WORKBENCH.compactSessionRunning
    : compactionState?.operation_result
      ? WORKBENCH.compactSessionResults[compactionState.operation_result]
      : null;
  const review = statusNotice && originals.length > 0 ? onCloseOriginals : undefined;
  const notice = review ? (
    <OriginalDraftsNotice offers={originals} />
  ) : (
    (statusNotice ?? compactionNotice ?? runtimeNotice)
  );
  const positionHint = creationTarget
    ? WORKBENCH.creationPositionHint(creationTarget.relative_position)
    : null;
  const positionHintId = useId();
  const required = openQuestions.find(({ result }) => result.author_question?.later_ref);
  const laterRef = required?.result.author_question?.later_ref;
  const mustReview = required?.result.author_question?.answer_scope ? laterRef : undefined;
  const controller = manuscripts?.controller;
  const location = controller?.reading;
  const previous = location && controller?.book.get(location.viewing);
  const canReview = !openQuestions.length && previous;
  const reviewing = mustReview || (canReview && !controller?.minimized);

  return (
    <div className={styles.dock} data-review={!!reviewing}>
      <div className={styles.inner}>
        {notice && (
          <Banner
            tone={runtimeNotice && !statusNotice ? "danger" : "info"}
            action={review ? <OriginalDraftsAction offers={originals} onClose={review} /> : null}
            onDismiss={statusNotice ? onDismissStatusNotice : undefined}
            dismissLabel={COMMON.dismissNotice}
          >
            {notice}
          </Banner>
        )}

        {canReview && controller?.minimized && location && (
          <div>
            <Button size="sm" onClick={() => controller.show(location)}>
              {DRAFT_REVIEW.review} · {controller.book.title(previous)} ·{" "}
              {controller.book.label(previous)}
            </Button>
          </div>
        )}
        {manuscripts?.controller.error && <span role="alert">{DRAFT_REVIEW.saveFailed}</span>}
        {reviewing && manuscripts && (
          <DraftReviewPanel
            key={mustReview ?? manuscripts.workId}
            {...manuscripts}
            required={mustReview}
          />
        )}
        {!readOnlySession && openQuestions.length > 0 && (
          <div className={required ? styles.requiredQuestion : styles.questions}>
            {(required ? [required] : openQuestions).map(
              ({ result, waiting, showQuestion, reply }) => (
                <AgentRunAnswerPrompt
                  key={result.author_question!.question_ref}
                  result={result}
                  waiting={waiting}
                  showQuestion={showQuestion}
                  reply={reply}
                  onReplyChange={(text) =>
                    onQuestionReplyChange(result.author_question!.question_ref, text)
                  }
                  disabled={sending || !canSend || isCancelling || (!!required && !waiting)}
                  onAnswer={(action: QuestionAction, text: string) =>
                    onSend({
                      questionRef: result.author_question!.question_ref,
                      actionId: action.action_id,
                      candidateRef: action.candidate_ref,
                      text,
                    })
                  }
                />
              ),
            )}
          </div>
        )}

        {(!reviewing || required) && (
          <div className={required ? styles.answerControls : styles.composerCard}>
            {positionHint && (
              <p id={positionHintId} className={styles.positionHint}>
                {positionHint}
              </p>
            )}
            {!required && (
              <textarea
                ref={composerRef}
                aria-describedby={positionHint ? positionHintId : undefined}
                className={styles.inputBox}
                rows={2}
                disabled={readOnlySession || !socketConnected || isCancelling}
                value={inputText}
                placeholder={
                  runLive ? WORKBENCH.creationSupplementHint : WORKBENCH.composerDefaultPlaceholder
                }
                onChange={(event) => onInputChange(event.target.value)}
                onKeyDown={(event) => {
                  if (event.key === "Enter" && !event.shiftKey && !isImeComposing(event)) {
                    event.preventDefault();
                    onSend();
                  }
                }}
              />
            )}
            <div className={styles.footer}>
              <span className={styles.hint}>
                {required ? WORKBENCH.laterPauseHint : WORKBENCH.composerShortcutHint}
              </span>
              <div className={styles.actions}>
                {!readOnlySession && !isCompacting && !runLive && (
                  <Button
                    variant="ghost"
                    size="sm"
                    title={WORKBENCH.compactSessionHint}
                    disabled={!canCompact}
                    onClick={onCompact}
                  >
                    {WORKBENCH.compactSession}
                  </Button>
                )}
                {!readOnlySession && openQuestions.length > 0 && (
                  <Button variant="ghost" size="sm" onClick={onStartNewDiscussion}>
                    {WORKBENCH.authorQuestionAnswerModeNewDiscussion}
                  </Button>
                )}
                {!readOnlySession && (runLive || isCompacting) ? (
                  <Button
                    variant="danger"
                    size="sm"
                    aria-label={
                      isCompacting ? WORKBENCH.compactSessionStop : WORKBENCH.creationStopLabel
                    }
                    disabled={isCancelling}
                    leadingIcon={<Square size={12} aria-hidden="true" />}
                    onClick={onCancel}
                  >
                    {isCancelling
                      ? WORKBENCH.creationStopping
                      : isCompacting
                        ? WORKBENCH.compactSessionStop
                        : WORKBENCH.creationStop}
                  </Button>
                ) : null}
                {!required && (
                  <Button
                    variant="primary"
                    size="sm"
                    loading={sending}
                    disabled={!canSend || sending || isCancelling || inputText.trim() === ""}
                    leadingIcon={<Send size={13} aria-hidden="true" />}
                    onClick={() => onSend()}
                  >
                    {runLive ? WORKBENCH.creationSupplement : WORKBENCH.creationSend}
                  </Button>
                )}
              </div>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
