defmodule NovelPersistence.AdoptionRepositoryTest do
  use NovelPersistence.DataCase, async: false

  alias NovelFoundation.Enums.AdoptionStatus

  alias NovelPersistence.{
    AdoptionRepository,
    AuthoringSessionLog,
    ReadingProjectionRepo,
    WorkArchiveRepo,
    WorkRepo
  }

  test "adopts outline, prose (with supersede on replace), character, world_setting, and work_profile atomically" do
    {:ok, work} = WorkRepo.create(%{title: "旧书名"})

    assert {:ok, %{kind: :work_profile, title: "星海孤舟"}} =
             AdoptionRepository.adopt(work.id, %{
               artifact_type: "work_profile",
               payload: %{"title" => "星海孤舟", "genre" => "科幻", "premise" => "孤舟求生"}
             })

    assert WorkArchiveRepo.profile(work.id).title == "星海孤舟"

    assert {:ok, %{kind: :outline, chapter_ids: [ch1_id, _ch2_id]}} =
             AdoptionRepository.adopt(work.id, %{
               artifact_type: "outline",
               payload: %{
                 "volume_title" => "第一卷·启航",
                 "chapters" => [
                   %{"seq" => 1, "title" => "失压舱", "summary" => "警报拉响"},
                   %{"seq" => 2, "title" => "暗流", "summary" => "发现内鬼"}
                 ]
               }
             })

    assert {:ok, %{kind: :prose, chapter_id: ^ch1_id}} =
             AdoptionRepository.adopt(work.id, %{
               artifact_type: "prose_fragment",
               payload: %{"chapter_id" => ch1_id, "body" => "第一版正文。"}
             })

    assert {:ok, %{content: "第一版正文。"}} = ReadingProjectionRepo.chapter_content(ch1_id, work.id)

    assert {:ok, %{kind: :prose}} =
             AdoptionRepository.adopt(work.id, %{
               artifact_type: "prose_fragment",
               payload: %{"chapter_id" => ch1_id, "body" => "修订后正文。", "mode" => "replace"}
             })

    assert {:ok, %{content: "修订后正文。"}} = ReadingProjectionRepo.chapter_content(ch1_id, work.id)

    assert {:ok, %{kind: :character, name: "林舟"}} =
             AdoptionRepository.adopt(work.id, %{
               artifact_type: "character_seed",
               payload: %{
                 "name" => "林舟",
                 "role" => "轮机长",
                 "narrative_role" => "PROTAGONIST",
                 "summary" => "冷静寡言"
               }
             })

    assert [%{name: "林舟", narrative_role: "PROTAGONIST"}] = WorkArchiveRepo.characters(work.id)

    assert {:ok, %{kind: :world_setting}} =
             AdoptionRepository.adopt(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "title" => "跃迁代价",
                 "content" => "每次跃迁消耗一年记忆",
                 "category" => "world_rule"
               }
             })

    assert [%{content: "每次跃迁消耗一年记忆"}] = WorkArchiveRepo.rules(work.id)

    assert AdoptionRepository.adopt(work.id, %{
             artifact_type: "prose_fragment",
             payload: %{"body" => "  "}
           }) ==
             {:error, :empty_prose}

    assert AdoptionStatus.accepted() == "ACCEPTED"
  end

  test "authoring session log appends canonical messages in session order" do
    {:ok, work} = WorkRepo.create(%{title: "历史测试"})
    session_id = Ecto.UUID.generate()

    assert {:ok, 2} =
             AuthoringSessionLog.append_messages(
               %{work_id: work.id, session_id: session_id, run_id: "run-1"},
               [
                 %{role: "user", provenance: "author", blocks: [%{type: "text", text: "你好"}]},
                 %{role: "assistant", provenance: "model", blocks: [%{type: "text", text: "收到"}]}
               ],
               %{status: "completed"}
             )

    msgs = AuthoringSessionLog.fetch_session_messages(work.id, session_id)
    assert Enum.map(msgs, & &1["role"]) == ["user", "assistant"]
    assert AuthoringSessionLog.fetch_segment("run-1").message_count == 2
  end
end
