import { describe, expect, it } from "vitest";
import { adoptionEffectNotice } from "./workbenchActions";

describe("adoption effect disclosure", () => {
  const prose = (payload: Record<string, unknown>) =>
    adoptionEffectNotice({ artifact_type: "prose_fragment", payload });

  it("uses actual append effect and never guesses from title or text", () => {
    expect(prose({ adoption_effect: { mode: "append" } })).toContain("追加到本章正文");
    expect(prose({ title: "整章修订稿", content: "追加到本章正文" })).toBeUndefined();
    expect(
      prose({
        modification_scope: "whole_chapter",
        scope: { kind: "whole_chapter" },
        adoption_effect: { mode: "append" },
      }),
    ).toBeUndefined();
  });

  it("requires consistent scope and effect instead of guessing a replacement", () => {
    expect(
      prose({
        modification_scope: "whole_chapter",
        scope: { kind: "target_segments" },
        adoption_effect: { mode: "replace_scope" },
      }),
    ).toBeUndefined();
    expect(
      prose({ modification_scope: "whole_chapter", adoption_effect: { mode: "replace_scope" } }),
    ).toBeUndefined();
    expect(
      prose({
        modification_scope: "target_segments",
        scope: { kind: "target_segments" },
        adoption_effect: { mode: "replace_segments" },
      }),
    ).toContain("未列出的正文保持原样");
  });

  it("distinguishes real stored setting replacement from revising a pending proposal", () => {
    const artifact_type = "world_setting";
    const payload = {
      revision_of: "as-original",
      supersedes_ref: "memory:real-id",
      revision_target_status: "ACCEPTED",
    };
    const effect = adoptionEffectNotice({ artifact_type, payload });
    expect(effect).toContain("旧版本保留为历史版本");
    expect(effect).not.toContain("memory:real-id");
    expect(
      adoptionEffectNotice({
        artifact_type,
        payload: { ...payload, revision_target_status: "TENTATIVE" },
      }),
    ).toBeUndefined();
    expect(
      adoptionEffectNotice({ artifact_type, payload: { ...payload, supersedes_ref: null } }),
    ).toBeUndefined();
    expect(adoptionEffectNotice({ artifact_type: "character_seed", payload })).toBeUndefined();
  });

  it("format-only describes formatting, not content replacement", () => {
    expect(
      adoptionEffectNotice({
        artifact_type: "prose_formatting_plan",
        payload: { adoption_effect: { mode: "format_paragraphs" } },
      }),
    ).toContain("保留正文的所有文字");
  });
});
