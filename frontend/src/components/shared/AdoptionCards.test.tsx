import { describe, it, expect, vi } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";
import { createElement } from "react";
import { AdoptionCards } from "./AdoptionCards";
import type { AdoptionInboxEntry } from "../../lib/schemas";

const candidate: AdoptionInboxEntry = {
  artifact_id: "art-1",
  artifact_type: "prose_fragment",
  title: "第一章 寒夜",
  adoption_status: "TENTATIVE",
  requires_adoption: true,
  source_interaction_id: "row-1",
  source_session_id: "session-1",
  source_turn_ref: "turn-1",
  payload: { mode: "create", body: "雪落无声。" },
  available_actions: [
    {
      action_id: "real-accept",
      action_type: "accept",
      enabled: true,
      source_turn_ref: "turn-1",
      target_ref: "art-1",
    },
  ],
};

function markup(entries: AdoptionInboxEntry[], readOnly = false, compact = false) {
  return renderToStaticMarkup(
    createElement(AdoptionCards, { entries, readOnly, compact, onAction: vi.fn() }),
  );
}

describe("AdoptionCards", () => {
  it("only offers actual available author actions, in both discussion and archive", () => {
    for (const compact of [false, true]) {
      const html = markup([candidate], false, compact);
      expect(html).toContain("雪落无声。");
      expect(html).toContain("待采纳");
      expect(html).toContain("<button");
      expect(html).not.toContain("修改后采纳");
      expect(html).not.toContain("舍弃");
      expect(markup([{ ...candidate, available_actions: [] }], false, compact)).not.toContain(
        "<button",
      );
      expect(markup([candidate], true, compact)).not.toContain("<button");
    }
  });

  it("discloses exact local changes without exposing machine coordinates", () => {
    const local: AdoptionInboxEntry = {
      ...candidate,
      payload: {
        mode: "replace_segments",
        base_hash: "internal-base",
        items: [
          {
            item_id: "hidden-item-1",
            scene_seq: 1,
            target_segment_refs: ["hidden-source"],
            before: "旧句一。",
            body: "新句一。",
          },
          {
            item_id: "hidden-item-2",
            scene_seq: 2,
            target_segment_refs: ["hidden-source-2"],
            before: "旧句二。",
            body: "新句二。",
          },
        ],
      },
    };
    for (const compact of [false, true]) {
      const html = markup([local], false, compact);
      expect(html).toContain("只替换下列原文区间，其他正文保持不变。");
      for (const value of ["旧句一。", "新句一。", "旧句二。", "新句二。"])
        expect(html).toContain(value);
      expect(html).not.toContain("internal-base");
      expect(html).not.toContain("hidden-source");
      expect(html).not.toContain("hidden-item");
    }
    const resolved = markup([
      {
        ...local,
        adoption_status: "EDITED_ACCEPTED",
        edited_items: [
          { item_id: "hidden-item-1", body: "作者新句。" },
          { item_id: "hidden-item-2", body: "新句二。" },
        ],
        available_actions: [],
      },
    ]);
    expect(resolved).toContain("作者新句。");
    expect(resolved).not.toContain("新句一。");
    expect(resolved).not.toContain("<button");
  });

  it("displays the actual author edit after resolution, with no further decision buttons", () => {
    const html = markup([
      {
        ...candidate,
        adoption_status: "EDITED_ACCEPTED",
        edited_content: "作者亲笔定稿。",
        available_actions: [],
      },
    ]);
    expect(html).toContain("修改后已采纳");
    expect(html).toContain("作者亲笔定稿。");
    expect(html).not.toContain("雪落无声。");
    expect(html).not.toContain("<button");
  });
});
