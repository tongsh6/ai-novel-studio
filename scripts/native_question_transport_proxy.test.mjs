import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import http from "node:http";
import os from "node:os";
import path from "node:path";
import zlib from "node:zlib";
import {
  CHANNEL_FAULT_EVENTS,
  MAX_CHANNEL_DELAY_MS,
  channelErrorReply,
  consumeChannelFault,
  createQuestionTransportProxy,
} from "./native_question_transport_proxy.mjs";
import { MAX_HTTP_CAPTURE_BYTES } from "./lib/native_ui/native_http_evidence.mjs";
import { WebSocket, WebSocketServer } from "./lib/native_ui/ws_minimal.mjs";

const frame = (ref, event = "get_toc") => [null, ref, "workspace:test", event, { work_id: "work-1" }];

test("channel error 按事件消费一次，后续调用自动恢复", () => {
  const control = { channel_faults: { get_toc: { mode: "error", count: 1 } } };
  assert.deepEqual(consumeChannelFault(control, "get_toc"), { mode: "error", count: 1 });
  assert.equal(consumeChannelFault(control, "get_toc"), null);
  assert.equal(consumeChannelFault(control, "get_chapter_content"), null);
  assert.deepEqual(control, {});
});

test("channel count 递减且不影响其他规则和控制字段", () => {
  const control = {
    keep: true,
    channel_faults: {
      get_toc: { mode: "error", count: 2 },
      get_chapter_content: { mode: "delay", count: 1, delay_ms: 0 },
    },
  };
  assert.deepEqual(consumeChannelFault(control, "get_toc"), { mode: "error", count: 2 });
  assert.deepEqual(control.channel_faults.get_toc, { mode: "error", count: 1 });
  assert.deepEqual(control.channel_faults.get_chapter_content, { mode: "delay", count: 1, delay_ms: 0 });
  assert.equal(control.keep, true);
  consumeChannelFault(control, "get_chapter_content");
  assert.deepEqual(Object.keys(control.channel_faults), ["get_toc"]);
});

test("channel count 上限 10 是合法一次性规则", () => {
  const control = { channel_faults: { get_toc: { mode: "error", count: 10 } } };
  assert.equal(consumeChannelFault(control, "get_toc").count, 10);
  assert.equal(control.channel_faults.get_toc.count, 9);
});

test("channel delay 必须有界，非法事件、模式和数值不能进入代理", () => {
  for (const delay_ms of [0, MAX_CHANNEL_DELAY_MS]) {
    const control = { channel_faults: { get_chapter_content: { mode: "delay", count: 1, delay_ms } } };
    assert.equal(consumeChannelFault(control, "get_chapter_content").delay_ms, delay_ms);
  }
  for (const faults of [
    { user_message: { mode: "error", count: 1 } },
    { get_toc: { mode: "drop", count: 1 } },
    { get_toc: { mode: "delay", count: 1, delay_ms: -1 } },
    { get_toc: { mode: "delay", count: 1, delay_ms: 1.5 } },
    { get_toc: { mode: "delay", count: 1, delay_ms: MAX_CHANNEL_DELAY_MS + 1 } },
    { get_toc: { mode: "error", count: 0 } },
    { get_toc: { mode: "error", count: -1 } },
    { get_toc: { mode: "error", count: 1.5 } },
    { get_toc: { mode: "error", count: 11 } },
  ]) {
    assert.throws(() => consumeChannelFault({ channel_faults: faults }, Object.keys(faults)[0]));
  }
  const errorWithUnusedDelay = { channel_faults: { get_toc: { mode: "error", count: 1, delay_ms: -1 } } };
  assert.equal(consumeChannelFault(errorWithUnusedDelay, "get_toc").mode, "error");
  assert.deepEqual([...CHANNEL_FAULT_EVENTS].sort(), ["get_chapter_content", "get_toc"]);
});

test("channel error reply 复用完整 frame 身份并返回可判读的 error", () => {
  assert.deepEqual(channelErrorReply(frame("ref-7", "get_chapter_content")), [
    null,
    "ref-7",
    "workspace:test",
    "phx_reply",
    { status: "error", response: { reason: "external_channel_fault", event: "get_chapter_content" } },
  ]);
});

async function listen(server) {
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  return server.address().port;
}

async function proxyFixture(t, onFrame = null) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "au08-channel-proxy-"));
  const seen = [];
  const upstream = http.createServer();
  const socketServer = new WebSocketServer({ noServer: true });
  upstream.on("upgrade", (request, socket, head) => {
    socketServer.handleUpgrade(request, socket, head, (client) => {
      client.on("message", (data) => {
        const received = JSON.parse(data.toString());
        seen.push(received);
        if (onFrame) return onFrame(client);
        client.send(JSON.stringify([
          received[0],
          received[1],
          received[2],
          "phx_reply",
          { status: "ok", response: { event: received[3] } },
        ]));
      });
    });
  });
  const upstreamPort = await listen(upstream);
  const controlPath = path.join(dir, "transport-control.json");
  const logPath = path.join(dir, "native-transport.jsonl");
  const proxy = createQuestionTransportProxy({
    target: `http://127.0.0.1:${upstreamPort}`,
    controlPath,
    logPath,
  });
  const proxyPort = await listen(proxy.server);
  t.after(async () => {
    proxy.close();
    socketServer.close();
    upstream.close();
    fs.rmSync(dir, { recursive: true, force: true });
  });
  return {
    controlPath,
    logPath,
    proxyPort,
    seen,
    writeControl(value) {
      fs.writeFileSync(controlPath, JSON.stringify(value));
    },
  };
}

for (const [name, expected, close] of [
  ["abrupt", [1006, ""], peer => peer.terminate()],
  ["empty close", [1005, ""], peer => peer.close(1005)],
  ["restarting", [1012, "后端换代"], peer => peer.close(1012, "后端换代")],
  ["normal", [1000, "完成"], peer => peer.close(1000, "完成")],
]) {
  test("真实上游 WebSocket 关闭事实到达客户端：" + name, {timeout:5000}, async t => {
    const proxy = await proxyFixture(t,close);
    const socket = new WebSocket(`ws://127.0.0.1:${proxy.proxyPort}/socket/websocket`);
    const closed = new Promise((resolve,reject) => {
      socket.once("error",reject);
      socket.once("close",(code,reason)=>resolve([code,reason]));
    });
    socket.once("open",()=>socket.send(JSON.stringify(frame("close"))));
    assert.deepEqual(await closed,expected);
  });
}

function request(port, outbound) {
  return new Promise((resolve, reject) => {
    const client = new WebSocket(`ws://127.0.0.1:${port}/socket/websocket`);
    const timer = setTimeout(() => {
      client.terminate();
      reject(new Error("proxy response timeout"));
    }, 3_000);
    client.on("open", () => client.send(JSON.stringify(outbound)));
    client.on("message", (data) => {
      clearTimeout(timer);
      client.close();
      resolve(JSON.parse(data.toString()));
    });
    client.on("error", (error) => {
      clearTimeout(timer);
      reject(error);
    });
  });
}

test("真实 WS 代理：error 不到上游，下一同事件请求恢复真实响应", async (t) => {
  const fixture = await proxyFixture(t);
  fixture.writeControl({ channel_faults: { get_toc: { mode: "error", count: 1 } } });

  const rejected = await request(fixture.proxyPort, frame("ref-error"));
  assert.equal(rejected[4].status, "error");
  assert.equal(rejected[4].response.reason, "external_channel_fault");
  assert.equal(fixture.seen.length, 0);

  const recovered = await request(fixture.proxyPort, frame("ref-recovered"));
  assert.equal(recovered[4].status, "ok");
  assert.equal(fixture.seen.length, 1);
  assert.equal(fixture.seen[0][1], "ref-recovered");

  const logs = fs.readFileSync(fixture.logPath, "utf8").trim().split("\n").map(JSON.parse);
  assert(logs.some((entry) =>
    entry.fault === "channel_error_injected" &&
    entry.ref === "ref-error" && entry.event === "get_toc" && entry.mode === "error" && entry.count === 1));
  assert(logs.some((entry) => entry.direction === "sent" && entry.frame?.[1] === "ref-error" && entry.dropped === true));
  assert(logs.some((entry) => entry.direction === "received" && entry.frame?.[1] === "ref-error" && entry.synthetic === true));
  assert(logs.some((entry) => entry.direction === "received" && entry.frame?.[1] === "ref-recovered" && !entry.synthetic));
  assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")), {});
});

test("steer ACK fault only consumes the selected scope; original reaches upstream and new socket gets real ACK", async (t) => {
  const fixture = await proxyFixture(t);
  const scope = { work_id: "work-1", session_id: "session-1", run_id: "run-1" };
  const payload = { ...scope, command: "steer", turn_id: "message-1", text: "原话", expected_goal_version: 1 };
  const frameFor = (ref, body) => ["join", ref, "workspace:work-1", "agent_command", body];
  fixture.writeControl({ drop_next_steer_ack: scope });
  const unrelated = frameFor("other", { ...payload, run_id: "another-run" });
  assert.equal((await request(fixture.proxyPort, unrelated))[4].status, "ok");
  assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")), { drop_next_steer_ack: scope });
  const original = frameFor("first", payload);
  const client = new WebSocket(`ws://127.0.0.1:${fixture.proxyPort}/socket/websocket`);
  let messages = 0;
  client.on("message", () => { messages++; });
  try {
    await new Promise((resolve, reject) => {
      client.once("open", resolve);
      client.once("error", reject);
    });
    client.send(JSON.stringify(original));
    const deadline = Date.now() + 2000;
    let lost;
    while (Date.now() < deadline) {
      lost = fs.readFileSync(fixture.logPath, "utf8").trim().split("\n").map(JSON.parse)
        .find(row => row.fault === "steer_ack_lost_until_close");
      if (lost) break;
      await new Promise(resolve => setTimeout(resolve, 20));
    }
    assert(lost, "fault did not observe real upstream ACK");
    assert.equal(lost.submission_id, payload.turn_id);
    assert.equal(lost.response.status, "ok");
    assert.equal(messages, 0);
    assert.equal(client.readyState, WebSocket.OPEN);
    assert.deepEqual(fixture.seen[1], original);
    assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")), {});
  } finally { client.close(); }
  const replay = frameFor("replay", payload);
  assert.equal((await request(fixture.proxyPort, replay))[4].status, "ok");
  assert.deepEqual(fixture.seen[2], replay);
});

test("author_choice ACK hold matches the question and preserves the original on reopen", async (t) => {
  const fixture = await proxyFixture(t);
  const scope = { work_id: "work-1", run_id: "run-1", question_ref: "question-1" };
  const action = { action_type: "author_choice", target_ref: scope.run_id, payload: { question_ref: scope.question_ref, submission_id: "reply-1" } };
  const frameFor = (ref, body) => ["join", ref, "workspace:work-1", "author_action", { action: body }];
  fixture.writeControl({ drop_next_author_ack: scope });
  const other = frameFor("other", { ...action, payload: { ...action.payload, question_ref: "question-2" } });
  assert.equal((await request(fixture.proxyPort, other))[4].status, "ok");
  assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")), { drop_next_author_ack: scope });
  const original = frameFor("first", action);
  const client = new WebSocket(`ws://127.0.0.1:${fixture.proxyPort}/socket/websocket`);
  let messages = 0;
  client.on("message", () => { messages++; });
  try {
    await new Promise((resolve, reject) => { client.once("open", resolve); client.once("error", reject); });
    client.send(JSON.stringify(original));
    const deadline = Date.now() + 2000;
    let lost;
    while (Date.now() < deadline) {
      lost = fs.readFileSync(fixture.logPath, "utf8").trim().split("\n").map(JSON.parse)
        .find(row => row.fault === "author_ack_lost_until_close");
      if (lost) break;
      await new Promise(resolve => setTimeout(resolve, 20));
    }
    assert(lost);
    assert.equal(lost.submission_id, "reply-1");
    assert.equal(lost.response.status, "ok");
    assert.equal(messages, 0);
    assert.equal(client.readyState, WebSocket.OPEN);
    assert.deepEqual(fixture.seen[1], original);
    assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")), {});
  } finally { client.close(); }
  const replay = frameFor("replay", action);
  assert.equal((await request(fixture.proxyPort, replay))[4].status, "ok");
  assert.deepEqual(fixture.seen[2], replay);
});

test("author_choice tamper preserves original evidence and forwards only the changed run", async (t) => {
  const fixture = await proxyFixture(t);
  const scope = { work_id: "work-1", run_id: "run-1", question_ref: "question-1" };
  const action = { action_type: "author_choice", target_ref: scope.run_id, payload: { question_ref: scope.question_ref, submission_id: "reply-1" } };
  fixture.writeControl({ tamper_next_author_action: { ...scope, target_ref: "run-2" } });
  const original = ["join", "first", "workspace:work-1", "author_action", { action }];
  await request(fixture.proxyPort, original);
  const wire = fs.readFileSync(fixture.logPath, "utf8").trim().split("\n").map(JSON.parse);
  assert.deepEqual(wire.find(row => row.direction === "sent").frame, original);
  assert.equal(wire.find(row => row.direction === "sent").forwarded, false);
  const expected = structuredClone(original);
  expected[4].action.target_ref = "run-2";
  assert.deepEqual(fixture.seen[0], expected);
  assert.deepEqual(wire.find(row => row.fault === "tampered_source_binding").upstream_frame, expected);
  assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")), {});
});

test("ordinary delivery fault is scoped, drops a real ACK, and reconnect can receive the original request", async (t) => {
  const fixture = await proxyFixture(t);
  const scope = { work_id: "work-1", session_id: "session-1" };
  const payload = { ...scope, turn_id: "message-1", text: "原话" };
  const frameFor = (ref, body) => ["join", ref, "workspace:work-1", "user_message", body];
  fixture.writeControl({ drop_next_message_ack: { ...scope, mode: "disconnect" } });
  await request(fixture.proxyPort, frameFor("other", { ...payload, session_id:"other" }));
  assert.equal(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")).drop_next_message_ack.session_id,scope.session_id);
  const original = frameFor("first", payload);
  const client = new WebSocket(`ws://127.0.0.1:${fixture.proxyPort}/socket/websocket`);
  let messages = 0;
  client.on("message", () => { messages++; });
  await new Promise((resolve,reject) => {
    const timeout=setTimeout(()=>{client.terminate();reject(new Error("disconnect fault timeout"));},3000);
    client.once("open",()=>client.send(JSON.stringify(original)));
    client.once("close",()=>{clearTimeout(timeout);resolve();});
    client.once("error",error=>{clearTimeout(timeout);reject(error);});
  });
  assert.equal(messages,0);
  assert.deepEqual(fixture.seen[1],original);
  assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath,"utf8")),{});
  assert.equal((await request(fixture.proxyPort,frameFor("replay",payload)))[4].status,"ok");
  const lost=fs.readFileSync(fixture.logPath,"utf8").trim().split("\n").map(JSON.parse)
    .find(row=>row.fault==="ack_lost_and_disconnected" && row.message_fault===true);
  assert.equal(lost.submission_id,payload.turn_id);
  assert.equal(lost.response.status,"ok");
});

test("ordinary scope rejection sends the invalid scope to the actual upstream and retains original wire evidence", async (t) => {
  const fixture=await proxyFixture(t);
  const scope={work_id:"work-1",session_id:"session-1"};
  const payload={...scope,turn_id:"message-1",text:"原话"};
  fixture.writeControl({reject_next_message_scope:scope});
  const original=["join","first","workspace:work-1","user_message",payload];
  await request(fixture.proxyPort,original);
  const wire=fs.readFileSync(fixture.logPath,"utf8").trim().split("\n").map(JSON.parse);
  assert.deepEqual(wire.find(row=>row.direction==="sent").frame,original);
  assert.deepEqual(fixture.seen[0][4],{...payload,work_id:"external-wrong-work"});
  assert.deepEqual(wire.find(row=>row.fault==="tampered_message_scope").upstream_frame,fixture.seen[0]);
  assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath,"utf8")),{});
});

test("真实 WS 代理：delay 有界延迟真实上游调用，耗次后恢复", async (t) => {
  const fixture = await proxyFixture(t);
  fixture.writeControl({
    channel_faults: { get_chapter_content: { mode: "delay", count: 1, delay_ms: 80 } },
  });

  const started = Date.now();
  const delayed = await request(fixture.proxyPort, frame("ref-delay", "get_chapter_content"));
  assert.equal(delayed[4].status, "ok");
  assert(Date.now() - started >= 55);
  assert.equal(fixture.seen.length, 1);

  const recovered = await request(fixture.proxyPort, frame("ref-delay-recovered", "get_chapter_content"));
  assert.equal(recovered[4].status, "ok");
  assert.equal(fixture.seen.length, 2);

  const logs = fs.readFileSync(fixture.logPath, "utf8").trim().split("\n").map(JSON.parse);
  for (const fault of ["channel_delay_started", "channel_delay_released"]) {
    assert(logs.some((entry) =>
      entry.fault === fault && entry.ref === "ref-delay" && entry.event === "get_chapter_content" &&
      entry.mode === "delay" && entry.count === 1 && entry.delay_ms === 80));
  }
  assert(logs.some((entry) => entry.direction === "sent" && entry.frame?.[1] === "ref-delay" && entry.delayed === true));
  assert(logs.some((entry) => entry.direction === "sent" && entry.frame?.[1] === "ref-delay-recovered" && !entry.delayed));
  assert.deepEqual(JSON.parse(fs.readFileSync(fixture.controlPath, "utf8")), {});
});

function httpGet(port, requestPath) {
  return new Promise((resolve, reject) => {
    const request = http.get({ host: "127.0.0.1", port, path: requestPath }, (response) => {
      const chunks = [];
      response.on("data", (chunk) => chunks.push(chunk));
      response.on("end", () => resolve({ status: response.statusCode, headers: response.headers, body: Buffer.concat(chunks) }));
    });
    request.on("error", reject);
  });
}

async function httpProxyFixture(t, handler) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "au08-http-proxy-"));
  const upstream = http.createServer(handler);
  const upstreamPort = await listen(upstream);
  const controlPath = path.join(dir, "transport-control.json");
  const logPath = path.join(dir, "native-transport.jsonl");
  fs.writeFileSync(controlPath, "{}");
  const proxy = createQuestionTransportProxy({
    target: `http://127.0.0.1:${upstreamPort}`,
    controlPath,
    logPath,
  });
  const proxyPort = await listen(proxy.server);
  t.after(async () => {
    proxy.close();
    upstream.close();
    fs.rmSync(dir, { recursive: true, force: true });
  });
  return { dir, logPath, proxyPort };
}

function readHttpLog(logPath, pathname) {
  const rows = fs.readFileSync(logPath, "utf8").split("\n").filter(Boolean).map(JSON.parse);
  return rows.find((row) => row.direction === "http" && row.path === pathname);
}

test("真实 HTTP 代理：chunked 会话/原文/activity 回包保留字节、scope 与 request id", async (t) => {
  const workId = "11111111-1111-4111-8111-111111111111";
  const sessionId = "33333333-3333-4333-8333-333333333333";
  const turnId = "turn-replay";
  const fixture = await httpProxyFixture(t, (request, response) => {
    const body = request.url.endsWith("/sessions/resume")
      ? {
          work: { id: workId },
          active_session: { id: sessionId, work_id: workId },
          pending_adoptions: [],
          resolved_adoptions: [],
        }
      : request.url.includes("/transcript?")
        ? { work_id: workId, session: { id: sessionId }, transcript_page: { around_turn_id: turnId }, transcript: [] }
        : { work_id: workId, session_id: sessionId, turn_id: turnId, agent_runs: [] };
    const payload = Buffer.from(JSON.stringify(body));
    response.writeHead(200, { "content-type": "application/json" });
    response.write(payload.subarray(0, 7));
    response.end(payload.subarray(7));
  });

  const resumePath = `/api/works/${workId}/sessions/resume`;
  const replayPath = `/api/works/${workId}/sessions/${sessionId}/turns/${turnId}/replay`;
  const transcriptPath = `/api/works/${workId}/sessions/${sessionId}/transcript?around_turn_id=${encodeURIComponent(turnId)}`;
  const activityPath = `/api/works/${workId}/sessions/${sessionId}/turns/${turnId}/agent-run-activity`;
  const resume = await httpGet(fixture.proxyPort, resumePath);
  const replay = await httpGet(fixture.proxyPort, replayPath);
  const transcript = await httpGet(fixture.proxyPort, transcriptPath);
  const activity = await httpGet(fixture.proxyPort, activityPath);
  assert.equal(activity.status, 200);
  assert.equal(transcript.status, 200);
  assert.equal(resume.status, 200);
  assert.equal(replay.status, 200);
  assert.equal(JSON.parse(resume.body.toString("utf8")).active_session.id, sessionId);
  assert.equal(JSON.parse(replay.body.toString("utf8")).turn_id, turnId);

  const resumeLog = readHttpLog(fixture.logPath, resumePath);
  const replayLog = readHttpLog(fixture.logPath, replayPath);
  const transcriptLog = readHttpLog(fixture.logPath, transcriptPath);
  const activityLog = readHttpLog(fixture.logPath, activityPath);
  for (const [entry, scope] of [
    [resumeLog, { kind: "resume", work_id: workId, session_id: null, turn_id: null }],
    [replayLog, { kind: "replay", work_id: workId, session_id: sessionId, turn_id: turnId }],
    [transcriptLog, { kind: "transcript_page", work_id: workId, session_id: sessionId, turn_id: turnId }],
    [activityLog, { kind: "agent_activity", work_id: workId, session_id: sessionId, turn_id: turnId }],
  ]) {
    assert.equal(entry.method, "GET");
    assert.equal(entry.status, 200);
    assert.equal(entry.body_state.complete, true);
    assert.equal(entry.body_state.json, "valid");
    assert.equal(entry.body_state.truncated, false);
    assert.deepEqual(entry.scope, scope);
    assert.match(entry.request_id, /^http-\d+$/);
  }
  assert.equal(resumeLog.body.active_session.id, sessionId);
  assert.equal(replayLog.body.turn_id, turnId);
  assert.deepEqual(transcriptLog.body, JSON.parse(transcript.body.toString("utf8")));
  assert.deepEqual(transcriptLog.response_scope, transcriptLog.scope);
  assert.deepEqual(activityLog.body, JSON.parse(activity.body.toString("utf8")));
  assert.deepEqual(activityLog.response_scope, activityLog.scope);
});

test("真实 HTTP 代理：gzip/br 压缩响应解压后判定完整，非法 JSON/坏压缩/未知编码/超限失败关闭", async (t) => {
  // 真实 Phoenix 依客户端 accept-encoding 返回 gzip（cp4b-pending-04 的 resume/replay 均如此）；
  // 代理对外原样透传压缩字节，只对证据副本解压判定，不能被标成“不支持编码”而丢掉真实证据。
  const fixture = await httpProxyFixture(t, (request, response) => {
    if (request.url.includes("/turns/bad-json/")) {
      response.writeHead(200, { "content-type": "application/json" });
      response.end("not-json");
      return;
    }
    if (request.url.includes("/turns/gzip/")) {
      response.writeHead(200, { "content-type": "application/json", "content-encoding": "gzip" });
      response.end(zlib.gzipSync(Buffer.from(JSON.stringify({ gzip: true }))));
      return;
    }
    if (request.url.includes("/turns/br/")) {
      response.writeHead(200, { "content-type": "application/json", "content-encoding": "br" });
      response.end(zlib.brotliCompressSync(Buffer.from(JSON.stringify({ br: true }))));
      return;
    }
    if (request.url.includes("/turns/bad-gzip/")) {
      response.writeHead(200, { "content-type": "application/json", "content-encoding": "gzip" });
      response.end("not-gzip-bytes");
      return;
    }
    if (request.url.includes("/turns/zstd/")) {
      response.writeHead(200, { "content-type": "application/json", "content-encoding": "zstd" });
      response.end("{}");
      return;
    }
    response.writeHead(200, { "content-type": "application/json" });
    response.end(Buffer.alloc(MAX_HTTP_CAPTURE_BYTES + 1, 0x20));
  });
  const paths = [
    "/api/works/w/sessions/s/turns/bad-json/replay",
    "/api/works/w/sessions/s/turns/gzip/replay",
    "/api/works/w/sessions/s/turns/br/replay",
    "/api/works/w/sessions/s/turns/bad-gzip/replay",
    "/api/works/w/sessions/s/turns/zstd/replay",
    "/api/works/w/sessions/s/turns/large/replay",
  ];
  for (const requestPath of paths) await httpGet(fixture.proxyPort, requestPath);
  const logs = paths.map((requestPath) => readHttpLog(fixture.logPath, requestPath));
  assert.equal(logs[0].body_state.json, "invalid");
  assert.equal(logs[0].body, null);
  assert.equal(logs[1].body_state.complete, true);
  assert.equal(logs[1].body_state.json, "valid");
  assert.deepEqual(logs[1].body, { gzip: true });
  assert.equal(logs[1].body_state.content_encoding, "gzip");
  assert.equal(logs[2].body_state.json, "valid");
  assert.deepEqual(logs[2].body, { br: true });
  assert.equal(logs[3].body_state.json, "invalid");
  assert.equal(logs[3].body, null);
  assert.equal(logs[4].body_state.json, "unsupported_encoding");
  assert.equal(logs[4].body, null);
  assert.equal(logs[5].body_state.complete, false);
  assert.equal(logs[5].body_state.json, "too_large");
  assert.equal(logs[5].body_state.truncated, true);
  assert.equal(logs[5].body, null);
});
