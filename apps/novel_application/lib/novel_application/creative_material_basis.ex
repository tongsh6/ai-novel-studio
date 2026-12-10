defmodule NovelApplication.CreativeMaterialBasis do
  @moduledoc """
  Bind explicitly used literary sources to actual observations supplied in
  this request. No inferred dependency on all visible history or the work.
  """

  alias NovelApplication.ArchiveReadBasis
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation

  def bind(_work, _request, []), do: {:ok, []}

  def bind(work, %RequestIR{supply: %{}} = request, selections) when is_list(selections) do
    if request.run[:work_id] == work do
      observations =
        Map.new(RequestIR.usable_observations(request), &{Observation.identity(&1), &1})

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
        do: {:ok, bases |> Enum.reverse() |> Enum.uniq()},
        else: {:error, {:creative_material_required, Enum.reverse(issues)}}
    else
      {:error, :creative_material_required}
    end
  end

  def bind(_, _, _), do: {:error, :creative_material_required}

  defp selection_basis(
         work,
         request,
         observations,
         %{
           "observation_ref" => ref,
           "source_ref" => source
         } = selection
       )
       when map_size(selection) == 2 and is_binary(ref) and is_binary(source) do
    case Map.get(observations, ref) do
      %{
        content: %{"tool" => "read_archive", "facet" => "outline", "target_ref" => ^source},
        coverage: %{"total" => total}
      } = observation
      when is_integer(total) ->
        version = Observation.source_version(observation)

        with true <- is_binary(version),
             refs when is_list(refs) <-
               ArchiveReadBasis.refs(request, work, "outline", source, %{
                 source_version: version,
                 total_chars: total
               }) do
          {:ok, basis("outline", source, version, refs)}
        else
          _ -> {:error, :outline_incomplete}
        end

      %{content: %{"tool" => "read_archive", "facet" => "outline"}} ->
        {:error, :outline_target_required}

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
  defp material_kind(%{"tool" => "read_archive", "facet" => "characters"}), do: "character"

  defp material_kind(%{"tool" => "read_archive", "facet" => facet})
       when facet in ["profile", "rules", "foreshadowing"],
       do: facet

  defp material_kind(_), do: nil

  defp basis(kind, source, version, refs),
    do: %{"kind" => kind, "ref" => source, "version" => version, "observation_refs" => refs}
end
