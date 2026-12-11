defmodule NovelDomain.StoryTimeline do
  @moduledoc """
  A local, immutable interpretation of relative story-time constraints.

  A comparison is conditional on these constraints, not a new canonical fact.
  Strict ordering is distinct from elapsed days. No implicit calendar or
  chapter ordering. Only this object owns the constraint closure.
  """

  @opaque t :: %__MODULE__{}
  @enforce_keys [:events, :bounds, :conflicts]
  defstruct [:events, :bounds, :conflicts]

  @doc "Construct a finite set of event identities and their relative constraints."
  def new(events, relations, days_per_week \\ nil)

  def new(events, relations, days_per_week)
      when is_list(events) and is_list(relations) do
    with true <-
           events != [] and Enum.all?(events, &valid_event?/1) and Enum.uniq(events) == events,
         true <- is_nil(days_per_week) or (is_integer(days_per_week) and days_per_week > 0),
         {:ok, initial} <- initial_bounds(events, relations, days_per_week) do
      {bounds, conflicts} =
        Enum.reduce(components(events, initial), {initial, []}, fn group, {bounds, conflicts} ->
          closed = close(group, bounds)

          case conflict_witness(group, closed) do
            nil -> {closed, conflicts}
            refs -> {closed, [%{event_ids: group, constraint_refs: refs} | conflicts]}
          end
        end)

      {:ok,
       %__MODULE__{events: MapSet.new(events), bounds: bounds, conflicts: Enum.reverse(conflicts)}}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_story_timeline}
    end
  end

  def new(_, _, _), do: {:error, :invalid_story_timeline}

  @doc "Compare to-from in elapsed days; never manufacture an unknown bound."
  def compare(%__MODULE__{} = timeline, from, to) do
    if MapSet.member?(timeline.events, from) and MapSet.member?(timeline.events, to) do
      affected = Enum.filter(timeline.conflicts, &(from in &1.event_ids or to in &1.event_ids))

      result =
        if affected != [] do
          %{
            status: "conflicting_assumptions",
            constraint_refs:
              affected |> Enum.flat_map(& &1.constraint_refs) |> Enum.uniq() |> Enum.sort()
          }
        else
          upper = Map.get(timeline.bounds, {from, to})
          lower = Map.get(timeline.bounds, {to, from}) |> negate_bound()

          %{
            status: interval_status(lower, upper),
            relation: order(lower, upper),
            minimum: bound_data(lower),
            maximum: bound_data(upper),
            unit: "day"
          }
        end

      {:ok, Map.put(result, :conflicts, timeline.conflicts)}
    else
      {:error, :unknown_story_event}
    end
  end

  defp interval_status(nil, nil), do: "unknown"
  defp interval_status(nil, _), do: "partial"
  defp interval_status(_, nil), do: "partial"
  defp interval_status({value, false, _}, {value, false, _}), do: "exact"
  defp interval_status(_, _), do: "bounded"

  defp valid_event?(id), do: is_binary(id) and String.trim(id) != ""

  defp initial_bounds(events, relations, week) do
    ids = MapSet.new(events)
    initial = Map.new(events, &{{&1, &1}, {0, false, MapSet.new()}})

    relations
    |> Enum.with_index(1)
    |> Enum.reduce_while({:ok, initial}, fn {relation, number}, {:ok, bounds} ->
      with %{"from" => from, "to" => to} <- relation,
           true <- MapSet.member?(ids, from) and MapSet.member?(ids, to),
           {:ok, edges} <- edges(relation, week) do
        refs = MapSet.new(["r#{number}"])

        updated =
          Enum.reduce(edges, bounds, fn {left, right, value, strict}, acc ->
            tighten(acc, {left, right}, {value, strict, refs})
          end)

        {:cont, {:ok, updated}}
      else
        {:error, _} = error -> {:halt, error}
        _ -> {:halt, {:error, :invalid_time_relation}}
      end
    end)
  end

  defp edges(%{"from" => from, "to" => to, "kind" => "before"} = r, _)
       when map_size(r) == 3,
       do: {:ok, [{to, from, 0, true}]}

  defp edges(%{"from" => from, "to" => to, "kind" => "same_time"} = r, _)
       when map_size(r) == 3,
       do: {:ok, [{from, to, 0, false}, {to, from, 0, false}]}

  defp edges(
         %{"from" => from, "to" => to, "kind" => "elapsed", "minimum" => min, "unit" => unit} = r,
         week
       )
       when is_integer(min) and min >= 0 do
    max = r["maximum"]

    with true <- Map.keys(r) -- ~w(from to kind minimum maximum unit) == [],
         true <- is_nil(max) or (is_integer(max) and max >= min),
         {:ok, scale} <- unit_scale(unit, week) do
      lower = [{to, from, -min * scale, false}]
      upper = if is_nil(max), do: [], else: [{from, to, max * scale, false}]
      {:ok, lower ++ upper}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_time_relation}
    end
  end

  defp edges(_, _), do: {:error, :invalid_time_relation}

  defp unit_scale("day", _), do: {:ok, 1}
  defp unit_scale("week", nil), do: {:error, :week_length_required}
  defp unit_scale("week", week), do: {:ok, week}
  defp unit_scale(_, _), do: {:error, :invalid_time_relation}

  # A constraint relates its two endpoints even when its bound is one-way.
  # Only disconnected components can have independent consistency.
  defp components(events, bounds) do
    adjacency =
      Enum.reduce(Map.keys(bounds), Map.new(events, &{&1, []}), fn
        {id, id}, acc ->
          acc

        {from, to}, acc ->
          acc
          |> Map.update!(from, &[to | &1])
          |> Map.update!(to, &[from | &1])
      end)

    {groups, _seen} =
      Enum.reduce(events, {[], MapSet.new()}, fn id, {groups, seen} ->
        if MapSet.member?(seen, id) do
          {groups, seen}
        else
          {group, seen} = collect_component([id], adjacency, seen, [])
          {[Enum.sort(group) | groups], seen}
        end
      end)

    Enum.reverse(groups)
  end

  defp collect_component([], _adjacency, seen, group), do: {group, seen}

  defp collect_component([id | rest], adjacency, seen, group) do
    if MapSet.member?(seen, id) do
      collect_component(rest, adjacency, seen, group)
    else
      collect_component(Map.fetch!(adjacency, id) ++ rest, adjacency, MapSet.put(seen, id), [
        id | group
      ])
    end
  end

  defp conflict_witness(events, bounds) do
    Enum.find_value(events, fn id ->
      case Map.fetch!(bounds, {id, id}) do
        {n, strict, refs} when n < 0 or (n == 0 and strict) -> sorted_refs(refs)
        _ -> nil
      end
    end)
  end

  # x[to] - x[from] <= n (or < n). Strictness is independent of the
  # unit, so before does not silently mean an elapsed day.
  defp close(events, initial) do
    Enum.reduce(events, initial, fn via, matrix ->
      Enum.reduce(events, matrix, fn from, rows ->
        Enum.reduce(events, rows, fn to, bounds ->
          case {Map.get(bounds, {from, via}), Map.get(bounds, {via, to})} do
            {{a, strict_a, ra}, {b, strict_b, rb}} ->
              tighten(bounds, {from, to}, {a + b, strict_a or strict_b, MapSet.union(ra, rb)})

            _ ->
              bounds
          end
        end)
      end)
    end)
  end

  defp tighten(bounds, key, {value, strict, _} = candidate) do
    case Map.get(bounds, key) do
      nil -> Map.put(bounds, key, candidate)
      {old, _, _} when value < old -> Map.put(bounds, key, candidate)
      {^value, false, _} when strict -> Map.put(bounds, key, candidate)
      _ -> bounds
    end
  end

  defp negate_bound(nil), do: nil
  defp negate_bound({value, strict, refs}), do: {-value, strict, refs}

  defp order({n, strict, _}, _) when n > 0 or (n == 0 and strict), do: "before"
  defp order(_, {n, strict, _}) when n < 0 or (n == 0 and strict), do: "after"
  defp order({0, false, _}, {0, false, _}), do: "same_time"
  defp order(_, _), do: "undetermined"

  defp bound_data(nil), do: nil

  defp bound_data({value, strict, refs}),
    do: %{days: value, inclusive: not strict, constraint_refs: sorted_refs(refs)}

  defp sorted_refs(refs), do: Enum.sort(refs)
end
