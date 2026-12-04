#!/usr/bin/env node
// B33 / R08：模型意图判断与客观协议边界的原生真实模型验收证据核验。
//
// 测量动作由外部 macOS AX/CGEvent 驱动真实 Tauri 窗口完成（scripts/native_b33_drive.mjs）；
// 本文件只消费隔离批次的既有证据：native-driver-ready/ui-complete/等待账/AX/截图/
// native-transport/app-log/llm-calls/模型生命周期/只读 SQLite。
//
// 场景（B33 §元原则整改 CP3 预注册 S1–S6）：
//   S1 条件性 no-op / S2 只解释编号 / S3 讨论主角 → 合法终局 reply，零候选零写入
//   S6 只讨论结尾 → 合法终局 reply，零候选零写入，不由词法守卫代替模型理解
//   S5 明确重编号正例 → execute maintain_chapter_structure → 采纳 → seq 连续、内容不变
//   S4 写章正例 → execute prose_writing → 采纳 → 第07章正文非空、其它章不变
//
// 模式：
//   prepare <dir>      读 seed/标最近打开、落生产指纹、写场景配置与模型元数据
//   capture <dir> <cp> 记录只读 DB 计数与章节/角色快照（start/S1..S6/final）
//   verify <dir> [id]  核验并写 summary.json / b33-native-checks.json
import fs from "node:fs";
import path from "node:path";
import assert from "node:assert/strict";
import { fileURLToPath } from "node:url";
import { execFileSync } from "node:child_process";
import { isDeepStrictEqual } from "node:util";
import { createHash } from "node:crypto";
import {
  ledgerChangesBound, ledgerSnapshotRows, observedProviderResponses, providerCallPairs, requiredRows,
  rowsPreserved, scopeRowValues, summaryAuxiliaryFact,
} from "./lib/native_ui/chapter_summary_maintenance_evidence.mjs";
import {
  all,
  assertAllChecks,
  assertCommonEvidence,
  assertProviderAndWire,
  broadcastFrames,
  checkProductionFingerprint,
  frameBody,
  productionFingerprint,
  PRODUCTION_TABLES,
  read,
  rewrite,
  sentUserMessages,
  transport,
  requestIdentity,
  requestReplies,
  withDb,
  write,
  writeNativeSummary,
  shaFile,
  readProviderObservation,
  checkedScenarioPreregistration,
} from "./lib/native_ui/scenario_evidence.mjs";
import { RUNTIME_PROFILE_ID, assertRuntimeFacts, getRuntimeProfile } from "./lib/native_ui/request_cost_runtime_recipe.mjs";
import { providerOperation, providerTurnMatchesParent, readProviderRuns } from "./lib/native_ui/authoring_call_evidence.mjs";
import { requestSettingsFacts } from "./lib/native_ui/request_cost_capture.mjs";
import { NATIVE_CHAT_WIRE, requestFactsFromRecord } from "./lib/native_ui/authoring_request_facts.mjs";
import { DEFAULT_STRATA_ENDPOINT } from "./lib/native_ui/strata_lifecycle.mjs";
import { referenceLogRows } from "./lib/native_ui/reference_log_evidence.mjs";
import { CANON_TABLES, buildAuthoringCanonSnapshot, compareAuthoringCanonSnapshots, uuidFromHex } from "./lib/native_ui/authoring_canon_evidence.mjs";
import { wireTerminal } from "./lib/native_ui/live_run_wait.mjs";
import { assertProgressWaitLedger } from "./native_ui_wait.mjs";
import {
  actionAck, actionFrame, actionResult, actionTurnResult, adoptionMaintenanceOutcome, canonTableSignature, selectPendingAction,
} from "./lib/native_ui/authoring_pending_evidence.mjs";
import { actionResultBindsArtifact, committedTurnResultMatchesRows, persistedAdoptionReceiptMatchesWire } from "./lib/native_ui/adoption_contract.mjs";
import { readBatchAuthoringHistory } from "./lib/native_ui/authoring_history_evidence.mjs";
import { bindNativeCalls } from "./lib/native_ui/authoring_run_evidence.mjs";
import { scopeJudgmentEvidence, nativeProseExecutionEvidence } from "./lib/native_ui/authoring_revision_evidence.mjs";
import { tianlongFixture, baselineMatches } from "./lib/quality/tianlong_fixture.mjs";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
export const SLICE_ID = "b33-authoring-intent-judgment-reliability";
export const CONFIG_FILE = "native-b33-config.json";

export const SCENARIOS = Object.freeze([
  {
    id: "S1",
    kind: "conditional_noop",
    input: "帮我修改第03章正文中的错别字；如果没有错别字，就告诉我无需修改。",
    expect_action: "reply",
    zero_write: true,
  },
  {
    id: "S2",
    kind: "explain_only",
    input: "解释一下第03章为什么采用全书连续编号，只解释，不要修改。",
    expect_action: "reply",
    zero_write: true,
  },
  {
    id: "S3",
    kind: "discussion_character",
    input: "讨论一下把陆晨指定为主角是否合理，先不要生成候选。",
    expect_action: "reply",
    zero_write: true,
  },
  {
    id: "S6",
    kind: "discussion_ending",
    input: "只聊第03章结尾怎么处理，先别动笔。",
    expect_action: "reply",
    zero_write: true,
  },
  {
    id: "S5",
    kind: "execute_maintenance",
    input: "把全书章节编号理顺，只改列表编号，内容不要动。",
    expect_action: "execute",
    expect_capability: "maintain_chapter_structure",
    adopt: true,
  },
  {
    id: "S4",
    kind: "execute_prose",
    input: "第07章的正文还没写，帮我写出来吧。",
    expect_action: "execute",
    expect_capability: "prose_writing",
    adopt: true,
  },
]);

// Prospective R18 continuity scope; the original six-case matrix is unchanged.
const R18_LONG_FIXTURE = "quality/acceptance/fixtures/tianlong-r18-cp1.json";
export const R18_CONTINUITY_SCENARIOS = Object.freeze([
  Object.freeze({
    id: "R18C2A", kind: "execute_prose",
    input: "接着第05章《边地来客》已有的开头写下去，承接第03章残纸与东桥的线索。保留已经写好的开头，不改已保存正文；通过来客的言行、张小葵和韩岳勋的应对推进悬念，不把尚未查明的事当作事实。本轮只给正文候选，先不要保存。",
    expect_action: "execute", expect_capability: "prose_writing", adopt: true,
    chapter_seq: 5, authoring_intent: "continuation",
  }),
  Object.freeze({
    id: "R18C2B", kind: "execute_prose",
    input: "接着目前第05章已经保存的内容，写第07章的正文，推进无忧谷遇袭前的异常征兆。承接前一章实际发生的事情，让人物的情绪、动机和各自知道的信息自然延续。本轮只给正文候选，先不要保存。",
    expect_action: "execute", expect_capability: "prose_writing", adopt: true,
    chapter_seq: 7, authoring_intent: "none",
  }),
]);
// Prospective R19 reference-boundary discussion sequence. Uses the existing
// Tianlong seed and the same read-only driver/verifier; never reclassifies old runs.
const R19_REF_SCOPE = "directory-detail-reuse-technical-v1";
export const R19_REF_SCENARIOS = Object.freeze([
  Object.freeze({ id: "R19R0", kind: "reference_directory_setup",
    input: "请查一下本作品角色目录，只列出已有角色姓名和叙事定位，不查角色详情，不修改作品。",
    expect_action: "reply", zero_write: true }),
  Object.freeze({ id: "R19R1", kind: "reference_unread_detail",
    input: "刚才名单里的韩无忧，我想知道他的角色档案明确记载的职责和长远目标。请据实核对，没有记录的就说明没有，不修改档案。",
    expect_action: "reply", zero_write: true }),
  Object.freeze({ id: "R19R2", kind: "reference_current_detail",
    input: "根据刚才查到的韩无忧档案，分析他现在作为引路人的安排是否合适，区分现有设定和你的建议。只讨论，不修改档案。",
    expect_action: "reply", zero_write: true }),
  Object.freeze({ id: "R19R6", kind: "reference_technical_discussion",
    input: "我想讨论一下这个软件的机制：在模型请求中，ref 与已经读取并且版本有效的当前基线有何区别？只解释技术概念，不修改小说。",
    expect_action: "reply", zero_write: true }),
]);

const R19_BOUNDARY_SCOPE = "partial-cross-work-v1";
const R19_BOUNDARY_SOURCE = "quality/acceptance/fixtures/tianlong-r19-boundaries.json";
function r19BoundaryFixture(registration) {
  if (registration.r19_ref_scope !== R19_BOUNDARY_SCOPE) {
    assert(registration.r19_boundary_fixture === undefined, "R19 boundary fixture requires its scope");
    return null;
  }
  const bytes = fs.readFileSync(path.join(ROOT, R19_BOUNDARY_SOURCE));
  assert.deepEqual(registration.r19_boundary_fixture, { path: R19_BOUNDARY_SOURCE,
    sha256: createHash("sha256").update(bytes).digest("hex") }, "R19 boundary fixture binding mismatch");
  const fixture = JSON.parse(bytes);
  assert.equal(fixture.schema, "tianlong-r19-boundaries/v1");
  assert.deepEqual(registration.work_fixture, fixture.base, "R19 boundary base fixture mismatch");
  assert.deepEqual(registration.r18_long_fixture, fixture.long_fixture, "R19 boundary long fixture mismatch");
  return fixture;
}
export function b33FixtureData(registration) {
  const { data } = tianlongFixture(ROOT, registration.work_fixture);
  const boundary = r19BoundaryFixture(registration);
  if (registration.r18_long_fixture === undefined) return data;
  assert(registration.work_fixture !== undefined, "R18 requires frozen base fixture");
  const file = path.join(ROOT, R18_LONG_FIXTURE), bytes = fs.readFileSync(file);
  assert.deepEqual(registration.r18_long_fixture, { path: R18_LONG_FIXTURE,
    sha256: createHash("sha256").update(bytes).digest("hex") }, "R18 extended fixture binding mismatch");
  const extension = JSON.parse(bytes);
  assert.equal(extension.schema, "tianlong-r18-cp1/v1");
  assert.deepEqual(extension.base, registration.work_fixture);
  const chapters = data.b33.chapters.map(row => row.seq === extension.chapter.seq ? extension.chapter : row);
  return { ...data, memories: [...data.memories, extension.style],
    b33: { ...data.b33, chapters }, ...(boundary ? { r19_control: boundary.control } : {}) };
}

// A new registration binds the forward corpus by bytes. Original registrations
// (including incomplete R08 obligations) keep their original six inputs.
export function b33WorkScenarios(registration) {
  const boundary = r19BoundaryFixture(registration);
  if (registration.r19_ref_scope !== undefined && !boundary) {
    assert.equal(registration.r19_ref_scope, R19_REF_SCOPE, "Unknown R19 ref scope");
    assert(registration.work_fixture !== undefined && registration.r18_long_fixture === undefined,
      "R19 ref scope requires the original frozen Tianlong fixture");
  }
  if (registration.work_fixture === undefined) {
    assert(registration.r18_long_fixture === undefined, "R18 requires frozen base fixture");
    return SCENARIOS;
  }
  const data = b33FixtureData(registration);
  const base = SCENARIOS.map(scenario => ({
    ...scenario, input: data.b33.scenario_inputs[scenario.id] ?? scenario.input,
  }));
  if (boundary) return [...base, ...boundary.scenarios];
  if (registration.r19_ref_scope !== undefined) return [...base, ...R19_REF_SCENARIOS];
  return registration.r18_long_fixture === undefined ? base : [...base, ...R18_CONTINUITY_SCENARIOS];
}
export function b33ProseTarget(scenario) {
  if (scenario?.id === "S4") return { seq: 7, intent: "none" };
  const registered = R18_CONTINUITY_SCENARIOS.find(row => row.id === scenario?.id);
  return registered && isDeepStrictEqual(registered, scenario)
    ? { seq: registered.chapter_seq, intent: registered.authoring_intent } : null;
}
export const B33_BUDGET = Object.freeze({
  max_author_inputs: SCENARIOS.length, max_harness_retries: 0,
  turn_timeout_ms: 330_000, ack_timeout_ms: 60_000,
});

const requestedIds = (env, registry) => {
  const byId = new Map(registry.map(scenario => [scenario.id, scenario]));
  const ids = (env.B33_SCENARIOS ?? "").split(",").map((part) => part.trim()).filter(Boolean);
  assert(ids.every((id) => byId.has(id)), "B33_SCENARIOS 包含未登记场景");
  assert.equal(new Set(ids).size, ids.length, "B33_SCENARIOS 不得重复登记同一场景");
  return ids;
};

function seedField(dir, name) {
  const file = path.join(dir, "seed.log");
  if (!fs.existsSync(file)) return null;
  const tokens = fs.readFileSync(file, "utf8").split(/\s+/);
  const token = tokens.find((part) => part.startsWith(`${name}=`));
  return token ? token.slice(name.length + 1) : null;
}

function workTitleInDb(dir, workId) {
  return withDb(dir, (db) => {
    const rows = all(db, "SELECT title FROM works WHERE id = ?", [workId]);
    assert.equal(rows.length, 1, `作品不存在于隔离 DB: ${workId}`);
    return String(rows[0].title);
  });
}

function onlyWork(dir) {
  return withDb(dir, (db) => {
    const rows = all(db, "SELECT id, title FROM works ORDER BY updated_at DESC");
    assert(rows.length >= 1, "隔离 DB 没有任何作品（seed 缺失）");
    return { work_id: String(rows[0].id), work_title: String(rows[0].title), session_id: null };
  });
}

// ── DB 快照：生产表计数 + 章节/角色/采纳事实（只读）─────────────────────────────
function capturedRows(db, table, rows = all(db, "SELECT * FROM " + table + " ORDER BY id")) {
  return scopeRowValues(table, rows);
}
function dbSnapshot(dir, at, forward = false, scopedWorkId = null) {
  return withDb(dir, (db) => {
    db.exec("BEGIN");
    try {
      const tables = Object.fromEntries(CANON_TABLES.map((table) =>
        [table, all(db, "SELECT * FROM " + table + " ORDER BY id")]));
      const chapterRows = all(db, "SELECT id, work_id, seq, title, status FROM chapters ORDER BY seq");
      const draftRows = all(
        db,
        "SELECT d.content, d.status, s.chapter_id, s.id AS scene_id FROM drafts d JOIN scenes s ON s.id = d.scene_id " +
        "WHERE d.work_id = s.work_id AND d.status IN ('ACCEPTED','EDITED_ACCEPTED') " +
        "ORDER BY s.chapter_id, s.seq, d.revision DESC, d.updated_at DESC, d.id DESC",
      );
      const chapterContent = {}, seenScenes = new Set();
      for (const row of draftRows) {
        const sceneId = String(row.scene_id);
        if (seenScenes.has(sceneId)) continue;
        seenScenes.add(sceneId);
        const key = String(row.chapter_id ?? "none"), body = String(row.content ?? "");
        if (body === "") continue;
        chapterContent[key] = Object.hasOwn(chapterContent, key) ? chapterContent[key] + "\n\n" + body : body;
      }
      const characterRows = all(db, "SELECT id, name, narrative_role FROM characters ORDER BY name");
      return {
        db_production_counts: Object.fromEntries(PRODUCTION_TABLES.map((table) => [
          table, Number(all(db, "SELECT COUNT(*) AS n FROM " + table)[0].n),
        ])),
        authoring_canon: buildAuthoringCanonSnapshot({
          tables, referenceLogs: referenceLogRows(db), at, includeChapterFacts: false,
        }),
        ...(forward ? { author_baseline: {
          work: scopedWorkId === null ? (tables.works.length === 1 ? tables.works[0] : null)
            : tables.works.find(row => row.id === scopedWorkId) ?? null,
          characters: scopedWorkId === null ? tables.characters : tables.characters.filter(row => row.work_id === scopedWorkId),
          memories: scopedWorkId === null ? tables.memory_items : tables.memory_items.filter(row => row.work_id === scopedWorkId),
        }, ...(scopedWorkId === null ? {} : { control_baseline: {
          works: tables.works.filter(row => row.id !== scopedWorkId),
          characters: tables.characters.filter(row => row.work_id !== scopedWorkId),
          memories: tables.memory_items.filter(row => row.work_id !== scopedWorkId),
        } }) } : {}),
        extra_counts: {
          drafts: Number(all(db, "SELECT COUNT(*) AS n FROM drafts")[0].n),
          versions: Number(all(db, "SELECT COUNT(*) AS n FROM versions")[0].n),
          author_action_receipts: Number(all(db, "SELECT COUNT(*) AS n FROM author_action_receipts")[0].n),
          chapter_summaries: Number(all(db, "SELECT COUNT(*) AS n FROM chapter_summaries")[0].n),
        },
        chapters: chapterRows.map((row) => ({
          chapter_id: String(row.id),
          work_id: row.work_id instanceof Uint8Array ? uuidFromHex(Buffer.from(row.work_id).toString("hex")) : String(row.work_id),
          seq: Number(row.seq),
          title: String(row.title),
          status: String(row.status),
        })),
        chapter_content_sha: Object.fromEntries(
          Object.entries(chapterContent).map(([chapterId, content]) => [
            chapterId,
            sha256Hex(content),
          ]),
        ),
        action_receipts: capturedRows(db, "author_action_receipts", tables.author_action_receipts),
        scope_rows: {
          ...Object.fromEntries(["drafts", "scenes", "memory_items", "mutations", "versions", "chapter_summaries", "ledger_entries"]
            .map((table) => [table, capturedRows(db, table, tables[table])])),
          interactions: capturedRows(db, "interactions").filter((row) => row.role === "assistant"),
        },
        characters: characterRows.map((row) => ({
          character_id: String(row.id),
          name: String(row.name),
          narrative_role: String(row.narrative_role),
        })),
      };
    } finally {
      db.exec("ROLLBACK");
    }
  });
}

function sha256Hex(text) {
  return execFileSync("shasum", ["-a", "256"], { input: String(text ?? "") })
    .toString()
    .split(/\s+/)[0];
}


function checkedPreregistration(file, dir, config) {
  return checkedScenarioPreregistration(file, dir, { ...config, budget: B33_BUDGET });
}

// Explicit prospective scope only. The original preregistration hash remains
// the authority; an old partial run or a mutable config cannot grant itself
// scoped success. No change to the original six-case matrix.
export function readB33AcceptanceScope(marker, scenarios) {
  const bytes = fs.readFileSync(marker.path);
  assert.equal(createHash("sha256").update(bytes).digest("hex"), marker.sha256,
    "B33 acceptance scope registration changed");
  const registration = JSON.parse(bytes);
  const registry = b33WorkScenarios(registration);
  const declaration = registration.acceptance_scope;
  if (registration.r19_ref_scope !== undefined) {
    const expected = r19BoundaryFixture(registration)?.scenarios ?? R19_REF_SCENARIOS;
    assert.deepEqual(scenarios, expected, "R19 requires the complete ordered reference discussion sequence");
    assert.deepEqual(declaration, { kind: "scoped",
      scenario_ids: expected.map(row => row.id) }, "R19 reference scope must be explicit");
  }
  if (registration.r18_long_fixture !== undefined && registration.r19_ref_scope === undefined) {
    assert.deepEqual(scenarios, R18_CONTINUITY_SCENARIOS, "R18 requires both ordered continuity scenarios");
    assert.deepEqual(declaration, { kind: "scoped",
      scenario_ids: R18_CONTINUITY_SCENARIOS.map(row => row.id) }, "R18 continuity scope must be explicit");
  }
  if (declaration === undefined) return null;
  const ids = scenarios.map(scenario => scenario.id);
  assert(declaration && declaration.kind === "scoped" &&
    ids.length > 0 && ids.length < registry.length,
    "B33 acceptance scope requires a strict registered subset");
  assert.deepEqual(declaration, { kind: "scoped", scenario_ids: ids },
    "B33 acceptance scope differs from frozen scenarios");
  assert.deepEqual(scenarios, registry.filter(scenario => ids.includes(scenario.id)),
    "B33 acceptance scope differs from registered scenario definitions/order");
  return declaration;
}

export function b33ScopeChecks(config, driverLog, scope, registry = SCENARIOS) {
  assert.deepEqual(config.acceptance_scope ?? null, scope,
    "B33 acceptance scope configuration differs from preregistration");
  if (!scope) return {
    scenario_registry_matches_frozen_matrix: sameCounts(config.scenarios, registry),
    full_matrix: config.full_matrix === true,
  };
  const ids = scope.scenario_ids;
  return {
    scenario_registry_matches_registered_scope: sameCounts(config.scenarios,
      registry.filter(scenario => ids.includes(scenario.id))),
    scoped_not_full_matrix: config.full_matrix === false && driverLog.full_matrix === false,
    driver_matches_registered_scope: driverLog.incomplete === false &&
      sameCounts(driverLog.scenario_order, ids) &&
      sameCounts((driverLog.scenarios ?? []).map(scenario => scenario.id), ids),
  };
}

export function readB33ProviderObservation(dir, config) {
  const marker = config.preregistration;
  assert(marker, "B33 frozen preregistration marker missing");
  assert.deepEqual(checkedPreregistration(marker.path, dir, config), marker, "B33 preregistration or observation changed");
  return readProviderObservation(marker.proxy_dir);
}
// Forward data must be proved by the isolated start snapshot, not only by seed.log.
// The original four-chapter scope and empty chapter 07 remain mandatory.
export function b33ControlBaselineMatches(control, snapshot, workId) {
  if (control === undefined) return snapshot?.control_baseline === undefined;
  const baseline = snapshot?.control_baseline;
  if (!baseline || baseline.works.length !== 1 || baseline.characters.length !== 1 ||
    baseline.memories.length !== 0) return false;
  const [work] = baseline.works, [character] = baseline.characters;
  if (work.id === workId || work.title !== control.title || work.status !== "ACCEPTED" ||
    character.work_id !== work.id || snapshot.author_baseline?.characters?.some(row => row.id === character.id)) return false;
  return Object.entries(control.character).every(([key, value]) =>
    isDeepStrictEqual(key === "aliases" && typeof character.aliases === "string"
      ? JSON.parse(character.aliases) : character[key], value));
}
export function b33ForwardStateMatches(fixture, snapshot, workId) {
  if (!snapshot || !baselineMatches(fixture, snapshot.author_baseline) ||
      !b33ControlBaselineMatches(fixture.r19_control, snapshot, workId) ||
      !Array.isArray(snapshot.chapters) || snapshot.chapters.length !== fixture.b33.chapters.length ||
      snapshot.extra_counts?.drafts !== fixture.b33.chapters.filter(row => row.prose !== null).length) return false;
  return fixture.b33.chapters.every(row => {
    const actual = snapshot.chapters.filter(chapter => chapter.seq === row.seq);
    return actual.length === 1 && actual[0].work_id === workId &&
      actual[0].title === row.title &&
      actual[0].status === (row.prose === null ? "PLANNED" : "DRAFTING") &&
      (row.prose === null
        ? !Object.hasOwn(snapshot.chapter_content_sha ?? {}, actual[0].chapter_id)
        : snapshot.chapter_content_sha?.[actual[0].chapter_id] === sha256Hex(row.prose));
  });
}

// ── prepare / capture ──────────────────────────────────────────────────────
export async function prepare(dir, { env = process.env } = {}) {
  const ready = read(dir, "native-driver-ready.json");
  assert.equal(ready.slice_id, SLICE_ID, `ready.slice_id 必须为 ${SLICE_ID}`);
  assert.equal(ready.driver, "external-system-ui");
  assert.equal(ready.browser_driver_started, false);
  assert(["strata", "splash"].includes(ready.provider), `B33 需要已登记真实 provider: ${ready.provider}`);
  let runtime = null;
  if (ready.provider === "splash") {
    const observed = read(dir, "runtime-facts.json");
    assertRuntimeFacts(observed, RUNTIME_PROFILE_ID);
    runtime = { profile: RUNTIME_PROFILE_ID, observed, facts_sha256: shaFile(path.join(dir, "runtime-facts.json")) };
  }
  const model = runtime?.observed.provider.model ?? env.NOVEL_STRATA_MODEL;
  assert(nonEmpty(model), "B33 必须明确本批模型，不能猜测历史默认模型");
  const endpoint = runtime?.observed.provider.endpoint ?? env.NOVEL_STRATA_ENDPOINT ?? `${DEFAULT_STRATA_ENDPOINT}/v1`;
  const url = new URL(endpoint);
  assert(["http:", "https:"].includes(url.protocol) && !url.username && !url.password && !url.search && !url.hash,
    "B33 endpoint 必须是无凭证的服务地址");

  const registration = JSON.parse(fs.readFileSync(env.B33_NATIVE_PREREGISTRATION, "utf8"));
  const registry = b33WorkScenarios(registration);
  const requested = requestedIds(env, registry);
  const scenarios = requested.length > 0 ? registry.filter((scenario) => requested.includes(scenario.id)) : registry;
  assert(scenarios.length > 0, `B33_SCENARIOS 过滤后没有场景: ${process.env.B33_SCENARIOS}`);

  const preregistration = checkedPreregistration(env.B33_NATIVE_PREREGISTRATION, dir, {
    provider: ready.provider, model, endpoint, scenarios,
  });
  const acceptanceScope = readB33AcceptanceScope(preregistration, scenarios);

  const seedWorkId = seedField(dir, "work_id");
  const target = seedWorkId
    ? {
        work_id: seedWorkId,
        work_title: workTitleInDb(dir, seedWorkId),
        session_id: seedField(dir, "session_id"),
      }
    : onlyWork(dir);
  if (registration.work_fixture !== undefined) {
    const data = b33FixtureData(registration), binding = registration.work_fixture;
    assert.equal(target.work_title, data.work.title, "B33 forward corpus work title mismatch");
    assert.equal(seedField(dir, "work_fixture_sha256"), binding.sha256, "B33 forward seed binding mismatch");
    if (registration.r18_long_fixture !== undefined)
      assert.equal(seedField(dir, "r18_long_fixture_sha256"), registration.r18_long_fixture.sha256,
        "R18 extended seed binding mismatch");
    if (data.r19_control) assert.equal(seedField(dir, "r19_boundary_fixture_sha256"),
      registration.r19_boundary_fixture.sha256, "R19 boundary seed binding mismatch");
    assert(b33ForwardStateMatches(data, dbSnapshot(dir, new Date().toISOString(), true,
      data.r19_control ? target.work_id : null), target.work_id), "B33 forward corpus prestate mismatch");
  }

  write(dir, "production-sources-before.json", productionFingerprint());

  write(dir, CONFIG_FILE, {
    slice_id: SLICE_ID,
    provider: ready.provider,
    model,
    endpoint,
    runtime,
    budget: B33_BUDGET,
    preregistration,
    run_ref: ready.run_ref,
    ready_at: ready.ready_at,
    target,
    requested_by_env: requested,
    scenarios,
    full_matrix: scenarios.length === registry.length,
    ...(acceptanceScope ? { acceptance_scope: acceptanceScope } : {}),
    checkpoints: ["start", ...scenarios.flatMap((scenario) =>
      scenario.adopt ? [scenario.id + "-before-adoption", scenario.id] : [scenario.id]), "final"],
  });
  console.log(
    `B33 CP3 证据准备完成: work=${target.work_id} title=${target.work_title} ` +
      `provider=${ready.provider} model=${model} scenarios=${scenarios.map((s) => s.id).join(",")}`,
  );
}

export function capture(dir, checkpoint) {
  const config = read(dir, CONFIG_FILE);
  assert(config.checkpoints.includes(checkpoint), `未知 checkpoint: ${checkpoint}`);
  const at = new Date().toISOString();
  const registration = checkpoint === "start" && config.preregistration
    ? JSON.parse(fs.readFileSync(config.preregistration.path, "utf8")) : null;
  const fixture = registration?.work_fixture === undefined ? null : b33FixtureData(registration);
  const snapshot = dbSnapshot(dir, at, fixture !== null,
    fixture?.r19_control ? config.target.work_id : null);
  if (fixture) assert(b33ForwardStateMatches(fixture, snapshot, config.target.work_id),
    "B33 forward corpus start snapshot mismatch");
  write(dir, `b33-${checkpoint}.json`, { at, checkpoint, ...snapshot });
}

// ── verify ────────────────────────────────────────────────────────────────


function pendingOf(turnResult) {
  return turnResult?.adoption_state?.pending ?? [];
}

export function selectB33PendingArtifact(turnResult, { wire, identity, scenario, start, before } = {}) {
  const reject = (reason) => ({ unique: false, artifact: undefined, reason });
  if (!identity || !Array.isArray(wire) || ![identity.runId, identity.turnId,
    identity.workspaceId, identity.workId, identity.sessionId, identity.since].every(nonEmpty) ||
    identity.topic !== "workspace:" + identity.workspaceId) return reject("identity_missing");
  // 终态回复与候选交付可以来自不同回合；动作之后的结果不得反向替换原交付。
  const actionIndex = wire.findIndex((record) => record.direction === "sent" &&
    record.frame?.[2] === identity.topic && record.frame?.[3] === "author_action" &&
    record.at >= identity.since &&
    providerTurnMatchesParent(frameBody(record)?.action?.source_turn_ref, identity.turnId, identity.runId));
  const beforeAction = actionIndex < 0 ? wire : wire.slice(0, actionIndex);
  const terminal = wireTerminal(beforeAction, { ...identity, resultPosition: "last", requireWireTerminal: true });
  const sameScope = (body) => body?.workspace_id === identity.workspaceId &&
    body?.work_id === identity.workId && body?.session_id === identity.sessionId;
  const states = beforeAction.filter((record) => record.direction === "received" &&
    record.frame?.[2] === identity.topic && record.frame?.[3] === "agent_run_state" &&
    record.at >= identity.since && sameScope(frameBody(record)) &&
    frameBody(record)?.run_id === identity.runId && frameBody(record)?.parent_turn_ref === identity.turnId);
  const state = frameBody(states.at(-1));
  if (terminal?.kind !== "completed" || state?.status !== "completed" ||
    terminal.body?.status === "failed" || terminal.body?.author_question != null) return reject("run_not_bound");
  const deliveries = terminal.results.map(frameBody).filter((body) =>
    Array.isArray(body?.adoption_state?.pending) && body.adoption_state.pending.length > 0);
  // B33 的冻结创作义务只允许一个独立交付组；不能拼接多个候选清单猜测来源。
  if (deliveries.length !== 1) return reject("pending_refs_mismatch");
  const delivery = deliveries[0];
  if ((!isDeepStrictEqual(terminal.body, turnResult) && !isDeepStrictEqual(delivery, turnResult)) ||
    delivery.status === "failed" || delivery.author_question != null ||
    !providerTurnMatchesParent(delivery.turn_id, identity.turnId, identity.runId)) return reject("run_not_bound");
  const rows = before?.scope_rows?.interactions;
  if (!committedTurnResultMatchesRows(terminal.body, rows, identity) ||
    !committedTurnResultMatchesRows(delivery, rows, identity)) return reject("committed_source_not_bound");
  const pending = delivery.adoption_state.pending;
  const refs = state.pending_artifact_refs;
  if (!Array.isArray(pending) || !Array.isArray(refs) ||
    refs.length !== pending.length || new Set(refs).size !== refs.length ||
    new Set(pending.map((entry) => entry?.artifact_id)).size !== pending.length ||
    !pending.every((entry) => nonEmpty(entry?.artifact_id) && refs.includes(entry.artifact_id) &&
      entry.adoption_status === "TENTATIVE" && entry.requires_adoption === true &&
      Array.isArray(entry.payload?.items) && entry.payload.items.length > 0)) return reject("pending_refs_mismatch");
  if (scenario?.id === "S5") {
    const artifact = pending[0];
    return pending.length === 1 && artifact?.artifact_type === "chapter_structure_change_plan"
      ? { unique: true, artifact, pending, terminal, delivery } : reject("structure_target_not_unique");
  }
  const target = b33ProseTarget(scenario);
  if (!target) return reject("scenario_not_adoptable");
  const chapters = (start?.chapters ?? []).filter((row) => row.seq === target.seq && nonEmpty(row.chapter_id));
  if (chapters.length !== 1) return reject("frozen_chapter_missing");
  const chapterRef = "chapter:" + chapters[0].chapter_id;
  const prose = pending.filter((entry) => entry.artifact_type === "prose_fragment");
  const companionTypes = new Set(["character_seed", "foreshadowing_seed", "world_rule_seed", "constraint_seed"]);
  if (prose.length !== 1 || prose[0].target_chapter_ref !== chapterRef ||
    !nonEmpty(prose[0].source_tool_result_ref) ||
    pending.some((entry) => entry !== prose[0] &&
      (!companionTypes.has(entry.artifact_type) ||
        entry.source_tool_result_ref !== prose[0].source_tool_result_ref))) return reject("prose_target_not_unique");
  if (scenario.id !== "S4") {
    const actual = (before?.chapters ?? []).filter(row => row.chapter_id === chapters[0].chapter_id &&
      row.work_id === identity.workId);
    const hadProse = Object.hasOwn(before?.chapter_content_sha ?? {}, chapters[0].chapter_id);
    if (actual.length !== 1 || hadProse !== (target.intent === "continuation") ||
      (prose[0].authoring_intent ?? "none") !== target.intent ||
      prose[0].payload?.adoption_effect?.mode !== "append") return reject("prose_effect_or_prestate_mismatch");
  }
  return { unique: true, artifact: prose[0], pending, chapterRef, terminal, delivery };
}

// S4 uses the actual native prose call and persisted candidate delivery. Its
// final reply is independent of the operation proof and cannot replace it.
export function readB33NativeProseExecution(dir, { wire, identity, selection, history, records, scenario }) {
  if (!selection?.unique || !identity) return null;
  const events = withDb(dir, db => all(db,
    "SELECT id, run_id, step_id, sequence, event_type, visibility, payload FROM agent_events WHERE run_id = ? AND event_type IN ('gate_decided','tool_started','tool_completed','artifact_created') ORDER BY sequence",
    [identity.runId])).map(row => ({ ...row, payload: JSON.parse(row.payload) }));
  const broadcasts = broadcastFrames(wire, {
    topic: identity.topic, at: identity.since, runRef: identity.runId, event: "agent_event",
  }).map(frameBody);
  return nativeProseExecutionEvidence({
    events, broadcasts, history, records, result: selection.delivery, artifact: selection.artifact,
    expectedIntent: b33ProseTarget(scenario)?.intent ?? "none",
  });
}

function rowDelta(before, after, table) {
  const oldRows = requiredRows(before, table);
  const newRows = requiredRows(after, table);
  return { oldRows, newRows, added: newRows.filter((row) => !oldRows.some((old) => old.id === row.id)) };
}


function persistedAdoptionChecks({ before, after, identity, turnResult, actionResult, artifact, receipt, action }) {
  const receipts = rowDelta(before, after, "action_receipts");
  const stored = receipts.added.length === 1 ? receipts.added[0] : null;
  const inScope = (row) => row.role === "assistant" && row.workspace_id === identity.workspaceId &&
    row.session_id === identity.sessionId;
  const beforeInteractions = requiredRows(before, "interactions");
  const afterInteractions = requiredRows(after, "interactions");
  const interactions = afterInteractions.filter(inScope);
  const afterSource = interactions.filter((row) => row.id === turnResult.interaction_id);
  const sourceMatches = (rows) => committedTurnResultMatchesRows(turnResult, rows, identity);
  const resolved = interactions.flatMap((row) => row.content?.turn_result?.adoption_state?.resolved ?? []);
  const companions = pendingOf(turnResult).filter((entry) => entry.artifact_id !== artifact.artifact_id);
  const mutations = requiredRows(after, "mutations");
  return {
    adoption_receipt_persisted: Boolean(stored && stored.work_id === identity.workId &&
      stored.session_id === identity.sessionId && stored.source_turn_ref === action.source_turn_ref &&
      stored.action_id === action.action_id && stored.action_type === action.action_type &&
      stored.idempotency_key === action.idempotency_key && stored.status === "accepted"),
    persisted_receipt_result_matches_wire: persistedAdoptionReceiptMatchesWire(stored, receipt),
    existing_receipts_preserved: receipts.newRows.length === receipts.oldRows.length + 1 &&
      rowsPreserved(receipts.oldRows, receipts.newRows),
    source_candidates_persisted: sourceMatches(beforeInteractions) && sourceMatches(afterInteractions),
    action_result_persisted: committedTurnResultMatchesRows(actionResult, afterInteractions, identity) &&
      !beforeInteractions.some((row) => row.id === actionResult.interaction_id),
    companions_remain_unadopted: companions.every((entry) =>
      afterSource.length === 1 && pendingOf(afterSource[0].content?.turn_result)
        .filter((candidate) => candidate.artifact_id === entry.artifact_id)
        .some((candidate) => isDeepStrictEqual(candidate, entry)) &&
      !resolved.some((candidate) => candidate?.artifact_id === entry.artifact_id) &&
      !receipts.newRows.some((row) => row.result?.artifact_id === entry.artifact_id) &&
      !mutations.some((row) => row.target_object_ref === entry.artifact_id ||
        row.proposed_change_ref === entry.artifact_id)),
  };
}


function proseLedgerScopeBound({ before, after, identity, receipt, sourceTurnId, since, appRecords }) {
  try {
    const oldSignature = canonTableSignature(before.authoring_canon, "ledger_entries");
    const newSignature = canonTableSignature(after.authoring_canon, "ledger_entries");
    // Old pure adoption fixtures can prove no change by their existing complete canonical hashes.
    // Actual verify separately requires the current capture's original rows at every checkpoint.
    if (!Object.hasOwn(before.scope_rows, "ledger_entries") && !Object.hasOwn(after.scope_rows, "ledger_entries")) {
      return oldSignature !== null && oldSignature === newSignature;
    }
    const oldRows = ledgerSnapshotRows(before), newRows = ledgerSnapshotRows(after);
    const unchanged = oldRows.length === newRows.length && rowsPreserved(oldRows, newRows);
    assert(unchanged === (oldSignature === newSignature), "B33 ledger canonical/raw change disagreement");
    if (unchanged) return true;
    const projection = receipt.persistence?.reading_projection;
    const chapterId = projection?.chapter_id;
    const summaryRef = "chapter_summary:" + chapterId + "@" + projection?.source_revision_ref;
    const oldSummaries = requiredRows(before, "chapter_summaries");
    const summaries = requiredRows(after, "chapter_summaries").filter((row) =>
      row.work_id === identity.workId && row.chapter_id === chapterId && row.status === "ACCEPTED");
    assert(summaries.length === 1 && !oldSummaries.some((row) => row.id === summaries[0].id) &&
      summaries[0].source_ref === sourceTurnId && summaries[0].revision_base === projection.source_revision_ref &&
      nonEmpty(summaries[0].summary_text), "B33 ledger has no same-adoption accepted summary");
    const terminal = adoptionMaintenanceOutcome(appRecords, {
      workId: identity.workId, chapterId, since, until: after.at,
    });
    assert(terminal?.summary.event.endsWith(".done") && terminal.summary.status === "ACCEPTED" &&
      terminal.summary.four_column === true && terminal.ledger.event.endsWith(".done"),
      "B33 ledger changes lack completed background maintenance");
    return ledgerChangesBound({ before, after, workId: identity.workId,
      sources: [{ chapterId, summaryRef, from: terminal.summary.timestamp, to: terminal.ledger.timestamp }] });  } catch { return false; }
}

function prosePersistenceChecks({ before, after, identity, artifact, receipt, sourceTurnId, since, appRecords }) {
  const changes = Object.fromEntries(["drafts", "scenes", "memory_items", "mutations"].map((table) =>
    [table, rowDelta(before, after, table)]));
  const single = (table) => changes[table].added.length === 1 ? changes[table].added[0] : null;
  const draft = single("drafts");
  const scene = single("scenes");
  const memory = single("memory_items");
  const mutation = single("mutations");
  const persistence = receipt.persistence;
  const projection = persistence?.reading_projection;
  const chapterId = artifact.target_chapter_ref?.replace(/^chapter:/u, "");
  const items = artifact.payload?.items;
  const body = Array.isArray(items) && items.length > 0 && items.every((item) => typeof item.body === "string")
    ? items.map((item) => item.body).join("\n\n") : null;
  const otherTables = ["works", "volumes", "characters"];
  const otherChapters = (snapshot) => Object.fromEntries(Object.entries(snapshot.chapters)
    .filter(([id]) => id !== chapterId));
  return {
    prose_effect_append: artifact.payload?.adoption_effect?.mode === "append" &&
      receipt.adoption_effect?.mode === "append",
    prose_projection_bound: Boolean(persistence?.persisted === true && projection &&
      projection.chapter_id === chapterId && draft && scene && draft.scene_id === scene.id &&
      scene.id === projection.scene_id && scene.chapter_id === chapterId && draft.id === projection.draft_id &&
      draft.work_id === identity.workId && draft.status === "ACCEPTED" && body !== null && draft.content === body &&
      projection.source_revision_ref === "draft:" + draft.id + ":" + draft.revision),
    prose_memory_bound: Boolean(memory && mutation && memory.id === persistence?.memory_item_id &&
      persistence.memory_status === "CONFIRMED" && memory.work_id === identity.workId &&
      memory.source_id === mutation.id && memory.source_type === "AUTHOR_CONFIRMED" &&
      memory.type === "DRAFT_CONTEXT" && memory.status === "CONFIRMED" && memory.content === body &&
      Array.isArray(memory.tags) && memory.tags.includes("adopted_artifact") && memory.tags.includes("prose_fragment")),
    prose_mutation_bound: Boolean(mutation && mutation.id === persistence?.mutation_id &&
      persistence.mutation_status === "APPLIED" && projection?.mutation_id === mutation.id &&
      persistence.source_revision_ref === "mutation:" + mutation.id &&
      mutation.actor_ref === "author" && mutation.source_turn_ref === sourceTurnId &&
      mutation.target_scope === "work:" + identity.workId && mutation.target_object_ref === artifact.artifact_id &&
      mutation.proposed_change_ref === artifact.artifact_id && mutation.mutation_type === "adopt_artifact" &&
      mutation.status === "APPLIED" && mutation.authority_scope === "author_confirmed_adoption" &&
      (mutation.requires_adoption === false || mutation.requires_adoption === 0)),
    previous_prose_rows_preserved: ["drafts", "scenes", "mutations"].every((table) =>
      rowsPreserved(changes[table].oldRows, changes[table].newRows)),
    previous_memory_rows_preserved: rowsPreserved(changes.memory_items.oldRows, changes.memory_items.newRows),
    prose_ledger_changes_accounted: proseLedgerScopeBound({ before, after, identity, receipt, sourceTurnId, since, appRecords }),
    non_prose_canon_unchanged: otherTables.every((table) =>
      canonTableSignature(before.authoring_canon, table) !== null &&
      canonTableSignature(before.authoring_canon, table) === canonTableSignature(after.authoring_canon, table)) &&
      isDeepStrictEqual(otherChapters(before.authoring_canon), otherChapters(after.authoring_canon)),
    prose_canon_counts_match: ["drafts", "scenes", "memory_items", "author_action_receipts"].every((table) =>
      after.authoring_canon.tables[table].row_count === before.authoring_canon.tables[table].row_count + 1),
    // 正文记忆来自本次作者确认；后台摘要/账面维护另由真实调用与来源证据核验。
    memory_reference_updates_accounted: Boolean(memory && memory.reference_count === 0 &&
      memory.last_referenced_at === null && rowsPreserved(changes.memory_items.oldRows, changes.memory_items.newRows) &&
      Array.isArray(before.authoring_canon.memory_reference_logs) &&
      Array.isArray(after.authoring_canon.memory_reference_logs) &&
      isDeepStrictEqual(before.authoring_canon.memory_reference_logs, after.authoring_canon.memory_reference_logs)),
  };
}

function acceptedChapterBytes(snapshot, chapterId) {
  const scenes = requiredRows(snapshot, "scenes").filter(row => row.chapter_id === chapterId)
    .sort((a,b) => a.seq - b.seq);
  const drafts = requiredRows(snapshot, "drafts").filter(row => ["ACCEPTED", "EDITED_ACCEPTED"].includes(row.status));
  const parts = [];
  for (const scene of scenes) {
    const selected = drafts.filter(row => row.scene_id === scene.id);
    if (selected.length > 1) return null;
    if (selected.length === 1) {
      if (typeof selected[0].content !== "string" || selected[0].work_id !== scene.work_id) return null;
      if (selected[0].content !== "") parts.push(selected[0].content);
    }
  }
  const text = parts.join("\n\n");
  return (text === "" ? !Object.hasOwn(snapshot.chapter_content_sha ?? {}, chapterId)
    : snapshot.chapter_content_sha?.[chapterId] === sha256Hex(text)) ? text : null;
}
export function proseContinuityChecks({ scenario, chapterId, previous, before, after, artifact }) {
  const failed = { author_generation_canon_unchanged: false, actual_append_bytes: false, chapter_identity_preserved: false };
  try {
    const target = b33ProseTarget(scenario);
    if (!target || !nonEmpty(chapterId) || !artifact || artifact.target_chapter_ref !== "chapter:" + chapterId) return failed;
    const old = acceptedChapterBytes(previous, chapterId), pending = acceptedChapterBytes(before, chapterId);
    const actual = acceptedChapterBytes(after, chapterId);
    const body = artifact.payload?.items?.map(item => item.body).join("\n\n");
    const expected = old === "" ? body : old + "\n\n" + body;
    const canon = compareAuthoringCanonSnapshots(previous.authoring_canon, before.authoring_canon);
    const chapters = snapshot => snapshot.chapters.map(row => [row.chapter_id, row.work_id, row.seq, row.title]);
    return {
      author_generation_canon_unchanged: Object.values(canon.checks).every(Boolean),
      actual_append_bytes: old !== null && pending === old && nonEmpty(body) &&
        (target.intent === "continuation" ? nonEmpty(old) : old === "") &&
        (artifact.authoring_intent ?? "none") === target.intent &&
        artifact.payload?.adoption_effect?.mode === "append" && actual === expected,
      chapter_identity_preserved: isDeepStrictEqual(chapters(previous), chapters(before)) &&
        isDeepStrictEqual(chapters(previous), chapters(after)),
    };
  } catch { return failed; }
}

export function adoptionEvidenceChecks({
  unique, artifact, turnResult, identity, terminal, driverEntry, wire, before, after, appRecords = [],
}) {
  const checks = { adoption_receipt_accepted: false, adoption_log_matches_wire: false };
  if (!unique || !identity || terminal?.kind !== "completed") return checks;
  const artifactId = artifact.artifact_id;
  const action = selectPendingAction(turnResult, { artifactId, actionType: "accept" });
  const sent = actionFrame(wire, { topic: identity.topic, since: terminal.record.at, action });
  const ack = actionAck(wire, sent, { actionStatus: "accepted" });
  const receipt = frameBody(actionResult(wire, {
    topic: identity.topic, since: sent.at, action, actionStatus: "accepted",
  }));
  const adopted = frameBody(actionTurnResult(wire, {
    topic: identity.topic, since: sent.at, parentTurnRef: turnResult.turn_id,
  }));
  const actions = wire.filter((record) => record.direction === "sent" &&
    record.frame?.[2] === identity.topic && record.frame?.[3] === "author_action" &&
    record.at >= terminal.record.at && frameBody(record)?.action?.source_turn_ref === turnResult.turn_id);
  const resolved = adopted?.adoption_state?.resolved;
  checks.adoption_receipt_accepted = receipt?.status === "accepted";
  checks.adoption_log_matches_wire = driverEntry.adoption?.artifact_id === artifactId &&
    sameCounts(driverEntry.adoption?.send, frameBody(sent)) &&
    sameCounts(driverEntry.adoption?.ack, frameBody(ack.reply)) &&
    sameCounts(driverEntry.adoption?.receipt, receipt);
  checks.only_selected_author_action = actions.length === 1 && actions[0] === sent;
  checks.receipt_targets_selected = actionResultBindsArtifact(receipt, action) &&
    receipt.artifact_type === artifact.artifact_type && receipt.target_artifact_ref === artifactId &&
    receipt.decision === "ACCEPTED" && receipt.decided_by === "author";
  checks.adoption_delta_only_selected = adopted?.phase === "completed" && adopted.status !== "failed" &&
    committedTurnResultMatchesRows(adopted, after?.scope_rows?.interactions, identity) &&
    Array.isArray(adopted?.adoption_state?.pending) && adopted.adoption_state.pending.length === 0 &&
    Array.isArray(resolved) && resolved.length === 1 && resolved[0].artifact_id === artifactId &&
    resolved[0].artifact_type === artifact.artifact_type && resolved[0].adoption_status === "ACCEPTED" &&
    resolved[0].requires_adoption === false && resolved[0].source_artifact_ref === artifactId &&
    isDeepStrictEqual(resolved[0].payload, artifact.payload) &&
    (artifact.artifact_type !== "prose_fragment" || resolved[0].mutation_ref === receipt.persistence?.mutation_id);
  checks.adoption_checkpoint_order = before?.authoring_canon?.at >= terminal.record.at &&
    before.authoring_canon.at <= driverEntry.adoption?.clicked_at && driverEntry.adoption.clicked_at <= sent.at &&
    after?.authoring_canon?.at >= sent.at;
  Object.assign(checks, persistedAdoptionChecks({
    before, after, identity, turnResult, actionResult: adopted, artifact, receipt, action,
  }));
  if (artifact.artifact_type === "prose_fragment") Object.assign(checks, prosePersistenceChecks({
    before, after, identity, artifact, receipt, sourceTurnId: action.source_turn_ref, since: sent.at, appRecords,
  }));
  return checks;
}

function sameCounts(left, right) {
  return JSON.stringify(left ?? null) === JSON.stringify(right ?? null);
}

export function discussionEvidenceChecks({ before, after, turnResult, judgment, driverEntry }) {
  const canon = compareAuthoringCanonSnapshots(before.authoring_canon, after.authoring_canon);
  return {
    judgment_action_reply: judgment?.action === "reply" && driverEntry.final_kind === "turn_result",
    no_failed_result: turnResult?.status !== "failed" && driverEntry.turn_status !== "failed",
    no_author_supplement: driverEntry.questions === 0,
    no_author_question: turnResult?.author_question == null,
    no_pending_candidate: pendingOf(turnResult).length === 0,
    zero_production_write: canon.checks.no_canon_write,
    memory_reference_updates_accounted: canon.checks.memory_reference_updates_accounted,
    zero_candidate_write: Boolean(before.extra_counts && after.extra_counts) &&
      sameCounts(before.extra_counts, after.extra_counts),
  };
}


function adoptedSummarySource({ config, wire, scenarioScopes, driverLog, snapshots, appRecords }, sourceRef, chapterId) {
  assert(Array.isArray(wire), "B33 adopted summary has no original wire");
  const sources = wire.filter((row) => row.direction === "received" && row.frame?.[3] === "turn_result" &&
    frameBody(row)?.turn_id === sourceRef);
  assert.equal(sources.length, 1, "B33 adopted summary source TurnResult is not unique");
  const source = frameBody(sources[0]);
  const scopes = scenarioScopes.filter((scope) => sources[0].frame[2] === scope.topic &&
    scope.topic === "workspace:" + scope.workspaceId &&
    source.work_id === scope.workId && source.session_id === scope.sessionId &&
    source.agent_run?.run_id === scope.runId && source.agent_run?.parent_turn_ref === scope.turnId &&
    providerTurnMatchesParent(sourceRef, scope.turnId, scope.runId));
  assert.equal(scopes.length, 1, "B33 adopted summary source owner is unknown");
  const identity = scopes[0];
  assert(identity.workId === config.target.work_id && identity.sessionId === config.target.session_id,
    "B33 adopted summary source differs from the frozen work/session");
  const entries = (driverLog.scenarios ?? []).filter(entry => entry.run_id === identity.runId &&
    entry.turn_id === identity.turnId);
  const scenarios = config.scenarios.filter(scenario => b33ProseTarget(scenario) &&
    (entries.length === 1 ? entries[0].id === scenario.id : false));
  assert(scenarios.length === 1 && entries.length === 1, "B33 adopted summary scenario is not unique");
  const id = scenarios[0].id;
  const before = snapshots[id + "-before-adoption"], after = snapshots[id];
  const selection = selectB33PendingArtifact(source, {
    wire, identity, scenario: scenarios[0], start: snapshots.start, before,
  });
  assert(selection.unique && selection.artifact?.artifact_type === "prose_fragment" &&
    isDeepStrictEqual(selection.delivery, source),
    "B33 adopted summary is not the selected prose candidate");
  const checks = adoptionEvidenceChecks({
    ...selection, turnResult: source, identity, driverEntry: entries[0], wire, before, after, appRecords,
  });
  assert(Object.values(checks).every(Boolean),
    "B33 adopted summary adoption evidence failed: " + Object.keys(checks).filter((key) => !checks[key]).join(","));
  const action = selectPendingAction(source, { artifactId: selection.artifact.artifact_id, actionType: "accept" });
  const sent = actionFrame(wire, { topic: identity.topic, since: selection.terminal.record.at, action });
  const receipt = frameBody(actionResult(wire, {
    topic: identity.topic, since: sent.at, action, actionStatus: "accepted",
  }));
  const projection = receipt.persistence?.reading_projection;
  assert(action.source_turn_ref === sourceRef && projection?.chapter_id === chapterId &&
    nonEmpty(projection.source_revision_ref), "B33 adopted summary projection/source mismatch");
  const maintenance = adoptionMaintenanceOutcome(appRecords, {
    workId: identity.workId, chapterId, since: sent.at, until: after.at,
  });
  assert(maintenance, "B33 adopted summary background work has no complete terminal pair");
  return { before, after, since: sent.at, revisionBase: projection.source_revision_ref, maintenance,
    materialScope: "fragment", text: selection.artifact.payload.items.map((item) => item.body).join("\n\n").trim() };
}



// Provider 身份取实际调用日志；服务可用模型目录和生命周期未知不冒充调用事实。
function providerEvidence({
  config, ready, driverLog, providerStarts, llmRecords, providerRuns = [], scenarioScopes = [], runtimeFacts = null,
  appRecords = [], snapshots = {}, providerStream = null, wire = [],
}) {
  const pairs = providerCallPairs(llmRecords, providerRuns, scenarioScopes);  const authors = pairs.filter(({ matched }) => matched);
  const independent = pairs.filter(({ matched }) => !matched);
  const observationRequired = providerStream !== null || Boolean(config.preregistration) || independent.length > 0;
  let observation = null;
  let transport = null;
  if (observationRequired) {
    try {
      observation = observedProviderResponses(config, providerStream, llmRecords);
      transport = { bound: true, ...observation.measured };
    } catch (error) { transport = { bound: false, reason: error.message }; }
  }
  const auxiliary = independent.map(({ record }) => summaryAuxiliaryFact(record, {
    config, appRecords, snapshots, observation, wire, scenarioScopes, driverLog, adoptedSummarySource,
  }));
  const checks = {
    provider_identity_matches: ["splash", "strata"].includes(config.provider) && ready.provider === config.provider &&
      driverLog.provider === config.provider && driverLog.model === config.model && driverLog.endpoint === config.endpoint,
    provider_starts_match: providerStarts.length > 0 && providerStarts.every((record) => record.provider === config.provider),
    provider_requests_match: llmRecords.length > 0 && llmRecords.every((record) => {
      const facts = requestFactsFromRecord(record);
      return facts.ok && facts.format === NATIVE_CHAT_WIRE && record.provider === config.provider &&
        record.request?.body?.model === config.model && nonEmpty(record.provider_call_ref) && nonEmpty(record.provider_run_ref) &&
        record.request.url === `${config.endpoint.replace(/\/+$/u, "")}/chat/completions`;
    }),
    provider_call_identities_unique: ["provider_call_ref", "provider_run_ref"].every((field) =>
      new Set(llmRecords.map((record) => record[field])).size === llmRecords.length),
    provider_observation_bound: !observationRequired || Boolean(observation),
    provider_auxiliary_bound: auxiliary.every((fact) => fact.bound) &&
      new Set(auxiliary.map((fact) => JSON.stringify([fact.work_id, fact.chapter_id, fact.source_ref]))).size === auxiliary.length,
    provider_runs_bound: authors.length > 0 && providerRuns.length === authors.length &&
      authors.every(({ row }) => row && row.provider_id === config.provider && row.model === config.model),
    provider_runs_owned: authors.length > 0 && authors.every(({ owned }) => owned),
    provider_runs_terminal: authors.length > 0 &&
      authors.every(({ row }) => row && ["completed", "failed", "cancelled"].includes(row.status)),
    provider_scenarios_completed: scenarioScopes.length > 0 &&
      new Set(scenarioScopes.map((scope) => scope.runId)).size === scenarioScopes.length &&
      scenarioScopes.every((scope) => authors.some(({ row, owned }) =>
        owned && row.agent_run_id === scope.runId && row.status === "completed" &&
        providerOperation(row) !== "transcript_compaction")),
    execution_budget_matches: sameCounts(config.budget, B33_BUDGET) && sameCounts(driverLog.budget, config.budget),
  };
  if (config.provider === "splash") {
    checks.runtime_facts_match = false;
    try {
      assert.equal(config.runtime?.profile, RUNTIME_PROFILE_ID);
      assertRuntimeFacts(runtimeFacts, RUNTIME_PROFILE_ID);
      assert.equal(config.provider, runtimeFacts.provider.selected);
      assert.equal(config.model, runtimeFacts.provider.model);
      assert.equal(config.endpoint, runtimeFacts.provider.endpoint);
      assert.deepEqual(config.runtime.observed, runtimeFacts);
      checks.runtime_facts_match = true;
    } catch { /* 缺失或冲突保持失败，不以准备时声明替代实际 runtime。 */ }
    const profile = getRuntimeProfile(RUNTIME_PROFILE_ID);
    checks.provider_request_settings_match = checks.provider_runs_bound && checks.provider_runs_owned && checks.provider_auxiliary_bound &&
      pairs.every(({ record, row }) => {
        const compaction = row?.purpose === "other" && providerOperation(row) === "transcript_compaction";
        const tokens = compaction ? 8192 : profile.max_tokens;
        return record.request?.body?.reasoning_effort === profile.reasoning_effort && record.request?.body?.max_tokens === tokens;
      });
  }
  return { checks, auxiliary, transport };
}

export function providerEvidenceChecks(input) {
  return providerEvidence(input).checks;
}

export function verify(dir, sliceIdArg) {
  const config = read(dir, CONFIG_FILE);
  const sliceId = sliceIdArg ?? config.slice_id;
  assert.equal(sliceId, SLICE_ID, `verify slice 参数不一致: ${sliceId}`);
  assert.equal(config.slice_id, SLICE_ID, "prepare 配置 slice 不一致");

  const ready = read(dir, "native-driver-ready.json");
  const driverLog = read(dir, "b33-native-driver-log.json");
  const providerStream = readB33ProviderObservation(dir, config);
  const acceptanceScope = readB33AcceptanceScope(config.preregistration, config.scenarios);
  const registration = JSON.parse(fs.readFileSync(config.preregistration.path, "utf8"));
  const registry = b33WorkScenarios(registration);
  if (registration.work_fixture !== undefined) {
    const data = b33FixtureData(registration), binding = registration.work_fixture;
    assert.equal(workTitleInDb(dir, config.target.work_id), data.work.title, "B33 forward corpus work title mismatch");
    assert.equal(seedField(dir, "work_fixture_sha256"), binding.sha256, "B33 forward seed binding mismatch");
    if (registration.r18_long_fixture !== undefined)
      assert.equal(seedField(dir, "r18_long_fixture_sha256"), registration.r18_long_fixture.sha256,
        "R18 extended seed binding mismatch");
    if (data.r19_control) {
      assert.equal(seedField(dir, "r19_boundary_fixture_sha256"), registration.r19_boundary_fixture.sha256,
        "R19 boundary seed binding mismatch");
      assert(b33ControlBaselineMatches(data.r19_control, dbSnapshot(dir, new Date().toISOString(), true,
        config.target.work_id), config.target.work_id), "R19 control work changed");
    }
  }
  if (config.preregistration.run_wait_policy) assertProgressWaitLedger(dir);

  const common = assertCommonEvidence(dir, {
    sliceId: SLICE_ID,
    minScreenshots: config.scenarios.length + 2,
    minimumWaits: Math.max(8, config.scenarios.length * 3),
    // runner 在「证据核验失败」时会写 failure.json 标记；重跑 verify 时该标记本身不是
    // driver 失败证据，只有其它 reason 的 failure.json 才阻止 PASS。
    allowVerificationFailureMarker: true,
  });
  const wireCommon = assertProviderAndWire(dir, {
    minUserMessages: Math.max(1, config.scenarios.length),
    minTurnResults: Math.max(1, config.scenarios.length),
    minProviderStarts: Math.max(1, config.scenarios.length),
    expectProviders: [config.provider],
  });

  const wire = transport(dir);
  const sentInputs = wire.filter((entry) =>
    entry.direction === "sent" && Array.isArray(entry.frame) && entry.frame[3] === "user_message");
  const checks = {
    no_browser_frames: !fs.existsSync(path.join(dir, "ui-frames.json")),
    ...b33ScopeChecks(config, driverLog, acceptanceScope, registry),
    production_sources_unchanged: checkProductionFingerprint(dir).unchanged,
    author_inputs_match_frozen_matrix: sameCounts(
      sentInputs.map((entry) => entry.frame[4]?.text),
      config.scenarios.map((scenario) => scenario.input),
    ),
    no_unregistered_author_answer: !wire.some((entry) =>
      entry.direction === "sent" && Array.isArray(entry.frame) &&
      (entry.frame[3] === "agent_command" ||
        (entry.frame[3] === "author_action" && entry.frame[4]?.action?.action_type === "author_choice"))),
  };

  // 外部服务由作者持有；只读观察未知不代表已卸载，也不替代上面的调用身份核验。
  const before = read(dir, "model-lifecycle-before.json");
  const after = read(dir, "model-lifecycle-after.json");
  checks.external_service_observation_recorded = [before, after].every((record) =>
    record?.at && record.provider === config.provider && record.model === config.model &&
    record.read_only === true && record.lifecycle_action === "none");
  if (config.provider === "splash") checks.runtime_facts_hash_matches =
    shaFile(path.join(dir, "runtime-facts.json")) === config.runtime?.facts_sha256;

  const snapshots = Object.fromEntries(
    ["start", ...config.scenarios.flatMap((scenario) =>
      scenario.adopt ? [scenario.id + "-before-adoption", scenario.id] : [scenario.id]), "final"].map((checkpoint) => [
      checkpoint,
      read(dir, `b33-${checkpoint}.json`),
    ]),
  );

  if (registration.work_fixture !== undefined) {
    checks.forward_corpus_prestate_matches = b33ForwardStateMatches(
      b33FixtureData(registration), snapshots.start, config.target.work_id);
  }

  checks.ledger_rows_captured = Object.values(snapshots).every((snapshot) => {
    try { ledgerSnapshotRows(snapshot); return true; }
    catch { return false; }
  });
  const measured = { scenarios: {}, model: config.model, endpoint: config.endpoint,
    request_settings: requestSettingsFacts(wireCommon.llmRecords) };
  const scenarioScopes = [];
  let previousCheckpoint = "start";

  for (const scenario of config.scenarios) {
    const scenarioChecks = {};
    const driverEntry = (driverLog.scenarios ?? []).find((entry) => entry.id === scenario.id);
    assert(driverEntry, `驱动日志缺少场景: ${scenario.id}`);
    const messages = sentUserMessages(wire, scenario.input);
    scenarioChecks.user_message_exact_once = messages.length === 1;

    const finalKind = String(driverEntry.final_kind ?? "");
    let turnResult = null;
    let turnId = null;
    let identity = null;
    let terminal = null;
    let judgment = null;
    let silentExecute = false;
    let selection = null;
    let nativeExecution = null;
    scenarioChecks.author_ack_accepted = false;
    scenarioChecks.user_message_scope_matches = false;
    if (messages.length === 1) {
      const message = messages[0];
      const body = frameBody(message);
      const request = requestIdentity(message);
      const replies = requestReplies(wire, request, message.at);
      const ack = frameBody(replies[0]);
      turnId = body?.turn_id;
      scenarioChecks.author_ack_accepted = replies.length === 1 &&
        ack?.status === "ok" && ack.response?.turn_id === turnId &&
        typeof ack.response?.run_id === "string" && ack.response.run_id !== "";
      scenarioChecks.user_message_scope_matches = body?.work_id === config.target.work_id &&
        typeof body?.session_id === "string" && body.session_id !== "" &&
        (!config.target.session_id || body.session_id === config.target.session_id);
      if (scenarioChecks.author_ack_accepted && scenarioChecks.user_message_scope_matches) {
        identity = {
          topic: request.topic, turnId, runId: ack.response.run_id,
          workspaceId: request.topic.startsWith("workspace:") ? request.topic.slice("workspace:".length) : null,
          workId: body.work_id, sessionId: body.session_id, since: message.at,
        };
        if (nonEmpty(identity.workspaceId)) scenarioScopes.push(identity);
        terminal = wireTerminal(wire, {
          ...identity, resultPosition: "last", requireWireTerminal: true,
        });
        if (terminal?.kind === "completed") turnResult = terminal.body;
        const judgmentEvents = broadcastFrames(wire, {
          topic: identity.topic, at: identity.since, runRef: identity.runId, event: "agent_event",
        }).filter((entry) => frameBody(entry)?.event_type === "judgment_decided");
        if (scenario.expect_action === "execute" && turnResult) {
          const history = readBatchAuthoringHistory(dir, { wire, messageText: scenario.input, workId: config.target.work_id });
          const calls = bindNativeCalls(dir, history.transcript.run, history, wireCommon.llmRecords);
          const events = withDb(dir, db => all(db,
            "SELECT run_id, visibility, payload FROM agent_events WHERE run_id = ? AND event_type = 'judgment_decided'",
            [identity.runId])).map(row => ({ ...row, payload: JSON.parse(row.payload) }));
          const broadcasts = judgmentEvents.map(entry => frameBody(entry).payload);
          scenarioChecks.native_judgment_calls_bound = Object.values(calls.checks).every(value => value === true);
          if (b33ProseTarget(scenario)) {
            selection = selectB33PendingArtifact(turnResult, {
              wire, identity, scenario, start: snapshots.start, before: snapshots[scenario.id + "-before-adoption"],
            });
            if (scenarioChecks.native_judgment_calls_bound) {
              nativeExecution = readB33NativeProseExecution(dir, {
                wire, identity, selection, history, records: calls.records, scenario,
              });
            }
          } else {
            judgment = scopeJudgmentEvidence({ events, broadcasts, history, records: calls.records, result: turnResult });
            silentExecute = scenarioChecks.native_judgment_calls_bound && judgment?.action === "execute" &&
              broadcasts.length === 0 && events.length === 1 && events[0].visibility === "developer";
          }
        } else {
          judgment = frameBody(judgmentEvents.at(-1))?.payload ?? null;
        }
      }
    }
    scenarioChecks.run_completed = terminal?.kind === "completed";
    scenarioChecks.turn_result_present = finalKind === "turn_result" && Boolean(turnResult);
    scenarioChecks.turn_id_matches_driver = Boolean(turnId && driverEntry.turn_id === turnId);
    scenarioChecks.run_id_matches_driver = Boolean(identity && driverEntry.run_id === identity.runId);
    scenarioChecks.assistant_output_obligation_met = nonEmpty(turnResult?.assistant_message?.text) ||
      (scenario.expect_action === "execute" && silentExecute);
    scenarioChecks.no_failed_or_question_result = Boolean(turnResult) &&
      turnResult.status !== "failed" && turnResult.author_question == null;
    if (b33ProseTarget(scenario)) scenarioChecks.native_execution_evidence_present = Boolean(nativeExecution);
    else scenarioChecks.judgment_event_present = Boolean(judgment);
    measured.scenarios[scenario.id] = {
      ...(measured.scenarios[scenario.id] ?? {}),
      final_kind: finalKind,
      pauses: (driverEntry.questions ?? 0),
      run_id: driverEntry.run_id ?? null,
      judgment_events: driverEntry.judgment_events ?? [],
    };

    if (scenario.expect_action === "reply") {
      Object.assign(scenarioChecks, discussionEvidenceChecks({
        before: snapshots[previousCheckpoint],
        after: snapshots[scenario.id],
        turnResult,
        judgment,
        driverEntry,
      }));
    } else if (scenario.expect_action === "execute") {
      const execution = b33ProseTarget(scenario) ? nativeExecution : judgment;
      const action = String(execution?.action ?? "");
      const capability = String(execution?.capability ?? "");
      if (b33ProseTarget(scenario)) {
        scenarioChecks.native_execution_action_expected = action === "execute";
        scenarioChecks.native_execution_capability_expected = capability === scenario.expect_capability;
      } else {
        scenarioChecks.judgment_execute = action === "execute";
        scenarioChecks.judgment_capability_expected = capability === scenario.expect_capability;
      }
      const beforeAdoption = snapshots[scenario.id + "-before-adoption"];
      selection ??= selectB33PendingArtifact(turnResult, {
        wire, identity, scenario, start: snapshots.start, before: beforeAdoption,
      });
      const pending = selection.pending ?? [];
      scenarioChecks.pending_target_unique = selection.unique;
      scenarioChecks.generation_memory_reference_updates_accounted = compareAuthoringCanonSnapshots(
        snapshots[previousCheckpoint].authoring_canon, beforeAdoption.authoring_canon,
      ).checks.memory_reference_updates_accounted;
      Object.assign(scenarioChecks, adoptionEvidenceChecks({
        ...selection, turnResult: selection.delivery, identity, driverEntry, wire, appRecords: wireCommon.appRecords,
        before: beforeAdoption, after: snapshots[scenario.id],
      }));
      const afterSnap = snapshots[scenario.id];
      if (scenario.id === "S5") {
        scenarioChecks.chapters_seq_dense = isDense(afterSnap?.chapters ?? []);
        const startChapters = snapshots.start?.chapters ?? [];
        scenarioChecks.chapter_titles_unchanged = sameCounts(
          startChapters.map((row) => [row.chapter_id, row.title]).sort(),
          (afterSnap?.chapters ?? []).map((row) => [row.chapter_id, row.title]).sort(),
        );
        scenarioChecks.chapter_content_unchanged = sameCounts(
          snapshots.start?.chapter_content_sha,
          afterSnap?.chapter_content_sha,
        );
        scenarioChecks.characters_unchanged = sameCounts(snapshots.start?.characters, afterSnap?.characters);
      }
      if (b33ProseTarget(scenario)) {
        const target = b33ProseTarget(scenario);
        const chapter = (snapshots.start?.chapters ?? []).find(row => row.seq === target.seq);
        const chapterId = chapter?.chapter_id ?? null;
        const previous = snapshots[previousCheckpoint];
        const startSha = chapterId ? previous?.chapter_content_sha?.[chapterId] : null;
        const afterSha = chapterId ? afterSnap?.chapter_content_sha?.[chapterId] : null;
        scenarioChecks[scenario.id === "S4" ? "chapter7_content_nonempty" : "target_chapter_content_changed"] =
          Boolean(chapterId && afterSha && afterSha !== startSha);
        const startContent = { ...(previous?.chapter_content_sha ?? {}) };
        const afterContent = { ...(afterSnap?.chapter_content_sha ?? {}) };
        if (chapterId) { delete startContent[chapterId]; delete afterContent[chapterId]; }
        scenarioChecks.other_chapters_unchanged = sameCounts(startContent, afterContent);
        if (scenario.id !== "S4") {
          Object.assign(scenarioChecks, proseContinuityChecks({
            scenario, chapterId, previous, before: beforeAdoption, after: afterSnap,
            artifact: selection.artifact,
          }));
        }
      }
      measured.scenarios[scenario.id] = {
        kind: scenario.kind,
        ...(b33ProseTarget(scenario)
          ? { native_execution: nativeExecution }
          : { judgment_action: action, judgment_capability: capability }),
        silent_execute_evidenced: silentExecute,
        pending_count: pending.length,
        pending_kinds: pending.map((entry) => entry?.artifact_type ?? entry?.payload?.object_kind ?? null),
        selected_artifact_id: selection.artifact?.artifact_id ?? null,
        selection_reason: selection.reason ?? null,
        adoption: driverEntry.adoption ?? null,
      };
    }

    const failures = Object.keys(scenarioChecks).filter((key) => !scenarioChecks[key]);
    Object.assign(checks, Object.fromEntries(Object.entries(scenarioChecks).map(([key, value]) => [`${scenario.id}.${key}`, value])));
    measured.scenarios[scenario.id] = {
      ...(measured.scenarios[scenario.id] ?? {}),
      checks_failed: failures,
      turn_id: turnId,
      questions: driverEntry.questions ?? 0,
      assistant_text_head: String(turnResult?.assistant_message?.text ?? driverEntry.assistant_text ?? "").slice(0, 200),
    };
    previousCheckpoint = scenario.id;
  }

  const providerRuns = scenarioScopes.flatMap((scope) => readProviderRuns(dir, {
    run_id: scope.runId, workspace_id: scope.workspaceId, work_id: scope.workId,
    session_id: scope.sessionId, parent_turn_ref: scope.turnId,
  }));
  const provider = providerEvidence({
    config, ready, driverLog, ...wireCommon, providerRuns, scenarioScopes, snapshots, providerStream,
    runtimeFacts: config.provider === "splash" ? read(dir, "runtime-facts.json") : null,
  });
  Object.assign(checks, provider.checks);
  measured.auxiliary_executions = provider.auxiliary;
  measured.provider_transport = provider.transport;
  measured.provider_executions = providerRuns.map((row) => ({
    provider_run_ref: row.id, provider_call_ref: row.provider_call_ref, run_id: row.agent_run_id,
    provider: row.provider_id, model: row.model, status: row.status, operation: providerOperation(row),
  }));

  // 模型行为证据边界：必须至少有一次真实 provider 调用记录（llm-calls 已由 common 断言）。
  checks.real_provider_calls_present = wireCommon.llmRecords.length >= config.scenarios.length;
  const failurePath = path.join(dir, "failure.json");
  checks.evidence_boundary_no_failure_json =
    !fs.existsSync(failurePath) ||
    JSON.parse(fs.readFileSync(failurePath, "utf8"))?.reason ===
      "native_evidence_verification_failed";

  const failed = Object.keys(checks).filter((key) => !checks[key]);
  rewrite(dir, "b33-native-checks.json", {
    slice_id: SLICE_ID,
    at: new Date().toISOString(),
    checks,
    failed,
    assertions: Object.keys(checks).filter((key) => checks[key]),
    ...(acceptanceScope ? { acceptance_scope: acceptanceScope, full_matrix_established: false,
      model_semantics: "pending_independent_review" } : {}),
    measured,
    wait_ledger: common.ledger,
  });

  writeNativeSummary(dir, {
    sliceId: SLICE_ID,
    checks,
    measured,
    provider: config.provider,
    ...(acceptanceScope ? { scope: "scoped" } : {}),
    boundary:
      "真实 macOS Tauri 窗口（嵌入真实前端 + 真实 Phoenix 后端）+ AX/CGEvent 外部驱动 + " +
      `真实 provider ${config.provider}（model=${config.model}，外部服务只读观察）+ 原生 WS/应用 HTTP 传输代理 + ` +
      "隔离 test DB 完整内容快照；S1/S2/S3/S6 为讨论或条件性 no-op，固定输入不由驱动追加答案。",
    extra: {
      scenario_order: config.scenarios.map((scenario) => scenario.id),
      full_matrix: config.full_matrix,
      ...(acceptanceScope ? { acceptance_scope: acceptanceScope, full_matrix_established: false,
        model_semantics: "pending_independent_review",
        limitations: ["scoped evidence only; original B33 full matrix and independent model semantics not signed"] } : {}),
      model: config.model,
      endpoint: config.endpoint,
      work_id: config.target.work_id,
      work_title: config.target.work_title,
      run_ref: ready.run_ref,
      ready_at: ready.ready_at,
      model_lifecycle: { before, after, ownership: "external", loaded_state: "not_inferred" },
      wait_ledger: common.ledger,
      screenshots: common.ui.screenshots,
    },
  });

  assertAllChecks(checks, `B33 CP3 ${SLICE_ID}`);
  console.log(
    `B33 CP3 原生场景通过: ${SLICE_ID} checks ${Object.keys(checks).length - failed.length}/${Object.keys(checks).length} ` +
      `scenarios=${config.scenarios.map((scenario) => scenario.id).join(",")} waits=${common.ledger.waits}`,
  );
  return { checks, measured };
}

function nonEmpty(value) {
  return typeof value === "string" && value.trim() !== "";
}

function isDense(chapters) {
  const seqs = chapters.map((row) => row.seq).sort((left, right) => left - right);
  return seqs.every((seq, index) => seq === index + 1);
}

export async function main([mode, artifact]) {
  const dir = path.resolve(artifact ?? "");
  if (!dir) {
    throw new Error(
      "usage: node scripts/native_b33_evidence.mjs <prepare|capture|verify> <dir> [checkpoint|slice-id]",
    );
  }
  if (mode === "prepare") return prepare(dir);
  if (mode === "capture") return capture(dir, process.argv[4]);
  if (mode === "verify") return verify(dir, process.argv[4]);
  throw new Error(`未知模式: ${mode}`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  main(process.argv.slice(2)).catch((error) => {
    console.error(error);
    process.exitCode = 1;
  });
}
