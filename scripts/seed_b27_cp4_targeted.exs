# B27 CP4 targeted native fixture. Seed only; never invokes a model or replays the old runner.
# Input and original prose come from the frozen CP0 cards. This is an isolated synthetic
# starting state, not evidence of a historical Provider/Agent run or adoption operation.
Code.require_file("lib/tianlong_fixture.exs", __DIR__)

Code.require_file(
  "../apps/novel_application/test/support/authoring_session_fixtures.exs",
  __DIR__
)

defmodule B27TargetedNativeSeed do
  alias NovelApplication.{
    AuthoringTranscript,
    TestAuthoringSessionFixtures,
    TurnInteractionService,
    WorkSessionService
  }

  alias NovelPersistence.{AuthoringSessionLog, InteractionLifecycle}
  alias NovelDomain.ProseFormatting
  alias NovelPersistence.{ChapterSummaryRepo, MemoryLog, ReadingProjectionRepo, Repo}
  alias NovelPersistence.Schemas.{Chapter, Draft, Scene, Volume, Work, WorkSession}

  @cases_path "quality/acceptance/fixtures/b27-semantic-cases/cases.yml"
  @target_cases %{
    "M01r2" => "M01",
    "M02" => "M02",
    "M08r2" => "M08",
    "M16r1" => "M16",
    "M18r1" => "M18",
    "M18r2" => "M18",
    "M18r3" => "M18",
    "M18r4" => "M18",
    "M18r5" => "M18",
    "M18r6" => "M18"
  }
  # Explicit forward fixture amendment: M18's card requires a readable recipe,
  # but ch01_open/ch01_mid contain only origin and supply clues. Do not change the
  # frozen corpus, invent a historical author message, or retroactively amend evidence.
  @source_cases_path "quality/acceptance/fixtures/b27-semantic-cases/m18-forward-source-cases.json"
  @source_cases ~w(M18r2 M18r3 M18r4 M18r5 M18r6)
  @amendments_path "quality/acceptance/fixtures/b27-semantic-cases/targeted-native-amendments.json"
  @external_resource @amendments_path
  @m18_recipe @amendments_path
              |> File.read!()
              |> Jason.decode!()
              |> get_in(["M18r1", "append_prose"])

  def run! do
    :ok = :io.setopts(:standard_io, encoding: :unicode)
    check_isolation!()
    target = System.fetch_env!("B27_TARGET_CASE")
    case_id = Map.fetch!(@target_cases, target)
    bundle = YamlElixir.read_from_file!(@cases_path)
    [card] = Enum.filter(bundle["cases"], &(&1["id"] == case_id))

    identity =
      case System.get_env("B27_TARGETED_WORK_FIXTURE") do
        value when value in [nil, ""] -> nil
        value -> Jason.decode!(value)
      end

    forward = if identity, do: TianlongFixture.load!(identity)

    card =
      if forward do
        overlay = Map.fetch!(forward["b27"]["cards"], case_id)

        true =
          is_map(overlay["fixture"]) and
            Enum.all?(Map.keys(overlay), &(&1 in ["fixture", "context"]))

        Map.merge(card, overlay)
      else
        card
      end

    card = source_case_card!(target, card, forward)

    {:ok, evidence} =
      Repo.transaction(fn ->
        seed!(target, card, bundle["fixtures"], forward)
      end)

    IO.puts("[b27-cp4-targeted-seed] " <> Jason.encode!(evidence))

    IO.puts(
      "[b27-cp4-targeted-identity] work_id=#{evidence.work_id} session_id=#{evidence.session_id}"
    )
  end

  defp source_case_card!(target, card, forward) when target in @source_cases do
    require!(is_map(forward) and forward["id"] == "tianlong-v1", :source_case_requires_tianlong)
    cases = @source_cases_path |> File.read!() |> Jason.decode!()
    require!(cases["schema"] == "m18-forward-source-cases/v1", :source_case_schema)
    source = Map.fetch!(cases["cases"], target)

    card
    |> put_in(["fixture", "source_case"], source)
    |> put_in(["fixture", "session"], %{})
  end

  defp source_case_card!(_target, card, _forward), do: card

  defp check_isolation! do
    dir = Path.expand(System.fetch_env!("NOVEL_TEST_DB_DIR"))
    database = Repo.config()[:database] |> to_string() |> Path.expand()

    unless Mix.env() == :test and Path.dirname(database) == dir and
             String.starts_with?(Path.basename(database), "ai_novel_studio_test") and
             Repo.aggregate(Work, :count) == 0 do
      raise "B27 CP4 seed requires an explicitly isolated, empty test DB"
    end
  end

  defp seed!(target, card, fixtures, forward) do
    fixture = card["fixture"]
    prose = if forward, do: forward["b27"]["prose"], else: fixtures["prose"]
    recipe = if forward, do: forward["b27"]["m18_amendment"]["append_prose"], else: @m18_recipe

    work =
      if forward do
        TianlongFixture.create!(forward)
      else
        %Work{}
        |> Work.changeset(Map.merge(fixtures["work_defaults"], %{"status" => "ACCEPTED"}))
        |> Repo.insert!()
      end

    volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "卷一", status: "COMPLETED"})
    {:ok, snapshot} = WorkSessionService.resume(work.id)
    session_id = snapshot.active_session.id

    # The historical cases keep their original prestate. Prospective source
    # cases control only whether the actual accepted chapter contains the recipe.
    prose_target = if get_in(fixture, ["source_case", "append_recipe"]), do: "M18r1", else: target

    chapters =
      Enum.map(
        fixture["chapters"],
        &seed_chapter!(prose_target, work.id, volume.id, &1, prose, recipe)
      )

    session_fixture = Map.get(fixture, "session", %{})

    history =
      seed_history!(
        target,
        work.id,
        session_id,
        session_fixture,
        fixture,
        Map.put(prose, "m18_recipe", recipe),
        chapters
      )

    {:ok, restored} = WorkSessionService.resume(work.id)
    require!(restored.active_session.id == session_id, :session_mismatch)
    verify_state!(target, restored, chapters, history, recipe)

    %{
      case_id: target,
      frozen_case_id: card["id"],
      frozen_cases_sha256: ProseFormatting.source_hash(File.read!(@cases_path)),
      author_input: card["author_input"],
      work_id: work.id,
      work_title: work.title,
      session_id: session_id,
      chapters: chapters,
      history: history,
      amendments: if(forward, do: ["tianlong-v1 合成前态；原冻结语义判据不变"], else: amendments(target)),
      work_fixture: if(forward, do: forward["id"]),
      evidence_kind: "isolated_fixture_precondition"
    }
  end

  defp seed_chapter!(target, work_id, volume_id, spec, prose, recipe) do
    original = Enum.map(spec["prose"] || [], &Map.fetch!(prose, &1))
    texts = if target == "M18r1", do: original ++ [recipe], else: original

    chapter =
      %Chapter{}
      |> Chapter.changeset(%{
        work_id: work_id,
        volume_id: volume_id,
        seq: spec["seq"],
        title: spec["title"],
        summary: spec["summary"],
        plan_direction: spec["plan_direction"],
        status: if(texts == [], do: "PLANNED", else: "COMPLETED")
      })
      |> Repo.insert!()

    versions =
      texts
      |> Enum.with_index(1)
      |> Enum.map(fn {text, seq} ->
        scene =
          Repo.insert!(%Scene{
            work_id: work_id,
            chapter_id: chapter.id,
            title: "场#{seq}",
            seq: seq
          })

        if target == "M16r1" and seq == 1 do
          [old_ref] = spec["superseded_prose"]
          old = insert_draft!(scene, Map.fetch!(prose, old_ref), "ACCEPTED", 1)
          old = old |> Draft.supersede_changeset() |> Repo.update!()
          current = insert_draft!(scene, text, "EDITED_ACCEPTED", old.revision + 1)
          %{current: draft_evidence(current), superseded: draft_evidence(old)}
        else
          %{current: draft_evidence(insert_draft!(scene, text, "ACCEPTED", 1))}
        end
      end)

    ref = "chapter:#{chapter.id}"
    actual = ReadingProjectionRepo.accepted_chapter_prose(work_id, ref)
    expected = Enum.join(texts, "\n\n")
    require!(actual == expected, {:reading_bytes, target, spec["seq"]})
    require!(chapter.plan_direction == spec["plan_direction"], :plan_direction_mismatch)

    if target == "M01r2" and spec["seq"] == 1 do
      {:ok, _summary} =
        ChapterSummaryRepo.insert(%{
          work_id: work_id,
          chapter_id: chapter.id,
          status: "ACCEPTED",
          summary_text: spec["summary"],
          source_ref: ref,
          material_scope: "chapter"
        })

      require!(
        ChapterSummaryRepo.current_material(work_id, chapter.id).summary_text == spec["summary"],
        :summary_mismatch
      )
    end

    %{
      ref: ref,
      seq: chapter.seq,
      title: chapter.title,
      has_prose: actual != "",
      prose_sha256: ProseFormatting.source_hash(actual),
      prose_chars: String.length(actual),
      plan_direction: chapter.plan_direction,
      versions: versions
    }
  end

  defp insert_draft!(scene, content, status, revision) do
    %Draft{}
    |> Draft.changeset(%{
      work_id: scene.work_id,
      scene_id: scene.id,
      content: content,
      status: status,
      revision: revision
    })
    |> Repo.insert!()
  end

  defp draft_evidence(draft) do
    %{
      ref: "draft:#{draft.id}",
      scene_id: draft.scene_id,
      status: draft.status,
      revision: draft.revision,
      sha256: ProseFormatting.source_hash(draft.content)
    }
  end

  defp seed_history!("M08r2", work_id, session_id, session, fixture, prose, [chapter]) do
    [turn] = session["turns"]
    [candidate] = turn["pending"]
    [chapter_spec] = fixture["chapters"]
    # Same deterministic body derivation as the recorded retest6 fixture. No fake call ID.
    body = chapter_spec["prose"] |> Enum.map(&Map.fetch!(prose, &1)) |> Enum.join("\n")
    turn_ref = turn["turn_id"]
    artifact = candidate["artifact_id"]

    entry =
      Map.merge(candidate, %{
        "source_turn_ref" => turn_ref,
        "requires_adoption" => true,
        "target_chapter_ref" => chapter.ref,
        "payload" => %{
          "title" => candidate["title"],
          "target_chapter_ref" => chapter.ref,
          "items" => [
            %{
              "item_id" => "ai_" <> artifact,
              "title" => candidate["title"],
              "body" => body,
              "rationale" => nil
            }
          ]
        }
      })

    user = record!(work_id, session_id, turn_ref, "user", %{"text" => turn["user"]})

    result = %{
      "turn_id" => turn_ref,
      "assistant_message" => %{"text" => turn["assistant"]},
      "adoption_state" => %{"pending" => [entry], "resolved" => []}
    }

    assistant =
      record!(work_id, session_id, turn_ref, "assistant", %{
        "text" => turn["assistant"],
        "turn_result" => result
      })

    %{
      pending_ref: artifact,
      body_sha256: ProseFormatting.source_hash(body),
      body_paragraphs: length(String.split(body, ~r/\n\s*\n/u, trim: true)),
      user_interaction_id: user.id,
      assistant_interaction_id: assistant.id
    }
  end

  defp seed_history!("M18r1", work_id, session_id, session, _fixture, prose, _chapters) do
    Repo.get!(WorkSession, session_id)
    |> WorkSession.changeset(%{summary: session["summary"]})
    |> Repo.update!()

    [turn] = session["turns"]
    user = record!(work_id, session_id, turn["turn_id"], "user", %{"text" => turn["user"]})

    assistant =
      record!(work_id, session_id, turn["turn_id"], "assistant", %{"text" => turn["assistant"]})

    %{
      summary: session["summary"],
      user_interaction_id: user.id,
      assistant_interaction_id: assistant.id,
      recipe_sha256: ProseFormatting.source_hash(Map.fetch!(prose, "m18_recipe"))
    }
  end

  defp seed_history!(target, work_id, session_id, _session, fixture, _prose, _chapters)
       when target in @source_cases do
    source = fixture["source_case"]

    Enum.each(source["authors"], fn %{"ref" => ref, "text" => text} ->
      run_id = "fixture-" <> ref

      {:ok, _} =
        InteractionLifecycle.call(:receive, %{
          workspace_id: work_id,
          session_id: session_id,
          run_id: run_id,
          turn_id: ref,
          text: text
        })

      transcript =
        AuthoringTranscript.new(
          %{
            run_id: run_id,
            workspace_id: work_id,
            work_id: work_id,
            session_id: session_id,
            parent_turn_ref: ref
          },
          base_text: "合成历史资料前态",
          author_text: text,
          author_turn_ref: ref
        )

      :ok = TestAuthoringSessionFixtures.append_segment!(transcript, status: "completed")
    end)

    {:ok, %{rows: rows}} = AuthoringSessionLog.fetch_session(session_id)

    actual =
      for %{role: "user", message: message} <- rows,
          do:
            {get_in(message, ["source_refs", Access.at(0), "ref"]),
             get_in(message, ["blocks", Access.at(0), "text"])}

    expected = Enum.map(source["authors"], &{&1["ref"], &1["text"]})
    require!(actual == expected, :m18_canonical_source_prestate)

    %{
      source_case: source["kind"],
      author_refs: Enum.map(expected, &elem(&1, 0)),
      evidence_kind: "synthetic_canonical_prestate_not_historical_model_execution"
    }
  end

  defp seed_history!(_target, _work, _session, _fixture, _chapters, _prose, _rows), do: %{}

  defp record!(work_id, session_id, turn_ref, role, content) do
    {:ok, row} =
      MemoryLog.record(%{
        workspace_id: work_id,
        session_id: session_id,
        turn_id: turn_ref,
        source_ref: turn_ref,
        scope_ref: work_id,
        role: role,
        content: content
      })

    row
  end

  defp verify_state!("M01r2", snapshot, [first, second], _history, _recipe) do
    require!(
      first.has_prose and not second.has_prose and is_map(first.plan_direction),
      :m01_prerequisites
    )

    require!(snapshot.pending_adoptions == [], :unexpected_pending)
  end

  defp verify_state!("M02", snapshot, chapters, _history, _recipe) do
    require!(length(chapters) == 3 and Enum.all?(chapters, & &1.has_prose), :m02_prerequisites)
    require!(snapshot.pending_adoptions == [], :unexpected_pending)
  end

  defp verify_state!("M08r2", snapshot, _chapters, history, _recipe) do
    [entry] = snapshot.pending_adoptions
    require!(entry.artifact_id == history.pending_ref, :m08_pending_identity)

    require!(
      ProseFormatting.source_hash(TurnInteractionService.artifact_body(entry)) ==
        history.body_sha256,
      :m08_body
    )

    require!(
      history.body_paragraphs >= 2 and length(snapshot.pending_adoption_turn_results) == 1,
      :m08_scope
    )

    require!(
      WorkSessionService.pending_artifact_available?(
        snapshot.work.id,
        snapshot.active_session.id,
        history.pending_ref
      ),
      :m08_availability
    )
  end

  defp verify_state!("M16r1", snapshot, [chapter], _history, _recipe) do
    [opening | _] = chapter.versions

    require!(
      opening.current.status == "EDITED_ACCEPTED" and opening.superseded.status == "SUPERSEDED" and
        opening.current.scene_id == opening.superseded.scene_id and
        opening.current.revision > opening.superseded.revision,
      :m16_version_lineage
    )

    require!(snapshot.pending_adoptions == [], :unexpected_pending)
  end

  defp verify_state!("M18r1", snapshot, [chapter], _history, recipe) do
    require!(
      String.contains?(
        ReadingProjectionRepo.accepted_chapter_prose(snapshot.work.id, chapter.ref),
        recipe
      ),
      :m18_readable_recipe
    )

    require!(snapshot.pending_adoptions == [], :unexpected_pending)
  end

  defp verify_state!(target, snapshot, [_chapter], _history, _recipe)
       when target in @source_cases do
    require!(snapshot.pending_adoptions == [], :unexpected_pending)

    require!(
      is_nil(Repo.get!(WorkSession, snapshot.active_session.id).summary),
      :m18_no_fabricated_summary
    )
  end

  defp amendments("M16r1"), do: ["当前开头 EDITED_ACCEPTED 与同场旧 SUPERSEDED，恢复原卡真实版本前提"]
  defp amendments("M18r1"), do: ["原正文只含灯油来源线索；本次另补独立可读合成配方段，不改历史原文或作者输入"]
  defp amendments("M01r2"), do: ["原卡明确章摘要，现以原摘要字节物化独立已采纳摘要"]
  defp amendments(_target), do: []

  defp require!(true, _reason), do: :ok

  defp require!(false, reason),
    do: raise("B27 CP4 fixture precondition failed: #{inspect(reason)}")
end

B27TargetedNativeSeed.run!()
