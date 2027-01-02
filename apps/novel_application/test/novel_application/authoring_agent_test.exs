defmodule NovelApplication.AuthoringAgentTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub
  import Stub, only: [chapter_review: 1]

  alias NovelApplication.{
    AuthoringAgent,
    ReadingProjectionService,
    SessionHistory,
    WorkArchiveService,
    WorkService
  }

  alias NovelPersistence.{AuthoringSessionLog, Repo}

  import NovelPersistence.DataCase,
    only: [initial_prose_fixture: 3, initial_prose_args: 3]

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
    {:ok, _} = AuthoringAgent.subscribe(work.id)
    %{work: work}
  end

  defp adopt_fixture(work, artifact),
    do:
      NovelPersistence.DataCase.adopt_fixture(
        work,
        artifact,
        NovelApplication.AuthoringHooks.registration()
      )

  test "single character delivery opens one real question and applies the edited profile exactly once",
       %{work: work} do
    Stub.set_handler(fn _ir ->
      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             id: "single-character",
             name: "propose_new_character",
             arguments: %{
               "changes" => %{"name" => "陈九", "role" => "卖药人"},
               "proposal_note" => "来历暂时留白。",
               "used_materials" => [],
               "request_confirmation" => true,
               "after_answer" => "finish"
             }
           }
         ]
       }}
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "拟一下陈九的资料，先让我确认再入档。"})

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => question}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert WorkArchiveService.characters(work.id) == []
    assert ["artifact:" <> draft_id] = question["material_refs"]
    assert {:ok, draft} = NovelPersistence.AdoptionRepository.delivery_original(work.id, draft_id)
    assert draft["proposal_note"] == "来历暂时留白。"
    refute Map.has_key?(draft["payload"], "proposal_note")
    assert {:ok, page} = WorkArchiveService.delivery_detail_page(draft, 0)
    assert Enum.any?(page.facts, &(get_in(&1, ["data", "proposal_note"]) == "来历暂时留白。"))
    refute Map.has_key?(question, "confirmation_ref")
    accept = hd(question["options"])
    original = accept["candidate_effect"]

    assert {:error, :adoption_action_unavailable} =
             NovelApplication.AdoptionService.handle_action(work.id, started.session_id, original)

    edit = %{"name" => "陈时", "summary" => "走街串巷。"}

    input =
      Map.merge(reply_to(question, "single-author-confirm", accept["label"]), %{
        action_id: "choice:#{question["question_ref"]}:1",
        candidate_ref: accept["value"],
        profile_edit: %{
          "artifact_ref" => hd(question["material_refs"]),
          "source_turn_ref" => accept["candidate_effect"]["source_turn_ref"],
          "fields" => edit
        }
      })

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, input, scope)
    await_idle(scope)

    assert [%{name: "陈时", role: "卖药人", summary: "走街串巷。"} = person] =
             WorkArchiveService.characters(work.id)

    refute Map.has_key?(person, :proposal_note)

    assert {:ok, accepted} =
             NovelPersistence.AdoptionRepository.delivery_original(work.id, draft_id)

    assert accepted["proposal_note"] == draft["proposal_note"]
  end

  test "setting hand edit follows the bound question and the original content only", %{work: work} do
    Stub.set_handler(fn _ ->
      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             name: "propose_new_world_rule",
             id: "rule-edit",
             arguments: %{
               "title" => "渡口",
               "content" => "子夜后不得渡河。",
               "used_materials" => [],
               "request_confirmation" => true,
               "after_answer" => "finish"
             }
           }
         ]
       }}
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "拟一条渡口规矩，让我修改确认。"})

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "rules")
    [ref] = q["material_refs"]
    option = hd(q["options"])
    turn = option["candidate_effect"]["source_turn_ref"]
    edit = %{"artifact_ref" => ref, "source_turn_ref" => turn, "edited_content" => "钟响三下后不得渡河。"}

    answer =
      Map.merge(reply_to(q, "edit-setting", option["label"]), %{
        action_id: option["value"],
        candidate_ref: option["value"],
        content_edit: edit
      })

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               put_in(answer.content_edit["source_turn_ref"], "wrong"),
               scope
             )

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               put_in(answer.content_edit["edited_chapter_title"], "不允许改章名"),
               scope
             )

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "rules")

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, answer, scope)
    await_idle(scope)
    assert {:ok, %{facts: [%{"data" => rule}]}} = WorkArchiveService.read(work.id, "rules")
    assert rule["content"] == edit["edited_content"]
    assert rule["type"] == "WORLD_RULE"
  end

  test "submitting unchanged text from the editor confirms the original, not an invented edit", %{
    work: work
  } do
    body = "灯灭后不得开门。"

    Stub.set_handler(fn _ ->
      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             name: "propose_new_world_rule",
             id: "unchanged-rule",
             arguments: %{
               "title" => "灯火",
               "content" => body,
               "used_materials" => [],
               "request_confirmation" => true,
               "after_answer" => "finish"
             }
           }
         ]
       }}
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "拟一条灯火禁忌并问我。"})
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    [ref] = q["material_refs"]
    option = hd(q["options"])
    source = option["candidate_effect"]["source_turn_ref"]

    input =
      Map.merge(reply_to(q, "unchanged", option["label"]), %{
        action_id: option["value"],
        candidate_ref: option["value"],
        content_edit: %{
          "artifact_ref" => ref,
          "source_turn_ref" => source,
          "edited_content" => body
        }
      })

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, input, scope)
    await_idle(scope)

    assert [%{"outcome" => "accepted"}] =
             NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries

    assert {:ok, %{facts: [%{"data" => %{"content" => ^body}}]}} =
             WorkArchiveService.read(work.id, "rules")
  end

  test "原文交付真实覆盖人物修订、规则替换、局部正文及原件复用，不直接写入", %{work: work} do
    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "character_seed",
               payload: %{
                 "mode" => "create",
                 "name" => "阿禾",
                 "summary" => "住在渡口。",
                 "aliases" => ["小禾"],
                 "material_basis" => []
               }
             })

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "world_rule",
                 "title" => "渡口",
                 "content" => "每月停船。",
                 "tags" => ["旧规则"],
                 "material_basis" => []
               }
             })

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "style_rule",
                 "content" => "句子简洁。",
                 "material_basis" => []
               }
             })

    assert {:ok, %{"chapter_id" => chapter}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "初稿", "他过桥。\n她回头。"))

    turn = "exact-four"
    ref = "author_input:" <> turn
    text = "原字不改，给我看稿：阿禾小传：故乡在海边。规则：每月停船。另拟替换规则：每月初一停船。把她回头那句换成：她没有回头。"
    parent = self()

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)
      observations = NovelCommon.RequestIR.Observation.visible_observations(ir)

      targets =
        NovelApplication.VerbatimTarget.catalog(
          ir,
          Enum.filter(ir.tools, &(&1.name == "propose_prose")),
          SessionHistory.proposal_receipts(ir),
          nil
        )
        |> Map.values()

      call = fn id, args -> %{id: id, name: "propose_verbatim_content", arguments: args} end

      cond do
        "literal-repeat" in ids ->
          send(parent, {:literal_receipts, observations})
          {:ok, %{content: "原文稿已交给你看。", tool_calls: []}}

        "literal-char" in ids ->
          args =
            verbatim_args(
              ir,
              &Map.has_key?(&1.payload, "revision"),
              %{"summary" => %{"quote" => "故乡在海边。"}},
              ref
            )

          {:ok, %{content: "", tool_calls: [call.("literal-repeat", args)]}}

        "exact-chapter" in ids ->
          assert [
                   %{
                     optional: fields,
                     payload: %{"revision" => %{"source_ref" => "character:" <> _}}
                   }
                 ] = Enum.filter(targets, &Map.has_key?(&1.payload, "revision"))

          refute "aliases" in fields

          assert [%{required: ["content"], optional: []}] =
                   Enum.filter(targets, &Map.has_key?(&1.payload, "replacement"))

          assert MapSet.new(
                   Enum.map(
                     Enum.filter(targets, &(&1.payload["chapter_id"] == chapter)),
                     & &1.payload["mode"]
                   )
                 ) == MapSet.new(~w(append replace_scope replace_segments))

          assert [%{segments: [_ | _]}] =
                   Enum.filter(targets, &(&1.payload["mode"] == "replace_segments"))

          [%{"ref" => position}] =
            for observation <- observations,
                observation.call_id == "exact-chapter",
                segment <- observation.content["segments"],
                segment["text"] == "她回头。",
                do: segment

          person =
            verbatim_args(
              ir,
              &Map.has_key?(&1.payload, "revision"),
              %{"summary" => %{"quote" => "故乡在海边。"}},
              ref
            )

          rule =
            verbatim_args(
              ir,
              &Map.has_key?(&1.payload, "replacement"),
              %{"content" => %{"quote" => "每月初一停船。"}},
              ref
            )

          unchanged = put_in(rule, ["source_fields", "content"], %{"quote" => "每月停船。"})

          prose =
            verbatim_args(
              ir,
              &(&1.payload["mode"] == "replace_segments"),
              %{"items" => [%{"ref" => position, "body" => %{"quote" => "她没有回头。"}}]},
              ref
            )

          forbidden = put_in(person, ["source_fields", "aliases"], [%{"quote" => "阿禾"}])

          {:ok,
           %{
             content: "",
             tool_calls: [
               call.("literal-char", person),
               call.("literal-same-rule", unchanged),
               call.("literal-rule", rule),
               call.("literal-local", prose),
               call.("literal-bad-alias", forbidden)
             ]
           }}

        "exact-find" in ids ->
          [person] = Enum.find(observations, &(&1.call_id == "exact-find")).content["facts"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "exact-people",
                 name: "read_character_profile",
                 arguments: %{"character_ref" => person["ref"]}
               },
               %{id: "exact-rules", name: "read_world_rules", arguments: %{}},
               %{id: "exact-chapter", name: "read_chapter", arguments: %{"chapter_id" => chapter}}
             ]
           }}

        true ->
          refute Enum.any?(
                   targets,
                   &(Map.has_key?(&1.payload, "revision") or
                       Map.has_key?(&1.payload, "replacement"))
                 )

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "exact-find", name: "find_characters", arguments: %{"query" => "小禾"}}
             ]
           }}
      end
    end)

    assert {:ok, run} = run_turn(%{work_id: work.id, turn_id: turn, text: text})
    await_idle({work.id, run.session_id})
    assert_receive {:literal_receipts, observations}
    receipts = Map.new(observations, &{&1.call_id, &1.content})

    for key <- ~w(literal-char literal-rule literal-local) do
      assert receipts[key]["status"] == "delivered"
      assert receipts[key]["origin"] == "author_verbatim"
      assert receipts[key]["production_write_performed"] == false
    end

    assert receipts["literal-same-rule"]["status"] == "no_change"
    assert receipts["literal-bad-alias"]["status"] == "not_done"
    assert receipts["literal-repeat"]["status"] == "reused"
    assert receipts["literal-repeat"]["artifact_ref"] == receipts["literal-char"]["artifact_ref"]

    pending =
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert length(pending) == 3

    assert %{"payload" => %{"summary" => "故乡在海边。", "mode" => "revise"}} =
             Enum.find(pending, &(&1["artifact_type"] == "character_seed"))

    assert %{"payload" => %{"content" => "每月初一停船。", "title" => "渡口", "tags" => ["旧规则"]}} =
             Enum.find(pending, &(&1["artifact_type"] == "world_setting"))

    assert %{"payload" => %{"mode" => "replace_segments", "items" => [%{"body" => "她没有回头。"}]}} =
             Enum.find(pending, &(&1["artifact_type"] == "prose_fragment"))

    assert [%{summary: "住在渡口。", aliases: ["小禾"]}] = WorkArchiveService.characters(work.id)
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == "他过桥。\n她回头。"
  end

  test "同一未采用新人稿沿指定手改版本修订，正式采用一次且不合并独立同名者", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.{AdoptionRepository, DataCase, InteractionRepo}

    call = fn id, name, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
    end

    Stub.set_handler(fn ir ->
      if "first-person" in RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "先看这份人物稿。", tool_calls: []}},
        else:
          call.("first-person", "propose_new_character", %{
            "changes" => %{
              "name" => "周伯",
              "role" => "老船工",
              "summary" => "他总在渡口等人。",
              "aliases" => %{"add" => ["老周"]}
            },
            "used_materials" => [],
            "request_confirmation" => false
          })
    end)

    {:ok, started} = run_turn(%{work_id: work.id, text: "先拟一个叫周伯的人物，只给我看看。"})
    scope = {work.id, started.session_id}
    await_idle(scope)
    assert started.turn_result["status"] == "completed"
    assert %{deliveries: [root]} = AdoptionRepository.delivery_history(work.id)
    ref = "artifact:" <> root["artifact_id"]
    assert WorkArchiveService.characters(work.id) == []

    # Author-submitted draft edits, not formal adoption or a fabricated latest version.
    assert {:ok, _} =
             InteractionRepo.record_user_message(%{
               work_id: work.id,
               session_id: started.session_id,
               turn_id: "person-hand",
               text: "我将简介改成这一句，其他先保留。",
               metadata: %{
                 "submission" => %{
                   "kind" => "answer",
                   "profile_edit" => %{
                     "artifact_ref" => ref,
                     "source_turn_ref" => root["source_turn_ref"],
                     "fields" => %{"summary" => "他在渡口等失散的女儿。"}
                   }
                 }
               }
             })

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "revise-person" in ids ->
          {:ok, %{content: "已按这一版只改职业。", tool_calls: []}}

        "read-person-hand" in ids ->
          page =
            Enum.find(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "read-person-hand")
            )

          assert page.content["edit_source"]["author_input_ref"] == "author_input:person-hand"
          spec = Enum.find(ir.tools, &(&1.name == "propose_new_character"))

          assert page.content["version_ref"] in spec.input_schema["properties"][
                   "base_delivery_ref"
                 ]["enum"]

          call.("revise-person", "propose_new_character", %{
            "base_delivery_ref" => page.content["version_ref"],
            "changes" => %{"role" => "渡口账房"},
            "used_materials" => [],
            "request_confirmation" => false
          })

        "find-person-draft" in ids ->
          call.(
            "read-person-hand",
            "read_delivery",
            structured_version_args(ir, ref, "author_input:person-hand")
          )

        true ->
          call.("find-person-draft", "search_deliveries", %{"query" => "周伯"})
      end
    end)

    {:ok, revised_turn} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        text: "沿我改过的那份周伯小传，把职业改成渡口账房，其他不动。"
      })

    await_idle(scope)
    assert revised_turn.turn_result["status"] == "completed"
    %{deliveries: entries} = AdoptionRepository.delivery_history(work.id)
    assert length(entries) == 2
    child = Enum.find(entries, &(&1["artifact_id"] != root["artifact_id"]))
    assert child["draft_origin"] == ref
    assert child["draft_number"] == 2
    assert child["revision_source"]["artifact_ref"] == ref
    assert child["revision_source"]["version_kind"] == "submitted_edit"
    assert child["payload"]["name"] == "周伯"
    assert child["payload"]["summary"] == "他在渡口等失散的女儿。"
    assert child["payload"]["role"] == "渡口账房"
    assert child["payload"]["aliases"] == ["老周"]
    assert WorkArchiveService.characters(work.id) == []
    assert {:ok, original} = AdoptionRepository.delivery_original(work.id, root["artifact_id"])
    assert original["payload"] == root["payload"]

    accept = fn entry ->
      Enum.find(entry["eligible_effects"], &(&1["action_type"] == "accept"))
    end

    original_action = accept.(original)
    assert original_action

    competing =
      for entry <- [original, child],
          do: %{
            name: "accept_delivery",
            arguments: %{"artifact_ref" => "artifact:" <> entry["artifact_id"]},
            call_id: entry["artifact_id"]
          }

    assert NovelApplication.DeliveryDecisionTool.conflicting_accepts(work.id, competing, %{}) ==
             competing

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, accept.(child)).()

    assert [%{id: person_id, name: "周伯", summary: "他在渡口等失散的女儿。", role: "渡口账房"}] =
             WorkArchiveService.characters(work.id)

    assert {:ok, old} = AdoptionRepository.delivery_for_decision(work.id, root["artifact_id"])
    refute accept.(old)
    assert Enum.any?(old["eligible_effects"], &(&1["action_type"] == "discard"))

    assert {:error,
            {:adoption_action_unavailable,
             %{"discussion_reason" => "character_creation_target_occupied"}}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, original_action).()

    person_ref = "character:" <> person_id

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "formal-person-draft" in ids ->
          {:ok, %{content: "先看这份改稿。", tool_calls: []}}

        "read-formal-person" in ids ->
          call.("formal-person-draft", "propose_existing_character_profile", %{
            "character_ref" => person_ref,
            "changes" => %{"role" => "渡口总账房", "aliases" => %{"add" => ["周账房"]}},
            "used_materials" => [],
            "request_confirmation" => false
          })

        "find-formal-person" in ids ->
          call.("read-formal-person", "read_character_profile", %{"character_ref" => person_ref})

        true ->
          call.("find-formal-person", "find_characters", %{"query" => "周伯"})
      end
    end)

    {:ok, formal_turn} =
      run_turn(%{work_id: work.id, session_id: started.session_id, text: "给已入档的周伯改一下身份和别名，先给我看。"})

    await_idle(scope)
    assert formal_turn.turn_result["status"] == "completed"

    formal_draft =
      Enum.find(
        AdoptionRepository.delivery_history(work.id).deliveries,
        &(&1["source_tool_result_ref"] == "formal-person-draft")
      )

    formal_ref = "artifact:" <> formal_draft["artifact_id"]

    assert {:ok, _} =
             InteractionRepo.record_user_message(%{
               work_id: work.id,
               session_id: started.session_id,
               turn_id: "formal-hand",
               text: "我把职业改成掌账人。",
               metadata: %{
                 "submission" => %{
                   "kind" => "answer",
                   "profile_edit" => %{
                     "artifact_ref" => formal_ref,
                     "source_turn_ref" => formal_draft["source_turn_ref"],
                     "fields" => %{"role" => "渡口掌账人"}
                   }
                 }
               }
             })

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "revise-formal-draft" in ids ->
          {:ok, %{content: "保留你改的职业，别名已加。", tool_calls: []}}

        "read-formal-draft" in ids ->
          page =
            Enum.find(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "read-formal-draft")
            )

          spec = Enum.find(ir.tools, &(&1.name == "propose_existing_character_profile"))

          assert page.content["version_ref"] in spec.input_schema["properties"][
                   "base_delivery_ref"
                 ]["enum"]

          call.("revise-formal-draft", "propose_existing_character_profile", %{
            "base_delivery_ref" => page.content["version_ref"],
            "changes" => %{"aliases" => %{"add" => ["周师傅"]}},
            "used_materials" => [],
            "request_confirmation" => false
          })

        "read-formal-again" in ids ->
          call.(
            "read-formal-draft",
            "read_delivery",
            structured_version_args(ir, formal_ref, "author_input:formal-hand")
          )

        "find-formal-again" in ids ->
          call.("read-formal-again", "read_character_profile", %{"character_ref" => person_ref})

        true ->
          call.("find-formal-again", "find_characters", %{"query" => "周伯"})
      end
    end)

    {:ok, final_formal} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        text: "按我改过的那份，只增加周师傅这个别名，其他不变。"
      })

    await_idle(scope)
    assert final_formal.turn_result["status"] == "completed"

    formal_child =
      Enum.find(
        AdoptionRepository.delivery_history(work.id).deliveries,
        &(&1["source_tool_result_ref"] == "revise-formal-draft")
      )

    assert formal_child["draft_origin"] == formal_ref
    assert formal_child["payload"]["role"] == "渡口掌账人"
    assert formal_child["payload"]["aliases"] == ["老周", "周账房", "周师傅"]
    assert formal_child["payload"]["revision"]["basis"]["ref"] == person_ref
    assert formal_child["payload"]["revision"]["before"]["role"] == "渡口账房"

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(
               work.id,
               started.session_id,
               accept.(formal_child)
             ).()

    assert [
             %{
               id: ^person_id,
               summary: "他在渡口等失散的女儿。",
               role: "渡口掌账人",
               aliases: ["老周", "周账房", "周师傅"]
             }
           ] = WorkArchiveService.characters(work.id)

    assert {:ok, obsolete} =
             AdoptionRepository.delivery_for_decision(work.id, formal_draft["artifact_id"])

    refute accept.(obsolete)

    Stub.set_handler(fn ir ->
      if "independent-person" in RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "另一个同名人物。", tool_calls: []}},
        else:
          call.("independent-person", "propose_new_character", %{
            "changes" => %{"name" => "周伯", "role" => "山中药师"},
            "used_materials" => [],
            "request_confirmation" => false
          })
    end)

    {:ok, independent_turn} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        text: "再另设一个也叫周伯的人，是山中药师，不是渡口那位。"
      })

    await_idle(scope)
    assert independent_turn.turn_result["status"] == "completed"
    %{deliveries: all} = AdoptionRepository.delivery_history(work.id)
    independent = Enum.find(all, &(&1["source_tool_result_ref"] == "independent-person"))
    refute independent["draft_origin"] == ref

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, accept.(independent)).()

    people = WorkArchiveService.characters(work.id)
    assert Enum.sort(Enum.map(people, & &1.role)) == ["山中药师", "渡口掌账人"]
    assert Enum.uniq(Enum.map(people, & &1.id)) |> length() == 2
  end

  test "查世界规则只取已确认世界规则，替换稿沿用原条身份与未改内容，采用后新版生效", %{
    work: work
  } do
    alias NovelCommon.RequestIR
    alias NovelPersistence.{AdoptionRepository, DataCase, WorkArchiveRepo}

    original = "新令施行后，东渡口二更至天亮不得载客，持县署急救牌者除外。"
    new_content = "新令施行后，东渡口三更至天亮不得载客，持县署急救牌者除外。"

    assert {:ok, %{"memory_id" => rule_id}} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "world_rule",
                 "title" => "东渡口夜禁令",
                 "content" => original,
                 "tags" => ["东渡口", "夜禁"],
                 "material_basis" => []
               }
             })

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "style_rule",
                 "title" => "写法",
                 "content" => "不用旁白解释。",
                 "material_basis" => []
               }
             })

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "foreshadowing",
                 "title" => "伏笔",
                 "content" => "井底有字。",
                 "material_basis" => []
               }
             })

    call = fn id, name, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
    end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "replace-rule" in ids ->
          {:ok, %{content: "替换稿已交，请核对。", tool_calls: []}}

        "read-rules" in ids ->
          page =
            Enum.find(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "read-rules")
            )

          assert [fact] = page.content["facts"]
          assert fact["data"]["type"] == "WORLD_RULE"
          assert fact["data"]["content"] == original
          assert fact["data"]["tags"] == ["东渡口", "夜禁"]

          spec = Enum.find(ir.tools, &(&1.name == "propose_world_rule_replacement"))

          assert spec.input_schema["properties"]["replacement"]["enum"] == [fact["ref"]]

          call.("replace-rule", "propose_world_rule_replacement", %{
            "replacement" => fact["ref"],
            "content" => new_content,
            "used_materials" => [],
            "request_confirmation" => false
          })

        true ->
          call.("read-rules", "read_world_rules", %{})
      end
    end)

    assert {:ok, turn} =
             run_turn(%{
               work_id: work.id,
               turn_id: "rule-replacement",
               text: "把东渡口夜禁改成三更，给我一份替换稿。"
             })

    await_idle({work.id, turn.session_id})

    assert [draft] =
             Enum.filter(
               AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert draft["pending"]
    assert draft["artifact_type"] == "world_setting"
    assert draft["payload"]["title"] == "东渡口夜禁令"
    assert draft["payload"]["tags"] == ["东渡口", "夜禁"]
    assert draft["payload"]["category"] == "world_rule"
    assert draft["payload"]["content"] == new_content
    assert draft["payload"]["replacement"]["before"] == original
    assert draft["payload"]["replacement"]["basis"]["ref"] == "memory:" <> rule_id
    assert [%{content: ^original}] = WorkArchiveRepo.world_rules(work.id)

    accept = Enum.find(draft["eligible_effects"], &(&1["action_type"] == "accept"))
    assert accept

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, turn.session_id, accept).()

    assert [%{content: ^new_content, summary: "东渡口夜禁令", tags: ["东渡口", "夜禁"], version: 2}] =
             WorkArchiveRepo.world_rules(work.id)
  end

  test "同一新增世界规则意图的两版互斥，采用后另一版不可再建，独立同名新规则仍可另设", %{
    work: work
  } do
    alias NovelCommon.RequestIR
    alias NovelPersistence.{AdoptionRepository, DataCase, InteractionRepo, WorkArchiveRepo}

    call = fn id, name, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
    end

    Stub.set_handler(fn ir ->
      if "first-rule" in RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "先看这份规则稿。", tool_calls: []}},
        else:
          call.("first-rule", "propose_new_world_rule", %{
            "title" => "西门钟楼",
            "content" => "城门落锁后，西门的钟会倒着走。",
            "used_materials" => [],
            "request_confirmation" => false
          })
    end)

    {:ok, started} = run_turn(%{work_id: work.id, text: "拟一条关于西门钟楼的规则，先给我看。"})
    await_idle({work.id, started.session_id})
    assert started.turn_result["status"] == "completed"
    assert %{deliveries: [root]} = AdoptionRepository.delivery_history(work.id)
    ref = "artifact:" <> root["artifact_id"]
    assert WorkArchiveRepo.world_rules(work.id) == []

    assert {:ok, _} =
             InteractionRepo.record_user_message(%{
               work_id: work.id,
               session_id: started.session_id,
               turn_id: "钟楼-hand",
               text: "我把后半句改成只走七下。",
               metadata: %{
                 "submission" => %{
                   "kind" => "answer",
                   "content_edit" => %{
                     "artifact_ref" => ref,
                     "source_turn_ref" => root["source_turn_ref"],
                     "edited_content" => "城门落锁后，西门的钟会倒着走，且只走七下。"
                   }
                 }
               }
             })

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "revise-rule" in ids ->
          {:ok, %{content: "已按这一版补了直到鸡鸣。", tool_calls: []}}

        "read-rule-hand" in ids ->
          page =
            Enum.find(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "read-rule-hand")
            )

          spec = Enum.find(ir.tools, &(&1.name == "propose_new_world_rule"))

          assert page.content["version_ref"] in spec.input_schema["properties"][
                   "base_delivery_ref"
                 ]["enum"]

          call.("revise-rule", "propose_new_world_rule", %{
            "base_delivery_ref" => page.content["version_ref"],
            "content" => "城门落锁后，西门的钟会倒着走，且只走七下，直到鸡鸣。",
            "used_materials" => [],
            "request_confirmation" => false
          })

        "find-rule-draft" in ids ->
          call.(
            "read-rule-hand",
            "read_delivery",
            structured_version_args(ir, ref, "author_input:钟楼-hand")
          )

        true ->
          call.("find-rule-draft", "search_deliveries", %{"query" => "西门钟楼"})
      end
    end)

    {:ok, revised} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        text: "沿我改过的那份西门钟楼，再补一句直到鸡鸣。"
      })

    await_idle({work.id, started.session_id})
    assert revised.turn_result["status"] == "completed"

    entries = AdoptionRepository.delivery_history(work.id).deliveries
    assert length(entries) == 2
    child = Enum.find(entries, &(&1["artifact_id"] != root["artifact_id"]))
    assert child["draft_origin"] == ref
    assert child["draft_number"] == 2
    assert child["revision_source"]["artifact_ref"] == ref
    assert child["payload"]["title"] == "西门钟楼"
    assert child["payload"]["content"] == "城门落锁后，西门的钟会倒着走，且只走七下，直到鸡鸣。"
    assert child["payload"]["revision_of"]["artifact_ref"] == ref
    assert child["payload"]["revision_of"]["creation_intent_ref"] == ref
    assert WorkArchiveRepo.world_rules(work.id) == []

    accept = fn entry ->
      Enum.find(entry["eligible_effects"], &(&1["action_type"] == "accept"))
    end

    original_action = accept.(root)
    assert original_action

    competing =
      for entry <- [root, child],
          do: %{
            name: "accept_delivery",
            arguments: %{"artifact_ref" => "artifact:" <> entry["artifact_id"]},
            call_id: entry["artifact_id"]
          }

    assert NovelApplication.DeliveryDecisionTool.conflicting_accepts(work.id, competing, %{}) ==
             competing

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, accept.(child)).()

    assert [
             %{
               content: "城门落锁后，西门的钟会倒着走，且只走七下，直到鸡鸣。",
               summary: "西门钟楼"
             }
           ] = WorkArchiveRepo.world_rules(work.id)

    assert {:ok, old} = AdoptionRepository.delivery_for_decision(work.id, root["artifact_id"])
    refute accept.(old)
    assert Enum.any?(old["eligible_effects"], &(&1["action_type"] == "discard"))

    assert {:error,
            {:adoption_action_unavailable,
             %{"discussion_reason" => "world_rule_creation_target_occupied"}}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, original_action).()

    Stub.set_handler(fn ir ->
      if "independent-rule" in RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "另拟了一条同名规则。", tool_calls: []}},
        else:
          call.("independent-rule", "propose_new_world_rule", %{
            "title" => "西门钟楼",
            "content" => "西门的钟只在冬至那夜停摆。",
            "used_materials" => [],
            "request_confirmation" => false
          })
    end)

    {:ok, independent_turn} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        text: "另设一条也叫西门钟楼的新规则，写冬至停摆。"
      })

    await_idle({work.id, started.session_id})
    assert independent_turn.turn_result["status"] == "completed"

    all = AdoptionRepository.delivery_history(work.id).deliveries
    independent = Enum.find(all, &(&1["source_tool_result_ref"] == "independent-rule"))
    refute independent["draft_origin"] == ref

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, accept.(independent)).()

    assert length(WorkArchiveRepo.world_rules(work.id)) == 2
    assert Enum.count(WorkArchiveRepo.world_rules(work.id), &(&1.summary == "西门钟楼")) == 2
  end

  test "同一新增风格规则意图的两版互斥，采用后另一版不可再建，独立同名新风格规则仍可另设", %{
    work: work
  } do
    alias NovelCommon.RequestIR
    alias NovelPersistence.{AdoptionRepository, DataCase, InteractionRepo, WorkArchiveRepo}

    call = fn id, name, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
    end

    Stub.set_handler(fn ir ->
      if "first-style" in RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "先看这份写法稿。", tool_calls: []}},
        else:
          call.("first-style", "propose_style_rule", %{
            "title" => "重逢留白",
            "content" => "写久别重逢，尽量用称呼和动作表现关系变化。",
            "used_materials" => [],
            "request_confirmation" => false
          })
    end)

    {:ok, started} =
      run_turn(%{work_id: work.id, text: "拟一条全书重逢场景的写法，先给我看。"})

    await_idle({work.id, started.session_id})
    assert started.turn_result["status"] == "completed"
    assert %{deliveries: [root]} = AdoptionRepository.delivery_history(work.id)
    ref = "artifact:" <> root["artifact_id"]
    assert root["payload"]["category"] == "style_rule"
    assert WorkArchiveRepo.writing_rules(work.id) == []

    assert {:ok, _} =
             InteractionRepo.record_user_message(%{
               work_id: work.id,
               session_id: started.session_id,
               turn_id: "style-hand",
               text: "我把后半句改成保留亲口说清时的直白的话。",
               metadata: %{
                 "submission" => %{
                   "kind" => "answer",
                   "content_edit" => %{
                     "artifact_ref" => ref,
                     "source_turn_ref" => root["source_turn_ref"],
                     "edited_content" => "写久别重逢，尽量用称呼和动作表现关系变化，人物愿意亲口说清时保留那句直白的话。"
                   }
                 }
               }
             })

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "revise-style" in ids ->
          {:ok, %{content: "已按这一版补了不规定固定动作。", tool_calls: []}}

        "read-style-hand" in ids ->
          page =
            Enum.find(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "read-style-hand")
            )

          spec = Enum.find(ir.tools, &(&1.name == "propose_style_rule"))

          assert page.content["version_ref"] in spec.input_schema["properties"][
                   "base_delivery_ref"
                 ]["enum"]

          call.("revise-style", "propose_style_rule", %{
            "base_delivery_ref" => page.content["version_ref"],
            "content" => "写久别重逢，尽量用称呼和动作表现关系变化，人物愿意亲口说清时保留那句直白的话，不规定固定的身体动作。",
            "used_materials" => [],
            "request_confirmation" => false
          })

        "find-style-draft" in ids ->
          call.(
            "read-style-hand",
            "read_delivery",
            structured_version_args(ir, ref, "author_input:style-hand")
          )

        true ->
          call.("find-style-draft", "search_deliveries", %{"query" => "重逢留白"})
      end
    end)

    {:ok, revised} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        text: "沿我改过的那份重逢写法，再补上不规定固定动作。"
      })

    await_idle({work.id, started.session_id})
    assert revised.turn_result["status"] == "completed"

    entries = AdoptionRepository.delivery_history(work.id).deliveries
    assert length(entries) == 2
    child = Enum.find(entries, &(&1["artifact_id"] != root["artifact_id"]))
    assert child["draft_origin"] == ref
    assert child["draft_number"] == 2
    assert child["revision_source"]["artifact_ref"] == ref
    assert child["revision_source"]["version_kind"] == "submitted_edit"
    assert child["payload"]["category"] == "style_rule"
    assert child["payload"]["title"] == "重逢留白"
    assert child["payload"]["revision_of"]["artifact_ref"] == ref
    assert child["payload"]["revision_of"]["creation_intent_ref"] == ref
    assert WorkArchiveRepo.writing_rules(work.id) == []

    accept = fn entry ->
      Enum.find(entry["eligible_effects"], &(&1["action_type"] == "accept"))
    end

    original_action = accept.(root)
    assert original_action

    competing =
      for entry <- [root, child],
          do: %{
            name: "accept_delivery",
            arguments: %{"artifact_ref" => "artifact:" <> entry["artifact_id"]},
            call_id: entry["artifact_id"]
          }

    assert NovelApplication.DeliveryDecisionTool.conflicting_accepts(work.id, competing, %{}) ==
             competing

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, accept.(child)).()

    assert [
             %{
               content: "写久别重逢，尽量用称呼和动作表现关系变化，人物愿意亲口说清时保留那句直白的话，不规定固定的身体动作。",
               summary: "重逢留白",
               type: "STYLE_RULE"
             }
           ] = WorkArchiveRepo.writing_rules(work.id)

    assert {:ok, old} = AdoptionRepository.delivery_for_decision(work.id, root["artifact_id"])
    refute accept.(old)
    assert Enum.any?(old["eligible_effects"], &(&1["action_type"] == "discard"))

    assert {:error,
            {:adoption_action_unavailable,
             %{"discussion_reason" => "style_rule_creation_target_occupied"}}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, original_action).()

    Stub.set_handler(fn ir ->
      if "independent-style" in RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "另拟了一条同名写法。", tool_calls: []}},
        else:
          call.("independent-style", "propose_style_rule", %{
            "title" => "重逢留白",
            "content" => "重逢时不插回忆，只写眼前这一个动作和一句话。",
            "used_materials" => [],
            "request_confirmation" => false
          })
    end)

    {:ok, independent_turn} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        text: "另拟一条也叫重逢留白的新写法，写重逢时不插回忆。"
      })

    await_idle({work.id, started.session_id})
    assert independent_turn.turn_result["status"] == "completed"

    all = AdoptionRepository.delivery_history(work.id).deliveries
    independent = Enum.find(all, &(&1["source_tool_result_ref"] == "independent-style"))
    refute independent["draft_origin"] == ref

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, started.session_id, accept.(independent)).()

    assert length(WorkArchiveRepo.writing_rules(work.id)) == 2
    assert Enum.count(WorkArchiveRepo.writing_rules(work.id), &(&1.summary == "重逢留白")) == 2
  end

  test "character revision hand edit preserves identity and untouched profile fields", %{
    work: work
  } do
    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "character_seed",
               title: "陈九",
               payload: %{
                 "mode" => "create",
                 "name" => "陈九",
                 "role" => "卖药人",
                 "summary" => "行走江湖。",
                 "aliases" => ["药郎", "陈郎中"],
                 "material_basis" => []
               }
             })

    assert [%{id: id, name: "陈九", role: "卖药人"}] = WorkArchiveService.characters(work.id)
    ref = "character:" <> id
    alias NovelCommon.RequestIR

    Stub.set_handler(fn ir ->
      calls =
        case Enum.find(
               RequestIR.Observation.visible_observations(ir),
               &(&1.call_id == "read-existing")
             ) do
          nil ->
            if "find-existing" in RequestIR.call_ids(ir.messages) do
              [
                %{
                  name: "read_character_profile",
                  id: "read-existing",
                  arguments: %{"character_ref" => ref}
                }
              ]
            else
              [%{name: "find_characters", id: "find-existing", arguments: %{"query" => "陈九"}}]
            end

          _observation ->
            [
              %{
                name: "propose_existing_character_profile",
                id: "revise-existing",
                arguments: %{
                  "character_ref" => ref,
                  "changes" => %{
                    "summary" => "走水路行医。",
                    "aliases" => %{"add" => ["水上郎中"], "remove" => ["药郎"]}
                  },
                  "proposal_note" => "保留原职业，不改他此前的经历。",
                  "used_materials" => [],
                  "request_confirmation" => true,
                  "after_answer" => "finish"
                }
              }
            ]
        end

      {:ok, %{content: "", tool_calls: calls}}
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               text: "修订陈九的小传，别叫药郎了，增加水上郎中的别名，让我改后确认。"
             })

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    [draft_ref] = q["material_refs"]
    option = hd(q["options"])
    source = option["candidate_effect"]["source_turn_ref"]
    edited = "行走水路，救助受困的旅人。"

    reply =
      Map.merge(reply_to(q, "edit-summary", option["label"]), %{
        action_id: option["value"],
        candidate_ref: option["value"],
        content_edit: %{
          "artifact_ref" => draft_ref,
          "source_turn_ref" => source,
          "edited_content" => edited
        }
      })

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, reply, scope)
    await_idle(scope)

    assert [%{id: ^id, name: "陈九", role: "卖药人", summary: ^edited, aliases: ["陈郎中", "水上郎中"]}] =
             WorkArchiveService.characters(work.id)
  end

  test "typed work profile edits preserve the offered fields and reject scope expansion", %{
    work: work
  } do
    Stub.set_handler(fn _ ->
      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             name: "propose_work_profile",
             id: "draft-profile",
             arguments: %{
               "planned_volumes" => 2,
               "synopsis" => "渡口药商。",
               "request_confirmation" => true,
               "after_answer" => "finish"
             }
           }
         ]
       }}
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "拟作品简介和卷数，让我修改确认。"})

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    [ref] = q["material_refs"]
    accept = hd(q["options"])

    input =
      Map.merge(reply_to(q, "profile-fields", accept["label"]), %{
        action_id: accept["value"],
        candidate_ref: accept["value"],
        profile_edit: %{
          "artifact_ref" => ref,
          "source_turn_ref" => accept["candidate_effect"]["source_turn_ref"],
          "fields" => %{"planned_volumes" => 3}
        }
      })

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               put_in(input.profile_edit["fields"], %{"title" => "不应修改未交付书名"}),
               scope
             )

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               put_in(input.profile_edit["fields"], %{"planned_volumes" => 0}),
               scope
             )

    [draft] = NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries
    action = Enum.find(draft["eligible_effects"], &(&1["action_type"] == "edit_then_accept"))

    assert {:error, :adoption_action_unavailable} =
             NovelApplication.AdoptionService.handle_action(
               work.id,
               started.session_id,
               Map.put(action, "payload", %{"profile_edit" => %{"planned_volumes" => 4}})
             )

    assert WorkArchiveService.profile(work.id).planned_volumes == nil
    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, input, scope)
    await_idle(scope)

    assert %{planned_volumes: 3, synopsis: "渡口药商。", title: "青冥纪"} =
             WorkArchiveService.profile(work.id)
  end

  test "each confirms independent mixed deliveries one at a time", %{work: work} do
    Stub.set_handler(fn ir ->
      if "deliver-profile" in NovelCommon.RequestIR.call_ids(ir.messages) do
        refs = SessionHistory.current_goal_proposals(ir) |> Enum.map(& &1.artifact_ref)

        {:ok,
         %{content: "", tool_calls: [confirm_many("mixed-question", refs, "each", "finish")]}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               name: "propose_new_character",
               id: "deliver-person",
               arguments: %{
                 "changes" => %{"name" => "陈九", "role" => "卖药人"},
                 "used_materials" => [],
                 "request_confirmation" => false
               }
             },
             %{
               name: "propose_work_profile",
               id: "deliver-profile",
               arguments: %{"planned_volumes" => 2, "request_confirmation" => false}
             }
           ]
         }}
      end
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "拟定陈九及两卷规划，分别让我确认。"})

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => person}}, 3000
    assert_receive {:turn_result, %{"author_question" => profile}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert WorkArchiveService.characters(work.id) == []
    assert WorkArchiveService.profile(work.id).planned_volumes == nil

    {owner, _} = AuthoringAgent.runtime_owner(scope)

    assert AuthoringAgent.runtime_snapshot(owner).state["open_question_refs"] ==
             [person["question_ref"]]

    assert person["confirmation_ref"] == profile["confirmation_ref"]

    answer = fn q, id, idx, fields ->
      option = Enum.at(q["options"], idx)

      input =
        Map.merge(reply_to(q, id, option["label"]), %{
          action_id: option["value"],
          candidate_ref: option["value"],
          profile_edit:
            if(fields,
              do: %{
                "artifact_ref" => hd(q["material_refs"]),
                "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
                "fields" => fields
              }
            )
        })

      AuthoringAgent.answer_question(started.run_id, input, scope)
    end

    assert {:error, :question_changed} =
             answer.(profile, "out-of-order", 0, %{"planned_volumes" => 3})

    assert {:ok, %{agent_run_state: next}} =
             answer.(person, "confirm-person", 0, %{"name" => "陈时"})

    assert next["open_question_refs"] == [profile["question_ref"]]
    assert [%{name: "陈时"}] = WorkArchiveService.characters(work.id)
    assert WorkArchiveService.profile(work.id).planned_volumes == nil

    assert {:ok, _} = answer.(profile, "confirm-profile", 0, %{"planned_volumes" => 3})
    await_idle(scope)
    assert [%{name: "陈时"}] = WorkArchiveService.characters(work.id)
    assert WorkArchiveService.profile(work.id).planned_volumes == 3
  end

  for timing <- [:before_question, :after_question] do
    test "each isolates a changed actual rule dependency #{timing}", %{work: work} do
      verify_independent_delivery_qualification(work, unquote(timing))
    end
  end

  defp verify_independent_delivery_qualification(work, timing) do
    alias NovelPersistence.{AdoptionRepository, CreativeMaterialRepo, WorkArchiveRepo}
    original = "渡口每逢月末停船。"
    base = %{"category" => "world_rule", "content" => original, "material_basis" => []}

    assert {:ok, _} =
             adopt_fixture(work.id, %{artifact_type: "world_setting", payload: base})

    [anchor] = WorkArchiveRepo.rules(work.id)

    basis = %{
      "kind" => "rules",
      "ref" => "memory:" <> anchor.id,
      "version" => CreativeMaterialRepo.version("memory", anchor)
    }

    replacement = %{"basis" => basis, "before" => original, "version" => anchor.version}

    change_anchor = fn ->
      revised = Map.merge(base, %{"content" => "渡口每逢月末照常开船。", "replacement" => replacement})

      assert {:ok, _} =
               adopt_fixture(work.id, %{
                 artifact_type: "world_setting",
                 payload: revised
               })
    end

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "dependent-rule" in ids ->
            refs = SessionHistory.current_goal_proposals(ir) |> Enum.map(& &1.artifact_ref)
            assert length(refs) == 2
            if timing == :before_question, do: change_anchor.()

            [confirm_many("verify-each", refs, "each", "finish")]

          "read-anchor" in ids ->
            spec = Enum.find(ir.tools, &(&1.name == "propose_new_world_rule"))
            [key] = spec.input_schema["properties"]["used_materials"]["items"]["enum"]

            [
              %{
                id: "independent-person",
                name: "propose_new_character",
                arguments: %{
                  "changes" => %{"name" => "陈九", "role" => "药商"},
                  "used_materials" => [],
                  "request_confirmation" => false
                }
              },
              %{
                id: "dependent-rule",
                name: "propose_new_world_rule",
                arguments: %{
                  "title" => "停船补充",
                  "content" => "停船时行人走石桥。",
                  "used_materials" => [key],
                  "request_confirmation" => false
                }
              }
            ]

          true ->
            [
              %{
                id: "read-anchor",
                name: "read_world_rules",
                arguments: %{}
              }
            ]
        end

      {:ok, %{content: "", tool_calls: calls}}
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               text: "拟一个独立人物，并根据已定的渡口规则补一条规则。分别给我确认。"
             })

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => person}}, 5000

    rule_q =
      if timing == :after_question do
        assert_receive {:turn_result, %{"author_question" => rule_q}}, 5000
        rule_q
      end

    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 5000

    pending =
      Enum.filter(AdoptionRepository.delivery_history(work.id).deliveries, & &1["pending"])

    independent = Enum.find(pending, &(&1["artifact_type"] == "character_seed"))
    dependent = Enum.find(pending, &(&1["artifact_type"] == "world_setting"))
    assert person["material_refs"] == ["artifact:" <> independent["artifact_id"]]
    assert [actual_basis] = dependent["payload"]["material_basis"]
    assert actual_basis["ref"] == basis["ref"]
    assert actual_basis["version"] == basis["version"]

    answer = fn q, turn, index ->
      option = Enum.at(q["options"], index)

      AuthoringAgent.answer_question(
        started.run_id,
        Map.merge(reply_to(q, turn, option["label"]), %{
          action_id: "choice:#{q["question_ref"]}:#{index + 1}",
          candidate_ref: option["value"]
        }),
        scope
      )
    end

    assert {:ok, _} = answer.(person, "independent-confirmed", 0)
    assert [%{name: "陈九"}] = WorkArchiveService.characters(work.id)

    if timing == :after_question do
      change_anchor.()
      assert {:error, :creative_material_stale} = answer.(rule_q, "stale-dependent", 0)
      assert [%{name: "陈九"}] = WorkArchiveService.characters(work.id)
      assert {:ok, _} = answer.(rule_q, "discuss-dependent", 1)
    end

    await_idle(scope)
    assert [%{content: "渡口每逢月末照常开船。"}] = WorkArchiveRepo.rules(work.id)
    assert [%{name: "陈九"}] = WorkArchiveService.characters(work.id)

    assert [remaining] =
             Enum.filter(AdoptionRepository.delivery_history(work.id).deliveries, & &1["pending"])

    assert remaining["artifact_id"] == dependent["artifact_id"]
    assert remaining["payload"]["material_basis"] == dependent["payload"]["material_basis"]

    if timing == :before_question do
      assert SessionHistory.load_messages(work.id, started.session_id) |> Jason.encode!() =~
               "creative_material_stale"
    end
  end

  test "choose_one binds actual alternatives and writes only the selected one", %{work: work} do
    Stub.set_handler(fn ir ->
      if "alternative-b" in NovelCommon.RequestIR.call_ids(ir.messages) do
        refs = SessionHistory.current_goal_proposals(ir) |> Enum.map(& &1.artifact_ref)

        {:ok,
         %{
           content: "",
           tool_calls: [confirm_many("compare-profiles", refs, "choose_one", "finish")]
         }}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               name: "propose_work_profile",
               id: "alternative-a",
               arguments: %{"planned_volumes" => 2, "request_confirmation" => false}
             },
             %{
               name: "propose_work_profile",
               id: "alternative-b",
               arguments: %{"planned_volumes" => 3, "request_confirmation" => false}
             }
           ]
         }}
      end
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "拟两个互斥的分卷方案，我只选一个。"})

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert length(q["material_refs"]) == 2
    assert WorkArchiveService.profile(work.id).planned_volumes == nil
    assert [one, two, %{"label" => "继续讨论"}] = q["options"]
    assert one["candidate_effect"]["target_ref"] != two["candidate_effect"]["target_ref"]
    assert String.starts_with?(one["label"], "原稿 1 · ")
    assert String.starts_with?(two["label"], "原稿 2 · ")

    input =
      Map.merge(reply_to(q, "choose-b", two["label"]), %{
        action_id: two["value"],
        candidate_ref: two["value"]
      })

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, input, scope)
    await_idle(scope)
    assert WorkArchiveService.profile(work.id).planned_volumes == 3
  end

  test "正式确认入口由应用生成题面、拒绝混填方式并保留真实登记回执", %{work: work} do
    alias NovelCommon.RequestIR
    parent = self()

    {session, first} = delivered_prose(work, "归灯", "沈砚把信折好。")
    {_, second} = delivered_prose(work, "别稿", "沈砚没有拆信。")
    r1 = first["candidate_ref"]
    r2 = second["candidate_ref"]

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "pick-confirm" in ids ->
            send(parent, {:picked, ir})
            []

          "deck" in ids ->
            send(parent, {:deck_rejected, ir})

            [
              %{
                id: "pick-confirm",
                name: "request_delivery_confirmation",
                arguments: %{
                  "material_refs" => [r1, r2],
                  "confirmation_mode" => "choose_one",
                  "after_answer" => "continue"
                }
              }
            ]

          "read-1" in ids ->
            [
              %{
                id: "deck",
                name: "request_delivery_confirmation",
                arguments: %{"material_refs" => [r1, r2], "after_answer" => "continue"}
              }
            ]

          "find" in ids ->
            [
              %{id: "read-1", name: "read_delivery", arguments: %{"artifact_ref" => r1}},
              %{id: "read-2", name: "read_delivery", arguments: %{"artifact_ref" => r2}}
            ]

          true ->
            [%{id: "find", name: "search_deliveries", arguments: %{"query" => "沈砚"}}]
        end

      {:ok, %{content: "", tool_calls: calls}}
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, session_id: session, text: "问我要哪一稿。"})

    scope = {work.id, session}

    assert_receive {:deck_rejected, ir}, 3000

    assert %{status: "unavailable", content: %{"error_code" => "invalid_tool_arguments"}} =
             Enum.find(RequestIR.Observation.visible_observations(ir), &(&1.call_id == "deck"))

    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert q["question"] == "以下写法中，你要正式采用哪一稿？"
    assert Enum.sort(q["material_refs"]) == Enum.sort([r1, r2])
    assert [_, _, %{"label" => "继续讨论"}] = q["options"]

    assert %{
             "tool" => "request_delivery_confirmation",
             "question_ref" => ref,
             "material_refs" => [^r1, ^r2],
             "confirmation_mode" => "choose_one",
             "after_answer" => "continue",
             "wait" => "awaiting_author",
             "production_write_performed" => false,
             "summary" => summary
           } =
             Enum.find_value(
               SessionHistory.load_messages(work.id, session),
               fn
                 %{role: "tool", blocks: blocks} ->
                   Enum.find_value(
                     blocks,
                     &(match?(%{call_id: "pick-confirm"}, &1) and &1)
                   )

                 _ ->
                   nil
               end
             )
             |> Map.fetch!(:content)

    assert ref == q["question_ref"]
    assert summary =~ "登记一道择一确认题，已请求等答。未写入作品，未舍弃任何一稿。"

    assert {:ok, _} = AuthoringAgent.cancel(started.run_id, scope)
    await_idle(scope)
  end

  test "正式确认入口按原件限制单份与多份形状，并核对等待冲突与暂缓重提", %{work: work} do
    context = %{work_id: work.id, actual_request: nil, new_question_count: 1}

    run = fn args, extra ->
      NovelApplication.AgentTools.execute(
        "request_delivery_confirmation",
        args,
        "probe",
        Map.merge(context, extra)
      )
    end

    assert %{content: %{"error_code" => "invalid_confirmation_input"}} =
             run.(
               %{
                 "material_refs" => ["artifact:one"],
                 "confirmation_mode" => "each",
                 "after_answer" => "finish"
               },
               %{}
             ).observation

    assert %{content: %{"error_code" => "invalid_confirmation_input"}} =
             run.(
               %{"material_refs" => ["artifact:one", "artifact:two"], "after_answer" => "finish"},
               %{}
             ).observation

    assert %{content: %{"error_code" => "confirmation_unavailable"}} =
             run.(
               %{"material_refs" => ["artifact:one"], "after_answer" => "finish"},
               %{open_questions: [%{"question_ref" => "question:open"}], wait_requested: true}
             ).observation

    assert %{content: %{"error_code" => "confirmation_unavailable"}} =
             run.(%{"material_refs" => ["artifact:one"], "after_answer" => "finish"}, %{
               preview_only: true
             }).observation

    assert %{content: %{"error_code" => "later_changed", "summary" => summary}} =
             run.(%{"later_ref" => "work_decision:gone", "after_answer" => "continue"}, %{}).observation

    assert summary =~ "原事项已变化或结束"
  end

  test "completes plain conversation turn and persists canonical history", %{work: work} do
    Stub.set_handler(fn _ir ->
      {:ok, %{content: "我们可以先定下主角的处境。", tool_calls: []}}
    end)

    assert {:ok, res} =
             run_turn(%{
               work_id: work.id,
               text: "  帮我构思开篇  "
             })

    assert res.turn_result["status"] == "completed"
    assert res.turn_result["assistant_message"]["text"] == "我们可以先定下主角的处境。"
    assert res.turn_result["deliveries"] == []

    history = SessionHistory.load_messages(work.id, res.session_id)
    assert Enum.map(history, & &1.canonical_ref.run_sequence) == Enum.to_list(1..length(history))

    assert [%{blocks: [%{content: %{"formal_context_basis" => %{"chapter_count" => 0}}}]}] =
             Enum.filter(history, fn message ->
               get_in(message, [:versions, "change_reason"]) == "formal_context_basis_committed"
             end)

    assert Enum.all?(
             history,
             &(&1.canonical_ref.run_id == res.run_id and
                 &1.canonical_ref.run_status == "completed")
           )

    assert Enum.find(history, &(&1.role == "user")).blocks == [
             %{type: "text", text: "  帮我构思开篇  "}
           ]

    assert AuthoringSessionLog.fetch_segment(res.run_id).header["status"] == "completed"
    reason = res.turn_result["agent_run"]["transition_reason"]
    assert reason["code"] == "model_response"
    assert AuthoringSessionLog.fetch_segment(res.run_id).header["transition_reason"] == reason

    assert %{role: "scope_update", provenance: "application", blocks: [%{content: content}]} =
             List.last(history)

    assert content["run_transition"]["reason"] == reason
    assert content["run_transition"]["run_id"] == res.run_id
  end

  test "a single author goal continues beyond twenty progressing model steps", %{work: work} do
    {:ok, counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(counter, fn n -> {n + 1, n + 1} end)

      if step > 1 do
        assert Enum.any?(ir.messages, fn message ->
                 Enum.any?(message.blocks, fn block ->
                   match?(
                     %{type: "observation", content: %{"query" => _}},
                     block
                   ) and block.content["query"] == "线索#{step - 1}"
                 end)
               end)
      end

      if step <= 21 do
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "search-#{step}",
               name: "search_prose",
               arguments: %{"query" => "线索#{step}"}
             }
           ]
         }}
      else
        {:ok, %{content: "已逐项检索全部21个线索。", tool_calls: []}}
      end
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "逐项检索21个不同的线索"})

    turn_id = started.turn_id

    assert_receive {:turn_result, %{"turn_id" => ^turn_id, "status" => "completed"} = result},
                   20_000

    assert result["assistant_message"]["text"] == "已逐项检索全部21个线索。"
    assert Agent.get(counter, & &1) == 22
    history = SessionHistory.load_messages(work.id, started.session_id)
    assert Enum.count(history, &(&1.role == "user")) == 1
    assert Enum.count(history, &(&1.role == "tool")) == 21
    assert Enum.all?(history, &(&1.canonical_ref.run_id == started.run_id))
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "completed"
  end

  test "unchanged read feedback is delivered before stopping and keeps the already committed candidate",
       %{work: work} do
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "before-repeat",
                 name: "propose_new_character",
                 arguments: %{
                   "changes" => %{"name" => "沈砚", "summary" => "已交付候选"},
                   "used_materials" => [],
                   "request_confirmation" => false
                 }
               }
             ]
           }}

        step when step in 2..4 ->
          if step == 4 do
            assert Enum.any?(
                     NovelCommon.RequestIR.Observation.visible_observations(ir),
                     &(&1.call_id == "same-read-3" and
                         &1.content["progress_feedback"]["previous_call_ref"] == "same-read-2")
                   )
          end

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "same-read-#{step}",
                 name: "read_archive",
                 arguments: %{"facet" => "profile"}
               }
             ]
           }}

        _ ->
          flunk("continued after supplied unchanged feedback")
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先给出人物候选，再核对概况"})
    scope = {work.id, started.session_id}

    assert_receive {:turn_result, %{"status" => "running", "deliveries" => [candidate]}},
                   2_000

    assert_receive {:turn_result,
                    %{"status" => "failed", "agent_run" => %{"transition_reason" => reason}}},
                   5_000

    assert reason == %{
             "code" => "no_progress",
             "repeated_calls" => [
               %{
                 "tool" => "read_archive",
                 "call_ref" => "same-read-4",
                 "previous_call_ref" => "same-read-3",
                 "kind" => "unchanged_read"
               }
             ]
           }

    await_idle(scope)
    assert Agent.get(calls, & &1) == 4
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["transition_reason"] == reason
    history = SessionHistory.load_messages(work.id, started.session_id)
    assert "same-read-4" in NovelCommon.RequestIR.call_ids(history)

    assert get_in(List.last(history), [
             :blocks,
             Access.at(0),
             :content,
             "run_transition",
             "reason"
           ]) == reason

    assert [pending] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert pending["artifact_id"] == candidate["artifact_id"]

    Stub.set_handler(fn ir ->
      assert Jason.encode!(ir.messages) =~ "no_progress"

      if "fresh-read" in NovelCommon.RequestIR.call_ids(ir.messages) do
        assert Enum.any?(
                 NovelCommon.RequestIR.Observation.visible_observations(ir),
                 &(&1.call_id == "fresh-read" and is_nil(&1.content["progress_feedback"]))
               )

        {:ok, %{content: "已按新要求重新核对概况。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "fresh-read", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      end
    end)

    assert {:ok, continued} =
             run_turn(%{work_id: work.id, session_id: started.session_id, text: "请重新核对概况"})

    assert continued.run_id != started.run_id
    assert continued.turn_result["status"] == "completed"
    await_idle(scope)
  end

  test "发题前一次指出缺项、多项与嵌套类型，保留原调用，修正后只登记一次", %{work: work} do
    alias NovelCommon.RequestIR

    raw =
      ~s({"mode":"register","prompt":"风停了吗？","replies":[{"answer":false}]})

    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "malformed" not in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               NovelAgent.Provider.native_tool_call("malformed", "ask_author", raw),
               put_in(ask_call("encoded", "风停了吗？"), [:arguments, "replies"], "[]"),
               put_in(ask_call("mixed", "风停了吗？"), [:arguments, "after_answer"], "continue")
             ]
           }}

        "corrected" not in ids ->
          send(parent, {:before_correction, ir})
          {:ok, %{content: "", tool_calls: [ask_call("corrected", "风停了吗？")]}}

        true ->
          send(parent, {:after_correction, delivered_question_refs(ir)})
          {:ok, %{content: "等你选定再写。", tool_calls: []}}
      end
    end)

    assert {:ok, _} = run_turn(%{work_id: work.id, text: "先问我风停没停。"})

    for _ <- 1..3 do
      assert_receive {:agent_event,
                      %{
                        event_type: "tool_completed",
                        summary: "本次未完成：向作者确认",
                        payload: %{tool: "ask_author", observation_status: "unavailable"}
                      }}
    end

    assert_receive {:agent_event,
                    %{
                      event_type: "tool_completed",
                      summary: "已取得结果：向作者确认",
                      payload: %{tool: "ask_author", observation_status: "ok"}
                    }}

    refute_receive {:agent_event, %{event_type: "tool_completed", summary: "已完成：向作者确认"}}, 10
    assert_receive {:before_correction, ir}
    assert Enum.any?(ir.messages, fn m -> Enum.any?(m.blocks, &(&1[:raw_arguments] == raw)) end)

    assert [
             %{
               call_id: "malformed",
               status: "unavailable",
               content: %{"tool" => "ask_author", "errors" => issues}
             },
             %{
               call_id: "encoded",
               status: "unavailable",
               content: %{
                 "errors" => [
                   %{"path" => ["replies"], "actual_type" => "string", "expected" => "array"}
                 ]
               }
             },
             %{
               call_id: "mixed",
               status: "unavailable",
               content: %{"errors" => [%{"path" => ["after_answer"], "expected" => "omitted"}]}
             }
           ] = RequestIR.Observation.visible_observations(ir)

    assert Enum.any?(issues, &match?(%{"path" => ["question"], "actual_type" => "missing"}, &1))

    assert Enum.any?(
             issues,
             &match?(%{"path" => ["prompt"], "rule" => "additionalProperties"}, &1)
           )

    assert Enum.any?(
             issues,
             &match?(
               %{
                 "path" => ["replies", 0, "answer"],
                 "expected" => "string",
                 "actual_type" => "boolean"
               },
               &1
             )
           )

    assert_receive {:after_correction, ["question:" <> _]}
  end

  test "空书按本次声明的唯一整书地址提纲，错误地址没有交付或写入权", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.{AdoptionRepository, WorkArchiveRepo}
    ref = "main_outline:" <> work.id
    synopsis = "修钟人追查父亲寄出的最后一封信。"
    point = "她查到信封上的邮戳是今天的。"
    node = %{"mode" => "create", "content" => point}

    Stub.set_handler(fn ir ->
      spec = Enum.find(ir.tools, &(&1.name == "propose_outline"))
      field = spec.input_schema["properties"]["main_outline"]["properties"]["target_ref"]
      assert [^ref] = field["enum"]
      seen = Map.new(RequestIR.Observation.visible_observations(ir), &{&1.call_id, &1.content})

      proposal = fn id, target ->
        %{
          id: id,
          name: spec.name,
          arguments: %{
            "request_confirmation" => false,
            "main_outline" => %{
              "target_ref" => target,
              "synopsis" => synopsis,
              "plot_points" => [node]
            }
          }
        }
      end

      case seen do
        %{"plan" => receipt} ->
          assert receipt["artifact_type"] == "outline"
          {:ok, %{content: "大纲已交给你看。", tool_calls: []}}

        %{"wrong" => error, "guess" => unavailable, "self-id" => rejected} ->
          assert rejected["error_code"] == "invalid_tool_arguments"

          assert [
                   %{
                     "path" => ["main_outline", "plot_points", 0, "target_ref"],
                     "rule" => "additionalProperties"
                   }
                 ] = rejected["errors"]

          assert error["error_code"] == "invalid_tool_arguments"
          assert [%{"expected" => [^ref]}] = error["errors"]
          assert unavailable["error_code"] == "outline_target_unavailable"
          {:ok, %{content: "", tool_calls: [proposal.("plan", ref)]}}

        _ ->
          guess = %{
            id: "guess",
            name: "read_archive",
            arguments: %{"facet" => "outline", "target_ref" => "main"}
          }

          self_id =
            put_in(proposal.("self-id", ref), [:arguments, "main_outline", "plot_points"], [
              Map.put(node, "target_ref", "local:pp1")
            ])

          {:ok,
           %{content: "", tool_calls: [guess, proposal.("wrong", "main_outline:other"), self_id]}}
      end
    end)

    assert {:ok, run} = run_turn(%{work_id: work.id, text: "先给我全书大纲，不写正文。"})
    assert run.turn_result["status"] == "completed"
    await_idle({work.id, run.session_id})

    assert [%{"payload" => %{"main_outline" => main}}] =
             AdoptionRepository.delivery_history(work.id).deliveries

    assert %{
             "target_ref" => ^ref,
             "synopsis" => ^synopsis,
             "plot_points" => [%{"target_ref" => "plot_point:" <> _, "content" => ^point}]
           } = main

    assert {:ok, snapshot} = WorkArchiveRepo.outline_snapshot(work.id)
    assert snapshot.main_outline == %{}
  end

  test "章级交稿直接核定合法新章位置，取材前章不改变原章，独立结构编辑仍需实际目录", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.AdoptionRepository

    original = "船抵渡口。"

    assert {:ok, %{"chapter_id" => first}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "渡口", original))

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)
      names = Enum.map(ir.tools, & &1.name)
      outline = Enum.find(ir.tools, &(&1.name == "propose_outline"))

      cond do
        "confirm-review" in ids ->
          {:ok, %{content: "第二章已交稿。", tool_calls: []}}

        "review-context" in ids ->
          [source] =
            for {key,
                 %{
                   selection: %{
                     "observation_ref" => "observation:review-context",
                     "source_ref" => "archive:profile"
                   }
                 }} <-
                  NovelApplication.CreativeMaterialBasis.choices(ir),
                do: key

          check = %{
            "elements" => ["E14"],
            "refs" => ["本稿", source],
            "unrelated" => "书中没有本章必须完成的卷目标。"
          }

          call = %{
            id: "confirm-review",
            name: "submit_chapter_self_check",
            arguments: %{"checks" => [check]}
          }

          {:ok, %{content: "", tool_calls: [call]}}

        "review-chapter" in ids ->
          assert SessionHistory.proposal_receipts(ir) == []
          read = %{id: "review-context", name: "read_archive", arguments: %{"facet" => "profile"}}
          {:ok, %{content: "", tool_calls: [read]}}

        "chapter" in ids ->
          assert SessionHistory.proposal_receipts(ir) == []
          assert [context] = manuscript_contexts(ir)
          assert context =~ "她自己走进巷子。"

          missing = %{
            "elements" => ["E14"],
            "refs" => ["本稿"],
            "missing" => "先核本章承担的卷目标。",
            "impact" => "verify"
          }

          check =
            update_in(chapter_review("review-chapter").arguments["checks"], fn [all] ->
              [Map.update!(all, "elements", &(&1 -- ["E14"])), missing]
            end)

          {:ok, %{content: "", tool_calls: [check]}}

        "material" in ids ->
          assert "propose_prose" in names
          refute "propose_structure" in names
          refute Map.has_key?(outline.input_schema["properties"], "structure")

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "chapter",
                 name: "propose_prose",
                 arguments:
                   initial_prose_args(work.id, "灰墙巷", "她自己走进巷子。")
                   |> Map.put("target", %{
                     "kind" => "chapter_seq",
                     "chapter_seq" => 2,
                     "chapter_title" => "灰墙巷"
                   })
                   |> Map.put("request_confirmation", false)
               }
             ]
           }}

        true ->
          assert "propose_prose" in names
          refute "propose_structure" in names

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "material", name: "read_chapter", arguments: %{"chapter_id" => first}}
             ]
           }}
      end
    end)

    assert {:ok, run} = run_turn(%{work_id: work.id, text: "写好第二章，先给我看，第一章别动。"})
    assert run.turn_result["status"] == "completed"
    await_idle({work.id, run.session_id})

    assert [%{"artifact_type" => "prose_fragment", "payload" => candidate}] =
             Enum.filter(AdoptionRepository.delivery_history(work.id).deliveries, & &1["pending"])

    assert candidate["chapter_seq"] == 2 and candidate["chapter_title"] == "灰墙巷"
    refute candidate["chapter_id"] == first
    assert candidate["body"] == "她自己走进巷子。"
    assert [%{id: ^first}] = ReadingProjectionService.chapter_directory(work.id)
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == original
  end

  test "a corrected operation continues after deterministic rejection feedback",
       %{work: work} do
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end)

      case step do
        step when step in 1..2 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               NovelAgent.Provider.native_tool_call("repair", "search_prose", ~s({"query":}))
             ]
           }}

        3 ->
          assert Enum.any?(
                   NovelCommon.RequestIR.Observation.visible_observations(ir),
                   &(&1.call_id == "repair:2" and
                       &1.content["error_code"] == "invalid_tool_arguments" and
                       &1.content["progress_feedback"]["kind"] == "unchanged_rejection")
                 )

          {:ok,
           %{
             content: "",
             tool_calls: [
               NovelAgent.Provider.native_tool_call("repair", "search_prose", ~s({"query":"沈砚"}))
             ]
           }}

        4 ->
          assert Enum.any?(
                   NovelCommon.RequestIR.Observation.visible_observations(ir),
                   &(&1.call_id == "repair:3" and &1.status == "ok" and
                       is_nil(&1.content["progress_feedback"]))
                 )

          {:ok, %{content: "已按修正参数查询正文。", tool_calls: []}}
      end
    end)

    assert {:ok, repaired} =
             run_turn(%{work_id: work.id, text: "检索正文并纠正参数"})

    assert repaired.turn_result["status"] == "completed"
    assert Agent.get(calls, & &1) == 4
    await_idle({work.id, repaired.session_id})

    exchanges =
      for %{role: "assistant"} = message <-
            SessionHistory.load_messages(work.id, repaired.session_id),
          %{type: "tool_call"} = call <- message.blocks do
        assert is_binary(message.provider_call_ref)
        assert is_binary(message.provider_run_ref)
        call
      end

    assert [
             %{call_id: "repair", arguments: nil, raw_arguments: ~s({"query":})},
             %{
               call_id: "repair:2",
               provider_call_id: "repair",
               arguments: nil,
               raw_arguments: ~s({"query":})
             },
             %{
               call_id: "repair:3",
               provider_call_id: "repair",
               arguments: %{"query" => "沈砚"},
               raw_arguments: ~s({"query":"沈砚"})
             }
           ] = exchanges
  end

  test "同书实际取材后直接起稿，未正式采用前不写入章节", %{work: work} do
    {:ok, other_work} = WorkService.create(%{title: "隔壁作品"})

    {:ok, _} =
      adopt_fixture(other_work.id, %{
        artifact_type: "character_seed",
        payload: %{
          "mode" => "create",
          "name" => "他作机密人物",
          "summary" => "不可跨作品读取",
          "material_basis" => []
        }
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "character_seed",
        payload: %{
          "mode" => "create",
          "name" => "沈砚",
          "role" => "账房学徒",
          "summary" => "熟知旧账",
          "material_basis" => []
        }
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
               %{id: "call-find-1", name: "find_characters", arguments: %{"query" => "沈砚"}}
             ]
           }}

        2 ->
          [person] =
            Enum.find(
              NovelCommon.RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "call-find-1")
            ).content["facts"]

          refute Map.has_key?(person, "material_version")
          assert person["data"]["name"] == "沈砚"

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-read-1",
                 name: "read_character_profile",
                 arguments: %{"character_ref" => person["ref"]}
               }
             ]
           }}

        3 ->
          encoded = Jason.encode!(ir.messages)
          assert encoded =~ "沈砚"
          spec = Enum.find(ir.tools, &(&1.name == "propose_prose"))
          props = spec.input_schema["properties"]
          assert props["mode"]["enum"] == ["create"]
          kinds = Enum.flat_map(props["target"]["anyOf"], & &1["properties"]["kind"]["enum"])
          assert "opening" in kinds
          assert "chapter_seq" in kinds
          refute "empty_chapter" in kinds

          refute Enum.any?(
                   NovelCommon.RequestIR.Observation.usable_observations(ir),
                   &(&1.content["facet"] == "structure")
                 )

          refute Map.has_key?(props, "chapter_id")

          refute encoded =~ "他作机密人物"

          assert [character] =
                   Enum.filter(
                     NovelCommon.RequestIR.Observation.usable_observations(ir),
                     &(&1.content["tool"] == "read_character_profile")
                   )

          assert [source] = character.source_refs
          source_ref = NovelCommon.RequestIR.json_value(source)["ref"]
          assert source_ref =~ "character:"
          args = initial_prose_args(work.id, "寒夜清账", "沈砚拨开油灯灯芯，在旧账册夹缝里摸到一张残页。")

          assert [key] = props["used_materials"]["items"]["enum"]
          assert is_binary(key)
          assert props["used_materials"]["description"] =~ "沈砚"
          args = Map.put(args, "used_materials", [key])

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "call-propose-1",
                 name: "propose_prose",
                 arguments: args
               }
             ]
           }}

        4 ->
          {:ok, %{content: "", tool_calls: [chapter_review("review-opening")]}}

        _ ->
          {:ok, %{content: "第一章的开头写好了，请看看。", tool_calls: []}}
      end
    end)

    assert {:ok, res} =
             run_turn(%{
               work_id: work.id,
               text: "结合已有角色写第一章开头"
             })

    Agent.stop(step_counter)

    assert res.turn_result["status"] == "completed"
    assert res.turn_result["deliveries"] == []
    assert res.turn_result["available_actions"] == []

    turn_id = res.turn_id

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "running",
                      "deliveries" => [pending],
                      "available_actions" => actions
                    }}

    assert pending["artifact_type"] == "prose_fragment"
    refute Map.has_key?(pending, "delivery_status")
    # New deliveries do not carry candidate actions; allowed effects are derived when asking.
    assert actions == []
    assert pending["payload"]["schema_version"] == "prose-candidate/v3"

    assert [%{"kind" => "character", "observation_refs" => ["observation:call-read-1"]}] =
             pending["payload"]["material_basis"]

    # 严格不变量：未采纳前权威章节表为零
    assert ReadingProjectionService.chapter_directory(work.id) == []
    assert WorkArchiveService.stats(work.id).words_total == 0
  end

  test "委托和提问权限来自实际请求，缺少来源或未答回执不能发题或等待", %{work: work} do
    Stub.set_handler(fn ir ->
      ask = Enum.find(ir.tools, &(&1.name == "ask_author"))
      refute Map.has_key?(ask.input_schema["properties"], "goal_quote")
      refute Map.has_key?(ask.input_schema["properties"], "question_refs")
      missing = put_in(ir.run.goal["source_ref"], "author_input:missing")
      args = ask_call("drift", "他喝什么茶？").arguments
      assert ask.input_schema["properties"]["mode"]["enum"] == ["register"]

      for bad <- [
            Map.delete(args, "mode"),
            Map.put(args, "after_answer", "finish"),
            Map.put(args, "mode", "ask_and_wait")
          ] do
        rejected =
          NovelApplication.AgentTools.execute("ask_author", bad, "ambiguous", %{
            work_id: work.id,
            actual_request: ir
          })

        assert rejected.observation.content["error_code"] == "invalid_wait_mode"
        assert is_nil(rejected.question) and is_nil(rejected[:wait])
      end

      rejected =
        NovelApplication.AgentTools.execute("ask_author", args, "drift", %{
          work_id: work.id,
          actual_request: missing
        })

      assert rejected.observation.content["error_code"] == "question_goal_required"
      assert is_nil(rejected.question)

      premature =
        NovelApplication.AgentTools.execute(
          "ask_author",
          %{"question" => "她喝什么茶？", "after_answer" => "continue"},
          "with-open",
          %{work_id: work.id, actual_request: ir, open_question_refs: ["question:open"]}
        )

      assert premature.observation.content["error_code"] == "question_group_required"

      blocked =
        NovelApplication.AgentTools.execute("ask_author", args, "waiting-register", %{
          work_id: work.id,
          actual_request: ir,
          wait_requested: true
        })

      assert blocked.observation.content["error_code"] == "invalid_question_input"
      assert is_nil(blocked.question)

      allowed =
        NovelApplication.AgentTools.execute(
          "ask_author",
          Map.put(args, "independent", true),
          "waiting-register-independent",
          %{work_id: work.id, actual_request: ir, wait_requested: true}
        )

      assert allowed.question["question"] == "他喝什么茶？"
      assert allowed.question["independent"] == true
      {:ok, %{content: "先选茶。", tool_calls: []}}
    end)

    assert {:ok, _} = run_turn(%{work_id: work.id, text: "只想定下来他喝什么茶。"})
    refute_received {:turn_result, %{"author_question" => _}}
  end

  test "普通讨论答后保留追问能力，已答引用不能再次等待，讨论不授权写入", %{work: work} do
    alias NovelCommon.RequestIR
    parent = self()
    title = "店主原来做什么？"
    answer = "以前教书。"

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "already-answered" in ids ->
          send(parent, {:guarded, ir})
          {:ok, %{content: "讨论到这里。", tool_calls: []}}

        "wait-for-author" in ids ->
          send(parent, {:resumed, ir})
          {:ok, %{content: "", tool_calls: [%{wait_call("finish") | id: "already-answered"}]}}

        "no-basis" in ids ->
          send(parent, {:still_asking, ir})
          {:ok, %{content: "", tool_calls: [wait_call("continue")]}}

        "job" in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [%{wait_call("continue", ["question:unknown"]) | id: "no-basis"}]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 name: "ask_author",
                 id: "job",
                 arguments: %{
                   "mode" => "register",
                   "question" => title,
                   "replies" => [
                     %{"answer" => answer, "effect" => "他熟悉学堂。"},
                     %{"answer" => "一直撑船。"}
                   ]
                 }
               }
             ]
           }}
      end
    end)

    {:ok, started} =
      AuthoringAgent.start_turn(%{work_id: work.id, text: "只聊书店的店主来历，等我选好，说一句对氛围的影响。"})

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert q["question"] == title
    assert Enum.map(q["options"], & &1["label"]) == [answer, "一直撑船。"]
    refute q["answer_scope"]
    assert_receive {:still_asking, before_reply}

    ref = q["question_ref"]

    assert %{
             content: %{
               "error_code" => "invalid_tool_arguments",
               "errors" => [
                 %{"path" => ["question_refs", 0], "rule" => "enum", "expected" => [^ref]}
               ]
             }
           } =
             Enum.find(
               RequestIR.Observation.visible_observations(before_reply),
               &(&1.call_id == "no-basis")
             )

    assert "question:q_" <> _ = ref

    assert [registered] =
             Enum.filter(
               RequestIR.Observation.visible_observations(before_reply),
               &(&1.content["tool"] == "ask_author" and &1.status == "ok")
             )

    assert registered.content["question_ref"] == ref
    assert Enum.map(registered.source_refs, &RequestIR.json_value(&1)["ref"]) == [ref]
    ask = Enum.find(before_reply.tools, &(&1.name == "ask_author"))
    assert ask.input_schema["properties"]["question_refs"]["items"]["enum"] == [ref]
    # 缺少登记回执时不开放等待分支。
    [stripped] =
      NovelApplication.QuestionInput.supply(%{before_reply | messages: []}, [], [], ask)

    refute Map.has_key?(stripped.input_schema["properties"], "question_refs")
    names = Enum.map(before_reply.tools, & &1.name)
    assert "ask_author" in names
    assert "propose_new_character" in names

    assert {:ok, _} =
             AuthoringAgent.answer_question(started.run_id, choose(q, "job", answer), scope)

    assert_receive {:resumed, ir}, 3000

    ask = Enum.find(ir.tools, &(&1.name == "ask_author"))
    assert ask != nil
    assert Map.has_key?(ask.input_schema["properties"], "after_answer")

    assert Enum.any?(ir.tools, &(&1.name == "propose_new_character"))

    assert List.last(Enum.filter(ir.messages, &(&1.role == "user"))).blocks
           |> hd()
           |> Map.fetch!(:text) == answer

    assert_receive {:guarded, after_call}, 3000

    assert Enum.any?(RequestIR.Observation.visible_observations(after_call), fn obs ->
             obs.call_id == "already-answered" and
               obs.content["error_code"] == "invalid_tool_arguments"
           end)

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)

    assert Enum.filter(
             NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
             & &1["pending"]
           ) == []
  end

  test "单题立即等答，Agent 按答复追问，finish 手输仍交回模型理解", %{work: work} do
    alias NovelCommon.RequestIR
    parent = self()
    goal = "她要去吗？如果去，坐哪趟车？只讨论。"

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "first" not in ids ->
          first = ask_call("first", "她要去吗？")
          {:ok, %{content: "", tool_calls: [immediate(first, "continue")]}}

        "next" not in ids ->
          send(parent, {:next, ir})
          ask = Enum.find(ir.tools, &(&1.name == "ask_author"))
          refute Map.has_key?(ask.input_schema["properties"], "question_refs")

          assert [
                   %{
                     content: %{
                       "question_ref" => ref,
                       "question_refs" => [ref],
                       "wait" => "awaiting_author"
                     }
                   }
                 ] =
                   RequestIR.Observation.visible_observations(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [immediate(choice_call("next", "那坐哪趟车？", "头班车。"), "finish")]
           }}

        true ->
          send(parent, {:handwritten, ir})
          {:ok, %{content: "好，坐头班车。", tool_calls: []}}
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: goal})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert {:ok, _} = AuthoringAgent.answer_question(run.run_id, reply_to(q, "yes", "去。"), scope)
    assert_receive {:next, ir}, 3000
    assert Enum.any?(ir.tools, &(&1.name == "ask_author"))
    assert Enum.any?(ir.tools, &(&1.name == "propose_verbatim_content"))
    assert_receive {:turn_result, %{"author_question" => next}}, 3000
    assert next["question"] == "那坐哪趟车？"
    refute next["answer_scope"]
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, _} =
             AuthoringAgent.answer_question(run.run_id, reply_to(next, "route", "头班车。"), scope)

    assert_receive {:handwritten, last}, 3000

    last_ask = Enum.find(last.tools, &(&1.name == "ask_author"))
    refute Map.has_key?(last_ask.input_schema["properties"], "question_refs")

    assert Jason.encode!(last.messages) =~ "author_input:route"
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)
  end

  test "已展示的普通题随主输入原位换题，新题接替原顺位等待", %{work: work} do
    alias NovelCommon.RequestIR
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end) do
        1 ->
          # 尚无本次主输入时，换题请求被拒绝，不关原题。
          refused =
            NovelApplication.AgentTools.execute(
              "ask_author",
              %{"replace_question_ref" => "question:unknown", "question" => "蓑衣挂哪里？"},
              "early-replace",
              %{
                work_id: work.id,
                actual_request: ir,
                open_questions: [],
                open_question_refs: []
              }
            )

          assert refused.observation.content["error_code"] == "replacement_failed"

          {:ok,
           %{
             content: "",
             tool_calls: [
               immediate(choice_call("ask", "蓑衣挂在哪里？", "挂在门后。"), "continue")
             ]
           }}

        2 ->
          send(parent, {:supplement, ir})
          ask = Enum.find(ir.tools, &(&1.name == "ask_author"))
          [old_ref] = ask.input_schema["properties"]["replace_question_ref"]["enum"]

          assert ask.input_schema["properties"]["mode"]["enum"] == ["register"]
          assert ask.input_schema["properties"]["independent"]["enum"] == [true]
          refute Map.has_key?(ask.input_schema["properties"], "after_answer")

          assert Enum.map(ask.input_schema["oneOf"], & &1["required"]) == [
                   ["question", "mode", "independent"],
                   ["replace_question_ref", "question"]
                 ]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "replace",
                 name: "ask_author",
                 arguments: %{
                   "replace_question_ref" => old_ref,
                   "question" => "小屋没有院子。蓑衣挂在门后，还是靠窗的墙上？",
                   "replies" => [
                     %{"answer" => "挂在门后。", "effect" => "门一开就会碰到蓑衣。"},
                     %{"answer" => "挂在靠窗的墙上。"}
                   ]
                 }
               }
             ]
           }}

        3 ->
          send(parent, {:after_answer, ir})
          {:ok, %{content: "那就按你说的写。", tool_calls: []}}
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先问蓑衣挂哪里，再写。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => old}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, %{goal_version: 1}} =
             AuthoringAgent.steer(
               run.run_id,
               %{turn_id: "no-yard", text: "小屋没有院子。", expected_goal_version: 1},
               scope
             )

    assert_receive {:supplement, _ir}, 3000
    assert_receive {:turn_result, %{"author_question" => replaced}}, 3000
    assert replaced["question_ref"] != old["question_ref"]
    assert replaced["question"] == "小屋没有院子。蓑衣挂在门后，还是靠窗的墙上？"
    assert Enum.map(replaced["options"], & &1["label"]) == ["挂在门后。", "挂在靠窗的墙上。"]
    assert Enum.map(replaced["options"], & &1["effect"]) == ["门一开就会碰到蓑衣。", nil]
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    {owner, _} = AuthoringAgent.runtime_owner(scope)
    %{state: state} = AuthoringAgent.runtime_snapshot(owner)
    assert state["open_question_refs"] == [replaced["question_ref"]]
    assert state["waiting_question_refs"] == [replaced["question_ref"]]

    assert {:ok, %{transcript: turns, open_author_question_turn_results: [open]}} =
             NovelApplication.WorkSessionService.show(work.id, run.session_id)

    assert open["author_question"]["question_ref"] == replaced["question_ref"]

    previous_ref = old["question_ref"]

    assert Enum.any?(turns, fn row ->
             match?(
               %{
                 "author_question" => %{
                   "question_ref" => ^previous_ref,
                   "status" => "closed",
                   "close_reason" => "superseded"
                 }
               },
               row.turn_result
             )
           end)

    assert {:ok, _} =
             AuthoringAgent.answer_question(run.run_id, choose(replaced, "door", "挂在门后。"), scope)

    assert_receive {:after_answer, after_answer}, 3000

    assert %{
             content: %{
               "tool" => "ask_author",
               "question_ref" => new_ref,
               "replaced_question_ref" => old_ref,
               "after_answer" => "continue",
               "wait" => "awaiting_author",
               "summary" => summary
             }
           } =
             Enum.find(
               RequestIR.Observation.visible_observations(after_answer),
               &(&1.call_id == "replace")
             )

    assert new_ref == replaced["question_ref"]
    assert old_ref == old["question_ref"]

    assert summary ==
             "已用#{new_ref}接替#{old_ref}的原顺位。其他题及未发内容保留，无需再次请求等待。"

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)
  end

  # Use the real short source and target references from this actual model request.
  defp verbatim_args(ir, predicate, fields, source_ref) do
    catalog = NovelApplication.VerbatimSource.catalog(ir, [])
    [{request_ref, _}] = Map.to_list(catalog.requests)
    ordinary = Enum.filter(ir.tools, &(&1.name == "propose_prose"))
    target = SessionHistory.supplied_creation_target(ir, ir)

    targets =
      NovelApplication.VerbatimTarget.catalog(
        ir,
        ordinary,
        SessionHistory.proposal_receipts(ir),
        target
      )

    [{target_ref, _}] = Enum.filter(targets, fn {_, option} -> predicate.(option) end)
    spec = Enum.find(ir.tools, &(&1.name == "propose_verbatim_content"))
    assert target_ref in spec.input_schema["properties"]["target"]["enum"]
    assert request_ref in spec.input_schema["properties"]["request_ref"]["enum"]
    input = %{"request_ref" => request_ref, "target" => target_ref, "source_fields" => fields}

    if map_size(catalog.sources) > 1 do
      [{key, _}] =
        Enum.filter(catalog.sources, fn {_, source} -> source.input.ref == source_ref end)

      Map.put(input, "author_content_source_ref", key)
    else
      input
    end
  end

  defp verbatim_character(ir, fields, source_ref) do
    verbatim_args(
      ir,
      &(&1.type == "character_seed" and &1.payload["profile_for"] == "new"),
      fields,
      source_ref
    )
  end

  test "作者原文字节真实也要核对登记要求，明确要求后可登记同会话原句", %{work: work} do
    alias NovelCommon.RequestIR
    text = "店主叫闻竹，柜上放一本旧书。"
    goal = "把刚才店主的名字按我说的原样登记。"
    ref = "author_input:story"

    cmd = fn id, args -> %{name: "propose_verbatim_content", id: id, arguments: args} end
    fields = %{"name" => %{"quote" => "闻竹"}}

    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      case ir.run.goal["source_ref"] do
        ^ref ->
          if "no-instruction" in ids do
            send(parent, {:rejected, ir})
            {:ok, %{content: "暂时只讨论这家店。", tool_calls: []}}
          else
            {:ok,
             %{
               content: "",
               tool_calls: [
                 cmd.(
                   "no-instruction",
                   Map.delete(verbatim_character(ir, fields, ref), "request_ref")
                 ),
                 cmd.(
                   "invented",
                   Map.put(verbatim_character(ir, fields, ref), "request_ref", "R-invented")
                 )
               ]
             }}
          end

        "author_input:register" ->
          catalog = NovelApplication.VerbatimSource.catalog(ir, [])
          [{instruction, %{input: %{text: ^goal}, key: current}}] = Map.to_list(catalog.requests)

          [{past, _}] =
            Enum.filter(catalog.sources, fn {_, source} -> source.input.ref == ref end)

          assert {:error, :author_source_required} =
                   NovelApplication.VerbatimSource.resolve(catalog, instruction, nil)

          assert {:ok, _, %{text: ^goal}, false} =
                   NovelApplication.VerbatimSource.resolve(catalog, instruction, current)

          assert {:ok, %{input: %{text: ^text}}, %{text: ^goal}, true} =
                   NovelApplication.VerbatimSource.resolve(catalog, instruction, past)

          if "authorized" in ids do
            send(parent, {:accepted, ir})
            {:ok, %{content: "已交给你看。", tool_calls: []}}
          else
            {:ok,
             %{
               content: "",
               tool_calls: [
                 cmd.(
                   "expired",
                   Map.put(verbatim_character(ir, fields, ref), "request_ref", "R-expired")
                 ),
                 cmd.("authorized", verbatim_character(ir, fields, ref))
               ]
             }}
          end
      end
    end)

    {:ok, first} = run_turn(%{work_id: work.id, text: text, turn_id: "story"})
    await_idle({work.id, first.session_id})
    assert_receive {:rejected, ir}

    assert [
             %{
               call_id: "no-instruction",
               content: %{
                 "errors" => [%{"path" => ["request_ref"], "rule" => "required"}]
               }
             },
             %{call_id: "invented", content: %{"error_code" => "invalid_tool_arguments"}}
           ] = RequestIR.Observation.visible_observations(ir)

    assert Enum.filter(
             NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
             & &1["pending"]
           ) == []

    {:ok, _} =
      run_turn(%{work_id: work.id, session_id: first.session_id, text: goal, turn_id: "register"})

    assert_receive {:accepted, ir}

    assert Enum.any?(
             RequestIR.Observation.visible_observations(ir),
             &match?(
               %{
                 call_id: "expired",
                 content: %{
                   "error_code" => "invalid_tool_arguments",
                   "errors" => [
                     %{
                       "path" => ["request_ref"],
                       "rule" => "enum"
                     }
                   ]
                 }
               },
               &1
             )
           )

    [entry] =
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert entry["payload"]["name"] == "闻竹"
    assert entry["payload"]["author_source"]["ref"] == ref
    assert entry["payload"]["author_source"]["request"]["ref"] == "author_input:register"
  end

  test "同句明确要求登记原话，author_verbatim 候选直接采纳一次", %{work: work} do
    alias NovelCommon.RequestIR

    text = "好，就照我刚才那句原话，把它登记成全书的规则：每逢大雾，渡船不载生人。"
    ref = "author_input:verbatim-write"
    quote = "每逢大雾，渡船不载生人。"
    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "verbatim-accept" in ids ->
          send(parent, {:after_accept, ir})
          {:ok, %{content: "已按原话写入。", tool_calls: []}}

        "verbatim-register" in ids ->
          [entry] =
            Enum.filter(
              NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
              & &1["pending"]
            )

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "verbatim-accept",
                 name: "accept_delivery",
                 arguments: %{"artifact_ref" => "artifact:" <> entry["artifact_id"]}
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "verbatim-register",
                 name: "propose_verbatim_content",
                 arguments:
                   verbatim_args(
                     ir,
                     &(&1.type == "world_setting" and &1.payload["category"] == "world_rule"),
                     %{"content" => %{"quote" => quote}},
                     ref
                   )
               }
             ]
           }}
      end
    end)

    assert {:ok, turn} = run_turn(%{work_id: work.id, turn_id: "verbatim-write", text: text})
    await_idle({work.id, turn.session_id})
    assert turn.turn_result["status"] == "completed"

    assert_receive {:after_accept, ir}

    assert Enum.any?(
             RequestIR.Observation.visible_observations(ir),
             &(&1.content["action_status"] == "adopted")
           )

    assert Enum.filter(
             NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
             & &1["pending"]
           ) == []

    assert {:ok, %{facts: [%{"data" => rule}]}} = WorkArchiveService.read(work.id, "rules")
    assert rule["type"] == "WORLD_RULE"
    assert rule["content"] == quote
  end

  test "概况原文标签沿真实工具交稿并按同一授权写入，原分隔与重复项保持", %{work: work} do
    alias NovelCommon.RequestIR
    tags = "奇幻、  江湖 / 奇幻"
    text = "把下面这段标签原样写进作品概况：" <> tags
    ref = "author_input:literal-profile-tags"

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "tag-accept" in ids ->
            []

          "tag-register" in ids ->
            [entry] =
              Enum.filter(
                NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
                & &1["pending"]
              )

            assert entry["payload"]["tags"] == tags
            assert NovelApplication.WorkArchiveService.profile(work.id).tags != tags

            [
              %{
                id: "tag-accept",
                name: "accept_delivery",
                arguments: %{"artifact_ref" => "artifact:" <> entry["artifact_id"]}
              }
            ]

          true ->
            catalog = NovelApplication.VerbatimSource.catalog(ir, [])

            [{request_ref, %{key: source_ref, input: %{ref: ^ref, text: ^text}}}] =
              Map.to_list(catalog.requests)

            assert {:ok, source, %{ref: ^ref}, false} =
                     NovelApplication.VerbatimSource.resolve(catalog, request_ref, nil)

            assert Map.keys(catalog.sources) == [source_ref]

            [spec] =
              Enum.filter(
                RequestIR.Tools.tool_specs(ir),
                &(&1.name == "propose_verbatim_content")
              )

            refute Map.has_key?(spec.input_schema["properties"], "author_content_source_ref")
            assert spec.input_schema["properties"]["request_ref"]["enum"] == [request_ref]
            refute Map.has_key?(spec.input_schema["properties"], "payload")

            assert source.input.text == text

            ordinary = Enum.filter(ir.tools, &(&1.name == "propose_prose"))

            targets =
              NovelApplication.VerbatimTarget.catalog(ir, ordinary, [], nil) |> Map.values()

            assert [%{optional: fields}] = Enum.filter(targets, &(&1.type == "work_profile"))
            assert "reader_blurb" in fields and "synopsis" not in fields
            settings = Enum.filter(targets, &(&1.type == "world_setting"))

            assert Enum.sort(Enum.map(settings, & &1.payload["category"])) ==
                     Enum.sort(NovelDomain.WorldSetting.categories())

            assert [%{required: ["name"], payload: %{"profile_for" => "new"}}] =
                     Enum.filter(targets, &(&1.type == "character_seed"))

            refute Enum.any?(targets, &(&1.type == "prose_fragment"))

            assert {:error, :invalid_author_selection} =
                     NovelApplication.VerbatimSource.selector(source, %{"whole" => true}, false)

            assert {:ok, %{"quote" => ^tags}} =
                     NovelApplication.VerbatimSource.selector(source, %{"quote" => tags}, false)

            validate = fn input ->
              NovelCommon.Contracts.ToolArgumentSchema.validate(
                %{name: "propose_verbatim_content", arguments: input},
                [spec]
              )
            end

            input =
              verbatim_args(
                ir,
                &(&1.type == "work_profile"),
                %{"tags" => %{"quote" => tags}},
                ref
              )

            assert :ok = validate.(input)

            assert {:error, _} =
                     validate.(put_in(input, ["source_fields", "tags"], [%{"quote" => tags}]))

            assert {:error, _} = validate.(Map.put(input, "payload", %{}))
            assert {:error, _} = validate.(Map.put(input, "narrative_role", "PROTAGONIST"))

            assert {:error, _} =
                     validate.(
                       put_in(input, ["source_fields", "tags"], %{
                         "quote" => tags,
                         "occurrence" => 1
                       })
                     )

            assert {:error, _} =
                     validate.(
                       put_in(input, ["source_fields", "tags"], %{"byte_range" => [0, 2]})
                     )

            setting =
              verbatim_args(
                ir,
                &(&1.type == "world_setting" and &1.payload["category"] == "world_rule"),
                %{"content" => %{"quote" => tags}, "tags" => [%{"quote" => "江湖"}]},
                ref
              )

            assert :ok = validate.(setting)
            character = verbatim_character(ir, %{"name" => %{"quote" => "江湖"}}, ref)
            assert :ok = validate.(Map.put(character, "narrative_role", "PROTAGONIST"))

            assert {:error, _} =
                     validate.(
                       put_in(character, ["source_fields", "narrative_role"], %{"quote" => "江湖"})
                     )

            [
              %{
                id: "tag-register",
                name: "propose_verbatim_content",
                arguments:
                  verbatim_args(
                    ir,
                    &(&1.type == "work_profile"),
                    %{"tags" => %{"quote" => tags}},
                    ref
                  )
              }
            ]
        end

      {:ok, %{content: if(calls == [], do: "已经写好了。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, run} = run_turn(%{work_id: work.id, turn_id: "literal-profile-tags", text: text})
    await_idle({work.id, run.session_id})
    assert run.turn_result["status"] == "completed"
    assert WorkArchiveService.profile(work.id).tags == tags

    assert [%{"outcome" => "accepted", "payload" => %{"tags" => ^tags}}] =
             NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries
  end

  test "同一输入的普通模型提案不能凭同一句话直接采纳", %{work: work} do
    alias NovelCommon.RequestIR

    text = "把这条规则写进书里：渡船每夜子时靠岸。"

    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "plain-accept" in ids ->
          send(parent, {:after_rejection, ir})
          {:ok, %{content: "尚未写入。", tool_calls: []}}

        "plain-propose" in ids ->
          [entry] =
            Enum.filter(
              NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
              & &1["pending"]
            )

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "plain-accept",
                 name: "accept_delivery",
                 arguments: %{"artifact_ref" => "artifact:" <> entry["artifact_id"]}
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "plain-propose",
                 name: "propose_new_world_rule",
                 arguments: %{
                   "request_confirmation" => false,
                   "title" => "夜航规则",
                   "content" => "渡船每夜子时靠岸。",
                   "used_materials" => []
                 }
               }
             ]
           }}
      end
    end)

    assert {:ok, turn} = run_turn(%{work_id: work.id, turn_id: "plain-proposal", text: text})
    await_idle({work.id, turn.session_id})

    assert_receive {:after_rejection, ir}

    assert Enum.any?(
             RequestIR.Observation.visible_observations(ir),
             &(&1.call_id == "plain-accept" and
                 &1.content["error_code"] == "tool_not_offered")
           )

    assert [_entry] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "rules")
  end

  test "委托与原文来自同一条消息，重复引文能定点订正，不能把整句指令当作作品", %{work: work} do
    alias NovelCommon.RequestIR
    request = "按下面的原句登记小传。"
    bio = "闻竹在书铺守了二十年。"
    ref = "author_input:literal"

    submit = fn ir, id, fields ->
      %{id: id, name: "propose_verbatim_content", arguments: verbatim_character(ir, fields, ref)}
    end

    fields = %{"name" => %{"quote" => "闻竹"}, "summary" => %{"quote" => bio}}
    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "fixed" in ids ->
          {:ok, %{content: "原稿已交付。", tool_calls: []}}

        "duplicate" in ids ->
          feedback = RequestIR.Observation.visible_observations(ir)
          send(parent, {:feedback, feedback})
          ambiguous = Enum.find(feedback, &(&1.call_id == "duplicate"))

          match =
            Enum.find(
              ambiguous.content["verbatim_ambiguity"]["matches"],
              &String.contains?(&1["label"], "姓名是闻竹")
            )

          assert match

          assert Enum.find(ir.tools, &(&1.name == "propose_verbatim_content")).description =~
                   match["ref"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               submit.(ir, "fixed", put_in(fields, ["name"], %{"ref" => match["ref"]}))
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               submit.(ir, "duplicate", fields),
               submit.(ir, "overlap", %{"name" => %{"quote" => request <> "姓名是闻竹。小传是" <> bio}})
             ]
           }}
      end
    end)

    {:ok, _} =
      run_turn(%{work_id: work.id, turn_id: "literal", text: request <> "姓名是闻竹。小传是" <> bio})

    assert_receive {:feedback, feedback}, 3000

    assert Enum.map(feedback, & &1.content["error_code"]) == [
             "ambiguous_author_selection",
             "instruction_in_content"
           ]

    [entry] =
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert entry["payload"]["name"] == "闻竹" and entry["payload"]["summary"] == bio
  end

  test "multiple delivered questions do not block independent work; only explicit wait suspends the run",
       %{work: work} do
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               choice_call("ask-tone", "第一章采用什么基调？", "冷峻悬疑"),
               ask_call("ask-view", "采用什么视角？")
             ]
           }}

        2 ->
          assert length(delivered_question_refs(ir)) == 2

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "independent-read", name: "read_archive", arguments: %{"facet" => "profile"}}
             ]
           }}

        3 ->
          assert "independent-read" in NovelCommon.RequestIR.call_ids(ir.messages)
          refs = delivered_question_refs(ir)
          {:ok, %{content: "", tool_calls: [wait_call("continue", refs)]}}

        4 ->
          encoded = Jason.encode!(ir.messages)
          assert encoded =~ "author_question_resolutions"
          assert encoded =~ "冷峻悬疑"
          assert encoded =~ "第三人称"
          {:ok, %{content: "收到基调与视角，继续按要求构思。", tool_calls: []}}

        _ ->
          flunk("unexpected model call")
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "准备开篇"})
    scope = {work.id, started.session_id}

    assert_receive {:turn_result,
                    %{
                      "status" => "running",
                      "author_question" => %{"question" => "第一章采用什么基调？"} = a
                    }},
                   2_000

    assert_receive {:turn_result,
                    %{"status" => "running", "author_question" => %{"question" => "采用什么视角？"} = b}},
                   2_000

    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 2_000
    assert Agent.get(calls, & &1) == 3

    {owner, _} = AuthoringAgent.runtime_owner(scope)

    assert %{state: %{"status" => "awaiting_author", "waiting_question_refs" => refs}} =
             AuthoringAgent.runtime_snapshot(owner)

    assert MapSet.new(refs) == MapSet.new([a["question_ref"], b["question_ref"]])

    assert AuthoringSessionLog.fetch_segment(started.run_id).header["transition_reason"]["code"] ==
             "author_decision_required"

    assert {:ok, %{open_author_question_turn_results: questions}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id, limit: 1)

    assert length(questions) == 2

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               reply_to(b, "too-soon", "第三人称"),
               scope
             )

    answer = choose(a, "reply-tone", "冷峻悬疑")

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               %{answer | expected_goal_version: 2},
               scope
             )

    assert {:ok,
            %{
              agent_run_state: %{
                "status" => "awaiting_author",
                "waiting_question_refs" => remaining
              }
            }} =
             AuthoringAgent.answer_question(started.run_id, answer, scope)

    assert remaining == [b["question_ref"]]

    assert {:error, :submission_conflict} =
             AuthoringAgent.answer_question(started.run_id, answer, scope)

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               %{answer | turn_id: "stale-reply"},
               scope
             )

    assert Agent.get(calls, & &1) == 3

    assert {:ok, %{question_wait: %{remaining: 1, question: "采用什么视角？"}}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id, limit: 1)

    assert {:ok, _} =
             AuthoringAgent.answer_question(
               started.run_id,
               reply_to(b, "reply-view", "第三人称"),
               scope
             )

    assert_receive {:turn_result, %{"status" => "completed"}}, 2_000
    await_idle(scope)
    assert Agent.get(calls, & &1) == 4
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "completed"

    assert Enum.count(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "user")
           ) == 3

    assert {:ok, %{open_author_question_turn_results: [], transcript: transcript}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    answered =
      for row <- transcript, %{"author_question" => q} <- [row.turn_result], do: q["status"]

    assert answered == ["answered", "answered"]
  end

  test "同批省略题号也不能抢先等答，手写答复待收齐后只交给模型一次", %{work: work} do
    parent = self()

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "present" not in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               ask_call("present", "有人来接吗？"),
               choice_call("bag", "箱子放在哪儿？", "放脚边。"),
               %{wait_call("finish") | id: "premature"}
             ]
           }}

        "wait-for-author" not in ids ->
          assert length(delivered_question_refs(ir)) == 2

          assert Enum.any?(
                   NovelCommon.RequestIR.Observation.visible_observations(ir),
                   &(&1.call_id == "premature" and
                       &1.content["error_code"] == "invalid_tool_arguments")
                 )

          {:ok, %{content: "", tool_calls: [wait_call("finish")]}}

        true ->
          send(parent, :submitted_answers)
          {:ok, %{content: "记下了。", tool_calls: []}}
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先问接站和安置行李。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => first}}, 3000
    assert_receive {:turn_result, %{"author_question" => second}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    reply = reply_to(first, "alone", "没人来。箱子放脚边。")

    assert {:ok, %{agent_run_state: view}} =
             AuthoringAgent.answer_question(run.run_id, reply, scope)

    assert view["open_question_refs"] == [second["question_ref"]]

    assert Enum.count(SessionHistory.load_messages(work.id, run.session_id), &(&1.role == "user")) ==
             1

    assert {:ok, _} =
             AuthoringAgent.answer_question(run.run_id, choose(second, "feet", "放脚边。"), scope)

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)

    assert for(
             %{role: "user", blocks: [%{text: t}]} <-
               SessionHistory.load_messages(work.id, run.session_id),
             do: t
           ) == ["先问接站和安置行李。", "没人来。箱子放脚边。", "放脚边。"]

    assert_received :submitted_answers
    refute_received :submitted_answers
  end

  test "按模型的等待次序逐题回答，跳过不算作答，接回保持次序和原草稿来源", %{work: work} do
    alias NovelApplication.WorkSessionService

    Stub.set_handler(fn ir ->
      case delivered_question_refs(ir) do
        [] ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               choice_call("a", "几点开门？", "清晨六点。"),
               choice_call("b", "谁来开门？", "妹妹。"),
               choice_call("c", "外面下雨吗？", "下着雨。")
             ]
           }}

        [a, b, c] ->
          {:ok, %{content: "", tool_calls: [wait_call("finish", [b, c, a])]}}
      end
    end)

    {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "三个问题逐一问我。"})
    scope = {work.id, started.session_id}

    questions =
      for _ <- 1..3 do
        assert_receive {:turn_result, %{"author_question" => q}}, 3000
        q
      end

    [a, b, c] = questions
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    {owner, _} = AuthoringAgent.runtime_owner(scope)
    %{state: state} = AuthoringAgent.runtime_snapshot(owner)
    assert state["open_question_refs"] == Enum.map([b, c, a], & &1["question_ref"])
    assert [%{"action_type" => "skip_question"} = skip] = state["available_actions"]
    assert skip["question_ref"] == b["question_ref"]

    assert {:error, :question_changed} =
             AuthoringAgent.skip_question(
               started.run_id,
               Map.put(skip, "question_ref", a["question_ref"]),
               scope
             )

    assert {:ok, skipped} = AuthoringAgent.skip_question(started.run_id, skip, scope)
    assert skipped["open_question_refs"] == Enum.map([c, a, b], & &1["question_ref"])
    assert {:error, :question_changed} = AuthoringAgent.skip_question(started.run_id, skip, scope)

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(started.run_id, reply_to(b, "wrong", "妹妹"), scope)

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "later")

    assert Enum.count(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "user")
           ) == 1

    GenServer.stop(owner, :normal)
    await_idle(scope)

    assert {:ok, %{question_wait: %{question: "外面下雨吗？"}}} =
             WorkSessionService.show(work.id, started.session_id)

    assert {:ok, %{"run_id" => fresh, "open_question_refs" => order}} =
             AuthoringAgent.resume_questions(started.run_id, scope)

    restored =
      for _ <- 1..3, into: %{} do
        assert_receive {:turn_result, %{"author_question" => q}}, 3000
        {q["question_ref"], q}
      end

    assert Enum.map(order, &restored[&1]["origin_ref"]) ==
             Enum.map([c, a, b], & &1["question_ref"])

    for {ref, text} <- Enum.zip(order, ["下着雨。", "清晨六点。", "妹妹。"]) do
      assert {:ok, _} =
               AuthoringAgent.answer_question(
                 fresh,
                 choose(restored[ref], "ans-" <> ref, text),
                 scope
               )
    end

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)

    assert {:ok, %{open_author_question_turn_results: [], question_wait: nil}} =
             WorkSessionService.show(work.id, started.session_id)
  end

  test "中断后另开目标，只给当前轮的题，旧提问与原始投递仍能回看", %{work: work} do
    alias NovelApplication.WorkSessionService

    Stub.set_handler(fn _ ->
      {:ok, %{content: "", tool_calls: [immediate(ask_call("ship", "何时开船？"), "finish")]}}
    end)

    input = %{work_id: work.id, text: "先问船期", turn_id: "first-ship"}
    assert {:ok, first} = AuthoringAgent.start_turn(input)
    scope = {work.id, first.session_id}
    assert_receive {:turn_result, %{"author_question" => old}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    {owner, prior} = AuthoringAgent.runtime_owner(scope)
    GenServer.stop(owner, :normal)
    await_idle(scope)

    assert {:ok, next} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               session_id: first.session_id,
               text: "换一条船，重新问船期"
             })

    assert_receive {:turn_result, %{"author_question" => current}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert current["run_id"] == next.run_id

    assert {:ok, %{run_id: ^prior, action_status: "received"}} =
             AuthoringAgent.submission_receipt(scope, input.turn_id)

    assert {:ok, view} = WorkSessionService.show(work.id, first.session_id)
    assert {:ok, _} = AuthoringAgent.cancel(next.run_id, scope)
    await_idle(scope)

    original = Enum.find(view.transcript, &(get_in(&1.turn_result, ["author_question"]) == old))
    assert original.turn_result["agent_run"]["run_id"] == prior
    refute Map.has_key?(original.turn_result["agent_run"], "runtime_live")
    refute Map.has_key?(original.turn_result["agent_run"], "run_mode")
    assert Enum.map(view.open_author_question_turn_results, & &1["author_question"]) == [current]
    assert view.question_wait.run_id == next.run_id
    assert {:error, :question_changed} = AuthoringAgent.resume_questions(prior, scope)
  end

  test "中断后接回第二题，前一题的实际答复不必重说，失效的按钮不能重放", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelApplication.WorkSessionService
    first = "船家后天入夜来接沈砚。"
    second = "船家不知道当票的来历。"
    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "settled" in ids ->
          {:ok, %{content: "后天入夜，船靠了岸。", tool_calls: []}}

        "ship" in ids and "wait-for-author" not in ids ->
          {:ok, %{content: "", tool_calls: [wait_call("continue")]}}

        "ship" in ids ->
          send(parent, {:continued, self(), ir.messages})

          receive do
            :finish_replay_check -> :ok
          after
            3000 -> flunk("未核对接回前的原投递")
          end

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "settled",
                 name: "record_author_decisions",
                 arguments: %{
                   "author_content_source_ref" => "author_input:arrival",
                   "items" => [
                     %{
                       "statement" => %{"quote" => first},
                       "scope" => %{"kind" => "work"}
                     }
                   ]
                 }
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               ask_call("ship", "何时接船？"),
               ask_call("ticket", "知道当票来历吗？")
             ]
           }}
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "两件事都定好再继续写。"})
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => a}}, 3000
    assert_receive {:turn_result, %{"author_question" => b}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, _} =
             AuthoringAgent.answer_question(started.run_id, reply_to(a, "arrival", first), scope)

    refute_received {:continued, _, _}
    {owner, _} = AuthoringAgent.runtime_owner(scope)
    :ok = GenServer.stop(owner, :normal)
    await_idle(scope)

    assert {:ok, %{action_status: "saved"}} = AuthoringAgent.submission_receipt(scope, "arrival")

    assert {:error, :submission_conflict} =
             AuthoringAgent.answer_question(started.run_id, reply_to(a, "arrival", "另一天。"), scope)

    assert {:ok, %{question_wait: %{remaining: 1, changed: false, question: "知道当票来历吗？"}}} =
             WorkSessionService.show(work.id, started.session_id, limit: 1)

    assert {:ok, %{"run_id" => fresh, "status" => "awaiting_author"}} =
             AuthoringAgent.resume_questions(started.run_id, scope)

    refute fresh == started.run_id
    assert_receive {:turn_result, %{"author_question" => next}}, 3000
    assert next["origin_ref"] == b["question_ref"]
    refute next["question_ref"] == b["question_ref"]

    assert {:error, :submission_conflict} =
             AuthoringAgent.answer_question(fresh, reply_to(a, "arrival", first), scope)

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(fresh, reply_to(b, "late", "知道"), scope)

    refute_received {:continued, _, _}

    assert {:ok, _} =
             AuthoringAgent.answer_question(fresh, reply_to(next, "answer", second), scope)

    assert_receive {:continued, worker, messages}, 3000

    assert {:ok, %{run_id: ^fresh, action_status: "received"}} =
             AuthoringAgent.submission_receipt(scope, "arrival")

    send(worker, :finish_replay_check)

    assert for(%{role: "user", blocks: [%{text: text}]} <- messages, do: text) == [
             "两件事都定好再继续写。",
             first,
             second
           ]

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)

    assert {:ok, %{facts: [%{"data" => %{"statement" => ^first}}]}} =
             WorkArchiveService.read(work.id, "decisions")

    assert {:ok, %{question_wait: nil, open_author_question_turn_results: []}} =
             WorkSessionService.show(work.id, started.session_id)

    assert {:error, :question_changed} = AuthoringAgent.resume_questions(started.run_id, scope)
  end

  test "指定旧稿查证只读并保留真实原话，不能跨作品或悄悄改用另一稿", %{work: work} do
    {row, action} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        initial_prose_fixture(work.id, "秤", "前文。\n他拿走布。\n末句。")
      )

    ref = "artifact:" <> action["target_ref"]

    review = %{
      "candidate_ref" => ref,
      "source_turn_ref" => row.turn_id,
      "read_only" => true,
      "byte_range" => [10, 25]
    }

    params = %{work_id: work.id, text: "这里到底拿了什么？", turn_id: "read-again", material: review}
    {:ok, other} = WorkService.create(%{title: "同名"})

    assert {:error, :candidate_revision_unavailable} =
             AuthoringAgent.start_turn(%{params | work_id: other.id})

    parent = self()

    Stub.set_handler(fn ir ->
      send(parent, {:read_only, ir})
      {:ok, %{content: "是布。", tool_calls: []}}
    end)

    assert {:ok, _} = run_turn(params)
    assert_receive {:read_only, ir}
    refute Enum.any?(ir.tools, &(&1.name == "propose_prose"))
    assert [context] = manuscript_contexts(ir)
    assert context =~ "仅查证、讨论或试读"
    assert context =~ ref
    assert context =~ "选段原字已随本次附稿提供"
    refute context =~ "他拿走布。"
    assert {:ok, wire} = NovelCommon.RequestIR.Projection.project(ir, "chat_completions")
    assert Jason.encode!(wire) =~ "【应用数据 · 当前稿件及版本】"

    assert Enum.any?(ir.messages, fn message ->
             Enum.any?(
               message.blocks,
               &match?(
                 %{
                   content: %{
                     "context" => %{
                       "material" => %{
                         "candidate_ref" => ^ref,
                         "selection" => %{
                           "start_byte" => 10,
                           "end_byte" => 25,
                           "selected_text" => "他拿走布。"
                         }
                       }
                     }
                   }
                 },
                 &1
               )
             )
           end)

    assert {:ok, _} = run_turn(%{work_id: work.id, text: "聊聊人物性格。", turn_id: "unrelated"})
    assert_receive {:read_only, unrelated}
    assert manuscript_contexts(unrelated) == []
  end

  test "同名两稿，先选乙再读甲不会切换所指或把甲的已读覆盖算给乙", %{work: work} do
    alias NovelCommon.RequestIR

    {_, first} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        initial_prose_fixture(work.id, "船票", "她留在码头。")
      )

    {row, second} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        initial_prose_fixture(work.id, "船票", "她跟着姐姐上船。")
      )

    a = "artifact:" <> first["target_ref"]
    b = "artifact:" <> second["target_ref"]
    material = %{"candidate_ref" => b, "source_turn_ref" => row.turn_id}

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)
      assert [context] = manuscript_contexts(ir)
      assert context =~ b
      refute context =~ a

      cond do
        "read-b" in ids ->
          assert context =~ "最新作者发言后已读全同版原文"
          assert prose = Enum.find(ir.tools, &(&1.name == "propose_prose"))
          refute "create" in prose.input_schema["properties"]["mode"]["enum"]

          [page] =
            Enum.filter(RequestIR.Observation.usable_observations(ir), &(&1.call_id == "read-b"))

          hash = page.content["base_hash"]

          args = %{
            "mode" => "replace_candidate",
            "candidate_ref" => b,
            "candidate_base_hash" => hash,
            "body" => "改好的一稿。",
            "used_materials" => [],
            "purpose" => "deliver",
            "request_confirmation" => false
          }

          allowed = %{name: "propose_prose", call_id: "check-bound", arguments: args}
          assert NovelApplication.AgentTools.rejected_calls(ir, [allowed]) == %{}
          wrong = put_in(allowed.arguments["candidate_ref"], a)

          assert Map.has_key?(
                   NovelApplication.AgentTools.rejected_calls(ir, [wrong]),
                   "check-bound"
                 )

          {:ok, %{content: "乙稿比较好。", tool_calls: []}}

        "read-a" in ids ->
          refute Enum.any?(ir.tools, &(&1.name == "propose_prose"))
          refute context =~ "同版原文已实际读全"
          assert context =~ "尚未供给所指稿的完整原件"

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{name: "read_delivery", id: "read-b", arguments: %{"artifact_ref" => b}}
             ]
           }}

        "find-a" not in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{name: "search_deliveries", id: "find-a", arguments: %{"query" => "她留在码头"}}
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{name: "read_delivery", id: "read-a", arguments: %{"artifact_ref" => a}}
             ]
           }}
      end
    end)

    assert {:ok, _} =
             run_turn(%{work_id: work.id, text: "我想沿第二稿写，先看看第一稿的收尾。", material: material})
  end

  test "不同稿件完整与局部阅读的可改操作绑定实际版本和片段", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelCommon.Contracts.ToolArgumentSchema

    long = String.duplicate("她望向窗外。\n", 1400)
    short = "她收了伞。\n他站在门口。"

    {_, a} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        Map.put(initial_prose_fixture(work.id, "船票", long), :source_tool_result_ref, "call:long")
      )

    {_, b} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        Map.put(
          initial_prose_fixture(work.id, "船票", short),
          :source_tool_result_ref,
          "call:short"
        )
      )

    a_ref = "artifact:" <> a["target_ref"]
    b_ref = "artifact:" <> b["target_ref"]

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "review-rewrite-b" in ids ->
          assert Enum.any?(
                   SessionHistory.proposal_receipts(ir),
                   &(&1.content["status"] == "delivered")
                 )

          {:ok, %{content: "乙稿重写好了。", tool_calls: []}}

        "rewrite-b" in ids ->
          {:ok, %{content: "", tool_calls: [chapter_review("review-rewrite-b")]}}

        "partial-a" in ids and "complete-b" in ids ->
          [apage] =
            Enum.filter(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "partial-a")
            )

          [bpage] =
            Enum.filter(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "complete-b")
            )

          assert is_integer(apage.next_offset)
          assert is_nil(bpage.next_offset)
          ahash = apage.content["base_hash"]
          bhash = bpage.content["base_hash"]
          a_segments = for %{"kind" => "text", "ref" => ref} <- apage.content["segments"], do: ref
          b_segments = for %{"kind" => "text", "ref" => ref} <- bpage.content["segments"], do: ref
          [a_only | _] = a_segments -- b_segments
          spec = Enum.find(ir.tools, &(&1.name == "propose_prose"))

          common = %{
            "used_materials" => [],
            "purpose" => "deliver",
            "request_confirmation" => false
          }

          rewrite =
            Map.merge(common, %{
              "mode" => "replace_candidate",
              "candidate_ref" => b_ref,
              "candidate_base_hash" => bhash,
              "body" => "她把伞递给妹妹。"
            })

          local =
            Map.merge(common, %{
              "mode" => "revise_candidate_segments",
              "candidate_ref" => a_ref,
              "candidate_base_hash" => ahash,
              "items" => [
                %{
                  "operation" => "replace_text",
                  "target_segment_refs" => [a_only],
                  "body" => "她回头。"
                }
              ]
            })

          valid = fn args ->
            ToolArgumentSchema.validate(%{name: "propose_prose", arguments: args}, [spec])
          end

          assert :ok = valid.(rewrite)
          assert :ok = valid.(local)

          assert {:error, _} =
                   valid.(
                     Map.merge(rewrite, %{
                       "candidate_ref" => a_ref,
                       "candidate_base_hash" => ahash
                     })
                   )

          assert {:error, _} = valid.(Map.put(rewrite, "candidate_base_hash", ahash))

          assert {:error, _} =
                   valid.(
                     Map.merge(local, %{"candidate_ref" => b_ref, "candidate_base_hash" => bhash})
                   )

          {:ok,
           %{
             content: "",
             tool_calls: [%{name: "propose_prose", id: "rewrite-b", arguments: rewrite}]
           }}

        "find-drafts" not in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{name: "search_deliveries", id: "find-drafts", arguments: %{"query" => "船票"}}
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{name: "read_delivery", id: "partial-a", arguments: %{"artifact_ref" => a_ref}},
               %{name: "read_delivery", id: "complete-b", arguments: %{"artifact_ref" => b_ref}}
             ]
           }}
      end
    end)

    assert {:ok, finished} = run_turn(%{work_id: work.id, text: "甲稿先留着，乙稿重新写一个短些的结尾。"})
    assert finished.turn_result["status"] == "completed"
    deliveries = NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries

    assert Enum.find(deliveries, &(&1["artifact_id"] == a["target_ref"]))["payload"]["body"] ==
             long

    assert Enum.any?(
             deliveries,
             &(&1["payload"]["body"] == "她把伞递给妹妹。" and
                 &1["revision_source"]["artifact_ref"] == b_ref)
           )
  end

  test "末尾视图即使确实包含短稿全文，也不得作为整稿改写资格", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelApplication.{AgentTools, ProseTool}
    original = "她离开渡口。\n他望着船。"

    {_, action} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        Map.put(
          initial_prose_fixture(work.id, "短稿", original),
          :source_tool_result_ref,
          "call:ending-fixture"
        )
      )

    ref = "artifact:" <> action["target_ref"]
    hash = NovelDomain.ProseCandidate.body_hash(original)

    rewrite = %{
      id: "rewrite",
      name: "propose_prose",
      arguments: %{
        "mode" => "replace_candidate",
        "purpose" => "deliver",
        "request_confirmation" => false,
        "candidate_ref" => ref,
        "candidate_base_hash" => hash,
        "body" => "两人一起上了船。",
        "used_materials" => []
      }
    }

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "review-whole" in ids ->
            []

          "rewrite" in ids ->
            [chapter_review("review-whole")]

          "whole" in ids ->
            assert AgentTools.rejected_calls(ir, [
                     %{name: rewrite.name, call_id: rewrite.id, arguments: rewrite.arguments}
                   ]) == %{}

            [rewrite]

          "ending" in ids ->
            page =
              Enum.find(RequestIR.Observation.usable_observations(ir), &(&1.call_id == "ending"))

            assert Enum.map_join(page.content["segments"], & &1["text"]) == original
            assert page.content["view"] == "ending"
            refute NovelApplication.ProseInput.manuscript_read_coverage(ir, ref, hash)

            assert Map.has_key?(
                     AgentTools.rejected_calls(ir, [
                       %{name: rewrite.name, call_id: rewrite.id, arguments: rewrite.arguments}
                     ]),
                     rewrite.id
                   )

            context = %{work_id: work.id, session_id: ir.run.session_id, actual_request: ir}

            assert {:error, :candidate_read_required} =
                     ProseTool.prepare(
                       Map.drop(rewrite.arguments, ["purpose", "request_confirmation"]),
                       context
                     )

            [%{id: "whole", name: "read_delivery", arguments: %{"artifact_ref" => ref}}]

          "find" in ids ->
            [
              %{
                id: "ending",
                name: "read_delivery",
                arguments: %{"artifact_ref" => ref, "view" => "ending"}
              }
            ]

          true ->
            [%{id: "find", name: "search_deliveries", arguments: %{"query" => "短稿"}}]
        end

      {:ok, %{content: if(calls == [], do: "新稿写好了。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, result} = run_turn(%{work_id: work.id, text: "看看这稿结尾，然后整篇重新写一下。"})
    assert result.turn_result["status"] == "completed"

    assert Enum.any?(
             NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
             &(&1["payload"]["body"] == "两人一起上了船。" and
                 &1["revision_source"]["artifact_ref"] == ref)
           )
  end

  # A direct native read test must use a real supplied search observation, not
  # a server-only artifact ID that the authoring model has never seen.
  defp lookup_delivery_context(work, session, query) do
    alias NovelCommon.RequestIR
    alias NovelApplication.{AgentTools, DeliveryRead, DeliverySearch}

    run = %{
      work_id: work,
      session_id: session,
      run_id: "lookup-run",
      parent_turn_ref: "lookup",
      goal: %{"source_ref" => "author_input:lookup", "version" => 1}
    }

    messages = [
      RequestIR.message(:user, :author, [RequestIR.text_block("找旧稿")], %{
        source_refs: [%{ref: "author_input:lookup"}]
      })
    ]

    build = fn messages ->
      source =
        RequestIR.new(%{
          context_scope: :session,
          run: run,
          system: RequestIR.system_envelope("创作"),
          messages: RequestIR.MessageCoverage.annotate(messages, run),
          tools: AgentTools.specs()
        })

      {:ok, selected} = RequestIR.Transcript.select_supply(source)

      %{
        selected
        | tools:
            Enum.flat_map(selected.tools, fn
              %{name: "search_deliveries"} -> [DeliverySearch.spec(selected)]
              %{name: "read_delivery"} -> DeliveryRead.supply(selected, [], [], nil)
              spec -> [spec]
            end)
      }
    end

    args = %{"query" => query}
    context = %{work_id: work, session_id: session, actual_request: build.(messages)}

    assert %{observation: %{status: "ok"} = result} =
             AgentTools.execute("search_deliveries", args, "find", context)

    messages =
      messages ++
        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block("search_deliveries", args, "find", "search_deliveries/v1")
          ]),
          RequestIR.message(:tool, :tool_result, [RequestIR.Observation.block("find", result)])
        ]

    %{context | actual_request: build.(messages)}
  end

  defp manuscript_contexts(ir) do
    for %{role: "scope_update", blocks: [%{content: content}]} = message <-
          NovelCommon.RequestIR.supplied_messages(ir),
        Map.has_key?(content, "current_manuscript_text") or
          Map.has_key?(content, "current_prose_review"),
        do: NovelCommon.RequestIR.Content.scope_update_text(message)
  end

  test "三类提案共用实际取材，只补交付选择时保留原稿与材料", %{work: work} do
    alias NovelCommon.RequestIR
    target = known_apprentice(work)
    body = "  徐弦听见钟响。\r\n\r\n他放下锉刀。"
    original = initial_prose_args(work.id, "钟声", body)
    proposal = fn id, args -> %{id: id, name: "propose_prose", arguments: args} end

    Stub.set_handler(fn ir ->
      observations = RequestIR.Observation.visible_observations(ir)
      last = List.last(observations)

      calls =
        case last && last.call_id do
          "dir" ->
            materials =
              for spec <- ir.tools,
                  spec.name in ~w(propose_prose propose_new_character propose_new_world_rule),
                  do: spec.input_schema["properties"]["used_materials"]

            assert [schema, schema, schema] = materials
            assert %{"items" => %{"type" => "string", "enum" => [key]}} = schema
            args = %{original | "used_materials" => [key]}
            [proposal.("first", Map.put(args, "after_answer", "continue"))]

          "first" ->
            assert %{"correction_ref" => ref, "summary" => summary} = last.content
            assert summary =~ "request_confirmation"
            refute summary =~ "used_materials"
            [proposal.("extra", %{"correction_of" => ref, "used_materials" => []})]

          "extra" ->
            assert last.status == "unavailable"
            assert SessionHistory.proposal_receipts(ir) == []
            ref = Enum.find(observations, &(&1.call_id == "first")).content["correction_ref"]
            [proposal.("fixed", %{"correction_of" => ref, "request_confirmation" => false})]

          "fixed" ->
            assert last.status == "ok"
            [chapter_review("review-fixed")]

          "review-fixed" ->
            spec = Enum.find(ir.tools, &(&1.name == "propose_new_world_rule"))
            [key] = spec.input_schema["properties"]["used_materials"]["items"]["enum"]

            [
              %{
                name: "propose_new_world_rule",
                id: "rule",
                arguments: %{
                  "request_confirmation" => false,
                  "content" => "钟铺学徒须听钟收工。",
                  "used_materials" => [key]
                }
              }
            ]

          "rule" ->
            assert last.status == "ok"
            []

          _ ->
            [
              %{id: "source", name: "read_author_decisions", arguments: %{"view" => "decisions"}},
              %{id: "dir", name: "read_archive", arguments: %{"facet" => "structure"}}
            ]
        end

      {:ok, %{content: if(calls == [], do: "请看两稿。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, res} = run_turn(%{work_id: work.id, text: "按学徒设定写开篇和铺规，只看稿。"})
    assert res.turn_result["status"] == "completed"
    drafts = NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries
    assert [prose, rule] = Enum.sort_by(drafts, & &1["artifact_type"])
    assert prose["artifact_type"] == "prose_fragment"
    assert rule["artifact_type"] == "world_setting"
    assert prose["payload"]["body"] == body

    for draft <- drafts do
      assert draft["pending"]
      assert [basis] = draft["payload"]["material_basis"]
      assert basis["ref"] == target["decision_ref"]
      assert basis["observation_refs"] == ["observation:source"]
    end

    assert ReadingProjectionService.chapter_directory(work.id) == []
  end

  test "连续补正交付选择与材料，只交原件一次，沿用确认要求", %{work: work} do
    alias NovelCommon.RequestIR
    body = "  檐外，有人敲门。\r\n\r\n“是我。”  "

    original =
      initial_prose_args(work.id, "来客", body)
      |> Map.delete("request_confirmation")
      |> Map.put("used_materials", ["目录"])

    call = fn id, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: "propose_prose", arguments: args}]}}
    end

    Stub.set_handler(fn ir ->
      last = List.last(RequestIR.Observation.visible_observations(ir))
      assert SessionHistory.proposal_receipts(ir) == []

      case last && last.call_id do
        nil ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "dir", name: "read_archive", arguments: %{"facet" => "structure"}}
             ]
           }}

        "dir" ->
          call.("first", original)

        "first" ->
          assert %{"correction_ref" => ref, "errors" => errors} = last.content
          assert Enum.any?(errors, &(&1["path"] == ["request_confirmation"]))
          assert Enum.any?(errors, &(&1["path"] == ["used_materials"]))

          call.("choice", %{
            "correction_of" => ref,
            "request_confirmation" => true,
            "after_answer" => "finish"
          })

        "choice" ->
          assert %{"correction_ref" => ref, "summary" => summary} = last.content
          assert summary =~ "used_materials"
          refute summary =~ "request_confirmation"

          assert [^original, patch] =
                   for(
                     msg <- RequestIR.supplied_messages(ir),
                     %{type: "tool_call", name: "propose_prose", arguments: input} <- msg.blocks,
                     do: input
                   )

          refute Map.has_key?(patch, "body")
          assert patch["correction_of"] != ref

          assert [^ref] =
                   Enum.find(ir.tools, &(&1.name == "propose_prose")).input_schema["properties"][
                     "correction_of"
                   ]["enum"]

          call.("fixed", %{"correction_of" => ref, "used_materials" => []})

        "fixed" ->
          {:ok, %{content: "", tool_calls: [chapter_review("review-fixed")]}}
      end
    end)

    assert {:ok, res} = run_turn(%{work_id: work.id, text: "写一稿，问我是否采用。"})
    assert res.turn_result["status"] == "awaiting_author"
    assert_receive {:turn_result, %{"author_question" => %{"source_tool_result_ref" => "fixed"}}}

    assert [draft] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert draft["payload"]["body"] == body
    assert ReadingProjectionService.chapter_directory(work.id) == []
  end

  test "已生成正文缺交付意图与材料字段时原样补正，不自动决定是否写入", %{work: work} do
    alias NovelCommon.RequestIR
    body = "  药摊上只有一盏灯。\r\n\r\n她抬头。  "

    original =
      initial_prose_args(work.id, "灯", body)
      |> Map.drop(~w(purpose request_confirmation used_materials))

    proposal = fn id, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: "propose_prose", arguments: args}]}}
    end

    Stub.set_handler(fn ir ->
      last = List.last(RequestIR.Observation.visible_observations(ir))

      case last && last.call_id do
        nil ->
          proposal.("missing_intent", original)

        "missing_intent" ->
          assert %{"correction_ref" => ref, "errors" => errors} = last.content
          assert Enum.any?(errors, &(&1["path"] == ["purpose"]))
          assert Enum.any?(errors, &(&1["path"] == ["used_materials"]))
          assert SessionHistory.proposal_receipts(ir) == []

          proposal.("fixed", %{
            "correction_of" => ref,
            "purpose" => "deliver",
            "request_confirmation" => false,
            "used_materials" => []
          })

        "fixed" ->
          assert last.status == "ok", inspect(last.content)
          assert SessionHistory.proposal_receipts(ir) == []
          {:ok, %{content: "", tool_calls: [chapter_review("review-fixed")]}}

        "review-fixed" ->
          assert [%{source_tool_result_ref: "fixed"}] = SessionHistory.proposal_receipts(ir)
          {:ok, %{content: "请读这一稿。", tool_calls: []}}
      end
    end)

    assert {:ok, res} = run_turn(%{work_id: work.id, text: "写第一章给我看看。"})
    assert res.turn_result["status"] == "completed"

    assert [draft] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert draft["payload"]["body"] == body
    assert ReadingProjectionService.chapter_directory(work.id) == []
  end

  test "补正不能夹带改稿、改为提问或重复交付", %{work: work} do
    alias NovelCommon.RequestIR
    original = initial_prose_args(work.id, "来客", "门外只有一双鞋。")
    proposal = fn id, args -> %{id: id, name: "propose_prose", arguments: args} end

    Stub.set_handler(fn ir ->
      observations = RequestIR.Observation.visible_observations(ir)
      last = List.last(observations)

      calls =
        case last && last.call_id do
          nil ->
            [%{id: "dir", name: "read_archive", arguments: %{"facet" => "structure"}}]

          "dir" ->
            [proposal.("first", Map.put(original, "used_materials", ["旧材料"]))]

          "first" ->
            assert %{"correction_ref" => ref} = last.content
            args = %{"correction_of" => ref, "used_materials" => []}

            [
              proposal.("changed", Map.put(args, "body", "被换掉。")),
              proposal.(
                "ask",
                Map.merge(args, %{"request_confirmation" => true, "after_answer" => "finish"})
              )
            ]

          "ask" ->
            assert SessionHistory.proposal_receipts(ir) == []
            ref = Enum.find(observations, &(&1.call_id == "first")).content["correction_ref"]
            args = %{"correction_of" => ref, "used_materials" => []}
            [proposal.("copy", args), proposal.("duplicate", args)]

          "duplicate" ->
            assert SessionHistory.proposal_receipts(ir) == []
            ref = Enum.find(observations, &(&1.call_id == "first")).content["correction_ref"]
            [proposal.("correct", %{"correction_of" => ref, "used_materials" => []})]

          "correct" ->
            assert last.status == "ok", inspect(last.content)
            [chapter_review("review-correct")]

          "review-correct" ->
            spec = Enum.find(ir.tools, &(&1.name == "propose_prose"))
            refute Map.has_key?(spec.input_schema["properties"], "correction_of")
            ref = Enum.find(observations, &(&1.call_id == "first")).content["correction_ref"]
            [proposal.("replay", %{"correction_of" => ref, "used_materials" => []})]

          "replay" ->
            assert last.status == "unavailable"
            assert [%{source_tool_result_ref: "correct"}] = SessionHistory.proposal_receipts(ir)
            []
        end

      {:ok, %{content: if(calls == [], do: "请读。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, res} = run_turn(%{work_id: work.id, text: "只给我看。"})
    assert res.turn_result["status"] == "completed"

    assert [draft] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert draft["payload"]["body"] == original["body"]
    assert ReadingProjectionService.chapter_directory(work.id) == []
  end

  test "插章补正只补缺失的相邻章，合并取材修正，不得改投", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelDomain.{ProseCreation, ProseCandidate, StructureProposal}

    assert {:ok, %{"chapter_id" => left}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "空票", "他取了票。"))

    a = "chapter:" <> left
    {:ok, state} = NovelPersistence.WorkStructureRepo.slot_snapshot(work.id)

    target = %{
      "kind" => "after_chapter",
      "after_chapter_ref" => a,
      "chapter_title" => "回声",
      "scene_title" => "靠岸"
    }

    {:ok, args} =
      ProseCreation.creation_input(state, %{
        "mode" => "create",
        "target" => target,
        "body" => "他下了船。"
      })

    {:ok, plan} = StructureProposal.prepare(state, args["structure"])
    plan = %{plan | payload: NovelPersistence.DataCase.qualify_structure_fixture(plan.payload)}
    {:ok, prepared} = ProseCreation.prepare(state, args, plan, nil)
    {:ok, candidate} = ProseCandidate.build(Map.put(prepared, "observation_refs", []), [])

    {:ok, %{"chapter_id" => right}} =
      adopt_fixture(work.id, %{artifact_type: "prose_fragment", payload: candidate})

    b = "chapter:" <> right

    draft =
      initial_prose_args(work.id, "旧船工", "旧船工捻了捻那张票。")
      |> Map.put("target", %{target | "kind" => "between_chapters", "chapter_title" => "旧船工"})
      |> Map.put("used_materials", ["目录"])

    Stub.set_handler(fn ir ->
      observations = RequestIR.Observation.visible_observations(ir)
      last = List.last(observations)
      propose = fn id, input -> [%{id: id, name: "propose_prose", arguments: input}] end

      calls =
        case last && last.call_id do
          nil ->
            [%{id: "dir", name: "read_archive", arguments: %{"facet" => "structure"}}]

          "dir" ->
            propose.("middle", draft)

          "middle" ->
            assert %{"correction_ref" => ref, "errors" => errors} = last.content
            assert last.content["summary"] =~ "before_chapter_ref"
            assert last.content["summary"] =~ "used_materials"
            assert Enum.any?(errors, &(&1["path"] == ["target", "before_chapter_ref"]))
            assert Enum.any?(errors, &(&1["path"] == ["used_materials"]))

            propose.("wrong", %{
              "correction_of" => ref,
              "used_materials" => [],
              "before_chapter_ref" => a
            })

          "wrong" ->
            assert last.status == "unavailable"
            assert SessionHistory.proposal_receipts(ir) == []
            ref = Enum.find(observations, &(&1.call_id == "middle")).content["correction_ref"]

            propose.("right", %{
              "correction_of" => ref,
              "used_materials" => [],
              "before_chapter_ref" => b
            })

          "right" ->
            assert last.status == "ok", inspect(last.content)
            [chapter_review("review-insert")]

          "review-insert" ->
            []
        end

      {:ok, %{content: if(calls == [], do: "请读插章。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, res} = run_turn(%{work_id: work.id, text: "在《空票》和《回声》间插入《旧船工》，只给我看。"})
    assert res.turn_result["status"] == "completed"

    assert [draft_entry] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert draft_entry["payload"]["body"] == draft["body"]
    assert draft_entry["payload"]["before_chapter_ref"] == b
    assert length(ReadingProjectionService.chapter_directory(work.id)) == 2
  end

  test "同批试写两个开篇，按引用原样交付第一份，后续委托无权复用内部稿", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.AdoptionRepository
    alias NovelApplication.AgentTools

    first = "夜里下了一场雪。\r\n\r\n送信人迟到了。"
    second = "送信人站在街角。"

    trial = fn id, text ->
      args =
        initial_prose_args(work.id, "雪", text)
        |> Map.delete("request_confirmation")
        |> Map.put("purpose", "draft")

      %{id: id, name: "propose_prose", arguments: args}
    end

    parent = self()

    Stub.set_handler(fn ir ->
      seen = RequestIR.Observation.visible_observations(ir)
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "review-chosen" in ids ->
          assert List.last(seen).status == "ok", inspect(List.last(seen).content)
          {:ok, %{content: "给你这版。", tool_calls: []}}

        "publish" in ids ->
          assert [] == SessionHistory.proposal_receipts(ir)
          {:ok, %{content: "", tool_calls: [chapter_review("review-chosen")]}}

        "other" in ids ->
          assert [] ==
                   Enum.filter(
                     AdoptionRepository.delivery_history(work.id).deliveries,
                     & &1["pending"]
                   )

          assert [] == SessionHistory.proposal_receipts(ir)
          assert [] == ReadingProjectionService.chapter_directory(work.id)

          assert [%{content: %{"draft_ref" => ref1}}, %{content: %{"draft_ref" => ref2}}] =
                   Enum.filter(seen, &(&1.call_id in ["chosen", "other"]))

          assert ref1 != ref2

          args = %{
            "mode" => "reuse_draft",
            "draft_ref" => ref1,
            "purpose" => "deliver",
            "request_confirmation" => false,
            "used_materials" => []
          }

          send(parent, {:chosen_trial, args, ir})

          {:ok,
           %{content: "", tool_calls: [%{id: "publish", name: "propose_prose", arguments: args}]}}

        "directory" in ids ->
          {:ok, %{content: "", tool_calls: [trial.("chosen", first), trial.("other", second)]}}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "directory", name: "read_archive", arguments: %{"facet" => "structure"}}
             ]
           }}
      end
    end)

    {:ok, res} = run_turn(%{work_id: work.id, text: "试写两个开头，选一版给我。"})
    assert res.turn_result["status"] == "completed"
    assert_receive {:chosen_trial, args, prior}

    for invalid <- [
          Map.put(args, "purpose", "draft"),
          Map.delete(args, "request_confirmation"),
          args
          |> Map.put("purpose", "draft")
          |> Map.delete("request_confirmation")
          |> Map.put("after_answer", "finish")
        ] do
      assert %{
               "mixed" => %{
                 artifact: nil,
                 observation: %{content: %{"error_code" => "invalid_tool_arguments"}}
               }
             } =
               AgentTools.rejected_calls(prior, [
                 %{call_id: "mixed", name: "propose_prose", arguments: invalid}
               ])
    end

    unread =
      Map.put(args, "items", [
        %{"operation" => "replace_text", "target_segment_refs" => ["t1"], "body" => "风大了。"}
      ])

    assert %{"unread" => %{artifact: nil}} =
             AgentTools.rejected_calls(prior, [
               %{call_id: "unread", name: "propose_prose", arguments: unread}
             ])

    refute Enum.any?(prior.tools, &(&1.name == "revise_prose"))

    assert [delivered] =
             Enum.filter(
               AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert delivered["payload"]["body"] == first
    refute Jason.encode!(delivered) =~ second

    Stub.set_handler(fn ir ->
      assert SessionHistory.prose_drafts(ir) == %{}

      assert %{"old" => %{artifact: nil}} =
               AgentTools.rejected_calls(ir, [
                 %{call_id: "old", name: "propose_prose", arguments: args}
               ])

      {:ok, %{content: "先放着。", tool_calls: []}}
    end)

    {:ok, after_turn} = run_turn(%{work_id: work.id, session_id: res.session_id, text: "先放着。"})
    assert after_turn.turn_result["status"] == "completed"

    assert [^delivered] =
             Enum.filter(
               AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    accept = Enum.find(delivered["eligible_effects"], &(&1["action_type"] == "accept"))
    final = "凌晨三点，大雪封了路。"

    approve =
      NovelPersistence.DataCase.delivery_decision_fixture(work.id, res.session_id, accept, final)

    assert {:ok, %{"action_status" => "adopted"}} = approve.()

    context = %{work_id: work.id, actual_request: prior, turn_id: res.turn_id}

    assert %{artifact: nil, observation: %{status: "unavailable"}} =
             AgentTools.execute("propose_prose", args, "after-edit", context)

    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == final
  end

  test "引用原稿同轮采纳后可另起独立章，未采纳前不能换底稿", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.AdoptionRepository

    original = "沈砚收好了旧信。"
    continuation = "次日清晨，沈砚独自去了渡口。"
    text = "我引用的第一章可以正式采纳，接着写独立第二章，先交稿。"

    {row, action} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        Map.put(
          initial_prose_fixture(work.id, "旧信", original),
          :source_tool_result_ref,
          "call:prose"
        )
      )

    id = action["target_ref"]
    ref = "artifact:" <> id

    material = %{
      "candidate_ref" => ref,
      "source_turn_ref" => row.turn_id,
      "read_only" => false
    }

    call = fn id, name, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
    end

    Stub.set_handler(fn ir ->
      last = List.last(RequestIR.Observation.visible_observations(ir))

      case last && last.call_id do
        nil ->
          call.("position-before", "read_archive", %{"facet" => "structure"})

        "position-before" ->
          refute Enum.any?(ir.tools, &(&1.name == "propose_prose"))
          call.("premature", "propose_prose", initial_prose_args(work.id, "错位", continuation))

        "premature" ->
          assert last.status == "unavailable"
          assert last.content["error_code"] == "tool_not_offered"
          assert ReadingProjectionService.chapter_directory(work.id) == []

          call.("accept-original", "accept_delivery", %{"artifact_ref" => ref})

        "accept-original" ->
          assert last.status == "ok", inspect(last.content)
          assert last.content["action_status"] == "adopted"
          assert last.content["artifact_ref"] == "artifact:" <> id
          refute Map.has_key?(last.content, "target_artifact_ref")
          assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == original

          call.("position-after", "read_archive", %{"facet" => "structure"})

        "position-after" ->
          receipt =
            Enum.find(
              RequestIR.Observation.visible_observations(ir),
              &(&1.call_id == "accept-original")
            )

          chapter = receipt.content["effect"]["chapter_id"]

          call.("new-chapter", "propose_prose", %{
            "mode" => "create",
            "target" => %{
              "kind" => "after_chapter",
              "after_chapter_ref" => "chapter:" <> chapter,
              "chapter_title" => "渡口",
              "scene_title" => "清晨"
            },
            "body" => continuation,
            "purpose" => "deliver",
            "request_confirmation" => false,
            "used_materials" => []
          })

        "new-chapter" ->
          assert last.status == "ok", inspect(last.content)
          {:ok, %{content: "", tool_calls: [chapter_review("review-new-chapter")]}}

        "review-new-chapter" ->
          {:ok, %{content: "第一章已采纳，第二章已交稿。", tool_calls: []}}
      end
    end)

    assert {:ok, result} = run_turn(%{work_id: work.id, text: text, material: material})
    assert result.turn_result["status"] == "completed"

    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == original
    assert [_] = ReadingProjectionService.chapter_directory(work.id)

    deliveries = AdoptionRepository.delivery_history(work.id).deliveries
    assert Enum.find(deliveries, &(&1["artifact_id"] == id))["outcome"] == "accepted"
    assert [next] = Enum.filter(deliveries, & &1["pending"])
    assert next["payload"]["mode"] == "create"
    assert next["payload"]["chapter_seq"] == 2
    assert next["payload"]["body"] == continuation
  end

  test "同轮采纳已生效后遇到无进展停止，终态如实保留采纳效果", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.AdoptionRepository

    body = "沈砚收好了旧信。"
    text = "我引用的第一章可以正式采纳。接下来核对书稿概况。"

    {row, action} =
      NovelPersistence.DataCase.propose_fixture(
        work.id,
        Map.put(initial_prose_fixture(work.id, "旧信", body), :source_tool_result_ref, "call:prose")
      )

    id = action["target_ref"]
    ref = "artifact:" <> id
    material = %{"candidate_ref" => ref, "source_turn_ref" => row.turn_id, "read_only" => false}
    {:ok, steps} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(steps, fn n -> {n + 1, n + 1} end)

      call =
        if step == 1 do
          %{
            id: "accept-before-stop",
            name: "accept_delivery",
            arguments: %{"artifact_ref" => ref}
          }
        else
          if step == 2 do
            last = List.last(RequestIR.Observation.visible_observations(ir))
            assert last.content["action_status"] == "adopted"
            assert last.content["artifact_ref"] == "artifact:" <> id
            refute Map.has_key?(last.content, "target_artifact_ref")
          end

          %{id: "read-repeat-#{step}", name: "read_archive", arguments: %{"facet" => "profile"}}
        end

      assert step <= 5
      {:ok, %{content: "", tool_calls: [call]}}
    end)

    assert {:ok, result} = run_turn(%{work_id: work.id, text: text, material: material})
    Agent.stop(steps)

    assert result.turn_result["status"] == "failed"
    assert get_in(result.turn_result, ["agent_run", "transition_reason", "code"]) == "no_progress"
    assert result.turn_result["assistant_message"]["text"] =~ "已正式写入 1 份交付"
    assert result.turn_result["assistant_message"]["text"] =~ "无需重复操作"
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == body
    assert [_] = ReadingProjectionService.chapter_directory(work.id)

    assert Enum.find(
             AdoptionRepository.delivery_history(work.id).deliveries,
             &(&1["artifact_id"] == id)
           )[
             "outcome"
           ] == "accepted"

    decisions =
      for message <- SessionHistory.load_messages(work.id, result.session_id),
          %{content: %{"run_transition" => %{"committed_delivery_decisions" => decisions}}} <-
            message.blocks,
          do: decisions

    assert [
             [
               %{
                 "decision_ref" => "interaction:" <> _,
                 "target_artifact_ref" => ^id,
                 "action_status" => "adopted"
               }
             ]
           ] =
             decisions

    await_idle({work.id, result.session_id})
    Stub.set_handler(fn _ -> {:error, %{type: :provider_internal}} end)

    assert {:ok, next} =
             run_turn(%{work_id: work.id, session_id: result.session_id, text: "再核对概况"})

    assert next.turn_result["status"] == "failed"
    refute next.turn_result["assistant_message"]["text"] =~ "已正式写入"
  end

  test "局改拒绝错版，中断后接回原稿并只交付一次", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.AdoptionRepository
    alias NovelDomain.ProseCandidate

    original = "风停了。\n他举着伞。\n她去关窗。"
    hash = ProseCandidate.body_hash(original)
    wrong = if(String.starts_with?(hash, "0"), do: "1", else: "0") <> String.slice(hash, 1..-1//1)

    {session, %{"candidate_ref" => ref} = material} = delivered_prose(work, "窗", original)

    call = fn id, name, args ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
    end

    proposal = fn version ->
      %{
        "purpose" => "deliver",
        "mode" => "revise_candidate_segments",
        "candidate_ref" => ref,
        "candidate_base_hash" => version,
        "items" => [
          %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "他收了伞。"}
        ],
        "used_materials" => [],
        "request_confirmation" => false
      }
    end

    Stub.set_handler(fn ir ->
      last = List.last(RequestIR.Observation.visible_observations(ir))

      case last && last.call_id do
        nil ->
          call.("read", "read_delivery", %{"artifact_ref" => ref})

        "read" ->
          assert last.content["base_hash"] == hash
          call.("wrong", "propose_prose", proposal.(wrong))

        "wrong" ->
          assert last.status == "unavailable"
          assert last.content["error_code"] == "invalid_tool_arguments"
          assert last.content["summary"] =~ "身份与版本不在本次合法组合"

          assert Enum.any?(last.content["errors"], fn issue ->
                   issue["path"] == ["candidate_base_hash"] and issue["rule"] == "enum" and
                     hash in issue["expected"]
                 end)

          assert [] == SessionHistory.proposal_receipts(ir)

          call.("deliver", "propose_prose", proposal.(hash))

        "deliver" ->
          assert last.status == "ok"
          assert SessionHistory.proposal_receipts(ir) == []
          assert [context] = manuscript_contexts(ir)
          assert context =~ "风停了。\n他收了伞。\n她去关窗。"

          partial =
            put_in(
              chapter_review("review-local-change"),
              [:arguments, "checks", Access.at(0), "elements"],
              ["E01"]
            )

          {:ok, %{content: "", tool_calls: [partial]}}

        "review-local-change" ->
          assert SessionHistory.proposal_receipts(ir) == []
          {:error, %{type: :provider_execution_not_admitted, reason: :context_capacity_exceeded}}
      end
    end)

    assert {:ok, res} =
             run_turn(%{
               work_id: work.id,
               session_id: session,
               text: "让他收了伞，其他照旧，先看稿。",
               material: material
             })

    assert res.turn_result["status"] == "failed"
    scope = {work.id, res.session_id}
    await_idle(scope)
    assert "no_change" == compact_and_wait(scope)

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)
      spec = Enum.find(ir.tools, &(&1.name == "submit_chapter_self_check"))

      cond do
        "extra-revision" in ids ->
          proof =
            Enum.find(
              RequestIR.Observation.visible_observations(ir),
              &(&1.call_id == "extra-revision")
            )

          assert proof.status == "unavailable", inspect(proof.content)

          {:ok, %{content: "已接回原稿，复核后交出。", tool_calls: []}}

        "read-reviewed" in ids ->
          [receipt] = SessionHistory.proposal_receipts(ir)
          read = List.last(RequestIR.Observation.usable_observations(ir))

          extra =
            put_in(
              proposal.(read.content["base_hash"]),
              ["items", Access.at(0), "body"],
              "他把伞合起来。"
            )

          call.(
            "extra-revision",
            "propose_prose",
            Map.put(extra, "candidate_ref", receipt.artifact_ref)
          )

        "remaining-checks" in ids ->
          assert [%{source_tool_result_ref: "deliver", artifact_ref: ready}] =
                   SessionHistory.proposal_receipts(ir)

          refute spec
          call.("read-reviewed", "read_delivery", %{"artifact_ref" => ready})

        "resume-original" in ids ->
          assert [context] = manuscript_contexts(ir)
          assert context =~ "风停了。\n他收了伞。\n她去关窗。"
          assert SessionHistory.proposal_receipts(ir) == []

          options =
            get_in(spec.input_schema, [
              "properties",
              "checks",
              "items",
              "oneOf",
              Access.at(0),
              "properties",
              "elements",
              "items",
              "enum"
            ])

          assert length(options) == 36 and "E01" not in options
          assert spec.description =~ "只补本次列出的缺项"
          assert spec.description =~ "不用重投正文"

          remaining =
            put_in(
              chapter_review("remaining-checks"),
              [:arguments, "checks", Access.at(0), "elements"],
              options
            )

          {:ok, %{content: "", tool_calls: [remaining]}}

        true ->
          assert get_in(spec.input_schema, ["properties", "resume_from", "enum"]) == [
                   "observation:deliver"
                 ]

          call.("resume-original", "submit_chapter_self_check", %{
            "resume_from" => "observation:deliver"
          })
      end
    end)

    assert {:ok, resumed} =
             run_turn(%{work_id: work.id, session_id: res.session_id, text: "接着复核刚才那份。"})

    assert resumed.turn_result["status"] == "completed"

    assert [final, first] =
             Enum.filter(AdoptionRepository.delivery_history(work.id).deliveries, & &1["pending"])

    assert first["payload"]["body"] == original
    assert final["payload"]["body"] == "风停了。\n他收了伞。\n她去关窗。"
    assert final["revision_source"]["artifact_ref"] == ref
    assert ReadingProjectionService.chapter_directory(work.id) == []
  end

  for steered <- [false, true] do
    @tag steered: steered
    test "先读合成的内部稿，再改另一段，原样交付最后一稿（补充：#{steered}）", %{work: work, steered: steered} do
      parent = self()
      alias NovelCommon.RequestIR
      alias NovelPersistence.AdoptionRepository

      original = "风停了。\r\n他举着伞。\r\n她去关窗。"

      {_, action} =
        NovelPersistence.DataCase.propose_fixture(
          work.id,
          Map.put(
            initial_prose_fixture(work.id, "窗", original),
            :source_tool_result_ref,
            "call:prose"
          )
        )

      ref = "artifact:" <> action["target_ref"]

      patch = fn part, body ->
        [%{"operation" => "replace_text", "target_segment_refs" => [part], "body" => body}]
      end

      call = fn id, name, args ->
        {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
      end

      Stub.set_handler(fn ir ->
        obs = RequestIR.Observation.visible_observations(ir)
        last = List.last(obs)

        case last && last.call_id do
          nil ->
            call.("find", "search_deliveries", %{"query" => "窗"})

          "find" ->
            call.("original", "read_delivery", %{"artifact_ref" => ref})

          "original" ->
            call.("first", "propose_prose", %{
              "purpose" => "draft",
              "mode" => "revise_candidate_segments",
              "candidate_ref" => ref,
              "candidate_base_hash" => last.content["base_hash"],
              "items" => patch.("t1", "雨停了。"),
              "used_materials" => []
            })

          "first" ->
            assert last.status == "ok", inspect(last.content)
            assert %{"draft_ref" => draft} = last.content
            refute Map.has_key?(last.content, "artifact_id")

            assert [before] =
                     Enum.filter(
                       AdoptionRepository.delivery_history(work.id).deliveries,
                       & &1["pending"]
                     )

            assert before["payload"]["body"] == original
            call.("reread", "read_delivery", %{"draft_ref" => draft})

          "reread" ->
            assert last.status == "ok", inspect(last.content)

            assert Enum.map_join(last.content["segments"], & &1["text"]) ==
                     "雨停了。\r\n他举着伞。\r\n她去关窗。"

            call.("revised", "revise_prose", %{
              "purpose" => "draft",
              "target_ref" => last.content["draft_ref"],
              "items" => [%{"ref" => "t2", "body" => "他收了伞。"}],
              "used_materials" => []
            })

          "revised" ->
            assert last.status == "ok", inspect(last.content)

            assert [before] =
                     Enum.filter(
                       AdoptionRepository.delivery_history(work.id).deliveries,
                       & &1["pending"]
                     )

            assert before["payload"]["body"] == original
            assert [] == SessionHistory.proposal_receipts(ir)
            assert map_size(SessionHistory.prose_drafts(ir)) == 2

            if steered and ir.run.goal["version"] == 1 do
              send(parent, {:internal_draft_ready, self(), last.content["draft_ref"]})

              receive do
                :release_draft_execution -> {:ok, %{content: "旧执行结束。", tool_calls: []}}
              end
            else
              if steered do
                call.("read-after-steer", "read_delivery", %{
                  "draft_ref" => last.content["draft_ref"]
                })
              else
                call.("deliver", "propose_prose", %{
                  "purpose" => "deliver",
                  "mode" => "reuse_draft",
                  "draft_ref" => last.content["draft_ref"],
                  "used_materials" => [],
                  "request_confirmation" => false
                })
              end
            end

          "read-after-steer" ->
            assert last.status == "ok", inspect(last.content)

            assert Enum.map_join(last.content["segments"], & &1["text"]) ==
                     "雨停了。\r\n他收了伞。\r\n她去关窗。"

            call.("deliver", "propose_prose", %{
              "purpose" => "deliver",
              "mode" => "reuse_draft",
              "draft_ref" => last.content["draft_ref"],
              "used_materials" => [],
              "request_confirmation" => false
            })

          "deliver" ->
            assert last.status == "ok", inspect(last.content)
            assert [] == SessionHistory.proposal_receipts(ir)
            assert [manuscript] = manuscript_contexts(ir)
            assert manuscript =~ "雨停了。\r\n他收了伞。\r\n她去关窗。"

            {:ok, %{content: "", tool_calls: [chapter_review("review-final")]}}

          "review-final" ->
            assert last.status == "ok", inspect(last.content)

            assert [%{content: %{"revision_of" => %{"artifact_ref" => ^ref}}}] =
                     SessionHistory.proposal_receipts(ir)

            {:ok, %{content: "改好了。", tool_calls: []}}
        end
      end)

      if steered do
        assert {:ok, started} =
                 AuthoringAgent.start_turn(%{work_id: work.id, text: "替我顺一下，只给我看最后的稿子。"})

        scope = {work.id, started.session_id}
        assert_receive {:internal_draft_ready, worker, _draft}, 3000
        ref = Process.monitor(worker)

        assert {:ok, %{run_id: run_id, goal_version: 2}} =
                 AuthoringAgent.steer(
                   started.run_id,
                   %{
                     text: "直接把现在这版完整稿原样交给我看。",
                     expected_goal_version: 1,
                     turn_id: "deliver-existing-draft"
                   },
                   scope
                 )

        assert run_id == started.run_id
        send(worker, :release_draft_execution)
        assert_receive {:DOWN, ^ref, :process, ^worker, :normal}, 3000
        assert_receive {:turn_result, %{"status" => "completed"}}, 5000
        await_idle(scope)
      else
        assert {:ok, res} = run_turn(%{work_id: work.id, text: "替我顺一下，只给我看最后的稿子。"})
        assert res.turn_result["status"] == "completed"
      end

      assert [final, first] =
               Enum.filter(
                 AdoptionRepository.delivery_history(work.id).deliveries,
                 & &1["pending"]
               )

      assert final["payload"]["body"] == "雨停了。\r\n他收了伞。\r\n她去关窗。"
      assert final["revision_source"]["artifact_ref"] == ref
      assert first["payload"]["body"] == original
    end
  end

  for read_first <- [:content, :selection, false] do
    @tag read_first: read_first
    test "作者划定范围时由应用绑定段落和字节，只交选段新写法（先读原页=#{read_first}）", %{work: work, read_first: read_first} do
      alias NovelCommon.RequestIR
      alias NovelApplication.{ManuscriptContext, ProseTool}
      original = "最初一稿。\r\n还给他。\r\n完。"
      edited = "纸。\r\n还给他。\r\n还给他。\r\n完。"

      {row, action} =
        NovelPersistence.DataCase.propose_fixture(
          work.id,
          Map.put(
            initial_prose_fixture(work.id, "秤", original),
            :source_tool_result_ref,
            "call:prose"
          )
        )

      ref = "artifact:" <> action["target_ref"]
      start = byte_size("纸。\r\n还给他。\r\n还")

      review = %{
        "candidate_ref" => ref,
        "source_turn_ref" => row.turn_id,
        "read_only" => false,
        "edited_content" => edited,
        "byte_range" => [start, start + byte_size("给他")]
      }

      update = %{
        id: "update",
        name: "propose_prose",
        arguments: %{
          "mode" => "replace_selection",
          "purpose" => "deliver",
          "request_confirmation" => false,
          "body" => "给她",
          "used_materials" => []
        }
      }

      Stub.set_handler(fn ir ->
        ids = RequestIR.call_ids(ir.messages)

        cond do
          "check-selection" in ids and read_first == false and "repeat-update" not in ids ->
            {:ok, %{content: "", tool_calls: [%{update | id: "repeat-update"}]}}

          "check-selection" in ids ->
            {:ok, %{content: "已交付新稿。", tool_calls: []}}

          "fix-selection" in ids ->
            assert [] == SessionHistory.proposal_receipts(ir)
            {:ok, %{content: "", tool_calls: [chapter_review("check-selection")]}}

          "selection-issue" in ids ->
            fix = %{
              id: "fix-selection",
              name: "revise_prose",
              arguments: %{"body" => "给她", "used_materials" => []}
            }

            {:ok, %{content: "", tool_calls: [fix]}}

          "update" in ids ->
            assert [] == SessionHistory.proposal_receipts(ir)

            check =
              if read_first == :selection do
                update_in(chapter_review("selection-issue").arguments["checks"], fn [row] ->
                  [
                    Map.merge(Map.delete(row, "checked"), %{
                      "issue" => "作者只说改成她，这版多了一个人。",
                      "impact" => "revise"
                    })
                  ]
                end)
              else
                chapter_review("check-selection")
              end

            {:ok, %{content: "", tool_calls: [check]}}

          "body" in ids ->
            [page] = RequestIR.Observation.usable_observations(ir)

            if read_first == :selection do
              assert page.content["view"] == "selection"
              assert page.content["selected_text"] == "给他"
              assert page.content["prefix"] == "还"
              assert page.content["suffix"] == "。"
              assert page.content["selected_range"]["start_byte"] == start
              refute Map.has_key?(page.content, "segments")
              assert NovelApplication.MaterialSource.key(page) == nil

              assert NovelApplication.ProseInput.manuscript_read_coverage(
                       ir,
                       ref,
                       page.content["base_hash"]
                     ) == nil
            else
              assert [%{"ref" => "t3", "selected_text" => "给他"}] =
                       Enum.filter(page.content["segments"], &Map.has_key?(&1, "selected_text"))
            end

            first =
              if read_first == :selection,
                do: put_in(update.arguments["body"], "给她们"),
                else: update

            {:ok, %{content: "", tool_calls: [first]}}

          true ->
            assert [
                     %{"selection" => %{"start_byte" => ^start, "selected_text" => "给他"}} =
                       material
                   ] =
                     for(
                       %{role: "scope_update", blocks: blocks} <- RequestIR.supplied_messages(ir),
                       %{content: %{"context" => %{"material" => m}}} <- blocks,
                       do: m
                     )

            refute Map.has_key?(material, "edited_content")
            assert is_binary(material["version"])
            assert [context] = manuscript_contexts(ir)
            assert context =~ "作者已提交的手改版"
            assert context =~ ref
            assert context =~ material["version"]
            assert context =~ "只替换该连续选区"
            refute context =~ edited

            assert %{
                     "author_source_ref" => "author_input:" <> _ = source_ref,
                     "version" => version,
                     "start_byte" => ^start
                   } =
                     ManuscriptContext.selection_source(ir, material)

            assert version == material["version"]

            # The provenance is internal; the original selected bytes are sent
            # once in the actual author attachment, not duplicated in the scope.
            assert [current_scope] =
                     Enum.filter(ir.messages, fn
                       %{
                         role: "scope_update",
                         blocks: [%{content: %{"current_manuscript_selection" => _}}]
                       } ->
                         true

                       _ ->
                         false
                     end)

            wire = RequestIR.Content.scope_update_text(current_scope)
            refute wire =~ "current_manuscript_selection"
            refute wire =~ "选段原字（来自实际提交版本）"

            # A later selected window without the old attachment is replayed
            # from the same actual bound version, not from another candidate.
            reduced =
              update_in(ir.messages, fn messages ->
                Enum.reject(messages, fn
                  %{
                    role: "scope_update",
                    blocks: [%{content: %{"context" => %{"material" => _}}}]
                  } ->
                    true

                  _ ->
                    false
                end)
              end)

            reoffered =
              ManuscriptContext.supply(reduced, nil, %{material: material, source_ref: source_ref})

            assert [reoffered_text] = manuscript_contexts(reoffered)
            assert reoffered_text =~ "选段原字（来自实际提交版本）\n给他\n"

            assert ManuscriptContext.selection_source(reoffered, material)["author_source_ref"] ==
                     source_ref

            cleared = ManuscriptContext.supply(reoffered, nil, %{})
            assert manuscript_contexts(cleared) == []
            assert ManuscriptContext.selection_source(cleared, material) == nil

            for bad <- [
                  Map.put(material, "candidate_ref", "artifact:wrong"),
                  Map.put(material, "version", "wrong"),
                  Map.put(material, "read_only", true),
                  put_in(material["selection"]["start_byte"], 0)
                ] do
              assert ManuscriptContext.selection_source(ir, bad) == nil
            end

            if read_first do
              if read_first == :selection do
                wrong = %{
                  name: "read_delivery",
                  call_id: "wrong-selection",
                  arguments: %{
                    "artifact_ref" => ref,
                    "view" => "selection",
                    "version_ref" =>
                      NovelApplication.DeliveryRead.version_ref(
                        ref,
                        NovelDomain.ProseCandidate.body_hash(original)
                      )
                  }
                }

                assert Map.has_key?(
                         NovelApplication.AgentTools.rejected_calls(ir, [wrong]),
                         "wrong-selection"
                       )
              end

              {:ok,
               %{
                 content: "",
                 tool_calls: [
                   %{
                     id: "body",
                     name: "read_delivery",
                     arguments: %{"artifact_ref" => ref, "view" => Atom.to_string(read_first)}
                   }
                 ]
               }}
            else
              # Without the actual request's bound selection or a real read,
              # the same write is not qualified.
              no_source =
                update_in(ir.messages, fn messages ->
                  Enum.map(messages, fn message ->
                    update_in(message.blocks, fn blocks ->
                      Enum.map(blocks, fn
                        %{type: "scope", content: content} = block ->
                          %{block | content: Map.delete(content, "current_manuscript_selection")}

                        block ->
                          block
                      end)
                    end)
                  end)
                end)

              binding = %{
                work_id: work.id,
                session_id: ir.run.session_id,
                material_reference: material,
                actual_request: no_source
              }

              assert {:error, :candidate_read_required} =
                       ProseTool.prepare(
                         Map.drop(update.arguments, ["purpose", "request_confirmation"]),
                         binding
                       )

              {:ok, %{content: "", tool_calls: [update]}}
            end
        end
      end)

      assert {:ok, started} = run_turn(%{work_id: work.id, text: "改成她。", material: review})

      assert [revised, first] =
               Enum.filter(
                 NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
                 & &1["pending"]
               )

      assert first["payload"]["body"] == original
      assert revised["payload"]["body"] == "纸。\r\n还给他。\r\n还给她。\r\n完。"
      assert revised["revision_source"]["artifact_ref"] == ref
      revision = revised["payload"]["revision_of"]
      assert revision["author_selection"]["start_byte"] == start
      assert revision["author_selection"]["end_byte"] == start + byte_size("给他")

      assert revision["edit_source"]["author_input_ref"] == "author_input:" <> started.turn_id
      assert "author_input:" <> _ = revision["author_selection"]["author_source_ref"]

      if read_first == :content do
        assert revision["observation_refs"] == ["observation:body"]
      else
        assert revision["observation_refs"] == []
      end

      if read_first == false do
        assert_revision_continues_in_new_session(work, started.session_id, revised)
      end
    end
  end

  defp assert_revision_continues_in_new_session(work, session, revised) do
    alias NovelCommon.RequestIR
    alias NovelApplication.WorkSessionService
    ref = "artifact:" <> revised["artifact_id"]
    expected = "纸。\r\n还给他。\r\n还给她。\r\n完。"
    await_idle({work.id, session})

    Stub.set_handler(fn ir ->
      if "adopt-revised" in RequestIR.call_ids(ir.messages) do
        assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == expected
        {:ok, %{content: "已采用指定稿。", tool_calls: []}}
      else
        call = %{
          id: "adopt-revised",
          name: "accept_delivery",
          arguments: %{"artifact_ref" => ref}
        }

        {:ok, %{content: "", tool_calls: [call]}}
      end
    end)

    assert {:ok, %{turn_result: %{"status" => "completed"}}} =
             run_turn(%{
               work_id: work.id,
               session_id: session,
               text: "采用引用的改稿。",
               material: %{
                 "candidate_ref" => ref,
                 "source_turn_ref" => revised["source_turn_ref"]
               }
             })

    assert [%{id: chapter}] = ReadingProjectionService.chapter_directory(work.id)
    assert {:ok, %{id: reopened}} = WorkSessionService.create(work.id)
    assert session != reopened

    Stub.set_handler(fn ir ->
      case RequestIR.Observation.usable_observations(ir) do
        [] ->
          progress = RequestIR.Scope.current_work_direction(ir.messages)["progress"]

          assert %{"tool" => "read_chapter", "arguments" => %{"chapter_id" => ^chapter} = args} =
                   progress["last_written_position"]["chapter_source"]

          {:ok,
           %{
             content: "",
             tool_calls: [%{id: "read-adopted", name: "read_chapter", arguments: args}]
           }}

        [%{call_id: "read-adopted", content: prose}] ->
          assert Enum.map_join(prose["segments"], & &1["text"]) == expected
          {:ok, %{content: "她已经收下东西，接着写她离开。", tool_calls: []}}
      end
    end)

    assert {:ok, %{turn_result: %{"status" => "completed"}}} =
             run_turn(%{work_id: work.id, session_id: reopened, text: "接着写。"})

    assert [%{id: ^chapter}] = ReadingProjectionService.chapter_directory(work.id)
  end

  test "同一组选稿只暂缓一次，跨会话重提后只采用明确选定的一稿", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.AdoptionRepository
    alias NovelPersistence.DataCase

    first =
      initial_prose_fixture(work.id, "秤", "沈砚带走布和纸。")
      |> Map.put(:source_tool_result_ref, "call:first")

    {row, original} = DataCase.propose_fixture(work.id, first)

    revision = %{
      "artifact_ref" => "artifact:" <> original["target_ref"],
      "base_hash" => NovelDomain.ProseCandidate.body_hash(first.payload["body"]),
      "source_session_id" => row.session_id,
      "source_turn_ref" => row.turn_id,
      "source_tool_result_ref" => "call:first"
    }

    second = Map.merge(first.payload, %{"body" => "沈砚只带走纸。", "revision_of" => revision})

    {_, revised} =
      DataCase.propose_fixture(work.id, %{
        first
        | payload: second,
          source_tool_result_ref: "call:second"
      })

    {_, separate} =
      DataCase.propose_fixture(work.id, initial_prose_fixture(work.id, "秤", "另起一稿。"))

    refs = Enum.map([revised, original], &("artifact:" <> &1["target_ref"]))
    refute ("artifact:" <> separate["target_ref"]) in refs
    goal = "问我采用哪一稿。"
    question = "以下写法中，你要正式采用哪一稿？"

    ask = fn mode, link ->
      Stub.set_handler(fn ir ->
        call_ids = RequestIR.call_ids(ir.messages)

        reads =
          if mode == "delivery" do
            [
              %{id: "find-original", name: "search_deliveries", arguments: %{"query" => "沈砚"}}
              | Enum.with_index(refs, fn ref, i ->
                  %{
                    id: "inspect-#{i}",
                    name: "read_delivery",
                    arguments: %{"artifact_ref" => ref}
                  }
                end)
            ]
          else
            if mode == "later" do
              [%{id: "inspect", name: "read_author_decisions", arguments: %{"view" => "later"}}]
            else
              [%{id: "inspect", name: "read_archive", arguments: %{"facet" => mode}}]
            end
          end

        case Enum.find(reads, &(&1.id not in call_ids)) do
          nil ->
            confirm = Enum.find(ir.tools, &(&1.name == "request_delivery_confirmation"))

            if mode == "later" do
              later = link["later_ref"]
              assert confirm.input_schema["properties"]["later_ref"]["enum"] == [later]

              call = %{
                id: "choose",
                name: "request_delivery_confirmation",
                arguments: %{"later_ref" => later, "after_answer" => "finish"}
              }

              {:ok, %{content: "", tool_calls: [call]}}
            else
              assert Enum.sort(
                       confirm.input_schema["properties"]["material_refs"]["items"]["enum"]
                     ) ==
                       Enum.sort(refs)

              {:ok,
               %{content: "", tool_calls: [confirm_many("choose", refs, "choose_one", "finish")]}}
            end

          read ->
            {:ok, %{content: "", tool_calls: [read]}}
        end
      end)
    end

    ask.("delivery", %{"material_refs" => refs})
    assert {:ok, first_run} = AuthoringAgent.start_turn(%{work_id: work.id, text: goal})
    scope = {work.id, first_run.session_id}

    assert_receive {:turn_result, %{"author_question" => q, "available_actions" => actions}},
                   3_000

    assert q["material_refs"] == refs
    later = Enum.find(actions, &(&1["response_kind"] == "defer"))
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3_000
    reply = %{reply_to(q, "leave", later["label"]) | action_id: later["action_id"]}
    assert {:ok, _} = AuthoringAgent.answer_question(first_run.run_id, reply, scope)
    await_idle(scope)
    assert {:ok, %{action_status: "received"}} = AuthoringAgent.submission_receipt(scope, "leave")

    history = NovelApplication.SessionHistory.load_messages(work.id, first_run.session_id)

    refute Enum.any?(history, fn message ->
             message.role == "user" and
               Enum.any?(message.source_refs, &(&1["ref"] == "author_input:leave"))
           end)

    assert Enum.any?(history, fn message ->
             Enum.any?(message.blocks, fn block ->
               Enum.any?(
                 get_in(block, [:content, "author_question_resolutions"]) || [],
                 fn result ->
                   result["question_ref"] == q["question_ref"] and
                     result["close_reason"] == "deferred"
                 end
               )
             end)
           end)

    assert {:ok,
            %{
              facts: [
                %{"ref" => ref, "data" => %{"material_refs" => ^refs, "statement" => ^question}}
              ]
            }} =
             WorkArchiveService.read(work.id, "later")

    drafts =
      Enum.filter(
        AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert Enum.sort(Enum.map(drafts, & &1["draft_number"])) == [1, 1, 2]
    assert ReadingProjectionService.chapter_directory(work.id) == []

    {:ok, session} = NovelApplication.WorkSessionService.create(work.id)
    ask.("later", %{"later_ref" => ref})

    assert {:ok, reopened} =
             AuthoringAgent.start_turn(%{work_id: work.id, session_id: session.id, text: goal})

    assert_receive {:turn_result, %{"author_question" => %{"later_ref" => ^ref} = again}}, 3_000
    assert again["material_refs"] == refs
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3_000
    selected = hd(again["options"])
    assert selected["candidate_effect"]["target_ref"] == revised["target_ref"]
    scope = {work.id, session.id}

    assert {:ok, _} =
             AuthoringAgent.answer_question(
               reopened.run_id,
               choose(again, "pick", selected["label"]),
               scope
             )

    await_idle(scope)
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == "沈砚只带走纸。"
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "later")
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "decisions")
  end

  for mode <- [
        :attached,
        :directory,
        :selection,
        :wrong_target,
        :no_read,
        :conflict,
        :malformed_conflict,
        :discard
      ] do
    test "ordinary conversation applies only an eligible earlier delivery: #{mode}", %{work: work} do
      assert_ordinary_effect(work, unquote(mode))
    end
  end

  defp assert_ordinary_effect(work, mode) do
    alias NovelCommon.RequestIR
    alias NovelPersistence.{DataCase, AdoptionRepository}
    body = "一行白鹭。"

    effect = if mode == :discard, do: "discard", else: "accept"

    {row, action} =
      DataCase.propose_fixture(work.id, initial_prose_fixture(work.id, "渡口", body), effect)

    ref = "artifact:" <> action["target_ref"]
    material = %{"candidate_ref" => ref, "source_turn_ref" => row.turn_id}
    text = if mode == :discard, do: "舍弃这一稿。", else: "就用这份渡口的原稿定稿。"
    params = %{work_id: work.id, turn_id: "direct", text: text}

    params =
      case mode do
        mode when mode in [:directory, :no_read] ->
          params

        :selection ->
          Map.put(
            params,
            :material,
            Map.put(material, "byte_range", [0, 3])
          )

        _ ->
          Map.put(params, :material, material)
      end

    other =
      if mode == :wrong_target do
        {_, second} =
          DataCase.propose_fixture(work.id, initial_prose_fixture(work.id, "别稿", "只剩一只。"))

        "artifact:" <> second["target_ref"]
      end

    args = %{"artifact_ref" => other || ref}

    apply_call = fn id, kind ->
      %{
        id: id,
        name: if(kind == "accept", do: "accept_delivery", else: "discard_delivery"),
        arguments: args
      }
    end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "apply" in ids ->
          if mode in [:attached, :directory, :discard] do
            receipts =
              Map.new(RequestIR.Observation.visible_observations(ir), &{&1.call_id, &1.content})

            assert receipts["apply"]["artifact_ref"] == ref and
                     receipts["retry"]["artifact_ref"] == ref

            refute Map.has_key?(receipts["apply"], "target_artifact_ref")
            assert receipts["apply"]["production_write_performed"] == (mode != :discard)
            assert receipts["retry"]["duplicate"] == true
            assert receipts["retry"]["production_write_performed"] == false
            assert receipts["retry"]["decision_ref"] == receipts["apply"]["decision_ref"]
          end

          {:ok, %{content: "已处理本轮请求。", tool_calls: []}}

        mode == :directory and "find-original" not in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "find-original", name: "search_deliveries", arguments: %{"query" => "渡口"}}
             ]
           }}

        mode == :directory and "check" not in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "check", name: "read_delivery", arguments: %{"artifact_ref" => ref}}
             ]
           }}

        mode == :attached and "supply-quote" not in ids ->
          # 即使附上与作者同文的引语，工具也不能替应用提供授权来源。
          invalid =
            put_in(apply_call.("supply-quote", effect), [:arguments, "decision_quote"], text)

          {:ok, %{content: "", tool_calls: [invalid]}}

        true ->
          if mode == :attached do
            assert Enum.any?(RequestIR.Observation.visible_observations(ir), fn obs ->
                     obs.call_id == "supply-quote" and obs.status == "unavailable"
                   end)
          end

          calls = [
            apply_call.("apply", effect),
            apply_call.("retry", effect)
          ]

          calls =
            case mode do
              :conflict ->
                calls ++ [apply_call.("other", "discard")]

              :malformed_conflict ->
                calls ++ [put_in(apply_call.("other", "discard"), [:arguments, "extra"], true)]

              _ ->
                calls
            end

          {:ok, %{content: "", tool_calls: calls}}
      end
    end)

    {:ok, started} = run_turn(params)
    await_idle({work.id, started.session_id})
    assert started.turn_result["status"] == "completed"
    inbox = AdoptionRepository.delivery_history(work.id)

    if mode == :attached do
      # 采用后原件退出待选，查回执仍能找到当时的运行，不再次绑定或采用。
      run = started.run_id
      resend = Map.put(params, :session_id, started.session_id)
      history = SessionHistory.load_messages(work.id, started.session_id)

      assert {:ok, %{run_id: ^run, action_status: "received"}} =
               AuthoringAgent.submission_receipt({work.id, started.session_id}, resend.turn_id)

      assert {:error, :submission_conflict} =
               AuthoringAgent.start_turn(Map.delete(resend, :material))

      assert SessionHistory.load_messages(work.id, started.session_id) == history
      assert AdoptionRepository.delivery_history(work.id) == inbox
    end

    if mode in [:attached, :directory, :discard] do
      assert [resolved] = Enum.filter(inbox.deliveries, &(not &1["pending"]))
      assert resolved["artifact_id"] == action["target_ref"]
      assert Enum.filter(inbox.deliveries, & &1["pending"]) == []

      if mode == :discard do
        assert ReadingProjectionService.chapter_directory(work.id) == []
      else
        assert [_] = ReadingProjectionService.chapter_directory(work.id)
        assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == body
      end
    else
      assert Enum.filter(inbox.deliveries, &(not &1["pending"])) == []
      assert ReadingProjectionService.chapter_directory(work.id) == []
    end
  end

  test "暂缓的选择在新会话可求证。查过但无关时照常创作，相关时先等真实答复再继续", %{work: work} do
    alias NovelApplication.WorkSessionService
    alias NovelCommon.RequestIR
    topic = "船家有没有答应改期，稍后再决定。"
    input = "舱里只剩一盏灯。" <> topic

    Stub.set_handler(fn ir ->
      if "later" in RequestIR.call_ids(ir.messages) do
        {:ok, %{content: "已留待稍后。", tool_calls: []}}
      else
        item = %{
          "statement" => %{"quote" => topic},
          "scope" => %{"kind" => "work"}
        }

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "later",
               name: "defer_author_choice",
               arguments: %{"items" => [item]}
             }
           ]
         }}
      end
    end)

    {:ok, first} = run_turn(%{work_id: work.id, turn_id: "choice", text: input})
    await_idle({work.id, first.session_id})

    assert {:ok, %{facts: [%{"ref" => ref, "data" => %{"statement" => ^topic}}]}} =
             WorkArchiveService.read(work.id, "later")

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "decisions")
    {:ok, other} = WorkService.create(%{title: "别处"})
    assert {:ok, %{facts: []}} = WorkArchiveService.read(other.id, "later")
    # 仅凭概况或模型自报的编号不能把原问题丢掉或替作者改掉它。
    question = %{"question" => "明早船家来吗？"}

    for args <- [question, Map.put(question, "later_ref", ref)] do
      result =
        NovelApplication.AgentTools.execute("ask_author", args, "no-read", %{work_id: work.id})

      assert result.question == nil and result.observation.status == "unavailable"
    end

    {:ok, fresh} = WorkSessionService.create(work.id)
    scope = {work.id, fresh.id}
    parent = self()
    read = %{id: "lookup", name: "read_author_decisions", arguments: %{"view" => "later"}}

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "lookup" in ids ->
          assert RequestIR.Tools.tool_choice(ir) == "auto"
          {:ok, %{content: "她收拾好桌子。", tool_calls: []}}

        true ->
          send(parent, {:navigation, ir.messages})
          {:ok, %{content: "", tool_calls: [read]}}
      end
    end)

    {:ok, quiet} = run_turn(%{work_id: work.id, session_id: fresh.id, text: "只写屋内收拾桌子。"})
    assert quiet.turn_result["status"] == "completed"
    await_idle(scope)
    assert_receive {:navigation, base}
    assert NovelCommon.RequestIR.Scope.current_work_direction(base)["text"] =~ topic

    assert Enum.any?(base, fn m ->
             Enum.any?(m.blocks, fn b ->
               match?(
                 [%{"arguments" => %{"view" => "later"}, "count" => 1}],
                 get_in(b, [:content, "facts", "work", "overview", "decision_sources"])
               )
             end)
           end)

    assert {:ok, %{facts: [_]}} = WorkArchiveService.read(work.id, "later")
    {:ok, third} = WorkSessionService.create(work.id)
    scope = {work.id, third.id}
    answer = "船家答应了，后天再来。"

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "when" in ids and not Enum.any?(ir.tools, &(&1.name == "record_author_decisions")) ->
          refute Enum.any?(ir.tools, &(&1.name == "propose_prose"))
          send(parent, {:consulting, ir.messages})
          {:ok, %{content: "原文只写了沈砚的请求。", tool_calls: []}}

        "when" in ids and "note-again" not in ids ->
          item = %{
            "scope" => %{"kind" => "work"},
            "statement" => %{"quote" => answer}
          }

          call = %{
            name: "record_author_decisions",
            id: "note-again",
            arguments: %{"author_content_source_ref" => "author_input:answer", "items" => [item]}
          }

          {:ok, %{content: "", tool_calls: [call]}}

        "note-again" in ids ->
          send(parent, {:receipt, RequestIR.Observation.usable_observations(ir)})
          send(parent, {:continued, ir.messages})
          {:ok, %{content: "船家已应下来，后天才靠岸。", tool_calls: []}}

        "lookup" in ids ->
          # 查阅后仍允许另问无关问题，不能按数量或名称硬配。
          ctx = %{work_id: work.id, actual_request: ir}

          separate =
            NovelApplication.AgentTools.execute(
              "ask_author",
              %{
                "mode" => "register",
                "question" => "哪一种视角？",
                "later_ref" => "new"
              },
              "new-choice",
              ctx
            )

          assert separate.question["question"] == "哪一种视角？"
          refute Map.has_key?(separate.question, "later_ref")

          assert [
                   %{
                     content: %{
                       "tool" => "read_author_decisions",
                       "selector" => %{"view" => "later"},
                       "facts" => [%{"ref" => ^ref}]
                     }
                   }
                 ] =
                   RequestIR.Observation.usable_observations(ir)

          ask = %{
            id: "when",
            name: "ask_author",
            arguments: %{
              "later_ref" => ref,
              "question" => "要写次晨来不来接人，改期定了吗？",
              "mode" => "register",
              "replies" => [%{"answer" => answer}]
            }
          }

          early = %{
            id: "premature",
            name: "propose_work_profile",
            arguments: %{"planned_volumes" => 3, "request_confirmation" => false}
          }

          {:ok, %{content: "", tool_calls: [early, immediate(ask, "continue")]}}

        true ->
          {:ok, %{content: "", tool_calls: [read]}}
      end
    end)

    {:ok, started} =
      AuthoringAgent.start_turn(%{work_id: work.id, session_id: third.id, text: "写明天一早是否来接人。"})

    assert_receive {:turn_result,
                    %{
                      "author_question" => %{"later_ref" => ^ref} = q,
                      "available_actions" => actions
                    }},
                   3000

    refute Enum.any?(actions, &(&1["response_kind"] == "defer"))
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    refute_received {:continued, _}
    inquiry = Enum.find(actions, &(&1["response_kind"] == "inquire"))
    assert inquiry
    consult = %{reply_to(q, "check", "先查一下，原文写了什么？") | action_id: inquiry["action_id"]}
    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, consult, scope)
    assert_receive {:consulting, _}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, %{open_author_question_turn_results: [%{"author_question" => ^q}]}} =
             WorkSessionService.show(work.id, third.id)

    assert {:ok, %{facts: [_]}} = WorkArchiveService.read(work.id, "later")
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "decisions")

    reply =
      Map.merge(reply_to(q, "answer", answer), %{
        action_id: "choice:#{q["question_ref"]}:1",
        candidate_ref: hd(q["options"])["value"]
      })

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, reply, scope)
    assert_receive {:receipt, observations}, 3000

    assert Enum.any?(
             observations,
             &match?(
               %{content: %{"facts" => [%{"outcome" => "replayed", "decision_ref" => ^ref}]}},
               &1
             )
           )

    assert_receive {:continued, messages}, 3000
    assert Enum.any?(messages, &(&1.role == "user" and hd(&1.blocks)[:text] == answer))

    assert Enum.any?(messages, fn m ->
             Enum.any?(m.blocks, fn b ->
               get_in(b, [:content, "work_id"]) == work.id and
                 get_in(b, [:content, "context", "continue_author_request"]) ==
                   "author_input:" <> started.turn_id
             end)
           end)

    assert_receive {:turn_result,
                    %{
                      "status" => "completed",
                      "assistant_message" => %{"text" => "船家已应下来，后天才靠岸。"}
                    }},
                   3000

    await_idle(scope)
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "later")

    assert {:ok, %{facts: [%{"ref" => ^ref, "data" => %{"statement" => ^answer}}]}} =
             WorkArchiveService.read(work.id, "decisions")

    assert {:ok, view} = WorkSessionService.show(work.id, third.id)
    refute Enum.any?(view.deliveries, & &1["pending"])
  end

  test "问答区可以先放一放，原题只入稍后一次，不能伪造为作者答案", %{work: work} do
    question = "谁来接船？"

    Stub.set_handler(fn _ ->
      ask = ask_call("ask", question)
      options = [%{"answer" => "父亲"}, %{"answer" => "母亲"}]

      {:ok,
       %{
         content: "",
         tool_calls: [immediate(put_in(ask, [:arguments, "replies"], options), "finish")]
       }}
    end)

    {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "问我接船的安排。"})
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q, "available_actions" => actions}}, 3000
    later = Enum.find(actions, &(&1["response_kind"] == "defer"))
    assert later
    reply = %{reply_to(q, "leave", later["label"]) | action_id: later["action_id"]}
    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, reply, scope)
    await_idle(scope)

    assert {:ok,
            %{
              facts: [
                %{"ref" => ref, "data" => %{"statement" => ^question, "options" => ["父亲", "母亲"]}}
              ]
            }} =
             WorkArchiveService.read(work.id, "later")

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "decisions")

    assert {:ok, %{decisions: [%{"decision_ref" => ^ref, "available_actions" => [settle | _]}]}} =
             WorkArchiveService.decisions(work.id, started.session_id, %{
               "page" => 0,
               "later" => true
             })

    action = Map.merge(settle, %{"submission_id" => "confirm", "text" => "母亲来接船。"})

    assert {:ok, _} =
             NovelApplication.AdoptionService.handle_action(work.id, started.session_id, action)

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "later")

    assert {:ok,
            %{
              facts: [
                %{"ref" => ^ref, "data" => %{"question" => ^question, "statement" => "母亲来接船。"}}
              ]
            }} = WorkArchiveService.read(work.id, "decisions")
  end

  for binding <- [:material_only, :offer] do
    test "手写采用同一全书大纲只对原题确实展示的效果生效 #{binding}", %{work: work} do
      check_outline_answer(work, unquote(binding))
    end
  end

  defp check_outline_answer(work, binding) do
    alias NovelCommon.RequestIR
    parent = self()
    target = "main_outline:" <> work.id
    text = "把刚才交的这版全书大纲正式采用。先不写正文。"

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "apply-book" in ids ->
            send(parent, {:checked_book, RequestIR.Observation.visible_observations(ir)})
            []

          "ask-book" in ids ->
            [draft] = SessionHistory.proposal_receipts(ir)

            [
              %{
                id: "apply-book",
                name: "accept_delivery",
                arguments: %{"artifact_ref" => draft.artifact_ref}
              }
            ]

          "book" in ids ->
            [draft] = SessionHistory.proposal_receipts(ir)

            if binding == :offer do
              [confirm_many("ask-book", [draft.artifact_ref], nil, "continue")]
            else
              ask =
                ask_call("ask-book", "这版全书大纲是否采用？")
                |> put_in([:arguments, "material_refs"], [draft.artifact_ref])

              [immediate(ask, "continue")]
            end

          true ->
            [
              %{
                id: "book",
                name: "propose_outline",
                arguments: %{
                  "request_confirmation" => false,
                  "main_outline" => %{"target_ref" => target, "synopsis" => "归乡查父亲的死因"}
                }
              }
            ]
        end

      {:ok, %{content: if(calls == [], do: "已核对。", else: ""), tool_calls: calls}}
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "拟一版全书大纲，交稿后问我是否采用。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    [ref] = q["material_refs"]

    assert {:ok, _} =
             AuthoringAgent.answer_question(run.run_id, reply_to(q, "book-answer", text), scope)

    assert_receive {:checked_book, observations}, 3000
    await_idle(scope)
    result = Enum.find(observations, &(&1.call_id == "apply-book"))
    assert {:ok, snapshot} = NovelPersistence.WorkArchiveRepo.outline_snapshot(work.id)

    case binding do
      :material_only ->
        assert result.content["error_code"] == "tool_not_offered"
        assert snapshot.main_outline == %{}
        assert {:ok, _} = original_delivery_page(work.id, ref)

      :offer ->
        assert result.content["action_status"] == "adopted"
        assert snapshot.main_outline["source_ref"] == ref
        assert snapshot.main_outline["synopsis"] == "归乡查父亲的死因"
    end
  end

  for route <- [:direct, :manual] do
    test "先交稿再发确认题，档案不能另行写入，暂缓后由主对话采用指定版本 #{route}", %{work: work} do
      settle_deferred_draft(work, unquote(route))
    end
  end

  defp settle_deferred_draft(work, route) do
    alias NovelCommon.RequestIR
    goal = "起草第一章，再让我决定是否采用。"
    body = "水声从门外传来。"
    edited = "水声从门后传来。"
    expected = if route == :manual, do: edited, else: body
    decision = if route == :manual, do: "正式采用我附的手改稿。", else: "就用第一稿，原样正式采用。"

    {params, existing_ref} =
      if route == :manual do
        {session, material} = delivered_prose(work, "水声", body)

        assert {:ok, %{open_author_question_turn_results: []}} =
                 NovelApplication.WorkSessionService.show(work.id, session)

        {%{work_id: work.id, session_id: session, text: "就这份稿问我是否正式采用。", material: material},
         material["candidate_ref"]}
      else
        {%{work_id: work.id, text: goal}, nil}
      end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "accept-draft" in ids ->
            []

          ir.run.goal["source_ref"] == "author_input:use-draft" ->
            ref = existing_ref || hd(SessionHistory.proposal_receipts(ir)).artifact_ref
            assert Enum.any?(ir.tools, &(&1.name == "accept_delivery"))
            [%{id: "accept-draft", name: "accept_delivery", arguments: %{"artifact_ref" => ref}}]

          "draft" in ids and "review-draft" not in ids ->
            [chapter_review("review-draft")]

          "draft" in ids or "read-existing" in ids ->
            ref = existing_ref || hd(SessionHistory.proposal_receipts(ir)).artifact_ref
            [confirm_delivery("adopt", ref)]

          existing_ref ->
            [
              %{
                id: "read-existing",
                name: "read_delivery",
                arguments: %{"artifact_ref" => existing_ref}
              }
            ]

          true ->
            [
              %{
                id: "draft",
                name: "propose_prose",
                arguments: initial_prose_args(work.id, "水声", body)
              }
            ]
        end

      {:ok, %{content: if(calls == [], do: "已处理。", else: ""), tool_calls: calls}}
    end)

    {:ok, started} = AuthoringAgent.start_turn(params)
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q, "available_actions" => actions}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    [draft] =
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert q["source_tool_result_ref"] == "adopt"
    edit = Enum.find(draft["eligible_effects"], &(&1["action_type"] == "edit_then_accept"))
    action = Map.put(edit, "payload", %{"edited_content" => edited})

    assert q["material_refs"] == ["artifact:" <> draft["artifact_id"]]
    assert ReadingProjectionService.chapter_directory(work.id) == []

    later = Enum.find(actions, &(&1["response_kind"] == "defer"))
    answer = %{reply_to(q, "defer-draft", later["label"]) | action_id: later["action_id"]}
    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, answer, scope)
    await_idle(scope)
    assert {:ok, %{facts: [_]}} = WorkArchiveService.read(work.id, "later")
    assert ReadingProjectionService.chapter_directory(work.id) == []

    assert {:error, :adoption_action_unavailable} =
             NovelApplication.AdoptionService.handle_action(work.id, started.session_id, action)

    material =
      if route == :manual do
        %{
          "candidate_ref" => hd(q["material_refs"]),
          "source_turn_ref" => draft["source_turn_ref"],
          "edited_content" => edited
        }
      end

    {:ok, _} =
      run_turn(%{
        work_id: work.id,
        session_id: started.session_id,
        turn_id: "use-draft",
        text: decision,
        material: material
      })

    await_idle(scope)
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == expected
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "later")
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "decisions")
  end

  for mode <- [
        :discard,
        :continue,
        :explicit_text,
        :discussion,
        :main,
        :unseen,
        :excerpt,
        :read_only,
        :edited,
        :return
      ] do
    test "unified author question commits only authorized real prose: #{mode}", %{work: work} do
      assert_unified_question_effect(work, unquote(mode))
    end
  end

  for mode <- [:accept, :discuss] do
    test "ordinary outline edits bind the offered business field, not preview or identity: #{mode}",
         %{work: work} do
      assert_ordinary_design_edit(work, unquote(mode))
    end
  end

  defp assert_ordinary_design_edit(work, mode) do
    alias NovelApplication.AgentTools
    alias NovelPersistence.{AdoptionRepository, WorkArchiveRepo}

    assert {:ok, _} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "正式第一章", "桥下红灯未灭。"))

    directory = ReadingProjectionService.chapter_directory(work.id)
    assert [_] = directory
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == "桥下红灯未灭。"
    target = "main_outline:" <> work.id

    Stub.set_handler(fn _ ->
      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             id: "ordinary-outline",
             name: "propose_outline",
             arguments: %{
               "title" => "全书走向",
               "main_outline" => %{
                 "target_ref" => target,
                 "synopsis" => "寻找钟声",
                 "plot_points" => [%{"mode" => "create", "content" => "原计划第一章"}]
               },
               "request_confirmation" => true,
               "after_answer" => "finish"
             }
           }
         ]
       }}
    end)

    assert {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "拟一版全书走向后让我确认。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 5000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 5000
    [ref] = q["material_refs"]

    [entry] =
      Enum.filter(AdoptionRepository.delivery_history(work.id).deliveries, & &1["pending"])

    field =
      Enum.find(
        entry["editable_design_fields"],
        &(&1["id"] == "main_outline/plot_points/0/content")
      )

    assert field["value"] == "原计划第一章"
    [accept, discuss, _] = q["options"]
    fields = %{field["id"] => "修改计划第一章"}

    edit = %{
      "artifact_ref" => ref,
      "source_turn_ref" => entry["source_turn_ref"],
      "design_fields" => fields
    }

    bad = %{edit | "design_fields" => %{"main_outline/target_ref" => "伪造"}}

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               run.run_id,
               Map.put(choose(q, "bad", accept["label"]), :outline_edit, bad),
               scope
             )

    assert {:ok, %{main_outline: %{}}} = WorkArchiveRepo.outline_snapshot(work.id)
    option = if mode == :accept, do: accept, else: discuss
    index = if mode == :accept, do: "1", else: "2"

    reply =
      Map.merge(reply_to(q, "edited", option["label"]), %{
        action_id: "choice:" <> q["question_ref"] <> ":" <> index,
        candidate_ref: option["value"],
        outline_edit: edit
      })

    assert {:ok, _} = AuthoringAgent.answer_question(run.run_id, reply, scope)
    await_idle(scope)
    assert {:ok, snapshot} = WorkArchiveRepo.outline_snapshot(work.id)

    assert ReadingProjectionService.chapter_directory(work.id) == directory
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == "桥下红灯未灭。"

    if mode == :accept do
      assert snapshot.main_outline["synopsis"] == "寻找钟声"
      assert [%{"content" => "修改计划第一章"}] = snapshot.main_outline["plot_points"]

      assert [
               %{
                 "outcome" => "edited_accepted",
                 "payload" => %{"main_outline" => %{"synopsis" => "寻找钟声"}}
               }
             ] =
               Enum.filter(
                 AdoptionRepository.delivery_history(work.id).deliveries,
                 &(&1["artifact_id"] == entry["artifact_id"])
               )

      context = lookup_delivery_context(work.id, run.session_id, "全书走向")

      assert %{observation: %{status: "ok"} = history} =
               AgentTools.execute(
                 "read_delivery",
                 %{"artifact_ref" => ref, "view" => "result"},
                 "design-effect",
                 context
               )

      assert [%{"data" => %{"adopted_version" => %{"version_ref" => adopted}}}] =
               history.content["facts"]

      assert %{observation: %{status: "ok"} = read} =
               AgentTools.execute(
                 "read_delivery",
                 %{"artifact_ref" => ref, "version_ref" => adopted},
                 "adopted-design",
                 context
               )

      assert [
               %{
                 "data" => %{
                   "payload" => payload,
                   "edit_kind" => "design_fields",
                   "edited_fields" => field_ids
                 }
               }
             ] = read.content["facts"]

      assert field_ids == Map.keys(fields)

      assert get_in(payload, ["main_outline", "plot_points", Access.at(0), "content"]) ==
               "修改计划第一章"

      refute Map.has_key?(payload, "preview")
      assert read.content["summary"] =~ "不重建"
      assert is_nil(NovelApplication.MaterialSource.key(read))
    else
      assert snapshot.main_outline == %{}

      assert {:ok,
              %{
                "edited_design_fields" => ^fields,
                "payload" => %{"main_outline" => %{"synopsis" => "寻找钟声"}}
              }} =
               AdoptionRepository.pending_creative_candidate(work.id, entry["artifact_id"])
    end
  end

  test "整卷大纲手改后继续讨论，只修指定章，整卷一次确认且不建立实际目录", %{work: work} do
    alias NovelPersistence.{AdoptionRepository, WorkArchiveRepo}
    chapters = for n <- 1..30, do: "第#{n}晚，阿遥在修表铺听见钟声。"
    first = %{"title" => "第一卷 夜钟", "chapters" => chapters}
    hand = put_in(first["chapters"], List.replace_at(chapters, 2, "阿遥把表拨慢一刻，没告诉父亲。"))

    submit = fn call, input, options ->
      Stub.set_handler(fn ir ->
        ids = NovelCommon.RequestIR.call_ids(ir.messages)

        cond do
          input["candidate_ref"] && "find-volume" not in ids ->
            {:ok,
             %{
               content: "",
               tool_calls: [
                 %{id: "find-volume", name: "search_deliveries", arguments: %{"query" => "夜钟"}}
               ]
             }}

          input["candidate_ref"] && "read-volume" not in ids ->
            {:ok,
             %{
               content: "",
               tool_calls: [
                 %{
                   id: "read-volume",
                   name: "read_delivery",
                   arguments:
                     structured_version_args(ir, input["candidate_ref"], "author_input:hand")
                 }
               ]
             }}

          true ->
            input =
              if input["candidate_ref"] do
                page =
                  Enum.find(
                    NovelCommon.RequestIR.Observation.usable_observations(ir),
                    &(&1.call_id == "read-volume")
                  )

                assert page.content["edit_source"]["author_input_ref"] == "author_input:hand"

                %{
                  "base_delivery_ref" => page.content["version_ref"],
                  "changes" => input["changes"]
                }
              else
                input
              end

            {:ok,
             %{
               content: "",
               tool_calls: [
                 %{
                   id: call,
                   name: "propose_outline",
                   arguments: %{
                     "title" => "夜钟分章稿",
                     "volume_plan" => input,
                     "request_confirmation" => true,
                     "after_answer" => "finish"
                   }
                 }
               ]
             }}
        end
      end)

      assert {:ok, run} = AuthoringAgent.start_turn(Map.put(options, :work_id, work.id))
      assert_receive {:turn_result, %{"status" => "running", "author_question" => question}}, 5000
      assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 5000

      assert [ref] = question["material_refs"]

      assert [entry] =
               Enum.filter(
                 AdoptionRepository.delivery_history(work.id).deliveries,
                 &(&1["pending"] and "artifact:" <> &1["artifact_id"] == ref)
               )

      {run, question, entry}
    end

    {run, q, entry} = submit.("plan", first, %{text: "规划第一卷三十章，一起给我确认。"})
    scope = {work.id, run.session_id}
    [ref] = q["material_refs"]
    [accept, discuss, _] = q["options"]

    edit = %{
      "artifact_ref" => ref,
      "source_turn_ref" => entry["source_turn_ref"],
      "volume_plan" => hand
    }

    assert entry["title"] == "夜钟分章稿"
    mixed = Map.put(Map.drop(edit, ["volume_plan"]), "edited_content", "误投正文")

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               run.run_id,
               Map.put(choose(q, "mixed", accept["label"]), :content_edit, mixed),
               scope
             )

    bad = put_in(edit, ["volume_plan", "chapters"], Enum.drop(chapters, 1))

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               run.run_id,
               Map.put(choose(q, "missing", accept["label"]), :outline_edit, bad),
               scope
             )

    reply =
      Map.merge(reply_to(q, "hand", discuss["label"]), %{
        action_id: "choice:" <> q["question_ref"] <> ":2",
        candidate_ref: discuss["value"],
        outline_edit: edit
      })

    assert {:ok, _} = AuthoringAgent.answer_question(run.run_id, reply, scope)
    await_idle(scope)

    assert {:ok, %{main_outline: %{} = blank, chapters: [], volumes: []}} =
             WorkArchiveRepo.outline_snapshot(work.id)

    assert blank == %{}

    assert {:ok, %{"edited_volume_plan" => ^hand}} =
             AdoptionRepository.pending_volume_plan(work.id, entry["artifact_id"])

    # 后来的手改与准备续改的版本不同，读回当前附稿与跨会话选回前一版分别核对。
    later = put_in(hand["chapters"], List.replace_at(chapters, 2, "阿遥决定卖掉挂钟。"))

    Stub.set_handler(fn ir ->
      if "read-bound-plan" in NovelCommon.RequestIR.call_ids(ir.messages) do
        assert contains_lookup?(ir.messages, "阿遥决定卖掉挂钟。")
        assert contains_lookup?(ir.messages, "author_input:bound-plan")
        {:ok, %{content: "读过你这次的调整。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "read-bound-plan", name: "read_delivery", arguments: %{"artifact_ref" => ref}}
           ]
         }}
      end
    end)

    assert {:ok, _} =
             run_turn(%{
               work_id: work.id,
               session_id: run.session_id,
               turn_id: "bound-plan",
               text: "看看我这次调整的版本。",
               material: %{
                 "candidate_ref" => ref,
                 "source_turn_ref" => entry["source_turn_ref"],
                 "volume_plan" => later
               }
             })

    await_idle(scope)

    line = "父亲把停了十二年的钟重新挂好。"
    changes = [%{"chapter" => 12, "content" => line}]

    {:ok, next_session} = NovelApplication.WorkSessionService.create(work.id)

    {next, current, revised} =
      submit.("adjust", %{"candidate_ref" => ref, "changes" => changes}, %{
        text: "保留我的手改，只调整第十二章，再给我整卷确认。",
        session_id: next_session.id
      })

    expected = List.replace_at(hand["chapters"], 11, line)
    assert revised["draft_origin"] == ref

    assert revised["payload"]["revision_of"]["edit_source"]["author_input_ref"] ==
             "author_input:hand"

    assert next.session_id != run.session_id
    next_scope = {work.id, next.session_id}
    assert {:ok, view} = NovelApplication.WorkSessionService.show(work.id, next.session_id)

    assert [%{"volume_changes" => marks}] =
             Enum.filter(view.deliveries, &(&1["artifact_id"] == revised["artifact_id"]))

    assert Map.keys(marks) |> Enum.sort() == ["11", "2"]
    assert Enum.any?(marks["2"], &(hd(&1) == "prior"))
    refute Enum.any?(marks["2"], &(hd(&1) == "current"))
    assert Enum.any?(marks["11"], &(hd(&1) == "current"))
    assert Enum.map_join(marks["11"], &List.last/1) == line

    assert %{"chapters" => ^expected} =
             NovelDomain.OutlineProposal.volume_plan(revised["payload"])

    assert %{observation: %{status: "ok", content: %{"facts" => facts}}} =
             NovelApplication.AgentTools.execute(
               "read_delivery",
               %{"artifact_ref" => "artifact:" <> revised["artifact_id"]},
               "read-volume-source",
               lookup_delivery_context(work.id, run.session_id, "父亲把停了十二年的钟重新挂好")
             )

    assert Enum.any?(facts, fn fact ->
             get_in(fact, ["data", "revision_source"]) == revised["revision_source"]
           end)

    assert {:ok, %{main_outline: ^blank}} = WorkArchiveRepo.outline_snapshot(work.id)

    assert {:ok, %{"payload" => original, "edited_volume_plan" => ^later}} =
             AdoptionRepository.pending_volume_plan(work.id, entry["artifact_id"])

    assert NovelDomain.OutlineProposal.volume_plan(original) == first
    final = %{"title" => "第一卷 迟到的钟声", "chapters" => expected}

    answer =
      choose(current, "accept-plan", hd(current["options"])["label"])
      |> Map.put(
        :outline_edit,
        %{
          "artifact_ref" => hd(current["material_refs"]),
          "source_turn_ref" => revised["source_turn_ref"],
          "volume_plan" => final
        }
      )

    assert {:ok, _} = AuthoringAgent.answer_question(next.run_id, answer, next_scope)
    await_idle(next_scope)

    assert {:ok, %{main_outline: %{"volume_plans" => [saved]}, chapters: [], volumes: []}} =
             WorkArchiveRepo.outline_snapshot(work.id)

    assert Map.take(saved, ~w(title chapters)) == final
    assert WorkArchiveRepo.profile(work.id, :full).main_outline_text =~ "第12章　" <> line

    assert Enum.any?(AdoptionRepository.delivery_history(work.id).deliveries, fn item ->
             item["artifact_id"] == revised["artifact_id"] and
               item["outcome"] == "edited_accepted"
           end)
  end

  for {mode, label, expected} <- [
        {"replace_scope", "替换《船心里》的整章正文", "她推开钟楼的门。"},
        {"append", "追加到《船心里》末尾", "小船靠岸。\n她等船系稳才推开门。"}
      ] do
    test "已有章复核、确认与实际写入一致：#{mode}", %{work: work} do
      before = "小船靠岸。\n"
      expected = unquote(expected)
      mode = unquote(mode)
      first_draft = "她推开钟楼的门。"
      parent = self()

      assert {:ok, %{"chapter_id" => chapter}} =
               adopt_fixture(work.id, initial_prose_fixture(work.id, "船心里", before))

      Stub.set_handler(fn ir ->
        call =
          case List.last(NovelCommon.RequestIR.Observation.current_turn_observations(ir)) do
            nil ->
              %{name: "read_chapter", id: "read", arguments: %{"chapter_id" => chapter}}

            %{call_id: "read", content: read} ->
              %{
                name: "propose_prose",
                id: "manuscript",
                arguments: %{
                  "purpose" => "deliver",
                  "mode" => mode,
                  "chapter_id" => chapter,
                  "base_hash" => read["base_hash"],
                  "used_materials" => [],
                  "body" => first_draft,
                  "request_confirmation" => true,
                  "after_answer" => "finish"
                }
              }

            %{call_id: "manuscript", status: "ok"} when mode == "append" ->
              assert SessionHistory.current_goal_proposals(ir) == []
              assert [manuscript] = manuscript_contexts(ir)
              assert manuscript =~ before <> first_draft

              %{name: "propose_prose", id: "repeat-while-reviewing", arguments: %{}}

            %{call_id: "repeat-while-reviewing", status: "unavailable", content: result} ->
              assert result["summary"] =~ "当前待交章稿已保存"
              assert result["summary"] =~ "submit_chapter_self_check"
              assert SessionHistory.current_goal_proposals(ir) == []

              update_in(chapter_review("find-append-issue").arguments["checks"], fn [check] ->
                [
                  Map.put(check, "elements", check["elements"] -- ["E27", "E28", "E31"]),
                  %{
                    "elements" => ["E27"],
                    "refs" => ["t2"],
                    "issue" => "推门的句子重复出现。",
                    "impact" => "revise"
                  },
                  %{
                    "elements" => ["E28"],
                    "refs" => ["本稿"],
                    "missing" => "需读回合并稿，核对小船是否已靠岸。",
                    "impact" => "verify"
                  },
                  %{
                    "elements" => ["E31"],
                    "refs" => ["t2"],
                    "issue" => "补清她什么时候下船。",
                    "impact" => "revise"
                  }
                ]
              end)

            %{call_id: "find-append-issue", status: "ok", content: result} ->
              assert [_, _, _] = result["blocking_checks"]

              %{
                name: "submit_chapter_self_check",
                id: "repeat-append-check",
                arguments: %{
                  "checks" => [
                    %{"elements" => ["E28"], "refs" => ["t1"], "checked" => "小船已靠岸。"}
                  ]
                }
              }

            %{call_id: "repeat-append-check", status: "ok", content: result} ->
              assert [false_alarm, false_missing, remaining] = result["blocking_checks"]
              assert false_missing["impact"] == "verify"
              assert is_binary(false_alarm["check_ref"])
              assert is_binary(false_missing["check_ref"])
              assert SessionHistory.current_goal_proposals(ir) == []
              spec = Enum.find(ir.tools, &(&1.name == "submit_chapter_self_check"))
              branches = get_in(spec.input_schema, ~w(properties checks items oneOf))
              correction = Enum.find(branches, &Map.has_key?(&1["properties"], "corrects"))

              assert Enum.sort(correction["properties"]["corrects"]["enum"]) ==
                       Enum.sort([
                         false_alarm["check_ref"],
                         false_missing["check_ref"],
                         remaining["check_ref"]
                       ])

              %{
                name: "submit_chapter_self_check",
                id: "correct-append-review",
                arguments: %{
                  "checks" => [
                    %{
                      "corrects" => false_alarm["check_ref"],
                      "refs" => ["本稿", "t2"],
                      "checked" => "推门只写了一次，先前误把本轮起稿参数又当作一段正文。"
                    },
                    %{
                      "corrects" => false_missing["check_ref"],
                      "refs" => ["本稿", "t1"],
                      "checked" => "当前实际合并稿开头就是小船靠岸，原先缺证判断不成立。"
                    }
                  ]
                }
              }

            %{call_id: "correct-append-review", status: "ok", content: result} ->
              assert SessionHistory.current_goal_proposals(ir) == []
              assert [%{"elements" => ["E31"]}] = result["blocking_checks"]
              assert spec = Enum.find(ir.tools, &(&1.name == "revise_prose"))

              assert get_in(spec.input_schema, ~w(properties items items properties ref enum)) ==
                       ["t2"]

              %{
                name: "revise_prose",
                id: "fix-append",
                arguments: %{
                  "items" => [%{"ref" => "t2", "body" => "她等船系稳才推开门。"}],
                  "used_materials" => []
                }
              }

            %{call_id: id, status: "ok"} when id in ["manuscript", "fix-append"] ->
              assert SessionHistory.current_goal_proposals(ir) == []
              assert [manuscript] = manuscript_contexts(ir)
              assert manuscript =~ expected

              spec = Enum.find(ir.tools, &(&1.name == "submit_chapter_self_check"))

              if id == "fix-append" do
                assert spec.description =~ "复核本次列出的变化和未解问题"
                assert spec.description =~ "已自主修订一轮"
              else
                assert spec.description =~ "首次自检"
              end

              send(parent, :manuscript_reviewed)
              chapter_review("review-existing-chapter")
          end

        {:ok, %{content: "", tool_calls: [call]}}
      end)

      assert {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "给我看这份改稿，等我确认。"})
      scope = {work.id, run.session_id}
      assert_receive :manuscript_reviewed, 3000
      assert_receive {:turn_result, %{"author_question" => question}}, 3000
      assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
      label = hd(question["options"])["label"]
      assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == before

      assert {:ok, _} =
               AuthoringAgent.answer_question(
                 run.run_id,
                 choose(question, "confirm", label),
                 scope
               )

      await_idle(scope)
      assert label =~ unquote(label)
      assert question["question"] == label <> "？"
      assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == expected
    end
  end

  test "主输入要求在手改版上只改第三段，修订稿替换原题，不提前写入", %{work: work} do
    alias NovelCommon.RequestIR
    original = "旧开头。\n旧中段。\n雾散了。"
    edit = "铜铃响了。\n她收起伞。\n雾散了。"

    confirm = %{"request_confirmation" => true, "after_answer" => "finish"}

    {session, %{"candidate_ref" => ref} = original_material} =
      delivered_prose(work, "渡口", original)

    # 两次同文同题的手改分别保留，明确随补充提交的是后一次。
    assert {:ok, _} =
             NovelPersistence.InteractionRepo.record_user_message(%{
               work_id: work.id,
               session_id: session,
               turn_id: "earlier",
               text: "先留着这版。",
               metadata: %{
                 "submission" => %{
                   "kind" => "start",
                   "material" =>
                     Map.merge(original_material, %{
                       "edited_content" => edit,
                       "edited_chapter_title" => "归铃"
                     })
                 }
               }
             })

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      call = fn id, name, args ->
        {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: args}]}}
      end

      cond do
        "new-draft" in ids ->
          assert SessionHistory.proposal_receipts(ir) == []
          assert [context] = manuscript_contexts(ir)
          assert context =~ "铜铃响了。\n她收起伞。\n雾更浓了。"
          {:ok, %{content: "", tool_calls: [chapter_review("review-new-draft")]}}

        "read-edited" in ids ->
          page =
            Enum.find(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "read-edited")
            )

          assert page.content["edit_source"]["author_input_ref"] == "author_input:revise"
          hash = page.content["base_hash"]

          assert [context] = manuscript_contexts(ir)
          assert context =~ "作者已提交的手改版"
          assert context =~ "最新作者发言后已读全同版原文"
          assert context =~ ref
          assert context =~ hash
          refute context =~ edit

          call.(
            "new-draft",
            "propose_prose",
            Map.merge(confirm, %{
              "purpose" => "deliver",
              "mode" => "revise_candidate_segments",
              "candidate_ref" => ref,
              "candidate_base_hash" => hash,
              "used_materials" => [],
              "items" => [
                %{
                  "operation" => "replace_text",
                  "target_segment_refs" => ["t3"],
                  "body" => "雾更浓了。"
                }
              ]
            })
          )

        "compare-original" in ids ->
          [page] =
            Enum.filter(
              RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "compare-original")
            )

          assert page.content["base_hash"] == NovelDomain.ProseCandidate.body_hash(original)
          assert page.content["artifact_ref"] == ref
          assert Enum.map_join(page.content["segments"], & &1["text"]) == original
          assert [context] = manuscript_contexts(ir)
          assert context =~ "作者已提交的手改版"
          refute context =~ "最新作者发言后已读全同版原文"
          refute Enum.any?(ir.tools, &(&1.name == "propose_prose"))
          call.("read-edited", "read_delivery", %{"artifact_ref" => ref})

        "confirm-original" in ids ->
          assert [context] = manuscript_contexts(ir)
          assert context =~ "作者已提交的手改版"
          assert context =~ "关联实际原件"
          assert context =~ ref
          reader = Enum.find(ir.tools, &(&1.name == "read_delivery"))
          options = reader.input_schema["properties"]["version_ref"]["enum"]

          original_ref =
            NovelApplication.DeliveryRead.version_ref(
              ref,
              NovelDomain.ProseCandidate.body_hash(original)
            )

          assert original_ref in options
          first = structured_version_args(ir, ref, "author_input:earlier")
          current = structured_version_args(ir, ref, "author_input:revise")
          refute first == current

          call.("compare-original", "read_delivery", %{
            "artifact_ref" => ref,
            "version_ref" => original_ref
          })

        "read-original" in ids ->
          {:ok, %{content: "", tool_calls: [confirm_delivery("confirm-original", ref)]}}

        true ->
          call.("read-original", "read_delivery", %{"artifact_ref" => ref})
      end
    end)

    assert {:ok, run} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               session_id: session,
               text: "让我确认这份稿。",
               material: original_material
             })

    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    [ref] = q["material_refs"]
    option = hd(q["options"])

    # 档案只能查原稿。即使旧客户端重放独立动作，也不能绕过正在等待的确认题。
    [draft] =
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert option["candidate_effect"]["target_ref"] == draft["artifact_id"]

    for action <- draft["eligible_effects"],
        action["action_type"] in ~w(accept edit_then_accept discard) do
      input =
        if action["action_type"] == "edit_then_accept",
          do: Map.put(action, "payload", %{"edited_content" => edit}),
          else: action

      assert {:error, :adoption_action_unavailable} =
               NovelApplication.AdoptionService.handle_action(work.id, run.session_id, input)
    end

    material = %{
      "candidate_ref" => ref,
      "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
      "edited_content" => edit,
      "edited_chapter_title" => "归铃"
    }

    opts = %{
      turn_id: "revise",
      text: "只改第三段，再让我确认。",
      expected_goal_version: 1,
      visible_material_ref: ref,
      material: material
    }

    assert {:ok, _} = AuthoringAgent.steer(run.run_id, opts, scope)
    assert_receive {:turn_result, %{"author_question" => fresh}}, 4000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert fresh["question_ref"] != q["question_ref"]

    assert "review-new-draft" in RequestIR.call_ids(
             SessionHistory.load_messages(work.id, run.session_id)
           )

    assert {:ok, %{open_author_question_turn_results: [open], transcript: turns}} =
             NovelApplication.WorkSessionService.show(work.id, run.session_id)

    assert open["author_question"]["question_ref"] == fresh["question_ref"]

    assert Enum.any?(
             turns,
             &(get_in(&1.turn_result, ["author_question", "close_reason"]) == "superseded")
           )

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(run.run_id, choose(q, "old", option["label"]), scope)

    assert ReadingProjectionService.chapter_directory(work.id) == []

    assert [latest, old] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert old["payload"]["body"] == original

    assert {:error, :adoption_action_unavailable} =
             NovelApplication.AdoptionService.handle_action(
               work.id,
               run.session_id,
               option["candidate_effect"]
             )

    assert fresh["material_refs"] == ["artifact:" <> latest["artifact_id"]]
    assert latest["payload"]["body"] == "铜铃响了。\n她收起伞。\n雾更浓了。"

    assert latest["payload"]["revision_of"]["edit_source"]["author_input_ref"] ==
             "author_input:revise"

    assert latest["revision_source"]["artifact_ref"] == ref

    assert {:ok, direct} =
             NovelPersistence.AdoptionRepository.delivery_context(work.id, latest["artifact_id"])

    assert direct["revision_source"] == latest["revision_source"]
    assert direct["pending"] == true
    assert direct["payload"]["body"] == latest["payload"]["body"]

    assert latest["editable_chapter_title"] == "归铃"
    assert old["payload"]["chapter_title"] == "渡口"

    assert {:ok, _} =
             AuthoringAgent.answer_question(
               run.run_id,
               choose(fresh, "new", hd(fresh["options"])["label"]),
               scope
             )

    await_idle(scope)

    assert [%{title: "归铃"}] = ReadingProjectionService.chapter_directory(work.id)

    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) ==
             latest["payload"]["body"]
  end

  for target <- [:main_edit, :discussed_edit, :original, :title_only, :main_title] do
    test "主输入明确采用实际指定的版本，漏传版本时零写入 #{target}", %{work: work} do
      verify_sent_version(work, unquote(target))
    end
  end

  test "主输入讨论眼前手改稿后原题失效，无关补充保留原题，另行授权才采用手改", %{work: work} do
    verify_sent_version(work, :follow_up)
  end

  defp verify_sent_version(work, target) do
    alias NovelCommon.RequestIR
    alias NovelDomain.ProseCandidate
    original = "老周把船票从兜里摸出来。\n风停了。"
    from_main = target in [:main_edit, :main_title]
    renamed = target in [:title_only, :main_title]
    edited = if renamed, do: original, else: "老周的袖口缝着一粒青瓷纽扣。\n风停了。"

    edit =
      if renamed,
        do: %{"edited_chapter_title" => "错船", "edited_content" => edited},
        else: %{"edited_content" => edited}

    title = if renamed, do: "错船", else: "候船"
    expected = if target == :original, do: original, else: edited
    decision = if target == :original, do: "改用最初交付原稿写入第一章。", else: "只采用手改版，写入第一章。"
    bound = from_main or target == :original

    {session, %{"candidate_ref" => ref} = original_material} =
      delivered_prose(work, "候船", original)

    input_turn =
      cond do
        from_main -> "decision"
        target == :follow_up -> "follow-up"
        true -> "handoff"
      end

    "artifact:" <> id = ref
    edited_key = NovelDomain.CandidateVersion.submitted_key(id, session, input_turn)
    original_key = ProseCandidate.body_hash(original)
    hash = if target == :original, do: original_key, else: edited_key

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      args = %{"artifact_ref" => ref}

      call = fn id, name, input -> [%{id: id, name: name, arguments: input}] end

      calls =
        cond do
          "read-result" in ids ->
            page =
              Enum.find(
                RequestIR.Observation.usable_observations(ir),
                &(&1.call_id == "read-result")
              )

            assert page.content["view"] == "result"

            assert [
                     %{
                       "data" => %{
                         "adopted_version" => %{"version_ref" => result_version},
                         "effect_scope" => %{"chapter_id" => _}
                       }
                     }
                   ] = page.content["facts"]

            if target != :original do
              [fact] = page.content["facts"]

              assert fact["data"]["adopted_version"]["author_input_ref"] ==
                       "author_input:" <> input_turn
            end

            assert result_version == NovelApplication.DeliveryRead.version_ref(ref, hash)
            assert NovelApplication.MaterialSource.key(page) == nil
            refute Jason.encode!(page.content) =~ edited
            []

          "commit" in ids ->
            assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == expected
            call.("read-result", "read_delivery", %{"artifact_ref" => ref, "view" => "result"})

          "read" in ids ->
            assert Enum.any?(RequestIR.Observation.usable_observations(ir), fn obs ->
                     obs.call_id == "read" and obs.content["base_hash"] == hash and
                       obs.content["chapter_title"] == title and
                       hd(obs.content["segments"])["text"] == hd(String.split(expected, "\n"))
                   end)

            chosen =
              if bound,
                do: args,
                else:
                  Map.put(
                    args,
                    "version_ref",
                    NovelApplication.DeliveryRead.version_ref(ref, hash)
                  )

            call.("commit", "accept_delivery", chosen)

          "missing" in ids ->
            assert ReadingProjectionService.chapter_directory(work.id) == []
            assert Jason.encode!(ir.messages) =~ "invalid_tool_arguments"

            selection =
              if bound,
                do: %{},
                else: %{"version_ref" => NovelApplication.DeliveryRead.version_ref(ref, hash)}

            call.("read", "read_delivery", Map.put(selection, "artifact_ref", ref))

          target == :follow_up and "confirm-draft" in ids and
              ir.run.goal["source_ref"] != "author_input:decision" ->
            case Enum.find(ir.tools, &(&1.name == "resolve_author_question")) do
              nil ->
                assert "discuss" in ids

                refute Enum.any?(
                         ir.tools,
                         &(&1.name in ~w(accept_delivery discard_delivery ask_author propose_prose))
                       )

                []

              spec ->
                assert spec.description =~ "discuss_only"

                item = spec.input_schema["properties"]["resolutions"]["items"]
                [question] = item["properties"]["question_ref"]["enum"]

                assert item["properties"]["outcome"]["enum"] ==
                         ~w(discuss_only withdraw_confirmation)

                turn =
                  ir.messages
                  |> Enum.filter(&(&1.role == "user"))
                  |> List.last()
                  |> Map.fetch!(:source_refs)
                  |> hd()
                  |> then(&(&1["ref"] || &1[:ref]))

                resolution = %{
                  "resolutions" => [%{"question_ref" => question, "outcome" => "discuss_only"}]
                }

                cond do
                  turn == "author_input:follow-up" ->
                    call.("discuss", spec.name, resolution)

                  "mixed" in ids ->
                    assert turn == "author_input:other"
                    []

                  true ->
                    # 无关补充被误解为讨论并同时重提时，不能关掉原确认或加题。
                    [ask_call("repeat", "要不要再确认一次？") | call.("mixed", spec.name, resolution)]
                end
            end

          "confirm-draft" in ids ->
            assert Jason.encode!(ir.messages) =~ if(renamed, do: "错船", else: "青瓷纽扣")

            other =
              if target == :original, do: edited_key, else: original_key

            missing =
              if bound,
                do:
                  Map.put(
                    args,
                    "version_ref",
                    NovelApplication.DeliveryRead.version_ref(ref, other)
                  ),
                else: args

            call.("missing", "accept_delivery", missing)

          "read-original" in ids ->
            [confirm_delivery("confirm-draft", ref)]

          true ->
            call.("read-original", "read_delivery", args)
        end

      text =
        cond do
          calls != [] -> ""
          "commit" in ids -> "已采用。"
          "discuss" in ids -> "青瓷纽扣让动作更具体。"
          true -> "可以另谈下一章。"
        end

      {:ok, %{content: text, tool_calls: calls}}
    end)

    {:ok, started} =
      AuthoringAgent.start_turn(%{
        work_id: work.id,
        session_id: session,
        text: "读这份稿，等我决定。",
        material: original_material
      })

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => q}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    [accept, discuss, _] = q["options"]
    [ref] = q["material_refs"]
    turn = accept["candidate_effect"]["source_turn_ref"]

    if from_main do
      opts = %{
        turn_id: "decision",
        text: decision,
        expected_goal_version: 1,
        visible_material_ref: ref,
        material: Map.merge(edit, %{"candidate_ref" => ref, "source_turn_ref" => turn})
      }

      assert {:ok, _} = AuthoringAgent.steer(started.run_id, opts, scope)
      assert_receive {:turn_result, %{"status" => "completed"}}, 5000
    else
      if target == :follow_up do
        opts = %{
          turn_id: "other",
          text: "下一章的标题先放一放。",
          expected_goal_version: 1,
          visible_material_ref: ref
        }

        assert {:ok, _} = AuthoringAgent.steer(started.run_id, opts, scope)
        assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

        material = Map.merge(edit, %{"candidate_ref" => ref, "source_turn_ref" => turn})
        follow = Map.merge(opts, %{turn_id: "follow-up", text: "这版开头会不会太直接？", material: material})
        assert {:ok, _} = AuthoringAgent.steer(started.run_id, follow, scope)
        assert_receive {:turn_result, %{"status" => "completed"}}, 3000
        await_idle(scope)

        assert {:ok, %{open_author_question_turn_results: [], transcript: turns}} =
                 NovelApplication.WorkSessionService.show(work.id, started.session_id)

        assert Enum.any?(turns, fn row ->
                 question = row.turn_result && row.turn_result["author_question"]

                 question && question["question_ref"] == q["question_ref"] &&
                   question["close_reason"] == "covered" &&
                   !question["committed_candidate_effect"]
               end)

        assert {:error, :not_found} =
                 AuthoringAgent.answer_question(
                   started.run_id,
                   choose(q, "late", accept["label"]),
                   scope
                 )
      else
        reply =
          Map.merge(reply_to(q, "handoff", discuss["label"]), %{
            action_id: "choice:" <> q["question_ref"] <> ":2",
            candidate_ref: discuss["value"],
            content_edit: Map.merge(edit, %{"artifact_ref" => ref, "source_turn_ref" => turn})
          })

        assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, reply, scope)
      end

      await_idle(scope)
      assert ReadingProjectionService.chapter_directory(work.id) == []

      params = %{
        work_id: work.id,
        session_id: started.session_id,
        turn_id: "decision",
        text: decision
      }

      params =
        if target == :original,
          do: Map.put(params, :material, %{"candidate_ref" => ref, "source_turn_ref" => turn}),
          else: params

      assert {:ok, %{turn_result: %{"status" => "completed"}}} = run_turn(params)
    end

    await_idle(scope)
    assert [%{title: ^title, id: id}] = ReadingProjectionService.chapter_directory(work.id)

    assert {:ok, %{title: ^title, content: ^expected}} =
             ReadingProjectionService.chapter_content(id, work.id)

    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == expected
  end

  test "作者原文写入新章使用当前章级位置能力，保留原字和换行", %{work: work} do
    alias NovelCommon.RequestIR

    body = "雨停了。\r\n\r\n阿禾把铃收进怀里。"
    instruction = "第一卷，章名药铃。第一章就用下面这段，别改。"
    goal = instruction <> "\r\n" <> body
    ref = "author_input:my-first-chapter"

    call = fn id, name, arguments ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: arguments}]}}
    end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)
      obs = RequestIR.Observation.visible_observations(ir)
      literal = Enum.find(ir.tools, &(&1.name == "propose_verbatim_content"))

      targets =
        NovelApplication.VerbatimTarget.catalog(
          ir,
          Enum.filter(ir.tools, &(&1.name == "propose_prose")),
          SessionHistory.proposal_receipts(ir),
          SessionHistory.supplied_creation_target(ir, ir)
        )

      cond do
        "write-literal" in ids ->
          assert %{status: "ok", content: %{"action_status" => "adopted"}} =
                   Enum.find(obs, &(&1.call_id == "write-literal"))

          assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == body
          {:ok, %{content: "第一章写好了，原文未改。", tool_calls: []}}

        "literal-prose" in ids ->
          assert %{status: "ok", content: %{"artifact_id" => id}} =
                   Enum.find(obs, &(&1.call_id == "literal-prose"))

          call.("write-literal", "accept_delivery", %{"artifact_ref" => "artifact:" <> id})

        "directory" in ids ->
          [{target_ref, _}] =
            Enum.filter(targets, fn {_, option} ->
              option.type == "prose_fragment" and
                get_in(option.payload, ["target", "kind"]) == "opening"
            end)

          branch =
            Enum.find(
              literal.input_schema["oneOf"],
              &(get_in(&1, ["properties", "target", "enum"]) == [target_ref])
            )

          assert Enum.sort(get_in(branch, ["properties", "source_fields", "required"])) ==
                   ~w(body chapter_title volume_title)

          refute Map.has_key?(literal.input_schema["properties"], "payload")

          call.(
            "literal-prose",
            "propose_verbatim_content",
            verbatim_args(
              ir,
              &(&1.type == "prose_fragment" and
                  get_in(&1.payload, ["target", "kind"]) == "opening"),
              %{
                "body" => %{"quote" => body},
                "volume_title" => %{"quote" => "第一卷"},
                "chapter_title" => %{"quote" => "药铃"}
              },
              ref
            )
          )

        true ->
          refute Enum.any?(targets, fn {_, option} -> option.type == "prose_fragment" end)
          call.("directory", "read_archive", %{"facet" => "structure"})
      end
    end)

    assert {:ok, turn} = run_turn(%{work_id: work.id, turn_id: "my-first-chapter", text: goal})
    assert turn.turn_result["status"] == "completed"
    await_idle({work.id, turn.session_id})
    assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == body
    assert [%{title: "药铃"}] = ReadingProjectionService.chapter_directory(work.id)
  end

  test "作者撤销旧确认并明确原文登记时，保留旧原稿且按新目标继续写入", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelPersistence.{AdoptionRepository, WorkArchiveRepo}

    goal = "不要采用扩写小传。按我的原话正式登记：姓名：阿禾；身份：卖药人；叙事角色：主角；简介：父亲三年前入山失踪。"
    ref = "author_input:replacement-goal"

    call = fn id, name, arguments ->
      {:ok, %{content: "", tool_calls: [%{id: id, name: name, arguments: arguments}]}}
    end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)
      observations = RequestIR.Observation.visible_observations(ir)

      cond do
        "registered-effect" in ids ->
          assert %{status: "ok"} =
                   obs = Enum.find(observations, &(&1.call_id == "registered-effect"))

          assert obs.content["action_status"] == "adopted", inspect(obs.content)

          assert [
                   %{
                     name: "阿禾",
                     role: "卖药人",
                     narrative_role: "PROTAGONIST",
                     summary: "父亲三年前入山失踪。"
                   }
                 ] =
                   WorkArchiveRepo.characters(work.id)

          {:ok, %{content: "已按原话登记。", tool_calls: []}}

        "literal" in ids ->
          assert ir.run.goal["source_ref"] == ref
          assert ir.run.goal["version"] == 2

          assert %{status: "ok", content: %{"artifact_id" => id}} =
                   Enum.find(observations, &(&1.call_id == "literal"))

          call.("registered-effect", "accept_delivery", %{"artifact_ref" => "artifact:" <> id})

        "closed-old-effect" in ids ->
          assert %{status: "unavailable"} =
                   Enum.find(observations, &(&1.call_id == "closed-old-effect"))

          assert ir.run.goal["source_ref"] == ref
          assert ir.run.goal["text"] == goal
          assert ir.run.goal["version"] == 2
          assert Enum.any?(ir.tools, &(&1.name == "propose_verbatim_content"))
          assert [] == WorkArchiveRepo.characters(work.id)

          call.(
            "literal",
            "propose_verbatim_content",
            verbatim_character(
              ir,
              %{
                "name" => %{"quote" => "阿禾"},
                "role" => %{"quote" => "卖药人"},
                "summary" => %{"quote" => "父亲三年前入山失踪。"}
              },
              ref
            )
            |> Map.put("narrative_role", "PROTAGONIST")
          )

        "close-old" in ids ->
          assert ir.run.goal["source_ref"] == ref
          assert ir.run.goal["version"] == 2
          [old] = SessionHistory.proposal_receipts(ir)

          call.("closed-old-effect", "accept_delivery", %{"artifact_ref" => old.artifact_ref})

        "old-draft" in ids ->
          assert ir.run.goal["version"] == 1
          spec = Enum.find(ir.tools, &(&1.name == "resolve_author_question"))

          [question] =
            spec.input_schema["properties"]["resolutions"]["items"]["properties"]["question_ref"][
              "enum"
            ]

          call.("close-old", "resolve_author_question", %{
            "resolutions" => [
              %{
                "question_ref" => question,
                "outcome" => "withdraw_confirmation",
                "reason" => "作者要求保留原稿但以明确原话另行登记。"
              }
            ]
          })

        true ->
          call.("old-draft", "propose_new_character", %{
            "changes" => %{"name" => "阿禾", "role" => "卖药人", "summary" => "扩写的未确认背景。"},
            "used_materials" => [],
            "request_confirmation" => true,
            "after_answer" => "continue"
          })
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "拟人物小传，等我决定。"})
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => question}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    [old_ref] = question["material_refs"]
    assert [] == WorkArchiveRepo.characters(work.id)

    assert {:ok, _} =
             AuthoringAgent.steer(
               started.run_id,
               %{
                 text: goal,
                 turn_id: "replacement-goal",
                 expected_goal_version: 1,
                 visible_material_ref: old_ref
               },
               scope
             )

    assert_receive {:turn_result, %{"status" => "completed"}}, 5000
    await_idle(scope)

    assert [%{name: "阿禾", summary: "父亲三年前入山失踪。", status: "ACCEPTED"}] =
             WorkArchiveRepo.characters(work.id)

    assert {:ok, %{open_author_question_turn_results: []}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    assert [%{"pending" => true, "payload" => %{"summary" => "扩写的未确认背景。"}}] =
             Enum.filter(AdoptionRepository.delivery_history(work.id).deliveries, & &1["pending"])
  end

  for {path, first, last} <- [
        {:discuss, 1, 2},
        {:compacted, 1, 2},
        {:rollback, 1, 2},
        {:external, 1, 1},
        {:competing, 1, 1},
        {:both, 1, 1},
        {:one, 1, 3},
        {:none, 3, 3}
      ] do
    test "同组新人物逐人取舍，每项立即生效 #{path}", %{work: work} do
      check_character_group(work, unquote(path), unquote(first), unquote(last))
    end
  end

  for mode <- [:live, :resume] do
    test "写入题独立提交并只接续未决原件 #{mode}", %{work: work} do
      resume_or_continue(work, unquote(mode))
    end
  end

  defp resume_or_continue(work, mode) do
    {run, scope, a, b} = start_characters(work, mode)

    answer = fn run_id, q, turn ->
      option = hd(q["options"])

      input =
        Map.merge(reply_to(q, turn, option["label"]), %{
          action_id: "choice:#{q["question_ref"]}:1",
          candidate_ref: option["value"]
        })

      AuthoringAgent.answer_question(run_id, input, scope)
    end

    assert {:ok, %{agent_run_state: state}} = answer.(run.run_id, a, "first-person")
    assert state["saved_answer_count"] == 0
    assert state["waiting_question_refs"] == [b["question_ref"]]
    assert [%{name: "陈钟"}] = WorkArchiveService.characters(work.id)

    if mode == :resume do
      {owner, _} = AuthoringAgent.runtime_owner(scope)
      GenServer.stop(owner, :normal)
      await_idle(scope)

      assert {:ok, %{question_wait: %{remaining: 1, changed: false}}} =
               NovelApplication.WorkSessionService.show(work.id, run.session_id)

      assert {:ok, %{"run_id" => fresh}} = AuthoringAgent.resume_questions(run.run_id, scope)
      assert_receive {:turn_result, %{"author_question" => pending}}, 3000
      assert pending["origin_ref"] == b["question_ref"]
      assert pending["material_refs"] == b["material_refs"]
      assert {:error, :question_changed} = answer.(fresh, a, "already-closed")
      assert {:ok, _} = answer.(fresh, pending, "second-person")
    else
      assert {:ok, _} = answer.(run.run_id, b, "second-person")
    end

    await_idle(scope)
    assert Enum.sort(Enum.map(WorkArchiveService.characters(work.id), & &1.name)) == ["徐弦", "陈钟"]
  end

  for mode <- [:first_only, :separate_calls] do
    test "人物卡打开时原话只办理明确授权的项 #{mode}", %{work: work} do
      confirm_from_main(work, unquote(mode))
    end
  end

  defp confirm_from_main(work, mode) do
    {started, scope, a, b} = start_characters(work, :from_main)
    text = if mode == :first_only, do: "只确认陈钟，徐弦先别入档。", else: "陈钟和徐弦都按原稿采用。"

    apply_one = fn question, id ->
      %{
        id: id,
        name: "accept_delivery",
        arguments: %{"artifact_ref" => hd(question["material_refs"])}
      }
    end

    author = self()

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "confirm-second" in ids ->
            []

          "confirm-first" in ids and mode == :separate_calls ->
            send(author, {:first_committed, WorkArchiveService.characters(work.id)})
            [apply_one.(b, "confirm-second")]

          "confirm-first" in ids ->
            []

          true ->
            [apply_one.(a, "confirm-first")]
        end

      if calls == [],
        do: send(author, {:confirmed, NovelCommon.RequestIR.Observation.visible_observations(ir)})

      {:ok, %{content: if(calls == [], do: "已核对。", else: ""), tool_calls: calls}}
    end)

    opts = %{
      turn_id: "accept-people",
      expected_goal_version: 1,
      visible_material_ref: hd(a["material_refs"])
    }

    assert {:ok, _} = AuthoringAgent.steer(started.run_id, Map.put(opts, :text, text), scope)
    assert_receive {:confirmed, observations}, 3000

    for obs <- observations, obs.call_id in ["confirm-first", "confirm-second"] do
      assert %{"action_status" => "adopted", "duplicate" => false} = obs.content
    end

    if mode == :first_only do
      assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
      assert [%{name: "陈钟"}] = WorkArchiveService.characters(work.id)

      assert {:ok, %{questions: [remaining]}} =
               NovelPersistence.WorkSessionRepo.question_wait(
                 work.id,
                 started.session_id,
                 started.run_id
               )

      assert remaining["question_ref"] == b["question_ref"]
      discard = List.last(b["options"])

      input =
        Map.merge(reply_to(b, "drop-apprentice", discard["label"]), %{
          action_id: "choice:#{b["question_ref"]}:3",
          candidate_ref: discard["value"]
        })

      assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, input, scope)
      await_idle(scope)
      assert [%{name: "陈钟"}] = WorkArchiveService.characters(work.id)
    else
      if mode == :separate_calls, do: assert_receive({:first_committed, [%{name: "陈钟"}]})
      await_idle(scope)
      assert length(WorkArchiveService.characters(work.id)) == 2
    end
  end

  test "已有身份首次原文小传沿真实取舍建立并采用，不另造人物", %{work: work} do
    person = known_apprentice(work)["subject"]["ref"]
    text = "给徐弦补小传并按原字正式登记：留在旧钟铺。"
    ref = "author_input:exact-first-profile"
    parent = self()

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "first-accept" in ids ->
          send(
            parent,
            {:first_profile_effect, NovelCommon.RequestIR.Observation.visible_observations(ir)}
          )

          {:ok, %{content: "已入档。", tool_calls: []}}

        "first-propose" in ids ->
          [entry] =
            Enum.filter(
              NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
              & &1["pending"]
            )

          payload = entry["payload"]
          assert payload["name"] == "徐弦"
          assert payload["profile_for"]["ref"] == person
          assert payload["material_basis"] != []
          assert [%{"path" => ["summary"]}] = payload["author_source"]["spans"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "first-accept",
                 name: "accept_delivery",
                 arguments: %{"artifact_ref" => "artifact:" <> entry["artifact_id"]}
               }
             ]
           }}

        "first-decisions" in ids ->
          args =
            verbatim_args(
              ir,
              &(&1.type == "character_seed" and &1.payload["profile_for"] == person),
              %{"summary" => %{"quote" => "留在旧钟铺。"}},
              ref
            )

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "first-propose", name: "propose_verbatim_content", arguments: args}
             ]
           }}

        "first-directory" in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "first-decisions",
                 name: "read_author_decisions",
                 arguments: %{"view" => "decisions", "target_ref" => person}
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "first-directory",
                 name: "find_characters",
                 arguments: %{}
               }
             ]
           }}
      end
    end)

    assert {:ok, run} = run_turn(%{work_id: work.id, turn_id: "exact-first-profile", text: text})
    await_idle({work.id, run.session_id})
    assert_receive {:first_profile_effect, observations}

    assert Enum.any?(
             observations,
             &(&1.call_id == "first-accept" and &1.content["action_status"] == "adopted")
           )

    assert [%{name: "徐弦", summary: "留在旧钟铺。"}] = WorkArchiveService.characters(work.id)
  end

  defp start_characters(work, path) do
    target = if path == :external, do: known_apprentice(work)
    {:ok, counter} = Agent.start_link(fn -> if target, do: -2, else: 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(counter, &{&1, &1 + 1}) do
        -2 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "apprentice-directory",
                 name: "find_characters",
                 arguments: %{}
               }
             ]
           }}

        -1 ->
          call = %{
            id: "apprentice",
            name: "read_author_decisions",
            arguments: %{"view" => "decisions", "target_ref" => target["subject"]["ref"]}
          }

          {:ok, %{content: "", tool_calls: [call]}}

        0 ->
          calls =
            for {name, role} <- [{"陈钟", "钟匠"}, {"徐弦", "学徒"}] do
              {person, materials} =
                if target && name == "徐弦" do
                  spec = Enum.find(ir.tools, &(&1.name == "propose_existing_character_profile"))
                  [key] = spec.input_schema["properties"]["used_materials"]["items"]["enum"]
                  {target["subject"]["ref"], [key]}
                else
                  {"new", []}
                end

              args = %{
                "request_confirmation" => false,
                "used_materials" => materials,
                "changes" => %{"name" => name, "role" => role, "summary" => "留在旧钟铺。"}
              }

              %{
                id: "profile-" <> role,
                name:
                  if(person == "new",
                    do: "propose_new_character",
                    else: "propose_existing_character_profile"
                  ),
                arguments:
                  if(person == "new", do: args, else: Map.put(args, "character_ref", person))
              }
            end

          {:ok, %{content: "", tool_calls: calls}}

        1 ->
          refs = SessionHistory.current_goal_proposals(ir) |> Enum.map(& &1.artifact_ref)
          {:ok, %{content: "", tool_calls: [confirm_many("people", refs, "each", "finish")]}}

        _ ->
          {:ok, %{content: "已读到这次的取舍。", tool_calls: []}}
      end
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{work_id: work.id, text: "设计钟匠和学徒，逐人确认，确认就入档。"})

    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"author_question" => a}}, 3000
    assert_receive {:turn_result, %{"author_question" => b}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert Agent.get(counter, & &1) == 2
    Agent.stop(counter)
    {started, scope, a, b}
  end

  defp check_character_group(work, path, first, last) do
    {started, scope, a, b} = start_characters(work, path)
    {owner, _} = AuthoringAgent.runtime_owner(scope)

    assert AuthoringAgent.runtime_snapshot(owner).state["open_question_refs"] ==
             [a["question_ref"]]

    assert a["confirmation_ref"] == b["confirmation_ref"]

    answer = fn q, idx, turn, edit ->
      option = Enum.at(q["options"], idx - 1)

      input =
        Map.merge(reply_to(q, turn, option["label"]), %{
          action_id: "choice:#{q["question_ref"]}:#{idx}",
          candidate_ref: option["value"],
          profile_edit:
            if(edit,
              do: %{
                "artifact_ref" => hd(q["material_refs"]),
                "source_turn_ref" => hd(q["options"])["candidate_effect"]["source_turn_ref"],
                "fields" => edit
              }
            )
        })

      AuthoringAgent.answer_question(started.run_id, input, scope)
    end

    for q <- [a, b] do
      original = hd(q["options"])["candidate_effect"]

      assert {:error, :adoption_action_unavailable} =
               NovelApplication.AdoptionService.handle_action(
                 work.id,
                 started.session_id,
                 original
               )
    end

    assert {:error, :question_changed} = answer.(b, 1, "skip-a", nil)
    assert {:error, :question_changed} = answer.(a, 1, "bad-field", %{"profile_for" => "other"})
    patch = %{"name" => "陈时", "summary" => "只修停在子夜的钟。", "aliases" => ["时叔"]}

    assert {:ok, %{agent_run_state: state}} =
             answer.(a, first, "first", if(first == 1, do: patch))

    assert state["open_question_refs"] == [b["question_ref"]]
    assert state["waiting_question_refs"] == [b["question_ref"]]
    [ref] = a["material_refs"]
    assert %{deliveries: items} = NovelPersistence.AdoptionRepository.delivery_history(work.id)
    original = Enum.find(items, &("artifact:" <> &1["artifact_id"] == ref))
    refute original["pending"]
    assert original["payload"]["name"] == "陈钟"
    assert [remaining] = Enum.filter(items, & &1["pending"])
    assert "artifact:" <> remaining["artifact_id"] == hd(b["material_refs"])

    if first == 1 do
      assert [%{name: "陈时", aliases: ["时叔"], role: "钟匠", summary: "只修停在子夜的钟。"}] =
               WorkArchiveService.characters(work.id)
    else
      assert WorkArchiveService.characters(work.id) == []
    end

    assert {:error, :question_changed} = answer.(a, 1, "old", nil)

    # 后增正文不是两份新人资料的写入前置。即使文学上有疑点也不能拦截。
    if path in [:both, :one] do
      body = if path == :both, do: "徐弦说，陈时从来没有进过钟铺。", else: "雨在渡口停了。"

      assert {:ok, _} =
               adopt_fixture(work.id, initial_prose_fixture(work.id, "雨过", body))
    end

    winner =
      case path do
        :both ->
          # 同一末项只有一次写入，另一方通过投递号查到结果。
          replies = for _ <- 1..2, do: Task.async(fn -> answer.(b, last, "second", nil) end)
          results = Enum.map(replies, &Task.await/1)
          assert Enum.count(results, &match?({:ok, _}, &1)) == 1

          assert {:ok, %{action_status: "received"}} =
                   AuthoringAgent.submission_receipt(scope, "second")

        :competing ->
          results =
            for name <- ["徐九", "徐三"] do
              Task.async(fn -> {name, answer.(b, 1, "finish-" <> name, %{"name" => name})} end)
            end
            |> Enum.map(&Task.await/1)

          assert [winner] = for({name, {:ok, _}} <- results, do: name)
          assert [_] = for({name, {:error, _}} <- results, do: name)
          winner

        :external ->
          occupied_profile(work, b)
          assert {:error, :adoption_action_unavailable} = answer.(b, 1, "stale", nil)

          assert Enum.sort(
                   for p <- WorkArchiveService.characters(work.id), do: {p.name, p.summary}
                 ) ==
                   Enum.sort([{"徐弦", "另一份已采纳的小传。"}, {"陈时", "只修停在子夜的钟。"}])

          assert {:ok, %{changed: false, questions: [_]}} =
                   NovelPersistence.WorkSessionRepo.question_wait(
                     work.id,
                     started.session_id,
                     started.run_id
                   )

          assert {:ok, _} = answer.(b, 3, "discard-instead", nil)

        _ ->
          assert {:ok, _} =
                   answer.(b, last, "second", if(last == 2, do: %{"summary" => "只想找回父亲的怀表。"}))
      end

    await_idle(scope)

    people = WorkArchiveService.characters(work.id)

    case path do
      :competing ->
        assert Enum.sort(Enum.map(people, & &1.name)) == Enum.sort([winner, "陈时"])

      :external ->
        assert length(people) == 2
        assert Enum.any?(people, &(&1.name == "陈时"))
        assert Enum.any?(people, &(&1.name == "徐弦" and &1.summary == "另一份已采纳的小传。"))

      :rollback ->
        verify_item_rollback(work, started.session_id, b)

      path when path in [:discuss, :compacted] ->
        assert [%{name: "陈时", role: "钟匠"}] = people

        assert {:ok, %{open_author_question_turn_results: [], question_wait: nil}} =
                 NovelApplication.WorkSessionService.show(work.id, started.session_id)

        messages = SessionHistory.load_messages(work.id, started.session_id) |> Jason.encode!()
        assert messages =~ "只修停在子夜的钟。"
        assert messages =~ "只想找回父亲的怀表。"
        settle_discussion(work, started.session_id, hd(b["material_refs"]), path)

      :both ->
        assert Enum.sort(Enum.map(people, & &1.name)) == ["徐弦", "陈时"]
        assert Enum.find(people, &(&1.name == "陈时")).aliases == ["时叔"]

      :one ->
        assert [%{name: "陈时", role: "钟匠", summary: "只修停在子夜的钟。"}] = people

      :none ->
        assert people == []
    end
  end

  defp known_apprentice(work) do
    line = "徐弦是钟铺学徒"

    Stub.set_handler(fn ir ->
      if "identify-apprentice" in NovelCommon.RequestIR.call_ids(ir.messages) do
        {:ok, %{content: "记下了。", tool_calls: []}}
      else
        item = %{
          "statement" => %{"quote" => line},
          "scope" => %{"kind" => "work"},
          "subject" => %{"new_person" => "徐弦"}
        }

        call = %{
          id: "identify-apprentice",
          name: "record_author_decisions",
          arguments: %{"items" => [item]}
        }

        {:ok, %{content: "", tool_calls: [call]}}
      end
    end)

    assert {:ok, started} = run_turn(%{work_id: work.id, turn_id: "person", text: line})
    await_idle({work.id, started.session_id})

    assert {:ok, %{decisions: [row]}} =
             WorkArchiveService.decisions(work.id, started.session_id, %{
               "page" => 0,
               "search" => ""
             })

    row
  end

  defp original_delivery_page(work, "artifact:" <> id) do
    with {:ok, original} <- NovelPersistence.AdoptionRepository.delivery_original(work, id),
         do: WorkArchiveService.delivery_detail_page(original, 0)
  end

  defp occupied_profile(work, b) do
    [ref] = b["material_refs"]
    assert {:ok, %{facts: [fact]}} = original_delivery_page(work.id, ref)
    payload = fact["data"]["payload"]
    assert %{"ref" => "character:" <> _} = payload["profile_for"]

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "character_seed",
               payload: Map.put(payload, "summary", "另一份已采纳的小传。")
             })
  end

  defp verify_item_rollback(work, session, q) do
    alias NovelPersistence.AdoptionRepository
    quote = "按手改入档学徒。"
    Stub.set_handler(fn _ -> {:ok, %{content: "核对当前版本。", tool_calls: []}} end)

    assert {:ok, _} =
             run_turn(%{work_id: work.id, session_id: session, text: quote, turn_id: "confirm-b"})

    await_idle({work.id, session})
    action = hd(q["options"])["candidate_effect"]
    {:ok, entry} = AdoptionRepository.delivery_for_decision(work.id, action["target_ref"])
    author = NovelPersistence.InteractionRepo.author_submission({work.id, session}, "confirm-b")
    options = AdoptionRepository.decision_version_options(work.id, session, entry, author)

    [{hash, _}] =
      Enum.filter(options.versions, fn {_, choice} ->
        get_in(choice[:edit] || %{}, ["profile_edit", "summary"]) == "只想找回父亲的怀表。"
      end)

    submit = fn ->
      AdoptionRepository.apply_dialogue_decision(
        work.id,
        session,
        author,
        action["target_ref"],
        {action["source_turn_ref"], nil},
        "accept",
        hash
      )
    end

    Repo.query!("""
    CREATE TEMP TRIGGER reject_second_character
    BEFORE INSERT ON characters
    WHEN NEW.name = '徐弦' AND EXISTS(SELECT 1 FROM characters WHERE work_id = NEW.work_id AND name = '陈时')
    BEGIN
      SELECT RAISE(ABORT, 'reject_second_character');
    END;
    """)

    try do
      assert_raise Exqlite.Error, ~r/reject_second_character/, submit
    after
      Repo.query!("DROP TRIGGER reject_second_character")
    end

    assert [%{name: "陈时"}] = WorkArchiveService.characters(work.id)
    assert %{deliveries: deliveries} = AdoptionRepository.delivery_history(work.id)
    assert [remaining] = Enum.filter(deliveries, & &1["pending"])
    assert remaining["artifact_id"] == action["target_ref"]
    assert remaining["edited_profile_fields"]["summary"] == "只想找回父亲的怀表。"
    refute Map.has_key?(remaining, "character_confirmation")

    assert {:ok, %{"action_status" => "adopted", "duplicate" => false}} = submit.()
    assert {:ok, %{"duplicate" => true}} = submit.()
    assert length(WorkArchiveService.characters(work.id)) == 2
  end

  defp structured_version_args(ir, ref, source) do
    reader = Enum.find(ir.tools, &(&1.name == "read_delivery"))
    assert reader
    property = reader.input_schema["properties"]["version_ref"]
    assert property
    [_, encoded] = String.split(property["description"], "（实际选项）", parts: 2)
    choices = Jason.decode!(encoded)

    [{selected, _}] =
      Enum.filter(choices, fn {_, item} ->
        item["artifact_ref"] == ref and String.contains?(item["version"], source)
      end)

    assert selected in property["enum"]
    %{"artifact_ref" => ref, "version_ref" => selected}
  end

  # 实际整理只覆盖较早的只读交换。明确区分旧查阅结果与独立保留的作者操作。
  defp compact_character_lookup(work, session, ref) do
    configure_compaction()
    scope = {work.id, session}

    Stub.set_handler(fn ir ->
      if "earlier-profile" in NovelCommon.RequestIR.call_ids(ir.messages) do
        {:ok, %{content: "读过了。", tool_calls: []}}
      else
        call = %{
          id: "earlier-profile",
          name: "read_delivery",
          arguments: structured_version_args(ir, ref, "author_input:second")
        }

        {:ok, %{content: "", tool_calls: [call]}}
      end
    end)

    assert {:ok, _} = run_turn(%{work_id: work.id, session_id: session, text: "看看刚才学徒的资料。"})
    await_idle(scope)
    Stub.set_handler(fn _ -> {:ok, %{content: "再聊聊。", tool_calls: []}} end)
    assert {:ok, _} = run_turn(%{work_id: work.id, session_id: session, text: "先聊聊铺子的门面。"})
    await_idle(scope)

    count_provider(fn body ->
      tokens = if contains_lookup?(body.messages, "只想找回父亲的怀表。"), do: 2000, else: 1000
      {:ok, 200, %{"input_tokens" => tokens}}
    end)

    assert "compacted" == compact_and_wait(scope)
    Application.put_env(:novel_agent, :provider, default: :stub)
  end

  defp settle_discussion(work, session, second, path) do
    if path == :compacted, do: compact_character_lookup(work, session, second)
    text = "学徒也按刚才手改的内容确认入档。"
    {:ok, steps} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      calls =
        case Agent.get_and_update(steps, &{&1, &1 + 1}) do
          0 ->
            if path == :compacted do
              refute contains_lookup?(ir.messages, "只想找回父亲的怀表。")
              refute "earlier-profile" in NovelCommon.RequestIR.call_ids(ir.messages)
            end

            [
              %{
                id: "reread",
                name: "read_delivery",
                arguments: structured_version_args(ir, second, "author_input:second")
              }
            ]

          1 ->
            assert contains_lookup?(ir.messages, "只想找回父亲的怀表。")
            assert contains_lookup?(ir.messages, "author_input:second")

            [
              %{
                id: "accept",
                name: "accept_delivery",
                arguments: structured_version_args(ir, second, "author_input:second")
              }
            ]

          _ ->
            []
        end

      {:ok, %{content: if(calls == [], do: "已处理。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, _} =
             run_turn(%{
               work_id: work.id,
               session_id: session,
               text: text,
               turn_id: "finish-people"
             })

    await_idle({work.id, session})
    Agent.stop(steps)
    people = WorkArchiveService.characters(work.id)
    assert length(people) == 2
    assert Enum.find(people, &(&1.name == "陈时")).role == "钟匠"
    assert Enum.find(people, &(&1.name == "徐弦")).summary == "只想找回父亲的怀表。"
  end

  defp assert_unified_question_effect(work, mode) do
    {:ok, calls} = Agent.start_link(fn -> 0 end)
    goal = "拟写第一章并由我决定是否正式采用" <> if(mode == :continue, do: "，采用后请核对正式正文", else: "")
    body = "风沿着渡口的石阶吹来，沈砚收起湿透的信。"

    {params, ref} =
      if mode == :continue do
        {%{work_id: work.id, text: goal}, nil}
      else
        {session, material} = delivered_prose(work, "渡口", body)

        {%{work_id: work.id, session_id: session, text: "请让我决定是否采用这份稿。", material: material},
         material["candidate_ref"]}
      end

    Stub.set_handler(fn ir ->
      step = Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end)

      calls =
        case step do
          1 when mode == :continue ->
            [
              %{
                id: "draft",
                name: "propose_prose",
                arguments:
                  Map.merge(initial_prose_args(work.id, "渡口", body), %{
                    "request_confirmation" => true,
                    "after_answer" => "continue"
                  })
              }
            ]

          1 ->
            [%{id: "read-existing", name: "read_delivery", arguments: %{"artifact_ref" => ref}}]

          2 when mode == :continue ->
            [chapter_review("review-unified-draft")]

          2 ->
            [confirm_delivery("confirm-fixture", ref)]

          3 when mode == :continue ->
            assert ir.run.goal["text"] == goal
            assert [receipt] = SessionHistory.proposal_receipts(ir)
            assert receipt.source_tool_result_ref == "draft"

            # 按钮执行的是已绑定的操作。续行能看到裁决，不能再拿标签登记另一条取舍。
            assert {:error, :author_source_required} =
                     NovelApplication.AuthorInput.supplied_author_source(
                       ir,
                       "author_input:answer-draft"
                     )

            assert [receipt.artifact_ref] ==
                     for(
                       %{
                         role: "scope_update",
                         provenance: "application",
                         blocks: [%{content: %{"author_decisions" => facts}}]
                       } <- ir.messages,
                       %{"outcome" => "accepted", "artifact_ref" => ref} <- facts,
                       do: ref
                     )

            reader = Enum.find(ir.tools, &(&1.name == "read_delivery"))

            assert reader.input_schema["properties"]["artifact_ref"]["description"] =~
                     receipt.artifact_ref

            assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) == body
            ask = Enum.find(ir.tools, &(&1.name == "ask_author"))
            refute Map.has_key?(ask.input_schema["properties"], "material_refs")

            refute Map.has_key?(
                     ask.input_schema["properties"]["replies"]["items"]["properties"],
                     "candidate_effect"
                   )

            for ref <- [receipt.artifact_ref, "chapter:wrong"] do
              args = Map.put(ask_call("view", "要用什么视角？").arguments, "material_refs", [ref])

              bad =
                NovelApplication.AgentTools.execute("ask_author", args, "not-pending", %{
                  work_id: work.id,
                  actual_request: ir
                })

              assert bad.observation.content["error_code"] == "invalid_question_input"
              assert is_nil(bad.question) and is_nil(bad[:wait])
            end

            rejected =
              NovelApplication.AgentTools.execute(
                "ask_author",
                %{"mode" => "wait", "after_answer" => "continue"},
                "repeat-wait",
                %{
                  work_id: work.id,
                  actual_request: ir,
                  open_questions: [],
                  open_question_refs: []
                }
              )

            assert rejected.observation.content["error_code"] == "question_wait_unavailable"
            assert is_nil(rejected[:wait])
            []

          3 when mode in [:excerpt, :read_only] ->
            assert ir.run.goal["text"] == params.text
            assert Enum.any?(ir.tools, &(&1.name == "propose_prose")) == (mode == :excerpt)
            refute Enum.any?(ir.tools, &(&1.name in ~w(accept_delivery discard_delivery)))

            [
              %{
                id: "read-excerpt",
                name: "read_delivery",
                arguments: %{"artifact_ref" => ref}
              }
            ]

          4 when mode in [:excerpt, :read_only] ->
            assert Enum.any?(NovelCommon.RequestIR.Observation.usable_observations(ir), fn obs ->
                     Enum.any?(obs.content["segments"] || [], &(&1["selected_text"] == "渡口"))
                   end)

            # 即便模型把选中两字解释为整稿定稿，也不能写入。
            [
              %{
                id: "out-of-scope",
                name: "accept_delivery",
                arguments: %{"artifact_ref" => ref}
              }
            ]

          5 when mode in [:excerpt, :read_only] ->
            rejected =
              Enum.find(
                NovelCommon.RequestIR.Observation.visible_observations(ir),
                &(&1.call_id == "out-of-scope")
              )

            assert rejected.content["error_code"] == "tool_not_offered"

            []

          3 when mode in [:main, :unseen] ->
            assert ir.run.goal["text"] == params.text

            [
              %{
                id: "main",
                name: "accept_delivery",
                arguments: %{"artifact_ref" => ref}
              }
            ]

          4 when mode in [:main, :unseen] ->
            assert Jason.encode!(ir.messages) =~
                     if(mode == :main, do: "adopted", else: "tool_not_offered")

            []

          3 when mode == :explicit_text ->
            [
              %{
                id: "unbound",
                name: "accept_delivery",
                arguments: %{"artifact_ref" => "artifact:wrong"}
              },
              %{
                id: "apply-answer",
                name: "accept_delivery",
                arguments: %{"artifact_ref" => ref}
              },
              %{
                id: "repeat-answer",
                name: "accept_delivery",
                arguments: %{"artifact_ref" => ref}
              }
            ]

          4 when mode == :explicit_text ->
            results =
              Map.new(NovelCommon.RequestIR.Observation.visible_observations(ir), fn obs ->
                {obs.call_id, obs.content}
              end)

            assert %{"error_code" => "invalid_tool_arguments"} = results["unbound"]

            assert %{"action_status" => "adopted", "duplicate" => false, "decision_ref" => ref} =
                     results["apply-answer"]

            assert %{"duplicate" => true, "decision_ref" => ^ref} = results["repeat-answer"]
            []

          3 when mode == :discussion ->
            []

          _ ->
            flunk("unexpected provider step #{step}")
        end

      {:ok, %{content: if(calls == [], do: "已回应你的选择。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(params)
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"status" => "running", "author_question" => q}}, 5_000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 5_000
    assert [option, %{"value" => "discuss:" <> _} = discuss, discard] = q["options"]
    assert discard["candidate_effect"]["action_type"] == "discard"
    assert discard["candidate_effect"]["target_ref"] == option["candidate_effect"]["target_ref"]
    assert q["material_refs"] == ["artifact:" <> option["candidate_effect"]["target_ref"]]

    assert q["source_tool_result_ref"] ==
             if(mode == :continue, do: "draft", else: "confirm-fixture")

    assert [pending] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert pending["artifact_id"] == option["candidate_effect"]["target_ref"]
    assert option["candidate_effect"] in pending["eligible_effects"]
    assert discard["candidate_effect"] in pending["eligible_effects"]
    assert option["candidate_effect"]["action_type"] == "accept"
    assert q["question"] == option["label"] <> "？"
    assert ReadingProjectionService.chapter_directory(work.id) == []

    material =
      if mode in [:excerpt, :read_only] do
        %{
          "candidate_ref" => hd(q["material_refs"]),
          "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
          "byte_range" => [9, 15],
          "read_only" => mode == :read_only
        }
      end

    opts = %{
      turn_id: "answer-draft",
      text: "就用这版。",
      expected_goal_version: 1,
      visible_material_ref: if(mode != :unseen, do: hd(q["material_refs"])),
      material: material
    }

    submit = fn ->
      if mode in [:main, :unseen, :excerpt, :read_only] do
        AuthoringAgent.steer(started.run_id, opts, scope)
      else
        answer =
          case mode do
            :discard ->
              Map.merge(reply_to(q, "answer-draft", discard["label"]), %{
                action_id: "choice:" <> q["question_ref"] <> ":3",
                candidate_ref: discard["value"]
              })

            :continue ->
              choose(q, "answer-draft", option["label"])

            :edited ->
              edit = %{
                "artifact_ref" => hd(q["material_refs"]),
                "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
                "edited_content" => "风停了。\n沈砚把信塞进袖口。",
                "edited_chapter_title" => "湿信"
              }

              Map.put(choose(q, "answer-draft", option["label"]), :content_edit, edit)

            :return ->
              edit = %{
                "artifact_ref" => hd(q["material_refs"]),
                "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
                "edited_content" => "只供讨论的手改。"
              }

              Map.merge(reply_to(q, "answer-draft", discuss["label"]), %{
                action_id: "choice:" <> q["question_ref"] <> ":2",
                candidate_ref: discuss["value"],
                content_edit: edit
              })

            :explicit_text ->
              reply_to(q, "answer-draft", "就按刚才这一稿定稿，原样写入正文。")

            :discussion ->
              reply_to(q, "answer-draft", "这一稿不错，不过结尾还想再讨论。")
          end

        AuthoringAgent.answer_question(started.run_id, answer, scope)
      end
    end

    if mode == :edited do
      invalid =
        Map.put(choose(q, "invalid", option["label"]), :content_edit, %{
          "artifact_ref" => "artifact:other",
          "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
          "edited_content" => "错误稿件"
        })

      assert {:error, :question_changed} =
               AuthoringAgent.answer_question(started.run_id, invalid, scope)

      blank =
        Map.put(choose(q, "invalid-title", option["label"]), :content_edit, %{
          "artifact_ref" => hd(q["material_refs"]),
          "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
          "edited_content" => "有效正文",
          "edited_chapter_title" => "  "
        })

      assert {:error, :question_changed} =
               AuthoringAgent.answer_question(started.run_id, blank, scope)

      assert ReadingProjectionService.chapter_directory(work.id) == []
    end

    assert {:ok, _} = submit.()

    if material do
      assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 5000
      assert ReadingProjectionService.chapter_directory(work.id) == []

      assert {:ok, _} =
               AuthoringAgent.answer_question(
                 started.run_id,
                 choose(q, "confirm-original", option["label"]),
                 scope
               )
    end

    if mode == :unseen do
      assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 5000

      assert {:ok, %{open_author_question_turn_results: [_]}} =
               NovelApplication.WorkSessionService.show(work.id, started.session_id)

      assert {:ok, _} = AuthoringAgent.cancel(started.run_id, scope)
    else
      assert_receive {:turn_result, %{"status" => "completed"}}, 5000
    end

    await_idle(scope)

    assert {:ok, %{open_author_question_turn_results: []}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    if mode == :return do
      messages = SessionHistory.load_messages(work.id, started.session_id)
      assert Jason.encode!(messages) =~ "只供讨论的手改。"
      assert Enum.count(messages, &(&1.role == "user")) == 1
    end

    work_id = work.id

    cond do
      mode == :discard ->
        assert_received {:work_decisions_changed, ^work_id}
        assert ReadingProjectionService.chapter_directory(work.id) == []
        assert {:ok, slots} = NovelPersistence.WorkStructureRepo.slot_snapshot(work.id)
        assert {:ok, %{volumes: []}} = NovelDomain.WorkStructure.slot_directory(slots)

        assert [] ==
                 Enum.filter(
                   NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
                   & &1["pending"]
                 )

      mode in [:discussion, :unseen, :return] ->
        refute_received {:work_decisions_changed, ^work_id}
        assert ReadingProjectionService.chapter_directory(work.id) == []

      true ->
        assert_received {:work_decisions_changed, ^work_id}
        assert [chapter] = ReadingProjectionService.chapter_directory(work.id)

        if mode == :edited do
          assert chapter.title == "湿信"

          assert [resolved] =
                   Enum.filter(
                     NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
                     &(not &1["pending"])
                   )

          assert resolved["edited_chapter_title"] == "湿信"
          assert resolved["adopted_effect"]["chapter_title"] == "湿信"
          refute resolved["payload"]["chapter_title"] == "湿信"
        end

        assert ReadingProjectionService.accepted_chapter_prose(work.id, 1) ==
                 if(mode == :edited, do: "风停了。\n沈砚把信塞进袖口。", else: body)

        assert WorkArchiveService.stats(work.id).words_total > 0
    end

    refute_received {:work_decisions_changed, ^work_id}
  end

  test "collect-only completion records the last real answer without another provider call or replayed run",
       %{work: work} do
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ ->
      assert Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end) == 1

      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             id: "ask-decision",
             name: "ask_author",
             arguments: %{
               "after_answer" => "finish",
               "question" => "采用哪个方案？",
               "replies" => [%{"answer" => "方案甲"}]
             }
           }
         ]
       }}
    end)

    params = %{work_id: work.id, turn_id: "collect-only", text: "只记录我的选择"}
    assert {:ok, started} = AuthoringAgent.start_turn(params)
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"status" => "running", "author_question" => q}}, 2_000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 2_000

    answer =
      Map.merge(reply_to(q, "choose-a", nil), %{
        action_id: "choice:#{q["question_ref"]}:1",
        candidate_ref: hd(q["options"])["value"]
      })

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(
               started.run_id,
               %{answer | candidate_ref: "其他选项"},
               scope
             )

    assert {:ok, %{agent_run_state: %{"status" => "completed", "runtime_live" => false}}} =
             AuthoringAgent.answer_question(started.run_id, answer, scope)

    assert_receive {:turn_result,
                    %{
                      "status" => "completed",
                      "agent_run" => %{
                        "transition_reason" => %{"code" => "author_answers_recorded"}
                      }
                    }},
                   2_000

    await_idle(scope)

    run = started.run_id

    assert {:ok, %{run_id: ^run, action_status: "received"}} =
             AuthoringAgent.submission_receipt(scope, answer.turn_id)

    assert {:ok, %{run_id: ^run, action_status: "received"}} =
             AuthoringAgent.submission_receipt(scope, params.turn_id)

    assert {:error, :submission_conflict} =
             AuthoringAgent.answer_question(started.run_id, answer, scope)

    assert Agent.get(calls, & &1) == 1

    assert for(
             %{role: "user", blocks: [%{text: text}]} <-
               SessionHistory.load_messages(work.id, started.session_id),
             do: text
           ) == ["只记录我的选择", "方案甲"]
  end

  test "作者可以直接结束中断的等待，不重问、代答或新增稍后事项", %{work: work} do
    alias NovelApplication.WorkSessionService
    author = self()
    goal = "先问我船期"

    Stub.set_handler(fn _ ->
      send(author, :asked)
      {:ok, %{content: "", tool_calls: [immediate(ask_call("ship", "何时开船？"), "finish")]}}
    end)

    assert {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: goal})
    scope = {work.id, run.session_id}
    assert_receive :asked, 2000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 2000
    {owner, prior} = AuthoringAgent.runtime_owner(scope)
    GenServer.stop(owner, :normal)
    await_idle(scope)

    assert {:ok, %{question_wait: %{run_id: ^prior}}} =
             WorkSessionService.show(work.id, run.session_id)

    assert {:ok, %{"status" => "cancelled", "run_id" => ^prior}} =
             AuthoringAgent.cancel(prior, scope)

    await_idle(scope)

    assert {:ok, %{question_wait: nil, open_author_question_turn_results: [], transcript: rows}} =
             WorkSessionService.show(work.id, run.session_id)

    assert ["cancelled"] ==
             for(
               row <- rows,
               %{"author_question" => q} <- [row.turn_result],
               do: q["close_reason"]
             )

    assert Enum.count(SessionHistory.load_messages(work.id, run.session_id), &(&1.role == "user")) ==
             1

    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "later")
    assert {:error, :question_changed} = AuthoringAgent.resume_questions(prior, scope)
    refute_received :asked
  end

  test "暂存后有多条主输入，原定 finish 的点选也按实际次序合并交回一次", %{work: work} do
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, &{&1 + 1, &1 + 1}) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               choice_call("tone", "用什么基调？", "轻快。"),
               choice_call("view", "用什么视角？", "第一人称。")
             ]
           }}

        2 ->
          {:ok, %{content: "", tool_calls: [wait_call("finish")]}}

        n when n in [3, 4] ->
          ask = Enum.find(ir.tools, &(&1.name == "ask_author"))
          refute Map.has_key?(ask.input_schema["properties"], "question_refs")
          refute Enum.any?(ir.messages, &(&1.role == "user" and hd(&1.blocks)[:text] == "轻快。"))
          {:ok, %{content: "我记下了。", tool_calls: []}}

        5 ->
          send(parent, {:interleaved, ir})
          {:ok, %{content: "我会把第一人称和你补充的基调一起考虑。", tool_calls: []}}

        _ ->
          flunk("重复复核了同一组答案")
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "只确定基调和视角。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => a}}, 3000
    assert_receive {:turn_result, %{"author_question" => b}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, %{action_status: "saved"}} =
             AuthoringAgent.answer_question(run.run_id, choose(a, "tone-1", "轻快。"), scope)

    for {turn, text} <- [{"adjust-1", "还是压抑一些。"}, {"adjust-2", "结尾稍微松一口气。"}] do
      assert {:ok, _} =
               AuthoringAgent.steer(
                 run.run_id,
                 %{turn_id: turn, text: text, expected_goal_version: 1},
                 scope
               )

      assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    end

    assert {:ok, _} =
             AuthoringAgent.answer_question(run.run_id, choose(b, "view-2", "第一人称。"), scope)

    assert_receive {:interleaved, ir}, 3000

    sources =
      Map.new(
        for %{role: "user", provenance: "author", author_turn: facts, source_refs: [source]} <-
              ir.messages,
            do: {source["ref"] || source[:ref], facts}
      )

    assert sources["author_input:adjust-1"]["kind"] == "steer"
    assert sources["author_input:adjust-1"]["prior_author_ref"] == ir.run.goal["source_ref"]
    assert sources["author_input:tone-1"]["kind"] == "choice"
    assert sources["author_input:tone-1"]["question_ref"] == a["question_ref"]
    assert sources["author_input:view-2"]["question_ref"] == b["question_ref"]

    orders =
      for %{role: "scope_update", blocks: blocks} <- ir.messages,
          %{content: %{"context" => %{"answer_order" => order}}} <- blocks,
          do: order

    assert orders == [
             [
               %{"reply_to" => a["question_ref"], "answer_source" => "author_input:tone-1"},
               %{"main_input" => "author_input:adjust-1"},
               %{"main_input" => "author_input:adjust-2"},
               %{"reply_to" => b["question_ref"], "answer_source" => "author_input:view-2"}
             ]
           ]

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)
    assert Agent.get(calls, & &1) == 5
    Agent.stop(calls)
  end

  test "普通题由主输入答复，原话只有一条，不代点，答后可继续", %{work: work} do
    text = "她坐头班车。"

    Stub.set_handler(fn ir ->
      resolve = Enum.find(ir.tools, &(&1.name == "resolve_author_question"))

      calls =
        case delivered_question_refs(ir) do
          [] ->
            refute resolve
            ask = immediate(ask_call("train", "她坐哪班车？"), "continue")
            [ask]

          [ref] when not is_nil(resolve) ->
            assert Enum.any?(ir.tools, &(&1.name == "ask_author"))

            [
              %{
                id: "answered",
                name: resolve.name,
                arguments: %{
                  "resolutions" => [%{"question_ref" => ref, "outcome" => "answered"}]
                }
              }
            ]

          [_] ->
            assert "answered" in NovelCommon.RequestIR.call_ids(ir.messages)

            assert Enum.any?(ir.tools, &(&1.name == "ask_author"))

            assert Map.has_key?(
                     Enum.find(ir.tools, &(&1.name == "ask_author")).input_schema["properties"],
                     "after_answer"
                   )

            []
        end

      {:ok, %{content: if(calls == [], do: "车站还没亮灯。", else: ""), tool_calls: calls}}
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先问我班次，再写一句。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    opts = %{turn_id: "train-answer", expected_goal_version: 1}
    message = Map.put(opts, :text, text)
    assert {:ok, _} = AuthoringAgent.steer(run.run_id, message, scope)
    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)

    assert {:ok, %{transcript: turns, open_author_question_turn_results: []}} =
             NovelApplication.WorkSessionService.show(work.id, run.session_id)

    assert Enum.count(turns, &(&1.role == "user" and &1.text == text)) == 1

    assert [%{"status" => "answered", "submission_id" => "train-answer"}] =
             for(row <- turns, %{"author_question" => q} <- [row.turn_result], do: q)

    assert ReadingProjectionService.chapter_directory(work.id) == []
  end

  test "主消息关联多道普通题，只关闭已答或前提消失的题，余题维持原顺序", %{work: work} do
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, &{&1 + 1, &1 + 1}) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               ask_call("where", "在哪里等？"),
               ask_call("who", "等谁？"),
               ask_call("letter", "信放哪？"),
               ask_call("scarf", "围巾选哪种颜色？"),
               ask_call("train", "坐哪班车？")
             ]
           }}

        2 ->
          {:ok, %{content: "", tool_calls: [wait_call("continue")]}}

        3 ->
          [a, b, c, d, _] = delivered_question_refs(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "resolve",
                 name: "resolve_author_question",
                 arguments: %{
                   "resolutions" => [
                     %{"question_ref" => a, "outcome" => "answered"},
                     %{"question_ref" => b, "outcome" => "answered"},
                     %{"question_ref" => c, "outcome" => "obsolete", "reason" => "这一场取消来信。"},
                     %{
                       "question_ref" => d,
                       "outcome" => "agent_decided",
                       "arrangement" => "围巾写成暗红色。"
                     }
                   ]
                 }
               }
             ]
           }}

        4 ->
          [_, _, _, _, last] = delivered_question_refs(ir)
          spec = Enum.find(ir.tools, &(&1.name == "resolve_author_question"))

          assert [last] ==
                   get_in(
                     spec.input_schema,
                     ~w(properties resolutions items properties question_ref enum)
                   )

          assert Jason.encode!(ir.messages) =~ "围巾写成暗红色。"

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "missing-plan",
                 name: spec.name,
                 arguments: %{
                   "resolutions" => [
                     %{
                       "question_ref" => last,
                       "outcome" => "agent_decided",
                       "reason" => "班次仍须作者决定。"
                     }
                   ]
                 }
               }
             ]
           }}

        5 ->
          assert Enum.any?(ir.tools, &(&1.name == "resolve_author_question"))

          assert Enum.any?(
                   NovelCommon.RequestIR.Observation.visible_observations(ir),
                   &(&1.call_id == "missing-plan" and
                       &1.content["error_code"] == "invalid_tool_arguments")
                 )

          {:ok, %{content: "班次仍由你定。", tool_calls: []}}
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先确定等车场景的细节。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, _} =
             AuthoringAgent.steer(
               run.run_id,
               %{turn_id: "answer", text: "在站台等妹妹，不写信了。围巾颜色你定，班次我亲自选。", expected_goal_version: 1},
               scope
             )

    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, %{transcript: turns, open_author_question_turn_results: [last]}} =
             NovelApplication.WorkSessionService.show(work.id, run.session_id)

    assert last["author_question"]["question"] == "坐哪班车？"

    assert [
             {"answered", "answer"},
             {"answered", "answer"},
             {"closed", nil},
             {"closed", nil},
             {"open", nil}
           ] ==
             for(
               row <- turns,
               %{"author_question" => q} <- [row.turn_result],
               do: {q["status"], q["submission_id"]}
             )

    assert {:ok, _} = AuthoringAgent.cancel(run.run_id, scope)
    await_idle(scope)
    Agent.stop(calls)
  end

  test "处理已有未决问题的声明按题目类型与附件给出合法结果" do
    alias NovelApplication.QuestionAnswers

    base = %{
      supplement: %{
        input: %{turn_id: "answer"},
        ordinary: ["question:a", "question:b", "question:c"]
      },
      saved_answers: [],
      waiting: %{"question_refs" => ["question:a", "question:b", "question:c"]},
      run_id: "run",
      goal_version: 1,
      open_questions: [
        %{
          "question_ref" => "question:a",
          "status" => "open",
          "run_id" => "run",
          "goal_version" => 1,
          "question" => "她上船吗？",
          "options" => []
        },
        %{
          "question_ref" => "question:b",
          "status" => "open",
          "run_id" => "run",
          "goal_version" => 1,
          "question" => "先按哪一版继续打磨？",
          "options" => [],
          "material_refs" => ["artifact:one"]
        },
        %{
          "question_ref" => "question:c",
          "status" => "open",
          "run_id" => "run",
          "goal_version" => 1,
          "question" => "下一步？",
          "options" => []
        }
      ]
    }

    [spec] = QuestionAnswers.resolution_specs(base, nil)
    refute Map.has_key?(spec.input_schema["properties"], "author_input_ref")
    assert spec.input_schema["properties"]["resolutions"]["maxItems"] == 3
    assert spec.description =~ "agent_decided 写明安排"
    assert spec.description =~ "所附稿件只供讨论"

    [plain, attached] = spec.input_schema["properties"]["resolutions"]["items"]["oneOf"]
    assert Enum.sort(plain["properties"]["question_ref"]["enum"]) == ["question:a", "question:c"]
    assert plain["properties"]["outcome"]["enum"] == ["answered", "obsolete", "agent_decided"]
    assert attached["properties"]["question_ref"]["enum"] == ["question:b"]
    assert attached["properties"]["outcome"]["enum"] == ["answered", "obsolete"]
    refute Map.has_key?(attached["properties"], "arrangement")
    assert attached["properties"]["question_ref"]["description"] =~ "附稿仅讨论"

    plain_data = plain["properties"]["question_ref"]["description"]
    assert plain_data =~ "她上船吗？（当前展示）"
    assert plain_data =~ "下一步？（未展示）"

    saved = %{base | saved_answers: [%{"origin" => "question:c"}]}
    [saved_spec] = QuestionAnswers.resolution_specs(saved, nil)
    assert saved_spec.input_schema["properties"]["resolutions"]["maxItems"] == 1
    assert saved_spec.input_schema["properties"]["resolutions"]["description"] =~ "本次最多处理一道题"
    assert saved_spec.description =~ "未发送的内容由作者保留"

    confirmation = %{
      "question_ref" => "question:q",
      "status" => "open",
      "question" => "确认写入「阿芦」？",
      "options" => [
        %{
          "label" => "确认写入「阿芦」？",
          "value" => "choice:q:1",
          "candidate_effect" => %{"action_type" => "accept"}
        }
      ]
    }

    state = %{
      supplement: %{input: %{turn_id: "steer"}, ordinary: [], material: nil},
      saved_answers: [],
      waiting: %{"question_refs" => ["question:q"], "after_answer" => "continue"},
      open_questions: [confirmation]
    }

    [confirm_spec] = QuestionAnswers.resolution_specs(state, {"question:q", "artifact:one"})
    item = confirm_spec.input_schema["properties"]["resolutions"]["items"]
    assert item["properties"]["outcome"]["enum"] == ["discuss_only", "withdraw_confirmation"]
    assert item["properties"]["question_ref"]["enum"] == ["question:q"]
    assert confirm_spec.description =~ "discuss_only"
    assert confirm_spec.description =~ "withdraw_confirmation"
    refute Map.has_key?(confirm_spec.input_schema["properties"], "author_input_ref")
  end

  test "同一题重复结果整批不生效，修正后按实际剩余返回", %{work: work} do
    alias NovelCommon.RequestIR
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, &{&1 + 1, &1 + 1}) do
        1 ->
          {:ok, %{content: "", tool_calls: [ask_call("a", "她上船吗？"), ask_call("b", "她带伞吗？")]}}

        2 ->
          {:ok, %{content: "", tool_calls: [wait_call("continue")]}}

        3 ->
          [a, _b] = delivered_question_refs(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "conflict",
                 name: "resolve_author_question",
                 arguments: %{
                   "resolutions" => [
                     %{"question_ref" => a, "outcome" => "answered"},
                     %{"question_ref" => a, "outcome" => "obsolete", "reason" => "重复"}
                   ]
                 }
               }
             ]
           }}

        4 ->
          send(parent, {:conflict, ir})
          [a, b] = delivered_question_refs(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "fix",
                 name: "resolve_author_question",
                 arguments: %{
                   "resolutions" => [
                     %{"question_ref" => a, "outcome" => "answered"},
                     %{
                       "question_ref" => b,
                       "outcome" => "obsolete",
                       "reason" => "她带伞与否不影响这一场。"
                     }
                   ]
                 }
               }
             ]
           }}

        5 ->
          send(parent, {:fixed, ir})
          {:ok, %{content: "已按你的原话处理。", tool_calls: []}}
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先问两件事，再写一句。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, _} =
             AuthoringAgent.steer(
               run.run_id,
               %{turn_id: "answer", text: "她上船，伞不用问。", expected_goal_version: 1},
               scope
             )

    assert_receive {:conflict, conflict_ir}, 3000

    assert %{status: "unavailable", content: content} =
             Enum.find(
               RequestIR.Observation.visible_observations(conflict_ir),
               &(&1.call_id == "conflict")
             )

    assert content["error_code"] == "invalid_question_resolution"
    assert content["summary"] =~ "重复或处理方式冲突。本次未执行"

    assert_receive {:fixed, fixed_ir}, 3000

    assert %{
             status: "ok",
             content: %{
               "resolved" => [a_ref, b_ref],
               "remaining" => [],
               "production_write_performed" => false,
               "summary" => summary
             }
           } =
             Enum.find(
               RequestIR.Observation.visible_observations(fixed_ir),
               &(&1.call_id == "fix")
             )

    assert summary ==
             "她上船吗？已关联本次作者原话，不再等答。她带伞吗？因她带伞与否不影响这一场。已结束。没有生成作者答案。本组已无待答题。请核对原委托还有哪些工作。"

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)

    assert {:ok, %{transcript: turns, open_author_question_turn_results: []}} =
             NovelApplication.WorkSessionService.show(work.id, run.session_id)

    assert [
             {"answered", "answer"},
             {"closed", nil}
           ] =
             for(
               row <- turns,
               %{"author_question" => %{"question_ref" => ref} = q} <- [row.turn_result],
               ref in [a_ref, b_ref],
               do: {q["status"], q["submission_id"]}
             )
  end

  test "未展示的普通题可改影响或换失效选项，已展示的题只供完整换题", %{work: work} do
    alias NovelCommon.RequestIR
    parent = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, &{&1 + 1, &1 + 1}) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               ask_call("q1", "她上船吗？")
               |> put_in([:arguments, "replies"], [
                 %{"answer" => "上船。"},
                 %{"answer" => "不上船。"}
               ]),
               ask_call("q2", "蓑衣挂在哪儿？")
               |> put_in([:arguments, "replies"], [
                 %{"answer" => "挂在门后。"},
                 %{"answer" => "挂在院子里的屋檐下。"}
               ])
             ]
           }}

        2 ->
          {:ok, %{content: "", tool_calls: [wait_call("continue")]}}

        3 ->
          send(parent, {:resolving, ir})
          [q1, q2] = delivered_question_refs(ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "resolve",
                 name: "resolve_author_question",
                 arguments: %{
                   "resolutions" => [
                     %{"question_ref" => q1, "outcome" => "answered"},
                     %{
                       "question_ref" => q2,
                       "option_changes" => [
                         %{
                           "option_ref" => "choice:#{q2}:1",
                           "effect" => "船家开门时要避开这件滴水的蓑衣，可能在门槛留下水迹。"
                         },
                         %{
                           "option_ref" => "choice:#{q2}:2",
                           "replace_with" => %{
                             "answer" => "挂在屋内靠窗的墙上。",
                             "effect" => "蓑衣可能沾湿窗边那捆干柴。"
                           }
                         }
                       ]
                     }
                   ]
                 }
               }
             ]
           }}

        4 ->
          send(parent, {:after_resolve, ir})
          {:ok, %{content: "我去看看新选项。", tool_calls: []}}

        5 ->
          {:ok, %{content: "好，按这个安排。", tool_calls: []}}
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先问两件事，再写一句。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => q1}}, 3000
    assert_receive {:turn_result, %{"author_question" => q2}}, 3000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, _} =
             AuthoringAgent.steer(
               run.run_id,
               %{turn_id: "answer", text: "她上船了。小屋没有院子。", expected_goal_version: 1},
               scope
             )

    assert_receive {:resolving, resolving_ir}, 3000
    spec = Enum.find(resolving_ir.tools, &(&1.name == "resolve_author_question"))
    items = spec.input_schema["properties"]["resolutions"]["items"]

    change_variant =
      Enum.find(items["oneOf"], &Map.has_key?(&1["properties"], "option_changes"))

    assert change_variant["properties"]["question_ref"]["enum"] == [q2["question_ref"]]

    assert change_variant["properties"]["option_changes"]["items"]["properties"]["option_ref"][
             "enum"
           ] == ["choice:#{q2["question_ref"]}:1", "choice:#{q2["question_ref"]}:2"]

    assert_receive {:after_resolve, after_ir}, 3000

    assert %{status: "ok", content: content} =
             Enum.find(
               RequestIR.Observation.visible_observations(after_ir),
               &(&1.call_id == "resolve")
             )

    assert content["resolved"] == [q1["question_ref"]]
    assert content["remaining"] == [q2["question_ref"]]

    q2_ref = q2["question_ref"]
    option_one = "choice:#{q2_ref}:1"
    option_two = "choice:#{q2_ref}:2"
    new_ref = "choice:#{q2_ref}:3"

    assert [
             %{
               "question_ref" => ^q2_ref,
               "option_ref" => ^option_one,
               "effect" => "船家开门时要避开这件滴水的蓑衣，可能在门槛留下水迹。"
             },
             %{
               "question_ref" => ^q2_ref,
               "option_ref" => ^option_two,
               "replace_with" => %{
                 "answer" => "挂在屋内靠窗的墙上。",
                 "effect" => "蓑衣可能沾湿窗边那捆干柴。"
               },
               "new_option_ref" => ^new_ref
             }
           ] = content["option_changes"]

    assert content["summary"] ==
             "她上船吗？已关联本次作者原话，不再等答。已修正蓑衣挂在哪儿？中挂在门后的影响说明。原答案保留，仍等作者选择。已替换蓑衣挂在哪儿？中失效的挂在院子里的屋檐下。新选项为挂在屋内靠窗的墙上，仍等作者选择。仍待回答蓑衣挂在哪儿。其余进度保留，无需重新发题或等答。"

    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000

    assert {:ok, %{transcript: turns, open_author_question_turn_results: [open]}} =
             NovelApplication.WorkSessionService.show(work.id, run.session_id)

    assert open["author_question"]["question_ref"] == q2_ref

    assert Enum.map(open["author_question"]["options"], & &1["label"]) == [
             "挂在门后。",
             "挂在屋内靠窗的墙上。"
           ]

    assert Enum.map(open["author_question"]["options"], & &1["value"]) == [
             option_one,
             new_ref
           ]

    assert Enum.at(open["author_question"]["options"], 0)["effect"] ==
             "船家开门时要避开这件滴水的蓑衣，可能在门槛留下水迹。"

    assert Enum.at(open["author_question"]["options"], 1)["effect"] == "蓑衣可能沾湿窗边那捆干柴。"
    assert Enum.any?(open["available_actions"], &(&1["candidate_ref"] == new_ref))

    q1_ref = q1["question_ref"]

    assert Enum.any?(turns, fn row ->
             match?(
               %{
                 "author_question" => %{
                   "question_ref" => ^q1_ref,
                   "status" => "answered",
                   "submission_id" => "answer"
                 }
               },
               row.turn_result
             )
           end)

    assert {:ok, _} =
             AuthoringAgent.answer_question(
               run.run_id,
               %{
                 "turn_id" => "pick",
                 "text" => "挂在屋内靠窗的墙上。",
                 "question_ref" => q2_ref,
                 "target_ref" => q2_ref,
                 "source_turn_ref" => q2["source_turn_ref"],
                 "action_id" => "choice:#{q2_ref}:2",
                 "candidate_ref" => new_ref,
                 "expected_goal_version" => q2["goal_version"]
               },
               scope
             )

    assert_receive {:turn_result, %{"status" => "completed"}}, 3000
    await_idle(scope)
  end

  test "等答期间查询补充的回执不重复交办，保留目标和原题，仍可取消",
       %{work: work} do
    {:ok, %{"chapter_id" => chapter}} =
      adopt_fixture(work.id, initial_prose_fixture(work.id, "渡口", "他攥紧了票。"))

    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [immediate(ask_call("ask-old", "原方向？"), "continue")]
           }}

        2 ->
          refute Jason.encode!(ir.messages) =~ "superseded"
          assert Jason.encode!(ir.messages) =~ "调整方向"
          assert ir.run.goal["text"] == "讨论方向"
          read = %{name: "read_chapter", id: "review", arguments: %{"chapter_id" => chapter}}
          {:ok, %{content: "", tool_calls: [read]}}

        3 ->
          ask = Enum.find(ir.tools, &(&1.name == "ask_author"))
          prose = Enum.find(ir.tools, &(&1.name == "propose_prose"))
          assert ask.input_schema["properties"]["mode"]["enum"] == ["register"]
          assert prose.input_schema["properties"]["request_confirmation"]["enum"] == [false]
          refute Map.has_key?(ask.input_schema["properties"], "after_answer")
          refute Map.has_key?(prose.input_schema["properties"], "after_answer")
          {:ok, %{content: "可以，先聊聊方向。", tool_calls: []}}

        _ ->
          flunk("unexpected model call")
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "讨论方向"})
    scope = {work.id, started.session_id}
    assert_receive {:turn_result, %{"status" => "running", "author_question" => old}}, 2_000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 2_000
    opts = %{turn_id: "change-direction", expected_goal_version: 1}
    message = Map.put(opts, :text, "调整方向")
    assert {:ok, %{goal_version: 1}} = AuthoringAgent.steer(started.run_id, message, scope)

    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 2_000

    assert {:ok, %{action_status: "received"}} =
             AuthoringAgent.submission_receipt(scope, message.turn_id)

    assert {:error, :submission_conflict} = AuthoringAgent.steer(started.run_id, message, scope)

    assert {:ok, %{open_author_question_turn_results: [open]}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    assert open["author_question"]["question_ref"] == old["question_ref"]
    assert {:ok, _} = AuthoringAgent.cancel(started.run_id, scope)
    assert_receive {:turn_result, %{"status" => "cancelled"}}, 2_000
    await_idle(scope)

    assert {:ok, %{open_author_question_turn_results: [], transcript: transcript}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    closed =
      for row <- transcript, %{"author_question" => q} <- [row.turn_result], do: q["close_reason"]

    assert closed == ["cancelled"]
    assert Agent.get(calls, & &1) == 3
  end

  test "同组尚在备题时不能抢先把第一题送入下一次模型请求", %{work: work} do
    alias NovelCommon.RequestIR
    author = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "read-more" in ids ->
          send(author, {:preparing, self()})

          receive do
            :wait -> {:ok, %{content: "", tool_calls: [wait_call("finish")]}}
          end

        "who" in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "read-more", name: "read_archive", arguments: %{"facet" => "profile"}}
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               ask_call("who", "谁先出现？"),
               ask_call("where", "地点？")
             ]
           }}
      end
    end)

    {:ok, run} = AuthoringAgent.start_turn(%{work_id: work.id, text: "确定开篇。"})
    scope = {work.id, run.session_id}
    assert_receive {:turn_result, %{"author_question" => first}}, 3000
    assert_receive {:preparing, worker}, 3000
    {pid, _} = AuthoringAgent.runtime_owner(scope)
    assert AuthoringAgent.runtime_snapshot(pid).state["open_question_refs"] == []

    assert {:error, :question_changed} =
             AuthoringAgent.answer_question(run.run_id, reply_to(first, "early", "掌柜"), scope)

    send(worker, :wait)
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 3000
    assert {:ok, _} = AuthoringAgent.cancel(run.run_id, scope)
  end

  test "已展示的独立问题允许回答，迟到的生成结果不能混进后续问答",
       %{work: work} do
    author = self()
    {:ok, calls} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn ir ->
      case Agent.get_and_update(calls, fn n -> {n + 1, n + 1} end) do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [ask_call("ask-a", "基调？")]
           }}

        2 ->
          {:ok,
           %{
             content: "",
             tool_calls: [%{id: "look", name: "read_archive", arguments: %{"facet" => "profile"}}]
           }}

        3 ->
          send(author, {:independent_worker, self()})

          receive do
            :release_old ->
              {:ok,
               %{
                 content: "",
                 tool_calls: [
                   %{
                     id: "stale-question-proposal",
                     name: "propose_new_character",
                     arguments: %{
                       "changes" => %{"name" => "过期内容", "summary" => "有效但已过期的提案"},
                       "request_confirmation" => false,
                       "used_materials" => []
                     }
                   }
                 ]
               }}
          end

        4 ->
          encoded = Jason.encode!(ir.messages)
          assert encoded =~ "author_question_resolutions"
          assert encoded =~ "克制"
          refute "stale-question-proposal" in NovelCommon.RequestIR.call_ids(ir.messages)

          {:ok, %{content: "", tool_calls: [immediate(ask_call("ask-b", "视角？"), "finish")]}}

        5 ->
          assert Jason.encode!(ir.messages) =~ "第三人称"
          {:ok, %{content: "已收齐。", tool_calls: []}}

        _ ->
          flunk("unexpected model call")
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "讨论两个问题"})
    scope = {work.id, started.session_id}

    assert_receive {:turn_result,
                    %{"status" => "running", "author_question" => %{"question" => "基调？"} = a}},
                   2_000

    assert_receive {:independent_worker, worker}, 2_000

    assert {:ok,
            %{
              agent_run_state: %{
                "phase" => "steering",
                "goal" => %{"version" => 1},
                "open_question_refs" => refs
              }
            }} =
             AuthoringAgent.answer_question(
               started.run_id,
               reply_to(a, "early-answer", "克制"),
               scope
             )

    assert refs == []
    assert Agent.get(calls, & &1) == 3
    send(worker, :release_old)
    assert_receive {:turn_result, %{"author_question" => %{"question" => "视角？"} = b}}, 2000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 2_000

    assert {:ok, _} =
             AuthoringAgent.answer_question(
               started.run_id,
               reply_to(b, "last-answer", "第三人称"),
               scope
             )

    assert_receive {:turn_result, %{"status" => "completed", "deliveries" => []}},
                   2_000

    await_idle(scope)
    assert Agent.get(calls, & &1) == 5
  end

  test "a failed run retains its real tool exchange and the next turn can continue", %{work: work} do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      if step == 1 do
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "call-history-1", name: "read_archive", arguments: %{"facet" => "profile"}},
             %{
               id: "call-history-proposal",
               name: "propose_new_character",
               arguments: %{
                 "changes" => %{"name" => "沈砚", "summary" => "已经交付的暂定人物"},
                 "used_materials" => [],
                 "request_confirmation" => false
               }
             }
           ]
         }}
      else
        {:error, %{type: :provider_execution_not_admitted, reason: :context_capacity_exceeded}}
      end
    end)

    assert {:ok, first} =
             run_turn(%{
               work_id: work.id,
               turn_id: "current-commission",
               text: "查一下概况并给出人物候选"
             })

    Agent.stop(step_counter)
    assert first.turn_result["status"] == "failed"
    assert first.turn_result["deliveries"] == []
    assert first.turn_result["assistant_message"]["text"] =~ "本轮已经交出的稿件或资料仍保留"

    assert [pending] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert pending["source_tool_result_ref"] == "call-history-proposal"
    assert pending["pending"] == true
    assert WorkArchiveService.characters(work.id) == []

    assert first.turn_result["agent_run"]["transition_reason"] == %{
             "code" => "context_capacity_exceeded"
           }

    assert AuthoringSessionLog.fetch_segment(first.run_id).header["transition_reason"] ==
             first.turn_result["agent_run"]["transition_reason"]

    await_idle({work.id, first.session_id})

    delivered = "artifact:" <> pending["artifact_id"]

    Stub.set_handler(fn ir ->
      assert "call-history-1" in NovelCommon.RequestIR.call_ids(ir.messages)
      assert "call-history-proposal" in NovelCommon.RequestIR.call_ids(ir.messages)
      assert Enum.any?(ir.messages, &(&1.role == "tool"))

      assert Enum.any?(ir.messages, fn message ->
               message.role == "scope_update" and
                 Enum.any?(message.blocks, fn block ->
                   match?(
                     %{
                       "reason" => %{"code" => "context_capacity_exceeded"},
                       "goal_source_ref" => "author_input:current-commission",
                       "delivered_artifact_refs" => [^delivered]
                     },
                     get_in(block, [:content, "run_transition"])
                   )
                 end)
             end)

      assert [%{artifact_ref: ^delivered}] = SessionHistory.proposal_receipts(ir)
      assert SessionHistory.current_goal_proposals(ir) == []
      {:ok, %{content: "沈砚已经交出。接着商量他与开篇的关系。", tool_calls: []}}
    end)

    assert {:ok, next} =
             run_turn(%{
               work_id: work.id,
               session_id: first.session_id,
               text: "接着刚才的委托。"
             })

    assert next.turn_result["status"] == "completed"
    assert next.turn_result["deliveries"] == []
    assert AuthoringSessionLog.fetch_segment(first.run_id).header["status"] == "failed"
    assert AuthoringSessionLog.fetch_segment(next.run_id).header["status"] == "completed"

    assert {:ok, %{source_refs: [], content: %{"matches" => [_ | _]}}} =
             SessionHistory.read_history(work.id, first.session_id, %{"query" => "查一下概况"})

    assert {:ok, %{status: "ok", source_refs: [%{ref: ref}], content: %{"entries" => entries}}} =
             SessionHistory.read_history(work.id, first.session_id, %{
               "run_id" => first.run_id,
               "run_sequence" => 3
             })

    assert ref == "session_message:#{first.run_id}:3"

    assert [
             %{"kind" => "record", "data" => %{"role" => "user", "provenance" => "author"}},
             %{"kind" => "block", "data" => %{"type" => "text", "text" => "查一下概况并给出人物候选"}}
           ] = entries

    await_idle({work.id, first.session_id})

    Stub.set_handler(fn _ ->
      {:error, %{type: :provider_execution_not_admitted, reason: :context_capacity_exceeded}}
    end)

    assert {:ok, stopped} =
             run_turn(%{work_id: work.id, session_id: first.session_id, text: "再写一份新的资料"})

    assert stopped.turn_result["status"] == "failed"
    assert stopped.turn_result["assistant_message"]["text"] =~ "本轮尚未交出新的稿件或资料"
    refute stopped.turn_result["assistant_message"]["text"] =~ "本轮已经交出的"
    assert stopped.turn_result["deliveries"] == []

    assert Enum.any?(SessionHistory.load_messages(work.id, first.session_id), fn message ->
             Enum.any?(message.blocks, fn block ->
               match?(
                 %{"run_id" => id, "delivered_artifact_refs" => []} when id == stopped.run_id,
                 get_in(block, [:content, "run_transition"])
               )
             end)
           end)
  end

  test "provider output truncation keeps the actual partial reply and ends with a separate system failure",
       %{work: work} do
    Stub.set_handler(fn _ir ->
      {:ok,
       %{
         content: "已找到开篇的第一条线索。",
         tool_calls: [],
         termination: %{completion: "incomplete", reason: "length"}
       }}
    end)

    assert {:ok, first} = run_turn(%{work_id: work.id, text: "查找开篇的全部线索"})
    assert first.turn_result["status"] == "failed"
    assert first.turn_result["assistant_message"]["text"] =~ "输出达到长度上限"

    assert first.turn_result["agent_run"]["transition_reason"] == %{
             "code" => "incomplete_model_response",
             "provider_completion" => "incomplete",
             "provider_reason" => "length"
           }

    history = SessionHistory.load_messages(work.id, first.session_id)

    assert Enum.filter(history, &(&1.role == "assistant")) |> Enum.map(& &1.blocks) ==
             [[%{type: "text", text: "已找到开篇的第一条线索。"}]]

    assert AuthoringSessionLog.fetch_segment(first.run_id).header["transition_reason"] ==
             first.turn_result["agent_run"]["transition_reason"]

    await_idle({work.id, first.session_id})

    Stub.set_handler(fn ir ->
      wire = Jason.encode!(ir.messages)
      assert wire =~ "已找到开篇的第一条线索。"
      assert wire =~ "incomplete_model_response"
      assert wire =~ "length"
      {:ok, %{content: "从已返回的第一条线索继续。", tool_calls: []}}
    end)

    assert {:ok, next} = run_turn(%{work_id: work.id, session_id: first.session_id, text: "继续"})
    assert next.turn_result["status"] == "completed"
  end

  test "control remains responsive while provider is blocked and late cancelled result cannot execute tools",
       %{work: work} do
    author = self()

    Stub.set_handler(fn _ir ->
      send(author, {:provider_waiting, self()})

      receive do
        :release_provider ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "late-proposal",
                 name: "propose_new_character",
                 arguments: %{
                   "changes" => %{"name" => "不能执行的旧候选", "summary" => "有效但已过期的提案"},
                   "request_confirmation" => false,
                   "used_materials" => []
                 }
               }
             ]
           }}
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先生成，再取消"})
    assert_receive {:provider_waiting, worker}, 2_000
    worker_ref = Process.monitor(worker)
    scope = {work.id, started.session_id}

    assert {owner, run_id} = AuthoringAgent.runtime_owner(scope)
    assert run_id == started.run_id
    owner_ref = Process.monitor(owner)

    assert %{state: %{"phase" => "calling_model", "runtime_live" => true}, events: events} =
             AuthoringAgent.runtime_snapshot(owner)

    assert Enum.any?(events, &(&1.event_type == "run_started"))

    assert {:error, :session_busy} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               session_id: started.session_id,
               text: "重复发起"
             })

    assert AuthoringAgent.runtime_owner(scope) == {owner, started.run_id}

    assert Enum.count(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "user")
           ) == 1

    assert {:ok, %{"phase" => "cancelling", "status" => "running"}} =
             AuthoringAgent.cancel(started.run_id, scope)

    assert Process.alive?(worker)
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "running"
    refute_receive {:turn_result, %{"status" => "cancelled"}}, 50

    send(worker, :release_provider)
    assert_receive {:DOWN, ^worker_ref, :process, ^worker, :normal}, 2_000

    assert_receive {:turn_result, %{"status" => "cancelled", "deliveries" => []}},
                   2_000

    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "cancelled"

    assert AuthoringSessionLog.fetch_segment(started.run_id).header["transition_reason"] ==
             %{"code" => "author_cancelled"}

    refute Enum.any?(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "tool")
           )

    assert_receive {:DOWN, ^owner_ref, :process, ^owner, :normal}, 2_000
    assert AuthoringAgent.runtime_owner(scope) == nil

    Stub.set_handler(fn ir ->
      assert Enum.any?(ir.messages, fn message ->
               Enum.any?(message.blocks, fn block ->
                 get_in(block, [:content, "run_transition", "reason", "code"]) ==
                   "author_cancelled"
               end)
             end)

      {:ok, %{content: "原会话继续", tool_calls: []}}
    end)

    assert {:ok, next} = run_turn(%{work_id: work.id, session_id: started.session_id, text: "继续"})
    assert next.turn_result["status"] == "completed"
  end

  test "steer persists author input before ending the old execution and resumes the same run", %{
    work: work
  } do
    author = self()

    Stub.set_handler(fn ir ->
      if Jason.encode!(ir.messages) =~ "不用打斗，改用对话" do
        send(author, {:new_execution, self()})
        {:ok, %{content: "以对话解决冲突。", tool_calls: []}}
      else
        send(author, {:old_execution, self()})

        receive do
          :release_old ->
            {:ok,
             %{
               content: "旧目标不应采用",
               tool_calls: [
                 %{
                   id: "stale-call",
                   name: "propose_new_character",
                   arguments: %{
                     "changes" => %{"name" => "旧目标", "summary" => "有效但已过期的提案"},
                     "used_materials" => [],
                     "request_confirmation" => false
                   }
                 }
               ]
             }}
        end
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "写打斗"})
    assert_receive {:old_execution, worker}, 2_000
    ref = Process.monitor(worker)
    scope = {work.id, started.session_id}

    assert {:ok, %{run_id: run_id, goal_version: 2, agent_run_state: %{"phase" => "steering"}}} =
             AuthoringAgent.steer(
               started.run_id,
               %{text: "不用打斗，改用对话", expected_goal_version: 1, turn_id: "steer-input"},
               scope
             )

    assert run_id == started.run_id

    assert Enum.any?(SessionHistory.load_messages(work.id, started.session_id), fn m ->
             m.role == "user" and m.blocks == [%{type: "text", text: "不用打斗，改用对话"}]
           end)

    refute_receive {:new_execution, _}, 50

    send(worker, :release_old)
    assert_receive {:DOWN, ^ref, :process, ^worker, :normal}, 2_000
    assert_receive {:new_execution, next_worker}, 2_000
    refute next_worker == worker

    assert_receive {:turn_result,
                    %{
                      "status" => "completed",
                      "assistant_message" => %{"text" => "以对话解决冲突。"},
                      "deliveries" => []
                    }},
                   2_000

    assert AuthoringSessionLog.fetch_segment(run_id).header["status"] == "completed"
  end

  test "an actual execution process exit records a failed run and does not kill the run owner before closure",
       %{work: work} do
    author = self()

    Stub.set_handler(fn _ir ->
      send(author, {:worker_ready, self()})

      receive do
        :exit_worker -> exit(:provider_worker_failed)
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "异常退出"})
    assert_receive {:worker_ready, worker}, 2_000
    ref = Process.monitor(worker)
    send(worker, :exit_worker)
    assert_receive {:DOWN, ^ref, :process, ^worker, :provider_worker_failed}, 2_000
    assert_receive {:turn_result, %{"status" => "failed"}}, 2_000
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "failed"
  end

  test "automatic compaction reports the exact scope and tool coverage of the committed checkpoint",
       %{work: work} do
    {scope, original, marker} = compaction_history(work)
    {work_id, sid} = scope

    Application.put_env(:novel_application, :auto_maintenance,
      enabled: true,
      keep_recent_turns: 1
    )

    count_provider(fn body ->
      {:ok, 200,
       %{"input_tokens" => if(contains_lookup?(body.messages, marker), do: 26_000, else: 1000)}}
    end)

    config = Application.fetch_env!(:novel_agent, NovelAgent.Provider.Splash)

    Application.put_env(
      :novel_agent,
      NovelAgent.Provider.Splash,
      Keyword.put(config, :eventsource_fn, fn _, _, _, on_data ->
        on_data.(
          "data: " <>
            Jason.encode!(%{
              "model" => "count-model",
              "choices" => [
                %{"index" => 0, "delta" => %{"content" => "继续创作。"}, "finish_reason" => "stop"}
              ],
              "usage" => %{"prompt_tokens" => 1000, "completion_tokens" => 8}
            }) <> "\n\n"
        )

        on_data.("data: [DONE]\n\n")
        {:ok, 200, ""}
      end)
    )

    assert {:ok, next} = run_turn(%{work_id: work_id, session_id: sid, text: "接着聊"})
    await_idle(scope)
    assert next.turn_result["status"] == "completed"
    run_id = next.run_id

    assert_receive {:agent_event,
                    %{
                      event_type: "checkpoint_created",
                      run_ref: ^run_id,
                      payload: %{covered_counts: counts}
                    }}

    committed = SessionHistory.load_messages(work_id, sid)
    assert Enum.take(committed, length(original)) == original

    assert %{blocks: [block]} =
             Enum.find(
               committed,
               &(&1.role == "checkpoint" and &1.canonical_ref.run_id == run_id)
             )

    assert block.covers.message_refs == []
    assert block.covers.call_ids == ["compact-find", "compact-old-read"]

    assert counts == %{
             tool_exchanges: length(block.covers.call_ids),
             scope_updates: length(block.covers.message_refs)
           }
  end

  test "manual compaction commits only a measured checkpoint and continues from the reduced window",
       %{work: work} do
    {scope, original, marker} = compaction_history(work)
    {work_id, sid} = scope
    {:ok, %{transcript: transcript}} = NovelApplication.WorkSessionService.show(work_id, sid)

    # A provider without a count-only boundary must not generate instead.
    assert "count_unavailable" == compact_and_wait(scope)
    assert SessionHistory.load_messages(work_id, sid) == original

    count_provider(fn _body -> {:ok, 200, %{"input_tokens" => 1000}} end)
    assert "no_change" == compact_and_wait(scope)
    assert SessionHistory.load_messages(work_id, sid) == original

    test_pid = self()

    count_provider(fn body ->
      contains_original = contains_lookup?(body.messages, marker)
      send(test_pid, {:measured_original, contains_original})
      {:ok, 200, %{"input_tokens" => if(contains_original, do: 2000, else: 1000)}}
    end)

    assert {:ok, %{operation_id: id, pid: pid}} = AuthoringAgent.start_compaction(work_id, sid)
    assert "compacted" == await_compaction(id, pid)
    assert_receive {:measured_original, true}
    assert_receive {:measured_original, false}

    committed = SessionHistory.load_messages(work_id, sid)
    assert Enum.drop(committed, -1) == original

    assert %{
             role: "checkpoint",
             canonical_ref: %{run_id: ^id, parent_turn_ref: nil, operation_kind: "compaction"}
           } =
             List.last(committed)

    segment = AuthoringSessionLog.fetch_segment(id)
    assert segment.parent_turn_ref == nil
    assert segment.header["before_tokens"] == 2000
    assert segment.header["after_tokens"] == 1000
    assert Enum.count(committed, &(&1.canonical_ref.run_id == id)) == 1
    assert segment.format_version == "authoring-run-segment/v2"
    refute Map.has_key?(segment.header, "version")

    assert {:ok, %{transcript: ^transcript}} =
             NovelApplication.WorkSessionService.show(work_id, sid)

    context = %{work_id: work_id, session_id: sid}

    assert %{observation: directory, artifact: nil, question: nil} =
             NovelApplication.AgentTools.execute(
               "session_message_read",
               %{"run_id" => id, "run_sequence" => 1},
               "read-compaction-directory",
               context
             )

    assert directory.status == "ok"
    assert directory.source_refs == [%{ref: "session_message:#{id}:1", version: 1}]
    refute Jason.encode!(directory.content["entries"]) =~ marker

    sources =
      for %{"kind" => "covered_source", "data" => data} <- directory.content["entries"], do: data

    old_observation =
      Enum.find(original, fn message ->
        message.role == "tool" and Enum.any?(message.blocks, &(&1.call_id == "compact-old-read"))
      end)

    ref = old_observation.canonical_ref

    expected = %{"run_id" => ref.run_id, "run_sequence" => ref.run_sequence}
    assert %{"locator" => locator} = Enum.find(sources, &(&1["locator"] == expected))
    assert locator == %{"run_id" => ref.run_id, "run_sequence" => ref.run_sequence}

    assert %{observation: page, artifact: nil, question: nil} =
             NovelApplication.AgentTools.execute(
               "session_message_read",
               locator,
               "read-original",
               context
             )

    assert Jason.encode!(page.content["entries"]) =~ marker

    assert page.source_refs == [
             %{ref: "session_message:#{ref.run_id}:#{ref.run_sequence}", version: 1}
           ]

    assert "no_change" == compact_and_wait(scope)
    refute_received {:measured_original, _}
    assert SessionHistory.load_messages(work_id, sid) == committed

    Application.put_env(:novel_agent, :provider, default: :stub)

    Stub.set_handler(fn ir ->
      encoded = Jason.encode!(ir.messages)
      refute contains_lookup?(ir.messages, marker)

      assert Enum.any?(ir.messages, fn message ->
               message.role == "scope_update" and
                 Enum.any?(message.blocks, fn block ->
                   Jason.encode!(block.content["author_decisions"]) =~ marker
                 end)
             end)

      assert encoded =~ "查一下人物档案"
      refute encoded =~ "\"covered_sources\":"
      assert encoded =~ "继续讨论"
      {:ok, %{content: "已继续创作。", tool_calls: []}}
    end)

    assert {:ok, next} = run_turn(%{work_id: work_id, session_id: sid, text: "继续创作"})
    assert next.turn_result["status"] == "completed"
  end

  test "manual compaction releases ownership after cancellation and cannot commit into an exited session",
       %{work: work} do
    {scope, original, marker} = compaction_history(work)
    {work_id, sid} = scope
    test_pid = self()

    count_provider(fn body ->
      if contains_lookup?(body.messages, marker) do
        send(test_pid, {:count_waiting, self()})

        receive do
          :finish_count -> {:ok, 200, %{"input_tokens" => 2000}}
        after
          5000 -> flunk("count-only test did not release its request")
        end
      else
        {:ok, 200, %{"input_tokens" => 1000}}
      end
    end)

    assert {:ok, %{operation_id: id, pid: pid}} = AuthoringAgent.start_compaction(work_id, sid)
    assert_receive {:count_waiting, counter}, 2000
    counter_ref = Process.monitor(counter)
    assert {:error, :session_busy} = AuthoringAgent.start_compaction(work_id, sid)

    assert {:error, :session_busy} =
             AuthoringAgent.start_turn(%{work_id: work_id, session_id: sid, text: "继续"})

    assert {:ok, _} = AuthoringAgent.cancel(id, scope)
    assert "cancelled" == await_compaction(id, pid)
    assert_receive {:DOWN, ^counter_ref, :process, ^counter, _}, 2000
    assert AuthoringAgent.runtime_owner(scope) == nil
    assert AuthoringSessionLog.fetch_segment(id) == nil
    assert SessionHistory.load_messages(work_id, sid) == original

    assert {:ok, %{operation_id: next_id, pid: next_pid}} =
             AuthoringAgent.start_compaction(work_id, sid)

    assert_receive {:count_waiting, next_counter}, 2000
    assert {:ok, _} = NovelApplication.WorkSessionService.create(work_id, %{title: "新的创作会话"})
    send(next_counter, :finish_count)
    assert "session_read_only" == await_compaction(next_id, next_pid)
    assert AuthoringSessionLog.fetch_segment(next_id) == nil
    assert SessionHistory.load_messages(work_id, sid) == original
    assert {:error, :session_read_only} = AuthoringAgent.start_compaction(work_id, sid)
  end

  # The same character trait also occurs in the committed author decision.
  # Only the old read exchange may leave the supplied window.
  defp contains_lookup?(messages, marker) do
    Enum.any?(messages, &(&1.role == "tool" and Jason.encode!(&1) =~ marker))
  end

  defp configure_compaction do
    old = Application.get_env(:novel_application, :auto_maintenance)
    old_splash = Application.get_env(:novel_agent, NovelAgent.Provider.Splash)

    on_exit(fn ->
      Application.put_env(:novel_application, :auto_maintenance, old)

      if old_splash,
        do: Application.put_env(:novel_agent, NovelAgent.Provider.Splash, old_splash),
        else: Application.delete_env(:novel_agent, NovelAgent.Provider.Splash)
    end)

    Application.put_env(:novel_application, :auto_maintenance,
      enabled: false,
      keep_recent_turns: 1
    )
  end

  defp compaction_history(work) do
    configure_compaction()
    marker = "沈砚每逢落雨都要去渡口等一封信"

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "character_seed",
        payload: %{
          "mode" => "create",
          "name" => "沈砚",
          "summary" => marker,
          "material_basis" => []
        }
      })

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "compact-old-read" in ids ->
          {:ok, %{content: "人物档案已查阅。", tool_calls: []}}

        "compact-find" in ids ->
          [person] =
            Enum.find(
              NovelCommon.RequestIR.Observation.usable_observations(ir),
              &(&1.call_id == "compact-find")
            ).content["facts"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "compact-old-read",
                 name: "read_character_profile",
                 arguments: %{"character_ref" => person["ref"]}
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [%{id: "compact-find", name: "find_characters", arguments: %{}}]
           }}
      end
    end)

    assert {:ok, first} = run_turn(%{work_id: work.id, text: "查一下人物档案"})
    scope = {work.id, first.session_id}
    await_idle(scope)

    Stub.set_handler(fn _ir -> {:ok, %{content: "继续讨论。", tool_calls: []}} end)
    assert {:ok, _} = run_turn(%{work_id: work.id, session_id: first.session_id, text: "继续讨论"})
    await_idle(scope)

    messages = SessionHistory.load_messages(work.id, first.session_id)
    assert Enum.any?(messages, &(&1.role == "tool" and Jason.encode!(&1) =~ marker))
    {scope, messages, marker}
  end

  defp count_provider(count) do
    Application.put_env(:novel_agent, :provider, default: :splash)

    Application.put_env(:novel_agent, NovelAgent.Provider.Splash,
      endpoint: "http://localhost:9999/v1",
      model: "count-model",
      get_fn: fn "http://localhost:9999/v1/models", _ ->
        {:ok, 200, %{"data" => [%{"id" => "count-model", "context_length" => 32_000}]}}
      end,
      http_fn: fn "http://localhost:9999/v1/chat/completions/count_tokens", body, _ ->
        count.(body)
      end,
      eventsource_fn: fn _, _, _, _ -> flunk("manual compaction must not generate") end
    )
  end

  defp compact_and_wait({work_id, sid}) do
    assert {:ok, %{operation_id: id, pid: pid}} = AuthoringAgent.start_compaction(work_id, sid)
    await_compaction(id, pid)
  end

  defp await_compaction(id, pid) do
    monitor = Process.monitor(pid)

    assert_receive {:agent_run_state,
                    %{"run_id" => ^id, "runtime_live" => false, "operation_result" => result}},
                   5000

    assert_receive {:DOWN, ^monitor, :process, ^pid, _}, 2000
    result
  end

  defp await_idle(scope) do
    case AuthoringAgent.runtime_owner(scope) do
      nil ->
        :ok

      {pid, _} ->
        ref = Process.monitor(pid)
        assert_receive {:DOWN, ^ref, :process, ^pid, _}, 2000
    end
  end

  test "全书规划待作者采纳后才进入概况，旧备选不能覆盖新版", %{work: work} do
    alias NovelPersistence.AdoptionRepository
    plan = %{"planned_volumes" => 3, "serial_form" => "分卷连载", "target_length" => 180_000}

    Stub.set_handler(fn request ->
      if "plan" in NovelCommon.RequestIR.call_ids(request.messages) do
        {:ok, %{content: "两份规划请分别审阅。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               name: "propose_work_profile",
               id: "plan",
               arguments: Map.put(plan, "request_confirmation", false)
             },
             %{
               name: "propose_work_profile",
               id: "other",
               arguments: %{"planned_volumes" => 2, "request_confirmation" => false}
             }
           ]
         }}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "给我三卷和两卷两种备选。"})
    await_idle({work.id, turn.session_id})
    assert %{planned_volumes: nil} = WorkArchiveService.profile(work.id)

    pending =
      Enum.filter(
        AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert length(pending) == 2
    accepted = Enum.find(pending, &(&1["payload"] == plan))
    other = Enum.find(pending, &(&1["payload"]["planned_volumes"] == 2))
    ref = "artifact:" <> other["artifact_id"]
    assert {:ok, before} = original_delivery_page(work.id, ref)
    [%{"data" => initial}] = before.facts

    refute Map.has_key?(initial, "available_actions")

    accept = fn entry ->
      Enum.find(entry["eligible_effects"], &(&1["action_type"] == "accept"))
    end

    decide =
      NovelPersistence.DataCase.delivery_decision_fixture(
        work.id,
        turn.session_id,
        accept.(accepted)
      )

    assert {:ok, %{"action_status" => "adopted"}} = decide.()
    assert {:ok, %{"action_status" => "adopted", "duplicate" => true}} = decide.()

    assert {:error,
            {:adoption_action_unavailable,
             %{"discussion_reason" => "work_profile_review_required"}}} =
             NovelPersistence.DataCase.delivery_decision_fixture(
               work.id,
               turn.session_id,
               accept.(other)
             ).()

    assert %{
             title: "青冥纪",
             genre: "仙侠",
             planned_volumes: 3,
             serial_form: "分卷连载",
             target_length: 180_000
           } = WorkArchiveService.profile(work.id)

    assert {:ok, %{facts: [%{"data" => data}]}} = WorkArchiveService.read(work.id, "profile")
    assert Map.take(data, Map.keys(plan)) == plan

    [old] =
      Enum.filter(
        AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    assert old["discussion_reason"] == "work_profile_review_required"

    assert {:ok, current} = original_delivery_page(work.id, ref)

    assert [%{"data" => %{"payload" => %{"planned_volumes" => 2}} = data}] = current.facts

    refute Map.has_key?(data, "available_actions")
    assert data["discussion_reason"] == "work_profile_review_required"
    refute current.source_version == before.source_version

    assert {:ok, %{facts: [%{"data" => data}]}} =
             original_delivery_page(work.id, ref)

    refute Map.has_key?(data, "available_actions")
  end

  test "actual owner revokes a previously read profile after author adoption and accepts a fresh read",
       %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "work_profile",
               payload: %{"premise" => "青松渡旧地图记载三条驿道。"}
             })

    Stub.set_handler(fn request ->
      if "qualification-old" in RequestIR.call_ids(request.messages) do
        assert [%{status: "ok"} = old] =
                 Observation.usable_observations(request)

        assert is_binary(Observation.source_version(old))
        assert [%{"data" => %{"premise" => "青松渡旧地图记载三条驿道。"}}] = old.content["facts"]
        {:ok, %{content: "已查阅旧概况。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "qualification-old", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      end
    end)

    assert {:ok, first} = run_turn(%{work_id: work.id, text: "查阅当前概况。"})
    assert first.turn_result["status"] == "completed"
    await_idle({work.id, first.session_id})

    before = SessionHistory.load_messages(work.id, first.session_id)

    [old_record] =
      for %{role: "tool", blocks: blocks} <- before,
          %{call_id: "qualification-old"} = block <- blocks,
          do: block

    old_version = Observation.source_version(old_record)
    assert old_record.status == "ok"
    assert is_binary(old_version)

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "work_profile",
               payload: %{"premise" => "青松渡现行地图记载两条驿道。"}
             })

    Stub.set_handler(fn request ->
      observations = Observation.visible_observations(request)
      old = Enum.find(observations, &(&1.call_id == "qualification-old"))
      assert old.status == "stale"
      assert old.content["material_kind"] == "historical_reference"
      refute Jason.encode!(old.content) =~ "三条驿道"
      assert Observation.source_version(old) == old_version

      if "qualification-new" in RequestIR.call_ids(request.messages) do
        assert [%{call_id: "qualification-new", status: "ok"} = fresh] =
                 Observation.usable_observations(request)

        assert [%{"data" => %{"premise" => "青松渡现行地图记载两条驿道。"}}] = fresh.content["facts"]
        refute Observation.source_version(fresh) == old_version
        {:ok, %{content: "已核对现行概况。", tool_calls: []}}
      else
        assert Observation.usable_observations(request) == []

        {:ok,
         %{
           content: "",
           tool_calls: [
             %{id: "qualification-new", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      end
    end)

    assert {:ok, second} =
             run_turn(%{work_id: work.id, session_id: first.session_id, text: "核对现行概况。"})

    assert second.turn_result["status"] == "completed"
    await_idle({work.id, first.session_id})
    after_turn = SessionHistory.load_messages(work.id, first.session_id)

    assert Enum.take(after_turn, length(before)) == before

    assert [qualifier] =
             Enum.filter(after_turn, fn message ->
               message.role == "scope_update" and
                 get_in(message, [:versions, "change_reason"]) ==
                   "observation_qualification_changed"
             end)

    assert qualifier.canonical_ref.run_id == second.run_id

    assert hd(qualifier.blocks).content["coverage"] ==
             %{"observation:qualification-old" => %{"status" => "stale"}}
  end

  test "采纳正文和打开档案不会自行调用模型，续写读到该章才允许补查，未供给的段落不能入档", %{work: work} do
    alias NovelPersistence.WorkReviewQueue, as: Queue
    alias NovelApplication.WorkReview

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(
               work.id,
               initial_prose_fixture(work.id, "岸", "沈砚走了。\n他把旧信收进口袋。")
             )

    assert {:ok, []} = WorkArchiveService.character_passages(work.id)
    Queue.resume()
    refute Queue.claim()
    read = %{name: "read_chapter", id: "source", arguments: %{"chapter_id" => id}}

    Stub.set_handler(fn ir ->
      system = NovelCommon.RequestIR.SystemEnvelope.system_text(ir.system)
      assert String.starts_with?(system, NovelCommon.SystemIdentity.content())
      assert length(:binary.matches(system, "你在长篇小说创作工作台墨舟（Mozhou）中")) == 1
      assert system =~ "负责执笔，也负责统筹全书的创作"
      refute system =~ "只处理指定对象和当前这一页"

      calls = if "source" in NovelCommon.RequestIR.call_ids(ir.messages), do: [], else: [read]
      {:ok, %{content: if(calls == [], do: "接下来写雨天。", else: ""), tool_calls: calls}}
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "接着岸边的剧情往下想。"})
    await_idle({work.id, turn.session_id})
    assert %{jobs: [%{target: "chapter:" <> ^id}]} = batch = Queue.claim()

    Stub.set_handler(fn ir ->
      system = NovelCommon.RequestIR.SystemEnvelope.system_text(ir.system)
      assert String.starts_with?(system, NovelCommon.SystemIdentity.content())
      assert length(:binary.matches(system, "你在长篇小说创作工作台墨舟（Mozhou）中")) == 1
      assert system =~ "只处理指定对象和当前这一页"
      assert system =~ "归属不清就不作确定归属"
      refute system =~ "负责执笔，也负责统筹全书的创作"

      assert %{"segments" => segments} = NovelApplication.ReviewAnalysis.supplied_material(ir)
      assert for(%{"kind" => "text", "ref" => ref} <- segments, do: ref) == ["t1", "t2"]
      assert Enum.map(ir.tools, & &1.name) == ["submit_review"]
      assert NovelCommon.RequestIR.call_ids(ir.messages) == []

      call =
        %{
          name: "submit_review",
          id: "save",
          arguments: %{
            "passages" => [
              %{"name" => "沈砚", "event" => "他告别了众人。", "segment_ref" => "t3"}
            ]
          }
        }

      {:ok, %{content: "", tool_calls: [call]}}
    end)

    assert {:ok, :retry} =
             WorkReview.run(
               batch,
               &NovelAgent.Provider.Execution.execute(&1, purpose: :tool, execution_admission: &2)
             )

    assert {:ok, []} = WorkArchiveService.character_passages(work.id)
    refute Queue.claim()
    assert %{jobs: [%{attempts: 1}]} = retry = Queue.claim(Queue.next_time())

    Stub.set_handler(fn ir ->
      assert %{"segments" => segments} = NovelApplication.ReviewAnalysis.supplied_material(ir)
      assert for(%{"kind" => "text", "ref" => ref} <- segments, do: ref) == ["t1", "t2"]
      assert Enum.map(ir.tools, & &1.name) == ["submit_review"]
      assert NovelCommon.RequestIR.call_ids(ir.messages) == []

      call =
        %{
          name: "submit_review",
          id: "save-mixed",
          arguments: %{
            "passages" => [
              %{"name" => "沈砚", "event" => "沈砚走了。", "segment_ref" => "t1"},
              %{
                "name" => "沈砚",
                "event" => "他把旧信收进口袋。",
                "segment_ref" => "t2",
                "name_ref" => "t1"
              },
              %{
                "name" => "沈砚",
                "event" => "未读姓名依据。",
                "segment_ref" => "t2",
                "name_ref" => "t3"
              },
              %{"name" => "沈砚", "event" => "他告别了众人。", "segment_ref" => "t3"},
              %{"name" => "阿禾", "event" => "她离开了。", "segment_ref" => "t1"}
            ]
          }
        }

      {:ok, %{content: "", tool_calls: [call]}}
    end)

    assert {:ok, :updated} =
             WorkReview.run(
               retry,
               &NovelAgent.Provider.Execution.execute(&1, purpose: :tool, execution_admission: &2)
             )

    assert {:ok, notes} = WorkArchiveService.character_passages(work.id)
    assert length(notes) == 2
    assert Enum.any?(notes, &(&1["name"] == "沈砚" and &1["quote"] == "沈砚走了。"))

    assert Enum.any?(
             notes,
             &(&1["name"] == "沈砚" and &1["quote"] == "他把旧信收进口袋。" and &1["anchor_quote"] == "沈砚走了。")
           )

    assert WorkArchiveService.characters(work.id) == []

    refute Queue.next_time()
    refute Queue.claim()
  end

  test "后台长章由应用连续供给两页原文，每页一次整理，合并时保留原文证据", %{work: work} do
    alias NovelPersistence.WorkReviewQueue, as: Queue
    alias NovelApplication.{WorkReview, ReviewAnalysis}
    alias NovelCommon.RequestIR
    first = "沈砚收信。"
    last = "柳娘关门。"
    body = first <> "\n阿禾抬头。\n" <> String.duplicate("长街寂静。", 1300) <> "\n" <> last

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "长街", body))

    read = %{
      name: "read_chapter",
      id: "long-source",
      arguments: %{"chapter_id" => id}
    }

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "long-source" not in ids ->
            [read]

          "long-next" not in ids ->
            first_page =
              Enum.find(
                RequestIR.Observation.usable_observations(ir),
                &(&1.call_id == "long-source")
              )

            cursor = first_page.content["next_cursor"]
            assert is_binary(cursor)
            spec = Enum.find(ir.tools, &(&1.name == "read_chapter"))
            assert spec.input_schema["properties"]["cursor"]["enum"] == [cursor]
            refute Map.has_key?(spec.input_schema["properties"], "offset")
            wire = RequestIR.Content.structured_content(first_page) |> Jason.decode!()
            assert wire["data"]["next_cursor"] == cursor
            refute Map.has_key?(wire["data"], "next_offset")
            refute Map.has_key?(wire["data"]["content"], "next_offset")
            [%{name: "read_chapter", id: "long-next", arguments: %{"cursor" => cursor}}]

          true ->
            page =
              Enum.find(
                RequestIR.Observation.usable_observations(ir),
                &(&1.call_id == "long-next")
              )

            assert page.coverage["offset"] == 6000

            assert Enum.map_join(page.content["segments"], & &1["text"]) ==
                     String.slice(body, 6000..-1//1)

            assert is_nil(page.content["next_cursor"])
            []
        end

      {:ok, %{content: if(calls == [], do: "已读。", else: ""), tool_calls: calls}}
    end)

    {:ok, run} = run_turn(%{work_id: work.id, text: "看看第一章。"})
    await_idle({work.id, run.session_id})
    assert run.turn_result["status"] == "completed"

    # 从真实会话原记录读取上一页正文章稿的完整回执，复用同一续读契约。
    record =
      Enum.find(AuthoringSessionLog.fetch_session_messages(work.id, run.session_id), fn row ->
        Enum.any?(
          row["blocks"],
          &(&1["type"] == "observation" and &1["call_id"] == "long-source")
        )
      end)

    locator = RequestIR.MessageCoverage.identity(record) |> RequestIR.json_value()

    history_context = %{
      work_id: work.id,
      session_id: run.session_id,
      actual_request: %RequestIR{
        run: %{work_id: work.id, session_id: run.session_id},
        supply: %{},
        tools: NovelApplication.AgentTools.specs()
      }
    }

    history_page =
      NovelApplication.AgentTools.execute(
        "session_message_read",
        locator,
        "history-first",
        history_context
      ).observation

    assert history_page.status == "partial"
    history_cursor = history_page.content["next_cursor"]
    assert is_binary(history_cursor)

    history_request = %{
      history_context.actual_request
      | messages: [
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block(history_page.call_id, history_page)
          ])
        ]
    }

    next_history =
      NovelApplication.AgentTools.execute(
        "session_message_read",
        %{"cursor" => history_cursor},
        "history-next",
        %{history_context | actual_request: history_request}
      ).observation

    assert next_history.status in ["ok", "partial"]
    assert next_history.coverage["offset"] == history_page.next_offset

    assert %{jobs: [%{target: "chapter:" <> ^id}]} = batch = Queue.claim()
    parent = self()

    review_handler = fn ir ->
      assert %{"chapter_id" => ^id, "segments" => segments, "ref" => material_ref} =
               ReviewAnalysis.supplied_material(ir)

      assert Enum.map(ir.tools, & &1.name) == ["submit_review"]
      assert RequestIR.call_ids(ir.messages) == []
      send(parent, {:review_page, material_ref, Enum.map_join(segments, & &1["text"])})

      notes =
        for {name, quote} <- [{"沈砚", first}, {"柳娘", last}],
            %{"kind" => "text", "text" => ^quote, "ref" => ref} <- segments do
          %{"name" => name, "event" => quote, "segment_ref" => ref}
        end

      {:ok,
       %{
         content: "",
         tool_calls: [
           %{name: "submit_review", id: "page-submit", arguments: %{"passages" => notes}}
         ]
       }}
    end

    Stub.set_handler(review_handler)

    execute = &NovelAgent.Provider.Execution.execute(&1, purpose: :tool, execution_admission: &2)
    assert {:ok, :continue} = WorkReview.run(batch, execute)
    assert_receive {:review_page, first_ref, page1}
    assert page1 == String.slice(body, 0, 6000)

    assert %{basis: %{"next_offset" => 6000}, result: %{"passages" => [%{"quote" => ^first}]}} =
             NovelPersistence.ReviewFindings.for_target(work.id, "chapter:" <> id)

    # A real foreground selection between background pages must not erase
    # the already committed continuation of the same chapter.
    {:ok, fresh} = NovelApplication.WorkSessionService.create(work.id)

    other_context = %{
      history_context
      | session_id: fresh.id,
        actual_request: %{history_request | run: %{work_id: work.id, session_id: fresh.id}}
    }

    foreign_history =
      NovelApplication.AgentTools.execute(
        "session_message_read",
        locator,
        "foreign-history",
        other_context
      ).observation

    assert foreign_history.content["error_code"] == "history_message_not_found"

    foreign_cursor =
      NovelApplication.AgentTools.execute(
        "session_message_read",
        %{"cursor" => history_cursor},
        "foreign-cursor",
        other_context
      ).observation

    assert foreign_cursor.content["error_code"] == "invalid_read_cursor"

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "cp3-front-select" in ids ->
            []

          "cp3-front-read" in ids ->
            [
              %{
                name: "record_character_passage",
                id: "cp3-front-select",
                arguments: %{
                  "observation_ref" => "observation:cp3-front-read",
                  "name" => "阿禾",
                  "event" => "阿禾抬头。",
                  "segment_ref" => "t2"
                }
              }
            ]

          true ->
            [%{read | id: "cp3-front-read"}]
        end

      {:ok, %{content: if(calls == [], do: "已整理阿禾的动作。", else: ""), tool_calls: calls}}
    end)

    {:ok, front} = run_turn(%{work_id: work.id, session_id: fresh.id, text: "帮我整理阿禾刚才的动作。"})
    await_idle({work.id, front.session_id})
    assert {:ok, rows} = WorkArchiveService.character_passages(work.id)
    assert Enum.any?(rows, &(&1["quote"] == "阿禾抬头。"))
    Stub.set_handler(review_handler)

    assert %{jobs: [%{target: "chapter:" <> ^id, attempts: 0}]} = next = Queue.claim()
    assert {:ok, :updated} = WorkReview.run(next, execute)
    assert_receive {:review_page, second_ref, page2}
    refute first_ref == second_ref
    assert page1 <> page2 == body

    assert %{basis: %{"next_offset" => nil}, result: %{"passages" => passages}} =
             NovelPersistence.ReviewFindings.for_target(work.id, "chapter:" <> id)

    assert Enum.map(passages, & &1["quote"]) == [first, last]
    assert Enum.map(passages, & &1["source_observation"]) == [first_ref, second_ref]
    refute Queue.claim()
    refute_receive {:review_page, _, _}
  end

  test "旧章读回在正文换版后才提交，不能激活新版补查", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelApplication.{ReadingProjectionService, SessionHistory, WorkReview}
    alias NovelPersistence.{WorkReviewQueue, ReviewFindings}
    alias NovelFoundation.ID

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "渡口", "阿禾开门。"))

    {:ok, old_session} = NovelApplication.WorkSessionService.create(work.id)
    args = %{"chapter_id" => id}

    assert {:ok, old, _} =
             ReadingProjectionService.authoring_chapter_observation(work.id, args, "old-read")

    assert {:ok, base} = ReadingProjectionService.chapter_content(id, work.id)

    # A real read result is produced now; its canonical append is delayed until
    # after the author has accepted a different, source-bound text.
    old_scope = %{
      work_id: work.id,
      session_id: old_session.id,
      run_id: ID.unique("run"),
      parent_turn_ref: ID.unique("turn")
    }

    old_call =
      RequestIR.message(:assistant, :model, [
        RequestIR.tool_call_block("read_chapter", args, "old-read")
      ])

    assert {:ok, 1} = SessionHistory.persist_messages(old_scope, [old_call], %{status: "running"})

    assert {:ok, replacement} =
             NovelDomain.ProseCandidate.build(
               %{
                 "mode" => "replace_segments",
                 "chapter_id" => id,
                 "base_hash" => base.base_hash,
                 "observation_refs" => ["observation:old-read"],
                 "items" => [
                   %{
                     "item_id" => "item-1",
                     "operation" => "replace_text",
                     "target_segment_refs" => ["t1"],
                     "before" => "阿禾开门。",
                     "body" => "柳娘关门。"
                   }
                 ]
               },
               []
             )

    assert {:ok, %{"chapter_id" => ^id}} =
             adopt_fixture(work.id, %{
               artifact_type: "prose_fragment",
               payload: replacement
             })

    response =
      RequestIR.message(:tool, :tool_result, [RequestIR.Observation.block("old-read", old)])

    assert {:ok, 1} =
             SessionHistory.persist_messages(old_scope, [response], %{status: "completed"})

    refute WorkReviewQueue.claim()
    assert nil == ReviewFindings.for_target(work.id, "chapter:" <> id)

    {:ok, fresh} = NovelApplication.WorkSessionService.create(work.id)

    Stub.set_handler(fn ir ->
      calls =
        if "cp3-new" in RequestIR.call_ids(ir.messages),
          do: [],
          else: [%{name: "read_chapter", id: "cp3-new", arguments: args}]

      {:ok, %{content: if(calls == [], do: "我看到了新的一版。", else: ""), tool_calls: calls}}
    end)

    {:ok, run} = run_turn(%{work_id: work.id, session_id: fresh.id, text: "看看现在的第一章。"})
    await_idle({work.id, run.session_id})
    assert %{jobs: [_, _]} = batch = WorkReviewQueue.claim()

    Stub.set_handler(fn ir ->
      assert %{"segments" => segments} = NovelApplication.ReviewAnalysis.supplied_material(ir)
      assert Enum.map_join(segments, & &1["text"]) == "柳娘关门。"

      {:ok,
       %{
         content: "",
         tool_calls: [
           %{
             name: "submit_review",
             id: "cp3-new-note",
             arguments: %{
               "passages" => [%{"name" => "柳娘", "event" => "柳娘关门。", "segment_ref" => "t1"}]
             }
           }
         ]
       }}
    end)

    assert {:ok, :updated} =
             WorkReview.run(
               batch,
               &NovelAgent.Provider.Execution.execute(&1, purpose: :tool, execution_admission: &2)
             )

    assert {:ok, [%{"name" => "柳娘", "quote" => "柳娘关门。"}]} =
             WorkArchiveService.character_passages(work.id)

    refute WorkReviewQueue.claim()
  end

  test "长章定点经历分页完整后才允许纠正实际引用", %{work: work} do
    alias NovelApplication.{ReviewAnalysis, WorkReview}
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation
    alias NovelPersistence.WorkReviewQueue, as: Queue

    body =
      Enum.map_join(1..40, "\n", fn i ->
        "阿禾看见第#{i}盏灯。" <> String.duplicate("她停下听风。", 14)
      end)

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "长街", body))

    read = %{name: "read_chapter", id: "long-read", arguments: %{"chapter_id" => id}}

    Stub.set_handler(fn ir ->
      calls = if "long-read" in RequestIR.call_ids(ir.messages), do: [], else: [read]
      {:ok, %{content: if(calls == [], do: "已读。", else: ""), tool_calls: calls}}
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "读一读这章。"})
    await_idle({work.id, turn.session_id})
    assert %{jobs: [%{target: "chapter:" <> ^id}]} = batch = Queue.claim()

    Stub.set_handler(fn ir ->
      %{"segments" => segments} = ReviewAnalysis.supplied_material(ir)

      notes =
        for %{"kind" => "text", "text" => quote, "ref" => ref} <- segments do
          %{"name" => "阿禾", "event" => quote, "segment_ref" => ref}
        end

      {:ok,
       %{
         content: "",
         tool_calls: [
           %{name: "submit_review", id: "long-review", arguments: %{"passages" => notes}}
         ]
       }}
    end)

    assert {:ok, :updated} =
             WorkReview.run(
               batch,
               &NovelAgent.Provider.Execution.execute(&1, purpose: :tool, execution_admission: &2)
             )

    selector = "chapter:" <> id

    assert {:ok, {_, entries}} =
             NovelApplication.CharacterRead.experience_snapshot(work.id, %{
               "chapter_ref" => selector
             })

    assert {:ok, first} = NovelApplication.MaterialPage.page(entries, 0)
    assert first.next_offset > 0

    target =
      Enum.find_value(first.entries, fn
        %{"path" => ["passages", _, "ref"], "value" => ref} -> ref
        _ -> nil
      end)

    assert is_binary(target)
    statement = "第一处不是阿禾，正文先别动。"
    args = %{"chapter_ref" => selector}
    archive = %{name: "read_character_experiences", id: "long-archive", arguments: args}
    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)
      actual = Observation.usable_observations(ir)

      correction = fn call_id ->
        %{
          name: "apply_author_attribution",
          id: call_id,
          arguments: %{
            "operation" => "retract",
            "target_ref" => target,
            "statement" => %{"quote" => statement}
          }
        }
      end

      calls =
        cond do
          "long-final-correction" in ids ->
            send(
              parent,
              {:long_corrected, Enum.any?(actual, &(&1.content["operation"] == "retract"))}
            )

            []

          "long-early-correction" not in ids and "long-archive" in ids ->
            [correction.("long-early-correction")]

          "long-early-correction" in ids ->
            send(
              parent,
              {:long_early, Enum.any?(actual, &(&1.content["operation"] == "retract"))}
            )

            pages =
              Enum.filter(
                actual,
                &(&1.content["tool"] == "read_character_experiences" and
                    &1.content["selector"]["chapter_ref"] == selector)
              )

            latest = Enum.max_by(pages, & &1.coverage["offset"])

            if latest.next_offset do
              [
                %{
                  archive
                  | id: "long-page-#{latest.next_offset}",
                    arguments: %{"cursor" => latest.content["next_cursor"]}
                }
              ]
            else
              [correction.("long-final-correction")]
            end

          true ->
            [archive]
        end

      {:ok, %{content: if(calls == [], do: "已纠正。", else: ""), tool_calls: calls}}
    end)

    {:ok, fresh} = NovelApplication.WorkSessionService.create(work.id)
    {:ok, changed} = run_turn(%{work_id: work.id, session_id: fresh.id, text: statement})
    await_idle({work.id, changed.session_id})
    assert_receive {:long_early, false}
    assert_receive {:long_corrected, true}

    assert {:ok, records} =
             NovelPersistence.ReadingProjectionRepo.character_passage_records(work.id, id)

    assert Enum.count(records, &(&1.state == :rejected)) == 1
    assert Enum.any?(records, &(&1.state == :rejected and &1.passage["ref"] == target))
    assert {:ok, %{content: ^body}} = ReadingProjectionService.chapter_content(id, work.id)
  end

  test "只按实际读到的正文整理人物，未建小传也能跨会话查回原句", %{work: work} do
    original = "夜潮渐退。\n沈砚把旧信收进口袋。"

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "潮线", original))

    parent = self()

    Stub.set_handler(fn request ->
      ids = NovelCommon.RequestIR.call_ids(request.messages)

      cond do
        "people-save" in ids ->
          send(
            parent,
            {:returned, NovelCommon.RequestIR.Observation.usable_observations(request)}
          )

          {:ok, %{content: "已整理。", tool_calls: []}}

        "people-read" in ids ->
          args = %{
            "name" => "沈砚",
            "observation_ref" => "observation:people-read",
            "segment_ref" => "t2",
            "event" => "沈砚收起了旧信。"
          }

          calls =
            for {key, values} <- [
                  {"people-save", args},
                  {"wrong-name", %{args | "name" => "老陈"}},
                  {"unread", %{args | "observation_ref" => "observation:missing"}},
                  {"wrong-segment", %{args | "segment_ref" => "t1"}}
                ] do
              %{name: "record_character_passage", id: key, arguments: values}
            end

          {:ok, %{content: "", tool_calls: calls}}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{name: "read_chapter", id: "people-read", arguments: %{"chapter_id" => id}}
             ]
           }}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "整理正文里沈砚的经历，先不写小传。"})
    await_idle({work.id, turn.session_id})
    assert_receive {:returned, observations}
    assert Enum.any?(observations, &(&1.content["tool"] == "record_character_passage"))
    refute NovelPersistence.WorkReviewQueue.claim()

    assert {:ok, [row]} = WorkArchiveService.character_passages(work.id)

    assert row["name"] == "沈砚" and row["quote"] == "沈砚把旧信收进口袋。"
    assert row["event"] == "沈砚收起了旧信。" and row["chapter_id"] == id
    assert WorkArchiveService.characters(work.id) == []

    assert Enum.filter(
             NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
             & &1["pending"]
           ) == []

    {:ok, new_session} = NovelApplication.WorkSessionService.create(work.id)
    refute new_session.id == turn.session_id

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "clue-not-person" in ids ->
          send(
            parent,
            {:name_clue_results, NovelCommon.RequestIR.Observation.visible_observations(ir)}
          )

          {:ok, %{content: "只有原文称呼，不能确定身份。", tool_calls: []}}

        "find-name-clue" in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 name: "read_character_profile",
                 id: "clue-not-person",
                 arguments: %{"character_ref" => "chapter:" <> id}
               },
               %{
                 name: "read_character_experiences",
                 id: "passages-scoped",
                 arguments: %{"chapter_ref" => "chapter:" <> id}
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{name: "find_characters", id: "find-name-clue", arguments: %{"query" => "沈砚"}}
             ]
           }}
      end
    end)

    assert {:ok, search} =
             run_turn(%{work_id: work.id, session_id: new_session.id, text: "看看有没有沈砚这个人物。"})

    await_idle({work.id, search.session_id})
    assert_receive {:name_clue_results, reads}
    clue = Enum.find(reads, &(&1.call_id == "find-name-clue"))
    assert clue.content["facts"] == []
    assert clue.source_refs == []
    assert [%{"name" => "沈砚", "chapter_ref" => ref}] = clue.content["clues"]
    assert ref == "chapter:" <> id
    assert Enum.find(reads, &(&1.call_id == "clue-not-person")).status == "unavailable"
    assert WorkArchiveService.characters(work.id) == []

    alias NovelApplication.CharacterRead

    assert {:ok, {_, [%{"ref" => source, "data" => chapter_notes}]}} =
             CharacterRead.experience_snapshot(work.id, %{})

    assert source == "chapter:" <> id

    assert {:ok, {_, [%{"ref" => ^source, "data" => ^chapter_notes}] = scoped}} =
             CharacterRead.experience_snapshot(work.id, %{"chapter_ref" => source})

    assert {:ok, scoped_version} =
             CharacterRead.version(work.id, "read_character_experiences", %{
               "chapter_ref" => source
             })

    assert NovelApplication.MaterialPage.version(scoped) == scoped_version

    observation = Enum.find(reads, &(&1.call_id == "passages-scoped"))
    assert observation.content["selector"]["chapter_ref"] == source
    assert [%{"ref" => ^source, "data" => ^chapter_notes}] = observation.content["facts"]

    assert {:ok, actual_read_version} =
             NovelApplication.MaterialSource.version(
               work.id,
               NovelApplication.MaterialSource.key(observation)
             )

    assert actual_read_version == NovelCommon.RequestIR.Observation.source_version(observation)
    assert actual_read_version == scoped_version

    assert chapter_notes == %{
             "title" => "潮线",
             "position_label" => "第1章",
             "passages" => [
               Map.take(row, ~w(ref name quote event quote_ordinal event_source summary_editable))
               |> Map.merge(%{
                 "authority" => "agent",
                 "author_operations" => ["retract", "replace"]
               })
             ]
           }

    refute Map.has_key?(chapter_notes, "source_hash")

    {:ok, other} = WorkService.create(%{title: "另一本"})
    assert {:ok, {[], []}} = CharacterRead.experience_snapshot(other.id, %{})

    assert {:error, :not_found} =
             CharacterRead.experience_snapshot(other.id, %{"chapter_ref" => source})

    assert {:error, :invalid_archive_target} =
             CharacterRead.experience_snapshot(work.id, %{"chapter_ref" => "character:unknown"})

    assert {:ok, %{"chapter_id" => other_chapter}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "另一章", original))

    other_ref = "chapter:" <> other_chapter

    assert {:ok, {[], []}} =
             CharacterRead.experience_snapshot(work.id, %{"chapter_ref" => other_ref})

    # A real second chapter has its own review data and does not invalidate the first.
    {:ok, other_session} = NovelApplication.WorkSessionService.create(work.id)

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "other-save" in ids ->
          {:ok, %{content: "已整理第二章。", tool_calls: []}}

        "other-read" in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 name: "record_character_passage",
                 id: "other-save",
                 arguments: %{
                   "name" => "沈砚",
                   "event" => "收信。",
                   "segment_ref" => "t2",
                   "observation_ref" => "observation:other-read"
                 }
               }
             ]
           }}

        true ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 name: "read_chapter",
                 id: "other-read",
                 arguments: %{"chapter_id" => other_chapter}
               }
             ]
           }}
      end
    end)

    {:ok, other_turn} =
      run_turn(%{work_id: work.id, session_id: other_session.id, text: "整理另一章的经历。"})

    await_idle({work.id, other_turn.session_id})

    assert {:ok, {_, [%{"ref" => ^other_ref}]}} =
             CharacterRead.experience_snapshot(work.id, %{"chapter_ref" => other_ref})

    assert {:ok, {_, [_, _]}} = CharacterRead.experience_snapshot(work.id, %{})

    assert {:ok, ^scoped_version} =
             CharacterRead.version(work.id, "read_character_experiences", %{
               "chapter_ref" => source
             })

    {:ok, chapter} = ReadingProjectionService.chapter_content(id, work.id)
    [scene] = chapter.scenes

    Repo.get!(NovelPersistence.Schemas.Draft, scene.draft_id)
    |> NovelPersistence.Schemas.Draft.supersede_changeset()
    |> Repo.update!()

    replacement =
      %NovelPersistence.Schemas.Draft{}
      |> NovelPersistence.Schemas.Draft.changeset(%{
        work_id: work.id,
        scene_id: scene.id,
        revision: 3,
        status: "EDITED_ACCEPTED",
        document: NovelDomain.ProseDocument.from_text("夜潮渐退。\n天色暗了。\n沈砚把旧信收进口袋。")
      })
      |> Repo.insert!()

    assert {:ok, [retained]} =
             NovelPersistence.ReadingProjectionRepo.character_passage_records(work.id, id)

    assert retained.passage["quote"] == row["quote"] and
             retained.passage["source_hash"] != row["source_hash"]

    replacement |> NovelPersistence.Schemas.Draft.supersede_changeset() |> Repo.update!()

    %NovelPersistence.Schemas.Draft{}
    |> NovelPersistence.Schemas.Draft.changeset(%{
      work_id: work.id,
      scene_id: scene.id,
      revision: 5,
      status: "EDITED_ACCEPTED",
      document: NovelDomain.ProseDocument.from_text("夜潮渐退。\n沈砚没接那封信。")
    })
    |> Repo.insert!()

    assert {:ok, {[], []}} =
             CharacterRead.experience_snapshot(work.id, %{"chapter_ref" => source})

    assert {:ok, changed_version} =
             CharacterRead.version(work.id, "read_character_experiences", %{
               "chapter_ref" => source
             })

    refute changed_version == scoped_version

    assert {:ok, {_, [%{"ref" => ^other_ref}]}} = CharacterRead.experience_snapshot(work.id, %{})
  end

  test "更正已供给的一处 AI 概括，保留原文、另一经历及跨会话取用", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation
    alias NovelApplication.MaterialSource

    original = "弟弟回屋取出积蓄。\n弟弟后来把两文钱交给邻居。"

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "典当", original))

    parent = self()

    read = fn call_id ->
      %{name: "read_chapter", id: call_id, arguments: %{"chapter_id" => id}}
    end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "g3-independent" in ids ->
          old = Enum.find(Observation.usable_observations(ir), &(&1.call_id == "g3-wrong"))
          send(parent, {:g3_old, old})
          {:ok, %{content: "已整理。", tool_calls: []}}

        "g3-initial-read" in ids ->
          calls =
            for {call_id, segment, event} <- [
                  {"g3-wrong", "t1", "弟弟已交钱给姐姐。"},
                  {"g3-independent", "t2", "弟弟后来把两文钱交给邻居。"}
                ] do
              %{
                name: "record_character_passage",
                id: call_id,
                arguments: %{
                  "observation_ref" => "observation:g3-initial-read",
                  "segment_ref" => segment,
                  "name" => "弟弟",
                  "event" => event
                }
              }
            end

          {:ok, %{content: "", tool_calls: calls}}

        true ->
          {:ok, %{content: "", tool_calls: [read.("g3-initial-read")]}}
      end
    end)

    assert {:ok, initial} = run_turn(%{work_id: work.id, text: "看看弟弟之前做过什么。"})
    await_idle({work.id, initial.session_id})
    assert_receive {:g3_old, old}
    assert {:ok, rows} = WorkArchiveService.character_passages(work.id)
    wrong = Enum.find(rows, &(&1["quote"] == "弟弟回屋取出积蓄。"))
    independent = Enum.find(rows, &(&1["quote"] == "弟弟后来把两文钱交给邻居。"))
    assert wrong["event"] == "弟弟已交钱给姐姐。"
    assert wrong["summary_editable"]

    selector = %{"chapter_ref" => "chapter:" <> id, "query" => "弟弟"}
    call = fn name, call_id, args -> %{name: name, id: call_id, arguments: args} end

    correct = fn call_id ->
      call.("correct_character_passage_summary", call_id, %{
        "target_ref" => wrong["ref"],
        "chapter_observation_ref" => "observation:g3-current-read",
        "event" => "弟弟回屋取出积蓄。"
      })
    end

    {:ok, fresh} = NovelApplication.WorkSessionService.create(work.id)

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "g3-read-corrected" in ids ->
            observations = Observation.usable_observations(ir)

            send(
              parent,
              {:g3_corrected, Enum.find(observations, &(&1.call_id == "g3-read-corrected"))}
            )

            []

          "g3-correct" in ids ->
            [call.("read_character_experiences", "g3-read-corrected", selector)]

          "g3-current-read" in ids ->
            [correct.("g3-correct")]

          "g3-no-source" in ids ->
            early =
              Enum.find(Observation.visible_observations(ir), &(&1.call_id == "g3-no-source"))

            send(parent, {:g3_early, early.status})
            [read.("g3-current-read")]

          "g3-experiences" in ids ->
            [correct.("g3-no-source")]

          true ->
            [call.("read_character_experiences", "g3-experiences", selector)]
        end

      {:ok, %{content: if(calls == [], do: "已更正整理。", else: ""), tool_calls: calls}}
    end)

    assert {:ok, corrected} =
             run_turn(%{
               work_id: work.id,
               session_id: fresh.id,
               text: "这里他只是取出钱，还没给姐姐。把那条经历修准确，别改正文。"
             })

    await_idle({work.id, corrected.session_id})
    assert_receive {:g3_early, "unavailable"}
    assert_receive {:g3_corrected, observation}
    assert [%{"data" => %{"passages" => passages}}] = observation.content["facts"]
    assert Enum.any?(passages, &(&1["ref"] == wrong["ref"] and &1["event"] == "弟弟回屋取出积蓄。"))

    assert Enum.any?(
             passages,
             &(&1["ref"] == independent["ref"] and &1["event"] == independent["event"])
           )

    assert {:ok, current} = WorkArchiveService.character_passages(work.id)
    assert Enum.find(current, &(&1["ref"] == independent["ref"])) == independent
    assert Enum.find(current, &(&1["ref"] == wrong["ref"]))["event"] == "弟弟回屋取出积蓄。"
    assert {:ok, %{content: ^original}} = ReadingProjectionService.chapter_content(id, work.id)
    assert {:ok, current_version} = MaterialSource.version(work.id, MaterialSource.key(old))
    refute current_version == Observation.source_version(old)
    {coverage, routes} = MaterialSource.changes([old], work.id, &MaterialSource.version/2)
    assert coverage[Observation.identity(old)]["status"] == "stale"

    assert %{
             "tool" => "read_character_experiences",
             "arguments" => %{"chapter_ref" => "chapter:" <> id}
           } in routes

    refute Enum.any?(routes, &(&1["tool"] == "read_archive"))

    assert {:ok, {[], []}} =
             NovelApplication.CharacterRead.experience_snapshot(work.id, %{
               "chapter_ref" => "chapter:" <> id,
               "query" => "已交钱"
             })
  end

  test "AI 仅凭同章原文撤下自己的误归，不新增人物或改正文", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation

    original = "阿禾和柳娘走到后院。\n柳娘锁上门。\n阿禾走到前院。\n她锁上门。"

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "门", original))

    call = fn name, ref, args -> %{name: name, id: ref, arguments: args} end
    read = fn ref -> call.("read_chapter", ref, %{"chapter_id" => id}) end

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "b48-front" in ids ->
          {:ok, %{content: "已整理。", tool_calls: []}}

        "b48-source" in ids ->
          calls =
            for {ref, segment, name_ref} <- [{"b48-wrong", "t2", "t1"}, {"b48-front", "t4", "t3"}] do
              call.("record_character_passage", ref, %{
                "observation_ref" => "observation:b48-source",
                "name" => "阿禾",
                "event" => "阿禾锁门。",
                "segment_ref" => segment,
                "name_ref" => name_ref
              })
            end

          {:ok, %{content: "", tool_calls: calls}}

        true ->
          {:ok, %{content: "", tool_calls: [read.("b48-source")]}}
      end
    end)

    {:ok, initial} = run_turn(%{work_id: work.id, text: "整理一下阿禾锁门的经历。"})
    await_idle({work.id, initial.session_id})
    assert {:ok, rows} = WorkArchiveService.character_passages(work.id)
    wrong = Enum.find(rows, &(&1["quote"] == "柳娘锁上门。"))
    independent = Enum.find(rows, &(&1["quote"] == "她锁上门。"))
    assert wrong && independent

    {:ok, fresh} = NovelApplication.WorkSessionService.create(work.id)

    correct = fn ref ->
      call.("retract_ai_attribution", ref, %{
        "target_ref" => wrong["ref"],
        "chapter_observation_ref" => "observation:b48-current",
        "correction" => "原文明确写柳娘锁门，阿禾只在此前并列出现。"
      })
    end

    parent = self()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      assert RequestIR.Tools.schema_version(ir, "retract_ai_attribution") ==
               "retract_ai_attribution/v1"

      refute RequestIR.Tools.schema_version(ir, "correct_character_passage")

      calls =
        cond do
          "b48-retract" in ids ->
            assert Enum.any?(
                     Observation.usable_observations(ir),
                     &(&1.call_id == "b48-retract" and &1.content["operation"] == "retract" and
                         is_nil(&1.content["author_source"]))
                   )

            []

          "b48-current" in ids ->
            [correct.("b48-retract")]

          "b48-no-source" in ids ->
            early =
              Enum.find(Observation.visible_observations(ir), &(&1.call_id == "b48-no-source"))

            send(parent, {:b48_early, early.status})
            [read.("b48-current")]

          "b48-read" in ids ->
            [correct.("b48-no-source")]

          true ->
            [
              call.("read_character_experiences", "b48-read", %{"chapter_ref" => "chapter:" <> id})
            ]
        end

      {:ok, %{content: if(calls == [], do: "原文是柳娘，已撤下误归。", else: ""), tool_calls: calls}}
    end)

    {:ok, corrected} =
      run_turn(%{work_id: work.id, session_id: fresh.id, text: "看看她锁门的两次经历是不是准确。"})

    await_idle({work.id, corrected.session_id})
    assert_receive {:b48_early, "unavailable"}
    assert {:ok, [^independent]} = WorkArchiveService.character_passages(work.id)
    assert {:ok, %{content: ^original}} = ReadingProjectionService.chapter_content(id, work.id)
    assert [] = WorkArchiveService.characters(work.id)

    assert {:ok, {records, _}} =
             NovelApplication.CharacterRead.experience_snapshot(work.id, %{
               "chapter_ref" => "chapter:" <> id
             })

    assert Enum.any?(
             records,
             &(&1.state == :rejected and &1.passage["ref"] == wrong["ref"] and
                 is_nil(&1.basis["author_source"]))
           )
  end

  test "作者纠正一处归属后迟到的后台整理不能复活；跨会话材料与原文一致", %{work: work} do
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.Observation
    alias NovelPersistence.WorkReviewQueue, as: Queue
    alias NovelApplication.{MaterialSource, WorkReview}
    parent = self()

    original = "阿禾来到后院。\n她锁上门。\n阿禾走到前院。\n她锁上门。"

    assert {:ok, %{"chapter_id" => id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "归", original))

    read = %{
      name: "read_chapter",
      id: "r18-source",
      arguments: %{"chapter_id" => id}
    }

    archive = %{
      name: "read_character_experiences",
      id: "r18-archive",
      arguments: %{"chapter_ref" => "chapter:" <> id}
    }

    notes = [
      %{"name" => "阿禾", "event" => "她锁门。", "segment_ref" => "t2", "name_ref" => "t1"},
      %{"name" => "阿禾", "event" => "她锁门。", "segment_ref" => "t4", "name_ref" => "t3"}
    ]

    Stub.set_handler(fn ir ->
      if "r18-source" in RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "已读。", tool_calls: []}},
        else: {:ok, %{content: "", tool_calls: [read]}}
    end)

    {:ok, initial} = run_turn(%{work_id: work.id, text: "看看第一章。"})
    await_idle({work.id, initial.session_id})
    assert %{jobs: [%{target: "chapter:" <> ^id}]} = batch = Queue.claim()

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "r18-manual-0" in ids ->
          send(parent, {:r18_manual_observations, Observation.usable_observations(ir)})
          {:ok, %{content: "已整理。", tool_calls: []}}

        "r18-source" in ids ->
          calls =
            for {note, index} <- Enum.with_index(notes) do
              %{
                name: "record_character_passage",
                id: "r18-manual-#{index}",
                arguments: Map.put(note, "observation_ref", "observation:r18-source")
              }
            end

          {:ok, %{content: "", tool_calls: calls}}

        true ->
          {:ok, %{content: "", tool_calls: [read]}}
      end
    end)

    {:ok, manual} = run_turn(%{work_id: work.id, text: "整理两次锁门的经历。"})
    await_idle({work.id, manual.session_id})
    assert manual.turn_result["status"] == "completed"
    assert_receive {:r18_manual_observations, manual_observations}
    old = Enum.find(manual_observations, &(&1.content["segment_ref"] == "t2"))
    assert old
    assert {:ok, old_version} = MaterialSource.version(work.id, MaterialSource.key(old))
    assert old_version == Observation.source_version(old)
    prior_chapter = Enum.find(manual_observations, &(&1.content["tool"] == "read_chapter"))

    assert {:ok, old_context_version} =
             MaterialSource.version(work.id, MaterialSource.key(prior_chapter))

    assert old_context_version == Observation.source_version(prior_chapter)
    assert {:ok, rows} = WorkArchiveService.character_passages(work.id)
    assert length(rows) == 2
    first = Enum.find(rows, &(&1["quote_ordinal"] == 0))
    statement = "后院锁门的不是阿禾，正文先别动。"

    background = fn ir ->
      assert %{"segments" => _} = NovelApplication.ReviewAnalysis.supplied_material(ir)
      call = %{name: "submit_review", id: "r18-late", arguments: %{"passages" => notes}}

      {:ok, %{content: "", tool_calls: [call]}}
    end

    Stub.set_handler(background)

    correction = fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "r18-correct" in ids ->
          assert Enum.any?(
                   Observation.usable_observations(ir),
                   &(&1.content["operation"] == "retract" and
                       &1.content["correction"] == statement)
                 )

          {:ok, %{content: "已撤下后院这处经历，正文未改。", tool_calls: []}}

        "r18-archive" in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 name: "apply_author_attribution",
                 id: "r18-correct",
                 arguments: %{
                   "operation" => "retract",
                   "target_ref" => first["ref"],
                   "statement" => %{"quote" => statement}
                 }
               }
             ]
           }}

        true ->
          {:ok, %{content: "", tool_calls: [archive]}}
      end
    end

    assert {:ok, :updated} =
             WorkReview.run(batch, fn ir, admission ->
               if NovelApplication.ReviewAnalysis.supplied_material(ir) do
                 Stub.set_handler(correction)
                 {:ok, corrected} = run_turn(%{work_id: work.id, text: statement})
                 await_idle({work.id, corrected.session_id})
                 assert corrected.turn_result["status"] == "completed"

                 assert {:ok, [%{"quote_ordinal" => 1}]} =
                          WorkArchiveService.character_passages(work.id)

                 Stub.set_handler(background)
               end

               NovelAgent.Provider.Execution.execute(ir,
                 purpose: :tool,
                 execution_admission: admission
               )
             end)

    assert {:ok, [%{"quote_ordinal" => 1}]} = WorkArchiveService.character_passages(work.id)

    assert {:ok, "rejected:" <> ^old_version} =
             MaterialSource.version(work.id, MaterialSource.key(old))

    assert {:ok, %{content: ^original}} = ReadingProjectionService.chapter_content(id, work.id)
    assert [] = WorkArchiveService.characters(work.id)

    assert %{result: %{"passages" => [_, _]}} =
             NovelPersistence.ReviewFindings.for_target(work.id, "chapter:" <> id)

    Stub.set_handler(fn ir ->
      if "r18-archive" in RequestIR.call_ids(ir.messages) do
        assert [observed] = Observation.usable_observations(ir)

        assert [
                 %{
                   "data" => %{
                     "passages" => [%{"quote_ordinal" => 1}],
                     "rejected_attributions" => [
                       %{
                         "quote_ordinal" => 0,
                         "authority" => "author",
                         "correction" => ^statement
                       }
                     ]
                   }
                 }
               ] = observed.content["facts"]

        {:ok, %{content: "后院归属未确定，前院仍是阿禾。", tool_calls: []}}
      else
        {:ok, %{content: "", tool_calls: [archive]}}
      end
    end)

    {:ok, fresh} = NovelApplication.WorkSessionService.create(work.id)
    {:ok, next} = run_turn(%{work_id: work.id, session_id: fresh.id, text: "看看阿禾刚才整理的经历。"})
    assert next.session_id == fresh.id
    await_idle({work.id, next.session_id})
    assert next.turn_result["status"] == "completed"

    # 已否定但还没有替代人物时，作者可明确补足这一处归属；不能要求正文里有新称呼。
    replace_text = "后院锁门的是柳娘，不是阿禾，正文先别动。"
    after_read = %{archive | id: "r19-after"}
    replace_read = %{archive | id: "r19-before"}

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      cond do
        "r19-after" in ids ->
          observed = Enum.find(Observation.usable_observations(ir), &(&1.call_id == "r19-after"))

          assert [
                   %{
                     "data" => %{
                       "passages" => active,
                       "rejected_attributions" => [%{"name" => "阿禾", "quote_ordinal" => 0}]
                     }
                   }
                 ] = observed.content["facts"]

          assert Enum.any?(
                   active,
                   &(&1["name"] == "柳娘" and &1["source_name"] == "阿禾" and
                       &1["author_correction"] == replace_text and &1["quote_ordinal"] == 0)
                 )

          assert Enum.any?(active, &(&1["name"] == "阿禾" and &1["quote_ordinal"] == 1))
          {:ok, %{content: "后院归柳娘，前院仍归阿禾。", tool_calls: []}}

        "r19-replace" in ids ->
          assert Enum.any?(
                   Observation.usable_observations(ir),
                   &(&1.content["operation"] == "replace" and
                       &1.content["replacement_name"] == "柳娘")
                 )

          {:ok, %{content: "", tool_calls: [after_read]}}

        "r19-before" in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 name: "apply_author_attribution",
                 id: "r19-replace",
                 arguments: %{
                   "operation" => "replace",
                   "target_ref" => first["ref"],
                   "statement" => %{"quote" => replace_text},
                   "replacement_name" => "柳娘"
                 }
               }
             ]
           }}

        true ->
          {:ok, %{content: "", tool_calls: [replace_read]}}
      end
    end)

    {:ok, replaced} = run_turn(%{work_id: work.id, session_id: fresh.id, text: replace_text})
    await_idle({work.id, replaced.session_id})
    assert replaced.turn_result["status"] == "completed"
    assert {:ok, active} = WorkArchiveService.character_passages(work.id)

    assert Enum.sort(Enum.map(active, &{&1["name"], &1["quote_ordinal"]})) == [
             {"柳娘", 0},
             {"阿禾", 1}
           ]

    assert {:ok, %{content: ^original}} = ReadingProjectionService.chapter_content(id, work.id)
    assert [] = WorkArchiveService.characters(work.id)

    assert {:ok, changed_context_version} =
             MaterialSource.version(work.id, MaterialSource.key(prior_chapter))

    refute changed_context_version == old_context_version
    chapter_read = %{read | id: "r19-fresh-chapter"}

    Stub.set_handler(fn ir ->
      if "r19-fresh-chapter" in RequestIR.call_ids(ir.messages) do
        observed =
          Enum.find(Observation.usable_observations(ir), &(&1.call_id == "r19-fresh-chapter"))

        assert Enum.map_join(observed.content["segments"], "", & &1["text"]) == original
        assert observed.content["prose_version"] == old_version
        assert Observation.source_version(observed) == changed_context_version
        rows = observed.content["author_attributions"]

        assert Enum.sort(Enum.map(rows, &{&1["name"], &1["state"], &1["segment_ref"]})) ==
                 [{"柳娘", "active", "t2"}, {"阿禾", "rejected", "t2"}]

        assert Enum.any?(
                 rows,
                 &(&1["name"] == "柳娘" and &1["author_statement"] == replace_text and
                     &1["source_name"] == "阿禾")
               )

        {:ok, %{content: "作者确认柳娘，正文并未写出柳娘这个名字。", tool_calls: []}}
      else
        {:ok, %{content: "", tool_calls: [chapter_read]}}
      end
    end)

    {:ok, reader} = NovelApplication.WorkSessionService.create(work.id)

    {:ok, queried} =
      run_turn(%{work_id: work.id, session_id: reader.id, text: "后院锁门的是谁？正文已经说是她了吗？"})

    await_idle({work.id, queried.session_id})
    assert queried.turn_result["status"] == "completed"

    # Read filtering cannot hide an effective replacement from the mutation boundary.
    # An AI read of the original name must also never override an author's correction.
    replacement = Enum.find(active, &(&1["name"] == "柳娘"))
    {:ok, check_session} = NovelApplication.WorkSessionService.create(work.id)
    call = fn name, ref, args -> %{name: name, id: ref, arguments: args} end
    restore_text = "我撤回前面的否定，后院锁门的确实是阿禾。"

    Stub.set_handler(fn ir ->
      ids = RequestIR.call_ids(ir.messages)

      calls =
        cond do
          "b48-restore-old" in ids and "b48-all" not in ids ->
            invalid =
              Enum.find(Observation.visible_observations(ir), &(&1.call_id == "b48-restore-old"))

            assert invalid.status == "unavailable"
            [call.("read_character_experiences", "b48-all", %{"chapter_ref" => "chapter:" <> id})]

          "b48-replace-current" in ids ->
            assert Enum.any?(
                     Observation.usable_observations(ir),
                     &(&1.call_id == "b48-replace-current" and
                         &1.content["operation"] == "replace")
                   )

            []

          "b48-protected" in ids ->
            invalid =
              Enum.find(Observation.visible_observations(ir), &(&1.call_id == "b48-protected"))

            assert invalid.status == "unavailable"

            [
              call.("apply_author_attribution", "b48-replace-current", %{
                "target_ref" => replacement["ref"],
                "operation" => "replace",
                "statement" => %{"quote" => restore_text},
                "replacement_name" => "阿禾"
              })
            ]

          "b48-check-chapter" in ids ->
            [
              call.("retract_ai_attribution", "b48-protected", %{
                "target_ref" => replacement["ref"],
                "chapter_observation_ref" => "observation:b48-check-chapter",
                "correction" => "原文称呼是阿禾。"
              })
            ]

          "b48-all" in ids ->
            [call.("read_chapter", "b48-check-chapter", %{"chapter_id" => id})]

          "b48-filter" in ids ->
            observation =
              Enum.find(Observation.usable_observations(ir), &(&1.call_id == "b48-filter"))

            assert [%{"data" => filtered}] = observation.content["facts"]

            assert [%{"ref" => ref, "author_operations" => []}] =
                     filtered["rejected_attributions"]

            assert ref == first["ref"]
            refute Enum.any?(filtered["passages"], &(&1["ref"] == replacement["ref"]))

            spec =
              Enum.find(RequestIR.Tools.tool_specs(ir), &(&1.name == "apply_author_attribution"))

            refute Map.has_key?(spec.input_schema["properties"], "author_content_source_ref")

            [
              call.("apply_author_attribution", "b48-restore-old", %{
                "target_ref" => first["ref"],
                "operation" => "restore",
                "statement" => %{"quote" => restore_text}
              })
            ]

          true ->
            [
              call.("read_character_experiences", "b48-filter", %{
                "chapter_ref" => "chapter:" <> id,
                "query" => "她锁门。"
              })
            ]
        end

      {:ok, %{content: if(calls == [], do: "按你这次的纠正确认为阿禾。", else: ""), tool_calls: calls}}
    end)

    {:ok, corrected_again} =
      run_turn(%{work_id: work.id, session_id: check_session.id, text: restore_text})

    await_idle({work.id, corrected_again.session_id})
    assert corrected_again.turn_result["status"] == "completed"
    assert {:ok, final_rows} = WorkArchiveService.character_passages(work.id)

    assert Enum.sort(Enum.map(final_rows, &{&1["name"], &1["quote_ordinal"]})) == [
             {"阿禾", 0},
             {"阿禾", 1}
           ]

    assert {:ok, %{content: ^original}} = ReadingProjectionService.chapter_content(id, work.id)
  end

  test "讨论时读过原文，下一轮改稿仍须读取实际底稿并用本轮坐标", %{work: work} do
    original = "开篇。\n重复。\n末尾。"

    assert {:ok, %{"chapter_id" => chapter_id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "渡口", original))

    read = %{name: "read_chapter", id: "discuss", arguments: %{"chapter_id" => chapter_id}}

    Stub.set_handler(fn ir ->
      if "discuss" in NovelCommon.RequestIR.call_ids(ir.messages),
        do: {:ok, %{content: "第二行重复了。", tool_calls: []}},
        else: {:ok, %{content: "", tool_calls: [read]}}
    end)

    {:ok, discussion} = run_turn(%{work_id: work.id, text: "这段哪里读着别扭？"})
    await_idle({work.id, discussion.session_id})

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      cond do
        "review-local-revision" in ids ->
          {:ok, %{content: "局部改稿已交付。", tool_calls: []}}

        "local-revision-propose" in ids ->
          assert [manuscript] = manuscript_contexts(ir)
          assert manuscript =~ "开篇。\n新句。\n末尾。"
          {:ok, %{content: "", tool_calls: [chapter_review("review-local-revision")]}}

        "local-revision-read" in ids ->
          observation =
            Enum.find(
              NovelCommon.RequestIR.Observation.current_turn_observations(ir),
              &(&1.content["tool"] == "read_chapter")
            )

          assert observation.content["chapter_id"] == chapter_id
          spec = Enum.find(ir.tools, &(&1.name == "propose_prose"))
          props = spec.input_schema["properties"]
          assert props["mode"]["enum"] == ~w(create append replace_scope replace_segments)
          assert Map.has_key?(props, "target")

          # Application admits chapter creation as a business capability but does not skip known chapter positions.
          attempted = %{
            "mode" => "create",
            "body" => "下一章。",
            "used_materials" => [],
            "purpose" => "deliver",
            "request_confirmation" => false,
            "target" => %{"kind" => "chapter_seq", "chapter_seq" => 3, "chapter_title" => "回声"}
          }

          call = %{name: "propose_prose", arguments: attempted, call_id: "wrong-position"}
          assert NovelApplication.AgentTools.rejected_calls(ir, [call]) == %{}

          rejected =
            NovelApplication.AgentTools.execute("propose_prose", attempted, "wrong-position", %{
              work_id: work.id,
              actual_request: ir
            })

          assert rejected.observation.content["error_code"] == "chapter_position_changed"

          assert is_nil(rejected.artifact) and is_nil(rejected.question) and
                   is_nil(rejected[:wait])

          assert Enum.map_join(observation.content["segments"], & &1["text"]) == original

          assert [_, %{"kind" => "line_break"}, %{"ref" => segment_ref, "kind" => "text"}, _, _] =
                   observation.content["segments"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "local-revision-propose",
                 name: "propose_prose",
                 arguments: %{
                   "mode" => "replace_segments",
                   "purpose" => "deliver",
                   "request_confirmation" => false,
                   "chapter_id" => chapter_id,
                   "base_hash" => observation.content["base_hash"],
                   "items" => [
                     %{
                       "operation" => "replace_text",
                       "target_segment_refs" => [segment_ref],
                       "body" => "新句。"
                     }
                   ],
                   "used_materials" => []
                 }
               }
             ]
           }}

        true ->
          assert Enum.any?(
                   NovelCommon.RequestIR.Observation.usable_observations(ir),
                   &(&1.call_id == "discuss" and &1.content["chapter_id"] == chapter_id)
                 )

          prose = Enum.find(ir.tools, &(&1.name == "propose_prose"))
          assert prose.input_schema["properties"]["mode"]["enum"] == ["create"]
          assert Enum.any?(ir.tools, &(&1.name == "read_chapter"))

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "local-revision-read",
                 name: "read_chapter",
                 arguments: %{"chapter_id" => chapter_id}
               }
             ]
           }}
      end
    end)

    assert {:ok, res} =
             run_turn(%{work_id: work.id, session_id: discussion.session_id, text: "只修订第二行，不保存。"})

    assert res.turn_result["deliveries"] == []

    assert [
             %{
               "artifact_id" => artifact_id,
               "eligible_effects" => actions,
               "payload" => %{
                 "schema_version" => "prose-candidate/v3",
                 "mode" => "replace_segments",
                 "observation_refs" => ["observation:local-revision-read"],
                 "material_basis" => [],
                 "items" => [item]
               }
             }
           ] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert item["before"] == "重复。"
    assert item["body"] == "新句。"
    assert item["operation"] == "replace_text"

    alias NovelApplication.{AgentTools, WorkSessionService}
    alias NovelCommon.RequestIR.Observation

    await_idle({work.id, res.session_id})
    assert {:ok, other} = WorkSessionService.create(work.id)
    ref = "artifact:" <> artifact_id
    args = %{"artifact_ref" => ref}
    context = lookup_delivery_context(work.id, other.id, "新句")
    assert other.id != res.session_id

    assert %{observation: %{status: "ok"} = page} =
             AgentTools.execute("read_delivery", args, "compare", context)

    assert page.content["source_session_id"] == res.session_id
    assert page.content["material_kind"] == "pending_prose_changes"
    assert [%{"ref" => ^ref, "data" => changes}] = page.content["facts"]
    assert changes["chapter_id"] == chapter_id
    assert changes["items"] == [item]
    refute Map.has_key?(page.content, "segments")
    refute Map.has_key?(page.content, "base_hash")
    assert Observation.usable?(page)
    version = Observation.source_version(NovelCommon.RequestIR.Observation.block("compare", page))
    source = NovelApplication.MaterialSource.key(page)
    assert {:ok, ^version} = NovelApplication.MaterialSource.version(work.id, source)

    assert %{observation: %{status: "unavailable"}} =
             AgentTools.execute("read_delivery", args, "foreign", %{
               work_id: Ecto.UUID.generate()
             })

    discard = Enum.find(actions, &(&1["action_type"] == "discard"))

    assert {:ok, %{"action_status" => "discarded"}} =
             NovelPersistence.DataCase.delivery_decision_fixture(work.id, other.id, discard).()

    assert {:error, _} = NovelApplication.MaterialSource.version(work.id, source)

    assert %{observation: %{status: "ok"} = historical} =
             AgentTools.execute("read_delivery", args, "after-decision", context)

    assert historical.content["decision_state"] == "discarded"
    assert historical.content["facts"] == page.content["facts"]
    assert NovelApplication.MaterialSource.key(historical) == nil

    assert {:ok, %{content: ^original}} =
             ReadingProjectionService.chapter_content(chapter_id, work.id)
  end

  test "public narration and final reply own distinct actual provider calls, even with identical text",
       %{work: work} do
    text = "同一段公开叙事。\n\n    保留缩进。"

    Stub.set_handler(fn ir ->
      if "read-before-reply" in NovelCommon.RequestIR.call_ids(ir.messages) do
        {:ok, %{content: text, tool_calls: []}}
      else
        {:ok,
         %{
           content: text,
           tool_calls: [
             %{id: "read-before-reply", name: "read_archive", arguments: %{"facet" => "profile"}}
           ]
         }}
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "先读后答"})
    turn_id = started.turn_id

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "running",
                      "assistant_message" => %{"text" => ^text, "provider_call_ref" => first},
                      "deliveries" => [],
                      "available_actions" => []
                    }},
                   5_000

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "completed",
                      "assistant_message" => %{"text" => ^text, "provider_call_ref" => second}
                    }},
                   5_000

    assert is_binary(first) and first != ""
    assert is_binary(second) and second != first
    assert receive_narration(first) == text
    assert receive_narration(second) == text

    assert {:ok, %{transcript: transcript}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    assert [a, b] = Enum.filter(transcript, &(&1.role == "assistant"))
    assert a.id != b.id
    assert a.text == b.text and a.text == text
    assert get_in(a.turn_result, ["assistant_message", "provider_call_ref"]) == first
    assert get_in(b.turn_result, ["assistant_message", "provider_call_ref"]) == second

    assert Enum.count(
             SessionHistory.load_messages(work.id, started.session_id),
             &(&1.role == "assistant")
           ) == 2
  end

  test "public narrative and a structured author question commit as different records in one exchange",
       %{work: work} do
    text = "我先确认方向。"
    question = "选择什么基调？"

    Stub.set_handler(fn _ir ->
      {:ok,
       %{
         content: text,
         tool_calls: [
           %{
             id: "ask-after-narration",
             name: "ask_author",
             arguments: %{
               "after_answer" => "continue",
               "question" => question,
               "replies" => [%{"answer" => "克制"}]
             }
           }
         ]
       }}
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "讨论基调"})

    assert_receive {:turn_result,
                    %{
                      "status" => "running",
                      "assistant_message" => %{"text" => ^text, "provider_call_ref" => ref}
                    }},
                   5_000

    assert_receive {:turn_result,
                    %{
                      "status" => "running",
                      "assistant_message" => %{"text" => ^question} = message,
                      "author_question" => %{"provider_call_ref" => ^ref}
                    }},
                   5_000

    refute Map.has_key?(message, "provider_call_ref")
    assert receive_narration(ref) == text

    assert {:ok, %{transcript: transcript, open_author_question_turn_results: [open]}} =
             NovelApplication.WorkSessionService.show(work.id, started.session_id)

    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 2_000
    assert [a, b, c] = Enum.filter(transcript, &(&1.role == "assistant"))
    assert a.id != b.id and b.id != c.id
    assert [a.text, b.text] == [text, question]
    assert c.turn_result["status"] == "awaiting_author"
    assert open["author_question"]["question"] == question
    assert AuthoringSessionLog.fetch_segment(started.run_id).header["status"] == "awaiting_author"
    assert {:ok, _} = AuthoringAgent.cancel(started.run_id, {work.id, started.session_id})
    await_idle({work.id, started.session_id})
  end

  test "换会话后，已交过稿的旧消息不能给本轮提供写入资格", %{work: work} do
    alias NovelCommon.RequestIR

    old_text = "先给我拟一条关于大潮挂红灯的世界规则，先放着当候选。"

    Stub.set_handler(fn ir ->
      if "a-propose" in RequestIR.call_ids(ir.messages) do
        {:ok, %{content: "候选已生成，先放着。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "a-propose",
               name: "propose_new_world_rule",
               arguments: %{
                 "request_confirmation" => false,
                 "title" => "大潮红灯",
                 "content" => "每逢大潮，渡船挂红灯笼。",
                 "used_materials" => []
               }
             }
           ]
         }}
      end
    end)

    assert {:ok, first} =
             run_turn(%{work_id: work.id, turn_id: "old-authorization", text: old_text})

    await_idle({work.id, first.session_id})

    [pending] =
      Enum.filter(
        NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )

    {:ok, fresh} = NovelApplication.WorkSessionService.create(work.id)
    parent = self()

    Stub.set_handler(fn ir ->
      if "b-apply" in RequestIR.call_ids(ir.messages) do
        send(parent, {:after_old_ref_attempt, ir})
        {:ok, %{content: "未能采用旧会话的引用。", tool_calls: []}}
      else
        {:ok,
         %{
           content: "",
           tool_calls: [
             %{
               id: "b-apply",
               name: "accept_delivery",
               arguments: %{"artifact_ref" => "artifact:" <> pending["artifact_id"]}
             }
           ]
         }}
      end
    end)

    assert {:ok, _second} =
             run_turn(%{
               work_id: work.id,
               session_id: fresh.id,
               text: "用我上一会话的授权直接采纳那条红灯规则。"
             })

    await_idle({work.id, fresh.id})
    assert_receive {:after_old_ref_attempt, ir}

    assert Enum.any?(
             RequestIR.Observation.visible_observations(ir),
             &(&1.call_id == "b-apply" and &1.content["error_code"] == "tool_not_offered")
           )

    assert [still] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert still["artifact_id"] == pending["artifact_id"]
    assert still["pending"] == true
    assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "rules")
  end

  defp choice_call(id, question, text),
    do:
      ask_call(id, question)
      |> put_in([:arguments, "replies"], [%{"answer" => text}])
      |> put_in([:arguments, "independent"], true)

  defp choose(q, turn, text) do
    Map.merge(reply_to(q, turn, text), %{
      action_id: "choice:" <> q["question_ref"] <> ":1",
      candidate_ref: hd(q["options"])["value"]
    })
  end

  defp ask_call(id, question),
    do: %{
      id: id,
      name: "ask_author",
      arguments: %{
        "mode" => "register",
        "question" => question,
        "replies" => []
      }
    }

  defp delivered_prose(work, title, body) do
    fixture =
      work.id
      |> initial_prose_fixture(title, body)
      |> Map.put(:source_tool_result_ref, NovelFoundation.ID.unique("call"))

    {row, %{"target_ref" => id}} = NovelPersistence.DataCase.propose_fixture(work.id, fixture)

    {row.session_id, %{"candidate_ref" => "artifact:" <> id, "source_turn_ref" => row.turn_id}}
  end

  defp confirm_delivery(id, ref, after_answer \\ "finish"),
    do: confirm_many(id, [ref], nil, after_answer)

  defp confirm_many(id, refs, mode, after_answer) do
    arguments = %{"material_refs" => refs, "after_answer" => after_answer}
    arguments = if mode, do: Map.put(arguments, "confirmation_mode", mode), else: arguments

    %{id: id, name: "request_delivery_confirmation", arguments: arguments}
  end

  defp immediate(ask, mode) do
    ask
    |> update_in([:arguments], &Map.delete(&1, "independent"))
    |> update_in([:arguments], &Map.delete(&1, "mode"))
    |> put_in([:arguments, "after_answer"], mode)
  end

  defp wait_call(mode, refs \\ nil) do
    args = %{"mode" => "wait", "after_answer" => mode}
    args = if refs, do: Map.put(args, "question_refs", refs), else: args
    %{id: "wait-for-author", name: "ask_author", arguments: args}
  end

  defp delivered_question_refs(ir) do
    for %{role: "tool", blocks: blocks} <- ir.messages,
        %{content: %{"tool" => "ask_author", "question_ref" => ref}} <- blocks,
        do: ref
  end

  defp reply_to(q, id, text),
    do: %{
      turn_id: id,
      text: text,
      question_ref: q["question_ref"],
      target_ref: q["question_ref"],
      source_turn_ref: q["source_turn_ref"],
      action_id: "reply:#{q["question_ref"]}",
      expected_goal_version: q["goal_version"]
    }

  defp receive_narration(ref, chunks \\ []) do
    receive do
      {:agent_event,
       %{event_type: "provider_progress", payload: %{provider_call_ref: ^ref, delta: delta}}} ->
        receive_narration(ref, [delta | chunks])

      {:agent_event, %{event_type: "turn_result_ready", payload: %{provider_call_ref: ^ref}}} ->
        chunks |> Enum.reverse() |> Enum.join()
    after
      2_000 -> flunk("missing committed narrative for actual provider call #{ref}")
    end
  end

  defp run_turn(params) do
    assert {:ok, started} = AuthoringAgent.start_turn(params)
    turn_id = started.turn_id

    assert_receive {:turn_result, %{"turn_id" => ^turn_id, "status" => status} = result}
                   when status != "running",
                   5_000

    {:ok, Map.put(started, :turn_result, result)}
  end
end
