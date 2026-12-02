# Isolated authoring baseline: an existing role, without a candidate or memory event.
alias NovelApplication.{WorkService, WorkSessionService}
alias NovelPersistence.Repo
alias NovelPersistence.Schemas.Character

{:ok, work} =
  WorkService.create(%{
    "title" => "角色演化记忆边界验收作品",
    "genre" => "赛博修仙",
    "premise" => "林烬在灵源矿区追查失踪散修的线索。"
  })

Repo.insert!(%Character{
  work_id: work.id,
  name: "林烬",
  summary: "守卫矿区的主角，擅长正面突袭。",
  narrative_role: "PROTAGONIST",
  status: "ACCEPTED",
  provisional_active: false
})

{:ok, %{active_session: session}} = WorkSessionService.resume(work.id)
IO.puts("[au09-character-evolution-seed] work_id=#{work.id} session_id=#{session.id}")
