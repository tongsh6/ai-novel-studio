// B71 纯场景判据的行为测试：成功、缺失和篡改都必须闭合。
// 测试只构造真实采集形状的结构化证据，不冒充任何真实页面批次通过。
import { createHash } from "node:crypto";
import assert from "node:assert/strict";
import test from "node:test";
import {
  requestBodies,
  requestBodiesOf,
  observation,
  nativeRequestChecks,
  planningRequestOwnership,
  continuationRequestChecks,
  continuationDeliveryChecks,
  continuationRecoveryChecks,
  recoveredProseMatches,
  characterRequestChecks,
  nativeStageHistoryPreserved,
  continuationOutcomeChecks,
  characterOutcomeChecks,
  planningPendingResults,
  planningUiChecks,
  completedDurableRun,
  singleRevisionEvent,
  planningWhyChecks,
  planningOutcomeChecks,
  planningRestoreChecks,
  planningIsolationChecks,
  fullReadOutcomeChecks,
  bodyToolNames,
  nativeCalls,
  resultBlocks,
  canonicalCalls,
  canonicalValidations,
  nativeCallFailureSummary,
  observationQuery,
} from "./authoring_scenario_evidence.mjs";
import { CANON_TABLES, buildAuthoringCanonSnapshot } from "./authoring_canon_evidence.mjs";
import { irBodyFromWire, scopeWireMessage, toolResultContent } from "./fixtures/authoring_request_ir.mjs";
import { fullReadScenarioFacts } from "./fixtures/authoring_run_scenarios.mjs";
import { requestFactsFromBody } from "./authoring_request_facts.mjs";

const explorationScope = ({ allowed = false, tools = [], remaining = 0 } = {}) => scopeWireMessage(
  { operation: { exploration: { allowed, tools, budget: { "open?": remaining > 0, remaining_tool_calls: remaining } } } },
  { versions: { scope_revision: 1, change_reason: remaining > 0 ? "run_scope_refreshed" : "exploration_budget_exhausted" } },
);

const ANCHOR = "井底浮现第七枚手印";

// ── 全章核对请求 ──────────────────────────────────────────────────────────────

const observationPayload = ({
  callId,
  offset,
  nextOffset,
  chapterRef = "chapter-1",
  summary,
  sourceRefs = [chapterRef],
}) => {
  const query = JSON.stringify({ offset, chapter_ref: chapterRef });
  return {
    type: "observation",
    call_id: callId,
    status: "ok",
    next_offset: nextOffset,
    content: { tool: "chapter_read", query, summary: summary ?? `已读 ${offset + 1}–${nextOffset} 字符` },
    source_refs: sourceRefs,
    versions: { "draft:chapter-1": 1 },
    coverage: { chapter_ref: chapterRef, prose_range: { start: offset + 1, end: nextOffset }, prose_total_chars: 18000 },
  };
};

const toolCall = (id, name = "search") => ({ id, function: { name } });
const observationMessage = (payload) => ({
  role: "tool",
  tool_call_id: payload.call_id,
  content: toolResultContent(payload),
});
const assistantCall = (call) => ({ role: "assistant", tool_calls: [call] });

const continuationScope = (chapterRef = "chapter-1", total = 18000) => scopeWireMessage({
  operation: {
    exploration: {
      allowed: true,
      tools: ["chapter_read"],
      budget: {
        "open?": true, remaining_tool_calls: 4, "continuation_open?": true,
        total: 2,
        continuation: {
          tool: "chapter_read", chapter_ref: chapterRef, next_offset: 6000,
          read_end: 6000, total,
        },
      },
    },
  },
}, { versions: { scope_revision: 2, change_reason: "exploration_observed" } });

const readingCall = (payload) => assistantCall({
  id: payload.call_id,
  function: {
    name: "judgment_decision",
    arguments: JSON.stringify({
      action: "explore", explore_request: { tool: "chapter_read", query: payload.content.query },
    }),
  },
});

function nativeBodies() {
  const first = observationPayload({ callId: "call-1", offset: 0, nextOffset: 6000 });
  const second = observationPayload({ callId: "call-2", offset: 6000, nextOffset: 12000 });
  const third = observationPayload({ callId: "call-3", offset: 12000, nextOffset: 18000 });
  const base = { role: "user", content: "【应用数据 · application_base】作品资料" };
  const tools = [{ type: "function", function: { name: "judgment_decision" } }];
  const one = [
    { role: "user", content: "全章核对" },
    base,
    readingCall(first),
    observationMessage(first),
    continuationScope(),
  ];
  const two = [...one, readingCall(second), observationMessage(second)];
  const three = [
    ...two,
    readingCall(third),
    observationMessage(third),
    explorationScope(),
  ];
  return [one, two, three].map((messages) => ({ messages, tools }));
}

test("全章核对的请求、观察续读与 scope 事实全部成立时才通过", () => {
  const { checks, measured } = nativeRequestChecks(nativeBodies());
  assert.deepEqual(checks, {
    at_least_three_native_model_calls: true,
    every_observation_links_original_tool_call: true,
    continuation_observation_has_next_offset: true,
    continuation_query_is_verbatim: true,
    observation_has_real_chapter_ref: true,
    request_messages_keep_strict_prefix: true,
    latest_scope_reflects_exploration_grant: true,
    application_base_does_not_duplicate_observation: true,
  });
  assert.deepEqual(measured, {
    request_count: 3,
    unreadable_request_count: 0,
    observation_count: 6,
    continuation_call_id: "call-2",
    continuation_chapter_ref: "chapter-1",
    continuation_next_offset: 6000,
  });
});

test("空请求、缺请求、缺续读与缺失观察链接都失败而不是空集合真值通过", () => {
  for (const bodies of [[], [nativeBodies()[0]], nativeBodies().slice(0, 2)]) {
    const { checks } = nativeRequestChecks(bodies);
    assert.equal(Object.values(checks).every(Boolean), false);
    assert.equal(checks.at_least_three_native_model_calls, false);
  }
  const missingContinuation = nativeBodies();
  const firstPayload = JSON.parse(missingContinuation[0].messages[3].content);
  firstPayload.data.next_offset = 7000;
  missingContinuation[0].messages[3].content = JSON.stringify(firstPayload);
  assert.equal(nativeRequestChecks(missingContinuation).checks.continuation_observation_has_next_offset, false);

  const unlinked = nativeBodies();
  for (const body of unlinked) {
    body.messages = body.messages.filter(
      (message) => !(message.role === "assistant" && message.tool_calls?.some((call) => call.id === "call-2")),
    );
  }
  assert.equal(nativeRequestChecks(unlinked).checks.every_observation_links_original_tool_call, false);
});

test("续读查询、章节来源、严格前缀、scope 与 application_base 被篡改时失败", () => {
  const notStringChapter = nativeBodies();
  const continuation = { ...JSON.parse(notStringChapter[1].messages.at(-1).content).data, call_id: notStringChapter[1].messages.at(-1).tool_call_id };
  continuation.content = {
    ...continuation.content,
    query: JSON.stringify({ offset: 6000, chapter_ref: 7 }),
  };
  notStringChapter[1].messages[notStringChapter[1].messages.length - 1] = observationMessage(continuation);
  const previousForNumber = { ...JSON.parse(notStringChapter[0].messages[3].content).data, call_id: notStringChapter[0].messages[3].tool_call_id };
  previousForNumber.content = {
    ...previousForNumber.content,
    summary: `已读至续读查询 ${continuation.content.query}`,
  };
  notStringChapter[0].messages[3] = observationMessage(previousForNumber);
  assert.equal(nativeRequestChecks(notStringChapter).checks.continuation_query_is_verbatim, false);

  const foreignSource = nativeBodies();
  const source = { ...JSON.parse(foreignSource[1].messages.at(-1).content).data, call_id: foreignSource[1].messages.at(-1).tool_call_id };
  source.source_refs = ["another-chapter"];
  foreignSource[1].messages[foreignSource[1].messages.length - 1] = observationMessage(source);
  assert.equal(nativeRequestChecks(foreignSource).checks.observation_has_real_chapter_ref, false);

  const brokenPrefix = nativeBodies();
  brokenPrefix[2].messages.splice(1, 1);
  assert.equal(nativeRequestChecks(brokenPrefix).checks.request_messages_keep_strict_prefix, false);
  const changedTools = nativeBodies();
  changedTools[2].tools = [{ type: "function", function: { name: "other" } }];
  assert.equal(nativeRequestChecks(changedTools).checks.request_messages_keep_strict_prefix, false);

  const openScope = nativeBodies();
  openScope[2].messages[openScope[2].messages.length - 1] = explorationScope({ allowed: true });
  assert.equal(nativeRequestChecks(openScope).checks.latest_scope_reflects_exploration_grant, false);
  const grantRemains = nativeBodies();
  grantRemains[2].messages[grantRemains[2].messages.length - 1] = explorationScope({ allowed: true, tools: ["chapter_read"], remaining: 3 });
  assert.equal(nativeRequestChecks(grantRemains).checks.latest_scope_reflects_exploration_grant, true);
  const noScope = nativeBodies();
  noScope[2].messages.pop();
  assert.equal(nativeRequestChecks(noScope).checks.latest_scope_reflects_exploration_grant, false);

  const noBase = nativeBodies().map((body) => ({
    ...body,
    messages: body.messages.filter((message) => !String(message.content ?? "").startsWith("【应用数据 · application_base")),
  }));
  assert.equal(nativeRequestChecks(noBase).checks.application_base_does_not_duplicate_observation, false);
  const leakedBase = nativeBodies();
  const base = leakedBase[0].messages.find((message) => message.content.startsWith("【应用数据 · application_base"));
  base.content = `${base.content} ${ANCHOR}`;
  assert.equal(nativeRequestChecks(leakedBase).checks.application_base_does_not_duplicate_observation, false);
});

test("坏观察信封不被当成 observation，非法续读 query 失败而不抛错", () => {
  assert.equal(observation({ role: "assistant", content: "{}" }), null);
  assert.equal(observation({ role: "tool", content: "not json" }), null);
  assert.equal(observation({ role: "tool", content: JSON.stringify({ type: "other" }) }), null);
  const sources = [
    { turn_id: "turn-1", request: { body: { messages: [] } } },
    { turn_id: "turn-2", request: { body: { messages: [{ role: "user" }] } } },
    { turn_id: "turn-1", request: { body: { messages: "bad" } } },
    { turn_id: "turn-1", request_body: "bad" },
    { turn_id: "turn-1" },
  ];
  assert.deepEqual(requestBodies(sources, "turn-1"), [{ messages: [] }]);
  assert.deepEqual(requestBodiesOf(sources), [{ messages: [] }, { messages: [{ role: "user" }] }]);

  const invalidQuery = nativeBodies();
  for (const body of invalidQuery) {
    body.messages = body.messages.map((message) => {
      if (message.role !== "tool") return message;
      const payload = { ...JSON.parse(message.content).data, call_id: message.tool_call_id };
      return payload.call_id === "call-2"
        ? observationMessage({ ...payload, content: { query: "not json", summary: "读取" } })
        : message;
    });
  }
  const { checks } = nativeRequestChecks(invalidQuery);
  assert.equal(checks.continuation_query_is_verbatim, false);
  assert.equal(checks.observation_has_real_chapter_ref, false);
});


test("结构化续读无需摘要回显，原 query 键序和空白保真后仍按同源坐标判定", () => {
  const bodies = nativeBodies();
  const query = '{ "chapter_ref": "chapter-1", "offset": 6000 }';
  const response = bodies[1].messages.find((message) => message.tool_call_id === "call-2");
  const envelope = JSON.parse(response.content);
  envelope.data.content.query = query;
  response.content = JSON.stringify(envelope);
  const call = bodies[1].messages.find((message) =>
    message.tool_calls?.some((entry) => entry.id === "call-2")).tool_calls[0];
  call.function.arguments = JSON.stringify({ action: "explore", explore_request: { tool: "chapter_read", query } });
  assert.equal(bodies[0].messages[3].content.includes(query), false);
  for (const input of [bodies, bodies.map(irBodyFromWire)]) {
    assert.equal(nativeRequestChecks(input).checks.continuation_query_is_verbatim, true);
  }
});

test("摘要回显不能代替调用前实际最近 Scope、真实上一页和原调用", async (t) => {
  const changeScope = (bodies, mutate) => {
    const message = bodies[0].messages[4];
    const lines = message.content.split("\n");
    const scope = JSON.parse(lines.slice(3).join("\n"));
    mutate(scope.operation.exploration);
    message.content = scopeWireMessage(scope, {
      versions: { scope_revision: 2, change_reason: "exploration_observed" },
    }).content;
  };
  const changeObservation = (bodies, callId, mutate) => {
    const message = bodies.at(-1).messages.find((entry) => entry.tool_call_id === callId);
    const envelope = JSON.parse(message.content);
    mutate(envelope.data);
    message.content = JSON.stringify(envelope);
  };
  const removeScope = (bodies) => {
    const scope = bodies[0].messages[4];
    for (const body of bodies) body.messages = body.messages.filter((message) => message !== scope);
    return scope;
  };
  const cases = [
    ["缺调用前 Scope", (bodies) => { removeScope(bodies); }],
    ["只在续调用后补正确 Scope", (bodies) => {
      const scope = removeScope(bodies);
      for (const body of bodies.slice(1)) {
        const index = body.messages.findIndex((message) => message.tool_call_id === "call-2");
        body.messages.splice(index + 1, 0, scope);
      }
    }],
    ["上一页之前的旧 Scope", (bodies) => {
      const scope = removeScope(bodies);
      for (const body of bodies) body.messages.splice(2, 0, scope);
    }],
    ["最近 Scope 已关闭而旧 Scope 仍开放", (bodies) => {
      const closed = explorationScope();
      for (const body of bodies) body.messages.splice(5, 0, closed);
    }],
    ["最近 Scope 无探索资格而旧 Scope 仍开放", (bodies) => {
      const unrelated = scopeWireMessage({ operation: { role: "reply" } });
      for (const body of bodies) body.messages.splice(5, 0, unrelated);
    }],
    ["缺实际产生续调用的请求", (bodies) => { bodies.shift(); }],
    ["Scope 不允许探索", (bodies) => { changeScope(bodies, (value) => { value.allowed = false; }); }],
    ["Scope 不允许 chapter_read", (bodies) => { changeScope(bodies, (value) => { value.tools = ["archive_read"]; }); }],
    ["预算已关闭", (bodies) => { changeScope(bodies, (value) => { value.budget["open?"] = false; }); }],
    ["续读额度已关闭", (bodies) => { changeScope(bodies, (value) => { value.budget["continuation_open?"] = false; }); }],
    ["缺结构化 continuation", (bodies) => { changeScope(bodies, (value) => { delete value.budget.continuation; }); }],
    ["Scope 借另一工具续读资格", (bodies) => { changeScope(bodies, (value) => { value.budget.continuation.tool = "archive_read"; }); }],
    ["Scope 借另一章节续读资格", (bodies) => { changeScope(bodies, (value) => { value.budget.continuation.chapter_ref = "chapter-other"; }); }],
    ["Scope 给出的 next_offset 不同", (bodies) => { changeScope(bodies, (value) => { value.budget.continuation.next_offset = 7000; }); }],
    ["上一页真实覆盖来源不同", (bodies) => { changeObservation(bodies, "call-1", (value) => { value.coverage.chapter_ref = "chapter-other"; }); }],
    ["上一页没有来源版本", (bodies) => { changeObservation(bodies, "call-1", (value) => { value.versions = {}; }); }],
    ["续页版本与上一页不同", (bodies) => { changeObservation(bodies, "call-2", (value) => { value.versions = { "draft:chapter-1": 2 }; }); }],
    ["原调用 query 与观察仅语义相同", (bodies) => {
      const call = bodies[1].messages.find((message) =>
        message.tool_calls?.some((entry) => entry.id === "call-2")).tool_calls[0];
      call.function.arguments = JSON.stringify({
        action: "explore", explore_request: { tool: "chapter_read", query: '{"chapter_ref":"chapter-1","offset":6000}' },
      });
    }],
    ["原调用不是探索动作", (bodies) => {
      const call = bodies[1].messages.find((message) =>
        message.tool_calls?.some((entry) => entry.id === "call-2")).tool_calls[0];
      call.function.arguments = JSON.stringify({ action: "reply" });
    }],
  ];
  for (const [name, mutate] of cases) {
    await t.test(name, () => {
      const bodies = nativeBodies();
      const next = JSON.parse(bodies[1].messages.at(-1).content).data;
      changeObservation(bodies, "call-1", (value) => {
        value.content.summary += "\n正文中碰巧引用 " + next.content.query;
      });
      mutate(bodies);
      for (const input of [bodies, bodies.map(irBodyFromWire)]) {
        assert.equal(nativeRequestChecks(input).checks.continuation_query_is_verbatim, false);
      }
    });
  }
});

// ── 续航/角色请求 ────────────────────────────────────────────────────────────

const canonicalCall = (id, name) => ({ role: "assistant", blocks: [{ type: "tool_call", call_id: id, name }] });
const passed = (callId, reason) => ({
  type: "validation_result",
  call_id: callId,
  status: "passed",
  reason_code: reason,
  detail: { execution_authorized: false, canon_written: false },
});

const retryIdentityText = "本次工作台产品身份。\n";
const retryIdentityRef = { version: "test-identity-v1",
  content_hash: createHash("sha256").update(retryIdentityText).digest("hex") };

function continuationFixture({ withPlan = false } = {}) {
  const messages = [];
  const records = [];
  const steer = { expected_goal_version: 1, text: "先写第一场，500 字以内。", source_turn_ref: "input:steer:2" };
  const run = { run_id: "run-retry", work_id: "work", profile_ref: "judgment_loop_v1",
    goal: { text: "先写第01章。", source_ref: "input", version: 1 } };
  const rules = { run_role: "judgment", instructions: "同一主 Agent", constitution_version: "c1", output_protocol_version: "p1" };
  const system = { ...rules, identity_ref: retryIdentityRef };
  const addAuthor = (text, ref, version) => messages.push(
    { role: "user", provenance: "author", blocks: [{type:"text",text}], source_refs: [{ref}] },
    { role: "scope_update", provenance: "application", base_refs:[], versions:{goal:version}, source_refs:[],
      blocks:[{type:"scope",content:{goal:{version,source_input_ref:ref}}}] });

  const response = (name, args, result, { error = false } = {}) => {
    const n = records.length + 1;
    const id = "tool-" + n;
    const refs = {provider_call_ref: "pc-" + n, provider_run_ref: "pr-" + n};
    const names = name === "report_quality_findings" ? [name] : ["judgment_decision", "prose_writing", "agent_plan_draft"];
    const record = { ...refs, request_format: "authoring-request-ir/v1",
      request_body: structuredClone({ir_version:"authoring-request-ir/v1", run, system, messages, tools:names.map(name=>({name})), refs:{},projection:{}}),
      response: error ? {status:"error", body:{error:{type:"timeout",details:{timeout_kind:"stream_interrupted",observed_tool_call:{id,name}}}}} :
        {status:"ok",body:{tool_calls:[{id,name,arguments:args}],content:""}} };
    records.push(record);
    if (error) return;
    messages.push({role:"assistant",provenance:"model",...refs, blocks:[{type:"tool_call",name,call_id:id,arguments:args}]},
      {role:"tool",provenance:"tool_result",blocks:[{...result,call_id:id}]});
  };
  addAuthor(run.goal.text, run.goal.source_ref, 1);
  if (withPlan) response("agent_plan_draft", {}, passed("", "agent_plan_validated"));
  response("judgment_decision", {action:"explore",explore_request:{tool:"chapter_read",query:'{"chapter_ref":"chapter:1","offset":0}'}},
    {type:"observation",status:"ok",content:{tool:"chapter_read", observation_ref:"obs:chapter"},source_refs:[{ref:"chapter:1"}],coverage:{chapter_ref:"chapter:1"}});
  response("prose_writing", {}, null, {error:true});
  addAuthor(steer.text, steer.source_turn_ref, 2);
  run.goal = {text:steer.text,source_ref:steer.source_turn_ref,version:2};
  response("prose_writing", {target_chapter_ref:"chapter:1",self_report:{used_context_refs:["obs:chapter"]},
    items:[{item_id:"i",title:"初稿",body:"灯亮了。"}]}, passed("", "tentative_artifact_validated"));
  response("report_quality_findings",{findings:[]},passed("","quality_findings_validated"));
  const providerRuns = records.map(r => ({id:r.provider_run_ref, provider_call_ref:r.provider_call_ref,
    agent_run_id:run.run_id, metadata:JSON.stringify({system_identity_ref:retryIdentityRef})}));
  return {records,durable:{run,system:rules,messages},steer,providerRuns};
}

function continuationChecks(fixture) {
  return continuationRequestChecks(fixture.records, fixture.durable, fixture.steer, fixture.providerRuns).checks;
}

test("普通入口可按需规划；同一主 Agent 在真实超时和明确换目标后交付一次正文并复核", () => {
  for (const withPlan of [false, true]) {
    const fixture = continuationFixture({withPlan});
    const checks = continuationChecks(fixture);
    assert.deepEqual(Object.entries(checks).filter(([,ok]) => !ok), []);
  }
});

function retryWireFixture() {
  const fixture = continuationFixture();
  const project = message => {
    const [block] = message.blocks;
    switch (message.role) {
      case "user": return {role:"user", content:block.text};
      case "scope_update": return {role:"user", content:["【应用数据 · scope_update · 以最新版本为准】",
        "版本："+JSON.stringify(message.versions),"来源："+JSON.stringify(message.source_refs),JSON.stringify(block.content)].join("\n")};
      case "assistant": return {role:"assistant",content:"",tool_calls:[{ id:block.call_id, type:"function",
        function:{name:block.name,arguments:JSON.stringify(block.arguments)} }]};
      case "tool": return {role:"tool",tool_call_id:block.call_id,content:toolResultContent(block)};
    }
  };
  fixture.records = fixture.records.map(record => {
    const response = record.response;
    const tool_calls = response.body.tool_calls;
    return {provider_call_ref:record.provider_call_ref,provider_run_ref:record.provider_run_ref,
      request:{body:{messages:[{role:"system",content:retryIdentityText+"\n\nconstitution_version: c1\noutput_protocol_version: p1\n\n同一主 Agent"}, ...record.request_body.messages.map(project)],
        tools:record.request_body.tools.map(({name})=>({type:"function",function:{name}}))}},
      response:tool_calls ? {status:200,body:{source:"sse_decoder",tool_calls}} :
        {status:0,body:{source:"event_stream",diagnostics:response.body.error.details}}};
  });
  return fixture;
}

test("真实 Chat wire 的恢复原话与来源由同次持久消息证明，伪造 wire scope 无法代签", () => {
  const fixture = retryWireFixture();
  const checks = continuationChecks(fixture);
  assert.deepEqual(Object.entries(checks).filter(([,ok])=>!ok), []);
  fixture.durable.messages.find(message=>message.source_refs?.some(ref=>ref.ref===fixture.steer.source_turn_ref)).source_refs=[{ref:"foreign"}];
  assert.equal(continuationChecks(fixture).recovered_request_consumes_exact_author_goal, false);
});

test("同一次真实运行的 System 逐次绑定已持久角色规则和 ProviderRun 身份", () => {
  for (const change of [
    f => {f.records[1] = null;},
    f => {for (const r of f.records) r.request_body.system = {};},
    f => {for (const r of f.records) r.request_body.system.instructions = "另一套规则";},
    f => {for (const r of f.records) r.request_body.system.constitution_version = "c2";},
    f => {for (const r of f.records) r.request_body.system.identity_ref = {...retryIdentityRef, version:"foreign"};},
    f => {f.durable.system.run_role = "writer";},
    f => {f.providerRuns[0].provider_call_ref = "foreign-call";},
    f => {f.providerRuns[1].agent_run_id = "foreign-run";},
    f => {f.providerRuns.pop();}, f => {f.providerRuns.push(f.providerRuns[0]);},
    f => {
      f.records.unshift(structuredClone(f.records[0]));
      f.providerRuns.push({ ...f.providerRuns[0], id: "unobserved-run", provider_call_ref: "unobserved-call" });
    },
    f => {f.providerRuns[0].metadata = "{}";}, f => {f.providerRuns[0].metadata = "invalid";},
  ]) {
    const f = continuationFixture();
    change(f);
    assert.equal(continuationChecks(f).same_main_agent_request_history, false);
  }
  for (const changed of [
    "另一产品身份。\n\n\nconstitution_version: c1\noutput_protocol_version: p1\n\n同一主 Agent",
    retryIdentityText+"\n\nconstitution_version: c1\noutput_protocol_version: p1\n\n错误指令",
    retryIdentityText+"\n\nconstitution_version: c0\noutput_protocol_version: p1\n\n同一主 Agent",
  ]) {
    const f = retryWireFixture();
    for (const r of f.records) r.request.body.messages[0].content = changed;
    assert.equal(continuationChecks(f).same_main_agent_request_history, false);
  }
});

function planningOwnersFixture() {
  const {records,durable,steer,providerRuns} = continuationFixture();
  const owner = { workspace_id:"ws",work_id:"work",session_id:"session",parent_turn_ref:"input" };
  Object.assign(durable.run,owner);
  const history = {transcript:durable,sessionMessages:durable.messages};
  const complete = records.filter(record=>record.response.status === "ok");
  function supplyWork(messages) {
    for(const message of messages.filter(message=>message.role==="scope_update")) message.blocks[0].content.work_id=owner.work_id;
  }
  supplyWork(durable.messages);
  for(const record of complete) {
    Object.assign(record.request_body.run,owner);
    supplyWork(record.request_body.messages);
  }
  const rows = providerRuns.flatMap(row => {
    const record = complete.find(rec=>rec.provider_run_ref===row.id);
    return record ? [{...row,owner_refs:JSON.stringify({...owner,goal_version:record.request_body.run.goal.version})}] : [];
  });
  const authors = [{version:1,text:"先写第01章。",source:"input"},{version:2,text:steer.text,source:steer.source_turn_ref}];
  return {records:complete,history,rows,authors};
}

test("三个计划入口均须把真实作品会话、System 和该目标版本的作者原话交给模型", () => {
  const check = f=>planningRequestOwnership(f.records,f.history,f.rows,f.authors);
  const positive = planningOwnersFixture();
  assert.ok(Object.values(check(positive)).every(Boolean),JSON.stringify(check(positive)));
  for(const [expected,mutate] of [
    ["main_identity_preserved",f=>{for(const r of f.records) r.request_body.system.instructions="未授权的外来角色";}],
    ["main_identity_preserved",f=>{f.rows[1].metadata="{}";}],
    ["actual_requests_match_committed_session_messages",f=>{for(const r of f.records) r.request_body.messages[0].blocks[0].text="篡改作者";}],
    ["actual_requests_match_committed_session_messages",f=>{f.records.at(-1).request_body.messages.pop();}],
    ["each_request_preserves_author_goal_and_ownership",f=>{for(const r of f.records) r.request_body.run.session_id="foreign";}],
    ["each_request_preserves_author_goal_and_ownership",f=>{f.records[0].request_body.run.goal.text="另一目的";}],
    ["each_request_preserves_author_goal_and_ownership",f=>{f.records[0].request_body.run.goal.source_ref="other-turn";}],
    ["each_request_preserves_author_goal_and_ownership",f=>{f.rows[0].owner_refs='{"goal_version":1}';}],
    ["each_request_preserves_author_goal_and_ownership",f=>{f.authors[1].source="other-steer";}],
  ]) {
    const f=planningOwnersFixture();mutate(f);assert.equal(check(f)[expected],false,expected);
  }
});

test("正文只取重试成功的原始提交，缺省理由可为空，有值的每个字节必须保留", () => {
  const {records} = continuationFixture();
  const original = records[2].response.body.tool_calls[0].arguments.items[0];
  const item = {...original, rationale:null, provider_call_ref:"pc-3"};
  const artifact = {artifact_type:"prose_fragment",adoption_status:"TENTATIVE",payload:{items:[item]}};
  assert.equal(recoveredProseMatches(artifact,records,"pc-3"), true);
  original.rationale="  留白的依据。\n";
  assert.equal(recoveredProseMatches(artifact,records,"pc-3"), false);
  item.rationale=original.rationale;
  assert.equal(recoveredProseMatches(artifact,records,"pc-3"), true);
  item.body+=" ";
  assert.equal(recoveredProseMatches(artifact,records,"pc-3"), false);
  assert.equal(recoveredProseMatches(artifact,records,"pc-2"), false);
});

test("正文条目的顺序、类型、待采纳状态和原生创作工具必须与真实来源一致", () => {
  const { records } = continuationFixture();
  const call = records[2].response.body.tool_calls[0];
  call.arguments.items.push({ item_id: "second", title: "下一场", body: "她推开门。" });
  const delivered = call.arguments.items.map(item => ({ ...item, rationale: null, provider_call_ref: "pc-3" }));
  const artifact = { artifact_type: "prose_fragment", adoption_status: "TENTATIVE", payload: { items: delivered } };
  assert.equal(recoveredProseMatches(artifact, records, "pc-3"), true);
  assert.equal(recoveredProseMatches({ ...artifact, payload: { items: delivered.toReversed() } }, records, "pc-3"), false);
  assert.equal(recoveredProseMatches({ ...artifact, artifact_type: "outline_draft" }, records, "pc-3"), false);
  assert.equal(recoveredProseMatches({ ...artifact, adoption_status: "ACCEPTED" }, records, "pc-3"), false);
  call.name = "world_building";
  assert.equal(recoveredProseMatches(artifact, records, "pc-3"), false);
});

test("超时、候选与真实窗口分属三条证据，任何错绑均单独失败", () => {
  const {records} = continuationFixture();
  const item = records[2].response.body.tool_calls[0].arguments.items[0];
  const artifact = {artifact_id:"candidate",artifact_type:"prose_fragment",adoption_status:"TENTATIVE",
    payload:{items:[{...item,rationale:null,provider_call_ref:"pc-3"}]}};
  const completed = {turn_id:"result",adoption_state:{pending:[artifact]},
    truthfulness:{artifact_adopted:false,production_write_performed:false}};
  const base = {runId:"run",completed,results:[completed],history:{pending:["candidate"]},calls:{records},facts:{turnId:"author"}};
  const driver = {run_id:"run",turn_id:"result",parent_turn_id:"author"};
  const measured = {failed_provider_call_ref:"pc-2", failed_provider_run_ref:"pr-2", prose_provider_call_ref:"pc-3"};
  const error = {provider_call_ref:"pc-2",id:"pr-2",output_status:"error", error_summary:'{"type":"timeout"}'};
  const checks = (run=base, errors=[error], observation=driver) => continuationDeliveryChecks(run, measured, errors, observation);
  assert.ok(Object.values(checks()).every(Boolean));
  for (const changed of [[],[error,error],[{...error,id:"wrong"}],[{...error,output_status:"ok"}],
    [{...error,provider_call_ref:"wrong"}],[{...error,error_summary:'{"type":"cancelled"}'}]]) {
    assert.equal(checks(base,changed).failed_provider_output_is_same_native_timeout,false);
  }
  for (const key of ["run_id","turn_id","parent_turn_id"]) {
    assert.equal(checks(base,[error],{...driver,[key]:"other"}).terminal_result_matches_native_driver,false);
  }
  for (const mutate of [r=>{r.history.pending=["other"];},r=>{r.results=[];},r=>{r.results.push(r.completed);},
    r=>{r.completed.truthfulness.artifact_adopted=true;},r=>{r.completed.truthfulness.production_write_performed=true;},
    r=>{r.completed.adoption_state.pending=[];}]) {
    const changed=structuredClone(base);mutate(changed);
    assert.equal(checks(changed).exactly_one_persisted_prose_delivery,false);
  }
});

test("真实作者操作只准许同作品会话的单次有界恢复，ACK 或授额越界均不能签字", () => {
  const command = {run_id:"run",work_id:"work",session_id:"session",turn_id:"turn",expected_goal_version:1,
    text:"缩小范围重试：先只写当前章的第一个场景，500 字以内；写完就停，不要一次写完整章，等我确认后再继续下一个场景。"};
  const fixture = { runId:"run", parent:{work_id:"work",session_id:"session"}, commands:[command],
    reply:{received:true,command:"steer",run_id:"run",resolved_run_id:"run",binding_source:"explicit_steer",
      source_turn_ref:"original:steer:2",turn_id:"turn",goal_version:2},
    events:[
      {sequence:4,event_type:"awaiting_author",reasons:["writer_timeout"]},
      {sequence:5,event_type:"budget_expanded",visibility:"developer",reasons:["steer_budget_granted","writer_timeout"],
        data:{retry_reason:"writer_timeout",added:{max_provider_calls:3,max_replans:1,max_tool_calls:1}}},
      {sequence:7,event_type:"run_completed",reasons:[]}],
    timeoutUi:"正文写作调用超时。先写第一场（500 字）" };
  assert.ok(Object.values(continuationRecoveryChecks(fixture)).every(Boolean));
  for (const mutate of [
    f=>{f.commands.push({...command});}, f=>{f.commands[0].session_id="foreign";},
    f=>{f.commands[0].work_id="foreign";}, f=>{f.commands[0].turn_id="";},
    f=>{f.commands[0].expected_goal_version=2;}, f=>{f.commands[0].text+=" ";},
    f=>{f.reply.goal_version=1;}, f=>{f.reply.received=false;}, f=>{f.reply.command="cancel";},
    f=>{f.reply.resolved_run_id="other";}, f=>{f.reply.binding_source="inferred";},
    f=>{f.reply.source_turn_ref="";}, f=>{f.reply.turn_id="other";}, f=>{f.reply=null;},
  ]) {
    const actual=structuredClone(fixture);mutate(actual);
    assert.equal(continuationRecoveryChecks(actual).exactly_one_author_scoped_steer_ack,false);
  }
  for (const mutate of [
    f=>{f.events[0].reasons=[];}, f=>{f.events[1].reasons=["steer_budget_granted"];},
    f=>{f.events[1].event_type="run_started";},f=>{f.events[1].reasons=["writer_timeout"];},
    f=>{f.events[1].data.retry_reason="plan_exhausted";},f=>{f.events[1].visibility="author";},
    f=>{f.events[1].data.added.max_provider_calls=4;},f=>{f.events[1].data.added.max_steps=2;},
    f=>{f.events[1].sequence=4;},f=>{f.events[2].sequence=5;},f=>{f.events.pop();},f=>{f.events.push({...f.events[1]});}
  ]) {
    const actual=structuredClone(fixture);mutate(actual);
    assert.equal(continuationRecoveryChecks(actual).author_wait_grants_one_bounded_retry,false);
  }
  for (const ui of ["正文写作调用超时", "先写第一场（500 字）"]) {
    assert.equal(continuationRecoveryChecks({...fixture,timeoutUi:ui}).real_ui_offers_scoped_retry,false);
  }
});

test("缺失、错绑或伪造超时/调整目标/正文/质量证据会使相应检查失败", () => {
  for (const [key, mutate] of [
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.durable.messages.push({role:"assistant",provider_call_ref:"pc-2",provider_run_ref:"other",blocks:[]});}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.records[1].response={status:200,body:{source:"event_stream",diagnostics:f.records[1].response.body.error.details}};}],
    ["durable_checkpoint_closes_prose_and_quality", f=>{f.durable.messages.find(m=>m.provider_call_ref==="pc-3").blocks[0].provider_call_id="other-prose";}],
    ["recovered_main_uses_native_prose_tool", f=>{f.records[2].response.status=300;}],
    ["recovered_main_uses_native_prose_tool", f=>{f.records[2].response.status=199;}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.records[1].response.body.error.type="cancelled";}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.records[1].response.body.error.details.timeout_kind="connection_stall";}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.records[1].provider_run_ref="";}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.records[1].request_body.tools=[];}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.records.push(structuredClone(f.records[1]));}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[0].response.body.tool_calls[0].arguments.action="execute";}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[0].response.body.tool_calls[0].arguments.explore_request.tool="archive_read";}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[0].response.body.tool_calls[0].arguments.explore_request.query='{"chapter_ref":"other"}';}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[0].provider_run_ref="other";}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[1].request_body.messages.at(-1).blocks[0].status="failed";}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[1].request_body.messages.at(-1).blocks[0].call_id="other";}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[2].request_body.messages.find(m=>m.blocks[0].type==="observation").blocks[0].coverage.chapter_ref="other";}],
    ["same_main_agent_request_history", f=>{f.records[2].request_body.run.run_id="other";}],
    ["same_main_agent_request_history", f=>{f.durable.run.profile_ref="other";}],
    ["durable_checkpoint_closes_prose_and_quality", f=>{f.durable.messages.at(-1).blocks[0].reason_code="tentative_artifact_validated";}],
    ["durable_checkpoint_closes_prose_and_quality", f=>{f.records.at(-1).provider_call_ref="mismatched";}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{delete f.records[1].response.body.error.details.observed_tool_call.id;}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.records[1].response.body.error.details.observed_tool_call.name="chapter_mission";}],
    ["interrupted_native_prose_is_not_a_completed_call", f=>{f.durable.messages.push({role:"assistant",provider_call_ref:"pc-2", provider_run_ref:"pr-2", blocks:[{type:"text",text:"伪造成功"}]});}],
    ["same_main_agent_request_history", f=>{f.records[2].request_body.messages.shift();}],
    ["same_main_agent_request_history", f=>{f.records[2].request_body.system.instructions="另一角色";}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[2].response.body.tool_calls[0].arguments.target_chapter_ref="chapter:other";}],
    ["chapter_read_reaches_timeout_and_recovered_draft", f=>{f.records[2].response.body.tool_calls[0].arguments.self_report.used_context_refs=[];}],
    ["recovered_request_consumes_exact_author_goal", f=>{f.records[2].request_body.run.goal.version=1;}],
    ["recovered_request_consumes_exact_author_goal", f=>{f.steer.source_turn_ref="other";}],
    ["recovered_request_consumes_exact_author_goal", f=>{f.records[2].request_body.messages.findLast(m => m.role === "user").blocks[0].text="假冒作者";}],
    ["recovered_main_uses_native_prose_tool", f=>{f.records.push(structuredClone(f.records[2]));}],
    ["recovered_main_uses_native_prose_tool", f=>{f.records[2].request_body.tools.push({name:"submit_tentative_artifact"});}],
    ["quality_stage_only_offers_quality_tool", f=>{f.records[3].request_body.tools.push({name:"prose_writing"});}],
    ["prose_receipt_precedes_quality_request", f=>{f.records[3].request_body.messages.at(-1).blocks[0].call_id="wrong";}],
    ["durable_checkpoint_keeps_native_stage_order", f=>{f.durable.messages.splice(f.durable.messages.findIndex(m=>m.role==="assistant"),1);}],
    ["durable_checkpoint_closes_prose_and_quality", f=>{f.durable.messages.at(-1).blocks[0].status="failed";}],
  ]) {
    const fixture = continuationFixture();
    mutate(fixture);
    assert.equal(continuationChecks(fixture)[key], false, key);
  }
  for (const change of [
    block=>{block.status="failed";}, block=>{block.call_id="other";},
    block=>{block.detail.execution_authorized=true;}, block=>{block.detail.canon_written=true;},
    block=>{block.reason_code="wrong_reason";},
  ]) {
    const fixture=continuationFixture({withPlan:true});
    change(fixture.records.at(-1).request_body.messages.find(m => m.blocks[0].reason_code === "agent_plan_validated").blocks[0]);
    assert.equal(continuationChecks(fixture).observed_plan_and_mission_receipts_reach_quality, false);
  }
});
test("角色请求由同一主 Agent 实际读取目录并直接提交候选", () => {
  const { records, durable } = characterFixture();
  const { checks } = characterRequestChecks(records, durable);
  assert.deepEqual(checks, {
    character_read_and_design_keep_strict_prefix: true,
    main_agent_reads_directory_before_design: true,
    main_agent_submits_character_without_writer: true,
    durable_checkpoint_keeps_read_and_design: true,
    durable_checkpoint_closes_character_design: true,
  });
  assert.equal(Object.values(characterRequestChecks([], durable).checks).every(Boolean), false);
  const tampered = characterRequestChecks(records, { messages: [] });
  assert.equal(tampered.checks.durable_checkpoint_keeps_read_and_design, false);
  assert.equal(tampered.checks.durable_checkpoint_closes_character_design, false);
});

test("持久阶段顺序验证每个实际发生的计划、正文与质量调用", () => {
  const history = [
    ["judge", "judgment_decision"],
    ["continue-1", "agent_plan_revision"],
    ["writer", "prose_writing"],
  ];
  const canonical = (calls) => calls.map(([call_id, name]) => ({ role: "assistant", blocks: [{ type: "tool_call", call_id, name }] }));
  const wire = (calls) => calls.map(([id, name]) => ({ role: "assistant", tool_calls: [{ id, function: { name } }] }));
  const quality = [["quality", "report_quality_findings"]];
  assert.equal(nativeStageHistoryPreserved(canonical([...history, ...quality]), wire(history)), true);
  assert.equal(nativeStageHistoryPreserved(canonical(history), wire(history)), false);
  assert.equal(nativeStageHistoryPreserved(canonical([...history, ...quality]), wire(history.slice(1))), false);
  assert.equal(nativeStageHistoryPreserved(canonical([...history, ...quality]), wire([history[1], history[0], history[2]])), false);
});

// ── 结果判据 ──────────────────────────────────────────────────────────────────

test("续航结果要求真实候选、同 run、待定正文与无生产写入", () => {
  const base = {
    visible: "正文草稿 保存为章节正文",
    turnResult: {
      agent_run: { run_id: "run-1" },
      adoption_state: { pending: [{ artifact_type: "prose_fragment", adoption_status: "TENTATIVE" }] },
      quality_review: { review_status: "completed" },
    },
    runId: "run-1",
    start: { works: 1 },
    final: { works: 1 },
    fingerprintUnchanged: true,
  };
  assert.deepEqual(Object.values(continuationOutcomeChecks(base)), Array(7).fill(true));
  assert.equal(continuationOutcomeChecks({ ...base, visible: "没有候选" }).real_native_window_shows_tentative_candidate, false);
  assert.equal(continuationOutcomeChecks({ ...base, visible: "正文草稿 保存为章节正文 request_ir" }).author_visible_copy_has_no_internal_protocol_codes, false);
  assert.equal(continuationOutcomeChecks({ ...base, runId: "run-2" }).recovered_same_run, false);
  assert.equal(continuationOutcomeChecks({ ...base, runId: null }).recovered_same_run, false);
  assert.equal(continuationOutcomeChecks({ ...base, turnResult: { ...base.turnResult, adoption_state: { pending: [] } } }).pending_prose_remains_tentative, false);
  assert.equal(continuationOutcomeChecks({ ...base, turnResult: { ...base.turnResult, adoption_state: { pending: [{ artifact_type: "prose_fragment", adoption_status: "ADOPTED" }] } } }).pending_prose_remains_tentative, false);
  assert.equal(continuationOutcomeChecks({ ...base, turnResult: { ...base.turnResult, quality_review: { review_status: "failed" } } }).quality_review_completed, false);
  assert.equal(continuationOutcomeChecks({ ...base, final: { works: 2 } }).no_production_write, false);
  assert.equal(continuationOutcomeChecks({ ...base, fingerprintUnchanged: false }).production_sources_unchanged, false);
});

test("角色结果要求候选、durable run、待定角色、安全 Why 面板与请求判据", () => {
  const base = {
    visible: "角色设定草稿 保存到作品档案",
    why: "回放只读取已保存记录，不会重新调用模型",
    turnResult: {
      agent_run: { run_id: "run-1" },
      adoption_state: { pending: [{ artifact_type: "character_seed", adoption_status: "TENTATIVE" }] },
    },
    ackBody: { response: { run_mode: "durable" } },
    runId: "run-1",
    start: { works: 1 },
    final: { works: 1 },
    fingerprintUnchanged: true,
    request: { checks: { request_ok: true } },
  };
  assert.deepEqual(Object.values(characterOutcomeChecks(base)), Array(8).fill(true));
  assert.equal(characterOutcomeChecks({ ...base, visible: "无候选" }).real_native_window_shows_tentative_character, false);
  assert.equal(characterOutcomeChecks({ ...base, visible: "角色设定草稿 保存到作品档案 call_id" }).author_visible_copy_has_no_internal_protocol_codes, false);
  assert.equal(characterOutcomeChecks({ ...base, ackBody: { response: { run_mode: "single" } } }).recovered_same_durable_run, false);
  assert.equal(characterOutcomeChecks({ ...base, runId: "run-2" }).recovered_same_durable_run, false);
  assert.equal(characterOutcomeChecks({ ...base, turnResult: { ...base.turnResult, adoption_state: { pending: [] } } }).pending_character_remains_tentative, false);
  assert.equal(characterOutcomeChecks({ ...base, turnResult: { ...base.turnResult, adoption_state: { pending: [{ artifact_type: "world_setting", adoption_status: "TENTATIVE" }] } } }).pending_character_remains_tentative, false);
  assert.equal(characterOutcomeChecks({ ...base, why: "直接回放" }).why_panel_is_provider_free_and_author_safe, false);
  assert.equal(characterOutcomeChecks({ ...base, why: "回放只读取已保存记录，不会重新调用模型 narrative_role" }).why_panel_is_provider_free_and_author_safe, false);
  assert.equal(characterOutcomeChecks({ ...base, final: { works: 2 } }).no_production_write, false);
  assert.equal(characterOutcomeChecks({ ...base, fingerprintUnchanged: false }).production_sources_unchanged, false);
});

test("计划待定结果要求两种类型、两个来源且与持久 refs 精确相等", () => {
  const pending = (items) => [{ adoption_state: { pending: items } }];
  const item = (artifact_id, artifact_type, source_tool_result_ref) => ({
    artifact_id,
    artifact_type,
    source_tool_result_ref,
    adoption_status: "TENTATIVE",
  });
  const complete = [item("id-1", "character_seed", "ref-1"), item("id-2", "world_setting", "ref-2")];
  assert.equal(planningPendingResults(pending(complete), ["id-1", "id-2"]), true);
  assert.equal(planningPendingResults([], ["id-1"]), false);
  assert.equal(planningPendingResults(pending([]), []), false);
  assert.equal(planningPendingResults(pending([{ ...complete[0], artifact_id: 7 }, complete[1]]), ["id-1", "id-2"]), false);
  assert.equal(planningPendingResults(pending([{ ...complete[0], adoption_status: "ADOPTED" }, complete[1]]), ["id-1", "id-2"]), false);
  assert.equal(planningPendingResults(pending([complete[0], { ...complete[1], artifact_type: "character_seed" }]), ["id-1", "id-2"]), false);
  assert.equal(planningPendingResults(pending([complete[0], { ...complete[1], source_tool_result_ref: "ref-1" }]), ["id-1", "id-2"]), false);
  assert.equal(planningPendingResults(pending([complete[0], { ...complete[1], source_tool_result_ref: null }]), ["id-1", "id-2"]), false);
  assert.equal(planningPendingResults(pending(complete), ["id-1"]), false);
  assert.equal(planningPendingResults(pending(complete), ["id-2", "id-1"]), true);
});

test("计划 UI 判据要求两类候选、无内部协议码且 Why 回放安全", () => {
  const good = {
    visible: "角色设定草稿\n保存到作品档案\n世界设定草稿\n保存到作品档案",
    why: "回放只读取已保存记录，不会重新调用模型",
  };
  assert.deepEqual(Object.values(planningUiChecks(good)), [true, true, true]);
  assert.equal(planningUiChecks({ ...good, visible: "角色设定草稿" }).real_native_window_shows_both_candidates, false);
  assert.equal(planningUiChecks({ ...good, visible: `${good.visible} agent_plan_draft` }).author_visible_copy_has_no_internal_protocol_codes, false);
  assert.equal(planningUiChecks({ ...good, why: `${good.why} provider_session` }).author_visible_copy_has_no_internal_protocol_codes, false);
  assert.equal(planningUiChecks({ ...good, why: "只读回放" }).why_panel_is_author_safe, false);
});

test("durable run 与唯一 plan_revised 事件必须以真实帧事实为准", () => {
  const record = { run_mode: "durable", status: "completed" };
  assert.equal(completedDurableRun({ response: { run_mode: "durable" } }, record), true);
  assert.equal(completedDurableRun({ response: { run_mode: "single" } }, record), false);
  assert.equal(completedDurableRun({ response: { run_mode: "durable" } }, { ...record, status: "failed" }), false);
  assert.equal(completedDurableRun(null, record), false);

  const revised = { event: "agent_event", body: { run_ref: "run-1", event_type: "plan_revised", payload: { plan_version: 2 } } };
  assert.equal(singleRevisionEvent([{ event: "other", body: {} }, revised], "run-1"), true);
  assert.equal(singleRevisionEvent([revised, revised], "run-1"), false);
  assert.equal(singleRevisionEvent([], "run-1"), false);
  assert.equal(singleRevisionEvent([{ ...revised, body: { ...revised.body, run_ref: "run-2" } }], "run-1"), false);
  assert.equal(singleRevisionEvent([{ ...revised, body: { ...revised.body, event_type: "other" } }], "run-1"), false);
  assert.equal(singleRevisionEvent([{ ...revised, body: { ...revised.body, payload: { plan_version: 1 } } }], "run-1"), false);
});

test("Why 观察窗只接受窗口内 scoped replay 且不得出现 Provider 调用", () => {
  const base = {
    facts: { turnId: "turn-1" },
    results: [{ turn_id: "turn-2" }],
    durable: { record: { work_id: "work-1", session_id: "session-1", id: "run-1" } },
    wire: [
      {
        direction: "http",
        status: 200,
        path: "/api/works/work-1/sessions/session-1/turns/turn-1/replay",
        at: "2026-11-01T08:00:02.000Z",
      },
    ],
    beforeWhy: { at: "2026-11-01T08:00:01.000Z" },
    afterWhy: { at: "2026-11-01T08:00:03.000Z" },
    appRecords: [{ event: "provider_gateway.complete.start", timestamp: "2026-11-01T08:00:00.000Z" }],
    llmRecords: [{ ts: "2026-11-01T08:00:00.000Z" }],
  };
  assert.deepEqual(Object.values(planningWhyChecks(base)), [true, true]);
  assert.equal(planningWhyChecks({ ...base, wire: [] }).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...base, wire: [{ ...base.wire[0], path: "/api/other" }] }).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...base, wire: [{ ...base.wire[0], at: "2026-11-01T08:00:04.000Z" }] }).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...base, wire: [{ ...base.wire[0], status: 500 }] }).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...base, llmRecords: [{ ts: "2026-11-01T08:00:02.000Z" }] }).why_does_not_call_provider, false);
  assert.equal(planningWhyChecks({ ...base, beforeWhy: undefined }).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...base, afterWhy: {} }).why_does_not_call_provider, false);
});

const emptySnapshot = (at) => buildAuthoringCanonSnapshot({
  tables: Object.fromEntries(CANON_TABLES.map((table) => [table, []])),
  referenceLogs: [],
  at,
});

function planningOutcomeFixture() {
  const wire = [
    { event: "agent_event", body: { run_ref: "run-1", event_type: "plan_revised", payload: { plan_version: 2 } } },
    {
      direction: "http",
      status: 200,
      path: "/api/works/work-1/sessions/session-1/turns/turn-1/replay",
      at: "2026-11-01T08:00:02.000Z",
    },
  ];
  const results = [{
    turn_id: "turn-1",
    agent_run: { run_id: "run-1", status: "completed" },
    adoption_state: {
      pending: [
        { artifact_id: "id-1", artifact_type: "character_seed", adoption_status: "TENTATIVE", source_tool_result_ref: "ref-1" },
        { artifact_id: "id-2", artifact_type: "world_setting", adoption_status: "TENTATIVE", source_tool_result_ref: "ref-2" },
      ],
    },
  }];
  return {
    visible: "角色设定草稿\n保存到作品档案\n世界设定草稿\n保存到作品档案",
    why: "回放只读取已保存记录，不会重新调用模型",
    ackBody: { response: { run_mode: "durable" } },
    facts: { turnId: "turn-1" },
    results,
    durable: { record: { id: "run-1", work_id: "work-1", session_id: "session-1", run_mode: "durable", status: "completed" }, pending: ["id-1", "id-2"] },
    wire,
    start: { db_production_counts: { works: 1 }, authoring_canon: emptySnapshot("2026-11-01T08:00:00.000Z") },
    final: { db_production_counts: { works: 1 }, authoring_canon: emptySnapshot("2026-11-01T08:00:10.000Z") },
    beforeWhy: { at: "2026-11-01T08:00:01.000Z" },
    afterWhy: { at: "2026-11-01T08:00:03.000Z" },
    appRecords: [{ event: "provider_gateway.complete.start", timestamp: "2026-11-01T08:00:00.000Z" }],
    llmRecords: [{ ts: "2026-11-01T08:00:00.000Z" }],
    fingerprintUnchanged: true,
  };
}

test("计划结果把 UI、run、Why、canon 与来源指纹合成为同一套检查", () => {
  const fixture = planningOutcomeFixture();
  const { checks, measured } = planningOutcomeChecks(fixture);
  assert.equal(Object.values(checks).every(Boolean), true);
  assert.equal(checks.no_canon_write, true);
  assert.equal(checks.memory_reference_updates_accounted, true);
  assert.equal(checks.production_sources_unchanged, true);
  assert.equal(measured.authoring_canon.memory_items, 0);
  const write = planningOutcomeFixture();
  write.final.db_production_counts = { works: 2 };
  assert.equal(planningOutcomeChecks(write).checks.no_canon_write, false);
  assert.equal(planningOutcomeChecks({ ...fixture, fingerprintUnchanged: false }).checks.production_sources_unchanged, false);
  assert.equal(planningOutcomeChecks({ ...fixture, ackBody: null }).checks.planning_run_is_durable_and_completed, false);
});

test("D4 计划重开必须恢复同一作品会话的精确原候选与真实来源，不允许重生成", () => {
  const original = planningOutcomeFixture();
  const record = original.durable.record;
  const results = original.results[0].adoption_state.pending.map((artifact, index) => ({
    turn_id: `turn-${index + 1}`,
    work_id: record.work_id,
    session_id: record.session_id,
    agent_run: { run_id: record.id },
    adoption_state: { pending: [{
      ...artifact,
      payload: { items: [{ title: `候选${index + 1}`, body: `原始内容${index + 1}` }] },
    }] },
  }));
  const pending = results.flatMap(result => result.adoption_state.pending.map(artifact => ({
    ...artifact, source_turn_ref: result.turn_id, source_session_id: record.session_id,
  })));
  const body = { work: { id: record.work_id },
    active_session: { id: record.session_id, work_id: record.work_id },
    pending_adoptions: pending, inbox_pending_adoptions: structuredClone(pending),
    pending_adoption_turn_results: results, inbox_pending_adoption_turn_results: structuredClone(results),
    resolved_adoptions: [], inbox_resolved_adoptions: [],
  };
  const provider_facts = { counts: { llm_records: 1, provider_runs: 1 },
    identities: { completed_calls: [{ provider_call_ref: "pc-1", provider_run_ref: "pr-1" }],
      provider_run_ids: ["pr-1"] } };
  const fixture = { resume: { ok: true, body, record: { request_id: "resume-1", body_state: { truncated: false } } },
    results, durable: original.durable,
    restoredVisible: original.visible + "\n候选1\n候选2\n核对已有角色。\n按结果补齐计划。",
    planNarratives: ["核对已有角色。", "按结果补齐计划。"],
    before: { at: "2026-11-01T08:00:04.000Z", provider_facts },
    after: { at: "2026-11-01T08:00:09.000Z", provider_facts: structuredClone(provider_facts) },
    appRecords: original.appRecords, llmRecords: original.llmRecords,
  };
  const isolation = {
    target: { work_id: "other-work", session_id: "other-session", work_title: "隔离对照" },
    durable: fixture.durable, results, planNarratives: fixture.planNarratives, visible: "隔离对照",
    resume: { ok: true, record: { request_id: "resume-other", body_state: { truncated: false } },
      body: { work: { id: "other-work" }, active_session: { id: "other-session", work_id: "other-work" },
        pending_adoptions: [], inbox_pending_adoptions: [], pending_adoption_turn_results: [],
        inbox_pending_adoption_turn_results: [], resolved_adoptions: [], inbox_resolved_adoptions: [] } },
  };
  assert.equal(Object.values(planningIsolationChecks(isolation)).every(Boolean), true);
  for (const [check, mutate] of [
    ["isolation_actual_scoped_resume", f => { f.resume.body.work.id = record.work_id; }],
    ["isolation_actual_scoped_resume", f => { f.resume.body.active_session.id = record.session_id; }],
    ["isolation_actual_scoped_resume", f => { f.target.work_id = record.work_id; }],
    ["isolation_actual_scoped_resume", f => { f.resume.record.body_state.truncated = true; }],
    ["isolation_empty_pending_and_inbox", f => { f.resume.body.inbox_pending_adoptions = pending; }],
    ["isolation_empty_pending_and_inbox", f => { delete f.resume.body.pending_adoption_turn_results; }],
    ["isolation_no_original_plan_or_candidates_visible", f => { f.visible += "\n候选2"; }],
    ["isolation_no_original_plan_or_candidates_visible", f => { f.visible += "\n核对已有角色。"; }],
  ]) {
    const changed = structuredClone(isolation);
    mutate(changed);
    assert.equal(planningIsolationChecks(changed)[check], false, check);
  }
  const good = planningRestoreChecks(fixture);
  assert.equal(Object.values(good).every(Boolean), true, JSON.stringify(good));
  for (const [check, mutate] of [
    ["restore_actual_scoped_resume", f => { f.resume.body.work.id = "other-work"; }],
    ["restore_actual_scoped_resume", f => { f.resume.ok = false; }],
    ["restore_actual_scoped_resume", f => { f.resume.record.body_state.truncated = true; }],
    ["restore_exact_pending_and_turns", f => { f.resume.body.pending_adoptions.pop(); }],
    ["restore_exact_pending_and_turns", f => { f.resume.body.inbox_pending_adoptions[1].artifact_id = "id-1"; }],
    ["restore_exact_pending_and_turns", f => { f.resume.body.pending_adoptions[0].source_session_id = "other-session"; }],
    ["restore_exact_pending_and_turns", f => { f.resume.body.pending_adoptions[0].source_tool_result_ref = "other-result"; }],
    ["restore_exact_pending_and_turns", f => { f.resume.body.pending_adoptions[0].payload = { items: [{ title: "伪造", body: "替换内容" }] }; }],
    ["restore_exact_pending_and_turns", f => { f.resume.body.inbox_pending_adoption_turn_results[0].agent_run.run_id = "other-run"; }],
    ["restore_exact_pending_and_turns", f => { f.resume.body.resolved_adoptions.push({ artifact_id: "id-1" }); }],
    ["restore_both_candidates_visible", f => { f.restoredVisible = f.restoredVisible.replace("候选2", ""); }],
    ["restore_plan_narrative_visible", f => { f.restoredVisible = f.restoredVisible.replace("按结果补齐计划。", ""); }],
    ["restore_no_provider", f => { f.after.provider_facts.identities.completed_calls[0].provider_call_ref = "pc-other"; }],
    ["restore_no_provider", f => { f.llmRecords.push({ ts: "2026-11-01T08:00:06.000Z" }); }],
  ]) {
    const changed = structuredClone(fixture);
    mutate(changed);
    assert.equal(planningRestoreChecks(changed)[check], false, check);
  }
});

test("全章核对只认目录、首页、续页的真实调用与观察闭环，保留零写入等原门", async (t) => {
  const { chapterRef, decoyRef, draftRef, firstQuery, eventPayloads, observations, calls } = fullReadScenarioFacts();
  const messages = [
    { role: "user", content: "【应用数据 · application_base · 非作者原话】\n只读作品资料。" },
    { role: "user", content: "「灰烬中的手印」这章我怀疑有重复，请把全章核对一遍。" },
    { ...assistantCall(calls[0]), content: "" }, observationMessage(observations[0]),
    { ...assistantCall(calls[1]), content: "" }, observationMessage(observations[1]),
    continuationScope(chapterRef, 7000),
    { ...assistantCall(calls[2]), content: "" }, observationMessage(observations[2]),
    explorationScope(),
  ];
  const tools = [{
    type: "function",
    function: { name: "judgment_decision", parameters: { type: "object", properties: { action: { type: "string" } }, required: ["action"] } },
  }];
  const bodies = [2, 4, 7, 10].map((end) => ({ messages: structuredClone(messages.slice(0, end)), tools }));
  const explorations = eventPayloads.map((payload, index) => ({
    direction: "received",
    frame: [null, null, "workspace:full-read", "agent_event", {
      event_type: "exploration_observed", visibility: "author", run_ref: "run-full-read", sequence: index + 1, payload,
    }],
  }));
  const base = {
    visible: ANCHOR + " 已阅读章节正文", lastPageAnchor: ANCHOR, explorations,
    turnResult: { adoption_state: { pending: [] } }, start: { works: 1 }, final: { works: 1 },
    fingerprintUnchanged: true, request: nativeRequestChecks(bodies),
  };

  await t.test("三个事件只绑定末次请求，历史严格前缀不会重复计数，真实 coverage 扩展允许", () => {
    assert.equal(Object.values(base.request.checks).every(Boolean), true);
    assert.equal(base.request.measured.observation_count, 6);
    assert.equal(eventPayloads[0].query, "chapters");
    assert.notDeepEqual(eventPayloads[1].coverage, observations[1].coverage);
    for (const payload of eventPayloads) {
      assert.equal(Object.hasOwn(payload, "status"), false);
      assert.equal(Object.hasOwn(payload, "call_id"), false);
    }
    const checks = fullReadOutcomeChecks(base);
    assert.equal(checks.complete_reading_events_are_bound, true);
    assert.equal(Object.values(checks).every(Boolean), true);
    assert.equal(Object.hasOwn(checks, "two_real_exploration_events"), false);
    const irBodies = bodies.map((body) => irBodyFromWire(body));
    assert.equal(typeof irBodies.at(-1).messages[2].blocks[0].arguments, "object");
    const irRequest = nativeRequestChecks(irBodies);
    assert.equal(Object.values(irRequest.checks).every(Boolean), true);
    assert.equal(fullReadOutcomeChecks({ ...base, request: irRequest }).complete_reading_events_are_bound, true);
  });

  await t.test("三端保留同一 JSON 目录查询原字节时也合法", () => {
    const jsonFacts = fullReadScenarioFacts('{"facet":"chapters","offset":0}');
    const jsonBodies = structuredClone(bodies);
    for (const body of jsonBodies.slice(1)) {
      body.messages[2] = { ...assistantCall(jsonFacts.calls[0]), content: "" };
      body.messages[3] = observationMessage(jsonFacts.observations[0]);
    }
    const jsonEvents = structuredClone(explorations);
    jsonEvents[0].frame[4].payload = jsonFacts.eventPayloads[0];
    const checks = fullReadOutcomeChecks({ ...base, explorations: jsonEvents, request: nativeRequestChecks(jsonBodies) });
    assert.equal(checks.complete_reading_events_are_bound, true);
    assert.equal(Object.values(checks).every(Boolean), true);
  });

  await t.test("旧两个 query 对象没有调用或观察身份，不能因数量正好而通过", () => {
    const weak = { ...base, explorations: [{ payload: { query: "q-1" } }, { payload: { query: "q-2" } }] };
    assert.equal(Object.values(fullReadOutcomeChecks(weak)).every(Boolean), false);
  });

  for (const [name, indexes] of [
    ["缺全部事件", []], ["缺目录", [1, 2]], ["缺首页", [0, 2]], ["缺续页", [0, 1]],
    ["重放首页替代续页", [0, 1, 1]], ["目录与首页错序", [1, 0, 2]], ["多出第四事件", [0, 1, 2, 2]],
  ]) {
    await t.test(name, () => {
      const changed = { ...base, explorations: indexes.map((index) => explorations[index]) };
      assert.equal(fullReadOutcomeChecks(changed).complete_reading_events_are_bound, false);
    });
  }

  for (const [name, mutate] of [
    ["单端目录 query 等义而原字节不同", (events) => { events[0].frame[4].payload.query = '{"facet":"chapters","offset":0}'; }],
    ["事件没有观察身份", (events) => { delete events[1].frame[4].payload.observation_ref; }],
    ["事件观察身份未绑定", (events) => { events[2].frame[4].payload.observation_ref = "observation:foreign"; }],
    ["两事件复用同一观察身份", (events) => { events[2].frame[4].payload.observation_ref = "observation:first-page"; }],
    ["单侧摘要被改写", (events) => { events[1].frame[4].payload.summary += "并未实际读取的结论"; }],
    ["单侧来源被改写", (events) => { events[1].frame[4].payload.source_refs = [decoyRef]; }],
    ["单侧版本被改写", (events) => { events[1].frame[4].payload.versions[draftRef] = 2; }],
    ["单侧共享覆盖被改写", (events) => { events[1].frame[4].payload.coverage.chapter_plan.status = "complete"; }],
    ["读取事件标记失败", (events) => { events[1].frame[4].payload.outcome = "failed"; }],
    ["两页版本不一致而各自事件与请求一致", (events, results) => {
      events[2].frame[4].payload.versions[draftRef] = 2;
      results[2].versions[draftRef] = 2;
    }],
    ["两页都缺供应版本", (events, results) => {
      for (const index of [1, 2]) {
        events[index].frame[4].payload.versions = {};
        results[index].versions = {};
      }
    }],
    ["续页范围与首页重叠", (events, results) => {
      events[2].frame[4].payload.prose_range.start = 6000;
      results[2].coverage.prose_range.start = 6000;
    }],
    ["续页总长不闭合", (events, results) => {
      events[2].frame[4].payload.prose_total_chars = 7001;
      results[2].coverage.prose_total_chars = 7001;
    }],
    ["真实请求观察状态不可用", (_events, results) => { results[1].status = "unavailable"; }],
    ["请求观察身份被改写", (_events, results) => { results[2].content.observation_ref = "observation:foreign"; }],
    ["请求结果 call_id 没有原始调用", (_events, results) => { results[2].call_id = "call-foreign"; }],
    ["真实调用不是 judgment_decision", (_events, _results, actualCalls) => { actualCalls[1].function.name = "agent_plan_draft"; }],
    ["真实调用不是 explore", (_events, _results, actualCalls) => {
      actualCalls[1].function.arguments = JSON.stringify({ action: "execute", capability: "review", dialogue_goal: "评估全章", author_reasoning: "评估全章。" });
    }],
    ["调用 query 与实际观察不一致", (_events, _results, actualCalls) => {
      actualCalls[2].function.arguments = JSON.stringify({ action: "explore", explore_request: { tool: "chapter_read", query: firstQuery } });
    }],
    ["续页跨章且调用、观察、事件内部一致", (events, results, actualCalls) => {
      const foreignQuery = '{"chapter_ref":"' + decoyRef + '","offset":6000}';
      events[2].frame[4].payload.query = foreignQuery;
      events[2].frame[4].payload.chapter_ref = decoyRef;
      events[2].frame[4].payload.refs = [decoyRef];
      events[2].frame[4].payload.source_refs = [decoyRef];
      results[2].content.query = foreignQuery;
      results[2].coverage.chapter_ref = decoyRef;
      results[2].source_refs = [decoyRef];
      actualCalls[2].function.arguments = JSON.stringify({ action: "explore", explore_request: { tool: "chapter_read", query: foreignQuery } });
    }],
  ]) {
    await t.test(name, () => {
      const events = structuredClone(explorations);
      const results = structuredClone(observations);
      const actualCalls = structuredClone(calls);
      mutate(events, results, actualCalls);
      const changedMessages = [
        ...structuredClone(messages.slice(0, 2)),
        { ...assistantCall(actualCalls[0]), content: "" }, observationMessage(results[0]),
        { ...assistantCall(actualCalls[1]), content: "" }, observationMessage(results[1]),
        continuationScope(chapterRef, 7000),
        { ...assistantCall(actualCalls[2]), content: "" }, observationMessage(results[2]),
        explorationScope(),
      ];
      const changedBodies = [2, 4, 7, 10].map((end) => ({ messages: structuredClone(changedMessages.slice(0, end)), tools }));
      const checks = fullReadOutcomeChecks({ ...base, explorations: events, request: nativeRequestChecks(changedBodies) });
      assert.equal(checks.complete_reading_events_are_bound, false);
    });
  }

  await t.test("缺末次请求与旧请求门失败不由事件代签", () => {
    assert.equal(fullReadOutcomeChecks({ ...base, request: { checks: { request_ok: true } } }).complete_reading_events_are_bound, false);
    for (const key of Object.keys(base.request.checks)) {
      const request = { ...base.request, checks: { ...base.request.checks, [key]: false } };
      assert.equal(fullReadOutcomeChecks({ ...base, request }).complete_reading_events_are_bound, false, key);
    }
  });

  await t.test("末页事实、阅读活动、零待定、零写入与源码指纹原门继续独立失败", () => {
    assert.equal(fullReadOutcomeChecks({ ...base, visible: "无" }).real_native_window_shows_last_page_fact, false);
    assert.equal(fullReadOutcomeChecks({ ...base, visible: "已阅读章节正文" }).real_native_window_shows_last_page_fact, false);
    assert.equal(fullReadOutcomeChecks({ ...base, visible: ANCHOR }).real_native_window_shows_reading_activity, false);
    assert.equal(fullReadOutcomeChecks({ ...base, turnResult: { adoption_state: { pending: [{ artifact_id: "x" }] } } }).turn_result_has_no_pending_artifacts, false);
    assert.equal(fullReadOutcomeChecks({ ...base, final: { works: 2 } }).no_production_write, false);
    assert.equal(fullReadOutcomeChecks({ ...base, fingerprintUnchanged: false }).production_sources_unchanged, false);
  });
});


// ── 缺失/空值/一侧篡改边界 ────────────────────────────────────────────────────

test("请求体选择保留显式 request.body 优先，turn_id 与 nullish 语义不被改写", () => {
  const valid = { messages: [] };
  const records = [
    { turn_id: 0, request: { body: valid } },
    { turn_id: "turn-1", request: { body: false }, request_body: { messages: [{ role: "user" }] } },
    { turn_id: "turn-1", request: { body: { messages: "bad" } }, request_body: { messages: [{ role: "user" }] } },
    { turn_id: "turn-1", request: { body: 0 }, request_body: { messages: [{ role: "user" }] } },
  ];
  assert.deepEqual(requestBodies(records, "0"), [valid]);
  assert.deepEqual(requestBodies(records, "turn-1"), []);
  assert.deepEqual(requestBodiesOf(records), [valid]);
});

test("观察信封拒绝 null、非 tool 的 observation 与 JSON null", () => {
  const valid = { type: "observation", call_id: "call-1", status: "ok", source_refs: [], content: {}, retryable: null, budget_after: null };
  assert.deepEqual(observation({ role: "tool", tool_call_id: "call-1", content: toolResultContent(valid) }), valid);
  assert.equal(observation(null), null);
  assert.equal(observation({ role: "assistant", content: JSON.stringify({ type: "observation" }) }), null);
  assert.equal(observation({ role: "tool", content: "null" }), null);
  assert.equal(observation({ role: "tool", content: "[]" }), null);
  assert.equal(observation({ role: "tool", content: new String(toolResultContent(valid)) }), null);
  assert.equal(observationQuery(null), null);
  assert.equal(observationQuery({}), null);
  assert.equal(observationQuery({ content: { query: "[]" } }), null);
  assert.deepEqual(observationQuery({ content: { query: JSON.stringify({ offset: 1 }) } }), { offset: 1 });
  assert.equal(observationQuery({ content: { query: "5" } }), null);
  assert.equal(observationQuery({ content: { query: '"text"' } }), null);
});

test("续读 query 为数组或缺少 content 时失败而不是被条件或吞掉", () => {
  const arrayQuery = nativeBodies();
  for (const body of arrayQuery) {
    body.messages = body.messages.map((message) => {
      if (message.role !== "tool") return message;
      const payload = { ...JSON.parse(message.content).data, call_id: message.tool_call_id };
      if (payload.call_id === "call-1") {
        return observationMessage({ ...payload, content: { ...payload.content, summary: "已读至续读查询 []" } });
      }
      return payload.call_id === "call-2"
        ? observationMessage({ ...payload, content: { ...payload.content, query: "[]" } })
        : message;
    });
  }
  const arrayChecks = nativeRequestChecks(arrayQuery).checks;
  assert.equal(arrayChecks.continuation_observation_has_next_offset, false);
  assert.equal(arrayChecks.continuation_query_is_verbatim, false);

  const missingContent = nativeBodies();
  const previous = { ...JSON.parse(missingContent[0].messages[3].content).data, call_id: missingContent[0].messages[3].tool_call_id };
  delete previous.content;
  missingContent[0].messages[3] = observationMessage(previous);
  assert.equal(nativeRequestChecks(missingContent).checks.continuation_query_is_verbatim, false);
});

test("空 body、空 assistant 与一侧 call_id 不匹配都不能被链接判据放过", () => {
  assert.doesNotThrow(() => nativeRequestChecks([null]));
  assert.equal(nativeRequestChecks([null]).checks.every_observation_links_original_tool_call, false);
  assert.equal(nativeRequestChecks([null, { messages: [] }]).checks.request_messages_keep_strict_prefix, false);
  const nullAssistant = nativeBodies();
  nullAssistant[0].messages.push(null);
  assert.equal(nativeRequestChecks(nullAssistant).checks.every_observation_links_original_tool_call, true);

  const payload = observationPayload({ callId: "call-1", offset: 0, nextOffset: 6000 });
  const secondPayload = observationPayload({ callId: "call-2", offset: 6000, nextOffset: 12000 });
  const oneSided = (callId, toolCallId) => [{
    messages: [
      { role: "assistant", tool_calls: [{ id: callId, function: { name: "search" } }] },
      { role: "tool", tool_call_id: toolCallId, content: toolResultContent(payload) },
      { role: "assistant", tool_calls: [{ id: "call-2", function: { name: "search" } }] },
      { role: "tool", tool_call_id: "call-2", content: toolResultContent(secondPayload) },
    ],
    tools: [{ type: "function", function: { name: "search" } }],
  }];
  // 原调用与结果外层身份任意一侧偏移，都不能伪造原调用闭合。
  assert.equal(nativeRequestChecks(oneSided("call-1", "other")).checks.every_observation_links_original_tool_call, false);
  assert.equal(nativeRequestChecks(oneSided("other", "call-1")).checks.every_observation_links_original_tool_call, false);

  const nullCall = [{
    messages: [
      { role: "assistant", tool_calls: [null] },
      { role: "tool", tool_call_id: "call-1", content: toolResultContent(payload) },
      { role: "assistant", tool_calls: [{ id: "call-2", function: { name: "search" } }] },
      { role: "tool", tool_call_id: "call-2", content: toolResultContent(secondPayload) },
    ],
    tools: [{ type: "function", function: { name: "search" } }],
  }];
  assert.equal(nativeRequestChecks(nullCall).checks.every_observation_links_original_tool_call, false);
  const nullOnly = [{
    messages: [
      null,
      { role: "tool", tool_call_id: "call-1", content: toolResultContent(payload) },
      { role: "assistant", tool_calls: [{ id: "call-2", function: { name: "search" } }] },
      { role: "tool", tool_call_id: "call-2", content: toolResultContent(secondPayload) },
    ],
    tools: [{ type: "function", function: { name: "search" } }],
  }];
  assert.equal(nativeRequestChecks(nullOnly).checks.every_observation_links_original_tool_call, false);
});

test("续读从 previous 之后查找，两个观察也满足链接数量，空 scope 不代签", () => {
  const build = (previousOffset, previousNext, nextOffset, nextNext) => {
    const previous = observationPayload({ callId: "call-prev", offset: previousOffset, nextOffset: previousNext });
    const next = observationPayload({ callId: "call-next", offset: nextOffset, nextOffset: nextNext });
    const base = { role: "user", content: "【应用数据 · application_base】资料" };
    const tools = [{ type: "function", function: { name: "search" } }];
    const one = [{ role: "user", content: "输入" }, base, assistantCall(toolCall("call-prev")), observationMessage(previous)];
    const two = [{ role: "user", content: "输入" }, base, assistantCall(toolCall("call-next")), observationMessage(next)];
    return [one, two].map((messages) => ({ messages, tools }));
  };
  const duplicateOffset = build(6000, 6000, 6000, 12000);
  assert.equal(nativeRequestChecks(duplicateOffset).measured.continuation_call_id, "call-next");

  const twoObservations = nativeBodies().slice(0, 2);
  twoObservations[1].messages = twoObservations[1].messages.slice(0, 4);
  assert.equal(nativeRequestChecks(twoObservations).checks.every_observation_links_original_tool_call, true);

  const noContinuation = nativeBodies();
  for (const body of noContinuation) {
    body.messages = body.messages.map((message) => {
      if (message.role !== "tool") return message;
      const payload = { ...JSON.parse(message.content).data, call_id: message.tool_call_id };
      return payload.call_id === "call-2"
        ? observationMessage({ ...payload, content: { ...payload.content, query: JSON.stringify({ offset: 7000, chapter_ref: "chapter-1" }) } })
        : message;
    });
  }
  assert.equal(nativeRequestChecks(noContinuation).checks.continuation_observation_has_next_offset, false);
});

test("观察只绑定同一请求中在先、角色正确且唯一的 assistant 原调用", () => {
  // 多次请求回放同一历史合法：nativeBodies 的后续请求重复包含 call-1。
  assert.equal(nativeRequestChecks(nativeBodies()).checks.every_observation_links_original_tool_call, true);

  const beforeCall = nativeBodies();
  const [user, base, call, result] = beforeCall[0].messages;
  beforeCall[0].messages = [user, base, result, call];
  assert.equal(nativeRequestChecks(beforeCall).checks.every_observation_links_original_tool_call, false);

  const disguised = nativeBodies();
  disguised[0].messages = disguised[0].messages.map((message) =>
    message.tool_calls ? { ...message, role: "user" } : message,
  );
  assert.equal(nativeRequestChecks(disguised).checks.every_observation_links_original_tool_call, false);

  const duplicateCall = nativeBodies();
  const callIndex = duplicateCall[0].messages.findIndex((message) => message.role === "assistant");
  duplicateCall[0].messages.splice(callIndex, 0, structuredClone(duplicateCall[0].messages[callIndex]));
  assert.equal(nativeRequestChecks(duplicateCall).checks.every_observation_links_original_tool_call, false);

  const malformedResponse = nativeBodies();
  const responseIndex = malformedResponse[0].messages.findIndex((message) => message.role === "tool");
  malformedResponse[0].messages[responseIndex] = {
    ...malformedResponse[0].messages[responseIndex],
    content: "not json",
  };
  assert.equal(nativeRequestChecks(malformedResponse).checks.every_observation_links_original_tool_call, false);

  const unknownResponse = nativeBodies();
  unknownResponse[0].messages[responseIndex].content = JSON.stringify({ type: "other" });
  assert.equal(nativeRequestChecks(unknownResponse).checks.every_observation_links_original_tool_call, false);

  const duplicateResponse = nativeBodies();
  const observationIndex = duplicateResponse[0].messages.findIndex((message) => message.role === "tool");
  duplicateResponse[0].messages.splice(
    observationIndex + 1,
    0,
    structuredClone(duplicateResponse[0].messages[observationIndex]),
  );
  assert.equal(nativeRequestChecks(duplicateResponse).checks.every_observation_links_original_tool_call, false);
});

function validationMessage(
  callId,
  { status = "failed", reason = "judgment_protocol_invalid", detail = {} } = {},
) {
  return {
    role: "tool",
    tool_call_id: callId,
    content: toolResultContent({
      type: "validation_result",
      call_id: callId,
      status,
      reason_code: reason,
      detail,
    }),
  };
}

// 真实原生结果图：observation 与 validation_result 都是 tool 结果，观察只是其中一类。
function mixedExchangeBodies() {
  const firstRead = observationPayload({ callId: "read-1", offset: 0, nextOffset: 6000 });
  const secondRead = observationPayload({ callId: "read-2", offset: 6000, nextOffset: 12000 });
  const base = { role: "user", content: "【应用数据 · application_base】作品资料" };
  const tools = [{ type: "function", function: { name: "judgment_decision" } }];
  const one = [
    { role: "user", content: "全章核对" },
    base,
    readingCall(firstRead),
    observationMessage(firstRead),
    { role: "assistant", content: "先核对判断协议" },
    assistantCall(toolCall("validate-1", "judgment_decision")),
    validationMessage("validate-1"),
    continuationScope(),
  ];
  const two = [
    ...one,
    readingCall(secondRead),
    observationMessage(secondRead),
  ];
  const three = [
    ...two,
    explorationScope(),
  ];
  return [one, two, three].map((messages) => ({ messages, tools }));
}

test("合法 validation_result 与 observation 共存、失败校验后续读仍通过完整交换关联", () => {
  const bodies = mixedExchangeBodies();
  const { checks, measured } = nativeRequestChecks(bodies);
  assert.equal(checks.every_observation_links_original_tool_call, true);
  assert.equal(checks.continuation_observation_has_next_offset, true);
  assert.equal(checks.continuation_query_is_verbatim, true);
  assert.equal(measured.observation_count, 5);
  assert.equal(measured.continuation_call_id, "read-2");
});

test("未知结果类型、空白 call id、畸形 tool_calls 与缺先调用都不能静默通过", () => {
  const unknownType = mixedExchangeBodies();
  for (const body of unknownType) {
    body.messages = body.messages.map((message) =>
      message.role === "tool" && message.tool_call_id === "validate-1"
        ? { ...message, content: JSON.stringify({ type: "note", call_id: "validate-1" }) }
        : message,
    );
  }
  assert.equal(
    nativeRequestChecks(unknownType).checks.every_observation_links_original_tool_call,
    false,
  );

  const blankIds = mixedExchangeBodies();
  for (const body of blankIds) {
    body.messages = body.messages.map((message) => {
      if (message.role === "assistant" && Array.isArray(message.tool_calls)) {
        return {
          ...message,
          tool_calls: message.tool_calls.map((call) => ({ ...call, id: "" })),
        };
      }
      if (message.role === "tool") {
        return { ...message, tool_call_id: "" };
      }
      return message;
    });
  }
  assert.equal(
    nativeRequestChecks(blankIds).checks.every_observation_links_original_tool_call,
    false,
  );

  const whitespaceIds = mixedExchangeBodies();
  for (const body of whitespaceIds) {
    body.messages = body.messages.map((message) => {
      if (message.role === "assistant" && Array.isArray(message.tool_calls)) {
        return {
          ...message,
          tool_calls: message.tool_calls.map((call) => ({ ...call, id: "   " })),
        };
      }
      if (message.role === "tool") {
        return { ...message, tool_call_id: "   " };
      }
      return message;
    });
  }
  assert.equal(
    nativeRequestChecks(whitespaceIds).checks.every_observation_links_original_tool_call,
    false,
  );

  for (const malformedCalls of [
    "not-an-array",
    { id: "read-2" },
    [null],
    [{ function: { name: "search" } }],
    [Object.assign([], { id: "read-2" })],
  ]) {
    const bodies = mixedExchangeBodies();
    const assistant = bodies[1].messages.find(
      (message) => message.role === "assistant" && message.tool_calls?.some((call) => call?.id === "read-2"),
    );
    assistant.tool_calls = malformedCalls;
    assert.equal(
      nativeRequestChecks(bodies).checks.every_observation_links_original_tool_call,
      false,
    );
  }

  // 畸形 tool_calls 即使没有对应 tool 响应，也不能被当作“没有调用”放过。
  const strayMalformedCalls = mixedExchangeBodies();
  strayMalformedCalls[1].messages.push({ role: "assistant", tool_calls: "not-an-array" });
  assert.equal(
    nativeRequestChecks(strayMalformedCalls).checks.every_observation_links_original_tool_call,
    false,
  );

  const nonObjectPayloads = mixedExchangeBodies();
  for (const body of nonObjectPayloads) {
    body.messages = body.messages.map((message) =>
      message.role === "tool" && message.tool_call_id === "validate-1"
        ? { ...message, content: "[]" }
        : message,
    );
  }
  assert.equal(
    nativeRequestChecks(nonObjectPayloads).checks.every_observation_links_original_tool_call,
    false,
  );

  const missingCall = mixedExchangeBodies();
  for (const body of missingCall) {
    body.messages = body.messages.filter(
      (message) =>
        !(message.role === "assistant" && message.tool_calls?.some((call) => call.id === "validate-1")),
    );
  }
  assert.equal(
    nativeRequestChecks(missingCall).checks.every_observation_links_original_tool_call,
    false,
  );

  const mismatchedValidation = mixedExchangeBodies();
  for (const body of mismatchedValidation) {
    body.messages = body.messages.map((message) =>
      message.role === "tool" && message.tool_call_id === "validate-1"
        ? { ...message, tool_call_id: "other-call" }
        : message,
    );
  }
  assert.equal(
    nativeRequestChecks(mismatchedValidation).checks.every_observation_links_original_tool_call,
    false,
  );

  const duplicateValidation = mixedExchangeBodies();
  const validationIndex = duplicateValidation[1].messages.findIndex(
    (message) => message.role === "tool" && message.tool_call_id === "validate-1",
  );
  duplicateValidation[1].messages.splice(
    validationIndex + 1,
    0,
    structuredClone(duplicateValidation[1].messages[validationIndex]),
  );
  assert.equal(
    nativeRequestChecks(duplicateValidation).checks.every_observation_links_original_tool_call,
    false,
  );
});

test("scope 缺结构字段、单个 base、多个 scope 时仍按最后一条判断", () => {
  const halfScope = nativeBodies();
  halfScope[2].messages[halfScope[2].messages.length - 1] = scopeWireMessage(
    { operation: { exploration: { allowed: false } } },
    { versions: { change_reason: "exploration_budget_exhausted" } },
  );
  assert.equal(nativeRequestChecks(halfScope).checks.latest_scope_reflects_exploration_grant, false);

  const twoScopes = nativeBodies();
  twoScopes[2].messages.splice(-1, 0, explorationScope({ allowed: true }));
  assert.equal(nativeRequestChecks(twoScopes).checks.latest_scope_reflects_exploration_grant, true);

  const oneBase = [{
    messages: [
      { role: "user", content: "【应用数据 · application_base】资料" },
      null,
      assistantCall(toolCall("call-1")),
      observationMessage(observationPayload({ callId: "call-1", offset: 0, nextOffset: 6000 })),
    ],
    tools: [{ type: "function", function: { name: "search" } }],
  }];
  assert.equal(nativeRequestChecks(oneBase).checks.application_base_does_not_duplicate_observation, true);
});

test("工具名、调用与结果块拒绝空元素，并保留显式空名称不被备用字段掩盖", () => {
  assert.deepEqual(bodyToolNames(null), []);
  assert.deepEqual(bodyToolNames({ tools: [null, { name: "", function: { name: "fallback" } }, { name: "real" }] }), ["real"]);
  assert.deepEqual(bodyToolNames({ tools: [{ name: "", function: { name: "fallback" } }, { name: "x" }] }), ["x"]);
  assert.deepEqual(nativeCalls([null, { tool_calls: [null, { id: "x", name: "fallback", function: { name: "" } }] }]), []);
  assert.deepEqual(nativeCalls([{ tool_calls: [{ id: "x", function: { name: "fn" } }] }]), ["fn"]);
  assert.deepEqual(nativeCalls([{ tool_calls: [{ id: "x", name: "plain" }] }]), ["plain"]);
  assert.deepEqual(resultBlocks([null, { role: "assistant", content: JSON.stringify({ type: "validation_result" }) }], "validation_result"), []);
  assert.deepEqual(resultBlocks([{ role: "tool", content: "null" }], "validation_result"), []);
  assert.deepEqual(
    resultBlocks([{ role: "tool", blocks: [{ type: "validation_result" }, { type: "observation" }] }], "validation_result"),
    [{ type: "validation_result" }],
  );
  assert.deepEqual(resultBlocks([{ role: "assistant", blocks: "bad" }], "validation_result"), []);
  assert.deepEqual(nativeCalls([{ role: "assistant", tool_calls: {} }]), []);
  assert.deepEqual(nativeCalls([{ role: "assistant", blocks: [{ type: "tool_call", call_id: "c", name: "canonical" }] }]), ["canonical"]);
  assert.deepEqual(canonicalCalls([null, { blocks: [null, { type: "tool_call", name: "x" }] }]), ["x"]);
  assert.deepEqual(canonicalValidations([null, { blocks: [null, { type: "validation_result" }] }]), [{ type: "validation_result" }]);
});

test("持久阶段拒绝空调用或缺失真实历史，直接续行允许没有独立重规划", () => {
  const continuation = { role: "assistant", tool_calls: [{ id: "c", function: { name: "agent_plan_revision" } }] };
  const submit = { role: "assistant", tool_calls: [{ id: "s", function: { name: "prose_writing" } }] };
  const persisted = [
    { role: "assistant", blocks: [{ type: "tool_call", call_id: "c", name: "agent_plan_revision" }] },
    { role: "assistant", blocks: [{ type: "tool_call", call_id: "s", name: "prose_writing" }] },
    { role: "assistant", blocks: [{ type: "tool_call", call_id: "r", name: "report_quality_findings" }] },
  ];
  assert.equal(nativeStageHistoryPreserved([], [continuation, submit]), false);
  assert.equal(nativeStageHistoryPreserved([null], [null]), false);
  assert.equal(nativeStageHistoryPreserved([{ blocks: [null] }], [continuation, submit]), false);
  assert.equal(nativeStageHistoryPreserved(persisted, [{
    role: "assistant",
    tool_calls: [null, continuation.tool_calls[0], submit.tool_calls[0]],
  }]), false);
  const noContinuationPersisted = persisted.slice(1);
  assert.equal(nativeStageHistoryPreserved(noContinuationPersisted, [submit]), true);
  assert.equal(nativeStageHistoryPreserved(persisted, [continuation, {
    role: "assistant",
    tool_calls: [{ id: "s", name: "prose_writing", function: { name: "" } }],
  }]), false);
  assert.equal(nativeStageHistoryPreserved(persisted, [continuation, submit]), true);
  assert.equal(nativeStageHistoryPreserved(persisted, [submit]), false);
});

function characterFixture() {
  const run = { run_id: "run-1", work_id: "work-1", profile_ref: "judgment_loop_v1" };
  const system = { instructions: "同一主 Agent" };
  const tools = ["judgment_decision", "character_design"].map((name) => ({ name }));
  const author = { role: "user", provenance: "author", blocks: [{ type: "text", text: "先看看已有角色，再设计反派" }] };
  const readCall = {
    id: "call-read", name: "judgment_decision",
    arguments: { action: "explore", explore_request: { tool: "archive_read", query: "characters" } },
  };
  const designCall = {
    id: "call-design", name: "character_design",
    arguments: { items: [{ item_id: "character-1", title: "反派", body: "候选正文" }] },
  };
  const readMessage = {
    role: "assistant", provenance: "model",
    blocks: [{ type: "tool_call", call_id: readCall.id, name: readCall.name, arguments: readCall.arguments }],
  };
  const observed = {
    type: "observation", call_id: readCall.id, status: "ok",
    content: { tool: "archive_read", query: "characters", facts: { characters: [] } },
    coverage: { kind: "directory", facet: "characters", work_id: run.work_id },
  };
  const observedMessage = { role: "tool", provenance: "application", blocks: [observed] };
  const readMessages = [author];
  const designMessages = [...readMessages, readMessage, observedMessage];
  const record = (messages, call) => ({
    request_format: "authoring-request-ir/v1",
    request_body: { ir_version: "authoring-request-ir/v1", run, system, messages, tools: [...tools] },
    response: { status: "ok", body: { tool_calls: [call] } },
  });
  return structuredClone({
    records: [record(readMessages, readCall), record(designMessages, designCall)],
    durable: {
      messages: [
        ...designMessages,
        canonicalCall(designCall.id, designCall.name),
        { role: "tool", blocks: [passed(designCall.id, "tentative_artifact_validated")] },
      ],
    },
  });
}

test("角色阶段拒绝缺少创作、重复调用、旧 writer、错绑观察或持久化结果", () => {
  const cases = [
    ["character_read_and_design_keep_strict_prefix", (f) => f.records.pop()],
    ["character_read_and_design_keep_strict_prefix", (f) => f.records.push(structuredClone(f.records[1]))],
    ["character_read_and_design_keep_strict_prefix", (f) => { f.records[1].request_body.system = { instructions: "另一角色" }; }],
    ["main_agent_submits_character_without_writer", (f) => f.records[1].request_body.tools.push({ name: "submit_tentative_artifact" })],
    ["main_agent_reads_directory_before_design", (f) => { f.records[1].request_body.messages[2].blocks[0].coverage.work_id = "other-work"; }],
    ["main_agent_reads_directory_before_design", (f) => { f.records[1].request_body.messages[2].blocks[0].call_id = "unrelated"; }],
    ["durable_checkpoint_keeps_read_and_design", (f) => { f.durable = null; }],
    ["durable_checkpoint_closes_character_design", (f) => { f.durable.messages.at(-1).blocks[0].status = "failed"; }],
    ["durable_checkpoint_closes_character_design", (f) => { f.durable.messages.at(-1).blocks[0].reason_code = "other"; }],
    ["durable_checkpoint_closes_character_design", (f) => { f.durable.messages.at(-1).blocks[0].call_id = "unrelated"; }],
  ];
  for (const [key, mutate] of cases) {
    const f = characterFixture();
    mutate(f);
    assert.equal(characterRequestChecks(f.records, f.durable).checks[key], false, key);
  }
});

test("结果判据在 turnResult 为空、pending 为空与 ack 非 durable 时关闭", () => {
  const base = {
    visible: "正文草稿 保存为章节正文",
    turnResult: { agent_run: { run_id: "run-1" }, adoption_state: { pending: [] }, quality_review: { review_status: "completed" } },
    runId: "run-1",
    start: {},
    final: {},
    fingerprintUnchanged: true,
  };
  assert.equal(continuationOutcomeChecks({ ...base, turnResult: null }).recovered_same_run, false);
  assert.equal(continuationOutcomeChecks({ ...base, turnResult: null }).pending_prose_remains_tentative, false);
  assert.equal(continuationOutcomeChecks({ ...base, turnResult: { agent_run: null } }).recovered_same_run, false);
  assert.equal(continuationOutcomeChecks({ ...base, visible: "正文草稿" }).real_native_window_shows_tentative_candidate, false);
  assert.equal(continuationOutcomeChecks({ ...base, visible: "保存为章节正文" }).real_native_window_shows_tentative_candidate, false);
  assert.equal(continuationOutcomeChecks({ ...base, turnResult: { adoption_state: null } }).pending_prose_remains_tentative, false);
  assert.equal(continuationOutcomeChecks(base).no_production_write, true);

  const character = {
    visible: "角色设定草稿 保存到作品档案",
    why: "回放只读取已保存记录，不会重新调用模型",
    turnResult: { agent_run: { run_id: "run-1" }, adoption_state: { pending: [] } },
    ackBody: { response: { run_mode: "durable" } },
    runId: "run-1",
    start: {},
    final: {},
    fingerprintUnchanged: true,
    request: { checks: {} },
  };
  assert.equal(characterOutcomeChecks({ ...character, turnResult: null }).recovered_same_durable_run, false);
  assert.equal(characterOutcomeChecks({ ...character, turnResult: null }).pending_character_remains_tentative, false);
  assert.equal(characterOutcomeChecks({ ...character, turnResult: { agent_run: null } }).recovered_same_durable_run, false);
  assert.equal(characterOutcomeChecks({ ...character, ackBody: null }).recovered_same_durable_run, false);
  assert.equal(characterOutcomeChecks({ ...character, ackBody: { response: null } }).recovered_same_durable_run, false);
  assert.equal(characterOutcomeChecks({ ...character, visible: "角色设定草稿" }).real_native_window_shows_tentative_character, false);
  assert.equal(characterOutcomeChecks({ ...character, visible: "保存所选方案到作品档案" }).real_native_window_shows_tentative_character, false);
});

test("计划待定结果对 0/1 个条目与空统计保持关闭", () => {
  const one = [{ adoption_state: { pending: [{ artifact_id: "id-1", artifact_type: "character_seed", adoption_status: "TENTATIVE", source_tool_result_ref: "ref-1" }] } }];
  assert.equal(planningPendingResults(one, ["id-1"]), false);
  assert.equal(planningPendingResults([null, { adoption_state: null }], []), false);
  assert.equal(planningPendingResults([], []), false);
});

test("durable run、revision 事件与 Why 窗口对 null 元素和边界时刻保持精确", () => {
  assert.equal(completedDurableRun({ response: { run_mode: "durable" } }, null), false);
  assert.equal(completedDurableRun({}, { run_mode: "durable", status: "completed" }), false);
  assert.equal(completedDurableRun({ response: null }, { run_mode: "durable", status: "completed" }), false);
  assert.equal(completedDurableRun({ response: { run_mode: "durable" } }, { run_mode: "durable", status: "completed" }), true);
  assert.equal(singleRevisionEvent([null], "run-1"), false);
  assert.equal(singleRevisionEvent([{ event: "agent_event", body: null }], "run-1"), false);
  assert.equal(singleRevisionEvent([{ event: "agent_event", body: { run_ref: "run-1", event_type: "plan_revised", payload: null } }], "run-1"), false);

  const base = {
    facts: null,
    results: [null],
    durable: { record: null },
    wire: [null],
    beforeWhy: { at: "2026-11-01T08:00:01.000Z" },
    afterWhy: { at: "2026-11-01T08:00:03.000Z" },
    appRecords: [{ event: "provider_gateway.complete.start", timestamp: "2026-11-01T08:00:00.000Z" }],
    llmRecords: [{ ts: "2026-11-01T08:00:00.000Z" }],
  };
  assert.equal(planningWhyChecks(base).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...base, facts: { turnId: "turn-1" }, results: [], wire: [] }).why_uses_scoped_persisted_replay, false);

  const boundary = {
    ...base,
    facts: { turnId: "turn-1" },
    results: [],
    durable: { record: { work_id: "work-1", session_id: "session-1" } },
    wire: [{
      direction: "http",
      status: 200,
      path: "/api/works/work-1/sessions/session-1/turns/turn-1/replay",
      at: "2026-11-01T08:00:01.000Z",
    }],
  };
  assert.equal(planningWhyChecks(boundary).why_uses_scoped_persisted_replay, true);
  assert.equal(planningWhyChecks({ ...boundary, wire: [{ ...boundary.wire[0], at: boundary.afterWhy.at }] }).why_uses_scoped_persisted_replay, true);
  assert.equal(planningWhyChecks({ ...boundary, wire: [{ ...boundary.wire[0], at: "2026-11-01T08:00:00.999Z" }] }).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...boundary, beforeWhy: null }).why_uses_scoped_persisted_replay, false);
  assert.equal(planningWhyChecks({ ...boundary, afterWhy: null }).why_does_not_call_provider, false);

  const noDurable = planningOutcomeChecks({ ...planningOutcomeFixture(), durable: null });
  assert.equal(noDurable.checks.planning_run_is_durable_and_completed, false);
  assert.equal(noDurable.checks.two_types_remain_tentative, false);
  assert.equal(noDurable.checks.exactly_one_plan_revision_event, false);
});

test("按现有 Observation.validate 拒收空 source_ref，保留坏字节且不产生观察", () => {
  const bodies = nativeBodies();
  const emptyQuery = JSON.stringify({ offset: 6000, chapter_ref: "" });
  for (const body of bodies) {
    body.messages = body.messages.map((message) => {
      if (message.role !== "tool") return message;
      const payload = { ...JSON.parse(message.content).data, call_id: message.tool_call_id };
      if (payload.call_id === "call-1") {
        return observationMessage({
          ...payload,
          content: { ...payload.content, summary: `已读至续读查询 ${emptyQuery}` },
        });
      }
      if (payload.call_id !== "call-2") return message;
      return observationMessage({
        ...payload,
        source_refs: [""],
        content: { ...payload.content, query: emptyQuery },
      });
    });
  }
  const malformed = bodies[1].messages.find(message => message.tool_call_id === "call-2");
  const raw = malformed.content;
  const facts = requestFactsFromBody({ messages: [malformed] });
  assert.equal(facts.malformedToolMessages, 1);
  assert.equal(facts.observations.length, 0);
  assert.equal(facts.rawBody.messages[0].content, raw);
  assert.deepEqual(JSON.parse(raw).data.source_refs, [""]);
  const { checks, measured } = nativeRequestChecks(bodies);
  assert.equal(checks.continuation_query_is_verbatim, false);
  assert.equal(checks.observation_has_real_chapter_ref, false);
  assert.equal(measured.continuation_call_id, null);
  assert.equal(measured.continuation_chapter_ref, null);

  const blankCall = nativeBodies();
  for (const body of blankCall) {
    body.messages = body.messages.map((message) => {
      if (message.role === "assistant") {
        return {
          ...message,
          tool_calls: message.tool_calls.map((call) =>
            call.id === "call-2" ? { ...call, id: "" } : call,
          ),
        };
      }
      if (message.role !== "tool") return message;
      const payload = { ...JSON.parse(message.content).data, call_id: message.tool_call_id };
      if (payload.call_id !== "call-2") return message;
      return observationMessage({ ...payload, call_id: "" });
    });
  }
  assert.equal(
    nativeRequestChecks(blankCall).checks.every_observation_links_original_tool_call,
    false,
  );
});

test("失败摘要对 null joined 返回空串而不是抛错", () => {
  assert.equal(nativeCallFailureSummary(null), "");
  assert.equal(nativeCallFailureSummary({ failures: [{ reason: "missing", phase: "binding" }, { reason: "missing", phase: "binding" }] }), "missing:binding");
});


// ── 现役 fixture canonical IR：与原生 wire 等价，但按 role/provenance/blocks 读取 ──

test("canonical IR 请求与原生 wire 对同一事实给出相同判据", () => {
  const native = nativeBodies();
  const ir = native.map((body) => irBodyFromWire({ messages: body.messages, tools: body.tools }));
  const wireResult = nativeRequestChecks(native);
  const irResult = nativeRequestChecks(ir);
  assert.deepEqual(irResult.checks, wireResult.checks);
  assert.deepEqual(irResult.measured, wireResult.measured);
});

test("canonical IR 的 scope/provenance 不靠应用数据 marker 推断", () => {
  const ir = nativeBodies().map((body) => irBodyFromWire({ messages: body.messages, tools: body.tools }));
  const scope = ir.at(-1).messages.findLast((message) => message.role === "scope_update");
  assert.equal(scope.blocks[0].type, "scope");
  assert.equal(Object.hasOwn(scope.blocks[0], "text"), false);
  assert.equal(nativeRequestChecks(ir).checks.latest_scope_reflects_exploration_grant, true);
  scope.provenance = "author";
  assert.equal(nativeRequestChecks(ir).checks.latest_scope_reflects_exploration_grant, false);
});

test("退役 provider_prompt 记录明确不可判定，不按旧 Chat 形状回退通过", () => {
  const records = [
    {
      provider_call_ref: "pcall-1",
      request_format: "provider_prompt/v1",
      request_body: {
        messages: [
          { role: "user", content: "【应用数据 · application_base】材料" },
          { role: "user", content: "作者" },
          { role: "assistant", tool_calls: [{ id: "call-1", function: { name: "judgment_decision" } }] },
        ],
        tools: [{ type: "function", function: { name: "judgment_decision" } }],
      },
    },
  ];
  const { checks, measured } = characterRequestChecks(records, { messages: [] });
  assert.equal(Object.values(checks).every(Boolean), false);
  assert.equal(measured.request_count, 1);
  assert.equal(measured.unreadable_request_count, 1);
});
