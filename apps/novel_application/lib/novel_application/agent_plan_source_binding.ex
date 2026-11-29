defmodule NovelApplication.AgentPlanSourceBinding do
  @moduledoc """
  Bind an actual admitted native judgment to the same run, author input and goal
  version, and keep its prose parameters across plan drafting and revision.
  This binding is evidence, not execution authority.
  """

  alias NovelApplication.AgentPlanToolContract
  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AuthoringSessionHistory
  alias NovelDomain.AgentPlan

  # 原生调用参数是语义真源；只接受本 run、本输入、本目标版本的真实 passed 回执。
  # 不把外 run 历史、失败反馈或旧作者目标的决定变成当前约束。
  def direct_prose_binding(run, snapshot) do
    run_id = run.run_id
    work_id = run.work_id
    session_id = run.session_id

    case AuthoringSession.transcript(snapshot) do
      %{run: %{run_id: ^run_id, work_id: ^work_id, session_id: ^session_id}, messages: messages} ->
        blocks =
          messages
          |> Enum.reject(&AuthoringSessionHistory.session_history_run_id/1)
          |> Enum.flat_map(& &1.blocks)

        ids = passed_prose_calls(blocks, run.parent_turn_ref, run.goal.version)
        latest_passed_prose_call(blocks, ids)

      _ ->
        nil
    end
  end

  defp passed_prose_calls(blocks, input_ref, version) do
    for %{
          type: "validation_result",
          call_id: id,
          status: "passed",
          reason_code: "judgment_validated",
          detail: %{
            "direct_prose_source_input_ref" => ^input_ref,
            "direct_prose_goal_version" => ^version
          }
        } <- blocks,
        into: MapSet.new(),
        do: id
  end

  defp latest_passed_prose_call(blocks, ids) do
    blocks
    |> Enum.reverse()
    |> Enum.find_value(fn
      %{
        type: "tool_call",
        call_id: id,
        name: "judgment_decision",
        arguments: %{"action" => "execute", "capability" => "prose_writing"} = args
      } ->
        if MapSet.member?(ids, id),
          do: %{call_ref: id, parameters: AgentPlanToolContract.prose_parameters(args)}

      _ ->
        nil
    end)
  end

  def validate_direct_prose_plan(_plan, nil), do: :ok

  def validate_direct_prose_plan(%AgentPlan{steps: steps}, %{parameters: selected}) do
    prose = Enum.filter(steps, &(&1.target_tool_ref == "prose_writing"))

    matches? =
      prose != [] and
        Enum.all?(prose, fn step ->
          planned = AgentPlanToolContract.prose_parameters(step)

          Enum.all?(selected, fn
            {:authoring_intent, intent} ->
              normalize_empty_intent(intent) == normalize_empty_intent(planned.authoring_intent)

            {:target_word_count, count} ->
              planned.target_word_count == count

            {_key, nil} ->
              true

            {key, value} ->
              Map.get(planned, key) == value
          end)
        end)

    if matches?, do: :ok, else: {:error, :direct_prose_parameters_changed}
  end

  defp normalize_empty_intent(value) when value in [nil, "none", :none], do: nil
  defp normalize_empty_intent(value), do: value
end
