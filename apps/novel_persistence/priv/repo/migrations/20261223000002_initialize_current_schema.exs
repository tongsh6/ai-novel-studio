defmodule NovelPersistence.Repo.Migrations.InitializeCurrentSchema do
  @moduledoc """
  Unreleased, desktop-first SQLite baseline. Only actual production entities,
  canonical history and current SQL consumers are created. Existing databases
  require an explicit data decision; this migration never upgrades or clears them.
  """
  use Ecto.Migration

  @statements [
    """
    CREATE TABLE works (
      id TEXT NOT NULL PRIMARY KEY, title TEXT NOT NULL, genre TEXT, status TEXT NOT NULL DEFAULT 'ACCEPTED',
      core_selling_point TEXT, target_reader TEXT, tone_preference TEXT, adopted_at TEXT,
      revision INTEGER NOT NULL DEFAULT 1, premise TEXT, theme TEXT, main_goal TEXT,
      target_length INTEGER, planned_volumes INTEGER, serial_form TEXT, planning_direction TEXT,
      pen_name TEXT, tags TEXT, style_summary TEXT, synopsis TEXT, writing_status TEXT, cover BLOB,
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL
    )
    """,
    "CREATE INDEX works_status_index ON works(status)",
    """
    CREATE TABLE work_sessions (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT,
      title TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'ACTIVE', last_opened_at TEXT NOT NULL,
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL
    )
    """,
    "CREATE UNIQUE INDEX work_sessions_id_work_id_uq ON work_sessions(id, work_id)",
    "CREATE UNIQUE INDEX work_sessions_one_active_per_work_uq ON work_sessions(work_id) WHERE status = 'ACTIVE'",
    "CREATE INDEX work_sessions_work_id_status_last_opened_at_index ON work_sessions(work_id, status, last_opened_at)",
    "CREATE INDEX work_sessions_work_id_updated_at_index ON work_sessions(work_id, updated_at)",
    """
    CREATE TABLE interactions (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT,
      session_id TEXT,
      turn_id TEXT NOT NULL, role TEXT NOT NULL, content TEXT NOT NULL,
      source_type TEXT NOT NULL DEFAULT 'turn', source_ref TEXT, scope_ref TEXT,
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      FOREIGN KEY (session_id, work_id) REFERENCES work_sessions(id, work_id) ON DELETE RESTRICT
    )
    """,
    "CREATE UNIQUE INDEX interactions_id_work_id_uq ON interactions(id, work_id)",
    "CREATE INDEX interactions_work_id_turn_id_index ON interactions(work_id, turn_id)",
    "CREATE INDEX interactions_scope_ref_index ON interactions(scope_ref)",
    "CREATE INDEX interactions_source_ref_index ON interactions(source_ref)",
    "CREATE INDEX interactions_session_id_inserted_at_index ON interactions(session_id, inserted_at)",
    """
    CREATE TABLE characters (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT, name TEXT NOT NULL,
      aliases TEXT, role TEXT, narrative_role TEXT, summary TEXT, status TEXT NOT NULL DEFAULT 'ACCEPTED',
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL
    )
    """,
    "CREATE INDEX characters_work_id_name_index ON characters(work_id, name)",
    "CREATE INDEX characters_work_id_status_index ON characters(work_id, status)",
    """
    CREATE TABLE memory_items (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT, content TEXT NOT NULL, summary TEXT,
      type TEXT NOT NULL, scope TEXT NOT NULL DEFAULT 'WORK', status TEXT NOT NULL DEFAULT 'CONFIRMED',
      source_type TEXT NOT NULL, version INTEGER NOT NULL DEFAULT 1, tags TEXT,
      supersedes_ref TEXT, superseded_by_ref TEXT, inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL
    )
    """,
    "CREATE INDEX memory_items_work_id_status_scope_type_index ON memory_items(work_id, status, scope, type)",
    """
    CREATE TABLE volumes (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT, title TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'PLANNED',
      blueprint TEXT, inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL
    )
    """,
    "CREATE UNIQUE INDEX volumes_id_work_id_uq ON volumes(id, work_id)",
    "CREATE INDEX volumes_work_id_status_index ON volumes(work_id, status)",
    """
    CREATE TABLE chapters (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT, title TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'PLANNED',
      summary TEXT, plan_direction TEXT, inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL
    )
    """,
    "CREATE UNIQUE INDEX chapters_id_work_id_uq ON chapters(id, work_id)",
    "CREATE INDEX chapters_work_id_status_index ON chapters(work_id, status)",
    """
    CREATE TABLE scenes (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT, title TEXT NOT NULL, status TEXT NOT NULL DEFAULT 'PLANNED',
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL
    )
    """,
    "CREATE UNIQUE INDEX scenes_id_work_id_uq ON scenes(id, work_id)",
    "CREATE INDEX scenes_work_id_status_index ON scenes(work_id, status)",
    """
    CREATE TABLE drafts (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT, scene_id TEXT NOT NULL, document TEXT NOT NULL,
      status TEXT NOT NULL, revision INTEGER NOT NULL DEFAULT 1 CHECK(revision > 0),
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      FOREIGN KEY (scene_id, work_id) REFERENCES scenes(id, work_id) ON DELETE RESTRICT
    )
    """,
    "CREATE UNIQUE INDEX drafts_one_current_per_scene_uq ON drafts(work_id, scene_id) WHERE status IN ('ACCEPTED','EDITED_ACCEPTED')",
    "CREATE INDEX drafts_scene_id_status_index ON drafts(scene_id, status)",
    "CREATE INDEX drafts_work_id_status_index ON drafts(work_id, status)",
    """
    CREATE TABLE volume_slots (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT,
      seq INTEGER NOT NULL CHECK(seq > 0), volume_id TEXT,
      binding_revision INTEGER NOT NULL DEFAULT 1 CHECK(binding_revision > 0),
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      FOREIGN KEY (volume_id, work_id) REFERENCES volumes(id, work_id) ON DELETE RESTRICT
    )
    """,
    "CREATE UNIQUE INDEX volume_slots_occupant_uq ON volume_slots(work_id, volume_id)",
    "CREATE UNIQUE INDEX volume_slots_order_uq ON volume_slots(work_id, seq)",
    """
    CREATE TABLE chapter_slots (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT,
      volume_id TEXT NOT NULL, seq INTEGER NOT NULL CHECK(seq > 0), chapter_id TEXT,
      binding_revision INTEGER NOT NULL DEFAULT 1 CHECK(binding_revision > 0),
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      FOREIGN KEY (volume_id, work_id) REFERENCES volumes(id, work_id) ON DELETE RESTRICT,
      FOREIGN KEY (chapter_id, work_id) REFERENCES chapters(id, work_id) ON DELETE RESTRICT
    )
    """,
    "CREATE UNIQUE INDEX chapter_slots_occupant_uq ON chapter_slots(work_id, chapter_id)",
    "CREATE UNIQUE INDEX chapter_slots_order_uq ON chapter_slots(work_id, volume_id, seq)",
    """
    CREATE TABLE scene_slots (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE RESTRICT,
      chapter_id TEXT NOT NULL, seq INTEGER NOT NULL CHECK(seq > 0), scene_id TEXT,
      binding_revision INTEGER NOT NULL DEFAULT 1 CHECK(binding_revision > 0),
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      FOREIGN KEY (chapter_id, work_id) REFERENCES chapters(id, work_id) ON DELETE RESTRICT,
      FOREIGN KEY (scene_id, work_id) REFERENCES scenes(id, work_id) ON DELETE RESTRICT
    )
    """,
    "CREATE UNIQUE INDEX scene_slots_occupant_uq ON scene_slots(work_id, scene_id)",
    "CREATE UNIQUE INDEX scene_slots_order_uq ON scene_slots(work_id, chapter_id, seq)",
    """
    CREATE TABLE authoring_run_segments (
      run_id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL, session_id TEXT NOT NULL,
      parent_turn_ref TEXT, header TEXT NOT NULL, message_count INTEGER NOT NULL DEFAULT 0 CHECK(message_count >= 0),
      first_sequence INTEGER, last_sequence INTEGER, format_version TEXT NOT NULL,
      inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      FOREIGN KEY (session_id, work_id) REFERENCES work_sessions(id, work_id) ON DELETE RESTRICT
    )
    """,
    "CREATE UNIQUE INDEX authoring_run_segments_owner_uq ON authoring_run_segments(run_id, session_id, work_id)",
    "CREATE INDEX authoring_run_segments_work_session_index ON authoring_run_segments(work_id, session_id)",
    """
    CREATE TABLE authoring_session_messages (
      id TEXT NOT NULL PRIMARY KEY, work_id TEXT NOT NULL, session_id TEXT NOT NULL, run_id TEXT NOT NULL,
      sequence INTEGER NOT NULL CHECK(sequence > 0), run_sequence INTEGER NOT NULL CHECK(run_sequence > 0), role TEXT NOT NULL,
      message TEXT NOT NULL, format_version TEXT NOT NULL, inserted_at TEXT NOT NULL, updated_at TEXT NOT NULL,
      FOREIGN KEY (run_id, session_id, work_id) REFERENCES authoring_run_segments(run_id, session_id, work_id)
        ON DELETE RESTRICT DEFERRABLE INITIALLY DEFERRED
    )
    """,
    "CREATE UNIQUE INDEX authoring_session_messages_run_id_run_sequence_index ON authoring_session_messages(run_id, run_sequence)",
    "CREATE UNIQUE INDEX authoring_session_messages_session_id_sequence_index ON authoring_session_messages(session_id, sequence)",
    "CREATE INDEX authoring_session_messages_work_session_index ON authoring_session_messages(work_id, session_id)",
    """
    CREATE TABLE work_review_jobs (
      id INTEGER PRIMARY KEY AUTOINCREMENT, work_id TEXT NOT NULL REFERENCES works(id) ON DELETE CASCADE,
      source_id TEXT NOT NULL,
      kind TEXT NOT NULL, target TEXT NOT NULL, claim TEXT, available_at INTEGER DEFAULT 0,
      attempts INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (source_id, work_id) REFERENCES interactions(id, work_id) ON DELETE CASCADE
    )
    """,
    "CREATE UNIQUE INDEX work_review_jobs_source_id_kind_target_index ON work_review_jobs(source_id, kind, target)",
    "CREATE INDEX work_review_jobs_work_id_available_at_index ON work_review_jobs(work_id, available_at)",
    """
    CREATE TABLE work_review_findings (
      work_id TEXT NOT NULL REFERENCES works(id) ON DELETE CASCADE, target TEXT NOT NULL,
      basis TEXT NOT NULL, result TEXT NOT NULL
    )
    """,
    "CREATE UNIQUE INDEX work_review_findings_work_id_target_index ON work_review_findings(work_id, target)",
    """
    CREATE VIRTUAL TABLE prose_search_index USING fts5(
      work_id UNINDEXED,
      chapter_id UNINDEXED,
      chapter_title,
      content,
      tokenize='trigram'
    )
    """,
    """
    CREATE TABLE prose_search_watermarks (
      work_id TEXT NOT NULL PRIMARY KEY REFERENCES works(id) ON DELETE CASCADE, indexed_at TEXT NOT NULL, source_fingerprint TEXT NOT NULL
    )
    """
  ]

  def up do
    db = repo()

    unless db.in_transaction?(),
      do: raise("Current schema initialization requires the migration transaction")

    unless db.query!(
             "SELECT name FROM sqlite_master WHERE type = 'table' AND name <> 'schema_migrations' AND name NOT LIKE 'sqlite_%'",
             []
           ).rows == [],
           do:
             raise(
               "Current schema initialization requires an empty database; existing author data is not migrated or deleted"
             )

    unless db.query!("PRAGMA foreign_keys", []).rows == [[1]],
      do: raise("Current schema requires foreign key enforcement")

    Enum.each(@statements, &db.query!(&1, []))
  end

  def down do
    raise "Current schema is an initialization baseline; database disposal requires explicit authorization"
  end
end
