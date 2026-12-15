// Design: docs/design/ui/41-workbench-layout.md §6.3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import type { AnswerProgress } from "../../lib/agentRunStateWire";
import { useId, useState, type RefObject } from "react";
import type { OriginalOffer } from "../../lib/authorDecision";
import { OriginalDraftsAction, OriginalDraftsNotice } from "../shared/OriginalDrafts";

import { Send, Square } from "lucide-react";
import type {
  AdoptionInboxEntry,
  AgentRuntimeState,
  CreationTarget,
  QuestionWait,
} from "../../lib/schemas";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { MATERIALS, COMMON, WORKBENCH } from "../../lib/copy";
import { isImeComposing } from "../../lib/ime";
import { Banner, Button } from "../ui";
import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import { MaterialReader, type ReaderContext } from "./MaterialReader";
import { availableMaterial, label } from "../../lib/manuscript";
import styles from "./ComposerDock.module.css";

type QuestionAction = NonNullable<WireTurnResult["available_actions"]>[number];

export interface ComposerDockProps {
  manuscripts?: ReaderContext;
  draftSources?: ReadonlyMap<string, AdoptionInboxEntry>;
  recovery?: QuestionWait & { reply: string; resume: () => void };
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
    progress?: AnswerProgress;
    reply: string;
  }[];
  onSkip?: () => void;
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

// 保持明确的输入对象。未接回问题时没有旧答复动作，改做别的也须由作者明示。
function useQuestionFocus(
  openQuestions: ComposerDockProps["openQuestions"],
  recovery: ComposerDockProps["recovery"],
  readOnlySession: boolean,
) {
  const [changing, setChanging] = useState<string | null>(null);
  const current = openQuestions[0];
  const required = current?.result.author_question?.later_ref ? current : undefined;
  const ref = recovery?.origin_ref ?? current?.result.author_question?.question_ref;
  const changingGoal = !!ref && changing === ref;
  const answering = !!ref && !readOnlySession && !changingGoal && !recovery;
  const mainInput = !answering && (!recovery || changingGoal);
  const changeGoal = () => setChanging(changingGoal ? null : (ref ?? null));
  let hint: string | null = null;
  if (changingGoal) hint = WORKBENCH.replaceGoalHint;
  else if (mainInput) hint = WORKBENCH.composerShortcutHint;
  else if (answering && required) hint = WORKBENCH.laterPauseHint;
  return {
    current,
    required,
    ref,
    changingGoal,
    answering,
    changeGoal,
    mainInput,
    hint,
  };
}

export function ComposerDock({
  recovery,
  manuscripts,
  draftSources,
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
  onSkip,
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
  const { current, required, ref, changingGoal, answering, changeGoal, mainInput, hint } =
    useQuestionFocus(openQuestions, recovery, readOnlySession);
  const controller = manuscripts?.controller;
  const questionRefs = answering ? (current?.result.author_question?.material_refs ?? []) : [];
  const materialRefs = questionRefs.length
    ? questionRefs
    : !recovery && controller?.reading
      ? [controller.reading]
      : [];
  const material = controller?.material;
  const attached = material && availableMaterial(material, draftSources);
  const blocked = !!material && (!attached || runLive);
  const materialsReady = questionRefs.every((ref) => draftSources?.has(ref));

  return (
    <div className={styles.dock} data-reading={materialRefs.length > 0}>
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

        {controller?.error && <span role="alert">{MATERIALS.saveFailed}</span>}
        {recovery && !changingGoal && (
          <section className={styles.recovery}>
            <strong>
              {recovery.changed ? WORKBENCH.revisitQuestion : WORKBENCH.resumeQuestion}
            </strong>
            <div>{recovery.question}</div>
            {recovery.reply && (
              <div className={styles.previousReply}>
                {WORKBENCH.unsentReply} · {recovery.reply}
              </div>
            )}
            {recovery.changed && <span>{WORKBENCH.recheckHint}</span>}
            <div className={styles.footer}>
              <Button
                size="sm"
                variant="primary"
                disabled={!canSend || sending || isCancelling}
                onClick={recovery.resume}
              >
                {recovery.changed ? WORKBENCH.recheckQuestion : WORKBENCH.resumeAnswer}
              </Button>
            </div>
          </section>
        )}
        {materialRefs.length > 0 && (
          <MaterialReader
            key={questionRefs.length ? ref : "reading"}
            question={questionRefs.length > 0}
            refs={materialRefs}
            sources={draftSources}
            context={manuscripts}
            allowQuote={!readOnlySession && !runLive && !answering && !sending}
          />
        )}
        {answering && current && ref && (
          <div className={styles.requiredQuestion}>
            <AgentRunAnswerPrompt
              key={ref}
              result={current.result}
              waiting={current.waiting}
              progress={current.progress}
              reply={current.reply}
              onReplyChange={(text) =>
                onQuestionReplyChange(current.result.author_question?.origin_ref ?? ref, text)
              }
              disabled={
                sending ||
                !canSend ||
                isCancelling ||
                !materialsReady ||
                (!!required && !current.waiting)
              }
              onAnswer={(action: QuestionAction, text: string) =>
                onSend({
                  questionRef: ref,
                  actionId: action.action_id,
                  candidateRef: action.candidate_ref,
                  text,
                })
              }
            />
          </div>
        )}

        <div className={!mainInput ? styles.answerControls : styles.composerCard}>
          {mainInput && material && controller && (
            <div className={styles.attachment}>
              <span>
                {attached
                  ? label(attached) + (material.byte_range ? " · " + MATERIALS.excerpt : "")
                  : MATERIALS.unavailable}
              </span>
              {attached && (
                <label>
                  <input
                    type="checkbox"
                    checked={!!material.read_only}
                    onChange={(ev) =>
                      controller.attach({ ...material, read_only: ev.target.checked })
                    }
                  />
                  {MATERIALS.readOnly}
                </label>
              )}
              <Button variant="ghost" size="sm" onClick={() => controller.attach()}>
                {MATERIALS.remove}
              </Button>
            </div>
          )}
          {positionHint && (
            <p id={positionHintId} className={styles.positionHint}>
              {positionHint}
            </p>
          )}
          {mainInput && (
            <textarea
              ref={composerRef}
              aria-describedby={positionHint ? positionHintId : undefined}
              className={styles.inputBox}
              rows={2}
              disabled={
                controller?.ready === false || readOnlySession || !socketConnected || isCancelling
              }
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
            <span className={styles.hint}>{hint}</span>
            <div className={styles.actions}>
              {!readOnlySession && !recovery && !isCompacting && !runLive && (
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
              {answering && onSkip && (
                <Button
                  size="sm"
                  variant="ghost"
                  title={WORKBENCH.skipQuestionHint}
                  disabled={sending || !canSend || isCancelling}
                  onClick={onSkip}
                >
                  {WORKBENCH.skipQuestion}
                </Button>
              )}
              {ref && !readOnlySession && (
                <Button
                  size="sm"
                  variant="ghost"
                  disabled={sending || isCancelling}
                  onClick={changeGoal}
                >
                  {changingGoal ? WORKBENCH.returnToQuestion : WORKBENCH.changeGoal}
                </Button>
              )}
              {!readOnlySession && (recovery || openQuestions.length > 0) && (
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
              {mainInput && (
                <Button
                  variant="primary"
                  size="sm"
                  loading={sending}
                  disabled={
                    blocked || !canSend || sending || isCancelling || inputText.trim() === ""
                  }
                  leadingIcon={<Send size={13} aria-hidden="true" />}
                  onClick={() => onSend()}
                >
                  {runLive ? WORKBENCH.creationSupplement : WORKBENCH.creationSend}
                </Button>
              )}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
