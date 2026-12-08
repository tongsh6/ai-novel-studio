defmodule NovelPersistence.ChapterSummaryRepo do
  @moduledoc """
  章摘要仓储（VS-00C CP2.1 / contract §5.2）。

  状态转换合法性在持久化边界强制（B44 / ADR-0019）：所有写入都走
  `Schemas.ChapterSummary.changeset/2` 的矩阵守卫；批量 supersede 也逐行
  changeset 更新（不用 `update_all` 绕过矩阵），失败时事务回滚保留原值。
  """

  import Ecto.Query

  alias NovelDomain.AdoptionStatus, as: AdoptionLifecycle
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.Repo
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
               NovelPersistence.ReadingProjectionRepo.chapter_content(chapter_id, work_id),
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

  @doc "某章当前 ACCEPTED 摘要（最近一条），无则 nil。"
  @spec current_accepted(String.t(), String.t()) :: ChapterSummary.t() | nil
  def current_accepted(work_id, chapter_id)
      when is_binary(work_id) and is_binary(chapter_id) do
    ChapterSummary
    |> where([c], c.work_id == ^work_id and c.chapter_id == ^chapter_id)
    |> where([c], c.status == ^AdoptionStatus.accepted())
    |> order_by([c], desc: c.inserted_at)
    |> limit(1)
    |> Repo.one()
  end

  @doc "当前摘要的统一材料投影；采纳状态与生成材料覆盖正交。"
  def current_material(work_id, chapter_id) do
    case current_accepted(work_id, chapter_id) do
      nil ->
        nil

      row ->
        %{
          ref: "chapter_summary:#{row.id}",
          chapter_ref: "chapter:#{row.chapter_id}",
          adoption_status: row.status,
          content_source_ref: row.source_ref,
          revision_base: row.revision_base,
          material_scope: row.material_scope || "unknown",
          source_type: "derived_summary",
          summary_text: row.summary_text
        }
    end
  end

  @doc """
  D3 断供扫描：有当前 canon 正文但无当前 ACCEPTED 摘要的章（按 seq 升序），
  返回 `[%{chapter_id, chapter_title, prose_text}]`（正文按场序拼接）。
  """
  def chapters_missing_summary(work_id) when is_binary(work_id) do
    case Ecto.UUID.cast(work_id) do
      {:ok, work_uuid} ->
        summarized =
          from(s in ChapterSummary,
            where: s.work_id == ^work_id and s.status == ^AdoptionStatus.accepted(),
            select: s.chapter_id
          )
          |> Repo.all()
          |> MapSet.new()

        from(c in NovelPersistence.Schemas.Chapter,
          join: sc in NovelPersistence.Schemas.Scene,
          on: sc.chapter_id == c.id,
          join: d in NovelPersistence.Schemas.Draft,
          on: d.scene_id == sc.id and d.status in ^AdoptionLifecycle.canon_statuses(),
          where: c.work_id == ^work_uuid and d.work_id == ^work_uuid and sc.work_id == ^work_uuid,
          order_by: [asc: c.seq, asc: sc.seq, desc: d.revision, desc: d.updated_at, desc: d.id],
          select: {c.id, c.title, sc.id, d.content}
        )
        |> Repo.all()
        |> Enum.uniq_by(fn {_id, _title, scene_id, _content} -> scene_id end)
        |> Enum.group_by(fn {id, title, _, _} -> {to_string(id), title} end, fn {_, _, _, content} ->
          content
        end)
        |> Enum.reject(fn {{id, _title}, _} -> MapSet.member?(summarized, id) end)
        |> Enum.map(fn {{id, title}, contents} ->
          %{chapter_id: id, chapter_title: title, prose_text: Enum.join(contents, "\n")}
        end)

      :error ->
        []
    end
  end

  def chapters_missing_summary(_work_id), do: []

  @doc "作品维度最近 N 条 ACCEPTED 摘要（CP2.2 L3a 连续性层消费），按时间倒序。"
  @spec list_recent_accepted(String.t(), pos_integer()) :: [ChapterSummary.t()]
  def list_recent_accepted(work_id, limit) when is_binary(work_id) and is_integer(limit) do
    ChapterSummary
    |> where([c], c.work_id == ^work_id)
    |> where([c], c.status == ^AdoptionStatus.accepted())
    |> order_by([c], desc: c.inserted_at)
    |> limit(^limit)
    |> Repo.all()
  end
end
