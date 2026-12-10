defmodule NovelApplication.ReadingProjectionService do
  @moduledoc """
  阅读模式与目录投影用例层（只暴露已采纳作品结构与正文）。
  """

  alias NovelPersistence.ReadingProjectionRepo

  @spec toc(String.t()) :: map()
  def toc(work_id) when is_binary(work_id), do: ReadingProjectionRepo.toc(work_id)

  @doc "正式目录与正文同一次读取，供整书导出等消费者复用。"
  def snapshot(work_id), do: ReadingProjectionRepo.snapshot(work_id)

  # Position labels are derived separately from the author's title.
  @spec toc_for_display(String.t()) :: map()
  def toc_for_display(work_id) when is_binary(work_id), do: toc(work_id)

  @spec chapter_content(String.t(), String.t()) :: {:ok, map()} | {:error, :not_found}
  def chapter_content(chapter_id, work_id) when is_binary(chapter_id) and is_binary(work_id) do
    ReadingProjectionRepo.chapter_content(chapter_id, work_id)
  end

  @doc "Current supplied chapter material version, shared by reads and creation qualification."
  def material_version(chapter) do
    material =
      {chapter.base_hash, chapter.seq, Map.get(chapter, :chapter_seq_complete),
       Map.get(chapter, :slot_ref), Map.get(chapter, :volume_ref),
       Map.get(chapter, :scene_positions), chapter.title, chapter.summary,
       chapter.chapter_summary, Enum.map(chapter.scenes, &{&1.id, &1.seq})}

    :crypto.hash(:sha256, :erlang.term_to_binary(material, [:deterministic]))
    |> Base.encode16(case: :lower)
  end

  @spec accepted_chapter_prose(String.t(), String.t() | pos_integer()) :: String.t()
  def accepted_chapter_prose(work_id, ref),
    do: ReadingProjectionRepo.accepted_chapter_prose(work_id, ref)

  @spec chapter_directory(String.t()) :: [map()]
  def chapter_directory(work_id) when is_binary(work_id),
    do: ReadingProjectionRepo.chapter_directory(work_id)

  @doc "Position metadata is not prose and does not infer a current writing target."
  def position_snapshot(work_id), do: ReadingProjectionRepo.position_snapshot(work_id)

  defdelegate relative_position(snapshot, target_ref), to: ReadingProjectionRepo
  defdelegate position_basis(facts, expected_seq \\ nil), to: ReadingProjectionRepo
  defdelegate verify_position_basis(snapshot, basis), to: ReadingProjectionRepo
  defdelegate verify_prose_position(work_id, basis), to: ReadingProjectionRepo
end
