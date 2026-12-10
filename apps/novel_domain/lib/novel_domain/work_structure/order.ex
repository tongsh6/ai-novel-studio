defmodule NovelDomain.WorkStructure.Order do
  @moduledoc """
  同一父级下的有序结构列表。顺序与身份分开；调用方提供真实锚点资格。
  供现有结构迁移及新的卷章场位置统一消费。
  """

  def contiguous?(rows) do
    Enum.map(rows, & &1.seq) == Enum.to_list(1..length(rows)//1) and
      MapSet.size(MapSet.new(rows, & &1.id)) == length(rows)
  end

  def resequence(rows) do
    rows
    |> Enum.with_index(1)
    |> Enum.map(fn {row, seq} -> %{row | seq: seq} end)
  end

  def insert(rows, row, position, eligible? \\ fn _ -> true end) do
    with {:ok, index} <- index(rows, position, eligible?) do
      {:ok, List.insert_at(rows, index, row)}
    end
  end

  defp index(_rows, :first, _eligible?), do: {:ok, 0}
  defp index(rows, :last, _eligible?), do: {:ok, length(rows)}

  defp index(rows, {relation, id}, eligible?) when relation in [:before, :after] do
    case Enum.find_index(rows, &(&1.id == id and eligible?.(&1))) do
      nil -> {:error, :invalid_structure_position}
      index -> {:ok, index + if(relation == :after, do: 1, else: 0)}
    end
  end

  defp index(_, _, _), do: {:error, :invalid_structure_position}
end
