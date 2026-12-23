import { describe, it, expect } from "vitest";
import {
  compareDrafts,
  comparisonOrder,
  versions,
  manuscript,
  label,
  canQuote,
  materialReference,
  availableMaterial,
} from "../manuscript";
import { candidateBody } from "../candidateDecision";
import { AdoptionInboxEntrySchema, UserMessageSubmissionSchema } from "../schemas";

function draft(id: string, group = "first") {
  return AdoptionInboxEntrySchema.parse({
    artifact_id: id,
    artifact_type: "prose_fragment",
    title: "秤",
    draft_number: Number(id),
    draft_origin: group,
    pending: true,
    outcome: null,
    source_session_id: "s",
    source_turn_ref: id,
    source_interaction_id: id,
    source_delivered_at: "2026-12-14T00:00:00Z",
    payload: { body: "秤。\r\n布。" },
    available_actions: [],
  });
}
describe("对话里的原稿", () => {
  it("已知章序与稿件题名独立显示，不从题名推断真实位置", () => {
    const draftEntry = {
      ...draft("1"),
      title: "第三章",
      payload: { body: "秤。", chapter_seq: 1, chapter_seq_complete: true },
    };
    expect(label(draftEntry, false)).toContain("章位：第1章 · 第三章");
    expect(
      label(
        {
          ...draftEntry,
          title: "新章名",
          editable_chapter_title: "新章名",
          payload: { ...draftEntry.payload, scene_title: "第三章" },
        },
        false,
      ),
    ).not.toContain("第三章");
    expect(
      label(
        { ...draftEntry, payload: { ...draftEntry.payload, chapter_seq_complete: false } },
        false,
      ),
    ).not.toContain("章位");
  });

  it("从任一稿打开对照都按稿号展示，切换阅读对象不会颠倒改动", () => {
    const first = draft("1");
    const second = draft("2");
    expect(comparisonOrder(first, second)).toEqual([first, second]);
    expect(comparisonOrder(second, first)).toEqual([first, second]);
  });
  it("同名原件不串组，换稿不重写已选的引用，选区按原件 UTF-8 字节保存", () => {
    const first = draft("1"),
      second = draft("2"),
      other = draft("3", "other");
    const sources = new Map(
      [second, first, other].map((entry) => ["artifact:" + entry.artifact_id, entry]),
    );
    const ref = materialReference(second, [4, 6]);
    expect(versions(first, sources)).toEqual([first, second]);
    expect(ref).toEqual({ source_turn_ref: "2", candidate_ref: "artifact:2", byte_range: [8, 14] });
    expect(availableMaterial(ref, sources)).toEqual(second);
    expect(availableMaterial({ ...ref, source_turn_ref: "1" }, sources)).toBeUndefined();
    expect(materialReference(first)).not.toHaveProperty("byte_range");
  });
  it("主输入和恢复投递以这次手改的 UTF-8 字节定位选段，原件保持不变", () => {
    const original = draft("1");
    const edit = "🌙\n青瓷纽扣。";
    const material = materialReference(original, [3, 5], edit);
    const sent = UserMessageSubmissionSchema.parse({
      turn_id: "t",
      work_id: "w",
      session_id: "s",
      created_at: "now",
      text: "只改这两个字。",
      material,
    });
    expect(sent.material).toEqual({
      candidate_ref: "artifact:1",
      source_turn_ref: "1",
      byte_range: [5, 11],
      edited_content: edit,
    });
    expect(manuscript(original)).toBe("秤。\r\n布。");
  });
  it("只改新章章名时投递完整原文，标题不占正文选段的字节", () => {
    const original = draft("1");
    const entry = { ...original, editable_chapter_title: "秤" };
    const body = manuscript(entry);
    const material = materialReference(entry, [4, 6], body, "半斤");
    const sent = UserMessageSubmissionSchema.parse({
      turn_id: "t",
      work_id: "w",
      session_id: "s",
      created_at: "now",
      text: "看看我改的标题。",
      material,
    });
    expect(sent.material).toEqual({
      candidate_ref: "artifact:1",
      source_turn_ref: "1",
      byte_range: [8, 14],
      edited_content: "秤。\r\n布。",
      edited_chapter_title: "半斤",
    });
    expect(materialReference(entry, undefined, body, "秤")).toEqual(materialReference(entry));
    expect(materialReference(original, undefined, body, "半斤")).toEqual(
      materialReference(original),
    );
  });
  it("手改采纳后原稿与实际正文仍能分开回查，不能再按原件提交", () => {
    const entry = AdoptionInboxEntrySchema.parse({
      ...draft("4"),
      pending: false,
      outcome: "edited_accepted",
      edited_content: "手改后。",
      available_actions: [],
    });
    expect(manuscript(entry)).toBe("秤。\r\n布。");
    expect(candidateBody(entry)).toBe("手改后。");
    expect(canQuote(entry)).toBe(false);
  });
  it("两个修改点分别看到原话、新写法和上下文，不丢空行", () => {
    const before = "针脚。\r\n\r\n认得。\n这布，我要了。\n走了。";
    const after = "针脚。\r\n\r\n空的他还看。\n这布，我要了。\n回头。";
    const changes = compareDrafts(before, after);
    expect(changes[0]).toEqual({
      leading: "针脚。\r\n\r\n",
      before: "认得。\n",
      after: "空的他还看。\n",
      trailing: "这布，我要了。\n",
    });
    expect(changes[1].after).toBe("回头。");
    expect(compareDrafts(before, before)).toEqual([]);
    expect(compareDrafts("甲\n\n乙", "甲\n\n\n乙")).toEqual([
      { leading: "甲\n\n", before: "", after: "\n", trailing: "乙" },
    ]);
  });
});
