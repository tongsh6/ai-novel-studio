import { apiBaseUrl } from "./env";
import { parseIncomingTurnResult, type WireTurnResult } from "./turnResultWire";
import { infiniteQueryOptions, type QueryClient } from "@tanstack/react-query";
import { QuestionWaitSchema,type QuestionWait, AdoptionInboxEntrySchema, type AdoptionInboxEntry, type AuthorEdit } from "./schemas";
import { WORKBENCH } from "./copy";

export interface WorkSessionDto {
  id: string;
  work_id: string;
  title: string;
  summary: string | null;
  status: "ACTIVE" | "EXITED" | "ARCHIVED";
  source_session_ref: string | null;
  source_turn_ref: string | null;
  last_opened_at: string | null;
  updated_at: string | null;
  inserted_at: string | null;
}

export interface SessionTranscriptEntry {
  id: string;
  session_id?: string;
  turn_id: string;
  role: "user" | "assistant" | "system";
  text: string;
  submission_id?: string | null;
  author_adoption_intent?: {
    candidate_ref: string;
    source_turn_ref: string;
    action_id: string;
    action_type: "accept" | "edit_then_accept" | "discuss_candidate";
    author_edit?: AuthorEdit;
  } | null;
  agent_run_id?: string | null;
  turn_result: Record<string, unknown> | null;
  inserted_at?: string | null;
}

export interface SessionTranscriptPageInfo {
  limit: number;
  returned_count: number;
  has_more_before: boolean;
  has_more_after?: boolean;
  around_turn_id?: string | null;
  before_id: string | null;
  after_id: string | null;
}

export interface SessionSearchHit {
  session_id: string;
  session_title: string | null;
  turn_id: string;
  role: string;
  snippet: string;
  inserted_at: string | null;
}

export interface WorkCreationOverview {
  title: string;
  genre: string | null;
  profile_configured: boolean;
  volumes: number;
  volume_positions: number;
  chapters: number;
  chapter_positions: number;
  unknown_volume_positions: number;
  chapters_with_prose: number;
  characters: number;
  memory_items: number;
}

export interface WorkspaceSessionSnapshot extends WorkspaceSessionTranscriptPage {
  work_overview: WorkCreationOverview;
  open_author_question_turn_results: WireTurnResult[];
  question_wait?:QuestionWait|null;
  deliveries?: AdoptionInboxEntry[];
  inbox_pending_adoptions: AdoptionInboxEntry[];
  inbox_resolved_adoptions: AdoptionInboxEntry[];
}

export interface WorkspaceSessionTranscriptPage {
  work_id: string;
  session: WorkSessionDto;
  read_only: boolean;
  transcript: SessionTranscriptEntry[];
  transcript_page: SessionTranscriptPageInfo;
}

export interface ChatMessageFromTranscript {
  interactionId: string;
  sessionId?: string | null;
  clientMessageId?: string;
  role: "user" | "assistant";
  text: string;
  turnId?: string | null;
  agentRunId?: string | null;
  turnResult?: WireTurnResult;
}

export interface CreateWorkSessionInput {
  title?: string;
  summary?: string;
  source_session_ref?: string;
  source_turn_ref?: string;
}

function url(path: string): string {
  return `${apiBaseUrl}${path}`;
}

function resumeSessionPath(workId: string): string {
  return `/api/works/${encodeURIComponent(workId)}/sessions/resume`;
}

function searchSessionHitsPath(workId: string, query: string): string {
  const params = new URLSearchParams();
  if (query.trim()) params.set("query", query.trim());
  const suffix = params.toString();
  return `/api/works/${encodeURIComponent(workId)}/sessions/search_hits${suffix ? `?${suffix}` : ""}`;
}

function searchSessionsPath(workId: string, query: string): string {
  const params = new URLSearchParams();
  if (query.trim()) params.set("query", query.trim());
  const suffix = params.toString();
  return `/api/works/${encodeURIComponent(workId)}/sessions${suffix ? `?${suffix}` : ""}`;
}

function sessionSnapshotPath(
  workId: string,
  sessionId: string,
  aroundTurnId?: string | null,
): string {
  const path = `/api/works/${encodeURIComponent(workId)}/sessions/${encodeURIComponent(sessionId)}`;
  return aroundTurnId ? `${path}?around_turn_id=${encodeURIComponent(aroundTurnId)}` : path;
}

function sessionTranscriptPagePath(
  workId: string,
  sessionId: string,
  options: { beforeId?: string | null; limit?: number } = {},
): string {
  const params = new URLSearchParams();
  if (options.beforeId) params.set("before_id", options.beforeId);
  if (options.limit) params.set("limit", String(options.limit));
  const suffix = params.toString();
  return `/api/works/${encodeURIComponent(workId)}/sessions/${encodeURIComponent(sessionId)}/transcript${suffix ? `?${suffix}` : ""}`;
}

function createSessionPath(workId: string): string {
  return `/api/works/${encodeURIComponent(workId)}/sessions`;
}

function archiveSessionPath(workId: string, sessionId: string): string {
  return `/api/works/${encodeURIComponent(workId)}/sessions/${encodeURIComponent(sessionId)}/archive`;
}

export async function resolveActiveSession(workId: string): Promise<WorkSessionDto> {
  const res = await fetch(url(resumeSessionPath(workId)));
  if (!res.ok) throw new Error(`resolveActiveSession failed: HTTP ${res.status}`);
  return ((await res.json()) as { active_session: WorkSessionDto }).active_session;
}

async function getSessionSnapshot(
  workId: string,
  sessionId: string,
  aroundTurnId?: string | null,
  signal?: AbortSignal,
): Promise<WorkspaceSessionSnapshot> {
  const res = await fetch(url(sessionSnapshotPath(workId, sessionId, aroundTurnId)), { signal });
  if (!res.ok) throw new Error(`getSessionSnapshot failed: HTTP ${res.status}`);
  const snapshot = (await res.json()) as WorkspaceSessionSnapshot;
  return {
    ...snapshot,
    question_wait:QuestionWaitSchema.nullish().parse(snapshot.question_wait),
    open_author_question_turn_results:snapshot.open_author_question_turn_results.map(parseIncomingTurnResult),
    ...(snapshot.deliveries
      ? { deliveries: snapshot.deliveries.map((entry) => AdoptionInboxEntrySchema.parse(entry)) }
      : {}),
    inbox_pending_adoptions: snapshot.inbox_pending_adoptions.map((entry) =>
      AdoptionInboxEntrySchema.parse(entry),
    ),
    inbox_resolved_adoptions: snapshot.inbox_resolved_adoptions.map((entry) =>
      AdoptionInboxEntrySchema.parse(entry),
    ),
  };
}

async function getSessionTranscriptPage(
  workId: string,
  sessionId: string,
  options: { beforeId?: string | null; limit?: number } = {},
  signal?: AbortSignal,
): Promise<WorkspaceSessionTranscriptPage> {
  const res = await fetch(url(sessionTranscriptPagePath(workId, sessionId, options)), { signal });
  if (!res.ok) throw new Error(`getSessionTranscriptPage failed: HTTP ${res.status}`);
  return (await res.json()) as WorkspaceSessionTranscriptPage;
}

export async function searchSessions(
  workId: string,
  query: string,
  signal?: AbortSignal,
): Promise<WorkSessionDto[]> {
  const res = await fetch(url(searchSessionsPath(workId, query)), { signal });
  if (!res.ok) throw new Error(`searchSessions failed: HTTP ${res.status}`);
  const data = (await res.json()) as { sessions: WorkSessionDto[] };
  return data.sessions ?? [];
}

export async function searchSessionHits(
  workId: string,
  query: string,
  signal?: AbortSignal,
): Promise<SessionSearchHit[]> {
  const res = await fetch(url(searchSessionHitsPath(workId, query)), { signal });
  if (!res.ok) throw new Error(`searchSessionHits failed: HTTP ${res.status}`);
  const data = (await res.json()) as { hits: SessionSearchHit[] };
  return data.hits ?? [];
}

export async function createWorkSession(
  workId: string,
  input: CreateWorkSessionInput = {},
): Promise<WorkSessionDto> {
  const res = await fetch(url(createSessionPath(workId)), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(input),
  });
  if (!res.ok) throw new Error(`createWorkSession failed: HTTP ${res.status}`);
  const data = (await res.json()) as { session: WorkSessionDto };
  return data.session;
}

export async function archiveWorkSession(
  workId: string,
  sessionId: string,
): Promise<WorkSessionDto> {
  const res = await fetch(url(archiveSessionPath(workId, sessionId)), {
    method: "POST",
    headers: { "Content-Type": "application/json" },
  });
  if (!res.ok) throw new Error(`archiveWorkSession failed: HTTP ${res.status}`);
  const data = (await res.json()) as { session: WorkSessionDto };
  return data.session;
}

export function transcriptToChatMessages(
  entries: SessionTranscriptEntry[],
): ChatMessageFromTranscript[] {
  return entries
    .filter((entry) => entry.role === "user" || entry.role === "assistant")
    .map((entry) => ({
      interactionId: entry.id,
      sessionId: entry.session_id ?? null,
      clientMessageId: entry.submission_id ?? undefined,
      role: entry.role as "user" | "assistant",
      text: entry.author_adoption_intent?.author_edit
        ? entry.text + "\n\n" + WORKBENCH.submittedEdit(entry.author_adoption_intent.author_edit)
        : entry.text,
      turnId: entry.turn_id,
      agentRunId: entry.agent_run_id ?? null,
      turnResult: entry.turn_result ? parseIncomingTurnResult(entry.turn_result) : undefined,
    }));
}

// The newest (or explicitly searched) page carries the current session and
// work-wide adoption facts. Older pages are the same ordered record projection,
// not a second mutable history. Infinite Query recomputes the cursor chain.
export function sessionFactsKey(workId: string | null, sessionId?: string | null) {
  return sessionId === undefined
    ? (["session-facts", workId] as const)
    : (["session-facts", workId, sessionId] as const);
}

export function sessionFactsQuery(
  workId: string | null,
  sessionId: string | null,
  aroundTurnId: string | null,
  subscribed: boolean,
) {
  return infiniteQueryOptions({
    queryKey: [...sessionFactsKey(workId, sessionId), aroundTurnId],
    enabled: subscribed && Boolean(workId && sessionId),
    initialPageParam: null as string | null,
    queryFn: ({
      pageParam,
      signal,
    }): Promise<WorkspaceSessionSnapshot | WorkspaceSessionTranscriptPage> => {
      if (!workId || !sessionId) throw new Error("missing session scope");
      return pageParam === null
        ? getSessionSnapshot(workId, sessionId, aroundTurnId, signal)
        : getSessionTranscriptPage(workId, sessionId, { beforeId: pageParam }, signal);
    },
    getNextPageParam: (page) =>
      page.transcript_page.has_more_before
        ? (page.transcript_page.before_id ?? undefined)
        : undefined,
    staleTime: Infinity,
    retry: false,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
  });
}

// invalidateQueries alone may keep an initial fetch that has no cached data.
// Explicit cancellation makes a notification during a read start a new read
// after the actual commit, including the very first page.
export async function refreshSessionFacts(client: QueryClient, workId: string): Promise<void> {
  const filter = { queryKey: sessionFactsKey(workId) };
  await client.cancelQueries(filter);
  await client.invalidateQueries(filter);
}

export function sessionFactsView(
  pages: (WorkspaceSessionSnapshot | WorkspaceSessionTranscriptPage)[] = [],
) {
  const head = pages[0];
  const snapshot = head && "inbox_pending_adoptions" in head ? head : null;
  const adoptionsByInteraction = new Map<string, AdoptionInboxEntry[]>();
  const draftSources = new Map<string, AdoptionInboxEntry>();
  const allEntries = snapshot?.deliveries ?? [
    ...(snapshot?.inbox_pending_adoptions ?? []),
    ...(snapshot?.inbox_resolved_adoptions ?? []),
  ];
  for (const entry of allEntries) {
    const entries = adoptionsByInteraction.get(entry.source_interaction_id) ?? [];
    draftSources.set("artifact:" + entry.artifact_id, entry);
    entries.push(entry);
    adoptionsByInteraction.set(entry.source_interaction_id, entries);
  }
  for (const entries of adoptionsByInteraction.values()) {
    entries.sort((a, b) => a.artifact_id.localeCompare(b.artifact_id));
  }
  return {
    snapshot,
    messages: transcriptToChatMessages([...pages].reverse().flatMap((page) => page.transcript)),
    pendingAdoptions: allEntries.filter((entry) => entry.adoption_status === "TENTATIVE"),
    adoptionsByInteraction,
    draftSources,
  };
}
