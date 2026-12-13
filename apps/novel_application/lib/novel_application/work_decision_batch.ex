defmodule NovelApplication.WorkDecisionBatch do
  @moduledoc "一次工具交换内独立核定各项取舍。工具回执与实际变更由会话的同一事务发布。"
  alias NovelDomain.WorkDecision
  alias NovelApplication.WorkDecisionTool
  alias NovelPersistence.WorkDecisionRepo
  alias NovelCommon.RequestIR.Observation

  @tool WorkDecision.tool()
  defstruct by_call: %{}, receipts: [], changes: []

  def prepare(calls, context) do
    selected =
      for %{name: @tool, call_id: id, arguments: args} <- calls,
          item <- WorkDecisionTool.select(args, context),
          do: {id, item}

    items = for {_, {:ok, item}} <- selected, do: item

    Enum.reduce(selected, %__MODULE__{}, fn {id, result}, batch ->
      outcome = resolve(result, items, context.work_id)
      append(batch, id, outcome)
    end)
  end

  defp resolve({:error, _} = error, _, _), do: error

  defp resolve({:ok, item}, items, work) do
    if Enum.count(items, &WorkDecision.competes?(&1, item)) > 1,
      do: {:error, :competing_decisions},
      else: WorkDecisionRepo.prepare(work, item)
  end

  defp append(batch, id, {:ok, item, status}) do
    current =
      case status do
        :committed -> item
        :replayed -> WorkDecisionRepo.find(item.source["work_id"], item.ref)
      end

    receipt =
      WorkDecision.statement_view(item)
      |> Map.merge(%{
        "outcome" => Atom.to_string(status),
        "active" =>
          current != nil and current.version == item.version and WorkDecision.active?(current)
      })

    state = if status == :committed, do: %{batch | changes: [item | batch.changes]}, else: batch
    register(state, id, receipt)
  end

  defp append(batch, id, {:error, reason}) do
    register(batch, id, %{"outcome" => "unresolved", "reason" => Atom.to_string(reason)})
  end

  defp register(batch, id, receipt) do
    %{
      batch
      | receipts: batch.receipts ++ [receipt],
        by_call: Map.update(batch.by_call, id, [receipt], &(&1 ++ [receipt]))
    }
  end

  def effects(%__MODULE__{changes: []}), do: []
  def effects(batch), do: [{:work_decisions, Enum.reverse(batch.changes)}]

  def attach(result, %__MODULE__{receipts: []}), do: result
  def attach(result, batch), do: Map.put(result, "work_decisions", batch.receipts)

  def tool_result(batch, id) do
    results = Map.fetch!(batch.by_call, id)

    refs =
      for %{"decision_ref" => ref, "revision_ref" => version, "active" => true} <- results,
          do: %{"ref" => ref, "material_version" => version}

    data = %{"tool" => @tool, "facts" => results}
    obs = %{call_id: id, content: data, source_refs: refs, status: "ok"}

    obs =
      if refs == [],
        do: obs,
        else: Map.put(obs, :versions, Observation.version_binding(id, version(refs)))

    %{observation: obs, artifact: nil, question: nil}
  end

  def version(refs), do: NovelApplication.MaterialPage.version(refs)

  def source_version(work, ids) do
    refs =
      for id <- ids,
          item = WorkDecisionRepo.find(work, id),
          do: %{"ref" => id, "material_version" => item.version}

    {:ok, version(refs)}
  end
end
