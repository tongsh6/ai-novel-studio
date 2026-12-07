import { describe, it, expect, vi } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { createElement } from "react";
import { ArchiveDrawer } from "../../components/archive/ArchiveDrawer";

describe("ArchiveDrawer", () => {
  it("renders archive tabs and pending adoption count badge", () => {
    const queryClient = new QueryClient({
      defaultOptions: { queries: { retry: false } },
    });

    const html = renderToStaticMarkup(
      createElement(
        QueryClientProvider,
        { client: queryClient },
        createElement(ArchiveDrawer, {
          channel: null,
          workId: "w1",
          pendingAdoptions: [
            {
              artifact_id: "art-1",
              artifact_type: "prose_fragment",
              title: "第一章候选",
              adoption_status: "TENTATIVE",
              requires_adoption: true,
              payload: { body: "正文预览" },
              source_interaction_id: "row-1",
              source_session_id: "session-1",
              source_turn_ref: "turn-1",
              available_actions: [],
            },
          ],
          adoptionReady: true,
          pendingActionKey: null,
          onAdoption: vi.fn(),
        }),
      ),
    );

    expect(html).toContain("作品档案");
    expect(html).toContain("目录");
    expect(html).toContain("人物");
    expect(html).toContain("设定与伏笔");
    expect(html).toContain("待采纳 (1)");
  });
});
