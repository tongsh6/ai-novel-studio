defmodule NovelApplication.AgentRunBudgetTest do
  use ExUnit.Case, async: true

  alias NovelApplication.AgentRunBudget

  test "主入口按根额度准入，作者显式步数只可收紧" do
    grant = AgentRunBudget.entry(:profile_routing, %{max_steps: 1})

    assert grant == %{
             max_steps: 1,
             max_tool_calls: 6,
             max_provider_calls: 33,
             max_replans: 1,
             max_pending_artifacts: 3,
             author_max_steps: 1
           }

    default = AgentRunBudget.entry(:profile_routing)
    wider = AgentRunBudget.entry(:profile_routing, %{max_steps: 99})
    assert wider.max_steps == default.max_steps
    assert wider.author_max_steps == 99
    assert Map.drop(grant, [:max_steps, :author_max_steps]) == Map.delete(default, :max_steps)
  end
end
