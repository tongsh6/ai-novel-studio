// Design: docs/design/ui/46-state-and-feedback.md §9.7, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 46§9.7-answer-mode (fQqI7)
import { useState } from "react";
import { DraftDelivery, QuestionResponseKind } from "../../lib/schemas";
import { DRAFT_REVIEW, WORKBENCH } from "../../lib/copy";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { Badge, Button, Textarea } from "../ui";
import styles from "./AgentRunAnswerPrompt.module.css";

type Action = NonNullable<WireTurnResult["available_actions"]>[number];

export function AgentRunAnswerPrompt({
  result,
  disabled,
  waiting,
  showQuestion,
  reply,
  onReplyChange,
  onAnswer,
}: {
  result: WireTurnResult;
  disabled: boolean;
  waiting: boolean;
  showQuestion: boolean;
  reply: string;
  onReplyChange: (text: string) => void;
  onAnswer: (action: Action, text: string) => void;
}) {
  const [delivery, setDelivery] = useState<keyof typeof DraftDelivery>(DraftDelivery.preview);
  const question = result.author_question;
  if (!question || question.status !== "open") return null;

  const offered = (result.available_actions ?? []).filter(
    (action) =>
      action.action_type === "author_choice" &&
      action.question_ref === question.question_ref &&
      action.target_ref === question.question_ref &&
      action.source_turn_ref === question.source_turn_ref &&
      action.expected_goal_version === question.goal_version,
  );
  const actions = offered.filter((action) => !action.delivery || action.delivery === delivery);
  const options = [...new Set(offered.flatMap((action) => action.delivery ?? []))];
  const choices = actions.filter(
    (action): action is Action & { label: string } =>
      action.response_kind === QuestionResponseKind.choice &&
      typeof action.label === "string" &&
      action.label.trim() !== "",
  );
  const inquire = actions.find((action) => action.response_kind === QuestionResponseKind.inquire);
  const deferred = actions.find((action) => action.response_kind === QuestionResponseKind.defer);
  const required = !!question.later_ref;
  const freeText = actions.find(
    (action) => action.response_kind === QuestionResponseKind.free_text && action.enabled !== false,
  );

  return (
    <div className={styles.prompt} role="group" aria-label={question.question}>
      <div className={required ? styles.material : styles.content}>
        <div className={styles.head}>
          <div className={styles.headMeta}>
            <Badge tone="tentative">
              {required
                ? WORKBENCH.authorQuestionRequired
                : waiting
                  ? WORKBENCH.authorQuestionDecisionNeeded
                  : WORKBENCH.authorQuestionOptional}
            </Badge>
            <span className={styles.brief}>
              {required || showQuestion
                ? question.question
                : WORKBENCH.authorQuestionAnswerModeLabel}
            </span>
          </div>
        </div>
        {options.length > 0 && (
          <div role="group" aria-label={DRAFT_REVIEW.delivery} className={styles.choices}>
            {options.map((value) => (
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
        {(choices.length > 0 || deferred) && (
          <div className={styles.choices}>
            {choices.map((action) => (
              <Button
                key={action.action_id}
                variant="secondary"
                size="sm"
                className={styles.choice}
                disabled={disabled || action.enabled === false}
                onClick={() => onAnswer(action, action.label)}
              >
                {action.label}
              </Button>
            ))}
            {deferred && (
              <Button
                size="sm"
                variant="ghost"
                disabled={disabled || deferred.enabled === false}
                onClick={() => onAnswer(deferred, deferred.label ?? WORKBENCH.questionLater)}
              >
                {WORKBENCH.questionLater}
              </Button>
            )}
          </div>
        )}
      </div>
      {freeText ? (
        <div className={styles.reply}>
          <Textarea
            rows={2}
            aria-label={required ? WORKBENCH.laterAnswerHint : WORKBENCH.authorQuestionReplyLabel}
            placeholder={
              required ? WORKBENCH.laterAnswerHint : WORKBENCH.authorQuestionReplyPlaceholder
            }
            value={reply}
            disabled={disabled}
            onChange={(event) => onReplyChange(event.target.value)}
          />
          {inquire && (
            <Button
              size="sm"
              variant="secondary"
              disabled={disabled || inquire.enabled === false || !reply.trim()}
              onClick={() => onAnswer(inquire, reply)}
            >
              {WORKBENCH.laterCheck}
            </Button>
          )}
          <Button
            variant={required ? "primary" : "secondary"}
            size="sm"
            disabled={disabled || reply.trim() === ""}
            onClick={() => onAnswer(freeText, reply)}
          >
            {required ? WORKBENCH.authorQuestionResume : WORKBENCH.authorQuestionReplyLabel}
          </Button>
        </div>
      ) : (
        <span className={styles.hint}>{WORKBENCH.authorQuestionAnswerModeOnlyChoices}</span>
      )}
    </div>
  );
}
