// Design: docs/design/ui/46-state-and-feedback.md §9 (Agentic loop reasoning flow)
// Prototype: novel-studio.pen → 46§9-agentic-loop-reasoning-flow (DM8gx)
import { describe, expect, it } from "vitest";

import type { AgentEventData } from "../lib/socket";
import {
  activeToolActivity,
  agentRunProseStream,
  agentRunReasoningFlow,
  partitionAgentRunActivity,
  shouldShowAgentRunDialogueStatus,
} from "../lib/agentRunTimeline";

describe("U3-C1 formal delivery activity partition", () => {
  const event = (
    sequence: number,
    type = "judgment_decided",
    identity?: string,
    run = "run-a",
  ): AgentEventData => ({
    event_id: run + ":" + sequence,
    run_ref: run,
    sequence,
    event_type: type,
    visibility: "author",
    summary: String(sequence),
    payload: identity === undefined ? {} : { interaction_id: identity },
  });
  const first = event(1);
  const a = event(2, "artifact_created", "interaction-a");
  const middle = event(3);
  const b = event(4, "artifact_created", "interaction-b");
  const last = event(5);
  const reply = event(6, "turn_result_ready", "interaction-reply");
  const ended = event(7, "run_completed");
  it("uses real delivery identities to order three distinct results and a single tail", () => {
    const partition = partitionAgentRunActivity(
      [
        ended,
        b,
        first,
        reply,
        a,
        last,
        middle,
        b,
        event(3, "judgment_decided", undefined, "run-other"),
      ],
      "run-a",
    );
    expect([...partition.deliveries]).toEqual([
      ["interaction-a", [first, a]],
      ["interaction-b", [middle, b]],
      ["interaction-reply", [last, reply]],
    ]);
    expect(partition.tail).toEqual([ended]);
    expect(
      [...partition.deliveries.values()]
        .flat()
        .concat(partition.tail)
        .map((e) => e.sequence),
    ).toEqual([1, 2, 3, 4, 5, 6, 7]);
  });
  it("keeps an undelivered tail separate during autonomous revision", () => {
    const partition = partitionAgentRunActivity([first, a, middle], "run-a");
    expect(partition.deliveries.get("interaction-a")).toEqual([first, a]);
    expect(partition.tail).toEqual([middle]);
  });
  it("does not guess a missing identity or treat arbitrary event metadata as delivery", () => {
    const unknown = event(2, "artifact_created");
    const unrelated = event(3, "judgment_decided", "not-a-delivery");
    const partition = partitionAgentRunActivity([first, unknown, unrelated], "run-a");
    expect(partition.deliveries.size).toBe(0);
    expect(partition.tail).toEqual([first, unknown, unrelated]);
  });
});

describe("AgentRun reasoning flow", () => {
  const contentSource = {
    source_type: "provider_output",
    provider_run_ref: "provider-call-a",
    provider_call_ref: "call-a",
    provider_output_ref: "provider-call-a",
    source_hash: "complete-content-hash",
    source_byte_range: { start: 0, length: 48 },
    narrative_hash: "accepted-narrative-hash",
  };
  const toolSource = {
    ...contentSource,
    source_type: "provider_output_tool_narrative",
    tool_call_name: "judgment_decision",
    tool_call_narrative_field: "author_narrative",
  };
  const accepted = (
    id: string,
    narrative: string,
    source: Record<string, unknown>,
    sequence = 1,
  ): AgentEventData => ({
    event_id: id,
    run_ref: "run-a",
    sequence,
    event_type: "judgment_decided",
    visibility: "author",
    summary: "已完成本次判断",
    reason_codes: [],
    refs: [],
    payload: { author_narrative: narrative, author_narrative_source: source },
  });
  const delivered = (source: Record<string, unknown>, text = "同一段说明") => ({
    turn_id: "turn-a",
    phase: "completed",
    status: "completed",
    assistant_message: { text },
    agent_run: { run_id: "run-a" },
    trace_summary: {
      reply_record: {
        provider_call_ref: "call-a",
        response_kind: "structured_tool",
        author_narrative_source: source,
      },
    },
  });

  it("shows accepted intermediate judgments with their original Markdown but no private attempt", () => {
    const narrative = "  ### 下一步\n\n**先核对沈砚**，再给出建议。\n";
    const judgment = accepted("accepted", narrative, contentSource, 2);
    const privateAttempt: AgentEventData = {
      ...judgment,
      event_id: "rejected-attempt",
      sequence: 1,
      visibility: "developer",
      event_type: "provider_progress",
      payload: { author_narrative_delta: "不得出现的未校验正文" },
    };
    const privateJudgment: AgentEventData = {
      ...judgment,
      event_id: "private-decision",
      sequence: 3,
      visibility: "developer",
    };
    const unboundJudgment = {
      ...judgment,
      event_id: "no-source",
      payload: { author_narrative: "无来源正文" },
    };

    expect(
      agentRunReasoningFlow([privateJudgment, judgment, privateAttempt, unboundJudgment])
        .narrativeEvents,
    ).toEqual([
      {
        key: "accepted",
        eventType: "judgment_decided",
        label: "判断",
        narrative,
        sequence: 2,
      },
    ]);
  });

  it("one accepted source has one owner across stage events and final delivery", () => {
    const earlier = accepted("earlier", "我先核对角色事实。", {
      ...contentSource,
      provider_call_ref: "earlier-call",
      provider_run_ref: "earlier-provider",
      provider_output_ref: "earlier-provider",
    });
    const final = accepted("final-judgment", "同一段说明", contentSource, 2);
    const plan = { ...final, event_id: "plan-projection", event_type: "plan_drafted", sequence: 3 };
    const events = [plan, earlier, final];

    expect(agentRunReasoningFlow(events).narrativeEvents.map((event) => event.narrative)).toEqual([
      "我先核对角色事实。",
      "同一段说明",
    ]);
    expect(
      agentRunReasoningFlow(events, [
        delivered(contentSource),
        delivered(contentSource),
      ]).narrativeEvents.map((event) => event.narrative),
    ).toEqual(["我先核对角色事实。"]);

    const incomplete = { ...contentSource, narrative_hash: undefined };
    expect(agentRunReasoningFlow(events, [delivered(incomplete)]).narrativeEvents).toHaveLength(2);
  });

  it("distinct content and tool fields keep their own body even in one call with equal words", () => {
    const questionSource = {
      ...toolSource,
      tool_call_name: "ask_author",
      tool_call_narrative_field: "question",
    };
    const events = [
      accepted("content", "同一段说明", contentSource),
      accepted("tool-narrative", "同一段说明", toolSource, 2),
      accepted("tool-question", "同一段说明", questionSource, 3),
    ];
    const toolDelivery = delivered(toolSource);
    toolDelivery.trace_summary.reply_record.response_kind = "plain_text";
    expect(
      agentRunReasoningFlow(events, [toolDelivery]).narrativeEvents.map((event) => event.key),
    ).toEqual(["content", "tool-question"]);
    expect(
      agentRunReasoningFlow(events, [delivered(contentSource)]).narrativeEvents.map(
        (event) => event.key,
      ),
    ).toEqual(["tool-narrative", "tool-question"]);
    expect(
      agentRunReasoningFlow(events, [
        delivered(contentSource),
        toolDelivery,
        delivered(questionSource),
      ]).narrativeEvents,
    ).toEqual([]);
  });

  it.each([
    ["provider execution", { provider_run_ref: "another-provider" }],
    ["provider call", { provider_call_ref: "another-call" }],
    ["provider output", { provider_output_ref: "another-output" }],
    ["tool name", { tool_call_name: "another_tool" }],
    ["tool field", { tool_call_narrative_field: "reason" }],
    ["source bytes", { source_hash: "different-complete-output" }],
    ["narrative bytes", { narrative_hash: "different-selected-text" }],
    ["selected range", { source_byte_range: { start: 48, length: 48 } }],
  ])("delivery cannot claim another %s source", (_label, changed) => {
    const event = accepted("retained", "同一段说明", toolSource);
    expect(
      agentRunReasoningFlow(
        [event],
        [delivered({ ...toolSource, ...(changed as Record<string, unknown>) })],
      ).narrativeEvents.map((item) => item.narrative),
    ).toEqual(["同一段说明"]);
    const anotherRun = { ...delivered(toolSource), agent_run: { run_id: "another-run" } };
    expect(agentRunReasoningFlow([event], [anotherRun]).narrativeEvents).toHaveLength(1);
  });

  it("a tool-field delivery cannot consume independent content from the same call", () => {
    const content: AgentEventData = {
      event_id: "content",
      run_ref: "run-channels",
      sequence: 1,
      visibility: "author",
      event_type: "provider_progress",
      summary: "provider_event:chunk",
      reason_codes: [],
      refs: [],
      payload: {
        provider_run_ref: "provider-channels",
        provider_call_ref: "call-channels",
        author_narrative_delta: "公开说明",
      },
    };
    const process: AgentEventData = {
      ...content,
      event_id: "process",
      sequence: 2,
      event_type: "plan_drafted",
      payload: {
        author_narrative: "独立工具字段",
        author_narrative_source: {
          ...toolSource,
          provider_run_ref: "provider-channels",
          provider_call_ref: "call-channels",
          provider_output_ref: "provider-channels",
        },
      },
    };
    const delivery = {
      turn_id: "turn-channels",
      phase: "completed",
      status: "completed",
      assistant_message: { text: "独立工具字段" },
      agent_run: { run_id: "run-channels" },
      trace_summary: {
        reply_record: {
          provider_call_ref: "call-channels",
          response_kind: "structured_tool",
          author_narrative_source: process.payload?.author_narrative_source,
        },
      },
    };
    expect(
      agentRunReasoningFlow([content, process], [delivery]).narrativeEvents.map((e) => e.narrative),
    ).toEqual(["公开说明"]);
    expect(
      agentRunReasoningFlow(
        [content],
        [
          {
            ...delivery,
            trace_summary: {
              reply_record: { provider_call_ref: "call-channels" },
            },
          },
        ],
      ).narrativeEvents,
    ).toHaveLength(1);
  });

  it("delivery takes over only its own stream while the run is still active", () => {
    const stream = (id: string, run: string, call: string, text: string): AgentEventData => ({
      event_id: id,
      run_ref: run,
      sequence: 1,
      event_type: "provider_progress",
      visibility: "author",
      summary: "provider_event:chunk",
      reason_codes: [],
      refs: [],
      payload: {
        provider_run_ref: `provider-${call}`,
        provider_call_ref: call,
        author_narrative_delta: text,
      },
    });
    const events = [
      stream("a", "run-a", "call-a", "# 标题\n\n**中文**"),
      stream("b", "run-a", "call-b", "# 标题\n\n**中文**"),
      stream("c", "run-b", "call-a", "另一个运行"),
    ];
    const delivered = {
      schema_version: "3.0-draft",
      turn_id: "turn-a",
      status: "completed",
      phase: "completed",
      assistant_message: { text: "# 标题\n\n**中文**" },
      agent_run: { run_id: "run-a", status: "running", phase: "executing" },
      trace_summary: {
        reply_record: {
          provider_call_ref: "call-a",
          response_kind: "plain_text",
          author_narrative_source: contentSource,
        },
      },
    };
    expect(
      agentRunReasoningFlow(events, [delivered]).narrativeEvents.map((e) => e.narrative),
    ).toEqual(["# 标题\n\n**中文**", "另一个运行"]);
    expect(agentRunReasoningFlow(events, []).narrativeEvents).toHaveLength(3);
    expect(agentRunReasoningFlow(events, [delivered, delivered]).narrativeEvents).toHaveLength(2);
  });

  it("different narrative sources with equal words are not folded; private deltas never render", () => {
    const event = (id: string, call: string): AgentEventData => ({
      event_id: id,
      run_ref: "run-a",
      sequence: id === "one" ? 1 : 2,
      event_type: "plan_drafted",
      visibility: "author",
      summary: "结构摘要",
      reason_codes: [],
      refs: [],
      payload: {
        author_narrative: "相同的公开文字",
        author_narrative_source: { provider_call_ref: call, provider_run_ref: `provider-${call}` },
      },
    });
    const privateDelta: AgentEventData = {
      ...event("private", "call-private"),
      event_type: "provider_progress",
      visibility: "developer",
      payload: {
        provider_run_ref: "provider-private",
        provider_call_ref: "call-private",
        author_narrative_delta: "不可见的私有内容",
      },
    };
    expect(
      agentRunReasoningFlow([
        event("one", "call-1"),
        event("two", "call-2"),
        privateDelta,
      ]).narrativeEvents.map((e) => e.narrative),
    ).toEqual(["相同的公开文字", "相同的公开文字"]);
  });

  it("hides only a trivial completed ordinary-chat status summary", () => {
    expect(
      shouldShowAgentRunDialogueStatus({
        status: "completed",
        runMode: "bounded",
        triggerKind: "user_message",
        narrativeCount: 0,
        planStepCount: 0,
        pendingArtifactCount: 0,
      }),
    ).toBe(false);

    expect(
      shouldShowAgentRunDialogueStatus({
        status: "completed",
        runMode: "bounded",
        triggerKind: "author_action",
        narrativeCount: 0,
        planStepCount: 0,
        pendingArtifactCount: 0,
      }),
    ).toBe(true);

    expect(
      shouldShowAgentRunDialogueStatus({
        status: "failed",
        runMode: "bounded",
        triggerKind: "user_message",
        narrativeCount: 0,
        planStepCount: 0,
        pendingArtifactCount: 0,
      }),
    ).toBe(true);
  });

  it("builds the author-visible flow only from 46§9 narrative events", () => {
    const events: AgentEventData[] = [
      {
        event_id: "evt_plan",
        run_ref: "run_reasoning",
        sequence: 1,
        event_type: "plan_drafted",
        visibility: "author",
        summary: "先读取当前作品上下文。",
        reason_codes: ["agent_plan_drafted", "agentic_next_step"],
        payload: {
          author_narrative: "先读取当前作品上下文。",
          author_narrative_source: {
            source_type: "provider_output",
            provider_run_ref: "prun_plan",
            provider_call_ref: "pcall_plan",
            provider_output_ref: "prun_plan",
            source_hash: "source-hash",
            source_byte_range: { start: 42, length: 13 },
            narrative_hash: "plan-hash",
          },
          plan_ref: "ap_run_reasoning",
          plan_version: 2,
          plan_steps: [
            {
              step_ref: "assemble_context",
              kind: "explore",
              status: "active",
              description: "读取当前作品上下文",
            },
            {
              step_ref: "draft_result",
              kind: "act",
              status: "pending",
              description: "生成本轮候选草稿",
            },
          ],
        },
      },
      {
        event_id: "evt_observation",
        run_ref: "run_reasoning",
        sequence: 2,
        event_type: "exploration_observed",
        visibility: "author",
        summary: "已组装章节和角色上下文。",
        reason_codes: ["exploration_observed"],
        payload: {
          author_narrative: "已组装章节和角色上下文。",
          author_narrative_source: {
            source_type: "provider_output",
            provider_run_ref: "prun_obs",
            provider_call_ref: "pcall_obs",
            provider_output_ref: "prun_obs",
            source_hash: "obs-source-hash",
            source_byte_range: { start: 18, length: 12 },
            narrative_hash: "obs-hash",
          },
        },
      },
      {
        event_id: "evt_eval",
        run_ref: "run_reasoning",
        sequence: 3,
        event_type: "evaluation_made",
        visibility: "author",
        summary: "上下文已经足够，下一步可以生成候选。",
        reason_codes: ["agent_step_evaluated", "agentic_next_step"],
        payload: {
          author_narrative: "上下文已经足够，下一步可以生成候选。",
          author_narrative_source: {
            source_type: "provider_output",
            provider_run_ref: "prun_eval",
            provider_call_ref: "pcall_eval",
            provider_output_ref: "prun_eval",
            source_hash: "eval-source-hash",
            source_byte_range: { start: 31, length: 20 },
            narrative_hash: "eval-hash",
          },
          plan_ref: "ap_run_reasoning",
          plan_version: 2,
          plan_steps: [
            {
              step_ref: "assemble_context",
              kind: "explore",
              status: "done",
              description: "读取当前作品上下文",
            },
            {
              step_ref: "draft_result",
              kind: "act",
              status: "pending",
              description: "生成本轮候选草稿",
            },
          ],
        },
      },
      {
        event_id: "evt_provider",
        run_ref: "run_reasoning",
        sequence: 4,
        event_type: "provider_progress",
        visibility: "developer",
        summary: "provider_event:final_output",
        reason_codes: ["provider_execution_stream", "provider_final_output"],
        payload: {
          purpose: "author_reasoning",
          provider_event_type: "final_output",
          raw_prompt: "不应进入作者主链",
        },
      },
      {
        event_id: "evt_done",
        run_ref: "run_reasoning",
        sequence: 5,
        event_type: "run_completed",
        visibility: "author",
        summary: "AgentRun 已完成。",
      },
    ];

    const flow = agentRunReasoningFlow(events);

    expect(flow.planRef).toBe("ap_run_reasoning");
    expect(flow.planVersion).toBe(2);
    expect(flow.planSteps).toEqual([
      {
        stepRef: "assemble_context",
        kind: "explore",
        status: "done",
        description: "读取当前作品上下文",
      },
      {
        stepRef: "draft_result",
        kind: "act",
        status: "pending",
        description: "生成本轮候选草稿",
      },
    ]);
    expect(flow.narrativeEvents.map((event) => event.label)).toEqual(["计划", "观察", "评估"]);
    expect(flow.narrativeEvents.map((event) => event.narrative).join(" ")).not.toContain(
      "不应进入作者主链",
    );
  });

  it("streams author reasoning deltas before the final source-bound event replaces them", () => {
    const streamed: AgentEventData[] = [
      {
        event_id: "evt_reasoning_1",
        run_ref: "run_streaming_reasoning",
        sequence: 1,
        event_type: "provider_progress",
        visibility: "author",
        summary: "先读取",
        reason_codes: ["provider_execution_stream", "provider_chunk"],
        payload: {
          purpose: "author_reasoning",
          provider_event_type: "chunk",
          provider_run_ref: "prun_streaming_reasoning",
          provider_call_ref: "pcall_streaming_reasoning",
          author_narrative_delta: "先读取",
        },
      },
      {
        event_id: "evt_reasoning_2",
        run_ref: "run_streaming_reasoning",
        sequence: 2,
        event_type: "provider_progress",
        visibility: "author",
        summary: "当前作品上下文。",
        reason_codes: ["provider_execution_stream", "provider_chunk"],
        payload: {
          purpose: "author_reasoning",
          provider_event_type: "chunk",
          provider_run_ref: "prun_streaming_reasoning",
          provider_call_ref: "pcall_streaming_reasoning",
          author_narrative_delta: "当前作品上下文。",
        },
      },
    ];

    const activeFlow = agentRunReasoningFlow(streamed);

    expect(activeFlow.narrativeEvents).toEqual([
      {
        key: 'stream:["run_streaming_reasoning","prun_streaming_reasoning","pcall_streaming_reasoning"]',
        eventType: "provider_progress",
        label: "推理",
        narrative: "先读取当前作品上下文。",
        // Its position is anchored at the first chunk, not moved on every token.
        sequence: 1,
        streaming: true,
      },
    ]);

    const finalized = [
      ...streamed,
      {
        event_id: "evt_plan_final",
        run_ref: "run_streaming_reasoning",
        sequence: 3,
        event_type: "plan_drafted",
        visibility: "author",
        summary: "先读取当前作品上下文。",
        reason_codes: ["agent_plan_drafted", "agentic_next_step"],
        payload: {
          author_narrative: "先读取当前作品上下文。",
          author_narrative_source: {
            source_type: "provider_output",
            provider_run_ref: "prun_streaming_reasoning",
            provider_call_ref: "pcall_streaming_reasoning",
            provider_output_ref: "prun_streaming_reasoning",
            source_hash: "source-hash",
            source_byte_range: { start: 0, length: 11 },
            narrative_hash: "narrative-hash",
          },
        },
      },
    ];

    const finalizedFlow = agentRunReasoningFlow(finalized);

    expect(finalizedFlow.narrativeEvents.map((event) => event.label)).toEqual(["计划"]);
    expect(finalizedFlow.narrativeEvents.map((event) => event.narrative)).toEqual([
      "先读取当前作品上下文。",
    ]);
  });

  it("reconstructs streaming reasoning from the full un-compacted chunk stream", () => {
    const narrative = "作者的输入只有继续，我们需要先判断当前上下文是否足够，再决定下一步行动。";
    const chunks = Array.from(narrative);
    const streamed: AgentEventData[] = chunks.map((chunk, index) => ({
      event_id: `evt_reasoning_chunk_${index + 1}`,
      run_ref: "run_full_stream",
      sequence: index + 1,
      event_type: "provider_progress",
      visibility: "author",
      summary: chunk,
      reason_codes: ["provider_execution_stream", "provider_chunk"],
      payload: {
        purpose: "author_reasoning",
        provider_event_type: "chunk",
        provider_run_ref: "prun_full_stream",
        provider_call_ref: "pcall_full_stream",
        author_narrative_delta: chunk,
      },
    }));

    const flow = agentRunReasoningFlow(streamed);

    expect(flow.narrativeEvents).toHaveLength(1);
    expect(flow.narrativeEvents[0]?.narrative).toBe(narrative);
  });
});

// 46§9.5：AI 接口执行中标识——活动行必须覆盖模型调用窗口，不能只覆盖工具窗口。
describe("activeToolActivity", () => {
  const base = {
    run_ref: "run_activity",
    visibility: "developer" as const,
    summary: "provider_event",
    payload: {},
  };

  it("provider 调用开始后未收到终态 → reasoning（AI 接口执行中）", () => {
    const events: AgentEventData[] = [
      {
        ...base,
        event_id: "e1",
        sequence: 1,
        event_type: "provider_progress",
        reason_codes: ["provider_execution_stream", "provider_started"],
        payload: { provider_call_ref: "call_1" },
      },
    ];
    expect(activeToolActivity(events)).toBe("reasoning");
  });

  it("provider 调用收到 final_output → 无活动", () => {
    const events: AgentEventData[] = [
      {
        ...base,
        event_id: "e1",
        sequence: 1,
        event_type: "provider_progress",
        reason_codes: ["provider_started"],
        payload: { provider_call_ref: "call_1" },
      },
      {
        ...base,
        event_id: "e2",
        sequence: 2,
        event_type: "provider_progress",
        reason_codes: ["provider_final_output"],
        payload: { provider_call_ref: "call_1" },
      },
    ];
    expect(activeToolActivity(events)).toBeNull();
  });

  it("工具窗口优先于模型调用窗口", () => {
    const events: AgentEventData[] = [
      {
        ...base,
        event_id: "e1",
        sequence: 1,
        event_type: "provider_progress",
        reason_codes: ["provider_started"],
        payload: { provider_call_ref: "call_1" },
      },
      {
        ...base,
        event_id: "e2",
        sequence: 2,
        event_type: "tool_started",
        visibility: "author",
        reason_codes: ["prose_writing_started"],
        payload: { tool_name: "prose_writing" },
      },
    ];
    expect(activeToolActivity(events)).toBe("drafting");
  });

  it("R08 P6 uses the actual evaluator call during the surrounding writing tool and closes it by identity", () => {
    const tool: AgentEventData = {
      ...base,
      event_id: "writer-tool",
      sequence: 1,
      event_type: "tool_started",
      visibility: "author",
      reason_codes: [],
      payload: { tool_name: "prose_writing" },
    };
    const evaluator: AgentEventData = {
      ...base,
      event_id: "eval-chunk",
      sequence: 2,
      event_type: "provider_progress",
      reason_codes: ["provider_chunk"],
      payload: {
        provider_call_ref: "eval-call",
        purpose: "evaluator",
        chunk_index: 1,
        chunk_content_length: 8,
      },
    };
    const end: AgentEventData = {
      ...evaluator,
      event_id: "eval-end",
      sequence: 3,
      reason_codes: ["provider_final_output"],
      payload: { provider_call_ref: "eval-call", purpose: "evaluator" },
    };
    // A reconnect may have missed the ephemeral started event.
    expect(activeToolActivity([tool, evaluator])).toBe("reviewing");
    expect(activeToolActivity([evaluator])).toBe("reviewing");
    expect(activeToolActivity([tool, evaluator, end])).toBe("drafting");
    expect(activeToolActivity([evaluator, end])).toBeNull();
    expect(
      activeToolActivity([evaluator, end, { ...evaluator, event_id: "late", sequence: 4 }]),
    ).toBeNull();
    expect(
      activeToolActivity([
        tool,
        evaluator,
        {
          ...end,
          event_id: "terminal",
          event_type: "run_completed",
        },
      ]),
    ).toBeNull();
  });

  it("B87 探索面与分析工具映射为 reading，未知工具映射为 working 而非误报起草", () => {
    for (const toolName of ["archive_read", "chapter_read", "prose_search", "memory_recall"]) {
      expect(
        activeToolActivity([
          {
            ...base,
            event_id: `e-${toolName}`,
            sequence: 1,
            event_type: "tool_started",
            visibility: "author",
            reason_codes: [],
            payload: { tool_name: toolName },
          },
        ]),
      ).toBe("reading");
    }
    expect(
      activeToolActivity([
        {
          ...base,
          event_id: "e-unknown",
          sequence: 1,
          event_type: "tool_started",
          visibility: "author",
          reason_codes: [],
          payload: { tool_name: "future_maintenance_op" },
        },
      ]),
    ).toBe("working");
  });

  it("run 终态后无任何活动标识", () => {
    const events: AgentEventData[] = [
      {
        ...base,
        event_id: "e1",
        sequence: 1,
        event_type: "provider_progress",
        reason_codes: ["provider_started"],
        payload: { provider_call_ref: "call_1" },
      },
      {
        ...base,
        event_id: "e2",
        sequence: 2,
        event_type: "run_completed",
        visibility: "author",
        reason_codes: ["goal_satisfied"],
        payload: {},
      },
    ];
    expect(activeToolActivity(events)).toBeNull();
  });
});

describe("agentRunProseStream（正文 token 流开放）", () => {
  const event = (sequence: number, delta?: string) => ({
    event_id: `evt-${sequence}`,
    run_ref: "run-prose",
    sequence,
    event_type: "provider_progress",
    visibility: "author",
    summary: "正文增量",
    payload: delta === undefined ? {} : { author_content_delta: delta },
  });

  it("按事件顺序累加正文增量", () => {
    const stream = agentRunProseStream(
      [event(1, "雨夜里，"), event(2, "灯楼忽明忽暗。")] as never,
      "running",
    );
    expect(stream.text).toBe("雨夜里，灯楼忽明忽暗。");
    expect(stream.active).toBe(true);
    expect(stream.key).toBe("evt-2");
  });

  it("终态 run 不再标记生成中；无正文增量时为空", () => {
    const stream = agentRunProseStream([event(1, "正文")] as never, "completed");
    expect(stream.active).toBe(false);

    const empty = agentRunProseStream([event(1)] as never, "running");
    expect(empty.text).toBe("");
    expect(empty.active).toBe(false);
  });

  it("keeps a later autonomous revision preview after an earlier delivery and hides only its own delivered call", () => {
    const later = {
      ...event(4, "下一次修订"),
      payload: { provider_call_ref: "call-later", author_content_delta: "下一次修订" },
    };
    const delivery = (callRef: string, runId = "run-prose") =>
      ({
        turn_id: "same-turn",
        agent_run: { run_id: runId },
        adoption_state: {
          pending: [
            {
              artifact_id: callRef,
              artifact_type: "prose_fragment",
              payload: { items: [{ provider_call_ref: callRef }] },
            },
          ],
          resolved: [],
        },
      }) as never;
    expect(
      agentRunProseStream([later] as never, "running", [delivery("call-earlier")]),
    ).toMatchObject({
      text: "下一次修订",
      active: true,
    });
    expect(
      agentRunProseStream([later] as never, "running", [delivery("call-later", "other-run")])
        .active,
    ).toBe(true);
    expect(agentRunProseStream([later] as never, "running", [delivery("call-later")]).active).toBe(
      false,
    );
    expect(agentRunProseStream([later] as never, "cancelled").active).toBe(false);
  });

  it("按最新写作调用隔离正文增量，并在候选卡交付后让位", () => {
    const firstCall = {
      ...event(1, "旧尝试正文"),
      payload: { provider_call_ref: "call-1", author_content_delta: "旧尝试正文" },
    };
    const secondCall = {
      ...event(2, "新调用正文"),
      payload: { provider_call_ref: "call-2", author_content_delta: "新调用正文" },
    };
    const isolated = agentRunProseStream([firstCall, secondCall] as never, "running");
    expect(isolated.text).toBe("新调用正文");
    expect(isolated.active).toBe(true);

    const handedOff = agentRunProseStream([secondCall] as never, "completed", [
      {
        turn_id: "turn-prose",
        phase: "completed",
        status: "completed",
        agent_run: { run_id: "run-prose" },
        adoption_state: {
          pending: [{ artifact_id: "as-1", artifact_type: "prose_fragment", payload: {} }],
          resolved: [],
        },
      } as never,
    ]);
    expect(handedOff.text).toBe("");
    expect(handedOff.active).toBe(false);
  });
});
