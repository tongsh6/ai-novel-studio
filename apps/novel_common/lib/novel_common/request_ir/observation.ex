defmodule NovelCommon.RequestIR.Observation do
  @moduledoc """
  Canonical 观察的纯结构、叶恢复与请求可见性（VS-00M §5.2.3）。

  只读取已经供应的 canonical 消息，保留原生工具结果与已执行计划读取的来源差异。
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

  @doc "读取本次实际可见的观察叶；覆盖的原始历史和独立引用表不构成已供应材料。"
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

  @doc "规范化观察是否真正供应了可用内容；用于原生接收与应用读取绑定的同一判据。"
  @spec usable?(map()) :: boolean()
  def usable?(observation) when is_map(observation) do
    status_allowed?(observation, ["ok", "partial", "truncated"]) and
      read_content?(Map.get(observation, :content))
  end

  def usable?(_observation), do: false

  @doc """
  读取已登记且本次原生工具观察供应的引用；聚合父、叶与压缩边界均须成立。
  应用计划读取保持 Base 归属，不因被误登在观察目录而改变来源身份。

  partial/truncated 只证明已供应部分可用，不把覆盖提升为完整；unavailable/stale 不授信。
  """
  @spec usable_refs(RequestIR.t()) :: [map() | String.t()]
  def usable_refs(%{refs: refs} = request) do
    available =
      request
      |> usable_observations()
      |> Enum.reject(&(&1[:provenance] == "application"))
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

  @doc "观察身份与原生工具调用同源，不新增持久字段；显式叶观察保留自身身份。"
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
    # Include the aggregate parent as well as its actual leaves. This pure
    # selector consumes a projected message list; it never projects again.
    Enum.flat_map(messages, fn message ->
      leaves = visible_message_observations(message, :all, %{})

      parents =
        case message do
          %{role: "tool", provenance: "tool_result", blocks: blocks} ->
            Enum.filter(blocks, &(&1.type == "observation"))

          _ ->
            []
        end

      for observation <- leaves ++ parents,
          ref = identity(observation),
          is_binary(ref),
          do: ref
    end)
    |> MapSet.new()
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
    |> Enum.flat_map(&visible_message_observations(&1, statuses, qualifications))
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

  defp visible_message_observations(
         %{role: "tool", provenance: "tool_result", blocks: blocks},
         statuses,
         qualifications
       ) do
    for block <- blocks,
        block.type == "observation",
        parent = qualified_parent_status(block, qualifications),
        status_allowed?(%{block | status: parent}, statuses),
        payload <- observation_payloads(block),
        effective = inherit_parent_status(payload, parent),
        status_allowed?(effective, statuses),
        do: effective
  end

  defp visible_message_observations(
         %{
           role: "scope_update",
           provenance: "application",
           blocks: [
             %{
               type: "scope",
               content: %{
                 "operation" => %{"role" => "planned_exploration"},
                 "facts" => %{"exploration_result" => payload}
               }
             }
           ]
         },
         statuses,
         _qualifications
       )
       when is_map(payload) do
    observation =
      payload |> normalize_observation_payload() |> Map.put(:provenance, "application")

    if status_allowed?(observation, statuses), do: [observation], else: []
  end

  defp visible_message_observations(_message, _statuses, _qualifications), do: []

  # Aggregate qualification bounds every child, even if its own read was successful.
  defp qualified_parent_status(
         %{content: %{"tool" => "planned_exploration", "observation_ref" => ref}} = block,
         qualifications
       ) do
    case {qualify(block, qualifications).status, Map.get(qualifications, ref)} do
      {"ok", "partial"} -> "partial"
      {status, _} -> status
    end
  end

  defp qualified_parent_status(block, _qualifications), do: block.status

  defp inherit_parent_status(%{status: status} = leaf, parent)
       when status in ["ok", "partial", "truncated"] do
    cond do
      parent in ["stale", "unavailable"] -> %{leaf | status: parent}
      parent in ["partial", "truncated"] and status == "ok" -> %{leaf | status: parent}
      true -> leaf
    end
  end

  defp inherit_parent_status(leaf, _parent), do: leaf

  @doc "Effective planned read leaf of this exact scope message, if any."
  def planned_read(message, qualifications) do
    case visible_message_observations(message, :all, qualifications) do
      [%{provenance: "application"} = observation] -> qualify(observation, qualifications)
      _ -> nil
    end
  end

  defp status_allowed?(_observation, :all), do: true
  defp status_allowed?(observation, statuses), do: Map.get(observation, :status) in statuses

  defp read_content?(content) when is_binary(content), do: String.trim(content) != ""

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

  @observation_payload_fields ~w(status source_refs versions coverage omissions next_offset content)a

  @doc """
  读取已建 canonical observation 的实际观察单元。

  直接观察返回自身；仅 `content.tool == "planned_exploration"` 的计划内联聚合
  返回一层完整叶。canonical content 经 `json_value/1` 后是字符串键，这里只把叶
  实际存在的既有顶层字段换回原子键，供证据与身份读取统一访问；不补缺省、不递归、
  不读摘要文本。
  """
  @spec observation_payloads(map()) :: [map()]
  def observation_payloads(%{
        type: "observation",
        content: %{"tool" => "planned_exploration", "observations" => leaves}
      })
      when is_list(leaves) do
    for leaf <- leaves, is_map(leaf), do: normalize_observation_payload(leaf)
  end

  def observation_payloads(observation), do: [observation]

  defp normalize_observation_payload(payload) do
    for key <- @observation_payload_fields,
        {:ok, value} <- [fetch_field(payload, key)],
        into: %{},
        do: {key, value}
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

  defp fetch_field(value, key) do
    case Map.fetch(value, key) do
      :error -> Map.fetch(value, Atom.to_string(key))
      found -> found
    end
  end
end
