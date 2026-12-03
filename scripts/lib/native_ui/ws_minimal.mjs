// Minimal RFC 6455 loopback WebSocket client & server for native Tauri acceptance proxies.
// Uses only Node built-in modules (node:crypto, node:events, node:http) so desktop
// acceptance scripts have zero dependency on Playwright or external npm packages.
import { createHash, randomBytes } from "node:crypto";
import { EventEmitter } from "node:events";
import http from "node:http";

const WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11";

function computeAccept(key) {
  return createHash("sha1").update(String(key).trim() + WS_GUID).digest("base64");
}

function encodeFrame(opcode, payload, masked) {
  const body = Buffer.isBuffer(payload) ? payload : Buffer.from(payload);
  const len = body.length;
  let headerLen = 2;
  if (len >= 126 && len <= 0xffff) headerLen += 2;
  else if (len > 0xffff) headerLen += 8;
  const maskBytes = masked ? randomBytes(4) : null;
  const out = Buffer.allocUnsafe(headerLen + (masked ? 4 : 0) + len);
  out[0] = 0x80 | (opcode & 0x0f);
  const maskBit = masked ? 0x80 : 0x00;
  let offset = 2;
  if (len < 126) {
    out[1] = maskBit | len;
  } else if (len <= 0xffff) {
    out[1] = maskBit | 126;
    out.writeUInt16BE(len, 2);
    offset = 4;
  } else {
    out[1] = maskBit | 127;
    out.writeBigUInt64BE(BigInt(len), 2);
    offset = 10;
  }
  if (masked) {
    maskBytes.copy(out, offset);
    offset += 4;
    for (let i = 0; i < len; i += 1) {
      out[offset + i] = body[i] ^ maskBytes[i & 3];
    }
  } else {
    body.copy(out, offset);
  }
  return out;
}

function tryDecodeFrame(buffer) {
  if (buffer.length < 2) return null;
  const first = buffer[0];
  const second = buffer[1];
  const fin = (first & 0x80) !== 0;
  const opcode = first & 0x0f;
  const masked = (second & 0x80) !== 0;
  let len = second & 0x7f;
  let offset = 2;
  if (len === 126) {
    if (buffer.length < 4) return null;
    len = buffer.readUInt16BE(2);
    offset = 4;
  } else if (len === 127) {
    if (buffer.length < 10) return null;
    const big = buffer.readBigUInt64BE(2);
    if (big > BigInt(Number.MAX_SAFE_INTEGER)) {
      throw new Error("websocket frame exceeds safe integer length");
    }
    len = Number(big);
    offset = 10;
  }
  const maskLen = masked ? 4 : 0;
  const total = offset + maskLen + len;
  if (buffer.length < total) return null;
  let payload = buffer.subarray(offset + maskLen, total);
  if (masked) {
    const mask = buffer.subarray(offset, offset + 4);
    const unmasked = Buffer.allocUnsafe(len);
    for (let i = 0; i < len; i += 1) {
      unmasked[i] = payload[i] ^ mask[i & 3];
    }
    payload = unmasked;
  } else {
    payload = Buffer.from(payload);
  }
  return { fin, opcode, payload, rest: buffer.subarray(total) };
}

export class WebSocket extends EventEmitter {
  static CONNECTING = 0;
  static OPEN = 1;
  static CLOSING = 2;
  static CLOSED = 3;

  constructor(urlOrSocket, options = {}) {
    super();
    this.readyState = WebSocket.CONNECTING;
    this._isClient = !(urlOrSocket && typeof urlOrSocket.write === "function");
    this._socket = null;
    this._req = null;
    this._buffer = Buffer.alloc(0);
    this._fragOpcode = null;
    this._fragChunks = [];
    this._closeEmitted = false;

    if (this._isClient) {
      this._connect(urlOrSocket, options);
    } else {
      this._attachSocket(urlOrSocket, options.head);
      this.readyState = WebSocket.OPEN;
    }
  }

  _connect(target, options) {
    const url = target instanceof URL ? target : new URL(String(target));
    if (url.protocol !== "ws:") {
      throw new Error(`ws_minimal supports ws: loopback URLs only, got ${url.protocol}`);
    }
    const key = randomBytes(16).toString("base64");
    const expectedAccept = computeAccept(key);
    const headers = {
      Connection: "Upgrade",
      Upgrade: "websocket",
      "Sec-WebSocket-Version": "13",
      "Sec-WebSocket-Key": key,
    };
    if (options.origin) headers.Origin = options.origin;

    const req = http.request({
      hostname: url.hostname,
      port: url.port || 80,
      path: `${url.pathname}${url.search}`,
      method: "GET",
      headers,
    });
    this._req = req;

    req.on("upgrade", (res, socket, head) => {
      this._req = null;
      if (this.readyState === WebSocket.CLOSING || this.readyState === WebSocket.CLOSED) {
        socket.destroy();
        this._finalizeClose(1006, "");
        return;
      }
      const actualAccept = res.headers["sec-websocket-accept"];
      if (actualAccept !== expectedAccept) {
        socket.destroy();
        this._fail(new Error("invalid Sec-WebSocket-Accept header"));
        return;
      }
      this._attachSocket(socket, head);
      this.readyState = WebSocket.OPEN;
      this.emit("open");
    });

    req.on("response", (res) => {
      res.resume();
      this._fail(new Error(`unexpected HTTP response ${res.statusCode}`));
    });

    req.on("error", (err) => {
      this._fail(err);
    });

    req.end();
  }

  _attachSocket(socket, head) {
    this._socket = socket;
    socket.setNoDelay(true);
    socket.on("data", (chunk) => this._onData(chunk));
    socket.on("error", (err) => this._fail(err));
    socket.on("close", () => this._finalizeClose(1006, ""));
    if (head && head.length > 0) {
      this._onData(head);
    }
  }

  _onData(chunk) {
    this._buffer = this._buffer.length === 0 ? chunk : Buffer.concat([this._buffer, chunk]);
    while (this._buffer.length > 0) {
      let frame;
      try {
        frame = tryDecodeFrame(this._buffer);
      } catch (err) {
        this._fail(err);
        this.terminate();
        return;
      }
      if (!frame) break;
      this._buffer = frame.rest;
      this._handleFrame(frame);
    }
  }

  _handleFrame({ fin, opcode, payload }) {
    if (opcode === 0x08) {
      let code = 1005;
      let reason = "";
      if (payload.length >= 2) {
        code = payload.readUInt16BE(0);
        reason = payload.subarray(2).toString("utf8");
      }
      if (this.readyState === WebSocket.OPEN && this._socket && !this._socket.destroyed) {
        this.readyState = WebSocket.CLOSING;
        const reply = payload.length >= 2 ? payload.subarray(0, 2) : Buffer.alloc(0);
        this._socket.end(encodeFrame(0x08, reply, this._isClient));
      } else if (this._socket && !this._socket.destroyed) {
        this._socket.end();
      }
      this._finalizeClose(code, reason);
      return;
    }
    if (opcode === 0x09) {
      if (this.readyState === WebSocket.OPEN && this._socket && !this._socket.destroyed) {
        this._socket.write(encodeFrame(0x0a, payload, this._isClient));
      }
      return;
    }
    if (opcode === 0x0a) return;

    if (opcode === 0x01 || opcode === 0x02) {
      if (fin) {
        this.emit("message", payload, opcode === 0x02);
      } else {
        this._fragOpcode = opcode;
        this._fragChunks = [payload];
      }
      return;
    }
    if (opcode === 0x00 && this._fragOpcode !== null) {
      this._fragChunks.push(payload);
      if (fin) {
        const full = Buffer.concat(this._fragChunks);
        const isBinary = this._fragOpcode === 0x02;
        this._fragOpcode = null;
        this._fragChunks = [];
        this.emit("message", full, isBinary);
      }
    }
  }

  send(data, options = {}) {
    if (this.readyState !== WebSocket.OPEN || !this._socket) {
      throw new Error("WebSocket is not open");
    }
    const binary = Boolean(options.binary);
    const opcode = binary ? 0x02 : 0x01;
    const payload = Buffer.isBuffer(data) ? data : Buffer.from(String(data), "utf8");
    this._socket.write(encodeFrame(opcode, payload, this._isClient));
  }

  close(code = 1000, reason = "") {
    if (this.readyState === WebSocket.CLOSED || this.readyState === WebSocket.CLOSING) return;
    if (this.readyState === WebSocket.CONNECTING) {
      this.readyState = WebSocket.CLOSING;
      if (this._req) this._req.destroy();
      this._finalizeClose(1006, "");
      return;
    }
    this.readyState = WebSocket.CLOSING;
    const reasonBuf = reason ? Buffer.from(String(reason), "utf8") : Buffer.alloc(0);
    // A received empty close is reported as 1005 locally; 1005 itself cannot be sent on the wire.
    const payload = code === 1005 ? Buffer.alloc(0) : Buffer.allocUnsafe(2 + reasonBuf.length);
    if (payload.length) {
      payload.writeUInt16BE(code, 0);
      reasonBuf.copy(payload, 2);
    }
    if (this._socket && !this._socket.destroyed) {
      this._socket.end(encodeFrame(0x08, payload, this._isClient));
    }
  }

  terminate() {
    this.readyState = WebSocket.CLOSED;
    if (this._req) {
      this._req.destroy();
      this._req = null;
    }
    if (this._socket && !this._socket.destroyed) {
      this._socket.destroy();
    }
    this._finalizeClose(1006, "");
  }

  _fail(err) {
    if (this.listenerCount("error") > 0) {
      this.emit("error", err);
    }
    this._finalizeClose(1006, "");
  }

  _finalizeClose(code, reason) {
    if (this._closeEmitted) return;
    this._closeEmitted = true;
    this.readyState = WebSocket.CLOSED;
    this.emit("close", code, reason);
  }
}

export class WebSocketServer extends EventEmitter {
  constructor(options = {}) {
    super();
    this.clients = new Set();
    this._server = options.server ?? null;
    this._onUpgrade = null;
    if (this._server && !options.noServer) {
      this._onUpgrade = (req, socket, head) => {
        this.handleUpgrade(req, socket, head, (ws) => this.emit("connection", ws, req));
      };
      this._server.on("upgrade", this._onUpgrade);
    }
  }

  handleUpgrade(request, socket, head, callback) {
    const key = request.headers["sec-websocket-key"];
    if (!key) {
      socket.end("HTTP/1.1 400 Bad Request\r\n\r\n");
      return;
    }
    const accept = computeAccept(key);
    const responseHeaders = [
      "HTTP/1.1 101 Switching Protocols",
      "Upgrade: websocket",
      "Connection: Upgrade",
      `Sec-WebSocket-Accept: ${accept}`,
      "\r\n",
    ].join("\r\n");
    socket.write(responseHeaders);
    const ws = new WebSocket(socket, { head });
    this.clients.add(ws);
    ws.on("close", () => this.clients.delete(ws));
    callback(ws, request);
  }

  close(callback) {
    if (this._server && this._onUpgrade) {
      this._server.off("upgrade", this._onUpgrade);
      this._onUpgrade = null;
    }
    for (const client of this.clients) {
      client.terminate();
    }
    this.clients.clear();
    if (callback) callback();
  }
}
