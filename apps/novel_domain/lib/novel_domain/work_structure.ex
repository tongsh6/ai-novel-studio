defmodule NovelDomain.WorkStructure do
  @moduledoc """
  作品结构的统一业务入口。三层有序槽位及内容挂接由 Slots 计算，
  Order 负责同一父级的有序列表；无对象序号规则或数据库依赖。
  """

  alias NovelDomain.WorkStructure.Slots

  defdelegate validate(state), to: Slots
  defdelegate version(state), to: Slots
  defdelegate apply_slots(state, operations, expected_bindings \\ []), to: Slots, as: :apply
  defdelegate slot_binding(state, slot_ref), to: Slots, as: :binding
  defdelegate slot_directory(state), to: Slots, as: :directory
end
