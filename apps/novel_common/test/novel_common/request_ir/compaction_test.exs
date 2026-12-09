defmodule NovelCommon.RequestIR.CompactionTest do
  use ExUnit.Case, async: true

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Compaction
  alias NovelCommon.RequestIR.DiscussionSummary
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.Projection

  @author "  先保留两种方案。\r\n等我确定视角再比较代价。  "
  @promise "等你确定视角后，我还会把第二方案与第三方案的代价逐项比较。"
  @old_text "这段早期长答的逐字论证不再常驻请求。\n" <> @promise
  @targets ~w(chat_completions anthropic_messages responses_api)

  test "从实际工作窗口派生旧只读完整组，保留作者、当前回合与非只读交换" do
    pair = fn owner, sequence, names, status ->
      calls =
        Enum.with_index(names, fn name, index ->
          RequestIR.tool_call_block(name, %{}, "#{owner}-#{sequence}-#{index}")
        end)

      results =
        Enum.map(calls, fn call ->
          RequestIR.observation_block(call.call_id, %{
            source_refs: ["chapter:real"],
            content: %{"summary" => "原文"}
          })
        end)

      [
        RequestIR.message(:assistant, :model, calls, %{
          canonical_ref: coordinate(owner, sequence, status)
        }),
        RequestIR.message(:tool, :tool_result, results, %{
          canonical_ref: coordinate(owner, sequence + 1, status)
        })
      ]
    end

    messages =
      history()
      |> List.insert_at(4, pair.("old", 5, ["read_archive", "read_chapter"], "completed"))
      |> List.flatten()
      |> List.insert_at(6, [
        text_message("proposal", 1, "user", "author", "先给候选，不要替我采纳。", "completed", [
          %{ref: "turn-proposal"}
        ]),
        pair.("proposal", 2, ["read_chapter"], "completed"),
        pair.("proposal", 4, ["propose_prose"], "completed")
      ])
      |> List.flatten()
      |> then(&(&1 ++ pair.("current", 5, ["read_chapter"], "running")))

    source = %{ir(messages) | context_scope: :session}
    assert {:ok, actual} = RequestIR.select_supply(source)
    assert {:ok, block} = Compaction.readonly_checkpoint(source, actual, 1)
    assert block.covers.call_ids == ["old-5-0", "old-5-1"]
    assert block.covers.turn_range == "turn-old"

    message =
      RequestIR.message(:checkpoint, :application, [block], %{
        canonical_ref: coordinate("current", 7, "running")
      })

    next_source = %{source | messages: messages ++ [message]}
    assert {:ok, after_fold} = RequestIR.select_supply(next_source)

    assert RequestIR.call_ids(after_fold.messages) == [
             "proposal-2-0",
             "proposal-4-0",
             "current-5-0"
           ]

    assert Enum.filter(after_fold.messages, &(&1.role == "user")) ==
             Enum.filter(messages, &(&1.role == "user"))

    assert :none = Compaction.readonly_checkpoint(next_source, after_fold, 1)
  end

  test "idle compaction has its own operation identity and protects the last actual author turn" do
    exchange = fn owner ->
      id = owner <> "-read"

      [
        RequestIR.message(
          :assistant,
          :model,
          [RequestIR.tool_call_block("read_chapter", %{}, id)],
          %{
            canonical_ref: coordinate(owner, 3, "completed")
          }
        ),
        RequestIR.message(
          :tool,
          :tool_result,
          [
            RequestIR.observation_block(id, %{
              source_refs: ["chapter:real"],
              content: %{"text" => "原章"}
            })
          ],
          %{canonical_ref: coordinate(owner, 4, "completed")}
        )
      ]
    end

    messages =
      [
        scope("old", 1, "completed", 1, "旧范围"),
        text_message("old", 2, "user", "author", @author, "completed", [%{ref: "turn-old"}])
      ] ++
        exchange.("old") ++
        [
          scope("latest", 1, "completed", 1, "最后真实范围"),
          text_message("latest", 2, "user", "author", "继续原来的创作。", "completed", [
            %{ref: "turn-latest"}
          ])
        ] ++ exchange.("latest")

    source = %{
      ir(messages)
      | context_scope: :session,
        run: RequestIR.run_envelope(coordinate("latest", 2, "completed"))
    }

    assert {:ok, selected} = RequestIR.select_supply(source)
    assert {:ok, block} = Compaction.readonly_checkpoint(source, selected, 1)
    assert block.covers.call_ids == ["old-read"]

    operation =
      %{coordinate("compact-op", 1, "completed") | parent_turn_ref: nil}
      |> Map.put(:operation_kind, "compaction")

    assert RequestIR.session_scope(operation) == :session

    checkpoint =
      RequestIR.message(:checkpoint, :application, [block], %{canonical_ref: operation})

    next = %{source | messages: messages ++ [checkpoint]}

    assert {:ok, reduced} = RequestIR.select_supply(next)
    assert RequestIR.call_ids(reduced.messages) == ["latest-read"]

    assert Enum.filter(reduced.messages, &(&1.role == "user")) ==
             Enum.filter(messages, &(&1.role == "user"))

    assert :none = Compaction.readonly_checkpoint(next, reduced, 1)

    covers = %{call_ids: ["latest-read"], message_refs: [], turn_range: "turn-latest"}
    {refs, versions} = Compaction.evidence(messages, covers)
    forbidden = RequestIR.checkpoint_block(covers, Enum.uniq(refs), versions, ["原文可回查"], "整理")

    invalid =
      RequestIR.message(:checkpoint, :application, [forbidden], %{canonical_ref: operation})

    assert {:error, :checkpoint_current_turn_protected} =
             RequestIR.select_supply(%{source | messages: messages ++ [invalid]})

    fake = %{checkpoint | canonical_ref: Map.delete(operation, :operation_kind)}

    assert {:error, :checkpoint_turn_range_unavailable} =
             RequestIR.select_supply(%{source | messages: messages ++ [fake]})
  end

  test "退役摘要协议不参与合法覆盖或三 wire，原作者及历史字节不变" do
    for raw <- [
          ~s({"version":"authoring-discussion-summary/v1","entries":[{"source_index":0,"summary":"旧讨论","retained_obligations":[]}]}),
          ~s({"version":"authoring-discussion-summary/v2","entries":[{"source_index":0,"summary":"旧讨论","retained_fragment_indices":[0]}]})
        ] do
      original = checkpoint()
      [block] = original.blocks
      retired = %{original | blocks: [%{block | discussion: discussion(raw)}]}
      canonical = history() ++ [retired]
      assert {:error, :unsupported_discussion_protocol} = RequestIR.validate(ir(canonical))

      for target <- @targets do
        assert {:error, :unsupported_discussion_protocol} =
                 Projection.project(ir(canonical), target)
      end

      assert Enum.drop(canonical, -1) == history()
      assert hd(List.last(canonical).blocks).discussion.response_text == raw
    end
  end

  test "普通未整理会话跨 Run 保留每条真实作者原话，不以终态或历史位置裁剪" do
    source = ir(history())
    assert {:ok, selected} = RequestIR.select_supply(source)
    originals = Enum.filter(source.messages, &(&1.role == "user" and &1.provenance == "author"))

    assert Enum.filter(selected.messages, &(&1.role == "user" and &1.provenance == "author")) ==
             originals

    assert length(originals) == 3
    refute Enum.any?(selected.messages, &(&1.role == "checkpoint"))

    for target <- @targets do
      assert {:ok, body} = Projection.project(source, target)

      for message <- originals do
        assert Projection.text_of(message.blocks) in wire_texts(body)
      end
    end
  end

  test "交错历史工作单元按各自真实作者位置绑定，不借其它 run 或后续作者输入" do
    second_author =
      text_message("other", 2, "user", "author", "另一作者输入。", "completed", [%{ref: "turn-other"}])

    second_reply = text_message("other", 3, "assistant", "model", "另一回复。", "completed")

    next_author =
      text_message("old", 5, "user", "author", "后续补充。", "completed", [%{ref: "turn-old-2"}])

    next_reply = text_message("old", 6, "assistant", "model", "后续回复。", "completed")

    messages =
      history()
      |> List.insert_at(3, second_author)
      |> List.insert_at(5, next_author)
      |> List.insert_at(6, second_reply)
      |> List.insert_at(7, next_reply)

    selectors = [
      List.last(references()),
      MessageCoverage.selector(second_reply),
      MessageCoverage.selector(next_reply)
    ]

    assert {:ok, units} = Compaction.discussion_sources(messages, covers(selectors))

    assert Enum.map(units, & &1.author.ref) == ["turn-old", "turn-other", "turn-old-2"]

    assert Enum.map(units, fn unit -> Enum.map(unit.messages, & &1.source) end) == [
             [%{run_id: "old", run_sequence: 4}],
             [%{run_id: "other", run_sequence: 3}],
             [%{run_id: "old", run_sequence: 6}]
           ]

    assert Enum.map(Compaction.discussion_source_records(units), & &1.source_index) == [0, 1, 2]
  end

  test "历史工作单元按真实作者坐标聚合交互，连续性摘要不重复逐回复说明" do
    extra = text_message("old", 7, "assistant", "model", "已经给出证据；还需确认视角。", "completed")

    messages =
      history()
      |> List.insert_at(4, Enum.at(tool_messages("old", 5, ["work-unit-read"], "completed"), 0))
      |> List.insert_at(5, Enum.at(tool_messages("old", 5, ["work-unit-read"], "completed"), 1))
      |> List.insert_at(6, extra)

    selectors = [List.last(references()), MessageCoverage.selector(extra)]
    selection = covers(selectors)
    assert {:ok, [unit]} = Compaction.discussion_sources(messages, selection)
    assert unit.author.source == %{run_id: "old", run_sequence: 3}
    assert unit.author.text == @author
    assert Enum.map(unit.messages, & &1.source.run_sequence) == [4, 5, 6, 7]
    assert Enum.map(unit.messages, & &1.role) == ["assistant", "assistant", "tool", "assistant"]

    assert {:ok, material} = Compaction.discussion_material([unit])

    assert %{"material_kind" => "quoted_work_units", "units" => [encoded]} =
             Jason.decode!(material)

    assert encoded["author"]["text"] == @author
    assert Enum.count(encoded["messages"], &Map.has_key?(&1, "source_index")) == 2
    assert Enum.any?(encoded["messages"], &(&1["role"] == "tool"))

    raw =
      Jason.encode!(%{
        version: "authoring-discussion-summary/v3",
        summary: "早期曾讨论方案并读取材料；视角确定后的比较仍需处理。",
        entries: [
          %{source_index: 0, retained_fragment_indices: [1]},
          %{source_index: 1, retained_fragment_indices: []}
        ]
      })

    assert :ok = Compaction.validate_discussion(discussion(raw), [unit])

    assert %{summary: summary, retained_sources: [retained], authority: "none"} =
             DiscussionSummary.projection(discussion(raw), [unit])

    assert summary =~ "视角"
    assert retained.locator == %{run_id: "old", run_sequence: 4}
    assert retained.retained_source_fragments == [@promise]

    original = checkpoint(selectors)
    [block] = original.blocks
    saved = %{original | blocks: [%{block | discussion: discussion(raw)}]}
    canonical = messages ++ [saved]
    assert :ok = RequestIR.validate(ir(canonical))

    for target <- @targets do
      assert {:ok, body} = Projection.project(ir(canonical), target)
      texts = wire_texts(body)
      assert @author in texts
      refute @old_text in texts
      assert Enum.any?(texts, &String.contains?(&1, @promise))
      assert Jason.encode!(body) =~ "work-unit-read"
      assert "我还在等作者回答，不能用整理关闭这个问题。" in texts
    end

    for entries <- [
          [],
          [%{source_index: 0, retained_fragment_indices: [1]}],
          [
            %{source_index: 0.0, retained_fragment_indices: [1]},
            %{source_index: 1, retained_fragment_indices: []}
          ],
          [
            %{source_index: 1, retained_fragment_indices: []},
            %{source_index: 0, retained_fragment_indices: [1]}
          ],
          [
            %{source_index: 0, retained_fragment_indices: [99]},
            %{source_index: 1, retained_fragment_indices: []}
          ]
        ] do
      invalid =
        Jason.encode!(%{
          version: "authoring-discussion-summary/v3",
          summary: "摘要",
          entries: entries
        })

      assert {:error, :checkpoint_invalid_discussion} =
               Compaction.validate_discussion(discussion(invalid), [unit])
    end
  end

  test "工作单元输入与片段校验保留完整行字节" do
    source = %{
      source_index: 0,
      source: %{run_id: "old", run_sequence: 4},
      text: "甲\r\n乙\r丙\n丁",
      author_text: "作者"
    }

    assert {:ok, material} = Compaction.discussion_material([unit_fixture(source)])
    [unit] = Jason.decode!(material)["units"]
    [input] = unit["messages"]
    refute Map.has_key?(input, "text")
    refute Map.has_key?(input, "blocks")

    assert input["fragments"] == [
             %{"fragment_index" => 0, "text" => "甲\r\n"},
             %{"fragment_index" => 1, "text" => "乙\r"},
             %{"fragment_index" => 2, "text" => "丙\n"},
             %{"fragment_index" => 3, "text" => "丁"}
           ]

    make = fn indices ->
      text =
        Jason.encode!(%{
          version: "authoring-discussion-summary/v3",
          summary: "待回答",
          entries: [%{source_index: 0, retained_fragment_indices: indices}]
        })

      %{
        response_text: text,
        response_sha256: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower),
        provider_call_ref: "call",
        provider_run_ref: "run"
      }
    end

    units = [unit_fixture(source)]
    discussion = make.([0, 2])
    assert :ok = Compaction.validate_discussion(discussion, units)

    assert %{retained_sources: [%{retained_source_fragments: ["甲\r\n", "丙\n"]}]} =
             DiscussionSummary.projection(discussion, units)

    assert %{retained_sources: [%{retained_source_fragments: ["甲\r\n乙\r丙\n丁"]}]} =
             DiscussionSummary.projection(make.([0, 1, 2, 3]), units)

    for invalid <- [[-1], [4], [1.0], ["0"], [0, 0], [2, 0]] do
      assert {:error, :checkpoint_invalid_discussion} =
               Compaction.validate_discussion(make.(invalid), units)
    end
  end

  test "历史四类原文在现役三 wire 只作中性片段，不变成义务分类" do
    # 四类性质由字面 fixture 给定；预期只证明来源保真，不判断是否履行。
    fragments = [
      "已给出两种路线的逐项比较。\r\n",
      "也可以考虑先写短篇。",
      "第二视角暂未选择。\r",
      "我会再补充风险表。\n"
    ]

    for text <- fragments do
      messages =
        Enum.map(history(), fn
          %{canonical_ref: %{run_id: "old", run_sequence: 4}} = message ->
            %{message | blocks: [RequestIR.text_block(text)]}

          message ->
            message
        end)

      raw =
        Jason.encode!(%{
          version: "authoring-discussion-summary/v3",
          summary: "原讨论材料",
          entries: [%{source_index: 0, retained_fragment_indices: [0]}]
        }) <> "\r\n"

      original = checkpoint()
      [block] = original.blocks
      saved = discussion(raw)
      current = %{original | blocks: [%{block | discussion: saved}]}
      canonical = messages ++ [current]
      assert :ok = RequestIR.validate(ir(canonical))

      expected = %{
        "provenance" => "model_derived_history",
        "authority" => "none",
        "summary" => "原讨论材料",
        "retained_sources" => [
          %{
            "source" => %{"ref" => "session_message:old:4", "version" => 1},
            "locator" => %{"run_id" => "old", "run_sequence" => 4},
            "retained_source_fragments" => [text]
          }
        ]
      }

      for target <- @targets do
        assert {:ok, body} = Projection.project(ir(canonical), target)

        checkpoint_text =
          Enum.find(wire_texts(body), &String.contains?(&1, "模型派生的历史讨论摘要"))

        projected = checkpoint_text |> String.split("\n") |> List.last() |> Jason.decode!()
        assert projected == expected
        refute Map.has_key?(hd(projected["retained_sources"]), "retained_obligations")

        # 重放同一历史原响应只作纯投影，不产生 Provider 调用或改写其原字节。
        assert {:ok, ^body} = Projection.project(ir(canonical), target)
      end

      assert hd(List.last(canonical).blocks).discussion == saved
      assert saved.response_text == raw

      assert saved.response_sha256 ==
               :crypto.hash(:sha256, raw) |> Base.encode16(case: :lower)

      assert Jason.decode!(saved.response_text)["version"] == "authoring-discussion-summary/v3"
    end
  end

  test "三 wire 从 checkpoint 之前的原历史取片段，不改变 canonical" do
    raw =
      ~s({"version":"authoring-discussion-summary/v3","summary":"比较未完成","entries":[{"source_index":0,"retained_fragment_indices":[1]}]})

    original = checkpoint()
    [block] = original.blocks
    current = %{original | blocks: [%{block | discussion: discussion(raw)}]}
    messages = history() ++ [current]
    assert :ok = RequestIR.validate(ir(messages))

    for target <- @targets do
      assert {:ok, body} = Projection.project(ir(messages), target)
      assert Enum.any?(wire_texts(body), &String.contains?(&1, @promise))
      refute @old_text in wire_texts(body)
    end

    assert hd(List.last(messages).blocks).discussion.response_text == raw
    assert Enum.drop(messages, -1) == history()

    assert {:error, :invalid_checkpoint_message} =
             RequestIR.validate(ir(Compaction.project(messages)))
  end

  test "节选省略已给材料时，三 wire 固定告知非穷尽并保留原文定位，不改写源" do
    original_text = "方案甲：降低延迟，代价是维护复杂。\n方案乙：维护简单，代价是等待更久。\n部署成本尚未比较。"

    messages =
      Enum.map(history(), fn
        %{canonical_ref: %{run_id: "old", run_sequence: 4}} = message ->
          %{message | blocks: [RequestIR.text_block(original_text)]}

        message ->
          message
      end)

    raw =
      ~s({"version":"authoring-discussion-summary/v3","summary":"早期讨论提供两方案取舍，部署成本仍待比较。","entries":[{"source_index":0,"retained_fragment_indices":[2]}]})

    original = checkpoint()
    [block] = original.blocks
    current = %{original | blocks: [%{block | discussion: discussion(raw)}]}

    for target <- @targets do
      assert {:ok, body} = Projection.project(ir(messages ++ [current]), target)
      text = Enum.join(wire_texts(body), "\n")
      assert text =~ "摘要与保留片段不是穷尽清单"
      assert text =~ "未提及不证明原文不存在"
      assert text =~ "session_message_read"
      assert text =~ ~s("locator":{"run_id":"old","run_sequence":4})
      assert text =~ "部署成本尚未比较"
      refute text =~ "方案乙：维护简单"
    end

    assert Enum.at(messages, 3).blocks == [RequestIR.text_block(original_text)]
    assert hd(current.blocks).discussion.response_text == raw
  end

  test "工作单元编号保留空行和尾换行且预算包含完整材料" do
    source = %{
      source_index: 0,
      source: %{run_id: "source", run_sequence: 3},
      author_text: "",
      text: "\r\n\n末\r"
    }

    assert {:ok, material} = Compaction.discussion_material([unit_fixture(source)])

    assert get_in(Jason.decode!(material), [
             "units",
             Access.at(0),
             "messages",
             Access.at(0),
             "fragments"
           ]) == [
             %{"fragment_index" => 0, "text" => "\r\n"},
             %{"fragment_index" => 1, "text" => "\n"},
             %{"fragment_index" => 2, "text" => "末\r"}
           ]

    # 原文本小于预算，但完整片段 JSON 超限；不可截断原文迁就预算。
    assert {:error, :discussion_summary_input_budget_exceeded} =
             Compaction.discussion_material([
               unit_fixture(%{source | text: String.duplicate("x\n", 5000)})
             ])
  end

  test "来源身份由真实坐标确定；正文、作者上下文和分组序号不得创造新来源" do
    source = %{
      source_index: 0,
      source: %{run_id: "source-run", run_sequence: 4},
      text: "原始模型原文",
      author_text: "原始作者原文"
    }

    identity = Compaction.discussion_source_key(source, run())
    assert identity == ~s(authoring-session-source/v1:["ws","work","session","source-run",4])
    assert Compaction.valid_discussion_source_key?(identity, run())
    refute Compaction.valid_discussion_source_key?(String.replace(identity, ",", ", "), run())
    refute Compaction.valid_discussion_source_key?(String.duplicate("a", 64), run())
    refute Compaction.valid_discussion_source_key?(identity, %{run() | work_id: "wrong-work"})

    for changed <- [
          Map.put(source, :text, "被篡改的模型原文"),
          Map.put(source, :author_text, "被错绑的作者原文"),
          Map.put(source, :source_index, 9)
        ] do
      assert Compaction.discussion_source_key(changed, run()) == identity
    end

    refute Compaction.discussion_source_key(put_in(source.source.run_sequence, 5), run()) ==
             identity

    refute Compaction.discussion_source_key(source, %{run() | session_id: "other-session"}) ==
             identity
  end

  test "没有 checkpoint 时，全部原文、旧 Scope 与当前范围按原序保留" do
    messages = history()
    assert Compaction.project(messages) == messages
    assert :ok = RequestIR.validate(ir(messages))

    for target <- @targets do
      assert {:ok, body} = Projection.project(ir(messages), target)
      assert @author in wire_texts(body)
      assert @old_text in wire_texts(body)
    end
  end

  test "零工具调用的合法覆盖只替代精确旧源，三 wire 保留作者、当前范围及逐字未履行承诺" do
    originals = history()
    messages = originals ++ [checkpoint()]
    assert :ok = RequestIR.validate(ir(messages))
    assert Enum.take(messages, length(originals)) == originals

    # 预注册的身份集合是独立 oracle；不从 selector/evidence/project 派生预期。
    expected = [
      {"current", 1},
      {"old", 3},
      {"active", 2},
      {"active", 3},
      {"active", 4},
      {"current", 2},
      {"current", 3},
      {"current", 4},
      {"current", 5}
    ]

    actual =
      Compaction.project(messages)
      |> Enum.map(&{&1.canonical_ref.run_id, &1.canonical_ref.run_sequence})

    assert actual == expected

    for target <- @targets do
      assert {:ok, body} = Projection.project(ir(messages), target)
      text = wire_texts(body)
      assert @author in text
      refute @old_text in text
      assert "我还在等作者回答，不能用整理关闭这个问题。" in text
      assert "当前回复保持原文。" in text
      assert Enum.any?(text, &String.contains?(&1, @promise))
      assert Enum.any?(text, &String.contains?(&1, "当前范围事实"))
      assert Enum.any?(text, &String.contains?(&1, "model_derived_history"))
      assert Enum.any?(text, &String.contains?(&1, ~s("authority":"none")))
      refute Enum.any?(text, &String.contains?(&1, "旧范围完整正文"))
    end
  end

  test "相同文字不同身份仍是不同原文；只选一个坐标不会吞掉另一个" do
    twin = text_message("twin", 4, "assistant", "model", @old_text, "completed")
    messages = List.insert_at(history(), 4, twin) ++ [checkpoint()]
    assert :ok = Compaction.validate(messages)
    projected = Compaction.project(messages)

    assert Enum.count(
             projected,
             &(&1.role == "assistant" and Projection.text_of(&1.blocks) == @old_text)
           ) == 1

    assert Enum.any?(projected, &(&1.canonical_ref.run_id == "twin"))
  end

  test "未知、未来、重复、错版本、错角色与错来源坐标拒绝" do
    [scope, discussion] = references()

    invalid = [
      [Map.put(scope, :run_id, "unknown"), discussion],
      [Map.put(scope, :run_sequence, 99), discussion],
      [scope, scope, discussion],
      [Map.put(scope, :versions, %{"scope_revision" => 9}), discussion],
      [Map.put(scope, :role, "assistant"), discussion],
      [Map.put(scope, :source_refs, [%{ref: "scope:another", version: 1}]), discussion]
    ]

    for refs <- invalid do
      assert {:error, _} = Compaction.validate(history() ++ [checkpoint(refs)])
    end
  end

  test "当前 Scope、当前讨论、活动外 run 讨论、作者原文和混合工具消息不是可覆盖旧消息" do
    for {id, sequence, role, refs, versions} <- [
          {"current", 2, "scope_update", [%{ref: "scope:current", version: 1}],
           %{"scope_revision" => 1}},
          {"current", 4, "assistant", [], %{}},
          {"active", 4, "assistant", [], %{}},
          {"old", 3, "user", [%{ref: "turn-old"}], %{}}
        ] do
      selector = %{
        run_id: id,
        run_sequence: sequence,
        role: role,
        source_refs: refs,
        versions: versions
      }

      expected =
        cond do
          role == "user" -> :checkpoint_invalid_message_refs
          id == "current" -> :checkpoint_current_turn_protected
          true -> :checkpoint_protected_or_repeated_message
        end

      assert {:error, ^expected} = Compaction.validate(history() ++ [checkpoint([selector])])
    end

    mixed = RequestIR.tool_call_block("read_character", %{}, "unclosed")

    messages =
      Enum.map(history(), fn
        %{canonical_ref: %{run_id: "old", run_sequence: 4}} = message ->
          %{message | blocks: message.blocks ++ [mixed]}

        message ->
          message
      end)

    assert {:error, :checkpoint_protected_or_repeated_message} =
             Compaction.validate(messages ++ [checkpoint()])
  end

  test "重复实际来源坐标不能被Map覆盖；坏作者来源返回明确拒绝而非异常" do
    duplicate = text_message("old", 4, "assistant", "model", "同坐标不同内容", "completed")

    assert {:error, :checkpoint_ambiguous_message} =
             Compaction.validate(List.insert_at(history(), 4, duplicate) ++ [checkpoint()])

    for bad <- ["turn-old", 42] do
      messages =
        Enum.map(history(), fn
          %{canonical_ref: %{run_id: "old", run_sequence: 3}} = author ->
            %{author | source_refs: [bad]}

          message ->
            message
        end)

      assert {:error, :checkpoint_turn_range_unavailable} =
               Compaction.turn_range(messages, covers(), & &1.canonical_ref.run_id)
    end
  end

  test "同一消息不能由第二条 checkpoint 重复覆盖，范围说明不授予覆盖权限" do
    second = checkpoint() |> put_in([:canonical_ref, :run_sequence], 6)
    assert {:error, _} = Compaction.validate(history() ++ [checkpoint(), second])

    assert {:error, :checkpoint_selection_required} =
             Compaction.require_selection(%{turn_range: "turn-old..turn-current"})

    assert {:error, :checkpoint_selection_required} =
             Compaction.require_selection(%{call_ids: [], message_refs: []})
  end

  test "当前 covers 两类选择键均必填，旧缺键输入不会被构造器或校验补成合法" do
    for missing <- [:call_ids, :message_refs] do
      incomplete = Map.delete(covers(), missing)
      assert {:error, :checkpoint_selection_required} = Compaction.require_selection(incomplete)
      original = checkpoint()
      [block] = original.blocks
      invalid = %{original | blocks: [%{block | covers: incomplete}]}
      assert {:error, :invalid_checkpoint_block} = RequestIR.validate(ir(history() ++ [invalid]))
    end
  end

  test "摘要必须绑定源、精确响应 hash、严格版本及逐字引用；结构正确不代签语义完整" do
    assert {:ok, [unit] = sources} = Compaction.discussion_sources(history(), covers())
    assert unit.author.text == @author

    assert Compaction.discussion_source_records(sources) == [
             %{source_index: 0, source: %{run_id: "old", run_sequence: 4}, text: @old_text}
           ]

    assert :ok = Compaction.validate_discussion(discussion(), sources)
    assert {:error, _} = Compaction.validate_discussion(nil, sources)
    assert {:error, _} = Compaction.validate_discussion(discussion(), [])

    assert {:error, _} =
             Compaction.validate_discussion(
               Map.put(discussion(), :response_sha256, "wrong"),
               sources
             )

    for raw <- [
          ~s({"version":"unknown","summary":"讨论","entries":[{"source_index":0,"retained_fragment_indices":[]}]}),
          ~s({"version":"authoring-discussion-summary/v3","summary":"讨论","entries":[]}),
          ~s({"version":"authoring-discussion-summary/v3","summary":"讨论","entries":[{"source_index":1,"retained_fragment_indices":[]}]}),
          ~s({"version":"authoring-discussion-summary/v3","summary":"讨论","entries":[{"source_index":0,"retained_fragment_indices":[99]}]}),
          ~s({"version":"authoring-discussion-summary/v3","summary":"讨论","entries":[{"source_index":0,"retained_fragment_indices":[],"authority":"canon"}]})
        ] do
      assert {:error, _} = Compaction.validate_discussion(discussion(raw), sources)
    end
  end

  test "旧 Scope 每个消息保持自己的版本，不能被最后一个 revision 覆写" do
    extra = scope("old", 5, "completed", 2, "另一份旧范围")
    author = text_message("old", 6, "user", "author", "补充约束", "completed", [%{ref: "turn-old-2"}])
    messages = history() |> List.insert_at(4, extra) |> List.insert_at(5, author)
    [first, last] = references()

    refs = [
      first,
      %{
        run_id: "old",
        run_sequence: 5,
        role: "scope_update",
        source_refs: [%{ref: "scope:old", version: 2}],
        versions: %{"scope_revision" => 2}
      },
      last
    ]

    checkpoint = checkpoint(refs)
    assert :ok = Compaction.validate(messages ++ [checkpoint])

    assert Enum.map(checkpoint.blocks |> hd() |> get_in([:covers, :message_refs]), & &1.versions) ==
             [%{"scope_revision" => 1}, %{"scope_revision" => 2}, %{}]
  end

  test "真实坐标注解保留跨 run 原序号，当前新增尾部递增；持久层可移除派生字段" do
    [base | rest] = history()
    current = Enum.filter(rest, &(&1.canonical_ref.run_id == "current"))
    foreign = Enum.reject(rest, &(&1.canonical_ref.run_id == "current"))
    tail = RequestIR.message(:application_notice, :application, [RequestIR.text_block("新增")])
    annotated = MessageCoverage.annotate([base] ++ foreign ++ current ++ [tail], run())
    assert List.last(annotated).canonical_ref.run_sequence == 5

    assert Enum.filter(annotated, &(&1.canonical_ref.run_id == "old")) ==
             Enum.filter(foreign, &(&1.canonical_ref.run_id == "old"))

    assert Map.has_key?(List.last(annotated), :canonical_ref)
    refute Map.has_key?(MessageCoverage.strip(List.last(annotated)), :canonical_ref)
  end

  test "当前回合完整工具交换无条件保护，完成状态或后来作者不能追溯授权 checkpoint" do
    for status <- ["running", "completed"] do
      prefix =
        [turn_author(1, "turn-1", status)] ++ tool_messages("current", 2, ["call-1"], status)

      checkpoint = turn_checkpoint(["call-1"], [], 4)

      assert {:error, :checkpoint_current_turn_protected} =
               Compaction.validate(prefix ++ [checkpoint])

      assert {:error, :checkpoint_current_turn_protected} =
               Compaction.validate(prefix ++ [checkpoint, turn_author(5, "turn-2", status)])
    end
  end

  test "真实下一作者回合只释放较早交换；已合法的 checkpoint 不受后来作者改变" do
    prefix =
      [turn_author(1, "turn-1")] ++
        tool_messages("current", 2, ["call-1"]) ++
        [turn_author(4, "turn-2")] ++ tool_messages("current", 5, ["call-2"])

    checkpoint = turn_checkpoint(["call-1"], [], 7)
    assert :ok = Compaction.validate(prefix ++ [checkpoint])
    assert :ok = Compaction.validate(prefix ++ [checkpoint, turn_author(8, "turn-3")])

    assert Enum.map(RequestIR.visible_observations(ir(prefix)), & &1.call_id) ==
             ["call-1", "call-2"]

    assert Enum.map(RequestIR.visible_observations(ir(prefix ++ [checkpoint])), & &1.call_id) ==
             ["call-2"]

    assert {:error, :checkpoint_current_turn_protected} =
             Compaction.validate(prefix ++ [turn_checkpoint(["call-2"], [], 7)])
  end

  test "合法压缩只覆盖撤销 Scope，不让仍可见的原生观察或计划 Base 恢复资格" do
    native = %{ref: "memory:native", version: 3}
    planned = %{ref: "memory:planned", version: 4}

    original =
      RequestIR.observation_block("call-old-read", %{
        status: "ok",
        source_refs: [native],
        content: %{observation_ref: "observation:native", summary: "原始读到的旧事实"}
      })

    calls =
      RequestIR.message(
        :assistant,
        :model,
        [
          RequestIR.tool_call_block("memory_recall", %{}, "call-old-read")
        ],
        %{canonical_ref: coordinate("current", 2, "running")}
      )

    result =
      RequestIR.message(:tool, :tool_result, [original], %{
        canonical_ref: coordinate("current", 3, "running")
      })

    plan_read =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            work_id: "work",
            operation: %{role: "planned_exploration"},
            facts: %{
              exploration_result: %{
                status: "ok",
                source_refs: [planned],
                content: %{observation_ref: "observation:planned", summary: "计划读取的旧事实"}
              }
            }
          })
        ],
        %{
          source_refs: [planned],
          base_refs: [planned],
          versions: %{"scope_revision" => 1},
          canonical_ref: coordinate("current", 4, "running")
        }
      )

    revoke =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            work_id: "work",
            coverage: %{
              "observation:native" => %{status: "stale"},
              "observation:planned" => %{status: "unavailable"},
              "observation:not-supplied" => %{status: "stale"}
            }
          })
        ],
        %{
          versions: %{
            "scope_revision" => 2,
            "change_reason" => "observation_qualification_changed"
          },
          canonical_ref: coordinate("current", 5, "running")
        }
      )

    replacement = scope("current", 7, "running", 3, "新创作范围")

    prefix = [
      turn_author(1, "turn-1"),
      calls,
      result,
      plan_read,
      revoke,
      turn_author(6, "turn-2"),
      replacement
    ]

    selector = %{
      run_id: "current",
      run_sequence: 5,
      role: "scope_update",
      source_refs: [],
      versions: revoke.versions
    }

    compacted = prefix ++ [turn_checkpoint([], [selector], 8)]

    make_ir = fn messages ->
      %{ir(messages) | refs: %{base_refs: [planned], observation_refs: [native], used_refs: []}}
    end

    before = make_ir.(Enum.take(prefix, 4))
    assert RequestIR.usable_base_refs(before) == [planned]
    assert RequestIR.usable_observation_refs(before) == [native]
    assert :ok = RequestIR.validate(make_ir.(prefix))
    assert :ok = RequestIR.validate(make_ir.(compacted))
    assert :ok = Compaction.validate(compacted)
    refute revoke in Compaction.project(compacted)

    for messages <- [prefix, compacted] do
      request = make_ir.(messages)

      assert Enum.map(RequestIR.visible_observations(request), & &1.status) == [
               "stale",
               "unavailable"
             ]

      assert RequestIR.usable_observations(request) == []
      assert RequestIR.usable_base_refs(request) == []
      assert RequestIR.usable_observation_refs(request) == []
      assert {:error, _} = RequestIR.validate_used_refs(request, ["memory:native"])
      assert {:error, _} = RequestIR.validate_used_refs(request, ["memory:planned"])
      assert Enum.at(request.messages, 2).blocks == [original]

      assert {:ok, selected} = RequestIR.select_supply(request)

      assert Enum.map(RequestIR.visible_observations(selected), & &1.status) == [
               "stale",
               "unavailable"
             ]

      assert RequestIR.usable_observations(selected) == []
      assert RequestIR.usable_base_refs(selected) == []
      assert RequestIR.usable_observation_refs(selected) == []
      assert {:error, _} = RequestIR.validate_used_refs(selected, ["memory:native"])
      assert {:error, _} = RequestIR.validate_used_refs(selected, ["memory:planned"])
      assert {:error, :selected_request_not_history} = RequestIR.validate(selected)
      if messages == compacted, do: refute(revoke in selected.messages)
    end

    for target <- @targets do
      assert {:ok, body} = Projection.project(make_ir.(compacted), target)
      wire = Jason.encode!(body)
      refute wire =~ "原始读到的旧事实"
      assert wire =~ "historical_reference"
      assert wire =~ "计划读取的旧事实"
      assert wire =~ "observation:native"
      assert wire =~ "stale"
      assert wire =~ "observation:planned"
      assert wire =~ "unavailable"
      assert wire =~ "当前材料资格"
      refute wire =~ "observation:not-supplied"
    end

    # Even an accidental positive update of the same observation cannot grant it.
    positive =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            work_id: "work",
            coverage: %{
              "observation:native" => %{status: "complete"},
              "observation:planned" => %{status: "complete"}
            }
          })
        ],
        %{versions: %{"scope_revision" => 4}, canonical_ref: coordinate("current", 9, "running")}
      )

    assert RequestIR.usable_observations(make_ir.(compacted ++ [positive])) == []

    fresh =
      RequestIR.observation_block("call-fresh", %{
        status: "ok",
        source_refs: [native],
        content: %{observation_ref: "observation:fresh", summary: "实际新读"}
      })

    fresh_messages = [
      RequestIR.message(
        :assistant,
        :model,
        [RequestIR.tool_call_block("memory_recall", %{}, "call-fresh")],
        %{canonical_ref: coordinate("current", 10, "running")}
      ),
      RequestIR.message(:tool, :tool_result, [fresh], %{
        canonical_ref: coordinate("current", 11, "running")
      })
    ]

    fresh_ir = make_ir.(compacted ++ [positive] ++ fresh_messages)
    assert :ok = RequestIR.validate(fresh_ir)

    assert [%{content: %{"observation_ref" => "observation:fresh"}}] =
             RequestIR.usable_observations(fresh_ir)

    assert RequestIR.usable_observation_refs(fresh_ir) == [native]

    # G7: appending ordinary feedback/reads must not move the qualification
    # material already emitted at a completed checkpoint or scope.
    for target <- @targets do
      {:ok, before} = Projection.project(make_ir.(compacted), target)
      {:ok, after_positive} = Projection.project(make_ir.(compacted ++ [positive]), target)
      {:ok, after_fresh} = Projection.project(fresh_ir, target)
      key = if target == "responses_api", do: :input, else: :messages
      initial = Map.fetch!(before, key)
      intermediate = Map.fetch!(after_positive, key)
      final = Map.fetch!(after_fresh, key)
      assert Enum.take(intermediate, length(initial)) == initial
      assert Enum.take(final, length(intermediate)) == intermediate
    end
  end

  test "已提交的运行状态变化不会替换主动范围或被后续范围覆盖" do
    base = scope("current", 2, "running", 1, "当前真实作品范围")

    waiting =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            work_id: "work",
            run_transition: %{
              run_id: "current",
              source_turn_ref: "turn-current",
              goal_version: 1,
              status: "awaiting_author",
              reason: %{code: "author_decision_required"}
            }
          })
        ],
        %{
          versions: %{"change_reason" => "run_transition_committed"},
          source_refs: [%{ref: "run:current"}],
          canonical_ref: coordinate("current", 4, "running")
        }
      )

    messages = [
      text_message("current", 1, "application_base", "application", "稳定应用来源", "running"),
      base,
      text_message("current", 3, "user", "author", "准备开篇", "running", [%{ref: "turn-current"}]),
      waiting
    ]

    source = %{ir(messages) | context_scope: :session}
    assert {:ok, selected} = RequestIR.select_supply(source)
    assert RequestIR.Scope.active_supply(selected) == base
    assert waiting in selected.messages
    refute MessageCoverage.eligible?(%{message: base, index: 1}, messages, "current")

    next_base = scope("current", 5, "running", 2, "新作品范围")
    later = messages ++ [next_base]
    refute MessageCoverage.eligible?(%{message: waiting, index: 3}, later, "current")

    for target <- @targets do
      assert {:ok, body} = Projection.project(%{source | messages: later}, target)
      wire = Jason.encode!(body)
      assert wire =~ "author_decision_required"
      assert wire =~ "run_transition"
      assert wire =~ "模型回复结束不等于作者目标达成"
      assert wire =~ "新作品范围"
    end
  end

  test "压缩最新主动供给后不回落到仍可见的较早 Base" do
    old_ref = %{ref: "scope:old-active", version: 1}
    latest_ref = %{ref: "scope:new-active", version: 2}
    old = %{scope("current", 2, "running", 1, "较早主动范围") | base_refs: [old_ref]}
    latest = %{scope("current", 3, "running", 2, "实际最近供给") | base_refs: [latest_ref]}

    qualifier =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            work_id: "work",
            coverage: %{"observation:other" => %{status: "stale"}}
          })
        ],
        %{
          versions: %{
            "scope_revision" => 3,
            "change_reason" => "observation_qualification_changed"
          },
          canonical_ref: coordinate("current", 5, "running")
        }
      )

    prefix = [turn_author(1, "turn-1"), old, latest, turn_author(4, "turn-2"), qualifier]

    selector = %{
      run_id: "current",
      run_sequence: 3,
      role: "scope_update",
      source_refs: latest.source_refs,
      versions: latest.versions
    }

    make_ir = fn messages ->
      %{
        ir(messages)
        | refs: %{base_refs: [old_ref, latest_ref], observation_refs: [], used_refs: []}
      }
    end

    assert RequestIR.usable_base_refs(make_ir.(prefix)) == [latest_ref]
    compacted = prefix ++ [turn_checkpoint([], [selector], 6)]
    assert :ok = RequestIR.validate(make_ir.(compacted))
    assert old in Compaction.project(compacted)
    refute latest in Compaction.project(compacted)
    assert RequestIR.usable_base_refs(make_ir.(compacted)) == []
    assert {:error, _} = RequestIR.validate_used_refs(make_ir.(compacted), ["scope:old-active"])

    for target <- @targets do
      assert {:ok, body} = Projection.project(make_ir.(compacted), target)
      wire = Jason.encode!(body)
      assert wire =~ "active_base_omitted_run_ids"
      assert wire =~ "旧 Base 不得恢复资格"
      refute wire =~ "实际最近供给"
    end
  end

  test "初始 Scope 属于首个作者回合；没有完整项或只有待完成调用也不能覆盖" do
    refs = [
      %{
        run_id: "current",
        run_sequence: 1,
        role: "scope_update",
        source_refs: [%{ref: "scope:current", version: 1}],
        versions: %{"scope_revision" => 1}
      }
    ]

    prefix = [
      scope("current", 1, "running", 1, "首次范围"),
      turn_author(2, "turn-1"),
      scope("current", 3, "running", 2, "本回合更新范围")
    ]

    pending = hd(tool_messages("current", 4, ["pending-call"]))

    for tail <- [[], [pending]] do
      assert {:error, :checkpoint_current_turn_protected} =
               Compaction.validate(prefix ++ tail ++ [turn_checkpoint([], refs, 6)])
    end

    assert :ok =
             Compaction.validate(
               prefix ++ [turn_author(4, "turn-2"), turn_checkpoint([], refs, 5)]
             )
  end

  test "当前作者和被覆盖来源的真实作者归属缺失或损坏时失败关闭" do
    prefix =
      [turn_author(1, "turn-1")] ++
        tool_messages("current", 2, ["call-1"]) ++
        [turn_author(4, "turn-2")]

    for index <- [0, 3], refs <- [[], ["turn-bad"], [%{ref: ""}]] do
      broken = List.update_at(prefix, index, &Map.put(&1, :source_refs, refs))

      assert {:error, :checkpoint_turn_range_unavailable} =
               Compaction.validate(broken ++ [turn_checkpoint(["call-1"], [], 5)])
    end

    assert {:error, :checkpoint_turn_range_unavailable} =
             Compaction.validate(tl(prefix) ++ [turn_checkpoint(["call-1"], [], 5)])
  end

  test "交错 run 按各自真实作者归属；只允许已结束外 run 的旧交换" do
    for {status, expected} <- [
          {"completed", :ok},
          {"awaiting_author", {:error, :checkpoint_protected_exchange}}
        ] do
      old_author = text_message("old", 1, "user", "author", @author, status, [%{ref: "turn-old"}])

      messages =
        [old_author, turn_author(1, "turn-current")] ++
          tool_messages("old", 2, ["old-call"], status) ++ [turn_checkpoint(["old-call"], [], 2)]

      assert Compaction.validate(messages) == expected
    end
  end

  test "同一 assistant 的多工具交换不可部分覆盖；较早完整组可进入 IR" do
    prefix =
      [turn_author(1, "turn-1")] ++
        tool_messages("current", 2, ["call-1", "call-2"]) ++
        [turn_author(4, "turn-2")]

    assert {:error, :checkpoint_partial_message} =
             Compaction.validate(prefix ++ [turn_checkpoint(["call-1"], [], 5)])

    messages = prefix ++ [turn_checkpoint(["call-1", "call-2"], [], 5)]
    assert :ok = Compaction.validate(messages)
    assert :ok = RequestIR.validate(ir(messages))
  end

  test "纯 turn_range checkpoint 在 IR 结构入口被拒绝，不能删除较早真实交换" do
    prefix =
      [turn_author(1, "turn-1")] ++
        tool_messages("current", 2, ["call-1"]) ++
        [turn_author(4, "turn-2")]

    block = RequestIR.checkpoint_block(%{turn_range: "turn-1"}, [], %{}, [], "旧版摘要")

    checkpoint =
      RequestIR.message(:checkpoint, :application, [block], %{
        canonical_ref: coordinate("current", 5, "running")
      })

    assert {:error, :invalid_checkpoint_block} = RequestIR.validate(ir(prefix ++ [checkpoint]))
  end

  defp unit_fixture(source) do
    %{
      author: %{
        source: %{run_id: source.source.run_id, run_sequence: 2},
        ref: "turn-fixture",
        text: source.author_text
      },
      messages: [
        %{
          source: source.source,
          source_index: source.source_index,
          role: "assistant",
          provenance: "model",
          blocks: [RequestIR.text_block(source.text)],
          source_refs: [],
          versions: %{}
        }
      ]
    }
  end

  defp run do
    %{
      run_id: "current",
      workspace_id: "ws",
      work_id: "work",
      session_id: "session",
      parent_turn_ref: "turn-current"
    }
  end

  defp ir(messages) do
    RequestIR.new(%{
      run: run(),
      system: RequestIR.system_envelope(instructions: "基于真实历史继续作者目标。", run_role: "creation_run"),
      messages: messages,
      tools: [],
      refs: %{base_refs: [], observation_refs: [], used_refs: []}
    })
  end

  defp history do
    [
      text_message("current", 1, "application_base", "application", "稳定应用来源", "running"),
      scope("old", 2, "completed", 1, "旧范围完整正文"),
      text_message("old", 3, "user", "author", @author, "completed", [%{ref: "turn-old"}]),
      text_message("old", 4, "assistant", "model", @old_text, "completed"),
      scope("active", 2, "awaiting_author", 1, "另一个活动任务范围"),
      text_message("active", 3, "user", "author", "请先问我视角。", "awaiting_author", [
        %{ref: "turn-active"}
      ]),
      text_message("active", 4, "assistant", "model", "我还在等作者回答，不能用整理关闭这个问题。", "awaiting_author"),
      scope("current", 2, "running", 1, "当前范围事实"),
      text_message("current", 3, "user", "author", "我选第三人称，现在继续未完成的比较。", "running", [
        %{ref: "turn-current"}
      ]),
      text_message("current", 4, "assistant", "model", "当前回复保持原文。", "running")
    ]
  end

  defp text_message(id, sequence, role, provenance, text, status, refs \\ []) do
    RequestIR.message(role, provenance, [RequestIR.text_block(text)], %{
      source_refs: refs,
      canonical_ref: coordinate(id, sequence, status)
    })
  end

  defp scope(id, sequence, status, version, label) do
    RequestIR.message(
      :scope_update,
      :application,
      [RequestIR.scope_block(%{work_id: "work", facts: %{label: label}})],
      %{
        source_refs: [%{ref: "scope:" <> id, version: version}],
        versions: %{"scope_revision" => version},
        canonical_ref: coordinate(id, sequence, status)
      }
    )
  end

  defp coordinate(id, sequence, status) do
    %{
      run_id: id,
      run_sequence: sequence,
      work_id: "work",
      workspace_id: "ws",
      session_id: "session",
      parent_turn_ref: "turn-" <> id,
      run_status: status
    }
  end

  defp references do
    [
      %{
        run_id: "old",
        run_sequence: 2,
        role: "scope_update",
        source_refs: [%{ref: "scope:old", version: 1}],
        versions: %{"scope_revision" => 1}
      },
      %{run_id: "old", run_sequence: 4, role: "assistant", source_refs: [], versions: %{}}
    ]
  end

  defp covers(refs \\ references()),
    do: %{call_ids: [], message_refs: refs, turn_range: "turn-old"}

  defp checkpoint(refs \\ references()) do
    # 字面来源表由预注册 Canonical fixture 指定，不调用被测 evidence/selector。
    source_refs =
      Enum.flat_map(refs, fn ref ->
        ref.source_refs ++
          [%{ref: "session_message:#{ref.run_id}:#{ref.run_sequence}", version: 1}]
      end)

    block =
      RequestIR.checkpoint_block(
        covers(refs),
        source_refs,
        %{},
        ["旧 Scope 与讨论正文可从原文回查，义务不因摘要解除。"],
        "整理了旧资料。",
        discussion()
      )

    RequestIR.message(:checkpoint, :application, [block], %{
      canonical_ref: coordinate("current", 5, "running")
    })
  end

  defp discussion(raw \\ nil) do
    raw =
      raw ||
        Jason.encode!(%{
          version: "authoring-discussion-summary/v3",
          summary: "讨论两种方案；比较尚未履行。",
          entries: [%{source_index: 0, retained_fragment_indices: [1]}]
        })

    %{
      response_text: raw,
      response_sha256: :crypto.hash(:sha256, raw) |> Base.encode16(case: :lower),
      provider_call_ref: "pcall-summary",
      provider_run_ref: "prun-summary"
    }
  end

  defp turn_author(sequence, turn, status \\ "running"),
    do: text_message("current", sequence, "user", "author", "继续作者目标。", status, [%{ref: turn}])

  defp tool_messages(id, sequence, ids, status \\ "running") do
    calls = Enum.map(ids, &RequestIR.tool_call_block("read_character", %{}, &1))
    results = Enum.map(ids, &RequestIR.observation_block(&1, %{status: "ok", content: %{}}))

    [
      RequestIR.message(:assistant, :model, calls, %{
        canonical_ref: coordinate(id, sequence, status)
      }),
      RequestIR.message(:tool, :tool_result, results, %{
        canonical_ref: coordinate(id, sequence + 1, status)
      })
    ]
  end

  defp turn_checkpoint(ids, refs, sequence) do
    evidence =
      Enum.flat_map(refs, fn ref ->
        ref.source_refs ++
          [%{ref: "session_message:#{ref.run_id}:#{ref.run_sequence}", version: 1}]
      end)

    block =
      RequestIR.checkpoint_block(
        %{call_ids: ids, message_refs: refs},
        evidence,
        %{},
        ["原文仍保留。"],
        "整理较早回合。"
      )

    RequestIR.message(:checkpoint, :application, [block], %{
      canonical_ref: coordinate("current", sequence, "running")
    })
  end

  defp wire_texts(body) do
    for message <- Map.get(body, :messages, Map.get(body, :input, [])),
        block <- List.wrap(Map.get(message, :content, [])),
        text = if(is_binary(block), do: block, else: Map.get(block, :text)),
        is_binary(text),
        do: text
  end
end
