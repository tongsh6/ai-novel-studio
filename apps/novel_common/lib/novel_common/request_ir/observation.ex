defmodule NovelCommon.RequestIR.Observation do
  @moduledoc """
  Canonical 原生观察的纯结构与请求可见性（VS-00M §5.2.3）。

  只读取已经供应的 canonical 原生工具结果。
  不读取作品、不执行探索，也不从关联引用或隐藏历史生成正文或完整性。
  """

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Scope

  @doc "只读观察块（I-ART-4：status 必须如实）。"
  def block(call_id, payload) do
    %{
      type: "observation",
      call_id: call_id,
      status: Map.get(payload, :status, "ok"),
      source_refs: Map.get(payload, :source_refs, []),
      versions: RequestIR.json_value(Map.get(payload, :versions, %{})),
      coverage: RequestIR.json_value(Map.get(payload, :coverage, %{})),
      omissions: Map.get(payload, :omissions, []),
      next_offset: Map.get(payload, :next_offset),
      content: RequestIR.json_value(Map.get(payload, :content, %{})),
      retryable: Map.get(payload, :retryable),
      budget_after: RequestIR.json_value(Map.get(payload, :budget_after))
    }
  end

  @doc "读取本次实际可见的原生观察；被覆盖的原始历史和独立引用表不构成已供应材料。"
  @spec visible_observations(RequestIR.t()) :: [map()]
  def visible_observations(request), do: project_observations(request, :all)

  @doc """
  读取本次可用观察材料，保留原始来源与覆盖边界。

  工具关联元数据本身不是材料；真实空读可用摘要或零值事实计数表达。
  """
  @spec usable_observations(RequestIR.t()) :: [map()]
  def usable_observations(request) do
    request
    |> project_observations(["ok", "partial", "truncated"])
    |> Enum.filter(&usable?/1)
  end

  @doc "规范化观察是否真正供应了可用内容；用于实际原生观察的材料绑定。"
  @spec usable?(map()) :: boolean()
  def usable?(observation) when is_map(observation) do
    status_allowed?(observation, ["ok", "partial", "truncated"]) and
      read_content?(Map.get(observation, :content))
  end

  def usable?(_observation), do: false

  @doc """
  读取已登记且本次原生工具观察实际供应的引用；遵循压缩与材料资格边界。

  partial/truncated 只证明已供应部分可用，不把覆盖提升为完整；unavailable/stale 不授信。
  """
  @spec usable_refs(RequestIR.t()) :: [map() | String.t()]
  def usable_refs(%{refs: refs} = request) do
    available =
      request
      |> usable_observations()
      |> Enum.flat_map(&payload_refs/1)
      |> MapSet.new(&ref_key/1)

    refs
    |> Map.get(:observation_refs, [])
    |> Enum.filter(&MapSet.member?(available, ref_key(&1)))
  end

  @doc "Current author turn only; keep the full projected qualification history."
  def current_turn_observations(%{messages: messages} = request) do
    current =
      messages |> Enum.reverse() |> Enum.take_while(&(&1.role != "user")) |> MapSet.new()

    project_visible(
      Enum.filter(RequestIR.supplied_messages(request), &MapSet.member?(current, &1)),
      qualifications(request),
      :all
    )
  end

  defp project_observations(request, statuses) do
    project_visible(RequestIR.supplied_messages(request), qualifications(request), statuses)
  end

  defp qualifications(%{supply: %{observation_coverage: coverage}}), do: coverage
  defp qualifications(%{messages: messages}), do: Scope.observation_coverage(messages)

  @doc "观察身份与原生工具调用同源，不新增持久字段；保留已明确记录的观察身份。"
  def identity(observation) when is_map(observation) do
    content = Map.get(observation, :content) || Map.get(observation, "content")

    case content do
      %{"observation_ref" => "observation:" <> id = ref} when id != "" ->
        ref

      _ ->
        call_id = Map.get(observation, :call_id) || Map.get(observation, "call_id")
        type = Map.get(observation, :type) || Map.get(observation, "type")

        if type == "observation" and is_binary(call_id) and call_id != "",
          do: "observation:" <> call_id
    end
  end

  @doc "来源版本绑定到确切观察，整理多个读取时不会互相覆盖。"
  def version_binding(call_id, version) when is_binary(call_id) and is_binary(version) do
    %{identity(%{type: "observation", call_id: call_id}) => version}
  end

  @doc "读取该观察自身记录的来源版本，不借用其他读取的版本。"
  def source_version(observation),
    do: Map.get(Map.get(observation, :versions, %{}), identity(observation))

  @doc false
  def supplied_identities(messages) do
    for message <- messages,
        observation <- native_observations(message),
        ref = identity(observation),
        is_binary(ref),
        into: MapSet.new(),
        do: ref
  end

  @doc "Revoked native reads retain their real tool identity, not obsolete working content. Canonical history remains unchanged."
  def supply_message(
        %{role: "tool", provenance: "tool_result", blocks: blocks} = message,
        coverage
      ) do
    %{
      message
      | blocks:
          Enum.map(blocks, fn
            %{type: "observation"} = block ->
              supply_observation(block, coverage, message[:canonical_ref])

            block ->
              block
          end)
    }
  end

  def supply_message(message, _coverage), do: message

  defp supply_observation(block, coverage, origin) do
    effective = qualify(block, coverage)

    if effective.status != block.status and effective.status in ["stale", "unavailable"] do
      %{
        effective
        | content: %{
            "observation_ref" => identity(block),
            "material_kind" => "historical_reference",
            "historical_origin" =>
              RequestIR.json_value(Map.take(origin || %{}, [:run_id, :run_sequence])),
            "summary" => "该次读取的材料资格已失效或无法确认，不再供应旧业务内容。如需当前事实，请重新读取；如需历史原文，请按会话历史坐标回查。"
          },
          source_refs: Enum.map(block.source_refs, &ref_key/1),
          coverage: %{},
          next_offset: nil
      }
    else
      block
    end
  end

  defp project_visible(messages, qualifications, statuses) do
    messages
    |> Enum.flat_map(&native_observations/1)
    |> Enum.map(&qualify(&1, qualifications))
    |> Enum.filter(&status_allowed?(&1, statuses))
  end

  defp qualify(
         %{status: status} = observation,
         qualifications
       )
       when status in ["ok", "partial", "truncated"] do
    case Map.get(qualifications, identity(observation)) do
      "stale" ->
        %{observation | status: "stale"}

      qualification when qualification in ["unavailable", "not_read"] ->
        %{observation | status: "unavailable"}

      _ ->
        observation
    end
  end

  defp qualify(observation, _qualifications), do: observation

  defp native_observations(%{role: "tool", provenance: "tool_result", blocks: blocks}),
    do: Enum.filter(blocks, &(&1.type == "observation"))

  defp native_observations(_message), do: []

  defp status_allowed?(_observation, :all), do: true
  defp status_allowed?(observation, statuses), do: Map.get(observation, :status) in statuses

  defp read_content?(content) when is_binary(content), do: String.trim(content) != ""

  defp read_content?(%{"tool" => "session_message_read", "entries" => [_ | _]}), do: true

  defp read_content?(content) when is_map(content) do
    summary = Map.get(content, :summary) || Map.get(content, "summary")
    facts = Map.get(content, :facts) || Map.get(content, "facts")

    (is_binary(summary) and String.trim(summary) != "") or
      (is_map(facts) and map_size(facts) > 0) or (is_list(facts) and facts != [])
  end

  defp read_content?(_content), do: false

  defp payload_refs(observation) do
    sources = Map.get(observation, :source_refs, [])

    identity = List.wrap(identity(observation))
    if is_list(sources), do: sources ++ identity, else: identity
  end

  def validate(%{call_id: call_id, status: status, source_refs: refs} = block)
      when is_binary(call_id) and call_id != "" and is_list(refs) do
    cond do
      status not in ["ok", "partial", "truncated", "unavailable", "stale"] ->
        {:error, {:invalid_observation_status, status}}

      not is_map(Map.get(block, :versions, %{})) or
          not Enum.all?(refs, &(is_binary(ref_key(&1)) and ref_key(&1) != "")) ->
        {:error, :invalid_observation_block}

      true ->
        :ok
    end
  end

  def validate(_block), do: {:error, :invalid_observation_block}

  defp ref_key(%{ref: ref}), do: ref
  defp ref_key(%{"ref" => ref}), do: ref
  defp ref_key(ref), do: ref
end
