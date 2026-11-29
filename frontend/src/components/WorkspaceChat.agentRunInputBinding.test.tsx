// Design: docs/design/ui/46-state-and-feedback.md §9.7（AgentRun 停等/输入归属）
// B31 §6.2 Q02/Q05：主输入不能确定性 steer 时必须显示可见提示；多 live run 歧义时
// 提供真实任务选择入口；可 steer 时显示「将发给」目标。不新增隐藏 hook/testid。
import React from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";

import {
  buildAgentRunInputPresentation,
  decideAgentRunInputRoute,
} from "../lib/agentRunInputRouting";
import type { AgentRunStateData } from "../lib/socket";
import { AgentRunInputRoutingAids } from "./WorkspaceChat";

function run(
  runId: string,
  status: string,
  overrides: Partial<AgentRunStateData> = {},
): AgentRunStateData {
  return {
    run_id: runId,
    run_mode: "bounded",
    status,
    phase: "executing",
    runtime_live: true,
    goal: { text: `目标 ${runId}`, version: 1 },
    ...overrides,
  };
}

function renderAids(
  runs: AgentRunStateData[],
  options: { focusedRunId?: string | null; openQuestionRunIds?: string[] } = {},
): string {
  const decision = decideAgentRunInputRoute({
    runs,
    focusedRunId: options.focusedRunId ?? null,
    openQuestionRunIds: options.openQuestionRunIds ?? [],
  });
  const presentation = buildAgentRunInputPresentation(decision, runs);
  return renderToStaticMarkup(
    React.createElement(AgentRunInputRoutingAids, {
      presentation,
      onSelectRun: () => undefined,
    }),
  );
}

describe("WorkspaceChat 主输入归属提示（B31 CP1）", () => {
  it("单 live run 可 steer 时沿用现有「调整当前任务」提示", () => {
    const html = renderAids([run("run-only", "awaiting_author")]);

    expect(html).toContain("调整当前任务");
    expect(html).toContain("将发给：「目标 run-only」");
    expect(html).not.toContain("下方输入会作为新请求发送");
  });

  it("双 live run 歧义时不 steer：显示可见提示与真实任务选择入口", () => {
    const html = renderAids([run("run-a", "running"), run("run-b", "awaiting_author")]);

    expect(html).toContain("当前有多个任务在进行");
    expect(html).toContain("下方输入会作为新请求发送");
    expect(html).toContain('role="status"');
    expect(html).toContain('role="group"');
    expect(html).toContain("选择要继续的任务");
    expect(html).toContain("目标 run-a");
    expect(html).toContain("目标 run-b");
    expect(html).not.toContain("将应用到当前创作");
  });

  it("选择一个未答问题后仍能切换到另一个真实问题，不恢复卡片回复入口", () => {
    const html = renderAids([run("run-a", "awaiting_author"), run("run-b", "awaiting_author")], {
      openQuestionRunIds: ["run-a", "run-b"],
      focusedRunId: "run-a",
    });
    expect(html).toContain("选择要继续的任务");
    expect(html).toContain("目标 run-a");
    expect(html).toContain("目标 run-b");
    expect(html).not.toContain("回复此问题");
  });

  it("未知运行只提示状态确认，不授予调整入口", () => {
    const html = renderAids([run("run-unknown", "awaiting_author", { runtime_live: null })]);
    expect(html).toContain("正在确认任务状态");
    expect(html).toContain("开启新讨论");
    expect(html).not.toContain("调整当前任务");
  });

  it("没有 live run 时不渲染提示（普通 composer 不被打扰）", () => {
    const html = renderAids([run("run-done", "completed")]);

    expect(html).toBe("");
  });
});
