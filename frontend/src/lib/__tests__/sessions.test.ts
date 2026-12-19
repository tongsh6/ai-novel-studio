import { afterEach, describe, it, expect, vi } from "vitest";
import { InfiniteQueryObserver, QueryClient } from "@tanstack/react-query";
import {
  resolveActiveSession,
  searchSessionHits,
  sessionFactsQuery,
  sessionFactsView,
  sessionFactsKey,
  refreshSessionFacts,
  type SessionTranscriptEntry,
  type WorkspaceSessionSnapshot,
  type WorkspaceSessionTranscriptPage,
} from "../sessions";

const session = {
  id: "s1",
  work_id: "w1",
  title: "第一章讨论",
  status: "ACTIVE" as const,
  summary: null,
  source_session_ref: null,
  source_turn_ref: null,
  last_opened_at: null,
  updated_at: null,
  inserted_at: null,
};
const row = (
  id: string,
  text: string,
  role: "user" | "assistant" = "user",
): SessionTranscriptEntry => ({
  id,
  session_id: "s1",
  turn_id: "t" + id,
  role,
  text,
  turn_result: null,
});

function snapshot(
  entries: SessionTranscriptEntry[],
  before: string | null = null,
): WorkspaceSessionSnapshot {
  return {
    work_id: "w1",
    session,
    read_only: false,
    transcript: entries,
    transcript_page: {
      limit: 30,
      returned_count: entries.length,
      has_more_before: before !== null,
      before_id: before,
      after_id: entries.at(-1)?.id ?? null,
    },
    work_overview: {
      title: "测试作品",
      genre: null,
      profile_configured: false,
      volumes: 0,
      volume_positions: 0,
      chapters: 0,
      chapter_positions: 0,
      unknown_volume_positions: 0,
      chapters_with_prose: 0,
      characters: 0,
      memory_items: 0,
    },
    open_author_question_turn_results: [],
    deliveries: [],
  };
}

function response(data: unknown): Response {
  return new Response(JSON.stringify(data), { headers: { "Content-Type": "application/json" } });
}

afterEach(() => vi.unstubAllGlobals());

describe("session facts: authoritative subscribed reads", () => {
  it("重开讨论保留手改原句和逐处修改的顺序，不外露内部编号", () => {
    const intent = {
      candidate_ref: "artifact:prose",
      source_turn_ref: "turn:source",
      action_id: "discuss_candidate:prose",
      action_type: "discuss_candidate" as const,
    };
    const selected = sessionFactsView([
      snapshot([
        {
          ...row("1", "带着修改讨论"),
          author_adoption_intent: {
            ...intent,
            author_edit: { edited_content: "雨落在她袖口。\n\n她回过头。" },
          },
        },
        {
          ...row("2", "带着修改讨论"),
          author_adoption_intent: {
            ...intent,
            author_edit: {
              edited_items: [
                { item_id: "unseen-1", body: "桥下有灯。" },
                { item_id: "unseen-2", body: "" },
              ],
            },
          },
        },
      ]),
    ]);
    const [sentence, changes] = selected.messages;
    expect(sentence.text).toContain("雨落在她袖口。\n\n她回过头。");
    expect(changes.text).toContain("修改内容 1\n桥下有灯。\n\n修改内容 2\n（删除分隔）");
    expect(changes.text).not.toContain("unseen");
  });

  it("reads active session, anchored history and search through the actual API consumers", async () => {
    const client = new QueryClient();
    const hit = {
      session_id: "s1",
      session_title: session.title,
      turn_id: "t1",
      role: "assistant",
      snippet: "伏笔",
      inserted_at: null,
    };
    const fetcher = vi.fn((path: string) => {
      if (path.endsWith("/api/works/w1/sessions/resume"))
        return Promise.resolve(response({ active_session: session }));
      if (path.endsWith("/api/works/w1/sessions/s1?around_turn_id=t1"))
        return Promise.resolve(response(snapshot([row("1", "伏笔", "assistant")])));
      if (path.endsWith("/api/works/w1/sessions/search_hits?query=%E4%BC%8F%E7%AC%94"))
        return Promise.resolve(response({ hits: [hit] }));
      throw new Error("unexpected session request: " + path);
    });
    vi.stubGlobal("fetch", fetcher);
    try {
      expect(await resolveActiveSession("w1")).toEqual(session);
      const data = await client.fetchInfiniteQuery(sessionFactsQuery("w1", "s1", "t1", true));
      expect(sessionFactsView(data.pages).messages.map((m) => m.text)).toEqual(["伏笔"]);
      expect(await searchSessionHits("w1", "伏笔")).toEqual([hit]);
    } finally {
      client.clear();
    }
  });

  it("does not read before subscription, and reads newly committed replies on rejoin", async () => {
    const client = new QueryClient();
    let persisted = snapshot([row("1", "作者要求")]);
    const fetcher = vi.fn(() => Promise.resolve(response(persisted)));
    vi.stubGlobal("fetch", fetcher);
    const options = (subscribed: boolean) => sessionFactsQuery("w1", "s1", null, subscribed);
    const observer = new InfiniteQueryObserver(client, options(false));
    const unsubscribe = observer.subscribe(() => {});
    try {
      expect(fetcher).not.toHaveBeenCalled();
      observer.setOptions(options(true));
      await observer.refetch();
      expect(
        sessionFactsView(observer.getCurrentResult().data?.pages).messages.map((m) => m.text),
      ).toEqual(["作者要求"]);

      observer.setOptions(options(false));
      persisted = snapshot([row("1", "作者要求"), row("2", "离开期间完成的回复", "assistant")]);
      await client.cancelQueries({ queryKey: sessionFactsKey("w1") });
      await client.invalidateQueries({ queryKey: sessionFactsKey("w1"), refetchType: "none" });
      observer.setOptions(options(true));
      await observer.refetch();
      expect(
        sessionFactsView(observer.getCurrentResult().data?.pages).messages.map((m) => m.text),
      ).toEqual(["作者要求", "离开期间完成的回复"]);
    } finally {
      unsubscribe();
      client.clear();
    }
  });

  it("cancels an initial stale read when a committed result is announced, without duplicating history", async () => {
    const client = new QueryClient();
    let finishOld!: (result: Response) => void;
    let firstSignal: AbortSignal | null | undefined;
    const staleRead = new Promise<Response>((resolve) => {
      finishOld = resolve;
    });
    const persisted = snapshot([row("1", "先前的要求"), row("2", "正式回复", "assistant")]);
    const fetcher = vi.fn((_url: RequestInfo | URL, init?: RequestInit) => {
      if (fetcher.mock.calls.length === 1) {
        firstSignal = init?.signal;
        return staleRead;
      }
      return Promise.resolve(response(persisted));
    });
    vi.stubGlobal("fetch", fetcher);
    const observer = new InfiniteQueryObserver(client, sessionFactsQuery("w1", "s1", null, true));
    const unsubscribe = observer.subscribe(() => {});
    try {
      expect(fetcher).toHaveBeenCalledTimes(1);
      await refreshSessionFacts(client, "w1");
      expect(firstSignal?.aborted).toBe(true);
      expect(fetcher).toHaveBeenCalledTimes(2);
      finishOld(response(snapshot([row("1", "先前的要求")])));
      await staleRead;
      await Promise.resolve();
      expect(
        sessionFactsView(observer.getCurrentResult().data?.pages).messages.map(
          (m) => m.interactionId,
        ),
      ).toEqual(["1", "2"]);
      await refreshSessionFacts(client, "w1");
      const view = sessionFactsView(observer.getCurrentResult().data?.pages);
      expect(view.messages.map((message) => message.interactionId)).toEqual(["1", "2"]);
      expect(view.messages[1].text).toBe("正式回复");
      expect(view.pendingAdoptions).toEqual([]);
    } finally {
      unsubscribe();
      client.clear();
    }
  });

  it("reads earlier pages by actual row identity and recomputes them from the same query on refresh", async () => {
    const client = new QueryClient();
    let latest = snapshot([row("2", "第二句"), row("3", "第三句", "assistant")], "2");
    const older: WorkspaceSessionTranscriptPage = {
      work_id: "w1",
      session,
      read_only: false,
      transcript: [row("1", "第一句")],
      transcript_page: {
        limit: 30,
        returned_count: 1,
        has_more_before: false,
        before_id: "1",
        after_id: "1",
      },
    };
    const fetcher = vi.fn((path: string) =>
      Promise.resolve(response(path.includes("before_id=2") ? older : latest)),
    );
    vi.stubGlobal("fetch", fetcher);
    const observer = new InfiniteQueryObserver(client, sessionFactsQuery("w1", "s1", null, true));
    const unsubscribe = observer.subscribe(() => {});
    try {
      await observer.refetch();
      await observer.fetchNextPage();
      expect(fetcher.mock.calls.some(([path]) => path.endsWith("/api/works/w1/sessions/s1"))).toBe(
        true,
      );
      expect(
        fetcher.mock.calls.some(([path]) =>
          path.endsWith("/api/works/w1/sessions/s1/transcript?before_id=2"),
        ),
      ).toBe(true);
      expect(
        sessionFactsView(observer.getCurrentResult().data?.pages).messages.map((m) => m.text),
      ).toEqual(["第一句", "第二句", "第三句"]);
      latest = snapshot([...latest.transcript, row("4", "最新回复", "assistant")], "2");
      await refreshSessionFacts(client, "w1");
      expect(
        sessionFactsView(observer.getCurrentResult().data?.pages).messages.map(
          (m) => m.interactionId,
        ),
      ).toEqual(["1", "2", "3", "4"]);
    } finally {
      unsubscribe();
      client.clear();
    }
  });
});
