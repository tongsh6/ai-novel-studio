defmodule NovelApplication.ProseCreationTool do
  @moduledoc "Compose actual first-prose target and existing structure proposal; no default object writer."
  alias NovelApplication.{ReadingProjectionService, SessionHistory, StructureTool}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.{ProseCreation, StructureProposal}
  alias NovelPersistence.{AdoptionRepository, WorkStructureRepo}

  def prepare(
        work_id,
        %{"target" => %{"kind" => "reserved_chapter", "slot_ref" => slot}} = args,
        request
      ) do
    with {:ok, ref} <- reservation_for(request, slot),
         "artifact:" <> id <- ref,
         {:ok, entry} <- AdoptionRepository.structure_candidate(work_id, id),
         {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
         {:ok, input} <- ProseCreation.creation_input(state, args) do
      prepare_reserved_snapshot(state, Map.put(input, "reservation_ref", ref), entry, request)
    end
  end

  # Verbatim registrations already carry a separately checked source and coordinates.
  def prepare(work_id, %{"reservation_ref" => "artifact:" <> id} = args, request) do
    with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
         {:ok, entry} <- AdoptionRepository.structure_candidate(work_id, id) do
      prepare_reserved_snapshot(state, args, entry, request)
    end
  end

  def prepare(work_id, args, request) do
    with {:ok, state} <- WorkStructureRepo.slot_snapshot(work_id),
         do: prepare_snapshot(state, args, request)
  end

  def prepare_snapshot(state, args, request) do
    with {:ok, input} <- coordinates(state, args),
         {:ok, plan} <- structure(state, input, args["target"], request),
         {:ok, {:chapter, id}} <- ProseCreation.resolve(input["chapter_ref"], locals(plan)),
         {:ok, prior} <- prior(state, id),
         {:ok, refs} <- qualify_prior(state.work_id, prior, request),
         {:ok, structure} <- bind_scene(plan, prior, refs, args["target"]),
         {:ok, payload} <- ProseCreation.prepare(state, input, structure, prior) do
      boundary = Map.take(args["target"] || %{}, ["before_chapter_ref"])
      {:ok, Map.merge(Map.put(payload, "observation_refs", refs), boundary)}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_prose_target}
    end
  end

  defp coordinates(state, %{"target" => _} = args), do: ProseCreation.creation_input(state, args)
  defp coordinates(_, args), do: {:ok, args}

  @doc "Only new, still empty chapter slots can be consumed from a proposed structure."
  def reserved_chapters(payload) do
    for %{
          "before" => nil,
          "slot_ref" => "slot:chapter:" <> _ = slot,
          "after" => %{"object_ref" => nil, "seq" => seq}
        } <- payload["structure_changes"] do
      %{"slot_ref" => slot, "position" => seq}
    end
  end

  def reservation_for(%RequestIR{supply: %{}} = request, slot) do
    refs =
      for receipt <- SessionHistory.proposal_receipts(request),
          receipt.source_session_id == request.run[:session_id],
          receipt.content["artifact_type"] == "structure",
          %{"slot_ref" => ^slot} <- receipt.content["reserved_chapters"] || [],
          uniq: true,
          do: receipt.artifact_ref

    case refs do
      [ref] -> {:ok, ref}
      _ -> {:error, :structure_reservation_read_required}
    end
  end

  def reservation_for(_, _), do: {:error, :structure_reservation_read_required}

  @doc "Prepare against an actually supplied pending reservation. The projected plan is not written or returned as canon."
  def prepare_reserved_snapshot(state, args, entry, %RequestIR{} = request) do
    ref = args["reservation_ref"]

    with true <- request.run[:work_id] == state.work_id || {:error, :structure_scope_mismatch},
         true <-
           entry["pending"] == true ||
             {:error, :structure_reservation_not_pending_read_current},
         true <-
           (entry["artifact_type"] == "structure" and
              StructureProposal.qualified_candidate?(entry["payload"])) ||
             {:error, :invalid_structure_candidate},
         %{} = receipt <-
           reservation_receipt(request, entry, ref) ||
             {:error, :structure_reservation_read_required},
         {:ok, proposed} <- StructureProposal.replay(state, entry["payload"]),
         {:ok, %{payload: _} = child} <-
           StructureProposal.prepare(proposed.next, args["structure"]),
         {:ok, binding} <- reserved_binding(entry["payload"], child.payload["basis"]),
         qualified <-
           put_in(child.payload["basis"], [
             Map.put(binding, "observation_refs", [Observation.identity(receipt.observation)])
           ]),
         {:ok, payload} <-
           ProseCreation.prepare(
             proposed.next,
             Map.delete(args, "reservation_ref"),
             qualified,
             nil
           ),
         true <-
           planned_chapter?(payload, qualified, binding["target_ref"]) ||
             {:error, :invalid_reserved_prose_target} do
      {:ok,
       Map.merge(payload, %{
         "observation_refs" => [],
         "reservation_ref" => ref,
         "reservation_observation_ref" => Observation.identity(receipt.observation)
       })}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_reserved_prose_target}
    end
  end

  def prepare_reserved_snapshot(_, _, _, _), do: {:error, :structure_reservation_read_required}

  defp reservation_receipt(request, entry, ref) do
    Enum.find(SessionHistory.proposal_receipts(request), fn r ->
      r.artifact_ref == ref and ref == "artifact:" <> entry["artifact_id"] and
        r.source_session_id == request.run[:session_id] and
        r.source_session_id == entry["source_session_id"] and
        r.source_turn_ref == entry["source_turn_ref"] and
        r.source_tool_result_ref == entry["source_tool_result_ref"] and
        r.content["artifact_type"] == "structure" and
        r.content["reserved_chapters"] == reserved_chapters(entry["payload"])
    end)
  end

  # Only one new empty chapter slot of the supplied reservation can be the
  # existing target of this child. No other owner/order/material is granted.
  defp reserved_binding(parent, [
         %{
           "kind" => "binding",
           "target_ref" => "slot:chapter:" <> _ = ref,
           "value" => %{"object_ref" => nil}
         } = binding
       ]) do
    case Enum.find(parent["structure_changes"], &(&1["slot_ref"] == ref)) do
      %{"before" => nil, "after" => %{"object_ref" => nil}} ->
        {:ok, binding}

      _ ->
        {:error, :invalid_reserved_prose_target}
    end
  end

  defp reserved_binding(_, _), do: {:error, :invalid_reserved_prose_target}

  defp planned_chapter?(payload, child, ref) do
    chapter = "chapter:" <> payload["chapter_id"]

    Enum.count(child.created_objects, &match?(%{object_ref: {:chapter, _}}, &1)) == 1 and
      Enum.all?(
        child.created_objects,
        &match?(%{object_ref: {kind, _}} when kind in [:chapter, :scene], &1)
      ) and
      Enum.any?(child.payload["structure_changes"], fn change ->
        change["slot_ref"] == ref and get_in(change, ["after", "object_ref"]) == chapter
      end)
  end

  # 只有该章首场的结构由已读章页证明。其他建章、挪位仍要求实际目录依据。
  defp structure(state, input, %{"kind" => "empty_chapter"}, _) do
    StructureProposal.prepare(state, input["structure"])
  end

  defp structure(state, args, _, request) do
    case Map.fetch(args, "structure") do
      :error ->
        {:ok, nil}

      {:ok, input} ->
        case StructureTool.prepare_snapshot(state, input, request) do
          {:ok, :no_change} -> {:error, :invalid_prose_structure_operation}
          result -> result
        end
    end
  end

  defp bind_scene(plan, chapter, refs, %{"kind" => "empty_chapter", "chapter_ref" => ref}) do
    basis = plan.payload["basis"]
    path = Map.get(chapter, :owner_path)

    if is_list(path) and
         Enum.all?(basis, fn
           %{"target_ref" => ^ref, "kind" => "owner", "value" => ^path} -> true
           %{"target_ref" => ^ref, "kind" => "order", "value" => []} -> true
           _ -> false
         end) do
      {:ok,
       put_in(plan, [:payload, "basis"], Enum.map(basis, &Map.put(&1, "observation_refs", refs)))}
    else
      {:error, :stale_prose_base}
    end
  end

  defp bind_scene(plan, _, _, _), do: {:ok, plan}

  defp locals(nil), do: %{}
  defp locals(plan), do: plan.local_refs

  defp prior(state, id) do
    if Enum.any?(state.chapters, &(&1.id == id)),
      do: ReadingProjectionService.chapter_content(id, state.work_id),
      else: {:ok, nil}
  end

  @doc "确认实际供应的已读章与当前章位置、底稿版本相同。"
  def qualify_prior(_, nil, _), do: {:ok, []}

  def qualify_prior(work_id, chapter, %RequestIR{supply: %{}} = request) do
    refs =
      if request.run[:work_id] == work_id do
        request
        |> RequestIR.Observation.usable_observations()
        |> Enum.filter(fn obs ->
          content = obs.content

          content["tool"] == "read_chapter" and content["chapter_id"] == chapter.id and
            content["base_hash"] == chapter.base_hash and
            content["owner_path"] == Map.get(chapter, :owner_path) and
            (not Map.has_key?(chapter, :owner_path) or content["scene_positions"] == []) and
            Observation.source_version(obs) == ReadingProjectionService.material_version(chapter)
        end)
        |> Enum.map(&Observation.identity/1)
        |> Enum.filter(&is_binary/1)
        |> Enum.uniq()
      else
        []
      end

    if refs == [], do: {:error, :prose_read_required}, else: {:ok, refs}
  end

  def qualify_prior(_, _, _), do: {:error, :prose_read_required}
end
