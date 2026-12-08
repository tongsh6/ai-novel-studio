defmodule NovelApplication.AdoptionServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub

  alias NovelApplication.{
    AdoptionService,
    AuthoringAgent,
    ReadingProjectionService,
    WorkService
  }

  alias NovelPersistence.{ChapterSummaryRepo, Repo}

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    prev_provider = Application.get_env(:novel_agent, :provider)
    prev_sync = Application.get_env(:novel_application, :sync_chapter_summary_maintenance)
    Application.put_env(:novel_agent, :provider, default: :stub)
    Application.put_env(:novel_application, :sync_chapter_summary_maintenance, true)
    Stub.clear_handler()

    on_exit(fn ->
      Stub.clear_handler()
      if prev_provider, do: Application.put_env(:novel_agent, :provider, prev_provider)
      Application.put_env(:novel_application, :sync_chapter_summary_maintenance, prev_sync)
      Sandbox.stop_owner(pid)
    end)

    {:ok, work} = WorkService.create(%{title: "采纳门禁验证"})
    {:ok, _} = AuthoringAgent.subscribe(work.id)
    %{work: work}
  end

  test "accept adopts prose atomically, triggers chapter summary, and is idempotent", %{
    work: work
  } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-prose-1",
                 name: "propose_prose",
                 arguments: %{
                   "mode" => "create",
                   "chapter_seq" => 1,
                   "chapter_title" => "初入雾港",
                   "body" => "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。"
                 }
               }
             ]
           }}

        2 ->
          {:ok, %{content: "请审阅第一章正文候选。", tool_calls: []}}

        _ ->
          {:ok, %{content: "陆沉在浓雾中提灯前往码头钟楼。", tool_calls: []}}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "写第一章"})
    [pending] = turn.turn_result["adoption_state"]["pending"]
    art_id = pending["artifact_id"]

    assert {:error, :artifact_not_found} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:missing",
               "target_ref" => "missing",
               "source_turn_ref" => turn.turn_id
             })

    assert {:error, :adoption_source_changed} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:#{art_id}",
               "target_ref" => art_id,
               "source_turn_ref" => "another-discussion"
             })

    assert {:error, :adoption_action_unavailable} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "not-offered",
               "target_ref" => art_id,
               "source_turn_ref" => turn.turn_id
             })

    assert {:ok, receipt} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:#{art_id}",
               "target_ref" => art_id,
               "source_turn_ref" => turn.turn_id
             })

    assert receipt.action_status == "adopted"
    assert receipt.duplicate == false
    chapter_id = receipt.effect.chapter_id

    assert {:ok, %{content: "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。"}} =
             ReadingProjectionService.chapter_content(chapter_id, work.id)

    summary = ChapterSummaryRepo.current_accepted(work.id, chapter_id)
    assert summary != nil
    assert summary.summary_text =~ "陆沉"

    # 幂等重放
    assert {:ok, replay} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:#{art_id}",
               "target_ref" => art_id,
               "source_turn_ref" => turn.turn_id
             })

    assert replay.action_status == "already_resolved"
    assert replay.duplicate == true
    Agent.stop(step_counter)
  end

  test "edit_then_accept saves author edited content and discard writes nothing to canon", %{
    work: work
  } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-p1",
                 name: "propose_prose",
                 arguments: %{
                   "mode" => "create",
                   "chapter_seq" => 1,
                   "chapter_title" => "雨夜",
                   "body" => "AI 原稿。"
                 }
               },
               %{
                 id: "call-c1",
                 name: "propose_character",
                 arguments: %{"name" => "舍弃角色", "summary" => "不会入库"}
               }
             ]
           }}

        2 ->
          {:ok, %{content: "已生成两项候选。", tool_calls: []}}

        _ ->
          {:ok, %{content: "作者精修后的章节摘要。", tool_calls: []}}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "起草并建人物"})
    [prose_art, char_art] = turn.turn_result["adoption_state"]["pending"]

    assert {:ok, edited} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "edit_then_accept",
               "action_id" => "edit_then_accept:#{prose_art["artifact_id"]}",
               "target_ref" => prose_art["artifact_id"],
               "source_turn_ref" => turn.turn_id,
               "payload" => %{"edited_content" => "作者亲手改写的定稿正文。"}
             })

    assert {:ok, %{content: "作者亲手改写的定稿正文。"}} =
             ReadingProjectionService.chapter_content(edited.effect.chapter_id, work.id)

    assert {:ok, discarded} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "discard",
               "action_id" => "discard:#{char_art["artifact_id"]}",
               "target_ref" => char_art["artifact_id"],
               "source_turn_ref" => turn.turn_id
             })

    assert discarded.action_status == "discarded"
    assert NovelApplication.WorkArchiveService.characters(work.id) == []

    facts =
      NovelPersistence.InteractionRepo.committed_adoption_decisions(
        work.id,
        turn.session_id,
        [],
        []
      )

    by_status = Map.new(facts, &{&1["adoption_status"], &1})
    assert map_size(by_status) == 2
    edited_fact = by_status["EDITED_ACCEPTED"]
    assert edited_fact["edited_content"] == "作者亲手改写的定稿正文。"
    assert edited_fact["adopted_effect"]["chapter_id"] == edited.effect.chapter_id
    refute Map.has_key?(edited_fact["adopted_effect"], "prose_text")
    assert by_status["DISCARDED"]["adopted_effect"] == nil

    # Actual later provider preparation consumes the committed decisions,
    # not a new model inference about the original proposal.
    Stub.set_handler(fn request ->
      supplied =
        for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => decisions}}]} <-
              request.messages,
            decision <- decisions,
            do: decision

      assert MapSet.new(supplied) == MapSet.new(facts)
      {:ok, %{content: "已按你的决定继续讨论。", tool_calls: []}}
    end)

    assert {:ok, _} =
             run_turn(%{work_id: work.id, session_id: turn.session_id, text: "继续讨论刚才的决定。"})

    Agent.stop(step_counter)
  end

  defp run_turn(params) do
    assert {:ok, started} = AuthoringAgent.start_turn(params)
    turn_id = started.turn_id
    assert_receive {:turn_result, %{"turn_id" => ^turn_id} = result}, 5_000
    {:ok, Map.put(started, :turn_result, result)}
  end
end
