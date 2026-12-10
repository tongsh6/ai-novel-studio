defmodule NovelPersistence.WorkStructureRepo.SlotStore do
  @moduledoc """
  固定三层位置关系的物理存取。只做强类型行映射、完整快照读取及领域变更集写入。
  WorkStructure 持有业务规则；WorkStructureRepo 的调用者持有同一作者裁决事务。
  """

  import Ecto.Query
  alias NovelDomain.WorkStructure
  alias NovelPersistence.Repo

  alias NovelPersistence.Schemas.{
    Volume,
    Chapter,
    Scene,
    VolumeSlot,
    ChapterSlot,
    SceneSlot,
    Work
  }

  @layouts [
    {:volume, :volumes, Volume, VolumeSlot, :work_id, :volume_id, [:blueprint]},
    {:chapter, :chapters, Chapter, ChapterSlot, :volume_id, :chapter_id,
     [:summary, :plan_direction]},
    {:scene, :scenes, Scene, SceneSlot, :chapter_id, :scene_id, []}
  ]
  @object_fields [:id, :work_id, :title, :status]
  @slot_fields [:id, :work_id, :seq, :binding_revision]

  @doc "同一读取快照内的真实结构及对象元数据；不得通过旧对象序号合成槽位。"
  def load(work_id) do
    with {:ok, id} <- Ecto.UUID.cast(work_id),
         true <- Repo.exists?(from(w in Work, where: w.id == ^id)) do
      state =
        Enum.reduce(@layouts, %{work_id: id, slots: []}, fn
          {kind, key, object_schema, slot_schema, _, _, _}, acc ->
            fields = object_fields(kind)

            objects =
              from(o in object_schema,
                where: o.work_id == ^id,
                order_by: [asc: o.id],
                select: map(o, ^fields)
              )
              |> Repo.all()

            slots =
              from(s in slot_schema, where: s.work_id == ^id)
              |> Repo.all()
              |> Enum.map(&decode_slot(kind, &1))

            acc
            |> Map.put(key, objects)
            |> Map.update!(:slots, &(&1 ++ slots))
        end)

      case WorkStructure.validate(state) do
        :ok -> {:ok, canonical_snapshot(state)}
        {:error, _} = error -> error
      end
    else
      _ -> {:error, :work_not_found}
    end
  end

  @doc "强类型数据库行和唯一领域关系互转。"
  def decode_slot(kind, row) do
    {_, _, _, _, owner, object, _} = layout!(kind)

    Map.merge(Map.take(row, @slot_fields), %{
      kind: kind,
      owner_id: Map.fetch!(row, owner),
      object_id: Map.fetch!(row, object)
    })
  end

  def encode_slot(%{kind: kind} = slot) do
    {_, _, _, _, owner, object, _} = layout!(kind)

    attrs =
      Map.take(slot, @slot_fields)
      |> Map.put(owner, slot.owner_id)
      |> Map.put(object, slot.object_id)

    attrs
  end

  defp object_fields(kind) do
    {_, _, _, _, _, _, extras} = layout!(kind)
    @object_fields ++ extras
  end

  defp object_attributes(kind, row) do
    fields = object_fields(kind)
    Map.new(fields, &{&1, Map.get(row, &1)})
  end

  def canonical_snapshot(state) do
    state =
      Enum.reduce(@layouts, state, fn {kind, key, _, _, _, _, _}, acc ->
        Map.update!(acc, key, fn objects ->
          objects
          |> Enum.map(&object_attributes(kind, &1))
          |> Enum.sort_by(& &1.id)
        end)
      end)

    Map.update!(state, :slots, &Enum.sort_by(&1, fn s -> {s.kind, s.owner_id, s.seq} end))
  end

  @doc """
  数据库即时唯一约束所需的真实写入顺序。
  输入只能是 WorkStructure 已计算的前后状态与最终变更；暂时释放不改变业务版本。
  """
  def write_plan(before, %{next: next, slot_changes: changes, created_objects: created} = plan) do
    with {:ok, objects} <- new_objects(created) do
      # Every current/final group is contiguous. A globally distinct
      # temporary sequence above their maximum is unused in every group.
      ceiling =
        (before.slots ++ next.slots)
        |> Enum.reduce(0, &max(&1.seq, &2))

      removals =
        for %{before: old, after: nil} <- changes,
            do: {:delete, slot_schema(old.kind), old.id}

      releases =
        changes
        |> Enum.filter(&(&1.before != nil and &1.after != nil))
        |> Enum.with_index(ceiling + 1)
        |> Enum.flat_map(fn {%{before: old, after: new}, temporary_seq} ->
          attrs =
            if {old.owner_id, old.seq} != {new.owner_id, new.seq},
              do: %{seq: temporary_seq},
              else: %{}

          attrs =
            if old.object_id != new.object_id and old.object_id != nil do
              {_, _, _, _, _, object, _} = layout!(old.kind)
              Map.put(attrs, object, nil)
            else
              attrs
            end

          if map_size(attrs) == 0,
            do: [],
            else: [{:release, slot_schema(old.kind), old.id, attrs}]
        end)

      final =
        Enum.flat_map(changes, fn
          %{before: nil, after: row} ->
            [{:insert, slot_schema(row.kind), encode_slot(row)}]

          %{after: nil} ->
            []

          %{after: row} ->
            [
              {:update, slot_schema(row.kind), row.id,
               Map.drop(encode_slot(row), [:id, :work_id])}
            ]
        end)

      updated =
        Enum.map(Map.get(plan, :updated_objects, []), fn %{object_ref: {kind, id}, after: title} ->
          {_, _, schema, _, _, _, _} = layout!(kind)
          {:update, schema, id, %{title: title}}
        end)

      {:ok, objects ++ removals ++ releases ++ final ++ updated}
    end
  end

  defp new_objects(created) do
    Enum.reduce_while(created, {:ok, []}, fn %{object_ref: {kind, id}, object: object},
                                             {:ok, acc} ->
      {_, _, schema, _, _, _, _} = layout!(kind)
      fields = object_fields(kind)

      if id == object.id and Enum.all?(Map.keys(object), &(&1 in fields)) do
        {:cont, {:ok, [{:insert, schema, object_attributes(kind, object)} | acc]}}
      else
        {:halt, {:error, :invalid_structure_object_fields}}
      end
    end)
    |> case do
      {:ok, rows} -> {:ok, Enum.reverse(rows)}
      error -> error
    end
  end

  @doc "仅在现外层事务中执行；数据库异常及后验不一致由外层事务回滚。"
  def persist(work_id, steps) do
    now = DateTime.utc_now()

    Enum.reduce_while(steps, :ok, fn step, :ok ->
      case execute(work_id, step, now) do
        {1, _} -> {:cont, :ok}
        _ -> {:halt, {:error, :structure_write_conflict}}
      end
    end)
  end

  defp execute(work_id, {:insert, schema, %{work_id: work_id} = attrs}, now) do
    Repo.insert_all(schema, [Map.merge(attrs, %{inserted_at: now, updated_at: now})])
  end

  defp execute(work_id, {:delete, schema, id}, _now),
    do: Repo.delete_all(scoped(schema, work_id, id))

  defp execute(work_id, {:release, schema, id, attrs}, _now),
    do: Repo.update_all(scoped(schema, work_id, id), set: Enum.to_list(attrs))

  defp execute(work_id, {:update, schema, id, attrs}, now),
    do:
      Repo.update_all(scoped(schema, work_id, id),
        set: Enum.to_list(Map.put(attrs, :updated_at, now))
      )

  defp scoped(schema, work_id, id),
    do: from(row in schema, where: row.id == ^id and row.work_id == ^work_id)

  defp slot_schema(kind) do
    {_, _, _, schema, _, _, _} = layout!(kind)
    schema
  end

  defp layout!(kind), do: Enum.find(@layouts, &(elem(&1, 0) == kind))
end
