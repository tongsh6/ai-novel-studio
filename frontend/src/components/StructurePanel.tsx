// Design: docs/design/ui/43-structure-panel.md §5（模块 9「脉络」见 §5.0.1，角色归并见 §5.0.2，本章使命见 §5.0.3，本轮规划使命见 §5.0.4，场次计划见 §5.0.5，卷蓝图见 §5.0.6，规划下一卷见 §5.0.7，记忆治理收口见 §5.0.8）
// Prototype: novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)
// Prototype: novel-studio.pen → 43§5-9-threads-panel (uyZGw)
import * as Dialog from "@radix-ui/react-dialog";
import * as Tabs from "@radix-ui/react-tabs";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import { X } from "lucide-react";
import { useEffect, useLayoutEffect, useRef, useState } from "react";
import type { ReactNode } from "react";
import {
  archiveDetailRows,
  archiveDetailSummary,
  archiveDetailTitle,
  formatMemoryTime,
  isTerminalMemory,
  memoryRecallLabel,
  memoryReferenceReasonLabel,
  memoryReferenceSceneLabel,
  memoryScopeLabel,
  memoryStatusLabel,
  memoryTypeLabel,
  visibleMemoryTags,
} from "../lib/archiveDetail";
import type { ArchiveDetailItem } from "../lib/archiveDetail";
import { displayCodes, displayName } from "../lib/authorVisible";
import { STRUCTURE_PANEL } from "../lib/copy";
import {
  archiveMemory,
  deprecateMemory,
  getMemoryReferences,
  listMemories,
  lockMemory,
  unlockMemory,
  type MemoryItem,
  type ReferenceLog,
} from "../lib/memoryApi";
import { adoptionEffectNotice } from "../lib/workbenchActions";
import {
  isFindingFactInventoryAction,
  readAdjudicatedRevision,
  reviewReportQueryKey,
  reviewFindingDispositionLabel,
} from "../lib/reviewFindingActions";
import { toScenePlansView } from "../lib/scenePlanView";
import { toVolumeBlueprintView } from "../lib/volumeBlueprintView";
import { useAppStore } from "../lib/store";
import {
  getToc,
  getCharacters,
  getForeshadowing,
  getRules,
  getWorkStats,
  getWorkProfile,
  getAssumptions,
  getLedgerThreads,
  getReviewReport,
  planNextVolume,
  sendAuthorAction,
  type AssumptionDto,
  type ChapterMissionDto,
  type TocChapter,
} from "../lib/socket";
import type {
  TocData,
  TocVolume,
  CharacterData,
  MemoryItemData,
  WorkStats,
  WorkProfile,
  LedgerThreads,
  LedgerThreadEntry,
  RevisionFollowUp,
  ReviewFinding,
} from "../lib/socket";
import styles from "./StructurePanel.module.css";
import type { ArtifactEntry } from "./WorkspaceChat";

export type StructurePanelArtifactAction = "accept" | "edit_then_accept" | "discard";

export interface StructurePanelActionState {
  enabled: boolean;
  disabledReason?: string;
  effectNotice?: string;
  candidateText?: string;
}

interface Props {
  isOpen: boolean;
  onClose: () => void;
  pendingAdoptions: ArtifactEntry[];
  getArtifactActionState: (
    artifact: ArtifactEntry,
    actionType: StructurePanelArtifactAction,
  ) => StructurePanelActionState;
  onArtifactAction: (artifact: ArtifactEntry, actionType: StructurePanelArtifactAction) => void;
  onPrepareGoal: (prompt: string) => void;
  onDraftChapter: (chapter: TocChapter) => void;
  sessionId: string | null;
  readOnly: boolean;
  onFindingRevision: (revision: RevisionFollowUp) => void;
}

type TabType =
  | "overview"
  | "outline"
  | "character"
  | "foreshadowing"
  | "rule"
  | "memory"
  | "ledger";
type SelectedArchiveItem = { kind: "character"; id: string } | { kind: "memory"; id: string };
type PendingTabType = TabType;

function payloadText(value: unknown, fallback: string): string {
  if (typeof value === "string" && value.trim()) return value;
  if (typeof value === "number" || typeof value === "boolean") return String(value);
  return fallback;
}

// B11A CP3（43 §5.0.7）：开新卷动作失败按服务端 reason 映射诚实文案；未知 reason 收敛到
// 通用失败（不把内部原因码直接暴露给作者）。兼容 atom 形态（带前导冒号）。
function planNextVolumeErrorText(message: string): string {
  const reason = message.trim().replace(/^:/, "");
  return (
    STRUCTURE_PANEL.planNextVolume.failureReasons[reason] ??
    STRUCTURE_PANEL.planNextVolume.actionFailed
  );
}

// CP4c「脉络」：五账进度态渲染（进度+跳转，不复制对象列表——ui43 §5.0.1 整合红线）
const THREAD_ORDER = ["arc", "conflict", "promise", "information", "emotion_curve"] as const;
const ATTENTION_STATUSES = new Set(["STALLED", "LEAKED", "BROKEN", "DEVIATED"]);

function ledgerStatusLabel(status: string): string {
  return (
    (STRUCTURE_PANEL.ledger.statusLabels as Record<string, string>)[status] ??
    STRUCTURE_PANEL.ledger.statusUnknown
  );
}

function threadSummary(key: (typeof THREAD_ORDER)[number], entries: LedgerThreadEntry[]): string {
  if (entries.length === 0) return STRUCTURE_PANEL.ledger.threadEmpty;
  if (key === "emotion_curve") {
    const count = (status: string) => entries.filter((e) => e.status === status).length;
    return `${ledgerStatusLabel("MATCHED")} ${count("MATCHED")} · ${ledgerStatusLabel("DEVIATED")} ${count("DEVIATED")} · ${ledgerStatusLabel("UNPLANNED")} ${count("UNPLANNED")}`;
  }
  const head = entries
    .slice(0, 2)
    .map((e) => `${e.subject_label} ${ledgerStatusLabel(e.status)}`)
    .join("，");
  return entries.length > 2 ? `${head} 等 ${entries.length} 项` : head;
}

function threadChip(entries: LedgerThreadEntry[]): { text: string; accent: boolean } | null {
  const attention = entries.filter((e) => ATTENTION_STATUSES.has(e.status));
  if (attention.length > 0) {
    return { text: `${ledgerStatusLabel(attention[0].status)} ${attention.length}`, accent: true };
  }
  if (entries.length > 0) return { text: `${entries.length} 项`, accent: false };
  return null;
}

function profileText(value: unknown): string {
  if (typeof value === "number" && Number.isFinite(value)) return String(value);
  return payloadText(value, STRUCTURE_PANEL.profile.emptyValue);
}

function profileStatusLabel(status?: string): string {
  switch (status) {
    case "ACCEPTED":
      return STRUCTURE_PANEL.profile.statusAccepted;
    case "TENTATIVE":
      return STRUCTURE_PANEL.profile.statusTentative;
    case "DISCARDED":
      return STRUCTURE_PANEL.profile.statusDiscarded;
    default:
      return STRUCTURE_PANEL.profile.statusUnknown;
  }
}

function profileRows(profile: WorkProfile | null): { label: string; value: string }[] {
  return [
    { label: STRUCTURE_PANEL.profile.genre, value: profileText(profile?.genre) },
    { label: STRUCTURE_PANEL.profile.premise, value: profileText(profile?.premise) },
    { label: STRUCTURE_PANEL.profile.theme, value: profileText(profile?.theme) },
    { label: STRUCTURE_PANEL.profile.mainGoal, value: profileText(profile?.main_goal) },
    {
      label: STRUCTURE_PANEL.profile.coreSellingPoint,
      value: profileText(profile?.core_selling_point),
    },
    { label: STRUCTURE_PANEL.profile.targetReader, value: profileText(profile?.target_reader) },
    { label: STRUCTURE_PANEL.profile.tonePreference, value: profileText(profile?.tone_preference) },
    // VS-00G CP4d：全书规划三字段——采纳全书规划建议后作者在此看到立项规划落值。
    { label: STRUCTURE_PANEL.profile.targetLength, value: profileText(profile?.target_length) },
    {
      label: STRUCTURE_PANEL.profile.plannedVolumes,
      value: profileText(profile?.planned_volumes),
    },
    { label: STRUCTURE_PANEL.profile.serialForm, value: profileText(profile?.serial_form) },
    { label: STRUCTURE_PANEL.profile.revision, value: profileText(profile?.revision) },
    {
      label: STRUCTURE_PANEL.profile.updatedAt,
      value: formatMemoryTime(profile?.updated_at) ?? profileText(profile?.updated_at),
    },
  ];
}

function optionalText(value: unknown): string | null {
  if (typeof value === "string" && value.trim()) return value.trim();
  if (typeof value === "number" || typeof value === "boolean") return String(value);
  return null;
}

function payloadField(payload: ArtifactEntry["payload"], keys: string[]): string | null {
  for (const key of keys) {
    const value = optionalText(payload[key]);
    if (value) return value;
  }
  return null;
}

function payloadItems(payload: ArtifactEntry["payload"]): unknown[] {
  return Array.isArray(payload.items) ? payload.items : [];
}

function itemField(item: unknown, keys: string[]): string | null {
  if (!item || typeof item !== "object") return null;
  const record = item as Record<string, unknown>;
  for (const key of keys) {
    const value = optionalText(record[key]);
    if (value) return value;
  }
  return null;
}

function compactPreview(value: string, maxLength = 150): string {
  const normalized = value.replace(/\s+/g, " ").trim();
  if (normalized.length <= maxLength) return normalized;
  return `${normalized.slice(0, maxLength)}...`;
}

// B28 A2 / B30 类型边界：正文与修订类候选的采纳入口在工作台候选卡
// （candidate_set + available_actions，07 §4.1 S2 / VS-05 §4.1），不在作品档案的
// 档案待采纳区。prose_fragment 同时承载正文草稿与按范围修订稿（target_segments /
// whole_chapter 由 payload.modification_scope 区分），prose_formatting_plan 是分段方案
// 修订——都属于章节正文类内容，不能以「大纲草稿 / 保存到大纲」出现。
const CONTENT_ARTIFACT_TYPES: ReadonlySet<string> = new Set([
  "prose_fragment",
  "scene_draft",
  "prose_formatting_plan",
]);

function pendingArtifactTab(artifact: ArtifactEntry): PendingTabType | null {
  const artifactType = artifact.artifact_type;

  if (CONTENT_ARTIFACT_TYPES.has(artifactType)) return null;

  if (artifactType === "outline_draft" || artifactType === "plot_direction") return "outline";
  if (artifactType === "character_seed" || artifactType === "character_evolution_seed")
    return "character";
  if (artifactType === "foreshadowing_seed") return "foreshadowing";
  if (
    artifactType === "world_rule_seed" ||
    artifactType === "style_rule_seed" ||
    artifactType === "constraint_seed"
  ) {
    return "rule";
  }

  // VS-00G CP4d：全书规划建议归大纲与结构域（采纳后写入立项规划字段）。
  if (artifactType === "work_skeleton_suggestion") return "outline";

  // 43 §5.0.8：通用世界设定草稿确定性归入「记忆」tab，不再按关键词猜测伏笔/规则。
  if (artifactType === "world_setting") return "memory";

  return "overview";
}

function formatFindingSourceRefs(
  refs: string[] | undefined,
  chapters: TocChapter[],
  chars: CharacterData[],
  memories: MemoryItem[],
): string {
  if (!Array.isArray(refs) || refs.length === 0) return "—";
  const labels: string[] = [];
  for (const raw of refs) {
    const trimmed = typeof raw === "string" ? raw.trim() : "";
    if (!trimmed) continue;
    if (/^chapter(?:_summary)?:/i.test(trimmed)) {
      const id = trimmed.replace(/^chapter(?:_summary)?:/i, "");
      const found = chapters.find((ch) => ch.id === id);
      labels.push(found?.title || "相关章节");
      continue;
    }
    if (/^character:/i.test(trimmed)) {
      const id = trimmed.replace(/^character:/i, "");
      const found = chars.find((ch) => ch.id === id);
      labels.push(found?.name || "相关角色");
      continue;
    }
    if (/^memory:/i.test(trimmed)) {
      const id = trimmed.replace(/^memory:/i, "");
      const found = memories.find((entry) => entry.id === id);
      labels.push(found ? compactPreview(found.content, 24) : "相关设定");
      continue;
    }
    if (/^[0-9a-f]{8}-[0-9a-f]{4}-/i.test(trimmed) || /^[A-Za-z0-9_]+:/u.test(trimmed)) {
      labels.push("已记录依据");
      continue;
    }
    labels.push(trimmed);
  }
  const deduped = Array.from(new Set(labels));
  return deduped.length > 0 ? deduped.join("、") : "—";
}

function outlinePreview(payload: ArtifactEntry["payload"]): string | null {
  const items = payloadItems(payload);
  const count = optionalText(payload.chapter_count) ?? optionalText(payload.item_count);
  const titles = items
    .map((item) => itemField(item, ["title", "name"]))
    .filter((title): title is string => Boolean(title))
    .slice(0, 4);

  if (titles.length > 0) {
    const total = count ?? String(items.length);
    const suffix = Number(total) > titles.length ? "等" : "";
    return `共 ${total} 章，包含：${titles.join("、")}${suffix}。`;
  }

  const content = payloadField(payload, ["content", "body", "summary"]);
  if (!content) return null;
  const lines = content
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter(Boolean)
    .slice(0, 3)
    .join(" / ");
  return compactPreview(lines);
}

function genericArtifactPreview(payload: ArtifactEntry["payload"]): string | null {
  const direct = payloadField(payload, ["content", "body", "summary", "description"]);
  if (direct) return compactPreview(direct);

  const items = payloadItems(payload);
  if (items.length === 0) return null;

  const first = items[0];
  const title = itemField(first, ["title", "name"]);
  const body = itemField(first, ["body", "content", "summary", "description"]);
  const preview = [title, body].filter(Boolean).join("：");

  if (!preview) return null;
  return items.length > 1
    ? `共 ${items.length} 条，首条：${compactPreview(preview)}`
    : compactPreview(preview);
}

function pendingArtifactTitle(artifact: ArtifactEntry, tab: PendingTabType): string {
  return (
    payloadField(artifact.payload, ["title", "name", "summary"]) ??
    STRUCTURE_PANEL.pendingFallbackTitles[tab]
  );
}

function pendingArtifactDescription(artifact: ArtifactEntry, tab: PendingTabType): string {
  const preview =
    tab === "outline" ? outlinePreview(artifact.payload) : genericArtifactPreview(artifact.payload);

  return preview ?? STRUCTURE_PANEL.pendingFallbackContent;
}

export function StructurePanel({
  isOpen,
  onClose,
  pendingAdoptions,
  getArtifactActionState,
  onArtifactAction,
  onPrepareGoal,
  onDraftChapter,
  onFindingRevision,
  sessionId,
  readOnly,
}: Props) {
  const [activeTab, setActiveTab] = useState<TabType>(
    () =>
      pendingAdoptions
        .map((artifact) => pendingArtifactTab(artifact))
        .find((tab): tab is PendingTabType => tab !== null && tab !== "overview") ?? "overview",
  );
  const [toc, setToc] = useState<TocData | null>(null);
  const [characters, setCharacters] = useState<CharacterData[]>([]);
  const [foreshadowing, setForeshadowing] = useState<MemoryItemData[]>([]);
  const [rules, setRules] = useState<MemoryItemData[]>([]);
  const [stats, setStats] = useState<WorkStats | null>(null);
  const [profile, setProfile] = useState<WorkProfile | null>(null);
  const [ledgerThreads, setLedgerThreads] = useState<LedgerThreads | null>(null);
  const [ledgerFailure, setLedgerFailure] = useState<{
    workId: string | null;
    sessionId: string | null;
    message: string;
  } | null>(null);
  const [factInventoryActionError, setFactInventoryActionError] = useState<string | null>(null);
  // VS-00G CP5d：「暂定设定」区（AI 工作假定的可见裁决面，OQ7）。
  const [assumptions, setAssumptions] = useState<AssumptionDto[]>([]);
  const [assumptionActionError, setAssumptionActionError] = useState<string | null>(null);
  // B11A CP3（43 §5.0.7）：开新卷动作入口的 loading/失败态（成功走既有 agent 事件流，
  // 面板不新增 turn 状态机，故只有防重复与诚实失败两个本地态）。
  const [planNextVolumeBusy, setPlanNextVolumeBusy] = useState(false);
  const [planNextVolumeError, setPlanNextVolumeError] = useState<string | null>(null);

  const [profileLoadFailed, setProfileLoadFailed] = useState(false);
  const [profileRetryNonce, setProfileRetryNonce] = useState(0);
  const [archiveLoading, setArchiveLoading] = useState(false);
  const [archiveError, setArchiveError] = useState(false);
  const [selectedArchiveItem, setSelectedArchiveItem] = useState<SelectedArchiveItem | null>(null);
  const [governedMemories, setGovernedMemories] = useState<MemoryItem[]>([]);
  const [memoryKeyword, setMemoryKeyword] = useState("");
  const [memoryStatusFilter, setMemoryStatusFilter] = useState("");
  const [memoryRefs, setMemoryRefs] = useState<ReferenceLog[]>([]);
  const [memoryRefsLoading, setMemoryRefsLoading] = useState(false);
  const [memoryActionBusy, setMemoryActionBusy] = useState(false);
  const [memoryActionError, setMemoryActionError] = useState<string | null>(null);
  const context = useAppStore((s) => s.context);
  const channel = useAppStore((s) => s.channel);

  const queryClient = useQueryClient();
  const reviewQuery = {
    queryKey: reviewReportQueryKey(context.workId, sessionId),
    queryFn: () => getReviewReport(channel!, context.workId!, sessionId),
  };
  const review = useQuery({
    ...reviewQuery,
    enabled: Boolean(isOpen && channel && context.workId && sessionId),
  });
  const reviewReport = review.data?.report;
  const revisionFollowUps = readOnly ? [] : (review.data?.revision_follow_ups ?? []);
  const ledgerActionError =
    ledgerFailure?.workId === context.workId && ledgerFailure.sessionId === sessionId
      ? ledgerFailure.message
      : null;
  const setLedgerActionError = (message: string | null) =>
    setLedgerFailure(message ? { workId: context.workId, sessionId, message } : null);
  const reviewScopeGeneration = useRef(0);
  useLayoutEffect(
    () => () => {
      reviewScopeGeneration.current += 1;
    },
    [channel, context.workId, sessionId, isOpen, readOnly],
  );

  // VS-00G CP5d 防护②：一键确认（就地转正进正式档案）/否决（停止使用）。
  const decideAssumption = (assumption: AssumptionDto, decision: "confirm" | "discard") => {
    if (!channel || !context.workId) return;
    const workId = context.workId;
    const actionId = `${decision}-assumption-${assumption.id}`;

    void sendAuthorAction(channel, {
      source_turn_ref: "panel",
      action_id: actionId,
      action_type: decision === "confirm" ? "confirm_assumption" : "discard_assumption",
      idempotency_key: actionId,
      payload: { character_ref: assumption.id },
    })
      .then(() => {
        setAssumptionActionError(null);
        setAssumptions((prev) => prev.filter((item) => item.id !== assumption.id));
        if (decision === "confirm") {
          void getCharacters(channel, workId)
            .then((data) => setCharacters(data))
            .catch(() => {});
        }
      })
      .catch(() => setAssumptionActionError(STRUCTURE_PANEL.assumptions.actionFailed));
  };

  // WR01b（43 §5.0.3）：本章使命裁决——确认 / 改写（就地编辑）/ 作废；成功后重读 TOC。
  const [missionEditChapterId, setMissionEditChapterId] = useState<string | null>(null);
  const [missionDraft, setMissionDraft] = useState({ statement: "", advance: "", avoid: "" });
  const [missionActionError, setMissionActionError] = useState<string | null>(null);

  const refreshToc = () => {
    if (!channel || !context.workId) return;
    void getToc(channel, context.workId)
      .then((data) => setToc(data))
      .catch(() => {});
  };

  // B11A CP3（43 §5.0.7 / VS-00J §3.2 形态 A）：开新卷动作入口——只触发规划，不写事实。
  // 规划范围（volume_scope）由服务端机械推导，前端不猜。成功只表示服务端已受理并启动
  // AgentRun：方向候选经既有 agent 事件流/采纳管道落地，面板不新增 turn 状态机。
  const startNextVolumePlanning = () => {
    if (!channel || !context.workId || planNextVolumeBusy) return;
    const workId = context.workId;
    setPlanNextVolumeBusy(true);
    setPlanNextVolumeError(null);

    void planNextVolume(channel, workId)
      .then(() => {
        // 成功复用既有 TOC 读端口刷新一次（不新增请求通道）；规划候选采纳后，
        // pendingAdoptions 依赖会按既有路径再次重读 TOC。
        refreshToc();
      })
      .catch((error: unknown) => {
        setPlanNextVolumeError(
          planNextVolumeErrorText(error instanceof Error ? error.message : ""),
        );
      })
      .finally(() => setPlanNextVolumeBusy(false));
  };

  const startMissionEdit = (ch: TocChapter, mission: ChapterMissionDto) => {
    setMissionEditChapterId(ch.id);
    setMissionDraft({
      statement: mission.statement ?? "",
      advance: (mission.must_advance ?? []).map((item) => item.text).join("\n"),
      avoid: (mission.must_avoid ?? []).map((item) => item.text).join("\n"),
    });
  };

  const decideChapterMission = (
    ch: TocChapter,
    decision: "confirm" | "rewrite" | "discard",
    extra: Record<string, unknown> = {},
  ) => {
    if (!channel || !context.workId) return;
    const actionId = `${decision}-chapter-mission-${ch.id}`;

    void sendAuthorAction(channel, {
      source_turn_ref: "panel",
      action_id: actionId,
      action_type: `${decision}_chapter_mission`,
      idempotency_key: actionId,
      payload: { chapter_ref: ch.id, ...extra },
    })
      .then(() => {
        setMissionActionError(null);
        setMissionEditChapterId(null);
        refreshToc();
      })
      .catch(() => setMissionActionError(STRUCTURE_PANEL.chapterMission.actionFailed));
  };

  // WR01c（43 §5.0.4 / ADR-0024 S9）：工作级规划使命裁决——确认 / 改写 / 作废；成功后重读 TOC。
  const [planningMissionEditing, setPlanningMissionEditing] = useState(false);
  const [planningMissionDraft, setPlanningMissionDraft] = useState({
    statement: "",
    advance: "",
    avoid: "",
  });
  const [planningMissionError, setPlanningMissionError] = useState<string | null>(null);

  const decidePlanningMission = (
    decision: "confirm" | "rewrite" | "discard",
    extra: Record<string, unknown> = {},
  ) => {
    if (!channel || !context.workId) return;
    const actionId = `${decision}-planning-mission-${context.workId}`;

    void sendAuthorAction(channel, {
      source_turn_ref: "panel",
      action_id: actionId,
      action_type: `${decision}_planning_mission`,
      idempotency_key: actionId,
      payload: extra,
    })
      .then(() => {
        setPlanningMissionError(null);
        setPlanningMissionEditing(false);
        refreshToc();
      })
      .catch(() => setPlanningMissionError(STRUCTURE_PANEL.planningMission.actionFailed));
  };

  const renderPlanningMission = () => {
    const mission = toc?.planning_direction?.planning_mission;
    if (!mission || !mission.statement) return null;
    const M = STRUCTURE_PANEL.planningMission;
    const status = mission.status ?? "TENTATIVE";

    return (
      <div className={styles.section}>
        <div className={styles.secHeader}>
          <span className={styles.secTitle}>{M.label}</span>
        </div>
        <div className={styles.missionBlock}>
          <div className={styles.assumptionBody}>
            <span className={styles.assumptionBadge}>
              {M.statusLabels[status] ?? M.statusUnknown}
            </span>
            <span className={styles.missionLabel}>{M.hint}</span>
          </div>
          {planningMissionEditing ? (
            <div className={styles.missionEditor}>
              <label className={styles.missionEditorLabel}>
                {M.statementLabel}
                <textarea
                  className={styles.missionTextarea}
                  aria-label={M.statementLabel}
                  value={planningMissionDraft.statement}
                  onChange={(e) =>
                    setPlanningMissionDraft({ ...planningMissionDraft, statement: e.target.value })
                  }
                />
              </label>
              <label className={styles.missionEditorLabel}>
                {M.advanceLabel}
                <textarea
                  className={styles.missionTextarea}
                  aria-label={M.advanceLabel}
                  value={planningMissionDraft.advance}
                  onChange={(e) =>
                    setPlanningMissionDraft({ ...planningMissionDraft, advance: e.target.value })
                  }
                />
              </label>
              <label className={styles.missionEditorLabel}>
                {M.avoidLabel}
                <textarea
                  className={styles.missionTextarea}
                  aria-label={M.avoidLabel}
                  value={planningMissionDraft.avoid}
                  onChange={(e) =>
                    setPlanningMissionDraft({ ...planningMissionDraft, avoid: e.target.value })
                  }
                />
              </label>
              <div className={styles.cardActions}>
                <button
                  className={styles.btnSecondary}
                  disabled={planningMissionDraft.statement.trim() === ""}
                  onClick={() =>
                    decidePlanningMission("rewrite", {
                      statement: planningMissionDraft.statement.trim(),
                      must_advance: planningMissionDraft.advance.split("\n"),
                      must_avoid: planningMissionDraft.avoid.split("\n"),
                    })
                  }
                >
                  {M.saveLabel}
                </button>
                <button
                  className={styles.btnGhost}
                  onClick={() => setPlanningMissionEditing(false)}
                >
                  {M.cancelLabel}
                </button>
              </div>
            </div>
          ) : (
            <>
              <div className={styles.missionStatement}>{mission.statement}</div>
              {(mission.must_advance ?? []).map((item, index) => (
                <div className={styles.missionItem} key={`advance-${index}`}>
                  {M.advancePrefix}
                  {item.text}
                  {item.basis_label ? `（${M.basisPrefix}${item.basis_label}）` : ""}
                </div>
              ))}
              {(mission.must_avoid ?? []).map((item, index) => (
                <div className={styles.missionItem} key={`avoid-${index}`}>
                  {M.avoidPrefix}
                  {item.text}
                  {item.basis_label ? `（${M.basisPrefix}${item.basis_label}）` : ""}
                </div>
              ))}
              <div className={styles.cardActions}>
                {status === "TENTATIVE" && (
                  <button
                    className={styles.btnSecondary}
                    onClick={() => decidePlanningMission("confirm")}
                  >
                    {M.confirmLabel}
                  </button>
                )}
                <button
                  className={styles.btnSecondary}
                  onClick={() => {
                    setPlanningMissionEditing(true);
                    setPlanningMissionDraft({
                      statement: mission.statement ?? "",
                      advance: (mission.must_advance ?? []).map((item) => item.text).join("\n"),
                      avoid: (mission.must_avoid ?? []).map((item) => item.text).join("\n"),
                    });
                  }}
                >
                  {M.rewriteLabel}
                </button>
                <button
                  className={styles.btnSecondary}
                  onClick={() => decidePlanningMission("discard")}
                >
                  {M.discardLabel}
                </button>
              </div>
            </>
          )}
          {planningMissionError && !planningMissionEditing && (
            <div className={styles.footerActionError}>{planningMissionError}</div>
          )}
        </div>
      </div>
    );
  };

  const renderChapterMission = (ch: TocChapter) => {
    const mission = ch.plan_direction?.chapter_mission;
    if (!mission || !mission.statement) return null;
    const M = STRUCTURE_PANEL.chapterMission;
    const status = mission.status ?? "TENTATIVE";
    const editing = missionEditChapterId === ch.id;

    return (
      <div className={styles.missionBlock}>
        <div className={styles.assumptionBody}>
          <span className={styles.assumptionBadge}>
            {M.statusLabels[status] ?? M.statusUnknown}
          </span>
          <span className={styles.missionLabel}>{M.label}</span>
        </div>
        {editing ? (
          <div className={styles.missionEditor}>
            <label className={styles.missionEditorLabel}>
              {M.statementLabel}
              <textarea
                className={styles.missionTextarea}
                aria-label={M.statementLabel}
                value={missionDraft.statement}
                onChange={(e) => setMissionDraft({ ...missionDraft, statement: e.target.value })}
              />
            </label>
            <label className={styles.missionEditorLabel}>
              {M.advanceLabel}
              <textarea
                className={styles.missionTextarea}
                aria-label={M.advanceLabel}
                value={missionDraft.advance}
                onChange={(e) => setMissionDraft({ ...missionDraft, advance: e.target.value })}
              />
            </label>
            <label className={styles.missionEditorLabel}>
              {M.avoidLabel}
              <textarea
                className={styles.missionTextarea}
                aria-label={M.avoidLabel}
                value={missionDraft.avoid}
                onChange={(e) => setMissionDraft({ ...missionDraft, avoid: e.target.value })}
              />
            </label>
            <div className={styles.cardActions}>
              <button
                className={styles.btnSecondary}
                disabled={missionDraft.statement.trim() === ""}
                onClick={() =>
                  decideChapterMission(ch, "rewrite", {
                    statement: missionDraft.statement.trim(),
                    must_advance: missionDraft.advance.split("\n"),
                    must_avoid: missionDraft.avoid.split("\n"),
                  })
                }
              >
                {M.saveLabel}
              </button>
              <button className={styles.btnGhost} onClick={() => setMissionEditChapterId(null)}>
                {M.cancelLabel}
              </button>
            </div>
          </div>
        ) : (
          <>
            <div className={styles.missionStatement}>{mission.statement}</div>
            {(mission.must_advance ?? []).map((item, index) => (
              <div className={styles.missionItem} key={`advance-${index}`}>
                {M.advancePrefix}
                {item.text}
                {item.basis_label ? `（${M.basisPrefix}${item.basis_label}）` : ""}
              </div>
            ))}
            {(mission.must_avoid ?? []).map((item, index) => (
              <div className={styles.missionItem} key={`avoid-${index}`}>
                {M.avoidPrefix}
                {item.text}
                {item.basis_label ? `（${M.basisPrefix}${item.basis_label}）` : ""}
              </div>
            ))}
            <div className={styles.cardActions}>
              {status === "TENTATIVE" && (
                <button
                  className={styles.btnSecondary}
                  onClick={() => decideChapterMission(ch, "confirm")}
                >
                  {M.confirmLabel}
                </button>
              )}
              <button className={styles.btnSecondary} onClick={() => startMissionEdit(ch, mission)}>
                {M.rewriteLabel}
              </button>
              <button
                className={styles.btnSecondary}
                onClick={() => decideChapterMission(ch, "discard")}
              >
                {M.discardLabel}
              </button>
            </div>
          </>
        )}
        {missionActionError && editing === false && missionEditChapterId === null && (
          <div className={styles.footerActionError}>{missionActionError}</div>
        )}
      </div>
    );
  };

  // B11C（43 §5.0.5）：本章使命块之后只读展示「场次计划」，用于写前核对这一章分几场、
  // 每场发生什么、信息怎么放。数据已在 get_toc.plan_direction.scene_plans 里，不新增
  // 网络请求；只读，不新增 author_action；无场次计划的章整块不渲染（诚实缺席）。
  const renderScenePlans = (ch: TocChapter) => {
    const view = toScenePlansView(ch.plan_direction?.scene_plans);
    if (!view) return null;

    return (
      <div className={styles.scenePlansBlock}>
        <div className={styles.scenePlansHeader}>{view.heading}</div>
        {view.items.map((scene) => (
          <div className={styles.scenePlanItem} key={scene.key}>
            <div className={styles.scenePlanTitle}>{scene.title}</div>
            {scene.rows.map((row) => (
              <div className={styles.scenePlanRow} key={row.key}>
                <span className={styles.scenePlanRowLabel}>{row.label}</span>
                {row.value}
              </div>
            ))}
          </div>
        ))}
      </div>
    );
  };

  // B11A CP4-lite（43 §5.0.6 / VS-00J §2.1）：卷头下只读展示卷蓝图（目标冲突/弧光阶段/
  // 地图边界/支线/高潮与节奏/新要素）。数据已在 get_toc.volumes[].blueprint 里，不新增
  // 网络请求；只读，不新增 author_action；无 blueprint 的卷整块不渲染（诚实缺席）。
  const renderVolumeBlueprint = (vol: TocVolume | undefined) => {
    const view = toVolumeBlueprintView(vol?.blueprint);
    if (!view) return null;

    return (
      <div className={styles.volumeBlueprintBlock}>
        <div className={styles.volumeBlueprintHeader}>
          <span>{view.heading}</span>
          {view.statusLabel && (
            <span className={styles.volumeBlueprintStatus}>{view.statusLabel}</span>
          )}
        </div>
        {view.rows.map((row) => (
          <div className={styles.volumeBlueprintRow} key={row.key}>
            <span className={styles.volumeBlueprintRowLabel}>{row.label}</span>
            {row.value}
          </div>
        ))}
      </div>
    );
  };

  // AU12（43 §5.0.2）：档案侧角色身份归并——同名是同一人/别名/改名还是真重名
  // 只能由作者裁决；当前选中行是被并入方（source），弹窗里选保留行（target）。
  const [mergeDialogOpen, setMergeDialogOpen] = useState(false);
  const [mergeTargetId, setMergeTargetId] = useState("");
  const [mergeKeepName, setMergeKeepName] = useState<"target" | "source">("target");
  const [mergeError, setMergeError] = useState<string | null>(null);
  const [mergeBusy, setMergeBusy] = useState(false);

  const openMergeDialog = (candidates: CharacterData[]) => {
    setMergeTargetId(candidates[0]?.id ?? "");
    setMergeKeepName("target");
    setMergeError(null);
    setMergeBusy(false);
    setMergeDialogOpen(true);
  };

  const mergeCharacters = (source: CharacterData, targetId: string) => {
    if (!channel || !context.workId || !targetId || mergeBusy) return;
    const workId = context.workId;
    const actionId = `merge-characters-${source.id}-${targetId}`;
    setMergeBusy(true);
    setMergeError(null);

    void sendAuthorAction(channel, {
      source_turn_ref: "panel",
      action_id: actionId,
      action_type: "merge_characters",
      idempotency_key: actionId,
      payload: { source_ref: source.id, target_ref: targetId, keep_name: mergeKeepName },
    })
      .then(() => {
        setMergeDialogOpen(false);
        setSelectedArchiveItem(null);
        void getCharacters(channel, workId)
          .then((data) => setCharacters(data))
          .catch(() => {});
      })
      .catch(() => {
        setMergeBusy(false);
        setMergeError(STRUCTURE_PANEL.characterMerge.actionFailed);
      });
  };
  const pendingAdoptionCount = pendingAdoptions.length;
  const lastWorkIdRef = useRef<string | null>(null);
  const profileRef = useRef<WorkProfile | null>(null);

  useEffect(() => {
    profileRef.current = profile;
  }, [profile]);

  const hasArchiveSnapshot =
    profile != null ||
    stats != null ||
    toc != null ||
    characters.length > 0 ||
    foreshadowing.length > 0 ||
    rules.length > 0 ||
    governedMemories.length > 0;

  useEffect(() => {
    if (!isOpen || !channel || !context.workId) return;
    const workId = context.workId;
    let cancelled = false;
    let anyFailed = false;

    // 仅在切换到不同作品时清空快照；同作品的刷新（模型执行/并发读取期间打开档案、待采纳数变化、
    // 手动重试）保留上次已知快照，绝不把档案清空成空白（AU-12 in-flight turn 不清空快照）。
    void Promise.resolve().then(() => {
      if (cancelled) return;
      if (lastWorkIdRef.current !== workId) {
        lastWorkIdRef.current = workId;
        setToc(null);
        setCharacters([]);
        setForeshadowing([]);
        setRules([]);
        setGovernedMemories([]);
        setMemoryKeyword("");
        setMemoryStatusFilter("");
        setMemoryRefs([]);
        setMemoryActionError(null);
        setStats(null);
        setProfile(null);
        setLedgerThreads(null);
        setProfileLoadFailed(false);
      }
      setArchiveLoading(true);
    });

    // 读失败不把已加载内容清空（不伪装成空档案）；概览只在没有任何已知快照时才降级为读取失败提示。
    const reads = [
      getToc(channel, workId)
        .then((data) => !cancelled && setToc(data))
        .catch(() => {
          anyFailed = true;
        }),
      getCharacters(channel, workId)
        .then((data) => !cancelled && setCharacters(data))
        .catch(() => {
          anyFailed = true;
        }),
      getAssumptions(channel, workId)
        .then((data) => !cancelled && setAssumptions(data))
        .catch(() => {
          anyFailed = true;
        }),
      getForeshadowing(channel, workId)
        .then((data) => !cancelled && setForeshadowing(data))
        .catch(() => {
          anyFailed = true;
        }),
      getRules(channel, workId)
        .then((data) => !cancelled && setRules(data))
        .catch(() => {
          anyFailed = true;
        }),
      listMemories(workId)
        .then((res) => {
          if (cancelled) return;
          if (res.ok && Array.isArray(res.data)) {
            setGovernedMemories(res.data);
          } else {
            anyFailed = true;
          }
        })
        .catch(() => {
          anyFailed = true;
        }),
      getWorkProfile(channel, workId)
        .then((data) => {
          if (cancelled) return;
          setProfile(data);
          setProfileLoadFailed(false);
        })
        .catch(() => {
          anyFailed = true;
          // 仅当没有任何已知 profile 快照时才把概览降级为读取失败提示；有快照则保留快照。
          if (!cancelled) setProfileLoadFailed(profileRef.current == null);
        }),
      getWorkStats(channel, workId)
        .then((data) => !cancelled && setStats(data))
        .catch(() => {
          anyFailed = true;
        }),
      // CP4c 脉络：五账进度态 + 最新审读报告（只读；读失败保留快照，与档案读同策略）
      getLedgerThreads(channel, workId)
        .then((data) => !cancelled && setLedgerThreads(data))
        .catch(() => {
          anyFailed = true;
        }),
    ];

    void Promise.allSettled(reads).then(() => {
      if (cancelled) return;
      setArchiveLoading(false);
      setArchiveError(anyFailed);
    });

    return () => {
      cancelled = true;
    };
  }, [isOpen, channel, context.workId, pendingAdoptionCount, profileRetryNonce]);

  const selectedMemoryId = selectedArchiveItem?.kind === "memory" ? selectedArchiveItem.id : null;

  useEffect(() => {
    let cancelled = false;
    if (!isOpen || !context.workId || !selectedMemoryId) {
      void Promise.resolve().then(() => {
        if (cancelled) return;
        setMemoryActionError(null);
        setMemoryRefs([]);
        setMemoryRefsLoading(false);
      });
      return () => {
        cancelled = true;
      };
    }
    const workId = context.workId;
    void Promise.resolve().then(() => {
      if (cancelled) return;
      setMemoryActionError(null);
      setMemoryRefsLoading(true);
    });
    void getMemoryReferences(workId, selectedMemoryId)
      .then((res) => {
        if (cancelled) return;
        setMemoryRefs(res.ok && Array.isArray(res.data) ? res.data : []);
      })
      .catch(() => {
        if (!cancelled) setMemoryRefs([]);
      })
      .finally(() => {
        if (!cancelled) setMemoryRefsLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [isOpen, context.workId, selectedMemoryId]);

  if (!isOpen) return null;

  const hasWork = context.workId != null;
  const footerAction = STRUCTURE_PANEL.panelActions[activeTab];
  const pendingByTab: Record<PendingTabType, ArtifactEntry[]> = {
    overview: pendingAdoptions.filter((artifact) => pendingArtifactTab(artifact) === "overview"),
    outline: pendingAdoptions.filter((artifact) => pendingArtifactTab(artifact) === "outline"),
    character: pendingAdoptions.filter((artifact) => pendingArtifactTab(artifact) === "character"),
    foreshadowing: pendingAdoptions.filter(
      (artifact) => pendingArtifactTab(artifact) === "foreshadowing",
    ),
    rule: pendingAdoptions.filter((artifact) => pendingArtifactTab(artifact) === "rule"),
    memory: pendingAdoptions.filter((artifact) => pendingArtifactTab(artifact) === "memory"),
    ledger: [],
  };
  const tabPendingCount = (tab: PendingTabType) => pendingByTab[tab].length;
  const tabLabel = (tab: PendingTabType, label: string) => {
    const count = tabPendingCount(tab);
    if (count === 0) return label;
    return <span className={styles.tabTextAccent}>{`${label} (${count})`}</span>;
  };

  // 已采纳卷/章结构即大纲（结构携带 summary + 进度），单一数据源，作为面板章节列表。
  const planVolumes = toc?.volumes ?? [];
  const planChapters = planVolumes.flatMap((vol) => vol.chapters);
  // AU08 CP3：多卷书按卷分组显示；单卷书维持扁平列表——给单卷加一层「第一卷」表头
  // 只是噪声，作者看到的层级要对应真实结构。
  const showVolumeGrouping = planVolumes.length > 1;

  const renderPlanChapter = (ch: TocChapter) => (
    <div key={ch.id} className={styles.cardItem}>
      <span className={styles.cardTitle}>{ch.title}</span>
      <div className={styles.cardDesc}>
        {(ch.word_count ?? 0) > 0
          ? `${STRUCTURE_PANEL.chapterWrittenPrefix} ${ch.word_count} ${STRUCTURE_PANEL.chapterWordsUnit}`
          : STRUCTURE_PANEL.chapterPendingBadge}
      </div>
      {ch.summary && <div className={styles.cardDesc}>{ch.summary}</div>}
      {renderChapterMission(ch)}
      {renderScenePlans(ch)}
      <div className={styles.cardActions}>
        <button
          className={styles.btnGhost}
          onClick={() => {
            onDraftChapter(ch);
            onClose();
          }}
        >
          {STRUCTURE_PANEL.generateChapterDraft}
        </button>
      </div>
    </div>
  );

  // VS-00G §2.4 全书规划进度摘要（口径与收官守则注入同源）：目标体量未立时诚实
  // 提示缺口而不是留空——「不知道要写多长」正是收官循环与题材漂移的结构缺口。
  const skeletonProgressLine = (() => {
    const currentWords = Number(stats?.words_total ?? toc?.total_word_count ?? 0);
    const targetWords = Number(profile?.target_length ?? 0);
    const plannedVolumes = Number(profile?.planned_volumes ?? 0);
    const currentVolumes = Number(stats?.volumes ?? toc?.volumes?.length ?? 0);
    const serialForm = profileText(profile?.serial_form);
    const hasSerialForm = serialForm !== STRUCTURE_PANEL.profile.emptyValue;

    if (targetWords <= 0 && plannedVolumes <= 0 && !hasSerialForm) {
      return currentWords > 0 ? STRUCTURE_PANEL.skeletonProgress.missingHint : null;
    }

    const parts: string[] = [
      targetWords > 0
        ? STRUCTURE_PANEL.skeletonProgress.words(
            currentWords,
            targetWords,
            Math.round((currentWords / targetWords) * 100),
          )
        : STRUCTURE_PANEL.skeletonProgress.wordsWithoutTarget(currentWords),
    ];

    if (plannedVolumes > 0) {
      parts.push(STRUCTURE_PANEL.skeletonProgress.volumes(currentVolumes, plannedVolumes));
    }
    if (hasSerialForm) {
      parts.push(STRUCTURE_PANEL.skeletonProgress.serialForm(serialForm));
    }

    return parts.join("｜");
  })();

  // CP4c「脉络」：待处置偏离计数（tab 角标与概览审读行共用）；裁决=作者动作+
  // revise_* 回对话流发起修订意图（只读+意图边界，ui43 §3）。
  const pendingLedgerFindings = (reviewReport?.findings ?? []).filter((f) => !f.disposition);
  const ledgerTabLabel =
    pendingLedgerFindings.length > 0 ? (
      <span className={styles.tabTextAccent}>
        {`${STRUCTURE_PANEL.tabs.ledger} (${pendingLedgerFindings.length})`}
      </span>
    ) : (
      STRUCTURE_PANEL.tabs.ledger
    );

  const handleAdjudicate = (finding: ReviewFinding, index: number, disposition: string) => {
    if (!channel || !reviewReport || !sessionId || readOnly) return;
    const generation = reviewScopeGeneration.current;
    const isCurrentScope = () => generation === reviewScopeGeneration.current;
    setLedgerActionError(null);

    if (isFindingFactInventoryAction(finding, disposition)) {
      const actionId = `finding-inventory-${reviewReport.id}-${index}`;

      void sendAuthorAction(channel, {
        source_turn_ref: "panel",
        action_id: actionId,
        action_type: "start_fact_inventory",
        idempotency_key: actionId,
        payload: {
          trigger_type: "finding",
          report_id: reviewReport.id,
          finding_index: index,
          finding_rule: finding.rule,
        },
      })
        .then(() => {
          if (!isCurrentScope()) return;
          void queryClient.invalidateQueries({ queryKey: reviewQuery.queryKey });
          onClose();
        })
        .catch(() => {
          if (isCurrentScope())
            setLedgerActionError(STRUCTURE_PANEL.ledger.protagonistInventoryStartFailed);
        });

      return;
    }

    void sendAuthorAction(channel, {
      source_turn_ref: "panel",
      action_id: `adjudicate-${reviewReport.id}-${index}`,
      action_type: "adjudicate_finding",
      idempotency_key: `adjudicate-${reviewReport.id}-${index}-${disposition}`,
      payload: { report_id: reviewReport.id, finding_index: index, disposition },
    })
      .then(
        async (ack) => {
          const revision = await readAdjudicatedRevision(
            ack.receipt_id,
            isCurrentScope,
            async () => {
              await queryClient.cancelQueries({ queryKey: reviewQuery.queryKey });
              return queryClient.fetchQuery(reviewQuery);
            },
          );
          if (revision && isCurrentScope()) onFindingRevision(revision);
        },
        () => {
          if (isCurrentScope()) setLedgerActionError(STRUCTURE_PANEL.ledger.adjudicateFailed);
        },
      )
      .catch(() => {}); // The query exposes read failures and retries on reopen.
  };

  const selectedCharacter =
    selectedArchiveItem?.kind === "character"
      ? characters.find((item) => item.id === selectedArchiveItem.id)
      : undefined;
  const selectedGovernedMemory =
    selectedArchiveItem?.kind === "memory"
      ? governedMemories.find((item) => item.id === selectedArchiveItem.id)
      : undefined;
  const selectedMemory =
    selectedArchiveItem?.kind === "memory"
      ? (selectedGovernedMemory ??
        [...foreshadowing, ...rules].find((item) => item.id === selectedArchiveItem.id))
      : undefined;
  const selectedDetail = selectedCharacter
    ? { kind: "character" as const, item: selectedCharacter }
    : selectedMemory
      ? { kind: "memory" as const, item: selectedMemory }
      : null;

  const runMemoryGovernanceAction = (
    memoryId: string,
    action: "lock" | "unlock" | "deprecate" | "archive",
  ) => {
    if (!context.workId || memoryActionBusy) return;
    const workId = context.workId;
    setMemoryActionBusy(true);
    setMemoryActionError(null);
    const runner =
      action === "lock"
        ? lockMemory
        : action === "unlock"
          ? unlockMemory
          : action === "deprecate"
            ? deprecateMemory
            : archiveMemory;
    void runner(workId, memoryId)
      .then((res) => {
        if (!res.ok) {
          setMemoryActionError(STRUCTURE_PANEL.memory.actionFailed);
          return;
        }
        if (res.data) {
          const updated = res.data;
          setGovernedMemories((prev) =>
            prev.map((entry) => (entry.id === updated.id ? updated : entry)),
          );
        }
        void listMemories(workId)
          .then((listRes) => {
            if (listRes.ok && Array.isArray(listRes.data)) setGovernedMemories(listRes.data);
          })
          .catch(() => {});
        void getMemoryReferences(workId, memoryId)
          .then((refRes) => {
            if (refRes.ok && Array.isArray(refRes.data)) setMemoryRefs(refRes.data);
          })
          .catch(() => {});
        if (channel) {
          void getForeshadowing(channel, workId)
            .then((data) => setForeshadowing(data))
            .catch(() => {});
          void getRules(channel, workId)
            .then((data) => setRules(data))
            .catch(() => {});
          void getWorkStats(channel, workId)
            .then((data) => setStats(data))
            .catch(() => {});
        }
      })
      .catch(() => {
        setMemoryActionError(STRUCTURE_PANEL.memory.actionFailed);
      })
      .finally(() => setMemoryActionBusy(false));
  };

  const resolveRelatedMemory = (ref: string | null | undefined): MemoryItem | undefined => {
    if (!ref) return undefined;
    const normalized = ref.replace(/^memory:/, "");
    return governedMemories.find((entry) => entry.id === normalized);
  };

  const renderMemoryExtras = (item: MemoryItemData) => {
    const M = STRUCTURE_PANEL.memory;
    const newer = resolveRelatedMemory(selectedGovernedMemory?.superseded_by_ref);
    const older = resolveRelatedMemory(selectedGovernedMemory?.supersedes_ref);
    const hasRelation = Boolean(
      selectedGovernedMemory?.superseded_by_ref || selectedGovernedMemory?.supersedes_ref,
    );
    const terminal = isTerminalMemory(item.status);
    const locked = Boolean(item.locked);

    return (
      <>
        {hasRelation && (
          <div className={styles.memoryTraceSection}>
            <div className={styles.secTitle}>{M.revisionRelationTitle}</div>
            {selectedGovernedMemory?.superseded_by_ref && (
              <div className={styles.cardDesc}>
                {newer ? (
                  <button
                    className={styles.btnGhost}
                    onClick={() => setSelectedArchiveItem({ kind: "memory", id: newer.id })}
                  >
                    {`${M.supersededByNewer}：${compactPreview(newer.content, 36)}`}
                  </button>
                ) : (
                  M.supersededByNewer
                )}
              </div>
            )}
            {selectedGovernedMemory?.supersedes_ref && (
              <div className={styles.cardDesc}>
                {older ? (
                  <button
                    className={styles.btnGhost}
                    onClick={() => setSelectedArchiveItem({ kind: "memory", id: older.id })}
                  >
                    {`${M.supersedesOlder}：${compactPreview(older.content, 36)}`}
                  </button>
                ) : (
                  M.supersedesOlder
                )}
              </div>
            )}
          </div>
        )}
        <div className={styles.cardActions}>
          <button
            className={styles.btnSecondary}
            disabled={memoryActionBusy}
            onClick={() => runMemoryGovernanceAction(item.id, locked ? "unlock" : "lock")}
          >
            {memoryActionBusy ? M.actionPending : locked ? M.unlockAction : M.lockAction}
          </button>
          {!terminal && (
            <>
              <button
                className={styles.btnSecondary}
                disabled={memoryActionBusy || locked}
                onClick={() => runMemoryGovernanceAction(item.id, "deprecate")}
              >
                {M.deprecateAction}
              </button>
              <button
                className={styles.btnSecondary}
                disabled={memoryActionBusy || locked}
                onClick={() => runMemoryGovernanceAction(item.id, "archive")}
              >
                {M.archiveAction}
              </button>
            </>
          )}
        </div>
        {locked && !terminal && <div className={styles.detailHint}>{M.lockedHint}</div>}
        {memoryActionError && <div className={styles.footerActionError}>{memoryActionError}</div>}
        <div className={styles.memoryTraceSection}>
          <div className={styles.secTitle}>{M.traceTitle}</div>
          {memoryRefsLoading ? (
            <div className={styles.detailHint}>{M.traceLoading}</div>
          ) : memoryRefs.length === 0 ? (
            <div className={styles.detailHint}>{M.traceEmpty}</div>
          ) : (
            <div className={styles.memoryTraceList}>
              {memoryRefs.map((log) => (
                <div key={log.id} className={styles.memoryTraceItem}>
                  <div className={styles.memoryTraceMeta}>
                    <span>{memoryReferenceSceneLabel(log.reference_scene)}</span>
                    {formatMemoryTime(log.inserted_at) && (
                      <span>{formatMemoryTime(log.inserted_at)}</span>
                    )}
                  </div>
                  <div>{memoryReferenceReasonLabel(log.reference_reason)}</div>
                </div>
              ))}
            </div>
          )}
        </div>
      </>
    );
  };

  const normalizedMemoryKeyword = memoryKeyword.trim().toLowerCase();
  const filteredMemories = governedMemories.filter((item) => {
    if (memoryStatusFilter && item.status !== memoryStatusFilter) return false;
    if (!normalizedMemoryKeyword) return true;
    const haystack = [item.content, item.summary ?? "", ...visibleMemoryTags(item.tags)]
      .join(" ")
      .toLowerCase();
    return haystack.includes(normalizedMemoryKeyword);
  });

  // AU12 归并候选：同作品其余已确认角色，同名行置顶（最常见的归并场景）。
  const mergeCandidates = selectedCharacter
    ? [...characters]
        .filter((c) => c.id !== selectedCharacter.id)
        .sort(
          (a, b) =>
            Number(b.name === selectedCharacter.name) - Number(a.name === selectedCharacter.name),
        )
    : [];
  const mergeTarget = mergeCandidates.find((c) => c.id === mergeTargetId) ?? mergeCandidates[0];

  return (
    <div className={styles.panel}>
      <div className={styles.header}>
        <div className={styles.titleGroup}>
          <div className={styles.headerTitle}>{STRUCTURE_PANEL.title}</div>
          <div className={styles.headerSub}>
            {hasWork ? context.workTitle || STRUCTURE_PANEL.unnamedWork : STRUCTURE_PANEL.noWork}
          </div>
        </div>
        <button className={styles.closeBtn} onClick={onClose} aria-label={STRUCTURE_PANEL.close}>
          <X size={16} aria-hidden="true" />
        </button>
      </div>

      {archiveLoading && (
        <div className={styles.archiveStatusBanner} role="status">
          {hasArchiveSnapshot
            ? STRUCTURE_PANEL.archiveStatus.refreshing
            : STRUCTURE_PANEL.archiveStatus.loading}
        </div>
      )}
      {!archiveLoading && archiveError && hasArchiveSnapshot && (
        <div
          className={`${styles.archiveStatusBanner} ${styles.archiveStatusBannerError}`}
          role="status"
        >
          <span>{STRUCTURE_PANEL.archiveStatus.readFailed}</span>
          <button
            className={styles.archiveStatusRetry}
            onClick={() => setProfileRetryNonce((value) => value + 1)}
          >
            {STRUCTURE_PANEL.archiveStatus.retryLabel}
          </button>
        </div>
      )}

      <div className={styles.overview}>
        {stats && (
          <>
            <div className={styles.overviewItem}>
              <span className={styles.overviewLabel}>{STRUCTURE_PANEL.stats.volumes}</span>
              <span className={styles.overviewValue}>{stats.volumes}</span>
            </div>
            <div className={styles.overviewItem}>
              <span className={styles.overviewLabel}>{STRUCTURE_PANEL.stats.drafts}</span>
              <span className={styles.overviewValue}>
                {stats.drafts_accepted}/{stats.drafts_total}
              </span>
            </div>
            <div className={styles.overviewItem}>
              <span className={styles.overviewLabel}>{STRUCTURE_PANEL.stats.characters}</span>
              <span className={styles.overviewValue}>{stats.characters}</span>
            </div>
            <div className={styles.overviewItem}>
              <span className={styles.overviewLabel}>{STRUCTURE_PANEL.stats.memories}</span>
              <span className={styles.overviewValue}>{stats.memory_items}</span>
            </div>
          </>
        )}
        <div className={styles.overviewItem}>
          <span className={styles.overviewLabel}>{STRUCTURE_PANEL.stats.pending}</span>
          <span
            className={
              pendingAdoptions.length > 0 ? styles.overviewValueAccent : styles.overviewValue
            }
          >
            {pendingAdoptions.length}
          </span>
        </div>
      </div>

      <Tabs.Root
        value={activeTab}
        onValueChange={(value) => {
          setActiveTab(value as TabType);
          setSelectedArchiveItem(null);
        }}
        className={styles.tabsRoot}
      >
        <Tabs.List className={styles.tabs}>
          <Tabs.Trigger className={styles.tabBtn} value="overview">
            {tabLabel("overview", STRUCTURE_PANEL.tabs.overview)}
          </Tabs.Trigger>
          <Tabs.Trigger className={styles.tabBtn} value="outline">
            {tabLabel("outline", STRUCTURE_PANEL.tabs.outline)}
          </Tabs.Trigger>
          <Tabs.Trigger className={styles.tabBtn} value="character">
            {tabLabel("character", STRUCTURE_PANEL.tabs.character)}
          </Tabs.Trigger>
          <Tabs.Trigger className={styles.tabBtn} value="foreshadowing">
            {tabLabel("foreshadowing", STRUCTURE_PANEL.tabs.foreshadowing)}
          </Tabs.Trigger>
          <Tabs.Trigger className={styles.tabBtn} value="rule">
            {tabLabel("rule", STRUCTURE_PANEL.tabs.rule)}
          </Tabs.Trigger>
          <Tabs.Trigger className={styles.tabBtn} value="memory">
            {tabLabel("memory", STRUCTURE_PANEL.tabs.memory)}
          </Tabs.Trigger>
          <Tabs.Trigger className={styles.tabBtn} value="ledger">
            {ledgerTabLabel}
          </Tabs.Trigger>
        </Tabs.List>

        <div className={styles.content}>
          <Tabs.Content value="overview" className={styles.tabContent}>
            {profileLoadFailed ? (
              <EmptyState
                title={STRUCTURE_PANEL.profile.readFailureTitle}
                description={STRUCTURE_PANEL.profile.readFailureDescription}
                actionLabel={STRUCTURE_PANEL.profile.readFailureRetryLabel}
                actionVariant="secondary"
                onAction={() => setProfileRetryNonce((value) => value + 1)}
              />
            ) : (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>{STRUCTURE_PANEL.profile.sectionTitle}</span>
                  <span className={styles.profileStatusBadge}>
                    {profileStatusLabel(profile?.status)}
                  </span>
                </div>
                <div className={styles.profileTitle}>
                  {profileText(profile?.title ?? context.workTitle)}
                </div>
                <dl className={styles.profileRows}>
                  {profileRows(profile).map((row) => (
                    <div className={styles.profileRow} key={row.label}>
                      <dt>{row.label}</dt>
                      <dd>{row.value}</dd>
                    </div>
                  ))}
                </dl>
                <div className={styles.detailHint}>{STRUCTURE_PANEL.profile.readonlyHint}</div>
                <div className={styles.cardActions}>
                  <button
                    className={styles.btnSecondary}
                    disabled={!hasWork}
                    onClick={() => onPrepareGoal(STRUCTURE_PANEL.profile.revisePrompt)}
                  >
                    {STRUCTURE_PANEL.profile.reviseLabel}
                  </button>
                </div>
                {assumptions.length > 0 && (
                  <div className={styles.assumptionSection}>
                    <div className={styles.secHeader}>
                      <span className={styles.secTitle}>
                        {STRUCTURE_PANEL.assumptions.sectionTitle}
                      </span>
                    </div>
                    <div className={styles.detailHint}>{STRUCTURE_PANEL.assumptions.hint}</div>
                    {assumptions.map((assumption) => (
                      <div className={styles.assumptionRow} key={assumption.id}>
                        <div className={styles.assumptionBody}>
                          <span className={styles.assumptionBadge}>
                            {STRUCTURE_PANEL.assumptions.badge}
                          </span>
                          <span className={styles.assumptionName}>
                            {(assumption.narrative_role &&
                              STRUCTURE_PANEL.assumptions.roleLabels[assumption.narrative_role]) ??
                              ""}
                            {assumption.narrative_role ? "：" : ""}
                            {assumption.name}
                          </span>
                          {assumption.summary && (
                            <span className={styles.assumptionSummary}>{assumption.summary}</span>
                          )}
                        </div>
                        <div className={styles.cardActions}>
                          <button
                            className={styles.btnSecondary}
                            onClick={() => decideAssumption(assumption, "confirm")}
                          >
                            {STRUCTURE_PANEL.assumptions.confirmLabel}
                          </button>
                          <button
                            className={styles.btnSecondary}
                            onClick={() => decideAssumption(assumption, "discard")}
                          >
                            {STRUCTURE_PANEL.assumptions.discardLabel}
                          </button>
                        </div>
                      </div>
                    ))}
                    {assumptionActionError && (
                      <div className={styles.footerActionError}>{assumptionActionError}</div>
                    )}
                  </div>
                )}
              </div>
            )}
            {reviewReport && (
              <div className={styles.section}>
                <button className={styles.btnGhost} onClick={() => setActiveTab("ledger")}>
                  {pendingLedgerFindings.length > 0
                    ? STRUCTURE_PANEL.ledger.overviewLine(pendingLedgerFindings.length)
                    : STRUCTURE_PANEL.ledger.overviewLineClear}
                </button>
              </div>
            )}
            {renderPendingSection(
              "overview",
              pendingByTab.overview,
              getArtifactActionState,
              onArtifactAction,
            )}
          </Tabs.Content>

          <Tabs.Content value="foreshadowing" className={styles.tabContent}>
            {renderPendingSection(
              "foreshadowing",
              pendingByTab.foreshadowing,
              getArtifactActionState,
              onArtifactAction,
            )}
            {foreshadowing.length > 0 && (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>
                    {STRUCTURE_PANEL.confirmedForeshadowingSection}
                    {` · ${foreshadowing.length}`}
                  </span>
                  <button
                    className={styles.btnSecondary}
                    onClick={() => {
                      onPrepareGoal(STRUCTURE_PANEL.newForeshadowingPrompt);
                    }}
                  >
                    {STRUCTURE_PANEL.newForeshadowing}
                  </button>
                </div>
                {foreshadowing.map((item) => {
                  const cleanTags = visibleMemoryTags(item.tags);
                  return (
                    <div
                      key={item.id}
                      className={styles.cardItem}
                      data-selected={selectedArchiveItem?.id === item.id ? "true" : "false"}
                    >
                      <div className={styles.cardTitle}>{item.content}</div>
                      <div className={styles.cardDesc}>
                        {memoryTypeLabel(item.type)}
                        {cleanTags.length > 0 && ` · ${cleanTags.join("、")}`}
                      </div>
                      <div className={styles.cardActions}>
                        <button
                          className={styles.btnGhost}
                          aria-pressed={selectedArchiveItem?.id === item.id}
                          onClick={() => setSelectedArchiveItem({ kind: "memory", id: item.id })}
                        >
                          {selectedArchiveItem?.id === item.id
                            ? STRUCTURE_PANEL.selected
                            : STRUCTURE_PANEL.viewDetail}
                        </button>
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
            {selectedDetail &&
              renderDetail(
                selectedDetail,
                selectedDetail.kind === "memory"
                  ? renderMemoryExtras(selectedDetail.item)
                  : undefined,
              )}
            {pendingByTab.foreshadowing.length === 0 && foreshadowing.length === 0 && (
              <EmptyState
                title={STRUCTURE_PANEL.foreshadowingEmptyTitle}
                description={STRUCTURE_PANEL.foreshadowingEmptyDesc}
                actionLabel={STRUCTURE_PANEL.newForeshadowing}
                onAction={() => {
                  onPrepareGoal(STRUCTURE_PANEL.newForeshadowingPrompt);
                }}
              />
            )}
          </Tabs.Content>

          <Tabs.Content value="outline" className={styles.tabContent}>
            {/* 大纲与结构单一数据源：已采纳卷/章结构（结构携带摘要+进度），不再有独立计划视图。 */}
            {renderPendingSection(
              "outline",
              pendingByTab.outline,
              getArtifactActionState,
              onArtifactAction,
            )}
            {renderPlanningMission()}
            {skeletonProgressLine && (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>{STRUCTURE_PANEL.skeletonProgress.label}</span>
                </div>
                <div className={styles.detailHint}>{skeletonProgressLine}</div>
              </div>
            )}
            {/* B11A CP3（43 §5.0.7 / VS-00J §3.2 形态 A）：开新卷动作入口——仅当已有
                已采纳卷结构时出现；只触发规划，范围由服务端机械推导，候选仍走既有对话区/
                采纳管道，不在这里直接写档案。 */}
            {planVolumes.length > 0 && (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>
                    {STRUCTURE_PANEL.planNextVolume.sectionTitle}
                  </span>
                  <button
                    className={`${styles.btnSecondary} ${styles.planNextVolumeButton}`}
                    disabled={planNextVolumeBusy}
                    onClick={startNextVolumePlanning}
                  >
                    {planNextVolumeBusy
                      ? STRUCTURE_PANEL.planNextVolume.loadingLabel
                      : STRUCTURE_PANEL.planNextVolume.label}
                  </button>
                </div>
                <div className={styles.detailHint}>{STRUCTURE_PANEL.planNextVolume.hint}</div>
                {planNextVolumeError && (
                  <div className={styles.footerActionError}>{planNextVolumeError}</div>
                )}
              </div>
            )}
            {planChapters.length > 0 ? (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>
                    {STRUCTURE_PANEL.acceptedChapterPlanSection}
                    {` · ${planChapters.length}${STRUCTURE_PANEL.chapterCountUnit}`}
                  </span>
                </div>
                {showVolumeGrouping ? (
                  planVolumes.map((vol) => (
                    <div key={vol.id}>
                      <div className={styles.volumeHeader}>
                        {vol.title}
                        {` · ${vol.chapters.length}${STRUCTURE_PANEL.chapterCountUnit}`}
                      </div>
                      {renderVolumeBlueprint(vol)}
                      {vol.chapters.map(renderPlanChapter)}
                    </div>
                  ))
                ) : (
                  <>
                    {renderVolumeBlueprint(planVolumes[0])}
                    {planChapters.map(renderPlanChapter)}
                  </>
                )}
              </div>
            ) : pendingByTab.outline.length === 0 ? (
              <EmptyState
                title={STRUCTURE_PANEL.outlineEmptyTitle}
                description={
                  hasWork
                    ? STRUCTURE_PANEL.outlineEmptyWithWork
                    : STRUCTURE_PANEL.outlineEmptyNoWork
                }
                actionLabel={STRUCTURE_PANEL.startPlanning}
                actionVariant="secondary"
                onAction={() => {
                  onPrepareGoal(STRUCTURE_PANEL.startPlanningPrompt);
                }}
              />
            ) : null}
          </Tabs.Content>

          <Tabs.Content value="character" className={styles.tabContent}>
            {renderPendingSection(
              "character",
              pendingByTab.character,
              getArtifactActionState,
              onArtifactAction,
            )}
            {characters.length > 0 ? (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>
                    {STRUCTURE_PANEL.acceptedCharactersSection}
                    {` · ${characters.length}${STRUCTURE_PANEL.characterCountUnit}`}
                    {!characters.some((c) => c.narrative_role === "PROTAGONIST") && (
                      <span className={styles.cardLabelInline}>
                        {STRUCTURE_PANEL.protagonistUnsetHint}
                      </span>
                    )}
                  </span>
                  <button
                    className={styles.btnSecondary}
                    onClick={() => {
                      onPrepareGoal(STRUCTURE_PANEL.createCharacterPrompt);
                    }}
                  >
                    {STRUCTURE_PANEL.createCharacter}
                  </button>
                </div>
                {characters.map((char) => (
                  <div
                    key={char.id}
                    className={styles.cardItem}
                    data-selected={selectedArchiveItem?.id === char.id ? "true" : "false"}
                  >
                    <div className={styles.cardTitle}>
                      {char.name}
                      {char.narrative_role && (
                        <span className={styles.cardLabelInline}>
                          {displayName("narrative_role", char.narrative_role)}
                        </span>
                      )}
                      {char.role && <span className={styles.cardLabelInline}>{char.role}</span>}
                    </div>
                    {char.summary && <div className={styles.cardDesc}>{char.summary}</div>}
                    {char.aliases && char.aliases.length > 0 && (
                      <div className={styles.cardDesc}>
                        {STRUCTURE_PANEL.aliasPrefix}
                        {char.aliases.join("、")}
                      </div>
                    )}
                    <div className={styles.cardActions}>
                      <button
                        className={styles.btnGhost}
                        aria-pressed={selectedArchiveItem?.id === char.id}
                        onClick={() => setSelectedArchiveItem({ kind: "character", id: char.id })}
                      >
                        {selectedArchiveItem?.id === char.id
                          ? STRUCTURE_PANEL.selected
                          : STRUCTURE_PANEL.viewDetail}
                      </button>
                    </div>
                  </div>
                ))}
              </div>
            ) : pendingByTab.character.length === 0 ? (
              <EmptyState
                title={STRUCTURE_PANEL.characterEmptyTitle}
                description={
                  hasWork
                    ? STRUCTURE_PANEL.characterEmptyWithWork
                    : STRUCTURE_PANEL.characterEmptyNoWork
                }
                actionLabel={STRUCTURE_PANEL.createCharacter}
                onAction={() => {
                  onPrepareGoal(STRUCTURE_PANEL.createCharacterPrompt);
                }}
              />
            ) : null}
            {selectedDetail &&
              renderDetail(
                selectedDetail,
                selectedDetail.kind === "character" &&
                  selectedCharacter &&
                  mergeCandidates.length > 0 ? (
                  <div className={styles.cardActions}>
                    <button
                      className={styles.btnSecondary}
                      onClick={() => openMergeDialog(mergeCandidates)}
                    >
                      {STRUCTURE_PANEL.characterMerge.openLabel}
                    </button>
                  </div>
                ) : undefined,
              )}
            {selectedCharacter && mergeTarget && (
              <Dialog.Root
                open={mergeDialogOpen}
                onOpenChange={(open) => {
                  if (!mergeBusy) setMergeDialogOpen(open);
                }}
              >
                <Dialog.Portal>
                  <Dialog.Overlay className={styles.dialogOverlay} />
                  <Dialog.Content
                    className={styles.dialogContent}
                    aria-describedby="character-merge-hint"
                  >
                    <Dialog.Title className={styles.dialogTitle}>
                      {STRUCTURE_PANEL.characterMerge.dialogTitle}
                    </Dialog.Title>
                    <p id="character-merge-hint" className={styles.dialogDescription}>
                      {STRUCTURE_PANEL.characterMerge.dialogHint}
                    </p>
                    <label className={styles.dialogField}>
                      {STRUCTURE_PANEL.characterMerge.targetLabel}
                      <select
                        className={styles.dialogSelect}
                        value={mergeTarget.id}
                        onChange={(event) => setMergeTargetId(event.target.value)}
                      >
                        {mergeCandidates.map((candidate) => (
                          <option key={candidate.id} value={candidate.id}>
                            {candidate.name}
                            {candidate.role ? `（${candidate.role}）` : ""}
                            {candidate.summary ? ` — ${candidate.summary.slice(0, 24)}` : ""}
                          </option>
                        ))}
                      </select>
                    </label>
                    <fieldset className={styles.dialogField}>
                      <legend>{STRUCTURE_PANEL.characterMerge.keepNameLabel}</legend>
                      <label className={styles.dialogRadioRow}>
                        <input
                          type="radio"
                          name="merge-keep-name"
                          checked={mergeKeepName === "target"}
                          onChange={() => setMergeKeepName("target")}
                        />
                        {STRUCTURE_PANEL.characterMerge.keepTargetName(mergeTarget.name)}
                      </label>
                      <label className={styles.dialogRadioRow}>
                        <input
                          type="radio"
                          name="merge-keep-name"
                          checked={mergeKeepName === "source"}
                          onChange={() => setMergeKeepName("source")}
                        />
                        {STRUCTURE_PANEL.characterMerge.keepSourceName(selectedCharacter.name)}
                      </label>
                    </fieldset>
                    <div className={styles.dialogConsequence}>
                      {STRUCTURE_PANEL.characterMerge.consequence(
                        selectedCharacter.name,
                        mergeTarget.name,
                      )}
                    </div>
                    {mergeError && <div className={styles.dialogError}>{mergeError}</div>}
                    <div className={styles.dialogActions}>
                      <Dialog.Close asChild>
                        <button className={styles.btnGhost} disabled={mergeBusy}>
                          {STRUCTURE_PANEL.characterMerge.cancelLabel}
                        </button>
                      </Dialog.Close>
                      <button
                        className={styles.btnSecondary}
                        disabled={mergeBusy}
                        onClick={() => mergeCharacters(selectedCharacter, mergeTarget.id)}
                      >
                        {STRUCTURE_PANEL.characterMerge.confirmLabel}
                      </button>
                    </div>
                  </Dialog.Content>
                </Dialog.Portal>
              </Dialog.Root>
            )}
          </Tabs.Content>

          <Tabs.Content value="rule" className={styles.tabContent}>
            {renderPendingSection(
              "rule",
              pendingByTab.rule,
              getArtifactActionState,
              onArtifactAction,
            )}
            {rules.length > 0 ? (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>
                    {STRUCTURE_PANEL.confirmedRulesSection}
                    {` · ${rules.length}${STRUCTURE_PANEL.ruleCountUnit}`}
                  </span>
                  <button
                    className={styles.btnSecondary}
                    onClick={() => {
                      onPrepareGoal(STRUCTURE_PANEL.newRulePrompt);
                    }}
                  >
                    {STRUCTURE_PANEL.newRule}
                  </button>
                </div>
                {rules.map((item) => {
                  const cleanTags = visibleMemoryTags(item.tags);
                  return (
                    <div
                      key={item.id}
                      className={styles.cardItem}
                      data-selected={selectedArchiveItem?.id === item.id ? "true" : "false"}
                    >
                      <div className={styles.cardTitle}>{item.content}</div>
                      <div className={styles.cardDesc}>
                        {memoryTypeLabel(item.type)}
                        {cleanTags.length > 0 && ` · ${cleanTags.join("、")}`}
                      </div>
                      <div className={styles.cardActions}>
                        <button
                          className={styles.btnGhost}
                          aria-pressed={selectedArchiveItem?.id === item.id}
                          onClick={() => setSelectedArchiveItem({ kind: "memory", id: item.id })}
                        >
                          {selectedArchiveItem?.id === item.id
                            ? STRUCTURE_PANEL.selected
                            : STRUCTURE_PANEL.viewDetail}
                        </button>
                      </div>
                    </div>
                  );
                })}
              </div>
            ) : pendingByTab.rule.length === 0 ? (
              <EmptyState
                title={STRUCTURE_PANEL.ruleEmptyTitle}
                description={STRUCTURE_PANEL.ruleEmptyDesc}
                actionLabel={STRUCTURE_PANEL.newRule}
                onAction={() => {
                  onPrepareGoal(STRUCTURE_PANEL.newRulePrompt);
                }}
              />
            ) : null}
            {selectedDetail &&
              renderDetail(
                selectedDetail,
                selectedDetail.kind === "memory"
                  ? renderMemoryExtras(selectedDetail.item)
                  : undefined,
              )}
          </Tabs.Content>

          <Tabs.Content value="memory" className={styles.tabContent}>
            {renderPendingSection(
              "memory",
              pendingByTab.memory,
              getArtifactActionState,
              onArtifactAction,
            )}
            <div className={styles.section}>
              <div className={styles.secHeader}>
                <span className={styles.secTitle}>
                  {STRUCTURE_PANEL.memory.sectionTitle}
                  {governedMemories.length > 0 &&
                    ` · ${filteredMemories.length}${STRUCTURE_PANEL.memory.countUnit}`}
                </span>
              </div>
              {governedMemories.length > 0 && (
                <div className={styles.memoryFilterBar}>
                  <input
                    type="search"
                    className={styles.memorySearchInput}
                    placeholder={STRUCTURE_PANEL.memory.keywordPlaceholder}
                    aria-label={STRUCTURE_PANEL.memory.keywordPlaceholder}
                    value={memoryKeyword}
                    onChange={(event) => setMemoryKeyword(event.target.value)}
                  />
                  <select
                    className={styles.memoryStatusSelect}
                    aria-label={STRUCTURE_PANEL.detailRows.state}
                    value={memoryStatusFilter}
                    onChange={(event) => setMemoryStatusFilter(event.target.value)}
                  >
                    <option value="">{STRUCTURE_PANEL.memory.allStatuses}</option>
                    {displayCodes("memory_status").map((code) => (
                      <option key={code} value={code}>
                        {memoryStatusLabel(code)}
                      </option>
                    ))}
                  </select>
                </div>
              )}
              {selectedDetail?.kind === "memory" &&
                renderDetail(selectedDetail, renderMemoryExtras(selectedDetail.item))}
              {filteredMemories.length > 0 ? (
                filteredMemories.map((item) => {
                  const cleanTags = visibleMemoryTags(item.tags);
                  const metaParts = [
                    memoryTypeLabel(item.type),
                    memoryScopeLabel(item.scope),
                    memoryStatusLabel(item.status),
                    memoryRecallLabel(item),
                    item.locked ? STRUCTURE_PANEL.detailValues.locked : null,
                    ...cleanTags,
                  ].filter((part): part is string => Boolean(part));
                  return (
                    <div
                      key={item.id}
                      className={styles.cardItem}
                      data-selected={selectedArchiveItem?.id === item.id ? "true" : "false"}
                    >
                      <div className={styles.cardTitle}>{item.content}</div>
                      <div className={styles.cardDesc}>{metaParts.join(" · ")}</div>
                      <div className={styles.cardActions}>
                        <button
                          className={styles.btnGhost}
                          aria-pressed={selectedArchiveItem?.id === item.id}
                          onClick={() => setSelectedArchiveItem({ kind: "memory", id: item.id })}
                        >
                          {selectedArchiveItem?.id === item.id
                            ? STRUCTURE_PANEL.selected
                            : STRUCTURE_PANEL.viewDetail}
                        </button>
                      </div>
                    </div>
                  );
                })
              ) : governedMemories.length > 0 ? (
                <EmptyState
                  title={STRUCTURE_PANEL.memory.emptyTitle}
                  description={STRUCTURE_PANEL.memory.filteredEmptyDesc}
                />
              ) : pendingByTab.memory.length === 0 ? (
                <EmptyState
                  title={STRUCTURE_PANEL.memory.emptyTitle}
                  description={STRUCTURE_PANEL.memory.emptyDesc}
                />
              ) : null}
            </div>
          </Tabs.Content>

          <Tabs.Content value="ledger" className={styles.tabContent}>
            <div className={styles.section}>
              <div className={styles.secHeader}>
                <span className={styles.secTitle}>
                  {STRUCTURE_PANEL.ledger.threadsSectionTitle}
                </span>
              </div>
              {THREAD_ORDER.map((key) => {
                const entries = ledgerThreads?.[key] ?? [];
                const chip = threadChip(entries);
                return (
                  <div key={key} className={styles.ledgerRow}>
                    <div className={styles.ledgerRowMain}>
                      <span className={styles.cardTitle}>
                        {STRUCTURE_PANEL.ledger.threadNames[key]}
                      </span>
                      <span className={styles.cardDesc}>{threadSummary(key, entries)}</span>
                    </div>
                    {chip && (
                      <span
                        className={
                          chip.accent
                            ? `${styles.ledgerChip} ${styles.ledgerChipAccent}`
                            : styles.ledgerChip
                        }
                      >
                        {chip.text}
                      </span>
                    )}
                  </div>
                );
              })}
              <div className={styles.detailHint}>{STRUCTURE_PANEL.ledger.jumpHint}</div>
            </div>
            {(ledgerActionError || review.isError) && (
              <div role="status" className={styles.archiveStatusBannerError}>
                {ledgerActionError ?? STRUCTURE_PANEL.ledger.reviewReadFailed}
              </div>
            )}
            {reviewReport ? (
              <div className={styles.section}>
                <div className={styles.secHeader}>
                  <span className={styles.secTitle}>
                    {STRUCTURE_PANEL.ledger.reportTitle}
                    {reviewReport.scanned_at_seq != null &&
                      ` · ${STRUCTURE_PANEL.ledger.reportUpTo(reviewReport.scanned_at_seq)}`}
                  </span>
                  <span
                    className={
                      pendingLedgerFindings.length > 0
                        ? `${styles.ledgerChip} ${styles.ledgerChipAccent}`
                        : styles.ledgerChip
                    }
                  >
                    {pendingLedgerFindings.length > 0
                      ? STRUCTURE_PANEL.ledger.reportPendingChip
                      : STRUCTURE_PANEL.ledger.reportResolvedChip}
                  </span>
                </div>
                {reviewReport.findings.map((finding, index) => (
                  <div key={`${finding.rule}-${index}`} className={styles.cardItem}>
                    <div className={styles.cardTitle}>{finding.signal}</div>
                    <div className={styles.cardDesc}>
                      {STRUCTURE_PANEL.ledger.evidencePrefix}
                      {formatFindingSourceRefs(
                        finding.source_refs,
                        planChapters,
                        characters,
                        governedMemories,
                      )}
                    </div>
                    {finding.disposition ? (
                      <div className={styles.cardDesc}>
                        {STRUCTURE_PANEL.ledger.dispositionDone}
                        {" · "}
                        {reviewFindingDispositionLabel(finding, finding.disposition)}
                      </div>
                    ) : (
                      <div className={styles.cardActions}>
                        {(
                          ["revise_design", "revise_prose", "accept_drift", "dismiss"] as const
                        ).map((disposition) => (
                          <button
                            key={disposition}
                            disabled={readOnly || !sessionId}
                            className={
                              isFindingFactInventoryAction(finding, disposition)
                                ? styles.btnPrimary
                                : styles.btnSecondary
                            }
                            onClick={() => handleAdjudicate(finding, index, disposition)}
                          >
                            {reviewFindingDispositionLabel(finding, disposition)}
                          </button>
                        ))}
                      </div>
                    )}
                  </div>
                ))}
                <div className={styles.detailHint}>{STRUCTURE_PANEL.ledger.boundaryHint}</div>
              </div>
            ) : (
              <EmptyState
                title={STRUCTURE_PANEL.ledger.reportTitle}
                description={STRUCTURE_PANEL.ledger.reportEmpty}
              />
            )}
            {revisionFollowUps.length > 0 && (
              <div className={styles.section}>
                <h3 className={styles.secTitle}>{STRUCTURE_PANEL.ledger.revisionReceipts}</h3>
                {revisionFollowUps.map((revision) => (
                  <div key={revision.receipt_id} className={styles.cardItem}>
                    <div className={styles.cardTitle}>{revision.signal}</div>
                    <div className={styles.cardDesc}>
                      {STRUCTURE_PANEL.ledger.dispositions[revision.disposition]}
                    </div>
                    <button
                      type="button"
                      className={styles.btnSecondary}
                      onClick={() => onFindingRevision(revision)}
                    >
                      {STRUCTURE_PANEL.ledger.prepareRevision}
                    </button>
                  </div>
                ))}
              </div>
            )}
          </Tabs.Content>
        </div>
      </Tabs.Root>

      <div className={styles.footerActions}>
        <div className={styles.footerActionButtons}>
          {activeTab === "overview" && (
            <button
              className={styles.btnSecondary}
              onClick={() => {
                if (!channel || !hasWork) return;
                const nonce = `fact-inventory-${Date.now()}`;
                setFactInventoryActionError(null);
                void sendAuthorAction(channel, {
                  source_turn_ref: "panel",
                  action_id: nonce,
                  action_type: "start_fact_inventory",
                  idempotency_key: nonce,
                })
                  .then(() => onClose())
                  .catch(() =>
                    setFactInventoryActionError(STRUCTURE_PANEL.factInventory.startFailed),
                  );
              }}
            >
              {STRUCTURE_PANEL.factInventory.label}
            </button>
          )}
          <button
            className={styles.btnSecondary}
            onClick={() => {
              // CP4c-2：脉络页动作=显式发起全书审读（ledger_reconciliation_v1 AgentRun，
              // 异步于 turn 主链、运行进对话流）；其余 tab 保持意图发起回对话流。
              if (activeTab === "ledger") {
                if (!channel) return;
                const nonce = `full-review-${Date.now()}`;
                setLedgerActionError(null);
                void sendAuthorAction(channel, {
                  source_turn_ref: "panel",
                  action_id: nonce,
                  action_type: "start_full_review",
                  idempotency_key: nonce,
                })
                  .then(() => onClose())
                  .catch(() => setLedgerActionError(STRUCTURE_PANEL.ledger.reviewStartFailed));
                return;
              }
              onPrepareGoal(footerAction.prompt);
            }}
          >
            {footerAction.label}
          </button>
        </div>
        <div className={styles.actionsHint}>
          {activeTab === "overview" ? STRUCTURE_PANEL.factInventory.hint : footerAction.hint}
        </div>
        {factInventoryActionError && (
          <div className={styles.footerActionError}>{factInventoryActionError}</div>
        )}
      </div>
    </div>
  );
}

function renderPendingSection(
  tab: PendingTabType,
  artifacts: ArtifactEntry[],
  getArtifactActionState: Props["getArtifactActionState"],
  onArtifactAction: Props["onArtifactAction"],
) {
  if (artifacts.length === 0) return null;

  return (
    <div className={styles.section}>
      <div className={styles.secHeader}>
        <span className={styles.secTitleAccent}>{STRUCTURE_PANEL.pendingSections[tab]}</span>
      </div>
      {artifacts.map((artifact) => {
        const acceptAction = getArtifactActionState(artifact, "accept");
        const editAction = getArtifactActionState(artifact, "edit_then_accept");
        const discardAction = getArtifactActionState(artifact, "discard");

        return (
          <div key={artifact.artifact_id} className={styles.cardAccent}>
            <div className={styles.cardLabel}>{STRUCTURE_PANEL.pendingBadges[tab]}</div>
            <div className={styles.cardTitle}>{pendingArtifactTitle(artifact, tab)}</div>
            <div className={styles.cardDesc}>
              {acceptAction.candidateText ?? pendingArtifactDescription(artifact, tab)}
            </div>
            <div className={styles.cardDesc}>
              {acceptAction.effectNotice ??
                adoptionEffectNotice(artifact) ??
                STRUCTURE_PANEL.pendingDestinations[tab]}
            </div>
            <div className={styles.cardActions}>
              <button
                className={styles.btnPrimary}
                disabled={!acceptAction.enabled}
                title={acceptAction.disabledReason}
                onClick={() => onArtifactAction(artifact, "accept")}
              >
                {STRUCTURE_PANEL.pendingAcceptLabels[tab]}
              </button>
              <button
                className={styles.btnSecondary}
                disabled={!editAction.enabled}
                title={editAction.disabledReason}
                onClick={() => onArtifactAction(artifact, "edit_then_accept")}
              >
                {STRUCTURE_PANEL.requestRevision}
              </button>
              <button
                className={styles.btnGhost}
                disabled={!discardAction.enabled}
                title={discardAction.disabledReason}
                onClick={() => onArtifactAction(artifact, "discard")}
              >
                {STRUCTURE_PANEL.discardPending}
              </button>
            </div>
          </div>
        );
      })}
    </div>
  );
}

function EmptyState({
  title,
  description,
  actionLabel,
  actionVariant = "primary",
  onAction,
}: {
  title: string;
  description: string;
  actionLabel?: string;
  actionVariant?: "primary" | "secondary";
  onAction?: () => void;
}) {
  return (
    <div className={styles.emptySection}>
      <div className={styles.emptyTitle}>{title}</div>
      <div className={styles.emptyDesc}>{description}</div>
      {actionLabel && onAction && (
        <button
          className={actionVariant === "primary" ? styles.btnPrimary : styles.btnSecondary}
          onClick={onAction}
        >
          {actionLabel}
        </button>
      )}
    </div>
  );
}

function renderDetail(detail: ArchiveDetailItem, actions?: ReactNode) {
  const summary = archiveDetailSummary(detail);
  const heading =
    detail.kind === "memory" ? STRUCTURE_PANEL.memory.detailTitle : STRUCTURE_PANEL.detailTitle;

  return (
    <div className={styles.detailPanel}>
      <div className={styles.secHeader}>
        <span className={styles.secTitle}>{heading}</span>
      </div>
      <div className={styles.detailTitle}>{archiveDetailTitle(detail)}</div>
      {summary && <div className={styles.cardDesc}>{summary}</div>}
      <dl className={styles.detailRows}>
        {archiveDetailRows(detail).map((row) => (
          <div className={styles.detailRow} key={row.label}>
            <dt>{row.label}</dt>
            <dd>{row.value}</dd>
          </div>
        ))}
      </dl>
      {actions}
      <div className={styles.detailHint}>{STRUCTURE_PANEL.detailHint}</div>
    </div>
  );
}
