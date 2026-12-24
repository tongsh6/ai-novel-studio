defmodule NovelCommon.AuthorVisible.Display do
  @moduledoc """
  后端作者可见展示名查询。模型原文不经本模块改写，
  仅投影实际工具、模型服务及错误状态的界面文案。
  """

  alias NovelCommon.AuthorVisible.DisplayNames

  @type kind :: :tool | :provider | :model | :error_code | String.t()

  @doc "作者可见显示名；未登记 code 返回 domain 兜底文案（不返回 code）。"
  @spec label(kind(), term()) :: String.t()
  def label(kind, code) do
    kind = normalize_kind(kind)
    code = normalize_code(code)

    case get_in(DisplayNames.domains(), [kind, code]) do
      text when is_binary(text) and text != "" -> text
      _other -> fallback(kind)
    end
  end

  @doc "domain 兜底文案（作者安全，不含内部 code）。"
  @spec fallback(kind()) :: String.t()
  def fallback(kind) do
    case Map.get(DisplayNames.fallbacks(), normalize_kind(kind)) do
      text when is_binary(text) and text != "" -> text
      _other -> "处理中"
    end
  end

  @doc "该 domain 是否登记了 code（供内部判断 / 测试使用，不用于作者可见决策）。"
  @spec known?(kind(), term()) :: boolean()
  def known?(kind, code) do
    case get_in(DisplayNames.domains(), [normalize_kind(kind), normalize_code(code)]) do
      text when is_binary(text) and text != "" -> true
      _other -> false
    end
  end

  defp normalize_kind(kind) when is_atom(kind), do: Atom.to_string(kind)
  defp normalize_kind(kind) when is_binary(kind), do: kind
  defp normalize_kind(_kind), do: "unknown"

  defp normalize_code(code) when is_binary(code), do: code
  defp normalize_code(code) when is_atom(code) and not is_nil(code), do: Atom.to_string(code)
  defp normalize_code(_code), do: ""
end
