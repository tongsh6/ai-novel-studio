// Design: docs/design/ui/41-workbench-layout.md §3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01), 41§3-workbench-with-archive (aPNQT)
import { canStartDiscussion } from "../../lib/candidateDecision";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useInfiniteQuery, useQuery, useQueryClient } from "@tanstack/react-query";
import {
  agentCommandErrorReason,
  newUserMessageId,
  reconcileOutbox,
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
import { submitAuthorDecision } from "../../lib/authorDecision";
import { workTocQuery } from "../../lib/readingProjectionQuery";
import { availableMaterial, reference } from "../../lib/manuscript";
import { useComposerDrafts } from "../../hooks/useComposerDrafts";
import {
  AuthorChoiceType,
  QuestionResponseKind,
  type QuestionSkip,
  type AdoptionEdit,
  type ProseEdit,
  type ProfileEdit,
  type OutlineEdit,
  type MaterialReference,
  type AuthorDecisionAction,
  type AdoptionInboxEntry,
} from "../../lib/schemas";
import { useAppStore } from "../../lib/store";
import { COMMON, SETTINGS, WORKBENCH } from "../../lib/copy";
import { currentCreationTarget, orderedQuestions } from "../../lib/agentRunStateWire";
import { useAgentRuntime } from "../../hooks/useAgentRuntime";
import { useBookExport } from "../../hooks/useBookExport";
import { useWorkbenchShortcuts } from "../../hooks/useWorkbenchShortcuts";
import { useWorkDecisions, useDecisionReceipts } from "../../hooks/useWorkDecisions";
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
  const [statusNotice, setStatusNotice] = useState<string | null>(null);

  // Work management dialogs
  const [workDialogMode, setWorkDialogMode] = useState<"create" | "rename" | null>(null);
  const [workTitleInput, setWorkTitleInput] = useState("");
  const [renameWorkId, setRenameWorkId] = useState<string | null>(null);
  const [confirmDiscardWork, setConfirmDiscardWork] = useState<WorkDto | null>(null);

  // Provider health & settings dialog
  const providerHealth = useQuery(providerHealthQuery()).data ?? null;
  const [providerDialogOpen, setProviderDialogOpen] = useState(false);

  // Scoped drafts & submission state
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
  const { snapshot, messages, pendingAdoptions, adoptionsByInteraction, draftSources } = useMemo(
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

  const manuscripts = useComposerDrafts(workId, sessionId);
  const { ready: draftsReady, sent } = manuscripts;
  // 连接与草稿恢复先后不定。两者就绪后才核销本会话的投递。
  useEffect(() => {
    if (!channel || !workId || !sessionId || !draftsReady) return;
    let current = true;
    void reconcileOutbox(channel, workId, sessionId, sent)
      .catch(() => false)
      .then((confirmed) => {
        if (current && channel.state === "joined" && !confirmed) {
          setStatusNotice(WORKBENCH.receiptUnknown);
        }
      });
    return () => {
      current = false;
    };
  }, [channel, workId, sessionId, draftsReady, sent]);
  const openDraft = (entry: AdoptionInboxEntry) => {
    manuscripts.open(reference(entry));
    setDrawerOpen(false);
  };
  const decisions = useWorkDecisions(channel, workId, sessionId, factsReady && !readOnlySession);
  const receiptDecisions = useDecisionReceipts(decisions, messages);
  const draftKey = JSON.stringify([workId, sessionId]);
  const { inputText, setInputText } = manuscripts;
  const sending = sendingScopes.includes(draftKey);
  const pendingAction = workId ? pendingActions[workId] : undefined;
  const pendingActionKey = pendingAction?.target_ref ?? null;

  const waitingForAnswer = !!(
    runtime.agentRunState?.runtime_live && runtime.agentRunState.waiting_question_refs?.length
  );
  // 作者编辑属于作品中的原稿。档案和对话里的同一份稿件共享改句。
  const discussionBlock = waitingForAnswer
    ? WORKBENCH.discussionWaiting
    : runtime.runtimeState?.runtime_live || sending
      ? WORKBENCH.discussionBusy
      : inputText.trim()
        ? WORKBENCH.discussionHasDraft
        : null;
  const editing: CandidateEditing = {
    draftFor: (id) => manuscripts.pages[id]?.edit,
    change: manuscripts.changeEdit,
    discussionBlock,
  };
  const notice = statusNotice;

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

  const openQuestions = useMemo(
    () =>
      readOnlySession
        ? []
        : orderedQuestions(
            runtime.agentRunState,
            snapshot?.open_author_question_turn_results ?? [],
            manuscripts.replies,
          ),
    [readOnlySession, runtime.agentRunState, snapshot, manuscripts.replies],
  );

  // 刷新题目和翻历史不影响当前会话的普通输入。题内动作仍等最新资格。
  const canSend =
    manuscripts.ready &&
    socketConnected &&
    facts.isSuccess &&
    snapshot !== null &&
    runtime.runtimeKnown &&
    !readOnlySession &&
    !runtime.isCompacting;
  const canAnswer = canSend && factsReady;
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

  const handleSend = async (
    answer?: {
      questionRef: string;
      actionId: string;
      candidateRef?: string | null;
      proseEdit?: ProseEdit;
      profileEdit?: ProfileEdit;
      outlineEdit?: OutlineEdit;
      text: string;
    },
    material?: MaterialReference,
  ) => {
    const text = answer?.text ?? inputText;
    if (!answer && material && !availableMaterial(material, draftSources)) return;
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
      (answer && (!canAnswer || !questionTurn))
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

        const receipt = await sendQuestionReply(channel, workId, sessionId, turnId, text, {
          source_turn_ref: q.source_turn_ref,
          action_id: answer.actionId,
          action_type: AuthorChoiceType,
          target_ref: q.question_ref,
          idempotency_key: action.idempotency_key,
          ...(answer?.candidateRef ? { candidate_ref: answer.candidateRef } : {}),
          payload: {
            submission_id: turnId,
            prose_edit: answer.proseEdit,
            profile_edit: answer.profileEdit,
            outline_edit: answer.outlineEdit,
            question_ref: q.question_ref,
            expected_goal_version: q.goal_version,
            run_id: q.run_id,
            text,
          },
        });
        const discussing = action.candidate_ref?.startsWith("discuss:");
        if (answer.proseEdit && !discussing && receipt.action_status === "answered") {
          const source = draftSources.get(answer.proseEdit.artifact_ref);
          if (source) manuscripts.clearEdit(source.artifact_id, answer.proseEdit.edited_content);
        }
        if (answer.outlineEdit && receipt.action_status === "answered") {
          const source = draftSources.get(answer.outlineEdit.artifact_ref);
          if (source) manuscripts.clearVolumePlan(source.artifact_id);
        }
        if (q.confirmation_ref && q.material_refs && receipt.action_status === "answered") {
          const source = draftSources.get(q.material_refs[0]);
          if (source) manuscripts.clearProfileEdit(source.artifact_id);
        }
        if (discussing && navigation.current === request) composerRef.current?.focus();
        manuscripts.answered(
          q.origin_ref ?? q.question_ref,
          text,
          action.response_kind === QuestionResponseKind.inquire ? undefined : q.material_refs,
        );
        return;
      }

      let delivery;
      if (runtime.agentRunState?.runtime_live === true) {
        const refs = openQuestions[0]?.result.author_question?.material_refs;
        const visible = refs?.length === 1 ? draftSources.get(refs[0]) : undefined;
        const page = visible && manuscripts.pages[visible.artifact_id];
        const changedTitle =
          page?.chapterTitle !== undefined && page.chapterTitle !== visible?.editable_chapter_title;
        const unchanged =
          !page?.volumePlan &&
          !changedTitle &&
          (page?.edit === undefined || page.edit === visible?.payload?.body);
        const visibleMaterial =
          visible && (unchanged || material?.candidate_ref === refs?.[0]) ? refs?.[0] : undefined;
        delivery = await sendSteerMessage(
          channel,
          runtime.agentRunState.run_id,
          text,
          workId,
          sessionId,
          turnId,
          runtime.agentRunState.goal.version,
          visibleMaterial,
          material,
          manuscripts,
        );
      } else {
        delivery = await sendMessage(
          channel,
          text,
          workId,
          sessionId,
          turnId,
          material,
          manuscripts,
        );
      }

      if (delivery.turn_id) {
        sent(delivery.turn_id);
        const source = material?.volume_plan && draftSources.get(material.candidate_ref);
        if (source) manuscripts.clearVolumePlan(source.artifact_id);
      }
    } catch (err) {
      if (navigation.current === request) {
        if (answer) void refreshSessionFacts(queryClient, workId);
        setStatusNotice(WORKBENCH.creationControlNotice(agentCommandErrorReason(err), "send"));
      }
    } finally {
      setSendingScopes((prev) => prev.filter((key) => key !== draftKey));
    }
  };

  const handleQuestionControl = async (prior: string, skip?: QuestionSkip) => {
    if (!canAnswer || sending || !channel || !workId || !sessionId) return;
    const request = navigation.current;
    setSendingScopes((prev) => [...prev, draftKey]);
    setStatusNotice(null);
    try {
      await sendAgentCommand(channel, prior, skip?.action_type ?? "resume_questions", {
        work_id: workId,
        session_id: sessionId,
        ...skip,
      });
      if (!skip && request === navigation.current) setFollowLatestRequest((n) => n + 1);
    } catch (err) {
      if (request === navigation.current)
        setStatusNotice(
          WORKBENCH.creationControlNotice(agentCommandErrorReason(err), skip ? "skip" : "restore"),
        );
    } finally {
      void refreshSessionFacts(queryClient, workId);
      setSendingScopes((prev) => prev.filter((key) => key !== draftKey));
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
    const runId = runtime.runtimeState?.runtime_live
      ? runtime.runtimeState.run_id
      : recovery?.run_id;
    if (!channel || !runId || !workId || !sessionId || runtime.isCancelling) return;
    const request = navigation.current;
    try {
      await sendAgentCommand(channel, runId, "cancel", { work_id: workId, session_id: sessionId });
    } catch (err) {
      if (navigation.current === request) {
        setStatusNotice(
          runtime.isCompacting
            ? WORKBENCH.compactSessionUnknown
            : WORKBENCH.creationControlNotice(agentCommandErrorReason(err), "stop"),
        );
      }
    } finally {
      if (recovery) void refreshSessionFacts(queryClient, workId);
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
        canStartDiscussion(action) && !readOnlySession && !discussionBlock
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
      if (
        feedback &&
        editedContent !== undefined &&
        (feedback.followDiscussion || feedback.resolved)
      ) {
        manuscripts.clearEdit(action.target_ref, editedContent);
      }
      if (feedback && !owner.controller.signal.aborted && navigation.current === request) {
        setStatusNotice(feedback.notice);
        if (feedback.resolved && manuscripts.reading === "artifact:" + action.target_ref)
          manuscripts.open();
        if (feedback.followDiscussion) {
          manuscripts.open();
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

  const live = !!runtime.runtimeState?.runtime_live;
  const wait = snapshot?.question_wait;
  const recoverable =
    wait &&
    !readOnlySession &&
    runtime.runtimeKnown &&
    (!live ||
      (wait.changed &&
        runtime.agentRunState?.run_id === wait.run_id &&
        runtime.agentRunState.status === "awaiting_author"));
  const recovery = recoverable
    ? {
        ...wait,
        reply: manuscripts.replies?.[wait.origin_ref] ?? "",
        resume: () => void handleQuestionControl(wait.run_id),
      }
    : undefined;
  const current = openQuestions[0];
  const skip = current?.skip;
  const skipCurrent = skip ? () => void handleQuestionControl(current.runId, skip) : undefined;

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
            interruptedRunId={recoverable ? wait.run_id : undefined}
            onReview={openDraft}
            decisions={receiptDecisions}
            channel={channel}
            workId={workId}
            key={JSON.stringify([workId, sessionId, aroundTurnId])}
            followLatestRequest={followLatestRequest}
            workTitle={activeWork?.title ?? null}
            workOverview={snapshot?.work_overview ?? null}
            sessionId={sessionId}
            aroundTurnId={aroundTurnId}
            readOnlySession={readOnlySession}
            factsReady={factsReady}
            factsLoading={facts.isFetching || (!facts.data && !facts.isError)}
            factsError={facts.isError}
            hasOlderPages={Boolean(facts.hasNextPage)}
            fetchingOlder={facts.isFetchingNextPage}
            messages={messages}
            replies={manuscripts.replies}
            inQuestion={
              openQuestions[0]?.result.author_question?.options.some((o) =>
                o.value.startsWith("discuss:"),
              )
                ? openQuestions[0].result.author_question?.material_refs?.[0]
                : undefined
            }
            adoptionsByInteraction={adoptionsByInteraction}
            draftSources={draftSources}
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
          />

          <ComposerDock
            manuscripts={{ controller: manuscripts, channel, workId }}
            draftSources={draftSources}
            composerRef={composerRef}
            inputText={inputText}
            creationTarget={activeTarget}
            onInputChange={setInputText}
            statusNotice={notice}
            runtimeNotice={runtime.runtimeNotice}
            onDismissStatusNotice={() => setStatusNotice(null)}
            openQuestions={openQuestions}
            waitingForAnswer={waitingForAnswer}
            onSkip={skipCurrent}
            recovery={recovery}
            onQuestionReplyChange={manuscripts.changeReply}
            readOnlySession={readOnlySession}
            socketConnected={socketConnected}
            runLive={runtime.agentRunState?.runtime_live === true}
            isCancelling={runtime.isCancelling}
            sending={sending}
            canSend={canSend}
            canAnswer={canAnswer}
            compactionState={runtime.compactionState}
            canCompact={canCompact}
            onCompact={() => void handleCompact()}
            onSend={(answer, material) => void handleSend(answer, material)}
            onCancel={() => void handleCancel()}
          />
        </section>

        {drawerOpen && (
          <ArchiveDrawer
            onReview={manuscripts.ready ? openDraft : undefined}
            key={workId}
            readOnlySession={readOnlySession}
            sessionId={sessionId}
            hasDraft={!!inputText.trim()}
            prepareDiscussion={
              readOnlySession ||
              !factsReady ||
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
            currentQuestions={openQuestions.flatMap(
              ({ result }) => result.author_question?.later_ref ?? [],
            )}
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
