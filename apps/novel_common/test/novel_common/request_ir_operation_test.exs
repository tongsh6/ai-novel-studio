defmodule NovelCommon.RequestIR.OperationTest do
  use ExUnit.Case, async: true

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.Operation
  alias NovelCommon.RequestIR.Projection

  @author "  请先给计划，保留我的原话。\r\nΩ é 雪。\n"
  @run %{run_id: "run-operation", work_id: "work-operation", goal: %{text: "先计划后创作", version: 1}}

  test "同一运行续行只刷新真实目标与当前角色，不接受另一运行身份" do
    previous =
      RequestIR.run_envelope(
        Map.merge(@run, %{
          workspace_id: "ws",
          session_id: "session",
          parent_turn_ref: "turn:original"
        })
      )

    next =
      Map.merge(previous, %{goal: %{text: "新方向", version: 2, source_ref: "turn:original:steer:2"}})

    assert {:ok, refreshed} = RequestIR.continue_run_envelope(previous, next)

    assert refreshed.goal == %{
             "text" => "新方向",
             "version" => 2,
             "source_ref" => "turn:original:steer:2"
           }

    assert Map.delete(refreshed, :goal) == Map.delete(previous, :goal)

    for field <- [:run_id, :work_id, :workspace_id, :session_id, :parent_turn_ref] do
      assert {:error, :authoring_run_mismatch} =
               RequestIR.continue_run_envelope(previous, Map.put(next, field, "other"))
    end

    assert {:error, :missing_run_envelope} = RequestIR.continue_run_envelope(previous, %{})
  end

  describe "独立文本操作的显式作者来源" do
    test "真实原文与引用独立保留，应用材料与 Base 不混入作者来源" do
      raw = "  请说明这次工具结果。\r\n保留我的原字节。\n"
      ref = "turn:actual-author-input"
      material_refs = [%{ref: "tool:prose_writing"}, %{ref: "pcall:actual-result"}]
      attrs = %{profile_ref: "result_narration", text: "工具实际结果", source_refs: material_refs}

      request =
        Operation.text_operation(Map.merge(attrs, %{author_text: raw, source_input_ref: ref}))

      assert :ok = RequestIR.validate(request)
      assert request.run == %{profile_ref: "result_narration"}
      assert [base, author] = request.messages
      assert base.role == "application_base"
      assert base.source_refs == material_refs
      assert base.base_refs == material_refs
      assert RequestIR.usable_base_refs(request) == material_refs

      assert author ==
               RequestIR.message(:user, :author, [RequestIR.text_block(raw)], %{
                 source_refs: [%{ref: ref}]
               })

      assert request.refs == %{base_refs: material_refs, observation_refs: [], used_refs: []}
      refute String.contains?(Map.get(request.system, :instructions, ""), raw)

      for target <- ["chat_completions", "responses_api", "anthropic_messages"] do
        assert {:ok, body} = Projection.project(request, target)

        author_message =
          case target do
            "chat_completions" ->
              %{role: "user", content: raw}

            "responses_api" ->
              %{type: "message", role: "user", content: [%{type: "input_text", text: raw}]}

            "anthropic_messages" ->
              %{role: "user", content: [%{type: "text", text: raw}]}
          end

        messages = Map.get(body, :messages, Map.get(body, :input, []))
        assert Enum.count(messages, &(&1 == author_message)) == 1
      end

      without_author = Operation.text_operation(attrs)
      assert without_author.messages == [base]
      assert without_author.refs == request.refs
    end

    test "缺少配对来源或空白原文明确拒绝，不从目标或工具来源补作者身份" do
      attrs = %{
        profile_ref: "result_narration",
        text: "工具结果",
        source_refs: [%{ref: "tool:result"}]
      }

      for {text, ref} <- [
            {"原话", nil},
            {nil, "turn:author"},
            {"", "turn:author"},
            {" \n", "turn:author"},
            {"原话", ""},
            {"原话", " \n"},
            {123, "turn:author"},
            {"原话", []}
          ] do
        assert_raise ArgumentError, "invalid text operation author input", fn ->
          Operation.text_operation(Map.merge(attrs, %{author_text: text, source_input_ref: ref}))
        end
      end
    end
  end

  test "首操作用完整规则建立 Base，作者原话独立且字节不变，动态范围单独追加" do
    spec =
      specification("planner", "完整计划规则", %{operation: %{material: "本轮范围"}}, "agent_plan_draft")

    material = %{ref: "chapter:one", version: 3}
    author_source = %{ref: "turn:current-receipt"}

    spec =
      Map.merge(spec, %{
        author_text: @author,
        source_input_ref: author_source.ref,
        source_refs: [author_source, material],
        base_refs: [material]
      })

    run = Map.put(@run, :parent_turn_ref, "turn:initial-receipt")
    assert {:ok, ir} = Operation.prepare(nil, run, spec)
    assert :ok = RequestIR.validate(ir)

    assert [
             %{role: "application_base", blocks: [base]},
             %{role: "user", provenance: "author", blocks: [author]},
             scope
           ] = ir.messages

    # 2026-11-06 裁决 A：完整角色规则进入 canonical system 前缀；application_base 只声明
    # 应用数据职责与来源边界。
    assert base.text == RequestIR.application_base_text()
    assert ir.system.instructions == "完整计划规则"
    assert author.text == @author

    assert Enum.find(ir.messages, &(&1.role == "user")).source_refs == [
             %{ref: "turn:current-receipt"}
           ]

    assert scope.role == "scope_update"
    assert scope.source_refs == [author_source, material]
    assert hd(ir.messages).source_refs == [material]
    assert hd(ir.messages).base_refs == []
    assert scope.base_refs == [material]
    assert RequestIR.usable_base_refs(ir) == [material]
    assert ir.refs.base_refs == [material]
    assert ir.refs.observation_refs == []

    assert :ok = RequestIR.validate(%{ir | refs: %{ir.refs | used_refs: [material.ref]}})

    assert {:error, {:used_refs_out_of_scope, ["turn:current-receipt"]}} =
             RequestIR.validate(%{ir | refs: %{ir.refs | used_refs: [author_source.ref]}})

    assert {:ok, source_only} = Operation.prepare(nil, run, Map.delete(spec, :base_refs))
    assert source_only.refs.base_refs == []
    assert List.last(source_only.messages).base_refs == []
    assert RequestIR.usable_base_refs(source_only) == []
    assert hd(source_only.messages).source_refs == []
    assert List.last(source_only.messages).source_refs == spec.source_refs

    assert scope.blocks == [
             RequestIR.scope_block(%{work_id: @run.work_id, operation: %{material: "本轮范围"}})
           ]

    assert scope.versions == %{"scope_revision" => 1, "change_reason" => "planner"}
    assert ir.run == RequestIR.run_envelope(run)

    assert {:error, :invalid_author_input} =
             Operation.prepare(nil, run, Map.delete(spec, :source_input_ref))
  end

  test "已有主 Agent 的续操作继承 System 和版本，不允许首请求或隐式覆盖" do
    first =
      specification(
        "authoring",
        "统一主 Agent 规则",
        %{operation: %{material: "实际材料"}},
        "agent_plan_draft"
      )
      |> Map.put(:system_versions, %{constitution_version: "agent-constitution-v1"})

    assert {:ok, previous} = Operation.prepare(nil, @run, first)

    next =
      specification(
        "quality_evaluation",
        nil,
        %{operation: %{material: "真实候选"}},
        "report_quality_findings"
      )

    assert {:ok, continued} = Operation.prepare(previous, @run, next)
    assert continued.system == previous.system
    assert continued.run == previous.run
    assert Enum.take(continued.messages, length(previous.messages)) == previous.messages
    assert List.last(continued.messages).versions["change_reason"] == "quality_evaluation"

    for target <- ~w(chat_completions anthropic_messages responses_api) do
      assert {:ok, original} = Projection.project(previous, target)
      assert {:ok, current} = Projection.project(continued, target)

      case target do
        "chat_completions" -> assert hd(current.messages) == hd(original.messages)
        "anthropic_messages" -> assert current.system == original.system
        "responses_api" -> assert current.instructions == original.instructions
      end
    end

    assert {:error, :invalid_authoring_operation} = Operation.prepare(nil, @run, next)

    assert {:error, :invalid_authoring_operation} =
             Operation.prepare(
               previous,
               @run,
               Map.put(next, :system_versions, %{constitution_version: "other"})
             )
  end

  test "续操作只设置当前角色 system，保留原历史和观察，只合并新增来源与工具" do
    first =
      specification("planner", "计划规则", %{operation: %{material: "计划范围"}}, "agent_plan_draft")

    first =
      Map.merge(first, %{
        author_text: @author,
        source_input_ref: "turn:first-author",
        source_refs: [%{ref: "turn:first-author"}, %{ref: "base:one", version: 1}],
        base_refs: [%{ref: "base:one", version: 1}]
      })

    assert {:ok, previous} = Operation.prepare(nil, @run, first)

    previous = %{
      previous
      | refs:
          Map.merge(previous.refs, %{
            observation_refs: [%{ref: "observed:one", version: 2}],
            used_refs: []
          })
    }

    next =
      specification(
        "writer",
        "完整创作规则",
        %{operation: %{material: "  当前材料\n"}},
        "submit_tentative_artifact"
      )

    next =
      Map.merge(next, %{
        author_text: "这是操作目标，不能冒充新增作者消息",
        source_input_ref: "turn:must-not-replace-history",
        source_refs: [
          %{ref: "base:one", version: 1},
          %{ref: "source:two", version: 2},
          %{ref: "turn:must-not-replace-history"}
        ],
        base_refs: [%{ref: "source:two", version: 2}],
        versions: %{"goal" => 2, "scope_revision" => 99, "change_reason" => "不能覆盖实际角色"}
      })

    assert {:ok, ir} = Operation.prepare(previous, nil, next)
    assert Enum.take(ir.messages, length(previous.messages)) == previous.messages

    assert [%{role: "scope_update"}] = Enum.drop(ir.messages, length(previous.messages))

    assert List.last(ir.messages).blocks == [
             RequestIR.scope_block(%{work_id: @run.work_id, operation: %{material: "  当前材料\n"}})
           ]

    assert ir.system.run_role == "writer"
    assert ir.system.instructions == "完整创作规则"
    assert previous.system.run_role == "planner"
    refute Projection.system_text(ir.system) =~ "计划规则"
    assert {:ok, repeated} = Operation.prepare(ir, nil, next)
    assert repeated.system == ir.system
    assert Enum.take(repeated.messages, length(ir.messages)) == ir.messages
    assert [%{role: "scope_update"}] = Enum.drop(repeated.messages, length(ir.messages))

    assert List.last(ir.messages).versions == %{
             "goal" => 2,
             "scope_revision" => 2,
             "change_reason" => "writer"
           }

    assert Enum.count(ir.messages, &(&1.role == "user")) == 1
    assert ir.refs.base_refs == [%{ref: "base:one", version: 1}, %{ref: "source:two", version: 2}]
    assert ir.refs.observation_refs == previous.refs.observation_refs
    assert List.last(ir.messages).source_refs == next.source_refs
    assert List.last(ir.messages).base_refs == next.base_refs
    assert RequestIR.usable_base_refs(ir) == next.base_refs
    assert {:error, _} = RequestIR.validate_used_refs(ir, ["base:one"])
    assert :ok = RequestIR.validate_used_refs(ir, ["source:two"])
    assert Enum.map(ir.tools, & &1.name) == ["agent_plan_draft", "submit_tentative_artifact"]
  end

  test "外 run 的普通 Base 不成为当前 run 的默认范围，即使没有当前 Scope" do
    material = %{ref: "base:foreign", version: 1}

    spec =
      specification("planner", "计划规则", %{operation: %{material: "旧范围"}}, "agent_plan_draft")
      |> Map.merge(%{source_refs: [material], base_refs: [material]})

    assert {:ok, previous} = Operation.prepare(nil, %{@run | run_id: "previous-run"}, spec)
    foreign = MessageCoverage.annotate(previous.messages, previous.run)

    current_base =
      RequestIR.message(:application_base, :application, [RequestIR.text_block("当前范围尚未供应")])

    current = %{previous | run: RequestIR.run_envelope(@run), messages: [current_base | foreign]}

    assert RequestIR.usable_base_refs(previous) == [material]
    assert RequestIR.usable_base_refs(current) == []
    assert current.refs.base_refs == [material]
  end

  test "没有 run envelope 的首操作拒绝，不从目标或作者文字猜身份" do
    for run <- [nil, %{}] do
      assert {:error, :missing_run_envelope} = Operation.prepare(nil, run, specification())
    end
  end

  test "不能将其它 run 的历史装到当前 run；同一 run 的目标修订可更新 envelope" do
    assert {:ok, previous} = Operation.prepare(nil, @run, specification())

    assert {:error, :authoring_run_mismatch} =
             Operation.prepare(previous, %{@run | run_id: "other-run"}, specification())

    updated = %{@run | goal: %{text: "目标修订", version: 2}}
    assert {:ok, ir} = Operation.prepare(previous, updated, specification())
    assert ir.run == RequestIR.run_envelope(updated)
    assert Enum.take(ir.messages, length(previous.messages)) == previous.messages
  end

  test "投影模式可显式提供并在续阶段保留，没有作者时不伪造 user" do
    projection = %{
      tool_choice: "auto",
      finite_mode: %{name: "no_streaming"}
    }

    first = Map.put(specification(), :projection, projection)
    assert {:ok, previous} = Operation.prepare(nil, @run, first)
    assert {:ok, ir} = Operation.prepare(previous, nil, specification())
    assert ir.projection == projection
    refute Enum.any?(ir.messages, &(&1.role == "user"))
  end

  test "未完成的工具交换不能被新的阶段规则越过" do
    assert {:ok, previous} = Operation.prepare(nil, @run, specification())

    {pending, _} =
      RequestIR.append_assistant_result(previous, %{
        content: "正在提出计划",
        tool_calls: [%{id: "pending", name: "agent_plan_draft", arguments: %{}}]
      })

    assert {:error, :interrupted_tool_exchange} = Operation.prepare(pending, nil, specification())
  end

  test "standalone 操作没有作品事实时不伪造 work_id" do
    run = %{run_id: "standalone-review"}

    spec =
      Map.merge(specification(), %{author_text: @author, source_input_ref: "input:standalone"})

    assert {:ok, ir} = Operation.prepare(nil, run, spec)

    assert :ok = RequestIR.validate(ir)

    assert Enum.find(ir.messages, &(&1.role == "user")).source_refs == [
             %{ref: "input:standalone"}
           ]

    refute Map.has_key?(ir.run, :work_id)
    refute Map.has_key?(hd(List.last(ir.messages).blocks).content, "work_id")
  end

  test "显式错绑作品不能被操作构造器覆盖；旧文本生产 API 拒绝" do
    wrong_work = Map.put(specification().scope, :work_id, "work-other")

    assert {:error, :scope_work_mismatch} =
             Operation.prepare(nil, @run, %{specification() | scope: wrong_work})

    assert {:error, :invalid_authoring_operation} =
             Operation.prepare(nil, @run, %{specification() | scope: "旧的拼串 Scope"})

    source_only_fact =
      Map.merge(specification(), %{
        scope: %{facts: %{chapters: [%{ref: "chapter:one", title: "实际读取的章"}]}},
        source_refs: [%{ref: "chapter:one"}]
      })

    assert {:error, :scope_source_not_supplied} =
             Operation.prepare(nil, @run, source_only_fact)

    assert {:ok, _} =
             Operation.prepare(
               nil,
               @run,
               Map.put(source_only_fact, :base_refs, [%{ref: "chapter:one"}])
             )

    for base_refs <- [nil, %{}, "chapter:one"] do
      assert {:error, :invalid_authoring_operation} =
               Operation.prepare(nil, @run, Map.put(specification(), :base_refs, base_refs))
    end
  end

  test "首操作及续操作都拒绝不完整的作者配对，父回合和已有历史不能补原文或来源" do
    run = Map.put(@run, :parent_turn_ref, "turn:old-parent")
    valid = Map.merge(specification(), %{author_text: @author, source_input_ref: "input:current"})
    assert {:ok, previous} = Operation.prepare(nil, run, valid)

    invalid_pairs = [
      {@author, nil},
      {nil, "input:current"},
      {"", "input:current"},
      {" \r\n ", "input:current"},
      {@author, ""},
      {@author, " \r\n "},
      {123, "input:current"},
      {@author, 123},
      {[], "input:current"},
      {@author, %{}}
    ]

    for {text, ref} <- invalid_pairs, history <- [nil, previous] do
      spec =
        Map.merge(specification(), %{
          author_text: text,
          source_input_ref: ref,
          source_refs: [%{ref: "input:current"}]
        })

      assert {:error, :invalid_author_input} = Operation.prepare(history, run, spec)
    end
  end

  defp specification(
         role \\ "planner",
         instructions \\ "计划规则",
         scope \\ %{operation: %{material: "计划范围"}},
         tool \\ "agent_plan_draft"
       ) do
    %{
      role: role,
      instructions: instructions,
      scope: scope,
      tool: %{name: tool, input_schema: %{type: "object"}},
      source_refs: [],
      versions: %{}
    }
  end
end
