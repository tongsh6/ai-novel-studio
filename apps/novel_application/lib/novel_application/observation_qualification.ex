defmodule NovelApplication.ObservationQualification do
  @moduledoc """
  Current qualification of already supplied observations. Reuses the actual read owner,
  preserving historical identity and original content; does not supply new materials.
  """

  alias NovelApplication.ExplorationService

  @doc """
  Requalify only previously supplied, identified read pages against their existing
  read owner. Return qualification, never the freshly read materials. The same
  normalized selector shares a read within this check.
  """
  def coverage(work_id, observations, session_id \\ nil)

  def coverage(work_id, observations, session_id) when is_binary(work_id) do
    {coverage, _cache} =
      Enum.reduce(observations, {%{}, %{}}, fn
        %{
          status: observed_status,
          content: %{
            "observation_ref" => "observation:" <> id = ref,
            "tool" => tool,
            "query" => query
          }
        } = observation,
        {entries, cache}
        when id != "" and is_binary(query) and observed_status in ["ok", "partial", "truncated"] ->
          case ExplorationService.selector(tool, query) do
            :unsupported ->
              {entries, cache}

            {:ok, selector} ->
              {status, cache} =
                qualify_read(work_id, session_id, tool, query, selector, observation, cache)

              {Map.put(entries, ref, %{"status" => status}), cache}

            :error ->
              {Map.put(entries, ref, %{"status" => "stale"}), cache}
          end

        _, acc ->
          acc
      end)

    coverage
  end

  def coverage(_work_id, _observations, _session_id), do: %{}

  defp current_read_scope?("session_message_read", observation, work_id, session_id) do
    is_binary(session_id) and
      get_in(observation, [:content, "facts", "work_id"]) == work_id and
      get_in(observation, [:content, "facts", "session_id"]) == session_id
  end

  defp current_read_scope?(tool, observation, work_id, session_id)
       when tool in ["session_adoptions", "session_message_search"] do
    is_binary(session_id) and get_in(observation, [:coverage, "work_id"]) == work_id and
      get_in(observation, [:coverage, "session_id"]) == session_id
  end

  defp current_read_scope?(_tool, observation, work_id, _session_id),
    do: get_in(observation, [:coverage, "work_id"]) == work_id

  defp qualify_read(work_id, session_id, tool, query, selector, observation, cache) do
    if current_read_scope?(tool, observation, work_id, session_id) do
      key = {tool, selector}

      {result, cache} =
        case Map.fetch(cache, key) do
          {:ok, result} ->
            {result, cache}

          :error ->
            result = ExplorationService.read_for_qualification(work_id, session_id, tool, query)
            {result, Map.put(cache, key, result)}
        end

      {qualification_status(observation, result), cache}
    else
      {"stale", cache}
    end
  end

  # Compare actual page bytes and source coordinates, not just length/version.
  # The original query/observation identity remain the historical receipt.
  defp qualification_status(observation, {:ok, current}) do
    observed = NovelCommon.RequestIR.json_value(observation)

    cond do
      current["status"] in ["stale", "unavailable"] -> "unavailable"
      not same_source_page?(observed, current) -> "stale"
      partial_coverage?(observed, current) -> "partial"
      true -> "complete"
    end
  end

  defp qualification_status(_observation, {:error, reason})
       when reason in [
              :target_missing,
              :not_found,
              :archive_offset_out_of_range,
              :memory_not_found,
              :memory_offset_out_of_range,
              :work_not_found,
              :stale_search_index,
              :adoption_not_found,
              :adoption_offset_out_of_range,
              :active_session_not_found,
              :session_message_not_found,
              :session_message_session_not_found,
              :session_message_scope_mismatch,
              :session_message_not_readable,
              :session_message_offset_out_of_range
            ],
       do: "stale"

  defp qualification_status(_observation, {:error, _reason}), do: "unavailable"

  defp same_source_page?(observed, current) do
    fields = ~w(source_refs versions omissions next_offset)

    Enum.all?(fields, &(Map.get(observed, &1) == Map.get(current, &1))) and
      page_coverage(observed) == page_coverage(current) and
      page_content(observed) == page_content(current)
  end

  defp page_content(item),
    do: Map.drop(item["content"] || %{}, ["query", "observation_ref"])

  # These annotations are derived from the live loop budget, not the page.
  defp page_coverage(item),
    do: Map.drop(item["coverage"] || %{}, ["coverage_note", "continuation_hint"])

  defp partial_coverage?(observed, current) do
    observed["status"] in ["partial", "truncated"] or
      current["status"] in ["partial", "truncated"] or
      not is_nil(current["next_offset"]) or
      get_in(current, ["coverage", "exhaustive"]) == false
  end
end
