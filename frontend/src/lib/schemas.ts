// 手写精简的前端 wire Zod Schema 与类型（原 JSON Schema / codegen 管线已退役）。
import { z } from "zod";

export const ArtifactAdoptionEntrySchema = z
  .object({
    artifact_id: z.string(),
    artifact_type: z.string(),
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

export const CandidateDirectionSchema = z
  .object({
    kind: z.literal("creative_direction").optional(),
    direction_id: z.string().min(1),
    title: z.string().min(1),
    pitch: z.string().min(1),
    tone_tags: z.array(z.string().min(1)),
    risk_hint: z.enum(["low", "medium", "high"]).optional(),
    adoption_status: z.literal("not_adopted"),
  })
  .strict();
export type CandidateDirection = z.infer<typeof CandidateDirectionSchema>;

export const UiCardSchema = z
  .object({
    card_type: z.enum(["candidate_set", "confirmation_card", "result_card"]),
    priority: z.string().optional(),
    visibility: z.string().optional(),
    title: z.string().optional(),
    body: z.string().optional(),
    artifact_refs: z.array(z.string()).optional(),
    candidate_set_ref: z.string().optional(),
    artifact_type: z.string().optional(),
    items: z.array(z.record(z.string(), z.any())).optional(),
    formatting_preview: z.string().optional(),
    tentative: z.boolean().optional(),
    revision_of: z.string().nullable().optional(),
    revision_reason: z.string().nullable().optional(),
    quality_finding_refs: z.array(z.string()).optional(),
    behavior_ref: z.string().optional(),
    target_ref: z.string().optional(),
  })
  .strict();
export type UiCard = z.infer<typeof UiCardSchema>;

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
      trace_ref: z.string().optional(),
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
      trace_ref: z.string().optional(),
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
    run_mode: z.enum(["bounded", "durable"]),
    status: z.string(),
    phase: z.string(),
    long_run_task_ref: z.string().nullable().optional(),
    workspace_id: z.string().nullable().optional(),
    work_id: z.string().nullable().optional(),
    session_id: z.string().nullable().optional(),
    parent_turn_ref: z.string().nullable().optional(),
    origin_turn_ref: z.string().nullable().optional(),
    origin_frame_ref: z.string().nullable().optional(),
    profile_ref: z.string().nullable().optional(),
    trigger: z.record(z.string(), z.any()).nullable().optional(),
    current_activity: z
      .object({
        kind: z.string().optional(),
        phase: z.string().optional(),
        completed_steps: z.number().int().optional(),
        total_steps: z.number().int().optional(),
      })
      .catchall(z.any())
      .nullable()
      .optional(),
    goal: z.record(z.string(), z.any()).optional(),
    plan_ref: z.string().nullable().optional(),
    plan_version: z.number().int().nullable().optional(),
    current_step_ref: z.string().nullable().optional(),
    completed_step_refs: z.array(z.string()).optional(),
    pending_artifact_refs: z.array(z.string()).optional(),
    interrupt_state: z.record(z.string(), z.any()).optional(),
    budget: z.record(z.string(), z.any()).optional(),
    consumed_budget: z.record(z.string(), z.any()).optional(),
    provider_usage: z
      .object({
        consumed: z.number().int().gte(0),
        reserved: z.number().int().gte(0),
        available: z.number().int().gte(0).nullable(),
      })
      .strict()
      .optional(),
    current_task: z.boolean().optional(),
    remaining_steps: z.number().int().optional(),
    recovered: z.boolean().optional(),
    runtime_live: z.boolean().nullable().optional(),
    long_run_task: z.record(z.string(), z.any()).nullable().optional(),
  })
  .catchall(z.any());
export type AgentRunState = z.infer<typeof AgentRunStateSchema>;

export const TurnResultV3Schema = z
  .object({
    schema_version: z.string().optional(),
    turn_id: z.string().min(1),
    interaction_id: z.string().min(1).optional(),
    parent_turn_id: z.string().nullable().optional(),
    frame_ref: z.string().optional(),
    phase: z.string(),
    status: z.string(),
    next_action: z.string().optional(),
    assistant_message: z.object({ text: z.string() }),
    frame_summary: z
      .object({
        frame_type: z.string().optional(),
        uncertainty: z.array(z.string()).optional(),
        frame_origin: z.string().nullable().optional(),
        goal_origin: z.string().nullable().optional(),
        model_interpretation_status: z.string().nullable().optional(),
      })
      .optional(),
    ui_cards: z.array(UiCardSchema).optional(),
    available_actions: z
      .array(
        z.object({
          action_id: z.string().min(1),
          action_type: z.string().min(1),
          label_key: z.string().optional(),
          source_turn_ref: z.string().optional(),
          target_ref: z.string().optional(),
          behavior_ref: z.string().optional(),
          candidate_set_ref: z.string().optional(),
          candidate_ref: z.string().optional(),
          enabled: z.boolean().optional(),
          idempotency_key: z.string().optional(),
          trace_ref: z.string().optional(),
          quality_finding_refs: z.array(z.string()).optional(),
          question_ref: z.string().min(1).optional(),
          expected_goal_version: z.number().int().gte(1).optional(),
          response_kind: z.enum(["choice", "free_text"]).optional(),
          label: z.string().min(1).optional(),
        }),
      )
      .optional(),
    candidate_directions: z.array(CandidateDirectionSchema).optional(),
    adoption_state: z
      .object({
        pending: z.array(z.any()),
        resolved: z.array(z.any()),
      })
      .optional(),
    behavior_state: z
      .object({
        active: z.record(z.string(), z.any()).nullable().optional(),
        history: z.array(z.record(z.string(), z.any())).optional(),
      })
      .optional(),
    quality_review: z
      .object({
        status: z.string(),
        policy_action: z.string(),
        review_status: z.string(),
        findings: z.array(
          z.object({
            quality_finding_id: z.string().min(1),
            quality_gate: z.string(),
            validator: z.string(),
            severity: z.string(),
            action: z.string(),
            summary: z.string().min(1),
            reasoning: z.string().min(1),
            confidence: z.number().gte(0).lte(1),
            impact_scope: z.enum(["local", "paragraph", "chapter"]),
            revision_scope: z.enum(["local", "paragraph", "chapter"]),
            evidence_spans: z
              .array(
                z.object({
                  text: z.string().min(1),
                  location: z.string().optional(),
                  sentence_start: z.number().int().gte(1),
                  sentence_end: z.number().int().gte(1),
                  start_offset: z.number().int().gte(0).optional(),
                  end_offset: z.number().int().gte(0).optional(),
                }),
              )
              .min(1),
            brief_field_refs: z.array(z.string()).optional(),
            suggested_revision: z
              .object({ instruction: z.string().optional() })
              .nullable()
              .optional(),
            can_override: z.boolean().optional(),
            scene_index: z.number().int().gte(1).nullable().optional(),
            scene_title: z.string().nullable().optional(),
          }),
        ),
      })
      .optional(),
    agent_run: z
      .object({
        run_id: z.string().optional(),
        run_mode: z.string().optional(),
        status: z.string().optional(),
        phase: z.string().optional(),
        parent_turn_ref: z.string().nullable().optional(),
        profile_ref: z.string().optional(),
        trigger: z
          .object({
            kind: z.string().optional(),
            receipt_id: z.string().nullable().optional(),
            action_id: z.string().nullable().optional(),
            action_type: z.string().nullable().optional(),
            source_turn_ref: z.string().nullable().optional(),
            source_surface_ref: z.string().nullable().optional(),
            target_artifact_ref: z.string().nullable().optional(),
            quality_finding_refs: z.array(z.string()).optional(),
          })
          .nullable()
          .optional(),
        long_run_task_ref: z.string().nullable().optional(),
        runtime_live: z.boolean().optional(),
      })
      .optional(),
    trace_summary: z
      .object({
        trace_ref: z.string().optional(),
        decision_type: z.string().optional(),
        frame_type: z.string().optional(),
        dialogue_goal: z.string().optional(),
        no_tool_reason: z.string().optional(),
        context_refs: z.array(z.record(z.string(), z.any())).optional(),
        has_context: z.boolean().optional(),
        orchestrator_decision: z.string().optional(),
        decision_id: z.string().optional(),
        reason_codes: z.array(z.string()).optional(),
        plan_ref: z.string().optional(),
        plan_goal: z.string().optional(),
        plan_actions: z.number().int().optional(),
        first_blocking_gate: z.string().nullable().optional(),
        gate_order_version: z.string().optional(),
        gate_results: z.array(z.record(z.string(), z.any())).optional(),
        recovery: z.string().optional(),
      })
      .catchall(z.any())
      .optional(),
    projection_refs: z
      .array(
        z.object({
          projection_type: z.string(),
          projection_id: z.string(),
          source_revision_refs: z.array(z.string()).optional(),
          refresh_status: z.string().nullable().optional(),
          projection_hint_id: z.string().nullable().optional(),
          reason: z.string().nullable().optional(),
          source_state_trace_ref: z.string().nullable().optional(),
        }),
      )
      .optional(),
    truthfulness: z
      .object({
        tool_called: z.boolean().optional(),
        tool_status: z.string().optional(),
        tool_name: z.string().optional(),
        artifact_adopted: z.boolean().optional(),
        production_write_performed: z.boolean().optional(),
        durable_behavior_opened: z.boolean().optional(),
        execution_blocked: z.boolean().optional(),
        decision_type: z.string().optional(),
        first_blocking_gate: z.string().nullable().optional(),
        reason_codes: z.array(z.string()).optional(),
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
      })
      .strict()
      .optional(),
    orchestrator_decision: z
      .object({
        decision_id: z.string().min(1),
        decision_type: z.enum([
          "downgrade_to_dialogue",
          "require_confirmation",
          "require_clarification",
          "reject",
          "fail_with_recovery",
          "allow_tool",
          "allow_agent_run",
          "reply_only",
          "exploration",
          "capability_gap",
          "replay_existing",
        ]),
        decision_status: z.enum(["decided", "failed", "emitted"]),
        first_blocking_gate: z.string().nullable().optional(),
        required_author_action: z.record(z.string(), z.any()).nullable().optional(),
        decision_trace_ref: z.string().nullable(),
      })
      .catchall(z.any())
      .nullable()
      .optional(),
  })
  .catchall(z.any());
export type TurnResultV3 = z.infer<typeof TurnResultV3Schema>;

const TurnAdoptionEntrySchema = ArtifactAdoptionEntrySchema.extend({
  payload: z.record(z.string(), z.unknown()),
});

export const TurnResultSchema = TurnResultV3Schema.extend({
  ui_cards: z.array(UiCardSchema).optional(),
  candidate_directions: z.array(CandidateDirectionSchema).optional(),
  adoption_state: z
    .object({
      pending: z.array(TurnAdoptionEntrySchema),
      resolved: z.array(TurnAdoptionEntrySchema),
    })
    .optional(),
}).superRefine((result, ctx) => {
  for (const [index, action] of (result.available_actions ?? []).entries()) {
    if (
      action.action_type === "author_choice" &&
      !AuthorChoiceActionSchema.safeParse(action).success
    ) {
      ctx.addIssue({
        code: "custom",
        message: "invalid author_choice source action",
        path: ["available_actions", index],
      });
    }
  }
});
export type TurnResult = z.infer<typeof TurnResultSchema>;

export const AuthorActionResultSchema = z
  .object({
    received: z.boolean(),
    action_status: z.string(),
    duplicate: z.boolean().optional(),
    receipt_id: z.string().nullable().optional(),
    run_id: z.string().min(1).optional(),
    run_mode: z.string().optional(),
    long_run_task_ref: z.string().nullable().optional(),
    turn_id: z.string().min(1).optional(),
    source_turn_ref: z.string().min(1).optional(),
    source_surface_ref: z.string().optional(),
    target_artifact_ref: z.string().optional(),
    profile_ref: z.string().optional(),
    goal: z.record(z.string(), z.any()).optional(),
    trigger: z.record(z.string(), z.any()).nullable().optional(),
    agent_run_state: AgentRunStateSchema.nullable().optional(),
    turn_results: z.array(TurnResultV3Schema).optional(),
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
    behavior_id: z.string().nullable().optional(),
    draft_chapter_ref: z.string().regex(/^chapter:[0-9a-fA-F-]{36}$/).optional(),
    finding_receipt_ref: z.string().uuid().optional(),
    volume_scope: z
      .object({
        next_seq: z.number().int().gte(1),
        current_volume_seq: z.number().int().gte(1),
        current_volume_title: z.string().min(1),
        next_chapter_seq: z.number().int().gte(1),
        existing_volume_count: z.number().int().gte(0),
        existing_chapter_count: z.number().int().gte(0),
      })
      .strict()
      .optional(),
    candidate_selection: z
      .object({
        source_turn_ref: z.string(),
        candidate_set_ref: z.string().optional(),
        candidate_ref: z.string(),
      })
      .strict()
      .optional(),
    command: z.enum(["steer", "author_choice"]).optional(),
    run_id: z.string().min(1).optional(),
    expected_goal_version: z.number().int().gte(1).optional(),
    delivery_status: z.literal("rejected").optional(),
    rejection_reason: z.string().optional(),
    author_limits: z.object({ max_steps: z.number().int().gte(1) }).strict().optional(),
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
          })
          .strict(),
      })
      .strict()
      .optional(),
  })
  .strict()
  .and(
    z.union([
      z.object({ command: z.literal("author_choice").optional() }),
      z.object({
        command: z.literal("steer"),
        run_id: z.string().min(1),
        expected_goal_version: z.number().int().gte(1),
      }),
    ]),
  );
export type UserMessageSubmission = z.infer<typeof UserMessageSubmissionSchema>;

export const LedgerThreadEntrySchema = z
  .object({
    id: z.string().min(1),
    ledger: z.enum(["arc", "conflict", "information", "emotion_curve", "promise"]),
    subject_label: z.string().min(1),
    subject_ref: z.string().nullable().optional(),
    status: z.string().min(1),
    payload: z.record(z.string(), z.any()).optional(),
    source_refs: z.array(z.string().min(1)).optional(),
    last_event_chapter: z.string().nullable().optional(),
  })
  .strict();
export type LedgerThreadEntry = z.infer<typeof LedgerThreadEntrySchema>;

export const LedgerThreadsSchema = z
  .object({
    arc: z.array(LedgerThreadEntrySchema),
    conflict: z.array(LedgerThreadEntrySchema),
    promise: z.array(LedgerThreadEntrySchema),
    information: z.array(LedgerThreadEntrySchema),
    emotion_curve: z.array(LedgerThreadEntrySchema),
  })
  .strict();
export type LedgerThreads = z.infer<typeof LedgerThreadsSchema>;
