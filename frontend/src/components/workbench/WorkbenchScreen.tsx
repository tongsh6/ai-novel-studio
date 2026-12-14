// Design: docs/design/ui/41-workbench-layout.md §3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { canStartDiscussion } from "../../lib/candidateDecision";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useInfiniteQuery, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  agentCommandErrorReason,
  newUserMessageId,
  sendAgentCommand,
  sendMessage,
  sendSteerMessage,
  sendQuestionReply,
} from "../../lib/socket";
import {
  archiveWorkSession,
  createWorkSession,
  refreshSessionFacts,
  resolveActiveSession,
  searchSessionHits,
  searchSessions,
  sessionFactsQuery,
  sessionFactsView,
  type SessionSearchHit,
  type WorkSessionDto,
} from "../../lib/sessions";
import {
  createWork,
  discardWork,
  ensureInitialWork,
  refreshWorkFacts,
  reloadWorks,
  renameWork,
  worksQuery,
  type WorkDto,
} from "../../lib/works";
import { restoreModelProviderPreferences } from "../../lib/modelProvider";
import { providerHealthQuery, refreshProviderHealth } from "../../lib/providerHealth";
import { closuresAfterAdoption, closeOriginals, submitAuthorDecision } from "../../lib/authorDecision";
import { workTocQuery } from "../../lib/readingProjectionQuery";
import { useDraftReview } from "../../hooks/useDraftReview";
import { DRAFT_REVIEW } from "../../lib/copy";
import { LaterDrafts } from "../archive/DecisionShelf";
import { AuthorChoiceType, type AdoptionEdit, type AuthorDecisionAction, type DraftRequest, type AdoptionInboxEntry } from "../../lib/schemas";
import { useAppStore } from "../../lib/store";
import { COMMON, SETTINGS, WORKBENCH } from "../../lib/copy";
import { currentCreationTarget } from "../../lib/agentRunStateWire";
import { useAgentRuntime } from "../../hooks/useAgentRuntime";
import { useBookExport } from "../../hooks/useBookExport";
import { useWorkbenchShortcuts } from "../../hooks/useWorkbenchShortcuts";
import { useWorkDecisions,useDecisionReceipts } from "../../hooks/useWorkDecisions";
import { useWorkspaceConnection } from "../../hooks/useWorkspaceConnection";
import { ArchiveDrawer } from "../archive/ArchiveDrawer";
import type { CandidateEditing } from "../shared/AdoptionCards";
import { ProviderSettingsDialog } from "../settings/ProviderSettingsDialog";
import { ExportBookDialog } from "../shared/ExportBookDialog";
import { ComposerDock } from "./ComposerDock";
import { ConversationTimeline } from "./ConversationTimeline";
import { WorkbenchTopBar } from "./WorkbenchTopBar";
import { WorkManageDialogs } from "./WorkManageDialogs";
import styles from "./WorkbenchScreen.module.css";

export function WorkbenchScreen() {
  const queryClient = useQueryClient();
  const { workId, selectWork, openReading, connection } = useAppStore();
  const works = useQuery(worksQuery()).data ?? [];

  // Navigation is a selection, not another mutable session snapshot (07 §2.6).
  const [selection, setSelection] = useState<{
    workId: string;
    sessionId: string;
    aroundTurnId: string | null;
  } | null>(null);
  const navigation = useRef(0);

  const [sessionSearch, setSessionSearch] = useState("");
  const [sessionPopoverOpen, setSessionPopoverOpen] = useState(false);
  const [creatingSession, setCreatingSession] = useState(false);

  // Per 40-ui-overview.md §7.1 and 48 §5: archive drawer starts collapsed so conversation leads.
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [compactionExpanded, setCompactionExpanded] = useState(false);
  const [followLatestRequest, setFollowLatestRequest] = useState(0);
  const [statusNotice, setStatusNotice] = useState<string | { message: string; adoptedId: string } | null>(null);

  // Work management dialogs
  const [workDialogMode, setWorkDialogMode] = useState<"create" | "rename" | null>(null);
  const [workTitleInput, setWorkTitleInput] = useState("");
  const [renameWorkId, setRenameWorkId] = useState<string | null>(null);
  const [confirmDiscardWork, setConfirmDiscardWork] = useState<WorkDto | null>(null);

  // Provider health & settings dialog
  const providerHealth = useQuery(providerHealthQuery()).data ?? null;
  const [providerDialogOpen, setProviderDialogOpen] = useState(false);

  // Scoped drafts & submission state
  const [drafts, setDrafts] = useState<Record<string, string>>({});
  const [candidateEdits, setCandidateEdits] = useState<Record<string, AdoptionEdit>>({});
  const [sendingScopes, setSendingScopes] = useState<string[]>([]);
  const [pendingActions, setPendingActions] = useState<Record<string, AuthorDecisionAction>>({});
  const decisionOwners = useRef(
    new Map<
      string,
      { controller: AbortController; sessionId: string; aroundTurnId: string | null }
    >(),
  );
  const composerRef = useRef<HTMLTextAreaElement | null>(null);

  const activeWork = works.find((work) => work.id === workId) ?? null;
  const sessionId = selection?.workId === workId ? (selection?.sessionId ?? null) : null;
  const aroundTurnId = sessionId ? (selection?.aroundTurnId ?? null) : null;
  const channel =
    connection && connection.workId === workId && connection.sessionId === sessionId
      ? connection.channel
      : null;
  const socketConnected = channel !== null;

  const runtime = useAgentRuntime(channel);
  useWorkspaceConnection({
    workId,
    sessionId,
    queryClient,
    onRuntimeFrame: runtime.handleFrame,
    onRuntimeClear: runtime.clearRuntime,
    onStatusNotice: setStatusNotice,
  });

  const exportState = useBookExport(channel, activeWork?.id ?? null);

  const facts = useInfiniteQuery(
    sessionFactsQuery(workId, sessionId, aroundTurnId, socketConnected),
  );
  const { snapshot, messages, pendingAdoptions, pendingDecisionCount, adoptionsByInteraction, draftSources } = useMemo(
    () => sessionFactsView(facts.data?.pages),
    [facts.data],
  );
  const sessionList = useQuery({
    queryKey: ["work-sessions", workId, sessionSearch],
    queryFn: ({ signal }) => searchSessions(workId!, sessionSearch, signal),
    enabled: Boolean(workId),
    retry: false,
  });
  const search = useQuery({
    queryKey: ["session-search-hits", workId, sessionSearch],
    queryFn: ({ signal }) => searchSessionHits(workId!, sessionSearch, signal),
    enabled: Boolean(workId && sessionSearch.trim()),
    retry: false,
  });

  const sessions = sessionList.data ?? [];
  const searchHits = sessionSearch.trim() ? (search.data ?? []) : [];
  const activeSession = snapshot?.session ?? sessions.find((item) => item.id === sessionId) ?? null;
  const readOnlySession = Boolean(snapshot?.read_only || aroundTurnId);
  const factsReady =
    socketConnected && facts.isSuccess && !facts.isFetching && !facts.isStale && snapshot !== null;

  const manuscripts=useDraftReview(workId,sessionId,draftSources,!!snapshot&&!readOnlySession);
  const openDraft=(entry:AdoptionInboxEntry)=>{
    manuscripts.open(entry);
    setDrawerOpen(false);
  };
  const decisions = useWorkDecisions(channel,workId,sessionId,factsReady && !readOnlySession);
  const receiptDecisions=useDecisionReceipts(decisions,messages);
  const draftKey = JSON.stringify([workId, sessionId]);
  const inputText = drafts[draftKey] ?? "";
  const setInputText = useCallback(
    (text: string) => setDrafts((prev) => ({ ...prev, [draftKey]: text })),
    [draftKey],
  );
  const sending = sendingScopes.includes(draftKey);
  const pendingAction = workId ? pendingActions[workId] : undefined;
  const pendingActionKey = pendingAction?.target_ref ?? null;

  // 作者编辑属于作品中的原稿。档案和对话里的同一份稿件共享改句。
  const editKey = (id: string) => JSON.stringify([workId, id]);
  const discussionBlock = runtime.agentRunState?.runtime_live && runtime.agentRunState.waiting_question_refs?.length
    ? WORKBENCH.discussionWaiting
    : runtime.runtimeState?.runtime_live || sending
      ? WORKBENCH.discussionBusy
      : inputText.trim() ? WORKBENCH.discussionHasDraft : null;
  const editing: CandidateEditing = {
    draftFor: (id) => manuscripts.pages[id]?.edit ?? candidateEdits[editKey(id)],
    change: (id, draft) => {
      const key = editKey(id);
      setCandidateEdits((previous) => {
        const next = { ...previous };
        if (draft === null) delete next[key];
        else next[key] = draft;
        return next;
      });
    },
    discussionBlock,
  };
  const originals = statusNotice && typeof statusNotice !== "string" && factsReady && !readOnlySession
    ? closuresAfterAdoption(pendingAdoptions, statusNotice.adoptedId, editing.draftFor) : [];
  const notice = typeof statusNotice === "string" ? statusNotice : statusNotice?.message ?? null;

  // A directory correction must reconcile even if the drawer closes. This is
  // the same authoritative TOC query as the drawer, not another projection.
  useQuery({
    ...workTocQuery(channel, workId),
    enabled: Boolean(channel && workId && pendingAction?.action_type === "remove_empty_chapter"),
  });

  useEffect(() => {
    const owners = decisionOwners.current;
    return () => {
      if (!workId) return;
      const owner = owners.get(workId);
      if (owner?.sessionId === sessionId && owner.aroundTurnId === aroundTurnId)
        owner.controller.abort();
    };
  }, [workId, sessionId, aroundTurnId]);

  const openQuestions = useMemo(() => {
    const run=runtime.agentRunState;
    if(readOnlySession||run?.runtime_live!==true||run.phase==="cancelling")return [];
    const liveRefs=new Set(run.open_question_refs);
    const waiting=new Set(run.waiting_question_refs);
    return (snapshot?.open_author_question_turn_results??[]).flatMap(result=>{
      const q=result.author_question;
      if(q?.status!=="open" || q.run_id!==run.run_id||q.goal_version!==run.goal.version||!liveRefs.has(q.question_ref))return [];
      return [{result,waiting:run.status==="awaiting_author"&&waiting.has(q.question_ref),
        reply:manuscripts.replies?.[q.origin_ref??q.question_ref]??""}];
    });
  },[readOnlySession,runtime.agentRunState,snapshot,manuscripts.replies]);

  const canSend = factsReady && runtime.runtimeKnown && !readOnlySession && !runtime.isCompacting;
  const canCompact =
    factsReady &&
    runtime.runtimeKnown &&
    !readOnlySession &&
    !sending &&
    runtime.runtimeState?.runtime_live !== true;

  const refreshHealth = useCallback(() => refreshProviderHealth(queryClient), [queryClient]);

  const loadWork = useCallback(
    async (id: string) => {
      const request = ++navigation.current;
      selectWork(id);
      setStatusNotice(null);
      setSessionPopoverOpen(false);
      try {
        const session = await resolveActiveSession(id);
        if (navigation.current !== request) return;
        setSelection({ workId: id, sessionId: session.id, aroundTurnId: null });
        void queryClient.invalidateQueries({ queryKey: ["work-sessions", id] });
        void refreshSessionFacts(queryClient, id);
      } catch {
        if (navigation.current === request) setStatusNotice(WORKBENCH.discussionReadFailed);
      }
    },
    [queryClient, selectWork],
  );

  // Initial boot: hydrate model provider config & open initial work
  useEffect(() => {
    let cancelled = false;
    void (async () => {
      let restoreFailed = false;
      await restoreModelProviderPreferences().catch(() => {
        restoreFailed = true;
      });
      await refreshHealth().catch(() => undefined);
      try {
        let all = await queryClient.fetchQuery(worksQuery());
        if (cancelled) return;
        if (all.length === 0) {
          await ensureInitialWork({ title: COMMON.untitledWork });
          all = await reloadWorks(queryClient);
        }
        if (!cancelled && all[0]) await loadWork(all[0].id);
        if (!cancelled && restoreFailed) setStatusNotice(SETTINGS.restoreFailed);
      } catch {
        if (!cancelled) setStatusNotice(WORKBENCH.workOpenFailed);
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [loadWork, refreshHealth, queryClient]);

  const handleCreateSession = useCallback(async () => {
    if (!workId || creatingSession) return;
    const request = ++navigation.current;
    setCreatingSession(true);
    try {
      const created = await createWorkSession(workId, { title: WORKBENCH.sessionNewTitle });
      void queryClient.invalidateQueries({ queryKey: ["work-sessions", workId] });
      void refreshSessionFacts(queryClient, workId);
      if (navigation.current === request) {
        setSelection({ workId, sessionId: created.id, aroundTurnId: null });
        setSessionSearch("");
        setSessionPopoverOpen(false);
      }
    } catch {
      if (navigation.current === request) setStatusNotice(WORKBENCH.discussionCreateFailed);
    } finally {
      setCreatingSession(false);
    }
  }, [workId, creatingSession, queryClient]);

  useWorkbenchShortcuts({
    onOpenSettings: useCallback(() => setProviderDialogOpen(true), []),
    onToggleArchive: useCallback(() => setDrawerOpen((open) => !open), []),
    onOpenReading: useCallback(() => openReading(), [openReading]),
    onCreateSession: useCallback(() => void handleCreateSession(), [handleCreateSession]),
    onExportBook: useCallback(() => void exportState.startExport(), [exportState]),
  });

  const handleSend = async (answer?: {
    questionRef: string;
    actionId: string;
    candidateRef?: string | null;
    text: string;
  },review?:{request:DraftRequest;text:string}) => {
    const text = review?.text ?? answer?.text ?? inputText;
    if(review&&runtime.agentRunState?.runtime_live)return;
    const questionTurn = answer
      ? openQuestions.find(
          ({ result }) => result.author_question?.question_ref === answer.questionRef,
        )?.result
      : undefined;
    if (
      (!text.trim() && !answer?.candidateRef) ||
      !channel ||
      !workId ||
      !sessionId ||
      !canSend ||
      sending ||
      runtime.isCancelling ||
      (answer && !questionTurn)
    ) {
      return;
    }

    const request = navigation.current;
    setSendingScopes((prev) => [...prev, draftKey]);
    setStatusNotice(null);
    const turnId = newUserMessageId();
    setFollowLatestRequest((value) => value + 1);

    try {
      if (answer && questionTurn?.author_question) {
        const q = questionTurn.author_question;
        const action = questionTurn.available_actions?.find(
          (item) => item.action_id === answer.actionId,
        );
        if (!action?.idempotency_key) throw new Error("question_changed");

        await sendQuestionReply(channel, workId, sessionId, turnId, text, {
          source_turn_ref: q.source_turn_ref,
          action_id: answer.actionId,
          action_type: AuthorChoiceType,
          target_ref: q.question_ref,
          idempotency_key: action.idempotency_key,
          ...(answer?.candidateRef ? { candidate_ref: answer.candidateRef } : {}),
          payload: {
            submission_id: turnId,
            question_ref: q.question_ref,
            expected_goal_version: q.goal_version,
            run_id: q.run_id,
            text,
          },
        });
        manuscripts.changeReply(q.origin_ref??q.question_ref,"",text);
        return;
      } else if (runtime.agentRunState?.runtime_live === true) {
        await sendSteerMessage(
          channel,
          runtime.agentRunState.run_id,
          text,
          workId,
          sessionId,
          turnId,
          runtime.agentRunState.goal.version,
        );
      } else {
        await sendMessage(channel, text, workId, sessionId, turnId,review?.request);
      }

      if(review){
        const base=draftSources.get(review.request.candidate_ref);
        if(base)manuscripts.sent(base.artifact_id,text);
        return;
      }
      setDrafts((prev)=>prev[draftKey]===text?{...prev,[draftKey]:""}:prev);
    } catch (err) {
      if (navigation.current === request) {
        if(answer)void refreshSessionFacts(queryClient,workId);
        setStatusNotice(WORKBENCH.creationControlNotice(agentCommandErrorReason(err), "send"));
      }
    } finally {
      setSendingScopes((prev) => prev.filter((key) => key !== draftKey));
    }
  };

  const handleResumeQuestions = async (prior:string) => {
    if(!canSend || sending || !channel || !workId || !sessionId)return;
    const request=navigation.current;
    setSendingScopes(prev=>[...prev,draftKey]);
    setStatusNotice(null);
    try{
      await sendAgentCommand(channel,prior,"resume_questions",{work_id:workId,session_id:sessionId});
      if(request===navigation.current)setFollowLatestRequest(n=>n+1);
    } catch(err){
      if(request===navigation.current)setStatusNotice(WORKBENCH.creationControlNotice(agentCommandErrorReason(err),"restore"));
    } finally {
      void refreshSessionFacts(queryClient,workId);
      setSendingScopes(prev=>prev.filter(key=>key!==draftKey));
    }
  };

  const handleCompact = async () => {
    if (!channel || !workId || !sessionId || !canCompact) return;
    const request = navigation.current;
    setSendingScopes((prev) => [...prev, draftKey]);
    setStatusNotice(null);
    try {
      await sendAgentCommand(channel, null, "compact", { work_id: workId, session_id: sessionId });
    } catch (err) {
      if (navigation.current === request) {
        const reason = agentCommandErrorReason(err);
        setStatusNotice(
          reason === "session_busy" || reason === "session_read_only" || reason === "scope_mismatch"
            ? WORKBENCH.creationControlNotice(reason, "restore")
            : WORKBENCH.compactSessionUnknown,
        );
      }
    } finally {
      setSendingScopes((prev) => prev.filter((key) => key !== draftKey));
    }
  };

  const handleCancel = async () => {
    if (
      !channel ||
      !runtime.runtimeState?.run_id ||
      runtime.runtimeState.runtime_live !== true ||
      runtime.isCancelling
    ) {
      return;
    }
    const request = navigation.current;
    try {
      await sendAgentCommand(channel, runtime.runtimeState.run_id, "cancel");
    } catch (err) {
      if (navigation.current === request) {
        setStatusNotice(
          runtime.isCompacting
            ? WORKBENCH.compactSessionUnknown
            : WORKBENCH.creationControlNotice(agentCommandErrorReason(err), "stop"),
        );
      }
    }
  };

  const handleAuthorDecision = async (
    action: AuthorDecisionAction,
    editedContent?: AdoptionEdit,
  ) => {
    if (
      !channel ||
      !connection?.socket.isConnected() ||
      !workId ||
      !sessionId ||
      !factsReady ||
      decisionOwners.current.has(workId)
    )
      return;
    if (
      action.action_type === "remove_empty_chapter" &&
      (readOnlySession || action.work_id !== workId)
    )
      return;

    const request = navigation.current;
    const owner = { controller: new AbortController(), sessionId, aroundTurnId };
    decisionOwners.current.set(workId, owner);
    setPendingActions((prev) => ({ ...prev, [workId]: action }));
    setStatusNotice(null);
    try {
      const discussionSubmissionId =
        canStartDiscussion(action) &&
        !readOnlySession && !discussionBlock
          ? newUserMessageId()
          : undefined;
      const feedback = await submitAuthorDecision(
        queryClient,
        { channel, workId, sessionId, aroundTurnId },
        action,
        editedContent,
        owner.controller.signal,
        discussionSubmissionId,
      );
      if (feedback && editedContent !== undefined && (feedback.followDiscussion || feedback.resolved)) {
        manuscripts.clearEdit(action.target_ref,editedContent);
        const key = editKey(action.target_ref);
        setCandidateEdits((previous) => {
          if (previous[key] !== editedContent) return previous;
          const next = { ...previous };
          delete next[key];
          return next;
        });
      }
      if (feedback && !owner.controller.signal.aborted && navigation.current === request) {
        setStatusNotice(feedback.resolved === "adopted"
          ? { message: feedback.notice, adoptedId: action.target_ref }
          : feedback.notice);
        if(feedback.resolved)manuscripts.complete(action.target_ref);
        if(feedback.focus && "review" in action && action.review){
          const resumed=feedback.focus==="resumed";
          manuscripts.show(resumed?{viewing:action.target_ref,base:action.review.base_id}:null,resumed);
          setDrawerOpen(false);
          setStatusNotice(resumed?DRAFT_REVIEW.ready:DRAFT_REVIEW.paused(1+action.review.also.length));
        }
        if (feedback.followDiscussion) {
          manuscripts.show(null);
          setDrawerOpen(false);
          setFollowLatestRequest((value) => value + 1);
        }
      }
    } finally {
      if (decisionOwners.current.get(workId) === owner) {
        decisionOwners.current.delete(workId);
        setPendingActions((prev) => {
          const next = { ...prev };
          delete next[workId];
          return next;
        });
      }
    }
  };

  const live=!!runtime.runtimeState?.runtime_live;
  const reviewBusy=!!pendingAction||sending||!canSend;
  const wait=snapshot?.question_wait;
  const recoverable=wait&&!readOnlySession&&runtime.runtimeKnown&&(!live||
    (wait.changed&&runtime.agentRunState?.run_id===wait.run_id&&runtime.agentRunState.status==="awaiting_author"));
  const recovery=recoverable?
    {...wait,reply:manuscripts.replies?.[wait.origin_ref]??"",resume:()=>void handleResumeQuestions(wait.run_id)}:undefined;
  const later=[...manuscripts.book.later].filter(([ref])=>!openQuestions.some(q=>q.result.author_question?.later_ref===ref));
  const laterDrafts=later.length?<LaterDrafts groups={later} book={manuscripts.book} disabled={reviewBusy||live} openDraft={openDraft}
    onResume={action=>void handleAuthorDecision(action)}/>:null;

  const handleSubmitWorkDialog = async () => {
    const trimmed = workTitleInput.trim();
    if (!trimmed) return;
    const request = navigation.current;
    try {
      if (workDialogMode === "create") {
        const created = await createWork({ title: trimmed });
        await reloadWorks(queryClient);
        if (navigation.current === request) await loadWork(created.id);
      } else if (workDialogMode === "rename") {
        const target = works.find((work) => work.id === renameWorkId);
        if (!target) return;
        await renameWork(target.id, { title: trimmed, revision: target.revision });
        await refreshWorkFacts(queryClient, target.id);
      }
      setWorkDialogMode(null);
      setRenameWorkId(null);
      setWorkTitleInput("");
    } catch {
      if (navigation.current === request) setStatusNotice(WORKBENCH.workOperationFailed);
    }
  };

  const handleDiscardWork = async (work: WorkDto) => {
    const request = navigation.current;
    setConfirmDiscardWork(null);
    try {
      await discardWork(work.id, { revision: work.revision });
      let remaining = await reloadWorks(queryClient);
      if (remaining.length === 0) {
        await ensureInitialWork({ title: COMMON.untitledWork });
        remaining = await reloadWorks(queryClient);
      }
      if (navigation.current === request && useAppStore.getState().workId === work.id) {
        if (remaining[0]) await loadWork(remaining[0].id);
        else selectWork(null);
      }
    } catch {
      if (navigation.current === request) setStatusNotice(WORKBENCH.workDiscardFailed);
    }
  };

  const handleOpenSession = (session: WorkSessionDto) => {
    if (!workId || session.work_id !== workId) return;
    navigation.current += 1;
    setSelection({ workId, sessionId: session.id, aroundTurnId: null });
    setStatusNotice(null);
    setSessionPopoverOpen(false);
    void refreshSessionFacts(queryClient, workId);
  };

  const handleOpenSearchHit = (hit: SessionSearchHit) => {
    if (!workId) return;
    navigation.current += 1;
    setSelection({ workId, sessionId: hit.session_id, aroundTurnId: hit.turn_id });
    setStatusNotice(null);
    setSessionPopoverOpen(false);
  };

  const handleArchiveSession = async (session: WorkSessionDto) => {
    if (!workId || session.work_id !== workId) return;
    try {
      await archiveWorkSession(workId, session.id);
      void queryClient.invalidateQueries({ queryKey: ["work-sessions", workId] });
      void refreshSessionFacts(queryClient, workId);
    } catch {
      setStatusNotice(WORKBENCH.discussionArchiveFailed);
    }
  };

  const activeTarget =
    socketConnected && !readOnlySession
      ? currentCreationTarget(runtime.agentRunState, workId, sessionId)
      : null;
  return (
    <div className={styles.workbench}>
      <WorkbenchTopBar
        works={works}
        activeWork={activeWork}
        creationTarget={activeTarget}
        socketConnected={socketConnected}
        providerHealth={providerHealth}
        drawerOpen={drawerOpen}
        exportBusy={exportState.open}
        sessionPopoverOpen={sessionPopoverOpen}
        onSessionPopoverOpenChange={setSessionPopoverOpen}
        activeSession={activeSession}
        sessions={sessions}
        sessionSearch={sessionSearch}
        searchHits={searchHits}
        creatingSession={creatingSession}
        onSelectWork={(id) => void loadWork(id)}
        onRequestCreateWork={() => {
          setWorkTitleInput("");
          setWorkDialogMode("create");
        }}
        onRequestRenameWork={(work) => {
          setRenameWorkId(work.id);
          setWorkTitleInput(work.title);
          setWorkDialogMode("rename");
        }}
        onRequestDiscardWork={(work) => setConfirmDiscardWork(work)}
        onSessionSearch={setSessionSearch}
        onOpenSearchHit={handleOpenSearchHit}
        onOpenSession={handleOpenSession}
        onCreateSession={() => void handleCreateSession()}
        onArchiveSession={(session) => void handleArchiveSession(session)}
        onOpenReading={() => openReading()}
        onExportBook={() => void exportState.startExport()}
        onOpenProviderSettings={() => setProviderDialogOpen(true)}
        onToggleDrawer={() => setDrawerOpen((open) => !open)}
      />

      <div className={styles.mainArea} data-archive-open={drawerOpen ? "true" : undefined}>
        <section className={styles.leftColumn}>
          <ConversationTimeline
            interruptedRunId={recoverable?wait.run_id:undefined}
            onReview={manuscripts.ready?openDraft:undefined}
            decisions={receiptDecisions}
            channel={channel}
            workId={workId}
            key={JSON.stringify([workId, sessionId, aroundTurnId])}
            followLatestRequest={followLatestRequest}
            workTitle={activeWork?.title ?? null}
            workOverview={snapshot?.work_overview ?? null}
            pendingCount={snapshot ? pendingDecisionCount : null}
            sessionId={sessionId}
            aroundTurnId={aroundTurnId}
            readOnlySession={readOnlySession}
            factsReady={factsReady}
            factsLoading={facts.isFetching || (!facts.data && !facts.isError)}
            factsError={facts.isError}
            hasOlderPages={Boolean(facts.hasNextPage)}
            fetchingOlder={facts.isFetchingNextPage}
            messages={messages}
            adoptionsByInteraction={adoptionsByInteraction}
            draftSources={draftSources}
            pendingActionKey={pendingActionKey}
            editing={readOnlySession ? undefined : editing}
            isRunning={runtime.isRunning}
            runtimeRunId={runtime.agentRunState?.run_id ?? null}
            runtimeEvents={runtime.agentEvents}
            latestActivity={runtime.latestActivity}
            compactionView={runtime.compactionView}
            compactionExpanded={compactionExpanded}
            onToggleCompaction={() => setCompactionExpanded((v) => !v)}
            onReturnLatest={() => {
              if (aroundTurnId && workId && sessionId) {
                setSelection({ workId, sessionId, aroundTurnId: null });
              } else if (activeWork) {
                void loadWork(activeWork.id);
              }
            }}
            onLoadOlder={() => {
              if (facts.hasNextPage && !facts.isFetching) void facts.fetchNextPage();
            }}
            onSelectStarterPrompt={(prompt) => {
              setInputText(prompt);
              composerRef.current?.focus();
            }}
            onAdoption={(action, body) => void handleAuthorDecision(action, body)}
          />

          <ComposerDock
            manuscripts={{controller:manuscripts,channel,workId,live,disabled:reviewBusy,readOnly:readOnlySession,
              onStop:()=>void handleCancel(),onAction:(action,edited)=>void handleAuthorDecision(action,edited),
              onSend:(request,text)=>void handleSend(undefined,{request,text})}}
            composerRef={composerRef}
            inputText={inputText}
            creationTarget={activeTarget}
            onInputChange={setInputText}
            statusNotice={notice}
            originals={originals}
            onCloseOriginals={(selected) => void handleAuthorDecision(closeOriginals(selected))}
            runtimeNotice={runtime.runtimeNotice}
            onDismissStatusNotice={() => setStatusNotice(null)}
            openQuestions={openQuestions}
            recovery={recovery}
            onQuestionReplyChange={manuscripts.changeReply}
            readOnlySession={readOnlySession}
            socketConnected={socketConnected}
            runLive={runtime.agentRunState?.runtime_live === true}
            isCancelling={runtime.isCancelling}
            sending={sending}
            canSend={canSend}
            compactionState={runtime.compactionState}
            canCompact={canCompact}
            onCompact={() => void handleCompact()}
            onSend={(answer) => void handleSend(answer)}
            onCancel={() => void handleCancel()}
            onStartNewDiscussion={() => void handleCreateSession()}
          />
        </section>

        {drawerOpen && (
          <ArchiveDrawer
            laterDrafts={laterDrafts}
            onReview={manuscripts.ready?openDraft:undefined}
            key={workId}
            readOnlySession={readOnlySession}
            sessionId={sessionId}
            hasDraft={!!inputText.trim()}
            prepareDiscussion={
              readOnlySession ||
              !canSend ||
              runtime.runtimeState?.runtime_live ||
              openQuestions.length > 0
                ? undefined
                : (text: string) => {
                    if (inputText.trim()) return;
                    setInputText(text);
                    composerRef.current?.focus();
                  }
            }
            decisions={decisions}
            currentQuestions={openQuestions.flatMap(({ result }) => result.author_question?.later_ref ?? [])}
            channel={channel}
            workId={activeWork?.id ?? null}
            pendingAdoptions={pendingAdoptions}
            draftSources={draftSources}
            adoptionReady={factsReady}
            editing={readOnlySession ? undefined : editing}
            structureActionsReady={factsReady && !readOnlySession}
            pendingActionKey={pendingActionKey}
            onAdoption={
              readOnlySession
                ? undefined
                : (action, body) => void handleAuthorDecision(action, body)
            }
            onCorrectChapter={(action) => void handleAuthorDecision(action)}
          />
        )}
      </div>

      <WorkManageDialogs
        mode={workDialogMode}
        titleInput={workTitleInput}
        onTitleChange={setWorkTitleInput}
        onCloseEdit={() => setWorkDialogMode(null)}
        onSubmitEdit={() => void handleSubmitWorkDialog()}
        confirmDiscardWork={confirmDiscardWork}
        onCloseDiscard={() => setConfirmDiscardWork(null)}
        onConfirmDiscard={(work) => void handleDiscardWork(work)}
      />

      {providerDialogOpen && (
        <ProviderSettingsDialog
          onClose={() => setProviderDialogOpen(false)}
          onSaveResult={async (saved) => {
            if (saved) setStatusNotice(SETTINGS.savedNotice);
            await refreshHealth();
          }}
        />
      )}

      <ExportBookDialog state={exportState} />
    </div>
  );
}
