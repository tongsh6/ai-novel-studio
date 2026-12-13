defmodule NovelDomain.WorkDecisionAction do
  @moduledoc "作者可以对所见决定执行的操作，供档案和对话共用。"
  alias NovelDomain.WorkDecision
  @adjust WorkDecision.adjust_operation()
  @withdraw WorkDecision.withdraw_operation()
  @actions %{@adjust => "adjust_work_decision", @withdraw => "withdraw_work_decision"}
  @types Map.values(@actions)

  def supports?(type), do: type in @types

  def action(
        %WorkDecision{} = item,
        %{"action_type" => type, "submission_id" => id} = input,
        session
      )
      when is_binary(id) and byte_size(id) in 1..128 do
    with {op, _} <- Enum.find(@actions, fn {_, v} -> v == type end),
         true <-
           Map.take(input, ~w(action_type action_id target_ref revision_ref)) == offer(item, op),
         true <- op != @withdraw or not Map.has_key?(input, "text") do
      WorkDecision.change(item, op, input["text"], %{
        "session_id" => session,
        "submission_id" => id,
        "action_id" => input["action_id"]
      })
    else
      _ -> {:error, :work_decision_changed}
    end
  end

  def action(_, _, _), do: {:error, :invalid_work_decision_action}

  defp offer(item, op) do
    type = Map.fetch!(@actions, op)

    %{
      "action_type" => type,
      "action_id" => type <> ":" <> item.version,
      "target_ref" => item.ref,
      "revision_ref" => item.version
    }
  end

  defp current_actions(item) do
    if WorkDecision.active?(item), do: Enum.map([@adjust, @withdraw], &offer(item, &1)), else: []
  end

  def view(item, writable \\ true) do
    item
    |> WorkDecision.statement_view()
    |> Map.put("has_original", is_binary(item.source["input_id"]))
    |> Map.put("available_actions", if(writable, do: current_actions(item), else: []))
  end
end
