defmodule NovelApplication.SessionHistoryTest do
  use ExUnit.Case, async: true

  alias NovelApplication.SessionHistory
  alias NovelCommon.RequestIR

  test "checkpoint read exposes the exact covered messages, not matches in surrounding text" do
    {rows, locator, observation} = history()
    assert {:ok, page} = SessionHistory.history_page(rows, locator, 0)
    assert page.status == "ok"
    assert page.source_refs == [%{ref: "session_message:compact:1", version: 1}]
    assert page.next_offset == nil

    assert %{"record" => record, "covered_sources" => sources} =
             Jason.decode!(page.content["summary"])

    assert record ==
             rows
             |> Enum.at(4)
             |> Map.take(~w(role provenance blocks source_refs base_refs versions))

    assert [
             %{
               "role" => "assistant",
               "locator" => %{"run_id" => "old", "run_sequence" => 4},
               "calls" => [
                 %{"call_id" => "old-read", "name" => "read_archive"},
                 %{"call_id" => "old-chapter", "name" => "read_chapter"}
               ]
             },
             %{
               "role" => "tool",
               "locator" => %{"run_id" => "old", "run_sequence" => 5},
               "calls" => [
                 %{"call_id" => "old-read", "name" => "read_archive"},
                 %{"call_id" => "old-chapter", "name" => "read_chapter"}
               ],
               "source_refs" => ["archive:profile", "chapter:1"]
             }
           ] = sources

    refute page.content["summary"] =~ "三条旧驿道"

    locator_from_directory = List.last(sources)["locator"]

    assert {:ok, original} =
             SessionHistory.history_page(
               rows,
               %{
                 run_id: locator_from_directory["run_id"],
                 run_sequence: locator_from_directory["run_sequence"]
               },
               0
             )

    assert locator_from_directory ==
             RequestIR.json_value(Map.take(observation.canonical_ref, [:run_id, :run_sequence]))

    assert original.content["summary"] =~ "三条旧驿道"
    refute original.content["summary"] =~ "两条现行驿道"
    assert original.source_refs == [%{ref: "session_message:old:5", version: 1}]
    refute Map.has_key?(Jason.decode!(original.content["summary"]), "covered_sources")

    assert {:error, :history_message_not_found} =
             SessionHistory.history_page(rows, %{run_id: "foreign", run_sequence: 5}, 0)
  end

  test "large covered directory and message selectors use stable bounded pages" do
    ids = Enum.map(1..25, &"old-read-#{&1}")

    exchanges =
      Enum.flat_map(Enum.with_index(ids, 1), fn {id, n} ->
        [
          row(
            :assistant,
            :model,
            [RequestIR.tool_call_block("read_archive", %{"facet" => "profile"}, id)],
            "old",
            2 * n
          ),
          row(
            :tool,
            :tool_result,
            [
              RequestIR.observation_block(id, %{
                source_refs: ["archive:profile"],
                content: %{"summary" => "早期只读资料"}
              })
            ],
            "old",
            2 * n + 1
          )
        ]
      end)

    discussion = row(:assistant, :model, [RequestIR.text_block("已整理的早期讨论")], "old", 52)
    ref = %{run_id: "old", run_sequence: 52, role: "assistant", source_refs: [], versions: %{}}

    block =
      RequestIR.checkpoint_block(
        %{call_ids: ids, message_refs: [ref], turn_range: "turn-old"},
        ["archive:profile", %{ref: "session_message:old:52", version: 1}],
        %{},
        ["原文可回查"],
        "旧只读交换与讨论已整理"
      )

    rows =
      [row(:user, :author, [RequestIR.text_block("查阅旧资料")], "old", 1)] ++
        exchanges ++
        [discussion, row(:checkpoint, :application, [block], "compact", 1)]

    locator = %{run_id: "compact", run_sequence: 1}

    assert {:ok, first} = SessionHistory.history_page(rows, locator, 0)
    assert first.status == "partial"
    assert String.length(first.content["summary"]) == 6_000
    assert first.next_offset == 6_000

    assert {:ok, last} = SessionHistory.history_page(rows, locator, first.next_offset)
    assert last.status == "ok"
    assert last.next_offset == nil
    assert last.source_refs == first.source_refs

    assembled = first.content["summary"] <> last.content["summary"]
    assert String.length(assembled) == first.content["total_chars"]

    assert %{"record" => %{"blocks" => [record]}, "covered_sources" => sources} =
             Jason.decode!(assembled)

    assert record == RequestIR.json_value(block)

    assert Enum.map(sources, & &1["locator"]) ==
             Enum.map(2..52, &%{"run_id" => "old", "run_sequence" => &1})

    assert List.last(sources) == %{
             "role" => "assistant",
             "locator" => %{"run_id" => "old", "run_sequence" => 52},
             "calls" => [],
             "source_refs" => []
           }

    refute assembled =~ "已整理的早期讨论"
    refute assembled =~ "早期只读资料"

    appended = rows ++ [row(:user, :author, [RequestIR.text_block("后续提到 old-read-1")], "new", 1)]
    assert {:ok, ^first} = SessionHistory.history_page(appended, locator, 0)
    assert {:ok, ^last} = SessionHistory.history_page(appended, locator, first.next_offset)

    assert {:error, :invalid_history_offset} =
             SessionHistory.history_page(rows, locator, first.content["total_chars"])
  end

  defp history do
    calls = [
      RequestIR.tool_call_block("read_archive", %{"facet" => "profile"}, "old-read"),
      RequestIR.tool_call_block("read_chapter", %{"chapter_seq" => 1}, "old-chapter")
    ]

    observation =
      row(
        :tool,
        :tool_result,
        [
          RequestIR.observation_block("old-read", %{
            source_refs: ["archive:profile"],
            content: %{"summary" => "三条旧驿道"}
          }),
          RequestIR.observation_block("old-chapter", %{
            source_refs: ["chapter:1"],
            content: %{"summary" => "旧章正文"}
          })
        ],
        "old",
        5
      )

    checkpoint =
      RequestIR.checkpoint_block(
        %{call_ids: ["old-read", "old-chapter"], message_refs: [], turn_range: "turn-old"},
        ["archive:profile", "chapter:1"],
        %{},
        ["原文仍可回查"],
        "旧只读交换已整理"
      )

    rows = [
      row(:user, :author, [RequestIR.text_block("old-read 是讨论中的文字，不是工具调用")], "old", 3),
      row(:assistant, :model, calls, "old", 4),
      observation,
      row(:user, :author, [RequestIR.text_block("两条现行驿道")], "current", 1),
      row(:checkpoint, :application, [checkpoint], "compact", 1),
      row(:assistant, :model, [RequestIR.text_block("后续提到 old-read")], "new", 1)
    ]

    {rows, %{run_id: "compact", run_sequence: 1}, observation}
  end

  defp row(role, provenance, blocks, owner, sequence) do
    RequestIR.message(role, provenance, blocks)
    |> RequestIR.json_value()
    |> Map.put(:canonical_ref, %{run_id: owner, run_sequence: sequence})
  end
end
