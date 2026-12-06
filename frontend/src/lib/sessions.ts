import { apiBaseUrl } from "./env";
import { parseIncomingTurnResult, type WireTurnResult } from "./turnResultWire";
import { sameMessageIdentity } from "./messageRenderKey";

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
  id?: string;
  session_id?: string;
  turn_id: string;
  role: "user" | "assistant" | "system";
  text: string;
  submission_id?: string | null;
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

export interface WorkspaceResumeSnapshot {
  work: {
    id: string;
    title: string;
    genre: string | null;
    status: string;
    updated_at: string | null;
    inserted_at: string | null;
  };
  active_session: WorkSessionDto;
  sessions: WorkSessionDto[];
  transcript: SessionTranscriptEntry[];
  transcript_page: SessionTranscriptPageInfo;
  pending_adoptions: Record<string, unknown>[];
  pending_adoption_turn_results?: WireTurnResult[];
  open_author_question_turn_results?: WireTurnResult[];
  resolved_adoptions: Record<string, unknown>[];
  inbox_pending_adoptions?: Record<string, unknown>[];
  inbox_pending_adoption_turn_results?: WireTurnResult[];
  inbox_resolved_adoptions?: Record<string, unknown>[];
}

export interface WorkspaceSessionSnapshot {
  work: WorkspaceResumeSnapshot["work"];
  session: WorkSessionDto;
  read_only: boolean;
  transcript: SessionTranscriptEntry[];
  transcript_page: SessionTranscriptPageInfo;
  pending_adoptions: Record<string, unknown>[];
  pending_adoption_turn_results?: WireTurnResult[];
  open_author_question_turn_results?: WireTurnResult[];
  resolved_adoptions: Record<string, unknown>[];
  inbox_pending_adoptions?: Record<string, unknown>[];
  inbox_pending_adoption_turn_results?: WireTurnResult[];
  inbox_resolved_adoptions?: Record<string, unknown>[];
}

export interface WorkspaceSessionTranscriptPage {
  work_id: string;
  session: WorkSessionDto;
  read_only: boolean;
  transcript: SessionTranscriptEntry[];
  transcript_page: SessionTranscriptPageInfo;
}

export interface ChatMessageFromTranscript {
  interactionId?: string;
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

export function resumeSessionPath(workId: string): string {
  return `/api/works/${encodeURIComponent(workId)}/sessions/resume`;
}

export function searchSessionHitsPath(workId: string, query: string): string {
  const params = new URLSearchParams();
  if (query.trim()) params.set("query", query.trim());
  const suffix = params.toString();
  return `/api/works/${encodeURIComponent(workId)}/sessions/search_hits${suffix ? `?${suffix}` : ""}`;
}

export function searchSessionsPath(workId: string, query: string): string {
  const params = new URLSearchParams();
  if (query.trim()) params.set("query", query.trim());
  const suffix = params.toString();
  return `/api/works/${encodeURIComponent(workId)}/sessions${suffix ? `?${suffix}` : ""}`;
}

export function sessionSnapshotPath(workId: string, sessionId: string): string {
  return `/api/works/${encodeURIComponent(workId)}/sessions/${encodeURIComponent(sessionId)}`;
}

export function sessionTranscriptPagePath(
  workId: string,
  sessionId: string,
  options: { beforeId?: string | null; aroundTurnId?: string | null; limit?: number } = {},
): string {
  const params = new URLSearchParams();
  if (options.beforeId) params.set("before_id", options.beforeId);
  if (options.aroundTurnId) params.set("around_turn_id", options.aroundTurnId);
  if (options.limit) params.set("limit", String(options.limit));
  const suffix = params.toString();
  return `/api/works/${encodeURIComponent(workId)}/sessions/${encodeURIComponent(sessionId)}/transcript${suffix ? `?${suffix}` : ""}`;
}

export function createSessionPath(workId: string): string {
  return `/api/works/${encodeURIComponent(workId)}/sessions`;
}

export function archiveSessionPath(workId: string, sessionId: string): string {
  return `/api/works/${encodeURIComponent(workId)}/sessions/${encodeURIComponent(sessionId)}/archive`;
}

export function pendingAdoptionTurnResults(
  snapshot: Pick<
    WorkspaceResumeSnapshot,
    "pending_adoption_turn_results" | "inbox_pending_adoption_turn_results"
  >,
): WireTurnResult[] {
  const selected =
    snapshot.inbox_pending_adoption_turn_results ?? snapshot.pending_adoption_turn_results;
  return (selected ?? []).map(parseIncomingTurnResult);
}

export function snapshotPendingAdoptions<T = Record<string, unknown>>(
  snapshot: Pick<WorkspaceResumeSnapshot, "pending_adoptions" | "inbox_pending_adoptions">,
): T[] {
  return (snapshot.inbox_pending_adoptions ?? snapshot.pending_adoptions ?? []) as T[];
}

export function snapshotResolvedAdoptions<T = Record<string, unknown>>(
  snapshot: Pick<WorkspaceResumeSnapshot, "resolved_adoptions" | "inbox_resolved_adoptions">,
): T[] {
  return (snapshot.inbox_resolved_adoptions ?? snapshot.resolved_adoptions ?? []) as T[];
}

export function openAuthorQuestionTurnResults(
  snapshot: Pick<WorkspaceResumeSnapshot, "open_author_question_turn_results">,
): WireTurnResult[] {
  return (snapshot.open_author_question_turn_results ?? []).map(parseIncomingTurnResult);
}

export async function resumeWorkspace(workId: string): Promise<WorkspaceResumeSnapshot> {
  const res = await fetch(url(resumeSessionPath(workId)));
  if (!res.ok) throw new Error(`resumeWorkspace failed: HTTP ${res.status}`);
  return (await res.json()) as WorkspaceResumeSnapshot;
}

export async function getSessionSnapshot(
  workId: string,
  sessionId: string,
): Promise<WorkspaceSessionSnapshot> {
  const res = await fetch(url(sessionSnapshotPath(workId, sessionId)));
  if (!res.ok) throw new Error(`getSessionSnapshot failed: HTTP ${res.status}`);
  return (await res.json()) as WorkspaceSessionSnapshot;
}

export async function getSessionTranscriptPage(
  workId: string,
  sessionId: string,
  options: { beforeId?: string | null; aroundTurnId?: string | null; limit?: number } = {},
): Promise<WorkspaceSessionTranscriptPage> {
  const res = await fetch(url(sessionTranscriptPagePath(workId, sessionId, options)));
  if (!res.ok) throw new Error(`getSessionTranscriptPage failed: HTTP ${res.status}`);
  return (await res.json()) as WorkspaceSessionTranscriptPage;
}

export async function searchSessions(workId: string, query: string): Promise<WorkSessionDto[]> {
  const res = await fetch(url(searchSessionsPath(workId, query)));
  if (!res.ok) throw new Error(`searchSessions failed: HTTP ${res.status}`);
  const data = (await res.json()) as { sessions: WorkSessionDto[] };
  return data.sessions ?? [];
}

export async function searchSessionHits(
  workId: string,
  query: string,
): Promise<SessionSearchHit[]> {
  const res = await fetch(url(searchSessionHitsPath(workId, query)));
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
      text: entry.text,
      turnId: entry.turn_id,
      agentRunId: entry.agent_run_id ?? null,
      turnResult: entry.turn_result ? parseIncomingTurnResult(entry.turn_result) : undefined,
    }));
}

export function prependTranscriptMessages(
  older: ChatMessageFromTranscript[],
  current: ChatMessageFromTranscript[],
): ChatMessageFromTranscript[] {
  const deduped = older.filter((item) => !current.some((cur) => sameMessageIdentity(item, cur)));
  return [...deduped, ...current];
}
