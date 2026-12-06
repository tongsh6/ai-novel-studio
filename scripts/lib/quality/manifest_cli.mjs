#!/usr/bin/env node
// B41 CP1：质量 manifest 统一 CLI。
//
// quality_manifest_check.sh（门禁）与 quality_accept.sh（单场景执行）
// 都通过本 CLI 读取独立场景文件，目录即场景集合。
//
// 用法：
//   node scripts/lib/quality/manifest_cli.mjs validate [--root <dir>]
//   node scripts/lib/quality/manifest_cli.mjs list [--root <dir>]
//   node scripts/lib/quality/manifest_cli.mjs field <scenario-id> <field> [--root <dir>]
//   node scripts/lib/quality/manifest_cli.mjs evidence <scenario-id> <artifact-dir> [--root <dir>]
// 证据检查只报告完整性，不独立签收产品。

import fs from "node:fs";
import path from "node:path";
import {
  DEFAULT_PROJECT_ROOT,
  loadProject,
  scenarioById,
  scenarioRunner,
  validate,
} from "./manifest.mjs";

// 直接核对本次原始证据；实际业务判据由原生 verifier 承担。
const EVIDENCE_PATTERNS = {
  screenshot: [/\.(png|jpe?g)$/i],
  native_screenshots: [/\.(png|jpe?g)$/i],
  app_jsonl: [/^app-log\/.*\.jsonl$/i, /^app-log\.jsonl?$/i],
  summary_json: [/^summary\.json$/i],
  llm_http_log: [/^llm-calls\/.*\.jsonl?$/i, /^llm-calls\.jsonl?$/i],
  backend_log: [/^backend\.log$/i],
  persistence_snapshot: [/^db-(facts|snapshot)\.json$/i, /^native-(au08|q1c|vs00g)-db\.json$/i, /^native-ua01-final-counts\.json$/i, /^b71-(start|final|before|after[^/]*|candidate[^/]*)\.json$/i],
  seed_log: [/^seed\.log$/i],
  export_artifact: [/^exported.*\.md$/i],
  progress_jsonl: [/progress[^/]*\.jsonl$/i],
  word_count_json: [/word[-_]count[^/]*\.json$/i],
  native_transport_jsonl: [/^native-transport\.jsonl$/i],
  persisted_session: [/^verified-session\.json$/i],
  memory_facts: [/^verified-memories\.json$/i],
  audit_report: [/audit[^/]*\.json$/i],
  replay_api_response: [/^trace-query\.json$/i, /^verified-replays\.json$/i],
  provider_secrets_metadata: [/^ui-state\.json$/i],
  ui_state: [/^ui-state\.json$/i, /\.ax\.json$/i],
};

function listFiles(dir) {
  if (!fs.existsSync(dir)) return [];
  const files = [];
  const walk = (current, depth) => {
    if (depth > 2) return;
    for (const entry of fs.readdirSync(current, { withFileTypes: true })) {
      const full = path.join(current, entry.name);
      if (entry.isDirectory()) walk(full, depth + 1);
      else if (entry.isFile() && fs.statSync(full).size > 0) files.push(full);
    }
  };
  walk(dir, 0);
  return files;
}

function detectEvidence(artifactDir, required, summaryReadable) {
  const files = listFiles(artifactDir).map((file) => path.relative(artifactDir, file));
  const transportPath = path.join(artifactDir, "native-transport.jsonl");
  const events = new Set();
  if (files.includes("native-transport.jsonl")) {
    try {
      for (const line of fs.readFileSync(transportPath, "utf8").split("\n").filter((line) => line.trim())) {
        const record = JSON.parse(line);
        if (Array.isArray(record.frame) && record.frame.length >= 5) {
          events.add("websocket_frames");
          if (record.direction === "received" && record.frame[4] != null) events.add(record.frame[3]);
        }
      }
    } catch {
      // 不完整或损坏的传输记录不能提供 WS/结果证据。
      events.clear();
    }
  }
  const present = required.filter((kind) => {
    if (kind === "summary_json") return summaryReadable;
    if (["websocket_frames", "turn_result", "action_result"].includes(kind)) return events.has(kind);
    return EVIDENCE_PATTERNS[kind]?.some((pattern) => files.some((file) => pattern.test(file))) ?? false;
  });
  return { present, missing: required.filter((kind) => !present.includes(kind)) };
}

function checkRunEvidence(scenario, artifactDir) {
  let summary;
  try {
    summary = JSON.parse(fs.readFileSync(path.join(artifactDir, "summary.json"), "utf8"));
  } catch {
    summary = null;
  }
  const summaryValid = summary !== null && typeof summary === "object" && !Array.isArray(summary) &&
    summary.slice_id === scenario.id && summary.surface === "tauri" &&
    typeof summary.driver === "string" && summary.driver.trim() !== "" &&
    !["fail", "failed", "not_run", "skipped", "evidence_missing"].includes(summary.status) &&
    summary.all_checks_passed !== false && summary.mechanism_pass !== false;
  const required = scenario.evidence.required;
  const { present, missing } = detectEvidence(artifactDir, required, summaryValid);
  if (!summaryValid || missing.length) {
    console.error(`[quality-evidence] ${scenario.id}: evidence_missing (${present.length}/${required.length}); missing=${missing.join(",") || "none"}; summary_valid=${summaryValid}`);
    return 67;
  }
  console.log(`[quality-evidence] ${scenario.id}: required evidence present (${present.length}/${required.length})`);
  return 0;
}

function usage() {
  console.error(
    [
      "用法：node scripts/lib/quality/manifest_cli.mjs <command> [args] [--root <dir>]",
      "  validate",
      "  list",
      "  field <scenario-id> <field>",
      "  evidence <scenario-id> <artifact-dir>",
    ].join("\n"),
  );
}

function splitArgs(argv) {
  const args = [];
  let root = DEFAULT_PROJECT_ROOT;
  for (let index = 0; index < argv.length; index += 1) {
    const token = argv[index];
    if (token === "--root") {
      root = argv[index + 1];
      if (!root) throw new Error("--root 需要目录参数");
      index += 1;
    } else {
      args.push(token);
    }
  }
  return { args, root };
}

function main() {
  let parsed;
  try {
    parsed = splitArgs(process.argv.slice(2));
  } catch (error) {
    console.error(error.message);
    usage();
    return 64;
  }
  const { args, root } = parsed;
  const [command, ...rest] = args;
  if (!command) {
    usage();
    return 64;
  }

  try {
    switch (command) {
      case "validate": {
        const { project, errors } = validate(root);
        if (errors.length > 0) {
          console.error("[quality-manifest-check] failed");
          for (const error of errors) console.error(`- ${error}`);
          return 1;
        }
        console.log(
          `[quality-manifest-check] passed（${project.scenarios.length} scenarios / ` +
            `${project.drafts.length} drafts / ${project.scenarios.length + project.drafts.length} manifests；` +
            `yaml=${project.pyyaml}）`,
        );
        return 0;
      }
      case "list": {
        const project = loadProject(root);
        console.log("id\ttier\tstatus\tsurface\trunner\tentrypoint");
        for (const scenario of project.scenarios) {
          console.log(
            [
              scenario.id,
              scenario.tier,
              scenario.status,
              scenario.surface,
              scenarioRunner(scenario),
              scenario.entrypoint,
            ].join("\t"),
          );
        }
        return 0;
      }
      case "field": {
        const [id, field] = rest;
        if (!id || !field) {
          usage();
          return 64;
        }
        const project = loadProject(root);
        const scenario = scenarioById(project, id);
        if (!scenario) {
          console.error(`未知 scenario id：${id}`);
          return 66;
        }
        const value = field === "runner" ? scenarioRunner(scenario) : scenario[field];
        console.log(value === undefined || value === null ? "" : String(value));
        return 0;
      }
      case "evidence": {
        const [id, dir] = rest;
        if (!id || !dir) {
          usage();
          return 64;
        }
        const scenario = scenarioById(loadProject(root), id);
        if (!scenario) {
          console.error(`未知 scenario id：${id}`);
          return 66;
        }
        if (scenario.status !== "active") return 65;
        return checkRunEvidence(scenario, path.resolve(root, dir));
      }
      default:
        usage();
        return 64;
    }
  } catch (error) {
    console.error(`[quality-manifest] ${error.message ?? error}`);
    return 1;
  }
}

process.exit(main());
