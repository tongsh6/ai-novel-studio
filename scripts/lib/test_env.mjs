// 测试/验收入口统一运行时作用域的 Node 侧薄适配（与 test_env.sh 同一契约）。
//
// 一次运行的资源归属、显式数据库批准、进程监督、退出与证据归档。
// 嵌套入口只借用既有作用域；不构造测试夹具或重复初始化框架。
//
// 用法（由 test_env.sh 的 novel_node_test_scope 委托）：
//   node scripts/lib/test_env.mjs run [--timeout-ms N] [--archive DIR] [--base DIR] -- CMD [ARGS...]

import crypto from "node:crypto";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { spawn, spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { approveDatabaseRun, primaryDatabasePath, inheritedDatabasePath } from "./database_resource.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));

export const RUN_DIR_ENV = "NOVEL_TEST_RUN_DIR";
export const RUN_BASE_ENV = "NOVEL_TEST_RUN_BASE";
export const RUN_MARKER = ".novel-test-run-owner.json";

const RUN_KIND = "ai-novel-test-run";
const RUN_DIR_PREFIX = "ai-novel-test-run.";
const PROCESS_TREE = path.join(HERE, "process_tree.sh");
const NATIVE_OWNER = path.resolve(HERE, "../../frontend/src-tauri/target/process-owner/novel-process-owner" + (process.platform === "win32" ? ".exe" : ""));
const ownerControlDir = (dir, id) => path.join(dir, ".process-owners", id);
function jobDrained(dir, pid) {
  try {
    return fs.readFileSync(path.join(dir, "drained"), "utf8") ===
      `novel-process-owner/v1\npid=${pid}\nstate=drained\n`;
  } catch { return false; }
}


// 运行作用域错误类型由本 owner 保留为标准 Error 子类；名称/消息/instanceof 契约稳定。
export class TestEnvError extends Error {
  constructor(message) {
    super(message);
    this.name = "TestEnvError";
  }
}

function nonEmptyString(value) {
  return typeof value === "string" && value.trim() !== "";
}

function markerKindMatches(marker) {
  return Boolean(marker) && marker.kind === RUN_KIND;
}

function parseJsonFile(file) {
  try {
    return JSON.parse(fs.readFileSync(file, "utf8"));
  } catch {
    return null;
  }
}

function validRunMarker(marker) {
  return markerKindMatches(marker) ? marker : null;
}

function readRunMarker(dir) {
  const markerPath = path.join(dir, RUN_MARKER);
  return fs.existsSync(markerPath) ? validRunMarker(parseJsonFile(markerPath)) : null;
}

function archiveCandidate(options) {
  return options.archiveDir ? options.archiveDir : process.env.NOVEL_TEST_RUN_ARCHIVE;
}

function resolveArchiveDir(options) {
  const raw = archiveCandidate(options);
  return nonEmptyString(raw) ? path.resolve(raw) : "";
}

// 只生成子进程环境，不改本进程或系统全局变量。
function scopeEnv(scope) {
  const env = { ...process.env };
  // 子进程直接继承当前环境；实际资源身份由唯一 owner 派生。
  env[RUN_DIR_ENV] = scope.dir;
  env.TMPDIR = scope.tmpDir;
  env.TMP = scope.tmpDir;
  env.TEMP = scope.tmpDir;
  // A fresh scope never inherits another run's supervisor identity.
  for (const key of ["NOVEL_TEST_SUPERVISOR_PID", "NOVEL_TEST_SUPERVISOR_ID"]) {
    if (scope.borrowed && process.env[key]) env[key] = process.env[key];
    else delete env[key];
  }

  // The outer human-approved owner supplies the path, not arbitrary caller env.
  delete env.NOVEL_DB_PATH;
  delete env.NOVEL_TEST_DB_DIR;
  if (fs.existsSync(path.join(scope.dir, ".novel-test-db-grant.json"))) {
    env.NOVEL_DB_PATH = scope.borrowed
      ? inheritedDatabasePath(scope.dir, process.env.NOVEL_DB_PATH)
      : primaryDatabasePath(scope.dir);
  }
  // owned archive 同样由 owner 派生；借用 scope 不携带归档位置，
  // 避免嵌套入口把结果写到父 run 之外。
  if (scope.archiveDir) env.NOVEL_TEST_RUN_ARCHIVE = scope.archiveDir;
  else delete env.NOVEL_TEST_RUN_ARCHIVE;
  return env;
}

// 归档简明结果（命令、退出码/信号、耗时、cleanup 事实）；归档目录是借用证据位置，不属于 scratch。
function writeArchive(scope, state, summary) {
  if (!scope.archiveDir) return null;
  fs.mkdirSync(scope.archiveDir, { recursive: true });
  state.archiveSequence += 1;
  const file = path.join(
    scope.archiveDir,
    `${scope.runId}-${process.pid}-${state.archiveSequence}.json`,
  );
  const payload = {
    kind: "ai-novel-test-run-result/v1",
    run_id: scope.runId,
    scope: { dir: scope.dir, borrowed: scope.borrowed, owned: scope.owned },
    ...summary,
    archived_at: new Date().toISOString(),
  };
  fs.writeFileSync(file, `${JSON.stringify(payload, null, 2)}\n`);
  return file;
}

// 借用 scope 的 owner 不删除目录，但借用方仍要登记自己的生命周期：
// owner 失联时，未闭合的借用记录证明可能还有借用方的活动资源，恢复不能归档。
function releaseBorrowedScope(scope) {
  try {
    fs.appendFileSync(
      scopeChildrenJournal(scope.dir),
      `${JSON.stringify({
        kind: "borrow_released",
        id: scope.borrowId,
        at: new Date().toISOString(),
      })}\n`,
    );
  } catch (error) {
    process.stderr.write(
      `[test-env] 借用作用域释放登记失败（reap 将保留现场）: ${error.message}\n`,
    );
  }
}

// 公共 close：借用永不删除；owned 清理失败抛异常（不再返回软错误）。
// 成功 close 幂等：首次关闭的事实被固定，重复调用不再次删除目录。
function closeScope(scope, state) {
  if (state.closed) return state.closeResult;
  if (scope.borrowed) {
    if (scope.borrowId) releaseBorrowedScope(scope);
    state.closed = true;
    state.closeResult = { dir: scope.dir, borrowed: true, removed: false };
    return state.closeResult;
  }
  // DB-backed scopes may outlive the direct child (desktop sidecars or
  // external borrowers). Do not unlink a live SQLite file just because the
  // command returned. Keep an honest failed cleanup for the existing reaper.
  if (process.platform === "win32" || fs.existsSync(path.join(scope.dir, ".process-owners"))) {
    const children = scopeChildrenState(scope.dir);
    if (!children.verified || children.live.length) {
      throw new TestEnvError("scope cleanup blocked: native supervisor/borrow not drained");
    }
  }
  if (fs.existsSync(path.join(scope.dir, ".novel-test-db-grant.json"))) {
    const children = scopeChildrenState(scope.dir);
    const handles = openHandlesInScope(scope.dir);
    if (!children.verified || children.live.length || !handles.verified || handles.lines.length) {
      throw new TestEnvError("database scope cleanup blocked: child/handle ownership is not closed");
    }
  }
  fs.rmSync(scope.dir, { recursive: true, force: true });
  if (fs.existsSync(scope.dir)) {
    throw new TestEnvError(`owned scratch 回收后仍然存在: ${scope.dir}`);
  }
  state.closed = true;
  state.closeResult = { dir: scope.dir, borrowed: false, removed: true };
  return state.closeResult;
}

function makeScope({ dir, marker, borrowed, archiveDir, borrowId = "" }) {
  const state = { closed: false, archiveSequence: 0 };
  const scope = {
    dir,
    runId: marker.runId,
    borrowed,
    owned: !borrowed,
    borrowId,
    tmpDir: path.join(dir, "tmp"),
    archiveDir: borrowed ? "" : archiveDir,
  };
  scope.archiveResult = (summary) => writeArchive(scope, state, summary);
  scope.close = () => closeScope(scope, state);
  return scope;
}

// B84 A5：owned scope 的 owner 是创建者进程；借用前必须确认它仍存活。
// 宿主被 SIGKILL 后环境里可能仍残留 NOVEL_TEST_RUN_DIR，直接复用会让新运行
// 在无 owner 的 scratch 上继续（假成功/失去退出归属）。EPERM 表示进程存在但
// 当前进程无权发信号，仍按存活处理；其余错误不冒充存活。
function scopeOwnerAlive(marker) {
  const pid = marker?.pid;
  if (!Number.isInteger(pid) || pid <= 0) return false;
  try {
    process.kill(pid, 0);
    return true;
  } catch (error) {
    return error?.code === "EPERM";
  }
}

// An interrupted nested borrow is covered by a native drain only when its
// actual Unix ancestry and process group establish that ownership at attach.
// Environment values alone are not evidence; unrelated borrowers stay open.
function supervisingGroup(dir) {
  if (process.platform === "win32") return undefined;
  const id = process.env.NOVEL_TEST_SUPERVISOR_ID;
  const pid = Number(process.env.NOVEL_TEST_SUPERVISOR_PID);
  if (!/^[a-f0-9]{16}$/u.test(id ?? "") || !Number.isSafeInteger(pid) || pid <= 1) return undefined;
  try {
    const entries = fs.readFileSync(scopeChildrenJournal(dir), "utf8").trim().split("\n").map(JSON.parse);
    if (!entries.some(e => e.kind === "spawn_registered" && e.group === "job" && e.id === id && e.pid === pid) ||
        jobDrained(ownerControlDir(dir, id), pid)) return undefined;
    const result = spawnSync("ps", ["-axo", "pid=,ppid=,pgid="], { encoding: "utf8", timeout: 2_000 });
    if (result.error || result.status !== 0) return undefined;
    const processes = new Map(result.stdout.trim().split("\n").map(line => {
      const [child, parent, group] = line.trim().split(/\s+/u).map(Number);
      return [child, { parent, group }];
    }));
    const group = processes.get(process.pid)?.group;
    if (!Number.isSafeInteger(group) || group <= 1) return undefined;
    let child = process.pid;
    const seen = new Set();
    while (!seen.has(child)) {
      seen.add(child);
      const record = processes.get(child);
      if (!record || record.group !== group) return undefined;
      if (record.parent === pid) return child === group ? { id, pid } : undefined;
      if (record.parent <= 1) return undefined;
      child = record.parent;
    }
  } catch { /* Unverifiable borrow remains a normal external lease. */ }
  return undefined;
}

function borrowRunScope(borrowedDir) {
  const resolved = path.resolve(borrowedDir);
  const dir = fs.existsSync(resolved) ? fs.realpathSync(resolved) : resolved;
  const marker = readRunMarker(dir);
  if (!marker) {
    throw new TestEnvError(`借用运行作用域缺少合法 ${RUN_MARKER}: ${dir}`);
  }
  const tmpDir = path.join(dir, "tmp");
  if (!fs.existsSync(tmpDir) || !fs.statSync(tmpDir).isDirectory()) {
    throw new TestEnvError(`借用运行作用域缺少 tmp 目录: ${dir}`);
  }
  if (!scopeOwnerAlive(marker)) {
    throw new TestEnvError(
      `借用运行作用域 owner 已不在（pid=${String(marker.pid ?? "missing")}, run=${String(marker.runId ?? "missing")}）：` +
        `拒绝在失联 scope 上继续；先确认/回收该 scratch 或重建 scope。`,
    );
  }
  const borrowId = crypto.randomBytes(8).toString("hex");
  try {
    fs.appendFileSync(
      scopeChildrenJournal(dir),
      `${JSON.stringify({
        kind: "borrow_attached",
        id: borrowId,
        pid: process.pid,
        supervised_by: supervisingGroup(dir),

        at: new Date().toISOString(),
      })}\n`,
    );
  } catch (error) {
    // 无法登记借用生命周期时 fail-closed：否则 owner 失联后无法判断借用方是否仍在。
    throw new TestEnvError(`借用运行作用域无法登记借用生命周期，拒绝继续: ${error.message}`);
  }
  return makeScope({ dir, marker, borrowed: true, archiveDir: "", borrowId });
}

/**
 * 显式归档 owner 已失联的 owned scratch（不自动调用、不删除证据）。
 *
 * 只处理 base 下以 RUN_DIR_PREFIX 开头、marker 合法、owner 已不在且目录 mtime
 * 早于 olderThanMs 的目录；移动到 `<base>/.orphaned/`，保留原内容供人工复核。
 * live owner、marker 缺失、未过期目录原样保留。返回可审计的 reaped/kept 列表。
 */
function latestTreeMtimeMs(dir) {
  let latest = fs.statSync(dir).mtimeMs;
  for (const name of fs.readdirSync(dir)) {
    const full = path.join(dir, name);
    const stat = fs.lstatSync(full);
    if (stat.mtimeMs > latest) latest = stat.mtimeMs;
    if (stat.isDirectory()) {
      const child = latestTreeMtimeMs(full);
      if (child > latest) latest = child;
    }
  }
  return latest;
}

function openHandlesInScope(dir) {
  const result = spawnSync("lsof", ["+D", dir], { encoding: "utf8", timeout: 5_000 });
  if (result.error || (result.status !== 0 && result.status !== 1)) {
    return { verified: false, lines: [] };
  }
  const lines = (result.stdout || "").trim().split("\n").filter(Boolean);
  return { verified: true, lines: lines.slice(0, 3) };
}

function processesReferencingScope(dir) {
  const result = spawnSync("ps", ["-axo", "pid=,command="], {
    encoding: "utf8",
    timeout: 5_000,
  });
  if (result.error || result.status !== 0) return { verified: false, refs: [] };
  const refs = result.stdout
    .split("\n")
    .filter((line) => {
      const pid = Number(line.trim().split(/\s+/, 1)[0]);
      return pid > 0 && pid !== process.pid && line.includes(dir);
    })
    .slice(0, 3);
  return { verified: true, refs };
}

const CHILDREN_JOURNAL = ".novel-test-run-children.jsonl";
const CHILDREN_JOURNAL_KIND = "ai-novel-test-run-children";
const CHILDREN_JOURNAL_VERSION = 2;

function scopeChildrenJournal(dir) {
  return path.join(dir, CHILDREN_JOURNAL);
}

function childrenJournalHeader() {
  return {
    kind: CHILDREN_JOURNAL_KIND,
    version: CHILDREN_JOURNAL_VERSION,
    at: new Date().toISOString(),
  };
}

function appendChildrenJournal(scope, entry) {
  fs.appendFileSync(scopeChildrenJournal(scope.dir), `${JSON.stringify(entry)}\n`);
}

function processGroupId(pid) {
  const result = spawnSync("ps", ["-o", "pgid=", "-p", String(pid)], {
    encoding: "utf8",
    timeout: 2_000,
  });
  if (result.error || result.status !== 0) return null;
  const pgid = Number(result.stdout.trim());
  return Number.isInteger(pgid) && pgid > 0 ? pgid : null;
}

// 启动意图先于 spawn 落盘：若 owner 在子进程启动后、登记完成前被杀，
// 恢复阶段会看到未闭合意图，不能把“没有可见活动”当成已证明子进程结束。
// 意图写入失败时拒绝启动（fail closed），不留下无法核实的身份缺口。
// borrowed scope 的子进程同样登记到 owner journal：外部借用方也是真实启动链，
// 不能因为它不拥有 scratch 就让其子进程完全不可见。
function registerScopeChildIntent(scope) {
  const id = crypto.randomBytes(8).toString("hex");
  try {
    appendChildrenJournal(scope, { kind: "spawn_intent", id, at: new Date().toISOString() });
  } catch (error) {
    throw new TestEnvError(`无法登记子进程启动意图，拒绝启动: ${error.message}`);
  }
  return id;
}

function registerScopeChildFailure(scope, intentId) {
  if (!intentId) return;
  try {
    appendChildrenJournal(scope, {
      kind: "spawn_failed",
      id: intentId,
      at: new Date().toISOString(),
    });
  } catch {
    // 闭合失败时意图保持未闭合；恢复阶段会保守保留现场。
  }
}

function registerScopeChild(scope, child, intentId) {
  if (!intentId) return false;
  if (!Number.isInteger(child?.pid) || child.pid <= 0) {
    registerScopeChildFailure(scope, intentId);
    return false;
  }
  const owned = !scope.borrowed;
  const job = Boolean(child.ownedProcessControl);
  const queried = owned && !job ? processGroupId(child.pid) : null;
  const pgid = owned && !job ? (queried ?? child.pid) : null;
  try {
    appendChildrenJournal(scope, {
      kind: "spawn_registered",
      id: intentId,
      group: job ? "job" : owned ? "owned" : "shared",
      pid: child.pid,
      pgid,
      pgid_source: job ? "native_supervisor" : owned ? (queried ? "ps" : "detached_pid") : "shared_group",
      started_at: new Date().toISOString(),
    });
    return true;
  } catch (error) {
    // Unclosed intent prevents the reaper from claiming that the scope is idle.
    process.stderr.write(
      `[test-env] 子进程身份登记失败（宿主失联后该 scope 将保留现场）: ${error.message}\n`,
    );
    return false;
  }
}

function pidAlive(pid) {
  if (process.platform !== "win32") {
    const result = spawnSync("ps", ["-o", "stat=", "-p", String(pid)], {
      encoding: "utf8", timeout: 2_000,
    });
    if (!result.error && result.status === 0) {
      const stat = (result.stdout || "").trim();
      return stat !== "" && !stat.startsWith("Z");
    }
  }
  try {
    process.kill(pid, 0);
    return true;
  } catch (error) {
    return error?.code !== "ESRCH";
  }
}

function processGroupAlive(pgid) {
  const result = spawnSync("ps", ["-axo", "pgid=,stat="], { encoding: "utf8", timeout: 2_000 });
  if (result.error || result.status !== 0) return true; // 无法确认时按存活处理
  return result.stdout.split("\n").some((line) => {
    const [group, stat] = line.trim().split(/\s+/);
    return Number(group) === pgid && Boolean(stat) && !stat.startsWith("Z");
  });
}

function scopeEntryIdentity(entry) {
  const pid = Number.isInteger(entry?.pid) && entry.pid > 0 ? entry.pid : null;
  const pgid = Number.isInteger(entry?.pgid) && entry.pgid > 0 ? entry.pgid : null;
  if (entry?.group === "job") {
    return pid !== null && /^[a-f0-9]{16}$/u.test(entry.id) ? { pid, pgid: null, group: "job" } : null;
  }
  const group = entry?.group === "shared" ? "shared" : "owned";
  if (group === "shared") return pid === null ? null : { pid, pgid: null, group };
  if (pid === null || pgid === null) return null;
  return { pid, pgid, group };
}

function liveChildren(entries, dir) {
  return entries.filter((entry) => {
    const identity = scopeEntryIdentity(entry);
    if (!identity) return false;
    if (identity.group === "job") {
      return !dir || !jobDrained(ownerControlDir(dir, entry.id), identity.pid) || pidAlive(identity.pid);
    }
    return (identity.pid !== null && pidAlive(identity.pid)) ||
      (identity.pgid !== null && processGroupAlive(identity.pgid));
  });
}

function childrenStateFailure(state, detail) {
  return { verified: false, live: [], state, ...(detail ? { detail } : {}) };
}

// 返回 {verified, live, state, detail, open_intents?}。
// state: complete | missing | empty | unreadable | corrupt | legacy | incomplete。
// 只有 complete 表示“登记完整且覆盖全部已启动子进程”；其余状态都不能自动获得
// 归档资格。legacy 旧格式没有启动意图，无法排除启动/登记窗口，同样保守保留。
function scopeChildrenState(dir) {
  const file = scopeChildrenJournal(dir);
  if (!fs.existsSync(file)) return childrenStateFailure("missing");
  let text;
  try {
    text = fs.readFileSync(file, "utf8");
  } catch (error) {
    return childrenStateFailure("unreadable", error.message);
  }
  if (text === "") return childrenStateFailure("empty");
  // appendFileSync 每次写整行；没有尾换行说明存在半行写入。
  if (!text.endsWith("\n")) return childrenStateFailure("corrupt", "unterminated_line");
  let entries;
  try {
    entries = text
      .slice(0, -1)
      .split("\n")
      .map((line) => JSON.parse(line));
  } catch {
    return childrenStateFailure("corrupt", "invalid_json");
  }
  if (entries.length === 0) return childrenStateFailure("empty");
  if (entries.some((entry) => !entry || typeof entry !== "object" || Array.isArray(entry))) {
    return childrenStateFailure("corrupt", "invalid_record");
  }
  const header = entries[0];
  if (header.kind === CHILDREN_JOURNAL_KIND && header.version !== CHILDREN_JOURNAL_VERSION) {
    return childrenStateFailure("corrupt", "unsupported_version");
  }
  const hasHeader = header.kind === CHILDREN_JOURNAL_KIND;
  if (!hasHeader) {
    if (entries.some((entry) => entry.kind !== undefined)) {
      return childrenStateFailure("corrupt", "unknown_header");
    }
    const legacyEntries = [];
    for (const entry of entries) {
      if (!scopeEntryIdentity(entry)) return childrenStateFailure("legacy", "identity_missing");
      legacyEntries.push(entry);
    }
    return { verified: false, live: liveChildren(legacyEntries), state: "legacy" };
  }
  const openIntents = new Set();
  const openBorrows = new Map();
  const registered = [];
  for (const entry of entries.slice(1)) {
    if (entry.kind === "spawn_intent") {
      if (!nonEmptyString(entry.id)) return childrenStateFailure("corrupt", "intent_identity_missing");
      openIntents.add(entry.id);
      continue;
    }
    if (entry.kind === "spawn_registered") {
      const group = entry.group ?? "owned";
      if (group !== "owned" && group !== "shared" && group !== "job") {
        return childrenStateFailure("corrupt", "registered_group_unknown");
      }
      if (!nonEmptyString(entry.id) || !scopeEntryIdentity(entry)) {
        return childrenStateFailure("corrupt", "registered_identity_missing");
      }
      if (!openIntents.delete(entry.id)) {
        return childrenStateFailure("corrupt", "unpaired_registration");
      }
      registered.push(entry);
      continue;
    }
    if (entry.kind === "spawn_failed") {
      if (!nonEmptyString(entry.id) || !openIntents.delete(entry.id)) {
        return childrenStateFailure("corrupt", "unpaired_spawn_failure");
      }
      continue;
    }
    if (entry.kind === "borrow_attached") {
      if (!nonEmptyString(entry.id) || !Number.isInteger(entry.pid) || entry.pid <= 0) {
        return childrenStateFailure("corrupt", "borrow_identity_missing");
      }
      if (openBorrows.has(entry.id)) {
        return childrenStateFailure("corrupt", "duplicate_borrow");
      }
      openBorrows.set(entry.id, entry);
      continue;
    }
    if (entry.kind === "borrow_released") {
      if (!nonEmptyString(entry.id) || !openBorrows.delete(entry.id)) {
        return childrenStateFailure("corrupt", "unpaired_borrow_release");
      }
      continue;
    }
    return childrenStateFailure("corrupt", `unknown_record:${String(entry.kind)}`);
  }
  const live = liveChildren(registered, dir);
  const unresolvedBorrows = [...openBorrows.values()].filter(entry => {
    const supervisor = entry.supervised_by;
    if (!supervisor || pidAlive(entry.pid)) return true;
    const registeredOwner = registered.find(r => r.group === "job" &&
      r.id === supervisor.id && r.pid === supervisor.pid);
    return !registeredOwner || pidAlive(registeredOwner.pid) ||
      !jobDrained(ownerControlDir(dir, registeredOwner.id), registeredOwner.pid);
  });
  const liveBorrowers = unresolvedBorrows.filter(entry => pidAlive(entry.pid));
  const allLive = [...live, ...liveBorrowers];
  if (openIntents.size > 0 || unresolvedBorrows.length > 0) {
    return {
      verified: false,
      live: allLive,
      state: "incomplete",
      ...(openIntents.size > 0 ? { open_intents: [...openIntents] } : {}),
      ...(unresolvedBorrows.length ? { open_borrows: unresolvedBorrows.map(e => e.id) } : {}),
    };
  }
  return { verified: true, live: allLive, state: "complete" };
}

export function reapOrphanScopes({
  baseDir,
  olderThanMs = 60 * 60_000,
} = {}) {
  const resolvedBase = path.resolve(baseDir || resolveRunBase({}));
  if (!fs.existsSync(resolvedBase)) return { base: resolvedBase, reaped: [], kept: [] };
  const base = fs.realpathSync(resolvedBase);
  const now = Date.now();
  const orphanDir = path.join(base, ".orphaned");
  const reaped = [];
  const kept = [];
  for (const name of fs.readdirSync(base)) {
    if (!name.startsWith(RUN_DIR_PREFIX)) continue;
    const dir = path.join(base, name);
    if (!fs.lstatSync(dir).isDirectory()) continue;
    const marker = readRunMarker(dir);
    const modifiedAt = fs.statSync(dir).mtimeMs;
    const ageMs = now - modifiedAt;
    if (!marker) {
      kept.push({ dir, reason: "marker_missing" });
      continue;
    }
    if (scopeOwnerAlive(marker)) {
      kept.push({ dir, reason: "owner_alive" });
      continue;
    }
    if (ageMs < olderThanMs) {
      kept.push({ dir, reason: "not_expired" });
      continue;
    }
    // 先核对持久登记的真实子进程/进程组归属；无法证明已结束时保留现场。
    const children = scopeChildrenState(dir);
    if (children.live.length) {
      kept.push({
        dir,
        reason: "live_children",
        evidence: children.live,
        children_state: children.state,
      });
      continue;
    }
    const hasDatabaseGrant = fs.existsSync(path.join(dir, ".novel-test-db-grant.json"));
    if (!children.verified) {
      const reason =
        children.state === "incomplete"
          ? "children_incomplete"
          : children.state === "legacy"
            ? "children_legacy"
            : children.state === "corrupt"
              ? "children_corrupt"
              : "children_unverifiable";
      kept.push({
        dir,
        reason,
        children_state: children.state,
        ...(children.detail ? { detail: children.detail } : {}),
        ...(children.open_intents ? { open_intents: children.open_intents } : {}),
        ...(children.open_borrows ? { open_borrows: children.open_borrows } : {}),
      });
      continue;
    }
    // 归档前必须证明活动资源已结束：打开句柄、近期写入、命令行引用任一存在，
    // 或无法确认归属时保留现场并报告（不移动有活动进程的目录）。
    const handles = openHandlesInScope(dir);
    if (!handles.verified) {
      kept.push({ dir, reason: "unverifiable" });
      continue;
    }
    if (handles.lines.length) {
      kept.push({ dir, reason: "open_handles", evidence: handles.lines });
      continue;
    }
    const latestWrite = latestTreeMtimeMs(dir);
    if (now - latestWrite < olderThanMs) {
      kept.push({ dir, reason: "recent_write", latest_mtime_ms: latestWrite });
      continue;
    }
    const reference = processesReferencingScope(dir);
    if (!reference.verified) {
      kept.push({ dir, reason: "unverifiable" });
      continue;
    }
    if (reference.refs.length) {
      kept.push({ dir, reason: "process_reference", evidence: reference.refs });
      continue;
    }
    if (hasDatabaseGrant) {
      // Approved scratch contains no durable author data. After the existing
      // ownership/liveness checks, remove it instead of archiving databases.
      fs.rmSync(dir, { recursive: true, force: false });
      reaped.push({ dir, target: null, removed: true, runId: marker.runId, pid: marker.pid, ageMs });
      continue;
    }
    fs.mkdirSync(orphanDir, { recursive: true });
    const target = path.join(orphanDir, `${name}-${Date.now()}`);
    fs.renameSync(dir, target);
    reaped.push({ dir, target, runId: marker.runId, pid: marker.pid, ageMs });
  }
  return { base, reaped, kept };
}

function baseCandidate(options) {
  if (nonEmptyString(options.baseDir)) return options.baseDir;
  return process.env[RUN_BASE_ENV];
}

function resolveRunBase(options) {
  const raw = baseCandidate(options);
  return nonEmptyString(raw) ? path.resolve(raw) : os.tmpdir();
}

function createRunScope(baseDir, archiveDir) {
  fs.mkdirSync(baseDir, { recursive: true });
  const dir = fs.realpathSync(fs.mkdtempSync(path.join(baseDir, RUN_DIR_PREFIX)));  const marker = {
    kind: RUN_KIND,
    owner: "test-env",
    runId: crypto.randomBytes(8).toString("hex"),
    pid: process.pid,
    createdAt: new Date().toISOString(),
    version: 1,
  };
  try {
    fs.mkdirSync(path.join(dir, "tmp"));
    fs.writeFileSync(path.join(dir, RUN_MARKER), `${JSON.stringify(marker, null, 2)}\n`, {
      flag: "wx",
    });
    // 头部行声明本 scope 使用带启动意图的登记格式；恢复阶段据此区分完整登记、
    // 登记未完成和不可验证，而不是把空/损坏文件当成“没有子进程”。
    fs.writeFileSync(
      scopeChildrenJournal(dir),
      `${JSON.stringify(childrenJournalHeader())}\n`,
      { flag: "wx" },
    );
  } catch (error) {
    fs.rmSync(dir, { recursive: true, force: true });
    throw error;
  }
  return makeScope({ dir, marker, borrowed: false, archiveDir });
}

/**
 * 创建（owned）或借用（borrowed）一次测试运行作用域。
 *
 * - 环境已有合法 NOVEL_TEST_RUN_DIR：借用父 scope，不创建/不删除；
 * - 否则在 baseDir 下创建独立 scratch；baseDir 仅供测试/受限环境指定，
 *   默认系统临时目录，且仍由本 run 回收。
 *
 * @param {{baseDir?: string, archiveDir?: string}} [options]
 */
export function openTestRunScope(options = {}) {
  const borrowedDir = (process.env[RUN_DIR_ENV] ?? "").trim();
  if (borrowedDir) return borrowRunScope(borrowedDir);
  return createRunScope(resolveRunBase(options), resolveArchiveDir(options));
}

function signalExitCode(signal) {
  const number = os.constants.signals[signal];
  return typeof number === "number" ? 128 + number : 1;
}

function processTreeFailure(result) {
  if (result.error) return result.error.message;
  return result.status === 0 ? "" : `process_tree status=${result.status}`;
}

// 复用既有 process_tree.sh：只按本 run 子进程身份回收其子孙/进程组，不按全局名字 pkill。
// 检查 spawnSync 的 status/error（不能只 try/catch：非零状态和超时会作为返回值）；
// groupCheck 时进一步确认 detached 子进程组已经消失，失败如实返回事实。
function finalizeProcessTree(pid, { groupCheck }) {
  const script = [
    'source "$1" || exit 90',
    'kill_process_tree "$2" 3 || exit 91',
    'if [[ -n "$3" ]]; then',
    "  i=0",
    '  while kill -0 -- "-$3" 2>/dev/null; do',
    "    i=$((i+1))",
    '    if [[ "$i" -ge 20 ]]; then exit 2; fi',
    "    sleep 0.1",
    "  done",
    "fi",
    "exit 0",
  ].join("\n");
  const result = spawnSync(
    "/bin/bash",
    ["-c", script, "test-env", PROCESS_TREE, String(pid), groupCheck ? String(pid) : ""],
    { stdio: "ignore", timeout: 30000 },
  );
  const failure = processTreeFailure(result);
  return {
    attempted: true,
    ok: failure === "",
    group_checked: groupCheck,
    status: result.status,
    signal: result.signal,
    error: failure || undefined,
  };
}

/**
 * 在作用域内运行一个子进程；结束前等待其退出，SIGINT/SIGTERM/超时只回收本进程树。
 *
 * @returns {Promise<{command: string, args: string[], exitCode: number, child_exit_code?: number|null,
 *   timed_out: boolean, stopped_by?: string, signal?: string|null, tree_owner: string,
 *   tree_finalized?: boolean, tree_error?: string, duration_ms: number}>}
 */
function spawnScoped(scope, command, args) {
  const intentId = registerScopeChildIntent(scope);
  let child;
  try {
    const env = scopeEnv(scope);
    // DB-bearing outer runs require parent-death supervision. Pure Unix
    // checks keep the lightweight process-group adapter.
    const native = process.platform === "win32" || (!scope.borrowed &&
      fs.existsSync(path.join(scope.dir, ".novel-test-db-grant.json")));
    if (native) {
      if (!fs.existsSync(NATIVE_OWNER)) {
        throw new TestEnvError("native process owner has not been built; build process_owner_cli.rs explicitly");
      }
      const control = ownerControlDir(scope.dir, intentId);
      fs.mkdirSync(path.dirname(control), { recursive: true });
      fs.mkdirSync(control);
      env.NOVEL_TEST_SUPERVISOR_ID = intentId;
      child = spawn(NATIVE_OWNER, ["--supervise", String(process.pid), control, "--", command, ...args], {
        env, stdio: "inherit", windowsHide: true,
        detached: process.platform !== "win32",
      });
      child.ownedProcessControl = control;
    } else {
      child = spawn(command, args, {
        env, stdio: "inherit",
        detached: !scope.borrowed,
      });
    }
  } catch (error) {
    registerScopeChildFailure(scope, intentId);
    throw error;
  }
  const registered = registerScopeChild(scope, child, intentId);
  if (child.ownedProcessControl) {
    if (registered) {
      try {
        fs.writeFileSync(path.join(child.ownedProcessControl, "start"), "registered\n", { flag: "wx" });
      } catch (error) {
        child.ownedProcessStartError = error.message;
      }
    } else {
      child.ownedProcessStartError = "native supervisor registration failed";
    }
  }
  return child;
}

function finalizeOwnedTree(scope, pid, control) {
  if (control || process.platform === "win32") {
    const ok = Boolean(control && jobDrained(control, pid));
    return {
      attempted: true, ok, group_checked: true, owner: "this-run", finalized: ok,
      error: ok ? undefined : "native supervisor drain receipt is missing or invalid",
    };
  }
  if (scope.borrowed) {
    return { attempted: false, ok: true, group_checked: false, owner: "parent-scope" };
  }
  const tree = finalizeProcessTree(pid, { groupCheck: true });
  return { ...tree, owner: "this-run", finalized: tree.ok };
}

// 有效退出码只从既有结果事实派生：超时优先 124，其次第一次取消信号，
// 最后才是子进程退出/信号；不保存第二份可变 stopCode。
function effectiveExitCode({ timedOut, stoppedBy, code, signal }) {
  if (timedOut) return 124;
  if (stoppedBy) return signalExitCode(stoppedBy);
  return code ?? signalExitCode(signal);
}

// 进程结果 + 进程树事实 → 单一 summary；归档/输出/返回都用这一份。
function treeFailureNotice(facts) {
  if (facts.stopError) return facts.stopError;
  return facts.tree.ok ? "" : facts.tree.error;
}

function completionSummary(facts) {
  const treeError = treeFailureNotice(facts);
  const effective = effectiveExitCode(facts);
  const summary = {
    // 树失败时 0 退出不能当成功；非零原始退出码保持不变。
    exitCode: Math.max(effective, treeError ? 1 : 0),
    child_exit_code: facts.code,
    signal: facts.signal,
    timed_out: facts.timedOut,
    stopped_by: facts.stoppedBy,
    tree_owner: facts.tree.owner,
    tree_finalized: facts.tree.finalized,
  };
  if (treeError) summary.tree_error = treeError;
  return summary;
}

function makeRunState({ scope, command, args, startedAt, startedMs, timeoutMs }) {
  return {
    scope,
    command,
    args,
    startedAt,
    startedMs,
    timeoutMs,
    timedOut: false,
    stoppedBy: undefined,
    treeError: "",
    treeFacts: null,
    settled: false,
    timer: null,
    stopTimer: null,

    cleanup: () => {},
  };
}

function stopForSignal(child, state, signal) {
  state.stoppedBy = state.stoppedBy || signal;
  if (child.ownedProcessControl) {
    try {
      fs.writeFileSync(path.join(child.ownedProcessControl, "stop"), "stop\n", { flag: "wx" });
    } catch (error) {
      if (error.code !== "EEXIST") state.treeError = error.message;
    }
    if (!state.stopTimer) state.stopTimer = setTimeout(() => {
      state.treeError = "native supervisor did not finish the stop request";
      // Killing the Unix supervisor would abandon its separate owned group.
      // Windows Job close itself stops members; a missing receipt still fails.
      if (process.platform === "win32") child.kill("SIGKILL");
    }, 8_000);
    return;
  }

  const tree = finalizeProcessTree(child.pid, { groupCheck: false });
  if (!tree.ok) state.treeError = tree.error || `process_tree status=${tree.status}`;
}

function registerStopSignals(child, state, stop) {
  const handlers = {
    onSigint: () => stop("SIGINT"),
    onSigterm: () => stop("SIGTERM"),
  };
  process.on("SIGINT", handlers.onSigint);
  process.on("SIGTERM", handlers.onSigterm);
  return handlers;
}

function scheduleTimeout(state, stop) {
  if (!(Number.isFinite(state.timeoutMs) && state.timeoutMs > 0)) return;
  state.timer = setTimeout(() => {
    state.timedOut = true;
    stop("SIGKILL");
  }, state.timeoutMs);
}

function cleanupStopHandlers(state, handlers) {
  if (state.timer) clearTimeout(state.timer);
  if (state.stopTimer) clearTimeout(state.stopTimer);

  process.removeListener("SIGINT", handlers.onSigint);
  process.removeListener("SIGTERM", handlers.onSigterm);
}

function installStopHandlers(child, state) {
  const stop = (signal) => stopForSignal(child, state, signal);
  const handlers = registerStopSignals(child, state, stop);
  scheduleTimeout(state, stop);
  return () => cleanupStopHandlers(state, handlers);
}

function finishRun(state, resolve, extra) {
  if (state.settled) return;
  state.settled = true;
  state.cleanup();
  const summary = {
    command: state.command,
    args: state.args,
    started_at: state.startedAt,
    duration_ms: Date.now() - state.startedMs,
    ...extra,
  };
  resolve(summary);
}

function finalizeOnce(state) {
  if (!state.treeFacts) {
    // spawn 失败时没有可收口的子进程身份；这不是“已收口”，只是无可收口对象。
    state.treeFacts = state.childPid
      ? finalizeOwnedTree(state.scope, state.childPid, state.jobControl)
      : {
          attempted: false,
          ok: true,
          group_checked: false,
          skipped: "no-child-pid",
          owner: "this-run",
          finalized: true,
        };
  }
  return state.treeFacts;
}

function completeRun(state, resolve, code, signal) {
  const tree = finalizeOnce(state);
  finishRun(
    state,
    resolve,
    completionSummary({
      code,
      signal,
      timedOut: state.timedOut,
      stoppedBy: state.stoppedBy,
      stopError: state.treeError,
      tree,
    }),
  );
}

function spawnFailureResult(state, error) {
  return {
    command: state.command,
    args: state.args,
    started_at: state.startedAt,
    duration_ms: Date.now() - state.startedMs,
    exitCode: 1,
    timed_out: false,
    error: error.message,
  };
}

function wireChild(child, state, resolve) {
  child.on("error", (error) => {
    finishRun(state, resolve, {
      exitCode: 1,
      timed_out: state.timedOut,
      error: error.message,
    });
  });
  // stdio is inherited, not buffered by this owner. Exit is the real
  // completion boundary; the existing finalize path drains the owned tree.
  child.on("exit", (code, signal) => completeRun(state, resolve, code, signal));
}

function runInScope(scope, command, args, timeoutMs) {
  const state = makeRunState({
    scope,
    command,
    args,
    startedAt: new Date().toISOString(),
    startedMs: Date.now(),
    timeoutMs,
  });

  return new Promise((resolve) => {
    let child;
    try {
      child = spawnScoped(scope, command, args);
    } catch (error) {
      resolve(spawnFailureResult(state, error));
      return;
    }
    state.childPid = child.pid;
    state.jobControl = child.ownedProcessControl;
    if (child.ownedProcessStartError) state.treeError = child.ownedProcessStartError;

    state.cleanup = installStopHandlers(child, state);
    if (child.ownedProcessStartError) stopForSignal(child, state, "SIGTERM");

    wireChild(child, state, resolve);
  });
}

const RUN_OPTIONS = Object.freeze({
  "--timeout-ms": "timeoutMs",
  "--archive": "archiveDir",
  "--base": "baseDir",
  "--database-limit": "databaseLimit",
  "--database-purpose": "databasePurpose",
  "--database-source": "databaseSource",
  "--database-approval": "databaseApproval",

});

function applyRunOption(options, token, value) {
  if (token !== "--timeout-ms") {
    options[RUN_OPTIONS[token]] = value;
    return;
  }
  const timeoutMs = Number(value);
  if (!Number.isFinite(timeoutMs) || timeoutMs <= 0) {
    throw new TestEnvError("--timeout-ms 需要正数");
  }
  options.timeoutMs = timeoutMs;
}

function parseRunArgs(argv) {
  const options = { timeoutMs: 0, archiveDir: "", baseDir: "" };
  let index = 0;
  for (; index < argv.length; index += 1) {
    const token = argv[index];
    if (token === "--") {
      index += 1;
      break;
    }
    if (!RUN_OPTIONS[token]) throw new TestEnvError(`run 未知参数: ${token}`);
    const value = argv[index + 1];
    if (!nonEmptyString(value)) throw new TestEnvError(`${token} 需要参数`);
    applyRunOption(options, token, value);
    index += 1;
  }
  const [command, ...args] = argv.slice(index);
  if (!command) throw new TestEnvError("run 需要 -- 之后的命令");
  return { options, command, args };
}

function usage() {
  console.error(
    [
      "用法：node scripts/lib/test_env.mjs run [选项] -- COMMAND [ARGS...]",
      "  --timeout-ms N   超时后只回收本 run 子进程树，退出码 124",
      "  --archive DIR    将简明运行结果写入该证据目录（借用，不删除）",
      "  --base DIR       新建 owned scratch 的父目录（默认系统临时目录）",
      "  --database-limit N --database-purpose PURPOSE --database-source synthetic|PATH   人工确认后才允许本 run 创建最多 N 个数据库（含副本、内存库）",
      "  --database-approval JSON   已真实取得的作者对话授权；完整绑定本次命令、用途、来源、数量、父目录与全新 --archive 证据目录。不可复用。",

      "  node scripts/lib/test_env.mjs reap [--base DIR] [--older-than-ms N]",
      "                    显式归档 owner 已失联且过期的 owned scratch 到 <base>/.orphaned（不删除）",
    ].join("\n"),
  );
}

function parseRunArgsOrReport(argv) {
  const [subcommand, ...rest] = argv;
  if (subcommand !== "run") {
    usage();
    return null;
  }
  try {
    return parseRunArgs(rest);
  } catch (error) {
    console.error(`[test-env] ${error.message}`);
    return null;
  }
}

function openScopeOrReport(options) {
  try {
    return openTestRunScope(options);
  } catch (error) {
    console.error(`[test-env] 初始化运行作用域失败：${error.message}`);
    return null;
  }
}

function isTreeFailed(result) {
  return result.tree_error !== undefined || result.tree_finalized === false;
}

// owned 收口只在拥有者且树已收口时执行；树失败时保留可能仍在使用的 scratch。
// 借用路径交给 public close 自然 no-op。CLI 是唯一把 close 异常转换为
// cleanup_error 的边界；Node 测试 after 直接调用 close()，由 framework 接收异常
// 并真实失败。
function closeOwnedScope(scope, treeFailed) {
  if (scope.owned && treeFailed) return { removed: false };
  try {
    return scope.close();
  } catch (error) {
    return { removed: false, error: error.message };
  }
}

function scratchRetained(scope, result) {
  if (scope.borrowed) return Boolean(result.tree_error || result.cleanup_error);
  return result.scope_removed === false;
}

function archiveResultIfConfigured(scope, result) {
  if (!scope.archiveDir) return;
  try {
    result.archive = scope.archiveResult(result);
  } catch (error) {
    result.archive_error = error.message;
    result.exitCode = result.exitCode || 1;
  }
}

/**
 * CLI 的最终出口：先确定拥有的资源是否收口，再把同一份结果归档、输出、返回。
 * cleanup 失败不会被掩成子进程成功；归档失败也按非通过处理。
 */
function finalizeRun(scope, result) {
  const closed = closeOwnedScope(scope, isTreeFailed(result));
  result.scope_removed = Boolean(closed.removed);
  if (closed.error) result.cleanup_error = closed.error;
  if (result.cleanup_error) result.exitCode = result.exitCode || 1;
  result.scratch_retained = scratchRetained(scope, result);
  archiveResultIfConfigured(scope, result);
  return result;
}

function parseReapArgs(argv) {
  const options = {};
  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    const value = argv[index + 1];
    if (!nonEmptyString(value)) throw new TestEnvError(`${token} 需要参数`);
    if (token === "--base") options.baseDir = value;
    else if (token === "--older-than-ms") {
      const ms = Number(value);
      if (!Number.isFinite(ms) || ms < 0) throw new TestEnvError("--older-than-ms 需要非负数");
      options.olderThanMs = ms;
    } else {
      throw new TestEnvError(`reap 未知参数: ${token}`);
    }
    index += 1;
  }
  return options;
}

async function main(argv) {
  if (argv[0] === "reap") {
    try {
      const result = reapOrphanScopes(parseReapArgs(argv.slice(1)));
      console.log(JSON.stringify(result, null, 2));
      return 0;
    } catch (error) {
      console.error(`[test-env] ${error.message}`);
      return 64;
    }
  }
  const parsed = parseRunArgsOrReport(argv);
  if (!parsed) return 64;
  const scope = openScopeOrReport(parsed.options);
  if (!scope) return 1;
  let grant;
  const databaseRequested = parsed.options.databaseLimit !== undefined ||
    parsed.options.databasePurpose !== undefined || parsed.options.databaseSource !== undefined ||
    parsed.options.databaseApproval !== undefined;
  if (databaseRequested) {
    try {
      grant = await approveDatabaseRun(scope, Number(parsed.options.databaseLimit),
        parsed.options.databasePurpose, parsed.options.databaseSource, parsed.command, parsed.args,
        parsed.options.databaseApproval);
    } catch (error) {
      console.error("[test-env] " + error.message);
      scope.close();
      return 64;
    }
  }
  const result = await runInScope(scope, parsed.command, parsed.args, parsed.options.timeoutMs);
  if (grant) {
    // Capture the consumed allocation count before closing the owned scope.
    // No grant file survives as a reusable capability.
    result.database_approval = grant.authorization;
    try {
      result.database_claims = fs.readdirSync(path.join(scope.dir, ".database-claims"))
        .filter(name => /^\d+\.json$/u.test(name)).length;
    } catch (error) {
      // Missing accounting evidence must fail the run, not skip resource cleanup.
      result.database_claims = null;
      result.database_claim_error = error.message;
      result.exitCode = result.exitCode || 1;
    }
  }
  const final = finalizeRun(scope, result);
  console.error(`[test-env] ${describeRunResult(final, scope).join(" ")}`);
  return final.exitCode;
}

// 总结果身份：run/exit/耗时与原始子进程退出事实。
function describeCore(result, scope) {
  const parts = [`run=${scope.runId}`, `exit=${result.exitCode}`, `duration_ms=${result.duration_ms}`];
  if (result.child_exit_code !== undefined && result.child_exit_code !== null) {
    parts.push(`child_exit=${result.child_exit_code}`);
  }
  return parts;
}

function describeStopSignal(result) {
  const parts = [];
  if (result.stopped_by) parts.push(`stopped_by=${result.stopped_by}`);
  if (result.signal) parts.push(`signal=${result.signal}`);
  return parts;
}

function describeSignals(result) {
  return [...(result.timed_out ? ["timed_out=true"] : []), ...describeStopSignal(result)];
}

function describeField(name, value) {
  return value === undefined ? "" : `${name}=${value}`;
}

function describeErrorField(name, value) {
  return value === undefined ? "" : `${name}=${JSON.stringify(value)}`;
}

// 资源事实：进程树是否收口、归档是否写出；二者都是同一 run 的退出资源。
function describeResource(result) {
  return [
    describeField("tree_finalized", result.tree_finalized),
    describeErrorField("tree_error", result.tree_error),
    describeField("archive", result.archive),
    describeField("archive_error", result.archive_error),
  ].filter(Boolean);
}

function describeCleanupError(result) {
  return [describeErrorField("cleanup_error", result.cleanup_error)].filter(Boolean);
}

function describeScratch(result, scope) {
  if (!result.scratch_retained) return [];
  return [scope.borrowed ? `parent_scope=${scope.dir}` : `scratch_retained=${scope.dir}`];
}

function describeRunResult(result, scope) {
  return [
    ...describeCore(result, scope),
    ...describeSignals(result),
    ...describeResource(result),
    ...describeCleanupError(result),
    ...describeScratch(result, scope),
  ];
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  process.exitCode = await main(process.argv.slice(2));
}
