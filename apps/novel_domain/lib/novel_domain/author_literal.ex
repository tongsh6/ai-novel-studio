defmodule NovelDomain.AuthorLiteral do
  @moduledoc """
  原文登记只选择真实作者字节。创作目标/结构元数据与逐字内容分开，
  不把模型提交的自由正文当作原文，也不自动裁剪作者消息。
  """

  @contracts %{
    "prose_fragment" =>
      {~w(body items chapter_title volume_title scene_title),
       ~w(mode target chapter_id base_hash items)},
    "character_seed" =>
      {~w(name role summary aliases), ~w(revision narrative_role profile_for name)},
    "world_setting" => {~w(title content tags), ~w(category replacement)},
    "work_profile" => {NovelDomain.WorkProfile.keys(), []}
  }

  def artifact_types, do: Map.keys(@contracts) |> Enum.sort()

  @doc "各类原文字段与操作元数据由同一业务契约提供。"
  def fields(type), do: Map.fetch!(@contracts, type)

  @doc "Only actual list-valued author content uses a selection list; profile tags are a single text field."
  def multiple_selectors?("prose_fragment", "items"), do: true
  def multiple_selectors?("character_seed", "aliases"), do: true
  def multiple_selectors?("world_setting", "tags"), do: true
  def multiple_selectors?(_, _), do: false

  @doc "The same current fields drive tool admission; routing metadata cannot supply author text."
  def materialize(type, metadata, fields, text)
      when is_map(metadata) and is_map(fields) and is_binary(text) do
    with {allowed, routing} <- @contracts[type],
         true <-
           map_size(fields) > 0 and Map.keys(fields) -- allowed == [] and
             Map.keys(metadata) -- routing == [],
         true <- String.valid?(text),
         {:ok, values, spans} <- select_fields(type, fields, text),
         {:ok, payload} <- compose(type, metadata, values),
         :ok <- required_fields(type, payload),
         :ok <- canonical_names(type, payload) do
      spans = if type == "prose_fragment", do: Enum.map(spans, &title_span/1), else: spans
      {:ok, payload, spans}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_author_selection}
    end
  end

  def materialize(_, _, _, _), do: {:error, :invalid_author_selection}

  defp select_fields(type, fields, text) do
    Enum.reduce_while(Enum.sort(fields), {:ok, %{}, []}, fn {key, selector},
                                                            {:ok, values, proof} ->
      case select_field(key, selector, text, multiple_selectors?(type, key)) do
        {:ok, value, spans} -> {:cont, {:ok, Map.put(values, key, value), proof ++ spans}}
        {:error, _} = error -> {:halt, error}
      end
    end)
  end

  defp select_field(key, selectors, text, true)
       when is_list(selectors) and selectors != [] do
    selectors
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, [], []}, fn {selector, index}, {:ok, values, spans} ->
      path = if key == "items", do: [key, index, "body"], else: [key, index]

      case NovelDomain.AuthorSelection.select(text, selector, path) do
        {:ok, value, proof} -> {:cont, {:ok, values ++ [value], spans ++ [proof]}}
        error -> {:halt, error}
      end
    end)
  end

  defp select_field(key, selector, text, false) do
    with {:ok, value, proof} <- NovelDomain.AuthorSelection.select(text, selector, [key]),
         do: {:ok, value, [proof]}
  end

  defp select_field(_, _, _, _), do: {:error, :invalid_author_selection}

  defp title_span(%{"path" => [key]} = span)
       when key in ~w(chapter_title volume_title scene_title),
       do: Map.put(span, "path", ["target", key])

  defp title_span(span), do: span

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

  defp compose(
         "prose_fragment",
         %{"mode" => "create", "target" => target} = metadata,
         %{"body" => body} = values
       )
       when is_map(target) do
    titles = Map.drop(values, ["body"])

    if not Map.has_key?(metadata, "items") and
         Map.keys(titles) -- ~w(chapter_title volume_title scene_title) == [] and
         Enum.all?(titles, fn {key, value} ->
           not Map.has_key?(target, key) or target[key] == value
         end) do
      {:ok, metadata |> Map.put("body", body) |> Map.put("target", Map.merge(target, titles))}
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

  defp compose(
         "character_seed",
         %{"name" => fixed, "profile_for" => "character:" <> _} = metadata,
         values
       ) do
    if Map.get(values, "name", fixed) == fixed,
      do: {:ok, Map.merge(metadata, values)},
      else: {:error, :invalid_author_selection}
  end

  defp compose("character_seed", %{"name" => _}, _), do: {:error, :invalid_author_selection}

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

    lists =
      for key <- ["aliases", "tags"],
          multiple_selectors?(type, key),
          do: Map.get(payload, key, [])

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
