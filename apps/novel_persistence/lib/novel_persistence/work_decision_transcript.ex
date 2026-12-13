defmodule NovelPersistence.WorkDecisionTranscript do
  @moduledoc "分页前按同次提交的原话或改口目标收拢重试。历史消息与实际工具交换保持原样。"

  def visible(rows) do
    {visible, _} = List.foldr(rows, {[], MapSet.new()}, &include/2)
    visible
  end

  defp include(
         %{content: %{"turn_result" => %{"work_decisions" => receipts} = result}} = row,
         {visible, seen}
       ) do
    {entries, seen} = List.foldr(receipts, {[], seen}, &receipt/2)

    case project(result, entries) do
      nil -> {visible, seen}
      projected -> {[put_in(row.content["turn_result"], projected) | visible], seen}
    end
  end

  defp include(row, {visible, seen}), do: {[row | visible], seen}

  defp receipt(%{"selection_refs" => keys} = entry, {rows, seen}) do
    if Enum.any?(keys, &MapSet.member?(seen, &1)) do
      {rows, seen}
    else
      seen = if entry["outcome"] == "unresolved", do: seen, else: Enum.into(keys, seen)
      {[Map.delete(entry, "selection_refs") | rows], seen}
    end
  end

  defp receipt(entry, {rows, seen}), do: {[entry | rows], seen}

  # 同一次交付还可能带助手的说明或待选稿。
  defp project(
         %{"assistant_message" => %{"text" => ""}, "adoption_state" => %{"pending" => []}},
         []
       ),
       do: nil

  defp project(result, []), do: Map.delete(result, "work_decisions")
  defp project(result, entries), do: Map.put(result, "work_decisions", entries)
end
