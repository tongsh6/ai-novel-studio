defmodule NovelDomain.CoreDomainTest do
  use ExUnit.Case, async: true

  alias NovelDomain.{
    AdoptionStatus,
    AuthorActionInput,
    ExportDocument,
    ProseWordCount,
    WorkDecisionSubject
  }

  test "原话中指明新人物的那一处确定编号，重试不变，同名不合并" do
    text = "北岸的柳三娘是船娘，南岸的柳三娘是掌柜。"
    name = %{"new_person" => "柳三娘"}

    source = %{"input_id" => "a", "start_byte" => 0, "end_byte" => byte_size(text)}

    choose = fn input, ordinal ->
      WorkDecisionSubject.from_input(
        text,
        %{source | "input_id" => input},
        Map.put(name, "occurrence", ordinal)
      )
    end

    assert {:error, :ambiguous_person_name} = WorkDecisionSubject.from_input(text, source, name)
    assert {:ok, %{"ref" => "character:" <> _} = north} = choose.("a", 1)
    assert {:ok, ^north} = choose.("a", 1)
    assert {:ok, south} = choose.("a", 2)
    assert {:ok, other} = choose.("b", 1)
    assert Enum.uniq_by([north, south, other], & &1["ref"]) == [north, south, other]
    assert {:error, :missing_person_name} = choose.("a", 3)
    assert {:ok, ^north} = WorkDecisionSubject.inherit(north)
  end

  test "候选交付和回读共享资格，回读不补发或恢复未授权动作" do
    entry = %{
      "adoption_status" => "TENTATIVE",
      "requires_adoption" => true,
      "artifact_id" => "draft",
      "source_turn_ref" => "origin",
      "artifact_type" => "character_seed",
      "payload" => %{"mode" => "create", "material_basis" => []}
    }

    assert [accept, edit, discard] = AuthorActionInput.delivery_actions(entry)

    assert Enum.map([accept, edit, discard], & &1["action_type"]) ==
             ~w(accept edit_then_accept discard)

    assert [accept] ==
             AuthorActionInput.recorded_actions(entry, "origin", [
               accept,
               Map.put(edit, "enabled", false),
               Map.put(discard, "target_ref", "other")
             ])

    assert [] == AuthorActionInput.recorded_actions(entry, "other", [accept])
    assert [] == AuthorActionInput.delivery_actions(Map.put(entry, "adoption_status", "ACCEPTED"))

    invalid = Map.put(entry, "payload", %{"mode" => "create"})
    assert [^discard] = AuthorActionInput.delivery_actions(invalid)

    assert [^discard] =
             AuthorActionInput.recorded_actions(invalid, "origin", [accept, edit, discard])
  end

  test "adoption status transitions protect tentative -> accepted/discarded boundary" do
    assert AdoptionStatus.transition_allowed?("TENTATIVE", "ACCEPTED")
    assert AdoptionStatus.transition_allowed?("TENTATIVE", "EDITED_ACCEPTED")
    assert AdoptionStatus.transition_allowed?("TENTATIVE", "DISCARDED")
    refute AdoptionStatus.transition_allowed?("DISCARDED", "ACCEPTED")
  end

  test "prose word count counts CJK characters and words accurately" do
    assert ProseWordCount.count("第一章：雪夜归来。") == 7
    assert ProseWordCount.count("   \n\t  ") == 0
  end

  test "export document renders markdown with work title and accepted chapters" do
    volumes = [
      %{
        id: "v1",
        title: "第一卷",
        seq: 1,
        chapters: [%{id: "c1", title: "雪夜", seq: 1}]
      }
    ]

    scenes_by_chapter = %{
      "c1" => [
        %{title: "内部场名甲", content: "风雪压城。"},
        %{title: "未写场名", content: ""},
        %{title: "内部场名乙", content: "【作者正文小标题】\n刀光一闪。 \r\n\n\t"}
      ]
    }

    doc =
      ExportDocument.render("雪夜长刀", volumes, scenes_by_chapter, %{
        exported_at: "2026-12-06T00:00:00Z",
        total_word_count: 4
      })

    assert doc =~ "雪夜长刀"
    assert doc =~ "第一卷"
    assert doc =~ "风雪压城。\n\n【作者正文小标题】\n刀光一闪。"
    assert String.ends_with?(doc, "刀光一闪。 \r\n\n\t\n")
    refute doc =~ "内部场名甲"
    refute doc =~ "内部场名乙"
    refute doc =~ "未写场名"
  end
end
