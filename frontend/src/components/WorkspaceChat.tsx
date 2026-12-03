// Design: docs/design/ui/41-workbench-layout.md §2 (3-zone workbench)
// Design: docs/design/ui/43-structure-panel.md §3–4 (跨分页待采纳操作)
// Prototype: novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)
// Design: docs/design/ui/42-card-system.md §2 (card type to VS-05 mapping)
// Design: docs/design/ui/46-state-and-feedback.md §6 / §9 / §9.8 / §9.9 (候选编辑失败、AgentRun 与动作回执、整理记录细条)
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi), 41§3.1-candidate-discussion-collapsed (oFt1j), 46§9-agentic-loop-reasoning-flow (DM8gx), 46§9.7-agent-run-control-dock (dxUhh), 46§9.8-quality-revision-running (EYiyl), 46§9.9-transcript-compaction-inline (fjkkm), 46§9.9-transcript-compaction-expanded (AYpEe)
import { ModelContextWindowSettings } from "./ModelContextWindowSettings";
import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import { AuthorQuestionRecord } from "./AuthorQuestionRecord";
import {
  TranscriptCompactionNotice,
  type TranscriptCompactionCopy,
} from "./TranscriptCompactionNotice";
import { UserMessageSubmissionSchema } from "../generated/foundation/user_message_submission";
import {
  Fragment,
  useCallback,
  useEffect,
  useLayoutEffect,
  useMemo,
  useState,
  useRef,
} from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { reviewReportQueryKey } from "../lib/reviewFindingActions";
import { readingProjectionQueryKey } from "../lib/readingProjectionQuery";
import type { Channel } from "phoenix";
import * as Dialog from "@radix-ui/react-dialog";
import * as DropdownMenu from "@radix-ui/react-dropdown-menu";
import {
  Archive,
  BookOpen,
  Bot,
  Check,
  ChevronDown,
  CircleHelp,
  Loader2,
  MessageCircle,
  Pause,
  Pencil,
  Play,
  Plus,
  RefreshCw,
  RotateCcw,
  Settings2,
  Trash2,
  CircleX,
} from "lucide-react";

import {
  createSocket,
  joinWorkspace,
  sendMessage,
  sendSteerMessage,
  newUserMessageId,
  pendingUserMessages,
  transmitUserMessage,
  acknowledgeUserMessage,
  submissionIsSettled,
  MessageDeliveryError,
  sendAuthorAction,
  saveUserMessage,
  getReviewReport,
  getWritingCoordinate,
  sendAgentCommand,
  agentCommandErrorReason,
  fetchAgentEventsSince,
  onAgentEvent,
  onAgentRunState,
  onActionResult,
  onTaskState,
  type AgentEventData,
  type AgentCommand,
  type AgentRunStateData,
  type CandidateSelectionPayload,
  type SendMessageResult,
  type TaskStateData,
  type VolumeScope,
} from "../lib/socket";
import {
  listWorks,
  createWork,
  duplicateWorkTitleIndex,
  ensureInitialWork,
  renameWork,
  discardWork,
  normalizeWorkTitle,
  isValidWorkTitle,
  pickInitialWorkId,
  getLastOpenedWorkId,
  setLastOpenedWorkId,
  isCurrentWorkConnection,
  type WorkDto,
} from "../lib/works";
import {
  resumeWorkspace,
  pendingAdoptionTurnResults,
  openAuthorQuestionTurnResults,
  authorQuestionQueryKey,
  mergeResumedTranscript,
  pendingAdoptionQueryKey,
  snapshotPendingAdoptions,
  snapshotResolvedAdoptions,
  searchSessions,
  searchSessionHits,
  getSessionSnapshot,
  getSessionTranscriptPage,
  getTurnReplay,
  getTurnAgentRunActivity,
  createWorkSession,
  archiveWorkSession,
  transcriptToMessages,
  type SessionSearchHit,
  type SessionTranscriptPageInfo,
  type WorkSessionDto,
} from "../lib/sessions";
import {
  adoptionEffectNotice,
  isMemoryReplacement,
  memoryReplacementMaterials,
  filterVisibleAvailableActions,
  findAvailableActionForTarget,
  findCurrentPendingRevisionAction,
  selectableQualityFindingIds,
  toAuthorActionPayload,
  type AvailableActionLike,
} from "../lib/workbenchActions";
import {
  isFactInventoryProposalAction,
  removeFactInventoryProposalActions,
} from "../lib/factInventoryProposal";
import {
  deriveWorkspaceRuntimeState,
  getPendingAdoptionCount,
  getVisibleWorkTitle,
  shouldShowWelcomeMessage,
} from "../lib/workspaceRuntimeState";
import type { AuthorActionCurrentScope } from "../lib/authorActionReceipt";
import {
  isAuthorActionDelivered,
  isEditedAdoptionDelivered,
  submitAndDeliverAuthorAction,
  type AuthorActionSubmissionResult,
} from "../lib/authorActionSubmission";
import {
  activeToolActivity,
  agentRunProseStream,
  agentRunReasoningFlow,
  shouldShowAgentRunDialogueStatus,
  partitionAgentRunActivity,
  agentRunEventsFor,
  isAgentEventData,
  mergeAgentRunEvents,
} from "../lib/agentRunTimeline";
import { transcriptCompactionView } from "../lib/transcriptCompactionView";
import {
  ConfirmationCard,
  QualityReviewCard,
  ResultCard,
  CandidateSetCard,
  DefaultCard,
} from "./UICards";
import { StructurePanel } from "./StructurePanel";
import type { StructurePanelActionState, StructurePanelArtifactAction } from "./StructurePanel";
import { useAppStore } from "../lib/store";
import { getProviderHealth, providerHealthName } from "../lib/providerHealth";
import { readDesktopSidecarStatus, sidecarFailureGuidance } from "../lib/desktopSidecar";
import {
  PURPOSE_ROUTE_KEYS,
  getStoredProviderApiKey,
  isValidProviderEndpoint,
  listProviderModels,
  loadAndSyncModelProviderState,
  providerDisplayName,
  providerOption,
  saveAndApplyModelProviderConfig,
  testProviderConnection,
  type ModelProviderRuntimeState,
  type ProviderModelOption,
  type ProviderId,
} from "../lib/modelProvider";
import { displayName } from "../lib/authorVisible";
import {
  BUTTON,
  CARD,
  STRUCTURE_PANEL,
  TRACE,
  WORKBENCH,
  candidateContinuationText,
} from "../lib/copy";
import { installDetailsDismiss } from "../lib/popoverDismiss";
import {
  artifactIdsRenderedInCards,
  cardReferencesArtifact,
  itemArtifactForCard,
  type CandidateActionLike,
  type CandidateCardLike,
  describeCandidateActionGroups,
  pendingArtifactForCard,
} from "../lib/candidateActionGroups";
import { WorkspaceCandidatePanel } from "./WorkspaceCandidatePanel";
import { WorkspaceSessionList } from "./WorkspaceSessionList";
import {
  buildAgentRunInputPresentation,
  currentComposerChoice,
  chooseComposerExecution,
  prepareArchiveGoalDraft,
  composerDraftForScope,
  updateComposerDraft,
  restoreUnsentComposerDraft,
  type ComposerChapterTarget,
  type ComposerFindingRevision,
  type ComposerDraft,
  type ComposerDrafts,
  type ComposerChoice,
  deriveAgentRunInputMode,
  decideAgentRunInputRoute,
  findCurrentOpenAuthorQuestion,
  isCurrentOpenAuthorQuestion,
  steerGoalVersion,
  openQuestionRunIdsForRuns,
  type AgentRunInputMode,
  type AgentRunInputPresentation,
} from "../lib/agentRunInputRouting";
import { messageRenderKey, sameMessageIdentity } from "../lib/messageRenderKey";
import {
  agentRunActivityQueryTurn,
  agentRunDockRenderMode,
  bindAgentRunAckToUserMessage,
  mergeAgentRunRuntimeState,
  messageAnchorsAgentRun,
  runActivityTailIndex,
  qualityRevisionArtifactRole,
  selectAgentRunActivitySummary,
  shouldHydrateStandaloneAgentRun,
  shouldRenderStandaloneAgentRunStatus,
  shouldRenderUserAgentRunPlaceholder,
  standaloneAgentRunActivityTurn,
  stateFromTurnResult,
  upsertAssistantTurnResultMessage,
} from "../lib/agentRunAnchoring";
import type { CandidateDirection as CandidateDirectionContract } from "../lib/schemas";
import {
  agentRunRuntimeAuthority,
  parseAgentRunState,
  type AgentRunRuntimeAuthority,
} from "../lib/agentRunStateWire";
import { parseIncomingTurnResult, type WireTurnResult } from "../lib/turnResultWire";
import { toAuthorTraceSummary, type TraceSummaryView } from "../lib/traceSummaryView";
import { framePresentationForSummary } from "../lib/framePresentation";
import {
  DEFAULT_ASSISTANT_DISPLAY_NAME,
  assistantRoleLabel,
  getAssistantDisplayName,
  resetAssistantDisplayName,
  setAssistantDisplayName,
} from "../lib/assistantDisplayName";

import { MarkdownText } from "./MarkdownText";
import styles from "./WorkspaceChat.module.css";

// TurnResult 线格式来自 codegen（docs/design/schemas/foundation/turn_result_v3.json）。
// 业务结果保持线契约；运行状态与事件分别归现有 agentRunStates / agentEvents。
// HTTP 补水不改写 TurnResult，旧业务回执重放不能擦除已知运行事实。
export type TurnResult = WireTurnResult;

export type QualityReview = NonNullable<WireTurnResult["quality_review"]>;
export type QualityFindingView = QualityReview["findings"][number];

export type AvailableAction = NonNullable<WireTurnResult["available_actions"]>[number] &
  AvailableActionLike;

type PlanStepSelectionItem = {
  step_ref: string;
  description: string;
};

function planStepSelection(turnResult: TurnResult): PlanStepSelectionItem[] {
  const raw = (turnResult as TurnResult & { plan_step_selection?: unknown }).plan_step_selection;
  if (!Array.isArray(raw)) return [];
  return raw.filter(
    (item): item is PlanStepSelectionItem =>
      typeof item === "object" &&
      item !== null &&
      typeof (item as { step_ref?: unknown }).step_ref === "string" &&
      typeof (item as { description?: unknown }).description === "string",
  );
}

export type CandidateDirection = CandidateDirectionContract;

// DS02：采纳条目和状态复用线契约，恢复关联只补充已有的来源字段。
export type ArtifactEntry = NonNullable<WireTurnResult["adoption_state"]>["pending"][number] & {
  revision_base?: string | null;
  source_turn_ref?: string | null;
};

export interface ChatMessage {
  interactionId?: string;
  sessionId?: string | null;
  role: "user" | "assistant";
  text: string;
  turnId?: string | null;
  clientMessageId?: string;
  agentRunId?: string | null;
  candidateSelection?: CandidateSelectionPayload | null;
  turnResult?: TurnResult;
}

interface PendingAgentRunAnchor {
  clientMessageId: string;
  text: string;
}

function removePendingAgentRunAnchor(
  anchors: Record<string, PendingAgentRunAnchor>,
  clientMessageId: string,
): Record<string, PendingAgentRunAnchor> {
  const next = { ...anchors };
  delete next[clientMessageId];
  return next;
}

// 推理强度只接受供应商认可的枚举值（DeepSeek: high/low/medium），空串表示不指定。
// 自由文本会被原样发往 provider，导致 HTTP 400（例如误填 0.7），故在表单层即收敛为枚举。
type ReasoningEffort = "" | "low" | "medium" | "high";

const MODEL_PROVIDER_PURPOSE_LABELS: Record<string, string> = {
  writer: WORKBENCH.modelProviderPurposeWriter,
  planner: WORKBENCH.modelProviderPurposePlanner,
  evaluator: WORKBENCH.modelProviderPurposeEvaluator,
  fact_inventory: WORKBENCH.modelProviderPurposeFactInventory,
};

const REASONING_EFFORT_OPTIONS: ReadonlyArray<{ value: ReasoningEffort; label: string }> = [
  { value: "", label: WORKBENCH.modelProviderReasoningDefault },
  { value: "low", label: WORKBENCH.modelProviderReasoningLow },
  { value: "medium", label: WORKBENCH.modelProviderReasoningMedium },
  { value: "high", label: WORKBENCH.modelProviderReasoningHigh },
];

function normalizeReasoningEffort(value: string | null | undefined): ReasoningEffort {
  return REASONING_EFFORT_OPTIONS.some((option) => option.value === value)
    ? (value as ReasoningEffort)
    : "";
}

interface ModelProviderDraft {
  /** "" = 尚未选择；打开对话框后由后端 runtime state 填充，不预设任何 provider。 */
  provider: ProviderId | "";
  model: string;
  endpoint: string;
  apiKey: string;
  apiKeyConfigured: boolean;
  clearApiKey: boolean;
  thinking: "enabled" | "disabled";
  reasoningEffort: ReasoningEffort;
  purposeModels: Record<string, string>;
}

function isProseArtifact(artifactType?: string): boolean {
  return artifactType === "prose_fragment" || artifactType === "scene_draft";
}

function isOutlineArtifact(artifactType?: string): boolean {
  return artifactType === "outline_draft";
}

function isArchiveArtifact(artifactType?: string): boolean {
  return (
    artifactType === "character_seed" ||
    artifactType === "character_evolution_seed" ||
    artifactType === "world_setting" ||
    artifactType === "foreshadowing_seed" ||
    artifactType === "world_rule_seed" ||
    artifactType === "style_rule_seed" ||
    artifactType === "constraint_seed"
  );
}

function acceptActionLabel(artifactType?: string): string {
  if (isProseArtifact(artifactType)) return CARD.tentativeArtifact.acceptProseLabel;
  if (isOutlineArtifact(artifactType)) return CARD.tentativeArtifact.acceptOutlineLabel;
  if (isArchiveArtifact(artifactType)) return CARD.tentativeArtifact.acceptArchiveLabel;
  // VS-00G CP4d：全书规划建议采纳=立项字段回写，不是档案对象写入。
  if (artifactType === "work_skeleton_suggestion")
    return CARD.tentativeArtifact.acceptWorkSkeletonLabel;
  // VS00F 刀④：伏笔回收提案采纳=账面收束。
  if (artifactType === "foreshadowing_resolution")
    return CARD.tentativeArtifact.acceptForeshadowResolutionLabel;
  return CARD.tentativeArtifact.acceptLabel;
}

function editThenAcceptActionLabel(artifactType?: string): string {
  if (isProseArtifact(artifactType)) return CARD.tentativeArtifact.editProseThenAcceptLabel;
  return CARD.tentativeArtifact.editThenAcceptLabel;
}

function acceptActionTitle(artifactType?: string): string {
  if (isProseArtifact(artifactType)) return WORKBENCH.acceptProseActionTitle;
  if (isOutlineArtifact(artifactType)) return WORKBENCH.acceptOutlineActionTitle;
  if (isArchiveArtifact(artifactType)) return WORKBENCH.acceptArchiveActionTitle;
  return WORKBENCH.acceptGenericActionTitle;
}

function editThenAcceptActionTitle(artifactType?: string): string {
  if (isProseArtifact(artifactType)) return WORKBENCH.editProseActionTitle;
  return WORKBENCH.editGenericActionTitle;
}

function startupFailureMessage(detail: string): ChatMessage {
  return {
    role: "assistant",
    text: `${WORKBENCH.startupFailurePrefix}\n\n${detail}`,
  };
}

function startupConnectingMessage(): ChatMessage {
  return { role: "assistant", text: WORKBENCH.startupConnecting };
}

// 桌面端后端是随应用启动的 sidecar，需数秒完成解包/启动；webview 秒开后首批请求会
// 先于后端就绪而失败。这类「连接尚未就绪」的失败在启动期应静默重试，而不是直接报错。
const STARTUP_MAX_ATTEMPTS = 30;
const STARTUP_RETRY_MS = 1000;
const TERMINAL_AGENT_RUN_STATUSES = new Set(["completed", "cancelled", "failed"]);

function canCancelRun(run: AgentRunStateData | null): boolean {
  return (
    run !== null &&
    agentRunRuntimeAuthority(run) === "live" &&
    run.status !== "cancelling" &&
    !TERMINAL_AGENT_RUN_STATUSES.has(run.status)
  );
}
const MOTION_AGENT_RUN_STATUSES = new Set(["created", "running", "pausing", "cancelling"]);
// 46 §9.5（第 4 条）执行中标识必须全程连续：慢模型下用真实墙钟时长证明"仍在执行"。
// 5 秒内不显示，避免短任务闪烁；只报已发生的时间，不做合成进度/百分比。
const AGENT_RUN_ELAPSED_MIN_SECONDS = 5;
const AGENT_RUN_ELAPSED_TICK_MS = 1000;

function turnResultAgentRunId(turnResult: TurnResult | undefined): string | null {
  const runId = turnResult?.agent_run?.run_id;
  return typeof runId === "string" && runId.trim() !== "" ? runId : null;
}

type AgenticLoopPhaseStatus = "pending" | "active" | "done";

// 46 §9.5（第 4 条）：等待时长锚点只能来自作者可见的真实运行事实。
// 锚点 = 最新一条作者可见 run_started 事件的 emitted_at（重连/恢复可能重放 run_started，
// 取最新一条避免把恢复前的旧起点抬出来）；没有 run_started 时回退到最早事件的
// emitted_at；两者都没有（事件未带时间戳）则不显示，绝不用前端渲染时刻造起点。
function agentEventEmittedAtMs(event: AgentEventData): number | null {
  const emittedAt = event.emitted_at;
  if (typeof emittedAt !== "string" || emittedAt.trim() === "") return null;

  const parsed = Date.parse(emittedAt);
  return Number.isFinite(parsed) ? parsed : null;
}

function agentRunElapsedAnchorMs(events: AgentEventData[]): number | null {
  let earliestEventMs: number | null = null;
  let latestAuthorRunStartedMs: number | null = null;

  for (const event of events) {
    const emittedAtMs = agentEventEmittedAtMs(event);
    if (emittedAtMs === null) continue;
    if (earliestEventMs === null || emittedAtMs < earliestEventMs) earliestEventMs = emittedAtMs;
    if (event.event_type !== "run_started" || event.visibility !== "author") continue;
    if (latestAuthorRunStartedMs === null || emittedAtMs > latestAuthorRunStartedMs) {
      latestAuthorRunStartedMs = emittedAtMs;
    }
  }

  return latestAuthorRunStartedMs ?? earliestEventMs;
}

// 每秒重算一次墙钟差；非进行中状态（终态/暂停/等待作者）不渲染、不挂定时器。
function useAgentRunElapsedSeconds(
  status: string | undefined,
  events: AgentEventData[],
): number | null {
  const anchorMs = agentRunElapsedAnchorMs(events);
  const eligible = status !== undefined && MOTION_AGENT_RUN_STATUSES.has(status);
  const [nowMs, setNowMs] = useState(() => Date.now());

  useEffect(() => {
    if (!eligible || anchorMs === null) return;
    const timer = setInterval(() => setNowMs(Date.now()), AGENT_RUN_ELAPSED_TICK_MS);
    return () => clearInterval(timer);
  }, [eligible, anchorMs]);

  if (!eligible || anchorMs === null) return null;

  const elapsedSeconds = Math.floor((nowMs - anchorMs) / 1000);
  return elapsedSeconds >= AGENT_RUN_ELAPSED_MIN_SECONDS ? elapsedSeconds : null;
}

function agenticLoopStatusTone(run: AgentRunStateData | null): AgenticLoopPhaseStatus {
  if (run !== null && TERMINAL_AGENT_RUN_STATUSES.has(run.status)) return "done";
  if (run?.status === "awaiting_author") return "pending";
  return "active";
}

function latestAwaitingAuthorEvent(events: AgentEventData[]): AgentEventData | null {
  return (
    [...events]
      .reverse()
      .find(
        (event) =>
          event.event_type === "awaiting_author" &&
          event.visibility === "author" &&
          typeof event.summary === "string" &&
          event.summary.trim() !== "",
      ) ?? null
  );
}

function awaitingAuthorWriterTimeout(events: AgentEventData[]): boolean {
  const reasons = latestAwaitingAuthorEvent(events)?.reason_codes;
  return Array.isArray(reasons) && reasons.includes("writer_timeout");
}

function awaitingAuthorBudgetShortfall(events: AgentEventData[]): boolean {
  const reasons = latestAwaitingAuthorEvent(events)?.reason_codes;
  return Array.isArray(reasons) && reasons.includes("plan_budget_shortfall");
}

function awaitingAuthorActivityText(events: AgentEventData[]): string {
  return latestAwaitingAuthorEvent(events)?.summary.trim() || WORKBENCH.agentRunAwaitingActivity;
}

// 46§9.4 进度行：待采纳草稿正文总字数（纯计数骨架词；无产物返回 null 不显示）。
function pendingDraftCharCount(turnResult: TurnResult | undefined): number | null {
  const pending = turnResult?.adoption_state?.pending ?? [];
  if (pending.length === 0) return null;

  const total = pending.reduce((sum, entry) => {
    const items = entry.payload?.items;
    if (!Array.isArray(items)) return sum;
    return (
      sum +
      items.reduce((inner: number, item: unknown) => {
        if (typeof item !== "object" || item === null || !("body" in item)) return inner;
        const body: unknown = item.body;
        return typeof body === "string" ? inner + body.length : inner;
      }, 0)
    );
  }, 0);

  return total > 0 ? total : null;
}

function narrativeTone(eventType: string): string {
  if (eventType === "exploration_observed") return "explore";
  if (eventType === "evaluation_made") return "evaluate";
  if (eventType === "plan_revised") return "replan";
  return "neutral";
}

// 46 §9.9 / 47 §7.9：整理记录文案结构（单一来源 copy.ts；组件只消费，不硬编码）。
const TRANSCRIPT_COMPACTION_COPY: TranscriptCompactionCopy = {
  summary: WORKBENCH.transcriptCompactionSummary,
  expandLabel: WORKBENCH.transcriptCompactionExpandLabel,
  title: WORKBENCH.transcriptCompactionTitle,
  reason: WORKBENCH.transcriptCompactionReason,
  kept: WORKBENCH.transcriptCompactionKept,
  sources: WORKBENCH.transcriptCompactionSources,
  openHistory: WORKBENCH.transcriptCompactionOpenHistory,
};

interface AgentRunDialogueFlowProps {
  run: AgentRunStateData | null;
  events: AgentEventData[];
  settledDelivery?: boolean;
  statusEvents?: AgentEventData[];
  preparing?: boolean;
  // 46§9.4 进度行：待采纳草稿总字数（由调用方从 adoption_state 计算；无产物为 null）。
  draftCharCount?: number | null;
  deliveredResults?: ReadonlyArray<TurnResult>;
  // 46 §9.9：整理记录按真实来源复用 Interaction 历史定位；内部身份不作显示。
  onOpenHistory?: (target: Pick<SessionSearchHit, "session_id" | "turn_id">) => void;
}

export function AgentRunDialogueFlow({
  run,
  events,
  settledDelivery = false,
  statusEvents = events,
  preparing = false,
  draftCharCount = null,
  deliveredResults = [],
  onOpenHistory,
}: AgentRunDialogueFlowProps) {
  // 46 §9.9：整理记录只在当前工作回合内展开一次；事件更新不重置展开态（不闪烁）。
  const [compactionExpanded, setCompactionExpanded] = useState(false);
  const compactionView = transcriptCompactionView(events);
  const compactionHistoryTarget = compactionView?.historyTarget;
  const elapsedSeconds = useAgentRunElapsedSeconds(
    settledDelivery ? undefined : run?.status,
    statusEvents,
  );
  // Narrative source ownership is run-wide even when its presentation is
  // split into delivery segments. Never deduplicate only within a segment.
  const statusFlow = agentRunReasoningFlow(statusEvents, deliveredResults);
  const proseStream = agentRunProseStream(
    events,
    settledDelivery ? undefined : (run?.status ?? null),
    deliveredResults,
  );
  const sequences = new Set(events.map((event) => event.sequence));
  const visibleNarrativeEvents = statusFlow.narrativeEvents.filter((event) =>
    sequences.has(event.sequence),
  );
  const statusTone = agenticLoopStatusTone(run);
  const statusLabel =
    run &&
    (WORKBENCH.agentRunStatusLabels[run.status] ??
      (run.status || WORKBENCH.agentRunPreparingStatus));
  const statusSummary = preparing ? WORKBENCH.agentRunPreparingEvent : null;

  // 46§9.4：轻量进度行（纯计数骨架词）与进行中活动指示。
  // 步数以运行时事实（completed_step_refs）为准——计划面板的步骤状态是事件快照，
  // 完成态下可能落后于真实进度，不能作为计数来源（避免假计数）。
  const totalStepCount = Math.max(
    statusFlow.planSteps.length,
    run?.current_activity?.total_steps ?? 0,
  );
  const rawCompletedSteps = Math.max(
    statusFlow.planSteps.filter((step) => step.status === "done").length,
    run?.completed_step_refs?.length ?? 0,
    run?.current_activity?.completed_steps ?? 0,
  );
  // 进度行语义是"计划轨道内"进度；有计划总步数时钳位到 total，无显式计划（判断循环）时显示已完成步数。
  const doneStepCount = Math.min(rawCompletedSteps, totalStepCount);
  const pendingArtifactCount = run?.pending_artifact_refs?.length ?? 0;
  const showStatusMeta = shouldShowAgentRunDialogueStatus({
    status: run?.status,
    runMode: run?.run_mode,
    triggerKind: run?.trigger?.kind,
    narrativeCount: statusFlow.narrativeEvents.length,
    planStepCount: statusFlow.planSteps.length,
    pendingArtifactCount,
    draftCharCount,
  });
  const progressParts = [
    totalStepCount > 0
      ? WORKBENCH.agenticLoopProgressStep(doneStepCount, totalStepCount)
      : rawCompletedSteps > 0
        ? WORKBENCH.agenticLoopCompletedSteps(rawCompletedSteps)
        : null,
    pendingArtifactCount > 0 ? WORKBENCH.agenticLoopProgressPending(pendingArtifactCount) : null,
    draftCharCount && draftCharCount > 0
      ? WORKBENCH.agenticLoopProgressChars(draftCharCount)
      : null,
  ].filter((part): part is string => part !== null);
  const runIsTerminal = run !== null && TERMINAL_AGENT_RUN_STATUSES.has(run.status);
  const runIsPaused = run?.status === "paused";
  const runIsAwaitingAuthor = run?.status === "awaiting_author";
  const activityKind = runIsTerminal || settledDelivery ? null : activeToolActivity(statusEvents);
  const isQualityRevisionRun =
    run?.trigger?.kind === "author_action" && run.trigger.action_type === "revise_from_findings";
  const activityText =
    runIsTerminal || settledDelivery
      ? null
      : runIsPaused
        ? isQualityRevisionRun
          ? WORKBENCH.qualityRevisionPausedActivity
          : WORKBENCH.agentRunPausedActivity
        : runIsAwaitingAuthor
          ? awaitingAuthorActivityText(statusEvents)
          : activityKind === "reviewing"
            ? WORKBENCH.agenticLoopActivityReviewing
            : isQualityRevisionRun
              ? WORKBENCH.qualityRevisionActivity
              : activityKind === "reading"
                ? WORKBENCH.agenticLoopActivityReading
                : activityKind === "drafting"
                  ? WORKBENCH.agenticLoopActivityDrafting
                  : activityKind === "reasoning"
                    ? WORKBENCH.agenticLoopActivityReasoning
                    : activityKind === "working"
                      ? WORKBENCH.agenticLoopActivityWorking
                      : null;
  // 非终态的状态、结构进度和控制统一由底部控制坞承担；对话工作回合只讲
  // 当前语义活动，避免和控制坞逐字重复“状态 · 任务 · 第 n/m 步”。
  const showDialogueStatusMeta = !settledDelivery && showStatusMeta && (preparing || runIsTerminal);
  const activityHasMotion = run === null || MOTION_AGENT_RUN_STATUSES.has(run.status);

  if (
    visibleNarrativeEvents.length === 0 &&
    !proseStream.active &&
    !activityText &&
    !showDialogueStatusMeta &&
    elapsedSeconds === null &&
    compactionView === null
  ) {
    return null;
  }

  // 46§9.5 文档流化（2026-07-15 用户拍板）：移除卡片容器（轨道线/面板）与常驻
  // 计划 checklist——计划顺序由模型意图开场段唯一表达，修订由 plan_revised 叙事
  // 表达；plan_drafted/plan_revised 事件与 AgentPlan 契约不变，仅移除 UI 常驻面板。
  // AI 的一次回应就是一段文档流：叙事段落 → 进行中活动行 → 结构状态词。
  return (
    <div className={styles.agentRunFlowInline} aria-label={WORKBENCH.agentRunFlowAriaLabel}>
      {visibleNarrativeEvents.length > 0 && (
        // 46 §9.5 文档流化：叙事段落由外层「本轮创作过程」区域承担分组语义，
        // 不再叠一层 aria-label=「推理」的 landmark region（读屏会出现重复区域声明）。
        <div className={styles.agenticLoopReasoning}>
          {visibleNarrativeEvents.map((event) => (
            <div
              key={event.key}
              className={styles.agenticLoopNarrativeParagraph}
              data-tone={narrativeTone(event.eventType)}
            >
              <MarkdownText
                text={event.narrative}
                streaming={
                  !settledDelivery && event.streaming === true && run?.status === "running"
                }
              />
            </div>
          ))}
        </div>
      )}

      {proseStream.active && proseStream.text.trim() !== "" && (
        <section
          className={styles.agentRunProseStream}
          aria-label={WORKBENCH.agentRunProseStreamLabel}
        >
          <p className={styles.agentRunProseStreamText}>{proseStream.text}</p>
          <span className={styles.agentRunProseStreamHint}>
            {WORKBENCH.agentRunProseStreamUnsaved}
          </span>
        </section>
      )}

      {activityText && (
        <div
          className={
            activityHasMotion
              ? styles.agenticLoopActivityLine
              : styles.agenticLoopActivityLineStatic
          }
          aria-live="polite"
        >
          {activityHasMotion && (
            <Loader2 className={styles.spinnerIcon} size={13} aria-hidden="true" />
          )}
          <span>{activityText}</span>
        </div>
      )}

      {/* 46 §9.5（第 4 条）：进行中时长只报真实墙钟事实；5 秒内不显示，非进行中状态不渲染。 */}
      {elapsedSeconds !== null && (
        <div className={styles.agenticLoopActivityLineStatic}>
          {WORKBENCH.agentRunElapsedLabel(elapsedSeconds)}
        </div>
      )}

      {showDialogueStatusMeta && (
        <div className={styles.agenticLoopStatusMeta}>
          {/* 非终态常驻脉冲：作者一眼可辨"仍在执行"；终态消失。 */}
          {!runIsTerminal && (
            <span className={styles.agentRunStatusPulse} data-animated="true" aria-hidden="true" />
          )}
          {statusLabel && (
            <span className={styles.agenticLoopStatusChip} data-status={statusTone}>
              {statusLabel}
            </span>
          )}
          <span>
            {isQualityRevisionRun
              ? WORKBENCH.qualityRevisionRunLabel
              : WORKBENCH.agentRunInlineTitle}
          </span>
          {run?.run_mode === "durable" && (
            <span className={styles.agenticLoopStatusChip}>
              {run.recovered ? WORKBENCH.agentRunRecoveredLabel : WORKBENCH.agentRunDurableLabel}
            </span>
          )}
          {statusSummary && <span>{statusSummary}</span>}
          {progressParts.length > 0 && (
            <span className={styles.agenticLoopProgressLine}>{progressParts.join(" · ")}</span>
          )}
        </div>
      )}

      {compactionView !== null && (
        <TranscriptCompactionNotice
          view={compactionView}
          expanded={compactionExpanded}
          copy={TRANSCRIPT_COMPACTION_COPY}
          onToggle={() => setCompactionExpanded((previous) => !previous)}
          onOpenHistory={
            compactionHistoryTarget && onOpenHistory
              ? () => onOpenHistory(compactionHistoryTarget)
              : undefined
          }
        />
      )}
    </div>
  );
}

function AuthorActionReceipt({ run }: { run: AgentRunStateData }) {
  const trigger = run.trigger;
  if (trigger?.kind !== "author_action" || trigger.action_type !== "revise_from_findings") {
    return null;
  }

  const findingCount = trigger.quality_finding_refs?.length ?? 0;

  return (
    <div className={styles.authorActionReceipt} aria-label={WORKBENCH.qualityRevisionReceiptSource}>
      <span className={styles.authorActionReceiptMark} aria-hidden="true">
        <Check size={13} />
      </span>
      <span className={styles.authorActionReceiptText}>
        <span className={styles.authorActionReceiptTitle}>
          {WORKBENCH.qualityRevisionReceipt(findingCount)}
        </span>
        <span className={styles.authorActionReceiptSource}>
          {WORKBENCH.qualityRevisionReceiptSource}
        </span>
      </span>
    </div>
  );
}

interface AgentRunControlDockProps {
  run: AgentRunStateData;
  events: AgentEventData[];
  canPause: boolean;
  canResume: boolean;
  canCancel: boolean;
  // DS03 状态矩阵：live=可实时命令；dead=已失活（bounded 走重新发起、durable 走
  // 检查点口径）；unknown=liveness 尚未确认，不给可提交动作。
  runtimeAuthority: AgentRunRuntimeAuthority;
  awaitingInput: boolean;
  commandInFlight: boolean;
  noticeText?: string | null;
  hasSteerInput?: boolean;
  modelQuestionInputMode?: AgentRunInputMode;
  onCommand: (command: AgentCommand) => void;
  onRequestCancel: () => void;
  onRestartTask: () => void;
  onWriterTimeoutRetry?: () => void;
  // B31 §6.2 Q01 ②：作者与停等坞交互 = 与该 run 的最近交互（本地 focused run）。
  onInteract?: () => void;
}

export function AgentRunControlDock({
  run,
  events,
  canPause,
  canResume,
  canCancel,
  runtimeAuthority,
  awaitingInput,
  commandInFlight,
  noticeText = null,
  hasSteerInput = false,
  modelQuestionInputMode,
  onCommand,
  onRequestCancel,
  onRestartTask,
  onWriterTimeoutRetry,
  onInteract,
}: AgentRunControlDockProps) {
  const reasoningFlow = agentRunReasoningFlow(events);
  const totalStepCount = Math.max(
    reasoningFlow.planSteps.length,
    run.current_activity?.total_steps ?? 0,
  );
  const rawCompletedSteps = Math.max(
    reasoningFlow.planSteps.filter((step) => step.status === "done").length,
    run.completed_step_refs?.length ?? 0,
    run.current_activity?.completed_steps ?? 0,
  );
  const doneStepCount = Math.min(rawCompletedSteps, totalStepCount);
  const pendingArtifactCount = run.pending_artifact_refs?.length ?? 0;
  const progressParts = [
    totalStepCount > 0
      ? WORKBENCH.agenticLoopProgressStep(doneStepCount, totalStepCount)
      : rawCompletedSteps > 0
        ? WORKBENCH.agenticLoopCompletedSteps(rawCompletedSteps)
        : null,
    pendingArtifactCount > 0 ? WORKBENCH.agenticLoopProgressPending(pendingArtifactCount) : null,
  ].filter((part): part is string => part !== null);
  const statusLabel =
    WORKBENCH.agentRunStatusLabels[run.status] ?? displayName("run_status", run.status);
  const isQualityRevisionRun =
    run.trigger?.kind === "author_action" && run.trigger.action_type === "revise_from_findings";
  const structuralDetail =
    progressParts.length > 0
      ? progressParts.join(" · ")
      : isQualityRevisionRun
        ? WORKBENCH.agentRunDockBoundToRevision
        : WORKBENCH.agentRunStatus(statusLabel);
  const isPausing = run.status === "pausing";
  const isCancelling = run.status === "cancelling";
  const runtimeDead = runtimeAuthority === "dead";
  const runtimeUnknown = runtimeAuthority === "unknown";
  const writerTimeoutAwaiting = awaitingInput && awaitingAuthorWriterTimeout(events);
  const budgetShortfallAwaiting = awaitingInput && awaitingAuthorBudgetShortfall(events);
  const writerTimeoutRetryDisabled = runtimeAuthority !== "live" || commandInFlight;
  const isExpiredBounded = runtimeDead && run.run_mode !== "durable";
  const isDeadDurableCheckpoint = runtimeDead && run.run_mode === "durable";
  const primaryCommand: AgentCommand = canResume ? "resume" : "pause";
  const primaryLabel = isCancelling
    ? WORKBENCH.agentRunCommandProcessing
    : isPausing
      ? WORKBENCH.agentRunPausing
      : canResume
        ? WORKBENCH.agentRunResume
        : WORKBENCH.agentRunPause;
  const primaryDisabled = isPausing || isCancelling || commandInFlight || (!canPause && !canResume);
  const primaryActionClassName = [
    styles.agentRunDockPrimaryAction,
    canResume && !hasSteerInput ? styles.agentRunDockPrimaryActionEmphasis : "",
  ].join(" ");
  const pulseIsAnimated = !runtimeDead && MOTION_AGENT_RUN_STATUSES.has(run.status);
  const dockTitle = isExpiredBounded
    ? WORKBENCH.agentRunExpiredTitle
    : isQualityRevisionRun
      ? WORKBENCH.qualityRevisionDockTitle(statusLabel)
      : WORKBENCH.agentRunDockTitle(statusLabel);
  const dockDetail = isExpiredBounded
    ? WORKBENCH.agentRunExpiredDetail
    : isDeadDurableCheckpoint
      ? WORKBENCH.agentRunCheckpointNoLiveControl
      : runtimeUnknown
        ? WORKBENCH.agentRunAuthorityUnknownDetail
        : structuralDetail;

  return (
    <section
      className={styles.agentRunControlDock}
      aria-label={WORKBENCH.agentRunControlsLabel}
      onClickCapture={() => onInteract?.()}
    >
      <details className={styles.agentRunDockDetails}>
        <summary
          className={styles.agentRunDockSummary}
          aria-label={WORKBENCH.agentRunDockDetailsToggle}
        >
          <span
            className={styles.agentRunStatusPulse}
            data-animated={pulseIsAnimated ? "true" : undefined}
            aria-hidden="true"
          />
          <span className={styles.agentRunDockStatusText} aria-live="polite">
            <span className={styles.agentRunDockStatusTitle}>{dockTitle}</span>
            <span className={styles.agentRunDockStatusDetail}>{dockDetail}</span>
          </span>
          <ChevronDown className={styles.agentRunDockChevron} size={16} aria-hidden="true" />
        </summary>
        <div className={styles.agentRunDockExpanded}>
          {isQualityRevisionRun && <span>{WORKBENCH.agentRunDockBoundToRevision}</span>}
          {progressParts.length > 0 && <span>{progressParts.join(" · ")}</span>}
          {run.provider_usage &&
            (run.provider_usage.consumed > 0 || run.provider_usage.reserved > 0) && (
              <span>
                {WORKBENCH.agentRunProviderUsage(
                  run.provider_usage.consumed,
                  run.provider_usage.reserved,
                  run.provider_usage.available,
                )}
              </span>
            )}
          {run.run_mode === "durable" && (
            <span>
              {run.recovered ? WORKBENCH.agentRunRecoveredLabel : WORKBENCH.agentRunDurableLabel}
            </span>
          )}
        </div>
      </details>

      {noticeText && (
        <div role="status" className={styles.agentRunDockNotice}>
          {noticeText}
        </div>
      )}

      <div
        className={
          isExpiredBounded || awaitingInput
            ? styles.agentRunDockActionsFlex
            : styles.agentRunDockActions
        }
      >
        {isExpiredBounded ? (
          <button
            type="button"
            className={styles.agentRunDockPrimaryAction}
            onClick={onRestartTask}
          >
            <Play size={15} aria-hidden="true" />
            <span>{WORKBENCH.agentRunRestartTask}</span>
          </button>
        ) : isDeadDurableCheckpoint ? (
          <button
            type="button"
            className={styles.agentRunDockPrimaryAction}
            onClick={onRestartTask}
          >
            <Play size={15} aria-hidden="true" />
            <span>{WORKBENCH.agentRunRestartTask}</span>
          </button>
        ) : awaitingInput ? (
          <>
            {modelQuestionInputMode !== "answer_question" && (
              <span className={styles.agentRunDockAwaitingHint}>
                {budgetShortfallAwaiting
                  ? WORKBENCH.agentRunBudgetShortfallHint
                  : writerTimeoutAwaiting
                    ? WORKBENCH.agentRunWriterTimeoutHint
                    : modelQuestionInputMode === "new_discussion"
                      ? WORKBENCH.authorQuestionUseSourceHint
                      : WORKBENCH.agentRunAwaitingInputHint}
              </span>
            )}
            {writerTimeoutAwaiting && onWriterTimeoutRetry && (
              <button
                type="button"
                className={[
                  styles.agentRunDockPrimaryAction,
                  styles.agentRunDockPrimaryActionEmphasis,
                ].join(" ")}
                disabled={writerTimeoutRetryDisabled}
                onClick={onWriterTimeoutRetry}
              >
                <RotateCcw size={15} aria-hidden="true" />
                <span>{WORKBENCH.agentRunWriterTimeoutRetry}</span>
              </button>
            )}
            <button
              type="button"
              className={styles.agentRunDockTerminateAction}
              title={WORKBENCH.agentRunTerminateTitle}
              disabled={!canCancel || isCancelling || commandInFlight}
              onClick={onRequestCancel}
            >
              <CircleX size={15} aria-hidden="true" />
              <span>{WORKBENCH.agentRunTerminate}</span>
            </button>
          </>
        ) : (
          <>
            <button
              type="button"
              className={primaryActionClassName}
              disabled={primaryDisabled}
              onClick={() => onCommand(primaryCommand)}
            >
              {isPausing || isCancelling ? (
                <Loader2 className={styles.spinnerIcon} size={15} aria-hidden="true" />
              ) : canResume ? (
                <Play size={15} aria-hidden="true" />
              ) : (
                <Pause size={15} aria-hidden="true" />
              )}
              <span>{primaryLabel}</span>
            </button>
            <button
              type="button"
              className={styles.agentRunDockTerminateAction}
              title={WORKBENCH.agentRunTerminateTitle}
              disabled={!canCancel || isCancelling || commandInFlight}
              onClick={onRequestCancel}
            >
              <CircleX size={15} aria-hidden="true" />
              <span>{WORKBENCH.agentRunTerminate}</span>
            </button>
          </>
        )}
      </div>
    </section>
  );
}

/**
 * B31 §6.2 Q02/Q05：主输入归属提示。
 * - 可确定性 steer：显示「将发给哪个任务」（多 live run 时），否则沿用现有提示。
 * - 不可确定性 steer（歧义/其它 run 有未答问题）：显示可见提示；多 live run 歧义时
 *   提供真实任务选择入口（点击只更新本地 focused run，不改写任何 run 事实）。
 */
export function AgentRunInputRoutingAids({
  presentation,
  onSelectRun,
}: {
  presentation: AgentRunInputPresentation;
  onSelectRun: (runId: string) => void;
}) {
  if (presentation.canSteer) {
    return (
      <div className={styles.agentRunComposerContext}>
        <span className={styles.agentRunComposerLabel}>
          {WORKBENCH.agentRunWorkspaceInputLabel}
        </span>
        <span className={styles.agentRunComposerHint}>
          {presentation.steerTargetGoalText !== null
            ? WORKBENCH.agentRunWorkspaceInputTarget(presentation.steerTargetGoalText)
            : WORKBENCH.agentRunWorkspaceInputHint}
        </span>
      </div>
    );
  }
  if (presentation.noticeKind === null) return null;
  const noticeText =
    presentation.noticeKind === "question"
      ? WORKBENCH.agentRunWorkspaceInputQuestionNotice
      : presentation.noticeKind === "unconfirmed"
        ? WORKBENCH.agentRunWorkspaceInputUnconfirmedNotice
        : WORKBENCH.agentRunWorkspaceInputAmbiguousNotice;
  return (
    <div className={styles.agentRunInputRoutingNotice} role="status">
      <span>{noticeText}</span>
      {presentation.showRunSelector && (
        <div
          className={styles.agentRunInputRunSelector}
          role="group"
          aria-label={WORKBENCH.agentRunWorkspaceInputRunSelectorLabel}
        >
          {presentation.selectorRuns.map((run) => (
            <button
              key={run.run_id}
              type="button"
              className={styles.btnSecondary}
              onClick={() => onSelectRun(run.run_id)}
            >
              {run.goal_text.trim() !== "" ? run.goal_text : WORKBENCH.agentRunUserFacingName}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}

function isConnectivityFailure(detail: string): boolean {
  const normalized = detail.toLowerCase();
  return (
    normalized.includes("load failed") ||
    normalized.includes("failed to fetch") ||
    normalized.includes("networkerror") ||
    normalized.includes("fetch")
  );
}

function modelProviderDraftFromState(state: ModelProviderRuntimeState): ModelProviderDraft {
  const option = providerOption(state.options, state.selectedProvider);
  const stored = state.selectedProvider
    ? (state.stored.providers[state.selectedProvider] ?? {})
    : {};

  return {
    // 后端没有可识别 provider 时保持未选择态，不把缺失输入伪装成某个 provider。
    provider: state.selectedProvider ?? "",
    model: stored.model ?? option?.model ?? "",
    endpoint: stored.endpoint ?? option?.endpoint ?? "",
    apiKey: "",
    apiKeyConfigured: Boolean(stored.api_key_configured ?? option?.api_key_configured),
    clearApiKey: false,
    thinking: stored.thinking ?? "disabled",
    reasoningEffort: normalizeReasoningEffort(stored.reasoning_effort),
    purposeModels: { ...(stored.purpose_models ?? {}) },
  };
}

function modelProviderDraftForProvider(
  state: ModelProviderRuntimeState | null,
  provider: ProviderId,
): ModelProviderDraft {
  const option = state ? providerOption(state.options, provider) : undefined;
  const stored = state?.stored.providers[provider] ?? {};

  return {
    provider,
    model: stored.model ?? option?.model ?? "",
    endpoint: stored.endpoint ?? option?.endpoint ?? "",
    apiKey: "",
    apiKeyConfigured: Boolean(stored.api_key_configured ?? option?.api_key_configured),
    clearApiKey: false,
    thinking: stored.thinking ?? "disabled",
    reasoningEffort: normalizeReasoningEffort(stored.reasoning_effort),
    purposeModels: { ...(stored.purpose_models ?? {}) },
  };
}

function modelProviderDraftHasInvalidEndpoint(
  draft: ModelProviderDraft,
  state: ModelProviderRuntimeState | null,
): boolean {
  const option = state ? providerOption(state.options, draft.provider) : undefined;
  return Boolean(option?.supports_endpoint) && !isValidProviderEndpoint(draft.endpoint);
}

function errorDetail(error: unknown): string | null {
  if (error instanceof Error && error.message.trim()) return error.message.trim();
  if (typeof error === "string" && error.trim()) return error.trim();
  return null;
}

type WorkLifecycleDialog =
  | { mode: "create"; title: string; error: string | null; submitting: boolean }
  | { mode: "rename"; work: WorkDto; title: string; error: string | null; submitting: boolean }
  | { mode: "discard"; work: WorkDto; error: string | null; submitting: boolean };

type InitialWorkBootstrap = {
  availableWorks: WorkDto[];
  initialId: string;
};

type WorkbenchGlobal = typeof globalThis & {
  __aiNovelInitialWorkBootstrapPromise?: Promise<InitialWorkBootstrap> | null;
};

async function resolveInitialWorkBootstrap(): Promise<InitialWorkBootstrap> {
  const bootstrapGlobal = globalThis as WorkbenchGlobal;
  if (!bootstrapGlobal.__aiNovelInitialWorkBootstrapPromise) {
    bootstrapGlobal.__aiNovelInitialWorkBootstrapPromise = (async () => {
      let availableWorks = await listWorks();
      let initialId = pickInitialWorkId(availableWorks, await getLastOpenedWorkId());
      if (!initialId) {
        const created = await ensureInitialWork({ title: WORKBENCH.unnamedWorkTitle });
        availableWorks = [created, ...availableWorks];
        initialId = created.id;
      }

      return { availableWorks, initialId };
    })().finally(() => {
      bootstrapGlobal.__aiNovelInitialWorkBootstrapPromise = null;
    });
  }

  return bootstrapGlobal.__aiNovelInitialWorkBootstrapPromise;
}

export function WorkspaceChat() {
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [composerDrafts, setComposerDrafts] = useState<ComposerDrafts>({});
  const [selectedPlanSteps, setSelectedPlanSteps] = useState<Record<string, string[]>>({});
  const [loading, setLoading] = useState(false);
  const [isPanelOpen, setIsPanelOpen] = useState(false);
  // CP4c rail：审读报告待处置数（TENTATIVE 报告的未处置偏离项；无报告为 0）
  const [llmConnected, setLlmConnected] = useState<boolean | null>(null);
  const [llmModel, setLlmModel] = useState<string>("");
  const [llmMessage, setLlmMessage] = useState<string>("");
  const [modelProviderState, setModelProviderState] = useState<ModelProviderRuntimeState | null>(
    null,
  );
  const [modelProviderDialogOpen, setModelProviderDialogOpen] = useState(false);
  const [modelProviderDraft, setModelProviderDraft] = useState<ModelProviderDraft>({
    // 不预设 provider：打开对话框时从后端 runtime state 填充。
    provider: "",
    model: "",
    endpoint: "",
    apiKey: "",
    apiKeyConfigured: false,
    clearApiKey: false,
    thinking: "disabled",
    reasoningEffort: "",
    purposeModels: {},
  });
  const [modelProviderSaving, setModelProviderSaving] = useState(false);
  const [modelProviderTesting, setModelProviderTesting] = useState(false);
  const [modelProviderMessage, setModelProviderMessage] = useState<string | null>(null);
  const [modelProviderModels, setModelProviderModels] = useState<ProviderModelOption[]>([]);
  const [modelProviderModelsLoading, setModelProviderModelsLoading] = useState(false);
  const [modelProviderModelsMessage, setModelProviderModelsMessage] = useState<string | null>(null);
  const [activeSessionId, setActiveSessionId] = useState<string | null>(null);
  const [sessions, setSessions] = useState<WorkSessionDto[]>([]);
  const [sessionSearch, setSessionSearch] = useState("");
  const [sessionSearchHits, setSessionSearchHits] = useState<SessionSearchHit[]>([]);
  const [highlightedTurnId, setHighlightedTurnId] = useState<string | null>(null);
  const [readOnlySession, setReadOnlySession] = useState<WorkSessionDto | null>(null);
  const [readOnlySourceTurnRef, setReadOnlySourceTurnRef] = useState<string | null>(null);
  const [transcriptPage, setTranscriptPage] = useState<SessionTranscriptPageInfo | null>(null);
  const [olderTranscriptLoading, setOlderTranscriptLoading] = useState(false);
  const [creatingSession, setCreatingSession] = useState(false);
  const [branchingSession, setBranchingSession] = useState(false);
  const [resumePendingAdoptions, setResumePendingAdoptions] = useState<ArtifactEntry[]>([]);
  const [resumeResolvedAdoptions, setResumeResolvedAdoptions] = useState<ArtifactEntry[]>([]);
  const [transcriptRestored, setTranscriptRestored] = useState(false);
  const [works, setWorks] = useState<WorkDto[]>([]);
  const [workMenuOpen, setWorkMenuOpen] = useState(false);
  const [workSwitchingId, setWorkSwitchingId] = useState<string | null>(null);
  const [workDialog, setWorkDialog] = useState<WorkLifecycleDialog | null>(null);
  const [assistantDisplayName, setAssistantDisplayNameState] = useState<string>(
    DEFAULT_ASSISTANT_DISPLAY_NAME,
  );
  const [assistantNameDialogOpen, setAssistantNameDialogOpen] = useState(false);
  const [assistantNameDraft, setAssistantNameDraft] = useState("");
  const [assistantNameSaving, setAssistantNameSaving] = useState(false);
  const [assistantNameError, setAssistantNameError] = useState<string | null>(null);
  const [traceDialog, setTraceDialog] = useState<{
    turnId: string;
    summary: TraceSummaryView;
  } | null>(null);
  const [editDialog, setEditDialog] = useState<
    | ({
        turnResult: TurnResult;
        action: AvailableAction;
        submitting: boolean;
        failed: boolean;
      } & (
        | { mode: "text"; text: string }
        | {
            mode: "items";
            scope: "target_segments" | "whole_chapter";
            items: Array<{ item_id: string; title: string; body: string }>;
          }
      ))
    | null
  >(null);
  const [discardDialog, setDiscardDialog] = useState<{
    turnResult: TurnResult;
    action: AvailableAction;
  } | null>(null);
  const editSubmitting = editDialog?.submitting ?? false;
  const editHasContent =
    editDialog?.mode === "items"
      ? editDialog.items.length > 0 && editDialog.items.every((item) => item.body.trim() !== "")
      : editDialog?.mode === "text" && editDialog.text.trim() !== "";
  const [terminationTargetId, setTerminationTargetId] = useState<string | null>(null);
  const [selectedFindingIdsMap, setSelectedFindingIdsMap] = useState<Record<string, string[]>>({});
  const [revisionSubmittingTurnId, setRevisionSubmittingTurnId] = useState<string | null>(null);
  const [selectedCandidateItemIds, setSelectedCandidateItemIds] = useState<Record<string, string>>(
    {},
  );
  const [agentRunStates, setAgentRunStates] = useState<Record<string, AgentRunStateData>>({});
  // DS03：命令失败以单一内联 system status 呈现（按 run/command/reason 去重、
  // 可被下一次成功清除），不追加 assistant 气泡；pending 期间防连击。
  const [agentCommandNotice, setAgentCommandNotice] = useState<{
    runId: string;
    command: string;
    reason: string;
  } | null>(null);
  const [agentCommandInFlight, setAgentCommandInFlight] = useState(false);
  const [agentEvents, setAgentEvents] = useState<AgentEventData[]>([]);
  // E1：每 run 已见最大事件 sequence（断线重连后检测缺口并补拉）。
  const agentEventMaxSequenceRef = useRef<Map<string, number>>(new Map());
  // B31 §6.2 Q01：作者最近交互过的 run（点击结果/停等坞、提交 steer、显式回复问题）。
  // 不使用 visibleAgentRunMap/广播到达序作为语义依据。
  const [focusedAgentRunId, setFocusedAgentRunId] = useState<string | null>(null);
  // B31 §6.2 Q01 ③：客户端语义活动时间——只记录真实活动（agent_event/turn_result），
  // 不记录恢复广播到达序。
  const [agentRunLastEventAt, setAgentRunLastEventAt] = useState<Record<string, number>>({});
  const [agentRunActivityLoading, setAgentRunActivityLoading] = useState<Record<string, boolean>>(
    {},
  );
  const [agentRunActivityLoaded, setAgentRunActivityLoaded] = useState<Record<string, boolean>>({});
  const [pendingAgentRunAnchors, setPendingAgentRunAnchors] = useState<
    Record<string, PendingAgentRunAnchor>
  >({});

  // Connect to Zustand Global Store with selectors for stability
  const handleTurnResultRef = useRef<(result: TurnResult) => void>(() => {});
  useEffect(() => {
    handleTurnResultRef.current = handleTurnResult;
  });
  const socketConnected = useAppStore((state) => state.socketConnected);
  const setSocketConnected = useAppStore((state) => state.setSocketConnected);
  const context = useAppStore((state) => state.context);
  const composerScope = { workId: context.workId, sessionId: activeSessionId };
  const composerDraft = composerDraftForScope(composerDrafts, composerScope);
  const { text: inputText, choice: composerChoice } = composerDraft;
  function updateCurrentComposerDraft(update: (current: ComposerDraft) => ComposerDraft) {
    setComposerDrafts((previous) => updateComposerDraft(previous, composerScope, update));
  }
  function setComposerChoice(choice: ComposerChoice | null) {
    updateCurrentComposerDraft((current) => ({ ...current, choice }));
  }
  function consumeComposerDraft() {
    updateCurrentComposerDraft((current) =>
      current === composerDraft ? { text: "", choice: null } : current,
    );
  }
  function restoreComposerDraft(submitted: ComposerDraft) {
    updateCurrentComposerDraft((current) => restoreUnsentComposerDraft(current, submitted));
  }
  const queryClient = useQueryClient();
  const archiveChannel = useAppStore((state) => state.channel);
  const { data: reviewPendingCount = 0 } = useQuery({
    queryKey: reviewReportQueryKey(context.workId, activeSessionId),
    queryFn: () => getReviewReport(archiveChannel!, context.workId!, activeSessionId),
    enabled: Boolean(socketConnected && archiveChannel && context.workId && activeSessionId),
    select: (view) =>
      (view.report?.findings ?? []).filter((finding) => !finding.disposition).length,
  });
  const { data: pendingAdoptionTurns = [] } = useQuery({
    queryKey: pendingAdoptionQueryKey(context.workId, activeSessionId),
    queryFn: async () =>
      pendingAdoptionTurnResults(await getSessionSnapshot(context.workId!, activeSessionId!)),
    enabled: Boolean(context.workId && activeSessionId && !readOnlySession),
    staleTime: Infinity,
  });
  const longRun = useAppStore((state) => state.longRun);
  const setContext = useAppStore((state) => state.setContext);
  const setChannel = useAppStore((state) => state.setChannel);
  const setMode = useAppStore((state) => state.setMode);
  const setLongRun = useAppStore((state) => state.setLongRun);

  const channelRef = useRef<Channel | null>(null);
  const sessionTopbarRef = useRef<HTMLDetailsElement | null>(null);

  // B75：会话弹层支持点击外部/Esc 关闭（键盘焦点回到 summary 触发器）。
  useEffect(() => {
    const details = sessionTopbarRef.current;
    if (!details) return undefined;
    return installDetailsDismiss(details, document);
  }, []);

  const socketRef = useRef<ReturnType<typeof createSocket> | null>(null);
  const chatAreaRef = useRef<HTMLDivElement>(null);
  const mainInputRef = useRef<HTMLTextAreaElement | null>(null);
  const chatPinnedToBottomRef = useRef(true);
  const chatMessageCountRef = useRef(0);
  const resumeRestoredTranscriptRef = useRef(false);
  const connectionTokenRef = useRef(0);
  const openWorkRef = useRef<(work: WorkDto) => Promise<void>>(() => Promise.resolve());
  const currentWorkRef = useRef<WorkDto | null>(null);
  const previousWorkRef = useRef<WorkDto | null>(null);
  const activeConnectionRef = useRef<{ token: number; workId: string | null }>({
    token: 0,
    workId: null,
  });
  const startupRetryRef = useRef<number | null>(null);
  const activeSessionIdRef = useRef<string | null>(null);
  const visibleTranscriptSessionIdRef = useRef<string | null>(null);
  const activeResultRevisionRef = useRef(0);
  const modelProviderModelsRequestRef = useRef(0);

  const refreshLlmHealth = useCallback(async () => {
    try {
      const data = await getProviderHealth();
      setLlmConnected(data.connected);
      setLlmModel(providerHealthName(data));
      setLlmMessage(data.message ?? "");
      return data;
    } catch {
      setLlmConnected(false);
      setLlmMessage(WORKBENCH.modelDisconnectedTitle);
      return null;
    }
  }, []);

  // Check LLM connection status and apply persisted provider settings.
  useEffect(() => {
    const checkLlm = async () => {
      await refreshLlmHealth();
    };

    const initializeProvider = async () => {
      try {
        const state = await loadAndSyncModelProviderState();
        setModelProviderState(state);
        setModelProviderDraft(modelProviderDraftFromState(state));
      } catch {
        setModelProviderMessage(WORKBENCH.modelProviderLoadFailure);
      } finally {
        await checkLlm();
      }
    };

    void initializeProvider();
    const interval = setInterval(checkLlm, 30_000);
    return () => clearInterval(interval);
  }, [refreshLlmHealth]);

  function agentRunActivityKey(result: TurnResult): string | null {
    const turnId = result.turn_id;
    const runId = turnResultAgentRunId(result);
    if (!turnId || !runId) return null;
    return `${turnId}:${runId}`;
  }

  // run 级幂等键（独立 key 空间，避免与 turn_result 补水键冲突）。
  function standaloneAgentRunActivityKey(runId: string): string {
    return `agent-run:${runId}`;
  }

  function agentRunActivityAgentRun(
    activity: { agent_runs?: Record<string, unknown>[] },
    runId: string | null,
  ): Record<string, unknown> | null {
    const agentRuns = Array.isArray(activity.agent_runs) ? activity.agent_runs : [];
    if (agentRuns.length === 0) return null;
    return selectAgentRunActivitySummary(agentRuns, runId);
  }

  function agentRunActivityEvents(
    activity: { agent_runs?: Record<string, unknown>[] },
    runId: string | null,
  ): AgentEventData[] {
    const agentRun = agentRunActivityAgentRun(activity, runId);
    const events = agentRun?.events;
    return Array.isArray(events) ? events.filter(isAgentEventData) : [];
  }

  // 有无业务 TurnResult 都消费同一事件视图；HTTP 与 WS 不持有平行副本。
  function agentRunActivityEventsFor(runId: string): AgentEventData[] {
    return agentRunEventsFor(agentEvents, runId);
  }

  async function hydrateAgentRunActivityForTurn(result: TurnResult) {
    const workId = context.workId;
    const sessionId = visibleTranscriptSessionIdRef.current;
    const connection = activeConnectionRef.current;
    const key = agentRunActivityKey(result);
    const queryTurn = agentRunActivityQueryTurn(result);
    if (!workId || workId === "lobby" || !sessionId || !queryTurn || !key) return;
    if (agentRunActivityLoaded[key] || agentRunActivityLoading[key]) return;

    setAgentRunActivityLoading((prev) => ({ ...prev, [key]: true }));

    try {
      const activity = await getTurnAgentRunActivity(workId, sessionId, queryTurn);
      if (!isCurrentWorkConnection(activeConnectionRef.current, connection)) return;
      if (visibleTranscriptSessionIdRef.current !== sessionId) return;

      const runId = turnResultAgentRunId(result);
      const agentRun = agentRunActivityAgentRun(activity, runId);
      if (!agentRun || agentRun.work_id !== workId || agentRun.session_id !== sessionId) return;
      // HTTP 直接供应持久运行事实；事件仍入唯一事件视图，业务摘要不承载运行字段。
      const statePayload = { ...agentRun };
      delete statePayload.events;
      delete statePayload.event_count;
      delete statePayload.provider_run_count;
      delete statePayload.runtime_live;
      const state = parseAgentRunState(statePayload);
      if (!state) return;
      const events = agentRunActivityEvents(activity, runId);
      setAgentEvents((prev) => mergeAgentRunEvents(prev, events));
      setAgentRunStates((prev) => ({
        ...prev,
        [state.run_id]: mergeAgentRunRuntimeState(prev[state.run_id], state),
      }));
      setAgentRunActivityLoaded((prev) => ({ ...prev, [key]: true }));
    } catch {
      // AgentRun activity is supplementary author-safe detail; the turn result remains usable.
    } finally {
      setAgentRunActivityLoading((prev) => ({ ...prev, [key]: false }));
    }
  }

  function handleTurnResult(result: TurnResult) {
    const workId = activeConnectionRef.current.workId;
    const sessionId = activeSessionIdRef.current;
    if (
      !workId ||
      !result ||
      result.work_id !== workId ||
      !result.session_id ||
      !result.turn_id ||
      !result.interaction_id
    )
      return;

    // ADR-0016：作品级只读投影刷新不依赖当前正在查看哪一个会话。
    if (
      result.projection_refs?.some((ref) =>
        [
          "reading_projection_root",
          "reading_projection_toc",
          "reading_projection_chapter",
          "reader_recap",
        ].includes(ref.projection_type),
      )
    ) {
      void queryClient.invalidateQueries({ queryKey: readingProjectionQueryKey(workId) });
    }

    // AU03/B46：活动会话的运行与当前可见历史是不同所有权。
    if (result.session_id !== sessionId) return;
    activeResultRevisionRef.current += 1;
    const visible = visibleTranscriptSessionIdRef.current === sessionId;
    if (visible) {
      setMessages((prev) => upsertAssistantTurnResultMessage(prev, result));
      // A committed reoffer replaces the existing pending source, not the artifact.
      const reoffers = (result.adoption_state?.pending ?? []).filter(
        (entry) => entry.source_turn_ref === result.turn_id,
      );
      if (reoffers.length > 0) {
        setResumePendingAdoptions((previous) => [
          ...reoffers,
          ...previous.filter(
            (entry) => !reoffers.some((offer) => offer.artifact_id === entry.artifact_id),
          ),
        ]);
      }
    }
    const resultAgentRunState = stateFromTurnResult(result);
    if (resultAgentRunState) {
      setAgentRunStates((prev) => ({
        ...prev,
        [resultAgentRunState.run_id]: mergeAgentRunRuntimeState(
          prev[resultAgentRunState.run_id],
          resultAgentRunState,
        ),
      }));
      // B31 §6.2 Q01 ③：真实结果到达 = 该 run 的语义活动时间（不用恢复广播序）。
      const activityAt = Date.now();
      setAgentRunLastEventAt((prev) => ({ ...prev, [resultAgentRunState.run_id]: activityAt }));
    }
    setLoading(false);
    if (visible) void hydrateAgentRunActivityForTurn(result);
  }

  // 恢复消息只用于定位对应运行；持久 activity 汇入独立运行视图，
  // 回执/分页快照替换消息不会清除事件。查询仍由 loaded/loading 控制，
  // 不把查询状态写入业务结果，也不因普通重渲染重新调用 Provider。
  useEffect(() => {
    // 异步调度避免在 effect 内同步 setState；hydrate 自身通过 loaded/loading map 幂等。
    const timer = window.setTimeout(() => {
      for (const message of messages) {
        const turnResult = message.turnResult;
        if (message.role !== "assistant" || !turnResult?.agent_run?.run_id) continue;
        void hydrateAgentRunActivityForTurn(turnResult);
      }
    }, 0);
    return () => window.clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [messages]);

  function handleTaskState(state: TaskStateData) {
    if (state.phase === "RUNNING" || state.phase === "RESUMING") {
      setLongRun({
        status: "running",
        budgetUsed: typeof state.progress === "number" ? state.progress : longRun.budgetUsed,
      });
      return;
    }

    if (state.phase === "CHECKPOINT") {
      setLongRun({
        status: "checkpoint",
        budgetUsed: typeof state.progress === "number" ? state.progress : longRun.budgetUsed,
        checkpointReason: state.step ?? null,
      });
      return;
    }

    if (state.phase === "FAILED") {
      setLongRun({
        status: "failed",
        checkpointReason: state.step ?? "任务失败",
      });
      return;
    }

    if (state.phase === "COMPLETED" || state.phase === "CANCELLED") {
      setLongRun({
        status: "completed",
        budgetUsed: typeof state.progress === "number" ? state.progress : longRun.budgetUsed,
        checkpointReason: null,
      });
    }
  }

  function closeWorkspaceConnection() {
    if (channelRef.current) {
      channelRef.current.leave();
      channelRef.current = null;
    }
    if (socketRef.current) {
      socketRef.current.disconnect();
      socketRef.current = null;
    }
    setChannel(null);
    setSocketConnected(false);
  }

  function resetWorkScopedRuntime() {
    activeSessionIdRef.current = null;
    visibleTranscriptSessionIdRef.current = null;
    setLoading(false);
    setActiveSessionId(null);
    setReadOnlySession(null);
    setReadOnlySourceTurnRef(null);
    setTranscriptPage(null);
    setOlderTranscriptLoading(false);
    setCreatingSession(false);
    setBranchingSession(false);
    setSessions([]);
    setSessionSearch("");
    setResumePendingAdoptions([]);
    setResumeResolvedAdoptions([]);
    setTranscriptRestored(false);
    setRevisionSubmittingTurnId(null);
    setEditDialog(null);
    setDiscardDialog(null);
    resumeRestoredTranscriptRef.current = false;
    // AU10 CP1：切换作品时保留 last-known 消息与标题，等 resume 快照到达后
    // 与等量运行时状态一起原子提交；避免「旧内容 → 空白 → 回填」和标题/消息混搭。
    setAgentRunStates({});
    setAgentEvents([]);
    setFocusedAgentRunId(null);
    setAgentRunLastEventAt({});
    setAgentRunActivityLoading({});
    setAgentRunActivityLoaded({});
    setPendingAgentRunAnchors({});
    setAssistantDisplayNameState(DEFAULT_ASSISTANT_DISPLAY_NAME);
    setAssistantNameDraft("");
    setAssistantNameError(null);
  }

  // B13b §4.1 #11：工作台头部当前卷以真实写作坐标为准（服务端优先 TurnResult
  // writing_coordinate.volume_ref，规划态回退 TOC 末卷）。失败时保留旧值/回退「全书」，
  // 绝不伪造「未定卷」。
  async function refreshWritingCoordinate(channel: Channel, workId: string, token: number) {
    try {
      const coordinate = await getWritingCoordinate(channel, workId);
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId })) return;
      if (!coordinate?.volume_title) return;
      setContext({
        volumeId: coordinate.volume_ref ?? null,
        volumeTitle: coordinate.volume_title,
      });
    } catch {
      /* 读失败保留旧值；头部回退「全书」 */
    }
  }

  async function openWork(work: WorkDto) {
    const token = connectionTokenRef.current + 1;
    connectionTokenRef.current = token;
    const previousWork = currentWorkRef.current?.id === work.id ? null : currentWorkRef.current;
    activeConnectionRef.current = { token, workId: work.id };
    setWorkSwitchingId(work.id);
    closeWorkspaceConnection();
    resetWorkScopedRuntime();

    let workTitle = work.title;
    let sessionId: string | null = null;
    let activeAssistantDisplayName: string = DEFAULT_ASSISTANT_DISPLAY_NAME;

    try {
      const [displayName, snapshot] = await Promise.all([
        getAssistantDisplayName(work.id),
        resumeWorkspace(work.id),
      ]);
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;

      activeAssistantDisplayName = displayName;
      setAssistantDisplayNameState(displayName);
      setAssistantNameDraft(displayName === DEFAULT_ASSISTANT_DISPLAY_NAME ? "" : displayName);

      const restoredMessages = transcriptToMessages(snapshot.transcript) as ChatMessage[];
      sessionId = snapshot.active_session.id;
      workTitle = snapshot.work.title || workTitle;
      // AU10 CP1：标题与消息同批提交（React 自动批处理），切换过程中不再出现
      // 新标题 + 旧消息 / 空白消息区。
      setContext({
        workId: snapshot.work.id,
        workTitle,
        assistantDisplayName: displayName,
        volumeId: null,
        volumeTitle: null,
        chapterId: null,
        chapterTitle: null,
      });
      activeSessionIdRef.current = sessionId;
      visibleTranscriptSessionIdRef.current = sessionId;
      setActiveSessionId(sessionId);
      setSessions(snapshot.sessions);
      setTranscriptPage(snapshot.transcript_page);
      queryClient.setQueryData(
        pendingAdoptionQueryKey(snapshot.work.id, snapshot.active_session.id),
        pendingAdoptionTurnResults(snapshot),
      );
      setResumePendingAdoptions(snapshotPendingAdoptions(snapshot) as unknown as ArtifactEntry[]);
      setResumeResolvedAdoptions(snapshotResolvedAdoptions(snapshot) as unknown as ArtifactEntry[]);
      setMessages(restoredMessages);
      resumeRestoredTranscriptRef.current = restoredMessages.length > 0;
      setTranscriptRestored(restoredMessages.length > 0);
    } catch (error) {
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;
      const detail = error instanceof Error ? error.message : String(error);
      setMessages([startupFailureMessage(`${WORKBENCH.startupFailureResumeSession}${detail}`)]);
      setSocketConnected(false);
      setWorkSwitchingId(null);
      return;
    }

    if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;

    const socket = createSocket();
    socket.connect();
    socketRef.current = socket;

    const channel = joinWorkspace(socket, `workspace:${work.id}`, {
      work_id: work.id,
      session_id: sessionId,
    });
    channelRef.current = channel;
    setChannel(channel);

    const markDisconnected = () => {
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;
      setSocketConnected(false);
      setLoading(false);
    };

    socket.onClose(markDisconnected);
    socket.onError(markDisconnected);
    channel.onError(markDisconnected);
    channel.onClose(markDisconnected);

    let joinedOnce = false;
    channel
      .join()
      .receive("ok", (response: { work_id?: string; session_id?: string }) => {
        if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id }))
          return;

        const joinedWorkId = response.work_id ?? work.id;
        const joinedSessionId = response.session_id ?? sessionId;
        if (joinedWorkId !== work.id || joinedSessionId !== sessionId) {
          setSocketConnected(false);
          setWorkSwitchingId(null);
          setMessages([
            startupFailureMessage(
              `${WORKBENCH.startupFailureJoinMismatch}work=${joinedWorkId}, session=${joinedSessionId}`,
            ),
          ]);
          closeWorkspaceConnection();
          return;
        }
        if (joinedSessionId) setActiveSessionId(joinedSessionId);
        void setLastOpenedWorkId(joinedWorkId);
        setSocketConnected(true);
        setWorkSwitchingId(null);
        setMessages((prev) => {
          const startupRuntime = deriveWorkspaceRuntimeState({
            connection: { connected: true },
            work: { id: joinedWorkId, title: workTitle },
            session: {
              id: joinedSessionId,
              transcriptRestored: resumeRestoredTranscriptRef.current,
            },
            transcript: prev,
          });
          if (!shouldShowWelcomeMessage(startupRuntime)) return prev;
          return [
            {
              role: "assistant",
              text: WORKBENCH.welcomeMessage,
            },
          ];
        });

        setContext({
          workId: joinedWorkId,
          workTitle,
          assistantDisplayName: activeAssistantDisplayName,
          volumeId: null,
          volumeTitle: null,
        });
        void refreshWritingCoordinate(channel, joinedWorkId, token);
        if (previousWork) {
          previousWorkRef.current = previousWork;
        }
        currentWorkRef.current = { ...work, id: joinedWorkId, title: workTitle };
        if (joinedSessionId) {
          if (joinedOnce) void reconcileRejoinedSession(joinedWorkId, joinedSessionId, token);
          void reconcilePendingMessages(channel, joinedWorkId, joinedSessionId, token);
        }
        joinedOnce = true;
      })
      .receive("error", () => {
        if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id }))
          return;
        setSocketConnected(false);
        setWorkSwitchingId(null);
      })
      .receive("timeout", () => {
        if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id }))
          return;
        setSocketConnected(false);
        setWorkSwitchingId(null);
      });

    channel.on("turn_result", (result: unknown) => {
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;
      handleTurnResultRef.current(parseIncomingTurnResult(result));
      // B13b §4.1 #11：本轮写作坐标变化后刷新头部当前卷（真实 turn_result 携带
      // writing_coordinate；服务端解析卷标题，前端不猜）。
      void refreshWritingCoordinate(channel, work.id, token);
      // CP4c rail 待处置计数：turn 完成后刷新审读报告待处置数（章数节拍/全书审读
      // 都可能在 turn 内物化报告；轻量只读，读失败保留旧值不清零）。
      void queryClient.invalidateQueries({
        queryKey: reviewReportQueryKey(work.id, activeSessionIdRef.current),
      });
    });
    onTaskState(channel, (state) => {
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;
      handleTaskState(state);
    });
    onAgentEvent(channel, (event) => {
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;
      const knownMax = agentEventMaxSequenceRef.current.get(event.run_ref) ?? 0;
      // E1：检测 sequence 缺口（断线期间丢事件）→ 按 run 补拉；补拉失败静默保留现状。
      if (event.sequence > knownMax + 1) {
        void fetchAgentEventsSince(channel, event.run_ref, knownMax)
          .then((missed) => {
            if (missed.length === 0) return;
            setAgentEvents((prev) => mergeAgentRunEvents(prev, missed));
          })
          .catch(() => {});
      }
      agentEventMaxSequenceRef.current.set(event.run_ref, Math.max(knownMax, event.sequence));
      setAgentEvents((prev) => mergeAgentRunEvents(prev, [event]));
      // B31 §6.2 Q01 ③：真实 agent_event 是该 run 的语义活动时间（恢复广播不算活动）。
      setAgentRunLastEventAt((prev) => ({ ...prev, [event.run_ref]: Date.now() }));
      if (event.event_type === "run_completed" || event.event_type === "run_failed") {
        setLoading(false);
      }
    });
    onActionResult(channel, (result) => {
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;
      // 多窗口回执同步：回答/裁决/预算动作在另一窗口受理后，刷新问题状态与投影；
      // turn_results 与官方 turn_result 广播可能双通道到达，handleTurnResult 按 turn_id 幂等。
      void queryClient.invalidateQueries({
        queryKey: authorQuestionQueryKey(work.id, activeSessionId),
      });
      for (const turnResult of result.turn_results ?? []) {
        handleTurnResultRef.current(parseIncomingTurnResult(turnResult));
      }
      if (result.agent_run_state) {
        const runState = result.agent_run_state;
        setAgentRunStates((prev) => ({
          ...prev,
          [runState.run_id]: mergeAgentRunRuntimeState(prev[runState.run_id], runState),
        }));
      }
    });
    onAgentRunState(channel, (state) => {
      if (!isCurrentWorkConnection(activeConnectionRef.current, { token, workId: work.id })) return;
      // 真实运行回执解除本地送达义务；业务 TurnResult 中的阶段快照不能代替它。
      if (
        sessionId &&
        state.parent_turn_ref &&
        submissionIsSettled({ received: true, agent_run_state: state })
      ) {
        void acknowledgeUserMessage(work.id, sessionId, state.parent_turn_ref).catch(console.warn);
      }
      setAgentRunStates((prev) => ({
        ...prev,
        [state.run_id]: mergeAgentRunRuntimeState(prev[state.run_id], state),
      }));
      if (
        ["completed", "failed", "cancelled", "paused", "awaiting_author"].includes(state.status)
      ) {
        setLoading(false);
      }
    });
  }

  async function reconcileRejoinedSession(workId: string, sessionId: string, token: number) {
    try {
      const snapshot = await resumeWorkspace(workId);
      if (
        !isCurrentWorkConnection(activeConnectionRef.current, { token, workId }) ||
        snapshot.active_session.id !== sessionId ||
        visibleTranscriptSessionIdRef.current !== sessionId
      )
        return;
      const restored = transcriptToMessages(snapshot.transcript) as ChatMessage[];
      setMessages((prev) => mergeResumedTranscript(prev, restored));
      setResumePendingAdoptions(snapshotPendingAdoptions(snapshot) as unknown as ArtifactEntry[]);
      setResumeResolvedAdoptions(snapshotResolvedAdoptions(snapshot) as unknown as ArtifactEntry[]);
      queryClient.setQueryData(
        pendingAdoptionQueryKey(workId, sessionId),
        pendingAdoptionTurnResults(snapshot),
      );
    } catch {
      /* 当前消息仍保留，下一次重连或刷新继续核对。 */
    }
  }

  async function reconcilePendingMessages(
    channel: Channel,
    workId: string,
    sessionId: string,
    token: number,
  ) {
    const current = () => isCurrentWorkConnection(activeConnectionRef.current, { token, workId });
    const visible = () => current() && visibleTranscriptSessionIdRef.current === sessionId;
    try {
      const pending = await pendingUserMessages(workId, sessionId);
      for (const message of pending) {
        if (!current()) return;
        if (visible())
          setMessages((prev) =>
            prev.some((entry) =>
              sameMessageIdentity(entry, {
                role: "user",
                clientMessageId: message.turn_id,
                sessionId,
              }),
            )
              ? prev
              : [
                  ...prev,
                  {
                    role: "user",
                    text: message.text,
                    turnId: message.turn_id,
                    clientMessageId: message.turn_id,
                    sessionId,
                  },
                ],
          );
        if (message.delivery_status === "rejected") {
          if (visible())
            setMessages((prev) =>
              prev.some((entry) => entry.text === WORKBENCH.sendRejectedRetained)
                ? prev
                : [...prev, { role: "assistant", text: WORKBENCH.sendRejectedRetained }],
            );
          continue;
        }
        const response = await transmitUserMessage(channel, message);
        if (!current()) return;
        rememberAgentRunAck(response, message.text, message.turn_id, { workId, sessionId });
      }
    } catch {
      if (visible()) {
        setLoading(false);
        setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.sendUnconfirmed }]);
      }
    }
  }

  useEffect(() => {
    openWorkRef.current = openWork;
  });

  useEffect(() => {
    activeSessionIdRef.current = activeSessionId;
  }, [activeSessionId]);

  useEffect(() => {
    visibleTranscriptSessionIdRef.current = readOnlySession?.id ?? activeSessionId;
  }, [activeSessionId, readOnlySession]);

  async function loadWorksAndOpenInitial(attempt = 0) {
    try {
      const { availableWorks, initialId } = await resolveInitialWorkBootstrap();
      setWorks(availableWorks);
      const work = availableWorks.find((item) => item.id === initialId);
      if (!work) throw new Error(`selected work not found: ${initialId}`);
      await openWork(work);
    } catch (error) {
      const detail = error instanceof Error ? error.message : String(error);

      // 启动期后端 sidecar 尚未就绪时静默重试，避免把「还没启动完」误报成「未连接」。
      if (isConnectivityFailure(detail) && attempt < STARTUP_MAX_ATTEMPTS) {
        setSocketConnected(false);
        setMessages([startupConnectingMessage()]);
        startupRetryRef.current = window.setTimeout(() => {
          void loadWorksAndOpenInitial(attempt + 1);
        }, STARTUP_RETRY_MS);
        return;
      }

      activeConnectionRef.current = { token: connectionTokenRef.current + 1, workId: null };
      setSocketConnected(false);
      setContext({
        workId: null,
        workTitle: "作品加载失败",
        assistantDisplayName: DEFAULT_ASSISTANT_DISPLAY_NAME,
        volumeTitle: null,
      });
      const sidecarGuidance = sidecarFailureGuidance(await readDesktopSidecarStatus());
      setMessages([
        startupFailureMessage(
          `${WORKBENCH.startupFailureLoadWork}${detail}${sidecarGuidance ? ` ${sidecarGuidance}` : ""}`,
        ),
      ]);
    }
  }

  useEffect(() => {
    const startupTimer = window.setTimeout(() => {
      void loadWorksAndOpenInitial();
    }, 0);

    return () => {
      window.clearTimeout(startupTimer);
      if (startupRetryRef.current !== null) {
        window.clearTimeout(startupRetryRef.current);
        startupRetryRef.current = null;
      }
      activeConnectionRef.current = {
        token: connectionTokenRef.current + 1,
        workId: null,
      };
      connectionTokenRef.current += 1;
      closeWorkspaceConnection();
    };

    // Connection setup owns the channel lifecycle; handlers are guarded by
    // connection tokens so stale async callbacks cannot mutate a new work.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  // 钉底跟随：流式 delta 高频到达时用即时滚动保持底边固定，避免反复重启的
  // smooth 动画在换行时来回追赶；作者上翻阅读历史时不跟随，自己发消息时回底。
  useLayoutEffect(() => {
    const authorSentNewMessage =
      messages.length > chatMessageCountRef.current && messages.at(-1)?.role === "user";
    chatMessageCountRef.current = messages.length;
    if (readOnlySession !== null) return;
    if (authorSentNewMessage) chatPinnedToBottomRef.current = true;
    if (!chatPinnedToBottomRef.current) return;

    const chatArea = chatAreaRef.current;
    if (chatArea) chatArea.scrollTop = chatArea.scrollHeight;
  }, [messages, loading, agentEvents, agentRunStates, readOnlySession]);

  // 历史页的 DOM 提交后再定位；网络回调中的下一帧不能代表 React 已完成渲染。
  // 仅历史目标切换触发，后续事件更新不得夺走作者手动阅读位置。
  useLayoutEffect(() => {
    if (readOnlySession === null || highlightedTurnId === null) return;
    chatAreaRef.current
      ?.querySelector<HTMLElement>(`.${styles.searchHitMessage}`)
      ?.scrollIntoView({ block: "center" });
  }, [readOnlySession, highlightedTurnId]);

  const isReadOnlySessionView = readOnlySession !== null;
  const runtimeState = deriveWorkspaceRuntimeState({
    connection: { connected: socketConnected },
    work: {
      id: context.workId,
      title: context.workTitle,
      status: context.workTitle === "作品加载失败" ? "failed" : undefined,
    },
    session: {
      id: activeSessionId,
      transcriptRestored,
    },
    transcript: messages,
    adoptionState: {
      pending: isReadOnlySessionView
        ? []
        : resumePendingAdoptions.concat(
            [...messages].reverse().flatMap((msg) =>
              (msg.turnResult?.adoption_state?.pending ?? []).map((entry) => ({
                ...entry,
                source_turn_ref: entry.source_turn_ref ?? msg.turnResult?.turn_id,
              })),
            ),
          ),
      resolved: isReadOnlySessionView
        ? []
        : messages
            .flatMap((msg) => msg.turnResult?.adoption_state?.resolved ?? [])
            .concat(resumeResolvedAdoptions),
    },
    task: { status: longRun.status },
  });
  const allPendingAdoptions = runtimeState.adoption.pendingArtifacts as ArtifactEntry[];
  const pendingAdoptionsCount = getPendingAdoptionCount(runtimeState);
  const visibleWorkTitle = getVisibleWorkTitle(runtimeState);
  const hasValidRuntimeWork = runtimeState.work.hasValidWork;
  const connectionLabel = runtimeState.ui.connectionLabel;
  const visibleAgentRunMap = new Map<string, AgentRunStateData>();
  for (const message of messages) {
    if (!message.turnResult) continue;
    const restoredState = stateFromTurnResult(message.turnResult);
    if (restoredState) visibleAgentRunMap.set(restoredState.run_id, restoredState);
  }
  for (const liveState of Object.values(agentRunStates)) {
    visibleAgentRunMap.set(
      liveState.run_id,
      mergeAgentRunRuntimeState(visibleAgentRunMap.get(liveState.run_id), liveState),
    );
  }
  const visibleAgentRuns = Array.from(visibleAgentRunMap.values());
  const openQuestions = useQuery({
    queryKey: authorQuestionQueryKey(context.workId, activeSessionId),
    queryFn: async () =>
      openAuthorQuestionTurnResults(await getSessionSnapshot(context.workId!, activeSessionId!)),
    enabled: Boolean(context.workId && activeSessionId && !isReadOnlySessionView),
  });

  const openAuthorQuestionBindings = [
    ...(openQuestions.data ?? []),
    ...messages.flatMap((message) => (message.turnResult ? [message.turnResult] : [])),
  ]
    .map((result) => result.author_question)
    .filter((question): question is NonNullable<typeof question> => Boolean(question));
  // B31 §6.2 Q01：未答问题只按 B26 身份（status=open + goal version 匹配）过滤；
  // 不再用「visibleAgentRunMap 插入序末位」当作当前 run 语义依据。
  const openAuthorQuestionRunIds = openQuestionRunIdsForRuns(
    visibleAgentRuns,
    openAuthorQuestionBindings,
  );
  const agentRunInputDecision = decideAgentRunInputRoute({
    runs: visibleAgentRuns,
    openQuestionRunIds: openAuthorQuestionRunIds,
    focusedRunId: focusedAgentRunId,
    lastEventAt: agentRunLastEventAt,
  });
  // 问题提示条、composer 和任务控制消费同一个路由决定；列表末尾可能是已完成的 B。
  const answeringRun =
    agentRunInputDecision.reason === "active_has_model_question" ? agentRunInputDecision.run : null;
  const latestAgentRun =
    agentRunInputDecision.run ??
    (agentRunInputDecision.selection.source === "ambiguous"
      ? null
      : (visibleAgentRuns.at(-1) ?? null));
  const latestMessage = messages.at(-1);
  const deliveredResults = messages.flatMap((message) =>
    message.turnResult ? [message.turnResult] : [],
  );

  const continuedCandidatesBySourceTurn = new Map<string, string>();
  for (const message of messages) {
    const selection = message.candidateSelection;
    if (!selection) continue;
    continuedCandidatesBySourceTurn.set(selection.source_turn_ref, selection.candidate_ref);
  }
  const agentRunIdsRenderedInTurns = new Set(
    messages.map((msg) => turnResultAgentRunId(msg.turnResult)).filter((runId) => runId !== null),
  );
  const latestAgentRunEvents = latestAgentRun
    ? agentRunActivityEventsFor(latestAgentRun.run_id)
    : [];
  // B23 CP1 补口（刷新后理由不丢）：judgment_plan 纯只读计划耗尽、停在 awaiting_author
  // 时不产 TurnResult。刷新后 transcript 没有任何消息可触发 turn_result 补水路径，
  // join 只恢复 agent_run_state（events 为空）→ 活动行回落兜底句。这里对
  // 「有 run 状态、但 transcript 无同 run TurnResult」的 standalone 运行组，按
  // run.parent_turn_ref 调 activity 接口补 author-safe events；run 级 loaded/loading
  // 幂等、迟到响应校验 connection/session scope、失败静默（supplementary detail）。
  useEffect(() => {
    // 异步调度避免在 effect 内同步 setState；内部通过 run 级 loaded/loading 幂等。
    const timer = window.setTimeout(() => {
      const run = latestAgentRun;
      if (!run || isReadOnlySessionView) return;
      if (!shouldHydrateStandaloneAgentRun(run, messages)) return;

      const workId = context.workId;
      const sessionId = activeSessionIdRef.current;
      const queryTurn = standaloneAgentRunActivityTurn(run);
      const connection = activeConnectionRef.current;
      if (!workId || workId === "lobby" || !sessionId || !queryTurn) return;

      const key = standaloneAgentRunActivityKey(run.run_id);
      if (agentRunActivityLoaded[key] || agentRunActivityLoading[key]) return;

      setAgentRunActivityLoading((prev) => ({ ...prev, [key]: true }));

      void getTurnAgentRunActivity(workId, sessionId, queryTurn)
        .then((activity) => {
          if (!isCurrentWorkConnection(activeConnectionRef.current, connection)) return;
          if (activeSessionIdRef.current !== sessionId) return;
          const events = agentRunActivityEvents(activity, run.run_id);
          setAgentEvents((prev) => mergeAgentRunEvents(prev, events));
          setAgentRunActivityLoaded((prev) => ({ ...prev, [key]: true }));
        })
        .catch(() => {
          // supplementary author-safe detail：失败静默，下一次 reload / join 再补。
        })
        .finally(() => {
          setAgentRunActivityLoading((prev) => ({ ...prev, [key]: false }));
        });
    }, 0);
    return () => window.clearTimeout(timer);
    // loaded/loading map 只是请求幂等守卫：不放进依赖，避免失败/迟到响应后
    // 守卫状态变化触发立即重试（下一次 reload/join 或消息变化时再补）。
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [latestAgentRun, messages, isReadOnlySessionView, context.workId]);
  // DS03 状态矩阵：命令权限唯一真源是服务端 agent_run_state 的 runtime_live；
  // 历史 TurnResult 快照（authority=unknown）与已失活 runtime（dead）都不授予
  // 实时命令。paused 才可 resume；awaiting_author 只能提交非空补充。
  const latestAgentRunAuthority = agentRunRuntimeAuthority(latestAgentRun);
  const latestAgentRunIsLive = latestAgentRunAuthority === "live";
  const canPauseAgentRun = latestAgentRun?.status === "running" && latestAgentRunIsLive;
  const canResumeAgentRun = latestAgentRun?.status === "paused" && latestAgentRunIsLive;
  const awaitingAuthorInputRequired =
    latestAgentRun?.status === "awaiting_author" && steerGoalVersion(latestAgentRun) !== null;
  const budgetShortfallAwaiting =
    awaitingAuthorInputRequired && awaitingAuthorBudgetShortfall(latestAgentRunEvents);
  const canCancelAgentRun = canCancelRun(latestAgentRun);
  const terminationTarget = terminationTargetId
    ? (visibleAgentRunMap.get(terminationTargetId) ?? null)
    : null;
  const hasActiveAgentRun =
    latestAgentRun !== null && !TERMINAL_AGENT_RUN_STATUSES.has(latestAgentRun.status);
  // B23 CP4：CP4 收口后首 join 广播 failed + runtime_live=false。failed 属终态，
  // hasActiveAgentRun 为 false；若不单独保留过期坞，作者会失去「原任务已失效 /
  // 重新发起任务」出口。durable 走检查点口径，不进入过期坞。
  const agentRunDockMode = agentRunDockRenderMode(latestAgentRun, hasActiveAgentRun);
  const renderActiveAgentRunDock = agentRunDockMode === "active";
  // 恢复坞：bounded runtime 失活 / 非终态 durable 检查点（来自 agentRunDockRenderMode 单点）。
  const renderRecoveryDock = agentRunDockMode === "recovery";
  const latestAgentRunHasMessageAnchor =
    latestAgentRun !== null &&
    messages.some((message) => messageAnchorsAgentRun(message, latestAgentRun));
  const shouldRenderStandaloneAgentRun = shouldRenderStandaloneAgentRunStatus(
    latestAgentRun,
    latestMessage,
    {
      agentRunIdsRenderedInTurns,
      hasMessageAnchor: latestAgentRunHasMessageAnchor,
    },
  );
  const activityPartitions = useMemo(
    () =>
      new Map(
        [...new Set(agentEvents.map((event) => event.run_ref))].map((runId) => [
          runId,
          partitionAgentRunActivity(agentEvents, runId),
        ]),
      ),
    [agentEvents],
  );
  const standaloneRunId = shouldRenderStandaloneAgentRun ? latestAgentRun?.run_id : null;
  function ownsActivityTail(run: AgentRunStateData | null, index: number): boolean {
    return (
      run !== null &&
      run.run_id !== standaloneRunId &&
      runActivityTailIndex(messages, run) === index
    );
  }
  const agentRunInputPresentation = buildAgentRunInputPresentation(
    agentRunInputDecision,
    visibleAgentRuns,
  );
  // 46 §9.7（2026-11-04 修订）：当前 run 的未答模型问题 = 底部回答模式的来源。
  // 消息流中的问题卡只读记录，操作统一在主输入区（等待即回答，避免双入口误用）。
  const activeModelQuestionResult = useMemo(() => {
    return findCurrentOpenAuthorQuestion(answeringRun, [
      messages.map((message) => message.turnResult),
      openQuestions.data ?? [],
    ]);
  }, [answeringRun, messages, openQuestions.data]);
  const currentChoice = currentComposerChoice(composerChoice, {
    workId: context.workId,
    sessionId: activeSessionId,
  });
  const explicitNewDiscussion = currentChoice?.explicitNewDiscussion === true;
  // 46 §9.7：输入区语义由同一个派生函数给出，显式新目标不更改 run 状态。
  const inputMode = deriveAgentRunInputMode(agentRunInputDecision, agentRunInputPresentation, {
    explicitNewDiscussion,
    blocked: budgetShortfallAwaiting,
  });
  // 等待起点：最后一个 awaiting_author 事件时间（提示条据此显示「已等待 X」）。
  // 事件数组本身是浅层派生，直接计算（避免 useMemo 依赖不稳定触发 exhaustive-deps 警告）。
  const awaitingAuthorSince = (() => {
    if (answeringRun === null) return null;
    const event = [...latestAgentRunEvents]
      .reverse()
      .find((entry) => entry.event_type === "awaiting_author" && entry.emitted_at);
    return event?.emitted_at ?? null;
  })();
  // 回答模式下输入框承担自由文本回答：必须存在该问题的 free_text 授权动作（否则只能点选项）。
  const answerFreeTextAction = useMemo(() => {
    if (!activeModelQuestionResult) return null;
    const question = activeModelQuestionResult.author_question;
    return (
      (activeModelQuestionResult.available_actions ?? []).find(
        (action) =>
          action.action_type === "author_choice" &&
          action.response_kind === "free_text" &&
          action.enabled !== false &&
          action.question_ref === question?.question_ref &&
          action.target_ref === question?.run_id &&
          action.expected_goal_version === question?.goal_version,
      ) ?? null
    );
  }, [activeModelQuestionResult]);
  // 输入区布局与行为同源：steer 模式 = 任务输入行（含控制坞）；其余走普通/回答分支。
  const usesTaskComposer = inputMode.mode === "steer";

  const hasPendingAgentRunAnchor = Object.keys(pendingAgentRunAnchors).length > 0;
  const hasSteerInput = inputText.trim().length > 0;
  const canSubmitMainInput =
    inputMode.mode !== "blocked" &&
    (inputMode.mode !== "answer_question" || answerFreeTextAction !== null) &&
    hasSteerInput &&
    socketConnected &&
    !isPanelOpen &&
    !isReadOnlySessionView &&
    (!loading || inputMode.mode === "steer") &&
    !(inputMode.mode === "steer" && agentCommandInFlight);
  const agentCommandNoticeText =
    agentCommandNotice && latestAgentRun && agentCommandNotice.runId === latestAgentRun.run_id
      ? (WORKBENCH.agentRunCommandNotices[agentCommandNotice.reason] ??
        WORKBENCH.agentRunCommandNoticeFallback(agentCommandNotice.reason))
      : null;

  const rememberAgentRunAck = useCallback(
    (
      response: SendMessageResult,
      _text: string,
      clientMessageId: string | null = null,
      scope = { workId: context.workId, sessionId: activeSessionId },
    ) => {
      if (
        !response.run_id ||
        activeConnectionRef.current.workId !== scope.workId ||
        (visibleTranscriptSessionIdRef.current &&
          visibleTranscriptSessionIdRef.current !== scope.sessionId)
      )
        return;
      setPendingAgentRunAnchors((prev) =>
        clientMessageId ? removePendingAgentRunAnchor(prev, clientMessageId) : prev,
      );
      setMessages((prev) =>
        bindAgentRunAckToUserMessage(
          prev,
          { ...response, turn_id: response.source_turn_ref ?? response.turn_id },
          clientMessageId,
        ),
      );
      for (const result of response.turn_results ?? []) {
        handleTurnResultRef.current(parseIncomingTurnResult(result));
      }
      const acknowledgedState = parseAgentRunState(response.agent_run_state);
      if (acknowledgedState) {
        setAgentRunStates((prev) => ({
          ...prev,
          [acknowledgedState.run_id]: mergeAgentRunRuntimeState(
            prev[acknowledgedState.run_id],
            acknowledgedState,
          ),
        }));
      } else if (response.received) {
        setMessages((prev) => [
          ...prev,
          { role: "assistant", text: WORKBENCH.sendRuntimeUnavailable },
        ]);
      }
      if (submissionIsSettled(response)) setLoading(false);
    },
    [activeSessionId, context.workId],
  );

  // DS03：not_found 意味着 runtime 已失活——本地立即把该 run 降为 dead，
  // 历史状态不再授予命令权限，控制坞切换到「重新发起」。
  const demoteAgentRunToDead = useCallback((run: AgentRunStateData) => {
    setAgentRunStates((prev) => ({
      ...prev,
      [run.run_id]: { ...(prev[run.run_id] ?? run), runtime_live: false },
    }));
  }, []);

  const noteAgentCommandFailure = useCallback(
    (run: AgentRunStateData, command: string, error: unknown) => {
      const reason = agentCommandErrorReason(error);
      setAgentCommandNotice((prev) =>
        prev && prev.runId === run.run_id && prev.command === command && prev.reason === reason
          ? prev
          : { runId: run.run_id, command, reason },
      );
      if (reason === "not_found") demoteAgentRunToDead(run);
    },
    [demoteAgentRunToDead],
  );

  // The visible target and its version form the immutable submission binding.
  async function submitAgentSteer(
    run: AgentRunStateData,
    text: string,
    options: { optimistic?: boolean; clearInput?: boolean } = {},
  ) {
    const expectedGoalVersion = steerGoalVersion(run);
    if (
      !channelRef.current ||
      !context.workId ||
      !activeSessionId ||
      isReadOnlySessionView ||
      agentCommandInFlight ||
      expectedGoalVersion === null
    )
      return;
    const clientMessageId = nextLocalMessageId();
    if (options.optimistic !== false) {
      setMessages((prev) => [
        ...prev,
        {
          role: "user",
          text,
          clientMessageId,
          sessionId: activeSessionId,
          agentRunId: run.run_id,
        },
      ]);
    }
    if (options.clearInput) consumeComposerDraft();
    setLoading(true);
    setAgentCommandInFlight(true);
    setFocusedAgentRunId(run.run_id);
    setAgentRunLastEventAt((prev) => ({ ...prev, [run.run_id]: Date.now() }));
    try {
      const response = await sendSteerMessage(
        channelRef.current,
        run.run_id,
        text,
        context.workId,
        activeSessionId,
        clientMessageId,
        expectedGoalVersion,
      );
      rememberAgentRunAck(response, text, clientMessageId);
      setAgentCommandNotice(null);
    } catch (error) {
      // DS03：失败不追加 assistant 气泡；撤回乐观 user 消息并还原输入，
      // 失败原因内联在控制坞 system status。
      if (error instanceof MessageDeliveryError && error.kind === "transport") {
        setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.sendUnconfirmed }]);
      } else if (options.optimistic !== false) {
        setMessages((prev) =>
          prev.filter((message) => message.clientMessageId !== clientMessageId),
        );
        if (options.clearInput) restoreComposerDraft(composerDraft);
      }
      setLoading(false);
      noteAgentCommandFailure(run, "steer", error);
    } finally {
      setAgentCommandInFlight(false);
    }
  }

  async function handleAgentCommand(command: AgentCommand, run = latestAgentRun) {
    if (
      !channelRef.current ||
      !run ||
      isReadOnlySessionView ||
      agentRunRuntimeAuthority(run) !== "live" ||
      agentCommandInFlight
    )
      return;
    setAgentCommandInFlight(true);
    try {
      await sendAgentCommand(channelRef.current, run.run_id, command);
      setAgentCommandNotice(null);
    } catch (error) {
      noteAgentCommandFailure(run, command, error);
    } finally {
      setAgentCommandInFlight(false);
    }
  }

  // DS03/CP4：dead bounded run 的恢复路径是重新发起新任务——预填该 dead run 的原任务
  // 目标，作者确认后走普通 user_message 起新 run；不向旧 run 发送任何 agent_command。
  // 显式传入目标 run（而非依赖终态过滤后的 latestAgentRun），保证 prefill 绑定这个 run。
  function handleRestartDeadAgentRunTask(run: AgentRunStateData | null) {
    if (!run) return;
    const goalText = typeof run.goal?.text === "string" ? run.goal.text : "";
    prepareArchiveGoal(goalText);
    setAgentCommandNotice(null);
    mainInputRef.current?.focus();
  }

  function selectNewDiscussion() {
    if (!context.workId || !activeSessionId || isReadOnlySessionView) return;
    setComposerChoice({
      workId: context.workId,
      sessionId: activeSessionId,
      explicitNewDiscussion: true,
      preservedDraft: false,
    });
  }

  function prepareArchiveGoal(
    starter: string,
    target?: ComposerChapterTarget | ComposerFindingRevision | VolumeScope,
  ) {
    if (
      !context.workId ||
      !activeSessionId ||
      isReadOnlySessionView ||
      activeConnectionRef.current.workId !== context.workId ||
      activeSessionIdRef.current !== activeSessionId ||
      visibleTranscriptSessionIdRef.current !== activeSessionId
    )
      return;
    const scope = { workId: context.workId, sessionId: activeSessionId };
    updateCurrentComposerDraft((current) =>
      prepareArchiveGoalDraft(current.text, starter, scope, current.choice, target),
    );
    setIsPanelOpen(false);
  }
  function nextLocalMessageId(): string {
    return newUserMessageId();
  }

  async function handleSend() {
    const text = inputText;
    if (!text.trim() || !channelRef.current || isReadOnlySessionView) return;
    if (!canSubmitMainInput) return;
    if (inputMode.mode === "answer_question") {
      if (!activeModelQuestionResult || !answerFreeTextAction) return;
      const answered = await handleQuestionReply(
        activeModelQuestionResult,
        answerFreeTextAction,
        text,
      );
      if (answered) consumeComposerDraft();
      return;
    }

    if (inputMode.mode === "steer" && agentRunInputDecision.run) {
      await submitAgentSteer(agentRunInputDecision.run, text, {
        optimistic: true,
        clearInput: true,
      });
      return;
    }

    const clientMessageId = nextLocalMessageId();
    setMessages((prev) => [
      ...prev,
      { role: "user", text, clientMessageId, sessionId: activeSessionId },
    ]);
    setPendingAgentRunAnchors((prev) => ({
      ...prev,
      [clientMessageId]: { clientMessageId, text },
    }));
    consumeComposerDraft();
    setLoading(true);

    try {
      const response = await sendMessage(
        channelRef.current,
        text,
        context.workId,
        activeSessionId,
        null,
        clientMessageId,
        currentChoice?.authorLimits ?? null,
        currentChoice?.chapterTarget?.ref,
        currentChoice?.findingRevision?.receiptId,
        currentChoice?.volumeScope,
        currentChoice?.runMode,
      );
      rememberAgentRunAck(response, text, clientMessageId);
    } catch (error) {
      const uncertain = error instanceof MessageDeliveryError && error.kind === "transport";
      if (!uncertain) restoreComposerDraft(composerDraft);
      if (
        activeConnectionRef.current.workId !== context.workId ||
        activeSessionIdRef.current !== activeSessionId
      )
        return;
      setPendingAgentRunAnchors((prev) => removePendingAgentRunAnchor(prev, clientMessageId));
      const storage = error instanceof MessageDeliveryError && error.kind === "storage";
      const volumeScopeStale = agentCommandErrorReason(error) === "planning_volume_scope_stale";
      const sourceUnavailable =
        agentCommandErrorReason(error) === "finding_revision_source_unavailable";
      setMessages((prev) => [
        ...prev,
        {
          role: "assistant",
          text: volumeScopeStale
            ? WORKBENCH.nextVolumeScopeStale
            : sourceUnavailable
              ? WORKBENCH.findingRevisionSourceUnavailable
              : uncertain
                ? WORKBENCH.sendUnconfirmed
                : storage
                  ? WORKBENCH.sendStorageFailure
                  : WORKBENCH.sendFailure,
        },
      ]);
      setLoading(false);
    }
  }

  const handleCandidateContinue = async (turnResult: TurnResult, candidate: CandidateDirection) => {
    if (!channelRef.current || loading) return;

    const text = candidateContinuationText(candidate.title, candidate.pitch);
    const candidateSelection: CandidateSelectionPayload = {
      source_turn_ref: turnResult.turn_id,
      candidate_set_ref: `candidate_set:${turnResult.turn_id}`,
      candidate_ref: candidate.direction_id,
    };
    const clientMessageId = nextLocalMessageId();
    setMessages((prev) => [
      ...prev,
      { role: "user", text, clientMessageId, sessionId: activeSessionId },
    ]);
    setPendingAgentRunAnchors((prev) => ({
      ...prev,
      [clientMessageId]: { clientMessageId, text },
    }));
    setLoading(true);

    try {
      const response = await sendMessage(
        channelRef.current,
        text,
        context.workId,
        activeSessionId,
        candidateSelection,
        clientMessageId,
      );
      setMessages((prev) =>
        prev.map((message) =>
          message.clientMessageId === clientMessageId
            ? { ...message, candidateSelection }
            : message,
        ),
      );
      rememberAgentRunAck(response, text, clientMessageId);
    } catch (error) {
      if (activeConnectionRef.current.workId !== context.workId) return;
      setPendingAgentRunAnchors((prev) => removePendingAgentRunAnchor(prev, clientMessageId));
      const uncertain = error instanceof MessageDeliveryError && error.kind === "transport";
      const storage = error instanceof MessageDeliveryError && error.kind === "storage";
      if (!uncertain) restoreComposerDraft({ text, choice: null });
      setMessages((prev) => [
        ...prev,
        {
          role: "assistant",
          text: uncertain
            ? WORKBENCH.sendUnconfirmed
            : storage
              ? WORKBENCH.sendStorageFailure
              : WORKBENCH.sendFailure,
        },
      ]);
      setLoading(false);
    }
  };

  const questionReplyDisabled = (result: WireTurnResult) => {
    const question = result.author_question;
    const run = question ? visibleAgentRunMap.get(question.run_id) : null;
    return (
      !socketConnected ||
      isReadOnlySessionView ||
      agentCommandInFlight ||
      !isCurrentOpenAuthorQuestion(question, run)
    );
  };

  const handleQuestionReply = async (
    turnResult: WireTurnResult,
    action: NonNullable<WireTurnResult["available_actions"]>[number],
    text: string,
  ) => {
    if (
      !channelRef.current ||
      !context.workId ||
      !activeSessionId ||
      action.enabled === false ||
      questionReplyDisabled(turnResult) ||
      action.target_ref !== turnResult.author_question?.run_id ||
      action.question_ref !== turnResult.author_question?.question_ref ||
      action.expected_goal_version !== turnResult.author_question?.goal_version
    )
      return false;
    let saved = false;
    try {
      const prior = (await pendingUserMessages(context.workId, activeSessionId)).find(
        (entry) =>
          entry.command === "author_choice" &&
          entry.text === text &&
          entry.delivery_status !== "rejected" &&
          entry.author_action?.action_id === action.action_id &&
          entry.author_action.payload.question_ref === action.question_ref &&
          entry.author_action.payload.expected_goal_version === action.expected_goal_version,
      );
      const submissionId = prior?.turn_id ?? newUserMessageId();
      const message =
        prior ??
        UserMessageSubmissionSchema.parse({
          turn_id: submissionId,
          work_id: context.workId,
          session_id: activeSessionId,
          text,
          created_at: new Date().toISOString(),
          command: "author_choice",
          run_id: action.target_ref,
          author_action: toAuthorActionPayload(turnResult.turn_id, action, {
            submission_id: submissionId,
            question_ref: action.question_ref,
            expected_goal_version: action.expected_goal_version,
            ...(action.response_kind === "free_text" ? { text } : {}),
          }),
        });
      await saveUserMessage(message);
      saved = true;
      setMessages((prev) => [
        ...prev,
        { role: "user", text, clientMessageId: submissionId, sessionId: activeSessionId },
      ]);
      const response = await transmitUserMessage(channelRef.current, message);
      rememberAgentRunAck(response, text, submissionId);
      // B31 §6.2 Q01 ②：显式回复问题 = 作者最近与该问题 run 交互。
      if (action.target_ref) {
        setFocusedAgentRunId(action.target_ref);
        setAgentRunLastEventAt((prev) => ({ ...prev, [action.target_ref as string]: Date.now() }));
      }
      void queryClient.invalidateQueries({
        queryKey: authorQuestionQueryKey(context.workId, activeSessionId),
      });
      return true;
    } catch (error) {
      setMessages((prev) => [
        ...prev,
        {
          role: "assistant",
          text: !saved
            ? WORKBENCH.sendStorageFailure
            : error instanceof MessageDeliveryError && error.kind === "transport"
              ? WORKBENCH.sendUnconfirmed
              : WORKBENCH.sendRejectedRetained,
        },
      ]);
      return false;
    }
  };

  const currentAuthorActionScope = (): AuthorActionCurrentScope => ({
    connectionToken: activeConnectionRef.current.token,
    workId: activeConnectionRef.current.workId,
    sessionId: visibleTranscriptSessionIdRef.current,
  });

  // 作者动作提交/交付的唯一入口：WorkspaceChat 只捕获 scope、提供真实 UI sink，
  // 异步所有权（包括迟到回执与 request pending 收口）由 submitAndDeliverAuthorAction
  // 统一持有。回执仍是运行/结果事实的唯一来源，不按 action/target 猜 pending。
  const handleAvailableAction = async (
    turnResult: TurnResult,
    action: AvailableActionLike,
    authorPayload?: Record<string, unknown>,
    options: { revisionTurnId?: string; onSettled?: () => void } = {},
  ): Promise<AuthorActionSubmissionResult | null> => {
    const channel = channelRef.current;
    if (!channel || action.enabled === false || loading) {
      options.onSettled?.();
      return null;
    }

    const revisionTurnId = options.revisionTurnId ?? null;
    setLoading(true);
    if (revisionTurnId) setRevisionSubmittingTurnId(revisionTurnId);

    const committed = {
      ...currentAuthorActionScope(),
      sourceTurnRef: turnResult.turn_id,
    };

    return submitAndDeliverAuthorAction({
      action: toAuthorActionPayload(turnResult.turn_id, action, authorPayload),
      committed,
      send: (payload) => sendAuthorAction(channel, payload),
      getCurrentScope: currentAuthorActionScope,
      effects: {
        publishDuplicate: () => {
          setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.actionDuplicate }]);
        },
        publishFailure: () => {
          setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.actionFailure }]);
        },
        publishUnverifiable: () => {
          setMessages((prev) => [
            ...prev,
            { role: "assistant", text: WORKBENCH.actionReceiptUnverifiable },
          ]);
        },
        applyTurnResult: (result) => handleTurnResultRef.current(result),
        applyRuntime: (state) => {
          setAgentRunStates((prev) => ({
            ...prev,
            [state.run_id]: mergeAgentRunRuntimeState(prev[state.run_id], state),
          }));
        },
        settle: () => {
          setLoading(false);
          if (revisionTurnId) {
            setRevisionSubmittingTurnId((current) => (current === revisionTurnId ? null : current));
          }
          options.onSettled?.();
        },
      },
    });
  };

  // VS-00E CP3：按质量发现重写——从本轮 available_actions 取出 revise_from_findings 动作，
  // 携带要处理的发现引用提交。后端会另生成一份 tentative 修订草稿（原草稿保留、不自动采纳）。
  const handleReviseFromFindings = async (
    turnResult: TurnResult,
    selectedFindingIds?: string[],
  ) => {
    const action = findCurrentPendingRevisionAction(
      turnResult.available_actions ?? [],
      allPendingAdoptions,
      turnResult.turn_id,
    );
    if (!action) return;
    await handleAvailableAction(
      turnResult,
      action,
      {
        quality_finding_refs: selectedFindingIds ?? action.quality_finding_refs ?? [],
      },
      { revisionTurnId: turnResult.turn_id },
    );
  };

  // 两个入口都从同一待采纳目标初始化编辑；局部修订的绑定缺失时不得拼成全文。
  const openEditDialog = (turnResult: TurnResult, action: AvailableAction) => {
    const artifact = artifactForAction(turnResult, action);
    if (!artifact || action.enabled === false || artifact.artifact_type === "prose_formatting_plan")
      return;
    const payload = artifact.payload;
    const scope = payload?.scope;
    const effect = payload?.adoption_effect;
    const rawItems = payload?.items;
    const scopeKind =
      scope && typeof scope === "object" && "kind" in scope ? scope.kind : undefined;
    const effectMode =
      effect && typeof effect === "object" && "mode" in effect ? effect.mode : undefined;
    const local =
      payload?.modification_scope === "target_segments" &&
      scopeKind === "target_segments" &&
      effectMode === "replace_segments";
    const whole =
      payload?.modification_scope === "whole_chapter" &&
      scopeKind === "whole_chapter" &&
      effectMode === "replace_scope";
    const scoped =
      artifact.artifact_type === "prose_fragment" &&
      (payload?.modification_scope === "target_segments" ||
        payload?.modification_scope === "whole_chapter" ||
        scopeKind === "target_segments" ||
        scopeKind === "whole_chapter" ||
        effectMode === "replace_segments" ||
        effectMode === "replace_scope" ||
        (Array.isArray(rawItems) &&
          rawItems.some(
            (item: unknown) =>
              item !== null && typeof item === "object" && "target_segment_ids" in item,
          )));
    let draft: NonNullable<typeof editDialog>;
    const target = { turnResult, action, submitting: false, failed: false };
    if (scoped) {
      const items = Array.isArray(rawItems)
        ? rawItems.flatMap((item: unknown) => {
            if (
              !item ||
              typeof item !== "object" ||
              !("item_id" in item) ||
              typeof item.item_id !== "string" ||
              item.item_id.trim() === "" ||
              !("body" in item) ||
              typeof item.body !== "string" ||
              (local
                ? !("target_segment_ids" in item) ||
                  !Array.isArray(item.target_segment_ids) ||
                  item.target_segment_ids.length === 0 ||
                  !item.target_segment_ids.every(
                    (id: unknown) => typeof id === "string" && id.trim() !== "",
                  )
                : "target_segment_ids" in item)
            )
              return [];
            return [
              {
                item_id: item.item_id,
                title: "title" in item && typeof item.title === "string" ? item.title : "",
                body: item.body,
              },
            ];
          })
        : [];
      if (
        (!local && !whole) ||
        !Array.isArray(rawItems) ||
        items.length === 0 ||
        (whole && items.length !== 1) ||
        items.length !== rawItems.length ||
        new Set(items.map((item) => item.item_id)).size !== items.length
      ) {
        setMessages((current) => [
          ...current,
          { role: "assistant", text: WORKBENCH.actionUnavailable },
        ]);
        return;
      }
      draft = {
        ...target,
        mode: "items",
        scope: local ? "target_segments" : "whole_chapter",
        items,
      };
    } else {
      const text =
        typeof payload?.content === "string"
          ? payload.content
          : Array.isArray(rawItems)
            ? rawItems
                .map((item: unknown) =>
                  item &&
                  typeof item === "object" &&
                  "body" in item &&
                  typeof item.body === "string"
                    ? item.body
                    : "",
                )
                .filter(Boolean)
                .join("\n\n")
            : "";
      draft = { ...target, mode: "text", text };
    }
    setEditDialog((current) => (current?.submitting ? current : draft));
  };

  const submitEditThenAccept = async () => {
    if (!editDialog || editSubmitting || !editHasContent || loading || !channelRef.current) return;
    const submittedSnapshot = { ...editDialog, submitting: true, failed: false };
    setEditDialog((current) => (current === editDialog ? submittedSnapshot : current));
    const result = await handleAvailableAction(
      submittedSnapshot.turnResult,
      submittedSnapshot.action,
      submittedSnapshot.mode === "items"
        ? { edited_items: submittedSnapshot.items.map(({ item_id, body }) => ({ item_id, body })) }
        : { edited_content: submittedSnapshot.text },
    );
    // settle 不是交付终态；只有本次快照可消费终态，旧结果不触碰后来打开的候选。
    if (!result) return;
    setEditDialog((current) =>
      current !== submittedSnapshot
        ? current
        : isEditedAdoptionDelivered(result)
          ? null
          : { ...current, submitting: false, failed: true },
    );
  };

  const submitDiscard = async () => {
    if (!discardDialog) return;
    const target = discardDialog;
    setDiscardDialog(null);
    await handleAvailableAction(target.turnResult, target.action);
  };

  const artifactForAction = (
    turnResult: TurnResult,
    action: Pick<CandidateActionLike, "target_ref">,
  ): ArtifactEntry | null =>
    (turnResult.adoption_state?.pending ?? []).find(
      (entry) => entry.artifact_id === action.target_ref,
    ) ?? null;

  // 同一轮有多个角色候选（≥2 个 character_seed pending）时，返回该候选的角色名，
  // 用于区分逐项采纳按钮；单候选返回 null（按钮文案不变）。
  const perCandidateAdoptionName = (
    turnResult: TurnResult,
    artifact: ArtifactEntry | null,
  ): string | null => {
    if (!artifact || artifact.artifact_type !== "character_seed") return null;
    const characterPending = (turnResult.adoption_state?.pending ?? []).filter(
      (entry) => entry.artifact_type === "character_seed",
    );
    if (characterPending.length < 2) return null;
    const items = (artifact.payload as { items?: Array<{ title?: string }> } | undefined)?.items;
    const title = items?.[0]?.title;
    return typeof title === "string" && title.trim() !== "" ? title.trim() : null;
  };

  const actionLabel = (turnResult: TurnResult, action: AvailableActionLike) => {
    if (action.action_type === "agent_run_budget_next_step")
      return WORKBENCH.agentRunBudgetNextStep;

    const nextStepsMatch = /^agent_run_budget_next_steps_(\d+)$/.exec(action.action_type);
    if (nextStepsMatch) return WORKBENCH.agentRunBudgetNextSteps(Number(nextStepsMatch[1]));

    const singleStepMatch = /^agent_run_budget_single_step_(\d+)$/.exec(action.action_type);
    if (singleStepMatch) return WORKBENCH.agentRunBudgetSingleStep(Number(singleStepMatch[1]));

    if (action.action_type === "agent_run_budget_remaining_plan")
      return WORKBENCH.agentRunBudgetRemainingPlan;
    if (action.action_type === "confirm_before_execute") return WORKBENCH.actionConfirm;
    if (action.action_type === "reject_or_cancel_confirmation") return WORKBENCH.actionReject;
    if (action.action_type === "choose_candidate") return WORKBENCH.candidateAdoptLabel;
    if (
      action.label_key === "fact_inventory.start" ||
      action.label_key === "fact_inventory.dismiss"
    )
      return displayName("action", action.label_key);
    const artifact = artifactForAction(turnResult, action);
    const revisionRole = qualityRevisionArtifactRole(turnResult, artifact);
    let base: string;
    if (artifact?.artifact_type === "prose_formatting_plan") {
      if (action.action_type === "accept") base = CARD.tentativeArtifact.applyFormattingLabel;
      else if (action.action_type === "discard")
        base = CARD.tentativeArtifact.discardFormattingLabel;
      else return displayName("action", action.action_type);
    } else if (revisionRole === "original") {
      if (action.action_type === "accept") base = CARD.tentativeArtifact.saveOriginalLabel;
      else if (action.action_type === "discard") base = CARD.tentativeArtifact.discardOriginalLabel;
      else if (action.action_type === "edit_then_accept")
        base = CARD.tentativeArtifact.editOriginalLabel;
      else return displayName("action", action.action_type);
    } else if (revisionRole === "revision") {
      if (action.action_type === "accept") base = CARD.tentativeArtifact.saveRevisionLabel;
      else if (action.action_type === "discard") base = CARD.tentativeArtifact.discardRevisionLabel;
      else if (action.action_type === "edit_then_accept")
        base = CARD.tentativeArtifact.editRevisionLabel;
      else return displayName("action", action.action_type);
    } else if (action.action_type === "accept") {
      base = acceptActionLabel(artifact?.artifact_type);
    } else if (action.action_type === "discard") {
      base = CARD.tentativeArtifact.discardLabel;
    } else if (action.action_type === "edit_then_accept") {
      base = editThenAcceptActionLabel(artifact?.artifact_type);
    } else {
      return displayName("action", action.action_type);
    }
    // 同一轮存在多个角色候选时，把候选名拼到逐项按钮，避免“两个候选共用一个采纳按钮”。
    const name = perCandidateAdoptionName(turnResult, artifact);
    return name ? CARD.tentativeArtifact.candidateNameSuffix(base, name) : base;
  };

  const qualityRevisionActionGroupRole = (
    turnResult: TurnResult,
    actions: AvailableAction[],
  ): "original" | "revision" | null => {
    for (const action of actions) {
      const role = qualityRevisionArtifactRole(turnResult, artifactForAction(turnResult, action));
      if (role) return role;
    }
    return null;
  };

  const visibleActionClassName = (action: AvailableAction): string => {
    if (action.action_type === "accept" || action.label_key === "fact_inventory.start") {
      return styles.btnPrimary;
    }
    if (action.action_type === "discard") return styles.btnDangerGhost;
    return styles.btnSecondary;
  };

  const renderAdoptionEffectNotices = (turnResult: TurnResult, actions: CandidateActionLike[]) => {
    const targets = new Set(
      actions
        .filter(
          (action) =>
            action.action_type === "accept" ||
            action.action_type === "edit_then_accept" ||
            (action.action_type === "discard" &&
              isMemoryReplacement(artifactForAction(turnResult, action))),
        )
        .map((action) => action.target_ref),
    );
    return Array.from(targets).flatMap((target) => {
      if (!target) return [];
      const artifact = (turnResult.adoption_state?.pending ?? []).find(
        (entry) => entry.artifact_id === target,
      );
      const notice = adoptionEffectNotice(artifact, runtimeState.adoption.resolvedArtifactsById);
      return notice
        ? [
            <span key={"effect:" + target} className={styles.adoptionEffectNotice}>
              {notice}
            </span>,
          ]
        : [];
    });
  };

  // B74：候选动作统一渲染（内容卡内与底栏共用），主操作优先由 visibleActionClassName 决定。
  const renderTurnActionButtons = (turnResult: TurnResult, actions: AvailableAction[]) => (
    <>
      {renderAdoptionEffectNotices(turnResult, actions)}
      {actions.map((action) => (
        <button
          key={action.action_id}
          type="button"
          className={visibleActionClassName(action)}
          disabled={action.enabled === false || loading}
          title={actionTitle(turnResult, action)}
          onClick={() => handleVisibleAvailableAction(turnResult, action)}
        >
          {actionLabel(turnResult, action)}
        </button>
      ))}
    </>
  );

  const handleVisibleAvailableAction = (turnResult: TurnResult, action: AvailableAction) => {
    if (isFactInventoryProposalAction(action) && action.target_ref) {
      const targetRef = action.target_ref;
      void handleAvailableAction(turnResult, action).then((result) => {
        if (!isAuthorActionDelivered(result)) return;
        setMessages((prev) =>
          prev.map((message) =>
            message.turnResult?.turn_id === turnResult.turn_id && message.turnResult
              ? {
                  ...message,
                  turnResult: removeFactInventoryProposalActions(message.turnResult, targetRef),
                }
              : message,
          ),
        );
      });
      return;
    }
    // edit_then_accept 需要作者先编辑正文，打开编辑弹窗而不是直接提交。
    if (action.action_type === "edit_then_accept") {
      openEditDialog(turnResult, action);
      return;
    }
    // 放弃候选是不可撤销的作者决策。原稿/修订稿彼此独立，但当前候选会从待采纳
    // 集合移除，因此先明确确认，避免三个同权按钮造成误触。
    if (
      action.action_type === "discard" &&
      qualityRevisionArtifactRole(turnResult, artifactForAction(turnResult, action)) !== null
    ) {
      setDiscardDialog({ turnResult, action });
      return;
    }
    void handleAvailableAction(turnResult, action);
  };

  // Independent adoption actions bind to the materialized pending identity carried
  // by this card. A repeated item_id in another tool result is not the same unit.
  const ADOPTION_ACTION_TYPES = ["accept", "discard", "edit_then_accept"];

  const isCurrentPendingOffer = (turnResult: TurnResult, action: AvailableActionLike): boolean => {
    if (!ADOPTION_ACTION_TYPES.includes(action.action_type) || !action.target_ref) return true;
    if (activeAdoptionConfirmation) return false;
    const current = allPendingAdoptions.find((entry) => entry.artifact_id === action.target_ref);
    if (
      action.action_type !== "discard" &&
      isMemoryReplacement(current) &&
      !memoryReplacementMaterials(current, runtimeState.adoption.resolvedArtifactsById)
    )
      return false;

    return Boolean(
      current &&
      (!current.source_turn_ref ||
        current.source_turn_ref === (action.source_turn_ref ?? turnResult.turn_id)),
    );
  };

  const perItemAdoptionActions = (
    turnResult: TurnResult,
    card: CandidateCardLike,
    item: Record<string, unknown>,
  ): AvailableAction[] => {
    const itemId = typeof item.item_id === "string" ? item.item_id : null;
    if (!itemId) return [];
    const unit = itemArtifactForCard(turnResult.adoption_state?.pending ?? [], card, itemId);
    if (!unit || !runtimeState.adoption.pendingArtifactIds.includes(unit.artifact_id)) return [];
    return (turnResult.available_actions ?? []).filter(
      (action) =>
        ADOPTION_ACTION_TYPES.includes(action.action_type) &&
        action.target_ref === unit.artifact_id &&
        isCurrentPendingOffer(turnResult, action),
    );
  };

  const isPerItemAdoptionAction = (turnResult: TurnResult, action: AvailableActionLike): boolean =>
    ADOPTION_ACTION_TYPES.includes(action.action_type) &&
    typeof action.target_ref === "string" &&
    (turnResult.ui_cards ?? []).some(
      (card) =>
        card.card_type === "candidate_set" &&
        card.candidate_set_ref !== action.target_ref &&
        cardReferencesArtifact(card, action.target_ref!),
    );

  const hasMultiplePerItemAdoptionUnits = (
    turnResult: TurnResult,
    card: CandidateCardLike,
  ): boolean => {
    const refs = new Set(
      (turnResult.available_actions ?? [])
        .filter(
          (action) =>
            ADOPTION_ACTION_TYPES.includes(action.action_type) &&
            typeof action.target_ref === "string" &&
            action.target_ref !== card.candidate_set_ref &&
            cardReferencesArtifact(card, action.target_ref),
        )
        .map((action) => action.target_ref),
    );
    return refs.size > 1;
  };

  const selectedCandidateActionLabel = (
    action: AvailableActionLike,
    index: number,
    artifactType?: string,
  ): string => {
    const optionLabel = CARD.tentativeArtifact.candidateOptionLabel(index);
    if (action.action_type === "accept") {
      // 候选组同样按 artifact 类型分派采纳语义：全书规划建议写的是立项规划字段，
      // 不是档案对象（VS-00G CP4d，M4 狗粮抓出的文案语义错误）。
      if (artifactType === "work_skeleton_suggestion") {
        return CARD.tentativeArtifact.candidateSelectedAcceptWorkSkeletonLabel(optionLabel);
      }
      return CARD.tentativeArtifact.candidateSelectedAcceptLabel(optionLabel);
    }
    if (action.action_type === "discard") {
      return CARD.tentativeArtifact.candidateSelectedDiscardLabel(optionLabel);
    }
    if (action.action_type === "edit_then_accept") {
      return CARD.tentativeArtifact.candidateSelectedEditLabel(optionLabel);
    }
    return displayName("action", action.action_type);
  };

  // 当前活跃行为 id：取最近一个携带 behavior_state 的 turn_result 的 active 行为。
  // 确认后采纳/取消会把 active 置空，确认按钮随之隐藏。
  const activeBehavior = (() => {
    for (let i = messages.length - 1; i >= 0; i -= 1) {
      const behaviorState = messages[i].turnResult?.behavior_state;
      if (behaviorState !== undefined) return behaviorState.active ?? null;
    }
    return null;
  })();
  const activeBehaviorId =
    typeof activeBehavior?.behavior_id === "string" ? activeBehavior.behavior_id : null;
  const activeConstraints: unknown = activeBehavior?.constraints;
  const activeAdoptionConfirmation =
    activeBehavior?.behavior_type === "confirmation" &&
    activeConstraints != null &&
    typeof activeConstraints === "object" &&
    "adoption_action_type" in activeConstraints &&
    typeof activeConstraints.adoption_action_type === "string";

  // 采纳类动作一旦目标 artifact 已被采纳/放弃就不再显示；确认类动作只在行为活跃时显示。
  const visibleAvailableActions = (turnResult: TurnResult): AvailableAction[] =>
    filterVisibleAvailableActions(
      turnResult.available_actions ?? [],
      runtimeState.adoption.pendingArtifactIds,
      activeBehaviorId,
      // 逐候选采纳动作已渲染进候选卡片内部，不再进底部动作行。
    )
      .filter((action) => isCurrentPendingOffer(turnResult, action))
      .filter((action) => !isPerItemAdoptionAction(turnResult, action))
      .filter(
        (action) =>
          action.action_type !== "agent_run_budget_selected_steps" &&
          action.action_type !== "author_choice",
      );

  const actionTitle = (turnResult: TurnResult, action: AvailableActionLike) => {
    if (action.disabled_reason) return action.disabled_reason;
    const artifact = artifactForAction(turnResult, action);
    if (artifact?.artifact_type === "prose_formatting_plan" && action.action_type === "accept") {
      return CARD.tentativeArtifact.applyFormattingHint;
    }
    const revisionRole = qualityRevisionArtifactRole(turnResult, artifact);

    if (revisionRole === "original") {
      if (action.action_type === "accept") return WORKBENCH.saveOriginalActionTitle;
      if (action.action_type === "discard") return WORKBENCH.discardOriginalActionTitle;
      if (action.action_type === "edit_then_accept") return WORKBENCH.editOriginalActionTitle;
    }
    if (revisionRole === "revision") {
      if (action.action_type === "accept") return WORKBENCH.saveRevisionActionTitle;
      if (action.action_type === "discard") return WORKBENCH.discardRevisionActionTitle;
      if (action.action_type === "edit_then_accept") return WORKBENCH.editRevisionActionTitle;
    }

    if (action.action_type === "accept") return acceptActionTitle(artifact?.artifact_type);
    if (action.action_type === "discard") return WORKBENCH.discardActionTitle;
    if (action.action_type === "edit_then_accept") {
      return editThenAcceptActionTitle(artifact?.artifact_type);
    }

    return undefined;
  };

  const findArtifactAvailableAction = (
    artifact: ArtifactEntry,
    actionType: StructurePanelArtifactAction,
  ): { turnResult: TurnResult; action: AvailableActionLike } | null => {
    const sourceTurnRef = artifact.source_turn_ref;

    const turnResults = messages
      .map((msg) => msg.turnResult)
      .filter((turnResult): turnResult is TurnResult => Boolean(turnResult))
      .concat(pendingAdoptionTurns);

    const candidateTurns = sourceTurnRef
      ? turnResults.filter((turnResult) => turnResult.turn_id === sourceTurnRef)
      : turnResults;

    for (const turnResult of candidateTurns) {
      const action = findAvailableActionForTarget(turnResult.available_actions ?? [], {
        action_type: actionType,
        target_ref: artifact.artifact_id,
      });

      if (action && isCurrentPendingOffer(turnResult, action)) return { turnResult, action };
    }

    return null;
  };

  const artifactActionState = (
    artifact: ArtifactEntry,
    actionType: StructurePanelArtifactAction,
  ): StructurePanelActionState => {
    const materials = memoryReplacementMaterials(
      artifact,
      runtimeState.adoption.resolvedArtifactsById,
    );
    const presentation = {
      effectNotice: adoptionEffectNotice(artifact, runtimeState.adoption.resolvedArtifactsById),
      candidateText: materials?.after,
    };
    const match = findArtifactAvailableAction(artifact, actionType);
    if (!match)
      return { ...presentation, enabled: false, disabledReason: WORKBENCH.actionUnavailable };
    if (match.action.enabled === false) {
      return {
        ...presentation,
        enabled: false,
        disabledReason: match.action.disabled_reason ?? WORKBENCH.actionUnavailable,
      };
    }
    return { ...presentation, enabled: true, disabledReason: match.action.disabled_reason };
  };

  const submitArtifactAvailableAction = (
    artifact: ArtifactEntry,
    actionType: StructurePanelArtifactAction,
  ) => {
    const match = findArtifactAvailableAction(artifact, actionType);

    if (!match || match.action.enabled === false) {
      console.warn("Available action unavailable for artifact", {
        actionType,
        artifactId: artifact.artifact_id,
      });
      setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.actionUnavailable }]);
      return;
    }

    if (actionType === "edit_then_accept") {
      openEditDialog(match.turnResult, match.action);
      return;
    }

    void handleAvailableAction(match.turnResult, match.action);
  };

  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === "Enter" && !e.shiftKey && !e.nativeEvent.isComposing && e.keyCode !== 229) {
      e.preventDefault();
      if (!canSubmitMainInput) return;
      void handleSend();
    }
  };

  const handleSessionSearch = async (query: string) => {
    setSessionSearch(query);
    if (!context.workId || context.workId === "lobby") return;

    if (query.trim() === "") {
      setSessionSearchHits([]);
      return;
    }

    try {
      const [result, hits] = await Promise.all([
        searchSessions(context.workId, query),
        searchSessionHits(context.workId, query),
      ]);
      setSessions(result);
      setSessionSearchHits(hits);
    } catch {
      setSessions([]);
      setSessionSearchHits([]);
    }
  };

  // 搜索命中与整理来源共用同一历史分页/高亮路径；不创建第二份消息记录。
  const handleOpenHistoryTurn = async (hit: Pick<SessionSearchHit, "session_id" | "turn_id">) => {
    const workId = context.workId;
    const connection = activeConnectionRef.current;
    if (!workId || workId === "lobby") return;

    try {
      const [snapshot, page] = await Promise.all([
        getSessionSnapshot(workId, hit.session_id),
        getSessionTranscriptPage(workId, hit.session_id, { aroundTurnId: hit.turn_id }),
      ]);
      if (!isCurrentWorkConnection(activeConnectionRef.current, connection)) return;
      if (
        snapshot.session.id !== hit.session_id ||
        !page.transcript.some((entry) => entry.turn_id === hit.turn_id)
      ) {
        throw new Error("History source is unavailable");
      }
      const restoredMessages = transcriptToMessages(page.transcript) as ChatMessage[];
      // 历史加载不等于作者发送新消息，不能由钉底逻辑把目标移出视野。
      chatPinnedToBottomRef.current = false;
      chatMessageCountRef.current = restoredMessages.length;
      setEditDialog(null);
      visibleTranscriptSessionIdRef.current = hit.session_id;
      setReadOnlySession(snapshot.session);
      setReadOnlySourceTurnRef(hit.turn_id);
      setHighlightedTurnId(hit.turn_id);
      setTranscriptPage(page.transcript_page);
      setMessages(restoredMessages);
      setResumePendingAdoptions([]);
      setResumeResolvedAdoptions([]);
      setTranscriptRestored(restoredMessages.length > 0);
      resumeRestoredTranscriptRef.current = restoredMessages.length > 0;
    } catch {
      if (!isCurrentWorkConnection(activeConnectionRef.current, connection)) return;
      setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.sessionOpenFailure }]);
    }
  };

  const currentWorkForOpen = (): WorkDto | null => {
    if (!context.workId || context.workId === "lobby") return null;

    const currentWork = works.find((work) => work.id === context.workId);

    return (
      currentWork ?? {
        id: context.workId,
        title: visibleWorkTitle,
        genre: null,
        status: "TENTATIVE",
        revision: 1,
        updated_at: null,
        inserted_at: null,
      }
    );
  };

  const restoreActiveSessionView = async () => {
    const workId = context.workId;
    const connection = activeConnectionRef.current;
    const revision = activeResultRevisionRef.current;
    if (!workId || workId === "lobby") return;

    try {
      const snapshot = await resumeWorkspace(workId);
      if (
        !isCurrentWorkConnection(activeConnectionRef.current, connection) ||
        snapshot.work.id !== workId
      )
        return;
      const restoredMessages = transcriptToMessages(snapshot.transcript) as ChatMessage[];
      setReadOnlySession(null);
      setReadOnlySourceTurnRef(null);
      setHighlightedTurnId(null);
      chatPinnedToBottomRef.current = true;
      visibleTranscriptSessionIdRef.current = snapshot.active_session.id;
      activeSessionIdRef.current = snapshot.active_session.id;
      setActiveSessionId(snapshot.active_session.id);
      setSessions(snapshot.sessions);
      setTranscriptPage(snapshot.transcript_page);
      queryClient.setQueryData(
        pendingAdoptionQueryKey(snapshot.work.id, snapshot.active_session.id),
        pendingAdoptionTurnResults(snapshot),
      );
      setResumePendingAdoptions(snapshotPendingAdoptions(snapshot) as unknown as ArtifactEntry[]);
      setResumeResolvedAdoptions(snapshotResolvedAdoptions(snapshot) as unknown as ArtifactEntry[]);
      setMessages(restoredMessages);
      setTranscriptRestored(restoredMessages.length > 0);
      resumeRestoredTranscriptRef.current = restoredMessages.length > 0;
      // A result committed while the snapshot was in flight belongs to the active
      // session, not the historical view. Reconcile once after restoring visibility.
      if (activeResultRevisionRef.current !== revision) {
        void reconcileRejoinedSession(workId, snapshot.active_session.id, connection.token);
      }
    } catch {
      setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.sessionOpenFailure }]);
    }
  };

  function mergeOlderTranscriptMessages(
    olderMessages: ChatMessage[],
    currentMessages: ChatMessage[],
  ): ChatMessage[] {
    return [
      ...olderMessages.filter(
        (message) => !currentMessages.some((current) => sameMessageIdentity(current, message)),
      ),
      ...currentMessages,
    ];
  }

  const handleLoadOlderTranscript = async () => {
    const workId = context.workId;
    const sessionId = visibleTranscriptSessionIdRef.current;
    const beforeId = transcriptPage?.before_id;
    const connection = activeConnectionRef.current;

    if (
      !workId ||
      workId === "lobby" ||
      !sessionId ||
      !beforeId ||
      !transcriptPage?.has_more_before ||
      olderTranscriptLoading
    ) {
      return;
    }

    setOlderTranscriptLoading(true);
    try {
      const page = await getSessionTranscriptPage(workId, sessionId, { beforeId });
      if (!isCurrentWorkConnection(activeConnectionRef.current, connection)) return;
      if (visibleTranscriptSessionIdRef.current !== sessionId) return;

      const olderMessages = transcriptToMessages(page.transcript) as ChatMessage[];
      setMessages((prev) => mergeOlderTranscriptMessages(olderMessages, prev));
      setTranscriptPage(page.transcript_page);
    } catch {
      setMessages((prev) => [
        { role: "assistant", text: WORKBENCH.sessionOlderLoadFailure },
        ...prev,
      ]);
    } finally {
      if (isCurrentWorkConnection(activeConnectionRef.current, connection)) {
        setOlderTranscriptLoading(false);
      }
    }
  };

  const handleCreateSession = async () => {
    if (!context.workId || context.workId === "lobby" || creatingSession) return;

    setCreatingSession(true);
    try {
      await createWorkSession(context.workId, { title: WORKBENCH.sessionNewTitle });
      const currentWork = currentWorkForOpen();
      if (currentWork) await openWorkRef.current(currentWork);
    } catch {
      setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.sessionCreateFailure }]);
    } finally {
      setCreatingSession(false);
    }
  };

  const handleOpenSession = async (session: WorkSessionDto) => {
    const connection = activeConnectionRef.current;
    if (!context.workId || context.workId === "lobby") return;

    if (session.id === activeSessionId && session.status === "ACTIVE") {
      await restoreActiveSessionView();
      return;
    }

    try {
      const snapshot = await getSessionSnapshot(context.workId, session.id);
      if (
        !isCurrentWorkConnection(activeConnectionRef.current, connection) ||
        snapshot.work.id !== context.workId ||
        snapshot.session.id !== session.id
      )
        return;
      const restoredMessages = transcriptToMessages(snapshot.transcript) as ChatMessage[];
      const shouldOpenReadOnly = snapshot.read_only || snapshot.session.id !== activeSessionId;
      const sourceTurnRef =
        [...snapshot.transcript]
          .reverse()
          .find((entry) => typeof entry.turn_id === "string" && entry.turn_id.trim().length > 0)
          ?.turn_id ?? null;
      if (!shouldOpenReadOnly) {
        queryClient.setQueryData(
          pendingAdoptionQueryKey(snapshot.work.id, snapshot.session.id),
          pendingAdoptionTurnResults(snapshot),
        );
      }
      visibleTranscriptSessionIdRef.current = snapshot.session.id;
      setReadOnlySession(shouldOpenReadOnly ? snapshot.session : null);
      setReadOnlySourceTurnRef(shouldOpenReadOnly ? sourceTurnRef : null);
      setHighlightedTurnId(null);
      setTranscriptPage(snapshot.transcript_page);
      setMessages(restoredMessages);
      setResumePendingAdoptions(
        shouldOpenReadOnly ? [] : (snapshot.pending_adoptions as unknown as ArtifactEntry[]),
      );
      setResumeResolvedAdoptions(
        shouldOpenReadOnly ? [] : (snapshot.resolved_adoptions as unknown as ArtifactEntry[]),
      );
      setTranscriptRestored(restoredMessages.length > 0);
      resumeRestoredTranscriptRef.current = restoredMessages.length > 0;
    } catch {
      setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.sessionOpenFailure }]);
    }
  };

  const handleBranchFromReadOnlySession = async () => {
    if (!context.workId || context.workId === "lobby" || !readOnlySession || branchingSession)
      return;

    setBranchingSession(true);
    try {
      const created = await createWorkSession(context.workId, {
        title: WORKBENCH.sessionBranchTitle(readOnlySession.title),
        source_session_ref: readOnlySession.id,
        ...(readOnlySourceTurnRef ? { source_turn_ref: readOnlySourceTurnRef } : {}),
      });
      setSessions((prev) => [created, ...prev.filter((session) => session.id !== created.id)]);
      const currentWork = currentWorkForOpen();
      if (currentWork) await openWorkRef.current(currentWork);
    } catch {
      setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.sessionBranchFailure }]);
    } finally {
      setBranchingSession(false);
    }
  };

  const handleArchiveSession = async (session: WorkSessionDto) => {
    if (!context.workId || context.workId === "lobby" || session.status === "ACTIVE") return;

    try {
      const archived = await archiveWorkSession(context.workId, session.id);
      setSessions((prev) => {
        if (sessionSearch.trim()) {
          return prev.map((item) => (item.id === archived.id ? archived : item));
        }

        return prev.filter((item) => item.id !== archived.id);
      });

      if (readOnlySession?.id === archived.id) {
        setReadOnlySession(archived);
      }
    } catch {
      setMessages((prev) => [
        ...prev,
        { role: "assistant", text: WORKBENCH.sessionArchiveFailure },
      ]);
    }
  };

  const handleRefreshWorks = async () => {
    try {
      setWorks(await listWorks());
    } catch {
      setMessages((prev) => [
        ...prev,
        {
          role: "assistant",
          text: `${WORKBENCH.switchFailurePrefix}${WORKBENCH.startupFailureLoadWork}`,
        },
      ]);
    }
  };

  const handleSelectWork = async (work: WorkDto) => {
    if (work.id === context.workId || workSwitchingId) return;
    setWorkMenuOpen(false);
    await openWork(work);
  };

  const handleCreateUnnamedWork = async () => {
    if (workSwitchingId) return;
    try {
      const created = await createWork({ title: WORKBENCH.unnamedWorkTitle });
      setWorks((prev) => [created, ...prev.filter((item) => item.id !== created.id)]);
      setWorkMenuOpen(false);
      await openWork(created);
    } catch {
      setMessages((prev) => [...prev, { role: "assistant", text: WORKBENCH.createWorkFailure }]);
    }
  };

  const openCreateWorkDialog = () => {
    if (workSwitchingId) return;
    setWorkMenuOpen(false);
    setWorkDialog({ mode: "create", title: "", error: null, submitting: false });
  };

  const openRenameWorkDialog = (work: WorkDto) => {
    if (workSwitchingId) return;
    setWorkMenuOpen(false);
    setWorkDialog({ mode: "rename", work, title: work.title, error: null, submitting: false });
  };

  const openDiscardWorkDialog = (work: WorkDto) => {
    if (workSwitchingId) return;
    setWorkMenuOpen(false);
    setWorkDialog({ mode: "discard", work, error: null, submitting: false });
  };

  const updateWorkDialogTitle = (title: string) => {
    setWorkDialog((prev) => {
      if (!prev || prev.mode === "discard") return prev;
      return { ...prev, title, error: null };
    });
  };

  const setWorkDialogError = (message: string) => {
    setWorkDialog((prev) => (prev ? { ...prev, error: message, submitting: false } : prev));
  };

  const setWorkDialogSubmitting = (submitting: boolean) => {
    setWorkDialog((prev) => (prev ? { ...prev, submitting } : prev));
  };

  const handleSubmitWorkDialog = async () => {
    if (!workDialog || workDialog.submitting || workSwitchingId) return;

    if (workDialog.mode === "create") {
      const title = normalizeWorkTitle(workDialog.title);
      if (!isValidWorkTitle(title)) {
        setWorkDialogError(WORKBENCH.workTitleRequired);
        return;
      }

      setWorkDialogSubmitting(true);
      try {
        const created = await createWork({ title });
        setWorks((prev) => [created, ...prev.filter((item) => item.id !== created.id)]);
        setWorkDialog(null);
        await openWork(created);
      } catch {
        setWorkDialogError(WORKBENCH.createWorkFailure);
      }
      return;
    }

    if (workDialog.mode === "rename") {
      const title = normalizeWorkTitle(workDialog.title);
      if (!isValidWorkTitle(title)) {
        setWorkDialogError(WORKBENCH.workTitleRequired);
        return;
      }

      setWorkDialogSubmitting(true);
      try {
        const renamed = await renameWork(workDialog.work.id, {
          title,
          revision: workDialog.work.revision,
        });
        setWorks((prev) => prev.map((item) => (item.id === renamed.id ? renamed : item)));
        if (currentWorkRef.current?.id === renamed.id) {
          currentWorkRef.current = renamed;
        }
        if (previousWorkRef.current?.id === renamed.id) {
          previousWorkRef.current = renamed;
        }
        if (context.workId === renamed.id) {
          setContext({ workTitle: renamed.title });
        }
        setWorkDialog(null);
      } catch {
        setWorkDialogError(WORKBENCH.workUpdateFailure);
      }
      return;
    }

    setWorkDialogSubmitting(true);
    try {
      const discarded = await discardWork(workDialog.work.id, {
        revision: workDialog.work.revision,
      });
      let remainingWorks = works.filter((item) => item.id !== discarded.id);
      try {
        remainingWorks = (await listWorks()).filter((item) => item.id !== discarded.id);
      } catch {
        // The discard already succeeded; keep the UI moving with the locally known list.
      }
      setWorks(remainingWorks);
      setWorkDialog(null);
      if (previousWorkRef.current?.id === discarded.id) {
        previousWorkRef.current = null;
      }
      if (currentWorkRef.current?.id === discarded.id) {
        currentWorkRef.current = null;
      }

      if (context.workId === discarded.id) {
        const previousWork = previousWorkRef.current;
        const preferredFallback = previousWork
          ? remainingWorks.find((item) => item.id === previousWork.id)
          : null;
        const nextWork =
          preferredFallback ??
          remainingWorks[0] ??
          (await createWork({ title: WORKBENCH.unnamedWorkTitle }));
        setWorks((prev) => [nextWork, ...prev.filter((item) => item.id !== nextWork.id)]);
        await openWork(nextWork);
      }
    } catch {
      setWorkDialogError(WORKBENCH.workDeleteFailure);
    }
  };

  const openAssistantNameDialog = () => {
    setAssistantNameDraft(
      assistantDisplayName === DEFAULT_ASSISTANT_DISPLAY_NAME ? "" : assistantDisplayName,
    );
    setAssistantNameError(null);
    setAssistantNameDialogOpen(true);
  };

  const applyAssistantDisplayName = async (value: string) => {
    if (!context.workId || assistantNameSaving) return;
    setAssistantNameSaving(true);
    setAssistantNameError(null);

    try {
      const savedName = await setAssistantDisplayName(context.workId, value);
      setAssistantDisplayNameState(savedName);
      setAssistantNameDraft(savedName === DEFAULT_ASSISTANT_DISPLAY_NAME ? "" : savedName);
      setContext({ assistantDisplayName: savedName });
      setAssistantNameDialogOpen(false);
    } catch {
      setAssistantNameError(WORKBENCH.assistantDisplayNameFailure);
    } finally {
      setAssistantNameSaving(false);
    }
  };

  const handleAssistantNameReset = async () => {
    if (!context.workId || assistantNameSaving) return;
    setAssistantNameSaving(true);
    setAssistantNameError(null);

    try {
      const savedName = await resetAssistantDisplayName(context.workId);
      setAssistantDisplayNameState(savedName);
      setAssistantNameDraft("");
      setContext({ assistantDisplayName: savedName });
      setAssistantNameDialogOpen(false);
    } catch {
      setAssistantNameError(WORKBENCH.assistantDisplayNameFailure);
    } finally {
      setAssistantNameSaving(false);
    }
  };

  const openModelProviderDialog = async () => {
    setModelProviderMessage(null);

    if (modelProviderState) {
      const draft = modelProviderDraftFromState(modelProviderState);
      setModelProviderDraft(draft);
      setModelProviderDialogOpen(true);
      void loadModelProviderModels(draft, modelProviderState);
      return;
    }

    try {
      const state = await loadAndSyncModelProviderState();
      const draft = modelProviderDraftFromState(state);
      setModelProviderState(state);
      setModelProviderDraft(draft);
      void loadModelProviderModels(draft, state);
    } catch (error) {
      const detail = errorDetail(error);
      setModelProviderMessage(
        detail
          ? WORKBENCH.modelProviderLoadFailureDetail(detail)
          : WORKBENCH.modelProviderLoadFailure,
      );
    } finally {
      setModelProviderDialogOpen(true);
    }
  };

  const handleModelProviderDialogOpenChange = (open: boolean) => {
    if (open) {
      void openModelProviderDialog();
      return;
    }

    setModelProviderDialogOpen(false);
  };

  const updateModelProviderDraftProvider = (provider: ProviderId) => {
    const draft = modelProviderDraftForProvider(modelProviderState, provider);
    setModelProviderDraft(draft);
    setModelProviderMessage(null);
    void loadModelProviderModels(draft, modelProviderState);
  };

  const modelProviderApiKeyForSubmit = async (
    draft: ModelProviderDraft = modelProviderDraft,
  ): Promise<string | null> => {
    const trimmed = draft.apiKey.trim();
    if (draft.clearApiKey) return null;
    if (trimmed) return trimmed;
    if (draft.apiKeyConfigured && draft.provider) {
      return await getStoredProviderApiKey(draft.provider);
    }
    return null;
  };

  const loadModelProviderModels = async (
    draft: ModelProviderDraft,
    state: ModelProviderRuntimeState | null,
  ) => {
    const requestId = modelProviderModelsRequestRef.current + 1;
    modelProviderModelsRequestRef.current = requestId;
    setModelProviderModels([]);
    setModelProviderModelsMessage(null);

    // provider 未选择（""）或 runtime state 未就绪时不发请求。
    if (!state || draft.provider === "") {
      setModelProviderModelsLoading(false);
      return;
    }

    if (modelProviderDraftHasInvalidEndpoint(draft, state)) {
      setModelProviderModelsLoading(false);
      setModelProviderModelsMessage(WORKBENCH.modelProviderEndpointInvalid);
      return;
    }

    setModelProviderModelsLoading(true);

    try {
      const result = await listProviderModels({
        provider: draft.provider,
        endpoint: draft.endpoint,
        apiKey: await modelProviderApiKeyForSubmit(draft),
        clearApiKey: draft.clearApiKey,
      });

      if (modelProviderModelsRequestRef.current !== requestId) return;

      setModelProviderModels(result.models);
      setModelProviderModelsMessage(
        result.ok ? null : result.message || WORKBENCH.modelProviderModelsLoadFailure,
      );

      if (result.models.length > 0) {
        setModelProviderDraft((prev) => {
          if (prev.provider !== draft.provider) return prev;
          if (result.models.some((model) => model.id === prev.model)) return prev;
          return { ...prev, model: result.models[0]?.id ?? prev.model };
        });
      }
    } catch (error) {
      if (modelProviderModelsRequestRef.current !== requestId) return;

      const detail = errorDetail(error);
      setModelProviderModels([]);
      setModelProviderModelsMessage(
        detail
          ? WORKBENCH.modelProviderModelsLoadFailureDetail(detail)
          : WORKBENCH.modelProviderModelsLoadFailure,
      );
    } finally {
      if (modelProviderModelsRequestRef.current === requestId) {
        setModelProviderModelsLoading(false);
      }
    }
  };

  const handleModelProviderTest = async () => {
    if (modelProviderTesting) return;
    // 未选择 provider 时不向后端发无主请求；打开对话框后会由 runtime state 填充。
    if (modelProviderDraft.provider === "") return;
    if (modelProviderDraftHasInvalidEndpoint(modelProviderDraft, modelProviderState)) {
      setModelProviderMessage(WORKBENCH.modelProviderEndpointInvalid);
      return;
    }

    setModelProviderTesting(true);
    setModelProviderMessage(null);

    try {
      const result = await testProviderConnection({
        provider: modelProviderDraft.provider,
        model: modelProviderDraft.model,
        endpoint: modelProviderDraft.endpoint,
        apiKey: await modelProviderApiKeyForSubmit(),
        clearApiKey: modelProviderDraft.clearApiKey,
        thinking: modelProviderDraft.thinking,
        reasoningEffort: modelProviderDraft.reasoningEffort,
      });

      setModelProviderMessage(
        result.ok && result.connected !== false
          ? WORKBENCH.modelProviderTestSuccess
          : result.message || WORKBENCH.modelProviderTestFailure,
      );
    } catch (error) {
      const detail = errorDetail(error);
      setModelProviderMessage(
        detail
          ? WORKBENCH.modelProviderTestFailureDetail(detail)
          : WORKBENCH.modelProviderTestFailure,
      );
    } finally {
      setModelProviderTesting(false);
    }
  };

  const handleModelProviderSave = async () => {
    if (modelProviderSaving) return;
    // 未选择 provider 时没有可保存的运行时配置；打开对话框后会由 runtime state 填充。
    if (modelProviderDraft.provider === "") return;
    if (modelProviderDraftHasInvalidEndpoint(modelProviderDraft, modelProviderState)) {
      setModelProviderMessage(WORKBENCH.modelProviderEndpointInvalid);
      return;
    }

    setModelProviderSaving(true);
    setModelProviderMessage(null);

    try {
      const state = await saveAndApplyModelProviderConfig({
        provider: modelProviderDraft.provider,
        model: modelProviderDraft.model,
        endpoint: modelProviderDraft.endpoint,
        apiKey: await modelProviderApiKeyForSubmit(),
        clearApiKey: modelProviderDraft.clearApiKey,
        thinking: modelProviderDraft.thinking,
        reasoningEffort: modelProviderDraft.reasoningEffort,
        purposeModels: modelProviderDraft.purposeModels,
      });

      setModelProviderState(state);
      setModelProviderDraft(modelProviderDraftFromState(state));
      setModelProviderDialogOpen(false);
      await refreshLlmHealth();
    } catch (error) {
      const detail = errorDetail(error);
      setModelProviderMessage(
        detail
          ? WORKBENCH.modelProviderSaveFailureDetail(detail)
          : WORKBENCH.modelProviderSaveFailure,
      );
    } finally {
      setModelProviderSaving(false);
    }
  };

  const traceUnavailableSummary = (): TraceSummaryView => ({
    primaryReason: TRACE.replayUnavailable,
    decisionLabel: displayName("decision", "unknown"),
    goal: null,
    contextSources: [],
    missions: [],
    detailLines: [],
    integrityNote: TRACE.integrityNote,
  });

  const openTraceDialog = async (turnId: string, traceSummary?: Record<string, unknown>) => {
    const fallbackSummary = toAuthorTraceSummary(traceSummary);
    if (fallbackSummary) setTraceDialog({ turnId, summary: fallbackSummary });

    const workId = context.workId;
    const sessionId = readOnlySession?.id ?? activeSessionIdRef.current;
    if (!workId || workId === "lobby" || !sessionId) {
      if (!fallbackSummary) setTraceDialog({ turnId, summary: traceUnavailableSummary() });
      return;
    }

    try {
      const replay = await getTurnReplay(workId, sessionId, turnId);
      const mergedTraceSummary = traceSummary
        ? { ...traceSummary, ...replay.trace_summary }
        : replay.trace_summary;
      const replaySummary = toAuthorTraceSummary(mergedTraceSummary, replay.replay_report);
      if (replaySummary) setTraceDialog({ turnId, summary: replaySummary });
    } catch {
      if (!fallbackSummary) setTraceDialog({ turnId, summary: traceUnavailableSummary() });
    }
  };

  const llmBadgeClassName = [
    styles.riskBadge,
    llmConnected === null
      ? styles.riskBadgeNeutral
      : llmConnected
        ? styles.riskBadgeOk
        : styles.riskBadgeError,
  ].join(" ");
  const serviceBadgeClassName = [
    styles.riskBadge,
    socketConnected ? styles.riskBadgeOk : styles.riskBadgeNeutral,
  ].join(" ");
  const leftColumnClassName = [styles.leftColumn, isPanelOpen ? styles.leftColumnDimmed : ""].join(
    " ",
  );
  // DS03：已失活的历史任务不再计入顶栏「进行中任务」聚合；多任务并发时如实报出数量。
  const liveNonTerminalRuns = visibleAgentRuns.filter(
    (candidate) =>
      !TERMINAL_AGENT_RUN_STATUSES.has(candidate.status) &&
      agentRunRuntimeAuthority(candidate) !== "dead",
  );
  const singleActiveRun = liveNonTerminalRuns.length === 1 ? liveNonTerminalRuns[0] : null;
  const activeAgentRunTaskLabel =
    liveNonTerminalRuns.length > 1
      ? WORKBENCH.taskMultiAgentRunLabel(liveNonTerminalRuns.length)
      : singleActiveRun
        ? singleActiveRun.status === "paused"
          ? WORKBENCH.taskAgentRunPausedLabel
          : singleActiveRun.status === "awaiting_author"
            ? WORKBENCH.taskAgentRunAwaitingLabel
            : singleActiveRun.status === "pausing"
              ? WORKBENCH.taskAgentRunPausingLabel
              : singleActiveRun.status === "cancelling"
                ? WORKBENCH.taskAgentRunCancellingLabel
                : WORKBENCH.taskAgentRunRunningLabel
        : null;
  const taskStatusLabel = workSwitchingId
    ? WORKBENCH.taskSwitchingLabel
    : (activeAgentRunTaskLabel ??
      (longRun.status === "running"
        ? WORKBENCH.taskRunningLabel(longRun.budgetUsed)
        : longRun.status === "checkpoint"
          ? WORKBENCH.taskCheckpointLabel
          : longRun.status === "completed"
            ? WORKBENCH.taskCompletedLabel
            : longRun.status === "failed"
              ? WORKBENCH.taskFailedLabel
              : WORKBENCH.taskIdleLabel));
  const modelStatusLabel =
    llmConnected === null
      ? WORKBENCH.modelCheckingLabel
      : llmConnected
        ? WORKBENCH.modelConnectedLabel
        : WORKBENCH.modelDisconnectedLabel;
  const modelStatusTitle = llmConnected
    ? WORKBENCH.modelStatusTitle(llmModel)
    : llmMessage || WORKBENCH.modelDisconnectedTitle;
  const selectedProviderOption = modelProviderState
    ? providerOption(modelProviderState.options, modelProviderState.selectedProvider)
    : null;
  const draftProviderOption = modelProviderState
    ? providerOption(modelProviderState.options, modelProviderDraft.provider)
    : null;
  const modelProviderStatusTitle = selectedProviderOption
    ? `${providerDisplayName(selectedProviderOption)} · ${modelStatusTitle}`
    : modelStatusTitle;
  const modelProviderEndpointInvalid = modelProviderDraftHasInvalidEndpoint(
    modelProviderDraft,
    modelProviderState,
  );
  const modelProviderSaveDisabled =
    modelProviderDraft.provider === "" ||
    !modelProviderState ||
    modelProviderSaving ||
    modelProviderTesting ||
    modelProviderModelsLoading ||
    modelProviderEndpointInvalid ||
    modelProviderDraft.model.trim() === "" ||
    modelProviderModels.length === 0;

  // B23 CP4：控制坞元素单点——活动 run 与失活 bounded run 复用同一元素。失活 bounded
  // run（含已收口为 failed 的终态）只渲染过期分支：过期说明 + 唯一「重新发起任务」，
  // restart 显式绑定该 run，prefill 不会被新 run 或终态过滤影响。
  const agentRunDock =
    latestAgentRun === null ? null : (
      <AgentRunControlDock
        run={latestAgentRun}
        events={latestAgentRunEvents}
        canPause={canPauseAgentRun}
        canResume={canResumeAgentRun}
        canCancel={canCancelAgentRun}
        runtimeAuthority={latestAgentRunAuthority}
        awaitingInput={awaitingAuthorInputRequired}
        commandInFlight={agentCommandInFlight}
        noticeText={agentCommandNoticeText}
        hasSteerInput={hasSteerInput}
        modelQuestionInputMode={answeringRun !== null ? inputMode.mode : undefined}
        onCommand={(command) => {
          void handleAgentCommand(command);
        }}
        onRequestCancel={() => setTerminationTargetId(latestAgentRun.run_id)}
        onRestartTask={() => handleRestartDeadAgentRunTask(latestAgentRun)}
        onWriterTimeoutRetry={() => {
          void submitAgentSteer(latestAgentRun, WORKBENCH.agentRunWriterTimeoutRetryPrompt);
        }}
        onInteract={() => setFocusedAgentRunId(latestAgentRun.run_id)}
      />
    );

  return (
    <div className={styles.workbench}>
      {/* 顶部上下文栏 (Top Context Bar) */}
      <div className={styles.topBar}>
        <div className={styles.contextGroup}>
          <DropdownMenu.Root open={workMenuOpen} onOpenChange={setWorkMenuOpen}>
            <DropdownMenu.Trigger asChild>
              <button
                className={styles.workSwitcherButton}
                disabled={workSwitchingId !== null}
                title={WORKBENCH.workMenuTitle}
              >
                <BookOpen size={16} aria-hidden="true" />
                <span className={styles.titleText}>{visibleWorkTitle}</span>
                <ChevronDown size={14} aria-hidden="true" />
              </button>
            </DropdownMenu.Trigger>
            <DropdownMenu.Portal>
              <DropdownMenu.Content className={styles.workMenu} align="start" sideOffset={8}>
                <div className={styles.workMenuHeader}>
                  <span>{WORKBENCH.workMenuTitle}</span>
                  <button
                    className={styles.workMenuIconButton}
                    type="button"
                    title={WORKBENCH.workMenuRefresh}
                    onClick={(event) => {
                      event.preventDefault();
                      void handleRefreshWorks();
                    }}
                  >
                    <RefreshCw size={14} aria-hidden="true" />
                  </button>
                </div>
                {works.length === 0 ? (
                  <div className={styles.workMenuEmpty}>{WORKBENCH.workMenuEmpty}</div>
                ) : (
                  works.map((work) => {
                    const isCurrent = work.id === context.workId;
                    const duplicateIndex = duplicateWorkTitleIndex(work, works);
                    return (
                      <div key={work.id} className={styles.workMenuRow}>
                        <DropdownMenu.Item
                          className={isCurrent ? styles.workMenuItemActive : styles.workMenuItem}
                          disabled={workSwitchingId !== null}
                          onSelect={(event) => {
                            event.preventDefault();
                            void handleSelectWork(work);
                          }}
                        >
                          <span className={styles.workMenuItemTitle}>
                            <span>{work.title}</span>
                            {duplicateIndex !== null && (
                              <span className={styles.workMenuItemMeta}>
                                {WORKBENCH.workMenuDuplicateIndex(duplicateIndex)}
                              </span>
                            )}
                          </span>
                          {isCurrent && (
                            <span className={styles.workMenuCurrent}>
                              {WORKBENCH.workMenuCurrent}
                            </span>
                          )}
                        </DropdownMenu.Item>
                        <button
                          className={styles.workMenuIconButton}
                          type="button"
                          title={WORKBENCH.workMenuRename}
                          disabled={workSwitchingId !== null}
                          onClick={() => openRenameWorkDialog(work)}
                        >
                          <Pencil size={13} aria-hidden="true" />
                        </button>
                        <button
                          className={styles.workMenuIconButton}
                          type="button"
                          title={WORKBENCH.workMenuDelete}
                          disabled={workSwitchingId !== null}
                          onClick={() => openDiscardWorkDialog(work)}
                        >
                          <Trash2 size={13} aria-hidden="true" />
                        </button>
                      </div>
                    );
                  })
                )}
                <DropdownMenu.Separator className={styles.workMenuSeparator} />
                <DropdownMenu.Item
                  className={styles.workMenuCreate}
                  disabled={workSwitchingId !== null}
                  onSelect={(event) => {
                    event.preventDefault();
                    openCreateWorkDialog();
                  }}
                >
                  <Plus size={14} aria-hidden="true" />
                  <span>{WORKBENCH.workMenuCreate}</span>
                </DropdownMenu.Item>
                <DropdownMenu.Item
                  className={styles.workMenuCreate}
                  disabled={workSwitchingId !== null}
                  onSelect={(event) => {
                    event.preventDefault();
                    void handleCreateUnnamedWork();
                  }}
                >
                  <Plus size={14} aria-hidden="true" />
                  <span>{WORKBENCH.workMenuQuickCreate}</span>
                </DropdownMenu.Item>
              </DropdownMenu.Content>
            </DropdownMenu.Portal>
          </DropdownMenu.Root>
          <Dialog.Root
            open={workDialog !== null}
            onOpenChange={(open) => {
              if (!open && !workDialog?.submitting) setWorkDialog(null);
            }}
          >
            <Dialog.Portal>
              <Dialog.Overlay className={styles.dialogOverlay} />
              <Dialog.Content className={styles.dialogContent}>
                {workDialog && (
                  <>
                    <Dialog.Title className={styles.dialogTitle}>
                      {workDialog.mode === "create"
                        ? WORKBENCH.workCreateDialogTitle
                        : workDialog.mode === "rename"
                          ? WORKBENCH.workRenameDialogTitle
                          : WORKBENCH.workDeleteDialogTitle}
                    </Dialog.Title>
                    <Dialog.Description className={styles.dialogDescription}>
                      {workDialog.mode === "discard"
                        ? WORKBENCH.workDeleteDescription(workDialog.work.title)
                        : WORKBENCH.workTitleField}
                    </Dialog.Description>
                    {workDialog.mode === "discard" ? (
                      <>
                        <div className={styles.dialogStatus}>
                          {WORKBENCH.workDeleteDescription(workDialog.work.title)}
                        </div>
                        <div className={styles.dialogHint}>{WORKBENCH.workDeleteDetail}</div>
                      </>
                    ) : (
                      <>
                        <label className={styles.dialogLabel} htmlFor="work-title-input">
                          {WORKBENCH.workTitleField}
                        </label>
                        <input
                          id="work-title-input"
                          className={styles.dialogInput}
                          value={workDialog.title}
                          maxLength={120}
                          placeholder={WORKBENCH.workTitlePlaceholder}
                          disabled={workDialog.submitting}
                          onChange={(event) => updateWorkDialogTitle(event.target.value)}
                          onKeyDown={(event) => {
                            if (event.key === "Enter") {
                              event.preventDefault();
                              void handleSubmitWorkDialog();
                            }
                          }}
                        />
                      </>
                    )}
                    {workDialog.error && (
                      <div className={styles.dialogError}>{workDialog.error}</div>
                    )}
                    <div className={styles.dialogActions}>
                      <button
                        className={styles.btnSecondary}
                        type="button"
                        onClick={() => setWorkDialog(null)}
                        disabled={workDialog.submitting}
                      >
                        {BUTTON.cancel}
                      </button>
                      <button
                        className={
                          workDialog.mode === "discard" ? styles.btnDanger : styles.btnPrimary
                        }
                        type="button"
                        onClick={() => void handleSubmitWorkDialog()}
                        disabled={
                          workDialog.submitting ||
                          (workDialog.mode !== "discard" && !isValidWorkTitle(workDialog.title))
                        }
                      >
                        {workDialog.mode === "create"
                          ? BUTTON.create
                          : workDialog.mode === "rename"
                            ? BUTTON.save
                            : BUTTON.delete}
                      </button>
                    </div>
                  </>
                )}
              </Dialog.Content>
            </Dialog.Portal>
          </Dialog.Root>
          <Dialog.Root open={assistantNameDialogOpen} onOpenChange={setAssistantNameDialogOpen}>
            <Dialog.Trigger asChild>
              <button
                className={styles.assistantNameButton}
                type="button"
                disabled={!hasValidRuntimeWork}
                title={WORKBENCH.assistantDisplayNameAction}
                onClick={openAssistantNameDialog}
              >
                <Bot size={15} aria-hidden="true" />
                <span className={styles.assistantNameValue}>{assistantDisplayName}</span>
              </button>
            </Dialog.Trigger>
            <Dialog.Portal>
              <Dialog.Overlay className={styles.dialogOverlay} />
              <Dialog.Content className={styles.dialogContent}>
                <Dialog.Title className={styles.dialogTitle}>
                  {WORKBENCH.assistantDisplayNameTitle}
                </Dialog.Title>
                <Dialog.Description className={styles.dialogDescription}>
                  {WORKBENCH.assistantDisplayNameDescription}
                </Dialog.Description>
                <label className={styles.dialogLabel} htmlFor="assistant-display-name-input">
                  {WORKBENCH.assistantDisplayNameField}
                </label>
                <input
                  id="assistant-display-name-input"
                  className={styles.dialogInput}
                  value={assistantNameDraft}
                  maxLength={20}
                  placeholder={WORKBENCH.assistantDisplayNamePlaceholder}
                  disabled={assistantNameSaving}
                  onChange={(event) => setAssistantNameDraft(event.target.value)}
                  onKeyDown={(event) => {
                    if (event.key === "Enter") {
                      event.preventDefault();
                      void applyAssistantDisplayName(assistantNameDraft);
                    }
                  }}
                />
                {assistantNameError && (
                  <div className={styles.dialogError}>{assistantNameError}</div>
                )}
                <div className={styles.dialogActions}>
                  <button
                    className={styles.btnSecondary}
                    type="button"
                    disabled={assistantNameSaving}
                    onClick={() => {
                      void handleAssistantNameReset();
                    }}
                  >
                    <RotateCcw size={14} aria-hidden="true" />
                    <span>{WORKBENCH.assistantDisplayNameReset}</span>
                  </button>
                  <button
                    className={styles.sendBtn}
                    type="button"
                    disabled={assistantNameSaving}
                    onClick={() => {
                      void applyAssistantDisplayName(assistantNameDraft);
                    }}
                  >
                    {assistantNameSaving
                      ? WORKBENCH.assistantDisplayNameSaving
                      : WORKBENCH.assistantDisplayNameSave}
                  </button>
                </div>
              </Dialog.Content>
            </Dialog.Portal>
          </Dialog.Root>
          <details ref={sessionTopbarRef} className={styles.sessionTopbarDetails}>
            <summary className={styles.sessionTopbarSummary}>
              <MessageCircle size={14} aria-hidden="true" />
              <span>{WORKBENCH.sessionRailSummary}</span>
            </summary>
            <div className={styles.sessionTopbarPopover}>
              <WorkspaceSessionList
                sessions={sessions}
                activeSessionId={activeSessionId}
                sessionSearch={sessionSearch}
                searchHits={sessionSearchHits}
                canCreateSession={
                  socketConnected && Boolean(context.workId) && context.workId !== "lobby"
                }
                creatingSession={creatingSession}
                onSessionSearch={(query) => {
                  void handleSessionSearch(query);
                }}
                onOpenSearchHit={(hit) => {
                  void handleOpenHistoryTurn(hit);
                }}
                onOpenSession={(session) => {
                  void handleOpenSession(session);
                }}
                onCreateSession={() => {
                  void handleCreateSession();
                }}
                onArchiveSession={(session) => {
                  void handleArchiveSession(session);
                }}
              />
            </div>
          </details>
          <button
            className={`${styles.btnSecondary} ${styles.readingModeButton}`}
            onClick={() => setMode("reading")}
          >
            {WORKBENCH.readingModeLabel}
          </button>
          <span className={styles.divider1}>/</span>
          <span className={styles.volText}>{context.volumeTitle || WORKBENCH.wholeBookLabel}</span>
        </div>
        <div className={styles.statusGroup}>
          <span className={styles.budgetText}>{taskStatusLabel}</span>
          <Dialog.Root
            open={modelProviderDialogOpen}
            onOpenChange={handleModelProviderDialogOpenChange}
          >
            <Dialog.Trigger asChild>
              <button
                className={`${llmBadgeClassName} ${styles.modelStatusButton}`}
                type="button"
                title={modelProviderStatusTitle}
              >
                <Settings2 size={13} aria-hidden="true" />
                <span className={styles.modelStatusValue}>{modelStatusLabel}</span>
              </button>
            </Dialog.Trigger>
            <Dialog.Portal>
              <Dialog.Overlay className={styles.dialogOverlay} />
              <Dialog.Content className={`${styles.dialogContent} ${styles.providerDialogContent}`}>
                <Dialog.Title className={styles.dialogTitle}>
                  {WORKBENCH.modelProviderTitle}
                </Dialog.Title>
                <Dialog.Description className={styles.dialogDescription}>
                  {WORKBENCH.modelProviderDescription}
                </Dialog.Description>
                {modelProviderState && (
                  <>
                    <label className={styles.dialogLabel} htmlFor="model-provider-select">
                      {WORKBENCH.modelProviderField}
                    </label>
                    <select
                      id="model-provider-select"
                      className={styles.dialogInput}
                      value={modelProviderDraft.provider}
                      disabled={modelProviderSaving || modelProviderTesting}
                      onChange={(event) =>
                        updateModelProviderDraftProvider(event.target.value as ProviderId)
                      }
                    >
                      {modelProviderState.options.providers.map((option) => (
                        <option key={option.id} value={option.id}>
                          {option.label}
                        </option>
                      ))}
                    </select>

                    {modelProviderDraft.provider === "openai_subscription" && (
                      <p className={styles.dialogHint}>{WORKBENCH.modelProviderSubscriptionHint}</p>
                    )}

                    {draftProviderOption?.supports_endpoint && (
                      <>
                        <label
                          className={styles.dialogLabel}
                          htmlFor="model-provider-endpoint-input"
                        >
                          {WORKBENCH.modelProviderEndpointField}
                        </label>
                        <input
                          id="model-provider-endpoint-input"
                          className={styles.dialogInput}
                          value={modelProviderDraft.endpoint}
                          maxLength={200}
                          disabled={modelProviderSaving || modelProviderTesting}
                          onChange={(event) => {
                            setModelProviderModels([]);
                            setModelProviderModelsMessage(null);
                            setModelProviderMessage(null);
                            setModelProviderDraft((prev) => ({
                              ...prev,
                              endpoint: event.target.value,
                              model: "",
                            }));
                          }}
                        />
                        {modelProviderEndpointInvalid && (
                          <div className={styles.dialogHint}>
                            {WORKBENCH.modelProviderEndpointInvalid}
                          </div>
                        )}
                      </>
                    )}

                    {draftProviderOption?.supports_api_key && (
                      <>
                        <label
                          className={styles.dialogLabel}
                          htmlFor="model-provider-api-key-input"
                        >
                          {WORKBENCH.modelProviderApiKeyField}
                        </label>
                        <input
                          id="model-provider-api-key-input"
                          className={styles.dialogInput}
                          type="password"
                          value={modelProviderDraft.apiKey}
                          maxLength={200}
                          autoComplete="off"
                          placeholder={
                            modelProviderDraft.apiKeyConfigured
                              ? WORKBENCH.modelProviderApiKeyPlaceholder
                              : undefined
                          }
                          disabled={
                            modelProviderSaving ||
                            modelProviderTesting ||
                            modelProviderDraft.clearApiKey
                          }
                          onChange={(event) => {
                            setModelProviderModels([]);
                            setModelProviderModelsMessage(null);
                            setModelProviderDraft((prev) => ({
                              ...prev,
                              apiKey: event.target.value,
                              clearApiKey: false,
                              model: "",
                            }));
                          }}
                        />
                        {modelProviderDraft.apiKeyConfigured && (
                          <div className={styles.dialogHint}>
                            {WORKBENCH.modelProviderApiKeyConfigured}
                          </div>
                        )}
                        {modelProviderDraft.apiKeyConfigured && (
                          <label className={styles.dialogCheckboxRow}>
                            <input
                              type="checkbox"
                              checked={modelProviderDraft.clearApiKey}
                              disabled={modelProviderSaving || modelProviderTesting}
                              onChange={(event) => {
                                setModelProviderModels([]);
                                setModelProviderModelsMessage(null);
                                setModelProviderDraft((prev) => ({
                                  ...prev,
                                  apiKey: "",
                                  clearApiKey: event.target.checked,
                                  model: "",
                                }));
                              }}
                            />
                            <span>{WORKBENCH.modelProviderClearApiKey}</span>
                          </label>
                        )}
                      </>
                    )}

                    <label className={styles.dialogLabel} htmlFor="model-provider-model-input">
                      {WORKBENCH.modelProviderModelField}
                    </label>
                    <div className={styles.modelSelectRow}>
                      <select
                        id="model-provider-model-input"
                        className={styles.dialogInput}
                        value={modelProviderDraft.model}
                        disabled={
                          modelProviderSaving ||
                          modelProviderTesting ||
                          modelProviderModelsLoading ||
                          modelProviderModels.length === 0
                        }
                        onChange={(event) =>
                          setModelProviderDraft((prev) => ({ ...prev, model: event.target.value }))
                        }
                      >
                        {modelProviderModels.length > 0 ? (
                          modelProviderModels.map((model) => (
                            <option key={model.id} value={model.id}>
                              {model.label}
                            </option>
                          ))
                        ) : (
                          <option value={modelProviderDraft.model}>
                            {modelProviderModelsLoading
                              ? WORKBENCH.modelProviderModelsLoading
                              : modelProviderDraft.model || WORKBENCH.modelProviderNoModels}
                          </option>
                        )}
                      </select>
                      <button
                        className={styles.modelRefreshButton}
                        type="button"
                        aria-label={WORKBENCH.modelProviderRefreshModels}
                        title={WORKBENCH.modelProviderRefreshModels}
                        disabled={
                          modelProviderSaving ||
                          modelProviderTesting ||
                          modelProviderModelsLoading ||
                          modelProviderEndpointInvalid
                        }
                        onClick={() => {
                          void loadModelProviderModels(modelProviderDraft, modelProviderState);
                        }}
                      >
                        <RefreshCw size={14} aria-hidden="true" />
                      </button>
                    </div>
                    {modelProviderModelsMessage && (
                      <div className={styles.dialogHint}>{modelProviderModelsMessage}</div>
                    )}

                    {draftProviderOption?.supports_thinking && (
                      <>
                        <label className={styles.dialogCheckboxRow}>
                          <input
                            type="checkbox"
                            checked={modelProviderDraft.thinking === "enabled"}
                            disabled={modelProviderSaving || modelProviderTesting}
                            onChange={(event) =>
                              setModelProviderDraft((prev) => ({
                                ...prev,
                                thinking: event.target.checked ? "enabled" : "disabled",
                              }))
                            }
                          />
                          <span>{WORKBENCH.modelProviderThinkingField}</span>
                          <span className={styles.dialogHint}>
                            {modelProviderDraft.thinking === "enabled"
                              ? WORKBENCH.modelProviderThinkingEnabled
                              : WORKBENCH.modelProviderThinkingDisabled}
                          </span>
                        </label>
                        {modelProviderDraft.thinking === "enabled" && (
                          <>
                            <label
                              className={styles.dialogLabel}
                              htmlFor="model-provider-reasoning-input"
                            >
                              {WORKBENCH.modelProviderReasoningField}
                            </label>
                            <select
                              id="model-provider-reasoning-input"
                              className={styles.dialogInput}
                              value={modelProviderDraft.reasoningEffort}
                              disabled={modelProviderSaving || modelProviderTesting}
                              onChange={(event) =>
                                setModelProviderDraft((prev) => ({
                                  ...prev,
                                  reasoningEffort: normalizeReasoningEffort(event.target.value),
                                }))
                              }
                            >
                              {REASONING_EFFORT_OPTIONS.map((option) => (
                                <option key={option.value} value={option.value}>
                                  {option.label}
                                </option>
                              ))}
                            </select>
                          </>
                        )}
                      </>
                    )}
                  </>
                )}
                {modelProviderState && (
                  <>
                    <div className={styles.dialogLabel}>
                      {WORKBENCH.modelProviderPurposeSection}
                    </div>
                    <p className={styles.dialogHint}>{WORKBENCH.modelProviderPurposeHint}</p>
                    {PURPOSE_ROUTE_KEYS.map((purposeKey) => {
                      const overrideValue = modelProviderDraft.purposeModels[purposeKey] ?? "";
                      const overrideMissingFromList =
                        overrideValue !== "" &&
                        !modelProviderModels.some((model) => model.id === overrideValue);

                      return (
                        <div key={purposeKey}>
                          <label
                            className={styles.dialogLabel}
                            htmlFor={`model-provider-purpose-${purposeKey}`}
                          >
                            {MODEL_PROVIDER_PURPOSE_LABELS[purposeKey]}
                          </label>
                          <select
                            id={`model-provider-purpose-${purposeKey}`}
                            className={styles.dialogInput}
                            value={overrideValue}
                            disabled={
                              modelProviderSaving ||
                              modelProviderTesting ||
                              modelProviderModelsLoading ||
                              (modelProviderModels.length === 0 && overrideValue === "")
                            }
                            onChange={(event) => {
                              const model = event.target.value;
                              setModelProviderDraft((prev) => {
                                const next = { ...prev.purposeModels };
                                if (model) {
                                  next[purposeKey] = model;
                                } else {
                                  delete next[purposeKey];
                                }
                                return { ...prev, purposeModels: next };
                              });
                            }}
                          >
                            <option value="">{WORKBENCH.modelProviderPurposeFollowGlobal}</option>
                            {overrideMissingFromList && (
                              <option value={overrideValue}>{overrideValue}</option>
                            )}
                            {modelProviderModels.map((model) => (
                              <option key={model.id} value={model.id}>
                                {model.label}
                              </option>
                            ))}
                          </select>
                        </div>
                      );
                    })}
                  </>
                )}
                {modelProviderDialogOpen && modelProviderState && modelProviderDraft.provider && (
                  <ModelContextWindowSettings
                    key={modelProviderDraft.provider}
                    provider={modelProviderDraft.provider}
                  />
                )}
                {modelProviderMessage && (
                  <div className={styles.dialogStatus}>{modelProviderMessage}</div>
                )}
                <div className={styles.dialogActions}>
                  <button
                    className={styles.btnSecondary}
                    type="button"
                    disabled={modelProviderSaving || modelProviderTesting}
                    onClick={() => setModelProviderDialogOpen(false)}
                  >
                    {BUTTON.cancel}
                  </button>
                  <button
                    className={styles.btnSecondary}
                    type="button"
                    disabled={
                      !modelProviderState ||
                      modelProviderSaving ||
                      modelProviderTesting ||
                      modelProviderEndpointInvalid
                    }
                    onClick={() => {
                      void handleModelProviderTest();
                    }}
                  >
                    {modelProviderTesting
                      ? WORKBENCH.modelProviderTesting
                      : WORKBENCH.modelProviderTest}
                  </button>
                  <button
                    className={styles.sendBtn}
                    type="button"
                    disabled={modelProviderSaveDisabled}
                    onClick={() => {
                      void handleModelProviderSave();
                    }}
                  >
                    {modelProviderSaving
                      ? WORKBENCH.modelProviderSaving
                      : WORKBENCH.modelProviderSave}
                  </button>
                </div>
              </Dialog.Content>
            </Dialog.Portal>
          </Dialog.Root>
          <div
            className={`${serviceBadgeClassName} ${styles.syncStatus}`}
            data-connected={socketConnected ? "true" : "false"}
          >
            <span className={styles.syncStatusDot} aria-hidden="true" />
            <span>{WORKBENCH.syncStatusLabel(connectionLabel)}</span>
          </div>
        </div>
      </div>

      {/* 主工作区域 (Main Area) */}
      <div className={styles.mainArea}>
        {/* 左侧对话与输入列 (Left Column) */}
        <div className={leftColumnClassName}>
          {/* 对话流区域 (Chat Area) */}
          <div
            className={styles.chatArea}
            role="region"
            aria-label={WORKBENCH.conversationRegion}
            ref={chatAreaRef}
            onScroll={() => {
              const chatArea = chatAreaRef.current;
              if (!chatArea) return;
              chatPinnedToBottomRef.current =
                chatArea.scrollHeight - chatArea.scrollTop - chatArea.clientHeight < 64;
            }}
          >
            {isReadOnlySessionView && (
              <div className={styles.readOnlySessionBanner}>
                <div>
                  <div className={styles.readOnlySessionTitle}>
                    {WORKBENCH.sessionReadOnlyTitle}
                  </div>
                  <div className={styles.readOnlySessionDescription}>
                    {readOnlySession.title} · {WORKBENCH.sessionReadOnlyDescription}
                  </div>
                </div>
                <div className={styles.readOnlySessionActions}>
                  <button
                    type="button"
                    className={styles.btnSecondary}
                    onClick={() => {
                      void restoreActiveSessionView();
                    }}
                  >
                    {WORKBENCH.sessionBackToActive}
                  </button>
                  <button
                    type="button"
                    className={styles.btnPrimary}
                    disabled={branchingSession || !socketConnected}
                    onClick={() => {
                      void handleBranchFromReadOnlySession();
                    }}
                  >
                    {WORKBENCH.sessionBranchFromHistory}
                  </button>
                </div>
              </div>
            )}
            {transcriptPage?.has_more_before && (
              <div className={styles.transcriptHistoryLoader}>
                <button
                  type="button"
                  className={styles.btnSecondary}
                  disabled={olderTranscriptLoading}
                  onClick={() => {
                    void handleLoadOlderTranscript();
                  }}
                >
                  {olderTranscriptLoading
                    ? WORKBENCH.sessionLoadOlderLoading
                    : WORKBENCH.sessionLoadOlder}
                </button>
              </div>
            )}
            {!isReadOnlySessionView &&
              (openQuestions.data ?? [])
                .filter(
                  (result) =>
                    !messages.some((message) => message.turnResult?.turn_id === result.turn_id),
                )
                .map((result) => (
                  <section key={result.turn_id} aria-label={WORKBENCH.authorQuestionPending}>
                    {result.author_question !== null && result.author_question !== undefined && (
                      <AuthorQuestionRecord question={result.author_question} />
                    )}
                  </section>
                ))}
            {messages.map((msg, i) => {
              const messageAgentRunId = turnResultAgentRunId(msg.turnResult);
              const anchoredAgentRun =
                msg.role === "user"
                  ? (visibleAgentRuns.find((run) => messageAnchorsAgentRun(msg, run)) ?? null)
                  : null;
              const actionTriggeredAgentRun =
                msg.role === "assistant"
                  ? (visibleAgentRuns.find(
                      (run) =>
                        run.trigger?.kind === "author_action" && messageAnchorsAgentRun(msg, run),
                    ) ?? null)
                  : null;
              const pendingAgentRunAnchor =
                msg.role === "user" && msg.clientMessageId
                  ? (pendingAgentRunAnchors[msg.clientMessageId] ?? null)
                  : null;
              const shouldRenderAnchoredAgentRun = ownsActivityTail(anchoredAgentRun, i);
              const shouldRenderPendingAgentRun = shouldRenderUserAgentRunPlaceholder(msg, {
                anchoredRun: anchoredAgentRun,
                agentRunIdsRenderedInTurns,
                hasPendingAnchor: pendingAgentRunAnchor !== null,
              });
              const anchoredAgentRunEvents = anchoredAgentRun
                ? agentRunActivityEventsFor(anchoredAgentRun.run_id)
                : [];
              const actionTriggeredAgentRunEvents = actionTriggeredAgentRun
                ? agentRunActivityEventsFor(actionTriggeredAgentRun.run_id)
                : [];
              const actionTriggeredRunHasResult =
                actionTriggeredAgentRun !== null &&
                agentRunIdsRenderedInTurns.has(actionTriggeredAgentRun.run_id);
              const messageAgentRunFromState = messageAgentRunId
                ? agentRunStates[messageAgentRunId]
                : null;
              const messageAgentRunFromTurn = msg.turnResult
                ? stateFromTurnResult(msg.turnResult)
                : null;
              const messageAgentRun =
                messageAgentRunFromTurn &&
                messageAgentRunFromState &&
                TERMINAL_AGENT_RUN_STATUSES.has(messageAgentRunFromTurn.status) &&
                !TERMINAL_AGENT_RUN_STATUSES.has(messageAgentRunFromState.status)
                  ? { ...messageAgentRunFromState, ...messageAgentRunFromTurn }
                  : (messageAgentRunFromState ?? messageAgentRunFromTurn);
              const messageAgentRunEvents = messageAgentRunId
                ? agentRunActivityEventsFor(messageAgentRunId)
                : [];
              const messageKey = messageRenderKey(msg, i);
              const activityPartition = messageAgentRunId
                ? activityPartitions.get(messageAgentRunId)
                : undefined;
              const deliveryIdentity = msg.turnResult?.interaction_id ?? msg.interactionId;
              const deliveryEvents = deliveryIdentity
                ? (activityPartition?.deliveries.get(deliveryIdentity) ?? [])
                : [];
              const messageOwnsTail = ownsActivityTail(messageAgentRun, i);
              // A result may arrive before its correlated event. Keep the unpartitioned
              // process together before that result, without inventing a boundary.
              const tailBeforeResult = messageOwnsTail && deliveryEvents.length === 0;

              return (
                <Fragment key={messageKey}>
                  <div
                    className={`${msg.role === "user" ? styles.userMsg : styles.assistantMsg}${
                      highlightedTurnId !== null && msg.turnId === highlightedTurnId
                        ? ` ${styles.searchHitMessage}`
                        : ""
                    }`}
                  >
                    <div className={styles.role}>
                      {assistantRoleLabel(msg.role, assistantDisplayName)}
                    </div>
                    {msg.role === "assistant" &&
                      msg.turnResult?.frame_summary &&
                      (() => {
                        const framePresentation = framePresentationForSummary({
                          ...msg.turnResult.frame_summary,
                          decision_type: msg.turnResult.trace_summary?.decision_type,
                        });

                        return framePresentation.visible ? (
                          <div
                            className={styles.frameBadge}
                            data-frame-tone={framePresentation.tone}
                          >
                            {framePresentation.label}
                          </div>
                        ) : null;
                      })()}
                    {msg.role === "assistant" &&
                      messageAgentRun &&
                      (deliveryEvents.length > 0 || tailBeforeResult) && (
                        <AgentRunDialogueFlow
                          run={messageAgentRun}
                          events={
                            tailBeforeResult ? (activityPartition?.tail ?? []) : deliveryEvents
                          }
                          settledDelivery={!tailBeforeResult}
                          statusEvents={messageAgentRunEvents}
                          draftCharCount={
                            tailBeforeResult ? pendingDraftCharCount(msg.turnResult) : null
                          }
                          deliveredResults={deliveredResults}
                          onOpenHistory={(target) => {
                            void handleOpenHistoryTurn(target);
                          }}
                        />
                      )}

                    {msg.role === "assistant" && msg.turnResult?.author_question ? (
                      <AuthorQuestionRecord question={msg.turnResult.author_question} />
                    ) : msg.role === "assistant" ? (
                      <MarkdownText text={msg.text} />
                    ) : (
                      <div className={styles.text}>{msg.text}</div>
                    )}

                    {msg.role === "assistant" && msg.turnResult && (
                      <button
                        className={styles.traceWhyButton}
                        type="button"
                        title={TRACE.actionTitle}
                        onClick={() =>
                          void openTraceDialog(
                            msg.turnResult!.turn_id,
                            msg.turnResult!.trace_summary,
                          )
                        }
                      >
                        <CircleHelp size={14} aria-hidden="true" />
                        <span>{TRACE.actionLabel}</span>
                      </button>
                    )}

                    {msg.turnResult?.ui_cards?.map((card, ci) => {
                      // 卡片集合由 ADR-0024 决策 3 冻结（07 §4.2）；
                      // 历史仅恢复无动作的结果通告；其它决策面保留原只读边界。
                      const turnResult = msg.turnResult;
                      if (
                        !turnResult ||
                        (isReadOnlySessionView && card.card_type !== "result_card")
                      )
                        return null;
                      const cardKey = `${card.card_type}:${ci}`;
                      switch (card.card_type) {
                        case "confirmation_card":
                          return <ConfirmationCard key={cardKey} card={card} />;
                        case "candidate_set": {
                          const selectionMode = hasMultiplePerItemAdoptionUnits(turnResult, card);
                          const selectionKey = `${turnResult.turn_id}:${
                            card.candidate_set_ref ?? ci
                          }`;
                          const candidateArtifact = pendingArtifactForCard(
                            turnResult.adoption_state?.pending ?? [],
                            card,
                          );
                          const cardArtifactActions = candidateArtifact
                            ? visibleAvailableActions(turnResult).filter(
                                (action) => action.target_ref === candidateArtifact.artifact_id,
                              )
                            : [];
                          return (
                            <CandidateSetCard
                              key={cardKey}
                              card={card}
                              selectionMode={selectionMode}
                              renderArtifactActions={
                                cardArtifactActions.length > 0
                                  ? () => renderTurnActionButtons(turnResult, cardArtifactActions)
                                  : undefined
                              }
                              selectedItemId={selectedCandidateItemIds[selectionKey] ?? null}
                              onSelectItem={
                                selectionMode
                                  ? (itemId) => {
                                      setSelectedCandidateItemIds((current) => ({
                                        ...current,
                                        [selectionKey]: itemId,
                                      }));
                                    }
                                  : undefined
                              }
                              renderEmptySelectionActions={
                                selectionMode ? (
                                  <>
                                    <button type="button" className={styles.btnSecondary} disabled>
                                      {CARD.tentativeArtifact.candidateEmptyDiscardLabel}
                                    </button>
                                    <button type="button" className={styles.btnSecondary} disabled>
                                      {CARD.tentativeArtifact.candidateEmptyEditLabel}
                                    </button>
                                    <button type="button" className={styles.btnPrimary} disabled>
                                      {card.artifact_type === "work_skeleton_suggestion"
                                        ? CARD.tentativeArtifact
                                            .candidateEmptyAcceptWorkSkeletonLabel
                                        : CARD.tentativeArtifact.candidateEmptyAcceptLabel}
                                    </button>
                                  </>
                                ) : undefined
                              }
                              renderItemActions={
                                isReadOnlySessionView || !msg.turnResult
                                  ? undefined
                                  : (item, index) => {
                                      const itemActions = perItemAdoptionActions(
                                        msg.turnResult!,
                                        card,
                                        item,
                                      );
                                      if (itemActions.length === 0) return null;
                                      return (
                                        <>
                                          {renderAdoptionEffectNotices(
                                            msg.turnResult!,
                                            itemActions,
                                          )}
                                          {itemActions.map((action) => (
                                            <button
                                              key={action.action_id}
                                              type="button"
                                              className={
                                                selectionMode && action.action_type === "accept"
                                                  ? styles.btnPrimary
                                                  : styles.btnSecondary
                                              }
                                              disabled={action.enabled === false || loading}
                                              title={actionTitle(msg.turnResult!, action)}
                                              onClick={() => {
                                                if (msg.turnResult) {
                                                  handleVisibleAvailableAction(
                                                    msg.turnResult,
                                                    action,
                                                  );
                                                }
                                              }}
                                            >
                                              {selectionMode
                                                ? selectedCandidateActionLabel(
                                                    action,
                                                    index,
                                                    card.artifact_type,
                                                  )
                                                : actionLabel(msg.turnResult!, action)}
                                            </button>
                                          ))}
                                        </>
                                      );
                                    }
                              }
                            />
                          );
                        }
                        case "result_card":
                          return <ResultCard key={cardKey} card={card} />;
                        default:
                          return <DefaultCard key={cardKey} card={card} />;
                      }
                    })}

                    {(() => {
                      const turnResult = msg.turnResult;
                      if (!isReadOnlySessionView && turnResult && turnResult.quality_review) {
                        const qr = turnResult.quality_review;
                        const turnId = turnResult.turn_id;
                        const reviseAction = findCurrentPendingRevisionAction(
                          turnResult.available_actions ?? [],
                          allPendingAdoptions,
                          turnId,
                        );
                        const defaultIds = selectableQualityFindingIds(
                          qr.findings,
                          reviseAction?.quality_finding_refs,
                        );

                        return (
                          <QualityReviewCard
                            review={qr}
                            offeredFindingIds={reviseAction?.quality_finding_refs}
                            selectedFindingIds={selectedFindingIdsMap[turnId] ?? defaultIds}
                            onToggleFinding={(findingId) => {
                              setSelectedFindingIdsMap((prev) => {
                                const current = prev[turnId] ?? defaultIds;
                                const next = current.includes(findingId)
                                  ? current.filter((id) => id !== findingId)
                                  : [...current, findingId];
                                return { ...prev, [turnId]: next };
                              });
                            }}
                            onToggleAllFindings={() => {
                              setSelectedFindingIdsMap((prev) => {
                                const current = prev[turnId] ?? defaultIds;
                                const next = current.length === defaultIds.length ? [] : defaultIds;
                                return { ...prev, [turnId]: next };
                              });
                            }}
                            onRevise={
                              reviseAction
                                ? () => {
                                    const selected = (
                                      selectedFindingIdsMap[turnId] ?? defaultIds
                                    ).filter((id) => defaultIds.includes(id));
                                    if (selected.length === 0) return;
                                    void handleReviseFromFindings(turnResult, selected);
                                  }
                                : undefined
                            }
                            revising={revisionSubmittingTurnId === turnId}
                            revisionStarted={actionTriggeredAgentRun !== null}
                          />
                        );
                      }
                      return null;
                    })()}

                    {!isReadOnlySessionView &&
                      msg.turnResult?.candidate_directions &&
                      msg.turnResult.candidate_directions.length > 0 && (
                        <WorkspaceCandidatePanel
                          turnResult={msg.turnResult}
                          candidates={msg.turnResult.candidate_directions}
                          loading={loading}
                          socketConnected={socketConnected}
                          continuedCandidateRef={
                            continuedCandidatesBySourceTurn.get(msg.turnResult.turn_id) ?? null
                          }
                          onCandidateContinue={(candidateTurnResult, candidate) => {
                            void handleCandidateContinue(candidateTurnResult, candidate);
                          }}
                          onCandidateAdopt={(candidateTurnResult, action) => {
                            void handleAvailableAction(candidateTurnResult, action);
                          }}
                        />
                      )}

                    {!isReadOnlySessionView &&
                      msg.turnResult &&
                      planStepSelection(msg.turnResult).length > 0 &&
                      (() => {
                        const turnResult = msg.turnResult;
                        const steps = planStepSelection(turnResult);
                        const action = (turnResult.available_actions ?? []).find(
                          (candidate) =>
                            candidate.action_type === "agent_run_budget_selected_steps",
                        );
                        if (!action) return null;
                        const selected = selectedPlanSteps[turnResult.turn_id] ?? [];
                        const toggle = (stepRef: string) => {
                          setSelectedPlanSteps((prev) => {
                            const current = prev[turnResult.turn_id] ?? [];
                            const next = current.includes(stepRef)
                              ? current.filter((ref) => ref !== stepRef)
                              : [...current, stepRef];
                            return { ...prev, [turnResult.turn_id]: next };
                          });
                        };
                        return (
                          <div className={styles.cardActions}>
                            <div>
                              <div>{WORKBENCH.planStepSelectionTitle}</div>
                              <div>{WORKBENCH.planStepSelectionHint}</div>
                              {steps.map((step, index) => (
                                <label key={step.step_ref}>
                                  <input
                                    type="checkbox"
                                    checked={selected.includes(step.step_ref)}
                                    onChange={() => toggle(step.step_ref)}
                                  />
                                  {` ${index + 1}. ${step.description}`}
                                </label>
                              ))}
                              <button
                                type="button"
                                className={styles.btnSecondary}
                                disabled={selected.length === 0 || loading || !socketConnected}
                                onClick={() => {
                                  void handleAvailableAction(turnResult, action, {
                                    step_refs: selected,
                                  });
                                }}
                              >
                                {WORKBENCH.planStepSelectionExecute(selected.length)}
                              </button>
                            </div>
                          </div>
                        );
                      })()}

                    {!isReadOnlySessionView &&
                      msg.turnResult &&
                      visibleAvailableActions(msg.turnResult).length > 0 &&
                      (() => {
                        const pending = msg.turnResult.adoption_state?.pending ?? [];
                        const renderedArtifactIds = artifactIdsRenderedInCards(
                          pending,
                          msg.turnResult.ui_cards ?? [],
                        );
                        // B74：已贴在候选内容卡下的 artifact 动作不重复出现在底栏；
                        // 未匹配到内容卡的候选（容错/未来卡片类型）仍在底栏按对象成卡。
                        const actions = visibleAvailableActions(msg.turnResult).filter(
                          (action) =>
                            !(
                              typeof action.target_ref === "string" &&
                              renderedArtifactIds.has(action.target_ref)
                            ),
                        );
                        const groupRole = qualityRevisionActionGroupRole(msg.turnResult, actions);
                        if (actions.length === 0) return null;
                        const { groups, ungrouped } = describeCandidateActionGroups(
                          actions,
                          pending,
                          groupRole,
                        );
                        const renderActionButton = (
                          action: (typeof actions)[number],
                          secondaryOnly = false,
                        ) => (
                          <button
                            key={action.action_id}
                            type="button"
                            className={
                              secondaryOnly ? styles.btnSecondary : visibleActionClassName(action)
                            }
                            disabled={action.enabled === false || loading}
                            title={actionTitle(msg.turnResult!, action)}
                            onClick={() => {
                              if (msg.turnResult) {
                                handleVisibleAvailableAction(msg.turnResult, action);
                              }
                            }}
                          >
                            {actionLabel(msg.turnResult!, action)}
                          </button>
                        );
                        return (
                          <div className={styles.candidateActionArea}>
                            {groups.map((group) => (
                              <section
                                key={group.artifact.artifact_id}
                                className={styles.candidateActionCard}
                                aria-label={group.title}
                              >
                                <div className={styles.candidateActionCardHeader}>
                                  <span className={styles.candidateActionCardTitle}>
                                    {group.title}
                                  </span>
                                  {group.hint && (
                                    <span className={styles.candidateActionCardHint}>
                                      {group.hint}
                                    </span>
                                  )}
                                </div>
                                <div className={styles.candidateActionCardActions}>
                                  {renderAdoptionEffectNotices(msg.turnResult!, group.actions)}
                                  {group.actions.map((action) =>
                                    renderActionButton(action as (typeof actions)[number]),
                                  )}
                                </div>
                              </section>
                            ))}
                            {ungrouped.length > 0 && (
                              <div className={styles.candidateActionUngrouped}>
                                {renderAdoptionEffectNotices(msg.turnResult, ungrouped)}
                                {ungrouped.map((action) =>
                                  renderActionButton(action as (typeof actions)[number], true),
                                )}
                              </div>
                            )}
                          </div>
                        );
                      })()}
                    {msg.role === "assistant" &&
                      messageAgentRun &&
                      messageOwnsTail &&
                      !tailBeforeResult && (
                        <AgentRunDialogueFlow
                          run={messageAgentRun}
                          events={activityPartition?.tail ?? []}
                          statusEvents={messageAgentRunEvents}
                          draftCharCount={pendingDraftCharCount(msg.turnResult)}
                          deliveredResults={deliveredResults}
                          onOpenHistory={(target) => {
                            void handleOpenHistoryTurn(target);
                          }}
                        />
                      )}
                  </div>
                  {actionTriggeredAgentRun && (
                    <div className={styles.authorActionRunChain}>
                      <AuthorActionReceipt run={actionTriggeredAgentRun} />
                      {!actionTriggeredRunHasResult &&
                        ownsActivityTail(actionTriggeredAgentRun, i) && (
                          <div className={styles.assistantMsg}>
                            <div className={styles.role}>
                              {assistantRoleLabel("assistant", assistantDisplayName)}
                            </div>
                            <AgentRunDialogueFlow
                              run={actionTriggeredAgentRun}
                              events={
                                activityPartitions.get(actionTriggeredAgentRun.run_id)?.tail ?? []
                              }
                              statusEvents={actionTriggeredAgentRunEvents}
                              deliveredResults={deliveredResults}
                              onOpenHistory={(target) => {
                                void handleOpenHistoryTurn(target);
                              }}
                            />
                          </div>
                        )}
                    </div>
                  )}
                  {shouldRenderAnchoredAgentRun && (
                    <div className={styles.assistantMsg}>
                      <div className={styles.role}>
                        {assistantRoleLabel("assistant", assistantDisplayName)}
                      </div>
                      <AgentRunDialogueFlow
                        run={anchoredAgentRun}
                        events={
                          anchoredAgentRun
                            ? (activityPartitions.get(anchoredAgentRun.run_id)?.tail ?? [])
                            : []
                        }
                        statusEvents={anchoredAgentRunEvents}
                        deliveredResults={deliveredResults}
                        onOpenHistory={(target) => {
                          void handleOpenHistoryTurn(target);
                        }}
                      />
                    </div>
                  )}
                  {shouldRenderPendingAgentRun && (
                    <div className={styles.assistantMsg}>
                      <div className={styles.role}>
                        {assistantRoleLabel("assistant", assistantDisplayName)}
                      </div>
                      <AgentRunDialogueFlow run={null} events={[]} preparing />
                    </div>
                  )}
                </Fragment>
              );
            })}

            {shouldRenderStandaloneAgentRun && (
              <div className={styles.assistantMsg}>
                <div className={styles.role}>
                  {assistantRoleLabel("assistant", assistantDisplayName)}
                </div>
                <AgentRunDialogueFlow
                  run={latestAgentRun}
                  events={
                    latestAgentRun
                      ? (activityPartitions.get(latestAgentRun.run_id)?.tail ?? [])
                      : []
                  }
                  statusEvents={latestAgentRunEvents}
                  deliveredResults={deliveredResults}
                />
              </div>
            )}

            {loading &&
              !hasActiveAgentRun &&
              !shouldRenderStandaloneAgentRun &&
              !hasPendingAgentRunAnchor && (
                <div className={styles.assistantMsg}>
                  <div className={styles.role}>
                    {assistantRoleLabel("assistant", assistantDisplayName)}
                  </div>
                  <AgentRunDialogueFlow run={null} events={[]} preparing />
                </div>
              )}
          </div>

          <Dialog.Root
            open={traceDialog !== null}
            onOpenChange={(open) => {
              if (!open) setTraceDialog(null);
            }}
          >
            <Dialog.Portal>
              <Dialog.Overlay className={styles.dialogOverlay} />
              <Dialog.Content
                className={`${styles.dialogContent} ${styles.traceDialogContent}`}
                aria-describedby={undefined}
              >
                {traceDialog && (
                  <>
                    <Dialog.Title className={styles.dialogTitle}>
                      {traceDialog.summary.decisionLabel}
                    </Dialog.Title>
                    <div className={styles.traceSection}>
                      <div className={styles.traceValue}>{traceDialog.summary.primaryReason}</div>
                    </div>
                    {/* WR01c：结构化使命区块（本章使命/本轮规划使命：一句话+逐条+依据） */}
                    {traceDialog.summary.missions.map((mission) => (
                      <div className={styles.traceSection} key={mission.label}>
                        <div className={styles.traceLabel}>
                          {mission.label}
                          {mission.statusLabel ? `（${mission.statusLabel}）` : ""}
                        </div>
                        <div className={styles.traceValue}>{mission.statement}</div>
                        {(mission.mustAdvance.length > 0 || mission.mustAvoid.length > 0) && (
                          <ul className={styles.traceDetailList}>
                            {mission.mustAdvance.map((item) => (
                              <li key={`advance-${item.text}`}>
                                {TRACE.missionSection.advancePrefix}
                                {item.text}
                                {item.basisLabel
                                  ? `（${TRACE.missionSection.basisPrefix}${item.basisLabel}）`
                                  : ""}
                              </li>
                            ))}
                            {mission.mustAvoid.map((item) => (
                              <li key={`avoid-${item.text}`}>
                                {TRACE.missionSection.avoidPrefix}
                                {item.text}
                                {item.basisLabel
                                  ? `（${TRACE.missionSection.basisPrefix}${item.basisLabel}）`
                                  : ""}
                              </li>
                            ))}
                          </ul>
                        )}
                      </div>
                    ))}
                    <div className={styles.traceSection}>
                      <div className={styles.traceLabel}>{TRACE.contextLabel}</div>
                      {traceDialog.summary.contextSources.length > 0 ? (
                        <div className={styles.traceChipRow}>
                          {traceDialog.summary.contextSources.map((source) => (
                            <div key={source.key} className={styles.traceSourceItem}>
                              <span className={styles.traceChip}>{source.label}</span>
                              {source.summary && (
                                <span className={styles.traceSourceSummary}>{source.summary}</span>
                              )}
                            </div>
                          ))}
                        </div>
                      ) : (
                        <div className={styles.traceValue}>{TRACE.noContext}</div>
                      )}
                    </div>
                    {traceDialog.summary.detailLines.length > 0 && (
                      <div className={styles.traceSection}>
                        <div className={styles.traceLabel}>{TRACE.detailLabel}</div>
                        <ul className={styles.traceDetailList}>
                          {traceDialog.summary.detailLines.map((line) => (
                            <li key={line}>{line}</li>
                          ))}
                        </ul>
                      </div>
                    )}
                    <div className={styles.traceIntegrityNote}>
                      {traceDialog.summary.integrityNote}
                    </div>
                  </>
                )}
              </Dialog.Content>
            </Dialog.Portal>
          </Dialog.Root>

          {/* 修改后保存：编辑弹窗 (edit_then_accept) */}
          <Dialog.Root
            open={editDialog !== null}
            onOpenChange={(open) => {
              if (!open) setEditDialog((current) => (current?.submitting ? current : null));
            }}
          >
            <Dialog.Portal>
              <Dialog.Overlay className={styles.dialogOverlay} />
              <Dialog.Content
                className={`${styles.dialogContent} ${styles.editDialogContent}`}
                onEscapeKeyDown={(event) => {
                  if (editSubmitting) event.preventDefault();
                }}
                onInteractOutside={(event) => {
                  if (editSubmitting) event.preventDefault();
                }}
              >
                <Dialog.Title className={styles.dialogTitle}>
                  {CARD.tentativeArtifact.editDialogTitle}
                </Dialog.Title>
                <Dialog.Description
                  className={
                    editDialog?.mode === "items" ? styles.dialogHint : styles.dialogDescription
                  }
                >
                  {editDialog?.mode === "items"
                    ? editDialog.scope === "whole_chapter"
                      ? CARD.tentativeArtifact.editWholeItemsDescription
                      : CARD.tentativeArtifact.editItemsDescription
                    : CARD.tentativeArtifact.editDialogDescription}
                  {editDialog?.mode === "text" &&
                    (() => {
                      const notice = adoptionEffectNotice(
                        artifactForAction(editDialog.turnResult, editDialog.action),
                        runtimeState.adoption.resolvedArtifactsById,
                      );
                      return notice ? (
                        <span className={styles.adoptionEffectNotice}>{notice}</span>
                      ) : null;
                    })()}
                </Dialog.Description>
                <div className={styles.editFields}>
                  {editDialog?.mode === "items" ? (
                    editDialog.items.map((item, index) => (
                      <label key={item.item_id} className={styles.editField}>
                        <span className={styles.dialogLabel}>
                          {CARD.tentativeArtifact.editItemLabel(index + 1)}
                        </span>
                        {item.title !== "" && <span>{item.title}</span>}
                        <textarea
                          className={styles.editTextarea}
                          value={item.body}
                          placeholder={CARD.tentativeArtifact.editPlaceholder}
                          disabled={editSubmitting}
                          onChange={(event) => {
                            const body = event.target.value;
                            setEditDialog((current) =>
                              current === editDialog &&
                              current?.mode === "items" &&
                              !current.submitting
                                ? {
                                    ...current,
                                    failed: false,
                                    items: current.items.map((entry) =>
                                      entry.item_id === item.item_id ? { ...entry, body } : entry,
                                    ),
                                  }
                                : current,
                            );
                          }}
                        />
                      </label>
                    ))
                  ) : (
                    <textarea
                      className={styles.editTextarea}
                      value={editDialog?.mode === "text" ? editDialog.text : ""}
                      placeholder={CARD.tentativeArtifact.editPlaceholder}
                      disabled={editSubmitting}
                      onChange={(event) => {
                        const text = event.target.value;
                        setEditDialog((current) =>
                          current === editDialog && current?.mode === "text" && !current.submitting
                            ? { ...current, text, failed: false }
                            : current,
                        );
                      }}
                    />
                  )}
                </div>
                {editDialog?.failed && (
                  <div className={styles.dialogError} role="alert">
                    {CARD.tentativeArtifact.editFailureHint}
                  </div>
                )}
                <div className={styles.dialogActions}>
                  <button
                    className={styles.btnSecondary}
                    type="button"
                    disabled={editSubmitting}
                    onClick={() =>
                      setEditDialog((current) => (current?.submitting ? current : null))
                    }
                  >
                    {CARD.tentativeArtifact.editCancelLabel}
                  </button>
                  <button
                    className={styles.sendBtn}
                    type="button"
                    disabled={editSubmitting || !editHasContent}
                    onClick={() => {
                      void submitEditThenAccept();
                    }}
                  >
                    {CARD.tentativeArtifact.editConfirmLabel}
                  </button>
                </div>
              </Dialog.Content>
            </Dialog.Portal>
          </Dialog.Root>

          <Dialog.Root
            open={discardDialog !== null}
            onOpenChange={(open) => {
              if (!open && !loading) setDiscardDialog(null);
            }}
          >
            <Dialog.Portal>
              <Dialog.Overlay className={styles.dialogOverlay} />
              <Dialog.Content className={styles.dialogContent}>
                <Dialog.Title className={styles.dialogTitle}>
                  {CARD.tentativeArtifact.discardDialogTitle}
                </Dialog.Title>
                <Dialog.Description className={styles.dialogDescription}>
                  {CARD.tentativeArtifact.discardDialogDescription}
                </Dialog.Description>
                {discardDialog && (
                  <div className={styles.dialogStatus}>
                    {actionLabel(discardDialog.turnResult, discardDialog.action)}
                  </div>
                )}
                <div className={styles.dialogActions}>
                  <button
                    className={styles.btnSecondary}
                    type="button"
                    disabled={loading}
                    onClick={() => setDiscardDialog(null)}
                  >
                    {BUTTON.cancel}
                  </button>
                  <button
                    className={styles.btnDanger}
                    type="button"
                    disabled={loading}
                    onClick={() => {
                      void submitDiscard();
                    }}
                  >
                    {CARD.tentativeArtifact.discardDialogConfirm}
                  </button>
                </div>
              </Dialog.Content>
            </Dialog.Portal>
          </Dialog.Root>

          <Dialog.Root
            open={terminationTargetId !== null}
            onOpenChange={(open) => {
              if (!open) setTerminationTargetId(null);
            }}
          >
            <Dialog.Portal>
              <Dialog.Overlay className={styles.dialogOverlay} />
              <Dialog.Content className={styles.dialogContent}>
                <Dialog.Title className={styles.dialogTitle}>
                  {WORKBENCH.agentRunTerminateDialogTitle}
                </Dialog.Title>
                <Dialog.Description className={styles.agentRunTerminateDescription}>
                  {WORKBENCH.agentRunTerminateDialogDescription}
                </Dialog.Description>
                <div className={styles.dialogActions}>
                  <Dialog.Close asChild>
                    <button type="button" className={styles.btnSecondary}>
                      {WORKBENCH.agentRunTerminateBack}
                    </button>
                  </Dialog.Close>
                  <button
                    type="button"
                    className={styles.btnDanger}
                    disabled={!canCancelRun(terminationTarget)}
                    onClick={() => {
                      setTerminationTargetId(null);
                      void handleAgentCommand("cancel", terminationTarget);
                    }}
                  >
                    {WORKBENCH.agentRunTerminateConfirm}
                  </button>
                </div>
              </Dialog.Content>
            </Dialog.Portal>
          </Dialog.Root>

          {/* 输入区域 (Input Area) */}
          <div className={styles.inputArea}>
            <div className={styles.composerRail}>
              {/* B23 CP4：失活 bounded run 即使已被收口为终态（failed）也保留过期坞：
                    「原任务已失效 + 重新发起任务」是唯一出口。它位于普通 composer 之上，
                    不给 composer 套「调整当前任务」语义（死 run 不能 steer）。 */}
              {!isReadOnlySessionView && renderRecoveryDock && agentRunDock && (
                <div className={styles.agentRunWorkspace}>{agentRunDock}</div>
              )}
              {!isReadOnlySessionView && currentChoice?.preservedDraft && (
                <div className={styles.agentRunInputRoutingNotice} role="status">
                  {currentChoice.preservedDraft === "revision"
                    ? WORKBENCH.revisionDraftPreserved
                    : WORKBENCH.archiveGoalDraftPreserved}
                </div>
              )}
              {!isReadOnlySessionView && explicitNewDiscussion && (
                <div className={styles.agentRunInputRoutingNotice} role="status">
                  <span>{WORKBENCH.newGoalDraftNotice}</span>
                  {currentChoice?.findingRevision && (
                    <span>
                      {WORKBENCH.findingRevisionSource(currentChoice.findingRevision.signal)}
                    </span>
                  )}
                  {currentChoice?.volumeScope && (
                    <span>
                      {WORKBENCH.nextVolumeTarget(
                        currentChoice.volumeScope.next_seq,
                        currentChoice.volumeScope.next_chapter_seq,
                      )}
                    </span>
                  )}
                  {currentChoice?.chapterTarget && (
                    <span>
                      {WORKBENCH.chapterDraftTarget(
                        currentChoice.chapterTarget.seq,
                        currentChoice.chapterTarget.title,
                      )}
                    </span>
                  )}
                  <button
                    type="button"
                    className={styles.btnSecondary}
                    onClick={() =>
                      setComposerChoice(
                        currentChoice?.chapterTarget
                          ? { ...currentChoice, chapterTarget: undefined }
                          : currentChoice?.volumeScope
                            ? { ...currentChoice, volumeScope: undefined }
                            : currentChoice?.findingRevision
                              ? { ...currentChoice, findingRevision: undefined }
                              : null,
                      )
                    }
                  >
                    {currentChoice?.chapterTarget
                      ? WORKBENCH.chapterDraftRemoveTarget
                      : currentChoice?.volumeScope
                        ? WORKBENCH.nextVolumeRemoveTarget
                        : currentChoice?.findingRevision
                          ? WORKBENCH.removeFindingRevision
                          : WORKBENCH.newGoalReturnToDefault}
                  </button>
                </div>
              )}
              {!isReadOnlySessionView &&
                !usesTaskComposer &&
                !explicitNewDiscussion &&
                agentRunInputPresentation.noticeKind !== null &&
                (inputMode.mode !== "answer_question" ||
                  agentRunInputPresentation.showRunSelector) && (
                  <AgentRunInputRoutingAids
                    presentation={agentRunInputPresentation}
                    onSelectRun={(runId) => {
                      setFocusedAgentRunId(runId);
                      setComposerChoice(null);
                    }}
                  />
                )}
              {!isReadOnlySessionView &&
                inputMode.mode === "answer_question" &&
                activeModelQuestionResult !== null && (
                  <AgentRunAnswerPrompt
                    result={activeModelQuestionResult}
                    disabled={questionReplyDisabled(activeModelQuestionResult)}
                    disabledReason={
                      questionReplyDisabled(activeModelQuestionResult)
                        ? WORKBENCH.authorQuestionUnavailable
                        : null
                    }
                    waitingSince={awaitingAuthorSince}
                    onAnswer={(action, answerText) => {
                      void handleQuestionReply(activeModelQuestionResult, action, answerText);
                    }}
                    onStartNewDiscussion={selectNewDiscussion}
                    onAbandon={() => setTerminationTargetId(answeringRun?.run_id ?? null)}
                  />
                )}
              <div
                className={
                  !isReadOnlySessionView && usesTaskComposer
                    ? styles.agentRunWorkspace
                    : styles.standardComposer
                }
                role={!isReadOnlySessionView && usesTaskComposer ? "group" : undefined}
                aria-label={
                  !isReadOnlySessionView && usesTaskComposer
                    ? WORKBENCH.agentRunWorkspaceLabel
                    : undefined
                }
              >
                {!isReadOnlySessionView && renderActiveAgentRunDock && agentRunDock}
                <div
                  className={
                    !isReadOnlySessionView && usesTaskComposer
                      ? styles.agentRunComposerRow
                      : styles.standardComposerRow
                  }
                >
                  {!isReadOnlySessionView && usesTaskComposer && (
                    <AgentRunInputRoutingAids
                      presentation={agentRunInputPresentation}
                      onSelectRun={(runId) => setFocusedAgentRunId(runId)}
                    />
                  )}
                  <textarea
                    ref={mainInputRef}
                    rows={3}
                    className={styles.inputBox}
                    aria-label={
                      inputMode.mode === "answer_question"
                        ? WORKBENCH.authorQuestionAnswerModeLabel
                        : inputMode.mode === "steer"
                          ? WORKBENCH.agentRunWorkspaceInputLabel
                          : WORKBENCH.inputPlaceholder
                    }
                    value={inputText}
                    onChange={(e) => {
                      const text = e.target.value;
                      updateCurrentComposerDraft((current) => ({
                        text,
                        choice: current.choice
                          ? { ...current.choice, preservedDraft: false }
                          : null,
                      }));
                    }}
                    onKeyDown={handleKeyDown}
                    placeholder={
                      budgetShortfallAwaiting
                        ? WORKBENCH.agentRunBudgetShortfallPlaceholder
                        : inputMode.mode === "answer_question"
                          ? WORKBENCH.authorQuestionAnswerPlaceholder
                          : inputMode.mode === "steer"
                            ? awaitingAuthorInputRequired
                              ? WORKBENCH.agentRunAwaitingInputPlaceholder
                              : WORKBENCH.agentRunMainInputSteerPlaceholder
                            : WORKBENCH.inputPlaceholder
                    }
                    disabled={!socketConnected || isPanelOpen || isReadOnlySessionView}
                  />
                  {!isReadOnlySessionView && inputMode.mode === "new_discussion" && (
                    <button
                      type="button"
                      className={styles.btnSecondary}
                      aria-pressed={currentChoice?.runMode === "durable"}
                      title={WORKBENCH.authorDurableRunHint}
                      disabled={
                        !socketConnected || !context.workId || !activeSessionId || isPanelOpen
                      }
                      onClick={() => {
                        if (!context.workId || !activeSessionId) return;
                        const scope = { workId: context.workId, sessionId: activeSessionId };
                        updateCurrentComposerDraft((current) => ({
                          ...current,
                          choice: chooseComposerExecution(current.choice, scope, {
                            runMode: current.choice?.runMode === "durable" ? "bounded" : "durable",
                          }),
                        }));
                      }}
                    >
                      {currentChoice?.runMode === "durable"
                        ? WORKBENCH.authorDurableRunOn
                        : WORKBENCH.authorDurableRun}
                    </button>
                  )}
                  {!isReadOnlySessionView && inputMode.mode === "new_discussion" && (
                    <button
                      type="button"
                      className={styles.btnSecondary}
                      aria-pressed={currentChoice?.authorLimits?.max_steps === 1}
                      disabled={
                        !socketConnected || !context.workId || !activeSessionId || isPanelOpen
                      }
                      onClick={() => {
                        if (!context.workId || !activeSessionId) return;
                        const scope = { workId: context.workId, sessionId: activeSessionId };
                        updateCurrentComposerDraft((current) => ({
                          ...current,
                          choice: chooseComposerExecution(current.choice, scope, {
                            authorLimits: current.choice?.authorLimits
                              ? undefined
                              : { max_steps: 1 },
                          }),
                        }));
                      }}
                    >
                      {currentChoice?.authorLimits?.max_steps === 1
                        ? WORKBENCH.authorStepLimitOn
                        : WORKBENCH.authorStepLimit}
                    </button>
                  )}
                  <button
                    className={styles.sendBtn}
                    type="button"
                    onClick={() => {
                      void handleSend();
                    }}
                    disabled={!canSubmitMainInput}
                  >
                    {inputMode.mode === "answer_question"
                      ? WORKBENCH.authorQuestionAnswerSend
                      : inputMode.mode === "steer"
                        ? WORKBENCH.agentRunSteerSend
                        : explicitNewDiscussion
                          ? WORKBENCH.authorQuestionAnswerModeNewDiscussion
                          : agentRunInputPresentation.noticeKind === "unconfirmed"
                            ? WORKBENCH.authorQuestionAnswerModeNewDiscussion
                            : WORKBENCH.send}
                  </button>
                </div>
              </div>
            </div>
          </div>
        </div>

        {/* 结构与长跑收纳面板 (Structure Rail) */}
        {!isPanelOpen && (
          <div className={styles.structureRailCollapsed}>
            <div className={styles.spTitle}>{WORKBENCH.archiveRailTitle}</div>
            <div className={styles.railSummary}>
              <button
                type="button"
                className={styles.openArchiveEntry}
                aria-label={WORKBENCH.archiveRailOpen}
                title={WORKBENCH.archiveRailOpen}
                onClick={() => setIsPanelOpen(true)}
              >
                <Archive size={18} aria-hidden="true" />
                <span className={styles.spItemCardText}>{WORKBENCH.archiveRailLabel}</span>
                {pendingAdoptionsCount > 0 && (
                  <span className={styles.archivePendingBadge}>
                    {WORKBENCH.pendingAdoptionsPrefix} {pendingAdoptionsCount}
                  </span>
                )}
              </button>
              {reviewPendingCount > 0 && (
                <button
                  type="button"
                  className={styles.spItemTitle}
                  onClick={() => setIsPanelOpen(true)}
                >
                  {WORKBENCH.reviewPendingPrefix} {reviewPendingCount}
                </button>
              )}
            </div>
          </div>
        )}
        {/* StructurePanel 常驻挂载（关闭时自身渲染 null），使作品档案快照在关闭/重开间保留，
            模型执行期间打开档案能立刻显示上次已知快照而不是空白。 */}
        <StructurePanel
          isOpen={isPanelOpen}
          onClose={() => setIsPanelOpen(false)}
          pendingAdoptions={allPendingAdoptions}
          getArtifactActionState={artifactActionState}
          onArtifactAction={(artifact, actionType) => {
            submitArtifactAvailableAction(artifact, actionType);
            setIsPanelOpen(false);
          }}
          onPrepareGoal={prepareArchiveGoal}
          onDraftChapter={(chapter) => {
            prepareArchiveGoal(WORKBENCH.chapterDraftGoal(chapter.title, chapter.summary), {
              ref: `chapter:${chapter.id}`,
              title: chapter.title,
              seq: chapter.seq,
            });
          }}
          onPlanNextVolume={(scope) =>
            prepareArchiveGoal(WORKBENCH.nextVolumeGoal(scope.next_seq), scope)
          }
          sessionId={activeSessionId}
          readOnly={isReadOnlySessionView}
          onFindingRevision={(revision) => {
            const prompt =
              revision.disposition === "revise_design"
                ? STRUCTURE_PANEL.ledger.reviseDesignPrompt(revision.signal)
                : STRUCTURE_PANEL.ledger.reviseProsePrompt(revision.signal);
            prepareArchiveGoal(prompt, { receiptId: revision.receipt_id, signal: revision.signal });
          }}
        />
      </div>
    </div>
  );
}
