defmodule NovelApplication.TurnExecutionService do
  @moduledoc """
  Application service for the tool execution portion of a v3 turn.

  The AgentRun execution flow delegates approved tool execution here. The service constructs
  ToolRequest, invokes the agent toolbox, assembles tentative artifacts, records
  trace, and builds the final TurnResult.
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.AuthorizedToolExecutor
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AgentRunFlows.ChapterMissionStep
  alias NovelApplication.ArtifactAssembler
  alias NovelApplication.AuthoringOperation
  alias NovelApplication.AuthoringTaskBuilder
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.AuxTaskBuilder
  alias NovelApplication.CapabilityRegistry
  alias NovelApplication.CarryRegistry
  alias NovelApplication.ChapterDisplay
  alias NovelApplication.ChapterMissionQualification
  alias NovelApplication.ChapterMissionService
  alias NovelApplication.CharacterRosterNarration
  alias NovelApplication.ContextAssembler
  alias NovelApplication.CreativeDecisionPacketBuilder
  alias NovelApplication.Planner
  alias NovelApplication.PlotOutlineChapterRef
  alias NovelApplication.ProseExecutionBriefBuilder
  alias NovelApplication.ProseQualityDelivery
  alias NovelApplication.ProseQualityService
  alias NovelApplication.TraceWriter
  alias NovelApplication.TurnResultBuilder
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.Contracts.ToolOutputContract
  alias NovelCommon.Contracts.ToolRequest
  alias NovelCommon.Contracts.ToolResult
  alias NovelCommon.RequestIR
  alias NovelDomain.ChapterMission
  alias NovelDomain.ChapterPlanDirection
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan
  alias NovelDomain.MissingPolicyResult
  alias NovelDomain.OmissionNote
  alias NovelDomain.ProseExecutionBrief
  alias NovelDomain.ReaderEffectBrief
  alias NovelDomain.WritingCoordinate
  alias NovelFoundation.Enums.ArcLedgerStatus

  @creative_tools ~w(world_building character_design character_evolution plot_outline prose_writing)
  @arc_on_track ArcLedgerStatus.on_track()
  @arc_stalled ArcLedgerStatus.stalled()
  @arc_drifted ArcLedgerStatus.drifted()
  @arc_resumed ArcLedgerStatus.resumed()
  @arc_completed ArcLedgerStatus.completed()
  @arc_retired ArcLedgerStatus.retired()

  @type execution_input :: %{
          required(:frame) => DialogueFrame.t(),
          required(:plan) => MicroPlan.t(),
          optional(:candidates) => list(),
          optional(:context) => term(),
          optional(:author_input) => map(),
          optional(:creative_brief) => String.t(),
          optional(:provider_execution) => Execution.dependency(),
          optional(:quality_provider_execution) => Execution.dependency(),
          optional(:chapter_prose_reader) => function(),
          optional(:chapter_index_reader) => function() | nil,
          optional(:chapter_summary_reader) => map() | nil,
          optional(:character_reader) => function() | nil,
          optional(:assumption_reader) => function() | nil,
          optional(:ledger_reader) => function() | nil,
          optional(:memory_reader) => function() | nil,
          optional(:source_turn_ref) => String.t(),
          optional(:idempotency_suffix) => String.t(),
          # flows 侧写前/规划前推理与开新卷 range 随 turn 传入（实现读取，缺席即诚实降级）。
          optional(:chapter_mission) => map() | nil,
          optional(:planning_mission) => map() | nil,
          optional(:volume_scope) => map() | nil,
          optional(:agent_run) => map(),
          optional(:tool_admission) => function() | nil,
          optional(:request_ir) => map() | nil
        }

  @spec execute(execution_input()) ::
          {map(), NovelDomain.DecisionTrace.t(), AuthoringTranscript.t() | nil}
  def execute(%{frame: frame, plan: plan} = input) do
    gate_context =
      case input[:agent_run] do
        nil -> %{}
        run -> NovelApplication.ExecutionOrchestrator.gate_context_for_run(run)
      end

    case execute(frame, plan, fn -> input end, gate_context: gate_context) do
      {:result, _context, result} ->
        result

      {:blocked, decision, behavior} ->
        {trace, summary} =
          TraceWriter.record_with_decision(
            frame,
            plan,
            decision,
            %{turn_id: frame.turn_id},
            input[:context]
          )

        {TurnResultBuilder.build(frame, summary, [], decision, nil, nil, behavior), trace,
         canonical_transcript(input)}
    end
  end

  @doc "Prepare and execute through one Orchestrator decision; no pre-approved input can bypass it."
  def execute(%DialogueFrame{} = frame, %MicroPlan{} = plan, build_input, opts)
      when is_function(build_input, 0) do
    prepare = fn ->
      build_input.()
      |> Map.merge(%{frame: frame, plan: plan})
      |> prepare_execution()
    end

    gate_context =
      opts
      |> Keyword.get(:gate_context, %{})
      |> Map.put(:prepare_execution, prepare)

    {decision, behavior, facts} =
      NovelApplication.ExecutionOrchestrator.decide_with_context(
        frame,
        plan,
        Keyword.put(opts, :gate_context, gate_context)
      )

    notify(opts, :on_decision, decision)

    case {decision.decision_type, decision.first_blocking_gate, facts[:prepared_execution]} do
      {:allow_tool, _, %{input: input} = prepared} ->
        admitted = after_tool_admission(prepared, opts[:on_admitted], decision)
        {:result, input[:context], execute_prepared(admitted, decision)}

      {_, "missing_policy", %{input: input, coordinate: coordinate, missing: missing}} ->
        {:result, input[:context],
         blocked_result(frame, plan, decision, input, coordinate, missing)}

      _ ->
        {:blocked, decision, behavior}
    end
  end

  defp notify(opts, key, decision) do
    if callback = Keyword.get(opts, key), do: callback.(decision)
  end

  defp after_tool_admission(prepared, nil, _decision), do: prepared

  defp after_tool_admission(%{input: input} = prepared, notify, decision) do
    admit = fn actions ->
      with :ok <- NovelApplication.AgentRunBudget.admit_tools(input, actions) do
        notify.(decision)
        :ok
      end
    end

    %{prepared | input: Map.put(input, :tool_admission, admit)}
  end

  @doc "Bind native prose to the actual sent material and current chapter, without generating or granting a write."
  def bind_native_prose(args, run, author, %RequestIR{} = request) do
    action = NovelDomain.AgentNextStepDecision.execution_parameters(args)
    selected = NovelDomain.AgentRun.author_draft_chapter_ref(run)
    ref = action[:target_chapter_ref] || selected
    intent = action[:authoring_intent]

    with :ok <- validate_native_draft_target(run, ref),
         {:ok, baseline} <- native_prose_baseline(run.work_id, ref, intent, request),
         {:ok, task} <-
           AuthoringTaskBuilder.for_prose_writing(%{
             action: Map.put(action, :target_chapter_ref, ref),
             workspace_id: run.work_id,
             resolved_chapter_ref: ref,
             prior_prose: baseline && baseline.base_text,
             author_words: author.text,
             author_goal: run.goal.text,
             goal_source_ref: Map.get(run.goal, :source_ref),
             source_refs: [author.turn_id],
             native_request: request,
             native_baseline: baseline
           }) do
      {:ok, task, baseline && baseline.source_observation_refs}
    end
  end

  defp validate_native_draft_target(run, ref) do
    case NovelDomain.AgentRun.author_draft_chapter_ref(run) do
      nil -> :ok
      ^ref -> :ok
      _ -> {:error, :author_draft_target_mismatch}
    end
  end

  defp native_prose_baseline(work_id, nil, intent, request)
       when intent in [:none, "none"] do
    if request.run[:work_id] == work_id and
         RequestIR.validate_used_refs(request, ["work:" <> work_id]) == :ok,
       do: {:ok, nil},
       else: {:error, :native_prose_baseline_unavailable}
  end

  defp native_prose_baseline(work_id, ref, intent, request) do
    with true <- valid_chapter_ref?(ref) and request.run[:work_id] == work_id,
         :ok <- RequestIR.validate_used_refs(request, [ref]),
         {:ok, qualified} <- AuthoringOperation.qualify_observations(request),
         {:ok, %{work_id: ^work_id, chapter_ref: ^ref, text: text, spans: spans}} <-
           NovelPersistence.ReadingProjectionRepo.accepted_chapter_material(work_id, ref),
         true <- valid_prose_spans?(text, spans),
         true <- native_prose_intent_matches?(intent, text),
         versions =
           for({_, _, {draft_ref, version}} <- spans, do: %{ref: draft_ref, version: version}),
         true <- length(versions) == length(spans),
         facts = %{target_chapter_ref: ref, base_text: text, expected_base_versions: versions},
         {:ok, refs} <-
           NovelApplication.ChapterReadEvidence.creation_baseline_refs(qualified, facts) do
      {:ok, Map.put(facts, :source_observation_refs, refs)}
    else
      _ -> {:error, :native_prose_baseline_unavailable}
    end
  end

  defp native_prose_intent_matches?(intent, ""),
    do: intent in [:none, "none"]

  defp native_prose_intent_matches?(intent, _text),
    do: intent in [:continuation, "continuation"]

  defp native_prose_current?(
         %{
           native_candidate: %{task: task, actual_request: request, source_observation_refs: refs}
         },
         action,
         work_id
       ) do
    case native_prose_baseline(
           work_id,
           action[:target_chapter_ref],
           action[:authoring_intent],
           request
         ) do
      {:ok, nil} ->
        is_nil(refs) and task.kind == :first_draft and task.scope.refs == ["work:" <> work_id] and
          is_nil(task.scope[:target_chapter_ref])

      {:ok,
       %{
         target_chapter_ref: ref,
         base_text: body,
         expected_base_versions: versions,
         source_observation_refs: ^refs
       }} ->
        task.scope[:target_chapter_ref] == ref and
          task.scope[:base_hash] == NovelDomain.ProseFormatting.source_hash(body) and
          List.wrap(task.scope[:expected_base_versions]) == versions

      _ ->
        false
    end
  end

  defp prepare_execution(%{frame: frame, plan: plan} = input) do
    input = bind_author_input(input, frame)
    action = hd(plan.proposed_actions)

    # 只按已确定的结构化目标从当前作品索引绑定真实身份。
    index_reader =
      input[:chapter_index_reader] || NovelApplication.persistence_chapter_index_reader()

    identity =
      if prose_writing_action?(action) do
        resolve_target_chapter_identity(action, input[:context], index_reader, frame.workspace_id)
      else
        %{title: "", ref: nil, status: :unbound}
      end

    coordinate = build_coordinate(frame, action, input, identity)

    missing =
      case identity.status do
        status when status in [:bound, :unbound] ->
          MissingPolicyResult.evaluate(coordinate)

        reason ->
          MissingPolicyResult.target_chapter_missing(
            reason,
            action[:target_chapter_ref] || action[:requested_chapter_raw] ||
              action[:target_chapter]
          )
      end

    {input, missing} = qualify_execution_materials(input, frame, action, identity, missing)

    emit_coordinate(frame, coordinate, missing)

    %{input: input, action: action, identity: identity, coordinate: coordinate, missing: missing}
  end

  # The native candidate already carries the actual model request. Requalify that
  # request; do not assemble an unsent Writer brief after receiving its response.
  defp qualify_execution_materials(input, frame, action, identity, missing) do
    cond do
      MissingPolicyResult.block?(missing) ->
        {input, missing}

      Map.has_key?(input, :native_candidate) ->
        qualify_native_candidate(input, frame, action, identity, missing)

      true ->
        sources =
          ContextAssembler.creative_list_sources(
            frame.workspace_id,
            capability_name(action),
            input
          )

        input
        |> Map.put(:creative_list_sources, sources)
        |> qualify_mission(action, identity, missing)
        |> qualify_prior_prose(frame, action, identity)
    end
  end

  defp qualify_native_candidate(
         %{native_candidate: %{task: %AuthoringTask{kind: :outline}}} = input,
         frame,
         _action,
         _identity,
         missing
       ) do
    if ChapterMissionStep.native_planning_current?(
         input.agent_run,
         input[:mission_input_spec],
         input[:planning_mission],
         input[:volume_scope],
         input.native_candidate.actual_request,
         frame.turn_id
       ) do
      {input, missing}
    else
      {input,
       MissingPolicyResult.mission_missing(
         :stale,
         NovelDomain.ChapterMission.ref(
           NovelDomain.ChapterMission.from_map(input[:planning_mission])
         )
       )}
    end
  end

  defp qualify_native_candidate(input, frame, action, identity, missing) do
    cond do
      not prose_writing_action?(action) ->
        {input, missing}

      validate_native_draft_target(input.agent_run, action[:target_chapter_ref]) != :ok or
          not native_prose_current?(input, action, frame.workspace_id) ->
        {input, MissingPolicyResult.prior_prose_missing(:stale, identity.ref)}

      not current_native_mission?(input, frame) ->
        {input,
         MissingPolicyResult.mission_missing(
           :stale,
           NovelDomain.ChapterMission.ref(
             NovelDomain.ChapterMission.from_map(input[:chapter_mission])
           )
         )}

      true ->
        {input, missing}
    end
  end

  defp current_native_mission?(input, frame) do
    is_nil(NovelDomain.AgentRun.author_draft_chapter_ref(input.agent_run)) or
      ChapterMissionStep.native_mission_current?(
        input.agent_run,
        input[:mission_input_spec],
        input[:chapter_mission],
        input.native_candidate.actual_request,
        frame.turn_id
      )
  end

  defp execute_prepared(
         %{input: input, action: action, identity: identity, coordinate: coordinate},
         decision
       ) do
    do_execute(
      input.frame,
      input.plan,
      decision,
      input,
      action,
      identity.title,
      identity.ref,
      coordinate
    )
  end

  defp qualify_mission(input, action, identity, missing) do
    {key, kind} = mission_slot(action)

    case Map.get(input, key) do
      nil -> {input, missing}
      mission -> qualify_current_mission(input, key, kind, mission, identity, missing)
    end
  end

  defp mission_slot(action) do
    cond do
      prose_writing_action?(action) -> {:chapter_mission, :prose}
      plot_outline_action?(action) -> {:planning_mission, :planning}
      true -> {nil, nil}
    end
  end

  defp qualify_current_mission(input, key, kind, mission, identity, missing) do
    read = input[:mission_inputs_reader]
    reader = if is_function(read, 2), do: fn -> read.(identity, input[:creative_list_sources]) end

    case ChapterMissionQualification.current_for_execution(
           mission,
           reader,
           input[:request_ir],
           ChapterMissionService.tool_name(kind)
         ) do
      {:ok, current} ->
        {Map.put(input, key, ChapterMission.to_map(current)), missing}

      {:error, reason} ->
        {input, MissingPolicyResult.mission_missing(reason, ChapterMission.ref(mission))}
    end
  end

  defp qualify_prior_prose({input, missing}, frame, action, identity) do
    if MissingPolicyResult.block?(missing) or not prose_writing_action?(action) do
      {input, missing}
    else
      read = continuation_prior_prose(frame, action, identity.ref, input[:chapter_prose_reader])
      reason = prior_prose_gap(read, identity, prior_prose_required?(action, identity))

      {Map.put(input, :prior_prose_read, read),
       if(reason,
         do: MissingPolicyResult.prior_prose_missing(reason, identity.ref),
         else: missing
       )}
    end
  end

  defp prior_prose_required?(action, identity) do
    Map.get(identity, :has_prose) == true or
      action[:authoring_intent] in [:continuation, :rewrite, "continuation", "rewrite"]
  end

  defp prior_prose_gap(:unavailable, _identity, _required?), do: :unavailable
  defp prior_prose_gap(:not_read, _identity, true), do: :not_read
  defp prior_prose_gap({:ok, %{text: ""}}, %{has_prose: true}, _required?), do: :stale
  defp prior_prose_gap(_read, _identity, _required?), do: nil
  @doc "Whether actual execution stopped at the missing material gate."
  def missing_blocked?(turn_result),
    do: get_in(turn_result, [:trace_summary, :first_blocking_gate]) == "missing_policy"

  @doc "Structured material gaps use the existing author-wait outcome; no text classification."
  def material_blocked?(turn_result) do
    get_in(turn_result, [:trace_summary, :no_tool_reason]) in [
      "mission_basis_stale",
      "mission_basis_unavailable",
      "prior_prose_unavailable",
      "prior_prose_not_read",
      "prior_prose_stale"
    ]
  end

  defp bind_author_input(input, frame) do
    author_input =
      select_author_input(input[:author_input], input[:source_turn_ref] || frame.turn_id)

    origin = Map.get(input[:agent_run] || %{}, :author_turn)

    result =
      with {:ok, ir} <-
             AuthoringSession.record_author_input(input[:request_ir], author_input, origin),
           do: AuthoringOperation.qualify_observations(ir)

    case result do
      {:ok, ir} ->
        input
        |> Map.put(:request_ir, ir)
        |> Map.put(:source_input_ref, author_input && author_input.turn_id)

      {:error, reason} when reason in [:author_input_conflict, :author_input_unavailable] ->
        raise ArgumentError, to_string(reason)

      {:error, _reason} ->
        raise ArgumentError, "authoring session request IR is invalid"
    end
  end

  defp select_author_input(%{text: text} = author, source_turn_ref) when is_binary(text),
    do: %{turn_id: Map.get(author, :turn_id) || source_turn_ref, text: text}

  defp select_author_input(%{"text" => text} = author, source_turn_ref) when is_binary(text),
    do: %{turn_id: Map.get(author, "turn_id") || source_turn_ref, text: text}

  defp select_author_input(_author, _source_turn_ref), do: nil

  defp author_words(%{text: text}) when is_binary(text), do: text
  defp author_words(%{"text" => text}) when is_binary(text), do: text
  defp author_words(_input), do: nil

  defp do_execute(
         frame,
         plan,
         decision,
         input,
         action,
         resolved_chapter,
         resolved_chapter_ref,
         coordinate
       ) do
    {sections, brief_result, omission_notes, facts_truncated?, style_truncated?} =
      build_execution_sections(frame, input, action, resolved_chapter, resolved_chapter_ref)

    # B27 CP3d：所有 creative tool 先组装任务语义（共享规则/对象范围/材料/出站契约），
    # 校验失败时仍产可解释 failed ToolResult，不派发、不静默回退旧文本。
    authoring_task_result =
      creative_authoring_task(%{
        frame: frame,
        action: action,
        input: input,
        resolved_chapter: resolved_chapter,
        resolved_chapter_ref: resolved_chapter_ref,
        sections: sections,
        request_ir: input[:request_ir],
        prior_prose: sections.prior_prose,
        omission_notes: omission_notes,
        brief_result: brief_result,
        facts_truncated?: facts_truncated?,
        style_truncated?: style_truncated?
      })

    authoring_task =
      case authoring_task_result do
        {:ok, task} -> task
        {:error, _reason} -> nil
      end

    req =
      build_tool_request(
        frame,
        plan,
        decision,
        input,
        action,
        Map.merge(sections, %{
          authoring_task: authoring_task,
          agent_run: input[:agent_run],
          request_ir: input[:request_ir]
        })
      )

    provider_execution = provider_execution(input)

    {tool_result, writer_session, execution_counts} =
      dispatch_authoring_task(authoring_task_result, req, provider_execution, input)

    # Native candidate reception consumed this already-sent request, not a later material assembly.
    writer_session = native_candidate_session(writer_session, input)

    writer_request_ir =
      get_in(input, [:native_candidate, :actual_request]) || Map.get(writer_session, :request_ir)

    artifact_sets =
      assemble_artifacts(
        tool_result,
        frame.turn_id,
        plan,
        resolved_chapter,
        resolved_chapter_ref
      )

    artifact_set = List.first(artifact_sets)

    quality_provider_execution =
      if ProseQualityService.semantic_review_required?(artifact_set),
        do: quality_provider_execution(input)

    writer_session = append_writer_result(writer_session, tool_result, artifact_set)

    quality_material = %{
      execution_brief: render_execution_brief(brief_result),
      facts_context: facts_context_text(sections.creative_facts, sections.style_guide),
      scene_units: quality_scene_units(brief_result),
      pacing_context: quality_pacing_context(brief_result)
    }

    quality_material =
      case input[:native_candidate] do
        %{task: %{kind: kind, author_goal: goal}} when kind in [:first_draft, :continuation] ->
          Map.merge(quality_material, %{
            author_goal: goal,
            execution_brief: goal,
            run: input[:agent_run]
          })

        _ ->
          quality_material
      end

    {quality, delivered_session} =
      ProseQualityDelivery.review(
        artifact_set,
        writer_session,
        quality_provider_execution,
        quality_material
      )

    evidence_usage =
      NovelApplication.TraceSummaryProjection.evidence_usage(
        authoring_task,
        tool_result,
        writer_request_ir,
        get_in(input, [:native_candidate, :source_observation_refs])
      )

    execution_counts =
      Map.put(
        execution_counts,
        :provider_calls,
        ProseQualityDelivery.provider_calls(delivered_session)
      )

    {trace, trace_summary} =
      TraceWriter.record_with_tool(
        frame,
        plan,
        decision,
        req,
        tool_result,
        %{
          turn_id: frame.turn_id,
          execution_counts: execution_counts,
          omission_notes: omission_notes,
          brief_ref: execution_brief_ref(brief_result),
          chapter_mission_ref: chapter_mission_ref(input[:chapter_mission]),
          chapter_mission_statement: chapter_mission_statement(input[:chapter_mission]),
          chapter_mission_payload: mission_payload(input[:chapter_mission]),
          planning_mission_ref: ChapterMission.ref(input[:planning_mission]),
          planning_mission_statement: chapter_mission_statement(input[:planning_mission]),
          planning_mission_payload: mission_payload(input[:planning_mission]),
          decision_packet_ref: decision_packet_ref(brief_result),
          writer_provider_call_ref: writer_provider_call_ref(tool_result),
          provider_call_budget: provider_call_budget(provider_execution, quality),
          memory_window:
            memory_window_meta(
              action,
              input[:memory_reader],
              resolved_chapter_ref,
              resolved_chapter
            ),
          evidence_usage: evidence_usage
        }
        |> Map.merge(ProseQualityDelivery.trace_meta(quality)),
        input[:context]
      )

    # ADR-0004 #3：决策 trace 闭合——trace 记录后把本轮 trace ref 回填到决策，
    # 使 TurnResult.orchestrator_decision 可追溯到实际 DecisionTrace。
    decision = %{decision | decision_trace_ref: trace.trace_id}

    # B27 CP3c / C5：结果叙述携带真实作者目标与工具后果（AuthoringTask :result_narration）；
    # 组装失败 → nil → 确定性叙述，不退回无依据的模型叙述。
    narration_task = narration_task(input, frame, tool_result, artifact_set)
    assistant_message = narrate(tool_result, artifact_set, provider_execution, narration_task)

    turn_result =
      build_turn_result(
        frame,
        trace_summary,
        input[:candidates] || [],
        decision,
        tool_result,
        artifact_sets
      )
      |> Map.put(:assistant_message, %{text: assistant_message})
      |> Map.update!(:truthfulness, &Map.put(&1, :tool_called, execution_counts.tool_calls > 0))
      |> ProseQualityDelivery.attach(quality)
      # B13b §4.1 #11（WORKBENCH-CURRENT-VOLUME）：把本轮写作坐标（volume_ref/
      # authoring_mode/matched_chapter）aditively 装进 TurnResult，供真实工作台
      # 头部显示当前卷（get_toc 回退在 Channel/application 侧完成；JSONL 同一坐标）。
      |> Map.put(:writing_coordinate, coordinate_payload(coordinate))

    transcript = canonical_transcript(delivered_session)
    {turn_result, trace, transcript}
  end

  # The source request already contains the model's actual materials. No new reads or
  # writer-specific brief construction may be attributed to the received candidate.
  defp build_execution_sections(_frame, %{native_candidate: _}, _action, _chapter, _ref) do
    {%{prior_prose: "", creative_facts: "", style_guide: ""}, nil, [], false, false}
  end

  defp build_execution_sections(frame, input, action, resolved_chapter, resolved_chapter_ref) do
    summary_reader = input[:chapter_summary_reader]

    # 前文与候选同一真实 ref；无绑定不按标题读别章。
    prior_prose_read = Map.get(input, :prior_prose_read, :not_read)

    prior_prose_full =
      case prior_prose_read do
        {:ok, material} -> material.text
        _ -> ""
      end

    # 正文裁剪仅声明实际省略范围；章摘要另作派生参考，不混入已采纳正文。
    {prior_prose, omission_notes} =
      budget_prior_prose(
        frame,
        resolved_chapter,
        prior_prose_full,
        DialogueContext.policy(input[:context])
      )

    current_summary =
      if omission_notes != [],
        do: read_chapter_summary(summary_reader, frame.workspace_id, resolved_chapter_ref),
        else: :not_read

    {prior_summaries, summary_coverage} =
      prior_chapter_summaries_section(
        frame,
        action,
        resolved_chapter_ref,
        input[:context],
        summary_reader,
        current_summary
      )

    # I-c（AU09 角色主档案）：从 Character 主档案注入"现有角色"，让 AI 写作保持一致、
    # 设计新角色时看得见现有阵容（停角色 memory 后不回退角色感知）。
    sources = input[:creative_list_sources]
    roster = Map.get(sources, :character_roster, :not_read)
    ledger = Map.get(sources, :progress_state, :not_read)
    material_coverage = ContextAssembler.list_source_coverage(sources)

    character_roster =
      existing_characters_section(frame, action, ContextAssembler.list_source_rows(roster))

    characters =
      read_character_roster(frame, action, ContextAssembler.list_source_rows(roster))

    # VS-00F CP1（ADR-0026）：progress_state_packet 账面投影（VS-00C §3.0 既有槽）。
    # 仅 prose_writing 注入弧光账相关条目；无账面数据时诚实缺席（06 §5.0，不伪造）。
    {progress_state, progress_coverage} = progress_state_section(frame, action, ledger)

    material_coverage =
      if Map.has_key?(material_coverage, "progress_state") and is_map(progress_coverage),
        do: Map.put(material_coverage, "progress_state", progress_coverage),
        else: material_coverage

    # CA02（VS-00C §3.1 L3b/L4 最小形态）：确认记忆机械分组注入写作——事实段
    # （伏笔/规则/状态/关系）+ 风格段（STYLE_RULE/AUTHOR_PREFERENCE）。与关键词
    # recall 通道并存；无确认记忆时诚实缺席。
    %{
      facts: creative_facts,
      style: style_guide,
      facts_truncated?: facts_truncated?,
      style_truncated?: style_truncated?,
      coverage: memory_coverage
    } =
      creative_memory_sections(
        frame,
        action,
        resolved_chapter_ref,
        input[:context],
        input[:memory_reader]
      )

    material_coverage =
      material_coverage
      |> Map.merge(memory_coverage)
      |> Map.merge(summary_coverage)
      |> then(fn coverage ->
        if prose_writing_action?(action),
          do:
            Map.put(
              coverage,
              "prior_prose",
              prior_prose_coverage(prior_prose_read, DialogueContext.policy(input[:context]))
            ),
          else: coverage
      end)

    # VS-00G CP1：承重事实完备性判定（机械准备，0 调用，ADR-0025）。按能力 manifest
    # 对现状快照逐项查缺，required 缺席且有守则→注入缺席守则（防主角真空被模型想象填补，
    # M3 地基事实真空病例的直接下药）；design_missing 留痕供负债规则消费（CP2）。
    # VS-00G CP5c：激活中的工作假定计入在场判定（缺席守则让位），并以【暂定】标注段
    # 注入——注入期临时文本，随 turn 消失不落持久层（§2.3 三防护①）。
    absence_directives =
      absence_directives_section(
        frame,
        action,
        roster,
        input[:assumption_reader]
      )

    # VS-00G CP3：规划期全书骨架注入 + 收官守则（仅 plot_outline）。直接对着 M3 收官
    # 循环下药——扩章批不再自带终局章（骨架事实+当前进度+指令式禁终局，决策点邻近）。
    # 无 target_length（骨架未立）时空段（R6 负债规则催办，不在此伪造骨架）。
    # B11A CP3（VS-00J §3.2 形态 A）：开新卷动作的机械规划范围——仅 plot_outline 且
    # scope 合法时出现在 prompt；无 scope → 段为空（既有 prompt 逐字节不变）。
    volume_scope = planning_volume_scope(action, input)
    work_skeleton = work_skeleton_section(action, input[:context], volume_scope)
    volume_scope_section = NovelDomain.VolumeScope.render_section(volume_scope)

    # B11A CP4（VS-00J §4 消费面 2）：当前卷蓝图设计态段（prose/plot 共用，carry 登记门控）。
    # 无卷/无蓝图 → ""（I-VOL-4 字节等价）；紧随全书骨架之后注入，决策点邻近。
    current_volume_blueprint =
      current_volume_blueprint_section(action, input[:context], resolved_chapter_ref)

    maybe_emit_target_word_count(frame, action)

    # VS-00E CP1：把章级方向展开为场级执行简述，渲染进 provider 请求并记入 trace。
    # 仅 prose_writing 路径生成；缺结构化章方向时降级（不伪造场级因果）。brief 是设计态、
    # 非作品事实。
    # WR01：写前推理步产出的本章使命（stage_state 透传，设计态）随 packet 进简报；
    # 未排步/一步预算时为 nil，简报形态与此前逐字节一致。
    brief_result =
      prose_execution_brief(
        frame,
        action,
        input[:context],
        resolved_chapter_ref,
        input[:chapter_mission]
      )

    emit_execution_brief(frame, brief_result, chapter_mission_ref(input[:chapter_mission]))

    # 目标章结构由应用材料装配；作者原文与对话历史只由 RequestIR 消息承载。
    target_structure =
      target_structure_section(frame, action, input[:context], resolved_chapter_ref)

    planning_mission_text = render_planning_mission(action, input[:planning_mission])
    execution_brief_text = render_execution_brief(brief_result)
    decision_packet_data = decision_packet(brief_result)

    # CA03（VS-00C §3.5）：携带三分日志——carried / gated（登记表挡的）/ empty（源空，
    # 诚实缺席）。排查「谁带了什么」从翻代码变成看这一条。
    emit_carry(
      frame,
      capability_name(action),
      [
        {:target_structure, target_structure},
        {:character_roster, character_roster},
        {:roster_payload, characters},
        {:prior_summaries, prior_summaries},
        {:prior_prose, prior_prose},
        {:creative_facts, creative_facts},
        {:style_guide, style_guide},
        {:work_skeleton, work_skeleton},
        {:planning_scope, volume_scope_section},
        {:current_volume_blueprint, current_volume_blueprint},
        {:absence_directives, absence_directives},
        {:progress_state, progress_state},
        {:execution_brief, execution_brief_text},
        {:decision_packet, decision_packet_data},
        {:planning_mission, planning_mission_text}
      ],
      material_coverage
    )

    sections = %{
      resolved_chapter: resolved_chapter,
      target_structure: target_structure,
      prior_prose: prior_prose,
      prior_summaries: prior_summaries,
      character_roster: character_roster,
      characters: characters,
      execution_brief: execution_brief_text,
      decision_packet: decision_packet_data,
      progress_state: progress_state,
      creative_facts: creative_facts,
      style_guide: style_guide,
      absence_directives: absence_directives,
      work_skeleton: work_skeleton,
      volume_scope: volume_scope_section,
      current_volume_blueprint: current_volume_blueprint,
      planning_mission: planning_mission_text,
      material_coverage: material_coverage
    }

    {sections, brief_result, omission_notes, facts_truncated?, style_truncated?}
  end

  # ── CP0: WritingCoordinate + MissingPolicyResult ──

  # The coordinate describes the resolved current target, not a proposed title.
  defp build_coordinate(frame, action, input, identity) do
    WritingCoordinate.derive(%{
      capability: action[:target_ref] || action[:capability_name],
      authoring_intent: action[:authoring_intent],
      requested_chapter: action[:requested_chapter_raw] || action[:target_chapter],
      matched_chapter: identity.title,
      work_ref: frame.workspace_id,
      volume_ref:
        if(identity.status in [:bound, :unbound],
          do: current_volume_ref(input[:context], identity.ref)
        ),
      source_turn_ref: input[:source_turn_ref]
    })
  end

  # 坐标与缺失决策 observability（ADR-0018），让外部验收能证明本轮坐标与缺失处理。
  defp emit_coordinate(frame, %WritingCoordinate{} = coordinate, %MissingPolicyResult{} = missing) do
    LogEmit.emit(:turn_execution, :writing_coordinate, :done, %{
      turn_id: frame.turn_id,
      authoring_mode: to_string(coordinate.authoring_mode),
      requested_chapter: coordinate.requested_chapter,
      matched_chapter: coordinate.matched_chapter,
      # B11A CP4：卷坐标 additive 字段——nil 也显式输出 null（外部证据可判「本轮无卷」）。
      volume_ref: coordinate.volume_ref,
      missing_severity: to_string(missing.severity)
    })
  end

  # TurnResult additive 字段：author-safe 写作坐标子集（不含 provider/内部 trace）。
  defp coordinate_payload(%WritingCoordinate{} = coordinate) do
    %{
      volume_ref: coordinate.volume_ref,
      authoring_mode: to_string(coordinate.authoring_mode),
      matched_chapter: coordinate.matched_chapter
    }
  end

  # 已有 IR 时只能由 IR 派生；损坏的 IR 由 AuthoringSession 显式拒绝，不能伪装成缺席
  # 再回退旧快照。B81 CP1 退役 run 级私有列后生产已无 `:authoring_transcript` 写入者，
  # 无 IR 的会话（含 blocked_result 的普通 turn input）按「无历史」处理。
  defp canonical_transcript(%{request_ir: ir} = session) when not is_nil(ir) do
    session
    |> AuthoringSession.provider_metadata()
    |> Map.fetch!(:judgment_transcript)
  end

  defp canonical_transcript(_session), do: nil

  defp append_writer_result(session, %{status: :succeeded} = tool_result, artifact_set)
       when not is_nil(artifact_set) do
    AuthoringSession.validate_provider_result(
      session,
      "passed",
      "tentative_artifact_validated",
      %{
        artifact_refs: tool_result.artifact_refs,
        adoption_required: true,
        canon_written: false
      }
    )
  end

  defp append_writer_result(session, tool_result, _artifact_set) do
    AuthoringSession.validate_provider_result(
      session,
      "failed",
      "creative_result_rejected",
      %{
        artifact_refs: tool_result.artifact_refs,
        adoption_required: true,
        canon_written: false
      }
    )
  end

  # 缺失门裁决与无工具结果共用同一 DecisionTrace。
  defp blocked_result(
         frame,
         plan,
         decision,
         input,
         %WritingCoordinate{} = coordinate,
         %MissingPolicyResult{} = missing
       ) do
    LogEmit.emit(:turn_execution, :missing_policy, :done, %{
      turn_id: frame.turn_id,
      severity: to_string(missing.severity),
      missing: inspect(missing.missing)
    })

    {trace, trace_summary} =
      TraceWriter.record_with_decision(
        frame,
        plan,
        decision,
        %{turn_id: frame.turn_id},
        input[:context]
      )

    turn_result =
      TurnResultBuilder.build(frame, trace_summary, input[:candidates] || [], decision, nil, nil)
      |> Map.put(:assistant_message, %{text: blocked_message(coordinate, missing)})
      |> Map.put(:writing_coordinate, coordinate_payload(coordinate))

    {turn_result, trace, canonical_transcript(input)}
  end

  defp blocked_message(
         %WritingCoordinate{requested_chapter: chapter},
         %MissingPolicyResult{} = missing
       ) do
    case List.first(missing.missing) do
      nil ->
        "当前无法确认本次执行所需材料的资格，没有生成候选。请核实材料后继续。"

      %{what: :mission_basis, reason: :stale} ->
        ChapterMissionQualification.wait_message(:mission_basis_stale)

      %{what: :mission_basis, reason: :unavailable} ->
        ChapterMissionQualification.wait_message(:mission_basis_unavailable)

      %{what: :prior_prose} ->
        "当前无法核实目标章的已采纳正文基线。本次没有生成候选，请重新读取本章正文后继续。"

      %{reason: :ambiguous} ->
        "作品中有多个标题为《#{chapter}》的章节，无法安全判断目标章，请确认具体章节。"

      %{reason: :unavailable} ->
        "当前章节目录暂不可用，无法核实目标。没有生成正文候选，请重新读取目录后继续。"

      %{reason: :invalid_ref} ->
        "目标章节引用无效，无法核实目标。没有生成正文候选，请确认实际章节。"

      _ ->
        missing_chapter_message(chapter)
    end
  end

  defp missing_chapter_message(chapter) when is_binary(chapter) and chapter != "" do
    "没有找到《#{chapter}》这一章。当前作品里还没有这一章，无法续写或重写它——" <>
      "你可以先创建该章的计划，或确认要写的是哪一章。"
  end

  defp missing_chapter_message(_chapter),
    do: "没有找到要续写或重写的目标章节，无法继续。请确认要写哪一章。"

  defp build_tool_request(
         frame,
         plan,
         decision,
         input,
         action,
         sections
       ) do
    tool_name = action[:target_ref] || action[:capability_name] || "text_analysis"
    entry = CapabilityRegistry.get(tool_name)

    %ToolRequest{
      tool_request_id: NovelFoundation.ID.unique("tq"),
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_ref: plan.plan_id,
      decision_ref: decision.decision_id,
      tool_name: tool_name,
      tool_version: (entry && entry.tool_version) || "unknown",
      input:
        tool_input(
          frame,
          action,
          input,
          sections
        ),
      read_scope_grants: (entry && entry.read_scopes) || [],
      write_scope_grants: [],
      idempotency_key: "idem_#{frame.turn_id}_#{tool_name}#{input[:idempotency_suffix] || ""}",
      trace_policy: %{level: "standard"},
      created_at: DateTime.utc_now()
    }
  end

  defp tool_input(frame, _action, %{native_candidate: _} = input, sections) do
    %{
      "text" => author_input_text(frame, input[:author_input]),
      "source_input_ref" => input[:source_input_ref],
      "agent_run" => sections[:agent_run],
      "request_ir" => sections[:request_ir]
    }
    |> maybe_put_authoring_task(sections)
  end

  defp tool_input(
         frame,
         action,
         input,
         sections
       ) do
    text = author_input_text(frame, input[:author_input])
    creative_brief = Map.get(input, :creative_brief)

    # 顺序：目标章结构对象（L2 设计态）→ 现有角色主档案（作品级阵容）→ 前文各章摘要
    # （L3a 跨章实现态）→ 本章已采纳正文（L5 衔接）→ 确认记忆事实（L3b）→ 风格偏好
    # （L4 最小形态）；作者输入由独立 author 消息承载。
    context_text =
      [
        sections.target_structure,
        sections.character_roster,
        sections.prior_summaries,
        prior_prose_section(action, sections.prior_prose),
        sections.creative_facts,
        sections.style_guide,
        sections.work_skeleton,
        sections.volume_scope,
        sections.current_volume_blueprint,
        sections.absence_directives
      ]
      |> Enum.reject(&blank?/1)
      |> Enum.join("\n\n")

    %{
      "text" => text,
      "creative_brief" =>
        [action_summary(action), word_count_brief(action), creative_brief]
        |> Enum.reject(&blank?/1)
        |> Enum.join("\n"),
      "context_text" => context_text,
      "source_input_ref" => input[:source_input_ref]
    }
    |> maybe_put_characters(action, sections.characters)
    |> Map.put("material_coverage", sections.material_coverage)
    |> maybe_put_execution_brief(sections)
    |> maybe_put_decision_packet(sections)
    |> maybe_put_progress_state(sections)
    |> maybe_put_planning_mission(sections)
    |> maybe_put_authoring_task(sections)
    |> Map.put("agent_run", sections[:agent_run])
    |> Map.put("request_ir", sections[:request_ir])
  end

  # VS-00E：把已渲染的场级执行简述文本放入工具输入，由 CreativeToolAdapter 透传给
  # provider（仅 prose_writing 路径非空）。
  defp maybe_put_execution_brief(input, %{execution_brief: text})
       when is_binary(text) and text != "" do
    Map.put(input, "execution_brief", text)
  end

  defp maybe_put_execution_brief(input, _sections), do: input

  # VS-00F CP1：账面投影文本放入工具输入（progress_state_packet 的传输载体，
  # 与 execution_brief 同型走 tool_input 独立字段，不进 context_text 不碰 stub 锚点）。
  defp maybe_put_progress_state(input, %{progress_state: text})
       when is_binary(text) and text != "" do
    Map.put(input, "progress_state", text)
  end

  defp maybe_put_progress_state(input, _sections), do: input

  # WR02：规划前推理结论文本放入工具输入（与 progress_state 同型独立字段，
  # 不进 context_text 不碰 stub 锚点）。
  defp maybe_put_planning_mission(input, %{planning_mission: text})
       when is_binary(text) and text != "" do
    Map.put(input, "planning_mission", text)
  end

  defp maybe_put_planning_mission(input, _sections), do: input

  # B27 CP3b：writer 任务语义随 ToolRequest.input 出站（JSON-safe map）；
  # 无 task 的非 prose 调用保持旧输入。adapter 出站前会 from_input + validate。
  defp maybe_put_authoring_task(input, %{authoring_task: task}) when not is_nil(task) do
    Map.merge(input, AuthoringTaskBuilder.to_input(task))
  end

  defp maybe_put_authoring_task(input, _sections), do: input

  # 所有 creative tool 组装 AuthoringTask（B27 CP3d：creative 侧无 legacy 无 task 分支）。
  defp creative_authoring_task(%{
         input: %{native_candidate: %{task: %AuthoringTask{kind: kind} = task}} = input,
         action: action
       })
       when kind in [:first_draft, :continuation] do
    with "prose_writing" <- capability_name(action),
         :create_candidate <- task.operation_effect,
         true <- task.author_words == author_words(input[:author_input]),
         true <- task.scope[:target_chapter_ref] == action[:target_chapter_ref],
         true <- task.output_contract[:target_word_count] == action[:target_word_count],
         true <- kind == :continuation == (action[:authoring_intent] == :continuation) do
      NovelCommon.AuthoringSemantics.validate(task)
    else
      _ -> {:error, {:authoring_task_invalid, :native_candidate_binding_conflict}}
    end
  end

  defp creative_authoring_task(%{
         input:
           %{native_candidate: %{task: %AuthoringTask{kind: :character_design} = task}} = input,
         action: action,
         frame: frame
       }) do
    with "character_design" <- capability_name(action),
         :design_object <- task.operation_effect,
         true <- task.author_words == author_words(input[:author_input]),
         true <- task.scope.refs == ["work:" <> frame.workspace_id],
         {:ok, :character_seed} <-
           ToolOutputContract.normalize_artifact_type(
             Map.get(task.output_contract, :artifact_type)
           ) do
      NovelCommon.AuthoringSemantics.validate(task)
    else
      _ -> {:error, {:authoring_task_invalid, :native_candidate_binding_conflict}}
    end
  end

  defp creative_authoring_task(%{
         input:
           %{native_candidate: %{task: %AuthoringTask{kind: :character_evolution} = task}} = input,
         action: action,
         frame: frame
       }) do
    with "character_evolution" <- capability_name(action),
         :create_candidate <- task.operation_effect,
         true <- task.author_words == author_words(input[:author_input]),
         true <- task.scope.refs == ["work:" <> frame.workspace_id],
         {:ok, :character_evolution_seed} <-
           ToolOutputContract.normalize_artifact_type(
             Map.get(task.output_contract, :artifact_type)
           ) do
      NovelCommon.AuthoringSemantics.validate(task)
    else
      _ -> {:error, {:authoring_task_invalid, :native_candidate_binding_conflict}}
    end
  end

  defp creative_authoring_task(%{
         input: %{native_candidate: %{task: %AuthoringTask{kind: :outline} = task}} = input,
         action: action,
         frame: frame
       }) do
    with "plot_outline" <- capability_name(action),
         :create_candidate <- task.operation_effect,
         true <- task.author_words == author_words(input[:author_input]),
         true <- task.scope.refs == ["work:" <> frame.workspace_id],
         {:ok, :outline_draft} <-
           ToolOutputContract.normalize_artifact_type(
             Map.get(task.output_contract, :artifact_type)
           ) do
      NovelCommon.AuthoringSemantics.validate(task)
    else
      _ -> {:error, {:authoring_task_invalid, :native_candidate_binding_conflict}}
    end
  end

  # 非 creative 工具（text_analysis / character_roster 等）不进入 creative provider，不需要 task。
  defp creative_authoring_task(%{
         input: %{native_candidate: %{task: %AuthoringTask{} = task}} = input,
         action: action,
         frame: frame
       }) do
    with "world_building" <- capability_name(action),
         :world_building <- task.kind,
         :create_candidate <- task.operation_effect,
         true <- task.author_words == author_words(input[:author_input]),
         true <- task.scope.refs == ["work:" <> frame.workspace_id],
         {:ok, type} <-
           ToolOutputContract.normalize_world_artifact_type(action[:artifact_type]),
         {:ok, ^type} <-
           ToolOutputContract.normalize_world_artifact_type(
             Map.get(task.output_contract, :artifact_type)
           ) do
      NovelCommon.AuthoringSemantics.validate(task)
    else
      _ -> {:error, {:authoring_task_invalid, :native_candidate_binding_conflict}}
    end
  end

  defp creative_authoring_task(%{input: %{native_candidate: _}}),
    do: {:error, {:authoring_task_invalid, :native_candidate_binding_conflict}}

  defp creative_authoring_task(%{} = ctx) do
    %{
      frame: frame,
      action: action,
      input: input,
      resolved_chapter: resolved_chapter,
      resolved_chapter_ref: resolved_chapter_ref,
      sections: sections,
      request_ir: request_ir,
      prior_prose: prior_prose,
      omission_notes: omission_notes,
      brief_result: brief_result,
      facts_truncated?: facts_truncated?,
      style_truncated?: style_truncated?
    } = ctx

    tool = capability_name(action)

    if tool in @creative_tools do
      {author_goal, goal_source_ref} =
        case author_goal_text(input[:author_input]) do
          "" -> {action_summary(action), nil}
          goal -> {goal, map_value(input[:author_input], :author_goal_source_ref)}
        end

      AuthoringTaskBuilder.for_creative_tool(tool, %{
        artifact_type: action[:artifact_type],
        action: action,
        turn_id: frame.turn_id,
        workspace_id: frame.workspace_id,
        author_words: author_words(input[:author_input]),
        author_goal: author_goal,
        goal_source_ref: goal_source_ref,
        resolved_chapter: resolved_chapter,
        resolved_chapter_ref: resolved_chapter_ref,
        prior_prose: prior_prose,
        omission_notes: omission_notes,
        sections: sections,
        request_ir: request_ir,
        execution_brief: sections[:execution_brief],
        execution_brief_degraded?: execution_brief_degraded?(brief_result),
        facts_truncated?: facts_truncated?,
        style_truncated?: style_truncated?,
        source_refs: source_refs(frame, input)
      })
    else
      {:ok, nil}
    end
  end

  defp source_refs(frame, input) do
    [input[:source_turn_ref], "turn:" <> frame.turn_id]
    |> Enum.reject(&blank?/1)
    |> Enum.uniq()
  end

  defp execution_brief_degraded?({_brief, %{degraded: true}}), do: true
  defp execution_brief_degraded?(_brief_result), do: false

  # 任务语义校验失败时仍产生可解释 failed ToolResult（不调 provider、不写 artifact）。
  defp authoring_task_failed_result(%ToolRequest{} = req, _reason) do
    %ToolResult{
      tool_result_id: NovelFoundation.ID.unique("tr"),
      tool_request_ref: req.tool_request_id,
      tool_name: req.tool_name,
      status: :failed,
      output: nil,
      errors: [
        %{
          code: "authoring_task_invalid",
          message: "本轮专业调用任务语义未通过校验，未调用创作能力。"
        }
      ],
      artifact_refs: [],
      state_delta: [],
      completed_at: DateTime.utc_now()
    }
  end

  defp maybe_put_decision_packet(input, %{decision_packet: packet}) when is_map(packet) do
    Map.put(input, "decision_packet", packet)
  end

  defp maybe_put_decision_packet(input, _sections), do: input

  defp maybe_put_characters(input, action, characters) do
    if (action[:target_ref] || action[:capability_name]) == "character_roster" do
      Map.put(input, "characters", characters)
    else
      input
    end
  end

  # 作者明确篇幅诉求时，把目标字数并入创作简述（走 brief 通道：brief 本就被创作
  # provider 与 stub/slice_verify 的三锚点正则捕获，无需在 prompt 另加行、也不破坏锚点）。
  defp word_count_brief(action) do
    case action[:target_word_count] do
      n when is_integer(n) and n > 0 -> "目标字数：约 #{n} 字"
      _ -> ""
    end
  end

  # 作者篇幅诉求 observability（ADR-0018）：作者明确目标字数时记一条业务日志，
  # 让外部审计/验收能证明该诉求确实进入执行链（与 continuation_context 对称）。
  defp maybe_emit_target_word_count(frame, action) do
    case action[:target_word_count] do
      n when is_integer(n) and n > 0 ->
        LogEmit.emit(:turn_execution, :target_word_count, :done, %{
          turn_id: frame.turn_id,
          target_word_count: n
        })

      _ ->
        :ok
    end
  end

  @doc """
  Resolve the model's structured chapter target against the current work's actual index.
  The author text is not an addressing input. An explicit ref never falls back to title.
  A selected title without a ref can bind only a unique exact structured entry.
  """
  def resolve_target_chapter_identity(action, context, index_reader, work_id) do
    case target_identity_requirement(action) do
      {:search, ref, title} ->
        case chapter_entries(index_reader, context, work_id) do
          {:ok, entries} ->
            entries |> find_target_entries(ref, title, work_id) |> bind_unique_chapter()

          {:error, reason} ->
            unresolved_chapter_identity(reason)
        end

      {:unresolved, status} ->
        unresolved_chapter_identity(status)
    end
  end

  defp target_identity_requirement(action) do
    ref = action[:target_chapter_ref]
    title = normalize_target_chapter(action[:target_chapter])
    requested = normalize_target_chapter(action[:requested_chapter_raw])

    cond do
      is_nil(ref) and title == "" ->
        required? =
          requested != "" or
            action[:authoring_intent] in [:continuation, :rewrite, "continuation", "rewrite"]

        {:unresolved, if(required?, do: :not_found, else: :unbound)}

      not is_nil(ref) and not valid_chapter_ref?(ref) ->
        {:unresolved, :invalid_ref}

      true ->
        {:search, ref, title}
    end
  end

  defp find_target_entries(entries, ref, title, work_id) do
    Enum.filter(entries, fn entry ->
      owned? = map_value(entry, :work_id) in [nil, work_id]

      selected? =
        if is_nil(ref),
          do: map_value(entry, :title) == title,
          else: chapter_ref_from_id(map_value(entry, :id)) == ref

      owned? and selected?
    end)
  end

  defp bind_unique_chapter([entry]) do
    case chapter_ref_from_id(map_value(entry, :id)) do
      nil ->
        unresolved_chapter_identity(:not_found)

      bound_ref ->
        %{
          title: normalize_target_chapter(map_value(entry, :title)),
          ref: bound_ref,
          status: :bound,
          has_prose: map_value(entry, :has_prose)
        }
    end
  end

  defp bind_unique_chapter([]), do: unresolved_chapter_identity(:not_found)
  defp bind_unique_chapter(_matches), do: unresolved_chapter_identity(:ambiguous)

  defp unresolved_chapter_identity(status), do: %{title: "", ref: nil, status: status}
  defp valid_chapter_ref?("chapter:" <> uuid), do: match?({:ok, _}, Ecto.UUID.cast(uuid))
  defp valid_chapter_ref?(_ref), do: false

  # The repository port is the current owner when configured. A failed read must
  # not restore eligibility from a previous context snapshot.
  defp chapter_entries(reader, _context, work_id) when is_function(reader, 1) do
    case reader.(work_id) do
      entries when is_list(entries) -> {:ok, entries}
      _ -> {:error, :unavailable}
    end
  rescue
    _ -> {:error, :unavailable}
  end

  # Explicitly supplied, scoped structured snapshots support non-persistent execution.
  # A title-only list is not an object directory.
  defp chapter_entries(
         nil,
         %DialogueContext{work_id: work_id, structured_chapters: entries},
         work_id
       )
       when is_list(entries), do: {:ok, entries}

  defp chapter_entries(_reader, _context, _work_id), do: {:error, :unavailable}

  defp normalize_target_chapter(target) when is_binary(target), do: String.trim(target)
  defp normalize_target_chapter(_target), do: ""

  defp chapter_ref_from_id(id) when is_binary(id) and id != "", do: "chapter:#{id}"
  defp chapter_ref_from_id(_id), do: nil

  defp author_input_text(frame, author_input) do
    case author_input do
      %{text: text} when is_binary(text) -> text
      %{"text" => text} when is_binary(text) -> text
      _ -> frame.author_visible_draft.message
    end
  end

  defp author_goal_text(author_input) do
    case author_input do
      %{author_goal_text: text} when is_binary(text) -> String.trim(text)
      %{"author_goal_text" => text} when is_binary(text) -> String.trim(text)
      _ -> ""
    end
  end

  # Q1a（2026-08-30，D7 连带修正）：喂前文的判别从「模型报的 intent ∈ {continuation,
  # rewrite}」改为**产品事实**——目标章已有已采纳正文就喂。原判别依赖模型自述字段，
  # 而 qwen 族常省略该字段（M9/M10c 实锤：省略时不喂前文 → 续写盲写，时间线倒流、
  # 动作重复）。产品事实判别对三种情况天然正确：首稿章无正文读出空自然不喂；续写/
  # 重写章有正文必喂（重写也需看旧文）；且完全不依赖模型填字段。
  # 业务日志保留（外部验收凭 prior_prose_chars 证明前文确实进入上下文）；intent 照实
  # 记录（含缺失态），供对账。
  defp continuation_prior_prose(frame, action, resolved_chapter, reader)
       when is_function(reader, 2) and is_binary(resolved_chapter) and resolved_chapter != "" do
    work_id = frame.workspace_id

    case reader.(work_id, resolved_chapter) do
      {:ok,
       %{work_id: ^work_id, chapter_ref: ^resolved_chapter, text: prose, spans: spans} = material}
      when is_binary(prose) and is_list(spans) ->
        qualify_prose_material(material, frame, action, resolved_chapter)

      _ ->
        :unavailable
    end
  rescue
    _ -> :unavailable
  catch
    _, _ -> :unavailable
  end

  defp continuation_prior_prose(_frame, _action, _resolved_chapter, _reader), do: :not_read

  defp qualify_prose_material(%{text: prose, spans: spans} = material, frame, action, chapter) do
    if valid_prose_spans?(prose, spans) do
      emit_prior_prose_read(prose, frame, action, chapter)
      {:ok, material}
    else
      :unavailable
    end
  end

  defp emit_prior_prose_read("", _frame, _action, _chapter), do: :ok

  defp emit_prior_prose_read(prose, frame, action, chapter) do
    LogEmit.emit(:turn_execution, :continuation_context, :done, %{
      turn_id: frame.turn_id,
      authoring_intent: to_string(action[:authoring_intent] || "unspecified"),
      target_chapter: chapter,
      prior_prose_chars: String.length(prose)
    })
  end

  defp valid_prose_spans?("", []), do: true

  defp valid_prose_spans?(text, spans) do
    result =
      Enum.reduce_while(spans, 0, fn
        {start, finish, version}, cursor
        when is_integer(start) and is_integer(finish) and start == cursor and finish > start and
               finish <= byte_size(text) ->
          if is_nil(version) or match?({"draft:" <> _, n} when is_integer(n) and n > 0, version),
            do: {:cont, finish + 2},
            else: {:halt, :invalid}

        _, _ ->
          {:halt, :invalid}
      end)

    result == byte_size(text) + 2
  end

  defp prior_prose_coverage({:ok, material}, policy) do
    total = String.length(material.text)
    returned = min(total, policy.excerpt_budget_chars)
    offset = total - returned
    start_byte = byte_size(String.slice(material.text, 0, offset))

    supplied =
      Enum.filter(material.spans, fn {_start, finish, _version} -> finish > start_byte end)

    versions = for {_, _, {ref, version}} <- supplied, into: %{}, do: {ref, version}

    %{
      "status" => if(offset == 0, do: "complete", else: "partial"),
      "returned" => returned,
      "total" => total,
      "offset" => offset,
      "offset_unit" => "unicode_grapheme",
      "chapter_ref" => material.chapter_ref,
      "source_hash" => NovelDomain.ProseFormatting.source_hash(material.text),
      "versions" => versions,
      "version_status" =>
        if(Enum.any?(supplied, &(elem(&1, 2) == nil)), do: "unavailable", else: "known")
    }
  end

  defp prior_prose_coverage(status, _policy), do: %{"status" => to_string(status)}

  # CP1：按组装策略给的 excerpt 预算裁剪前文（续写「衔接」只需最近文脉；不裁剪则章越写
  # 越长后，prompt 会超出小上下文窗口模型的 n_ctx——实测 LM Studio n_ctx=4096 时 ~1000 字章
  # 续写被 HTTP 400 拒绝）。预算随 provider 档位（地板档 2000、大窗口放开），不再写死常量。
  # 裁剪时产生 OmissionNote（reason=:budget_limited，CP1 暂无 summary 替代，replacement=nil）
  # 并发 context.downgrade.done 业务日志（`domain/26` §25 / ADR-0018），让省略可解释、可外部验证。
  @spec budget_prior_prose(
          DialogueFrame.t(),
          String.t(),
          String.t(),
          NovelDomain.AssemblyPolicy.t()
        ) :: {String.t(), [OmissionNote.t()]}
  defp budget_prior_prose(_frame, _chapter, "", _policy), do: {"", []}

  defp budget_prior_prose(frame, chapter, prose, policy) do
    max = policy.excerpt_budget_chars

    if String.length(prose) <= max do
      {prose, []}
    else
      tail = String.slice(prose, String.length(prose) - max, max)
      excerpt = "（本章更早的正文已省略，以下是最近的部分）\n…" <> tail

      note = OmissionNote.new("prior_prose:#{chapter_label(chapter)}", :budget_limited)

      LogEmit.emit(:context, :downgrade, :done, %{
        turn_id: frame.turn_id,
        source: note.source,
        reason: to_string(note.reason),
        replacement: note.replacement,
        assembly_policy_id: policy.policy_id,
        excerpt_budget_chars: max,
        original_chars: String.length(prose)
      })

      {excerpt, [note]}
    end
  end

  defp chapter_label(chapter) when is_binary(chapter) and chapter != "", do: chapter
  defp chapter_label(_), do: "本章"

  # 仅真实章 ref 定点读取；摘要类型/来源由共享材料投影提供。
  defp read_chapter_summary(%{by_ref: by_ref}, work_id, "chapter:" <> _ = ref)
       when is_function(by_ref, 2) and is_binary(work_id) do
    case by_ref.(work_id, ref) do
      nil ->
        {:ok, nil}

      %{chapter_ref: ^ref} = summary ->
        if valid_summary?(summary), do: {:ok, summary}, else: :unavailable

      _ ->
        :unavailable
    end
  rescue
    _ -> :unavailable
  catch
    _, _ -> :unavailable
  end

  defp read_chapter_summary(_reader, _work_id, _ref), do: :not_read

  defp valid_summary?(%{chapter_ref: ref, summary_text: text}),
    do: is_binary(ref) and is_binary(text) and text != ""

  defp valid_summary?(_), do: false

  # G3/G5：当前章派生摘要只在正文有省略时供应；前序窗口按真实身份定位。
  defp prior_chapter_summaries_section(frame, action, resolved_ref, context, reader, current) do
    policy = DialogueContext.policy(context)
    previous = read_prior_summaries(reader, frame.workspace_id, action, resolved_ref, policy)

    prior =
      case previous do
        {:ok, rows} -> rows
        _ -> []
      end

    current_row =
      case current do
        {:ok, row} -> row
        _ -> nil
      end

    section = build_summaries_section(prior, current_row, frame, policy)
    {section, summaries_coverage(action, section, previous, current)}
  end

  defp read_prior_summaries(%{previous: reader}, work_id, action, resolved_ref, policy)
       when is_function(reader, 3) do
    cond do
      prose_writing_action?(action) and is_binary(resolved_ref) ->
        read_previous_summaries(reader, work_id, resolved_ref, policy.summary_window)

      plot_outline_action?(action) ->
        read_previous_summaries(reader, work_id, :latest, policy.summary_window)

      true ->
        :not_read
    end
  end

  defp read_prior_summaries(_reader, _work_id, _action, _resolved_ref, _policy), do: :not_read

  defp summaries_coverage(action, section, previous, current) do
    if CarryRegistry.carries?(:prior_summaries, capability_name(action)) do
      %{
        "prior_summaries" => %{
          "status" => summary_coverage_status(section, previous, current),
          "current" => summary_read_status(current),
          "previous" => summary_read_status(previous)
        }
      }
    else
      %{}
    end
  end

  defp summary_coverage_status(section, previous, current) do
    cond do
      section != "" -> "partial"
      :unavailable in [previous, current] -> "unavailable"
      previous == :not_read and current == :not_read -> "not_read"
      true -> "partial"
    end
  end

  defp read_previous_summaries(reader, work_id, target, n) do
    case reader.(work_id, target, n) do
      rows when is_list(rows) ->
        if Enum.all?(rows, &valid_summary?/1),
          do: {:ok, Enum.reject(rows, &(&1.chapter_ref == target)) |> Enum.take(-n)},
          else: :unavailable

      _ ->
        :unavailable
    end
  rescue
    _ -> :unavailable
  catch
    _, _ -> :unavailable
  end

  defp summary_read_status({:ok, nil}), do: "empty"
  defp summary_read_status({:ok, []}), do: "empty"
  defp summary_read_status({:ok, _}), do: "partial"
  defp summary_read_status(status), do: to_string(status)

  defp build_summaries_section([], nil, _frame, _policy), do: ""

  defp build_summaries_section(previous, current, frame, policy) do
    LogEmit.emit(:context, :continuity, :done, %{
      turn_id: frame.turn_id,
      source_type: "continuity",
      chapter_count: length(previous),
      summary_window: policy.summary_window,
      assembly_policy_id: policy.policy_id
    })

    [
      if(current,
        do:
          "## 本章摘要（派生参考；不能证明覆盖省略正文或当前完整版本）\n" <>
            Jason.encode!(current)
      ),
      if(previous != [],
        do:
          "## 前文各章摘要（派生连续性参考，不是已读正文或作者既定事实）\n" <>
            Jason.encode!(previous)
      )
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("\n\n")
  end

  defp prose_writing_action?(action) do
    (action[:target_ref] || action[:capability_name]) == "prose_writing"
  end

  # CA03：调用点能力名（携带登记表的门面键）。
  defp capability_name(action),
    do: to_string(action[:target_ref] || action[:capability_name] || "")

  defp emit_carry(frame, capability, entries, coverage) do
    report = CarryRegistry.carry_report(capability, entries, coverage)

    LogEmit.emit(:context, :carry, :done, %{
      turn_id: frame.turn_id,
      capability: capability,
      carried: report.carried,
      gated: report.gated,
      empty: report.empty,
      unavailable: report.unavailable,
      not_read: report.not_read
    })
  end

  # VS-00F CP1：弧光账投影渲染（机械，不代笔）。STALLED 优先、按最近出场倒序，
  # 上限 6 条控预算；无 reader/无账面数据返回空串（诚实缺席，不伪造账本存在）。
  @progress_state_max_entries 6

  # VS-00F 账面投影（progress_state_packet 传输载体）：文案按 action 在此渲染
  # 完成，provider 侧只做原样嵌入。prose=出场角色弧光+反泄漏约束（Q2/Q3 修向）；
  # plot_outline=五账规划摘要+延续性要求（CP4a：治增量规划与前文脱节的根）。
  defp progress_state_section(frame, action, {:ok, entries}) when is_list(entries) do
    {section, direct, aggregate} =
      cond do
        prose_writing_action?(action) ->
          prose_progress_projection(entries)

        plot_outline_action?(action) ->
          planning_ledger_projection(entries)

        true ->
          {"", [], []}
      end

    # ADR-0018 观测性：账面投影进入创作请求的事实（外部验收与运维据此归因；
    # 空账面不发——诚实缺席不制造噪声）。
    if section != "" do
      LogEmit.emit(:context, :progress_state, :done, %{
        turn_id: frame.turn_id,
        entry_count: section |> String.split("\n") |> length()
      })
    end

    coverage =
      if entries == [], do: nil, else: ledger_projection_coverage(entries, direct, aggregate)

    {section, coverage}
  end

  defp progress_state_section(_frame, _action, _reader), do: {"", nil}

  # These versions are the basis of the rendered projection, not separately
  # supplied ledger objects and not all rows that happened to be read.
  defp ledger_projection_coverage(entries, direct, aggregate) do
    versions = ledger_versions(direct)
    aggregate_versions = ledger_versions(aggregate)

    %{
      "status" => "partial",
      "returned" => length(direct) + length(aggregate),
      "total" => length(entries),
      "versions" => versions,
      "aggregate_versions" => aggregate_versions,
      "version_status" =>
        if(
          map_size(versions) == length(direct) and
            map_size(aggregate_versions) == length(aggregate),
          do: "known",
          else: "unavailable"
        )
    }
  end

  defp ledger_versions(rows) do
    for %{ledger: ledger, subject_ref: subject_ref, revision: revision} <- rows,
        is_binary(ledger) and is_binary(subject_ref) and is_integer(revision) and revision > 0,
        into: %{},
        do: {"ledger:#{ledger}:#{subject_ref}", revision}
  end

  # B64：Why/trace 同源留痕——本轮是否按明确目标章过滤事实、目标章身份。
  # 不记录事实正文（trace 只做来源与适用性留痕，正文仍在请求/候选材料里）。
  defp memory_window_meta(action, memory_reader, resolved_chapter_ref, resolved_chapter) do
    if CarryRegistry.carries?(:creative_facts, capability_name(action)) do
      chapter_id = memory_chapter_id(resolved_chapter_ref)

      %{
        target_chapter_ref: resolved_chapter_ref,
        target_chapter: resolved_chapter,
        applied: is_function(memory_reader, 2) and is_binary(chapter_id),
        position: if(is_binary(chapter_id), do: "explicit_target", else: "unknown_or_no_target")
      }
    end
  end

  # B64：把本轮已解析的目标章 ref 传给事实读端口；/1 兼容旧注入（测试/无目标场景）。
  defp read_creative_facts(reader, work_id, chapter_ref) when is_function(reader, 2) do
    case memory_chapter_id(chapter_ref) do
      nil -> reader.(work_id, [])
      chapter_id -> reader.(work_id, at_chapter_id: chapter_id)
    end
  end

  defp read_creative_facts(reader, work_id, _chapter_ref), do: reader.(work_id)

  # resolved_chapter_ref 的协议形态是 chapter:<uuid>（B25）；只把合法 UUID 传入读端口，
  # 其它/未知 ref 不伪装目标，保持“未知不约束”。
  defp memory_chapter_id(ref) when is_binary(ref) do
    candidate = String.replace_prefix(ref, "chapter:", "")

    if Regex.match?(
         ~r/^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/,
         candidate
       ) do
      candidate
    end
  end

  defp memory_chapter_id(_ref), do: nil

  # CA02（VS-00C §3.1 L3b/L4 最小形态）：确认记忆机械分组注入。仅 prose_writing；
  # memory_reader 未注入或无确认记忆时诚实缺席（06 §5.0）。每组按策略
  # facts_group_limit 截断（组内已按更新时间倒序），标题字串避开 stub/slice_verify
  # 内容级锚点（现有角色/作品章节/已采纳章节/目标情绪/已采纳正文）。
  @fact_content_clip 200
  @creative_fact_groups [
    {:foreshadowing, "伏笔与情节事实"},
    {:world_rules, "世界规则与约束"},
    {:current_states, "人物当前状态"},
    {:character_profiles, "人物档案演化"},
    {:relationships, "人物关系"}
  ]

  defp creative_memory_sections(frame, action, resolved_chapter_ref, context, memory_reader) do
    carries? = CarryRegistry.carries?(:creative_facts, capability_name(action))

    cond do
      not carries? ->
        %{
          facts: "",
          style: "",
          facts_truncated?: false,
          style_truncated?: false,
          coverage: %{}
        }

      is_function(memory_reader, 1) or is_function(memory_reader, 2) ->
        result = current_memory_facts(memory_reader, frame.workspace_id, resolved_chapter_ref)
        limit = DialogueContext.policy(context).facts_group_limit
        sections = memory_sections_for_result(result, limit)
        emit_memory_sections(frame, sections)
        sections

      true ->
        empty_memory_sections("not_read")
    end
  end

  defp memory_sections_for_result({:ok, facts}, limit) do
    fact_items = Enum.flat_map(@creative_fact_groups, fn {key, _} -> Map.get(facts, key, []) end)
    style_items = Map.get(facts, :style, [])
    facts_truncated? = facts_truncated?(facts, limit)
    style_truncated? = length(style_items) > limit or Enum.any?(style_items, &fact_clipped?/1)

    %{
      facts: render_creative_facts(facts, limit),
      style: render_style_guide(style_items, limit),
      facts_truncated?: facts_truncated?,
      style_truncated?: style_truncated?,
      coverage: %{
        "creative_facts" =>
          memory_coverage(
            fact_items,
            Enum.flat_map(@creative_fact_groups, fn {key, _} ->
              Enum.take(Map.get(facts, key, []), limit)
            end),
            facts_truncated?
          ),
        "style_guide" =>
          memory_coverage(style_items, Enum.take(style_items, limit), style_truncated?)
      }
    }
  end

  defp memory_sections_for_result(:unavailable, _limit), do: empty_memory_sections("unavailable")

  # ADR-0018：仅实际供应的非空事实/风格段产生进入创作请求的日志。
  defp emit_memory_sections(frame, sections) do
    if sections.facts != "" or sections.style != "" do
      LogEmit.emit(:context, :creative_facts, :done, %{
        turn_id: frame.turn_id,
        fact_lines: count_bullet_lines(sections.facts),
        style_lines: count_bullet_lines(sections.style)
      })
    end
  end

  defp facts_truncated?(facts, limit) do
    Enum.any?(@creative_fact_groups, fn {key, _label} ->
      items = Map.get(facts, key, [])
      length(items) > limit or Enum.any?(items, &fact_clipped?/1)
    end)
  end

  defp current_memory_facts(reader, work_id, ref) do
    keys = Enum.map(@creative_fact_groups, &elem(&1, 0)) ++ [:style]

    case read_creative_facts(reader, work_id, ref) do
      facts when is_map(facts) ->
        if Enum.all?(keys, &valid_memory_fact_group?(Map.get(facts, &1, []), work_id)),
          do: {:ok, facts},
          else: :unavailable

      _ ->
        :unavailable
    end
  rescue
    _ -> :unavailable
  catch
    _, _ -> :unavailable
  end

  defp valid_memory_fact_group?(items, work_id) when is_list(items),
    do: Enum.all?(items, &valid_memory_fact?(&1, work_id))

  defp valid_memory_fact_group?(_items, _work_id), do: false

  defp valid_memory_fact?(item, work_id) when is_map(item) do
    Map.get(item, :work_id) in [nil, work_id] and
      Enum.all?([:summary, :content], &(is_nil(item[&1]) or is_binary(item[&1])))
  end

  defp valid_memory_fact?(_item, _work_id), do: false

  defp empty_memory_sections(status) do
    %{
      facts: "",
      style: "",
      facts_truncated?: false,
      style_truncated?: false,
      coverage: %{
        "creative_facts" => %{"status" => status},
        "style_guide" => %{"status" => status}
      }
    }
  end

  defp memory_coverage(all, supplied, truncated?) do
    versions =
      for %{id: id, version: version} <- supplied,
          is_binary(id) and is_integer(version) and version > 0,
          into: %{},
          do: {"memory:#{id}", version}

    %{
      "status" => if(truncated?, do: "partial", else: "complete"),
      "returned" => length(supplied),
      "total" => length(all),
      "versions" => versions,
      "version_status" =>
        if(map_size(versions) == length(supplied), do: "known", else: "unavailable")
    }
  end

  defp fact_clipped?(item),
    do: String.length(trimmed(Map.get(item, :content))) > @fact_content_clip

  defp render_creative_facts(facts, limit) do
    blocks =
      Enum.flat_map(@creative_fact_groups, fn {key, label} ->
        case facts |> Map.get(key, []) |> Enum.take(limit) do
          [] -> []
          items -> ["#{label}：\n" <> Enum.map_join(items, "\n", &fact_line/1)]
        end
      end)

    case blocks do
      [] -> ""
      blocks -> "## 作品事实（作者已确认，写作必须保持一致）\n" <> Enum.join(blocks, "\n")
    end
  end

  defp render_style_guide(style_items, limit) do
    case Enum.take(style_items, limit) do
      [] ->
        ""

      items ->
        "## 写作风格与作者偏好（作者已确认，写作遵循）\n" <>
          Enum.map_join(items, "\n", &fact_line/1)
    end
  end

  # 条目行：summary 为压缩主句，content 兜底并裁剪（记忆正文可能很长，事实段是
  # 提示不是档案，细节经探索面按需取）。

  defp fact_line(item) do
    summary = trimmed(Map.get(item, :summary))
    content = clip_chars(trimmed(Map.get(item, :content)), @fact_content_clip)

    cond do
      summary != "" and content != "" and summary != content -> "- #{summary}：#{content}"
      summary != "" -> "- #{summary}"
      true -> "- #{content}"
    end
  end

  defp trimmed(nil), do: ""
  defp trimmed(value) when is_binary(value), do: String.trim(value)

  defp clip_chars(text, max) do
    if String.length(text) > max, do: String.slice(text, 0, max) <> "……", else: text
  end

  defp count_bullet_lines(text) do
    text |> String.split("\n") |> Enum.count(&String.starts_with?(&1, "- "))
  end

  # evaluator 事实基线（31 §6.12 🟡 门补输入）：与 writer 同源的事实+风格文本。
  defp facts_context_text(facts, style) do
    case [facts, style] |> Enum.reject(&blank?/1) |> Enum.join("\n\n") do
      "" -> nil
      text -> text
    end
  end

  defp plot_outline_action?(action) do
    (action[:target_ref] || action[:capability_name]) == "plot_outline"
  end

  # VS-00G / CA04：正文与规划共用已写进度及收官守则，正文向不含分卷规划指令。
  # R08：与使命供给同口径，只计结构化事实中确有正文的章；标题和计划章不证明已写。
  # 无 target_length 时空段（诚实缺席，R6 负债催办）。
  defp work_skeleton_section(action, context, volume_scope) do
    if CarryRegistry.carries?(:work_skeleton, capability_name(action)) do
      snapshot = work_skeleton_snapshot(context)
      written = work_skeleton_written_count(context)

      if prose_writing_action?(action) do
        NovelDomain.WorkSkeleton.render_for_prose(snapshot, written)
      else
        NovelDomain.WorkSkeleton.render(snapshot, written, volume_scope)
      end
    else
      ""
    end
  end

  # B11A CP3：本轮规划范围只在 plot_outline 动作上生效（judgment/其它步骤即使 carry 了
  # 同一 run 的 scope 也不注入），scope 非法/nil → nil（走既有分卷指令）。
  defp planning_volume_scope(action, input) do
    if plot_outline_action?(action) do
      input
      |> Map.get(:volume_scope, Map.get(input, "volume_scope"))
      |> NovelDomain.VolumeScope.normalize()
    end
  end

  defp work_skeleton_snapshot(%DialogueContext{current_work_snapshot: snapshot})
       when is_map(snapshot),
       do: snapshot

  defp work_skeleton_snapshot(_context), do: %{}

  defp work_skeleton_written_count(%DialogueContext{structured_chapters: chapters})
       when is_list(chapters),
       do: Enum.count(chapters, &(Map.get(&1, :has_prose) == true))

  defp work_skeleton_written_count(_context), do: 0

  # B11A CP4（VS-00J §4 消费面 2/3）：当前卷解析——写作轮用目标章所在卷；规划轮用
  # structured_chapters 中章序最大者的卷（即"接下来要写的那一卷"）。返回
  # %{volume_id, volume_seq, volume_title, volume_blueprint, written, total}；无卷信息 → nil。
  # 纯函数（无 I/O）：卷信息由 workspace_context 的 structured chapter additive keys 提供。
  # `@doc false` 公开供复用/单测（同 resolve_target_chapter 先例），不属于稳定对外契约。
  @doc false
  @spec current_volume_context(DialogueContext.t() | nil, String.t() | nil) ::
          %{
            volume_id: String.t() | nil,
            volume_seq: pos_integer() | nil,
            volume_title: String.t(),
            volume_blueprint: map() | nil,
            written: non_neg_integer(),
            total: non_neg_integer()
          }
          | nil
  def current_volume_context(%DialogueContext{} = context, resolved_chapter) do
    chapters = context.structured_chapters || []
    current = current_volume_chapter(chapters, resolved_chapter)

    cond do
      is_nil(current) ->
        nil

      not valid_volume_title?(Map.get(current, :volume_title)) ->
        nil

      true ->
        volume_chapters = Enum.filter(chapters, &same_volume?(&1, current))

        %{
          volume_id: Map.get(current, :volume_id),
          volume_seq: Map.get(current, :volume_seq),
          volume_title: Map.get(current, :volume_title),
          volume_blueprint: Map.get(current, :volume_blueprint),
          written: Enum.count(volume_chapters, &(Map.get(&1, :has_prose) == true)),
          total: length(volume_chapters)
        }
    end
  end

  def current_volume_context(_context, _resolved_chapter), do: nil

  defp current_volume_chapter(chapters, "chapter:" <> id) when is_list(chapters),
    do: Enum.find(chapters, &(map_value(&1, :id) == id))

  defp current_volume_chapter(chapters, resolved_chapter)
       when is_list(chapters) and is_binary(resolved_chapter) and resolved_chapter != "" do
    case Enum.find(chapters, &(Map.get(&1, :title) == resolved_chapter)) do
      %{volume_title: title} = chapter when is_binary(title) and title != "" ->
        chapter

      _ ->
        latest_volume_chapter(chapters)
    end
  end

  defp current_volume_chapter(chapters, _resolved_chapter) when is_list(chapters),
    do: latest_volume_chapter(chapters)

  defp current_volume_chapter(_chapters, _resolved_chapter), do: nil

  # 章序最大者（列表本已按卷/章顺序，仍显式取 max(seq) 防上游乱序）。
  defp latest_volume_chapter([]), do: nil

  defp latest_volume_chapter(chapters) do
    Enum.max_by(chapters, fn chapter -> Map.get(chapter, :seq) || 0 end)
  end

  defp same_volume?(chapter, current) do
    case Map.get(current, :volume_id) do
      volume_id when is_binary(volume_id) ->
        Map.get(chapter, :volume_id) == volume_id

      _ ->
        Map.get(chapter, :volume_seq) == Map.get(current, :volume_seq) and
          Map.get(chapter, :volume_title) == Map.get(current, :volume_title)
    end
  end

  defp valid_volume_title?(title), do: is_binary(title) and String.trim(title) != ""

  defp current_volume_ref(context, resolved_chapter) do
    case current_volume_context(context, resolved_chapter) do
      %{volume_id: volume_id} -> volume_id
      nil -> nil
    end
  end

  # B11A CP4（VS-00J §4 消费面 2）/ CP5（§4 item5）：当前卷蓝图段 + 卷级收束守则。
  # 只走 carry 登记表门（唯一门）；无卷/无蓝图时返回 ""（I-VOL-4：不改变既有 prompt 字节）。
  # CP5 裁决：卷级收束只在卷有设计态蓝图时注入——无蓝图时与 CP4 输出逐字节一致；
  # 全书收束守则优先（I-VOL-7），故全书进度达阈值时卷级文本为空（不重复/不矛盾）。
  defp current_volume_blueprint_section(action, context, resolved_chapter) do
    if CarryRegistry.carries?(:current_volume_blueprint, capability_name(action)) do
      case current_volume_context(context, resolved_chapter) do
        %{
          volume_title: title,
          volume_blueprint: blueprint,
          written: written,
          total: total
        } = volume ->
          blueprint_section =
            NovelDomain.WorkSkeleton.volume_blueprint_section(title, blueprint, %{
              written: written,
              total: total
            })

          append_volume_closure(blueprint_section, context, volume)

        nil ->
          ""
      end
    else
      ""
    end
  end

  # 卷级收束守则追加（B11A CP5）：同一段内、空行分隔；空指令逐字节返回 CP4 原段。
  defp append_volume_closure("", _context, _volume), do: ""

  defp append_volume_closure(section, context, volume) do
    directive =
      NovelDomain.WorkSkeleton.volume_closure_directive(
        %{
          volume_title: Map.get(volume, :volume_title),
          written: Map.get(volume, :written),
          total: Map.get(volume, :total)
        },
        book_progress_percent(context)
      )

    if directive == "", do: section, else: section <> "\n\n" <> directive
  end

  # 全书进度百分比：复用既有 `WorkSkeleton.progress/2` 口径（target_length + 已写章数估算），
  # 不另造阈值/公式；骨架未立（无 target_length）→ nil（卷级守则按「未知」处理，不抑制）。
  defp book_progress_percent(context) do
    snapshot = work_skeleton_snapshot(context)
    written = work_skeleton_written_count(context)

    case NovelDomain.WorkSkeleton.progress(snapshot, written) do
      %{percent: percent} -> percent
      nil -> nil
    end
  end

  @doc false
  def prose_progress_text(entries), do: elem(prose_progress_projection(entries), 0)

  defp prose_progress_projection(entries) do
    arc =
      entries
      |> Enum.filter(&(&1.ledger == "arc"))
      |> Enum.sort_by(&progress_entry_rank/1)
      |> Enum.take(@progress_state_max_entries)

    arc_lines = Enum.map_join(arc, "\n", &progress_entry_line/1)
    {foreshadow_text, dated, undated} = prose_foreshadow_block(entries)
    {secrecy_text, secrets} = prose_secrecy_block(entries)

    blocks =
      [
        if(arc_lines != "",
          do: "作品脉络（相关角色近期弧光，供保持人物连续性参考）：\n#{arc_lines}"
        ),
        foreshadow_text,
        secrecy_text
      ]
      |> Enum.reject(&is_nil/1)

    text =
      if blocks == [] do
        ""
      else
        Enum.join(blocks, "\n") <>
          "\n注意：本段仅为背景参照。不得在正文中引用本段的状态词、编号或章号；角色是否出场由情节需要决定。"
      end

    {text, arc ++ dated ++ secrets, undated}
  end

  # VS00F 刀④（携带按预期相关性）：有到期预期（chapter/volume 型）的未回收伏笔
  # 按预期临近排序逐条列出；whole_book/未定预期型不逐条打扰，仅计数行。
  defp prose_foreshadow_block(entries) do
    hidden =
      Enum.filter(
        entries,
        &(&1.ledger == "information" and &1.status == "HIDDEN" and
            String.starts_with?(to_string(&1.subject_ref), "foreshadow_"))
      )

    {dated, undated} = Enum.split_with(hidden, &foreshadow_expectation(&1))

    dated =
      dated
      |> Enum.sort_by(fn entry -> elem(foreshadow_expectation(entry), 1) end)
      |> Enum.take(3)

    dated_lines =
      Enum.map(dated, fn entry ->
        {kind, seq} = foreshadow_expectation(entry)
        expectation = if kind == "chapter", do: "预期第#{seq}章回收", else: "预期第#{seq}卷内回收"
        "- #{entry.subject_label}（#{expectation}）"
      end)

    count_line =
      if undated != [], do: "- 另有 #{length(undated)} 条长线伏笔未回收（贯穿全书/未定预期）"

    lines = dated_lines ++ List.wrap(count_line)

    text = if lines == [], do: nil, else: "未回收伏笔（按预期临近排序，随情节自然推进）：\n" <> Enum.join(lines, "\n")
    {text, dated, undated}
  end

  defp foreshadow_expectation(entry) do
    case (entry.payload || %{})["planned_reveal"] do
      %{"kind" => kind, "seq" => seq} when kind in ["chapter", "volume"] and is_integer(seq) ->
        {kind, seq}

      _ ->
        nil
    end
  end

  # VS00F 刀④（R4 泄露的事前预防）：HIDDEN 的章计划信息条目=尚未写作的章的
  # 计划信息，正文不得提前揭示（机械构造禁写清单，与事后 R4 检测成对）。
  defp prose_secrecy_block(entries) do
    selected =
      entries
      |> Enum.filter(
        &(&1.ledger == "information" and &1.status == "HIDDEN" and
            String.starts_with?(to_string(&1.subject_ref), "plan_info_"))
      )
      |> Enum.sort_by(&((&1.payload || %{})["planned_reveal_seq"] || 0))
      |> Enum.take(3)

    lines =
      Enum.map(selected, fn entry ->
        seq = (entry.payload || %{})["planned_reveal_seq"]
        fact = (entry.payload || %{})["fact"]
        "- 第#{seq}章前保密：#{fact}"
      end)

    text = if lines == [], do: nil, else: "后续章节计划信息（正文不得提前揭示）：\n" <> Enum.join(lines, "\n")
    {text, selected}
  end

  # CP4a：规划消费账面——弧光/主线/承诺/情绪的机械摘要 + 延续性要求。
  @doc false
  def planning_ledger_digest(entries), do: elem(planning_ledger_projection(entries), 0)

  defp planning_ledger_projection(entries) do
    {arc_lines, arc} = arc_digest_lines(entries)
    {conflict_lines, conflicts} = conflict_digest_lines(entries)
    {promise_lines, promises} = promise_digest_lines(entries)
    {emotion_lines, emotions} = emotion_digest_lines(entries)
    {information_lines, information} = information_digest_lines(entries)
    lines = arc_lines ++ conflict_lines ++ promise_lines ++ emotion_lines ++ information_lines

    text =
      if lines == [] do
        ""
      else
        "作品脉络摘要（规划参照）：\n#{Enum.join(lines, "\n")}\n" <>
          "规划要求：延续上述未完成弧光与主线，停滞角色需给出回归或明确退场安排；" <>
          "除非作者明示转向，不引入取代现有主角团的新主导角色，保持类型承诺的题材元素在场。"
      end

    {text, arc ++ conflicts ++ promises, emotions ++ information}
  end

  defp arc_digest_lines(entries) do
    arc = Enum.filter(entries, &(&1.ledger == "arc"))
    stalled = Enum.filter(arc, &(&1.status == "STALLED"))
    on_track = Enum.filter(arc, &(&1.status == "ON_TRACK"))

    lines =
      Enum.reject(
        [
          if(stalled != [], do: "- 弧光停滞待处理：#{Enum.map_join(stalled, "、", & &1.subject_label)}"),
          if(on_track != [], do: "- 弧光推进中：#{Enum.map_join(on_track, "、", & &1.subject_label)}")
        ],
        &is_nil/1
      )

    {lines, stalled ++ on_track}
  end

  defp conflict_digest_lines(entries) do
    case Enum.find(entries, &(&1.ledger == "conflict" and &1.subject_ref == "main")) do
      nil ->
        {[], []}

      main ->
        seq = Map.get(main.payload || %{}, "last_advanced_seq") || "?"
        {["- 主线：#{main.status}，最近推进第#{seq}章"], [main]}
    end
  end

  defp promise_digest_lines(entries) do
    case Enum.find(entries, &(&1.ledger == "promise" and &1.subject_ref == "genre")) do
      nil -> {[], []}
      promise -> {["- #{promise.subject_label}：#{promise.status}"], [promise]}
    end
  end

  defp emotion_digest_lines(entries) do
    case Enum.filter(entries, &(&1.ledger == "emotion_curve")) do
      [] ->
        {[], []}

      emotion ->
        counts = Enum.frequencies_by(emotion, & &1.status)

        {[
           "- 情绪曲线：符合#{counts["MATCHED"] || 0}/偏差#{counts["DEVIATED"] || 0}/无设计#{counts["UNPLANNED"] || 0}"
         ], emotion}
    end
  end

  # VS00F 刀④：规划侧信息账摘要——未回收伏笔计数与最近到期预期（规划该给回收留位）。
  defp information_digest_lines(entries) do
    hidden =
      Enum.filter(
        entries,
        &(&1.ledger == "information" and &1.status == "HIDDEN" and
            String.starts_with?(to_string(&1.subject_ref), "foreshadow_"))
      )

    if hidden == [] do
      {[], []}
    else
      nearest =
        hidden
        |> Enum.map(&foreshadow_expectation/1)
        |> Enum.reject(&is_nil/1)
        |> Enum.sort_by(&elem(&1, 1))
        |> List.first()

      nearest_part =
        case nearest do
          {"chapter", seq} -> "，最近预期第#{seq}章回收"
          {"volume", seq} -> "，最近预期第#{seq}卷内回收"
          nil -> ""
        end

      {["- 未回收伏笔 #{length(hidden)} 条#{nearest_part}"], hidden}
    end
  end

  defp progress_entry_rank(entry) do
    stalled_rank = if entry.status == "STALLED", do: 0, else: 1
    seq = Map.get(entry.payload || %{}, "last_seen_seq") || 0
    {stalled_rank, -seq}
  end

  defp progress_entry_line(entry) do
    seen = Map.get(entry.payload || %{}, "last_seen_seq")
    seen_text = if is_integer(seen), do: "最近出场第#{seen}章", else: "尚无出场记录"
    "- #{entry.subject_label}：#{status_label(entry.status)}，#{seen_text}"
  end

  defp status_label(@arc_on_track), do: "弧光推进中"
  defp status_label(@arc_stalled), do: "已多章未出场"
  defp status_label(@arc_drifted), do: "已确认偏离设计"
  defp status_label(@arc_resumed), do: "裁决后回归"
  defp status_label(@arc_completed), do: "弧光已完成"
  defp status_label(@arc_retired), do: "已退场"
  defp status_label(other), do: other

  # I-c（AU09 角色主档案）：从 Character 主档案读现有角色，注入创作/角色设计上下文。
  # 仅对会用到角色的能力注入：character_design（设计新角色看现有阵容）、prose_writing（写作保持一致）。
  defp existing_characters_section(frame, action, characters) do
    if CarryRegistry.carries?(:character_roster, capability_name(action)),
      do: build_characters_section(characters, frame),
      else: ""
  end

  # VS-00G CP1：承重事实完备性判定 + 缺席守则注入（机械准备）。按能力 manifest 对
  # 现状快照逐项查缺；required 缺席且有守则 → 注入缺席守则文本。design_missing 留痕
  # 供负债规则消费（CP2）。仅对 manifest 登记的能力生效（未登记能力空段）。
  defp absence_directives_section(frame, action, roster_read, assumption_reader) do
    capability = to_string(action[:target_ref] || action[:capability_name] || "")

    case NovelDomain.CapabilityFactManifest.facts(capability) do
      [] ->
        ""

      _facts ->
        assumptions = active_assumption_characters(frame, assumption_reader)
        roster = ContextAssembler.list_source_rows(roster_read) ++ assumptions

        # Only a successful empty dossier can authorize the vacuum directive.
        snapshot =
          case roster_read do
            {:ok, _} -> %{roster: roster}
            :not_read -> %{roster: assumptions, roster_status: :not_read}
            :unavailable -> %{roster: assumptions, roster_status: :unavailable}
          end

        missing = NovelDomain.CapabilityFactManifest.evaluate_presence(capability, snapshot)
        emit_fact_completeness(frame, capability, missing, length(assumptions))
        NovelDomain.AbsenceDirective.render(missing) <> assumption_section(assumptions)
    end
  end

  # CP5c：激活假定读取（失败降级空列表——注入通道诚实缺席，不阻断创作调用）。
  defp active_assumption_characters(frame, reader) when is_function(reader, 1) do
    frame.workspace_id
    |> reader.()
    |> Enum.filter(&NovelDomain.WorkingAssumption.active?/1)
    |> Enum.map(fn character ->
      %{
        name: Map.get(character, :name),
        narrative_role: Map.get(character, :narrative_role),
        summary: Map.get(character, :summary)
      }
    end)
  rescue
    _error -> []
  catch
    _kind, _reason -> []
  end

  defp active_assumption_characters(_frame, _reader), do: []

  # CP5c 防护①：【暂定】标注段——模型可参考但明知未确认；作者侧同文案有裁决入口。
  defp assumption_section([]), do: ""

  defp assumption_section(assumptions) do
    lines =
      Enum.map_join(assumptions, "\n", fn assumption ->
        role_label =
          case assumption.narrative_role do
            "PROTAGONIST" -> "主角"
            _ -> "角色"
          end

        content =
          [
            "#{role_label}：#{assumption.name}",
            case to_string(assumption.summary || "") do
              "" -> nil
              summary -> summary
            end
          ]
          |> Enum.reject(&is_nil/1)
          |> Enum.join("——")

        "- " <> NovelDomain.WorkingAssumption.annotate(content, "设定盘点")
      end)

    "\n\n暂定设定（作者尚未确认，按此暂用，不得当作已定案设定展开重大转折）：\n" <> lines
  end

  defp emit_fact_completeness(_frame, _capability, [], 0), do: :ok

  defp emit_fact_completeness(frame, capability, missing, assumption_count) do
    LogEmit.emit(:context, :fact_completeness, :done, %{
      turn_id: frame.turn_id,
      capability: capability,
      design_missing: Enum.map(missing, &to_string(&1.element)),
      required_missing: missing |> Enum.filter(&(&1.tier == :required)) |> length(),
      assumption_active: assumption_count
    })
  end

  defp read_character_roster(frame, action, characters) do
    if CarryRegistry.carries?(:roster_payload, capability_name(action)) do
      LogEmit.emit(:context, :characters, :done, %{
        turn_id: frame.turn_id,
        source_type: "character_dossier",
        character_count: length(characters)
      })

      characters
    else
      []
    end
  end

  # CA01（Order 7 刀二·ⓐ）：plot_outline 纳入角色阵容注入——M2 扩章批凭空发明
  # 接管主角团新角色的机制原因就是规划工具看不见现有 cast。
  defp build_characters_section([], _frame), do: ""

  defp build_characters_section(characters, frame) when is_list(characters) do
    LogEmit.emit(:context, :characters, :done, %{
      turn_id: frame.turn_id,
      source_type: "character_dossier",
      character_count: length(characters)
    })

    body = Enum.map_join(characters, "\n", &character_roster_line/1)

    "## 现有角色（作品已确认角色主档案；设计新角色时避免重名/冲突并融入关系，写作时保持一致）\n" <>
      body
  end

  defp build_characters_section(_characters, _frame), do: ""

  defp character_roster_line(character) when is_map(character) do
    name = character |> Map.get(:name) |> to_string()
    descriptor = character_descriptor_suffix(character)
    summary = character_summary_suffix(Map.get(character, :summary))
    "- #{name}#{descriptor}#{summary}"
  end

  # 括号段 = 身份 + 别名（AU12 CP3 写作一致性）：模型必须知道「洛公子」就是
  # 「沈洛」，续写历史称呼时才不会把别名当新角色写。两者都缺则无括号段。
  defp character_descriptor_suffix(character) do
    role = Map.get(character, :role)
    aliases = Map.get(character, :aliases) || []

    parts =
      [
        if(is_binary(role) and role != "", do: role),
        if(is_list(aliases) and aliases != [], do: "别名：" <> Enum.join(aliases, "、"))
      ]
      |> Enum.reject(&is_nil/1)

    if parts == [], do: "", else: "（#{Enum.join(parts, "，")}）"
  end

  defp character_summary_suffix(summary) when is_binary(summary) do
    case String.trim(summary) do
      "" -> ""
      trimmed -> "：" <> trimmed
    end
  end

  defp character_summary_suffix(_summary), do: ""

  # CP3（G6/G1）：tool 侧独立 L2 结构对象。current_chapters 标题列表仍保留给 planner；
  # prose_writing 额外拿到目标章计划摘要、顺序和前后章位置。
  defp target_structure_section(frame, action, %DialogueContext{} = context, resolved_chapter) do
    if CarryRegistry.carries?(:target_structure, capability_name(action)) do
      context.structured_chapters
      |> structured_chapter_window(resolved_chapter)
      |> render_target_structure_section(frame, DialogueContext.policy(context))
    else
      ""
    end
  end

  defp target_structure_section(_frame, _action, _context, _resolved_chapter), do: ""

  # VS-00E CP1：仅 prose_writing 路径，从目标章方向 + 读者效果确定性投影出场级执行简述。
  # 章窗口与 target_structure_section 同源（context.structured_chapters）。
  defp prose_execution_brief(
         frame,
         action,
         %DialogueContext{} = context,
         resolved_chapter,
         chapter_mission
       ) do
    if prose_writing_action?(action) do
      window = structured_chapter_window(context.structured_chapters, resolved_chapter)
      current = window && Map.get(window, :current)

      direction =
        current && current |> Map.get(:plan_direction) |> ChapterPlanDirection.from_storage()

      reader_effect = ReaderEffectBrief.from_plan_direction(direction)

      packet =
        %{
          chapter_direction: direction,
          reader_effect_brief: reader_effect,
          chapter: current_chapter_map(current),
          source_turn_ref: frame.turn_id,
          chapter_mission: chapter_mission
        }
        |> CreativeDecisionPacketBuilder.build()

      {brief, meta} = ProseExecutionBriefBuilder.build(packet)

      {brief,
       Map.merge(meta, %{
         decision_packet: packet,
         decision_packet_ref: "cdp_#{frame.turn_id}"
       })}
    end
  end

  defp prose_execution_brief(
         _frame,
         _action,
         _context,
         _resolved_chapter,
         _mission
       ),
       do: nil

  defp chapter_mission_ref(mission), do: ChapterMission.ref(mission)

  # WR02：规划前推理结论渲染（仅 plot_outline 路径；降级/缺席为 nil，prompt 不变）。
  defp render_planning_mission(action, mission) do
    if plot_outline_action?(action) do
      case ChapterMission.to_prompt_lines(mission, "本轮规划使命") do
        [] -> nil
        lines -> Enum.join(["## 本轮规划使命（写前推理，按账面与进度）" | lines], "\n")
      end
    end
  end

  # WR01b：作者可见 trace 带一句使命原文（author-safe 文本，非 ref），why 面板据此说明
  # 「这一章按什么使命写的」。降级/缺席为 nil。
  defp chapter_mission_statement(mission) do
    case ChapterMission.from_map(mission) do
      %ChapterMission{degraded: false, statement: statement} when is_binary(statement) ->
        statement

      _ ->
        nil
    end
  end

  # WR01c：why 面板的结构化使命 payload（author-safe：一句使命 + 逐条 + 依据标签，
  # 不带 provider ref / dropped 细节）。缺席/降级为 nil，trace 不出现该键。
  defp mission_payload(mission) do
    case ChapterMission.from_map(mission) do
      %ChapterMission{degraded: false} = m ->
        if ChapterMission.present?(m), do: mission_payload_map(m)

      _ ->
        nil
    end
  end

  defp mission_payload_map(m) do
    %{
      "statement" => m.statement,
      "status" => m.status,
      "source" => m.source,
      "must_advance" => Enum.map(m.must_advance, &mission_item_payload/1),
      "must_avoid" => Enum.map(m.must_avoid, &mission_item_payload/1)
    }
    |> Enum.reject(fn {_k, v} -> is_nil(v) end)
    |> Map.new()
  end

  defp mission_item_payload(item) do
    %{
      "text" => mission_item_field(item, "text"),
      "basis_label" => mission_item_field(item, "basis_label")
    }
    |> Enum.reject(fn {_k, v} -> v in [nil, ""] end)
    |> Map.new()
  end

  defp mission_item_field(item, key) when is_map(item),
    do: Map.get(item, key) || Map.get(item, String.to_existing_atom(key))

  defp mission_item_field(_item, _key), do: nil

  defp current_chapter_map(current) when is_map(current) do
    %{
      "id" => Map.get(current, :id),
      "title" => Map.get(current, :title),
      "seq" => Map.get(current, :seq),
      "summary" => Map.get(current, :summary)
    }
  end

  defp current_chapter_map(_current), do: %{}

  defp render_execution_brief({brief, _meta}), do: ProseExecutionBrief.to_prompt_section(brief)
  defp render_execution_brief(_), do: nil

  defp execution_brief_ref({brief, _meta}), do: ProseExecutionBrief.ref(brief)
  defp execution_brief_ref(_), do: nil

  defp decision_packet({_, %{decision_packet: packet}}) when is_map(packet), do: packet
  defp decision_packet(_), do: nil

  defp decision_packet_ref({_, %{decision_packet_ref: ref}}) when is_binary(ref), do: ref
  defp decision_packet_ref(_), do: nil

  defp emit_execution_brief(frame, {brief, meta}, mission_ref) do
    LogEmit.emit(:creative_decision_packet, :built, :done, %{turn_id: frame.turn_id})

    LogEmit.emit(:prose_execution_brief, :built, :done, %{
      turn_id: frame.turn_id,
      brief_ref: ProseExecutionBrief.ref(brief),
      scene_unit_count: length(brief.scene_units),
      # B11C CP1 §3.6：实际出现的场级结构字段名（规范顺序），供真实页面验收与线上
      # 排障读取；不记录正文、不构成验收钩子（产品侧设计态可观测）。
      scene_field_coverage: ProseExecutionBrief.field_coverage(brief),
      degraded: meta.degraded,
      brief_source: meta.source,
      chapter_mission_ref: mission_ref
    })
  end

  defp emit_execution_brief(_frame, _brief_result, _mission_ref), do: :ok

  defp provider_execution(input), do: Map.get(input, :provider_execution)

  defp quality_provider_execution(input), do: Map.get(input, :quality_provider_execution)

  # Brief-specific projection; common quality delivery lives in ProseQualityDelivery.

  # B11D：把 brief 的场次清单（unit_id/scene_title）交给质量评估做合法场归因来源。
  defp quality_scene_units({%ProseExecutionBrief{} = brief, _meta}) do
    brief.scene_units
    |> Enum.with_index(1)
    |> Enum.map(fn {unit, index} ->
      %{
        "unit_id" => unit["unit_id"] || unit[:unit_id] || "scene_#{index}",
        "scene_title" => unit["scene_title"] || unit[:scene_title]
      }
    end)
  end

  defp quality_scene_units(_brief_result), do: []

  defp quality_pacing_context({_, %{decision_packet: packet}}) when is_map(packet) do
    direction =
      packet
      |> Map.get("chapter_direction")
      |> ChapterPlanDirection.to_storage()

    reader_effect =
      case Map.get(packet, "reader_effect_brief") do
        %ReaderEffectBrief{} = brief -> ReaderEffectBrief.to_storage(brief)
        _ -> nil
      end

    context =
      %{
        "chapter_direction" => direction,
        "reader_effect_brief" => reader_effect,
        "chapter" => Map.get(packet, "chapter", %{})
      }
      |> Enum.reject(fn {_key, value} -> value in [nil, %{}] end)
      |> Map.new()

    if map_size(context) == 0, do: nil, else: context
  end

  defp quality_pacing_context(_brief_result), do: nil

  defp writer_provider_call_ref(%ToolResult{output: %{items: items}}) when is_list(items) do
    Enum.find_value(items, fn item -> map_value(item, :provider_call_ref) end)
  end

  defp writer_provider_call_ref(_tool_result), do: nil

  defp provider_call_budget(writer_execution, quality) do
    %{
      frame_planning: 0,
      micro_planning: 0,
      writer: provider_call_limit(writer_execution),
      evaluator: ProseQualityDelivery.evaluator_budget(quality),
      revision_writer: 0,
      step_planning: 0,
      final_synthesizer: 0
    }
  end

  # 本调用链的 Writer/评审都使用缺省交换选项；预算取同一执行 owner 的有效上限，
  # 实际消耗另从 session.provider_call_count 汇总为 execution_counts，不回填预算。
  defp provider_call_limit(provider_execution) do
    case Execution.result_fn(provider_execution) do
      result_fn when is_function(result_fn, 1) ->
        {:ok, limit} = NativeToolExchange.effective_limit(provider_execution)
        limit

      _ ->
        0
    end
  end

  defp map_value(map, key) when is_map(map) do
    Map.get(map, key) || Map.get(map, Atom.to_string(key))
  end

  defp map_value(_map, _key), do: nil

  defp structured_chapter_window(chapters, "chapter:" <> id) when is_list(chapters) do
    index = Enum.find_index(chapters, &(map_value(&1, :id) == id))

    if is_integer(index) do
      %{
        current: Enum.at(chapters, index),
        previous: if(index > 0, do: Enum.at(chapters, index - 1), else: nil),
        next: Enum.at(chapters, index + 1)
      }
    end
  end

  defp structured_chapter_window(_chapters, _target), do: nil

  defp render_target_structure_section(nil, _frame, _policy), do: ""

  defp render_target_structure_section(%{current: current} = window, frame, policy) do
    title = Map.get(current, :title, "")
    seq = Map.get(current, :seq)
    summary = Map.get(current, :summary, "")
    direction = current |> Map.get(:plan_direction) |> ChapterPlanDirection.from_storage()
    reader_effect = ReaderEffectBrief.from_plan_direction(direction)
    has_prose = Map.get(current, :has_prose, false)

    LogEmit.emit(:context, :structure, :done, %{
      turn_id: frame.turn_id,
      source_type: "structure",
      target_chapter: title,
      chapter_seq: seq,
      has_plan_summary: not blank?(summary),
      has_plan_direction: not is_nil(direction),
      has_reader_effect_brief: not is_nil(reader_effect),
      has_previous: not is_nil(window.previous),
      has_next: not is_nil(window.next),
      assembly_policy_id: policy.policy_id
    })

    emit_reader_effect(frame, title, reader_effect, policy)

    display_title = ChapterDisplay.display_title(current)
    ref = chapter_ref_from_id(Map.get(current, :id))

    [
      "## 目标章结构（写前设计态）",
      "- 目标章：#{display_title}#{seq_suffix(seq)}#{ref && " [chapter_ref=#{ref}]"}",
      direction_or_summary_lines(direction, summary),
      reader_effect_lines(reader_effect),
      "- 卷内位置：#{neighbor_label("上一章", window.previous)}；#{neighbor_label("下一章", window.next)}",
      "- 正文状态：#{if has_prose, do: "已有已采纳正文", else: "尚无已采纳正文"}"
    ]
    |> List.flatten()
    |> Enum.join("\n")
  end

  defp direction_or_summary_lines(nil, summary), do: ["- 计划摘要：#{summary_or_empty(summary)}"]

  defp direction_or_summary_lines(direction, summary) do
    [
      "- 章节设计方向",
      ChapterPlanDirection.prompt_lines(direction),
      if(blank?(summary), do: [], else: ["- 计划摘要：#{summary}"])
    ]
  end

  defp reader_effect_lines(reader_effect) do
    ["## 读者效果目标（写前约束）", ReaderEffectBrief.prompt_lines(reader_effect)]
  end

  defp emit_reader_effect(frame, title, reader_effect, policy) do
    storage = ReaderEffectBrief.to_storage(reader_effect) || %{}

    LogEmit.emit(:context, :reader_effect, :done, %{
      turn_id: frame.turn_id,
      source_type: "reader_effect",
      target_chapter: title,
      has_reader_effect_brief: not is_nil(reader_effect),
      intended_emotion_present: present?(storage["intended_emotion"]),
      hook_target_present: present?(storage["hook_target"]),
      payoff_or_promise_present: present?(storage["payoff_or_promise"]),
      suspense_boundary_present: present?(storage["suspense_boundary"]),
      risk_note_count: length(storage["web_serial_risk_notes"] || []),
      assembly_policy_id: policy.policy_id
    })
  end

  defp seq_suffix(seq) when is_integer(seq), do: "（seq=#{seq}）"
  defp seq_suffix(_seq), do: ""

  defp summary_or_empty(summary) when is_binary(summary) and summary != "", do: summary
  defp summary_or_empty(_summary), do: "（无计划摘要）"

  defp neighbor_label(label, %{title: title} = chapter) when is_binary(title) and title != "" do
    "#{label}=#{neighbor_title(chapter)}"
  end

  defp neighbor_label(label, _chapter), do: "#{label}=无"

  defp neighbor_title(chapter) do
    title = Map.get(chapter, :title, "")
    seq = Map.get(chapter, :seq)
    embedded = ChapterDisplay.title_number(title)

    if is_integer(seq) and is_integer(embedded) and embedded == seq do
      title
    else
      ChapterDisplay.core_title(title)
    end
  end

  defp prior_prose_section(_action, ""), do: ""

  # B27 CP3b：前文只作材料，不在材料标题里写操作指令——续写/重写/修订由
  # AuthoringTask.kind + AuthoringSemantics.operation_rules 选择，避免同 prompt 内
  # 基础续写句与重写/修订要求并置（审计 A F02/X1）。
  defp prior_prose_section(_action, prose) do
    "## 本章已采纳正文（写作基线材料，不是本轮指令；本轮操作范围由任务语义决定）\n" <> prose
  end

  defp action_summary(action) when is_map(action) do
    Map.get(action, :summary) || Map.get(action, "summary")
  end

  defp present?(value), do: is_binary(value) and String.trim(value) != ""

  defp blank?(value), do: not is_binary(value) or String.trim(value) == ""

  defp dispatch_tool_with_session(%ToolRequest{tool_name: tool_name} = req, result_fn, opts)
       when tool_name in @creative_tools do
    AuthorizedToolExecutor.execute_with_session(req, result_fn, opts)
  end

  defp dispatch_tool_with_session(%ToolRequest{} = req, _result_fn, opts) do
    AuthorizedToolExecutor.execute_with_session(req, nil, opts)
  end

  defp dispatch_authoring_task({:error, reason}, req, _execution, _input),
    do: {authoring_task_failed_result(req, reason), %{}, %{tool_calls: 0}}

  defp dispatch_authoring_task({:ok, _task}, req, execution, input) do
    opts =
      NovelApplication.AgentRunBudget.tool_execution_options(
        input,
        authoring_execution_options(req, input)
      )

    opts =
      case Map.fetch(input, :native_candidate) do
        {:ok, candidate} -> Keyword.put(opts, :native_candidate, candidate)
        :error -> opts
      end

    {result, session} = dispatch_tool_with_session(req, execution, opts)

    {result, session, %{tool_calls: Map.get(session, :tool_call_count, 0) || 0}}
  end

  defp native_candidate_session(session, %{native_candidate: candidate, request_ir: ir}),
    do: AuthoringSession.receive_candidate_session(session, candidate, ir)

  defp native_candidate_session(session, _input), do: session

  # 章引用资格在原 Native exchange 内验证；同一交换使用同一可信作品索引，
  # 不把索引重新预装给模型，也不在成功后再变更 ToolResult 或另开重试。
  defp authoring_execution_options(%ToolRequest{tool_name: "plot_outline"}, input) do
    reader = input[:chapter_index_reader] || NovelApplication.persistence_chapter_index_reader()
    chapters = outline_chapter_index(reader, input.frame.workspace_id)

    next_volume =
      case {input[:native_candidate], input[:volume_scope]} do
        {%{}, %{} = scope} ->
          {scope, NovelApplication.ReadingProjectionService.toc(input.frame.workspace_id)}

        _ ->
          nil
      end

    [validate_result: &PlotOutlineChapterRef.validate_result(&1, chapters, next_volume)]
  end

  defp authoring_execution_options(_request, _input), do: []

  defp outline_chapter_index(reader, work_id) when is_function(reader, 1) do
    case reader.(work_id) do
      chapters when is_list(chapters) -> chapters
      _unavailable -> nil
    end
  rescue
    _ -> nil
  end

  defp outline_chapter_index(_reader, _work_id), do: nil

  defp assemble_artifacts(
         %ToolResult{tool_name: tool_name} = result,
         turn_id,
         plan,
         resolved_chapter,
         resolved_chapter_ref
       )
       when tool_name in @creative_tools do
    case ArtifactAssembler.assemble_all(
           result,
           turn_id,
           provenance(plan, resolved_chapter, resolved_chapter_ref)
         ) do
      {:ok, artifact_sets} -> artifact_sets
      {:error, _reason} -> []
    end
  end

  defp assemble_artifacts(_result, _turn_id, _plan, _resolved_chapter, _resolved_chapter_ref),
    do: []

  defp build_turn_result(
         frame,
         trace_summary,
         candidates,
         decision,
         tool_result,
         [_primary, _companion | _] = artifact_sets
       ) do
    TurnResultBuilder.build_artifact_sets(
      frame,
      trace_summary,
      decision,
      tool_result,
      artifact_sets
    )
    |> maybe_add_candidates_to_multi_artifact(frame, candidates)
  end

  defp build_turn_result(
         frame,
         trace_summary,
         candidates,
         decision,
         tool_result,
         [artifact_set]
       ) do
    TurnResultBuilder.build(
      frame,
      trace_summary,
      candidates,
      decision,
      tool_result,
      artifact_set
    )
  end

  defp build_turn_result(frame, trace_summary, candidates, decision, tool_result, []) do
    TurnResultBuilder.build(frame, trace_summary, candidates, decision, tool_result, nil)
  end

  # Creative execution currently does not combine exploration candidates with
  # tool artifacts, but keep the input honest if a caller provides them.
  defp maybe_add_candidates_to_multi_artifact(result, _frame, []), do: result

  defp maybe_add_candidates_to_multi_artifact(result, frame, candidates) do
    candidate_result = TurnResultBuilder.build(frame, %{}, candidates)

    result
    |> Map.put(:candidate_directions, Map.get(candidate_result, :candidate_directions, []))
    |> Map.update(:ui_cards, Map.get(candidate_result, :ui_cards, []), fn cards ->
      cards ++ Map.get(candidate_result, :ui_cards, [])
    end)
    |> Map.update(
      :available_actions,
      Map.get(candidate_result, :available_actions, []),
      fn actions ->
        actions ++ Map.get(candidate_result, :available_actions, [])
      end
    )
  end

  # artifact provenance：authoring_intent 来自 plan；target_chapter 用应用层解析后的归章
  # （命中/回退后的章），保证"生成时读前文的章"与"采纳时归入的章"是同一章。
  # 非续写/重写时 resolved_chapter=""，回退到 plan 的 target_chapter（通常为 nil）。
  defp provenance(%MicroPlan{proposed_actions: [action | _]}, resolved_chapter, chapter_ref)
       when is_map(action) do
    target =
      if resolved_chapter != "",
        do: resolved_chapter,
        else: Map.get(action, :target_chapter)

    %{
      authoring_intent: Map.get(action, :authoring_intent),
      target_chapter: target,
      target_chapter_ref: chapter_ref
    }
  end

  defp provenance(_plan, _resolved_chapter, _chapter_ref), do: %{}

  # ── B27 CP3c / C5：结果叙述任务组装（真实目标 + 真实后果，不猜意图） ──

  defp narration_task(input, frame, tool_result, artifact_set) do
    attrs = %{
      author_goal: narration_goal(frame),
      author_input: input[:author_input],
      tool_name: tool_result.tool_name,
      tool_status: tool_result.status,
      artifact_refs: narration_artifact_refs(tool_result, artifact_set),
      outcome_summary: narration_outcome_summary(tool_result, artifact_set),
      provider_call_ref: narration_provider_call_ref(tool_result),
      turn_ref: frame.turn_id
    }

    case AuxTaskBuilder.for_result_narration(attrs) do
      {:ok, task} -> task
      {:error, _reason} -> nil
    end
  end

  # DialogueFrame.t 约定 dialogue_goal: %{summary: String.t()}；原 case 的两个
  # 兜底分支（非 map / 非 binary）被 dialyzer 证明不可达（B60）。
  defp narration_goal(%DialogueFrame{dialogue_goal: %{summary: summary}}), do: summary

  defp narration_artifact_refs(tool_result, %{items: items}) when is_list(items) do
    item_refs =
      items
      |> Enum.map(&(map_value(&1, :item_id) || map_value(&1, :artifact_id)))
      |> Enum.reject(&is_nil/1)

    (item_refs ++ List.wrap(Map.get(tool_result, :artifact_refs))) |> Enum.uniq()
  end

  defp narration_artifact_refs(tool_result, _artifact_set),
    do: List.wrap(Map.get(tool_result, :artifact_refs))

  defp narration_outcome_summary(%ToolResult{status: :succeeded} = tool_result, artifact_set) do
    case artifact_set do
      %{items: [_ | _] = items} ->
        "已生成 #{length(items)} 个待采纳创作候选，尚未被采纳、未写入作品事实。"

      _ ->
        safe_output_summary(Map.get(tool_result, :output))
    end
  end

  defp narration_outcome_summary(%ToolResult{status: :failed}, _artifact_set),
    do: "工具执行失败，未生成可交付结果。"

  defp narration_outcome_summary(%ToolResult{status: status}, _artifact_set),
    do: "工具执行未完成（状态：#{status}）。"

  defp safe_output_summary(%{item_count: count, artifact_type: type}) when is_integer(count),
    do: "生成 #{count} 个 #{type} 候选（待采纳）。"

  defp safe_output_summary(%{item_count: count}) when is_integer(count),
    do: "工具输出 #{count} 项，尚未被采纳、未写入作品事实。"

  defp safe_output_summary(%{characters: characters}) when is_list(characters),
    do: "已读取到 #{length(characters)} 个角色。"

  defp safe_output_summary(_output), do: "操作已执行完成，未产生待采纳创作材料。"

  defp narration_provider_call_ref(%ToolResult{output: output}) when is_map(output) do
    Map.get(output, :provider_call_ref) || Map.get(output, "provider_call_ref") ||
      Map.get(output, :provider_call_id) || Map.get(output, "provider_call_id")
  end

  defp narration_provider_call_ref(_tool_result), do: nil

  defp narrate(
         %ToolResult{status: :succeeded},
         %{artifact_type: type, target_chapter: chapter},
         _result_fn,
         _task
       )
       when type in [:prose_fragment, "prose_fragment"] and is_binary(chapter) and chapter != "" do
    "已生成#{chapter}正文草稿。请先审阅，保存后会写入章节正文；未保存前不会进入阅读模式或作品事实。"
  end

  defp narrate(%ToolResult{status: :succeeded}, %{artifact_type: type}, _result_fn, _task)
       when type in [:prose_fragment, "prose_fragment"] do
    "已生成章节正文草稿。请先审阅，保存后会写入章节正文；未保存前不会进入阅读模式或作品事实。"
  end

  defp narrate(%ToolResult{status: :succeeded}, %{artifact_type: type}, _result_fn, _task)
       when type in [:outline_draft, "outline_draft"] do
    "已生成大纲草稿。请先审阅，保存后会进入作品档案的大纲与结构；未保存前只保留为本轮草稿。"
  end

  defp narrate(%ToolResult{status: :succeeded}, %{artifact_type: type}, _result_fn, _task)
       when type in [:character_seed, "character_seed"] do
    "已生成角色设定草稿。请先审阅，保存后会进入作品档案；未保存前不会写入作品事实。"
  end

  defp narrate(%ToolResult{status: :succeeded}, %{artifact_type: type}, _result_fn, _task)
       when type in [:foreshadowing_seed, "foreshadowing_seed"] do
    "已生成伏笔草稿。请先审阅，保存后会进入作品档案的伏笔；未保存前不会写入作品事实。"
  end

  defp narrate(%ToolResult{status: :succeeded}, %{artifact_type: type}, _result_fn, _task)
       when type in [
              :world_rule_seed,
              "world_rule_seed",
              :style_rule_seed,
              "style_rule_seed",
              :constraint_seed,
              "constraint_seed"
            ] do
    "已生成规则草稿。请先审阅，保存后会进入作品档案的经验规则；未保存前不会写入作品事实。"
  end

  defp narrate(%ToolResult{status: :succeeded}, %{artifact_type: type}, _result_fn, _task)
       when type in [:world_setting, "world_setting"] do
    "已生成世界设定草稿。请先审阅，保存后会进入作品档案；未保存前不会写入作品事实。"
  end

  defp narrate(
         %ToolResult{status: :succeeded, tool_name: "character_roster"} = tool_result,
         nil,
         _result_fn,
         _task
       ) do
    characters = get_in(tool_result.output, [:characters]) || []
    CharacterRosterNarration.message(characters)
  end

  defp narrate(%ToolResult{status: :succeeded}, %{artifact_type: _type}, _result_fn, _task) do
    "已生成待保存草稿。请先审阅，保存后才会进入作品档案；未保存前不会写入作品事实。"
  end

  defp narrate(
         %ToolResult{status: :succeeded} = tool_result,
         _artifact_set,
         provider_execution,
         task
       ) do
    case Execution.result_fn(provider_execution) do
      result_fn when is_function(result_fn, 1) ->
        Planner.narrate_tool_result(tool_result, task, provider_execution)

      _ ->
        "已生成待保存草稿。请先审阅，保存后才会进入作品档案；未保存前不会写入作品事实。"
    end
  end

  defp narrate(%ToolResult{status: :failed} = tool_result, _artifact_set, _result_fn, _task) do
    reason =
      tool_result.errors
      |> List.wrap()
      |> List.first(%{message: "工具执行失败"})
      |> Map.get(:message)

    "这次没有生成创作草稿，工具执行失败：#{reason}。未创建待采纳内容，也没有写入作品事实。"
  end

  defp narrate(_tool_result, _artifact_set, _result_fn, _task) do
    "工具执行未完成。未创建待采纳内容，也没有写入作品事实。"
  end
end
