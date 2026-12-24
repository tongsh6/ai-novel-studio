defmodule NovelWeb.WorkSessionsControllerTest do
  use NovelWeb.ConnCase, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.WorkService
  alias NovelPersistence.{InteractionRepo, Repo, WorkSessionRepo}

  setup do
    :ok = Sandbox.checkout(Repo)
    {:ok, work} = WorkService.create(%{title: "灵源纪元"})
    %{work: work}
  end

  test "active session selection does not send history; show reads the current page", %{
    conn: conn,
    work: work
  } do
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)

    for index <- 1..35 do
      {:ok, _} =
        InteractionRepo.record_user_message(%{
          work_id: work.id,
          session_id: session.id,
          turn_id: "turn-#{index}",
          text: "第#{index}句"
        })
    end

    selected = get(conn, "/api/works/#{work.id}/sessions/resume") |> json_response(200)
    assert selected["active_session"]["id"] == session.id
    refute Map.has_key?(selected, "transcript")

    body = get(conn, "/api/works/#{work.id}/sessions/#{session.id}") |> json_response(200)
    assert body["work_id"] == work.id
    assert body["session"]["id"] == session.id
    assert length(body["transcript"]) == 30
    assert Enum.map(body["transcript"], & &1["text"]) == Enum.map(6..35, &"第#{&1}句")
    assert body["transcript_page"]["has_more_before"] == true
    assert body["transcript_page"]["limit"] == 30

    for {requested, effective, returned} <- [{"5", 5, 5}, {"invalid", 30, 30}, {"999", 200, 35}] do
      page =
        build_conn()
        |> get("/api/works/#{work.id}/sessions/#{session.id}/transcript", %{"limit" => requested})
        |> json_response(200)

      assert page["transcript_page"]["limit"] == effective
      assert page["transcript_page"]["returned_count"] == returned

      assert Enum.map(page["transcript"], & &1["text"]) ==
               Enum.map((36 - returned)..35, &"第#{&1}句")
    end
  end

  test "GET session around_turn_id locates target turn and returns 404 when missing", %{
    conn: conn,
    work: work
  } do
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)

    for index <- 1..35 do
      {:ok, _} =
        InteractionRepo.record_user_message(%{
          work_id: work.id,
          session_id: session.id,
          turn_id: "turn-around-#{index}",
          text: "第#{index}句"
        })
    end

    conn_ok =
      get(conn, "/api/works/#{work.id}/sessions/#{session.id}", %{
        "around_turn_id" => "turn-around-18"
      })

    body = json_response(conn_ok, 200)
    assert "第18句" in Enum.map(body["transcript"], & &1["text"])
    assert body["transcript_page"]["has_more_before"] == true
    assert body["transcript_page"]["has_more_after"] == true

    conn_404 =
      get(conn, "/api/works/#{work.id}/sessions/#{session.id}", %{
        "around_turn_id" => "turn-missing"
      })

    assert json_response(conn_404, 404)["error"] == "turn_not_found"
  end

  test "POST create, GET search_hits, GET show, and POST archive lifecycle", %{
    conn: conn,
    work: work
  } do
    {:ok, first} = WorkSessionRepo.ensure_active_for_work(work.id)

    {:ok, _} =
      InteractionRepo.record_user_message(%{
        work_id: work.id,
        session_id: first.id,
        turn_id: "turn-hit",
        text: "星舰核心熔毁"
      })

    created =
      conn
      |> post("/api/works/#{work.id}/sessions", %{"title" => "新对话"})
      |> json_response(201)

    assert created["session"]["title"] == "新对话"
    assert created["session"]["status"] == "ACTIVE"

    hits =
      conn
      |> get("/api/works/#{work.id}/sessions/search_hits", %{"query" => "熔毁"})
      |> json_response(200)

    assert [%{"turn_id" => "turn-hit"}] = hits["hits"]

    shown =
      conn
      |> get("/api/works/#{work.id}/sessions/#{first.id}")
      |> json_response(200)

    assert shown["read_only"] == true

    archived =
      conn
      |> post("/api/works/#{work.id}/sessions/#{first.id}/archive")
      |> json_response(200)

    assert archived["session"]["status"] == "ARCHIVED"
  end
end
