defmodule NovelApplication.WorkProfileEditTest do
  use ExUnit.Case, async: false
  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{AdoptionService, WorkArchiveService, WorkService, WorkSessionService}
  alias NovelPersistence.{Repo, CreativeMaterialRepo}
  alias NovelDomain.WorkProfile
  alias NovelPersistence.WorkReviewQueue, as: Queue
  alias NovelApplication.WorkReview

  @cover "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII="
  setup do
    owner = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(owner) end)
    {:ok, work} = WorkService.create(%{title: "渡口", genre: "悬疑"})
    {:ok, session} = WorkSessionService.ensure_active(work.id)
    %{work: work.id, session: session.id}
  end

  defp edit(%{work: w, session: s}, fields, id) do
    [action] = WorkArchiveService.overview(w, s).available_actions
    Map.merge(action, %{"submission_id" => id, "fields" => fields})
  end

  defp save(%{work: w, session: s}, action), do: AdoptionService.handle_action(w, s, action)

  test "作者直接保存只作用于差异，旧窗口和重试都不能覆盖后来的内容", %{work: w, session: s} = env do
    initial = WorkArchiveService.overview(w, s)
    assert is_nil(initial.last_created_at)

    first =
      edit(
        env,
        %{
          "title" => "北岸",
          "synopsis" => "第一行。\n第二行。",
          "planned_volumes" => 2,
          "style_summary" => "少用形容词",
          "tags" => "渡口、旧案"
        },
        "a"
      )

    stale = edit(env, %{"genre" => "推理"}, "b")

    assert {:ok, %{action_status: "profile_saved", duplicate: false, receipt_id: receipt}} =
             save(env, first)

    updated = WorkArchiveService.overview(w, s)

    assert updated.revision == initial.revision + 1 and updated.title == "北岸" and
             updated.genre == "悬疑"

    assert updated.planned_volumes == 2 and updated.synopsis == "第一行。\n第二行。"
    assert updated.status == initial.status
    assert updated.last_created_at
    assert {:ok, _} = WorkService.mark_opened(w)
    assert updated.last_created_at == WorkArchiveService.overview(w, s).last_created_at
    assert {:error, :revision_conflict} = save(env, stale)
    assert {:ok, _} = save(env, edit(env, %{"synopsis" => nil}, "c"))
    assert {:ok, %{duplicate: true, receipt_id: ^receipt}} = save(env, first)

    assert {:error, :submission_conflict} =
             save(env, Map.put(first, "fields", %{"genre" => "散文"}))

    assert is_nil(WorkArchiveService.overview(w, s).synopsis)
    assert {:ok, %{facts: [%{"data" => data}]}} = WorkArchiveService.read(w, "profile")
    assert data["style_summary"] == "少用形容词" and data["tags"] == "渡口、旧案"
    assert {:ok, view} = WorkSessionService.show(w, s)

    assert Enum.filter(view.deliveries, & &1["pending"]) == [] and
             view.transcript == []
  end

  test "封面、署名、创作状态只在作者侧生效，不能改变已有文学材料版本", %{work: w, session: s} = env do
    version = fn -> CreativeMaterialRepo.version("profile", WorkArchiveService.profile(w)) end
    before = version.()
    attrs = %{"pen_name" => "南岸", "writing_status" => "修订中", "cover" => @cover}
    assert {:ok, _} = save(env, edit(env, attrs, "cover"))

    assert %{pen_name: "南岸", writing_status: "修订中", has_cover: true} =
             WorkArchiveService.overview(w, s)

    assert WorkArchiveService.cover(w) == @cover
    assert version.() == before
    assert {:ok, %{facts: [%{"data" => data}]}} = WorkArchiveService.read(w, "profile")
    refute Enum.any?(Map.keys(attrs), &Map.has_key?(data, &1))

    for key <- Map.keys(attrs),
        do:
          assert(
            {:error, :invalid_work_profile} == WorkProfile.changes(%{key => attrs[key]}, :model)
          )

    assert {:ok, _} = save(env, edit(env, %{"cover" => nil}, "clear"))
    assert is_nil(WorkArchiveService.cover(w))
    assert {:ok, _} = save(env, edit(env, %{"theme" => "遗忘"}, "theme"))
    refute version.() == before
  end

  test "新署名不影响待选规划，作者改了规划后不能静默采纳旧版", %{work: w, session: s} = env do
    alias NovelAgent.Provider.Stub
    alias NovelApplication.AuthoringAgent
    alias NovelPersistence.AdoptionRepository
    {:ok, _} = AuthoringAgent.subscribe(w)
    on_exit(fn -> Stub.clear_handler() end)

    Stub.set_handler(fn request ->
      if "plan" in NovelCommon.RequestIR.call_ids(request.messages) do
        {:ok, %{content: "请核对规划。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "plan",
               name: "propose_work_profile",
               arguments: %{
                 "planned_volumes" => 2,
                 "synopsis" => "关于一场大雨的故事。",
                 "request_confirmation" => false
               }
             }
           ]
         }}
      end
    end)

    assert {:ok, _} = AuthoringAgent.start_turn(%{work_id: w, text: "拟一份两卷规划与简介。"})
    assert_receive {:turn_result, %{"status" => "completed"}}, 5000

    actions = fn ->
      [pending] =
        Enum.filter(
          AdoptionRepository.delivery_history(w).deliveries,
          & &1["pending"]
        )

      pending["eligible_effects"]
    end

    accept = Enum.find(actions.(), &(&1["action_type"] == "accept"))
    assert accept
    assert {:ok, _} = save(env, edit(env, %{"pen_name" => "南岸"}, "author"))
    assert accept in actions.()
    assert {:ok, _} = save(env, edit(env, %{"planned_volumes" => 3}, "plan"))

    assert [%{"discussion_reason" => "work_profile_review_required"}] =
             Enum.filter(AdoptionRepository.delivery_history(w).deliveries, & &1["pending"])

    assert Enum.map(actions.(), & &1["action_type"]) == ["discard"]
    assert {:error, :adoption_action_unavailable} = AdoptionService.handle_action(w, s, accept)
    assert %{planned_volumes: 3, synopsis: nil} = WorkArchiveService.profile(w)
  end

  test "改动和队列一起提交。回滚、重传不增加工作，失去领取权的结果不能覆盖后来修改", %{work: w} = env do
    action = edit(env, %{"style_summary" => "雨声里少说话"}, "rain")

    assert {:error, :cancelled} =
             Repo.transaction(fn ->
               assert {:ok, _} = save(env, action)
               assert %{work_id: ^w} = Queue.claim(100)
               Repo.rollback(:cancelled)
             end)

    assert Queue.claim(100) == nil
    assert {:ok, _} = save(env, action)
    assert {:ok, %{duplicate: true}} = save(env, action)
    assert {:ok, _} = save(env, edit(env, %{"pen_name" => "江南"}, "author-only"))
    now = System.system_time(:millisecond)
    first = Queue.claim(now)
    assert [%{kind: :profile}] = first.jobs
    assert {:ok, _} = save(env, edit(env, %{"style_summary" => "隔着雨声说话"}, "later"))
    assert Queue.claim(now + 1) == nil
    assert Queue.next_time(now + 1) == first.expires_at
    assert Queue.owned?(first)
    next = Queue.claim(first.expires_at + 1)
    assert length(next.jobs) == 2
    refute Queue.owned?(first)
    assert {:error, :lease_lost} = Queue.finish(first, fn -> flunk("旧任务已失效") end)
    assert {:ok, :finished} = Queue.finish(next, fn -> :finished end)
    assert Queue.claim(next.expires_at + 1) == nil
    assert %{style_summary: "隔着雨声说话"} = WorkArchiveService.profile(w)
  end

  test "作者分次亲自保存了整份规划，系统只核对已实现的效果，不重复写入或冒充作者", %{work: w, session: s} = env do
    alias NovelAgent.Provider.Stub
    alias NovelApplication.AuthoringAgent
    {:ok, _} = AuthoringAgent.subscribe(w)
    on_exit(fn -> Stub.clear_handler() end)

    Stub.set_handler(fn req ->
      if "plan" in NovelCommon.RequestIR.call_ids(req.messages) do
        {:ok, %{content: "供你选择。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "plan",
               name: "propose_work_profile",
               arguments: %{
                 "planned_volumes" => 2,
                 "synopsis" => "雨落南岸。",
                 "request_confirmation" => false
               }
             }
           ]
         }}
      end
    end)

    {:ok, _} = AuthoringAgent.start_turn(%{work_id: w, text: "给我一份规划参考。"})
    assert_receive {:turn_result, %{"status" => "completed"}}, 5000
    assert {:ok, _} = save(env, edit(env, %{"planned_volumes" => 2}, "volumes"))
    batch = Queue.claim()
    assert [%{kind: :profile}] = batch.jobs
    assert {:ok, _} = WorkReview.run(batch)
    assert {:ok, %{deliveries: [partial]}} = WorkSessionService.show(w, s)
    assert partial["pending"]
    refute get_in(partial, ["adopted_effect", "fulfilled_by"])
    assert partial["payload"]["synopsis"] == "雨落南岸。"
    ref = "artifact:" <> partial["artifact_id"]
    context = %{work_id: w, session_id: s, turn_id: "fulfillment-read"}

    assert {:ok, original} =
             NovelPersistence.AdoptionRepository.delivery_original(w, partial["artifact_id"])

    assert {:ok, %{status: "ok", content: %{"decision_state" => "pending"} = pending}} =
             NovelApplication.AgentTools.structured_delivery_observation(
               original,
               %{},
               nil,
               "partial"
             )

    assert pending["artifact_ref"] == ref

    refute Map.has_key?(pending, "fulfilled_by")

    {:ok, %{receipt_id: receipt}} = save(env, edit(env, %{"synopsis" => "雨落南岸。"}, "title"))
    before = WorkArchiveService.overview(w, s)
    assert {:ok, _} = WorkReview.run(Queue.claim())
    assert {:ok, view} = WorkSessionService.show(w, s)

    assert [
             %{
               "outcome" => "accepted",
               "pending" => false,
               "adopted_effect" => %{"fulfilled_by" => ^receipt}
             }
           ] = Enum.filter(view.deliveries, &(not &1["pending"]))

    assert [%{"artifact_id" => id, "payload" => payload}] = view.deliveries
    assert id == partial["artifact_id"] and payload == partial["payload"]

    assert {:ok, original} =
             NovelPersistence.AdoptionRepository.delivery_original(w, partial["artifact_id"])

    assert {:ok, %{status: "ok"} = read} =
             NovelApplication.AgentTools.structured_delivery_observation(
               original,
               %{},
               nil,
               "fulfilled"
             )

    assert read.content["decision_state"] == "fulfilled_elsewhere"
    assert read.content["fulfilled_by"] == receipt
    assert read.content["summary"] =~ "不是作者采用此稿"
    assert [%{"data" => original_data}] = read.content["facts"]
    assert original_data["decision_state"] == "fulfilled_elsewhere"
    refute Map.has_key?(original_data, "outcome")

    assert {:ok, %{status: "ok"} = history} =
             NovelApplication.DeliveryRead.history_observation(
               original,
               "result",
               0,
               "historical-result"
             )

    assert [
             %{
               "data" => %{
                 "decision_state" => "fulfilled_elsewhere",
                 "adopted_version" => %{"kind" => "fulfilled_elsewhere", "source" => ^receipt}
               }
             }
           ] = history.content["facts"]

    assert history.source_refs == [] and NovelApplication.MaterialSource.key(history) == nil
    refute Jason.encode!(history.content) =~ "雨落南岸。"

    assert %{
             observation: %{
               status: "ok",
               content: %{
                 "facts" => [%{"data" => %{"planned_volumes" => 2, "synopsis" => "雨落南岸。"}}]
               }
             }
           } =
             NovelApplication.AgentTools.execute(
               "read_archive",
               %{"facet" => "profile"},
               "current-profile",
               context
             )

    assert NovelApplication.MaterialSource.key(read) == nil
    assert WorkArchiveService.overview(w, s) == before
    refute Queue.claim()

    # An ordinary follow-up in the original conversation must receive the
    # fulfillment's actual origin, not a fictitious selection of the old draft.
    parent = self()

    Stub.set_handler(fn request ->
      facts =
        for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => facts}}]} =
              message <-
              NovelCommon.RequestIR.supplied_messages(request),
            fact <- facts,
            fact["artifact_ref"] == ref,
            do: {message, fact}

      assert [{message, fact}] = facts
      assert fact["decision_state"] == "fulfilled_elsewhere"
      assert fact["summary"] =~ "作者直接保存"
      refute Map.has_key?(fact, "outcome")
      refute Map.has_key?(fact, "action_type")

      assert fact["fulfillment_source"] == %{
               "ref" => "interaction:" <> receipt,
               "material_kind" => "edit_work_profile"
             }

      assert Enum.any?(message.source_refs, &(&1.ref == "interaction:" <> receipt))
      assert Enum.any?(message.source_refs, &(&1.ref == "interaction:" <> fact["resolution_id"]))
      assert {:ok, wire} = NovelCommon.RequestIR.Projection.project(request, "chat_completions")
      assert Jason.encode!(wire) =~ "不是作者采用此稿"
      send(parent, :fulfilled_source_supplied)
      {:ok, %{content: "你亲自保存的资料已经实现这份稿的内容，不必再次采用。", tool_calls: []}}
    end)

    {:ok, _} =
      AuthoringAgent.start_turn(%{work_id: w, session_id: s, text: "我已经自己在概况填了资料，这份稿现在是什么情况？"})

    assert_receive :fulfilled_source_supplied, 5000
    assert_receive {:turn_result, %{"status" => "completed"}}, 5000
    assert WorkArchiveService.overview(w, s).revision == before.revision
    refute Queue.claim()
  end

  test "只读会话、跨书、非法字段与非法数值不写入", %{work: w, session: s} = env do
    initial = WorkArchiveService.overview(w, s)

    for bad <- [
          %{"status" => "ACCEPTED"},
          %{"target_length" => -1},
          %{"planned_volumes" => 1.2},
          %{"title" => " "},
          %{"cover" => "data:image/png;base64,AAAA"}
        ] do
      assert {:error, _} = save(env, edit(env, bad, "invalid"))
    end

    assert initial == WorkArchiveService.overview(w, s)
    old = edit(env, %{"genre" => "科幻"}, "stale")
    {:ok, another} = WorkService.create(%{title: "西山"})
    {:ok, other} = WorkSessionService.ensure_active(another.id)
    assert {:error, _} = AdoptionService.handle_action(another.id, other.id, old)
    {:ok, _} = WorkSessionService.create(w)
    assert WorkArchiveService.overview(w, s).available_actions == []
    assert {:error, :session_read_only} = save(env, old)
    assert WorkArchiveService.profile(w).genre == "悬疑"
  end
end
