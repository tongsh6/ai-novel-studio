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
  payload: { body: "雪落无声。" },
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
