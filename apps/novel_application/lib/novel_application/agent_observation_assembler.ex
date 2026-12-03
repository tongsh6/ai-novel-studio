defmodule NovelApplication.AgentObservationAssembler do
  @moduledoc """
  Builds compact sourced AgentObservation values from step TurnResult data.
  """

  alias NovelCommon.Contracts.ToolOutputContract
  alias NovelDomain.AgentObservation

  @spec from_turn_result(map(), map()) :: [AgentObservation.t()]
  def from_turn_result(turn_result, %{run_id: run_id, step_id: step_id} = binding)
      when is_map(turn_result) do
    case tool_name(turn_result) do
      "character_roster" ->
        [character_roster_observation(turn_result, run_id, step_id)]

      "character_design" ->
        [artifact_observation(turn_result, run_id, step_id, "角色草稿")]

      "prose_writing" ->
        [artifact_observation(turn_result, run_id, step_id, "正文草稿")]

      "plot_outline" ->
        [artifact_observation(turn_result, run_id, step_id, "大纲草稿")]

      "character_evolution" ->
        [artifact_observation(turn_result, run_id, step_id, "角色演化记忆草稿")]

      "world_building" ->
        [artifact_observation(turn_result, run_id, step_id, "世界设定草稿")]

      _ ->
        []
    end
    |> Enum.reject(&is_nil/1)
    |> Enum.map(&attach_plan_delivery(&1, turn_result, binding))
    |> Enum.map(&attach_main_delivery(&1, turn_result, binding))
  end

  # Cursor is navigation only. A current goal needs a delivered primary result for
  # every creative step; a revised plan can retain a matching completed prefix.
  def completion_evidence(run, snapshot) do
    observations = run |> delivery_matches(snapshot) |> Enum.map(&elem(&1, 1))

    if Enum.all?(observations, &match?(%AgentObservation{}, &1)),
      do: Enum.map(observations, & &1.observation_id),
      else: []
  end

  def delivery_matches(run, snapshot) do
    observations =
      if field(run.plan, :goal_version) == run.goal.version and
           field(run.plan, :run_ref) == run.run_id,
         do: Map.get(snapshot, :observations, []),
         else: []

    run.plan
    |> field(:steps)
    |> List.wrap()
    |> required_delivery_steps()
    |> Enum.map(fn step ->
      {step, Enum.find(observations, &delivered_step?(&1, run, step))}
    end)
  end

  @doc "当前主 Agent 的预算选择只绑定原目标及原计划版本，已执行义务以真实回执为准。"
  def budget_selection(
        %{
          profile_ref: "judgment_loop_v1",
          goal: %{version: goal},
          plan_ref: ref,
          plan_version: version
        } = run,
        %{
          selection_scope: %{
            goal_version: goal,
            plan_ref: ref,
            plan_version: version,
            selected_step_refs: selected
          }
        }
      ) do
    case NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run) do
      %{steps: steps} -> Enum.filter(steps, &(&1.step_id in selected and &1.status != "done"))
      nil -> nil
    end
  end

  def budget_selection(_, _), do: nil

  @doc "Current plan obligations are settled only by real committed delivery observations."
  def incomplete_plan_delivery?(run, observations) do
    if NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run) do
      Enum.any?(delivery_matches(run, %{observations: observations}), fn {_step, result} ->
        is_nil(result)
      end)
    else
      false
    end
  end

  @doc "修订可以调整剩余计划，已经实际完成的步骤保留内容、身份与相对顺序。"
  def validate_delivered_plan_revision(run, plan, observations) do
    current = refresh_main_plan(run, observations)
    completed = Enum.filter(field(current.plan, :steps), &(field(&1, :status) in [:done, "done"]))
    ids = MapSet.new(completed, &field(&1, :step_id))
    retained = Enum.filter(plan.steps, &MapSet.member?(ids, field(&1, :step_id)))

    if Enum.map(retained, &step_identity/1) == Enum.map(completed, &step_identity/1),
      do: :ok,
      else: {:error, :completed_plan_delivery_changed}
  end

  defp step_identity(step), do: step |> NovelCommon.RequestIR.json_value() |> Map.delete("status")

  @doc "Bind a unique matching unfulfilled obligation to the actual candidate result, never to a cursor."
  def current_delivery_binding(run, snapshot, result, runtime_step_ref, plan_step_ref \\ nil) do
    base = %{run_id: run.run_id, step_id: runtime_step_ref, goal_version: run.goal.version}

    if NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run) do
      candidates =
        run
        |> delivery_matches(snapshot)
        |> Enum.filter(fn {step, delivered} ->
          is_nil(delivered) and
            (is_nil(plan_step_ref) or field(step, :step_id) == plan_step_ref) and
            matches_current_result?(run, step, result, runtime_step_ref)
        end)

      case candidates do
        [{step, nil}] -> plan_binding(run, runtime_step_ref, step)
        _ -> base
      end
    else
      base
    end
  end

  @doc "Resolve the model's plan obligation before execution without treating it as a grant."
  def candidate_plan_ref(run, observations, tool, type, ref) do
    if NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run) do
      matching =
        Enum.filter(delivery_matches(run, %{observations: observations}), fn {step, _} ->
          field(step, :target_tool_ref) == tool and
            NovelApplication.AuthoringTaskBuilder.plan_output_artifact_type(
              tool,
              field(step, :artifact_type)
            ) == type
        end)

      pending = for {step, nil} <- matching, do: field(step, :step_id)
      resolve_candidate_plan_ref(ref, matching, pending)
    else
      if is_nil(ref), do: {:ok, nil}, else: {:error, :plan_step_ref_invalid}
    end
  end

  defp resolve_candidate_plan_ref(nil, [], []), do: {:ok, nil}
  defp resolve_candidate_plan_ref(nil, _, [ref]), do: {:ok, ref}
  defp resolve_candidate_plan_ref(nil, _, [_ | _]), do: {:error, :plan_step_ref_required}

  defp resolve_candidate_plan_ref(ref, _, pending) do
    if ref in pending, do: {:ok, ref}, else: {:error, :plan_step_ref_invalid}
  end

  @doc "Actual committed deliveries for the current goal, not new authorizations."
  def current_deliveries(%{goal: %{version: version}, run_id: run_id} = run, observations) do
    for %AgentObservation{run_ref: ^run_id, step_ref: step, structured_payload: payload} <-
          observations,
        step in run.completed_step_refs,
        delivery when is_map(delivery) <- [field(payload, :main_delivery)],
        field(delivery, :goal_version) == version do
      delivery
      |> NovelCommon.RequestIR.json_value()
      |> Map.put("plan_step_ref", field(field(payload, :plan_delivery), :plan_step_ref))
    end
  end

  def current_deliveries(_, _), do: []

  @doc "Derive the existing AgentPlan statuses from actual committed observations."
  def refresh_main_plan(%{profile_ref: "judgment_loop_v1"} = run, observations) do
    if NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run) do
      delivered = delivered_step_ids(run, observations)

      steps = Enum.map(field(run.plan, :steps), &refresh_step(&1, run, observations, delivered))

      %{run | plan: put_field(run.plan, :steps, steps)}
    else
      run
    end
  end

  def refresh_main_plan(run, _), do: run

  defp delivered_step_ids(run, observations) do
    for {step, %AgentObservation{}} <- delivery_matches(run, %{observations: observations}),
        do: field(step, :step_id)
  end

  defp refresh_step(step, run, observations, delivered) do
    done = field(step, :step_id) in delivered or current_read_completed?(run, observations, step)
    put_field(step, :status, if(done, do: :done, else: :pending))
  end

  @doc "一次真实读取至多履行一个当前计划项；绑定随观察一起提交。"
  def bind_plan_reads(observations, run, stage_state) do
    case NovelApplication.AgenticPlanDraftPlanner.current_goal_plan(run) do
      nil ->
        observations

      plan ->
        pending =
          budget_selection(run, stage_state) || Enum.reject(plan.steps, &(&1.status == "done"))

        {bound, _remaining} = Enum.map_reduce(observations, pending, &bind_plan_read(&1, &2, run))
        bound
    end
  end

  defp bind_plan_read(observation, steps, run) do
    with {_, _} = read <- read_operation(observation, run),
         step when not is_nil(step) <- Enum.find(steps, &(plan_read_operation(&1) == read)) do
      binding = %{plan_ref: run.plan_ref, plan_step_ref: field(step, :step_id)}
      {put_in(observation.structured_payload[:plan_read], binding), List.delete(steps, step)}
    else
      _ -> {observation, steps}
    end
  end

  defp read_operation(%AgentObservation{run_ref: id, structured_payload: payload}, %{
         run_id: id,
         goal: %{version: version}
       }) do
    if field(payload, :goal_version) == version and
         field(payload, :stage) in [:exploration_observed, "exploration_observed"] and
         read_query_fulfilled?(payload) do
      {field(payload, :tool), field(payload, :query)}
    end
  end

  defp read_operation(_, _), do: nil

  # 计划步骤绑定本次明确请求的页；后续材料资格仍由观察本身的范围、版本和 next_offset 决定。
  defp read_query_fulfilled?(payload) do
    case {field(payload, :outcome), field(payload, :next_offset)} do
      {outcome, nil} when outcome in ~w(observed empty_result) -> true
      {outcome, _} when outcome in ~w(observed partial) -> returned_read_page?(payload)
      _ -> false
    end
  end

  defp returned_read_page?(payload) do
    coverage = field(payload, :coverage)

    match?([_ | _], field(payload, :source_refs)) and
      case {field(payload, :prose_range), field(coverage, :range)} do
        {prose, _} when is_map(prose) ->
          nonempty_page_range?(:one_based_inclusive, field(prose, :start), field(prose, :end))

        {_, message} when is_map(message) ->
          nonempty_page_range?(
            :zero_based_exclusive,
            field(message, :start),
            field(message, :end_exclusive)
          )

        _ ->
          count =
            field(coverage, :returned_items) ||
              field(field(coverage, :summary), :returned_graphemes)

          is_integer(count) and count > 0
      end
  end

  defp nonempty_page_range?(:one_based_inclusive, first, last)
       when is_integer(first) and is_integer(last),
       do: first >= 1 and last >= first

  defp nonempty_page_range?(:zero_based_exclusive, start, stop)
       when is_integer(start) and is_integer(stop),
       do: start >= 0 and stop > start

  defp nonempty_page_range?(_, _, _), do: false

  defp plan_read_operation(step) do
    if field(step, :kind) in [:explore, "explore"],
      do: {field(step, :target_tool_ref), field(step, :exploration_query)}
  end

  defp current_read_completed?(run, observations, step) do
    operation = plan_read_operation(step)

    Enum.any?(observations, fn observation ->
      binding = field(observation.structured_payload, :plan_read)

      is_tuple(operation) and read_operation(observation, run) == operation and
        observation.step_ref in run.completed_step_refs and
        field(binding, :plan_ref) == run.plan_ref and
        field(binding, :plan_step_ref) == field(step, :step_id)
    end)
  end

  defp matches_current_result?(run, step, result, runtime_step_ref) do
    binding = plan_binding(run, runtime_step_ref, step)

    expected =
      NovelApplication.AuthoringTaskBuilder.plan_output_artifact_type(
        field(step, :target_tool_ref),
        field(step, :artifact_type)
      )

    case plan_delivery(result, binding) do
      %{tool_name: tool, artifact_type: ^expected, artifacts: artifacts} ->
        tool == field(step, :target_tool_ref) and not is_nil(expected) and
          Enum.all?(artifacts, &matches_target?(&1, step))

      _ ->
        false
    end
  end

  def required_delivery_steps(steps) do
    Enum.filter(steps, fn step ->
      field(step, :write_intent) in [:tentative, "tentative"] or
        field(step, :target_tool_ref) in ~w(character_design character_evolution plot_outline world_building prose_writing)
    end)
  end

  defp delivered_step?(
         %AgentObservation{observation_type: :artifact_created} = observation,
         run,
         step
       ) do
    delivery = field(observation.structured_payload, :plan_delivery)

    observation.run_ref == run.run_id and
      observation.step_ref in run.completed_step_refs and
      delivery_matches_step?(delivery, observation, run, step)
  end

  defp delivered_step?(_, _, _), do: false

  defp delivery_matches_step?(delivery, observation, run, step) when is_map(delivery) do
    target = field(step, :target_tool_ref)

    expected_type =
      NovelApplication.AuthoringTaskBuilder.plan_output_artifact_type(
        target,
        field(step, :artifact_type)
      )

    artifacts = field(delivery, :artifacts) || []

    field(delivery, :plan_ref) == field(run.plan, :plan_id) and
      field(delivery, :plan_step_ref) == field(step, :step_id) and
      field(delivery, :goal_version) == run.goal.version and
      field(delivery, :tool_name) == target and
      field(delivery, :tool_result_ref) == observation.source_ref and
      delivered_artifacts_match?(delivery, expected_type, artifacts, step)
  end

  defp delivery_matches_step?(_, _, _, _), do: false

  defp delivered_artifacts_match?(delivery, expected_type, artifacts, step) do
    not is_nil(expected_type) and
      to_string(field(delivery, :artifact_type)) == to_string(expected_type) and
      artifacts != [] and Enum.all?(artifacts, &matches_target?(&1, step))
  end

  defp matches_target?(artifact, step) do
    chapter_ref = field(step, :target_chapter_ref)
    chapter = field(step, :target_chapter)
    intent = field(step, :authoring_intent)

    chapter_matches =
      cond do
        present_ref?(chapter_ref) -> field(artifact, :target_chapter_ref) == chapter_ref
        present_ref?(chapter) -> field(artifact, :target_chapter) == chapter
        true -> true
      end

    chapter_matches and
      (is_nil(intent) or
         normalize_intent(intent) == normalize_intent(field(artifact, :authoring_intent)))
  end

  defp normalize_intent(intent) when intent in [nil, :none, "none"], do: nil
  defp normalize_intent(intent), do: to_string(intent)

  @doc "Bind an admitted creative plan step to its real successful result before commit."
  def bind_step_delivery(
        {:ok,
         %{
           step: %NovelDomain.AgentStep{status: :completed} = step,
           turn_result: result,
           observations: observations
         } = facts},
        run,
        %{write_intent: :tentative, target_tool_ref: target, reason_codes: codes}
      )
      when is_map(result) and is_list(observations) do
    planned =
      run.plan
      |> field(:steps)
      |> List.wrap()
      |> Enum.filter(fn planned_step ->
        id = field(planned_step, :step_id)

        present_ref?(id) and field(planned_step, :target_tool_ref) == target and
          "plan_step:#{id}" in codes
      end)

    case planned do
      [planned_step] ->
        binding = plan_binding(run, step.step_id, planned_step)

        if current_step_result?(run, step, result, target) do
          bound = Enum.map(observations, &attach_plan_delivery(&1, result, binding))
          {:ok, %{facts | observations: bound}}
        else
          {:ok, facts}
        end

      _ ->
        {:ok, facts}
    end
  end

  def bind_step_delivery(result, _run, _decision), do: result

  defp current_step_result?(run, step, result, target) do
    step.run_ref == run.run_id and field(run.plan, :run_ref) == run.run_id and
      field(run.plan, :goal_version) == run.goal.version and tool_name(result) == target and
      step.tool_result_ref == field(field(result, :tool_result), :tool_result_id)
  end

  @doc "Bind a result to a real plan obligation; the delivery step can be later than execution."
  def plan_binding(run, runtime_step_ref, planned_step) do
    %{
      run_id: run.run_id,
      step_id: runtime_step_ref,
      goal_version: run.goal.version,
      plan_ref: field(run.plan, :plan_id),
      plan_step_ref: field(planned_step, :step_id)
    }
  end

  # 只在真实交付事务接受同一结果时保留本次计划产出的证据。
  # 原观察仍供其它消费者使用；不将未提交或复用的不同结果归给本步。
  def confirm_plan_delivery(observations, turn_result) do
    Enum.map(observations, fn
      %AgentObservation{structured_payload: payload} = observation ->
        payload =
          payload
          |> confirm_delivery(:plan_delivery, &plan_delivery(turn_result, &1))
          |> confirm_delivery(:main_delivery, &main_delivery(turn_result, &1.goal_version))

        %{observation | structured_payload: payload}

      observation ->
        observation
    end)
  end

  defp confirm_delivery(payload, key, actual) do
    case payload[key] do
      nil -> payload
      delivery -> if actual.(delivery) == delivery, do: payload, else: Map.delete(payload, key)
    end
  end

  defp attach_main_delivery(
         %AgentObservation{observation_type: :artifact_created} = observation,
         result,
         %{goal_version: version}
       ) do
    case main_delivery(result, version) do
      nil ->
        observation

      delivery ->
        %{
          observation
          | structured_payload: Map.put(observation.structured_payload, :main_delivery, delivery)
        }
    end
  end

  defp attach_main_delivery(observation, _, _), do: observation

  defp main_delivery(result, version) when is_map(result) do
    tool = field(result, :tool_result)
    refs = artifact_refs(result)
    ref = field(tool, :tool_result_id)

    if field(tool, :status) in [:succeeded, "succeeded"] and present_ref?(ref) and refs != [] do
      %{
        goal_version: version,
        tool_name: field(tool, :tool_name),
        tool_result_ref: ref,
        turn_ref: field(result, :turn_id),
        artifact_refs: refs
      }
    end
  end

  defp main_delivery(_, _), do: nil

  defp attach_plan_delivery(
         %AgentObservation{
           observation_type: :artifact_created,
           run_ref: run_id,
           step_ref: step_id
         } = observation,
         result,
         %{run_id: run_id, step_id: step_id} = binding
       ) do
    case plan_delivery(result, binding) do
      nil ->
        observation

      delivery ->
        %{
          observation
          | structured_payload: Map.put(observation.structured_payload, :plan_delivery, delivery)
        }
    end
  end

  defp attach_plan_delivery(observation, _result, _binding), do: observation

  defp plan_delivery(result, %{
         plan_ref: plan_ref,
         plan_step_ref: plan_step_ref,
         goal_version: goal_version
       })
       when is_map(result) and is_binary(plan_ref) and is_binary(plan_step_ref) and
              is_integer(goal_version) do
    tool = field(result, :tool_result)
    output = field(tool, :output)
    result_ref = field(tool, :tool_result_id)

    with status when status in [:succeeded, "succeeded"] <- field(tool, :status),
         true <- present_ref?(result_ref),
         {:ok, type} <- ToolOutputContract.normalize_artifact_type(field(output, :artifact_type)),
         [_ | _] = item_refs <- item_refs(field(output, :items)),
         artifacts <- primary_artifacts(result, result_ref, type),
         true <- delivered_items?(item_refs, artifacts) do
      %{
        plan_ref: plan_ref,
        plan_step_ref: plan_step_ref,
        goal_version: goal_version,
        tool_name: field(tool, :tool_name),
        tool_result_ref: result_ref,
        artifact_type: type,
        artifacts: artifacts
      }
    else
      _ -> nil
    end
  end

  defp plan_delivery(_result, _binding), do: nil

  defp primary_artifacts(result, result_ref, type) do
    result
    |> field(:adoption_state)
    |> field(:pending)
    |> List.wrap()
    |> Enum.flat_map(&primary_artifact(&1, result_ref, type))
  end

  defp primary_artifact(entry, result_ref, type) do
    ref = field(entry, :artifact_id)
    items = item_refs(field(field(entry, :payload), :items))

    with ^result_ref <- field(entry, :source_tool_result_ref),
         {:ok, ^type} <- ToolOutputContract.normalize_artifact_type(field(entry, :artifact_type)),
         true <- present_ref?(ref),
         [_ | _] <- items do
      [
        %{
          artifact_ref: ref,
          item_refs: items,
          target_chapter_ref: field(entry, :target_chapter_ref),
          target_chapter: field(entry, :target_chapter),
          authoring_intent: field(entry, :authoring_intent)
        }
      ]
    else
      _ -> []
    end
  end

  defp delivered_items?(expected, artifacts) do
    actual = Enum.flat_map(artifacts, & &1.item_refs)
    Enum.sort(expected) == Enum.sort(actual)
  end

  defp item_refs(items) when is_list(items) do
    refs = Enum.map(items, &field(&1, :item_id))
    if Enum.all?(refs, &present_ref?/1), do: refs, else: []
  end

  defp item_refs(_), do: []
  defp present_ref?(ref), do: is_binary(ref) and byte_size(ref) > 0

  defp put_field(map, key, value) do
    if Map.has_key?(map, Atom.to_string(key)),
      do: Map.put(map, Atom.to_string(key), NovelCommon.RequestIR.json_value(value)),
      else: Map.put(map, key, value)
  end

  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
  defp field(_, _), do: nil

  defp character_roster_observation(turn_result, run_id, step_id) do
    output = tool_output(turn_result)
    characters = Map.get(output, :characters) || Map.get(output, "characters") || []

    count =
      Map.get(output, :character_count) || Map.get(output, "character_count") ||
        length(characters)

    names = characters |> Enum.map(&character_name/1) |> Enum.reject(&(&1 == "")) |> Enum.take(4)

    summary =
      case names do
        [] -> "当前作品暂未读取到已确认角色。"
        _ -> "已读取当前角色阵容：#{Enum.join(names, "、")}。"
      end

    new_observation(%{
      observation_id: "obs_#{step_id}_roster",
      run_ref: run_id,
      step_ref: step_id,
      observation_type: :character_roster,
      source_ref: tool_result_id(turn_result),
      summary: summary,
      structured_payload: %{
        character_count: count,
        existing_names: names
      },
      evidence_refs: ["tool_result:#{tool_result_id(turn_result)}"]
    })
  end

  defp artifact_observation(turn_result, run_id, step_id, artifact_label) do
    refs = artifact_refs(turn_result)

    if refs == [] do
      nil
    else
      new_observation(%{
        observation_id: "obs_#{step_id}_artifact",
        run_ref: run_id,
        step_ref: step_id,
        observation_type: :artifact_created,
        source_ref: tool_result_id(turn_result),
        summary: "已生成 #{length(refs)} 个待采纳#{artifact_label}。",
        structured_payload: %{artifact_refs: refs},
        evidence_refs: [
          "tool_result:#{tool_result_id(turn_result)}" | Enum.map(refs, &"artifact:#{&1}")
        ]
      })
    end
  end

  defp new_observation(attrs) do
    case AgentObservation.new(attrs) do
      {:ok, observation} -> observation
      {:error, _errors} -> nil
    end
  end

  defp tool_name(turn_result), do: get_in(turn_result, [:tool_result, :tool_name])
  defp tool_output(turn_result), do: get_in(turn_result, [:tool_result, :output]) || %{}

  defp tool_result_id(turn_result),
    do: get_in(turn_result, [:tool_result, :tool_result_id]) || "unknown"

  defp artifact_refs(turn_result) do
    turn_result
    |> get_in([:adoption_state, :pending])
    |> List.wrap()
    |> Enum.map(&(Map.get(&1, :artifact_id) || Map.get(&1, "artifact_id")))
    |> Enum.reject(&is_nil/1)
  end

  defp character_name(character) when is_map(character) do
    character
    |> Map.get(:name, Map.get(character, "name", ""))
    |> to_string()
    |> String.trim()
  end

  defp character_name(_), do: ""
end
