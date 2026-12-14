// Direct rendering of the production composer; native desktop acceptance is separate.
import { createRef } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it, vi } from "vitest";
import { SessionCompactionStateSchema } from "../../lib/schemas";
import { ComposerDock, type ComposerDockProps } from "./ComposerDock";
import type { OriginalOffer } from "../../lib/authorDecision";
import type { WireTurnResult } from "../../lib/turnResultWire";

type Compaction = NonNullable<ComposerDockProps["compactionState"]>;

function render(
  state: Compaction | null,
  readOnlySession = false,
  overrides: Partial<ComposerDockProps> = {},
) {
  const canCompact = !readOnlySession && !state?.runtime_live;
  return renderToStaticMarkup(
    <ComposerDock
      composerRef={createRef<HTMLTextAreaElement>()}
      inputText=""
      creationTarget={null}
      onInputChange={() => {}}
      statusNotice={null}
      runtimeNotice={null}
      onDismissStatusNotice={() => {}}
      openQuestions={[]}
      onQuestionReplyChange={() => {}}
      readOnlySession={readOnlySession}
      socketConnected={true}
      runLive={false}
      isCancelling={false}
      sending={false}
      canSend={canCompact}
      compactionState={state}
      canCompact={canCompact}
      onCompact={() => {}}
      onSend={() => {}}
      onCancel={() => {}}
      onStartNewDiscussion={() => {}}
      {...overrides}
    />,
  );
}

const terminal = (result: Compaction["operation_result"]) =>
  SessionCompactionStateSchema.parse({
    run_id: "compact-1",
    operation_kind: "compaction",
    state_sequence: 2,
    work_id: "work-1",
    session_id: "session-1",
    status: "completed",
    phase: "completed",
    runtime_live: false,
    operation_result: result,
  });

describe("ComposerDock live questions", () => {
  it("中断时显示原问题和未发意见，旧按钮不可执行，恢复也不算回答", () => {
    const html = render(null, false, {
      recovery: {
        run_id: "prior",
        origin_ref: "original",
        question: "谁来接船？",
        changed: false,
        remaining: 1,
        reply: "先让柳三娘去",
        resume: vi.fn(),
      },
    });
    expect(html).toContain("谁来接船？");
    expect(html).toContain("继续回答");
    expect(html).toContain("改做别的");
    expect(html).not.toContain("<textarea");
    expect(html).toContain("先让柳三娘去");
    expect(html).not.toContain("回答并继续");
  });
  it("原取舍已在别处处理时，需要按最新内容核对，不能把旧意见发给新问题", () => {
    const html = render(null, false, {
      runLive: true,
      recovery: {
        run_id: "prior",
        origin_ref: "original",
        question: "船家是否改期？",
        changed: true,
        remaining: 1,
        reply: "没改",
        resume: vi.fn(),
      },
    });
    expect(html).toContain("重新核对");
    expect(html).not.toContain("回复此问题");
    expect(html).toContain("没改");
  });
  it("采纳后的提示允许单独结束原事项，也可以只关掉提示继续写", () => {
    const props = { statusNotice: "新方案已采纳。原稿还在。", inputText: "阿芦继续往前走。" };
    const offer = (id: string): OriginalOffer => {
      const action = {
        action_id: "close_candidate:" + id,
        action_type: "close_candidate" as const,
        enabled: true as const,
        target_ref: id,
        source_turn_ref: "turn:" + id,
        solution: {
          artifact_ref: "artifact:final",
          decision_ref: "interaction:adopted",
          title: "阿芦",
          source_delivered_at: "2026-12-13T01:02:05Z",
        },
      };
      return {
        action,
        original: {
          artifact_id: id,
          title: "阿芦",
          artifact_type: "character_seed",
          adoption_status: "TENTATIVE",
          source_interaction_id: "row:" + id,
          source_session_id: "s",
          source_turn_ref: "turn:" + id,
          source_delivered_at: "2026-12-13T01:02:03Z",
          decision_group_ref: "artifact:root",
          available_actions: [action],
          requires_adoption: true,
          payload: { summary: "她替父亲还债。" },
        },
      };
    };
    expect(render(null, false, props)).not.toContain("收起这份旧稿");
    const options = { ...props, originals: [offer("parent")], onCloseOriginals: vi.fn() };
    const html = render(null, false, options);
    expect(html).toContain("收起这份旧稿");
    expect(html).toContain("她替父亲还债。");
    expect(html).toContain("关闭提示");
    expect(html).toContain("阿芦继续往前走。");
    const several = render(null, false, {
      ...options,
      originals: [offer("parent"), offer("root")],
    });
    expect(several).toContain("查看旧稿（2）");
    expect(several).not.toContain("收起这份旧稿");
    expect(options.onCloseOriginals).not.toHaveBeenCalled();
  });

  it("重提的必答选择只保留一个输入区，不能再搁置后照原样继续", () => {
    const ref = "q-1";
    const result: WireTurnResult = {
      turn_id: "turn",
      phase: "thinking",
      status: "running",
      assistant_message: { text: "船期定了吗？" },
      author_question: {
        question_ref: ref,
        run_id: "run",
        goal_version: 1,
        source_turn_ref: "turn",
        question: "船期定了吗？",
        options: [],
        status: "open",
        provider_call_ref: "provider",
        later_ref: "work_decision:a",
        later_version: "a",
        later_statement: "船家是否改期，以后再定。",
      },
      available_actions: [
        {
          action_id: "inquire:q-1",
          action_type: "author_choice",
          source_turn_ref: "turn",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "inquire",
        },
        {
          action_id: "reply:q-1",
          action_type: "author_choice",
          source_turn_ref: "turn",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "free_text",
        },
      ],
    };
    const html = render(null, false, {
      runLive: true,
      inputText: "保留的普通草稿",
      openQuestions: [{ result, waiting: true, reply: "船家答应改期。" }],
    });
    expect(html.match(/<textarea/g)).toHaveLength(1);
    expect(html).toContain("船期定了吗？");
    expect(html).toContain("船家答应改期。");
    // 作者原话要和模型说明、用途标签分开展示。
    expect(html).toMatch(/<(\w+)[^>]*>船家是否改期，以后再定。<\/\1>/);
    expect(html).toContain("回答会记入「已定取舍」");
    expect(html).toContain("定下并继续");
    expect(html).toContain("先查证");
    expect(html).not.toContain("保留的普通草稿");
    expect(html).not.toContain(">稍后决定<");

    const trial = render(null, false, {
      runLive: true,
      openQuestions: [
        {
          result: {
            ...result,
            author_question: {
              ...result.author_question!,
              answer_scope: "current_goal",
              preview_only: true,
            },
          },
          waiting: true,
          reply: "",
        },
      ],
    });
    expect(trial).toContain("船家是否改期，以后再定。");
    expect(trial).toContain("只用于本次试读，原问题保留");
    expect(trial).toContain("按此试读");
    expect(trial).not.toContain("已定取舍");
  });

  it("一次呈现一题，优先等待中的问题，保留切换任务和停止入口", () => {
    const question = (ref: string, text: string): WireTurnResult => ({
      turn_id: "turn-1",
      phase: "thinking",
      status: "running",
      assistant_message: { text },
      author_question: {
        question_ref: ref,
        run_id: "run-1",
        goal_version: 1,
        source_turn_ref: "turn-1",
        question: text,
        options: [],
        status: "open",
        provider_call_ref: "call-1",
      },
      available_actions: [
        {
          action_id: "reply:" + ref,
          action_type: "author_choice",
          source_turn_ref: "turn-1",
          target_ref: ref,
          question_ref: ref,
          expected_goal_version: 1,
          enabled: true,
          response_kind: "free_text",
        },
      ],
    });
    const html = renderToStaticMarkup(
      <ComposerDock
        composerRef={createRef<HTMLTextAreaElement>()}
        inputText="补充整体要求"
        creationTarget={null}
        onInputChange={() => {}}
        statusNotice={null}
        runtimeNotice={null}
        onDismissStatusNotice={() => {}}
        openQuestions={[
          {
            result: question("q1", "第一问"),
            waiting: true,
            reply: "保留第一问草稿",
          },
          {
            result: question("q2", "第二问"),
            waiting: false,
            reply: "保留第二问草稿",
          },
        ]}
        onQuestionReplyChange={() => {}}
        readOnlySession={false}
        socketConnected
        runLive
        isCancelling={false}
        sending={false}
        canSend
        compactionState={null}
        canCompact={false}
        onCompact={() => {}}
        onSend={() => {}}
        onCancel={() => {}}
        onStartNewDiscussion={() => {}}
      />,
    );
    expect(html).toContain("第一问");
    expect(html).not.toContain("第二问");
    expect(html).toContain("还有 1 个问题");
    expect(html).toContain("需要你决定");
    expect(html).not.toContain("可稍后回答");
    expect(html).toContain("保留第一问草稿");
    expect(html).not.toContain("保留第二问草稿");
    expect(html.match(/>回复此问题<\/button>/g)).toHaveLength(1);
    expect(html).toContain('aria-label="停止创作"');
    expect(html).not.toContain("补充整体要求");
    expect(html).toContain("改做别的");
    expect(html.match(/<textarea/g)).toHaveLength(1);
    expect(html).not.toContain(">整理上下文</button>");
  });
});

describe("ComposerDock writing position context", () => {
  const target = {
    position_label: "第4章",
    title: "登门警告",
    goal_version: 1,
    relative_position: {
      prior_empty: 0,
      prior_unwritten: 2,
      following_with_prose: 1,
      unknown_volumes_before: 0,
      unknown_volumes_after: 0,
      nearest_prior_prose: { position_label: "第3章" },
      nearest_following_prose: { position_label: "第7章" },
    },
  };

  it("places non-linear context inside the existing composer without changing its actions", () => {
    const html = render(null, false, { creationTarget: target, runLive: true, canCompact: false });
    expect(html).toContain("前方 2 章暂无正文");
    expect(html).toContain("最近前文：第3章");
    expect(html).toContain("后方 1 章已有正文（最近：第7章）");
    expect(html).toContain("aria-describedby=");
    expect(html).toContain('aria-label="停止创作"');
    expect(html).not.toContain(">整理上下文</button>");
  });

  it("distinguishes unknown chapter counts from known empty positions and omits ordinary context", () => {
    const unknown = render(null, false, {
      creationTarget: {
        ...target,
        relative_position: {
          ...target.relative_position,
          prior_empty: 1,
          prior_unwritten: 0,
          unknown_volumes_before: 1,
        },
      },
      runLive: true,
      canCompact: false,
    });
    expect(unknown).toContain("前方 1 个空章位");
    expect(unknown).toContain("前方 1 个空卷的章数未定");
    expect(unknown).not.toContain("前方 2 章暂无正文");
    const sequential = render(null, false, {
      creationTarget: {
        ...target,
        relative_position: {
          ...target.relative_position,
          prior_unwritten: 0,
          following_with_prose: 0,
          nearest_following_prose: null,
        },
      },
      runLive: true,
      canCompact: false,
    });
    expect(sequential).not.toContain("最近前文：");
    expect(render(null)).not.toContain("最近前文：");
  });
});

describe("ComposerDock manual compaction", () => {
  it("shows the actual successful outcome and re-enables the operation", () => {
    const html = render(terminal("compacted"));
    expect(html).toContain("上下文已整理，原始讨论记录仍然保留。");
    expect(html).not.toContain('aria-label="停止整理"');
    const button = html.match(/<button\b[^>]*>整理上下文<\/button>/)?.[0];
    expect(button).toBeDefined();
    expect(button).not.toContain("disabled");
  });

  it("shows a repeat without net benefit or unavailable measurement as no change, not success", () => {
    const repeat = render(terminal("no_change"));
    expect(repeat).toContain("没有可安全整理且能节省上下文空间的内容。");
    expect(repeat).not.toContain("上下文已整理");
    const unavailable = render(terminal("count_unavailable"));
    expect(unavailable).toContain("当前模型无法提供可靠的上下文计量，本次未整理。");
    expect(unavailable).not.toContain("上下文已整理");
  });

  it("offers only stop while measuring and no compaction action in read-only history", () => {
    const running = render(
      SessionCompactionStateSchema.parse({
        ...terminal(null),
        status: "running",
        phase: "compacting",
        state_sequence: 1,
        runtime_live: true,
      }),
    );
    expect(running).toContain("正在整理上下文…");
    expect(running).toContain('aria-label="停止整理"');
    expect(running).not.toMatch(/<button\b[^>]*>整理上下文<\/button>/);
    expect(render(terminal("no_change"), true)).not.toMatch(/<button\b[^>]*>整理上下文<\/button>/);
  });
});
