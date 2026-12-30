defmodule NovelPersistence.DataIntegrityTest do
  use NovelPersistence.DataCase, async: false

  alias NovelPersistence.{Repo, WorkRepo, WorkSessionRepo}
  alias NovelFoundation.ID

  test "作品和会话的真实归属在持久化层拒绝串线，活跃会话切换保持唯一" do
    {:ok, work} = WorkRepo.create(%{title: "甲"})
    {:ok, other} = WorkRepo.create(%{title: "乙"})
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "第一会话"})
    assert {:ok, ^session} = WorkSessionRepo.ensure_active_for_work(work.id)

    assert {:error, _} =
             Repo.query(
               "INSERT INTO work_sessions(id,work_id,title,status,last_opened_at,inserted_at,updated_at) VALUES (?,?,'重复','ACTIVE',CURRENT_TIMESTAMP,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP)",
               [ID.uuid(), work.id]
             )

    assert {:error, _} =
             Repo.query(
               "INSERT INTO interactions(id,work_id,session_id,turn_id,role,content,inserted_at,updated_at) VALUES (?,?,?,'错误','user','{}',CURRENT_TIMESTAMP,CURRENT_TIMESTAMP)",
               [ID.uuid(), other.id, session.id]
             )

    {:ok, second} = WorkSessionRepo.create_active(%{work_id: work.id, title: "第二会话"})
    assert not is_nil(WorkSessionRepo.get_by_work(work.id, session.id))
    assert WorkSessionRepo.get_by_work(work.id, session.id).status == "EXITED"
    assert {:ok, activated} = WorkSessionRepo.activate(work.id, session.id)
    assert activated.status == "ACTIVE"
    assert WorkSessionRepo.get_by_work(work.id, second.id).status == "EXITED"
    assert {:ok, same} = WorkSessionRepo.activate(work.id, session.id)
    assert same.status == "ACTIVE"
    assert {:ok, _} = WorkSessionRepo.archive(WorkSessionRepo.get_by_work(work.id, second.id))

    assert {:error, :cannot_activate_archived_session} =
             WorkSessionRepo.activate(work.id, second.id)

    assert {:ok, current} = WorkSessionRepo.ensure_active_for_work(work.id)
    assert current.id == session.id
  end

  test "会话历史只能向真实归属的执行段追加，错误追加不改变原始历史" do
    alias NovelPersistence.AuthoringSessionLog

    {:ok, work} = WorkRepo.create(%{title: "甲"})
    {:ok, other} = WorkRepo.create(%{title: "乙"})
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "甲会话"})
    {:ok, second} = WorkSessionRepo.create_active(%{work_id: other.id, title: "乙会话"})
    run = ID.uuid()
    scope = %{work_id: work.id, session_id: session.id, run_id: run, parent_turn_ref: "turn"}
    message = %{role: "user", provenance: "author", blocks: [%{type: "text", text: "雨停了。"}]}

    assert {:ok, %{inserted: 1}} =
             AuthoringSessionLog.append_messages(scope, [message], %{status: "running"})

    assert {:error, :session_scope_mismatch} =
             AuthoringSessionLog.append_messages(%{scope | work_id: other.id}, [message], %{
               status: "completed"
             })

    assert {:error, :run_scope_mismatch} =
             AuthoringSessionLog.append_messages(
               %{scope | work_id: other.id, session_id: second.id},
               [message],
               %{status: "completed"}
             )

    assert {:error, :run_scope_mismatch} =
             AuthoringSessionLog.append_messages(
               %{scope | parent_turn_ref: "another"},
               [message],
               %{status: "completed"}
             )

    assert [original] = AuthoringSessionLog.fetch_session_messages(work.id, session.id)
    assert original.canonical_ref.run_id == run
    assert AuthoringSessionLog.fetch_session_messages(other.id, second.id) == []
    assert AuthoringSessionLog.fetch_segment(run).parent_turn_ref == scope.parent_turn_ref
    assert AuthoringSessionLog.fetch_segment(run).last_sequence == original.canonical_ref.sequence
    assert [] == Repo.query!("PRAGMA foreign_key_check").rows
  end

  test "同一场只能有一个现役正文且不能把其他作品的场当本作品正文" do
    {:ok, work} = WorkRepo.create(%{title: "甲"})
    {:ok, other} = WorkRepo.create(%{title: "乙"})
    scene = ID.uuid()

    Repo.query!(
      "INSERT INTO scenes(id,work_id,title,status,inserted_at,updated_at) VALUES (?,?, '场','PLANNED',CURRENT_TIMESTAMP,CURRENT_TIMESTAMP)",
      [scene, work.id]
    )

    draft_sql =
      "INSERT INTO drafts(id,work_id,scene_id,document,status,revision,inserted_at,updated_at) VALUES (?,?,?,?,?, ?,CURRENT_TIMESTAMP,CURRENT_TIMESTAMP)"

    document = Jason.encode!(%{"blocks" => [%{"kind" => "text", "text" => "雨停了。"}]})
    first = ID.uuid()
    assert {:ok, _} = Repo.query(draft_sql, [first, work.id, scene, document, "ACCEPTED", 1])

    assert {:error, _} =
             Repo.query(draft_sql, [ID.uuid(), work.id, scene, document, "EDITED_ACCEPTED", 2])

    assert {:error, _} =
             Repo.query(draft_sql, [ID.uuid(), other.id, scene, document, "ACCEPTED", 1])

    Repo.query!("UPDATE drafts SET status='SUPERSEDED' WHERE id=?", [first])

    assert {:ok, _} =
             Repo.query(draft_sql, [ID.uuid(), work.id, scene, document, "EDITED_ACCEPTED", 3])

    assert [[1]] =
             Repo.query!(
               "SELECT count(*) FROM drafts WHERE scene_id=? AND status IN ('ACCEPTED','EDITED_ACCEPTED')",
               [scene]
             ).rows

    assert [] == Repo.query!("PRAGMA foreign_key_check").rows
  end
end
