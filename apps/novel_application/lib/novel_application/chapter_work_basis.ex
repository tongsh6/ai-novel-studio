defmodule NovelApplication.ChapterWorkBasis do
  @moduledoc "The current, supplied chapter-work receipt and position qualification shared by the tool catalogue and execution."
  alias NovelApplication.MaterialPage
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.ProseCreation
  alias NovelPersistence.CreativeMaterialRepo

  @doc "Only an actual, currently selected unambiguous continuation offers next."
  def next_target(%{"chapter_target" => %{"kind" => kind}} = position)
      when kind in ~w(after_chapter empty_volume after_volume) do
    if position["stale"] != true, do: position["chapter_target"]
  end

  def next_target(_), do: nil

  @doc "Only actual same-session, versioned and supplied working design receipts."
  def receipts(%RequestIR{} = request) do
    for obs <- Observation.usable_observations(request),
        obs.status == "ok",
        obs.content["material_kind"] == "chapter_working_design",
        ref = Observation.identity(obs),
        obs.content["working_design_ref"] == ref,
        value =
          Map.take(
            obs.content,
            ~w(target chapter_title volume_title design material_basis work_id source_session_id)
          ),
        value["work_id"] == request.run[:work_id],
        value["source_session_id"] == request.run[:session_id],
        version = Observation.source_version(obs),
        is_binary(version) and MaterialPage.version(value) == version,
        into: %{},
        do: {ref, {value, version}}
  end

  def available_refs(request, position) do
    target =
      case position do
        %{"chapter_target" => %{} = target} ->
          target

        %{"basis" => %{"object_ref" => "chapter:" <> _ = ref}} ->
          %{"kind" => "chapter", "chapter_ref" => ref}

        %{"basis" => %{"object_ref" => nil, "slot_ref" => ref}} ->
          %{"kind" => "chapter_slot", "slot_ref" => ref}

        _ ->
          nil
      end

    # 只收窄本次可绑定的设计，不让材料撤回使历史设计或已核定章位一并失效。
    # 与 bind 使用同一材料版本权威；执行时仍须复核当时现值。
    for {ref, {value, _}} <- receipts(request),
        is_nil(target) or ProseCreation.chapter_target_identity(value["target"]) == target,
        :ok == CreativeMaterialRepo.verify(request.run[:work_id], value["material_basis"]),
        do: ref
  end
end
