// Design: docs/design/ui/46-state-and-feedback.md §9.7, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
import { useCallback, useId, useState, type ReactNode } from "react";
import type { AnswerProgress } from "../../lib/agentRunStateWire";
import { validVolume } from "../../lib/manuscript";
import {
  type AdoptionInboxEntry,
  type VolumePlan,
  type ProfileEdit,
  type DesignFields,
  type WorkProfileDraftFields,
  AuthorChoiceType,
  QuestionResponseKind,
  QuestionStatus,
} from "../../lib/schemas";
import { ARCHIVE, COMMON, MATERIALS, WORKBENCH } from "../../lib/copy";
import { isImeComposing } from "../../lib/ime";
import { ProfileSections } from "../../lib/workProfile";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { Badge, Button, Input, Select, Textarea } from "../ui";
import styles from "./AgentRunAnswerPrompt.module.css";

type Action = NonNullable<WireTurnResult["available_actions"]>[number];

type Question = NonNullable<WireTurnResult["author_question"]>;
type AnswerProps = {
  disabled: boolean;
  reply: string;
  onReplyChange: (text: string) => void;
  onAnswer: (
    action: Action,
    text: string,
    edited?:
      | string
      | ProfileEdit
      | WorkProfileDraftFields
      | VolumePlan
      | { design_fields: DesignFields },
  ) => void;
  design?: {
    preview?: string;
    original: NonNullable<AdoptionInboxEntry["editable_design_fields"]>;
    draft?: DesignFields;
    change: (draft: DesignFields) => void;
  };
  outline?: {
    original: VolumePlan;
    draft?: VolumePlan;
    changes?: AdoptionInboxEntry["volume_changes"];
    change: (draft: VolumePlan) => void;
  };
  profile?: {
    mode: "create" | "revise";
    original: ProfileEdit;
    draft?: ProfileEdit;
    change: (draft: ProfileEdit) => void;
  };
  workProfile?: {
    original: WorkProfileDraftFields;
    draft?: WorkProfileDraftFields;
    change: (draft: WorkProfileDraftFields) => void;
  };
  prose?: {
    body: string;
    label?: string;
    mode?: string;
    chapter?: { title: string; change: (title: string) => void };
    draft?: string;
    change: (text: string) => void;
    quote?: (range: [number, number], body: string) => void;
  };
};

// 只使用本题本版本的动作。显示原话和模型给出的选项，都不会改变答复的用途。
class AnswerOffer {
  readonly choices;
  readonly deferred;
  readonly inquire;
  readonly freeText;
  readonly required;
  readonly copy;

  constructor(
    question: Question,
    available: Action[],
    waiting: boolean,
    progress?: AnswerProgress,
  ) {
    const actions = available.filter((action) => AnswerOffer.matches(action, question));
    const effects = new Map(question.options.map((o) => [o.value, o.effect]));
    this.choices = actions.filter(AnswerOffer.isChoice).map((action) => ({
      action,
      effect: action.candidate_ref ? effects.get(action.candidate_ref) : undefined,
    }));
    this.inquire = actions.find((a) => a.response_kind === QuestionResponseKind.inquire);
    this.deferred = actions.find((a) => a.response_kind === QuestionResponseKind.defer);
    this.freeText = actions.find(
      (a) => a.response_kind === QuestionResponseKind.free_text && a.enabled !== false,
    );
    this.required = !!question.later_ref;
    this.copy = { ...this.describe(question, waiting), ...AnswerOffer.progressLabel(progress) };
  }

  private static progressLabel(progress?: AnswerProgress) {
    if (!progress) return { hint: undefined };
    if (progress.remaining === 1) return WORKBENCH.groupLast;
    return progress.saved ? WORKBENCH.groupNext : WORKBENCH.groupFirst;
  }

  private static matches(action: Action, question: Question) {
    return (
      action.action_type === AuthorChoiceType &&
      action.question_ref === question.question_ref &&
      action.target_ref === question.question_ref &&
      action.source_turn_ref === question.source_turn_ref &&
      action.expected_goal_version === question.goal_version
    );
  }

  private static isChoice(this: void, action: Action): action is Action & { label: string } {
    return (
      action.response_kind === QuestionResponseKind.choice &&
      typeof action.label === "string" &&
      action.label.trim() !== ""
    );
  }

  private describe(question: Question, waiting: boolean) {
    if (!this.required)
      return {
        badge: question.answer_scope
          ? WORKBENCH.discussionOnly
          : waiting
            ? WORKBENCH.authorQuestionDecisionNeeded
            : WORKBENCH.authorQuestionOptional,
        input: WORKBENCH.authorQuestionReplyPlaceholder,
        submit: WORKBENCH.authorQuestionReplyLabel,
      };
    return question.answer_scope ? WORKBENCH.trialAnswer : WORKBENCH.decisionAnswer;
  }
}

function AnswerOptions({
  offer,
  disabled,
  onAnswer,
}: Pick<AnswerProps, "disabled" | "onAnswer"> & {
  offer: AnswerOffer;
}) {
  const { choices } = offer;
  const explanationId = useId();
  return (
    <>
      {choices.length > 0 && (
        <ul className={styles.choices}>
          {choices.map(({ action, effect }, index) => (
            <li key={action.action_id}>
              <Button
                variant="secondary"
                size="sm"
                className={styles.choice}
                aria-label={action.label}
                aria-describedby={effect ? `${explanationId}-${index}` : undefined}
                disabled={disabled || action.enabled === false}
                onClick={() => onAnswer(action, action.label)}
              >
                <span>{action.label}</span>
                {effect && (
                  <span className={styles.effect} id={`${explanationId}-${index}`}>
                    {effect}
                  </span>
                )}
              </Button>
            </li>
          ))}
        </ul>
      )}
    </>
  );
}

function AnswerField({
  offer,
  disabled,
  reply,
  onReplyChange,
  onAnswer,
}: AnswerProps & { offer: AnswerOffer }) {
  const { freeText, inquire, required, copy, deferred } = offer;
  if (!freeText)
    return <span className={styles.hint}>{WORKBENCH.authorQuestionAnswerModeOnlyChoices}</span>;
  const cannotSubmit = disabled || !reply.trim();
  return (
    <div className={styles.reply}>
      <Textarea
        rows={1}
        aria-label={required ? copy.input : WORKBENCH.authorQuestionReplyLabel}
        placeholder={copy.input}
        value={reply}
        disabled={disabled}
        onChange={(event) => onReplyChange(event.target.value)}
        onKeyDown={(event) => {
          // 查证和正式答复共用文字时，保留两种显式提交，回车只换行。
          if (event.key !== "Enter" || event.shiftKey || isImeComposing(event) || inquire) return;
          event.preventDefault();
          if (!cannotSubmit) onAnswer(freeText, reply);
        }}
      />
      {deferred && (
        <Button
          title={WORKBENCH.questionLaterHint}
          size="sm"
          variant="ghost"
          disabled={disabled || deferred.enabled === false}
          onClick={() => onAnswer(deferred, deferred.label ?? WORKBENCH.questionLater)}
        >
          {WORKBENCH.questionLater}
        </Button>
      )}
      {inquire && (
        <Button
          size="sm"
          variant="secondary"
          disabled={cannotSubmit || inquire.enabled === false}
          onClick={() => onAnswer(inquire, reply)}
        >
          {WORKBENCH.laterCheck}
        </Button>
      )}
      <Button
        variant={cannotSubmit ? "ghost" : "primary"}
        size="sm"
        disabled={cannotSubmit}
        onClick={() => onAnswer(freeText, reply)}
      >
        {copy.submit}
      </Button>
    </div>
  );
}

function workFields(original: WorkProfileDraftFields) {
  return Object.values(ProfileSections)
    .flatMap((section) => section.fields)
    .filter((field) => field.key in original);
}

function validWorkDraft(original: WorkProfileDraftFields, draft?: WorkProfileDraftFields) {
  const current = { ...original, ...draft };
  return workFields(original).every((field) => {
    const value = current[field.key as keyof WorkProfileDraftFields];
    const text = value == null ? "" : String(value);
    return !!text.trim() && !field.error(text);
  });
}

function WorkProfileContent({ original, draft, change }: NonNullable<AnswerProps["workProfile"]>) {
  const current = { ...original, ...draft };
  return (
    <div className={styles.profile}>
      {workFields(original).map((field) => {
        const key = field.key as keyof WorkProfileDraftFields;
        const value = current[key];
        const text = value == null ? "" : String(value);
        const update = (next: string) =>
          change({ ...draft, [key]: field.quantity ? field.parse(next) : next });
        return (
          <label key={key} className={styles.field}>
            <span>{field.label}</span>
            {!draft ? (
              <span>{text}</span>
            ) : field.multiline ? (
              <Textarea rows={3} value={text} onChange={(e) => update(e.target.value)} />
            ) : (
              <Input
                value={text}
                type={field.quantity ? "number" : "text"}
                min={field.quantity ? 1 : undefined}
                step={field.quantity ? 1 : undefined}
                inputMode={field.quantity ? "numeric" : "text"}
                onChange={(e) => update(e.target.value)}
              />
            )}
          </label>
        );
      })}
    </div>
  );
}

function DesignContent({ original, draft, change, preview }: NonNullable<AnswerProps["design"]>) {
  return (
    <div className={styles.profile}>
      {preview && (
        <div className={styles.prose}>
          <strong>{MATERIALS.origin}</strong>
          <div>{preview}</div>
        </div>
      )}
      {original.map((field) => {
        const value = draft && field.id in draft ? draft[field.id] : field.value;
        const update = (text: string) =>
          change({ ...draft, [field.id]: field.nullable && !text.trim() ? null : text });
        return (
          <label key={field.id} className={styles.field}>
            <span>{field.label}</span>
            {!draft ? (
              <div className={styles.prose}>
                {field.choices.find((choice) => choice.value === value)?.label ?? value}
              </div>
            ) : field.choices.length ? (
              <Select value={value ?? ""} onChange={(e) => update(e.target.value)}>
                {field.choices.map((choice) => (
                  <option key={choice.value} value={choice.value}>
                    {choice.label}
                  </option>
                ))}
              </Select>
            ) : (
              <Textarea rows={3} value={value ?? ""} onChange={(e) => update(e.target.value)} />
            )}
          </label>
        );
      })}
    </div>
  );
}

function CharacterContent({ mode, original, draft, change }: NonNullable<AnswerProps["profile"]>) {
  const profile = { ...original, ...draft };
  const roles = ARCHIVE.narrativeRoleLabels;
  if (!draft) {
    const identity = [
      profile.role,
      profile.narrative_role && roles[profile.narrative_role],
      ...(profile.aliases ?? []),
    ]
      .filter(Boolean)
      .join(" · ");
    return (
      <div className={styles.prose}>
        {identity && <div className={styles.identity}>{identity}</div>}
        {profile.summary}
      </div>
    );
  }
  return (
    <div className={styles.profile}>
      {WORKBENCH.characterProfileFields
        .filter(([key]) => mode === "create" || key in original)
        .map(([key, label]) => {
          const value = profile[key];
          const set = (next: ProfileEdit[typeof key]) => change({ ...draft, [key]: next });
          return (
            <label key={key} className={styles.field}>
              <span>{label}</span>
              {key === "narrative_role" ? (
                <Select
                  value={profile.narrative_role ?? ""}
                  onChange={(event) => set(event.target.value || null)}
                >
                  <option value="">{WORKBENCH.characterFieldEmpty}</option>
                  {Object.entries(roles).map(([id, name]) => (
                    <option key={id} value={id}>
                      {name}
                    </option>
                  ))}
                </Select>
              ) : key === "aliases" ? (
                <Textarea
                  rows={1}
                  placeholder={MATERIALS.aliasesHint}
                  value={profile.aliases?.join("\n") ?? ""}
                  onChange={(event) => set(event.target.value.split("\n"))}
                />
              ) : key === "summary" ? (
                <Textarea
                  rows={4}
                  value={profile.summary ?? ""}
                  onChange={(event) => set(event.target.value)}
                />
              ) : (
                <Input
                  value={typeof value === "string" ? value : ""}
                  onChange={(event) => set(event.target.value)}
                />
              )}
            </label>
          );
        })}
    </div>
  );
}

function VolumeContent({ original, draft, changes, change }: NonNullable<AnswerProps["outline"]>) {
  const plan = draft ?? original;
  const parts = !draft && changes ? Object.values(changes).flat() : [];
  return (
    <div className={styles.plan}>
      <div className={styles.scope}>
        <span>{MATERIALS.planScope}</span>
        {parts.some(([kind]) => kind === "prior") && (
          <span className={styles.prior}>{MATERIALS.planEarlier}</span>
        )}
        {parts.some(([kind]) => kind === "current") && (
          <span className={styles.current}>{MATERIALS.planLatest}</span>
        )}
      </div>
      {draft && (
        <label className={styles.field}>
          <span>{MATERIALS.planTitle}</span>
          <Input
            value={draft.title}
            onChange={(event) => change({ ...draft, title: event.target.value })}
          />
        </label>
      )}
      {plan.chapters.map((body, index) => {
        const title = MATERIALS.planChapter(index + 1);
        if (draft)
          return (
            <label key={index} className={styles.field}>
              <span>{title}</span>
              <Textarea
                rows={1}
                value={body}
                onChange={(event) => {
                  const chapters = [...draft.chapters];
                  chapters[index] = event.target.value;
                  change({ ...draft, chapters });
                }}
              />
            </label>
          );
        return (
          <div key={index} className={styles.chapter}>
            <span className={styles.number}>{title}</span>
            <span>
              {changes?.[index]?.map(([kind, text], i) =>
                kind === "same" ? (
                  text
                ) : (
                  <span key={i} className={styles[kind]}>
                    {text}
                  </span>
                ),
              ) ?? body}
            </span>
          </div>
        );
      })}
    </div>
  );
}

export function AgentRunAnswerPrompt({
  result,
  waiting,
  progress,
  tools,
  ...answer
}: AnswerProps & {
  result: WireTurnResult;
  waiting: boolean;
  progress?: AnswerProgress;
  tools?: ReactNode;
}) {
  const [selection, setSelection] = useState<[number, number]>();
  // macOS 整行选择时按键事件可能早于选区变化，直接读取编辑区最终选区。
  const observeSelection = useCallback((area: HTMLTextAreaElement | null) => {
    if (!area) return;
    const update = () => {
      const { selectionStart: start, selectionEnd: end } = area;
      setSelection(area.value.slice(start, end).trim() ? [start, end] : undefined);
    };
    area.addEventListener("selectionchange", update);
    return () => area.removeEventListener("selectionchange", update);
  }, []);
  const question = result.author_question;
  if (!question || question.status !== QuestionStatus.open) return null;
  const offer = new AnswerOffer(question, result.available_actions ?? [], waiting, progress);
  const prose = answer.prose;
  const choiceFor = (type: "accept" | "discard") =>
    offer.choices.find(({ action }) =>
      question.options.some(
        (o) => o.value === action.candidate_ref && o.candidate_effect?.action_type === type,
      ),
    )?.action;
  const accept = choiceFor("accept");
  const discard = choiceFor("discard");
  const discuss = offer.choices.find(({ action }) =>
    action.candidate_ref?.startsWith("discuss:"),
  )?.action;
  const profile = answer.profile;
  const outline = answer.outline;
  const workProfile = answer.workProfile;
  const design = answer.design;
  if ((prose || profile || outline || workProfile || design) && accept && discuss) {
    const draft =
      design?.draft !== undefined
        ? { design_fields: design.draft }
        : (outline?.draft ?? profile?.draft ?? workProfile?.draft ?? prose?.draft);
    const editing = draft !== undefined;
    const invalid = design
      ? design.original.some((field) => {
          const value =
            design.draft && field.id in design.draft ? design.draft[field.id] : field.value;
          return value === null
            ? !field.nullable
            : !value.trim() ||
                (!!field.choices.length && !field.choices.some((choice) => choice.value === value));
        })
      : outline
        ? !validVolume(outline.draft ?? outline.original)
        : profile
          ? (profile.mode === "create" || "name" in profile.original) &&
            !(profile.draft?.name ?? profile.original.name)?.trim()
          : workProfile
            ? !validWorkDraft(workProfile.original, workProfile.draft)
            : editing &&
              (!prose?.draft?.trim() ||
                (prose.chapter !== undefined && !prose.chapter.title.trim()));
    const heading = outline
      ? MATERIALS.volumePlan(outline.original.title, outline.original.chapters.length)
      : prose?.chapter
        ? editing
          ? MATERIALS.editChapter
          : MATERIALS.confirmChapter(prose.chapter.title)
        : question.question;
    return (
      <div className={styles.prompt} role="group" aria-label={heading}>
        <div className={styles.head}>
          <span className={styles.brief}>{heading}</span>
          <div className={styles.tools}>
            {selection && prose?.quote && prose.draft && !invalid && (
              <Button
                size="sm"
                variant="ghost"
                disabled={answer.disabled}
                onMouseDown={(event) => event.preventDefault()}
                onClick={() => {
                  if (prose.draft) prose.quote?.(selection, prose.draft);
                  setSelection(undefined);
                }}
              >
                {MATERIALS.excerpt}
              </Button>
            )}
            {tools}
          </div>
        </div>
        <div className={styles.material}>
          {editing && prose?.chapter && (
            <label className={styles.field}>
              <span>{MATERIALS.chapterTitle}</span>
              <Input
                value={prose.chapter.title}
                onChange={(event) => prose.chapter?.change(event.target.value)}
              />
            </label>
          )}
          {design ? (
            <DesignContent {...design} />
          ) : outline ? (
            <VolumeContent {...outline} />
          ) : profile ? (
            <CharacterContent {...profile} />
          ) : workProfile ? (
            <WorkProfileContent {...workProfile} />
          ) : (
            prose &&
            (editing ? (
              <Textarea
                rows={8}
                aria-label={prose.label ?? WORKBENCH.adoptionEditAriaLabel}
                value={prose.draft}
                ref={observeSelection}
                onChange={(event) => {
                  setSelection(undefined);
                  prose.change(event.target.value);
                }}
              />
            ) : (
              <div className={styles.prose}>{prose.body}</div>
            ))
          )}
        </div>
        <div className={styles.choices} data-plan={!!outline}>
          <Button
            className={styles.choice}
            size="sm"
            variant="secondary"
            disabled={answer.disabled || accept.enabled === false || invalid}
            onClick={() => answer.onAnswer(accept, accept.label, draft)}
          >
            {MATERIALS.proseOperation(prose?.mode, editing) ??
              (editing ? MATERIALS.confirmChanges : COMMON.confirm)}
          </Button>
          {!editing && (
            <Button
              className={styles.choice}
              size="sm"
              variant="secondary"
              disabled={answer.disabled || accept.enabled === false}
              onClick={() => {
                if (design) design.change({});
                else if (outline) outline.change(outline.original);
                else if (profile) profile.change({});
                else if (workProfile) workProfile.change({});
                else prose?.change(prose.body);
              }}
            >
              {MATERIALS.editAndConfirm}
            </Button>
          )}
          {discard && (
            <Button
              className={styles.choice}
              size="sm"
              variant="secondary"
              disabled={answer.disabled || discard.enabled === false}
              onClick={() => answer.onAnswer(discard, discard.label)}
            >
              {WORKBENCH.adoptionDiscard}
            </Button>
          )}
          <Button
            className={styles.choice}
            size="sm"
            variant="secondary"
            disabled={answer.disabled || discuss.enabled === false || invalid}
            onClick={() => answer.onAnswer(discuss, discuss.label, draft)}
          >
            {discuss.label}
          </Button>
        </div>
      </div>
    );
  }
  return (
    <div className={styles.prompt} role="group" aria-label={question.question}>
      <div className={styles.material}>
        <div className={styles.head}>
          <Badge tone="tentative">{offer.copy.badge}</Badge>
          <span className={styles.brief}>{question.question}</span>
          {tools && <div className={styles.tools}>{tools}</div>}
        </div>
        {offer.copy.hint && <span className={styles.hint}>{offer.copy.hint}</span>}
        {question.later_statement && question.later_statement !== question.question && (
          <span className={styles.hint}>{question.later_statement}</span>
        )}
        <AnswerOptions offer={offer} disabled={answer.disabled} onAnswer={answer.onAnswer} />
      </div>
      <AnswerField offer={offer} {...answer} />
    </div>
  );
}
