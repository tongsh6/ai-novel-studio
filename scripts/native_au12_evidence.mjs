// AU12 A 原生验收证据核验（外部 AX/CGEvent 驱动真实 Tauri 窗口）。
//
// 驱动：scripts/native_au12_drive.mjs。本文件只消费隔离批次证据：
// native-driver-ready.json / native-ui-complete.json / native-transport.jsonl /
// app-log / llm-calls / AX 文本截图 / 只读 SQLite；断言与浏览器 canonical 场景同源，
// 只把驱动面从 Chromium 换为原生窗口。产品代码不读取本文件。
//
// 模式：
//   prepare <dir>  通过产品 HTTP API 创建带立项字段的作品并标记最近打开
//   capture <dir> <checkpoint>  记录只读 DB 生产表计数（start/final）
//   verify <dir>   写 summary.json（surface=tauri, driver=ax-native-system-ui）
import { pathToFileURL } from "node:url";
import { AUTHORING_REQUEST_IR, requestFactsFromRecord } from "./lib/native_ui/authoring_request_facts.mjs";
import { assertCapturedNodes } from "./lib/native_ui/authoring_live_evidence.mjs";
import { isMainComposer } from "./lib/native_ui/input_target.mjs";
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import {
  all,
  assertCommonEvidence,
  assertProviderAndWire,
  axText,
  evidenceBoundary,
  productionTableCounts,
  read,
  rewrite,
  write,
  writeNativeSummary,
  withDb,
} from "./lib/native_ui/scenario_evidence.mjs";

const SLICE = "au12-correction-intent-roundtrip";
const FIELD = "main_goal";
const VALUE = "在巡检收网前拿到暗抽主账";
const TITLE = "主线目标";
const BODY = "让沈砚从被动卷入转向主动查账，在巡检收网前拿到暗抽主账。";
const USER_TEXT = "我想修订当前作品的立项设定，包括题材、核心卖点、目标读者和基调。请先生成一份待采纳的设定修订草稿，不要直接写入作品档案。";

async function createWork(dir, ready) {
  const nonce = Date.now();
  const title = `AU12原生修订作品-${nonce}`;
  const response = await fetch(`${ready.api_url}/api/works`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      title,
      genre: "赛博修仙",
      core_selling_point: `灵气账单追债-${nonce}`,
      target_reader: "喜欢设定驱动剧情的读者",
      tone_preference: "冷峻悬疑",
    }),
  });
  assert(response.ok, `创建作品失败: HTTP ${response.status}`);
  const body = await response.json();
  assert(body?.work?.id, "创建作品响应缺少 work id");
  return { workId: body.work.id, workTitle: String(body.work.title ?? title) };
}

export async function prepare(dir) {
  const ready = read(dir, "native-driver-ready.json");
  assert.equal(ready.slice_id, SLICE, "原生 ready.slice_id 与 AU12 场景不一致");
  assert.equal(ready.driver, "external-system-ui", "原生批次驱动标识错误");
  assert.equal(ready.browser_driver_started, false, "原生批次不得启动 Chromium");
  assert.equal(ready.provider, "slice_verify", "AU12 原生批次必须使用 slice_verify");

  const created = await createWork(dir, ready);

  const config = {
    slice_id: SLICE,
    provider: ready.provider,
    target: { work_id: created.workId, work_title: created.workTitle },
    user_text: USER_TEXT,
    expected: { field: FIELD, value: VALUE, title: TITLE, body: BODY },
    captures: ["01-workbench", "01b-goal-draft", "02-pending", "03-adopted-overview", "03b-fresh-session", "04-followup"],
    baseline: productionTableCounts(dir),
  };
  write(dir, "native-au12-config.json", config);
  return config;
}

export function capture(dir, checkpoint) {
  const config = read(dir, "native-au12-config.json");
  assert(checkpoint === "start" || checkpoint === "final" || config.captures.includes(checkpoint),
    `未知 AU12 原生 capture checkpoint: ${checkpoint}`);
  const counts = productionTableCounts(dir);
  const file = path.join(dir, "native-au12-db.json");
  const existing = fs.existsSync(file) ? JSON.parse(fs.readFileSync(file, "utf8")) : {};
  rewrite(dir, "native-au12-db.json", { ...existing, [checkpoint]: counts });
}

const latestLogs = (dir, sub) => {
  const base = path.join(dir, sub);
  if (!fs.existsSync(base)) return [];
  return fs.readdirSync(base).filter((name) => name.endsWith(".jsonl")).sort().flatMap((name) =>
    fs.readFileSync(path.join(base, name), "utf8").split("\n").filter(Boolean).map((line) => JSON.parse(line)));
};

const frameOf = (record) => Array.isArray(record?.frame) && record.frame.length >= 5 ? record.frame : null;

// The read must originate in this run and reach a later actual request.
// Historical proposal text and historical observations cannot prove current canon.
export function verifyCurrentProfileRead(records, { workId, sessionId, turnId, text, value, revision, submittedAt }) {
  const calls = records
    .filter(record => record.work_id === workId && record.session_id === sessionId &&
      record.request_body?.run?.parent_turn_ref === turnId)
    .map(record => ({ record, facts: requestFactsFromRecord(record) }));
  assert(calls.length >= 2, "采纳后任务未实际读档并继续");
  assert.equal(new Set(calls.map(({record}) => record.provider_call_ref)).size, calls.length,
    "后续调用身份重复");
  const runId = calls[0].facts.run?.run_id;
  assert(runId, "后续请求缺 run 身份");
  for (const { record, facts } of calls) {
    assert(facts.ok && facts.format === AUTHORING_REQUEST_IR && facts.run?.run_id === runId &&
      facts.run.work_id === workId && facts.run.session_id === sessionId &&
      record.provider_call_ref && record.provider_run_ref && Date.parse(record.ts) >= Date.parse(submittedAt),
      "后续实际请求身份、格式或时序不合格");
    assert.equal(facts.authorMessages.at(-1)?.text, text, "后续作者原话不一致");
    const scope = facts.scopeMessages.filter(message => !message.raw.session_history_run_id).at(-1);
    assert.equal(scope?.scopeContent?.facts?.work?.work_id, workId, "当前作品 scope 错绑");
    assert.equal(Number(scope?.scopeContent?.facts?.work?.version), revision, "当前作品版本不一致");
  }
  const observed = [];
  for (let i = 0; i < calls.length; i++) {
    const { record, facts } = calls[i];
    const lastAuthor = facts.authorMessages.at(-1)?.index;
    for (const result of facts.toolResults) {
      const b = result.raw;
      if (result.messageIndex <= lastAuthor || facts.messages[result.messageIndex]?.session_history_run_id ||
        facts.messages[result.messageIndex]?.role !== "tool" ||
        facts.messages[result.messageIndex]?.provenance !== "tool_result" ||
        b.type !== "observation" || b.status !== "ok" ||
        b.content?.tool !== "archive_read" || b.content?.query !== "profile" ||
        b.coverage?.work_id !== workId || b.coverage?.facet !== "profile" ||
        b.coverage?.summary?.offset !== 0 || b.next_offset !== null ||
        b.coverage?.summary?.returned_graphemes !== b.coverage?.summary?.total_graphemes ||
        !Number.isInteger(b.coverage?.summary?.returned_graphemes) ||
        !b.source_refs?.includes("archive:profile") ||
        !b.content?.summary?.split("\n").includes(`主线目标：${value}`) ||
        !b.content?.observation_ref) continue;
      const producer = calls.slice(0, i).find(({record: source}) =>
        source.response?.status === "ok" && source.response?.body?.tool_calls?.some(call =>
          call.id === b.call_id && call.name === "judgment_decision" &&
          call.arguments?.action === "explore" &&
          call.arguments?.explore_request?.tool === "archive_read" &&
          call.arguments?.explore_request?.query === "profile") &&
        facts.messageFacts.some(message => message.index > lastAuthor && message.index < result.messageIndex &&
          !message.raw.session_history_run_id && message.role === "assistant" && message.provenance === "model" &&
          message.raw.provider_call_ref === source.provider_call_ref &&
          message.raw.provider_run_ref === source.provider_run_ref &&
          message.toolCalls.some(call => call.callId === b.call_id && call.name === "judgment_decision" &&
            call.arguments?.explore_request?.tool === "archive_read" &&
            call.arguments?.explore_request?.query === "profile")));
      if (producer && record.response?.status === "ok" &&
        record.response?.body?.content?.includes(value)) {
        observed.push({ readCall: producer.record.provider_call_ref, consumeCall: record.provider_call_ref,
          observationRef: b.content.observation_ref, reply: record.response.body.content });
      }
    }
  }
  assert(observed.length > 0, "没有绑定本轮真实档案读取、当前权威值与后续回复的证据");
  return { runId, ...observed.at(-1) };
}

export function verify(dir) {
  const config = read(dir, "native-au12-config.json");
  const { ready, ui } = assertCommonEvidence(dir, {
    sliceId: SLICE,
    minScreenshots: 3,
    minimumWaits: 8,
    requiredKinds: ["input", "ack", "turn", "maintenance", "adoption"],
  });
  assert.equal(ready.slice_id, SLICE);
  const wire = assertProviderAndWire(dir, {
    minUserMessages: 1,
    minTurnResults: 2,
    minProviderStarts: 1,
  });

  const driver = read(dir, "native-au12-driver-log.json");
  const draftNodes = read(dir, "01b-goal-draft.ax.json");
  const draftCapture = assertCapturedNodes(dir, "01b-goal-draft", draftNodes, driver, { ready, ui });
  const submit = driver.log.find((entry) => entry.op === "step_begin" && entry.label === "submit_prepared_goal");
  assert(submit && draftCapture.at <= submit.at, "缺少提交前的真实目标草稿证据");
  assert(draftNodes.some((node) => isMainComposer(node) && node.value === config.user_text),
    "目标草稿未在真实输入框中完整展示");
  assert(axText(dir, "01b-goal-draft").includes("新讨论：编辑并发送后才会开始"), "缺少新讨论路由提示");
  const goalMessages = wire.userMessages.filter((record) => {
    const body = frameOf(record)?.[4] ?? {};
    return body.text === config.user_text && body.work_id === config.target.work_id;
  });
  assert.equal(goalMessages.length, 1, "目标只允许显式提交一次");
  const userMessage = goalMessages[0];
  assert(userMessage.at >= submit.at, "档案准备阶段错误发送了请求");
  assert.equal(frameOf(userMessage)[4].generate_micro_plan, false, "目标提交不得强制旧规划流程");

  const turnResult = wire.turnResults.find((record) => {
    const body = frameOf(record)?.[4] ?? {};
    const pending = body.adoption_state?.pending ?? [];
    return pending.some((entry) => entry.artifact_type === "work_skeleton_suggestion");
  });
  assert(turnResult, "未收到 pending work_skeleton_suggestion 的 turn_result");
  const turnBody = frameOf(turnResult)[4];
  const pending = (turnBody.adoption_state?.pending ?? []).find(
    (entry) => entry.artifact_type === "work_skeleton_suggestion");
  const item = pending?.payload?.items?.[0] ?? pending?.items?.[0] ?? null;
  assert.equal(item?.skeleton_field, config.expected.field, "pending skeleton_field 错误");
  assert.equal(item?.skeleton_value, config.expected.value, "pending skeleton_value 错误");
  assert.equal(String(item?.body ?? ""), config.expected.body, "pending body 与显式提案不一致");
  assert.equal(turnBody.truthfulness?.production_write_performed, false, "pending 轮直接写入作品");
  assert.equal(turnBody.frame_summary?.frame_type, "execution_candidate", "pending 帧类型错误");
  assert.equal(turnBody.orchestrator_decision?.decision_type, "exploration", "pending 决策类型错误");

  const actionResult = wire.wire.find((record) => {
    const frame = frameOf(record);
    return frame?.[0] !== undefined && frame?.[3] === "action_result" &&
      frame[4]?.status === "accepted" && frame[4]?.action_type === "adopt";
  });
  assert(actionResult, "缺少真实 accept action_result");

  const adoptedTurn = wire.turnResults.find((record) => {
    const body = frameOf(record)?.[4] ?? {};
    return body.truthfulness?.artifact_adopted === true;
  });
  assert(adoptedTurn, "缺少 artifact_adopted 的采纳 turn_result");

  const appRecords = latestLogs(dir, "app-log");
  const judgment = appRecords.find(
    (record) => record.event === "judgment.decided.done" && record.action === "work_profile_revision");
  assert(judgment, "app-log 缺少 work_profile_revision 判断决策");
  const adoption = appRecords.find(
    (record) => record.event === "adoption.evaluate.done" && record.decision_type === "adopt_tentative");
  assert(adoption, "app-log 缺少 adopt_tentative 采纳评估");

  const work = withDb(dir, (db) => all(db, "SELECT main_goal, revision FROM works WHERE id = ?",
    [config.target.work_id])[0]);
  assert(work, "隔离 DB 中作品不存在");
  assert.equal(String(work.main_goal ?? ""), config.expected.value, "采纳后 works.main_goal 未回写");
  assert(Number(work.revision) >= 2, "采纳后 works.revision 未递增");

  const leaked = withDb(dir, (db) => all(db,
    "SELECT id FROM memory_items WHERE work_id = ? AND (content LIKE ? OR summary LIKE ?)",
    [config.target.work_id, `%${config.expected.value}%`, `%${config.expected.title}%`]));
  assert.equal(leaked.length, 0, "立项修订采纳产生了 world_setting 记忆副作用");

  const axFinal = `${axText(dir, "03-adopted-overview")}\n${axText(dir, "02-pending")}`;
  assert(axFinal.includes(config.expected.value), "原生窗口概览未显示采纳后的 main_goal");
  assert(axFinal.includes("全书规划建议") || axFinal.includes("采纳为全书规划"),
    "原生窗口未显示 pending 候选/采纳动作");

  const followups = wire.userMessages.filter(record =>
    frameOf(record)?.[4]?.turn_id === driver.followup_turn_id &&
    frameOf(record)?.[4]?.work_id === config.target.work_id &&
    frameOf(record)?.[4]?.text === "请围绕刚刚修订的主线目标，继续推进下一段冲突。");
  assert.equal(followups.length, 1, "缺少唯一后续作者请求");
  const followup = followups[0], followupBody = frameOf(followup)[4];
  assert(followup.at >= adoptedTurn.at, "后续作者请求早于采纳");
  const sourceSessionId = frameOf(userMessage)[4].session_id;
  assert(followupBody.session_id && followupBody.session_id !== sourceSessionId &&
    followupBody.session_id === driver.followup_session_id, "采纳后必须从真实新会话验证权威值");
  const freshSession = appRecords.filter(record => record.event === "work_session.create.done" &&
    record.work_id === config.target.work_id && record.session_id === followupBody.session_id &&
    !record.source_session_ref && !record.source_turn_ref);
  assert.equal(freshSession.length, 1, "缺少同作品的新会话持久创建证据");
  const freshNodes = read(dir, "03b-fresh-session.ax.json");
  const freshCapture = assertCapturedNodes(dir, "03b-fresh-session", freshNodes, driver, { ready, ui });
  assert(freshCapture.at >= adoptedTurn.at && freshCapture.at <= followup.at, "新会话截图时序不合格");

  const consumed = verifyCurrentProfileRead(wire.llmRecords, {
    workId: config.target.work_id, sessionId: followupBody.session_id,
    turnId: followupBody.turn_id, text: followupBody.text,
    value: config.expected.value, revision: Number(work.revision), submittedAt: followup.at,
  });
  const delivered = wire.turnResults.find(record =>
    frameOf(record)?.[4]?.turn_id === followupBody.turn_id &&
    frameOf(record)?.[4]?.assistant_message?.text === consumed.reply);
  assert(delivered && frameOf(delivered)[4].truthfulness?.production_write_performed === false,
    "后续读档回复未实际交付或发生意外写入");
  assert(axText(dir, "04-followup").includes(consumed.reply), "真实窗口未呈现已求证的回复");

  const baseline = config.baseline ?? {};
  const finalCounts = productionTableCounts(dir);
  const newTabes = Object.keys(baseline).filter((table) =>
    (finalCounts[table] ?? 0) < (baseline[table] ?? 0));
  assert.equal(newTabes.length, 0, `生产表计数回退: ${newTabes.join(",")}`);

  const checks = {
    real_tauri_window_launched: ui.driver === "ax-native-system-ui" && ready.browser_driver_started === false,
    profile_correction_sent_from_visible_action: Boolean(userMessage),
    explicit_field_proposal_pending: Boolean(pending && item),
    no_direct_production_write_before_accept: turnBody.truthfulness?.production_write_performed === false,
    real_accept_action_resolved: Boolean(actionResult && adoptedTurn),
    works_main_goal_written_only: String(work.main_goal ?? "") === config.expected.value,
    revision_incremented: Number(work.revision) >= 2,
    no_world_setting_memory_side_effect: leaked.length === 0,
    archive_overview_shows_adopted_value: axFinal.includes(config.expected.value),
    draft_prepared_before_explicit_submit: draftCapture.at <= submit.at && userMessage.at >= submit.at,
    fresh_session_authoritative_read: freshSession.length === 1 && sourceSessionId !== followupBody.session_id,
    adopted_value_enters_model_request: Boolean(consumed.readCall && consumed.consumeCall && delivered),
    no_production_table_regression: newTabes.length === 0,
  };
  const summary = writeNativeSummary(dir, {
    sliceId: SLICE,
    checks,
    measured: {
      work_id: config.target.work_id,
      work_title: config.target.work_title,
      turn_id: frameOf(turnResult)[4]?.turn_id,
      adopted_turn_id: frameOf(adoptedTurn)[4]?.turn_id,
      pending_field: item?.skeleton_field,
      pending_value: item?.skeleton_value,
      works_main_goal: work.main_goal,
      works_revision: Number(work.revision),
      current_profile_read: consumed,
      driver: ui.driver,
      surface: "tauri",
    },
    extra: {
      behavior: {
        name: "work_profile_correction_explicit_field_proposal_adopted_into_works",
        assertions: Object.keys(checks).filter((key) => checks[key]),
      },
      turn_ids: [frameOf(turnResult)[4]?.turn_id, frameOf(adoptedTurn)[4]?.turn_id].filter(Boolean),
      key_events: ["channel.user_message.start", "judgment.decided.done",
        "channel.author_action.start", "adoption.evaluate.start", "adoption.evaluate.done",
        "channel.author_action.done", "channel.user_message.done"],
      evidence_boundary: evidenceBoundary(),
    },
  });
  assert.equal(summary.all_checks_passed, true, `AU12 原生断言失败: ${JSON.stringify(checks)}`);
  return summary;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [mode, dir, extra] = process.argv.slice(2);
  if (!dir) throw new Error("usage: node scripts/native_au12_evidence.mjs <prepare|capture|verify> <dir> [checkpoint]");
  if (mode === "prepare") await prepare(dir);
  else if (mode === "capture") capture(dir, extra);
  else if (mode === "verify") verify(dir);
  else throw new Error(`unknown mode: ${mode}`);
}
