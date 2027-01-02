defmodule NovelApplication.CreativeMaterialBasis do
  @moduledoc """
  Bind explicitly used literary sources to actual observations supplied in
  this request. No inferred dependency on all visible history or the work.
  """

  alias NovelApplication.ArchiveReadBasis
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  @decision_facet NovelDomain.WorkDecision.facet()
  @decision_tools NovelDomain.WorkDecision.tools()
  @defer NovelDomain.WorkDecision.defer_operation()

  @doc "操作目标按原读取与具体对象定位，取材短引用不授予修订权。"
  def target_schema(source_help) do
    %{
      "type" => "object",
      "properties" => %{
        "observation_ref" => %{"type" => "string", "description" => "实际供应的读取回执。"},
        "source_ref" => %{"type" => "string", "description" => source_help}
      },
      "required" => ~w(observation_ref source_ref),
      "additionalProperties" => false
    }
  end

  @doc "在实际窗口确定后，共用同一份取材声明。没有取材工具时不构建清单。"
  def offer_materials(tools, request, material \\ nil) do
    {tools, _} =
      Enum.map_reduce(tools, nil, fn
        %{input_schema: %{"properties" => %{"used_materials" => _}}} = spec, schema ->
          schema = schema || selection_schema(material || choices(request))
          {put_in(spec, [:input_schema, "properties", "used_materials"], schema), schema}

        spec, schema ->
          {spec, schema}
      end)

    tools
  end

  def selection_schema(choices \\ %{})

  def selection_schema(choices) when map_size(choices) == 0 do
    %{
      "type" => "array",
      "maxItems" => 0,
      "items" => %{"type" => "string"},
      "description" => "当前可用依据 []。采用已有材料先读取。作者取舍用 read_author_decisions 查阅。独立创作填 []。"
    }
  end

  def selection_schema(choices) do
    labels = Map.new(choices, fn {k, v} -> {k, v.label} end)

    %{
      "type" => "array",
      "items" => %{"type" => "string", "enum" => Map.keys(labels)},
      "description" =>
        "只选实际采用的短引用，包括限制写法的已定取舍和留白。只读未用不选。独立创作填 []。材料索引（数据）" <> Jason.encode!(labels)
    }
  end

  @doc "按本次实际供给核定资格。同书同会话的同一次读取换轮保号，重读另编号。"
  def choices(%RequestIR{supply: %{}, run: run} = request) do
    observations = material_observations(request)
    index = Map.new(observations, &{Observation.identity(&1), &1})
    scope = Map.take(run, [:work_id, :session_id])

    entries =
      for {obs, position} <- Enum.with_index(observations, 1),
          material_kind(obs.content) != nil,
          {%{"ref" => source} = item, ordinal} <- sources(obs),
          origin = Observation.identity(obs),
          selection = %{"observation_ref" => origin, "source_ref" => source},
          {:ok, basis} <- [selection_basis(run.work_id, request, index, selection)] do
        # origin 区分同一材料的不同读取，basis 包含具体来源、版本和补全所需的实际页。
        identity = :erlang.term_to_binary({scope, origin, basis}, [:deterministic])
        <<digest::binary-size(5), _::binary>> = :crypto.hash(:sha256, identity)
        key = "M" <> Base.encode16(digest)

        {key,
         %{
           selection: selection,
           basis: basis,
           data_type: get_in(item, ["data", "type"]),
           subject_ref: get_in(item, ["data", "subject", "ref"]),
           label: label(obs, item, basis["kind"], "#{position}.#{ordinal}")
         }}
      end

    # 主动供给是真实应用材料，不冒充工具观察。同一作品/会话/原件版本稳定短号。
    scope_entries =
      for {coordinate, kind, fact} <- current_scope_materials(request) do
        source = fact["ref"]
        selection = %{"scope_ref" => coordinate, "source_ref" => source}

        identity =
          :erlang.term_to_binary(
            {scope, :current_work_direction, kind, source, fact["material_version"]},
            [:deterministic]
          )

        <<digest::binary-size(5), _::binary>> = :crypto.hash(:sha256, identity)
        data = fact["data"]
        title = data["statement"] || data["summary"] || data["title"] || source

        basis = %{
          "kind" => kind,
          "ref" => source,
          "version" => fact["material_version"],
          "scope_ref" => coordinate,
          "observation_refs" => []
        }

        {"M" <> Base.encode16(digest),
         %{
           selection: selection,
           basis: basis,
           data_type: data["type"],
           subject_ref: get_in(data, ["subject", "ref"]),
           label: "当前作品方向 #{kind} " <> String.slice(title, 0, 40)
         }}
      end

    # 同码多义就不供应，也不允许在执行时挑其中一个。
    for {key, [choice]} <- Enum.group_by(entries ++ scope_entries, &elem(&1, 0), &elem(&1, 1)),
        into: %{},
        do: {key, choice}
  end

  defp current_scope_materials(%RequestIR{supply: %{}, run: run, messages: messages}) do
    Enum.find_value(Enum.reverse(messages), [], fn
      %{
        role: "scope_update",
        provenance: "application",
        versions: %{"change_reason" => "formal_context_basis_committed"},
        canonical_ref: %{work_id: work, session_id: session, run_id: id, run_sequence: n},
        blocks: [%{content: %{"current_work_direction" => direction}}]
      }
      when work == run.work_id and session == run.session_id ->
        covered = MapSet.new(Map.get(direction, "already_supplied", []), & &1["ref"])
        coordinate = %{"run_id" => id, "run_sequence" => n}

        for {kind, fact} <- scope_facts(direction),
            not MapSet.member?(covered, fact["ref"]),
            do: {coordinate, kind, fact}

      _ ->
        nil
    end)
  end

  defp scope_facts(%{
         "profile" => profile,
         "rules" => rules,
         "outline" => outline,
         "decisions" => decisions
       }) do
    profile_entries =
      if map_size(Map.drop(profile["data"], ~w(title genre))) > 0 and
           Enum.any?(Map.drop(profile["data"], ~w(title genre)), fn {_, value} ->
             value not in [nil, "", []]
           end),
         do: [{"profile", profile}],
         else: []

    outline_entries = if outline["data"] == %{}, do: [], else: [{"outline", outline}]

    profile_entries ++
      outline_entries ++
      Enum.map(rules, &{"rules", &1}) ++ Enum.map(decisions, &{@decision_facet, &1})
  end

  defp scope_facts(_), do: []

  # 同一作者输入下真实、已提交并经当前版本资格核定的决定可以直接取材。
  # 历史回执不直接授予新一轮取材资格；新轮仍按普通档案来源核对。
  defp material_observations(request) do
    current = MapSet.new(Observation.current_turn_observations(request), &Observation.identity/1)

    Enum.filter(Observation.usable_observations(request), fn
      %{content: %{"tool" => tool}} = obs when tool in @decision_tools ->
        MapSet.member?(current, Observation.identity(obs))

      _ ->
        true
    end)
  end

  # 原始业务事实和精确版本必须同时在真实工具回执中，拒绝、已撤销、待决定都不构成材料。
  defp receipt_materials(%{"facts" => facts}, refs) when is_list(facts) do
    for %{"decision_ref" => ref, "revision_ref" => version, "active" => true} = fact <- facts,
        fact["outcome"] in ["committed", "replayed"],
        fact["operation"] != @defer,
        is_binary(fact["statement"]),
        Enum.any?(refs, fn source ->
          RequestIR.json_value(source) == %{"ref" => ref, "material_version" => version}
        end) do
      %{
        "ref" => ref,
        "material_version" => version,
        "data" => Map.take(fact, ~w(statement subject scope question options))
      }
    end
  end

  defp receipt_materials(_, _), do: []

  # 长档案的单页可能只有分片，没有独立来源。资格仍由 asset_refs 按同版完整供给核实。
  defp sources(%{content: %{"tool" => tool, "facts" => facts}})
       when tool in [
              "read_archive",
              "read_character_profile",
              "read_world_rules",
              "read_writing_rules"
            ],
       do: facts |> Enum.with_index(1) |> Enum.uniq_by(fn {fact, _} -> fact["ref"] end)

  defp sources(%{content: %{"tool" => "read_author_decisions"}} = obs),
    do:
      obs
      |> NovelApplication.AuthorDecisionRead.facts("decisions")
      |> Enum.with_index(1)
      |> Enum.uniq_by(fn {fact, _} -> fact["ref"] end)

  defp sources(%{content: %{"tool" => tool} = content, source_refs: refs})
       when tool in @decision_tools,
       do: content |> receipt_materials(refs) |> Enum.with_index(1)

  defp sources(obs),
    do: obs.source_refs |> Enum.map(&RequestIR.json_value/1) |> Enum.with_index(1)

  defp label(obs, item, kind, position) do
    data = item["data"] || %{}

    title =
      item["label"] || data["name"] || data["statement"] || data["title"] || data["summary"] ||
        item["ref"]

    page =
      case obs.coverage do
        %{"kind" => "character_range", "offset" => offset, "returned" => count} ->
          " [#{offset},#{offset + count})"

        _ ->
          ""
      end

    origin = if obs.content["tool"] in @decision_tools, do: "本轮已记住", else: "读取"
    "#{origin}#{position} #{kind} " <> String.slice(title, 0, 40) <> page
  end

  @doc "从 used_materials 的短引用恢复实际读取和来源，仍由原有绑定及入库校验复核。"
  def bind_used(_, _, []), do: {:ok, []}

  def bind_used(work, %RequestIR{supply: %{}} = request, keys) when is_list(keys) do
    choices = choices(request)

    unknown =
      for {key, index} <- Enum.with_index(keys),
          not Map.has_key?(choices, key),
          do: {index, :unavailable_material}

    if unknown == [] do
      bind(work, request, Enum.map(keys, &choices[&1].selection))
    else
      {:error, {:creative_material_required, unknown}}
    end
  end

  def bind_used(_, _, _), do: {:error, :creative_material_required}

  def error_message({:creative_material_required, issues}) do
    fields = Enum.map_join(issues, "、", fn {index, _} -> "used_materials[#{index}]" end)

    "#{fields} 无法核实。请从本次可用材料中选择实际采用的短引用。缺少依据就补读，已定取舍查 decisions。保留实际使用的全部依据。"
  end

  def error_message(:creative_material_required),
    do: "used_materials 只填本次实际采用的短引用，未采用已有材料时明确填 []。"

  def error_message(:creative_material_stale),
    do: "采用的文学材料已变化，请重新读取实际材料并核定候选。"

  def bind(_work, _request, []), do: {:ok, []}

  def bind(work, %RequestIR{supply: %{}} = request, selections) when is_list(selections) do
    if request.run[:work_id] == work and is_binary(request.run[:session_id]) do
      observations =
        Map.new(
          material_observations(request),
          &{Observation.identity(&1), &1}
        )

      {bases, issues} =
        selections
        |> Enum.with_index()
        |> Enum.reduce({[], []}, fn {selection, index}, {bases, issues} ->
          case selection_basis(work, request, observations, selection) do
            {:ok, basis} -> {[basis | bases], issues}
            {:error, reason} -> {bases, [{index, reason} | issues]}
          end
        end)

      if issues == [],
        do:
          {:ok,
           bases |> Enum.reverse() |> Enum.uniq() |> with_source_session(request.run[:session_id])},
        else: {:error, {:creative_material_required, Enum.reverse(issues)}}
    else
      {:error, :creative_material_required}
    end
  end

  def bind(_, _, _), do: {:error, :creative_material_required}

  @doc "Bind inherited selections to their actual owner; preserve an earlier explicit source."
  def with_source_session(bases, session) when is_binary(session) do
    Enum.map(bases, &Map.put_new(&1, "source_session_id", session))
  end

  @doc "沿用底稿真实来源。只在取舍已撤销或新稿重新引用同一项时移除旧依据。"
  def revision(previous, session, selected, withdrawn) do
    replaced = MapSet.new(NovelDomain.WorkDecision.material_refs(selected), &elem(&1, 0))
    excluded = MapSet.union(replaced, withdrawn)

    inherited =
      previous
      |> with_source_session(session)
      |> Enum.reject(fn
        %{"kind" => @decision_facet, "ref" => ref} -> MapSet.member?(excluded, ref)
        _ -> false
      end)

    Enum.uniq(inherited ++ selected)
  end

  @doc """
  Author-facing evidence from exact selected historical observations, indexed
  by their actual source session. Not a fresh read or new literary authority.
  """
  def evidence(bases, rows_by_session) when is_map(rows_by_session) do
    observations =
      for {session, rows} <- rows_by_session,
          %{"role" => "tool", "provenance" => "tool_result", "blocks" => blocks} = row <- rows,
          %{"type" => "observation"} = block <- blocks,
          into: %{},
          do: {{session, Observation.identity(block)}, {block, row.recorded_at}}

    Enum.flat_map(bases, fn
      %{"scope_ref" => coordinate} = basis ->
        [
          scope_evidence(
            basis,
            coordinate,
            Map.get(rows_by_session, basis["source_session_id"], [])
          )
        ]

      basis ->
        Enum.map(basis["observation_refs"], fn observation_ref ->
          case Map.get(observations, {basis["source_session_id"], observation_ref}) do
            nil ->
              %{kind: basis["kind"], available: false}

            {observation, at} ->
              case evidence_page(basis, observation_ref, observation) do
                %{available: true} = page -> Map.put(page, :recorded_at, at)
                missing -> missing
              end
          end
        end)
    end)
  end

  defp scope_evidence(basis, coordinate, rows) do
    with %{
           "role" => "scope_update",
           "provenance" => "application",
           "versions" => %{"change_reason" => "formal_context_basis_committed"},
           "blocks" => [%{"content" => %{"current_work_direction" => direction}}]
         } = row <-
           Enum.find(rows, &(&1[:scope_ref] == coordinate)),
         {kind, fact} <-
           Enum.find(scope_facts(direction), fn {kind, fact} ->
             kind == basis["kind"] and fact["ref"] == basis["ref"] and
               fact["material_version"] == basis["version"]
           end) do
      %{
        kind: kind,
        available: true,
        label: nil,
        read_status: "ok",
        coverage: %{"kind" => "current_work_direction", "fields" => Map.keys(fact["data"])},
        facts: [fact],
        chapter_context: nil,
        recorded_at: row.recorded_at
      }
    else
      _ -> %{kind: basis["kind"], available: false}
    end
  end

  defp evidence_page(
         %{"kind" => @decision_facet, "ref" => ref, "version" => version},
         _observation_ref,
         %{"content" => %{"tool" => tool} = content, "source_refs" => refs} = obs
       )
       when tool in @decision_tools do
    matching =
      Enum.filter(
        receipt_materials(content, refs),
        &(&1["ref"] == ref and &1["material_version"] == version)
      )

    if obs["status"] == "ok" and matching != [] do
      %{
        kind: @decision_facet,
        available: true,
        label: nil,
        read_status: obs["status"],
        coverage: %{},
        facts: matching,
        chapter_context: nil
      }
    else
      %{kind: @decision_facet, available: false}
    end
  end

  defp evidence_page(
         %{"kind" => kind, "ref" => ref, "version" => version},
         _observation_ref,
         %{"content" => %{"facts" => facts} = content} = obs
       )
       when kind in ["character", "rules", "foreshadowing", "profile", "outline", @decision_facet] and
              is_list(facts) do
    matching = Enum.filter(facts, &(&1["ref"] == ref and &1["material_version"] == version))

    if matching != [] and material_kind(content) == kind and
         obs["status"] in ["ok", "partial", "truncated"] do
      %{
        kind: kind,
        available: true,
        label: nil,
        read_status: obs["status"],
        coverage: Map.take(obs["coverage"] || %{}, ["kind", "offset", "returned", "total"]),
        facts: matching,
        chapter_context: nil
      }
    else
      %{kind: kind, available: false}
    end
  end

  defp evidence_page(%{"kind" => kind, "ref" => ref, "version" => version}, observation_ref, obs) do
    source = Enum.find(obs["source_refs"] || [], &(is_map(&1) and &1["ref"] == ref))
    content = obs["content"] || %{}

    matches =
      if kind == "outline" do
        content["tool"] == "read_archive" and content["facet"] == "outline" and
          content["target_ref"] == ref and get_in(obs, ["versions", observation_ref]) == version
      else
        is_map(source) and source["material_version"] == version and
          material_kind(content) == kind
      end

    if matches and obs["status"] in ["ok", "partial", "truncated"] do
      {text, context} = evidence_text(kind, ref, source, content)

      if is_binary(text) do
        %{
          kind: kind,
          available: true,
          label: if(source, do: source["label"]),
          read_status: obs["status"],
          coverage: Map.take(obs["coverage"] || %{}, ~w(offset returned total)),
          text: text,
          chapter_context: context
        }
      else
        %{kind: kind, available: false}
      end
    else
      %{kind: kind, available: false}
    end
  end

  defp evidence_text("chapter", _ref, _source, content) do
    segments = content["segments"] || []
    {Enum.map_join(segments, "", & &1["text"]), content["summary"]}
  end

  defp evidence_text("search_excerpt", ref, _source, content) do
    hit = Enum.find(content["hits"] || [], &(&1["ref"] == ref))
    {if(hit, do: hit["snippet"]), nil}
  end

  defp evidence_text("outline", _ref, _source, content), do: {content["summary"], nil}

  defp evidence_text(_kind, _ref, %{"byte_range" => %{"start" => start, "end" => stop}}, %{
         "summary" => text
       })
       when is_binary(text) and is_integer(start) and is_integer(stop) and
              start >= 0 and stop >= start and stop <= byte_size(text),
       do: {binary_part(text, start, stop - start), nil}

  defp evidence_text(_, _, _, _), do: {nil, nil}

  defp selection_basis(
         work,
         request,
         _observations,
         %{"scope_ref" => coordinate, "source_ref" => source} = selection
       )
       when map_size(selection) == 2 and is_binary(source) and is_map(coordinate) do
    if request.run[:work_id] == work do
      case Enum.find(current_scope_materials(request), fn {ref, _, fact} ->
             ref == coordinate and fact["ref"] == source
           end) do
        {_, kind, %{"material_version" => version}} when is_binary(version) ->
          {:ok,
           %{
             "kind" => kind,
             "ref" => source,
             "version" => version,
             "scope_ref" => coordinate,
             "observation_refs" => []
           }}

        _ ->
          {:error, :source_ref_unavailable}
      end
    else
      {:error, :source_ref_unavailable}
    end
  end

  defp selection_basis(
         _work,
         request,
         observations,
         %{
           "observation_ref" => ref,
           "source_ref" => source
         } = selection
       )
       when map_size(selection) == 2 and is_binary(ref) and is_binary(source) do
    case Map.get(observations, ref) do
      %{content: %{"tool" => "read_archive", "facet" => "outline", "target_ref" => ^source}} =
          observation ->
        case ArchiveReadBasis.asset_refs(request, observation, source) do
          {:ok, version, refs} -> {:ok, basis("outline", source, version, refs)}
          _ -> {:error, :outline_incomplete}
        end

      %{content: %{"tool" => "read_archive", "facet" => "outline"}} ->
        {:error, :outline_target_required}

      %{content: %{"tool" => "read_archive", "facet" => facet}} = observation
      when facet in ["rules", "foreshadowing", "profile"] ->
        with {:ok, version, refs} <- ArchiveReadBasis.asset_refs(request, observation, source) do
          {:ok, basis(material_kind(observation.content), source, version, refs)}
        end

      %{content: %{"tool" => "read_character_profile"}} = observation ->
        with {:ok, version, refs} <- ArchiveReadBasis.asset_refs(request, observation, source) do
          {:ok, basis("character", source, version, refs)}
        end

      %{content: %{"tool" => "read_world_rules"}} = observation ->
        with {:ok, version, refs} <- ArchiveReadBasis.asset_refs(request, observation, source) do
          {:ok, basis("rules", source, version, refs)}
        end

      %{content: %{"tool" => "read_writing_rules"}} = observation ->
        with {:ok, version, refs} <- ArchiveReadBasis.asset_refs(request, observation, source) do
          {:ok, basis("rules", source, version, refs)}
        end

      %{content: %{"tool" => "read_author_decisions"}} = observation ->
        with {:ok, version, refs} <- ArchiveReadBasis.asset_refs(request, observation, source) do
          {:ok, basis(@decision_facet, source, version, refs)}
        end

      %{content: %{"tool" => tool} = content, source_refs: refs} when tool in @decision_tools ->
        case Enum.find(receipt_materials(content, refs), &(&1["ref"] == source)) do
          %{"material_version" => version} ->
            {:ok, basis(@decision_facet, source, version, [ref])}

          _ ->
            {:error, :source_ref_unavailable}
        end

      %{content: content, source_refs: source_refs} ->
        kind = material_kind(content)

        version =
          Enum.find_value(source_refs, fn source_ref ->
            case RequestIR.json_value(source_ref) do
              %{"ref" => ^source, "material_version" => version} when is_binary(version) ->
                version

              _ ->
                nil
            end
          end)

        cond do
          not is_binary(kind) -> {:error, :not_literary_material}
          not is_binary(version) -> {:error, :source_ref_unavailable}
          true -> {:ok, basis(kind, source, version, [ref])}
        end

      _ ->
        {:error, :observation_unavailable}
    end
  end

  defp selection_basis(_, _, _, _), do: {:error, :invalid_selection}

  defp material_kind(%{"tool" => "read_chapter"}), do: "chapter"
  defp material_kind(%{"tool" => "search_prose"}), do: "search_excerpt"

  defp material_kind(%{"tool" => "read_archive", "facet" => "outline", "target_ref" => ref})
       when is_binary(ref), do: "outline"

  defp material_kind(%{"tool" => "read_character_profile"}), do: "character"
  defp material_kind(%{"tool" => "read_world_rules"}), do: "rules"
  defp material_kind(%{"tool" => "read_writing_rules"}), do: "rules"

  defp material_kind(%{"tool" => "read_archive", "facet" => facet})
       when facet in ["profile", "rules", "foreshadowing"],
       do: facet

  defp material_kind(%{"tool" => "read_author_decisions"}), do: @decision_facet

  defp material_kind(%{"tool" => tool}) when tool in @decision_tools, do: @decision_facet
  defp material_kind(_), do: nil

  defp basis(kind, source, version, refs),
    do: %{"kind" => kind, "ref" => source, "version" => version, "observation_refs" => refs}
end
