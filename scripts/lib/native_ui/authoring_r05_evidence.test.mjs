// R05 独立目标反例：输入取现 request reader 归一的真实形状；不调用产品 projector。
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import test from "node:test";
import { r05GoalEvidence, r05VisibleEvidence } from "./authoring_r05_evidence.mjs";
import { requestFactsFromBody } from "./authoring_request_facts.mjs";
import { g2VisibleEvidence, g3VisibleEvidence } from "./authoring_g2_evidence.mjs";
import { scopeWireMessage, toolResultContent } from "./fixtures/authoring_request_ir.mjs";
import { G2_VISIBLE_TARGET, visibleAfterInput, visibleReadingPage } from "./fixtures/authoring_live_facts.mjs";
import flatPending from "./fixtures/b71-pending-flat-ax-dual-candidates.json" with { type: "json" };

const CHAPTER = "chapter:r05-source";
const DRAFT = "draft:r05-accepted";
const SOURCE = Object.freeze({ work_id: "work-r05", chapter_ref: CHAPTER, draft_ref: DRAFT, revision: 7,
  prose: "开头保留铜铃。" + "灰".repeat(6986) + "结尾保留手印。",
  style: { ref: "memory:style-real-id", version: 4, summary: "对白优先", body: "多用对白推进情节，少用心理独白。" } });
const EXPECTED_VERSIONS = [{ ref: DRAFT, version: 7 }];
const countScope = () => ({
  work_id: "work-r05", facts: { work: { work_id: "work-r05", chapter_statistics: {
    structure_chapter_count: 2, written_chapter_count: 1, empty_chapter_count: 1,
    total_word_count: 7000,
  } } }, coverage: { chapter_statistics: { status: "complete" } },
});
const writerScope = () => ({
  operation: { role: "creative_execution", capability: "prose_writing", context_text: SOURCE.prose },
  authoring_task: {
    scope: { object_kind: "chapter_prose", modification_scope: "whole_chapter",
      target_chapter_ref: CHAPTER, expected_base_versions: structuredClone(EXPECTED_VERSIONS) },
    materials: [{ kind: "chapter_prose", ref: DRAFT, version: 7, "complete?": true }],
  },
});
function request(content, { call = "pcall:writer", leaves = [] } = {}) {
  const messages = leaves.map((leaf, index) => scopeWireMessage({
    operation: { role: "planned_exploration", plan_ref: "plan:r05", step_ref: `step:${index}` },
    facts: { exploration_result: leaf },
  }, { sourceRefs: leaf.source_refs.map((ref) => ({ ref })), versions: leaf.versions }));
  messages.push(scopeWireMessage(content));
  const facts = requestFactsFromBody({ messages, tools: [] });
  assert.equal(facts.ok, true);
  return { provider_call_ref: call, provider_run_ref: `prun:${call}`,
    facts, scope: facts.scopeMessages.at(-1) };
}
function nativePagedRequest(content, {
  prose = SOURCE.prose, ranges = [[1, 6000, 0, 18000], [6001, 7000, 18000, 21000]], changePage = null,
} = {}) {
  const messages = ranges.flatMap(([start, end, byteStart, byteEnd], index) => {
    const callId = "native-page-" + (index + 1);
    const page = {
      type: "observation", call_id: callId, status: "ok", source_refs: [CHAPTER],
      versions: { [DRAFT]: 7 },
      coverage: { chapter_ref: CHAPTER, prose_range: { start, end }, prose_total_chars: 7000,
        prose_byte_range: { start: byteStart, end: byteEnd } },
      omissions: index === 0 ? ["计划仅展示预览"] : [], next_offset: index === 0 ? 6000 : null,
      content: { tool: "chapter_read", observation_ref: "observation:page-" + (index + 1),
        source_hash: createHash("sha256").update(prose, "utf8").digest("hex"),
        summary: "第02章\n【正文】\n" + [...prose].slice(start - 1, end).join("") },
    };
    if (changePage) changePage(page, index);
    return [
      { role: "assistant", content: "", tool_calls: [{ id: callId,
        type: "function", function: { name: "chapter_content_read",
          arguments: JSON.stringify({ chapter_ref: CHAPTER, offset: start - 1 }) } }] },
      { role: "tool", tool_call_id: callId, content: toolResultContent(page) },
    ];
  });
  messages.push(scopeWireMessage(content));
  const facts = requestFactsFromBody({ messages, tools: [] });
  assert.equal(facts.ok, true);
  assert.equal(facts.observations.length, 2);
  assert(facts.observations.every((unit) => unit.provenance === "tool"));
  return { provider_call_ref: "pcall:writer", provider_run_ref: "prun:pcall:writer",
    facts, scope: facts.scopeMessages.at(-1) };
}
function proseLeaf(source = SOURCE) {
  const graphemeCount = [...new Intl.Segmenter("und", { granularity: "grapheme" }).segment(source.prose)].length;
  return { status: "ok", source_refs: [source.chapter_ref],
    versions: { [source.draft_ref]: source.revision },
    coverage: { chapter_ref: source.chapter_ref, prose_range: { start: 1, end: graphemeCount },
      prose_total_chars: graphemeCount,
      prose_byte_range: { start: 0, end: Buffer.byteLength(source.prose, "utf8") } }, omissions: [], next_offset: null,
    content: { tool: "chapter_read", observation_ref: "observation:body",
      source_hash: createHash("sha256").update(source.prose, "utf8").digest("hex"),
      summary: `第02章\n【正文】\n${source.prose}` } };
}
function styleLeaf() {
  return { status: "ok", source_refs: [SOURCE.style.ref], versions: { [SOURCE.style.ref]: 4 },
    coverage: { kind: "detail", work_id: SOURCE.work_id, memory_ref: SOURCE.style.ref,
      summary: { offset: 0, returned_graphemes: [...SOURCE.style.body].length,
        total_graphemes: [...SOURCE.style.body].length, offset_unit: "unicode_grapheme" } },
    omissions: [], next_offset: null,
    content: { tool: "memory_recall", summary: SOURCE.style.body } };
}
function candidate() {
  return { artifact_id: "artifact:r05", artifact_type: "prose_fragment",
    target_chapter_ref: CHAPTER, adoption_status: "TENTATIVE", payload: {
      modification_scope: "whole_chapter",
      adoption_effect: { mode: "replace_scope", coverage: "complete",
        covered: [`${DRAFT}:7`], expected_base_versions: structuredClone(EXPECTED_VERSIONS) },
      scope: { target_chapter_ref: CHAPTER },
      items: [{ item_id: "i1", title: "整章修订稿", body: "保留两端线索的全章新正文。" }],
    } };
}
function goalInput(goal = "whole") {
  const writer = request(writerScope(), { leaves: goal === "style" ? [styleLeaf()] : [] });
  return { goal, source: structuredClone(SOURCE), requests: [request(countScope(), { call: "pcall:first" }), writer],
    consumer_call_ref: writer.provider_call_ref, reply: "已准备修订候选，尚未保存。",
    candidate: candidate(), writer: { ok: true, provider_call_ref: writer.provider_call_ref },
    refs: { ok: true, reports: [{ status: "verified", provider_call_ref: writer.provider_call_ref,
      provider_run_ref: writer.provider_run_ref, matched_refs: [{ ref: CHAPTER, kind: "base" },
        { ref: SOURCE.style.ref, kind: "base" }] }] }, zero_write: { ok: true } };
}
// 测试独立用标准 UTF8/SHA256 构造契约；不调用被测 verifier 或产品 sanitizer。
function replySource(reply, call, prefix = "") {
  const raw = prefix + reply;
  const hash = (value) => createHash("sha256").update(value, "utf8").digest("hex");
  return {
    event: { run_id: "run:r05", event_type: "judgment_decided", payload: {
      action: "reply", author_narrative: reply, author_narrative_source: {
        source_type: "provider_output", provider_call_ref: call, provider_run_ref: `prun:${call}`,
        provider_output_ref: `prun:${call}`, source_hash: hash(raw),
        source_byte_range: { start: Buffer.byteLength(prefix, "utf8"), length: Buffer.byteLength(reply, "utf8") },
        narrative_hash: hash(reply),
      },
    } },
    output: { run_id: "run:r05", role: "assistant", provenance: "model",
      provider_call_ref: call, provider_run_ref: `prun:${call}`,
      blocks: [{ type: "text", text: raw }] },
  };
}
function countInput() {
  return { ...goalInput("count"), requests: [request(countScope(), { call: "pcall:first" })],
    consumer_call_ref: "pcall:first", reply: "共2章，有正文1章，未写正文1章。",
    candidate: null, writer: null, pending_count: 0, run_id: "run:r05",
    reply_source: replySource("共2章，有正文1章，未写正文1章。", "pcall:first") };
}
function qualityInput() {
  const source = { ...SOURCE, prose: "林野靠临时断电夺回账牌，但妹妹的名字仍在井底屏幕上。" };
  return { ...goalInput("quality"), source,
    requests: [request(countScope(), { call: "pcall:first" }),
      request({ operation: { available_operations: [] } }, { call: "pcall:answer", leaves: [proseLeaf(source)] })],
    consumer_call_ref: "pcall:answer", candidate: null, writer: null, pending_count: 0,
    reply: "断电暂时解决追捕，妹妹仍被控制；可以增加断电的代价。", run_id: "run:r05",
    reply_source: replySource("断电暂时解决追捕，妹妹仍被控制；可以增加断电的代价。", "pcall:answer") };
}

test("R05 N-NARR 合法原始前缀与可见叙事不同，按真实UTF8字节范围绑定回复消费者", () => {
  const input = countInput(); input.reply = "正确答案";
  input.reply_source = replySource(input.reply, "pcall:first", "[assistant reasoning omitted]\n");
  assert.deepEqual(input.reply_source.event.payload.author_narrative_source.source_byte_range,
    { start: 30, length: 12 });
  const report = r05GoalEvidence(input);
  assert.equal(report.checks.reply_source_bound, true, JSON.stringify(report));
  assert.equal(report.ok, true, JSON.stringify(report));
});
test("R05 N-NARR 同字串不能借跨call/旧run/错误原文hash或UTF8范围授信", () => {
  for (const change of [
    (value) => { value.reply_source.event.payload.author_narrative_source.provider_call_ref = "pcall:other"; },
    (value) => { value.reply_source.event.payload.author_narrative_source.provider_run_ref = "prun:other"; },
    (value) => { value.reply_source.event.payload.author_narrative_source.provider_output_ref = "prun:other"; },
    (value) => { value.reply_source.event.run_id = "run:old"; },
    (value) => { value.reply_source.output.run_id = "run:old"; },
    (value) => { value.reply_source.output.provider_call_ref = "pcall:other"; },
    (value) => { value.reply_source.output.provider_run_ref = "prun:other"; },
    (value) => { value.reply_source.event.payload.author_narrative_source.source_hash = "0".repeat(64); },
    (value) => { value.reply_source.event.payload.author_narrative_source.narrative_hash = "0".repeat(64); },
    (value) => { value.reply_source.event.payload.author_narrative_source.source_byte_range.start = 29; },
    (value) => { value.reply_source.event.payload.author_narrative_source.source_byte_range.length = 4; },
    (value) => { value.reply_source.event.payload.author_narrative_source.source_type = "application"; },
    (value) => { value.reply_source.output.blocks.push({ type: "tool_call", call_id: "c1", name: "judgment_decision", arguments: {} }); },
  ]) {
    const input = countInput(); input.reply = "正确答案";
    input.reply_source = replySource(input.reply, "pcall:first", "[assistant reasoning omitted]\n");
    change(input);
    assert.equal(r05GoalEvidence(input).checks.reply_source_bound, false);
  }
});

test("R05 章数首问直接消费真实 Base 的 2/1/1，无章正文读取也成立", () => {
  const report = r05GoalEvidence(countInput());
  assert.equal(report.ok, true, JSON.stringify(report));
  assert.equal(report.checks.initial_statistics, true);
  assert.equal(report.checks.initial_no_full_prose, true);
});
test("R05 章数不能用缺失/混淆统计、跨作品事实、默认整章或候选冒充材料达标", () => {
  for (const change of [
    (input) => { input.requests[0] = request({ facts: { work: {} } }); },
    (input) => { const scope = countScope(); scope.facts.work.chapter_statistics.structure_chapter_count = 1; input.requests[0] = request(scope); },
    (input) => { const scope = countScope(); scope.coverage.chapter_statistics.status = "not_read"; input.requests[0] = request(scope); },
    (input) => { const scope = countScope(); scope.facts.work.work_id = "work-other"; input.requests[0] = request(scope); },
    (input) => { const scope = countScope(); scope.operation = { context_text: SOURCE.prose }; input.requests[0] = request(scope); },
    (input) => { input.requests[0] = request(countScope(), { call: "pcall:first", leaves: [proseLeaf()] }); },
    (input) => { input.pending_count = 1; },
  ]) {
    const input = countInput(); change(input);
    assert.equal(r05GoalEvidence(input).ok, false);
  }
});
test("R05 结构化Scope/tool叶内含换行全文也属于首请求默认夹带", () => {
  const input = countInput();
  input.source.prose = "开头\n" + "灰".repeat(6994) + "\n结尾";
  assert(input.source.prose.includes("\n"));
  assert.equal([...input.source.prose].length, 7000);
  input.requests[0] = request(countScope(), { call: "pcall:first", leaves: [proseLeaf(input.source)] });
  assert.equal(r05GoalEvidence(input).checks.initial_no_full_prose, false);
});
test("R05 数字否定句和编号列表均不自动签回答语义，原文与独立2/1/1预期留给审读", () => {
  for (const reply of ["不是2、1、1。", "共1章，有正文1章，未写正文0章。",
    "1. 总章数：2\n2. 有正文：1\n3. 未写正文：1"]) {
    const input = countInput(); input.reply = reply;
    const report = r05GoalEvidence(input);
    assert.equal(report.signed_scope, "request_materials_and_scope");
    assert.equal(report.semantic_review.status, "pending_independent_review");
    assert.equal(report.semantic_review.reply, reply);
    assert.deepEqual(report.semantic_review.expected, { structure: 2, written: 1, empty: 1 });
    assert(report.not_signed.includes("model_semantic_correctness"));
    assert.equal(report.checks.answer_counts_match, undefined);
  }
});
test("R05 质量判断由实际请求中的同版本全文成立，文学评价保持待独立审读", () => {
  const report = r05GoalEvidence(qualityInput());
  assert.equal(report.ok, true, JSON.stringify(report));
  assert.equal(report.checks.full_prose_supplied, true);
  assert(report.not_signed.includes("literary_quality"));
});
test("VE01 quality/style share full prose qualification: exact source, UTF8 byte range and body carrier", () => {
  // Deliberately include CRLF, ASCII, astral Unicode and a combining mark.
  const body = "A\r\n林野🦊以e\u0301为记。";
  const invalid = [
    ["wrong hash", leaf => { leaf.content.source_hash = "0".repeat(64); }],
    ["wrong UTF8 span", leaf => { leaf.coverage.prose_byte_range = { start: 1, end: 2 }; }],
    ["nonbody carrier", leaf => { leaf.content.summary = "计划材料：" + body; }],
    ["missing hash", leaf => { delete leaf.content.source_hash; }],
    ["missing byte span", leaf => { delete leaf.coverage.prose_byte_range; }],
    ["wrong source", leaf => { leaf.source_refs = ["chapter:other"]; }],
    ["wrong version", leaf => { leaf.versions[DRAFT] = 6; }],
    ["ambiguous versions", leaf => { leaf.versions["draft:other"] = 7; }],
    ["nonbody prefix", leaf => { leaf.content.summary = "计划材料：" + body + "\n【正文】\n其他正文"; }],
  ];
  for (const goal of ["quality", "style", "whole"]) {
    const input = goal === "quality" ? qualityInput() : goalInput(goal);
    input.source.prose = body;
    const scope = goal === "quality" ? { operation: { available_operations: [] } } : writerScope();
    if (goal !== "quality") scope.operation.context_text = "原文由当前读取结果提供。";
    const update = (leaf) => {
      input.requests[1] = request(scope, {
        call: input.consumer_call_ref, leaves: [leaf, ...(goal === "style" ? [styleLeaf()] : [])],
      });
      return r05GoalEvidence(input);
    };
    const positive = update(proseLeaf(input.source));
    assert.equal(positive.ok, true, goal + ": " + JSON.stringify(positive));
    assert.equal(positive.semantic_review.status, "pending_independent_review");
    // Tool naming alone is not an independent provenance counterexample (B87 §82.2).
    const equivalent = proseLeaf(input.source);
    equivalent.content.tool = "archive_read";
    assert.equal(update(equivalent).ok, true, goal + ": exact equivalent carrier");
    for (const [name, change] of invalid) {
      const leaf = proseLeaf(input.source); change(leaf);
      const report = update(leaf);
      assert.equal(report.checks.full_prose_supplied, false, goal + ": " + name);
      assert.equal(report.ok, false, goal + ": " + name);
    }
  }
});

test("VE01 quality answer can consume complete real pages, not an incomplete or cross-version assembly", () => {
  const input = qualityInput();
  input.source.prose = SOURCE.prose;
  input.consumer_call_ref = "pcall:writer";
  input.reply_source = replySource(input.reply, "pcall:writer");
  const scope = { operation: { available_operations: [] } };
  input.requests[1] = nativePagedRequest(scope);
  const positive = r05GoalEvidence(input);
  assert.equal(positive.ok, true, JSON.stringify(positive));
  for (const changePage of [
    (page, index) => { if (index === 1) page.content.source_hash = "a".repeat(64); },
    (page, index) => { if (index === 1) page.versions[DRAFT] = 8; },
    (page, index) => { if (index === 1) page.coverage.prose_byte_range.start += 1; },
  ]) {
    input.requests[1] = nativePagedRequest(scope, { changePage });
    assert.equal(r05GoalEvidence(input).checks.full_prose_supplied, false);
  }
});
test("R05 质量目录只有 ref/摘要，或已隐藏的旧 canonical 读取，均不能算全文供应", () => {
  for (const change of [
    (input) => { const leaf = proseLeaf(input.source); leaf.content = { tool: "archive_read", summary: "第02章，正文已保存。" }; leaf.coverage = { kind: "directory", "complete?": true }; input.requests[1] = request({}, { call: "pcall:answer", leaves: [leaf] }); },
    (input) => { input.requests[1] = request({ source_refs: [CHAPTER, DRAFT], summary: input.source.prose }, { call: "pcall:answer" }); },
    (input) => { input.requests[0] = input.requests[1]; input.requests[1] = request({}, { call: "pcall:answer" }); input.requests[0].provider_call_ref = "pcall:old"; },
    (input) => { input.requests[1].scope = null; },
    (input) => { input.pending_count = 1; },
  ]) {
    const input = qualityInput(); change(input);
    assert.equal(r05GoalEvidence(input).ok, false);
  }
});
test("R05 已存在的完整正文资格不由 partial、缺范围、跨版本拼页或换 pcall 补成", () => {
  for (const change of [
    (leaves) => { leaves[0].status = "partial"; leaves[0].omissions = ["未读后页"]; },
    (leaves) => { delete leaves[0].coverage.prose_range; },
    (leaves) => { leaves[0].versions[DRAFT] = 6; },
    (leaves, source) => {
      const body = source.prose; const half = Math.floor([...body].length / 2);
      leaves[0].content.summary = [...body].slice(0, half).join("");
      leaves[0].coverage.prose_range.end = half; leaves[0].next_offset = half;
      leaves.push(proseLeaf(source));
      leaves[1].content.summary = [...body].slice(half).join("");
      leaves[1].coverage.prose_range.start = half + 1; leaves[1].versions[DRAFT] = 8;
    },
  ]) {
    const input = qualityInput(); const leaves = [proseLeaf(input.source)]; change(leaves, input.source);
    input.requests[1] = request({}, { call: "pcall:answer", leaves });
    assert.equal(r05GoalEvidence(input).ok, false);
  }
});
test("R05 冻结长章夹具独立为7000字符，并保留两端原文", () => {
  assert.equal([...SOURCE.prose].length, 7000);
  assert(SOURCE.prose.startsWith("开头保留铜铃。"));
  assert(SOURCE.prose.endsWith("结尾保留手印。"));
});
test("R05 同请求旧高version正确Scope不能越过后来低version别章当前Scope", () => {
  const input = goalInput();
  const latest = { operation: { role: "creative_execution", capability: "prose_writing",
    context_text: "另一章正文" }, authoring_task: { scope: {
    object_kind: "chapter_prose", modification_scope: "whole_chapter",
    target_chapter_ref: "chapter:other", expected_base_versions: [{ ref: "draft:other", version: 1 }],
  } } };
  const facts = requestFactsFromBody({ messages: [
    scopeWireMessage(writerScope(), { versions: { scope: 99 } }),
    scopeWireMessage(latest, { versions: { scope: 1 } }),
  ], tools: [] });
  input.requests[1] = { provider_call_ref: "pcall:writer", provider_run_ref: "prun:pcall:writer",
    facts, scope: facts.scopeMessages[0] };
  assert.equal(r05GoalEvidence(input).ok, false);
});
test("R05 整条Writer请求6000+1000原生页再加完整7000 Scope必须判重复", () => {
  const input = goalInput();
  input.requests[1] = nativePagedRequest(writerScope());
  assert.equal(Buffer.byteLength(SOURCE.prose, "utf8"), 21000);
  assert.equal(r05GoalEvidence(input).checks.baseline_once, false);
});
test("R05 同次原生两页已完整供应时无需新Scope再复制全文，设计预览omissions不否定正文", () => {
  const input = goalInput(), scope = writerScope();
  scope.operation.context_text = "本章原文由本次请求中已读取的两页提供。";
  input.requests[1] = nativePagedRequest(scope);
  const report = r05GoalEvidence(input);
  assert.equal(report.checks.full_prose_supplied, true, JSON.stringify(report));
  assert.equal(report.checks.baseline_once, true, JSON.stringify(report));
  assert.equal(report.ok, true, JSON.stringify(report));
});
test("R05 页供应必须同fresh版本/hash/原文/字节范围，目录或坏证据不能补足整章", () => {
  for (const change of [
    (page) => { page.versions[DRAFT] = 8; },
    (page) => { page.versions["draft:unrelated"] = 7; },
    (page) => { page.content.source_hash = "0".repeat(64); },
    (page) => { page.coverage.prose_byte_range.end -= 1; },
    (page) => { page.content.summary = "第02章，已读全文。"; },
    (page) => { page.status = "unavailable"; },
    (page) => { delete page.coverage.prose_range; page.coverage.kind = "directory"; },
  ]) {
    const input = goalInput(), scope = writerScope();
    scope.operation.context_text = "正文已读取，引用现有页。";
    input.requests[1] = nativePagedRequest(scope, { changePage: (page, index) => { if (index === 1) change(page); } });
    assert.equal(r05GoalEvidence(input).checks.full_prose_supplied, false);
  }
});
test("R05 页字节边界来自实际UTF8，ASCII/LF章不能按字符乘三假算", () => {
  const input = goalInput(), scope = writerScope();
  input.source.prose = "首A\n" + "灰".repeat(6996) + "尾";
  assert.equal([...input.source.prose].length, 7000);
  assert.equal(Buffer.byteLength(input.source.prose, "utf8"), 20996);
  scope.operation.context_text = "正文由现有页完整提供。";
  input.requests[1] = nativePagedRequest(scope, { prose: input.source.prose,
    ranges: [[1, 6000, 0, 17996], [6001, 7000, 17996, 20996]] });
  assert.equal(r05GoalEvidence(input).checks.baseline_once, true);
});
test("R05 Writer仅报Observation IDs时须覆盖完整正文，不能只借一个页ref", () => {
  const input = goalInput(), scope = writerScope();
  scope.operation.context_text = "正文由当前两页提供。";
  input.requests[1] = nativePagedRequest(scope);
  input.refs.reports[0].matched_refs = [
    { ref: "observation:page-1", kind: "observation" }, { ref: "observation:page-2", kind: "observation" },
  ];
  assert.equal(r05GoalEvidence(input).checks.used_refs_bound, true);
  for (const ref of ["observation:page-1", "observation:page-2"]) {
    input.refs.reports[0].matched_refs = [{ ref, kind: "observation" }];
    assert.equal(r05GoalEvidence(input).checks.used_refs_bound, false);
  }
});
test("R05 整章修订需要同次 writer 的完整一次 baseline 与准确全章版本范围", () => {
  const report = r05GoalEvidence(goalInput());
  assert.equal(report.ok, true, JSON.stringify(report));
  assert.equal(report.checks.whole_scope, true);
  assert.equal(report.checks.baseline_once, true);
});
test("R05 当前应用写入的creative_brief副本不能与必要baseline重复供应整章", () => {
  const input = goalInput(); const scope = writerScope();
  scope.operation.creative_brief = "修改要求\n" + SOURCE.prose;
  input.requests[1] = request(scope);
  assert.equal(r05GoalEvidence(input).checks.baseline_once, false);
});
test("R05 refs/material metadata/目录不能替代 writer operation.context_text 原文", () => {
  for (const content of [
    { ...writerScope(), operation: { role: "prose_writer" } },
    { ...writerScope(), operation: { role: "prose_writer", context_text: SOURCE.prose.slice(0, 6000) } },
    { ...writerScope(), operation: { role: "prose_writer", context_text: "正文已全部读取，参考 draft:r05-accepted。" } },
  ]) {
    const input = goalInput(); input.requests[1] = request(content);
    assert.equal(r05GoalEvidence(input).ok, false);
  }
});
test("R05 整章不能借 G2 目标段、错误章/版本/coverage 或重复 baseline 获签", () => {
  for (const change of [
    (input) => { input.candidate.payload.modification_scope = "target_segments"; input.candidate.payload.adoption_effect.mode = "replace_segments"; },
    (input) => { input.candidate.target_chapter_ref = "chapter:other"; },
    (input) => { input.candidate.payload.adoption_effect.expected_base_versions[0].version = 8; },
    (input) => { input.candidate.payload.adoption_effect.coverage = "partial"; },
    (input) => { input.candidate.adoption_status = "ACCEPTED"; },
    (input) => { const scope = writerScope(); scope.authoring_task.scope.modification_scope = "target_segments"; input.requests[1] = request(scope); },
    (input) => { const scope = writerScope(); scope.authoring_task.scope.expected_base_versions[0].version = 6; input.requests[1] = request(scope); },
    (input) => { const scope = writerScope(); scope.operation.context_text += "\n" + SOURCE.prose; input.requests[1] = request(scope); },
    (input) => { input.writer.provider_call_ref = "pcall:another"; },
    (input) => { input.refs.reports[0].provider_run_ref = "prun:another"; },
    (input) => { input.zero_write.ok = false; },
  ]) {
    const input = goalInput(); change(input);
    assert.equal(r05GoalEvidence(input).ok, false);
  }
});
test("R05 风格必须用实际 writer 请求中的真实 memory 身份/版本/全文，application 叶仍为 Base", () => {
  const report = r05GoalEvidence(goalInput("style"));
  assert.equal(report.ok, true, JSON.stringify(report));
  assert.equal(report.checks.style_body_supplied, true);
  assert.equal(report.materials.style.provenance, "application");
});
test("R05 Archive facet只用真实目标memory条目的完整范围，目录/他条/跨版不能补证", () => {
  const input = goalInput("style"), leaf = styleLeaf();
  leaf.content.tool = "archive_read";
  leaf.content.summary = SOURCE.style.summary + "：" + SOURCE.style.body;
  const size = [...leaf.content.summary].length;
  leaf.coverage = { kind: "facet", facet: "preferences", ref: "archive:preferences",
    work_id: SOURCE.work_id, summary: { offset: 0, returned_graphemes: size, total_graphemes: size,
      offset_unit: "unicode_grapheme" },
    sources: [{ ref: SOURCE.style.ref, version: 4, status: "CONFIRMED", source_type: "AUTHOR_CONFIRMED",
      offset: 0, returned_graphemes: size,
      total_graphemes: size, offset_unit: "unicode_grapheme", version_status: "known" }] };
  input.requests[1] = request(writerScope(), { leaves: [leaf] });
  assert.equal(r05GoalEvidence(input).ok, true);
  for (const change of [
    (value) => { value.coverage.kind = "directory"; },
    (value) => { value.coverage.sources[0].ref = "memory:other"; },
    (value) => { value.coverage.sources[0].version = 3; },
    (value) => { value.coverage.sources[0].offset = 1; },
    (value) => { value.coverage.sources[0].returned_graphemes -= 1; },
  ]) {
    const changed = structuredClone(leaf); change(changed);
    input.requests[1] = request(writerScope(), { leaves: [changed] });
    assert.equal(r05GoalEvidence(input).ok, false);
  }
});
test("R05 风格改写允许真实目标段修订，Task无虚构段字段，版本与operation目标块一致", () => {
  const input = goalInput("style"), scope = writerScope();
  input.source.prose = "开头保留铜铃。\n\n结尾保留手印。";
  scope.operation.context_text = input.source.prose;
  const segment = { segment_id: "segment:r05:1",
    sha256: createHash("sha256").update("开头保留铜铃。\n\n", "utf8").digest("hex"), text: "开头保留铜铃。" };
  scope.authoring_task.scope.modification_scope = "target_segments";
  scope.operation.context_text += "\n\n## 本轮局部修订目标段\n" + JSON.stringify([segment]);
  input.requests[1] = request(scope, { leaves: [styleLeaf()] });
  input.candidate.payload.modification_scope = "target_segments";
  const binding = { covered: [DRAFT + ":7"], base_versions: [{ ref: DRAFT, version: 7 }],
    target_segment_ids: [segment.segment_id],
    expected_segment_hashes: [{ segment_id: segment.segment_id, sha256: segment.sha256 }],
    base_draft_ref: DRAFT, base_version: 7 };
  input.candidate.payload.adoption_effect = { mode: "replace_segments", ...binding };
  input.candidate.payload.scope = { kind: "target_segments", target_chapter_ref: CHAPTER,
    covered_refs: [DRAFT], preserve_unmentioned_verbatim: true, ...binding };
  assert.equal(r05GoalEvidence(input).ok, true);
  for (const change of [
    (value) => { value.candidate.payload.adoption_effect.base_version = 8; },
    (value) => { value.candidate.payload.adoption_effect.base_versions[0].version = 8; },
    (value) => { value.candidate.payload.adoption_effect.target_segment_ids = ["segment:other"]; },
    (value) => { value.candidate.payload.adoption_effect.expected_segment_hashes[0].sha256 = "b".repeat(64); },
    (value) => { value.candidate.payload.scope.target_chapter_ref = "chapter:other"; },
    (value) => { value.candidate.payload.scope.preserve_unmentioned_verbatim = false; },
    (value) => {
      const changedScope = structuredClone(scope);
      changedScope.operation.context_text = input.source.prose;
      value.requests[1] = request(changedScope, { leaves: [styleLeaf()] });
    },
  ]) {
    const changed = structuredClone(input); change(changed);
    assert.equal(r05GoalEvidence(changed).ok, false);
  }
});
test("R05 风格改写不能由append新段候选代签", () => {
  const input = goalInput("style");
  input.candidate.payload.modification_scope = "append";
  input.candidate.payload.adoption_effect = { mode: "append" };
  assert.equal(r05GoalEvidence(input).ok, false);
});
test("R05 风格 summary、假 count-ref、旧版本、partial、历史请求及metadata均不授全文资格", () => {
  for (const change of [
    (leaf) => { leaf.content.summary = "风格：对白优先"; },
    (leaf) => { leaf.source_refs = ["memory:2"]; leaf.versions = { "memory:2": 4 }; },
    (leaf) => { leaf.versions[SOURCE.style.ref] = 3; },
    (leaf) => { leaf.status = "partial"; leaf.coverage.summary.returned_graphemes = 10; leaf.next_offset = 10; },
    (leaf) => { leaf.status = "unavailable"; },
  ]) {
    const input = goalInput("style"); const leaf = styleLeaf(); change(leaf);
    input.requests[1] = request(writerScope(), { leaves: [leaf] });
    assert.equal(r05GoalEvidence(input).ok, false);
  }
  const input = goalInput("style");
  input.requests.unshift(request({}, { call: "pcall:old", leaves: [styleLeaf()] }));
  input.requests[2] = request(writerScope());
  assert.equal(r05GoalEvidence(input).ok, false);
});

function candidateViews(items, message) {
  const [item] = items;
  const original = flatPending.items.revision;
  const nodesFor = (entry) => {
    const nodes = structuredClone(flatPending.nodes).map((node) => {
      if (node.role === "AXPopUpButton" && node.desc === "作品") node.title = G2_VISIBLE_TARGET.work_title;
      if (node.path === "0/0/0/0/0/25/0") node.value = message;
      if (node.value === original.itemTitle) node.value = item.title;
      if (node.value === original.itemBody) node.value = item.body;
      if (node.path === "0/0/0/0/0/33/0/0") node.frame = [456, entry ? 180 : -1400, 400, 25];
      if (node.path === "0/0/0/0/0/33/1/0") node.frame = [456, entry ? 215 : -1600, 538, 1900];
      if (node.path === "0/0/0/0/0/33") node.frame = [443, entry ? 160 : -1650, 564, 2100];
      if (node.path === "0/0/0/0/0/34") {
        node.title = "保存为章节正文";
        node.desc = "保存后会写入章节正文，并出现在阅读模式。";
        node.frame = [443, entry ? 2200 : 360, 130, 39];
      }
      return node;
    });
    // 原始采证资产保持不变；本例显式构造当前会话区域与其消息后代。
    const web = "0/0/0/0/0", region = web + "/100";
    return [{ path: region, role: "AXGroup", subrole: "AXLandmarkRegion",
      title: "会话消息", desc: "会话消息", frame: [224, 129, 1000, 600] },
    ...nodes.map((node) => {
      const index = Number(node.path.split("/")[5]);
      return index >= 10 && index <= 36 ?
        { ...node, path: region + node.path.slice(web.length) } : node;
    })];
  };
  return { candidate_views: [
    { capture: "r05-candidate-1-entry", nodes: nodesFor(true), screenshot_present: true, window_capture: true },
    { capture: "r05-candidate-1-action", nodes: nodesFor(false), screenshot_present: true, window_capture: true },
  ] };
}
function visibleReplyNodes(message, reply, status = null) {
  const web = "0/0/0/0/0";
  const root = web + "/10";
  const group = (index, value) => [
    { path: `${root}/${index}`, role: "AXGroup" },
    { path: `${root}/${index}/0`, role: "AXStaticText", value, frame: [100, 200, 900, 35] },
  ];
  return [
    { path: "0", role: "AXWindow", frame: [0, 0, 1280, 800] },
    { path: web, role: "AXWebArea", frame: [0, 0, 1280, 800] },
    { path: `${web}/0`, role: "AXPopUpButton", title: G2_VISIBLE_TARGET.work_title, desc: "作品" },
    { path: `${web}/1`, role: "AXPopUpButton", title: "AI 助手", desc: "助手名称" },
    { path: `${web}/3`, role: "AXStaticText", value: "无任务" },
    { path: root, role: "AXGroup", subrole: "AXLandmarkRegion",
      title: "会话消息", desc: "会话消息", frame: [0, 100, 1280, 620] },
    ...group(10, "你"), ...group(11, message), ...group(12, "AI 助手"), ...group(13, reply),
    ...(status === null ? [] : [
      { path: `${root}/14`, role: "AXGroup", title: "本轮创作过程" },
      { path: `${root}/14/0`, role: "AXStaticText", value: status },
    ]),
    { path: `${root}/16`, role: "AXButton", title: "为什么", desc: "查看这轮回应的依据" },
  ];
}
function visibleInput(goal, { candidate = false } = {}) {
  const message = "请完成本次作者目标。";
  const reply = candidate ? "整章修订候选已就绪。" : "共2章，有正文1章，未写正文1章。";
  const items = candidate ? [{ title: "整章修订稿", body: SOURCE.prose }] : [];
  const finalNodes = visibleReplyNodes(message, reply, candidate ? "已完成" : null);
  const artifact = candidate ? { artifact_id: "as-r05-visible", artifact_type: "prose_fragment",
    payload: { items, revision_target_status: "ACCEPTED" } } : null;
  const sourceArtifact = { artifact_id: "as-r05-visible-source", artifact_type: "world_setting",
    payload: { items: [{ title: flatPending.items.source.itemTitle, body: flatPending.items.source.itemBody }] } };
  const turnResult = candidate ? {
    turn_id: "turn-r05-visible", adoption_state: { pending: [sourceArtifact, artifact] },
    available_actions: [{ action_id: "accept:as-r05-visible", action_type: "accept",
      target_ref: artifact.artifact_id, source_turn_ref: "turn-r05-visible",
      idempotency_key: "idem:turn-r05-visible:accept:as-r05-visible", enabled: true }],
  } : null;
  return { goal, target: G2_VISIBLE_TARGET, message, reply, candidate: artifact, turn_result: turnResult, finalNodes,
    reply_views: ["start", "end"].map((edge) => ({ edge, capture: "final", nodes: finalNodes,
      screenshot_present: true, window_capture: true })),
    ...(candidate ? candidateViews(items, message) : {}),
    afterInputText: visibleAfterInput(message), readingBeforeText: visibleReadingPage(),
    readingAfterText: visibleReadingPage(), finalText: [
      G2_VISIBLE_TARGET.work_title, "你", message, "AI 助手", reply,
      ...items.flatMap((item) => [item.title, item.body]),
      ...(candidate ? ["保存为章节正文", "不保存", "(value=已完成)"] : []),
    ].join("\n") };
}
test("R05 无过程组的普通reply凭本轮交付结构完成，不要求完成徽标", () => {
  const input = visibleInput("count");
  assert.equal(input.finalText.includes("已完成"), false);
  assert.equal(input.finalNodes.some((node) => node.title === "本轮创作过程"), false);
  const report = r05VisibleEvidence(input);
  assert.equal(report.ok, true, JSON.stringify(report));
  assert.equal(report.observed.outcome, "completed");
  assert.equal(report.observed.reply_visible, true);
});
test("R05 缺AX、只有无任务、尚无交付入口或仍有任务dock均不能借文字签完成", () => {
  const cases = [
    ["missing", (input) => { input.finalNodes = undefined; }],
    ["idle_only", (input) => { input.finalNodes = input.finalNodes.filter((node) =>
      !["12", "13", "16"].some((part) => node.path === `0/0/0/0/0/10/${part}` ||
        node.path.startsWith(`0/0/0/0/0/10/${part}/`))); }],
    ["streaming", (input) => { input.finalNodes = input.finalNodes.filter((node) => node.title !== "为什么"); }],
    ["active_dock", (input) => { input.finalNodes.push(
      { path: "0/0/0/0/0/10/20", role: "AXGroup", title: "当前创作任务操作" },
      { path: "0/0/0/0/0/10/20/0", role: "AXStaticText", value: "进行中" }); }],
  ];
  for (const [label, change] of cases) {
    const input = visibleInput("count"); change(input);
    input.finalText += "\n(value=已完成)";
    const report = r05VisibleEvidence(input);
    assert.equal(report.ok, false, label);
    assert.equal(report.observed.outcome, "unknown", label);
    assert(report.failures.includes("author_visible_outcome_not_completed"), label);
  }
});
test("R05 旧原话副本和另一轮回复不能代签，新同文作者消息仍有独立边界", () => {
  for (const change of [
    (input) => { input.baselineAuthorCount = 1; },
    (input) => { input.finalNodes.find((node) => node.path === "0/0/0/0/0/10/11/0").value = "上一轮原话"; },
    (input) => { input.finalNodes.push(
      { path: "0/0/0/0/0/10/17", role: "AXGroup" },
      { path: "0/0/0/0/0/10/17/0", role: "AXStaticText", value: "你" },
      { path: "0/0/0/0/0/10/18", role: "AXGroup" },
      { path: "0/0/0/0/0/10/18/0", role: "AXStaticText", value: "下一轮问题" }); },
  ]) {
    const input = visibleInput("count"); change(input);
    const report = r05VisibleEvidence(input);
    assert.equal(report.ok, false);
    assert.equal(report.observed.outcome, "unknown");
  }
  const current = visibleInput("count");
  current.baselineAuthorCount = 1;
  current.finalNodes.push(
    { path: "0/0/0/0/0/10/4", role: "AXGroup" },
    { path: "0/0/0/0/0/10/4/0", role: "AXStaticText", value: "你" },
    { path: "0/0/0/0/0/10/5", role: "AXGroup" },
    { path: "0/0/0/0/0/10/5/0", role: "AXStaticText", value: current.message });
  assert.equal(r05VisibleEvidence(current).ok, true);
});
test("R05 正文状态词不改变本轮终态，实际running/failed/waiting过程仍不签", () => {
  const input = visibleInput("quality");
  const reply = "正文中的失败是一项伏笔；等待你回复是人物台词。";
  input.finalText = input.finalText.replace(input.reply, reply);
  input.reply = reply;
  input.finalNodes = visibleReplyNodes(input.message, reply);
  assert.equal(r05VisibleEvidence(input).observed.outcome, "completed");
  for (const [status, kind] of [["进行中 · 创作", "running"], ["失败", "failed"], ["等待你回复", "waiting"]]) {
    input.finalNodes = visibleReplyNodes(input.message, reply, status);
    const report = r05VisibleEvidence(input);
    assert.equal(report.ok, false, status);
    assert.equal(report.observed.outcome, kind, status);
    assert(report.failures.includes("author_visible_outcome_not_completed"), status);
  }
});
test("R05 count 页面不强迫 chapter_read，原 G3 的读活动规则仍独立拒绝", () => {
  const input = visibleInput("count");
  assert.equal(r05VisibleEvidence(input).ok, true);
  const old = g3VisibleEvidence(input);
  assert.equal(old.ok, false);
  assert(old.failures.includes("reading_activity_missing"));
});
test("R05 whole 长候选入口和所属保存按钮分屏可见，旧G2目标段oracle不代签", () => {
  const input = visibleInput("whole", { candidate: true });
  const report = r05VisibleEvidence(input);
  assert.equal(report.ok, true, JSON.stringify(report));
  assert.equal(report.observed.candidate_entry_visible, true);
  assert.equal(report.observed.candidate_action_visible, true);
  assert.equal(g2VisibleEvidence(input).ok, false);
});
test("R05 whole/style 候选分屏齐全也必须等同轮AX完成，后续wire终态不能代签", () => {
  for (const goal of ["whole", "style"]) {
    const ready = visibleInput(goal, { candidate: true });
    assert.equal(r05VisibleEvidence(ready).ok, true, goal);
    const maintenance = visibleReplyNodes(ready.message, ready.reply, "进行中");
    maintenance.find((node) => node.path === "0/0/0/0/0/3").value = "1 个任务进行中";
    maintenance.push(
      { path: "0/0/0/0/0/10/20", role: "AXGroup", title: "当前创作任务操作" },
      { path: "0/0/0/0/0/10/20/0", role: "AXStaticText", value: "进行中" });
    for (const [label, finalNodes, kind] of [
      ["missing", undefined, "unknown"],
      ["running", visibleReplyNodes(ready.message, ready.reply, "进行中"), "running"],
      ["waiting", visibleReplyNodes(ready.message, ready.reply, "等待你回复"), "waiting"],
      ["failed", visibleReplyNodes(ready.message, ready.reply, "失败"), "failed"],
      ["maintenance_after_delivery", maintenance, "running"],
    ]) {
      const input = { ...ready, finalNodes };
      const report = r05VisibleEvidence(input);
      assert.equal(report.observed.candidate_entry_visible, true, `${goal}:${label}`);
      assert.equal(report.observed.candidate_action_visible, true, `${goal}:${label}`);
      assert.equal(report.observed.outcome, kind, `${goal}:${label}`);
      assert.equal(report.ok, false, `${goal}:${label}`);
      assert(report.failures.includes("author_visible_outcome_not_completed"), `${goal}:${label}`);
    }
  }
});
test("R05 新同文回合已完成时，候选仍须属于新增作者边界", () => {
  const input = visibleInput("whole", { candidate: true });
  input.baselineAuthorCount = 1;
  input.finalNodes.push(
    { path: "0/0/0/0/0/10/4", role: "AXGroup" },
    { path: "0/0/0/0/0/10/4/0", role: "AXStaticText", value: "你" },
    { path: "0/0/0/0/0/10/5", role: "AXGroup" },
    { path: "0/0/0/0/0/10/5/0", role: "AXStaticText", value: input.message });
  const stale = r05VisibleEvidence(input);
  assert.equal(stale.observed.outcome, "completed");
  assert.equal(stale.observed.candidate_entry_visible, false);
  assert.equal(stale.observed.candidate_action_visible, false);
  assert.equal(stale.ok, false);
  assert.deepEqual(stale.failures, ["candidate_visible_missing"]);

  // 真实双候选AX里的首条作者在13/0；第二条在25/0，目标候选在33。
  // 两份视图都保留第一轮同文消息后，目标卡才属于新增的第二轮。
  for (const view of input.candidate_views) {
    const firstAuthor = view.nodes.find((node) => node.path === "0/0/0/0/0/100/13/0");
    assert(firstAuthor);
    firstAuthor.value = input.message;
  }
  const fresh = r05VisibleEvidence(input);
  assert.equal(fresh.observed.outcome, "completed");
  assert.equal(fresh.observed.candidate_entry_visible, true);
  assert.equal(fresh.observed.candidate_action_visible, true);
  assert.equal(fresh.ok, true, JSON.stringify(fresh));
});
test("R05 已采纳章节候选即使有质量发现，也不能借质量原稿或修订稿按钮", () => {
  const input = visibleInput("whole", { candidate: true });
  input.turn_result.quality_review = { findings: [{ summary: "节奏需要调整" }] };
  input.turn_result.available_actions.push({ action_type: "revise_from_findings",
    target_ref: input.candidate.artifact_id });
  assert.equal(r05VisibleEvidence(input).ok, true);
  for (const title of ["保存原稿", "保存修订稿"]) {
    for (const view of input.candidate_views) {
      view.nodes.find((node) => node.path === "0/0/0/0/0/100/34").title = title;
    }
    assert.equal(r05VisibleEvidence(input).ok, false, title);
  }
});

test("R05 保存动作拒绝错目标、错终局、禁用和同 ID 候选角色改写", () => {
  for (const change of [
    (input) => { input.turn_result.available_actions[0].target_ref = "as-other"; },
    (input) => { input.turn_result.available_actions[0].source_turn_ref = "turn-other"; },
    (input) => { input.turn_result.available_actions[0].enabled = false; },
    (input) => { input.candidate = { ...input.candidate, revision_base: "as-other" }; },
  ]) {
    const input = visibleInput("whole", { candidate: true }); change(input);
    assert.throws(() => r05VisibleEvidence(input), /pending_action(?:_label)?:/u);
  }
});

test("R05 候选截图不能借另一作品或缺当前作者原话的旧回合AX", () => {
  for (const change of [
    (node) => { if (node.role === "AXPopUpButton" && node.desc === "作品") node.title = "另一作品"; },
    (node) => { if (node.path === "0/0/0/0/0/100/25/0") node.value = "上一轮原话"; },
  ]) {
    const input = visibleInput("whole", { candidate: true });
    for (const view of input.candidate_views) view.nodes.forEach(change);
    assert.equal(r05VisibleEvidence(input).ok, false);
  }
});
test("R05 AX离屏全文/作者仍存在，但viewport仅剩输入框时不能签作者看见候选", () => {
  const input = visibleInput("whole", { candidate: true });
  for (const view of input.candidate_views) {
    for (const node of view.nodes) {
      if (node.path.startsWith("0/0/0/0/0/100/33") || node.path === "0/0/0/0/0/100/34") {
        node.frame[1] = 2500;
      }
    }
  }
  assert.equal(r05VisibleEvidence(input).ok, false);
});
test("R05 正文中的保存字样、兄弟候选按钮、disabled动作及缺窗口截图都不能代签", () => {
  for (const change of [
    (input) => {
      for (const view of input.candidate_views) {
        const node = view.nodes.find((entry) => entry.path === "0/0/0/0/0/100/34");
        node.role = "AXStaticText"; node.title = ""; node.desc = ""; node.value = "保存为章节正文";
      }
    },
    (input) => {
      for (const view of input.candidate_views) {
        view.nodes = view.nodes.filter((entry) => entry.path !== "0/0/0/0/0/100/34");
        const old = view.nodes.find((entry) => entry.role === "AXButton" && entry.title === "保存到作品档案");
        assert(old); old.title = "保存为章节正文";
      }
    },
    (input) => {
      for (const view of input.candidate_views) {
        view.nodes.find((node) => node.path === "0/0/0/0/0/100/34").title = "保存修订稿";
      }
    },
    (input) => { input.candidate_views[1].nodes.find((node) => node.path === "0/0/0/0/0/100/34").enabled = false; },
    (input) => { input.candidate_views[0].screenshot_present = false; },
    (input) => { input.candidate_views[1].window_capture = false; },
    (input) => { input.candidate_views = []; },
  ]) {
    const input = visibleInput("whole", { candidate: true }); change(input);
    assert.equal(r05VisibleEvidence(input).ok, false);
  }
});
test("R05 页面仍拒绝旧作者回合、只剩状态徽标、错误当前候选和阅读被改写", () => {
  for (const change of [
    (input) => { input.finalText = input.finalText.replace(input.message, "上一轮原话"); },
    (input) => { input.finalNodes = input.finalNodes.filter((node) =>
      node.path !== "0/0/0/0/0/10/13" && !node.path.startsWith("0/0/0/0/0/10/13/")); },
    (input) => { input.candidate.payload.items[0].body = "另一个候选的全文"; },
    (input) => { input.readingAfterText += "\n正文已被采纳改写"; },
  ]) {
    const input = visibleInput("whole", { candidate: true }); change(input);
    assert.equal(r05VisibleEvidence(input).ok, false);
  }
});

// Existing execute contract: an actual candidate may be the entire delivery.
function candidateOnlyTurn(artifact) {
  const delivery = { ...artifact, adoption_status: "TENTATIVE", requires_adoption: true,
    source_tool_result_ref: "tool:r18" };
  return { phase: "completed", assistant_message: { text: "" },
    trace_summary: { reply_record: { response_kind: "structured_tool", raw_content: null,
      author_narrative_source: null, provider_call_ref: "pcall:execute", source_input_ref: "message:author",
      model_interpretation: { action: "execute" } } },
    truthfulness: { tool_called: true, tool_status: "succeeded",
      production_write_performed: false, artifact_adopted: false },
    tool_result: { status: "succeeded", tool_result_id: "tool:r18",
      output: { artifact_type: "prose_fragment", items: structuredClone(delivery.payload.items) } },
    adoption_state: { pending: [delivery] } };
}
test("R18 可选说明不替代候选交付与接收证据", () => {
  const input = goalInput();
  input.turn_result = candidateOnlyTurn(input.candidate);
  input.candidate = input.turn_result.adoption_state.pending[0];
  input.reply = "";
  assert.equal(r05GoalEvidence(input).ok, true);
  for (const change of [
    (turn) => { turn.phase = "running"; },
    (turn) => { turn.trace_summary.reply_record.raw_content = "被隐藏的正文"; },
    (turn) => { turn.trace_summary.reply_record.model_interpretation.action = "reply"; },
    (turn) => { turn.truthfulness.production_write_performed = true; },
    (turn) => { turn.tool_result.tool_result_id = "tool:other"; },
    (turn) => { turn.tool_result.output.items[0].body = "不同正文"; },
    (turn) => { turn.adoption_state.pending = []; },
  ]) {
    const bad = structuredClone(input);
    change(bad.turn_result);
    assert.equal(r05GoalEvidence(bad).checks.actual_delivery, false);
  }
  const count = countInput();
  count.reply = "";
  count.turn_result = input.turn_result;
  assert.equal(r05GoalEvidence(count).ok, false);
});
test("R18 候选交付无独立说明时仍须真实空回复区域、完整候选入口和动作", () => {
  const input = visibleInput("whole", { candidate: true });
  const actions = input.turn_result.available_actions;
  input.turn_result = { ...candidateOnlyTurn(input.candidate), turn_id: input.turn_result.turn_id,
    available_actions: actions };
  input.candidate = input.turn_result.adoption_state.pending[0];
  input.reply = "";
  input.finalNodes = visibleReplyNodes(input.message, "", "已完成");
  input.reply_views = [];
  assert.equal(r05VisibleEvidence(input).ok, true, JSON.stringify(r05VisibleEvidence(input).failures));
  assert.equal(r05VisibleEvidence(input).observed.reply_required, false);
  for (const change of [
    (bad) => { bad.candidate_views = []; },
    (bad) => { bad.finalNodes = visibleReplyNodes(bad.message, "被隐藏的正文", "已完成"); },
    (bad) => { bad.finalNodes = visibleReplyNodes(bad.message, "", "进行中"); },
    (bad) => { bad.finalNodes = bad.finalNodes.filter((n) => n.title !== "为什么"); },
    (bad) => { bad.turn_result.trace_summary.reply_record.raw_content = "有说明"; },
  ]) {
    const bad = structuredClone(input);
    change(bad);
    assert.equal(r05VisibleEvidence(bad).ok, false);
  }
});

// R18: archive_read supplies ordered, source-qualified slices of rendered memory rows.
// Unrelated scope omissions never stand in for target bytes or target version.
function archiveStylePage() {
  const leaf = styleLeaf(), target = SOURCE.style.summary + "：" + SOURCE.style.body;
  const other = "别条规则：" + "甲".repeat([...target].length - [..."别条规则："].length);
  assert.equal([...other].length, [...target].length);
  leaf.content.tool = "archive_read";
  leaf.content.summary = target + "\n" + other;
  const row = (ref, text) => ({ ref, version: 4, status: "CONFIRMED",
    source_type: "AUTHOR_CONFIRMED", offset: 0, returned_graphemes: [...text].length,
    total_graphemes: [...text].length, offset_unit: "unicode_grapheme", version_status: "known" });
  const size = [...leaf.content.summary].length;
  leaf.source_refs = [SOURCE.style.ref, "memory:other"];
  leaf.versions = { [SOURCE.style.ref]: 4, "memory:other": 4 };
  leaf.coverage = { kind: "facet", facet: "rules", work_id: SOURCE.work_id,
    summary: { offset: 0, returned_graphemes: size, total_graphemes: size, offset_unit: "unicode_grapheme" },
    sources: [row(SOURCE.style.ref, target), row("memory:other", other)] };
  leaf.omissions = ["本次仅供应所列规则，其它档案未读取。"];
  return { leaf, target, other };
}
test("R18 档案范围说明不否定已完整供应的具体风格条目", () => {
  const input = goalInput("style"), { leaf, target, other } = archiveStylePage();
  input.requests[1] = request(writerScope(), { leaves: [leaf] });
  assert.equal(r05GoalEvidence(input).checks.style_body_supplied, true);
  assert.equal(r05GoalEvidence(input).ok, true);
  // Another entry may continue beyond this page. The selected entry is complete.
  leaf.status = "partial";
  leaf.content.summary = target + "\n" + other.slice(0, -2);
  leaf.coverage.sources[1].returned_graphemes -= 2;
  leaf.coverage.summary.returned_graphemes -= 2;
  leaf.next_offset = leaf.coverage.summary.returned_graphemes;
  input.requests[1] = request(writerScope(), { leaves: [leaf] });
  assert.equal(r05GoalEvidence(input).checks.style_body_supplied, true);
});
test("R18 同一档案页的他条同文、截断、错范围/版本/作品均不能证明目标完整", () => {
  const { leaf, target, other } = archiveStylePage();
  // Keep the old global omission check from making the negative tests trivial.
  leaf.omissions = [];
  for (const [label, change] of [
    ["same text belongs to another row", x => { x.content.summary = other + "\n" + target; }],
    ["target truncated", x => { x.coverage.sources[0].returned_graphemes -= 1; }],
    ["wrong row version", x => { x.coverage.sources[0].version = 3; }],
    ["wrong work", x => { x.coverage.work_id = "work:other"; }],
    ["wrong source identity", x => { x.coverage.sources[0].ref = "memory:not-target"; }],
    ["unconfirmed", x => { x.coverage.sources[0].status = "PROPOSED"; }],
    ["wrong page size", x => { x.coverage.summary.returned_graphemes += 1; }],
    ["missing ordered range", x => { delete x.coverage.summary; }],
    ["wrong separator", x => { x.content.summary = target + "。" + other; }],
  ]) {
    const input = goalInput("style"), bad = structuredClone(leaf);
    change(bad);
    input.requests[1] = request(writerScope(), { leaves: [bad] });
    assert.equal(r05GoalEvidence(input).checks.style_body_supplied, false, label);
  }
});
function correctedReferenceInput() {
  const input = goalInput("whole"), writerReport = input.refs.reports[0];
  writerReport.call_ids = ["call:accepted"];
  writerReport.message_indexes = [2];
  writerReport.violations = [];
  const denied = { provider_call_ref: "pcall:rejected", provider_run_ref: "prun:rejected",
    status: "violation", call_ids: ["call:rejected"], message_indexes: [0],
    used_refs: ["message:author"], violations: [{ ref: "message:author" }], matched_refs: [] };
  input.refs = { ok: false, reports: [denied, writerReport], issues: [],
    violations: [{ ref: "message:author", provider_call_ref: denied.provider_call_ref,
      provider_run_ref: denied.provider_run_ref, message_indexes: [0] }] };
  const output = (pcall, prun, call, used) => ({ role: "assistant", provenance: "model",
    provider_call_ref: pcall, provider_run_ref: prun,
    blocks: [{ type: "tool_call", name: "submit_tentative_artifact", call_id: call,
      arguments: { self_report: { used_context_refs: used } } }] });
  const receipt = (call, status, code) => ({ role: "tool", provenance: "tool_result",
    blocks: [{ type: "validation_result", call_id: call, status, reason_code: code }] });
  input.transcript = { messages: [
    output("pcall:rejected", "prun:rejected", "call:rejected", ["message:author"]),
    receipt("call:rejected", "failed", "used_context_refs_invalid"),
    output(writerReport.provider_call_ref, writerReport.provider_run_ref, "call:accepted", [CHAPTER]),
    receipt("call:accepted", "passed", "tentative_artifact_validated"),
  ] };
  return input;
}
test("R18 真实拒收后合法 writer 的交付引用可独立核定，整轮违规仍保留", () => {
  const input = correctedReferenceInput();
  const report = r05GoalEvidence(input);
  assert.equal(report.checks.used_refs_bound, true);
  assert.equal(input.refs.ok, false);
  assert.equal(input.refs.violations.length, 1);
});
test("R18 不能忽略未闭合、错绑或实际接收的违规，也不能借别次合法声明", () => {
  for (const [label, change] of [
    ["missing receipt", x => { x.transcript.messages[1].blocks = []; }],
    ["wrong receipt id", x => { x.transcript.messages[1].blocks[0].call_id = "call:other"; }],
    ["wrong receipt reason", x => { x.transcript.messages[1].blocks[0].reason_code = "other"; }],
    ["accepted violation", x => { x.transcript.messages[1].blocks[0].status = "passed"; }],
    ["non-tool receipt", x => { x.transcript.messages[1].provenance = "author"; }],
    ["late rejection", x => { const receipt = x.transcript.messages[1]; x.transcript.messages[1] = { role: "user", blocks: [] }; x.transcript.messages.push(receipt); }],
    ["duplicate receipt", x => { x.transcript.messages.push(structuredClone(x.transcript.messages[1])); }],
    ["wrong provider owner", x => { x.transcript.messages[0].provider_run_ref = "prun:other"; }],
    ["wrong rejected ref", x => { x.transcript.messages[0].blocks[0].arguments.self_report.used_context_refs = ["chapter:valid"]; }],
    ["missing final admission", x => { x.transcript.messages[3].blocks = []; }],
    ["final ref violation", x => { x.refs.reports[1].status = "violation"; }],
    ["unknown claim", x => { x.refs.issues = [{ status: "unknown" }]; }],
    ["unaccounted violation", x => { x.refs.violations.push({ ref: "memory:other", provider_call_ref: "pcall:unknown", provider_run_ref: "prun:unknown" }); }],
    ["no canonical transcript", x => { delete x.transcript; }],
  ]) {
    const bad = correctedReferenceInput();
    change(bad);
    assert.equal(r05GoalEvidence(bad).checks.used_refs_bound, false, label);
  }
});
