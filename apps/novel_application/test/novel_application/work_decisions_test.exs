defmodule NovelApplication.WorkDecisionsTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub

  alias NovelApplication.{
    AdoptionService,
    AuthoringAgent,
    WorkArchiveService,
    WorkService,
    WorkSessionService
  }

  alias NovelPersistence.{Repo, WorkDecisionRepo}

  @clauses ["沈怀舟不是反派", "北坡埋着前妻是我们已经删掉的想法", "柳三娘的年龄也没定"]
  @text "先别都定下来。" <> Enum.join(@clauses, "，") <> "。"

  setup do
    owner = Sandbox.start_owner!(Repo, shared: true)

    on_exit(fn ->
      Stub.clear_handler()
      Sandbox.stop_owner(owner)
    end)

    {:ok, work} = WorkService.create(%{title: "灯下"})
    {:ok, _} = AuthoringAgent.subscribe(work.id)
    %{work: work.id}
  end

  defp play(work, text, calls, turn) do
    parent = self()

    Stub.set_handler(fn ir ->
      send(parent, {:request, ir})
      calls = if is_function(calls, 1), do: calls.(ir), else: calls

      if Enum.any?(
           ir.messages,
           &(&1.role == "tool" and Enum.any?(&1.blocks, fn b -> b.call_id == hd(calls).id end))
         ) do
        {:ok, %{content: "继续讨论。", tool_calls: []}}
      else
        {:ok, %{content: "", tool_calls: calls}}
      end
    end)

    {:ok, started} = AuthoringAgent.start_turn(%{work_id: work, text: text, turn_id: turn})

    assert_receive {:turn_result, %{"turn_id" => ^turn, "status" => status}}
                   when status != "running",
                   5000

    assert status == "completed"
    assert_receive {:request, _}
    assert_receive {:request, next}
    {started.session_id, next}
  end

  defp identify(turn, items) do
    source = %{"author_content_source_ref" => "author_input:" <> turn}

    {name, arguments} =
      cond do
        items != [] and Enum.all?(items, &Map.has_key?(&1, "later_ref")) ->
          selections = Enum.map(items, &Map.drop(&1, ~w(operation scope)))
          {"record_author_decisions", Map.put(source, "items", selections)}

        items != [] and Enum.all?(items, &(&1["operation"] == "record")) ->
          {"record_author_decisions", %{"items" => Enum.map(items, &Map.delete(&1, "operation"))}}

        items != [] and Enum.all?(items, &Map.has_key?(&1, "target_ref")) ->
          {"revise_author_decisions", %{"items" => items}}

        items != [] and Enum.all?(items, &Map.has_key?(&1, "target_refs")) ->
          {"withdraw_author_decisions", %{"items" => items}}

        items != [] and Enum.all?(items, &(&1["operation"] == "defer")) ->
          {"defer_author_choice", %{"items" => Enum.map(items, &Map.delete(&1, "operation"))}}

        items != [] and Enum.all?(items, &Map.has_key?(&1, "timing")) ->
          {"revise_deferred_timing", %{"items" => items}}

        items != [] and Enum.all?(items, &Map.has_key?(&1, "later_refs")) ->
          {"withdraw_deferred_choice", %{"items" => items}}

        items == [] ->
          {"record_author_decisions", %{"items" => []}}

        true ->
          raise ArgumentError, "未知的取舍调用形状：#{inspect(items)}"
      end

    %{
      name: name,
      id: "identify-" <> turn,
      arguments: arguments
    }
  end

  defp choice(statement),
    do: %{
      "operation" => "record",
      "statement" => %{"quote" => statement},
      "scope" => %{"kind" => "work"}
    }

  defp submit_answer(run, question, text, key, scope) do
    ref = question["question_ref"]

    AuthoringAgent.answer_question(
      run.run_id,
      %{
        turn_id: key,
        text: text,
        question_ref: ref,
        target_ref: ref,
        action_id: "reply:" <> ref,
        source_turn_ref: question["source_turn_ref"],
        expected_goal_version: question["goal_version"]
      },
      scope
    )
  end

  test "同书新会话主动提供未绑定人物的当前全书取舍，同名异书不串用", %{work: work} do
    alias NovelCommon.RequestIR

    statement = "想写得温暖克制，不要让悬疑盖过人与人的关系。"

    establish = fn ir ->
      spec = Enum.find(ir.tools, &(&1.name == "record_author_decisions"))
      assert spec
      refute Map.has_key?(spec.input_schema["properties"], "author_content_source_ref")
      refute Jason.encode!(spec.input_schema) =~ "byte_range"
      assert spec.description =~ "尚未建章就沿本次委托处理，不能改选全书。"
      assert spec.description =~ "不把创作方向说成已经写进书里的事实。"

      [
        %{
          name: spec.name,
          id: "establish",
          arguments: %{"items" => [Map.delete(choice(statement), "operation")]}
        }
      ]
    end

    {session, same_turn} =
      play(work, statement, establish, "direction-setup")

    text = RequestIR.Scope.current_work_direction(same_turn.messages)["text"]
    assert text =~ "本书 · 现行记录　见发言1（完整原文）"
    refute text =~ statement

    assert [%{statement: ^statement, version: version}] =
             WorkDecisionRepo.direction_decisions(work, nil)

    pending = "妹妹是否离岛，暂时不决定。"

    {_, same_turn_later} =
      play(
        work,
        pending,
        [identify("direction-later", [Map.put(choice(pending), "operation", "defer")])],
        "direction-later"
      )

    text = RequestIR.Scope.current_work_direction(same_turn_later.messages)["text"]
    assert text =~ "本书 · 未定事项　见发言2（完整原文）"
    refute text =~ pending

    assert [%{statement: ^pending}] = WorkDecisionRepo.direction_later(work, nil)

    {:ok, fresh} = WorkSessionService.create(work)
    assert fresh.id != session
    parent = self()

    Stub.set_handler(fn ir ->
      send(parent, {:g1_first_request, ir})
      {:ok, %{content: "接着展开故事。", tool_calls: []}}
    end)

    {:ok, _} = AuthoringAgent.start_turn(%{work_id: work, text: "接着写", turn_id: "direction-next"})
    assert_receive {:g1_first_request, request}, 5000
    assert_receive {:turn_result, %{"turn_id" => "direction-next", "status" => "completed"}}, 5000

    direction = RequestIR.Scope.current_work_direction(request.messages)

    assert [%{"material_version" => ^version, "data" => %{"statement" => ^statement}}] =
             direction["decisions"]

    assert {:ok, wire} = RequestIR.Projection.project(request, "chat_completions")
    assert Jason.encode!(wire) =~ "本书 · 现行记录　#{statement}"
    assert Jason.encode!(wire) =~ "【明确暂缓 · 答案未定】"
    assert Jason.encode!(wire) =~ pending
    assert [%{"data" => %{"statement" => ^pending}}] = direction["later"]

    choices = NovelApplication.CreativeMaterialBasis.choices(request)
    refute Enum.any?(choices, fn {_, choice} -> choice.label =~ pending end)

    assert [{key, _}] =
             Enum.filter(choices, fn {_, choice} ->
               choice.label =~ statement and Map.has_key?(choice.selection, "scope_ref")
             end)

    assert {:ok, [basis]} = NovelApplication.CreativeMaterialBasis.bind_used(work, request, [key])
    assert basis["version"] == version
    assert basis["observation_refs"] == []
    assert basis["source_session_id"] == fresh.id
    assert :ok = NovelPersistence.CreativeMaterialRepo.verify(work, [basis])
    rows = NovelPersistence.AuthoringSessionLog.fetch_scope_records(work, [basis])

    assert [%{available: true, facts: [%{"data" => %{"statement" => ^statement}}]}] =
             NovelApplication.CreativeMaterialBasis.evidence([basis], rows)

    {_, next} =
      play(
        work,
        "我之前定了什么？",
        [
          %{
            id: "lookup-direction",
            name: "read_author_decisions",
            arguments: %{"view" => "decisions"}
          }
        ],
        "direction-read"
      )

    supplied = RequestIR.Scope.current_work_direction(next.messages)
    assert [%{"material_version" => ^version}] = supplied["already_supplied"]
    refute supplied["text"] =~ statement
    assert supplied["text"] =~ "同版原文已由本次有效查阅提供"

    refute Enum.any?(NovelApplication.CreativeMaterialBasis.choices(next), fn {_, choice} ->
             Map.has_key?(choice.selection, "scope_ref") and choice.label =~ statement
           end)

    {_, after_later_read} =
      play(
        work,
        "还有什么没定？",
        [%{id: "lookup-later", name: "read_author_decisions", arguments: %{"view" => "later"}}],
        "direction-later-read"
      )

    supplied_later = RequestIR.Scope.current_work_direction(after_later_read.messages)
    refute supplied_later["text"] =~ pending

    refute Enum.any?(NovelApplication.CreativeMaterialBasis.choices(after_later_read), fn {_,
                                                                                           choice} ->
             choice.label =~ pending
           end)

    {:ok, other} = WorkService.create(%{title: "灯下"})
    assert {:ok, context} = NovelApplication.WorkDirectionContext.authoring_context(other.id, nil)
    assert context["current_work_direction"]["decisions"] == []
    assert context["current_work_direction"]["later"] == []
    refute context["current_work_direction"]["text"] =~ pending
    refute context["current_work_direction"]["text"] =~ statement
  end

  test "只对本次实际原话的精确区间去重，相同字样和换会话不是同一来源", %{work: work} do
    alias NovelCommon.RequestIR
    statement = "别揭底牌。"
    prefix = "先记住，" <> statement <> "再说一次，"
    text = prefix <> statement
    item = put_in(choice(statement), ["statement", "occurrence"], 2)

    {_, current} = play(work, text, [identify("span", [item])], "span")
    scope = RequestIR.Scope.current_work_direction(current.messages)
    start = String.length(prefix) + 1
    assert scope["text"] =~ "见发言1（第#{start}至#{start + String.length(statement) - 1}个字符）"
    refute scope["text"] =~ statement

    # 换会话后即使文字和会话内的提交号都相同，原取舍也不能指向本次发言。
    {:ok, _} = WorkSessionService.create(work)
    parent = self()

    Stub.set_handler(fn ir ->
      send(parent, {:span_request, ir})
      {:ok, %{content: "明白。", tool_calls: []}}
    end)

    {:ok, _} = AuthoringAgent.start_turn(%{work_id: work, text: text, turn_id: "span"})
    assert_receive {:span_request, fresh}, 5000
    assert_receive {:turn_result, %{"turn_id" => "span", "status" => "completed"}}, 5000
    fresh_scope = RequestIR.Scope.current_work_direction(fresh.messages)
    assert fresh_scope["text"] =~ "本书 · 现行记录　" <> statement
    refute fresh_scope["text"] =~ "见发言"
  end

  test "选定底稿后仍核实独立分歧，按一种结果试读不会替作者定稿", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.DataCase

    topic = "音乐会最后安不安可，先不定。"
    item = Map.put(choice(topic), "operation", "defer")
    play(work, topic, [identify("music", [item])], "music")
    [%{ref: ref} = pending] = WorkDecisionRepo.deferred(work)

    {row, action} =
      DataCase.propose_fixture(work, DataCase.initial_prose_fixture(work, "谢幕", "她向观众鞠躬。"))

    review = %{
      "candidate_ref" => "artifact:" <> action["target_ref"],
      "source_turn_ref" => row.turn_id,
      "read_only" => true
    }

    {:ok, session} = WorkSessionService.create(work)
    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "encore" in ids ->
          send(parent, {:after_choice, ir})
          {:ok, %{content: "她回到台上，又唱了一首。", tool_calls: []}}

        "music-question" in ids ->
          send(parent, {:during_review, ir})

          ask = %{
            name: "ask_author",
            id: "encore",
            arguments: %{
              "later_ref" => ref,
              "after_answer" => "continue",
              "question" => "她还要返场吗？"
            }
          }

          {:ok, %{content: "", tool_calls: [ask]}}

        true ->
          read = %{
            name: "read_author_decisions",
            id: "music-question",
            arguments: %{"view" => "later"}
          }

          {:ok, %{content: "", tool_calls: [read]}}
      end
    end)

    {:ok, run} =
      AuthoringAgent.start_turn(%{
        work_id: work,
        session_id: session.id,
        text: "试写谢幕到散场，她到底有没有返场？",
        material: review
      })

    assert_receive {:during_review, ir}, 3000
    assert RequestIR.Tools.tool_choice(ir) == "auto"

    assert_receive {:turn_result,
                    %{
                      "author_question" =>
                        %{"later_ref" => ^ref, "answer_scope" => "current_goal"} = question
                    }},
                   3000

    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert {:ok, _} = submit_answer(run, question, "假设她返场。", "try-again", {work, session.id})
    assert_receive {:after_choice, continued}, 3000
    assert RequestIR.Tools.tool_choice(continued) == "auto"

    refute Enum.any?(
             continued.tools,
             &(&1.name in ["propose_prose", "defer_author_choice"])
           )

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    assert WorkDecisionRepo.deferred(work) == [pending]
    assert WorkDecisionRepo.all(work) == []
  end

  test "查到稍后事项后仍能正常答复和使用普通创作工具，暂缓项不授予正式材料资格", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelApplication.CreativeMaterialBasis
    topic = "当票交不交，稍后决定。"
    play(work, topic, [identify("hold", [Map.put(choice(topic), "operation", "defer")])], "hold")
    [pending] = WorkDecisionRepo.deferred(work)
    {:ok, session} = WorkSessionService.create(work)
    parent = self()

    Stub.set_handler(fn ir ->
      if "lookup" in RequestIR.call_ids(ir.messages) do
        send(parent, {:read, ir})
        {:ok, %{content: "掌柜伸出了手。", tool_calls: []}}
      else
        send(parent, {:initial, ir})

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "lookup", name: "read_author_decisions", arguments: %{"view" => "later"}}
           ]
         }}
      end
    end)

    {:ok, _} =
      AuthoringAgent.start_turn(%{work_id: work, session_id: session.id, text: "只写掌柜伸手的瞬间。"})

    assert_receive {:initial, before}, 3000
    assert_receive {:read, after_read}, 3000

    assert_receive {:turn_result,
                    %{"status" => "completed", "assistant_message" => %{"text" => "掌柜伸出了手。"}}},
                   3000

    assert RequestIR.Tools.tool_choice(after_read) == "auto"

    # 有未读的暂缓事项时不发提问工具。读到实际未决项后才列可选来源。
    refute Enum.any?(before.tools, &(&1.name == "ask_author"))

    assert Enum.sort(Enum.map(after_read.tools, & &1.name)) ==
             Enum.sort(["ask_author" | Enum.map(before.tools, & &1.name)])

    prose = Enum.find(after_read.tools, &(&1.name == "propose_prose"))
    assert prose.input_schema["properties"]["mode"]["enum"] == ["create"]
    # A later-decision read does not supply a formal chapter revision or literary basis.

    assert Enum.any?(after_read.tools, &(&1.name == "defer_author_choice"))

    ask = Enum.find(after_read.tools, &(&1.name == "ask_author"))
    assert ask.input_schema["properties"]["later_ref"]["enum"] == ["new", pending.ref]
    refute Map.has_key?(ask.input_schema["properties"], "question_refs")

    assert {:error, _} =
             CreativeMaterialBasis.bind(work, after_read, [
               %{"observation_ref" => "observation:lookup", "source_ref" => pending.ref}
             ])

    assert WorkDecisionRepo.deferred(work) == [pending]
  end

  defp grouped_questions(work, preview \\ false) do
    alias NovelCommon.RequestIR
    one = "柳三娘是否同行，之后再定。"
    two = "当票交不交掌柜，之后再定。"
    holds = Enum.map([one, two], &Map.put(choice(&1), "operation", "defer"))
    play(work, one <> two, [identify("hold", holds)], "hold")
    prior = Map.new(WorkDecisionRepo.deferred(work), &{&1.statement, &1})
    {a, b} = {prior[one], prior[two]}
    {:ok, session} = WorkSessionService.create(work)
    parent = self()

    ask = fn id, ref, question, label ->
      %{
        id: id,
        name: "ask_author",
        arguments: %{
          "mode" => "register",
          "independent" => true,
          "later_ref" => ref,
          "question" => question,
          "replies" => [%{"answer" => label}]
        }
      }
    end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "wait" in ids ->
            send(parent, {:continued, ir})
            []

          "ticket" in ids ->
            [first, _] =
              Enum.find(ir.tools, &(&1.name == "ask_author")).input_schema["properties"][
                "question_refs"
              ]["items"]["enum"]

            [
              %{
                name: "ask_author",
                id: "wait",
                arguments: %{
                  "mode" => "wait",
                  "after_answer" => "continue",
                  "question_refs" => [first]
                }
              }
            ]

          "lookup" in ids and preview ->
            [
              ask.("boat", a.ref, "她上船吗？", "不同行。"),
              ask.("ticket", b.ref, "交给掌柜吗？", "交给掌柜。")
            ]

          "boat" in ids ->
            [ask.("ticket", b.ref, "交给掌柜吗？", "交给掌柜。")]

          "lookup" in ids ->
            [ask.("boat", a.ref, "她上船吗？", "不同行。")]

          true ->
            [%{id: "lookup", name: "read_author_decisions", arguments: %{"view" => "later"}}]
        end

      {:ok, %{content: if(calls == [], do: "他独自上船，过河后把当票交给掌柜。", else: ""), tool_calls: calls}}
    end)

    material =
      if preview do
        {row, action} =
          NovelPersistence.DataCase.propose_fixture(
            work,
            NovelPersistence.DataCase.initial_prose_fixture(work, "渡口", "船到了。")
          )

        %{
          "candidate_ref" => "artifact:" <> action["target_ref"],
          "source_turn_ref" => row.turn_id,
          "read_only" => true
        }
      end

    {:ok, run} =
      AuthoringAgent.start_turn(%{
        work_id: work,
        session_id: session.id,
        text: "写清同行和交票。",
        material: material
      })

    assert_receive {:turn_result, %{"author_question" => boat}}, 3000
    assert_receive {:turn_result, %{"author_question" => ticket}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert boat["later_ref"] == a.ref
    assert ticket["later_ref"] == b.ref
    {run, {work, session.id}, boat, ticket, a, b}
  end

  defp choose_answer(run, question, key, scope) do
    [option] = question["options"]
    ref = question["question_ref"]

    AuthoringAgent.answer_question(
      run.run_id,
      %{
        turn_id: key,
        text: option["label"],
        question_ref: ref,
        target_ref: ref,
        action_id: "choice:" <> ref <> ":1",
        candidate_ref: option["value"],
        source_turn_ref: question["source_turn_ref"],
        expected_goal_version: question["goal_version"]
      },
      scope
    )
  end

  test "关联的两项跳过和回答均只保存进度，收齐后同一请求拿到两条答案，原决定一起修订", %{work: work} do
    {run, scope, boat, ticket, a, b} = grouped_questions(work)
    {pid, _} = AuthoringAgent.runtime_owner(scope)
    [skip] = AuthoringAgent.runtime_snapshot(pid).state["available_actions"]
    assert {:ok, skipped} = AuthoringAgent.skip_question(run.run_id, skip, scope)
    assert skipped["open_question_refs"] == [ticket["question_ref"], boat["question_ref"]]
    assert {:ok, %{agent_run_state: saved}} = choose_answer(run, ticket, "passed", scope)
    assert saved["open_question_refs"] == [boat["question_ref"]]
    assert WorkDecisionRepo.all(work) == []
    assert length(WorkDecisionRepo.deferred(work)) == 2

    assert Enum.count(
             NovelApplication.SessionHistory.load_messages(work, run.session_id),
             &(&1.role == "user")
           ) == 1

    refute_received {:continued, _}
    assert {:ok, _} = choose_answer(run, boat, "done", scope)
    assert_receive {:continued, ir}, 3000

    assert for(%{role: "user", blocks: [%{text: t}]} <- ir.messages, do: t) == [
             "写清同行和交票。",
             "交给掌柜。",
             "不同行。"
           ]

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    assert WorkDecisionRepo.deferred(work) == []
    records = Map.new(WorkDecisionRepo.all(work), &{&1.ref, {&1.previous, &1.statement}})
    assert records == %{a.ref => {a.version, "不同行。"}, b.ref => {b.version, "交给掌柜。"}}
  end

  test "同组只试写不会修改两项，最后一次交给模型时仍没有交稿或登记权限", %{work: work} do
    {run, scope, boat, ticket, a, b} = grouped_questions(work, true)
    assert {:ok, _} = submit_answer(run, boat, "只试写他独自上船，交给掌柜。", "first", scope)
    refute_received {:continued, _}
    assert {:ok, _} = submit_answer(run, ticket, "按前一个答复试写。", "last", scope)
    assert_receive {:continued, ir}, 3000
    refute Enum.any?(ir.tools, &(&1.name in ~w(propose_prose defer_author_choice)))
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    assert WorkDecisionRepo.all(work) == []
    assert MapSet.new(WorkDecisionRepo.deferred(work)) == MapSet.new([a, b])
  end

  test "已有进度时另处改动使整组失效，最后一答不能提前写入其他项", %{work: work} do
    {run, scope, boat, ticket, a, b} = grouped_questions(work)
    assert {:ok, _} = choose_answer(run, boat, "first-answer", scope)

    assert {:ok, %{decisions: items}} =
             WorkArchiveService.decisions(work, run.session_id, %{"page" => 0, "later" => true})

    [action | _] = Enum.find(items, &(&1["decision_ref"] == b.ref))["available_actions"]

    assert {:ok, _} =
             AdoptionService.handle_action(
               work,
               run.session_id,
               Map.merge(action, %{"submission_id" => "archive", "text" => "掌柜收下当票。"})
             )

    assert {:ok, %{question_wait: %{changed: true}}} =
             WorkSessionService.show(work, run.session_id)

    assert {:error, :question_changed} = choose_answer(run, ticket, "late", scope)
    assert WorkDecisionRepo.deferred(work) == [a]
    assert [%{statement: "掌柜收下当票。"}] = WorkDecisionRepo.all(work)
    assert {:ok, _} = AuthoringAgent.cancel(run.run_id, scope)
  end

  test "自由答复的原话整组到达，把同行与交票分成两条旧决定，只取独立原句", %{work: work} do
    {run, scope, boat, ticket, a, b} = grouped_questions(work)
    x = "她留在码头"
    y = "票交给掌柜"
    raw = x <> "，" <> y <> "。别解释原因。"
    assert {:ok, _} = submit_answer(run, boat, raw, "first-choice", scope)
    refute_received {:continued, _}
    assert WorkDecisionRepo.all(work) == []
    assert length(WorkDecisionRepo.deferred(work)) == 2
    parent = self()

    bind = fn ref, quote ->
      %{
        "operation" => "adjust",
        "later_ref" => ref,
        "statement" => %{"quote" => quote},
        "scope" => %{"kind" => "work"}
      }
    end

    Stub.set_handler(fn ir ->
      if "identify-first-choice" in NovelCommon.RequestIR.call_ids(ir.messages) do
        send(parent, {:actual, ir})
        {:ok, %{content: "掌柜收起了票。", tool_calls: []}}
      else
        send(parent, {:batch, ir})

        {:ok,
         %{
           content: "",
           tool_calls: [identify("first-choice", [bind.(a.ref, x), bind.(b.ref, y)])]
         }}
      end
    end)

    assert {:ok, _} = submit_answer(run, ticket, "按上面说的写。", "second-choice", scope)
    assert_receive {:batch, ir}, 3000

    assert for(%{role: "user", blocks: [%{text: t}]} <- ir.messages, do: t) == [
             "写清同行和交票。",
             raw,
             "按上面说的写。"
           ]

    assert_receive {:actual, _}, 3000
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    assert WorkDecisionRepo.deferred(work) == []
    data = Map.new(WorkDecisionRepo.all(work), &{&1.ref, &1})

    for {old, value} <- [{a, x}, {b, y}] do
      item = Map.fetch!(data, old.ref)
      assert item.statement == value
      assert item.previous == old.version
      assert item.source["question"] == old.statement
      assert item.source["input_ref"] == "author_input:first-choice"

      assert binary_part(
               raw,
               item.source["start_byte"],
               item.source["end_byte"] - item.source["start_byte"]
             ) == value
    end
  end

  test "自由答复没有对应的取舍提交时保留原项，不能整段自动登记", %{work: work} do
    {run, scope, boat, ticket, a, b} = grouped_questions(work)
    assert {:ok, _} = submit_answer(run, boat, "她暂时留在岸上试试。", "trial", scope)
    assert {:ok, _} = submit_answer(run, ticket, "票还没决定。", "later", scope)
    assert_receive {:continued, _}, 3000
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    assert WorkDecisionRepo.all(work) == []
    assert MapSet.new(WorkDecisionRepo.deferred(work)) == MapSet.new([a, b])
  end

  test "暂存第一题时已有档案改口，旧按钮和跳过都不能推进失效的问题组", %{work: work} do
    {run, scope, boat, _ticket, a, b} = grouped_questions(work)
    {pid, _} = AuthoringAgent.runtime_owner(scope)
    [skip] = AuthoringAgent.runtime_snapshot(pid).state["available_actions"]

    assert {:ok, %{decisions: items}} =
             WorkArchiveService.decisions(work, run.session_id, %{"page" => 0, "later" => true})

    [action | _] = Enum.find(items, &(&1["decision_ref"] == a.ref))["available_actions"]

    assert {:ok, _} =
             AdoptionService.handle_action(
               work,
               run.session_id,
               Map.merge(action, %{"submission_id" => "elsewhere", "text" => "柳三娘同行。"})
             )

    assert {:error, :question_changed} = AuthoringAgent.skip_question(run.run_id, skip, scope)
    assert {:error, :question_changed} = choose_answer(run, boat, "stale", scope)
    assert WorkDecisionRepo.deferred(work) == [b]
    assert {:ok, _} = AuthoringAgent.cancel(run.run_id, scope)
  end

  test "同一批重提两项并允许查证，查证不能拿到暂存的自由答复", %{work: work} do
    alias NovelCommon.RequestIR
    {run, scope, boat, ticket, a, b} = grouped_questions(work, true)
    private_text = "我打算换个写法，她带着银杏叶独自渡河。"
    assert {:ok, _} = submit_answer(run, boat, private_text, "private-progress", scope)
    parent = self()

    Stub.set_handler(fn ir ->
      send(parent, {:evidence, ir})
      {:ok, %{content: "正文里还没写到。", tool_calls: []}}
    end)

    ref = ticket["question_ref"]

    assert {:ok, _} =
             AuthoringAgent.answer_question(
               run.run_id,
               %{
                 turn_id: "verify",
                 text: "查一下原文",
                 question_ref: ref,
                 target_ref: ref,
                 action_id: "inquire:" <> ref,
                 source_turn_ref: ticket["source_turn_ref"],
                 expected_goal_version: ticket["goal_version"]
               },
               scope
             )

    assert_receive {:evidence, ir}, 3000
    refute Jason.encode!(ir.messages) =~ private_text
    assert RequestIR.Tools.tool_choice(ir) == "auto"
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert {:ok, _} = AuthoringAgent.cancel(run.run_id, scope)
    assert MapSet.new(WorkDecisionRepo.deferred(work)) == MapSet.new([a, b])

    refute Enum.any?(
             NovelApplication.SessionHistory.load_messages(work, run.session_id),
             &(inspect(&1) =~ private_text)
           )
  end

  test "暂缓事项按真实版本核对，模型漏掉的、回答后另处已变的都不由原句冒领", %{work: work} do
    {run, scope, boat, ticket, a, b} = grouped_questions(work)
    assert {:ok, _} = submit_answer(run, boat, "柳三娘不去。", "no-boat", scope)
    parent = self()

    Stub.set_handler(fn ir ->
      if "identify-no-boat" in NovelCommon.RequestIR.call_ids(ir.messages) do
        {:ok, %{content: "先聊别的。", tool_calls: []}}
      else
        send(parent, {:reviewing, self()})

        receive do
          :reply ->
            item = %{
              "operation" => "adjust",
              "scope" => %{"kind" => "work"},
              "statement" => %{"quote" => "柳三娘不去。"},
              "later_ref" => a.ref
            }

            {:ok, %{content: "", tool_calls: [identify("no-boat", [item])]}}
        end
      end
    end)

    assert {:ok, _} = submit_answer(run, ticket, "暂时没决定。", "not-yet", scope)
    assert_receive {:reviewing, pid}, 3000

    assert {:ok, %{decisions: items}} =
             WorkArchiveService.decisions(work, run.session_id, %{"page" => 0, "later" => true})

    [action | _] = Enum.find(items, &(&1["decision_ref"] == a.ref))["available_actions"]

    assert {:ok, _} =
             AdoptionService.handle_action(
               work,
               run.session_id,
               Map.merge(action, %{"submission_id" => "other", "text" => "改为同行。"})
             )

    send(pid, :reply)
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    assert WorkDecisionRepo.deferred(work) == [b]
    assert [%{statement: "改为同行。"}] = WorkDecisionRepo.all(work)
  end

  defp person(statement, name) do
    Map.put(choice(statement), "subject", %{"new_person" => name})
  end

  defp person_rows(work, session, ref) do
    {:ok, %{decisions: rows}} =
      WorkArchiveService.decisions(work, session, %{"page" => 0, "target" => ref})

    rows
  end

  test "作者采纳了同一人物的职业改动，另一份只改职业的稿子随之完成。保留同名者、暂缓及另写小传的稿子", %{work: work} do
    alias NovelPersistence.{AdoptionRepository, WorkReviewQueue}
    alias NovelApplication.WorkReview
    import NovelPersistence.DataCase, only: [adopt_fixture: 3]

    for text <- ["留在渡口。", "去了府城。"] do
      assert {:ok, _} =
               adopt_fixture(
                 work,
                 %{
                   artifact_type: "character_seed",
                   payload: %{
                     "name" => "沈砚",
                     "summary" => text,
                     "mode" => "create",
                     "material_basis" => []
                   }
                 },
                 NovelApplication.AuthoringHooks.registration()
               )
    end

    [one, other] = WorkArchiveService.characters(work)

    {session, _} =
      play(
        work,
        "核对两个人的档案。",
        [%{name: "find_characters", arguments: %{"query" => "沈砚"}, id: "two"}],
        "people"
      )

    play(
      work,
      "查这两个人各自的小传。",
      [
        %{
          name: "read_character_profile",
          id: "one-profile",
          arguments: %{"character_ref" => "character:" <> one.id}
        },
        %{
          name: "read_character_profile",
          id: "other-profile",
          arguments: %{"character_ref" => "character:" <> other.id}
        }
      ],
      "two-profiles"
    )

    revise = fn who, attrs, id ->
      %{
        name: "propose_existing_character_profile",
        id: id,
        arguments: %{
          "character_ref" => "character:" <> who.id,
          "used_materials" => [],
          "changes" => Map.merge(%{"role" => "捕快"}, attrs),
          "request_confirmation" => false
        }
      }
    end

    draft = fn person, patch, id ->
      play(work, "再拟一种职业改法。", [revise.(person, patch, id)], id)

      entry =
        Enum.find(
          Enum.filter(
            AdoptionRepository.delivery_history(work).deliveries,
            & &1["pending"]
          ),
          &(&1["source_turn_ref"] == id)
        )

      assert entry
      entry
    end

    action = fn entry, type ->
      command = Enum.find(entry["eligible_effects"], &(&1["action_type"] == type))

      assert {:ok, _} =
               NovelPersistence.DataCase.delivery_decision_fixture(
                 work,
                 session,
                 command,
                 nil,
                 NovelApplication.AuthoringHooks.registration()
               ).()
    end

    exact = draft.(one, %{}, "exact")
    same_name = draft.(other, %{}, "other")
    mixed = draft.(one, %{"summary" => "他扔掉了旧信。"}, "mixed")
    saved = draft.(one, %{}, "saved")
    action.(saved, "accept")
    assert %{jobs: [%{target: target}]} = first = WorkReviewQueue.claim()
    assert target == "character:" <> one.id
    refute WorkReviewQueue.claim()
    assert {:ok, _} = WorkReview.run(first)
    inbox = AdoptionRepository.delivery_history(work)

    assert Enum.sort(
             Enum.map(
               Enum.filter(inbox.deliveries, & &1["pending"]),
               & &1["artifact_id"]
             )
           ) ==
             Enum.sort(Enum.map([mixed, same_name], & &1["artifact_id"]))

    assert %{"adopted_effect" => %{"fulfilled_by" => source}} =
             Enum.find(
               Enum.filter(inbox.deliveries, &(not &1["pending"])),
               &(&1["artifact_id"] == exact["artifact_id"])
             )

    assert is_binary(source)
    [changed] = NovelPersistence.WorkArchiveRepo.characters(work, one.id)
    assert changed.summary == one.summary and changed.role == "捕快"
    assert [^other] = NovelPersistence.WorkArchiveRepo.characters(work, other.id)
    refute WorkReviewQueue.claim()
  end

  test "后台拒绝非本机路由，同书一人核对失败不拖累另一人", %{work: work} do
    alias NovelApplication.WorkReview
    alias NovelPersistence.WorkReviewQueue, as: Queue

    items = [
      person("柳三娘在渡口长大", "柳三娘"),
      person("早年离乡", "柳三娘"),
      person("沈砚在府城长大", "沈砚"),
      person("从未离乡", "沈砚")
    ]

    play(work, "柳三娘在渡口长大，早年离乡。沈砚在府城长大，从未离乡。", [identify("pair", items)], "pair")
    assert %{jobs: [one, _]} = batch = Queue.claim()
    assert %{jobs: [two, _]} = independent = Queue.claim()
    refute one.target == two.target
    refute Queue.claim()
    assert {:ok, :offline} = WorkReview.run(batch)
    assert {:ok, :offline} = WorkReview.run(independent)
    refute_received {:work_reviewed, ^work}
    refute Queue.claim()
    Queue.resume()
    batch = Queue.claim()
    independent = Queue.claim()
    first = hd(batch.jobs).target
    {:ok, [item | _]} = WorkDecisionRepo.selected(work, first)
    failed = item.statement

    Stub.set_handler(fn ir ->
      case NovelApplication.ReviewAnalysis.supplied_material(ir) do
        %{"facts" => facts} ->
          if failed in facts do
            {:ok, %{content: "还没核完", tool_calls: []}}
          else
            {:ok,
             %{
               content: "",
               tool_calls: [
                 %{
                   name: "submit_review",
                   id: "note",
                   arguments: %{"summary" => Enum.join(facts, "，")}
                 }
               ]
             }}
          end
      end
    end)

    execute = &NovelAgent.Provider.Execution.execute(&1, purpose: :tool, execution_admission: &2)
    assert {:ok, :retry} = WorkReview.run(batch, execute)
    assert {:ok, :updated} = WorkReview.run(independent, execute)

    assert_received {:work_reviewed, ^work}
    refute_received {:work_reviewed, ^work}
    refute Queue.claim()

    assert [%{sketch: summary}] =
             Enum.filter(WorkArchiveService.character_directory(work).settings, & &1.sketch)

    refute summary =~ failed
    retried = Queue.claim(Queue.next_time())
    assert [%{target: ^first, attempts: 1}, %{target: ^first, attempts: 1}] = retried.jobs
  end

  test "同书人物整理等待本机模型时，作者亲自保存的概况仍独立核对正式结果", %{work: work} do
    alias NovelAgent.Provider.RuntimeConfig
    alias NovelApplication.ReviewDispatch

    {session, _} =
      play(
        work,
        "给我一份规划参考。",
        [
          %{
            name: "propose_work_profile",
            id: "plan",
            arguments: %{"synopsis" => "雨落南岸。", "request_confirmation" => false}
          }
        ],
        "plan-turn"
      )

    age = "沈砚十六岁离家"
    job = "他在府城当捕快"

    {^session, _} =
      play(
        work,
        age <> "，" <> job,
        [identify("person", [person(age, "沈砚"), person(job, "沈砚")])],
        "person"
      )

    parent = self()

    RuntimeConfig.put_provider_config(:splash,
      endpoint: "http://localhost:9987/v1",
      model: nil,
      log_fn: nil,
      eventsource_fn: fn _, _, _, _ ->
        send(parent, {:review_started, self()})

        receive do
          :finish -> {:error, :connection_refused, 0, "fixture closed"}
        end
      end
    )

    RuntimeConfig.put_current_provider(:splash)
    old = Application.get_env(:novel_application, :review_dispatch)
    Application.put_env(:novel_application, :review_dispatch, :automatic)
    {:ok, dispatch} = ReviewDispatch.start_link([])

    try do
      assert_receive {:review_started, review}, 3_000
      [action] = WorkArchiveService.overview(work, session).available_actions

      assert {:ok, %{receipt_id: receipt}} =
               AdoptionService.handle_action(
                 work,
                 session,
                 Map.merge(action, %{
                   "submission_id" => "author-profile",
                   "fields" => %{"synopsis" => "雨落南岸。"}
                 })
               )

      assert_receive {:work_reviewed, ^work}, 3_000
      assert {:ok, %{deliveries: deliveries}} = WorkSessionService.show(work, session)

      assert Enum.any?(
               deliveries,
               &(not &1["pending"] and get_in(&1, ["adopted_effect", "fulfilled_by"]) == receipt)
             )

      assert Process.alive?(review)
      assert [%{sketch: nil}] = WorkArchiveService.character_directory(work).settings
      send(review, :finish)
    after
      GenServer.stop(dispatch)
      Application.put_env(:novel_application, :review_dispatch, old)
      RuntimeConfig.reset()
    end
  end

  test "后台只用当前人物的原话整理小传，不插入聊天或新增待选。改口使旧结果立即失效", %{work: work} do
    alias NovelApplication.WorkReview
    alias NovelPersistence.WorkReviewQueue, as: Queue
    age = "沈砚十六岁离家"
    job = "他在府城当捕快"

    {s, _} =
      play(
        work,
        age <> "，" <> job,
        [identify("review", [person(age, "沈砚"), person(job, "沈砚")])],
        "review"
      )

    assert_received {:work_decisions_changed, ^work}
    refute_received {:work_decisions_changed, ^work}
    [first | _] = visible(work, s)
    ref = first["subject"]["ref"]
    {:ok, before} = WorkSessionService.show(work, s)
    batch = Queue.claim()
    assert length(batch.jobs) == 2
    parent = self()
    text = "沈砚十六岁离家，在府城当捕快。"

    Stub.set_handler(fn request ->
      send(parent, {:background, request})

      assert %{"facts" => _} = NovelApplication.ReviewAnalysis.supplied_material(request)
      assert Enum.map(request.tools, & &1.name) == ["submit_review"]
      assert NovelCommon.RequestIR.call_ids(request.messages) == []

      {:ok,
       %{
         content: "",
         tool_calls: [
           %{name: "submit_review", id: "review-submit", arguments: %{"summary" => text}}
         ]
       }}
    end)

    execute = &NovelAgent.Provider.Execution.execute(&1, purpose: :tool, execution_admission: &2)
    assert {:ok, _} = WorkReview.run(batch, execute)
    assert_receive {:background, actual}
    refute_receive {:background, _}
    refute inspect(actual.messages) =~ ref
    refute inspect(actual.messages) =~ first["decision_ref"]

    assert %{"facts" => facts} = NovelApplication.ReviewAnalysis.supplied_material(actual)

    assert Enum.sort(facts) == Enum.sort([age, job])

    assert %{basis: %{"source_refs" => refs}} =
             NovelPersistence.ReviewFindings.for_target(work, ref)

    assert first["decision_ref"] in Enum.map(refs, & &1["ref"])
    assert [%{sketch: ^text}] = WorkArchiveService.character_directory(work).settings
    assert_received {:work_reviewed, ^work}

    [setting] = WorkArchiveService.character_directory(work).settings

    assert %{"data" => %{"derived_summary" => ^text}} =
             NovelApplication.CharacterRead.profile_fact(nil, setting, true)

    assert {:ok, after_review} = WorkSessionService.show(work, s)
    assert before.transcript == after_review.transcript
    refute Queue.claim()

    change = fn row, value, key ->
      AdoptionService.handle_action(
        work,
        s,
        Map.merge(hd(row["available_actions"]), %{"text" => value, "submission_id" => key})
      )
    end

    assert {:ok, _} = change.(first, "十七岁才离开。", "move")
    assert_received {:work_decisions_changed, ^work}
    assert Enum.any?(visible(work, s), &(&1["statement"] == "十七岁才离开。"))
    refute hd(WorkArchiveService.character_directory(work).settings)[:sketch]
    assert {:ok, %{duplicate: true}} = WorkArchiveService.decision_receipt(work, s, "move")
    refute_received {:work_decisions_changed, ^work}
    refute_received {:work_reviewed, ^work}
    assert %{jobs: [_]} = late = Queue.claim()

    assert {:ok, :stale} =
             WorkReview.run(late, fn ir, admission ->
               if NovelApplication.ReviewAnalysis.supplied_material(ir) do
                 new = Enum.find(visible(work, s), &(&1["decision_ref"] == first["decision_ref"]))
                 assert {:ok, _} = change.(new, "十九岁离家。", "later")
               end

               execute.(ir, admission)
             end)

    refute_receive {:background, _}
    refute hd(WorkArchiveService.character_directory(work).settings)[:sketch]
    assert_received {:work_decisions_changed, ^work}
    refute_received {:work_reviewed, ^work}
    assert %{jobs: [_]} = Queue.claim()
  end

  test "开写前对话设定能按人找回，不建人物或增加待选；同句未定物件不能变成人", %{work: work} do
    age = "沈砚十六岁离家，三十四岁回来"
    mail = "他一直给父亲寄信。"
    plot = "北坡的事先留白。"
    text = age <> "。" <> mail <> plot <> "至于他是不是捕快，聊聊再定。"
    entries = [person(age, "沈砚"), person(mail, "沈砚"), choice(plot)]
    {session, _} = play(work, text, [identify("before", entries)], "before")
    assert {:ok, view} = WorkSessionService.show(work, session)
    assert Enum.filter(view.deliveries, & &1["pending"]) == []

    assert %{profiles: [], settings: [%{id: id, name: "沈砚", count: 2}]} =
             WorkArchiveService.character_directory(work)

    assert WorkArchiveService.characters(work) == []
    ref = "character:" <> id
    rows = person_rows(work, session, ref)
    assert Enum.sort(Enum.map(rows, & &1["statement"])) == Enum.sort([age, mail])

    assert Enum.all?(
             rows,
             &(&1["subject"] == %{"kind" => "character", "name" => "沈砚", "ref" => ref})
           )

    assert {:ok, %{facts: facts}} = WorkArchiveService.read(work, "decisions", 0, ref)
    assert length(facts) == 2

    assert {:ok, %{decisions: matches}} =
             WorkArchiveService.decisions(work, session, %{"page" => 0, "search" => "沈砚"})

    assert length(matches) == 2
    assert {:ok, original} = WorkArchiveService.decision_source(work, hd(rows)["revision_ref"])
    assert original == text
    {:ok, fresh} = WorkSessionService.create(work)
    assert person_rows(work, fresh.id, ref) == rows
    {:ok, other} = WorkService.create(%{title: "另一本书"})
    assert WorkArchiveService.character_directory(other.id).settings == []
    {:ok, other_session} = WorkSessionService.ensure_active(other.id)

    assert {:ok, %{decisions: []}} =
             WorkArchiveService.decisions(other.id, other_session.id, %{
               "page" => 0,
               "search" => "沈砚"
             })

    assert {:ok, %{decisions: named}} =
             WorkArchiveService.decisions(work, session, %{
               "page" => 0,
               "target" => "character:north",
               "mention" => "沈砚"
             })

    assert named == []
    assert Enum.all?(person_rows(work, session, ref), &(&1["available_actions"] == []))
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work, "decisions", 0, "character:north")
  end

  test "改口时不必重复姓名；新增特征沿已读人物取舍，旧版和撤销不复活", %{work: work} do
    age = "沈砚回来时三十四岁"
    {s, _} = play(work, age, [identify("age", [person(age, "沈砚")])], "age")
    [first] = visible(work, s)

    {^s, _} =
      play(
        work,
        "核对刚才的决定",
        [%{name: "read_author_decisions", id: "verify-age", arguments: %{"view" => "decisions"}}],
        "verify-age"
      )

    target = %{
      "observation_ref" => "observation:verify-age",
      "source_ref" => first["decision_ref"]
    }

    other = "柳三娘回乡时改为四十七岁"

    different = %{
      "target_ref" => first["decision_ref"],
      "statement" => %{"quote" => other},
      "replace" => "whole",
      "subject" => %{"new_person" => "柳三娘"}
    }

    {^s, _} = play(work, other, [identify("other-person", [different])], "other-person")
    assert person_rows(work, s, first["subject"]["ref"]) == [first]
    assert [%{name: "沈砚"}] = WorkArchiveService.character_directory(work).settings
    updated = "回乡时改为三十六岁"
    letter = "他寄过信。"

    change = %{
      "target_ref" => first["decision_ref"],
      "statement" => %{"quote" => updated},
      "replace" => "whole"
    }

    add = Map.put(choice(letter), "subject", target)
    calls = [identify("change", [change]), identify("record-letter", [add])]
    {^s, _} = play(work, updated <> "。" <> letter, calls, "change")
    rows = person_rows(work, s, first["subject"]["ref"])
    assert Enum.sort(Enum.map(rows, & &1["statement"])) == Enum.sort([updated, letter])
    revised = Enum.find(rows, &(&1["statement"] == updated))
    assert revised["decision_ref"] == first["decision_ref"]
    refute revised["revision_ref"] == first["revision_ref"]

    for row <- rows do
      withdraw =
        List.last(row["available_actions"]) |> Map.put("submission_id", row["revision_ref"])

      assert {:ok, %{duplicate: false}} = AdoptionService.handle_action(work, s, withdraw)
    end

    assert WorkArchiveService.character_directory(work).settings == []
    assert person_rows(work, s, first["subject"]["ref"]) == []
  end

  test "记人物设定不能借用整段收稿把另一人和讨论请求一并记下", %{work: work} do
    text = "北岸的柳三娘是船娘，南岸的柳三娘是茶铺掌柜。说说两个人第一次见面会怎样？"
    whole = Map.put(person(text, "北岸的柳三娘"), "statement", %{"whole" => true})
    {s, _} = play(work, text, [identify("whole", [whole])], "whole")
    assert visible(work, s) == []
    assert WorkArchiveService.character_directory(work).settings == []
  end

  test "同名两个人先有设定，同书另开后只给北岸船娘采纳小传，另一稿留待重议", %{work: work} do
    a = "北岸的柳三娘是船娘"
    b = "南岸的柳三娘是掌柜"

    items = [person(a, "柳三娘"), person(b, "柳三娘")]

    {s, _} = play(work, a <> "，" <> b, [identify("banks", items)], "banks")
    [first, second] = Enum.sort_by(visible(work, s), & &1["statement"])
    north = first["subject"]["ref"]
    south = second["subject"]["ref"]
    assert "character:" <> id = north
    assert north != south
    assert [%{"statement" => ^a}] = person_rows(work, s, north)
    assert [%{"statement" => ^b}] = person_rows(work, s, south)
    assert %{profiles: [], settings: [_, _]} = WorkArchiveService.character_directory(work)
    assert {:ok, %{characters: 2}} = NovelPersistence.WorkArchiveRepo.creation_overview(work)
    {:ok, fresh} = WorkSessionService.create(work)

    {_, actual} =
      play(
        work,
        "看看人物名单",
        [%{id: "catalog-north", name: "find_characters", arguments: %{}}],
        "lookup-catalog-north"
      )

    people =
      Enum.find(
        NovelCommon.RequestIR.Observation.usable_observations(actual),
        &(&1.call_id == "catalog-north")
      ).content["facts"]

    assert Enum.sort(Enum.map(people, & &1["ref"])) == Enum.sort([north, south])

    for fact <- people do
      assert fact["data"]["profile_state"] == "unwritten"
      refute Map.has_key?(fact, "material_version")
    end

    {session, _} =
      play(
        work,
        "看北岸船娘的设定",
        [
          %{
            id: "north",
            name: "read_author_decisions",
            arguments: %{"view" => "decisions", "target_ref" => north}
          }
        ],
        "lookup-north"
      )

    assert fresh.id == session

    offer = fn ref, summary, key, used ->
      %{
        id: key,
        name: "propose_existing_character_profile",
        arguments: %{
          "changes" => %{"name" => "柳娘子", "summary" => summary},
          "request_confirmation" => false,
          "character_ref" => ref,
          "used_materials" => used
        }
      }
    end

    play(
      work,
      "按北岸船娘的设定拟两份，署名柳娘子。",
      fn ir ->
        used = [material_source(ir, "north", first["decision_ref"])]

        [
          offer.(north, "她掌船过河。", "version-1", used),
          offer.(north, "她接人回家。", "version-2", used),
          offer.(south, "不能拿北岸的依据去给南岸建小传。", "wrong-bank", used)
        ]
      end,
      "choices"
    )

    drafts = fn ->
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work).deliveries,
        & &1["pending"]
      )
    end

    [one, two] = drafts.()
    assert Enum.all?([one, two], &(get_in(&1, ["payload", "profile_for", "ref"]) == north))

    accept = fn entry ->
      Enum.find(entry["eligible_effects"], &(&1["action_type"] == "accept"))
    end

    second_action = accept.(two)
    assert second_action

    assert {:ok, %{"action_status" => "adopted"}} =
             NovelPersistence.DataCase.delivery_decision_fixture(work, session, accept.(one)).()

    assert [%{id: ^id, name: "柳娘子"}] = WorkArchiveService.characters(work)
    assert {:ok, %{characters: 2}} = NovelPersistence.WorkArchiveRepo.creation_overview(work)

    {_, latest} =
      play(
        work,
        "再查看本书名单",
        [%{id: "after-adopt-directory", name: "find_characters", arguments: %{}}],
        "after-adopt"
      )

    after_adopt =
      Enum.find(
        NovelCommon.RequestIR.Observation.usable_observations(latest),
        &(&1.call_id == "after-adopt-directory")
      ).content["facts"]

    assert [_, _] = after_adopt
    assert Enum.find(after_adopt, &(&1["ref"] == north))["data"]["name"] == "柳娘子"
    assert [%{"statement" => ^a}] = person_rows(work, session, north)
    assert [%{"statement" => ^b}] = person_rows(work, session, south)

    assert {:error, :adoption_action_unavailable} =
             AdoptionService.handle_action(work, session, second_action)

    assert [pending] = drafts.()
    refute accept.(pending)
    assert pending["discussion_reason"] == "character_revision_target_changed"
    assert [%{id: ^id}] = WorkArchiveService.characters(work)
  end

  test "人物目录可用来指人，不能冒充已采纳小传或已读设定", %{work: work} do
    line = "沈砚从没上过船"
    {s, _} = play(work, line, [identify("new", [person(line, "沈砚")])], "new")
    [original] = visible(work, s)
    ref = original["subject"]["ref"]

    {^s, ir} =
      play(
        work,
        "看看人物",
        [%{id: "catalog", name: "find_characters", arguments: %{}}],
        "people"
      )

    selected = %{"source_ref" => ref, "observation_ref" => "observation:catalog"}
    assert {:error, _} = NovelApplication.CreativeMaterialBasis.bind(work, ir, [selected])

    {^s, profile} =
      play(
        work,
        "看看这个人的长期资料。",
        [
          %{
            name: "read_character_profile",
            id: "unwritten-profile",
            arguments: %{"character_ref" => ref}
          }
        ],
        "unwritten-read"
      )

    observation =
      Enum.find(
        NovelCommon.RequestIR.Observation.usable_observations(profile),
        &(&1.call_id == "unwritten-profile")
      )

    assert [%{"ref" => ^ref, "data" => %{"profile_state" => "unwritten"}} = fact] =
             observation.content["facts"]

    refute Map.has_key?(fact, "material_version")

    assert {:error, _} =
             NovelApplication.CreativeMaterialBasis.bind(work, profile, [
               %{"source_ref" => ref, "observation_ref" => "observation:unwritten-profile"}
             ])

    add = "他怕水"

    {^s, _} =
      play(work, add, [identify("water", [Map.put(choice(add), "subject", selected)])], "water")

    assert length(person_rows(work, s, ref)) == 2

    {^s, _} =
      play(
        work,
        "查一查已定事项",
        [%{id: "notes", name: "read_author_decisions", arguments: %{"view" => "decisions"}}],
        "notes"
      )

    more = "他识得水声"
    nested = Map.put(selected, "observation_ref", "observation:notes")

    {^s, _} =
      play(work, more, [identify("hear", [Map.put(choice(more), "subject", nested)])], "hear")

    assert length(person_rows(work, s, ref)) == 3
    assert WorkArchiveService.characters(work) == []
  end

  test "同名人物只从已读编号选人，改口沿原决定，不因称呼或别名改投", %{work: work} do
    [north, south] =
      for role <- ["北岸船娘", "南岸掌柜"] do
        Repo.insert!(%NovelPersistence.Schemas.Character{
          work_id: work,
          name: "柳三娘",
          role: role,
          aliases: [],
          status: NovelFoundation.Enums.AdoptionStatus.accepted()
        })
      end

    {s, _} =
      play(
        work,
        "核对两位柳三娘",
        [%{id: "people", name: "find_characters", arguments: %{}}],
        "people"
      )

    north_ref = "character:" <> north.id
    south_ref = "character:" <> south.id
    original = "北岸船娘今年四十三岁"

    selected =
      Map.put(choice(original), "subject", %{
        "observation_ref" => "observation:people",
        "source_ref" => north_ref
      })

    {^s, _} = play(work, original, [identify("age-north", [selected])], "age-north")
    [%{"subject" => %{"ref" => ^north_ref}, "decision_ref" => ref}] = visible(work, s)

    {^s, _} =
      play(
        work,
        "核对年龄",
        [%{id: "ages", name: "read_author_decisions", arguments: %{"view" => "decisions"}}],
        "ages"
      )

    updated = "她改成四十六岁"

    change = %{
      "target_ref" => ref,
      "statement" => %{"quote" => updated},
      "replace" => "whole"
    }

    {^s, _} = play(work, updated, [identify("revise-age", [change])], "revise-age")

    assert {:ok,
            %{
              facts: [
                %{
                  "ref" => ^ref,
                  "data" => %{"statement" => ^updated, "subject" => %{"ref" => ^north_ref}}
                }
              ]
            }} = WorkArchiveService.read(work, "decisions", 0, north_ref)

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work, "decisions", 0, south_ref)
    assert %{profiles: [_, _], settings: []} = WorkArchiveService.character_directory(work)
  end

  test "没有真实姓名依据的指派不能给未出现在原话的人立项", %{work: work} do
    play(work, "先不定他回乡的动机。", [identify("absent", [person("先不定他回乡的动机。", "沈砚")])], "absent")
    assert_receive {:turn_result, %{"work_decisions" => [%{"outcome" => "unresolved"}]}}
    assert WorkArchiveService.character_directory(work).settings == []
  end

  defp decide(work) do
    turn = "start-3"
    {session, next} = play(work, @text, [identify(turn, Enum.map(@clauses, &choice/1))], turn)
    assert_receive {:turn_result, %{"work_decisions" => receipts}}
    assert Enum.map(receipts, & &1["statement"]) == @clauses
    assert Enum.all?(receipts, &(&1["outcome"] == "committed"))
    visible_receipts = Enum.map(receipts, &Map.delete(&1, "selection"))

    assert [%{content: %{"facts" => ^visible_receipts}}] =
             NovelCommon.RequestIR.Observation.usable_observations(next)

    session
  end

  defp answer_direction(work, key, topic, unchosen, answer, item) do
    question_id = key <> "-question"

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      calls =
        cond do
          ("identify-" <> key) in ids ->
            []

          question_id in ids ->
            call = identify(key, [item])
            spec = Enum.find(ir.tools, &(&1.name == call.name))

            if Map.has_key?(spec.input_schema["properties"], "author_content_source_ref"),
              do: [put_in(call.arguments["author_content_source_ref"], "author_input:" <> key)],
              else: [call]

          true ->
            [
              %{
                id: question_id,
                name: "ask_author",
                arguments: %{
                  "after_answer" => "finish",
                  "question" => topic,
                  "replies" => [%{"answer" => unchosen}]
                }
              }
            ]
        end

      {:ok, %{content: if(calls == [], do: "收到。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, run} = AuthoringAgent.start_turn(%{work_id: work, text: "先和我定下故事方向。"})
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert {:ok, _} = submit_answer(run, q, answer, key, {work, run.session_id})
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    run.session_id
  end

  test "答复依赖题面时，新会话能核对原题和采纳范围，未选方案不成为作品事实", %{work: work} do
    topic = "船上的人是替身，全镇替他隐瞒，结尾由第二个知情人寄信。这个方向和结局都用吗？"
    statement = "认可这个方向，结局另议。"
    answer = statement <> "先记下来，不写正文。"
    unchosen = "父亲其实从没上过船"

    first = answer_direction(work, "direction", topic, unchosen, answer, choice(statement))

    assert {:ok, context} = NovelApplication.WorkDirectionContext.authoring_context(work, nil)
    direction_text = context["current_work_direction"]["text"]
    assert direction_text =~ "原题　" <> topic
    assert direction_text =~ "本书 · 现行记录　" <> statement
    refute direction_text =~ unchosen

    {:ok, fresh} = WorkSessionService.create(work)

    read = %{
      id: "direction-read",
      name: "read_author_decisions",
      arguments: %{"view" => "decisions"}
    }

    {session, next} = play(work, "按之前认可的方向写。", [read], "continue-direction")
    assert session == fresh.id and session != first

    assert [%{content: %{"facts" => [fact]}}] =
             NovelCommon.RequestIR.Observation.usable_observations(next)

    assert %{"question" => ^topic, "statement" => ^statement} = fact["data"]
    assert [%{"question" => ^topic, "statement" => ^statement} = row] = visible(work, session)
    refute Jason.encode!(next.messages) =~ unchosen
    refute Jason.encode!(next.messages) =~ answer

    assert {:ok, %{facts: [archive_fact]}} =
             WorkArchiveService.read(work, "decisions", 0, fact["ref"])

    assert Map.drop(fact, ["view"]) |> put_in(["data"], Map.delete(fact["data"], "source")) ==
             archive_fact

    assert {:ok, original} = WorkArchiveService.decision_source(work, fact["material_version"])
    assert original == answer
    assert {:ok, snapshot} = NovelPersistence.WorkArchiveRepo.outline_snapshot(work)
    assert snapshot.main_outline == %{}

    revised = "保留这个方向，结尾不要寄信。"

    change = %{
      "target_ref" => fact["ref"],
      "statement" => %{"quote" => revised},
      "replace" => "whole"
    }

    {^session, _} = play(work, revised, [identify("direction-edit", [change])], "direction-edit")
    assert [%{"question" => ^topic, "statement" => ^revised} = edited] = visible(work, session)
    refute edited["revision_ref"] == row["revision_ref"]

    last = "这个方向保留，结尾改为当面告别。"

    action =
      hd(edited["available_actions"])
      |> Map.merge(%{"submission_id" => "direction-edit-again", "text" => last})

    assert {:ok, %{current: %{"question" => ^topic, "statement" => ^last} = current}} =
             AdoptionService.handle_action(work, session, action)

    {:ok, reopened} = WorkSessionService.create(work)
    {sid, again} = play(work, "照最后确定的方向写。", [%{read | id: "after-edits"}], "after-edits")
    assert sid == reopened.id

    assert [%{content: %{"facts" => [after_edit]}}] =
             NovelCommon.RequestIR.Observation.usable_observations(again)

    assert %{"question" => ^topic, "statement" => ^last} = after_edit["data"]
    assert after_edit["ref"] == fact["ref"]
    assert after_edit["material_version"] == current["revision_ref"]
    refute Jason.encode!(again.messages) =~ statement
    refute Jason.encode!(again.messages) =~ revised

    assert {:ok, %{facts: [archive_after_edit]}} =
             WorkArchiveService.read(work, "decisions", 0, fact["ref"])

    assert Map.drop(after_edit, ["view"])
           |> put_in(["data"], Map.delete(after_edit["data"], "source")) == archive_after_edit

    withdraw =
      List.last(current["available_actions"]) |> Map.put("submission_id", "drop-direction")

    assert {:ok, _} = AdoptionService.handle_action(work, sid, withdraw)
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work, "decisions")

    assert {:error, :decision_inactive} =
             WorkArchiveService.read(work, "decisions", 0, fact["ref"])
  end

  test "改口对应新问题时只用新题，多道题都可能是背景时不猜", %{work: work} do
    first = "她是替父亲渡船吗？"
    session = answer_direction(work, "boat", first, "弃船", "对，替他。", choice("对，替他。"))
    read = %{id: "boat-read", name: "read_author_decisions", arguments: %{"view" => "decisions"}}
    {^session, _} = play(work, "核对先前的决定。", [read], "boat-read")
    [row] = visible(work, session)
    assert row["question"] == first
    second = "要改成替母亲渡船吗？"
    answer = "用这次的。"

    change = %{
      "target_ref" => row["decision_ref"],
      "statement" => %{"quote" => answer},
      "replace" => "whole"
    }

    ^session = answer_direction(work, "boat-change", second, "不改", answer, change)
    assert [%{"question" => ^second, "statement" => ^answer} = updated] = visible(work, session)
    assert updated["decision_ref"] == row["decision_ref"]

    text = "她为自己渡船。"

    edit =
      hd(updated["available_actions"])
      |> Map.merge(%{"submission_id" => "boat-final", "text" => text})

    assert {:ok, %{current: %{"statement" => ^text} = current}} =
             AdoptionService.handle_action(work, session, edit)

    refute Map.has_key?(current, "question")
    assert {:ok, %{facts: [fact]}} = WorkArchiveService.read(work, "decisions")
    assert fact["data"]["statement"] == text
    refute Map.has_key?(fact["data"], "question")
  end

  test "合查区分现行取舍、暂缓与历史，真实目标可重查但历史不是取材", %{work: work} do
    alias NovelApplication.AuthorDecisionRead
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation

    active = "结尾不要替她决定去留。"
    later = "父亲的来历先不定。"

    {session, _} =
      play(
        work,
        active <> later,
        [
          identify("record-active", [choice(active)]),
          identify("combined-setup", [Map.put(choice(later), "operation", "defer")])
        ],
        "combined-setup"
      )

    {:ok, fresh} = WorkSessionService.create(work)
    assert fresh.id != session

    {_, combined} =
      play(
        work,
        "之前定了哪些，还有哪些没定？",
        [
          %{id: "combined-read", name: "read_author_decisions", arguments: %{}}
        ],
        "combined-read-turn"
      )

    obs = Enum.find(Observation.usable_observations(combined), &(&1.call_id == "combined-read"))

    assert [%{"ref" => ref, "material_version" => _, "data" => %{"statement" => ^active}}] =
             AuthorDecisionRead.facts(obs, "decisions")

    assert [%{"data" => %{"statement" => ^later}} = deferred] =
             AuthorDecisionRead.facts(obs, "later")

    refute Map.has_key?(deferred, "material_version")
    assert obs.coverage["views"]["decisions"]["status"] == "complete"
    assert obs.coverage["views"]["later"]["status"] == "complete"
    assert obs.coverage["views"]["history"]["status"] == "not_queried"
    assert AuthorDecisionRead.complete_later?(work, combined)

    assert {:ok, wire} = RequestIR.Projection.project(combined, "chat_completions")

    raw =
      Enum.find(wire["messages"] || wire[:messages], fn m ->
        (m["tool_call_id"] || m[:tool_call_id]) == "combined-read"
      end)

    assert is_map(raw)
    result = Jason.decode!(raw["content"] || raw[:content])
    assert result["data"]["content"]["decisions"] != []
    assert result["data"]["content"]["later"] != []
    refute Map.has_key?(result["data"]["content"], "history")
    refute Map.has_key?(result["data"]["content"], "facts")

    {_, history} =
      play(
        work,
        "这个去留的决定怎么来的？",
        [
          %{
            id: "history-read",
            name: "read_author_decisions",
            arguments: %{"view" => "history", "target_ref" => ref}
          }
        ],
        "history-read-turn"
      )

    history_obs =
      Enum.find(Observation.usable_observations(history), &(&1.call_id == "history-read"))

    assert [%{"ref" => ^ref, "data" => %{"statement" => ^active}} = old] =
             AuthorDecisionRead.facts(history_obs, "history")

    refute Map.has_key?(old, "material_version")
    assert history_obs.source_refs == []
    assert AuthorDecisionRead.facts(history_obs, "decisions") == []
    assert history_obs.coverage["views"]["decisions"]["status"] == "not_queried"
  end

  test "合查续页绑定同书同条件同版本，完整暂缓范围只在读完后成立", %{work: work} do
    alias NovelApplication.AuthorDecisionRead
    alias NovelCommon.RequestIR.Observation
    alias NovelDomain.WorkDecision

    {:ok, session} = WorkSessionService.create(work)
    active = String.duplicate("甲", 4500)
    later = String.duplicate("乙", 4500)

    source = fn n, text ->
      %{
        "input_id" => "author_input:page-fixture-#{n}",
        "start_byte" => 0,
        "end_byte" => byte_size(text)
      }
    end

    scope = %{"kind" => "work"}

    commit = fn items ->
      assert {:ok, _} =
               Repo.transaction(fn -> WorkDecisionRepo.commit!(work, session.id, items) end)
    end

    commit.([
      WorkDecision.record(active, nil, scope, source.(1, active)),
      WorkDecision.defer(later, scope, source.(2, later))
    ])

    {_, first} =
      play(
        work,
        "之前的取舍和没定的事有哪些？",
        [
          %{id: "page-first", name: "read_author_decisions", arguments: %{}}
        ],
        "page-first-turn"
      )

    obs = Enum.find(Observation.usable_observations(first), &(&1.call_id == "page-first"))
    assert obs.coverage["views"]["decisions"]["status"] == "complete"
    assert obs.coverage["views"]["later"]["status"] == "not_reached"
    refute AuthorDecisionRead.complete_later?(work, first)
    cursor = obs.content["next_cursor"]
    assert is_binary(cursor)

    assert cursor in Enum.find(first.tools, &(&1.name == "read_author_decisions")).input_schema[
             "properties"
           ]["cursor"]["enum"]

    {_, continued} =
      play(
        work,
        "接着看刚才没看完的。",
        [
          %{id: "page-next", name: "read_author_decisions", arguments: %{"cursor" => cursor}}
        ],
        "page-next-turn"
      )

    next = Enum.find(Observation.usable_observations(continued), &(&1.call_id == "page-next"))
    assert [%{"data" => %{"statement" => ^later}}] = AuthorDecisionRead.facts(next, "later")
    assert Observation.source_version(next) == Observation.source_version(obs)
    assert AuthorDecisionRead.complete_later?(work, continued)

    changed = "妹妹不认这个师父。"
    commit.([WorkDecision.record(changed, nil, scope, source.(3, changed))])

    {_, stale} =
      play(
        work,
        "还按刚才那一页继续查。",
        [
          %{id: "page-old", name: "read_author_decisions", arguments: %{"cursor" => cursor}}
        ],
        "page-old-turn"
      )

    refute Enum.any?(Observation.usable_observations(stale), &(&1.call_id == "page-old"))
    refute AuthorDecisionRead.complete_later?(work, stale)
  end

  test "未供应的目标不能猜测，旧档案分域不再是模型入口", %{work: work} do
    alias NovelCommon.RequestIR.Observation
    target = "character:" <> Ecto.UUID.generate()

    {_, wrong} =
      play(
        work,
        "查这个人的安排。",
        [
          %{
            id: "unseen-target",
            name: "read_author_decisions",
            arguments: %{"target_ref" => target}
          }
        ],
        "unseen-target-turn"
      )

    refute Enum.any?(Observation.usable_observations(wrong), &(&1.call_id == "unseen-target"))

    archive = Enum.find(wrong.tools, &(&1.name == "read_archive"))
    refute "decisions" in archive.input_schema["properties"]["facet"]["enum"]
    refute "later" in archive.input_schema["properties"]["facet"]["enum"]

    {_, retired} =
      play(
        work,
        "查之前的决定。",
        [
          %{id: "retired-facet", name: "read_archive", arguments: %{"facet" => "decisions"}}
        ],
        "retired-facet-turn"
      )

    refute Enum.any?(Observation.usable_observations(retired), &(&1.call_id == "retired-facet"))
  end

  defp read_decisions(work, id) do
    play(
      work,
      "查一下已定取舍",
      [%{name: "read_author_decisions", id: id, arguments: %{"view" => "decisions"}}],
      id
    )
  end

  test "改口只替代冲突的原话，误合并的主题独立保留，换会话能查证并单独撤销", %{work: work} do
    theme = "全书最要紧的是父子"
    old = theme <> "，我想让儿子越查越恨父亲。"
    pending = ["父亲到底是不是被人害的先别定死。", "眼下咱们只拿一碗凉透的面试想一下开头，这个细节先不定。"]

    first =
      "我定了，就写离乡的捕快回乡办丧，查父亲的死因。这本书走写实武侠，不用鬼神。" <> old <> Enum.join(pending) <> "你觉得这条路能撑起一本书吗？"

    later = Enum.map(pending, &Map.put(choice(&1), "operation", "defer"))

    {s, _} =
      play(
        work,
        first,
        [identify("record-direction", [choice(old)]), identify("start", later)],
        "start"
      )

    deferred = WorkDecisionRepo.deferred(work)
    assert Enum.sort(Enum.map(deferred, & &1.statement)) == Enum.sort(pending)
    [original] = visible(work, s)
    {:ok, next} = WorkSessionService.create(work)
    {session, request} = read_decisions(work, "before")
    assert session == next.id
    target = decision_material("before", original["decision_ref"])

    assert {:ok, [old_basis]} =
             NovelApplication.CreativeMaterialBasis.bind(work, request, [target])

    new = "儿子越查越舍不得恨父亲。"

    change = %{
      "target_ref" => original["decision_ref"],
      "statement" => %{"quote" => new},
      "replace" => %{"quote" => "我想让儿子越查越恨父亲"},
      "keep" => [%{"quote" => theme}]
    }

    input =
      "我改主意了，整本书里，" <> new <> "其他已经定的方向照旧，没定的还是先别定。顺着这个变化，给我一版简短的全书大纲，写清事情怎样一步步推下去、读者最后看到什么。先看稿。"

    {^session, result} = play(work, input, [identify("revise", [change])], "revise")
    rows = visible(work, session)
    assert Enum.sort(Enum.map(rows, & &1["statement"])) == Enum.sort([theme, new])
    revised = Enum.find(rows, &(&1["statement"] == new))
    kept = Enum.find(rows, &(&1["statement"] == theme))
    assert revised["decision_ref"] == original["decision_ref"]
    refute revised["revision_ref"] == original["revision_ref"]
    refute kept["decision_ref"] == revised["decision_ref"]
    assert {:ok, ^first} = WorkArchiveService.decision_source(work, kept["revision_ref"])
    assert {:ok, ^input} = WorkArchiveService.decision_source(work, revised["revision_ref"])
    assert {:ok, ^first} = WorkArchiveService.decision_source(work, original["revision_ref"])
    assert {:error, _} = NovelPersistence.CreativeMaterialRepo.verify(work, [old_basis])
    assert WorkDecisionRepo.deferred(work) == deferred
    assert {start, length} = :binary.match(first, theme)
    retained = WorkDecisionRepo.find(work, kept["decision_ref"])
    assert retained.source["start_byte"] == start
    assert retained.source["end_byte"] == start + length

    observations = NovelCommon.RequestIR.Observation.usable_observations(result)
    receipt = Enum.find(observations, &(&1.call_id == "identify-revise"))
    assert [%{"statement" => ^new}, %{"statement" => ^theme}] = receipt.content["facts"]

    saved = WorkDecisionRepo.find(work, revised["decision_ref"])

    replay = fn ->
      Repo.transaction(fn -> WorkDecisionRepo.commit!(work, session, [saved]) end)
    end

    assert {:ok, []} = replay.()
    assert visible(work, session) == rows

    {:ok, fresh} = WorkSessionService.create(work)
    {other, after_change} = read_decisions(work, "after")
    assert other == fresh.id

    for row <- [kept, revised] do
      origin = decision_material("after", row["decision_ref"])

      assert {:ok, [basis]} =
               NovelApplication.CreativeMaterialBasis.bind(work, after_change, [origin])

      assert basis["version"] == row["revision_ref"]
      assert :ok = NovelPersistence.CreativeMaterialRepo.verify(work, [basis])
    end

    withdraw = List.last(kept["available_actions"]) |> Map.put("submission_id", "only-theme")
    assert {:ok, _} = AdoptionService.handle_action(work, other, withdraw)
    assert {:ok, ^saved, :replayed} = WorkDecisionRepo.prepare(work, saved)
    assert {:error, :session_read_only} = replay.()
    assert visible(work, other) == [revised]
    assert WorkDecisionRepo.deferred(work) == deferred
  end

  test "首次已分开登记时，整项改口只更新目标，独立主题的编号和版本不变", %{work: work} do
    theme = "全书最要紧的是父子"
    old = "儿子越查越恨父亲"
    text = theme <> "，" <> old
    {s, _} = play(work, text, [identify("initial", [choice(theme), choice(old)])], "initial")
    [stable, arc] = Enum.sort_by(visible(work, s), &(&1["statement"] != theme))
    read_decisions(work, "read-arc")
    new = "儿子越查越舍不得恨父亲"

    change = %{
      "target_ref" => arc["decision_ref"],
      "statement" => %{"quote" => new},
      "replace" => "whole"
    }

    play(work, new, [identify("change-arc", [change])], "change-arc")
    rows = visible(work, s)
    assert stable in rows
    assert [revised] = rows -- [stable]
    assert revised["statement"] == new
    assert revised["decision_ref"] == arc["decision_ref"]
  end

  test "局部撤销可保留同一人物的两项独立原话", %{work: work} do
    first = "沈砚是捕快"
    last = "不识水性"
    old = first <> "，用刀，" <> last
    {s, _} = play(work, old, [identify("initial", [person(old, "沈砚")])], "initial")
    [original] = visible(work, s)
    read_decisions(work, "read-person")
    text = "撤回用刀这件事"

    item = %{
      "statement" => %{"quote" => text},
      "target_refs" => [original["decision_ref"]],
      "withdraw" => [%{"quote" => "用刀"}],
      "keep" => [%{"quote" => last}, %{"quote" => first}]
    }

    play(work, text, [identify("withdraw-part", [item])], "withdraw-part")
    rows = person_rows(work, s, original["subject"]["ref"])
    assert Enum.sort(Enum.map(rows, & &1["statement"])) == Enum.sort([first, last])
    assert Enum.all?(rows, &(&1["subject"] == original["subject"]))
    assert WorkDecisionRepo.count(work) == 2

    refute WorkDecisionRepo.find(work, original["decision_ref"])

    # 撤回的来源是作者这次的发言，展示的旧决定仍属于被撤回的版本。
    assert {:ok, [_, %{"data" => withdrawal}]} =
             WorkDecisionRepo.authoring_entries(work, %{
               "view" => "history",
               "target_ref" => original["decision_ref"]
             })

    assert withdrawal["statement_meaning"] == "withdrawn_previous_content"

    assert %{"input_ref" => "author_input:withdraw-part", "response_method" => "written"} =
             withdrawal["source"]
  end

  test "局部修订须指明被替代的旧话并保留其余实质原话，未指明或遗漏时不改原项", %{work: work} do
    old = "甲等雪停，乙等雪停，丙留在城里。"
    {s, _} = play(work, old, [identify("start", [choice(old)])], "start")
    [row] = visible(work, s)
    read_decisions(work, "before")
    ref = row["decision_ref"]
    new = "丙留在渡口。"

    revise = fn replace, keep ->
      item = %{"target_ref" => ref, "statement" => %{"quote" => new}, "replace" => replace}
      if keep, do: Map.put(item, "keep", keep), else: item
    end

    kept = [%{"quote" => "甲等雪停"}, %{"quote" => "乙等雪停"}]

    invalid = [
      revise.("whole", [%{"quote" => "甲等雪停"}]),
      revise.(%{"quote" => "丙留在城里"}, nil),
      revise.(%{"quote" => "丙留在城里"}, [%{"quote" => "甲等雪停"}]),
      revise.(%{"quote" => "丙留在城里"}, [%{"quote" => "甲等雪停"}, %{"quote" => "甲等"}]),
      revise.(%{"quote" => "丙留在城里"}, [%{"quote" => "城里"}]),
      revise.(%{"quote" => "丙留在城里"}, [%{"quote" => old}]),
      revise.(%{"quote" => "不存在"}, kept),
      revise.(%{"quote" => "。"}, kept ++ [%{"quote" => "丙留在城里"}]),
      revise.(%{"quote" => "等雪停"}, [%{"quote" => "甲等雪停"}])
    ]

    for {item, index} <- Enum.with_index(invalid) do
      id = "bad-#{index}"
      play(work, new, [identify(id, [item])], id)
      assert visible(work, s) == [row]
    end
  end

  test "局部修订替换指定旧话并独立保留其余原话，原项沿用同一决定", %{work: work} do
    old = "甲等雪停，乙等雪停，丙留在城里。"
    {s, _} = play(work, old, [identify("start", [choice(old)])], "start")
    [row] = visible(work, s)
    read_decisions(work, "before")
    new = "丙留在渡口。"

    item = %{
      "target_ref" => row["decision_ref"],
      "statement" => %{"quote" => new},
      "replace" => %{"quote" => "丙留在城里"},
      "keep" => [%{"quote" => "甲等雪停"}, %{"quote" => "乙等雪停"}]
    }

    play(work, new, [identify("local", [item])], "local")
    rows = visible(work, s)
    assert Enum.sort(Enum.map(rows, & &1["statement"])) == Enum.sort([new, "甲等雪停", "乙等雪停"])
    revised = Enum.find(rows, &(&1["statement"] == new))
    assert revised["decision_ref"] == row["decision_ref"]
    refute revised["revision_ref"] == row["revision_ref"]
    assert Enum.all?(rows -- [revised], &(&1["decision_ref"] != row["decision_ref"]))
  end

  test "明确整项撤销不留残片", %{work: work} do
    old = "甲等雪停，乙等雪停，丙留在城里。"
    {s, _} = play(work, old, [identify("start", [choice(old)])], "start")
    [row] = visible(work, s)
    read_decisions(work, "before")
    text = "他们三个的安排全部撤回。"

    withdraw = %{
      "statement" => %{"quote" => text},
      "target_refs" => [row["decision_ref"]],
      "withdraw" => "whole"
    }

    play(work, text, [identify("undo", [withdraw])], "undo")
    assert visible(work, s) == []
  end

  test "同一句整项撤回多项时原话只选一次，局部撤回只许一个目标", %{work: work} do
    first = "甲等雪停。"
    last = "乙等雪停。"

    {s, _} =
      play(work, first <> last, [identify("start", [choice(first), choice(last)])], "start")

    rows = visible(work, s)
    assert length(rows) == 2
    read_decisions(work, "before")
    [one, two] = Enum.map(rows, & &1["decision_ref"])
    text = "刚定的两条都撤回。"

    local_two = %{
      "statement" => %{"quote" => text},
      "target_refs" => [one, two],
      "withdraw" => [%{"quote" => "甲等雪停"}],
      "keep" => [%{"quote" => "乙等雪停"}]
    }

    play(work, text, [identify("local-two", [local_two])], "local-two")
    assert visible(work, s) == rows

    whole = %{
      "statement" => %{"quote" => text},
      "target_refs" => [one, two],
      "withdraw" => "whole"
    }

    play(work, text, [identify("undo-both", [whole])], "undo-both")
    assert visible(work, s) == []
    assert WorkDecisionRepo.count(work) == 0
  end

  test "局部撤回可撤多处旧话并保留仍有效的原话，无效形状不改原项", %{work: work} do
    old = "甲等雪停，乙等雪停，丙留在城里。"
    {s, _} = play(work, old, [identify("start", [choice(old)])], "start")
    [row] = visible(work, s)
    read_decisions(work, "before")
    ref = row["decision_ref"]
    text = "撤回乙和丙的安排。"

    item = fn withdraw, keep ->
      base = %{"statement" => %{"quote" => text}, "target_refs" => [ref], "withdraw" => withdraw}
      if keep, do: Map.put(base, "keep", keep), else: base
    end

    invalid = [
      Map.put(item.("whole", nil), "keep", [%{"quote" => "甲等雪停"}]),
      item.(%{"quote" => "乙等雪停"}, nil),
      item.([%{"quote" => "乙等雪停"}], [%{"quote" => "甲等雪停"}]),
      item.([%{"quote" => "乙等雪停"}], [%{"quote" => "甲等雪停"}, %{"quote" => "甲等"}]),
      item.([%{"quote" => "乙等雪停"}], [%{"quote" => "乙等雪停"}, %{"quote" => "甲等雪停"}]),
      item.([%{"quote" => "不存在"}], [%{"quote" => "甲等雪停"}, %{"quote" => "丙留在城里"}]),
      item.([%{"quote" => "。"}], [
        %{"quote" => "甲等雪停"},
        %{"quote" => "乙等雪停"},
        %{"quote" => "丙留在城里"}
      ]),
      item.([%{"quote" => "等雪停"}], [%{"quote" => "甲等雪停"}])
    ]

    for {bad, index} <- Enum.with_index(invalid) do
      id = "bad-withdraw-#{index}"
      play(work, text, [identify(id, [bad])], id)
      assert visible(work, s) == [row]
    end

    local =
      item.(
        [%{"quote" => "乙等雪停"}, %{"quote" => "丙留在城里"}],
        [%{"quote" => "甲等雪停"}]
      )

    play(work, text, [identify("local-withdraw", [local])], "local-withdraw")
    assert [%{"statement" => "甲等雪停"}] = visible(work, s)
  end

  test "原话中的三项逐项进入同书新会话，不建小传或待采纳项", %{work: work} do
    session = decide(work)
    assert {:ok, original} = WorkSessionService.show(work, session)
    assert Enum.filter(original.deliveries, & &1["pending"]) == []
    assert WorkArchiveService.characters(work) == []
    {:ok, fresh} = WorkSessionService.create(work)

    {new_session, next} =
      play(
        work,
        "父亲如何写？",
        [%{id: "lookup", name: "read_author_decisions", arguments: %{"view" => "decisions"}}],
        "new"
      )

    assert fresh.id == new_session and new_session != session

    [obs] =
      NovelCommon.RequestIR.Observation.usable_observations(next)
      |> Enum.filter(&(&1.content["tool"] == "read_author_decisions"))

    assert Enum.sort(Enum.map(obs.content["facts"], & &1["data"]["statement"])) ==
             Enum.sort(@clauses)

    refute Enum.any?(next.messages, fn msg ->
             msg.role == "user" and Enum.any?(msg.blocks, &(&1[:text] == @text))
           end)

    {:ok, other} = WorkService.create(%{title: "另一本书"})
    assert {:ok, %{facts: []}} = WorkArchiveService.read(other.id, "decisions")
  end

  test "概览不读取取舍，过程只核当前回执，原话按版本取，跨作品不可取", %{work: work} do
    session = decide(work)
    summary = WorkArchiveService.overview(work, session)
    refute Map.has_key?(summary, :active_work_decisions)
    assert WorkDecisionRepo.count(work) == 3
    [_, %{blocks: [base]}] = NovelApplication.SessionHistory.minimal_base_messages(work, "new")

    assert [
             %{
               "tool" => "read_author_decisions",
               "arguments" => %{"view" => "decisions"},
               "count" => 3
             }
           ] =
             base.content["facts"]["work"]["overview"]["decision_sources"]

    refute inspect(base) =~ "沈怀舟"
    refute Map.has_key?(summary, :main_outline_text)
    refute inspect(summary) =~ "沈怀舟"

    assert {:ok, %{decisions: [row], more: false}} =
             WorkArchiveService.decisions(work, session, %{"search" => "柳三娘", "page" => 0})

    assert row["statement"] == List.last(@clauses)
    refute Map.has_key?(row, "original")

    assert {:ok, %{decisions: [^row]}} =
             WorkArchiveService.decisions(work, session, %{"refs" => [row["decision_ref"]]})

    assert {:ok, @text} = WorkArchiveService.decision_source(work, row["revision_ref"])
    {:ok, other} = WorkService.create(%{title: "另一部书"})

    assert {:error, :decision_not_found} =
             WorkArchiveService.decision_source(other.id, row["revision_ref"])
  end

  test "取舍分页不漏项，搜索在全部有效项中执行，名称不等同身份", %{work: work} do
    clauses = for n <- 101..112, do: "北坡第#{n}家暂不出场"

    {session, _} =
      play(
        work,
        Enum.join(clauses, "。"),
        [identify("many", Enum.map(clauses, &choice/1))],
        "many"
      )

    assert {:ok, %{decisions: first, more: true}} =
             WorkArchiveService.decisions(work, session, %{"search" => "", "page" => 0})

    assert {:ok, %{decisions: last, more: false}} =
             WorkArchiveService.decisions(work, session, %{"search" => "", "page" => 1})

    assert length(first) == 10
    assert Enum.sort(Enum.map(first ++ last, & &1["statement"])) == clauses
    query = %{"page" => 0, "target" => "character:north"}
    assert {:ok, %{decisions: []}} = WorkArchiveService.decisions(work, session, query)

    assert {:ok, %{decisions: [one]}} =
             WorkArchiveService.decisions(work, session, %{
               "search" => hd(last)["statement"],
               "page" => 0
             })

    assert one == hd(last)
  end

  test "同批取舍有错误时不把剩余项当成单独授权，独立查阅仍返回", %{work: work} do
    good = identify("batch", [choice(hd(@clauses))])
    bad = %{good | id: "bad", arguments: Map.put(good.arguments, "extra", true)}
    read = %{id: "profile", name: "read_archive", arguments: %{"facet" => "profile"}}
    {session, next} = play(work, @text, [good, bad, read], "batch")
    assert [] = visible(work, session)

    assert [
             %{
               call_id: "identify-batch",
               content: %{"error_code" => "incomplete_decision_batch"}
             },
             %{call_id: "bad", content: %{"errors" => [%{"path" => ["extra"]}]}},
             %{call_id: "profile", status: "ok"}
           ] = NovelCommon.RequestIR.Observation.visible_observations(next)
  end

  test "同名两项分开重试成功，对话只留真实决定，工具调用的失败仍可核对", %{work: work} do
    north = "北岸的柳三娘是船娘"
    south = "南岸的柳三娘是掌柜"
    text = north <> "，" <> south <> "。"
    turn = "split"
    invalid = identify(turn, [])
    malformed = %{invalid | id: "broken", arguments: Map.put(invalid.arguments, "items", "[]")}

    attempt =
      identify(turn, [
        put_in(person(text, "柳三娘"), ["subject", "occurrence"], 1),
        person(south <> "。", "柳三娘")
      ])

    retry = %{identify(turn, [person(north, "柳三娘"), person(south, "柳三娘")]) | id: "by-person"}
    parent = self()

    Stub.set_handler(fn ir ->
      seen = for m <- ir.messages, m.role == "tool", b <- m.blocks, do: b

      case Enum.at(seen, -1) do
        nil ->
          {:ok, %{content: "", tool_calls: [malformed]}}

        %{call_id: "broken", content: content} ->
          send(parent, {:rejected, content})
          {:ok, %{content: "", tool_calls: [attempt]}}

        %{call_id: "by-person"} ->
          {:ok, %{content: "两个人分别记下了。", tool_calls: []}}

        _ ->
          {:ok, %{content: "", tool_calls: [retry]}}
      end
    end)

    {:ok, start} = AuthoringAgent.start_turn(%{work_id: work, text: text, turn_id: turn})
    assert_receive {:turn_result, %{"turn_id" => ^turn, "status" => "completed"}}, 5000

    assert_receive {:rejected,
                    %{
                      "error_code" => "invalid_tool_arguments",
                      "errors" => [
                        %{"path" => ["items"], "expected" => "array", "actual_type" => "string"}
                      ]
                    }}

    assert {:ok, view} = WorkSessionService.show(work, start.session_id)

    assert [_, %{turn_result: %{"work_decisions" => rows}}, %{text: "两个人分别记下了。"}] =
             view.transcript

    assert Enum.map(rows, & &1["statement"]) == [north, south]
    assert Enum.all?(rows, &(&1["outcome"] == "committed"))
  end

  test "同一句改口查证重试成功后，对话保留最终回执、其他未决事项和当时的说明", %{work: work} do
    age = "沈砚三十四岁回来"
    {s, _} = play(work, age, [identify("old", [person(age, "沈砚")])], "old")
    [first] = visible(work, s)
    new = "沈砚三十六岁回来"
    extra = "他还在等信"
    turn = "correct"

    revise_item = fn ->
      %{
        "target_ref" => first["decision_ref"],
        "statement" => %{"quote" => new},
        "replace" => "whole"
      }
    end

    partial = put_in(revise_item.(), ["statement", "quote"], "三十七岁")
    attempt = identify(turn, [partial])
    unresolved = identify("record-unknown", [person(extra, "不存在的称呼")])

    verify = %{
      id: "check-current",
      name: "read_author_decisions",
      arguments: %{"view" => "decisions"}
    }

    retry = %{identify(turn, [revise_item.()]) | id: "try-again"}

    Stub.set_handler(fn ir ->
      seen = for m <- ir.messages, m.role == "tool", b <- m.blocks, do: b.call_id

      cond do
        retry.id in seen ->
          {:ok, %{content: "改好了。", tool_calls: []}}

        attempt.id in seen ->
          {:ok, %{content: "", tool_calls: [retry]}}

        verify.id in seen ->
          result =
            ir
            |> NovelCommon.RequestIR.Observation.visible_observations()
            |> Enum.find(&(&1.call_id == unresolved.id))

          assert %{
                   "facts" => [%{"reason" => "missing_person_name"}],
                   "summary" => help
                 } = result.content

          assert is_binary(help) and help != ""
          {:ok, %{content: "", tool_calls: [attempt]}}

        true ->
          {:ok, %{content: "我再核对一下。", tool_calls: [verify, unresolved]}}
      end
    end)

    {:ok, _} =
      AuthoringAgent.start_turn(%{work_id: work, text: new <> "，" <> extra, turn_id: turn})

    assert_receive {:turn_result, %{"turn_id" => ^turn, "status" => "completed"}}, 5000
    assert {:ok, view} = WorkSessionService.show(work, s)

    assert Enum.any?(view.transcript, fn row ->
             row.text == "我再核对一下。" and
               get_in(row.turn_result, ["assistant_message", "presentation"]) == "process"
           end)

    assert Enum.any?(view.transcript, fn row ->
             row.turn_id == turn and row.turn_result["status"] == "completed" and
               is_nil(get_in(row.turn_result, ["assistant_message", "presentation"]))
           end)

    receipts =
      for row <- view.transcript,
          row.turn_id == turn,
          r <- get_in(row.turn_result, ["work_decisions"]) || [],
          do: r

    assert [
             %{"outcome" => "unresolved", "reason" => "missing_person_name"},
             %{"outcome" => "unresolved", "reason" => "invalid_decision_input"},
             %{"outcome" => "committed", "statement" => ^new}
           ] = receipts

    assert [%{"statement" => ^new}] = person_rows(work, s, first["subject"]["ref"])
  end

  test "单项选择不成立时不冒充已记住，也不丢失同轮明确原话", %{work: work} do
    calls = [identify("mixed", [choice(hd(@clauses)), choice("作者没有说过的话")])]
    play(work, @text, calls, "mixed")

    assert_receive {:turn_result,
                    %{
                      "work_decisions" => [
                        %{"outcome" => "committed"},
                        %{"outcome" => "unresolved"}
                      ]
                    }}

    assert WorkDecisionRepo.count(work) == 1
  end

  test "提案依据须来自实际供应的一项，撤销后旧版本失效，其他取舍仍可用", %{work: work} do
    session = decide(work)

    {^session, request} =
      play(
        work,
        "再查一遍",
        [%{id: "again", name: "read_author_decisions", arguments: %{"view" => "decisions"}}],
        "offer"
      )

    rows = visible(work, session)
    item = Enum.find(rows, &(&1["statement"] == hd(@clauses)))

    bind = fn row ->
      selection = %{"observation_ref" => "observation:again", "source_ref" => row["decision_ref"]}

      assert {:ok, [basis]} =
               NovelApplication.CreativeMaterialBasis.bind(work, request, [selection])

      basis
    end

    first = bind.(item)
    last = bind.(Enum.find(rows, &(&1["statement"] == List.last(@clauses))))
    assert :ok = NovelPersistence.CreativeMaterialRepo.verify(work, [first, last])
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work, "decisions", 0, "character:north")
    assert {:ok, %{facts: [fact]}} = WorkArchiveService.read(work, "decisions", 0, first["ref"])
    assert fact["data"]["statement"] == hd(@clauses)

    # Two real chapter-work receipts at one prospective location; only the selected material differs.
    prepare = fn ir ->
      for {name, basis} <- [{"first-design", first}, {"last-design", last}] do
        %{
          id: name,
          name: "prepare_chapter_work",
          arguments: %{
            "target" => 1,
            "design" => %{"summary" => name},
            "used_materials" => [material_source(ir, "again", basis["ref"])]
          }
        }
      end
    end

    {^session, prepared} = play(work, "先整理第一章的写作构思，暂时不写正文。", prepare, "prepare-sources")
    spec = Enum.find(prepared.tools, &(&1.name == "propose_prose"))

    assert spec.input_schema["properties"]["working_design_ref"]["enum"] ==
             ~w(observation:first-design observation:last-design)

    withdraw = List.last(item["available_actions"]) |> Map.put("submission_id", "drop-one")
    assert {:ok, _} = AdoptionService.handle_action(work, session, withdraw)

    assert {:error, :decision_inactive} =
             WorkArchiveService.read(work, "decisions", 0, first["ref"])

    assert {:error, :creative_material_stale} =
             NovelPersistence.CreativeMaterialRepo.verify(work, [first])

    assert :ok = NovelPersistence.CreativeMaterialRepo.verify(work, [last])

    {^session, after_withdrawal} =
      play(
        work,
        "再核一下现在的作者取舍。",
        [%{id: "after-drop", name: "read_author_decisions", arguments: %{"view" => "decisions"}}],
        "after-drop"
      )

    spec = Enum.find(after_withdrawal.tools, &(&1.name == "propose_prose"))

    assert spec.input_schema["properties"]["working_design_ref"]["enum"] == [
             "observation:last-design"
           ]

    # Qualification changed, not the chapter's identity or original working-design receipt.
    receipts = NovelApplication.ChapterWorkBasis.receipts(after_withdrawal)
    assert Map.has_key?(receipts, "observation:first-design")
    assert Map.has_key?(receipts, "observation:last-design")

    assert {:error, :creative_material_stale} =
             NovelApplication.ChapterWork.bind(
               %{
                 "target" => %{"kind" => "opening"},
                 "working_design_ref" => "observation:first-design"
               },
               %{},
               %{work_id: work, actual_request: after_withdrawal}
             )
  end

  defp decision_material(id, ref),
    do: %{"observation_ref" => "observation:" <> id, "source_ref" => ref}

  defp material_source(ir, call, ref) do
    pair = decision_material(call, ref)

    [key] =
      for {key, %{selection: ^pair}} <- NovelApplication.CreativeMaterialBasis.choices(ir),
          do: key

    key
  end

  test "同轮已经提交的决定可直接作为人物材料，历史回执与失败项不授予取材资格", %{work: work} do
    alias NovelApplication.CreativeMaterialBasis
    alias NovelPersistence.{AdoptionRepository, CreativeMaterialRepo}

    statement = "阿禾是卖药人"
    turn = "direct-source"
    source = identify(turn, [person(statement, "阿禾"), choice("并不存在的原话")])
    parent = self()

    Stub.set_handler(fn ir ->
      case ir.messages |> Enum.filter(&(&1.role == "tool")) |> List.last() do
        nil ->
          {:ok, %{content: "", tool_calls: [source]}}

        %{blocks: [%{call_id: "identify-direct-source"} = obs]} ->
          [fact] = Enum.filter(obs.content["facts"], &(&1["active"] == true))
          selection = decision_material(source.id, fact["decision_ref"])
          key = material_source(ir, source.id, fact["decision_ref"])
          targets = NovelApplication.VerbatimTarget.catalog(ir, [], [], nil) |> Map.values()
          identity = fact["subject"]["ref"]

          assert [%{payload: %{"profile_for" => ^identity, "name" => "阿禾"}, materials: [^key]}] =
                   Enum.filter(targets, &(&1.payload["profile_for"] == identity))

          send(parent, {:receipt_basis, ir, selection, key, fact})

          call = %{
            id: "direct-profile",
            name: "propose_existing_character_profile",
            arguments: %{
              "changes" => %{"summary" => "走村卖药。"},
              "character_ref" => fact["subject"]["ref"],
              "used_materials" => [key],
              "request_confirmation" => false
            }
          }

          {:ok, %{content: "", tool_calls: [call]}}

        _ ->
          {:ok, %{content: "小传已经交付。", tool_calls: []}}
      end
    end)

    {:ok, started} = AuthoringAgent.start_turn(%{work_id: work, text: statement, turn_id: turn})
    assert_receive {:turn_result, %{"turn_id" => ^turn, "status" => "completed"}}, 5000
    assert_receive {:receipt_basis, ir, selection, key, fact}
    assert map_size(CreativeMaterialBasis.choices(ir)) == 1

    tool = Enum.find(ir.tools, &(&1.name == "propose_existing_character_profile"))
    assert get_in(tool, [:input_schema, "properties", "used_materials", "items", "enum"]) == [key]
    assert {:ok, [basis]} = CreativeMaterialBasis.bind(work, ir, [selection])
    assert basis["version"] == fact["revision_ref"]
    assert :ok = CreativeMaterialRepo.verify(work, [basis])

    [entry] = Enum.filter(AdoptionRepository.delivery_history(work).deliveries, & &1["pending"])
    assert entry["payload"]["material_basis"] == [basis]
    assert entry["payload"]["profile_for"]["ref"] == fact["subject"]["ref"]

    assert {:ok, %{evidence: [%{available: true, facts: [historical]}]}} =
             AdoptionService.materials(work, entry["artifact_id"])

    assert historical["material_version"] == fact["revision_ref"]
    assert historical["data"]["statement"] == statement

    next_read = %{id: "other", name: "read_author_decisions", arguments: %{"view" => "decisions"}}
    {session, next} = play(work, "再查设定", [next_read], "new-turn")
    assert session == started.session_id
    refute Map.has_key?(CreativeMaterialBasis.choices(next), key)
    assert {:error, _} = CreativeMaterialBasis.bind(work, next, [selection])
    assert map_size(CreativeMaterialBasis.choices(next)) == 1

    assert {:ok, [new_basis]} =
             CreativeMaterialBasis.bind(work, next, [
               decision_material("other", fact["decision_ref"])
             ])

    assert new_basis["version"] == basis["version"]
  end

  defp draft_with_two_decisions(work) do
    alias NovelApplication.CreativeMaterialBasis
    alias NovelPersistence.{AdoptionRepository, DataCase}
    old = "姐姐不上船"
    keep = "信留在弟弟手里"

    {s, _} =
      play(work, old <> "，" <> keep, [identify("plan", [choice(old), choice(keep)])], "plan")

    read = %{id: "plan-read", name: "read_author_decisions", arguments: %{"view" => "decisions"}}

    {^s, request} = play(work, "看看之前说定的事", [read], "read")
    rows = visible(work, s)
    changed = Enum.find(rows, &(&1["statement"] == old))["decision_ref"]
    independent = Enum.find(rows, &(&1["statement"] == keep))["decision_ref"]

    start = "弟弟收好信。\r\n"
    passage = "姐姐留在岸边。"
    tail = "\r\n船离岸三丈，姐姐还站在岸上。"
    sources = Enum.map([changed, independent], &material_source(request, read.id, &1))
    assert {:ok, basis} = CreativeMaterialBasis.bind_used(work, request, sources)

    fixture = DataCase.initial_prose_fixture(work, "渡口", start <> passage <> tail)
    fixture = Map.put(fixture, :source_tool_result_ref, "original")
    DataCase.propose_fixture(work, put_in(fixture.payload["material_basis"], basis))

    [first] =
      Enum.filter(
        AdoptionRepository.delivery_history(work).deliveries,
        & &1["pending"]
      )

    {first, changed, start, passage, tail}
  end

  test "改口后可从原稿只改所选文字，替换同一项的旧依据，保留另一项和两次来源", %{work: work} do
    alias NovelPersistence.AdoptionRepository

    {first, changed, start, passage, tail} = draft_with_two_decisions(work)
    read = %{id: "before", name: "read_author_decisions", arguments: %{"view" => "decisions"}}
    [prior, untouched] = first["payload"]["material_basis"]
    ref = "artifact:" <> first["artifact_id"]
    {:ok, fresh} = WorkSessionService.create(work)
    new = "姐姐决定和弟弟同船"
    replacement = "姐姐踩上跳板，跟他上了船。"

    review = %{
      "candidate_ref" => ref,
      "source_turn_ref" => first["source_turn_ref"],
      "read_only" => false,
      "byte_range" => [byte_size(start), byte_size(start <> passage)]
    }

    change = %{
      "target_ref" => changed,
      "statement" => %{"quote" => new},
      "replace" => "whole"
    }

    submit = fn id, sources ->
      %{
        id: id,
        name: "propose_prose",
        arguments: %{
          "mode" => "replace_selection",
          "purpose" => "deliver",
          "request_confirmation" => false,
          "body" => replacement,
          "used_materials" => sources
        }
      }
    end

    parent = self()

    Stub.set_handler(fn ir ->
      result = ir.messages |> Enum.filter(&(&1.role == "tool")) |> List.last()

      case result && List.last(result.blocks) do
        nil ->
          base = %{id: "base", name: "read_delivery", arguments: %{"artifact_ref" => ref}}
          {:ok, %{content: "", tool_calls: [read, base]}}

        %{call_id: "base"} ->
          {:ok, %{content: "", tool_calls: [identify("switch", [change])]}}

        %{call_id: "identify-switch"} ->
          {:ok, %{content: "", tool_calls: [submit.("omitted", [])]}}

        %{call_id: "omitted", content: content} ->
          send(parent, {:recheck, content["error_code"]})
          {:ok, %{content: "", tool_calls: [%{read | id: "after"}]}}

        %{call_id: "after"} ->
          source = material_source(ir, "after", changed)
          {:ok, %{content: "", tool_calls: [submit.("revised", [source])]}}

        %{call_id: "revised"} ->
          {:ok, %{content: "", tool_calls: [Stub.chapter_review("check-revised")]}}

        %{call_id: "check-revised"} ->
          {:ok, %{content: "已交出按新决定修订的版本。", tool_calls: []}}
      end
    end)

    assert {:ok, _} =
             AuthoringAgent.start_turn(%{
               work_id: work,
               session_id: fresh.id,
               text: new <> "，只改我选的这句。",
               turn_id: "switch",
               material: review
             })

    assert_receive {:turn_result, %{"turn_id" => "switch", "status" => "completed"}}, 5000
    assert_receive {:recheck, "creative_material_stale"}

    [revised, original] =
      Enum.filter(
        AdoptionRepository.delivery_history(work).deliveries,
        & &1["pending"]
      )

    assert original["payload"] == first["payload"]
    assert original["artifact_id"] == first["artifact_id"]
    refute Enum.any?(original["eligible_effects"], &(&1["action_type"] == "accept"))

    assert original["discussion_reason"] == "work_decision_changed"

    assert revised["revision_source"]["artifact_ref"] == ref
    assert revised["payload"]["body"] == start <> replacement <> tail
    actual = revised["payload"]["material_basis"]
    assert length(actual) == 2 and untouched in actual
    assert untouched["source_session_id"] == first["source_session_id"]
    updated = WorkDecisionRepo.find(work, changed)
    assert updated.previous == prior["version"] and updated.statement == new

    assert Enum.find(actual, &(&1["ref"] == changed))
           |> Map.take(~w(version source_session_id observation_refs)) ==
             %{
               "version" => updated.version,
               "source_session_id" => fresh.id,
               "observation_refs" => ["observation:after"]
             }

    assert Enum.any?(revised["eligible_effects"], &(&1["action_type"] == "accept"))
  end

  test "作者撤销旧取舍后仍可从旧稿交付新写法，不能恢复已撤销的约束或丢掉独立依据", %{work: work} do
    alias NovelPersistence.AdoptionRepository
    {first, changed, _, _, _} = draft_with_two_decisions(work)
    session = first["source_session_id"]
    [_, independent] = first["payload"]["material_basis"]
    item = Enum.find(visible(work, session), &(&1["decision_ref"] == changed))
    withdraw = List.last(item["available_actions"]) |> Map.put("submission_id", "retract")
    assert {:ok, _} = AdoptionService.handle_action(work, session, withdraw)
    ref = "artifact:" <> first["artifact_id"]

    reader = %{
      name: "read_delivery",
      id: "review-retracted",
      arguments: %{"artifact_ref" => ref}
    }

    args = %{
      "mode" => "replace_candidate",
      "purpose" => "deliver",
      "request_confirmation" => false,
      "candidate_ref" => ref,
      "candidate_base_hash" => NovelDomain.ProseCandidate.body_hash(first["payload"]["body"]),
      "body" => "弟弟把信收在手里。水面起了雾。",
      "used_materials" => []
    }

    rewrite = %{name: "propose_prose", id: "rewrite", arguments: args}
    parent = self()

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "read-historical-basis" in ids ->
          observed = NovelCommon.RequestIR.Observation.usable_observations(ir)

          send(
            parent,
            {:historical_basis, Enum.find(observed, &(&1.call_id == "read-historical-basis"))}
          )

          {:ok, %{content: "原稿保留。", tool_calls: []}}

        "read-revision-source" in ids ->
          send(
            parent,
            {:revision_source,
             Enum.find(
               NovelCommon.RequestIR.Observation.usable_observations(ir),
               &(&1.call_id == "read-revision-source")
             )}
          )

          [receipt] = NovelApplication.SessionHistory.current_goal_proposals(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "read-historical-basis",
                 name: "read_delivery",
                 arguments: %{"artifact_ref" => receipt.artifact_ref, "view" => "sources"}
               }
             ]
           }}

        "review-rewrite" in ids ->
          [receipt] = NovelApplication.SessionHistory.current_goal_proposals(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "read-revision-source",
                 name: "read_delivery",
                 arguments: %{"artifact_ref" => receipt.artifact_ref}
               }
             ]
           }}

        rewrite.id in ids ->
          {:ok, %{content: "", tool_calls: [Stub.chapter_review("review-rewrite")]}}

        reader.id in ids ->
          {:ok, %{content: "", tool_calls: [rewrite]}}

        "find-original" in ids ->
          {:ok, %{content: "", tool_calls: [reader]}}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "find-original", name: "search_deliveries", arguments: %{"query" => "姐姐"}}
             ]
           }}
      end
    end)

    assert {:ok, _} =
             AuthoringAgent.start_turn(%{work_id: work, text: "先不写姐姐，再交一稿", turn_id: "rewrite"})

    assert_receive {:turn_result, %{"turn_id" => "rewrite", "status" => "completed"}}, 5000

    [revised, original] =
      Enum.filter(
        AdoptionRepository.delivery_history(work).deliveries,
        & &1["pending"]
      )

    assert revised["revision_source"]["artifact_ref"] == ref
    assert revised["payload"]["material_basis"] == [independent]
    assert original["payload"] == first["payload"]

    assert_receive {:revision_source, %{status: "ok"} = read}, 5000
    assert_receive {:historical_basis, %{status: "partial"} = material}, 5000
    assert [%{"data" => %{"material_basis" => [^independent]}}] = material.content["facts"]

    assert material.omissions == [
             %{"reason" => "inherited_vs_new_selection_not_separately_recorded"}
           ]

    assert material.source_refs == [] and NovelApplication.MaterialSource.key(material) == nil
    refute Map.has_key?(material.content, "segments")

    assert read.content["revision_source"] == revised["revision_source"]
    refute Map.has_key?(read.content, "discussion_source")
    refute Enum.any?(original["eligible_effects"], &(&1["action_type"] == "accept"))
    assert WorkDecisionRepo.find(work, changed) == nil
  end

  test "已用取舍变化时旧稿可重议，未采用这条的稿件仍可选择", %{work: work} do
    session = decide(work)

    {^session, _} =
      play(
        work,
        "先核对",
        [
          %{
            id: "read-for-two",
            name: "read_author_decisions",
            arguments: %{"view" => "decisions"}
          }
        ],
        "lookup-two"
      )

    item = Enum.find(visible(work, session), &(&1["statement"] == hd(@clauses)))

    calls = fn ir ->
      used = [material_source(ir, "read-for-two", item["decision_ref"])]

      for {name, materials} <- [{"沈怀舟", used}, {"周先生", []}] do
        args = %{
          "changes" => %{"name" => name, "summary" => "渡口的故人"},
          "used_materials" => materials,
          "request_confirmation" => false
        }

        %{id: "create-" <> name, name: "propose_new_character", arguments: args}
      end
    end

    play(work, "请给两份小传", calls, "two")

    pending = fn name ->
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work).deliveries,
        & &1["pending"]
      )
      |> Enum.find(&(get_in(&1, ["payload", "name"]) == name))
    end

    can_accept = fn entry ->
      Enum.find(entry["eligible_effects"], &(&1["action_type"] == "accept"))
    end

    old = pending.("沈怀舟")
    accept = can_accept.(old)
    assert accept

    adjust =
      hd(item["available_actions"])
      |> Map.merge(%{"submission_id" => "father-new", "text" => "沈怀舟的立场留白"})

    assert {:ok, _} = AdoptionService.handle_action(work, session, adjust)
    current = pending.("沈怀舟")
    refute can_accept.(current)
    assert current["artifact_id"] == old["artifact_id"]
    assert can_accept.(pending.("周先生"))

    assert {:error, :adoption_action_unavailable} =
             AdoptionService.handle_action(work, session, accept)

    assert current["discussion_reason"] == "work_decision_changed"
    assert Enum.map(current["eligible_effects"], & &1["action_type"]) == ["discard"]

    assert {:ok, original} =
             NovelPersistence.AdoptionRepository.delivery_original(work, old["artifact_id"])

    assert original["payload"] == old["payload"]

    assert WorkArchiveService.characters(work) == []
  end

  defp assert_delivery(work, text, expected) do
    parent = self()

    Stub.set_handler(fn ir ->
      send(parent, {:supplied, ir.messages})
      {:ok, %{content: "只核对。", tool_calls: []}}
    end)

    assert {:ok, _} = run_read(work, text)
    assert_receive {:supplied, messages}

    decisions =
      for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => facts}}]} <-
            messages,
          %{"material_kind" => "work_decision"} = decision <- facts,
          do: decision

    assert %{"operation" => op} = fact = List.last(decisions)
    assert op == if(is_nil(expected), do: "withdraw", else: "adjust")
    refute Map.has_key?(fact, "statement")
    assert fact["reread"]["tool"] == "read_author_decisions"

    if op == "adjust" do
      assert fact["reread"]["arguments"]["target_ref"] == fact["target_ref"]
    else
      assert fact["reread"]["arguments"]["view"] == "decisions"
    end
  end

  defp run_read(work, text) do
    {:ok, start} = AuthoringAgent.start_turn(%{work_id: work, text: text})
    id = start.turn_id
    assert_receive {:turn_result, %{"turn_id" => ^id, "status" => "completed"}}, 5000
    {:ok, start}
  end

  defp visible(work, session) do
    {:ok, %{decisions: rows}} =
      WorkArchiveService.decisions(work, session, %{"page" => 0, "search" => ""})

    rows
  end

  test "改口、撤销与旧窗口重试只影响原决定", %{work: work} do
    session = decide(work)
    rows = visible(work, session)
    age = Enum.find(rows, &(&1["statement"] == List.last(@clauses)))
    [adjust, stale] = age["available_actions"]
    edit = Map.merge(adjust, %{"submission_id" => "edit1", "text" => "柳三娘四十七岁"})
    assert {:error, :not_found} = WorkArchiveService.decision_receipt(work, session, "edit1")

    assert {:ok, %{duplicate: false, receipt_id: original}} =
             AdoptionService.handle_action(work, session, edit)

    assert {:error, :work_decision_changed} =
             AdoptionService.handle_action(
               work,
               session,
               Map.put(stale, "submission_id", "withdraw-old")
             )

    assert_delivery(work, "核对当前年龄。", edit["text"])
    current = Enum.find(visible(work, session), &(&1["statement"] == edit["text"]))
    withdraw = List.last(current["available_actions"]) |> Map.put("submission_id", "undo")
    assert {:ok, %{duplicate: false}} = AdoptionService.handle_action(work, session, withdraw)

    assert {:ok, %{duplicate: true, receipt_id: ^original, current: nil}} =
             WorkArchiveService.decision_receipt(work, session, "edit1")

    assert {:error, :submission_conflict} = AdoptionService.handle_action(work, session, edit)
    assert {:error, :not_found} = WorkArchiveService.decision_receipt(work, "another", "edit1")
    assert_delivery(work, "还要按刚才的年龄写吗？", nil)

    assert Enum.sort(Enum.map(visible(work, session), & &1["statement"])) ==
             Enum.sort(Enum.take(@clauses, 2))
  end

  test "暂缓入口仅提供本次原话与范围，未开放的原题依据被拒绝", %{work: work} do
    topic = "船家有没有答应改期，稍后再决定。"
    parent = self()

    good = %{
      id: "hold",
      name: "defer_author_choice",
      arguments: %{
        "items" => [%{"statement" => %{"quote" => topic}, "scope" => %{"kind" => "work"}}]
      }
    }

    {s, _} =
      play(
        work,
        topic,
        fn ir ->
          send(parent, {:defer_spec, Enum.find(ir.tools, &(&1.name == "defer_author_choice"))})
          [good]
        end,
        "defer-shape"
      )

    assert_receive {:defer_spec, spec}
    assert spec
    refute Map.has_key?(spec.input_schema["properties"], "author_content_source_ref")

    assert Enum.sort(Map.keys(spec.input_schema["properties"]["items"]["items"]["properties"])) ==
             ["scope", "statement"]

    assert [%{statement: ^topic}] = WorkDecisionRepo.deferred(work)

    other = "这条没说过。"

    bad = %{
      id: "hold-bad",
      name: "defer_author_choice",
      arguments: %{
        "items" => [%{"statement" => %{"quote" => other}, "question_ref" => "question:whatever"}]
      }
    }

    play(work, other, [bad], "defer-bad")
    assert [%{statement: ^topic}] = WorkDecisionRepo.deferred(work)
    assert visible(work, s) == []
  end

  test "撤下暂缓事项只撤指定的未决项，不替作者作答", %{work: work} do
    first = "船家有没有答应改期，稍后再决定。"
    second = "信要不要现在寄，以后再定。"
    hold = fn text -> Map.put(choice(text), "operation", "defer") end

    {s, _} =
      play(work, first <> second, [identify("start", [hold.(first), hold.(second)])], "start")

    deferred = WorkDecisionRepo.deferred(work)
    one = Enum.find(deferred, &(&1.statement == first))
    two = Enum.find(deferred, &(&1.statement == second))
    assert one != nil and two != nil and one.ref != two.ref

    play(
      work,
      "查一下暂缓事项",
      [%{id: "later-read", name: "read_author_decisions", arguments: %{"view" => "later"}}],
      "later-read"
    )

    text = "信的事不用再留着了。"
    item = %{"statement" => %{"quote" => text}, "later_refs" => [two.ref]}

    play(work, text, [identify("withdraw-later", [item])], "withdraw-later")
    assert [%{ref: ref}] = WorkDecisionRepo.deferred(work)
    assert ref == one.ref
    assert visible(work, s) == []
  end

  test "同一句原话撤下多项暂缓时只选一次原话", %{work: work} do
    first = "船家有没有答应改期，稍后再决定。"
    second = "信要不要现在寄，以后再定。"
    hold = fn text -> Map.put(choice(text), "operation", "defer") end

    play(work, first <> second, [identify("start", [hold.(first), hold.(second)])], "start")
    deferred = WorkDecisionRepo.deferred(work)
    assert length(deferred) == 2

    play(
      work,
      "查一下暂缓事项",
      [%{id: "later-read", name: "read_author_decisions", arguments: %{"view" => "later"}}],
      "later-read"
    )

    text = "这两件都别留了。"
    refs = Enum.map(deferred, & &1.ref)
    item = %{"statement" => %{"quote" => text}, "later_refs" => refs}

    play(work, text, [identify("withdraw-both", [item])], "withdraw-both")
    assert WorkDecisionRepo.deferred(work) == []
  end

  test "调整暂缓事项的再谈时机保留原问题并写回当前时机", %{work: work} do
    topic = "船家有没有答应改期，稍后再决定。"
    hold = Map.put(choice(topic), "operation", "defer")
    play(work, topic, [identify("start", [hold])], "start")
    [pending] = WorkDecisionRepo.deferred(work)

    play(
      work,
      "查一下暂缓事项",
      [%{id: "later-read", name: "read_author_decisions", arguments: %{"view" => "later"}}],
      "later-read"
    )

    text = "别在返乡时问，改到母亲去世后再谈。"
    item = %{"timing" => %{"quote" => "改到母亲去世后再谈"}, "later_refs" => [pending.ref]}

    play(work, text, [identify("retime", [item])], "retime")
    [current] = WorkDecisionRepo.deferred(work)
    assert current.ref == pending.ref
    assert current.version != pending.version
    assert current.previous == pending.version
    assert current.statement == topic
    assert current.source["timing"] == "改到母亲去世后再谈"
    assert NovelDomain.WorkDecision.later_entry(current)["data"]["timing"] == "改到母亲去世后再谈"

    {_s, next} =
      play(
        work,
        "再查一下暂缓事项",
        [%{id: "later-read-2", name: "read_author_decisions", arguments: %{"view" => "later"}}],
        "later-read-2"
      )

    facts =
      for obs <- NovelCommon.RequestIR.Observation.usable_observations(next),
          fact <- NovelApplication.AuthorDecisionRead.facts(obs, "later"),
          do: fact

    assert [
             %{
               "ref" => ref,
               "revision_ref" => version,
               "data" => %{"statement" => ^topic, "timing" => "改到母亲去世后再谈"}
             }
           ] = facts

    assert ref == pending.ref and version == current.version
  end

  test "同一句约定明确覆盖多项暂缓时一起更新时机", %{work: work} do
    first = "船家有没有答应改期，稍后再决定。"
    second = "信要不要现在寄，以后再定。"
    hold = fn text -> Map.put(choice(text), "operation", "defer") end
    play(work, first <> second, [identify("start", [hold.(first), hold.(second)])], "start")
    [one, two] = WorkDecisionRepo.deferred(work)

    play(
      work,
      "查一下暂缓事项",
      [%{id: "later-read", name: "read_author_decisions", arguments: %{"view" => "later"}}],
      "later-read"
    )

    text = "这两件都改到回城以后再谈。"
    item = %{"timing" => %{"quote" => "回城以后再谈"}, "later_refs" => [one.ref, two.ref]}

    play(work, text, [identify("retime", [item])], "retime")
    current = WorkDecisionRepo.deferred(work)
    assert length(current) == 2
    assert Enum.all?(current, &(&1.source["timing"] == "回城以后再谈"))
    assert Enum.sort(Enum.map(current, & &1.ref)) == Enum.sort([one.ref, two.ref])
  end

  test "重提原事项的普通题随主输入原位换题时保留来源与等待", %{work: work} do
    alias NovelCommon.RequestIR
    topic = "她要不要返场，之后再定。"

    play(
      work,
      topic,
      [identify("encore-hold", [Map.put(choice(topic), "operation", "defer")])],
      "encore-hold"
    )

    [%{ref: ref}] = WorkDecisionRepo.deferred(work)
    {:ok, session} = WorkSessionService.create(work)
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, &{&1 + 1, &1 + 1}) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "lookup", name: "read_author_decisions", arguments: %{"view" => "later"}}
             ]
           }}

        2 ->
          send(parent, {:read, ir})

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "encore-ask",
                 name: "ask_author",
                 arguments: %{
                   "question" => "她还要返场吗？",
                   "later_ref" => ref,
                   "after_answer" => "continue",
                   "replies" => [%{"answer" => "返场。"}, %{"answer" => "不返场。"}]
                 }
               }
             ]
           }}

        3 ->
          send(parent, {:replace_request, ir})

          [old_ref] =
            Enum.find(ir.tools, &(&1.name == "ask_author")).input_schema["properties"][
              "replace_question_ref"
            ]["enum"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "encore-replace",
                 name: "ask_author",
                 arguments: %{
                   "replace_question_ref" => old_ref,
                   "question" => "她嗓子哑了。这次还返场吗？",
                   "replies" => [%{"answer" => "带病返场。"}, %{"answer" => "不返场。"}]
                 }
               }
             ]
           }}

        _ ->
          send(parent, {:after, ir})
          {:ok, %{content: "她扶着幕布又唱了一首。", tool_calls: []}}
      end
    end)

    {:ok, run} =
      AuthoringAgent.start_turn(%{
        work_id: work,
        session_id: session.id,
        text: "写谢幕到散场，她到底有没有返场？"
      })

    scope = {work, session.id}
    assert_receive {:read, _}, 3000
    assert_receive {:turn_result, %{"author_question" => old}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert old["later_ref"] == ref
    assert old["later_statement"] == topic

    assert {:ok, %{goal_version: 1}} =
             AuthoringAgent.steer(
               run.run_id,
               %{turn_id: "hoarse", text: "她其实嗓子哑了。", expected_goal_version: 1},
               scope
             )

    assert_receive {:replace_request, replace_request}, 3000
    ask = Enum.find(replace_request.tools, &(&1.name == "ask_author"))
    assert ask.input_schema["properties"]["replace_question_ref"]["enum"] == [old["question_ref"]]

    assert_receive {:turn_result, %{"author_question" => replaced}}, 3000
    assert replaced["question_ref"] != old["question_ref"]
    assert replaced["question"] == "她嗓子哑了。这次还返场吗？"
    assert replaced["later_ref"] == ref
    assert replaced["later_statement"] == topic
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    {owner, _} = AuthoringAgent.runtime_owner(scope)
    %{state: state} = AuthoringAgent.runtime_snapshot(owner)
    assert state["open_question_refs"] == [replaced["question_ref"]]
    assert state["waiting_question_refs"] == [replaced["question_ref"]]

    assert {:ok, _} = submit_answer(run, replaced, "带病返场。", "comeback", scope)
    assert_receive {:after, after_ir}, 3000

    assert %{
             content: %{
               "tool" => "ask_author",
               "question_ref" => new_ref,
               "replaced_question_ref" => old_ref,
               "after_answer" => "continue",
               "wait" => "awaiting_author",
               "later_ref" => ^ref
             }
           } =
             Enum.find(
               RequestIR.Observation.visible_observations(after_ir),
               &(&1.call_id == "encore-replace")
             )

    assert new_ref == replaced["question_ref"]
    assert old_ref == old["question_ref"]
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
  end
end
