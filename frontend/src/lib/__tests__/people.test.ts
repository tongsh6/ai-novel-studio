import { describe, it, expect } from "vitest";
import { CharacterIndex, TextLocation, MentionResults } from "../people";
import { CharacterPassageSchema, PersonSchema, type MentionPage } from "../schemas";

const profile = (id: string, name: string, aliases: string[] = []) =>
  PersonSchema.parse({
    id,
    name,
    aliases,
    role: "渡口的人",
    summary: "只写入已确认的内容。",
    narrative_role: "SUPPORTING",
  });
describe("人物档案中的真实设定与小传", () => {
  const author = { id: "a", name: "沈砚", preview: "他一直给父亲寄信。", count: 2 };
  it("开写前就能按姓名找到实际对话设定，不需要先确认小传", () => {
    const index = new CharacterIndex([], [], [author]);
    expect(index.find("沈")).toEqual([author]);
    expect(index.find("柳")).toEqual([]);
    expect(index.people).toEqual([author]);
    expect(index.size).toBe(1);
  });
  it("小传前后按编号接续，不合并两个同名身份", () => {
    const other = { ...author, id: "b", preview: "他三十六岁回乡。" };
    const before = new CharacterIndex([], [], [author, other]);
    expect(before.find("沈砚")).toEqual([author, other]);
    const renamed = profile("a", "沈二郎");
    const after = new CharacterIndex([renamed], [], [author, other]);
    expect(after.find("沈砚")).toEqual([other]);
    expect(after.find("沈二郎")).toEqual([renamed]);
    expect(after.size).toBe(2);
  });
  it("同名及已定别名仅供查找，不代替身份", () => {
    const a = profile("a", "老陈", ["陈师傅"]),
      b = profile("b", "老陈");
    const index = new CharacterIndex([a, b]);
    expect(index.find(" 老陈 ")).toEqual([a, b]);
    expect(index.find("陈师傅")).toEqual([a]);
    expect(index.find("")).toEqual([a, b]);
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
      quote_ordinal: 2,
    };
    const other = {
      ...note,
      name: "柳娘子",
      event: "有人唤她",
      quote: "柳娘子！",
      ref: "passage:2",
    };
    const stored = new CharacterIndex([], [note, other]);
    expect(stored.discovered("沈")).toEqual(["沈砚"]);
    expect(stored.passages("沈砚")).toEqual([note]);
    expect(stored.passages("柳三娘")).toEqual([]);
    const both = new CharacterIndex(
      [],
      [note],
      [{ id: "a", name: "沈砚", preview: "他从没拆信。", count: 1 }],
    );
    expect(both.discovered("")).toEqual([]);
    expect(both.size).toBe(1);
    expect(both.passages("沈砚")).toEqual([note]);
    const known = new CharacterIndex([profile("id", "沈砚")], [note, other]);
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
  it("语义归属的言行段不含姓名时，仍定位同版本的准确原句", () => {
    const chapter = { ...body, content: "柳娘走进院子。\n她锁了门。\n阿禾望向远处。\n她锁了门。" };
    const note = {
      ref: "passage:1",
      name: "阿禾",
      event: "阿禾锁门。",
      quote: "她锁了门。",
      anchor_quote: "阿禾望向远处。",
      chapter_id: "a",
      source_hash: "h",
      quote_ordinal: 1,
      title: "归",
      position_label: "第一章",
    };
    const other = {
      ...note,
      ref: "passage:2",
      name: "柳娘",
      anchor_quote: "柳娘走进院子。",
      quote_ordinal: 0,
    };
    expect(TextLocation.passage(other).resolve(chapter)).toMatchObject({
      line: 1,
      before: "",
      match: "她锁了门。",
      after: "",
    });
    expect(TextLocation.passage(note).resolve(chapter)).toMatchObject({
      line: 3,
      before: "",
      match: "她锁了门。",
      after: "",
    });
    expect(TextLocation.passage(note).resolve({ ...chapter, source_hash: "new" })).toBeNull();
  });
  it("作者指定未出现于正文的称呼，保留语义归属及原文定位，不自动创建正式人物", () => {
    const chapter = { ...body, content: "阿禾来到后院。\n她锁上门。\n阿禾走到前院。\n她锁上门。" };
    const correction = "后院锁门的是柳娘，不是阿禾。";
    const replaced = CharacterPassageSchema.parse({
      ref: "passage:replacement",
      name: "柳娘",
      source_name: "阿禾",
      event: correction,
      author_correction: correction,
      quote: "她锁上门。",
      anchor_quote: "阿禾来到后院。",
      chapter_id: "a",
      source_hash: "h",
      quote_ordinal: 0,
      title: "归",
      position_label: "第一章",
    });
    const independent = CharacterPassageSchema.parse({
      ...replaced,
      ref: "passage:other",
      name: "阿禾",
      source_name: undefined,
      author_correction: undefined,
      event: "前院锁门。",
      anchor_quote: "阿禾走到前院。",
      quote_ordinal: 1,
    });
    const index = new CharacterIndex([], [replaced, independent]);
    expect(index.people).toEqual([]);
    expect(index.passages("柳娘")).toEqual([replaced]);
    expect(index.passages("阿禾")).toEqual([independent]);
    expect(replaced.author_correction).toBe(correction);
    expect(chapter.content.includes("柳娘")).toBe(false);
    expect(TextLocation.passage(replaced).resolve(chapter)).toMatchObject({
      line: 1,
      match: "她锁上门。",
    });
    expect(TextLocation.passage(independent).resolve(chapter)).toMatchObject({
      line: 3,
      match: "她锁上门。",
    });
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
