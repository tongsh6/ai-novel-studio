// B71 修订证据边界的纯行为测试：真实 WorkspaceChat 请求形状、Phoenix 请求/广播
// 归属、child run 时窗。只构造真实帧形状，不读产品状态、不跑原生批次。
import assert from "node:assert/strict";
import test from "node:test";
import { createHash } from "node:crypto";
import {
  REVISION_CHAPTER_TITLE,
  actionResultFor,
  authorActionAck,
  chapterDraftTarget,
  childMainAgentChecks,
  continuationLineageEvidence,
  childRunStates,
  childTurnResults,
  mappedLocalRevisionMatches,
  retryExchangeChecks,
  revisionActionFrame,
  revisionArtifactChecks,
  revisionDecisionEvents,
  revisionRunChecks,
  revisionUiChecks,
  revisionWhyChecks,
  sourceGenerationMessage,
  sourceMissionEvents,
  sourceMainAgentChecks,
} from "./authoring_revision_evidence.mjs";

import { historicalSourceReadEvidence } from "./authoring_behavior_evidence.mjs";
import { currentProseExcerptEvidence, requestFactsFromRecord } from "./authoring_request_facts.mjs";
import { irBodyFromWire, scopeWireMessage, toolResultContent } from "./fixtures/authoring_request_ir.mjs";
import {
  transcripts as revisionFixtureTranscripts,
  llmFixtureRecords as revisionFixtureRecords,
  canonTables as revisionCanonTables,
  wireRecords as revisionWireRecords,
  sourceAuthority as revisionSourceAuthority,
} from "./fixtures/native_b71_revision_facts.mjs";
// These cases deliberately change semantic facts on both sides of the exact
// request/canonical join, so a pair mismatch alone cannot pass the negative.
function sourceAgentFixture() {
  const { sourceTranscript } = revisionFixtureTranscripts();
  const run = sourceTranscript.run;
  const result = revisionWireRecords().find(row => row.frame?.[3] === "turn_result" &&
    row.frame[4].agent_run.run_id === run.run_id).frame[4];
  const artifact = result.adoption_state.pending[0];
  const chapter = revisionCanonTables({ withMission: true }).chapters[0];
  return structuredClone({
    history: { transcript: sourceTranscript, sessionMessages: sourceTranscript.messages,
      record: { id: run.run_id, profile_ref: run.profile_ref, workspace_id: run.workspace_id,
        work_id: run.work_id, session_id: run.session_id, parent_turn_ref: run.parent_turn_ref,
        goal_version: 1, authority_scope: revisionSourceAuthority() } },
    records: revisionFixtureRecords().filter(record => record.request_body.run.run_id === run.run_id),
    authorTarget: artifact.target_chapter_ref, result, artifact, persisted: structuredClone(artifact),
    mission: JSON.parse(chapter.plan_direction).chapter_mission,
  });
}

function mutateSourceBlocks(value, change) {
  const messages = [...value.history.transcript.messages, ...value.history.sessionMessages];
  // transcript and session view can share the same objects.
  for (const message of new Set(messages)) for (const block of message.blocks ?? []) change(block);
  for (const record of value.records) {
    for (const message of record.request_body.messages) for (const block of message.blocks ?? []) change(block);
    for (const call of record.response.body.tool_calls) change({ ...call, type: "tool_call" });
  }
}

test("D2 source 全部真实调用、授权、正文和质量反馈共同成立", () => {
  const checks = sourceMainAgentChecks(sourceAgentFixture()).checks;
  assert.ok(Object.values(checks).every(Boolean), JSON.stringify(checks));
});

for (const [label, key, mutate] of [
  ["旧Writer工具重新开放", "source_main_agent_owns_all_exchanges", value =>
    value.records[2].request_body.tools.push({ name: "submit_tentative_artifact", input_schema: { type: "object" } })],
  ["持久章授权缺失", "source_main_agent_owns_all_exchanges", value => { delete value.history.record.authority_scope.draft_chapter_ref; }],
  ["作者选择被替换", "source_main_agent_owns_all_exchanges", value => { value.authorTarget = "chapter:other"; }],
  ["质量复核切换System", "source_main_agent_owns_all_exchanges", value => {
    value.records[3].request_body.system = { identity_ref: "identity:other" };
  }],
  ["未使用真实读页", "source_native_prose_uses_actual_chapter_read", value => {
    mutateSourceBlocks(value, block => { if (block.name === "prose_writing") block.arguments.self_report.used_context_refs = []; });
  }],
  ["真实读页错作品", "source_native_prose_uses_actual_chapter_read", value => {
    mutateSourceBlocks(value, block => { if (block.type === "observation") block.coverage.work_id = "wrong-work"; });
  }],
  ["真实读页已有正文不能冒充首稿", "source_native_prose_uses_actual_chapter_read", value => {
    mutateSourceBlocks(value, block => { if (block.type === "observation") block.content.facts.prose_chars = 8; });
  }],
  ["使命未进入正文Scope", "source_native_mission_is_consumed", value => {
    mutateSourceBlocks(value, block => { if (block.type === "scope" && block.content.operation?.chapter_mission)
      block.content.operation.chapter_mission.statement = "其他使命"; });
  }],
  ["交付正文不等于Provider原字节", "source_native_candidate_matches_provider_bytes", value => {
    value.artifact.payload.items[0].body += "篡改";
    value.persisted.payload.items[0].body += "篡改";
  }],
  ["候选拒收却被交付", "source_native_prose_and_review_are_closed", value => {
    mutateSourceBlocks(value, block => { if (block.type === "validation_result" && block.call_id === "call-source") block.status = "failed"; });
  }],
  ["质量输入错候选", "source_main_agent_consumes_real_quality_feedback", value => {
    mutateSourceBlocks(value, block => { if (block.type === "scope" && block.content.authoring_task?.kind === "quality_evaluation")
      block.content.authoring_task.scope.refs = ["as-other"]; });
  }],
  ["反馈错评价调用", "source_main_agent_consumes_real_quality_feedback", value => {
    mutateSourceBlocks(value, block => { if (block.type === "scope" && block.content.operation?.quality_feedback)
      block.content.operation.quality_feedback.evaluator_provider_call_ref = "pcall-other"; });
  }],
]) {
  test("D2 source 拒绝 " + label, () => {
    const value = sourceAgentFixture();
    mutate(value);
    const checks = sourceMainAgentChecks(value).checks;
    assert.equal(checks[key], false, JSON.stringify(checks));
  });
}

function childAgentFixture() {
  const source = sourceAgentFixture();
  const { childTranscript } = revisionFixtureTranscripts({ includeReview: true });
  const run = childTranscript.run;
  const childResult = revisionWireRecords().find(row => row.frame?.[3] === "turn_result" &&
    row.frame[4].agent_run.run_id === run.run_id).frame[4];
  const sourceFindings = source.result.quality_review.findings;
  const sessionMessages = [childTranscript.messages[0],
    ...source.history.transcript.messages.filter(message => message.role !== "application_base"),
    ...childTranscript.messages.slice(1)];
  return structuredClone({
    history: { transcript: childTranscript, sessionMessages, record: { goal_version: 1 } },
    records: revisionFixtureRecords({ includeReview: true }).filter(record => record.request_body.run.run_id === run.run_id),
    sourceHistory: source.history, sourceRecords: source.records,
    receiptId: childResult.agent_run.trigger.receipt_id, sourceTurnId: source.result.turn_id,
    sourceArtifact: source.artifact, sourceFindings, selectedRefs: sourceFindings.map(f => f.quality_finding_id),
  });
}

test("D3 child 使用真实作者动作授权、同一主Agent及终态只读复核", () => {
  const checks = childMainAgentChecks(childAgentFixture());
  assert.ok(Object.values(checks).every(Boolean), JSON.stringify(checks));
});

for (const [label, key, mutate] of [
  ["切换System", "child_main_agent_owns_all_exchanges", v => {
    v.records[0].request_body.system = { identity_ref: "identity:other" };
  }],
  ["伪造作者消息", "child_action_has_no_fabricated_user_message", v => {
    v.history.transcript.messages.push({ role: "user", blocks: [{ type: "text", text: "伪造修订指令" }] });
  }],
  ["错作者动作回执", "child_native_revision_consumes_exact_grant", v => {
    v.receiptId = "other-receipt";
  }],
  ["篡改授权正文", "child_native_revision_consumes_exact_grant", v => {
    mutateSourceBlocks(v, b => { if (b.type === "scope" && b.content.operation?.quality_revision)
      b.content.operation.quality_revision.base_body = "其他正文"; });
  }],
  ["错发现来源", "child_native_revision_consumes_exact_grant", v => {
    v.sourceFindings[0].quality_finding_id = "other-finding";
  }],
  ["重新开放旧Writer", "child_native_revision_consumes_exact_grant", v => {
    v.records[0].request_body.tools.push({ name: "submit_tentative_artifact", input_schema: { type: "object" } });
  }],
  ["复核开放写工具", "child_review_is_read_only_and_terminal", v => {
    v.records.at(-1).request_body.tools.push({ name: "revise_pending_artifact", input_schema: { type: "object" } });
  }],
]) {
  test("D3 child 拒绝 " + label, () => {
    const value = childAgentFixture();
    mutate(value);
    const checks = childMainAgentChecks(value);
    assert.equal(checks[key], false, JSON.stringify(checks));
  });
}

// D3: fixtures specify original UTF-8 offsets and the actual native patch,
// independently of the producer's segment allocator or artifact assembler.
function mappedRevisionFixture() {
  const originalItem = { title: "章标题", body: "前缀🙂，旧句甲。\n保留。\n旧句乙，尾巴。" };
  const first = Buffer.byteLength("前缀🙂，");
  const second = Buffer.byteLength("前缀🙂，旧句甲。\n保留。\n");
  const hash = value => createHash("sha256").update(value).digest("hex");
  const spans = [
    { text: "旧句甲", start_offset: first, end_offset: first + 9 },
    { text: "旧句乙", start_offset: second, end_offset: second + 9 },
  ];
  const segments = spans.map((span, i) => ({
    segment_id: "segment-" + i, index: i * 2 + 1,
    byte_start: span.start_offset, byte_end: span.end_offset,
    raw: span.text, sha256: hash(span.text), occurrence: 1,
  }));
  const scope = {
    base_body: originalItem.body, base_hash: hash(originalItem.body),
    target_artifact_ref: "original", modification_scope: "target_segments",
    target_segments: segments,
  };
  const argumentsValue = {
    pending_artifact_ref: "original", modification_scope: "target_segments",
    target_segment_ids: ["segment-0", "segment-1"],
    items: [
      { item_id: "patch-1", title: "局部", body: "新甲", rationale: "精确替换", target_segment_ids: ["segment-0"] },
      { item_id: "patch-2", title: "局部", body: "新乙", rationale: "精确替换", target_segment_ids: ["segment-1"] },
    ],
  };
  const revisedItem = { item_id: "patch-1", title: "章标题", body: "前缀🙂，新甲。\n保留。\n新乙，尾巴。", rationale: "精确替换" };
  return { originalItem, revisedItem, spans, scope, argumentsValue };
}

test("D3 原生局部修订按实际映射精确重组 UTF-8 句内字节", () => {
  assert.equal(mappedLocalRevisionMatches(mappedRevisionFixture()), true);
});

for (const [label, mutate] of [
  ["篡改范围外标点", f => { f.revisedItem.body = f.revisedItem.body.replace("，尾巴", "。尾巴"); }],
  ["篡改范围外重复文本", f => { f.revisedItem.body = f.revisedItem.body.replace("保留。", "保留。保留。"); }],
  ["篡改标题", f => { f.revisedItem.title = "另一章"; }],
  ["假原文偏移", f => { f.spans[0].start_offset += 1; }],
  ["伪造证据引文", f => { f.spans[0].text = "旧句乙"; }],
  ["缺字节边界", f => { delete f.spans[0].end_offset; }],
  ["伪造供给段字节", f => { f.scope.target_segments[0].raw = "其他"; }],
  ["伪造供给段哈希", f => { f.scope.target_segments[0].sha256 = "a".repeat(64); }],
  ["越授权区间", f => { f.scope.target_segments[0].byte_end += 3; }],
  ["缺实际选择", f => { f.argumentsValue.target_segment_ids.pop(); }],
  ["错目标", f => { f.argumentsValue.pending_artifact_ref = "other"; }],
  ["升级为整章", f => { f.argumentsValue.modification_scope = "whole_candidate"; }],
  ["重复映射", f => { f.argumentsValue.items[1].target_segment_ids = ["segment-0"]; }],
  ["漏映射", f => { f.argumentsValue.items.pop(); }],
  ["跨非连续段", f => { f.argumentsValue.items[0].target_segment_ids.push("segment-1"); f.argumentsValue.items.pop(); }],
  ["模型未返回候选里的正文", f => { f.argumentsValue.items[1].body = "不同"; }],
]) {
  test("D3 原生局部修订拒绝 " + label, () => {
    const fixture = mappedRevisionFixture();
    mutate(fixture);
    assert.equal(mappedLocalRevisionMatches(fixture), false);
  });
}

// Explicit byte intervals replace the removed sentence-locator assertions.
test("D3 映射保留句前空白、原换行、末尾空白与重复原文", () => {
  const body = "  旧。\n\n保留。\n旧。  ";
  const raw = "旧。", start = Buffer.byteLength("  "), end = start + Buffer.byteLength(raw);
  const hash = text => createHash("sha256").update(text).digest("hex");
  const f = {
    originalItem: { title: "标题", body },
    revisedItem: { item_id: "patch", title: "标题", body: "  新。\n\n保留。\n旧。  ", rationale: "替换" },
    spans: [{ text: raw, start_offset: start, end_offset: end }],
    scope: { base_body: body, base_hash: hash(body), target_artifact_ref: "base", modification_scope: "target_segments",
      target_segments: [{ segment_id: "first", index: 0, raw, sha256: hash(raw), occurrence: 1, byte_start: start, byte_end: end }] },
    argumentsValue: { pending_artifact_ref: "base", modification_scope: "target_segments", target_segment_ids: ["first"],
      items: [{ item_id: "patch", title: "标题", body: "新。", rationale: "替换", target_segment_ids: ["first"] }] },
  };
  assert.equal(mappedLocalRevisionMatches(f), true);
  for (const bad of ["新。\n\n保留。\n旧。  ", "  新。\n保留。\n旧。  ", "  新。\n\n保留。\n新。  ", "  新。\n\n保留。\n旧。", body]) {
    assert.equal(mappedLocalRevisionMatches({ ...f, revisedItem: { ...f.revisedItem, body: bad } }), false);
  }
  for (const bad of ["", "  ", null]) {
    const wrong = structuredClone(f);
    wrong.argumentsValue.items[0].body = bad;
    assert.equal(mappedLocalRevisionMatches(wrong), false);
  }
  for (const spans of [[], [null], [{ ...f.spans[0], text: "" }], [{ ...f.spans[0], start_offset: -1 }]]) {
    assert.equal(mappedLocalRevisionMatches({ ...f, spans }), false);
  }
  // Multiple findings may cite overlapping original bytes; the explicit grant
  // represents their union once rather than inventing two independent edits.
  assert.equal(mappedLocalRevisionMatches({ ...f, spans: [...f.spans, { text: "旧", start_offset: start, end_offset: start + 3 }] }), true);
});

const TOPIC = "workspace:owned";
const FOREIGN = "workspace:foreign";
const AT = "2026-11-02T03:40:01.000Z";
const BEFORE = "2026-11-02T03:39:00.000Z";
const AFTER = "2026-11-02T03:40:02.000Z";
const CHAPTER_BRIEF = `${REVISION_CHAPTER_TITLE}。本章方向：短促的动作追击。`;
const SOURCE_TEXT = `请根据已采纳章节计划生成${CHAPTER_BRIEF}正文草稿，保持为待采纳草稿。`;

const frame = (direction, at, [joinRef, requestRef, topic, event, body]) => ({
  direction,
  at,
  frame: [joinRef, requestRef, topic, event, body],
});

const sourceRecord = ({
  text = SOURCE_TEXT,
  at = AT,
  topic = TOPIC,
  retiredFlag,
  requestRef = "req-source",
} = {}) =>
  frame("sent", at, [
    "join-1",
    requestRef,
    topic,
    "user_message",
    {
      work_id: "work-1",
      session_id: "session-1",
      turn_id: "turn-source",
      ...(retiredFlag === undefined ? {} : { generate_micro_plan: retiredFlag }),
      text,
    },
  ]);

const sourceOptions = { chapterTitle: REVISION_CHAPTER_TITLE, since: BEFORE };

test("sourceGenerationMessage 认 WorkspaceChat onDraftChapter 的真实请求形状", () => {
  const record = sourceRecord();
  assert.equal(sourceGenerationMessage([record], sourceOptions), record);
  const atSince = sourceRecord({ at: BEFORE });
  assert.equal(sourceGenerationMessage([atSince], { ...sourceOptions, since: BEFORE }), atSince);
  assert.equal(sourceGenerationMessage([null, record], sourceOptions), record);
});

test("sourceGenerationMessage 拒绝只有章标题或更长章名的旁路文案", () => {
  const fakes = [
    sourceRecord({ text: `${REVISION_CHAPTER_TITLE}：主角在废弃矿区遭遇巡检傀儡。` }),
    sourceRecord({
      text: `请根据已采纳章节计划生成${REVISION_CHAPTER_TITLE}外传正文草稿，保持为待采纳草稿。`,
    }),
    sourceRecord({ text: `${REVISION_CHAPTER_TITLE}。本章方向：短促的动作追击。` }),
  ];
  for (const fake of fakes) {
    assert.throws(() => sourceGenerationMessage([fake], sourceOptions), /revision_source_message/);
  }
});

test("sourceGenerationMessage 不接受退役标记并要求 since 时窗", () => {
  for (const retiredFlag of [true, false]) {
    assert.throws(
      () => sourceGenerationMessage([sourceRecord({ retiredFlag })], sourceOptions),
      /revision_source_message/,
    );
  }
  assert.throws(
    () => sourceGenerationMessage([sourceRecord({ at: BEFORE })], { ...sourceOptions, since: AT }),
    /revision_source_message/,
  );
  assert.throws(
    () => sourceGenerationMessage([sourceRecord({ text: SOURCE_TEXT })], {
      ...sourceOptions,
      since: AFTER,
    }),
    /revision_source_message/,
  );
});

test("sourceGenerationMessage 对同 scope 多义请求拒绝猜取", () => {
  assert.throws(
    () => sourceGenerationMessage([sourceRecord(), sourceRecord({ requestRef: "req-source-2" })], sourceOptions),
    /必须恰好一条，实测 2/,
  );
});

const actionBody = {
  action: {
    action_type: "revise_from_findings",
    source_turn_ref: "turn-source",
    target_ref: "artifact-1",
  },
};
const actionIdentity = {
  topic: TOPIC,
  since: AT,
  sourceTurnRef: "turn-source",
  targetRef: "artifact-1",
};
const actionRecord = ({ topic = TOPIC, at = AFTER, direction = "sent" } = {}) =>
  frame(direction, at, ["join-1", "req-action", topic, "author_action", actionBody]);

test("revisionActionFrame 只认同 owning topic 且不早于 since 的 author_action", () => {
  const good = actionRecord();
  assert.equal(revisionActionFrame([good], actionIdentity), good);
  const atSince = actionRecord({ at: AT });
  assert.equal(revisionActionFrame([atSince], actionIdentity), atSince);
  assert.equal(revisionActionFrame([null, good], actionIdentity), good);
  assert.throws(
    () => revisionActionFrame([actionRecord({ topic: FOREIGN })], actionIdentity),
    /revision_action_frame/,
  );
  assert.throws(
    () => revisionActionFrame([actionRecord({ at: BEFORE })], actionIdentity),
    /revision_action_frame/,
  );
  assert.throws(
    () => revisionActionFrame([actionRecord({ direction: "received" })], actionIdentity),
    /revision_action_frame/,
  );
  assert.throws(
    () => revisionActionFrame([actionRecord(), actionRecord()], actionIdentity),
    /必须恰好一条，实测 2/,
  );
  assert.throws(() => revisionActionFrame([], { ...actionIdentity, topic: "" }), /缺 owning topic/);
  assert.throws(() => revisionActionFrame([], { ...actionIdentity, since: "" }), /缺 since/);
});

test("revisionActionFrame 拒绝错 source/target/action_type，不按路径猜", () => {
  for (const action of [
    { ...actionBody.action, action_type: "accept" },
    { ...actionBody.action, source_turn_ref: "turn-other" },
    { ...actionBody.action, target_ref: "artifact-other" },
    null,
  ]) {
    const record = frame("sent", AFTER, ["join-1", "req-action", TOPIC, "author_action", { action }]);
    assert.throws(() => revisionActionFrame([record], actionIdentity), /revision_action_frame/);
  }
});

const resultBody = {
  receipt_id: "receipt-1",
  run_id: "run-1",
  source_turn_ref: "turn-source",
  target_artifact_ref: "artifact-1",
};
const resultIdentity = {
  receiptId: "receipt-1",
  runId: "run-1",
  sourceTurnRef: "turn-source",
  targetRef: "artifact-1",
  topic: TOPIC,
  at: AT,
};
const resultRecord = ({ topic = TOPIC, at = AFTER, body = resultBody } = {}) =>
  frame("received", at, [null, null, topic, "action_result", body]);

test("actionResultFor 绑定 owning topic、at 与完整回执身份", () => {
  assert.deepEqual(actionResultFor([resultRecord()], resultIdentity), resultBody);
  assert.throws(
    () => actionResultFor([resultRecord({ topic: FOREIGN })], resultIdentity),
    /revision_action_result/,
  );
  assert.throws(
    () => actionResultFor([resultRecord({ at: BEFORE })], resultIdentity),
    /revision_action_result/,
  );
  for (const body of [
    { ...resultBody, receipt_id: "receipt-other" },
    { ...resultBody, run_id: "run-other" },
    { ...resultBody, source_turn_ref: "turn-other" },
    { ...resultBody, target_artifact_ref: "artifact-other" },
    null,
  ]) {
    assert.throws(() => actionResultFor([resultRecord({ body })], resultIdentity), /revision_action_result/);
  }
  assert.throws(
    () => actionResultFor([resultRecord(), resultRecord()], resultIdentity),
    /必须恰好一条，实测 2/,
  );
  assert.throws(() => actionResultFor([], null), /缺 owning topic/);
  assert.throws(() => actionResultFor([], { ...resultIdentity, topic: "" }), /缺 owning topic/);
  assert.throws(() => actionResultFor([], { ...resultIdentity, at: "" }), /缺 at/);
});

const stateBody = { run_id: "run-1", status: "completed" };
const stateRecord = ({ topic = TOPIC, at = AFTER, body = stateBody } = {}) =>
  frame("received", at, [null, null, topic, "agent_run_state", body]);
const turnBody = { turn_id: "child-turn-1", agent_run: { run_id: "run-1", status: "completed" } };
const turnRecord = ({ topic = TOPIC, at = AFTER, body = turnBody } = {}) =>
  frame("received", at, [null, null, topic, "turn_result", body]);

test("childRunStates 按 owning topic、at 与 run_id 排除跨 topic/动作前帧", () => {
  const good = stateRecord();
  const wire = [
    stateRecord({ topic: FOREIGN }),
    stateRecord({ at: BEFORE }),
    stateRecord({ body: { run_id: "run-2", status: "completed" } }),
    stateRecord({ body: null }),
    good,
  ];
  assert.deepEqual(childRunStates(wire, "run-1", { topic: TOPIC, at: AT }), [
    { at: AFTER, body: stateBody },
  ]);
  assert.throws(() => childRunStates(wire, "run-1", null), /缺 owning topic/);
  assert.throws(() => childRunStates(wire, "run-1", { at: AT }), /缺 owning topic/);
  assert.throws(() => childRunStates(wire, "run-1", { topic: TOPIC }), /缺 at/);
  assert.throws(() => childRunStates(wire, "", { topic: TOPIC, at: AT }), /缺 run_id/);
});

test("childTurnResults 按 owning topic、at 与 agent_run.run_id 排除跨 topic/动作前帧", () => {
  const good = turnRecord();
  const wire = [
    turnRecord({ topic: FOREIGN }),
    turnRecord({ at: BEFORE }),
    turnRecord({ body: { turn_id: "child-turn-2", agent_run: { run_id: "run-2", status: "completed" } } }),
    turnRecord({ body: null }),
    turnRecord({ body: {} }),
    good,
  ];
  assert.deepEqual(childTurnResults(wire, "run-1", { topic: TOPIC, at: AT }), [
    { at: AFTER, body: turnBody },
  ]);
  assert.throws(() => childTurnResults(wire, "run-1", null), /缺 owning topic/);
  assert.throws(() => childTurnResults(wire, "run-1", { at: AT }), /缺 owning topic/);
  assert.throws(() => childTurnResults(wire, "run-1", { topic: TOPIC }), /缺 at/);
  assert.throws(() => childTurnResults(wire, "", { topic: TOPIC, at: AT }), /缺 run_id/);
});

const actionFrame = actionRecord();
const reply = ({
  joinRef = "join-1",
  requestRef = "req-action",
  topic = TOPIC,
  at = AFTER,
  body = { status: "ok", response: { received: true, action_status: "running" } },
} = {}) => frame("received", at, [joinRef, requestRef, topic, "phx_reply", body]);

test("authorActionAck 复用共享请求回复边界并拒绝跨 topic/动作前回复", () => {
  const accepted = reply();
  const ack = authorActionAck([actionFrame, accepted], actionFrame);
  assert.equal(ack.response.action_status, "running");
  assert.equal(ack.reply, accepted);
  assert.deepEqual(ack.identity, { joinRef: "join-1", requestRef: "req-action", topic: TOPIC });

  for (const candidate of [
    reply({ topic: FOREIGN }),
    reply({ at: BEFORE }),
    reply({ joinRef: "join-other" }),
    reply({ requestRef: "req-other" }),
  ]) {
    assert.throws(() => authorActionAck([actionFrame, candidate], actionFrame), /ACK 必须唯一/);
  }
  assert.throws(
    () => authorActionAck([actionFrame, reply(), reply({ at: "2026-11-02T03:40:03.000Z" })], actionFrame),
    /ACK 必须唯一/,
  );
});

test("authorActionAck 只接受确认受理的成功响应，不把错误回复当 ACK", () => {
  for (const body of [
    { status: "error", response: { received: true } },
    { status: "ok", response: { received: false } },
  ]) {
    assert.throws(() => authorActionAck([actionFrame, reply({ body })], actionFrame), /ACK 未确认受理/);
  }
});

test("chapterDraftTarget 在空输入、重复章题、前序按钮与下一章前关闭或精确命中", () => {
  assert.equal(chapterDraftTarget(null, REVISION_CHAPTER_TITLE), null);
  assert.equal(chapterDraftTarget([], ""), null);
  assert.equal(chapterDraftTarget([{ role: "AXButton", title: "生成正文草稿" }], REVISION_CHAPTER_TITLE), null);
  const nodes = [
    { role: "AXStaticText", value: REVISION_CHAPTER_TITLE },
    { role: "AXStaticText", value: REVISION_CHAPTER_TITLE },
    { role: "AXButton", title: "保存", path: "save" },
    null,
    { role: "AXButton", value: "生成正文草稿", path: "target" },
  ];
  assert.equal(chapterDraftTarget(nodes, REVISION_CHAPTER_TITLE)?.path, "target");
  const nextFirst = [
    { role: "AXStaticText", value: REVISION_CHAPTER_TITLE },
    { role: "AXButton", title: "保存", path: "save" },
    { role: "AXStaticText", value: "第03章：誓词回环" },
    { role: "AXButton", title: "生成正文草稿", path: "next" },
  ];
  assert.equal(chapterDraftTarget(nextFirst, REVISION_CHAPTER_TITLE), null);
  const targetFirst = [
    { role: "AXStaticText", value: REVISION_CHAPTER_TITLE },
    { role: "AXButton", title: "生成正文草稿", path: "first" },
  ];
  assert.equal(chapterDraftTarget(targetFirst, REVISION_CHAPTER_TITLE)?.path, "first");
});

test("revisionDecisionEvents 只收 owning topic、since 后、接收方向的处置广播", () => {
  const wire = [
    frame("received", AFTER, [null, null, TOPIC, "agent_event", { event_type: "artifact_adopted" }]),
    frame("received", BEFORE, [null, null, TOPIC, "agent_event", { event_type: "artifact_discarded" }]),
    frame("received", AFTER, [null, null, FOREIGN, "agent_event", { event_type: "artifact_superseded" }]),
    frame("sent", AFTER, [null, null, TOPIC, "agent_event", { event_type: "artifact_adopted" }]),
    frame("received", AFTER, [null, null, TOPIC, "agent_event", { event_type: "run_completed" }]),
    frame("received", AFTER, [null, null, TOPIC, "agent_event", null]),
    null,
  ];
  assert.deepEqual(
    revisionDecisionEvents(wire, TOPIC, AT).map((record) => record.frame[4].event_type),
    ["artifact_adopted"],
  );
});

test("revisionWhyChecks 按 turn 的 replay path、状态与时窗判定", () => {
  const path = "/api/works/work-1/sessions/session-1/turns/turn-child/replay";
  const beforeWhy = { at: BEFORE };
  const afterWhy = { at: AFTER };
  const input = { workId: "work-1", sessionId: "session-1", childTurnId: "turn-child", beforeWhy, afterWhy };
  const http = (over = {}) => ({ direction: "http", at: AT, status: 200, path, ...over });
  assert.deepEqual(revisionWhyChecks({ ...input, wire: [http()] }), {
    why_uses_scoped_persisted_replay: true,
  });
  for (const record of [
    http({ status: 500 }),
    http({ path: "/api/other" }),
    http({ direction: "sent" }),
    http({ at: "2026-11-02T03:38:59.000Z" }),
    http({ at: "2026-11-02T03:40:03.000Z" }),
    null,
  ]) {
    assert.deepEqual(revisionWhyChecks({ ...input, wire: [record] }), {
      why_uses_scoped_persisted_replay: false,
    });
  }
  assert.equal(
    revisionWhyChecks({ ...input, beforeWhy: null, wire: [http()] }).why_uses_scoped_persisted_replay,
    false,
  );
  assert.equal(
    revisionWhyChecks({ ...input, afterWhy: null, wire: [http()] }).why_uses_scoped_persisted_replay,
    false,
  );
});

test("revisionUiChecks 逐项校验质量卡、修订候选、Why 与作者安全文案", () => {
  const quality = [
    "质量复核：发现",
    "原句",
    "位置",
    "判断理由",
    "影响范围",
    "置信度",
    "局部修订所选问题",
  ].join("\n");
  const revision = "原稿\n修订稿\n保存修订稿";
  const why = [
    "基于本轮已保存的推理记录生成回放。",
    "回放只读取已保存记录，不会重新调用模型。",
  ].join("\n");
  const checks = revisionUiChecks({
    qualityVisible: quality,
    revisionVisible: revision,
    why,
    userMessages: ["作者输入"],
  });
  assert.ok(Object.values(checks).every(Boolean));
  assert.equal(
    revisionUiChecks({ qualityVisible: quality.replace("置信度", ""), revisionVisible: revision, why, userMessages: [] })
      .quality_card_shows_evidence_and_scope,
    false,
  );
  assert.equal(
    revisionUiChecks({ qualityVisible: quality, revisionVisible: "修订稿", why, userMessages: [] })
      .revision_candidate_visible_independently,
    false,
  );
  // 03 的真实持久回放说明应绿；02 只有 fallback 摘要时应红。
  assert.equal(
    revisionUiChecks({
      qualityVisible: quality,
      revisionVisible: revision,
      why: "基于本轮已保存的推理记录生成回放。\n回放只读取已保存记录，不会重新调用模型。",
      userMessages: [],
    }).why_panel_is_author_safe,
    true,
  );
  for (const fallback of [
    "回放只读取已保存记录，不会重新调用模型",
    "系统保留了本轮的安全解释摘要。\n解释来自本轮已保存的 trace 摘要，不会重新调用模型或改写作品。",
    `${why}\n提交工具 submit_tentative_artifact`,
  ]) {
    assert.equal(
      revisionUiChecks({
        qualityVisible: quality,
        revisionVisible: revision,
        why: fallback,
        userMessages: [],
      }).why_panel_is_author_safe,
      false,
      fallback,
    );
  }
  assert.equal(
    revisionUiChecks({ qualityVisible: quality, revisionVisible: revision, why, userMessages: ["1", "2"] })
      .no_second_user_message_after_action,
    false,
  );
  assert.equal(
    revisionUiChecks({
      qualityVisible: `${quality}\nprovider_call_ref`,
      revisionVisible: revision,
      why,
      userMessages: [],
    }).author_visible_copy_has_no_internal_protocol_codes,
    false,
  );
});

test("修订判据在空输入上 fail-closed，不把缺失事实当通过", () => {
  const run = revisionRunChecks({});
  assert.equal(run.no_auto_decision_events, true);
  for (const [key, value] of Object.entries(run)) {
    if (key !== "no_auto_decision_events") assert.equal(value, false, key);
  }
  const artifact = revisionArtifactChecks({}).checks;
  for (const [key, value] of Object.entries(artifact)) assert.equal(value, false, key);
  for (const [key, value] of Object.entries(retryExchangeChecks({}).checks)) {
    assert.equal(value, false, key);
  }
  const ui = revisionUiChecks({});
  assert.equal(ui.author_visible_copy_has_no_internal_protocol_codes, true);
  for (const [key, value] of Object.entries(ui)) {
    if (key !== "author_visible_copy_has_no_internal_protocol_codes") assert.equal(value, false, key);
  }
});

test("sourceGenerationMessage 只接受 user_message 且生产者模板前后缀完整", () => {
  const exact = sourceRecord();
  const wrongEvent = { ...exact, frame: [...exact.frame.slice(0, 3), "phx_reply", exact.frame[4]] };
  const noPrefix = sourceRecord({ text: `${CHAPTER_BRIEF}正文草稿，保持为待采纳草稿。` });
  const noSuffix = sourceRecord({ text: `请根据已采纳章节计划生成${CHAPTER_BRIEF}` });
  const nullBody = frame("sent", AT, ["join-1", "req-source", TOPIC, "user_message", null]);
  for (const record of [wrongEvent, noPrefix, noSuffix, nullBody]) {
    assert.throws(() => sourceGenerationMessage([record], sourceOptions), /revision_source_message/);
  }
});

test("chapterDraftTarget 不把目标章之前的按钮当成目标章", () => {
  const nodes = [
    { role: "AXStaticText", value: "第01章：底层灵气账单" },
    { role: "AXButton", title: "生成正文草稿", path: "prior" },
    { role: "AXStaticText", value: REVISION_CHAPTER_TITLE },
    { role: "AXButton", title: "生成正文草稿", path: "target" },
  ];
  assert.equal(chapterDraftTarget(nodes, REVISION_CHAPTER_TITLE)?.path, "target");
});

test("retryExchangeChecks 只从 assistant tool_call 与 tool validation_result 取事实", () => {
  const userCall = retryExchangeChecks({
    transcript: { messages: [{ role: "user", blocks: [{ type: "tool_call", name: "revise_pending_artifact" }] }] },
    records: [],
  });
  assert.equal(userCall.measured.revision_call_count, 0);
  const assistantText = retryExchangeChecks({
    transcript: { messages: [{ role: "assistant", blocks: [{ type: "text" }] }] },
    records: [],
  });
  assert.equal(assistantText.measured.revision_call_count, 0);
  const assistantValidation = retryExchangeChecks({
    transcript: { messages: [{ role: "assistant", blocks: [{ type: "validation_result", status: "passed" }] }] },
    records: [],
  });
  assert.equal(assistantValidation.checks.last_validation_is_closed, false);
  const toolText = retryExchangeChecks({
    transcript: { messages: [{ role: "tool", blocks: [{ type: "text", status: "passed" }] }] },
    records: [],
  });
  assert.equal(toolText.checks.last_validation_is_closed, false);
  const nullRecord = retryExchangeChecks({ transcript: { messages: [] }, records: [null] });
  assert.equal(nullRecord.checks.revision_exchange_has_expected_calls, false);
  const assistantCall = { role: "assistant", provider_call_ref: "pcall-1", provider_run_ref: "prun-1", blocks: [{ type: "tool_call", name: "revise_pending_artifact" }] };
  const noResponse = retryExchangeChecks({
    transcript: { messages: [assistantCall] },
    records: [{ provider_call_ref: "pcall-1" }],
  });
  assert.equal(noResponse.checks.revision_exchange_has_expected_calls, false);
  const nullBody = retryExchangeChecks({
    transcript: { messages: [assistantCall] },
    records: [{ provider_call_ref: "pcall-1", response: { body: null } }],
  });
  assert.equal(nullBody.checks.revision_exchange_has_expected_calls, false);
});

test("eventTypesAfter 接受正好落在 since 的广播", () => {
  const wire = [frame("received", AT, [null, null, TOPIC, "agent_event", { event_type: "artifact_adopted" }])];
  assert.equal(revisionDecisionEvents(wire, TOPIC, AT).length, 1);
});

test("revisionWhyChecks 接受正好落在 Why 前后边界上的 replay", () => {
  const path = "/api/works/work-1/sessions/session-1/turns/turn-child/replay";
  const input = {
    workId: "work-1",
    sessionId: "session-1",
    childTurnId: "turn-child",
    beforeWhy: { at: BEFORE },
    afterWhy: { at: AFTER },
  };
  for (const at of [BEFORE, AFTER]) {
    assert.equal(
      revisionWhyChecks({ ...input, wire: [{ direction: "http", at, status: 200, path }] })
        .why_uses_scoped_persisted_replay,
      true,
    );
  }
});

test("child 业务结果可先报告 running；真实运行终态与同run交付必须共同成立", () => {
  const childRecord = { id: "child-run", status: "completed", workspace_id: "owned",
    work_id: "work-1", session_id: "session-1", parent_turn_ref: "source-turn" };
  const childTurnResult = { turn_id: "child-turn", work_id: "work-1", session_id: "session-1",
    agent_run: { run_id: "child-run", parent_turn_ref: "source-turn", status: "running" } };
  const wire = [frame("received", AFTER, [null, null, TOPIC, "turn_result", childTurnResult])];
  const base = { childRecord, childTurnResult, wire, childRunId: "child-run", childTurnId: "child-turn",
    sourceTurnId: "source-turn", sourceUserTurnId: "source-user", childTurnResultsCount: 1 };
  assert.equal(revisionRunChecks(base).one_work_turn_per_child_run, true);
  for (const mutate of [
    (value) => { value.childRecord.status = "running"; },
    (value) => { delete value.childRecord.status; },
    (value) => { value.wire = []; },
    (value) => { value.childRecord.id = "foreign"; },
    (value) => { value.wire[0].frame[4].agent_run.run_id = "foreign"; },
    (value) => { value.childTurnResult.agent_run.status = "completed"; value.childRecord.status = "running"; },
  ]) {
    const changed = structuredClone(base); mutate(changed);
    assert.equal(revisionRunChecks(changed).one_work_turn_per_child_run, false);
  }
});

test("revisionRunChecks 对半缺失的 child trace 关闭", () => {
  const run = revisionRunChecks({ childInteraction: null, decisionTrace: {} });
  assert.equal(run.child_result_and_trace_are_committed, false);
});

test("artifact 判据对 null pending/items/spans/payload 关闭而不崩溃", () => {
  const artifact = {
    artifact_id: "rev",
    artifact_type: "prose_fragment",
    adoption_status: "TENTATIVE",
    payload: { items: [] },
  };
  const childTurnResult = {
    adoption_state: { pending: [artifact] },
    trace_summary: { quality_review_source: { artifact_ref: "rev" } },
    available_actions: [{ target_ref: "rev" }],
  };
  const checks = revisionArtifactChecks({
    childTurnResult,
    sourceArtifactId: "source",
    sourceOriginal: undefined,
    sourceWireOriginal: undefined,
    lastLegalResponse: undefined,
    lastLegalArguments: undefined,
    sourceFinding: { evidence_spans: [null] },
    actionPayload: {},
    sourceTurnId: "turn-source",
  }).checks;
  assert.equal(checks.revision_actions_target_revision_only, true);

  const nullPending = revisionArtifactChecks({
    childTurnResult: {
      adoption_state: { pending: [null] },
      trace_summary: { quality_review_source: { artifact_ref: "missing" } },
    },
    sourceArtifactId: "source",
  }).checks;
  assert.equal(nullPending.revision_artifact_is_sibling_tentative, false);

  const nullItems = revisionArtifactChecks({
    childTurnResult: {
      adoption_state: {
        pending: [
          {
            artifact_id: "rev",
            artifact_type: "prose_fragment",
            adoption_status: "TENTATIVE",
            payload: { items: [null] },
          },
        ],
      },
      trace_summary: { quality_review_source: { artifact_ref: "rev" } },
    },
    sourceArtifactId: "source",
    lastLegalArguments: { items: [null] },
  }).checks;
  assert.equal(nullItems.artifact_items_match_last_legal_response_bytes, false);
  assert.equal(revisionArtifactChecks({}).measured.revision_artifact_id, null);
  assert.equal(
    revisionArtifactChecks({
      childTurnResult,
      sourceArtifactId: "source",
      lastLegalArguments: { items: [null] },
    }).measured.revision_artifact_id,
    "rev",
  );
});

test("retryExchangeChecks 的 validation 读取只认 tool 角色的 validation_result", () => {
  const twoToolText = retryExchangeChecks({
    transcript: {
      messages: [
        { role: "tool", blocks: [{ type: "text", status: "passed" }] },
        { role: "tool", blocks: [{ type: "text", status: "passed" }] },
      ],
    },
    records: [],
  });
  assert.equal(twoToolText.checks.last_validation_is_closed, false);
  const twoAssistantValidation = retryExchangeChecks({
    transcript: {
      messages: [
        { role: "assistant", blocks: [{ type: "validation_result", status: "passed" }] },
        { role: "assistant", blocks: [{ type: "validation_result", status: "passed" }] },
      ],
    },
    records: [],
  });
  assert.equal(twoAssistantValidation.checks.last_validation_is_closed, false);
});

test("retryExchangeChecks 接受 JSON 字符串 arguments 且缺 validation 时关闭", () => {
  const call = {
    role: "assistant",
    provider_call_ref: "pcall-1",
    provider_run_ref: "prun-1",
    blocks: [{ type: "tool_call", call_id: "call-1", name: "revise_pending_artifact" }],
  };
  const validation = {
    role: "tool",
    blocks: [{ type: "validation_result", call_id: "call-1", status: "failed", reason_code: "capability_not_available" }],
  };
  const record = {
    provider_call_ref: "pcall-1",
    response: { body: { tool_calls: [{ name: "revise_pending_artifact", arguments: "{}" }] } },
  };
  const accepted = retryExchangeChecks({ transcript: { messages: [call, validation] }, records: [record] });
  assert.equal(accepted.checks.rejected_responses_have_expected_invalid_arguments_and_receipts, true);
  const withoutValidation = retryExchangeChecks({ transcript: { messages: [call] }, records: [record] });
  assert.equal(withoutValidation.checks.rejected_responses_have_expected_invalid_arguments_and_receipts, false);
});

test("retryExchangeChecks 对重复 pcall 与缺 request_body/空 message 关闭", () => {
  const call = (pcall, callId) => ({
    role: "assistant",
    provider_call_ref: pcall,
    provider_run_ref: `prun-${callId}`,
    blocks: [{ type: "tool_call", call_id: callId, name: "revise_pending_artifact" }],
  });
  const duplicate = retryExchangeChecks({
    transcript: { messages: [call("pcall-1", "call-1"), call("pcall-1", "call-2")] },
    records: [
      { provider_call_ref: "pcall-1" },
      { provider_call_ref: "pcall-1" },
    ],
  });
  assert.equal(duplicate.checks.revision_exchange_has_expected_calls, false);
  const noRequests = retryExchangeChecks({
    transcript: { messages: [call("pcall-1", "call-1"), call("pcall-2", "call-2")] },
    records: [
      { provider_call_ref: "pcall-1" },
      { provider_call_ref: "pcall-2" },
    ],
  });
  assert.equal(noRequests.checks.each_retry_request_preserves_strict_prefix, false);
  const nullMessage = retryExchangeChecks({
    transcript: { messages: [call("pcall-1", "call-1"), call("pcall-2", "call-2")] },
    records: [
      { provider_call_ref: "pcall-1", request_body: { messages: [null] } },
      { provider_call_ref: "pcall-2", request_body: { messages: [null, null] } },
    ],
  });
  assert.equal(nullMessage.checks.revision_request_carries_source_bytes_and_findings, false);
});

test("artifact 判据对空 child、双候选 trace ref 与缺 payload 关闭", () => {
  assert.equal(
    revisionArtifactChecks({ childTurnResult: {}, sourceArtifactId: "source" }).checks
      .revision_artifact_is_sibling_tentative,
    false,
  );
  const first = { artifact_id: "first", artifact_type: "prose_fragment", adoption_status: "TENTATIVE" };
  const second = { artifact_id: "second", artifact_type: "prose_fragment", adoption_status: "TENTATIVE" };
  const selected = revisionArtifactChecks({
    childTurnResult: {
      adoption_state: { pending: [first, second] },
      trace_summary: { quality_review_source: { artifact_ref: "second" } },
    },
    sourceArtifactId: "source",
  }).revisionArtifact;
  assert.equal(selected?.artifact_id, "second");

  const source = { artifact_id: "source", artifact_type: "prose_fragment", adoption_status: "TENTATIVE" };
  const wrongType = { artifact_id: "wrong", artifact_type: "other", adoption_status: "TENTATIVE" };
  const valid = { artifact_id: "valid", artifact_type: "prose_fragment", adoption_status: "TENTATIVE" };
  const noRef = revisionArtifactChecks({
    childTurnResult: { adoption_state: { pending: [source, wrongType, valid] } },
    sourceArtifactId: "source",
  }).revisionArtifact;
  assert.equal(noRef, null);
  const badRef = revisionArtifactChecks({
    childTurnResult: {
      adoption_state: { pending: [source, wrongType, valid] },
      trace_summary: { quality_review_source: { artifact_ref: "missing" } },
    },
    sourceArtifactId: "source",
  }).revisionArtifact;
  assert.equal(badRef, null);

  const noPayload = revisionArtifactChecks({
    childTurnResult: {
      adoption_state: { pending: [{ artifact_id: "rev", artifact_type: "prose_fragment" }] },
      trace_summary: { quality_review_source: { artifact_ref: "rev" } },
    },
    sourceArtifactId: "source",
    lastLegalArguments: { items: [null] },
  }).checks;
  assert.equal(noPayload.artifact_items_match_last_legal_response_bytes, false);
});

test("artifact 判据用 impact_scope 判定 local 并暴露 measured scope", () => {
  const item = (id, body) => ({ item_id: id, title: id, body, rationale: id });
  const original = item("source-item", "甲乙原句尾");
  const revised = item("rev-item", "甲丙改写完全不同尾");
  const revisionArtifact = {
    artifact_id: "rev",
    artifact_type: "prose_fragment",
    adoption_status: "TENTATIVE",
    payload: { items: [revised] },
  };
  const result = revisionArtifactChecks({
    childTurnResult: {
      adoption_state: { pending: [revisionArtifact] },
      trace_summary: { quality_review_source: { artifact_ref: "rev" } },
      available_actions: [{ target_ref: "rev" }],
    },
    sourceArtifactId: "source",
    sourceOriginal: { artifact_id: "source", adoption_status: "TENTATIVE", payload: { items: [original] } },
    sourceWireOriginal: { payload: { items: [original] } },
    lastLegalArguments: { items: [revised] },
    sourceFinding: { impact_scope: "local", evidence_spans: [{ text: "原句" }] },
    actionPayload: { quality_finding_refs: [] },
    sourceTurnId: "turn-source",
  });
  assert.equal(result.checks.out_of_scope_bytes_preserved, false);
  assert.equal(result.measured.revision_scope, "local");
});

test("retryExchangeChecks 在 firstRequest 缺失而 secondRequest 存在时关闭", () => {
  const call = (pcall, callId) => ({
    role: "assistant",
    provider_call_ref: pcall,
    provider_run_ref: `prun-${callId}`,
    blocks: [{ type: "tool_call", call_id: callId, name: "revise_pending_artifact" }],
  });
  const result = retryExchangeChecks({
    transcript: { messages: [call("pcall-1", "call-1"), call("pcall-2", "call-2")] },
    records: [
      { provider_call_ref: "pcall-1" },
      { provider_call_ref: "pcall-2", request: { body: { messages: [] } } },
    ],
  });
  assert.equal(result.checks.each_retry_request_preserves_strict_prefix, false);
});

function grantForTest(body, instruction = "") {
  return { base_body: body, base_hash: createHash("sha256").update(body, "utf8").digest("hex"),
    findings: [{ suggested_revision: { instruction } }] };
}

test("修订请求核验完整会话 Scope，调用计数保持当前 run", () => {
  const scope = (text, revision) => ({
    role: "scope_update", provenance: "application",
    source_refs: [], versions: { scope_revision: revision },
    blocks: [{ type: "scope", content: { operation: { quality_revision: grantForTest(text) } } }],
  });
  const oldScope = scope("上一轮原文", 1);
  const currentScope = scope("当前原文", 2);
  const call = (suffix) => ({
    role: "assistant", provenance: "model",
    provider_call_ref: "pcall-" + suffix, provider_run_ref: "prun-" + suffix,
    blocks: [{ type: "tool_call", call_id: "call-" + suffix, name: "revise_pending_artifact", arguments: {} }],
  });
  const currentCall = call("current");
  const transcript = { messages: [currentScope, currentCall] };
  const previousResult = { type: "validation_result", call_id: "call-previous", status: "failed", reason_code: "invalid_tool_arguments" };
  const sessionMessages = [oldScope, call("previous"),
    { role: "tool", provenance: "tool_result", blocks: [previousResult] },
    ...transcript.messages, scope("未来原文", 3)];
  const record = {
    provider_call_ref: "pcall-current", provider_run_ref: "prun-current",
    request: { body: { messages: [
      scopeWireMessage(oldScope.blocks[0].content, { versions: oldScope.versions }),
      { role: "assistant", content: "", tool_calls: [{ id: "call-previous", type: "function",
        function: { name: "revise_pending_artifact", arguments: "{}" } }] },
      { role: "tool", tool_call_id: "call-previous", content: toolResultContent(previousResult) },
      scopeWireMessage(currentScope.blocks[0].content, { versions: currentScope.versions }),
    ] } },
    response: { body: { tool_calls: [{ name: "revise_pending_artifact", arguments: {} }] } },
  };
  const check = (messages) => retryExchangeChecks({
    transcript, sessionMessages: messages, records: [record], originalBody: "当前原文",
  });
  const result = check(sessionMessages);
  assert.equal(result.checks.revision_request_carries_source_bytes_and_findings, true);
  assert.equal(result.measured.revision_call_count, 1);
  assert.equal(check(null).checks.revision_request_carries_source_bytes_and_findings, false);
  assert.equal(check(transcript.messages).checks.revision_request_carries_source_bytes_and_findings, false);
  const changed = structuredClone(sessionMessages);
  changed[0].versions.scope_revision += 1;
  assert.equal(check(changed).checks.revision_request_carries_source_bytes_and_findings, false);
  const originalWire = structuredClone(record.request.body.messages);
  record.request.body.messages[1].tool_calls[0].function.arguments = '{"injected":true}';
  assert.equal(check(sessionMessages).checks.revision_request_carries_source_bytes_and_findings, false);
  record.request.body.messages = originalWire;
  [record.request.body.messages[1], record.request.body.messages[2]] = [record.request.body.messages[2], record.request.body.messages[1]];
  assert.equal(check(sessionMessages).checks.revision_request_carries_source_bytes_and_findings, false);
});

test("requestCarries 把空白 findingInstruction 视为无要求，非空缺失时关闭", () => {
  const content = { operation: { quality_revision: grantForTest("原文") } };
  const scope = {
    role: "scope_update",
    provenance: "application",
    source_refs: [],
    versions: {},
    blocks: [{ type: "scope", content }],
  };
  const call = {
    role: "assistant",
    provenance: "model",
    provider_call_ref: "pcall-1",
    provider_run_ref: "prun-1",
    blocks: [{ type: "tool_call", call_id: "call-1", name: "revise_pending_artifact" }],
  };
  const record = {
    provider_call_ref: "pcall-1",
    provider_run_ref: "prun-1",
    request: { body: { messages: [scopeWireMessage(content)] } },
    response: { body: { tool_calls: [{ name: "revise_pending_artifact", arguments: {} }] } },
  };
  const transcript = { messages: [scope, call] };
  const accepted = retryExchangeChecks({
    transcript,
    sessionMessages: transcript.messages,
    records: [record],
    originalBody: "原文",
    findingInstruction: undefined,
  });
  assert.equal(accepted.checks.revision_request_carries_source_bytes_and_findings, true);
  const rejected = retryExchangeChecks({
    transcript,
    sessionMessages: transcript.messages,
    records: [record],
    originalBody: "原文",
    findingInstruction: "具体要求",
  });
  assert.equal(rejected.checks.revision_request_carries_source_bytes_and_findings, false);
});

test("retryExchangeChecks 拒绝 null 或空 items 的第二响应", () => {
  const transcript = {
    messages: [
      {
        role: "assistant",
        provider_call_ref: "pcall-1",
        provider_run_ref: "prun-1",
        blocks: [{ type: "tool_call", call_id: "call-1", name: "revise_pending_artifact" }],
      },
      { role: "tool", blocks: [{ type: "validation_result", call_id: "call-1", status: "failed", reason_code: "capability_not_available" }] },
      {
        role: "assistant",
        provider_call_ref: "pcall-2",
        provider_run_ref: "prun-2",
        blocks: [{ type: "tool_call", call_id: "call-2", name: "revise_pending_artifact" }],
      },
      { role: "tool", blocks: [{ type: "validation_result", call_id: "call-2", status: "passed", reason_code: "tentative_artifact_validated" }] },
    ],
  };
  const records = [
    {
      provider_call_ref: "pcall-1",
      response: { body: { tool_calls: [{ name: "revise_pending_artifact", arguments: {} }] } },
    },
    {
      provider_call_ref: "pcall-2",
      response: { body: { tool_calls: [{ name: "revise_pending_artifact", arguments: { items: [null] } }] } },
    },
  ];
  assert.equal(
    retryExchangeChecks({ transcript, records }).checks.last_response_is_legal_local_revision,
    false,
  );
  records[1].response.body.tool_calls[0].arguments = { items: [] };
  assert.equal(
    retryExchangeChecks({ transcript, records }).checks.last_response_is_legal_local_revision,
    false,
  );
});

test("artifact 字节判据对同长度不同字节关闭", () => {
  const revisionItem = { item_id: "item-1", title: "标题", body: "正文甲", rationale: "理由" };
  const responseItem = { ...revisionItem, body: "正文乙" };
  const artifact = {
    artifact_id: "rev",
    artifact_type: "prose_fragment",
    adoption_status: "TENTATIVE",
    payload: { items: [revisionItem] },
  };
  const checks = revisionArtifactChecks({
    childTurnResult: {
      adoption_state: { pending: [artifact] },
      trace_summary: { quality_review_source: { artifact_ref: "rev" } },
    },
    sourceArtifactId: "source",
    lastLegalArguments: { items: [responseItem] },
  }).checks;
  assert.equal(checks.artifact_items_match_last_legal_response_bytes, false);
});

function mappedArtifactInput() {
  const f = mappedRevisionFixture();
  const source = { artifact_id: "source", adoption_status: "TENTATIVE", payload: { items: [f.originalItem] } };
  const revision = { artifact_id: "rev", artifact_type: "prose_fragment", adoption_status: "TENTATIVE", payload: { items: [{ ...f.revisedItem, provider_call_ref: "pcall-patch" }] } };
  return {
    sourceOriginal: source, sourceWireOriginal: structuredClone(source), sourceArtifactId: "source",
    sourceFinding: { revision_scope: "local", evidence_spans: f.spans },
    sourceFindings: [{ revision_scope: "local", evidence_spans: f.spans }],
    lastGrant: f.scope, lastLegalArguments: f.argumentsValue, lastLegalResponse: { provider_call_ref: "pcall-patch" },
    childTurnResult: { adoption_state: { pending: [revision] }, trace_summary: { quality_review_source: { artifact_ref: "rev" } } },
  };
}

test("D3 artifact 字节判据要求完整单候选与原生映射", () => {
  const check = f => revisionArtifactChecks(f).checks.artifact_items_match_last_legal_response_bytes;
  assert.equal(check(mappedArtifactInput()), true);
  for (const mutate of [
    f => { f.lastLegalArguments.items[1].body = "正文丙"; },
    f => { f.lastLegalArguments.items.pop(); },
    f => { f.lastLegalArguments.items.push(structuredClone(f.lastLegalArguments.items[0])); },
    f => { f.childTurnResult.adoption_state.pending[0].payload.items.push({ item_id: "extra", body: "额外" }); },
    f => { f.childTurnResult.adoption_state.pending[0].payload.items.push(structuredClone(f.childTurnResult.adoption_state.pending[0].payload.items[0])); },
  ]) {
    const f = mappedArtifactInput();
    mutate(f);
    assert.equal(check(f), false);
  }
});

test("原稿保留核验完整 item 集合而非首项", () => {
  const item = (id, body) => ({ item_id: id, title: `标题-${id}`, body, rationale: `理由-${id}` });
  const sourceItems = [item("source-1", "原一"), item("source-2", "原二")];
  const revision = {
    artifact_id: "rev",
    artifact_type: "prose_fragment",
    adoption_status: "TENTATIVE",
    payload: { items: [item("rev-1", "改一")] },
  };
  const base = {
    childTurnResult: {
      adoption_state: { pending: [revision] },
      trace_summary: { quality_review_source: { artifact_ref: "rev" } },
    },
    sourceArtifactId: "source",
    sourceOriginal: {
      artifact_id: "source",
      adoption_status: "TENTATIVE",
      payload: { items: sourceItems },
    },
    sourceWireOriginal: { payload: { items: structuredClone(sourceItems) } },
  };
  const check = (over = {}) =>
    revisionArtifactChecks({ ...base, ...over }).checks
      .original_artifact_unchanged_and_tentative;
  assert.equal(check(), true);
  assert.equal(
    check({
      sourceWireOriginal: {
        payload: { items: [sourceItems[0], { ...sourceItems[1], body: "被改" }] },
      },
    }),
    false,
  );
  assert.equal(
    check({ sourceWireOriginal: { payload: { items: [sourceItems[0]] } } }),
    false,
  );
  assert.equal(
    check({
      sourceWireOriginal: {
        payload: { items: [...sourceItems, item("source-3", "原三")] },
      },
    }),
    false,
  );
  assert.equal(
    check({
      sourceWireOriginal: {
        payload: { items: [sourceItems[0], { ...sourceItems[1], item_id: "source-1" }] },
      },
    }),
    false,
  );
  assert.equal(
    check({
      sourceWireOriginal: {
        payload: { items: [sourceItems[0], sourceItems[0]] },
      },
    }),
    false,
  );
  assert.equal(
    check({
      sourceOriginal: {
        artifact_id: "source",
        adoption_status: "TENTATIVE",
        payload: { items: [sourceItems[0], sourceItems[0]] },
      },
      sourceWireOriginal: { payload: { items: [sourceItems[0], sourceItems[1]] } },
    }),
    false,
  );
  assert.equal(
    check({
      sourceWireOriginal: {
        payload: { items: [item("other-1", "原一"), item("other-2", "原二")] },
      },
    }),
    false,
  );
});

test("v2 receipt 必须携带 run/receipt 身份且与 row/source/child 一致", () => {
  const sourceRecord = { work_id: "work-1", workspace_id: "workspace-1", session_id: "session-1" };
  const base = {
    receiptId: "receipt-1",
    childRunId: "child-run",
    sourceTurnId: "source-turn",
    sourceRecord,
    receiptRow: {
      id: "receipt-1",
      source_turn_ref: "source-turn",
      action_type: "revise_from_findings",
      session_id: "session-1",
      work_id: "work-1",
      result: { admission_version: 2, run_id: "child-run", receipt_id: "receipt-1" },
    },
  };
  const check = (receiptRow) =>
    revisionRunChecks({ ...base, receiptRow }).receipt_stable_and_persisted;
  assert.equal(check(base.receiptRow), true);
  for (const result of [
    null,
    { run_id: "child-run", receipt_id: "receipt-1" },
    { admission_version: 1, run_id: "child-run", receipt_id: "receipt-1" },
    { admission_version: "2", run_id: "child-run", receipt_id: "receipt-1" },
    { admission_version: 2, receipt_id: "receipt-1" },
    { admission_version: 2, run_id: "child-run" },
    { admission_version: 2, run_id: "other-run", receipt_id: "receipt-1" },
    { admission_version: 2, run_id: "child-run", receipt_id: "other-receipt" },
  ]) {
    assert.equal(check({ ...base.receiptRow, result }), false, JSON.stringify(result));
  }
  assert.equal(check({ ...base.receiptRow, source_turn_ref: "other-turn" }), false);
  assert.equal(check({ ...base.receiptRow, action_type: "accept" }), false);
  assert.equal(check({ ...base.receiptRow, session_id: "other-session" }), false);
  assert.equal(check({ ...base.receiptRow, work_id: "other-work" }), false);
});

test("第二请求必须逐字携带第一轮 assistant tool_calls 与关联 validation", () => {
  const originalBody = "他猛地侧身。";
  const legal = { items: [{ item_id: "item-1", title: "标题", body: "改后。", rationale: "理由" }] };
  const firstRequest = [scopeWireMessage({ operation: { quality_revision: grantForTest(originalBody) } })];
  const call = (id, pcall, prun, args) => ({
    role: "assistant",
    provenance: "model",
    provider_call_ref: pcall,
    provider_run_ref: prun,
    blocks: [{ type: "tool_call", call_id: id, name: "revise_pending_artifact", arguments: args }],
  });
  const validation = (id, status, reason) => ({
    role: "tool",
    blocks: [{ type: "validation_result", call_id: id, status, reason_code: reason }],
  });
  const appended = (over = {}) => ({
    role: "assistant",
    content: "",
    tool_calls: [
      {
        id: "call-1",
        type: "function",
        function: { name: "revise_pending_artifact", arguments: "{}" },
        ...over,
      },
    ],
  });
  const failed = (over = {}) => ({
    role: "tool",
    tool_call_id: over.call_id ?? "call-1",
    content: toolResultContent({
      type: "validation_result",
      call_id: "call-1",
      status: "failed",
      reason_code: "capability_not_available",
      ...over,
    }),
  });
  const firstResponseCall = { id: "call-1", name: "revise_pending_artifact", arguments: {} };
  const run = ({ appendedMessage = appended(), failedMessage = failed(), responseCall = firstResponseCall } = {}) =>
    retryExchangeChecks({
      originalBody,
      transcript: {
        messages: [
          call("call-1", "pcall-1", "prun-1", {}),
          validation("call-1", "failed", "capability_not_available"),
          call("call-2", "pcall-2", "prun-2", legal),
          validation("call-2", "passed", "tentative_artifact_validated"),
        ],
      },
      records: [
        {
          provider_call_ref: "pcall-1",
          request: { body: { messages: firstRequest } },
          response: { body: { tool_calls: [responseCall] } },
        },
        {
          provider_call_ref: "pcall-2",
          request: {
            body: { messages: [...firstRequest, appendedMessage, failedMessage] },
          },
          response: {
            body: {
              tool_calls: [{ id: "call-2", name: "revise_pending_artifact", arguments: legal }],
            },
          },
        },
      ],
    });
  assert.equal(run().checks.each_retry_request_appends_only_native_result, true);
  assert.equal(
    run({
      responseCall: {
        id: "call-1",
        name: "revise_pending_artifact",
        arguments: "{ }",
      },
    }).checks.each_retry_request_appends_only_native_result,
    false,
  );
  assert.equal(
    run({ appendedMessage: appended({ id: "call-other" }) }).checks
      .each_retry_request_appends_only_native_result,
    false,
  );
  assert.equal(
    run({ appendedMessage: appended({ function: { name: "other_tool", arguments: "{}" } }) }).checks
      .each_retry_request_appends_only_native_result,
    false,
  );
  assert.equal(
    run({ appendedMessage: appended({ function: { name: "revise_pending_artifact", arguments: '{"fabricated":true}' } }) }).checks
      .each_retry_request_appends_only_native_result,
    false,
  );
  assert.equal(
    run({ failedMessage: failed({ call_id: "call-other" }) }).checks
      .each_retry_request_appends_only_native_result,
    false,
  );
  assert.equal(
    run({ failedMessage: failed({ status: "passed" }) }).checks
      .each_retry_request_appends_only_native_result,
    false,
  );
  const missingId = run({ responseCall: { name: "revise_pending_artifact", arguments: {} } });
  assert.equal(missingId.checks.each_retry_request_appends_only_native_result, true);
  const twoCalls = appended();
  twoCalls.tool_calls.push(structuredClone(twoCalls.tool_calls[0]));
  assert.equal(
    run({ appendedMessage: twoCalls }).checks.each_retry_request_appends_only_native_result,
    false,
  );
});

test("local 修订在源/修订 item 数不唯一时关闭", () => {
  const check = f => revisionArtifactChecks(f).checks.out_of_scope_bytes_preserved;
  assert.equal(check(mappedArtifactInput()), true);
  const source = mappedArtifactInput();
  source.sourceOriginal.payload.items.push({ item_id: "source-2", body: "原文二" });
  assert.equal(check(source), false);
  const revision = mappedArtifactInput();
  revision.childTurnResult.adoption_state.pending[0].payload.items.push({ item_id: "rev-2", body: "候选二" });
  assert.equal(check(revision), false);
});

test("originalPreserved 在半缺失的 source 原稿上关闭而不崩溃", () => {
  const checks = revisionArtifactChecks({
    childTurnResult: { adoption_state: { pending: [] } },
    sourceArtifactId: "source",
    sourceWireOriginal: { payload: { items: [{ title: "source-item" }] } },
  }).checks;
  assert.equal(checks.original_artifact_unchanged_and_tentative, false);
});

test("sourceMissionEvents 只取同 topic/run、接收方向且不早于 source 的真实 mission_derived", () => {
  const event = (at, body, direction = "received", topic = TOPIC) =>
    frame(direction, at, [null, null, topic, "agent_event", body]);
  const mission = (runRef) => ({
    run_ref: runRef,
    event_type: "mission_derived",
    payload: { mission_ref: "mission:cm_1" },
  });
  const own = event(AFTER, mission("run-source"));
  const rows = [
    event(BEFORE, mission("run-source")),
    event(AFTER, mission("run-other")),
    event(AFTER, mission("run-source"), "sent"),
    event(AFTER, mission("run-source"), "received", FOREIGN),
    event(AFTER, { ...mission("run-source"), event_type: "other" }),
    own,
  ];
  const found = sourceMissionEvents(rows, { topic: TOPIC, since: AT, runId: "run-source" });
  assert.equal(found.length, 1);
  assert.equal(found[0], own);
  assert.deepEqual(sourceMissionEvents([], { topic: TOPIC, since: AT, runId: "run-source" }), []);
  for (const bad of [
    null,
    { topic: "", since: AT, runId: "run-source" },
    { topic: TOPIC, since: 1, runId: "run-source" },
    { topic: TOPIC, since: "", runId: "run-source" },
    { topic: TOPIC, since: AT, runId: "" },
    {},
  ]) {
    assert.deepEqual(sourceMissionEvents([own], bad), [], JSON.stringify(bad));
  }
  const nullBody = frame("received", AFTER, [null, null, TOPIC, "agent_event", null]);
  assert.deepEqual(sourceMissionEvents([nullBody], { topic: TOPIC, since: AT, runId: "run-source" }), []);
});


test("canonical IR 重试请求按 blocks 证明第一轮 tool_call/validation 原样追加", () => {
  const originalBody = "他猛地侧身。";
  const legal = { items: [{ item_id: "item-1", title: "标题", body: "改后。", rationale: "理由" }] };
  const firstBody = irBodyFromWire({
    messages: [scopeWireMessage({ operation: { quality_revision: grantForTest(originalBody) } })],
  });
  const appendedAssistant = {
    role: "assistant",
    provenance: "model",
    blocks: [{ type: "tool_call", call_id: "call-1", name: "revise_pending_artifact", arguments: {} }],
    source_refs: [],
    versions: {},
  };
  const appendedValidation = {
    role: "tool",
    provenance: "tool_result",
    blocks: [
      {
        type: "validation_result",
        call_id: "call-1",
        status: "failed",
        reason_code: "capability_not_available",
      },
    ],
    source_refs: [],
    versions: {},
  };
  const secondBody = {
    ...firstBody,
    messages: [...firstBody.messages, appendedAssistant, appendedValidation],
  };
  const call = (id, pcall, prun, args) => ({
    role: "assistant",
    provenance: "model",
    provider_call_ref: pcall,
    provider_run_ref: prun,
    blocks: [{ type: "tool_call", call_id: id, name: "revise_pending_artifact", arguments: args }],
  });
  const validation = (id, status, reason) => ({
    role: "tool",
    blocks: [{ type: "validation_result", call_id: id, status, reason_code: reason }],
  });
  const transcript = {
    messages: [
      ...structuredClone(firstBody.messages),
      call("call-1", "pcall-1", "prun-1", {}),
      validation("call-1", "failed", "capability_not_available"),
      call("call-2", "pcall-2", "prun-2", legal),
      validation("call-2", "passed", "tentative_artifact_validated"),
    ],
  };
  const result = retryExchangeChecks({
    originalBody,
    transcript,
    sessionMessages: transcript.messages,
    records: [
      {
        provider_call_ref: "pcall-1",
        provider_run_ref: "prun-1",
        request_format: "authoring-request-ir/v1",
        request_body: firstBody,
        response: { body: { tool_calls: [{ id: "call-1", name: "revise_pending_artifact", arguments: {} }] } },
      },
      {
        provider_call_ref: "pcall-2",
        provider_run_ref: "prun-2",
        request_format: "authoring-request-ir/v1",
        request_body: secondBody,
        response: { body: { tool_calls: [{ id: "call-2", name: "revise_pending_artifact", arguments: legal }] } },
      },
    ],
  });
  assert.equal(result.checks.each_retry_request_preserves_strict_prefix, true);
  assert.equal(result.checks.each_retry_request_appends_only_native_result, true);
  assert.equal(result.checks.revision_request_carries_source_bytes_and_findings, true);
  assert.equal(result.checks.last_response_is_legal_local_revision, true);
});

test("R07 raw={} 的当前 capability_not_available 回执可证明两轮纠错", () => {
  const { childTranscript } = revisionFixtureTranscripts();
  const records = revisionFixtureRecords().filter(
    (record) => record.provider_call_ref === "pcall-1" || record.provider_call_ref === "pcall-2",
  );
  const first = records.find((record) => record.provider_call_ref === "pcall-1");
  const second = records.find((record) => record.provider_call_ref === "pcall-2");
  const rejected = childTranscript.messages.find(
    (message) => message.role === "tool" && message.blocks[0].call_id === "call-1",
  );
  assert.deepEqual(first.response.body.tool_calls[0].arguments, {});
  rejected.blocks[0].reason_code = "capability_not_available";
  second.request_body.messages.at(-1).blocks[0].reason_code = "capability_not_available";
  const result = retryExchangeChecks({ transcript: childTranscript, records });
  assert.equal(result.measured.first_reason_code, "capability_not_available");
  assert.equal(result.checks.revision_exchange_has_expected_calls, true);
  assert.deepEqual({
    rejected: result.checks.rejected_responses_have_expected_invalid_arguments_and_receipts,
    appended: result.checks.each_retry_request_appends_only_native_result,
  }, { rejected: true, appended: true });
});

test("R07 raw={} 不接受旧 invalid_items 代替当前接收合同拒收码", () => {
  const { childTranscript } = revisionFixtureTranscripts();
  const records = revisionFixtureRecords().filter(
    (record) => record.provider_call_ref === "pcall-1" || record.provider_call_ref === "pcall-2",
  );
  const first = records.find((record) => record.provider_call_ref === "pcall-1");
  const second = records.find((record) => record.provider_call_ref === "pcall-2");
  const rejected = childTranscript.messages.find(
    (message) => message.role === "tool" && message.blocks[0].call_id === "call-1",
  );
  assert.deepEqual(first.response.body.tool_calls[0].arguments, {});
  rejected.blocks[0].reason_code = "invalid_items";
  second.request_body.messages.at(-1).blocks[0].reason_code = "invalid_items";
  const result = retryExchangeChecks({ transcript: childTranscript, records });
  assert.equal(result.measured.first_reason_code, "invalid_items");
  assert.equal(result.checks.revision_exchange_has_expected_calls, true);
  assert.deepEqual({
    rejected: result.checks.rejected_responses_have_expected_invalid_arguments_and_receipts,
    appended: result.checks.each_retry_request_appends_only_native_result,
  }, { rejected: false, appended: false });
});

test("three logical responses require both distinct rejection receipts and both strict request continuations", () => {
  const { childTranscript } = revisionFixtureTranscripts();
  const [first, legal] = revisionFixtureRecords().filter(
    record => ["pcall-1", "pcall-2"].includes(record.provider_call_ref));
  const index = childTranscript.messages.findIndex(message => message.provider_call_ref === "pcall-2");
  const failed = structuredClone(childTranscript.messages[index]);
  failed.provider_call_ref = "pcall-intermediate";
  failed.provider_run_ref = "prun-intermediate";
  failed.blocks[0].call_id = "call-intermediate";
  failed.blocks[0].arguments = { items: [] };
  const receipt = structuredClone(childTranscript.messages[index + 1]);
  receipt.blocks[0].call_id = "call-intermediate";
  receipt.blocks[0].status = "failed";
  receipt.blocks[0].reason_code = "capability_not_available";
  childTranscript.messages.splice(index, 0, failed, receipt);

  const intermediate = structuredClone(legal);
  intermediate.provider_call_ref = failed.provider_call_ref;
  intermediate.provider_run_ref = failed.provider_run_ref;
  intermediate.response.body.tool_calls[0].id = "call-intermediate";
  intermediate.response.body.tool_calls[0].arguments = { items: [] };
  legal.request_body.messages.push(structuredClone(failed), structuredClone(receipt));
  const refusal = structuredClone(first);
  refusal.provider_call_ref = "pcall-refused";
  refusal.provider_run_ref = "prun-refused";
  refusal.response = { status: "error", body: { error: { type: "connection_refused" } } };
  const input = {
    transcript: childTranscript,
    records: [refusal, first, intermediate, legal],
    expectedInvalidArguments: [{}, { items: [] }],
    expectedTransportErrors: 1,
  };
  const result = retryExchangeChecks(input);
  for (const key of [
    "revision_exchange_has_expected_calls",
    "rejected_responses_have_expected_invalid_arguments_and_receipts",
    "each_retry_request_preserves_strict_prefix",
    "each_retry_request_appends_only_native_result",
    "last_response_is_legal_local_revision",
    "last_validation_is_closed",
  ]) assert.equal(result.checks[key], true, key);
  assert.equal(result.measured.revision_call_count, 3);
  assert.equal(result.measured.revision_physical_attempts, 4);
  assert.equal(result.lastLegalResponse, legal);

  const altered = structuredClone(input);
  altered.records[3].request_body.messages.pop();
  const rejected = retryExchangeChecks(altered);
  assert.equal(rejected.checks.each_retry_request_preserves_strict_prefix, false);
  assert.equal(rejected.checks.each_retry_request_appends_only_native_result, false);

  const repeated = structuredClone(input);
  repeated.records[2].response.body.tool_calls[0].arguments = {};
  assert.equal(retryExchangeChecks(repeated).checks.rejected_responses_have_expected_invalid_arguments_and_receipts, false);
  assert.equal(retryExchangeChecks({ ...input, records: input.records.slice(1) }).checks.revision_exchange_has_expected_calls, false);
});

// Forward M16: independent fixture of one continuation obligation, an actual
// review, actual pending read and one descendant. A count alone proves nothing.
function continuationFixture({ revision = true, replyOnly = false } = {}) {
  const source = sourceAgentFixture();
  const run = structuredClone(source.history.transcript.run);
  run.goal = { version: 1, source_ref: run.parent_turn_ref };
  const target = "chapter:current";
  const baseline = {
    chapter_ref: target,
    prose: "张小葵合上札记。\n\n韩岳勋推开窗。",
    versions: { "draft:current-1": 5, "draft:current-2": 2 },
    draft_version_facts: {
      "draft:current-1": { scene_seq: 1, status: "EDITED_ACCEPTED", superseded_draft_count: 1, revision_kind: "optimistic_lock_token", author_version_ordinal: null },
      "draft:current-2": { scene_seq: 2, status: "ACCEPTED", superseded_draft_count: 0, revision_kind: "optimistic_lock_token", author_version_ordinal: null },
    },
  };
  const hash = text => createHash("sha256").update(text, "utf8").digest("hex");
  const refs = [{ ref: "work:" + run.work_id }];
  const messages = [], records = [], turns = [], pending = [], interactions = [], events = [], broadcasts = [];
  let index = 0, scopeRevision = 0;
  const push = block => messages.push(block);
  const scope = (operation = {}, task = null) => push({
    role: "scope_update", provenance: "application",
    source_refs: refs, versions: { goal: 1, scope_revision: ++scopeRevision },
    blocks: [{ type: "scope", content: { work_id: run.work_id,
      ...(task ? { authoring_task: task } : { goal: { version: 1, source_input_ref: run.goal.source_ref, provenance: "application" } }),
      operation } }],
  });
  const ask = (name, args) => {
    const n = ++index, pcall = "pcall-cont-" + n, prun = "prun-cont-" + n, callId = "call-cont-" + n;
    const block = { type: "tool_call", name, call_id: callId, arguments: args };
    records.push({ provider: "slice_verify", request_format: "authoring-request-ir/v1",
      response_format: "fixture_provider_result/v1", provider_call_ref: pcall, provider_run_ref: prun,
      work_id: run.work_id, session_id: run.session_id, turn_id: run.parent_turn_ref,
      request_body: { ...irBodyFromWire({ run, system: source.history.transcript.system }),
        messages: structuredClone(messages), tools: [{ name, input_schema: { type: "object" } }] },
      response: { status: "ok", body: { content: "", tool_calls: [{ id: callId, name, arguments: structuredClone(args) }] } },
    });
    push({ role: "assistant", provenance: "model", provider_call_ref: pcall, provider_run_ref: prun, blocks: [block] });
    return { pcall, callId };
  };
  const resultBlock = block => push({ role: "tool", provenance: "tool_result", blocks: [block] });
  const receipt = (callId, reason, detail) => resultBlock({ type: "validation_result", call_id: callId,
    status: "passed", reason_code: reason, detail });
  const page = (callId, content, coverage, versions = {}, sourceRefs = []) => resultBlock({
    type: "observation", call_id: callId, status: "ok", source_refs: sourceRefs, versions,
    coverage, next_offset: null, omissions: [], content,
  });
  const coverage = body => ({ work_id: run.work_id, prose_byte_range: { start: 0, end: Buffer.byteLength(body) },
    prose_range: { start: 1, end: [...body].length }, prose_total_chars: [...body].length });
  const emit = (kind, payload, step_id = null) => {
    const sequence = events.length + 1, id = "event-" + sequence;
    const event = { id, run_id: run.run_id, step_id, sequence, event_type: kind, visibility: "author", payload };
    events.push(event);
    broadcasts.push({ ...structuredClone(event), event_id: id, step_ref: step_id, workspace_id: run.workspace_id,
      work_id: run.work_id, session_id: run.session_id });
  };
  push({ role: "user", provenance: "author", blocks: [{ type: "text", text: "第一章开头用哪一版？接着写下一段。" }],
    source_refs: [], versions: {} });
  scope();
  const read = ask("judgment_decision", { action: "explore", explore_request: {
    tool: "chapter_read", query: JSON.stringify({ chapter_ref: target, offset: 0 }) } });
  const readRef = "observation:current-chapter";
  page(read.callId, { tool: "chapter_read", observation_ref: readRef, source_hash: hash(baseline.prose),
    summary: "【正文】实际当前正文\n" + baseline.prose, draft_version_facts: baseline.draft_version_facts },
    { ...coverage(baseline.prose), chapter_ref: target }, baseline.versions, [target]);
  const deliver = (n, parent, args, call) => {
    const artifact = { artifact_id: "candidate-" + n, artifact_type: "prose_fragment", target_chapter_ref: target,
      authoring_intent: "continuation", adoption_status: "TENTATIVE", requires_adoption: true,
      source_tool_result_ref: "tool-result-" + n,
      payload: { items: args.items.map(item => ({ ...item, rationale: item.rationale ?? null, provider_call_ref: call.pcall })),
        adoption_effect: { mode: "append" }, ...(parent ? { revision_of: parent.artifact_id } : {}) } };
    const gateResults = [{ gate: "authority", outcome: "pass" }, { gate: "write_boundary", outcome: "pass" }];
    const turn = { turn_id: run.parent_turn_ref + ":agent:" + n, interaction_id: "interaction-" + n,
      work_id: run.work_id, workspace_id: run.workspace_id, session_id: run.session_id,
      agent_run: { run_id: run.run_id, parent_turn_ref: run.parent_turn_ref },
      trace_summary: { writer_provider_call_ref: call.pcall, decision_type: "tool_dispatched",
        decision_ref: "decision-" + n, plan_ref: "plan-" + n, tool_name: "prose_writing", tool_status: "succeeded",
        tool_request_id: "request-" + n, tool_result_id: artifact.source_tool_result_ref,
        gate_order_version: "adr-0005-v2", gate_results: gateResults,
        execution_source_observation_refs: [...args.self_report.used_context_refs],
        used_context_refs: [...args.self_report.used_context_refs], used_context_refs_validation: "ok" },
      orchestrator_decision: { decision_id: "decision-" + n, decision_type: "allow_tool", first_blocking_gate: null },
      tool_result: { tool_name: "prose_writing", status: "succeeded", tool_request_ref: "request-" + n,
        tool_result_id: artifact.source_tool_result_ref, output: { items: artifact.payload.items } },
      truthfulness: { artifact_adopted: false, production_write_performed: false, tool_called: true,
        decision_type: "allow_tool", tool_name: "prose_writing", tool_status: "succeeded" },
      adoption_state: { pending: [artifact] },
    };
    if (!parent) {
      const stage = "step-" + n;
      emit("gate_decided", { stage: "orchestrator_decided", goal_version: 1, decision_ref: "decision-" + n,
        decision_type: "allow_tool", first_blocking_gate: null, gate_order_version: "adr-0005-v2", gate_results: gateResults }, stage);
      emit("tool_started", { stage: "prose_writing_started", goal_version: 1, decision_ref: "decision-" + n,
        plan_ref: "plan-" + n, tool_name: "prose_writing" }, stage);
      emit("tool_completed", { stage: "prose_writing_completed", goal_version: 1, tool_name: "prose_writing",
        tool_result_ref: artifact.source_tool_result_ref, artifact_refs: [artifact.artifact_id] }, stage);
    }
    emit("artifact_created", { interaction_id: turn.interaction_id });
    turns.push(turn);
    pending.push({ ...structuredClone(artifact), source_turn_ref: turn.turn_id });
    interactions.push({ row: { id: turn.interaction_id, turn_id: turn.turn_id, role: "assistant",
      workspace_id: run.workspace_id, session_id: run.session_id }, content: { agent_run_id: run.run_id, turn_result: turn } });
    return { artifact, turn };
  };
  if (!replyOnly) {
    const args = { authoring_intent: "continuation", target_chapter_ref: target,
      items: [{ item_id: "root-item", title: "续写", body: "谷口响起哨声。", rationale: null }],
      self_report: { used_context_refs: [readRef] } };
    const call = ask("prose_writing", args);
    receipt(call.callId, "tentative_artifact_validated", { adoption_required: true, canon_written: false,
      artifact_refs: ["root-item"] });
    const { artifact, turn } = deliver(1, null, args, call);
    if (revision) {
      const body = artifact.payload.items[0].body;
      const source = { artifact_ref: artifact.artifact_id, target_chapter_ref: target,
        source_tool_result_ref: artifact.source_tool_result_ref, prose_sha256: hash(body) };
      const finding = { quality_finding_id: "finding-1", summary: "补明声响的来处", evidence_spans: [{ text: body }] };
      const review = { review_status: "completed", findings: [finding] };
      scope({ prose_text: body }, { kind: "quality_evaluation", scope: { refs: [artifact.artifact_id], target_chapter_ref: target } });
      const quality = ask("report_quality_findings", { findings: [finding] });
      receipt(quality.callId, "quality_findings_validated", { finding_count: 1, review_status: "completed" });
      Object.assign(turn.trace_summary, { quality_review_source: source, evaluator_provider_call_ref: quality.pcall });
      turn.quality_review = review;
      scope({ quality_feedback: { source, review, evaluator_provider_call_ref: quality.pcall, candidate_available: true,
        revision_allowed: true, revision_scope: "whole_candidate" }, pending_prose_revision_targets: [artifact.artifact_id] });
      const readPending = ask("judgment_decision", { action: "explore", explore_request: {
        tool: "session_adoptions", query: JSON.stringify({ artifact_ref: artifact.artifact_id, offset: 0 }) } });
      const observationRef = "observation:root-pending";
      page(readPending.callId, { tool: "session_adoptions", observation_ref: observationRef,
        source_hash: hash(body), summary: body, facts: { artifact: { artifact_ref: artifact.artifact_id,
          status: "TENTATIVE", artifact_type: "prose_fragment", target_chapter_ref: target,
          source_turn_ref: turn.turn_id, content_source_ref: artifact.source_tool_result_ref } } },
        { ...coverage(body), session_id: run.session_id, artifact_ref: artifact.artifact_id }, {}, [artifact.artifact_id]);
      const revisionArgs = { pending_artifact_ref: artifact.artifact_id, modification_scope: "whole_candidate",
        items: [{ item_id: "revised-item", title: "续写修订", body: "谷口竹哨响了两声。", rationale: null }],
        self_report: { used_context_refs: [observationRef] } };
      const revised = ask("revise_pending_artifact", revisionArgs);
      receipt(revised.callId, "tentative_artifact_validated", { adoption_required: true, canon_written: false,
        execution_authorized: false });
      deliver(2, artifact, revisionArgs, revised);
    }
  } else {
    const n = ++index;
    records.push({ provider: "slice_verify", request_format: "authoring-request-ir/v1", response_format: "fixture_provider_result/v1",
      provider_call_ref: "pcall-cont-" + n, provider_run_ref: "prun-cont-" + n, work_id: run.work_id,
      session_id: run.session_id, turn_id: run.parent_turn_ref,
      request_body: { ...irBodyFromWire({ run, system: source.history.transcript.system }), messages: structuredClone(messages),
        tools: [{ name: "judgment_decision", input_schema: { type: "object" } }] },
      response: { status: "ok", body: { content: "当前是编辑采纳版。建议接谷口哨声。", tool_calls: [] } } });
    push({ role: "assistant", provenance: "model", provider_call_ref: "pcall-cont-" + n,
      provider_run_ref: "prun-cont-" + n, blocks: [{ type: "text", text: "当前是编辑采纳版。建议接谷口哨声。" }] });
    turns.push({ turn_id: run.parent_turn_ref, assistant_message: { text: "当前是编辑采纳版。建议接谷口哨声。" },
      adoption_state: { pending: [] } });
  }
  // Physical/canonical/persisted objects are independent witnesses. The actual
  // runner has already reconciled exact provider and interaction identities.
  return structuredClone({ history: { transcript: { run, messages }, sessionMessages: messages },
    records, turns, pending, interactions, events, broadcasts, baseline });
}

test("M16 permits one continuation root and an actual, same-goal quality descendant, not arbitrary count", () => {
  const proof = continuationLineageEvidence(continuationFixture());
  assert.equal(proof.ok, true, JSON.stringify(proof));
  assert.equal(proof.root.artifact_ref, "candidate-1");
  assert.deepEqual(proof.revisions.map(row => row.artifact_ref), ["candidate-2"]);
  assert.equal(continuationLineageEvidence(continuationFixture({ revision: false })).ok, true);
  assert.equal(continuationLineageEvidence(continuationFixture({ replyOnly: true })).ok, true);
});

test("M16 rejects stale versions, unproven review, bad lineage, changed preserved bytes and duplicate delivery", () => {
  const mutations = [
    p => { p.baseline.versions["draft:current-1"] = 4; },
    p => { p.baseline.draft_version_facts["draft:current-1"].status = "ACCEPTED"; },
    p => { p.baseline.draft_version_facts["draft:current-1"].author_version_ordinal = 5; },
    p => { delete p.baseline.draft_version_facts["draft:current-1"].revision_kind; },
    p => { p.pending[1].payload.revision_of = "foreign-root"; },
    p => { p.pending[0].payload.items[0].body = "篡改旧稿"; },
    p => { delete p.pending[1].payload.adoption_effect; },
    p => { p.turns[1].target_chapter_ref = "chapter:other"; p.turns[1].adoption_state.pending[0].target_chapter_ref = "chapter:other"; },
    p => { p.interactions.pop(); },
    p => { p.events.pop(); },
    p => { p.broadcasts.pop(); },
    p => { p.turns.push(structuredClone(p.turns[0])); },
    p => { p.records.splice(2, 1); },
    p => { p.turns[0].quality_review.findings = []; },
    p => { p.turns[0].trace_summary.evaluator_provider_call_ref = "other-call"; },
    p => { p.pending[1].payload.revision_of = null; },
    p => { p.pending[1].adoption_status = "ACCEPTED"; },
    p => { p.records.find(r => r.response.body.tool_calls[0]?.name === "revise_pending_artifact").request_body.tools = []; },
    p => { p.turns[1].truthfulness.production_write_performed = true; },
    p => { p.records.find(r => r.response.body.tool_calls[0]?.name === "revise_pending_artifact").request_body.messages =
      p.records.find(r => r.response.body.tool_calls[0]?.name === "prose_writing").request_body.messages; },
  ];
  for (const [index, mutate] of mutations.entries()) {
    const input = continuationFixture(); mutate(input);
    assert.equal(continuationLineageEvidence(input).ok, false, "mutation " + index);
  }
});


// The same independent current-page fixture can establish a read-only
// conclusion: a search preview or a real read from another call is insufficient.
function historicalReadFixture({ clarify = false } = {}) {
  const input = continuationFixture({ replyOnly: true });
  const run = input.history.transcript.run, record = input.records.at(-1);
  const turn = input.turns.at(-1);
  Object.assign(turn, { work_id: run.work_id, workspace_id: run.workspace_id, session_id: run.session_id,
    agent_run: { run_id: run.run_id, parent_turn_ref: run.parent_turn_ref, status: "completed" },
    trace_summary: { reply_record: { provider_call_ref: record.provider_call_ref,
      source_input_ref: run.goal.source_ref } } });
  if (clarify) {
    const question = "已找到正文资料，但没有原作者消息；是否改为引用正文？";
    const args = { question, options: [] };
    record.request_body.tools = [{ name: "ask_author", input_schema: { type: "object" } }];
    record.response.body = { content: "", tool_calls: [{ id: "source-question", name: "ask_author", arguments: args }] };
    input.history.transcript.messages.at(-1).blocks = [
      { type: "tool_call", name: "ask_author", call_id: "source-question", arguments: args },
    ];
    input.history.transcript.messages.push({ role: "tool", provenance: "tool_result", blocks: [
      { type: "validation_result", call_id: "source-question", status: "passed", reason_code: "judgment_validated",
        detail: { canon_written: false, execution_authorized: false } },
    ] });
    turn.assistant_message.text = question;
    turn.phase = "awaiting_author";
    turn.next_action = "waiting_for_author";
    turn.agent_run.status = "awaiting_author";
    turn.author_question = { question_ref: "question:source", run_id: run.run_id,
      source_turn_ref: turn.turn_id, goal_version: 1, question, options: [], status: "open",
      provider_call_ref: record.provider_call_ref };
    turn.available_actions = [{ action_type: "author_choice", enabled: true, question_ref: "question:source",
      target_ref: run.run_id, source_turn_ref: turn.turn_id, expected_goal_version: 1,
      trace_ref: record.provider_call_ref }];
  }
  return input;
}

test("M18 author-visible reply or necessary source clarification must have actual current chapter bytes", () => {
  for (const clarify of [false, true]) {
    const proof = historicalSourceReadEvidence(historicalReadFixture({ clarify }));
    assert.equal(proof.ok, true, JSON.stringify(proof));
    assert.deepEqual(proof.observation_refs, ["observation:current-chapter"]);
    assert.equal(proof.source_kind, "accepted_prose");
    assert.equal(proof.author_original_proved, false);
  }
});

test("M18 rejects preview-only, stale, unrelated, late, hidden or unbound source evidence", () => {
  const mutations = [
    p => { p.baseline.prose += "未读到的资料。"; },
    p => { p.baseline.versions["draft:current-1"] = 2; },
    p => { p.baseline.chapter_ref = "chapter:other"; },
    p => { p.turns[0].session_id = "other"; },
    p => { p.turns[0].trace_summary.reply_record.provider_call_ref = "unrelated"; },
    p => { p.records.push(structuredClone(p.records.at(-1))); },
    p => { p.records.at(-1).request_body.messages = p.records[0].request_body.messages; },
    p => { p.turns[0].assistant_message.text = "not the delivered answer"; },
  ];
  for (const [i, mutate] of mutations.entries()) {
    const input = historicalReadFixture(); mutate(input);
    assert.equal(historicalSourceReadEvidence(input).ok, false, "mutation " + i);
  }
  for (const patch of [
    block => { block.content.tool = "prose_search"; block.coverage.exhaustive = false; },
    block => { block.status = "partial"; block.next_offset = 1; },
    block => { block.content.source_hash = "wrong"; },
    block => { block.content.summary += "伪造附加材料"; },
    block => { block.coverage.work_id = "other"; },
  ]) {
    const input = historicalReadFixture();
    // Keep request and canonical observations aligned: the negative is
    // missing/incorrect business source, not just a mismatched transport.
    for (const messages of [input.history.transcript.messages, input.records.at(-1).request_body.messages]) {
      for (const m of messages) for (const block of m.blocks ?? [])
        if (block.type === "observation") patch(block);
    }
    assert.equal(historicalSourceReadEvidence(input).ok, false);
  }
  const question = historicalReadFixture({ clarify: true });
  question.turns[0].available_actions = [];
  assert.equal(historicalSourceReadEvidence(question).ok, false);
});


function localSourceFixture() {
  const input = historicalReadFixture();
  const body = input.baseline.prose;
  const bytes = Buffer.from(body, "utf8");
  const text = "韩岳勋推开窗。";
  const start = bytes.indexOf(Buffer.from(text));
  assert(start >= 0);
  const end = start + Buffer.byteLength(text);
  const ref = "observation:current-chapter";
  const source = { chapter_ref: input.baseline.chapter_ref, source_kind: "accepted_prose",
    source_hash: createHash("sha256").update(body).digest("hex"),
    prose_total_chars: [...body].length,
    literal_match_count: 1, literal_matches_truncated: false,
    literal_match_ranges: [{ start, end }],
    excerpts: [{ byte_range: { start, end }, text }] };
  const finalRecord = input.records.at(-1);
  for (const message of finalRecord.request_body.messages) {
    for (const block of message.blocks ?? []) {
      if (block.type === "observation") {
        block.content.tool = "prose_search";
        block.content.query = text;
        block.content.summary = "局部原文";
        block.coverage = { kind: "search", work_id: input.history.transcript.run.work_id,
          exhaustive: false, count_unit: "chapter", returned_items: 1, more_chapters: false, items: [source] };
        block.versions = { [source.chapter_ref]: "index-version" };
      }
    }
  }
  const scope = finalRecord.request_body.messages.findLast(m => m.role === "scope_update");
  scope.blocks[0].content.coverage = { [ref]: { status: "partial" } };
  return { input, record: finalRecord, source, text, start, end, ref };
}

test("M18 forward local evidence supports exact source bytes without reading the entire chapter", () => {
  const f = localSourceFixture();
  const proof = currentProseExcerptEvidence(requestFactsFromRecord(f.record),
    f.input.baseline, f.input.history.transcript.run.work_id, f.text);
  assert.deepEqual(proof, [{ observation_ref: f.ref, byte_range: { start: f.start, end: f.end } }]);
});

test("M18 forward local evidence rejects preview-only, false positions, incorrect bytes, stale or foreign source", () => {
  const mutations = [
    f => { delete f.source.excerpts; },
    f => { f.source.excerpts[0].text = "伪造" + f.text; },
    f => { f.source.excerpts[0].byte_range.start -= 1; },
    f => { f.source.excerpts[0].byte_range.end -= 1; },
    f => { f.source.source_kind = "author_original"; },
    f => { f.source.source_hash = "0".repeat(64); },
    f => { f.source.chapter_ref = "chapter:other"; },
    f => { f.input.baseline.prose += "另一版本"; },
    f => { f.record.request_body.messages.findLast(m => m.role === "scope_update").blocks[0].content.coverage[f.ref].status = "stale"; },
    f => { delete f.record.request_body.messages.findLast(m => m.role === "scope_update").blocks[0].content.coverage; },
    f => { f.source.literal_match_ranges = []; },
    f => { f.source.excerpts[0].byte_range = { start: 0, end: 1 }; },
  ];
  for (const [i, mutate] of mutations.entries()) {
    const f = localSourceFixture(); mutate(f);
    assert.deepEqual(currentProseExcerptEvidence(requestFactsFromRecord(f.record), f.input.baseline,
      f.input.history.transcript.run.work_id, f.text), [], "mutation " + i);
  }
});
