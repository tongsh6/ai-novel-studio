import type { AuthorActionPayload } from "./socket";
import { CARD } from "./copy";
import type { PendingArtifactLike } from "./candidateActionGroups";
import type { WorkspaceAdoptionArtifact } from "./workspaceRuntimeState";
import { factInventoryAuthorPayload } from "./factInventoryProposal";

type EffectArtifact = Pick<PendingArtifactLike, "artifact_type" | "payload">;
type ResolvedArtifacts = Record<string, WorkspaceAdoptionArtifact>;

export function isMemoryReplacement(artifact: EffectArtifact | null | undefined): boolean {
  const payload = artifact?.payload;
  return Boolean(
    artifact &&
    payload &&
    ["world_setting", "world_rule_seed", "style_rule_seed", "constraint_seed"].includes(
      artifact.artifact_type,
    ) &&
    payload.revision_target_status === "ACCEPTED" &&
    typeof payload.revision_of === "string" &&
    payload.revision_of.trim() !== "" &&
    typeof payload.supersedes_ref === "string" &&
    payload.supersedes_ref.trim() !== "",
  );
}

function materialText(payload: Record<string, unknown> | undefined): string | undefined {
  if (!payload) return undefined;
  if (typeof payload.content === "string" && payload.content.trim() !== "") return payload.content;
  if (!Array.isArray(payload.items)) return undefined;
  const text = payload.items
    .map((item: unknown) => {
      if (
        item == null ||
        typeof item !== "object" ||
        !("body" in item) ||
        typeof item.body !== "string"
      )
        return "";
      const title = "title" in item && typeof item.title === "string" ? item.title : "";
      return title ? title + "：" + item.body : item.body;
    })
    .filter(Boolean)
    .join("\n\n");
  return text.trim() ? text : undefined;
}

export function memoryReplacementMaterials(
  artifact: EffectArtifact | null | undefined,
  resolved: ResolvedArtifacts,
) {
  if (!artifact || !isMemoryReplacement(artifact)) return undefined;
  const payload = artifact.payload!;
  if (typeof payload.revision_of !== "string") return undefined;
  const source = resolved[payload.revision_of];
  if (
    !source ||
    source.artifact_id !== payload.revision_of ||
    source.adopted_state_ref !== payload.supersedes_ref ||
    source.artifact_type !== artifact.artifact_type ||
    !["ACCEPTED", "EDITED_ACCEPTED"].includes(source.adoption_status ?? "")
  )
    return undefined;
  const before = materialText(source.payload);
  const after = materialText(payload);
  return before && after ? { before, after } : undefined;
}

/** Disclose only the actual effect bound to this candidate, never infer it from copy or a title. */
export function adoptionEffectNotice(
  artifact: EffectArtifact | null | undefined,
  resolved?: ResolvedArtifacts,
): string | undefined {
  const payload = artifact?.payload;
  if (!artifact || !payload) return undefined;
  const effect = payload.adoption_effect;
  const mode = effect && typeof effect === "object" && "mode" in effect ? effect.mode : undefined;
  const scope = payload.scope;
  const kind = scope && typeof scope === "object" && "kind" in scope ? scope.kind : undefined;
  const copy = CARD.tentativeArtifact;
  if (artifact.artifact_type === "prose_fragment" || artifact.artifact_type === "scene_draft") {
    if (
      payload.modification_scope === "target_segments" &&
      kind === "target_segments" &&
      mode === "replace_segments"
    ) {
      return copy.editItemsDescription;
    }
    if (
      payload.modification_scope === "whole_chapter" &&
      kind === "whole_chapter" &&
      mode === "replace_scope"
    ) {
      return copy.editWholeItemsDescription;
    }
    if (mode === "append" && payload.modification_scope == null && kind == null) {
      return copy.appendProseEffect;
    }
  }
  if (artifact.artifact_type === "prose_formatting_plan" && mode === "format_paragraphs") {
    return copy.applyFormattingHint;
  }
  if (isMemoryReplacement(artifact)) {
    const materials = resolved && memoryReplacementMaterials(artifact, resolved);
    return materials
      ? copy.supersedeSettingEffect + "\n" + copy.supersedeSettingPrevious(materials.before)
      : resolved
        ? copy.supersedeSettingTargetUnavailable
        : copy.supersedeSettingEffect;
  }
  return undefined;
}

export interface AvailableActionLike {
  action_id: string;
  action_type: string;
  behavior_ref?: string;
  candidate_set_ref?: string;
  candidate_ref?: string;
  target_ref?: string;
  source_turn_ref?: string;
  label_key?: string;
  enabled?: boolean;
  disabled_reason?: string;
  idempotency_key?: string;
}

export interface AvailableActionTarget {
  action_type: string;
  action_id?: string;
  target_ref?: string;
}

export function findAvailableActionForTarget(
  availableActions: AvailableActionLike[],
  target: AvailableActionTarget,
): AvailableActionLike | null {
  const match = availableActions.find((action) => {
    if (action.action_type !== target.action_type) return false;
    if (target.action_id && action.action_id !== target.action_id) return false;
    if (target.target_ref && action.target_ref !== target.target_ref) return false;
    return true;
  });

  return match ?? null;
}

// Review actions belong to the exact still-pending candidate and its delivery turn.
export function findCurrentPendingRevisionAction<T extends AvailableActionLike>(
  actions: readonly T[],
  pending: readonly { artifact_id: string; source_turn_ref?: string | null }[],
  sourceTurnRef: string,
): T | undefined {
  return actions.find(
    (action) =>
      action.action_type === "revise_from_findings" &&
      action.enabled === true &&
      Boolean(action.target_ref) &&
      action.source_turn_ref === sourceTurnRef &&
      pending.some(
        (artifact) =>
          artifact.artifact_id === action.target_ref && artifact.source_turn_ref === sourceTurnRef,
      ),
  );
}

const ARTIFACT_ADOPTION_ACTION_TYPES = ["accept", "discard", "edit_then_accept"];
const CONFIRMATION_BEHAVIOR_ACTION_TYPES = [
  "confirm_before_execute",
  "reject_or_cancel_confirmation",
];

/**
 * 过滤一个 turn_result 的 available_actions，得到当前仍可在该消息卡上提交的动作：
 * - choose_candidate 由候选面板单独渲染，不出现在通用动作区；
 * - 采纳类动作（accept/discard/edit_then_accept）一旦目标 artifact 已被采纳/放弃
 *   （不在 pendingArtifactIds 中），就不再显示，避免旧草稿卡按钮被重复点击重复提交；
 * - 确认类动作（confirm/reject）只在其 behavior 仍是当前活跃行为时显示，确认或取消后
 *   行为关闭（active=null），按钮即隐藏，避免重复确认（ADR-0008 单一活跃行为）。
 */
export function filterVisibleAvailableActions<T extends AvailableActionLike>(
  availableActions: T[],
  pendingArtifactIds: Iterable<string>,
  activeBehaviorId?: string | null,
): T[] {
  const pending = new Set(pendingArtifactIds);
  return availableActions.filter((action) => {
    if (ARTIFACT_ADOPTION_ACTION_TYPES.includes(action.action_type)) {
      return Boolean(action.target_ref && pending.has(action.target_ref));
    }
    if (CONFIRMATION_BEHAVIOR_ACTION_TYPES.includes(action.action_type)) {
      return activeBehaviorId != null && action.behavior_ref === activeBehaviorId;
    }
    // The generic message action row owns only current, executable action surfaces.
    // Direction choice, review revisions and author questions have dedicated owners.
    return (
      action.action_type === "start_fact_inventory" ||
      action.action_type === "adjudicate_finding" ||
      action.action_type === "agent_run_budget_next_step" ||
      action.action_type === "agent_run_budget_remaining_plan" ||
      action.action_type === "agent_run_budget_selected_steps" ||
      /^agent_run_budget_(?:next_steps|single_step)_\d+$/.test(action.action_type)
    );
  });
}

export function actionRequiresTargetRef(actionType: string): boolean {
  return [
    "confirm_before_execute",
    "reject_or_cancel_confirmation",
    "choose_candidate",
    "accept",
    "discard",
    "edit_then_accept",
  ].includes(actionType);
}

export function toAuthorActionPayload(
  sourceTurnRef: string,
  action: AvailableActionLike,
  authorPayload?: Record<string, unknown>,
): AuthorActionPayload {
  if (actionRequiresTargetRef(action.action_type) && !action.target_ref) {
    throw new Error(`available_action ${action.action_id} missing target_ref`);
  }

  const payload: AuthorActionPayload = {
    source_turn_ref: action.source_turn_ref ?? sourceTurnRef,
    action_id: action.action_id,
    action_type: action.action_type,
  };

  if (action.target_ref) payload.target_ref = action.target_ref;
  if (action.behavior_ref) payload.behavior_ref = action.behavior_ref;
  if (action.candidate_set_ref) payload.candidate_set_ref = action.candidate_set_ref;
  if (action.candidate_ref) payload.candidate_ref = action.candidate_ref;
  if (action.idempotency_key) payload.idempotency_key = action.idempotency_key;
  const inputPayload = { ...factInventoryAuthorPayload(action), ...authorPayload };
  if (Object.keys(inputPayload).length > 0) payload.payload = inputPayload;

  return payload;
}

/**
 * K09 发现引用绑定：只有具备真实 quality_finding_id（且在 offeredRefs 白名单内）的条目可勾选提交修订；
 * 绝不用 validator 名或数组下标伪造 quality_finding_refs。
 */
export function selectableQualityFindingIds(
  findings: readonly { quality_finding_id?: string | null }[],
  offeredRefs?: readonly string[] | null,
): string[] {
  const allowed =
    Array.isArray(offeredRefs) && offeredRefs.length > 0
      ? new Set(
          offeredRefs.filter(
            (ref): ref is string => typeof ref === "string" && ref.trim().length > 0,
          ),
        )
      : null;
  const ids: string[] = [];
  for (const finding of findings) {
    const id =
      typeof finding.quality_finding_id === "string" && finding.quality_finding_id.trim().length > 0
        ? finding.quality_finding_id
        : null;
    if (!id) continue;
    if (allowed && !allowed.has(id)) continue;
    if (!ids.includes(id)) ids.push(id);
  }
  return ids;
}
