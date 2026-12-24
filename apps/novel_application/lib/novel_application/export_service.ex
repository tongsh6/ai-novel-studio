defmodule NovelApplication.ExportService do
  @moduledoc """
  全书导出用例（P1-export-minimum，docs/product/novel-output-milestones.md §7 #5）。

  从正式作品事实导出完整 Markdown：复用阅读投影的单一作品事实源
  （`ReadingProjectionService.toc/chapter_content`，AU-08 口径——只含已采纳卷/章
  结构与已采纳正文），经 `NovelDomain.ExportDocument` 纯函数渲染后写入导出目录，
  返回文件路径与可验证的目录/字数元信息。未采纳草稿不在该口径内，天然不进导出。

  导出目录：
  - 优先使用调用方通过 `:export_dir` 指定的目录（Tauri 桌面端由用户通过文件对话框选择）；
  - 未指定时回退到 `config :novel_application, :export_dir`（test 环境禁用默认目录，要求显式 owner），
    默认 `~/Documents/AI Novel Studio`。

  进度回调：调用方可传入 `:on_progress`（`fn progress, step -> ... end`），在读取结构、
  读取章节、渲染文档、写入文件等阶段收到增量进度，用于前端进度弹窗展示。
  """

  alias NovelFoundation.ID

  alias NovelApplication.ReadingProjectionService
  alias NovelDomain.ExportDocument

  @type export_result :: %{
          path: String.t(),
          format: String.t(),
          work_title: String.t(),
          chapter_count: non_neg_integer(),
          total_word_count: non_neg_integer(),
          exported_at: String.t()
        }

  @type progress_callback :: (non_neg_integer(), String.t() -> any())

  @spec export(String.t(), keyword()) :: {:ok, export_result()} | {:error, term()}
  def export(work_id, opts \\ []) when is_binary(work_id) and is_list(opts) do
    with {:ok, %{toc: toc, chapters: materials}} <- ReadingProjectionService.snapshot(work_id) do
      if materials == [] do
        {:error, :nothing_to_export}
      else
        with {:ok, dir} <- export_directory(opts),
             do: do_export(toc, materials, opts, dir)
      end
    end
  end

  defp do_export(toc, chapters, opts, export_dir) do
    on_progress = Keyword.get(opts, :on_progress, fn _progress, _step -> :ok end)

    work_title = toc.work_title
    exported_at = DateTime.utc_now() |> DateTime.truncate(:second) |> DateTime.to_iso8601()

    on_progress.(25, "正在读取章节内容")
    scenes_by_chapter = Map.new(chapters, &{&1.id, &1.scenes})

    on_progress.(60, "正在渲染全书 Markdown")

    markdown =
      ExportDocument.render(work_title, toc.volumes, scenes_by_chapter, %{
        exported_at: exported_at,
        total_word_count: toc.total_word_count
      })

    on_progress.(80, "正在写入文件")

    with {:ok, path} <- write_export(work_title, markdown, export_dir) do
      {:ok,
       %{
         path: path,
         format: "markdown",
         work_title: work_title,
         chapter_count: length(chapters),
         total_word_count: toc.total_word_count,
         exported_at: exported_at
       }}
    end
  end

  # Publish only after the complete file has been written and closed. A full
  # disk or rename failure must not truncate a previous successful export.
  defp write_export(work_title, markdown, export_dir) do
    path = Path.join(export_dir, ExportDocument.filename(work_title) <> ".md")
    staging = Path.join(export_dir, ".novel-export-#{ID.uuid()}.tmp")

    with :ok <- File.mkdir_p(export_dir),
         {:ok, io} <- File.open(staging, [:write, :binary, :exclusive]) do
      try do
        written = IO.binwrite(io, markdown)
        closed = File.close(io)

        with :ok <- written,
             :ok <- closed,
             :ok <- File.rename(staging, path) do
          {:ok, Path.expand(path)}
        else
          {:error, reason} -> {:error, {:export_write_failed, reason}}
        end
      after
        File.rm(staging)
      end
    else
      {:error, reason} -> {:error, {:export_write_failed, reason}}
    end
  end

  defp export_directory(opts) do
    case Keyword.get(opts, :export_dir) || Application.get_env(:novel_application, :export_dir) do
      :disabled -> {:error, :export_directory_required}
      nil -> {:ok, Path.join(System.user_home!(), "Documents/AI Novel Studio")}
      dir when is_binary(dir) and dir != "" -> {:ok, dir}
      _ -> {:error, :export_directory_required}
    end
  end
end
