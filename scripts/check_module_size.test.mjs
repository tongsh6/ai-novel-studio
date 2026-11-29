#!/usr/bin/env node
/**
 * check_module_size.mjs 的正式测试（node --test scripts/check_module_size.test.mjs）。
 *
 * 覆盖窗口：百分位（仅报告参考）、观察名单判定、baseline 校验（ratchet/未登记/豁免/删除）、
 * baseline 生成（只降不升/新债拒绝/豁免优先）、扫描范围（lib/.ex、test/.exs、test/support/.ex）。
 * 不测「谁该被拆」——那是 review 的定性判断；机器只报告趋势，不把规模当缺陷。
 */

import assert from "node:assert/strict";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";
import os from "node:os";
import path from "node:path";
import test from "node:test";

import {
  DEFAULT_POLICY,
  allowedDeltaFor,
  buildBaseline,
  collectScanEntries,
  detectOutliers,
  percentile,
  validateBaseline,
} from "./check_module_size.mjs";

const policy = {
  prod: { outlier_floor: 500 },
  test: { outlier_floor: 800 },
  harness: { outlier_floor: 1500 },
};

function prod(path, lines, scope = "novel_application") {
  return { path, lines, scope, kind: "prod" };
}

function baselineOf(files = {}, exemptions = {}) {
  return { schema: "module-size-baseline/v1", policy, files, exemptions };
}

test("percentile 用 nearest-rank，空数组返回 null（仅供报告参考）", () => {
  assert.equal(percentile([], 90), null);
  assert.equal(percentile([10], 90), 10);
  assert.equal(percentile([10, 20, 30, 40, 50], 90), 50);
  assert.equal(percentile([50, 10, 40, 30, 20], 90), 50);
  assert.equal(percentile([1, 2, 3, 4, 5, 6, 7, 8, 9, 10], 90), 9);
});

test("detectOutliers：超过关注门槛的文件进入观察名单，未超过的不进", () => {
  const scan = [prod("a.ex", 100), prod("b.ex", 500), prod("c.ex", 501), prod("d.ex", 2000)];
  const group = detectOutliers(scan, policy).get("novel_application\u0000prod");
  assert.equal(group.floor, 500);
  assert.deepEqual([...group.outliers], ["c.ex", "d.ex"]);
});

test("detectOutliers：验收 harness 使用 1500 行关注门槛，且按 scope 分组", () => {
  const scan = [
    { path: "frontend/slice-verify/a.mjs", lines: 1500, scope: "frontend", kind: "harness" },
    { path: "frontend/slice-verify/b.mjs", lines: 1501, scope: "frontend", kind: "harness" },
    { path: "scripts/lib/native_ui/c.mjs", lines: 1501, scope: "scripts", kind: "harness" },
  ];
  const groups = detectOutliers(scan, policy);
  assert.deepEqual([...groups.get("frontend\u0000harness").outliers], ["frontend/slice-verify/b.mjs"]);
  assert.deepEqual([...groups.get("scripts\u0000harness").outliers], ["scripts/lib/native_ui/c.mjs"]);
});

test("detectOutliers：生产与测试用不同关注门槛，分组独立", () => {
  const scan = [
    prod("big.ex", 900),
    { path: "t700.exs", lines: 700, scope: "novel_application", kind: "test" },
    { path: "t900.exs", lines: 900, scope: "novel_application", kind: "test" },
    { path: "frontend/src/lib/x.ts", lines: 700, scope: "frontend", kind: "prod" },
  ];
  const groups = detectOutliers(scan, policy);
  assert.deepEqual([...groups.get("novel_application\u0000prod").outliers], ["big.ex"]);
  assert.deepEqual([...groups.get("novel_application\u0000test").outliers], ["t900.exs"]);
  assert.deepEqual([...groups.get("frontend\u0000prod").outliers], ["frontend/src/lib/x.ts"]);
});

test("percentile 只影响报告参考值，不影响观察名单判定", () => {
  // 两个文件：一个 900、一个 5000。P90=5000，但 900 仍因超过 floor 进入名单。
  const scan = [prod("a.ex", 900), prod("b.ex", 5000)];
  const group = detectOutliers(scan, policy).get("novel_application\u0000prod");
  assert.equal(group.p90, 5000);
  assert.deepEqual([...group.outliers], ["a.ex", "b.ex"]);
});

test("validateBaseline：明显增长触发职责审查而非行数失败", () => {
  const result = validateBaseline([prod("big.ex", 3700)], baselineOf({ "big.ex": { lines: 3400, max_lines: 3400 } }));
  assert.deepEqual(result.failures, []);
  assert.deepEqual(result.observations, [{
    path: "big.ex", scope: "novel_application", kind: "prod", lines: 3700,
    reason: "growth", reference_lines: 3400, growth_trigger: 170,
  }]);
});

test("validateBaseline：正常增量不触发规模审查信号", () => {
  const result = validateBaseline([prod("big.ex", 3500)], baselineOf({ "big.ex": { lines: 3400, max_lines: 3400 } }));
  assert.deepEqual(result.failures, []);
  assert.deepEqual(result.observations, []);
});

test("allowedDeltaFor：小文件用绝对值兜底（30），大文件按比例", () => {
  assert.equal(allowedDeltaFor({ max_lines: 100 }), 30);
  assert.equal(allowedDeltaFor({ max_lines: 700 }), 35);
  assert.equal(allowedDeltaFor({ max_lines: 6000 }), 300);
  assert.equal(allowedDeltaFor({ max_lines: 100 }, { allowed_delta_abs: 5, allowed_delta_ratio: 0.01 }), 5);
});

test("validateBaseline：行数未增长即通过", () => {
  const scan = [prod("big.ex", 3400)];
  const result = validateBaseline(scan, baselineOf({ "big.ex": { lines: 3400, max_lines: 3400 } }));
  assert.deepEqual(result.failures, []);
});

test("validateBaseline：行数下降也通过（软 ratchet 只约束大幅增长）", () => {
  const scan = [prod("big.ex", 3000)];
  const result = validateBaseline(scan, baselineOf({ "big.ex": { lines: 3400, max_lines: 3400 } }));
  assert.deepEqual(result.failures, []);
});

test("validateBaseline：505 行未登记文件触发审查但不失败", () => {
  const result = validateBaseline([prod("small.ex", 499), prod("new_big.ex", 505)], baselineOf());
  assert.deepEqual(result.failures, []);
  assert.deepEqual(result.observations, [{
    path: "new_big.ex", scope: "novel_application", kind: "prod", lines: 505,
    reason: "new_observation", floor: 500,
  }]);
});

test("validateBaseline：豁免文件不再报未登记，也不受 ratchet 约束", () => {
  const scan = [prod("frontend/src/lib/copy.ts", 5000)];
  const result = validateBaseline(
    scan,
    baselineOf({}, { "frontend/src/lib/copy.ts": { reason: "UI 文案 SSOT", review_by: "2027-01-01" } }),
  );
  assert.deepEqual(result.failures, []);
  assert.equal(result.exemptionCount, 1);
});

test("validateBaseline：baseline 记录的文件消失只警告不失败", () => {
  const scan = [prod("small.ex", 100)];
  const result = validateBaseline(scan, baselineOf({ "gone.ex": { lines: 900, max_lines: 900 } }));
  assert.deepEqual(result.failures, []);
  assert.equal(result.warnings.length, 1);
  assert.match(result.warnings[0], /已不存在：gone\.ex/);
});

test("validateBaseline：baseline 缺失或 schema 不符直接失败（工具输入边界，一次校验）", () => {
  assert.equal(validateBaseline([], null).failures.length, 1);
  assert.match(validateBaseline([], null).failures[0], /baseline 缺失或 schema 不符/);
  assert.equal(validateBaseline([], { schema: "other/v1" }).failures.length, 1);
});

test("buildBaseline 首次生成：登记全部当前观察文件，max_lines = 当前行数", () => {
  const scan = [prod("a.ex", 100), prod("b.ex", 700), prod("c.ex", 2000), prod("d.ex", 3000)];
  const { baseline, unregistered } = buildBaseline(scan, null, {
    policy,
    now: new Date("2026-11-03T00:00:00Z"),
  });
  assert.deepEqual(unregistered, []);
  assert.deepEqual(Object.keys(baseline.files).sort(), ["b.ex", "c.ex", "d.ex"]);
  assert.equal(baseline.files["b.ex"].max_lines, 700);
  assert.equal(baseline.files["d.ex"].max_lines, 3000);
});

test("buildBaseline 更新：max_lines 取 min（只降不升），并清理消失文件", () => {
  const scan = [prod("c.ex", 1800), prod("d.ex", 3100)];
  const previous = baselineOf({
    "c.ex": { lines: 2000, max_lines: 2000 },
    "d.ex": { lines: 3000, max_lines: 3000 },
    "gone.ex": { lines: 5000, max_lines: 5000 },
  });
  const { baseline } = buildBaseline(scan, previous, { registerNew: true });
  assert.equal(baseline.files["c.ex"].max_lines, 1800); // 降
  assert.equal(baseline.files["d.ex"].max_lines, 3000); // 当前 3100 > 3000，保持下限等待修复
  assert.equal(baseline.files["gone.ex"], undefined); // 清理
});

test("buildBaseline 更新：出现未登记新观察文件时拒绝写入（未传 registerNew）", () => {
  const scan = [prod("old.ex", 900), prod("new.ex", 5000)];
  const previous = baselineOf({ "old.ex": { lines: 900, max_lines: 900 } });
  const { unregistered } = buildBaseline(scan, previous, { registerNew: false });
  assert.deepEqual(
    unregistered.map((item) => item.filePath),
    ["new.ex"],
  );
});

test("buildBaseline 更新：registerNew 显式登记新观察文件（CLI --write-baseline --register-new 可落盘）", () => {
  const scan = [prod("old.ex", 900), prod("new.ex", 5000)];
  const previous = baselineOf({ "old.ex": { lines: 900, max_lines: 900 } });
  const { baseline, unregistered } = buildBaseline(scan, previous, { registerNew: true });
  assert.deepEqual(unregistered, []);
  assert.equal(baseline.files["new.ex"].max_lines, 5000);
});

test("buildBaseline：exemption 文件不进入 files（豁免优先于登记）", () => {
  const scan = [prod("a.ex", 100), prod("big.ex", 2000), prod("copy.ts", 5000)];
  const previous = baselineOf({}, { "copy.ts": { reason: "聚合型文件" } });
  const { baseline } = buildBaseline(scan, previous, { registerNew: true });
  assert.equal(baseline.files["copy.ts"], undefined);
  assert.deepEqual(Object.keys(baseline.files).sort(), ["big.ex"]);
});

test("默认策略：生产关注门槛 500 / 测试 800，且不是 fail 红线", () => {
  assert.equal(DEFAULT_POLICY.prod.outlier_floor, 500);
  assert.equal(DEFAULT_POLICY.test.outlier_floor, 800);
  // 499 行文件既不进观察名单，也不产生任何失败。
  const scan = [prod("small.ex", 499)];
  const { failures } = validateBaseline(scan, baselineOf());
  assert.deepEqual(failures, []);
});

function withFixtureRoot(run) {
  const root = mkdtempSync(path.join(os.tmpdir(), "module-size-"));
  try {
    return run(root);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
}

test("静态报告分离规模观察与真实工具失败", () =>
  withFixtureRoot((root) => {
    const observation = validateBaseline([prod("apps/novel_application/lib/a.ex", 505)], baselineOf()).observations[0];
    const raw = path.join(root, "module-size.log");
    const manifest = path.join(root, "manifest.tsv");
    writeFileSync(raw, `REVIEW ${JSON.stringify(observation)}\n`, "utf8");
    const run = (status) => {
      writeFileSync(manifest, ["module-size", "Module size observation", "maintainability", "medium", status, "1", raw, "node module-size"].join("\t") + "\n", "utf8");
      const result = spawnSync(process.execPath, [
        fileURLToPath(new URL("./ai_static_scan_report.mjs", import.meta.url)),
        "--scan-dir", root,
      ], { encoding: "utf8" });
      assert.equal(result.status, Number(status), result.stderr || result.stdout);
      return JSON.parse(readFileSync(path.join(root, "report.json"), "utf8"));
    };

    const report = run("0");
    assert.equal(report.summary.module_size_observations, 1);
    assert.equal(report.module_size_observations[0].path, observation.path);
    assert.deepEqual(report.findings, []);
    assert.match(readFileSync(path.join(root, "top10.md"), "utf8"), /Module Size Responsibility Review/);

    writeFileSync(raw, `REVIEW ${JSON.stringify(observation)}\nFAIL baseline missing\n`, "utf8");
    const failed = run("1");
    assert.equal(failed.module_size_observations.length, 1);
    assert.equal(failed.findings.length, 1);
    assert.equal(failed.findings[0].is_blocking, true);
  }));

function writeFixture(root, relative, lines) {
  const full = path.join(root, relative);
  mkdirSync(path.dirname(full), { recursive: true });
  writeFileSync(full, `${"x".repeat(10)}\n`.repeat(lines), "utf8");
}

test("collectScanEntries：test/support 下的 .ex 纳入 test 扫描，其它 test .ex 不收", () =>
  withFixtureRoot((root) => {
    writeFixture(root, "apps/novel_agent/lib/novel_agent/provider/gateway.ex", 3);
    writeFixture(root, "apps/novel_agent/test/novel_agent/provider/gateway_test.exs", 3);
    writeFixture(root, "apps/novel_agent/test/support/provider/stub.ex", 3);
    writeFixture(root, "apps/novel_agent/test/support/provider/notes.md", 3);
    writeFixture(root, "apps/novel_agent/test/loose_helper.ex", 3);
    writeFixture(root, "frontend/src/lib/modelProvider.ts", 3);
    writeFixture(root, "frontend/src/lib/__tests__/modelProvider.test.ts", 3);

    const entries = collectScanEntries(root).map(({ path: filePath, kind, scope }) => ({
      path: filePath,
      kind,
      scope,
    }));

    assert.deepEqual(entries, [
      {
        path: "apps/novel_agent/lib/novel_agent/provider/gateway.ex",
        kind: "prod",
        scope: "novel_agent",
      },
      {
        path: "apps/novel_agent/test/novel_agent/provider/gateway_test.exs",
        kind: "test",
        scope: "novel_agent",
      },
      {
        path: "apps/novel_agent/test/support/provider/stub.ex",
        kind: "test",
        scope: "novel_agent",
      },
      {
        path: "frontend/src/lib/__tests__/modelProvider.test.ts",
        kind: "test",
        scope: "frontend",
      },
      { path: "frontend/src/lib/modelProvider.ts", kind: "prod", scope: "frontend" },
    ]);
  }));


test("collectScanEntries：验收 harness 目录只收 .mjs 实现，排除 .test.mjs", () =>
  withFixtureRoot((root) => {
    writeFixture(root, "frontend/slice-verify/driver.mjs", 3);
    writeFixture(root, "frontend/slice-verify/driver.test.mjs", 3);
    writeFixture(root, "scripts/lib/native_ui/helper.mjs", 3);
    writeFixture(root, "scripts/lib/native_ui/helper.test.mjs", 3);
    const entries = collectScanEntries(root).filter((entry) => entry.kind === "harness");
    assert.deepEqual(
      entries.map(({ path: filePath, scope }) => ({ path: filePath, scope })),
      [
        { path: "frontend/slice-verify/driver.mjs", scope: "frontend" },
        { path: "scripts/lib/native_ui/helper.mjs", scope: "scripts" },
      ],
    );
  }));

test("collectScanEntries：test/support 大文件产生规模审查信号（B71 P1-4 覆盖）", () =>
  withFixtureRoot((root) => {
    writeFixture(root, "apps/novel_agent/test/support/provider/slice_verify.ex", 900);
    const scan = collectScanEntries(root);
    const { failures, observations } = validateBaseline(scan, baselineOf());
    assert.deepEqual(failures, []);
    assert.deepEqual(observations, [{
      path: "apps/novel_agent/test/support/provider/slice_verify.ex",
      scope: "novel_agent",
      kind: "test",
      lines: 900,
      reason: "new_observation",
      floor: 800,
    }]);
  }));
