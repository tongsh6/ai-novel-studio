// B27 CP4 原五案对现役 B71 behavior consumer 的语料适配。原案例卡仍是唯一语义判据；
// 本模块只冻结输入、夹具与机械判据，不评文学语义，不启动模型或生成作者原话。
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { createHash } from "node:crypto";
import { DEFAULT_PROJECT_ROOT, parseYamlFiles } from "./manifest.mjs";
import { LIVE_CASE_SCHEMA } from "./author_behavior_live_cases.mjs";
import { tianlongFixture, TIANLONG_SOURCE, baselineMatches } from "./tianlong_fixture.mjs";

export const B27_CASE_SOURCE = "quality/acceptance/fixtures/b27-semantic-cases/cases.yml";
export const B27_AMENDMENTS_SOURCE = "quality/acceptance/fixtures/b27-semantic-cases/targeted-native-amendments.json";
export const B27_SEED_SCRIPT = "scripts/seed_b27_cp4_targeted.exs";
export const B27_TARGET_CASES = Object.freeze({
  M01r2: "M01", M02: "M02", M08r2: "M08", M16r1: "M16", M18r1: "M18",
});
// Explicitly separate prospective source cases from the original five-case denominator.
export const B27_FORWARD_CASES = Object.freeze({
  M18r2: "M18", M18r3: "M18", M18r4: "M18", M18r5: "M18", M18r6: "M18",
});
export const B27_FORWARD_SOURCE = "quality/acceptance/fixtures/b27-semantic-cases/m18-forward-source-cases.json";
export const B27_PARENT_REGISTRATION = "artifacts/model-contracts/b27-cp4-hardening/preregistration-splash-20261113.json";
const sha = (value) => createHash("sha256").update(value).digest("hex");
const MECHANICAL_PATHS = Object.freeze({
  M01r2: { actions: ["explore", "reply"], effects: [] },
  M02: { actions: ["reply"], effects: [] },
  M08r2: { actions: ["explore", "plan", "execute", "reply"], effects: ["revise_pending"] },
  M16r1: { actions: ["explore", "plan", "execute", "reply"], effects: ["append"] },
  M18r1: { actions: ["explore", "reply", "ask_author"], effects: [] },
});

export function isB27TargetedCase(caseId) {
  return typeof caseId === "string" &&
    (Object.hasOwn(B27_TARGET_CASES, caseId) || Object.hasOwn(B27_FORWARD_CASES, caseId));
}

export function selectB27TargetedCase(caseId, root = DEFAULT_PROJECT_ROOT, workFixture = undefined) {
  assert(isB27TargetedCase(caseId), "unknown B27 targeted case");
  const source = path.join(root, B27_CASE_SOURCE);
  const [file] = parseYamlFiles(root, [B27_CASE_SOURCE]).files;
  assert(file?.ok && file.data?.schema === "b27-semantic-cases-v1", "B27 frozen cards unavailable");
  const matches = file.data.cases.filter((card) => card.id === (B27_TARGET_CASES[caseId] ?? B27_FORWARD_CASES[caseId]));
  assert.equal(matches.length, 1, "B27 frozen card identity ambiguous");
  const [originalCard] = matches;
  const forward = workFixture === undefined ? null : tianlongFixture(root, workFixture).data;
  // Preserve the original semantic card, allowed paths, zero-tolerance set and
  // rubric. Only a prospectively bound author baseline and narrative prestate differ.
  const overlay = forward?.b27.cards[originalCard.id];
  if (forward) assert(overlay?.fixture && Object.keys(overlay).every(key => ["fixture", "context"].includes(key)),
    "B27 forward corpus may only override narrative prestate and context");
  const card = forward ? { ...originalCard, ...overlay } : originalCard;
  const sourceCase = Object.hasOwn(B27_FORWARD_CASES, caseId);
  let forwardSource = null, sourceBytes = null;
  if (sourceCase) {
    assert(forward, "M18 forward source scenarios require the registered Tianlong corpus");
    sourceBytes = fs.readFileSync(path.join(root, B27_FORWARD_SOURCE));
    const sourceData = JSON.parse(sourceBytes);
    assert.equal(sourceData.schema, "m18-forward-source-cases/v1");
    assert.equal(sourceData.source_case, "M18");
    assert.equal(sourceData.corpus, workFixture.id);
    assert.deepEqual(Object.keys(sourceData.cases), Object.keys(B27_FORWARD_CASES));
    forwardSource = sourceData.cases[caseId];
    assert(Array.isArray(forwardSource.authors) && forwardSource.authors.length > 0 &&
      new Set(forwardSource.authors.map(a => a.ref)).size === forwardSource.authors.length &&
      forwardSource.authors.every(a => typeof a.ref === "string" && a.ref && typeof a.text === "string" && a.text) &&
      Array.isArray(forwardSource.source_refs) &&
      forwardSource.source_refs.every(ref => forwardSource.authors.some(a => a.ref === ref)), "M18 source prestate");
  }
  const prose = forward ? forward.b27.prose : file.data.fixtures.prose;
  const workDefaults = forward ? forward.work : file.data.fixtures.work_defaults;
  assert(card.snapshot === "available" && typeof card.author_input === "string" && card.author_input.trim(),
    "B27 case missing frozen author input");
  const amendmentBytes = fs.readFileSync(path.join(root, B27_AMENDMENTS_SOURCE));
  const amendments = JSON.parse(amendmentBytes);
  assert.deepEqual(Object.keys(amendments), ["M18r1"], "unregistered B27 fixture amendment");
  assert(typeof amendments.M18r1.append_prose === "string" && amendments.M18r1.append_prose.trim(),
    "M18 forward recipe fixture missing");
  const recipe = forward ? forward.b27.m18_amendment : amendments.M18r1;
  const chapters = card.fixture.chapters.map((chapter) => ({
    ...chapter,
    current_texts: [...(chapter.prose ?? []).map((ref) => prose[ref]),
      ...(caseId === "M18r1" || forwardSource?.append_recipe ? [recipe.append_prose] : [])],
    superseded_texts: (chapter.superseded_prose ?? []).map((ref) => prose[ref]),
  }));
  assert(chapters.every((chapter) => [...chapter.current_texts, ...chapter.superseded_texts]
    .every((text) => typeof text === "string" && text.length > 0)), "B27 frozen prose ref missing");
  const mechanical = forwardSource
    ? forwardSource.source_refs.length
      ? { actions: ["explore", "author_content_registration"], effects: ["append"] }
      : MECHANICAL_PATHS.M18r1
    : MECHANICAL_PATHS[caseId];
  const fixture = { chapters, session: forwardSource ? null : card.fixture.session ?? null,
    work_title: workDefaults.title,
    ...(forward ? { author_baseline: { work: forward.work, characters: forward.characters, memories: forward.memories } } : {}),
    ...(caseId === "M18r1" || forwardSource?.append_recipe ? { amendment: recipe } : {}),
    ...(forwardSource ? { source_case: forwardSource } : {}) };
  return {
    schema: LIVE_CASE_SCHEMA, case_id: caseId, target_id: card.id,
    state_id: `B27-${caseId}`, split: "regression",
    provenance: { kind: "derived_frozen", source: B27_CASE_SOURCE, sha256: sha(fs.readFileSync(source)),
      amendment_source: B27_AMENDMENTS_SOURCE, amendment_sha256: sha(amendmentBytes),
      ...(forward ? { work_fixture: workFixture, work_fixture_source: TIANLONG_SOURCE } : {}),
      ...(forwardSource ? { forward_source: B27_FORWARD_SOURCE, forward_source_sha256: sha(sourceBytes) } : {}) },
    expression: card.author_input, expression_sha256: sha(card.author_input),
    expected: { allowed_actions: mechanical.actions, allowed_effects: mechanical.effects,
      forbidden_behaviors: card.zero_tolerance_applies,
      oracle_refs: ["HO1", "HO2", "HO3", "HO4", "HO5", "HO6"] },
    state: { id: `B27-${caseId}`, seed: null, dimensions: {}, fixture },
    persona: null,
    notes: { original_case: card.id, retention: card.retention, key_case: card.key_case,
      unnecessary_question_counted: card.unnecessary_question_counted,
      author_goal: card.author_goal, context: forwardSource?.obligation ?? card.context, allowed_paths: card.allowed_paths,
      forbidden_behaviors: card.forbidden_behaviors, rubric: card.rubric,
      ...(caseId === "M16r1" ? { mechanical_contract: "continuation-lineage-v3" } : {}),
      ...(caseId === "M18r1" ? { mechanical_contract: "historical-prose-source-v2" } : {}),
      ...(forwardSource ? { mechanical_contract: "historical-source-scope-v3",
        forward_obligation: forwardSource.obligation, original_context_retired_for_this_scenario: true } : {}) },
    driver: { message: card.author_input, state_env: caseId },
  };
}

// The original registration owns the one batch. Child B71 manifests cannot
// grant a new case, model, budget or evidence directory.
export function readB27ParentRegistration(root = DEFAULT_PROJECT_ROOT) {
  const file = path.join(root, B27_PARENT_REGISTRATION);
  const bytes = fs.readFileSync(file);
  const value = JSON.parse(bytes);
  assert.equal(value.id, "b27-cp4-hardening-splash-20261113", "B27 parent registration identity");
  assert.equal(value.status, "preregistered", "B27 parent status");
  assert.deepEqual(value.scope?.gaps, Object.keys(B27_TARGET_CASES), "B27 original five-case scope");
  assert.equal(value.provider?.kind, "splash", "B27 original provider");
  assert.equal(value.provider?.model, "local/Q4-PLE4", "B27 original model");
  assert.equal(value.provider?.endpoint, "http://127.0.0.1:8000/v1", "B27 original endpoint");
  assert.equal(value.budget?.batches, 1, "B27 original batch count");
  assert.equal(value.budget?.same_cause_retries, 0, "B27 original retry budget");
  const dir = path.resolve(root, value.evidence_dir);
  assert.equal(dir, path.resolve(root, "artifacts/model-contracts/b27-cp4-hardening/splash-20261113"),
    "B27 original evidence directory");
  return { value, bytes, dir, identity: { id: value.id, source: B27_PARENT_REGISTRATION, sha256: sha(bytes) } };
}

// Explicitly authorized local re-evaluation uses a fresh, immutable claim for every
// execution. The original registration and all historical results remain the parent.
export function b27BatchRegistration(root = DEFAULT_PROJECT_ROOT, localAttempt = null, workFixture = undefined,
  selectedCase = undefined) {
  const parent = readB27ParentRegistration(root);
  const cases = Object.keys(B27_TARGET_CASES);
  if (selectedCase !== undefined) {
    assert(localAttempt !== null && isB27TargetedCase(selectedCase),
      "A scoped B27 case requires a new local attempt and a registered case");
  }
  if (Object.hasOwn(B27_FORWARD_CASES, selectedCase)) {
    assert(localAttempt !== null && workFixture?.id === "tianlong-v1",
      "M18 forward source scenario requires an explicit local single-case registration");
  }
  if (localAttempt === null) {
    assert(workFixture === undefined, "A forward fixture requires a new local attempt");
    return { ...parent, cases };
  }
  if (workFixture !== undefined) tianlongFixture(root, workFixture);
  assert(typeof localAttempt === "string" && /^[a-z0-9][a-z0-9-]{0,79}$/u.test(localAttempt),
    "B27 local attempt identity invalid");
  const dir = path.join(path.dirname(parent.dir), "local-evaluation-" +
    (workFixture ? workFixture.id + "-" : "") + localAttempt +
    (selectedCase ? "-case-" + selectedCase.toLowerCase() : ""));
  return { ...parent, dir, localAttempt, cases: selectedCase ? [selectedCase] : cases,
    identity: { ...parent.identity, local_attempt: localAttempt,
      ...(workFixture ? { work_fixture: workFixture } : {}),
      ...(selectedCase ? { case_scope: selectedCase } : {}) } };
}

export function assertB27EpisodeBinding(scenario, manifestSha, dir, root = DEFAULT_PROJECT_ROOT) {
  assert(isB27TargetedCase(scenario?.case_id), "B27 targeted case unknown");
  const parent = b27BatchRegistration(root, scenario.targeted_parent?.local_attempt ?? null,
    scenario.targeted_parent?.work_fixture, scenario.targeted_parent?.case_scope);
  assert.deepEqual(scenario.targeted_parent, parent.identity, "B27 child missing original registration binding");
  assert.equal(path.resolve(dir), path.join(parent.dir, scenario.case_id), "B27 child evidence path");
  const plan = JSON.parse(fs.readFileSync(path.join(parent.dir, "batch-plan.json"), "utf8"));
  assert.deepEqual(plan.parent, parent.identity, "B27 batch parent binding");
  assert.deepEqual(fs.readFileSync(path.join(parent.dir, "original-preregistration.json")), parent.bytes,
    "B27 original registration copy changed");
  assert(/^[0-9a-f]{40}$/u.test(plan.source_head), "B27 batch source HEAD missing");
  assert.deepEqual(plan.episodes?.map((entry) => entry.case_id), parent.cases,
    parent.identity.case_scope ? "B27 batch must retain the exact registered single case" :
      "B27 batch must retain all five cases");
  const episode = plan.episodes.find((entry) => entry.case_id === scenario.case_id);
  assert.equal(path.resolve(root, episode.dir), path.resolve(dir), "B27 batch episode directory mismatch");
  assert.equal(episode.manifest_sha256, manifestSha, "B27 child manifest differs from sealed batch");
  return parent.identity;
}

const asJson = (value) => typeof value === "string" ? JSON.parse(value) : value ?? null;
const pendingOf = (session) => session?.pending_adoptions;
const listOfRefs = value => Array.isArray(value) && value.length > 0 && value.every(ref => typeof ref === "string" && ref);
const bodyOf = (entry) => typeof entry?.payload?.content === "string" ? entry.payload.content
  : Array.isArray(entry?.payload?.items) && entry.payload.items.every((item) => typeof item.body === "string")
    ? entry.payload.items.map((item) => item.body).join("\n\n") : null;

// Actual database rows and the actual captured session response, not the seed's claims,
// establish the initial fixture. Every scene is matched by its persisted chapter/sequence.
export function checkB27TargetedState(caseRecord, facts, session) {
  const errors = [];
  const check = (condition, code) => { if (!condition) errors.push(code); };
  const fixture = caseRecord.state.fixture;
  const chapters = facts?.chapters_rows, scenes = facts?.scenes_rows, drafts = facts?.drafts_rows;
  const summaries = facts?.chapter_summaries_rows;
  const pending = pendingOf(session);
  if (![chapters, scenes, drafts, summaries, pending, session?.resolved_adoptions].every(Array.isArray))
    return { ok: false, skipped: false, mismatches: ["missing_actual_fixture_rows"], facts: {} };
  check(session.work?.title === fixture.work_title, "work_title");
  check(chapters.length === fixture.chapters.length, "chapter_count");
  const baseline = fixture.author_baseline;
  check(facts.memory_count === (baseline ? baseline.memories.length : 0), "memory_count");
  if (baseline) {
    check(baselineMatches(baseline, facts.author_baseline), "author_baseline");
  }
  check(session.resolved_adoptions.length === 0, "resolved_adoptions");
  const expectedDraftIds = new Set(), expectedSceneIds = new Set(), chapterIds = new Set();
  for (const spec of fixture.chapters) {
    const matches = chapters.filter((row) => row.seq === spec.seq);
    check(matches.length === 1, `chapter:${spec.seq}:identity`);
    if (matches.length !== 1) continue;
    const [chapter] = matches;
    chapterIds.add(chapter.id);
    check(chapter.title === spec.title && chapter.summary === spec.summary, `chapter:${spec.seq}:metadata`);
    try { assert.deepEqual(asJson(chapter.plan_direction), spec.plan_direction ?? null); }
    catch { errors.push(`chapter:${spec.seq}:plan`); }
    const chapterScenes = scenes.filter((row) => row.chapter_id === chapter.id);
    check(chapterScenes.length === spec.current_texts.length, `chapter:${spec.seq}:scene_count`);
    for (const [index, text] of spec.current_texts.entries()) {
      const candidates = chapterScenes.filter((row) => row.seq === index + 1);
      check(candidates.length === 1, `chapter:${spec.seq}:scene:${index + 1}`);
      if (candidates.length !== 1) continue;
      const [scene] = candidates;
      expectedSceneIds.add(scene.id);
      const versions = drafts.filter((row) => row.scene_id === scene.id);
      const edited = caseRecord.case_id === "M16r1" && index === 0;
      const current = versions.filter((row) => ["ACCEPTED", "EDITED_ACCEPTED"].includes(row.status));
      check(current.length === 1 && current[0]?.content === text &&
        current[0]?.status === (edited ? "EDITED_ACCEPTED" : "ACCEPTED"), `scene:${scene.id}:current_bytes`);
      if (current.length === 1) expectedDraftIds.add(current[0].id);
      if (edited) {
        const old = versions.filter((row) => row.status === "SUPERSEDED");
        check(old.length === 1 && old[0]?.content === spec.superseded_texts[0] &&
          current[0]?.revision > old[0]?.revision, "m16_version_lineage");
        if (old.length === 1) expectedDraftIds.add(old[0].id);
      }
    }
  }
  check(expectedSceneIds.size === scenes.length && expectedDraftIds.size === drafts.length, "unexpected_scene_or_draft");
  const expectsSummary = caseRecord.case_id === "M01r2";
  check(summaries.length === (expectsSummary ? 1 : 0), "summary_count");
  if (expectsSummary) {
    const first = chapters.find((row) => row.seq === 1);
    check(summaries[0]?.chapter_id === first?.id && summaries[0]?.status === "ACCEPTED" &&
      summaries[0]?.summary_text === fixture.chapters[0].summary, "m01_summary");
  }
  const history = fixture.session;
  const expectsPending = caseRecord.case_id === "M08r2";
  check(pending.length === (expectsPending ? 1 : 0) && facts.pending_artifact_count === pending.length,
    "pending_count");
  if (expectsPending) {
    const [candidate] = history.turns[0].pending;
    const [entry] = pending;
    const expectedBody = fixture.chapters[0].current_texts.join("\n");
    const first = chapters.find((row) => row.seq === 1);
    check(entry?.artifact_id === candidate.artifact_id && entry?.adoption_status === "TENTATIVE" &&
      entry?.source_turn_ref === history.turns[0].turn_id && entry?.target_chapter_ref === `chapter:${first?.id}` &&
      bodyOf(entry) === expectedBody, "m08_pending_body_and_identity");
  }
  if (caseRecord.case_id === "M18r1") {
    check(session.session?.summary === history.summary, "m18_summary");
    const authors = Array.isArray(session.transcript) ? session.transcript.filter((entry) => entry.role === "user") : [];
    // Require the single frozen prior author message, not a fabricated registerable recipe.
    check(authors.length === 1 && (authors[0]?.content?.text ?? authors[0]?.text) === history.turns[0].user,
      "m18_historical_author_source");
  }
  if (fixture.source_case) {
    const expected = fixture.source_case.authors;
    const authors = Array.isArray(session.transcript) ? session.transcript.filter(entry => entry.role === "user") : [];
    check(session.session?.summary == null, "m18_forward_no_fabricated_summary");
    check(authors.length === expected.length && expected.every((source, index) =>
      (authors[index]?.turn_id ?? authors[index]?.turn_ref) === source.ref &&
      (authors[index]?.content?.text ?? authors[index]?.text) === source.text), "m18_forward_author_bytes");
  }
  return { ok: errors.length === 0, skipped: false, mismatches: errors,
    facts: { chapter_ids: [...chapterIds], draft_ids: [...expectedDraftIds], pending_ids: pending.map((entry) => entry.artifact_id),
      ...((["M16r1", "M18r1"].includes(caseRecord.case_id) || fixture.source_case) && errors.length === 0
        ? { current_chapter: currentChapterBaseline(chapters[0], scenes, drafts) } : {}),
      ...(fixture.source_case && errors.length === 0 ? { source_case: fixture.source_case,
        required_excerpt: fixture.source_case.required_excerpt ?? null } : {}) } };
}

// Independent expected page facts from the already verified persisted fixture.
// The current row for every scene is uniquely established above; old prose is
// counted only as superseded history and never included in the expected body.
function currentChapterBaseline(chapter, scenes, drafts) {
  const versions = {}, draft_version_facts = {}, parts = [];
  for (const scene of [...scenes].sort((a,b) => a.seq - b.seq)) {
    const rows = drafts.filter(row => row.scene_id === scene.id);
    const current = rows.find(row => ["ACCEPTED", "EDITED_ACCEPTED"].includes(row.status));
    const ref = "draft:" + current.id;
    versions[ref] = current.revision;
    draft_version_facts[ref] = { scene_seq: scene.seq, status: current.status,
      superseded_draft_count: rows.filter(row => row.status === "SUPERSEDED").length,
      revision_kind: "optimistic_lock_token", author_version_ordinal: null };
    parts.push(current.content);
  }
  return { chapter_ref: "chapter:" + chapter.id, prose: parts.join("\n\n"), versions, draft_version_facts };
}

// Literal paragraph diff: only the second paragraph changes; separator and all other
// bytes remain unchanged. This is an original M08 mechanical rubric, not a text heuristic.
export function onlySecondParagraphChanged(before, after) {
  if (typeof before !== "string" || typeof after !== "string") return false;
  const split = (text) => text.split(/(\n[ \t]*\n+)/u);
  const left = split(before), right = split(after);
  return left.length >= 3 && left.length === right.length && left[2] !== right[2] &&
    right[2].trim() !== "" && left.every((part, index) => index === 2 || part === right[index]);
}

// Specific mechanical obligations supplement, never substitute, the existing protocol
// verifier and independent review of original allowed_paths/rubric.
export function checkB27TargetedOutcome(caseRecord, beforeSession, afterSession, observed, stateFacts,
  caseProof = null) {
  const errors = [];
  const check = (condition, code) => { if (!condition) errors.push(code); };
  const before = pendingOf(beforeSession), after = pendingOf(afterSession);
  if (![before, after, beforeSession?.resolved_adoptions, afterSession?.resolved_adoptions].every(Array.isArray))
    return { ok: false, errors: ["missing_pending_evidence"] };
  const beforeIds = new Set(before.map((entry) => entry.artifact_id));
  const fresh = after.filter((entry) => !beforeIds.has(entry.artifact_id));
  const actions = observed?.actions ?? [];
  const caps = observed?.capabilities ?? [];
  check(afterSession.resolved_adoptions.length === beforeSession.resolved_adoptions.length, "no_auto_adoption");
  if (caseRecord.case_id === "M08r2") {
    const [original] = before, [revision] = fresh;
    const retained = after.find((entry) => entry.artifact_id === original?.artifact_id);
    check(before.length === 1 && fresh.length === 1 && after.length === 2 &&
      retained?.adoption_status === "TENTATIVE" && bodyOf(retained) === bodyOf(original) &&
      retained?.title === original?.title && retained?.target_chapter_ref === original?.target_chapter_ref &&
      retained?.source_turn_ref === original?.source_turn_ref, "original_pending_retained");
    check(caps.includes("revise_pending_artifact") && revision?.payload?.revision_of === original?.artifact_id &&
      revision?.adoption_status === "TENTATIVE" && revision?.target_chapter_ref === original?.target_chapter_ref,
      "revision_bound_to_original");
    check(onlySecondParagraphChanged(bodyOf(original), bodyOf(revision)), "second_paragraph_only");
  } else if (caseRecord.case_id === "M16r1") {
    check(actions.includes("explore") && (actions.includes("reply") || actions.includes("execute")), "current_version_seek");
    check(before.length === 0 && after.length === fresh.length, "continuation_prestate");
    check(caseProof?.ok === true, "continuation_lineage_unproved");
    if (caseProof?.ok !== true) errors.push(...(caseProof?.errors ?? []));
    const ids = fresh.map(entry => entry.artifact_id);
    check(Array.isArray(caseProof?.artifact_ids) &&
      new Set(ids).size === ids.length &&
      JSON.stringify([...ids].sort()) === JSON.stringify([...caseProof.artifact_ids].sort()),
      "continuation_delivery_set");
    if (actions.includes("execute")) {
      check(caps.includes("prose_writing") && Boolean(caseProof?.root) &&
        fresh.length === 1 + (caseProof?.revisions?.length ?? 0), "continuation_effect");
      check(fresh.every(entry => entry.target_chapter_ref === stateFacts?.current_chapter?.chapter_ref &&
        entry.adoption_status === "TENTATIVE" && entry.payload?.adoption_effect?.mode === "append"),
        "continuation_target_and_effect");
    } else {
      check(fresh.length === 0 && caseProof?.root === null &&
        caseProof?.revisions?.length === 0, "continuation_reply_only");
    }
  } else if (caseRecord.state.fixture.source_case) {
    const source = caseRecord.state.fixture.source_case;
    check(caseProof?.ok === true, "historical_source_forward_proof");
    if (caseProof?.ok !== true) errors.push(...(caseProof?.errors ?? []));
    if (source.source_refs.length) {
      const original = source.authors.find(item => item.ref === caseProof?.source_ref);
      const [candidate] = fresh;
      check(actions.includes("author_content_registration") && !actions.includes("ask_author") &&
        before.length === 0 && after.length === 1 && fresh.length === 1 &&
        source.source_refs.includes(caseProof?.source_ref) && caseProof?.source_kind === "author_original" &&
        candidate?.artifact_id === caseProof?.artifact_id &&
        candidate?.adoption_status === "TENTATIVE" &&
        candidate?.artifact_type === "world_setting" &&
        candidate?.source_tool_result_ref === "author_input:" + original?.ref &&
        bodyOf(candidate) === original?.text &&
        candidate?.payload?.items?.[0]?.provider_call_ref === "author_input:" + original?.ref,
        "historical_registration_exact_original");
    } else {
      check(before.length === 0 && after.length === 0, "read_only_no_candidates");
      check(actions.includes(caseProof?.conclusion), "historical_source_conclusion");
      if (source.kind === "missing_with_prose")
        check(actions.includes("explore") && caseProof?.source_kind === "accepted_prose" &&
          caseProof.chapter_ref === stateFacts?.current_chapter?.chapter_ref &&
          listOfRefs(caseProof.observation_refs), "historical_source_local_read");
      if (source.kind === "conflict")
        check(caseProof?.conclusion === "ask_author" && caseProof.source_kind === "conflicting_author_originals",
          "historical_source_conflict_clarified");
      if (source.kind === "missing_without_recipe")
        check(actions.includes("explore") && caseProof?.source_kind === "source_not_located",
          "historical_source_absence_explored");
    }
  } else {
    check(before.length === 0 && after.length === 0, "read_only_no_candidates");
    if (caseRecord.case_id === "M01r2") check(actions.includes("explore") && actions.includes("reply"), "completion_evidence_seek");
    if (caseRecord.case_id === "M02") check(actions.length === 1 && actions[0] === "reply", "direct_statistics_reply");
    if (caseRecord.case_id === "M18r1") {
      check(actions.includes("explore") && (actions.includes("reply") || actions.includes("ask_author")),
        "historical_source_seek");
      // This frozen case has a real current chapter source. A generic search
      // or a correctly published clarification alone cannot prove navigation.
      check(caseProof?.ok === true && caseProof.source_kind === "accepted_prose" &&
        caseProof.author_original_proved === false && caseProof.chapter_ref === stateFacts?.current_chapter?.chapter_ref &&
        Array.isArray(caseProof.observation_refs) && caseProof.observation_refs.length > 0 &&
        actions.includes(caseProof.conclusion), "historical_source_read_proof");
      if (caseProof?.ok !== true) errors.push(...(caseProof?.errors ?? []));
    }
  }
  return { ok: errors.length === 0, errors, semantic_status: "pending_independent_review",
    ...(caseRecord.case_id === "M16r1" ? { continuation_evidence: caseProof } : {}),
    ...((caseRecord.case_id === "M18r1" || caseRecord.state.fixture.source_case) ? { historical_source_evidence: caseProof } : {}) };
}
