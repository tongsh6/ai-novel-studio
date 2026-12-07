// Design: docs/design/ui/42-card-system.md §3 and 07 §2.6.
import { useState } from "react";
import { Check, Loader2, Pencil, X } from "lucide-react";
import type { AdoptionAction, AdoptionInboxEntry, UiCard } from "../lib/schemas";
import { MarkdownText } from "./MarkdownText";
import styles from "./UICards.module.css";

export type UICardData = UiCard;

const TYPE_LABELS: Record<string, string> = {
  prose_fragment: "正文候选",
  outline: "大纲规划候选",
  chapter_plan: "章节计划候选",
  character_seed: "人物档案候选",
  world_setting: "世界观与设定候选",
  work_profile: "作品概况候选",
};

const STATUS_LABELS: Record<string, string> = {
  TENTATIVE: "待采纳",
  ACCEPTED: "已采纳",
  EDITED_ACCEPTED: "修改后已采纳",
  DISCARDED: "已舍弃",
  SUPERSEDED: "已替代",
  INVALIDATED: "已失效",
  ARCHIVED: "已归档",
};

const WORK_PROFILE_FIELDS: Array<[string, string]> = [
  ["genre", "题材"],
  ["core_selling_point", "核心卖点"],
  ["premise", "前提"],
  ["theme", "主题"],
  ["main_goal", "主线目标"],
  ["target_reader", "目标读者"],
  ["tone_preference", "基调"],
];

interface AdoptionCardCallbacks {
  pendingActionKey?: string | null;
  readOnly?: boolean;
  compact?: boolean;
  onAction?: (action: AdoptionAction, editedContent?: string) => void;
}

// Both discussion and archive consume the same current candidate projection.
export function AdoptionCards({
  entries,
  pendingActionKey = null,
  ...props
}: {
  entries: AdoptionInboxEntry[];
} & AdoptionCardCallbacks) {
  if (entries.length === 0) return null;
  return (
    <div className={styles.cardsStack}>
      {entries.map((entry) => (
        <AdoptionCard
          key={entry.artifact_id}
          entry={entry}
          busy={pendingActionKey === entry.artifact_id}
          actionInProgress={pendingActionKey !== null}
          {...props}
        />
      ))}
    </div>
  );
}

function candidateBody(entry: AdoptionInboxEntry): string {
  if (entry.adoption_status === "EDITED_ACCEPTED" && entry.edited_content !== undefined)
    return entry.edited_content;
  const payload = entry.payload ?? {};
  if (typeof payload.body === "string") return payload.body;
  if (typeof payload.content === "string") return payload.content;
  if (typeof payload.summary === "string") return payload.summary;
  if (Array.isArray(payload.chapters)) {
    return payload.chapters
      .map((ch: Record<string, unknown>, idx: number) => {
        const seq = typeof ch.seq === "number" ? ch.seq : idx + 1;
        const title = typeof ch.title === "string" ? ch.title : `第${seq}章`;
        const summary = typeof ch.summary === "string" && ch.summary ? `：${ch.summary}` : "";
        return `第${seq}章 ${title}${summary}`;
      })
      .join("\n");
  }
  if (entry.artifact_type === "work_profile") {
    const lines = WORK_PROFILE_FIELDS.flatMap(([key, label]) => {
      const value: unknown = payload[key];
      return typeof value === "string" && value.trim() !== ""
        ? [`**${label}**：${value.trim()}`]
        : [];
    });
    if (lines.length > 0) return lines.join("\n\n");
  }
  return Object.values(payload)
    .filter((value): value is string => typeof value === "string")
    .join("\n");
}

function statusTone(status: string): "tentative" | "accepted" | "muted" {
  if (status === "TENTATIVE") return "tentative";
  if (status === "ACCEPTED" || status === "EDITED_ACCEPTED") return "accepted";
  return "muted";
}

function AdoptionCard({
  entry,
  busy,
  actionInProgress,
  readOnly = false,
  compact = false,
  onAction,
}: {
  entry: AdoptionInboxEntry;
  busy: boolean;
  actionInProgress: boolean;
} & AdoptionCardCallbacks) {
  const body = candidateBody(entry);
  const [editing, setEditing] = useState(false);
  const [draftText, setDraftText] = useState(body);
  const actions = !readOnly && onAction ? entry.available_actions : [];
  const accept = actions.find((action) => action.action_type === "accept");
  const edit = actions.find((action) => action.action_type === "edit_then_accept");
  const discard = actions.find((action) => action.action_type === "discard");
  const typeLabel = TYPE_LABELS[entry.artifact_type] ?? "创作候选";
  const statusLabel = STATUS_LABELS[entry.adoption_status] ?? "创作候选";
  const tone = statusTone(entry.adoption_status);

  return (
    <div className={styles.card} data-tone={tone}>
      <div className={styles.header}>
        <div className={styles.titleRow}>
          <span className={styles.title}>{entry.title || typeLabel}</span>
          {entry.title && entry.title !== typeLabel && (
            <span className={styles.typeTag}>{typeLabel}</span>
          )}
        </div>
        <span className={styles.adoptionDecisionStatus} data-tone={tone}>
          {statusLabel}
        </span>
      </div>
      {editing && edit ? (
        <div className={styles.body}>
          <textarea
            className={styles.editTextarea}
            value={draftText}
            onChange={(e) => setDraftText(e.target.value)}
            rows={8}
            aria-label="编辑候选内容"
          />
          <div className={styles.editActions}>
            <button
              type="button"
              className={styles.btnSecondary}
              disabled={actionInProgress}
              onClick={() => {
                setDraftText(body);
                setEditing(false);
              }}
            >
              取消编辑
            </button>
            <button
              type="button"
              className={styles.btnPrimary}
              disabled={actionInProgress || draftText.trim() === ""}
              onClick={() => onAction?.(edit, draftText)}
            >
              {busy ? <Loader2 size={14} className={styles.spinner} /> : <Check size={14} />}
              保存修改并采纳
            </button>
          </div>
        </div>
      ) : (
        <>
          <div className={styles.body}>
            <MarkdownText text={compact && body.length > 180 ? body.slice(0, 180) + "…" : body} />
          </div>
          {(accept || edit || discard) && (
            <div className={styles.actions}>
              {accept && (
                <button
                  type="button"
                  className={styles.btnPrimary}
                  disabled={actionInProgress}
                  onClick={() => onAction?.(accept)}
                >
                  {busy ? <Loader2 size={14} className={styles.spinner} /> : <Check size={14} />}{" "}
                  采纳
                </button>
              )}
              {edit && (
                <button
                  type="button"
                  className={styles.btnSecondary}
                  disabled={actionInProgress}
                  onClick={() => {
                    setDraftText(body);
                    setEditing(true);
                  }}
                >
                  <Pencil size={14} /> 修改后采纳
                </button>
              )}
              {discard && (
                <button
                  type="button"
                  className={styles.btnGhost}
                  disabled={actionInProgress}
                  onClick={() => onAction?.(discard)}
                >
                  <X size={14} /> 舍弃
                </button>
              )}
            </div>
          )}
        </>
      )}
    </div>
  );
}
