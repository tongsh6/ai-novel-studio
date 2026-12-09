defmodule NovelCommon.RequestIR.Scope do
  @moduledoc """
  canonical Scope 的纯结构、来源绑定与更新边界（VS-00M / B87 R02）。

  只验证已供应值、消息归属与运行身份的一致性；不读取作品、不授予权限，
  不从关联引用补造 Base。RequestIR 组合本模块与其它块/调用契约的验证顺序。
  """

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.Observation
  alias NovelCommon.RequestIR.Projection

  @doc "当前应用范围的纯结构值；事实来源校验仍由读取它们的应用 owner 负责。"
  def block(content) when is_map(content) do
    content = RequestIR.json_value(content)

    projected =
      case Map.fetch(content, "goal") do
        {:ok, supplied_goal} -> Map.put(content, "goal", goal(supplied_goal))
        :error -> content
      end

    %{type: "scope", content: projected}
  end

  @doc "显式绑定作者输入的目标只投影来源；无绑定的应用解释保留原有内容。"
  def goal(content) when is_map(content) do
    content = RequestIR.json_value(content)
    source_ref = Map.get(content, "source_ref")

    if valid_source_id?(source_ref) do
      content
      |> Map.take(["version", "provenance"])
      |> Map.put("source_input_ref", source_ref)
    else
      content
    end
  end

  def goal(content), do: content

  def validate_owner(%{role: role, provenance: provenance, blocks: blocks} = message) do
    types = Enum.map(blocks, &Map.fetch!(&1, :type))
    base_refs = Map.get(message, :base_refs, [])

    cond do
      not scope_source_refs?(base_refs) ->
        {:error, :invalid_base_binding}

      base_refs != [] and
          (role not in ["application_base", "scope_update"] or provenance != "application") ->
        {:error, :invalid_base_binding_owner}

      base_refs != [] and invalid_base_binding_content?(role, types, blocks) ->
        {:error, :invalid_base_binding_content}

      true ->
        validate_scope_owner(role, provenance, types)
    end
  end

  def validate_block(%{content: content}) when is_map(content) do
    valid? =
      scope_json?(content) and scope_sections?(content) and
        scope_coverage?(Map.get(content, "coverage", %{})) and
        scope_omissions?(Map.get(content, "omissions", []))

    if valid?, do: :ok, else: {:error, :invalid_scope_content}
  end

  def validate_block(_block), do: {:error, :invalid_scope_content}

  defp invalid_base_binding_content?(role, types, blocks) do
    types == [] or
      (role == "application_base" and
         (Enum.any?(types, &(&1 != "text")) or String.trim(Projection.text_of(blocks)) == ""))
  end

  defp validate_scope_owner(role, provenance, types) do
    cond do
      "scope" in types and {role, provenance, types} != {"scope_update", "application", ["scope"]} ->
        {:error, :invalid_scope_owner}

      role == "scope_update" and provenance != "application" ->
        {:error, :invalid_scope_owner}

      role == "scope_update" and Enum.any?(types, &(&1 not in ["text", "scope"])) ->
        {:error, :invalid_scope_owner}

      true ->
        :ok
    end
  end

  defp scope_json?(%_{}), do: false

  defp scope_json?(value) when is_map(value),
    do:
      Enum.all?(value, fn {key, item} ->
        is_binary(key) and String.valid?(key) and scope_json?(item)
      end)

  defp scope_json?(value) when is_list(value), do: Enum.all?(value, &scope_json?/1)
  defp scope_json?(value) when is_binary(value), do: String.valid?(value)
  defp scope_json?(value), do: is_nil(value) or is_boolean(value) or is_number(value)

  defp scope_sections?(content) do
    map_keys = ~w(facts goal context authoring_task operation operation_materials)

    Enum.all?(map_keys, &(not Map.has_key?(content, &1) or is_map(content[&1]))) and
      optional_scope_work_id?(Map.get(content, "work_id")) and
      scope_fact_shapes?(Map.get(content, "facts", %{}))
  end

  defp optional_scope_work_id?(nil), do: true
  defp optional_scope_work_id?(work_id), do: valid_source_id?(work_id)

  defp scope_fact_shapes?(facts) do
    Enum.all?(facts, fn
      {"work", record} ->
        is_map(record)

      {key, records} when key in ["chapters", "characters"] ->
        is_list(records) and Enum.all?(records, &is_map/1)

      _ ->
        true
    end)
  end

  defp scope_omissions?(omissions) when is_list(omissions),
    do: Enum.all?(omissions, &scope_omission?/1)

  defp scope_omissions?(_omissions), do: false

  defp scope_omission?(%{"source" => source, "reason" => reason}),
    do: valid_source_id?(source) and valid_source_id?(reason)

  defp scope_omission?(_omission), do: false

  defp scope_coverage?(coverage) when is_map(coverage) do
    Enum.all?(coverage, fn {_source, value} ->
      is_map(value) and
        field(value, :status) in ["complete", "partial", "not_read", "unavailable", "stale"] and
        scope_coverage_counts?(value)
    end)
  end

  defp scope_coverage?(_coverage), do: false

  defp scope_coverage_counts?(coverage) do
    counts = Enum.map([:count, :returned, :total], &field(coverage, &1))
    known? = Enum.any?(counts, &(not is_nil(&1)))

    Enum.all?(counts, &valid_scope_count?/1) and
      (not known? or field(coverage, :status) in ["complete", "partial", "stale"]) and
      valid_scope_count_range?(coverage)
  end

  defp valid_scope_count?(nil), do: true
  defp valid_scope_count?(count), do: is_integer(count) and count >= 0

  defp valid_scope_count_range?(%{
         "status" => "complete",
         "returned" => returned,
         "total" => total
       })
       when is_integer(returned) and is_integer(total), do: returned == total

  defp valid_scope_count_range?(%{"returned" => returned, "total" => total})
       when is_integer(returned) and is_integer(total), do: returned <= total

  defp valid_scope_count_range?(_coverage), do: true

  @doc "Canonical observation qualification. Revocation is final for the exact read identity."
  @spec observation_coverage([map()]) :: map()
  def observation_coverage(messages), do: observation_coverage(messages, :effective)

  @doc "Last displayed declaration is only used to compare the wire view against canonical qualification."
  def observation_coverage(messages, mode, initial \\ %{}) when mode in [:effective, :declared] do
    Enum.reduce(messages, initial, &merge_scope_coverage(&1, &2, mode))
  end

  defp merge_scope_coverage(
         %{
           role: "scope_update",
           provenance: "application",
           blocks: [%{type: "scope", content: %{"coverage" => coverage}}]
         },
         acc,
         mode
       ) do
    Enum.reduce(coverage, acc, fn
      {"observation:" <> id = ref, %{"status" => status}}, entries
      when id != "" and status in ["complete", "partial", "not_read", "unavailable", "stale"] ->
        Map.update(entries, ref, status, &merge_qualification(&1, status, mode))

      _, entries ->
        entries
    end)
  end

  defp merge_scope_coverage(_message, acc, _mode), do: acc

  defp merge_qualification(previous, status, :effective)
       when previous in ["stale", "unavailable", "not_read"] and status in ["complete", "partial"],
       do: previous

  defp merge_qualification(_previous, status, _mode), do: status

  @doc "本次可见材料消息的显式 Base 绑定；累计目录只用于核对登记，不恢复隐藏材料。"
  @spec usable_refs(RequestIR.t()) :: [map() | String.t()]
  def usable_refs(%{supply: %{base_refs: refs}}), do: refs

  def usable_refs(%{messages: _} = source),
    do: usable_refs(source, RequestIR.supplied_messages(source))

  def usable_refs(%{messages: messages, refs: refs, run: run}, projected) do
    registered = refs |> Map.get(:base_refs, []) |> MapSet.new(&ref_key/1)
    qualifications = observation_coverage(messages)

    # Active Base is a complete supply for the current operation, not the union
    # of every preceding operation. Planned reads retain independent qualification.
    active = current_base_supply(messages, field(run, :run_id))

    projected
    |> Enum.flat_map(fn message ->
      cond do
        message == active -> Map.get(message, :base_refs, [])
        planned_read_scope?(message) -> usable_message_base_refs(message, qualifications)
        true -> []
      end
    end)
    |> Enum.filter(&MapSet.member?(registered, ref_key(&1)))
    |> Enum.uniq()
  end

  @doc "Qualification updates supply only their actual changes, not the preceding Base."
  def supply_message(
        %{
          versions: %{"change_reason" => "observation_qualification_changed"},
          blocks: [%{type: "scope", content: content} = block]
        } = message
      ) do
    message
    |> Map.put(:blocks, [%{block | content: Map.take(content, ["work_id", "coverage"])}])
    |> Map.delete(:base_refs)
  end

  # The retired derived directory is archive evidence only; actual author
  # material carries its original source identity. Do not rewrite canonical.
  def supply_message(
        %{
          role: "scope_update",
          blocks: [
            %{
              type: "scope",
              content: %{"operation" => %{"author_content_sources" => _}} = content
            } =
              block
          ]
        } = message
      ) do
    content = update_in(content["operation"], &Map.delete(&1, "author_content_sources"))
    %{message | blocks: [%{block | content: content}]}
  end

  def supply_message(message), do: message

  @doc "The authoritative active Base, only when actually present in the selected request."
  def active_supply(%{supply: %{active_base_index: nil}}), do: nil

  def active_supply(%{supply: %{active_base_index: index}, messages: messages}),
    do: Enum.at(messages, index)

  def active_supply(%{messages: messages, run: run} = source) do
    active = current_base_supply(messages, field(run, :run_id))
    if active in RequestIR.supplied_messages(source), do: active
  end

  @doc false
  def current_base_supply(messages, run_id) do
    current =
      messages
      |> Enum.reverse()
      |> Enum.filter(fn message ->
        case MessageCoverage.identity(message) do
          nil -> true
          %{run_id: owner} -> owner == run_id
        end
      end)

    Enum.find(current, &active_scope?/1) ||
      Enum.find(current, &match?(%{role: "application_base", provenance: "application"}, &1))
  end

  @doc "Select the current authoritative state and independent evidence, never infer state from old snapshots."
  def workset(projected, %{context_scope: :session, run: run, messages: canonical}) do
    active = current_base_supply(canonical, run[:run_id])

    if RequestIR.session_scope(run) == :session and active_scope?(active) and
         same_owner?(active, run) and active in projected do
      # State replacement follows the canonical chronology, including across
      # ended runs; independent operation materials keep their own lifetime.
      latest = active_scope_choices(canonical, run)

      selected =
        Enum.flat_map(projected, fn message ->
          case active_scope_owner(message, run) do
            nil ->
              [message]

            owner ->
              identity = MessageCoverage.identity(message)

              case Map.fetch!(latest, owner) do
                {^identity, :full} -> [message]
                {^identity, :materials} -> historical_materials(message)
                _ -> []
              end
          end
        end)

      current_qualification(selected, canonical)
    else
      projected
    end
  end

  def workset(projected, _request), do: projected

  defp active_scope_choices(messages, run) do
    {choices, _later_sources} =
      Enum.reduce(Enum.reverse(messages), {%{}, nil}, fn message, {owners, later} ->
        case active_scope_owner(message, run) do
          nil ->
            {owners, later}

          owner ->
            owners =
              Map.put_new_lazy(owners, owner, fn ->
                identity = MessageCoverage.identity(message)

                if retired_state?(message, owner, run, later),
                  do: {identity, :materials},
                  else: {identity, :full}
              end)

            {owners, later_state_sources(message, later)}
        end
      end)

    choices
  end

  # The producer's explicit material partition permits state replacement
  # without retiring operation evidence. End of execution is not author fulfillment.
  defp retired_state?(
         %{
           canonical_ref: %{run_status: status},
           blocks: [%{content: %{"operation_materials" => materials} = content}]
         },
         owner,
         run,
         %MapSet{} = later
       )
       when status in ["completed", "cancelled", "failed"] and is_map(materials) do
    owner.run_id != run.run_id and
      MapSet.subset?(state_sources(content, ["complete", "partial"]), later)
  end

  defp retired_state?(_message, _owner, _run, _later), do: false

  defp later_state_sources(
         %{blocks: [%{content: %{"operation_materials" => materials} = content}]},
         later
       )
       when is_map(materials) do
    MapSet.union(later || MapSet.new(), state_sources(content, ["complete"]))
  end

  defp later_state_sources(_message, later), do: later

  defp historical_materials(
         %{blocks: [%{content: %{"operation_materials" => materials} = content} = block]} =
           message
       )
       when map_size(materials) > 0 do
    origin =
      message.canonical_ref
      |> Map.take([:run_id, :parent_turn_ref, :run_sequence, :run_status])
      |> RequestIR.json_value()

    material =
      content
      |> Map.take(["work_id", "goal", "operation_materials"])
      |> Map.put("historical_origin", origin)

    [message |> Map.put(:blocks, [%{block | content: material}]) |> Map.delete(:base_refs)]
  end

  defp historical_materials(_message), do: []

  defp state_sources(content, statuses) do
    for {source, %{"status" => status}} <- Map.get(content, "coverage", %{}),
        status in statuses,
        into: MapSet.new(),
        do: source
  end

  # A state snapshot may also have recorded an observation revocation. Derive
  # the missing effective qualification from the authoritative history, rather
  # than retaining its old permissions, goal or budget for that reason.
  defp current_qualification(selected, canonical) do
    declared = observation_coverage(selected, :declared)
    supplied = Observation.supplied_identities(selected)

    effective =
      canonical
      |> observation_coverage()
      |> Map.take(MapSet.to_list(supplied))
      |> Map.reject(fn {ref, status} -> declared[ref] == status end)

    case qualification_text(effective, []) do
      "" ->
        selected

      text ->
        selected ++
          [RequestIR.message(:application_notice, :application, [RequestIR.text_block(text)])]
    end
  end

  @doc false
  def qualification_text(delta, []) when map_size(delta) == 0, do: ""

  def qualification_text(delta, omitted_base) do
    "\n当前材料资格（由对应 canonical 记录派生；旧材料不因供给变化或后续正向声明恢复资格；不是新读取。active_base_omitted_run_ids 表示该范围内最近主动供给已省略，旧 Base 不得恢复资格，后续实际供给仍可用）：\n" <>
      Jason.encode!(%{observation_coverage: delta, active_base_omitted_run_ids: omitted_base})
  end

  defp same_owner?(message, run) do
    keys = [:run_id, :work_id, :workspace_id, :session_id, :parent_turn_ref]

    not is_nil(MessageCoverage.identity(message)) and
      Map.take(message.canonical_ref, keys) == Map.take(run, keys)
  end

  defp active_scope_owner(message, run) do
    session_keys = [:work_id, :workspace_id, :session_id]

    with true <- active_scope?(message),
         %{} <- MessageCoverage.identity(message),
         %{canonical_ref: ref} <- message,
         :session <- RequestIR.session_scope(ref),
         true <- Map.take(ref, session_keys) == Map.take(run, session_keys) do
      Map.take(ref, session_keys ++ [:run_id, :parent_turn_ref])
    else
      _ -> nil
    end
  end

  defp active_scope?(
         %{role: "scope_update", provenance: "application", blocks: [%{type: "scope"}]} = message
       ) do
    not planned_read_scope?(message) and
      get_in(message, [:versions, "change_reason"]) not in [
        "observation_qualification_changed",
        "author_decision_committed",
        "run_transition_committed",
        "author_question_resolved"
      ]
  end

  defp active_scope?(_message), do: false

  defp planned_read_scope?(%{
         role: "scope_update",
         provenance: "application",
         blocks: [
           %{type: "scope", content: %{"operation" => %{"role" => "planned_exploration"}}}
         ]
       }),
       do: true

  defp planned_read_scope?(_message), do: false

  # A planned read is application provenance, but its base binding is no more
  # authoritative than the effective read that supplied it.
  defp usable_message_base_refs(
         %{
           blocks: [
             %{type: "scope", content: %{"operation" => %{"role" => "planned_exploration"}}}
           ]
         } = message,
         qualifications
       ) do
    observation = Observation.planned_read(message, qualifications)

    if Observation.usable?(observation) do
      sources = MapSet.new(observation.source_refs, &ref_key/1)
      Enum.filter(Map.get(message, :base_refs, []), &MapSet.member?(sources, ref_key(&1)))
    else
      []
    end
  end

  defp usable_message_base_refs(message, _qualifications), do: Map.get(message, :base_refs, [])

  def validate_bindings(%{refs: refs} = ir) when is_map(refs) do
    with :ok <- validate_base_bindings(ir) do
      for message <- ir.messages,
          %{type: "scope", content: content} <- message.blocks,
          reduce: :ok do
        :ok -> validate_scope_binding(ir, message, content)
        error -> error
      end
    end
  end

  def validate_bindings(_ir), do: {:error, :invalid_refs}

  defp validate_base_bindings(%{messages: messages, refs: refs}) do
    base_refs = Map.get(refs, :base_refs, [])

    if scope_source_refs?(base_refs) do
      registered = MapSet.new(base_refs, &ref_key/1)

      unregistered =
        messages
        |> Enum.flat_map(&Map.get(&1, :base_refs, []))
        |> Enum.map(&ref_key/1)
        |> Enum.reject(&MapSet.member?(registered, &1))
        |> Enum.uniq()

      if unregistered == [],
        do: :ok,
        else: {:error, {:base_binding_not_registered, unregistered}}
    else
      {:error, :invalid_refs}
    end
  end

  defp validate_scope_binding(ir, message, content) do
    with :ok <- validate_scope_metadata(message, ir.refs),
         :ok <- validate_scope_work(content, ir.run),
         :ok <- validate_scope_facts(content, message, ir.refs) do
      validate_scope_work_version(content, Map.get(message, :versions, %{}))
    end
  end

  def validate_scope_metadata(message, refs) do
    valid? =
      scope_source_refs?(Map.get(message, :source_refs, [])) and
        scope_source_refs?(Map.get(refs, :base_refs, [])) and
        is_map(Map.get(message, :versions, %{})) and
        scope_json?(Map.get(message, :versions, %{}))

    if valid?, do: :ok, else: {:error, :invalid_scope_metadata}
  end

  defp scope_source_refs?(refs) when is_list(refs),
    do: Enum.all?(refs, &valid_source_id?(ref_key(&1)))

  defp scope_source_refs?(_refs), do: false

  defp validate_scope_work(content, run) do
    if Map.get(content, "work_id") == field(run, :work_id),
      do: :ok,
      else: {:error, :scope_work_mismatch}
  end

  defp validate_scope_facts(content, message, ir_refs) do
    facts = scope_fact_records(Map.get(content, "facts", %{}))
    refs = Enum.map(facts, &Map.get(&1, "ref"))
    work_id = Map.get(content, "work_id")

    cond do
      not Enum.all?(refs, &valid_source_id?/1) ->
        {:error, :invalid_scope_fact_ref}

      Enum.any?(facts, &(Map.get(&1, "work_id") not in [nil, work_id])) ->
        {:error, :scope_fact_work_mismatch}

      length(refs) != length(Enum.uniq(refs)) ->
        {:error, :duplicate_scope_fact}

      true ->
        validate_scope_fact_sources(refs, message, ir_refs)
    end
  end

  defp validate_scope_fact_sources(refs, message, ir_refs) do
    supplied = Enum.map(Map.get(message, :source_refs, []), &ref_key/1)
    base = Enum.map(Map.get(ir_refs, :base_refs, []), &ref_key/1)

    cond do
      Enum.any?(refs, &(&1 not in supplied)) -> {:error, :scope_fact_without_source}
      Enum.any?(refs, &(&1 not in base)) -> {:error, :scope_source_not_supplied}
      true -> :ok
    end
  end

  # 只读取事实记录自身的身份；其嵌套关系/来源里的 ref 不是第二个事实实体。
  defp scope_fact_records(facts) do
    Enum.flat_map(facts, fn
      {"work", record} -> [record]
      {key, records} when key in ["chapters", "characters"] -> records
      {_key, value} -> scope_named_fact_records(value)
    end)
  end

  defp scope_named_fact_records(%{"ref" => _ref} = record), do: [record]

  defp scope_named_fact_records(records) when is_list(records),
    do: Enum.flat_map(records, &scope_named_fact_records/1)

  defp scope_named_fact_records(_value), do: []

  defp validate_scope_work_version(content, versions) do
    version = get_in(content, ["facts", "work", "version"])

    if version == field(versions, :work),
      do: :ok,
      else: {:error, :scope_work_version_mismatch}
  end

  @doc "按最近一次 scope 计算下一个 revision，与消息数量无关。"
  @spec next_revision(map()) :: pos_integer()
  def next_revision(ir) when is_map(ir) do
    ir.messages
    |> Enum.reverse()
    |> Enum.find_value(1, fn message ->
      if message.role == "scope_update" do
        versions = Map.get(message, :versions, %{})
        Map.get(versions, "scope_revision", Map.get(versions, :scope_revision, 0)) + 1
      end
    end)
  end

  @doc "追加当前运行事实并绑定实际供应的 Base；旧 Scope 与累计目录只保留为历史证据。"
  @spec append_update(map(), map(), map(), [map()], [map()]) :: map()
  def append_update(ir, content, versions, source_refs, base_refs)
      when is_map(ir) and is_map(content) and is_list(base_refs) do
    message =
      RequestIR.message(:scope_update, :application, [block(content)], %{
        versions: versions,
        source_refs: source_refs,
        base_refs: base_refs
      })

    %{
      ir
      | messages: ir.messages ++ [message],
        refs: Map.update(ir.refs, :base_refs, base_refs, &Enum.uniq(&1 ++ base_refs))
    }
  end

  defp valid_source_id?(id) when is_binary(id), do: String.valid?(id) and String.trim(id) != ""
  defp valid_source_id?(_id), do: false

  defp ref_key(ref) when is_binary(ref), do: ref
  defp ref_key(ref) when is_map(ref), do: Map.get(ref, :ref) || Map.get(ref, "ref")
  defp ref_key(_ref), do: nil

  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, to_string(key)))
  defp field(_map, _key), do: nil
end
