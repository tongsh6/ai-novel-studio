// Direct production answer surface: each question has its own action and reply.
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";

import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import type { WireTurnResult } from "../../lib/turnResultWire";

function questionResult(withFreeText = true): WireTurnResult {
  const actions: NonNullable<WireTurnResult["available_actions"]> = [
    {
      action_id: "action-choice-a",
      action_type: "author_choice",
      question_ref: "q1",
      target_ref: "q1",
      source_turn_ref: "turn-question",
      candidate_ref: "choice:q1:1",
      label: "选项A",
      response_kind: "choice",
      enabled: true,
      expected_goal_version: 1,
    },
  ];
  if (withFreeText) {
    actions.push({
      action_id: "action-free-text",
      action_type: "author_choice",
      question_ref: "q1",
      target_ref: "q1",
      source_turn_ref: "turn-question",
      label: "回复此问题",
      response_kind: "free_text",
      enabled: true,
      expected_goal_version: 1,
    });
  }
  return {
    turn_id: "turn-question",
    phase: "thinking",
    status: "running",
    assistant_message: { text: "这一章按哪个方向写？" },
    author_question: {
      question_ref: "q1",
      run_id: "run-question",
      source_turn_ref: "turn-question",
      goal_version: 1,
      status: "open",
      provider_call_ref: "call1",
      options: [{ value: "choice:q1:1", label: "选项A", effect: "会提前揭示身世。" }],
      question: "这一章按哪个方向写？",
    },
    available_actions: actions,
  };
}

describe("AgentRunAnswerPrompt", () => {
  it("问答区直接显示当前题和回复操作", () => {
    const html = renderToStaticMarkup(
      <AgentRunAnswerPrompt
        result={questionResult()}
        disabled={false}
        waiting
        reply=""
        onReplyChange={() => {}}
        onAnswer={() => {}}
      />,
    );
    expect(html).toContain("需要你决定");
    expect(html).toContain(">这一章按哪个方向写？<");
    expect(html).toContain(">选项A<");
    const description = html.match(/aria-describedby="([^"]+)"/)?.[1];
    expect(description).toBeTruthy();
    expect(html).toContain(`id="${description}"`);
    expect(html).toContain(">会提前揭示身世。<");
    expect(html).toContain("回复此问题");
    expect(html).toContain("输入对此问题的答复");
  });

  it("仅讨论的普通问题先说明答复用途，仍可选或直接回复", () => {
    const result = questionResult();
    result.author_question!.answer_scope = "current_goal";
    const html = renderToStaticMarkup(
      <AgentRunAnswerPrompt
        result={result}
        disabled={false}
        waiting
        reply=""
        onReplyChange={() => {}}
        onAnswer={() => {}}
      />,
    );
    expect(html).toContain("只用于本次讨论");
    expect(html).toContain("选项A");
    expect(html).toContain("回复此问题");
    expect(html).not.toContain("已定取舍");
  });

  it("shows an actionable nonblocking question, including its text when off the visible page", () => {
    const html = renderToStaticMarkup(
      <AgentRunAnswerPrompt
        result={questionResult()}
        disabled={false}
        waiting={false}
        reply=""
        onReplyChange={() => {}}
        onAnswer={() => {}}
      />,
    );
    expect(html).toContain("可稍后回答");
    expect(html).toContain(">这一章按哪个方向写？<");
    expect(html).not.toContain("需要你决定");
    expect(html).toContain("选项A");
  });

  it("does not revive a resolved question even if its previous actions remain in the payload", () => {
    const resolved = questionResult();
    resolved.author_question!.status = "answered";
    const html = renderToStaticMarkup(
      <AgentRunAnswerPrompt
        result={resolved}
        disabled={false}
        waiting
        reply=""
        onReplyChange={() => {}}
        onAnswer={() => {}}
      />,
    );
    expect(html).toBe("");
  });

  it("only displays the actual offered choice when there is no free-text action", () => {
    const html = renderToStaticMarkup(
      <AgentRunAnswerPrompt
        result={questionResult(false)}
        disabled={false}
        waiting
        reply=""
        onReplyChange={() => {}}
        onAnswer={() => {}}
      />,
    );
    expect(html).toContain("请选择上方选项。");
    expect(html).not.toContain("回复此问题");
  });
});
