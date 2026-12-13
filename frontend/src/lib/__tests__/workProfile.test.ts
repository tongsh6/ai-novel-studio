import { describe, expect, it } from "vitest";
import { ProfileDraft, ProfileSections } from "../workProfile";
import { ProfileKey, WorkProfileSchema } from "../schemas";

const book = WorkProfileSchema.parse({
  id: "a",
  title: "雾渡",
  revision: 2,
  genre: "悬疑",
  pen_name: null,
  style_summary: null,
  tone_preference: null,
  tags: null,
  synopsis: null,
  planned_volumes: null,
  target_length: 60000,
  serial_form: null,
  writing_status: null,
  main_goal: null,
  premise: null,
  theme: null,
  core_selling_point: null,
  target_reader: null,
  has_main_outline: false,
  has_cover: false,
  status: "TENTATIVE",
  updated_at: "2026-12-13T01:00:00Z",
  last_created_at: null,
  available_actions: [{ action_type: "edit_work_profile", action_id: "given", revision: 2 }],
});
describe("作品概览直接编辑", () => {
  it("按所见资料生成差异，空值可明确移除，原值不跟着输入变化", () => {
    const start = ProfileDraft.begin(ProfileSections.basic, book, null);
    expect(start.changed).toBe(false);
    expect(start.write(ProfileKey.genre, "民俗").changed).toBe(true);
    const draft = start
      .write(ProfileKey.genre, "")
      .write(ProfileKey.synopsis, "第一行\n第二行")
      .write(ProfileKey.title, " 雾渡 ");
    expect(draft.changed).toBe(true);
    expect(draft.fields()).toEqual({ genre: null, synopsis: "第一行\n第二行" });
    expect(draft.action).toEqual(book.available_actions[0]);
    expect(draft.value(ProfileKey.synopsis)).toBe("第一行\n第二行");
    expect(start.value(ProfileKey.genre)).toBe("悬疑");
    expect(start.value(ProfileKey.pen_name)).toBe("");
    expect(start.write(ProfileKey.title, "   ").valid).toBe(false);
    expect(start.write(ProfileKey.title, "字".repeat(121)).valid).toBe(false);
    expect(start.write(ProfileKey.title, "字".repeat(120)).valid).toBe(true);
  });
  it("只编辑规划数值，不把实际字数、空值或小数当成目标", () => {
    const plan = ProfileDraft.begin(ProfileSections.plan, book, null);
    for (const text of ["0", "-1", "2.5", "十", "1e5", "9007199254740992"])
      expect(plan.write(ProfileKey.planned_volumes, text).valid).toBe(false);
    expect(
      plan.write(ProfileKey.planned_volumes, "2").write(ProfileKey.target_length, "").fields(),
    ).toEqual({ planned_volumes: 2, target_length: null });
    expect(plan.write(ProfileKey.target_length, "60000").changed).toBe(false);
    expect(plan.write(ProfileKey.planned_volumes, "1").valid).toBe(true);
  });
  it("核对新版只带回作者改过的值，不覆盖另外保存的资料和封面", () => {
    const draft = ProfileDraft.begin(ProfileSections.basic, book, "old").write(
      ProfileKey.pen_name,
      "南岸",
    );
    const newer = {
      ...book,
      revision: 3,
      genre: "推理",
      available_actions: [{ ...book.available_actions[0], action_id: "current", revision: 3 }],
    };
    const reviewed = draft.review(newer, "updated");
    expect(reviewed.action.action_id).toBe("current");
    expect(reviewed.cover).toBe("updated");
    expect(reviewed.stale(newer)).toBe(false);
    expect(reviewed.value(ProfileKey.genre)).toBe("推理");
    expect(reviewed.fields()).toEqual({ pen_name: "南岸" });
    expect(draft.withCover(null).review(newer, "updated").fields()).toEqual({
      pen_name: "南岸",
      cover: null,
    });
    expect(draft.write(ProfileKey.pen_name, "  ").changed).toBe(false);
    expect(draft.section).toBe(ProfileSections.basic);
    const target = ProfileDraft.begin(ProfileSections.plan, book, "old");
    expect(target.withCover(null).fields()).toEqual({});
    expect(target.value(ProfileKey.target_length)).toBe("60000");
    expect(target.write(ProfileKey.target_length, ".2").valid).toBe(false);
    expect(target.write(ProfileKey.target_length, "   ").valid).toBe(true);
    expect(target.write(ProfileKey.target_length, "0").valid).toBe(false);
    expect(target.write(ProfileKey.planned_volumes, " 1 ").valid).toBe(true);
  });
  it("替换或移除封面只提交封面差异，讨论方向不携带它", () => {
    const draft = ProfileDraft.begin(ProfileSections.basic, book, "data:image/png;base64,AA==");
    expect(draft.withCover(null).fields()).toEqual({ cover: null });
    expect(draft.withCover("new").fields()).toEqual({ cover: "new" });
    expect(draft.withCover(draft.cover).changed).toBe(false);
    const direction = ProfileDraft.begin(ProfileSections.direction, book, null).write(
      ProfileKey.theme,
      "记忆",
    );
    expect(direction.fields()).toEqual({ theme: "记忆" });
    expect(direction.stale(book)).toBe(false);
    expect(direction.stale({ ...book, revision: 3 })).toBe(true);
    expect(direction.action.revision).toBe(2);
  });
});
