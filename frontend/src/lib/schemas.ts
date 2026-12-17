// 手写精简的前端 wire Zod Schema 与类型（原 JSON Schema / codegen 管线已退役）。
import { z } from "zod";

const CandidateStatusSchema = z.enum([
      "TENTATIVE",
      "ACCEPTED",
      "EDITED_ACCEPTED",
      "DISCARDED",
      "SUPERSEDED",
      "INVALIDATED",
      "ARCHIVED",
    ]);
const CandidateFocusSchema = z.enum(["prose_creation_target_occupied", "author_resolved_by_successor"]);
const CandidateActionSchema = z.enum(["accept", "edit_then_accept", "discard", "discuss_candidate", "close_candidate", "join_revision", "separate_revision"]);
export const CandidateStatus = CandidateStatusSchema.enum;
export const CandidateFocus = CandidateFocusSchema.enum;
export const CandidateAction = CandidateActionSchema.enum;

export function fulfilledByWork(entry: AdoptionInboxEntry) {
  return entry.adoption_status === CandidateStatus.ACCEPTED && typeof entry.adopted_effect?.fulfilled_by === "string";
}

export const ArtifactAdoptionEntrySchema = z
  .object({
    artifact_id: z.string(),
    artifact_type: z.string(),
    title: z.string().optional(),
    adoption_status: CandidateStatusSchema,
    requires_adoption: z.boolean(),
    revision_base: z.string().nullable().optional(),
    supersedes_artifact_id: z.string().nullable().optional(),
    payload: z.record(z.string(), z.unknown()).optional(),
    adopted_effect: z.record(z.string(), z.unknown()).nullable().optional(),
    source_turn_ref: z.string().nullable().optional(),
    source_tool_result_ref: z.string().nullable().optional(),
  })
  .catchall(z.any());
export type ArtifactAdoptionEntry = z.infer<typeof ArtifactAdoptionEntrySchema>;

// Work-wide projection of actual author decisions, not historical card state.
const AdoptedSolutionSchema = z.object({
  artifact_ref: z.string().min(1),
  title: z.string(),
  source_delivered_at: z.iso.datetime(),
  decision_ref: z.string().min(1),
});
const OriginalIdentitySchema = z.object({
  target_ref: z.string().min(1),
  source_turn_ref: z.string().min(1),
  action_id: z.string().min(1),
});
const DraftSourceSchema = z.object({
  artifact_ref: z.string().min(1),
  title: z.string().optional(),
  source_delivered_at: z.iso.datetime().optional(),
});
const ContextReviewSchema = z.enum(["formal_context_basis_changed", "formal_context_basis_unknown"]);
const ChangedScopeSchema = z.enum(["prose", "profile", "characters", "rules", "foreshadowing", "outline"]);
export type ChangedScope = z.infer<typeof ChangedScopeSchema>;
const DiscussionReasonSchema = z.enum([
    ...ContextReviewSchema.options,
    "character_revision_target_changed",
    "prose_base_changed",
    "setting_category_required",
    "setting_revision_target_changed",
    "work_profile_review_required",
    "work_decision_changed",
  ]);
export const DiscussionReason = DiscussionReasonSchema.enum;

export const AdoptionActionSchema = z.object({
  action_id: z.string().min(1),
  action_type: CandidateActionSchema,
  source_turn_ref: z.string().min(1),
  target_ref: z.string().min(1),
  enabled: z.literal(true),
  idempotency_key: z.string().optional(),
  solution: AdoptedSolutionSchema.optional(),
  also_close: z.array(OriginalIdentitySchema).min(1).optional(),
  changed_scopes: z.array(ChangedScopeSchema).optional(),
  discussion_reason: DiscussionReasonSchema.optional(),
});
export type AdoptionAction = z.infer<typeof AdoptionActionSchema>;

export const EditedProseItemSchema = z.object({
  item_id: z.string().min(1),
  body: z.string(),
});
export type EditedProseItem = z.infer<typeof EditedProseItemSchema>;
export type AdoptionEdit = string | EditedProseItem[];
const AuthorEditSchema = z.union([
  z.object({ edited_content: z.string() }),
  z.object({ edited_items: z.array(EditedProseItemSchema).min(1) }),
]);
export type AuthorEdit = z.infer<typeof AuthorEditSchema>;
export const AdoptionPreviewSchema = z.object({ preview: z.string() });
export const MaterialBasisSchema = z.array(
  z.object({
    kind: z.string(),
    ref: z.string().min(1),
    version: z.string().min(1),
    observation_refs: z.array(z.string().min(1)).min(1),
    source_session_id: z.string().min(1).optional(),
  }),
);
const AssetValueSchema = z.json();
const AssetIdentitySchema = z.object({
  ref: z.string().min(1),
  material_version: z.string().min(1),
});
const ArchiveAssetFactSchema = z.union([
  AssetIdentitySchema.extend({ data: z.record(z.string(), AssetValueSchema) }),
  AssetIdentitySchema.extend({
    part_index: z.number().int().nonnegative(),
    part_count: z.number().int().positive(),
    path: z.array(z.union([z.string(), z.number().int().nonnegative()])).min(1),
    value: AssetValueSchema,
    text_offset: z.number().int().nonnegative().optional(),
    text_total: z.number().int().positive().optional(),
  }),
]);
export type ArchiveAssetFact = z.infer<typeof ArchiveAssetFactSchema>;

const MaterialReadStatusSchema = z.enum(["ok", "partial", "truncated"]);
export const MaterialReadStatus = MaterialReadStatusSchema.enum;
export const CandidateMaterialsSchema = z.object({
  work_id: z.string().min(1),
  artifact_id: z.string().min(1),
  evidence: z.array(
    z.discriminatedUnion("available", [
      z.object({ available: z.literal(false), kind: z.string() }),
      z.object({
        available: z.literal(true),
        kind: z.string(),
        recorded_at: z.iso.datetime(),
        label: z.string().nullable(),
        read_status: MaterialReadStatusSchema,
        coverage: z.object({
          kind: z.string().optional(),
          offset: z.number().int().nonnegative().optional(),
          returned: z.number().int().nonnegative().optional(),
          total: z.number().int().nonnegative().optional(),
        }),
        text: z.string().optional(),
        facts: z.array(ArchiveAssetFactSchema).min(1).optional(),
        chapter_context: z.string().nullable(),
      }).refine((source) => (source.text !== undefined) !== (source.facts !== undefined),
        { message: "Material evidence must have exactly one content representation" }),
    ]),
  ),
});
export type CandidateMaterials = z.infer<typeof CandidateMaterialsSchema>;

export const WorldSettingReplacementSchema = z.object({
  before: z.string(),
  version: z.number().int().positive(),
});
export const CharacterProfileFieldsSchema = z.object({
  name: z.string().optional(),
  role: z.string().nullable().optional(),
  narrative_role: z.string().nullable().optional(),
  summary: z.string().nullable().optional(),
  aliases: z.array(z.string()).optional(),
});
export type ProfileEdit = z.infer<typeof CharacterProfileFieldsSchema>;
export const PersonSchema = CharacterProfileFieldsSchema.extend({
  id: z.string().min(1),
  name: z.string().min(1),
  aliases: z.array(z.string()),
  role: z.string().nullable(),
  summary: z.string().nullable(),
  narrative_role: z.string().nullable(),
});
export type Person = z.infer<typeof PersonSchema>;
const FirstProfileTargetSchema = z.object({
  ref: z.string().startsWith("character:"),
  name: z.string().min(1),
  preview: z.string().min(1),
});
const PersonSettingSchema = z.object({
  id: z.string().min(1),
  name: z.string().min(1),
  count: z.number().int().positive(),
  preview: z.string().min(1),
  sketch: z.string().min(1).nullish(),
});
export type PersonSetting = z.infer<typeof PersonSettingSchema>;
export const PeopleSchema = z.object({
  work_id: z.string().min(1),
  profiles: z.array(PersonSchema),
  settings: z.array(PersonSettingSchema),
});
export const CharacterPassageSchema = z.object({
  ref: z.string().min(1),
  name: z.string().min(1),
  event: z.string().min(1),
  quote: z.string().min(1),
  chapter_id: z.string().min(1),
  source_hash: z.string().min(1),
  ordinal: z.number().int().nonnegative(),
  title: z.string(),
  position_label: z.string(),
});
export type CharacterPassage = z.infer<typeof CharacterPassageSchema>;
export const CharacterPassagesSchema = z.object({
  work_id: z.string(),
  entries: z.array(CharacterPassageSchema),
});
const CharacterRevisionSchema = z.object({
  target_name: z.string(),
  before: CharacterProfileFieldsSchema,
  basis: z.object({ kind: z.string(), ref: z.string() }).optional(),
});
export const CharacterDraftSchema = z.discriminatedUnion("mode", [
  z.object({ mode: z.literal("create"), name: z.string().trim().min(1), profile_for: FirstProfileTargetSchema.optional() }),
  z.object({ mode: z.literal("revise"), revision: CharacterRevisionSchema }),
]);
export type CharacterDraftData = z.infer<typeof CharacterDraftSchema>;
export const CharacterChangesSchema = z.object({
  before: CharacterProfileFieldsSchema,
  after: CharacterProfileFieldsSchema,
});
export const HistoricalOutlineChapterSchema = z.union([
  z.string(),
  z.object({
    seq: z.number().int().positive().optional(),
    title: z.string().optional(),
    summary: z.string().optional(),
  }),
]);
export const ProseRevisionItemsSchema = z
  .array(
    EditedProseItemSchema.extend({
      before: z.string(),
      scene_seq: z.number().int().positive(),
      target_segment_refs: z.array(z.string()).min(1),
      operation: z.enum(["replace_text", "replace_range"]).optional(),
    }),
  )
  .min(1);

export const VolumePlanSchema = z.object({ title: z.string(), chapters: z.array(z.string()).min(1) });
export type VolumePlan = z.infer<typeof VolumePlanSchema>;
const OutlineEditSchema = z.object({
  artifact_ref: z.string().startsWith("artifact:"),
  source_turn_ref: z.string().min(1),
  volume_plan: VolumePlanSchema,
}).strict();
export type OutlineEdit = z.infer<typeof OutlineEditSchema>;
export const AdoptionInboxEntrySchema = ArtifactAdoptionEntrySchema.extend({
  edited_volume_plan: VolumePlanSchema.optional(),
  volume_changes: z.record(z.string(), z.array(z.tuple([z.enum(["same", "prior", "current"]), z.string()]))).optional(),
  source_interaction_id: z.string().min(1),
  source_session_id: z.string().min(1),
  source_turn_ref: z.string().min(1),
  source_delivered_at: z.iso.datetime(),
  decision_group_ref: z.string().min(1),
  draft_number: z.number().int().positive().optional(),
  draft_origin:z.string().min(1).optional(),
  attention_reason: CandidateFocusSchema.optional(),
  author_attention: z.object({
    action_id: z.string(),
    action_type: CandidateActionSchema.extract(["close_candidate", "join_revision", "separate_revision"]),
    solution: AdoptedSolutionSchema.optional(),
    revision: z.number().int().positive(),
    decision_ref: z.string(),
    session_id: z.string(),
  }).optional(),
  revision_source: DraftSourceSchema.optional(),
  discussion_source: DraftSourceSchema.optional(),
  comparison_source: DraftSourceSchema.optional(),
  available_actions: z.array(AdoptionActionSchema),
  editable_chapter_title: z.string().optional(),
  edited_chapter_title: z.string().optional(),
  edited_content: z.string().optional(),
  edited_items: z.array(EditedProseItemSchema).optional(),
});
export type AdoptionInboxEntry = z.infer<typeof AdoptionInboxEntrySchema>;

export const AuthorChoiceType = "author_choice";
export const QuestionStatus = z.enum(["open", "answered", "closed"]).enum;
export const QuestionResponseKind = z.enum(["choice", "free_text", "defer", "inquire"]).enum;
export const AuthorChoiceActionSchema = z.union([
  z
    .object({
      action_id: z.string().min(1),
      action_type: z.literal(AuthorChoiceType),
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
      action_type: z.literal(AuthorChoiceType),
      label_key: z.enum(["author_question.reply", "author_question.defer", "author_question.inquire"]),
      label: z.string().optional(),
      source_turn_ref: z.string(),
      target_ref: z.string(),
      enabled: z.boolean().optional(),
      idempotency_key: z.string(),
      question_ref: z.string().min(1),
      expected_goal_version: z.number().int().gte(1),
      response_kind: z.enum(["free_text", "defer", "inquire"]),
    })
    .strict(),
]);
export type AuthorChoiceAction = z.infer<typeof AuthorChoiceActionSchema>;

export const QuestionSkipSchema = z.object({
  action_type: z.literal("skip_question"),
  question_ref: z.string().min(1),
  expected_goal_version: z.number().int().positive(),
});
export type QuestionSkip = z.infer<typeof QuestionSkipSchema>;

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
    goal: z.object({
      text: z.string(),
      version: z.number().int().positive(),
      target: z
        .object({
          position_label: z.string(),
          title: z.string(),
          goal_version: z.number().int().positive(),
          relative_position: z.object({
            prior_empty: z.number().int().nonnegative(),
            prior_unwritten: z.number().int().nonnegative(),
            following_with_prose: z.number().int().nonnegative(),
            unknown_volumes_before: z.number().int().nonnegative(),
            unknown_volumes_after: z.number().int().nonnegative(),
            nearest_prior_prose: z.object({ position_label: z.string() }).nullable(),
            nearest_following_prose: z.object({ position_label: z.string() }).nullable(),
          }),
        })
        .nullable()
        .optional(),
    }),
    open_question_refs: z.array(z.string()).optional(),
    available_actions: z.array(QuestionSkipSchema).optional(),
    waiting_question_refs: z.array(z.string()).optional(),
    saved_answer_count: z.number().int().nonnegative().optional(),
    runtime_live: z.boolean(),
  })
  .catchall(z.any());
export type AgentRunState = z.infer<typeof AgentRunStateSchema>;
export type CreationTarget = NonNullable<AgentRunState["goal"]["target"]>;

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

export const WorkDecisionActionKindSchema = z.enum([
  "adjust_work_decision",
  "withdraw_work_decision",
]);
export const WorkDecisionActionKind = WorkDecisionActionKindSchema.enum;
const WorkDecisionActionSchema = z.object({
  action_type: WorkDecisionActionKindSchema,
  action_id: z.string().min(1),
  revision_ref: z.string().min(1),
  target_ref: z.string().min(1),
});
export const WorkDecisionSubjectSchema = z
  .object({
    kind: z.literal("character").optional(),
    name: z.string().optional(),
    ref: z.string().optional(),
  })
  .nullable();
export const WorkDecisionScopeSchema = z.discriminatedUnion("kind", [
  z.object({ kind: z.literal("work") }),
  z.object({ kind: z.literal("chapter"), ref: z.string(), title: z.string().optional() }),
]);
export const WorkDecisionOperation = z.enum(["record", "adjust", "withdraw", "defer"]).enum;
const WorkDecisionValuesSchema = z.object({
  decision_ref: z.string().min(1),
  revision_ref: z.string().min(1),
  statement: z.string(),
  operation: z.enum(WorkDecisionOperation),
  question: z.string().optional(),
  options: z.array(z.string()).optional(),
  subject: WorkDecisionSubjectSchema,
  scope: WorkDecisionScopeSchema,
});
export const WorkDecisionSchema = WorkDecisionValuesSchema.extend({
  has_original: z.boolean(),
  available_actions: z.array(WorkDecisionActionSchema),
}).refine((item) =>
  item.available_actions.every(
    (action) =>
      action.revision_ref === item.revision_ref && action.target_ref === item.decision_ref,
  ),
);
export const WorkDecisionReceiptSchema = z.discriminatedUnion("outcome", [
  WorkDecisionValuesSchema.extend({
    outcome: z.enum(["committed", "replayed"]),
    active: z.boolean(),
  }),
  z.object({ outcome: z.literal("unresolved"), reason: z.string() }),
]);
export const WorkDecisionsReplySchema = z.object({
  work_id: z.string(),
  session_id: z.string(),
  decisions: z.array(WorkDecisionSchema),
  more: z.boolean(),
});
export const DecisionSourceSchema = z.object({
  work_id: z.string(),
  revision_ref: z.string(),
  original: z.string(),
});
export const MainOutlineSchema = z.object({ id: z.string(), main_outline_text: z.string() });
export const WorkDecisionMutationSchema = z.object({
  received: z.literal(true),
  action_status: z.literal("work_decision"),
  receipt_id: z.string(),
  decision_ref: z.string(),
  duplicate: z.boolean(),
  current: WorkDecisionValuesSchema.nullable(),
});
export type WorkDecisionAction = z.infer<typeof WorkDecisionActionSchema>;
export type WorkDecision = z.infer<typeof WorkDecisionSchema>;
export type WorkDecisionReceipt = z.infer<typeof WorkDecisionReceiptSchema>;

export const TurnResultV3Schema = z
  .object({
    schema_version: z.string().optional(),
    turn_id: z.string().min(1),
    interaction_id: z.string().min(1).optional(),
    work_decisions:z.array(WorkDecisionReceiptSchema).optional(),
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
          response_kind: z.enum(QuestionResponseKind).optional(),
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
            after_answer: z.enum(["ask_next", "resume", "finish"]).optional(),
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
        origin_ref:z.string().min(1).optional(),
        confirmation_ref: z.string().min(1).optional(),
        confirmation_order: z.array(z.string().min(1)).optional(),
        later_ref: z.string().min(1).optional(),
        later_version: z.string().min(1).optional(),
        later_statement: z.string().min(1).optional(),
        goal_quote: z.string().min(1).optional(),
        independent: z.boolean().optional(),
        answer_scope:z.literal("current_goal").optional(),
        preview_only:z.boolean().optional(),
        material_refs: z.array(z.string().min(1)).optional(),
        options: z.array(
          z
            .object({
              label: z.string().min(1),
              value: z.string().min(1),
              effect: z.string().min(1).optional(),
              kind: z.enum(["choice", "free_text"]).optional(),
              candidate_effect: AdoptionActionSchema.optional(),
              recommended: z.boolean().optional(),
            })
            .strict(),
        ),
        status: z.enum(QuestionStatus),
        close_reason: z
          .enum(["answered", "deferred", "superseded", "transferred", "covered", "cancelled", "terminal", "runtime_lost"])
          .nullable()
          .optional(),
        provider_call_ref: z.string().min(1),
        submission_id: z.string().min(1).optional(),
        committed_candidate_effect: AdoptionActionSchema.extend({
          author_input_ref: z.string().min(1),
          receipt: z.record(z.string(), z.unknown()),
        }).optional(),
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
    action_status: z.enum([
      "adopted", "discarded", "already_resolved", "corrected",
      "discussion_required", "discussion_started", "closed", "joined", "separated",
    ]),
    duplicate: z.boolean(),
    receipt_id: z.string().min(1),
    decision_ref: z.string().optional(),
    source_turn_ref: z.string().min(1).optional(),
    target_artifact_ref: z.string().optional(),
  })
  .catchall(z.unknown());
export type AuthorActionResult = z.infer<typeof AuthorActionResultSchema>;

export const MaterialReferenceSchema=z.object({
  volume_plan: VolumePlanSchema.optional(),
  edited_content:z.string().min(1).optional(),
  edited_chapter_title: z.string().min(1).optional(),
  source_turn_ref:z.string().min(1), candidate_ref:z.string().startsWith("artifact:"), read_only:z.boolean().optional(),
  byte_range:z.tuple([z.number().int().nonnegative(),z.number().int().positive()]).optional(),
});
export type MaterialReference=z.infer<typeof MaterialReferenceSchema>;

export const QuestionWaitSchema=z.object({
  run_id:z.string().min(1),origin_ref:z.string().min(1),question:z.string().min(1),
  remaining:z.number().int().positive(),changed:z.boolean()
});
export type QuestionWait=z.infer<typeof QuestionWaitSchema>;
// 本机只记作者尚未提交的输入、引用与阅读位置，动作资格来自作品当前查询。
const ReadingPageSchema=z.object({
  chapterTitle: z.string().optional(),
  profileEdit: CharacterProfileFieldsSchema.strict().optional(),
  volumePlan: VolumePlanSchema.optional(),
  top:z.number().optional(),changeTop:z.number().optional(),
  edit:z.union([z.string(),z.array(EditedProseItemSchema)]).optional(),
});
export const ComposerDraftsSchema=z.object({
  sessions:z.record(z.string(),z.object({
    text:z.string().optional(),reading:z.string().optional(),material:MaterialReferenceSchema.optional(),
    submittedTurnId:z.string().min(1).optional(),
    replies:z.record(z.string(),z.string()).optional()
  })),
  pages:z.record(z.string(),ReadingPageSchema)
});
export type ComposerDrafts=z.infer<typeof ComposerDraftsSchema>;
export type ReadingPage=z.infer<typeof ReadingPageSchema>;

const ProseEditSchema = z.object({
  artifact_ref: z.string().min(1),
  source_turn_ref: z.string().min(1),
  edited_content: z.string().min(1),
  edited_chapter_title: z.string().min(1).optional(),
}).strict();
export type ProseEdit = z.infer<typeof ProseEditSchema>;

export const UserMessageSubmissionSchema = z
  .object({
    turn_id: z.string().regex(/^[A-Za-z0-9_-]{1,128}$/),
    work_id: z.string().regex(/^[A-Za-z0-9_-]{1,128}$/),
    session_id: z.string().regex(/^[A-Za-z0-9_-]{1,128}$/),
    text: z.string().min(1),
    created_at: z.string(),
    run_mode: z.enum(["bounded", "durable"]).optional(),
    material: MaterialReferenceSchema.optional(),
    command: z.enum(["steer", "author_choice"]).optional(),
    run_id: z.string().min(1).optional(),
    expected_goal_version: z.number().int().gte(1).optional(),
    visible_material_ref: z.string().min(1).optional(),
    delivery_status: z.literal("rejected").optional(),
    rejection_reason: z.string().optional(),
    author_action: z
      .object({
        source_turn_ref: z.string().min(1),
        action_id: z.string().min(1),
        action_type: z.literal(AuthorChoiceType),
        target_ref: z.string().min(1),
        idempotency_key: z.string().min(1),
        candidate_ref: z.string().min(1).optional(),
        payload: z
          .object({
            submission_id: z.string().min(1),
            prose_edit: ProseEditSchema.optional(),
            outline_edit: OutlineEditSchema.optional(),
            profile_edit: CharacterProfileFieldsSchema.strict().optional(),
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

// Current reading and archive wire facts. Position identities and content
// identities are deliberately distinct. Missing facts are not zero counts.
const FactCountSchema = z.number().int().nonnegative();
const PositionSeqSchema = z.number().int().positive();

const StructurePositionSchema = z.object({
  slot_ref: z.string().min(1),
  title: z.string(),
  position_label: z.string(),
  seq: PositionSeqSchema,
});

// The directory supplies the actual deterministic author action. It has no
// fictional source turn or candidate identity.
export const StructureCorrectionActionSchema = z.object({
  action_type: z.literal("remove_empty_chapter"),
  action_id: z.string().min(1),
  work_id: z.string().min(1),
  target_ref: z.string().min(1),
  payload: z.object({
    slot_ref: z.string().min(1),
    owner_ref: z.string().min(1),
    binding_revision: PositionSeqSchema,
  }),
});
export type StructureCorrectionAction = z.infer<typeof StructureCorrectionActionSchema>;

// One outbound author-decision contract, with distinct actual source identities.
const CandidateDecisionIdentitySchema = AdoptionActionSchema.omit({
  enabled: true,
  also_close: true,
  action_type: true,
  discussion_reason: true,
  changed_scopes: true,
});
const DiscussionSubmissionIdSchema = z.string().regex(/^[A-Za-z0-9_-]{1,128}$/);
const CandidateDecisionCommandSchema = z.discriminatedUnion("action_type", [
  CandidateDecisionIdentitySchema.extend({
    action_type: z.literal(CandidateAction.accept),
    discussion_reason: ContextReviewSchema.optional(),
    discussion_submission_id: DiscussionSubmissionIdSchema.optional(),
    payload: z.undefined().optional(),
  }),
  CandidateDecisionIdentitySchema.extend({
    action_type: z.literal(CandidateAction.discuss_candidate),
    discussion_submission_id: DiscussionSubmissionIdSchema.optional(),
    payload: AuthorEditSchema.optional(),
  }),
  CandidateDecisionIdentitySchema.extend({
    action_type: z.enum([CandidateAction.join_revision, CandidateAction.separate_revision]),
    payload: z.undefined().optional(),
  }),
  CandidateDecisionIdentitySchema.extend({
    action_type: z.literal(CandidateAction.close_candidate),
    solution: AdoptedSolutionSchema,
    also_close: AdoptionActionSchema.shape.also_close,
    payload: z.undefined().optional(),
  }),
  CandidateDecisionIdentitySchema.extend({
    action_type: z.literal(CandidateAction.discard),
    payload: z.undefined().optional(),
  }),
  CandidateDecisionIdentitySchema.extend({
    action_type: z.literal(CandidateAction.edit_then_accept),
    discussion_reason: ContextReviewSchema.optional(),
    discussion_submission_id: DiscussionSubmissionIdSchema.optional(),
    payload: AuthorEditSchema,
  }),
]);
export const AuthorDecisionCommandSchema = z.union([
  CandidateDecisionCommandSchema,
  StructureCorrectionActionSchema,
]);
export type AuthorDecisionAction = AdoptionAction | StructureCorrectionAction;

const ChapterPositionSchema = StructurePositionSchema.extend({
  volume_ref: z.string().min(1),
  local_seq: PositionSeqSchema,
  chapter_seq_complete: z.boolean(),
  word_count: FactCountSchema,
  summary: z.string().nullable(),
  plan_text: z.string(),
  available_actions: z.array(StructureCorrectionActionSchema).max(1),
});

export const TocChapterSchema = z.discriminatedUnion("occupancy", [
  ChapterPositionSchema.extend({
    occupancy: z.literal("empty"),
    id: z.null(),
    has_prose: z.null(),
  }),
  ChapterPositionSchema.extend({
    occupancy: z.literal("occupied"),
    id: z.string().min(1),
    has_prose: z.boolean(),
  }),
]);
export type TocChapter = z.infer<typeof TocChapterSchema>;

const VolumePositionSchema = StructurePositionSchema.extend({
  blueprint_text: z.string(),
});

export const TocVolumeSchema = z.discriminatedUnion("occupancy", [
  VolumePositionSchema.extend({
    occupancy: z.literal("empty"),
    id: z.null(),
    children_known: z.literal(false),
    chapters: z.array(TocChapterSchema).max(0),
  }),
  VolumePositionSchema.extend({
    occupancy: z.literal("occupied"),
    id: z.string().min(1),
    children_known: z.literal(true),
    chapters: z.array(TocChapterSchema),
  }),
]);
export type TocVolume = z.infer<typeof TocVolumeSchema>;

export const TocDataSchema = z.object({
  work_id: z.string().min(1),
  work_title: z.string(),
  total_word_count: FactCountSchema,
  known_chapter_positions: FactCountSchema,
  unknown_volume_positions: FactCountSchema,
  volumes: z.array(TocVolumeSchema),
});
export type TocData = z.infer<typeof TocDataSchema>;

const MentionCursorSchema = z.object({
  offset: z.number().int().positive(),
  version: z.string().min(1),
});
export const MentionPageSchema = z.object({
  work_id: z.string().min(1),
  query: z.string().min(1),
  scanned: FactCountSchema,
  total_chapters: FactCountSchema,
  next: MentionCursorSchema.nullable(),
  hits: z.array(
    z.object({
      chapter_id: z.string().min(1),
      title: z.string(),
      position_label: z.string(),
      source_hash: z.string().min(1),
      count: z.number().int().positive(),
      preview: z.string(),
    }),
  ),
});
export type MentionPage = z.infer<typeof MentionPageSchema>;
export type MentionHit = MentionPage["hits"][number];
export const ChapterContentSchema = z.object({
  source_hash: z.string().min(1),
  id: z.string().min(1),
  work_id: z.string().min(1),
  title: z.string(),
  reachable: z.boolean(),
  position_label: z.string(),
  word_count: FactCountSchema,
  has_prose: z.boolean(),
  content: z.string(),
});
export type ChapterContent = z.infer<typeof ChapterContentSchema>;

const EditableProfileSchema = z.object({
  pen_name: z.string().nullable(),
  synopsis: z.string().nullable(),
  tags: z.string().nullable(),
  style_summary: z.string().nullable(),
  writing_status: z.string().nullable(),
  title: z.string(),
  genre: z.string().nullable(),
  premise: z.string().nullable(),
  theme: z.string().nullable(),
  main_goal: z.string().nullable(),
  core_selling_point: z.string().nullable(),
  target_reader: z.string().nullable(),
  tone_preference: z.string().nullable(),
  planned_volumes: z.number().int().nullable(),
  target_length: z.number().int().nullable(),
  serial_form: z.string().nullable(),
});
export const ProfileKey = EditableProfileSchema.keyof().enum;
export type ProfileKey = keyof typeof ProfileKey;
export type ProfileChanges = Partial<z.infer<typeof EditableProfileSchema>> & {
  cover?: string | null;
};
const EditProfileActionSchema = z.object({
  action_type: z.literal("edit_work_profile"),
  action_id: z.string().min(1),
  revision: FactCountSchema,
});
export type EditProfileAction = z.infer<typeof EditProfileActionSchema>;
export const ProfileReceiptSchema = z.object({
  received: z.literal(true),
  action_status: z.literal("profile_saved"),
  receipt_id: z.string().min(1),
  duplicate: z.boolean(),
});
export const CoverReplySchema = z.object({
  work_id: z.string().min(1),
  cover: z.string().nullable(),
});
export const WorkProfileSchema = EditableProfileSchema.extend({
  id: z.string().min(1),
  has_main_outline: z.boolean(),
  has_cover: z.boolean(),
  available_actions: z.array(EditProfileActionSchema),
  last_created_at: z.iso.datetime().nullable(),
  status: z.string(),
  revision: FactCountSchema,
  updated_at: z.string(),
}).refine((profile) =>
  profile.available_actions.every((action) => action.revision === profile.revision),
);
export type WorkProfile = z.infer<typeof WorkProfileSchema>;

export const WorkStatsSchema = z.object({
  words_total: FactCountSchema,
  words_today: FactCountSchema,
  volumes: FactCountSchema,
  chapters: FactCountSchema,
  volume_positions: FactCountSchema,
  chapter_positions: FactCountSchema,
  empty_chapter_positions: FactCountSchema,
  unknown_volume_positions: FactCountSchema,
  chapters_with_prose: FactCountSchema,
  drafts_total: FactCountSchema,
  drafts_accepted: FactCountSchema,
  settings:FactCountSchema,
  characters: FactCountSchema,
  memory_items: FactCountSchema,
});
export type WorkStats = z.infer<typeof WorkStatsSchema>;