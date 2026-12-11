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

    assert Enum.map(page.segments, &{&1.kind, &1.ref}) == [
             {"text", "t1"},
             {"line_break", "b1"},
             {"text", "t2"},
             {"line_break", "b2"},
             {"text", "t3"},
             {"line_break", "b3"},
             {"text", "t4"},
             {"scene_separator", nil},
             {"text", "t5"},
             {"line_break", "b4"},
             {"text", "t6"}
           ]

    assert {:ok, [item]} =
             ProseRevision.prepare(chapter, [
               %{
                 "operation" => "replace_text",
                 "target_segment_refs" => ["t3"],
                 "body" => "新的动作。"
               }
             ])

    assert item.before == "重复。"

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
               %{
                 "operation" => "replace_range",
                 "target_segment_refs" => ["t7", "b6"],
                 "body" => "G1\nG2\n"
               },
               %{
                 "operation" => "replace_range",
                 "target_segment_refs" => ["t2", "b2", "t3", "b3"],
                 "body" => "BC\n"
               },
               %{"operation" => "replace_text", "target_segment_refs" => ["t5"], "body" => " E2 "}
             ])

    assert {:ok, %{"draft-1" => "A\nBC\nD\n E2 ", "draft-2" => "F\nG1\nG2\nH"}} =
             ProseRevision.apply(chapter, items)

    for invalid <- [
          [
            %{
              "operation" => "replace_range",
              "target_segment_refs" => ["t2", "t4"],
              "body" => "X"
            }
          ],
          [
            %{
              "operation" => "replace_range",
              "target_segment_refs" => ["t5", "t6"],
              "body" => "X"
            }
          ],
          [
            %{
              "operation" => "replace_range",
              "target_segment_refs" => ["t3", "b2", "t2"],
              "body" => "X"
            }
          ],
          [
            %{"operation" => "replace_text", "target_segment_refs" => ["t2", "t2"], "body" => "X"}
          ],
          [
            %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "X"},
            %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "Y"}
          ],
          [
            %{
              "operation" => "replace_text",
              "target_segment_refs" => ["not-a-source"],
              "body" => "X"
            }
          ],
          [%{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "X\nY"}],
          [
            %{"operation" => "replace_text", "target_segment_refs" => ["t2", "b2"], "body" => "X"}
          ],
          [%{"operation" => "replace_text", "target_segment_refs" => ["b2"], "body" => "X"}],
          [%{"operation" => "replace_text", "target_segment_refs" => ["s2"], "body" => "X"}],
          [%{"target_segment_refs" => ["t2"], "body" => "X"}]
        ] do
      assert {:error, :invalid_prose_segments} = ProseRevision.prepare(chapter, invalid)
    end
  end

  test "actual line boundaries remain byte-identical during text edits, while structural edits explicitly select a range" do
    original = "开篇\r\n\r\n重e\u0301复\r末尾\n\n"
    document = NovelDomain.ProseDocument.from_text(original)
    assert NovelDomain.ProseDocument.to_text(document) == original

    assert NovelDomain.ProseDocument.blocks(document) == [
             %{kind: "text", text: "开篇"},
             %{kind: "line_break", text: "\r\n\r\n"},
             %{kind: "text", text: "重e\u0301复"},
             %{kind: "line_break", text: "\r"},
             %{kind: "text", text: "末尾"},
             %{kind: "line_break", text: "\n\n"}
           ]

    assert {:ok, "开篇\r\n\r\n新文字\r末尾\n\n"} =
             ProseRevision.apply(original, [
               %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "新文字"}
             ])

    assert {:ok, %{"draft-1" => "开篇重e\u0301复\r末尾\n\n"}} =
             ProseRevision.apply(chapter([original]), [
               %{"operation" => "replace_range", "target_segment_refs" => ["b1"], "body" => ""}
             ])

    assert {:ok, "开篇\r\n\r\n新\n文字\r末尾\n\n"} =
             ProseRevision.apply(original, [
               %{
                 "operation" => "replace_range",
                 "target_segment_refs" => ["t2"],
                 "body" => "新\n文字"
               }
             ])

    assert {:error, :invalid_prose_segments} =
             ProseRevision.apply(original, [
               %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => ""}
             ])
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
