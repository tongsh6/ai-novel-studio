// 手写精简的前端 wire Zod Schema 与类型（原 JSON Schema / codegen 管线已退役）。
import { z } from "zod";

export const ArtifactAdoptionEntrySchema = z
  .object({
    artifact_id: z.string(),
    artifact_type: z.string(),
    title: z.string().optional(),
    adoption_status: z.enum([
      "TENTATIVE",
      "ACCEPTED",
      "EDITED_ACCEPTED",
      "DISCARDED",
      "SUPERSEDED",
      "INVALIDATED",
      "ARCHIVED",
    ]),
    requires_adoption: z.boolean(),
    revision_base: z.string().nullable().optional(),
    supersedes_artifact_id: z.string().nullable().optional(),
    payload: z.record(z.string(), z.any()).optional(),
    source_turn_ref: z.string().nullable().optional(),
    source_tool_result_ref: z.string().nullable().optional(),
  })
  .catchall(z.any());
export type ArtifactAdoptionEntry = z.infer<typeof ArtifactAdoptionEntrySchema>;

// Work-wide projection of actual author decisions, not historical card state.
export const AdoptionActionSchema = z.object({
  action_id: z.string().min(1),
  action_type: z.enum(["accept", "edit_then_accept", "discard"]),
  source_turn_ref: z.string().min(1),
  target_ref: z.string().min(1),
  enabled: z.literal(true),
  idempotency_key: z.string().optional(),
});
export type AdoptionAction = z.infer<typeof AdoptionActionSchema>;

export const EditedProseItemSchema = z.object({
  item_id: z.string().min(1),
  body: z.string(),
});
export type EditedProseItem = z.infer<typeof EditedProseItemSchema>;
export type AdoptionEdit = string | EditedProseItem[];
export const ProseRevisionItemsSchema = z
  .array(
    EditedProseItemSchema.extend({
      before: z.string(),
      scene_seq: z.number().int().positive(),
      target_segment_refs: z.array(z.string()).min(1),
    }),
  )
  .min(1);

export const AdoptionInboxEntrySchema = ArtifactAdoptionEntrySchema.extend({
  source_interaction_id: z.string().min(1),
  source_session_id: z.string().min(1),
  source_turn_ref: z.string().min(1),
  available_actions: z.array(AdoptionActionSchema),
  edited_content: z.string().optional(),
  edited_items: z.array(EditedProseItemSchema).optional(),
});
export type AdoptionInboxEntry = z.infer<typeof AdoptionInboxEntrySchema>;

export const AuthorChoiceActionSchema = z.union([
  z
    .object({
      action_id: z.string().min(1),
      action_type: z.literal("author_choice"),
      label_key: z.literal("author_question.option"),
      source_turn_ref: z.string(),
      target_ref: z.string(),
      enabled: z.boolean().optional(),
      idempotency_key: z.string(),
      question_ref: z.string().min(1),
      expected_goal_version: z.number().int().gte(1),
      response_kind: z.enum(["choice", "free_text"]),
      label: z.string().min(1),
      candidate_ref: z.string().min(1),
    })
    .strict(),
  z
    .object({
      action_id: z.string().min(1),
      action_type: z.literal("author_choice"),
      label_key: z.literal("author_question.reply"),
      source_turn_ref: z.string(),
      target_ref: z.string(),
      enabled: z.boolean().optional(),
      idempotency_key: z.string(),
      question_ref: z.string().min(1),
      expected_goal_version: z.number().int().gte(1),
      response_kind: z.literal("free_text"),
    })
    .strict(),
]);
export type AuthorChoiceAction = z.infer<typeof AuthorChoiceActionSchema>;

export const AgentRunStateSchema = z
  .object({
    run_id: z.string().min(1),
    operation_kind: z.undefined().optional(),
    run_mode: z.enum(["bounded", "durable"]),
    state_sequence: z.number().int().nonnegative(),
    status: z.string(),
    phase: z.string(),
    workspace_id: z.string().nullable().optional(),
    work_id: z.string().min(1),
    session_id: z.string().min(1),
    parent_turn_ref: z.string().nullable().optional(),
    goal: z.object({ text: z.string(), version: z.number().int().positive() }),
    open_question_refs: z.array(z.string()).optional(),
    waiting_question_refs: z.array(z.string()).optional(),
    runtime_live: z.boolean(),
  })
  .catchall(z.any());
export type AgentRunState = z.infer<typeof AgentRunStateSchema>;

export const SessionCompactionStateSchema = z.object({
  run_id: z.string().min(1),
  operation_kind: z.literal("compaction"),
  state_sequence: z.number().int().nonnegative(),
  status: z.enum(["running", "completed", "cancelled", "failed"]),
  phase: z.string(),
  work_id: z.string().min(1),
  session_id: z.string().min(1),
  runtime_live: z.boolean(),
  operation_result: z
    .enum([
      "compacted",
      "no_change",
      "count_unavailable",
      "cancelled",
      "session_read_only",
      "failed",
    ])
    .nullable(),
});
export const AgentRuntimeStateSchema = z.union([SessionCompactionStateSchema, AgentRunStateSchema]);
export type AgentRuntimeState = z.infer<typeof AgentRuntimeStateSchema>;

export const TurnResultV3Schema = z
  .object({
    schema_version: z.string().optional(),
    turn_id: z.string().min(1),
    interaction_id: z.string().min(1).optional(),
    phase: z.string(),
    status: z.string(),
    assistant_message: z.object({
      text: z.string(),
      provider_call_ref: z.string().min(1).optional(),
    }),
    available_actions: z
      .array(
        z.object({
          action_id: z.string().min(1),
          action_type: z.string().min(1),
          label_key: z.string().optional(),
          source_turn_ref: z.string().optional(),
          target_ref: z.string().optional(),
          candidate_ref: z.string().optional(),
          enabled: z.boolean().optional(),
          idempotency_key: z.string().optional(),
          question_ref: z.string().min(1).optional(),
          expected_goal_version: z.number().int().gte(1).optional(),
          response_kind: z.enum(["choice", "free_text"]).optional(),
          label: z.string().min(1).optional(),
        }),
      )
      .optional(),
    adoption_state: z
      .object({
        pending: z.array(z.any()),
        resolved: z.array(z.any()),
      })
      .optional(),
    agent_run: z
      .object({
        run_id: z.string().optional(),
        run_mode: z.string().optional(),
        status: z.string().optional(),
        phase: z.string().optional(),
        parent_turn_ref: z.string().nullable().optional(),
        transition_reason: z
          .object({
            code: z.string(),
            repeated_calls: z
              .array(
                z.object({
                  tool: z.string(),
                  call_ref: z.string(),
                  previous_call_ref: z.string(),
                  kind: z.enum(["unchanged_read", "unchanged_rejection"]),
                }),
              )
              .optional(),
            question_refs: z.array(z.string()).optional(),
            after_answer: z.enum(["resume", "finish"]).optional(),
            provider_completion: z.string().nullable().optional(),
            provider_reason: z.string().nullable().optional(),
            timeout_kind: z.string().optional(),
            detail: z.string().optional(),
          })
          .optional(),
        runtime_live: z.boolean().optional(),
      })
      .optional(),
    truthfulness: z
      .object({
        tool_called: z.boolean().optional(),
        artifact_adopted: z.boolean().optional(),
        production_write_performed: z.boolean().optional(),
      })
      .catchall(z.any())
      .optional(),
    produced_at: z.string().optional(),
    writing_coordinate: z
      .object({
        volume_ref: z.string().nullable().optional(),
        authoring_mode: z.string().nullable().optional(),
        matched_chapter: z.string().nullable().optional(),
      })
      .strict()
      .nullable()
      .optional(),
    author_question: z
      .object({
        question_ref: z.string().min(1),
        run_id: z.string().min(1),
        goal_version: z.number().int().gte(1),
        source_turn_ref: z.string().min(1),
        question: z.string().min(1),
        options: z.array(
          z
            .object({
              label: z.string().min(1),
              value: z.string().min(1),
              kind: z.enum(["choice", "free_text"]).optional(),
              recommended: z.boolean().optional(),
            })
            .strict(),
        ),
        status: z.enum(["open", "answered", "closed"]),
        close_reason: z
          .enum(["answered", "superseded", "cancelled", "terminal", "runtime_lost"])
          .nullable()
          .optional(),
        provider_call_ref: z.string().min(1),
        submission_id: z.string().min(1).optional(),
        source_tool_result_ref: z.string().min(1).optional(),
      })
      .strict()
      .optional(),
  })
  .catchall(z.any());
export type TurnResultV3 = z.infer<typeof TurnResultV3Schema>;

const TurnAdoptionEntrySchema = ArtifactAdoptionEntrySchema.extend({
  payload: z.record(z.string(), z.unknown()),
});

export const TurnResultSchema = TurnResultV3Schema.extend({
  adoption_state: z
    .object({
      pending: z.array(TurnAdoptionEntrySchema),
      resolved: z.array(TurnAdoptionEntrySchema),
    })
    .optional(),
});
export type TurnResult = z.infer<typeof TurnResultSchema>;

export const AuthorActionResultSchema = z
  .object({
    received: z.boolean(),
    action_status: z.string(),
    duplicate: z.boolean().optional(),
    receipt_id: z.string().nullable().optional(),
    run_id: z.string().min(1).optional(),
    turn_id: z.string().min(1).optional(),
    source_turn_ref: z.string().min(1).optional(),
    target_artifact_ref: z.string().optional(),
    agent_run_state: AgentRunStateSchema.nullable().optional(),
  })
  .catchall(z.any());
export type AuthorActionResult = z.infer<typeof AuthorActionResultSchema>;

export const UserMessageSubmissionSchema = z
  .object({
    turn_id: z.string().regex(/^[A-Za-z0-9_-]{1,128}$/),
    work_id: z.string().regex(/^[A-Za-z0-9_-]{1,128}$/),
    session_id: z.string().regex(/^[A-Za-z0-9_-]{1,128}$/),
    text: z.string().min(1),
    created_at: z.string(),
    run_mode: z.enum(["bounded", "durable"]).optional(),
    command: z.enum(["steer", "author_choice"]).optional(),
    run_id: z.string().min(1).optional(),
    expected_goal_version: z.number().int().gte(1).optional(),
    delivery_status: z.literal("rejected").optional(),
    rejection_reason: z.string().optional(),
    author_action: z
      .object({
        source_turn_ref: z.string().min(1),
        action_id: z.string().min(1),
        action_type: z.literal("author_choice"),
        target_ref: z.string().min(1),
        idempotency_key: z.string().min(1),
        candidate_ref: z.string().min(1).optional(),
        payload: z
          .object({
            submission_id: z.string().min(1),
            question_ref: z.string().min(1),
            expected_goal_version: z.number().int().gte(1),
            text: z.string().min(1).optional(),
            run_id: z.string().min(1).optional(),
          })
          .strict(),
      })
      .strict()
      .optional(),
  })
  .strict();
export type UserMessageSubmission = z.infer<typeof UserMessageSubmissionSchema>;
