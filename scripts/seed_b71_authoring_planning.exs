# B71 原生计划场景：复用已有计划种子，另建独立空作品作为跨作品隔离对照。
Code.require_file("seed_p1_chapter_draft_generation.exs", __DIR__)

alias NovelApplication.{WorkService, WorkSessionService}

{:ok, isolation_work} = WorkService.create(%{"title" => "B71 计划作品隔离对照"})
{:ok, isolation_snapshot} = WorkSessionService.resume(isolation_work.id)

IO.puts(
  "[b71-planning-isolation-seed] isolation_work_id=#{isolation_work.id} isolation_session_id=#{isolation_snapshot.active_session.id}"
)
