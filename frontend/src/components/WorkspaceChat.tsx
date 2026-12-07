// Design: docs/design/ui/41-workbench-layout.md §3
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import * as Dialog from "@radix-ui/react-dialog";
import * as DropdownMenu from "@radix-ui/react-dropdown-menu";
import { useInfiniteQuery, useQuery, useQueryClient } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import {
  BookOpen,
  ChevronDown,
  Download,
  FolderOpen,
  Loader2,
  Pencil,
  Plus,
  RefreshCw,
  Send,
  Square,
  Trash2,
  X,
} from "lucide-react";
import {
  agentCommandErrorReason,
  createSocket,
  getWritingCoordinate,
  joinWorkspace,
  newUserMessageId,
  onSessionFactsChanged,
  onAgentRuntime,
  sendAgentCommand,
  sendAuthorAction,
  sendMessage,
  sendSteerMessage,
  type AgentEventData,
} from "../lib/socket";
import {
  archiveWorkSession,
  createWorkSession,
  sessionFactsQuery,
  sessionFactsView,
  refreshSessionFacts,
  resolveActiveSession,
  sessionFactsKey,
  searchSessionHits,
  searchSessions,
  type SessionSearchHit,
  type WorkSessionDto,
} from "../lib/sessions";
import {
  createWork,
  discardWork,
  ensureInitialWork,
  worksQuery,
  reloadWorks,
  refreshWorkFacts,
  workFactQuery,
  renameWork,
  type WorkDto,
} from "../lib/works";
import {
  configureProvider,
  getProviderOptions,
  listProviderModels,
  loadAndSyncModelProviderState,
  testProviderConnection,
  type ProviderModelOption,
  type ProviderOptionsResponse,
  type ProviderId,
} from "../lib/modelProvider";
import { getProviderHealth, type ProviderHealth } from "../lib/providerHealth";
import { transcriptCompactionView } from "../lib/transcriptCompactionView";
import { applyAgentRuntimeFrame, type AgentRuntimeView } from "../lib/agentRunStateWire";
import { exportBook, pickExportDirectory } from "../lib/export";
import type { AdoptionAction } from "../lib/schemas";
import { useAppStore } from "../lib/store";
import { WORKBENCH } from "../lib/copy";
import { MarkdownText } from "./MarkdownText";
import { AdoptionCards } from "./UICards";
import { StructurePanel } from "./StructurePanel";
import { WorkspaceSessionList } from "./WorkspaceSessionList";
import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import { TranscriptCompactionNotice } from "./TranscriptCompactionNotice";
import { ModelContextWindowSettings } from "./ModelContextWindowSettings";
import styles from "./WorkspaceChat.module.css";

const NO_ACTIVITY: AgentEventData[] = [];

const STARTER_PROMPTS = [
  {
    label: "设定故事前提与基调",
    prompt: "帮我构思这部小说的题材、核心前提、主题与整体基调，并用作品概况候选提交给我确认。",
  },
  {
    label: "创建核心主角档案",
    prompt: "帮我设计主角的人物设定（身份、性格、核心动机与弱点），提交人物档案候选供我审阅。",
  },
  {
    label: "规划第一章大纲",
    prompt: "帮我规划第 1 章的开篇场景与核心冲突，提交章节大纲候选给我确认。",
  },
];

export function WorkspaceChat() {
  const queryClient = useQueryClient();
  const { workId, selectWork, openReading, setConnection, connection } = useAppStore();
  const works = useQuery(worksQuery()).data ?? [];
  // Navigation is a selection, not another mutable session snapshot.
  const [selection, setSelection] = useState<{
    workId: string;
    sessionId: string;
    aroundTurnId: string | null;
  } | null>(null);
  const navigation = useRef(0);
  const [sessionSearch, setSessionSearch] = useState("");
  const [sessionPopoverOpen, setSessionPopoverOpen] = useState(false);
  const [creatingSession, setCreatingSession] = useState(false);
  const sessionPopoverRef = useRef<HTMLDivElement | null>(null);

  const activeWork = works.find((work) => work.id === workId) ?? null;
  const sessionId = selection?.workId === workId ? (selection?.sessionId ?? null) : null;
  const aroundTurnId = sessionId ? (selection?.aroundTurnId ?? null) : null;
  const channel =
    connection && connection.workId === workId && connection.sessionId === sessionId
      ? connection.channel
      : null;
  const socketConnected = channel !== null;

  const facts = useInfiniteQuery(
    sessionFactsQuery(workId, sessionId, aroundTurnId, socketConnected),
  );
  const { snapshot, messages, pendingAdoptions, adoptionsByInteraction } = useMemo(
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

  // A single view belongs to the joined channel. No independently recovered
  // run identity, status or event buffer can grant author control.
  const [runtime, setRuntime] = useState<{ channel: Channel; view: AgentRuntimeView } | null>(null);
  const currentRuntime = runtime?.channel === channel ? runtime.view : null;
  const agentRunState = currentRuntime?.state;
  const runtimeKnown = currentRuntime !== null;
  const agentEvents = currentRuntime?.events ?? NO_ACTIVITY;
  const runtimeNotice =
    agentEvents.findLast(
      (event) => event.event_type === "run_failed" && event.payload?.uncommitted === true,
    )?.summary ?? null;
  const [drafts, setDrafts] = useState<Record<string, string>>({});
  const draftKey = JSON.stringify([workId, sessionId]);
  const inputText = drafts[draftKey] ?? "";
  const setInputText = useCallback(
    (text: string) => setDrafts((prev) => ({ ...prev, [draftKey]: text })),
    [draftKey],
  );
  const [sendingScopes, setSendingScopes] = useState<string[]>([]);
  const sending = sendingScopes.includes(draftKey);
  const [pendingActions, setPendingActions] = useState<Record<string, string>>({});
  const pendingActionKey = workId ? (pendingActions[workId] ?? null) : null;
  const [statusNotice, setStatusNotice] = useState<string | null>(null);
  const coordinate =
    useQuery(
      workFactQuery(channel, workId, ["writing-coordinate", sessionId], getWritingCoordinate),
    ).data ?? null;
  const [drawerOpen, setDrawerOpen] = useState(true);
  const [compactionExpanded, setCompactionExpanded] = useState(false);

  // Work Rename / Create / Confirm Discard Dialogs
  const [workMenuOpen, setWorkMenuOpen] = useState(false);
  const [workDialogMode, setWorkDialogMode] = useState<"create" | "rename" | null>(null);
  const [workTitleInput, setWorkTitleInput] = useState("");
  const [renameWorkId, setRenameWorkId] = useState<string | null>(null);
  const [confirmDiscardWork, setConfirmDiscardWork] = useState<WorkDto | null>(null);

  // Provider Health & Settings Dialog
  const [providerHealth, setProviderHealth] = useState<ProviderHealth | null>(null);
  const [providerDialogOpen, setProviderDialogOpen] = useState(false);
  const [providerOptions, setProviderOptions] = useState<ProviderOptionsResponse | null>(null);
  const [selectedProvider, setSelectedProvider] = useState<ProviderId>("lmstudio");
  const [providerModel, setProviderModel] = useState("");
  const [providerEndpoint, setProviderEndpoint] = useState("");
  const [providerApiKey, setProviderApiKey] = useState("");
  const [providerModels, setProviderModels] = useState<ProviderModelOption[]>([]);
  const [providerMsg, setProviderMsg] = useState<string | null>(null);
  const [providerBusy, setProviderBusy] = useState(false);

  const chatEndRef = useRef<HTMLDivElement | null>(null);
  const composerRef = useRef<HTMLTextAreaElement | null>(null);

  const isRunning = agentRunState?.status === "running" && agentRunState?.runtime_live === true;
  const isCancelling = isRunning && agentRunState?.phase === "cancelling";
  const streamingText = useMemo(() => {
    if (!isRunning) return "";
    const chunks: string[] = [];
    for (const evt of agentEvents) {
      if (
        [
          "interrupt_requested",
          "run_completed",
          "run_cancelled",
          "run_failed",
          "awaiting_author",
        ].includes(evt.event_type)
      ) {
        chunks.length = 0;
      } else if (evt.event_type === "provider_progress" && typeof evt.payload?.delta === "string") {
        chunks.push(evt.payload.delta);
      }
    }
    return chunks.join("");
  }, [agentEvents, isRunning]);
  const latestActivity = agentEvents.findLast((evt) => evt.event_type !== "provider_progress");
  const openQuestionTurn = useMemo(() => {
    if (
      readOnlySession ||
      agentRunState?.status !== "awaiting_author" ||
      agentRunState.runtime_live !== true
    )
      return null;
    return (
      snapshot?.open_author_question_turn_results?.find(
        (result) =>
          result.author_question?.status === "open" &&
          result.author_question.run_id === agentRunState.run_id &&
          result.author_question.goal_version === agentRunState.goal?.version,
      ) ?? null
    );
  }, [snapshot, agentRunState, readOnlySession]);
  const canSend =
    factsReady &&
    runtimeKnown &&
    !readOnlySession &&
    (agentRunState?.status !== "awaiting_author" || openQuestionTurn !== null);

  const compactionView = useMemo(() => transcriptCompactionView(agentEvents), [agentEvents]);

  const refreshProviderHealth = useCallback(async () => {
    try {
      const health = await getProviderHealth();
      setProviderHealth(health);
    } catch {
      setProviderHealth({ connected: false, message: "服务未连接" });
    }
  }, []);

  const loadWork = useCallback(
    async (id: string) => {
      const request = ++navigation.current;
      selectWork(id);
      setStatusNotice(null);
      setSessionPopoverOpen(false);

      try {
        // Navigation only: the server does not read or send a transcript here.
        const session = await resolveActiveSession(id);
        if (navigation.current !== request) return;
        setSelection({ workId: id, sessionId: session.id, aroundTurnId: null });
        void queryClient.invalidateQueries({ queryKey: ["work-sessions", id] });
        // Reopening the same scope must not erase its live state.
        void refreshSessionFacts(queryClient, id);
      } catch {
        if (navigation.current === request) setStatusNotice(WORKBENCH.discussionReadFailed);
      }
    },
    [queryClient, selectWork],
  );

  // Close session popover on outside click or Escape
  useEffect(() => {
    if (!sessionPopoverOpen) return;
    const onMouseDown = (event: MouseEvent) => {
      if (sessionPopoverRef.current && !sessionPopoverRef.current.contains(event.target as Node)) {
        setSessionPopoverOpen(false);
      }
    };
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") setSessionPopoverOpen(false);
    };
    document.addEventListener("mousedown", onMouseDown);
    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("mousedown", onMouseDown);
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [sessionPopoverOpen]);

  // Initial Boot: hydrate provider config & ensure initial work
  useEffect(() => {
    let cancelled = false;
    void (async () => {
      await loadAndSyncModelProviderState().catch(() => undefined);
      await refreshProviderHealth();
      try {
        let all = await queryClient.fetchQuery(worksQuery());
        if (cancelled) return;
        if (all.length === 0) {
          await ensureInitialWork({ title: "未命名作品" });
          all = await reloadWorks(queryClient);
        }
        if (!cancelled && all[0]) await loadWork(all[0].id);
      } catch {
        if (!cancelled) setStatusNotice("暂时无法打开作品，请重新打开创作工作台。");
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [loadWork, refreshProviderHealth, queryClient]);

  // Register consumers before joining. The join is the boundary before the
  // authoritative read; later committed notifications invalidate that same query.
  useEffect(() => {
    if (!workId || !sessionId) return;
    let current = true;
    const socket = createSocket();
    const ch = joinWorkspace(socket, `workspace:${workId}`, {
      work_id: workId,
      session_id: sessionId,
    });
    const clearChannel = () => {
      if (!current) return;
      setConnection(null);
      setRuntime(null);
    };
    ch.onClose(clearChannel);
    ch.onError(clearChannel);

    onAgentRuntime(ch, (frame) => {
      if (!current) return;
      setRuntime((previous) => {
        const view = applyAgentRuntimeFrame(previous?.channel === ch ? previous.view : null, frame);
        return view ? { channel: ch, view } : null;
      });
    });

    ch.on("agent_control_error", (payload: { reason: string }) => {
      if (current) {
        setRuntime(null);
        setStatusNotice(WORKBENCH.creationControlNotice(payload.reason, "restore"));
        if (payload.reason === "runtime_lost") void refreshSessionFacts(queryClient, workId);
      }
    });

    onSessionFactsChanged(ch, (change) => {
      if (!current) return;
      void refreshSessionFacts(queryClient, workId);
      if (change.kind === "adoption") {
        void refreshWorkFacts(queryClient, workId);
      } else if (change.kind === "result" && change.session_id === sessionId) {
        const filter = { queryKey: ["work-facts", workId, "writing-coordinate", sessionId] };
        void queryClient.cancelQueries(filter).then(() => queryClient.invalidateQueries(filter));
      }
    });

    socket.connect();
    ch.join()
      .receive("ok", async (joined: { work_id: string; session_id: string }) => {
        if (!current || joined.work_id !== workId || joined.session_id !== sessionId) return;
        const filter = { queryKey: sessionFactsKey(workId) };
        await queryClient.cancelQueries(filter);
        await queryClient.invalidateQueries({ ...filter, refetchType: "none" });
        if (!current || ch.state !== "joined") return;
        setConnection({ channel: ch, workId, sessionId });
        void refreshWorkFacts(queryClient, workId);
      })
      .receive("error", clearChannel)
      .receive("timeout", clearChannel);

    return () => {
      current = false;
      setConnection(null);
      ch.leave();
      socket.disconnect();
    };
  }, [workId, sessionId, queryClient, setConnection]);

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
  }, [lastMessageId, searchMessageId, aroundTurnId, streamingText]);

  // Send / Steer / Answer
  const handleSend = async (answer?: {
    actionId: string;
    candidateRef?: string | null;
    text: string;
  }) => {
    const text = answer?.text ?? inputText;
    const ch = channel;
    if (
      (!text.trim() && !answer?.candidateRef) ||
      !ch ||
      !workId ||
      !sessionId ||
      !canSend ||
      sending ||
      isCancelling ||
      (answer && !openQuestionTurn)
    )
      return;

    const request = navigation.current;
    setSendingScopes((prev) => [...prev, draftKey]);
    setStatusNotice(null);
    const turnId = newUserMessageId();

    try {
      if (openQuestionTurn?.author_question) {
        const q = openQuestionTurn.author_question;
        const receipt = await sendAuthorAction(ch, {
          source_turn_ref: q.source_turn_ref,
          action_id: answer?.actionId ?? `reply:${q.question_ref}`,
          action_type: "author_choice",
          target_ref: q.question_ref,
          ...(answer?.candidateRef ? { candidate_ref: answer.candidateRef } : {}),
          payload: {
            submission_id: turnId,
            question_ref: q.question_ref,
            expected_goal_version: q.goal_version,
            run_id: q.run_id,
            text,
          },
        });
        if (!receipt.received || receipt.turn_id !== turnId)
          throw new Error("unconfirmed author input");
      } else if (isRunning && agentRunState?.run_id) {
        await sendSteerMessage(
          ch,
          agentRunState.run_id,
          text,
          workId,
          sessionId,
          turnId,
          agentRunState.goal.version,
        );
      } else {
        await sendMessage(ch, text, workId, sessionId, turnId);
      }

      // Do not invent a committed message or discard a draft edited meanwhile.
      if (!answer)
        setDrafts((prev) => (prev[draftKey] === text ? { ...prev, [draftKey]: "" } : prev));
    } catch (err) {
      if (navigation.current === request)
        setStatusNotice(WORKBENCH.creationControlNotice(agentCommandErrorReason(err), "send"));
    } finally {
      setSendingScopes((prev) => prev.filter((key) => key !== draftKey));
    }
  };

  const handleCancel = async () => {
    const ch = channel;
    if (!ch || !agentRunState?.run_id || agentRunState.runtime_live !== true || isCancelling)
      return;
    const request = navigation.current;
    try {
      await sendAgentCommand(ch, agentRunState.run_id, "cancel");
    } catch (err) {
      if (navigation.current === request)
        setStatusNotice(WORKBENCH.creationControlNotice(agentCommandErrorReason(err), "stop"));
    }
  };

  const handleAdoption = async (action: AdoptionAction, editedContent?: string) => {
    const ch = channel;
    if (!ch || !workId || !factsReady || pendingActionKey !== null) return;
    const request = navigation.current;
    setPendingActions((prev) => ({ ...prev, [workId]: action.target_ref }));
    setStatusNotice(null);
    try {
      const receipt = await sendAuthorAction(ch, {
        action_id: action.action_id,
        action_type: action.action_type,
        source_turn_ref: action.source_turn_ref,
        target_ref: action.target_ref,
        idempotency_key: action.idempotency_key,
        ...(editedContent !== undefined ? { payload: { edited_content: editedContent } } : {}),
      });
      if (navigation.current !== request) return;
      if (receipt.action_status === "adopted") setStatusNotice("已采纳并写入作品档案。");
      else if (receipt.action_status === "discarded") setStatusNotice("已舍弃该候选。");
      else if (receipt.action_status === "already_resolved")
        setStatusNotice("该候选已经处理，请查看最新记录。");
    } catch {
      if (navigation.current === request)
        setStatusNotice("暂时无法确认候选是否已处理，请查看最新记录。");
    } finally {
      setPendingActions((prev) => {
        const next = { ...prev };
        delete next[workId];
        return next;
      });
    }
  };

  // Work CRUD changes committed facts, then reloads the one works query.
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
      if (navigation.current === request) setStatusNotice("未能完成作品操作，请查看最新作品列表。");
    }
  };

  const handleDiscardWork = async (work: WorkDto) => {
    const request = navigation.current;
    setConfirmDiscardWork(null);
    try {
      await discardWork(work.id, { revision: work.revision });
      let remaining = await reloadWorks(queryClient);
      if (remaining.length === 0) {
        await ensureInitialWork({ title: "未命名作品" });
        remaining = await reloadWorks(queryClient);
      }
      if (navigation.current === request && useAppStore.getState().workId === work.id) {
        if (remaining[0]) await loadWork(remaining[0].id);
        else selectWork(null);
      }
    } catch {
      if (navigation.current === request) setStatusNotice("未能移除作品，请查看最新作品列表。");
    }
  };

  // Session navigation changes selection only. Queries own the corresponding
  // server data, so a late response cannot overwrite a different selection.
  const handleSessionSearch = (query: string) => setSessionSearch(query);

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

  const handleLoadOlder = async () => {
    if (facts.hasNextPage && !facts.isFetching) await facts.fetchNextPage();
  };

  // Export handler
  const handleExport = useCallback(async () => {
    const ch = channel;
    if (!ch || !activeWork) return;
    try {
      const exportDir = await pickExportDirectory();
      if (exportDir === null) return;
      const res = await exportBook(ch, activeWork.id, { exportDir });
      setStatusNotice(`已导出《${res.work_title}》（${res.chapter_count} 章）至 ${res.path}`);
    } catch (err) {
      setStatusNotice(`导出失败：${err instanceof Error ? err.message : String(err)}`);
    }
  }, [channel, activeWork]);

  // Provider Settings dialog helpers
  const openProviderDialog = useCallback(async () => {
    setProviderDialogOpen(true);
    setProviderMsg(null);
    try {
      const opts = await getProviderOptions();
      setProviderOptions(opts);
      const current =
        opts.providers.find((p) => p.id === opts.current_provider) ?? opts.providers[0];
      if (current) {
        setSelectedProvider(current.id);
        setProviderModel(current.model ?? "");
        setProviderEndpoint(current.endpoint ?? "");
      }
    } catch (err) {
      setProviderMsg(`加载模型配置失败：${err instanceof Error ? err.message : String(err)}`);
    }
  }, []);

  // Desktop App Keyboard Shortcuts (macOS Cmd / Win-Linux Ctrl)
  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (useAppStore.getState().mode !== "workbench") return;
      const mod = event.metaKey || event.ctrlKey;
      if (!mod) return;
      const key = event.key.toLowerCase();
      if (key === ",") {
        event.preventDefault();
        void openProviderDialog();
      } else if (key === "\\") {
        event.preventDefault();
        setDrawerOpen((open) => !open);
      } else if (event.shiftKey && key === "r") {
        event.preventDefault();
        openReading();
      } else if (!event.shiftKey && key === "n") {
        event.preventDefault();
        void handleCreateSession();
      } else if (!event.shiftKey && key === "e") {
        const tag = (event.target as HTMLElement | null)?.tagName;
        if (tag !== "INPUT" && tag !== "TEXTAREA") {
          event.preventDefault();
          void handleExport();
        }
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [openProviderDialog, openReading, handleCreateSession, handleExport]);

  const activeProviderOption = providerOptions?.providers.find((p) => p.id === selectedProvider);

  const handleRefreshModels = async () => {
    setProviderBusy(true);
    setProviderMsg(null);
    try {
      const res = await listProviderModels({
        provider: selectedProvider,
        endpoint: providerEndpoint || undefined,
        apiKey: providerApiKey || undefined,
      });
      setProviderModels(res.models);
      if (!res.ok) setProviderMsg(res.message ?? "模型列表拉取失败");
    } finally {
      setProviderBusy(false);
    }
  };

  const handleTestProvider = async () => {
    setProviderBusy(true);
    setProviderMsg(null);
    try {
      const res = await testProviderConnection({
        provider: selectedProvider,
        model: providerModel || undefined,
        endpoint: providerEndpoint || undefined,
        apiKey: providerApiKey || undefined,
      });
      setProviderMsg(res.ok ? "连接测试通过" : (res.message ?? "连接失败"));
    } finally {
      setProviderBusy(false);
    }
  };

  const handleSaveProvider = async () => {
    setProviderBusy(true);
    setProviderMsg(null);
    try {
      await configureProvider({
        provider: selectedProvider,
        model: providerModel || undefined,
        endpoint: providerEndpoint || undefined,
        apiKey: providerApiKey || undefined,
      });
      setProviderApiKey("");
      await refreshProviderHealth();
      setProviderMsg("配置已保存");
      setProviderDialogOpen(false);
    } catch (err) {
      setProviderMsg(`保存失败：${err instanceof Error ? err.message : String(err)}`);
    } finally {
      setProviderBusy(false);
    }
  };

  const showEmptyWelcome =
    Boolean(activeWork && sessionId) &&
    messages.length === 0 &&
    !isRunning &&
    streamingText === "" &&
    !facts.isFetching &&
    !facts.isError;

  return (
    <div className={styles.workbench}>
      {/* Top Desktop Toolbar */}
      <header className={styles.topBar}>
        <div className={styles.contextGroup}>
          <DropdownMenu.Root open={workMenuOpen} onOpenChange={setWorkMenuOpen}>
            <DropdownMenu.Trigger asChild>
              <button type="button" className={styles.workSwitcherButton} title="切换或管理作品">
                <span className={styles.titleText}>{activeWork?.title ?? "加载作品中..."}</span>
                <ChevronDown size={14} aria-hidden="true" />
              </button>
            </DropdownMenu.Trigger>
            <DropdownMenu.Portal>
              <DropdownMenu.Content className={styles.workMenu} align="start" sideOffset={6}>
                {works.map((w) => (
                  <div key={w.id} className={styles.workMenuRow}>
                    <DropdownMenu.Item
                      className={
                        w.id === activeWork?.id ? styles.workMenuItemActive : styles.workMenuItem
                      }
                      onSelect={() => void loadWork(w.id)}
                    >
                      <span className={styles.workMenuItemTitle}>{w.title}</span>
                    </DropdownMenu.Item>
                    <button
                      type="button"
                      className={styles.workMenuIconButton}
                      aria-label={`重命名 ${w.title}`}
                      title={`重命名 ${w.title}`}
                      onClick={() => {
                        setWorkMenuOpen(false);
                        setRenameWorkId(w.id);
                        setWorkTitleInput(w.title);
                        setWorkDialogMode("rename");
                      }}
                    >
                      <Pencil size={13} />
                    </button>
                    <button
                      type="button"
                      className={styles.workMenuIconDanger}
                      aria-label={`移除 ${w.title}`}
                      title={`移除 ${w.title}`}
                      onClick={() => {
                        setWorkMenuOpen(false);
                        setConfirmDiscardWork(w);
                      }}
                    >
                      <Trash2 size={13} />
                    </button>
                  </div>
                ))}
                <DropdownMenu.Separator className={styles.workMenuSeparator} />
                <DropdownMenu.Item
                  className={styles.workMenuCreate}
                  onSelect={() => {
                    setWorkTitleInput("");
                    setWorkDialogMode("create");
                  }}
                >
                  <Plus size={14} /> 新建作品
                </DropdownMenu.Item>
              </DropdownMenu.Content>
            </DropdownMenu.Portal>
          </DropdownMenu.Root>

          <span className={styles.divider1} aria-hidden="true">
            /
          </span>
          <span className={styles.volText}>{coordinate?.volume_title ?? "全书"}</span>

          <div className={styles.sessionPopoverWrap} ref={sessionPopoverRef}>
            <button
              type="button"
              className={styles.sessionTopbarTrigger}
              aria-expanded={sessionPopoverOpen}
              aria-haspopup="dialog"
              title="切换或新建会话 (⌘N)"
              onClick={() => setSessionPopoverOpen((open) => !open)}
            >
              <span className={styles.sessionTopbarTriggerText}>
                {activeSession?.title ?? "会话"}
              </span>
              <ChevronDown size={13} aria-hidden="true" />
            </button>
            {sessionPopoverOpen && (
              <div className={styles.sessionTopbarPopover}>
                <WorkspaceSessionList
                  sessions={sessions}
                  activeSessionId={activeSession?.id ?? null}
                  sessionSearch={sessionSearch}
                  searchHits={searchHits}
                  canCreateSession={Boolean(activeWork)}
                  creatingSession={creatingSession}
                  onSessionSearch={(q) => void handleSessionSearch(q)}
                  onOpenSearchHit={(hit) => void handleOpenSearchHit(hit)}
                  onOpenSession={(s) => void handleOpenSession(s)}
                  onCreateSession={() => void handleCreateSession()}
                  onArchiveSession={(s) => void handleArchiveSession(s)}
                />
              </div>
            )}
          </div>
        </div>

        <div className={styles.statusGroup}>
          <button
            type="button"
            className={styles.toolbarBtn}
            title="阅读模式 (⌘⇧R)"
            onClick={() => openReading()}
          >
            <BookOpen size={14} aria-hidden="true" />
            <span>阅读模式</span>
          </button>

          <button
            type="button"
            className={styles.toolbarBtn}
            title="导出全书 (⌘E)"
            onClick={() => void handleExport()}
          >
            <Download size={14} aria-hidden="true" />
            <span>导出</span>
          </button>

          <span className={styles.toolbarDivider} aria-hidden="true" />

          {!socketConnected && (
            <span className={styles.syncStatus} data-connected="false" role="status">
              <span className={styles.syncStatusDot} aria-hidden="true" />
              <span>连接中</span>
            </span>
          )}

          <button
            type="button"
            className={styles.modelStatusButton}
            title={
              providerHealth?.connected
                ? "模型服务已连接，点击打开设置 (⌘,)"
                : "模型服务未连接，点击打开设置 (⌘,)"
            }
            onClick={() => void openProviderDialog()}
          >
            <span
              className={styles.modelStatusDot}
              data-connected={providerHealth?.connected ? "true" : "false"}
              aria-hidden="true"
            />
            <span className={styles.modelStatusValue}>
              {providerHealth?.provider_display_name ?? "模型设置"}
              {providerHealth?.connected === false ? " · 未连接" : ""}
            </span>
          </button>

          <button
            type="button"
            className={drawerOpen ? styles.toolbarBtnActive : styles.toolbarBtn}
            aria-pressed={drawerOpen}
            title="切换作品档案 (⌘\)"
            onClick={() => setDrawerOpen((v) => !v)}
          >
            <FolderOpen size={14} aria-hidden="true" />
            <span>档案</span>
            {!drawerOpen && pendingAdoptions.length > 0 && (
              <span className={styles.archivePendingBadge}>{pendingAdoptions.length}</span>
            )}
          </button>
        </div>
      </header>

      {/* Main Split Area */}
      <div className={styles.mainArea}>
        <section className={styles.leftColumn}>
          <div className={styles.chatArea}>
            <div className={styles.chatTrack}>
              {readOnlySession && (
                <div className={styles.readOnlySessionBanner}>
                  <div className={styles.readOnlySessionTitle}>
                    {aroundTurnId
                      ? WORKBENCH.discussionEarlierReadOnly
                      : "正在查看历史会话（只读）"}
                  </div>
                  <div className={styles.readOnlySessionActions}>
                    <button
                      type="button"
                      className={styles.btnSecondary}
                      onClick={() => {
                        if (aroundTurnId && workId && sessionId) {
                          setSelection({ workId, sessionId, aroundTurnId: null });
                        } else if (activeWork) void loadWork(activeWork.id);
                      }}
                    >
                      {aroundTurnId ? WORKBENCH.discussionReturnLatest : "返回当前活跃会话"}
                    </button>
                  </div>
                </div>
              )}

              {facts.hasNextPage && (
                <div className={styles.transcriptHistoryLoader}>
                  <button
                    type="button"
                    className={styles.btnSecondary}
                    disabled={facts.isFetching}
                    onClick={() => void handleLoadOlder()}
                  >
                    {facts.isFetchingNextPage ? WORKBENCH.discussionLoading : "加载更早消息"}
                  </button>
                </div>
              )}

              {sessionId && facts.isError && (
                <div className={styles.statusBanner}>{WORKBENCH.discussionReadFailed}</div>
              )}
              {sessionId && !facts.data && !facts.isError && (
                <div className={styles.statusBanner}>{WORKBENCH.discussionLoading}</div>
              )}

              {showEmptyWelcome && (
                <div className={styles.emptyWorkbench}>
                  <h2 className={styles.emptyWorkbenchTitle}>开始《{activeWork?.title}》的创作</h2>
                  <p className={styles.emptyWorkbenchDesc}>
                    你可以直接用自然语言和助手讨论设定、人物、大纲或起草章节。所有生成内容都会先以待采纳候选呈现，经你确认后才会写入右侧作品档案。
                  </p>
                  <div className={styles.starterPrompts}>
                    {STARTER_PROMPTS.map((item) => (
                      <button
                        key={item.label}
                        type="button"
                        className={styles.starterPromptBtn}
                        onClick={() => {
                          setInputText(item.prompt);
                          composerRef.current?.focus();
                        }}
                      >
                        {item.label}
                      </button>
                    ))}
                  </div>
                </div>
              )}

              {messages.map((msg) => (
                <div
                  key={msg.interactionId}
                  id={`discussion-${msg.interactionId}`}
                  className={msg.role === "user" ? styles.userMsg : styles.assistantMsg}
                >
                  <div className={styles.role}>
                    {msg.role === "user"
                      ? "作者"
                      : msg.turnResult?.status === "failed" ||
                          msg.turnResult?.status === "cancelled"
                        ? WORKBENCH.creationSystemNotice
                        : WORKBENCH.creationAssistantLabel}
                  </div>
                  <div className={styles.text}>
                    <MarkdownText text={msg.text} />
                  </div>
                  <AdoptionCards
                    entries={adoptionsByInteraction.get(msg.interactionId) ?? []}
                    pendingActionKey={pendingActionKey}
                    readOnly={readOnlySession || !factsReady}
                    onAction={(action, body) => void handleAdoption(action, body)}
                  />
                </div>
              ))}

              {!readOnlySession && (isRunning || streamingText !== "") && (
                <div className={styles.assistantMsg}>
                  <div className={styles.role}>{WORKBENCH.creationWorkingLabel}</div>
                  {latestActivity && (
                    <div className={styles.agenticLoopActivityLine}>
                      <Loader2 size={14} className={styles.spinnerIcon} />
                      <span>{latestActivity.summary}</span>
                    </div>
                  )}
                  {streamingText && (
                    <div className={styles.text}>
                      <MarkdownText text={streamingText} />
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
                  onToggle={() => setCompactionExpanded((v) => !v)}
                />
              )}

              <div ref={chatEndRef} />
            </div>
          </div>

          {/* Unified Centered Bottom Dock */}
          <div className={styles.bottomDock}>
            <div className={styles.bottomDockInner}>
              {(statusNotice ?? runtimeNotice) && (
                <div className={styles.statusBanner} role="status">
                  <span>{statusNotice ?? runtimeNotice}</span>
                  {statusNotice && (
                    <button
                      type="button"
                      className={styles.statusDismissBtn}
                      aria-label="关闭提示"
                      onClick={() => setStatusNotice(null)}
                    >
                      <X size={13} aria-hidden="true" />
                    </button>
                  )}
                </div>
              )}

              {openQuestionTurn && !readOnlySession && (
                <AgentRunAnswerPrompt
                  result={openQuestionTurn}
                  disabled={sending || !canSend}
                  onAnswer={(action, text) =>
                    void handleSend({
                      actionId: action.action_id,
                      candidateRef: action.candidate_ref,
                      text,
                    })
                  }
                  onStartNewDiscussion={() => void handleCreateSession()}
                  onAbandon={() => void handleCancel()}
                />
              )}

              <div className={styles.composerDock}>
                <textarea
                  ref={composerRef}
                  className={styles.inputBox}
                  rows={2}
                  disabled={readOnlySession || !socketConnected || isCancelling}
                  value={inputText}
                  placeholder={
                    openQuestionTurn
                      ? "回复上方问题以继续创作..."
                      : isRunning
                        ? WORKBENCH.creationSupplementHint
                        : "告诉助手接下来要规划、起草、修改或查证什么..."
                  }
                  onChange={(e) => setInputText(e.target.value)}
                  onKeyDown={(e) => {
                    if (
                      e.key === "Enter" &&
                      !e.shiftKey &&
                      !e.nativeEvent.isComposing &&
                      e.keyCode !== 229
                    ) {
                      e.preventDefault();
                      void handleSend();
                    }
                  }}
                />
                <div className={styles.composerFooter}>
                  <span className={styles.composerHint}>Enter 发送 · Shift+Enter 换行</span>
                  <div className={styles.composerActions}>
                    {!readOnlySession && isRunning ? (
                      <button
                        type="button"
                        className={styles.btnDanger}
                        onClick={() => void handleCancel()}
                        aria-label={WORKBENCH.creationStopLabel}
                        disabled={isCancelling}
                      >
                        <Square size={13} aria-hidden="true" />
                        <span>
                          {isCancelling ? WORKBENCH.creationStopping : WORKBENCH.creationStop}
                        </span>
                      </button>
                    ) : null}
                    <button
                      type="button"
                      className={styles.sendBtn}
                      disabled={!canSend || sending || isCancelling || inputText.trim() === ""}
                      onClick={() => void handleSend()}
                    >
                      <Send size={13} aria-hidden="true" />
                      <span>
                        {isRunning ? WORKBENCH.creationSupplement : WORKBENCH.creationSend}
                      </span>
                    </button>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        {drawerOpen && (
          <StructurePanel
            channel={channel}
            workId={activeWork?.id ?? null}
            pendingAdoptions={pendingAdoptions}
            adoptionReady={factsReady}
            pendingActionKey={pendingActionKey}
            onAdoption={(action, body) => void handleAdoption(action, body)}
          />
        )}
      </div>

      {/* Create / Rename Work Dialog */}
      <Dialog.Root
        open={workDialogMode !== null}
        onOpenChange={(open) => !open && setWorkDialogMode(null)}
      >
        <Dialog.Portal>
          <Dialog.Overlay className={styles.dialogOverlay} />
          <Dialog.Content className={styles.dialogContent}>
            <div className={styles.dialogHeader}>
              <Dialog.Title className={styles.dialogTitle}>
                {workDialogMode === "create" ? "新建作品" : "重命名作品"}
              </Dialog.Title>
            </div>
            <div className={styles.dialogBody}>
              <label className={styles.dialogLabel}>
                作品书名
                <input
                  className={styles.dialogInput}
                  value={workTitleInput}
                  onChange={(e) => setWorkTitleInput(e.target.value)}
                  onKeyDown={(e) => {
                    if (
                      e.key === "Enter" &&
                      !e.nativeEvent.isComposing &&
                      e.keyCode !== 229 &&
                      workTitleInput.trim() !== ""
                    ) {
                      e.preventDefault();
                      void handleSubmitWorkDialog();
                    }
                  }}
                  placeholder="输入作品书名"
                  autoFocus
                />
              </label>
            </div>
            <div className={styles.dialogFooter}>
              <div className={styles.dialogActions}>
                <button
                  type="button"
                  className={styles.btnSecondary}
                  onClick={() => setWorkDialogMode(null)}
                >
                  取消
                </button>
                <button
                  type="button"
                  className={styles.btnPrimary}
                  disabled={workTitleInput.trim() === ""}
                  onClick={() => void handleSubmitWorkDialog()}
                >
                  确认
                </button>
              </div>
            </div>
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>

      {/* Confirm Discard Work Dialog */}
      <Dialog.Root
        open={confirmDiscardWork !== null}
        onOpenChange={(open) => !open && setConfirmDiscardWork(null)}
      >
        <Dialog.Portal>
          <Dialog.Overlay className={styles.dialogOverlay} />
          <Dialog.Content className={styles.dialogContent}>
            <div className={styles.dialogHeader}>
              <Dialog.Title className={styles.dialogTitle}>移除作品</Dialog.Title>
            </div>
            <div className={styles.dialogBody}>
              <p className={styles.dialogDesc}>
                确定要从作品列表中移除《{confirmDiscardWork?.title}
                》吗？移除后该作品将不再显示在工作台中。
              </p>
            </div>
            <div className={styles.dialogFooter}>
              <div className={styles.dialogActions}>
                <button
                  type="button"
                  className={styles.btnSecondary}
                  onClick={() => setConfirmDiscardWork(null)}
                >
                  取消
                </button>
                <button
                  type="button"
                  className={styles.btnDanger}
                  onClick={() => confirmDiscardWork && void handleDiscardWork(confirmDiscardWork)}
                >
                  确认移除
                </button>
              </div>
            </div>
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>

      {/* Provider Settings Dialog (3-part fixed header/scroll body/pinned footer) */}
      <Dialog.Root open={providerDialogOpen} onOpenChange={setProviderDialogOpen}>
        <Dialog.Portal>
          <Dialog.Overlay className={styles.dialogOverlay} />
          <Dialog.Content className={`${styles.dialogContent} ${styles.providerDialogContent}`}>
            <div className={styles.dialogHeader}>
              <Dialog.Title className={styles.dialogTitle}>模型服务设置</Dialog.Title>
            </div>

            <div className={styles.dialogBody}>
              <label className={styles.dialogLabel}>
                服务商
                <select
                  className={styles.dialogInput}
                  value={selectedProvider}
                  onChange={(e) => {
                    const id = e.target.value as ProviderId;
                    setSelectedProvider(id);
                    const opt = providerOptions?.providers.find((p) => p.id === id);
                    setProviderModel(opt?.model ?? "");
                    setProviderEndpoint(opt?.endpoint ?? "");
                    setProviderModels([]);
                  }}
                >
                  {(providerOptions?.providers ?? []).map((p) => (
                    <option key={p.id} value={p.id}>
                      {p.display_name || p.label}
                    </option>
                  ))}
                </select>
              </label>

              {activeProviderOption?.supports_endpoint && (
                <label className={styles.dialogLabel}>
                  端点地址
                  <input
                    className={styles.dialogInput}
                    value={providerEndpoint}
                    onChange={(e) => setProviderEndpoint(e.target.value)}
                    placeholder="例如 http://127.0.0.1:8000/v1"
                  />
                </label>
              )}

              {activeProviderOption?.supports_api_key && (
                <label className={styles.dialogLabel}>
                  API Key{" "}
                  {activeProviderOption.api_key_configured ? "（已配置，留空保持不变）" : ""}
                  <input
                    type="password"
                    className={styles.dialogInput}
                    value={providerApiKey}
                    onChange={(e) => setProviderApiKey(e.target.value)}
                    placeholder="输入 API Key"
                  />
                </label>
              )}

              <label className={styles.dialogLabel}>
                模型
                <div className={styles.modelSelectRow}>
                  <input
                    className={styles.dialogInput}
                    list="provider-models-list"
                    value={providerModel}
                    onChange={(e) => setProviderModel(e.target.value)}
                    placeholder="输入或拉取模型名"
                  />
                  <datalist id="provider-models-list">
                    {providerModels.map((m) => (
                      <option key={m.id} value={m.id} />
                    ))}
                  </datalist>
                  <button
                    type="button"
                    className={styles.modelRefreshButton}
                    disabled={providerBusy}
                    onClick={() => void handleRefreshModels()}
                  >
                    <RefreshCw size={13} aria-hidden="true" />
                    <span>拉取</span>
                  </button>
                </div>
              </label>

              <details className={styles.advancedSection}>
                <summary className={styles.advancedSummary}>高级设置</summary>
                <ModelContextWindowSettings provider={selectedProvider} />
              </details>
            </div>

            <div className={styles.dialogFooter}>
              {providerMsg && (
                <div className={styles.dialogStatus} role="status">
                  {providerMsg}
                </div>
              )}
              <div className={styles.dialogFooterRow}>
                <button
                  type="button"
                  className={styles.btnSecondary}
                  disabled={providerBusy}
                  onClick={() => void handleTestProvider()}
                >
                  测试连接
                </button>
                <div className={styles.dialogFooterGroup}>
                  <button
                    type="button"
                    className={styles.btnGhost}
                    onClick={() => setProviderDialogOpen(false)}
                  >
                    关闭
                  </button>
                  <button
                    type="button"
                    className={styles.btnPrimary}
                    disabled={providerBusy}
                    onClick={() => void handleSaveProvider()}
                  >
                    保存
                  </button>
                </div>
              </div>
            </div>
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>
    </div>
  );
}
