defmodule NovelApplication.ExportServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{ExportService, WorkService}
  alias NovelFoundation.Enums.{AdoptionStatus, StructureStatus}
  alias NovelPersistence.{Repo, WorkStructureRepo}
  alias NovelPersistence.Schemas.Draft

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    :ok
  end

  test "empty work has nothing to export, not a missing work" do
    {:ok, work} = WorkService.create(%{"title" => "空作品"})
    assert {:error, :nothing_to_export} = ExportService.export(work.id)
    assert {:error, :work_not_found} = ExportService.export(Ecto.UUID.generate())
  end

  test "exports attached chapters in actual position order without inventing content for empty slots" do
    {:ok, work} = WorkService.create(%{"title" => "导出测试作品"})

    volume = attach(work.id, :volume, {:work, work.id}, "灵气账册")
    written = attach(work.id, :chapter, {:volume, volume}, "底层灵气账单")
    reserve(work.id, :chapter, {:volume, volume})
    _unwritten = attach(work.id, :chapter, {:volume, volume}, "旧服务器里的残诀")

    scene = attach(work.id, :scene, {:chapter, written}, "账单")
    tentative_scene = attach(work.id, :scene, {:chapter, written}, "未采纳段落")

    draft(work.id, scene, "夜色压在账单上。", AdoptionStatus.accepted())
    legacy_draft(work.id, tentative_scene, "未采纳的内容不能导出", AdoptionStatus.tentative())

    assert {:error, :export_directory_required} = ExportService.export(work.id)

    dir =
      Path.join(System.tmp_dir!(), "export_service_order_#{System.unique_integer([:positive])}")

    refute File.exists?(dir)
    on_exit(fn -> File.rm_rf!(dir) end)

    assert {:ok, result} = ExportService.export(work.id, export_dir: dir)
    assert result.format == "markdown"
    assert result.chapter_count == 2
    assert result.work_title == "导出测试作品"
    assert String.ends_with?(result.path, "导出测试作品.md")

    doc = File.read!(result.path)
    assert doc =~ "# 导出测试作品"
    assert doc =~ "1. 第1章 底层灵气账单"
    assert doc =~ "2. 第3章 旧服务器里的残诀"
    assert doc =~ "夜色压在账单上。"
    assert doc =~ "> （本章暂无正式正文）"
    refute doc =~ "未采纳的内容不能导出"
    refute doc =~ "第2章"
    refute doc =~ "空章位置"

    {p1, _} = :binary.match(doc, "## 第1章 底层灵气账单")
    {p2, _} = :binary.match(doc, "## 第3章 旧服务器里的残诀")
    assert p1 < p2
  end

  test "writes to the caller-supplied export_dir and reports progress" do
    {:ok, work} = WorkService.create(%{"title" => "指定目录导出作品"})

    volume = attach(work.id, :volume, {:work, work.id}, "卷")
    chapter = attach(work.id, :chapter, {:volume, volume}, "指定目录")
    scene = attach(work.id, :scene, {:chapter, chapter}, "正文")
    draft(work.id, scene, "指定目录测试正文。", AdoptionStatus.accepted())

    custom_dir =
      Path.join(System.tmp_dir!(), "export_service_test_#{System.unique_integer([:positive])}")

    File.mkdir_p!(custom_dir)
    on_exit(fn -> File.rm_rf!(custom_dir) end)

    assert {:ok, result} =
             ExportService.export(work.id,
               export_dir: custom_dir,
               on_progress: fn progress, step ->
                 send(self(), {:export_progress, progress, step})
               end
             )

    assert String.starts_with?(result.path, custom_dir)
    assert File.exists?(result.path)

    assert_received {:export_progress, 25, "正在读取章节内容"}
    assert_received {:export_progress, 60, "正在渲染全书 Markdown"}
    assert_received {:export_progress, 80, "正在写入文件"}
  end

  defp attach(work_id, kind, owner, title) do
    ref = {:slot, kind, Ecto.UUID.generate()}
    id = Ecto.UUID.generate()
    object = %{id: id, work_id: work_id, title: title, status: StructureStatus.planned()}

    apply_structure(work_id, [{:reserve, ref, owner, :last}, {:create_attach, ref, object}])
    id
  end

  defp reserve(work_id, kind, owner) do
    ref = {:slot, kind, Ecto.UUID.generate()}
    apply_structure(work_id, [{:reserve, ref, owner, :last}])
  end

  defp apply_structure(work_id, operations) do
    assert {:ok, {:ok, _}} =
             Repo.transaction(fn -> WorkStructureRepo.apply_slots(work_id, operations, []) end)
  end

  # 仅测试历史只读行：新 changeset 已不允许写 TENTATIVE。
  defp legacy_draft(work_id, scene_id, content, status) do
    %Draft{}
    |> Ecto.Changeset.change(%{
      work_id: work_id,
      scene_id: scene_id,
      document: NovelDomain.ProseDocument.from_text(content),
      status: status,
      revision: 1
    })
    |> Repo.insert!()
  end

  defp draft(work_id, scene_id, content, status) do
    %Draft{}
    |> Draft.changeset(%{
      work_id: work_id,
      scene_id: scene_id,
      document: NovelDomain.ProseDocument.from_text(content),
      status: status,
      revision: 1
    })
    |> Repo.insert!()
  end
end
