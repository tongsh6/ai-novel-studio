// Design: docs/design/ui/41-workbench-layout.md §6.3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import type { AnswerProgress } from "../../lib/agentRunStateWire";
import { useId, useState, type RefObject } from "react";
import type { OriginalOffer } from "../../lib/authorDecision";
import { OriginalDraftsAction, OriginalDraftsNotice } from "../shared/OriginalDrafts";

import { Ellipsis, Send, Square } from "lucide-react";
import type {
  AdoptionInboxEntry,
  AgentRuntimeState,
  CreationTarget,
  QuestionWait,
} from "../../lib/schemas";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { MATERIALS, COMMON, WORKBENCH } from "../../lib/copy";
import { isImeComposing } from "../../lib/ime";
import {
  Banner,
  Button,
  IconButton,
  DropdownMenu,
  DropdownMenuTrigger,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuSeparator,
} from "../ui";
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

function QuestionMenu({
  busy,
  changeGoal,
  startDiscussion,
  stop,
  required,
}: {
  busy: boolean;
  changeGoal: () => void;
  startDiscussion: () => void;
  stop?: () => void;
  required: boolean;
}) {
  const [open, setOpen] = useState(false);
  return (
    <DropdownMenu open={open} onOpenChange={setOpen}>
      <DropdownMenuTrigger>
        <IconButton
          label={WORKBENCH.questionMore}
          onClick={(event) => {
            // 菜单已处理指针和按键。系统辅助功能也能直接激活按钮。
            if (event.detail === 0) setOpen(true);
          }}
        >
          <Ellipsis size={16} aria-hidden="true" />
        </IconButton>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end">
        <DropdownMenuItem disabled={busy} onSelect={changeGoal}>
          {WORKBENCH.changeGoal}
        </DropdownMenuItem>
        <DropdownMenuItem onSelect={startDiscussion}>
          {WORKBENCH.authorQuestionAnswerModeNewDiscussion}
        </DropdownMenuItem>
        {stop && (
          <>
            <DropdownMenuSeparator />
            <DropdownMenuItem disabled={busy} onSelect={stop}>
              {required ? WORKBENCH.stopAndKeepQuestion : WORKBENCH.creationStopLabel}
            </DropdownMenuItem>
          </>
        )}
      </DropdownMenuContent>
    </DropdownMenu>
  );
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
  // 只有作者主动打开原件才占用阅读区。读哪份稿不会改写题目或答复。
  const reading = recovery ? undefined : controller?.reading;
  const readingQuestion = !!reading && questionRefs.includes(reading);
  const [folded, setFolded] = useState<{ question: string; reading: string }>();
  const reopen =
    folded && folded.question === ref && questionRefs.includes(folded.reading)
      ? folded.reading
      : questionRefs[0];
  const material = controller?.material;
  const attached = material && availableMaterial(material, draftSources);
  const blocked = !!material && (!attached || runLive);
  const materialsReady = questionRefs.every((ref) => draftSources?.has(ref));

  return (
    <div className={styles.dock} data-reading={!!reading}>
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
        {reading && (
          <MaterialReader
            active={reading}
            onClose={() => {
              if (ref && readingQuestion) setFolded({ question: ref, reading });
              controller?.open();
            }}
            question={readingQuestion}
            refs={questionRefs}
            sources={draftSources}
            context={manuscripts}
            allowQuote={!readOnlySession && !runLive && !answering && !sending}
          />
        )}
        {answering && current && ref && (
          <div className={styles.requiredQuestion}>
            <AgentRunAnswerPrompt
              key={ref}
              tools={
                <>
                  {!materialsReady && <span role="status">{MATERIALS.questionUnavailable}</span>}
                  {materialsReady && questionRefs.length > 0 && !readingQuestion && (
                    <Button
                      size="sm"
                      variant="ghost"
                      disabled={!controller?.ready}
                      onClick={() => controller?.open(reopen)}
                    >
                      {questionRefs.length === 1
                        ? MATERIALS.original
                        : MATERIALS.originals(questionRefs.length)}
                    </Button>
                  )}
                  {onSkip && (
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
                  {runLive && !current.waiting && (
                    <IconButton
                      label={WORKBENCH.creationStopLabel}
                      disabled={isCancelling}
                      onClick={onCancel}
                    >
                      <Square size={12} aria-hidden="true" />
                    </IconButton>
                  )}
                  <QuestionMenu
                    busy={sending || isCancelling}
                    changeGoal={changeGoal}
                    startDiscussion={onStartNewDiscussion}
                    stop={runLive && current.waiting ? onCancel : undefined}
                    required={!!required}
                  />
                </>
              }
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

        {!answering && (
          <div className={mainInput ? styles.composerCard : undefined}>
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
        )}
      </div>
    </div>
  );
}
