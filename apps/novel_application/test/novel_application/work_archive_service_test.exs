defmodule NovelApplication.WorkArchiveServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{WorkArchiveService, WorkService}
  alias NovelFoundation.Enums.{AdoptionStatus, StructureStatus}
  alias NovelPersistence.{Repo, WorkStructureRepo}
  alias NovelPersistence.Schemas.Draft
  import NovelPersistence.DataCase, only: [adopt_fixture: 2]

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    {:ok, work} = WorkService.create(%{title: "档案测试", genre: "悬疑"})
    %{work: work}
  end

  test "reads all archive facets with pagination and strict work_id isolation", %{work: work} do
    {:ok, other} = WorkService.create(%{title: "无关作品"})

    {:ok, _} =
      adopt_fixture(other.id, %{
        artifact_type: "world_setting",
        payload: %{
          "title" => "外部秘密",
          "content" => "不应跨作品可见",
          "category" => "foreshadowing",
          "material_basis" => []
        }
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "character_seed",
        payload: %{
          "mode" => "create",
          "material_basis" => [],
          "name" => "周明",
          "role" => "法医",
          "summary" => "敏锐冷静",
          "narrative_role" => "SUPPORTING"
        }
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "world_setting",
        payload: %{
          "title" => "雨夜线索",
          "content" => "凶器是一把旧怀表",
          "category" => "foreshadowing",
          "material_basis" => []
        }
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "world_setting",
        payload: %{
          "title" => "叙事约束",
          "content" => "保持冷峻克制",
          "category" => "style_rule",
          "material_basis" => []
        }
      })

    volume = attach(work.id, :volume, {:work, work.id}, "卷")

    for seq <- [1, 2] do
      chapter = attach(work.id, :chapter, {:volume, volume}, "渡口")
      scene = attach(work.id, :scene, {:chapter, chapter}, "读信")

      %Draft{}
      |> Draft.changeset(%{
        work_id: work.id,
        scene_id: scene,
        content: "沈砚读信。第#{seq}段保留 [id=作者原文]。",
        status: AdoptionStatus.accepted(),
        revision: 1
      })
      |> Repo.insert!()
    end

    assert {:ok, chapter_page} = WorkArchiveService.read(work.id, "chapters")

    assert [
             %{ref: "volume:" <> _ = volume_ref, volume_seq: 1},
             %{ref: first, label: "渡口", chapter_seq: 1, volume_ref: first_parent},
             %{ref: second, label: "渡口", chapter_seq: 2, volume_ref: second_parent}
           ] = chapter_page.refs

    assert first_parent == volume_ref
    assert second_parent == volume_ref
    refute first == second
    refute chapter_page.text =~ "[id="
    assert chapter_page.text =~ "第1章 渡口"
    assert chapter_page.text =~ "第2章 渡口"

    for facet <- WorkArchiveService.facets() do
      assert {:ok, page} = WorkArchiveService.read(work.id, facet)
      assert {:ok, version} = WorkArchiveService.source_version(work.id, facet)
      assert page.source_version == version
      assert page.refs != []

      if facet in ["characters", "rules", "foreshadowing"] do
        refute Map.has_key?(page, :text)
        assert Enum.all?(page.facts, &is_map(&1["data"]))
        assert page.refs == Enum.map(page.facts, &Map.take(&1, ["ref", "material_version"]))
      else
        for %{ref: ref, label: label, byte_range: %{start: start, end: stop}} <- page.refs do
          assert is_binary(ref) and ref != ""
          assert is_binary(label) and label != ""
          assert stop > start
          assert binary_part(page.text, start, stop - start) != ""
        end
      end
    end

    context = %{work_id: work.id, turn_id: "read-test"}

    search =
      NovelApplication.AgentTools.execute("search_prose", %{"query" => "读信"}, "search", context).observation

    assert Enum.sort(Enum.map(search.source_refs, & &1.chapter_seq)) == [1, 2]
    assert MapSet.new(Enum.map(search.source_refs, & &1.ref)) == MapSet.new([first, second])
    assert Enum.all?(search.content["hits"], &String.contains?(&1["snippet"], "读信"))

    assert {:ok, %{text: profile_text}} = WorkArchiveService.read(work.id, "profile")
    assert profile_text =~ "档案测试"

    assert {:ok, %{facts: [%{"data" => character}]}} =
             WorkArchiveService.read(work.id, "characters")

    assert character["name"] == "周明"
    assert character["narrative_role"] == "SUPPORTING"

    assert {:ok, %{facts: [%{"data" => foreshadowing}]}} =
             WorkArchiveService.read(work.id, "foreshadowing")

    assert foreshadowing["type"] == "FORESHADOWING"
    assert Jason.encode!(foreshadowing) =~ "旧怀表"
    refute Jason.encode!(foreshadowing) =~ "不应跨作品可见"

    assert {:ok, %{facts: [%{"data" => rule}]}} = WorkArchiveService.read(work.id, "rules")
    assert rule["type"] == "STYLE_RULE"
    assert rule["content"] =~ "冷峻克制"

    assert {:ok, %{text: stats_text}} = WorkArchiveService.read(work.id, "stats")
    assert stats_text =~ "已采纳人物：1"

    assert {:error, {:unknown_facet, "ledgers", _}} = WorkArchiveService.read(work.id, "ledgers")
  end

  defp attach(work_id, kind, owner, title) do
    slot = {:slot, kind, Ecto.UUID.generate()}
    id = Ecto.UUID.generate()
    object = %{id: id, work_id: work_id, title: title, status: StructureStatus.planned()}

    assert {:ok, {:ok, _}} =
             Repo.transaction(fn ->
               WorkStructureRepo.apply_slots(
                 work_id,
                 [
                   {:reserve, slot, owner, :last},
                   {:create_attach, slot, object}
                 ],
                 []
               )
             end)

    id
  end
end
