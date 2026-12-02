defmodule NovelApplication.AgentRunFlows.ChapterMissionStep do
  @moduledoc """
  Shared chapter-mission material selection and run result/transaction ownership.
  A mission is design-state, not adoption or prose generation. Model exchanges
  remain owned by ChapterMissionService or the main JudgmentProtocol; this module
  never starts a provider call or a run.
  """

  alias NovelApplication.ChapterMissionQualification
  alias NovelApplication.ContextAssembler

  alias NovelDomain.{
    AgentObservation,
    AgentStep,
    ChapterMission,
    ChapterMissionInputs,
    DialogueContext
  }

  require NovelTelemetry.LogEmit, as: LogEmit

  @doc "Read only the exact author-selected chapter and qualify the current mission against fresh materials."
  def prepare_draft(run, spec, staged, request, turn_id) do
    case NovelDomain.AgentRun.author_draft_chapter_ref(run) do
      nil ->
        {:ok, nil}

      ref ->
        context =
          spec
          |> ContextAssembler.current_for_run(run, turn_id)
          |> ChapterMissionQualification.require_current_context!()

        case pick_mission_chapter(List.wrap(context.structured_chapters), %{
               status: :bound,
               ref: ref
             }) do
          nil -> {:error, :invalid_author_draft_target}
          chapter -> prepare_draft_mission(run, spec, context, chapter, staged, request)
        end
    end
  rescue
    _ -> {:error, :mission_material_unavailable}
  end

  defp prepare_draft_mission(run, spec, context, chapter, staged, request) do
    author = author_mission(chapter)

    inputs =
      if is_nil(author) do
        sources =
          mission_sources(run.work_id, spec)
          |> ChapterMissionQualification.require_current_sources!()

        mission_inputs(run, spec, context, chapter, sources)
      end

    read = fn -> {author, fn -> inputs end} end

    with {:ok, qualified} <- NovelApplication.AuthoringOperation.qualify_observations(request) do
      mission =
        case ChapterMissionQualification.current_for_execution(
               author || staged,
               read,
               qualified,
               "chapter_mission"
             ) do
          {:ok, current} -> current
          {:error, _} -> nil
        end

      {:ok,
       %{
         chapter: chapter,
         inputs: inputs,
         mission: mission,
         usable_observations: ChapterMissionQualification.observation_fingerprints(qualified)
       }}
    end
  end

  @doc "Prepare work-level planning only after the main Agent selected that operation."
  def prepare_planning(run, spec, staged, request, turn_id) do
    with {:ok, volume_scope} <- current_volume_scope(run, spec),
         {:ok, qualified} <- NovelApplication.AuthoringOperation.qualify_observations(request) do
      author = author_planning_mission(spec, run, &ChapterMissionQualification.read_current/3)

      context =
        spec
        |> ContextAssembler.current_for_run(run, turn_id)
        |> ChapterMissionQualification.require_current_context!()

      inputs = current_planning_inputs(run, spec, context, author)

      work_skeleton =
        NovelDomain.WorkSkeleton.render(
          context_work_snapshot(context),
          written_chapter_count(context),
          volume_scope
        )

      read = fn -> {author, fn -> inputs end} end

      mission =
        case ChapterMissionQualification.current_for_execution(
               author || staged,
               read,
               qualified,
               "planning_mission"
             ) do
          {:ok, current} -> current
          {:error, _} -> nil
        end

      {:ok,
       %{
         kind: :planning,
         inputs: inputs,
         mission: mission,
         usable_observations: ChapterMissionQualification.observation_fingerprints(qualified),
         volume_scope: volume_scope,
         work_skeleton: work_skeleton
       }}
    end
  rescue
    _ -> {:error, :mission_material_unavailable}
  end

  defp current_planning_inputs(_run, _spec, _context, %ChapterMission{}), do: nil

  defp current_planning_inputs(run, spec, context, nil) do
    sources =
      mission_sources(run.work_id || run.workspace_id, spec, "plot_outline")
      |> ChapterMissionQualification.require_current_sources!()

    planning_inputs(run, spec, context, sources)
  end

  defp current_volume_scope(%{goal: %{version: 1}} = run, spec) do
    case map_get(spec, :volume_scope) do
      nil ->
        {:ok, nil}

      requested ->
        with %{} = normalized <- NovelDomain.VolumeScope.normalize(requested),
             {:ok, ^normalized} <-
               run.work_id
               |> NovelApplication.ReadingProjectionService.toc()
               |> NovelDomain.VolumeScope.from_toc() do
          {:ok, normalized}
        else
          _ -> {:error, :planning_volume_scope_stale}
        end
    end
  end

  defp current_volume_scope(_run, _spec), do: {:ok, nil}

  def native_planning_current?(run, spec, staged, volume_scope, request, turn_id) do
    case prepare_planning(run, spec, staged, request, turn_id) do
      {:ok, %{mission: %ChapterMission{} = current, volume_scope: ^volume_scope} = fresh} ->
        sent = NovelApplication.AuthoringTranscript.current_scope(request)

        sent_skeleton =
          sent |> map_get(:content) |> map_get(:operation) |> map_get(:work_skeleton)

        fresh.work_skeleton == sent_skeleton and
          ChapterMission.to_map(current) == ChapterMission.to_map(ChapterMission.from_map(staged))

      _ ->
        false
    end
  end

  def scope_fields(%{kind: :planning, mission: %ChapterMission{} = mission} = draft) do
    %{
      planning_mission: ChapterMission.execution_material(mission),
      volume_scope: draft.volume_scope,
      work_skeleton: draft.work_skeleton
    }
  end

  def scope_fields(%{kind: :planning, inputs: %ChapterMissionInputs{} = inputs} = draft) do
    %{
      mission_inputs: ChapterMissionQualification.inputs_payload(inputs),
      volume_scope: draft.volume_scope,
      work_skeleton: draft.work_skeleton
    }
  end

  def scope_fields(nil), do: %{}

  def scope_fields(%{mission: %ChapterMission{} = mission}),
    do: %{chapter_mission: ChapterMission.execution_material(mission)}

  def scope_fields(%{inputs: %ChapterMissionInputs{} = inputs}),
    do: %{mission_inputs: ChapterMissionQualification.inputs_payload(inputs)}

  def scope_refs(nil), do: []

  def scope_refs(%{mission: %ChapterMission{} = mission}),
    do: List.wrap(ChapterMission.ref(mission))

  def scope_refs(%{inputs: %ChapterMissionInputs{} = inputs}),
    do: inputs |> ChapterMissionInputs.refs() |> Enum.sort()

  @doc "Use the current native request's real mission only when its material/author version is still current."
  def native_mission_current?(run, spec, staged, request, turn_id) do
    case prepare_draft(run, spec, staged, request, turn_id) do
      {:ok, %{mission: %ChapterMission{} = current}} ->
        ChapterMission.to_map(current) == ChapterMission.to_map(ChapterMission.from_map(staged))

      _ ->
        false
    end
  end

  def author_mission(%{plan_direction: %{} = plan_direction}) do
    mission = plan_direction |> map_get(:chapter_mission) |> ChapterMission.from_map()
    if ChapterMission.author_version?(mission), do: mission
  end

  def author_mission(_chapter), do: nil

  @doc "Read the current work-level author-approved planning mission."
  def author_planning_mission(spec, run, read \\ &safe_read/3) do
    reader =
      reader_dep(
        spec,
        :planning_mission_reader,
        &NovelApplication.persistence_planning_mission_reader/0
      )

    mission = read.(reader, run.work_id || run.workspace_id, nil) |> ChapterMission.from_map()
    if ChapterMission.author_version?(mission), do: mission
  end

  @doc "Stage the planning mission for the existing run result transaction, never write in a step worker."
  def tentative_planning_mission_write(spec, run, %ChapterMission{} = mission) do
    writer =
      reader_dep(
        spec,
        :planning_mission_writer,
        &NovelApplication.persistence_planning_mission_writer/0
      )

    %{
      work_id: run.work_id || run.workspace_id,
      mission: ChapterMission.persisted_map(mission),
      writer: writer,
      kind: :planning
    }
  end

  def tentative_mission_write(spec, run, %{id: chapter_id}, %ChapterMission{} = mission)
      when is_binary(chapter_id) and chapter_id != "" do
    if NovelDomain.AgentRun.author_draft_chapter_ref(run) == "chapter:#{chapter_id}" do
      writer =
        reader_dep(
          spec,
          :chapter_mission_writer,
          &NovelApplication.persistence_chapter_mission_writer/0
        )

      if is_function(writer, 3) do
        %{
          chapter_id: chapter_id,
          mission: ChapterMission.persisted_map(mission),
          writer: writer,
          kind: :prose
        }
      end
    end
  end

  def tentative_mission_write(_spec, _run, _chapter, _mission), do: nil

  @doc false
  def commit_mission_write(_run, nil), do: {:ok, nil}

  def commit_mission_write(run, %{
        kind: :planning,
        work_id: work_id,
        mission: mission,
        writer: writer
      })
      when is_function(writer, 2) do
    if (run.work_id || run.workspace_id) == work_id do
      case writer.(work_id, mission) do
        {:ok, outcome, _mission} -> {:ok, outcome}
        {:error, reason} -> {:error, reason}
        _ -> {:error, :invalid_mission_write_result}
      end
    else
      {:error, :planning_mission_work_mismatch}
    end
  end

  def commit_mission_write(run, %{chapter_id: id, mission: mission, writer: writer}) do
    if NovelDomain.AgentRun.author_draft_chapter_ref(run) == "chapter:#{id}" do
      case writer.(run.work_id, id, mission) do
        {:ok, outcome, _mission} -> {:ok, outcome}
        {:error, reason} -> {:error, reason}
        _ -> {:error, :invalid_mission_write_result}
      end
    else
      {:error, :author_draft_target_mismatch}
    end
  end

  def commit_mission_write(_run, _write), do: {:error, :invalid_mission_write}

  @doc false
  def log_committed_mission(nil, nil), do: :ok

  def log_committed_mission(%{log_attrs: attrs, kind: kind}, outcome) do
    LogEmit.emit(
      if(kind == :planning, do: :planning_mission, else: :chapter_mission),
      :derived,
      :done,
      Map.put(attrs, :persisted, to_string(outcome))
    )
  end

  def mission_author_success(run, sequence, turn_id, chapter, mission) do
    mission_ref = ChapterMission.ref(mission) || "mission:#{turn_id}"

    LogEmit.emit(:chapter_mission, :derived, :done, %{
      turn_id: turn_id,
      run_id: run.run_id,
      mission_ref: mission_ref,
      source: "author",
      mission_status: mission.status,
      chapter_seq: Map.get(chapter, :seq),
      must_advance_count: length(mission.must_advance),
      must_avoid_count: length(mission.must_avoid),
      dropped_unbound_count: 0,
      basis_refs: [],
      input_ref_count: 0,
      provider_call_count: 0,
      narrative_bound: false,
      persisted: "author_version"
    })

    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: mission_observation_id(run, sequence),
        run_ref: run.run_id,
        step_ref: current_step_ref(run, sequence),
        observation_type: :custom,
        source_ref: mission_ref,
        summary: "本章使命采用作者已定版（#{mission.status}），未调用模型推导。",
        structured_payload: %{
          stage: :mission_author_version,
          mission_ref: mission_ref,
          mission_status: mission.status
        },
        evidence_refs: [mission_ref],
        confidence: 1.0
      })

    {:ok,
     %{
       step: mission_step(run, sequence, "写前推理：采用作者已定使命"),
       observations: [observation],
       stage_state: %{chapter_mission: ChapterMission.to_map(mission)},
       provider_call_count: 0,
       progress_signature: "#{run.run_id}:chapter_mission:#{turn_id}"
     }}
  end

  def mission_inputs(run, spec, context, chapter, sources \\ nil) do
    build_inputs(run, spec, context, %{chapter: chapter}, sources, "prose_writing")
  end

  def planning_inputs(run, spec, context, sources \\ nil) do
    planned =
      Enum.reject(
        List.wrap(context && context.structured_chapters),
        &(Map.get(&1, :has_prose) == true)
      )

    build_inputs(
      run,
      spec,
      context,
      %{mode: :planning, planned_chapters: planned},
      sources,
      "plot_outline"
    )
  end

  defp build_inputs(run, spec, context, attrs, sources, capability) do
    work_id = run.work_id || run.workspace_id

    read_progress =
      if is_nil(sources), do: &safe_read/3, else: &ChapterMissionQualification.read_current/3

    sources = sources || mission_sources(work_id, spec, capability)

    attrs
    |> Map.merge(%{
      entries: ContextAssembler.list_source_rows(sources[:progress_state]),
      written_progress:
        read_progress.(
          reader_dep(
            spec,
            :written_progress_reader,
            &NovelApplication.persistence_written_progress_reader/0
          ),
          work_id,
          nil
        ),
      work_snapshot: context_work_snapshot(context),
      written_chapters: written_chapter_count(context),
      roster: ContextAssembler.list_source_rows(sources[:character_roster]),
      source_coverage: ContextAssembler.list_source_coverage(sources)
    })
    |> ChapterMissionInputs.build()
  end

  defp mission_sources(work_id, spec, capability \\ "prose_writing") do
    ContextAssembler.creative_list_sources(work_id, capability, %{
      character_reader:
        reader_dep(spec, :character_reader, &NovelApplication.persistence_character_reader/0),
      ledger_reader:
        reader_dep(spec, :ledger_reader, &NovelApplication.persistence_ledger_reader/0)
    })
  end

  def pick_mission_chapter(chapters, %{status: :bound, ref: ref}) do
    matches = Enum.filter(chapters, &(mission_chapter_ref(&1) == ref))

    case matches do
      [chapter] -> chapter
      _ -> nil
    end
  end

  def pick_mission_chapter(_chapters, _identity), do: nil

  defp mission_chapter_ref(%{id: id}) when is_binary(id) and id != "", do: "chapter:#{id}"
  defp mission_chapter_ref(_chapter), do: nil

  defp context_work_snapshot(%DialogueContext{current_work_snapshot: %{} = snapshot}),
    do: snapshot

  defp context_work_snapshot(_context), do: %{}

  defp written_chapter_count(%DialogueContext{structured_chapters: chapters})
       when is_list(chapters),
       do: Enum.count(chapters, &(Map.get(&1, :has_prose) == true))

  defp written_chapter_count(_context), do: 0

  defp safe_read(reader, work_id, default) when is_function(reader, 1) and is_binary(work_id) do
    case reader.(work_id) do
      nil -> default
      value -> value
    end
  rescue
    _error -> default
  end

  defp safe_read(_reader, _work_id, default), do: default

  def mission_success(run, sequence, turn_id, inputs, mission, meta, snapshot, write) do
    mission_ref = ChapterMission.ref(mission) || "mission:#{turn_id}"
    counts = mission_counts(mission, inputs)
    key = mission_key(inputs.mode)

    attrs =
      Map.merge(counts, %{
        turn_id: turn_id,
        run_id: run.run_id,
        mission_ref: mission_ref,
        source: "model",
        provider_call_ref: meta.provider_call_ref,
        provider_call_count: meta.provider_call_count,
        narrative_bound: true
      })

    write =
      if write do
        Map.put(write, :log_attrs, attrs)
      else
        LogEmit.emit(key, :derived, :done, Map.put(attrs, :persisted, "run_local"))
        nil
      end

    emit_stage(
      snapshot,
      :mission_derived,
      meta.narrative,
      ["mission_derived"],
      [mission_ref],
      Map.merge(counts, %{
        stage: :mission_derived,
        mission_ref: mission_ref,
        author_narrative: meta.narrative,
        author_narrative_source: meta.narrative_source
      })
    )

    {:ok,
     %{
       step: mission_step(run, sequence, mission_goal(key, :success), key),
       observations: [mission_observation(run, sequence, turn_id, mission_ref, counts, key)],
       stage_state: %{key => ChapterMission.to_map(mission)},
       mission_write: write,
       provider_call_count: meta.provider_call_count,
       progress_signature: "#{run.run_id}:#{key}:#{turn_id}"
     }}
  end

  def mission_failure(run, sequence, turn_id, inputs, reason, meta) do
    reason_text = reason |> inspect() |> String.slice(0, 200)
    key = mission_key(inputs.mode)

    LogEmit.emit(key, :derived, :error, %{
      turn_id: turn_id,
      run_id: run.run_id,
      reason: reason_text,
      input_ref_count: MapSet.size(ChapterMissionInputs.refs(inputs)),
      provider_call_count: Map.get(meta, :provider_call_count, 0)
    })

    degraded = ChapterMission.degraded(reason_text)

    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: mission_observation_id(run, sequence, key),
        run_ref: run.run_id,
        step_ref: current_step_ref(run, sequence),
        observation_type: :custom,
        source_ref: "mission:#{turn_id}",
        summary: mission_goal(key, :degraded),
        structured_payload: %{stage: :mission_degraded, reason: reason_text},
        evidence_refs: ["mission:#{turn_id}"],
        confidence: 1.0
      })

    {:ok,
     %{
       step: mission_step(run, sequence, mission_goal(key, :failure), key),
       observations: [observation],
       stage_state: %{key => ChapterMission.to_map(degraded)},
       provider_call_count: Map.get(meta, :provider_call_count, 0),
       progress_signature: "#{run.run_id}:#{key}:#{turn_id}"
     }}
  end

  defp mission_counts(mission, inputs) do
    %{
      must_advance_count: length(mission.must_advance),
      must_avoid_count: length(mission.must_avoid),
      dropped_unbound_count: length(mission.dropped),
      basis_refs: ChapterMission.basis_refs(mission),
      input_ref_count: MapSet.size(ChapterMissionInputs.refs(inputs))
    }
  end

  defp mission_observation(run, sequence, turn_id, mission_ref, counts, key) do
    {:ok, observation} =
      AgentObservation.new(%{
        observation_id: mission_observation_id(run, sequence, key),
        run_ref: run.run_id,
        step_ref: current_step_ref(run, sequence),
        observation_type: :custom,
        source_ref: mission_ref,
        summary:
          "#{mission_goal(key, :summary)} #{counts.must_advance_count} 条、不得 #{counts.must_avoid_count} 条，" <>
            "依据 #{length(counts.basis_refs)} 条，越界丢弃 #{counts.dropped_unbound_count} 条。",
        structured_payload: Map.put(counts, :stage, :mission_derived),
        evidence_refs: [mission_ref, "mission:#{turn_id}"],
        confidence: 1.0
      })

    observation
  end

  defp mission_step(run, sequence, goal, key \\ :chapter_mission) do
    {:ok, step} =
      AgentStep.new(%{
        step_id: current_step_ref(run, sequence),
        run_ref: run.run_id,
        sequence: sequence,
        status: :completed,
        goal: goal,
        observation_refs: [mission_observation_id(run, sequence, key)],
        state_snapshot_ref: state_snapshot_ref(run, sequence, key),
        idempotency_key: "#{run.run_id}:#{sequence}:#{key}:goal_v#{run.goal.version}"
      })

    step
  end

  defp mission_observation_id(run, sequence, key \\ :chapter_mission),
    do: "obs_#{run.run_id}_#{sequence}_#{key}"

  defp mission_key(:planning), do: :planning_mission
  defp mission_key(:prose), do: :chapter_mission

  defp mission_goal(:chapter_mission, :success), do: "写前推理：推导本章使命"
  defp mission_goal(:chapter_mission, :failure), do: "写前推理：未完成，降级继续"
  defp mission_goal(:chapter_mission, :degraded), do: "写前推理未完成，正文按既有执行简报继续。"
  defp mission_goal(:chapter_mission, :summary), do: "已完成写前推理：必须推进"
  defp mission_goal(:planning_mission, :success), do: "规划前推理：推导本轮规划使命"
  defp mission_goal(:planning_mission, :failure), do: "规划前推理：未完成，降级继续"
  defp mission_goal(:planning_mission, :degraded), do: "规划前推理未完成，按既有账面摘要继续规划。"
  defp mission_goal(:planning_mission, :summary), do: "已完成规划前推理：必须安排"

  defp state_snapshot_ref(run, sequence, tool_name) do
    [
      "agent_snapshot",
      run.work_id,
      run.session_id,
      run.run_id,
      "step",
      sequence,
      tool_name,
      "goal_v#{run.goal.version}"
    ]
    |> Enum.map_join(":", &to_string/1)
  end

  defp emit_stage(%{stage_sink: stage_sink}, event_type, summary, reason_codes, refs, payload)
       when is_function(stage_sink, 1) do
    stage_sink.(%{
      event_type: event_type,
      summary: summary,
      reason_codes: reason_codes,
      refs: refs,
      payload: payload
    })

    :ok
  end

  defp emit_stage(_snapshot, _event_type, _summary, _reason_codes, _refs, _payload), do: :ok

  defp current_step_ref(run, sequence),
    do: run.current_step_ref || "step_#{run.run_id}_#{sequence}"

  defp reader_dep(spec, key, fallback), do: Map.get(spec, key) || fallback.()

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil
end
