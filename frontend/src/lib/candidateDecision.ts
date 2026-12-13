// Design: docs/design/07-workbench-ui-contract.md §2.6, docs/design/ui/42-card-system.md §4
// 界面只解读服务端交付的稿件、裁决和操作；选择按钮不能授予新的权限。
import { ARCHIVE, COMMON, WORKBENCH, WORK_DECISIONS, settingTypeName } from "./copy";
import {
  CandidateAction, CandidateStatus, CandidateFocus, DiscussionReason, fulfilledByWork,
  AdoptionPreviewSchema, CharacterChangesSchema, CharacterProfileFieldsSchema, CharacterDraftSchema,
  type CharacterDraftData, HistoricalOutlineChapterSchema, ProseRevisionItemsSchema,
  WorldSettingReplacementSchema, MaterialBasisSchema, WorkDecisionSubjectSchema, WorkDecisionScopeSchema,
  type AdoptionInboxEntry, type AdoptionEdit, type AuthorDecisionAction, type AdoptionAction,
} from "./schemas";

const Kind = {
  prose_fragment: "prose_fragment", character_seed: "character_seed", world_setting: "world_setting",
  work_profile: "work_profile", outline: "outline", chapter_plan: "chapter_plan",
} as const;
const Mode = {
  replace_segments: "replace_segments", format_only: "format_only",
  replace_text: "replace_text", replace_range: "replace_range",
} as const;
const AUTHOR_WORDS = "author_verbatim";
const CHARACTER_ROLE = "narrative_role";
export const CHARACTER_BIOGRAPHY = "summary";
const WORK_SCOPE = "WORK";
const ASSET_SCOPE = "scope";
const ASSET_TYPE = "type";
const DECISION_SUBJECT = "subject";
export const MaterialKind = { decisions:"decisions", chapter: "chapter", rules: "rules", foreshadowing: "foreshadowing" } as const;

function decisionEvidence(field: string | undefined, value: unknown) {
  if (field === ASSET_SCOPE) {
    const scope = WorkDecisionScopeSchema.safeParse(value).data;
    if (!scope) return WORKBENCH.characterFieldEmpty;
    return scope.kind === "work" ? COMMON.fullBookScope : WORK_DECISIONS.chapterScope(scope.title);
  }
  if (field === DECISION_SUBJECT) {
    const subject = WorkDecisionSubjectSchema.safeParse(value).data;
    return subject?.name ?? (subject?.ref ? WORK_DECISIONS.linked : WORK_DECISIONS.unspecified);
  }
  return value;
}

export function evidenceValue(kind: string, field: string | undefined, value: unknown) {
  if (kind === MaterialKind.decisions) return decisionEvidence(field, value);
  if (kind !== MaterialKind.rules && kind !== MaterialKind.foreshadowing) return value;
  if (field === ASSET_SCOPE && value === WORK_SCOPE) return COMMON.fullBookScope;
  if (field === ASSET_TYPE && typeof value === "string") return settingTypeName(value) ?? value;
  return value;
}
const COMPACT_LIMIT = 180;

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

export function candidateBody(entry: AdoptionInboxEntry): string {
  if (entry.adoption_status === CandidateStatus.EDITED_ACCEPTED && entry.edited_content !== undefined)
    return entry.edited_content;

  const payload = entry.payload ?? {};
  if (entry.adoption_status === CandidateStatus.ACCEPTED) {
    const actual = previewText(entry.adopted_effect);
    if (actual !== null) return actual;
  }

  const preview = previewText(payload);
  if (preview !== null && entry.artifact_type !== Kind.prose_fragment) return preview;
  if (payload.mode === Mode.format_only && typeof payload.formatting_preview === "string")
    return payload.formatting_preview;
  if (typeof payload.body === "string") return payload.body;
  if (entry.artifact_type === Kind.prose_fragment) return "";
  if (typeof payload.content === "string") return payload.content;
  if (typeof payload.summary === "string") return payload.summary;
  if (entry.artifact_type === Kind.outline || entry.artifact_type === Kind.chapter_plan) {
    return historicalOutlineText(payload.chapters) || WORKBENCH.adoptionNoDisplayableContent;
  }
  return WORKBENCH.adoptionNoDisplayableContent;
}

// 在作者确认采纳之后，仍只使用原稿卡上实际提供的结束动作。
export function originalText(entry: AdoptionInboxEntry) {
  const items = ProseRevisionItemsSchema.safeParse(entry.payload?.items);
  return items.success ? items.data.map((item) => item.body).join("\n") : candidateBody(entry);
}

export function characterFieldValue(key: string, value: unknown): string {
  if (Array.isArray(value)) return value.length ? value.join("、") : WORKBENCH.characterFieldEmpty;
  if (typeof value !== "string" || !value) return WORKBENCH.characterFieldEmpty;
  return key === CHARACTER_ROLE ? (ARCHIVE.narrativeRoleLabels[value] ?? value) : value;
}

function cardTone(status: string): "tentative" | "accepted" | "muted" {
  if (status === CandidateStatus.TENTATIVE) return "tentative";
  if (status === CandidateStatus.ACCEPTED || status === CandidateStatus.EDITED_ACCEPTED) return "accepted";
  return "muted";
}

export type RevisionItems = ReturnType<typeof ProseRevisionItemsSchema.parse>;

export function validEdit(draft: AdoptionEdit, items: RevisionItems | null) {
  if (typeof draft === "string") return draft.trim() !== "";
  return draft.every((item) => {
    const original = items?.find((value) => value.item_id === item.item_id);
    if (original?.operation === Mode.replace_text)
      return item.body.trim() !== "" && !/[\r\n]/.test(item.body);
    return item.body.trim() !== "" ||
      (original?.operation === Mode.replace_range && /^[\r\n]+$/.test(original.before));
  });
}

export function changeLabel(item: RevisionItems[number] | undefined, index: number) {
  const textOnly = item?.operation === Mode.replace_text;
  const kind = textOnly ? WORKBENCH.adoptionRevisionText :
    item?.operation === Mode.replace_range ? WORKBENCH.adoptionRevisionRange : null;
  const label = WORKBENCH.adoptionRevisionItem(index + 1);
  return { label, caption: kind ? label + " · " + kind : label, textOnly };
}

function proseView(entry: AdoptionInboxEntry) {
  const proseMode =
    entry.artifact_type === Kind.prose_fragment && typeof entry.payload?.mode === "string"
      ? entry.payload.mode
      : null;
  const parsedItems = ProseRevisionItemsSchema.safeParse(entry.payload?.items);
  const items =
    proseMode === Mode.replace_segments && parsedItems.success
      ? parsedItems.data.map((item) => ({
          ...item,
          body:
            entry.adoption_status === CandidateStatus.EDITED_ACCEPTED
              ? (entry.edited_items?.find((edited) => edited.item_id === item.item_id)?.body ??
                item.body)
              : item.body,
        }))
      : null;
  const effect = proseMode ? WORKBENCH.adoptionProseEffects[proseMode] : undefined;
  return { items, effect, formatting: proseMode === Mode.format_only };
}

// 人物页的稿件归属与采纳卡的实际效果共用同一个目标。只有独立新稿按字样查找。
export class CharacterDraft {
  private readonly data: CharacterDraftData;
  private readonly entry: AdoptionInboxEntry;
  private constructor(entry: AdoptionInboxEntry, data: CharacterDraftData) {
    this.entry = entry;
    this.data = data;
  }

  static from(entry: AdoptionInboxEntry) {
    if (entry.artifact_type !== Kind.character_seed) return null;
    const result = CharacterDraftSchema.safeParse(entry.payload);
    return result.success ? new CharacterDraft(entry, result.data) : null;
  }

  get target(): { name?: string; ref?: string } | null {
    if (this.data.mode === "create") {
      const origin = this.data.profile_for;
      return origin ? { ref: origin.ref } : { name: this.data.name };
    }
    const basis = this.data.revision.basis;
    return basis?.kind === "character" ? { ref: basis.ref } : null;
  }

  private get effect() {
    if (this.data.mode === "revise") return WORKBENCH.characterRevisionEffect;
    const origin = this.data.profile_for;
    return origin
      ? WORKBENCH.characterFirstProfile(origin.name, origin.preview)
      : WORKBENCH.characterCreateEffect;
  }

  view() {
    const adopted = this.entry.adopted_effect;
    const revise = this.data.mode === "revise";
    const actual = revise ? CharacterChangesSchema.safeParse(adopted?.changes).data?.after : adopted?.profile;
    return {
      characterFields: CharacterProfileFieldsSchema.safeParse(actual ?? this.entry.payload).data ?? null,
      characterBefore: this.data.mode === "revise" ? this.data.revision.before : null,
      characterEffect: this.effect,
    };
  }
}

export function canStartDiscussion(action: AuthorDecisionAction) {
  const kind = action.action_type;
  return kind === CandidateAction.accept || kind === CandidateAction.edit_then_accept ||
    kind === CandidateAction.discuss_candidate;
}

// 收件箱和对话依据同一份动作清单。只读只影响按钮，不改变可执行性的判断。
function permissions(entry: AdoptionInboxEntry, actionable: boolean) {
  const byKind = new Map(entry.available_actions.map((action) => [action.action_type, action]));
  const adoption = byKind.get(CandidateAction.accept);
  const change = byKind.get(CandidateAction.edit_then_accept);
  const discussion = byKind.get(CandidateAction.discuss_candidate) ??
    (adoption?.discussion_reason ? adoption : undefined);
  const reason = discussion?.discussion_reason;
  const staleProse = reason === DiscussionReason.prose_base_changed;
  const direct = (action?: AdoptionAction) => action && !action.discussion_reason ? action : undefined;
  const executionUnavailable = entry.adoption_status === CandidateStatus.TENTATIVE &&
    entry.requires_adoption && !direct(adoption) && !direct(change);
  const edit = actionable ? change : undefined;
  const discuss = actionable ? discussion : undefined;
  const attention = actionable
    ? byKind.get(CandidateAction.defer_candidate) ?? byKind.get(CandidateAction.resume_candidate) : undefined;
  const comparison = actionable
    ? byKind.get(CandidateAction.join_revision) ?? byKind.get(CandidateAction.separate_revision) : undefined;
  return {
    unavailable: executionUnavailable,
    discussion, reason, staleProse,
    staleCharacter: reason === DiscussionReason.character_revision_target_changed,
    staleSetting: reason === DiscussionReason.setting_revision_target_changed,
    actions: {
      accept: actionable ? direct(adoption) : undefined,
      edit, discuss, discussEdit: edit?.discussion_reason ? edit : staleProse ? discuss : undefined,
      discard: actionable ? byKind.get(CandidateAction.discard) : undefined,
      attention, comparison,
      deferredAction: attention?.action_type === CandidateAction.defer_candidate,
      joining: comparison?.action_type === CandidateAction.join_revision,
      closureActions: actionable ? entry.available_actions.filter((action) =>
        action.action_type === CandidateAction.close_candidate && action.solution) : [],
    },
  };
}

export function attentionView(entry: AdoptionInboxEntry) {
  const closed = entry.attention_reason === CandidateFocus.author_resolved_by_successor;
  const occupiedReference = entry.attention_reason === CandidateFocus.prose_creation_target_occupied;
  const historical = closed || occupiedReference;
  const deferred = entry.attention_reason === CandidateFocus.author_deferred;
  return { closed, occupiedReference, historical, deferred };
}

export function candidateDecision(entry: AdoptionInboxEntry, actionable: boolean) {
  const { characterFields, characterBefore, characterEffect } = CharacterDraft.from(entry)?.view()
    ?? { characterFields: null, characterBefore: null, characterEffect: null };
  const { items, effect, formatting } = proseView(entry);
  const rights = permissions(entry, actionable);
  const { discussion, reason, unavailable: executionUnavailable } = rights;
  const { closed, occupiedReference, historical, deferred } = attentionView(entry);
  const body = candidateBody(entry);
  const parsedReplacement = WorldSettingReplacementSchema.safeParse(entry.payload?.replacement);
  const replacement =
    entry.artifact_type === Kind.world_setting && parsedReplacement.success
      ? parsedReplacement.data
      : null;
  const typeLabel =
    WORKBENCH.adoptionTypeLabels[entry.artifact_type] ?? WORKBENCH.adoptionDefaultType;
  const fulfilled = fulfilledByWork(entry);
  const statusLabel = fulfilled ? WORKBENCH.fulfilled : closed
    ? WORKBENCH.adoptionClosed
    : occupiedReference ? WORKBENCH.adoptionOccupiedReference
    : deferred ? WORKBENCH.adoptionDeferred
    : reason ? WORKBENCH.adoptionPendingDiscussion
    : WORKBENCH.adoptionStatusLabels[entry.adoption_status] ?? WORKBENCH.adoptionDefaultType;
  const structurePreview =
    previewText(entry.adopted_effect?.structure_effect) ?? previewText(entry.payload?.structure);
  const settingEffect =
    entry.artifact_type === Kind.world_setting && !replacement && !historical &&
    ((entry.adoption_status === CandidateStatus.TENTATIVE && !executionUnavailable) || entry.adopted_effect)
      ? WORKBENCH.settingEffect(entry.payload?.category, entry.adopted_effect)
      : null;
  const tone = historical || deferred ? "muted" : cardTone(entry.adoption_status);
  const isProse = entry.artifact_type === Kind.prose_fragment;
  const pending = entry.adoption_status === CandidateStatus.TENTATIVE;
  const material = MaterialBasisSchema.safeParse(entry.payload?.material_basis);
  const showMaterials = isProse || entry.artifact_type === Kind.character_seed || entry.artifact_type === Kind.world_setting;
  const materials = showMaterials ? {
    artifactId: entry.artifact_id,
    basis: material.success ? material.data.length : null,
    edited: entry.adoption_status === CandidateStatus.EDITED_ACCEPTED,
    original: entry.payload?.origin === AUTHOR_WORDS && entry.payload?.author_source != null,
    hasTarget: replacement !== null || characterBefore !== null,
  } : null;
  const editValue = (): AdoptionEdit => items
    ? items.map(({ item_id, body }) => ({ item_id, body }))
    : characterFields ? (characterFields.summary ?? "") : body;
  return {
    header: { statusLabel, typeLabel, tone, closed, deferred },
    fulfillment: fulfilled
      ? entry.artifact_type === Kind.work_profile ? WORKBENCH.fulfilledProfile : WORKBENCH.fulfilledCharacter
      : null,
    actions: rights.actions,
    staleCharacter: rights.staleCharacter, staleSetting: rights.staleSetting,
    notice: !historical && executionUnavailable
      ? discussion?.changed_scopes?.length
        ? WORKBENCH.contextChanged(discussion.changed_scopes)
        : reason ? WORKBENCH.discussionReasons[reason]
          : discussion ? WORKBENCH.adoptionNeedsDiscussion : WORKBENCH.adoptionNotExecutable
      : null,
    proseNotice: isProse && !closed && !rights.staleProse
      ? occupiedReference ? WORKBENCH.adoptionOccupiedEffect : effect ?? WORKBENCH.adoptionInvalidProse
      : null,
    pending,
    executionUnavailable, structurePreview, settingEffect, characterFields, characterBefore, characterEffect,
    replacement, body, items, formatting, isProse, materials, editValue,
    isProfile: entry.artifact_type === Kind.work_profile,
    hasReservation: !historical && isProse && pending && typeof entry.payload?.reservation_ref === "string",
    replaced: Boolean(entry.adopted_effect?.supersedes_ref),
    preview: (compact: boolean) => compact && body.length > COMPACT_LIMIT ? body.slice(0, COMPACT_LIMIT) + "…" : body,
  };
}

export type MaterialView = NonNullable<ReturnType<typeof candidateDecision>["materials"]>;

export function groupDecisions(entries: AdoptionInboxEntry[]) {
  const current = new Map<string, AdoptionInboxEntry[]>();
  const deferred = new Map<string, AdoptionInboxEntry[]>();
  const reference = new Map<string, AdoptionInboxEntry[]>();
  for (const entry of entries) {
    const focus = attentionView(entry);
    const target = focus.historical ? reference : focus.deferred ? deferred : current;
    const family = target.get(entry.decision_group_ref) ?? [];
    family.push(entry);
    target.set(entry.decision_group_ref, family);
  }
  return { current, deferred, reference };
}
