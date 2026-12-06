defmodule NovelApplication.WorkArchiveServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{WorkArchiveService, WorkService}
  alias NovelPersistence.{AdoptionRepository, Repo}

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    {:ok, work} = WorkService.create(%{title: "档案测试", genre: "悬疑"})
    %{work: work}
  end

  test "reads all archive facets with pagination and strict work_id isolation", %{work: work} do
    {:ok, other} = WorkService.create(%{title: "无关作品"})

    {:ok, _} =
      AdoptionRepository.adopt(other.id, %{
        artifact_type: "world_setting",
        payload: %{"title" => "外部秘密", "content" => "不应跨作品可见", "category" => "foreshadowing"}
      })

    {:ok, _} =
      AdoptionRepository.adopt(work.id, %{
        artifact_type: "character_seed",
        payload: %{"name" => "周明", "role" => "法医", "summary" => "敏锐冷静"}
      })

    {:ok, _} =
      AdoptionRepository.adopt(work.id, %{
        artifact_type: "world_setting",
        payload: %{"title" => "雨夜线索", "content" => "凶器是一把旧怀表", "category" => "foreshadowing"}
      })

    {:ok, _} =
      AdoptionRepository.adopt(work.id, %{
        artifact_type: "world_setting",
        payload: %{"title" => "叙事约束", "content" => "保持冷峻克制", "category" => "style_rule"}
      })

    assert {:ok, %{text: profile_text}} = WorkArchiveService.read(work.id, "profile")
    assert profile_text =~ "档案测试"

    assert {:ok, %{text: char_text}} = WorkArchiveService.read(work.id, "characters")
    assert char_text =~ "周明"

    assert {:ok, %{text: fs_text}} = WorkArchiveService.read(work.id, "foreshadowing")
    assert fs_text =~ "旧怀表"
    refute fs_text =~ "不应跨作品可见"

    assert {:ok, %{text: rules_text}} = WorkArchiveService.read(work.id, "rules")
    assert rules_text =~ "冷峻克制"

    assert {:ok, %{text: stats_text}} = WorkArchiveService.read(work.id, "stats")
    assert stats_text =~ "已采纳人物：1"

    assert {:error, {:unknown_facet, "ledgers", _}} = WorkArchiveService.read(work.id, "ledgers")
  end
end
