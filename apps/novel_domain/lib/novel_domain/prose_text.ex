defmodule NovelDomain.ProseText do
  @moduledoc """
  正文存在性与正式章正文拼合的唯一纯领域规则。
  仅有标点的正文也可能存在，不能以有效字数替代此判断。
  保留非空原文字节及统一的场间分隔符。
  """

  alias NovelDomain.ProseDocument

  @whitespace "\t\n\v\f\r \u0085\u00A0\u1680\u2000\u2001\u2002\u2003\u2004\u2005\u2006\u2007\u2008\u2009\u200A\u2028\u2029\u202F\u205F\u3000"
  @separator "\n\n"

  @doc "有界 SQL 元数据查询使用的空白字符，与 String.trim/1 同义。"
  def whitespace_chars, do: @whitespace

  def separator, do: @separator

  def present?(%ProseDocument{} = document),
    do: Enum.any?(ProseDocument.blocks(document), &present?(&1.text))

  def present?(text) when is_binary(text), do: String.trim(text) != ""
  def present?(_), do: false

  def sections(scenes), do: Enum.filter(scenes, &present?(&1.content))

  def join(scenes) do
    scenes
    |> sections()
    |> Enum.map_join(@separator, & &1.content)
  end
end
