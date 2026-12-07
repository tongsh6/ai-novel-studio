// Design: docs/design/ui/46-state-and-feedback.md §9.7, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 46§9.7-answer-mode (fQqI7)
import { useEffect, useState } from "react";
import { WORKBENCH } from "../../lib/copy";
import type { WireTurnResult } from "../../lib/turnResultWire";
import { Badge, Button } from "../ui";
import styles from "./AgentRunAnswerPrompt.module.css";

type Action = NonNullable<WireTurnResult["available_actions"]>[number];

export function AgentRunAnswerPrompt({
  result,
  disabled,
  disabledReason = null,
  waitingSince = null,
  onAnswer,
  onStartNewDiscussion,
  onAbandon,
}: {
  result: WireTurnResult;
  disabled: boolean;
  disabledReason?: string | null;
  waitingSince?: string | null;
  onAnswer: (action: Action, text: string) => void;
  onStartNewDiscussion: () => void;
  onAbandon: () => void;
}) {
  const [now, setNow] = useState(() => Date.now());
  useEffect(() => {
    if (waitingSince === null) return;
    const timer = setInterval(() => setNow(Date.now()), 30_000);
    return () => clearInterval(timer);
  }, [waitingSince]);

  const waitingLabel = (() => {
    if (waitingSince === null) return null;
    const started = new Date(waitingSince).getTime();
    if (Number.isNaN(started)) return null;
    const minutes = Math.max(0, Math.floor((now - started) / 60_000));
    return minutes < 60
      ? WORKBENCH.authorQuestionWaitingFor(minutes)
      : WORKBENCH.authorQuestionWaitingForHours(Math.floor(minutes / 60));
  })();

  const question = result.author_question;
  if (!question) return null;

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
  const hasFreeText = actions.some(
    (action) => action.response_kind === "free_text" && action.enabled !== false,
  );

  return (
    <div
      className={styles.prompt}
      role="group"
      aria-label={WORKBENCH.authorQuestionAnswerModeLabel}
    >
      <div className={styles.head}>
        <div className={styles.headMeta}>
          <Badge tone="tentative">{WORKBENCH.authorQuestionDecisionNeeded}</Badge>
          {/* 全文由消息流问题记录拥有；操作区不按长度复制问题。 */}
          <span className={styles.brief}>{WORKBENCH.authorQuestionAnswerModeLabel}</span>
          {waitingLabel !== null && <span className={styles.waiting}>{waitingLabel}</span>}
        </div>
        <div className={styles.headActions}>
          <Button variant="ghost" size="sm" onClick={onStartNewDiscussion}>
            {WORKBENCH.authorQuestionAnswerModeNewDiscussion}
          </Button>
          <Button variant="ghost" size="sm" onClick={onAbandon}>
            {WORKBENCH.authorQuestionAbandon}
          </Button>
        </div>
      </div>
      {choices.length > 0 && (
        <div className={styles.choices}>
          {choices.map((action) => (
            <Button
              key={action.action_id}
              variant="secondary"
              size="sm"
              disabled={disabled || action.enabled === false}
              onClick={() => onAnswer(action, action.label)}
            >
              {action.label}
            </Button>
          ))}
        </div>
      )}
      <div className={styles.footer}>
        <span className={styles.hint}>
          {disabledReason !== null
            ? disabledReason
            : hasFreeText
              ? WORKBENCH.authorQuestionAnswerModeHint
              : WORKBENCH.authorQuestionAnswerModeOnlyChoices}
        </span>
      </div>
    </div>
  );
}
