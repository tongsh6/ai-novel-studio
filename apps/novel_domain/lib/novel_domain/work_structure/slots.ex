defmodule NovelDomain.WorkStructure.Slots do
  @moduledoc """
  卷、章、场共用的有序位置与挂接关系。输入是完整的同作品实际结构及内容身份，
  不生成 ID，不读取正文，不写数据库，也不解释模型参数。

  此组件是 B93 新结构切换的领域实现。原对象序号接口只在完整持久化切换前存在；
  禁止从旧章号合成可供作者或模型操作的 slot 身份。
  """

  alias NovelDomain.WorkStructure.Order
  alias NovelFoundation.Enums.StructureStatus

  @objects %{volume: :volumes, chapter: :chapters, scene: :scenes}
  @owners %{volume: :work, chapter: :volume, scene: :chapter}
  @kinds [:volume, :chapter, :scene]

  @doc "完整快照的结构不变量；位置行与内容对象彼此独立。"
  def validate(%{work_id: work_id, slots: slots} = state)
      when is_binary(work_id) and is_list(slots) do
    with true <- Enum.all?(@kinds, &valid_objects?(state, &1)),
         objects <- inventory(state),
         true <- Enum.all?(slots, &valid_slot?(&1, work_id, objects)),
         true <- unique?(Enum.map(slots, &ref/1)),
         true <- unique?(for s <- slots, s.object_id != nil, do: {s.kind, s.object_id}),
         true <- Enum.all?(groups(slots), fn {_key, rows} -> Order.contiguous?(rows) end) do
      :ok
    else
      _ -> {:error, :invalid_slot_structure}
    end
  end

  def validate(_), do: {:error, :invalid_slot_structure}

  defp valid_objects?(state, kind) do
    case Map.get(state, @objects[kind]) do
      rows when is_list(rows) ->
        Enum.all?(rows, fn
          %{id: id, work_id: work_id, status: status} = row ->
            identity?(id) and work_id == state.work_id and
              status in StructureStatus.values() and
              not Enum.any?([:seq, :volume_id, :chapter_id], &Map.has_key?(row, &1))

          _ ->
            false
        end) and unique?(Enum.map(rows, & &1.id))

      _ ->
        false
    end
  end

  defp valid_slot?(
         %{
           kind: kind,
           id: id,
           work_id: work_id,
           owner_id: owner,
           seq: seq,
           object_id: object,
           binding_revision: revision
         },
         work_id,
         objects
       )
       when kind in @kinds and is_integer(seq) and seq > 0 and
              is_integer(revision) and revision > 0 do
    identity?(id) and identity?(owner) and
      owner_exists?(kind, owner, work_id, objects) and
      (is_nil(object) or
         match?(%{status: status} when status != "ARCHIVED", objects[{kind, object}]))
  end

  defp valid_slot?(_, _, _), do: false

  defp owner_exists?(:volume, owner, work_id, _objects), do: owner == work_id

  defp owner_exists?(kind, owner, _work_id, objects),
    do: Map.has_key?(objects, {@owners[kind], owner})

  defp inventory(state) do
    Map.new(
      for kind <- @kinds, row <- Map.fetch!(state, @objects[kind]), do: {{kind, row.id}, row}
    )
  end

  defp identity?(id), do: is_binary(id) and id != ""
  defp unique?(items), do: length(items) == MapSet.size(MapSet.new(items))
  defp ref(slot), do: {:slot, slot.kind, slot.id}
  defp owner_ref(slot), do: {@owners[slot.kind], slot.owner_id}
  defp object_ref(%{object_id: nil}), do: nil
  defp object_ref(slot), do: {slot.kind, slot.object_id}
  defp group_key(slot), do: {slot.kind, slot.owner_id}

  defp groups(slots) do
    slots
    |> Enum.group_by(&group_key/1)
    |> Map.new(fn {key, rows} -> {key, Enum.sort_by(rows, & &1.seq)} end)
  end

  @doc "实际结构版本只包含关系与绑定变化，不包含标题、设计、正文或进度。"
  def version(state) do
    facts =
      state.slots
      |> Enum.map(&{ref(&1), &1.owner_id, &1.seq, &1.object_id, &1.binding_revision})
      |> Enum.sort()

    :crypto.hash(:sha256, :erlang.term_to_binary({state.work_id, facts}, [:deterministic]))
    |> Base.encode16(case: :lower)
  end

  @doc "真实候选的局部绑定前提；显示序号不构成绑定身份。"
  def binding(state, slot_ref) do
    with {:ok, slot} <- find_slot(state, slot_ref) do
      {:ok,
       %{
         slot_ref: ref(slot),
         work_id: slot.work_id,
         owner_ref: owner_ref(slot),
         object_ref: object_ref(slot),
         binding_revision: slot.binding_revision
       }}
    end
  end

  @doc """
  原子计算明确操作的最终结构。expected_bindings 来自真实已供应的 slot，
  不是模型填写的版本。失败不返回中间状态；调用者在现作者裁决事务持久化结果。
  """
  def apply(state, operations, expected_bindings \\ [])

  def apply(state, operations, expected_bindings)
      when is_list(operations) and operations != [] and is_list(expected_bindings) do
    with :ok <- validate(state),
         :ok <- qualify(state, expected_bindings),
         :ok <- fresh_slot_ids(state, operations),
         {:ok, staged} <- run_operations(state, operations),
         next <- final_bindings(state, staged),
         :ok <- validate(next) do
      {:ok,
       %{
         next: next,
         slot_changes: changes(state, next),
         created_objects: created_objects(state, next),
         updated_objects: updated_objects(state, next)
       }}
    end
  end

  def apply(_, _, _), do: {:error, :invalid_structure_operation}

  defp qualify(state, bindings) do
    if Enum.all?(bindings, fn
         %{slot_ref: slot_ref} = expected -> binding(state, slot_ref) == {:ok, expected}
         _ -> false
       end), do: :ok, else: {:error, :slot_binding_stale}
  end

  # An app-allocated new ID cannot reuse a removed slot, including within
  # this same compound operation. Historical ID allocation stays with ID.
  defp fresh_slot_ids(state, operations) do
    ids = for {:reserve, slot_ref, _, _} <- operations, do: slot_ref

    if unique?(ids ++ Enum.map(state.slots, &ref/1)),
      do: :ok,
      else: {:error, :duplicate_slot_identity}
  end

  defp run_operations(state, operations) do
    Enum.reduce_while(operations, {:ok, state}, fn operation, {:ok, current} ->
      case execute(current, operation) do
        {:ok, next} -> {:cont, {:ok, next}}
        {:error, _} = error -> {:halt, error}
      end
    end)
  end

  defp execute(state, {:reserve, {:slot, kind, id}, owner, position}) when kind in @kinds do
    with true <- identity?(id) || {:error, :invalid_slot_identity},
         :ok <- available_owner(state, kind, owner),
         {:ok, anchor} <- normalize_position(kind, position) do
      slot = %{
        kind: kind,
        id: id,
        work_id: state.work_id,
        owner_id: elem(owner, 1),
        seq: 1,
        object_id: nil,
        binding_revision: 1
      }

      insert_slot(state, slot, anchor)
    end
  end

  defp execute(state, {:attach, slot_ref, {kind, object_id}}) do
    with {:ok, target} <- find_slot(state, slot_ref),
         true <- target.kind == kind || {:error, :slot_kind_mismatch},
         true <- is_nil(target.object_id) || {:error, :slot_occupied},
         :ok <- available_owner(state, kind, owner_ref(target)),
         {:ok, _object} <- active_object(state, kind, object_id),
         true <-
           not Enum.any?(state.slots, &(&1.kind == kind and &1.object_id == object_id)) ||
             {:error, :object_already_attached} do
      {:ok, replace_slot(state, %{target | object_id: object_id})}
    end
  end

  defp execute(
         state,
         {:create_attach, slot_ref,
          %{id: id, work_id: work_id, title: title, status: status} = object}
       ) do
    with {:ok, target} <- find_slot(state, slot_ref),
         true <-
           (work_id == state.work_id and identity?(id) and is_binary(title) and
              String.trim(title) != "" and
              status in StructureStatus.values() and status != "ARCHIVED") ||
             {:error, :invalid_structure_object},
         true <-
           not Enum.any?([:seq, :volume_id, :chapter_id], &Map.has_key?(object, &1)) ||
             {:error, :invalid_structure_object},
         key <- @objects[target.kind],
         true <-
           not Enum.any?(Map.fetch!(state, key), &(&1.id == id)) ||
             {:error, :duplicate_structure_identity} do
      staged = Map.update!(state, key, &(&1 ++ [object]))
      execute(staged, {:attach, slot_ref, {target.kind, id}})
    end
  end

  # Object attributes are independent of their current mounting and position.
  defp execute(state, {:rename_object, {kind, id}, title}) do
    with {:ok, object} <- active_object(state, kind, id),
         true <-
           (is_binary(title) and String.trim(title) != "") ||
             {:error, :invalid_structure_title} do
      updated = %{object | title: title}

      {:ok,
       Map.update!(state, @objects[kind], fn rows ->
         Enum.map(rows, &if(&1.id == id, do: updated, else: &1))
       end)}
    end
  end

  defp execute(state, {:detach, slot_ref}) do
    with {:ok, source} <- find_slot(state, slot_ref),
         true <- not is_nil(source.object_id) || {:error, :slot_empty} do
      {:ok, replace_slot(state, %{source | object_id: nil})}
    end
  end

  defp execute(state, {:move_slot, slot_ref, owner, position}) do
    with {:ok, source} <- find_slot(state, slot_ref),
         :ok <- available_owner(state, source.kind, owner),
         {:ok, anchor} <- normalize_position(source.kind, position) do
      state
      |> remove_slot(source)
      |> insert_slot(%{source | owner_id: elem(owner, 1)}, anchor)
    end
  end

  defp execute(state, {:move_attachment, source_ref, target_ref}) do
    with {:ok, source, target} <- transfer_slots(state, source_ref, target_ref),
         true <- is_nil(target.object_id) || {:error, :slot_occupied} do
      {:ok,
       state
       |> replace_slot(%{source | object_id: nil})
       |> replace_slot(%{target | object_id: source.object_id})}
    end
  end

  defp execute(state, {:swap_attachments, first_ref, second_ref}) do
    with {:ok, first, second} <- transfer_slots(state, first_ref, second_ref),
         true <- not is_nil(second.object_id) || {:error, :slot_empty} do
      {:ok,
       state
       |> replace_slot(%{first | object_id: second.object_id})
       |> replace_slot(%{second | object_id: first.object_id})}
    end
  end

  defp execute(state, {:remove_slot, slot_ref}) do
    with {:ok, slot} <- find_slot(state, slot_ref),
         true <- is_nil(slot.object_id) || {:error, :slot_occupied} do
      {:ok, remove_slot(state, slot)}
    end
  end

  defp execute(_, _), do: {:error, :invalid_structure_operation}

  defp transfer_slots(state, source_ref, target_ref) do
    with true <- source_ref != target_ref || {:error, :same_structure_slot},
         {:ok, source} <- find_slot(state, source_ref),
         {:ok, target} <- find_slot(state, target_ref),
         true <- source.kind == target.kind || {:error, :slot_kind_mismatch},
         true <- not is_nil(source.object_id) || {:error, :slot_empty},
         :ok <- available_owner(state, target.kind, owner_ref(target)),
         :ok <- available_owner(state, source.kind, owner_ref(source)) do
      {:ok, source, target}
    end
  end

  defp find_slot(state, {:slot, kind, id}) when kind in @kinds do
    case Enum.find(state.slots, &(&1.kind == kind and &1.id == id)) do
      nil -> {:error, :structure_slot_unavailable}
      row -> {:ok, row}
    end
  end

  defp find_slot(_, _), do: {:error, :structure_slot_unavailable}

  defp active_object(state, kind, id) when kind in @kinds do
    case Enum.find(Map.fetch!(state, @objects[kind]), &(&1.id == id and &1.status != "ARCHIVED")) do
      nil -> {:error, :structure_target_unavailable}
      object -> {:ok, object}
    end
  end

  defp active_object(_, _, _), do: {:error, :structure_target_unavailable}

  defp available_owner(%{work_id: id}, :volume, {:work, id}), do: :ok

  defp available_owner(state, kind, {owner_kind, id}) when kind in [:chapter, :scene] do
    if @owners[kind] == owner_kind do
      with {:ok, _} <- active_object(state, owner_kind, id), do: :ok
    else
      {:error, :structure_owner_unavailable}
    end
  end

  defp available_owner(_, _, _), do: {:error, :structure_owner_unavailable}

  defp normalize_position(_kind, position) when position in [:first, :last], do: {:ok, position}

  defp normalize_position(kind, {direction, {:slot, kind, id}})
       when direction in [:before, :after],
       do: {:ok, {direction, id}}

  defp normalize_position(_, _), do: {:error, :invalid_structure_position}

  defp local_slots(state, key),
    do: state.slots |> Enum.filter(&(group_key(&1) == key)) |> Enum.sort_by(& &1.seq)

  defp replace_group(state, key, rows) do
    %{state | slots: Enum.reject(state.slots, &(group_key(&1) == key)) ++ Order.resequence(rows)}
  end

  defp insert_slot(state, slot, position) do
    key = group_key(slot)

    with {:ok, rows} <- Order.insert(local_slots(state, key), slot, position),
         do: {:ok, replace_group(state, key, rows)}
  end

  defp remove_slot(state, slot) do
    key = group_key(slot)
    replace_group(state, key, Enum.reject(local_slots(state, key), &(ref(&1) == ref(slot))))
  end

  defp replace_slot(state, slot),
    do: %{state | slots: Enum.map(state.slots, &if(ref(&1) == ref(slot), do: slot, else: &1))}

  defp final_bindings(before, staged) do
    originals = Map.new(before.slots, &{ref(&1), &1})

    slots =
      Enum.map(staged.slots, fn slot ->
        case originals[ref(slot)] do
          nil ->
            %{slot | binding_revision: 1}

          old ->
            changed? = {old.owner_id, old.object_id} != {slot.owner_id, slot.object_id}
            %{slot | binding_revision: old.binding_revision + if(changed?, do: 1, else: 0)}
        end
      end)

    %{staged | slots: Enum.sort_by(slots, &{&1.kind, &1.owner_id, &1.seq})}
  end

  @doc "Actual final changes include deleted slots and every passively renumbered slot."
  def changes(before, after_state) do
    old = Map.new(before.slots, &{ref(&1), &1})
    new = Map.new(after_state.slots, &{ref(&1), &1})

    (Map.keys(old) ++ Map.keys(new))
    |> Enum.uniq()
    |> Enum.sort()
    |> Enum.flat_map(fn slot_ref ->
      case {old[slot_ref], new[slot_ref]} do
        {same, same} -> []
        {old_row, new_row} -> [%{slot_ref: slot_ref, before: old_row, after: new_row}]
      end
    end)
  end

  defp created_objects(before, after_state) do
    old = inventory(before)

    after_state
    |> inventory()
    |> Enum.reject(fn {key, _} -> Map.has_key?(old, key) end)
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.map(fn {object_ref, object} -> %{object_ref: object_ref, object: object} end)
  end

  defp updated_objects(before, after_state) do
    old = inventory(before)

    after_state
    |> inventory()
    |> Enum.flat_map(fn {object_ref, row} ->
      case old[object_ref] do
        %{title: title} when title != row.title ->
          [%{object_ref: object_ref, before: title, after: row.title}]

        _ ->
          []
      end
    end)
    |> Enum.sort_by(& &1.object_ref)
  end

  @doc "从根可达的实际位置目录，空位是真实位置，未挂接父级的子结构不进入阅读树。"
  def directory(state) do
    with :ok <- validate(state) do
      groups = groups(state.slots)
      objects = inventory(state)

      {volumes, {count, unknown}} =
        Enum.map_reduce(Map.get(groups, {:volume, state.work_id}, []), {0, 0}, fn slot,
                                                                                  {n, gaps} ->
          dto = slot_dto(slot, objects)

          if is_nil(slot.object_id) do
            {Map.put(dto, :children, nil), {n, gaps + 1}}
          else
            {chapters, next} =
              Enum.map_reduce(Map.get(groups, {:chapter, slot.object_id}, []), n, fn chapter,
                                                                                     seq ->
                c = slot_dto(chapter, objects)

                scenes =
                  if chapter.object_id,
                    do:
                      Enum.map(
                        Map.get(groups, {:scene, chapter.object_id}, []),
                        &slot_dto(&1, objects)
                      )

                c =
                  Map.merge(c, %{
                    chapter_seq: seq + 1,
                    chapter_seq_complete: gaps == 0,
                    children: scenes
                  })

                {c, seq + 1}
              end)

            {Map.put(dto, :children, chapters), {next, gaps}}
          end
        end)

      {:ok,
       %{
         work_id: state.work_id,
         volumes: volumes,
         known_chapter_positions: count,
         unknown_volume_positions: unknown
       }}
    end
  end

  defp slot_dto(slot, objects) do
    object = objects[object_ref(slot)]

    %{
      slot_ref: ref(slot),
      kind: slot.kind,
      owner_ref: owner_ref(slot),
      object_ref: object_ref(slot),
      seq: slot.seq,
      binding_revision: slot.binding_revision,
      occupancy: if(object, do: :occupied, else: :empty),
      title: if(object, do: Map.get(object, :title)),
      status: if(object, do: Map.get(object, :status))
    }
  end
end
