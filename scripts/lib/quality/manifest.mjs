// 场景 manifest 是唯一事实来源；YAML 语法及重复键由 PyYAML 负责。
// 门禁核对实际原生执行入口，不再维护第二份场景注册表。

import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
export const DEFAULT_PROJECT_ROOT = path.resolve(HERE, "../../..");
const YAML_BRIDGE = path.join(HERE, "yaml_bridge.py");

export const SCENARIOS_DIR = "quality/acceptance/scenarios";
export const TIERS = Object.freeze(["pr-smoke", "nightly", "known-gap", "release", "release-real-llm"]);
export const MANIFEST_STATUSES = Object.freeze(["active", "blocked", "draft"]);

// CP0 §6.2 item 6 冻结的 canonical evidence kinds（闭集）。
export const EVIDENCE_KINDS = Object.freeze([
  "screenshot",
  "websocket_frames",
  "app_jsonl",
  "turn_result",
  "action_result",
  "ui_state",
  "backend_log",
  "llm_http_log",
  "provider_secrets_metadata",
  "persistence_snapshot",
  "summary_json",
  "replay_api_response",
  "seed_log",
  "export_artifact",
  "progress_jsonl",
  "word_count_json",
  "native_screenshots",
  "native_transport_jsonl",
  "persisted_session",
  "memory_facts",
  "audit_report",
]);

const REQUIRED_MANIFEST_KEYS = Object.freeze([
  "id",
  "title",
  "tier",
  "surface",
  "entrypoint",
  "contract",
  "invariants",
  "setup",
  "user_flow",
  "evidence",
  "assertions",
  "anti_hooks",
]);

const ANTI_HOOK_KEYS = Object.freeze([
  "product_acceptance_logic_added",
  "data_testid_required",
  "hidden_dom_metadata_required",
  "product_autorun_required",
]);

const REQUIRED_TAURI_IDS = Object.freeze([
  "pr-smoke-core-reply",
  "wr01-chapter-mission-before-prose",
  "au02-candidate-adoption-bridge",
  "b26-author-question-roundtrip",
  "q3d-message-delivery-recovery",
]);

// 质量 manifest 错误类型由本 owner 保留为标准 Error 子类；名称/消息/instanceof 契约稳定。
export class ManifestLoadError extends Error {
  constructor(message) {
    super(message);
    this.name = "ManifestLoadError";
  }
}

function isPlainObject(value) {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function nonEmptyString(value) {
  return typeof value === "string" && value.trim() !== "";
}

/**
 * 调用标准 YAML 解析桥。导出以便测试注入/直接断言。
 * @returns {{python: string, pyyaml: string, files: Array<object>}}
 */
export function parseYamlFiles(projectRoot, relativePaths, options = {}) {
  const request = JSON.stringify({ root: projectRoot, paths: relativePaths });
  const command = options.python ?? "python3";
  let stdout;
  try {
    stdout = execFileSync(command, [YAML_BRIDGE], {
      input: request,
      encoding: "utf8",
      stdio: ["pipe", "pipe", "pipe"],
    });
  } catch (error) {
    const stderr = String(error.stderr ?? "").trim();
    const detail = stderr || String(error.message ?? error);
    throw new ManifestLoadError(
      [
        "[quality-manifest] 无法调用标准 YAML 解析器（PyYAML）。",
        "  本项目要求 python3 + PyYAML 6.0.3 作为唯一 YAML 解析源，不允许用正则替代。",
        "  安装：python3 -m pip install 'pyyaml==6.0.3'",
        `  底层错误：${detail}`,
      ].join("\n"),
    );
  }

  let bundle;
  try {
    bundle = JSON.parse(stdout);
  } catch (error) {
    throw new ManifestLoadError(`[quality-manifest] YAML bridge 返回非 JSON：${error.message}`);
  }
  if (!isPlainObject(bundle) || !Array.isArray(bundle.files)) {
    throw new ManifestLoadError("[quality-manifest] YAML bridge 返回结构非法");
  }
  return bundle;
}

/** 直接发现目录中的场景，文件名与显式 id/status 决定身份及执行资格。 */
export function loadProject(projectRoot = DEFAULT_PROJECT_ROOT) {
  const paths = fs.readdirSync(path.join(projectRoot, SCENARIOS_DIR))
    .filter((name) => name.endsWith(".yml"))
    .sort()
    .map((name) => `${SCENARIOS_DIR}/${name}`);
  const bundle = parseYamlFiles(projectRoot, paths);
  const scenarios = [];
  const drafts = [];
  for (const record of bundle.files) {
    const file = record.path;
    if (!record.ok) {
      const where = record.line ? `:${record.line}:${record.column ?? 0}` : "";
      throw new ManifestLoadError(`${file}${where}: YAML 解析失败：${record.error}`);
    }
    const data = record.data;
    if (!isPlainObject(data)) throw new ManifestLoadError(`${file}: manifest 必须是 mapping`);
    if (!/^[a-z0-9][a-z0-9-]+$/u.test(data.id ?? "") || data.id !== path.basename(file, ".yml")) {
      throw new ManifestLoadError(`${file}: id 必须与文件名一致且为小写 kebab-case`);
    }
    if (!MANIFEST_STATUSES.includes(data.status)) {
      throw new ManifestLoadError(`${file}: status 必须显式声明 active、blocked 或 draft`);
    }
    const scenario = { ...data, manifest: file };
    (data.status === "draft" ? drafts : scenarios).push(scenario);
  }
  return { projectRoot, scenarios, drafts, pyyaml: bundle.pyyaml };
}

export function scenarioRunner(scenario) {
  return scenario.surface === "tauri" ? "tauri_slice_verify" : null;
}

export function scenarioById(project, id) {
  return project.scenarios.find((scenario) => scenario.id === id) ?? null;
}

function evidenceTokenProblem(token) {
  return `证据 token "${token}" 不在 canonical 词表中；允许值：${EVIDENCE_KINDS.join(", ")}`;
}

function checkEvidence(manifestFile, evidence, errors) {
  if (!isPlainObject(evidence)) {
    errors.push(`${manifestFile}: evidence 必须是 mapping`);
    return;
  }
  const required = evidence.required;
  if (!Array.isArray(required)) {
    errors.push(`${manifestFile}: 缺少 evidence.required 数组`);
    return;
  }
  if (required.length === 0) {
    errors.push(`${manifestFile}: evidence.required 不能为空`);
  }
  const seen = new Set();
  for (const raw of required) {
    if (typeof raw !== "string" || raw.trim() === "") {
      errors.push(`${manifestFile}: evidence.required 项必须是非空字符串（实际 ${JSON.stringify(raw)}）`);
      continue;
    }
    const token = raw.trim();
    if (seen.has(token)) {
      errors.push(`${manifestFile}: evidence.required 重复 token "${token}"`);
      continue;
    }
    seen.add(token);
    if (!EVIDENCE_KINDS.includes(token)) {
      errors.push(`${manifestFile}: ${evidenceTokenProblem(token)}`);
    }
  }

  const requiredArtifacts = evidence.required_artifacts;
  if (requiredArtifacts !== undefined) {
    if (!Array.isArray(requiredArtifacts)) {
      errors.push(`${manifestFile}: evidence.required_artifacts 必须是数组`);
    } else {
      const artifactSeen = new Set();
      for (const raw of requiredArtifacts) {
        const rel = typeof raw === "string" ? raw.trim() : "";
        if (!rel) {
          errors.push(`${manifestFile}: evidence.required_artifacts 项必须是非空字符串`);
          continue;
        }
        if (artifactSeen.has(rel)) {
          errors.push(`${manifestFile}: evidence.required_artifacts 重复路径 "${rel}"`);
          continue;
        }
        artifactSeen.add(rel);
        if (path.isAbsolute(rel) || rel.includes("..") || !rel.startsWith("artifacts/")) {
          errors.push(
            `${manifestFile}: evidence.required_artifacts 必须是 artifacts/ 下的 repo 相对路径（实际 "${rel}"）`,
          );
        }
      }
    }
  }

  const conditional = evidence.conditional_required;
  if (conditional !== undefined) {
    if (!Array.isArray(conditional)) {
      errors.push(`${manifestFile}: evidence.conditional_required 必须是数组`);
    } else {
      for (const item of conditional) {
        if (!isPlainObject(item) || !nonEmptyString(item.kind)) {
          errors.push(`${manifestFile}: evidence.conditional_required 项必须包含 kind`);
          continue;
        }
        if (!EVIDENCE_KINDS.includes(item.kind.trim())) {
          errors.push(`${manifestFile}: ${evidenceTokenProblem(item.kind.trim())}`);
        }
        if (!isPlainObject(item.when) || Object.keys(item.when).length === 0) {
          errors.push(`${manifestFile}: evidence.conditional_required[${item.kind}] 缺少非空 when 条件`);
        }
      }
    }
  }

  const optional = evidence.optional;
  if (optional !== undefined) {
    if (!Array.isArray(optional)) {
      errors.push(`${manifestFile}: evidence.optional 必须是数组`);
    } else {
      for (const raw of optional) {
        if (!nonEmptyString(raw)) {
          errors.push(`${manifestFile}: evidence.optional 项必须是非空字符串`);
          continue;
        }
        const token = raw.trim();
        if (!EVIDENCE_KINDS.includes(token)) {
          errors.push(`${manifestFile}: ${evidenceTokenProblem(token)}`);
        }
      }
    }
  }
  const optionalRealLmstudio = evidence.optional_real_lmstudio;
  if (optionalRealLmstudio !== undefined) {
    if (!Array.isArray(optionalRealLmstudio)) {
      errors.push(`${manifestFile}: evidence.optional_real_lmstudio 必须是数组`);
    } else {
      for (const raw of optionalRealLmstudio) {
        if (!nonEmptyString(raw)) {
          errors.push(`${manifestFile}: evidence.optional_real_lmstudio 项必须是非空字符串`);
        }
      }
    }
  }

  if (evidence.artifact_dir !== undefined) {
    const dir = evidence.artifact_dir;
    if (!nonEmptyString(dir) || path.isAbsolute(dir) || dir.includes("..") || !dir.startsWith("artifacts/")) {
      errors.push(`${manifestFile}: evidence.artifact_dir 必须是 artifacts/ 下的 repo 相对路径`);
    }
  }
  if (evidence.real_lmstudio_artifact_dir !== undefined) {
    const dir = evidence.real_lmstudio_artifact_dir;
    if (!nonEmptyString(dir) || path.isAbsolute(dir) || dir.includes("..") || !dir.startsWith("artifacts/")) {
      errors.push(`${manifestFile}: evidence.real_lmstudio_artifact_dir 必须是 artifacts/ 下的 repo 相对路径`);
    }
  }
  if (evidence.provider_variant_artifact_dirs !== undefined) {
    if (!isPlainObject(evidence.provider_variant_artifact_dirs)) {
      errors.push(`${manifestFile}: evidence.provider_variant_artifact_dirs 必须是 mapping`);
    } else {
      for (const [provider, dir] of Object.entries(evidence.provider_variant_artifact_dirs)) {
        if (!nonEmptyString(dir) || path.isAbsolute(dir) || dir.includes("..") || !dir.startsWith("artifacts/")) {
          errors.push(
            `${manifestFile}: evidence.provider_variant_artifact_dirs.${provider} 必须是 artifacts/ 下的 repo 相对路径`,
          );
        }
      }
    }
  }
}

function checkManifest(scenario, errors) {
  const file = scenario.manifest;
  for (const key of REQUIRED_MANIFEST_KEYS) {
    if (!(key in scenario)) errors.push(`${file}: 缺少必需键 ${key}`);
  }
  for (const key of ["title", "entrypoint"]) {
    if (!nonEmptyString(scenario[key])) errors.push(`${file}: ${key} 必须是非空字符串`);
  }
  if (!TIERS.includes(scenario.tier)) errors.push(`${file}: 未知 tier ${scenario.tier}`);
  if (scenario.surface !== "tauri") errors.push(`${file}: surface 必须为 tauri`);
  if (scenario.runner !== undefined && scenario.runner !== scenarioRunner(scenario)) {
    errors.push(`${file}: 不支持的 runner ${scenario.runner}`);
  }
  if (scenario.status === "blocked" && !nonEmptyString(scenario.blocked_reason)) {
    errors.push(`${file}: status=blocked 但缺少 blocked_reason`);
  }
  if (nonEmptyString(scenario.entrypoint)) {
    if (/scripts\/slice_verify\.sh\b/u.test(scenario.entrypoint)) {
      errors.push(`${file}: tauri 场景不能路由到已退役的 browser slice_verify.sh`);
    }
    if (!scenario.entrypoint.includes("--surface tauri")) {
      errors.push(`${file}: entrypoint 未包含 --surface tauri`);
    }
  }
  for (const key of ANTI_HOOK_KEYS) {
    if (!isPlainObject(scenario.anti_hooks) || scenario.anti_hooks[key] !== false) {
      errors.push(`${file}: anti_hooks.${key} 必须为 false`);
    }
  }
  checkEvidence(file, scenario.evidence, errors);
}

export function validateProject(project) {
  const errors = [];
  for (const scenario of project.scenarios) checkManifest(scenario, errors);
  for (const draft of project.drafts) {
    if (!nonEmptyString(draft.status_note)) errors.push(`${draft.manifest}: draft 必须声明 status_note`);
    const hooks = draft.anti_hooks;
    if (hooks !== undefined) {
      if (!isPlainObject(hooks)) errors.push(`${draft.manifest}: anti_hooks 必须是 mapping`);
      else for (const key of ANTI_HOOK_KEYS) {
        if (hooks[key] !== undefined && hooks[key] !== false) {
          errors.push(`${draft.manifest}: anti_hooks.${key} 必须为 false`);
        }
      }
    }
  }
  return { errors };
}

function parseTauriImplementedIds(output) {
  const tauriIds = new Set();
  let inImplementedBlock = false;
  for (const line of output.split("\n")) {
    if (line.includes("Implemented external UI driver slice ids:")) {
      inImplementedBlock = true;
      continue;
    }
    if (!inImplementedBlock) continue;
    if (!line.trim()) break;
    const id = line.trim();
    if (/^[a-z0-9][a-z0-9-]+$/u.test(id)) tauriIds.add(id);
  }
  return tauriIds;
}

function readTauriImplementedIds(projectRoot, errors) {
  try {
    const output = execFileSync("bash", ["scripts/tauri_slice_verify.sh", "--list"], {
      cwd: projectRoot,
      encoding: "utf8",
      stdio: ["ignore", "pipe", "pipe"],
    });
    return parseTauriImplementedIds(output);
  } catch (error) {
    errors.push(`无法检查 scripts/tauri_slice_verify.sh --list：${error.message}`);
    return null;
  }
}

function validateExternalChecks(projectRoot, scenarios, errors) {
  const ids = new Set(scenarios.map((scenario) => scenario.id));
  for (const id of REQUIRED_TAURI_IDS) {
    if (!ids.has(id)) errors.push(`${SCENARIOS_DIR}: 缺少必需原生场景 ${id}`);
  }
  const tauriIds = readTauriImplementedIds(projectRoot, errors);
  if (!tauriIds) return;
  const requiredIds = new Set(REQUIRED_TAURI_IDS);
  for (const scenario of scenarios) {
    if (scenario.status === "active") requiredIds.add(scenario.id);
  }
  for (const id of requiredIds) {
    if (!tauriIds.has(id)) errors.push(`scripts/tauri_slice_verify.sh --list: 缺少必需或 active 原生场景 ${id}`);
  }
}

/** 加载并校验场景事实与真实原生执行入口。 */
export function validate(projectRoot = DEFAULT_PROJECT_ROOT) {
  const project = loadProject(projectRoot);
  const { errors } = validateProject(project);
  validateExternalChecks(project.projectRoot, project.scenarios, errors);
  return { project, errors };
}
