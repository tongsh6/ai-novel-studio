import { describe, expect, it } from "vitest";
import { createElement } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { ReadingCanvas } from "../../components/reading/ReadingCanvas";
import { formatWordCount, normalizeReadingToc, readingWorkTitle } from "../readingProjection";
import { ChapterContentSchema, TocDataSchema, type TocChapter, type TocData } from "../schemas";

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

  it("renders the accepted chapter body, not scene metadata or empty-scene placeholders", () => {
    // This body is already composed by the server, including its scene separator.
    const body = "雨落渡口。\n\n【作者正文小标题】\n打开旧账。\n\n\uFEFF";
    const wire = {
      id: "c1",
      work_id: "w1",
      title: "as_42",
      reachable: true,
      source_hash: "source",
      position_label: chapter.position_label,
      word_count: 100,
      has_prose: true,
      content: body,
      scenes: [
        { id: "s1", title: "内部场名甲", draft_id: "d1", content: "雨落渡口。", has_prose: true },
        { id: "s2", title: "空白稿", draft_id: null, content: "", has_prose: false },
        {
          id: "s3",
          title: "内部场名乙",
          draft_id: "d2",
          content: "【作者正文小标题】\n打开旧账。",
          has_prose: true,
        },
        { id: "s4", title: "作者保留的符号", draft_id: "d3", content: "\uFEFF", has_prose: true },
      ],
    };
    const content = ChapterContentSchema.parse(wire);
    const view = normalizeReadingToc(toc)!.chapters[0];
    expect(content.content).toBe(body);
    expect(content).not.toHaveProperty("scenes");
    const html = renderToStaticMarkup(
      createElement(ReadingCanvas, {
        containerRef: { current: null },
        onScroll: () => {},
        chapters: [view],
        chaptersContent: { c1: content },
        contentLoading: false,
        unavailable: false,
        empty: false,
      }),
    );
    expect(html).toContain(view.title);
    expect(html).toContain("雨落渡口。");
    expect(html).toContain("【作者正文小标题】");
    expect(html).toContain("打开旧账。");
    expect(html).toContain("\uFEFF");
    expect(html.indexOf("雨落渡口。")).toBeLessThan(html.indexOf("打开旧账。"));
    expect(html).toMatch(/雨落渡口。<\/div><br\/>/);
    expect(html).not.toContain("<h3");
    expect(html).not.toContain("内部场名甲");
    expect(html).not.toContain("内部场名乙");
    expect(html).not.toContain("空白稿");
    expect(html).not.toContain("该场景暂无");
    expect(ChapterContentSchema.safeParse({ ...wire, content: undefined }).success).toBe(false);
  });

  it("shows only the chapter empty state and preserves accepted zero-count prose", () => {
    const view = { ...normalizeReadingToc(toc)!.chapters[0], wordCount: 0, hasProse: false };
    const base = {
      id: "c1",
      work_id: "w1",
      title: "as_42",
      reachable: true,
      source_hash: "source",
      position_label: chapter.position_label,
      word_count: 0,
      has_prose: false,
      content: "",
      scenes: [{ id: "s1", title: "未写场名", draft_id: null, content: "", has_prose: false }],
    };
    const render = (wire: typeof base) =>
      renderToStaticMarkup(
        createElement(ReadingCanvas, {
          containerRef: { current: null },
          onScroll: () => {},
          chapters: [view],
          chaptersContent: { c1: ChapterContentSchema.parse(wire) },
          contentLoading: false,
          unavailable: false,
          empty: false,
        }),
      );
    const empty = render(base);
    expect(empty).toContain("本章尚无已采纳正文");
    expect(empty).not.toContain("未写场名");
    const punctuation = render({ ...base, has_prose: true, content: "……" });
    expect(punctuation).toContain("……");
    expect(punctuation).not.toContain("本章尚无已采纳正文");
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
