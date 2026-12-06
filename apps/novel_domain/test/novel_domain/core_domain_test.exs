defmodule NovelDomain.CoreDomainTest do
  use ExUnit.Case, async: true

  alias NovelDomain.{
    AdoptionStatus,
    ChapterSummary,
    ExportDocument,
    ProseWordCount,
    WritingCoordinate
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
        title: "第一卷",
        seq: 1,
        chapters: [%{id: "c1", title: "雪夜", seq: 1}]
      }
    ]

    scenes_by_chapter = %{"c1" => [%{title: "第一场", content: "风雪压城。"}]}

    doc =
      ExportDocument.render("雪夜长刀", volumes, scenes_by_chapter, %{
        exported_at: "2026-12-06T00:00:00Z",
        total_word_count: 4
      })

    assert doc =~ "雪夜长刀"
    assert doc =~ "第一卷"
    assert doc =~ "风雪压城。"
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

  test "writing coordinate derives authoring mode from capability and intent" do
    coord =
      WritingCoordinate.derive(%{
        work_ref: "w1",
        capability: "prose_writing",
        authoring_intent: :continuation
      })

    assert coord.work_ref == "w1"
    assert coord.authoring_mode == :continuation
    assert coord.target_unit == :chapter
  end
end
