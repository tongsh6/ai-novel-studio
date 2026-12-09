// Direct production answer surface: each question has its own action and reply.
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";

import { AgentRunAnswerPrompt } from "./AgentRunAnswerPrompt";
import type { WireTurnResult } from "../../lib/turnResultWire";

function questionResult(withFreeText = true): WireTurnResult {
  const actions: unknown[] = [
    {
      action_id: "action-choice-a",
      action_type: "author_choice",
      question_ref: "q1",
      target_ref: "q1",
      source_turn_ref: "turn-question",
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
    author_question: {
      question_ref: "q1",
      run_id: "run-question",
      source_turn_ref: "turn-question",
      goal_version: 1,
      status: "open",
      question: "这一章按哪个方向写？",
    },
    available_actions: actions,
  } as unknown as WireTurnResult;
}

describe("AgentRunAnswerPrompt", () => {
  it("shows the actual blocking question controls without duplicating the visible question", () => {
    const html = renderToStaticMarkup(
      <AgentRunAnswerPrompt
        result={questionResult()}
        disabled={false}
        waiting
        showQuestion={false}
        reply=""
        onReplyChange={() => {}}
        onAnswer={() => {}}
      />,
    );
    expect(html).toContain("需要你决定");
    expect(html).toContain("回答当前问题");
    expect(html).not.toContain(">这一章按哪个方向写？<");
    expect(html).toContain("选项A");
    expect(html).toContain("回复此问题");
    expect(html).toContain("输入对此问题的答复");
  });

  it("shows an actionable nonblocking question, including its text when off the visible page", () => {
    const html = renderToStaticMarkup(
      <AgentRunAnswerPrompt
        result={questionResult()}
        disabled={false}
        waiting={false}
        showQuestion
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
        showQuestion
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
        showQuestion
        reply=""
        onReplyChange={() => {}}
        onAnswer={() => {}}
      />,
    );
    expect(html).toContain("请选择上方选项。");
    expect(html).not.toContain("回复此问题");
  });
});
