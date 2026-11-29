import test from "node:test";
import assert from "node:assert/strict";
import http from "node:http";
import { WebSocket, WebSocketServer } from "./ws_minimal.mjs";

test("ws_minimal roundtrips small, 16-bit (>125B), and binary frames cleanly", async (t) => {
  const server = http.createServer();
  const wss = new WebSocketServer({ server });
  wss.on("connection", (ws) => {
    ws.on("message", (data, binary) => {
      ws.send(data, { binary });
    });
  });
  await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));
  const port = server.address().port;
  t.after(() => {
    wss.close();
    server.close();
  });

  const client = new WebSocket(`ws://127.0.0.1:${port}/socket`);
  await new Promise((resolve, reject) => {
    client.once("open", resolve);
    client.once("error", reject);
  });
  assert.equal(client.readyState, WebSocket.OPEN);

  const payloads = [
    { data: "hello", binary: false },
    { data: "x".repeat(4096), binary: false },
    { data: Buffer.from([1, 2, 3, 4, 255]), binary: true },
  ];

  for (const item of payloads) {
    const reply = await new Promise((resolve) => {
      client.once("message", (data, binary) => resolve({ data, binary }));
      client.send(item.data, { binary: item.binary });
    });
    assert.equal(reply.binary, item.binary);
    if (item.binary) {
      assert.deepEqual(reply.data, item.data);
    } else {
      assert.equal(reply.data.toString("utf8"), item.data);
    }
  }

  const closed = new Promise((resolve) => client.once("close", (code) => resolve(code)));
  client.close(1000, "done");
  assert.equal(await closed, 1000);
  assert.equal(client.readyState, WebSocket.CLOSED);
});
