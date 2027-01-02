defmodule NovelApplication.ArchiveReadBasis do
  @moduledoc "Only actual supplied pages of one selector/version can qualify a complete archive material."
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation

  @doc "在本次请求的有效档案观察中选取人物身份。已读设定中出现的所指可定位人物，不取得原决定的改写权。"
  def person(
        %RequestIR{supply: %{}, run: %{work_id: work}} = request,
        work,
        %{"source_ref" => "character:" <> _ = ref, "observation_ref" => origin} = choice
      )
      when map_size(choice) == 2 do
    observation =
      Enum.find(Observation.usable_observations(request), &(Observation.identity(&1) == origin))

    facts =
      case observation do
        %{content: %{"tool" => tool, "facts" => facts}}
        when tool in ["find_characters", "read_character_profile"] ->
          facts

        _ ->
          NovelApplication.AuthorDecisionRead.facts(observation, "decisions")
      end

    Enum.find_value(facts, &NovelDomain.WorkDecisionSubject.identity(&1, ref))
  end

  def person(_, _, _), do: nil

  @doc "Resolve an actual whole asset or all its supplied same-snapshot field fragments."
  def asset_refs(%RequestIR{supply: %{}} = request, selected, source) do
    scope = material_scope(selected)
    snapshot = Observation.source_version(selected)

    with true <- is_binary(snapshot) and not is_nil(scope),
         %{"material_version" => version} = fact <-
           Enum.find(material_facts(selected), &(&1["ref"] == source)),
         true <- is_binary(version) do
      case fact do
        %{"data" => data} when is_map(data) ->
          {:ok, version, [Observation.identity(selected)]}

        %{"part_count" => count} when is_integer(count) and count > 0 ->
          observations = [selected | RequestIR.Observation.usable_observations(request)]

          parts =
            for obs <- observations,
                material_scope(obs) == scope,
                Observation.source_version(obs) == snapshot,
                %{
                  "ref" => ^source,
                  "material_version" => ^version,
                  "part_count" => ^count,
                  "part_index" => index
                } <- material_facts(obs),
                is_integer(index) and index >= 0 and index < count,
                do: {index, Observation.identity(obs)}

          by_index = parts |> Enum.uniq_by(&elem(&1, 0)) |> Enum.sort_by(&elem(&1, 0))

          if length(by_index) == count do
            {:ok, version, by_index |> Enum.map(&elem(&1, 1)) |> Enum.uniq()}
          else
            {:error, :asset_incomplete}
          end

        _ ->
          {:error, :source_ref_unavailable}
      end
    else
      _ -> {:error, :source_ref_unavailable}
    end
  end

  defp material_scope(%{
         content: %{"tool" => "read_character_profile", "selector" => selector},
         coverage: %{"kind" => "character_read_range"}
       }),
       do: {:character_profile, selector}

  defp material_scope(%{
         content: %{"tool" => "read_character_experiences", "selector" => selector},
         coverage: %{"kind" => "character_read_range"}
       }),
       do: {:character_experiences, selector}

  defp material_scope(%{
         content: %{"tool" => "read_author_decisions", "selector" => selector},
         coverage: %{"kind" => "author_decision_range"}
       }),
       do: {:author_decisions, selector}

  defp material_scope(%{
         content: %{"tool" => "read_world_rules", "selector" => selector},
         coverage: %{"kind" => "world_rule_range"}
       }),
       do: {:world_rule, selector}

  defp material_scope(%{
         content: %{"tool" => "read_writing_rules", "selector" => selector},
         coverage: %{"kind" => "writing_rule_range"}
       }),
       do: {:writing_rule, selector}

  defp material_scope(%{
         content: %{"tool" => "read_archive", "facet" => facet} = content,
         coverage: %{"kind" => "archive_fact_range"}
       })
       when facet not in ~w(decisions later character_passages),
       do: {:archive, facet, content["target_ref"]}

  defp material_scope(_), do: nil

  defp material_facts(%{content: %{"tool" => tool, "facts" => facts}})
       when tool in ["read_character_profile", "read_character_experiences"],
       do: facts

  defp material_facts(%{content: %{"tool" => "read_world_rules", "facts" => facts}}), do: facts

  defp material_facts(%{content: %{"tool" => "read_writing_rules", "facts" => facts}}), do: facts

  defp material_facts(%{content: %{"tool" => "read_archive", "facet" => facet, "facts" => facts}})
       when facet not in ~w(decisions later character_passages), do: facts

  defp material_facts(obs), do: NovelApplication.AuthorDecisionRead.facts(obs, "decisions")

  def refs(%RequestIR{supply: %{}} = request, work_id, facet, target, %{total: total} = page) do
    if request.run[:work_id] == work_id do
      request
      |> Observation.usable_observations()
      |> ranges(facet)
      |> Map.get({target, page.source_version, total}, [])
      |> covered_refs(total)
    end
  end

  def refs(_, _, _, _, _), do: nil

  @doc "只返回实际读全的同一选择范围、同一版本。声明工具时不为模型补读目录。"
  def complete_pages(observations, facet) do
    for {{target, _, total}, pages} <- ranges(observations, facet),
        refs = covered_refs(pages, total),
        is_list(refs),
        into: %{} do
      facts = for {_, _, ref, facts} <- pages, ref in refs, fact <- facts, do: fact
      {target, Enum.uniq_by(facts, & &1["ref"])}
    end
  end

  @doc "同一真实交付、同一已选版本、完整实际供应才授予沿稿资格。"
  def delivery_refs(observations) do
    for {{_, _, total} = key, pages} <- ranges(observations, :delivery),
        refs = covered_refs(pages, total),
        is_list(refs),
        into: %{},
        do: {key, refs}
  end

  defp range_target(
         %{
           content: %{
             "tool" => "read_delivery",
             "view" => "content",
             "material_kind" => "delivery_original",
             "artifact_ref" => ref,
             "version_ref" => short,
             "facts" => facts
           }
         },
         :delivery
       )
       when is_binary(ref) and is_binary(short), do: {{ref, short}, facts}

  defp range_target(
         %{content: %{"tool" => "read_archive", "facet" => facet, "facts" => facts} = content},
         facet
       ),
       do: {content["target_ref"], facts}

  defp range_target(_, _), do: nil

  defp ranges(observations, facet) do
    for %{
          coverage: %{
            "kind" => "archive_fact_range",
            "offset" => first,
            "returned" => size,
            "total" => total
          }
        } = obs <- observations,
        {target, facts} <- [range_target(obs, facet)],
        is_integer(first) and is_integer(size) and is_integer(total),
        first >= 0 and size > 0 and first + size <= total,
        is_list(facts) and length(facts) == size,
        version = Observation.source_version(obs),
        is_binary(version),
        ref = Observation.identity(obs),
        is_binary(ref),
        reduce: %{} do
      groups ->
        range = {first, first + size, ref, facts}
        Map.update(groups, {target, version, total}, [range], &[range | &1])
    end
  end

  defp covered_refs(pages, total) do
    {covered, refs} =
      Enum.reduce(Enum.sort(pages), {0, []}, fn {start, stop, ref, _}, {end_offset, refs} ->
        if start <= end_offset and stop > end_offset,
          do: {stop, [ref | refs]},
          else: {end_offset, refs}
      end)

    if covered == total and refs != [], do: Enum.reverse(refs), else: nil
  end
end
