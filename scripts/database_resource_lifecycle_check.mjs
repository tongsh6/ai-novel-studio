// Positive B84 CP5 probe. Run only under a human-approved test_env grant
// for at most three synthetic DBs; the outer owner releases all resources.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { spawnSync } from "node:child_process";
import { fileURLToPath, pathToFileURL } from "node:url";
import { DatabaseSync, primaryDatabasePath, copyDatabaseFile,
  assertExistingDatabase, provisionDatabase } from "./lib/database_resource.mjs";

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));
const primary = primaryDatabasePath(); // must reject before any mutation
const scope = fs.realpathSync(process.env.NOVEL_TEST_RUN_DIR);
const grant = JSON.parse(fs.readFileSync(path.join(scope, ".novel-test-db-grant.json"), "utf8"));
assert.equal(grant.limit, 3);
assert.equal(grant.source, "synthetic");
assert.equal(process.env.NOVEL_DB_PATH, primary);
assert.ok(!fs.existsSync(primary), "positive probe needs a fresh run");
const call = (command, args, env = process.env) => {
  const result = spawnSync(command, args, { cwd: root, env, encoding: "utf8" });
  assert.equal(result.error, undefined);
  assert.equal(result.status, 0, result.stdout + result.stderr);
  return result.stdout;
};

call("bash", ["-c", "source scripts/lib/test_env.sh && novel_test_db_prepare --quiet"]);
assert.equal(assertExistingDatabase(primary), primary);

// Actual Ecto connection to the migrated synthetic DB, without starting web
// or model providers. Test Sandbox must acquire a real connection.
const elixir = [
  "{:ok, _} = Application.ensure_all_started(:novel_persistence)",
  "repo = NovelPersistence.Repo",
  "Ecto.Adapters.SQL.Sandbox.mode(repo, :manual)",
  ":ok = Ecto.Adapters.SQL.Sandbox.checkout(repo)",
  "try do",
  "  rows = Ecto.Adapters.SQL.query!(repo, \"PRAGMA database_list\").rows",
  "  path = System.fetch_env!(\"NOVEL_DB_PATH\")",
  "  unless Enum.any?(rows, fn [_, name, file] -> name == \"main\" and file == path end), do: raise(\"wrong database\")",
  "after",
  "  Ecto.Adapters.SQL.Sandbox.checkin(repo)",
  "  Application.stop(:novel_persistence)",
  "end"
].join("\n");
call("mix", ["run", "--no-start", "-e", elixir], { ...process.env, MIX_ENV: "test" });

let db = new DatabaseSync(primary);
try {
  db.exec("CREATE TABLE b84_lifecycle_probe (value INTEGER NOT NULL)");
  db.exec("INSERT INTO b84_lifecycle_probe VALUES (1)");
  db.exec("PRAGMA wal_checkpoint(TRUNCATE)");
} finally { db.close(); }

const copy = path.join(scope, "work", "cp5-copy.sqlite3");
copyDatabaseFile(primary, copy);
db = new DatabaseSync(copy);
try {
  assert.equal(db.prepare("SELECT value FROM b84_lifecycle_probe").get().value, 1);
  db.exec("UPDATE b84_lifecycle_probe SET value=2");
} finally { db.close(); }
db = new DatabaseSync(primary, { readOnly: true });
try { assert.equal(db.prepare("SELECT value FROM b84_lifecycle_probe").get().value, 1); }
finally { db.close(); }

// A killed child leaves a real database and potentially WAL/SHM. Its
// connection is closed by the OS; the enclosing owner must reclaim the files.
const abrupt = path.join(scope, "work", "cp5-abrupt.sqlite3");
const moduleUrl = pathToFileURL(path.join(root, "scripts/lib/database_resource.mjs")).href;
const child = spawnSync(process.execPath, ["--input-type=module", "-e",
  "import { DatabaseSync, provisionDatabase } from " + JSON.stringify(moduleUrl) + "; " +
  "const db = new DatabaseSync(provisionDatabase(process.argv[1])); db.exec('PRAGMA journal_mode=WAL'); " +
  "db.exec('CREATE TABLE cp5_abrupt (id INTEGER)'); db.exec('INSERT INTO cp5_abrupt VALUES (1)'); " +
  "process.kill(process.pid, 'SIGKILL');", abrupt], { encoding: "utf8" });
assert.equal(child.signal, "SIGKILL", child.stdout + child.stderr);
assert.equal(assertExistingDatabase(abrupt), abrupt);

// Assert the grant is exhausted *without* making a fourth allocation.
const claims = fs.readdirSync(path.join(scope, ".database-claims")).filter(n => /^\d+\.json$/.test(n));
assert.equal(claims.length, 3);
// No fourth file may be created. Validate both ordinary open and explicit
// allocation rejection; the synthetic run's three claims are already used.
const extra = path.join(scope, "work", "cp5-must-not-exist.sqlite3");
assert.throws(() => new DatabaseSync(extra), /ENOENT|already exist/);
assert.throws(() => provisionDatabase(extra), /creation limit exhausted/);
assert.equal(fs.existsSync(extra), false);
console.log(JSON.stringify({ schema: "b84-db-positive-probe/v1", scope, claims: claims.length,
  migration: "passed", ecto_bound_path: "passed", copy_isolation: "passed",
  killed_child: "observed", cleanup: "must_be_verified_by_outer_owner" }));
