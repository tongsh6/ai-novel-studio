// B74：候选动作按对象分组 + 主次操作（UI 层纯函数，便于确定性测试）。
// 输入仍来自同一 turn_result.available_actions / adoption_state.pending，不改变契约；
// 输出只决定展示归属与顺序：每个 pending artifact 一组，卡内主操作优先，其余次之。
import { CARD } from "./copy";

export type CandidateActionLike = {
  action_id: string;
  action_type: string;
  target_ref?: string | null;
  enabled?: boolean;
  disabled_reason?: string | null;
};

export type PendingArtifactLike = {
  artifact_id: string;
  artifact_type: string;
  payload?: Record<string, unknown>;
};

export type CandidateActionGroup = {
  artifact: PendingArtifactLike;
  title: string;
  hint: string;
  actions: CandidateActionLike[];
};

const ACTION_ORDER = ["accept", "edit_then_accept", "discard"];

const ARTIFACT_LABELS: Record<string, string> = {
  prose_fragment: "原文候选",
  scene_draft: "场景原文候选",
  outline_draft: "大纲候选",
  character_seed: "角色候选",
  character_evolution_seed: "角色演化候选",
  world_setting: "世界设定候选",
  world_rule_seed: "世界规则候选",
  foreshadowing_seed: "伏笔候选",
  style_rule_seed: "风格规则候选",
  constraint_seed: "创作约束候选",
  work_skeleton_suggestion: "全书规划候选",
  foreshadowing_resolution: "伏笔回收候选",
  prose_formatting_plan: "排版候选",
};

function itemTitle(artifact: PendingArtifactLike): string | null {
  const items = artifact.payload?.items;
  if (!Array.isArray(items) || items.length === 0) return null;
  const title = (items[0] as { title?: unknown })?.title;
  return typeof title === "string" && title.trim() !== "" ? title.trim() : null;
}

export function candidateArtifactTitle(
  artifact: PendingArtifactLike,
  groupRole: "original" | "revision" | null,
): string {
  if (groupRole === "original") return CARD.tentativeArtifact.originalActionGroupTitle;
  if (groupRole === "revision") return CARD.tentativeArtifact.revisionActionGroupTitle;
  const base = ARTIFACT_LABELS[artifact.artifact_type] ?? "作品候选";
  const title = itemTitle(artifact);
  return title ? `${base}：${title}` : base;
}

export function candidateArtifactHint(groupRole: "original" | "revision" | null): string {
  return groupRole ? CARD.tentativeArtifact.actionGroupHint : "";
}

function actionRank(action: CandidateActionLike): number {
  const index = ACTION_ORDER.indexOf(action.action_type);
  return index === -1 ? ACTION_ORDER.length : index;
}

export function describeCandidateActionGroups(
  actions: CandidateActionLike[],
  pending: PendingArtifactLike[],
  groupRole: "original" | "revision" | null = null,
): { groups: CandidateActionGroup[]; ungrouped: CandidateActionLike[] } {
  const pendingById = new Map(pending.map((artifact) => [artifact.artifact_id, artifact]));
  const byArtifact = new Map<string, CandidateActionLike[]>();
  const ungrouped: CandidateActionLike[] = [];

  for (const action of actions) {
    const artifactId = typeof action.target_ref === "string" ? action.target_ref : null;
    if (!artifactId || !pendingById.has(artifactId)) {
      ungrouped.push(action);
      continue;
    }
    const bucket = byArtifact.get(artifactId) ?? [];
    bucket.push(action);
    byArtifact.set(artifactId, bucket);
  }

  const groups = pending
    .filter((artifact) => byArtifact.has(artifact.artifact_id))
    .map((artifact) => ({
      artifact,
      title: candidateArtifactTitle(artifact, groupRole),
      hint: candidateArtifactHint(groupRole),
      actions: [...(byArtifact.get(artifact.artifact_id) ?? [])].sort(
        (left, right) => actionRank(left) - actionRank(right),
      ),
    }));

  return { groups, ungrouped };
}

export type CandidateCardLike = {
  artifact_type?: string;
  title?: string;
  candidate_set_ref?: string;
  artifact_refs?: string[];
  items?: Array<Record<string, unknown>>;
};

// Existing stored groups declare the set reference and contain persisted set::item
// identities. New cards declare the actual unit references. Neither path binds by
// type, item text, or an item_id shared by two different sets.
export function cardReferencesArtifact(card: CandidateCardLike, artifactId: string): boolean {
  const refs = card.artifact_refs ?? (card.candidate_set_ref ? [card.candidate_set_ref] : []);
  return (
    refs.includes(artifactId) ||
    Boolean(
      card.candidate_set_ref &&
      refs.includes(card.candidate_set_ref) &&
      artifactId.startsWith(card.candidate_set_ref + "::"),
    )
  );
}

export function pendingArtifactsForCard(
  pending: PendingArtifactLike[],
  card: CandidateCardLike,
): PendingArtifactLike[] {
  return pending.filter(
    (artifact) =>
      cardReferencesArtifact(card, artifact.artifact_id) &&
      (!card.artifact_type || artifact.artifact_type === card.artifact_type),
  );
}

/** A combined unit has one set-level target. Independent units use their own item actions. */
export function pendingArtifactForCard(
  pending: PendingArtifactLike[],
  card: CandidateCardLike,
): PendingArtifactLike | null {
  const matches = pendingArtifactsForCard(pending, card);
  if (matches.length !== 1) return null;
  const [match] = matches;
  return !card.candidate_set_ref || match.artifact_id === card.candidate_set_ref ? match : null;
}

export function itemArtifactForCard(
  pending: PendingArtifactLike[],
  card: CandidateCardLike,
  itemId: string,
): PendingArtifactLike | null {
  const matches = pendingArtifactsForCard(pending, card).filter((artifact) => {
    const items = artifact.payload?.items;
    if (
      artifact.artifact_id === card.candidate_set_ref ||
      !Array.isArray(items) ||
      items.length !== 1
    ) {
      return false;
    }
    const item: unknown = items[0];
    return (
      item !== null && typeof item === "object" && "item_id" in item && item.item_id === itemId
    );
  });
  return matches.length === 1 ? matches[0] : null;
}

/** Actual pending identities rendered in cards, not the set's display identity. */
export function artifactIdsRenderedInCards(
  pending: PendingArtifactLike[],
  cards: CandidateCardLike[],
): Set<string> {
  return new Set(
    cards.flatMap((card) =>
      pendingArtifactsForCard(pending, card).map((artifact) => artifact.artifact_id),
    ),
  );
}
