defmodule NovelApplication.StructureMaterial do
  @moduledoc """
  Actual structure material for the existing archive read and evidence mechanism.
  It projects the same WorkStructure snapshot, including detached assets, without
  inventing slot identities or assuming a missing read means an empty position.
  """
  alias NovelDomain.{StructureProposal, WorkStructure}

  @objects %{volume: :volumes, chapter: :chapters, scene: :scenes}
  @parent %{volume: :work, chapter: :volume, scene: :chapter}

  def entries(state, target_ref) do
    with {:ok, directory} <- WorkStructure.slot_directory(state) do
      visible = reachable_slots(directory.volumes)
      by_ref = Map.new(visible, &{&1.slot_ref, &1})
      root = {:work, state.work_id}

      groups =
        state.slots
        |> Enum.group_by(&{@parent[&1.kind], &1.owner_id})
        |> Map.new(fn {owner, rows} -> {owner, Enum.sort_by(rows, & &1.seq)} end)

      objects = [
        root
        | for(
            {kind, key} <- Enum.sort(@objects),
            row <- Map.fetch!(state, key),
            do: {kind, row.id}
          )
      ]

      entries =
        Enum.flat_map(objects, fn owner ->
          [
            object_entry(state, owner, by_ref)
            | Enum.map(Map.get(groups, owner, []), &slot_entry(state, &1, by_ref))
          ]
        end)

      select(entries, target_ref)
    end
  end

  defp select(entries, nil), do: {:ok, entries}

  defp select(entries, target) do
    case Enum.find(entries, &(&1.ref == target)) do
      nil ->
        {:error, :structure_target_unavailable}

      %{material_kind: "structure_object"} = object ->
        {:ok,
         [
           object
           | Enum.filter(
               entries,
               &(&1.material_kind == "structure_slot" and &1.owner_ref == target)
             )
         ]}

      slot ->
        {:ok, [slot]}
    end
  end

  defp reachable_slots(rows) do
    Enum.flat_map(rows, fn row ->
      [row | reachable_slots(Map.get(row, :children) || [])]
    end)
  end

  defp object_entry(_state, {:work, id}, _) do
    ref = StructureProposal.wire({:work, id})

    %{
      ref: ref,
      label: "当前作品",
      material_kind: "structure_object",
      object_ref: ref,
      reachable: true
    }
  end

  defp object_entry(state, {kind, id} = object, visible) do
    row = Enum.find(Map.fetch!(state, @objects[kind]), &(&1.id == id))
    mount = Enum.find(state.slots, &(&1.kind == kind and &1.object_id == id))
    slot = if mount, do: {:slot, kind, mount.id}
    mounted_ref = StructureProposal.wire(slot)
    reachable = Map.has_key?(visible, slot)
    ref = StructureProposal.wire(object)

    %{
      ref: ref,
      label: row.title,
      material_kind: "structure_object",
      object_ref: ref,
      slot_ref: mounted_ref,
      reachable: reachable,
      status: row.status,
      owner_path: StructureProposal.owner_path(state, object)
    }
  end

  defp slot_entry(state, slot, visible) do
    ref = {:slot, slot.kind, slot.id}
    {:ok, binding} = WorkStructure.slot_binding(state, ref)
    dto = visible[ref]
    owner = StructureProposal.wire(binding.owner_ref)
    object = StructureProposal.wire(binding.object_ref)

    title =
      if slot.object_id do
        Enum.find(Map.fetch!(state, @objects[slot.kind]), &(&1.id == slot.object_id)).title
      else
        "空位置"
      end

    seq = if dto, do: Map.get(dto, :chapter_seq)
    complete = if dto, do: Map.get(dto, :chapter_seq_complete)
    wire = StructureProposal.wire(ref)

    %{
      ref: wire,
      label: title,
      material_kind: "structure_slot",
      slot_ref: wire,
      owner_ref: owner,
      object_ref: object,
      local_seq: slot.seq,
      chapter_seq: seq,
      chapter_seq_complete: complete,
      reachable: dto != nil,
      occupancy: if(object, do: "occupied", else: "empty"),
      binding_revision: slot.binding_revision,
      owner_path: StructureProposal.owner_path(state, binding.owner_ref)
    }
  end
end
