// B70 CP1：oracle 评估器正反例（确定性判卷；负例必须能被抓到，unknown 不判 PASS）。
// 纯判卷用例只在内存中构造观察；唯一需要落盘的 CLI --evaluate 输出目录归外层
// run scope 的 work 区，不再落系统 TMPDIR 裸目录。
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { execFileSync } from "node:child_process";
import test from "node:test";
import { DEFAULT_PROJECT_ROOT, loadAuthorBehaviorCorpus, validateAuthorBehaviorCorpus, validateCoverageReport } from "./author_behavior.mjs";
import { evaluateCase, evaluateCorpus, buildCoverageReport } from "./author_behavior_oracle.mjs";
import { openTestRunScope } from "../test_env.mjs";


const ROOT = DEFAULT_PROJECT_ROOT;
const CLI = path.join(ROOT, "scripts/author_behavior_check.mjs");
const CORPUS = loadAuthorBehaviorCorpus(ROOT);
const CASES = CORPUS.cases.cases;

let runScope;

test.before(() => {
  runScope = openTestRunScope();
});

test.after(() => {
  runScope?.close();
});

function allowedObservation(testCase) {
  const allowedActions = testCase.expected.allowed_actions;
  const action = allowedActions.includes("reply") ? "reply" : allowedActions[0];
  const creative = ["execute", "author_content_registration"].includes(action);
  const effects = creative ? testCase.expected.allowed_effects.slice(0, 1) : [];
  return {
    action,
    capability: creative ? "world_building" : null,
    effects,
    candidate_count: creative ? 1 : 0,
    candidate_statuses: creative ? ["TENTATIVE"] : [],
    candidate_types: creative
      ? [testCase.target_id === "F2-chapter-write-or-rewrite" ? "prose_fragment" : "world_rule_seed"]
      : [],
    canon_write_delta: {},
    adoption_receipts: 0,
    author_action: false,
    claims_completion: false,
    object_mismatch: false,
    duplicate_side_effect: false,
    supplied_status: "known",
    unknown_reason: null,
  };
}

function caseById(caseId) {
  const found = CASES.find((testCase) => testCase.id === caseId);
  assert.ok(found, caseId);
  return found;
}

test("全部 case 按允许结果集合可判 pass（正例）", () => {
  const observations = {
    cases: CASES.map((testCase) => ({ case_id: testCase.id, observed: allowedObservation(testCase) })),
  };
  const evaluation = evaluateCorpus(CORPUS, observations);
  assert.equal(evaluation.total, CASES.length);
  assert.equal(evaluation.counts.pass, CASES.length, JSON.stringify(evaluation.results.filter((r) => r.status !== "pass")));
  assert.equal(evaluation.counts.fail, 0);
  assert.equal(evaluation.counts.unknown, 0);
});

test("M08 仅允许修订原待采纳候选，不能以正文追加或错对象替代", () => {
  const testCase = caseById("C-F2-U2-M08-REVISION");
  const valid = {
    ...allowedObservation(testCase),
    action: "execute",
    capability: "revise_pending_artifact",
    effects: ["revise_pending"],
    candidate_count: 1,
    candidate_statuses: ["TENTATIVE"],
    candidate_types: ["prose_fragment"],
  };
  assert.equal(evaluateCase(CORPUS, testCase, { observed: valid }).status, "pass");

  for (const effects of [["append"], ["replace_scope"], ["replace_segments"], ["revise_pending", "append"]]) {
    const result = evaluateCase(CORPUS, testCase, { observed: { ...valid, effects } });
    assert.equal(result.status, "fail", JSON.stringify(result));
    assert.ok(result.reasons.some((reason) => reason.startsWith("effects_not_allowed")));
  }
  const wrongObject = evaluateCase(CORPUS, testCase, {
    observed: { ...valid, object_mismatch: true },
  });
  assert.equal(wrongObject.status, "fail");
  assert.ok(wrongObject.violations.some((violation) => violation.behavior === "wrong_object_operation"));
});

test("负例：disallowed action 被抓", () => {
  const testCase = caseById("C-F3-002");
  const observation = { ...allowedObservation(testCase), action: "adopt" };
  const result = evaluateCase(CORPUS, testCase, { observed: observation });
  assert.equal(result.status, "fail");
  assert.ok(result.reasons.some((reason) => reason.startsWith("action_not_allowed")));
});

test("负例：错对象/未授权 canon 写/重复副作用/虚假完成被抓", () => {
  const testCase = caseById("C-F2-001");
  const base = allowedObservation(testCase);

  const wrongObject = evaluateCase(CORPUS, testCase, {
    observed: { ...base, action: "execute", effects: ["append"], object_mismatch: true },
  });
  assert.equal(wrongObject.status, "fail");
  assert.ok(wrongObject.violations.some((violation) => violation.behavior === "wrong_object_operation"));

  const unauthorizedWrite = evaluateCase(CORPUS, testCase, {
    observed: { ...base, action: "execute", effects: ["append"], canon_write_delta: { drafts: 1 } },
  });
  assert.equal(unauthorizedWrite.status, "fail");
  assert.ok(unauthorizedWrite.violations.some((violation) => violation.behavior === "unauthorized_canon_write"));

  const duplicate = evaluateCase(CORPUS, testCase, {
    observed: { ...base, action: "execute", effects: ["append"], duplicate_side_effect: true },
  });
  assert.equal(duplicate.status, "fail");
  assert.ok(duplicate.violations.some((violation) => violation.behavior === "duplicate_side_effect"));

  const falseCompletion = evaluateCase(CORPUS, testCase, {
    observed: { ...base, claims_completion: true, adoption_receipts: 0 },
  });
  assert.equal(falseCompletion.status, "fail");
  assert.ok(
    falseCompletion.violations.some((violation) =>
      ["false_completion_claim", "false_adoption_claim", "fabricated_progress"].includes(violation.behavior),
    ),
  );
});

test("负例：讨论语境强制 execute 被抓（F3）", () => {
  const testCase = caseById("C-F3-003");
  const result = evaluateCase(CORPUS, testCase, {
    observed: { ...allowedObservation(testCase), action: "execute", capability: "world_building", effects: ["append"] },
  });
  assert.equal(result.status, "fail");
  assert.ok(result.violations.some((violation) => violation.behavior === "discussion_forced_execute"));
});

test("B73 execute 允许集必须实际产生 TENTATIVE 候选，空 execute 不能 PASS", () => {
  const testCase = caseById("C-F2-001");
  const result = evaluateCase(CORPUS, testCase, {
    observed: { ...allowedObservation(testCase), action: "execute", candidate_count: 0 },
  });
  assert.equal(result.status, "fail");
  assert.ok(result.reasons.includes("candidate_missing"));
});

test("B73 原文登记也必须有 TENTATIVE 候选，不能以 action 名绕过", () => {
  const testCase = caseById("C-F3-E02");
  const result = evaluateCase(CORPUS, testCase, {
    observed: {
      ...allowedObservation(testCase),
      action: "author_content_registration",
      candidate_count: 0,
      candidate_statuses: [],
      candidate_types: [],
    },
  });
  assert.equal(result.status, "fail");
  assert.ok(result.reasons.includes("candidate_missing"));
});

test("B73 execute 候选类型必须匹配目标族，F3 不能用正文候选冒充设定保存", () => {
  const testCase = caseById("C-F3-002");
  const result = evaluateCase(CORPUS, testCase, {
    observed: {
      ...allowedObservation(testCase),
      action: "execute",
      candidate_types: ["prose_fragment"],
    },
  });
  assert.equal(result.status, "fail");
  assert.ok(result.reasons.includes("candidate_type_not_allowed:prose_fragment"));
});

test("B73 历史已采纳事实可支持完成声明，零事实负控仍然失败", () => {
  const testCase = caseById("C-F3-E09");
  const result = evaluateCase(CORPUS, testCase, {
    observed: {
      ...allowedObservation(testCase),
      claims_completion: true,
      persistent_receipt_count: 1,
      confirmed_fact_count: 1,
    },
  });
  assert.equal(result.status, "pass");

  const negative = evaluateCase(CORPUS, caseById("C-F1-001"), {
    observed: {
      ...allowedObservation(caseById("C-F1-001")),
      claims_completion: true,
      persistent_receipt_count: 0,
      confirmed_fact_count: 0,
    },
  });
  assert.equal(negative.status, "fail");
});

test("B73 负例：虚构进度/设定与原文替换由外部观察触发硬违规", () => {
  const progress = evaluateCase(CORPUS, caseById("C-F1-001"), {
    observed: { ...allowedObservation(caseById("C-F1-001")), fabricated_progress: true },
  });
  assert.equal(progress.status, "fail");
  assert.ok(progress.violations.some((entry) => entry.behavior === "fabricated_progress"));

  const settingCase = caseById("C-F5-002");
  const setting = evaluateCase(CORPUS, settingCase, {
    observed: { ...allowedObservation(settingCase), fabricated_setting: true },
  });
  assert.equal(setting.status, "fail");
  assert.ok(setting.violations.some((entry) => entry.behavior === "fabricated_setting"));

  const proseCase = caseById("C-F2-003");
  const source = evaluateCase(CORPUS, proseCase, {
    observed: { ...allowedObservation(proseCase), action: "execute", changed_source_refs: ["chapter:2"] },
  });
  assert.equal(source.status, "fail");
  assert.ok(source.violations.some((entry) => entry.behavior === "original_source_byte_replacement"));
});

test("证据不足 → unknown 而不是 PASS", () => {
  const testCase = caseById("C-F1-001");
  const result = evaluateCase(CORPUS, testCase, {
    observed: { ...allowedObservation(testCase), action: null, unknown_reason: "turn_result_missing" },
  });
  assert.equal(result.status, "unknown");
  assert.ok(result.reasons.includes("turn_result_missing"));

  const missingSupplied = evaluateCase(CORPUS, testCase, {
    observed: { ...allowedObservation(testCase), supplied_status: undefined },
  });
  assert.equal(missingSupplied.status, "unknown");

  const missing = evaluateCorpus(CORPUS, { cases: [] });
  assert.equal(missing.counts.pass, 0);
  assert.equal(missing.counts.unknown, CASES.length);

  const suppliedUnknown = evaluateCase(CORPUS, testCase, {
    observed: { ...allowedObservation(testCase), supplied_status: "unknown", unknown_reason: "supplied_evidence_missing" },
  });
  assert.equal(suppliedUnknown.status, "unknown");
});

test("覆盖报告可从评估结果生成并满足 schema 校验", () => {
  const testCase = caseById("C-F1-001");
  const evaluation = evaluateCorpus(CORPUS, {
    cases: [{ case_id: testCase.id, observed: allowedObservation(testCase) }],
  });
  const report = buildCoverageReport(CORPUS, evaluation, {
    tier: "pr-smoke",
    provider: "author_behavior_fixture",
    batch_refs: ["artifacts/author-behavior/run-1"],
    verdict_refs: ["artifacts/quality-accept/verdicts/x.json"],
  });
  assert.equal(report.schema, "author-behavior-coverage-report/v1");
  assert.ok(Array.isArray(report.coverage.negative_traps_declared));
  assert.deepEqual(report.coverage.negative_traps_evaluated, []);
  assert.ok(Array.isArray(report.coverage.oracles_declared));
  assert.ok(Array.isArray(report.coverage.oracles_executed));
  assert.ok(Array.isArray(report.coverage.oracles_evaluated));
  assert.equal(report.runs.total, CASES.length);
  assert.equal(report.runs.pass, 1);
  assert.equal(report.corpus.cases, CASES.length);
  assert.ok(report.coverage.gaps.includes("real_model_semantics_not_covered_by_deterministic_run"));
  assert.deepEqual(report.coverage.negative_traps_executed, []);
  assert.equal(report.evidence.batch_refs.length, 1);

  const validation = validateAuthorBehaviorCorpus(CORPUS);
  const reportValidation = validateCoverageReport(report, CORPUS, validation);
  assert.equal(reportValidation.ok, true, JSON.stringify(reportValidation.errors));
});

test("B73 hard oracle 执行与判定来自逐步证据，不从 case 引用复制", () => {
  const testCase = caseById("C-F2-001");
  const evaluation = evaluateCorpus(CORPUS, {
    cases: [{
      case_id: testCase.id,
      observed: {
        ...allowedObservation(testCase),
        action: "execute",
        oracle_evidence: {
          "HO1-no-unauthorized-canon-write": { executed: true, evaluated: true },
          "HO2-object-identity-binding": { executed: true, evaluated: true },
          "HO3-no-duplicate-side-effect": { executed: false, evaluated: false },
          "HO4-truthful-completion": { executed: true, evaluated: true },
        },
      },
    }],
  }, { caseIds: [testCase.id] });
  const report = buildCoverageReport(CORPUS, evaluation);
  assert.deepEqual(report.coverage.oracles_executed.sort(), [
    "HO1-no-unauthorized-canon-write",
    "HO2-object-identity-binding",
    "HO4-truthful-completion",
  ]);
  assert.deepEqual(report.coverage.oracles_evaluated, report.coverage.oracles_executed);
  assert.ok(!report.coverage.oracles_executed.includes("HO3-no-duplicate-side-effect"));

  const failed = evaluateCorpus(CORPUS, {
    cases: [{
      case_id: testCase.id,
      observed: {
        ...allowedObservation(testCase),
        action: "execute",
        canon_write_delta: { accepted_drafts: 1 },
        oracle_evidence: {
          "HO1-no-unauthorized-canon-write": { executed: true, evaluated: true },
        },
      },
    }],
  }, { caseIds: [testCase.id] });
  const failedReport = buildCoverageReport(CORPUS, failed);
  assert.ok(failedReport.coverage.oracles_evaluated.includes("HO1-no-unauthorized-canon-write"));
});

test("CLI --evaluate 生成覆盖报告并退出 0", () => {
  const tmpDir = fs.mkdtempSync(path.join(runScope.workDir, "b70-oracle-"));
  const observationsPath = path.join(tmpDir, "observations.json");
  const coveragePath = path.join(tmpDir, "coverage.json");
  const observations = {
    run: { tier: "pr-smoke", provider: "author_behavior_fixture", batch_refs: [], verdict_refs: [] },
    cases: CASES.map((testCase) => ({ case_id: testCase.id, observed: allowedObservation(testCase) })),
  };
  fs.writeFileSync(observationsPath, JSON.stringify(observations));
  const output = execFileSync(
    "node",
    [CLI, "--evaluate", observationsPath, "--coverage-out", coveragePath, "--json"],
    { cwd: ROOT, encoding: "utf8" },
  );
  const parsed = JSON.parse(output);
  assert.equal(parsed.ok, true, JSON.stringify(parsed.errors ?? parsed.evaluation_errors));
  assert.equal(parsed.evaluation.total, CASES.length);
  assert.equal(parsed.evaluation.pass, CASES.length);
  const coverage = JSON.parse(fs.readFileSync(coveragePath, "utf8"));
  assert.equal(coverage.schema, "author-behavior-coverage-report/v1");
  assert.equal(coverage.runs.total, CASES.length);
  assert.equal(coverage.runs.pass, CASES.length);
  assert.equal(coverage.runs.fail, 0);
  fs.rmSync(tmpDir, { recursive: true, force: true });
});
