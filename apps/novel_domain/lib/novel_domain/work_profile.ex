defmodule NovelDomain.WorkProfile do
  @moduledoc "作品概况和全书规划共用的可提议字段、可写内容与版本范围。"

  @text ~w(title genre core_selling_point premise theme main_goal target_reader tone_preference)a
  @literary [:tags, :style_summary, :synopsis]
  @author_only [:pen_name, :writing_status]
  @counts [:target_length, :planned_volumes]
  @planning [:serial_form | @counts]
  @fields @text ++ @literary ++ @planning
  @keys Map.new(@fields, &{Atom.to_string(&1), &1})
  # 经过桌面 JSON 往返的数量必须仍是同一个整数。
  @max_exact_integer 9_007_199_254_740_991

  @direct Map.new(@author_only ++ [:cover], &{Atom.to_string(&1), &1}) |> Map.merge(@keys)

  def author_fields, do: @author_only
  def editable_fields, do: Map.values(@direct)

  @spec fields() :: [atom()]
  def fields, do: @fields

  @spec keys() :: [String.t()]
  def keys, do: Map.keys(@keys)

  @spec quantity?(atom()) :: boolean()
  def quantity?(key), do: key in @counts

  @spec configured?(map()) :: boolean()
  def configured?(%{has_main_outline: true}), do: true

  def configured?(profile) do
    Enum.any?([:main_outline_text | @fields -- [:title]], fn key ->
      case profile[key] do
        text when is_binary(text) -> String.trim(text) != ""
        n -> is_integer(n) and n > 0
      end
    end)
  end

  @doc "空规划和未填的补充资料不使旧稿失效。封面、署名与管理状态不参与文学材料版本。"
  @spec version_values(map()) :: map()
  def version_values(profile) do
    profile
    |> Map.take([:id | @fields])
    |> Map.reject(fn {key, value} -> key in (@planning ++ @literary) and is_nil(value) end)
  end

  @doc "一次裁决只包含明确提出的字段。作者数字选段在原候选中仍保留原文。"
  @spec changes(map(), :model | :author) :: {:ok, map()} | {:error, :invalid_work_profile}
  def changes(fields, source) when is_map(fields) and map_size(fields) > 0 do
    Enum.reduce_while(fields, {:ok, %{}}, fn {name, value}, {:ok, acc} ->
      key = @keys[name]

      case field_value(key, value, source) do
        nil -> {:halt, {:error, :invalid_work_profile}}
        valid -> {:cont, {:ok, Map.put(acc, key, valid)}}
      end
    end)
  end

  def changes(_, _), do: {:error, :invalid_work_profile}

  @doc "直接保存允许作者清空可选字段。创作提案仍只提交具体值。"
  def edit(fields) when is_map(fields) and map_size(fields) > 0 do
    Enum.reduce_while(fields, {:ok, %{}}, fn {name, value}, {:ok, attrs} ->
      key = @direct[name]

      case edited_value(key, value) do
        {:ok, normalized} -> {:cont, {:ok, Map.put(attrs, key, normalized)}}
        :invalid -> {:halt, {:error, :invalid_work_profile}}
      end
    end)
  end

  def edit(_), do: {:error, :invalid_work_profile}

  defp edited_value(nil, _), do: :invalid
  defp edited_value(:title, nil), do: :invalid
  defp edited_value(_, nil), do: {:ok, nil}
  defp edited_value(:cover, value), do: NovelDomain.WorkCover.decode(value)

  defp edited_value(key, value) do
    case field_value(key, value, :direct) do
      nil -> :invalid
      normalized -> {:ok, normalized}
    end
  end

  defp field_value(nil, _, _), do: nil

  defp field_value(key, text, :author) when key in @counts and is_binary(text) do
    with {n, ""} <- Integer.parse(text), true <- Integer.to_string(n) == text do
      field_value(key, n, :model)
    else
      _ -> nil
    end
  end

  defp field_value(key, n, _) when key in @counts do
    if is_integer(n) and n > 0 and n <= @max_exact_integer, do: n
  end

  defp field_value(_key, text, _) when is_binary(text) do
    if String.trim(text) != "", do: text
  end

  defp field_value(_, _, _), do: nil
end
