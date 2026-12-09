defmodule NovelApplication.WorkArchiveDirectoryTest do
  use ExUnit.Case, async: true

  alias NovelApplication.WorkArchiveService

  test "actual directory projection preserves stable parents, globally ordered chapter identities and empty volumes" do
    toc = %{
      volumes: [
        %{
          id: "v1",
          seq: 1,
          title: "开篇",
          chapters: [
            %{
              id: "c1",
              seq: 1,
              title: "渡口",
              summary: "计划发现线索",
              audit_status: "empty",
              word_count: 0
            },
            %{id: "c2", seq: 2, title: "渡口", summary: nil, audit_status: "ok", word_count: 12}
          ]
        },
        %{id: "v2", seq: 2, title: "第二卷", chapters: []},
        %{
          id: "v3",
          seq: 3,
          title: "终卷",
          chapters: [
            %{id: "c3", seq: 3, title: "雨夜", summary: nil, audit_status: "empty", word_count: 0}
          ]
        }
      ]
    }

    assert {:ok, page} = toc |> WorkArchiveService.chapter_entries() |> WorkArchiveService.page(0)

    assert Enum.map(page.refs, & &1.ref) == [
             "volume:v1",
             "volume:v2",
             "volume:v3",
             "chapter:c1",
             "chapter:c2",
             "chapter:c3"
           ]

    assert Enum.map(Enum.drop(page.refs, 3), &{&1.chapter_seq, &1.volume_ref}) ==
             [{1, "volume:v1"}, {2, "volume:v1"}, {3, "volume:v3"}]

    assert page.text =~ "第2卷 第二卷"
    assert page.text =~ "章纲：计划发现线索"
    assert page.text =~ "暂无正文"
    assert page.text =~ "已采纳正文 12 字"
    refute page.text =~ "chapter:c1"
  end

  test "synthetic unassigned grouping does not grant a non-existent volume identity" do
    toc = %{
      volumes: [
        %{
          id: "unassigned",
          seq: 0,
          title: "未分卷",
          chapters: [
            %{id: "c1", seq: 1, title: "渡口", summary: nil, audit_status: "empty", word_count: 0}
          ]
        }
      ]
    }

    assert {:ok, page} = toc |> WorkArchiveService.chapter_entries() |> WorkArchiveService.page(0)
    assert [%{ref: "chapter:c1", volume_ref: nil}] = page.refs
  end

  test "empty directory expresses actual absence rather than creating a volume reference" do
    assert {:ok, page} =
             %{volumes: []} |> WorkArchiveService.chapter_entries() |> WorkArchiveService.page(0)

    assert [%{ref: "archive:chapters"}] = page.refs
    assert page.text == "当前尚无章节目录。"
  end
end
