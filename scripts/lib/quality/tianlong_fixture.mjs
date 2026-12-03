// Versioned forward-only fixture. Never read or write an author's runtime database.
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { createHash } from "node:crypto";
import { isDeepStrictEqual } from "node:util";
import { DEFAULT_PROJECT_ROOT } from "./manifest.mjs";

export const TIANLONG_SOURCE = "quality/acceptance/fixtures/tianlong-v1.json";
export function tianlongFixture(root = DEFAULT_PROJECT_ROOT, identity = undefined) {
  const bytes = fs.readFileSync(path.join(root, TIANLONG_SOURCE));
  const binding = { id: "tianlong-v1", sha256: createHash("sha256").update(bytes).digest("hex") };
  if (identity !== undefined) assert.deepEqual(identity, binding, "Tianlong fixture binding mismatch");
  const data = JSON.parse(bytes);
  assert.equal(data.id, binding.id);
  return { data, binding };
}

// Compare actual persisted facts with the author baseline, not the seed log.
// DB rows may contain storage metadata; compare only author-provided fields.
export function baselineMatches(expected, actual) {
  if (!actual || !actual.work || !Array.isArray(actual.characters) || !Array.isArray(actual.memories)) return false;
  if (!Object.entries(expected.work).every(([key, value]) => isDeepStrictEqual(actual.work[key], value))) return false;
  if (actual.work.status !== "ACCEPTED" || actual.characters.length !== expected.characters.length ||
      actual.memories.length !== expected.memories.length) return false;
  try {
    return expected.characters.every(row => {
      const matches = actual.characters.filter(char => char.name === row.name);
      if (matches.length !== 1 || matches[0].status !== "ACCEPTED") return false;
      const char = { ...matches[0], aliases: typeof matches[0].aliases === "string" ? JSON.parse(matches[0].aliases) : matches[0].aliases ?? [] };
      return Object.entries(row).every(([key, value]) => isDeepStrictEqual(char[key], value));
    }) && expected.memories.every(row => {
      const matches = actual.memories.filter(memory => memory.summary === row.summary && memory.type === row.type);
      return matches.length === 1 && matches[0].status === "CONFIRMED" && matches[0].source_type === "AUTHOR_CONFIRMED" &&
        (matches[0].recallable === 1 || matches[0].recallable === true) && matches[0].scope === "WORK" &&
        matches[0].content === row.content;
    });
  } catch { return false; }
}
