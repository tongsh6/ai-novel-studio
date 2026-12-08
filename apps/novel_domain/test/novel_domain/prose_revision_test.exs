defmodule NovelDomain.ProseRevisionTest do
  use ExUnit.Case, async: true

  alias NovelDomain.ProseRevision

  test "source references distinguish identical lines and retain original bytes across scene boundaries" do
    a = "开篇。\r\n重复。\r\n重复。\r\n末尾。"
    b = "另一场。\n重复。"
    chapter = chapter([a, b])

    assert {:ok, page} = ProseRevision.page(chapter, 0)
    assert Enum.map_join(page.segments, & &1.text) == a <> "\n\n" <> b
    assert page.next_offset == nil

    assert Enum.map(page.segments, &Map.get(&1, :ref)) == [
             "s1",
             "s2",
             "s3",
             "s4",
             nil,
             "s5",
             "s6"
           ]

    assert {:ok, [item]} =
             ProseRevision.prepare(chapter, [
               %{"target_segment_refs" => ["s3"], "body" => "新的动作。\r\n"}
             ])

    assert item.before == "重复。\r\n"

    assert {:ok, %{"draft-1" => revised}} = ProseRevision.apply(chapter, [item])
    assert revised == "开篇。\r\n重复。\r\n新的动作。\r\n末尾。"
  end

  test "long lines stay readable across bounded pages and only fully supplied intervals receive references" do
    first = String.duplicate("甲", 7_000)
    chapter = chapter([first])

    assert {:ok, page} = ProseRevision.page(chapter, 0)
    assert String.length(Enum.map_join(page.segments, & &1.text)) == 6_000
    assert page.next_offset == 6_000
    assert Enum.all?(page.segments, &is_binary(&1.ref))

    assert {:ok, last} = ProseRevision.page(chapter, page.next_offset)
    assert Enum.map_join(last.segments, & &1.text) == String.duplicate("甲", 1_000)
    assert last.next_offset == nil
    assert Enum.all?(last.segments, &is_binary(&1.ref))
    refute Enum.any?(last.segments, &(&1.ref in Enum.map(page.segments, fn part -> part.ref end)))

    assert {:ok, clipped} = ProseRevision.page(chapter, 1)
    assert hd(clipped.segments).ref == nil
    assert {:error, :invalid_prose_offset} = ProseRevision.page(chapter, 7_000)
  end

  test "multiple edits use the same source coordinates and retain every unselected byte" do
    chapter = chapter(["A\nB\nC\nD\nE", "F\nG\nH"])

    assert {:ok, items} =
             ProseRevision.prepare(chapter, [
               %{"target_segment_refs" => ["s7"], "body" => "G1\nG2\n"},
               %{"target_segment_refs" => ["s2", "s3"], "body" => "BC\n"},
               %{"target_segment_refs" => ["s5"], "body" => " E2 "}
             ])

    assert {:ok, %{"draft-1" => "A\nBC\nD\n E2 ", "draft-2" => "F\nG1\nG2\nH"}} =
             ProseRevision.apply(chapter, items)

    for invalid <- [
          [%{"target_segment_refs" => ["s2", "s4"], "body" => "X"}],
          [%{"target_segment_refs" => ["s5", "s6"], "body" => "X"}],
          [%{"target_segment_refs" => ["s3", "s2"], "body" => "X"}],
          [%{"target_segment_refs" => ["s2", "s2"], "body" => "X"}],
          [
            %{"target_segment_refs" => ["s2"], "body" => "X"},
            %{"target_segment_refs" => ["s2"], "body" => "Y"}
          ],
          [%{"target_segment_refs" => ["not-a-source"], "body" => "X"}]
        ] do
      assert {:error, :invalid_prose_segments} = ProseRevision.prepare(chapter, invalid)
    end
  end

  defp chapter(bodies) do
    scenes =
      Enum.with_index(bodies, 1)
      |> Enum.map(fn {body, n} ->
        %{id: "scene-#{n}", seq: n, draft_id: "draft-#{n}", revision: 1, content: body}
      end)

    %{scenes: scenes, content: Enum.join(bodies, "\n\n")}
  end
end
