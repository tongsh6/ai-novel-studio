// Design: docs/design/ui/41-workbench-layout.md §6.3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
import type { AnswerProgress } from "../../lib/agentRunStateWire";
import { useId, useState, type RefObject } from "react";

import { Send, Square } from "lucide-react";
import type {
  AdoptionInboxEntry,
  AgentRuntimeState,
  CreationTarget,
  QuestionWait,
  ContentEdit,
  ProfileEdit,
  ProfileEditSubmission,
  WorkProfileDraftFields,
  DesignFields,
  OutlineEdit,
  VolumePlan,
  MaterialReference,
} from "../../lib/schemas";
import { CharacterProfileFieldsSchema, WorkProfileDraftFieldsSchema } from "../../lib/schemas";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { MATERIALS, COMMON, WORKBENCH } from "../../lib/copy";
import { isImeComposing } from "../../lib/ime";
import { Banner, Button, IconButton } from "../ui";
import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import { MaterialReader, type ReaderContext } from "./MaterialReader";
import {
  availableMaterial,
  label,
  materialReference,
  validVolume,
  volumePlan,
} from "../../lib/manuscript";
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
  runtimeNotice: string | null;
  onDismissStatusNotice: () => void;
  waitingForAnswer?: boolean;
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
  canAnswer?: boolean;
  compactionState: Extract<AgentRuntimeState, { operation_kind: "compaction" }> | null;
  canCompact: boolean;
  onCompact: () => void;
  onSend: (
    answer?: {
      questionRef: string;
      actionId: string;
      candidateRef?: string | null;
      contentEdit?: ContentEdit;
      profileEdit?: ProfileEditSubmission;
      outlineEdit?: OutlineEdit;
      text: string;
    },
    material?: MaterialReference,
  ) => void;
  onCancel: () => void;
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
  runtimeNotice,
  onDismissStatusNotice,
  openQuestions,
  waitingForAnswer,
  onQuestionReplyChange,
  onSkip,
  readOnlySession,
  socketConnected,
  runLive,
  isCancelling,
  sending,
  canSend,
  canAnswer = canSend,
  compactionState,
  canCompact,
  onCompact,
  onSend,
  onCancel,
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
  const positionHint = creationTarget
    ? WORKBENCH.creationPositionHint(creationTarget.relative_position)
    : null;
  const positionHintId = useId();
  const current = recovery || readOnlySession ? undefined : openQuestions[0];
  const ref = current?.result.author_question?.question_ref;
  const required = !!current?.result.author_question?.later_ref;
  const answering = !!ref;
  // 运行状态和会话里的题干分开到达，读取题干期间仍处在问答里。
  const loadingQuestion =
    waitingForAnswer && !readOnlySession && !recovery && !answering && !isCancelling;
  const stopQuestion = (
    <IconButton
      label={required ? WORKBENCH.stopAndKeepQuestion : WORKBENCH.creationStopLabel}
      disabled={sending || isCancelling || !socketConnected}
      onClick={onCancel}
    >
      <Square size={12} aria-hidden="true" />
    </IconButton>
  );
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
  const [excluded, setExcluded] = useState<string>();
  const entry = questionRefs.length === 1 ? draftSources?.get(questionRefs[0]) : undefined;
  const page = entry && controller?.pages[entry.artifact_id];
  const draft = page?.edit;
  const originalTitle = entry?.editable_chapter_title;
  const editedTitle =
    typeof draft === "string" && originalTitle && page?.chapterTitle !== originalTitle
      ? page?.chapterTitle
      : undefined;
  const discussion = current?.result.author_question?.options.some((option) =>
    option.value.startsWith("discuss:"),
  );
  const plan = entry && discussion && volumePlan(entry);
  const outline =
    plan && entry && controller
      ? {
          original: entry.edited_volume_plan ?? plan,
          // 主对话已收到手改且仍在等确认时，展示与提交都以该版为准，局部草稿优先。
          draft: page?.volumePlan ?? entry.edited_volume_plan,
          changes: entry.volume_changes,
          change: (volumePlan: VolumePlan) =>
            controller.changePage(entry.artifact_id, { volumePlan }),
        }
      : undefined;
  const design =
    entry && controller && discussion && entry.editable_design_fields?.length
      ? {
          preview: typeof entry.payload?.preview === "string" ? entry.payload.preview : undefined,
          original: entry.editable_design_fields,
          draft: page?.designFields ?? entry.edited_design_fields,
          change: (designFields: DesignFields) =>
            controller.changePage(entry.artifact_id, { designFields }),
        }
      : undefined;
  const textBody =
    entry?.artifact_type === "prose_fragment"
      ? entry.payload?.body
      : entry?.artifact_type === "world_setting"
        ? entry.payload?.content
        : undefined;
  const prose =
    entry && controller && typeof textBody === "string" && discussion
      ? {
          body: textBody,
          label:
            entry.artifact_type === "prose_fragment"
              ? WORKBENCH.adoptionEditAriaLabel
              : MATERIALS.editMaterial,
          mode:
            entry.artifact_type === "prose_fragment" && typeof entry.payload?.mode === "string"
              ? entry.payload.mode
              : undefined,
          chapter: originalTitle
            ? {
                title: editedTitle ?? originalTitle,
                change: (chapterTitle: string) =>
                  controller.changePage(entry.artifact_id, { chapterTitle }),
              }
            : undefined,
          draft: typeof draft === "string" ? draft : undefined,
          change: (edit: string) => controller.changePage(entry.artifact_id, { edit }),
          quote:
            entry.artifact_type === "prose_fragment"
              ? (range: [number, number], body: string) =>
                  controller.attach(materialReference(entry, range, body, editedTitle))
              : undefined,
        }
      : undefined;
  const profile =
    entry &&
    controller &&
    discussion &&
    entry.artifact_type === "character_seed" &&
    !entry.payload?.origin
      ? {
          mode: entry.payload?.mode === "revise" ? ("revise" as const) : ("create" as const),
          original: CharacterProfileFieldsSchema.parse(entry.payload),
          draft: CharacterProfileFieldsSchema.strict().safeParse(
            controller.pages[entry.artifact_id]?.profileEdit ?? entry.edited_profile_fields,
          ).data,
          change: (profileEdit: ProfileEdit) =>
            controller.changePage(entry.artifact_id, { profileEdit }),
        }
      : undefined;
  const workProfileSource =
    entry?.artifact_type === "work_profile" && !entry.payload?.origin
      ? WorkProfileDraftFieldsSchema.safeParse(entry.payload).data
      : undefined;
  const workProfile =
    entry && controller && discussion && workProfileSource
      ? {
          original: workProfileSource,
          draft: WorkProfileDraftFieldsSchema.safeParse(
            controller.pages[entry.artifact_id]?.profileEdit ?? entry.edited_profile_fields,
          ).data,
          change: (profileEdit: WorkProfileDraftFields) =>
            controller.changePage(entry.artifact_id, { profileEdit }),
        }
      : undefined;
  const materialsReady = questionRefs.every((ref) => draftSources?.has(ref));
  // 显式引用优先。只有本题正在修改的稿件可以随主消息发送，题内回复独立。
  const material = controller?.material;
  const edit =
    !material &&
    entry?.artifact_type === "prose_fragment" &&
    prose?.draft !== undefined &&
    (prose.draft !== prose.body || editedTitle !== undefined)
      ? prose.draft
      : undefined;
  const handPlan =
    !material &&
    outline?.draft &&
    (outline.draft.title !== outline.original.title ||
      outline.draft.chapters.some((text, i) => text !== outline.original.chapters[i]))
      ? outline.draft
      : undefined;
  const editing = edit !== undefined || !!handPlan;
  const includeEdit = editing && excluded !== ref;
  const attached = material && availableMaterial(material, draftSources);
  const invalidEdit = handPlan
    ? !validVolume(handPlan)
    : !edit?.trim() || (editedTitle !== undefined && !editedTitle.trim());
  const sendDisabled =
    (!!material && !attached) ||
    (includeEdit && invalidEdit) ||
    !canSend ||
    sending ||
    isCancelling ||
    !inputText.trim();
  const sendMain = () => {
    if (!includeEdit || !entry) return onSend(undefined, material);
    const source = materialReference(entry, undefined, edit, editedTitle);
    return onSend(undefined, handPlan ? { ...source, volume_plan: handPlan } : source);
  };

  return (
    <div className={styles.dock} data-reading={!!reading}>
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

        {controller?.error && <span role="alert">{MATERIALS.saveFailed}</span>}
        {loadingQuestion && (
          <div className={styles.footer}>
            <span role="status" className={styles.hint}>
              {WORKBENCH.discussionLoading}
            </span>
            {stopQuestion}
          </div>
        )}
        {recovery && (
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
                disabled={!canAnswer || sending || isCancelling}
                onClick={recovery.resume}
              >
                {recovery.changed ? WORKBENCH.recheckQuestion : WORKBENCH.resumeAnswer}
              </Button>
              {stopQuestion}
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
            allowQuote={!readOnlySession && !sending && !isCancelling}
          />
        )}
        {answering && current && ref && (
          <div className={styles.requiredQuestion}>
            <AgentRunAnswerPrompt
              key={ref}
              tools={
                <>
                  {!materialsReady && <span role="status">{MATERIALS.questionUnavailable}</span>}
                  {!prose &&
                    !profile &&
                    !outline &&
                    materialsReady &&
                    questionRefs.length > 0 &&
                    !readingQuestion && (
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
                      disabled={sending || !canAnswer || isCancelling}
                      onClick={onSkip}
                    >
                      {WORKBENCH.skipQuestion}
                    </Button>
                  )}
                  {runLive && stopQuestion}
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
                !canAnswer ||
                isCancelling ||
                !materialsReady ||
                (required && !current.waiting)
              }
              prose={prose}
              profile={profile}
              workProfile={workProfile}
              design={design}
              outline={outline}
              onAnswer={(
                action: QuestionAction,
                text: string,
                edited?:
                  | string
                  | ProfileEdit
                  | WorkProfileDraftFields
                  | VolumePlan
                  | { design_fields: DesignFields },
              ) =>
                onSend({
                  questionRef: ref,
                  actionId: action.action_id,
                  candidateRef: action.candidate_ref,
                  profileEdit:
                    typeof edited === "object" &&
                    !("design_fields" in edited) &&
                    !("chapters" in edited) &&
                    entry &&
                    Object.keys(edited).length
                      ? {
                          artifact_ref: questionRefs[0],
                          source_turn_ref: entry.source_turn_ref,
                          fields: edited,
                        }
                      : undefined,
                  outlineEdit:
                    typeof edited === "object" && entry
                      ? "chapters" in edited
                        ? {
                            artifact_ref: questionRefs[0],
                            source_turn_ref: entry.source_turn_ref,
                            volume_plan: edited,
                          }
                        : "design_fields" in edited && Object.keys(edited.design_fields).length
                          ? {
                              artifact_ref: questionRefs[0],
                              source_turn_ref: entry.source_turn_ref,
                              design_fields: edited.design_fields,
                            }
                          : undefined
                      : undefined,
                  contentEdit:
                    typeof edited === "string" && entry
                      ? {
                          artifact_ref: questionRefs[0],
                          source_turn_ref: entry.source_turn_ref,
                          edited_content: edited,
                          edited_chapter_title: editedTitle,
                        }
                      : undefined,
                  text,
                })
              }
            />
          </div>
        )}

        <div className={styles.composerCard}>
          {editing && (
            <div className={styles.attachment}>
              <label>
                <input
                  type="checkbox"
                  checked={includeEdit}
                  onChange={(event) => {
                    // 切换随附手改同样是编辑引用，解除上次发送的关联。
                    controller?.attach(material);
                    setExcluded(event.target.checked ? undefined : ref);
                  }}
                />
                {MATERIALS.sendEdit}
              </label>
            </div>
          )}
          {material && controller && (
            <div className={styles.attachment}>
              <span>
                {attached
                  ? [
                      material.edited_chapter_title ?? label(attached, true, draftSources),
                      material.edited_content && MATERIALS.edited,
                      material.byte_range && MATERIALS.excerpt,
                    ]
                      .filter(Boolean)
                      .join(" · ")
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
          <textarea
            ref={composerRef}
            aria-label={MATERIALS.composerLabel}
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
                if (!sendDisabled) sendMain();
              }
            }}
          />
          <div className={styles.footer}>
            <span className={styles.hint}>{WORKBENCH.composerShortcutHint}</span>
            <div className={styles.actions}>
              {!readOnlySession && !isCompacting && !runLive && !answering && !recovery && (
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
              {!readOnlySession &&
              !answering &&
              !recovery &&
              !loadingQuestion &&
              (runLive || isCompacting) ? (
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
                disabled={sendDisabled}
                leadingIcon={<Send size={13} aria-hidden="true" />}
                onClick={sendMain}
              >
                {runLive ? WORKBENCH.creationSupplement : WORKBENCH.creationSend}
              </Button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
