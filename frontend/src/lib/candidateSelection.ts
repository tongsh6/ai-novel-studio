import type { AvailableActionLike } from "./workbenchActions";
import type { CandidateDirection } from "./schemas";

export type CandidateDirectionLike = Pick<
  CandidateDirection,
  "kind" | "direction_id" | "title" | "pitch"
>;

interface FindCandidateAvailableActionOptions {
  availableActions: AvailableActionLike[];
  candidate: CandidateDirectionLike;
  sourceTurnRef: string;
}

export function findCandidateAvailableAction({
  availableActions,
  candidate,
  sourceTurnRef,
}: FindCandidateAvailableActionOptions): AvailableActionLike | null {
  // AvailableActionBuilder owns direction identity. Cardinality and display order
  // are not evidence of an author-authorized target.
  if (candidate.kind !== "creative_direction" || !sourceTurnRef || !candidate.direction_id)
    return null;

  const matches = availableActions.filter(
    (action) =>
      action.action_type === "choose_candidate" &&
      action.source_turn_ref === sourceTurnRef &&
      action.candidate_ref === candidate.direction_id &&
      action.target_ref === candidate.direction_id,
  );

  return matches.length === 1 ? matches[0] : null;
}
