defmodule NovelApplication.OutlineIntegrationTest do
  use ExUnit.Case, async: false

  import Ecto.Query
  import NovelPersistence.DataCase, only: [adopt_fixture: 2, delivery_decision_fixture: 3]
  alias Ecto.Adapters.SQL.Sandbox
  alias NovelPersistence.Repo

  alias NovelApplication.{AgentTools, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelDomain.Outline
  alias NovelFoundation.ID

  alias NovelPersistence.{
    AdoptionRepository,
    InteractionRepo,
    ReadingProjectionRepo,
    WorkArchiveRepo,
    WorkRepo,
    WorkSessionRepo
  }

  alias NovelPersistence.Schemas.{
    Chapter,
    ChapterSlot,
    Draft,
    Interaction,
    Scene,
    SceneSlot,
    Volume,
    VolumeSlot,
    Work,
    WorkSession
  }

  setup tags do
    independent =
      tags[:independent_transaction] == true and
        NovelPersistence.TestDatabaseResource.independent_transactions?()

    owner = Sandbox.start_owner!(Repo, shared: true, sandbox: not independent)
    on_exit(fn -> Sandbox.stop_owner(owner) end)
    {:ok, work} = WorkRepo.create(%{title: "B93 · 短事务合成验收"})

    # Independent transaction tests need committed fixtures and post-failure
    # reads, rather than an outer Sandbox transaction masking the rollback.
    if independent do
      on_exit(fn ->
        Repo.query!("DROP TRIGGER IF EXISTS b93_reject_outline_decision")
        Repo.delete_all(from(i in Interaction, where: i.work_id == ^work.id))

        for schema <- [
              SceneSlot,
              ChapterSlot,
              VolumeSlot,
              Draft,
              Scene,
              Chapter,
              Volume,
              WorkSession
            ] do
          Repo.delete_all(from(x in schema, where: x.work_id == ^work.id))
        end

        Repo.delete_all(from(w in Work, where: w.id == ^work.id))
      end)
    end

    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)
    %{work: work, session: session}
  end

  defp propose(work, session, name, args, request) do
    args =
      if name in ~w(propose_outline propose_structure),
        do: Map.put_new(args, "request_confirmation", false),
        else: args

    AgentTools.execute(name, args, ID.unique("call"), %{
      work_id: work.id,
      session_id: session.id,
      turn_id: if(request, do: request.run[:parent_turn_ref], else: ID.unique("turn")),
      actual_request: request
    })
  end

  defp approve_prose(work, session, action) do
    approve = delivery_decision_fixture(work.id, session.id, action)
    approve.()
  end

  defp accept(work, session, result) do
    assert result.observation.status == "ok"
    assert is_map(result.artifact)
    action = persist(work, session, result.artifact)

    decide = delivery_decision_fixture(work.id, session.id, action)
    assert {:ok, %{"action_status" => "adopted"} = receipt} = decide.()

    {receipt, decide}
  end

  defp toc_chapters(work) do
    work.id |> ReadingProjectionRepo.toc() |> Map.fetch!(:volumes) |> Enum.flat_map(& &1.chapters)
  end

  defp create_ops(kind, owner, key, title, position \\ %{"kind" => "last"}) do
    [
      %{
        "op" => "reserve",
        "kind" => kind,
        "owner_ref" => owner,
        "position" => position,
        "as" => key <> "-slot"
      },
      %{
        "op" => "create_attach",
        "kind" => kind,
        "slot_ref" => "local:" <> key <> "-slot",
        "as" => key,
        "object" => %{"title" => title}
      }
    ]
  end

  defp seed_outline(work, session, volumes) do
    {ops, designs} =
      Enum.with_index(volumes, 1)
      |> Enum.reduce({[], []}, fn {{title, chapters}, i}, {ops, designs} ->
        volume = "v#{i}"
        chapter_specs = Enum.with_index(chapters, 1)

        chapter_ops =
          Enum.flat_map(chapter_specs, fn {name, n} ->
            create_ops("chapter", "local:" <> volume, "#{volume}-c#{n}", name)
          end)

        chapter_designs =
          Enum.map(chapter_specs, fn {name, n} ->
            %{"target_ref" => "local:#{volume}-c#{n}", "summary" => "章纲" <> name}
          end)

        {ops ++ create_ops("volume", "work:" <> work.id, volume, title) ++ chapter_ops,
         designs ++
           [
             %{
               "target_ref" => "local:" <> volume,
               "blueprint" => %{"goal_conflict" => "规划" <> title}
             }
             | chapter_designs
           ]}
      end)

    args = %{"structure" => %{"operations" => ops}, "designs" => designs}

    result =
      propose(
        work,
        session,
        "propose_outline",
        args,
        read_request(work, session, [{"read_archive", %{"facet" => "structure"}}])
      )

    {receipt, action} = accept(work, session, result)
    {result, receipt, action}
  end

  defp fill_args(slot_ref, title, body) do
    %{
      "mode" => "create",
      "purpose" => "deliver",
      "request_confirmation" => false,
      "target" => %{
        "kind" => "chapter_slot",
        "slot_ref" => slot_ref,
        "chapter_title" => title,
        "scene_title" => "开场"
      },
      "body" => body,
      "used_materials" => []
    }
  end

  test "读章只给同章已采纳的额外设计入口，按入口查阅后才能引用设计", %{
    work: work,
    session: session
  } do
    alias NovelApplication.CreativeMaterialBasis
    alias NovelCommon.RequestIR.Observation

    seed_outline(work, session, [{"一卷", ["重名", "重名"]}])
    [first, second] = toc_chapters(work)
    target = "chapter:" <> second.id
    read = {"read_chapter", %{"chapter_seq" => 2}}

    chapter = fn ->
      [obs] = read_request(work, session, [read]) |> Observation.usable_observations()
      obs
    end

    # 单行章纲、来源元数据和未采纳的规划均不产生入口。
    before = chapter.()
    refute Map.has_key?(before.content, "chapter_design_source")

    plan = %{
      "chapter_role" => "只立疑",
      "scene_plans" => [%{"mode" => "create", "title" => "取尺", "remains_hidden" => "当票"}]
    }

    args = %{"designs" => [%{"target_ref" => target, "plan_direction" => plan}]}
    draft = propose(work, session, "propose_outline", args, outline_read(work, session, target))
    assert chapter.().content == before.content
    accept(work, session, draft)

    request = read_request(work, session, [read])
    [observed] = Observation.usable_observations(request)

    assert %{
             "tool" => "read_archive",
             "arguments" => %{"facet" => "outline", "target_ref" => ^target} = lookup,
             "has_chapter_plan" => true,
             "has_scene_plans" => true
           } = observed.content["chapter_design_source"]

    assert Map.drop(observed.content, ~w(chapter_design_source prose_version)) ==
             Map.delete(before.content, "prose_version")

    assert observed.content["author_attributions"] == []
    refute observed.content["prose_version"] == before.content["prose_version"]
    assert observed.source_refs == before.source_refs
    refute Observation.source_version(observed) == Observation.source_version(before)
    assert [%{selection: only}] = Map.values(CreativeMaterialBasis.choices(request))
    assert only["observation_ref"] == Observation.identity(observed)

    directory = read_request(work, session, [{"read_archive", %{"facet" => "outline"}}])
    [index] = Observation.usable_observations(directory)
    entries = Map.new(index.content["facts"], &{&1["ref"], &1["data"]})

    assert %{"has_chapter_plan" => false, "has_scene_plans" => false} =
             entries["chapter:" <> first.id]

    assert %{"has_chapter_plan" => true, "has_scene_plans" => true} = entries[target]
    assert CreativeMaterialBasis.choices(directory) == %{}

    actual = read_request(work, session, [{"read_archive", lookup}])
    [detail] = Observation.usable_observations(actual)
    assert [%{"data" => %{"design" => %{"scene_plans" => [scene]}}}] = detail.content["facts"]
    assert scene["remains_hidden"] == "当票"
    [key] = Map.keys(CreativeMaterialBasis.choices(actual))

    assert {:ok, [%{"kind" => "outline", "ref" => ^target}]} =
             CreativeMaterialBasis.bind_used(work.id, actual, [key])
  end

  test "已成文章按正式章场规划的增删更新入口，设计不冒充正文", %{work: work, session: session} do
    seed_outline(work, session, [{"一卷", ["归来"]}])
    [row] = toc_chapters(work)
    target = "chapter:" <> row.id
    write_existing_chapter(work, session, row.id, "他守了一夜。")

    change = fn direction ->
      args = %{
        "designs" => [%{"target_ref" => target, "summary" => nil, "plan_direction" => direction}]
      }

      result =
        propose(work, session, "propose_outline", args, outline_read(work, session, target))

      accept(work, session, result)
      request = read_request(work, session, [{"read_chapter", %{"chapter_id" => row.id}}])
      [obs] = RequestIR.Observation.usable_observations(request)
      assert [%{"text" => "他守了一夜。"}] = obs.content["segments"]
      obs
    end

    by_scene = change.(%{"scene_plans" => [%{"mode" => "create", "title" => "傍晚离去"}]})

    assert %{"has_chapter_plan" => false, "has_scene_plans" => true} =
             by_scene.content["chapter_design_source"]

    {:ok, %{facts: [%{"data" => %{"design" => %{"scene_plans" => [node]}}}]}} =
      WorkArchiveService.read(work.id, "outline", 0, target)

    by_chapter =
      change.(%{
        "scene_plans" => [%{"mode" => "delete", "target_ref" => node["ref"]}],
        "emotion" => "犹豫"
      })

    assert %{"has_chapter_plan" => true, "has_scene_plans" => false} =
             by_chapter.content["chapter_design_source"]

    updated = change.(%{"emotion" => "释然"})
    assert updated.content == by_chapter.content
    assert updated.source_refs == by_chapter.source_refs

    empty = change.(%{"emotion" => nil})
    refute Map.has_key?(empty.content, "chapter_design_source")
    assert empty.source_refs == by_scene.source_refs
  end

  test "明确拟写已有空章时可沿位置读章，前章仍能取材但不再单独推介修改前章", %{work: work, session: session} do
    alias NovelApplication.{CreativeMaterialBasis, ProseInput, SessionHistory}
    alias NovelCommon.RequestIR.Observation

    seed_outline(work, session, [{"雾渡", ["渡口", "账簿"]}])
    [first, second] = toc_chapters(work)
    write_existing_chapter(work, session, first.id, "渡船靠岸。")
    id = second.id
    ref = "chapter:" <> id
    args = %{"designs" => [%{"target_ref" => ref, "plan_direction" => %{"emotion" => "迟疑"}}]}

    accept(
      work,
      session,
      propose(work, session, "propose_outline", args, outline_read(work, session, ref))
    )

    previous = {"read_chapter", %{"chapter_id" => first.id}}
    browse = %{"facet" => "chapters", "target_ref" => ref}

    choose = fn target ->
      {"read_archive",
       Map.merge(browse, %{"target_ref" => target, "for_operation" => "propose_prose"})}
    end

    modes = fn reads ->
      request = read_request(work, session, reads)
      target = SessionHistory.supplied_creation_target(request, request)

      modes =
        for spec <- ProseInput.supply(request, [], true, [], target),
            mode <- spec.input_schema["properties"]["mode"]["enum"],
            do: mode

      {request, modes}
    end

    {_, ordinary} = modes.([previous, {"read_archive", browse}])
    assert "append" in ordinary
    selected = [previous, choose.(ref)]
    {request, []} = modes.(selected)
    [prior, position] = Observation.usable_observations(request)

    assert %{"tool" => "read_chapter", "arguments" => %{"chapter_id" => ^id} = lookup} =
             position.content["chapter_source"]

    refute Map.has_key?(position.content, "chapter_design_source")
    assert [%{selection: only}] = Map.values(CreativeMaterialBasis.choices(request))
    assert only["observation_ref"] == Observation.identity(prior)

    {ready, ["create"]} = modes.(selected ++ [{"read_chapter", lookup}])
    [_, _, read] = Observation.usable_observations(ready)
    assert read.content["chapter_design_source"]["arguments"]["target_ref"] == ref
    # 即使已读全目录，目标章与在它前面另插一章也不能混为一谈。
    whole = {"read_archive", %{"facet" => "structure"}}
    materials = [whole, previous, {"read_archive", browse}]
    {unread, browsing} = modes.(materials)
    assert "create" in browsing and "append" in browsing

    # 未指定拟写位置时，读过目录和前章仍不具备已有空章的底稿。
    kinds = fn request ->
      [tool] = ProseInput.supply(request, [])

      for %{"properties" => %{"kind" => %{"enum" => [kind]}}} <-
            tool.input_schema["properties"]["target"]["anyOf"],
          do: kind
    end

    before = kinds.(unread)
    assert "between_chapters" in before
    refute "empty_chapter" in before
    {with_base, edits} = modes.(materials ++ [{"read_chapter", lookup}])
    assert "empty_chapter" in kinds.(with_base)
    assert "append" in edits

    {_, []} = modes.([whole | selected])
    {focused, ["create"]} = modes.([whole | selected] ++ [{"read_chapter", lookup}])
    target = SessionHistory.supplied_creation_target(focused, focused)
    [spec] = ProseInput.supply(focused, [], true, [], target)

    assert [%{"properties" => %{"kind" => %{"enum" => ["empty_chapter"]}}}] =
             spec.input_schema["properties"]["target"]["anyOf"]

    {_, switched} = modes.(selected ++ [choose.("chapter:" <> first.id)])
    assert "append" in switched
  end

  test "在实际请求中只提示当前拟写章缺的底稿，同批已读不再提示", %{work: work, session: session} do
    alias NovelApplication.SessionHistory
    alias NovelCommon.RequestIR.Observation

    seed_outline(work, session, [{"雾渡", ["渡口", "账簿"]}])
    [first, second] = toc_chapters(work)
    ref = "chapter:" <> second.id
    local = "第二章先让姐姐解释账簿。"
    elsewhere = "第一章只写渡口。"
    later = "第二章是否下雨仍未定。"

    # Synthetic current decisions in the existing owner; request construction and
    # qualification below use the actual archive read path.
    alias NovelDomain.WorkDecision

    source_for = fn n, text ->
      %{
        "input_id" => "author_input:fixture-#{n}",
        "start_byte" => 0,
        "end_byte" => byte_size(text)
      }
    end

    items = [
      WorkDecision.record(
        local,
        nil,
        %{"kind" => "chapter", "ref" => ref},
        source_for.(1, local)
      ),
      WorkDecision.record(
        elsewhere,
        nil,
        %{"kind" => "chapter", "ref" => "chapter:" <> first.id},
        source_for.(2, elsewhere)
      ),
      WorkDecision.defer(later, %{"kind" => "chapter", "ref" => ref}, source_for.(3, later))
    ]

    assert {:ok, _} =
             Repo.transaction(fn ->
               NovelPersistence.WorkDecisionRepo.commit!(work.id, session.id, items)
             end)

    browse = %{"facet" => "chapters", "target_ref" => ref}
    choose = {"read_archive", Map.put(browse, "for_operation", "propose_prose")}
    read = {"read_chapter", %{"chapter_id" => second.id}}

    prepare = fn source ->
      messages =
        Enum.with_index(source.messages, fn msg, seq ->
          put_in(msg, [:canonical_ref, :sequence], seq + 1)
        end)

      assert {:ok, actual, _} =
               SessionHistory.prepare_execution(%{source | messages: messages}, fn _, _ ->
                 {:ok, 1}
               end)

      actual
    end

    paths = fn request ->
      for obs <- Observation.usable_observations(request),
          path = obs.content["chapter_source"],
          do: path
    end

    earlier = {"read_archive", Map.put(elem(choose, 1), "target_ref", "chapter:" <> first.id)}
    source = read_source(work, session, [earlier, choose])
    [other, neutral] = paths.(select_reads(source))
    actual = prepare.(source)
    [^other, hint] = paths.(actual)
    assert hint["meaning"] =~ "已定位第2章"
    assert hint["meaning"] =~ "空章也要读"
    assert Map.delete(hint, "meaning") == NovelApplication.MaterialSource.chapter_path(second.id)
    refute Enum.any?(actual.tools, &(&1.name == "propose_prose"))
    assert actual.refs == select_reads(source).refs

    manuscript = fn request ->
      for %{role: "scope_update", blocks: blocks} <- request.messages,
          %{content: %{"current_manuscript_text" => text}} <- blocks,
          do: text
    end

    assert [context] = manuscript.(actual)
    assert context =~ "已核拟写位置"
    assert context =~ "第2章"
    assert context =~ "查参考章不改变这个位置"

    readonly = %{source | tools: Enum.reject(source.tools, &(&1.name == "propose_prose"))}
    direction = fn request -> RequestIR.Scope.current_work_direction(request.messages) end
    assert direction.(actual)["text"] =~ "当前拟写章 · 现行记录　" <> local
    assert direction.(actual)["text"] =~ "当前拟写章 · 未定事项　" <> later
    refute direction.(actual)["text"] =~ elsewhere

    assert Enum.any?(NovelApplication.CreativeMaterialBasis.choices(actual), fn {_, choice} ->
             choice.label =~ local
           end)

    refute Enum.any?(NovelApplication.CreativeMaterialBasis.choices(actual), fn {_, choice} ->
             choice.label =~ later
           end)

    reduced = NovelApplication.WorkDirectionContext.supply_direction(actual, nil)
    refute direction.(reduced)["text"] =~ local
    refute direction.(reduced)["text"] =~ later

    refute Enum.any?(NovelApplication.CreativeMaterialBasis.choices(reduced), fn {_, choice} ->
             choice.label =~ local
           end)

    refute direction.(prepare.(readonly))["text"] =~ local
    refute direction.(prepare.(put_in(source.run.goal["version"], 2)))["text"] =~ local

    assert paths.(prepare.(readonly)) == [other, neutral]
    assert paths.(prepare.(put_in(source.run.goal["version"], 2))) == [other, neutral]
    ordinary = read_source(work, session, [{"read_archive", browse}])
    assert paths.(prepare.(ordinary)) == [neutral]
    refute direction.(prepare.(ordinary))["text"] =~ local
    assert manuscript.(prepare.(ordinary)) == []
    switched = prepare.(read_source(work, session, [choose, earlier]))
    assert direction.(switched)["text"] =~ elsewhere
    refute direction.(switched)["text"] =~ local

    loaded = read_source(work, session, [choose, read])
    [base, author, a, result, b, chapter] = loaded.messages

    batch = [
      base,
      author,
      %{a | blocks: a.blocks ++ b.blocks},
      %{result | blocks: result.blocks ++ chapter.blocks}
    ]

    # 空章创建可沿用窗口中仍有效的底稿，即使读章早于本次作者输入。
    previous = [base, author, b, chapter, author, a, result]

    for ready <- [
          loaded,
          %{loaded | messages: batch},
          %{loaded | messages: previous},
          read_source(work, session, [read, choose])
        ] do
      request = prepare.(ready)
      assert paths.(request) == [neutral]
      assert Enum.any?(request.tools, &(&1.name == "propose_prose"))
    end

    write_existing_chapter(work, session, second.id, "天亮了。")
    changed = prepare.(source)
    assert %{"stale" => true} = SessionHistory.supplied_creation_target(source, changed)
    assert [stale] = manuscript.(changed)
    assert stale =~ "原拟写位置资格已失效"
    refute stale =~ "已核拟写位置"
    refute hint in paths.(changed)
    refute direction.(changed)["text"] =~ local
    refute direction.(changed)["text"] =~ later
  end

  test "未提供交稿时只指向本轮仍有效的拟写章，补读前不受理原稿", %{work: work, session: session} do
    seed_outline(work, session, [{"雾渡", ["渡口", "账簿"]}])
    [first, second] = toc_chapters(work)

    choose = fn chapter ->
      {"read_archive",
       %{
         "facet" => "chapters",
         "target_ref" => "chapter:" <> chapter.id,
         "for_operation" => "propose_prose"
       }}
    end

    request = read_request(work, session, [choose.(first), choose.(second)])

    call = %{
      name: "propose_prose",
      call_id: "early",
      arguments: %{"mode" => "create", "purpose" => "draft"}
    }

    # 两章都未读，只能从有效拟写位置恢复，不能从失败参数或浏览历史推断。
    reject = fn request, call, permitted ->
      target = NovelApplication.SessionHistory.supplied_creation_target(request, request)
      assert NovelApplication.ProseInput.supply(request, [], true, [], target) == []
      tools = Enum.reject(request.tools, &(&1.name == "propose_prose"))

      %{"early" => result} =
        AgentTools.rejected_calls(%{request | tools: tools}, [call], permitted)

      assert is_nil(result.artifact)

      assert %{
               status: "unavailable",
               source_refs: [],
               content: %{"error_code" => "tool_not_offered"}
             } =
               result.observation

      result.observation.content
    end

    id = second.id

    # 工具未声明时，失败调用可能连 mode 都没有。以本次生效的章位为准。
    for args <- [call.arguments, %{"target_ref" => "chapter:" <> first.id}] do
      assert %{
               "chapter_source" => %{
                 "tool" => "read_chapter",
                 "arguments" => %{"chapter_id" => ^id}
               }
             } = reject.(request, %{call | arguments: args}, :all)
    end

    candidate = %{call | arguments: %{"mode" => "replace_candidate"}}
    steered = put_in(request.run.goal["version"], 2)

    browse =
      read_request(work, session, [
        {"read_archive", %{"facet" => "chapters", "target_ref" => "chapter:" <> id}}
      ])

    refute reject.(request, call, ["read_chapter"])["chapter_source"]
    refute reject.(request, candidate, :all)["chapter_source"]

    refute reject.(request, %{call | arguments: %{"candidate_ref" => "artifact:draft"}}, :all)[
             "chapter_source"
           ]

    refute reject.(steered, call, :all)["chapter_source"]
    refute reject.(browse, call, :all)["chapter_source"]
  end

  test "已定拟写位置后，另一章的有效底稿不能交稿，同批选章也不能提前授权", %{
    work: work,
    session: session
  } do
    seed_outline(work, session, [{"雾渡", ["渡口", "账簿"]}])
    [first, second] = toc_chapters(work)
    first_ref = "chapter:" <> first.id
    second_ref = "chapter:" <> second.id

    select = %{
      "facet" => "chapters",
      "target_ref" => second_ref,
      "for_operation" => "propose_prose"
    }

    reads = [
      {"read_chapter", %{"chapter_id" => first.id}},
      {"read_chapter", %{"chapter_id" => second.id}}
    ]

    request = read_request(work, session, reads ++ [{"read_archive", select}])
    [one, two, _] = RequestIR.Observation.usable_observations(request)

    input = fn ref, read ->
      %{
        "mode" => "create",
        "purpose" => "deliver",
        "request_confirmation" => false,
        "target" => %{
          "kind" => "empty_chapter",
          "chapter_ref" => ref,
          "base_hash" => read.content["base_hash"],
          "scene_title" => "雨停"
        },
        "body" => "橹声停了。",
        "used_materials" => []
      }
    end

    wrong = input.(first_ref, one)
    actual = propose(work, session, "propose_prose", wrong, request)
    assert actual.observation.content["error_code"] == "prose_target_conflict"
    assert actual.observation.content["summary"] =~ first_ref
    assert actual.observation.content["summary"] =~ second_ref
    refute actual.artifact
    refute actual.question

    right = input.(second_ref, two)

    assert propose(work, session, "propose_prose", right, request).artifact["payload"][
             "chapter_id"
           ] ==
             second.id

    browse = read_request(work, session, reads)

    calls = [
      RequestIR.tool_call_block("propose_prose", wrong, "draft"),
      RequestIR.tool_call_block("read_archive", select, "position")
    ]

    {_, errors} = AgentTools.prepare_calls(browse, calls, :all)
    assert errors["draft"].observation.content["error_code"] == "prose_target_conflict"
    refute errors["position"]
    assert {_, allowed} = AgentTools.prepare_calls(browse, [hd(calls)], :all)
    assert allowed == %{}
    assert propose(work, session, "propose_prose", wrong, browse).artifact
  end

  test "同一委托内已交的章设计只复用仍待审的同一稿，改稿、改目标和已决原件各自独立", %{
    work: work,
    session: session
  } do
    seed_outline(work, session, [{"雾渡", ["渡口"]}])
    [chapter] = toc_chapters(work)
    ref = "chapter:" <> chapter.id
    read = {"read_archive", %{"facet" => "outline", "target_ref" => ref}}
    source = read_source(work, session, [read])
    request = select_reads(source)

    args = %{
      "designs" => [
        %{
          "target_ref" => ref,
          "summary" => "舟过雾港",
          "plan_direction" => %{"scene_plans" => [%{"mode" => "create", "title" => "系船"}]}
        }
      ]
    }

    first = propose(work, session, "propose_outline", args, request)

    duplicate =
      AgentTools.execute(
        "propose_outline",
        Map.put(args, "request_confirmation", false),
        "same-batch",
        %{
          work_id: work.id,
          session_id: session.id,
          turn_id: request.run.parent_turn_ref,
          actual_request: request,
          new_artifacts: [first.artifact]
        }
      )

    assert duplicate.observation.content["artifact_id"] == first.artifact["artifact_id"]
    refute duplicate.artifact

    action = persist(work, session, first.artifact)
    call_id = first.observation.call_id

    history =
      source.messages ++
        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "propose_outline",
              Map.put(args, "request_confirmation", false),
              call_id
            )
          ]),
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block(call_id, first.observation)
          ])
        ]

    next =
      select_reads(%{source | messages: RequestIR.MessageCoverage.annotate(history, source.run)})

    # A second read gives new observation IDs. A new scene also receives a provisional ID.
    {_, reread} =
      read_pages(work, session, "read_archive", elem(read, 1), {history, next}, fn messages ->
        select_reads(%{
          source
          | messages: RequestIR.MessageCoverage.annotate(messages, source.run)
        })
      end)

    same = propose(work, session, "propose_outline", args, reread)
    assert same.observation.content["status"] == "proposal_reused"
    assert same.observation.content["artifact_id"] == first.artifact["artifact_id"]
    refute same.artifact
    refute same.question

    changed = %{"designs" => [%{"target_ref" => ref, "summary" => "船没回来"}]}
    assert propose(work, session, "propose_outline", changed, next).artifact

    assert propose(work, session, "propose_outline", args, read_request(work, session, [read])).artifact

    assert {:ok, %{"action_status" => "adopted"}} =
             delivery_decision_fixture(work.id, session.id, action).()

    refute propose(work, session, "propose_outline", args, next).observation.content["status"] ==
             "proposal_reused"
  end

  test "同次读过前章和空章，沿原章创建首场，不把前章的修订权限带给空章", %{work: work, session: session} do
    seed_outline(work, session, [{"雾渡", ["渡口", "账簿"]}])
    [first, empty] = toc_chapters(work)
    write_existing_chapter(work, session, first.id, "渡船靠岸。")

    request =
      read_request(work, session, [
        {"read_chapter", %{"chapter_id" => first.id}},
        {"read_chapter", %{"chapter_id" => empty.id}}
      ])

    [spec] = NovelApplication.ProseInput.supply(request, [])
    request = %{request | tools: [spec]}
    [_, read] = RequestIR.Observation.usable_observations(request)
    ref = "chapter:" <> empty.id
    hash = read.content["base_hash"]
    body = "账页上只剩一道刮痕。"

    common = %{
      "purpose" => "deliver",
      "request_confirmation" => false,
      "body" => body,
      "used_materials" => []
    }

    for mode <- ["append", "replace_scope"] do
      edit = Map.merge(common, %{"mode" => mode, "chapter_id" => empty.id, "base_hash" => hash})

      assert {:error, issues} =
               NovelCommon.Contracts.ToolArgumentSchema.validate(
                 %{name: "propose_prose", arguments: edit},
                 [spec]
               )

      assert Enum.any?(issues, &(&1["path"] in [["chapter_id"], ["base_hash"]]))
      rejected = propose(work, session, "propose_prose", edit, request)
      assert is_nil(rejected.artifact)
      assert rejected.observation.content["error_code"] == "prose_creation_required"
      assert rejected.observation.content["summary"] =~ "empty_chapter"
    end

    args =
      Map.merge(common, %{
        "mode" => "create",
        "target" => %{
          "kind" => "empty_chapter",
          "chapter_ref" => ref,
          "base_hash" => hash,
          "scene_title" => "刮痕"
        }
      })

    unread = read_request(work, session, [{"read_chapter", %{"chapter_id" => first.id}}])
    assert is_nil(propose(work, session, "propose_prose", args, unread).artifact)

    stale = put_in(args, ["target", "base_hash"], "stale")

    assert {:error, _} =
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{name: "propose_prose", arguments: stale},
               [spec]
             )

    assert :ok =
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{name: "propose_prose", arguments: args},
               [spec]
             )

    assert is_nil(propose(work, session, "propose_prose", stale, request).artifact)

    result = propose(work, session, "propose_prose", args, request)
    assert_prose_receipt(result, empty.id, "create")
    source = RequestIR.Observation.identity(read)
    assert [^source] = result.artifact["payload"]["observation_refs"]

    assert Enum.all?(result.artifact["payload"]["structure"]["basis"], fn item ->
             item["target_ref"] == ref and item["observation_refs"] == [source]
           end)

    assert {:ok, %{scenes: [], summary: summary}} =
             ReadingProjectionRepo.chapter_content(empty.id, work.id)

    action = persist(work, session, result.artifact)
    assert {:ok, %{"action_status" => "adopted"}} = approve_prose(work, session, action)

    assert {:ok, %{scenes: [_], content: ^body, summary: ^summary}} =
             ReadingProjectionRepo.chapter_content(empty.id, work.id)

    assert Enum.map(toc_chapters(work), &{&1.id, &1.title}) == [
             {first.id, "渡口"},
             {empty.id, "账簿"}
           ]

    assert ReadingProjectionRepo.accepted_chapter_prose(work.id, first.id) == "渡船靠岸。"
    assert is_nil(propose(work, session, "propose_prose", args, request).artifact)
  end

  test "多场整章替换复用真实场范围，局部改稿不碰其他场，阅读保留作者标题", %{work: work, session: session} do
    seed_outline(work, session, [{"卷", ["行路"]}])
    [chapter] = toc_chapters(work)
    first_body = "第一段。\r\n重复。"
    second_body = "# 作者所写的小标题\n重复。"
    write_existing_chapter(work, session, chapter.id, first_body)

    structure = %{
      "operations" => create_ops("scene", "chapter:" <> chapter.id, "other", "内部辅助标签")
    }

    result = propose(work, session, "propose_structure", structure, structure_read(work, session))
    accept(work, session, result)

    assert {:ok, before} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)
    assert [first, second] = before.scenes
    assert first.content == first_body
    assert is_nil(second.draft_id)

    request =
      read_request(work, session, [
        {"read_archive", %{"facet" => "structure"}},
        {"read_chapter", %{"chapter_id" => chapter.id}}
      ])

    create = %{
      "mode" => "create",
      "purpose" => "deliver",
      "request_confirmation" => false,
      "target" => %{
        "kind" => "existing_scene",
        "chapter_ref" => "chapter:" <> chapter.id,
        "base_hash" => before.base_hash,
        "scene_ref" => "scene:" <> second.id
      },
      "body" => second_body,
      "used_materials" => []
    }

    result = propose(work, session, "propose_prose", create, request)
    assert_prose_receipt(result, chapter.id, "create")

    assert {:ok, %{"action_status" => "adopted"}} =
             approve_prose(work, session, persist(work, session, result.artifact))

    assert {:ok, original} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)
    assert original.content == first_body <> "\n\n" <> second_body
    refute original.content =~ "内部辅助标签"
    [first, second] = original.scenes
    ids = Enum.map(original.scenes, & &1.id)

    request = read_request(work, session, [{"read_chapter", %{"chapter_id" => chapter.id}}])

    read =
      Enum.find(
        RequestIR.Observation.usable_observations(request),
        &(&1.content["tool"] == "read_chapter")
      )

    assert [%{"scene_ref" => first_ref}, %{"scene_ref" => second_ref}] =
             read.content["prose_sections"]

    assert first_ref == "scene:" <> first.id
    assert second_ref == "scene:" <> second.id

    target =
      Enum.find(
        read.content["segments"],
        &(&1["scene_seq"] == second.seq and &1["text"] == "重复。")
      )

    # A structured revision card is not an editable single-body manuscript.
    # The current main chat accepts it by its delivered identity and plain author input.
    approve_changes = fn result ->
      action = persist(work, session, result.artifact)
      input = ID.unique("turn")
      quote = "采用刚才这份修改稿。"

      assert {:ok, _} =
               InteractionRepo.record_user_message(%{
                 work_id: work.id,
                 session_id: session.id,
                 turn_id: input,
                 text: quote,
                 metadata: %{"submission" => %{"kind" => "start"}}
               })

      AdoptionRepository.apply_dialogue_decision(
        work.id,
        session.id,
        input,
        action["target_ref"],
        {action["source_turn_ref"], nil},
        "accept",
        quote,
        nil
      )
    end

    common = %{
      "chapter_id" => chapter.id,
      "base_hash" => original.base_hash,
      "purpose" => "deliver",
      "request_confirmation" => false,
      "used_materials" => []
    }

    local =
      Map.merge(common, %{
        "mode" => "replace_segments",
        "items" => [
          %{
            "operation" => "replace_text",
            "target_segment_refs" => [target["ref"]],
            "body" => "只改第二场。"
          }
        ]
      })

    result = propose(work, session, "propose_prose", local, request)
    assert result.observation.status == "ok"
    assert {:ok, ^original} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)

    assert {:ok, %{"action_status" => "adopted"}} = approve_changes.(result)

    assert {:ok, local_after} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)
    assert Enum.map(local_after.scenes, & &1.id) == ids
    assert hd(local_after.scenes).draft_id == first.draft_id
    assert hd(local_after.scenes).content == first_body
    assert List.last(local_after.scenes).content == "# 作者所写的小标题\n只改第二场。"

    request = read_request(work, session, [{"read_chapter", %{"chapter_id" => chapter.id}}])

    whole =
      common |> Map.put("base_hash", local_after.base_hash) |> Map.put("mode", "replace_scope")

    unsafe =
      propose(work, session, "propose_prose", Map.put(whole, "body", "不应把两场压成一场。"), request)

    assert is_nil(unsafe.artifact)
    assert unsafe.observation.content["error_code"] == "multi_scene_scope_required"

    new_first = "开篇重写。\r\n重复。"
    new_second = "# 作者所写的小标题\n全场重写。"

    replacements = [
      %{"scene_ref" => second_ref, "body" => new_second},
      %{"scene_ref" => first_ref, "body" => new_first}
    ]

    incomplete =
      propose(
        work,
        session,
        "propose_prose",
        Map.put(whole, "scene_replacements", [hd(replacements)]),
        request
      )

    assert is_nil(incomplete.artifact)
    assert incomplete.observation.content["error_code"] == "invalid_scene_replacements"

    result =
      propose(
        work,
        session,
        "propose_prose",
        Map.put(whole, "scene_replacements", replacements),
        request
      )

    assert result.observation.status == "ok"
    assert result.artifact["payload"]["revision_scope"] == "whole_chapter"
    assert result.artifact["payload"]["mode"] == "replace_segments"
    assert Enum.map(result.artifact["payload"]["items"], & &1["body"]) == [new_first, new_second]
    assert {:ok, ^local_after} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)

    assert {:ok, %{"action_status" => "adopted"}} = approve_changes.(result)

    assert {:ok, final} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)
    assert Enum.map(final.scenes, & &1.id) == ids
    assert Enum.map(final.scenes, & &1.content) == [new_first, new_second]
    assert final.content == new_first <> "\n\n" <> new_second
    refute final.content =~ "内部辅助标签"
  end

  defp assert_prose_receipt(result, chapter_id, mode) do
    assert result.observation.status == "ok"
    receipt = result.observation.content
    assert receipt["status"] == "delivered"
    assert receipt["artifact_id"] == result.artifact["artifact_id"]

    for {key, expected} <- [{"chapter_id", chapter_id}, {"mode", mode}] do
      assert result.artifact["payload"][key] == expected
      assert receipt[key] == expected
    end
  end

  defp write_existing_chapter(work, session, chapter_id, body) do
    request =
      read_request(work, session, [
        {"read_archive", %{"facet" => "structure"}},
        {"read_chapter", %{"chapter_id" => chapter_id}},
        {"read_archive",
         %{
           "facet" => "chapters",
           "target_ref" => "chapter:" <> chapter_id,
           "for_operation" => "propose_prose"
         }}
      ])

    assert [chapter] =
             Enum.filter(
               RequestIR.Observation.usable_observations(request),
               &(&1.content["tool"] == "read_chapter")
             )

    ref = "chapter:" <> chapter_id

    args = %{
      "mode" => "create",
      "purpose" => "deliver",
      "request_confirmation" => false,
      "target" => %{
        "kind" => "empty_chapter",
        "chapter_ref" => ref,
        "base_hash" => chapter.content["base_hash"],
        "scene_title" => "开场"
      },
      "body" => body,
      "used_materials" => []
    }

    result = propose(work, session, "propose_prose", args, request)
    assert result.observation.status == "ok"

    assert {:error, :invalid_structure_title} =
             NovelDomain.ProseCandidate.edit(result.artifact["payload"], %{
               "edited_content" => body,
               "edited_chapter_title" => "不应改动原有章名"
             })

    action = persist(work, session, result.artifact)
    assert {:ok, %{"action_status" => "adopted"}} = approve_prose(work, session, action)
  end

  # The persistence boundary receives the exact artifact generated by the real
  # tool. No substitute writer, replacement identity or fabricated read basis.
  defp persist(work, session, artifact) do
    turn = artifact["source_turn_ref"]
    id = artifact["artifact_id"]

    {:ok, _} =
      InteractionRepo.record_turn_result(%{
        work_id: work.id,
        session_id: session.id,
        turn_id: turn,
        turn_result: %{
          "turn_id" => turn,
          "phase" => "completed",
          "status" => "completed",
          "assistant_message" => %{"text" => "候选已生成"},
          "deliveries" => [artifact],
          "available_actions" => []
        }
      })

    %{
      "action_id" => "accept:#{id}",
      "action_type" => "accept",
      "source_turn_ref" => turn,
      "target_ref" => id,
      "enabled" => true,
      "idempotency_key" => "accept:#{turn}:#{id}"
    }
  end

  # These tests use the real tool read results and the selected RequestIR.
  # No fixture stamps observation qualifications on a proposal.
  defp read_request(work, session, reads) do
    work |> read_source(session, reads) |> select_reads()
  end

  defp select_reads(source) do
    assert {:ok, selected} = RequestIR.Transcript.select_supply(source)

    %{
      selected
      | tools:
          Enum.flat_map(selected.tools, fn
            %{name: "search_deliveries"} ->
              [NovelApplication.DeliverySearch.spec(selected)]

            %{name: "read_delivery"} ->
              NovelApplication.DeliveryRead.supply(
                selected,
                NovelApplication.SessionHistory.proposal_receipts(selected),
                [],
                nil
              )

            spec ->
              [spec]
          end)
    }
  end

  defp read_source(work, session, reads) do
    turn = ID.unique("turn")
    goal = %{version: 1, source_ref: "author_input:" <> turn, text: "依据已采纳材料创作"}

    run = %{
      work_id: work.id,
      session_id: session.id,
      run_id: ID.unique("run"),
      parent_turn_ref: turn,
      goal: goal
    }

    messages = [
      RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
      RequestIR.message(:user, :author, [RequestIR.text_block(goal.text)], %{
        source_refs: [%{ref: goal.source_ref}]
      })
    ]

    source = fn msgs ->
      RequestIR.new(%{
        context_scope: :session,
        run: run,
        system: RequestIR.system_envelope("根据实际材料创作"),
        messages: RequestIR.MessageCoverage.annotate(msgs, run),
        tools: AgentTools.specs()
      })
    end

    build = fn msgs -> select_reads(source.(msgs)) end

    {messages, _} =
      Enum.reduce(reads, {messages, build.(messages)}, fn {name, args}, current ->
        read_pages(work, session, name, args, current, build)
      end)

    source.(messages)
  end

  defp read_pages(work, session, name, args, {messages, request}, build) do
    call = ID.unique("call")

    out =
      AgentTools.execute(name, args, call, %{
        work_id: work.id,
        session_id: session.id,
        turn_id: request.run[:parent_turn_ref],
        actual_request: request
      })

    assert out.observation.status in ["ok", "partial"]
    version = RequestIR.Tools.schema_version(request, name)

    messages =
      messages ++
        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(name, args, call, version)
          ]),
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block(call, out.observation)
          ])
        ]

    current = {messages, build.(messages)}

    case Map.get(out.observation, :next_offset) do
      nil ->
        current

      _offset when name == "read_delivery" ->
        read_pages(
          work,
          session,
          name,
          %{"cursor" => out.observation.content["next_cursor"]},
          current,
          build
        )

      offset ->
        read_pages(work, session, name, Map.put(args, "offset", offset), current, build)
    end
  end

  defp structure_read(work, session),
    do: read_request(work, session, [{"read_archive", %{"facet" => "structure"}}])

  defp outline_read(work, session, ref),
    do:
      read_request(work, session, [{"read_archive", %{"facet" => "outline", "target_ref" => ref}}])

  test "only actual selected literary facts constrain later author adoption", %{
    work: work,
    session: session
  } do
    alias NovelCommon.RequestIR.MessageCoverage
    alias NovelFoundation.Enums.{AdoptionStatus, StructureStatus}
    alias NovelPersistence.WorkStructureRepo

    [volume, chapter, scene] =
      Enum.map(["卷", "渡口", "登船"], fn title ->
        %{id: ID.uuid(), work_id: work.id, title: title, status: StructureStatus.planned()}
      end)

    [vs, cs, ss] = Enum.map([:volume, :chapter, :scene], &{:slot, &1, ID.uuid()})

    assert {:ok, {:ok, _}} =
             Repo.transaction(fn ->
               WorkStructureRepo.apply_slots(
                 work.id,
                 [
                   {:reserve, vs, {:work, work.id}, :last},
                   {:create_attach, vs, volume},
                   {:reserve, cs, {:volume, volume.id}, :last},
                   {:create_attach, cs, chapter},
                   {:reserve, ss, {:chapter, chapter.id}, :last},
                   {:create_attach, ss, scene}
                 ],
                 []
               )
             end)

    %Draft{}
    |> Draft.changeset(%{
      work_id: work.id,
      scene_id: scene.id,
      document: NovelDomain.ProseDocument.from_text("他到达渡口。"),
      status: AdoptionStatus.accepted(),
      revision: 1
    })
    |> Repo.insert!()

    character = fn name, summary, id ->
      request =
        if id, do: read_request(work, session, [{"read_archive", %{"facet" => "characters"}}])

      args =
        if id do
          ref = "character:" <> id

          observation =
            Enum.find(RequestIR.Observation.usable_observations(request), fn obs ->
              Enum.any?(RequestIR.json_value(obs.source_refs), &(&1["ref"] == ref))
            end)

          %{
            "summary" => summary,
            "revision" => %{
              "source_ref" => ref,
              "observation_ref" => RequestIR.Observation.identity(observation)
            }
          }
        else
          %{"name" => name, "summary" => summary}
        end

      proposal =
        AgentTools.execute(
          "propose_character",
          Map.merge(args, %{"used_materials" => [], "request_confirmation" => false}),
          ID.unique("call"),
          %{
            work_id: work.id,
            session_id: session.id,
            turn_id: ID.unique("turn"),
            actual_request: request
          }
        )

      assert proposal.artifact["artifact_type"] == "character_seed"

      assert {:ok, %{"character_id" => actual}} =
               adopt_fixture(work.id, %{
                 artifact_type: "character_seed",
                 payload: proposal.artifact["payload"]
               })

      actual
    end

    a = character.("船夫", "不愿夜航", nil)
    b = character.("客栈掌柜", "收留旅人", nil)

    propose_prose = fn text ->
      turn = ID.unique("turn")

      run = %{
        work_id: work.id,
        session_id: session.id,
        run_id: ID.unique("run"),
        parent_turn_ref: turn
      }

      context = %{work_id: work.id, session_id: session.id, turn_id: turn}
      read_args = %{"chapter_id" => chapter.id}
      archive_args = %{"facet" => "characters"}
      read = AgentTools.execute("read_chapter", read_args, ID.unique("call"), context).observation

      archive =
        AgentTools.execute("read_archive", archive_args, ID.unique("call"), context).observation

      assert read.status == "ok" and archive.status == "ok"

      messages =
        [
          RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
          RequestIR.message(:user, :author, [RequestIR.text_block("续写渡口")])
        ] ++
          Enum.flat_map(
            [
              {"read_chapter", read_args, "tools/v1", read},
              {"read_archive", archive_args, "read_archive/v12", archive}
            ],
            fn {name, args, version, obs} ->
              [
                RequestIR.message(:assistant, :model, [
                  RequestIR.tool_call_block(name, args, obs.call_id, version)
                ]),
                RequestIR.message(:tool, :tool_result, [
                  RequestIR.Observation.block(obs.call_id, obs)
                ])
              ]
            end
          )

      source =
        RequestIR.new(%{
          context_scope: :session,
          run: run,
          system: RequestIR.system_envelope("基于真实材料续写"),
          messages: MessageCoverage.annotate(messages, run),
          tools: AgentTools.specs()
        })

      assert {:ok, selected} = RequestIR.Transcript.select_supply(source)

      assert [chosen] =
               for(
                 {key, %{selection: %{"source_ref" => "character:" <> ^a}}} <-
                   NovelApplication.CreativeMaterialBasis.choices(selected),
                 do: key
               )

      result =
        AgentTools.execute(
          "propose_prose",
          %{
            "mode" => "append",
            "purpose" => "deliver",
            "request_confirmation" => false,
            "chapter_id" => chapter.id,
            "base_hash" => read.content["base_hash"],
            "body" => text,
            "used_materials" => [chosen]
          },
          ID.unique("call"),
          Map.put(context, :actual_request, selected)
        )

      assert_prose_receipt(result, chapter.id, "append")

      assert [%{"kind" => "character", "ref" => "character:" <> ^a}] =
               result.artifact["payload"]["material_basis"]

      {result.artifact["artifact_id"], persist(work, session, result.artifact)}
    end

    {_first, action} = propose_prose.("船夫摇头。")
    assert ^b = character.("客栈掌柜", "决定离开客栈", b)

    assert {:ok, %{"action_status" => "adopted"}} = approve_prose(work, session, action)

    assert {:ok, %{content: "他到达渡口。\n\n船夫摇头。"} = committed} =
             ReadingProjectionRepo.chapter_content(chapter.id, work.id)

    {second, action} = propose_prose.("他只好等到天亮。")
    assert ^a = character.("船夫", "愿意夜航", a)

    assert {:error, :creative_material_stale} = approve_prose(work, session, action)

    assert {:ok, ^committed} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)

    assert Enum.any?(
             Enum.filter(
               AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             ),
             &(&1["artifact_id"] == second)
           )
  end

  test "outline and prose materialization compose explicit positions and independent late chapter adoption",
       %{work: work, session: session} do
    first =
      propose(
        work,
        session,
        "propose_prose",
        NovelPersistence.DataCase.initial_prose_args(work.id, "首章", "雨落在旧账册上。"),
        structure_read(work, session)
      )

    assert first.observation.status == "ok"
    action = persist(work, session, first.artifact)

    assert {:ok, %{"effect" => %{"chapter_id" => first_id}}} =
             approve_prose(work, session, action)

    assert first_id == first.artifact["payload"]["chapter_id"]

    reserve = %{
      "structure" => %{
        "operations" =>
          create_ops("volume", "work:" <> work.id, "v2", "第二卷") ++
            [
              %{
                "op" => "reserve",
                "kind" => "chapter",
                "owner_ref" => "local:v2",
                "position" => %{"kind" => "last"}
              },
              %{
                "op" => "reserve",
                "kind" => "chapter",
                "owner_ref" => "local:v2",
                "position" => %{"kind" => "last"}
              }
            ]
      },
      "designs" => [%{"target_ref" => "local:v2", "blueprint" => %{"goal_conflict" => "查清账册"}}]
    }

    proposal = propose(work, session, "propose_outline", reserve, structure_read(work, session))
    accept(work, session, proposal)

    assert [first_row, gap, future] = toc_chapters(work)
    assert first_row.id == first_id
    assert gap.id == nil and future.id == nil
    assert Enum.map([first_row, gap, future], & &1.seq) == [1, 2, 3]

    earlier =
      propose(
        work,
        session,
        "propose_prose",
        fill_args(gap.slot_ref, "补写", "他收好旧账。"),
        structure_read(work, session)
      )

    later =
      propose(
        work,
        session,
        "propose_prose",
        fill_args(future.slot_ref, "后章", "他终于查清真相。"),
        read_request(work, session, [
          {"read_archive", %{"facet" => "structure"}},
          {"read_archive",
           %{
             "facet" => "chapters",
             "target_ref" => future.slot_ref,
             "for_operation" => "propose_prose"
           }}
        ])
      )

    assert earlier.observation.status == "ok" and later.observation.status == "ok"
    first_action = persist(work, session, earlier.artifact)
    last_action = persist(work, session, later.artifact)

    assert {:ok, %{"action_status" => "adopted", "effect" => %{"chapter_id" => late_id}}} =
             approve_prose(work, session, last_action)

    assert [_, %{id: nil}, %{id: ^late_id}] = toc_chapters(work)

    assert {:ok, %{"action_status" => "adopted", "effect" => %{"chapter_id" => early_id}}} =
             approve_prose(work, session, first_action)

    assert Enum.map(toc_chapters(work), &{&1.seq, &1.id}) ==
             [{1, first_id}, {2, early_id}, {3, late_id}]

    assert {:ok, %{content: "他终于查清真相。"}} = ReadingProjectionRepo.chapter_content(late_id, work.id)

    assert {:ok, %{content: "雨落在旧账册上。"}} =
             ReadingProjectionRepo.chapter_content(first_id, work.id)
  end

  test "actual insertion and cross-volume rename/move preserve existing chapter designs and accepted prose",
       %{work: work, session: session} do
    seed_outline(work, session, [{"第一卷", ~w(A B C D)}, {"第二卷", ["E"]}])
    assert [a, b, c, d, e] = toc_chapters(work)
    assert [v1, v2] = ReadingProjectionRepo.toc(work.id).volumes
    write_existing_chapter(work, session, c.id, "账册上的旧印未干。")
    assert {:ok, before_prose} = ReadingProjectionRepo.chapter_content(c.id, work.id)
    assert {:ok, before} = WorkArchiveRepo.outline_snapshot(work.id)

    operations =
      create_ops("chapter", "volume:" <> v1.id, "new", "群像", %{
        "kind" => "after",
        "anchor_slot_ref" => b.slot_ref
      }) ++
        [
          %{
            "op" => "move_slot",
            "slot_ref" => d.slot_ref,
            "owner_ref" => "volume:" <> v2.id,
            "position" => %{"kind" => "before", "anchor_slot_ref" => e.slot_ref}
          },
          %{"op" => "rename_object", "object_ref" => "chapter:" <> d.id, "title" => "新名"}
        ]

    input = %{
      "structure" => %{"operations" => operations},
      "designs" => [%{"target_ref" => "local:new", "summary" => "众人夜议"}]
    }

    assert %{artifact: nil, observation: %{status: "unavailable"}} =
             propose(work, session, "propose_outline", input, nil)

    p = propose(work, session, "propose_outline", input, structure_read(work, session))
    assert p.observation.status == "ok"
    assert {:ok, ^before} = WorkArchiveRepo.outline_snapshot(work.id)
    {receipt, decide} = accept(work, session, p)
    assert receipt["effect"]["structure_changes"] == p.artifact["payload"]["structure_changes"]
    assert p.observation.content["structure_changes"] == receipt["effect"]["structure_changes"]

    rows = toc_chapters(work)
    assert Enum.map(rows, & &1.title) == ["A", "B", "群像", "C", "新名", "E"]
    assert Enum.map(rows, & &1.seq) == Enum.to_list(1..6)
    [a2, b2, new, c2, d2, e2] = rows
    assert [a2.id, b2.id, c2.id, d2.id, e2.id] == [a.id, b.id, c.id, d.id, e.id]
    assert d2.slot_ref == d.slot_ref
    assert new.volume_ref == "volume:" <> v1.id
    assert d2.volume_ref == "volume:" <> v2.id

    assert {:ok, committed} = WorkArchiveRepo.outline_snapshot(work.id)

    for old <- before.chapters do
      actual = Enum.find(committed.chapters, &(&1.id == old.id))
      assert actual == if(old.id == d.id, do: %{old | title: "新名"}, else: old)
    end

    assert {:ok, after_prose} = ReadingProjectionRepo.chapter_content(c.id, work.id)

    assert {after_prose.content, after_prose.base_hash, after_prose.scenes} ==
             {before_prose.content, before_prose.base_hash, before_prose.scenes}

    assert {:ok, %{"action_status" => "adopted", "duplicate" => true}} = decide.()

    assert {:ok, ^committed} = WorkArchiveRepo.outline_snapshot(work.id)

    rename = %{
      "structure" => %{
        "operations" => [
          %{"op" => "rename_object", "object_ref" => "chapter:" <> c.id, "title" => "夜雨疑账"}
        ]
      }
    }

    renamed = propose(work, session, "propose_outline", rename, structure_read(work, session))
    accept(work, session, renamed)
    assert {:ok, renamed_prose} = ReadingProjectionRepo.chapter_content(c.id, work.id)

    assert renamed_prose.content == before_prose.content and
             renamed_prose.base_hash == before_prose.base_hash

    assert Enum.map(toc_chapters(work), & &1.id) == Enum.map(rows, & &1.id)
  end

  test "新会话只给正式整书大纲的查阅入口，作品资料、提案和导航都不授予取材资格",
       %{work: work, session: session} do
    {:ok, other} = WorkRepo.create(%{title: work.title, genre: "悬疑"})

    assert {:ok, %{profile_configured: true} = profile} =
             WorkArchiveService.creation_overview(other.id)

    refute Map.has_key?(profile, :outline_source)

    ref = Outline.main_ref(%{work_id: work.id})
    text = "阿遥在灯塔认出了父亲。"
    input = %{"main_outline" => %{"target_ref" => ref, "ending" => text}}
    result = propose(work, session, "propose_outline", input, read_request(work, session, []))

    assert {:ok, %{profile_configured: false} = pending} =
             WorkArchiveService.creation_overview(work.id)

    refute Map.has_key?(pending, :outline_source)

    assert {:ok, pending_context} =
             NovelApplication.WorkDirectionContext.authoring_context(work.id, nil)

    assert pending_context["current_work_direction"]["outline"]["data"] == %{}

    accept(work, session, result)
    assert {:ok, context} = NovelApplication.WorkDirectionContext.authoring_context(work.id, nil)
    assert context["current_work_direction"]["outline"]["data"]["ending"] == text

    assert {:ok, other_context} =
             NovelApplication.WorkDirectionContext.authoring_context(other.id, nil)

    assert other_context["current_work_direction"]["outline"]["data"] == %{}
    [_, scope] = NovelApplication.SessionHistory.minimal_base_messages(work.id, "next-turn")
    [block] = scope.blocks
    overview = get_in(block.content, ["facts", "work", "overview"])
    assert overview["profile_configured"]

    assert %{
             "tool" => "read_archive",
             "arguments" => %{"facet" => "outline", "target_ref" => ^ref} = args
           } =
             overview["outline_source"]

    assert block.content["operation_materials"] == %{}
    refute Jason.encode!(scope) =~ text
    refute Map.has_key?(overview["outline_source"], "material_version")

    assert {:ok, %{facts: [fact]}} =
             WorkArchiveService.read(work.id, args["facet"], 0, args["target_ref"])

    assert %{"ref" => ^ref, "data" => %{"design" => %{"ending" => ^text}}} = fact

    assert context["current_work_direction"]["outline"]["material_version"] ==
             fact["material_version"]

    assert {:ok, ^profile} = WorkArchiveService.creation_overview(other.id)
  end

  test "actual candidate, decision, persisted outline and later chapter design share identities",
       %{work: work, session: session} do
    ref = "main_outline:" <> work.id

    input = %{
      "main_outline" => %{
        "target_ref" => ref,
        "synopsis" => "查账追索真相",
        "plot_points" => [
          %{"mode" => "create", "content" => "发现假账"},
          %{"mode" => "create", "content" => "调查证人"}
        ]
      }
    }

    assert {:ok, before} = WorkArchiveRepo.outline_snapshot(work.id)
    assert before.main_outline == %{} and before.chapters == [] and before.volumes == []
    assert {:ok, initial_version} = Outline.owner_version(before, ref)

    # VS-00J: when the entire design is actually absent, the application may
    # establish that empty basis without requiring a redundant model read.
    initial = propose(work, session, "propose_outline", input, read_request(work, session, []))
    assert %{"artifact_type" => "outline", "artifact_id" => aid} = initial.artifact

    assert [
             %{
               "target_ref" => ^ref,
               "source_version" => ^initial_version,
               "observation_refs" => []
             }
           ] = initial.artifact["payload"]["basis"]

    assert {:ok, ^before} = WorkArchiveRepo.outline_snapshot(work.id)
    {receipt, decide} = accept(work, session, initial)
    assert {:ok, canon} = WorkArchiveRepo.outline_snapshot(work.id)
    assert canon.chapters == [] and canon.volumes == []
    assert canon.main_outline["source_ref"] == "artifact:" <> aid

    # An existing formal design is not covered by the first-design exception.
    changed = %{"main_outline" => %{"target_ref" => ref, "synopsis" => "擅自替换既有大纲"}}

    assert %{artifact: nil, observation: %{status: "unavailable"}} =
             propose(work, session, "propose_outline", changed, read_request(work, session, []))

    assert {:ok, ^canon} = WorkArchiveRepo.outline_snapshot(work.id)

    proposed_nodes = initial.artifact["payload"]["main_outline"]["plot_points"]

    assert Enum.map(canon.main_outline["plot_points"], &("plot_point:" <> &1["id"])) ==
             Enum.map(proposed_nodes, & &1["target_ref"])

    assert [%{"target_ref" => ^ref, "before_version" => prior, "after_version" => after_version}] =
             receipt["effect"]["material_versions"]

    assert {:ok, ^prior} = Outline.owner_version(before, ref)
    assert {:ok, ^after_version} = Outline.owner_version(canon, ref)
    assert prior != after_version

    assert {:ok, %{facts: [%{"data" => %{"design" => design}}]}} =
             WorkArchiveService.read(work.id, "outline", 0, ref)

    assert design["synopsis"] == "查账追索真相"
    assert WorkArchiveRepo.profile(work.id).main_outline_text =~ "发现假账"
    refute WorkArchiveRepo.profile(work.id).main_outline_text =~ "plot_point:"

    assert {:ok, %{"action_status" => "adopted", "duplicate" => true}} = decide.()

    {structure, _, _} = seed_outline(work, session, [{"第一卷", Enum.map(1..12, &"计划#{&1}")}])
    rows = toc_chapters(work)
    assert Enum.map(rows, & &1.seq) == Enum.to_list(1..12)
    assert [%{id: vid}] = ReadingProjectionRepo.toc(work.id).volumes
    assert Enum.all?(rows, &(&1.volume_ref == "volume:" <> vid))

    assert Enum.map(structure.artifact["payload"]["designs"] |> Enum.drop(1), & &1["target_ref"]) ==
             Enum.map(rows, &("chapter:" <> &1.id))

    [chapter | _] = rows
    write_existing_chapter(work, session, chapter.id, "雨声落在窗沿。")
    assert {:ok, prose_before} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)
    chapter_ref = "chapter:" <> chapter.id

    edit = %{
      "designs" => [
        %{
          "target_ref" => chapter_ref,
          "plan_direction" => %{
            "emotion" => "紧张",
            "scene_plans" => [%{"mode" => "create", "title" => "调查计划"}]
          }
        }
      ]
    }

    assert %{artifact: nil, observation: %{status: "unavailable"}} =
             propose(work, session, "propose_outline", edit, nil)

    revised =
      propose(work, session, "propose_outline", edit, outline_read(work, session, chapter_ref))

    accept(work, session, revised)

    assert {:ok, final} = WorkArchiveRepo.outline_snapshot(work.id)
    actual = Enum.find(final.chapters, &(&1.id == chapter.id))
    assert actual.plan_direction["emotion"] == "紧张"
    assert [%{"id" => scene_plan_id}] = actual.plan_direction["scene_plans"]

    assert {:ok, %{facts: [%{"data" => %{"node" => node, "owner_ref" => ^chapter_ref}}]}} =
             WorkArchiveService.read(work.id, "outline", 0, "scene_plan:" <> scene_plan_id)

    assert node["title"] == "调查计划"
    assert Enum.map(toc_chapters(work), & &1.id) == Enum.map(rows, & &1.id)
    assert {:ok, prose_after} = ReadingProjectionRepo.chapter_content(chapter.id, work.id)
    assert prose_before.content == prose_after.content
    assert prose_before.base_hash == prose_after.base_hash
    assert Enum.map(prose_before.scenes, & &1.id) == Enum.map(prose_after.scenes, & &1.id)
    assert Repo.aggregate(from(s in Scene, where: s.work_id == ^work.id), :count) == 1
  end

  test "按原件读回较早的全书稿，未采纳节点不能改正式大纲，采用后只改正式节点",
       %{work: work, session: session} do
    ref = "main_outline:" <> work.id

    draft = fn text, nodes, request ->
      main = %{"target_ref" => ref, "synopsis" => text, "plot_points" => nodes}
      propose(work, session, "propose_outline", %{"main_outline" => main}, request)
    end

    create = fn text -> %{"mode" => "create", "content" => text} end

    revise = fn target, text ->
      %{"mode" => "update", "target_ref" => target, "content" => text}
    end

    first = draft.("死因不明", [create.("儿子烧了旧账")], read_request(work, session, []))
    first_action = persist(work, session, first.artifact)
    second = draft.("父亲死于意外", [create.("儿子交出旧账")], read_request(work, session, []))
    second_action = persist(work, session, second.artifact)
    older = "artifact:" <> first_action["target_ref"]

    request =
      read_request(work, session, [
        {"search_deliveries", %{"query" => "儿子烧了旧账"}},
        {"read_delivery", %{"artifact_ref" => older}}
      ])

    assert [%{content: %{"facts" => [%{"ref" => ^older, "data" => %{"payload" => payload}}]}}] =
             Enum.filter(
               RequestIR.Observation.usable_observations(request),
               &(&1.content["tool"] == "read_delivery")
             )

    assert payload == first.artifact["payload"]
    [node] = payload["main_outline"]["plot_points"]
    assert node["content"] == "儿子烧了旧账"

    failed = draft.("仍未查明", [revise.(node["target_ref"], "儿子带走旧账")], request)
    assert failed.artifact == nil

    assert %{
             "error_code" => "outline_target_unavailable",
             "path" => "main_outline.plot_points[0]"
           } =
             failed.observation.content

    assert {:ok, before} = WorkArchiveRepo.outline_snapshot(work.id)
    assert before.main_outline == %{}

    revised = draft.("死因不明", [create.("儿子带走旧账")], request)
    assert {:ok, ^before} = WorkArchiveRepo.outline_snapshot(work.id)
    accept(work, session, revised)
    assert {:ok, current} = WorkArchiveRepo.outline_snapshot(work.id)
    assert current.main_outline["source_ref"] == "artifact:" <> revised.artifact["artifact_id"]
    assert [%{"id" => id, "content" => "儿子带走旧账"}] = current.main_outline["plot_points"]

    for action <- [first_action, second_action] do
      assert {:error, :outline_basis_stale} =
               delivery_decision_fixture(work.id, session.id, action).()
    end

    correction = revise.("plot_point:" <> id, "儿子带走半本旧账")
    changed = draft.("死因不明", [correction], outline_read(work, session, ref))
    assert {:ok, ^current} = WorkArchiveRepo.outline_snapshot(work.id)
    accept(work, session, changed)
    assert {:ok, final} = WorkArchiveRepo.outline_snapshot(work.id)
    assert [%{"id" => ^id, "content" => "儿子带走半本旧账"}] = final.main_outline["plot_points"]
  end

  test "two real candidates based on the same owner cannot overwrite the newly adopted design",
       %{work: work, session: session} do
    ref = "main_outline:" <> work.id
    input = fn text -> %{"main_outline" => %{"target_ref" => ref, "synopsis" => text}} end

    seed =
      propose(work, session, "propose_outline", input.("初始方向"), outline_read(work, session, ref))

    accept(work, session, seed)

    first =
      propose(
        work,
        session,
        "propose_outline",
        input.("作者确认的新方向"),
        outline_read(work, session, ref)
      )

    second =
      propose(
        work,
        session,
        "propose_outline",
        input.("另一旧基线方向"),
        outline_read(work, session, ref)
      )

    assert first.observation.status == "ok" and second.observation.status == "ok"
    first_action = persist(work, session, first.artifact)
    second_action = persist(work, session, second.artifact)

    assert {:ok, %{"action_status" => "adopted"}} =
             delivery_decision_fixture(work.id, session.id, first_action).()

    assert {:error, :outline_basis_stale} =
             delivery_decision_fixture(work.id, session.id, second_action).()

    assert {:ok, canon} = WorkArchiveRepo.outline_snapshot(work.id)
    assert canon.main_outline["synopsis"] == "作者确认的新方向"
    assert canon.main_outline["source_ref"] == "artifact:" <> first.artifact["artifact_id"]

    assert [%{"artifact_id" => unresolved}] =
             Enum.filter(
               AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert unresolved == second.artifact["artifact_id"]
  end

  @tag independent_transaction: true
  test "failure after a chapter slot is freed and before final order commits restores the whole directory",
       %{work: work, session: session} do
    seed_outline(work, session, [{"卷", ~w(A B C)}])
    assert {:ok, before} = WorkArchiveRepo.outline_snapshot(work.id)
    assert [%{id: vid}] = ReadingProjectionRepo.toc(work.id).volumes
    assert [a, _b, c] = toc_chapters(work)

    operations =
      [
        %{
          "op" => "move_slot",
          "slot_ref" => c.slot_ref,
          "owner_ref" => "volume:" <> vid,
          "position" => %{"kind" => "first"}
        }
      ] ++
        create_ops("chapter", "volume:" <> vid, "new", "新章", %{
          "kind" => "after",
          "anchor_slot_ref" => a.slot_ref
        })

    p =
      propose(
        work,
        session,
        "propose_outline",
        %{"structure" => %{"operations" => operations}},
        structure_read(work, session)
      )

    assert p.observation.status == "ok"
    action = persist(work, session, p.artifact)
    decide = delivery_decision_fixture(work.id, session.id, action)
    aid = p.artifact["artifact_id"]

    # The final group has four positions. The production SlotStore must first
    # release changed positions to temporary positive sequences above that range.
    # Abort the second actual release, proving the first write already occurred.
    Repo.query!("""
    CREATE TEMP TRIGGER b93_reject_outline_decision
    BEFORE UPDATE OF seq ON chapter_slots
    WHEN NEW.work_id = '#{work.id}' AND NEW.seq > 4
      AND EXISTS(SELECT 1 FROM chapter_slots WHERE work_id = '#{work.id}' AND seq > 4)
    BEGIN
      SELECT RAISE(ABORT, 'b93_reorder_rejected_after_slot_move');
    END;
    """)

    try do
      assert_raise Exqlite.Error, ~r/b93_reorder_rejected_after_slot_move/, fn ->
        decide.()
      end

      assert {:ok, ^before} = WorkArchiveRepo.outline_snapshot(work.id)

      assert [%{"artifact_id" => ^aid, "pending" => true, "outcome" => nil}] =
               Enum.filter(
                 AdoptionRepository.delivery_history(work.id).deliveries,
                 & &1["pending"]
               )

      refute Enum.any?(
               InteractionRepo.committed_adoption_decisions(work.id, session.id, [], []),
               &(&1["artifact_ref"] == "artifact:" <> aid)
             )
    after
      Repo.query!("DROP TRIGGER IF EXISTS b93_reject_outline_decision")
    end

    assert {:ok, %{"action_status" => "adopted"}} = decide.()

    assert Enum.map(toc_chapters(work), &{&1.seq, &1.title}) == [
             {1, "C"},
             {2, "A"},
             {3, "新章"},
             {4, "B"}
           ]
  end

  @tag independent_transaction: true
  test "a failure after the combined outline and directory writes rolls back the real decision transaction",
       %{work: work, session: session} do
    ref = "main_outline:" <> work.id

    input = %{
      "main_outline" => %{"target_ref" => ref, "synopsis" => "组合事务设计"},
      "structure" => %{
        "operations" =>
          create_ops("volume", "work:" <> work.id, "volume", "第一卷") ++
            Enum.flat_map(1..3, &create_ops("chapter", "local:volume", "c#{&1}", "事务章#{&1}"))
      }
    }

    request =
      read_request(work, session, [
        {"read_archive", %{"facet" => "structure"}},
        {"read_archive", %{"facet" => "outline", "target_ref" => ref}}
      ])

    proposed = propose(work, session, "propose_outline", input, request)
    assert proposed.observation.status == "ok"
    action = persist(work, session, proposed.artifact)
    decide = delivery_decision_fixture(work.id, session.id, action)
    aid = proposed.artifact["artifact_id"]
    turn = proposed.artifact["source_turn_ref"]
    assert {:ok, before} = WorkArchiveRepo.outline_snapshot(work.id)

    Repo.query!("""
    CREATE TEMP TRIGGER b93_reject_outline_decision
    BEFORE INSERT ON interactions
    WHEN NEW.work_id = '#{work.id}' AND NEW.source_type = 'artifact' AND json_extract(NEW.content, '$.author_decision.source_turn_ref') = '#{turn}'
    BEGIN
      SELECT CASE
        WHEN EXISTS(SELECT 1 FROM works WHERE id = '#{work.id}'
                    AND json_extract(planning_direction, '$.main_outline.synopsis') = '组合事务设计')
         AND (SELECT count(*) FROM volumes WHERE work_id = '#{work.id}') = 1
         AND (SELECT count(*) FROM chapters WHERE work_id = '#{work.id}') = 3
         AND (SELECT count(*) FROM volume_slots WHERE work_id = '#{work.id}' AND volume_id IS NOT NULL) = 1
         AND (SELECT count(*) FROM chapter_slots WHERE work_id = '#{work.id}' AND chapter_id IS NOT NULL) = 3
        THEN RAISE(ABORT, 'b93_decision_rejected_after_combined_effect')
        ELSE RAISE(ABORT, 'b93_expected_combined_effect_missing')
      END;
    END;
    """)

    try do
      assert_raise Exqlite.Error, ~r/b93_decision_rejected_after_combined_effect/, fn ->
        decide.()
      end

      assert {:ok, ^before} = WorkArchiveRepo.outline_snapshot(work.id)

      assert [%{"artifact_id" => ^aid, "pending" => true, "outcome" => nil}] =
               Enum.filter(
                 AdoptionRepository.delivery_history(work.id).deliveries,
                 & &1["pending"]
               )

      assert Enum.filter(
               AdoptionRepository.delivery_history(work.id).deliveries,
               &(not &1["pending"])
             ) == []

      assert InteractionRepo.committed_adoption_decisions(work.id, session.id, [], []) == []
    after
      Repo.query!("DROP TRIGGER IF EXISTS b93_reject_outline_decision")
    end

    assert {:ok, %{"action_status" => "adopted"}} = decide.()

    assert {:ok, adopted} = WorkArchiveRepo.outline_snapshot(work.id)
    assert adopted.main_outline["synopsis"] == "组合事务设计"
    assert length(adopted.volumes) == 1
    assert Enum.map(toc_chapters(work), & &1.seq) == [1, 2, 3]

    assert [%{"artifact_ref" => "artifact:" <> ^aid}] =
             InteractionRepo.committed_adoption_decisions(work.id, session.id, [], [])
  end

  test "legacy candidate is visible but not executable and creates no chapter", %{
    work: work,
    session: session
  } do
    artifact = %{
      "artifact_id" => ID.unique("art"),
      "artifact_type" => "outline",
      "source_turn_ref" => ID.unique("turn"),
      "title" => "旧大纲",
      "payload" => %{"chapters" => "非法旧格式"}
    }

    action = persist(work, session, artifact)

    assert [entry] =
             Enum.filter(
               AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert Enum.sort(Enum.map(entry["eligible_effects"], & &1["action_type"])) ==
             ["discard"]

    assert {:error, :adoption_action_unavailable} =
             delivery_decision_fixture(work.id, session.id, action).()

    assert Repo.aggregate(from(c in Chapter, where: c.work_id == ^work.id), :count) == 0
    assert Repo.aggregate(from(v in Volume, where: v.work_id == ^work.id), :count) == 0
  end
end
