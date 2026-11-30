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
  end

  # Cursor is navigation only. A current goal needs a delivered primary result for
  # every creative step; a revised plan can retain a matching completed prefix.
  def completion_evidence(run, snapshot) do
    observations = run |> delivery_matches(snapshot) |> Enum.map(&elem(&1, 1))

    if Enum.all?(observations, &match?(%AgentObservation{}, &1)),
      do: Enum.map(observations, & &1.observation_id),
      else: []
  end

  @doc "Adoption may settle a delivered goal, never supply missing delivery evidence."
  def adopted_completion_evidence(run, snapshot, adopted_refs) do
    observations = run |> delivery_matches(snapshot) |> Enum.map(&elem(&1, 1))

    if adopted_refs != [] and
         Enum.all?(observations, fn
           %AgentObservation{structured_payload: payload} ->
             payload
             |> field(:plan_delivery)
             |> field(:artifacts)
             |> Enum.all?(&(field(&1, :artifact_ref) in adopted_refs))

           _ ->
             false
         end),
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

    delivery.plan_ref == field(run.plan, :plan_id) and
      delivery.plan_step_ref == field(step, :step_id) and
      delivery.goal_version == run.goal.version and
      delivery.tool_name == target and
      not is_nil(expected_type) and delivery.artifact_type == expected_type and
      delivery.tool_result_ref == observation.source_ref and
      delivery.artifacts != [] and
      Enum.all?(delivery.artifacts, &matches_target?(&1, step))
  end

  defp delivery_matches_step?(_, _, _, _), do: false

  defp matches_target?(artifact, step) do
    chapter_ref = field(step, :target_chapter_ref)
    chapter = field(step, :target_chapter)
    intent = field(step, :authoring_intent)

    chapter_matches =
      cond do
        present_ref?(chapter_ref) -> artifact.target_chapter_ref == chapter_ref
        present_ref?(chapter) -> artifact.target_chapter == chapter
        true -> true
      end

    chapter_matches and
      (is_nil(intent) or normalize_intent(intent) == normalize_intent(artifact.authoring_intent))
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
      %AgentObservation{structured_payload: %{plan_delivery: delivery} = payload} = observation ->
        if plan_delivery(turn_result, delivery) == delivery do
          observation
        else
          %{observation | structured_payload: Map.delete(payload, :plan_delivery)}
        end

      observation ->
        observation
    end)
  end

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
