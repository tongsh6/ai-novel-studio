# B94 isolated synthetic prior turn, using actual product reads of the frozen sample.
# It is not evidence of earlier physical model calls.
Code.require_file("lib/tianlong_fixture.exs", __DIR__)

Code.require_file(
  "../apps/novel_application/test/support/authoring_session_fixtures.exs",
  __DIR__
)

alias NovelApplication.{
  AuthoringTranscript,
  ExplorationService,
  JudgmentProtocol,
  TestAuthoringSessionFixtures,
  WorkSessionService
}

alias NovelCommon.RequestIR
alias NovelPersistence.{AuthoringSessionLog, InteractionLifecycle, Repo}
alias NovelPersistence.Schemas.Work

{:ok, {work, session_id, run_id, turn_id}} =
  Repo.transaction(fn ->
    %{work: work, session_id: session_id} =
      case System.get_env("B94_REUSE_WORK_ID") do
        nil ->
          TianlongFixture.create_long!(development_title: "B94 验收：天龙长章")

        work_id ->
          :dev = Mix.env()
          :development = Application.fetch_env!(:novel_persistence, :database_role)
          work = Repo.get!(Work, work_id)
          "B94 验收：天龙长章" = work.title
          "ACCEPTED" = work.status
          # A completed prior acceptance is not reusable as a fresh turn.
          # Reuse the work materials; create only the new authoring session.
          {:ok, session} =
            WorkSessionService.create(work.id, %{"title" => "B94 CP2d2 原生复验"})

          %{work: work, session_id: session.id}
      end

    run_id = "b94-seed-prior-#{session_id}"
    turn_id = "b94-seed-prior-turn-#{session_id}"
    author = "结合第03章正文，核对张小葵与韩岳勋的现有角色资料，暂不修改设定。"

    {:ok, _} =
      InteractionLifecycle.call(:receive, %{
        workspace_id: work.id,
        session_id: session_id,
        run_id: run_id,
        turn_id: turn_id,
        text: author
      })

    transcript =
      AuthoringTranscript.new(
        %{
          run_id: run_id,
          workspace_id: work.id,
          work_id: work.id,
          session_id: session_id,
          parent_turn_ref: turn_id
        },
        base_text: "合成会话前态，作者保留最终裁决。",
        author_text: author,
        author_turn_ref: turn_id
      )

    read = fn acc, index, tool, query ->
      call_id = "#{run_id}-call-#{index}"

      args = %{
        "action" => "explore",
        "explore_request" => %{"tool" => tool, "query" => query}
      }

      {:ok, observation} = ExplorationService.run(work.id, tool, query, session_id)
      true = observation.outcome in [:observed, :partial]
      true = observation.refs != []

      next =
        acc
        |> AuthoringTranscript.append_assistant("", [
          RequestIR.tool_call_block("judgment_decision", args, call_id)
        ])
        |> JudgmentProtocol.observation_transcript(%{tool_call_id: call_id}, observation)

      {next, observation}
    end

    # Discover identity and continuation from actual observations, never guessed refs or offsets.
    {transcript, directory} = read.(transcript, 1, "archive_read", "chapters")
    [%{ref: chapter_ref}] = Enum.filter(directory.facts.chapters, &(&1.seq == 3))

    {transcript, first} =
      read.(
        transcript,
        2,
        "chapter_read",
        Jason.encode!(%{chapter_ref: chapter_ref, offset: 0})
      )

    offset = first.next_offset
    true = is_integer(offset) and offset > 0

    {transcript, last} =
      read.(
        transcript,
        3,
        "chapter_read",
        Jason.encode!(%{chapter_ref: chapter_ref, offset: offset})
      )

    true = first.prose_range == %{start: 1, end: offset}
    true = last.prose_range.start == offset + 1
    true = last.prose_range.end == first.prose_total_chars
    true = last.prose_total_chars == first.prose_total_chars
    true = last.source_hash == first.source_hash
    true = last.versions == first.versions
    nil = last.next_offset

    # Recent protected items: a directory, two actual character details and the short reply.
    {transcript, characters} = read.(transcript, 4, "archive_read", "characters")

    transcript =
      Enum.reduce(Enum.with_index(["张小葵", "韩岳勋"], 5), transcript, fn {name, index}, acc ->
        [%{ref: ref}] = Enum.filter(characters.facts.characters, &(&1.name == name))

        {next, detail} =
          read.(
            acc,
            index,
            "archive_read",
            Jason.encode!(%{facet: "characters", ref: ref, offset: 0})
          )

        true = detail.facts.character.name == name
        next
      end)

    transcript =
      AuthoringTranscript.append_assistant(
        transcript,
        "已核对第03章正文及张小葵、韩岳勋的角色资料，暂不修改设定。"
      )

    :ok = TestAuthoringSessionFixtures.append_segment!(transcript, status: "completed")
    {:ok, %{rows: rows}} = AuthoringSessionLog.fetch_session(session_id)
    true = Enum.count(rows, &(&1.role == "tool")) == 6

    true =
      TestAuthoringSessionFixtures.persisted_transcript(run_id).messages ==
        transcript.messages

    {work, session_id, run_id, turn_id}
  end)

IO.puts(
  "[b94-prepared-seed] work_id=#{work.id} session_id=#{session_id} " <>
    "prior_run_id=#{run_id} prior_turn_id=#{turn_id} " <>
    "fixture=tianlong-r18-cp1 evidence_kind=synthetic_canonical_product_reads"
)
