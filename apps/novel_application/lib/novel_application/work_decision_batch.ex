defmodule NovelApplication.WorkDecisionBatch do
  @moduledoc "一次工具交换内独立核定各项取舍。工具回执与实际变更由会话的同一事务发布。"
  alias NovelDomain.WorkDecision
  alias NovelApplication.WorkDecisionTool
  alias NovelPersistence.WorkDecisionRepo
  alias NovelCommon.RequestIR.Observation

  @tools WorkDecision.tools()
  @defer WorkDecision.defer_operation()
  defstruct by_call: %{}, receipts: [], changes: []

  def prepare(calls, context) do
    selected =
      for %{name: name, call_id: id, arguments: args} <- calls,
          name in @tools,
          {selection, item} <- WorkDecisionTool.select(name, args, context),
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
    work = item.source["work_id"]
    state = if status == :committed, do: %{batch | changes: [item | batch.changes]}, else: batch
    state = register(state, id, receipt(work, item, status), selection)

    # 保留项的依据来自前版，不能按本次改口的输入区间折叠回执。
    Enum.reduce(WorkDecisionRepo.retained(work, item), state, fn kept, acc ->
      register(acc, id, receipt(work, kept, status), nil)
    end)
  end

  defp append(batch, id, {:error, reason}, selection) do
    receipt = %{"outcome" => "unresolved", "reason" => Atom.to_string(reason)}
    # 工具误用不是新的作者决策，只把原因交给主 Agent。
    if reason in [:invalid_decision_call, :current_goal_only],
      do: reply(batch, id, receipt),
      else: register(batch, id, receipt, selection)
  end

  defp receipt(work, item, status) do
    current =
      case status do
        :committed -> item
        :replayed -> WorkDecisionRepo.latest(work, item.ref)
      end

    WorkDecision.statement_view(item)
    |> Map.merge(%{
      "outcome" => Atom.to_string(status),
      "active" =>
        current != nil and current.version == item.version and WorkDecision.active?(current)
    })
  end

  # 关联重试的 selection 只用于组装作者消息，不能成为取材引用；实际已提交且有效的来源见工具回执。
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

  def tool_result(batch, id, name) do
    results = Map.fetch!(batch.by_call, id)

    refs =
      for %{"decision_ref" => ref, "revision_ref" => version, "active" => true} = item <- results,
          item["operation"] != @defer,
          do: %{"ref" => ref, "material_version" => version}

    committed = Enum.count(results, &(&1["outcome"] == "committed"))
    reused = Enum.count(results, &(&1["outcome"] == "replayed"))
    unresolved = length(results) - committed - reused

    data = %{
      "tool" => name,
      "facts" => results,
      "summary" => "实际生效 #{committed} 项，已办过 #{reused} 项，未办 #{unresolved} 项。只按分项结果说明。"
    }

    data =
      cond do
        match?([%{"reason" => "current_goal_only"}], results) ->
          Map.put(data, "summary", "本句只供这次问答或试接，不是长期取舍。无需重试，按原作者目标继续。")

        match?([%{"reason" => "invalid_decision_call"}], results) ->
          Map.put(
            data,
            "summary",
            "本次调用格式有误。按当前工具声明选择实际发言，将取舍逐条放在 items。"
          )

        Enum.any?(results, &(&1["reason"] == "ambiguous_author_selection")) ->
          Map.put(data, "summary", data["summary"] <> "原话重复时，请用 occurrence 指明第几处。已经生效的项无需再提交。")

        Enum.any?(results, &(&1["reason"] == "invalid_kept_selection")) ->
          Map.put(data, "summary", "该项未改。keep 必填，只从目标当前原话逐项选仍有效的独立片段，不重叠、不照留整项。整项替换或撤销填 []。")

        Enum.any?(results, &(&1["reason"] == "missing_person_name")) ->
          Map.put(data, "summary", "指定来源中找不到对应人物。" <> WorkDecisionTool.subject_help())

        true ->
          data
      end

    obs = %{call_id: id, content: data, source_refs: refs, status: "ok"}

    obs =
      if refs == [],
        do: obs,
        else:
          Map.put(
            obs,
            :versions,
            Observation.version_binding(id, NovelApplication.MaterialPage.version(refs))
          )

    %{observation: obs, artifact: nil, question: nil}
  end
end
