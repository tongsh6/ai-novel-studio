defmodule NovelApplication.ActionIdempotencyLedger do
  @moduledoc "Stable action identity and full semantic digest for persisted receipts."

  alias NovelDomain.AuthorActionInput

  @type scope :: %{
          optional(:work_id) => String.t() | nil,
          optional(:session_id) => String.t() | nil
        }
  @doc """
  完整作者动作语义摘要（version 2）：payload、target、behavior、candidate 等。

  `input_id` 是每次重传重新分配的投递身份，必须排除，否则同一次动作永远无法
  回放。key 已包含 work/session/source/action/type/client key，这里只补 key 之外
  会影响动作语义的字段。
  """
  @spec action_semantic_digest(AuthorActionInput.t()) :: String.t()
  def action_semantic_digest(%AuthorActionInput{} = input) do
    %{
      "payload" => normalize_digest_value(input.payload || %{}),
      "target_ref" => normalize_ref(input.target_ref),
      "behavior_ref" => normalize_ref(input.behavior_ref),
      "candidate_set_ref" => normalize_ref(input.candidate_set_ref),
      "candidate_ref" => normalize_ref(input.candidate_ref)
    }
    |> :erlang.term_to_binary([:deterministic])
    |> then(&:crypto.hash(:sha256, &1))
    |> Base.encode16(case: :lower)
  end

  @action_semantic_version 2

  @doc "Current persisted action semantic version."
  @spec action_semantic_version() :: 2
  def action_semantic_version, do: @action_semantic_version

  @doc "Only current-version receipts can authorize replay; missing versions are unsupported."
  @spec admission_version(map()) :: {:supported, pos_integer()} | {:unsupported, term()}
  def admission_version(result) when is_map(result) do
    cond do
      Map.has_key?(result, :admission_version) ->
        classify_admission_version(Map.get(result, :admission_version))

      Map.has_key?(result, "admission_version") ->
        classify_admission_version(Map.get(result, "admission_version"))

      true ->
        {:unsupported, nil}
    end
  end

  defp classify_admission_version(version)
       when version == @action_semantic_version,
       do: {:supported, version}

  defp classify_admission_version(version), do: {:unsupported, version}

  defp normalize_ref(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp normalize_ref(value), do: value

  defp normalize_digest_value(value) when is_map(value) do
    value
    |> Enum.map(fn {key, val} -> {to_string(key), normalize_digest_value(val)} end)
    |> Enum.sort_by(&elem(&1, 0))
  end

  defp normalize_digest_value(value) when is_list(value),
    do: Enum.map(value, &normalize_digest_value/1)

  defp normalize_digest_value(value), do: value

  @doc "Builds persistence-friendly key attributes for an idempotent action."
  @spec key_attrs(AuthorActionInput.t(), scope()) :: {:ok, map()} | :skip
  def key_attrs(%AuthorActionInput{idempotency_key: key}, _scope) when key in [nil, ""],
    do: :skip

  def key_attrs(%AuthorActionInput{} = input, scope) do
    {:ok,
     %{
       work_id: scope[:work_id],
       session_id: scope[:session_id],
       source_turn_ref: input.source_turn_ref,
       action_id: input.action_id,
       action_type: input.action_type,
       idempotency_key: input.idempotency_key
     }}
  end
end
