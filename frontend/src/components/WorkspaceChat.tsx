// Design: docs/design/ui/41-workbench-layout.md §3
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import * as Dialog from "@radix-ui/react-dialog";
import * as DropdownMenu from "@radix-ui/react-dropdown-menu";
import { useQueryClient } from "@tanstack/react-query";
import {
  BookOpen,
  ChevronDown,
  Download,
  FolderOpen,
  Loader2,
  Minimize2,
  Pencil,
  Plus,
  RefreshCw,
  Send,
  Settings,
  Square,
  Trash2,
} from "lucide-react";
import type { Channel } from "phoenix";
import {
  createSocket,
  getWritingCoordinate,
  joinWorkspace,
  newUserMessageId,
  onActionResult,
  onAgentEvent,
  onAgentRunState,
  sendAgentCommand,
  sendAuthorAction,
  sendMessage,
  sendSteerMessage,
  type AgentEventData,
  type AgentRunStateData,
  type WritingCoordinate,
} from "../lib/socket";
import {
  archiveWorkSession,
  createWorkSession,
  getSessionSnapshot,
  getSessionTranscriptPage,
  prependTranscriptMessages,
  resumeWorkspace,
  searchSessionHits,
  searchSessions,
  snapshotPendingAdoptions,
  transcriptToChatMessages,
  type ChatMessageFromTranscript,
  type SessionSearchHit,
  type SessionTranscriptPageInfo,
  type WorkSessionDto,
} from "../lib/sessions";
import {
  createWork,
  discardWork,
  ensureInitialWork,
  listWorks,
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
import { exportBook, pickExportDirectory } from "../lib/export";
import { parseIncomingTurnResult, type WireTurnResult } from "../lib/turnResultWire";
import type { ArtifactAdoptionEntry } from "../lib/schemas";
import { useAppStore } from "../lib/store";
import { WORKBENCH } from "../lib/copy";
import { MarkdownText } from "./MarkdownText";
import { TurnAdoptionCards } from "./UICards";
import { StructurePanel } from "./StructurePanel";
import { WorkspaceSessionList } from "./WorkspaceSessionList";
import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import { TranscriptCompactionNotice } from "./TranscriptCompactionNotice";
import { ModelContextWindowSettings } from "./ModelContextWindowSettings";
import styles from "./WorkspaceChat.module.css";

export function WorkspaceChat() {
  const queryClient = useQueryClient();
  const { setMode, setContext, setChannel, setSocketConnected, socketConnected, channel } =
    useAppStore();

  // Works & Sessions
  const [works, setWorks] = useState<WorkDto[]>([]);
  const [activeWork, setActiveWork] = useState<WorkDto | null>(null);
  const [sessions, setSessions] = useState<WorkSessionDto[]>([]);
  const [activeSession, setActiveSession] = useState<WorkSessionDto | null>(null);
  const [readOnlySession, setReadOnlySession] = useState(false);
  const [sessionSearch, setSessionSearch] = useState("");
  const [searchHits, setSearchHits] = useState<SessionSearchHit[]>([]);
  const [creatingSession, setCreatingSession] = useState(false);

  // Chat & Streaming State
  const [messages, setMessages] = useState<ChatMessageFromTranscript[]>([]);
  const [transcriptPage, setTranscriptPage] = useState<SessionTranscriptPageInfo | null>(null);
  const [loadingOlder, setLoadingOlder] = useState(false);
  const [pendingAdoptions, setPendingAdoptions] = useState<ArtifactAdoptionEntry[]>([]);
  const [agentRunState, setAgentRunState] = useState<AgentRunStateData | null>(null);
  const [agentEvents, setAgentEvents] = useState<AgentEventData[]>([]);
  const [streamingText, setStreamingText] = useState("");
  const [inputText, setInputText] = useState("");
  const [sending, setSending] = useState(false);
  const [pendingActionKey, setPendingActionKey] = useState<string | null>(null);
  const [statusNotice, setStatusNotice] = useState<string | null>(null);
  const [coordinate, setCoordinate] = useState<WritingCoordinate | null>(null);
  const [drawerOpen, setDrawerOpen] = useState(true);
  const [compactionExpanded, setCompactionExpanded] = useState(false);

  // Work Rename / Create Dialog
  const [workDialogMode, setWorkDialogMode] = useState<"create" | "rename" | null>(null);
  const [workTitleInput, setWorkTitleInput] = useState("");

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

  const channelRef = useRef<Channel | null>(null);
  const chatEndRef = useRef<HTMLDivElement | null>(null);

  const isRunning = agentRunState?.status === "running" && agentRunState?.runtime_live === true;
  const openQuestionTurn = useMemo(() => {
    for (let i = messages.length - 1; i >= 0; i -= 1) {
      const tr = messages[i].turnResult;
      if (tr?.author_question?.status === "open") return tr;
    }
    return null;
  }, [messages]);

  const compactionView = useMemo(() => transcriptCompactionView(agentEvents), [agentEvents]);

  const invalidateWorkQueries = useCallback(
    (workId: string | null) => {
      if (!workId) return;
      void queryClient.invalidateQueries({ queryKey: ["work-toc", workId] });
      void queryClient.invalidateQueries({ queryKey: ["work-profile", workId] });
      void queryClient.invalidateQueries({ queryKey: ["work-stats", workId] });
      void queryClient.invalidateQueries({ queryKey: ["work-characters", workId] });
      void queryClient.invalidateQueries({ queryKey: ["work-foreshadowing", workId] });
      void queryClient.invalidateQueries({ queryKey: ["work-rules", workId] });
      void queryClient.invalidateQueries({ queryKey: ["reading-projection", workId] });
    },
    [queryClient],
  );

  const refreshProviderHealth = useCallback(async () => {
    try {
      const health = await getProviderHealth();
      setProviderHealth(health);
    } catch {
      setProviderHealth({ connected: false, message: "服务未连接" });
    }
  }, []);

  const loadWork = useCallback(
    async (work: WorkDto) => {
      setActiveWork(work);
      setContext({ workId: work.id, workTitle: work.title });
      setAgentRunState(null);
      setAgentEvents([]);
      setStreamingText("");
      setStatusNotice(null);

      try {
        const snap = await resumeWorkspace(work.id);
        setSessions(snap.sessions);
        setActiveSession(snap.active_session);
        setReadOnlySession(false);
        setMessages(transcriptToChatMessages(snap.transcript));
        setTranscriptPage(snap.transcript_page);
        setPendingAdoptions(snapshotPendingAdoptions<ArtifactAdoptionEntry>(snap));
      } catch (err) {
        setStatusNotice(`恢复会话失败：${err instanceof Error ? err.message : String(err)}`);
      }
    },
    [setContext],
  );

  // Initial Boot: hydrate provider config & ensure initial work
  useEffect(() => {
    let cancelled = false;
    void (async () => {
      await loadAndSyncModelProviderState().catch(() => undefined);
      await refreshProviderHealth();
      try {
        const initial = await ensureInitialWork({ title: "未命名作品" });
        const all = await listWorks();
        if (cancelled) return;
        setWorks(all.length > 0 ? all : [initial]);
        const target = all[0] ?? initial;
        await loadWork(target);
      } catch (err) {
        if (!cancelled) {
          setStatusNotice(`初始化作品失败：${err instanceof Error ? err.message : String(err)}`);
        }
      }
    })();
    return () => {
      cancelled = true;
    };
  }, [loadWork, refreshProviderHealth]);

  // Connect Phoenix Socket & WorkspaceChannel when activeWork changes
  useEffect(() => {
    if (!activeWork) return;
    const socket = createSocket();
    socket.onOpen(() => setSocketConnected(true));
    socket.onClose(() => setSocketConnected(false));
    socket.onError(() => setSocketConnected(false));
    socket.connect();

    const ch = joinWorkspace(socket, `workspace:${activeWork.id}`, {
      work_id: activeWork.id,
      ...(activeSession?.id ? { session_id: activeSession.id } : {}),
    });

    const mergeTurnResult = (incoming: WireTurnResult) => {
      setStreamingText("");
      setMessages((prev) => {
        const idx = prev.findIndex(
          (m) => m.role === "assistant" && m.turnId === incoming.turn_id,
        );
        const entry: ChatMessageFromTranscript = {
          role: "assistant",
          text: incoming.assistant_message.text,
          turnId: incoming.turn_id,
          agentRunId: incoming.agent_run?.run_id ?? null,
          turnResult: incoming,
        };
        if (idx >= 0) {
          const next = [...prev];
          next[idx] = entry;
          return next;
        }
        return [...prev, entry];
      });

      const pending = (incoming.adoption_state?.pending ?? []) as ArtifactAdoptionEntry[];
      const resolvedIds = new Set(
        ((incoming.adoption_state?.resolved ?? []) as ArtifactAdoptionEntry[]).map(
          (e) => e.artifact_id,
        ),
      );
      setPendingAdoptions((prev) => {
        const kept = prev.filter(
          (item) =>
            !resolvedIds.has(item.artifact_id) &&
            !pending.some((p) => p.artifact_id === item.artifact_id),
        );
        return [...kept, ...pending];
      });
    };

    onAgentEvent(ch, (evt) => {
      if (evt.event_type === "provider_progress" && typeof evt.payload?.delta === "string") {
        const delta = evt.payload.delta;
        setStreamingText((prev) => prev + delta);
      } else {
        setAgentEvents((prev) => [...prev.slice(-30), evt]);
      }
    });

    onAgentRunState(ch, (state) => {
      setAgentRunState(state);
    });

    ch.on("turn_result", (raw: unknown) => {
      mergeTurnResult(parseIncomingTurnResult(raw));
    });

    onActionResult(ch, (receipt) => {
      for (const tr of receipt.turn_results ?? []) {
        mergeTurnResult(parseIncomingTurnResult(tr));
      }
      invalidateWorkQueries(activeWork.id);
    });

    ch.join()
      .receive("ok", () => {
        channelRef.current = ch;
        setChannel(ch);
        setSocketConnected(true);
        void getWritingCoordinate(ch, activeWork.id)
          .then(setCoordinate)
          .catch(() => undefined);
      })
      .receive("error", () => {
        setSocketConnected(false);
      });

    return () => {
      ch.leave();
      socket.disconnect();
      channelRef.current = null;
      setChannel(null);
      setSocketConnected(false);
    };
  }, [activeWork, activeSession?.id, invalidateWorkQueries, setChannel, setSocketConnected]);

  useEffect(() => {
    chatEndRef.current?.scrollIntoView({ behavior: "smooth" });
  }, [messages.length, streamingText]);

  // Send / Steer / Answer
  const handleSend = async () => {
    const text = inputText.trim();
    const ch = channelRef.current;
    if (!text || !ch || !activeWork || !activeSession || readOnlySession || sending) return;

    setSending(true);
    setStatusNotice(null);
    const turnId = newUserMessageId();
    setInputText("");

    try {
      if (openQuestionTurn?.author_question) {
        const q = openQuestionTurn.author_question;
        setMessages((prev) => [...prev, { role: "user", text, turnId }]);
        await sendAuthorAction(ch, {
          source_turn_ref: q.source_turn_ref,
          action_id: `reply:${q.question_ref}`,
          action_type: "author_choice",
          target_ref: q.question_ref,
          payload: {
            submission_id: turnId,
            question_ref: q.question_ref,
            expected_goal_version: q.goal_version,
            run_id: q.run_id,
            text,
          },
        });
      } else if (isRunning && agentRunState?.run_id) {
        setMessages((prev) => [...prev, { role: "user", text, turnId }]);
        await sendSteerMessage(
          ch,
          agentRunState.run_id,
          text,
          activeWork.id,
          activeSession.id,
          turnId,
          Number(agentRunState.goal?.version ?? 1),
        );
      } else {
        setAgentEvents([]);
        setStreamingText("");
        setMessages((prev) => [...prev, { role: "user", text, turnId }]);
        await sendMessage(ch, text, activeWork.id, activeSession.id, turnId);
      }
    } catch (err) {
      setStatusNotice(`发送失败：${err instanceof Error ? err.message : String(err)}`);
    } finally {
      setSending(false);
    }
  };

  const handleCancel = async () => {
    const ch = channelRef.current;
    if (!ch || !agentRunState?.run_id) return;
    try {
      await sendAgentCommand(ch, agentRunState.run_id, "cancel");
    } catch (err) {
      setStatusNotice(`取消失败：${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleCompact = async () => {
    const ch = channelRef.current;
    if (!ch || !activeWork || !activeSession) return;
    try {
      const res = await sendAgentCommand(ch, null, "compact", {
        work_id: activeWork.id,
        session_id: activeSession.id,
      });
      setStatusNotice(res.compacted ? "已整理较早会话上下文。" : "当前上下文尚无需整理。");
    } catch (err) {
      setStatusNotice(`整理上下文失败：${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleAdoption = async (
    actionType: "accept" | "edit_then_accept" | "discard",
    turnId: string,
    artifact: ArtifactAdoptionEntry,
    editedContent?: string,
  ) => {
    const ch = channelRef.current;
    if (!ch || !activeWork) return;
    setPendingActionKey(artifact.artifact_id);
    setStatusNotice(null);
    try {
      const receipt = await sendAuthorAction(ch, {
        source_turn_ref: turnId || artifact.source_turn_ref || "",
        action_id: `${actionType}:${artifact.artifact_id}`,
        action_type: actionType,
        target_ref: artifact.artifact_id,
        ...(editedContent ? { payload: { edited_content: editedContent } } : {}),
      });
      if (receipt.action_status === "adopted") {
        setStatusNotice("已采纳并写入作品档案。");
        invalidateWorkQueries(activeWork.id);
        void getWritingCoordinate(ch, activeWork.id).then(setCoordinate).catch(() => undefined);
      } else if (receipt.action_status === "discarded") {
        setStatusNotice("已舍弃该候选。");
      }
    } catch (err) {
      setStatusNotice(`操作失败：${err instanceof Error ? err.message : String(err)}`);
    } finally {
      setPendingActionKey(null);
    }
  };

  // Work CRUD handlers
  const handleSubmitWorkDialog = async () => {
    const trimmed = workTitleInput.trim();
    if (!trimmed) return;
    try {
      if (workDialogMode === "create") {
        const created = await createWork({ title: trimmed });
        const all = await listWorks();
        setWorks(all);
        await loadWork(created);
      } else if (workDialogMode === "rename" && activeWork) {
        const updated = await renameWork(activeWork.id, {
          title: trimmed,
          revision: activeWork.revision,
        });
        setActiveWork(updated);
        setContext({ workTitle: updated.title });
        setWorks(await listWorks());
      }
      setWorkDialogMode(null);
      setWorkTitleInput("");
    } catch (err) {
      setStatusNotice(`作品操作失败：${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleDiscardWork = async (work: WorkDto) => {
    try {
      await discardWork(work.id, { revision: work.revision });
      const remaining = await listWorks();
      if (remaining.length === 0) {
        const initial = await ensureInitialWork({ title: "未命名作品" });
        setWorks([initial]);
        await loadWork(initial);
      } else {
        setWorks(remaining);
        if (activeWork?.id === work.id) await loadWork(remaining[0]);
      }
    } catch (err) {
      setStatusNotice(`移除作品失败：${err instanceof Error ? err.message : String(err)}`);
    }
  };

  // Session handlers
  const handleSessionSearch = async (query: string) => {
    setSessionSearch(query);
    if (!activeWork) return;
    try {
      setSessions(await searchSessions(activeWork.id, query));
      setSearchHits(query.trim() ? await searchSessionHits(activeWork.id, query) : []);
    } catch {
      // ignore search error
    }
  };

  const handleOpenSession = async (session: WorkSessionDto) => {
    if (!activeWork) return;
    const snap = await getSessionSnapshot(activeWork.id, session.id);
    setActiveSession(snap.session);
    setReadOnlySession(snap.read_only);
    setMessages(transcriptToChatMessages(snap.transcript));
    setTranscriptPage(snap.transcript_page);
    setPendingAdoptions(snapshotPendingAdoptions<ArtifactAdoptionEntry>(snap));
  };

  const handleOpenSearchHit = async (hit: SessionSearchHit) => {
    if (!activeWork) return;
    const page = await getSessionTranscriptPage(activeWork.id, hit.session_id, {
      aroundTurnId: hit.turn_id,
    });
    setActiveSession(page.session);
    setReadOnlySession(page.read_only);
    setMessages(transcriptToChatMessages(page.transcript));
    setTranscriptPage(page.transcript_page);
  };

  const handleCreateSession = async () => {
    if (!activeWork || creatingSession) return;
    setCreatingSession(true);
    try {
      const created = await createWorkSession(activeWork.id, { title: WORKBENCH.sessionNewTitle });
      setActiveSession(created);
      setReadOnlySession(false);
      setMessages([]);
      setTranscriptPage(null);
      setSessions(await searchSessions(activeWork.id, ""));
    } finally {
      setCreatingSession(false);
    }
  };

  const handleArchiveSession = async (session: WorkSessionDto) => {
    if (!activeWork) return;
    await archiveWorkSession(activeWork.id, session.id);
    setSessions(await searchSessions(activeWork.id, sessionSearch));
  };

  const handleLoadOlder = async () => {
    if (!activeWork || !activeSession || !transcriptPage?.before_id || loadingOlder) return;
    setLoadingOlder(true);
    try {
      const older = await getSessionTranscriptPage(activeWork.id, activeSession.id, {
        beforeId: transcriptPage.before_id,
      });
      setMessages((cur) =>
        prependTranscriptMessages(transcriptToChatMessages(older.transcript), cur),
      );
      setTranscriptPage(older.transcript_page);
    } finally {
      setLoadingOlder(false);
    }
  };

  // Export handler
  const handleExport = async () => {
    const ch = channelRef.current;
    if (!ch || !activeWork) return;
    try {
      const exportDir = await pickExportDirectory();
      const res = await exportBook(ch, activeWork.id, { exportDir });
      setStatusNotice(`已导出《${res.work_title}》（${res.chapter_count} 章）至 ${res.path}`);
    } catch (err) {
      setStatusNotice(`导出失败：${err instanceof Error ? err.message : String(err)}`);
    }
  };

  // Provider Settings dialog helpers
  const openProviderDialog = async () => {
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
  };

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

  return (
    <div className={styles.workbench}>
      {/* Top Bar */}
      <header className={styles.topBar}>
        <div className={styles.contextGroup}>
          <DropdownMenu.Root>
            <DropdownMenu.Trigger asChild>
              <button type="button" className={styles.workSwitcherButton}>
                <span className={styles.titleText}>{activeWork?.title ?? "加载作品中..."}</span>
                <ChevronDown size={14} />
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
                      onSelect={() => void loadWork(w)}
                    >
                      <span className={styles.workMenuItemTitle}>{w.title}</span>
                    </DropdownMenu.Item>
                    <button
                      type="button"
                      className={styles.workMenuIconButton}
                      aria-label={`重命名 ${w.title}`}
                      onClick={() => {
                        setActiveWork(w);
                        setWorkTitleInput(w.title);
                        setWorkDialogMode("rename");
                      }}
                    >
                      <Pencil size={12} />
                    </button>
                    <button
                      type="button"
                      className={styles.workMenuIconButton}
                      aria-label={`移除 ${w.title}`}
                      onClick={() => void handleDiscardWork(w)}
                    >
                      <Trash2 size={12} />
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

          <span className={styles.divider1} />
          <span className={styles.volText}>{coordinate?.volume_title ?? "全书"}</span>

          <details className={styles.sessionTopbarDetails}>
            <summary className={styles.sessionTopbarSummary}>
              {activeSession?.title ?? "会话"}
            </summary>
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
          </details>
        </div>

        <div className={styles.statusGroup}>
          <button
            type="button"
            className={styles.modelStatusButton}
            onClick={() => void openProviderDialog()}
          >
            <Settings size={14} />
            <span className={styles.modelStatusValue}>
              {providerHealth?.provider_display_name ?? "模型设置"}
              {providerHealth?.connected ? " · 已连接" : " · 未连接"}
            </span>
          </button>

          <button
            type="button"
            className={styles.readingModeButton}
            onClick={() => void handleCompact()}
            title="整理较早会话上下文"
          >
            <Minimize2 size={14} /> 整理上下文
          </button>

          <button
            type="button"
            className={styles.readingModeButton}
            onClick={() => void handleExport()}
          >
            <Download size={14} /> 导出
          </button>

          <button
            type="button"
            className={styles.readingModeButton}
            onClick={() => setMode("reading")}
          >
            <BookOpen size={14} /> 阅读模式
          </button>

          <button
            type="button"
            className={styles.openArchiveEntry}
            onClick={() => setDrawerOpen((v) => !v)}
          >
            <FolderOpen size={14} /> 档案
            {pendingAdoptions.length > 0 && (
              <span className={styles.archivePendingBadge}>{pendingAdoptions.length}</span>
            )}
          </button>

          <span className={styles.syncStatus} data-connected={socketConnected ? "true" : "false"}>
            <span className={styles.syncStatusDot} />
            {socketConnected ? "在线" : "连接中"}
          </span>
        </div>
      </header>

      {/* Main Content */}
      <div className={styles.mainArea}>
        <section className={styles.leftColumn}>
          <div className={styles.chatArea}>
            {readOnlySession && (
              <div className={styles.readOnlySessionBanner}>
                <div className={styles.readOnlySessionTitle}>正在查看历史会话（只读）</div>
                <div className={styles.readOnlySessionActions}>
                  <button
                    type="button"
                    className={styles.btnSecondary}
                    onClick={() => activeWork && void loadWork(activeWork)}
                  >
                    返回当前活跃会话
                  </button>
                </div>
              </div>
            )}

            {transcriptPage?.has_more_before && (
              <div className={styles.transcriptHistoryLoader}>
                <button
                  type="button"
                  className={styles.btnSecondary}
                  disabled={loadingOlder}
                  onClick={() => void handleLoadOlder()}
                >
                  {loadingOlder ? "加载中..." : "加载更早消息"}
                </button>
              </div>
            )}

            {messages.map((msg, idx) => (
              <div
                key={msg.interactionId ?? `${msg.role}:${msg.turnId ?? idx}`}
                className={msg.role === "user" ? styles.userMsg : styles.assistantMsg}
              >
                <div className={styles.role}>{msg.role === "user" ? "作者" : "创作助手"}</div>
                <div className={styles.text}>
                  <MarkdownText text={msg.text} />
                </div>
                {msg.turnResult && (
                  <TurnAdoptionCards
                    turnResult={msg.turnResult}
                    pendingActionKey={pendingActionKey}
                    readOnly={readOnlySession}
                    onAccept={(tid, art) => void handleAdoption("accept", tid, art)}
                    onEditThenAccept={(tid, art, body) =>
                      void handleAdoption("edit_then_accept", tid, art, body)
                    }
                    onDiscard={(tid, art) => void handleAdoption("discard", tid, art)}
                  />
                )}
              </div>
            ))}

            {(isRunning || streamingText !== "") && (
              <div className={styles.assistantMsg}>
                <div className={styles.role}>创作助手 · 处理中</div>
                {agentEvents.length > 0 && (
                  <div className={styles.agenticLoopActivityLine}>
                    <Loader2 size={14} className={styles.spinnerIcon} />
                    <span>{agentEvents[agentEvents.length - 1]?.summary}</span>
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

            {statusNotice && <div className={styles.dialogStatus}>{statusNotice}</div>}
            <div ref={chatEndRef} />
          </div>

          {/* Open Author Question Prompt */}
          {openQuestionTurn && !readOnlySession && (
            <AgentRunAnswerPrompt
              result={openQuestionTurn}
              disabled={sending}
              onAnswer={(action, text) => {
                const ch = channelRef.current;
                const q = openQuestionTurn.author_question;
                if (!ch || !q) return;
                void sendAuthorAction(ch, {
                  source_turn_ref: q.source_turn_ref,
                  action_id: action.action_id,
                  action_type: "author_choice",
                  target_ref: q.question_ref,
                  candidate_ref: action.candidate_ref,
                  payload: {
                    submission_id: newUserMessageId(),
                    question_ref: q.question_ref,
                    expected_goal_version: q.goal_version,
                    run_id: q.run_id,
                    text,
                  },
                });
              }}
              onStartNewDiscussion={() => void handleCreateSession()}
              onAbandon={() => void handleCancel()}
            />
          )}

          {/* Composer */}
          <div className={styles.inputArea}>
            <div className={styles.standardComposerRow}>
              <textarea
                className={styles.inputBox}
                rows={3}
                disabled={readOnlySession || !socketConnected}
                value={inputText}
                placeholder={
                  openQuestionTurn
                    ? "回复上方问题以继续创作..."
                    : isRunning
                      ? "输入补充要求以引导当前创作..."
                      : "告诉助手接下来要规划、起草、修改或查证什么（Enter 发送，Shift+Enter 换行）"
                }
                onChange={(e) => setInputText(e.target.value)}
                onKeyDown={(e) => {
                  if (e.key === "Enter" && !e.shiftKey) {
                    e.preventDefault();
                    void handleSend();
                  }
                }}
              />
              {isRunning ? (
                <button
                  type="button"
                  className={styles.btnDanger}
                  onClick={() => void handleCancel()}
                  aria-label="停止生成"
                >
                  <Square size={14} /> 停止
                </button>
              ) : null}
              <button
                type="button"
                className={styles.sendBtn}
                disabled={readOnlySession || !socketConnected || sending || inputText.trim() === ""}
                onClick={() => void handleSend()}
              >
                <Send size={14} /> {isRunning ? "补充" : "发送"}
              </button>
            </div>
          </div>
        </section>

        {drawerOpen && (
          <StructurePanel
            channel={channel}
            workId={activeWork?.id ?? null}
            pendingAdoptions={pendingAdoptions}
            onClose={() => setDrawerOpen(false)}
            onAcceptArtifact={(tid, art) => void handleAdoption("accept", tid, art)}
            onDiscardArtifact={(tid, art) => void handleAdoption("discard", tid, art)}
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
            <Dialog.Title className={styles.dialogTitle}>
              {workDialogMode === "create" ? "新建作品" : "重命名作品"}
            </Dialog.Title>
            <input
              className={styles.dialogInput}
              value={workTitleInput}
              onChange={(e) => setWorkTitleInput(e.target.value)}
              placeholder="输入作品书名"
              autoFocus
            />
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
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>

      {/* Provider Settings Dialog */}
      <Dialog.Root open={providerDialogOpen} onOpenChange={setProviderDialogOpen}>
        <Dialog.Portal>
          <Dialog.Overlay className={styles.dialogOverlay} />
          <Dialog.Content className={`${styles.dialogContent} ${styles.providerDialogContent}`}>
            <Dialog.Title className={styles.dialogTitle}>模型服务设置</Dialog.Title>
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
                  placeholder="例如 http://localhost:1234/v1"
                />
              </label>
            )}

            {activeProviderOption?.supports_api_key && (
              <label className={styles.dialogLabel}>
                API Key {activeProviderOption.api_key_configured ? "（已配置，留空保持不变）" : ""}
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
                  <RefreshCw size={14} /> 拉取
                </button>
              </div>
            </label>

            <ModelContextWindowSettings provider={selectedProvider} />

            {providerMsg && <div className={styles.dialogStatus}>{providerMsg}</div>}

            <div className={styles.dialogActions}>
              <button
                type="button"
                className={styles.btnSecondary}
                disabled={providerBusy}
                onClick={() => void handleTestProvider()}
              >
                测试连接
              </button>
              <button
                type="button"
                className={styles.btnSecondary}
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
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>
    </div>
  );
}
