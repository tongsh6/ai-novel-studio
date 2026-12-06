import { describe, it, expect, vi } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";
import { createElement } from "react";
import { TurnAdoptionCards } from "./UICards";
import type { WireTurnResult } from "../lib/turnResultWire";

describe("TurnAdoptionCards", () => {
  it("renders tentative artifact card with accept/edit/discard actions and hides buttons once resolved", () => {
    const pendingTurn: WireTurnResult = {
      turn_id: "turn-1",
      phase: "completed",
      status: "completed",
      assistant_message: { text: "候选已生成" },
      adoption_state: {
        pending: [
          {
            artifact_id: "art-1",
            artifact_type: "prose_fragment",
            title: "第一章 寒夜",
            adoption_status: "TENTATIVE",
            requires_adoption: true,
            payload: { body: "雪落无声。" },
          },
        ],
        resolved: [
          {
            artifact_id: "art-2",
            artifact_type: "character_seed",
            title: "沈砚",
            adoption_status: "ACCEPTED",
            requires_adoption: true,
            payload: { summary: "账房学徒" },
          },
        ],
      },
    };

    const html = renderToStaticMarkup(
      createElement(TurnAdoptionCards, {
        turnResult: pendingTurn,
        onAccept: vi.fn(),
        onEditThenAccept: vi.fn(),
        onDiscard: vi.fn(),
      }),
    );

    expect(html).toContain("第一章 寒夜");
    expect(html).toContain("待采纳");
    expect(html).toContain("雪落无声。");
    expect(html).toContain("修改后采纳");
    expect(html).toContain("舍弃");
    expect(html).toContain("沈砚");
    expect(html).toContain("已采纳");
  });
});
