defmodule NovelApplication.ProfessionalWriterRequestTest do
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AuthoringCheckpoint
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.TurnExecutionService
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Compaction
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.Projection
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan

  @author_text "  继续当前章节。\r\n"
  @run %{
    run_id: "run-session",
    work_id: "work-session",
    workspace_id: "workspace-session",
    session_id: "session-session",
    parent_turn_ref: "turn-session",
    goal: %{text: "生成本章候选", version: 1},
    authority_scope: %{production_write: false, allowed_tools: ["prose_writing"]},
    budget: %{max_tool_calls: 1, max_provider_calls: 3, max_steps: 1},
    consumed_budget: %{tool_calls: 0, provider_calls: 0, execution_steps: 0}
  }

  defp execution_frame do
    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-session",
      turn_id: "turn-session",
      workspace_id: "workspace-session",
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{},
      dialogue_goal: %{summary: "重写本章"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "好的"},
      evidence_summary: %{},
      uncertainty: []
    }
  end

  defp execution_plan do
    action = %{
      action_id: "act-session",
      action_type: :capability_invocation,
      summary: "正文",
      target_ref: "prose_writing",
      write_intent: :tentative,
      risk_hint: :low,
      authoring_intent: :rewrite,
      requested_chapter_raw: "第99章",
      target_chapter: nil
    }

    %MicroPlan{
      plan_id: "plan-session",
      turn_id: "turn-session",
      frame_ref: "frame-session",
      plan_goal: %{summary: "正文"},
      risk_hint: :low,
      proposed_actions: [action]
    }
  end

  defp execute_r05_creative(tool, goal, words, opts \\ []) do
    parent = self()

    action =
      execution_plan().proposed_actions
      |> hd()
      |> Map.merge(%{
        target_ref: tool,
        summary: "生成本轮候选",
        authoring_intent: nil,
        requested_chapter_raw: nil,
        target_chapter: "第01章"
      })

    plan = %{execution_plan() | proposed_actions: [action]}

    provider =
      %Execution{
        result_fn: fn prompt ->
          provider_call_ref =
            NovelApplication.TestAgenticLoopFixtures.unique_provider_call_id("pc-r05-" <> tool)

          send(parent, {:r05_creative_prompt, tool, prompt, provider_call_ref})
          declaration = Keyword.get(opts, :used_refs, [])
          used_refs = if is_function(declaration, 1), do: declaration.(prompt), else: declaration

          {:ok,
           NovelApplication.TestAgenticLoopFixtures.native_artifact_result(
             [
               %{
                 item_id: "r05-creative-item",
                 title: "候选",
                 body: "雨停后，她合上了账本。",
                 rationale: nil
               }
             ],
             provider_call_id: provider_call_ref,
             call_id: "tool-" <> provider_call_ref
           )
           |> update_in([:tool_calls, Access.at(0), :arguments], fn arguments ->
             Map.put(arguments, :self_report, %{
               used_context_refs: used_refs
             })
           end)}
        end
      }

    {result, _trace, _transcript} =
      TurnExecutionService.execute(
        Map.merge(
          %{
            frame: execution_frame(),
            plan: plan,
            candidates: [],
            context: %DialogueContext{
              work_id: "workspace-session",
              current_chapters: ["第01章"],
              structured_chapters: [
                %{id: "chapter-r05", title: "第01章", seq: 1, summary: nil, has_prose: false}
              ]
            },
            author_input: %{text: words, turn_id: "turn-session", author_goal_text: goal},
            provider_execution: provider
          },
          Keyword.get(opts, :input, %{})
        )
      )

    assert_receive {:r05_creative_prompt, ^tool, prompt, _provider_call_ref}
    {result, prompt}
  end

  test "同一 Writer 的角色阵容与事实判断只消费一次真实读取，失败/跨作品不伪造真空" do
    parent = self()
    counter = :atomics.new(1, [])

    reader = fn work ->
      count = :atomics.add_get(counter, 1, 1)
      send(parent, {:roster_source_read, work, count})

      if count == 1,
        do: [%{name: "当轮真实角色", narrative_role: "PROTAGONIST", summary: "实际角色档案"}],
        else: []
    end

    {result, request} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text,
        input: %{character_reader: reader, ledger_reader: fn _ -> [] end}
      )

    assert result.tool_result.status == :succeeded
    scope = NovelTest.TestProviderPrompt.scope_content(request)
    assert scope["operation"]["context_text"] =~ "当轮真实角色"
    refute scope["operation"]["context_text"] =~ "承重事实缺席提示"
    assert scope["coverage"]["character_roster"] == %{"status" => "partial"}
    assert scope["coverage"]["progress_state"] == %{"status" => "complete", "count" => 0}
    assert_received {:roster_source_read, "workspace-session", 1}
    assert :atomics.get(counter, 1) == 1

    for failed <- [
          fn _ -> raise "read failed" end,
          fn _ -> nil end,
          fn _ -> [%{work_id: "foreign-work", name: "其他作品人物"}] end,
          fn _ -> :invalid end
        ] do
      {result, request} =
        execute_r05_creative("prose_writing", "生成本章候选", @author_text,
          input: %{
            character_reader: failed,
            ledger_reader: fn _ -> raise "ledger read failed" end
          }
        )

      assert result.tool_result.status == :succeeded
      scope = NovelTest.TestProviderPrompt.scope_content(request)
      assert scope["coverage"]["character_roster"] == %{"status" => "unavailable"}
      assert scope["coverage"]["progress_state"] == %{"status" => "unavailable"}
      assert scope["operation"]["context_text"] =~ "当前无法核实作品角色档案"
      refute scope["operation"]["context_text"] =~ "尚无任何角色档案"
      refute scope["operation"]["context_text"] =~ "其他作品人物"

      refute Enum.any?(
               scope["authoring_task"]["materials"],
               &(&1["kind"] in ["character_roster", "progress_state"])
             )

      for wire <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, body} = Projection.project(request, wire)
        assert Jason.encode!(body) =~ "unavailable"
      end
    end

    {_, empty_request} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text,
        input: %{character_reader: fn _ -> [] end}
      )

    empty_scope = NovelTest.TestProviderPrompt.scope_content(empty_request)
    assert empty_scope["coverage"]["character_roster"] == %{"status" => "complete", "count" => 0}
    assert empty_scope["operation"]["context_text"] =~ "尚无任何角色档案"

    {_, unread_request} = execute_r05_creative("prose_writing", "生成本章候选", @author_text)
    unread_scope = NovelTest.TestProviderPrompt.scope_content(unread_request)
    assert unread_scope["coverage"]["character_roster"] == %{"status" => "not_read"}
    refute unread_scope["operation"]["context_text"] =~ "尚无任何角色档案"
  end

  test "摘要可选部分失败、记忆单条裁剪和版本都进入真实请求的覆盖" do
    ref = "chapter:chapter-r05"
    long = String.duplicate("前", 1000) <> String.duplicate("近", 2000)
    memory_text = String.duplicate("记", 210)

    inputs = %{
      chapter_prose_reader:
        NovelApplication.TestAgenticLoopFixtures.prose_reader(fn _, ^ref -> long end),
      chapter_summary_reader: %{
        by_ref: fn _, ^ref ->
          %{
            ref: "chapter_summary:current",
            chapter_ref: ref,
            summary_text: "可用本章摘要",
            material_scope: "fragment",
            revision_base: "draft:old"
          }
        end,
        previous: fn _, _, _ -> raise "previous summary failed" end
      },
      memory_reader: fn _ ->
        %{
          world_rules: [%{id: "memory-rule", version: 3, content: memory_text}],
          style: [%{id: "style-rule", version: 2, content: "短风格"}]
        }
      end
    }

    {result, request} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text, input: inputs)

    assert result.tool_result.status == :succeeded
    scope = NovelTest.TestProviderPrompt.scope_content(request)

    assert scope["coverage"]["prior_summaries"] == %{
             "status" => "partial",
             "current" => "partial",
             "previous" => "unavailable"
           }

    assert scope["operation"]["context_text"] =~ "可用本章摘要"
    assert scope["operation"]["context_text"] =~ "不能证明覆盖省略正文"
    facts = scope["coverage"]["creative_facts"]
    assert facts["status"] == "partial"
    assert facts["versions"] == %{"memory:memory-rule" => 3}
    assert facts["returned"] == 1
    assert facts["total"] == 1
    assert scope["coverage"]["style_guide"]["versions"] == %{"memory:style-rule" => 2}
    refute scope["operation"]["context_text"] =~ memory_text

    [old_material] =
      Enum.filter(scope["authoring_task"]["materials"], &(&1["kind"] == "creative_facts"))

    assert old_material["complete?"] == false

    changed = %{
      inputs
      | memory_reader: fn _ ->
          %{
            world_rules: [%{id: "memory-rule", version: 4, content: memory_text}],
            style: [%{id: "style-rule", version: 2, content: "短风格"}]
          }
        end
    }

    {_, next_request} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text, input: changed)

    next_scope = NovelTest.TestProviderPrompt.scope_content(next_request)

    [new_material] =
      Enum.filter(next_scope["authoring_task"]["materials"], &(&1["kind"] == "creative_facts"))

    refute old_material["ref"] == new_material["ref"]
    assert next_scope["coverage"]["creative_facts"]["versions"] == %{"memory:memory-rule" => 4}

    for failed <- [
          fn _ -> raise "memory failed" end,
          fn _ -> nil end,
          fn _ -> %{world_rules: [%{work_id: "foreign", content: "跨作品材料"}]} end
        ] do
      {result, request} =
        execute_r05_creative("prose_writing", "生成本章候选", @author_text,
          input: %{inputs | memory_reader: failed}
        )

      assert result.tool_result.status == :succeeded
      scope = NovelTest.TestProviderPrompt.scope_content(request)
      assert scope["coverage"]["creative_facts"] == %{"status" => "unavailable"}
      assert scope["coverage"]["style_guide"] == %{"status" => "unavailable"}

      refute Enum.any?(
               scope["authoring_task"]["materials"],
               &(&1["kind"] in ["creative_facts", "style_guide"])
             )

      refute scope["operation"]["context_text"] =~ "跨作品材料"
    end
  end

  test "账面实际贡献版本与投影身份同源；限量省略不授完整行信用" do
    arc =
      for n <- 1..7 do
        %{
          id: "arc-#{n}",
          work_id: "workspace-session",
          ledger: "arc",
          subject_ref: "char-#{n}",
          subject_label: "弧光角色#{n}",
          status: "STALLED",
          payload: %{"last_seen_seq" => 10 - n},
          revision: n
        }
      end

    undated = %{
      id: "long-one",
      work_id: "workspace-session",
      ledger: "information",
      subject_ref: "foreshadow_long",
      subject_label: "仅计数长伏笔",
      status: "HIDDEN",
      payload: %{},
      revision: 8
    }

    irrelevant = %{
      id: "conflict",
      work_id: "workspace-session",
      ledger: "conflict",
      subject_ref: "main",
      subject_label: "正文不直接消费主线账",
      status: "ACTIVE",
      payload: %{},
      revision: 9
    }

    rows = arc ++ [undated, irrelevant]

    execute = fn rows ->
      {result, request} =
        execute_r05_creative("prose_writing", "生成本章候选", @author_text,
          input: %{ledger_reader: fn "workspace-session" -> rows end}
        )

      assert result.tool_result.status == :succeeded
      scope = NovelTest.TestProviderPrompt.scope_content(request)

      [material] =
        Enum.filter(scope["authoring_task"]["materials"], &(&1["kind"] == "progress_state"))

      {request, scope, material}
    end

    {request, old, material} = execute.(rows)
    coverage = old["coverage"]["progress_state"]
    assert coverage["status"] == "partial"
    assert coverage["returned"] == 7
    assert coverage["total"] == 9
    assert coverage["versions"] == for(n <- 1..6, into: %{}, do: {"ledger:arc:char-#{n}", n})
    assert coverage["aggregate_versions"] == %{"ledger:information:foreshadow_long" => 8}
    assert coverage["version_status"] == "known"
    assert material["complete?"] == false
    refute old["operation"]["progress_state"] =~ "弧光角色7"
    refute old["operation"]["progress_state"] =~ "仅计数长伏笔"
    assert old["operation"]["progress_state"] =~ "另有 1 条长线伏笔"
    refute old["operation"]["progress_state"] =~ "正文不直接消费主线账"
    assert {:error, _} = RequestIR.validate_used_refs(request, ["ledger:arc:char-1"])
    assert :ok = RequestIR.validate_used_refs(request, [material["ref"]])

    changed = List.update_at(rows, 0, &Map.put(&1, :revision, 11))
    {_, fresh, fresh_material} = execute.(changed)
    assert fresh["operation"]["progress_state"] == old["operation"]["progress_state"]
    assert fresh["coverage"]["progress_state"]["versions"]["ledger:arc:char-1"] == 11
    refute fresh_material["ref"] == material["ref"]

    omitted = List.update_at(rows, 6, &Map.put(&1, :revision, 20))
    {_, _, omitted_material} = execute.(omitted)
    assert omitted_material["ref"] == material["ref"]

    unknown = List.update_at(rows, 0, &Map.delete(&1, :revision))
    {_, unknown_scope, _} = execute.(unknown)
    assert unknown_scope["coverage"]["progress_state"]["version_status"] == "unavailable"

    refute Map.has_key?(
             unknown_scope["coverage"]["progress_state"]["versions"],
             "ledger:arc:char-1"
           )
  end

  test "规划账面聚合只授予真实贡献依据，不将统计成员伪装为完整对象" do
    rows = [
      %{
        ledger: "arc",
        subject_ref: "char-a",
        subject_label: "推进角色",
        status: "ON_TRACK",
        payload: %{},
        revision: 2
      },
      %{
        ledger: "arc",
        subject_ref: "char-z",
        subject_label: "已退场角色",
        status: "RETIRED",
        payload: %{},
        revision: 3
      },
      %{
        ledger: "conflict",
        subject_ref: "main",
        subject_label: "主线",
        status: "ACTIVE",
        payload: %{"last_advanced_seq" => 4},
        revision: 5
      },
      %{
        ledger: "promise",
        subject_ref: "genre",
        subject_label: "题材承诺",
        status: "OPEN",
        payload: %{},
        revision: 7
      },
      %{
        ledger: "emotion_curve",
        subject_ref: "chapter-1",
        subject_label: "第一章情绪",
        status: "MATCHED",
        payload: %{},
        revision: 11
      },
      %{
        ledger: "emotion_curve",
        subject_ref: "chapter-2",
        subject_label: "第二章情绪",
        status: "DEVIATED",
        payload: %{},
        revision: 13
      },
      %{
        ledger: "information",
        subject_ref: "foreshadow_dated",
        subject_label: "近期伏笔",
        status: "HIDDEN",
        payload: %{"planned_reveal" => %{"kind" => "chapter", "seq" => 9}},
        revision: 17
      },
      %{
        ledger: "information",
        subject_ref: "foreshadow_long",
        subject_label: "长期伏笔",
        status: "HIDDEN",
        payload: %{},
        revision: 19
      }
    ]

    {result, request} =
      execute_r05_creative("plot_outline", "规划后续章节", @author_text,
        input: %{ledger_reader: fn "workspace-session" -> rows end}
      )

    assert result.tool_result.status == :succeeded
    scope = NovelTest.TestProviderPrompt.scope_content(request)
    coverage = scope["coverage"]["progress_state"]
    assert coverage["status"] == "partial"
    assert coverage["returned"] == 7
    assert coverage["total"] == 8

    assert coverage["versions"] == %{
             "ledger:arc:char-a" => 2,
             "ledger:conflict:main" => 5,
             "ledger:promise:genre" => 7
           }

    assert coverage["aggregate_versions"] == %{
             "ledger:emotion_curve:chapter-1" => 11,
             "ledger:emotion_curve:chapter-2" => 13,
             "ledger:information:foreshadow_dated" => 17,
             "ledger:information:foreshadow_long" => 19
           }

    text = scope["operation"]["progress_state"]
    assert text =~ "推进角色"
    assert text =~ "符合1/偏差1"
    assert text =~ "未回收伏笔 2 条"
    refute text =~ "已退场角色"
    refute text =~ "第一章情绪"
    assert {:error, _} = RequestIR.validate_used_refs(request, ["ledger:emotion_curve:chapter-1"])

    for target <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, wire} = Projection.project(request, target)
      assert Jason.encode!(wire) =~ "aggregate_versions"
      assert Jason.encode!(wire) =~ "ledger:emotion_curve:chapter-1"
    end
  end

  test "不消费角色与账本的能力不调用实际读口" do
    parent = self()

    reader = fn _ ->
      send(parent, :unexpected_read)
      []
    end

    assert NovelApplication.ContextAssembler.creative_list_sources("work", "text_analysis", %{
             character_reader: reader,
             ledger_reader: reader
           }) == %{}

    refute_received :unexpected_read
  end

  describe "TurnExecutionService canonical transcript" do
    test "R05: 专业任务使用已绑定目标，机械动作摘要不覆盖卷级边界" do
      goal = "只生成第一卷蓝图，不新建章节。"
      {result, prompt} = execute_r05_creative("plot_outline", goal, "先讨论卷的目标。")
      assert result.tool_result.status == :succeeded
      task = NovelTest.TestProviderPrompt.scope_content(prompt)["authoring_task"]
      assert task["kind"] == "outline"
      assert task["scope"]["object_kind"] == "outline"
      assert task["author_goal"] == goal
    end

    test "R05: 真实目标等于作者原文时使用受理来源，三 wire 原字节仍只有一份" do
      words = "  只规划第一卷 R05GOALSOURCE91。\r\n\n"

      {result, prompt} =
        execute_r05_creative("plot_outline", words, words,
          input: %{
            author_input: %{
              text: words,
              turn_id: "turn-session",
              author_goal_text: words,
              author_goal_source_ref: "turn-session"
            }
          }
        )

      assert result.tool_result.status == :succeeded
      assert NovelTest.TestProviderPrompt.author_text(prompt) == words
      scope = NovelTest.TestProviderPrompt.scope_content(prompt)

      assert scope["authoring_task"]["author_goal"] == %{
               "source_input_ref" => "turn-session"
             }

      refute Jason.encode!(scope) =~ "R05GOALSOURCE91"

      for wire <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, body} = Projection.project(prompt, wire)
        assert length(String.split(Jason.encode!(body), "R05GOALSOURCE91")) == 2
      end
    end

    test "R05: 当前作者原字节只从 author 消息进入三 wire，无方向时不复制到执行简述" do
      words = "  请保持克制 R05AUTHORONLY91\r\n\n"
      {result, prompt} = execute_r05_creative("prose_writing", "生成第一章首稿候选", words)
      assert result.tool_result.status == :succeeded
      assert NovelTest.TestProviderPrompt.author_text(prompt) == words
      scope = NovelTest.TestProviderPrompt.scope_content(prompt)
      refute Jason.encode!(scope) =~ "R05AUTHORONLY91"

      for wire <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, body} = Projection.project(prompt, wire)
        assert length(String.split(Jason.encode!(body), "R05AUTHORONLY91")) == 2
      end
    end
  end

  test "R05: writer 材料只来自本次可见读叶，partial 与隐藏或仅引用分开" do
    ir = observation_ir()
    assert :ok = RequestIR.validate(ir)

    {result, prompt} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text,
        input: %{request_ir: ir, agent_run: @run, observations: [raw_observation()]}
      )

    assert result.tool_result.status == :succeeded
    task = NovelTest.TestProviderPrompt.scope_content(prompt)["authoring_task"]
    materials = task["materials"]
    # 一次成功只消耗一次调用；允许的原生纠错上限独立保留。
    assert result.trace_summary.execution_counts.provider_calls == 1
    assert result.trace_summary.provider_call_budget.writer == 2
    assert result.trace_summary.provider_call_budget.evaluator == 0

    partial = Enum.find(materials, &(&1["ref"] == "chapter:visible-page"))
    assert partial
    assert partial["complete?"] == false
    assert Enum.any?(materials, &(&1["ref"] == "memory:application-read"))

    for excluded <- [
          "chapter:hidden-page",
          "chapter:ref-only",
          "chapter:raw-only",
          "observation:raw-only"
        ] do
      refute Enum.any?(materials, &(&1["ref"] == excluded))
    end

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = Projection.project(prompt, wire)
      bytes = Jason.encode!(body)
      assert length(String.split(bytes, "VISIBLEPAGE91")) == 2
      assert length(String.split(bytes, "APPLICATIONPAGE91")) == 2
      refute bytes =~ "HIDDENPAGE91"
      refute bytes =~ "RAWSNAPSHOT91"
    end
  end

  test "R05: writer 自报只按请求中可见来源授信，application 与 native 不混归" do
    claims = [
      "chapter:visible-page",
      "memory:application-read",
      "chapter:hidden-page",
      "chapter:ref-only",
      "chapter:raw-only",
      "lineage:only",
      "turn:turn-session"
    ]

    valid_claims = ["chapter:visible-page", "memory:application-read"]

    declaration = fn prompt ->
      corrected? =
        Enum.any?(prompt.messages, fn message ->
          Enum.any?(message.blocks, fn
            %{
              type: "validation_result",
              status: "failed",
              reason_code: "used_context_refs_invalid"
            } ->
              true

            _ ->
              false
          end)
        end)

      if corrected?, do: valid_claims, else: claims
    end

    {result, _prompt} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text,
        input: %{
          request_ir: observation_ir(),
          agent_run: @run,
          observations: [raw_observation()],
          source_turn_ref: "lineage:only"
        },
        used_refs: declaration
      )

    assert_receive {:r05_creative_prompt, "prose_writing", corrected, accepted_call_ref}

    rejected =
      for %{role: "assistant", blocks: blocks} <- corrected.messages,
          %{type: "tool_call", name: "submit_tentative_artifact", arguments: arguments} <- blocks,
          do: arguments

    assert [original] = rejected
    assert original["self_report"]["used_context_refs"] == claims

    assert [_failure] =
             for(
               %{role: "tool", blocks: blocks} <- corrected.messages,
               %{
                 type: "validation_result",
                 status: "failed",
                 reason_code: "used_context_refs_invalid"
               } = failure <- blocks,
               do: failure
             )

    trace = result.trace_summary
    assert "memory:application-read" in trace.request_base_refs
    assert "chapter:visible-page" in trace.request_observation_refs
    refute "chapter:visible-page" in trace.request_base_refs
    refute "memory:application-read" in trace.request_observation_refs

    assert Enum.sort(trace.used_context_refs) == [
             "chapter:visible-page",
             "memory:application-read"
           ]

    assert trace.unbound_context_refs == []
    assert trace.used_context_refs_validation == "ok"
    assert trace.execution_counts.provider_calls == 2
    assert trace.provider_call_budget.writer == 2
    assert trace.used_context_refs_provider_call_ref == accepted_call_ref
  end

  @tag :r05_observation_identity
  test "R05: 真实原生观察身份在 Writer 接收与证据归属中保持同一资格" do
    observation_ref = "observation:chapter-read-identity"
    source_ref = "chapter:identity-source"
    call_id = "call-native-identity"
    {:ok, transcript} = AuthoringTranscript.from_request_ir(observation_ir())

    transcript =
      transcript
      |> AuthoringTranscript.append_provider_result(%{
        provider_call_id: "pc-native-identity",
        tool_calls: [
          %{id: call_id, name: "chapter_read", arguments: %{query: "第01章"}}
        ]
      })
      |> AuthoringTranscript.append_observation(call_id, %{
        status: "ok",
        source_refs: [%{ref: source_ref}],
        coverage: %{complete?: true},
        content: %{
          tool: "chapter_read",
          observation_ref: observation_ref,
          summary: "IDENTITYREAD91：她在本章末尾发现账本少了一页。",
          facts: %{chapter_ref: source_ref, body: "账本末页留下了一道整齐的撕痕。"}
        }
      })

    assert observation_ref in transcript.observation_refs
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)

    {result, prompt} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text,
        input: %{request_ir: ir, agent_run: @run},
        used_refs: [observation_ref]
      )

    assert observation_ref in RequestIR.usable_observation_refs(prompt)
    assert result.tool_result.status == :succeeded
    assert result.trace_summary.execution_counts.provider_calls == 1
    assert result.tool_result.output.self_report.used_context_refs == [observation_ref]

    task = NovelTest.TestProviderPrompt.scope_content(prompt)["authoring_task"]
    refute Enum.any?(task["materials"], &(&1["ref"] == observation_ref))

    trace = result.trace_summary
    refute observation_ref in trace.request_base_refs
    assert source_ref in trace.request_observation_refs
    assert observation_ref in trace.request_observation_refs
    assert trace.used_context_refs == [observation_ref]
    assert trace.unbound_context_refs == []
    assert trace.used_context_refs_validation == "ok"
  end

  @tag :r05_base_scope_trace
  test "R05: 可见历史 Base 不因 JSON 恢复取得新操作的当前资格" do
    for mode <- [:visible, :json_restored] do
      {ir, ref} = base_scope_ir(mode)

      {result, prompt} =
        execute_r05_creative("prose_writing", "生成本章候选", @author_text,
          input: %{request_ir: ir, agent_run: @run},
          used_refs: [ref]
        )

      assert result.tool_result.status == :failed
      assert result.trace_summary.execution_counts.provider_calls == 2
      assert_receive {:r05_creative_prompt, "prose_writing", corrected, _call_ref}

      assert Enum.any?(corrected.messages, fn message ->
               Enum.any?(
                 message.blocks,
                 &match?(
                   %{
                     type: "validation_result",
                     status: "failed",
                     reason_code: "used_context_refs_invalid"
                   },
                   &1
                 )
               )
             end)

      task = NovelTest.TestProviderPrompt.scope_content(prompt)["authoring_task"]
      refute Enum.any?(task["materials"], &(&1["ref"] == ref))
      refute ref in result.trace_summary.request_base_refs
      refute ref in result.trace_summary.request_observation_refs
      assert Enum.any?(prompt.refs.base_refs, &(&1.ref == ref))
      assert {:ok, wire} = Projection.project(prompt, "chat_completions")
      assert Jason.encode!(wire) =~ "BASEORIGINAL91"
    end
  end

  @tag :r05_base_scope_trace
  test "R05: 已隐藏 Base 不能由累计目录或新 Scope 的来源引用恢复资格" do
    for mode <- [:hidden, :source_only] do
      {ir, ref} = base_scope_ir(mode)

      {result, prompt} =
        execute_r05_creative("prose_writing", "生成本章候选", @author_text,
          input: %{request_ir: ir, agent_run: @run},
          used_refs: [ref]
        )

      assert result.tool_result.status == :failed
      assert result.trace_summary.execution_counts.provider_calls == 2
      assert_receive {:r05_creative_prompt, "prose_writing", corrected, _call_ref}

      assert Enum.any?(corrected.messages, fn message ->
               Enum.any?(message.blocks, fn
                 %{
                   type: "validation_result",
                   status: "failed",
                   reason_code: "used_context_refs_invalid"
                 } ->
                   true

                 _ ->
                   false
               end)
             end)

      refute ref in result.trace_summary.request_base_refs
      refute ref in result.trace_summary.request_observation_refs
      assert {:ok, wire} = Projection.project(prompt, "chat_completions")
      refute Jason.encode!(wire) =~ "BASEORIGINAL91"
    end
  end

  @tag :r05_base_scope_trace
  test "R05: 实际重新供应只取得所属操作的 Base 资格，不自动传给后续 Writer" do
    {ir, ref} = base_scope_ir(:resupplied)
    assert Enum.any?(RequestIR.usable_base_refs(ir), &(&1.ref == ref))

    {result, prompt} =
      execute_r05_creative("prose_writing", "生成本章候选", @author_text,
        input: %{request_ir: ir, agent_run: @run},
        used_refs: [ref]
      )

    assert result.tool_result.status == :failed
    assert result.trace_summary.execution_counts.provider_calls == 2
    assert_receive {:r05_creative_prompt, "prose_writing", corrected, _call_ref}

    assert Enum.any?(corrected.messages, fn message ->
             Enum.any?(
               message.blocks,
               &match?(
                 %{
                   type: "validation_result",
                   status: "failed",
                   reason_code: "used_context_refs_invalid"
                 },
                 &1
               )
             )
           end)

    refute ref in result.trace_summary.request_base_refs
    refute ref in result.trace_summary.request_observation_refs
    assert Enum.any?(prompt.refs.base_refs, &(&1.ref == ref))

    assert {:ok, wire} = Projection.project(prompt, "chat_completions")
    refute Jason.encode!(wire) =~ "BASEORIGINAL91"
    assert Jason.encode!(wire) =~ "BASERESUPPLIED91"
  end

  test "R05: 写前使命只绑定本次可见读叶，隐藏和纯引用不成为依据" do
    parent = self()
    {:ok, transcript} = NovelApplication.AuthoringTranscript.from_request_ir(observation_ir())

    run =
      @run
      |> Map.put(:profile_ref, "judgment_loop_v1")
      |> put_in([:authority_scope, :allowed_tools], ["plot_outline"])

    input =
      NovelApplication.TestAgenticLoopFixtures.planning_mission_input(
        run,
        @author_text,
        "turn-session",
        transcript: transcript
      )

    provider = %Execution{
      result_fn: fn prompt ->
        send(parent, {:r05_visible_mission, prompt})

        {:ok,
         %{
           provider_call_id: "pc-r05-visible-mission",
           content: "",
           tool_calls:
             NovelApplication.TestAgenticLoopFixtures.native_tool_calls("planning_mission", %{
               author_reasoning: "只依照本次实际可见的材料安排推进。",
               statement: "沿已读材料推进当前冲突。",
               must_advance: [
                 %{text: "推进当前已读页的冲突", basis_ref: "chapter:visible-page"},
                 %{text: "保留真实读取的设定", basis_ref: "memory:application-read"},
                 %{text: "隐藏原页不得作为依据", basis_ref: "chapter:hidden-page"},
                 %{text: "纯索引不得作为正文依据", basis_ref: "chapter:ref-only"}
               ],
               must_avoid: [],
               confidence: 0.9
             })
         }}
      end
    }

    provider = Execution.with_event_sink(provider, fn _ -> :ok end)

    assert {:ok, %{mission: mission} = judgment} =
             NovelApplication.JudgmentProtocol.request_judgment(provider, %{}, input)

    assert Enum.map(mission.must_advance, & &1["basis_ref"]) ==
             ["chapter:visible-page", "memory:application-read"]

    [page, application] = mission.must_advance
    assert page["basis_label"] =~ "正文第 68–80 字符 / 共 160 字符"
    assert page["basis_label"] =~ "只读取本页"
    refute page["basis_label"] =~ "VISIBLEPAGE91"
    assert application["basis_label"] =~ "APPLICATIONPAGE91"

    assert length(mission.dropped) == 2
    assert judgment.provider_call_count == 1
    assert_receive {:r05_visible_mission, prompt}
    scope = NovelTest.TestProviderPrompt.scope_content(prompt)
    assert get_in(scope, ["operation", "mission_inputs", "items"]) == []

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = Projection.project(prompt, wire)
      bytes = Jason.encode!(body)
      assert length(String.split(bytes, "VISIBLEPAGE91")) == 2
      assert length(String.split(bytes, "APPLICATIONPAGE91")) == 2
      refute bytes =~ "HIDDENPAGE91"
    end
  end

  defp base_scope_ir(mode) do
    ref = "memory:scope-body"
    refs = [%{ref: ref, version: 1}]

    transcript =
      AuthoringTranscript.new(@run,
        base_text: RequestIR.application_base_text(),
        base_refs: refs,
        author_text: "先核对已供应的连续性材料。",
        author_turn_ref: "turn-base-prior",
        system: RequestIR.system_envelope(instructions: "按实际供应材料创作。"),
        initial_scope: %{
          content: %{
            work_id: @run.work_id,
            operation: %{
              role: "creative_execution",
              context_text: "BASEORIGINAL91：她此前把账本藏在书架后。"
            }
          },
          versions: %{"scope_revision" => 1},
          source_refs: refs
        }
      )

    assert {:ok, original} = AuthoringTranscript.to_request_ir(transcript)
    old_scope = Enum.find(original.messages, &(&1.role == "scope_update"))

    text =
      if mode == :resupplied,
        do: "BASERESUPPLIED91：本次重新供应的材料明确账本已移到抽屉。",
        else: "本轮写作目标已受理。"

    transcript =
      transcript
      |> AuthoringTranscript.append_author_turn(@author_text, "turn-session")
      |> AuthoringTranscript.append_scope_update(
        %{work_id: @run.work_id, operation: %{role: "creative_execution", context_text: text}},
        %{"scope_revision" => 2},
        if(mode in [:source_only, :resupplied], do: refs, else: []),
        if(mode == :resupplied, do: refs, else: [])
      )

    transcript =
      if mode in [:hidden, :source_only, :resupplied] do
        covers = %{call_ids: [], message_refs: [MessageCoverage.selector(old_scope)]}
        {source_refs, versions} = Compaction.evidence(transcript.messages, covers)

        assert {:ok, compacted} =
                 AuthoringTranscript.compact(
                   transcript,
                   covers,
                   source_refs,
                   versions,
                   ["旧材料已压缩，原文可按来源回查。"],
                   "早先供应过连续性材料。"
                 )

        compacted
      else
        transcript
      end

    transcript =
      if mode == :json_restored do
        encoded =
          transcript |> AuthoringCheckpoint.checkpoint() |> Jason.encode!() |> Jason.decode!()

        assert {:ok, restored} = AuthoringTranscript.restore(encoded)
        restored
      else
        transcript
      end

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)
    assert %{ref: ref, version: 1} in ir.refs.base_refs
    {ir, ref}
  end

  defp observation_ir do
    hidden = %{
      status: "ok",
      source_refs: [%{ref: "chapter:hidden-page"}],
      content: %{summary: "HIDDENPAGE91", tool: "chapter_read", facts: %{}}
    }

    visible = %{
      status: "partial",
      source_refs: [%{ref: "chapter:visible-page"}],
      coverage: %{
        complete?: false,
        chapter_ref: "chapter:visible-page",
        prose_range: %{start: 68, end: 80},
        prose_total_chars: 160
      },
      omissions: ["只读取本页"],
      next_offset: 80,
      content: %{summary: "VISIBLEPAGE91", tool: "chapter_read", facts: %{}}
    }

    ref_only = %{
      status: "ok",
      source_refs: [%{ref: "chapter:ref-only"}],
      content: %{tool: "chapter_read", query: "仅索引", facts: %{}}
    }

    application = %{
      status: "ok",
      source_refs: [%{ref: "memory:application-read"}],
      coverage: %{complete?: true},
      content: %{summary: "APPLICATIONPAGE91", tool: "memory_recall", facts: %{}}
    }

    messages =
      [
        RequestIR.message(:application_base, :application, [RequestIR.text_block("应用材料按真实来源供应。")]),
        author_message("prior-run", 1, "turn-prior", "之前读取过一页。", "completed")
      ] ++
        read_messages("prior-run", 2, "call-hidden", hidden, "completed") ++
        [author_message("run-session", 1, "turn-session", @author_text, "running")] ++
        read_messages("run-session", 2, "call-visible", visible, "running") ++
        read_messages("run-session", 4, "call-ref-only", ref_only, "running") ++
        [
          RequestIR.message(
            :scope_update,
            :application,
            [
              RequestIR.scope_block(%{
                work_id: @run.work_id,
                operation: %{
                  role: "planned_exploration",
                  plan_ref: "plan-session",
                  plan_version: 1,
                  step_ref: "read-application",
                  observation_ref: "application-read"
                },
                facts: %{exploration_result: application}
              })
            ],
            %{
              source_refs: application.source_refs,
              base_refs: application.source_refs,
              versions: %{"scope_revision" => 1},
              canonical_ref: coordinate("run-session", 6, "running")
            }
          ),
          RequestIR.message(
            :checkpoint,
            :application,
            [
              RequestIR.checkpoint_block(
                %{call_ids: ["call-hidden"], message_refs: []},
                [%{ref: "chapter:hidden-page"}],
                %{},
                ["旧页已压缩，原文可回查。"],
                "旧读取摘要"
              )
            ],
            %{canonical_ref: coordinate("run-session", 7, "running")}
          )
        ]

    RequestIR.new(%{
      run: RequestIR.run_envelope(@run),
      system: RequestIR.system_envelope(instructions: "按当前作者目标生成候选。"),
      messages: messages,
      tools: [],
      refs: %{
        base_refs: [%{ref: "memory:application-read"}, %{ref: "lineage:only"}],
        observation_refs: [
          %{ref: "chapter:hidden-page"},
          %{ref: "chapter:visible-page"},
          %{ref: "chapter:ref-only"}
        ],
        used_refs: []
      }
    })
  end

  defp author_message(run_id, sequence, turn, text, status) do
    RequestIR.message(:user, :author, [RequestIR.text_block(text)], %{
      source_refs: [%{ref: turn}],
      canonical_ref: coordinate(run_id, sequence, status)
    })
  end

  defp read_messages(run_id, sequence, call_id, payload, status) do
    [
      RequestIR.message(
        :assistant,
        :model,
        [RequestIR.tool_call_block("chapter_read", %{}, call_id)],
        %{canonical_ref: coordinate(run_id, sequence, status)}
      ),
      RequestIR.message(:tool, :tool_result, [RequestIR.observation_block(call_id, payload)], %{
        canonical_ref: coordinate(run_id, sequence + 1, status)
      })
    ]
  end

  defp coordinate(run_id, sequence, status) do
    %{
      run_id: run_id,
      run_sequence: sequence,
      run_status: status,
      work_id: @run.work_id,
      workspace_id: @run.workspace_id,
      session_id: @run.session_id,
      parent_turn_ref: if(run_id == "run-session", do: "turn-session", else: "turn-prior")
    }
  end

  defp raw_observation do
    %NovelDomain.AgentObservation{
      observation_id: "raw-only",
      run_ref: @run.run_id,
      step_ref: "step-raw-only",
      observation_type: :tool_fact,
      source_ref: "step-raw-only",
      summary: "RAWSNAPSHOT91",
      structured_payload: %{source_refs: ["chapter:raw-only"]}
    }
  end
end
