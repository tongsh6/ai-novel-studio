defmodule NovelApplication.MaterialPage do
  @moduledoc "Bound actual structured material without cutting serialized JSON. Archive and history own the entry identities and qualification."

  @page_bytes 18_000
  @value_bytes 12_000

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation

  @doc "实际读口返回的下一页只在同一次可用观察中查找，不读取隐藏历史。"
  def cursor_observations(%RequestIR{supply: %{}} = request, tool) do
    for obs <- Observation.usable_observations(request),
        obs.content["tool"] == tool,
        is_binary(obs.content["next_cursor"]),
        is_integer(obs.next_offset),
        is_binary(Observation.source_version(obs)),
        do: obs
  end

  def cursor_observations(_, _), do: []

  @doc "通用只读材料续页；工具仍负责核业务目标、当前来源版本和实际读取资格。"
  def cursor_ref(%RequestIR{run: run}, tool, selector, version, offset) do
    "page:" <> version({tool, run[:work_id], run[:session_id], selector, version, offset})
  end

  @doc "续页同时约束原件版本与实际查询顺序，其他读口不新增版本概念。"
  def continuation_version(%{call_id: call_id, versions: versions} = obs) do
    source = Map.get(versions, "observation:" <> call_id)

    case get_in(obs, [:coverage, "order_version"]) do
      order when is_binary(order) and is_binary(source) -> version({source, order})
      _ -> source
    end
  end

  def continuation_version(_), do: nil

  def attach_cursor(
        %{next_offset: offset, content: content} = obs,
        %RequestIR{supply: %{}} = request,
        selector
      )
      when is_integer(offset) do
    case continuation_version(obs) do
      version when is_binary(version) ->
        cursor = cursor_ref(request, content["tool"], selector, version, offset)
        %{obs | content: Map.merge(content, %{"selector" => selector, "next_cursor" => cursor})}

      _ ->
        obs
    end
  end

  def attach_cursor(obs, _, _), do: obs

  def continuations(request, tool) do
    for obs <- cursor_observations(request, tool),
        %{"selector" => selector, "next_cursor" => cursor} <- [obs.content],
        revision = continuation_version(obs),
        cursor == cursor_ref(request, tool, selector, revision, obs.next_offset),
        into: %{},
        do: {cursor, {selector, obs.next_offset, revision}}
  end

  def cursor_spec(spec, request) do
    case continuations(request, spec.name) do
      pages when map_size(pages) == 0 ->
        spec

      pages ->
        first = spec.input_schema

        param = %{
          "type" => "string",
          "enum" => Map.keys(pages),
          "description" => "仅传原工具实际返回的 next_cursor；换目标或条件重新查询。"
        }

        next = %{
          "type" => "object",
          "properties" => %{"cursor" => param},
          "required" => ["cursor"],
          "additionalProperties" => false
        }

        %{
          spec
          | input_schema: %{
              "type" => "object",
              "properties" => Map.put(first["properties"], "cursor", param),
              "oneOf" => [first, next]
            }
        }
    end
  end

  @doc "Whether one complete structured material value fits the existing supply byte budget."
  def fits?(value), do: byte_size(Jason.encode!(value)) <= @page_bytes

  @doc "Count precisely the same whole facts and field fragments used for pagination."
  def unit_count(entries),
    do: Enum.reduce(entries, 0, fn entry, count -> count + length(units(entry)) end)

  def page(entries, offset) when is_integer(offset) and offset >= 0 do
    units = Enum.flat_map(entries, &units/1)
    total = length(units)

    if offset > 0 and offset >= total do
      {:error, :offset_out_of_range}
    else
      {selected, _bytes} =
        units
        |> Enum.drop(offset)
        |> Enum.reduce_while({[], 2}, fn entry, {acc, bytes} ->
          cost = byte_size(Jason.encode!(entry)) + if(acc == [], do: 0, else: 1)

          if bytes + cost <= @page_bytes,
            do: {:cont, {[entry | acc], bytes + cost}},
            else: {:halt, {acc, bytes}}
        end)

      selected = Enum.reverse(selected)
      stop = offset + length(selected)

      if selected == [] and stop < total do
        {:error, :material_entry_too_large}
      else
        {:ok,
         %{
           entries: selected,
           offset: offset,
           returned: length(selected),
           total: total,
           next_offset: if(stop < total, do: stop),
           status: if(offset == 0 and stop == total, do: "ok", else: "partial")
         }}
      end
    end
  end

  def version(entries),
    do:
      :crypto.hash(:sha256, :erlang.term_to_binary(entries, [:deterministic]))
      |> Base.encode16(case: :lower)

  defp units(entry) do
    if byte_size(Jason.encode!([entry])) <= @page_bytes do
      [entry]
    else
      fields =
        entry["data"]
        |> Enum.sort()
        |> Enum.flat_map(fn {key, value} -> field_parts([key], value) end)

      identity = Map.delete(entry, "data")
      count = length(fields)

      fields
      |> Enum.with_index()
      |> Enum.map(fn {part, index} ->
        identity |> Map.merge(part) |> Map.merge(%{"part_index" => index, "part_count" => count})
      end)
    end
  end

  defp field_parts(path, values) when is_map(values) and map_size(values) > 0 do
    values
    |> Enum.sort()
    |> Enum.flat_map(fn {key, value} -> field_parts(path ++ [key], value) end)
  end

  defp field_parts(path, values) when is_list(values) and values != [] do
    values
    |> Enum.with_index()
    |> Enum.flat_map(fn {value, index} -> field_parts(path ++ [index], value) end)
  end

  defp field_parts(path, value) when is_binary(value) do
    if byte_size(Jason.encode!(value)) <= @value_bytes do
      [%{"path" => path, "value" => value}]
    else
      # 1000 code points also fit when each is JSON escaped. Keep actual UTF-8 byte offsets.
      {parts, _} =
        value
        |> String.codepoints()
        |> Enum.chunk_every(1000)
        |> Enum.map_reduce(0, fn points, offset ->
          text = IO.iodata_to_binary(points)

          {%{
             "path" => path,
             "value" => text,
             "text_offset" => offset,
             "text_total" => byte_size(value)
           }, offset + byte_size(text)}
        end)

      parts
    end
  end

  defp field_parts(path, value), do: [%{"path" => path, "value" => value}]
end
