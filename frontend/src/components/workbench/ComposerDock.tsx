// Design: docs/design/ui/41-workbench-layout.md §6.3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import type { RefObject } from "react";
import { Send, Square } from "lucide-react";
import type { AgentRuntimeState } from "../../lib/schemas";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { COMMON, WORKBENCH } from "../../lib/copy";
import { isImeComposing } from "../../lib/ime";
import { Banner, Button } from "../ui";
import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import styles from "./ComposerDock.module.css";

type QuestionAction = NonNullable<WireTurnResult["available_actions"]>[number];

export interface ComposerDockProps {
  composerRef: RefObject<HTMLTextAreaElement | null>;
  inputText: string;
  onInputChange: (value: string) => void;
  statusNotice: string | null;
  runtimeNotice: string | null;
  onDismissStatusNotice: () => void;
  openQuestionTurn: WireTurnResult | null;
  readOnlySession: boolean;
  socketConnected: boolean;
  isRunning: boolean;
  isCancelling: boolean;
  sending: boolean;
  canSend: boolean;
  compactionState: Extract<AgentRuntimeState, { operation_kind: "compaction" }> | null;
  canCompact: boolean;
  onCompact: () => void;
  onSend: (answer?: { actionId: string; candidateRef?: string | null; text: string }) => void;
  onCancel: () => void;
  onStartNewDiscussion: () => void;
}

export function ComposerDock({
  composerRef,
  inputText,
  onInputChange,
  statusNotice,
  runtimeNotice,
  onDismissStatusNotice,
  openQuestionTurn,
  readOnlySession,
  socketConnected,
  isRunning,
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
  const notice = statusNotice ?? compactionNotice ?? runtimeNotice;

  return (
    <div className={styles.dock}>
      <div className={styles.inner}>
        {notice && (
          <Banner
            tone={runtimeNotice && !statusNotice ? "danger" : "info"}
            onDismiss={statusNotice ? onDismissStatusNotice : undefined}
            dismissLabel={COMMON.dismissNotice}
          >
            {notice}
          </Banner>
        )}

        {openQuestionTurn && !readOnlySession && (
          <AgentRunAnswerPrompt
            result={openQuestionTurn}
            disabled={sending || !canSend}
            onAnswer={(action: QuestionAction, text: string) =>
              onSend({
                actionId: action.action_id,
                candidateRef: action.candidate_ref,
                text,
              })
            }
            onStartNewDiscussion={onStartNewDiscussion}
            onAbandon={onCancel}
          />
        )}

        <div className={styles.composerCard}>
          <textarea
            ref={composerRef}
            className={styles.inputBox}
            rows={2}
            disabled={readOnlySession || !socketConnected || isCancelling}
            value={inputText}
            placeholder={
              openQuestionTurn
                ? WORKBENCH.composerAnswerPlaceholder
                : isRunning
                  ? WORKBENCH.creationSupplementHint
                  : WORKBENCH.composerDefaultPlaceholder
            }
            onChange={(event) => onInputChange(event.target.value)}
            onKeyDown={(event) => {
              if (event.key === "Enter" && !event.shiftKey && !isImeComposing(event)) {
                event.preventDefault();
                onSend();
              }
            }}
          />
          <div className={styles.footer}>
            <span className={styles.hint}>{WORKBENCH.composerShortcutHint}</span>
            <div className={styles.actions}>
              {!readOnlySession && !isCompacting && !isRunning && !openQuestionTurn && (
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
              {!readOnlySession && (isRunning || isCompacting) ? (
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
              <Button
                variant="primary"
                size="sm"
                loading={sending}
                disabled={!canSend || sending || isCancelling || inputText.trim() === ""}
                leadingIcon={<Send size={13} aria-hidden="true" />}
                onClick={() => onSend()}
              >
                {isRunning ? WORKBENCH.creationSupplement : WORKBENCH.creationSend}
              </Button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
