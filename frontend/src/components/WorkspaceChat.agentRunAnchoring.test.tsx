// Design: docs/design/ui/46-state-and-feedback.md §9.8 (action-triggered AgentRun anchoring)
// Prototype: novel-studio.pen → 46§9.8-quality-revision-running (EYiyl)
import { describe, expect, it } from "vitest";

import {
  agentRunDockRenderMode,
  mergeAgentRunRuntimeState,
  messageAnchorsAgentRun,
  selectAgentRunActivitySummary,
  shouldHydrateStandaloneAgentRun,
  runActivityTailIndex,
  shouldRenderRecoverableAgentRunDock,
  shouldRenderStandaloneAgentRunStatus,
  shouldRenderUserAgentRunPlaceholder,
  standaloneAgentRunActivityTurn,
  stateFromTurnResult,
  upsertAssistantTurnResultMessage,
  type AgentRunAnchorMessage,
} from "../lib/agentRunAnchoring";
import { decideAgentRunInputRoute } from "../lib/agentRunInputRouting";
import { type TurnResult } from "./WorkspaceChat";
import type { AgentRunStateData } from "../lib/socket";

function turnResult(attrs: Partial<TurnResult>): TurnResult {
  return {
    schema_version: "3.0-draft",
    turn_id: "turn_result",
    phase: "completed",
    status: "completed",
    next_action: "continue",
    assistant_message: { text: "完成回应" },
    produced_at: "2026-07-01T00:00:00Z",
    ...attrs,
  };
}

describe("WorkspaceChat AgentRun message anchoring", () => {
  it.each(["status", "phase"] as const)(
    "keeps business delivery separate when runtime %s is absent",
    (missing) => {
      const summary: NonNullable<TurnResult["agent_run"]> = {
        run_id: "run-maintenance",
        run_mode: "bounded",
        status: "running",
        phase: "executing",
      };
      delete summary[missing];
      const reply = turnResult({ agent_run: summary });

      expect(stateFromTurnResult(reply)).toBeNull();
      expect(reply.assistant_message?.text).toBe("完成回应");
    },
  );

  it("keeps a delivered business reply running until a real terminal snapshot arrives", () => {
    const current = stateFromTurnResult(
      turnResult({
        agent_run: {
          run_id: "run-maintenance",
          run_mode: "bounded",
          status: "running",
          phase: "executing",
        },
      }),
    );
    expect(current).toMatchObject({ status: "running", phase: "executing" });
    const terminal = stateFromTurnResult(
      turnResult({
        agent_run: {
          run_id: "run-maintenance",
          run_mode: "bounded",
          status: "completed",
          phase: "stopped",
        },
      }),
    );
    expect(terminal).toMatchObject({ status: "completed", phase: "stopped" });
    expect(mergeAgentRunRuntimeState(terminal!, current!)).toEqual(terminal);
  });

  it("does not hydrate a persisted parent TurnResult with a different child AgentRun", () => {
    const childRun = {
      run_id: "run_revision_child",
      trigger: { kind: "author_action", action_type: "revise_from_findings" },
    };

    expect(selectAgentRunActivitySummary([childRun], "run_original_draft")).toBeNull();
    expect(selectAgentRunActivitySummary([childRun], null)).toBe(childRun);
  });

  it("inserts a late AgentRun assistant result after its parent user turn", () => {
    const messages: AgentRunAnchorMessage<TurnResult>[] = [
      { role: "user", text: "第一条请求", turnId: "turn_parent_1", agentRunId: "run_1" },
      { role: "user", text: "第二条请求", turnId: "turn_parent_2", agentRunId: "run_2" },
    ];

    const result = turnResult({
      turn_id: "turn_parent_1:agent:2",
      assistant_message: { text: "第一条完成" },
      agent_run: {
        run_id: "run_1",
        run_mode: "bounded",
        parent_turn_ref: "turn_parent_1",
        profile_ref: "plot_outline_with_context_v1",
        status: "completed",
      },
    });

    expect(upsertAssistantTurnResultMessage(messages, result)).toEqual([
      messages[0],
      {
        role: "assistant",
        text: "第一条完成",
        turnId: "turn_parent_1:agent:2",
        agentRunId: "run_1",
        turnResult: result,
      },
      messages[1],
    ]);
  });

  it("inserts an author-action child turn after the parent turn's assistant message, not between user and assistant", () => {
    // stage 2026-07-05 事故回归：choose_candidate 成功子 turn 曾被插到
    // 「用户消息与候选卡之间」，落在长卡片上方视野外，作者以为没有反应。
    const cardsTurn = turnResult({
      turn_id: "turn_parent_1",
      assistant_message: { text: "这里是可讨论方向卡片" },
    });
    const messages: AgentRunAnchorMessage<TurnResult>[] = [
      { role: "user", text: "聊聊开篇", turnId: "turn_parent_1" },
      {
        role: "assistant",
        text: "这里是可讨论方向卡片",
        turnId: "turn_parent_1",
        turnResult: cardsTurn,
      },
    ];

    const child = turnResult({
      turn_id: "turn_child_1",
      parent_turn_id: "turn_parent_1",
      assistant_message: { text: "已将「从高冲突场景切入」设为后续创作方向" },
    });

    const next = upsertAssistantTurnResultMessage(messages, child);
    expect(next.map((message) => message.text)).toEqual([
      "聊聊开篇",
      "这里是可讨论方向卡片",
      "已将「从高冲突场景切入」设为后续创作方向",
    ]);
  });

  it("keeps sibling author-action children in arrival order after the parent turn", () => {
    const cardsTurn = turnResult({
      turn_id: "turn_parent_1",
      assistant_message: { text: "候选卡" },
    });
    const firstChild = turnResult({
      turn_id: "turn_child_1",
      parent_turn_id: "turn_parent_1",
      assistant_message: { text: "已设方向一" },
    });
    const messages: AgentRunAnchorMessage<TurnResult>[] = [
      { role: "user", text: "聊聊开篇", turnId: "turn_parent_1" },
      { role: "assistant", text: "候选卡", turnId: "turn_parent_1", turnResult: cardsTurn },
      {
        role: "assistant",
        text: "已设方向一",
        turnId: "turn_child_1",
        turnResult: firstChild,
      },
    ];

    const secondChild = turnResult({
      turn_id: "turn_child_2",
      parent_turn_id: "turn_parent_1",
      assistant_message: { text: "已设方向二" },
    });

    const next = upsertAssistantTurnResultMessage(messages, secondChild);
    expect(next.map((message) => message.text)).toEqual([
      "聊聊开篇",
      "候选卡",
      "已设方向一",
      "已设方向二",
    ]);
  });

  it("keeps the earlier committed response and anchors a new goal version after its steering input", () => {
    const awaitingResult = turnResult({
      turn_id: "turn_parent_resume:agent:2",
      interaction_id: "row-resume-v1",
      session_id: "session-resume",
      phase: "awaiting_author",
      status: "needs_clarification",
      assistant_message: { text: "请补充具体扩写方向。" },
      agent_run: {
        run_id: "run_resume",
        run_mode: "bounded",
        parent_turn_ref: "turn_parent_resume",
        profile_ref: "judgment_loop_v1",
        status: "awaiting_author",
      },
    });
    const messages: AgentRunAnchorMessage<TurnResult>[] = [
      {
        role: "user",
        text: "第一章字数太少了",
        turnId: "turn_parent_resume",
        agentRunId: "run_resume",
      },
      {
        role: "assistant",
        text: "请补充具体扩写方向。",
        turnId: awaitingResult.turn_id,
        agentRunId: "run_resume",
        turnResult: awaitingResult,
      },
      {
        role: "user",
        text: "直接扩写，保持情节不变",
        clientMessageId: "local-resume-steer",
        agentRunId: "run_resume",
      },
    ];
    const completedResult = turnResult({
      turn_id: awaitingResult.turn_id,
      interaction_id: "row-resume-v2",
      session_id: "session-resume",
      assistant_message: { text: "已按你的要求完成扩写。" },
      agent_run: {
        run_id: "run_resume",
        run_mode: "bounded",
        parent_turn_ref: "turn_parent_resume",
        profile_ref: "prose_drafting_with_quality_v1",
        status: "completed",
      },
    });

    expect(
      upsertAssistantTurnResultMessage(messages, completedResult).map((message) => message.text),
    ).toEqual([
      "第一章字数太少了",
      "请补充具体扩写方向。",
      "直接扩写，保持情节不变",
      "已按你的要求完成扩写。",
    ]);
  });

  it("anchors a running AgentRun to the user message that received its fast ack", () => {
    const message: AgentRunAnchorMessage<TurnResult> = {
      role: "user",
      text: "更新角色状态",
      turnId: "turn_parent_3",
      agentRunId: "run_3",
    };
    const run: AgentRunStateData = {
      run_id: "run_3",
      run_mode: "bounded",
      status: "running",
      phase: "executing",
      parent_turn_ref: "turn_parent_3",
    };

    expect(messageAnchorsAgentRun(message, run)).toBe(true);
  });

  it("anchors an author-action AgentRun to its source assistant turn", () => {
    const sourceTurn = turnResult({
      turn_id: "turn_quality_1",
      assistant_message: { text: "正文草稿与质量复核" },
    });
    const message: AgentRunAnchorMessage<TurnResult> = {
      role: "assistant",
      text: "正文草稿与质量复核",
      turnId: sourceTurn.turn_id,
      turnResult: sourceTurn,
    };
    const run: AgentRunStateData = {
      run_id: "run_revision_1",
      run_mode: "bounded",
      status: "running",
      phase: "executing",
      parent_turn_ref: "turn_quality_1",
      trigger: {
        kind: "author_action",
        action_type: "revise_from_findings",
        source_turn_ref: "turn_quality_1",
        source_surface_ref: "quality_review:turn_quality_1",
      },
    };

    expect(messageAnchorsAgentRun(message, run)).toBe(true);
  });

  it("keeps an immediate visible placeholder after fast ack before run state arrives", () => {
    const message: AgentRunAnchorMessage<TurnResult> = {
      role: "user",
      text: "下一步可以做什么",
      turnId: "turn_parent_6",
      agentRunId: "run_6",
    };

    expect(
      shouldRenderUserAgentRunPlaceholder(message, {
        anchoredRun: null,
        agentRunIdsRenderedInTurns: new Set(),
        hasPendingAnchor: false,
      }),
    ).toBe(true);
  });

  it("does not keep the placeholder after the assistant turn renders the same run", () => {
    const message: AgentRunAnchorMessage<TurnResult> = {
      role: "user",
      text: "下一步可以做什么",
      turnId: "turn_parent_7",
      agentRunId: "run_7",
    };

    expect(
      shouldRenderUserAgentRunPlaceholder(message, {
        anchoredRun: null,
        agentRunIdsRenderedInTurns: new Set(["run_7"]),
        hasPendingAnchor: false,
      }),
    ).toBe(false);
  });

  it("renders an anchored active run under the latest user message even if an older turn already rendered it", () => {
    const run: AgentRunStateData = {
      run_id: "run_11",
      run_mode: "bounded",
      status: "running",
      phase: "executing",
      parent_turn_ref: "turn_parent_11",
    };

    expect(
      runActivityTailIndex(
        [
          {
            role: "assistant",
            text: "早先交付",
            turnResult: turnResult({ agent_run: { run_id: run.run_id } }),
          },
          { role: "user", text: "继续调整", agentRunId: run.run_id },
        ],
        run,
      ),
    ).toBe(1);
  });

  it("keeps an anchored completed run under the latest user message as the current position anchor", () => {
    const run: AgentRunStateData = {
      run_id: "run_12",
      run_mode: "bounded",
      status: "completed",
      phase: "completed",
      parent_turn_ref: "turn_parent_12",
    };

    expect(
      runActivityTailIndex(
        [
          {
            role: "assistant",
            text: "早先交付",
            turnResult: turnResult({ agent_run: { run_id: run.run_id } }),
          },
          { role: "user", text: "最新位置", agentRunId: run.run_id },
        ],
        run,
      ),
    ).toBe(1);
  });

  it("does not duplicate an anchored completed run under an older user message", () => {
    const run: AgentRunStateData = {
      run_id: "run_13",
      run_mode: "bounded",
      status: "completed",
      phase: "completed",
      parent_turn_ref: "turn_parent_13",
    };

    expect(
      runActivityTailIndex(
        [
          { role: "user", text: "开始创作", turnId: run.parent_turn_ref },
          {
            role: "assistant",
            text: "第一次交付",
            turnResult: turnResult({ agent_run: { run_id: run.run_id } }),
          },
          {
            role: "assistant",
            text: "第二次交付",
            turnResult: turnResult({ agent_run: { run_id: run.run_id } }),
          },
          {
            role: "assistant",
            text: "无关运行",
            turnResult: turnResult({ agent_run: { run_id: "other" } }),
          },
        ],
        run,
      ),
    ).toBe(2);
  });

  it("renders the current active run at the bottom when the latest user message is not its anchor", () => {
    const run: AgentRunStateData = {
      run_id: "run_8",
      run_mode: "bounded",
      status: "running",
      phase: "executing",
      parent_turn_ref: "turn_parent_8",
    };
    const latestMessage: AgentRunAnchorMessage<TurnResult> = {
      role: "user",
      text: "继续聊这个方向",
      turnId: "turn_followup_8",
    };

    expect(
      shouldRenderStandaloneAgentRunStatus(run, latestMessage, {
        agentRunIdsRenderedInTurns: new Set(),
        hasMessageAnchor: true,
      }),
    ).toBe(true);
  });

  it("still renders the active run at the bottom when the same run was rendered in an older turn", () => {
    const run: AgentRunStateData = {
      run_id: "run_10",
      run_mode: "bounded",
      status: "awaiting_author",
      phase: "interrupted",
      parent_turn_ref: "turn_parent_10",
    };
    const latestMessage: AgentRunAnchorMessage<TurnResult> = {
      role: "user",
      text: "继续聊这个方向",
      turnId: "turn_followup_10",
    };

    expect(
      shouldRenderStandaloneAgentRunStatus(run, latestMessage, {
        agentRunIdsRenderedInTurns: new Set(["run_10"]),
        hasMessageAnchor: true,
      }),
    ).toBe(true);
  });

  it("does not duplicate a completed run at the bottom when it already has an older anchor", () => {
    const run: AgentRunStateData = {
      run_id: "run_9",
      run_mode: "bounded",
      status: "completed",
      phase: "completed",
      parent_turn_ref: "turn_parent_9",
    };
    const latestMessage: AgentRunAnchorMessage<TurnResult> = {
      role: "user",
      text: "继续聊这个方向",
      turnId: "turn_followup_9",
    };

    expect(
      shouldRenderStandaloneAgentRunStatus(run, latestMessage, {
        agentRunIdsRenderedInTurns: new Set(),
        hasMessageAnchor: true,
      }),
    ).toBe(false);
  });

  it("treats a turn_result terminal state as authoritative for later input routing", () => {
    const acknowledgedRun: AgentRunStateData = {
      run_id: "run_4",
      run_mode: "bounded",
      status: "running",
      phase: "executing",
      parent_turn_ref: "turn_parent_4",
    };
    const completedFromTurnResult: AgentRunStateData = {
      ...acknowledgedRun,
      status: "completed",
      phase: "completed",
    };

    const merged = mergeAgentRunRuntimeState(acknowledgedRun, completedFromTurnResult);

    expect(merged.status).toBe("completed");
    // B31 CP3：旧 latestAgentRun 路由已移除；终态 merged run 由确定性路由裁决为
    // 不 steer（按新请求 user_message）。
    expect(decideAgentRunInputRoute({ runs: [merged] }).route).toBe("user_message");
    expect(
      decideAgentRunInputRoute({
        runs: [merged],
      }).reason,
    ).toBe("no_active_run");
  });

  it("does not let delayed running state reopen a completed AgentRun", () => {
    const completedRun: AgentRunStateData = {
      run_id: "run_5",
      run_mode: "bounded",
      status: "completed",
      phase: "completed",
      parent_turn_ref: "turn_parent_5",
    };
    const delayedRunningState: AgentRunStateData = {
      ...completedRun,
      status: "running",
      phase: "executing",
    };

    expect(mergeAgentRunRuntimeState(completedRun, delayedRunningState)).toEqual(completedRun);
  });
});

it("同回合存在历史与当前回复时，回执更新对应持久记录，不复制引导结果", () => {
  const waiting = {
    turn_id: "parent",
    interaction_id: "row-waiting",
    session_id: "session",
    assistant_message: { text: "请补充" },
    agent_run: { run_id: "run", parent_turn_ref: "parent" },
  };
  const completed = {
    ...waiting,
    interaction_id: "row-completed",
    assistant_message: { text: "已处理" },
  };
  const messages = [
    { role: "user" as const, turnId: "parent", text: "请继续" },
    { role: "assistant" as const, turnResult: waiting, text: "请补充" },
    { role: "user" as const, agentRunId: "run", text: "补充方向" },
    { role: "assistant" as const, turnResult: completed, text: "已处理" },
  ];
  const replayed = upsertAssistantTurnResultMessage(messages, completed);
  expect(replayed.map((message) => message.text)).toEqual([
    "请继续",
    "请补充",
    "补充方向",
    "已处理",
  ]);
});

it("keeps distinct committed identities even with identical text and turn, and never moves an older replay", () => {
  const first = {
    interaction_id: "row-v1",
    session_id: "session",
    turn_id: "parent",
    assistant_message: { text: "相同正文" },
    agent_run: { run_id: "run", parent_turn_ref: "parent" },
  };
  const second = { ...first, interaction_id: "row-v2" };
  const messages: AgentRunAnchorMessage<typeof first>[] = [
    { role: "user", turnId: "parent", text: "原始输入" },
    {
      role: "assistant",
      interactionId: first.interaction_id,
      sessionId: first.session_id,
      turnResult: first,
      text: "相同正文",
    },
    { role: "user", clientMessageId: "steer", agentRunId: "run", text: "继续" },
  ];
  const delivered = upsertAssistantTurnResultMessage(messages, second);
  expect(delivered.map((message) => message.interactionId)).toEqual([
    undefined,
    "row-v1",
    undefined,
    "row-v2",
  ]);
  const replay = upsertAssistantTurnResultMessage(delivered, {
    ...first,
    assistant_message: { text: "旧结果更新" },
  });
  expect(replay.map((message) => message.text)).toEqual([
    "原始输入",
    "旧结果更新",
    "继续",
    "相同正文",
  ]);
  expect(upsertAssistantTurnResultMessage(replay, second)).toEqual(replay);
});

// B23 CP4：死 bounded run 在首次 join 收口后是 failed + runtime_live=false；
// 「原任务已失效 / 重新发起任务」是该 run 唯一出口，不能因终态而消失。
describe("B23 CP4 AgentRun control dock render mode for dead bounded runs", () => {
  it("renders the expired dock for a reaped dead bounded run that is already terminal failed", () => {
    const run = { status: "failed", run_mode: "bounded", runtime_live: false };

    expect(shouldRenderRecoverableAgentRunDock(run)).toBe(true);
    expect(agentRunDockRenderMode(run, false)).toBe("recovery");
  });

  it("keeps live runs on the active dock and never flags them expired", () => {
    for (const status of ["running", "pausing", "paused", "awaiting_author"]) {
      const run = { status, run_mode: "bounded", runtime_live: true };

      expect(shouldRenderRecoverableAgentRunDock(run)).toBe(false);
      expect(agentRunDockRenderMode(run, true)).toBe("active");
    }
  });

  it("does not reserve the expired dock for normally finished bounded runs", () => {
    expect(agentRunDockRenderMode({ status: "completed", run_mode: "bounded" }, false)).toBe(
      "none",
    );
    expect(agentRunDockRenderMode({ status: "cancelled", run_mode: "bounded" }, false)).toBe(
      "none",
    );
    expect(
      agentRunDockRenderMode(
        { status: "completed", run_mode: "bounded", runtime_live: true },
        false,
      ),
    ).toBe("none");
  });

  it("renders the recovery dock for non-terminal dead durable runs (checkpoint exit)", () => {
    const durableDead = { status: "awaiting_author", run_mode: "durable", runtime_live: false };

    // 审核 P1-5：durable dead 刷新后必须仍有恢复出口（从检查点重新发起），不能只留事实视图。
    expect(shouldRenderRecoverableAgentRunDock(durableDead)).toBe(true);
    expect(agentRunDockRenderMode(durableDead, false)).toBe("recovery");
    // 有活动 run 时活动态坞优先（恢复坞只在无活动 run 时出现）。
    expect(agentRunDockRenderMode(durableDead, true)).toBe("active");
    // 终态 durable run 不再产生待解释停等，不渲染恢复坞。
    expect(agentRunDockRenderMode({ ...durableDead, status: "failed" }, false)).toBe("none");
  });

  it("does not render the expired dock for unknown-liveness historical snapshots", () => {
    expect(
      shouldRenderRecoverableAgentRunDock({ status: "awaiting_author", run_mode: "bounded" }),
    ).toBe(false);
    expect(agentRunDockRenderMode(null, false)).toBe("none");
    expect(agentRunDockRenderMode(undefined, false)).toBe("none");
  });
});

// B23 CP1 补口：judgment_plan 纯只读计划耗尽停在 awaiting_author 时不产 TurnResult。
// 刷新后没有任何消息触发 turn_result 补水，必须用 run.parent_turn_ref 从持久化
// activity 补 events，否则活动行回落兜底句（CP1 不变式①「刷新后理由不丢」）。
describe("B23 CP1 standalone AgentRun activity hydration selection", () => {
  function turnResultWithRun(runId: string) {
    return { turn_id: `turn_${runId}`, agent_run: { run_id: runId } };
  }

  it("hydrates an awaiting_author standalone run that has no matching TurnResult", () => {
    const run = { run_id: "run_plan", status: "awaiting_author", parent_turn_ref: "turn_parent" };
    const messages = [{ role: "user" as const, text: "按这个方向继续", turnId: "turn_parent" }];

    expect(shouldHydrateStandaloneAgentRun(run, messages)).toBe(true);
    expect(standaloneAgentRunActivityTurn(run)).toBe("turn_parent");
  });

  it("does not hydrate when the transcript already carries the same run's TurnResult", () => {
    const run = { run_id: "run_plan", status: "awaiting_author", parent_turn_ref: "turn_parent" };
    const messages = [
      {
        role: "assistant" as const,
        text: "等待你的回复",
        turnResult: turnResultWithRun("run_plan"),
      },
    ];

    expect(shouldHydrateStandaloneAgentRun(run, messages)).toBe(false);
  });

  it("does not treat another run's TurnResult as a matching anchor", () => {
    const run = { run_id: "run_plan", status: "awaiting_author", parent_turn_ref: "turn_parent" };
    const messages = [
      {
        role: "assistant" as const,
        text: "上一轮的回复",
        turnResult: turnResultWithRun("run_previous"),
      },
    ];

    expect(shouldHydrateStandaloneAgentRun(run, messages)).toBe(true);
  });

  it("skips terminal runs that no longer carry a pending awaiting reason", () => {
    for (const status of ["completed", "cancelled", "failed"]) {
      expect(
        shouldHydrateStandaloneAgentRun(
          { run_id: "run_terminal", status, parent_turn_ref: "turn_parent" },
          [],
        ),
      ).toBe(false);
    }
  });

  it("hydrates the other non-terminal standalone statuses", () => {
    for (const status of ["created", "running", "pausing", "paused"]) {
      expect(
        shouldHydrateStandaloneAgentRun(
          { run_id: "run_active", status, parent_turn_ref: "turn_parent" },
          [],
        ),
      ).toBe(true);
    }
  });

  it("skips runs without a parent turn ref and never throws on missing input", () => {
    expect(
      shouldHydrateStandaloneAgentRun({ run_id: "run_no_parent", status: "awaiting_author" }, []),
    ).toBe(false);
    expect(
      shouldHydrateStandaloneAgentRun(
        { run_id: "run_blank_parent", status: "awaiting_author", parent_turn_ref: " " },
        [],
      ),
    ).toBe(false);
    expect(shouldHydrateStandaloneAgentRun(null, [])).toBe(false);
    expect(standaloneAgentRunActivityTurn(null)).toBeNull();
    expect(standaloneAgentRunActivityTurn(undefined)).toBeNull();
  });
});
