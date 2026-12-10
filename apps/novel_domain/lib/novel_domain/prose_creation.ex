defmodule NovelDomain.ProseCreation do
  @moduledoc """
  First prose for one explicit scene object. A new scene/chapter can be
  materialized by the same persisted structure proposal, never by ordinal.
  """
  alias NovelDomain.{ProseText, StructureProposal, WorkStructure}

  def plan?(
        %{
          "mode" => "create",
          "chapter_id" => chapter,
          "scene_id" => scene,
          "target_path" => path,
          "base_hash" => _,
          "body" => body
        } = payload
      )
      when is_binary(chapter) and is_binary(scene) and is_list(path) and is_binary(body) do
    ProseText.present?(body) and path != [] and
      (is_nil(payload["structure"]) or
         (StructureProposal.qualified_candidate?(payload["structure"]) and
            Enum.all?(
              payload["structure"]["operations"],
              &(&1["op"] in ["reserve", "create_attach"])
            )))
  end

  def plan?(_), do: false

  def qualified_plan?(payload) do
    plan?(payload) and reservation_qualified?(payload) and
      case {payload["base_hash"], payload["observation_refs"]} do
        {nil, []} ->
          not is_nil(payload["structure"])

        {hash, refs} when is_binary(hash) and is_list(refs) and refs != [] ->
          Enum.all?(refs, &(is_binary(&1) and String.starts_with?(&1, "observation:")))

        _ ->
          false
      end
  end

  # The prerequisite is a separately adopted structure candidate, not canon.
  defp reservation_qualified?(%{
         "reservation_ref" => "artifact:" <> id,
         "reservation_observation_ref" => "observation:" <> receipt,
         "structure" => structure,
         "base_hash" => nil
       }) do
    id != "" and receipt != "" and StructureProposal.qualified_candidate?(structure)
  end

  defp reservation_qualified?(payload), do: not Map.has_key?(payload, "reservation_ref")

  def resolve(ref, locals) when is_binary(ref) do
    case ref do
      "local:" <> key ->
        case locals[key] do
          {kind, id} when kind in [:chapter, :scene] -> {:ok, {kind, id}}
          _ -> {:error, :invalid_prose_target}
        end

      _ ->
        StructureProposal.parse_ref(ref)
    end
  end

  def resolve(_, _), do: {:error, :invalid_prose_target}

  def prepare(state, args, structure, prior) do
    next = if structure, do: structure.next, else: state
    locals = if structure, do: Map.get(structure, :local_refs, %{}), else: %{}

    with true <-
           (is_map(args) and
              Map.keys(args) -- ~w(mode chapter_ref scene_ref structure base_hash body) ==
                []) ||
             {:error, :invalid_prose_create},
         true <-
           (args["mode"] == "create" and ProseText.present?(args["body"])) ||
             {:error, :empty_prose},
         :ok <- creation_operations(structure),
         {:ok, {:chapter, chapter_id}} <- resolve(args["chapter_ref"], locals),
         {:ok, {:scene, scene_id}} <- resolve(args["scene_ref"], locals),
         {:ok, target} <- target(next, chapter_id, scene_id),
         :ok <- current_base(state, chapter_id, scene_id, args["base_hash"], prior) do
      payload = %{
        "mode" => "create",
        "chapter_id" => chapter_id,
        "chapter_title" => target.chapter.title,
        "chapter_seq" => target.chapter.chapter_seq,
        "chapter_seq_complete" => target.chapter.chapter_seq_complete,
        "scene_id" => scene_id,
        "scene_title" => target.scene.title,
        "target_path" => target.path,
        "base_hash" => args["base_hash"],
        "body" => args["body"]
      }

      payload =
        if structure, do: Map.put(payload, "structure", structure.payload), else: payload

      {:ok, payload}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_prose_target}
    end
  end

  defp creation_operations(nil), do: :ok

  defp creation_operations(%{payload: %{"operations" => operations}}) do
    if Enum.all?(operations, &(&1["op"] in ["reserve", "create_attach"])),
      do: :ok,
      else: {:error, :invalid_prose_structure_operation}
  end

  # Existing chapter material must be the actual read basis. A new chapter
  # has no prior body. It is not safe to silently reuse an existing object.
  def current_base(state, chapter_id, scene_id, hash, prior) do
    if Enum.any?(state.chapters, &(&1.id == chapter_id)) do
      case prior do
        %{id: ^chapter_id, base_hash: ^hash, scenes: scenes} when is_binary(hash) ->
          existing_scene = Enum.find(scenes, &(&1.id == scene_id))

          if existing_scene && existing_scene.draft_id != nil,
            do: {:error, :stale_prose_base},
            else: :ok

        _ ->
          {:error, :stale_prose_base}
      end
    else
      if is_nil(prior) and is_nil(hash), do: :ok, else: {:error, :stale_prose_base}
    end
  end

  def target(state, chapter_id, scene_id) do
    with {:ok, directory} <- WorkStructure.slot_directory(state),
         %{} = chapter <-
           Enum.find(
             Enum.flat_map(directory.volumes, &(&1.children || [])),
             &(&1.object_ref == {:chapter, chapter_id})
           ),
         %{} = scene <- Enum.find(chapter.children || [], &(&1.object_ref == {:scene, scene_id})) do
      {:ok,
       %{
         chapter: chapter,
         scene: scene,
         path: StructureProposal.owner_path(state, {:scene, scene_id})
       }}
    else
      _ -> {:error, :invalid_prose_target}
    end
  end

  def verify_target(state, payload) do
    with true <- plan?(payload) || {:error, :invalid_prose_create},
         {:ok, target} <- target(state, payload["chapter_id"], payload["scene_id"]),
         true <- target.path == payload["target_path"] || {:error, :prose_target_stale} do
      :ok
    end
  end
end
