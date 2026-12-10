import { describe, expect, it } from "vitest";
import {
  formatWordCount,
  normalizeReadingToc,
  readingChapterContent,
  readingWorkTitle,
} from "../readingProjection";
import { TocDataSchema, type ChapterContent, type TocChapter, type TocData } from "../schemas";

const chapter = {
  id: "c1",
  slot_ref: "slot:chapter:p1",
  volume_ref: "volume:v1",
  occupancy: "occupied",
  title: "as_42",
  position_label: "卷内第1章（全书章号未确定）",
  seq: 1,
  local_seq: 1,
  chapter_seq_complete: false,
  word_count: 100,
  has_prose: true,
  available_actions: [],
  summary: null,
  plan_text: "",
} satisfies TocChapter;

const emptyPosition = {
  ...chapter,
  id: null,
  slot_ref: "slot:chapter:p2",
  occupancy: "empty",
  title: "空章位置",
  position_label: "卷内第2章（全书章号未确定）",
  seq: 2,
  local_seq: 2,
  word_count: 0,
  has_prose: null,
} satisfies TocChapter;

const unwritten = {
  ...chapter,
  id: "c3",
  slot_ref: "slot:chapter:p3",
  title: "回家",
  position_label: "卷内第3章（全书章号未确定）",
  seq: 3,
  local_seq: 3,
  word_count: 0,
  has_prose: false,
} satisfies TocChapter;

const toc: TocData = {
  work_id: "w1",
  work_title: "寒夜",
  total_word_count: 100,
  known_chapter_positions: 3,
  unknown_volume_positions: 1,
  volumes: [
    {
      id: null,
      slot_ref: "slot:volume:p0",
      occupancy: "empty",
      children_known: false,
      title: "空卷位置",
      position_label: "第1卷",
      seq: 1,
      blueprint_text: "",
      chapters: [],
    },
    {
      id: "v1",
      slot_ref: "slot:volume:p1",
      occupancy: "occupied",
      children_known: true,
      title: "归途",
      position_label: "第2卷",
      seq: 2,
      blueprint_text: "",
      chapters: [chapter, emptyPosition, unwritten],
    },
  ],
};

describe("current reading projection", () => {
  it("keeps real chapter identity, author titles, authoritative position labels and prose existence", () => {
    const view = normalizeReadingToc(TocDataSchema.parse(toc))!;
    expect(view.totalWordCount).toBe(100);
    expect(view.volumes).toHaveLength(1);
    expect(view.volumes[0].title).toBe("第2卷 归途");
    expect(view.chapters).toEqual([
      { id: "c1", title: "卷内第1章（全书章号未确定） as_42", wordCount: 100, hasProse: true },
      { id: "c3", title: "卷内第3章（全书章号未确定） 回家", wordCount: 0, hasProse: false },
    ]);
    expect(view.volumes[0].chapters).toEqual(view.chapters);
  });

  it("a real zero-word prose chapter is not an empty chapter", () => {
    const occupied = toc.volumes.find((volume) => volume.occupancy === "occupied")!;
    const view = normalizeReadingToc({
      ...toc,
      volumes: [{ ...occupied, chapters: [{ ...chapter, word_count: 0 }] }],
    })!;
    expect(view.chapters[0].wordCount).toBe(0);
    expect(view.chapters[0].hasProse).toBe(true);
  });

  it("distinguishes no projection from a confirmed empty work", () => {
    expect(normalizeReadingToc(null)).toBeNull();
    expect(
      normalizeReadingToc({
        ...toc,
        total_word_count: 0,
        known_chapter_positions: 0,
        unknown_volume_positions: 0,
        volumes: [],
      }),
    ).toEqual({
      totalWordCount: 0,
      volumes: [],
      chapters: [],
    });
  });

  it("reads only actual accepted prose and does not infer placeholder status from an author's title", () => {
    const content: ChapterContent = {
      id: "c1",
      work_id: "w1",
      title: "as_42",
      reachable: true,
      position_label: chapter.position_label,
      word_count: 100,
      has_prose: true,
      scenes: [
        { id: "s1", title: "场景 1", draft_id: "d1", content: "雨落渡口。", has_prose: true },
        { id: "s2", title: "as_42", draft_id: "d2", content: "打开旧账。", has_prose: true },
        { id: "s3", title: "作者保留的符号", draft_id: "d3", content: "\uFEFF", has_prose: true },
        { id: "s4", title: "空白稿", draft_id: "d4", content: "\u0085", has_prose: false },
        { id: "s5", title: "夜巡", draft_id: null, content: "", has_prose: false },
      ],
    };
    const view = normalizeReadingToc(toc)!.chapters[0];
    const result = readingChapterContent(content, view);
    expect(result.title).toBe(view.title);
    expect(result.scenes).toEqual(content.scenes.slice(0, 3));
  });

  it("formats counts without fabricating the count itself", () => {
    expect(formatWordCount(1234)).toBe("1,234 字");
    expect(formatWordCount(0)).toBe("0 字");
  });

  it("preserves the author's work title without interpreting its spelling as state", () => {
    expect(readingWorkTitle("未连接")).toBe("未连接");
    expect(readingWorkTitle("artifact_id")).toBe("artifact_id");
    expect(readingWorkTitle("长夜  无声")).toBe("长夜  无声");
    expect(readingWorkTitle(null)).toBe("当前作品");
  });
});
