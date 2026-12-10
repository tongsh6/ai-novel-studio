// Design: docs/design/ui/46-state-and-feedback.md §9.7, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 46§9.7-answer-mode (fQqI7)
import { WORKBENCH } from "../../lib/copy";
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
  const question = result.author_question;
  if (!question || question.status !== "open") return null;

  const actions = (result.available_actions ?? []).filter(
    (action) =>
      action.action_type === "author_choice" &&
      action.question_ref === question.question_ref &&
      action.target_ref === question.question_ref &&
      action.source_turn_ref === question.source_turn_ref &&
      action.expected_goal_version === question.goal_version,
  );
  const choices = actions.filter(
    (action): action is Action & { label: string } =>
      action.response_kind === "choice" &&
      typeof action.label === "string" &&
      action.label.trim() !== "",
  );
  const freeText = actions.find(
    (action) => action.response_kind === "free_text" && action.enabled !== false,
  );

  return (
    <div className={styles.prompt} role="group" aria-label={question.question}>
      <div className={styles.head}>
        <div className={styles.headMeta}>
          <Badge tone="tentative">
            {waiting ? WORKBENCH.authorQuestionDecisionNeeded : WORKBENCH.authorQuestionOptional}
          </Badge>
          <span className={styles.brief}>
            {showQuestion ? question.question : WORKBENCH.authorQuestionAnswerModeLabel}
          </span>
        </div>
      </div>
      {choices.length > 0 && (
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
        </div>
      )}
      {freeText ? (
        <div className={styles.reply}>
          <Textarea
            rows={2}
            aria-label={WORKBENCH.authorQuestionReplyLabel}
            placeholder={WORKBENCH.authorQuestionReplyPlaceholder}
            value={reply}
            disabled={disabled}
            onChange={(event) => onReplyChange(event.target.value)}
          />
          <Button
            variant="secondary"
            size="sm"
            disabled={disabled || reply.trim() === ""}
            onClick={() => onAnswer(freeText, reply)}
          >
            {WORKBENCH.authorQuestionReplyLabel}
          </Button>
        </div>
      ) : (
        <span className={styles.hint}>{WORKBENCH.authorQuestionAnswerModeOnlyChoices}</span>
      )}
    </div>
  );
}
