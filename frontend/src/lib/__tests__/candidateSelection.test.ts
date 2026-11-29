// Design: docs/design/07-workbench-ui-contract.md §8
// Regression for: docs/design/acceptance/author/AU-02-explore.md AU02-GAP-01
import { describe, expect, it } from "vitest";

import { findCandidateAvailableAction } from "../candidateSelection";
import type { AvailableActionLike } from "../workbenchActions";

describe("candidate selection continuation", () => {
  it("does not restore a legacy operation suggestion as a creative direction", () => {
    expect(
      findCandidateAvailableAction({
        availableActions: [
          { action_id: "old", action_type: "choose_candidate", candidate_ref: "old" },
        ],
        sourceTurnRef: "turn-1",
        candidate: { direction_id: "old", title: "丢弃候选", pitch: "放弃资料" },
      }),
    ).toBeNull();
  });
  it("finds the server-provided choose_candidate action by candidate ref", () => {
    const action: AvailableActionLike = {
      action_id: "server-action-1",
      action_type: "choose_candidate",
      source_turn_ref: "turn-1",
      target_ref: "dir-1",
      candidate_set_ref: "server-candidate-set-1",
      candidate_ref: "dir-1",
      enabled: true,
      idempotency_key: "server-idem-1",
    };

    const match = findCandidateAvailableAction({
      availableActions: [action],
      sourceTurnRef: "turn-1",
      candidate: {
        kind: "creative_direction",
        direction_id: "dir-1",
        title: "赛博公司垄断流",
        pitch: "底层散修对抗大厂灵气垄断。",
      },
    });

    expect(match).toBe(action);
  });

  it("does not invent a candidate action when available_actions has no match", () => {
    const match = findCandidateAvailableAction({
      sourceTurnRef: "turn-1",
      availableActions: [],
      candidate: {
        kind: "creative_direction",
        direction_id: "dir-1",
        title: "赛博公司垄断流",
        pitch: "底层散修对抗大厂灵气垄断。",
      },
    });

    expect(match).toBeNull();
  });

  it("does not guess an action for an unrelated singleton or conflicting identity", () => {
    const candidate = {
      kind: "creative_direction" as const,
      direction_id: "dir-1",
      title: "赛博公司垄断流",
      pitch: "底层散修对抗大厂灵气垄断。",
    };
    const action: AvailableActionLike = {
      action_id: "server-action-1",
      action_type: "choose_candidate",
      source_turn_ref: "turn-1",
      candidate_ref: "dir-1",
      target_ref: "dir-1",
    };
    for (const actions of [
      [{ ...action, candidate_ref: "other", target_ref: "other" }],
      [{ ...action, target_ref: "other" }],
      [{ ...action, candidate_ref: "other" }],
      [{ ...action, source_turn_ref: "other" }],
      [{ ...action, source_turn_ref: undefined }],
      [{ ...action, target_ref: undefined }],
      [action, { ...action, action_id: "duplicate" }],
    ]) {
      expect(
        findCandidateAvailableAction({
          availableActions: actions,
          sourceTurnRef: "turn-1",
          candidate,
        }),
      ).toBeNull();
    }
  });
});
