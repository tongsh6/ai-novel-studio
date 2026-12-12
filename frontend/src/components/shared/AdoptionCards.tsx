// Design: docs/design/ui/42-card-system.md §4、§4.4 及实际材料依据, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 42§4-adoption-card-states (PZAVY)
import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { getCandidateMaterials } from "../../lib/socket";

import { Check, Pencil, X } from "lucide-react";
import {
  AdoptionPreviewSchema,
  MaterialBasisSchema,
  CharacterProfileFieldsSchema,
  CharacterRevisionSchema,
  CharacterChangesSchema,
  HistoricalOutlineChapterSchema,
  ProseRevisionItemsSchema,
  WorldSettingReplacementSchema,
  type AdoptionAction,
  type AdoptionEdit,
  type AdoptionInboxEntry,
  type ArchiveAssetFact,
  type CandidateMaterials,
} from "../../lib/schemas";
import { ARCHIVE, COMMON, WORKBENCH, profileValue, settingTypeName } from "../../lib/copy";
import { Badge, Button, Textarea, type BadgeTone } from "../ui";
import { MarkdownText } from "./MarkdownText";
import styles from "./AdoptionCards.module.css";

export interface CandidateEditing {
  draftFor: (id: string) => AdoptionEdit | undefined;
  change: (id: string, draft: AdoptionEdit | null) => void;
  discussionBlock: string | null;
}

interface AdoptionCardCallbacks {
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

// 版本增减时保持展开状态，避免打断同组正在进行的编辑。
function DecisionVersions({
  entries,
  ...props
}: { entries: AdoptionInboxEntry[] } & AdoptionCardCallbacks) {
  const single = entries.length === 1;
  const [expanded, setExpanded] = useState(false);
  return (
    <details
      className={single ? undefined : styles.decisionGroup}
      open={single || expanded}
      onToggle={(event) => setExpanded(event.currentTarget.open)}
    >
      <summary hidden={single}>
        {!single && (
          <>
            {ARCHIVE.decisionVersions(entries[0].title || WORKBENCH.adoptionDefaultType, entries.length)}
            <span className={styles.decisionExcerpt}>{ARCHIVE.decisionExcerpt(candidateBody(entries[0]))}</span>
          </>
        )}
      </summary>
      <AdoptionCards entries={entries} {...props} />
    </details>
  );
}

// 只按服务端确认的修订关系分组，每份稿件保留独立的裁决入口。
export function AdoptionDecisionInbox({
  entries,
  ...props
}: { entries: AdoptionInboxEntry[] } & AdoptionCardCallbacks) {
  const current = entries.filter((entry) => !entry.attention_reason);
  const reference = entries.filter((entry) => entry.attention_reason === "prose_creation_target_occupied" ||
    entry.attention_reason === "author_resolved_by_successor");
  const deferred = entries.filter((entry) => entry.attention_reason === "author_deferred");
  const groups = (items: AdoptionInboxEntry[]) => {
    const byDecision = new Map<string, AdoptionInboxEntry[]>();
    for (const item of items) {
      const family = byDecision.get(item.decision_group_ref) ?? [];
      family.push(item);
      byDecision.set(item.decision_group_ref, family);
    }
    return [...byDecision.entries()].map(([key, family]) => (
      <DecisionVersions key={key} entries={family} {...props} />
    ));
  };

  return (
    <div className={styles.cardsStack}>
      {current.length ? groups(current) : <p className={styles.decisionEmpty}>{ARCHIVE.currentDecisionsEmpty}</p>}
      {deferred.length > 0 && (
        <details className={styles.decisionGroup}>
          <summary>{ARCHIVE.deferredCandidates(deferred.length)}</summary>
          {groups(deferred)}
        </details>
      )}
      {reference.length > 0 && (
        <details className={styles.decisionGroup}>
          <summary>{ARCHIVE.referenceCandidates(reference.length)}</summary>
          {groups(reference)}
        </details>
      )}
    </div>
  );
}

function previewText(value: unknown): string | null {
  const parsed = AdoptionPreviewSchema.safeParse(value);
  return parsed.success ? parsed.data.preview : null;
}

function historicalOutlineText(chapters: unknown): string {
  if (!Array.isArray(chapters)) return "";
  return chapters
    .flatMap((item) => {
      const parsed = HistoricalOutlineChapterSchema.safeParse(item);
      if (!parsed.success) return [];
      const chapter = parsed.data;
      if (typeof chapter === "string") return [chapter];
      return [
        [
          chapter.seq === undefined
            ? WORKBENCH.adoptionHistoricalPositionUnknown
            : WORKBENCH.adoptionHistoricalChapterNumber(chapter.seq),
          chapter.title,
          chapter.summary,
        ]
          .filter(Boolean)
          .join(" "),
      ];
    })
    .join("\n");
}

function candidateBody(entry: AdoptionInboxEntry): string {
  if (entry.adoption_status === "EDITED_ACCEPTED" && entry.edited_content !== undefined)
    return entry.edited_content;

  const payload = entry.payload ?? {};
  if (entry.adoption_status === "ACCEPTED") {
    const actual = previewText(entry.adopted_effect);
    if (actual !== null) return actual;
  }

  const preview = previewText(payload);
  if (preview !== null && entry.artifact_type !== "prose_fragment") return preview;
  if (payload.mode === "format_only" && typeof payload.formatting_preview === "string")
    return payload.formatting_preview;
  if (typeof payload.body === "string") return payload.body;
  if (entry.artifact_type === "prose_fragment") return "";
  if (typeof payload.content === "string") return payload.content;
  if (typeof payload.summary === "string") return payload.summary;
  if (entry.artifact_type === "outline" || entry.artifact_type === "chapter_plan") {
    return historicalOutlineText(payload.chapters) || WORKBENCH.adoptionNoDisplayableContent;
  }
  return WORKBENCH.adoptionNoDisplayableContent;
}

function characterFieldValue(key: string, value: unknown): string {
  if (Array.isArray(value)) return value.length ? value.join("、") : WORKBENCH.characterFieldEmpty;
  if (typeof value !== "string" || !value) return WORKBENCH.characterFieldEmpty;
  return key === "narrative_role" ? (ARCHIVE.narrativeRoleLabels[value] ?? value) : value;
}

function cardTone(status: string): "tentative" | "accepted" | "muted" {
  if (status === "TENTATIVE") return "tentative";
  if (status === "ACCEPTED" || status === "EDITED_ACCEPTED") return "accepted";
  return "muted";
}

function badgeTone(tone: "tentative" | "accepted" | "muted"): BadgeTone {
  return tone === "muted" ? "neutral" : tone;
}

function CandidateMaterialDetails({
  channel,
  workId,
  artifactId,
}: {
  channel: Channel;
  workId: string;
  artifactId: string;
}) {
  const query = useQuery({
    queryKey: ["candidate-materials", workId, artifactId],
    queryFn: () => getCandidateMaterials(channel, workId, artifactId),
    retry: false,
  });
  if (query.isPending)
    return <div className={styles.effect}>{WORKBENCH.adoptionMaterialLoading}</div>;
  if (query.isError)
    return <div className={styles.effect}>{WORKBENCH.adoptionMaterialUnavailable}</div>;
  return (
    <div className={styles.body}>
      <div className={styles.effect}>
        {WORKBENCH.adoptionMaterialHistorical}
        {query.data.evidence.some((source) => source.available && source.chapter_context) &&
          WORKBENCH.adoptionMaterialChapterCaution}
      </div>
      {query.data.evidence.map((source, index) => (
        <MaterialRecord key={index} source={source} />
      ))}
    </div>
  );
}

function MaterialRecord({ source }: { source: CandidateMaterials["evidence"][number] }) {
  const kind = WORKBENCH.adoptionMaterialKinds[source.kind] ?? WORKBENCH.adoptionDefaultType;
  if (!source.available) {
    return (
      <div className={styles.revisionItem}>
        <div className={styles.revisionLabel}>{kind}</div>
        <div className={styles.effect}>{WORKBENCH.adoptionMaterialUnavailable}</div>
      </div>
    );
  }

  const { offset, returned, total } = source.coverage;
  const heading = (
    <>
      {kind}{source.label ? ` · ${source.label}` : ""}
      <time className={styles.recordTime} dateTime={source.recorded_at}>
        {WORKBENCH.adoptionMaterialRecordedAt(source.recorded_at)}
      </time>
      {source.read_status !== "ok" && (
        <span className={styles.effect}> · {WORKBENCH.adoptionMaterialPartial}</span>
      )}
      {!source.facts && offset !== undefined && returned !== undefined && total !== undefined && (
        <span className={styles.recordRange}>
          {WORKBENCH.adoptionMaterialRange(offset, returned, total)}
        </span>
      )}
    </>
  );
  const content = source.facts ? (
    <ArchiveEvidenceFacts kind={source.kind} facts={source.facts} />
  ) : (
    <div className={styles.proseText}>{source.text || WORKBENCH.adoptionMaterialChapterEmpty}</div>
  );

  if (source.kind !== "chapter") {
    return (
      <div className={styles.revisionItem}>
        <div className={styles.revisionLabel}>{heading}</div>
        {content}
      </div>
    );
  }

  return (
    <details className={styles.materialRecord}>
      <summary>{heading}</summary>
      {source.chapter_context && (
        <details className={styles.chapterNote}>
          <summary>{WORKBENCH.adoptionMaterialChapterContext}</summary>
          <div className={styles.proseText}>{source.chapter_context}</div>
        </details>
      )}
      {content}
    </details>
  );
}

const assetFieldLabels: Record<string, string> = {
  ...Object.fromEntries(WORKBENCH.characterProfileFields),
  ...Object.fromEntries(WORKBENCH.workProfileFields),
  type: "类型",
  scope: "适用范围",
  content: "内容",
  tags: "标签",
};

function ArchiveEvidenceFacts({ kind, facts }: { kind: string; facts: ArchiveAssetFact[] }) {
  const setting = kind === "rules" || kind === "foreshadowing";
  const showValue = (value: unknown, field?: string): React.ReactNode => {
    if (setting && field === "scope" && value === "WORK") return COMMON.fullBookScope;
    if (setting && field === "type" && typeof value === "string") {
      return settingTypeName(value) ?? value;
    }
    if (Array.isArray(value)) {
      return value.length ? value.map((item, index) => <div key={index}>{showValue(item)}</div>) : "（空列表）";
    }
    if (value !== null && typeof value === "object") {
      const fields = Object.entries(value);
      return fields.length ? fields.map(([field, item]) => (
        <div key={field}>
          <div className={styles.revisionLabel}>{assetFieldLabels[field] ?? field}</div>
          <div className={styles.proseText}>{showValue(item)}</div>
        </div>
      )) : "（空对象）";
    }
    if (value === null || value === undefined) return WORKBENCH.characterFieldEmpty;
    if (value === "") return "（空字符串）";
    return typeof value === "string" ? value : typeof value === "number" || typeof value === "boolean" ? String(value) : WORKBENCH.characterFieldEmpty;
  };
  return (
    <div className={styles.body}>
      {facts.map((fact, index) => (
        <div key={index} className={styles.revisionItem}>
          {"data" in fact ? Object.entries(fact.data).map(([field, value]) => (
            <div key={field}>
              <div className={styles.revisionLabel}>{assetFieldLabels[field] ?? field}</div>
              <div className={styles.proseText}>{showValue(value, field)}</div>
            </div>
          )) : (
            <>
              <div className={styles.revisionLabel}>
                {assetFieldLabels[String(fact.path[0])] ?? fact.path[0]}
                {fact.path.slice(1).map((part) => typeof part === "number" ? ` · 第${part + 1}项` : ` · ${part}`)}
                {WORKBENCH.adoptionAssetPart(fact.part_index + 1, fact.part_count)}
              </div>
              <div className={styles.proseText}>
                {showValue(fact.value, fact.path.length === 1 && fact.text_offset === undefined
                  ? String(fact.path[0]) : undefined)}
              </div>
            </>
          )}
        </div>
      ))}
    </div>
  );
}

function CandidateMaterialDisclosure({
  entry,
  hasTarget,
  channel,
  workId,
}: {
  entry: AdoptionInboxEntry;
  hasTarget: boolean;
  channel?: Channel | null;
  workId?: string | null;
}) {
  const [open, setOpen] = useState(false);
  const basis = MaterialBasisSchema.safeParse(entry.payload?.material_basis);
  const original =
    entry.payload?.origin === "author_verbatim" && entry.payload?.author_source != null;
  return (
    <div className={styles.body}>
      {original && <div className={styles.effect}>{WORKBENCH.adoptionMaterialAuthorText}</div>}
      <div className={styles.effect}>
        {basis.success
          ? basis.data.length > 0
            ? WORKBENCH.adoptionMaterialCount(basis.data.length)
            : original || hasTarget
              ? null
              : WORKBENCH.adoptionMaterialNone
          : WORKBENCH.adoptionMaterialHistoricalUnknown}
      </div>
      {entry.adoption_status === "EDITED_ACCEPTED" && basis.success && basis.data.length > 0 && (
        <div className={styles.effect}>{WORKBENCH.adoptionMaterialEdited}</div>
      )}
      {basis.success && basis.data.length > 0 && channel && workId && (
        <>
          <Button variant="ghost" size="sm" onClick={() => setOpen(!open)}>
            {open ? WORKBENCH.adoptionMaterialHide : WORKBENCH.adoptionMaterialShow}
          </Button>
          {open && (
            <CandidateMaterialDetails
              channel={channel}
              workId={workId}
              artifactId={entry.artifact_id}
            />
          )}
        </>
      )}
    </div>
  );
}

type RevisionItems = ReturnType<typeof ProseRevisionItemsSchema.parse>;

function validEdit(draft: AdoptionEdit, items: RevisionItems | null) {
  if (typeof draft === "string") return draft.trim() !== "";
  return draft.every((item) => {
    const original = items?.find((value) => value.item_id === item.item_id);
    if (original?.operation === "replace_text")
      return item.body.trim() !== "" && !/[\r\n]/.test(item.body);
    return item.body.trim() !== "" ||
      (original?.operation === "replace_range" && /^[\r\n]+$/.test(original.before));
  });
}

// 修改资格在编辑中途失效时，让作者仍能看到并复制自己的原稿。
export function AdoptionEditor({
  draft,
  items,
  onChange,
  onSave,
  onDiscuss,
  discussionBlock,
  actionInProgress,
  busy,
}: {
  draft: AdoptionEdit;
  items: RevisionItems | null;
  onChange: (value: AdoptionEdit | null) => void;
  onSave?: () => void;
  onDiscuss?: () => void;
  discussionBlock?: string | null;
  actionInProgress: boolean;
  busy: boolean;
}) {
  const submit = onSave ?? onDiscuss;
  const readOnly = !submit;
  return (
    <div className={styles.body}>
      {readOnly && <div className={styles.effect}>{WORKBENCH.adoptionUnsentEdit}</div>}
      {onDiscuss && <div className={styles.effect}>{discussionBlock ?? WORKBENCH.adoptionDiscussEditHint}</div>}
      {Array.isArray(draft) ? (
        draft.map((item, index) => {
          const original = items?.find((value) => value.item_id === item.item_id);
          const label = WORKBENCH.adoptionRevisionItem(index + 1);
          return (
            <div key={item.item_id} className={styles.revisionItem}>
              <span className={styles.revisionLabel}>
                {label}
                {original?.operation === "replace_text" && ` · ${WORKBENCH.adoptionRevisionText}`}
              </span>
              <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionBefore}</span>
              <div className={styles.proseText}>{original?.before}</div>
              <Textarea
                value={item.body}
                readOnly={readOnly}
                onChange={(event) => {
                  const body = event.target.value;
                  onChange(draft.map((value) => value.item_id === item.item_id ? { ...value, body } : value));
                }}
                rows={5}
                aria-label={label}
              />
            </div>
          );
        })
      ) : (
        <Textarea
          value={draft}
          readOnly={readOnly}
          onChange={(event) => onChange(event.target.value)}
          rows={8}
          aria-label={WORKBENCH.adoptionEditAriaLabel}
        />
      )}
      <div className={styles.editActions}>
        <Button variant="secondary" size="sm" disabled={actionInProgress} onClick={() => onChange(null)}>
          {WORKBENCH.adoptionCancelEdit}
        </Button>
        {submit && (
          <Button
            variant="accent"
            size="sm"
            loading={busy}
            disabled={actionInProgress || Boolean(onDiscuss && discussionBlock) || !validEdit(draft, items)}
            leadingIcon={<Check size={14} aria-hidden="true" />}
            onClick={submit}
          >
            {onDiscuss ? WORKBENCH.adoptionDiscussEdit : WORKBENCH.adoptionSaveAndAccept}
          </Button>
        )}
      </div>
    </div>
  );
}

function AdoptionCard({
  entry,
  editing,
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
  const body = candidateBody(entry);
  const parsedReplacement = WorldSettingReplacementSchema.safeParse(entry.payload?.replacement);
  const replacement =
    entry.artifact_type === "world_setting" && parsedReplacement.success
      ? parsedReplacement.data
      : null;
  const proseMode =
    entry.artifact_type === "prose_fragment" && typeof entry.payload?.mode === "string"
      ? entry.payload.mode
      : null;
  const parsedItems = ProseRevisionItemsSchema.safeParse(entry.payload?.items);
  const items =
    proseMode === "replace_segments" && parsedItems.success
      ? parsedItems.data.map((item) => ({
          ...item,
          body:
            entry.adoption_status === "EDITED_ACCEPTED"
              ? (entry.edited_items?.find((edited) => edited.item_id === item.item_id)?.body ??
                item.body)
              : item.body,
        }))
      : null;
  const effect = proseMode ? WORKBENCH.adoptionProseEffects[proseMode] : undefined;
  const draft = editing?.draftFor(entry.artifact_id) ?? null;
  const setDraft = (value: AdoptionEdit | null) => editing?.change(entry.artifact_id, value);
  const characterMode =
    entry.artifact_type === "character_seed" &&
    (entry.payload?.mode === "create" || entry.payload?.mode === "revise")
      ? entry.payload.mode
      : null;
  const committedCharacterChanges = CharacterChangesSchema.safeParse(entry.adopted_effect?.changes);
  const characterRevision = CharacterRevisionSchema.safeParse(entry.payload?.revision);
  const characterProfile = CharacterProfileFieldsSchema.safeParse(
    characterMode === "revise" && committedCharacterChanges.success
      ? committedCharacterChanges.data.after
      : characterMode === "create" && entry.adopted_effect?.profile
        ? entry.adopted_effect.profile
        : entry.payload,
  );
  const characterBefore = characterRevision.success ? characterRevision.data.before : null;
  const characterFields = characterMode && characterProfile.success ? characterProfile.data : null;
  const actionable = !readOnly && onAction;
  const actions = actionable ? entry.available_actions : [];
  const accept = actions.find((action) => action.action_type === "accept" && !action.discussion_reason);
  const edit = actions.find((action) => action.action_type === "edit_then_accept");
  const discard = actions.find((action) => action.action_type === "discard");
  const discussion = entry.available_actions.find((action) => action.action_type === "discuss_candidate" ||
    (action.action_type === "accept" && action.discussion_reason));
  const discuss = actionable ? discussion : undefined;
  const reason = discussion?.discussion_reason;
  const staleProse = reason === "prose_base_changed";
  const discussEdit = edit?.discussion_reason ? edit : staleProse ? discuss : undefined;
  const staleCharacter = reason === "character_revision_target_changed";
  const staleSetting = reason === "setting_revision_target_changed";
  const attention = actions.find((action) =>
    action.action_type === "defer_candidate" || action.action_type === "resume_candidate");
  const closureActions = actions.filter((action) => action.action_type === "close_candidate" && action.solution);
  const typeLabel =
    WORKBENCH.adoptionTypeLabels[entry.artifact_type] ?? WORKBENCH.adoptionDefaultType;
  const closed = entry.attention_reason === "author_resolved_by_successor";
  const occupiedReference = entry.attention_reason === "prose_creation_target_occupied";
  const historical = closed || occupiedReference;
  const deferred = entry.attention_reason === "author_deferred";
  const statusLabel = closed
    ? WORKBENCH.adoptionClosed
    : occupiedReference ? WORKBENCH.adoptionOccupiedReference
    : deferred ? WORKBENCH.adoptionDeferred
    : reason ? WORKBENCH.adoptionPendingDiscussion
    : WORKBENCH.adoptionStatusLabels[entry.adoption_status] ?? WORKBENCH.adoptionDefaultType;
  const structurePreview =
    previewText(entry.adopted_effect?.structure_effect) ?? previewText(entry.payload?.structure);
  // Only the authoritative action projection decides execution eligibility.
  // Local read-only mode can hide buttons but cannot invalidate a candidate.
  const executionUnavailable =
    entry.adoption_status === "TENTATIVE" &&
    entry.requires_adoption &&
    !entry.available_actions.some(
      (action) => !action.discussion_reason &&
        (action.action_type === "accept" || action.action_type === "edit_then_accept"),
    );
  const settingEffect =
    entry.artifact_type === "world_setting" && !replacement && !historical &&
    ((entry.adoption_status === "TENTATIVE" && !executionUnavailable) || entry.adopted_effect)
      ? WORKBENCH.settingEffect(entry.payload?.category, entry.adopted_effect)
      : null;
  const tone = historical || deferred ? "muted" : cardTone(entry.adoption_status);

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
      {deferred && <div className={styles.effect}>{WORKBENCH.adoptionDeferredEffect}</div>}
      {entry.revision_source && (
        <div className={styles.effect}>
          {WORKBENCH.adoptionRevisionSource(
            entry.revision_source.title,
            entry.revision_source.source_delivered_at,
          )}
        </div>
      )}
      {closed && entry.author_attention?.solution && (
        <div className={styles.effect}>{WORKBENCH.adoptionClosedEffect(entry.author_attention.solution.title,
          entry.author_attention.solution.source_delivered_at)}</div>
      )}
      {!closed && !staleProse && entry.artifact_type === "prose_fragment" && (
        <div className={styles.effect}>{occupiedReference
          ? WORKBENCH.adoptionOccupiedEffect
          : effect ?? WORKBENCH.adoptionInvalidProse}</div>
      )}
      {!historical && entry.artifact_type === "prose_fragment" &&
        entry.adoption_status === "TENTATIVE" &&
        typeof entry.payload?.reservation_ref === "string" && (
          <div className={styles.effect}>{WORKBENCH.adoptionSharedStructure}</div>
        )}
      {!historical && executionUnavailable && (
        <div className={styles.effect}>
          {discussion?.changed_scopes?.length
            ? WORKBENCH.contextChanged(discussion.changed_scopes)
            : reason ? WORKBENCH.discussionReasons[reason]
              : discussion ? WORKBENCH.adoptionNeedsDiscussion : WORKBENCH.adoptionNotExecutable}
        </div>
      )}
      {entry.artifact_type === "prose_fragment" && structurePreview && (
        <div className={styles.body}>
          <div className={styles.revisionLabel}>{WORKBENCH.adoptionStructureChange}</div>
          <MarkdownText text={structurePreview} />
        </div>
      )}
      {settingEffect && <div className={styles.effect}>{settingEffect}</div>}
      {(entry.artifact_type === "prose_fragment" || entry.artifact_type === "character_seed" || entry.artifact_type === "world_setting") && (
        <CandidateMaterialDisclosure
          entry={entry}
          hasTarget={replacement !== null || characterBefore !== null}
          channel={channel}
          workId={workId}
        />
      )}
      {replacement && (
        <div className={styles.body}>
          {!executionUnavailable && (
            <div className={styles.effect}>
              {entry.adopted_effect?.supersedes_ref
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
          {!executionUnavailable && (
            <div className={styles.effect}>
              {characterMode === "revise"
                ? WORKBENCH.characterRevisionEffect
                : WORKBENCH.characterCreateEffect}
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
                {!(draft !== null && edit && key === "summary") && (
                  <div className={styles.proseText}>
                    {characterFieldValue(key, characterFields[key])}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      )}
      {draft !== null && entry.adoption_status === "TENTATIVE" ? (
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
              {entry.artifact_type === "work_profile" ? (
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
                      {WORKBENCH.adoptionRevisionItem(index + 1)}
                      {item.operation === "replace_text" && ` · ${WORKBENCH.adoptionRevisionText}`}
                      {item.operation === "replace_range" && ` · ${WORKBENCH.adoptionRevisionRange}`}
                    </span>
                    <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionBefore}</span>
                    <div className={styles.proseText}>{item.before}</div>
                    <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionAfter}</span>
                    <div className={styles.proseText}>{item.body}</div>
                  </div>
                ))
              ) : entry.artifact_type === "prose_fragment" || replacement ? (
                <>
                  {proseMode === "format_only" && (
                    <div className={styles.revisionLabel}>{WORKBENCH.adoptionFormattingPreview}</div>
                  )}
                  <div className={styles.proseText}>{body}</div>
                </>
              ) : (
                <MarkdownText
                  text={compact && body.length > 180 ? body.slice(0, 180) + "…" : body}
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
                  onClick={() =>
                    setDraft(
                      items
                        ? items.map(({ item_id, body }) => ({ item_id, body }))
                        : characterFields
                          ? (characterFields.summary ?? "")
                          : body,
                    )
                  }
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
                  {attention.action_type === "defer_candidate" ? WORKBENCH.adoptionDefer : WORKBENCH.adoptionResume}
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
