defmodule NovelPersistence.ProseRepository do
  @moduledoc """
  正式正文持久化：组合领域计划、当前正文、结构及稿件版本。
  作者裁决事务、候选前置与回执仍由 AdoptionRepository 唯一持有。
  """

  import Ecto.Query

  alias NovelDomain.{ProseCandidate, ProseCreation, ProseDocument, ProseRevision, ProseText}
  alias NovelFoundation.Enums.{AdoptionStatus, StructureStatus}
  alias NovelPersistence.{CreativeMaterialRepo, ReadingProjectionRepo, Repo, WorkStructureRepo}
  alias NovelPersistence.Schemas.{Chapter, Draft}

  @accepted_statuses [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]

  def adopt(work_id, payload, status) do
    mode = payload["mode"]

    with true <- ProseCandidate.qualified?(payload) || {:error, :invalid_prose_candidate},
         :ok <- ReadingProjectionRepo.verify_prose_position(work_id, payload["position_basis"]),
         :ok <- CreativeMaterialRepo.verify(work_id, payload["material_basis"]),
         {:ok, structure_effect} <- prepare_prose_write(work_id, payload, mode),
         {:ok, chapter} <- resolve_prose_chapter(work_id, payload),
         {:ok, before} <- ReadingProjectionRepo.chapter_content(chapter.id, work_id),
         :ok <- validate_prose_base(payload, before, mode),
         {:ok, drafts} <- commit_prose(work_id, before, payload, status, mode),
         {:ok, _} <-
           chapter |> Ecto.Changeset.change(status: StructureStatus.drafting()) |> Repo.update(),
         {:ok, after_commit} <- ReadingProjectionRepo.chapter_content(chapter.id, work_id) do
      {:ok,
       %{
         kind: :prose,
         mode: mode,
         chapter_id: chapter.id,
         structure_effect: structure_effect,
         chapter_title: chapter.title,
         draft_ids: Enum.map(drafts, & &1.id),
         summary_targets: ReadingProjectionRepo.summary_targets(before, after_commit),
         source_hash: after_commit.source_hash
       }}
    end
  end

  @doc "Exact reachable chapter/scene identities with current accepted drafts."
  def occupied_creation_targets(%{volumes: volumes}) do
    for volume <- volumes,
        chapter <- volume.chapters,
        scene <- chapter.scene_positions,
        is_binary(chapter.id) and is_binary(scene.id) and is_binary(scene.draft_id),
        into: MapSet.new(),
        do: {chapter.id, scene.id}
  end

  @doc "The original create action cannot run when its exact current scene has a formal draft."
  def creation_target_occupied?(work_id, %{"mode" => "create"} = payload)
      when is_binary(work_id) do
    case ReadingProjectionRepo.position_snapshot(work_id) do
      {:ok, positions} -> creation_target_occupied?(occupied_creation_targets(positions), payload)
      _ -> false
    end
  end

  def creation_target_occupied?(%MapSet{} = targets, %{
        "mode" => "create",
        "chapter_id" => chapter_id,
        "scene_id" => scene_id
      }),
      do: MapSet.member?(targets, {chapter_id, scene_id})

  def creation_target_occupied?(_, _), do: false

  # For create the pre-structure body version was already checked; the
  # exact scene must now be mounted and still have no accepted draft.
  defp validate_prose_base(payload, before, "create") do
    case Enum.find(before.scenes, &(&1.id == payload["scene_id"])) do
      %{draft_id: nil} -> :ok
      _ -> {:error, :stale_prose_base}
    end
  end

  defp validate_prose_base(payload, before, _mode) do
    if payload["base_hash"] == before.base_hash and before.has_prose,
      do: :ok,
      else: {:error, :stale_prose_base}
  end

  defp commit_prose(work_id, before, payload, status, "format_only") do
    with {:ok, %{documents: documents, preview: preview}} <-
           ProseRevision.format(before, payload["line_break_changes"]),
         true <-
           (preview == payload["formatting_preview"] and
              ProseCandidate.body_hash(preview) == payload["preview_hash"]) ||
             {:error, :stale_formatting_preview} do
      commit_revised_documents(work_id, before, documents, status)
    end
  end

  defp commit_prose(work_id, before, payload, status, "replace_segments") do
    with {:ok, changes} <- ProseRevision.apply(before, payload["items"]) do
      commit_revised_documents(work_id, before, changes, status)
    end
  end

  defp commit_prose(work_id, before, payload, status, mode) do
    body = payload["body"]

    if ProseText.present?(body) and is_nil(payload["items"]) do
      case mode do
        "create" ->
          scene = Enum.find(before.scenes, &(&1.id == payload["scene_id"]))

          with {:ok, draft} <-
                 insert_prose(
                   work_id,
                   scene.id,
                   ProseDocument.from_text(body),
                   status,
                   next_revision(work_id, scene.id)
                 ),
               do: {:ok, [draft]}

        "append" ->
          scene = before.scenes |> Enum.filter(& &1.has_prose) |> List.last()

          with {:ok, draft} <-
                 replace_current_draft(
                   work_id,
                   scene,
                   ProseDocument.append(scene.document, ProseText.separator(), body),
                   status
                 ),
               do: {:ok, [draft]}

        "replace_scope" ->
          scene = Enum.find(before.scenes, & &1.has_prose)
          scene_ids = Enum.map(before.scenes, & &1.id)

          current =
            Draft
            |> where(
              [d],
              d.work_id == ^work_id and d.scene_id in ^scene_ids and
                d.status in ^@accepted_statuses
            )
            |> Repo.all()

          with :ok <- supersede_drafts(current),
               {:ok, draft} <-
                 insert_prose(
                   work_id,
                   scene.id,
                   ProseDocument.from_text(body),
                   status,
                   next_revision(work_id, scene.id)
                 ),
               do: {:ok, [draft]}
      end
    else
      {:error, :empty_prose}
    end
  end

  defp commit_revised_documents(work_id, before, changes, status) do
    before.scenes
    |> Enum.filter(&Map.has_key?(changes, &1.draft_id))
    |> Enum.reduce_while({:ok, []}, fn scene, {:ok, drafts} ->
      revised = Map.fetch!(changes, scene.draft_id)

      if revised == scene.document do
        {:cont, {:ok, drafts}}
      else
        case replace_current_draft(work_id, scene, revised, status) do
          {:ok, draft} -> {:cont, {:ok, drafts ++ [draft]}}
          error -> {:halt, error}
        end
      end
    end)
  end

  defp replace_current_draft(work_id, scene, document, status) do
    draft = Repo.get!(Draft, scene.draft_id)

    with :ok <- supersede_drafts([draft]),
         {:ok, replacement} <-
           insert_prose(work_id, scene.id, document, status, next_revision(work_id, scene.id)) do
      {:ok, replacement}
    end
  end

  defp supersede_drafts(drafts) do
    Enum.reduce_while(drafts, :ok, fn draft, :ok ->
      case draft |> Draft.supersede_changeset() |> Repo.update() do
        {:ok, _} -> {:cont, :ok}
        error -> {:halt, error}
      end
    end)
  end

  defp next_revision(work_id, scene_id) do
    latest =
      Repo.one(
        from(d in Draft,
          where: d.work_id == ^work_id and d.scene_id == ^scene_id,
          select: max(d.revision)
        )
      )

    (latest || 0) + 1
  end

  defp insert_prose(work_id, scene_id, document, status, revision) do
    %Draft{}
    |> Draft.changeset(%{
      work_id: work_id,
      scene_id: scene_id,
      document: document,
      status: status,
      revision: revision
    })
    |> Repo.insert()
  end

  defp resolve_prose_chapter(work_id, payload) do
    with {:ok, uuid} <- Ecto.UUID.cast(payload["chapter_id"]),
         %Chapter{} = chapter <-
           Repo.one(from(c in Chapter, where: c.work_id == ^work_id and c.id == ^uuid)) do
      {:ok, chapter}
    else
      _ -> {:error, :chapter_not_found}
    end
  end

  defp prepare_prose_write(work_id, payload, "create") do
    with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
         {:ok, prior} <- prior_prose(state, payload["chapter_id"]),
         :ok <-
           ProseCreation.current_base(
             state,
             payload["chapter_id"],
             payload["scene_id"],
             payload["base_hash"],
             prior
           ),
         {:ok, structural} <- apply_structure(work_id, payload["structure"]),
         {:ok, actual} <- WorkStructureRepo.slot_snapshot(work_id),
         :ok <- ProseCreation.verify_target(actual, payload) do
      {:ok, structural}
    end
  end

  defp prepare_prose_write(_, _, _mode), do: {:ok, nil}

  defp prior_prose(state, chapter_id) do
    if Enum.any?(state.chapters, &(&1.id == chapter_id)),
      do: ReadingProjectionRepo.chapter_content(chapter_id, state.work_id),
      else: {:ok, nil}
  end

  defp apply_structure(_work, nil), do: {:ok, nil}

  defp apply_structure(work, payload) do
    with {:ok, committed} <- WorkStructureRepo.adopt_structure(work, payload),
         do: {:ok, ReadingProjectionRepo.structure_effect(committed)}
  end
end
