defmodule NovelDomain.WorkDecisionSubject do
  @moduledoc "作者确定的人物先有编号，正式小传可稍后使用同一编号。"
  alias NovelFoundation.ID
  @character "character"
  @prefix @character <> ":"
  def character_kind, do: @character

  # 原话位置只在首次引入人物时使用。跨句共享同一处，同名的两个人必须各有出处。
  def from_input(text, source, %{"new_person" => name} = choice) when is_binary(name) do
    name = String.trim(name)

    with true <- name != "" and Map.keys(choice) -- ~w(new_person occurrence) == [],
         {:ok, offset} <- locate(:binary.matches(text, name), choice["occurrence"], source) do
      id = ID.derived_uuid({:character, source["input_id"], offset})
      {:ok, %{"kind" => @character, "name" => name, "ref" => @prefix <> id}}
    else
      false -> {:error, :invalid_subject}
      error -> error
    end
  end

  def from_input(_, _, _), do: {:error, :invalid_subject}

  defp locate([{start, _}], nil, _), do: {:ok, start}

  defp locate([_, _ | _] = matches, nil, source) do
    enclosed =
      for {start, len} <- matches,
          start >= source["start_byte"] and start + len <= source["end_byte"],
          do: start

    case enclosed do
      [start] -> {:ok, start}
      _ -> {:error, :ambiguous_person_name}
    end
  end

  defp locate(matches, n, _) when is_integer(n) and n > 0 do
    case Enum.at(matches, n - 1) do
      {start, _} -> {:ok, start}
      nil -> {:error, :missing_person_name}
    end
  end

  defp locate(_, _, _), do: {:error, :missing_person_name}

  def linked(ref), do: %{"ref" => ref}
  def inherit(%{"ref" => @prefix <> _} = subject), do: {:ok, subject}
  def inherit(_), do: {:error, :missing_person_name}

  def character_id(@prefix <> id), do: id
  def character_ref(id), do: @prefix <> id

  @doc "只有真实读到的人物目录或带所指的决定可以用来补充设定，目录本身不提供小传材料。"
  def identity(%{"ref" => ref, "data" => %{"name" => name, "profile_state" => "unwritten"}}, ref),
    do: %{"kind" => @character, "ref" => ref, "name" => name}

  def identity(%{"ref" => ref, "data" => %{"profile_state" => "written", "name" => _}}, ref),
    do: linked(ref)

  def identity(%{"data" => %{"subject" => %{"ref" => ref} = subject}}, ref), do: subject
  def identity(_, _), do: nil
end
