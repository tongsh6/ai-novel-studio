import { describe, expect, it } from "vitest";

import {
  buildAgentRunInputPresentation,
  decideAgentRunInputRoute,
  deriveAgentRunInputMode,
  findCurrentOpenAuthorQuestion,
  openQuestionRunIdsForRuns,
  prepareArchiveGoalDraft,
  currentComposerChoice,
  chooseComposerExecution,
  composerDraftForScope,
  updateComposerDraft,
  restoreUnsentComposerDraft,
  selectActiveAgentRun,
} from "../agentRunInputRouting";
import type { AgentRunStateData } from "../socket";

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

function questionResult(runId: string, status: string, goalVersion: number | null, turnId: string) {
  return {
    turn_id: turnId,
    author_question: { run_id: runId, status, goal_version: goalVersion },
  };
}

describe("selectActiveAgentRun (B31 §6.2 Q01)", () => {
  it("优先选择唯一 open question 所属 run，而非 Map 末位的 run", () => {
    const planRun = run("run-plan", "awaiting_author");
    const questionRun = run("run-question", "awaiting_author");
    // 调用方传入顺序刻意把 plan 放最后（模拟旧 visibleAgentRunMap 插入序）。
    const selection = selectActiveAgentRun({
      runs: [questionRun, planRun],
      openQuestionRunIds: ["run-question"],
    });

    expect(selection.source).toBe("open_question");
    expect(selection.run?.run_id).toBe("run-question");
  });

  it("多个 open question 时不再猜，交给 focused/后续选择", () => {
    const selection = selectActiveAgentRun({
      runs: [run("run-a", "awaiting_author"), run("run-b", "awaiting_author")],
      openQuestionRunIds: ["run-a", "run-b"],
    });

    expect(selection.run).toBeNull();
    expect(selection.source).toBe("ambiguous");
  });

  it("多个真实未答问题只能显式选择目标，最近事件不能代替作者选择", () => {
    const runs = [run("run-a", "awaiting_author"), run("run-b", "awaiting_author")];
    const inputs = { runs, openQuestionRunIds: ["run-a", "run-b"], lastEventAt: { "run-b": 200 } };
    expect(selectActiveAgentRun(inputs).run).toBeNull();
    const decision = decideAgentRunInputRoute({ ...inputs, focusedRunId: "run-a" });
    expect(decision.run?.run_id).toBe("run-a");
    const presentation = buildAgentRunInputPresentation(decision, runs);
    expect(presentation.showRunSelector).toBe(true);
    expect(presentation.selectorRuns.map((item) => item.run_id)).toEqual(["run-a", "run-b"]);
    expect(deriveAgentRunInputMode(decision, presentation)).toEqual({
      mode: "answer_question",
      questionRunId: "run-a",
    });
  });

  it("focusedRunId 优先于最近活动与唯一 steerable", () => {
    const selection = selectActiveAgentRun({
      runs: [run("run-a", "running"), run("run-b", "awaiting_author")],
      focusedRunId: "run-a",
      lastEventAt: { "run-b": 200, "run-a": 100 },
    });

    expect(selection.source).toBe("focused");
    expect(selection.run?.run_id).toBe("run-a");
  });

  it("最近语义活动（agent_event/turn_result 时间）唯一时选择它", () => {
    const selection = selectActiveAgentRun({
      runs: [run("run-a", "running"), run("run-b", "paused")],
      lastEventAt: { "run-a": 100, "run-b": 300 },
    });

    expect(selection.source).toBe("recent");
    expect(selection.run?.run_id).toBe("run-b");
  });

  it("最近活动并列时继续回退，最终以唯一 steerable 决定", () => {
    const selection = selectActiveAgentRun({
      runs: [run("run-a", "running")],
      lastEventAt: { "run-a": 300 },
    });

    expect(selection.source).toBe("recent");
    expect(selection.run?.run_id).toBe("run-a");

    const singleSteerable = selectActiveAgentRun({
      runs: [run("run-only", "awaiting_author")],
    });
    expect(singleSteerable.source).toBe("unique_steerable");
    expect(singleSteerable.run?.run_id).toBe("run-only");
  });

  it("多 live run 无 open question/focus/活动时返回 ambiguous，不按到达序猜", () => {
    const selection = selectActiveAgentRun({
      runs: [run("run-a", "running"), run("run-b", "awaiting_author")],
    });

    expect(selection.run).toBeNull();
    expect(selection.source).toBe("ambiguous");
    expect(selection.candidateRunIds).toEqual(["run-a", "run-b"]);
  });

  it("未确认存活或目标版本缺失的运行不授予实时输入资格", () => {
    for (const current of [
      run("unknown", "running", { runtime_live: null }),
      run("missing", "running", { runtime_live: undefined }),
      run("missing-version", "running", { goal: undefined }),
    ]) {
      const decision = decideAgentRunInputRoute({ runs: [current] });
      expect(decision.route).not.toBe("steer");
      expect(buildAgentRunInputPresentation(decision, [current]).canSteer).toBe(false);
    }
  });

  it("忽略 terminal 与 runtime 失活 run", () => {
    const selection = selectActiveAgentRun({
      runs: [
        run("run-terminal", "completed"),
        run("run-dead", "awaiting_author", { runtime_live: false }),
        run("run-live", "paused"),
      ],
      openQuestionRunIds: ["run-dead"],
    });

    expect(selection.candidateRunIds).toEqual(["run-live"]);
    expect(selection.run?.run_id).toBe("run-live");
  });
});

describe("openQuestionRunIdsForRuns", () => {
  it("只保留 status=open 且 goal version 与 run 匹配的问题 run", () => {
    const runs = [
      run("run-v1", "awaiting_author", { goal: { text: "目标", version: 1 } }),
      run("run-v2", "awaiting_author", { goal: { text: "目标", version: 2 } }),
      run("run-closed", "completed"),
    ];
    const openIds = openQuestionRunIdsForRuns(runs, [
      { run_id: "run-v1", status: "open", goal_version: 1 },
      { run_id: "run-v2", status: "open", goal_version: 1 },
      { run_id: "run-closed", status: "open", goal_version: 1 },
      { run_id: "run-v2", status: "answered", goal_version: 2 },
    ]);

    expect(openIds).toEqual(["run-v1"]);
  });

  it("版本缺失的问题不授予回答资格", () => {
    const openIds = openQuestionRunIdsForRuns(
      [run("run-a", "awaiting_author", { goal: { text: "目标", version: 3 } })],
      [{ run_id: "run-a", status: "open", goal_version: null }],
    );

    expect(openIds).toEqual([]);
  });
});

describe("findCurrentOpenAuthorQuestion", () => {
  const currentRun = run("run-same", "awaiting_author", {
    goal: { text: "目标 run-same", version: 2 },
  });

  it("同一 run 的 v1 旧题与 v2 当前题并存时选当前版本", () => {
    const old = questionResult("run-same", "open", 1, "turn-v1");
    const current = questionResult("run-same", "open", 2, "turn-v2");

    const found = findCurrentOpenAuthorQuestion(currentRun, [[old], [current]]);

    expect(found?.turn_id).toBe("turn-v2");
  });

  it("旧消息缺版本时不能遮蔽 snapshot 中精确匹配的当前题", () => {
    const legacy = questionResult("run-same", "open", null, "turn-legacy");
    const current = questionResult("run-same", "open", 2, "turn-v2");

    const found = findCurrentOpenAuthorQuestion(currentRun, [[legacy], [current]]);

    expect(found?.turn_id).toBe("turn-v2");
  });

  it("只有旧版本题时返回 null", () => {
    const old = questionResult("run-same", "open", 1, "turn-v1");

    expect(findCurrentOpenAuthorQuestion(currentRun, [[old], []])).toBeNull();
  });

  it("不同 run 的题不参与当前 run 选题", () => {
    const other = questionResult("run-other", "open", 2, "turn-other");

    expect(findCurrentOpenAuthorQuestion(currentRun, [[other]])).toBeNull();
  });

  it("闭合题不被选中", () => {
    const answered = questionResult("run-same", "answered", 2, "turn-answered");

    expect(findCurrentOpenAuthorQuestion(currentRun, [[answered]])).toBeNull();
  });

  it("缺版本的历史问题不可作为当前回复目标", () => {
    const legacy = questionResult("run-same", "open", null, "turn-legacy");
    expect(findCurrentOpenAuthorQuestion(currentRun, [[legacy]])).toBeNull();
  });
});

describe("decideAgentRunInputRoute (B31 §6.2 Q02)", () => {
  it("唯一 active run 且无其它未答问题时才 plain steer", () => {
    const decision = decideAgentRunInputRoute({
      runs: [run("run-a", "running")],
      openQuestionRunIds: [],
    });

    expect(decision.route).toBe("steer");
    expect(decision.reason).toBe("active_run_unique");
    expect(decision.run?.run_id).toBe("run-a");
  });

  it("其它 run 有未答 open question 时主输入按新请求处理，不 steer", () => {
    const decision = decideAgentRunInputRoute({
      runs: [run("run-structure", "awaiting_author"), run("run-question", "awaiting_author")],
      openQuestionRunIds: ["run-question"],
    });

    expect(decision.route).toBe("user_message");
    expect(decision.reason).toBe("active_has_model_question");
    expect(decision.run?.run_id).toBe("run-question");
  });

  it("active run 自身有未答 open question 时主输入按新请求处理", () => {
    const decision = decideAgentRunInputRoute({
      runs: [run("run-question", "awaiting_author")],
      openQuestionRunIds: ["run-question"],
    });

    expect(decision.route).toBe("user_message");
    expect(decision.reason).toBe("active_has_model_question");
  });

  it("双 live run 无确定性 active run 时按新请求处理（歧义不 steer）", () => {
    const decision = decideAgentRunInputRoute({
      runs: [run("run-a", "running"), run("run-b", "awaiting_author")],
    });

    expect(decision.route).toBe("user_message");
    expect(decision.reason).toBe("ambiguous_live_runs");
    expect(decision.run).toBeNull();
  });

  it("focused run 解除歧义后恢复 plain steer", () => {
    const decision = decideAgentRunInputRoute({
      runs: [run("run-a", "running"), run("run-b", "awaiting_author")],
      focusedRunId: "run-b",
    });

    expect(decision.route).toBe("steer");
    expect(decision.run?.run_id).toBe("run-b");
  });

  it("任务选择只表达真实 run 归属，不因内部规划标志改变", () => {
    const runs = [run("run-a", "running")];
    expect(decideAgentRunInputRoute({ runs }).route).toBe("steer");
  });
});

describe("buildAgentRunInputPresentation (B31 §6.2 Q05)", () => {
  it("可 steer 且多 live run 时显示将发给哪个任务", () => {
    const runs = [run("run-a", "running"), run("run-b", "paused")];
    const decision = decideAgentRunInputRoute({ runs, focusedRunId: "run-b" });
    const presentation = buildAgentRunInputPresentation(decision, runs);

    expect(presentation.canSteer).toBe(true);
    expect(presentation.liveRunCount).toBe(2);
    expect(presentation.steerTargetGoalText).toBe("目标 run-b");
    expect(presentation.noticeKind).toBeNull();
  });

  it("歧义时显示可见提示与任务选择项", () => {
    const runs = [run("run-a", "running"), run("run-b", "awaiting_author")];
    const decision = decideAgentRunInputRoute({ runs });
    const presentation = buildAgentRunInputPresentation(decision, runs);

    expect(presentation.canSteer).toBe(false);
    expect(presentation.noticeKind).toBe("ambiguous");
    expect(presentation.showRunSelector).toBe(true);
    expect(presentation.selectorRuns.map((entry) => entry.run_id)).toEqual(["run-a", "run-b"]);
  });

  it("有未答问题时显示问题提示，不提供任务选择", () => {
    const runs = [run("run-structure", "awaiting_author"), run("run-question", "awaiting_author")];
    const decision = decideAgentRunInputRoute({
      runs,
      openQuestionRunIds: ["run-question"],
    });
    const presentation = buildAgentRunInputPresentation(decision, runs);

    expect(presentation.canSteer).toBe(false);
    expect(presentation.noticeKind).toBe("question");
    expect(presentation.showRunSelector).toBe(false);
  });
});

describe("deriveAgentRunInputMode（46 §9.7 等待即回答）", () => {
  const presentationFor = (
    decision: ReturnType<typeof decideAgentRunInputRoute>,
    runs: readonly AgentRunStateData[],
  ) => buildAgentRunInputPresentation(decision, runs);

  const decide = (
    runs: readonly AgentRunStateData[],
    openQuestionRunIds: string[] = [],
    focusedRunId: string | null = null,
  ) =>
    decideAgentRunInputRoute({
      runs,
      openQuestionRunIds,
      focusedRunId: focusedRunId,
      lastEventAt: {},
    });

  it("active run 有未答模型问题：主输入区接管为回答模式", () => {
    const runs = [run("run-question", "awaiting_author")];
    const decision = decide(runs, ["run-question"]);
    const mode = deriveAgentRunInputMode(decision, presentationFor(decision, runs));
    expect(mode).toEqual({ mode: "answer_question", questionRunId: "run-question" });
  });

  it("作者显式「开始新讨论」后：有未答问题也按新讨论处理", () => {
    const runs = [run("run-question", "awaiting_author")];
    const decision = decide(runs, ["run-question"]);
    const mode = deriveAgentRunInputMode(decision, presentationFor(decision, runs), {
      explicitNewDiscussion: true,
    });
    expect(mode).toEqual({ mode: "new_discussion", questionRunId: null });
  });

  it("唯一 open question 的 run 被选择器视为 active：主输入接管回答", () => {
    // 选择器优先选「持有唯一未答问题的 run」为 active（B31 §6.2 Q01），
    // 因此其它 run 的问题也会自然成为回答目标，而不是新讨论。
    const runs = [run("run-active", "running"), run("run-other", "awaiting_author")];
    const decision = decide(runs, ["run-other"], "run-active");
    expect(decision.reason).toBe("active_has_model_question");
    const mode = deriveAgentRunInputMode(decision, presentationFor(decision, runs));
    expect(mode).toEqual({ mode: "answer_question", questionRunId: "run-other" });
  });

  it("多个 run 同时有未答问题（歧义）：不接管主输入", () => {
    const runs = [run("run-a", "awaiting_author"), run("run-b", "awaiting_author")];
    const decision = decide(runs, ["run-a", "run-b"]);
    const mode = deriveAgentRunInputMode(decision, presentationFor(decision, runs));
    expect(mode.mode).toBe("new_discussion");
  });

  it("唯一可 steer 的 active run：输入即调整当前任务", () => {
    const runs = [run("run-running", "running")];
    const decision = decide(runs);
    const mode = deriveAgentRunInputMode(decision, presentationFor(decision, runs));
    expect(mode).toEqual({ mode: "steer", questionRunId: null });
  });

  it("作者显式提出新目标时不把输入变成活动任务的 steer", () => {
    const runs = [run("run-running", "running")];
    const decision = decide(runs);
    expect(
      deriveAgentRunInputMode(decision, presentationFor(decision, runs), {
        explicitNewDiscussion: true,
      }),
    ).toEqual({ mode: "new_discussion", questionRunId: null });
    expect(
      deriveAgentRunInputMode(decision, presentationFor(decision, runs), {
        explicitNewDiscussion: true,
        blocked: true,
      }),
    ).toEqual({ mode: "blocked", questionRunId: null });
  });

  it("无 active run：普通新讨论", () => {
    const runs: AgentRunStateData[] = [];
    const decision = decide(runs);
    const mode = deriveAgentRunInputMode(decision, presentationFor(decision, runs));
    expect(mode).toEqual({ mode: "new_discussion", questionRunId: null });
  });

  it("预算不足等阻塞语义：blocked 优先于其它模式", () => {
    const runs = [run("run-question", "awaiting_author")];
    const decision = decide(runs, ["run-question"]);
    const mode = deriveAgentRunInputMode(decision, presentationFor(decision, runs), {
      blocked: true,
    });
    expect(mode).toEqual({ mode: "blocked", questionRunId: null });
  });
});

describe("作者准备档案新目标（U3-B1）", () => {
  const scope = { workId: "work-1", sessionId: "session-1" };
  const starter = "我想设计一个角色";

  it("空输入只准备可编辑的新目标", () => {
    expect(prepareArchiveGoalDraft("", starter, scope, null)).toEqual({
      text: starter,
      choice: { ...scope, explicitNewDiscussion: true, preservedDraft: false },
    });
  });

  it("原草稿逐字节保留，且不切换到新讨论", () => {
    const authored = "  回答当前问题：\r\n保留原话。 ";
    expect(prepareArchiveGoalDraft(authored, starter, scope, null)).toEqual({
      text: authored,
      choice: { ...scope, explicitNewDiscussion: false, preservedDraft: "archive" },
    });
  });

  it("重复准备不覆盖已经编辑的新目标", () => {
    const first = prepareArchiveGoalDraft("", starter, scope, null);
    expect(prepareArchiveGoalDraft("作者修改后的目标", "另一目标", scope, first.choice)).toEqual({
      text: "作者修改后的目标",
      choice: { ...scope, explicitNewDiscussion: true, preservedDraft: "archive" },
    });
  });

  it("会话或作品切换不能继承旧输入路由", () => {
    const choice = prepareArchiveGoalDraft("", starter, scope, null).choice;
    expect(currentComposerChoice(choice, scope)).toEqual(choice);
    expect(currentComposerChoice(choice, { ...scope, sessionId: "other" })).toBeNull();
    expect(currentComposerChoice(choice, { ...scope, workId: "other" })).toBeNull();
  });

  const chapter = { ref: "chapter:chapter-2", title: "潮声", seq: 2 };

  it("精确章目标仅准备并绑定当前新讨论；不改变作者原有草稿的目标", () => {
    const prepared = prepareArchiveGoalDraft("", "写第二章", scope, null, chapter);
    expect(prepared).toEqual({
      text: "写第二章",
      choice: {
        ...scope,
        explicitNewDiscussion: true,
        preservedDraft: false,
        chapterTarget: chapter,
      },
    });
    const next = prepareArchiveGoalDraft("原话不变", "写第一章", scope, prepared.choice, {
      ref: "chapter:chapter-1",
      title: "潮声",
      seq: 1,
    });
    expect(next.text).toBe("原话不变");
    expect(next.choice.chapterTarget).toEqual(chapter);
    const unbound = prepareArchiveGoalDraft("回答当前问题", "写第二章", scope, null, chapter);
    expect(unbound.choice.chapterTarget).toBeUndefined();
    expect(unbound.choice.explicitNewDiscussion).toBe(false);
  });

  it("可恢复选择仅属于当前新目标草稿，保持章绑定、原文及跨会话隔离", () => {
    const chapterDraft = prepareArchiveGoalDraft("", starter, scope, null, chapter);
    const choice = chooseComposerExecution(chapterDraft.choice, scope, {
      runMode: "durable",
      authorLimits: { max_steps: 1 },
    });
    expect(choice.chapterTarget).toEqual(chapter);
    expect(choice.explicitNewDiscussion).toBe(true);
    expect(choice.runMode).toBe("durable");
    expect(choice.authorLimits).toEqual({ max_steps: 1 });
    const draft = { text: "  不要改原文\n ", choice };
    const drafts = updateComposerDraft({}, scope, () => draft);
    const foreign = { ...scope, sessionId: "other" };
    expect(composerDraftForScope(drafts, foreign).choice).toBeNull();
    expect(composerDraftForScope(drafts, scope)).toEqual(draft);
    expect(prepareArchiveGoalDraft(draft.text, starter, scope, choice).choice.runMode).toBe(
      "durable",
    );
    expect(prepareArchiveGoalDraft("", starter, scope, choice).choice.runMode).toBe("durable");
    expect(prepareArchiveGoalDraft("", starter, scope, choice).choice.authorLimits).toEqual({
      max_steps: 1,
    });
    expect(
      chooseComposerExecution(choice, foreign, { runMode: "bounded" }).authorLimits,
    ).toBeUndefined();
    expect(chooseComposerExecution(choice, scope, { runMode: "bounded" }).authorLimits).toEqual({
      max_steps: 1,
    });
    expect(chooseComposerExecution(choice, scope, { authorLimits: undefined }).runMode).toBe(
      "durable",
    );
    expect(
      composerDraftForScope(
        updateComposerDraft(drafts, scope, () => ({ text: "", choice: null })),
        scope,
      ).choice,
    ).toBeNull();
    expect(
      chooseComposerExecution(choice, foreign, { runMode: "bounded" }).chapterTarget,
    ).toBeUndefined();
    expect(chooseComposerExecution(choice, scope, { runMode: "bounded" }).runMode).toBe("bounded");
    expect(restoreUnsentComposerDraft({ text: "", choice: null }, draft)).toEqual(draft);
  });

  it("下一卷范围只绑定空草稿，原作者文字和既有选章保持，切换会话不串台", () => {
    const range = {
      next_seq: 3,
      current_volume_seq: 2,
      current_volume_title: "第二卷",
      next_chapter_seq: 13,
      existing_volume_count: 2,
      existing_chapter_count: 12,
    };
    const prepared = prepareArchiveGoalDraft("", "规划第三卷", scope, null, range);
    expect(prepared.choice.volumeScope).toEqual(range);
    expect(prepared.choice.explicitNewDiscussion).toBe(true);
    const original = prepareArchiveGoalDraft("", "写章", scope, null, chapter);
    const preserved = prepareArchiveGoalDraft(
      " 作者原话 ",
      "规划第三卷",
      scope,
      original.choice,
      range,
    );
    expect(preserved.text).toBe(" 作者原话 ");
    expect(preserved.choice.chapterTarget).toEqual(chapter);
    expect(preserved.choice.volumeScope).toBeUndefined();
    const drafts = updateComposerDraft({}, scope, () => prepared);
    expect(composerDraftForScope(drafts, { ...scope, sessionId: "other" })).toEqual({
      text: "",
      choice: null,
    });
    expect(composerDraftForScope(drafts, scope)).toEqual(prepared);
  });

  it("未发送的文字和选章身份同一作用域保留；切换后不继承，也不丢原稿", () => {
    const prepared = prepareArchiveGoalDraft("", "第一行\n第二行", scope, null, chapter);
    const other = { ...scope, sessionId: "session-2" };
    const differentWork = { ...scope, workId: "work-2" };
    const drafts = updateComposerDraft({}, scope, () => prepared);
    expect(composerDraftForScope(drafts, other)).toEqual({ text: "", choice: null });
    expect(composerDraftForScope(drafts, differentWork)).toEqual({ text: "", choice: null });
    const updated = updateComposerDraft(drafts, other, () => ({
      text: "另一会话原话",
      choice: null,
    }));
    expect(composerDraftForScope(updated, scope)).toEqual(prepared);
    expect(composerDraftForScope(updated, other).text).toBe("另一会话原话");
    expect(
      updateComposerDraft(updated, { workId: scope.workId, sessionId: null }, () => prepared),
    ).toBe(updated);
  });

  it("提交失败只恢复空闲的原作用域，不覆盖随后输入或转授章授权", () => {
    const prepared = prepareArchiveGoalDraft("", "写第二章", scope, null, chapter);
    const empty = { text: "", choice: null };
    const newer = { text: "随后编辑", choice: null };
    expect(restoreUnsentComposerDraft(empty, prepared)).toBe(prepared);
    expect(restoreUnsentComposerDraft(newer, prepared)).toBe(newer);
    expect(
      restoreUnsentComposerDraft(
        { text: "", choice: { ...scope, explicitNewDiscussion: true, preservedDraft: false } },
        prepared,
      ),
    ).not.toBe(prepared);
    const drafts = updateComposerDraft({}, scope, () => prepared);
    const consumed = updateComposerDraft(drafts, scope, () => empty);
    expect(composerDraftForScope(consumed, scope)).toEqual(empty);
    expect(Object.keys(consumed)).toHaveLength(0);
  });

  it("只为当前空草稿绑定选中的裁决，已有草稿保留原目标和输入方式", () => {
    const revision = { receiptId: "receipt-a", signal: "本章主线中断" };
    const prepared = prepareArchiveGoalDraft("", "建议文字", scope, null, revision);
    expect(prepared.choice.findingRevision).toEqual(revision);
    expect(prepared.choice.explicitNewDiscussion).toBe(true);
    const edited = { ...prepared, text: "  我的修订办法\n保留结尾  " };
    const other = { receiptId: "receipt-b", signal: "另一条" };
    const kept = prepareArchiveGoalDraft(edited.text, "第二项", scope, edited.choice, other);
    expect(kept.text).toBe(edited.text);
    expect(kept.choice.findingRevision).toEqual(revision);
    const chapterChoice = prepareArchiveGoalDraft("", "写章", scope, null, chapter).choice;
    const conflict = prepareArchiveGoalDraft(" 留下章目标 ", "第二项", scope, chapterChoice, other);
    expect(conflict.choice.chapterTarget).toEqual(chapter);
    expect(conflict.choice.findingRevision).toBeUndefined();
    expect(
      prepareArchiveGoalDraft("回答", "建议", scope, null, revision).choice.explicitNewDiscussion,
    ).toBe(false);
    expect(currentComposerChoice(prepared.choice, { ...scope, sessionId: "different" })).toBeNull();
    expect(restoreUnsentComposerDraft({ text: "", choice: null }, edited)).toEqual(edited);
  });
});
