defmodule NovelApplication.ChapterWork do
  @moduledoc """
  Chapter-level working-design use case. Qualifies an intended chapter and its
  explicit literary sources, then binds an observed design to a manuscript.
  No persistent planning entity, no chapter creation, no author decision.
  """
  alias NovelDomain.{Outline, ProseCreation}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation

  alias NovelApplication.{
    CreativeMaterialBasis,
    MaterialPage,
    ProseCreationTool,
    ReadingProjectionService
  }

  alias NovelPersistence.{AdoptionRepository, CreativeMaterialRepo, WorkStructureRepo}

  @doc "本章工作设计直接返回实际取材和定位回执，供后续正文工具引用。"
  def observe(input, call_id, %{work_id: work, actual_request: %RequestIR{} = request}) do
    with {:ok, value, position} <- prepare(work, input, request, call_id) do
      ref = Observation.identity(%{type: "observation", call_id: call_id})

      {:ok,
       %{
         call_id: call_id,
         status: "ok",
         source_refs: [],
         versions: Observation.version_binding(call_id, MaterialPage.version(value)),
         content:
           Map.merge(Map.merge(value, position), %{
             "material_kind" => "chapter_working_design",
             "working_design_ref" => ref,
             "summary" =>
               "已准备本章工作设计，尚未交稿或入书。写该章时可在 propose_prose 引用 working_design_ref；可先修改设计，也可直接交稿。"
           })
       }}
    end
  end

  def observe(_, _, _), do: {:error, :invalid_outline_structure}

  defp prepare(
         work,
         %{"target" => target, "design" => raw, "used_materials" => selected} = input,
         %RequestIR{} = request,
         call_id
       ) do
    with true <- request.run[:work_id] == work || {:error, :invalid_creation_target},
         true <- map_size(input) == 3 || {:error, :invalid_outline_structure},
         {:ok, snapshot} <- WorkStructureRepo.slot_snapshot(work),
         {:ok, target} <- ProseCreation.resolve_chapter_target(snapshot, target),
         :ok <- ProseCreation.validate_chapter_target(target),
         :ok <- working_target(snapshot, target, request),
         {:ok, design} <- Outline.working_chapter_design(raw),
         {:ok, basis} <- CreativeMaterialBasis.bind_used(work, request, selected),
         :ok <- CreativeMaterialRepo.verify(work, basis) do
      position =
        case ProseCreationTool.select_position_snapshot(
               snapshot,
               input["target"],
               request,
               call_id
             ) do
          {:ok, selected} -> %{"creation_target" => selected}
          {:existing, ref} -> existing_selection(work, ref, input["target"], request, call_id)
          _ -> %{}
        end

      {:ok,
       %{
         "target" => target,
         "design" => design,
         "material_basis" => basis,
         "work_id" => work,
         "source_session_id" => request.run[:session_id]
       }, position}
    end
  end

  defp prepare(_, _, _, _), do: {:error, :invalid_outline_structure}

  defp existing_selection(work, ref, input, request, call_id) do
    with {:ok, page} <- NovelApplication.WorkArchiveService.read(work, "chapters", 0, ref),
         {:ok, selected} <-
           ProseCreationTool.existing_position_target(
             page,
             ProseCreation.expected_chapter_seq(input),
             request,
             call_id
           ) do
      %{"creation_target" => selected, "facts" => page.facts}
    else
      _ -> %{}
    end
  end

  defp working_target(
         %{work_id: work},
         %{"kind" => "chapter", "chapter_ref" => "chapter:" <> id},
         request
       ) do
    with {:ok, chapter} <- ReadingProjectionService.chapter_content(id, work),
         true <-
           Enum.any?(Observation.usable_observations(request), fn obs ->
             obs.content["tool"] == "read_chapter" and obs.content["chapter_id"] == id and
               ReadingProjectionService.prose_version(obs) ==
                 ReadingProjectionService.material_version(chapter)
           end) do
      :ok
    else
      _ -> {:error, :prose_read_required}
    end
  end

  defp working_target(
         %{work_id: work},
         %{"kind" => "reserved_chapter", "slot_ref" => slot},
         request
       ) do
    with {:ok, "artifact:" <> id} <- ProseCreationTool.reservation_for(request, slot),
         {:ok, _} <- AdoptionRepository.structure_candidate(work, id),
         do: :ok
  end

  defp working_target(snapshot, target, request) do
    with {:ok, %{"structure" => structure}} <-
           ProseCreation.creation_input(snapshot, %{"target" => target}),
         {:ok, %{payload: _}} <- ProseCreationTool.prepare_structure(snapshot, structure, request) do
      :ok
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_creation_target}
    end
  end

  @doc "Bind only the actual supplied working-design receipt to the same prose chapter."
  def bind(%{"working_design_ref" => ref} = args, plan, %{
        work_id: work,
        actual_request: %RequestIR{} = request
      }) do
    target =
      case args["target"] do
        %{} = t -> plan["chapter_target"] || ProseCreation.chapter_target(t)
        _ -> %{"kind" => "chapter", "chapter_ref" => "chapter:" <> plan["chapter_id"]}
      end

    found =
      Enum.find(Observation.visible_observations(request), fn obs ->
        obs.status == "ok" and Observation.identity(obs) == ref and
          obs.content["material_kind"] == "chapter_working_design" and
          obs.content["working_design_ref"] == ref
      end)

    with %{content: content} <- found,
         value = Map.take(content, ~w(target design material_basis work_id source_session_id)),
         true <-
           value["work_id"] == work and value["source_session_id"] == request.run[:session_id],
         true <-
           ProseCreation.chapter_target_identity(value["target"]) ==
             ProseCreation.chapter_target_identity(target),
         version when is_binary(version) <- Observation.source_version(found),
         true <- MaterialPage.version(value) == version,
         :ok <- CreativeMaterialRepo.verify(work, value["material_basis"]) do
      linked = Map.merge(value, %{"ref" => ref, "version" => version})
      {:ok, Map.put(plan, "working_design", linked), value["material_basis"]}
    else
      {:error, _} = error -> error
      _ -> {:error, :working_design_unavailable}
    end
  end

  def bind(args, plan, _) when not is_map_key(args, "working_design_ref"),
    do: {:ok, plan, []}

  def bind(_, _, _), do: {:error, :working_design_unavailable}
end
