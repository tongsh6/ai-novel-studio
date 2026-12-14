// Design: docs/design/ui/42-card-system.md §4、§4.4 及实际材料依据, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 42§4-adoption-card-states (PZAVY)
import type { Channel } from "phoenix";
import { Check, Pencil, X } from "lucide-react";
import type { AdoptionAction, AdoptionEdit, AdoptionInboxEntry } from "../../lib/schemas";
import { candidateDecision, changeLabel, characterFieldValue, originalText, CHARACTER_BIOGRAPHY } from "../../lib/candidateDecision";
import { DRAFT_REVIEW, ARCHIVE, WORKBENCH, profileValue } from "../../lib/copy";
import { Badge, Button, type BadgeTone } from "../ui";
import { MarkdownText } from "./MarkdownText";
import { AdoptionEditor } from "./AdoptionEditor";
import { CandidateMaterialDisclosure } from "./CandidateMaterialDisclosure";
import styles from "./AdoptionCards.module.css";

export interface CandidateEditing {
  draftFor: (id: string) => AdoptionEdit | undefined;
  change: (id: string, draft: AdoptionEdit | null) => void;
  discussionBlock: string | null;
}

export interface AdoptionCardCallbacks {
  onReview?:(entry:AdoptionInboxEntry)=>void;
  draftSources?: ReadonlyMap<string, AdoptionInboxEntry>;
  editing?: CandidateEditing;
  channel?: Channel | null;
  workId?: string | null;

  pendingActionKey?: string | null;
  readOnly?: boolean;
  compact?: boolean;
  onAction?: (action: AdoptionAction, editedContent?: AdoptionEdit) => void;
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
      {entries.map((entry) => entry.draft_number && props.onReview ? (
        <div className={styles.record} key={entry.artifact_id}>
          <span>{entry.title} · {DRAFT_REVIEW.version(entry.draft_number)} · {candidateDecision(entry,false).header.statusLabel}</span>
          <Button size="sm" variant="ghost" onClick={()=>props.onReview?.(entry)}>{DRAFT_REVIEW.original}</Button>
        </div>
      ) : (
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

function badgeTone(tone: "tentative" | "accepted" | "muted"): BadgeTone {
  return tone === "muted" ? "neutral" : tone;
}

function DraftOrigin({ entry, sources }: {
  entry: AdoptionInboxEntry;
  sources?: ReadonlyMap<string, AdoptionInboxEntry>;
}) {
  const origin = entry.revision_source ?? entry.discussion_source ?? entry.comparison_source;
  if (!origin) return null;
  const previous = sources?.get(origin.artifact_ref);
  const label = entry.revision_source
    ? WORKBENCH.adoptionRevisionSource(origin.title, origin.source_delivered_at)
    : entry.discussion_source
      ? WORKBENCH.discussionSource(origin.title || WORKBENCH.adoptionDefaultType)
      : WORKBENCH.comparisonSource(origin.title || WORKBENCH.adoptionDefaultType);
  if (!previous) return <div className={styles.effect}>{label}</div>;
  const text = originalText(previous);
  return (
    <details className={styles.draftOrigin}>
      <summary>{label}<span className={styles.decisionExcerpt}>{ARCHIVE.decisionExcerpt(text)}</span></summary>
      <div className={styles.originalText}>{text}</div>
    </details>
  );
}

function AdoptionCard({
  entry,
  editing,
  draftSources,
  busy,
  actionInProgress,
  readOnly = false,
  compact = false,
  onAction,
  channel,
  workId,
}: {
  entry: AdoptionInboxEntry;
  busy: boolean;
  actionInProgress: boolean;
} & AdoptionCardCallbacks) {
  const {
    header: { statusLabel, typeLabel, tone, closed, deferred }, fulfillment,
    actions: { accept, edit, discard, discuss, discussEdit, attention, comparison, closureActions, deferredAction, joining },
    staleCharacter, staleSetting, pending, notice, proseNotice,
    executionUnavailable, structurePreview, settingEffect, characterFields, characterBefore, characterEffect,
    replacement, body, items, formatting, isProse, materials, editValue,
    isProfile, hasReservation, replaced, preview,
  } = candidateDecision(entry, !readOnly && Boolean(onAction));
  const draft = editing?.draftFor(entry.artifact_id) ?? null;
  const setDraft = (value: AdoptionEdit | null) => editing?.change(entry.artifact_id, value);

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
      <div className={styles.effect}>
        <time dateTime={entry.source_delivered_at}>
          {WORKBENCH.adoptionDeliveredAt(entry.source_delivered_at)}
        </time>
      </div>
      {fulfillment && <div className={styles.effect}>{fulfillment}</div>}
      {deferred && <div className={styles.effect}>{WORKBENCH.adoptionDeferredEffect}</div>}
      <DraftOrigin entry={entry} sources={draftSources} />
      {comparison && draft === null && (
        <div className={styles.actions}>
          <Button variant="secondary" size="sm" disabled={actionInProgress} onClick={() => onAction?.(comparison)}>
            {joining ? WORKBENCH.joinRevision : WORKBENCH.separateRevision}
          </Button>
        </div>
      )}
      {closed && entry.author_attention?.solution && (
        <div className={styles.effect}>{WORKBENCH.adoptionClosedEffect(entry.author_attention.solution.title,
          entry.author_attention.solution.source_delivered_at)}</div>
      )}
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
      {materials && <CandidateMaterialDisclosure material={materials} channel={channel} workId={workId} />}
      {replacement && (
        <div className={styles.body}>
          {!executionUnavailable && (
            <div className={styles.effect}>
              {replaced
                ? WORKBENCH.settingReplaced : WORKBENCH.settingReplacementEffect}
            </div>
          )}
          <div className={styles.revisionLabel}>
            {staleSetting ? WORKBENCH.settingAtProposal(replacement.version)
              : WORKBENCH.settingReplacementBefore(replacement.version)}
          </div>
          <div className={styles.proseText}>{replacement.before}</div>
          <div className={styles.revisionLabel}>
            {staleSetting ? WORKBENCH.settingProposedText : WORKBENCH.adoptionRevisionAfter}
          </div>
        </div>
      )}
      {characterFields && (
        <div className={styles.body}>
          {!executionUnavailable && !fulfillment && (
            <div className={styles.effect}>
              {characterEffect}
            </div>
          )}
          {WORKBENCH.characterProfileFields.map(([key, label]) => {
            if (!(key in characterFields)) return null;
            return (
              <div key={key} className={styles.revisionItem}>
                <div className={styles.revisionLabel}>{label}</div>
                {characterBefore && (
                  <>
                    <span className={styles.revisionLabel}>
                      {staleCharacter ? WORKBENCH.characterAtProposal : WORKBENCH.adoptionRevisionBefore}
                    </span>
                    <div className={styles.proseText}>
                      {characterFieldValue(key, characterBefore[key])}
                    </div>
                    <span className={styles.revisionLabel}>
                      {staleCharacter ? WORKBENCH.characterOriginalWords : WORKBENCH.adoptionRevisionAfter}
                    </span>
                  </>
                )}
                {!(draft !== null && edit && key === CHARACTER_BIOGRAPHY) && (
                  <div className={styles.proseText}>
                    {characterFieldValue(key, characterFields[key])}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}
      {draft !== null && pending ? (
        <AdoptionEditor
          draft={draft}
          items={items}
          onChange={setDraft}
          onSave={edit && !discussEdit ? () => onAction?.(edit, draft) : undefined}
          onDiscuss={discussEdit ? () => onAction?.(discussEdit, draft) : undefined}
          discussionBlock={editing?.discussionBlock}
          actionInProgress={actionInProgress}
          busy={busy}
        />
      ) : (
        <>
          {!characterFields && (
            <div className={styles.body}>
              {isProfile ? (
                WORKBENCH.workProfileFields.map(([key, label]) => {
                  const value = profileValue(key, entry.payload?.[key]);
                  return value && (
                    <div className={styles.revisionItem} key={key}>
                      <span className={styles.revisionLabel}>{label}</span>
                      <div className={styles.proseText}>{value}</div>
                    </div>
                  );
                })
              ) : items ? (
                items.map((item, index) => (
                  <div key={item.item_id} className={styles.revisionItem}>
                    <span className={styles.revisionLabel}>
                      {changeLabel(item, index).caption}
                    </span>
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
                <MarkdownText
                  text={preview(compact)}
                />
              )}
            </div>
          )}
          {discuss && editing?.discussionBlock && <div className={styles.effect}>{editing.discussionBlock}</div>}
          {(accept || edit || discard || discuss || attention || closureActions.length > 0) && (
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
                  onClick={() => setDraft(editValue())}
                >
                  {discussEdit ? WORKBENCH.adoptionEditBeforeDiscussion : WORKBENCH.adoptionEditThenAccept}
                </Button>
              )}
              {discuss && (
                <Button
                  variant="accent"
                  size="sm"
                  loading={busy}
                  disabled={actionInProgress || Boolean(editing?.discussionBlock)}
                  onClick={() => onAction?.(discuss)}
                >
                  {WORKBENCH.adoptionDiscussCandidate}
                </Button>
              )}
              {attention && (
                <Button
                  variant="secondary"
                  size="sm"
                  disabled={actionInProgress}
                  onClick={() => onAction?.(attention)}
                >
                  {deferredAction ? WORKBENCH.adoptionDefer : WORKBENCH.adoptionResume}
                </Button>
              )}
              {closureActions.map((action) => (
                <Button key={action.action_id} variant="secondary" size="sm"
                  disabled={actionInProgress} onClick={() => onAction?.(action)}>
                  {WORKBENCH.adoptionCloseWith(action.solution!.title, action.solution!.source_delivered_at)}
                </Button>
              ))}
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
