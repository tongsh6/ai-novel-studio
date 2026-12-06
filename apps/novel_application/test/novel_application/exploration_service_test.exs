defmodule NovelApplication.ExplorationServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox

  import NovelApplication.TestChapterReadFixtures

  alias NovelApplication.{
    AdoptionWorkflow,
    ExplorationService,
    ObservationQualification,
    WorkService
  }

  alias NovelDomain.ProseFormatting
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.Enums.MemorySourceType
  alias NovelFoundation.Enums.MemoryStatus
  alias NovelFoundation.Enums.MemoryType
  alias NovelPersistence.{ReadingProjectionRepo, Repo}
  alias NovelPersistence.Schemas.{Chapter, ChapterSummary, Draft, MemoryItem, Scene, Volume}

  setup do
    :ok = Sandbox.checkout(Repo)
    :ok
  end

  @prose "陈九斤蹲在矿区的出气口边上，把今天的灵气账单摊开在膝盖上。宗门的抽成又涨到了七成。"

  test "catalog 与 prompt 段是同一真源" do
    names = ExplorationService.tool_names()

    assert names ==
             ~w(prose_search chapter_read archive_read session_adoptions session_message_search session_message_read memory_recall)

    section = ExplorationService.catalog_section()
    assert section =~ "## 探索目录"
    Enum.each(names, fn name -> assert section =~ name end)
  end

  test "prose_search：命中带章出处片段；未命中诚实说明" do
    work_id = seed_work_with_prose()

    assert {:ok, observation} = ExplorationService.run(work_id, "prose_search", "灵气账单")
    assert observation.tool == "prose_search"
    assert observation.summary =~ "灵气账单"
    assert observation.summary =~ "第01章"
    assert [ref | _] = observation.refs
    assert ref =~ "chapter:"

    assert {:ok, miss} = ExplorationService.run(work_id, "prose_search", "剑冢秘藏")
    assert miss.summary =~ "未检索到"
    assert miss.refs == []

    miss_payload = projected_observation(work_id, miss)
    assert miss_payload["content"]["query"] == "剑冢秘藏"
    assert miss_payload["content"]["facts"] == %{"hit_count" => 0}
    assert miss_payload["coverage"]["exhaustive"] == false
    assert miss_payload["coverage"]["coverage_note"] =~ "未命中不证明对象或情节不存在"
    assert miss_payload["coverage"]["coverage_note"] =~ "零命中不能证明人物未出场、无戏份"
    assert miss_payload["coverage"]["coverage_note"] =~ "非穷尽返回结果"

    hit_payload = projected_observation(work_id, observation)
    assert hit_payload["coverage"]["coverage_note"] =~ "命中片段不是全文"
    assert hit_payload["content"]["summary"] == observation.summary
  end

  test "搜索返回可直接调用的真实章读坐标、多处命中及完整性边界" do
    first = "灯油气味刺鼻。\n" <> String.duplicate("竹", 90) <> "\n灯油配方：两份菜籽油兑一份芝麻油。"
    {work_id, first_id} = seed_work_with_chapter("同名章", first)

    {_work_id, second_id} =
      seed_work_with_chapter("同名章", "账本写着另一种灯油配方。", work_id: work_id, seq: 2)

    {_other_work, other_id} = seed_work_with_chapter("别的作品", "灯油配方：无关。")

    assert {:ok, found} = ExplorationService.run(work_id, "prose_search", "灯油")
    assert found.facts.hit_count == 2
    payload = projected_observation(work_id, found)
    assert payload["coverage"]["count_unit"] == "chapter"
    assert payload["coverage"]["more_chapters"] == false
    assert payload["coverage"]["exhaustive"] == false
    assert payload["content"]["summary"] =~ "两份菜籽油兑一份芝麻油"

    entries = payload["coverage"]["items"]

    assert Enum.sort(Enum.map(entries, & &1["chapter_ref"])) ==
             Enum.sort(["chapter:#{first_id}", "chapter:#{second_id}"])

    refute "chapter:#{other_id}" in payload["source_refs"]

    item = Enum.find(entries, &(&1["chapter_ref"] == "chapter:#{first_id}"))
    assert item["source_kind"] == "accepted_prose"
    assert item["literal_match_count"] == 2
    assert item["literal_matches_truncated"] == false
    assert item["literal_match_ranges"] |> length() == 2
    assert length(item["excerpts"]) == 2
    assert Enum.any?(item["excerpts"], &String.contains?(&1["text"], "两份菜籽油兑一份芝麻油"))

    assert Enum.all?(item["excerpts"], fn %{
                                            "byte_range" => %{"start" => start, "end" => stop},
                                            "text" => text
                                          } ->
             String.valid?(text) and text == binary_part(first, start, stop - start)
           end)

    assert item["read_request"]["tool"] == "chapter_read"

    assert Jason.decode!(item["read_request"]["query"]) ==
             %{"chapter_ref" => "chapter:#{first_id}", "offset" => 0}

    assert {:ok, page} =
             ExplorationService.run(
               work_id,
               item["read_request"]["tool"],
               item["read_request"]["query"]
             )

    assert page_body(page) == first
    assert page.source_hash == item["source_hash"]
    assert page.prose_total_chars == item["prose_total_chars"]

    assert Enum.all?(item["literal_match_ranges"], fn %{"start" => start, "end" => stop} ->
             binary_part(page_body(page), start, stop - start) == "灯油"
           end)

    assert {:ok, miss} = ExplorationService.run(work_id, "prose_search", "找不到")
    assert miss.coverage.items == []
    assert miss.coverage.more_chapters == false
  end

  test "后置命中位于长章第二页，来源入口只供应真实首读，不越过续读门禁" do
    prefix = String.duplicate("竹", 6_001)
    ending = "史料：旧账记载某种配方。"
    body = prefix <> ending
    {work_id, chapter_id} = seed_work_with_chapter("旧账", body)
    assert {:ok, search} = ExplorationService.run(work_id, "prose_search", "配方")
    [hit] = search.coverage.items
    assert hit.chapter_ref == "chapter:#{chapter_id}"
    assert hit.literal_match_count == 1
    assert hd(hit.literal_match_ranges).start > byte_size(String.slice(body, 0, 6_000))
    assert Jason.decode!(hit.read_request.query)["offset"] == 0

    assert {:ok, page1} = ExplorationService.run(work_id, "chapter_read", hit.read_request.query)
    assert page_body(page1) == String.slice(body, 0, 6_000)
    assert page1.source_hash == hit.source_hash
    assert page1.next_offset == 6_000

    assert {:ok, page2} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{
                 chapter_ref: hit.chapter_ref,
                 offset: page1.next_offset
               })
             )

    assert page_body(page1) <> page_body(page2) == body
    assert page2.source_hash == hit.source_hash
    assert page2.next_offset == nil
  end

  test "有界正文搜索/记忆列表当前资格：真实空、未变、新事实和失效版本" do
    work_id = seed_work_with_prose()

    read = fn tool, query, id ->
      assert {:ok, raw} = ExplorationService.run(work_id, tool, query)

      NovelCommon.RequestIR.observation_block(
        "actual-read",
        ExplorationService.request_observation(
          Map.put(raw, :observation_ref, "observation:" <> id)
        )
      )
    end

    search = read.("prose_search", "灵气账单", "search-old")
    miss = read.("prose_search", "通行证", "search-empty")
    assert search.coverage["exhaustive"] == false
    assert map_size(search.versions) == 1
    assert miss.source_refs == []
    assert miss.content["facts"]["hit_count"] == 0

    assert ObservationQualification.coverage(work_id, [search, miss]) == %{
             "observation:search-old" => %{"status" => "partial"},
             "observation:search-empty" => %{"status" => "partial"}
           }

    draft = Repo.get_by!(Draft, work_id: work_id)
    Repo.query!("UPDATE drafts SET content = ? WHERE id = ?", ["他拿出一张通行证。", draft.id])

    assert ObservationQualification.coverage(work_id, [search, miss]) == %{
             "observation:search-old" => %{"status" => "stale"},
             "observation:search-empty" => %{"status" => "stale"}
           }

    assert [fresh_ref] = read.("prose_search", "通行证", "search-new").source_refs
    assert fresh_ref in search.source_refs

    empty = read.("memory_recall", "潮汐门槛", "memory-empty")
    assert empty.source_refs == []
    memory = insert_memory(work_id, MemoryType.world_rule(), "潮汐门槛只在雨夜开启")

    assert ObservationQualification.coverage(work_id, [empty]) ==
             %{"observation:memory-empty" => %{"status" => "stale"}}

    selected = read.("memory_recall", "潮汐门槛", "memory-old")

    assert ObservationQualification.coverage(work_id, [selected]) ==
             %{"observation:memory-old" => %{"status" => "partial"}}

    memory
    |> Ecto.Changeset.change(content: "潮汐门槛只在雪夜开启", version: memory.version + 1)
    |> Repo.update!()

    assert ObservationQualification.coverage(work_id, [selected]) ==
             %{"observation:memory-old" => %{"status" => "stale"}}
  end

  test "章读当前资格按实际供应页核对：无关摘要不误伤，同页摘要、设计及正文变化失效" do
    {work_id, chapter_id} = seed_work_with_chapter("第01章：夜账", @prose)

    {^work_id, other_id} =
      seed_work_with_chapter("第02章：灯楼", "灯芯未灭。", work_id: work_id, seq: 2)

    ref = "chapter:#{chapter_id}"

    read = fn id ->
      assert {:ok, raw} = ExplorationService.run(work_id, "chapter_read", ref)

      NovelCommon.RequestIR.observation_block(
        "actual-read-#{id}",
        ExplorationService.request_observation(
          Map.put(raw, :observation_ref, "observation:" <> id)
        )
      )
    end

    qualify = fn observation, status ->
      assert ObservationQualification.coverage(work_id, [observation]) ==
               %{observation.content["observation_ref"] => %{"status" => status}}
    end

    original = read.("before-summary")
    assert original.coverage["chapter_summary"]["status"] == "unavailable"
    qualify.(original, "complete")

    for id <- [other_id, chapter_id] do
      assert {:ok, _summary} =
               NovelPersistence.ChapterSummaryRepo.insert(%{
                 work_id: work_id,
                 chapter_id: id,
                 status: AdoptionStatus.accepted(),
                 summary_text: "后台依据已采纳正文补出的摘要。",
                 material_scope: "chapter",
                 source_ref: "summary_repair:#{id}"
               })

      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, ref) == @prose
      qualify.(original, if(id == other_id, do: "complete", else: "stale"))
    end

    fresh = read.("after-summary")
    assert fresh.coverage["chapter_summary"]["source_ref"] != nil
    assert fresh.versions == original.versions

    assert ObservationQualification.coverage(work_id, [original, fresh]) == %{
             "observation:before-summary" => %{"status" => "stale"},
             "observation:after-summary" => %{"status" => "complete"}
           }

    chapter = Repo.get!(Chapter, chapter_id)

    chapter
    |> Chapter.changeset(%{plan_direction: %{"plot_progress" => "东门改为西门"}})
    |> Repo.update!()

    qualify.(fresh, "stale")
    after_design = read.("after-design")
    qualify.(after_design, "complete")

    draft =
      Repo.get_by!(Draft,
        work_id: work_id,
        scene_id: Repo.get_by!(Scene, chapter_id: chapter_id).id
      )

    Repo.query!(
      "UPDATE drafts SET content = ?, revision = ? WHERE id = ?",
      ["新的已采纳正文。", draft.revision + 1, draft.id]
    )

    qualify.(after_design, "stale")
    after_prose = read.("after-prose")
    qualify.(after_prose, "complete")

    {:ok, foreign} = WorkService.create(%{"title" => "另一个作品"})

    assert ObservationQualification.coverage(foreign.id, [after_prose]) ==
             %{"observation:after-prose" => %{"status" => "stale"}}
  end

  test "chapter_read：三态渲染（设计计划/章摘要/已采纳正文）；找不到时列出现有章节" do
    work_id = seed_work_with_prose()

    assert {:ok, observation} = ExplorationService.run(work_id, "chapter_read", "第01章")
    # 实现态正文
    assert observation.summary =~ "【正文】"
    assert observation.summary =~ "灵气账单"
    assert observation.summary =~ "有效字数"
    # 设计态与压缩层缺席时诚实说明
    assert observation.summary =~ "【计划】（本章尚无结构化章细纲）"
    assert observation.coverage.chapter_plan.status == "unavailable"
    refute Map.has_key?(observation.coverage.chapter_plan, :returned_graphemes)
    refute Map.has_key?(observation.coverage.chapter_plan, :source_ref)
    assert observation.summary =~ "【摘要】（尚无章摘要）"

    assert {:ok, miss} = ExplorationService.run(work_id, "chapter_read", "第99章")
    assert miss.summary =~ "没有找到"
    assert [%{title: "第01章：底层灵气账单"}] = miss.facts.chapters
  end

  test "chapter_read：结构化章计划与治理摘要在场时按段渲染（CP5b 补面 A/B）" do
    work_id = seed_work_with_prose()

    chapter =
      Chapter
      |> Repo.all()
      |> Enum.find(&(&1.work_id == work_id))

    chapter
    |> Chapter.changeset(%{
      plan_direction: %{
        "chapter_role" => "推进章",
        "plot_progress" => "主角发现灵气带宽被公司暗中抽走",
        "emotion" => "压抑中带爆发",
        "ending_hook" => "灵气账单上浮现出陌生的扣费条目",
        "scene_plans" => [
          %{
            "title" => "对账",
            "goal" => "确认暗扣",
            "agendas" => "主角要证据",
            "emotion" => "压抑",
            "opposition" => "摊主拖延",
            "turn" => "残页暴露",
            "consequence" => "暗扣坐实",
            "reader_learns" => "公司抽走频段",
            "protagonist_learns" => "账单编号",
            "remains_hidden" => "幕后主使",
            "surface_topic" => "对账寒暄",
            "hidden_conflict" => "互相试探",
            "sensory" => "潮湿霉味、风扇噪音"
          },
          %{"title" => "夜巡"}
        ],
        "chapter_mission" => %{
          "mission_id" => "cm_1",
          "statement" => "本章必须让暗扣被确认。",
          "must_advance" => [%{"text" => "确认暗扣"}],
          "must_avoid" => [%{"text" => "不揭示幕后"}],
          "status" => "AUTHOR_EDITED",
          "source" => "author"
        }
      }
    })
    |> Repo.update!()

    %ChapterSummary{}
    |> ChapterSummary.changeset(%{
      work_id: work_id,
      chapter_id: chapter.id,
      status: AdoptionStatus.accepted(),
      summary_text: "主角在矿区核对账单，确认宗门抽成异常。"
    })
    |> Repo.insert!()

    assert {:ok, observation} = ExplorationService.run(work_id, "chapter_read", "第01章")
    assert observation.summary =~ "【计划】功能定位：推进章"
    assert observation.summary =~ "情节推进：主角发现灵气带宽被公司暗中抽走"
    assert observation.summary =~ "章尾断章：灵气账单上浮现出陌生的扣费条目"
    # NEM04 刀③探索面同步律：规划落库的逐场三槽在判断循环内可读。
    # B11C CP1：VS-00E §1 场级结构子槽同批可读（缺子槽不渲染）。
    assert observation.summary =~
             "场次计划：对账（目标：确认暗扣；议程：主角要证据；情绪：压抑；阻力：摊主拖延；转折：残页暴露；后果：暗扣坐实；读者得知：公司抽走频段；主角得知：账单编号；仍隐藏：幕后主使；对白表面：对账寒暄；潜台词：互相试探；感官：潮湿霉味、风扇噪音） / 夜巡"

    # WR01b 探索面同步律：落章计划的本章使命与裁决状态在判断循环内可读。
    assert observation.summary =~ "【本章使命】本章必须让暗扣被确认。（作者改写）；必须推进：确认暗扣；不得：不揭示幕后"
    assert observation.coverage.chapter_mission.source_ref == "chapter:#{chapter.id}"
    assert observation.summary =~ "【摘要】主角在矿区核对账单，确认宗门抽成异常。"
  end

  test "archive_read：五个档案面可读，未知面诚实报错" do
    work_id = seed_work_with_prose()
    insert_memory(work_id, MemoryType.foreshadowing(), "灵脉泵站的白色管道走向内门")

    assert {:ok, profile} = ExplorationService.run(work_id, "archive_read", "profile")
    assert profile.summary =~ "灵气矿工"

    assert {:ok, foreshadowing} = ExplorationService.run(work_id, "archive_read", "foreshadowing")
    assert foreshadowing.summary =~ "灵脉泵站"

    assert {:ok, stats} = ExplorationService.run(work_id, "archive_read", "stats")
    assert stats.summary =~ "总字数"

    assert {:error, {:unknown_archive_facet, "secret_facet", _facets}} =
             ExplorationService.run(work_id, "archive_read", "secret_facet")
  end

  test "archive_read：记忆类面按类型枚举（CP5b 补面 C）" do
    work_id = seed_work_with_prose()
    insert_memory(work_id, MemoryType.current_state(), "陈九斤当前欠费三个月，被限制进入内门")
    insert_memory(work_id, MemoryType.relationship(), "陈九斤与调频师阿绫是互相试探的盟友")
    insert_memory(work_id, MemoryType.author_preference(), "打斗场面偏好短句与具象动作")

    assert {:ok, state} = ExplorationService.run(work_id, "archive_read", "current_state")
    assert state.summary =~ "欠费三个月"

    assert {:ok, relationship} = ExplorationService.run(work_id, "archive_read", "relationships")
    assert relationship.summary =~ "调频师阿绫"

    assert {:ok, preference} = ExplorationService.run(work_id, "archive_read", "preferences")
    assert preference.summary =~ "短句与具象动作"
  end

  test "memory_recall：检索确认记忆；未知工具诚实报错" do
    work_id = seed_work_with_prose()
    insert_memory(work_id, MemoryType.world_rule(), "灵气按吨计费，欠费者禁入内门")

    assert {:ok, observation} = ExplorationService.run(work_id, "memory_recall", "灵气")
    assert observation.summary =~ "灵气"

    assert {:error, {:unknown_exploration_tool, "time_travel"}} =
             ExplorationService.run(work_id, "time_travel", "任何")
  end

  # ── B24 CP1：chapter_read 观察 v2（chapter_ref 唯一寻址 + 分段预算 + 续读） ──
  # 契约：tasks/slices/B24-exploration-chapter-full-read.md §1.1；
  # 不变量 I-EXPLORE-READ-1..9。

  @long_title "灰烬中的手印"

  test "chapter_read 只携带当前页实际读到的采纳稿版本" do
    first_prose = String.duplicate("烬", 5999) <> "\r"
    {work_id, chapter_id} = seed_work_with_chapter(@long_title, first_prose)
    first_scene = Repo.get_by!(Scene, chapter_id: chapter_id, seq: 1)
    first_draft = Repo.get_by!(Draft, scene_id: first_scene.id)

    second_scene =
      %Scene{}
      |> Scene.changeset(%{work_id: work_id, chapter_id: chapter_id, title: "场2", seq: 2})
      |> Repo.insert!()

    second_draft =
      %Draft{}
      |> Draft.changeset(%{
        work_id: work_id,
        scene_id: second_scene.id,
        content: "井底浮现第二枚手印",
        status: AdoptionStatus.accepted(),
        revision: 3
      })
      |> Repo.insert!()

    # 合法未写场：只有 Scene，没有采纳稿（Draft changeset 不接受空正文）。
    %Scene{}
    |> Scene.changeset(%{work_id: work_id, chapter_id: chapter_id, title: "场3", seq: 3})
    |> Repo.insert!()

    chapter_ref = "chapter:#{chapter_id}"
    canonical = first_draft.content <> "\n\n" <> second_draft.content

    assert {:ok, context} = AdoptionWorkflow.chapter_revision_context(work_id, chapter_ref)
    assert context.base_text == canonical
    assert ReadingProjectionRepo.accepted_chapter_prose(work_id, chapter_ref) == canonical

    assert {:ok, page1} = ExplorationService.run(work_id, "chapter_read", chapter_ref)
    assert page1.prose_range == %{start: 1, end: 6000}
    assert page1.next_offset == 6000
    assert page1.versions == %{"draft:#{first_draft.id}" => first_draft.revision}

    assert page1.draft_version_facts == %{
             "draft:#{first_draft.id}" => %{
               scene_seq: 1,
               status: "ACCEPTED",
               superseded_draft_count: 0,
               revision_kind: "optimistic_lock_token",
               author_version_ordinal: nil
             }
           }

    assert page1.facts.prose_chars == 6010
    assert page1.facts.effective_word_count == 6008

    # 首场末尾 CR 与分隔符首个 LF 合成一个 "\r\n" grapheme，留在首页末；另一个 LF 进续读页。
    assert page_body(page1) == first_draft.content <> "\n"
    assert page_body(page1) |> String.graphemes() |> List.last() == "\r\n"

    query = Jason.encode!(%{chapter_ref: chapter_ref, offset: page1.next_offset})
    assert {:ok, page2} = ExplorationService.run(work_id, "chapter_read", query)
    assert page2.prose_range == %{start: 6001, end: 6010}
    assert page2.next_offset == nil
    assert page2.versions == %{"draft:#{second_draft.id}" => second_draft.revision}

    assert page2.draft_version_facts == %{
             "draft:#{second_draft.id}" => %{
               scene_seq: 2,
               status: "ACCEPTED",
               superseded_draft_count: 0,
               revision_kind: "optimistic_lock_token",
               author_version_ordinal: nil
             }
           }

    assert page2.facts == page1.facts
    assert page_body(page2) |> String.graphemes() |> hd() == "\n"
    assert page_body(page2) == "\n" <> second_draft.content

    restored = page_body(page1) <> page_body(page2)
    assert restored == canonical
    assert restored == context.base_text
    assert restored == ReadingProjectionRepo.accepted_chapter_prose(work_id, chapter_ref)
  end

  test "章读实际供应当前采纳状态与同场历史替换数，不把历史正文或候选当当前版本" do
    {work_id, chapter_id} = seed_work_with_chapter("谷中初醒", "旧版开头")
    scene = Repo.get_by!(Scene, chapter_id: chapter_id)
    old = Repo.get_by!(Draft, scene_id: scene.id)
    old = old |> Draft.supersede_changeset() |> Repo.update!()

    current =
      %Draft{}
      |> Draft.changeset(%{
        work_id: work_id,
        scene_id: scene.id,
        content: "新版开头：张小葵合上武学札记。",
        status: AdoptionStatus.edited_accepted(),
        revision: old.revision + 1
      })
      |> Repo.insert!()

    %Draft{}
    |> Draft.changeset(%{
      work_id: work_id,
      scene_id: scene.id,
      content: "尚未采纳的新稿",
      status: AdoptionStatus.tentative(),
      revision: current.revision + 1
    })
    |> Repo.insert!()

    ref = "chapter:#{chapter_id}"
    draft_ref = "draft:#{current.id}"
    {:ok, read} = ExplorationService.run(work_id, "chapter_read", ref)
    assert read.versions == %{draft_ref => current.revision}

    assert read.draft_version_facts == %{
             draft_ref => %{
               scene_seq: 1,
               status: "EDITED_ACCEPTED",
               superseded_draft_count: 1,
               revision_kind: "optimistic_lock_token",
               author_version_ordinal: nil
             }
           }

    assert page_body(read) == current.content
    refute inspect(read) =~ "旧版开头"
    refute inspect(read) =~ "尚未采纳的新稿"
    refute Map.has_key?(read.versions, "draft:#{old.id}")

    projected = projected_observation(work_id, read)

    assert projected["content"]["draft_version_facts"] == %{
             draft_ref => %{
               "scene_seq" => 1,
               "status" => "EDITED_ACCEPTED",
               "superseded_draft_count" => 1,
               "revision_kind" => "optimistic_lock_token",
               "author_version_ordinal" => nil
             }
           }

    assert projected["versions"] == read.versions

    observed =
      NovelCommon.RequestIR.observation_block(
        "read-current",
        ExplorationService.request_observation(
          Map.put(read, :observation_ref, "observation:current")
        )
      )

    assert ObservationQualification.coverage(work_id, [observed]) ==
             %{"observation:current" => %{"status" => "complete"}}

    # 同场历史元数据变化（没有改变当前正文、版本或其 hash）也不能继续沿用旧版本事实。
    historical = %Draft{
      work_id: work_id,
      scene_id: scene.id,
      status: AdoptionStatus.superseded(),
      content: "另一份历史草稿",
      revision: 1
    }

    Repo.insert!(historical)
    assert ReadingProjectionRepo.accepted_chapter_prose(work_id, ref) == current.content

    assert ObservationQualification.coverage(work_id, [observed]) ==
             %{"observation:current" => %{"status" => "stale"}}
  end

  test "chapter_read v2：长章两页覆盖——首页 6000 + 续读页余量，首尾相接无重叠无缺口" do
    anchor = "末页独有锚点"
    prose = long_prose(7000 - String.length(anchor)) <> anchor
    {work_id, chapter_id} = seed_work_with_chapter(@long_title, prose)
    chapter_ref = "chapter:#{chapter_id}"

    assert {:ok, page1} = ExplorationService.run(work_id, "chapter_read", @long_title)

    assert page1.refs == [chapter_ref]
    assert page1.chapter_ref == chapter_ref
    assert page1.chapter_seq == 1
    assert page1.prose_total_chars == 7000
    assert page1.next_offset == 6000
    assert page1.prose_range == %{start: 1, end: 6000}
    assert page1.source_hash == ProseFormatting.source_hash(prose)
    page1_end = byte_size(String.slice(prose, 0, 6000))
    assert page1.prose_byte_range == %{start: 0, end: page1_end}
    boundary = List.last(page1.target_segments)
    assert boundary.byte_start < page1_end and boundary.byte_end > page1_end

    assert boundary.page_range == %{
             start: String.length(binary_part(prose, 0, boundary.byte_start)) + 1,
             end: 6000
           }

    # 观察首行 = seq + title 双面身份（模型面；ref 在结构字段/索引里）
    assert page1.summary =~ "「#{@long_title}」（第 1 章）"
    assert page1.summary =~ "【正文】第 1–6000 字符 / 共 7000 字符"
    assert page1.summary =~ ~r/（有效字数 \d+）/
    assert String.contains?(page1.summary, String.slice(prose, 0, 6000))
    refute String.contains?(page1.summary, anchor)

    assert page1.summary =~ "【续读】剩余 1000 字符"
    refute page1.summary =~ chapter_ref
    refute page1.summary =~ "chapter_ref"
    refute page1.summary =~ ~s("offset")

    # I-EXPLORE-READ-2：正文页不被设计态材料挤占；整条观察 ≤7200。
    assert String.length(page1.summary) <= 7200

    assert page1.activity_summary =~
             "已阅读章节正文「#{@long_title}」（第 1 章；第 1–6000 字符 / 共 7000 字符；有效字数 "

    assert page1.activity_summary =~ ~r/；有效字数 \d+）。\z/
    refute page1.activity_summary =~ boundary.segment_id
    refute page1.activity_summary =~ "source_hash"

    # 同章续读只消费既有结构身份与下页起点，不解析自然说明。
    continuation = Jason.encode!(%{chapter_ref: page1.chapter_ref, offset: page1.next_offset})
    assert {:ok, page2} = ExplorationService.run(work_id, "chapter_read", continuation)

    assert page2.next_offset == nil
    assert page2.chapter_ref == chapter_ref
    assert page2.prose_total_chars == 7000
    assert page2.prose_range == %{start: 6001, end: 7000}
    assert page2.source_hash == page1.source_hash
    assert page2.prose_byte_range == %{start: page1_end, end: byte_size(prose)}
    assert hd(page2.target_segments).segment_id == boundary.segment_id
    assert page2.summary =~ "「#{@long_title}」（第 1 章）"
    assert page2.summary =~ "【正文】第 6001–7000 字符 / 共 7000 字符"
    assert String.contains?(page2.summary, String.slice(prose, 6000, 1000))
    assert String.contains?(page2.summary, anchor)
    # 续读页不重复计划/摘要，也没有下一页 footer。
    refute page2.summary =~ "【计划】"
    refute page2.summary =~ "【摘要】"
    refute page2.summary =~ "【续读】"
    assert page2.activity_summary == "已阅读章节正文「#{@long_title}」（第 1 章；第 6001–7000 字符 / 共 7000 字符）。"
    # I-EXPLORE-READ-1：页首尾相接 = page1 末字符之后就是 page2 首字符。
    assert page2.prose_range.start == page1.prose_range.end + 1
    assert page2.prose_range.end == page1.prose_total_chars

    first_payload = projected_observation(work_id, page1)
    second_payload = projected_observation(work_id, page2)
    assert first_payload["source_refs"] == [chapter_ref]
    assert first_payload["coverage"]["chapter_ref"] == chapter_ref
    assert first_payload["coverage"]["prose_range"] == %{"start" => 1, "end" => 6000}
    assert first_payload["next_offset"] == 6000
    assert first_payload["content"]["source_hash"] == ProseFormatting.source_hash(prose)
    assert first_payload["content"]["summary"] == page1.summary
    assert second_payload["source_refs"] == [chapter_ref]
    assert second_payload["coverage"]["prose_range"] == %{"start" => 6001, "end" => 7000}
    assert second_payload["next_offset"] == nil
    assert second_payload["content"]["summary"] == page2.summary
    assert first_payload["coverage"]["coverage_note"] =~ "本页供应 1–6000/7000 字符"
    assert second_payload["coverage"]["coverage_note"] =~ "本页供应 6001–7000/7000 字符"
    refute second_payload["coverage"]["coverage_note"] =~ "已覆盖全章"
  end

  test "chapter_read v2：短章一页返回完整正文，无续读 footer" do
    prose = long_prose(1800)
    {work_id, _chapter_id} = seed_work_with_chapter("恐惧体验", prose)

    assert {:ok, observation} = ExplorationService.run(work_id, "chapter_read", "恐惧体验")

    assert observation.next_offset == nil
    assert observation.prose_total_chars == 1800
    assert observation.prose_range == %{start: 1, end: 1800}
    assert observation.summary =~ "「恐惧体验」（第 1 章）"
    assert observation.summary =~ "【正文】第 1–1800 字符 / 共 1800 字符"
    assert String.contains?(observation.summary, prose)
    refute observation.summary =~ "【续读】"

    assert observation.activity_summary =~
             "已阅读章节正文「恐惧体验」（第 1 章；第 1–1800 字符 / 共 1800 字符；有效字数 "

    assert observation.activity_summary =~ ~r/；有效字数 \d+）。\z/
  end

  test "chapter_read：真实ref唯一寻址，非法及跨作品ref不回退且不进入摘要和活动说明" do
    prose = "本作品已经采纳的正文"
    {work_id, chapter_id} = seed_work_with_chapter(@long_title, prose)
    {_other_work, other_id} = seed_work_with_chapter(@long_title, "外作品独有正文")
    chapter_ref = "chapter:#{chapter_id}"
    other_ref = "chapter:#{other_id}"
    expected_chapters = [%{ref: chapter_ref, seq: 1, title: @long_title, has_prose: true}]

    assert {:ok, by_ref} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: chapter_ref, offset: 0})
             )

    assert by_ref.refs == [chapter_ref]
    assert by_ref.chapter_ref == chapter_ref
    assert by_ref.summary =~ prose
    assert by_ref.activity_summary =~ @long_title
    refute by_ref.activity_summary =~ chapter_ref

    for bad_ref <- ["chapter:not-a-uuid", "chapter:", "not-a-ref"] do
      assert {:ok, invalid} =
               ExplorationService.run(
                 work_id,
                 "chapter_read",
                 Jason.encode!(%{chapter_ref: bad_ref, chapter: @long_title, offset: 0})
               )

      assert invalid.outcome == :invalid_query
      assert invalid.summary =~ "章节检索参数无法识别"
      assert invalid.facts.chapters == expected_chapters
      refute invalid.summary =~ "【正文】第"
      refute invalid.summary =~ "chapter_ref"
      refute invalid.summary =~ "{"
      refute invalid.activity_summary =~ bad_ref
    end

    assert {:ok, foreign} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: other_ref, chapter: @long_title, offset: 0})
             )

    assert foreign.outcome == :target_not_found
    assert foreign.summary =~ "没有找到"
    assert foreign.facts.chapters == expected_chapters
    refute other_ref in foreign.refs

    for text <- [foreign.summary, foreign.activity_summary] do
      refute text =~ other_ref
      refute text =~ chapter_ref
      refute text =~ prose
      refute text =~ "外作品独有正文"
      refute text =~ "chapter_ref"
      refute text =~ "{"
    end
  end

  test "未解析标题查询中的短引用或完整引用不成为活动章名，原查询仍在结构观察" do
    {work_id, chapter_id} = seed_work_with_chapter(@long_title, "已定位章节的真实正文")
    chapter_ref = "chapter:#{chapter_id}"

    for query <- [
          "chapter:22660419",
          Jason.encode!(%{chapter: chapter_ref, offset: 0})
        ] do
      assert {:ok, missing} = ExplorationService.run(work_id, "chapter_read", query)
      assert missing.outcome == :target_not_found
      assert missing.query == query
      assert missing.activity_summary == "已检索指定章节：当前作品有 1 章，但没有找到匹配章节。"
      refute missing.summary =~ "chapter:"
      refute missing.activity_summary =~ "chapter:"
      assert projected_observation(work_id, missing)["content"]["query"] == query

      assert ExplorationService.activity_summary(%{tool: "chapter_read", query: query}) ==
               "已完成章节检索。"
    end

    assert {:ok, by_seq} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_seq: 99, offset: 0})
             )

    assert by_seq.activity_summary ==
             "已检索章节「第 99 章」：当前作品有 1 章，但没有找到匹配章节。"

    assert {:ok, success} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: chapter_ref, offset: 0})
             )

    assert success.activity_summary =~ @long_title
    refute success.activity_summary =~ chapter_ref
  end

  test "chapter_read v2：chapter_seq 是 work 内唯一序号（CP3 唯一索引），唯一命中可读" do
    prose = long_prose(400)
    {work_id, chapter_id} = seed_work_with_chapter("唯一序号章", prose, seq: 2)

    # B25 CP3（I-CH-3）：seq 在 work 内唯一由 DB 唯一索引兜底（迁移 20261023000001）——
    # 跨卷同 seq 已不可能存在；防御性歧义分支保留在读取服务里（历史迁移前只读场景）。
    volume = Volume |> Repo.all() |> Enum.find(&(&1.work_id == work_id))

    assert {:error, changeset} =
             %Chapter{}
             |> Chapter.changeset(%{
               work_id: work_id,
               volume_id: volume.id,
               title: "撞号章",
               seq: 2
             })
             |> Repo.insert()

    assert Keyword.has_key?(changeset.errors, :seq)

    assert {:ok, by_seq} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_seq: 2, offset: 0})
             )

    assert by_seq.refs == ["chapter:#{chapter_id}"]
  end

  test "chapter_read v2：优先在段落边界切页，后一页仍从 next_offset 精确接续" do
    prefix = String.duplicate("风", 5900)
    prose = prefix <> "\n\n" <> String.duplicate("雨", 1100)
    {work_id, chapter_id} = seed_work_with_chapter(@long_title, prose)
    chapter_ref = "chapter:#{chapter_id}"

    assert {:ok, page1} = ExplorationService.run(work_id, "chapter_read", @long_title)
    assert page1.prose_range == %{start: 1, end: 5900}
    assert page1.next_offset == 5900
    assert page1.summary =~ "【正文】第 1–5900 字符 / 共 7002 字符"

    assert {:ok, page2} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: chapter_ref, offset: 5900})
             )

    assert page2.prose_range == %{start: 5901, end: 7002}
    assert page2.next_offset == nil
    assert page2.summary =~ String.duplicate("雨", 1100)
    # 无缺口：两页 offsets 直接接续。
    assert page2.prose_range.start == page1.prose_range.end + 1
  end

  test "chapter_read v2：计划/摘要再长，正文单页仍 ≥6000（I-EXPLORE-READ-2 回归守卫）" do
    prose = long_prose(7000)

    {work_id, _chapter_id} =
      seed_work_with_chapter(@long_title, prose,
        plan_direction: %{"plot_progress" => String.duplicate("推进", 400)},
        summary: String.duplicate("摘要", 300)
      )

    assert {:ok, page1} = ExplorationService.run(work_id, "chapter_read", @long_title)

    [_, after_plan] = String.split(page1.summary, "【计划】", parts: 2)
    [plan_text, _] = String.split(after_plan, "\n【摘要】", parts: 2)
    assert String.length(plan_text) <= 500
    assert String.ends_with?(plan_text, "…（略）")

    [_, after_summary] = String.split(page1.summary, "【摘要】", parts: 2)
    [summary_text, _] = String.split(after_summary, "\n【正文】", parts: 2)
    assert String.length(summary_text) <= 400
    assert String.ends_with?(summary_text, "…（略）")

    # 正文页完整 6000 字符（旧 1500 预算下这里只剩 216 字）。
    assert page1.summary =~ "【正文】第 1–6000 字符 / 共 7000 字符"
    assert String.contains?(page1.summary, String.slice(prose, 0, 6000))
    assert String.length(page1.summary) <= 7200
  end

  test "chapter_read v2：offset 越界/末尾/非法参数给诚实观察且不返回伪造正文" do
    prose = long_prose(7000)
    {work_id, chapter_id} = seed_work_with_chapter(@long_title, prose)
    chapter_ref = "chapter:#{chapter_id}"

    assert {:ok, beyond} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: chapter_ref, offset: 7001})
             )

    assert beyond.summary =~ "offset 超出正文范围（共 7000 字符）"
    refute beyond.summary =~ "【正文】第"
    refute beyond.summary =~ "【续读】"
    assert beyond.refs == [chapter_ref]

    assert {:ok, at_end} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: chapter_ref, offset: 7000})
             )

    assert at_end.summary =~ "offset 到达正文末尾（共 7000 字符）"
    refute at_end.summary =~ "【正文】第"

    for bad <- [
          ~s({"offset":5}),
          ~s({"chapter":""}),
          ~s({"chapter_ref":"#{chapter_ref}","offset":-1}),
          ~s({"chapter_ref":"#{chapter_ref}","offset":"6000"}),
          ~s({"chapter":)
        ] do
      assert {:ok, invalid} = ExplorationService.run(work_id, "chapter_read", bad)
      assert invalid.summary =~ "章节检索参数无法识别"
      refute invalid.summary =~ "【正文】第"
    end
  end

  test "chapter_read v2：JSON offset=0 与纯章节名等价（计划/摘要同返回）" do
    prose = long_prose(1000)
    {work_id, chapter_id} = seed_work_with_chapter("雨夜入江湖", prose)

    assert {:ok, plain} = ExplorationService.run(work_id, "chapter_read", "雨夜入江湖")

    assert {:ok, json} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: "chapter:#{chapter_id}", offset: 0})
             )

    assert json.summary == plain.summary
    assert json.next_offset == plain.next_offset
    assert json.prose_range == plain.prose_range
  end

  test "chapter_read v2：只读零写，tentative 草稿不进观察" do
    {work_id, chapter_id} = seed_work_with_chapter("静默的井", long_prose(6400))

    scene = Scene |> Repo.all() |> Enum.find(&(&1.chapter_id == chapter_id))

    %Draft{}
    |> Draft.changeset(%{
      work_id: work_id,
      scene_id: scene.id,
      content: "未采纳草稿正文，不应出现在探索观察里。",
      status: AdoptionStatus.tentative(),
      revision: 2
    })
    |> Repo.insert!()

    counts = fn -> {Repo.aggregate(Draft, :count, :id), Repo.aggregate(Scene, :count, :id)} end
    before = counts.()

    assert {:ok, page1} = ExplorationService.run(work_id, "chapter_read", "静默的井")

    assert {:ok, _page2} =
             ExplorationService.run(
               work_id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: page1.chapter_ref, offset: page1.next_offset})
             )

    assert before == counts.()
    refute page1.summary =~ "未采纳草稿正文"
  end

  test "activity_summary：作者可见文案含 seq+title、集中映射，不含内部 id/ref/UUID/JSON/offset" do
    {work_id, _chapter_id} = seed_work_with_chapter(@long_title, long_prose(1000))

    assert {:ok, chapter} = ExplorationService.run(work_id, "chapter_read", @long_title)

    assert chapter.activity_summary =~
             "已阅读章节正文「#{@long_title}」（第 1 章；第 1–1000 字符 / 共 1000 字符；有效字数 "

    refute chapter.activity_summary =~ "chapter_read"
    refute chapter.activity_summary =~ "chapter_ref"
    refute chapter.activity_summary =~ "chapter:"
    refute chapter.activity_summary =~ "{"

    assert {:ok, search} = ExplorationService.run(work_id, "prose_search", "灵气账单")
    assert search.activity_summary =~ "已检索正文「灵气账单」"

    assert {:ok, archive} = ExplorationService.run(work_id, "archive_read", "profile")
    assert archive.activity_summary == "已查阅作品档案：作品简介。"

    assert {:ok, memory} = ExplorationService.run(work_id, "memory_recall", "灵气")
    assert memory.activity_summary =~ "已检索记忆「灵气」"

    assert ExplorationService.activity_failure_summary("chapter_read") =~ "章节检索未完成"
    refute ExplorationService.activity_failure_summary("chapter_read") =~ "chapter_read"

    assert ExplorationService.activity_summary(%{
             tool: "chapter_read",
             query: @long_title
           }) == "已完成章节检索。"

    assert ExplorationService.activity_summary(%{}) == "已完成一次作品检索。"
  end

  # B28 T4 R10 根因回归：检索完成但目标不存在/为空属于**已完成观察**（informational），
  # 不是「检索未完成」失败。失败类文案只保留给工具执行错误。
  test "空作品缺目标：chapter_read 空结果是已完成观察（informational），不说检索未完成" do
    {:ok, work} = WorkService.create(%{"title" => "空作品缺目标"})

    assert {:ok, missing} = ExplorationService.run(work.id, "chapter_read", "第一章")
    assert missing.outcome == :target_not_found
    assert missing.facts == %{chapter_count: 0, chapters: []}
    refute missing.activity_summary =~ "检索未完成"
    assert missing.activity_summary == "已检索指定章节：作品当前还没有章节。"
    # 模型面摘要仍是检索事实，不是失败叙述
    assert missing.summary =~ "没有找到"
    assert missing.summary =~ "（当前作品还没有章节）"
  end

  test "已有章节但章名不存在：已完成观察按实际章数说明，不说检索未完成" do
    {work_id, _chapter_id} = seed_work_with_chapter(@long_title, long_prose(200))

    assert {:ok, miss} = ExplorationService.run(work_id, "chapter_read", "第99章")
    assert miss.outcome == :target_not_found
    assert miss.facts.chapter_count == 1
    assert [%{title: @long_title, seq: 1, has_prose: true}] = miss.facts.chapters
    refute miss.activity_summary =~ "检索未完成"
    assert miss.activity_summary == "已检索指定章节：当前作品有 1 章，但没有找到匹配章节。"
  end

  test "歧义/非法检索参数同属已完成检索：给出可解释分类而非失败类文案" do
    {work_id, _chapter_id} = seed_work_with_chapter("同名章", long_prose(100))
    _ = seed_work_with_chapter("同名章", long_prose(120), work_id: work_id, seq: 2)

    assert {:ok, ambiguous} = ExplorationService.run(work_id, "chapter_read", "同名章")
    assert ambiguous.outcome == :ambiguous_target
    assert ambiguous.facts.matched_count == 2
    assert Enum.map(ambiguous.facts.chapters, & &1.seq) == [1, 2]
    assert ambiguous.activity_summary == "已检索指定章节：匹配到 2 章，需要先确定唯一章节。"
    refute ambiguous.activity_summary =~ "检索未完成"

    assert {:ok, invalid} = ExplorationService.run(work_id, "chapter_read", ~s({"offset":5}))
    assert invalid.outcome == :invalid_query
    assert invalid.activity_summary == "已检索章节：检索参数无法识别，没能定位到章节。"
    refute invalid.activity_summary =~ "检索未完成"
  end

  test "空正文章观察分类为空内容（informational），不冒充检索失败" do
    {:ok, work} = WorkService.create(%{"title" => "空正文作品"})

    volume =
      %Volume{}
      |> Volume.changeset(%{work_id: work.id, title: "卷一", seq: 1})
      |> Repo.insert!()

    chapter =
      %Chapter{}
      |> Chapter.changeset(%{work_id: work.id, volume_id: volume.id, title: "空章", seq: 1})
      |> Repo.insert!()

    # 两个未写场：单 LF 旧拼接会留下分隔符冒充正文；canonical 双 LF 口径下仍为空章。
    for seq <- 1..2 do
      %Scene{}
      |> Scene.changeset(%{work_id: work.id, chapter_id: chapter.id, title: "场#{seq}", seq: seq})
      |> Repo.insert!()
    end

    assert {:ok, empty} = ExplorationService.run(work.id, "chapter_read", "空章")
    assert empty.outcome == :empty_content

    assert empty.facts == %{
             prose_chars: 0,
             effective_word_count: 0,
             word_count_basis:
               "sum of per-segment grapheme counts after retaining only Unicode Letter (L) and Number (N) characters"
           }

    assert empty.activity_summary == "已核查章节「空章」（第 1 章）：本章尚无已采纳正文。"
    refute empty.activity_summary =~ "检索未完成"
  end

  test "空命中（正文/记忆检索）是 empty_result，不是工具失败" do
    work_id = seed_work_with_prose()

    assert {:ok, miss} = ExplorationService.run(work_id, "prose_search", "剑冢秘藏")
    assert miss.outcome == :empty_result
    assert miss.facts == %{hit_count: 0}
    assert miss.activity_summary == "已检索正文「剑冢秘藏」：没有命中任何章节。"
    refute miss.activity_summary =~ "检索未完成"

    assert {:ok, none} = ExplorationService.run(work_id, "memory_recall", "不存在的设定")
    assert none.outcome == :empty_result
    assert none.facts == %{hit_count: 0}
    assert none.activity_summary == "已检索记忆「不存在的设定」：没有命中任何记忆条目。"
    refute none.activity_summary =~ "检索未完成"
  end

  test "正常观察仍分类为 observed，结构元数据可被 no_progress 澄清机械消费" do
    work_id = seed_work_with_prose()

    assert {:ok, hit} = ExplorationService.run(work_id, "prose_search", "灵气账单")
    assert hit.outcome == :observed
    assert hit.facts == %{hit_count: length(hit.refs)}

    assert ExplorationService.observation_metadata(hit) == %{
             tool: "prose_search",
             query: "灵气账单",
             outcome: "observed",
             facts: %{hit_count: length(hit.refs)},
             source_refs: hit.refs,
             versions: hit.versions,
             coverage: hit.coverage,
             omissions: hit.omissions
           }

    assert Map.keys(hit.versions) == hit.refs
    assert hit.coverage.kind == "search"
    assert hit.coverage.work_id == work_id
    assert hit.coverage.returned_items == length(hit.refs)
    assert hit.coverage.exhaustive == false
    assert hit.omissions != []

    assert {:ok, chapter} = ExplorationService.run(work_id, "chapter_read", "第01章")
    assert chapter.outcome == :observed
    assert chapter.activity_summary =~ "已阅读章节正文"

    # 工具失败仍保留失败类文案（失败只留给真实失败）
    assert ExplorationService.observation_metadata(%{
             tool: "chapter_read",
             query: "第一章",
             outcome: :failed,
             facts: %{}
           }) == %{
             tool: "chapter_read",
             query: "第一章",
             outcome: "failed",
             facts: %{},
             source_refs: []
           }

    assert ExplorationService.observation_metadata(%{tool: "prose_search", query: "x"}) ==
             %{tool: "prose_search", query: "x", outcome: "observed", facts: %{}, source_refs: []}
  end

  defp long_prose(total) do
    base = "灰烬从指缝里漏下去，井底的风把纸灰卷成一条细线，他数着自己的呼吸等回声。"

    String.duplicate(base, div(total, String.length(base)) + 1)
    |> String.slice(0, total)
  end

  defp seed_work_with_prose do
    seed_work_with_chapter("第01章：底层灵气账单", @prose, work_title: "灵气矿工") |> elem(0)
  end

  # AU08 CP3（08 §8 探索面同步律）：卷划分落地即须同批可达——判断循环里读到的章清单
  # 必须体现实际卷结构，否则规划期只知「预计卷数」而不知已经分成了哪几卷。
  test "chapter_read：单卷和多卷索引的所有章节身份都保留在结构事实中" do
    single_work = seed_work_with_prose()
    assert {:ok, miss} = ExplorationService.run(single_work, "chapter_read", "第99章")

    assert [%{seq: 1, title: "第01章：底层灵气账单", ref: single_ref}] = miss.facts.chapters
    assert single_ref =~ "chapter:"
    refute miss.summary =~ single_ref

    multi_work = seed_work_with_two_volumes()
    assert {:ok, multi_miss} = ExplorationService.run(multi_work, "chapter_read", "第99章")

    assert Enum.map(multi_miss.facts.chapters, &{&1.seq, &1.title}) ==
             [{1, "第01章：起"}, {2, "第02章：承"}]

    refs = Enum.map(multi_miss.facts.chapters, & &1.ref)
    assert length(Enum.uniq(refs)) == 2
    assert Enum.all?(refs, &String.starts_with?(&1, "chapter:"))
    refute multi_miss.summary =~ "chapter:"
  end

  # B11A CP4（VS-00J §4 消费面 4 / 08 §8 探索面同步律）：章计划渲染同批暴露所属卷与
  # 当前卷蓝图摘要；卷无设计态蓝图时整段不渲染（I-VOL-4 与今天逐字节一致）。
  test "chapter_read：所属卷与当前卷蓝图摘要同批可读；无蓝图卷不渲染" do
    {:ok, work} = WorkService.create(%{"title" => "卷蓝图探索"})

    first_volume =
      %Volume{}
      |> Volume.changeset(%{work_id: work.id, title: "第一卷·觉醒", seq: 1})
      |> Repo.insert!()

    blueprint = %{
      "goal_conflict" => "夺回矿脉",
      "arc_stage" => "由忍到争",
      "climaxes" => "对账夜",
      "new_maps" => "北境",
      "status" => "CONFIRMED",
      "source_ref" => "artifact:as-1"
    }

    second_volume =
      %Volume{}
      |> Volume.changeset(%{
        work_id: work.id,
        title: "第二卷·裂变",
        seq: 2,
        status: "PLANNED",
        blueprint: blueprint
      })
      |> Repo.insert!()

    insert_chapter(work.id, first_volume.id, "第01章：起", 1)
    insert_chapter(work.id, second_volume.id, "第02章：承", 2)

    # 无蓝图卷不渲染所属卷/蓝图摘要，也不授予虚构卷来源。
    assert {:ok, first} = ExplorationService.run(work.id, "chapter_read", "第01章")
    refute first.summary =~ "当前卷蓝图"
    refute first.summary =~ "所属卷"

    assert {:ok, second} = ExplorationService.run(work.id, "chapter_read", "第02章")
    assert second.summary =~ "所属卷：第二卷·裂变"
    assert second.coverage.chapter_plan.status == "unavailable"
    assert second.coverage.volume_blueprint.source_ref == "volume:#{second_volume.id}"
    assert "volume:#{second_volume.id}" in second.refs

    assert second.summary =~
             "当前卷蓝图：目标冲突：夺回矿脉；弧光阶段：由忍到争；高潮与节奏（高潮章：对账夜）；新要素（新地图：北境）"

    # 设计态元数据不进探索观察（不伪造作品事实/不泄露内部 ref）。
    refute second.summary =~ "artifact:as-1"
  end

  defp seed_work_with_two_volumes do
    {:ok, work} = WorkService.create(%{"title" => "分卷书"})

    for {volume_title, seq, chapter_title} <- [
          {"第一卷·觉醒", 1, "第01章：起"},
          {"第二卷·裂变", 2, "第02章：承"}
        ] do
      volume =
        %Volume{}
        |> Volume.changeset(%{work_id: work.id, title: volume_title, seq: seq})
        |> Repo.insert!()

      insert_chapter(work.id, volume.id, chapter_title, seq)
    end

    work.id
  end

  defp insert_memory(work_id, type, content) do
    %MemoryItem{}
    |> MemoryItem.changeset(%{
      id: Ecto.UUID.generate(),
      work_id: work_id,
      content: content,
      type: type,
      scope: "WORK",
      status: MemoryStatus.confirmed(),
      source_type: MemorySourceType.author_confirmed(),
      tags: [],
      recallable: true
    })
    |> Repo.insert!()
  end
end
