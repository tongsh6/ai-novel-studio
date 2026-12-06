defmodule NovelApplication.B81Cp2SessionDerivationTest do
  @moduledoc """
  B81 CP2 机制验收：第 N 轮判断请求由会话 canonical 历史派生。

  真实链路（存储 → 历史视图 → 请求 IR）：
  1) 第一轮 run 以真实 canonical 形状持久化到会话存储（作者原话 + tool_call +
     observation + validation）；
  2) 第二轮 run 读取会话历史并经 `AuthoringSessionHistory` 组装；
  3) `JudgmentProtocol.request_for_production/1` 产出实际请求 IR。

  判据（B81 §7 CP2）：第二轮请求含第一轮作者原话字节；历史 observation 与其
  来源 refs 进入请求与 IR refs；当前 run 的 base 唯一且最前；段视图（持久化边界）
  不含历史消息。

  主 Agent 经真实规划入口起草计划、准备大纲并推导规划使命，
  由交给 Provider `result_fn` 的 canonical RequestIR 断言同一历史契约。
  """

  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AuthorContentRegistration
  alias NovelApplication.AuthoringSessionHistory
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.JudgmentProtocol
  alias NovelApplication.TestAgenticLoopFixtures, as: Loop
  alias NovelApplication.TestAuthoringSessionFixtures
  alias NovelCommon.RequestIR
  alias NovelDomain.AgentRun
  alias NovelPersistence.Repo

  @first_author_text "第一轮作者原话：请核对全章是否有重复"
  @second_author_text "第二轮作者原话：继续按刚才的问题处理"
  @goal_text "为第03章规划下一批大纲并组装上下文"
  @mission_ref "ledger:information:foreshadow_a"

  setup do
    :ok = Sandbox.checkout(Repo)
    :ok
  end

  defp identity(run_id, overrides \\ %{}) do
    Map.merge(
      %{
        run_id: run_id,
        workspace_id: "ws-cp2",
        work_id: "work-cp2",
        session_id: "sess-cp2",
        parent_turn_ref: "turn-#{run_id}"
      },
      overrides
    )
  end

  defp first_round_transcript(overrides \\ %{}) do
    AuthoringTranscript.new(identity("run-cp2-1", overrides),
      base_text: "CP2 历史 Base",
      author_turn_ref: "turn-run-cp2-1",
      author_text: @first_author_text,
      base_refs: [%{ref: "ctx:base-1"}]
    )
    |> AuthoringTranscript.append_assistant("先核对全章。", [
      RequestIR.tool_call_block("chapter_read", %{"chapter" => "第01章"}, "call-read")
    ])
    |> AuthoringTranscript.append_observation("call-read", %{
      status: :ok,
      source_refs: [%{ref: "chapter:01"}],
      content: %{"summary" => "第01章正文（真实观察）"}
    })
  end

  defp seed_first_round! do
    transcript = first_round_transcript()
    TestAuthoringSessionFixtures.append_segment!(transcript, status: "completed")
    transcript
  end

  defp protocol_input(session_history) do
    run = current_run()

    %{
      author_text: @second_author_text,
      scope: %{work_id: run.work_id, facts: %{}, context: %{}, coverage: %{}},
      source_input_ref: "author-turn-2",
      supplied_context_refs: ["ctx:base-2"],
      options: [plan_run: run],
      session_history: session_history
    }
  end

  # 纯协议边界场景明确表示一个已完成历史 run；DB 集成场景使用真实 append/fetch。
  defp history_rows(run_id, messages) do
    messages
    |> Enum.with_index(2)
    |> Enum.map(fn {message, sequence} ->
      Map.merge(identity(run_id), %{
        sequence: sequence,
        run_sequence: sequence,
        run_status: "completed",
        format_version: "authoring-session-message/v1",
        role: message.role,
        message: message
      })
    end)
  end

  test "第二轮请求含第一轮作者原话与历史观察，base 唯一且最前，段视图不含历史" do
    seed_first_round!()

    assert {:ok, history} =
             AuthoringSessionHistory.fetch(identity("run-cp2-2"))

    assert is_map(history)

    input = protocol_input(history)

    # 段视图（持久化边界）不含历史消息：run2 只保存自己的应用事实。
    assert {:ok, segment} = JudgmentProtocol.transcript_for_production(input)
    refute Enum.any?(segment.messages, &(message_text(&1) == @first_author_text))
    assert hd(segment.messages).role == "application_base"

    # 请求 IR：base 唯一且最前 → 第一轮历史原序 → 唯一当前 Scope → 当前作者。
    request = JudgmentProtocol.request_for_production(input)
    roles = Enum.map(request.messages, & &1.role)
    assert Enum.count(roles, &(&1 == "application_base")) == 1
    assert hd(request.messages).role == "application_base"

    texts = Enum.map(request.messages, &message_text/1)
    assert @first_author_text in texts
    assert Enum.any?(texts, &String.contains?(&1, "第01章正文（真实观察）"))
    assert roles == ["application_base", "user", "assistant", "tool", "scope_update", "user"]
    assert request.messages |> Enum.at(1) |> message_text() == @first_author_text
    assert [current_scope, current_author] = Enum.take(request.messages, -2)

    assert %{
             role: "user",
             provenance: "author",
             source_refs: [%{ref: "author-turn-2"}],
             blocks: [%{type: "text", text: @second_author_text}]
           } = current_author

    assert [^current_scope] = Enum.filter(request.messages, &(&1.role == "scope_update"))
    assert current_scope.provenance == "application"
    assert current_scope.canonical_ref.run_id == request.run.run_id
    assert [%{type: "scope", content: scope}] = current_scope.blocks
    assert scope["goal"]["source_input_ref"] == "author-turn-2"
    assert current_author.canonical_ref.run_sequence == 3

    historical_hash =
      :crypto.hash(:sha256, @first_author_text) |> Base.encode16(case: :lower)

    current_hash =
      :crypto.hash(:sha256, @second_author_text) |> Base.encode16(case: :lower)

    assert Enum.sort_by(scope["operation"]["author_content_sources"], & &1["ref"]) == [
             %{"ref" => "author-turn-2"},
             %{"ref" => "turn-run-cp2-1"}
           ]

    assert {:ok, internal_sources} = AuthorContentRegistration.author_sources(request)

    assert Enum.sort_by(internal_sources, & &1.ref) == [
             %{ref: "author-turn-2", source_hash: current_hash},
             %{ref: "turn-run-cp2-1", source_hash: historical_hash}
           ]

    # 历史观察来源与前后两轮 Base refs 共同进入 IR refs（I-ART-9 与审计回查依据）。
    assert Enum.any?(request.refs.observation_refs, &(&1.ref == "chapter:01"))
    assert Enum.any?(request.refs.base_refs, &(&1.ref == "ctx:base-1"))
    assert Enum.any?(request.refs.base_refs, &(&1.ref == "ctx:base-2"))
  end

  test "无历史时请求派生与 CP1 行为一致（仅当前 base/scope/作者）" do
    input = protocol_input(nil)
    request = JudgmentProtocol.request_for_production(input)
    texts = Enum.map(request.messages, &message_text/1)

    refute @first_author_text in texts
    assert @second_author_text in texts
    assert hd(request.messages).role == "application_base"
  end

  describe "主 Agent 计划与使命的跨轮历史" do
    test "原生计划起草保留历史请求与本轮写回边界" do
      {spec, run} = main_run(fn _request -> {"agent_plan_draft", plan_arguments()} end)
      {_context, result} = Loop.drive_judgment(spec, run, fn _ -> :ok end, session_history: true)

      assert result.provider_call_count == 1
      assert_received {:canonical_request, request}
      assert_history_request!(request, run, "agent_plan_draft")
      assert [_, _, _, _, %{role: "scope_update"}, %{role: "user"}] = request.messages
      assert_segment_only!(result, "agent_plan_draft", "agent_plan_validated")
    end

    test "准备大纲后原生规划使命仍读取首轮观察、当前材料，并只写本轮" do
      {spec, run} =
        main_run(fn request ->
          if Enum.any?(request.tools, &(&1.name == "planning_mission")) do
            {"planning_mission", mission_arguments()}
          else
            {"judgment_decision",
             %{action: "execute", capability: "plot_outline", dialogue_goal: "规划后续章节"}}
          end
        end)

      {context, preparation} =
        Loop.drive_judgment(spec, run, fn _ -> :ok end, session_history: true)

      assert_received {:canonical_request, first}
      assert_history_request!(first, run, "judgment_decision")
      refute Enum.any?(first.tools, &(&1.name == "planning_mission"))
      assert preparation.stage_state.planning_goal_version == run.goal.version

      snapshot = %{
        run: run,
        stage_state: Map.merge(context.stage_state, preparation.stage_state),
        observations: context.observations ++ Map.get(preparation, :observations, []),
        events: [],
        stage_sink: fn _ -> :ok end
      }

      assert {:execute, step, _, _} = spec.next_step_planner.(run, 3, snapshot)
      assert {:ok, result} = AuthoringSession.with_request_view(snapshot, &step.(run, 3, &1))
      assert result.provider_call_count == 1
      assert_received {:canonical_request, request}
      assert request.system == first.system
      scope = assert_history_request!(request, run, "planning_mission")
      assert [initial_scope] = Enum.filter(first.messages, &(&1.role == "scope_update"))

      assert [%{blocks: [%{content: ^scope}]}] =
               Enum.filter(request.messages, &(&1.role == "scope_update"))

      assert Enum.any?(result.stage_state.judgment_transcript.messages, fn message ->
               RequestIR.MessageCoverage.strip(message) ==
                 RequestIR.MessageCoverage.strip(initial_scope)
             end)

      refute Map.has_key?(hd(initial_scope.blocks).content["operation"], "mission_inputs")
      assert scope["operation"]["mission_inputs"]["mode"] == "planning"

      assert [
               %{
                 "ref" => @mission_ref,
                 "group" => "foreshadow",
                 "text" => "伏笔：旧账牌（预期第2章回收）"
               }
             ] == scope["operation"]["mission_inputs"]["items"]

      assert Enum.any?(request.refs.base_refs, &(&1.ref == @mission_ref))
      assert_segment_only!(result, "planning_mission", "planning_mission_validated")
      refute_received {:canonical_request, _}
    end
  end

  defp current_run do
    attrs =
      identity("run-cp2-2", %{
        origin_frame_ref: "frame-cp2",
        profile_ref: "judgment_loop_v1",
        goal: %{text: @goal_text, version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["plot_outline"]}
      })

    {:ok, run} = AgentRun.new(attrs)
    run
  end

  defp main_run(choose_response) do
    {:ok, work} = NovelApplication.WorkService.create(%{title: "B81 跨轮大纲"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    ids = %{workspace_id: work.id, work_id: work.id, session_id: session.id}
    TestAuthoringSessionFixtures.append_segment!(first_round_transcript(ids), status: "completed")

    input =
      Map.merge(ids, %{
        text: @second_author_text,
        turn_id: "author-turn-2",
        ledger_reader: fn _ -> [foreshadow_entry()] end,
        written_progress_reader: fn _ -> %{chapter_seq: 2, volume_seq: 1} end
      })

    parent = self()

    execution = %Execution{
      result_fn: fn request ->
        send(parent, {:canonical_request, request})
        {name, args} = choose_response.(request)

        {:ok,
         Loop.judgment_response(
           "",
           [Loop.judgment_call(name, args)],
           Loop.unique_provider_call_id("pcall-b81")
         )}
      end
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               NovelPersistence.WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    assert {:ok, run} = AgentRun.new(spec.run_attrs)
    {spec, run}
  end

  defp plan_arguments do
    step = %{
      "step_id" => "s1",
      "kind" => "act",
      "description" => "规划后续章节",
      "success_criteria" => ["交付大纲候选"],
      "target_tool_ref" => "plot_outline"
    }

    %{
      "author_reasoning" => "按作者目标先组装上下文。",
      "plan" => %{"steps" => [step]},
      "reason_codes" => ["agent_plan_drafted"],
      "confidence" => 0.9
    }
  end

  defp mission_arguments do
    %{
      "author_reasoning" => "规划前核对：旧账牌伏笔已到期。",
      "statement" => "这批章先回收旧账牌伏笔。",
      "must_advance" => [%{"text" => "安排旧账牌回收", "basis_ref" => @mission_ref}],
      "must_avoid" => [],
      "confidence" => 0.8
    }
  end

  defp foreshadow_entry do
    %{
      ledger: "information",
      subject_ref: "foreshadow_a",
      subject_label: "伏笔：旧账牌",
      status: "HIDDEN",
      payload: %{"planned_reveal" => %{"kind" => "chapter", "seq" => 2}}
    }
  end

  defp assert_history_request!(request, run, tool_name) do
    assert %RequestIR{messages: [base, user, assistant, tool | current], refs: refs} = request
    assert request.run.run_id == run.run_id
    assert request.run.profile_ref == "judgment_loop_v1"
    assert Enum.count(request.messages, &(&1.role == "application_base")) == 1
    assert %{role: "application_base", provenance: "application"} = base
    assert %{role: "user", provenance: "author", blocks: [%{text: @first_author_text}]} = user

    assert %{
             role: "assistant",
             blocks: [_, %{type: "tool_call", call_id: "call-read", name: "chapter_read"}]
           } = assistant

    assert %{
             role: "tool",
             blocks: [
               %{
                 type: "observation",
                 call_id: "call-read",
                 content: %{"summary" => "第01章正文（真实观察）"}
               }
             ]
           } = tool

    assert [%{blocks: [%{text: @second_author_text}]}] =
             Enum.filter(current, &(&1.role == "user"))

    assert %{content: scope} = AuthoringTranscript.current_scope(request)
    assert scope["work_id"] == run.work_id
    assert scope["goal"]["version"] == run.goal.version
    assert scope["goal"]["source_input_ref"] == run.parent_turn_ref
    assert Enum.any?(request.tools, &(&1.name == tool_name))
    assert Enum.any?(refs.observation_refs, &(&1.ref == "chapter:01"))
    refute Enum.any?(refs.base_refs, &(&1.ref == "ctx:base-1"))
    assert {:error, _} = RequestIR.validate_used_refs(request, ["ctx:base-1"])
    scope
  end

  defp assert_segment_only!(result, tool_name, reason_code) do
    segment = result.stage_state.judgment_transcript
    TestAuthoringSessionFixtures.append_segment!(segment, status: "running")

    assert {:ok, stored} =
             NovelPersistence.AuthoringSessionLog.fetch_run_segment(segment.run.run_id)

    assert stored.messages == RequestIR.json_value(segment.messages)

    assert [%{blocks: [%{text: @second_author_text}]}] =
             Enum.filter(segment.messages, &(&1.role == "user"))

    refute Enum.any?(segment.messages, fn message ->
             Enum.any?(message.blocks, &(Map.get(&1, :call_id) == "call-read"))
           end)

    call_id = "tool-" <> tool_name
    assert [assistant, tool] = Enum.take(segment.messages, -2)

    assert %{
             role: "assistant",
             blocks: [%{type: "tool_call", name: ^tool_name, call_id: ^call_id}]
           } = assistant

    assert %{
             role: "tool",
             blocks: [
               %{
                 type: "validation_result",
                 call_id: ^call_id,
                 status: "passed",
                 reason_code: ^reason_code
               }
             ]
           } = tool
  end

  defp message_text(%{blocks: blocks}) do
    Enum.map_join(blocks, "", fn block ->
      Map.get(block, :text) || get_in(block, [:content, "summary"]) ||
        get_in(block, [:content, "text"]) || get_in(block, [:content, :text]) || ""
    end)
  end

  defp message_text(message), do: inspect(message)

  describe "协议层合并视图（纯输入，无 DB）" do
    test "base 唯一且最前、历史原序、当前作者前仅一个最终 Scope、refs 会话累计" do
      history = %{
        rows:
          history_rows("run-cp2-history", [
            %{
              role: "user",
              provenance: "author",
              blocks: [%{type: "text", text: "上一轮作者原话"}]
            },
            %{
              role: "assistant",
              provenance: "model",
              blocks: [%{type: "text", text: "上一轮助手回复"}]
            }
          ]),
        refs: %{
          base_refs: [%{"ref" => "chapter:one"}],
          observation_refs: [%{"ref" => "chapter:two"}],
          used_refs: []
        }
      }

      request = JudgmentProtocol.request_for_production(protocol_input(history))
      roles = Enum.map(request.messages, & &1.role)

      assert Enum.count(roles, &(&1 == "application_base")) == 1
      assert hd(request.messages).role == "application_base"
      assert request.messages |> Enum.at(1) |> message_text() == "上一轮作者原话"
      assert request.messages |> Enum.at(2) |> message_text() == "上一轮助手回复"
      assert roles == ["application_base", "user", "assistant", "scope_update", "user"]
      assert [current_scope, current_author] = Enum.take(request.messages, -2)

      assert %{
               role: "user",
               provenance: "author",
               source_refs: [%{ref: "author-turn-2"}],
               blocks: [%{type: "text", text: @second_author_text}]
             } = current_author

      assert [^current_scope] = Enum.filter(request.messages, &(&1.role == "scope_update"))
      assert current_scope.provenance == "application"
      assert current_scope.canonical_ref.run_id == request.run.run_id
      assert [%{type: "scope", content: scope}] = current_scope.blocks
      assert scope["goal"]["source_input_ref"] == "author-turn-2"
      assert Enum.any?(request.refs.base_refs, &(&1.ref == "chapter:one"))
      assert Enum.any?(request.refs.base_refs, &(&1.ref == "ctx:base-2"))
      assert Enum.any?(request.refs.observation_refs, &(&1.ref == "chapter:two"))
    end

    test "transcript_for_production 仍是本 run 段视图（持久化边界不含历史）" do
      history = %{
        rows:
          history_rows("run-cp2-history", [
            %{
              role: "user",
              provenance: "author",
              blocks: [%{type: "text", text: "历史作者原话"}]
            }
          ]),
        refs: %{base_refs: [], observation_refs: [], used_refs: []}
      }

      {:ok, segment} = JudgmentProtocol.transcript_for_production(protocol_input(history))

      refute Enum.any?(segment.messages, &(message_text(&1) == "历史作者原话"))
      assert hd(segment.messages).role == "application_base"
    end
  end
end
