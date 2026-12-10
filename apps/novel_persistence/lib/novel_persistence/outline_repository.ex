defmodule NovelPersistence.OutlineRepository do
  @moduledoc """
  大纲候选的实际组合写入。结构、设计分别由各自责任处理；
  调用者 AdoptionRepository 持有唯一作者裁决事务。
  """

  alias NovelDomain.{Outline, OutlineProposal}
  alias NovelPersistence.{ReadingProjectionRepo, Repo, WorkArchiveRepo, WorkStructureRepo}
  alias NovelPersistence.Schemas.{Chapter, Volume, Work}

  def adopt(%Work{} = work, payload, artifact_id) do
    with true <-
           OutlineProposal.qualified_candidate?(payload) || {:error, :invalid_outline_candidate},
         {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(work.id),
         {:ok, plan} <- OutlineProposal.replay(snapshot, payload),
         {:ok, structural} <- apply_structure(work.id, payload["structure"]),
         :ok <- persist_designs(work, plan.changes, "artifact:#{artifact_id}"),
         {:ok, committed} <- WorkArchiveRepo.outline_snapshot(work.id) do
      refs =
        Enum.map(plan.changes, fn change ->
          %{
            target_ref: change.ref,
            before_version: version_or_nil(snapshot, change.ref),
            after_version: version_or_nil(committed, change.ref)
          }
        end)

      {:ok,
       %{
         kind: :outline,
         preview: plan.payload["preview"],
         changes: OutlineProposal.effects(plan.changes),
         structure_changes: if(structural, do: structural.structure_changes, else: []),
         structure_effect: structural,
         summary_targets: if(structural, do: structural.summary_targets, else: []),
         material_versions: refs
       }}
    end
  end

  defp apply_structure(_work, nil), do: {:ok, nil}

  defp apply_structure(work, payload) do
    with {:ok, committed} <- WorkStructureRepo.adopt_structure(work, payload),
         do: {:ok, ReadingProjectionRepo.structure_effect(committed)}
  end

  defp version_or_nil(snapshot, ref) do
    case Outline.owner_version(snapshot, ref) do
      {:ok, version} -> version
      {:error, :outline_target_unavailable} -> nil
    end
  end

  defp persist_designs(work, changes, source_ref) do
    changes
    |> Enum.filter(&Outline.design_changed?/1)
    |> Enum.reduce_while(:ok, fn change, :ok ->
      case persist_design(work, change, source_ref) do
        {:ok, _} -> {:cont, :ok}
        {:error, _} = error -> {:halt, error}
      end
    end)
  end

  defp persist_design(work, %{kind: :main, after: data}, source_ref) do
    direction =
      Map.put(
        work.planning_direction || %{},
        "main_outline",
        Map.put(data, "source_ref", source_ref)
      )

    work |> Work.changeset(%{planning_direction: direction}) |> Repo.update()
  end

  defp persist_design(_work, %{kind: :volume, after: row}, source_ref) do
    blueprint = row.blueprint || %{}

    blueprint =
      if map_size(Outline.design_content(blueprint, :volume)) > 0,
        do: Map.put(blueprint, "status", "CONFIRMED"),
        else: Map.delete(blueprint, "status")

    Repo.get!(Volume, row.id)
    |> Volume.changeset(%{blueprint: Map.put(blueprint, "source_ref", source_ref)})
    |> Repo.update()
  end

  defp persist_design(_work, %{kind: :chapter, after: row}, source_ref) do
    direction = Map.put(row.plan_direction || %{}, "source_ref", source_ref)

    Repo.get!(Chapter, row.id)
    |> Chapter.changeset(%{summary: row.summary, plan_direction: direction})
    |> Repo.update()
  end
end
