import { Socket, Channel } from "phoenix";
import { isTauri, wsBaseUrl } from "./env";
import {
  UserMessageSubmissionSchema,
  type AgentRunState,
  type AuthorActionResult,
  type UserMessageSubmission,
} from "./schemas";
import type { AgentRuntimeFrame } from "./agentRunStateWire";

export type { AuthorActionResult, UserMessageSubmission } from "./schemas";
export type RunMode = NonNullable<UserMessageSubmission["run_mode"]>;

const DEFAULT_ENDPOINT: string = wsBaseUrl;
export const LLM_TURN_TIMEOUT_MS = 300_000;

export interface ConnectOptions {
  endpoint?: string;
  params?: Record<string, unknown>;
}

export function createSocket(opts: ConnectOptions = {}): Socket {
  return new Socket(opts.endpoint ?? DEFAULT_ENDPOINT, {
    params: opts.params ?? {},
  });
}

export function joinWorkspace(
  socket: Socket,
  topic: string,
  params: { work_id: string; session_id: string },
): Channel {
  return socket.channel(topic, params);
}

export interface PingResult {
  event: "pong";
  echo: Record<string, unknown>;
}

export function ping(channel: Channel, payload: Record<string, unknown>): Promise<PingResult> {
  return new Promise((resolve, reject) => {
    channel
      .push("ping", payload)
      .receive("ok", (response) => resolve(response as PingResult))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("ping timeout")));
  });
}

export interface SendMessageResult {
  received: boolean;
  agent_run_state?: AgentRunState | null;
  runtime_live?: boolean | null;
  turn_id?: string;
  run_id?: string;
  run_mode?: string;
  goal_version?: number;
  resolved_run_id?: string;
  turn_results?: Record<string, unknown>[];
}

export class MessageDeliveryError extends Error {
  readonly kind: "storage" | "transport" | "rejected";
  constructor(kind: "storage" | "transport" | "rejected", message: string) {
    super(message);
    this.kind = kind;
  }
}

export function newUserMessageId(): string {
  return `message_${crypto.randomUUID()}`;
}

export async function saveUserMessage(message: UserMessageSubmission): Promise<void> {
  if (!isTauri) return;
  try {
    const { invoke } = await import("@tauri-apps/api/core");
    await invoke("save_user_message", { message });
  } catch (error) {
    throw new MessageDeliveryError("storage", String(error));
  }
}

export async function pendingUserMessages(
  workId: string,
  sessionId: string,
): Promise<UserMessageSubmission[]> {
  if (!isTauri) return [];
  const { invoke } = await import("@tauri-apps/api/core");
  const entries = await invoke<unknown[]>("list_user_messages", { workId, sessionId });
  return entries
    .map((entry) => UserMessageSubmissionSchema.parse(entry))
    .filter((entry) => entry.work_id === workId && entry.session_id === sessionId)
    .sort((a, b) => a.created_at.localeCompare(b.created_at));
}

export async function acknowledgeUserMessage(
  workId: string,
  sessionId: string,
  turnId: string,
): Promise<void> {
  if (!isTauri) return;
  const { invoke } = await import("@tauri-apps/api/core");
  await invoke("remove_user_message", { workId, sessionId, turnId });
}

export function transmitUserMessage(
  channel: Channel,
  message: UserMessageSubmission,
): Promise<SendMessageResult> {
  if (message.delivery_status === "rejected") {
    return Promise.reject(
      new MessageDeliveryError("rejected", message.rejection_reason ?? "rejected"),
    );
  }
  return new Promise((resolve, reject) => {
    const event =
      message.command === "author_choice"
        ? "author_action"
        : message.command === "steer"
          ? "agent_command"
          : "user_message";
    const payload =
      message.command === "author_choice" ? { action: message.author_action } : message;
    channel
      .push(event, payload, message.command === "steer" ? undefined : LLM_TURN_TIMEOUT_MS)
      .receive("ok", (response: SendMessageResult) => {
        if (!response.received || response.turn_id !== message.turn_id) {
          reject(new MessageDeliveryError("transport", "message receipt identity mismatch"));
          return;
        }
        // The matching receipt follows the actual committed author input.
        // Outbox delivery is settled here, independent of model completion.
        void acknowledgeUserMessage(message.work_id, message.session_id, message.turn_id).catch(
          console.warn,
        );
        resolve(response);
      })
      .receive("error", (error) => {
        void saveUserMessage({
          ...message,
          delivery_status: "rejected",
          rejection_reason: commandErrorReasonFromPayload(error),
        }).catch(console.warn);
        reject(new MessageDeliveryError("rejected", JSON.stringify(error)));
      })
      .receive("timeout", () => reject(new MessageDeliveryError("transport", "send timeout")));
  });
}

export async function sendMessage(
  channel: Channel,
  text: string,
  workId: string,
  sessionId: string,
  turnId = newUserMessageId(),
): Promise<SendMessageResult> {
  const message = UserMessageSubmissionSchema.parse({
    text,
    work_id: workId,
    session_id: sessionId,
    turn_id: turnId,
    created_at: new Date().toISOString(),
    run_mode: "bounded",
  });
  await saveUserMessage(message);
  return transmitUserMessage(channel, message);
}

export async function sendSteerMessage(
  channel: Channel,
  runId: string,
  text: string,
  workId: string,
  sessionId: string,
  turnId: string,
  expectedGoalVersion: number,
): Promise<SendMessageResult> {
  const message = UserMessageSubmissionSchema.parse({
    text,
    work_id: workId,
    session_id: sessionId,
    turn_id: turnId,
    command: "steer",
    run_id: runId,
    expected_goal_version: expectedGoalVersion,
    created_at: new Date().toISOString(),
  });
  await saveUserMessage(message);
  return transmitUserMessage(channel, message);
}

/** Question answers use the same persisted author-input identity and acknowledgement. */
export async function sendQuestionReply(
  channel: Channel,
  workId: string,
  sessionId: string,
  turnId: string,
  text: string,
  action: NonNullable<UserMessageSubmission["author_action"]>,
): Promise<SendMessageResult> {
  const message = UserMessageSubmissionSchema.parse({
    text,
    work_id: workId,
    session_id: sessionId,
    turn_id: turnId,
    command: "author_choice",
    run_id: action.payload.run_id,
    expected_goal_version: action.payload.expected_goal_version,
    created_at: new Date().toISOString(),
    author_action: action,
  });
  await saveUserMessage(message);
  return transmitUserMessage(channel, message);
}

export interface AgentEventData {
  event_id: string;
  run_id?: string;
  run_ref: string;
  step_ref?: string | null;
  sequence: number;
  event_type: string;
  visibility: string;
  summary: string;
  reason_codes?: string[];
  refs?: string[];
  payload?: Record<string, unknown>;
  emitted_at?: string | null;
}

export type AgentCommand = "cancel" | "compact";

export function onAgentRuntime(
  channel: Channel,
  callback: (frame: AgentRuntimeFrame) => void,
): number {
  return channel.on("agent_runtime", callback);
}

export class AgentCommandError extends Error {
  readonly reason: string;
  constructor(reason: string) {
    super(reason);
    this.name = "AgentCommandError";
    this.reason = reason;
  }
}

export function agentCommandErrorReason(error: unknown): string {
  if (error instanceof MessageDeliveryError) {
    if (error.kind === "transport") return "timeout";
    if (error.kind === "storage") return "storage";
    try {
      return commandErrorReasonFromPayload(JSON.parse(error.message));
    } catch {
      return "unknown";
    }
  }
  return error instanceof AgentCommandError ? error.reason : "unknown";
}

function commandErrorReasonFromPayload(payload: unknown): string {
  if (typeof payload === "object" && payload !== null && "reason" in payload) {
    const reason = (payload as { reason?: unknown }).reason;
    if (typeof reason === "string" && reason.trim() !== "") return reason;
  }
  if (typeof payload === "string" && payload.trim() !== "") return payload;
  return "unknown";
}

export function sendAgentCommand(
  channel: Channel,
  runId: string | null,
  command: AgentCommand,
  extra: Record<string, unknown> = {},
): Promise<{ received: boolean; run_id?: string; command?: string; operation_id?: string }> {
  return new Promise((resolve, reject) => {
    channel
      .push("agent_command", { ...(runId ? { run_id: runId } : {}), command, ...extra })
      .receive("ok", (response) =>
        resolve(
          response as {
            received: boolean;
            run_id?: string;
            command?: string;
            operation_id?: string;
          },
        ),
      )
      .receive("error", (error) =>
        reject(new AgentCommandError(commandErrorReasonFromPayload(error))),
      )
      .receive("timeout", () => reject(new AgentCommandError("timeout")));
  });
}

export interface AuthorActionPayload {
  source_turn_ref: string;
  action_id: string;
  action_type: string;
  target_ref?: string;
  candidate_ref?: string;
  idempotency_key?: string;
  payload?: Record<string, unknown>;
}

export function sendAuthorAction(
  channel: Channel,
  action: AuthorActionPayload,
): Promise<AuthorActionResult> {
  return new Promise((resolve, reject) => {
    channel
      .push("author_action", { action }, LLM_TURN_TIMEOUT_MS)
      .receive("ok", (response) => resolve(response as AuthorActionResult))
      .receive("error", (error) =>
        reject(new AgentCommandError(commandErrorReasonFromPayload(error))),
      )
      .receive("timeout", () => reject(new AgentCommandError("timeout")));
  });
}

export interface SessionFactsChanged {
  kind: "author_input" | "result" | "adoption";
  session_id?: string;
}

export function onSessionFactsChanged(
  channel: Channel,
  callback: (change: SessionFactsChanged) => void,
): number {
  return channel.on("session_facts_changed", callback);
}

export interface TaskStateData {
  task_id: string;
  task_type?: string;
  phase: string;
  status: string;
  progress?: number;
  step?: string;
  updated_at?: string;
}

export function onTaskState(channel: Channel, callback: (state: TaskStateData) => void): number {
  return channel.on("task_state", (payload: TaskStateData) => callback(payload));
}

export type ChapterAuditStatus = "empty" | "short" | "ok";

export interface WorkAudit {
  stage?: string;
  min_chapter_words?: number;
  total_target?: number;
  total_word_count?: number;
  chapter_count?: number;
  ok_chapter_count?: number;
  short_chapter_count?: number;
  empty_chapter_count?: number;
  meets_threshold?: boolean;
  planned_chapter_count?: number;
  missing_chapter_count?: number;
  missing_chapter_rate?: number;
  missing_not_applicable?: boolean;
  duplicate_paragraph_count?: number;
  duplicate_chapter_count?: number;
}

export interface TocChapter {
  id: string;
  title: string;
  seq: number;
  word_count?: number;
  audit_status?: ChapterAuditStatus;
  summary?: string | null;
}

export interface TocVolume {
  id: string;
  title: string;
  seq: number;
  chapters: TocChapter[];
}

export interface TocData {
  work_id?: string;
  total_word_count?: number;
  audit?: WorkAudit | null;
  volumes: TocVolume[];
}

export function getToc(channel: Channel, workId: string): Promise<TocData> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_toc", { work_id: workId })
      .receive("ok", (response) => resolve(response as TocData))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_toc timeout")));
  });
}

export interface WritingCoordinate {
  volume_ref: string | null;
  volume_title: string | null;
  chapter_title: string | null;
  source: string;
}

export function getWritingCoordinate(
  channel: Channel,
  workId: string,
): Promise<WritingCoordinate | null> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_writing_coordinate", { work_id: workId })
      .receive("ok", (response: { coordinate?: WritingCoordinate | null }) =>
        resolve(response?.coordinate ?? null),
      )
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_writing_coordinate timeout")));
  });
}

export interface ExportResult {
  path: string;
  format: string;
  work_title: string;
  chapter_count: number;
  total_word_count: number;
  exported_at: string;
}

export interface ExportProgress {
  phase: string;
  progress: number;
  step: string;
}

export interface ExportWorkOptions {
  exportDir?: string | null;
  onProgress?: (progress: ExportProgress) => void;
}

export function exportWork(
  channel: Channel,
  workId: string,
  options: ExportWorkOptions = {},
): Promise<ExportResult> {
  return new Promise((resolve, reject) => {
    const { exportDir, onProgress } = options;

    const handleTaskState = (state: TaskStateData) => {
      if (state.task_type !== "export_work") return;
      onProgress?.({
        phase: state.phase,
        progress: state.progress ?? 0,
        step: state.step ?? "",
      });
    };

    const ref = channel.on("task_state", handleTaskState);
    const cleanup = () => channel.off("task_state", ref);

    const payload: Record<string, unknown> = { work_id: workId };
    if (exportDir) payload.export_dir = exportDir;

    channel
      .push("export_work", payload)
      .receive("ok", (response) => {
        cleanup();
        resolve(response as ExportResult);
      })
      .receive("error", (error) => {
        cleanup();
        reject(new Error(String((error as { reason?: string })?.reason ?? error)));
      })
      .receive("timeout", () => {
        cleanup();
        reject(new Error("export_work timeout"));
      });
  });
}

export interface ChapterContent {
  title: string;
  word_count?: number;
  scenes: { title: string; content: string }[];
}

export function getChapterContent(channel: Channel, chapterId: string): Promise<ChapterContent> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_chapter_content", { chapter_id: chapterId })
      .receive("ok", (response) => resolve(response as ChapterContent))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_chapter_content timeout")));
  });
}

export interface CharacterData {
  id: string;
  name: string;
  aliases: string[];
  role: string | null;
  narrative_role: string | null;
  summary: string | null;
  status?: string;
  updated_at?: string | null;
}

export function getCharacters(channel: Channel, workId: string): Promise<CharacterData[]> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_characters", { work_id: workId })
      .receive("ok", (response) => resolve(response as CharacterData[]))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_characters timeout")));
  });
}

export interface MemoryItemData {
  id: string;
  content: string;
  type: string;
  scope?: string;
  status?: string;
  summary?: string | null;
  tags: string[];
  version?: number;
  updated_at?: string | null;
}

export function getForeshadowing(channel: Channel, workId: string): Promise<MemoryItemData[]> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_foreshadowing", { work_id: workId })
      .receive("ok", (response) => resolve(response as MemoryItemData[]))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_foreshadowing timeout")));
  });
}

export function getRules(channel: Channel, workId: string): Promise<MemoryItemData[]> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_rules", { work_id: workId })
      .receive("ok", (response) => resolve(response as MemoryItemData[]))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_rules timeout")));
  });
}

export interface WorkProfile {
  title?: string;
  genre?: string;
  premise?: string | null;
  theme?: string | null;
  main_goal?: string | null;
  core_selling_point?: string;
  target_reader?: string;
  tone_preference?: string;
  status?: string;
  revision?: number;
  updated_at?: string | null;
}

export function getWorkProfile(channel: Channel, workId: string): Promise<WorkProfile> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_work_profile", { work_id: workId })
      .receive("ok", (response) => resolve(response as WorkProfile))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_work_profile timeout")));
  });
}

export interface WorkStats {
  words_total: number;
  words_today: number;
  volumes: number;
  chapters: number;
  drafts_total: number;
  drafts_accepted: number;
  characters: number;
  memory_items: number;
}

export function getWorkStats(channel: Channel, workId: string): Promise<WorkStats> {
  return new Promise((resolve, reject) => {
    channel
      .push("get_work_stats", { work_id: workId })
      .receive("ok", (response) => resolve(response as WorkStats))
      .receive("error", (error) => reject(new Error(String(error))))
      .receive("timeout", () => reject(new Error("get_work_stats timeout")));
  });
}
