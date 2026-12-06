// Database allocation is a capability of an explicitly approved test_env run,
// not a default of a SQLite constructor or an environment variable.
import fs from "node:fs";
import { createHash } from "node:crypto";
import { spawnSync } from "node:child_process";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { createInterface } from "node:readline/promises";
import { DatabaseSync as NativeDatabaseSync } from "node:sqlite";

const RUN_DIR_ENV = "NOVEL_TEST_RUN_DIR";
const OWNER_FILE = ".novel-test-run-owner.json";
const GRANT_FILE = ".novel-test-db-grant.json";
const CLAIMS_DIR = ".database-claims";
const DB_BINDING = "database-resource.json";
export const PRIMARY_DB_REL = "database/ai_novel_studio_test.sqlite3";

const readJson = file => JSON.parse(fs.readFileSync(file, "utf8"));
const fail = message => { throw new Error("database-resource: " + message); };
const within = (root, target) => target.startsWith(root + path.sep);
const alive = pid => {
  if (!Number.isSafeInteger(pid) || pid <= 0) return false;
  try { process.kill(pid, 0); return true; }
  catch (error) { return error.code === "EPERM"; }
};

function ownerAt(dir) {
  if (!dir || !path.isAbsolute(dir)) fail("an active test_env run is required");
  const root = fs.realpathSync(dir);
  const marker = readJson(path.join(root, OWNER_FILE));
  if (marker.kind !== "ai-novel-test-run" || marker.owner !== "test-env" ||
      typeof marker.runId !== "string" || !alive(marker.pid)) {
    fail("missing or inactive test_env owner");
  }
  return { root, marker };
}

function validGrant(owner, grant) {
  return grant?.kind === "ai-novel-db-grant/v1" &&
    grant.runId === owner.marker.runId && grant.ownerPid === owner.marker.pid &&
    Number.isSafeInteger(grant.limit) && grant.limit > 0 &&
    typeof grant.purpose === "string" && grant.purpose.trim() !== "" &&
    typeof grant.confirmedAt === "string" && typeof grant.source === "string";
}

function approvedOwner(dir = process.env[RUN_DIR_ENV]) {
  const owner = ownerAt(dir);
  const file = path.join(owner.root, GRANT_FILE);
  if (!fs.existsSync(file)) fail("database creation/use requires explicit maintainer approval for this run");
  const grant = readJson(file);
  if (!validGrant(owner, grant)) fail("invalid database grant for this run");
  return { ...owner, grant };
}

// The human decision belongs to the maintainer/orchestrator. A conversation
// approval record binds an already obtained decision to this exact invocation;
// it is an auditable caller attestation, NOT cryptographic identity evidence.
// Without such a record, obtain the decision directly at a human terminal.
export function validateExternalDatabaseApproval(raw, expected) {
  let record;
  try { record = JSON.parse(raw); }
  catch { fail("invalid external database approval record"); }
  if (record?.kind !== "maintainer-database-approval/v1" ||
      record.channel !== "maintainer-conversation" || record.decision !== "approved" ||
      typeof record.reference !== "string" || !record.reference.trim() ||
      typeof record.response !== "string" || !record.response.trim() ||
      record.limit !== expected.limit || record.purpose !== expected.purpose ||
      record.source !== expected.source || record.baseDir !== expected.baseDir ||
      !path.isAbsolute(expected.archiveDir ?? "") || record.archiveDir !== expected.archiveDir ||
      !Array.isArray(record.command) ||
      JSON.stringify(record.command) !== JSON.stringify(expected.command)) {
    fail("external database approval does not match this exact run");
  }
  return {
    kind: record.kind, channel: record.channel, decision: record.decision,
    reference: record.reference, response: record.response,
    limit: expected.limit, purpose: expected.purpose, source: expected.source,
    baseDir: expected.baseDir, archiveDir: expected.archiveDir, command: expected.command,
  };
}

// Reuse the existing evidence destination as a single-use admission receipt.
// Reserve it atomically before allocating anything. A failed/aborted run also
// consumes this invocation's receipt; retry requires a fresh human decision.
// This is replay protection for ordinary callers, not identity authentication.
export function reserveApprovalEvidence(scope, authorization) {
  const dir = authorization.archiveDir;
  if (dir !== scope.archiveDir || !path.isAbsolute(dir ?? "") ||
      path.resolve(dir) !== dir || dir === scope.dir || within(scope.dir, dir) ||
      within(dir, scope.dir)) {
    fail("external approval requires a separate canonical evidence directory");
  }
  const parent = path.dirname(dir);
  if (fs.realpathSync(parent) !== parent) fail("approval evidence parent must be canonical");
  try {
    fs.mkdirSync(dir, { mode: 0o700 });
  } catch (error) {
    if (error.code === "EEXIST") fail("approval evidence already reserved; do not replay this decision");
    throw error;
  }
  fs.writeFileSync(path.join(dir, "database-approval.json"), JSON.stringify({
    kind: "ai-novel-db-approval-admission/v1",
    runId: scope.runId, authorization, admittedAt: new Date().toISOString()
  }, null, 2), { flag: "wx", mode: 0o600 });
}

export async function approveDatabaseRun(scope, limit, purpose, source, command, args, externalApproval) {
  if (!scope.owned) fail("a borrowed scope cannot request a new database grant");
  if (!Number.isSafeInteger(limit) || limit <= 0 ||
      typeof purpose !== "string" || purpose.trim() === "") {
    fail("a positive database limit and a concrete purpose are required");
  }
  if (source !== "synthetic" && (typeof source !== "string" || !path.isAbsolute(source))) {
    fail("database source must be synthetic or one explicit absolute source path");
  }
  if (process.platform === "win32") {
    fail("Windows engineering database runs are blocked until process-tree ownership is verified");
  }
  const owner = ownerAt(scope.dir);
  if (owner.marker.pid !== process.pid) fail("only the live run owner can request approval");
  const plan = { limit, purpose, source, baseDir: path.dirname(owner.root), archiveDir: scope.archiveDir, command: [command, ...args] };
  let authorization;
  if (externalApproval !== undefined) {
    // The calling agent MUST have actually obtained this concrete approval.
    // This is not an alternative to consent, and is never used by ordinary CI.
    authorization = validateExternalDatabaseApproval(externalApproval, plan);
    reserveApprovalEvidence(scope, authorization);

  } else {
    if (!process.stdin.isTTY || !process.stderr.isTTY) {
      fail("database approval must come from a maintainer's interactive terminal or an explicit prior conversation decision");
    }
    const prompt = createInterface({ input: process.stdin, output: process.stderr });
    let answer;
    try {
      process.stderr.write([
        "Database creation approval",
        "Purpose: " + purpose,
        "Command: " + JSON.stringify([command, ...args]),
        "Data source: " + source,
        "Owned directory: " + owner.root,
        "Maximum new databases (including copies and memory DBs): " + limit,
        "All owned databases and sidecars will be reclaimed at run exit.",
        "Do not use this for real author data."
      ].join("\n") + "\n");
      answer = await prompt.question("Type CREATE " + limit + " to approve this run: ");
    } finally { prompt.close(); }
    if (answer !== "CREATE " + limit) fail("maintainer did not approve database creation");
    authorization = { channel: "maintainer-terminal", decision: "approved", ...plan };
  }
  const grant = {
    kind: "ai-novel-db-grant/v1", runId: owner.marker.runId,
    ownerPid: owner.marker.pid, limit, purpose, source, confirmedAt: new Date().toISOString(),
    authorization
  };
  fs.mkdirSync(path.join(owner.root, CLAIMS_DIR), { mode: 0o700 });
  fs.writeFileSync(path.join(owner.root, GRANT_FILE), JSON.stringify(grant),
    { flag: "wx", mode: 0o600 });
  // The caller must retain this non-database evidence when closing the scope.
  return grant;
}

// Caller paths must be physical, and all created/copied resources must remain
// below the exact owned scope. Check existing ancestors before creating dirs.
function ownedTarget(owner, file) {
  if (typeof file !== "string" || !path.isAbsolute(file) ||
      file.startsWith("file:") || /[?#%\0]/u.test(file)) {
    fail("an absolute physical database path is required");
  }
  const target = path.resolve(file);
  if (!within(owner.root, target)) fail("database target is outside the approved run");
  let parent = path.dirname(target);
  while (!fs.existsSync(parent)) parent = path.dirname(parent);
  if (fs.realpathSync(parent) !== parent) fail("database target crosses a symbolic link");
  return target;
}

function regularExisting(file) {
  if (typeof file !== "string" || !path.isAbsolute(file) || /[?#%\0]/u.test(file)) {
    fail("an absolute physical database path is required");
  }
  const target = path.resolve(file);
  const st = fs.lstatSync(target);
  if (!st.isFile() || st.isSymbolicLink() || fs.realpathSync(target) !== target) {
    fail("not a regular canonical database file: " + target);
  }
  return target;
}
function claim(owner, target, operation) {
  const dir = path.join(owner.root, CLAIMS_DIR);
  for (let index = 1; index <= owner.grant.limit; index++) {
    const slot = path.join(dir, String(index) + ".json");
    try {
      fs.writeFileSync(slot, JSON.stringify({
        runId: owner.marker.runId, target, operation, claimedAt: new Date().toISOString()
      }), { flag: "wx", mode: 0o600 });
      return slot;
    } catch (error) {
      if (error.code !== "EEXIST") throw error;
    }
  }
  fail("approved database creation limit exhausted");
}

function allocationIdentity(file) {
  const st = fs.lstatSync(file, { bigint: true });
  if (!st.isFile() || st.isSymbolicLink() || st.nlink !== 1n) {
    fail("database allocation must be a regular file without aliases");
  }
  return { dev: String(st.dev), ino: String(st.ino), birth: String(st.birthtimeNs) };
}

function recordAllocation(slot, target) {
  fs.writeFileSync(slot + ".allocation", JSON.stringify(allocationIdentity(target)),
    { flag: "wx", mode: 0o600 });
}

function hasClaim(owner, target) {
  const dir = path.join(owner.root, CLAIMS_DIR);
  const actual = allocationIdentity(target);
  for (let index = 1; index <= owner.grant.limit; index++) {
    const slot = path.join(dir, String(index) + ".json");
    if (!fs.existsSync(slot) || !fs.existsSync(slot + ".allocation")) continue;
    const value = readJson(slot);
    const expected = readJson(slot + ".allocation");
    // Fixture publication renames the staging directory within the same owner.
    // Track the actual allocated file, not the obsolete staging pathname.
    if (value.runId === owner.marker.runId &&
        expected.dev === actual.dev && expected.ino === actual.ino &&
        expected.birth === actual.birth) return true;
  }
  return false;
}

export function assertExistingDatabase(file) {
  const owner = approvedOwner();
  const target = ownedTarget(owner, file);
  regularExisting(target);
  if (!hasClaim(owner, target)) fail("database is not allocated by this run owner: " + target);
  return target;
}

export function approvedDatabaseTarget(file) {
  return ownedTarget(approvedOwner(), file);
}

export function primaryDatabasePath(dir = process.env[RUN_DIR_ENV]) {
  const owner = approvedOwner(dir);
  return path.join(owner.root, PRIMARY_DB_REL);
}

// Allocation of one empty file is itself counted as database creation. Only
// an approved run may call it, and it never resets or replaces an existing file.
export function provisionDatabase(file) {
  const owner = approvedOwner();
  const target = ownedTarget(owner, file);
  if (fs.existsSync(target)) return assertExistingDatabase(target);
  fs.mkdirSync(path.dirname(target), { recursive: true });
  if (fs.realpathSync(path.dirname(target)) !== path.dirname(target)) fail("database parent changed");
  const slot = claim(owner, target, "create");
  fs.closeSync(fs.openSync(target, "wx", 0o600));
  recordAllocation(slot, target);
  return target;
}

export function assertApprovedDatabaseSource(source) {
  const owner = approvedOwner();
  const from = regularExisting(path.resolve(source));
  if (within(owner.root, from)) {
    if (!hasClaim(owner, from)) fail("unallocated source database in run");
  } else if (owner.grant.source === "synthetic" || path.resolve(owner.grant.source) !== from) {
    fail("external source database was not explicitly approved");
  }
  return from;
}

// A byte copy is only valid for a checkpointed, stable source. Do not treat it
// as SQLite's online backup API, and never copy sidecars as independent payloads.
export function checkpointedCopyFacts(file) {
  const source = regularExisting(file);
  for (const suffix of ["-wal", "-journal", "-shm"]) {
    const sidecar = source + suffix;
    let st;
    try { st = fs.lstatSync(sidecar); }
    catch (error) { if (error.code === "ENOENT") continue; throw error; }
    if (!st.isFile() || st.isSymbolicLink() || st.nlink !== 1) fail("unsafe SQLite sidecar: " + sidecar);
    if (suffix !== "-shm" && st.size > 0) fail("uncheckpointed database source: " + sidecar);
  }
  const stat = fs.lstatSync(source, { bigint: true });
  return {
    dev: String(stat.dev), ino: String(stat.ino), size: String(stat.size),
    mtime: String(stat.mtimeNs), ctime: String(stat.ctimeNs)
  };
}

export function copyDatabaseFile(source, file) {
  const owner = approvedOwner();
  const target = ownedTarget(owner, file);
  const from = assertApprovedDatabaseSource(source);
  const external = !within(owner.root, from);
  const assertClosedExternal = () => {
    if (!external) return;
    const result = spawnSync("lsof", ["-t", from], { encoding: "utf8", timeout: 5000 });
    if (result.error || result.status !== 1 || result.stdout.trim() || result.stderr.trim()) {
      fail("external snapshot source must be demonstrably closed");
    }
  };
  assertClosedExternal();
  const before = checkpointedCopyFacts(from);
  if (fs.existsSync(target)) fail("refuse to overwrite a database copy");
  fs.mkdirSync(path.dirname(target), { recursive: true });
  if (fs.realpathSync(path.dirname(target)) !== path.dirname(target)) fail("database parent changed");
  const slot = claim(owner, target, "copy");
  fs.copyFileSync(from, target, fs.constants.COPYFILE_EXCL);
  assertClosedExternal();
  const after = checkpointedCopyFacts(from);
  if (JSON.stringify(before) !== JSON.stringify(after)) {
    // Preserve the consumed allocation count. The owner will reclaim the
    // invalid destination; it never becomes an admitted resource.
    fail("database source changed while copying");
  }
  if (String(fs.statSync(target, { bigint: true }).size) !== before.size) {
    fail("database copy size mismatch");
  }
  fs.chmodSync(target, 0o600);
  recordAllocation(slot, target);
  return target;
}


// File-backed connections only open existing resources. Creation is an
// explicit provisionDatabase/copyDatabaseFile operation by the run owner.
// SQLite URI mode also prevents implicit recreation after a file disappears.
export class DatabaseSync extends NativeDatabaseSync {
  constructor(location, options = {}) {
    if (options.open === false) fail("deferred database opens are not supported by the resource contract");
    if (location === ":memory:") {
      const owner = approvedOwner();
      claim(owner, ":memory:", "memory");
      super(location, options);
      return;
    }
    const file = path.resolve(String(location));
    const physical = options.readOnly === true ? regularExisting(file) : assertExistingDatabase(file);
    const uri = pathToFileURL(physical);
    uri.searchParams.set("mode", options.readOnly === true ? "ro" : "rw");
    super(uri.href, options);
  }
}

// Evidence carries only a binding; each independent native scenario has an
// isolated location under the same approved outer run. Bindings do not allocate.
export function nativeDatabasePath(root, artifactDir) {
  const id = createHash("sha256").update(artifactDir).digest("hex");
  return path.join(root, "native", id, PRIMARY_DB_REL);
}

function bindNative(artifactDir) {
  const owner = approvedOwner();
  const dir = fs.realpathSync(artifactDir);
  const target = ownedTarget(owner, nativeDatabasePath(owner.root, dir));
  // A canonical evidence directory must never be rebound within this run.
  const recordDir = path.dirname(path.dirname(target));
  fs.mkdirSync(path.dirname(recordDir), { recursive: true });
  fs.mkdirSync(recordDir);
  const value = {
    kind: "ai-novel-db-binding/v1", runId: owner.marker.runId, artifact: dir, path: target
  };
  const payload = JSON.stringify(value);
  fs.writeFileSync(path.join(recordDir, DB_BINDING), payload, { flag: "wx", mode: 0o600 });
  fs.writeFileSync(path.join(dir, DB_BINDING), payload, { flag: "wx", mode: 0o600 });
  return target;
}

// The development resource is borrowed, not allocated. Only this fixed path
// may be bound, and only while the owning process scope is alive.
function developmentDatabasePath() {
  return regularExisting(path.resolve(path.dirname(fileURLToPath(import.meta.url)),
    "../../priv/ai_novel_studio_dev.db"));
}

function bindDevelopment(artifactDir) {
  const owner = ownerAt(process.env[RUN_DIR_ENV]);
  const dir = fs.realpathSync(artifactDir);
  const target = developmentDatabasePath();
  const busy = spawnSync("lsof", ["-t", target], { encoding: "utf8", timeout: 5000 });
  if (busy.error || busy.status !== 1 || busy.stdout.trim() || busy.stderr.trim()) {
    fail("development database is not demonstrably idle");
  }
  const value = {
    kind: "ai-novel-db-binding/v1", role: "development",
    runId: owner.marker.runId, artifact: dir, path: target,
    identity: allocationIdentity(target)
  };
  const payload = JSON.stringify(value);
  fs.writeFileSync(path.join(owner.root, DB_BINDING), payload, { flag: "wx", mode: 0o600 });
  fs.writeFileSync(path.join(dir, DB_BINDING), payload, { flag: "wx", mode: 0o600 });
  return target;
}

export function databasePathForEvidence(dir) {
  const binding = path.join(dir, DB_BINDING);
  if (fs.existsSync(binding)) {
    const artifact = fs.realpathSync(dir);
    const value = readJson(binding);
    if (value.role === "development") {
      const owner = ownerAt(process.env[RUN_DIR_ENV]);
      const expected = developmentDatabasePath();
      const ownerRecord = path.join(owner.root, DB_BINDING);
      if (value.kind !== "ai-novel-db-binding/v1" || value.runId !== owner.marker.runId ||
          value.artifact !== artifact || value.path !== expected ||
          JSON.stringify(value.identity) !== JSON.stringify(allocationIdentity(expected)) ||
          !fs.existsSync(ownerRecord) ||
          fs.readFileSync(binding, "utf8") !== fs.readFileSync(ownerRecord, "utf8")) {
        fail("retired or mismatched development database binding");
      }
      return expected;
    }
    const owner = approvedOwner();
    const expected = ownedTarget(owner, nativeDatabasePath(owner.root, artifact));
    const ownerRecord = path.join(path.dirname(path.dirname(expected)), DB_BINDING);
    if (value.kind !== "ai-novel-db-binding/v1" ||
        value.runId !== owner.marker.runId || value.artifact !== artifact ||
        value.path !== expected || !fs.existsSync(ownerRecord) ||
        fs.readFileSync(binding, "utf8") !== fs.readFileSync(ownerRecord, "utf8")) {
      fail("retired or mismatched native database binding");
    }
    return expected;
  }
  // Unit fixture directories are themselves in scratch, unlike retained artifacts.
  const owner = ownerAt(process.env[RUN_DIR_ENV]);
  return ownedTarget(owner, path.resolve(dir, PRIMARY_DB_REL));
}

// Use a validated existing allocation inherited by a nested consumer; a caller
// cannot use a path selector as permission to allocate elsewhere.
export function inheritedDatabasePath(dir, candidate) {
  const owner = approvedOwner(dir);
  const primary = path.join(owner.root, PRIMARY_DB_REL);
  if (!candidate || candidate === primary) return primary;
  const target = ownedTarget(owner, candidate);
  if (!hasClaim(owner, target)) fail("nested database selection is not allocated");
  return target;
}
function main(args) {
  const [action, target, ...extra] = args;
  if (extra.length) fail("unexpected database resource arguments");
  switch (action) {
    case "primary-path": return primaryDatabasePath();
    case "prepare-primary": return provisionDatabase(primaryDatabasePath());
    case "assert-existing": return assertExistingDatabase(target);
    case "provision": return provisionDatabase(target);
    case "bind-native": return bindNative(target);
    case "bind-development": return bindDevelopment(target);
    case "prepare-native": return provisionDatabase(databasePathForEvidence(target));
    default: fail("unknown database resource action");
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try { const result = main(process.argv.slice(2)); if (result) console.log(result); }
  catch (error) { console.error(error.message); process.exitCode = 64; }
}
