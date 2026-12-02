defmodule NovelApplication.ActionValidator do
  @moduledoc """
  UI action 验证器。拒绝 stale、invented、disabled action。
  UI 只能提交 TurnResult 中给出的 AvailableAction。
  """

  alias NovelApplication.ProseQualityService
  alias NovelCommon.ProseEvidence
  alias NovelCommon.RequestIR
  alias NovelDomain.AuthorActionInput

  @doc """
  验证 AuthorActionInput 是否合法。返回 :ok 或 {:error, reason}。
  """
  @spec validate(AuthorActionInput.t(), map() | nil, keyword()) :: :ok | {:error, String.t()}
  def validate(%AuthorActionInput{} = input, source_turn_result \\ nil, opts \\ []) do
    with :ok <- check_required(input),
         :ok <- check_not_stale(input, source_turn_result),
         {:ok, action} <- available_action(input, source_turn_result),
         :ok <- check_scoped_refs(input, action),
         :ok <- check_candidate_purpose(input, source_turn_result),
         :ok <- check_not_expired(action, opts),
         :ok <- check_not_disabled(action) do
      check_quality_selection(input, source_turn_result, action)
    end
  end

  @doc "Resolve the actual offered selection; reused by admission and revision preparation."
  def select_quality_findings(
        %AuthorActionInput{action_type: "revise_from_findings"} = input,
        source
      ) do
    with :ok <- check_not_stale(input, source),
         {:ok, action} <- available_action(input, source),
         :ok <- check_not_disabled(action),
         true <- input.target_ref == action_field(action, :target_ref) do
      select_quality_findings(input, source, action)
    else
      false -> {:error, "quality revision target does not match offered action"}
      error -> error
    end
  end

  @doc """
  Bind the selected findings to the actual current pending entry. Historical
  review bytes establish provenance, not continuing permission to revise a
  candidate after its identity, eligibility or contents have changed.
  The caller supplies the current work-wide pending projection.
  """
  def select_current_quality_findings(%AuthorActionInput{} = input, source, pending, session_id)
      when is_list(pending) and is_binary(session_id) do
    with {:ok, selection} <- select_quality_findings(input, source),
         [entry] <- Enum.filter(pending, &(source_field(&1, :artifact_id) == input.target_ref)),
         true <- source_field(entry, :source_session_id) == session_id,
         true <- source_field(entry, :source_turn_ref) == input.source_turn_ref,
         true <- ProseQualityService.revisable_review_target?(entry),
         true <- ProseQualityService.reviewed_source_matches?(source, entry),
         {body, _scenes} <- ProseQualityService.prose_input(source_field(entry, :payload)),
         true <- body == selection.body do
      {:ok, %{selection | entry: entry, body: body}}
    else
      {:error, _} = error -> error
      _ -> {:error, :quality_revision_target_not_current}
    end
  end

  def select_current_quality_findings(_input, _source, _pending, _session_id),
    do: {:error, :quality_revision_target_not_current}

  defp check_quality_selection(%{action_type: "revise_from_findings"} = input, source, action) do
    case select_quality_findings(input, source, action) do
      {:ok, _selection} -> :ok
      error -> error
    end
  end

  defp check_quality_selection(_input, _source, _action), do: :ok

  defp select_quality_findings(input, source, action) do
    offered = action_field(action, :quality_finding_refs)
    all = source |> source_field(:quality_review) |> source_field(:findings)

    with {:ok, entry} <- reviewed_pending(source, input.target_ref),
         true <- ProseQualityService.reviewed_source_matches?(source, entry),
         {:ok, selected} <- exact_findings(all, offered, input.payload),
         {body, _scenes} <- ProseQualityService.prose_input(source_field(entry, :payload)),
         {:ok, bound} <- bind_selected_evidence(selected, body) do
      {:ok, %{entry: entry, body: body, findings: bound}}
    else
      _ ->
        {:error,
         "quality revision requires the actual reviewed pending draft and exact offered findings"}
    end
  end

  defp reviewed_pending(source, target) when is_binary(target) and target != "" do
    pending = source |> source_field(:adoption_state) |> source_field(:pending) |> List.wrap()

    case Enum.filter(pending, &(source_field(&1, :artifact_id) == target)) do
      [entry] ->
        if ProseQualityService.revisable_review_target?(entry),
          do: {:ok, entry},
          else: :error

      _ ->
        :error
    end
  end

  defp reviewed_pending(_source, _target), do: :error

  defp exact_findings(all, offered, payload) when is_list(all) and is_map(payload) do
    ids = Enum.map(all, &source_field(&1, :quality_finding_id))

    refs =
      Map.get(payload, :quality_finding_refs, Map.get(payload, "quality_finding_refs", offered))

    with true <- valid_ids?(ids) and valid_ids?(offered) and valid_ids?(refs),
         true <- Enum.all?(offered, &(&1 in ids)),
         true <- Enum.all?(refs, &(&1 in offered)) do
      by_id = Map.new(Enum.zip(ids, all))
      {:ok, Enum.map(refs, &Map.fetch!(by_id, &1))}
    else
      _ -> :error
    end
  end

  defp exact_findings(_all, _offered, _payload), do: :error

  defp valid_ids?([_ | _] = refs) do
    Enum.all?(refs, &(is_binary(&1) and String.trim(&1) != "" and String.trim(&1) == &1)) and
      length(refs) == length(Enum.uniq(refs))
  end

  defp valid_ids?(_refs), do: false

  defp bind_selected_evidence(findings, body) do
    index = ProseEvidence.index(body)

    findings
    |> Enum.reduce_while({:ok, []}, fn finding, {:ok, acc} ->
      case ProseEvidence.bind_finding(RequestIR.json_value(finding), body, index, []) do
        {:ok, bound} -> {:cont, {:ok, [bound | acc]}}
        {:error, _} = error -> {:halt, error}
      end
    end)
    |> case do
      {:ok, bound} -> {:ok, Enum.reverse(bound)}
      error -> error
    end
  end

  defp check_candidate_purpose(%{action_type: "choose_candidate"} = input, source) do
    if NovelApplication.AvailableActionBuilder.creative_candidate?(source, input.candidate_ref),
      do: :ok,
      else: {:error, "candidate purpose is not a verified creative direction"}
  end

  defp check_candidate_purpose(_input, _source), do: :ok

  defp check_required(input) do
    if input.action_id && input.action_type && input.source_turn_ref do
      :ok
    else
      {:error, "missing required fields: action_id, action_type, or source_turn_ref"}
    end
  end

  defp check_not_stale(_input, nil), do: {:error, "source_turn_result not available"}

  defp check_not_stale(input, source) do
    source_turn_id = source_field(source, :turn_id)

    if input.source_turn_ref == source_turn_id do
      :ok
    else
      {:error,
       "stale action: source_turn_ref #{input.source_turn_ref} != current #{source_turn_id}"}
    end
  end

  defp available_action(_input, nil),
    do: {:error, "no available actions to validate against"}

  defp available_action(input, source) do
    actions = source_field(source, :available_actions) || []

    match =
      Enum.find(
        actions,
        &(action_field(&1, :action_type) == input.action_type &&
            action_field(&1, :action_id) == input.action_id)
      )

    if match do
      {:ok, match}
    else
      {:error,
       "invented action: #{input.action_type}:#{input.action_id} not in available actions"}
    end
  end

  defp check_not_disabled(action) do
    if action_field(action, :enabled) == false do
      {:error,
       "disabled action: #{action_field(action, :disabled_reason) || "action is not available"}"}
    else
      :ok
    end
  end

  defp check_not_expired(action, opts) do
    case normalize_expires_at(action_field(action, :expires_at)) do
      :missing ->
        :ok

      {:ok, expires_at} ->
        now = Keyword.get(opts, :now, DateTime.utc_now())

        if DateTime.compare(expires_at, now) == :gt do
          :ok
        else
          {:error, "expired action: action expired at #{DateTime.to_iso8601(expires_at)}"}
        end

      :invalid ->
        {:error, "expired action: invalid expires_at"}
    end
  end

  defp check_scoped_refs(input, action) do
    cond do
      ref_mismatch?(input.target_ref, action_field(action, :target_ref)) ->
        {:error, "action scope mismatch: target_ref does not match available action"}

      ref_mismatch?(input.behavior_ref, action_field(action, :behavior_ref)) ->
        {:error, "action scope mismatch: behavior_ref does not match available action"}

      ref_mismatch?(input.candidate_set_ref, action_field(action, :candidate_set_ref)) ->
        {:error, "action scope mismatch: candidate_set_ref does not match available action"}

      ref_mismatch?(input.candidate_ref, action_field(action, :candidate_ref)) ->
        {:error, "action scope mismatch: candidate_ref does not match available action"}

      ref_mismatch?(input.idempotency_key, action_field(action, :idempotency_key)) ->
        {:error, "action scope mismatch: idempotency_key does not match available action"}

      true ->
        :ok
    end
  end

  defp ref_mismatch?(actual, expected), do: normalize_ref(actual) != normalize_ref(expected)

  defp normalize_ref(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize_ref(value), do: value

  defp action_field(action, key) do
    string_key = Atom.to_string(key)

    cond do
      Map.has_key?(action, key) -> Map.get(action, key)
      Map.has_key?(action, string_key) -> Map.get(action, string_key)
      true -> nil
    end
  end

  defp source_field(source, key) when is_map(source), do: action_field(source, key)
  defp source_field(_source, _key), do: nil

  defp normalize_expires_at(nil), do: :missing

  defp normalize_expires_at(value) when is_binary(value) do
    case DateTime.from_iso8601(value) do
      {:ok, expires_at, _offset} -> {:ok, expires_at}
      _ -> :invalid
    end
  end

  defp normalize_expires_at(%DateTime{} = value), do: {:ok, value}
  defp normalize_expires_at(_value), do: :invalid
end
