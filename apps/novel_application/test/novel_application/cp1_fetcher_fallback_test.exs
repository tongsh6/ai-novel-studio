defmodule NovelApplication.CP1FetcherFallbackTest do
  @moduledoc """
  VS-00C CP1（关 G10 / AU-03 SC-B3）：context fetcher 异常时不阻断整轮，
  降级为明确不可用上下文，让 Planner 后续诚实说明读不到，而不是整轮崩溃或编造。
  """
  use ExUnit.Case, async: true

  alias NovelApplication.ContextAssembler
  alias NovelDomain.DialogueContext

  test "fetcher 抛异常 → 降级为明确不可用上下文，不崩" do
    raising = fn _workspace_id, _text, _session_id -> raise "db hiccup" end

    ctx = ContextAssembler.assemble_for_input("w1", "主角现在在哪", raising)

    assert %DialogueContext{} = ctx
    refute DialogueContext.has_context?(ctx)
    assert ctx.current_work_snapshot == nil
    assert ctx.current_chapters == []
    # envelope 仍带默认策略（floor），保证下游读取安全。
    assert ctx.assembly_policy != nil
  end

  test "fetcher 返回非 {:ok,...} → 同样降级为不可用上下文" do
    bad = fn _workspace_id, _text, _session_id -> {:error, :boom} end

    ctx = ContextAssembler.assemble_for_input("w1", "x", bad)

    assert %DialogueContext{} = ctx
    refute DialogueContext.has_context?(ctx)
  end

  test "execution uses the current configured source, never an earlier stage or explicit old snapshot" do
    run = %{workspace_id: "w1", work_id: "w1", session_id: "s1", goal: %{text: "当前目标"}}
    old = %DialogueContext{work_id: "w1", current_work_snapshot: %{"title" => "旧作品"}}
    parent = self()

    reader = fn "w1", "当前目标", "s1" ->
      send(parent, :source_read)

      {:ok,
       %DialogueContext{
         work_id: "w1",
         current_work_snapshot: %{"title" => "当前作品"},
         source_status: %{work: :ok}
       }}
    end

    spec = %{context: old, context_fetcher: reader}

    assert %{current_work_snapshot: %{"title" => "当前作品"}} =
             ContextAssembler.current_for_execution(spec, run, "turn-1", "prose_writing")

    assert_received :source_read
    refute_received :source_read

    assert %{current_work_snapshot: nil} =
             ContextAssembler.current_for_execution(spec, run, "turn-2", "character_design")

    refute_received :source_read

    failed = %{spec | context_fetcher: fn _, _, _ -> raise "read failed" end}

    assert %{
             current_work_snapshot: nil,
             structured_chapters: [],
             source_status: %{work: :unavailable}
           } =
             ContextAssembler.current_for_execution(failed, run, "turn-3", "prose_writing")

    foreign = %{spec | context_fetcher: fn _, _, _ -> {:ok, %{old | work_id: "foreign"}} end}

    assert %{current_work_snapshot: nil, source_status: %{work: :unavailable}} =
             ContextAssembler.current_for_execution(foreign, run, "turn-4", "plot_outline")
  end

  test "正常 fetcher 不受影响" do
    ok = fn workspace_id, _text, _session_id ->
      {:ok,
       %NovelDomain.DialogueContext{
         work_id: workspace_id,
         current_work_snapshot: %{"title" => "作品"},
         conversation_summary: nil,
         memory_summary: nil,
         open_behavior_summary: nil,
         structured_chapters: [%{id: "fixture-chapter-1", title: "第一章", seq: 1, has_prose: true}],
         interaction_state: %{},
         source_status: %{
           work: :ok,
           conversation: :empty,
           memory: :empty,
           behavior: :empty,
           chapters: :ok,
           interaction: :empty
         }
       }}
    end

    ctx = ContextAssembler.assemble_for_input("w1", "x", ok)

    assert ctx.current_work_snapshot == %{"title" => "作品"}
    assert ctx.current_chapters == ["第一章"]
  end
end
