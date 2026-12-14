// Design: docs/design/ui/41-workbench-layout.md §4.2, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import type { DecisionView } from "../../hooks/useWorkDecisions";
import { WorkDecisions } from "../shared/WorkDecisions";
import { useLayoutEffect, useMemo, useRef } from "react";
import { narrativePreviews } from "../../lib/agentRunStateWire";
import { Feather, Loader2 } from "lucide-react";
import type { Channel } from "phoenix";

import type { AdoptionAction, AdoptionEdit, AdoptionInboxEntry } from "../../lib/schemas";
import type { AgentEventData } from "../../lib/socket";
import type { TranscriptCompactionView } from "../../lib/transcriptCompactionView";
import type { ChatMessageFromTranscript, WorkCreationOverview } from "../../lib/sessions";
import { DRAFT_REVIEW, WORKBENCH } from "../../lib/copy";
import { AdoptionCards, type CandidateEditing } from "../shared/AdoptionCards";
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

// 提问的操作和等待状态只在底部出现。已回答的原话仍留在过程里。
function inConversation(message:ChatMessageFromTranscript, current?:string|null){
  const result=message.turnResult;
  if(result?.agent_run?.transition_reason?.code==="author_decision_required")return false;
  const question=result?.author_question;
  return !question || (question.close_reason!=="transferred" && question.close_reason!=="covered" && !(question.status==="open"&&question.run_id===current));
}

export interface ConversationTimelineProps {
  interruptedRunId?:string;
  decisions?: DecisionView;
  channel?: Channel | null;
  workId?: string | null;

  workTitle: string | null;
  workOverview: WorkCreationOverview | null;
  pendingCount: number | null;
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
  adoptionsByInteraction: Map<string, AdoptionInboxEntry[]>;
  pendingActionKey: string | null;
  editing?: CandidateEditing;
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
  onReview?:(entry:AdoptionInboxEntry)=>void;
  onAdoption: (action: AdoptionAction, editedContent?: AdoptionEdit) => void;
}

export function ConversationTimeline({
  channel,
  workId,

  workTitle,
  workOverview,
  pendingCount,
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
  adoptionsByInteraction,
  pendingActionKey,
  editing,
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
  onAdoption,
  onReview,
}: ConversationTimelineProps) {
  const chatAreaRef = useRef<HTMLDivElement | null>(null);
  // The parent keys this viewport by session and explicit history location.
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
            title={workOverview && pendingCount !== null && WORKBENCH.hasCreativeAssets(workOverview, pendingCount)
              ? WORKBENCH.continueWelcomeTitle(workTitle)
              : WORKBENCH.sessionWelcomeTitle(workTitle)}
            description={WORKBENCH.welcomeDescription}
            actions={WORKBENCH.sessionStarterPrompts(workOverview, pendingCount).map((item) => (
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

        {messages.filter(msg=>readOnlySession||inConversation(msg,interruptedRunId??runtimeRunId)).map((msg) => (
          <div
            key={msg.interactionId}
            id={`discussion-${msg.interactionId}`}
            className={styles.messageGroup}
          >
            <div className={msg.role === "user" ? styles.userMsg : styles.assistantMsg}>
              <div className={styles.role}>
                {msg.role === "user"
                  ? WORKBENCH.authorRoleLabel
                  : (msg.turnResult?.work_decisions && !msg.text) || msg.turnResult?.status === "failed" ||
                      msg.turnResult?.status === "cancelled" ||
                      (msg.turnResult?.agent_run?.transition_reason &&
                        !msg.turnResult.assistant_message.provider_call_ref)
                    ? WORKBENCH.creationSystemNotice
                    : WORKBENCH.creationAssistantLabel}
              </div>
              {msg.text !== "" && (
                <div className={msg.role === "user" ? styles.userBubble : styles.assistantBody}>
                  {msg.turnResult?.assistant_message.review_ref ? (
                    <details className={styles.reviewContext}>
                      <summary>{DRAFT_REVIEW.context}</summary>
                      <MarkdownText text={msg.text}/>
                    </details>
                  ) : (
                    <MarkdownText text={msg.text} />
                  )}
                </div>
              )}
              {decisions && msg.turnResult?.work_decisions && <WorkDecisions controller={decisions} receipts={msg.turnResult.work_decisions}/>}
              {msg.turnResult?.author_question?.status === "answered" && (
                <div className={styles.role}>{WORKBENCH.authorQuestionAnswered}</div>
              )}
              {msg.turnResult?.author_question?.status === "closed" && (
                <div className={styles.role}>{msg.turnResult.author_question.close_reason === "deferred"
                  ? WORKBENCH.authorQuestionDeferred : WORKBENCH.authorQuestionClosed}</div>
              )}
            </div>
            <AdoptionCards
              draftSources={draftSources}
              editing={editing}
              entries={adoptionsByInteraction.get(msg.interactionId) ?? []}
              channel={channel}
              workId={workId}
              pendingActionKey={pendingActionKey}
              readOnly={readOnlySession || !factsReady}
              onReview={onReview}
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
      </div>
    </div>
  );
}
