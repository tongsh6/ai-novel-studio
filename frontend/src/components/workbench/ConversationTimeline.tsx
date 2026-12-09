// Design: docs/design/ui/41-workbench-layout.md §4.2, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { useEffect, useMemo, useRef } from "react";
import { narrativePreviews } from "../../lib/agentRunStateWire";
import { Feather, Loader2 } from "lucide-react";
import type { AdoptionAction, AdoptionEdit, AdoptionInboxEntry } from "../../lib/schemas";
import type { AgentEventData } from "../../lib/socket";
import type { TranscriptCompactionView } from "../../lib/transcriptCompactionView";
import type { ChatMessageFromTranscript } from "../../lib/sessions";
import { WORKBENCH } from "../../lib/copy";
import { AdoptionCards } from "../shared/AdoptionCards";
import { MarkdownText } from "../shared/MarkdownText";
import { Banner, Button, EmptyState } from "../ui";
import { TranscriptCompactionNotice } from "./TranscriptCompactionNotice";
import styles from "./ConversationTimeline.module.css";

export interface ConversationTimelineProps {
  workTitle: string | null;
  sessionId: string | null;
  aroundTurnId: string | null;
  readOnlySession: boolean;
  factsReady: boolean;
  factsLoading: boolean;
  factsError: boolean;
  hasOlderPages: boolean;
  fetchingOlder: boolean;
  messages: ChatMessageFromTranscript[];
  adoptionsByInteraction: Map<string, AdoptionInboxEntry[]>;
  pendingActionKey: string | null;
  isRunning: boolean;
  runtimeRunId: string | null;
  runtimeEvents: AgentEventData[];
  latestActivity: AgentEventData | undefined;
  compactionView: TranscriptCompactionView | null;
  compactionExpanded: boolean;
  onToggleCompaction: () => void;
  onReturnLatest: () => void;
  onLoadOlder: () => void;
  onSelectStarterPrompt: (prompt: string) => void;
  onAdoption: (action: AdoptionAction, editedContent?: AdoptionEdit) => void;
}

export function ConversationTimeline({
  workTitle,
  sessionId,
  aroundTurnId,
  readOnlySession,
  factsReady,
  factsLoading,
  factsError,
  hasOlderPages,
  fetchingOlder,
  messages,
  adoptionsByInteraction,
  pendingActionKey,
  isRunning,
  runtimeRunId,
  runtimeEvents,
  latestActivity,
  compactionView,
  compactionExpanded,
  onToggleCompaction,
  onReturnLatest,
  onLoadOlder,
  onSelectStarterPrompt,
  onAdoption,
}: ConversationTimelineProps) {
  const chatEndRef = useRef<HTMLDivElement | null>(null);
  const previews = useMemo(
    () =>
      readOnlySession
        ? []
        : narrativePreviews(sessionId, runtimeRunId, isRunning, runtimeEvents, messages),
    [readOnlySession, sessionId, runtimeRunId, isRunning, runtimeEvents, messages],
  );

  const lastMessageId = messages.at(-1)?.interactionId;
  const searchMessageId = aroundTurnId
    ? messages.find((message) => message.turnId === aroundTurnId)?.interactionId
    : undefined;

  useEffect(() => {
    if (searchMessageId) {
      document.getElementById(`discussion-${searchMessageId}`)?.scrollIntoView({ block: "center" });
    } else if (!aroundTurnId) {
      chatEndRef.current?.scrollIntoView({ behavior: "smooth" });
    }
  }, [lastMessageId, searchMessageId, aroundTurnId, previews]);

  const showEmptyWelcome =
    Boolean(workTitle && sessionId) &&
    messages.length === 0 &&
    !isRunning &&
    previews.length === 0 &&
    !factsLoading &&
    !factsError;

  return (
    <div className={styles.chatArea} role="region" aria-label={WORKBENCH.discussionRegionLabel}>
      <div className={styles.chatTrack}>
        {readOnlySession && (
          <Banner
            tone="warning"
            title={
              aroundTurnId
                ? WORKBENCH.discussionEarlierReadOnly
                : WORKBENCH.discussionHistoryReadOnly
            }
            action={
              <Button variant="secondary" size="sm" onClick={onReturnLatest}>
                {aroundTurnId ? WORKBENCH.discussionReturnLatest : WORKBENCH.discussionReturnActive}
              </Button>
            }
          />
        )}

        {hasOlderPages && (
          <div className={styles.historyLoader}>
            <Button variant="secondary" size="sm" loading={fetchingOlder} onClick={onLoadOlder}>
              {fetchingOlder ? WORKBENCH.discussionLoading : WORKBENCH.discussionLoadOlder}
            </Button>
          </div>
        )}

        {sessionId && factsError && <Banner tone="danger">{WORKBENCH.discussionReadFailed}</Banner>}
        {sessionId && factsLoading && messages.length === 0 && !factsError && (
          <Banner tone="info">{WORKBENCH.discussionLoading}</Banner>
        )}

        {showEmptyWelcome && workTitle && (
          <EmptyState
            icon={<Feather size={24} />}
            title={WORKBENCH.welcomeTitle(workTitle)}
            description={WORKBENCH.welcomeDescription}
            actions={WORKBENCH.starterPrompts.map((item) => (
              <Button
                key={item.label}
                variant="secondary"
                size="md"
                onClick={() => onSelectStarterPrompt(item.prompt)}
              >
                {item.label}
              </Button>
            ))}
          />
        )}

        {messages.map((msg) => (
          <div
            key={msg.interactionId}
            id={`discussion-${msg.interactionId}`}
            className={msg.role === "user" ? styles.userMsg : styles.assistantMsg}
          >
            <div className={styles.role}>
              {msg.role === "user"
                ? WORKBENCH.authorRoleLabel
                : msg.turnResult?.status === "failed" ||
                    msg.turnResult?.status === "cancelled" ||
                    (msg.turnResult?.agent_run?.transition_reason &&
                      !msg.turnResult.assistant_message.provider_call_ref)
                  ? WORKBENCH.creationSystemNotice
                  : WORKBENCH.creationAssistantLabel}
            </div>
            {msg.text !== "" && (
              <div className={msg.role === "user" ? styles.userBubble : styles.assistantBody}>
                <MarkdownText text={msg.text} />
              </div>
            )}
            {msg.turnResult?.author_question?.status === "answered" && (
              <div className={styles.role}>{WORKBENCH.authorQuestionAnswered}</div>
            )}
            {msg.turnResult?.author_question?.status === "closed" && (
              <div className={styles.role}>{WORKBENCH.authorQuestionClosed}</div>
            )}
            <AdoptionCards
              entries={adoptionsByInteraction.get(msg.interactionId) ?? []}
              pendingActionKey={pendingActionKey}
              readOnly={readOnlySession || !factsReady}
              onAction={onAdoption}
            />
          </div>
        ))}

        {previews.map((preview) => (
          <div key={preview.providerCallRef} className={styles.assistantMsg}>
            <div className={styles.role}>
              {preview.committed
                ? WORKBENCH.creationAssistantLabel
                : WORKBENCH.creationWorkingLabel}
            </div>
            <div className={styles.assistantBody}>
              <MarkdownText text={preview.text} streaming={!preview.committed} />
            </div>
          </div>
        ))}

        {!readOnlySession && isRunning && (
          <div className={styles.assistantMsg}>
            {previews.length === 0 && (
              <div className={styles.role}>{WORKBENCH.creationWorkingLabel}</div>
            )}
            {latestActivity && (
              <div className={styles.activityLine}>
                <Loader2 size={14} className={styles.spinner} aria-hidden="true" />
                <span>{latestActivity.summary}</span>
              </div>
            )}
          </div>
        )}

        {compactionView && (
          <TranscriptCompactionNotice
            view={compactionView}
            expanded={compactionExpanded}
            copy={{
              summary: WORKBENCH.transcriptCompactionSummary,
              expandLabel: WORKBENCH.transcriptCompactionExpandLabel,
              title: WORKBENCH.transcriptCompactionTitle,
              reason: WORKBENCH.transcriptCompactionReason,
              kept: WORKBENCH.transcriptCompactionKept,
              sources: WORKBENCH.transcriptCompactionSources,
              openHistory: WORKBENCH.transcriptCompactionOpenHistory,
            }}
            onToggle={onToggleCompaction}
          />
        )}

        <div ref={chatEndRef} />
      </div>
    </div>
  );
}
