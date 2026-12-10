defmodule NovelPersistence.ChapterSummaryRepo do
  @moduledoc """
  章摘要仓储（VS-00C CP2.1 / contract §5.2）。

  状态转换合法性在持久化边界强制（B44 / ADR-0019）：所有写入都走
  `Schemas.ChapterSummary.changeset/2` 的矩阵守卫；批量 supersede 也逐行
  changeset 更新（不用 `update_all` 绕过矩阵），失败时事务回滚保留原值。
  """

  import Ecto.Query

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.{ReadingProjectionRepo, Repo}
  alias NovelPersistence.Schemas.ChapterSummary

  @doc "插入一条摘要（status 由 attrs 决定，通常 TENTATIVE）。"
  @spec insert(map()) :: {:ok, ChapterSummary.t()} | {:error, Ecto.Changeset.t()}
  def insert(attrs) when is_map(attrs) do
    %ChapterSummary{}
    |> ChapterSummary.changeset(attrs)
    |> Repo.insert()
  end

  @doc "更新一条摘要的状态（经 changeset 的 ADR-0019 矩阵校验；非法转换返回 error）。"
  @spec update_status(ChapterSummary.t(), String.t()) ::
          {:ok, ChapterSummary.t()} | {:error, Ecto.Changeset.t()}
  def update_status(%ChapterSummary{} = summary, status) when is_binary(status) do
    summary
    |> ChapterSummary.changeset(%{status: status})
    |> Repo.update()
  end

  @doc """
  把某章当前所有 ACCEPTED 摘要置为 SUPERSEDED；返回受影响行数。

  逐行 changeset 更新（每行都过 ADR-0019 矩阵守卫），整批在同一事务内：
  任一行写入失败 → 全部回滚，原值保留。
  """
  @spec supersede_prior_accepted(String.t(), String.t()) :: {:ok, non_neg_integer()}
  def supersede_prior_accepted(work_id, chapter_id)
      when is_binary(work_id) and is_binary(chapter_id) do
    {:ok, count} =
      Repo.transaction(fn ->
        ChapterSummary
        |> where([c], c.work_id == ^work_id and c.chapter_id == ^chapter_id)
        |> where([c], c.status == ^AdoptionStatus.accepted())
        |> Repo.all()
        |> Enum.map(fn summary ->
          summary
          |> ChapterSummary.changeset(%{status: AdoptionStatus.superseded()})
          |> Repo.update!()
        end)
        |> length()
      end)

    {:ok, count}
  end

  @doc "仅在完整正文来源仍为实际当前版本时，原子替换派生章摘要。"
  def replace_if_current(work_id, chapter_id, source_hash, source_ref, summary_text) do
    Repo.transaction(
      fn ->
        with {:ok, %{source_hash: ^source_hash}} <-
               ReadingProjectionRepo.chapter_content(chapter_id, work_id),
             {:ok, _} <- supersede_prior_accepted(work_id, chapter_id),
             {:ok, row} <-
               insert(%{
                 work_id: work_id,
                 chapter_id: chapter_id,
                 status: AdoptionStatus.tentative(),
                 summary_text: summary_text,
                 source_ref: source_ref,
                 revision_base: source_hash,
                 material_scope: "chapter"
               }),
             {:ok, accepted} <- update_status(row, AdoptionStatus.accepted()) do
          accepted
        else
          {:ok, _changed} -> Repo.rollback(:stale_prose_base)
          {:error, reason} -> Repo.rollback(reason)
        end
      end,
      mode: :immediate
    )
  end
end
