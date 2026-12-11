defmodule NovelPersistence.CreativeMaterialRepo do
  @moduledoc """
  Local versions of actual literary facts, composed from their existing
  authoritative read owners. These versions are independent of display
  numbering, directory pagination and the candidate's own write target.
  """

  alias NovelDomain.Outline
  alias NovelPersistence.{ReadingProjectionRepo, WorkArchiveRepo}
  alias NovelPersistence.Schemas.Character

  @profile_fields ~w(id title genre core_selling_point premise theme main_goal target_reader tone_preference)a
  @memory_fields ~w(id type scope summary content version)a
  @chapter_fields ~w(id title base_hash summary chapter_summary reachable)a

  def version("profile", %{id: id} = profile) when is_binary(id),
    do: digest(Map.take(profile, @profile_fields))

  def version("character", %{id: id} = character) when is_binary(id),
    do: digest(Map.put(Character.profile_values(character), "id", id))

  def version("memory", %{id: id} = memory) when is_binary(id),
    do: digest(Map.take(memory, @memory_fields))

  def version("chapter", %{id: id, base_hash: hash} = chapter)
      when is_binary(id) and is_binary(hash),
      do: digest(Map.take(chapter, @chapter_fields))

  def version("search_excerpt", %{chapter_title: title, source_hash: hash})
      when is_binary(title) and is_binary(hash),
      do: digest({title, hash})

  def version(_, _), do: nil

  @doc "Current reachable formal prose evolution evidence; not a judgment of literary consistency."
  def formal_prose_basis(work_id) when is_binary(work_id) do
    with {:ok, positions} <- ReadingProjectionRepo.position_snapshot(work_id),
         do: {:ok, formal_prose_basis(positions)}
  end

  def formal_prose_basis(%{volumes: volumes}) do
    chapters =
      for volume <- volumes,
          chapter <- volume.chapters,
          scenes =
            for(
              scene <- chapter.scene_positions,
              scene.has_prose,
              do: {scene.id, scene.draft_id, scene.revision}
            ),
          scenes != [],
          do: {volume.id, volume.title, chapter.id, chapter.title, scenes}

    %{
      "scope" => "reachable_formal_prose",
      "version" => digest({"formal-prose/v1", chapters}),
      "chapter_count" => length(chapters)
    }
  end

  @doc "A changed or unknown basis requires fresh judgment, not automatic invalidation."
  def formal_prose_basis_status(
        %{"scope" => "reachable_formal_prose", "version" => prior},
        {:ok, %{"scope" => "reachable_formal_prose", "version" => current}}
      )
      when is_binary(prior) and is_binary(current) do
    if prior == current, do: :unchanged, else: :changed
  end

  def formal_prose_basis_status(_, _), do: :unknown

  @doc "Resolve the same supplied rule version at proposal time and within the author decision."
  def world_rule_target(work_id, %{
        "kind" => "rules",
        "ref" => "memory:" <> id,
        "version" => expected
      })
      when is_binary(expected) do
    with %{id: ^id} = rule <- WorkArchiveRepo.current_world_rule(work_id, id),
         ^expected <- version("memory", rule) do
      {:ok, rule}
    else
      _ -> {:error, :creative_material_stale}
    end
  end

  def world_rule_target(_, _), do: {:error, :setting_revision_source_required}

  @doc "Resolve an actually supplied accepted character and its current profile version."
  def character_target(work_id, %{
        "kind" => "character",
        "ref" => "character:" <> id,
        "version" => expected
      })
      when is_binary(expected) do
    with [%{id: ^id} = character] <- WorkArchiveRepo.characters(work_id, id),
         ^expected <- version("character", character) do
      {:ok, character}
    else
      _ -> {:error, :creative_material_stale}
    end
  end

  def character_target(_, _), do: {:error, :character_revision_source_required}

  @doc "Recheck only the selected facts, inside the existing adoption transaction when committing."
  def verify(work_id, bases) when is_list(bases) do
    Enum.reduce_while(bases, :ok, fn
      %{"kind" => kind, "ref" => ref, "version" => expected}, :ok
      when is_binary(expected) ->
        case current_version(work_id, kind, ref) do
          {:ok, ^expected} -> {:cont, :ok}
          _ -> {:halt, {:error, :creative_material_stale}}
        end

      _, :ok ->
        {:halt, {:error, :creative_material_stale}}
    end)
  end

  def verify(_, _), do: {:error, :creative_material_stale}

  defp current_version(work, "profile", "archive:profile"),
    do: available(version("profile", WorkArchiveRepo.profile(work)))

  defp current_version(work, "character", "character:" <> id),
    do: one_version("character", WorkArchiveRepo.characters(work, id))

  defp current_version(work, "foreshadowing", "memory:" <> id),
    do: one_version("memory", WorkArchiveRepo.foreshadowing(work, id))

  defp current_version(work, "rules", "memory:" <> id),
    do: one_version("memory", WorkArchiveRepo.rules(work, id))

  defp current_version(work, "outline", ref) when is_binary(ref) do
    with {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(work),
         {:ok, material} <- Outline.material(snapshot, ref),
         do: {:ok, material.version}
  end

  defp current_version(work, "chapter", "chapter:" <> id) do
    with {:ok, chapter} <- ReadingProjectionRepo.chapter_content(id, work),
         do: available(version("chapter", chapter))
  end

  defp current_version(work, "search_excerpt", "chapter:" <> id) do
    with {:ok, %{reachable: true} = chapter} <- ReadingProjectionRepo.chapter_content(id, work) do
      available(
        version("search_excerpt", %{
          chapter_title: chapter.title,
          source_hash: chapter.source_hash
        })
      )
    else
      _ -> {:error, :material_unavailable}
    end
  end

  defp current_version(_, _, _), do: {:error, :material_unavailable}

  defp one_version(kind, [row]), do: available(version(kind, row))
  defp one_version(_, _), do: {:error, :material_unavailable}

  defp available(version) when is_binary(version), do: {:ok, version}
  defp available(_), do: {:error, :material_unavailable}

  defp digest(value),
    do:
      :crypto.hash(:sha256, :erlang.term_to_binary(value, [:deterministic]))
      |> Base.encode16(case: :lower)
end
