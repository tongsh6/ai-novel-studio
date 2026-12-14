defmodule NovelApplication.WorkDecisionBatch do
  @moduledoc "一次工具交换内独立核定各项取舍。工具回执与实际变更由会话的同一事务发布。"
  alias NovelDomain.WorkDecision
  alias NovelApplication.WorkDecisionTool
  alias NovelPersistence.WorkDecisionRepo
  alias NovelCommon.RequestIR.Observation

  @tool WorkDecision.tool()
  @defer WorkDecision.defer_operation()
  defstruct by_call: %{}, receipts: [], changes: []

  def prepare(calls, context) do
    selected =
      for %{name: @tool, call_id: id, arguments: args} <- calls,
          {selection, item} <- WorkDecisionTool.select(args, context),
          do: {id, selection, item}

    items = for {_, _, {:ok, item}} <- selected, do: item

    Enum.reduce(selected, %__MODULE__{}, fn {id, selection, result}, batch ->
      append(batch, id, resolve(result, items, context.work_id), selection)
    end)
  end

  defp resolve({:error, _} = error, _, _), do: error

  defp resolve({:ok, item}, items, work) do
    if Enum.count(items, &WorkDecision.competes?(&1, item)) > 1,
      do: {:error, :competing_decisions},
      else: WorkDecisionRepo.prepare(work, item)
  end

  defp append(batch, id, {:ok, item, status}, selection) do
    current =
      case status do
        :committed -> item
        :replayed -> WorkDecisionRepo.latest(item.source["work_id"], item.ref)
      end

    receipt =
      WorkDecision.statement_view(item)
      |> Map.merge(%{
        "outcome" => Atom.to_string(status),
        "active" =>
          current != nil and current.version == item.version and WorkDecision.active?(current)
      })

    state = if status == :committed, do: %{batch | changes: [item | batch.changes]}, else: batch
    register(state, id, receipt, selection)
  end

  defp append(batch, id, {:error, reason}, selection) do
    receipt = %{"outcome" => "unresolved", "reason" => Atom.to_string(reason)}
    # 工具误用不是新的作者决策，只把原因交给主 Agent。
    if reason in [:invalid_decision_call, :current_goal_only],
      do: reply(batch, id, receipt),
      else: register(batch, id, receipt, selection)
  end

  # 关联重试只用于组装作者的消息，不能成为模型的取材引用。
  defp register(batch, id, receipt, selection) do
    entry = Map.put(receipt, "selection", selection)
    reply(%{batch | receipts: batch.receipts ++ [entry]}, id, receipt)
  end

  defp reply(batch, id, receipt) do
    %{batch | by_call: Map.update(batch.by_call, id, [receipt], &(&1 ++ [receipt]))}
  end

  def effects(%__MODULE__{changes: []}), do: []
  def effects(batch), do: [{:work_decisions, Enum.reverse(batch.changes)}]

  def attach(result, %__MODULE__{receipts: []}), do: result
  def attach(result, batch), do: Map.put(result, "work_decisions", batch.receipts)

  def tool_result(batch, id) do
    results = Map.fetch!(batch.by_call, id)

    refs =
      for %{"decision_ref" => ref, "revision_ref" => version, "active" => true} = item <- results,
          item["operation"] != @defer,
          do: %{"ref" => ref, "material_version" => version}

    data = %{"tool" => @tool, "facts" => results}

    data =
      case results do
        [%{"reason" => "current_goal_only"}] ->
          Map.put(data, "summary", "本句只供这次问答或试接，不是长期取舍。无需重试，按原作者目标继续。")

        [%{"reason" => "invalid_decision_call"}] ->
          Map.put(
            data,
            "summary",
            "本次调用格式有误。顶层只填 author_content_source_ref 和 items。items 是数组，operation、scope、statement 和所指放在每个条目内。"
          )

        _ ->
          data
      end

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
