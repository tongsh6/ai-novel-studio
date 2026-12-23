defmodule NovelDomain.ProseRevisionTest do
  use ExUnit.Case, async: true

  alias NovelDomain.{ProseDocument, ProseRevision}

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
    assert ProseDocument.to_text(revised) == "开篇。\r\n重复。\r\n新的动作。\r\n末尾。"
  end

  test "whole-chapter replacements bind every actual prose scene in source order, never a literary label" do
    first = "内部标签不在原文。\r\n重复。"
    second = "# 作者标题\n重复。"
    source = chapter([first, second])

    replacements = [
      %{"scene_ref" => "scene:scene-2", "body" => "# 作者标题\n终点改写。"},
      %{"scene_ref" => "scene:scene-1", "body" => "开端改写。\r\n重复。"}
    ]

    assert {:ok, [one, two] = items} = ProseRevision.whole_chapter_items(source, replacements)
    assert one["body"] == "开端改写。\r\n重复。"
    assert two["body"] == "# 作者标题\n终点改写。"
    assert {:ok, %{"draft-1" => a, "draft-2" => b}} = ProseRevision.apply(source, items)
    assert ProseDocument.to_text(a) == one["body"]
    assert ProseDocument.to_text(b) == two["body"]

    for invalid <- [
          [hd(replacements)],
          [hd(replacements), hd(replacements)],
          [Map.put(hd(replacements), "scene_ref", "scene:unattached"), List.last(replacements)],
          [Map.put(hd(replacements), "body", " "), List.last(replacements)]
        ] do
      assert {:error, :invalid_scene_replacements} =
               ProseRevision.whole_chapter_items(source, invalid)
    end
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

    assert {:ok, %{"draft-1" => first, "draft-2" => second}} = ProseRevision.apply(chapter, items)
    assert ProseDocument.to_text(first) == "A\nBC\nD\n E2 "
    assert ProseDocument.to_text(second) == "F\nG1\nG2\nH"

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

    assert {:ok, %{"draft-1" => revised}} =
             ProseRevision.apply(chapter([original]), [
               %{"operation" => "replace_range", "target_segment_refs" => ["b1"], "body" => ""}
             ])

    assert ProseDocument.to_text(revised) == "开篇重e\u0301复\r末尾\n\n"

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

  test "document storage retains the exact block sequence, literal markup and whitespace" do
    original = "  # 字面标题 e\u0301\r\n\r正文\n\t  "

    expected = %{
      "schema_version" => "prose-document/v1",
      "blocks" => [
        %{"kind" => "text", "text" => "  # 字面标题 e\u0301"},
        %{"kind" => "line_break", "text" => "\r\n\r"},
        %{"kind" => "text", "text" => "正文"},
        %{"kind" => "line_break", "text" => "\n"},
        %{"kind" => "text", "text" => "\t  "}
      ]
    }

    assert ProseDocument.to_data(ProseDocument.from_text(original)) == expected
    assert {:ok, document} = ProseDocument.from_data(expected)
    assert ProseDocument.to_text(document) == original
    assert ProseDocument.to_data(document) == expected

    appended = ProseDocument.append(document, "\n\n", "续写\r\n ")
    assert ProseDocument.to_text(appended) == original <> "\n\n续写\r\n "
    assert {:ok, ^appended} = ProseDocument.from_data(ProseDocument.to_data(appended))

    assert :error =
             ProseDocument.from_data(
               put_in(expected, ["blocks"], [
                 %{"kind" => "line_break", "text" => "非换行"}
               ])
             )
  end

  test "formatting selects real repeated sentence positions and never rewrites text or another scene" do
    a = "甲。重复！重复！\r\n\r\n他说：“好。”  e\u0301\r末尾。"
    b = "下一场。保留\r\n末尾。 "
    source = chapter([a, b])
    assert {:ok, page} = ProseRevision.page(source, 0)
    sites = ProseRevision.formatting_page(source, page)

    # Derive expected byte positions from independently specified original prefixes.
    first_repeat = byte_size("甲。重复！")
    second_repeat = byte_size("甲。重复！重复！")
    quote = byte_size("甲。重复！重复！\r\n\r\n他说：“好。”")
    first = Enum.find(sites, &(&1.byte_offset == first_repeat))
    second = Enum.find(sites, &(&1.byte_offset == second_repeat))
    quoted = Enum.find(sites, &(&1.byte_offset == quote))
    assert first.boundary_id != second.boundary_id
    assert first.before == ""
    assert second.before == "\r\n\r\n"
    assert quoted.before == ""
    assert second.left =~ "重复！"
    refute Enum.any?(sites, &(&1.byte_offset == quote - byte_size("”")))
    refute Enum.any?(sites, &(&1.byte_offset == byte_size(a) and &1.before == "\n\n"))

    changes = [
      %{"boundary_id" => first.boundary_id, "lines" => 2},
      %{"boundary_id" => second.boundary_id, "lines" => 1},
      %{"boundary_id" => quoted.boundary_id, "lines" => 1}
    ]

    expected = "甲。重复！\n\n重复！\r\n他说：“好。”\n  e\u0301\r末尾。"

    assert {:ok, %{documents: %{"draft-1" => doc} = changed, preview: preview}} =
             ProseRevision.format(source, changes)

    assert map_size(changed) == 1
    assert ProseDocument.to_text(doc) == expected
    assert preview == expected <> "\n\n" <> b

    assert String.replace(preview, ["\r", "\n"], "") ==
             String.replace(source.content, ["\r", "\n"], "")

    assert {:error, :formatting_no_change} =
             ProseRevision.format(source, [%{"boundary_id" => second.boundary_id, "lines" => 2}])

    for invalid <- [
          changes ++ [hd(changes)],
          [%{"boundary_id" => "f999999", "lines" => 1}],
          [%{"boundary_id" => first.boundary_id, "lines" => 3}],
          [%{"boundary_id" => first.boundary_id, "lines" => 1, "body" => "偷改字"}]
        ] do
      assert {:error, :invalid_formatting_plan} = ProseRevision.format(source, invalid)
    end
  end

  defp chapter(bodies) do
    scenes =
      Enum.with_index(bodies, 1)
      |> Enum.map(fn {body, n} ->
        %{
          id: "scene-#{n}",
          seq: n,
          draft_id: "draft-#{n}",
          revision: 1,
          content: body,
          document: ProseDocument.from_text(body)
        }
      end)

    %{scenes: scenes, content: Enum.join(bodies, "\n\n")}
  end
end
