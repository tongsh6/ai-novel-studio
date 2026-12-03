defmodule NovelApplication.SessionAdoptionsReadTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox

  alias NovelApplication.{
    ExplorationPolicy,
    ExplorationService,
    ObservationQualification,
    WorkService
  }

  alias NovelPersistence.Repo

  setup do
    :ok = Sandbox.checkout(Repo)
    :ok
  end

  test "会话候选查询覆盖被摘要省略的对象，分页稳定且拒绝跨作品/会话", do: verify_adoption_exploration()

  defp verify_adoption_exploration do
    {:ok, work} = WorkService.create(%{title: "完整待办"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    for n <- 1..15 do
      entry = %{
        artifact_id: "item-#{n}",
        artifact_type: "world_setting",
        adoption_status: "TENTATIVE",
        payload: %{items: [%{title: "第#{n}份资料", body: "原文-#{n}"}]}
      }

      {:ok, _} =
        NovelPersistence.MemoryLog.record(%{
          workspace_id: work.id,
          session_id: session.id,
          role: "assistant",
          turn_id: "source-#{n}",
          content: %{
            text: "待采纳",
            turn_result: %{
              turn_id: "source-#{n}",
              adoption_state: %{pending: [entry], resolved: []}
            }
          }
        })
    end

    for n <- 1..85 do
      {:ok, _} =
        NovelPersistence.MemoryLog.record(%{
          workspace_id: work.id,
          session_id: session.id,
          role: "user",
          turn_id: "later-#{n}",
          content: %{text: "闲聊"}
        })
    end

    state = NovelPersistence.InteractionLifecycle.context(work.id, session.id)

    facts = NovelApplication.TurnInteractionService.context_payload(state)

    assert facts.pending_adoption_count == 15
    assert facts.omitted_adoptions == 3
    assert length(facts.pending_adoptions) == 12
    assert {:ok, first} = ExplorationService.run(work.id, "session_adoptions", "", session.id)
    assert %{"matched_count" => 15, "next_offset" => 3} = Jason.decode!(first.summary)

    refs =
      for offset <- [0, 3, 6, 9, 12], reduce: [] do
        acc ->
          {:ok, page} =
            ExplorationService.run(
              work.id,
              "session_adoptions",
              Jason.encode!(%{query: "", offset: offset}),
              session.id
            )

          acc ++ page.refs
      end

    assert length(Enum.uniq(refs)) == 15

    assert {:ok, found} =
             ExplorationService.run(work.id, "session_adoptions", "第1份资料", session.id)

    assert found.refs == ["item-1"]
    refute found.summary =~ "原文-1"
    assert first.next_offset == 3

    assert first.coverage == %{
             kind: "directory",
             work_id: work.id,
             session_id: session.id,
             query: "",
             offset: 0,
             returned_items: 3,
             total_items: 15,
             offset_unit: "item"
           }

    assert first.versions == %{}
    assert first.omissions != []

    assert {:ok, by_ref} =
             ExplorationService.run(work.id, "session_adoptions", "item-1", session.id)

    assert by_ref.refs == ["item-1"]
    {:ok, other} = WorkService.create(%{title: "其它作品"})

    assert {:error, :active_session_not_found} =
             ExplorationService.run(other.id, "session_adoptions", "", session.id)

    assert {:error, :active_session_not_found} =
             ExplorationService.run(work.id, "session_adoptions", "", nil)

    assert {:error, :invalid_adoption_query} =
             ExplorationService.run(
               work.id,
               "session_adoptions",
               ~s({"query":"","offset":-1}),
               session.id
             )

    {:ok, _} = NovelPersistence.WorkSessionRepo.create_active(%{work_id: work.id})

    assert {:error, :active_session_not_found} =
             ExplorationService.run(work.id, "session_adoptions", "", session.id)
  end

  test "同章不同候选保留各自真实交付轮与章关系，Scope、目录及详情一致" do
    {:ok, work} = WorkService.create(%{title: "候选对象关系"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    chapter = "chapter:shared-chapter"

    entries = [
      {"candidate-a", "delivery-a", "TENTATIVE", :pending, nil},
      {"candidate-b", "delivery-b", "TENTATIVE", :pending, "candidate-a"},
      {"accepted-c", "delivery-c", "ACCEPTED", :resolved, nil}
    ]

    for {ref, delivery, status, state, revision} <- entries do
      record_candidate(
        work.id,
        session.id,
        delivery,
        %{
          artifact_id: ref,
          artifact_type: "prose_fragment",
          adoption_status: status,
          source_tool_result_ref: "tool-result:" <> ref,
          target_chapter_ref: chapter,
          payload: %{
            revision_of: revision,
            items: [%{title: "同章同名", body: "独有正文-" <> ref}]
          }
        },
        state
      )
    end

    state = NovelPersistence.InteractionLifecycle.context(work.id, session.id)
    facts = NovelApplication.TurnInteractionService.context_payload(state)
    assert length(facts.pending_adoptions) == 2
    assert length(facts.resolved_adoptions) == 1
    assert {:ok, directory} = ExplorationService.run(work.id, "session_adoptions", "", session.id)
    summaries = facts.pending_adoptions ++ facts.resolved_adoptions
    scope_entries = Map.new(summaries, &{&1.artifact_ref, &1})

    directory_entries =
      Map.new(Jason.decode!(directory.summary)["items"], &{&1["artifact_ref"], &1})

    for {ref, delivery, status, _state, revision} <- entries do
      summary = Map.fetch!(scope_entries, ref)
      assert summary.source_turn_ref == delivery
      assert summary.content_source_ref == "tool-result:" <> ref
      assert summary.source_ref == "tool-result:" <> ref
      assert summary.target_chapter_ref == chapter
      assert summary.status == status
      assert summary.revision_of == revision
      assert Jason.decode!(Jason.encode!(summary)) == Map.fetch!(directory_entries, ref)

      assert {:ok, detail} =
               ExplorationService.run(
                 work.id,
                 "session_adoptions",
                 Jason.encode!(%{artifact_ref: ref, offset: 0}),
                 session.id
               )

      assert detail.facts.artifact == summary
      assert detail.summary == "独有正文-" <> ref
      assert detail.refs == [ref]

      assert summary.available_operations ==
               if(status == "TENTATIVE",
                 do: ["revise_pending_artifact", "discard_pending_artifact"],
                 else: ["revise_adopted_content"]
               )
    end

    refute directory.summary =~ "独有正文-"
    refute Jason.encode!(facts) =~ "独有正文-"
    assert NovelPersistence.InteractionLifecycle.context(work.id, session.id) == state
  end

  test "共同定位摘要限制标题预览长度，不伪造缺失来源或章关系" do
    title = String.duplicate("灯楼", 60)

    entry = %{
      artifact_id: "candidate-no-source",
      artifact_type: "prose_fragment",
      adoption_status: "TENTATIVE",
      payload: %{items: [%{title: title, body: "实际正文"}]}
    }

    summary = NovelApplication.TurnInteractionService.adoption_summary(entry)
    assert summary.title == String.slice(title, 0, 100)
    assert summary.source_turn_ref == nil
    assert summary.source_ref == nil
    assert summary.content_source_ref == nil
    assert summary.target_chapter_ref == nil
    assert summary.revision_of == nil

    assert NovelApplication.TurnInteractionService.adoption_summary(
             put_in(entry.payload[:target_chapter_ref], "chapter:bound")
           ).target_chapter_ref == "chapter:bound"

    assert NovelApplication.TurnInteractionService.artifact_body(entry) == "实际正文"
  end

  test "普通待采纳正文详情供应真实段坐标，目录及其他候选不能替代读页" do
    alias NovelApplication.ChapterReadEvidence
    alias NovelCommon.RequestIR
    alias NovelPersistence.LocalizedRevision

    {:ok, work} = WorkService.create(%{title: "待采纳正文段坐标"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    body = "首段原文。\n首段第二行。\r\n\r\n第二段原文。\n第二段第二行。\n\n第三段原文。"
    [_first, second, _last] = LocalizedRevision.segment(body)

    for ref <- ["candidate-a", "candidate-b"] do
      record_candidate(work.id, session.id, "delivery-" <> ref, %{
        artifact_id: ref,
        artifact_type: "prose_fragment",
        adoption_status: "TENTATIVE",
        source_tool_result_ref: "tool-" <> ref,
        payload: %{items: [%{title: "正文", body: body}]}
      })
    end

    {:ok, directory} = ExplorationService.run(work.id, "session_adoptions", "", session.id)
    refute Map.has_key?(directory, :target_segments)

    {:ok, detail} =
      ExplorationService.run(
        work.id,
        "session_adoptions",
        Jason.encode!(%{artifact_ref: "candidate-a", offset: 0}),
        session.id
      )

    assert detail.summary == body
    assert detail.prose_byte_range == %{start: 0, end: byte_size(body)}

    assert Enum.map(detail.target_segments, & &1.segment_id) ==
             Enum.map(LocalizedRevision.segment(body), & &1.segment_id)

    assert Enum.map(detail.target_segments, & &1.natural_paragraph.ordinal) == [1, 2, 3]
    second_start = byte_size("首段原文。\n首段第二行。\r\n\r\n")

    assert Enum.at(detail.target_segments, 1).natural_paragraph == %{
             ordinal: 2,
             byte_start: second_start,
             byte_end: second_start + byte_size("第二段原文。\n第二段第二行。")
           }

    observed = ExplorationService.request_observation(detail) |> RequestIR.json_value()

    assert Enum.map(observed["content"]["target_segments"], & &1["natural_paragraph"]["ordinal"]) ==
             [1, 2, 3]

    request =
      RequestIR.new(%{
        run: %{run_id: "pending-read", work_id: work.id, session_id: session.id},
        system: RequestIR.system_envelope(instructions: "主 Agent"),
        messages: [
          RequestIR.message(:user, :author, [RequestIR.text_block("把第二段改一下。")]),
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "judgment_decision",
              %{
                action: "explore",
                explore_request: %{
                  tool: "session_adoptions",
                  query: Jason.encode!(%{artifact_ref: "candidate-a", offset: 0})
                }
              },
              "read-pending"
            )
          ]),
          RequestIR.message(:tool, :tool_result, [
            RequestIR.observation_block(
              "read-pending",
              ExplorationService.request_observation(detail)
            )
          ])
        ]
      })

    for target <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, wire} = RequestIR.Projection.project(request, target)

      [payload] =
        case target do
          "chat_completions" ->
            for %{role: "tool", tool_call_id: "read-pending", content: content} <- wire.messages,
                do: content

          "responses_api" ->
            for %{type: "function_call_output", call_id: "read-pending", output: output} <-
                  wire.input,
                do: output

          "anthropic_messages" ->
            for message <- wire.messages,
                %{type: "tool_result", tool_use_id: "read-pending", content: content} <-
                  message.content,
                do: content
        end

      actual = Jason.decode!(payload)["data"]
      assert actual["content"]["target_segments"] == observed["content"]["target_segments"]
      assert actual["content"]["summary"] == body
      assert actual["coverage"]["prose_byte_range"] == observed["coverage"]["prose_byte_range"]
    end

    assert {:ok, binding} =
             ChapterReadEvidence.bind_target_segments(
               request,
               "candidate-a",
               [second.segment_id],
               :pending
             )

    assert binding.source_ref == "candidate-a"
    assert binding.source_hash == detail.source_hash
    assert binding.versions == %{}

    assert {:error, :not_observed} =
             ChapterReadEvidence.bind_target_segments(
               request,
               "candidate-b",
               [second.segment_id],
               :pending
             )

    assert {:error, :not_observed} =
             ChapterReadEvidence.bind_target_segments(
               request,
               "candidate-a",
               ["unknown"],
               :pending
             )
  end

  @tag :r05_exploration
  test "候选正文逐页保持原字节和来源，目录不能冒充全文或改变采纳状态" do
    {:ok, work} = WorkService.create(%{title: "候选全文"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)
    body = "\r\n" <> String.duplicate("雨👩🏽‍🚀é", 2_300) <> "候选最后一页独有句"
    artifact_ref = "candidate-full-text"

    entry = %{
      artifact_id: artifact_ref,
      artifact_type: "world_setting",
      adoption_status: "TENTATIVE",
      source_tool_result_ref: "tool-result:original-candidate",
      payload: %{items: [%{title: "只读比较材料", body: body}]}
    }

    record_candidate(work.id, session.id, "candidate-source-turn", entry)
    before_state = NovelPersistence.WorkSessionRepo.adoption_state(work.id, session.id)

    assert {:ok, directory} = ExplorationService.run(work.id, "session_adoptions", "", session.id)
    refute directory.summary =~ String.slice(body, 0, 20)
    refute directory.summary =~ "body_preview"
    assert directory.coverage.kind == "directory"

    pages =
      for offset <- [0, 6_000] do
        assert {:ok, page} =
                 ExplorationService.run(
                   work.id,
                   "session_adoptions",
                   Jason.encode!(%{artifact_ref: artifact_ref, offset: offset}),
                   session.id
                 )

        assert page.refs == [artifact_ref]
        assert page.versions == %{}
        assert page.coverage.artifact_ref == artifact_ref
        assert page.coverage.work_id == work.id
        assert page.coverage.session_id == session.id
        assert page.coverage.summary.offset == offset
        assert page.coverage.summary.total_graphemes == String.length(body)
        assert page.coverage.summary.offset_unit == "unicode_grapheme"
        assert page.facts.artifact.status == "TENTATIVE"
        assert page.facts.artifact.source_turn_ref == "candidate-source-turn"
        assert page.facts.artifact.content_source_ref == "tool-result:original-candidate"
        page
      end

    assert Enum.map_join(pages, & &1.summary) == body
    assert hd(pages).next_offset == 6_000
    assert List.last(pages).next_offset == nil
    assert Enum.all?(pages, &(&1.outcome == :partial))
    assert ExplorationService.observation_metadata(hd(pages)).coverage == hd(pages).coverage
    assert NovelPersistence.WorkSessionRepo.adoption_state(work.id, session.id) == before_state

    assert {:error, :adoption_offset_out_of_range} =
             ExplorationService.run(
               work.id,
               "session_adoptions",
               Jason.encode!(%{artifact_ref: artifact_ref, offset: String.length(body) + 1}),
               session.id
             )

    {:ok, other_session} = NovelPersistence.WorkSessionRepo.create_active(%{work_id: work.id})

    assert {:error, :adoption_not_found} =
             ExplorationService.run(
               work.id,
               "session_adoptions",
               Jason.encode!(%{artifact_ref: artifact_ref, offset: 0}),
               other_session.id
             )
  end

  test "候选资格按真实会话与状态核定，处置后旧目录和详情不再有效" do
    {:ok, work} = WorkService.create(%{title: "候选资格"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    pending = %{
      artifact_id: "qualification-candidate",
      artifact_type: "world_setting",
      adoption_status: "TENTATIVE",
      payload: %{content: "真实待采纳内容"}
    }

    record_candidate(work.id, session.id, "qualification-turn", pending, :pending)

    read = fn query, id ->
      assert {:ok, raw} = ExplorationService.run(work.id, "session_adoptions", query, session.id)

      NovelCommon.RequestIR.observation_block(
        "actual-read",
        ExplorationService.request_observation(
          Map.put(raw, :observation_ref, "observation:" <> id)
        )
      )
    end

    directory = read.("", "directory")
    detail_query = ~s({"artifact_ref":"qualification-candidate","offset":0})
    detail = read.(detail_query, "detail")

    assert ObservationQualification.coverage(work.id, [directory, detail], session.id) == %{
             "observation:directory" => %{"status" => "complete"},
             "observation:detail" => %{"status" => "complete"}
           }

    assert ObservationQualification.coverage(
             work.id,
             [directory, detail],
             Ecto.UUID.generate()
           ) == %{
             "observation:directory" => %{"status" => "stale"},
             "observation:detail" => %{"status" => "stale"}
           }

    record_candidate(
      work.id,
      session.id,
      "qualification-resolved",
      %{pending | adoption_status: "ACCEPTED"},
      :resolved
    )

    fresh = read.(detail_query, "detail-new")
    assert fresh.content["facts"]["artifact"]["status"] == "ACCEPTED"

    assert ObservationQualification.coverage(
             work.id,
             [directory, detail, fresh],
             session.id
           ) == %{
             "observation:directory" => %{"status" => "stale"},
             "observation:detail" => %{"status" => "stale"},
             "observation:detail-new" => %{"status" => "complete"}
           }

    assert detail.content["facts"]["artifact"]["status"] == "TENTATIVE"
  end

  @tag :r05_exploration
  test "候选已处置内容保持真实状态，陌生坐标和混合查询不能取得正文" do
    {:ok, work} = WorkService.create(%{title: "候选状态"})
    {:ok, session} = NovelPersistence.WorkSessionRepo.ensure_active_for_work(work.id)

    entry = %{
      artifact_id: "accepted-candidate",
      artifact_type: "world_setting",
      adoption_status: "ACCEPTED",
      payload: %{content: "已处置候选的原内容"}
    }

    record_candidate(work.id, session.id, "resolved-turn", entry, :resolved)

    assert {:ok, page} =
             ExplorationService.run(
               work.id,
               "session_adoptions",
               ~s({"artifact_ref":"accepted-candidate","offset":0}),
               session.id
             )

    assert page.summary == "已处置候选的原内容"
    assert page.facts.artifact.status == "ACCEPTED"
    assert page.coverage.kind == "detail"
    assert page.next_offset == nil

    for query <- [
          ~s({"artifact_ref":"accepted-candidate","query":"","offset":0}),
          ~s({"artifact_ref":"accepted-candidate","offset":0,"session_id":"elsewhere"}),
          ~s({"artifact_ref":"accepted-candidate","offset":-1}),
          ~s({"query":"","offset":0,"work_id":"elsewhere"})
        ] do
      assert {:error, :invalid_adoption_query} =
               ExplorationService.run(work.id, "session_adoptions", query, session.id)
    end

    assert {:error, :adoption_not_found} =
             ExplorationService.run(
               work.id,
               "session_adoptions",
               ~s({"artifact_ref":"not-in-this-session","offset":0}),
               session.id
             )

    assert {:error, :adoption_offset_out_of_range} =
             ExplorationService.run(
               work.id,
               "session_adoptions",
               ~s({"query":"","offset":2}),
               session.id
             )
  end

  @tag :r05_exploration
  test "候选目录与详情只承认各自同源精确下一页" do
    directory = %{tool: "session_adoptions", kind: "directory", query: "雨夜", next_offset: 3}

    detail = %{
      tool: "session_adoptions",
      kind: "detail",
      artifact_ref: "candidate-a",
      next_offset: 6_000
    }

    assert ExplorationPolicy.continuation_request?(
             "session_adoptions",
             ~s({"query":"雨夜","offset":3}),
             directory
           )

    assert ExplorationPolicy.continuation_request?(
             "session_adoptions",
             ~s({"artifact_ref":"candidate-a","offset":6000}),
             detail
           )

    for query <- [
          ~s({"query":"另一组","offset":3}),
          ~s({"query":"雨夜","offset":6}),
          ~s({"artifact_ref":"candidate-a","offset":3})
        ] do
      refute ExplorationPolicy.continuation_request?("session_adoptions", query, directory)
    end

    for query <- [
          ~s({"artifact_ref":"candidate-b","offset":6000}),
          ~s({"artifact_ref":"candidate-a","offset":6001}),
          ~s({"query":"candidate-a","offset":6000})
        ] do
      refute ExplorationPolicy.continuation_request?("session_adoptions", query, detail)
    end

    refute ExplorationPolicy.continuation_request?(
             "archive_read",
             ~s({"artifact_ref":"candidate-a","offset":6000}),
             detail
           )

    refute ExplorationPolicy.continuation_request?(
             "session_adoptions",
             ~s({"artifact_ref":"candidate-a","offset":6000}),
             %{detail | next_offset: nil}
           )
  end

  defp record_candidate(work_id, session_id, turn_id, entry, state \\ :pending) do
    adoption_state = %{pending: [], resolved: []} |> Map.put(state, [entry])

    {:ok, _} =
      NovelPersistence.MemoryLog.record(%{
        workspace_id: work_id,
        session_id: session_id,
        role: "assistant",
        turn_id: turn_id,
        content: %{
          text: "候选已产生",
          turn_result: %{turn_id: turn_id, adoption_state: adoption_state}
        }
      })
  end
end
