defmodule NovelApplication.ChapterMissionQualification do
  @moduledoc """
  Bind a derived mission to its actual input projection and successful receipt,
  and qualify that evidence against current materials at the execution boundary.
  Author decisions keep their priority; historical rationale is not current proof.
  No provider call or authoritative write is performed here.
  """

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Compaction
  alias NovelDomain.ChapterMission
  alias NovelDomain.ChapterMissionInputs
  alias NovelDomain.ChapterPlanDirection

  def wait_message(:mission_basis_stale),
    do: "此前推导的使命依据已经变化。本次没有生成候选，请重新确认或推导使命后继续。"

  def wait_message(:mission_basis_unavailable),
    do: "当前无法核实此前使命的依据。本次没有生成候选，请重新读取材料或确认使命后继续。"

  def missing_label_detail(ref) do
    %{
      basis_ref: ref,
      production_write_performed: false,
      execution_authorized: false,
      canon_written: false
    }
  end

  @doc "使命响应到达时按当前作者版本、材料和规划范围重验原请求。"
  def qualify_returned_draft({:ok, %{mission: nil} = fresh}, draft, sent_basis) do
    fields = [:inputs, :volume_scope, :work_skeleton]

    if Map.take(fresh, fields) == Map.take(draft, fields) and
         observations_current?(sent_basis.observations, fresh.usable_observations),
       do: :ok,
       else: {:error, :mission_basis_stale}
  end

  def qualify_returned_draft({:ok, _changed}, _draft, _basis), do: {:error, :mission_basis_stale}

  def qualify_returned_draft({:error, reason}, _draft, _basis)
      when reason in [:invalid_author_draft_target, :planning_volume_scope_stale],
      do: {:error, :mission_basis_stale}

  def qualify_returned_draft({:error, :mission_material_unavailable}, _draft, _basis),
    do: {:error, :mission_basis_unavailable}

  def qualify_returned_draft({:error, _} = error, _draft, _basis), do: error

  def inputs_payload(inputs) do
    %{
      mode: Atom.to_string(inputs.mode),
      chapter: mission_chapter(inputs.chapter),
      items:
        Enum.map(inputs.items, &Map.update!(&1, :group, fn group -> Atom.to_string(group) end)),
      undated_foreshadow_count: inputs.undated_foreshadow_count,
      written_progress: inputs.written_progress,
      source_coverage: inputs.source_coverage
    }
  end

  @doc """
  Requalify an already derived mission at the execution boundary. The original
  successful receipt is the proof, not a reconstructed historical snapshot.
  Author decisions take priority; their old rationale is historical evidence.
  """
  def current_for_execution(nil, _read, _request, _tool_name), do: {:ok, nil}

  def current_for_execution(staged, read, request, tool_name) when is_function(read, 0) do
    mission = ChapterMission.from_map(staged)
    qualify_current(read.(), mission, request, tool_name)
  rescue
    _ -> {:error, :unavailable}
  end

  def current_for_execution(_staged, _read, _request, _tool_name), do: {:error, :unavailable}

  defp qualify_current({%ChapterMission{} = author, _inputs}, _mission, _request, _tool_name) do
    if ChapterMission.author_version?(author),
      do: {:ok, author_execution_projection(author)},
      else: {:error, :unavailable}
  end

  defp qualify_current({nil, _inputs}, %{degraded: true} = mission, _request, _tool_name),
    do: {:ok, mission}

  defp qualify_current({nil, inputs}, mission, request, tool_name) when is_function(inputs, 0) do
    if ChapterMission.author_version?(mission) do
      # The author-approved version was removed or can no longer be read.
      {:error, :unavailable}
    else
      qualify_derived_mission(mission, inputs, request, tool_name)
    end
  end

  defp qualify_current(_current, _mission, _request, _tool_name), do: {:error, :unavailable}

  defp qualify_derived_mission(mission, inputs, request, tool_name) do
    with {:ok, proof} <- mission_proof(request, mission, tool_name),
         %ChapterMissionInputs{} = current <- inputs.() do
      qualify_proof(proof, current, request, mission)
    else
      _ -> {:error, :unavailable}
    end
  end

  defp author_execution_projection(mission) do
    %{
      mission
      | must_advance: Enum.map(mission.must_advance, &annotate_author_basis/1),
        must_avoid: Enum.map(mission.must_avoid, &annotate_author_basis/1)
    }
  end

  defp annotate_author_basis(item) do
    case item["basis_label"] do
      text when is_binary(text) and text != "" ->
        Map.put(item, "basis_label", "作者确认时依据（历史，不代表当前事实）： " <> text)

      _ ->
        item
    end
  end

  defp mission_proof(%RequestIR{} = request, mission, tool_name) do
    ref = ChapterMission.ref(mission)
    owner = request.run[:run_id]
    reason = "#{tool_name}_validated"

    proofs =
      for message <- request.messages,
          get_in(message, [:canonical_ref, :run_id]) in [nil, owner],
          is_nil(Map.get(message, :session_history_run_id)),
          %{type: "validation_result", status: "passed", reason_code: ^reason, detail: detail} <-
            message.blocks,
          detail["mission_ref"] == ref,
          is_binary(ref),
          is_map(detail["mission_basis"]),
          do: detail["mission_basis"]

    case proofs do
      [proof] -> {:ok, proof}
      _ -> {:error, :unavailable}
    end
  end

  defp mission_proof(_request, _mission, _tool_name), do: {:error, :unavailable}

  defp qualify_proof(proof, inputs, request, mission) do
    current_fingerprint = fingerprint(inputs_payload(inputs))

    if proof["inputs"] == current_fingerprint and
         proof["goal_version"] == map_get(request.run[:goal], :version) and
         observations_current?(proof["observations"] || [], observation_fingerprints(request)) do
      {:ok, mission}
    else
      {:error, :stale}
    end
  end

  def basis(request) do
    %{
      inputs: fingerprint(mission_input_scope(request)),
      goal_version: map_get(request.run[:goal], :version),
      observations: observation_fingerprints(request)
    }
  end

  defp mission_input_scope(request) do
    request.messages
    |> Compaction.project()
    |> Enum.reverse()
    |> Enum.find_value(fn
      %{
        role: "scope_update",
        provenance: "application",
        blocks: [%{type: "scope", content: content}]
      } ->
        get_in(content, ["operation", "mission_inputs"])

      _ ->
        nil
    end)
  end

  defp observations_current?(sent, current),
    do: MapSet.subset?(MapSet.new(sent), MapSet.new(current))

  def observation_fingerprints(nil), do: []

  def observation_fingerprints(request) do
    request
    |> RequestIR.usable_observations()
    |> Enum.map(&fingerprint/1)
    |> Enum.uniq()
    |> Enum.sort()
  end

  defp fingerprint(value) do
    :crypto.hash(:sha256, :erlang.term_to_binary(RequestIR.json_value(value), [:deterministic]))
    |> Base.encode16(case: :lower)
  end

  @doc "Current requalification must not turn a failed configured reader into true empty."
  def read_current(reader, work_id, default) when is_function(reader, 1) do
    case reader.(work_id) do
      nil when is_nil(default) -> nil
      value when is_list(default) and is_list(value) -> value
      value when is_nil(default) and is_map(value) -> value
      _ -> raise ArgumentError, "mission material unavailable"
    end
  end

  def read_current(_reader, _work_id, default), do: default

  @doc "Use the already-read lists from this execution, not the reader ports again."
  def require_current_sources!(sources) do
    if Enum.any?(sources, fn {_key, result} -> result == :unavailable end),
      do: raise(ArgumentError, "mission material unavailable")

    sources
  end

  @doc "A current work/chapter read failure cannot qualify an earlier mission."
  def require_current_context!(context) do
    status = context && Map.get(context, :source_status, %{})

    if is_nil(context) or
         Enum.any?(
           [:work, :chapters],
           &(map_get(status, &1) in [:unavailable, :stale, "unavailable", "stale"])
         ) do
      raise ArgumentError, "mission context unavailable"
    end

    context
  end

  defp mission_chapter(nil), do: nil

  defp mission_chapter(chapter) do
    Map.update!(chapter, :direction, &ChapterPlanDirection.to_storage/1)
  end

  defp map_get(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil
end
