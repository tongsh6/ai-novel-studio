defmodule NovelCommon.Contracts.CreativeSelfReport do
  @moduledoc """
  Native creative self-report schema, shape and non-authoritative quality signals.
  Actual material-use eligibility remains with the receiving RequestIR owner.
  """

  @doc "The optional self-report portion of the native creative output schema."
  def schema do
    %{
      type: "object",
      additionalProperties: false,
      properties: %{
        assumptions: %{type: "array", items: %{type: "string"}},
        intended_reader_effect: %{anyOf: [%{type: "string"}, %{type: "null"}]},
        risk_flags: %{type: "array", items: %{type: "string"}},
        used_context_refs: %{
          type: "array",
          items: %{type: "string"},
          description:
            "仅列本次实际使用的材料。成功工具观察使用 content.observation_ref，底座只用实际供应材料的已声明来源；作者消息来源、调用编号不授信。没有使用可省略。"
        }
      }
    }
  end

  @doc """
  Normalize optional prose-writing self-report fields.

  Quality opinions remain non-authoritative signals. Material-use declarations
  must retain every supplied reference; malformed declarations are rejected,
  then the receiving operation checks them against its actual Request IR.
  """
  @spec normalize_creative_self_report(term()) :: {:ok, map() | nil} | {:error, map()}
  def normalize_creative_self_report(nil), do: {:ok, nil}

  def normalize_creative_self_report(report) when is_map(report) do
    with :ok <- validate_creative_self_report_refs(report) do
      normalized = %{
        assumptions: string_list(map_get(report, :assumptions)),
        intended_reader_effect: optional_string(map_get(report, :intended_reader_effect)),
        used_context_refs:
          Map.get(report, :used_context_refs, Map.get(report, "used_context_refs", [])),
        risk_flags: string_list(map_get(report, :risk_flags))
      }

      if empty_self_report?(normalized),
        do: {:ok, nil},
        else: {:ok, Map.put(normalized, :quality_action, self_report_quality_action(normalized))}
    end
  end

  def normalize_creative_self_report(_report), do: {:ok, nil}

  @doc "Validate every supplied reference before either raw-schema reception or internal normalization."
  def validate_creative_self_report_refs(report) when is_map(report) do
    refs = Map.get(report, :used_context_refs, Map.get(report, "used_context_refs", []))

    if is_list(refs) and Enum.all?(refs, &(is_binary(&1) and String.trim(&1) != "")),
      do: :ok,
      else:
        {:error,
         %{
           code: "invalid_used_context_refs",
           message: "used_context_refs must be a list of non-empty reference strings"
         }}
  end

  def validate_creative_self_report_refs(_report), do: :ok

  @doc """
  Map self-reported risk flags to the first quality-gate-style action.

  This is only a signal for quality gates / trace. It does not authorize writes
  or mutate production facts.
  """
  @spec self_report_quality_action(map() | [String.t()] | nil) ::
          :proceed | :warn | :confirm | :block
  def self_report_quality_action(%{} = report),
    do: report |> Map.get(:risk_flags, []) |> self_report_quality_action()

  def self_report_quality_action(flags) when is_list(flags) do
    normalized = Enum.map(flags, &String.downcase(to_string(&1)))

    cond do
      Enum.any?(normalized, &contains_any?(&1, ["block", "阻断", "禁止", "严重冲突"])) ->
        :block

      Enum.any?(normalized, &contains_any?(&1, ["confirm", "确认", "高风险", "需作者"])) ->
        :confirm

      normalized != [] ->
        :warn

      true ->
        :proceed
    end
  end

  def self_report_quality_action(_flags), do: :proceed

  defp map_get(map, key), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))

  defp string_list(values) when is_list(values) do
    values
    |> Enum.map(&optional_string/1)
    |> Enum.reject(&is_nil/1)
  end

  defp string_list(_values), do: []

  defp optional_string(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp optional_string(_value), do: nil

  defp empty_self_report?(report) do
    report.assumptions == [] and
      is_nil(report.intended_reader_effect) and
      report.used_context_refs == [] and
      report.risk_flags == []
  end

  defp contains_any?(text, terms), do: Enum.any?(terms, &String.contains?(text, &1))
end
