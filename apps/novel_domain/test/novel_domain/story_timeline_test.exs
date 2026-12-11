defmodule NovelDomain.StoryTimelineTest do
  use ExUnit.Case, async: true

  alias NovelDomain.StoryTimeline

  defp before(a, b), do: %{"from" => a, "to" => b, "kind" => "before"}
  defp same(a, b), do: %{"from" => a, "to" => b, "kind" => "same_time"}

  defp elapsed(a, b, min, max, unit \\ "day"),
    do: %{
      "from" => a,
      "to" => b,
      "kind" => "elapsed",
      "minimum" => min,
      "maximum" => max,
      "unit" => unit
    }

  test "explicit relative durations compose without imposing a calendar or order on disconnected events" do
    relations = [elapsed("a", "b", 3, 3), elapsed("b", "c", 2, 2, "week")]
    assert {:error, :week_length_required} = StoryTimeline.new(~w(a b c d), relations)
    assert {:ok, timeline} = StoryTimeline.new(~w(a b c d), relations, 7)

    assert {:ok,
            %{
              relation: "before",
              minimum: %{days: 17, inclusive: true, constraint_refs: ["r1", "r2"]},
              maximum: %{days: 17, inclusive: true}
            }} = StoryTimeline.compare(timeline, "a", "c")

    assert {:ok, %{relation: "after", minimum: %{days: -17}, maximum: %{days: -17}}} =
             StoryTimeline.compare(timeline, "c", "a")

    assert {:ok, %{status: "unknown", minimum: nil, maximum: nil, relation: "undetermined"}} =
             StoryTimeline.compare(timeline, "a", "d")
  end

  test "strict before composes as strict zero lower bound, not a fictitious day" do
    {:ok, timeline} =
      StoryTimeline.new(~w(sale open send), [before("sale", "open"), before("open", "send")])

    assert {:ok,
            %{
              relation: "before",
              minimum: %{days: 0, inclusive: false, constraint_refs: ["r1", "r2"]},
              maximum: nil
            }} = StoryTimeline.compare(timeline, "sale", "send")
  end

  test "bounded durations and stronger independent constraints compose" do
    {:ok, timeline} =
      StoryTimeline.new(~w(a b c), [
        elapsed("a", "b", 2, 4),
        elapsed("b", "c", 3, 7),
        elapsed("a", "c", 0, 8)
      ])

    assert {:ok,
            %{
              minimum: %{days: 5, constraint_refs: ["r1", "r2"]},
              maximum: %{days: 8, constraint_refs: ["r3"]}
            }} =
             StoryTimeline.compare(timeline, "a", "c")
  end

  test "same_time is not same day and impossible assumptions have no derived duration" do
    {:ok, simultaneous} = StoryTimeline.new(~w(a b), [same("a", "b")])

    assert {:ok, %{relation: "same_time", minimum: %{days: 0}, maximum: %{days: 0}}} =
             StoryTimeline.compare(simultaneous, "a", "b")

    {:ok, contradiction} = StoryTimeline.new(~w(a b), [before("a", "b"), same("a", "b")])

    assert {:ok, %{status: "conflicting_assumptions", constraint_refs: ["r1", "r2"]} = result} =
             StoryTimeline.compare(contradiction, "a", "b")

    refute Map.has_key?(result, :minimum)
  end

  test "a cycle and inconsistent exact durations are exposed, not resolved by choosing a claim" do
    {:ok, cycle} =
      StoryTimeline.new(~w(a b c), [before("a", "b"), before("b", "c"), before("c", "a")])

    assert {:ok, %{status: "conflicting_assumptions", constraint_refs: ["r1", "r2", "r3"]}} =
             StoryTimeline.compare(cycle, "a", "c")

    {:ok, durations} =
      StoryTimeline.new(~w(a b), [elapsed("a", "b", 3, 3), elapsed("a", "b", 4, 4)])

    assert {:ok, %{status: "conflicting_assumptions", constraint_refs: ["r1", "r2"]}} =
             StoryTimeline.compare(durations, "a", "b")
  end

  test "independent contradictory components remain visible without invalidating a valid comparison" do
    ids = ~w(a b c d e f g h)

    relations = [
      elapsed("a", "b", 3, 3),
      elapsed("b", "c", 5, 5),
      before("d", "e"),
      before("e", "d"),
      same("g", "h"),
      elapsed("g", "h", 1, 1)
    ]

    assert {:ok, timeline} = StoryTimeline.new(ids, relations)

    conflicts = [
      %{event_ids: ~w(d e), constraint_refs: ~w(r3 r4)},
      %{event_ids: ~w(g h), constraint_refs: ~w(r5 r6)}
    ]

    assert {:ok,
            %{
              status: "exact",
              minimum: %{days: 8, constraint_refs: ["r1", "r2"]},
              maximum: %{days: 8},
              conflicts: ^conflicts
            }} =
             StoryTimeline.compare(timeline, "a", "c")

    assert {:ok, %{status: "unknown", conflicts: ^conflicts, minimum: nil, maximum: nil}} =
             StoryTimeline.compare(timeline, "a", "f")

    assert {:ok,
            %{
              status: "conflicting_assumptions",
              constraint_refs: ["r3", "r4"],
              conflicts: ^conflicts
            } = result} =
             StoryTimeline.compare(timeline, "d", "e")

    refute Map.has_key?(result, :minimum)

    assert {:ok, %{status: "conflicting_assumptions", constraint_refs: ["r3", "r4", "r5", "r6"]}} =
             StoryTimeline.compare(timeline, "d", "g")

    # Actual connecting relation, not an author label, determines the scope.
    {:ok, joined} = StoryTimeline.new(ids, relations ++ [before("c", "d")])

    assert {:ok,
            %{status: "conflicting_assumptions", conflicts: [%{event_ids: ~w(a b c d e)}, _]} =
              related} =
             StoryTimeline.compare(joined, "a", "c")

    refute Map.has_key?(related, :minimum)
  end

  test "valid event count, duration, calendar length and identifiers have no artificial domain maximum" do
    long_id = String.duplicate("前", 60)
    ids = [long_id | Enum.map(1..70, &Integer.to_string/1)]

    relations =
      ids
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.map(fn [a, b] -> elapsed(a, b, 1_000_001, 1_000_001, "week") end)

    assert {:ok, timeline} = StoryTimeline.new(ids, relations, 400)

    assert {:ok,
            %{
              status: "exact",
              minimum: %{days: 28_000_028_000},
              maximum: %{days: 28_000_028_000},
              conflicts: []
            }} =
             StoryTimeline.compare(timeline, long_id, "70")

    assert {:ok, single} = StoryTimeline.new([long_id], [])

    assert {:ok, %{status: "exact", relation: "same_time", minimum: %{days: 0}}} =
             StoryTimeline.compare(single, long_id, long_id)

    for invalid <- [0, -1, 1.5] do
      assert {:error, :invalid_story_timeline} = StoryTimeline.new(ids, relations, invalid)
    end
  end

  test "unknown endpoints and invalid or fabricated relation forms are refused" do
    assert {:error, :invalid_story_timeline} = StoryTimeline.new(~w(a a), [])
    assert {:error, :invalid_time_relation} = StoryTimeline.new(~w(a b), [before("a", "c")])

    assert {:error, :invalid_time_relation} =
             StoryTimeline.new(~w(a b), [elapsed("a", "b", 5, 3)])

    assert {:error, :invalid_time_relation} =
             StoryTimeline.new(~w(a b), [elapsed("a", "b", 0, 2, "month")])

    assert {:error, :invalid_time_relation} =
             StoryTimeline.new(~w(a b), [Map.put(before("a", "b"), "days", 1)])

    {:ok, timeline} = StoryTimeline.new(~w(a b), [])
    assert {:error, :unknown_story_event} = StoryTimeline.compare(timeline, "a", "c")

    assert {:ok, %{relation: "same_time", minimum: %{days: 0, constraint_refs: []}}} =
             StoryTimeline.compare(timeline, "a", "a")
  end
end
