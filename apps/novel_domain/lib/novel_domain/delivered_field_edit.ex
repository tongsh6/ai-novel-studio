defmodule NovelDomain.DeliveredFieldEdit do
  @moduledoc """
  An edit is an overlay of explicitly delivered business values, never a replacement
  of a proposal or its identity, version, operation or evidence.
  """

  def field(payload, path, label, opts \\ []) do
    access = accessors(path)

    %{
      "id" => Enum.join(path, "/"),
      "label" => label,
      "value" => get_in(payload, access),
      "nullable" => Keyword.get(opts, :nullable, false),
      "choices" => Keyword.get(opts, :choices, [])
    }
  end

  def apply(payload, fields, edits) when is_map(edits) and map_size(edits) > 0 do
    indexed = Map.new(fields, &{&1["id"], &1})

    Enum.reduce_while(edits, {:ok, payload}, fn {id, value}, {:ok, current} ->
      case Map.fetch(indexed, id) do
        {:ok, field} ->
          if valid?(field, value) do
            path =
              id
              |> String.split("/")
              |> Enum.map(fn key ->
                case Integer.parse(key) do
                  {index, ""} -> index
                  _ -> key
                end
              end)

            {:cont, {:ok, put_in(current, accessors(path), value)}}
          else
            {:halt, {:error, :invalid_design_edit}}
          end

        :error ->
          {:halt, {:error, :invalid_design_edit}}
      end
    end)
  end

  def apply(_, _, _), do: {:error, :invalid_design_edit}

  defp valid?(%{"nullable" => nullable}, nil), do: nullable

  defp valid?(%{"choices" => [_ | _] = choices}, value),
    do: Enum.any?(choices, &(&1["value"] == value))

  defp valid?(_, value), do: is_binary(value) and String.trim(value) != ""

  defp accessors(path) do
    Enum.map(path, fn
      index when is_integer(index) -> Access.at!(index)
      key -> Access.key!(key)
    end)
  end
end
