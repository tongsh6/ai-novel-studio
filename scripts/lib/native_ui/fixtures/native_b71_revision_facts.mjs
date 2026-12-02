// B84 A2 + B71 修订批次测试族纯事实 owner：只提供内存字节/行，不创建目录、DB
// 或子进程。真实文件与 SQLite 模板在 `native_b71_revision_io_fixture.mjs`；
// 测试与 IO fixture 共享同一组事实，避免各自复制期望。本模块不 import 被测 SUT
// （canon 快照由消费者用既有纯函数合成后作为规格输入传入）。
import { TRACE as COPY_TRACE } from "../../../../frontend/src/lib/copy.ts";
import { createHash } from "node:crypto";
import { irBodyFromWire } from "./authoring_request_ir.mjs";

export const WORK = "11111111-1111-4111-8111-111111111111";
export const WORKSPACE = "22222222-2222-4222-8222-222222222222";
export const SESSION = "33333333-3333-4333-8333-333333333333";
export const MEMORY = "44444444-4444-4444-8444-444444444444";
export const USER_TURN = "turn-user-revision";
export const SOURCE_TURN = "turn-source-revision";
export const CHILD_TURN = "turn-child-revision";
export const SOURCE_RUN = "run-source-revision";
export const CHILD_RUN = "run-child-revision";
export const RECEIPT = "receipt-revision";
export const TRACE = "trace-revision";
export const CHAPTER_TITLE = "第02章：矿区追击战";
export const CHAPTER_BRIEF = `${CHAPTER_TITLE}。本章方向：短促的动作追击。`;
// WorkspaceChat.onDraftChapter 的真实可见命令模板；source 合成不得再写旁路假文本。
export const SOURCE_MESSAGE = `请根据已采纳章节计划生成${CHAPTER_BRIEF}正文草稿，保持为待采纳草稿。`;
export const ORIGINAL_BODY = "他猛地侧身。\n他一刀劈下。\n他反手格挡。\n他迈步逼近。\n他咬住暗号继续逼近。";
export const REVISED_BODY = "他侧身避开巡檢傀儡的第一击，退路在矿道尽头收窄。\n他反手格挡，借力滚进黑暗。\n他迈步逼近。\n他咬住暗号继续逼近。";
export const ITEM_ID = "revision-item-1";
export const FINDING_ID = "qf_slice_action_rhythm";
export const SEGMENT_VERSION = "authoring-run-segment/v1";

// 历史批次固定时刻：同一规格在 run 内只物化一次，不用 Date.now 污染指纹。
export const BASE_AT = Date.parse("2026-11-02T10:00:00.000Z");

export function iso(offsetMs) {
  return new Date(BASE_AT + offsetMs).toISOString();
}

function transcript(run, messages, system = { identity_ref: "identity:fixture-revision" }) {
  return {
    run,
    system,
    projection: {},
    messages,
    tools: [],
    base_refs: [],
    observation_refs: [],
    used_refs: [],
    call_ids: [],
  };
}

function assistant(pcall, prun, callId, name, args) {
  return {
    role: "assistant",
    provenance: "model",
    provider_call_ref: pcall,
    provider_run_ref: prun,
    blocks: [{ type: "tool_call", call_id: callId, name, arguments: args }],
  };
}

function validation(callId, status, reasonCode) {
  return {
    role: "tool",
    provenance: "tool_result",
    source_refs: [],
    versions: {},
    blocks: [{ type: "validation_result", call_id: callId, status, reason_code: reasonCode }],
  };
}

function pendingArtifact(artifactId, item, extra = {}) {
  return {
    artifact_id: artifactId,
    artifact_type: "prose_fragment",
    adoption_status: "TENTATIVE",
    requires_adoption: true,
    source_tool_result_ref: "tool-result-1",
    authoring_intent: null,
    target_chapter: CHAPTER_TITLE,
    target_chapter_ref: "chapter:chapter-2",
    payload: { items: [item], item_count: 1, title: `${CHAPTER_TITLE}正文草稿` },
    ...extra,
  };
}

export function sourceItem() {
  return {
    item_id: "source-item-1",
    title: `${CHAPTER_TITLE}正文草稿`,
    body: ORIGINAL_BODY,
    rationale: "根据已采纳章节计划生成待确认创作素材，未写入作品事实。",
  };
}

export function revisionItem() {
  return {
    item_id: ITEM_ID,
    title: `${CHAPTER_TITLE}正文草稿`,
    body: REVISED_BODY,
    rationale: "按质量发现只调整动作句段，原稿保留。",
  };
}

export function artifacts() {
  const source = pendingArtifact("as-original", { ...sourceItem(), provider_call_ref: "pcall-source" });
  const revision = pendingArtifact("as-revision", { ...revisionItem(), provider_call_ref: "pcall-2" }, { source_tool_result_ref: "tool-result-child" });
  revision.payload.revision_of = source.artifact_id;
  revision.payload.registration_source_ref = source.source_tool_result_ref;
  return { sourceArtifact: source, revisionArtifact: revision };
}

// Current selected-chapter source contract. These are independent fixture facts,
// not a replay of the verifier or a frozen old writer implementation.
const SOURCE_CHAPTER = "chapter:chapter-2";
const SOURCE_SYSTEM_RULES = { run_role: "judgment", instructions: "在作者明确授权内创作待采纳正文。",
  constitution_version: "fixture-constitution-v1", output_protocol_version: "fixture-tools-v1" };
const SOURCE_SYSTEM_IDENTITY = { version: "fixture-identity-v1", content_hash: createHash("sha256").update("测试产品身份").digest("hex") };
const SOURCE_AUTHORITY = { production_write: false, draft_chapter_ref: SOURCE_CHAPTER,
  allowed_tools: ["judgment", "prose_writing"] };
const SOURCE_MISSION_LABEL = "章功能定位：动作章";
const SOURCE_MISSION_REASONING = "本章集中写短促的追击，不提前揭示黑账。";
const SOURCE_MISSION = {
  mission_id: "cm-source", statement: "完成追击并保留悬念。", confidence: 0.9,
  must_advance: [{ text: "完成追击。", basis_ref: "plan:2:chapter_role", basis_label: SOURCE_MISSION_LABEL }],
  must_avoid: [], provider_call_ref: "pcall-mission",
};
const SOURCE_MISSION_REF = "mission:cm-source";
const SOURCE_OBSERVATION = "observation:source-empty-chapter";
const SOURCE_READ_QUERY = JSON.stringify({ chapter_ref: SOURCE_CHAPTER, offset: 0 });

export function sourceAuthority() { return structuredClone(SOURCE_AUTHORITY); }

function sourceReview() {
  return { review_status: "completed", findings: [finding()] };
}

function sourceQualitySource() {
  return { artifact_ref: "as-original", source_tool_result_ref: "tool-result-1",
    target_chapter_ref: SOURCE_CHAPTER, prose_sha256: createHash("sha256").update(ORIGINAL_BODY).digest("hex") };
}

function sourceScope(revision, reason, operation, refs = [], extra = {}) {
  const sources = refs.map(ref => ({ ref }));
  return {
    role: "scope_update", provenance: "application",
    versions: { change_reason: reason, scope_revision: revision, goal: 1 },
    source_refs: sources, base_refs: structuredClone(sources),
    blocks: [{ type: "scope", content: {
      work_id: WORK, goal: { text: SOURCE_MESSAGE, source_input_ref: USER_TURN, version: 1, provenance: "application" },
      operation: { runtime: { authority_scope: sourceAuthority() }, ...operation }, ...extra,
    } }],
  };
}

function sourceMessagesFor() {
  return [
    { role: "application_base", provenance: "application", blocks: [{ type: "text", text: "source" }], source_refs: [], versions: {} },
    sourceScope(1, "initial_scope", { mission_inputs: {
      mode: "prose", chapter: { chapter_ref: SOURCE_CHAPTER, seq: 2, title: CHAPTER_TITLE },
      items: [{ ref: "plan:2:chapter_role", group: "plan", text: SOURCE_MISSION_LABEL }],
    } }, ["work:" + WORK, "plan:2:chapter_role"]),
    { role: "user", provenance: "author", blocks: [{ type: "text", text: SOURCE_MESSAGE }], source_refs: [{ ref: USER_TURN }], versions: {} },
    assistant("pcall-mission", "prun-mission", "call-mission", "chapter_mission", {
      author_reasoning: SOURCE_MISSION_REASONING, statement: SOURCE_MISSION.statement, confidence: 0.9,
      must_advance: [{ text: "完成追击。", basis_ref: "plan:2:chapter_role" }], must_avoid: [],
    }),
    validation("call-mission", "passed", "chapter_mission_validated"),
    sourceScope(2, "run_scope_refreshed", { chapter_mission: structuredClone(SOURCE_MISSION) }, [SOURCE_MISSION_REF]),
    assistant("pcall-read", "prun-read", "call-read", "judgment_decision", {
      action: "explore", explore_request: { tool: "chapter_read", query: SOURCE_READ_QUERY },
    }),
    { role: "tool", provenance: "tool_result", source_refs: [], versions: {}, blocks: [{
      type: "observation", call_id: "call-read", status: "ok",
      content: { tool: "chapter_read", query: SOURCE_READ_QUERY, observation_ref: SOURCE_OBSERVATION,
        facts: { prose_chars: 0 }, summary: "【正文】还没有已采纳正文。" },
      coverage: { chapter_ref: SOURCE_CHAPTER, work_id: WORK }, source_refs: [SOURCE_CHAPTER],
      versions: {}, omissions: [], next_offset: null,
    }] },
    sourceScope(3, "observation_qualification_changed", { chapter_mission: structuredClone(SOURCE_MISSION) }, [SOURCE_MISSION_REF]),
    assistant("pcall-source", "prun-source", "call-source", "prose_writing", {
      authoring_intent: "none", target_chapter_ref: SOURCE_CHAPTER,
      items: [sourceItem()], self_report: { used_context_refs: [SOURCE_OBSERVATION] },
    }),
    validation("call-source", "passed", "tentative_artifact_validated"),
    sourceScope(4, "quality_evaluation", { prose_text: ORIGINAL_BODY }, ["as-original"], {
      authoring_task: { kind: "quality_evaluation", scope: { refs: ["as-original"], target_chapter_ref: SOURCE_CHAPTER } },
    }),
    assistant("pcall-source-review", "prun-source-review", "call-source-review", "report_quality_findings", {
      findings: [finding()],
    }),
    validation("call-source-review", "passed", "quality_findings_validated"),
    sourceScope(5, "quality_feedback", { quality_feedback: {
      candidate_available: true, evaluator_provider_call_ref: "pcall-source-review",
      source: sourceQualitySource(), review: sourceReview(),
    } }, ["as-original"]),
    { role: "assistant", provenance: "model", provider_call_ref: "pcall-feedback", provider_run_ref: "prun-feedback",
      blocks: [{ type: "text", text: "正文草稿已完成，保留待采纳。" }] },
  ];
}

function sourceMissionEvent() {
  const hash = createHash("sha256").update(SOURCE_MISSION_REASONING).digest("hex");
  return { event_type: "mission_derived", run_ref: SOURCE_RUN, emitted_at: iso(2500),
    refs: [SOURCE_MISSION_REF], payload: {
      stage: "mission_derived", mission_ref: SOURCE_MISSION_REF, basis_refs: ["plan:2:chapter_role"],
      dropped_unbound_count: 0, input_ref_count: 1, must_advance_count: 1, must_avoid_count: 0,
      author_narrative: SOURCE_MISSION_REASONING,
      author_narrative_source: {
        source_type: "provider_output_tool_narrative", provider_call_ref: "pcall-mission",
        provider_run_ref: "prun-mission", provider_output_ref: "prun-mission",
        tool_call_name: "chapter_mission", tool_call_narrative_field: "author_reasoning",
        source_hash: hash, narrative_hash: hash,
        source_byte_range: { start: 0, length: Buffer.byteLength(SOURCE_MISSION_REASONING, "utf8") },
      },
    },
  };
}

export function transcripts({ includeReview = false } = {}) {
  const { sourceArtifact } = artifacts();
  const sourceMessages = sourceMessagesFor();
  const childMessages = [
    { role: "application_base", provenance: "application", blocks: [{ type: "text", text: "revision" }], source_refs: [], versions: {} },
    {
      role: "scope_update",
      provenance: "application",
      versions: {},
      source_refs: [{ ref: "author_action:" + RECEIPT }, { ref: "as-original" }, { ref: FINDING_ID }],
      base_refs: [{ ref: "as-original" }, { ref: FINDING_ID }],
      blocks: [{ type: "scope", content: revisionScopeContent() }],
    },
    assistant("pcall-1", "prun-1", "call-1", "revise_pending_artifact", {}),
    validation("call-1", "failed", "capability_not_available"),
    assistant("pcall-2", "prun-2", "call-2", "revise_pending_artifact", {
      ...revisionPatchArguments(),
    }),
    validation("call-2", "passed", "tentative_artifact_validated"),
  ];
  if (includeReview) {
    childMessages.push(
      {
        role: "scope_update", provenance: "application", versions: {}, source_refs: [],
        blocks: [{ type: "scope", content: {
          authoring_task: { kind: "quality_evaluation", scope: { refs: ["as-revision"], target_chapter_ref: SOURCE_CHAPTER } },
          operation: { prose_text: REVISED_BODY },
        } }],
      },
      assistant("pcall-review", "prun-review", "call-review", "report_quality_findings", { findings: [] }),
      validation("call-review", "passed", "quality_findings_validated"),
    );
  }
  return {
    sourceTranscript: transcript(
      {
        run_id: SOURCE_RUN,
        workspace_id: WORKSPACE,
        work_id: WORK,
        session_id: SESSION,
        parent_turn_ref: USER_TURN,
        profile_ref: "judgment_loop_v1",
        goal: { text: SOURCE_MESSAGE, source_ref: USER_TURN, version: 1 },
      },
      sourceMessages,
      structuredClone(SOURCE_SYSTEM_RULES),
    ),
    childTranscript: transcript(
      {
        run_id: CHILD_RUN,
        workspace_id: WORKSPACE,
        work_id: WORK,
        session_id: SESSION,
        parent_turn_ref: SOURCE_TURN,
        profile_ref: "judgment_loop_v1",
        goal: { text: "按所选质量发现修订原候选", source_ref: SOURCE_TURN, version: 1 },
      },
      childMessages,
      structuredClone(SOURCE_SYSTEM_RULES),
    ),
    sourceArtifact,
  };
}

export function readyPayload() {
  return {
    run_ref: "run-ref-revision",
    driver: "external-system-ui",
    browser_driver_started: false,
    app_path: "/tmp/AI Novel Studio.app",
    bundle_identifier: "com.ai-novel-studio.app",
    provider: "slice_verify",
    slice_id: "b71-authoring-revision",
    ready_at: iso(0),
  };
}

export const SCREENSHOTS = Object.freeze(["01-workbench", "01b-chapter-goal-draft", "02-quality", "03-revision", "04-why"]);

export function uiCompletePayload() {
  return {
    harness_run_ref: "run-ref-revision",
    driver: "ax-native-system-ui",
    app_bundle: "com.ai-novel-studio.app",
    screenshots: SCREENSHOTS.map((name) => `${name}.jpg`),
    scope: "b71-authoring-revision",
  };
}

export function qualityText() {
  return [
    "质量复核：发现 1 项可改进问题",
    "原句",
    "位置 · 第 1–3 句",
    "判断理由",
    "影响范围 · 局部",
    "置信度 88%",
    "局部修订所选问题",
  ].join("\n");
}

export function revisionText() {
  return "原稿\n保存原稿\n修订稿\n保存修订稿\n放弃修订稿";
}

export function whyText() {
  return [COPY_TRACE.replayComplete, COPY_TRACE.replayNoProvider, "参考来源"].join("\n");
}

export function seedLog() {
  return `[seed] work_id=${WORK} session_id=${SESSION}\n`;
}

export function configPayload() {
  return {
    slice_id: "b71-authoring-revision",
    journey: "revision",
    target: { work_id: WORK, work_title: "质量修订真实原生验收" },
    message: "",
    chapter_title: CHAPTER_TITLE,
  };
}

const WAIT_KINDS = ["maintenance", "input", "ack", "turn", "maintenance", "input", "ack", "turn", "input", "turn"];

export function driverCommands() {
  return WAIT_KINDS.flatMap((kind, index) => {
    const id = `wait-${index}`;
    return [
      { op: "begin", id, kind, at: BASE_AT + index },
      { op: "finish", id, kind, at: BASE_AT + index + 1 },
    ];
  });
}

export function waitEvents() {
  return WAIT_KINDS.flatMap((kind, index) => [
    { event: "wait_start", kind, at: BASE_AT + index },
    { event: "wait_end", kind, ended_at: BASE_AT + index + 1 },
  ]);
}

export function waitStats() {
  return { active: null, completed: WAIT_KINDS.length };
}

export function appLogRecords() {
  return [1, 2, 3].map((n) => ({
    event: "provider_gateway.complete.start",
    provider: "slice_verify",
    timestamp: iso(n * 1000),
  }));
}

function revisionPatchArguments() {
  return {
    pending_artifact_ref: "as-original",
    modification_scope: "target_segments",
    target_segment_ids: ["segment-fixture-1"],
    items: [{ ...revisionItem(), body: REVISED_BODY.split("\n他迈步逼近。")[0], target_segment_ids: ["segment-fixture-1"] }],
    self_report: { used_context_refs: ["as-original", FINDING_ID] },
  };
}

function revisionScopeContent() {
  const evidence = finding().evidence_spans[0];
  const ref = "author_action:" + RECEIPT;
  return {
    work_id: WORK,
    goal: { text: "按所选质量发现修订原候选", source_input_ref: ref, version: 1, provenance: "application" },
    operation: {
      runtime: { authority_scope: { production_write: false, allowed_tools: ["prose_writing"] } },
      author_action: { kind: "revise_from_findings", ref },
      quality_revision: {
        source: { kind: "author_action", ref },
        target_artifact_ref: "as-original", target_chapter_ref: SOURCE_CHAPTER, source_turn_ref: SOURCE_TURN,
        quality_finding_refs: [FINDING_ID], findings: [finding()],
        base_body: ORIGINAL_BODY, base_hash: createHash("sha256").update(ORIGINAL_BODY).digest("hex"),
        modification_scope: "target_segments",
        target_segments: [{ segment_id: "segment-fixture-1", index: 0, byte_start: 0, byte_end: evidence.end_offset,
          raw: evidence.text, sha256: createHash("sha256").update(evidence.text).digest("hex"), occurrence: 1 }],
        revision_reason: "只改命中句段，让动作在风险、后果或视角上形成递进。",
      },
    },
  };
}

function firstRequest() {
  const { sourceTranscript, childTranscript } = transcripts();
  const [base, currentScope] = childTranscript.messages;
  return {
    ...irBodyFromWire({ run: childTranscript.run, system: { ...childTranscript.system, identity_ref: SOURCE_SYSTEM_IDENTITY } }),
    tools: ["judgment_decision", "revise_pending_artifact"].map(name => ({ name, input_schema: { type: "object" } })),
    messages: structuredClone([
      base,
      ...sourceTranscript.messages.filter(message => message.role !== "application_base"),
      currentScope,
    ]),
  };
}

function sourceLlmRecords(sourceTranscript) {
  const catalogs = [["judgment_decision", "chapter_mission"], ["judgment_decision", "prose_writing"],
    ["judgment_decision", "prose_writing"], ["report_quality_findings"], ["judgment_decision", "revise_pending_artifact"]];
  let index = 0;
  return sourceTranscript.messages.flatMap((message, messageIndex) => {
    if (message.role !== "assistant") return [];
    const calls = message.blocks.filter(block => block.type === "tool_call").map(block =>
      ({ id: block.call_id, name: block.name, arguments: block.arguments }));
    const content = message.blocks.filter(block => block.type === "text").map(block => block.text).join("");
    const tools = catalogs[index++].map(name => ({ name, input_schema: { type: "object" } }));
    return [{ provider: "slice_verify", ts: iso(1),
      provider_call_ref: message.provider_call_ref, provider_run_ref: message.provider_run_ref,
      work_id: WORK, session_id: SESSION, turn_id: USER_TURN,
      request_format: "authoring-request-ir/v1", response_format: "fixture_provider_result/v1",
      request_body: {
        ...irBodyFromWire({ run: sourceTranscript.run, system: { ...sourceTranscript.system, identity_ref: SOURCE_SYSTEM_IDENTITY } }),
        messages: structuredClone(sourceTranscript.messages.slice(0, messageIndex)), tools,
      },
      response: { status: "ok", body: { content, tool_calls: calls } },
    }];
  });
}

function llmRecords() {
  const request = firstRequest();
  const { sourceTranscript } = transcripts();
  return [
    ...sourceLlmRecords(sourceTranscript),
    {
      provider: "slice_verify",
      ts: iso(2),
      provider_call_ref: "pcall-1",
      provider_run_ref: "prun-1",
      work_id: WORK,
      session_id: SESSION,
      turn_id: SOURCE_TURN,
      request_format: "authoring-request-ir/v1",
      response_format: "fixture_provider_result/v1",
      request_body: structuredClone(request),
      response: {
        status: "ok",
        body: {
          content: "",
          tool_calls: [{ id: "call-1", name: "revise_pending_artifact", arguments: {} }],
        },
      },
    },
    {
      provider: "slice_verify",
      ts: iso(3),
      provider_call_ref: "pcall-2",
      provider_run_ref: "prun-2",
      work_id: WORK,
      session_id: SESSION,
      turn_id: SOURCE_TURN,
      request_format: "authoring-request-ir/v1",
      response_format: "fixture_provider_result/v1",
      request_body: {
        ...structuredClone(request),
        messages: [
          ...structuredClone(request.messages),
          assistant("pcall-1", "prun-1", "call-1", "revise_pending_artifact", {}),
          validation("call-1", "failed", "capability_not_available"),
        ],
        projection: {
          tool_choice: { type: "function", function: { name: "revise_pending_artifact" } },
        },
      },
      response: {
        status: "ok",
        body: {
          content: "",
          tool_calls: [
            { id: "call-2", name: "revise_pending_artifact", arguments: revisionPatchArguments() },
          ],
        },
      },
    },
  ];
}

function finding() {
  return {
    quality_finding_id: FINDING_ID,
    revision_scope: "local",
    impact_scope: "local",
    evidence_spans: [
      {
        text: "他猛地侧身。\n他一刀劈下。\n他反手格挡。",
        sentence_start: 1,
        sentence_end: 3,
        start_offset: 0,
        end_offset: Buffer.byteLength("他猛地侧身。\n他一刀劈下。\n他反手格挡。", "utf8"),
      },
    ],
    suggested_revision: { instruction: "只改命中句段，让动作在风险、后果或视角上形成递进。" },
    confidence: 0.88,
  };
}

function sourceResult() {
  const { sourceArtifact } = artifacts();
  return {
    turn_id: SOURCE_TURN,
    status: "conversational",
    work_id: WORK, session_id: SESSION,
    phase: "completed",
    agent_run: {
      run_id: SOURCE_RUN,
      status: "running",
      run_mode: "bounded",
      profile_ref: "judgment_loop_v1",
      parent_turn_ref: USER_TURN,
    },
    adoption_state: { pending: [sourceArtifact], resolved: [] },
    quality_review: sourceReview(),
    trace_summary: { writer_provider_call_ref: "pcall-source", evaluator_provider_call_ref: "pcall-source-review",
      chapter_mission_statement: SOURCE_MISSION.statement, quality_review_source: sourceQualitySource() },
    available_actions: [
      {
        action_type: "revise_from_findings",
        target_ref: "as-original",
        source_turn_ref: SOURCE_TURN,
        quality_finding_refs: [FINDING_ID],
      },
    ],
    truthfulness: { artifact_adopted: false, production_write_performed: false },
  };
}

function childResult() {
  const { revisionArtifact } = artifacts();
  return {
    turn_id: CHILD_TURN,
    status: "conversational",
    work_id: WORK, session_id: SESSION,
    phase: "completed",
    agent_run: {
      run_id: CHILD_RUN,
      status: "running",
      run_mode: "bounded",
      profile_ref: "judgment_loop_v1",
      parent_turn_ref: SOURCE_TURN,
      trigger: {
        kind: "author_action",
        receipt_id: RECEIPT,
        source_turn_ref: SOURCE_TURN,
        target_artifact_ref: "as-original",
        quality_finding_refs: [FINDING_ID],
      },
    },
    adoption_state: { pending: [revisionArtifact], resolved: [] },
    quality_review: { review_status: "completed", findings: [], policy_action: "proceed" },
    available_actions: [
      { action_type: "accept", target_ref: "as-revision" },
      { action_type: "discard", target_ref: "as-revision" },
    ],
    trace_summary: {
      trace_ref: TRACE,
      decision_ref: "decision-child",
      tool_result_id: "tool-result-child",
      evaluator_provider_call_ref: "pcall-review",
      quality_review_source: { artifact_ref: "as-revision", source_tool_result_ref: revisionArtifact.source_tool_result_ref,
        target_chapter_ref: SOURCE_CHAPTER, prose_sha256: createHash("sha256").update(REVISED_BODY).digest("hex") },
      quality_finding_refs: [FINDING_ID],
    },
    truthfulness: { artifact_adopted: false, production_write_performed: false },
    assistant_message: { text: "已生成修订草稿。" },
  };
}

function childState() {
  return {
    run_id: CHILD_RUN,
    status: "completed",
    phase: "completed",
    workspace_id: WORKSPACE,
    work_id: WORK,
    session_id: SESSION,
    parent_turn_ref: SOURCE_TURN,
    run_mode: "bounded",
    profile_ref: "judgment_loop_v1",
    trigger: {
      kind: "author_action",
      receipt_id: RECEIPT,
      source_turn_ref: SOURCE_TURN,
      target_artifact_ref: "as-original",
      quality_finding_refs: [FINDING_ID],
    },
  };
}

function actionResult() {
  return {
    status: "running",
    run_id: CHILD_RUN,
    receipt_id: RECEIPT,
    source_turn_ref: SOURCE_TURN,
    target_artifact_ref: "as-original",
    run_mode: "bounded",
    profile_ref: "judgment_loop_v1",
  };
}

function action() {
  return {
    action_id: "revise_from_findings:as-original",
    action_type: "revise_from_findings",
    source_turn_ref: SOURCE_TURN,
    target_ref: "as-original",
    payload: { quality_finding_refs: [FINDING_ID] },
  };
}

function wireFrame(direction, at, frame) {
  return { direction, at, frame };
}

export function wireRecords() {
  const topic = `workspace:${WORKSPACE}`;
  const source = sourceResult();
  const child = childResult();
  return [
    wireFrame("sent", iso(-1000), ["join-1", "join-1", topic, "phx_join", { work_id: WORK, session_id: SESSION }]),
    wireFrame("received", iso(-900), ["join-1", "join-1", topic, "phx_reply", {
      status: "ok",
      response: { joined: true, work_id: WORK, session_id: SESSION },
    }]),
    wireFrame("sent", iso(1000), ["join-1", "req-user", topic, "user_message", {
      text: SOURCE_MESSAGE,
      turn_id: USER_TURN,
      work_id: WORK,
      session_id: SESSION,
      generate_micro_plan: false,
      draft_chapter_ref: "chapter:chapter-2",
    }]),
    wireFrame("received", iso(2000), ["join-1", "req-user", topic, "phx_reply", {
      status: "ok",
      response: { turn_id: USER_TURN, run_id: SOURCE_RUN },
    }]),
    wireFrame("received", iso(2500), [null, null, topic, "agent_event", sourceMissionEvent()]),
    wireFrame("received", iso(3000), [null, null, topic, "turn_result", source]),
    wireFrame("sent", iso(4000), ["join-1", "req-action", topic, "author_action", { action: action() }]),
    wireFrame("received", iso(5000), [null, null, topic, "action_result", actionResult()]),
    wireFrame("received", iso(6000), ["join-1", "req-action", topic, "phx_reply", {
      status: "ok",
      response: {
        received: true,
        action_status: "running",
        run_id: CHILD_RUN,
        receipt_id: RECEIPT,
        source_turn_ref: SOURCE_TURN,
        target_artifact_ref: "as-original",
        run_mode: "bounded",
        profile_ref: "judgment_loop_v1",
      },
    }]),
    wireFrame("received", iso(7000), [null, null, topic, "agent_run_state", childState()]),
    wireFrame("received", iso(8000), [null, null, topic, "turn_result", child]),
    {
      direction: "http",
      status: 200,
      path: `/api/works/${WORK}/sessions/${SESSION}/turns/${encodeURIComponent(CHILD_TURN)}/replay`,
      at: iso(10_000),
    },
  ];
}

export function checkpointPayload() {
  const startCounts = dbProductionCounts(0);
  const finalCounts = dbProductionCounts(1);
  return {
    start: { checkpoint: "start", db_production_counts: startCounts },
    beforeRevision: { checkpoint: "before-revision", db_production_counts: startCounts },
    final: { checkpoint: "final", db_production_counts: finalCounts },
    beforeWhy: { checkpoint: "before-why", at: iso(9000) },
    afterWhy: { checkpoint: "after-why", at: iso(11_000) },
  };
}

export function dbProductionCounts(receipts) {
  return {
    works: 1,
    workspaces: 1,
    work_sessions: 1,
    chapters: 1,
    volumes: 0,
    scenes: 0,
    characters: 0,
    memory_items: 1,
    ledger_entries: 0,
    author_action_receipts: receipts,
  };
}

// 9 张 canon 表当前行的纯数据；消费者用既有纯函数合成快照后作为规格输入传入。
export function canonTables({ withReceipt = false, withMission = false } = {}) {
  return {
    works: [{ id: WORK }],
    drafts: [],
    chapters: [
      {
        id: "chapter-2",
        work_id: WORK,
        volume_id: null,
        title: CHAPTER_TITLE,
        seq: 2,
        status: "PLANNED",
        inserted_at: iso(0),
        updated_at: iso(withMission ? 2500 : 0),
        summary: "本章方向：短促的动作追击。",
        plan_direction: JSON.stringify({ chapter_role: "动作章", ...(withMission ? {
          chapter_mission: { ...structuredClone(SOURCE_MISSION), status: "TENTATIVE", source: "model", derived_at: iso(2500) },
        } : {}) }),
      },
    ],
    volumes: [],
    scenes: [],
    characters: [],
    memory_items: [{ id: MEMORY, work_id: WORK, reference_count: 0, last_referenced_at: null }],
    ledger_entries: [],
    author_action_receipts: withReceipt ? [{ id: RECEIPT }] : [],
  };
}

export function llmFixtureRecords({ includeReview = false } = {}) {
  const records = llmRecords();
  if (includeReview) {
    const { childTranscript } = transcripts({ includeReview: true });
    const prior = records.at(-1);
    records.push({
      ...structuredClone(prior), ts: iso(4),
      provider_call_ref: "pcall-review", provider_run_ref: "prun-review",
      request_body: {
        ...structuredClone(prior.request_body),
        messages: [...structuredClone(prior.request_body.messages), ...structuredClone(childTranscript.messages.slice(4, -2))],
        tools: [{ name: "report_quality_findings", input_schema: { type: "object" } }],
        projection: { tool_choice: { type: "function", function: { name: "report_quality_findings" } } },
      },
      response: { status: "ok", body: { content: "", tool_calls: [{ id: "call-review", name: "report_quality_findings", arguments: { findings: [] } }] } },
    });
  }
  return records;
}