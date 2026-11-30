defmodule NovelAgent.CreativeProvider.RealTest do
  use ExUnit.Case, async: true

  alias NovelAgent.CreativeProvider.Real
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.Result, as: ProviderResult
  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.Contracts.CreativeRequest
  alias NovelCommon.Contracts.ToolOutputContract
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection
  alias NovelTest.TestProviderPrompt

  alias NovelAgent.TestSupport.AuthoringTaskFixtures

  @request %CreativeRequest{
    request_id: "req-1",
    tool_name: "prose_writing",
    artifact_type: "prose_fragment",
    creative_brief: "写第一章开篇",
    source_turn_ref: "turn-1",
    source_input_ref: "turn:test",
    context_text: "赛博修仙",
    task: AuthoringTaskFixtures.prose_task(),
    provider_hints: %{}
  }

  @good_json Jason.encode!([
               %{item_id: "i1", title: "开篇", body: "夜色压在账单上。", rationale: nil}
             ])

  test "首次及续行 writer 只把真实材料列入 Base，作者与普通来源仍保持原归属" do
    author_ref = "turn:writer-author:steer:2"
    raw_author = "  作者原话 Ω\n保留全部字节。  "

    material_refs = [
      %{ref: "chapter:writer-material", version: 7},
      %{ref: "work:writer-material"}
    ]

    run = %{run_id: "real-run", work_id: "real-work", parent_turn_ref: author_ref}

    request = %{
      @request
      | source_input_ref: author_ref,
        run: run,
        task:
          AuthoringTaskFixtures.prose_task(%{
            author_words: raw_author,
            source: %{kind: :author_action, ref: author_ref},
            source_refs: [author_ref, "turn:writer-linked-source"],
            materials: [
              %{
                kind: :target_structure,
                ref: "chapter:writer-material",
                version: 7,
                complete?: true
              },
              %{kind: :target_structure, ref: "work:writer-material", complete?: true}
            ]
          })
    }

    assert {:ok, initial} = Real.request_ir(request)

    previous =
      RequestIR.new(%{
        run: run,
        system: RequestIR.system_envelope(run_role: "planner", instructions: "只返回计划工具调用。"),
        projection: %{},
        refs: %{base_refs: [], observation_refs: [], used_refs: []},
        messages: [
          RequestIR.message(:application_base, :application, [RequestIR.text_block("首阶段只承担计划起草。")]),
          RequestIR.message(:user, :author, [RequestIR.text_block(raw_author)], %{
            source_refs: [%{ref: author_ref}]
          })
        ]
      })

    assert {:ok, writer} = Real.request_ir(%{request | request_ir: previous})
    assert Enum.take(writer.messages, length(previous.messages)) == previous.messages
    assert writer.system == initial.system
    assert writer.system.run_role == "creative_execution"
    rules = writer.system.instructions
    refute rules =~ "只返回计划工具调用。"
    assert length(String.split(rules, AuthoringSemantics.shared_rules())) == 2

    assert [%{role: "scope_update", provenance: "application"}] =
             Enum.drop(writer.messages, length(previous.messages))

    for ir <- [initial, writer] do
      assert ir.refs.base_refs == material_refs
      assert ir.refs.observation_refs == []
      current_scope = Enum.find(Enum.reverse(ir.messages), &(&1.role == "scope_update"))

      assert current_scope.source_refs ==
               material_refs ++
                 [
                   %{ref: request.source_turn_ref},
                   %{ref: author_ref},
                   %{ref: "turn:writer-linked-source"}
                 ]

      assert [%{source_refs: [%{ref: ^author_ref}], blocks: [%{type: "text", text: ^raw_author}]}] =
               Enum.filter(ir.messages, &(&1.role == "user" and &1.provenance == "author"))
    end

    scope = TestProviderPrompt.scope_content(writer)
    assert rules =~ AuthoringSemantics.static_block(request.task)
    assert rules =~ "本次你承担小说正文写作助手的角色"
    assert rules =~ "items 内正文条目必须包含以下键"
    assert scope["operation"]["creative_brief"] == request.creative_brief
    assert scope["operation"]["context_text"] == request.context_text
    assert TestProviderPrompt.author_text(writer) == raw_author
    assert Enum.count(writer.messages, &(&1.role == "user")) == 1
    assert writer.run == previous.run
  end

  test "独立外观不冒充作品也不写传输有限模式，真实 run 保持完整模式" do
    assert {:ok, standalone} = Real.request_ir(@request)
    assert standalone.run == %{run_id: @request.request_id}

    # standalone 是运行归属差异，不是传输能力受限：不得进入 IR.projection.finite_mode
    assert standalone.projection == %{}

    run = %{run_id: "actual-run", work_id: "actual-work", session_id: "actual-session"}
    assert {:ok, bound} = Real.request_ir(%{@request | run: run})
    assert bound.run == run
    assert bound.projection == %{}
  end

  # 结构性非法 JSON（多余逗号），不是裸控制字符问题，repair_unescaped_control_chars
  # 修不了——仍应触发既有的重试/诚实失败路径。
  @unrepairable_bad_json ~s([{"item_id": "i1", "title": "开篇", "body": "b",}])

  defp provider_execution(result_fn) do
    %Execution{
      result_fn: fn ir ->
        native =
          AuthoringTaskFixtures.provider_execution(
            fn _ -> result_fn.(ir) end,
            "submit_tentative_artifact"
          )

        native.result_fn.(ir)
      end
    }
  end

  test "G4 writer uses native tentative tool and returns one canonical session" do
    assert {:ok, initial_ir} = Real.request_ir(@request)
    assert :ok = RequestIR.validate(initial_ir)
    assert [%{name: "submit_tentative_artifact"}] = initial_ir.tools
    assert Enum.any?(initial_ir.messages, &(&1.role == "scope_update"))

    result_fn = fn prompt ->
      assert %RequestIR{} = prompt
      assert prompt.messages == initial_ir.messages
      assert Enum.any?(prompt.messages, &(&1.source_refs != []))
      assert [%{name: "submit_tentative_artifact"}] = prompt.tools

      assert RequestIR.Tools.tool_choice(prompt) ==
               "submit_tentative_artifact"

      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             id: "writer-call-1",
             name: "submit_tentative_artifact",
             arguments: %{
               items: [%{item_id: "i1", title: "开篇", body: "夜色压在账单上。", rationale: nil}]
             }
           }
         ]
       }}
    end

    assert {%{status: :ok, items: [%{body: "夜色压在账单上。"}]}, session} =
             Real.generate_with_session(@request, %Execution{result_fn: result_fn})

    assert session.provider_result.tool_calls |> hd() |> Map.get(:id) == "writer-call-1"
    assert List.last(session.request_ir.messages).role == "assistant"
    assert List.last(session.request_ir.messages).blocks |> Enum.any?(&(&1.type == "tool_call"))
  end

  test "native tentative 工具把 used_context_refs 声明为可选的观察身份字符串数组" do
    assert {:ok, ir} = Real.request_ir(@request)
    assert :ok = RequestIR.validate(ir)

    assert [%{name: "submit_tentative_artifact", input_schema: schema}] =
             RequestIR.Tools.tool_specs(ir)

    assert {:ok, %{tools: [%{type: "function", function: function}]}} =
             Projection.project(ir, "chat_completions")

    assert function.name == "submit_tentative_artifact"
    assert function.parameters == schema

    assert schema["required"] == ["items"]
    refute "self_report" in schema["required"]

    self_report = schema["properties"]["self_report"]
    assert self_report["type"] == "object"
    assert self_report["additionalProperties"] == false
    assert Map.get(self_report, "required", []) == []

    used_context_refs = self_report["properties"]["used_context_refs"]
    assert used_context_refs["type"] == "array"
    assert used_context_refs["items"] == %{"type" => "string"}
    refute Map.has_key?(used_context_refs, "minItems")

    description = used_context_refs["description"]
    assert description =~ "content.observation_ref"
    assert description =~ "已声明来源"
  end

  test "并行工具响应整体拒绝并逐项回流后才允许下一次创作" do
    test_pid = self()
    {:ok, counter} = Agent.start_link(fn -> 0 end)

    result_fn = fn prompt ->
      attempt = Agent.get_and_update(counter, &{&1, &1 + 1})
      send(test_pid, {:native_prompt, attempt, prompt})

      calls =
        if attempt == 0 do
          [
            %{
              id: "a",
              name: "submit_tentative_artifact",
              arguments: %{items: [%{item_id: "discard", title: "不能采纳", body: "未授权并行输出"}]}
            },
            %{id: "b", name: "canon_write", arguments: %{}}
          ]
        else
          [
            %{
              id: "c",
              name: "submit_tentative_artifact",
              arguments: %{items: [%{item_id: "good", title: "重试", body: "真实重试输出"}]}
            }
          ]
        end

      {:ok, %{content: "", tool_calls: calls}}
    end

    assert {%{status: :ok, items: [%{item_id: "good"}]}, session} =
             Real.generate_with_session(@request, %Execution{result_fn: result_fn})

    assert_receive {:native_prompt, 1, retry_prompt}
    feedback = Enum.filter(retry_prompt.messages, &(&1.role == "tool"))

    validation_blocks =
      for message <- feedback,
          block <- message.blocks,
          block.type == "validation_result",
          do: block

    assert Enum.map(validation_blocks, & &1.call_id) == ["a", "b"]
    assert Enum.all?(validation_blocks, &(&1.status == "failed"))
    assert :ok = RequestIR.validate(session.request_ir)
  end

  test "完整原生模式拒绝 JSON 文本响应且最后一次失败可恢复" do
    {:ok, counter} = Agent.start_link(fn -> 0 end)

    execution = %Execution{
      result_fn: fn _ ->
        sequence = Agent.get_and_update(counter, &{&1 + 1, &1 + 1})

        {:ok,
         %{
           content: @good_json,
           provider_call_ref: "pcall-bound-native-#{sequence}",
           provider_run_ref: "prun-bound-native-#{sequence}"
         }}
      end
    }

    bound = %{@request | run: %{run_id: "bound-native-run", work_id: "bound-work"}}
    assert {%{status: :error}, session} = Real.generate_with_session(bound, execution)
    refute Map.has_key?(session.request_ir.projection, :finite_mode)
    assert :ok = RequestIR.validate(session.request_ir)
  end

  test "无效原生工具参数经校验结果回流后重试一次" do
    {:ok, agent} = Agent.start_link(fn -> [] end)

    result_fn = fn prompt ->
      calls = Agent.get_and_update(agent, &{&1, &1 ++ [prompt]})

      if calls == [] do
        {:ok, %{content: @unrepairable_bad_json}}
      else
        {:ok, %{content: @good_json}}
      end
    end

    result = Real.generate(@request, provider_execution(result_fn))

    assert result.status == :ok
    assert [%{body: "夜色压在账单上。"}] = result.items

    [first, correction_ir] = Agent.get(agent, & &1)
    assert Enum.take(correction_ir.messages, length(first.messages)) == first.messages

    assert TestProviderPrompt.scope_content(correction_ir) ==
             TestProviderPrompt.scope_content(first)

    assert TestProviderPrompt.author_text(correction_ir) == @request.task.author_words
    correction = AuthoringTaskFixtures.prompt_text(correction_ir)
    assert correction =~ "invalid_native_tool_arguments"
    assert correction =~ "关联：fixture-native-1"
    refute correction =~ "原生创作调用不符合契约"
    refute correction =~ "不是合法 JSON"

    assert TestProviderPrompt.scope_content(correction_ir)["operation"]["creative_brief"] ==
             @request.creative_brief
  end

  test "fails honestly when retry also returns structurally invalid JSON" do
    result_fn = fn _prompt -> {:ok, %{content: @unrepairable_bad_json}} end

    result = Real.generate(@request, provider_execution(result_fn))

    assert result.status == :error
    assert [%{code: "invalid_native_tool_arguments"} | _] = result.errors
  end

  test "preserves the provider error type on creative failures" do
    result =
      Real.generate(
        @request,
        provider_execution(fn _prompt ->
          {:error, %{type: :timeout, message: "LM Studio 请求超时"}}
        end)
      )

    assert result.status == :error
    assert [%{code: "provider_error", type: :timeout}] = result.errors
  end

  test "valid JSON passes through without retry" do
    {:ok, agent} = Agent.start_link(fn -> 0 end)

    result_fn = fn _prompt ->
      Agent.update(agent, &(&1 + 1))
      {:ok, %{content: @good_json}}
    end

    result = Real.generate(@request, provider_execution(result_fn))

    assert result.status == :ok
    assert Agent.get(agent, & &1) == 1
  end

  test "preserves provider_call_ref from unified provider execution result" do
    result =
      Real.generate(
        @request,
        provider_execution(fn _prompt ->
          {:ok, %ProviderResult{content: @good_json, provider_call_ref: "pcall-writer-execution"}}
        end)
      )

    assert result.status == :ok
    assert result.provider_call_ref == "pcall-writer-execution"
    assert [%{provider_call_ref: "pcall-writer-execution"}] = result.items
  end

  test "accepts provider execution dependency" do
    provider_execution = %Execution{
      result_fn: fn _prompt ->
        {:ok,
         %ProviderResult{
           content: "",
           tool_calls: [
             %{
               id: "native-writer",
               name: "submit_tentative_artifact",
               arguments: %{items: Jason.decode!(@good_json)}
             }
           ],
           provider_call_ref: "pcall-writer-dependency"
         }}
      end
    }

    result = Real.generate(@request, provider_execution)

    assert result.status == :ok
    assert result.provider_call_ref == "pcall-writer-dependency"
    assert [%{provider_call_ref: "pcall-writer-dependency"}] = result.items
  end

  test "accepts top-level items with creative output self report" do
    content =
      Jason.encode!(%{
        items: [
          %{item_id: "i1", title: "开篇", body: "夜色压在账单上。", rationale: nil}
        ],
        self_report: %{
          assumptions: ["按章计划处理"],
          intended_reader_effect: "紧张、期待",
          used_context_refs: ["target_structure:test"],
          risk_flags: ["章尾钩子需作者确认"]
        }
      })

    result =
      Real.generate(@request, provider_execution(fn _prompt -> {:ok, %{content: content}} end))

    assert result.status == :ok
    assert [%{item_id: "i1"}] = result.items
    assert result.self_report.intended_reader_effect == "紧张、期待"
    assert result.self_report.quality_action == :confirm
  end

  test "prose writing keeps four allowed companion seed families on the same provider call" do
    content =
      Jason.encode!(%{
        items: [
          %{item_id: "prose-1", title: "灯禁", body: "岑雾吹灭了第三盏灯。", rationale: nil}
        ],
        companion_artifacts: [
          %{
            artifact_type: "character_seed",
            item_id: "char-cenwu",
            title: "岑雾",
            body: "巡夜人",
            rationale: "正文首次出场",
            narrative_role: "SUPPORTING"
          },
          %{
            artifact_type: "foreshadowing_seed",
            item_id: "foreshadow-third-lamp",
            title: "第三盏灯",
            body: "第三盏灯熄灭后留下蓝灰",
            rationale: "正文新埋线索"
          },
          %{
            artifact_type: "world_rule_seed",
            item_id: "rule-night-light",
            title: "夜间灯禁",
            body: "日落后点灯会招来巡夜人",
            rationale: "正文建立持续规则"
          },
          %{
            artifact_type: "constraint_seed",
            item_id: "constraint-no-reveal",
            title: "暂不揭示灯禁源头",
            body: "前三章不解释灯禁来源",
            rationale: "作者明确要求"
          }
        ],
        self_report: %{assumptions: [], used_context_refs: [], risk_flags: []}
      })

    result =
      Real.generate(
        @request,
        provider_execution(fn _prompt ->
          {:ok, %ProviderResult{content: content, provider_call_ref: "pcall-companions"}}
        end)
      )

    assert result.status == :ok

    assert Enum.map(result.companion_artifacts, & &1.artifact_type) == [
             :character_seed,
             :foreshadowing_seed,
             :world_rule_seed,
             :constraint_seed
           ]

    assert Enum.all?(
             result.items ++ result.companion_artifacts,
             &(&1.provider_call_ref == "pcall-companions")
           )
  end

  test "rejects duplicate ids and companions on non-prose capabilities" do
    duplicate =
      Jason.encode!(%{
        items: [%{item_id: "same", title: "正文", body: "正文", rationale: nil}],
        companion_artifacts: [
          %{
            artifact_type: "world_rule_seed",
            item_id: "same",
            title: "规则",
            body: "规则",
            rationale: nil
          }
        ]
      })

    assert %{status: :error, errors: [%{code: "duplicate_item_id"}]} =
             Real.generate(@request, provider_execution(fn _ -> {:ok, %{content: duplicate}} end))

    non_prose = %{
      @request
      | tool_name: "character_design",
        artifact_type: :character_seed,
        task: AuthoringTaskFixtures.task(:character_design)
    }

    assert %{status: :error, errors: [%{code: "unexpected_companion_artifacts"}]} =
             Real.generate(
               non_prose,
               provider_execution(fn _ ->
                 {:ok,
                  %{
                    content:
                      Jason.encode!(%{
                        items: [
                          %{item_id: "char-1", title: "角色", body: "角色", rationale: nil}
                        ],
                        companion_artifacts: [
                          %{
                            artifact_type: "world_rule_seed",
                            item_id: "rule-1",
                            title: "规则",
                            body: "规则",
                            rationale: nil
                          }
                        ]
                      })
                  }}
               end)
             )
  end

  test "prose writing rules retain ReaderEffect self report and native materials" do
    request = @request
    {:ok, agent} = Agent.start_link(fn -> nil end)

    result_fn = fn prompt ->
      Agent.update(agent, fn _ -> prompt end)
      {:ok, %{content: @good_json}}
    end

    assert %{status: :ok} = Real.generate(@request, provider_execution(result_fn))

    ir = Agent.get(agent, & &1)
    prompt = AuthoringTaskFixtures.prompt_text(ir)
    scope = TestProviderPrompt.scope_content(ir)
    assert prompt =~ "self_report"
    assert prompt =~ "companion_artifacts"
    assert prompt =~ "character_seed"
    assert prompt =~ "foreshadowing_seed"
    assert prompt =~ "world_rule_seed"
    assert prompt =~ "constraint_seed"
    assert prompt =~ "risk_flags"
    assert prompt =~ "body 内不得出现独立的结构/状态元标签"

    # D1 CP2：档案真空时要求为具名出场人物产出 character_seed（模型可读条件，零契约新增）
    assert prompt =~ "若上下文没有「现有角色」章节"
    assert prompt =~ "建议为本段具名出场人物各产出"
    assert prompt =~ "场景 2"
    assert prompt =~ "待采纳草稿"
    assert scope["operation"]["creative_brief"] == request.creative_brief
    assert scope["operation"]["context_text"] == request.context_text
    assert TestProviderPrompt.author_text(ir) == request.task.author_words
  end

  # B11C CP1：章计划 prompt 的逐场格式说明扩到 VS-00E §1 场级结构子槽（全部可选、
  # 没把握可省略），材料独立放入原生 Scope。
  test "plot outline prompt 说明场级结构可选子槽且绑定原生材料" do
    {:ok, agent} = Agent.start_link(fn -> nil end)

    result_fn = fn prompt ->
      Agent.update(agent, fn _ -> prompt end)
      {:ok, %{content: @good_json}}
    end

    request = %{
      @request
      | tool_name: "plot_outline",
        artifact_type: :outline_draft,
        task: AuthoringTaskFixtures.task(:outline)
    }

    assert %{status: :ok} = Real.generate(request, provider_execution(result_fn))

    ir = Agent.get(agent, & &1)
    prompt = AuthoringTaskFixtures.prompt_text(ir)
    scope = TestProviderPrompt.scope_content(ir)
    refute is_nil(prompt)

    # 既有最小三槽仍在
    assert prompt =~ "场次：场名｜目标："
    assert prompt =~ "议程："
    assert prompt =~ "情绪："
    # 新增子槽全部出现在格式说明中，且标明可选/可省略
    assert prompt =~ "阻力："
    assert prompt =~ "转折："
    assert prompt =~ "后果："
    assert prompt =~ "读者得知："
    assert prompt =~ "主角得知："
    assert prompt =~ "仍隐藏："
    assert prompt =~ "对白表面："
    assert prompt =~ "潜台词："
    assert prompt =~ "感官："
    assert prompt =~ "没把握可省略"

    # 原生材料逐字保留。
    assert scope["operation"]["creative_brief"] == request.creative_brief
    assert scope["operation"]["context_text"] == request.context_text
    assert TestProviderPrompt.author_text(ir) == request.task.author_words
  end

  test "character design prompt 走专用分支：骨架维度 + 开放框架 + 上下文 grounding + 绑定原生材料" do
    {:ok, agent} = Agent.start_link(fn -> nil end)

    result_fn = fn prompt ->
      Agent.update(agent, fn _ -> prompt end)

      {:ok,
       %{content: Jason.encode!([%{item_id: "c1", title: "沈砚", body: "定位：主角", rationale: nil}])}}
    end

    request = %CreativeRequest{
      request_id: "req-char",
      tool_name: "character_design",
      artifact_type: "character_seed",
      creative_brief: "设计一个稽查官 NONCE7Q",
      source_turn_ref: "turn-char",
      source_input_ref: "turn:test",
      context_text: "## 现有角色\n- 白露（对手）：黑市掮客",
      task: AuthoringTaskFixtures.task(:character_design),
      provider_hints: %{}
    }

    assert %{status: :ok} = Real.generate(request, provider_execution(result_fn))

    ir = Agent.get(agent, & &1)
    prompt = AuthoringTaskFixtures.prompt_text(ir)
    scope = TestProviderPrompt.scope_content(ir)
    # 角色对象模型核心骨架维度（21 §7.2）
    assert prompt =~ "定位："
    assert prompt =~ "动机："
    assert prompt =~ "语言风格："
    assert prompt =~ "能力体系绑定："
    # 开放框架（I-g）：可据作品自行推断补充维度
    assert prompt =~ "自行推断补充本作特有的维度"
    # 上下文 grounding：看得见现有角色、不凭空
    assert prompt =~ "基于上下文中的作品背景、世界观、设定与现有角色"
    assert prompt =~ "## 现有角色"

    # 原生材料与真实作者原话保持分离。
    assert scope["operation"]["creative_brief"] == request.creative_brief
    assert scope["operation"]["context_text"] == request.context_text
    assert TestProviderPrompt.author_text(ir) == request.task.author_words
    refute prompt =~ "随机标识符串"
  end

  test "设定修订沿用原稿形态，不复用新建设定的模板栏目" do
    parent = self()

    request = %{
      @request
      | tool_name: "world_building",
        artifact_type: "world_setting",
        context_text: "原稿保留原文结构。",
        revision: "正文仅包含修订结果，修改依据放在 rationale。",
        task:
          AuthoringTaskFixtures.task(:revision, %{
            output_contract: %{
              kind: :json,
              schema_ref: ToolOutputContract.creative_output_contract_ref(),
              artifact_type: :world_setting,
              required_keys: ["items", "item_id", "title", "body"],
              allow_companions: false
            }
          })
    }

    assert %{status: :ok} =
             Real.generate(
               request,
               provider_execution(fn prompt ->
                 send(parent, {:revision_prompt, prompt})
                 {:ok, %{content: @good_json}}
               end)
             )

    assert_received {:revision_prompt, ir}
    prompt = AuthoringTaskFixtures.prompt_text(ir)
    scope = TestProviderPrompt.scope_content(ir)
    assert scope["operation"]["revision"] == request.revision
    assert scope["operation"]["context_text"] == request.context_text
    refute prompt =~ "逐行包含：设定内容"
    refute prompt =~ "待作者确认处"
  end

  test "角色和大纲同批消费已有的修订要求字段" do
    for {tool, type} <- [{"character_design", "character_seed"}, {"plot_outline", :outline_draft}] do
      request = %{
        @request
        | tool_name: tool,
          artifact_type: type,
          revision: "沿用原稿结构修订正文。",
          task:
            AuthoringTaskFixtures.task(:revision, %{
              output_contract: AuthoringTaskFixtures.contract_for(kind_for_tool(tool))
            })
      }

      assert %{status: :ok} =
               Real.generate(
                 request,
                 provider_execution(fn prompt ->
                   assert TestProviderPrompt.scope_content(prompt)["operation"]["revision"] ==
                            request.revision

                   {:ok, %{content: @good_json}}
                 end)
               )
    end
  end

  test "world building prompt 按 foreshadowing_seed 输出伏笔结构 + 上下文 grounding + 绑定原生材料" do
    {:ok, agent} = Agent.start_link(fn -> nil end)

    result_fn = fn prompt ->
      Agent.update(agent, fn _ -> prompt end)

      {:ok,
       %{
         content:
           Jason.encode!([
             %{
               item_id: "w1",
               title: "伏笔：矿区旧账",
               body: "伏笔线索：旧账编号",
               rationale: nil
             }
           ])
       }}
    end

    request = %CreativeRequest{
      request_id: "req-world",
      tool_name: "world_building",
      artifact_type: "foreshadowing_seed",
      creative_brief: "设计一个伏笔线索 RULE9Q8",
      source_turn_ref: "turn-world",
      source_input_ref: "turn:test",
      context_text: "## 已确认设定\n- 灵源矿区吞掉过失踪者",
      task:
        AuthoringTaskFixtures.task(:world_building, %{
          output_contract:
            AuthoringTaskFixtures.task(:world_building).output_contract
            |> Map.put(:artifact_type, :foreshadowing_seed)
        }),
      provider_hints: %{}
    }

    assert %{status: :ok} = Real.generate(request, provider_execution(result_fn))

    ir = Agent.get(agent, & &1)
    prompt = AuthoringTaskFixtures.prompt_text(ir)
    scope = TestProviderPrompt.scope_content(ir)
    assert prompt =~ "本次草稿类型：foreshadowing_seed"
    assert prompt =~ "伏笔标题"
    assert prompt =~ "伏笔线索 / 首次出现位置 / 推进方式 / 回收方式 / 风险与禁忌"
    assert prompt =~ "基于上下文中的作品背景、世界观、设定、角色和已采纳内容"
    assert prompt =~ "## 已确认设定"
    assert scope["operation"]["creative_brief"] == request.creative_brief
    assert scope["operation"]["context_text"] == request.context_text
    assert TestProviderPrompt.author_text(ir) == request.task.author_words
    refute prompt =~ "随机标识符串"
  end

  defp kind_for_tool("plot_outline"), do: :outline
  defp kind_for_tool("character_design"), do: :character_design
  defp kind_for_tool(_tool), do: :outline
end
