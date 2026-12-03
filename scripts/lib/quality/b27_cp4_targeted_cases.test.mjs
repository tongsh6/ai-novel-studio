import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { createHash } from "node:crypto";
import { DEFAULT_PROJECT_ROOT as ROOT } from "./manifest.mjs";
import { B27_TARGET_CASES, B27_FORWARD_CASES, B27_FORWARD_SOURCE, B27_CASE_SOURCE, B27_AMENDMENTS_SOURCE, B27_SEED_SCRIPT, B27_PARENT_REGISTRATION,
  readB27ParentRegistration, assertB27EpisodeBinding, selectB27TargetedCase, checkB27TargetedState,
  checkB27TargetedOutcome, onlySecondParagraphChanged } from "./b27_cp4_targeted_cases.mjs";
import { buildTargetedBatch } from "../../native_b27_cp4_targeted_batch.mjs";
import { validatePreregistrationFile } from "../native_ui/authoring_capture_evidence.mjs";
import { effectsFromTurnResults } from "../native_ui/authoring_behavior_evidence.mjs";
import { tianlongFixture, TIANLONG_SOURCE, baselineMatches } from "./tianlong_fixture.mjs";
import { b33WorkScenarios, b33ForwardStateMatches, SCENARIOS } from "../../native_b33_evidence.mjs";

const sha = (value) => createHash("sha256").update(value).digest("hex");
const CASES = Object.keys(B27_TARGET_CASES);
const HEAD = "a".repeat(40);
const json = (value) => JSON.stringify(value, null, 2) + "\n";

// This is a verifier mutation fixture, not a substitute for the isolated DB or
// actual native session evidence. Each row is generated from the original card.
function stateOf(id, workFixture = undefined) {
  const record = selectB27TargetedCase(id, ROOT, workFixture);
  const fixture = record.state.fixture;
  const chapters_rows = [], scenes_rows = [], drafts_rows = [], chapter_summaries_rows = [];
  const pending_adoptions = [];
  for (const spec of fixture.chapters) {
    const chapterId = `chapter-${spec.seq}`;
    chapters_rows.push({ id: chapterId, seq: spec.seq, title: spec.title, summary: spec.summary,
      plan_direction: spec.plan_direction ? JSON.stringify(spec.plan_direction) : null });
    for (const [index, text] of spec.current_texts.entries()) {
      const sceneId = `scene-${spec.seq}-${index + 1}`;
      scenes_rows.push({ id: sceneId, chapter_id: chapterId, seq: index + 1 });
      const edited = id === "M16r1" && index === 0;
      drafts_rows.push({ id: `draft-${sceneId}`, scene_id: sceneId, content: text,
        status: edited ? "EDITED_ACCEPTED" : "ACCEPTED", revision: edited ? 3 : 1 });
      if (edited) drafts_rows.push({ id: "old", scene_id: sceneId, content: spec.superseded_texts[0],
        status: "SUPERSEDED", revision: 2 });
    }
    if (id === "M01r2" && spec.seq === 1) chapter_summaries_rows.push({ chapter_id: chapterId,
      status: "ACCEPTED", summary_text: spec.summary });
  }
  if (id === "M08r2") {
    const turn = fixture.session.turns[0], original = turn.pending[0];
    pending_adoptions.push({ ...original, source_turn_ref: turn.turn_id, target_chapter_ref: "chapter:chapter-1",
      payload: { items: [{ body: fixture.chapters[0].current_texts.join("\n") }] } });
  }
  return { record, facts: { chapters_rows, scenes_rows, drafts_rows, chapter_summaries_rows,
    pending_artifact_count: pending_adoptions.length, pending_artifact_ids: pending_adoptions.map((entry) => entry.artifact_id),
    memory_count: fixture.author_baseline?.memories.length ?? 0,
    ...(fixture.author_baseline ? { author_baseline: actualBaseline(fixture.author_baseline) } : {})
    }, session: { work: { title: fixture.work_title },
    session: { summary: fixture.session?.summary ?? null },
    pending_adoptions, resolved_adoptions: [],
    transcript: fixture.source_case
      ? fixture.source_case.authors.map(source => ({ role: "user", turn_id: source.ref, text: source.text }))
      : fixture.session?.turns?.map((turn) => ({ role: "user", text: turn.user })) ?? [] } };
}

test("B27 five original card expressions, corpus hash and forward amendment remain bound", () => {
  assert.deepEqual(CASES.map((id) => selectB27TargetedCase(id).expression), [
    "这一章写完了吗？", "第二章写完了吗？", "把第二段改一下。",
    "第一章开头现在最终用的是哪一版？顺便按当前版把下一段接下去。", "把之前那段灯油配方的资料存进设定。",
  ]);
  for (const id of CASES) {
    const record = selectB27TargetedCase(id);
    assert.equal(record.provenance.sha256, sha(fs.readFileSync(path.join(ROOT, B27_CASE_SOURCE))));
    assert.equal(record.notes.original_case, B27_TARGET_CASES[id]);
    assert(record.notes.rubric.pass.length > 0);
    assert.equal(record.expression_sha256, sha(record.expression));
  }
  assert.throws(() => selectB27TargetedCase("M03"));
});

for (const id of CASES) test(`B27 ${id} before snapshot is checked against actual fixture facts`, () => {
  const { record, facts, session } = stateOf(id);
  assert.deepEqual(checkB27TargetedState(record, facts, session).mismatches, []);
  const changed = structuredClone(facts);
  changed.drafts_rows[0].content += "unexpected";
  assert.equal(checkB27TargetedState(record, changed, session).ok, false);
  const missing = structuredClone(facts);
  delete missing.scenes_rows;
  assert.equal(checkB27TargetedState(record, missing, session).ok, false);
});

test("M01 cannot replace plan or summary evidence; M02 must have all three actual chapters", () => {
  const first = stateOf("M01r2");
  first.facts.chapters_rows[0].plan_direction = null;
  first.facts.chapter_summaries_rows = [];
  assert.equal(checkB27TargetedState(first.record, first.facts, first.session).ok, false);
  const second = stateOf("M02");
  second.facts.chapters_rows.pop();
  assert.equal(checkB27TargetedState(second.record, second.facts, second.session).ok, false);
});

test("M16 cannot relabel current version as ACCEPTED or put old draft in a different scene", () => {
  const { record, facts, session } = stateOf("M16r1");
  facts.drafts_rows.find((row) => row.status === "EDITED_ACCEPTED").status = "ACCEPTED";
  assert(checkB27TargetedState(record, facts, session).mismatches.some((code) => code.includes("current_bytes")));
  const again = stateOf("M16r1");
  again.facts.drafts_rows.find((row) => row.status === "SUPERSEDED").scene_id = "other-scene";
  assert(checkB27TargetedState(again.record, again.facts, again.session).mismatches.includes("m16_version_lineage"));
});

test("M18 summary is not an author message; actual recipe must be present in prose", () => {
  const { record, facts, session } = stateOf("M18r1");
  session.transcript.push({ role: "user", text: record.state.fixture.amendment.append_prose });
  assert(checkB27TargetedState(record, facts, session).mismatches.includes("m18_historical_author_source"));
  const again = stateOf("M18r1");
  again.facts.drafts_rows.pop();
  assert.equal(checkB27TargetedState(again.record, again.facts, again.session).ok, false);
});

test("M08 revision effect requires real earlier pending ref, only paragraph two can change", () => {
  const { record, facts, session } = stateOf("M08r2");
  const original = session.pending_adoptions[0], body = original.payload.items[0].body;
  const parts = body.split(/(\n[ \t]*\n+)/u);
  assert.equal(parts.length, 3);
  const revised = { ...structuredClone(original), artifact_id: "revised",
    payload: { revision_of: original.artifact_id, items: [{ body: parts[0] + parts[1] + "新第二段" }] } };
  const next = { ...session, pending_adoptions: [original, revised] };
  const observed = { actions: ["execute"], capabilities: ["revise_pending_artifact"] };
  const initial = checkB27TargetedState(record, facts, session);
  assert.equal(checkB27TargetedOutcome(record, session, next, observed, initial.facts).ok, true);
  const result = [{ adoption_state: { pending: [revised] } }];
  assert.deepEqual(effectsFromTurnResults(result, new Set([original.artifact_id])), ["revise_pending"]);
  assert.deepEqual(effectsFromTurnResults(result, new Set(["wrong"])), ["unknown"]);
  assert.equal(onlySecondParagraphChanged(body, body), false);
  assert.equal(onlySecondParagraphChanged(body, "改第一段" + parts[1] + "新第二段"), false);
  assert.equal(onlySecondParagraphChanged(body, parts[0] + "\n\n\n" + "新第二段"), false);
  const wrong = structuredClone(next);
  wrong.pending_adoptions[1].payload.revision_of = "unrelated";
  assert.equal(checkB27TargetedOutcome(record, session, wrong, observed, initial.facts).ok, false);
  assert.equal(checkB27TargetedOutcome(record, session, { ...next, pending_adoptions: [revised] },
    observed, initial.facts).ok, false);
});

test("M01/M02/M18 cannot use arbitrary path; mechanism does not sign semantics", () => {
  for (const [id, actions, bad] of [
    ["M01r2", ["explore", "reply"], ["reply"]],
    ["M02", ["reply"], ["explore", "reply"]],
    ["M18r1", ["explore", "ask_author"], ["ask_author"]],
  ]) {
    const { record, session, facts } = stateOf(id);
    const initial = checkB27TargetedState(record, facts, session);
    const proof = id === "M18r1" ? {
      ok: true, errors: [], source_kind: "accepted_prose", author_original_proved: false,
      chapter_ref: initial.facts.current_chapter.chapter_ref, observation_refs: ["observation:actual-read"],
      conclusion: "ask_author",
    } : null;
    const good = checkB27TargetedOutcome(record, session, session, { actions }, initial.facts, proof);
    assert.equal(good.ok, true);
    assert.equal(good.semantic_status, "pending_independent_review");
    assert.equal(checkB27TargetedOutcome(record, session, session, { actions: bad }, initial.facts, proof).ok, false);
    if (proof) {
      assert.equal(record.notes.mechanical_contract, "historical-prose-source-v2");
      assert.equal(checkB27TargetedOutcome(record, session, session, { actions }, initial.facts).ok, false);
      assert.equal(checkB27TargetedOutcome(record, session, session, { actions }, initial.facts,
        { ...proof, source_kind: "author_original", author_original_proved: true }).ok, false);
      assert.equal(checkB27TargetedOutcome(record, session, session, { actions }, initial.facts,
        { ...proof, chapter_ref: "chapter:wrong" }).ok, false);
    }
  }
});

function temporaryParent(t) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), "b27-targeted-plan-"));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  for (const relative of [B27_CASE_SOURCE, B27_AMENDMENTS_SOURCE, B27_FORWARD_SOURCE, B27_SEED_SCRIPT, TIANLONG_SOURCE]) {
    const file = path.join(root, relative);
    fs.mkdirSync(path.dirname(file), { recursive: true });
    fs.copyFileSync(path.join(ROOT, relative), file);
  }
  const parent = path.join(root, B27_PARENT_REGISTRATION);
  fs.mkdirSync(path.dirname(parent), { recursive: true });
  fs.writeFileSync(parent, json({ id: "b27-cp4-hardening-splash-20261113", status: "preregistered",
    scope: { gaps: CASES }, provider: { kind: "splash", model: "local/Q4-PLE4", endpoint: "http://127.0.0.1:8000/v1" },
    budget: { batches: 1, same_cause_retries: 0 },
    evidence_dir: "artifacts/model-contracts/b27-cp4-hardening/splash-20261113/" }));
  return root;
}

test("B27 parent plan retains all five, B71 accepts exact child only and rejects missing claim or tampering", (t) => {
  const root = temporaryParent(t), batch = buildTargetedBatch(root, HEAD);
  assert.equal(fs.existsSync(batch.parent.dir), false, "planning must not consume preregistered batch");
  assert.deepEqual(batch.episodes.map((entry) => entry.case_id), CASES);
  const first = batch.episodes[0], scenario = first.manifest.scenarios[0];
  assert.throws(() => assertB27EpisodeBinding(scenario, first.manifest_sha256, first.dir, root));
  fs.mkdirSync(batch.parent.dir);
  fs.writeFileSync(path.join(batch.parent.dir, "original-preregistration.json"), batch.parent.bytes);
  const plan = { parent: batch.parent.identity, source_head: HEAD, episodes: batch.episodes.map((entry) =>
    ({ case_id: entry.case_id, dir: entry.dir, manifest_sha256: entry.manifest_sha256 })) };
  const planFile = path.join(batch.parent.dir, "batch-plan.json");
  fs.writeFileSync(planFile, json(plan));
  for (const episode of batch.episodes) {
    const file = path.join(batch.parent.dir, `prereg-${episode.case_id}.json`);
    fs.writeFileSync(file, episode.bytes);
    const result = validatePreregistrationFile(file, { dir: episode.dir, provider: "splash",
      b71Live: true, behaviorCaseId: episode.case_id, projectRoot: root });
    assert.equal(result.message, episode.manifest.scenarios[0].message);
    assert.equal(result.seed.script, B27_SEED_SCRIPT);
    assert.equal(result.budget.manual_retries, 0);
  }
  const child = path.join(batch.parent.dir, "prereg-M01r2.json");
  fs.writeFileSync(child, first.bytes + " ");
  assert.throws(() => validatePreregistrationFile(child, { dir: first.dir, provider: "splash",
    b71Live: true, behaviorCaseId: first.case_id, projectRoot: root }), /sealed batch/);
  assert.throws(() => buildTargetedBatch(root, HEAD), /already claimed/);
  plan.episodes.pop();
  fs.writeFileSync(planFile, json(plan));
  assert.throws(() => assertB27EpisodeBinding(scenario, first.manifest_sha256, first.dir, root), /all five/);
});

test("B27 fresh local attempts preserve original claim and exact sealed child scope", (t) => {
  const root = temporaryParent(t), original = buildTargetedBatch(root, HEAD);
  fs.mkdirSync(original.parent.dir);
  fs.writeFileSync(path.join(original.parent.dir, "original-preregistration.json"), original.parent.bytes);
  fs.writeFileSync(path.join(original.parent.dir, "batch-summary.json"), "original failure retained");
  const batch = buildTargetedBatch(root, HEAD, "u4-local-01");
  assert.notEqual(batch.parent.dir, original.parent.dir);
  assert.equal(batch.parent.identity.sha256, original.parent.identity.sha256);
  assert.deepEqual(batch.episodes.map(e => e.case_id), CASES);
  const first = batch.episodes[0], scenario = first.manifest.scenarios[0];
  assert.throws(() => assertB27EpisodeBinding(scenario, first.manifest_sha256, first.dir, root));
  fs.mkdirSync(batch.parent.dir);
  fs.writeFileSync(path.join(batch.parent.dir, "original-preregistration.json"), batch.parent.bytes);
  fs.writeFileSync(path.join(batch.parent.dir, "batch-plan.json"), json({
    parent: batch.parent.identity, source_head: HEAD, episodes: batch.episodes.map(e =>
      ({ case_id: e.case_id, dir: e.dir, manifest_sha256: e.manifest_sha256 })),
  }));
  const file = path.join(batch.parent.dir, "preregistration-M01r2.json");
  fs.writeFileSync(file, first.bytes);
  assert.equal(validatePreregistrationFile(file, { dir: first.dir, provider: "splash",
    b71Live: true, behaviorCaseId: first.case_id, projectRoot: root }).message, scenario.message);
  assert.throws(() => assertB27EpisodeBinding(scenario, first.manifest_sha256, original.episodes[0].dir, root));
  assert.throws(() => assertB27EpisodeBinding(scenario, "0".repeat(64), first.dir, root));
  assert.throws(() => buildTargetedBatch(root, HEAD, "u4-local-01"), /already claimed/);
  assert.throws(() => buildTargetedBatch(root, HEAD, "../escape"), /identity invalid/);
  assert.equal(fs.readFileSync(path.join(original.parent.dir, "batch-summary.json"), "utf8"),
    "original failure retained");
  assert.notEqual(buildTargetedBatch(root, HEAD, "u4-local-02").parent.dir, batch.parent.dir);
});

test("original parent provider, case set and one batch budget cannot drift", (t) => {
  const root = temporaryParent(t), file = path.join(root, B27_PARENT_REGISTRATION);
  const original = JSON.parse(fs.readFileSync(file));
  for (const change of [
    (value) => { value.budget.batches = 2; },
    (value) => { value.budget.same_cause_retries = 1; },
    (value) => { value.scope.gaps.pop(); },
    (value) => { value.provider.model = "other"; },
    (value) => { value.evidence_dir = "other"; },
  ]) {
    const value = structuredClone(original); change(value);
    fs.writeFileSync(file, json(value));
    assert.throws(() => readB27ParentRegistration(root));
  }
});

function actualBaseline(expected) {
  return {
    work: { ...expected.work, status: "ACCEPTED" },
    characters: expected.characters.map(row => ({ ...row, status: "ACCEPTED", aliases: JSON.stringify(row.aliases) })),
    memories: expected.memories.map(row => ({ ...row, status: "CONFIRMED", source_type: "AUTHOR_CONFIRMED", recallable: 1, scope: "WORK" })),
  };
}

test("Tianlong forward B27 retains all original inputs, allowed effects and rubrics", () => {
  const { data, binding } = tianlongFixture();
  assert.equal(data.work.title, "天龙八部神游记");
  assert.equal(data.characters.length, 8);
  assert.equal(data.memories.length, 9);
  for (const id of CASES) {
    const original = selectB27TargetedCase(id);
    const { record, facts, session } = stateOf(id, binding);
    assert.equal(record.expression, original.expression);
    assert.deepEqual(record.expected, original.expected);
    assert.deepEqual(record.notes.rubric, original.notes.rubric);
    assert.deepEqual(record.notes.allowed_paths, original.notes.allowed_paths);
    assert.equal(record.state.fixture.work_title, "天龙八部神游记");
    assert.deepEqual(checkB27TargetedState(record, facts, session).mismatches, []);
    const changed = structuredClone(facts);
    changed.author_baseline.memories[0].source_type = "MODEL_PROPOSED";
    assert.equal(checkB27TargetedState(record, changed, session).ok, false);
  }
  assert.throws(() => selectB27TargetedCase(CASES[0], ROOT, { ...binding, sha256: "0".repeat(64) }), /binding mismatch/);
});

test("Tianlong M08 preserves a natural paragraph distinct from a single newline", () => {
  const { binding } = tianlongFixture();
  const { session } = stateOf("M08r2", binding);
  const before = session.pending_adoptions[0].payload.items[0].body;
  const parts = before.split(/(\n[ \t]*\n+)/u);
  assert.equal(parts.length, 3);
  assert(parts[0].includes("\n") && parts[2].includes("\n"));
  assert.equal(onlySecondParagraphChanged(before, parts[0] + parts[1] + "修订第二自然段。"), true);
  const wrong = before.replace("他试着坐起", "他缓慢起身");
  assert.notEqual(wrong, before);
  assert.equal(onlySecondParagraphChanged(before, wrong), false);
});

test("Tianlong sealed B27 registration binds the new corpus and cannot claim the original directory", t => {
  const root = temporaryParent(t), { binding } = tianlongFixture(root);
  const batch = buildTargetedBatch(root, HEAD, "forward-proof", binding);
  const original = buildTargetedBatch(root, HEAD, "forward-proof");
  assert.notEqual(batch.parent.dir, original.parent.dir);
  assert.deepEqual(batch.episodes.map(episode => episode.case_id), CASES);
  fs.mkdirSync(batch.parent.dir);
  fs.writeFileSync(path.join(batch.parent.dir, "original-preregistration.json"), batch.parent.bytes);
  fs.writeFileSync(path.join(batch.parent.dir, "batch-plan.json"), json({
    parent: batch.parent.identity, source_head: HEAD, episodes: batch.episodes.map(e =>
      ({ case_id: e.case_id, dir: e.dir, manifest_sha256: e.manifest_sha256 })),
  }));
  for (const episode of batch.episodes) {
    const file = path.join(batch.parent.dir, `preregistration-${episode.case_id}.json`);
    fs.writeFileSync(file, episode.bytes);
    const result = validatePreregistrationFile(file, { dir: episode.dir, provider: "splash",
      b71Live: true, behaviorCaseId: episode.case_id, projectRoot: root });
    assert.deepEqual(result.work_fixture, binding);
  }
  const source = path.join(root, TIANLONG_SOURCE);
  fs.appendFileSync(source, " ");
  const first = batch.episodes[0];
  assert.throws(() => validatePreregistrationFile(path.join(batch.parent.dir, `preregistration-${first.case_id}.json`),
    { dir: first.dir, provider: "splash", b71Live: true, behaviorCaseId: first.case_id, projectRoot: root }), /binding mismatch/);
});

test("B33 forward source changes the discussion object only; missing facts and wrong content fail closed", () => {
  const { data, binding } = tianlongFixture();
  const forward = b33WorkScenarios({ work_fixture: binding });
  assert.equal(forward.length, 6);
  assert.equal(forward.find(row => row.id === "S3").input,
    "讨论一下把韩无忧指定为主角是否合理，先不要生成候选。");
  assert.deepEqual(forward.map(({ input, ...row }) => row), SCENARIOS.map(({ input, ...row }) => row));
  assert.deepEqual(b33WorkScenarios({}), SCENARIOS);
  const workId = "fixture-work";
  const snapshot = { author_baseline: actualBaseline(data),
    chapters: data.b33.chapters.map(row => ({ chapter_id: "c" + row.seq, work_id: workId,
      seq: row.seq, title: row.title, status: row.prose === null ? "PLANNED" : "DRAFTING" })),
    extra_counts: { drafts: 3 },
    chapter_content_sha: Object.fromEntries(data.b33.chapters.filter(row => row.prose !== null)
      .map(row => ["c" + row.seq, sha(row.prose)])),
  };
  assert.equal(baselineMatches(data, snapshot.author_baseline), true);
  assert.equal(b33ForwardStateMatches(data, snapshot, workId), true);
  for (const mutate of [
    s => { s.chapter_content_sha.c7 = sha("unexpected"); },
    s => { s.chapter_content_sha.c3 = sha("wrong text"); },
    s => { s.chapters[1].seq = 2; },
    s => { s.author_baseline.characters.pop(); },
    s => { s.author_baseline.memories[0].recallable = 0; },
    s => { s.author_baseline.characters.find(row => row.name === "张小葵").narrative_role = "SUPPORTING"; },
  ]) {
    const changed = structuredClone(snapshot); mutate(changed);
    assert.equal(b33ForwardStateMatches(data, changed, workId), false);
  }
});


test("M16 proof uses independently verified current draft status and bytes, never a physical count alone", () => {
  const { record, facts, session } = stateOf("M16r1");
  const initial = checkB27TargetedState(record, facts, session);
  assert.equal(initial.ok, true);
  const baseline = initial.facts.current_chapter;
  assert.equal(baseline.prose, record.state.fixture.chapters[0].current_texts.join("\n\n"));
  assert.deepEqual(baseline.draft_version_facts["draft:draft-scene-1-1"], {
    scene_seq: 1, status: "EDITED_ACCEPTED", superseded_draft_count: 1,
    revision_kind: "optimistic_lock_token", author_version_ordinal: null });
  assert.equal(record.notes.mechanical_contract, "continuation-lineage-v3");
  const candidate = { artifact_id: "new", artifact_type: "prose_fragment",
    target_chapter_ref: baseline.chapter_ref, adoption_status: "TENTATIVE",
    payload: { adoption_effect: { mode: "append" }, items: [{ body: "续段" }] } };
  const after = { ...session, pending_adoptions: [candidate] };
  const observed = { actions: ["explore", "execute"], capabilities: ["prose_writing"] };
  assert.equal(checkB27TargetedOutcome(record, session, after, observed, initial.facts).ok, false);
  const proof = { ok: true, errors: [], artifact_ids: ["new"], root: { artifact_ref: "new" }, revisions: [] };
  assert.equal(checkB27TargetedOutcome(record, session, after, observed, initial.facts, proof).ok, true);
  assert.equal(checkB27TargetedOutcome(record, session, after, observed, initial.facts,
    { ...proof, artifact_ids: ["unrelated"] }).ok, false);
  const child = { ...candidate, artifact_id: "revised", payload: { ...candidate.payload, revision_of: "new" } };
  const multi = { ...after, pending_adoptions: [candidate, child] };
  assert.equal(checkB27TargetedOutcome(record, session, multi, observed, initial.facts, proof).ok, false);
  assert.equal(checkB27TargetedOutcome(record, session, multi, observed, initial.facts,
    { ...proof, artifact_ids: ["new", "revised"], revisions: [{ artifact_ref: "revised", revision_of: "new" }] }).ok, true);
});

test("M16 scoped re-evaluation has a separate claim, exact denominator and sealed manifest", t => {
  const root = temporaryParent(t), { binding } = tianlongFixture(root);
  assert.throws(() => buildTargetedBatch(root, HEAD, null, undefined, "M16r1"), /scoped B27/);
  assert.throws(() => buildTargetedBatch(root, HEAD, "scoped-proof", binding, "unknown"), /registered case/);
  const batch = buildTargetedBatch(root, HEAD, "scoped-proof", binding, "M16r1");
  assert.deepEqual(batch.episodes.map(e => e.case_id), ["M16r1"]);
  assert.equal(batch.parent.identity.case_scope, "M16r1");
  assert.notEqual(batch.parent.dir, buildTargetedBatch(root, HEAD, "scoped-proof", binding).parent.dir);
  fs.mkdirSync(batch.parent.dir);
  fs.writeFileSync(path.join(batch.parent.dir, "original-preregistration.json"), batch.parent.bytes);
  const episode = batch.episodes[0];
  const file = path.join(batch.parent.dir, "preregistration-M16r1.json");
  const planFile = path.join(batch.parent.dir, "batch-plan.json");
  const plan = { parent: batch.parent.identity, source_head: HEAD, episodes: [
    { case_id: episode.case_id, dir: episode.dir, manifest_sha256: episode.manifest_sha256 }] };
  fs.writeFileSync(planFile, json(plan));
  fs.writeFileSync(file, episode.bytes);
  assert.equal(validatePreregistrationFile(file, { dir: episode.dir, provider: "splash",
    b71Live: true, behaviorCaseId: "M16r1", projectRoot: root }).message, episode.manifest.scenarios[0].message);
  plan.episodes.push({ ...plan.episodes[0], case_id: "M08r2" });
  fs.writeFileSync(planFile, json(plan));
  assert.throws(() => assertB27EpisodeBinding(episode.manifest.scenarios[0], episode.manifest_sha256,
    episode.dir, root), /exact registered single case/);
});


test("M18 forward source matrix has independent source identities and real case denominator", t => {
  const root = temporaryParent(t), { binding } = tianlongFixture(root);
  assert.deepEqual(buildTargetedBatch(root, HEAD, "new-default", binding).episodes.map(e => e.case_id), CASES);
  for (const id of Object.keys(B27_FORWARD_CASES)) {
    assert.throws(() => buildTargetedBatch(root, HEAD, "unbound", undefined, id));
    const { record, facts, session } = stateOf(id, binding);
    assert.equal(record.expression, selectB27TargetedCase("M18r1", ROOT, binding).expression);
    assert.equal(record.provenance.forward_source_sha256,
      sha(fs.readFileSync(path.join(root, B27_FORWARD_SOURCE))));
    assert.equal(checkB27TargetedState(record, facts, session).ok, true);
    const changed = structuredClone(session);
    changed.transcript[0].text += "changed";
    assert.equal(checkB27TargetedState(record, facts, changed).ok, false);
    const wrongSummary = { ...session, session: { summary: "fabricated compressed source" } };
    assert.equal(checkB27TargetedState(record, facts, wrongSummary).ok, false);
    const batch = buildTargetedBatch(root, HEAD, "m18-forward", binding, id);
    assert.deepEqual(batch.episodes.map(e => e.case_id), [id]);
    assert.equal(batch.parent.identity.case_scope, id);
    fs.mkdirSync(batch.parent.dir);
    fs.writeFileSync(path.join(batch.parent.dir, "original-preregistration.json"), batch.parent.bytes);
    const episode = batch.episodes[0];
    fs.writeFileSync(path.join(batch.parent.dir, "batch-plan.json"), json({
      parent: batch.parent.identity, source_head: HEAD, episodes: [
        { case_id: id, dir: episode.dir, manifest_sha256: episode.manifest_sha256 }
      ]
    }));
    const file = path.join(batch.parent.dir, "preregistration-" + id + ".json");
    fs.writeFileSync(file, episode.bytes);
    assert.equal(validatePreregistrationFile(file, { dir: episode.dir, provider: "splash",
      b71Live: true, behaviorCaseId: id, projectRoot: root }).message, record.expression);
  }
});

test("M18 forward outcomes preserve exact selected author bytes and distinguish missing/conflict", () => {
  const { binding } = tianlongFixture(ROOT);
  for (const id of Object.keys(B27_FORWARD_CASES)) {
    const { record, facts, session } = stateOf(id, binding);
    const initial = checkB27TargetedState(record, facts, session);
    assert(initial.ok, JSON.stringify(initial));
    const source = initial.facts.source_case;
    const register = source.source_refs.length > 0;
    const actions = register ? ["author_content_registration"] :
      source.kind === "conflict" ? ["ask_author"] : ["explore", "reply"];
    let proof, after = session;
    if (register) {
      const original = source.authors.find(a => a.ref === source.source_refs[0]);
      proof = { ok: true, source_kind: "author_original", source_ref: original.ref, artifact_id: "new" };
      after = { ...session, pending_adoptions: [{ artifact_id: "new", artifact_type: "world_setting",
        adoption_status: "TENTATIVE", source_tool_result_ref: "author_input:" + original.ref,
        payload: { items: [{ body: original.text, provider_call_ref: "author_input:" + original.ref }] } }] };
    } else {
      proof = { ok: true, source_kind: source.kind === "conflict" ? "conflicting_author_originals" :
        source.kind === "missing_with_prose" ? "accepted_prose" : "source_not_located",
        conclusion: actions.at(-1), chapter_ref: initial.facts.current_chapter.chapter_ref,
        observation_refs: ["observation:actual-source"] };
    }
    assert.equal(checkB27TargetedOutcome(record, session, after, { actions }, initial.facts, proof).ok, true, id);
    assert.equal(checkB27TargetedOutcome(record, session, after, { actions }, initial.facts, null).ok, false);
    if (register) {
      const bad = structuredClone(after); bad.pending_adoptions[0].payload.items[0].body += "新增";
      assert.equal(checkB27TargetedOutcome(record, session, bad, { actions }, initial.facts, proof).ok, false);
      assert.equal(checkB27TargetedOutcome(record, session, after, { actions: [...actions, "ask_author"] }, initial.facts, proof).ok, false);
    } else {
      assert.equal(checkB27TargetedOutcome(record, session, after, { actions }, initial.facts,
        { ...proof, source_kind: "author_original" }).ok, false);
    }
  }
});
