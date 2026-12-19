defmodule NovelDomain.AdoptionStatus do
  @moduledoc """
  旧的 adoption 状态值常量；仅保留到旧读模型迁移完成。

  2026-12-19 已按作者确认删除 7 态转换矩阵：正式 Draft 直接是正式态，
  不再经过 TENTATIVE→ACCEPTED 的候选生命周期。新路径不使用本模块。
  """

  @initial "TENTATIVE"
  @canon ["ACCEPTED", "EDITED_ACCEPTED"]

  @doc "旧候选的初始值（历史读模型兼容）。"
  @spec initial() :: String.t()
  def initial, do: @initial

  @doc "正式态集合（历史读模型兼容）。"
  @spec canon_statuses() :: [String.t()]
  def canon_statuses, do: @canon
end
