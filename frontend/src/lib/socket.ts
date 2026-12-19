import type { DecisionSelection } from "./workDecisions";
import { canStartDiscussion } from "./candidateDecision";
import { Socket, Channel } from "phoenix";
import { z } from "zod";
import { isTauri, wsBaseUrl } from "./env";
import {
  UserMessageSubmissionSchema,
  AuthorActionResultSchema,
  AuthorDecisionCommandSchema,
  type AuthorDecisionAction,
  type MaterialReference,
  type AdoptionEdit,
  TocDataSchema,
  ChapterContentSchema,
  PeopleSchema,
  CharacterPassagesSchema,
  MentionPageSchema,
  type MentionPage,
  CandidateMaterialsSchema,
  type CandidateMaterials,
  WorkProfileSchema,
  ProfileReceiptSchema,
  CoverReplySchema,
  type EditProfileAction,
  type ProfileChanges,
  WorkStatsSchema,
  type TocData,
  type ChapterContent,
  type WorkProfile,
  type WorkStats,
  type AgentRunState,
  type QuestionSkip,
  WorkDecisionsReplySchema,
  WorkDecisionMutationSchema,
  type WorkDecisionAction,
  DecisionSourceSchema,
  MainOutlineSchema,
  type AuthorActionResult,
  type UserMessageSubmission,
} from "./schemas";
import type { AgentRuntimeFrame } from "./agentRunStateWire";

export type {
  AuthorActionResult,
  UserMessageSubmission,
  TocData,
  TocChapter,
  TocVolume,
  ChapterContent,
  WorkProfile,
  WorkStats,
} from "./schemas";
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
  action_status?: string;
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

// 重连只查投递。应用没有确认同一份原话和编辑内容时，不代作者再次执行。
export async function checkSubmission(channel: Channel, message: UserMessageSubmission) {
  return readFact(
    channel,
    "get_submission_receipt",
    message,
    z.object({
      turn_id: z.literal(message.turn_id),
      action_status: z.enum(["received", "saved"]),
    }),
  );
}

export async function reconcileOutbox(
  channel: Channel,
  work: string,
  session: string,
  onReceived: (turnId: string) => void,
) {
  let unresolved = false;
  for (const message of await pendingUserMessages(work, session)) {
    if (channel.state !== "joined") return false;
    if (message.delivery_status === "rejected") continue;
    try {
      const receipt = await checkSubmission(channel, message);
      if (message.command !== "author_choice") onReceived(receipt.turn_id);
      await acknowledgeUserMessage(work, session, message.turn_id);
    } catch {
      unresolved = true;
    }
  }
  return !unresolved;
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
      .receive("ok", async (response: SendMessageResult) => {
        if (!response.received || response.turn_id !== message.turn_id) {
          reject(new MessageDeliveryError("transport", "message receipt identity mismatch"));
          return;
        }
        // The matching receipt follows the actual committed author input.
        // Outbox delivery is settled here, independent of model completion.
        await acknowledgeUserMessage(message.work_id, message.session_id, message.turn_id).catch(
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

// 主输入由原草稿关联投递，题内提交由原问题和具体动作定位。两边均经同一
// 严格 schema 解析，按完整载荷核对，保留版本、引用范围和手改原文。
type MainDraft = {
  submittedTurnId?: string;
  submitting: (id: string) => void;
};

function sameSubmission(saved: UserMessageSubmission, next: UserMessageSubmission) {
  const action = next.author_action;
  const original = {
    ...next,
    turn_id: saved.turn_id,
    created_at: saved.created_at,
    author_action: action && {
      ...action,
      payload: { ...action.payload, submission_id: saved.turn_id },
    },
  };
  return JSON.stringify(saved) === JSON.stringify(original);
}

async function submitMessage(channel: Channel, next: UserMessageSubmission, draft?: MainDraft) {
  if (next.author_action || draft?.submittedTurnId) {
    const saved = await pendingUserMessages(next.work_id, next.session_id);
    const prior = saved.find(
      (entry) =>
        !entry.delivery_status &&
        (next.author_action
          ? entry.author_action?.action_id === next.author_action.action_id
          : entry.turn_id === draft?.submittedTurnId) &&
        sameSubmission(entry, next),
    );
    if (prior) {
      // 只在作者再次提交且后端明确查无原输入时重发。不确定或冲突不能另发。
      const receipt = await checkSubmission(channel, prior).catch((error: unknown) => {
        if (agentCommandErrorReason(error) !== "not_found") throw error;
        return null;
      });
      if (!receipt) return transmitUserMessage(channel, prior);
      await acknowledgeUserMessage(prior.work_id, prior.session_id, prior.turn_id);
      return { received: true, ...receipt };
    }
  }
  draft?.submitting(next.turn_id);
  await saveUserMessage(next);
  return transmitUserMessage(channel, next);
}

export async function sendMessage(
  channel: Channel,
  text: string,
  workId: string,
  sessionId: string,
  turnId = newUserMessageId(),
  material?: MaterialReference,
  draft?: MainDraft,
): Promise<SendMessageResult> {
  const message = UserMessageSubmissionSchema.parse({
    ...(material ? { material } : {}),
    text,
    work_id: workId,
    session_id: sessionId,
    turn_id: turnId,
    created_at: new Date().toISOString(),
    run_mode: "bounded",
  });
  return submitMessage(channel, message, draft);
}

export async function sendSteerMessage(
  channel: Channel,
  runId: string,
  text: string,
  workId: string,
  sessionId: string,
  turnId: string,
  expectedGoalVersion: number,
  visibleMaterialRef?: string,
  material?: MaterialReference,
  draft?: MainDraft,
): Promise<SendMessageResult> {
  const message = UserMessageSubmissionSchema.parse({
    text,
    work_id: workId,
    session_id: sessionId,
    turn_id: turnId,
    command: "steer",
    run_id: runId,
    expected_goal_version: expectedGoalVersion,
    visible_material_ref: visibleMaterialRef,
    ...(material ? { material } : {}),
    created_at: new Date().toISOString(),
  });
  return submitMessage(channel, message, draft);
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
  return submitMessage(channel, message);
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

export type AgentCommand = "cancel" | "compact" | "resume_questions" | QuestionSkip["action_type"];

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

export function sendAuthorAction(
  channel: Channel,
  action: AuthorDecisionAction,
  editedContent?: AdoptionEdit,
  signal?: AbortSignal,
  discussionSubmissionId?: string,
): Promise<AuthorActionResult> {
  const command = AuthorDecisionCommandSchema.safeParse({
    ...action,
    ...(canStartDiscussion(action) && discussionSubmissionId
      ? { discussion_submission_id: discussionSubmissionId }
      : {}),
    ...(editedContent === undefined
      ? {}
      : {
          payload:
            typeof editedContent === "string"
              ? { edited_content: editedContent }
              : { edited_items: editedContent },
        }),
  });
  if (!command.success) return Promise.reject(command.error);
  if (signal?.aborted || channel.state !== "joined")
    return Promise.reject(new AgentCommandError("connection_lost"));

  // A deterministic author decision is not a model turn. Use the channel's
  // transport deadline, and stop listening when this connection or wait ends.
  // A disconnected or timed-out request says nothing about the committed effect.
  return new Promise((resolve, reject) => {
    let finished = false;
    const settle = (complete: () => void) => {
      if (finished) return;
      finished = true;
      channel.off("phx_error", errorRef);
      channel.off("phx_close", closeRef);
      signal?.removeEventListener("abort", interrupted);
      complete();
    };
    const interrupted = () => settle(() => reject(new AgentCommandError("connection_lost")));
    const errorRef = channel.on("phx_error", interrupted);
    const closeRef = channel.on("phx_close", interrupted);
    signal?.addEventListener("abort", interrupted, { once: true });

    try {
      channel
        .push("author_action", { action: command.data })
        .receive("ok", (response: unknown) => {
          settle(() => {
            const result = AuthorActionResultSchema.safeParse(response);
            if (result.success) resolve(result.data);
            else reject(result.error);
          });
        })
        .receive("error", (error) =>
          settle(() => reject(new AgentCommandError(commandErrorReasonFromPayload(error)))),
        )
        .receive("timeout", () => settle(() => reject(new AgentCommandError("timeout"))));
    } catch (error) {
      settle(() => reject(error instanceof Error ? error : new Error(String(error))));
    }
  });
}

export interface SessionFactsChanged {
  kind: "author_input" | "result" | "adoption" | "work_decisions" | "work_review";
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

// Read replies are validated at the wire boundary before entering Query.
function readFact<T>(
  channel: Channel,
  event: string,
  payload: Record<string, unknown>,
  schema: z.ZodType<T>,
): Promise<T> {
  return new Promise((resolve, reject) => {
    channel
      .push(event, payload)
      .receive("ok", (response: unknown) => {
        const parsed = schema.safeParse(response);
        if (parsed.success) resolve(parsed.data);
        else reject(parsed.error);
      })
      .receive("error", (error) =>
        reject(new AgentCommandError(commandErrorReasonFromPayload(error))),
      )
      .receive("timeout", () => reject(new AgentCommandError("timeout")));
  });
}

// 作品档案只接收当前作品的返回值，避免切书时把资料归到另一部作品。
async function readWorkFact<T extends { work_id: string }>(
  channel: Channel,
  workId: string,
  event: string,
  schema: z.ZodType<T>,
) {
  const reply = await readFact(channel, event, { work_id: workId }, schema);
  if (reply.work_id !== workId) throw new AgentCommandError("scope_mismatch");
  return reply;
}

export function getToc(channel: Channel, workId: string): Promise<TocData> {
  return readWorkFact(channel, workId, "get_toc", TocDataSchema);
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

export function getCandidateMaterials(
  channel: Channel,
  workId: string,
  artifactId: string,
): Promise<CandidateMaterials> {
  return readFact(
    channel,
    "get_candidate_materials",
    {
      work_id: workId,
      artifact_id: artifactId,
    },
    CandidateMaterialsSchema,
  ).then((result) => {
    if (result.work_id !== workId || result.artifact_id !== artifactId)
      throw new AgentCommandError("scope_mismatch");
    return result;
  });
}

export function getChapterContent(channel: Channel, chapterId: string): Promise<ChapterContent> {
  return readFact(
    channel,
    "get_chapter_content",
    { chapter_id: chapterId },
    ChapterContentSchema,
  ).then((chapter) => {
    if (chapter.id !== chapterId) throw new AgentCommandError("scope_mismatch");
    return chapter;
  });
}

export async function getWorkDecisions(
  channel: Channel,
  workId: string,
  sessionId: string,
  selection: DecisionSelection,
) {
  const result = await readFact(
    channel,
    "get_work_decisions",
    { work_id: workId, session_id: sessionId, selection },
    WorkDecisionsReplySchema,
  );
  if (result.work_id !== workId || result.session_id !== sessionId)
    throw new AgentCommandError("scope_mismatch");
  return result;
}

export async function getDecisionSource(channel: Channel, workId: string, revision: string) {
  const source = await readFact(
    channel,
    "get_work_decision_source",
    { work_id: workId, revision_ref: revision },
    DecisionSourceSchema,
  );
  if (source.work_id !== workId || source.revision_ref !== revision)
    throw new AgentCommandError("scope_mismatch");
  return source.original;
}

export async function getMainOutline(channel: Channel, workId: string) {
  const outline = await readFact(
    channel,
    "get_main_outline",
    { work_id: workId },
    MainOutlineSchema,
  );
  if (outline.id !== workId) throw new AgentCommandError("scope_mismatch");
  return outline.main_outline_text;
}

export async function changeWorkDecision(
  channel: Channel,
  workId: string,
  sessionId: string,
  action: WorkDecisionAction,
  submissionId: string,
  text?: string,
) {
  if (channel.state !== "joined") throw new AgentCommandError("connection_lost");
  const result = await readFact(
    channel,
    "author_action",
    {
      action: {
        ...action,
        work_id: workId,
        session_id: sessionId,
        submission_id: submissionId,
        ...(text === undefined ? {} : { text }),
      },
    },
    WorkDecisionMutationSchema,
  );
  if (result.decision_ref !== action.target_ref) throw new AgentCommandError("scope_mismatch");
  return result;
}

export async function getCharacterPassages(channel: Channel, workId: string) {
  const reply = await readWorkFact(
    channel,
    workId,
    "get_character_passages",
    CharacterPassagesSchema,
  );
  return reply.entries;
}

export function getCharacters(channel: Channel, workId: string) {
  return readWorkFact(channel, workId, "get_characters", PeopleSchema);
}

export async function findProseMentions(
  channel: Channel,
  workId: string,
  query: string,
  cursor: MentionPage["next"],
) {
  const page = await readFact(
    channel,
    "find_prose_mentions",
    { work_id: workId, query, cursor },
    MentionPageSchema,
  );
  if (page.work_id !== workId || page.query !== query)
    throw new AgentCommandError("scope_mismatch");
  return page;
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

export async function getWorkCover(channel: Channel, workId: string) {
  const result = await readWorkFact(channel, workId, "get_work_cover", CoverReplySchema);
  return result.cover;
}

export function saveWorkProfile(
  channel: Channel,
  workId: string,
  sessionId: string,
  action: EditProfileAction,
  submissionId: string,
  fields: ProfileChanges,
) {
  if (channel.state !== "joined") throw new AgentCommandError("connection_lost");
  return readFact(
    channel,
    "author_action",
    {
      action: {
        ...action,
        work_id: workId,
        session_id: sessionId,
        submission_id: submissionId,
        fields,
      },
    },
    ProfileReceiptSchema,
  );
}

export function getWorkProfile(channel: Channel, workId: string): Promise<WorkProfile> {
  return readFact(channel, "get_work_profile", { work_id: workId }, WorkProfileSchema).then(
    (profile) => {
      if (profile.id !== workId) throw new AgentCommandError("scope_mismatch");
      return profile;
    },
  );
}

export function getWorkStats(channel: Channel, workId: string): Promise<WorkStats> {
  return readFact(channel, "get_work_stats", { work_id: workId }, WorkStatsSchema);
}
