// Design: docs/design/ui/43-structure-panel.md §4.3 / §5.0.8
// Prototype: novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)
import type { CharacterData, MemoryItemData } from "./socket";
import { displayCodes, displayName } from "./authorVisible";
import { STRUCTURE_PANEL } from "./copy";

export type ArchiveDetailItem =
  | { kind: "character"; item: CharacterData }
  | { kind: "memory"; item: MemoryItemData };

export interface ArchiveDetailRow {
  label: string;
  value: string;
}

export type MemoryStatusTone = "confirmed" | "stabilized" | "draft" | "conflicted" | "terminal";

const TERMINAL_STATUSES = new Set(["SUPERSEDED", "DEPRECATED", "ARCHIVED"]);

/** 内部引用标签前缀（候选/候选集/决策/调用等）——作者可见面不展示原值。 */
const INTERNAL_REF_TAG_PREFIX =
  /^(candidate:|candidate_set:|decision:|pcall:|prun:|trace:|artifact:|behavior:|frame:|plan:)/;

function nonEmpty(value: string | null | undefined): string | null {
  if (typeof value !== "string") return null;
  const trimmed = value.trim();
  return trimmed.length > 0 ? trimmed : null;
}

function formatNumber(value: number | null | undefined): string | null {
  if (typeof value !== "number" || Number.isNaN(value)) return null;
  return Number.isInteger(value) ? String(value) : value.toFixed(2);
}

function pushRow(rows: ArchiveDetailRow[], label: string, value: string | null): void {
  if (!value) return;
  rows.push({ label, value });
}

export function memoryTypeLabel(value: string | null | undefined): string {
  return displayName("memory_type", value ?? "");
}

export function memoryStatusLabel(value: string | null | undefined): string {
  return displayName("memory_status", value ?? "");
}

export function memoryScopeLabel(value: string | null | undefined): string {
  return displayName("memory_scope", value ?? "");
}

export function memorySourceLabel(value: string | null | undefined): string {
  return displayName("memory_source_type", value ?? "");
}

export function memoryReferenceSceneLabel(scene: string | null | undefined): string {
  const normalized = nonEmpty(scene);
  if (!normalized) return STRUCTURE_PANEL.memory.traceSceneFallback;
  return (
    STRUCTURE_PANEL.memory.traceSceneLabels[normalized] ??
    STRUCTURE_PANEL.memory.traceSceneFallback
  );
}

const DIALOGUE_MATCHED_PREFIX = "dialogue recall matched author input:";

export function memoryReferenceReasonLabel(reason: string | null | undefined): string {
  const normalized = nonEmpty(reason);
  if (!normalized) return STRUCTURE_PANEL.memory.traceNoReason;
  if (normalized === "dialogue context recall") {
    return STRUCTURE_PANEL.memory.traceDialogueRecall;
  }
  if (normalized.startsWith(DIALOGUE_MATCHED_PREFIX)) {
    const snippet = normalized.slice(DIALOGUE_MATCHED_PREFIX.length).trim();
    return snippet
      ? STRUCTURE_PANEL.memory.traceDialogueMatched(snippet)
      : STRUCTURE_PANEL.memory.traceDialogueRecall;
  }
  return normalized;
}

const KNOWN_MEMORY_TAG_CODES = new Set(displayCodes("memory_tag"));
const ASCII_MACHINE_TAG = /^[A-Za-z0-9_.:-]+$/;

/** 记忆标签的作者可见化：内部引用与未知机器码隐藏，已登记语义码走 SSOT，作者中文标签保留原文。 */
export function memoryTagLabel(tag: string): string | null {
  const trimmed = nonEmpty(tag);
  if (!trimmed) return null;
  const normalized = trimmed.replace(/^candidate_set:candidate_set:/, "candidate_set:");
  if (INTERNAL_REF_TAG_PREFIX.test(normalized)) {
    return null;
  }
  if (KNOWN_MEMORY_TAG_CODES.has(normalized)) {
    return displayName("memory_tag", normalized);
  }
  if (ASCII_MACHINE_TAG.test(normalized)) {
    return null;
  }
  return normalized;
}

export function visibleMemoryTags(tags: string[] | null | undefined): string[] {
  if (!Array.isArray(tags)) return [];
  return tags
    .map((tag) => memoryTagLabel(tag))
    .filter((label): label is string => label !== null && label.trim().length > 0);
}

/** ISO 时间 → 本地可读时间 YYYY-MM-DD HH:mm（作者可见面不展示原始 ISO 串）。 */
export function formatMemoryTime(value: string | null | undefined): string | null {
  const normalized = nonEmpty(value);
  if (!normalized) return null;
  const date = new Date(normalized);
  if (Number.isNaN(date.getTime())) return null;
  const pad = (n: number) => String(n).padStart(2, "0");
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}:${pad(date.getMinutes())}`;
}

export function isTerminalMemory(status: string | null | undefined): boolean {
  return typeof status === "string" && TERMINAL_STATUSES.has(status);
}

export function memoryStatusTone(status: string | null | undefined): MemoryStatusTone {
  switch (status) {
    case "CONFIRMED":
      return "confirmed";
    case "STABILIZED":
      return "stabilized";
    case "CONFLICTED":
      return "conflicted";
    case "DEPRECATED":
    case "ARCHIVED":
    case "SUPERSEDED":
      return "terminal";
    case "DRAFT":
    default:
      return "draft";
  }
}

export function isMemoryRecalled(
  memory: Pick<MemoryItemData, "status" | "recallable">,
): boolean {
  return memory.recallable !== false && !isTerminalMemory(memory.status);
}

export function memoryRecallLabel(
  memory: Pick<MemoryItemData, "status" | "recallable">,
): string {
  return isMemoryRecalled(memory)
    ? STRUCTURE_PANEL.detailValues.recallable
    : STRUCTURE_PANEL.detailValues.notRecallable;
}

export function archiveDetailTitle(detail: ArchiveDetailItem): string {
  if (detail.kind === "character") return detail.item.name;
  return detail.item.content;
}

export function archiveDetailSummary(detail: ArchiveDetailItem): string | null {
  if (detail.kind === "character") return nonEmpty(detail.item.summary);
  const summary = nonEmpty(detail.item.summary);
  return summary && summary !== detail.item.content ? summary : null;
}

export function archiveDetailRows(detail: ArchiveDetailItem): ArchiveDetailRow[] {
  const rows: ArchiveDetailRow[] = [];

  if (detail.kind === "character") {
    pushRow(
      rows,
      STRUCTURE_PANEL.detailRows.narrativeRole,
      detail.item.narrative_role ? displayName("narrative_role", detail.item.narrative_role) : null,
    );
    pushRow(rows, STRUCTURE_PANEL.detailRows.role, nonEmpty(detail.item.role));
    pushRow(
      rows,
      STRUCTURE_PANEL.detailRows.aliases,
      detail.item.aliases.length > 0 ? detail.item.aliases.join("、") : null,
    );
    pushRow(rows, STRUCTURE_PANEL.detailRows.state, STRUCTURE_PANEL.detailValues.adopted);
    pushRow(rows, STRUCTURE_PANEL.detailRows.updatedAt, formatMemoryTime(detail.item.updated_at));
    return rows;
  }

  pushRow(
    rows,
    STRUCTURE_PANEL.detailRows.state,
    detail.item.status ? memoryStatusLabel(detail.item.status) : null,
  );
  pushRow(rows, STRUCTURE_PANEL.detailRows.type, memoryTypeLabel(detail.item.type));
  pushRow(
    rows,
    STRUCTURE_PANEL.detailRows.scope,
    detail.item.scope ? memoryScopeLabel(detail.item.scope) : null,
  );
  pushRow(
    rows,
    STRUCTURE_PANEL.detailRows.source,
    detail.item.source_type ? memorySourceLabel(detail.item.source_type) : null,
  );
  pushRow(rows, STRUCTURE_PANEL.detailRows.recall, memoryRecallLabel(detail.item));
  pushRow(rows, STRUCTURE_PANEL.detailRows.weight, formatNumber(detail.item.weight));
  pushRow(rows, STRUCTURE_PANEL.detailRows.confidence, formatNumber(detail.item.confidence));
  pushRow(
    rows,
    STRUCTURE_PANEL.detailRows.referenceCount,
    String(detail.item.reference_count ?? 0),
  );
  pushRow(rows, STRUCTURE_PANEL.detailRows.version, String(detail.item.version ?? 1));
  const cleanTags = visibleMemoryTags(detail.item.tags);
  pushRow(rows, STRUCTURE_PANEL.detailRows.tags, cleanTags.length > 0 ? cleanTags.join("、") : null);
  pushRow(
    rows,
    STRUCTURE_PANEL.detailRows.protection,
    detail.item.locked ? STRUCTURE_PANEL.detailValues.locked : null,
  );
  pushRow(rows, STRUCTURE_PANEL.detailRows.createdAt, formatMemoryTime(detail.item.created_at));
  pushRow(rows, STRUCTURE_PANEL.detailRows.updatedAt, formatMemoryTime(detail.item.updated_at));
  pushRow(
    rows,
    STRUCTURE_PANEL.detailRows.lastReferencedAt,
    formatMemoryTime(detail.item.last_referenced_at),
  );

  return rows;
}
