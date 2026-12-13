defmodule NovelPersistence.WorkDecisionTranscript do
  @moduledoc "分页前按同次提交的原话或改口目标收拢重试。历史消息与实际工具交换保持原样。"

  def visible(rows) do
    {visible, _} = List.foldr(rows, {[], %{}}, &include/2)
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

  defp receipt(entry, {rows, seen}) do
    case Map.pop(entry, "selection") do
      {nil, receipt} ->
        {[receipt | rows], seen}

      {%{"input_id" => id} = source, receipt} ->
        settled = Map.get(seen, id, [])

        cond do
          Enum.any?(settled, &NovelDomain.WorkDecision.same_selection?(source, &1)) ->
            {rows, seen}

          receipt["outcome"] == "unresolved" ->
            {[receipt | rows], seen}

          true ->
            {[receipt | rows], Map.put(seen, id, [source | settled])}
        end
    end
  end

  # 同一次交付还可能带助手的说明或待选稿。
  defp project(
         %{"assistant_message" => %{"text" => ""}, "adoption_state" => %{"pending" => []}},
         []
       ),
       do: nil

  defp project(result, []), do: Map.delete(result, "work_decisions")
  defp project(result, entries), do: Map.put(result, "work_decisions", entries)
end
