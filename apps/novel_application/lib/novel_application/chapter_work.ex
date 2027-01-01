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
    ChapterWorkBasis,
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
               "已准备本章工作设计，尚未交稿或入书。" <>
                 if(Map.has_key?(position, "creation_target"), do: "位置已核定。", else: "本次未独立核定位置。") <>
                 if(value["chapter_title"],
                   do: "暂名《" <> value["chapter_title"] <> "》，供起稿参考。",
                   else: ""
                 ) <>
                 "写该章时可在 propose_prose 引用 working_design_ref；可先修改设计，也可直接交稿。"
           })
       }}
    end
  end

  def observe(_, _, _), do: {:error, :invalid_outline_structure}

  defp prepare(
         work,
         %{"target" => raw_target, "design" => raw, "used_materials" => selected} = input,
         %RequestIR{} = request,
         call_id
       ) do
    with true <- request.run[:work_id] == work || {:error, :invalid_creation_target},
         {:ok, original, prior_position} <- position_input(raw_target, request),
         {:ok, snapshot} <- WorkStructureRepo.slot_snapshot(work),
         {:ok, resolved} <- ProseCreation.resolve_chapter_target(snapshot, original),
         target = Map.drop(resolved, ~w(chapter_title volume_title)),
         :ok <- ProseCreation.validate_chapter_target(target),
         {:ok, titles} <- titles(input, target),
         {:ok, position} <- working_target(snapshot, original, target, request, call_id),
         :ok <- verify_next(prior_position, position),
         {:ok, design} <- Outline.working_chapter_design(raw),
         {:ok, basis} <- CreativeMaterialBasis.bind_used(work, request, selected),
         :ok <- CreativeMaterialRepo.verify(work, basis) do
      position =
        if is_map(prior_position) and is_integer(prior_position["expected_chapter_seq"]),
          do:
            put_in(
              position,
              ["creation_target", "expected_chapter_seq"],
              prior_position["expected_chapter_seq"]
            ),
          else: position

      position =
        case {position, titles["chapter_title"]} do
          {%{"creation_target" => _}, title} when is_binary(title) ->
            put_in(position, ["creation_target", "title"], "暂名《" <> title <> "》")

          _ ->
            position
        end

      {:ok,
       Map.merge(
         %{
           "target" => target,
           "design" => design,
           "material_basis" => basis,
           "work_id" => work,
           "source_session_id" => request.run[:session_id]
         },
         titles
       ), position}
    end
  end

  defp prepare(_, _, _, _), do: {:error, :invalid_outline_structure}

  defp position_input(seq, _) when is_integer(seq) and seq > 0,
    do: {:ok, %{"kind" => "chapter_seq", "chapter_seq" => seq}, nil}

  defp position_input("opening", _), do: {:ok, %{"kind" => "opening"}, nil}

  defp position_input("next", request) do
    position = NovelApplication.SessionHistory.supplied_creation_target(request, request)

    case ChapterWorkBasis.next_target(position) do
      %{} = target -> {:ok, target, position}
      _ -> {:error, :invalid_creation_target}
    end
  end

  defp position_input(%{"kind" => kind} = target, _) do
    fields =
      cond do
        kind == "after_chapter" and Map.has_key?(target, "after_chapter_seq") ->
          ~w(after_chapter_seq)

        kind == "between_chapters" and Map.has_key?(target, "after_chapter_seq") ->
          ~w(after_chapter_seq before_chapter_seq)

        kind != "opening" ->
          case List.keyfind(ProseCreation.chapter_target_fields(), kind, 0) do
            {_, fields} -> fields
            _ -> nil
          end

        true ->
          nil
      end

    if is_list(fields) and Enum.sort(Map.keys(target)) == Enum.sort(["kind" | fields]),
      do: {:ok, target, nil},
      else: {:error, :invalid_creation_target}
  end

  defp position_input(_, _), do: {:error, :invalid_creation_target}

  defp titles(input, target) do
    fields =
      case target["kind"] do
        "chapter" -> []
        kind when kind in ~w(opening after_volume) -> ~w(chapter_title volume_title)
        _ -> ["chapter_title"]
      end

    titles = Map.take(input, fields)

    if Map.keys(input) -- (~w(target design used_materials) ++ fields) == [] and
         Enum.all?(titles, fn {_, title} -> NovelDomain.ProseText.present?(title) end),
       do: {:ok, titles},
       else: {:error, :invalid_outline_structure}
  end

  defp verify_next(nil, _), do: :ok

  defp verify_next(selected, %{"creation_target" => current}) do
    if selected["structure_signature"] == current["structure_signature"] and
         selected["position_label"] == current["position_label"],
       do: :ok,
       else: {:error, :chapter_position_changed}
  end

  defp verify_next(_, _), do: {:error, :chapter_position_changed}

  defp existing_selection(work, ref, input, request, call_id) do
    with {:ok, page} <- NovelApplication.WorkArchiveService.read(work, "chapters", 0, ref),
         {:ok, selected} <-
           ProseCreationTool.existing_position_target(
             page,
             ProseCreation.expected_chapter_seq(input),
             request,
             call_id
           ) do
      {:ok, %{"creation_target" => selected, "facts" => page.facts}}
    end
  end

  defp working_target(
         %{work_id: work} = snapshot,
         original,
         %{"kind" => "chapter", "chapter_ref" => "chapter:" <> id},
         request,
         call_id
       ) do
    with {:ok, chapter} <- ReadingProjectionService.chapter_content(id, work),
         true <-
           Enum.any?(Observation.usable_observations(request), fn obs ->
             obs.content["tool"] == "read_chapter" and obs.content["chapter_id"] == id and
               ReadingProjectionService.prose_version(obs) ==
                 ReadingProjectionService.material_version(chapter)
           end) do
      select_position(snapshot, original, request, call_id)
    else
      _ -> {:error, :prose_read_required}
    end
  end

  defp working_target(
         %{work_id: work},
         _,
         %{"kind" => "reserved_chapter", "slot_ref" => slot},
         request,
         _
       ) do
    with {:ok, "artifact:" <> id} <- ProseCreationTool.reservation_for(request, slot),
         {:ok, _} <- AdoptionRepository.structure_candidate(work, id),
         do: {:ok, %{}}
  end

  defp working_target(snapshot, original, _, request, call_id),
    do: select_position(snapshot, original, request, call_id)

  defp select_position(snapshot, original, request, call_id) do
    case ProseCreationTool.select_position_snapshot(snapshot, original, request, call_id) do
      {:ok, selected} -> {:ok, %{"creation_target" => selected}}
      {:existing, ref} -> existing_selection(snapshot.work_id, ref, original, request, call_id)
      {:error, _} = error -> error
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

    with true <- work == request.run[:work_id],
         {value, version} <- Map.get(ChapterWorkBasis.receipts(request), ref),
         true <-
           ProseCreation.chapter_target_identity(value["target"]) ==
             ProseCreation.chapter_target_identity(target),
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
