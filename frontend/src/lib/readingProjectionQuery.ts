// Design: docs/design/07-workbench-ui-contract.md §2.6; UI44 §3–4.
import { queryOptions } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { getToc, getChapterContent } from "./socket";
import { READING } from "./copy";
import { workFactQuery, workFactsKey } from "./works";

export const workTocQuery = (channel: Channel | null, workId: string | null) =>
  workFactQuery(channel, workId, "toc", getToc);

export function readingContentQuery(
  channel: Channel | null,
  workId: string | null,
  chapterIds: string[] | null,
) {
  return queryOptions({
    queryKey: [...workFactsKey(workId), "reading-content", chapterIds],
    enabled: Boolean(channel && workId && chapterIds),
    staleTime: Infinity,
    retry: false,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
    queryFn: async ({ signal }) => {
      if (!channel || !workId || !chapterIds) throw new Error(READING.connectionRequired);
      const entries = await Promise.all(
        chapterIds.map(async (chapterId) => {
          const content = await getChapterContent(channel, chapterId);
          return [
            chapterId,
            { ...content, scenes: content.scenes.filter((scene) => scene.content.trim()) },
          ] as const;
        }),
      );
      signal.throwIfAborted();
      return Object.fromEntries(entries);
    },
  });
}
