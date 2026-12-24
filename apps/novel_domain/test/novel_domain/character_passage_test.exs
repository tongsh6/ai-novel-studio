defmodule NovelDomain.CharacterPassageTest do
  use ExUnit.Case, async: true
  alias NovelDomain.{AuthorLiteral, CharacterPassage, ProseDocument, ProseRevision}

  defp chapter(body) do
    %{
      id: "chapter",
      title: "归",
      position_label: "第1章",
      reachable: true,
      content: body,
      source_hash: AuthorLiteral.hash(body),
      scenes: [
        %{
          id: "scene",
          seq: 1,
          draft_id: "draft",
          content: body,
          document: ProseDocument.from_text(body)
        }
      ]
    }
  end

  defp segments(source) do
    {:ok, page} = ProseRevision.page(source, 0)

    for %{kind: "text"} = segment <- page.segments,
        do: %{"ref" => segment.ref, "text" => segment.text}
  end

  test "体验与姓名字样定位分离，原段相同而语境变化时独立收起" do
    source = chapter("阿禾走到门口。\n她回头看了一眼。\n她锁上门。\n老周在街上等着。")
    [name, _, action, other] = segments(source)
    assert {:ok, note} = CharacterPassage.select(source, action, name, "阿禾", "锁门。", "read")
    assert {:ok, independent} = CharacterPassage.select(source, other, other, "老周", "等待。", "read")

    assert [%{"quote" => "她锁上门。", "anchor_quote" => "阿禾走到门口。", "quote_ordinal" => 0}] =
             CharacterPassage.project(source, [note])

    assert {:error, :invalid_passage} =
             CharacterPassage.select(source, action, action, "阿禾", "锁门。", "read")

    assert {:error, :invalid_passage} =
             CharacterPassage.select(source, action, name, "老周", "锁门。", "read")

    moved = chapter("她锁上门。\n阿禾走到门口。\n她回头看了一眼。\n她锁上门。\n老周在街上等着。")
    assert [%{"quote_ordinal" => 1, "quote" => "她锁上门。"}] = CharacterPassage.project(moved, [note])
    changed = chapter("阿禾走到门口。\n阿禾离开，另一个女人进来。\n她锁上门。\n老周在街上等着。")
    assert [%{"name" => "老周"}] = CharacterPassage.project(changed, [note, independent])
    twin = chapter(source.content <> "\n柳娘进了自家院子。\n她锁上门。")
    [_, _, _, _, second_name, second_action] = segments(twin)

    assert {:ok, second} =
             CharacterPassage.select(twin, second_action, second_name, "柳娘", "锁门。", "read")

    assert [
             %{"name" => "阿禾", "quote" => "她锁上门。", "quote_ordinal" => 0},
             %{"name" => "柳娘", "quote" => "她锁上门。", "quote_ordinal" => 1}
           ] = CharacterPassage.project(twin, [note, second])

    twin_changed = chapter(changed.content <> "\n柳娘进了自家院子。\n她锁上门。")

    assert [
             %{"name" => "柳娘", "quote" => "她锁上门。", "quote_ordinal" => 1}
           ] = CharacterPassage.project(twin_changed, [note, second])

    repeated = chapter(source.content <> "\n" <> source.content)
    assert [] = CharacterPassage.project(repeated, [note])
  end

  test "作者局部否定优先于迟到的整理；其余原段保留，作者可撤回" do
    source = chapter("阿禾来到后院。\n她锁上门。\n阿禾走到前院。\n她锁上门。")
    [first_name, first_action, second_name, second_action] = segments(source)
    {:ok, first} = CharacterPassage.select(source, first_action, first_name, "阿禾", "锁门。", "read")

    {:ok, second} =
      CharacterPassage.select(source, second_action, second_name, "阿禾", "锁门。", "read")

    rejection =
      Map.merge(first, %{
        "operation" => "retract",
        "author_source" => %{"input_ref" => "author_input:1"},
        "correction" => "后院锁门的不是阿禾"
      })

    late = Map.put(first, "event", "锁好门。")
    assert [%{"quote_ordinal" => 1}] = CharacterPassage.project(source, [rejection, second, late])

    assert [%{state: :rejected}, %{state: :active}] =
             CharacterPassage.adjudicate(source, [rejection, second, late])

    moved = chapter("夜深了。\n" <> source.content)
    assert [%{"quote_ordinal" => 1}] = CharacterPassage.project(moved, [rejection, second, late])

    restored =
      Map.merge(rejection, %{
        "operation" => "restore",
        "author_source" => %{"input_ref" => "author_input:2"}
      })

    ai_retract = Map.put(first, "operation", "retract")

    assert length(
             CharacterPassage.project(source, [ai_retract, restored, rejection, second, late])
           ) == 2
  end

  test "作者明确替换同一处归属，新称呼不冒充原文名称，旧归属不随重整复活" do
    source = chapter("阿禾来到后院。\n她锁上门。\n阿禾走到前院。\n她锁上门。")
    [first_name, first_action, second_name, second_action] = segments(source)

    {:ok, first} =
      CharacterPassage.select(source, first_action, first_name, "阿禾", "阿禾锁门。", "read")

    {:ok, second} =
      CharacterPassage.select(source, second_action, second_name, "阿禾", "阿禾锁门。", "read")

    statement = "后院锁门的是柳娘，不是阿禾。"

    replacement =
      Map.merge(first, %{
        "operation" => "replace",
        "replacement_name" => "柳娘",
        "author_source" => %{"input_ref" => "author_input:1"},
        "correction" => statement
      })

    assert [
             %{
               "name" => "柳娘",
               "source_name" => "阿禾",
               "author_correction" => ^statement,
               "event" => ^statement,
               "quote" => "她锁上门。",
               "quote_ordinal" => 0,
               "anchor_quote" => "阿禾来到后院。"
             },
             %{"name" => "阿禾", "quote_ordinal" => 1}
           ] = CharacterPassage.project(source, [replacement, first, second])

    moved = chapter("夜深了。\n" <> source.content)

    assert [%{"name" => "柳娘", "quote_ordinal" => 0}, %{"name" => "阿禾", "quote_ordinal" => 1}] =
             CharacterPassage.project(moved, [replacement, first, second])

    changed = chapter("阿禾离开后院。\n她锁上门。\n阿禾走到前院。\n她锁上门。")

    assert [%{"name" => "阿禾", "quote_ordinal" => 1}] =
             CharacterPassage.project(changed, [replacement, first, second])

    # 作者再改口针对当前柳娘归属，而不是恢复被替换的旧项并使两人同时有效。
    returned =
      Map.merge(replacement, %{
        "attributed_name" => "柳娘",
        "replacement_name" => "阿禾",
        "author_source" => %{"input_ref" => "author_input:2"},
        "correction" => "后院还是阿禾锁的。"
      })

    assert [%{"name" => "阿禾", "quote_ordinal" => 0}, %{"name" => "阿禾", "quote_ordinal" => 1}] =
             CharacterPassage.project(source, [returned, replacement, first, second])
  end
end
