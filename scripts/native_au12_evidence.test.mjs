import assert from "node:assert/strict";
import test from "node:test";
import { AUTHORING_REQUEST_IR } from "./lib/native_ui/authoring_request_facts.mjs";
import { verifyCurrentProfileRead } from "./native_au12_evidence.mjs";

const expected = {
  workId: "work-a",
  sessionId: "session-a",
  turnId: "followup-a",
  text: "请围绕刚刚修订的主线目标，继续推进下一段冲突。",
  value: "夺回矿脉",
  revision: 2,
  submittedAt: "2026-12-01T12:00:00Z",
};

function fixture() {
  const run = { run_id: "run-a", parent_turn_ref: expected.turnId,
    work_id: expected.workId, session_id: expected.sessionId };
  const args = { action: "explore", explore_request: { tool: "archive_read", query: "profile" } };
  const scope = { role: "scope_update", provenance: "application", versions: { work: 2 },
    source_refs: [], blocks: [{ type: "scope", content: { facts: { work: { work_id: expected.workId, version: 2 } } } }] };
  const author = { role: "user", provenance: "author", blocks: [{ type: "text", text: expected.text }] };
  const read = { role: "assistant", provenance: "model", provider_call_ref: "pcall-read",
    provider_run_ref: "prun-read",
    blocks: [{ type: "tool_call", call_id: "read-1", name: "judgment_decision", arguments: args }] };
  const observation = { role: "tool", provenance: "tool_result", blocks: [{
    type: "observation", status: "ok", call_id: "read-1", source_refs: ["archive:profile"],
    coverage: { work_id: expected.workId, facet: "profile",
      summary: { offset: 0, returned_graphemes: 10, total_graphemes: 10 } },
    next_offset: null,
    content: { tool: "archive_read", query: "profile", summary: "主线目标：夺回矿脉", observation_ref: "observation:read-1" },
  }] };
  const record = (id, messages, body) => ({
    request_format: AUTHORING_REQUEST_IR,
    work_id: expected.workId, session_id: expected.sessionId,
    provider_call_ref: "pcall-" + id, provider_run_ref: "prun-" + id,
    ts: "2026-12-01T12:00:01Z",
    request_body: { ir_version: AUTHORING_REQUEST_IR, run, messages, tools: [] },
    response: { status: "ok", body },
  });
  return structuredClone([
    record("read", [scope, author], { content: "", tool_calls: [{ id: "read-1", name: "judgment_decision", arguments: args }] }),
    record("consume", [scope, author, read, observation], { content: "已查阅：夺回矿脉。", tool_calls: [] }),
  ]);
}

test("AU12 正例：本轮真实读档结果进入后续实际模型请求", () => {
  assert.deepEqual(verifyCurrentProfileRead(fixture(), expected), {
    runId: "run-a", readCall: "pcall-read", consumeCall: "pcall-consume",
    observationRef: "observation:read-1", reply: "已查阅：夺回矿脉。",
  });
});

for (const [name, mutate] of [
  ["只有历史提案或正文回显，没有真实读档", r => { r[1].request_body.messages.pop(); }],
  ["历史观察在作者输入之前", r => {
    const messages = r[1].request_body.messages;
    messages.splice(1, 0, messages.pop());
  }],
  ["观察标记为历史 run", r => { r[1].request_body.messages.at(-1).session_history_run_id = "old-run"; }],
  ["错误作品的观察", r => { r[1].request_body.messages.at(-1).blocks[0].coverage.work_id = "other"; }],
  ["观察过期", r => { r[1].request_body.messages.at(-1).blocks[0].status = "stale"; }],
  ["错误版本", r => { r[1].request_body.messages[0].blocks[0].content.facts.work.version = 1; }],
  ["只有旧值", r => { r[1].request_body.messages.at(-1).blocks[0].content.summary = "主线目标：离开矿区"; }],
  ["不完整读取", r => { r[1].request_body.messages.at(-1).blocks[0].coverage.summary.total_graphemes = 100; }],
  ["调用 ID 错绑", r => { r[1].request_body.messages.at(-1).blocks[0].call_id = "wrong"; }],
  ["伪造 assistant 调用", r => { r[1].request_body.messages[2].provider_call_ref = "other"; }],
  ["缺少实际 provider 探索响应", r => { r[0].response.body.tool_calls = []; }],
  ["后续回复未消费目标", r => { r[1].response.body.content = "泛化回复。"; }],
  ["跨会话", r => { r[1].session_id = "other-session"; }],
]) {
  test("AU12 拒绝：" + name, () => {
    const records = fixture();
    mutate(records);
    assert.throws(() => verifyCurrentProfileRead(records, expected));
  });
}
