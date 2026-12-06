// Design: docs/design/ui/42-card-system.md §3
// Prototype: novel-studio.pen → 42§4-adoption-card-states (PZAVY)
import { useState } from "react";
import { Check, Loader2, Pencil, X } from "lucide-react";
import type { ArtifactAdoptionEntry, UiCard } from "../lib/schemas";
import type { WireTurnResult } from "../lib/turnResultWire";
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
};

export interface AdoptionCardCallbacks {
  pendingActionKey?: string | null;
  readOnly?: boolean;
  onAccept?: (turnId: string, artifact: ArtifactAdoptionEntry) => void;
  onEditThenAccept?: (turnId: string, artifact: ArtifactAdoptionEntry, editedContent: string) => void;
  onDiscard?: (turnId: string, artifact: ArtifactAdoptionEntry) => void;
}

export function TurnAdoptionCards({
  turnResult,
  pendingActionKey = null,
  readOnly = false,
  onAccept,
  onEditThenAccept,
  onDiscard,
}: {
  turnResult: WireTurnResult;
} & AdoptionCardCallbacks) {
  const pending = (turnResult.adoption_state?.pending ?? []) as ArtifactAdoptionEntry[];
  const resolved = (turnResult.adoption_state?.resolved ?? []) as ArtifactAdoptionEntry[];
  const allEntries = [...pending, ...resolved];

  if (allEntries.length === 0) return null;

  return (
    <div className={styles.cardsStack}>
      {allEntries.map((entry) => (
        <AdoptionCard
          key={entry.artifact_id}
          turnId={turnResult.turn_id}
          entry={entry}
          busy={pendingActionKey === entry.artifact_id}
          readOnly={readOnly}
          onAccept={onAccept}
          onEditThenAccept={onEditThenAccept}
          onDiscard={onDiscard}
        />
      ))}
    </div>
  );
}

function extractEditableBody(entry: ArtifactAdoptionEntry): string {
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
  return JSON.stringify(payload, null, 2);
}

function AdoptionCard({
  turnId,
  entry,
  busy,
  readOnly,
  onAccept,
  onEditThenAccept,
  onDiscard,
}: {
  turnId: string;
  entry: ArtifactAdoptionEntry;
  busy: boolean;
  readOnly: boolean;
  onAccept?: (turnId: string, artifact: ArtifactAdoptionEntry) => void;
  onEditThenAccept?: (turnId: string, artifact: ArtifactAdoptionEntry, editedContent: string) => void;
  onDiscard?: (turnId: string, artifact: ArtifactAdoptionEntry) => void;
}) {
  const initialBody = extractEditableBody(entry);
  const [editing, setEditing] = useState(false);
  const [draftText, setDraftText] = useState(initialBody);
  const isPending = entry.adoption_status === "TENTATIVE";
  const typeLabel = TYPE_LABELS[entry.artifact_type] ?? "创作候选";
  const statusLabel = STATUS_LABELS[entry.adoption_status] ?? entry.adoption_status;

  return (
    <div className={`${styles.card} ${styles.resultCard}`}>
      <div className={styles.header}>
        <div className={styles.title}>{entry.title || typeLabel}</div>
        <span className={styles.adoptionDecisionStatus}>{statusLabel}</span>
      </div>

      {editing ? (
        <div className={styles.body}>
          <textarea
            className={styles.editTextarea}
            value={draftText}
            onChange={(e) => setDraftText(e.target.value)}
            rows={8}
            aria-label="编辑候选内容"
          />
          <div className={styles.actions}>
            <button
              type="button"
              className={styles.btnPrimary}
              disabled={busy || draftText.trim() === ""}
              onClick={() => {
                onEditThenAccept?.(turnId, entry, draftText);
                setEditing(false);
              }}
            >
              {busy ? <Loader2 size={14} className={styles.spinner} /> : <Check size={14} />}
              保存修改并采纳
            </button>
            <button
              type="button"
              className={styles.btnSecondary}
              disabled={busy}
              onClick={() => {
                setDraftText(initialBody);
                setEditing(false);
              }}
            >
              取消编辑
            </button>
          </div>
        </div>
      ) : (
        <>
          <div className={styles.body}>
            <MarkdownText text={initialBody} />
          </div>
          {isPending && !readOnly && (
            <div className={styles.actions}>
              <button
                type="button"
                className={styles.btnPrimary}
                disabled={busy}
                onClick={() => onAccept?.(turnId, entry)}
              >
                {busy ? <Loader2 size={14} className={styles.spinner} /> : <Check size={14} />}
                采纳
              </button>
              <button
                type="button"
                className={styles.btnSecondary}
                disabled={busy}
                onClick={() => {
                  setDraftText(initialBody);
                  setEditing(true);
                }}
              >
                <Pencil size={14} />
                修改后采纳
              </button>
              <button
                type="button"
                className={styles.btnGhost}
                disabled={busy}
                onClick={() => onDiscard?.(turnId, entry)}
              >
                <X size={14} />
                舍弃
              </button>
            </div>
          )}
        </>
      )}
    </div>
  );
}
