import { describe, it, expect, vi } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { createElement } from "react";
import { ArchiveDrawer } from "../../components/archive/ArchiveDrawer";
import type { Channel } from "phoenix";
import type { TocData, TocChapter, StructureCorrectionAction } from "../schemas";
import { workTocQuery } from "../readingProjectionQuery";
import { workFactsKey, workProfileQuery } from "../works";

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
          pendingDecisionCount: 1,
          pendingAdoptions: [
            {
              artifact_id: "art-1",
              decision_group_ref: "artifact:art-1",
              artifact_type: "prose_fragment",
              title: "第一章候选",
              adoption_status: "TENTATIVE",
              requires_adoption: true,
              payload: { body: "正文预览" },
              source_interaction_id: "row-1",
              source_session_id: "session-1",
              source_turn_ref: "turn-1",
              source_delivered_at: "2026-12-11T04:32:49.109729Z",
              available_actions: [],
            },
          ],
          adoptionReady: true,
          structureActionsReady: false,
          pendingActionKey: null,
          onAdoption: vi.fn(),
        }),
      ),
    );

    expect(html).toContain("作品档案");
    expect(html).toContain("目录");
    expect(html).toContain("人物");
    expect(html).toContain("设定与伏笔");
    expect(html).toContain("创作决策 · 待选 1");
  });

  it("没有待选时仍能找到创作决策，避免用零掩盖已定取舍", () => {
    const html = renderToStaticMarkup(
      createElement(
        QueryClientProvider,
        { client: new QueryClient() },
        createElement(ArchiveDrawer, {
          channel: null,
          workId: "w1",
          pendingAdoptions: [],
          pendingDecisionCount: 0,
          adoptionReady: true,
          structureActionsReady: false,
          pendingActionKey: null,
        }),
      ),
    );
    expect(html).toContain(">创作决策</button>");
    expect(html).not.toContain("待选 0");
  });

  it("offers only the actual directory action and does not infer permission from an empty body", () => {
    const client = new QueryClient({ defaultOptions: { queries: { retry: false } } });
    const channel = {} as Channel;
    const action: StructureCorrectionAction = {
      action_id: "actual-correction",
      action_type: "remove_empty_chapter",
      target_ref: "chapter:c1",
      work_id: "w1",
      payload: { slot_ref: "slot:chapter:p1", owner_ref: "volume:v1", binding_revision: 1 },
    };
    const chapter: TocChapter = {
      id: "c1",
      slot_ref: "slot:chapter:p1",
      volume_ref: "volume:v1",
      occupancy: "occupied",
      title: "空章",
      position_label: "第1章",
      seq: 1,
      local_seq: 1,
      chapter_seq_complete: true,
      word_count: 0,
      has_prose: false,
      summary: null,
      plan_text: "",
      available_actions: [action],
    };
    const toc: TocData = {
      work_id: "w1",
      work_title: "作品",
      total_word_count: 0,
      known_chapter_positions: 2,
      unknown_volume_positions: 0,
      volumes: [
        {
          id: "v1",
          slot_ref: "slot:volume:v1",
          occupancy: "occupied",
          children_known: true,
          title: "卷",
          position_label: "第1卷",
          seq: 1,
          blueprint_text: "",
          chapters: [
            chapter,
            {
              ...chapter,
              id: "c2",
              slot_ref: "slot:chapter:p2",
              title: "另一空章",
              seq: 2,
              local_seq: 2,
              position_label: "第2章",
              available_actions: [],
            },
          ],
        },
      ],
    };
    client.setQueryData(workTocQuery(channel, "w1").queryKey, toc);
    const facts = workFactsKey("w1");
    const profile = {
      id: "w1",
      title: "渡口",
      status: "TENTATIVE",
      revision: 1,
      updated_at: "2026-12-13T09:00:00Z",
      genre: null,
      pen_name: null,
      synopsis: null,
      style_summary: null,
      tags: null,
      writing_status: null,
      premise: null,
      theme: null,
      main_goal: null,
      core_selling_point: null,
      target_reader: null,
      tone_preference: null,
      last_created_at: null,
      has_main_outline: false,
      has_cover: false,
      available_actions: [],
    };
    client.setQueryData([...facts, "stats"], { volumes: 1, words_total: 0 });
    client.setQueryData(workProfileQuery(channel, "w1", null).queryKey, {
      ...profile,
      planned_volumes: 3,
      target_length: 160000,
      serial_form: "短篇连作",
    });
    const markup = (ready: boolean) =>
      renderToStaticMarkup(
        createElement(
          QueryClientProvider,
          { client },
          createElement(ArchiveDrawer, {
            channel,
            workId: "w1",
            pendingAdoptions: [],
            pendingDecisionCount: 0,
            adoptionReady: true,
            structureActionsReady: ready,
            pendingActionKey: null,
            onCorrectChapter: vi.fn(),
          }),
        ),
      );
    const live = markup(true);
    expect(live).toContain("预计 3 卷，已有 1 卷");
    expect(live).toContain("目标 160,000 字，正文 0 字");
    expect(live).toContain("短篇连作");
    expect(live).toContain("另一空章");
    expect(live.match(/移出目录/g)).toHaveLength(1);
    client.setQueryData(workProfileQuery(channel, "w1", null).queryKey, {
      ...profile,
      planned_volumes: null,
      target_length: null,
      serial_form: null,
    });
    const unplanned = markup(false);
    expect(unplanned).not.toContain("移出目录");
    expect(unplanned).not.toContain("预计");
    expect(unplanned).not.toContain("目标");
    client.clear();
  });
});
