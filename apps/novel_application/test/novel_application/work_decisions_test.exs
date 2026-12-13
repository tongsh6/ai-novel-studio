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
    %{
      name: "identify_author_decisions",
      id: "identify-" <> turn,
      arguments: %{"author_content_source_ref" => "author_input:" <> turn, "items" => items}
    }
  end

  defp choice(statement),
    do: %{
      "operation" => "record",
      "statement" => %{"quote" => statement},
      "scope" => %{"kind" => "work"}
    }

  defp person(statement, name) do
    Map.put(choice(statement), "subject", %{"person_name" => name})
  end

  defp person_rows(work, session, name) do
    {:ok, %{decisions: rows}} =
      WorkArchiveService.decisions(work, session, %{"page" => 0, "person_name" => name})

    rows
  end

  test "开写前对话设定能按人找回，不建人物或增加待选；同句未定物件不能变成人", %{work: work} do
    age = "沈砚十六岁离家，三十四岁回来"
    mail = "他一直给父亲寄信。"
    plot = "北坡的事先留白。"
    text = age <> "。" <> mail <> plot <> "至于他是不是捕快，聊聊再定。"
    entries = [person(age, "沈砚"), person(mail, "沈砚"), choice(plot)]
    {session, _} = play(work, text, [identify("before", entries)], "before")
    assert {:ok, view} = WorkSessionService.show(work, session)
    assert view.inbox_pending_adoptions == [] and view.inbox_current_decision_count == 0

    assert %{profiles: [], settings: [%{name: "沈砚", count: 2}]} =
             WorkArchiveService.character_directory(work)

    assert WorkArchiveService.characters(work) == []
    rows = person_rows(work, session, "沈砚")
    assert Enum.sort(Enum.map(rows, & &1["statement"])) == Enum.sort([age, mail])
    assert Enum.all?(rows, &(&1["subject"] == %{"kind" => "character", "name" => "沈砚"}))
    assert person_rows(work, session, "沈") == []

    assert {:ok, %{decisions: matches}} =
             WorkArchiveService.decisions(work, session, %{"page" => 0, "search" => "沈砚"})

    assert length(matches) == 2
    assert {:ok, original} = WorkArchiveService.decision_source(work, hd(rows)["revision_ref"])
    assert original == text
    {:ok, fresh} = WorkSessionService.create(work)
    assert person_rows(work, fresh.id, "沈砚") == rows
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

    assert Enum.map(named, & &1["decision_ref"]) == Enum.map(rows, & &1["decision_ref"])
    assert Enum.all?(named, &(&1["available_actions"] == []))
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
        [%{name: "read_archive", id: "verify-age", arguments: %{"facet" => "decisions"}}],
        "verify-age"
      )

    target = %{
      "observation_ref" => "observation:verify-age",
      "source_ref" => first["decision_ref"]
    }

    other = "柳三娘回乡时改为四十七岁"
    different = Map.merge(person(other, "柳三娘"), %{"operation" => "adjust", "target" => target})
    {^s, _} = play(work, other, [identify("other-person", [different])], "other-person")
    assert person_rows(work, s, "沈砚") == [first]
    assert person_rows(work, s, "柳三娘") == []
    updated = "回乡时改为三十六岁"
    letter = "他寄过信。"
    change = Map.merge(choice(updated), %{"operation" => "adjust", "target" => target})
    add = Map.put(choice(letter), "subject", target)
    {^s, _} = play(work, updated <> "。" <> letter, [identify("change", [change, add])], "change")
    rows = person_rows(work, s, "沈砚")
    assert Enum.sort(Enum.map(rows, & &1["statement"])) == Enum.sort([updated, letter])
    revised = Enum.find(rows, &(&1["statement"] == updated))
    assert revised["decision_ref"] == first["decision_ref"]
    refute revised["revision_ref"] == first["revision_ref"]

    for row <- rows do
      withdraw =
        List.last(row["available_actions"]) |> Map.put("submission_id", row["revision_ref"])

      assert {:ok, %{duplicate: false}} = AdoptionService.handle_action(work, s, withdraw)
      assert {:ok, %{duplicate: true}} = AdoptionService.handle_action(work, s, withdraw)
    end

    assert WorkArchiveService.character_directory(work).settings == []
    assert person_rows(work, s, "沈砚") == []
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
        [%{id: "people", name: "read_archive", arguments: %{"facet" => "characters"}}],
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
        [%{id: "ages", name: "read_archive", arguments: %{"facet" => "decisions"}}],
        "ages"
      )

    updated = "她改成四十六岁"

    change =
      Map.merge(choice(updated), %{
        "operation" => "adjust",
        "target" => %{"observation_ref" => "observation:ages", "source_ref" => ref}
      })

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
    visible_receipts = Enum.map(receipts, &Map.delete(&1, "selection_refs"))

    assert [%{content: %{"facts" => ^visible_receipts}}] =
             NovelCommon.RequestIR.usable_observations(next)

    session
  end

  test "原话中的三项逐项进入同书新会话，不建小传或待采纳项", %{work: work} do
    session = decide(work)
    assert {:ok, original} = WorkSessionService.show(work, session)
    assert original.inbox_pending_adoptions == []
    assert WorkArchiveService.characters(work) == []
    {:ok, fresh} = WorkSessionService.create(work)

    {new_session, next} =
      play(
        work,
        "父亲如何写？",
        [%{id: "lookup", name: "read_archive", arguments: %{"facet" => "decisions"}}],
        "new"
      )

    assert fresh.id == new_session and new_session != session

    [obs] =
      NovelCommon.RequestIR.usable_observations(next)
      |> Enum.filter(&(&1.content["facet"] == "decisions"))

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

  test "同一句改口查证重试成功后，对话保留最终回执、其他未决事项和当时的说明", %{work: work} do
    age = "沈砚三十四岁回来"
    {s, _} = play(work, age, [identify("old", [person(age, "沈砚")])], "old")
    [first] = visible(work, s)
    new = "沈砚三十六岁回来"
    extra = "他还在等信"
    turn = "correct"

    adjust = fn observation ->
      Map.merge(choice(new), %{
        "operation" => "adjust",
        "target" => %{
          "observation_ref" => "observation:" <> observation,
          "source_ref" => first["decision_ref"]
        }
      })
    end

    partial = put_in(adjust.("identify-old"), ["statement", "quote"], "三十六岁")
    attempt = identify(turn, [partial, person(extra, "不存在的称呼")])
    verify = %{id: "check-current", name: "read_archive", arguments: %{"facet" => "decisions"}}
    retry = %{identify(turn, [adjust.(verify.id)]) | id: "try-again"}

    Stub.set_handler(fn ir ->
      seen = for m <- ir.messages, m.role == "tool", b <- m.blocks, do: b.call_id

      cond do
        retry.id in seen -> {:ok, %{content: "改好了。", tool_calls: []}}
        verify.id in seen -> {:ok, %{content: "", tool_calls: [retry]}}
        attempt.id in seen -> {:ok, %{content: "", tool_calls: [verify]}}
        true -> {:ok, %{content: "我再核对一下。", tool_calls: [attempt]}}
      end
    end)

    {:ok, _} =
      AuthoringAgent.start_turn(%{work_id: work, text: new <> "，" <> extra, turn_id: turn})

    assert_receive {:turn_result, %{"turn_id" => ^turn, "status" => "completed"}}, 5000
    assert {:ok, view} = WorkSessionService.show(work, s)
    assert Enum.any?(view.transcript, &(&1.text == "我再核对一下。"))

    receipts =
      for row <- view.transcript,
          row.turn_id == turn,
          r <- get_in(row.turn_result, ["work_decisions"]) || [],
          do: r

    assert [
             %{"outcome" => "unresolved", "reason" => "invalid_decision_input"},
             %{"outcome" => "committed", "statement" => ^new}
           ] = receipts

    assert [%{"statement" => ^new}] = person_rows(work, s, "沈砚")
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
        [%{id: "again", name: "read_archive", arguments: %{"facet" => "decisions"}}],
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
    withdraw = List.last(item["available_actions"]) |> Map.put("submission_id", "drop-one")
    assert {:ok, _} = AdoptionService.handle_action(work, session, withdraw)

    assert {:error, :decision_inactive} =
             WorkArchiveService.read(work, "decisions", 0, first["ref"])

    assert {:error, :creative_material_stale} =
             NovelPersistence.CreativeMaterialRepo.verify(work, [first])

    assert :ok = NovelPersistence.CreativeMaterialRepo.verify(work, [last])
  end

  test "已用取舍变化时旧稿可重议，未采用这条的稿件仍可选择", %{work: work} do
    session = decide(work)

    {^session, _} =
      play(
        work,
        "先核对",
        [%{id: "read-for-two", name: "read_archive", arguments: %{"facet" => "decisions"}}],
        "lookup-two"
      )

    item = Enum.find(visible(work, session), &(&1["statement"] == hd(@clauses)))

    used = [
      %{"source_ref" => item["decision_ref"], "observation_ref" => "observation:read-for-two"}
    ]

    calls =
      for {name, materials} <- [{"沈怀舟", used}, {"周先生", []}] do
        %{
          id: "create-" <> name,
          name: "propose_character",
          arguments: %{"name" => name, "summary" => "渡口的故人", "used_materials" => materials}
        }
      end

    play(work, "请给两份小传", calls, "two")

    pending = fn name ->
      NovelPersistence.AdoptionRepository.inbox(work).pending_adoptions
      |> Enum.find(&(get_in(&1, ["payload", "name"]) == name))
    end

    can_accept = fn entry ->
      Enum.find(entry["available_actions"], &(&1["action_type"] == "accept"))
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

    discuss = Enum.find(current["available_actions"], &(&1["action_type"] == "discuss_candidate"))
    assert discuss["discussion_reason"] == "work_decision_changed"

    assert {:ok, %{action_status: "discussion_required"}} =
             AdoptionService.handle_action(work, session, discuss)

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
    assert fact["reread"]["tool"] == "read_archive"
    assert fact["reread"]["arguments"]["facet"] == "decisions"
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
    assert {:ok, %{duplicate: false}} = AdoptionService.handle_action(work, session, edit)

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
    assert {:ok, %{duplicate: true}} = AdoptionService.handle_action(work, session, edit)
    assert {:ok, %{duplicate: true}} = AdoptionService.handle_action(work, session, withdraw)
    assert_delivery(work, "还要按刚才的年龄写吗？", nil)

    assert Enum.sort(Enum.map(visible(work, session), & &1["statement"])) ==
             Enum.sort(Enum.take(@clauses, 2))
  end
end
