defmodule NovelPersistence.CreativeMaterialRepo do
  @moduledoc """
  Local versions of actual literary facts, composed from their existing
  authoritative read owners. These versions are independent of display
  numbering, directory pagination and the candidate's own write target.
  """

  import Ecto.Query, only: [from: 2]

  alias NovelDomain.{Outline, WorkProfile}
  @decision_facet NovelDomain.WorkDecision.facet()
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelPersistence.{ReadingProjectionRepo, Repo, WorkArchiveRepo}
  alias NovelPersistence.Schemas.Character

  @memory_fields ~w(id type scope summary content version)a
  @chapter_fields ~w(id title base_hash summary reachable)a

  @doc "The profile facts covered by its existing literary version, excluding identity."
  def profile_values(profile), do: Map.take(profile, WorkProfile.fields())

  def version("profile", %{id: id} = profile) when is_binary(id),
    do: digest(WorkProfile.version_values(profile))

  def version("character", %{id: id} = character) when is_binary(id),
    do: digest(Map.put(Character.profile_values(character), "id", id))

  def version("memory", %{id: id} = memory) when is_binary(id),
    do: digest(Map.take(memory, @memory_fields))

  def version("chapter", %{id: id, base_hash: hash} = chapter)
      when is_binary(id) and is_binary(hash),
      do: "chapter/v2:" <> digest(Map.take(chapter, @chapter_fields))

  def version("search_excerpt", %{chapter_title: title, source_hash: hash})
      when is_binary(title) and is_binary(hash),
      do: digest({title, hash})

  def version(_, _), do: nil

  @formal_context_scopes ~w(prose profile characters rules foreshadowing outline)

  @doc "Read one coherent snapshot of the currently covered formal creative domains."
  def formal_context_basis(work_id) when is_binary(work_id) do
    read = fn ->
      with %{id: ^work_id} = profile <- WorkArchiveRepo.profile(work_id),
           {:ok, positions} <- ReadingProjectionRepo.position_snapshot(work_id),
           {:ok, outline} <- WorkArchiveRepo.outline_snapshot(work_id) do
        {:ok,
         formal_context_basis(%{
           positions: positions,
           profile: profile,
           characters: WorkArchiveRepo.characters(work_id),
           rules: WorkArchiveRepo.rules(work_id),
           foreshadowing: WorkArchiveRepo.foreshadowing(work_id),
           outline: outline
         })}
      else
        {:error, _} = error -> error
        _ -> {:error, :work_not_found}
      end
    end

    if Repo.in_transaction?() do
      read.()
    else
      Repo.transaction(fn ->
        case read.() do
          {:ok, basis} -> basis
          {:error, reason} -> Repo.rollback(reason)
        end
      end)
    end
  end

  def formal_context_basis(%{
        positions: positions,
        profile: profile,
        characters: characters,
        rules: rules,
        foreshadowing: foreshadowing,
        outline: outline
      }) do
    prose = formal_prose_basis(positions)

    %{
      "schema_version" => "formal-context/v1",
      "versions" => %{
        "prose" => prose["version"],
        "profile" => version("profile", profile),
        "characters" => collection_version("character", characters),
        "rules" => collection_version("memory", rules),
        "foreshadowing" => collection_version("memory", foreshadowing),
        "outline" => outline_version(outline, positions)
      },
      "chapter_count" => prose["chapter_count"]
    }
  end

  # The order of the archive UI or a touch timestamp is not a literary change.
  defp collection_version(kind, rows) do
    rows
    |> Enum.map(fn row ->
      {row.id, version(kind, row), if(kind == "memory", do: Map.get(row, :tags) || [])}
    end)
    |> Enum.sort()
    |> digest()
  end

  defp outline_version(outline, positions) do
    main = Outline.design_content(outline.main_outline || %{}, :main)

    volumes =
      for v <- outline.volumes,
          design = Outline.design_content(v.blueprint || %{}, :volume),
          map_size(design) > 0,
          do: {{:volume, v.id}, {v.title, v.status == "ARCHIVED", design}}

    chapters =
      for c <- outline.chapters,
          data = Map.put(c.plan_direction || %{}, "summary", c.summary),
          design = Outline.design_content(data, :chapter),
          map_size(design) > 0,
          do: {{:chapter, c.id}, {c.title, c.status == "ARCHIVED", design}}

    designs = Map.new(volumes ++ chapters)

    # Preserve attachment and meaningful relative order, excluding empty
    # design-less positions. Detached designs keep their independent identity.
    ordered =
      for v <- positions.volumes,
          children = for(c <- v.chapters, Map.has_key?(designs, {:chapter, c.id}), do: c.id),
          Map.has_key?(designs, {:volume, v.id}) or children != [],
          do: {v.id, v.title, children}

    digest({main, designs, ordered})
  end

  @doc "Current reachable formal prose evolution component; not literary judgment."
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

  @doc "Identify exactly which covered formal domains changed, or retain uncertainty."
  def formal_context_changes(
        %{"schema_version" => "formal-context/v1", "versions" => prior},
        {:ok, %{"schema_version" => "formal-context/v1", "versions" => current}}
      )
      when is_map(prior) and is_map(current) do
    if complete_context_versions?(prior) and complete_context_versions?(current) do
      case Enum.filter(@formal_context_scopes, &(prior[&1] != current[&1])) do
        [] -> :unchanged
        scopes -> {:changed, scopes}
      end
    else
      :unknown
    end
  end

  def formal_context_changes(_, _), do: :unknown

  defp complete_context_versions?(versions) do
    MapSet.new(Map.keys(versions)) == MapSet.new(@formal_context_scopes) and
      Enum.all?(versions, fn {_scope, value} -> is_binary(value) and value != "" end)
  end

  @doc "Resolve the same supplied rule version at proposal time and within the author decision."
  def world_rule_target(work_id, %{
        "kind" => "rules",
        "ref" => "memory:" <> id,
        "version" => expected
      })
      when is_binary(expected) do
    with [%{id: ^id} = rule] <- WorkArchiveRepo.current_world_rules(work_id, [id]),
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
      %{"kind" => _, "ref" => _, "version" => expected} = basis, :ok
      when is_binary(expected) ->
        case current_basis_version(work_id, basis) do
          {:ok, ^expected} -> {:cont, :ok}
          _ -> {:halt, {:error, :creative_material_stale}}
        end

      _, :ok ->
        {:halt, {:error, :creative_material_stale}}
    end)
  end

  def verify(_, _), do: {:error, :creative_material_stale}

  # Only an existing selection can carry the old untagged SHA-256. Reproduce
  # its entire original basis, never substitute a fresh version or rewrite it.
  # Remove this read when no undecided manuscript refers to that evidence.
  defp current_basis_version(work, %{
         "kind" => "chapter",
         "ref" => "chapter:" <> id,
         "version" => version,
         "observation_refs" => [_ | _]
       })
       when byte_size(version) == 64 do
    with {:ok, chapter} <- ReadingProjectionRepo.chapter_content(id, work) do
      statuses = [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()]

      historical =
        Repo.one(
          from(s in "chapter_summaries",
            where:
              s.work_id == ^chapter.work_id and s.chapter_id == ^chapter.id and
                s.status in ^statuses and s.revision_base == ^chapter.source_hash,
            order_by: [desc: s.inserted_at, desc: s.id],
            limit: 1,
            select: s.summary_text
          )
        )

      fields = Map.take(chapter, @chapter_fields)
      {:ok, digest(Map.put(fields, :chapter_summary, historical))}
    end
  end

  defp current_basis_version(work, %{"kind" => kind, "ref" => ref}),
    do: current_version(work, kind, ref)

  defp current_version(work, "profile", "archive:profile"),
    do: available(version("profile", WorkArchiveRepo.profile(work)))

  defp current_version(work, @decision_facet, ref) do
    case NovelPersistence.WorkDecisionRepo.find(work, ref) do
      nil -> {:error, :creative_material_stale}
      item -> {:ok, item.version}
    end
  end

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
