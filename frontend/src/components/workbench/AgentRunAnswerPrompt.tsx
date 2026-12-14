// Design: docs/design/ui/46-state-and-feedback.md §9.7, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 46§9.7-answer-mode (fQqI7)
import { useId, useState } from "react";
import type { AnswerProgress } from "../../lib/agentRunStateWire";
import {
  AuthorChoiceType,
  DraftDelivery,
  QuestionResponseKind,
  QuestionStatus,
} from "../../lib/schemas";
import { DRAFT_REVIEW, WORKBENCH } from "../../lib/copy";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { Badge, Button, Textarea } from "../ui";
import styles from "./AgentRunAnswerPrompt.module.css";

type Action = NonNullable<WireTurnResult["available_actions"]>[number];

type Question = NonNullable<WireTurnResult["author_question"]>;
type Delivery = keyof typeof DraftDelivery;
type AnswerProps = {
  disabled: boolean;
  reply: string;
  onReplyChange: (text: string) => void;
  onAnswer: (action: Action, text: string) => void;
};

// 只使用本题本版本的动作。显示原话和模型给出的选项，都不会改变答复的用途。
class AnswerOffer {
  readonly deliveries;
  readonly choices;
  readonly deferred;
  readonly inquire;
  readonly freeText;
  readonly required;
  readonly copy;

  constructor(
    question: Question,
    available: Action[],
    delivery: Delivery,
    waiting: boolean,
    progress?: AnswerProgress,
  ) {
    const offered = available.filter((action) => AnswerOffer.matches(action, question));
    this.deliveries = [...new Set(offered.flatMap((action) => action.delivery ?? []))];
    const actions = offered.filter((action) => !action.delivery || action.delivery === delivery);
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
    if (this.deliveries.length)
      return {
        badge: WORKBENCH.authorQuestionRequired,
        input: WORKBENCH.laterAnswerHint,
        submit: WORKBENCH.authorQuestionResume,
      };
    return question.answer_scope ? WORKBENCH.trialAnswer : WORKBENCH.decisionAnswer;
  }
}

function AnswerOptions({
  offer,
  delivery,
  setDelivery,
  disabled,
  onAnswer,
}: Pick<AnswerProps, "disabled" | "onAnswer"> & {
  offer: AnswerOffer;
  delivery: Delivery;
  setDelivery: (delivery: Delivery) => void;
}) {
  const { deliveries, choices } = offer;
  const explanationId = useId();
  return (
    <>
      {deliveries.length > 0 && (
        <div role="group" aria-label={DRAFT_REVIEW.delivery} className={styles.delivery}>
          {deliveries.map((value) => (
            <Button
              variant="ghost"
              size="sm"
              key={value}
              active={value === delivery}
              aria-pressed={value === delivery}
              disabled={disabled}
              onClick={() => setDelivery(value)}
            >
              {value === DraftDelivery.preview ? DRAFT_REVIEW.trial : DRAFT_REVIEW.deliver}
            </Button>
          ))}
        </div>
      )}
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
        rows={2}
        aria-label={required ? copy.input : WORKBENCH.authorQuestionReplyLabel}
        placeholder={copy.input}
        value={reply}
        disabled={disabled}
        onChange={(event) => onReplyChange(event.target.value)}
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
        variant={required ? "primary" : "secondary"}
        size="sm"
        disabled={cannotSubmit}
        onClick={() => onAnswer(freeText, reply)}
      >
        {copy.submit}
      </Button>
    </div>
  );
}

export function AgentRunAnswerPrompt({
  result,
  waiting,
  progress,
  ...answer
}: AnswerProps & { result: WireTurnResult; waiting: boolean; progress?: AnswerProgress }) {
  const [delivery, setDelivery] = useState<Delivery>(DraftDelivery.preview);
  const question = result.author_question;
  if (!question || question.status !== QuestionStatus.open) return null;
  const offer = new AnswerOffer(question, result.available_actions ?? [], delivery, waiting, progress);
  return (
    <div className={styles.prompt} role="group" aria-label={question.question}>
      <div className={styles.material}>
        <div className={styles.head}>
          <Badge tone="tentative">{offer.copy.badge}</Badge>
          {offer.copy.hint && <span className={styles.hint}>{offer.copy.hint}</span>}
          {question.later_statement && (
            <span className={styles.hint}>{question.later_statement}</span>
          )}
        </div>
        <span className={styles.brief}>{question.question}</span>
        <AnswerOptions
          offer={offer}
          delivery={delivery}
          setDelivery={setDelivery}
          disabled={answer.disabled}
          onAnswer={answer.onAnswer}
        />
      </div>
      <AnswerField offer={offer} {...answer} />
    </div>
  );
}
