#!/usr/bin/env node
/**
 * 模块规模观察（docs/coding-standards/03-module-boundaries.md §3.2）。
 * 原关注门槛、历史比较基线及增长公式保留；明显增长和未登记关注文件输出 REVIEW。
 * 规模信号请求职责审查，不是已证实的缺陷或拆分命令。
 * --check 执行扫描；--report 报告全量规模；--write-baseline 显式维护比较基线。
 * baseline：quality/module-size-baseline.json
 */

import { existsSync, readFileSync, readdirSync, statSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const rootDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const BASELINE_PATH = path.join(rootDir, "quality", "module-size-baseline.json");
const BASELINE_SCHEMA = "module-size-baseline/v1";

/** 默认策略：空 baseline 首次生成时写入，之后以 baseline 内 policy 为准。 */
export const DEFAULT_POLICY = {
  prod: { outlier_floor: 500 },
  test: { outlier_floor: 800 },
  // A4：验收 harness（外部 driver/verifier/原生证据 helper）单独门槛，避免把既有
  // 巨文件当正常增量；仍登记观察名单，只降不升。
  harness: { outlier_floor: 1500 },
};

/**
 * 增长观察触发量：max(allowed_delta_abs, ceil(max_lines × allowed_delta_ratio))。
 * 超过时报告职责审查信号，不要求等量对冲或拆分。
 */
export const DEFAULT_DELTA_POLICY = Object.freeze({
  allowed_delta_abs: 30,
  allowed_delta_ratio: 0.05,
});

export function allowedDeltaFor(record, policy = {}) {
  const abs = Number.isFinite(policy?.allowed_delta_abs)
    ? policy.allowed_delta_abs
    : DEFAULT_DELTA_POLICY.allowed_delta_abs;
  const ratio = Number.isFinite(policy?.allowed_delta_ratio)
    ? policy.allowed_delta_ratio
    : DEFAULT_DELTA_POLICY.allowed_delta_ratio;
  const maxLines = Number.isFinite(record?.max_lines) ? record.max_lines : 0;
  return Math.max(abs, Math.ceil(maxLines * ratio));
}

// ── 纯函数区（供 node --test 直接测试）────────────────────────────────────────

/** nearest-rank 百分位；仅供报告参考，不参与门控。空数组返回 null。 */
export function percentile(values, p) {
  if (!Array.isArray(values) || values.length === 0) return null;
  const sorted = [...values].sort((a, b) => a - b);
  const rank = Math.ceil((p / 100) * sorted.length);
  const index = Math.min(Math.max(rank - 1, 0), sorted.length - 1);
  return sorted[index];
}

/**
 * 扫描结果按 scope × kind 分组，超过关注门槛的文件进入观察名单。
 * 返回 Map<`scope\0kind`, { scope, kind, fileCount, p90, floor, outliers: Set<path> }>。
 * P90 只作报告参考，不参与 outliers 判定。
 */
export function detectOutliers(scan, policy = DEFAULT_POLICY) {
  const groups = new Map();
  for (const entry of scan) {
    const key = `${entry.scope}\u0000${entry.kind}`;
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(entry);
  }

  const result = new Map();
  for (const [key, entries] of groups) {
    const [scope, kind] = key.split("\u0000");
    const kindPolicy = policy?.[kind] ?? DEFAULT_POLICY[kind] ?? DEFAULT_POLICY.prod;
    const floor = kindPolicy.outlier_floor ?? 500;
    result.set(key, {
      scope,
      kind,
      fileCount: entries.length,
      p90: percentile(entries.map((entry) => entry.lines), 90),
      floor,
      outliers: new Set(
        entries
          .filter((entry) => entry.lines > floor)
          .map((entry) => entry.path)
          .sort(),
      ),
    });
  }
  return result;
}

/**
 * Observe size signals separately from mechanical input failures.
 * A signal requests responsibility review; it is not a verified defect.
 */
export function validateBaseline(scan, baseline) {
  const failures = [];
  const warnings = [];
  const observations = [];

  if (!baseline || baseline.schema !== BASELINE_SCHEMA) {
    return {
      failures: [`baseline 缺失或 schema 不符（期望 ${BASELINE_SCHEMA}）：请先运行 --write-baseline`],
      warnings,
      observations,
      registeredCount: 0,
      exemptionCount: 0,
    };
  }

  const files = baseline.files ?? {};
  const exemptions = baseline.exemptions ?? {};
  const current = new Map(scan.map((entry) => [entry.path, entry]));

  for (const [filePath, record] of Object.entries(files)) {
    const entry = current.get(filePath);
    if (!entry) {
      warnings.push(`baseline 记录的文件已不存在：${filePath}（可在下次 --write-baseline 时清理）`);
      continue;
    }
    const referenceLines = record.max_lines;
    const growthTrigger = allowedDeltaFor(record, baseline.policy);
    if (entry.lines > referenceLines + growthTrigger) {
      observations.push({
        path: filePath,
        scope: entry.scope,
        kind: entry.kind,
        lines: entry.lines,
        reason: "growth",
        reference_lines: referenceLines,
        growth_trigger: growthTrigger,
      });
    }
  }

  for (const group of detectOutliers(scan, baseline.policy).values()) {
    for (const filePath of group.outliers) {
      if (files[filePath] || exemptions[filePath]) continue;
      const entry = current.get(filePath);
      observations.push({
        path: filePath,
        scope: group.scope,
        kind: group.kind,
        lines: entry.lines,
        reason: "new_observation",
        floor: group.floor,
      });
    }
  }

  return {
    failures,
    warnings,
    observations: observations.sort((a, b) => a.path.localeCompare(b.path)),
    registeredCount: Object.keys(files).length,
    exemptionCount: Object.keys(exemptions).length,
  };
}

/**
 * 生成/更新 baseline。规则：
 * - 首次生成：写入全部当前观察文件，max_lines = 当前行数。
 * - 更新：已登记文件 max_lines = min(旧上限, 当前行数)（只降不升）；
 *   新观察文件仅在 registerNew=true 时登记；已不存在的记录清理。
 * - exemptions 原样保留（人工维护）。
 */
export function buildBaseline(
  scan,
  previous,
  { policy = DEFAULT_POLICY, registerNew = false, now = new Date() } = {},
) {
  const effectivePolicy = previous?.policy ?? policy;
  const outliers = detectOutliers(scan, effectivePolicy);
  const current = new Map(scan.map((entry) => [entry.path, entry]));
  const previousFiles = previous?.files ?? {};
  const exemptions = previous?.exemptions ?? {};
  // 首次生成不存在「新债」概念：直接登记当前全部观察文件。
  const initial = !previous;

  const files = {};
  const unregistered = [];

  for (const group of outliers.values()) {
    for (const filePath of group.outliers) {
      if (exemptions[filePath]) continue;
      const entry = current.get(filePath);
      const previousMax = previousFiles[filePath]?.max_lines ?? previousFiles[filePath]?.lines;
      if (previousMax === undefined && !initial && !registerNew) {
        unregistered.push({ filePath, lines: entry.lines, scope: group.scope, kind: group.kind });
        continue;
      }
      const maxLines = previousMax === undefined ? entry.lines : Math.min(previousMax, entry.lines);
      files[filePath] = {
        lines: entry.lines,
        max_lines: maxLines,
        scope: group.scope,
        kind: group.kind,
        class: "watched",
      };
    }
  }

  const baseline = {
    schema: BASELINE_SCHEMA,
    generated_at: now.toISOString(),
    policy: effectivePolicy,
    note:
      "outlier_floor 与 max_lines 仅用于历史规模比较；超过指标输出 REVIEW，职责审查记录在当前任务。" +
      "exemptions 保留已有本质聚合说明，不代替职责审查。" +
      "max_lines 保持历史低水位；新增观察记录需显式 --register-new。",
    files,
    exemptions,
  };

  return { baseline, unregistered };
}

// ── 文件扫描 ────────────────────────────────────────────────────────────────

function walkFiles(dir, predicate, acc = []) {
  if (!existsSync(dir)) return acc;
  for (const name of readdirSync(dir)) {
    if (name === "node_modules" || name === "deps" || name === "_build" || name.startsWith(".")) {
      continue;
    }
    const full = path.join(dir, name);
    const stat = statSync(full);
    if (stat.isDirectory()) {
      walkFiles(full, predicate, acc);
    } else if (predicate(full)) {
      acc.push(full);
    }
  }
  return acc;
}

function countLines(filePath) {
  const content = readFileSync(filePath, "utf8");
  if (content.length === 0) return 0;
  const newlines = (content.match(/\n/g) ?? []).length;
  return content.endsWith("\n") ? newlines : newlines + 1;
}

function isFrontendTest(filePath) {
  return (
    /\.(test|spec)\.(ts|tsx)$/.test(filePath) ||
    filePath.includes(`${path.sep}__tests__${path.sep}`)
  );
}

// test/support 下的模块是生产级规模的测试辅助代码（fixture provider、夹具构造器），
// 与测试本体一样必须受 ratchet 观察。只收 .ex：.exs 已由测试本体扫描覆盖；test
// 目录下其它位置的 .ex 不是 Elixir 测试约定，不收（避免扩大既有扫描口径）。
function isTestSupportModule(testSupportDir, filePath) {
  return filePath.startsWith(`${testSupportDir}${path.sep}`) && filePath.endsWith(".ex");
}

export function collectScanEntries(root = rootDir) {
  const entries = [];
  const appsDir = path.join(root, "apps");
  const appNames = existsSync(appsDir)
    ? readdirSync(appsDir).filter((name) => statSync(path.join(appsDir, name)).isDirectory())
    : [];

  for (const app of appNames) {
    const libDir = path.join(appsDir, app, "lib");
    for (const file of walkFiles(libDir, (filePath) => filePath.endsWith(".ex"))) {
      entries.push({
        path: path.relative(root, file),
        lines: countLines(file),
        scope: app,
        kind: "prod",
      });
    }
    const testDir = path.join(appsDir, app, "test");
    const testSupportDir = path.join(testDir, "support");
    for (const file of walkFiles(
      testDir,
      (filePath) => filePath.endsWith(".exs") || isTestSupportModule(testSupportDir, filePath),
    )) {
      entries.push({
        path: path.relative(root, file),
        lines: countLines(file),
        scope: app,
        kind: "test",
      });
    }
  }

  const srcDir = path.join(root, "frontend", "src");
  for (const file of walkFiles(
    srcDir,
    (filePath) => /\.(ts|tsx)$/.test(filePath) && !filePath.endsWith(".d.ts"),
  )) {
    const relative = path.relative(root, file);
    entries.push({
      path: relative,
      lines: countLines(file),
      scope: "frontend",
      kind: isFrontendTest(relative) ? "test" : "prod",
    });
  }

  // A4：验收 harness 不在产品/测试目录，但同样需要趋势观察；只登记 .mjs 实现
  // （.test.mjs 是测试自身，不属于该债务），门槛由 harness policy 决定。
  for (const [dir, scope] of [
    [path.join(root, "frontend", "slice-verify"), "frontend"],
    [path.join(root, "scripts", "lib", "native_ui"), "scripts"],
  ]) {
    for (const file of walkFiles(
      dir,
      (filePath) => filePath.endsWith(".mjs") && !filePath.endsWith(".test.mjs"),
    )) {
      entries.push({
        path: path.relative(root, file),
        lines: countLines(file),
        scope,
        kind: "harness",
      });
    }
  }

  return entries.sort((a, b) => a.path.localeCompare(b.path));
}

// ── CLI ─────────────────────────────────────────────────────────────────────

function loadBaseline(readPath = BASELINE_PATH) {
  if (!existsSync(readPath)) return null;
  try {
    return JSON.parse(readFileSync(readPath, "utf8"));
  } catch (error) {
    console.error(`[module-size] baseline 解析失败：${error.message}`);
    return { schema: "invalid" };
  }
}

function printReport(scan, baseline) {
  const outliers = detectOutliers(scan, baseline?.policy ?? DEFAULT_POLICY);
  const files = baseline?.files ?? {};
  const exemptions = baseline?.exemptions ?? {};
  const rows = [];
  for (const group of outliers.values()) {
    for (const filePath of group.outliers) {
      const entry = scan.find((item) => item.path === filePath);
      rows.push({
        path: filePath,
        lines: entry?.lines ?? 0,
        scope: group.scope,
        kind: group.kind,
        p90: group.p90,
        registered: Boolean(files[filePath]),
        maxLines: files[filePath]?.max_lines,
        exempt: Boolean(exemptions[filePath]),
      });
    }
  }
  rows.sort((a, b) => b.lines - a.lines);

  console.log(`# 模块规模观察报告（${rows.length} 个文件超过关注门槛）\n`);
  console.log("| 文件 | 行数 | scope | kind | 分组 P90 | 历史比较基线 | 状态 |");
  console.log("|---|---:|---|---|---:|---:|---|");
  for (const row of rows) {
    const status = row.exempt ? "豁免" : row.registered ? "已登记" : "未登记";
    console.log(
      `| \`${row.path}\` | ${row.lines} | ${row.scope} | ${row.kind} | ${row.p90} | ${row.maxLines ?? "—"} | ${status} |`,
    );
  }
  const scopeSummary = [...outliers.values()]
    .map((group) => `${group.scope}/${group.kind}: ${group.fileCount} 文件, P90=${group.p90}, 门槛=${group.floor}`)
    .sort();
  console.log("\n## 分组统计（P90 仅作相对规模参考）\n");
  for (const line of scopeSummary) console.log(`- ${line}`);
}

function writeBaselineFile(baseline) {
  writeFileSync(BASELINE_PATH, `${JSON.stringify(baseline, null, 2)}\n`, "utf8");
}

function main(argv) {
  const check = argv.includes("--check");
  const report = argv.includes("--report");
  const write = argv.includes("--write-baseline");
  const registerNew = argv.includes("--register-new");

  if (!check && !report && !write) {
    console.error(
      "用法：node scripts/check_module_size.mjs --check | --report | --write-baseline [--register-new]",
    );
    return 2;
  }

  const scan = collectScanEntries();
  const baseline = loadBaseline();

  if (report) {
    printReport(scan, baseline);
    return 0;
  }

  if (write) {
    const { baseline: next, unregistered } = buildBaseline(scan, baseline, { registerNew });
    if (unregistered.length > 0) {
      console.error("[module-size] 发现未登记的新观察文件，拒绝写入 baseline：");
      for (const item of unregistered) {
        console.error(`  - ${item.filePath}（${item.lines} 行，${item.scope}/${item.kind}）`);
      }
      console.error(
        "  先在当前任务核定实际职责；如需维护观察基线，按明确决定执行。",
      );
      console.error("  如确认要登记观察记录，显式追加 --register-new。");
      return 1;
    }
    writeBaselineFile(next);
    const count = Object.keys(next.files).length;
    console.log(
      `[module-size] baseline 已写入 ${path.relative(rootDir, BASELINE_PATH)}（${count} 个观察文件）`,
    );
    return 0;
  }

  const { failures, warnings, observations, registeredCount, exemptionCount } = validateBaseline(scan, baseline);
  for (const warning of warnings) console.warn(`WARN ${warning}`);
  for (const observation of observations) console.log(`REVIEW ${JSON.stringify(observation)}`);
  if (failures.length > 0) {
    for (const failure of failures) console.error(`FAIL ${failure}`);
    console.error(
      `\n[module-size] 失败 ${failures.length} 项（登记 ${registeredCount} / 豁免 ${exemptionCount}）。` +
        "规则见 docs/coding-standards/03-module-boundaries.md §3.2。",
    );
    return 1;
  }
  console.log(
    `[module-size] 扫描完成：${scan.length} 个文件，${observations.length} 个职责审查信号（登记 ${registeredCount} / 聚合说明 ${exemptionCount}）。行数不判定架构合格。`,
  );
  return 0;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  process.exit(main(process.argv.slice(2)));
}
