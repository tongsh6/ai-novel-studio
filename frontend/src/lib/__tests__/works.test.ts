import { afterEach, describe, expect, it, vi } from "vitest";
import { QueryClient, QueryObserver } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import {
  discardWork,
  ensureInitialWork,
  renameWork,
  reloadWorks,
  worksQuery,
  refreshWorkFacts,
  type WorkDto,
} from "../works";
import { workTocQuery, readingContentQuery } from "../readingProjectionQuery";
import { useAppStore } from "../store";

const work = (id: string): WorkDto => ({
  id,
  title: id,
  genre: null,
  status: "TENTATIVE",
  revision: 1,
  updated_at: null,
  inserted_at: null,
});

afterEach(() => vi.unstubAllGlobals());

describe("work lifecycle API", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
  });

  it("renames a work through PATCH /api/works/:id", async () => {
    const renamed = { work: { ...work("work/1"), title: "灵源纪元", revision: 2 } };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(renamed),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(renameWork("work/1", { title: "灵源纪元", revision: 1 })).resolves.toEqual(
      renamed.work,
    );

    expect(fetchMock).toHaveBeenCalledWith(expect.stringContaining("/api/works/work%2F1"), {
      method: "PATCH",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title: "灵源纪元", revision: 1 }),
    });
  });

  it("ensures the startup work through the idempotent endpoint", async () => {
    const ensured = { work: { ...work("work-start"), title: "未命名作品" } };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(ensured),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(ensureInitialWork({ title: "未命名作品" })).resolves.toEqual(ensured.work);

    expect(fetchMock).toHaveBeenCalledWith(expect.stringContaining("/api/works/ensure-initial"), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title: "未命名作品" }),
    });
  });

  it("safely discards a work through POST /api/works/:id/discard", async () => {
    const discarded = { work: { ...work("work-1"), status: "DISCARDED", revision: 2 } };
    const fetchMock = vi.fn().mockResolvedValue({
      ok: true,
      json: vi.fn().mockResolvedValue(discarded),
    });
    vi.stubGlobal("fetch", fetchMock);

    await expect(discardWork("work-1", { revision: 1 })).resolves.toEqual(discarded.work);

    expect(fetchMock).toHaveBeenCalledWith(expect.stringContaining("/api/works/work-1/discard"), {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ revision: 1 }),
    });
  });
});

describe("shared work facts", () => {
  it("work list and title consumers share one authoritative cache after a rename", async () => {
    const client = new QueryClient();
    let persisted = [work("w1")];
    const fetcher = vi.fn(() =>
      Promise.resolve(new Response(JSON.stringify({ works: persisted }))),
    );
    vi.stubGlobal("fetch", fetcher);
    const first = new QueryObserver(client, worksQuery());
    const second = new QueryObserver(client, worksQuery());
    const stopFirst = first.subscribe(() => {});
    const stopSecond = second.subscribe(() => {});
    try {
      await client.fetchQuery(worksQuery());
      expect(fetcher).toHaveBeenCalledTimes(1);
      expect(first.getCurrentResult().data).toEqual([work("w1")]);
      persisted = [{ ...work("w1"), title: "作者新书名", revision: 2 }];
      await reloadWorks(client);
      expect(first.getCurrentResult().data).toEqual(persisted);
      expect(second.getCurrentResult().data).toEqual(persisted);
      expect(fetcher).toHaveBeenCalledTimes(2);
    } finally {
      stopFirst();
      stopSecond();
      client.clear();
    }
  });

  it("archive and reading use the same directory, and committed changes refresh both", async () => {
    const client = new QueryClient();
    let title = "第一章";
    const requests: string[] = [];
    const channel = {
      push: (event: string) => {
        requests.push(event);
        const reply =
          event === "get_toc"
            ? {
                work_id: "w1",
                work_title: "作品",
                total_word_count: 10,
                known_chapter_positions: 1,
                unknown_volume_positions: 0,
                volumes: [
                  {
                    id: "v1",
                    slot_ref: "slot:volume:vp1",
                    occupancy: "occupied",
                    children_known: true,
                    title: "卷一",
                    position_label: "第1卷",
                    seq: 1,
                    blueprint_text: "",
                    chapters: [
                      {
                        id: "c1",
                        slot_ref: "slot:chapter:cp1",
                        volume_ref: "volume:v1",
                        occupancy: "occupied",
                        title,
                        position_label: "第1章",
                        seq: 1,
                        local_seq: 1,
                        chapter_seq_complete: true,
                        word_count: 10,
                        has_prose: true,
                        available_actions: [],
                        summary: null,
                        plan_text: "",
                      },
                    ],
                  },
                ],
              }
            : {
                id: "c1",
                work_id: "w1",
                title,
                position_label: "第1章",
                reachable: true,
                word_count: 10,
                has_prose: true,
                scenes: [
                  {
                    id: "s1",
                    title: "开场",
                    draft_id: "d1",
                    content: "已采纳正文",
                    has_prose: true,
                  },
                ],
              };
        const chain = {
          receive: (status: string, callback: (value: unknown) => void) => {
            if (status === "ok") callback(reply);
            return chain;
          },
        };
        return chain;
      },
    } as unknown as Channel;
    const archive = new QueryObserver(client, workTocQuery(channel, "w1"));
    const reading = new QueryObserver(client, workTocQuery(channel, "w1"));
    const content = new QueryObserver(client, readingContentQuery(channel, "w1", ["c1"]));
    const off1 = archive.subscribe(() => {});
    const off2 = reading.subscribe(() => {});
    const off3 = content.subscribe(() => {});
    try {
      await client.fetchQuery(workTocQuery(channel, "w1"));
      await client.fetchQuery(readingContentQuery(channel, "w1", ["c1"]));
      expect(requests.filter((x) => x === "get_toc")).toHaveLength(1);
      expect(reading.getCurrentResult().data).toEqual(archive.getCurrentResult().data);
      title = "修改后的章节";
      await refreshWorkFacts(client, "w1");
      expect(requests.filter((x) => x === "get_toc")).toHaveLength(2);
      expect(archive.getCurrentResult().data?.volumes[0].chapters[0].title).toBe(title);
      expect(reading.getCurrentResult().data?.volumes[0].chapters[0].title).toBe(title);
      expect(content.getCurrentResult().data?.c1.title).toBe(title);
      expect(client.getQueryData(workTocQuery(channel, "w2").queryKey)).toBeUndefined();
    } finally {
      off1();
      off2();
      off3();
      client.clear();
    }
  });

  it("navigation stores actual work and chapter identities, not copies of titles", () => {
    const store = useAppStore.getState();
    store.selectWork("w1");
    store.openReading("c3");
    expect(useAppStore.getState()).toMatchObject({
      workId: "w1",
      mode: "reading",
      readingChapterId: "c3",
    });
    store.setMode("workbench");
    store.selectWork("w2");
    expect(useAppStore.getState()).toMatchObject({ workId: "w2", readingChapterId: null });
    store.selectWork(null);
  });
});
