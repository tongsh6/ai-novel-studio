defmodule NovelApplication.AuthoringAgentTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub

  alias NovelApplication.{
    AuthoringAgent,
    ReadingProjectionService,
    WorkArchiveService,
    WorkService
  }

  alias NovelPersistence.{AdoptionRepository, Repo}

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    prev_provider = Application.get_env(:novel_agent, :provider)
    Application.put_env(:novel_agent, :provider, default: :stub)
    Stub.clear_handler()

    on_exit(fn ->
      Stub.clear_handler()
      if prev_provider, do: Application.put_env(:novel_agent, :provider, prev_provider)
      Sandbox.stop_owner(pid)
    end)

    {:ok, work} = WorkService.create(%{title: "青冥纪", genre: "仙侠"})
    %{work: work}
  end

  test "completes plain conversation turn and persists canonical history", %{work: work} do
    Stub.set_handler(fn _ir ->
      {:ok, %{content: "我们可以先定下主角的处境。", tool_calls: []}}
    end)

    assert {:ok, res} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               text: "帮我构思开篇",
               sync: true
             })

    assert res.turn_result["status"] == "completed"
    assert res.turn_result["assistant_message"]["text"] == "我们可以先定下主角的处境。"
    assert res.turn_result["adoption_state"]["pending"] == []
  end

  test "executes native read_archive & propose_prose loop while enforcing tentative-first gate",
       %{
         work: work
       } do
    {:ok, other_work} = WorkService.create(%{title: "隔壁作品"})

    {:ok, _} =
      AdoptionRepository.adopt(other_work.id, %{
        artifact_type: "character_seed",
        payload: %{"name" => "他作机密人物", "summary" => "不可跨作品读取"}
      })

    {:ok, _} =
      AdoptionRepository.adopt(work.id, %{
        artifact_type: "character_seed",
        payload: %{"name" => "沈砚", "role" => "账房学徒", "summary" => "熟知旧账"}
      })

    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "call-read-1", name: "read_archive", arguments: %{"facet" => "characters"}}
             ]
           }}

        2 ->
          encoded = Jason.encode!(ir.messages)
          assert encoded =~ "沈砚"
          refute encoded =~ "他作机密人物"

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-propose-1",
                 name: "propose_prose",
                 arguments: %{
                   "chapter_seq" => 1,
                   "chapter_title" => "寒夜清账",
                   "body" => "沈砚拨开油灯灯芯，在旧账册夹缝里摸到一张残页。"
                 }
               }
             ]
           }}

        _ ->
          {:ok, %{content: "已为你起草第一章候选正文，请决定是否采纳。", tool_calls: []}}
      end
    end)

    assert {:ok, res} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               text: "结合已有角色写第一章开头",
               sync: true
             })

    Agent.stop(step_counter)

    tr = res.turn_result
    assert tr["status"] == "completed"
    assert [pending] = tr["adoption_state"]["pending"]
    assert pending["artifact_type"] == "prose_fragment"
    assert pending["adoption_status"] == "TENTATIVE"
    assert length(tr["available_actions"]) == 3

    # 严格不变量：未采纳前权威章节表为零
    assert ReadingProjectionService.chapter_directory(work.id) == []
    assert WorkArchiveService.stats(work.id).words_total == 0
  end

  test "pauses on ask_author and resumes when author answers", %{work: work} do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-ask-1",
                 name: "ask_author",
                 arguments: %{
                   "question" => "第一章希望以什么基调切入？",
                   "options" => [
                     %{"label" => "冷峻悬疑", "value" => "冷峻悬疑"},
                     %{"label" => "轻松市井", "value" => "轻松市井"}
                   ]
                 }
               }
             ]
           }}

        _ ->
          assert Jason.encode!(ir.messages) =~ "冷峻悬疑"
          {:ok, %{content: "明白，接下来按冷峻悬疑基调推进。", tool_calls: []}}
      end
    end)

    {:ok, _} = AuthoringAgent.subscribe(work.id)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "准备开篇"})

    assert_receive {:turn_result, %{"status" => "awaiting_author", "author_question" => q}}, 2_000
    assert q["question"] == "第一章希望以什么基调切入？"
    assert length(q["options"]) == 2

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, %{text: "冷峻悬疑"})

    assert_receive {:turn_result,
                    %{"status" => "completed", "assistant_message" => %{"text" => text}}},
                   2_000

    assert text =~ "冷峻悬疑"
    Agent.stop(step_counter)
  end

  test "compacts older tool exchanges into explicit checkpoint", %{work: work} do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      if step == 1 do
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "call-compact-1", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      else
        {:ok, %{content: "完成。", tool_calls: []}}
      end
    end)

    assert {:ok, res} = AuthoringAgent.start_turn(%{work_id: work.id, text: "查一下概况", sync: true})
    Agent.stop(step_counter)

    # 追加后续轮次使较早工具交换超出保留窗口
    Stub.set_handler(fn _ir -> {:ok, %{content: "继续。", tool_calls: []}} end)

    for i <- 1..3 do
      {:ok, _} =
        AuthoringAgent.start_turn(%{
          work_id: work.id,
          session_id: res.session_id,
          text: "后续问题 #{i}",
          sync: true
        })
    end

    assert {:ok, %{compacted: true, added_checkpoints: 1}} =
             AuthoringAgent.compact_session(work.id, res.session_id)
  end
end
