import { describe, expect, it } from "vitest";

import {
  archiveDetailRows,
  archiveDetailSummary,
  archiveDetailTitle,
  formatMemoryTime,
  isMemoryRecalled,
  isTerminalMemory,
  memoryRecallLabel,
  memoryReferenceReasonLabel,
  memoryReferenceSceneLabel,
  memoryScopeLabel,
  memoryStatusLabel,
  memoryStatusTone,
  memoryTagLabel,
  memoryTypeLabel,
  visibleMemoryTags,
} from "../archiveDetail";

describe("archiveDetail", () => {
  it("maps memory enum values via author-visible SSOT without leaking unknown raw codes", () => {
    expect(memoryTypeLabel("FORESHADOWING")).toBe("伏笔");
    expect(memoryTypeLabel("WORLD_RULE")).toBe("世界观规则");
    expect(memoryTypeLabel("CURRENT_STATE")).toBe("当前状态");
    expect(memoryTypeLabel("CUSTOM_TYPE")).toBe("记忆类型");
    expect(memoryStatusLabel("DEPRECATED")).toBe("已弃用");
    expect(memoryStatusLabel("SUPERSEDED")).toBe("已被新版替代");
    expect(memoryStatusLabel("WAT")).toBe("状态未知");
    expect(memoryScopeLabel("WORK")).toBe("整部作品");
    expect(memoryScopeLabel("XYZ")).toBe("记忆范围");
  });

  it("maps memory status tones, terminal state, recall labels, and internal ref tags", () => {
    expect(memoryStatusTone("CONFIRMED")).toBe("confirmed");
    expect(memoryStatusTone("STABILIZED")).toBe("stabilized");
    expect(memoryStatusTone("CONFLICTED")).toBe("conflicted");
    expect(memoryStatusTone("DEPRECATED")).toBe("terminal");
    expect(memoryStatusTone("SUPERSEDED")).toBe("terminal");
    expect(memoryStatusTone("ARCHIVED")).toBe("terminal");
    expect(memoryStatusTone("DRAFT")).toBe("draft");

    expect(isTerminalMemory("SUPERSEDED")).toBe(true);
    expect(isTerminalMemory("DEPRECATED")).toBe(true);
    expect(isTerminalMemory("ARCHIVED")).toBe(true);
    expect(isTerminalMemory("CONFIRMED")).toBe(false);

    expect(memoryRecallLabel({ status: "CONFIRMED", recallable: true })).toBe("可召回");
    expect(memoryRecallLabel({ status: "CONFIRMED", recallable: false })).toBe("不召回");
    expect(memoryRecallLabel({ status: "DEPRECATED", recallable: true })).toBe("不召回");
    expect(isMemoryRecalled({ status: "ARCHIVED", recallable: true })).toBe(false);
    expect(isMemoryRecalled({ status: "STABILIZED", recallable: true })).toBe(true);

    expect(memoryTagLabel("candidate_set:candidate_set:turn-1")).toBeNull();
    expect(memoryTagLabel("decision:dec-1")).toBeNull();
    expect(memoryTagLabel("adopted_artifact")).toBe("作者采纳内容");
    expect(memoryTagLabel("unknown_machine_code")).toBeNull();
    expect(
      visibleMemoryTags([
        "candidate:1",
        "adopted_artifact",
        "硬规则",
        "unknown_machine_code",
        "candidate_set:candidate_set:2",
      ]),
    ).toEqual(["作者采纳内容", "硬规则"]);
  });

  it("formats ISO timestamps to YYYY-MM-DD HH:mm without exposing ISO strings", () => {
    const formatted = formatMemoryTime("2026-05-18T12:05:00Z");
    expect(formatted).toMatch(/^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$/);
    expect(formatted).not.toContain("T");
  });

  it("builds character detail rows without exposing raw accepted status", () => {
    const rows = archiveDetailRows({
      kind: "character",
      item: {
        id: "char-1",
        name: "林澈",
        aliases: ["阿澈"],
        role: "前企业安全员",
        narrative_role: "PROTAGONIST",
        summary: "前企业安全员",
        status: "ACCEPTED",
        updated_at: "2026-05-18T12:00:00Z",
      },
    });

    expect(
      archiveDetailTitle({
        kind: "character",
        item: {
          id: "char-1",
          name: "林澈",
          aliases: [],
          role: null,
          narrative_role: null,
          summary: null,
        },
      }),
    ).toBe("林澈");
    expect(rows).toEqual(
      expect.arrayContaining([
        { label: "叙事角色", value: "主角" },
        { label: "身份", value: "前企业安全员" },
        { label: "别名", value: "阿澈" },
        { label: "状态", value: "已采纳" },
      ]),
    );
  });

  it("builds memory detail rows from confirmed recallable archive data", () => {
    const detail = {
      kind: "memory" as const,
      item: {
        id: "mem-1",
        content: "灵能不能治愈记忆损伤",
        summary: "灵能的硬规则",
        type: "WORLD_RULE",
        scope: "WORK",
        status: "CONFIRMED",
        source_type: "AUTHOR_CONFIRMED",
        tags: ["硬规则", "candidate_set:turn-1"],
        weight: 0.75,
        confidence: 0.8,
        locked: true,
        recallable: true,
        reference_count: 2,
        version: 3,
        created_at: "2026-05-18T10:00:00Z",
        updated_at: "2026-05-18T12:00:00Z",
      },
    };

    expect(archiveDetailTitle(detail)).toBe("灵能不能治愈记忆损伤");
    expect(archiveDetailSummary(detail)).toBe("灵能的硬规则");
    const rows = archiveDetailRows(detail);
    expect(rows).toEqual(
      expect.arrayContaining([
        { label: "状态", value: "已确认" },
        { label: "类型", value: "世界观规则" },
        { label: "范围", value: "整部作品" },
        { label: "来源类型", value: "作者确认" },
        { label: "召回", value: "可召回" },
        { label: "标签", value: "硬规则" },
        { label: "保护", value: "已锁定" },
      ]),
    );
    expect(JSON.stringify(rows)).not.toContain("candidate_set:");
    expect(JSON.stringify(rows)).not.toContain("2026-05-18T");
  });

  it("does not duplicate memory content as a summary", () => {
    const detail = {
      kind: "memory" as const,
      item: {
        id: "mem-2",
        content: "林澈背后的旧伤",
        summary: null,
        type: "FORESHADOWING",
        tags: [],
      },
    };

    expect(archiveDetailTitle(detail)).toBe("林澈背后的旧伤");
    expect(archiveDetailSummary(detail)).toBeNull();
  });

  it("maps reference log scenes and internal dialogue recall reasons to author-visible copy", () => {
    expect(memoryReferenceSceneLabel("memory_lifecycle")).toBe("治理动作");
    expect(memoryReferenceSceneLabel("dialogue_context")).toBe("对话引用");
    expect(memoryReferenceSceneLabel("custom_internal_scene")).toBe("引用记录");

    expect(memoryReferenceReasonLabel("dialogue context recall")).toBe("对话上下文召回");
    expect(memoryReferenceReasonLabel("dialogue recall matched author input: 灵源矿区")).toBe(
      "对话匹配：「灵源矿区」",
    );
    expect(memoryReferenceReasonLabel("续写第3章时引用了世界观规则")).toBe(
      "续写第3章时引用了世界观规则",
    );
    expect(memoryReferenceReasonLabel("")).toBe("未记录说明");
  });
});
