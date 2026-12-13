import { describe, it, expect } from "vitest";
import { CharacterIndex, TextLocation, MentionResults } from "../people";
import { AdoptionInboxEntrySchema, PersonSchema, type MentionPage } from "../schemas";

const profile = (id: string, name: string, aliases: string[] = []) =>
  PersonSchema.parse({
    id,
    name,
    aliases,
    role: "渡口的人",
    summary: "只写入已确认的内容。",
    narrative_role: "SUPPORTING",
  });
function draft(id: string, name: string, target?: string) {
  return AdoptionInboxEntrySchema.parse({
    artifact_id: id,
    artifact_type: "character_seed",
    title: name,
    adoption_status: "TENTATIVE",
    requires_adoption: true,
    decision_group_ref: "artifact:" + id,
    source_interaction_id: "row",
    source_session_id: "session",
    source_turn_ref: "turn",
    source_delivered_at: "2026-12-13T10:00:00Z",
    available_actions: [],
    payload: target
      ? {
          mode: "revise",
          summary: "后来的改稿",
          revision: {
            before: { name },
            target_name: name,
            basis: { kind: "character", ref: "character:" + target },
          },
        }
      : { mode: "create", name, summary: "尚未采纳的构想" },
  });
}
describe("人物页中的姓名、设定与稿件", () => {
  const author = { id: "a", name: "沈砚", preview: "他一直给父亲寄信。", count: 2 };
  it("开写前就能按姓名找到对话设定，不需要先采纳小传", () => {
    const index = new CharacterIndex([], [], [], [author]);
    expect(index.find("沈")).toEqual([author]);
    expect(index.find("柳")).toEqual([]);
    expect(index.people).toEqual([author]);
    expect(index.size).toBe(1);
    expect(index.clues).toEqual([]);
  });
  it("小传前后按编号接续，两位同名人物只展示各自的稿件", () => {
    const other = { ...author, id: "b", preview: "他三十六岁回乡。" };
    const entry = draft("bio", "沈二郎");
    const bio = {
      ...entry,
      payload: {
        ...entry.payload,
        profile_for: { ref: "character:a", name: "沈砚", preview: author.preview },
      },
    };
    const before = new CharacterIndex([], [bio], [], [author, other]);
    expect(before.find("沈砚")).toEqual([author, other]);
    expect(before.forCharacter("a")).toEqual([bio]);
    expect(before.forCharacter("b")).toEqual([]);
    expect(before.forName("沈二郎")).toEqual([]);
    const renamed = profile("a", "沈二郎");
    const after = new CharacterIndex([renamed], [bio], [], [author, other]);
    expect(after.find("沈砚")).toEqual([other]);
    expect(after.find("沈二郎")).toEqual([renamed]);
    expect(after.size).toBe(2);
    expect(after.forCharacter("a")).toEqual([bio]);
  });
  it("设定、同名稿与同名人物独立，一项撤销后只保留仍有来源的入口", () => {
    const proposal = draft("one", "沈砚");
    const before = new CharacterIndex([], [proposal], [], [author]);
    expect(before.clues).toEqual([]);
    expect(before.forName("沈砚")).toEqual([proposal]);
    const profiles = [profile("a", "沈砚"), profile("b", "沈砚")];
    const shared = new CharacterIndex(profiles, [proposal], [], [author]);
    expect(shared.find("沈砚")).toEqual(profiles);
    expect(shared.size).toBe(2);
    expect(shared.forCharacter("a")).toEqual([]);
    expect(shared.discovered("")).toEqual([]);
    const after = new CharacterIndex([], [proposal], [], []);
    expect(after.size).toBe(0);
    expect(after.clues).toEqual(["沈砚"]);
  });
  it("同一字样只给一个查找入口，四份未定稿仍能独立找到，不能成为小传", () => {
    const drafts = ["a", "b", "c", "d"].map((id) => draft(id, "沈砚"));
    const other = { ...drafts[0], artifact_id: "unrelated", artifact_type: "world_setting" };
    const index = new CharacterIndex(
      [profile("li", "柳三娘"), profile("chen", "陈树生")],
      [...drafts, other],
    );
    expect(index.people).toHaveLength(2);
    expect(index.people.map((p) => p.name)).toEqual(["柳三娘", "陈树生"]);
    expect(index.clues).toEqual(["沈砚"]);
    expect(index.forName("沈砚")).toEqual(drafts);
    expect(index.forName("沈")).toEqual([]);
    expect(index.find("沈砚")).toEqual([]);
  });
  it("按已确认身份关联修订；同名、已定别名与姓名线索不替代身份", () => {
    const a = profile("a", "老陈", ["陈师傅"]),
      b = profile("b", "老陈");
    const first = draft("one", "老陈", "a"),
      unnamed = draft("two", "老陈");
    const index = new CharacterIndex([a, b], [first, unnamed]);
    expect(index.find(" 老陈 ")).toEqual([a, b]);
    expect(index.find("陈师傅")).toEqual([a]);
    expect(index.find("")).toEqual([a, b]);
    expect(index.forCharacter("a")).toEqual([first]);
    expect(index.forCharacter("b")).toEqual([]);
    expect(index.forName("老陈")).toEqual([unnamed]);
    expect(index.clues).toEqual([]);
    expect(index.size).toBe(2);
  });
});
describe("人物选段", () => {
  it("一次整理能找到没有小传的姓名，补小传后不新增第二行，也不认定同名归属", () => {
    const note = {
      name: "沈砚",
      event: "他收起了旧信。",
      quote: "沈砚收起了旧信。",
      chapter_id: "c",
      source_hash: "v",
      title: "潮线",
      position_label: "第1章",
      ref: "passage:1",
      ordinal: 2,
    };
    const other = {
      ...note,
      name: "柳娘子",
      event: "有人唤她",
      quote: "柳娘子！",
      ref: "passage:2",
    };
    const stored = new CharacterIndex([], [draft("A", "沈砚")], [note, other]);
    expect(stored.discovered("沈")).toEqual(["沈砚"]);
    expect(stored.clues).toEqual([]);
    expect(stored.passages("沈砚")).toEqual([note]);
    expect(stored.passages("柳三娘")).toEqual([]);
    const both = new CharacterIndex(
      [],
      [],
      [note],
      [{ id: "a", name: "沈砚", preview: "他从没拆信。", count: 1 }],
    );
    expect(both.discovered("")).toEqual([]);
    expect(both.size).toBe(1);
    expect(both.passages("沈砚")).toEqual([note]);
    const known = new CharacterIndex([profile("id", "沈砚")], [], [note, other]);
    expect(known.discovered("")).toEqual(["柳娘子"]);
    expect(known.people).toHaveLength(1);
    expect(known.size).toBe(2);
    expect(stored.size).toBe(2);
    expect(known.passages("沈砚")).toEqual([note]);
  });
});
describe("从原文命中定位", () => {
  const body = {
    id: "a",
    work_id: "w",
    content: "🛶沈砚\n\n她说：沈砚。沈砚抬头。",
    source_hash: "h",
    title: "归",
    reachable: true,
    word_count: 12,
    has_prose: true,
    position_label: "第一章",
  };
  it("按当前版本定位选中处，跨空行、相邻命中和非 BMP 字符仍可回查", () => {
    const first = TextLocation.first(
      {
        chapter_id: "a",
        source_hash: "h",
        count: 3,
        preview: "沈砚",
        position_label: "第1章",
        title: "归",
      },
      "沈砚",
    );
    expect(first.ordinal).toBe(0);
    expect(first.step(1).ordinal).toBe(1);
    expect(first.step(1).step(-1).ordinal).toBe(0);
    expect(first.step(1).resolve({ ...body, content: "前沈砚后沈砚" })).toMatchObject({
      before: "前沈砚后",
      after: "",
    });
    expect(first.step(2).resolve({ ...body, content: "沈砚" })).toBeNull();
    const last = new TextLocation("a", "h", "沈砚", 2);
    expect(first.resolve(body)).toMatchObject({ line: 0, before: "🛶", match: "沈砚", after: "" });
    expect(last.resolve(body)).toMatchObject({
      line: 2,
      before: "她说：沈砚。",
      match: "沈砚",
      after: "抬头。",
    });
    expect(last.resolve({ ...body, source_hash: "new" })).toBeNull();
    expect(last.resolve({ ...body, id: "b" })).toBeNull();
    expect(last.resolve({ ...body, reachable: false })).toBeNull();
    expect(last.resolve({ ...body, content: "沈砚。" })).toBeNull();
    expect(last.resolve(undefined)).toBeNull();
    expect(
      new TextLocation("a", "h", "沈砚", 1).resolve({ ...body, content: "沈砚沈砚" }),
    ).toMatchObject({ before: "沈砚", match: "沈砚", after: "" });
  });
  it("按已查范围解释零命中，后页到达前不能当全书已查完", () => {
    const page: MentionPage = {
      work_id: "w",
      query: "柳娘子",
      total_chapters: 21,
      scanned: 20,
      hits: [],
      next: { offset: 20, version: "v" },
    };
    expect(new MentionResults([page])).toMatchObject({
      count: 0,
      scanned: 20,
      total: 21,
      complete: false,
    });
    const last = {
      ...page,
      scanned: 21,
      hits: [
        {
          chapter_id: "c",
          title: "谢",
          position_label: "第21章",
          count: 2,
          preview: "柳娘子",
          source_hash: "hash",
        },
      ],
      next: null,
    };
    expect(new MentionResults([page, last])).toMatchObject({
      count: 2,
      scanned: 21,
      total: 21,
      complete: true,
      hits: last.hits,
    });
  });
});
