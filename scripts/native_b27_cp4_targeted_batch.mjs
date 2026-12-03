// B27 CP4/R08 V2 thin parent-batch adapter. No new native driver, provider lifecycle,
// verdict engine or retry path: five separately seeded B71 behavior episodes use the
// existing owned run scope, real UI driver and evidence consumer.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { execFileSync, spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import { createHash } from "node:crypto";
import { B27_SEED_SCRIPT, b27BatchRegistration, selectB27TargetedCase } from "./lib/quality/b27_cp4_targeted_cases.mjs";
import { authorVisibleScenarioSpec } from "./lib/native_ui/authoring_capture_evidence.mjs";
import { tianlongFixture } from "./lib/quality/tianlong_fixture.mjs";
import { ROOT, shaFile } from "./lib/native_ui/scenario_evidence.mjs";
import { getRuntimeProfile, expectedRuntimeFacts } from "./lib/native_ui/request_cost_runtime_recipe.mjs";

const jsonBytes = (value) => JSON.stringify(value, null, 2) + "\n";
const sha = (bytes) => createHash("sha256").update(bytes).digest("hex");
const writeNew = (file, value) => fs.writeFileSync(file, jsonBytes(value), { flag: "wx" });
const git = (...args) => execFileSync("git", args, { cwd: ROOT, encoding: "utf8" }).trim();

export function buildTargetedBatch(root = ROOT, head, localAttempt = null, workFixture = undefined,
  selectedCase = undefined) {
  assert(/^[a-f0-9]{40}$/u.test(head), "B27 exact source HEAD required");
  const parent = b27BatchRegistration(root, localAttempt, workFixture, selectedCase);
  assert(!fs.existsSync(parent.dir), "B27 batch already claimed; use a fresh local attempt");
  const episodes = parent.cases.map((caseId) => {
    const spec = authorVisibleScenarioSpec(caseId);
    const step = selectB27TargetedCase(caseId, root, workFixture);
    const profile = getRuntimeProfile(spec.runtime_profile);
    const pressure = expectedRuntimeFacts(profile.id).context_pressure;
    const dir = path.join(parent.dir, caseId);
    const manifest = {
      id: `${parent.identity.id}-${workFixture ? workFixture.id + "-" : ""}${parent.localAttempt ? parent.localAttempt + "-" : ""}${caseId}`,
      model: Object.fromEntries(["provider", "model", "thinking", "reasoning_effort", "max_tokens", "timeout_ms", "context_window"]
        .map((key) => [key, profile[key]])),
      runtime: { profile: profile.id,
        context_pressure: { window: pressure.window, maintenance_ratio: pressure.maintenance_ratio },
        auto_maintenance: profile.auto_maintenance, sync_summary_maintenance: profile.sync_summary_maintenance },
      budget: spec.budget,
      scenarios: [{ id: caseId, case_id: caseId, slice_id: spec.slice_id, message: step.expression,
        steps: [step], seed: { script: B27_SEED_SCRIPT, sha256: shaFile(path.join(root, B27_SEED_SCRIPT)) },
        targeted_parent: parent.identity, evidence: { dir } }],
    };
    const bytes = jsonBytes(manifest);
    return { case_id: caseId, dir, manifest, bytes, manifest_sha256: sha(bytes) };
  });
  return { parent, head, episodes };
}

function requireStableHead(head) {
  assert.equal(git("rev-parse", "HEAD"), head, "B27 source HEAD changed");
  assert.equal(git("status", "--porcelain"), "", "B27 requires a clean frozen source tree");
}

async function runBatch(batch) {
  requireStableHead(batch.head);
  assert(!process.env.NOVEL_TEST_RUN_DIR, "B27 parent must own its episode scopes");
  const endpoint = batch.parent.value.provider.endpoint;
  const response = await fetch(`${endpoint}/models`, { signal: AbortSignal.timeout(5000) });
  assert(response.ok, "B27 Splash preflight unavailable");
  const models = await response.json();
  assert(Array.isArray(models.data) && models.data.some((model) => model.id === batch.parent.value.provider.model),
    "B27 registered Splash model unavailable");
  requireStableHead(batch.head);
  // Atomic single claim. Never delete or reuse this directory, including after failure.
  fs.mkdirSync(batch.parent.dir);
  fs.writeFileSync(path.join(batch.parent.dir, "original-preregistration.json"), batch.parent.bytes, { flag: "wx" });
  writeNew(path.join(batch.parent.dir, "provider-preflight.json"), { endpoint, at: new Date().toISOString(), models });
  const episodes = batch.episodes.map((episode) => {
    const file = path.join(batch.parent.dir, `preregistration-${episode.case_id}.json`);
    fs.writeFileSync(file, episode.bytes, { flag: "wx" });
    return { case_id: episode.case_id, dir: episode.dir, file, manifest_sha256: episode.manifest_sha256 };
  });
  writeNew(path.join(batch.parent.dir, "batch-plan.json"), {
    parent: batch.parent.identity, source_head: batch.head, episodes,
    budget: { batches: 1, same_cause_retries: 0, ...(batch.parent.localAttempt ? { local_evaluation: "unlimited" } : {}) },
    semantic_status: "pending_independent_review",
  });
  const results = [];
  let stop = null;
  for (const [index, episode] of batch.episodes.entries()) {
    const registered = episodes[index];
    if (stop) { results.push({ case_id: episode.case_id, status: "not_run", reason: stop }); continue; }
    try { requireStableHead(batch.head); }
    catch (error) { stop = error.message; results.push({ case_id: episode.case_id, status: "not_run", reason: stop }); continue; }
    const logFile = path.join(batch.parent.dir, `${episode.case_id}.runner.log`);
    const archive = path.join(batch.parent.dir, `${episode.case_id}.scope`);
    writeNew(path.join(batch.parent.dir, `${episode.case_id}.attempt.json`),
      { case_id: episode.case_id, at: new Date().toISOString(), manifest_sha256: episode.manifest_sha256 });
    const fd = fs.openSync(logFile, "wx");
    let result;
    try {
      result = spawnSync(process.execPath, ["scripts/lib/test_env.mjs", "run",
        "--timeout-ms", String(episode.manifest.budget.scenario_seconds * 1000), "--archive", archive, "--",
        "bash", "scripts/native_b71_batch.sh", `b27-cp4-${batch.parent.identity.work_fixture ? batch.parent.identity.work_fixture.id + "-" : ""}${batch.parent.localAttempt ?? "20261113"}-${episode.case_id.toLowerCase()}`],
        { cwd: ROOT, stdio: ["ignore", fd, fd], env: { ...process.env,
          B71_SLICE: "b71-first-consumer", B71_PROVIDER: "splash", B71_BEHAVIOR_CASE: episode.case_id,
          B71_LIVE_PREREGISTRATION: registered.file, B71_BEHAVIOR_ARTIFACT_DIR: episode.dir,
          NOVEL_SPLASH_ENDPOINT: endpoint } });
    } finally { fs.closeSync(fd); }
    const records = fs.existsSync(archive) ? fs.readdirSync(archive).filter((name) => name.endsWith(".json")) : [];
    const scope = records.length === 1 ? JSON.parse(fs.readFileSync(path.join(archive, records[0]), "utf8")) : null;
    const cleaned = scope?.scope?.owned === true && scope?.tree_finalized === true &&
      !scope?.cleanup_error && !scope?.tree_error && !scope?.archive_error;
    const summaryPath = path.join(episode.dir, "summary.json");
    const summary = fs.existsSync(summaryPath) ? JSON.parse(fs.readFileSync(summaryPath, "utf8")) : null;
    const passed = result?.status === 0 && cleaned && summary?.mechanism_pass === true;
    const observed = { case_id: episode.case_id, exit_code: result?.status ?? null, signal: result?.signal ?? null,
      error: result?.error?.message ?? null, cleaned, status: passed ? "mechanism_pass" : "failed",
      semantic_status: "pending_independent_review", summary_sha256: summary ? shaFile(summaryPath) : null };
    writeNew(path.join(batch.parent.dir, `${episode.case_id}.result.json`), observed);
    results.push(observed);
    if (!cleaned) stop = "previous episode process ownership not closed";
  }
  const outcome = { parent: batch.parent.identity, source_head: batch.head, results,
    scope: batch.parent.identity.case_scope ? "single_case" : "five_case_matrix",
    full_matrix: !batch.parent.identity.case_scope,
    mechanism_pass: results.every((entry) => entry.status === "mechanism_pass"),
    semantic_status: "pending_independent_review", pass: false };
  writeNew(path.join(batch.parent.dir, "batch-summary.json"), outcome);
  return outcome;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const mode = process.argv[2], args = process.argv.slice(3);
  const usage = "usage: node scripts/native_b27_cp4_targeted_batch.mjs --plan|--run [--local-attempt ID [--corpus tianlong-v1|original] [--case CASE]]";
  assert(["--plan", "--run"].includes(mode) && args.length % 2 === 0, usage);
  const options = new Map();
  for (let i = 0; i < args.length; i += 2) {
    assert(["--local-attempt", "--corpus", "--case"].includes(args[i]) &&
      !options.has(args[i]) && !args[i + 1].startsWith("--"), usage);
    options.set(args[i], args[i + 1]);
  }
  const attempt = options.get("--local-attempt") ?? null;
  const corpus = options.get("--corpus") ?? "tianlong-v1";
  assert((attempt !== null || options.size === 0) && ["tianlong-v1", "original"].includes(corpus), usage);
  const workFixture = attempt !== null && corpus !== "original" ? tianlongFixture(ROOT).binding : undefined;
  const batch = buildTargetedBatch(ROOT, git("rev-parse", "HEAD"), attempt, workFixture, options.get("--case"));
  if (mode === "--plan") {
    console.log(jsonBytes({ parent: batch.parent.identity, source_head: batch.head, source_clean: git("status", "--porcelain") === "",
      evidence_dir: batch.parent.dir, scope: batch.parent.identity.case_scope ? "single_case" : "five_case_matrix",
      full_matrix: !batch.parent.identity.case_scope, episodes: batch.episodes.map(({ case_id, dir, manifest_sha256, manifest }) =>
        ({ case_id, dir, manifest_sha256, input: manifest.scenarios[0].message })),
      budget: { batches: 1, same_cause_retries: 0, ...(batch.parent.localAttempt ? { local_evaluation: "unlimited" } : {}) },
      status: "plan_only_not_consumed" }));
  } else {
    const result = await runBatch(batch);
    console.log(jsonBytes(result));
    if (!result.mechanism_pass) process.exitCode = 1;
  }
}
