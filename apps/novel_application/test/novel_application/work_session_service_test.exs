defmodule NovelApplication.WorkSessionServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{WorkService, WorkSessionService}
  alias NovelPersistence.{InteractionRepo, Repo}

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    {:ok, work} = WorkService.create(%{title: "会话测试作品"})
    %{work: work}
  end

  test "resume ensures an active session and pages transcript", %{work: work} do
    assert {:ok, snap} = WorkSessionService.resume(work.id)
    assert snap.active_session.status == "ACTIVE"
    assert snap.transcript == []

    for i <- 1..35 do
      {:ok, _} =
        InteractionRepo.record_user_message(%{
          work_id: work.id,
          session_id: snap.active_session.id,
          turn_id: "turn-#{i}",
          text: "第#{i}条消息"
        })
    end

    assert {:ok, paged} = WorkSessionService.resume(work.id)
    assert length(paged.transcript) == 30
    assert paged.transcript_page.has_more_before == true

    assert {:ok, around} =
             WorkSessionService.transcript_page(work.id, snap.active_session.id,
               around_turn_id: "turn-18",
               limit: 10
             )

    assert Enum.any?(around.transcript, &(&1.turn_id == "turn-18"))
    assert around.transcript_page.has_more_before == true
    assert around.transcript_page.has_more_after == true
  end

  test "create switches active session, archive forbids active, and search finds messages", %{
    work: work
  } do
    {:ok, first} = WorkSessionService.ensure_active(work.id)

    {:ok, _} =
      InteractionRepo.record_user_message(%{
        work_id: work.id,
        session_id: first.id,
        turn_id: "t-search",
        text: "深海遗迹的伏笔线索"
      })

    assert {:error, :cannot_archive_active_session} =
             WorkSessionService.archive(work.id, first.id)

    assert {:ok, second} = WorkSessionService.create(work.id, %{"title" => "第二卷筹备"})
    assert second.status == "ACTIVE"

    assert [%{turn_id: "t-search"}] = WorkSessionService.search_hits(work.id, "深海遗迹")
    assert Enum.any?(WorkSessionService.search(work.id, "深海遗迹"), &(&1.id == first.id))

    assert {:ok, archived} = WorkSessionService.archive(work.id, first.id)
    assert archived.status == "ARCHIVED"
  end
end
