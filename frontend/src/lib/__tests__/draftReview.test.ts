import { describe, it, expect } from "vitest";
import { compareDrafts, DraftBook, reviewRequest } from "../draftReview";
import { AdoptionInboxEntrySchema, DraftPurpose } from "../schemas";

function draft(id: string, group = "first") {
  return AdoptionInboxEntrySchema.parse({
    artifact_id: id,
    artifact_type: "prose_fragment",
    title: "秤",
    draft_number: Number(id),
    draft_origin: group,
    requires_adoption: true,
    adoption_status: "TENTATIVE",
    source_session_id: "s",
    source_turn_ref: id,
    source_interaction_id: id,
    source_delivered_at: "2026-12-14T00:00:00Z",
    decision_group_ref: group,
    payload: { body: "秤。\r\n布。" },
    available_actions: [
      {
        action_id: "pause-" + id,
        action_type: "defer_candidate",
        enabled: true,
        target_ref: id,
        source_turn_ref: id,
      },
    ],
  });
}
describe("同一件选稿", () => {
  it("可以看第四稿，只改第二稿，暂缓不带同名的独立写法", () => {
    const first = draft("1"),
      second = draft("2"),
      third = draft("3"),
      fourth = draft("4");
    const book = new DraftBook([first, second, third, fourth, draft("5", "separate")]);
    const reading = { viewing: "4", base: "2" };
    const view = book.active(reading)!;
    expect(view.viewed).toBe(fourth);
    expect(reviewRequest(view.base, DraftPurpose.revise, [4, 6])).toMatchObject({
      candidate_ref: "artifact:2",
      byte_range: [8, 14],
    });
    const pause = book.focus(reading);
    expect(pause?.target_ref).toBe("4");
    expect(pause?.review?.base_id).toBe("2");
    expect(pause?.review?.also.map((a) => a.target_ref)).toEqual(["1", "2", "3"]);
    expect(book.focus(reading, true)?.review).toEqual({ base_id: "4", also: [] });
  });
  it("原取舍已变的旧稿仍可切作底稿，原样采用须重新讨论", () => {
    const old = draft("1");
    old.available_actions.push({
      action_type: "discuss_candidate", action_id: "revisit", target_ref: "1",
      source_turn_ref: "1", enabled: true, discussion_reason: "work_decision_changed",
    });
    const current = draft("3");
    current.available_actions.push({
      action_type: "accept", action_id: "use", target_ref: "3",
      source_turn_ref: "3", enabled: true,
    });
    const book = new DraftBook([old, draft("2"), current]);
    const preview = book.active({ viewing: "1", base: "3" })!;
    expect(preview.base.artifact_id).toBe("3");
    expect(preview.canChoose).toBe(true);
    expect(preview.notice).toContain("继续改");
    const other = book.active({ viewing: "3", base: "1" })!;
    expect(other.notice).toBeNull();
    expect(preview.rights.actions.accept).toBeUndefined();
    expect(preview.rights.actions.discuss?.target_ref).toBe("1");
    const chosen = book.active({ viewing: "1", base: "1" })!;
    expect(chosen.editable).toBe(true);
    expect(chosen.canChoose).toBe(false);
    expect(reviewRequest(chosen.base, DraftPurpose.revise).candidate_ref).toBe("artifact:1");
  });
  it("分开决定仍能对照原稿，只暂缓本次选中的范围", () => {
    const a = { ...draft("1"), draft_origin: "artifact:1" };
    const b = { ...draft("2", "independent"), draft_origin: a.draft_origin };
    const book = new DraftBook([a, b]);
    const reading = { viewing: "2", base: "1" };
    expect(book.active(reading)?.versions).toEqual([a, b]);
    expect(book.focus(reading)?.review).toEqual({ base_id: "2", also: [] });
  });
  it("手改采纳后原稿与实际正文仍能分开回查，不能再按原件提交", () => {
    const entry = AdoptionInboxEntrySchema.parse({
      ...draft("4"),
      adoption_status: "EDITED_ACCEPTED",
      edited_content: "手改后。",
      available_actions: [],
    });
    const book = new DraftBook([entry]);
    const view = book.active({ viewing: "4", base: "4" })!;
    expect(view.original).toBe("秤。\r\n布。");
    expect(view.rights.body).toBe("手改后。");
    expect(view.editable).toBe(false);
    const review = new DraftBook([entry, draft("5")]).active({ viewing: "4", base: "5" })!;
    expect(review.canChoose).toBe(false);
    expect(book.current).toEqual([]);
  });
  it("两个修改点分别看到原话、新写法和上下文，不丢空行", () => {
    const before = "针脚。\r\n\r\n认得。\n这布，我要了。\n走了。";
    const after = "针脚。\r\n\r\n空的他还看。\n这布，我要了。\n回头。";
    const changes = compareDrafts(before, after);
    expect(changes[0]).toEqual({
      leading: "针脚。\r\n",
      before: "\r\n认得。\n",
      after: "\r\n空的他还看。\n",
      trailing: "这布，我要了。\n",
    });
    expect(changes[1].after).toBe("回头。");
    expect(compareDrafts(before, before)).toEqual([]);
  });
});
