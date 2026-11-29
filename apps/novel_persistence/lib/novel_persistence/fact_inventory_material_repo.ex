defmodule NovelPersistence.FactInventoryMaterialRepo do
  @moduledoc """
  Read the existing fact-inventory material projection (VS-00G CP4b-2).
  Compose accepted summaries and the shared reading projection without creating
  another chapter or prose source.
  """

  import Ecto.Query

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.ReadingProjectionRepo
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Chapter, ChapterSummary}

  @doc """
  设定盘点材料读端口（VS-00G CP4b-2）。

  优先读取整部作品当前 ACCEPTED 章摘要（按章节顺序、每章最新一条），让长篇盘点覆盖全书且
  保持上下文有界；旧作品若尚无章摘要，则回退前 12 章已采纳正文。tentative 正文与历史
  superseded 摘要都不进入材料。
  """
  @spec read(String.t()) :: [
          %{seq: non_neg_integer(), title: String.t(), prose: String.t()}
        ]
  # D5（M5 考据反转）：原实现 all-or-nothing——只要有任一章摘要就整表用摘要，
  # 缺摘要的章被整章丢出材料（部分断供时盘点对那些章失明）。改逐章混合：
  # 每章摘要优先、缺失章回退该章正文（截断在 service prompt 层）。
  def read(work_id) when is_binary(work_id) do
    case Ecto.UUID.cast(work_id) do
      {:ok, work_uuid} ->
        summaries =
          work_uuid
          |> current_summary_materials()
          |> Map.new(&{&1.seq, &1})

        work_uuid
        |> prose_fallback_materials()
        |> Enum.map(fn prose_material ->
          Map.get(summaries, prose_material.seq, prose_material)
        end)
        |> case do
          [] -> Map.values(summaries) |> Enum.sort_by(& &1.seq)
          merged -> merged
        end

      :error ->
        []
    end
  end

  def read(_work_id), do: []

  defp current_summary_materials(work_uuid) do
    accepted = AdoptionStatus.accepted()

    ChapterSummary
    |> join(:inner, [summary], chapter in Chapter, on: chapter.id == summary.chapter_id)
    |> where(
      [summary, chapter],
      summary.work_id == ^work_uuid and chapter.work_id == ^work_uuid and
        summary.status == ^accepted
    )
    |> order_by([summary, chapter], asc: chapter.seq, desc: summary.inserted_at)
    |> select([summary, chapter], %{
      chapter_id: chapter.id,
      seq: chapter.seq,
      title: chapter.title,
      prose: summary.summary_text
    })
    |> Repo.all()
    |> Enum.uniq_by(& &1.chapter_id)
    |> Enum.map(&Map.delete(&1, :chapter_id))
  end

  defp prose_fallback_materials(work_uuid) do
    work_uuid
    |> ReadingProjectionRepo.structure_chapters()
    |> Enum.take(12)
    |> Enum.map(fn chapter ->
      %{
        seq: chapter.seq,
        title: chapter.title,
        prose: ReadingProjectionRepo.accepted_chapter_prose(work_uuid, "chapter:#{chapter.id}")
      }
    end)
    |> Enum.reject(&(String.trim(&1.prose) == ""))
  end
end
