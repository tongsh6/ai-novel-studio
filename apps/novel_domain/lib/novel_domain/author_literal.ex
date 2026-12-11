defmodule NovelDomain.AuthorLiteral do
  @moduledoc """
  原文登记只选择真实作者字节。创作目标/结构元数据与逐字内容分开，
  不把模型提交的自由正文当作原文，也不自动裁剪作者消息。
  """

  @contracts %{
    "prose_fragment" =>
      {~w(body items),
       ~w(mode chapter_id chapter_ref scene_ref reservation_ref structure base_hash items)},
    "character_seed" => {~w(name role summary aliases), ~w(revision narrative_role)},
    "world_setting" => {~w(title content tags), ~w(category replacement)},
    "work_profile" =>
      {~w(title genre core_selling_point premise theme main_goal target_reader tone_preference),
       []}
  }

  def artifact_types, do: Map.keys(@contracts) |> Enum.sort()

  @doc "The same current fields drive tool admission; routing metadata cannot supply author text."
  def materialize(type, metadata, fields, text)
      when is_map(metadata) and is_map(fields) and is_binary(text) do
    with {allowed, routing} <- @contracts[type],
         true <-
           map_size(fields) > 0 and Map.keys(fields) -- allowed == [] and
             Map.keys(metadata) -- routing == [],
         true <- String.valid?(text),
         {:ok, values, spans} <- select_fields(fields, text),
         {:ok, payload} <- compose(type, metadata, values),
         :ok <- required_fields(type, payload),
         :ok <- canonical_names(type, payload) do
      {:ok, payload, spans}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_author_selection}
    end
  end

  def materialize(_, _, _, _), do: {:error, :invalid_author_selection}

  defp select_fields(fields, text) do
    Enum.reduce_while(Enum.sort(fields), {:ok, %{}, []}, fn {key, selector},
                                                            {:ok, values, proof} ->
      case select_field(key, selector, text) do
        {:ok, value, spans} -> {:cont, {:ok, Map.put(values, key, value), proof ++ spans}}
        {:error, _} = error -> {:halt, error}
      end
    end)
  end

  defp select_field(key, selectors, text)
       when key in ["aliases", "tags", "items"] and is_list(selectors) and selectors != [] do
    selectors
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, [], []}, fn {selector, index}, {:ok, values, spans} ->
      path = if key == "items", do: [key, index, "body"], else: [key, index]

      case select(text, selector, path) do
        {:ok, value, proof} -> {:cont, {:ok, values ++ [value], spans ++ [proof]}}
        error -> {:halt, error}
      end
    end)
  end

  defp select_field(key, selector, text) when key not in ["aliases", "tags", "items"] do
    with {:ok, value, proof} <- select(text, selector, [key]),
         do: {:ok, value, [proof]}
  end

  defp select_field(_, _, _), do: {:error, :invalid_author_selection}

  defp select(text, selector, path) do
    with {:ok, {start, length}} <- span(text, selector),
         value <- binary_part(text, start, length),
         true <- String.valid?(value) and String.trim(value) != "" do
      {:ok, value, %{"path" => path, "start_byte" => start, "end_byte" => start + length}}
    else
      _ -> {:error, :invalid_author_selection}
    end
  end

  defp span(text, %{"whole" => true} = selector) when map_size(selector) == 1,
    do: {:ok, {0, byte_size(text)}}

  defp span(text, %{"lines" => [first, last]} = selector)
       when map_size(selector) == 1 and is_integer(first) and is_integer(last) and first > 0 and
              last >= first do
    # Keep line terminators, including CRLF, blank lines and a final line
    # without a terminator. Regex offsets are byte coordinates.
    lines =
      Regex.scan(~r/[^\r\n]*(?:\r\n|\r|\n|$)/, text, return: :index)
      |> Enum.map(&hd/1)
      |> Enum.reject(fn {_, length} -> length == 0 end)

    with {start, _} <- Enum.at(lines, first - 1),
         {finish, length} <- Enum.at(lines, last - 1) do
      {:ok, {start, finish + length - start}}
    else
      _ -> {:error, :invalid_author_selection}
    end
  end

  defp span(text, %{"quote" => quote} = selector)
       when map_size(selector) == 1 and is_binary(quote) and quote != "" do
    case :binary.match(text, quote) do
      {start, length} ->
        tail = start + 1

        if :binary.match(text, quote, scope: {tail, byte_size(text) - tail}) == :nomatch,
          do: {:ok, {start, length}},
          else: {:error, :ambiguous_author_selection}

      :nomatch ->
        {:error, :invalid_author_selection}
    end
  end

  defp span(text, %{"byte_range" => [start, finish]} = selector)
       when map_size(selector) == 1 and is_integer(start) and is_integer(finish) and
              start >= 0 and finish > start and finish <= byte_size(text),
       do: {:ok, {start, finish - start}}

  defp span(_, _), do: {:error, :invalid_author_selection}

  defp compose(
         "prose_fragment",
         %{"mode" => "replace_segments", "items" => items} = metadata,
         %{"items" => bodies} = values
       )
       when map_size(values) == 1 and is_list(items) and length(items) == length(bodies) do
    if Enum.all?(items, fn item ->
         is_map(item) and Enum.sort(Map.keys(item)) == ["operation", "target_segment_refs"] and
           item["operation"] in NovelDomain.ProseDocument.operations() and
           is_list(item["target_segment_refs"]) and item["target_segment_refs"] != [] and
           Enum.all?(item["target_segment_refs"], &is_binary/1)
       end) do
      {:ok, Map.put(metadata, "items", Enum.zip_with(items, bodies, &Map.put(&1, "body", &2)))}
    else
      {:error, :invalid_author_selection}
    end
  end

  defp compose("prose_fragment", %{"mode" => mode} = metadata, %{"body" => body} = values)
       when mode in ["create", "append", "replace_scope"] and map_size(values) == 1 do
    if Map.has_key?(metadata, "items"),
      do: {:error, :invalid_author_selection},
      else: {:ok, Map.put(metadata, "body", body)}
  end

  defp compose("prose_fragment", _, _), do: {:error, :invalid_author_selection}
  defp compose(_, metadata, values), do: {:ok, Map.merge(metadata, values)}

  defp required_fields("character_seed", %{"name" => _}), do: :ok

  defp required_fields("character_seed", %{
         "revision" => %{"observation_ref" => _, "source_ref" => _}
       }),
       do: :ok

  defp required_fields("world_setting", %{"content" => _}), do: :ok

  defp required_fields(type, _) when type in ["character_seed", "world_setting"],
    do: {:error, :invalid_author_selection}

  defp required_fields(_, _), do: :ok

  # Identity fields and set-valued tags have canonical normalization elsewhere.
  # A literal selection must already have that shape, not silently lose bytes.
  defp canonical_names(type, payload) do
    names =
      case type do
        "character_seed" -> List.wrap(payload["name"]) ++ Map.get(payload, "aliases", [])
        "world_setting" -> Map.get(payload, "tags", [])
        "work_profile" -> List.wrap(payload["title"])
        _ -> []
      end

    lists = for key <- ["aliases", "tags"], do: Map.get(payload, key, [])

    if Enum.all?(names, &(String.trim(&1) == &1)) and
         Enum.all?(lists, &(Enum.uniq(&1) == &1)),
       do: :ok,
       else: {:error, :invalid_author_selection}
  end

  def hash(text), do: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower)

  @doc "Check a saved literal candidate against the same committed original before author decision."
  def verify(payload, text, %{"version" => 1, "message_hash" => expected, "spans" => spans})
      when is_binary(text) and is_list(spans) and spans != [] do
    if hash(text) == expected and Enum.all?(spans, &span_matches?(&1, payload, text)),
      do: :ok,
      else: {:error, :author_source_changed}
  end

  def verify(_, _, _), do: {:error, :author_source_required}

  defp span_matches?(
         %{"path" => path, "start_byte" => start, "end_byte" => finish},
         payload,
         text
       )
       when is_list(path) and path != [] and is_integer(start) and is_integer(finish) and
              start >= 0 and finish > start and finish <= byte_size(text) do
    value =
      Enum.reduce_while(path, payload, fn
        key, current when is_binary(key) and is_map(current) ->
          {:cont, Map.get(current, key)}

        index, current when is_integer(index) and index >= 0 and is_list(current) ->
          {:cont, Enum.at(current, index)}

        _, _ ->
          {:halt, nil}
      end)

    value == binary_part(text, start, finish - start)
  end

  defp span_matches?(_, _, _), do: false
end
