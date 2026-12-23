// Design: docs/design/ui/41-workbench-layout.md §4.2, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
import type { DecisionView } from "../../hooks/useWorkDecisions";
import { WorkDecisions } from "../shared/WorkDecisions";
import { useLayoutEffect, useMemo, useRef } from "react";
import { narrativePreviews } from "../../lib/agentRunStateWire";
import { Feather, Loader2 } from "lucide-react";
import type { Channel } from "phoenix";

import type { AdoptionInboxEntry } from "../../lib/schemas";
import type { AgentEventData } from "../../lib/socket";
import type { TranscriptCompactionView } from "../../lib/transcriptCompactionView";
import type { ChatMessageFromTranscript, WorkCreationOverview } from "../../lib/sessions";
import { WORKBENCH } from "../../lib/copy";
import { decisionReceiptsForTimeline } from "../../lib/workDecisions";
import { AdoptionCards } from "../shared/AdoptionCards";
import { MarkdownText } from "../shared/MarkdownText";
import { Banner, Button, EmptyState } from "../ui";
import { TranscriptCompactionNotice } from "./TranscriptCompactionNotice";
import styles from "./ConversationTimeline.module.css";

// Keep the visible message at its viewport-relative position, even if older
// messages or changes to preceding cards alter the document height.
function readingAnchor(area: HTMLDivElement) {
  const top = area.getBoundingClientRect().top;
  for (const message of area.querySelectorAll<HTMLElement>('[id^="discussion-"]')) {
    const rect = message.getBoundingClientRect();
    if (rect.bottom > top) return { id: message.id, offset: rect.top - top };
  }
  return null;
}

// 已接回的题在新记录下沿用原草稿。退出等待的题只能回看，不能再提交。
function inConversation(
  message: ChatMessageFromTranscript,
  current: string | null,
  reply?: string,
) {
  const result = message.turnResult;
  if (result?.agent_run?.transition_reason?.code === "author_decision_required") return false;
  const question = result?.author_question;
  if (!question) return true;
  if (question.close_reason === "transferred") return false;
  if (question.close_reason === "covered") return !!reply;
  return question.status !== "open" || question.run_id !== current;
}

export interface ConversationTimelineProps {
  interruptedRunId?: string;
  inQuestion?: string;
  decisions?: DecisionView;
  channel?: Channel | null;
  workId?: string | null;

  workTitle: string | null;
  workOverview: WorkCreationOverview | null;
  sessionId: string | null;
  aroundTurnId: string | null;
  followLatestRequest: number;
  readOnlySession: boolean;
  factsReady: boolean;
  factsLoading: boolean;
  factsError: boolean;
  hasOlderPages: boolean;
  fetchingOlder: boolean;
  messages: ChatMessageFromTranscript[];
  replies?: Readonly<Record<string, string>>;
  adoptionsByInteraction: Map<string, AdoptionInboxEntry[]>;
  draftSources?: ReadonlyMap<string, AdoptionInboxEntry>;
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
  onReview?: (entry: AdoptionInboxEntry) => void;
}

export function ConversationTimeline({
  channel,
  workId,

  workTitle,
  workOverview,
  sessionId,
  aroundTurnId,
  followLatestRequest,
  decisions,
  readOnlySession,
  factsReady,
  factsLoading,
  factsError,
  hasOlderPages,
  fetchingOlder,
  messages,
  replies,
  adoptionsByInteraction,
  inQuestion,
  draftSources,
  isRunning,
  runtimeRunId,
  interruptedRunId,
  runtimeEvents,
  latestActivity,
  compactionView,
  compactionExpanded,
  onToggleCompaction,
  onReturnLatest,
  onLoadOlder,
  onSelectStarterPrompt,
  onReview,
}: ConversationTimelineProps) {
  const chatAreaRef = useRef<HTMLDivElement | null>(null);
  // The parent keys this viewport by session and explicit history location.
  const entriesFor = (id: string) =>
    (adoptionsByInteraction.get(id) ?? []).filter(
      (entry) => !inQuestion || "artifact:" + entry.artifact_id !== inQuestion,
    );
  const following = useRef(aroundTurnId === null);
  const anchor = useRef<ReturnType<typeof readingAnchor>>(null);
  const searchPositioned = useRef(false);
  const appliedFollowRequest = useRef(followLatestRequest);
  const previews = useMemo(
    () =>
      readOnlySession
        ? []
        : narrativePreviews(sessionId, runtimeRunId, isRunning, runtimeEvents, messages),
    [readOnlySession, sessionId, runtimeRunId, isRunning, runtimeEvents, messages],
  );

  const receiptsByMessage = useMemo(
    () =>
      decisionReceiptsForTimeline(messages, !readOnlySession && isRunning ? runtimeRunId : null),
    [messages, readOnlySession, isRunning, runtimeRunId],
  );

  const searchMessageId = aroundTurnId
    ? messages.find((message) => message.turnId === aroundTurnId)?.interactionId
    : undefined;

  const handleScroll = () => {
    const area = chatAreaRef.current;
    if (!area) return;
    following.current =
      aroundTurnId === null && area.scrollHeight - area.clientHeight - area.scrollTop <= 32;
    anchor.current = following.current ? null : readingAnchor(area);
  };

  const handleLoadOlder = () => {
    const area = chatAreaRef.current;
    if (area) {
      following.current = false;
      anchor.current = readingAnchor(area);
    }
    onLoadOlder();
  };

  // Restore before paint. Data delivery is not a navigation request: prepends,
  // stream updates and refreshed cards must not pull a reader to the bottom.
  useLayoutEffect(() => {
    const area = chatAreaRef.current;
    if (!area) return;
    if (appliedFollowRequest.current !== followLatestRequest) {
      appliedFollowRequest.current = followLatestRequest;
      following.current = aroundTurnId === null;
      anchor.current = null;
    }
    if (searchMessageId && !searchPositioned.current) {
      const target = document.getElementById(`discussion-${searchMessageId}`);
      if (target && area.contains(target)) {
        target.scrollIntoView({ block: "center" });
        searchPositioned.current = true;
      }
    } else if (following.current) {
      area.scrollTop = area.scrollHeight;
    } else if (anchor.current) {
      const target = document.getElementById(anchor.current.id);
      if (target && area.contains(target)) {
        area.scrollTop +=
          target.getBoundingClientRect().top -
          area.getBoundingClientRect().top -
          anchor.current.offset;
      }
    }
    anchor.current = following.current ? null : readingAnchor(area);
  });
  const showEmptyWelcome =
    Boolean(workTitle && sessionId) &&
    messages.length === 0 &&
    !isRunning &&
    previews.length === 0 &&
    !factsLoading &&
    !factsError;

  return (
    <div
      ref={chatAreaRef}
      className={styles.chatArea}
      role="region"
      aria-label={WORKBENCH.discussionRegionLabel}
      onScroll={handleScroll}
    >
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
            <Button variant="secondary" size="sm" loading={fetchingOlder} onClick={handleLoadOlder}>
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
            title={
              workOverview && WORKBENCH.hasCreativeAssets(workOverview)
                ? WORKBENCH.continueWelcomeTitle(workTitle)
                : WORKBENCH.sessionWelcomeTitle(workTitle)
            }
            description={WORKBENCH.welcomeDescription}
            actions={WORKBENCH.sessionStarterPrompts(workOverview).map((item) => (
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

        {messages.map((msg) => {
          const question = msg.turnResult?.author_question;
          const reply =
            question && question.status !== "open" && question.close_reason !== "transferred"
              ? replies?.[question.origin_ref ?? question.question_ref]
              : undefined;
          if (!readOnlySession && !inConversation(msg, interruptedRunId ?? runtimeRunId, reply))
            return null;
          const entries = entriesFor(msg.interactionId);
          const receipts = receiptsByMessage.get(msg.interactionId) ?? [];
          const process = msg.turnResult?.assistant_message.presentation === "process";
          if (
            msg.turnResult?.work_decisions?.length &&
            !receipts.length &&
            !msg.text &&
            !question &&
            !entries.length
          )
            return null;
          if (
            !readOnlySession &&
            inQuestion &&
            !msg.text &&
            !msg.turnResult?.work_decisions &&
            adoptionsByInteraction.get(msg.interactionId)?.length &&
            !entries.length
          )
            return null;
          return (
            <div
              key={msg.interactionId}
              id={`discussion-${msg.interactionId}`}
              className={styles.messageGroup}
            >
              <div className={msg.role === "user" ? styles.userMsg : styles.assistantMsg}>
                <div className={styles.role}>
                  {msg.role === "user"
                    ? WORKBENCH.authorRoleLabel
                    : (msg.turnResult?.work_decisions && !msg.text) ||
                        msg.turnResult?.status === "failed" ||
                        msg.turnResult?.status === "cancelled" ||
                        (msg.turnResult?.agent_run?.transition_reason &&
                          !msg.turnResult.assistant_message.provider_call_ref)
                      ? WORKBENCH.creationSystemNotice
                      : WORKBENCH.creationAssistantLabel}
                </div>
                {msg.text !== "" &&
                  (process ? (
                    <details
                      className={styles.reviewContext}
                      open={
                        isRunning &&
                        !readOnlySession &&
                        msg.turnResult?.agent_run?.run_id === runtimeRunId
                      }
                    >
                      <summary>{WORKBENCH.creationProcessLabel}</summary>
                      <div className={styles.assistantBody}>
                        <MarkdownText text={msg.text} />
                      </div>
                    </details>
                  ) : (
                    <div className={msg.role === "user" ? styles.userBubble : styles.assistantBody}>
                      <MarkdownText text={msg.text} />
                    </div>
                  ))}
                {decisions && receipts.length > 0 && (
                  <WorkDecisions controller={decisions} receipts={receipts} />
                )}
                {question?.status === "answered" && (
                  <div className={styles.role}>{WORKBENCH.authorQuestionAnswered}</div>
                )}
                {question?.status === "closed" && (
                  <div className={styles.role}>
                    {question.close_reason === "deferred"
                      ? WORKBENCH.authorQuestionDeferred
                      : WORKBENCH.authorQuestionClosed}
                  </div>
                )}
                {question && reply && (
                  <details className={styles.reviewContext}>
                    <summary>{WORKBENCH.localReplyDraft}</summary>
                    {question.options.length > 0 && (
                      <ul>
                        {question.options.map((option) => (
                          <li key={option.value}>
                            {option.label}
                            {option.effect && ` · ${option.effect}`}
                          </li>
                        ))}
                      </ul>
                    )}
                    <div className={styles.reply}>{reply}</div>
                  </details>
                )}
              </div>
              <AdoptionCards
                draftSources={draftSources}
                entries={entries}
                channel={channel}
                workId={workId}
                disabled={!factsReady}
                onReview={onReview}
              />
            </div>
          );
        })}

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
      </div>
    </div>
  );
}
