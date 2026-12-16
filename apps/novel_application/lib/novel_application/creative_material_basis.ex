defmodule NovelApplication.CreativeMaterialBasis do
  @moduledoc """
  Bind explicitly used literary sources to actual observations supplied in
  this request. No inferred dependency on all visible history or the work.
  """

  alias NovelApplication.ArchiveReadBasis
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  @decision_facet NovelDomain.WorkDecision.facet()

  @doc "Shared model input for explicitly used, actually supplied literary materials."
  def selection_schema do
    %{
      "type" => "array",
      "description" => "逐项选择本稿实际采用的已读依据，包括限制写法的作者取舍、排除方向和明确留白。只读过而没有采用的内容不选。独立构思未用已有材料才填空数组。",
      "items" => %{
        "type" => "object",
        "properties" => %{
          "observation_ref" => %{"type" => "string", "description" => "实际供应的文学材料观察回执。"},
          "source_ref" => %{
            "type" => "string",
            "description" =>
              "从同一观察的 source_refs 选实际对象 ref。档案对象须已读完整或已收齐同版片段。作者取舍先通过 read_archive 的 decisions 核实，操作回执不授权使用。"
          }
        },
        "required" => ~w(observation_ref source_ref),
        "additionalProperties" => false
      }
    }
  end

  @doc "仅把本次请求里有取材资格的原件映射到短引用。清单顺序不参与引用身份。"
  def prose_choices(%RequestIR{supply: %{}, run: run} = request) do
    observations = Observation.usable_observations(request)
    index = Map.new(observations, &{Observation.identity(&1), &1})
    scope = Map.take(run, [:work_id, :session_id, :run_id, :parent_turn_ref])

    entries =
      for {obs, position} <- Enum.with_index(observations, 1),
          material_kind(obs.content) != nil,
          {%{"ref" => source} = item, ordinal} <- sources(obs),
          selection = %{"observation_ref" => Observation.identity(obs), "source_ref" => source},
          {:ok, basis} <- [selection_basis(run.work_id, request, index, selection)] do
        identity = :erlang.term_to_binary({scope, selection, basis["version"]}, [:deterministic])
        <<digest::binary-size(5), _::binary>> = :crypto.hash(:sha256, identity)
        key = "M" <> Base.encode16(digest)

        {key,
         %{selection: selection, label: label(obs, item, basis["kind"], "#{position}.#{ordinal}")}}
      end

    # 同码多义就不供应，也不允许在执行时挑其中一个。
    for {key, [choice]} <- Enum.group_by(entries, &elem(&1, 0), &elem(&1, 1)),
        into: %{},
        do: {key, choice}
  end

  # 长档案的单页可能只有分片，没有独立来源。资格仍由 asset_refs 按同版完整供给核实。
  defp sources(%{content: %{"tool" => "read_archive", "facts" => facts}}),
    do: facts |> Enum.with_index(1) |> Enum.uniq_by(fn {fact, _} -> fact["ref"] end)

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

    "读取#{position} #{kind} " <> String.slice(title, 0, 40) <> page
  end

  @doc "正文从短引用恢复实际读取和来源，仍由原有绑定及入库校验复核。"
  def bind_prose(_, _, []), do: {:ok, []}

  def bind_prose(work, %RequestIR{supply: %{}} = request, keys) when is_list(keys) do
    choices = prose_choices(request)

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

  def bind_prose(_, _, _), do: {:error, :creative_material_required}

  def error_message({:creative_material_required, issues}) do
    details =
      Enum.map_join(issues, "；", fn {index, reason} ->
        "used_materials[#{index}]：" <> selection_error_message(reason)
      end)

    "文学材料资格不满足：#{details}。仅修正实际采用的来源，不丢弃已采用材料的依赖。"
  end

  def error_message(:creative_material_required),
    do: "used_materials 必须明确声明实际采用的文学材料。作者主动设定或自由构思未采用旧材料时可为空数组；不要伪造引用。"

  def error_message(:creative_material_stale),
    do: "采用的文学材料已变化，请重新读取实际材料并核定候选。"

  def bind(_work, _request, []), do: {:ok, []}

  def bind(work, %RequestIR{supply: %{}} = request, selections) when is_list(selections) do
    if request.run[:work_id] == work and is_binary(request.run[:session_id]) do
      observations =
        Map.new(
          RequestIR.Observation.usable_observations(request),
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

    Enum.flat_map(bases, fn basis ->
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
      when facet in ["characters", "rules", "foreshadowing", "profile", @decision_facet] ->
        with {:ok, version, refs} <- ArchiveReadBasis.asset_refs(request, observation, source) do
          {:ok, basis(material_kind(observation.content), source, version, refs)}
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

  def selection_error_message(:unavailable_material),
    do: "请从本次可用材料中选择实际用过的短引用。缺少依据就补读，已定取舍查 decisions。"

  def selection_error_message(:asset_incomplete),
    do: "该对象的全部字段片段尚未在当前实际请求中供给；沿同版next_offset补齐，不能将单个片段当完整人物或设定。"

  def selection_error_message(:outline_incomplete),
    do: "定点大纲尚未完整读取；沿真实 next_offset 补齐同版本页面"

  def selection_error_message(:outline_target_required),
    do: "请使用完整定点大纲的 target_ref，不使用目录或其它设计对象的 ref"

  def selection_error_message(:not_literary_material),
    do:
      "该观察不是已采纳的文学材料；提案回执/未采纳候选、目录和位置不能当正式材料。可依据作者实际对话创作；确实采用正式材料时须读取并引用其真实文学版本，不能靠清空依赖绕过。位置依据由应用按实际目标自动绑定。"

  def selection_error_message(:source_ref_unavailable),
    do: "source_ref 不是该观察实际供应的带文学版本的 source_refs.ref；不要构造片段或其它对象 ref"

  def selection_error_message(:observation_unavailable),
    do: "observation_ref 未在本次实际供应的可用观察中；使用当前有效观察或重新读取"

  def selection_error_message(:invalid_selection),
    do: "每项必须有实际 observation_ref 和 source_ref"

  defp material_kind(%{"tool" => "read_chapter"}), do: "chapter"
  defp material_kind(%{"tool" => "search_prose"}), do: "search_excerpt"

  defp material_kind(%{"tool" => "read_archive", "facet" => "outline", "target_ref" => ref})
       when is_binary(ref), do: "outline"

  defp material_kind(%{"tool" => "read_archive", "facet" => "characters"}), do: "character"

  defp material_kind(%{"tool" => "read_archive", "facet" => facet})
       when facet in ["profile", "rules", "foreshadowing", @decision_facet],
       do: facet

  defp material_kind(_), do: nil

  defp basis(kind, source, version, refs),
    do: %{"kind" => kind, "ref" => source, "version" => version, "observation_refs" => refs}
end
