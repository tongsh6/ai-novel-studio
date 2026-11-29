// B26 核验器的真实 CLI/loopback HTTP 边界。输入全部为 owned test_env 内合成证据，
// 不启动产品、UI 或模型，不访问作者数据库；通过仅代表核验器回归通过。
// 每例独立物化文件，异步 runInScope 保持 HTTP 可响应并负责子进程登记、超时和收口。
import assert from "node:assert/strict";
import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { openTestRunScope, runInScope } from "./lib/test_env.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..");
const CHECKER = path.join(HERE, "native_question_evidence_check.mjs");
const READY_AT = "2026-11-02T02:00:00.000Z";
const WORK = "synthetic-question-work";
const SESSION = "synthetic-question-session";
const TOPIC = "workspace:" + WORK;

let runScope;
test.before(() => {
  runScope = openTestRunScope();
});
test.after(() => {
  runScope?.close();
});

function fixtureData() {
  const roundtrips = ["choice", "free_text", "free_text_options"].map((id) => ({
    reply_kind: id === "choice" ? "choice" : "free_text",
    run_id: "run-" + id,
    question_ref: "question-" + id,
    action_id: "action-" + id,
    submission_id: "submission-" + id,
    option_count: id === "free_text" ? 0 : 1,
    answer_text: id === "choice" ? "追查信件的来源" : " 保留原始空白。\n另补一条线索。 ",
  }));
  const transcript = [];
  const wire = [];
  const records = [];
  for (const [index, round] of roundtrips.entries()) {
    const sourceTurn = "turn-" + round.run_id;
    const at = (offset) => new Date(Date.parse(READY_AT) + index * 10_000 + offset).toISOString();
    const sourceAction = {
      action_id: round.action_id,
      action_type: "author_choice",
      target_ref: round.run_id,
      source_turn_ref: sourceTurn,
      response_kind: round.reply_kind,
      label: round.reply_kind === "choice" ? round.answer_text : "补充说明",
      candidate_ref: round.reply_kind === "choice" ? "choice-1" : null,
      idempotency_key: "reply-key-" + round.reply_kind,
      enabled: false,
      question_ref: round.question_ref,
      expected_goal_version: 1,
    };
    transcript.push({
      id: "question-row-" + round.run_id,
      role: "assistant",
      agent_run_id: round.run_id,
      turn_result: {
        status: round.reply_kind === "choice" ? "needs_selection" : "needs_clarification",
        turn_id: sourceTurn,
        author_question: {
          question_ref: round.question_ref,
          source_turn_ref: sourceTurn,
          run_id: round.run_id,
          goal_version: 1,
          status: "answered",
          options: round.option_count > 0 ? [{label:"追查信件的来源",value:"choice-1"}] : [],
          submission_id: round.submission_id,
        },
        available_actions: [sourceAction],
      },
    }, {
      id: "reply-row-" + round.run_id,
      role: "user",
      submission_id: round.submission_id,
      agent_run_id: round.run_id,
      text: round.answer_text,
      inserted_at: at(1_001),
    });
    const action = {
      ...sourceAction,
      enabled: true,
      payload: {
        question_ref: sourceAction.question_ref,
        expected_goal_version: sourceAction.expected_goal_version,
        submission_id: round.submission_id,
        ...(round.reply_kind === "free_text" ? { text: round.answer_text } : {}),
      },
    };
    const requestRef = String(index + 2);
    wire.push(
      {
        at: at(1_000),
        direction: "sent",
        frame: ["1", requestRef, TOPIC, "author_action", {
          work_id: WORK, session_id: SESSION, action,
        }],
      },
      {
        at: at(1_001),
        direction: "received",
        frame: ["1", requestRef, TOPIC, "phx_reply", {
          status: "ok",
          response: {
            received: true, status: "accepted", duplicate: false, action_id: round.action_id,
            submission_id: round.submission_id, run_id: round.run_id, goal_version: 2,
          },
        }],
      },
      {
        at: at(2_000),
        direction: "received",
        frame: [null, null, TOPIC, "agent_run_state", {
          run_id: round.run_id, parent_turn_ref: sourceTurn, status: "completed",
          goal: { text: round.answer_text, version: 2 },
          consumed_budget: { provider_calls: 2, tool_calls: 0 },
        }],
      },
    );
    records.push({
      event: "channel.author_action.done",
      action_id: round.action_id,
      target_ref: round.run_id,
      action_status: "accepted",
    });
  }
  const outbox = (round, action, turnId=round.submission_id) => ({
    work_id:WORK, session_id:SESSION, turn_id:turnId, command:"author_choice",
    run_id:round.run_id, text:round.answer_text, author_action:structuredClone(action),
  });
  const replayRound=roundtrips[2], first=wire[6], lostReply=wire[7];
  lostReply.dropped=true;
  wire[8].dropped=true;
  const resend=structuredClone(first);
  resend.at="2026-11-02T02:00:30.000Z";
  resend.frame[0]="new-join";
  resend.frame[1]="replay-request";
  const reply=structuredClone(lostReply);
  reply.at="2026-11-02T02:00:30.001Z";
  reply.dropped=false;
  reply.frame[0]=resend.frame[0];
  reply.frame[1]=resend.frame[1];
  reply.frame[4].response.duplicate=true;
  reply.frame[4].response.agent_run_state={status:"completed"};
  wire.push({at:lostReply.at,fault:"author_ack_lost_until_close",submission_id:replayRound.submission_id,response:structuredClone(lostReply.frame[4])},resend,reply);
  const transportReplay={submission_id:replayRound.submission_id,
    outbox_before:outbox(replayRound,first.frame[4].action),previous_pid:100,current_pid:200};
  const negative=structuredClone(wire[0]);
  negative.at="2026-11-02T02:00:00.100Z";
  negative.frame[1]="rejected-request";
  negative.frame[4].action.payload.submission_id="submission-rejected";
  negative.forwarded=false;
  const upstream=structuredClone(negative.frame);
  upstream[4].action.target_ref=roundtrips[1].run_id;
  const rejectedOutbox={...outbox(roundtrips[0],negative.frame[4].action,"submission-rejected"),
    delivery_status:"rejected",rejection_reason:"source_binding_mismatch"};
  wire.push(negative,
    {at:negative.at,fault:"tampered_source_binding",submission_id:"submission-rejected",upstream_frame:upstream},
    {at:"2026-11-02T02:00:00.101Z",direction:"received",frame:["1","rejected-request",TOPIC,"phx_reply",
      {status:"error",response:{submission_id:"submission-rejected",reason:"source_binding_mismatch"}}]});
  const crossRunRejection={submission_id:"submission-rejected",source_run_id:roundtrips[0].run_id,
    question_ref:roundtrips[0].question_ref,target_run_id:roundtrips[1].run_id,other_question_ref:roundtrips[1].question_ref,
    rejected_outbox:structuredClone(rejectedOutbox)};
  wire.push({ at:"2026-11-02T02:00:35.000Z", direction:"received",
    frame:[null,null,TOPIC,"turn_result",{truthfulness:{production_write_performed:false}}] });
  const open = transcript.filter(row => row.turn_result?.author_question).slice(0,2).map(row => {
    const result = structuredClone(row.turn_result);
    result.author_question.status = "open";
    delete result.author_question.submission_id;
    return result;
  });
  const paged = { transcript: [], open_author_question_turn_results: open };
  for (let i=1;i<=16;i++) transcript.push(
    {id:"page-user-"+i, role:"user",agent_run_id:"page-run-"+i,text:"分页讨论 "+i},
    {id:"page-assistant-"+i,role:"assistant",agent_run_id:"page-run-"+i,turn_result:{status:"completed",available_actions:[]}},
  );
  const blank = { start_at:"2026-11-02T02:00:40.000Z",end_at:"2026-11-02T02:00:41.000Z",whitespace:"   ",
    empty_ax:"blank-empty.ax.json",whitespace_ax:"blank-whitespace.ax.json" };
  const blankNodes = value => [
    {role:"AXButton",title:"回答并继续",enabled:false,frame:[1,1,100,30]},
    {role:"AXTextField",desc:"回答当前问题",value,enabled:true,frame:[1,1,100,30]},
  ];
  return {
    ready: {
      driver: "external-system-ui", browser_driver_started: false,
      run_ref: "synthetic-question-batch", ready_at: READY_AT,
      bundle_identifier:"com.ai-novel-studio.app", desktop_profile:"b26-native-900001",
    },
    evidence: {
      harness_run_ref: "synthetic-question-batch",
      driver: "ax-native-system-ui", app_bundle: "com.ai-novel-studio.app",
      work_id: WORK, session_id: SESSION, roundtrips, screenshots: ["shot.png"],
      blank_reply: true, paged_question_refs: roundtrips.slice(0,2).map(r => r.question_ref),
      transport_replay:transportReplay,cross_run_rejection:crossRunRejection,
    },
    snapshot: {
      transcript, transcript_page: { has_more_before: false },
      open_author_question_turn_results: [],
    },
    paged, afterOlder:{open_author_question_turn_results:[open[1]]}, blank,
    beforeRejected:structuredClone(paged),rejected:structuredClone(paged),rejectedOutbox,
    replayNodes:[{role:"AXStaticText",value:replayRound.answer_text,frame:[1,1,100,30]}],
    emptyNodes:blankNodes(""), whitespaceNodes:blankNodes("   "),
    wire,
    records,
  };
}

function writeJson(file, value) {
  fs.writeFileSync(file, JSON.stringify(value, null, 2));
}

async function runFixture(t, mutate = () => {}) {
  const dir = fs.mkdtempSync(path.join(runScope.workDir, "question-checker-"));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  const data = fixtureData();
  mutate(data);
  const requests = [];
  const route = "/api/works/" + WORK + "/sessions/" + SESSION;
  const server = http.createServer((request, response) => {
    requests.push({ method: request.method, url: request.url });
    response.setHeader("content-type", "application/json");
    if (request.method !== "GET" || request.url !== route) {
      response.writeHead(404).end(JSON.stringify({ error: "unknown synthetic route" }));
      return;
    }
    response.end(JSON.stringify(data.snapshot));
  });
  await new Promise((resolve, reject) => {
    server.once("error", reject);
    server.listen(0, "127.0.0.1", resolve);
  });
  t.after(async () => {
    server.closeAllConnections();
    await new Promise((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
  });
  data.ready.api_url = "http://127.0.0.1:" + server.address().port;
  writeJson(path.join(dir, "native-driver-ready.json"), data.ready);
  writeJson(path.join(dir, "b26-native-driver-log.json"), data.evidence);
  writeJson(path.join(dir,"native-paged-session.json"),data.paged);
  writeJson(path.join(dir,"b26-other-question-after-answer.json"),data.afterOlder);
  writeJson(path.join(dir,"blank-reply-window.json"),data.blank);
  writeJson(path.join(dir,"blank-empty.ax.json"),data.emptyNodes);
  writeJson(path.join(dir,"blank-whitespace.ax.json"),data.whitespaceNodes);
  writeJson(path.join(dir,"native-before-rejected-session.json"),data.beforeRejected);
  writeJson(path.join(dir,"native-rejected-session.json"),data.rejected);
  writeJson(path.join(dir,"replay-visible-once.ax.json"),data.replayNodes);
  const profile=path.join(dir,"Library","Application Support",data.ready.bundle_identifier,
    "profiles",data.ready.desktop_profile,"message-outbox",WORK,SESSION);
  fs.mkdirSync(profile,{recursive:true});
  writeJson(path.join(profile,"submission-rejected.json"),data.rejectedOutbox);

  writeJson(path.join(dir, "native-ui-complete.json"), {
    harness_run_ref: data.evidence.harness_run_ref, driver: data.evidence.driver,
    app_bundle: data.evidence.app_bundle, screenshots: data.evidence.screenshots,
    scope: "b26-author-question-roundtrip",
  });
  // 合成图片仅服务文件/魔数判据，不能充当真实窗口截图。
  fs.writeFileSync(path.join(dir, "shot.png"), Buffer.from("89504e470d0a1a0a", "hex"));
  fs.writeFileSync(path.join(dir, "native-transport.jsonl"),
    data.wire.map(row => JSON.stringify(row)).join("\n") + "\n");
  const logsDir = path.join(dir, "app-log");
  fs.mkdirSync(logsDir);
  fs.writeFileSync(path.join(logsDir, "question.jsonl"),
    data.records.map(row => JSON.stringify(row)).join("\n") + "\n");
  const result = await runInScope(runScope, process.execPath, [CHECKER, dir, logsDir], {
    cwd: ROOT, timeoutMs: 15_000, stdio: ["ignore", "pipe", "pipe"], env: { HOME: dir },
  });
  return { dir, data, requests, result };
}

test("合成 B26 CLI 正例按真实动作、持久字节与回复后 completed 生成 summary", async (t) => {
  const { dir, data, requests, result } = await runFixture(t);
  assert.equal(result.exitCode, 0, result.stderr);
  assert.equal(result.child_exit_code, 0);
  assert.equal(result.timed_out, false);
  assert.deepEqual(requests, [{ method: "GET", url: "/api/works/" + WORK + "/sessions/" + SESSION }]);
  const summary = JSON.parse(fs.readFileSync(path.join(dir, "summary.json"), "utf8"));
  assert.equal(summary.slice_id, "b26-author-question-roundtrip");
  assert.equal(summary.harness_run_ref, data.ready.run_ref);
  assert.equal(summary.work_id, WORK);
  assert.equal(summary.session_id, SESSION);
  assert.deepEqual(summary.roundtrips, data.evidence.roundtrips);
  assert(summary.assertions.includes("reply_run_completed_after_submission"));
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(dir, "verified-session.json"), "utf8")),
    data.snapshot);
});

test("普通回复按实际 source goal 递增，不把 completed 固定到 version 2", async (t) => {
  const { dir, result } = await runFixture(t, (data) => {
    const source = data.snapshot.transcript[0].turn_result;
    source.author_question.goal_version = 3;
    source.available_actions[0].expected_goal_version = 3;
    data.wire[0].frame[4].action.payload.expected_goal_version = 3;
    data.wire[1].frame[4].response.goal_version = 4;
    data.wire[2].frame[4].goal.version = 4;
  });
  assert.equal(result.exitCode, 0, result.stderr);
  assert(fs.existsSync(path.join(dir, "summary.json")));
});

test("同 submission 的真实 ACK 丢失重传复用首次有效回复和一次持久输入", async (t) => {
  const { dir, result } = await runFixture(t);
  assert.equal(result.exitCode, 0, result.stderr);
  const summary = JSON.parse(fs.readFileSync(path.join(dir, "summary.json"), "utf8"));
  assert(summary.assertions.includes("native_ack_loss_same_submission_replayed_once"));
  assert(summary.assertions.includes("native_older_answer_preserves_other_open_question"));
  assert(summary.assertions.includes("native_cross_run_rejection_preserves_source_question"));
});

const invalidCases = [
  ["缺回执重传", data=>{delete data.evidence.transport_replay;}],
  ["缺错绑反例", data=>{delete data.evidence.cross_run_rejection;}],
  ["重传修改源动作", data=>{data.wire.find(r=>r.frame?.[1]==="replay-request" && r.direction==="sent").frame[4].action.payload.text="changed";}],
  ["重传不是 duplicate", data=>{data.wire.find(r=>r.frame?.[1]==="replay-request" && r.direction==="received").frame[4].response.duplicate=false;}],
  ["重传推进了第二次版本", data=>{data.wire.find(r=>r.frame?.[1]==="replay-request" && r.direction==="received").frame[4].response.goal_version=3;}],
  ["重传后未真正重开", data=>{data.evidence.transport_replay.current_pid=data.evidence.transport_replay.previous_pid;}],
  ["Outbox 原始动作不同", data=>{data.evidence.transport_replay.outbox_before.author_action.payload.text="changed";}],
  ["重开后回复未进入视口", data=>{ data.replayNodes[0].frame[1]=-173; }],
  ["重开后显示重复", data=>{data.replayNodes.push(structuredClone(data.replayNodes[0]));}],
  ["错绑改变另一问题版本", data=>{data.rejected.open_author_question_turn_results[1].author_question.goal_version++;}],
  ["错绑实际未篡改 run", data=>{data.wire.find(r=>r.fault==="tampered_source_binding").upstream_frame[4].action.target_ref=data.evidence.cross_run_rejection.source_run_id;}],
  ["拒绝回复未原样留存", data=>{data.rejectedOutbox.text="changed";}],

  ["问题回答触发正式写入", data => { data.wire.at(-1).frame[4].truthfulness.production_write_performed = true; }],
  ["缺第三种回答", data => { data.evidence.roundtrips.pop(); }],
  ["空白发送按钮仍可用", data => { data.whitespaceNodes[0].enabled = true; }],
  ["较新问题版本被推进", data => { data.afterOlder.open_author_question_turn_results = structuredClone(data.afterOlder.open_author_question_turn_results); data.afterOlder.open_author_question_turn_results[0].author_question.goal_version = 2; }],
  ["分页恢复仍包含原问题正文", data => { data.paged.transcript.push(data.snapshot.transcript[0]); }],
  ["无截图", data => { data.evidence.screenshots = []; }],
  ["仍 awaiting_author", data => { data.wire[2].frame[4].status = "awaiting_author"; }],
  ["只有回复前旧 completed", data => {
    const previous = data.wire.splice(2, 1)[0];
    previous.at = READY_AT;
    data.wire.unshift(previous);
  }],
  ["completed 后最后状态又等待作者", data => {
    const latest = structuredClone(data.wire[2]);
    latest.at = "2026-11-02T02:00:30.000Z";
    latest.frame[4].status = "awaiting_author";
    data.wire.push(latest);
  }],
  ["其他 run 的 completed", data => { data.wire[2].frame[4].run_id = "unrelated-run"; }],
  ["只有发送方向终态", data => { data.wire[2].direction = "sent"; }],
  ["终态已 dropped", data => { data.wire[2].dropped = true; }],
  ["其他 topic 的 completed", data => { data.wire[2].frame[2] = "workspace:other"; }],
  ["completed 未消费本次目标版本", data => { data.wire[2].frame[4].goal.version = 1; }],
  ["缺真实 author_action", data => { data.wire.shift(); }],
  ["发送的作者动作已 dropped", data => { data.wire[0].dropped = true; }],
  ["持久输入早于本次发送", data => { data.snapshot.transcript[1].inserted_at = READY_AT; }],
  ["源问题由其他 submission 回答", data => {
    data.snapshot.transcript[0].turn_result.author_question.submission_id = "unrelated-submission";
  }],
  ["author_action 属于其他 submission", data => {
    data.wire[0].frame[4].action.payload.submission_id = "unrelated-submission";
  }],
  ["重复同一次回复冒充两种回答", data => {
    data.evidence.roundtrips[1] = { ...data.evidence.roundtrips[0], reply_kind: "free_text" };
  }],
  ["round 自报的回答类型与源动作相反", data => {
    data.evidence.roundtrips[0].reply_kind = "free_text";
    data.evidence.roundtrips[1].reply_kind = "choice";
  }],
  ["自由回复帧改写原文字节", data => {
    data.wire[3].frame[4].action.payload.text = "改写后的内容";
  }],
  ["选项回复使用其他 candidate", data => {
    data.wire[0].frame[4].action.candidate_ref = "unrelated-candidate";
  }],
  ["作者动作目标版本不属于源问题", data => {
    data.snapshot.transcript[0].turn_result.author_question.goal_version = 2;
  }],
];

for (const [label, mutate] of invalidCases) {
  test("合成 B26 CLI 拒绝" + label + "且不产出成功 summary", async (t) => {
    const { dir, result } = await runFixture(t, mutate);
    assert.equal(result.exitCode, 1, result.stderr);
    assert.equal(result.child_exit_code, 1);
    assert.equal(result.timed_out, false);
    assert.equal(result.tree_error, undefined);
    assert.match(result.stderr, /AssertionError/);
    assert.equal(fs.existsSync(path.join(dir, "summary.json")), false);
    assert.equal(fs.existsSync(path.join(dir, "verified-session.json")), false);
  });
}
