defmodule NovelApplication.ToolProvenanceTest do
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Toolbox
  alias NovelApplication.CapabilityRegistry
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TurnExecutionService
  alias NovelCommon.Contracts.CapabilityRegistryEntry
  alias NovelCommon.Contracts.ToolRequest
  alias NovelCommon.Contracts.ToolResult
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan
  alias NovelDomain.OrchestratorDecision

  # ── Registry ──────────────────────────────────

  describe "CapabilityRegistry" do
    test "lists registered tools" do
      tools = CapabilityRegistry.list()
      assert "text_analysis" in tools
      assert "character_roster" in tools
      assert "disabled_tool" in tools
      assert "deprecated_tool" in tools
      refute ("creative_" <> "generation") in tools
    end

    test "get returns entry for known tool" do
      entry = CapabilityRegistry.get("text_analysis")
      assert %CapabilityRegistryEntry{} = entry
      assert entry.tool_name == "text_analysis"
      assert entry.tool_version == "1.0.0"
      assert entry.status == :active
    end

    test "get returns nil for unknown tool" do
      assert CapabilityRegistry.get("nonexistent") == nil
    end

    test "dispatchable? returns true for active tools" do
      assert CapabilityRegistry.dispatchable?("text_analysis")
    end

    test "dispatchable? returns false for disabled tools" do
      refute CapabilityRegistry.dispatchable?("disabled_tool")
    end

    test "deprecated fixture 可列举/可查询但不可分发（ADR-0011 #1）" do
      entry = CapabilityRegistry.get("deprecated_tool")
      assert %CapabilityRegistryEntry{} = entry
      assert entry.status == :deprecated
      refute CapabilityRegistry.dispatchable?("deprecated_tool")
    end

    test "dispatchable? returns false for unknown tools" do
      refute CapabilityRegistry.dispatchable?("nonexistent")
    end

    test "grants_valid? checks read scopes" do
      assert CapabilityRegistry.grants_valid?("text_analysis", ["author_text"], [])
      assert CapabilityRegistry.grants_valid?("character_roster", ["character_list"], [])
      refute CapabilityRegistry.grants_valid?("text_analysis", ["admin_access"], [])
    end

    test "grants_valid? rejects write scopes for read-only tool" do
      refute CapabilityRegistry.grants_valid?("text_analysis", [], ["production_write"])
      refute CapabilityRegistry.grants_valid?("character_roster", [], ["character_profile"])
    end

    test "grants_valid? returns false for unknown tool" do
      refute CapabilityRegistry.grants_valid?("unknown", [], [])
    end
  end

  # ── Toolbox ───────────────────────────────────

  describe "Toolbox" do
    test "executes valid tool request and returns ToolResult" do
      req = %ToolRequest{
        tool_request_id: "tq-test-1",
        turn_id: "t-test",
        frame_ref: "f-test",
        decision_ref: "d-test",
        tool_name: "text_analysis",
        tool_version: "1.0.0",
        input: %{"text" => "这是一段测试文本，用于验证工具执行", "genre" => "test"},
        read_scope_grants: ["author_text"],
        write_scope_grants: [],
        idempotency_key: "idem-1",
        created_at: DateTime.utc_now()
      }

      result = Toolbox.execute(req)

      assert %ToolResult{} = result
      assert result.status == :succeeded
      assert result.tool_request_ref == "tq-test-1"
      assert result.tool_name == "text_analysis"
      assert is_map(result.output)
      assert result.output.word_count > 0
    end

    test "rejects unknown tool" do
      req = %ToolRequest{
        tool_request_id: "tq-unknown",
        turn_id: "t",
        frame_ref: "f",
        decision_ref: "d",
        tool_name: "nonexistent",
        tool_version: "1",
        input: %{},
        read_scope_grants: [],
        write_scope_grants: [],
        idempotency_key: "idem",
        created_at: DateTime.utc_now()
      }

      result = Toolbox.execute(req)
      assert result.status == :failed
      assert result.errors != []
    end

    test "rejects disabled tool" do
      req = %ToolRequest{
        tool_request_id: "tq-disabled",
        turn_id: "t",
        frame_ref: "f",
        decision_ref: "d",
        tool_name: "disabled_tool",
        tool_version: "1",
        input: %{},
        read_scope_grants: [],
        write_scope_grants: [],
        idempotency_key: "idem",
        created_at: DateTime.utc_now()
      }

      result = Toolbox.execute(req)
      assert result.status == :failed
      assert Enum.any?(result.errors, &(&1.code == "tool_not_dispatchable"))
    end

    test "rejects deprecated tool（ADR-0011 #1：deprecated 与 disabled 同保守降级）" do
      req = %ToolRequest{
        tool_request_id: "tq-deprecated",
        turn_id: "t",
        frame_ref: "f",
        decision_ref: "d",
        tool_name: "deprecated_tool",
        tool_version: "0.9.0",
        input: %{},
        read_scope_grants: [],
        write_scope_grants: [],
        idempotency_key: "idem",
        created_at: DateTime.utc_now()
      }

      result = Toolbox.execute(req)
      assert result.status == :failed
      assert Enum.any?(result.errors, &(&1.code == "tool_not_dispatchable"))
    end

    test "rejects grant scope violation" do
      req = %ToolRequest{
        tool_request_id: "tq-scope",
        turn_id: "t",
        frame_ref: "f",
        decision_ref: "d",
        tool_name: "text_analysis",
        tool_version: "1",
        input: %{},
        read_scope_grants: ["admin_access"],
        write_scope_grants: [],
        idempotency_key: "idem",
        created_at: DateTime.utc_now()
      }

      result = Toolbox.execute(req)
      assert result.status == :failed
      assert Enum.any?(result.errors, &(&1.code == "grant_scope_violation"))
    end

    test "ToolResult not adoption — result has no production fact" do
      req = %ToolRequest{
        tool_request_id: "tq-adopt",
        turn_id: "t",
        frame_ref: "f",
        decision_ref: "d",
        tool_name: "text_analysis",
        tool_version: "1",
        input: %{"text" => "test content"},
        read_scope_grants: ["author_text"],
        write_scope_grants: [],
        idempotency_key: "idem",
        created_at: DateTime.utc_now()
      }

      result = Toolbox.execute(req)

      assert result.status == :succeeded
      # state_delta is observation, not production write
      refute Enum.any?(result.state_delta, &(&1[:type] == :production_write))
      # artifact_refs is empty (no artifacts created)
      assert result.artifact_refs == []
    end

    test "character_roster returns scoped read-only character facts" do
      req = %ToolRequest{
        tool_request_id: "tq-character-roster",
        turn_id: "t",
        frame_ref: "f",
        decision_ref: "d",
        tool_name: "character_roster",
        tool_version: "1.0.0",
        input: %{
          "characters" => [
            %{
              id: "internal-id-not-output",
              name: "林澈",
              role: "主角",
              summary: "追查灵源矿区真相",
              aliases: ["林烬"],
              status: "ACCEPTED"
            }
          ]
        },
        read_scope_grants: ["character_list"],
        write_scope_grants: [],
        idempotency_key: "idem",
        created_at: DateTime.utc_now()
      }

      result = Toolbox.execute(req)

      assert result.status == :succeeded
      assert result.tool_name == "character_roster"
      assert result.state_delta == []
      assert result.artifact_refs == []
      assert result.output.character_count == 1

      assert [%{name: "林澈", role: "主角", summary: "追查灵源矿区真相"}] =
               result.output.characters

      refute inspect(result.output) =~ "internal-id-not-output"

      for status <- ["unavailable", "not_read"] do
        failed = %{
          req
          | input: %{
              "characters" => [],
              "material_coverage" => %{"character_roster" => %{"status" => status}}
            }
        }

        result = Toolbox.execute(failed)
        assert result.status == :failed
        assert result.output == nil
        assert [%{code: "character_roster_unavailable"}] = result.errors
        assert result.state_delta == []
        assert result.artifact_refs == []
      end

      empty = %{
        req
        | input: %{
            "characters" => [],
            "material_coverage" => %{
              "character_roster" => %{"status" => "complete", "count" => 0}
            }
          }
      }

      assert %{status: :succeeded, output: %{empty: true, character_count: 0}} =
               Toolbox.execute(empty)
    end
  end

  # ── ToolRequest invariants ────────────────────

  describe "ToolRequest invariants" do
    test "ToolRequest must have decision_ref" do
      # ToolRequest struct requires decision_ref in @enforce_keys
      assert_raise ArgumentError, fn ->
        struct!(ToolRequest,
          tool_request_id: "x",
          turn_id: "x",
          frame_ref: "x",
          tool_name: "x",
          tool_version: "1"
        )
      end
    end

    test "decision_ref links request to orchestrator decision" do
      decision_id = "decision-123"

      req = %ToolRequest{
        tool_request_id: "tq-link",
        turn_id: "t",
        frame_ref: "f",
        decision_ref: decision_id,
        tool_name: "text_analysis",
        tool_version: "1.0.0",
        idempotency_key: "idem",
        created_at: DateTime.utc_now()
      }

      assert req.decision_ref == decision_id
    end
  end

  # ── OrchestratorDecision allow_tool ────────────

  describe "OrchestratorDecision allow_tool" do
    test "allow_tool decision has no blocking gate" do
      decision = %OrchestratorDecision{
        decision_id: "d-allow",
        turn_id: "t",
        frame_ref: "f",
        decision_type: :allow_tool,
        decision_status: :decided,
        reason_codes: ["gates_passed", "tool:text_analysis"]
      }

      refute OrchestratorDecision.blocks_execution?(decision)
      assert decision.first_blocking_gate == nil
    end

    test "truthfulness_constraints for allow_tool include result_not_adoption" do
      decision = %OrchestratorDecision{
        decision_id: "d",
        turn_id: "t",
        frame_ref: "f",
        decision_type: :allow_tool,
        decision_status: :decided,
        reason_codes: []
      }

      constraints = OrchestratorDecision.truthfulness_constraints(decision)
      assert "result_not_adoption" in constraints
    end
  end

  # ── checkpoint 2：续写连贯（prose_writing 带本章已采纳正文，基于前文衔接）──

  describe "TurnExecutionService continuation continuity" do
    @prior "林澈拔出阵钉，黑暗骤然裂开一线幽蓝，照亮墙上密密麻麻、尚未结清的灵气欠条。"

    test "continuation prose_writing prompt includes target chapter prior prose" do
      tool_prompt =
        first_tool_prompt(:continuation, "第01章：底层灵气账单", "接着第一章往下写", fn _w, _t ->
          @prior
        end)

      assert tool_prompt =~ "本章已采纳正文"

      # B27 CP3b：材料标题不再写操作指令，续写语义由共享 operation_rules 提供
      assert tool_prompt =~ "本轮为续写"
      refute tool_prompt =~ "请在其后自然衔接续写"
      assert tool_prompt =~ @prior
    end

    test "rewrite prose_writing prompt includes prior prose with rewrite framing" do
      tool_prompt =
        first_tool_prompt(:rewrite, "第01章：底层灵气账单", "第一章太平淡，推翻重写", fn _w, _t ->
          @prior
        end)

      assert tool_prompt =~ "本章已采纳正文"
      assert tool_prompt =~ "本轮为重写/覆盖"
      refute tool_prompt =~ "基于它重写整章"
      assert tool_prompt =~ @prior
    end

    test "new chapter (no authoring_intent) does not pull prior prose" do
      # reader 返回前文，但非续写/重写意图不应消费它
      tool_prompt =
        first_tool_prompt(nil, nil, "写第二章的开篇正文", fn _w, _t -> @prior end)

      refute tool_prompt =~ "本章已采纳正文"
      refute tool_prompt =~ @prior
    end

    test "continuation with empty prior prose adds no section" do
      tool_prompt =
        first_tool_prompt(:continuation, "第01章：底层灵气账单", "接着往下写", fn _w, _t -> "" end)

      refute tool_prompt =~ "本章已采纳正文"
    end

    test "long prior prose is trimmed to the recent tail (small-context model safety)" do
      # 3000 字前文：注入必须只保留末尾（衔接只需最近文脉），并标注省略。
      early = String.duplicate("早", 1000)
      late = String.duplicate("近", 2000)

      tool_prompt =
        first_tool_prompt(:continuation, "第01章：底层灵气账单", "接着往下写", fn _w, _t ->
          early <> late
        end)

      assert tool_prompt =~ "最近的部分"
      assert tool_prompt =~ String.duplicate("近", 100)
      refute tool_prompt =~ "早早"
    end

    test "continuation without a selected target must not guess the latest accepted chapter" do
      # 已有正文不是目标授权；未选定章节不读、不生成候选。
      {:ok, prompts} = Agent.start_link(fn -> [] end)
      reader = fn _w, _ref -> flunk("目标未确定不得读最新章") end

      result_fn = fn prompt ->
        Agent.update(prompts, &[prompt | &1])

        {:ok,
         %{
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
               items: [
                 %{"item_id" => "i1", "title" => "续写", "body" => "新场景", "rationale" => nil}
               ]
             })
         }}
      end

      context = %NovelDomain.DialogueContext{
        work_id: "work-cont",
        current_chapters: ["第01章：底层灵气账单", "第02章：宗门试炼"],
        structured_chapters: [
          %{
            id: "11111111-1111-4111-8111-000000000001",
            title: "第01章：底层灵气账单",
            seq: 1,
            has_prose: true
          },
          %{
            id: "11111111-1111-4111-8111-000000000002",
            title: "第02章：宗门试炼",
            seq: 2,
            has_prose: true
          }
        ]
      }

      {turn_result, _trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: continuity_frame(),
          plan: continuity_plan(:continuation, nil),
          context: context,
          author_input: %{text: "接着往下写"},
          provider_execution: %Execution{result_fn: result_fn},
          chapter_prose_reader: NovelApplication.TestAgenticLoopFixtures.prose_reader(reader)
        })

      assert Agent.get(prompts, & &1) == []
      refute Map.has_key?(turn_result, :adoption_state)
      assert turn_result.truthfulness.tool_called == false
      assert turn_result.assistant_message.text =~ "没有找到"
    end

    test "prose_writing prompt carries author target word count into creative brief" do
      tool_prompt = first_tool_prompt_with_word_count(800)
      assert tool_prompt =~ "目标字数：约 800 字"
    end

    test "no target word count leaves brief without a concrete word count line" do
      # 写作要求里有占位符引导句"目标字数：约 N 字"，故只断言不出现具体数字的字数行。
      tool_prompt = first_tool_prompt_with_word_count(nil)
      refute tool_prompt =~ ~r/目标字数：约\s*\d+\s*字/
    end

    defp first_tool_prompt_with_word_count(word_count) do
      {:ok, prompts} = Agent.start_link(fn -> [] end)

      result_fn = fn prompt ->
        Agent.update(prompts, &[prompt | &1])

        {:ok,
         %{
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
               items: [
                 %{"item_id" => "i1", "title" => "开篇", "body" => "正文", "rationale" => nil}
               ]
             })
         }}
      end

      action =
        %{
          action_id: "act-wc",
          action_type: :capability_invocation,
          summary: "生成一段正文草稿",
          target_ref: "prose_writing",
          write_intent: :tentative,
          risk_hint: :low
        }
        |> maybe_put(:target_word_count, word_count)

      plan = %MicroPlan{
        plan_id: "plan-wc",
        turn_id: "turn-cont",
        frame_ref: "frame-cont",
        plan_goal: %{summary: "写正文"},
        risk_hint: :low,
        proposed_actions: [action]
      }

      TurnExecutionService.execute(%{
        frame: continuity_frame(),
        plan: plan,
        author_input: %{text: "写约800字的开篇"},
        provider_execution: %Execution{result_fn: result_fn}
      })

      prompts
      |> Agent.get(&Enum.reverse/1)
      |> List.first()
      |> NovelApplication.TestAgenticLoopFixtures.prompt_text()
    end

    defp first_tool_prompt(intent, chapter, author_text, reader) do
      {:ok, prompts} = Agent.start_link(fn -> [] end)

      result_fn = fn prompt ->
        Agent.update(prompts, &[prompt | &1])

        {:ok,
         %{
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
               items: [
                 %{"item_id" => "i1", "title" => "续写", "body" => "新场景", "rationale" => nil}
               ]
             })
         }}
      end

      TurnExecutionService.execute(%{
        frame: continuity_frame(),
        plan: continuity_plan(intent, chapter),
        chapter_index_reader: fn "work-cont" ->
          [%{id: "11111111-1111-4111-8111-000000000001", title: "第01章：底层灵气账单", seq: 1}]
        end,
        author_input: %{text: author_text},
        provider_execution: %Execution{result_fn: result_fn},
        chapter_prose_reader: NovelApplication.TestAgenticLoopFixtures.prose_reader(reader)
      })

      prompts
      |> Agent.get(&Enum.reverse/1)
      |> List.first()
      |> NovelApplication.TestAgenticLoopFixtures.prompt_text()
    end

    defp continuity_frame do
      %DialogueFrame{
        schema_version: "3.0-draft",
        frame_id: "frame-cont",
        turn_id: "turn-cont",
        workspace_id: "work-cont",
        primary: true,
        frame_type: :execution_candidate,
        source_refs: %{},
        dialogue_goal: %{summary: "续写本章"},
        tool_need: %{needs_tool: true, reason_code: :tool_needed},
        execution_readiness: :ready,
        author_visible_draft: %{message: "好的，我来续写。"},
        evidence_summary: %{},
        uncertainty: []
      }
    end

    test "a rewrite without a real chapter baseline fails before dispatch and trace agrees" do
      parent = self()

      {turn_result, trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: continuity_frame(),
          plan: continuity_plan(:rewrite, nil),
          context: %NovelDomain.DialogueContext{
            work_id: "work-cont",
            current_chapters: [],
            structured_chapters: []
          },
          author_input: %{text: "请把已有正文重写一遍"},
          chapter_index_reader: fn "work-cont" -> [] end,
          chapter_prose_reader: fn _work, _title -> nil end,
          provider_execution: %Execution{
            result_fn: fn _request ->
              send(parent, :invalid_rewrite_provider_called)
              {:error, :unexpected_provider_call}
            end
          }
        })

      refute_received :invalid_rewrite_provider_called
      assert turn_result.phase == "dialogue"
      refute Map.has_key?(turn_result, :tool_result)
      refute Map.has_key?(turn_result, :adoption_state)
      assert turn_result.assistant_message.text =~ "没有找到"
      assert turn_result.truthfulness.tool_called == false
      assert turn_result.truthfulness.artifact_adopted == false
      assert turn_result.truthfulness.production_write_performed == false
      assert trace.tool_trace_refs == []
      refute trace.decision_type == :tool_dispatched
      refute :tool_dispatched in trace.event_order
      refute :tool_result_received in trace.event_order
      assert turn_result.trace_summary.decision_type == trace.decision_type
    end

    test "outline chapter scope rejection is corrected inside the original native exchange" do
      owned_id = "3a57e891-0d69-4c80-8b5f-d352d3a4d001"
      owned_ref = "chapter:" <> owned_id
      foreign_ref = "chapter:3a57e891-0d69-4c80-8b5f-d352d3a4d002"
      {:ok, requests} = Agent.start_link(fn -> [] end)

      result_fn = fn request ->
        attempt =
          Agent.get_and_update(requests, fn observed ->
            {length(observed), observed ++ [request]}
          end)

        chapter_ref = if attempt == 0, do: foreign_ref, else: owned_ref

        {:ok,
         %{
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
               items: [
                 %{
                   "item_id" => "outline-scope",
                   "title" => "已有章",
                   "body" => "保留章身份，补足冲突推进。",
                   "rationale" => nil,
                   "chapter_ref" => chapter_ref
                 }
               ]
             })
         }}
      end

      plan = continuity_plan(nil, nil)
      action = %{hd(plan.proposed_actions) | target_ref: "plot_outline", summary: "规划已有章"}

      {turn_result, _trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: continuity_frame(),
          plan: %{plan | proposed_actions: [action]},
          context: %NovelDomain.DialogueContext{
            work_id: "work-cont",
            current_chapters: [],
            structured_chapters: []
          },
          author_input: %{text: "请规划已有章的冲突推进"},
          chapter_index_reader: fn "work-cont" ->
            [%{id: owned_id, seq: 1, title: "已有章", has_prose: false}]
          end,
          provider_execution: %Execution{result_fn: result_fn}
        })

      observed = Agent.get(requests, & &1)
      assert length(observed) == 2
      assert turn_result.trace_summary.execution_counts == %{tool_calls: 1, provider_calls: 2}
      assert turn_result.tool_result.status == :succeeded
      assert [%{chapter_ref: ^owned_ref}] = turn_result.tool_result.output.items
      assert turn_result.truthfulness.production_write_performed == false
      assert turn_result.truthfulness.artifact_adopted == false
      assert TestAgenticLoopFixtures.prompt_text(Enum.at(observed, 1)) =~ "cross_work_chapter_ref"
    end

    test "non-creative dispatch reports the real tool count and never receives provider dependency" do
      parent = self()

      plan = %MicroPlan{
        plan_id: "plan-analysis",
        turn_id: "turn-cont",
        frame_ref: "frame-cont",
        plan_goal: %{summary: "分析文本"},
        risk_hint: :low,
        proposed_actions: [
          %{
            action_id: "act-analysis",
            action_type: :capability_invocation,
            summary: "读取当前角色阵容",
            target_ref: "character_roster",
            write_intent: :none,
            risk_hint: :low
          }
        ]
      }

      {turn_result, _trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: continuity_frame(),
          plan: plan,
          author_input: %{text: "这是一段用于统计真实工具调用的文本。"},
          provider_execution: %Execution{
            result_fn: fn _prompt ->
              send(parent, :non_creative_provider_called)
              {:ok, %{content: "", tool_calls: []}}
            end
          }
        })

      refute_received :non_creative_provider_called
      assert turn_result.trace_summary.execution_counts.tool_calls == 1
    end

    defp continuity_plan(intent, chapter) do
      action =
        %{
          action_id: "act-cont",
          action_type: :capability_invocation,
          summary: "生成一段正文草稿",
          target_ref: "prose_writing",
          write_intent: :tentative,
          risk_hint: :low
        }
        |> maybe_put(:authoring_intent, intent)
        |> maybe_put(:target_chapter, chapter)

      %MicroPlan{
        plan_id: "plan-cont",
        turn_id: "turn-cont",
        frame_ref: "frame-cont",
        plan_goal: %{summary: "续写"},
        risk_hint: :low,
        proposed_actions: [action]
      }
    end

    defp maybe_put(map, _key, nil), do: map
    defp maybe_put(map, key, value), do: Map.put(map, key, value)
  end
end
