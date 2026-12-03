import assert from "node:assert/strict";
import { test } from "node:test";
import { orderAnchored } from "./native_b40_family_evidence.mjs";

const tokens = ["第一问", "第一答\n\n第二段", "第二问", "第二答"];
const text = ["你", "(value=第一问)", "AI 助手", "(value=第一答)", "(value=第二段)", "你", "(value=第二问)", "AI 助手", "(value=第二答)"].join("\n");

test("AX 分段保留作者与助手回合的完整顺序", () => {
  assert.equal(orderAnchored(text, tokens).ok, true);
});

test("缺段、错位或重复段落不足均不通过", () => {
  assert.equal(orderAnchored(text.replace("(value=第二段)\n", ""), tokens).ok, false);
  assert.equal(orderAnchored(text.replace("(value=第一答)\n(value=第二段)", "(value=第二段)\n(value=第一答)"), tokens).ok, false);
  assert.equal(orderAnchored(text.replace("(value=第二段)\n你", "你\n(value=第二段)"), tokens).ok, false);
  assert.equal(orderAnchored(text, ["第一问", "第一答\n第一答", "第二问", "第二答"]).ok, false);
});
