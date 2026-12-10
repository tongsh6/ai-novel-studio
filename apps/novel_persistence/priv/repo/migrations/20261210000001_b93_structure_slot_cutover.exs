defmodule NovelPersistence.Repo.Migrations.B93StructureSlotCutover do
  @moduledoc """
  B93 原结构到三层强类型位置关系的一次性迁移。

  现有消费者协调切换后，由正式 Ecto migration 入口执行。
  up/0 仅在实际迁移事务内执行；不提供独立数据库分配或修复入口。
  """

  use Ecto.Migration
  alias NovelDomain.WorkStructure
  alias NovelDomain.WorkStructure.Order
  alias NovelFoundation.ID
  alias NovelPersistence.WorkStructureRepo.SlotStore
  alias NovelPersistence.Schemas.{VolumeSlot, ChapterSlot, SceneSlot}

  @tables [
    {:volume, :volumes, VolumeSlot, "volume_slots", "volumes", nil, "volume_id", "volumes"},
    {:chapter, :chapters, ChapterSlot, "chapter_slots", "chapters", "volume_id", "chapter_id",
     "chapters"},
    {:scene, :scenes, SceneSlot, "scene_slots", "scenes", "chapter_id", "scene_id", "scenes"}
  ]
  @old_indexes ~w(volumes_work_id_seq_index chapters_volume_id_seq_index chapters_work_id_seq_index scenes_chapter_id_seq_index)
  @removed_fields %{
    "volumes" => ["seq"],
    "chapters" => ["volume_id", "seq"],
    "scenes" => ["chapter_id", "seq"],
    "drafts" => []
  }

  @doc "DDL for the exact cutover, using fixed table/column names and composite work-scoped FKs."
  def ddl do
    parent_indexes =
      for table <- ~w(volumes chapters scenes),
          do: "CREATE UNIQUE INDEX #{table}_id_work_id_uq ON #{table}(id, work_id)"

    slot_ddl =
      Enum.flat_map(@tables, fn {_kind, _key, _schema, table, _content, parent, occupant,
                                 object_table} ->
        parent_table =
          case table do
            "chapter_slots" -> "volumes"
            "scene_slots" -> "chapters"
            _ -> nil
          end

        columns =
          [
            "id TEXT NOT NULL PRIMARY KEY",
            "work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT",
            if(parent, do: "#{parent} TEXT NOT NULL"),
            "seq INTEGER NOT NULL CHECK(seq > 0)",
            "#{occupant} TEXT",
            "binding_revision INTEGER NOT NULL DEFAULT 1 CHECK(binding_revision > 0)",
            "inserted_at TEXT NOT NULL",
            "updated_at TEXT NOT NULL",
            if(parent,
              do:
                "FOREIGN KEY (#{parent}, work_id) REFERENCES #{parent_table}(id, work_id) ON DELETE RESTRICT"
            ),
            "FOREIGN KEY (#{occupant}, work_id) REFERENCES #{object_table}(id, work_id) ON DELETE RESTRICT"
          ]
          |> Enum.reject(&is_nil/1)

        order = Enum.reject(["work_id", parent, "seq"], &is_nil/1) |> Enum.join(", ")

        [
          "CREATE TABLE #{table} (#{Enum.join(columns, ", ")})",
          "CREATE UNIQUE INDEX #{table}_order_uq ON #{table}(#{order})",
          "CREATE UNIQUE INDEX #{table}_occupant_uq ON #{table}(work_id, #{occupant})"
        ]
      end)

    parent_indexes ++ slot_ddl
  end

  @doc "Read-only projection of complete legacy metadata. No repair, number-gap inference or author-content rewriting."
  def plan(
        %{works: works, volumes: volumes, chapters: chapters, scenes: scenes},
        allocate \\ &ID.uuid/0
      ) do
    all = volumes ++ chapters ++ scenes
    work_ids = MapSet.new(works)

    if MapSet.size(work_ids) == length(works) and
         Enum.all?(all, &MapSet.member?(work_ids, &1.work_id)) do
      Enum.reduce_while(works, {:ok, []}, fn work_id, {:ok, acc} ->
        state = %{
          work_id: work_id,
          volumes: Enum.filter(volumes, &(&1.work_id == work_id)),
          chapters: Enum.filter(chapters, &(&1.work_id == work_id)),
          scenes: Enum.filter(scenes, &(&1.work_id == work_id))
        }

        case project_work(state, allocate) do
          {:ok, projected} -> {:cont, {:ok, [projected | acc]}}
          {:error, reason} -> {:halt, {:error, {reason, work_id}}}
        end
      end)
      |> case do
        {:ok, rows} -> {:ok, Enum.reverse(rows)}
        error -> error
      end
    else
      {:error, :invalid_legacy_work_scope}
    end
  end

  defp project_work(old, allocate) do
    volumes = Enum.sort_by(old.volumes, & &1.seq)
    chapters = Enum.sort_by(old.chapters, & &1.seq)
    volume_ids = MapSet.new(volumes, & &1.id)
    chapter_ids = MapSet.new(chapters, & &1.id)
    chapters_by_volume = Enum.group_by(chapters, & &1.volume_id)
    scenes_by_chapter = Enum.group_by(old.scenes, & &1.chapter_id)
    chapter_order = Enum.flat_map(volumes, &Map.get(chapters_by_volume, &1.id, []))

    valid =
      Order.contiguous?(volumes) and Order.contiguous?(chapters) and
        Enum.all?(chapters, &MapSet.member?(volume_ids, &1.volume_id)) and
        Enum.all?(old.scenes, &MapSet.member?(chapter_ids, &1.chapter_id)) and
        Enum.map(chapter_order, & &1.id) == Enum.map(chapters, & &1.id) and
        Enum.all?(scenes_by_chapter, fn {_, rows} ->
          Order.contiguous?(Enum.sort_by(rows, & &1.seq))
        end)

    if valid do
      slots =
        slots_for(:volume, old.work_id, volumes, allocate) ++
          Enum.flat_map(volumes, fn v ->
            slots_for(:chapter, v.id, Map.get(chapters_by_volume, v.id, []), allocate)
          end) ++
          Enum.flat_map(chapters, fn c ->
            slots_for(
              :scene,
              c.id,
              Enum.sort_by(Map.get(scenes_by_chapter, c.id, []), & &1.seq),
              allocate
            )
          end)

      state = %{
        work_id: old.work_id,
        slots: slots,
        volumes: Enum.map(volumes, &Map.drop(&1, [:seq])),
        chapters: Enum.map(chapters, &Map.drop(&1, [:seq, :volume_id])),
        scenes: Enum.map(old.scenes, &Map.drop(&1, [:seq, :chapter_id]))
      }

      case WorkStructure.validate(state) do
        :ok -> {:ok, state}
        {:error, _} -> {:error, :unrepresentable_legacy_structure}
      end
    else
      {:error, :invalid_legacy_structure_order}
    end
  end

  defp slots_for(kind, owner_id, objects, allocate) do
    objects
    |> Enum.with_index(1)
    |> Enum.map(fn {object, seq} ->
      %{
        kind: kind,
        id: allocate.(),
        work_id: object.work_id,
        owner_id: owner_id,
        seq: seq,
        object_id: object.id,
        binding_revision: 1
      }
    end)
  end

  def up do
    db = repo()
    unless db.in_transaction?(), do: raise("B93 requires the actual migration transaction")

    unless db.query!("PRAGMA foreign_keys", []).rows == [[1]],
      do: raise("B93 requires foreign key enforcement")

    source = legacy_metadata(db)
    {:ok, projected} = plan(source)
    assert_draft_scope!(db)
    original_digest = retained_content_digest(db)

    Enum.each(ddl(), &db.query!(&1, []))
    now = DateTime.utc_now()

    Enum.each(projected, fn state ->
      Enum.each(@tables, fn {kind, _, schema, _, _, _, _, _} ->
        rows =
          state.slots
          |> Enum.filter(&(&1.kind == kind))
          |> Enum.map(fn slot ->
            SlotStore.encode_slot(slot) |> Map.merge(%{inserted_at: now, updated_at: now})
          end)

        Enum.each(Enum.chunk_every(rows, 100), fn batch ->
          {count, _} = db.insert_all(schema, batch)
          unless count == length(batch), do: raise("B93 backfill incomplete")
        end)
      end)
    end)

    assert_projection!(projected)
    assert_foreign_keys!(db)

    # Only this coordinated cutover retires the old authority. No dual writer.
    Enum.each(@old_indexes, &db.query!("DROP INDEX " <> &1, []))

    for {table, columns} <- @removed_fields, column <- columns do
      db.query!("ALTER TABLE #{table} DROP COLUMN #{column}", [])
    end

    unless retained_content_digest(db) == original_digest,
      do: raise("B93 content preservation check failed")

    assert_projection!(projected)
    assert_foreign_keys!(db)
  end

  def down do
    raise "B93 cannot be reversed into object-owned ordinals without losing real empty positions; use the migration transaction rollback"
  end

  defp legacy_metadata(db) do
    works = db.query!("SELECT id FROM works ORDER BY id", []).rows |> Enum.map(&hd/1)
    fields = [:id, :work_id, :title, :status, :seq]

    Enum.reduce(@tables, %{works: works}, fn {_kind, key, _schema, _, table, parent, _, _}, acc ->
      keys = fields ++ if(parent, do: [String.to_existing_atom(parent)], else: [])
      columns = Enum.map_join(keys, ", ", &Atom.to_string/1)
      rows = db.query!("SELECT #{columns} FROM #{table} ORDER BY work_id, seq, id", []).rows
      Map.put(acc, key, Enum.map(rows, &Map.new(Enum.zip(keys, &1))))
    end)
  end

  defp assert_draft_scope!(db) do
    if db.query!(
         """
         SELECT count(*) FROM drafts d LEFT JOIN scenes s ON s.id=d.scene_id
         WHERE d.id IS NULL OR s.id IS NULL OR d.work_id<>s.work_id
         """,
         []
       ).rows != [[0]], do: raise("B93 draft parent scope is invalid")
  end

  defp retained_content_digest(db) do
    @removed_fields
    |> Enum.sort()
    |> Enum.map(fn {table, removed} ->
      columns =
        db.query!("PRAGMA table_info(#{table})", []).rows
        |> Enum.map(&Enum.at(&1, 1))
        |> Enum.reject(&(&1 in removed))

      selection = Enum.map_join(columns, ", ", &quote_column/1)
      # Bounded keyset pages preserve all retained fields, including every
      # draft and design value, without storing an author-content copy.
      digest = digest_rows(db, table, selection, nil, :crypto.hash_init(:sha256))
      {table, columns, digest}
    end)
  end

  defp quote_column(name), do: "\"" <> String.replace(name, "\"", "\"\"") <> "\""

  defp digest_rows(db, table, columns, after_id, digest) do
    {where, args} = if after_id, do: {" WHERE id > ?", [after_id]}, else: {"", []}

    rows =
      db.query!("SELECT id, #{columns} FROM #{table}#{where} ORDER BY id LIMIT 256", args).rows

    case rows do
      [] ->
        :crypto.hash_final(digest)

      _ ->
        digest =
          Enum.reduce(rows, digest, fn row, acc ->
            :crypto.hash_update(acc, :erlang.term_to_binary(row, [:deterministic]))
          end)

        digest_rows(db, table, columns, hd(List.last(rows)), digest)
    end
  end

  defp assert_projection!(expected) do
    Enum.each(expected, fn state ->
      {:ok, current} = SlotStore.load(state.work_id)
      expected_slots = Enum.sort_by(state.slots, &{&1.kind, &1.owner_id, &1.seq})

      unless current.slots == expected_slots,
        do: raise("B93 backfilled slots differ from actual source")

      for key <- [:volumes, :chapters, :scenes] do
        original = Map.fetch!(state, key) |> Enum.sort_by(& &1.id)

        actual =
          Map.fetch!(current, key)
          |> Enum.map(&Map.take(&1, [:id, :work_id, :title, :status]))
          |> Enum.sort_by(& &1.id)

        unless actual == original, do: raise("B93 object identity check failed")
      end
    end)
  end

  defp assert_foreign_keys!(db) do
    unless db.query!("PRAGMA foreign_key_check", []).rows == [],
      do: raise("B93 foreign key check failed")
  end
end
