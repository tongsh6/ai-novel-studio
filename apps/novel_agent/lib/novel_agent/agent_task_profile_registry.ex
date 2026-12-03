defmodule NovelAgent.AgentTaskProfileRegistry do
  @moduledoc """
  Agent-owned task profile registry.

  Profiles constrain which tools an AgentRun may use. They are intentionally
  narrower than the global capability registry. This directory does not decide
  completion, interruption, recovery mode or budget; those are runtime facts.
  """

  # 非采纳工具确认子运行（VS-00L §16.14）：只执行源动作已授权的创作能力，
  # 不继承源 run 的剩余预算；实际范围仍由本次操作 authority_scope 给出。
  @tool_confirmation_profile %{
    profile_id: "tool_confirmation_v1",
    allowed_tools: [
      "prose_writing",
      "plot_outline",
      "character_design",
      "character_evolution",
      "world_building",
      "text_analysis"
    ]
  }

  # 全书审读 profile（VS-00F CP4c-2）：readonly 只读纪律 + 恰一 tentative 审读报告
  # （repo 物化）；规则判定机械（I-L4），模型只起草计划。
  @ledger_reconciliation_profile %{
    profile_id: "ledger_reconciliation_v1",
    allowed_tools: ["ledger_reconcile"]
  }

  # 设定盘点 profile（VS-00G CP4b-2）：只读作品材料后，由模型提炼 tentative seed
  # 提案；采纳仍走既有作者授权边界，profile 本身无 production write 权限。
  @fact_inventory_profile %{
    profile_id: "fact_inventory_v1",
    allowed_tools: ["fact_inventory"]
  }

  # 判断循环入口 profile（ADR-0025 CP1）：路由语义已并入判断①，能力=判断本身。
  @judgment_loop_profile %{
    profile_id: "judgment_loop_v1",
    allowed_tools: [
      "judgment",
      "world_building",
      "character_design",
      "character_evolution",
      "plot_outline",
      "prose_writing"
    ]
  }

  @spec get(String.t()) :: map() | nil
  def get("judgment_loop_v1"), do: @judgment_loop_profile
  def get("tool_confirmation_v1"), do: @tool_confirmation_profile
  def get("ledger_reconciliation_v1"), do: @ledger_reconciliation_profile
  def get("fact_inventory_v1"), do: @fact_inventory_profile
  def get(_profile_id), do: nil

  @spec allowed_tool?(String.t(), String.t()) :: boolean()
  def allowed_tool?(profile_id, tool_name) do
    case get(profile_id) do
      %{allowed_tools: tools} -> tool_name in tools
      _ -> false
    end
  end
end
