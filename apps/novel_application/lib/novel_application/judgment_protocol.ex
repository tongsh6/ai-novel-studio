defmodule NovelApplication.JudgmentProtocol do
  @moduledoc "B26/B27/B71：canonical transcript 原生多轮判断；先校验整个响应，再交业务边界派发。"
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.NativeToolExchange
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AgentRunFlows.ChapterMissionStep
  alias NovelApplication.ProseRevisionService
  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.AuthorVisible.Text
  alias NovelCommon.Contracts.{CreativeProviderResult, CreativeRequest}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.ToolCalls

  alias NovelApplication.{
    AgentNarrativeSource,
    AuthorContentRegistration,
    AuthoringOperation,
    AuthoringSessionHistory,
    AuthoringTaskBuilder,
    AuthoringTaskPolicy,
    AuthoringTranscript,
    ChapterMissionQualification,
    ChapterRevisionScope,
    CharacterProfile,
    ExplorationPolicy,
    ExplorationService,
    JudgmentDecisionToolContract,
    JudgmentToolContract,
    PendingArtifactWorkflow,
    ProviderActivityProjector,
    TurnInteractionService
  }

  require NovelTelemetry.LogEmit, as: LogEmit

  @error_excerpt_chars 400
  @type judgment :: map()
  def tool_name, do: "judgment_decision"
  def actions(_opts \\ []), do: ~w(execute explore)

  def request_judgment(provider, snapshot \\ %{}, input),
    do: request(provider, snapshot, input, :judgment)

  defp request(provider, snapshot, input, profile) do
    execution =
      provider
      |> Execution.with_purpose(:planner)
      |> Execution.with_content_visibility(:developer)
      |> Execution.with_params(InferenceParams.new(temperature: 0.2))
      |> ProviderActivityProjector.with_stage_sink(snapshot,
        purpose: :planner,
        content_visibility: :developer
      )

    if is_function(Execution.result_fn(execution), 1) do
      with {:ok, request_transcript, strip_history?} <-
             request_transcript(input, profile, snapshot),
           {:ok, limit} <- NativeToolExchange.effective_limit(execution) do
        exchange = %{
          execution: execution,
          runtime_owned?: Execution.admission_bound?(execution),
          limit: limit,
          rejected: MapSet.new()
        }

        exchange
        |> invoke(request_transcript, input, profile, 1)
        |> strip_session_history(strip_history?)
      end
    else
      {:error, :provider_execution_required}
    end
  end

  # 步骤快照已携带会话视图，由外层 AuthoringSession 统一剥离；直接输入的历史在此
  # 按归属剥离，不保留按位置计数的第二套剥离口径。input 无显式历史时，transcript
  # 可能就是外层已组装的标记视图，原样交给外层，协议层不提前剥离。
  defp compose_session_history(transcript, _input, %{initial_session_history: history}) do
    {AuthoringSessionHistory.compose(transcript, history), false}
  end

  defp compose_session_history(transcript, input, _snapshot) do
    case Map.get(input, :session_history) do
      nil -> {transcript, false}
      history -> {AuthoringSessionHistory.compose(transcript, history), true}
    end
  end

  defp strip_session_history(result, false), do: result

  defp strip_session_history({:ok, judgment}, true) when is_map(judgment) do
    {:ok, Map.update!(judgment, :transcript, &AuthoringSessionHistory.strip_request_history/1)}
  end

  defp strip_session_history(
         {:error, reason, %{judgment_transcript: transcript} = state},
         true
       )
       when is_map(transcript) do
    {:error, reason,
     Map.put(
       state,
       :judgment_transcript,
       AuthoringSessionHistory.strip_request_history(transcript)
     )}
  end

  defp strip_session_history(result, _strip_history?), do: result

  @doc "构造当前 run 段；显式会话历史只在实际请求准备边界组装，不进入持久段。"
  @spec transcript_for_production(map(), atom()) ::
          {:ok, AuthoringTranscript.t()} | {:error, term()}
  def transcript_for_production(input, profile \\ :judgment) do
    with {:ok, transcript, _strip_history?} <-
           request_transcript(Map.delete(input, :session_history), profile, %{}),
         do: {:ok, transcript}
  end

  defp request_transcript(input, profile, snapshot) do
    # 首轮先用真实消息派生来源，再以 initial_scope 构造最终视图；来源预计算不交付。
    base_refs = context_refs(input, :supplied_context_refs)
    scope_refs = Enum.uniq(base_refs ++ context_refs(input, :scope_source_refs))
    text = author_text(input, profile)
    source_input_ref = author_message_ref(input)

    with :ok <- validate_profile_capabilities(input, profile),
         {:ok, author_messages} <- RequestIR.author_input_messages(text, source_input_ref),
         true <- author_messages != [] or quality_action_source?(input),
         {:ok, transcript} <- new_transcript(input, profile, nil, [], []),
         {:ok, transcript} <- append_request_author(transcript, input, profile),
         {view, strip_history?} = compose_session_history(transcript, input, snapshot),
         {:ok, scope} <- profile_scope(input, profile, view) do
      case Map.get(input, :transcript) do
        nil ->
          initial_request_transcript(input, profile, snapshot, scope, scope_refs, base_refs)

        _existing ->
          {:ok, refresh_transcript(input, view, profile, scope, scope_refs, base_refs),
           strip_history?}
      end
    else
      false -> {:error, :invalid_author_input}
      {:error, _reason} = error -> error
    end
  end

  defp quality_action_source?(input) do
    run = get_in(input, [:options, :plan_run])
    ref = get_in(input, [:options, :quality_action_ref])

    ProseRevisionService.action?(run) and is_binary(ref) and
      ref == ProseRevisionService.action_ref(run) and input.source_input_ref == ref and
      match?(
        {:ok, _},
        NovelApplication.AuthorActionAdmission.quality_action_receipt(
          run,
          get_in(input, [:options, :quality_action_input])
        )
      )
  end

  defp author_message_ref(input) do
    if quality_action_source?(input), do: nil, else: Map.get(input, :source_input_ref)
  end

  defp append_request_author(transcript, input, profile) do
    case author_text(input, profile) do
      text when is_binary(text) ->
        AuthoringTranscript.record_author_turn(
          transcript,
          text,
          Map.get(input, :source_input_ref),
          author_turn: Map.get(input, :author_turn)
        )

      nil ->
        {:ok, transcript}
    end
  end

  defp initial_request_transcript(input, profile, snapshot, scope, scope_refs, base_refs) do
    with {:ok, initial} <- new_transcript(input, profile, scope, scope_refs, base_refs) do
      {view, strip_history?} = compose_session_history(initial, input, snapshot)
      {:ok, view, strip_history?}
    end
  end

  defp validate_profile_capabilities(input, :judgment),
    do:
      AuthoringTaskPolicy.validate_judgment_options(
        Map.get(input, :options, []),
        ExplorationService.tool_names()
      )

  @doc "生产请求入口；返回已选择本次工具与 tool_choice 的 canonical IR。"
  @spec request_for_production(map(), atom()) :: RequestIR.t()
  def request_for_production(input, profile \\ :judgment) do
    with {:ok, transcript, _strip_history?} <- request_transcript(input, profile, %{}),
         {:ok, _source, request, _transcript} <- prepare_request(transcript, profile, input) do
      request
    else
      {:error, reason} -> raise ArgumentError, "invalid authoring transcript: #{inspect(reason)}"
    end
  end

  defp refresh_transcript(input, transcript, profile, scope, scope_refs, base_refs) do
    transcript = ensure_profile_tools(transcript, profile)
    previous = AuthoringTranscript.current_scope(transcript)
    versions = scope_versions(input, previous)

    if current_scope_owner?(transcript) and same_scope?(previous, scope, scope_refs, versions) and
         Enum.all?(base_refs, &(&1 in previous.base_refs)) do
      transcript
    else
      AuthoringTranscript.append_scope_update(transcript, scope, versions, scope_refs, base_refs)
    end
  end

  defp current_scope_owner?(transcript) do
    message = Enum.find(Enum.reverse(transcript.messages), &(&1.role == "scope_update"))
    owner = get_in(message || %{}, [:canonical_ref, :run_id])
    history_owner = AuthoringSessionHistory.session_history_run_id(message)
    (owner || history_owner || transcript.run.run_id) == transcript.run.run_id
  end

  defp same_scope?(nil, _scope, _refs, _versions), do: false

  defp same_scope?(previous, scope, refs, versions) do
    previous.content == RequestIR.scope_block(scope).content and
      RequestIR.json_value(previous.source_refs) == RequestIR.json_value(refs) and
      Map.drop(previous.versions, ["scope_revision", "change_reason"]) ==
        Map.drop(versions, ["scope_revision", "change_reason"])
  end

  defp profile_scope(input, :judgment, transcript) do
    with {:ok, request} <- AuthoringTranscript.to_request_ir(transcript),
         {:ok, author_sources} <- AuthorContentRegistration.author_sources(request),
         do: {:ok, judgment_scope(input, author_sources, request)}
  end

  defp ensure_profile_tools(transcript, profile) do
    ir =
      RequestIR.add_tools(
        RequestIR.new(%{tools: transcript.tools}),
        JudgmentToolContract.tools(profile)
      )

    %{transcript | tools: ir.tools}
  end

  defp scope_versions(input, previous) do
    revision = if previous, do: Map.get(previous.versions, "scope_revision", 0) + 1, else: 1

    reason =
      if previous,
        do: Map.get(input, :scope_change_reason) || "run_scope_changed",
        else: "initial_scope"

    run = get_in(input, [:options, :plan_run]) || %{}
    goal = Map.get(run, :goal) || %{}
    scope = Map.get(input, :scope) || %{}
    facts = field(scope, :facts) || %{}
    work = field(facts, :work) || %{}

    %{"scope_revision" => revision, "change_reason" => reason}
    |> put_version("goal", Map.get(goal, :version))
    |> put_version("work", field(work, :version))
    |> put_version("plan", Map.get(run, :plan_version))
  end

  defp context_refs(input, key) do
    Map.get(input, key, [])
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
    |> Enum.map(&%{ref: &1})
  end

  defp put_version(versions, _key, nil), do: versions
  defp put_version(versions, key, value), do: Map.put(versions, key, value)

  @doc "把真实探索观察追加到模型已发出的 tool_call 之后。"
  @spec observation_transcript(AuthoringTranscript.t(), map(), map()) :: AuthoringTranscript.t()
  def observation_transcript(transcript, %{tool_call_id: call_id}, observation) do
    AuthoringTranscript.append_observation(
      transcript,
      call_id,
      ExplorationService.request_observation(observation)
    )
  end

  defp prepare_request(transcript, profile, input) do
    with {:ok, ir} <- AuthoringTranscript.to_request_ir(transcript),
         {:ok, qualified} <- AuthoringOperation.qualify_observations(ir),
         {:ok, transcript} <-
           if(qualified == ir,
             do: {:ok, transcript},
             else: AuthoringTranscript.from_request_ir(qualified)
           ),
         {:ok, ir, transcript} <- refresh_registration_resolution(qualified, transcript),
         {:ok, request} <-
           RequestIR.prepare_request(ir, profile_tool_options(profile, input, ir)) do
      {:ok, ir, request, transcript}
    end
  end

  # The correction path can establish the same source constraint after a
  # real rejected registration; append its scope, never rewrite earlier input.
  defp refresh_registration_resolution(ir, transcript) do
    case AuthorContentRegistration.source_resolution(ir) do
      nil -> {:ok, ir, transcript}
      resolution -> append_registration_scope(ir, transcript, resolution)
    end
  end

  defp append_registration_scope(ir, transcript, resolution) do
    previous = AuthoringTranscript.current_scope(transcript)
    content = AuthorContentRegistration.project_resolution(previous.content, resolution)

    if content == previous.content do
      {:ok, ir, transcript}
    else
      versions =
        previous.versions
        |> Map.put("scope_revision", RequestIR.next_scope_revision(ir))
        |> Map.put("change_reason", "source_registration_resolution")

      updated =
        AuthoringTranscript.append_scope_update(
          transcript,
          content,
          versions,
          previous.source_refs,
          previous.base_refs
        )

      with {:ok, next} <- AuthoringTranscript.to_request_ir(updated),
           do: {:ok, next, updated}
    end
  end

  defp profile_tool_options(profile, input, request) do
    resolution = AuthorContentRegistration.source_resolution(request)

    names =
      JudgmentToolContract.tools(profile)
      |> Enum.map(& &1.name)
      |> Enum.filter(
        &(selection_tool_available?(&1, input) and profile_tool_available?(&1, input) and
            feedback_tool_available?(&1, input) and
            chapter_draft_tool_available?(&1, input) and quality_action_tool_available?(&1, input) and
            AuthorContentRegistration.resolution_tool_available?(&1, resolution))
      )

    [tool_names: names, tool_choice: "auto"]
  end

  defp selection_tool_available?(name, input) do
    case get_in(input, [:options, :budget_selection]) do
      nil ->
        true

      selected ->
        name in ~w(judgment_decision ask_author report_capability_gap) or
          Enum.any?(selected, &(name in selection_tools(&1.target_tool_ref)))
    end
  end

  defp selection_tools("plot_outline"), do: ["planning_mission", "plot_outline"]
  defp selection_tools("prose_writing"), do: ["chapter_mission", "prose_writing"]
  defp selection_tools(tool), do: [tool]

  defp quality_action_tool_available?(name, input) do
    case get_in(input, [:options, :quality_action_ref]) do
      nil ->
        true

      _ ->
        name in ~w(judgment_decision ask_author report_capability_gap) or
          (name == "revise_pending_artifact" and
             not is_nil(get_in(input, [:options, :quality_revision])))
    end
  end

  defp feedback_tool_available?(name, input) do
    case get_in(input, [:options, :quality_feedback]) do
      nil ->
        true

      feedback ->
        name in ~w(judgment_decision ask_author report_capability_gap) or
          (name == "revise_pending_artifact" and feedback.revision_allowed)
    end
  end

  defp chapter_draft_tool_available?(name, input) do
    case get_in(input, [:options, :chapter_draft]) do
      nil ->
        name != "chapter_mission"

      %{mission: nil} ->
        name in ~w(judgment_decision ask_author report_capability_gap chapter_mission)

      _ ->
        name in ~w(judgment_decision ask_author report_capability_gap prose_writing)
    end
  end

  defp profile_tool_available?("agent_plan_draft", input) do
    is_nil(
      NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(
        get_in(input, [:options, :plan_run])
      )
    )
  end

  defp profile_tool_available?("agent_plan_revision", input) do
    run = get_in(input, [:options, :plan_run])

    match?(%NovelDomain.AgentRun{}, run) and
      not is_nil(NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run)) and
      NovelApplication.AgentRunBudget.replan_available?(run)
  end

  defp profile_tool_available?("plot_outline", input),
    do: creation_available?("plot_outline", input)

  defp profile_tool_available?("planning_mission", input) do
    match?(%{mission: nil}, get_in(input, [:options, :planning_draft])) and
      "plot_outline" in Keyword.get(input.options, :capabilities, [])
  end

  defp profile_tool_available?(name, input)
       when name in ~w(world_building character_design character_evolution prose_writing),
       do: creation_available?(name, input)

  defp profile_tool_available?("revise_pending_artifact", input),
    do: pending_revision_available?(input)

  defp profile_tool_available?(_name, _input), do: true

  defp creation_available?(name, input) do
    options = Map.get(input, :options, [])
    run = Keyword.get(options, :plan_run) || %{}

    chapter_draft_tool_available?(name, input) and
      (name != "plot_outline" or
         match?(%{mission: %NovelDomain.ChapterMission{}}, Keyword.get(options, :planning_draft))) and
      name in Keyword.get(options, :capabilities, []) and
      name in NovelDomain.AgentRun.allowed_tools(run) and
      (NovelApplication.AgentRunBudget.remaining_tool_calls(run) || 0) > 0
  end

  defp pending_revision_available?(input) do
    options = Map.get(input, :options, [])
    run = Keyword.get(options, :plan_run) || %{}

    Keyword.get(options, :pending_prose_revision_targets, []) != [] and
      "revise_pending_artifact" in Keyword.get(options, :capabilities, []) and
      "prose_writing" in NovelDomain.AgentRun.allowed_tools(run) and
      (NovelApplication.AgentRunBudget.remaining_tool_calls(run) || 0) > 0
  end

  defp invoke(exchange, transcript, input, profile, attempt) do
    case prepare_request(transcript, profile, input) do
      {:ok, source, request, transcript} ->
        invoke_prompt(exchange, source, request, transcript, input, profile, attempt)

      {:error, reason} ->
        prompt_failure(reason, transcript, attempt)
    end
  end

  defp input_for_request(input, request) do
    options = Map.get(input, :options, [])

    options =
      Keyword.put(
        options,
        :exploration_budget,
        ExplorationPolicy.request_budget(options, request)
      )

    input
    |> Map.put(
      :options,
      Keyword.put(options, :offered_tools, Enum.map(request.tools, &field(&1, :name)))
    )
    |> Map.put(:supplied_observations, RequestIR.visible_observations(request))
  end

  defp invoke_prompt(exchange, source, request, transcript, input, profile, attempt) do
    execution = Execution.execute(exchange.execution, source, request)
    actual = Execution.actual_request(execution, request)
    transcript = inherit_execution_history(transcript, source, request, actual)
    request = actual
    input = input_for_request(input, request)

    case Execution.result(execution) do
      {:ok, provider_result} ->
        provider_result = ensure_provider_call_ids(transcript, provider_result)
        transcript = AuthoringTranscript.append_provider_result(transcript, provider_result)

        validate_response(
          exchange,
          transcript,
          input,
          profile,
          attempt,
          provider_result,
          request
        )

      {:error, %{type: :provider_execution_not_admitted} = reason} ->
        failure(reason, transcript, attempt - 1)

      {:error,
       %{type: :timeout, details: %{observed_tool_call: %{id: id, name: "prose_writing"}}} =
           reason}
      when is_binary(id) and id != "" ->
        # 只按本次真实响应片段归属；未收齐的工具调用不进入会话，也不触发执行。
        if Enum.any?(request.tools, &(&1.name == "prose_writing")) do
          failure({:prose_response_timeout, id}, transcript, attempt)
        else
          failure(reason, transcript, attempt)
        end

      {:error, reason} ->
        handle_provider_error(exchange, transcript, input, profile, attempt, reason)
    end
  end

  defp inherit_execution_history(transcript, _source, request, request), do: transcript

  defp inherit_execution_history(_transcript, source, _request, actual) do
    {:ok, transcript} =
      source
      |> RequestIR.inherit_execution_view(actual)
      |> AuthoringTranscript.from_request_ir()

    transcript
  end

  defp handle_provider_error(exchange, transcript, input, profile, attempt, reason) do
    if not exchange.runtime_owned? and
         NativeToolExchange.transport_retryable?(reason) and
         NativeToolExchange.capacity_possible?(exchange.limit, attempt) do
      LogEmit.emit(:judgment, :provider_retry, :start, %{
        attempt: attempt,
        reason_code: "provider_request_failed"
      })

      invoke(exchange, transcript, input, profile, attempt + 1)
    else
      failure(reason, transcript, attempt)
    end
  end

  # 请求构造失败没有真实 provider 调用；仍保留已创建的合法前缀，计数只含已发生调用。
  defp prompt_failure(reason, transcript, attempt),
    do: failure(reason, transcript, max(attempt - 1, 0))

  defp ensure_provider_call_ids(transcript, result),
    do: ToolCalls.normalize_provider_result(RequestIR.call_ids(transcript.messages), result)

  defp validate_response(
         exchange,
         transcript,
         input,
         profile,
         attempt,
         provider_result,
         request
       ) do
    current_plan? =
      not is_nil(
        NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(
          get_in(input, [:options, :plan_run])
        )
      )

    with :ok <- validate_content_transport(provider_result),
         :ok <-
           AuthorContentRegistration.validate_resolution(provider_result, request, current_plan?),
         :ok <- validate_feedback_tools(provider_result, input, request),
         {:ok, judgment} <- decode_current_response(provider_result, profile, input, request),
         :ok <- validate_budget_selection(judgment, input),
         :ok <- validate_plan_completion(judgment, input),
         :ok <- validate_feedback_action(judgment, input),
         :ok <- validate_quality_action(judgment, input),
         {:ok, judgment} <-
           CharacterProfile.bind_judgment(
             judgment,
             field(request.run, :work_id),
             RequestIR.visible_observations(request)
           ),
         {:ok, judgment} <-
           NovelApplication.ChapterStructureMaintenance.bind_judgment(
             judgment,
             field(request.run, :work_id),
             RequestIR.visible_observations(request)
           ),
         {:ok, judgment} <- bind_judgment_revision_scope(judgment, request),
         {:ok, judgment} <- AuthorContentRegistration.bind_judgment(judgment, request),
         :ok <- validate_pending_clarification(judgment, input) do
      {:ok,
       judgment
       |> Map.put(:provider_call_count, attempt)
       |> Map.put(
         :transcript,
         validated_transcript(transcript, judgment, receipt_context(exchange, attempt, false))
       )}
    else
      {:error, {:mission_material_label_missing, ref} = reason} ->
        closed =
          close_calls(
            transcript,
            pending_call_ids(transcript),
            "failed",
            "mission_material_label_missing",
            ChapterMissionQualification.missing_label_detail(ref),
            receipt_context(exchange, attempt, false)
          )

        failure(reason, closed, attempt)

      {:error, reason} when reason in [:mission_basis_stale, :mission_basis_unavailable] ->
        log_output_validation(attempt, reason, reason)
        reject(reason, reason, transcript, exchange, attempt, reason)

      {:error, reason} ->
        input =
          if reason == {:character_profile_invalid, :display_identity_ambiguous},
            do: Map.put(input, :unresolved_character_display, true),
            else: input

        signature =
          NativeToolExchange.rejection_signature(provider_result, %{
            reason_code: validation_reason_code(reason),
            detail: %{reason: inspect(reason)}
          })

        correct_or_reject(exchange, transcript, input, profile, attempt, reason, signature)
    end
  end

  defp validate_feedback_tools(result, input, request) do
    feedback = get_in(input, [:options, :quality_feedback])
    draft = get_in(input, [:options, :chapter_draft])

    selected = get_in(input, [:options, :budget_selection])

    if feedback || draft || selected || get_in(input, [:options, :quality_action_ref]) do
      names = Enum.map(request.tools, & &1.name)

      if Enum.all?(field(result, :tool_calls) || [], &(field(&1, :name) in names)),
        do: :ok,
        else: {:error, unavailable_tool_reason(feedback, selected)}
    else
      :ok
    end
  end

  defp unavailable_tool_reason(_feedback, selected) when is_list(selected),
    do: :budget_selection_scope_conflict

  defp unavailable_tool_reason(nil, _), do: :capability_not_available
  defp unavailable_tool_reason(_, _), do: :quality_feedback_scope_conflict

  defp validate_budget_selection(judgment, input) do
    case get_in(input, [:options, :budget_selection]) do
      nil ->
        :ok

      selected ->
        if selected_action?(judgment, selected),
          do: :ok,
          else: {:error, :budget_selection_scope_conflict}
    end
  end

  defp selected_action?(%{action: action}, _)
       when action in ~w(explore await_author capability_gap), do: true

  defp selected_action?(%{action: "reply"}, selected), do: selected == []

  defp selected_action?(%{action: "execute", capability: "plot_outline"}, selected),
    do: Enum.any?(selected, &(&1.target_tool_ref == "plot_outline"))

  defp selected_action?(%{action: action}, _)
       when action in ~w(derive_planning_mission derive_chapter_mission), do: true

  defp selected_action?(
         %{
           action: "submit_candidate",
           native_candidate: %{plan_step_ref: ref, task: task},
           capability: capability
         } = judgment,
         selected
       ) do
    Enum.any?(selected, fn step ->
      step.step_id == ref and step.target_tool_ref == capability and
        selected_prose_parameters?(step, judgment, task)
    end)
  end

  defp selected_action?(_, _), do: false

  defp selected_prose_parameters?(%{target_tool_ref: "prose_writing"} = step, judgment, task) do
    Enum.all?([:target_chapter_ref, :authoring_intent, :target_word_count], fn key ->
      expected = Map.get(step, key)

      actual =
        case key do
          :target_chapter_ref -> task.scope[:target_chapter_ref]
          :target_word_count -> task.output_contract[:target_word_count]
          :authoring_intent -> Map.get(judgment, :authoring_intent)
        end

      is_nil(expected) or to_string(actual) == to_string(expected)
    end)
  end

  defp selected_prose_parameters?(_, _, _), do: true

  defp validate_plan_completion(%{action: "reply"}, input) do
    run = get_in(input, [:options, :plan_run])
    observations = Keyword.get(input.options, :runtime_observations, [])

    if NovelApplication.AgentObservationAssembler.incomplete_plan_delivery?(run, observations),
      do: {:error, :plan_delivery_incomplete},
      else: :ok
  end

  defp validate_plan_completion(_, _), do: :ok

  defp validate_feedback_action(judgment, input) do
    case get_in(input, [:options, :quality_feedback]) do
      nil -> :ok
      feedback -> feedback_action(judgment, feedback)
    end
  end

  defp feedback_action(%{action: action}, _feedback)
       when action in ~w(reply explore await_author capability_gap), do: :ok

  defp feedback_action(
         %{
           action: "submit_candidate",
           capability: "revise_pending_artifact",
           pending_artifact_ref: ref
         },
         %{revision_allowed: true, source: %{artifact_ref: ref}}
       ),
       do: :ok

  defp feedback_action(_judgment, _feedback), do: {:error, :quality_feedback_scope_conflict}

  defp validate_quality_action(judgment, input) do
    case get_in(input, [:options, :quality_action_ref]) do
      nil ->
        :ok

      _ ->
        allowed =
          judgment.action in ~w(explore await_author capability_gap) or
            (judgment.action == "reply" and is_nil(get_in(input, [:options, :quality_revision]))) or
            (judgment.action == "submit_candidate" and
               judgment.capability == "revise_pending_artifact")

        if allowed, do: :ok, else: {:error, :quality_revision_scope_conflict}
    end
  end

  # Native submission has already bound the actual observation before accepting the patch.
  defp bind_judgment_revision_scope(%{action: "submit_candidate"} = judgment, _request),
    do: {:ok, judgment}

  defp bind_judgment_revision_scope(judgment, request),
    do: ChapterRevisionScope.bind_observed_targets(judgment, request)

  # 只约束本次有界纠错；角色决定必须先通过上面的真实身份/展示绑定。
  defp validate_pending_clarification(%{action: "await_author"}, _input), do: :ok

  defp validate_pending_clarification(
         %{action: "execute", capability: "revise_character_profile"},
         _input
       ),
       do: :ok

  defp validate_pending_clarification(_judgment, %{unresolved_character_display: true}),
    do: {:error, {:character_profile_invalid, :display_identity_ambiguous}}

  defp validate_pending_clarification(_judgment, _input), do: :ok

  defp log_output_validation(attempt, reason, outcome) do
    LogEmit.emit(:judgment, :output_validation, :done, %{
      outcome: if(outcome == :retry, do: "retry", else: "rejected"),
      stop_reason: if(outcome == :retry, do: nil, else: Atom.to_string(outcome)),
      reason_code: validation_reason_code(reason),
      reason: inspect(reason),
      attempt: attempt
    })
  end

  defp correction_content(reason)
       when reason in [:author_question_content_conflict, :question_option_labels_invalid],
       do: JudgmentToolContract.question_response_guidance()

  defp correction_content({:author_content_registration_invalid, :operation_conflict}),
    do:
      "当前作者目标下已选择原文登记并正在寻找真实来源，本次创作或改写操作未执行。" <>
        "继续实际只读探索、登记已完整核实的作者原文，或如实指出找到的材料、来源差异及缺口；确有歧义才具体澄清。不要转换为创作候选。"

  defp correction_content({:author_content_registration_invalid, :source_seek_scope_unavailable}),
    do: "直接登记寻源标记需要真实当前作者目标且无已接收计划。当前计划按原有规划与只读能力推进；不猜目标版本或来源。"

  defp correction_content(:quality_revision_scope_conflict),
    do:
      "必须使用当前已受理质量动作的精确候选、所选发现、授权修改范围与段 ID；self_report.used_context_refs 只引用本次实际使用的原候选和所选发现。不要扩大范围、改写其他候选、生成伴生内容或用普通文本冒充已完成修订。"

  defp correction_content(:quality_feedback_scope_conflict),
    do: "质量反馈只允许当前作者目标内的真实候选修订、读取、回复或询问；不得转向其它候选、设定或正式作品。"

  defp correction_content({:chapter_mission_invalid, reason}),
    do:
      "使命推导未通过校验（#{inspect(reason)}）。仅用真实 mission_inputs 的依据，重新提交 chapter_mission；作者说明只放在 author_reasoning，content 保持为空。"

  defp correction_content({:planning_mission_invalid, reason}),
    do:
      "规划使命未通过校验（#{inspect(reason)}）。只引用当前 mission_inputs 的真实依据，使用 planning_mission 的 author_reasoning，不另写 content。"

  defp correction_content(:budget_selection_scope_conflict),
    do: "该操作不在作者本轮选定的计划步骤内。按当前 Scope 的 selected_plan_step_refs 交付对应目标，必要时读取材料或询问作者。"

  defp correction_content(:plan_step_ref_invalid),
    do: "计划引用必须来自当前计划中相同产物类型、尚未交付的真实步骤；不要重复交付已完成步骤，需新增义务时修订计划。"

  defp correction_content(:plan_step_ref_required),
    do: "当前计划存在多个同类型未交付义务，请明确填写本次候选对应的 plan_step_ref。"

  defp correction_content(:plan_delivery_incomplete),
    do: "当前计划仍有未交付的创作义务。依据已提交的结果和当前计划继续执行、修订计划或如实询问作者，不得把未生成的候选说成已完成。"

  defp correction_content(:completed_plan_delivery_changed),
    do: "计划修订不能移除或改写当前目标中已真实交付的步骤。保留其身份与内容，只调整剩余计划。"

  defp correction_content(:plan_already_drafted),
    do: "当前目标已有已接收计划，请依据实际观察选择下一行动，需调整时使用已开放的 agent_plan_revision，而不是重复起草计划。"

  defp correction_content(:planning_prepared),
    do: "当前规划材料已准备。使用本轮开放的 planning_mission 或 plot_outline，不重复请求执行准备。"

  defp correction_content(:author_draft_target_mismatch),
    do: "作者已明确选章。保持该章节目标，不得另选章节；如需改目标请询问作者。"

  defp correction_content(:direct_candidate_required),
    do:
      "世界设定、新角色、角色演化或普通正文首稿/续写使用本轮开放的 world_building、character_design、character_evolution 或 prose_writing 原生候选工具，不再调用 judgment_decision.execute；保持作者实际目标及范围。"

  defp correction_content(:native_prose_baseline_unavailable),
    do:
      "正文候选未绑定当前作品的真实材料。章首稿须读取真实空章，续写须取得目标章当前完整已采纳正文及实际章设计；未读、错章、旧版本或错误意图不能提交。按需读取或明确缺口，不改变作者目标。"

  defp correction_content(:direct_pending_revision_required),
    do:
      "普通待采纳正文直接用 revise_pending_artifact 提交目标、真实读页范围及替换内容；不再用 judgment_decision.execute 交给 Writer。"

  defp correction_content({:native_candidate_invalid, errors}),
    do: Enum.map_join(errors, "\n", & &1.message)

  defp correction_content(:author_narrative_content_conflict),
    do: JudgmentToolContract.legal_combination_guidance()

  defp correction_content(:author_visible_narrative_invalid) do
    "作者叙述包含内部协议字段、对象/调用标识或基线指纹。请用作者能理解的名称和自然语言重新说明，" <>
      "结构化引用仍留在对应参数；不要复述非法叙述，不改变任务、来源、目标、范围或权限。"
  end

  defp correction_content({:character_profile_invalid, reason}) do
    "本次角色主档案修订未通过真实来源绑定：#{inspect(reason)}。" <>
      "用 archive_read 的 characters 目录发现对象，再按真实 ref 读取详情；目录只供定位，不授予详情已读资格。" <>
      "not_observed/incomplete_observation/stale_base 需要当前实际供应的详情包含必要身份字段、当前叙事身份、采纳状态和当前指纹；" <>
      "已供应且指纹未变的历史详情可复用，未读或已被整理隐藏的材料不能冒充基线。" <>
      "display_identity_ambiguous 表示姓名、别名和身份仍无法让作者辨认对象；用 ask_author 具体澄清，或重新绑定确有可辨认事实的角色。" <>
      "对象不存在、越界或仍有歧义时具体澄清，不新建角色或以演化记忆冒充主档案修订。"
  end

  defp correction_content(:invalid_character_role) do
    "本次响应未通过契约校验：invalid_character_role（无法确定要改成的叙事角色）。" <>
      JudgmentDecisionToolContract.target_fields_guidance()
  end

  defp correction_content(:exploration_continuation_mismatch) do
    "本次响应未通过契约校验：exploration_continuation_mismatch。剩余额度只允许最新 Scope 中 continuation 指定来源的精确下一页；" <>
      "保持同一工具、对象和档案面并使用 next_offset，不得重复或跳页。也可按已有证据收束并说明未读范围。"
  end

  defp correction_content(:exploration_budget_exceeded) do
    "本次响应未通过契约校验：exploration_budget_exceeded。计划中的实际读取超过当前 Scope 的剩余额度。" <>
      "请保留任务目标，将计划缩减为当前允许的读取；续页只能使用上一真实观察已经给出的 next_offset，" <>
      "不能预排依赖未来观察的页。也可依据已有材料说明结论边界和未读范围。"
  end

  defp correction_content(:exploration_not_available) do
    "本次响应未通过契约校验：exploration_not_available（本轮只读探索预算已用尽/不可用）。" <>
      "不得再请求 explore 或通过 agent_plan_draft 内联读取；请基于已有观察与覆盖事实给作者最终答复（说明已覆盖范围与未读缺口/下一步），" <>
      "或用 ask_author 做必要澄清；覆盖已充分则直接给结论。不得以过程语或空内容收束。"
  end

  # 对象/版本证据纪律：ref 不在可见集合时，纠错必须给出“用真实 ref 或先取证/澄清”的路径。
  defp correction_content({:pending_artifact_invalid, :target_not_available}) do
    "本次响应未通过契约校验：target_not_available（引用的对象 ref 不在本轮可见目录）。" <>
      "只能引用当前上下文/观察中真实列出的 pending_artifact_ref/adopted_content_ref；" <>
      "没有真实 ref 时先 explore（session_adoptions 查候选、chapter_read/archive_read 查版本），或 ask_author 具体澄清，" <>
      "不得编造 ref、不得用标题/记忆猜 ref。" <>
      "保留同一作者输入、来源、目标、范围与权限，只纠正目标选择。"
  end

  defp correction_content(:target_ref_field_conflict) do
    "本次响应未通过契约校验：target_ref_field_conflict（目标 ref 字段不合法）。" <>
      JudgmentDecisionToolContract.target_fields_guidance() <>
      "保留同一作者输入、来源、目标、范围与权限，只纠正字段与目标选择。"
  end

  defp correction_content({:invalid_alternative_operation_refs, detail}) do
    "本次响应未通过契约校验：invalid_alternative_operation_refs（替代操作不在本轮可用集合）。" <>
      "本次无效引用：#{Jason.encode!(detail.unavailable_refs)}；" <>
      "当前允许的操作 ID：#{Jason.encode!(detail.allowed_operation_refs)}。" <>
      "alternative_operation_refs 只提交实际 ID，不拼接描述；没有可建议操作时可留空。" <>
      "保留同一作者输入、来源、目标、范围与权限，依据真实目录重新判断；不得以近似操作冒充缺失效果。"
  end

  defp correction_content(:tool_call_in_content) do
    "本次响应未通过契约校验：tool_call_in_content（工具调用写入了正文，而不是原生工具通道）。" <>
      "如需执行工具，请使用当前 tools 目录中的原生 tool_calls；只读探索使用 judgment_decision.explore。" <>
      "如无需工具，请在 content 中直接给出自然语言答复。保留同一作者输入、目标、来源、范围与权限，" <>
      "不要在正文中复述工具调用标记或扩大操作。"
  end

  # 缺失作者正文时只补当前操作所属的唯一正文，不引入第二来源。
  defp correction_content(:judgment_narrative_required) do
    "本次响应未通过契约校验：judgment_narrative_required（缺少作者可见内容）。" <>
      "纯文本回复必须给出非空 content；只输出思考、占位词或仅标点不算回复。" <>
      JudgmentToolContract.legal_combination_guidance() <>
      "保留同一作者输入、来源、目标、范围与权限，只补足实际回复。"
  end

  # invalid_tool_combination 是模型最容易重复的协议错误：纠错回执必须给出可执行的
  # 合法组合指引（同源 helper），让一次纠错可修复；其它 reason 文案保持不变。
  defp correction_content(:invalid_tool_combination) do
    "本次响应未通过契约校验：invalid_tool_combination（工具组合非法）。" <>
      JudgmentToolContract.legal_combination_guidance() <>
      "保留同一作者输入、来源、目标、范围与权限，只纠正工具组合；不要扩大操作或复述失败响应。"
  end

  defp correction_content({:invalid_tool_combination, _detail}),
    do: correction_content(:invalid_tool_combination)

  defp correction_content({:invalid_native_tool_arguments, feedback}),
    do: feedback.message

  defp correction_content({:invalid_tool_arguments, detail}),
    do: JudgmentToolContract.invalid_arguments_guidance(detail)

  defp correction_content(
         {:prose_parameter_field_conflict, %{capability: capability, fields: fields}}
       ) do
    "本次响应未通过契约校验：prose_parameter_field_conflict。当前能力未允许字段：#{Enum.join(fields, "、")}。" <>
      JudgmentDecisionToolContract.specific_guidance(%{
        tool: "judgment_decision",
        action: "execute",
        capability: capability
      }) <>
      "保留同一作者输入、来源、目标、范围与权限，只纠正不适用字段。"
  end

  defp correction_content(reason)
       when reason in [
              :missing_authoring_intent,
              :invalid_prose_parameters,
              :invalid_target_chapter_ref
            ] do
    "本次响应未通过契约校验：#{reason}。" <>
      JudgmentDecisionToolContract.target_fields_guidance() <>
      "保留同一作者输入、来源、目标、范围与权限；不要猜测未知对象或扩大操作。"
  end

  # 范围字段纠错直接消费工具契约，不在协议层复制字段说明。
  defp correction_content({scope_field, reason})
       when scope_field in [:modification_scope, :target_segments] do
    schema_field = if scope_field == :target_segments, do: :target_segment_ids, else: scope_field

    "本次响应未通过契约校验：#{scope_field}（#{inspect(reason)}）。" <>
      JudgmentDecisionToolContract.schema_for_action("execute").properties[
        schema_field
      ].description <>
      "保留同一作者输入、来源、目标、范围与权限，只纠正目标选择。"
  end

  defp correction_content(reason)
       when reason in [:mission_basis_stale, :mission_basis_unavailable],
       do: ChapterMissionQualification.wait_message(reason)

  defp correction_content(reason) do
    "本次响应未通过契约校验：#{inspect(reason) |> String.slice(0, @error_excerpt_chars)}。" <>
      "保留同一作者输入、来源、目标、范围与权限，只纠正不合法结构；不要扩大操作或复述失败响应。"
  end

  # Same feedback decision as NativeToolExchange. Judgment retains its own response
  # and observation closure because it supports pure replies and multiple tools.
  defp correct_or_reject(exchange, transcript, input, profile, attempt, reason, signature) do
    outcome =
      NativeToolExchange.correction_outcome(
        exchange.runtime_owned?,
        exchange.limit,
        attempt,
        exchange.rejected,
        signature
      )

    log_output_validation(attempt, reason, outcome)

    case outcome do
      :retry ->
        exchange = %{exchange | rejected: MapSet.put(exchange.rejected, signature)}

        invoke(
          exchange,
          correction_transcript(transcript, reason, receipt_context(exchange, attempt, true)),
          input,
          profile,
          attempt + 1
        )

      stop when stop in [:no_progress, :exhausted] ->
        reject(rejection_reason(reason), reason, transcript, exchange, attempt, stop)
    end
  end

  defp rejection_reason({family, _} = reason)
       when family in [
              :author_content_registration_invalid,
              :pending_artifact_invalid,
              :chapter_mission_invalid,
              :planning_mission_invalid
            ],
       do: reason

  defp rejection_reason({:invalid_tool_arguments, _detail}),
    do: {:judgment_protocol_violation, :invalid_tool_arguments}

  defp rejection_reason(reason), do: {:judgment_protocol_violation, reason}

  # Preserve the actual last response and failure receipt even when the exchange stops.
  defp reject(return_reason, close_reason, transcript, exchange, attempt, stop) do
    receipt = Map.put(receipt_context(exchange, attempt, false), :stop_reason, stop)

    failure(
      return_reason,
      correction_transcript(transcript, close_reason, receipt),
      attempt
    )
  end

  defp failure(reason, transcript, actual_calls) do
    {:error, reason,
     AuthoringSession.failure_state(%{
       transcript: transcript,
       provider_call_count: actual_calls
     })}
  end

  defp correction_transcript(transcript, reason, receipt_context) do
    detail = %{message: correction_content(reason), reason: inspect(reason)}

    detail =
      case Map.get(receipt_context, :stop_reason) do
        nil -> detail
        stop -> Map.put(detail, :stop_reason, Atom.to_string(stop))
      end

    case pending_call_ids(transcript) do
      [] ->
        %{role: "assistant", provenance: "model"} = response = List.last(transcript.messages)
        subject = Map.take(response, [:provider_call_ref, :provider_run_ref])

        AuthoringTranscript.append_validation(
          transcript,
          subject,
          "failed",
          validation_reason_code(reason),
          detail,
          receipt_context
        )

      ids ->
        close_calls(
          transcript,
          ids,
          "failed",
          validation_reason_code(reason),
          detail,
          receipt_context
        )
    end
  end

  # 求证调用由真实 observation 闭合；其它操作只确认协议有效，不代表执行批准。
  defp validated_transcript(transcript, %{action: "explore"}, _receipt_context), do: transcript

  # 候选接收不等于执行授权；实际工具物化/阻断后才闭合原调用。
  defp validated_transcript(transcript, %{action: "submit_candidate"}, _receipt_context),
    do: transcript

  defp validated_transcript(
         transcript,
         %{action: action} = judgment,
         receipt_context
       )
       when action in ~w(derive_chapter_mission derive_planning_mission) do
    AuthoringTranscript.append_validation(
      transcript,
      judgment.tool_call_id,
      "passed",
      "#{String.replace_prefix(action, "derive_", "")}_validated",
      %{
        mission_ref: NovelDomain.ChapterMission.ref(judgment.mission),
        mission_basis: judgment.mission_basis,
        dropped_basis_count: length(judgment.mission.dropped),
        production_write_performed: false,
        execution_authorized: false,
        canon_written: false
      },
      receipt_context
    )
  end

  defp validated_transcript(transcript, %{action: "plan"} = judgment, receipt_context),
    do: validate_inline_plan_call(transcript, judgment, receipt_context)

  defp validated_transcript(transcript, _judgment, receipt_context),
    do: complete_validation(transcript, receipt_context)

  defp validate_inline_plan_call(
         transcript,
         %{plan_result: %{plan: plan, meta: meta}} = judgment,
         receipt_context
       ) do
    call = inline_plan_call(judgment.provider_result)

    AuthoringTranscript.append_validation(
      transcript,
      field(call, :id),
      "passed",
      "agent_plan_validated",
      %{
        plan_ref: plan.plan_id,
        plan_version: plan.version,
        execution_authorized: false,
        canon_written: false,
        authoring_intent_default: meta.authoring_intent_default
      },
      receipt_context
    )
  end

  defp validate_inline_plan_call(transcript, _judgment, _receipt_context), do: transcript

  @doc "应用分流完成后闭合尚未由真实观察返回的协议调用；不表示执行批准。"
  @spec complete_validation(AuthoringTranscript.t(), map()) :: AuthoringTranscript.t()
  def complete_validation(transcript, receipt_context \\ %{retryable: false}) do
    close_calls(
      transcript,
      pending_call_ids(transcript),
      "passed",
      "judgment_validated",
      %{execution_authorized: false, canon_written: false},
      receipt_context
    )
  end

  @doc "实际执行准入拒绝时闭合尚未执行的读取调用，不生成虚假观察。"
  def reject_exploration_admission(transcript, reason) do
    close_calls(
      transcript,
      pending_call_ids(transcript),
      "failed",
      "exploration_not_admitted",
      %{reason: inspect(reason), execution_authorized: false, canon_written: false},
      %{retryable: false}
    )
  end

  @doc "候选执行门拒绝时闭合原始提议，不生成候选。"
  def reject_candidate_admission(transcript, reason) do
    close_calls(
      transcript,
      pending_call_ids(transcript),
      "failed",
      "candidate_not_admitted",
      %{reason: inspect(reason), execution_authorized: false, canon_written: false},
      %{retryable: false}
    )
  end

  defp pending_call_ids(transcript) do
    {:ok, ir} = AuthoringTranscript.to_request_ir(transcript)
    {:ok, ids} = RequestIR.pending_call_ids(ir)
    ids
  end

  defp close_calls(transcript, ids, status, reason, detail, receipt_context) do
    Enum.reduce(ids, transcript, fn id, current ->
      AuthoringTranscript.append_validation(current, id, status, reason, detail, receipt_context)
    end)
  end

  defp receipt_context(exchange, actual_calls, retryable),
    do: NativeToolExchange.feedback_receipt_context(exchange.limit, actual_calls, retryable)

  defp validation_reason_code({:native_candidate_invalid, _errors}),
    do: "native_candidate_invalid"

  defp validation_reason_code({:invalid_alternative_operation_refs, _detail}),
    do: "invalid_alternative_operation_refs"

  defp validation_reason_code({:invalid_native_tool_arguments, _feedback}),
    do: "invalid_native_tool_arguments"

  defp validation_reason_code({:invalid_tool_arguments, _detail}), do: "invalid_tool_arguments"

  defp validation_reason_code({:prose_parameter_field_conflict, _detail}),
    do: "prose_parameter_field_conflict"

  defp validation_reason_code({_, reason}) when is_atom(reason), do: Atom.to_string(reason)
  defp validation_reason_code(reason) when is_atom(reason), do: Atom.to_string(reason)
  defp validation_reason_code(_), do: "invalid_response"

  defp new_transcript(input, profile, scope, scope_refs, base_refs) do
    case Map.get(input, :transcript) do
      nil ->
        run = get_in(input, [:options, :plan_run]) || %{}

        envelope =
          run
          |> RequestIR.run_envelope()
          |> put_scope_work_id(Map.get(input, :scope) || %{})

        initial_scope =
          if scope do
            %{
              content: scope,
              versions: scope_versions(input, nil),
              source_refs: scope_refs
            }
          end

        transcript =
          AuthoringTranscript.new(envelope,
            base_text: RequestIR.application_base_text(),
            system: profile_system(profile),
            author_text: author_text(input, profile),
            allow_authorless: profile != :judgment or quality_action_source?(input),
            author_turn_ref: author_message_ref(input),
            author_turn: Map.get(input, :author_turn),
            initial_scope: initial_scope,
            base_refs: base_refs,
            tools: JudgmentToolContract.tools(profile),
            # 投影不携带供应商/能力/目标；Gateway 按实际 route 派生能力事实。
            projection: %{}
          )

        run_id = Map.get(envelope, :run_id)

        with true <- is_binary(run_id) and String.trim(run_id) != "",
             {:ok, _ir} <- AuthoringTranscript.to_request_ir(transcript) do
          {:ok, transcript}
        else
          false -> {:error, :missing_run_envelope}
          {:error, _reason} = error -> error
        end

      transcript ->
        # 真实运行目标由当前 AgentRun 提供；刷新 envelope 不重写历史消息或回执。
        run = get_in(input, [:options, :plan_run]) || %{}

        with {:ok, envelope} <- RequestIR.continue_run_envelope(transcript.run, run) do
          {:ok, %{transcript | run: envelope, system: profile_system(profile)}}
        end
    end
  end

  defp profile_system(profile) do
    RequestIR.system_envelope(
      run_role: Atom.to_string(profile),
      instructions: profile_instructions(profile),
      constitution_version: AuthoringTaskPolicy.version(),
      output_protocol_version: JudgmentToolContract.version()
    )
  end

  defp put_scope_work_id(envelope, scope) do
    case field(scope, :work_id) do
      nil -> envelope
      work_id -> Map.put_new(envelope, :work_id, work_id)
    end
  end

  defp author_text(input, _profile), do: Map.get(input, :author_text)

  # 稳定协议与运行事实分层；动态事实只能通过 scope_update 追加。
  defp profile_instructions(:judgment), do: judgment_base_text() <> judgment_output_text()

  defp judgment_base_text do
    """
    本次你直接与作者讨论作品，依据已知材料回应创作目标并选择下一步。
    #{AuthoringSemantics.shared_rules()}
    #{AuthoringTaskPolicy.judgment_rules()}
    #{AuthoringTaskPolicy.judgment_operation_rules()}
    #{AuthorContentRegistration.author_registration_rules()}
    #{TurnInteractionService.context_rules()}
    #{AuthoringTaskPolicy.judgment_scope_rules()}
    #{AuthoringTaskPolicy.judgment_definitions(ExplorationService.catalog())}
    """
  end

  defp judgment_scope(input, author_sources, request) do
    options = Map.get(input, :options, [])
    run = Keyword.get(options, :plan_run, %{})
    goal = Map.get(run, :goal, %{})
    source_input_ref = Map.get(input, :source_input_ref)

    input
    |> Map.fetch!(:scope)
    |> Map.put(:goal, goal_scope(goal, source_input_ref, Map.get(input, :finding_source)))
    |> Map.put(:operation, %{
      available_operations:
        Enum.reject(
          Keyword.get(options, :capabilities, []),
          &(&1 in ~w(world_building character_design character_evolution prose_writing) and
              not creation_available?(&1, input))
        ),
      pending_artifact_targets: Keyword.get(options, :pending_artifact_targets, %{}),
      pending_prose_revision_targets:
        if(pending_revision_available?(input),
          do: Keyword.get(options, :pending_prose_revision_targets, []),
          else: []
        ),
      adopted_content_targets: Keyword.get(options, :adopted_content_targets, %{}),
      registered_sources: Keyword.get(options, :registered_sources, []),
      author_content_sources: Enum.map(author_sources, &Map.take(&1, [:ref])),
      exploration: %{
        allowed: Keyword.get(options, :explore, false),
        tools: Keyword.get(options, :explore_tools, []),
        budget: ExplorationPolicy.request_budget(options, request)
      }
    })
    |> update_in(
      [:operation],
      &Map.merge(
        &1,
        ChapterMissionStep.scope_fields(Keyword.get(options, :chapter_draft))
      )
    )
    |> update_in(
      [:operation],
      &Map.merge(&1, ChapterMissionStep.scope_fields(Keyword.get(options, :planning_draft)))
    )
    |> put_quality_action_scope(
      Keyword.get(options, :quality_action_ref),
      Keyword.get(options, :quality_revision)
    )
    |> put_quality_feedback_scope(Keyword.get(options, :quality_feedback))
    |> put_current_plan_scope(run)
    |> put_selected_plan_scope(Keyword.get(options, :budget_selection))
    |> put_delivery_feedback(run, Keyword.get(options, :runtime_observations, []))
    |> AuthoringOperation.runtime_scope(run)
    |> AuthorContentRegistration.project_resolution(
      AuthorContentRegistration.source_resolution(request)
    )
  end

  defp goal_scope(goal, source_input_ref, finding) do
    scope = %{
      provenance: "application",
      version: field(goal, :version),
      source_input_ref: source_input_ref
    }

    if finding, do: Map.put(scope, :finding_source, finding), else: scope
  end

  defp put_selected_plan_scope(scope, nil), do: scope

  defp put_selected_plan_scope(scope, selected),
    do: put_in(scope, [:operation, :selected_plan_step_refs], Enum.map(selected, & &1.step_id))

  defp put_current_plan_scope(scope, run) do
    case NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run) do
      nil -> scope
      plan -> put_in(scope, [:operation, :current_plan], plan)
    end
  end

  defp put_delivery_feedback(scope, run, observations) do
    case NovelApplication.AgentObservationAssembler.current_deliveries(run, observations) do
      [] -> scope
      deliveries -> put_in(scope, [:operation, :delivered_candidates], deliveries)
    end
  end

  defp put_quality_action_scope(scope, nil, _grant), do: scope

  defp put_quality_action_scope(scope, ref, grant) do
    scope
    |> put_in([:operation, :author_action], %{kind: "revise_from_findings", ref: ref})
    |> put_in([:operation, :quality_revision], ProseRevisionService.scope_fields(grant))
  end

  defp put_quality_feedback_scope(scope, nil), do: scope

  defp put_quality_feedback_scope(scope, feedback),
    do: put_in(scope, [:operation, :quality_feedback], feedback)

  defp judgment_output_text do
    """
    ## 决策与输出契约
    普通文本回复使用非空 content，无固定开场或空行格式。
    禁止用“-”“—”“…”或仅标点/空白的占位内容作为最终答复。
    #{JudgmentToolContract.legal_combination_guidance()}
    读取请求使用 judgment_decision.explore + explore_request{tool,query}，不能直接调用探索目录里的 native tool。
    作者明确选章写作时，operation 中的使命材料与正文目标同属真实选章。若已有 chapter_mission，直接使用该使命；否则使用本轮开放的 chapter_mission 工具依据真实 mission_inputs 推导，等待校验后再写。正文须通过实际 chapter_read 确认目标及已有正文，不得更换作者所选章节。
    需要大纲规划时先用 judgment_decision.execute(plot_outline) 选择规划材料准备，不表示已生成大纲，不切换角色。准备后若开放 planning_mission，依据真实 mission_inputs 推导；若 Scope 已提供 planning_mission，按该使命和作者目标直接调用开放的 plot_outline，严格遵守 volume_scope（如有），只生成要求的卷/章层级和数量。未读对象不得猜 ref。可继续求证或询问，不重复准备。
    普通待采纳正文修订直接使用本轮开放的 revise_pending_artifact 工具；若当前 Scope 的 quality_revision 提供已受理质量动作、完整基线与授权区间，直接消费其材料引用和段 ID（不是额外读页），严格保持未授权字节，不另选对象或发现。一次作者质量动作只交付一个独立候选；复核反馈不授予再次修订。其他内容修订遵循 judgment_decision 工具契约。计划由 agent_plan_draft/revision 的独立参数契约承载。当前计划是工作组织，不是执行授权；真实结果返回后自主选择下一行动，不机械走游标。当前计划有未交付义务时不得声称完成。
    #{JudgmentToolContract.question_response_guidance()}
    工具调用必须使用原生 tool_calls；不得把“<tool_call>/<function=...>”这类伪工具文本写进 content，
    也不得用伪工具文本代替作者可见答复。
    """
  end

  defp decode_current_response(%{tool_calls: [call]} = result, :judgment, input, request) do
    case field(call, :name) do
      "world_building" ->
        decode_world_creation(result, call, input, request)

      name when name in ~w(character_design character_evolution plot_outline) ->
        decode_work_creation(result, call, input, request)

      name when name in ~w(chapter_mission planning_mission) ->
        decode_mission(result, call, input, request, name)

      "prose_writing" ->
        decode_prose_creation(result, call, input, request)

      "revise_pending_artifact" ->
        decode_pending_revision(result, call, input, request)

      _ ->
        decode(result, :judgment, input)
    end
  end

  defp decode_current_response(result, profile, input, _request),
    do: decode(result, profile, input)

  defp decode_pending_revision(result, call, input, request) do
    args = field(call, :arguments)
    run = get_in(input, [:options, :plan_run])
    ref = field(args, :pending_artifact_ref)
    author = %{turn_id: input.source_input_ref, text: input.author_text}

    judgment =
      normalized(
        "execute",
        %{
          capability: "revise_pending_artifact",
          pending_artifact_ref: ref,
          modification_scope: field(args, :modification_scope),
          target_segment_ids: field(args, :target_segment_ids),
          dialogue_goal: run && run.goal.text
        },
        call,
        result,
        nil,
        nil,
        input
      )

    with :ok <- validate_native_arguments(result),
         true <- pending_revision_available?(input),
         true <- ref in Keyword.get(input.options, :pending_prose_revision_targets, []),
         :ok <- AgentNarrativeSource.verify_tool_call(result, call),
         {:ok, {bound, task, binding, source_refs}} <-
           prepare_pending_revision(input, judgment, run, author, args, request) do
      creative = %CreativeRequest{
        request_id: field(call, :id),
        tool_name: "prose_writing",
        artifact_type: :prose_fragment,
        creative_brief: task.author_goal,
        source_turn_ref: input.source_input_ref,
        task: task
      }

      accept_pending_revision(
        CreativeProviderResult.from_native_response(result, creative, request, source_refs),
        bound,
        binding,
        %{
          task: task,
          actual_request: request,
          provider_result: result,
          source_observation_refs: source_refs,
          quality_revision: get_in(input, [:options, :quality_revision])
        }
      )
    else
      false -> {:error, :capability_not_available}
      error -> error
    end
  end

  defp prepare_pending_revision(input, judgment, run, author, args, request) do
    case get_in(input, [:options, :quality_revision]) do
      nil ->
        PendingArtifactWorkflow.prepare_native_revision(judgment, run, author, request)

      grant ->
        ProseRevisionService.bind_native_grant(
          run,
          get_in(input, [:options, :quality_action_input]),
          grant,
          judgment,
          args,
          request
        )
    end
  end

  defp accept_pending_revision(
         %CreativeProviderResult{status: :ok} = parsed,
         bound,
         binding,
         native
       ) do
    output = %{
      artifact_type: :prose_fragment,
      items: parsed.items,
      companion_artifacts: parsed.companion_artifacts
    }

    case NovelApplication.ArtifactAssembler.validate_localized_output(output, binding) do
      :ok ->
        {:ok,
         Map.merge(bound, %{
           action: "submit_candidate",
           artifact_type: "prose_fragment",
           native_candidate: native
         })}

      {:error, feedback} ->
        {:error,
         {:native_candidate_invalid, [%{code: feedback.reason_code, message: feedback.message}]}}
    end
  end

  defp accept_pending_revision(
         %CreativeProviderResult{status: :error, errors: errors},
         _bound,
         _binding,
         _native
       ),
       do: {:error, {:native_candidate_invalid, errors}}

  defp decode_world_creation(result, call, input, request) do
    args = field(call, :arguments)
    run = get_in(input, [:options, :plan_run])
    type = field(args, :artifact_type)

    with :ok <- validate_native_arguments(result),
         true <- creation_available?("world_building", input),
         :ok <- AgentNarrativeSource.verify_tool_call(result, call),
         {:ok, task} <-
           AuthoringTaskBuilder.for_world_building(%{
             artifact_type: type,
             workspace_id: field(request.run, :work_id),
             turn_id: input.source_input_ref,
             author_words: input.author_text,
             author_goal: run.goal.text,
             goal_source_ref: Map.get(run.goal, :source_ref),
             source_refs: [input.source_input_ref],
             native_request: request
           }) do
      accept_creation(result, call, input, request, task, %{
        capability: "world_building",
        artifact_type: type
      })
    else
      false -> {:error, :capability_not_available}
      error -> error
    end
  end

  defp decode_work_creation(result, call, input, request) do
    run = get_in(input, [:options, :plan_run])

    capability = field(call, :name)

    with :ok <- validate_native_arguments(result),
         true <- creation_available?(capability, input),
         :ok <- AgentNarrativeSource.verify_tool_call(result, call),
         {:ok, task} <-
           AuthoringTaskBuilder.for_creative_tool(capability, %{
             workspace_id: field(request.run, :work_id),
             turn_id: input.source_input_ref,
             author_words: input.author_text,
             author_goal: run.goal.text,
             goal_source_ref: Map.get(run.goal, :source_ref),
             source_refs: [input.source_input_ref],
             native_request: request
           }) do
      result
      |> accept_creation(call, input, request, task, %{capability: capability})
      |> attach_planning_candidate(capability, get_in(input, [:options, :planning_draft]))
    else
      false -> {:error, :capability_not_available}
      error -> error
    end
  end

  defp attach_planning_candidate({:ok, judgment}, "plot_outline", draft) do
    {:ok,
     update_in(
       judgment.native_candidate,
       &Map.merge(&1, %{
         planning_mission: NovelDomain.ChapterMission.to_map(draft.mission),
         volume_scope: draft.volume_scope
       })
     )}
  end

  defp attach_planning_candidate(result, _capability, _draft), do: result

  defp decode_mission(result, call, input, request, name) do
    {key, spec_key, kind, prepare, error_key} = mission_contract(name)
    run = get_in(input, [:options, :plan_run])
    spec = get_in(input, [:options, spec_key])

    with :ok <- validate_native_arguments(result),
         %{mission: nil} = draft <- get_in(input, [:options, key]),
         true <- Enum.any?(request.tools, &(&1.name == name)),
         sent_basis = ChapterMissionQualification.basis(request),
         :ok <-
           ChapterMissionQualification.qualify_returned_draft(
             prepare.(run, spec, nil, request, input.source_input_ref),
             draft,
             sent_basis
           ),
         {:ok, mission, meta} <- accept_mission(result, request, kind, error_key) do
      judgment =
        normalized(
          "derive_" <> name,
          %{},
          call,
          result,
          meta.narrative,
          meta.narrative_source,
          input
        )
        |> Map.merge(%{
          key => draft,
          mission: mission,
          mission_meta: meta,
          mission_basis: sent_basis
        })

      {:ok, judgment}
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :capability_not_available}
    end
  end

  defp mission_contract("chapter_mission"),
    do:
      {:chapter_draft, :chapter_draft_spec, :prose, &ChapterMissionStep.prepare_draft/5,
       :chapter_mission_invalid}

  defp mission_contract("planning_mission"),
    do:
      {:planning_draft, :planning_draft_spec, :planning, &ChapterMissionStep.prepare_planning/5,
       :planning_mission_invalid}

  defp accept_mission(result, request, kind, error_key) do
    case NovelApplication.ChapterMissionService.accept_native(result, request, kind) do
      {:ok, _, _} = accepted -> accepted
      {:error, {:mission_material_label_missing, _}} = missing -> missing
      {:error, reason} -> {:error, {error_key, reason}}
    end
  end

  defp decode_prose_creation(result, call, input, request) do
    args = field(call, :arguments)
    run = get_in(input, [:options, :plan_run])
    author = %{turn_id: input.source_input_ref, text: input.author_text}

    with :ok <- validate_native_arguments(result),
         true <- creation_available?("prose_writing", input),
         :ok <- AgentNarrativeSource.verify_tool_call(result, call),
         {:ok, task, source_refs} <-
           NovelApplication.TurnExecutionService.bind_native_prose(args, run, author, request) do
      attrs =
        args
        |> NovelDomain.AgentNextStepDecision.execution_parameters()
        |> Map.put(:capability, "prose_writing")
        |> Map.put(:target_chapter_ref, task.scope[:target_chapter_ref])

      result
      |> accept_creation(call, input, request, task, attrs, source_refs)
      |> attach_native_chapter_mission(get_in(input, [:options, :chapter_draft, :mission]))
    else
      false -> {:error, :capability_not_available}
      error -> error
    end
  end

  defp attach_native_chapter_mission({:ok, judgment}, mission) when not is_nil(mission) do
    {:ok,
     put_in(
       judgment,
       [:native_candidate, :chapter_mission],
       NovelDomain.ChapterMission.to_map(mission)
     )}
  end

  defp attach_native_chapter_mission(result, _mission), do: result

  defp accept_creation(result, call, input, request, task, attrs, source_refs \\ nil) do
    creative = %CreativeRequest{
      request_id: field(call, :id),
      tool_name: attrs.capability,
      artifact_type: task.output_contract.artifact_type,
      creative_brief: task.author_goal,
      source_turn_ref: input.source_input_ref,
      task: task
    }

    args = field(call, :arguments)
    run = get_in(input, [:options, :plan_run])
    observations = Keyword.get(input.options, :runtime_observations, [])

    with {:ok, plan_ref} <-
           NovelApplication.AgentObservationAssembler.candidate_plan_ref(
             run,
             observations,
             attrs.capability,
             task.output_contract.artifact_type,
             field(args, :plan_step_ref)
           ),
         %CreativeProviderResult{status: :ok} <-
           CreativeProviderResult.from_native_response(result, creative, request, source_refs) do
      judgment =
        normalized("submit_candidate", attrs, call, result, nil, nil, input)
        |> Map.merge(NovelDomain.AgentNextStepDecision.execution_parameters(attrs))
        |> Map.put(:native_candidate, %{
          task: task,
          actual_request: request,
          provider_result: result,
          source_observation_refs: source_refs,
          plan_step_ref: plan_ref,
          continue_after_delivery: field(args, :continue_after_delivery) == true
        })

      {:ok, judgment}
    else
      %CreativeProviderResult{status: :error, errors: errors} ->
        {:error, {:native_candidate_invalid, errors}}

      {:error, _} = error ->
        error
    end
  end

  defp decode(result, profile, input) when is_map(result) do
    calls = field(result, :tool_calls) || []

    options = Map.get(input, :options, [])

    with :ok <- validate_native_arguments(result),
         :ok <- validate_tools(calls, profile) do
      decode_calls(calls, result, profile, input, options)
    end
  end

  defp decode(_, _, _), do: {:error, :invalid_judgment_result}

  defp decode_calls(calls, result, profile, input, options) do
    if profile == :judgment and calls != [] and Enum.all?(calls, &exploration_call?/1) do
      decode_explorations(calls, result, input, options)
    else
      decode_control(calls, result, profile, input, options)
    end
  end

  defp exploration_call?(call),
    do: field(call, :name) == tool_name() and field(field(call, :arguments), :action) == "explore"

  defp decode_explorations(calls, result, input, options) do
    requests =
      Enum.map(calls, fn call ->
        request = field(field(call, :arguments), :explore_request)

        %{
          tool_call_id: field(call, :id),
          tool: field(request, :tool),
          query: field(request, :query)
        }
      end)

    with :ok <- validate_content_location(result, hd(calls), :none),
         :ok <- AgentNarrativeSource.verify_tool_calls(result, calls),
         :ok <- ExplorationPolicy.validate_requests(requests, options) do
      judgment = normalized("explore", %{}, nil, result, nil, nil, input)
      {:ok, Map.put(judgment, :explore_requests, requests)}
    end
  end

  defp decode_control(calls, result, profile, input, options) do
    with {:ok, operation, args, call} <- operation(calls, profile),
         {:ok, text, source} <- narrative(operation, result, call, args),
         :ok <- validate_operation(operation, args, options) do
      judgment = normalized(operation, args, call, result, text, source, input)
      validate_inline_plan(judgment, input)
    end
  end

  defp validate_native_arguments(result) do
    case NativeToolExchange.argument_feedback(result) do
      nil -> :ok
      feedback -> {:error, {:invalid_native_tool_arguments, feedback}}
    end
  end

  defp validate_tools(calls, profile) do
    case JudgmentToolContract.validate(calls, profile) do
      {:error, :invalid_tool_arguments} -> registration_schema_error(calls, profile)
      result -> result
    end
  end

  defp registration_schema_error([call], profile) do
    args = field(call, :arguments)

    if field(call, :name) == "register_author_content" and is_map(args) and
         field(args, :author_content_source_ref) in [nil, ""] do
      {:error, {:author_content_registration_invalid, :source_required}}
    else
      JudgmentToolContract.invalid_tool_arguments_detail([call], profile)
    end
  end

  defp registration_schema_error(calls, profile) when is_list(calls) do
    JudgmentToolContract.invalid_tool_arguments_detail(calls, profile)
  end

  defp validate_inline_plan(judgment, input) do
    case {inline_plan_call(judgment.provider_result), get_in(input, [:options, :plan_run])} do
      {nil, _run} ->
        {:ok, judgment}

      {_call, nil} ->
        {:error, :plan_run_required}

      {call, run} ->
        name = field(call, :name)
        result = Map.put(judgment.provider_result, :tool_calls, [call])

        with :ok <- plan_operation_available(name, run),
             {:ok, plan, meta} <-
               NovelApplication.AgenticPlanDraftPlanner.plan_from_result(run, result,
                 proposal: get_in(input, [:options, :plan_proposal]),
                 tool_name: name
               ),
             :ok <- ExplorationPolicy.validate_inline_plan(plan, Map.get(input, :options, [])),
             :ok <- validate_delivered_plan_revision(name, run, plan, input) do
          {:ok, %{judgment | plan_result: %{plan: plan, meta: Map.put(meta, :tool_name, name)}}}
        end
    end
  end

  defp plan_operation_available("agent_plan_draft", run) do
    if is_nil(NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run)),
      do: :ok,
      else: {:error, :plan_already_drafted}
  end

  defp plan_operation_available("agent_plan_revision", run) do
    cond do
      is_nil(NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run)) ->
        {:error, :plan_run_required}

      not NovelApplication.AgentRunBudget.replan_available?(run) ->
        {:error, :replan_budget_exhausted}

      true ->
        :ok
    end
  end

  defp validate_delivered_plan_revision("agent_plan_revision", run, plan, input) do
    NovelApplication.AgentObservationAssembler.validate_delivered_plan_revision(
      run,
      plan,
      Keyword.get(input.options, :runtime_observations, [])
    )
  end

  defp validate_delivered_plan_revision(_, _, _, _), do: :ok

  defp inline_plan_call(result),
    do:
      Enum.find(
        field(result, :tool_calls) || [],
        &(field(&1, :name) in ~w(agent_plan_draft agent_plan_revision))
      )

  defp operation([], :judgment), do: {:ok, "reply", %{}, nil}

  defp operation([call], _) do
    args = field(call, :arguments)

    with {:ok, operation} <- tool_operation(field(call, :name), args),
         do: {:ok, operation, args, call}
  end

  defp operation(_, _), do: {:error, :invalid_tool_combination}

  defp tool_operation("judgment_decision", args), do: {:ok, field(args, :action)}

  defp tool_operation(name, _args) do
    case name do
      name when name in ~w(agent_plan_draft agent_plan_revision) -> {:ok, "plan"}
      "ask_author" -> {:ok, "await_author"}
      "register_author_content" -> {:ok, "author_content_registration"}
      "propose_creative_directions" -> {:ok, "creative_directions"}
      "propose_work_profile_revision" -> {:ok, "work_profile_revision"}
      "report_capability_gap" -> {:ok, "capability_gap"}
      _ -> {:error, :invalid_tool_combination}
    end
  end

  defp validate_operation("execute", args, options),
    do: validate_execute_capability(field(args, :capability), args, options)

  defp validate_operation("work_profile_revision", args, _options),
    do: JudgmentToolContract.validate_work_profile_revision(args)

  defp validate_operation("await_author", args, _options),
    do: JudgmentToolContract.validate_question_options(field(args, :options))

  defp validate_operation("capability_gap", args, options) do
    exploration =
      if Keyword.get(options, :explore, false),
        do: Keyword.get(options, :explore_tools, []),
        else: []

    allowed =
      Keyword.get(options, :capabilities, []) ++
        exploration ++
        Keyword.fetch!(options, :offered_tools)

    invalid = Enum.reject(field(args, :alternative_operation_refs) || [], &(&1 in allowed))

    if invalid == [],
      do: :ok,
      else:
        {:error,
         {:invalid_alternative_operation_refs,
          %{unavailable_refs: invalid, allowed_operation_refs: allowed}}}
  end

  defp validate_operation(_, _, _), do: :ok

  defp validate_execute_capability(capability, _args, options)
       when capability in ~w(world_building character_design character_evolution prose_writing) do
    if capability in Keyword.get(options, :capabilities, []),
      do: {:error, :direct_candidate_required},
      else: {:error, :capability_not_available}
  end

  defp validate_execute_capability("plot_outline" = capability, args, options) do
    if Keyword.get(options, :planning_draft),
      do: {:error, :planning_prepared},
      else: validate_execute_available(capability, args, options)
  end

  defp validate_execute_capability("revise_pending_artifact" = capability, args, options) do
    if field(args, :pending_artifact_ref) in Keyword.get(
         options,
         :pending_prose_revision_targets,
         []
       ),
       do: {:error, :direct_pending_revision_required},
       else: validate_execute_available(capability, args, options)
  end

  defp validate_execute_capability(capability, args, options),
    do: validate_execute_available(capability, args, options)

  defp validate_execute_available(capability, args, options) do
    targets =
      Map.merge(
        Keyword.get(options, :pending_artifact_targets, %{}),
        Keyword.get(options, :adopted_content_targets, %{})
      )

    if capability in Keyword.get(options, :capabilities, []) do
      validate_execute_targets(args, targets)
    else
      {:error, :capability_not_available}
    end
  end

  defp validate_execute_targets(args, targets) do
    with :ok <- JudgmentDecisionToolContract.validate_execute_target_fields(args),
         do: PendingArtifactWorkflow.validate(args, targets)
  end

  defp narrative(_operation, result, nil, _args),
    do: content_narrative(result, field(result, :content))

  defp narrative(_operation, result, call, args) do
    location = JudgmentToolContract.narrative_location(field(call, :name), args)

    with :ok <- validate_content_location(result, call, location),
         :ok <- AgentNarrativeSource.verify_tool_call(result, call) do
      case location do
        :content -> control_content_narrative(result, field(result, :content))
        :optional_content -> optional_content_narrative(result, field(result, :content))
        :none -> {:ok, nil, nil}
        {:tool_field, key} -> tool_narrative(result, call, args, key)
      end
    end
  end

  defp validate_content_location(_result, _call, location)
       when location in [:content, :optional_content], do: :ok

  defp validate_content_location(_result, _call, :invalid),
    do: {:error, :invalid_tool_combination}

  defp validate_content_location(result, call, _location) do
    if field(result, :content) in [nil, ""] do
      :ok
    else
      reason =
        if field(call, :name) == "ask_author",
          do: :author_question_content_conflict,
          else: :author_narrative_content_conflict

      {:error, reason}
    end
  end

  defp optional_content_narrative(_result, text) when text in [nil, ""],
    do: {:ok, nil, nil}

  defp optional_content_narrative(result, text), do: control_content_narrative(result, text)

  defp control_content_narrative(result, text) do
    valid? =
      nonblank?(text) and not contentless?(text) and
        not Enum.any?(String.split(text, "\n"), &provider_placeholder_line?/1)

    if valid? do
      with :ok <- Text.validate_narrative(text),
           {:ok, source} <- AgentNarrativeSource.from_provider_result(result, text),
           do: {:ok, text, source}
    else
      {:error, :judgment_narrative_required}
    end
  end

  defp content_narrative(result, text) do
    case sanitize_visible_content(text) do
      nil ->
        {:error, :judgment_narrative_required}

      visible ->
        with :ok <- Text.validate_narrative(visible),
             {:ok, source} <- AgentNarrativeSource.from_provider_result(result, visible),
             do: {:ok, visible, source}
    end
  end

  # 厂商/网关在只有私有推理时会返回 "[assistant reasoning omitted]" 之类的占位行；
  # 它不是作者内容，不能展示、也不能当作非空回复。纯占位 → 视为空内容（走纠错），
  # 占位行+真实文本 → 去掉占位行并保留可追溯的真实字节（仍是 provider output 子串）。
  @provider_placeholder_lines [
    "[assistant reasoning omitted]",
    "[assistant reasoning internal]"
  ]

  defp sanitize_visible_content(text) when is_binary(text), do: sanitize_visible_lines(text)
  defp sanitize_visible_content(_text), do: nil

  # 在正文解释前拒收伪工具传输；不将原始文本解析或升级为实际调用。
  defp validate_content_transport(result) do
    text = field(result, :content)

    if is_binary(text) and Regex.match?(~r/<\/?tool_call\b|<function=|parameter\s*=/iu, text) do
      {:error, :tool_call_in_content}
    else
      :ok
    end
  end

  defp sanitize_visible_lines(text) do
    lines = String.split(text, "\n")

    if Enum.any?(lines, &provider_placeholder_line?/1) do
      cleaned =
        lines
        |> Enum.reject(&provider_placeholder_line?/1)
        |> Enum.join("\n")
        |> String.trim()

      cond do
        cleaned == "" -> nil
        contentless?(cleaned) -> nil
        true -> cleaned
      end
    else
      # 没有占位行时保持 provider 输出字节不变（N-NARR 绑定与既有空白语义）；
      # 但纯占位/仅标点内容（如 "-"）视为空内容。
      if contentless?(text), do: nil, else: text
    end
  end

  # 仅空白/标点/符号的内容（如 "-"、"…"）不是作者可见答复，视为空内容走有界纠错。
  defp contentless?(text),
    do: String.replace(text, ~r/[\s\p{P}\p{S}]/u, "") == ""

  defp provider_placeholder_line?(line) do
    trimmed = String.trim(line)

    trimmed in @provider_placeholder_lines or
      Regex.match?(~r/^\[.*assistant reasoning.*\]$/iu, trimmed)
  end

  defp tool_narrative(result, call, args, key) do
    text = field(args, key)

    if nonblank?(text) do
      with :ok <- Text.validate_narrative(text),
           {:ok, source} <-
             AgentNarrativeSource.from_tool_call_narrative(result, field(call, :name), text, key),
           do: {:ok, text, source}
    else
      {:error, :judgment_narrative_required}
    end
  end

  defp nonblank?(text), do: is_binary(text) and String.trim(text) != ""

  defp normalized(operation, args, call, result, text, source, input) do
    judgment = %{
      action: operation,
      capability: field(args, :capability),
      artifact_type: field(args, :artifact_type),
      change_plan: field(args, :change_plan),
      frame_type: frame_type(operation),
      pending_artifact_ref: field(args, :pending_artifact_ref),
      adopted_content_ref: field(args, :adopted_content_ref),
      modification_scope: field(args, :modification_scope),
      target_segment_ids: field(args, :target_segment_ids),
      character_ref: field(args, :character_ref),
      narrative_role: field(args, :narrative_role),
      exclusive_protagonist: field(args, :exclusive_protagonist),
      explore_requests: [],
      candidate_directions: field(args, :candidate_directions) || [],
      profile_revision: profile_revision_args(args),
      author_content_source_ref: field(args, :author_content_source_ref),
      question: field(args, :question),
      options: field(args, :options) || [],
      reason_codes: field(args, :reason_codes) || [],
      missing_effect: field(args, :missing_effect),
      tool_call_id: field(call, :id),
      provider_result: result,
      plan_result: nil,
      author_input: Map.get(input, :author_text),
      model_interpretation_status: if(operation == "reply", do: "not_provided", else: "provided")
    }

    case operation do
      "explore" ->
        judgment

      _ ->
        Map.merge(judgment, %{
          dialogue_goal: field(args, :dialogue_goal),
          narrative: text,
          narrative_source: source,
          reply_record: reply_record(operation, args, result, text, source, input)
        })
    end
  end

  defp reply_record(operation, args, result, text, source, input) do
    observations = input[:observations] || []

    %{
      provider_call_ref: field(field(result, :provider_output), :provider_call_ref),
      author_narrative_source: source,
      task_policy_version: AuthoringTaskPolicy.version(),
      protocol_version: JudgmentToolContract.version(),
      source_input_ref: input[:source_input_ref],
      exploration_call_count: length(observations),
      observation_refs: Enum.flat_map(observations, &(&1[:refs] || [])),
      raw_content: text
    }
    |> Map.merge(reply_kind_fields(operation, args))
    |> Map.merge(reply_provenance(input))
  end

  defp reply_kind_fields(operation, args) do
    reply? = operation == "reply"

    %{
      response_kind: if(reply?, do: "plain_text", else: "structured_tool"),
      model_interpretation_status: if(reply?, do: "not_provided", else: "provided"),
      model_interpretation: if(reply?, do: nil, else: args)
    }
  end

  # B27 §9 / VS-00M §5.3: execution history is distinct from the actual
  # qualified observation leaves supplied to this physical model request.
  defp reply_provenance(input) do
    observations = Map.fetch!(input, :supplied_observations)

    %{
      supplied_context_refs: input[:supplied_context_refs] || [],
      available_context_refs: input[:available_context_refs] || [],
      supplied_observation_refs: observations |> Enum.flat_map(& &1.source_refs) |> Enum.uniq(),
      coverage: Enum.map(observations, &reply_observation_coverage/1),
      unavailable_sources: input[:unavailable_sources] || [],
      rendered_context_sections: input[:rendered_context_sections] || []
    }
  end

  defp reply_observation_coverage(observation) do
    observation
    |> Map.take([
      :status,
      :source_refs,
      :versions,
      :coverage,
      :omissions,
      :next_offset,
      :provenance,
      :call_id
    ])
    |> Map.merge(%{
      tool: get_in(observation, [:content, "tool"]),
      observation_ref: get_in(observation, [:content, "observation_ref"])
    })
  end

  defp profile_revision_args(args) do
    %{
      title: field(args, :title),
      body: field(args, :body),
      field: field(args, :field),
      value: field(args, :value)
    }
  end

  defp frame_type("creative_directions"), do: "creative_exploration"
  defp frame_type("work_profile_revision"), do: "execution_candidate"
  defp frame_type("capability_gap"), do: "capability_gap"
  defp frame_type(_), do: "casual_reply"
  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, to_string(key)))
  defp field(_, _), do: nil
end
