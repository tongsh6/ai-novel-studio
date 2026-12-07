// Design: docs/design/ui/42-card-system.md §3, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 42§4-adoption-card-states (PZAVY)
import { useState } from "react";
import { Check, Pencil, X } from "lucide-react";
import type { AdoptionAction, AdoptionInboxEntry } from "../../lib/schemas";
import { WORKBENCH } from "../../lib/copy";
import { Badge, Button, Textarea, type BadgeTone } from "../ui";
import { MarkdownText } from "./MarkdownText";
import styles from "./AdoptionCards.module.css";

interface AdoptionCardCallbacks {
  pendingActionKey?: string | null;
  readOnly?: boolean;
  compact?: boolean;
  onAction?: (action: AdoptionAction, editedContent?: string) => void;
}

// Both discussion timeline and archive drawer consume the same authoritative candidate projection.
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
    const lines = WORKBENCH.workProfileFields.flatMap(([key, label]) => {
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

function cardTone(status: string): "tentative" | "accepted" | "muted" {
  if (status === "TENTATIVE") return "tentative";
  if (status === "ACCEPTED" || status === "EDITED_ACCEPTED") return "accepted";
  return "muted";
}

function badgeTone(tone: "tentative" | "accepted" | "muted"): BadgeTone {
  return tone === "muted" ? "neutral" : tone;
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
  const typeLabel =
    WORKBENCH.adoptionTypeLabels[entry.artifact_type] ?? WORKBENCH.adoptionDefaultType;
  const statusLabel =
    WORKBENCH.adoptionStatusLabels[entry.adoption_status] ?? WORKBENCH.adoptionDefaultType;
  const tone = cardTone(entry.adoption_status);

  return (
    <div className={styles.card} data-tone={tone}>
      <div className={styles.header}>
        <div className={styles.titleRow}>
          <span className={styles.title}>{entry.title || typeLabel}</span>
          {entry.title && entry.title !== typeLabel && (
            <span className={styles.typeTag}>{typeLabel}</span>
          )}
        </div>
        <Badge tone={badgeTone(tone)}>{statusLabel}</Badge>
      </div>
      {editing && edit ? (
        <div className={styles.body}>
          <Textarea
            value={draftText}
            onChange={(event) => setDraftText(event.target.value)}
            rows={8}
            aria-label={WORKBENCH.adoptionEditAriaLabel}
          />
          <div className={styles.editActions}>
            <Button
              variant="secondary"
              size="sm"
              disabled={actionInProgress}
              onClick={() => {
                setDraftText(body);
                setEditing(false);
              }}
            >
              {WORKBENCH.adoptionCancelEdit}
            </Button>
            <Button
              variant="accent"
              size="sm"
              loading={busy}
              disabled={actionInProgress || draftText.trim() === ""}
              leadingIcon={<Check size={14} aria-hidden="true" />}
              onClick={() => onAction?.(edit, draftText)}
            >
              {WORKBENCH.adoptionSaveAndAccept}
            </Button>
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
                <Button
                  variant="accent"
                  size="sm"
                  loading={busy}
                  disabled={actionInProgress}
                  leadingIcon={<Check size={14} aria-hidden="true" />}
                  onClick={() => onAction?.(accept)}
                >
                  {WORKBENCH.adoptionAccept}
                </Button>
              )}
              {edit && (
                <Button
                  variant="secondary"
                  size="sm"
                  disabled={actionInProgress}
                  leadingIcon={<Pencil size={14} aria-hidden="true" />}
                  onClick={() => {
                    setDraftText(body);
                    setEditing(true);
                  }}
                >
                  {WORKBENCH.adoptionEditThenAccept}
                </Button>
              )}
              {discard && (
                <Button
                  variant="ghost"
                  size="sm"
                  disabled={actionInProgress}
                  leadingIcon={<X size={14} aria-hidden="true" />}
                  onClick={() => onAction?.(discard)}
                >
                  {WORKBENCH.adoptionDiscard}
                </Button>
              )}
            </div>
          )}
        </>
      )}
    </div>
  );
}
