import { READING } from "./copy";
import type { DecisionEdit, DecisionSelection } from "./workDecisions";
import { Socket, Channel } from "phoenix";
import { z } from "zod";
import { isTauri, wsBaseUrl } from "./env";
import {
  AuthorChoiceType,
  UserMessageSubmissionSchema,
  StructureCorrectionReceiptSchema,
  StructureCorrectionActionSchema,
  type StructureCorrectionAction,
  type MaterialReference,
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
  type QuestionSkip,
  WorkDecisionsReplySchema,
  WorkDecisionMutationSchema,
  type WorkDecisionAction,
  DecisionSourceSchema,
  MainOutlineSchema,
  type StructureCorrectionReceipt,
  type UserMessageSubmission,
} from "./schemas";
import type { AgentRuntimeFrame } from "./agentRunStateWire";

export type {
  StructureCorrectionReceipt,
  UserMessageSubmission,
  TocData,
  TocChapter,
  TocVolume,
  ChapterContent,
  WorkProfile,
  WorkStats,
} from "./schemas";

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

export interface SendMessageResult {
  action_status?: string;
  received: boolean;
  turn_id?: string;
  run_id?: string;
  goal_version?: number;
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

type Choice = NonNullable<UserMessageSubmission["author_action"]>;
type Reply = Pick<Choice, "source_turn_ref" | "action_id" | "idempotency_key" | "candidate_ref"> &
  Choice["payload"] & { question_ref: string };

type AuthorMessageInput = Pick<UserMessageSubmission, "work_id" | "session_id" | "text"> &
  (
    | { command?: undefined; material?: MaterialReference }
    | {
        command: "steer";
        run_id: string;
        expected_goal_version: number;
        visible_material_ref?: string;
        material?: MaterialReference;
      }
    | {
        command: typeof AuthorChoiceType;
        run_id: string;
        expected_goal_version: number;
        reply: Reply;
      }
  );

// 点击发送时确定一次提交。桌面暂存、回执查询与题内操作共用本次发言的身份。
export function createUserMessage(input: AuthorMessageInput): UserMessageSubmission {
  const identity = { turn_id: newUserMessageId(), created_at: new Date().toISOString() };
  if (input.command !== AuthorChoiceType) {
    return UserMessageSubmissionSchema.parse({ ...input, ...identity });
  }

  const { reply, ...message } = input;
  const { source_turn_ref, action_id, idempotency_key, candidate_ref, question_ref, ...edits } =
    reply;
  return UserMessageSubmissionSchema.parse({
    ...message,
    ...identity,
    author_action: {
      source_turn_ref,
      action_id,
      idempotency_key,
      ...(candidate_ref ? { candidate_ref } : {}),
      target_ref: question_ref,
      action_type: AuthorChoiceType,
      payload: edits,
    },
  });
}

type SubmissionIdentity = Pick<UserMessageSubmission, "work_id" | "session_id" | "turn_id">;
type Rejection = SubmissionIdentity & { delivery_status: "rejected"; rejection_reason: string };

function identityOf({ work_id, session_id, turn_id }: SubmissionIdentity) {
  return { work_id, session_id, turn_id };
}

async function saveUserMessage(message: UserMessageSubmission | Rejection): Promise<void> {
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

// 回执查询只带原投递身份，绝不夹带正文或手改。
async function checkSubmission(channel: Channel, message: SubmissionIdentity) {
  return readFact(
    channel,
    "get_submission_receipt",
    identityOf(message),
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
      onReceived(receipt.turn_id);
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

function recordSubmissionError(
  message: UserMessageSubmission,
  error: unknown,
): MessageDeliveryError {
  const reason = commandErrorReasonFromPayload(error);
  // 会话进程可能在回复超时或失联后才提交。保留原投递供查询。
  if (reason === "control_timeout" || reason === "runtime_unavailable") {
    return new MessageDeliveryError("transport", reason);
  }
  void saveUserMessage({
    ...identityOf(message),
    delivery_status: "rejected",
    rejection_reason: reason,
  }).catch(console.warn);
  return new MessageDeliveryError("rejected", JSON.stringify(error));
}

function transmitUserMessage(
  channel: Channel,
  message: UserMessageSubmission,
): Promise<SendMessageResult> {
  return new Promise((resolve, reject) => {
    const event =
      message.command === "author_choice"
        ? "author_action"
        : message.command === "steer"
          ? "agent_command"
          : "user_message";
    const action = message.author_action;
    const payload = action
      ? {
          work_id: message.work_id,
          session_id: message.session_id,
          created_at: message.created_at,
          action: {
            ...action,
            payload: {
              ...action.payload,
              submission_id: message.turn_id,
              question_ref: action.target_ref,
              text: message.text,
              run_id: message.run_id,
              expected_goal_version: message.expected_goal_version,
            },
          },
        }
      : message;
    channel
      .push(event, payload, message.command === "steer" ? undefined : LLM_TURN_TIMEOUT_MS)
      .receive("ok", async (response: SendMessageResult) => {
        if (!response.received || response.turn_id !== message.turn_id) {
          reject(new MessageDeliveryError("transport", "message receipt identity mismatch"));
          return;
        }
        // 收讫只结清桌面投递，不表示创作或采用已完成。
        await acknowledgeUserMessage(message.work_id, message.session_id, message.turn_id).catch(
          console.warn,
        );
        resolve(response);
      })
      .receive("error", (error) => reject(recordSubmissionError(message, error)))
      .receive("timeout", () => reject(new MessageDeliveryError("transport", "send timeout")));
  });
}

// 草稿编辑会解除原投递关联。运行切换或换题后也不能把原件发给新目标。
type SubmissionDraft = {
  submittedTurnId?: string;
  submitting: (id: string, materialRef?: string) => void;
};

function sameTarget(saved: UserMessageSubmission, next: UserMessageSubmission) {
  return (
    saved.command === next.command &&
    saved.run_id === next.run_id &&
    saved.expected_goal_version === next.expected_goal_version &&
    saved.visible_material_ref === next.visible_material_ref &&
    saved.material?.candidate_ref === next.material?.candidate_ref
  );
}

// 只有明确查无记录才允许重送，超时或冲突继续保留原提交。
function unreceived(error: unknown) {
  if (agentCommandErrorReason(error) !== "not_found") throw error;
  return null;
}

// 收讫时页面可能已从首发切到补充。先查原投递，不按当前界面重新派发。
async function retrySubmission(channel: Channel, next: UserMessageSubmission, turn_id: string) {
  const { work_id, session_id } = next;
  const receipt = await checkSubmission(channel, { work_id, session_id, turn_id }).catch(
    unreceived,
  );
  if (receipt) {
    await acknowledgeUserMessage(work_id, session_id, turn_id);
    return { received: true, ...receipt };
  }
  const saved = await pendingUserMessages(work_id, session_id);
  const prior = saved.find((entry) => entry.turn_id === turn_id);
  if (!prior) throw new AgentCommandError("submission_pending");
  if (prior.delivery_status === "rejected") return null;
  if (!sameTarget(prior, next)) throw new AgentCommandError("goal_version_changed");
  return transmitUserMessage(channel, prior);
}

export async function sendMessage(
  channel: Channel,
  next: UserMessageSubmission,
  draft?: SubmissionDraft,
) {
  if (draft?.submittedTurnId) {
    const result = await retrySubmission(channel, next, draft.submittedTurnId);
    if (result) return result;
  }
  await saveUserMessage(next);
  draft?.submitting(next.turn_id, next.material?.candidate_ref ?? next.visible_material_ref);
  return transmitUserMessage(channel, next);
}

export interface AgentEventData {
  event_id: string;
  run_ref: string;
  sequence: number;
  event_type: string;
  visibility: string;
  summary: string;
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

export function sendStructureCorrection(
  channel: Channel,
  action: StructureCorrectionAction,
  signal?: AbortSignal,
): Promise<StructureCorrectionReceipt> {
  const command = StructureCorrectionActionSchema.safeParse(action);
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
            const result = StructureCorrectionReceiptSchema.safeParse(response);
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
        const reason = (error as { reason?: string })?.reason;
        reject(
          new Error(
            reason === "export_write_failed" ? READING.exportWriteFailed : String(reason ?? error),
          ),
        );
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

export type DecisionSubmission = {
  work_id: string;
  session_id: string;
  submission_id: string;
  action: WorkDecisionAction;
  edit?: DecisionEdit;
  retry: boolean;
};

export function createDecisionSubmission(
  work_id: string,
  session_id: string,
  choice: DecisionEdit | WorkDecisionAction,
  previous?: DecisionSubmission,
): DecisionSubmission {
  const action = "action" in choice ? choice.action : choice;
  const edit = "action" in choice ? choice : undefined;
  if (
    previous?.work_id === work_id &&
    previous.session_id === session_id &&
    previous.action.action_id === action.action_id &&
    previous.edit === edit
  )
    return { ...previous, retry: true };
  return { work_id, session_id, submission_id: newUserMessageId(), action, edit, retry: false };
}

export async function getWorkDecisionReceipt(channel: Channel, submission: DecisionSubmission) {
  const { work_id, session_id, submission_id, action } = submission;
  const receipt = await readFact(
    channel,
    "get_work_decision_receipt",
    { work_id, session_id, submission_id },
    WorkDecisionMutationSchema,
  ).catch(unreceived);
  if (receipt && receipt.decision_ref !== action.target_ref)
    throw new AgentCommandError("scope_mismatch");
  return receipt;
}

export async function changeWorkDecision(channel: Channel, submission: DecisionSubmission) {
  if (channel.state !== "joined") throw new AgentCommandError("connection_lost");
  const { action, edit, retry, ...identity } = submission;
  if (retry) {
    const known = await getWorkDecisionReceipt(channel, submission);
    if (known) return known;
  }
  const result = await readFact(
    channel,
    "author_action",
    {
      action: { ...action, ...identity, ...(edit && { text: edit.text }) },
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
