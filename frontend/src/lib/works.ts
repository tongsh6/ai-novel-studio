// Design: tasks/slices/v3/VS-09-work-management.md §6 (frontend)
// Contract: backend GET /api/works / POST /api/works (NovelWeb.WorksController)
//
// 作品 API 客户端：list / create / rename / discard / lastOpened（Tauri preference command）。

import { queryOptions, type QueryClient } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { apiBaseUrl } from "./env";
import { getWorkProfile } from "./socket";

export interface WorkDto {
  id: string;
  title: string;
  genre: string | null;
  status: string;
  revision: number;
  updated_at: string | null;
  inserted_at: string | null;
}

function url(path: string): string {
  return `${apiBaseUrl}${path}`;
}

async function listWorks(signal?: AbortSignal): Promise<WorkDto[]> {
  const res = await fetch(url("/api/works"), { signal });
  if (!res.ok) throw new Error(`listWorks failed: HTTP ${res.status}`);
  const body = (await res.json()) as { works: WorkDto[] };
  return body.works;
}

export async function createWork(input: { title: string; genre?: string }): Promise<WorkDto> {
  const res = await fetch(url("/api/works"), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(input),
  });
  if (!res.ok) throw new Error(`createWork failed: HTTP ${res.status}`);
  const body = (await res.json()) as { work: WorkDto };
  return body.work;
}

export async function ensureInitialWork(input: {
  title: string;
  genre?: string;
}): Promise<WorkDto> {
  const res = await fetch(url("/api/works/ensure-initial"), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(input),
  });
  if (!res.ok) throw new Error(`ensureInitialWork failed: HTTP ${res.status}`);
  const body = (await res.json()) as { work: WorkDto };
  return body.work;
}

export async function renameWork(
  id: string,
  input: { title: string; revision?: number },
): Promise<WorkDto> {
  const res = await fetch(url(`/api/works/${encodeURIComponent(id)}`), {
    method: "PATCH",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(input),
  });
  if (!res.ok) throw new Error(`renameWork failed: HTTP ${res.status}`);
  const body = (await res.json()) as { work: WorkDto };
  return body.work;
}

export async function discardWork(id: string, input: { revision?: number } = {}): Promise<WorkDto> {
  const res = await fetch(url(`/api/works/${encodeURIComponent(id)}/discard`), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(input),
  });
  if (!res.ok) throw new Error(`discardWork failed: HTTP ${res.status}`);
  const body = (await res.json()) as { work: WorkDto };
  return body.work;
}

export const worksQuery = () =>
  queryOptions({
    queryKey: ["works"] as const,
    queryFn: ({ signal }) => listWorks(signal),
    staleTime: Infinity,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
    retry: false,
  });

export async function reloadWorks(client: QueryClient): Promise<WorkDto[]> {
  const filter = { queryKey: worksQuery().queryKey };
  await client.cancelQueries(filter);
  await client.invalidateQueries({ ...filter, refetchType: "none" });
  return client.fetchQuery(worksQuery());
}

// Each real work fact has its own cache entry, shared across consumers.
export const workFactsKey = (workId: string | null) => ["work-facts", workId] as const;

export function workFactQuery<T>(
  channel: Channel | null,
  workId: string | null,
  facet: string | readonly (string | null)[],
  read: (channel: Channel, workId: string) => Promise<T>,
) {
  return queryOptions({
    queryKey: [...workFactsKey(workId), ...(typeof facet === "string" ? [facet] : facet)],
    enabled: Boolean(channel && workId),
    staleTime: Infinity,
    retry: false,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
    queryFn: async ({ signal }) => {
      if (!channel || !workId) throw new Error("missing work scope");
      const data = await read(channel, workId);
      signal.throwIfAborted();
      return data;
    },
  });
}

// 作者输入会更新最近创作时间。只刷新这本书的概览，不触发正文和封面的重新读取。
const PROFILE_FACET = "profile";
export function workProfileQuery(
  channel: Channel | null,
  workId: string | null,
  sessionId: string | null,
) {
  return workFactQuery(channel, workId, [PROFILE_FACET, sessionId], getWorkProfile);
}
export function refreshWorkProfile(client: QueryClient, workId: string) {
  return client.invalidateQueries({ queryKey: [...workFactsKey(workId), PROFILE_FACET] });
}

export async function refreshWorkFacts(client: QueryClient, workId: string) {
  const facts = { queryKey: workFactsKey(workId) };
  const works = { queryKey: worksQuery().queryKey };
  await Promise.all([client.cancelQueries(facts), client.cancelQueries(works)]);
  await Promise.all([client.invalidateQueries(facts), client.invalidateQueries(works)]);
}
