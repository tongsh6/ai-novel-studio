defmodule NovelApplication.AgentRunNativeProseFlowTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.Execution

  alias NovelApplication.{
    AgentRunService,
    AuthoringTranscript,
    DialoguePlanningService,
    TestAgenticLoopFixtures,
    TestChapterReadFixtures,
    WorkService
  }

  alias NovelCommon.RequestIR
  alias NovelPersistence.{AdoptionRepository, Repo, WorkSessionRepo, WorkspaceContext}
  alias NovelPersistence.Schemas.{Draft, Scene, Volume}
  alias NovelTest.TestProviderPrompt

  @new_body "  雨落在账册封面。\r\n\r\n顾青压住纸页，听见门外的脚步。\n"

  for kind <- [:first_draft, :continuation, :unbound] do
    @tag native_kind: kind
    test "普通作者创作由同一主 Agent 直接交付 #{kind}", %{native_kind: kind} do
      {work, chapter} = seed(kind)
      ref = chapter && "chapter:#{chapter}"
      before = if ref, do: AdoptionRepository.canon_snapshot(work, {:chapter_prose, ref})
      parent = self()
      execution = main_execution(parent, ref, kind)
      evaluator = evaluator(parent)

      run_id = start_run(work, author_words(kind), execution, evaluator)

      events =
        NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_completed, 5_000)

      assert Enum.any?(events, fn {type, _} -> type == :run_completed end)

      assert {:ok, state} = AgentRunService.state(run_id)
      assert state.run.status == :completed
      assert state.run.profile_ref == "judgment_loop_v1"
      assert state.run.budget.max_provider_calls == 10
      assert state.run.consumed_budget.provider_calls == if(ref, do: 3, else: 2)
      assert state.run.consumed_budget.tool_calls == if(ref, do: 2, else: 1)
      result = state.final_turn_result
      assert result.tool_result.tool_name == "prose_writing"
      assert result.tool_result.status == :succeeded

      assert [%{body: @new_body, provider_call_ref: "pc-native-prose"}] =
               result.tool_result.output.items

      assert [%{artifact_type: :prose_fragment, adoption_status: "TENTATIVE"} = pending] =
               result.adoption_state.pending

      assert pending.target_chapter_ref == ref
      assert result.truthfulness.artifact_adopted == false
      assert result.truthfulness.production_write_performed == false
      assert result.trace_summary.quality_review_status == "completed"
      assert_receive {:main_ir, first}

      if ref do
        assert_receive {:main_ir, next}
        assert next.system == first.system
        assert Enum.take(next.messages, length(first.messages)) == first.messages
        [page] = RequestIR.Observation.current_turn_observations(next)
        source = page.content["observation_ref"]
        assert result.trace_summary.used_context_refs == [source]
        assert result.trace_summary.used_context_refs_validation == "ok"
        assert result.trace_summary.execution_source_observation_refs == [source]
        assert result.trace_summary.used_context_refs_provider_call_ref == "pc-native-prose"
      else
        assert result.trace_summary.used_context_refs_validation == "unknown"
        refute Map.has_key?(result.trace_summary, :used_context_refs)
        refute Map.has_key?(result.trace_summary, :execution_source_observation_refs)
      end

      assert_receive {:quality_ir, quality}
      assert quality.system == first.system
      assert TestProviderPrompt.scope_content(quality)["operation"]["prose_text"] == @new_body

      assert {:ok, final} =
               AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)

      assert final.system == first.system
      assert {:ok, []} = RequestIR.pending_call_ids(final)

      assert Enum.count(
               for(m <- final.messages, b <- m.blocks, b.type == "tool_call", do: b.name),
               &(&1 == "prose_writing")
             ) == 1

      refute Enum.any?(final.messages, fn m ->
               Enum.any?(
                 m.blocks,
                 &(&1.type == "tool_call" && &1.name == "submit_tentative_artifact")
               )
             end)

      refute_received {:unexpected_writer, _}
      if ref, do: assert(AdoptionRepository.canon_snapshot(work, {:chapter_prose, ref}) == before)
    end
  end

  test "未读或过期章不能提交候选，旧 execute 不能交给 Writer" do
    {work, chapter} = seed(:continuation)
    ref = "chapter:#{chapter}"
    parent = self()
    attempts = :counters.new(1, [])

    execution = %Execution{
      result_fn: fn prompt ->
        assert Enum.any?(prompt.tools, &(&1.name == "prose_writing"))
        :counters.add(attempts, 1, 1)
        n = :counters.get(attempts, 1)

        case n do
          1 ->
            proposal(ref, :continuation, "pc-unread")

          2 ->
            read_chapter(ref)

          3 ->
            scene = Repo.get_by!(Scene, chapter_id: chapter)
            draft = Repo.get_by!(Draft, scene_id: scene.id)

            draft
            |> Ecto.Changeset.change(content: "作者另行修改了正文。", revision: draft.revision + 1)
            |> Repo.update!()

            proposal(ref, :continuation, "pc-stale")

          4 ->
            call = %{
              id: "old-execute",
              name: "judgment_decision",
              arguments: %{
                action: "execute",
                capability: "prose_writing",
                authoring_intent: "continuation",
                target_chapter_ref: ref,
                dialogue_goal: "续写"
              }
            }

            {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-old-route")}

          _ ->
            flunk("unexpected generation after rejected proposal")
        end
      end
    }

    run_id =
      start_run(work, author_words(:continuation), execution, %Execution{
        result_fn: fn _ ->
          send(parent, :unexpected_quality)
          flunk("rejected proposal cannot reach review")
        end
      })

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_failed, 5_000)
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert state.run.profile_ref == "judgment_loop_v1"
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.provider_calls == 4
    refute_received :unexpected_quality
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    rejected =
      for m <- ir.messages,
          b <- m.blocks,
          b.type == "validation_result" && b.status == "failed",
          do: b

    assert length(rejected) == 3
    assert Enum.any?(rejected, &(&1.reason_code == "direct_candidate_required"))
  end

  test "实际读页不等于模型已声明使用：缺失及仅供应的无关 ref 均拒绝" do
    {work, chapter} = seed(:continuation)
    ref = "chapter:#{chapter}"
    parent = self()
    attempts = :counters.new(1, [])

    execution = %Execution{
      result_fn: fn prompt ->
        :counters.add(attempts, 1, 1)

        case :counters.get(attempts, 1) do
          1 ->
            read_chapter(ref)

          2 ->
            proposal(ref, :continuation, "pc-missing-claim")

          3 ->
            assert :ok = RequestIR.validate_used_refs(prompt, ["work:" <> work])
            proposal(ref, :continuation, "pc-unrelated-claim", ["work:" <> work])

          _ ->
            flunk("must not accept missing or unrelated source declaration")
        end
      end
    }

    run_id =
      start_run(work, author_words(:continuation), execution, %Execution{
        result_fn: fn _ ->
          send(parent, :unexpected_quality)
          flunk("rejected source claim cannot reach review")
        end
      })

    NovelApplication.TestAgentEventRelay.collect_agent_events_until(:run_failed, 5_000)
    assert {:ok, state} = AgentRunService.state(run_id)
    assert state.run.status == :failed
    assert state.run.pending_artifact_refs == []
    assert state.run.consumed_budget.provider_calls == 3
    assert state.run.consumed_budget.tool_calls == 1
    refute_received :unexpected_quality
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.stage_state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    rejected =
      for m <- ir.messages,
          b <- m.blocks,
          b.type == "validation_result" && b.status == "failed",
          do: b

    assert length(rejected) == 2
    assert Enum.all?(rejected, &(inspect(&1.detail) =~ "source_context_claim_required"))
  end

  defp declared_read_refs(_prompt, nil), do: nil

  defp declared_read_refs(prompt, ref) do
    prompt
    |> RequestIR.usable_observations()
    |> Enum.filter(&(&1.coverage["chapter_ref"] == ref))
    |> Enum.map(& &1.content["observation_ref"])
  end

  defp seed(:continuation),
    do:
      TestChapterReadFixtures.seed_work_with_chapter("灯楼", "顾青走到灯下。",
        plan_direction: %{"plot_progress" => "顾青在灯楼发现账册"}
      )

  defp seed(kind) do
    {:ok, work} = WorkService.create(%{"title" => "正文原生交付"})

    if kind == :unbound do
      {work.id, nil}
    else
      volume = Repo.insert!(%Volume{work_id: work.id, seq: 1, title: "卷一"})

      chapter =
        TestChapterReadFixtures.insert_chapter(work.id, volume.id, "灯楼", 1, %{
          "plot_progress" => "顾青发现账册"
        })

      {work.id, chapter.id}
    end
  end

  defp main_execution(parent, ref, kind) do
    %Execution{
      result_fn: fn prompt ->
        send(parent, {:main_ir, prompt})
        tools = Enum.map(prompt.tools, & &1.name)
        assert "prose_writing" in tools
        refute "submit_tentative_artifact" in tools

        if ref && RequestIR.Observation.current_turn_observations(prompt) == [],
          do: read_chapter(ref),
          else: proposal(ref, kind, "pc-native-prose", declared_read_refs(prompt, ref))
      end
    }
  end

  defp read_chapter(ref) do
    call = %{
      id: "native-chapter-read",
      name: "judgment_decision",
      arguments: %{
        action: "explore",
        explore_request: %{
          tool: "chapter_read",
          query: Jason.encode!(%{chapter_ref: ref, offset: 0})
        }
      }
    }

    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-chapter-read")}
  end

  defp proposal(ref, kind, provider_ref), do: proposal(ref, kind, provider_ref, nil)

  defp proposal(ref, kind, provider_ref, claim) do
    args = %{
      authoring_intent: if(kind == :continuation, do: "continuation", else: "none"),
      items: [%{item_id: "new-prose", title: "灯楼", body: @new_body}]
    }

    args = if ref, do: Map.put(args, :target_chapter_ref, ref), else: args

    args =
      if is_list(claim), do: Map.put(args, :self_report, %{used_context_refs: claim}), else: args

    call = %{id: provider_ref <> "-call", name: "prose_writing", arguments: args}
    {:ok, TestAgenticLoopFixtures.judgment_response("", [call], provider_ref)}
  end

  defp evaluator(parent) do
    %Execution{
      result_fn: fn prompt ->
        send(parent, {:quality_ir, prompt})
        assert RequestIR.Tools.tool_choice(prompt) == "report_quality_findings"

        call = %{
          id: "native-quality-call",
          name: "report_quality_findings",
          arguments: %{findings: []}
        }

        {:ok, TestAgenticLoopFixtures.judgment_response("", [call], "pc-native-quality")}
      end
    }
  end

  defp author_words(:first_draft), do: "写灯楼这一章的首稿，只给待审稿。"
  defp author_words(:continuation), do: "接着灯楼这一章的现有正文写下去，先给待审稿。"
  defp author_words(:unbound), do: "写一个雨夜灯楼的短片段，不需要归入章节，先给待审稿。"

  defp start_run(work, text, execution, evaluator) do
    parent = self()
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work)

    input = %{
      text: text,
      workspace_id: work,
      work_id: work,
      session_id: session.id,
      turn_id: "native-prose-author",
      quality_provider_execution: evaluator
    }

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               input,
               WorkspaceContext.context_fetcher_with_query(),
               execution
             )

    attrs =
      spec.run_attrs
      |> put_in([:budget, :max_provider_calls], 10)
      |> NovelApplication.TestAgentEventRelay.observe(fn event ->
        send(parent, {:agent_event, event.event_type, event})
      end)

    assert {:ok, run_id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input,
               interaction_store: spec.interaction_store
             )

    NovelApplication.TestAgentRunCleanup.register_run(run_id)
    run_id
  end
end
