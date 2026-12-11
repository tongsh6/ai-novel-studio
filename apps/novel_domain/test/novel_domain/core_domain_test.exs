defmodule NovelDomain.CoreDomainTest do
  use ExUnit.Case, async: true

  alias NovelDomain.{
    AdoptionStatus,
    ChapterSummary,
    ExportDocument,
    ProseWordCount
  }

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

  test "chapter summary transitions from tentative to accepted" do
    summary =
      ChapterSummary.new(%{
        work_id: "w1",
        chapter_id: "c1",
        summary_text: "主角雪夜入城。"
      })

    assert summary.status == "TENTATIVE"
    assert {:ok, accepted} = ChapterSummary.accept(summary)
    assert accepted.status == "ACCEPTED"
  end
end
