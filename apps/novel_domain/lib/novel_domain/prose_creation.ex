defmodule NovelDomain.ProseCreation do
  @moduledoc """
  First prose for one explicit scene object. A new scene/chapter can be
  materialized by the same persisted structure proposal, never by ordinal.
  """
  alias NovelDomain.{ProseText, StructureProposal, WorkStructure}

  @doc "The independent coordinates an author can choose for first prose."
  def target_fields do
    [
      {"opening", ~w(volume_title chapter_title)},
      {"after_chapter", ~w(after_chapter_ref chapter_title)},
      {"empty_chapter", ~w(chapter_ref base_hash)},
      {"after_volume", ~w(after_volume_ref volume_title chapter_title)},
      {"between_chapters", ~w(after_chapter_ref before_chapter_ref chapter_title)},
      {"chapter_slot", ~w(slot_ref chapter_title)},
      {"reserved_chapter", ~w(slot_ref chapter_title)},
      {"empty_volume", ~w(volume_ref chapter_title)},
      {"existing_scene", ~w(chapter_ref base_hash scene_ref)}
    ]
  end

  @doc "Pure position lookup has no proposed titles."
  def position_fields do
    target_fields()
    |> Enum.reject(&(elem(&1, 0) in ~w(empty_chapter existing_scene reserved_chapter)))
    |> Enum.map(fn {kind, fields} -> {kind, fields -- ~w(chapter_title volume_title)} end)
  end

  @doc "A working chapter design addresses the chapter, not its storage scene."
  def chapter_target_fields do
    [
      {"chapter", ["chapter_ref"]}
      | Enum.reject(target_fields(), &(elem(&1, 0) in ["empty_chapter", "existing_scene"]))
    ]
  end

  def optional_target_fields("existing_scene"), do: []
  def optional_target_fields(_), do: ["scene_title"]

  def chapter_target(%{"chapter_ref" => ref}), do: %{"kind" => "chapter", "chapter_ref" => ref}
  def chapter_target(%{} = target), do: Map.drop(target, ["scene_title", "base_hash"])
  def chapter_target(_), do: nil

  @doc "A proposed title is presentation, not a chapter position or identity."
  def chapter_target_identity(%{} = target),
    do: target |> chapter_target() |> Map.drop(["chapter_title", "volume_title"])

  def chapter_target_identity(_), do: nil

  def validate_chapter_target(%{"kind" => "chapter", "chapter_ref" => "chapter:" <> id} = target)
      when id != "" and map_size(target) == 2, do: :ok

  def validate_chapter_target(%{"kind" => "chapter"}), do: {:error, :invalid_creation_target}

  def validate_chapter_target(%{"kind" => kind} = target) do
    case List.keyfind(chapter_target_fields(), kind, 0) do
      {_, fields} ->
        if Map.keys(target) -- ["kind" | fields] == [] and
             Enum.all?(fields, &ProseText.present?(target[&1])),
           do: :ok,
           else: {:error, :invalid_creation_target}

      _ ->
        {:error, :invalid_creation_target}
    end
  end

  def validate_chapter_target(_), do: {:error, :invalid_creation_target}

  def validate_target(%{"kind" => kind} = target) do
    case List.keyfind(target_fields(), kind, 0) do
      {_, fields} ->
        missing =
          for field <- fields, not ProseText.present?(target[field]), do: "target." <> field

        optional = optional_target_fields(kind)

        extra =
          for field <- Map.keys(target) -- (["kind" | fields] ++ optional), do: "target." <> field

        missing =
          missing ++
            for field <- optional,
                Map.has_key?(target, field),
                not ProseText.present?(target[field]),
                do: "target." <> field

        if missing == [] and extra == [],
          do: :ok,
          else: {:error, {:invalid_prose_input, %{missing: missing, unexpected: extra}}}

      nil ->
        {:error, :invalid_creation_target}
    end
  end

  def validate_target(_), do: {:error, :invalid_creation_target}

  @doc "Resolve a supplied chapter ordinal into a real chapter or an unambiguous creation position."
  def resolve_chapter_target(state, %{"kind" => "chapter_seq", "chapter_seq" => seq} = target)
      when is_integer(seq) and seq > 0 do
    with {:ok, directory} <- WorkStructure.slot_directory(state) do
      existing =
        Enum.find(
          chapters(directory.volumes),
          &(&1.chapter_seq_complete and &1.chapter_seq == seq)
        )

      case existing do
        %{object_ref: {:chapter, _} = ref} ->
          {:ok, %{"kind" => "chapter", "chapter_ref" => StructureProposal.wire(ref)}}

        %{occupancy: :empty, slot_ref: slot} ->
          {:ok,
           %{
             "kind" => "chapter_slot",
             "slot_ref" => StructureProposal.wire(slot),
             "chapter_title" => target["chapter_title"]
           }}

        nil ->
          if directory.unknown_volume_positions == 0 and
               seq == directory.known_chapter_positions + 1 do
            ordinal_tail(directory.volumes, target)
          else
            {:error, :chapter_position_changed}
          end
      end
    end
  end

  def resolve_chapter_target(_, %{"kind" => "chapter_seq"}),
    do: {:error, :invalid_creation_target}

  def resolve_chapter_target(state, %{"kind" => kind, "after_chapter_seq" => seq} = target)
      when kind in ["after_chapter", "between_chapters"] and is_integer(seq) and seq > 0 do
    with {:ok, directory} <- WorkStructure.slot_directory(state),
         {:ok, left} <- ordinal_chapter(directory, seq),
         {:ok, right} <- ordinal_right(directory, kind, target["before_chapter_seq"]) do
      result =
        target
        |> Map.drop(~w(after_chapter_seq before_chapter_seq))
        |> Map.put("after_chapter_ref", left)

      {:ok, if(right, do: Map.put(result, "before_chapter_ref", right), else: result)}
    end
  end

  def resolve_chapter_target(_, %{} = target), do: {:ok, target}
  def resolve_chapter_target(_, _), do: {:error, :invalid_creation_target}

  def expected_chapter_seq(%{"kind" => "chapter_seq", "chapter_seq" => seq}), do: seq
  def expected_chapter_seq(%{"after_chapter_seq" => seq}) when is_integer(seq), do: seq + 1
  def expected_chapter_seq(_), do: nil

  defp ordinal_chapter(directory, seq) do
    case Enum.find(
           chapters(directory.volumes),
           &(&1.chapter_seq_complete and &1.chapter_seq == seq)
         ) do
      %{object_ref: {:chapter, _} = ref} -> {:ok, StructureProposal.wire(ref)}
      _ -> {:error, :chapter_position_changed}
    end
  end

  defp ordinal_right(_, "after_chapter", nil), do: {:ok, nil}

  defp ordinal_right(directory, "between_chapters", seq) when is_integer(seq) and seq > 0,
    do: ordinal_chapter(directory, seq)

  defp ordinal_right(_, _, _), do: {:error, :invalid_creation_target}

  defp ordinal_tail([], target) do
    {:ok,
     %{
       "kind" => "opening",
       "volume_title" => target["volume_title"],
       "chapter_title" => target["chapter_title"]
     }}
  end

  defp ordinal_tail(volumes, target) do
    case List.last(volumes) do
      %{object_ref: {:volume, _} = volume, children: []} ->
        {:ok,
         %{
           "kind" => "empty_volume",
           "volume_ref" => StructureProposal.wire(volume),
           "chapter_title" => target["chapter_title"]
         }}

      %{children: children} when is_list(children) ->
        case List.last(children) do
          %{object_ref: {:chapter, _} = chapter} ->
            {:ok,
             %{
               "kind" => "after_chapter",
               "after_chapter_ref" => StructureProposal.wire(chapter),
               "chapter_title" => target["chapter_title"]
             }}

          _ ->
            {:error, :chapter_position_changed}
        end

      _ ->
        {:error, :chapter_position_changed}
    end
  end

  @doc "Resolve an explicit location against the reachable directory, before allocating any identity."
  def creation_input(state, %{"target" => target} = args) do
    with :ok <- validate_target(target),
         {:ok, directory} <- WorkStructure.slot_directory(state),
         {:ok, placement} <- placement(target, state, directory.volumes) do
      {:ok, Map.merge(Map.delete(args, "target"), placement)}
    end
  end

  defp placement(%{"kind" => "reserved_chapter"} = t, _, _), do: fill_chapter(t)

  defp placement(%{"kind" => "chapter_slot", "slot_ref" => ref} = t, _, volumes) do
    case Enum.find(chapters(volumes), &(StructureProposal.wire(&1.slot_ref) == ref)) do
      %{occupancy: :empty} -> fill_chapter(t)
      _ -> {:error, :chapter_slot_unavailable}
    end
  end

  defp placement(%{"kind" => kind} = t, state, volumes)
       when kind in ~w(opening after_volume empty_volume after_chapter between_chapters) do
    with {:ok, {owner, position, _, _}} <- locate(t, state, volumes) do
      case owner do
        {:work, id} -> new_volume(t, id, position)
        {:volume, _} -> new_chapter(t, [], StructureProposal.wire(owner), position)
      end
    end
  end

  defp placement(%{"chapter_ref" => ref} = t, _, volumes) do
    with %{children: scenes} <- by_ref(chapters(volumes), ref) do
      case t["kind"] do
        "empty_chapter" when scenes == [] ->
          new_scene(t, [], ref)

        "existing_scene" ->
          if by_ref(scenes, t["scene_ref"]),
            do: {:ok, Map.take(t, ~w(chapter_ref scene_ref base_hash))},
            else: {:error, :invalid_prose_target}

        _ ->
          {:error, :chapter_not_empty}
      end
    else
      _ -> {:error, :invalid_prose_target}
    end
  end

  defp chapters(volumes), do: Enum.flat_map(volumes, &(&1.children || []))
  @doc "Resolve a prospective chapter coordinate without allocating or naming any object."
  def prospective_position(state, target) do
    with {:ok, directory} <- WorkStructure.slot_directory(state),
         {:ok, {owner, position, global_seq, local_seq}} <-
           locate(target, state, directory.volumes),
         {:ok, basis} <- StructureProposal.position_basis(state, owner, position) do
      {:ok, %{chapter_seq: global_seq, local_seq: local_seq, basis: basis}}
    end
  end

  defp locate(%{"kind" => "opening"}, state, []) do
    if state.slots == [] and state.volumes == [] and state.chapters == [] and state.scenes == [],
      do: {:ok, {{:work, state.work_id}, %{"kind" => "first"}, 1, 1}},
      else: {:error, :work_not_empty}
  end

  defp locate(%{"kind" => "opening"}, _, _), do: {:error, :work_not_empty}

  defp locate(%{"kind" => "after_volume", "after_volume_ref" => ref}, state, volumes) do
    with %{object_ref: {:volume, _} = object} = last <- List.last(volumes),
         true <- StructureProposal.wire(object) == ref do
      {:ok, {{:work, state.work_id}, after_slot(last), next_global(volumes), 1}}
    else
      _ -> {:error, :volume_position_changed}
    end
  end

  defp locate(%{"kind" => "empty_volume", "volume_ref" => ref}, _, volumes) do
    {prior, rest} = Enum.split_while(volumes, &(StructureProposal.wire(&1.object_ref) != ref))

    case rest do
      [%{object_ref: owner, children: []} | _] ->
        {:ok, {owner, %{"kind" => "first"}, next_global(prior), 1}}

      _ ->
        {:error, :volume_position_changed}
    end
  end

  defp locate(%{"after_chapter_ref" => ref} = t, _, volumes) do
    with %{owner_ref: owner} = left <- by_ref(chapters(volumes), ref),
         volume <- Enum.find(volumes, &(&1.object_ref == owner)),
         [^left | rest] <- Enum.drop_while(volume.children, &(&1 != left)),
         true <- right_boundary?(rest, t["before_chapter_ref"]) do
      seq = if left.chapter_seq_complete, do: left.chapter_seq + 1
      {:ok, {owner, after_slot(left), seq, left.seq + 1}}
    else
      _ -> {:error, :chapter_position_changed}
    end
  end

  defp locate(_, _, _), do: {:error, :invalid_creation_target}

  defp next_global(volumes) do
    if Enum.all?(volumes, &is_list(&1.children)),
      do: length(chapters(volumes)) + 1
  end

  defp by_ref(items, ref), do: Enum.find(items, &(StructureProposal.wire(&1.object_ref) == ref))
  defp right_boundary?([], nil), do: true

  defp right_boundary?([next | _], ref) when is_binary(ref),
    do: StructureProposal.wire(next.object_ref) == ref

  defp right_boundary?(_, _), do: false

  defp after_slot(slot),
    do: %{"kind" => "after", "anchor_slot_ref" => StructureProposal.wire(slot.slot_ref)}

  defp new_volume(t, work, position) do
    new_chapter(
      t,
      create("volume", "work:" <> work, t["volume_title"], position),
      "local:volume",
      %{"kind" => "first"}
    )
  end

  defp new_chapter(t, ops, parent, position) do
    new_scene(t, ops ++ create("chapter", parent, t["chapter_title"], position), "local:chapter")
  end

  defp fill_chapter(t) do
    new_scene(t, [attach("chapter", t["slot_ref"], t["chapter_title"])], "local:chapter")
  end

  defp new_scene(t, ops, chapter) do
    title = t["scene_title"] || t["chapter_title"] || "正文"
    ops = ops ++ create("scene", chapter, title, %{"kind" => "first"})

    {:ok,
     Map.merge(Map.take(t, ["base_hash"]), %{
       "chapter_ref" => chapter,
       "scene_ref" => "local:scene",
       "structure" => %{"operations" => ops}
     })}
  end

  defp create(kind, owner, title, position) do
    slot = kind <> "_slot"

    [
      %{
        "op" => "reserve",
        "kind" => kind,
        "owner_ref" => owner,
        "position" => position,
        "as" => slot
      },
      attach(kind, "local:" <> slot, title)
    ]
  end

  defp attach(kind, slot, title) do
    %{
      "op" => "create_attach",
      "kind" => kind,
      "slot_ref" => slot,
      "object" => %{"title" => title},
      "as" => kind
    }
  end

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
         (StructureProposal.qualified_candidate?(payload["structure"], :prose_creation) and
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

  @doc "章名的编辑权只属于本稿中实际创建并挂接的目标章。"
  def new_chapter_title(%{
        "mode" => "create",
        "chapter_id" => id,
        "chapter_title" => title,
        "structure" => %{"operations" => operations}
      })
      when is_binary(id) and is_list(operations) do
    ref = StructureProposal.wire({:chapter, id})

    if Enum.any?(
         operations,
         &match?(
           %{"op" => "create_attach", "object_ref" => ^ref, "object" => %{"title" => ^title}},
           &1
         )
       ),
       do: title
  end

  def new_chapter_title(_), do: nil

  @doc "不另建改名操作。沿用交付中的真实对象、位置和原前置条件。"
  def retitle(payload, title) do
    if ProseText.present?(title) and not String.contains?(title, ["\n", "\r"]) and
         is_binary(new_chapter_title(payload)) do
      ref = StructureProposal.wire({:chapter, payload["chapter_id"]})

      operations =
        Enum.map(payload["structure"]["operations"], fn
          %{"op" => "create_attach", "object_ref" => ^ref} = op ->
            put_in(op, ["object", "title"], title)

          op ->
            op
        end)

      # preview 是原结构按当时目录生成的说明。实际回执由事务按生效后的目录重新生成。
      structure =
        payload["structure"] |> Map.delete("preview") |> Map.put("operations", operations)

      {:ok, Map.merge(payload, %{"chapter_title" => title, "structure" => structure})}
    else
      {:error, :invalid_structure_title}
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

  # The structure operation anchors the left slot and its parent's order.
  # The author also named the right *chapter*, which can move without the slots moving.
  defp verify_right_boundary(state, chapter, %{"before_chapter_ref" => ref}) do
    if Enum.any?(state.slots, fn slot ->
         slot.kind == :chapter and slot.owner_id == elem(chapter.owner_ref, 1) and
           slot.seq == chapter.seq + 1 and is_binary(slot.object_id) and
           "chapter:" <> slot.object_id == ref
       end),
       do: :ok,
       else: {:error, :prose_target_stale}
  end

  defp verify_right_boundary(_state, _chapter, _payload), do: :ok

  defp verify_expected_seq(_, nil), do: :ok
  defp verify_expected_seq(%{chapter_seq_complete: true, chapter_seq: seq}, seq), do: :ok
  defp verify_expected_seq(_, _), do: {:error, :prose_target_stale}

  def verify_target(state, payload) do
    with true <- plan?(payload) || {:error, :invalid_prose_create},
         {:ok, target} <- target(state, payload["chapter_id"], payload["scene_id"]),
         true <- target.path == payload["target_path"] || {:error, :prose_target_stale},
         :ok <- verify_expected_seq(target.chapter, payload["expected_chapter_seq"]),
         :ok <- verify_right_boundary(state, target.chapter, payload) do
      :ok
    end
  end
end
