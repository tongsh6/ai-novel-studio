// Design: docs/design/ui/42-card-system.md §4、§4.4 及实际材料依据, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
import type { Channel } from "phoenix";
import type { AdoptionInboxEntry } from "../../lib/schemas";
import {
  candidateDecision,
  changeLabel,
  characterFieldValue,
  originalText,
} from "../../lib/candidateDecision";
import { MATERIALS, ARCHIVE, WORKBENCH, profileValue } from "../../lib/copy";
import { Badge, Button, type BadgeTone } from "../ui";
import { draftExcerpt, label } from "../../lib/manuscript";
import { MarkdownText } from "./MarkdownText";
import { CandidateMaterialDisclosure } from "./CandidateMaterialDisclosure";
import styles from "./AdoptionCards.module.css";

export interface AdoptionCardCallbacks {
  onReview?: (entry: AdoptionInboxEntry) => void;
  draftSources?: ReadonlyMap<string, AdoptionInboxEntry>;
  channel?: Channel | null;
  workId?: string | null;
  compact?: boolean;
  disabled?: boolean;
}

// Both discussion timeline and archive drawer consume the same authoritative candidate projection.
export function AdoptionCards({
  entries,
  ...props
}: { entries: AdoptionInboxEntry[] } & AdoptionCardCallbacks) {
  if (entries.length === 0) return null;
  return (
    <div className={styles.cardsStack}>
      {entries.map((entry) =>
        props.onReview && !props.compact ? (
          <DeliveryRecord key={entry.artifact_id} entry={entry} {...props} />
        ) : (
          <AdoptionCard key={entry.artifact_id} entry={entry} {...props} />
        ),
      )}
    </div>
  );
}

function DeliveryRecord({
  entry,
  draftSources,
  onReview,
  disabled,
}: { entry: AdoptionInboxEntry } & AdoptionCardCallbacks) {
  const name = label(entry);
  const excerpt = draftExcerpt(entry, draftSources);
  return (
    <div className={styles.record}>
      <div className={styles.recordText}>
        <span>
          {name} · {candidateDecision(entry, false).header.statusLabel}
        </span>
        {entry.artifact_type === "prose_fragment" && (
          <DraftOrigin entry={entry} sources={draftSources} compact />
        )}
        {excerpt && (
          <span className={styles.decisionExcerpt}>{MATERIALS.originalExcerpt(excerpt)}</span>
        )}
      </div>
      <Button
        size="sm"
        variant="ghost"
        disabled={disabled}
        aria-label={
          entry.artifact_type === "prose_fragment" && entry.draft_number
            ? MATERIALS.openOriginal([name, excerpt].filter(Boolean).join(" · "))
            : undefined
        }
        onClick={() => onReview?.(entry)}
      >
        {MATERIALS.original}
      </Button>
    </div>
  );
}

function badgeTone(tone: "tentative" | "accepted" | "muted"): BadgeTone {
  return tone === "muted" ? "neutral" : tone;
}

function DraftOrigin({
  entry,
  sources,
  compact = false,
}: {
  entry: AdoptionInboxEntry;
  sources?: ReadonlyMap<string, AdoptionInboxEntry>;
  compact?: boolean;
}) {
  const origin = entry.revision_source ?? entry.discussion_source ?? entry.comparison_source;
  if (!origin) return null;
  const previous = sources?.get(origin.artifact_ref);
  const sourceLabel = entry.revision_source
    ? WORKBENCH.adoptionRevisionSource(
        previous?.artifact_type === "prose_fragment"
          ? label(previous, false, sources)
          : origin.title,
        origin.source_delivered_at,
      )
    : entry.discussion_source
      ? WORKBENCH.discussionSource(origin.title || WORKBENCH.adoptionDefaultType)
      : WORKBENCH.comparisonSource(origin.title || WORKBENCH.adoptionDefaultType);
  if (!previous || compact) return <div className={styles.effect}>{sourceLabel}</div>;
  const text = originalText(previous);
  return (
    <details className={styles.draftOrigin}>
      <summary>
        {sourceLabel}
        <span className={styles.decisionExcerpt}>{ARCHIVE.decisionExcerpt(text)}</span>
      </summary>
      <div className={styles.originalText}>{text}</div>
    </details>
  );
}

function AdoptionCard({
  entry,
  onReview,
  draftSources,
  compact = false,
  channel,
  workId,
}: { entry: AdoptionInboxEntry } & AdoptionCardCallbacks) {
  const {
    header: { statusLabel, typeLabel, tone },
    fulfillment,
    notice,
    proseNotice,
    executionUnavailable,
    structurePreview,
    settingEffect,
    characterFields,
    characterBefore,
    characterEffect,
    replacement,
    body,
    items,
    formatting,
    isProse,
    materials,
    isProfile,
    hasReservation,
    replaced,
    preview,
  } = candidateDecision(entry, false);

  return (
    <div className={styles.card} data-tone={tone}>
      <div className={styles.header}>
        <div className={styles.titleRow}>
          <span className={styles.title}>
            {isProse && entry.draft_number ? label(entry, false) : entry.title || typeLabel}
          </span>
          {entry.title && entry.title !== typeLabel && (
            <span className={styles.typeTag}>{typeLabel}</span>
          )}
        </div>
        <Badge tone={badgeTone(tone)}>{statusLabel}</Badge>
      </div>
      <div className={styles.effect}>
        <time dateTime={entry.source_delivered_at}>
          {WORKBENCH.adoptionDeliveredAt(entry.source_delivered_at)}
        </time>
      </div>
      {fulfillment && <div className={styles.effect}>{fulfillment}</div>}
      {onReview && entry.draft_number && (
        <Button size="sm" variant="ghost" onClick={() => onReview(entry)}>
          {MATERIALS.original}
        </Button>
      )}
      <DraftOrigin entry={entry} sources={draftSources} />
      {proseNotice && <div className={styles.effect}>{proseNotice}</div>}
      {hasReservation && <div className={styles.effect}>{WORKBENCH.adoptionSharedStructure}</div>}
      {notice && <div className={styles.effect}>{notice}</div>}
      {isProse && structurePreview && (
        <div className={styles.body}>
          <div className={styles.revisionLabel}>{WORKBENCH.adoptionStructureChange}</div>
          <MarkdownText text={structurePreview} />
        </div>
      )}
      {settingEffect && <div className={styles.effect}>{settingEffect}</div>}
      {materials && (
        <CandidateMaterialDisclosure material={materials} channel={channel} workId={workId} />
      )}
      {replacement && (
        <div className={styles.body}>
          {!executionUnavailable && (
            <div className={styles.effect}>
              {replaced ? WORKBENCH.settingReplaced : WORKBENCH.settingReplacementEffect}
            </div>
          )}
          <div className={styles.revisionLabel}>
            {WORKBENCH.settingReplacementBefore(replacement.version)}
          </div>
          <div className={styles.proseText}>{replacement.before}</div>
          <div className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionAfter}</div>
        </div>
      )}
      {characterFields && (
        <div className={styles.body}>
          {!executionUnavailable && !fulfillment && (
            <div className={styles.effect}>{characterEffect}</div>
          )}
          {WORKBENCH.characterProfileFields.map(([key, label]) => {
            if (!(key in characterFields)) return null;
            return (
              <div key={key} className={styles.revisionItem}>
                <div className={styles.revisionLabel}>{label}</div>
                {characterBefore && (
                  <>
                    <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionBefore}</span>
                    <div className={styles.proseText}>
                      {characterFieldValue(key, characterBefore[key])}
                    </div>
                    <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionAfter}</span>
                  </>
                )}
                <div className={styles.proseText}>
                  {characterFieldValue(key, characterFields[key])}
                </div>
              </div>
            );
          })}
        </div>
      )}
      {!characterFields && (
        <div className={styles.body}>
          {isProfile ? (
            WORKBENCH.workProfileFields.map(([key, label]) => {
              const value = profileValue(key, entry.payload?.[key]);
              return (
                value && (
                  <div className={styles.revisionItem} key={key}>
                    <span className={styles.revisionLabel}>{label}</span>
                    <div className={styles.proseText}>{value}</div>
                  </div>
                )
              );
            })
          ) : items ? (
            items.map((item, index) => (
              <div key={item.item_id} className={styles.revisionItem}>
                <span className={styles.revisionLabel}>{changeLabel(item, index).caption}</span>
                <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionBefore}</span>
                <div className={styles.proseText}>{item.before}</div>
                <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionAfter}</span>
                <div className={styles.proseText}>{item.body}</div>
              </div>
            ))
          ) : isProse || replacement ? (
            <>
              {formatting && (
                <div className={styles.revisionLabel}>{WORKBENCH.adoptionFormattingPreview}</div>
              )}
              <div className={styles.proseText}>{body}</div>
            </>
          ) : (
            <MarkdownText text={preview(compact)} />
          )}
        </div>
      )}
    </div>
  );
}
