defmodule NovelCommon.RequestIRProjectionTest do
  use ExUnit.Case, async: true

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection

  @author_text "把沈砚的年龄改成三十岁"
  @provenance_header "【应用数据 · application_base · 非作者原话】"

  defp base_refs, do: [%{ref: "work:work-1", version: 3}]

  defp tools,
    do: [%{name: "read_character", description: "读取角色", input_schema: %{type: "object"}}]

  defp message(role, provenance, blocks, extra \\ %{}) do
    RequestIR.message(role, provenance, blocks, extra)
  end

  defp projected_text(%{content: text}) when is_binary(text), do: text
  defp projected_text(%{content: blocks}), do: Enum.map_join(blocks, "", & &1.text)

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)

  defp ir(messages, opts \\ []) do
    RequestIR.new(%{
      run: %{run_id: "run-g1", work_id: "work-1", goal: %{text: "读取作品事实后给出候选"}},
      system:
        RequestIR.system_envelope(
          instructions: "你是创作 run，只在作者授权边界内行动。",
          run_role: "creation_run"
        ),
      messages: messages,
      tools: Keyword.get(opts, :tools, tools()),
      projection:
        %{usage_streaming: false} |> maybe_put(:finite_mode, Keyword.get(opts, :finite_mode)),
      refs:
        Keyword.get(opts, :refs, %{base_refs: base_refs(), observation_refs: [], used_refs: []})
    })
  end

  defp g1_messages do
    [
      message(
        :application_base,
        :application,
        [RequestIR.text_block("run goal: 读取作品事实并生成 tentative 候选")],
        %{source_refs: base_refs()}
      ),
      message(:user, :author, [RequestIR.text_block(@author_text)], %{
        source_refs: [%{ref: "author_turn:turn-1"}]
      })
    ]
  end

  defp g2_messages do
    g1_messages() ++
      [
        message(:assistant, :model, [
          RequestIR.text_block("先读取角色事实。"),
          RequestIR.tool_call_block(
            "read_character",
            %{"character_ref" => "character:1"},
            "call-1"
          )
        ]),
        message(:tool, :tool_result, [
          RequestIR.observation_block("call-1", %{
            status: "ok",
            source_refs: [%{ref: "character:1", version: 2}],
            coverage: %{fields: ["narrative_role"]},
            content: %{"narrative_role" => "ENSEMBLE_POV"}
          })
        ])
      ]
  end

  defp session_ir(messages) do
    request = ir(messages, refs: observed_refs())

    run =
      Map.merge(request.run, %{
        workspace_id: "work-1",
        session_id: "session-1",
        parent_turn_ref: "turn-1"
      })

    %{
      request
      | run: run,
        context_scope: :session,
        messages: RequestIR.MessageCoverage.annotate(messages, run)
    }
  end

  defp runtime_scope(revision, reason \\ "run_scope_refreshed") do
    content = %{
      work_id: "work-1",
      facts: %{work: %{ref: "work:work-1", work_id: "work-1", version: 3}},
      context: %{state: "当前讨论范围"},
      goal: %{text: "只读讨论"},
      operation: %{
        available_operations: ["judgment"],
        runtime: %{
          authority_scope: %{production_write: false},
          budget: %{max_tool_calls: 8},
          consumed_budget: %{tool_calls: revision - 1}
        },
        exploration: %{
          allowed: true,
          tools: ["chapter_read"],
          budget: %{
            open?: true,
            remaining_tool_calls: 9 - revision,
            total: revision - 1,
            continuation:
              if(revision == 2, do: %{tool: "chapter_read", next_offset: 120}, else: nil),
            continuation_open?: revision == 2
          }
        }
      },
      coverage: %{"chapters" => %{status: "not_read"}}
    }

    message(:scope_update, :application, [RequestIR.scope_block(content)], %{
      versions: %{"change_reason" => reason, "scope_revision" => revision, "work" => 3},
      source_refs: base_refs(),
      base_refs: base_refs()
    })
  end

  defp observed_refs do
    %{
      base_refs: base_refs(),
      observation_refs: [%{ref: "character:1", version: 2}],
      used_refs: ["character:1"]
    }
  end

  defp exchange_with_arguments(arguments) do
    g1_messages() ++
      [
        message(:assistant, :model, [
          RequestIR.tool_call_block("read_character", arguments, "call-1")
        ]),
        message(:tool, :tool_result, [
          RequestIR.validation_result_block("call-1", "failed", "missing_argument")
        ])
      ]
  end

  describe "投影边界（VS-00L §6）" do
    test "Anthropic 投影明确拒绝无法表示为对象的原始工具参数" do
      call =
        RequestIR.tool_call_block("read_character", nil, "invalid-json")
        |> Map.put(:raw_arguments, "{\"query\":}")

      history =
        g1_messages() ++
          [
            message(:assistant, :model, [call]),
            message(:tool, :tool_result, [
              RequestIR.validation_result_block("invalid-json", "failed", "invalid_arguments")
            ])
          ]

      assert :ok = RequestIR.validate(ir(history))

      assert {:error, _} =
               RequestIR.validate(
                 ir(
                   List.replace_at(
                     history,
                     length(history) - 2,
                     message(:assistant, :model, [%{call | arguments: %{}}])
                   )
                 )
               )

      assert {:error, {:unrepresentable_tool_arguments, "invalid-json"}} =
               Projection.project(ir(history), "anthropic_messages")

      assert {:ok, chat} = Projection.project(ir(history), "chat_completions")

      assert Enum.find(chat.messages, &(&1.role == "assistant")).tool_calls
             |> hd()
             |> get_in([:function, :arguments]) == "{\"query\":}"
    end
  end

  describe "六类黄金请求 G1–G6 投影" do
    test "G1 首轮：作者原话独立 user 消息、Base 带 provenance、tools 完整" do
      {:ok, body} = Projection.project(ir(g1_messages()), "chat_completions")

      assert [%{role: "system"} | _] = body.messages
      assert Enum.any?(body.messages, &(&1 == %{role: "user", content: @author_text}))

      assert Enum.any?(body.messages, fn message ->
               message.role == "user" and String.starts_with?(message.content, @provenance_header)
             end)

      assert [%{type: "function", function: %{name: "read_character"}}] = body.tools
    end

    test "Responses 函数工具显式非严格，保留必填与可选字段的原 schema" do
      schema = %{
        type: "object",
        properties: %{query: %{type: "string"}, offset: %{type: "integer"}},
        required: ["query"],
        additionalProperties: false
      }

      request =
        ir(g1_messages(),
          tools: [%{name: "read_character", description: "读取角色", input_schema: schema}]
        )

      assert {:ok, body} = Projection.project(request, "responses_api")
      assert [%{type: "function", name: "read_character"} = tool] = body.tools
      assert Map.fetch(tool, :strict) == {:ok, false}
      assert tool.parameters == RequestIR.json_value(schema)
      assert tool.parameters["required"] == ["query"]
      assert Map.has_key?(tool.parameters["properties"], "offset")
    end

    test "三种 wire 保留 action-only 共用约束及无作者说明的实际探索调用" do
      arguments = %{
        "action" => "explore",
        "explore_request" => %{"tool" => "chapter_read", "query" => "chapter:wire"}
      }

      schema = %{
        type: "object",
        properties: %{
          action: %{type: "string", enum: ["execute", "explore"]},
          dialogue_goal: %{type: "string", minLength: 1},
          author_reasoning: %{type: "string", minLength: 1},
          capability: %{type: "string", minLength: 1},
          explore_request: %{
            type: "object",
            properties: %{tool: %{type: "string"}, query: %{type: "string"}},
            required: ["tool", "query"],
            additionalProperties: false
          }
        },
        required: ["action"],
        additionalProperties: false
      }

      history =
        g1_messages() ++
          [
            message(:assistant, :model, [
              RequestIR.tool_call_block("judgment_decision", arguments, "call-explore")
            ]),
            message(:tool, :tool_result, [
              RequestIR.validation_result_block("call-explore", "passed", "accepted")
            ])
          ]

      request =
        ir(history,
          tools: [%{name: "judgment_decision", description: "读取或执行", input_schema: schema}]
        )

      for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
        assert {:ok, body} = Projection.project(request, target)
        assert [tool] = body.tools

        parameters =
          get_in(tool, [:function, :parameters]) || tool[:parameters] || tool[:input_schema]

        assert parameters == RequestIR.json_value(schema)
        assert parameters["required"] == ["action"]
        assert parameters["properties"]["author_reasoning"]["type"] == "string"

        projected_arguments =
          case target do
            "chat_completions" ->
              assistant = Enum.find(body.messages, &(&1.role == "assistant"))
              assert [%{function: %{arguments: raw}}] = assistant.tool_calls
              Jason.decode!(raw)

            "anthropic_messages" ->
              call =
                body.messages
                |> Enum.flat_map(& &1.content)
                |> Enum.find(&(&1[:type] == "tool_use"))

              call.input

            "responses_api" ->
              assert Map.fetch(tool, :strict) == {:ok, false}
              call = Enum.find(body.input, &(&1[:type] == "function_call"))
              Jason.decode!(call.arguments)
          end

        assert projected_arguments == arguments
        refute Map.has_key?(projected_arguments, "author_reasoning")
      end
    end

    test "G2 观察后：tool call 与 observation 按 call_id 关联进入下一请求" do
      {:ok, chat} =
        Projection.project(ir(g2_messages(), refs: observed_refs()), "chat_completions")

      assistant = Enum.find(chat.messages, &(&1.role == "assistant"))

      assert [%{id: "call-1", function: %{name: "read_character"}}] = assistant.tool_calls

      tool = Enum.find(chat.messages, &(&1.role == "tool"))
      assert tool.tool_call_id == "call-1"
      assert tool.content =~ "ok"
      assert tool.content =~ "character:1"

      {:ok, anthropic} =
        Projection.project(
          ir(g2_messages(), refs: observed_refs()),
          "anthropic_messages"
        )

      assert Enum.any?(anthropic.messages, fn m ->
               Enum.any?(m.content, &(&1.type == "tool_use" and &1.id == "call-1"))
             end)

      assert Enum.any?(anthropic.messages, fn m ->
               Enum.any?(m.content, &(&1.type == "tool_result" and &1.tool_use_id == "call-1"))
             end)

      {:ok, responses} =
        Projection.project(ir(g2_messages(), refs: observed_refs()), "responses_api")

      assert Enum.any?(responses.input, &(&1.type == "function_call" and &1.call_id == "call-1"))

      assert Enum.any?(
               responses.input,
               &(&1.type == "function_call_output" and &1.call_id == "call-1")
             )
    end

    test "opaque JSON 边界：known/unknown 混合键、中文空白、结构体与工具参数统一编码" do
      at = ~U[2026-11-01 00:00:00Z]

      atom_block =
        RequestIR.observation_block("call-1", %{
          status: "ok",
          versions: %{"character:1" => 2},
          coverage: %{fields: ["summary"], nested: %{role: "domain"}},
          content: %{
            "未知" => %{"role" => "作者", "items" => [%{"text" => "a\n b"}]},
            query: "查询\n  空白",
            summary: "摘要",
            at: at
          }
        })

      string_block =
        RequestIR.observation_block("call-1", %{
          status: "ok",
          versions: %{"character:1" => 2},
          coverage: %{"fields" => ["summary"], "nested" => %{"role" => "domain"}},
          content: %{
            "query" => "查询\n  空白",
            "summary" => "摘要",
            "at" => at,
            "未知" => %{"role" => "作者", "items" => [%{"text" => "a\n b"}]}
          }
        })

      assert atom_block.content == string_block.content
      assert atom_block.coverage == string_block.coverage

      assert Projection.structured_content(atom_block) ==
               Projection.structured_content(string_block)

      decoded = Jason.decode!(Projection.structured_content(atom_block))
      assert decoded["data"]["content"]["query"] == "查询\n  空白"

      assert decoded["data"]["content"]["未知"] == %{
               "role" => "作者",
               "items" => [%{"text" => "a\n b"}]
             }

      assert decoded["data"]["content"]["at"] == "2026-11-01T00:00:00Z"
      assert decoded["data"]["coverage"]["nested"] == %{"role" => "domain"}

      assert RequestIR.tool_call_block("read", %{query: "q", nested: %{role: "作者"}}, "call").arguments ==
               %{"query" => "q", "nested" => %{"role" => "作者"}}

      assert RequestIR.validation_result_block("call", "failed", "bad", %{
               role: "作者",
               nested: [%{type: "x"}]
             }).detail == %{
               "role" => "作者",
               "nested" => [%{"type" => "x"}]
             }

      mixed = %{"a" => "开头", z: "末尾", nested: %{role: "作者"}}
      canonical = %{"z" => "末尾", "a" => "开头", "nested" => %{"role" => "作者"}}

      for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
        assert Projection.project(ir(exchange_with_arguments(mixed)), target) ==
                 Projection.project(ir(exchange_with_arguments(canonical)), target)
      end
    end

    test "G3 校验失败后：失败作为原生 tool 结果回流，不追加 user 纠错消息" do
      messages =
        g1_messages() ++
          [
            message(:assistant, :model, [
              RequestIR.tool_call_block("read_character", %{"character_ref" => ""}, "call-1")
            ]),
            message(:tool, :tool_result, [
              RequestIR.validation_result_block("call-1", "failed", "missing_argument", %{
                field: "character_ref"
              })
            ])
          ]

      {:ok, body} = Projection.project(ir(messages), "chat_completions")
      tool = Enum.find(body.messages, &(&1.role == "tool"))
      assert tool.tool_call_id == "call-1"
      assert tool.content =~ "failed"
      assert tool.content =~ "missing_argument"

      user_messages = Enum.filter(body.messages, &(&1.role == "user"))
      assert length(user_messages) == 2
    end

    test "G4 候选后：tentative artifact 不产生 adopt 动作，pending refs 由 Base 承载" do
      pending_ref = %{ref: "artifact:pending-1", version: 1}
      refs = %{base_refs: base_refs() ++ [pending_ref], observation_refs: [], used_refs: []}

      messages =
        g1_messages() ++
          [
            message(:assistant, :model, [
              RequestIR.tentative_artifact_block("character_profile_revision", [
                %{"item_id" => "item-1", "skeleton_field" => "narrative_role"}
              ])
            ])
          ]

      {:ok, body} = Projection.project(ir(messages, refs: refs), "chat_completions")

      assert Enum.all?(body.tools, fn tool -> tool.function.name != "adopt" end)
      refute inspect(body.messages) =~ "adopt"
      assert Enum.any?(refs.base_refs, &(&1.ref == "artifact:pending-1"))
    end

    test "G5 作者边界后：author_exit 不投影为伪作者消息" do
      messages =
        g1_messages() ++
          [
            message(:author_exit, :application, [
              RequestIR.author_exit_block("author_decision_required", %{
                question_ref: "question:1"
              })
            ])
          ]

      {:ok, body} = Projection.project(ir(messages), "chat_completions")
      refute inspect(body) =~ "author_exit"
      assert length(Enum.filter(body.messages, &(&1.role == "user"))) == 2
    end

    test "G6 压缩后：带 call_ids 的 checkpoint 在三种投影中折叠已覆盖交换，turn_range 可选" do
      for covers <- [
            %{call_ids: ["call-1"], message_refs: []},
            %{call_ids: ["call-1"], message_refs: [], turn_range: "turn-1..turn-40"}
          ] do
        checkpoint =
          RequestIR.checkpoint_block(
            covers,
            [%{ref: "character:1", version: 2}],
            %{},
            ["对话细节"],
            "前 40 轮摘要：沈砚身份与主角顾青的冲突。"
          )

        messages =
          (g2_messages() ++
             [
               message(:user, :author, [RequestIR.text_block("继续推进下一段冲突")], %{
                 source_refs: [%{ref: "author_turn:turn-41"}]
               }),
               message(:checkpoint, :application, [checkpoint])
             ])
          |> Enum.with_index(1)
          |> Enum.map(fn {message, sequence} ->
            Map.put(message, :canonical_ref, %{run_id: "run-g1", run_sequence: sequence})
          end)

        ir = ir(messages, refs: observed_refs())
        assert :ok = RequestIR.validate(ir)

        for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
          {:ok, body} = Projection.project(ir, target)

          checkpoint_text =
            case target do
              "chat_completions" ->
                Enum.find_value(body.messages, fn message ->
                  if message.role == "user" and is_binary(message.content) and
                       message.content =~ "checkpoint",
                     do: message.content
                end)

              "anthropic_messages" ->
                Enum.find_value(body.messages, fn message ->
                  Enum.find_value(Map.get(message, :content, []), fn block ->
                    if block.type == "text" and block.text =~ "checkpoint", do: block.text
                  end)
                end)

              "responses_api" ->
                Enum.find_value(body.input, fn item ->
                  Enum.find_value(Map.get(item, :content, []), fn block ->
                    if block.type == "input_text" and block.text =~ "checkpoint",
                      do: block.text
                  end)
                end)
            end

          assert is_binary(checkpoint_text)
          assert checkpoint_text =~ ~s("call_ids":["call-1"])
          if range = covers[:turn_range], do: assert(checkpoint_text =~ range)

          case target do
            "chat_completions" ->
              assert Enum.any?(body.messages, &(&1 == %{role: "user", content: @author_text}))

              refute Enum.any?(
                       body.messages,
                       &match?(%{role: "tool", tool_call_id: "call-1"}, &1)
                     )

              refute Enum.any?(body.messages, fn message ->
                       Enum.any?(Map.get(message, :tool_calls, []), &(&1.id == "call-1"))
                     end)

            "anthropic_messages" ->
              assert Enum.any?(
                       body.messages,
                       &(&1 == %{role: "user", content: [%{type: "text", text: @author_text}]})
                     )

              refute Enum.any?(body.messages, fn message ->
                       Enum.any?(
                         Map.get(message, :content, []),
                         &match?(%{type: "tool_use", id: "call-1"}, &1)
                       )
                     end)

              refute Enum.any?(body.messages, fn message ->
                       Enum.any?(
                         Map.get(message, :content, []),
                         &match?(%{type: "tool_result", tool_use_id: "call-1"}, &1)
                       )
                     end)

            "responses_api" ->
              assert Enum.any?(body.input, fn item ->
                       item == %{
                         type: "message",
                         role: "user",
                         content: [%{type: "input_text", text: @author_text}]
                       }
                     end)

              refute Enum.any?(
                       body.input,
                       &match?(%{type: "function_call", call_id: "call-1"}, &1)
                     )

              refute Enum.any?(
                       body.input,
                       &match?(%{type: "function_call_output", call_id: "call-1"}, &1)
                     )
          end
        end
      end
    end
  end

  describe "G7 动态 scope（VS-00L §14）" do
    test "同一运行只供给当前完整状态，保留作者原话、工具组和不可逆观察撤销" do
      initial = runtime_scope(1, "initial_scope")

      old =
        runtime_scope(2)
        |> update_in([:blocks], fn [block] ->
          [
            block
            |> put_in([:content, "goal", "text"], "superseded-goal")
            |> put_in(
              [:content, "operation", "runtime", "authority_scope", "production_write"],
              true
            )
            |> put_in([:content, "coverage", "observation:old"], %{"status" => "stale"})
          ]
        end)

      latest = runtime_scope(3)

      exchange =
        List.update_at(g2_messages(), -1, fn message ->
          update_in(message.blocks, fn [block] ->
            [
              %{
                block
                | content: %{
                    "observation_ref" => "observation:old",
                    "facts" => %{"narrative_role" => "ENSEMBLE_POV"}
                  }
              }
            ]
          end)
        end)

      request = session_ir([initial | exchange] ++ [old, latest])
      assert :ok = RequestIR.validate(request)
      assert {:ok, selected} = RequestIR.select_supply(request)
      assert %{versions: %{"scope_revision" => 3}} = RequestIR.Scope.active_supply(selected)

      assert [%{versions: %{"scope_revision" => 3}}] =
               Enum.filter(selected.messages, &(&1.role == "scope_update"))

      # Preserve the canonical record and the actual native tool pairing.
      # Only the revoked working payload is replaced in the selected view.
      assert Enum.map(
               Enum.slice(request.messages, 1, length(exchange)),
               &RequestIR.MessageCoverage.strip/1
             ) == exchange

      assert Enum.map(
               Enum.take(selected.messages, length(exchange) - 1),
               &RequestIR.MessageCoverage.strip/1
             ) == Enum.drop(exchange, -1)

      assert [
               %{
                 call_id: "call-1",
                 status: "stale",
                 content: %{
                   "material_kind" => "historical_reference",
                   "observation_ref" => "observation:old"
                 }
               } = revoked
             ] =
               Enum.at(selected.messages, length(exchange) - 1).blocks

      refute Map.has_key?(revoked.content, "facts")

      assert Enum.map(RequestIR.visible_observations(selected), & &1.status) == ["stale"]
      assert {:error, _} = RequestIR.validate_used_refs(selected, ["character:1"])

      assert Enum.map(
               Enum.filter(request.messages, &(&1.role == "scope_update")),
               & &1.versions["scope_revision"]
             ) == [1, 2, 3]

      for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
        assert {:ok, body} = Projection.project(request, target)
        wire = Jason.encode!(body)
        assert wire =~ @author_text
        assert wire =~ "call-1"
        assert wire =~ "observation:old"
        assert wire =~ "当前材料资格"
        refute wire =~ "superseded-goal"
        refute wire =~ ~s(\\"production_write\\":true)
      end
    end

    test "未知及其它运行的范围证据不随当前运行状态替换而消失" do
      initial = runtime_scope(1, "initial_scope")
      old = runtime_scope(2)
      latest = runtime_scope(3)
      request = session_ir([initial | g2_messages()] ++ [old, latest])
      index = length(request.messages) - 2

      for owner <- [nil, "another-run"] do
        messages =
          List.update_at(request.messages, index, fn message ->
            if owner,
              do: put_in(message.canonical_ref.run_id, owner),
              else: Map.delete(message, :canonical_ref)
          end)

        source = %{request | messages: messages}
        historical = Enum.at(messages, index)
        assert {:ok, selected} = RequestIR.select_supply(source)
        assert historical in selected.messages
        assert List.last(messages) in selected.messages
        refute hd(messages) in selected.messages
        assert RequestIR.Scope.active_supply(selected) == List.last(messages)
      end
    end

    test "进入后继运行不复活前一运行已替代的主动状态" do
      obsolete =
        runtime_scope(1, "initial_scope")
        |> put_in([:blocks, Access.at(0), :content, "goal", "text"], "retired-run-state")

      first = session_ir([obsolete | g2_messages()] ++ [runtime_scope(2), runtime_scope(3)])
      assert {:ok, first_selected} = RequestIR.select_supply(first)

      history =
        first.messages
        |> Enum.reject(&(&1.role == "application_base"))
        |> Enum.map(&put_in(&1.canonical_ref[:run_status], "completed"))

      current_run = %{first.run | run_id: "run-g2", parent_turn_ref: "turn-2"}

      current_author =
        message(:user, :author, [RequestIR.text_block("继续检查角色。")], %{
          source_refs: [%{ref: "author_turn:turn-2"}]
        })

      messages =
        [hd(g1_messages()) | history] ++ [runtime_scope(1, "initial_scope"), current_author]

      source = %{
        first
        | run: current_run,
          messages: RequestIR.MessageCoverage.annotate(messages, current_run)
      }

      assert :ok = RequestIR.validate(source)
      assert {:ok, selected} = RequestIR.select_supply(source)

      for request <- [first_selected, selected] do
        refute Enum.any?(request.messages, &(&1.role == "checkpoint"))
      end

      assert [{first.run.run_id, 3}] ==
               for(
                 %{role: "scope_update", canonical_ref: ref, versions: versions} <-
                   first_selected.messages,
                 do: {ref.run_id, versions["scope_revision"]}
               )

      assert [{first.run.run_id, 3}, {current_run.run_id, 1}] ==
               for(
                 %{role: "scope_update", canonical_ref: ref, versions: versions} <-
                   selected.messages,
                 do: {ref.run_id, versions["scope_revision"]}
               )

      assert length(Enum.filter(source.messages, &(&1.role == "scope_update"))) == 4

      assert Enum.filter(history, &(&1.role in ["user", "assistant", "tool"])) ==
               Enum.filter(selected.messages, fn msg ->
                 msg.role in ["user", "assistant", "tool"] and
                   get_in(msg, [:canonical_ref, :run_id]) == first.run.run_id
               end)

      assert RequestIR.Scope.active_supply(selected).canonical_ref.run_id == current_run.run_id

      for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
        assert {:ok, body} = Projection.project(source, target)
        wire = Jason.encode!(body)
        assert wire =~ @author_text
        assert wire =~ "继续检查角色。"
        assert wire =~ "call-1"
        refute wire =~ "retired-run-state"
      end
    end

    test "资格更新在三种真实 wire 中只供给资格，不重复主动 Scope 或改变历史前缀" do
      content = %{
        work_id: "work-1",
        facts: %{work: %{ref: "work:work-1", work_id: "work-1", version: 3}},
        context: %{state: "当前创作范围"},
        goal: %{text: "只读探索"},
        operation: %{role: "judgment", runtime: %{consumed_budget: %{tool_calls: 1}}},
        coverage: %{"observation:read-1" => %{status: "complete"}}
      }

      scope =
        message(:scope_update, :application, [RequestIR.scope_block(content)], %{
          versions: %{"scope_revision" => 1, "work" => 3, "change_reason" => "initial_scope"},
          source_refs: base_refs()
        })

      # The qualification producer copies its previous full scope and merges
      # coverage; this is the real current canonical shape, not a new Base.
      qualifier =
        message(
          :scope_update,
          :application,
          [
            RequestIR.scope_block(
              put_in(content, [:coverage, "observation:read-1"], %{status: "stale"})
            )
          ],
          %{
            versions: %{
              "scope_revision" => 2,
              "work" => 3,
              "change_reason" => "observation_qualification_changed"
            },
            source_refs: base_refs()
          }
        )

      before = ir(g2_messages() ++ [scope])
      after_update = ir(before.messages ++ [qualifier])
      assert :ok = RequestIR.validate(after_update)

      assert RequestIR.Scope.observation_coverage(after_update.messages)["observation:read-1"] ==
               "stale"

      for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
        assert {:ok, first} = Projection.project(before, target)
        assert {:ok, second} = Projection.project(after_update, target)
        key = if target == "responses_api", do: :input, else: :messages
        previous = Map.fetch!(first, key)
        current = Map.fetch!(second, key)
        assert Enum.take(current, length(previous)) == previous

        text = projected_text(List.last(current))
        assert text =~ "仅更新观察资格"
        assert text =~ ~s("scope_revision":2)
        assert text =~ ~s("ref":"work:work-1")

        assert Jason.decode!(text |> String.split("\n", parts: 4) |> List.last()) == %{
                 "work_id" => "work-1",
                 "coverage" => %{"observation:read-1" => %{"status" => "stale"}}
               }
      end

      # All original facts and qualification history still belong to the IR.
      assert List.last(after_update.messages) == qualifier
      assert hd(qualifier.blocks).content["facts"] == hd(scope.blocks).content["facts"]
      assert RequestIR.Scope.current_base_supply(after_update.messages, "run-g1") == scope
    end

    test "原生观察的 canonical 调用身份同时用于 wire 与当前失效资格" do
      old =
        RequestIR.observation_block("live-read-1", %{
          status: "ok",
          source_refs: ["archive:profile"],
          content: %{"tool" => "read_archive", "facet" => "profile", "summary" => "旧记录：三条驿道"}
        })

      current =
        RequestIR.observation_block("live-read-2", %{
          status: "ok",
          source_refs: ["archive:profile"],
          content: %{"tool" => "read_archive", "facet" => "profile", "summary" => "现行记录：两条驿道"}
        })

      qualification =
        message(
          :scope_update,
          :application,
          [
            RequestIR.scope_block(%{
              "work_id" => "work-1",
              "coverage" => %{"observation:live-read-1" => %{"status" => "stale"}}
            })
          ],
          %{versions: %{"change_reason" => "observation_qualification_changed"}}
        )

      messages =
        g1_messages() ++
          [
            message(:assistant, :model, [
              RequestIR.tool_call_block("read_archive", %{"facet" => "profile"}, "live-read-1")
            ]),
            message(:tool, :tool_result, [old]),
            qualification,
            message(:assistant, :model, [
              RequestIR.tool_call_block("read_archive", %{"facet" => "profile"}, "live-read-2")
            ]),
            message(:tool, :tool_result, [current])
          ]

      source =
        ir(messages,
          tools: [%{name: "read_archive", description: "读取档案", input_schema: %{type: "object"}}]
        )

      assert {:ok, selected} = RequestIR.select_supply(source)

      assert RequestIR.Observation.supplied_identities(selected.messages) ==
               MapSet.new(["observation:live-read-1", "observation:live-read-2"])

      assert Enum.map(RequestIR.Observation.visible_observations(selected), & &1.status) ==
               ["stale", "ok"]

      assert [^current] = RequestIR.Observation.usable_observations(selected)
      assert old.status == "ok"

      for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
        assert {:ok, wire} = Projection.project(source, target)
        encoded = Jason.encode!(wire)
        assert encoded =~ "observation:live-read-1"
        assert encoded =~ "observation:live-read-2"
        refute encoded =~ "旧记录：三条驿道"
        assert encoded =~ "historical_reference"
        assert encoded =~ "现行记录：两条驿道"
      end

      assert Jason.decode!(Projection.structured_content(old))["observation_ref"] ==
               "observation:live-read-1"

      refute Map.has_key?(old.content, "observation_ref")
    end

    test "三种投影无文本 scope 仍等价且保留历史证据、顺序和版本" do
      scope = fn state, revision ->
        content = %{
          work_id: "work-1",
          facts: %{work: %{ref: "work:work-1", work_id: "work-1", version: 3}},
          context: %{state: state, opaque: %{"未知键" => [false, nil, "  原字节\n"]}}
        }

        message(:scope_update, :application, [RequestIR.scope_block(content)], %{
          versions: %{"scope_revision" => revision, "work" => 3},
          source_refs: base_refs()
        })
      end

      legacy_text = "  历史范围原文\n保留为证据，不解析为新事实。 "
      legacy = message(:scope_update, :application, [RequestIR.text_block(legacy_text)])
      historical = g1_messages() ++ [legacy]
      first = ir(historical ++ [scope.("只读探索开放", 9)])
      second = ir(historical ++ [scope.("只读探索开放", 9), scope.("只读探索关闭", 1)])

      assert Projection.text_of(List.last(second.messages).blocks) == ""
      assert :ok = RequestIR.validate(first)
      assert :ok = RequestIR.validate(second)

      texts =
        for target <- ["chat_completions", "anthropic_messages", "responses_api"] do
          assert {:ok, first_body} = Projection.project(first, target)
          assert {:ok, second_body} = Projection.project(second, target)
          first_items = Map.get(first_body, :messages, first_body[:input])
          second_items = Map.get(second_body, :messages, second_body[:input])

          assert Enum.take(second_items, length(first_items)) == first_items

          assert projected_text(Enum.at(second_items, -3)) ==
                   "【应用数据 · scope_update · 后续范围更新优先；版本号不跨运行排序】\n版本：{}\n来源：[]\n" <> legacy_text

          scope_text = projected_text(List.last(second_items))
          assert scope_text =~ "版本号不跨运行排序"
          assert scope_text =~ ~s("scope_revision":1)
          assert scope_text =~ ~s("ref":"work:work-1")
          content = scope_text |> String.split("\n", parts: 4) |> List.last() |> Jason.decode!()

          assert content["context"] == %{
                   "state" => "只读探索关闭",
                   "opaque" => %{"未知键" => [false, nil, "  原字节\n"]}
                 }

          assert content["facts"]["work"]["version"] == 3
          scope_text
        end

      assert length(Enum.uniq(texts)) == 1
    end

    test "Anthropic 投影 1:1 保留连续 user：作者独立消息、追加 scope 为新条目、严格前缀" do
      base =
        message(:application_base, :application, [RequestIR.text_block("run goal: 基础材料")], %{
          source_refs: []
        })

      scope_1 =
        message(
          :scope_update,
          :application,
          [
            RequestIR.scope_block(%{work_id: "work-1", context: %{state: "只读探索开放"}})
          ],
          %{
            versions: %{"scope_revision" => 1}
          }
        )

      scope_2 =
        message(
          :scope_update,
          :application,
          [
            RequestIR.scope_block(%{work_id: "work-1", context: %{state: "只读探索关闭"}})
          ],
          %{
            versions: %{"scope_revision" => 2}
          }
        )

      author =
        message(:user, :author, [RequestIR.text_block(@author_text)], %{
          source_refs: [%{ref: "author_turn:turn-1"}]
        })

      {:ok, first} = Projection.project(ir([base, scope_1, author]), "anthropic_messages")

      {:ok, second} =
        Projection.project(ir([base, scope_1, author, scope_2]), "anthropic_messages")

      # 1) 连续 user 不合并：application_base / scope / 作者各自一条独立消息
      assert Enum.map(first.messages, & &1.role) == ["user", "user", "user"]
      assert length(second.messages) == 4

      # 2) 作者原话在自己的 user 消息内，字节不变（I-ART-2）
      author_message = Enum.at(first.messages, 2)
      assert author_message.role == "user"
      assert [%{type: "text", text: text}] = author_message.content
      assert text == @author_text

      # 3) G7 严格前缀：新增 scope 是追加的独立消息，前次 body 是后次 body 的前缀
      assert Enum.take(second.messages, length(first.messages)) == first.messages

      # 4) 新增 scope 仍是独立 user 消息
      last_message = List.last(second.messages)
      assert last_message.role == "user"
      assert [%{type: "text", text: scope_text}] = last_message.content
      assert scope_text =~ "只读探索关闭"
    end
  end

  describe "工具选择与投影边界" do
    test "tool_choice: none 不是工具调用模式，但工具目录仍原样进入 canonical 投影" do
      ir =
        %{
          ir([message(:user, :author, [RequestIR.text_block("观察")])],
            tools: [%{name: "agent_plan_revision", input_schema: %{type: "object"}}]
          )
          | projection: %{tool_choice: "none"}
        }

      refute RequestIR.Tools.tool_call_prompt?(ir)

      # 工具与选择只由 canonical IR 投影承载；请求不携带第二套工具注入状态。
      assert {:ok, body} = Projection.project(ir, "chat_completions")
      assert body.tool_choice == "none"
      assert [%{function: %{name: "agent_plan_revision"}}] = body.tools

      named = %{ir | projection: %{tool_choice: "agent_plan_revision"}}
      assert RequestIR.Tools.tool_call_prompt?(named)
    end
  end

  describe "adapter 原生投影边界（VS-00L §19.1）" do
    test "Provider 工具事实直接读取 IR 的 active tools 与 projection.tool_choice" do
      ir = ir(g2_messages(), refs: observed_refs())
      assert {:ok, prepared} = RequestIR.prepare_request(ir, tool_choice: "required")

      assert RequestIR.Tools.tool_specs(prepared) |> Enum.map(& &1.name) == [
               "read_character"
             ]

      assert RequestIR.Tools.tool_choice(prepared) == "required"
      assert RequestIR.Tools.tool_call_prompt?(prepared)
    end

    test "CP4a：当前阶段工具投影与 canonical 工具历史分离" do
      ir =
        ir(g1_messages(),
          tools:
            tools() ++
              [
                %{
                  name: "report_quality_findings",
                  description: "质量复核",
                  input_schema: %{type: "object"}
                }
              ]
        )

      assert {:ok, prepared} =
               RequestIR.prepare_request(ir,
                 tool_names: ["report_quality_findings"],
                 tool_choice: "report_quality_findings"
               )

      assert Enum.map(prepared.tools, & &1.name) == ["report_quality_findings"]
      assert RequestIR.Tools.tool_choice(prepared) == "report_quality_findings"
      assert length(ir.tools) == 2

      assert {:error, {:unknown_tool_names, ["missing_tool"]}} =
               RequestIR.prepare_request(ir, tool_names: ["missing_tool"])
    end
  end
end
