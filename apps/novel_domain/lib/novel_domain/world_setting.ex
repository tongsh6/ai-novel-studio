defmodule NovelDomain.WorldSetting do
  @moduledoc "设定的提案类别、采纳类型与档案归属。作品记忆中的其他类型不能从设定提案写入。"

  alias NovelFoundation.Enums.MemoryType

  @rules [MemoryType.world_rule(), MemoryType.style_rule(), MemoryType.constraint()]
  @foreshadowing [MemoryType.foreshadowing(), MemoryType.plot_fact()]
  @by_category Map.new(@rules ++ @foreshadowing, &{String.downcase(&1), &1})

  def rule_types, do: @rules
  def foreshadowing_types, do: @foreshadowing
  def categories, do: Map.keys(@by_category)

  # A verified replacement carries the category of its actual target.
  def memory_type(%{"category" => category} = payload) do
    type = @by_category[category]
    if not Map.has_key?(payload, "replacement") or type == MemoryType.world_rule(), do: type
  end

  def memory_type(_), do: nil
end
