defmodule NovelPersistence.ReviewFindings do
  @moduledoc "每个来源只保留仍可用的派生整理。核对标记与原文和作者作品分开。"
  use Ecto.Schema
  import Ecto.Query
  alias NovelPersistence.Repo

  @primary_key false
  schema "work_review_findings" do
    field(:work_id, :binary_id)
    field(:target, :string)
    field(:basis, :map)
    field(:result, :map)
  end

  def clear(work, ref),
    do: Repo.delete_all(from(r in __MODULE__, where: r.work_id == ^work and r.target == ^ref))

  def save(work, ref, basis, result) do
    Repo.insert!(%__MODULE__{work_id: work, target: ref, basis: basis, result: result},
      on_conflict: {:replace, [:basis, :result]},
      conflict_target: [:work_id, :target]
    )
  end

  def for_target(work, ref), do: Repo.get_by(__MODULE__, work_id: work, target: ref)

  def sketches(work) do
    from(r in __MODULE__,
      where: r.work_id == ^work and like(r.target, "character:%"),
      select: {r.target, r.result}
    )
    |> Repo.all()
    |> Map.new(fn {ref, result} -> {ref, result["summary"]} end)
  end

  def passages(work) do
    from(r in __MODULE__,
      where: r.work_id == ^work and like(r.target, "chapter:%"),
      select: r.result
    )
    |> Repo.all()
    |> Enum.flat_map(& &1["passages"])
  end
end
