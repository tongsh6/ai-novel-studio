defmodule NovelPersistence.AdoptionRepositoryTest do
  use NovelPersistence.DataCase, async: false

  alias NovelDomain.{OutlineProposal, ProseCandidate, ProseCreation}
  alias NovelFoundation.Enums.{AdoptionStatus, StructureStatus}

  alias NovelPersistence.{
    AdoptionRepository,
    AuthoringSessionLog,
    ReadingProjectionRepo,
    WorkArchiveRepo,
    WorkRepo
  }

  test "作者改名后旧概况和无来源旧稿保留原件，旧的采纳不能改名或部分写入卷数" do
    {:ok, work} = WorkRepo.create(%{title: "纸桥"})
    payload = %{"title" => "纸桥旧事", "planned_volumes" => 2}
    proposal = %{artifact_type: "work_profile", payload: payload}
    {row, accept} = propose_fixture(work.id, proposal)
    {_, legacy} = propose_fixture(work.id, Map.put(proposal, :formal_context_basis, nil))

    assert {:ok, renamed} = WorkRepo.rename(work, "桥畔")
    assert %{deliveries: deliveries} = AdoptionRepository.inbox(work.id)
    drafts = Enum.filter(deliveries, &(&1["delivery_status"] == "TENTATIVE"))
    assert length(drafts) == 2

    for draft <- drafts do
      assert draft["payload"] == payload

      assert Enum.any?(
               draft["available_actions"],
               &(&1["discussion_reason"] == "work_profile_review_required")
             )

      refute Enum.any?(draft["available_actions"], &(&1["action_type"] == "accept"))
    end

    for action <- [accept, legacy] do
      assert {:error, :adoption_action_unavailable} =
               AdoptionRepository.decide(work.id, row.session_id, action)
    end

    assert WorkRepo.get(work.id) == renamed
  end

  test "adopts outline, prose (with supersede on replace), character, world_setting, and work_profile atomically" do
    {:ok, work} = WorkRepo.create(%{title: "旧书名"})

    assert {:ok, %{kind: :work_profile, title: "星海孤舟"}} =
             adopt_fixture(work.id, %{
               artifact_type: "work_profile",
               payload: %{"title" => "星海孤舟", "genre" => "科幻", "premise" => "孤舟求生"}
             })

    assert WorkArchiveRepo.profile(work.id).title == "星海孤舟"

    {:ok, snapshot} = WorkArchiveRepo.outline_snapshot(work.id)

    operations =
      [
        {"volume", "work:" <> work.id, "v", "启航"},
        {"chapter", "local:v", "first", "失压舱"},
        {"chapter", "local:v", "second", "暗流"},
        {"scene", "local:first", "scene", "警报"}
      ]
      |> Enum.flat_map(fn {kind, owner, key, title} ->
        [
          %{
            "op" => "reserve",
            "kind" => kind,
            "owner_ref" => owner,
            "position" => %{"kind" => "last"},
            "as" => key <> "-slot"
          },
          %{
            "op" => "create_attach",
            "kind" => kind,
            "slot_ref" => "local:" <> key <> "-slot",
            "object" => %{"title" => title},
            "as" => key
          }
        ]
      end)

    {:ok, plan} =
      OutlineProposal.prepare(snapshot, %{
        "structure" => %{"operations" => operations},
        "designs" => [
          %{"target_ref" => "local:first", "summary" => "警报拉响"},
          %{"target_ref" => "local:second", "summary" => "发现内鬼"}
        ]
      })

    first = Enum.find(plan.next.chapters, &(&1.title == "失压舱"))
    second = Enum.find(plan.next.chapters, &(&1.title == "暗流"))
    ch1_id = first.id
    [scene] = plan.next.scenes

    outline = Map.update!(plan.payload, "structure", &qualify_structure_fixture/1)

    assert {:ok, %{kind: :outline, changes: changes}} =
             adopt_fixture(work.id, %{artifact_type: "outline", payload: outline})

    assert Enum.any?(changes, &(&1.target_ref == "chapter:" <> ch1_id))
    assert Enum.any?(changes, &(&1.target_ref == "chapter:" <> second.id))

    assert {:ok, %{summary: "警报拉响", content: ""} = empty} =
             ReadingProjectionRepo.chapter_content(ch1_id, work.id)

    assert {:ok, %{summary: "发现内鬼"}} =
             ReadingProjectionRepo.chapter_content(second.id, work.id)

    assert {:ok, state} = NovelPersistence.WorkStructureRepo.slot_snapshot(work.id)

    assert {:ok, creation} =
             ProseCreation.prepare(
               state,
               %{
                 "chapter_ref" => "chapter:" <> ch1_id,
                 "scene_ref" => "scene:" <> scene.id,
                 "mode" => "create",
                 "base_hash" => empty.base_hash,
                 "body" => "第一版正文。"
               },
               nil,
               empty
             )

    assert {:ok, candidate} =
             ProseCandidate.build(
               Map.put(creation, "observation_refs", ["observation:fixture-empty-chapter"]),
               []
             )

    assert {:ok, %{"kind" => "prose", "chapter_id" => ^ch1_id}} =
             adopt_fixture(work.id, %{artifact_type: "prose_fragment", payload: candidate})

    assert {:ok, %{content: "第一版正文。", base_hash: original_hash}} =
             ReadingProjectionRepo.chapter_content(ch1_id, work.id)

    assert {:ok, replacement} =
             ProseCandidate.build(
               %{
                 "chapter_id" => ch1_id,
                 "body" => "修订后正文。",
                 "mode" => "replace_scope",
                 "base_hash" => original_hash,
                 "observation_refs" => ["observation:fixture-original"]
               },
               []
             )

    assert {:ok, %{"kind" => "prose"}} =
             adopt_fixture(work.id, %{artifact_type: "prose_fragment", payload: replacement})

    assert {:ok, %{content: "修订后正文。"}} = ReadingProjectionRepo.chapter_content(ch1_id, work.id)

    assert {:ok, %{kind: :character, name: "林舟"}} =
             adopt_fixture(work.id, %{
               artifact_type: "character_seed",
               payload: %{
                 "mode" => "create",
                 "material_basis" => [],
                 "name" => "林舟",
                 "role" => "轮机长",
                 "narrative_role" => "PROTAGONIST",
                 "summary" => "冷静寡言"
               }
             })

    assert [%{name: "林舟", narrative_role: "PROTAGONIST"}] = WorkArchiveRepo.characters(work.id)

    assert {:ok, %{kind: :world_setting}} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "title" => "跃迁代价",
                 "material_basis" => [],
                 "content" => "每次跃迁消耗一年记忆",
                 "category" => "world_rule"
               }
             })

    assert [%{content: "每次跃迁消耗一年记忆"}] = WorkArchiveRepo.rules(work.id)

    assert adopt_fixture(work.id, %{
             artifact_type: "prose_fragment",
             payload: %{"chapter_seq" => 3, "mode" => "create", "body" => "  "}
           }) ==
             {:error, :adoption_action_unavailable}

    inbox = AdoptionRepository.inbox(work.id)
    assert length(Enum.filter(inbox.deliveries, &(&1["delivery_status"] != "TENTATIVE"))) == 6

    assert Enum.all?(
             Enum.filter(inbox.deliveries, &(&1["delivery_status"] != "TENTATIVE")),
             &(&1["delivery_status"] == AdoptionStatus.accepted())
           )

    assert [%{"artifact_type" => "prose_fragment", "delivery_status" => "TENTATIVE"}] =
             Enum.filter(inbox.deliveries, &(&1["delivery_status"] == "TENTATIVE"))
  end

  test "an unclassified setting stays readable and an old accept cannot make it a rule" do
    {:ok, work} = WorkRepo.create(%{title: "钟楼"})
    payload = %{"content" => "传闻城里的钟倒着走。", "material_basis" => []}
    {row, accept} = propose_fixture(work.id, %{artifact_type: "world_setting", payload: payload})

    assert {:error, :adoption_action_unavailable} =
             AdoptionRepository.decide(work.id, row.session_id, accept)

    assert [entry] =
             Enum.filter(
               AdoptionRepository.inbox(work.id).deliveries,
               &(&1["delivery_status"] == "TENTATIVE")
             )

    assert entry["payload"] == payload
    assert [discuss | rest] = entry["available_actions"]
    assert discuss["action_type"] == "discuss_candidate"
    assert discuss["discussion_reason"] == "setting_category_required"
    assert Enum.all?(rest, &(&1["action_type"] == "discard"))
    command = Map.drop(discuss, ["enabled", "discussion_reason"])

    assert {:error, {:adoption_discussion_required, source}} =
             AdoptionRepository.decide(work.id, row.session_id, command)

    assert source["reason"] == "setting_category_required"
    assert WorkArchiveRepo.rules(work.id) == []
    assert WorkArchiveRepo.foreshadowing(work.id) == []
  end

  test "replacing one rule keeps the other draft for discussion without offering its stale write" do
    alias NovelPersistence.CreativeMaterialRepo

    {:ok, work} = WorkRepo.create(%{title: "渡口"})
    original = "每逢月末，渡口停船一夜。"
    base = %{"category" => "world_rule", "content" => original, "material_basis" => []}
    {:ok, _} = adopt_fixture(work.id, %{artifact_type: "world_setting", payload: base})
    [rule] = WorkArchiveRepo.rules(work.id)

    basis = %{
      "kind" => "rules",
      "ref" => "memory:" <> rule.id,
      "version" => CreativeMaterialRepo.version("memory", rule)
    }

    replacement = %{"basis" => basis, "before" => original, "version" => rule.version}

    proposal = fn text ->
      payload = Map.merge(base, %{"content" => text, "replacement" => replacement})
      propose_fixture(work.id, %{artifact_type: "world_setting", payload: payload})
    end

    {row, first} = proposal.("停船两夜。")
    {_, old} = proposal.("停船三夜。")

    assert {:ok, %{action_status: "adopted"}} =
             AdoptionRepository.decide(work.id, row.session_id, first)

    assert [entry] =
             Enum.filter(
               AdoptionRepository.inbox(work.id).deliveries,
               &(&1["delivery_status"] == "TENTATIVE")
             )

    assert entry["payload"]["content"] == "停船三夜。"
    assert [discuss | rest] = entry["available_actions"]
    assert discuss["discussion_reason"] == "setting_revision_target_changed"
    assert Enum.all?(rest, &(&1["action_type"] == "discard"))

    assert {:error, :adoption_action_unavailable} =
             AdoptionRepository.decide(work.id, row.session_id, old)

    assert [%{content: "停船两夜。", version: 2}] = WorkArchiveRepo.rules(work.id)
  end

  test "later formal prose requires renewed judgment even when selected creative material still matches" do
    alias NovelPersistence.CreativeMaterialRepo

    {:ok, work} = WorkRepo.create(%{title: "判断依据"})

    assert {:ok, %{"chapter_id" => first_id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "旧章", "旧章事实。"))

    assert {:ok, old_chapter} = ReadingProjectionRepo.chapter_content(first_id, work.id)

    local = [
      %{
        "kind" => "chapter",
        "ref" => "chapter:" <> first_id,
        "version" => CreativeMaterialRepo.version("chapter", old_chapter),
        "observation_refs" => ["observation:fixture-actual-chapter"]
      }
    ]

    assert {:ok, before} = CreativeMaterialRepo.formal_context_basis(work.id)

    artifact = %{
      artifact_type: "world_setting",
      title: "构想",
      formal_context_basis: before,
      payload: %{
        "title" => "构想",
        "content" => "可能的世界设定",
        "category" => "world_rule",
        "material_basis" => local
      }
    }

    {row, action} = propose_fixture(work.id, artifact)
    # A tentative proposal does not change the formal context.
    {fresh_row, fresh_action} =
      propose_fixture(work.id, %{
        artifact
        | title: "另一构想",
          payload: Map.merge(artifact.payload, %{"title" => "另一构想", "content" => "另一个新设定"})
      })

    assert {:ok, ^before} = CreativeMaterialRepo.formal_context_basis(work.id)

    [unchanged | _] =
      Enum.filter(
        AdoptionRepository.inbox(work.id).deliveries,
        &(&1["delivery_status"] == "TENTATIVE")
      )

    refute Enum.any?(unchanged["available_actions"], &Map.has_key?(&1, "discussion_reason"))

    # 旧画面只承诺讨论。作品改回原名时不能把这次点击变成写入。
    {:ok, renamed} = WorkRepo.rename(work, "暂用书名")

    [changed] =
      Enum.filter(
        AdoptionRepository.inbox(work.id).deliveries,
        &(&1["delivery_status"] == "TENTATIVE")
      )
      |> Enum.filter(&(&1["artifact_id"] == action["target_ref"]))

    discussion = Enum.find(changed["available_actions"], &(&1["action_type"] == "accept"))
    assert discussion["changed_scopes"] == ["profile"]
    {:ok, _} = WorkRepo.rename(renamed, work.title)
    assert {:ok, ^before} = CreativeMaterialRepo.formal_context_basis(work.id)

    assert {:error, :adoption_action_unavailable} =
             AdoptionRepository.decide(work.id, row.session_id, discussion)

    assert {:ok, %{action_status: "adopted"}} =
             AdoptionRepository.decide(work.id, fresh_row.session_id, fresh_action)

    assert {:error, {:adoption_discussion_required, changed_rule}} =
             AdoptionRepository.decide(work.id, row.session_id, action)

    assert changed_rule["changed_scopes"] == ["rules"]

    [remaining] =
      Enum.filter(
        AdoptionRepository.inbox(work.id).deliveries,
        &(&1["delivery_status"] == "TENTATIVE")
      )

    review = Enum.find(remaining["available_actions"], &(&1["action_type"] == "accept"))
    assert review["discussion_reason"] == "formal_context_basis_changed"
    assert review["changed_scopes"] == ["rules"]

    assert {:ok, _} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "后文", "新的正式事实。"))

    assert :ok = CreativeMaterialRepo.verify(work.id, local)
    assert {:ok, current} = CreativeMaterialRepo.formal_context_basis(work.id)
    refute before == current

    rules = WorkArchiveRepo.rules(work.id)

    assert {:error, {:adoption_discussion_required, source}} =
             AdoptionRepository.decide(work.id, row.session_id, action)

    assert source["reason"] == "formal_context_basis_changed"
    assert source["candidate_ref"] == "artifact:" <> action["target_ref"]
    assert source["previous_formal_context_basis"] == before
    assert source["current_formal_context_basis"] == current
    assert source["changed_scopes"] == ["prose", "rules"]
    assert WorkArchiveRepo.rules(work.id) == rules

    assert Enum.any?(
             Enum.filter(
               AdoptionRepository.inbox(work.id).deliveries,
               &(&1["delivery_status"] == "TENTATIVE")
             ),
             &(&1["artifact_id"] == action["target_ref"])
           )

    {unknown_row, unknown_action} =
      propose_fixture(work.id, %{artifact | formal_context_basis: nil})

    assert {:error,
            {:adoption_discussion_required, %{"reason" => "formal_context_basis_unknown"}}} =
             AdoptionRepository.decide(work.id, unknown_row.session_id, unknown_action)
  end

  test "a changed biography preserves a literal role for discussion without reauthorizing it" do
    alias NovelDomain.AuthorLiteral
    alias NovelPersistence.{CreativeMaterialRepo, InteractionRepo, WorkSessionRepo}

    {:ok, work} = WorkRepo.create(%{title: "纸桥"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)
    person = %{"mode" => "create", "name" => "周苇", "role" => "送信人", "material_basis" => []}
    {:ok, _} = adopt_fixture(work.id, %{artifact_type: "character_seed", payload: person})
    [old] = WorkArchiveRepo.characters(work.id)
    ref = "character:" <> old.id
    target = %{"observation_ref" => "observation:person", "source_ref" => ref}

    basis = %{
      "kind" => "character",
      "ref" => ref,
      "version" => CreativeMaterialRepo.version("character", old)
    }

    revision = %{"basis" => basis, "target_name" => old.name}
    line = "渡口  最后一名邮差"
    text = "周苇的身份改成：“#{line}”"

    {:ok, _} =
      InteractionRepo.record_user_message(%{
        work_id: work.id,
        session_id: session.id,
        turn_id: "original",
        text: text
      })

    {:ok, fields, spans} =
      AuthorLiteral.materialize(
        "character_seed",
        %{"revision" => target},
        %{"role" => %{"quote" => line}},
        text
      )

    literal =
      Map.merge(fields, %{
        "mode" => "revise",
        "revision" => Map.put(revision, "before", %{"role" => old.role}),
        "material_basis" => [],
        "origin" => "author_verbatim",
        "author_source" => %{
          "ref" => "author_input:original",
          "version" => 1,
          "session_id" => session.id,
          "work_id" => work.id,
          "message_hash" => AuthorLiteral.hash(text),
          "spans" => spans
        }
      })

    {row, accept} = propose_fixture(work.id, %{artifact_type: "character_seed", payload: literal})
    other = %{person | "name" => "陆鸣"}
    {:ok, _} = adopt_fixture(work.id, %{artifact_type: "character_seed", payload: other})

    [unchanged] =
      Enum.filter(
        AdoptionRepository.inbox(work.id).deliveries,
        &(&1["delivery_status"] == "TENTATIVE")
      )

    assert Enum.any?(
             unchanged["available_actions"],
             &(&1["action_id"] == accept["action_id"] and &1["action_type"] == "accept")
           )

    bio = %{
      "mode" => "revise",
      "revision" => Map.put(revision, "before", %{"summary" => old.summary}),
      "material_basis" => [],
      "summary" => "他从不拆开退信。"
    }

    {:ok, _} = adopt_fixture(work.id, %{artifact_type: "character_seed", payload: bio})
    inbox = AdoptionRepository.inbox(work.id)
    assert [entry] = Enum.filter(inbox.deliveries, &(&1["delivery_status"] == "TENTATIVE"))
    assert entry["payload"] == literal
    assert [discuss | rest] = entry["available_actions"]
    assert discuss["action_type"] == "discuss_candidate"
    assert discuss["discussion_reason"] == "character_revision_target_changed"
    assert Enum.all?(rest, &(&1["action_type"] == "discard"))

    assert {:error, :adoption_action_unavailable} =
             AdoptionRepository.decide(work.id, session.id, accept)

    before = AdoptionRepository.inbox(work.id)

    command = Map.drop(discuss, ["enabled", "discussion_reason"])

    assert {:error, {:adoption_discussion_required, source}} =
             AdoptionRepository.decide(work.id, session.id, command)

    assert source["reason"] == "character_revision_target_changed"
    assert source["candidate_ref"] == "artifact:" <> accept["target_ref"]
    assert source["source_turn_ref"] == row.turn_id
    assert AdoptionRepository.inbox(work.id) == before
    assert [%{role: "送信人", summary: "他从不拆开退信。"}] = WorkArchiveRepo.characters(work.id, old.id)
  end

  test "proposal reuse resolves only the exact pending source and never a decided candidate" do
    {:ok, work} = WorkRepo.create(%{title: "重复提案来源"})

    {row, action} =
      propose_fixture(work.id, %{
        artifact_type: "character_seed",
        title: "甲",
        source_tool_result_ref: "actual-call",
        payload: %{"mode" => "create", "name" => "甲", "material_basis" => []}
      })

    binding = %{
      artifact_ref: "artifact:" <> action["target_ref"],
      source_session_id: row.session_id,
      source_turn_ref: row.turn_id,
      source_tool_result_ref: "actual-call"
    }

    assert [entry] = AdoptionRepository.pending_creative_proposals(work.id, [binding])
    assert entry["artifact_id"] == action["target_ref"]
    assert entry["delivery_status"] == "TENTATIVE"

    assert AdoptionRepository.pending_creative_proposals(work.id, [
             %{binding | source_tool_result_ref: "wrong-call"}
           ]) == []

    assert AdoptionRepository.pending_creative_proposals(work.id, [
             %{binding | source_session_id: "wrong-session"}
           ]) == []

    assert {:ok, %{action_status: "adopted"}} =
             AdoptionRepository.decide(work.id, row.session_id, action)

    assert AdoptionRepository.pending_creative_proposals(work.id, [binding]) == []
  end

  test "committed decisions retain their real action session and are discoverable only in the correct work and related session" do
    alias NovelPersistence.{InteractionRepo, WorkSessionRepo}

    {:ok, work} = WorkRepo.create(%{title: "多会话作品"})
    {:ok, other_work} = WorkRepo.create(%{title: "其他作品"})

    {source, action} =
      propose_fixture(work.id, %{
        artifact_type: "character_seed",
        title: "沈砚",
        source_tool_result_ref: "proposal-call",
        payload: %{"mode" => "create", "name" => "沈砚", "summary" => "35岁", "material_basis" => []}
      })

    {:ok, operation_session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "作者裁决"})
    {:ok, foreign_session} = WorkSessionRepo.ensure_active_for_work(other_work.id)

    assert {:error, :session_scope_mismatch} =
             AdoptionRepository.decide(work.id, foreign_session.id, action)

    assert InteractionRepo.committed_adoption_decisions(work.id, operation_session.id, [], []) ==
             []

    assert {:ok, %{action_status: "adopted", decision_ref: decision_ref}} =
             AdoptionRepository.decide(work.id, operation_session.id, action)

    ref = "artifact:#{action["target_ref"]}"

    assert [fact] =
             InteractionRepo.committed_adoption_decisions(work.id, operation_session.id, [], [])

    assert fact["session_id"] == operation_session.id
    assert fact["source_session_id"] == source.session_id
    assert fact["source_turn_ref"] == source.turn_id
    assert fact["source_interaction_id"] == source.id
    assert fact["artifact_ref"] == ref
    assert fact["delivery_status"] == "ACCEPTED"
    assert decision_ref == "interaction:#{fact["decision_id"]}"

    assert InteractionRepo.committed_adoption_decisions(work.id, source.session_id, [ref], []) ==
             [fact]

    assert InteractionRepo.committed_adoption_decisions(work.id, source.session_id, [], []) == []

    assert InteractionRepo.committed_adoption_decisions(
             other_work.id,
             foreign_session.id,
             [ref],
             []
           ) == []

    assert {:ok, %{action_status: "already_resolved"}} =
             AdoptionRepository.decide(work.id, operation_session.id, action)

    assert InteractionRepo.committed_adoption_decisions(work.id, operation_session.id, [], []) ==
             [fact]

    # Verify the same read boundary actually used by SessionHistory.
    binding = %{
      artifact_ref: ref,
      source_session_id: source.session_id,
      source_turn_ref: source.turn_id,
      source_tool_result_ref: "proposal-call"
    }

    assert {:ok, [^fact]} =
             AdoptionRepository.decision_materials(work.id, source.session_id, [binding], [])

    assert {:ok, [^fact]} =
             AdoptionRepository.decision_materials(work.id, operation_session.id, [], [])

    assert {:ok, []} =
             AdoptionRepository.decision_materials(work.id, source.session_id, [binding], [ref])

    assert {:ok, []} =
             AdoptionRepository.decision_materials(
               work.id,
               source.session_id,
               [Map.put(binding, :source_tool_result_ref, "unrelated-call")],
               []
             )

    assert {:ok, []} =
             AdoptionRepository.decision_materials(
               other_work.id,
               foreign_session.id,
               [binding],
               []
             )

    assert fact["material_kind"] == "committed_action"

    assert WorkSessionRepo.transcript(operation_session.id) == []
  end

  test "recorded resolution is supplied for the exact visible proposal without inventing an action" do
    alias NovelPersistence.{InteractionRepo, WorkSessionRepo}

    {:ok, work} = WorkRepo.create(%{title: "历史裁决"})
    {:ok, foreign} = WorkRepo.create(%{title: "外部作品"})
    {:ok, foreign_session} = WorkSessionRepo.ensure_active_for_work(foreign.id)

    {row, action} =
      propose_fixture(work.id, %{
        artifact_type: "character_seed",
        title: "沈砚",
        source_tool_result_ref: "actual-call",
        payload: %{"mode" => "create", "name" => "沈砚", "summary" => "35岁", "material_basis" => []}
      })

    # This represents an already stored actual discard, whose original
    # schema did not record the operation session or time.
    assert {:ok, _, _} =
             InteractionRepo.update_artifact_status(row, action["target_ref"], "DISCARDED")

    ref = "artifact:#{action["target_ref"]}"

    binding = %{
      artifact_ref: ref,
      source_session_id: row.session_id,
      source_turn_ref: row.turn_id,
      source_tool_result_ref: "actual-call"
    }

    assert {:ok, [fact]} =
             AdoptionRepository.decision_materials(work.id, row.session_id, [binding], [])

    assert fact["delivery_status"] == "DISCARDED"
    assert fact["material_kind"] == "recorded_resolution"
    assert fact["source_interaction_id"] == row.id
    assert fact["artifact_ref"] == ref
    refute Map.has_key?(fact, "decision_id")
    refute Map.has_key?(fact, "occurred_at")
    refute Map.has_key?(fact, "session_id")

    assert {:ok, []} =
             AdoptionRepository.decision_materials(work.id, row.session_id, [binding], [ref])

    assert {:ok, []} = AdoptionRepository.decision_materials(work.id, row.session_id, [], [])

    for {key, value} <- [
          source_tool_result_ref: "wrong-call",
          source_turn_ref: "wrong-turn",
          source_session_id: foreign_session.id
        ] do
      assert {:ok, []} =
               AdoptionRepository.decision_materials(
                 work.id,
                 row.session_id,
                 [Map.put(binding, key, value)],
                 []
               )
    end

    assert {:ok, []} =
             AdoptionRepository.decision_materials(foreign.id, foreign_session.id, [binding], [])

    assert InteractionRepo.committed_adoption_decisions(work.id, row.session_id, [ref], []) == []
  end

  test "formatting preview is a same-scene versioned author decision, not a writable body" do
    alias NovelDomain.{ProseDocument, ProseRevision}
    alias NovelPersistence.Schemas.Draft

    {:ok, work} = WorkRepo.create(%{title: "只排版"})
    original = "甲。乙。\r\n丙。 "
    expected = "甲。\n\n乙。\r\n丙。 "

    assert {:ok, %{"chapter_id" => chapter_id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "排版", original))

    assert {:ok, base} = ReadingProjectionRepo.chapter_content(chapter_id, work.id)
    [scene] = base.scenes
    assert {:ok, page} = ProseRevision.page(base, 0)

    boundary =
      Enum.find(ProseRevision.formatting_page(base, page), &(&1.byte_offset == byte_size("甲。")))

    changes = [%{"boundary_id" => boundary.boundary_id, "lines" => 2}]
    assert {:ok, %{preview: ^expected}} = ProseRevision.format(base, changes)

    plan = %{
      "mode" => "format_only",
      "chapter_id" => chapter_id,
      "base_hash" => base.base_hash,
      "observation_refs" => ["observation:fixture-format-source"],
      "line_break_changes" => changes,
      "formatting_preview" => expected,
      "preview_hash" => ProseCandidate.body_hash(expected)
    }

    assert {:ok, candidate} = ProseCandidate.build(plan, [])

    refute NovelDomain.AuthorActionInput.editable_field(%{
             "artifact_type" => "prose_fragment",
             "payload" => candidate
           })

    artifact = %{artifact_type: "prose_fragment", payload: candidate}
    {row, action} = propose_fixture(work.id, artifact)
    assert {:ok, ^base} = ReadingProjectionRepo.chapter_content(chapter_id, work.id)

    assert {:ok, %{action_status: "adopted", effect: %{draft_ids: [id]}}} =
             AdoptionRepository.decide(work.id, row.session_id, action)

    assert {:ok, %{content: ^expected, scenes: [after_scene]}} =
             ReadingProjectionRepo.chapter_content(chapter_id, work.id)

    assert after_scene.id == scene.id and after_scene.draft_id == id
    old = Repo.get!(Draft, scene.draft_id)
    assert old.status == AdoptionStatus.superseded()
    assert ProseDocument.to_text(old.document) == original
    assert ProseDocument.to_text(Repo.get!(Draft, id).document) == expected

    assert {:ok, %{action_status: "already_resolved"}} =
             AdoptionRepository.decide(work.id, row.session_id, action)

    assert {:error, :adoption_action_unavailable} = adopt_fixture(work.id, artifact)

    assert [old_preview] =
             Enum.filter(
               AdoptionRepository.inbox(work.id).deliveries,
               &(&1["delivery_status"] == "TENTATIVE")
             )

    assert Enum.any?(
             old_preview["available_actions"],
             &(&1["discussion_reason"] == "prose_base_changed")
           )
  end

  test "local adoption preserves other scenes and invalidates selected material only on actual revision" do
    alias NovelPersistence.{CreativeMaterialRepo, Repo}
    alias NovelPersistence.Schemas.Draft

    {:ok, work} = WorkRepo.create(%{title: "区间修订"})
    original = "开篇。\r\n重复。\r\n重复。\r\n末尾。"
    other = "另一个场景。\n重复。"

    assert {:ok, %{"chapter_id" => chapter_id}} =
             adopt_fixture(work.id, initial_prose_fixture(work.id, "渡口", original))

    scene = %{
      id: Ecto.UUID.generate(),
      work_id: work.id,
      title: "第二场",
      status: StructureStatus.planned()
    }

    slot = {:slot, :scene, Ecto.UUID.generate()}

    assert {:ok, {:ok, _}} =
             Repo.transaction(fn ->
               NovelPersistence.WorkStructureRepo.apply_slots(
                 work.id,
                 [
                   {:reserve, slot, {:chapter, chapter_id}, :last},
                   {:create_attach, slot, scene}
                 ],
                 []
               )
             end)

    {:ok, other_draft} =
      %Draft{}
      |> Draft.changeset(%{
        work_id: work.id,
        scene_id: scene.id,
        document: NovelDomain.ProseDocument.from_text(other),
        status: AdoptionStatus.accepted()
      })
      |> Repo.insert()

    assert {:ok, base} = ReadingProjectionRepo.chapter_content(chapter_id, work.id)
    assert base.content == original <> "\n\n" <> other
    [first, _second] = base.scenes

    # A still pending manuscript selected this exact chapter before auto-recaps retired.
    historical_fields = %{
      id: chapter_id,
      title: "渡口",
      base_hash: base.base_hash,
      summary: base.summary,
      chapter_summary: "旧摘要",
      reachable: true
    }

    old_version =
      :crypto.hash(:sha256, :erlang.term_to_binary(historical_fields, [:deterministic]))
      |> Base.encode16(case: :lower)

    prior = %{
      "kind" => "chapter",
      "ref" => "chapter:#{chapter_id}",
      "version" => old_version,
      "observation_refs" => ["observation:prior"]
    }

    fresh = %{prior | "version" => CreativeMaterialRepo.version("chapter", base)}
    assert :ok = CreativeMaterialRepo.verify(work.id, [fresh])
    assert {:error, :creative_material_stale} = CreativeMaterialRepo.verify(work.id, [prior])

    now = NaiveDateTime.utc_now() |> NaiveDateTime.to_iso8601()

    Repo.insert_all("chapter_summaries", [
      %{
        id: Ecto.UUID.bingenerate(),
        work_id: work.id,
        chapter_id: chapter_id,
        status: "ACCEPTED",
        summary_text: "旧摘要",
        revision_base: base.source_hash,
        inserted_at: now,
        updated_at: now
      }
    ])

    assert {:ok, ^base} = ReadingProjectionRepo.chapter_content(chapter_id, work.id)
    assert :ok = CreativeMaterialRepo.verify(work.id, [prior, fresh])

    assert {:ok, local} =
             ProseCandidate.build(
               %{
                 "mode" => "replace_segments",
                 "chapter_id" => chapter_id,
                 "base_hash" => base.base_hash,
                 "observation_refs" => ["observation:fixture-local-source"],
                 "items" => [
                   %{
                     "item_id" => "item-1",
                     "operation" => "replace_text",
                     "target_segment_refs" => ["t3"],
                     "before" => "重复。",
                     "body" => "新动作。"
                   }
                 ]
               },
               []
             )

    candidate = %{artifact_type: "prose_fragment", payload: local}

    # 同一底稿上，两份不同的改法在正式采用前都能选择。
    alternative = put_in(candidate, [:payload, "items", Access.at(0), "body"], "另一种动作。")
    {older, prior_edit} = propose_fixture(work.id, alternative, "edit_then_accept")
    {_, prior_accept} = propose_fixture(work.id, alternative)
    {row, action} = propose_fixture(work.id, candidate)

    offered =
      for entry <-
            Enum.filter(
              AdoptionRepository.inbox(work.id).deliveries,
              &(&1["delivery_status"] == "TENTATIVE")
            ),
          %{"enabled" => true, "action_id" => id} <- entry["available_actions"],
          do: id

    assert prior_accept["action_id"] in offered
    assert prior_edit["action_id"] in offered

    assert {:ok, %{content: content}} = ReadingProjectionRepo.chapter_content(chapter_id, work.id)
    assert content == base.content
    expected = "开篇。\r\n重复。\r\n新动作。\r\n末尾。\n\n" <> other

    assert {:ok, %{action_status: "adopted", effect: %{draft_ids: [_]} = effect}} =
             AdoptionRepository.decide(work.id, row.session_id, action)

    refute Map.has_key?(effect, :prose_text)

    assert {:ok, revised} = ReadingProjectionRepo.chapter_content(chapter_id, work.id)
    assert revised.content == expected
    assert revised.base_hash != base.base_hash

    assert NovelDomain.ProseDocument.to_text(Repo.get!(Draft, first.draft_id).document) ==
             original

    assert Repo.get!(Draft, first.draft_id).status == AdoptionStatus.superseded()
    assert Repo.get!(Draft, other_draft.id) == other_draft
    assert Enum.map(revised.scenes, & &1.id) == Enum.map(base.scenes, & &1.id)

    [item] = local["items"]
    edits = [%{"item_id" => item["item_id"], "body" => "他拢住衣领。"}]
    hand_edit = %{"edited_items" => edits}
    decide = &AdoptionRepository.decide(work.id, older.session_id, &1)

    assert {:ok, %{duplicate: true}} = decide.(action)
    assert {:error, :adoption_action_unavailable} = decide.(prior_accept)

    assert {:error, :adoption_action_unavailable} =
             decide.(Map.put(prior_edit, "payload", hand_edit))

    current = AdoptionRepository.inbox(work.id)

    old =
      Enum.find(
        Enum.filter(current.deliveries, &(&1["delivery_status"] == "TENTATIVE")),
        &(&1["artifact_id"] == prior_edit["target_ref"])
      )

    discuss = Enum.find(old["available_actions"], &(&1["action_type"] == "discuss_candidate"))
    request = Map.put(discuss, "payload", hand_edit)

    assert {:error, {:adoption_discussion_required, %{"author_edit" => ^hand_edit}}} =
             decide.(request)

    wrong = put_in(request, ["payload", "edited_items", Access.at(0), "item_id"], "other")
    assert {:error, :adoption_edit_unavailable} = decide.(wrong)
    assert AdoptionRepository.inbox(work.id) == current
    assert {:ok, ^revised} = ReadingProjectionRepo.chapter_content(chapter_id, work.id)

    for selection <- [prior, fresh] do
      assert {:error, :creative_material_stale} =
               CreativeMaterialRepo.verify(work.id, [selection])
    end

    assert {:ok, append} =
             ProseCandidate.build(
               %{
                 "mode" => "append",
                 "chapter_id" => chapter_id,
                 "base_hash" => revised.base_hash,
                 "body" => "后续。",
                 "observation_refs" => ["observation:fixture-revised-tail"]
               },
               []
             )

    alternatives =
      for mode <- ["append", "replace_scope"] do
        plan = Map.merge(append, %{"mode" => mode, "body" => "另一个结尾。"})

        {row, action} =
          propose_fixture(
            work.id,
            %{artifact_type: "prose_fragment", payload: plan},
            "edit_then_accept"
          )

        {row, action, plan}
      end

    before = AdoptionRepository.inbox(work.id)

    for {_, action, _} <- alternatives do
      entry =
        Enum.find(
          Enum.filter(before.deliveries, &(&1["delivery_status"] == "TENTATIVE")),
          &(&1["artifact_id"] == action["target_ref"])
        )

      assert Enum.any?(
               entry["available_actions"],
               &(&1["action_id"] == action["action_id"] and
                   &1["action_type"] == action["action_type"])
             )
    end

    assert {:ok, %{"kind" => "prose", "chapter_id" => ^chapter_id}} =
             adopt_fixture(work.id, %{artifact_type: "prose_fragment", payload: append})

    inbox = AdoptionRepository.inbox(work.id)

    for {row, old_click, payload} <- alternatives do
      entry =
        Enum.find(
          Enum.filter(inbox.deliveries, &(&1["delivery_status"] == "TENTATIVE")),
          &(&1["artifact_id"] == old_click["target_ref"])
        )

      assert entry["payload"] == payload

      refute Enum.any?(
               entry["available_actions"],
               &(&1["action_type"] in ["accept", "edit_then_accept"])
             )

      discuss = Enum.find(entry["available_actions"], &(&1["action_type"] == "discuss_candidate"))
      assert discuss["discussion_reason"] == "prose_base_changed"

      assert {:error, :adoption_action_unavailable} =
               AdoptionRepository.decide(work.id, row.session_id, old_click)

      assert {:error, {:adoption_discussion_required, source}} =
               AdoptionRepository.decide(
                 work.id,
                 row.session_id,
                 Map.drop(discuss, ["enabled", "discussion_reason"])
               )

      assert source["chapter_ref"] == "chapter:" <> chapter_id
      assert source["candidate_ref"] == "artifact:" <> old_click["target_ref"]
      refute Map.has_key?(source, "author_edit")
      edit = %{"edited_content" => "她把船票揣好。\r\n\r\n沿岸走了三里。 "}

      assert {:error, {:adoption_discussion_required, edited}} =
               AdoptionRepository.decide(
                 work.id,
                 row.session_id,
                 Map.put(discuss, "payload", edit)
               )

      assert edited == Map.put(source, "author_edit", edit)
    end

    appended = expected <> "\n\n后续。"

    assert {:ok, %{content: ^appended}} =
             ReadingProjectionRepo.chapter_content(chapter_id, work.id)
  end

  test "authoring session log appends canonical messages in session order" do
    {:ok, work} = WorkRepo.create(%{title: "历史测试"})
    session_id = Ecto.UUID.generate()

    assert {:ok, 2} =
             AuthoringSessionLog.append_messages(
               %{
                 work_id: work.id,
                 session_id: session_id,
                 run_id: "run-1",
                 parent_turn_ref: "turn-1"
               },
               [
                 %{role: "user", provenance: "author", blocks: [%{type: "text", text: "你好"}]},
                 %{role: "assistant", provenance: "model", blocks: [%{type: "text", text: "收到"}]}
               ],
               %{status: "completed"}
             )

    msgs = AuthoringSessionLog.fetch_session_messages(work.id, session_id)
    assert Enum.map(msgs, & &1["role"]) == ["user", "assistant"]
    assert AuthoringSessionLog.fetch_segment("run-1").message_count == 2
    assert Enum.map(msgs, & &1.canonical_ref.run_sequence) == [1, 2]

    assert Enum.all?(msgs, fn m ->
             m.canonical_ref.run_id == "run-1" and
               m.canonical_ref.parent_turn_ref == "turn-1" and
               m.canonical_ref.session_id == session_id and
               m.canonical_ref.run_status == "completed"
           end)
  end

  test "material records retain the original tool time within the selected work and sessions" do
    {:ok, work} = WorkRepo.create(%{title: "取材"})
    session = Ecto.UUID.generate()
    run = Ecto.UUID.generate()
    scope = %{work_id: work.id, session_id: session, run_id: run, parent_turn_ref: "turn"}

    assert {:ok, 2} =
             AuthoringSessionLog.append_messages(
               scope,
               [
                 %{role: "user", provenance: "author", blocks: [%{type: "text", text: "看看前文"}]},
                 %{
                   role: "tool",
                   provenance: "tool_result",
                   blocks: [%{type: "observation", call_id: "read"}]
                 }
               ],
               %{status: "completed"}
             )

    row =
      NovelPersistence.Repo.get_by!(NovelPersistence.Schemas.AuthoringSessionMessage,
        run_id: run,
        role: "tool"
      )

    assert %{^session => [record]} = AuthoringSessionLog.fetch_tool_records(work.id, [session])
    assert record.recorded_at == row.inserted_at
    assert Map.delete(record, :recorded_at) == row.message
    assert AuthoringSessionLog.fetch_tool_records(Ecto.UUID.generate(), [session]) == %{}
    assert AuthoringSessionLog.fetch_tool_records(work.id, [Ecto.UUID.generate()]) == %{}
  end

  test "同一作者输入可以采纳一条并舍弃另一条候选" do
    alias NovelPersistence.{InteractionRepo, WorkSessionRepo}

    {:ok, work} = WorkRepo.create(%{title: "同句多决"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)

    {_row_a, a} =
      propose_fixture(work.id, initial_prose_fixture(work.id, "红灯", "每当大潮，渡口挂起红灯笼。"))

    {_row_b, b} =
      propose_fixture(work.id, initial_prose_fixture(work.id, "白灯", "每当大潮，渡口挂起白灯笼。"))

    for entry <-
          Enum.filter(
            AdoptionRepository.inbox(work.id).deliveries,
            &(&1["delivery_status"] == "TENTATIVE")
          ) do
      all_actions = NovelDomain.AuthorActionInput.delivery_actions(entry)
      row = Repo.get!(NovelPersistence.Schemas.Interaction, entry["source_interaction_id"])

      row
      |> Ecto.Changeset.change(
        content:
          Map.put(
            row.content,
            "turn_result",
            Map.put(row.content["turn_result"] || %{}, "available_actions", all_actions)
          )
      )
      |> Repo.update!()
    end

    quote = "红灯这篇采纳，白灯这篇舍弃。"

    {:ok, _} =
      InteractionRepo.record_user_message(%{
        work_id: work.id,
        session_id: session.id,
        turn_id: "same-input",
        text: quote,
        metadata: %{"submission" => %{"kind" => "start"}}
      })

    assert {:ok, %{"action_status" => "adopted"}} =
             AdoptionRepository.apply_dialogue_decision(
               work.id,
               session.id,
               "same-input",
               a["target_ref"],
               {a["source_turn_ref"], nil},
               "accept",
               quote,
               nil
             )

    assert {:ok, %{"action_status" => "discarded"}} =
             AdoptionRepository.apply_dialogue_decision(
               work.id,
               session.id,
               "same-input",
               b["target_ref"],
               {b["source_turn_ref"], nil},
               "discard",
               quote,
               nil
             )

    inbox = AdoptionRepository.inbox(work.id)

    refute Enum.any?(
             Enum.filter(inbox.deliveries, &(&1["delivery_status"] == "TENTATIVE")),
             &(&1["artifact_id"] in [a["target_ref"], b["target_ref"]])
           )

    assert Enum.any?(
             Enum.filter(inbox.deliveries, &(&1["delivery_status"] != "TENTATIVE")),
             &(&1["artifact_id"] == a["target_ref"] and &1["delivery_status"] == "ACCEPTED")
           )

    assert Enum.any?(
             Enum.filter(inbox.deliveries, &(&1["delivery_status"] != "TENTATIVE")),
             &(&1["artifact_id"] == b["target_ref"] and &1["delivery_status"] == "DISCARDED")
           )
  end
end

# The same assertions exercise savepoints on dev and independent physical
# transactions only when a temporary resource was explicitly selected.
defmodule NovelPersistence.AdoptionTransactionTest do
  use ExUnit.Case, async: false

  import Ecto.Query

  import NovelPersistence.DataCase,
    only: [propose_fixture: 2, initial_prose_fixture: 3, prose_approval_fixture: 3]

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelPersistence.{AdoptionRepository, Repo, WorkRepo}

  alias NovelPersistence.Schemas.{
    Chapter,
    ChapterSlot,
    Draft,
    Interaction,
    Scene,
    SceneSlot,
    Volume,
    VolumeSlot,
    WorkSession
  }

  test "a failed decision rolls back the already written prose; competing decisions commit it only once" do
    independent = NovelPersistence.TestDatabaseResource.independent_transactions?()
    owner = Sandbox.start_owner!(Repo, shared: true, sandbox: not independent)
    on_exit(fn -> Sandbox.stop_owner(owner) end)

    {:ok, work} = WorkRepo.create(%{title: "采纳事务合成验收"})
    work_id = work.id
    body = "只写入一次。"

    try do
      {row, action} =
        propose_fixture(work_id, initial_prose_fixture(work_id, "雨夜", body))

      approve = prose_approval_fixture(work_id, row.session_id, action)

      # Real SQLite rejects the interaction update only after verifying the
      # draft is present in that very transaction. No replacement Repo or
      # mocked transaction/receipt is involved.
      Repo.query!("""
      CREATE TEMP TRIGGER reject_candidate_decision
      BEFORE UPDATE OF content ON interactions
      WHEN OLD.id = '#{row.id}'
      BEGIN
        SELECT CASE
          WHEN EXISTS(SELECT 1 FROM drafts WHERE work_id = '#{work_id}' AND json_array_length(document, '$.blocks') = 1 AND json_extract(document, '$.blocks[0].kind') = 'text' AND json_extract(document, '$.blocks[0].text') = '#{body}')
          THEN RAISE(ABORT, 'candidate_decision_rejected_after_effect')
          ELSE RAISE(ABORT, 'expected_prose_effect_missing')
        END;
      END;
      """)

      assert_raise Exqlite.Error, ~r/candidate_decision_rejected_after_effect/, fn ->
        approve.()
      end

      # Read after the business transaction failed, before any fixture cleanup.
      for schema <- [Draft, SceneSlot, ChapterSlot, VolumeSlot, Scene, Chapter, Volume] do
        assert Repo.aggregate(from(x in schema, where: x.work_id == ^work_id), :count) == 0
      end

      assert [%{"artifact_id" => artifact_id}] =
               Enum.filter(
                 AdoptionRepository.inbox(work_id).deliveries,
                 &(&1["delivery_status"] == "TENTATIVE")
               )

      assert artifact_id == action["target_ref"]

      assert Enum.filter(
               AdoptionRepository.inbox(work_id).deliveries,
               &(&1["delivery_status"] != "TENTATIVE")
             ) == []

      assert NovelPersistence.InteractionRepo.committed_adoption_decisions(
               work_id,
               row.session_id,
               [],
               []
             ) == []

      Repo.query!("DROP TRIGGER reject_candidate_decision")

      # Two independent callers submit the same real available action. SQLite
      # serializes them through the existing single-connection Repo.
      tasks =
        for _ <- 1..2 do
          Task.async(fn ->
            receive do
              :decide -> approve.()
            end
          end)
        end

      Enum.each(tasks, &send(&1.pid, :decide))
      receipts = Task.await_many(tasks, 5_000)

      assert Enum.sort(
               for {:ok, %{"action_status" => "adopted", "duplicate" => duplicate}} <- receipts,
                   do: duplicate
             ) ==
               [false, true]

      assert [%Draft{document: document}] =
               Repo.all(from(d in Draft, where: d.work_id == ^work_id))

      assert NovelDomain.ProseDocument.to_text(document) == body

      inbox = AdoptionRepository.inbox(work_id)
      assert Enum.filter(inbox.deliveries, &(&1["delivery_status"] == "TENTATIVE")) == []

      assert [%{"artifact_id" => ^artifact_id, "delivery_status" => "ACCEPTED"}] =
               Enum.filter(inbox.deliveries, &(&1["delivery_status"] != "TENTATIVE"))

      assert [decision] =
               NovelPersistence.InteractionRepo.committed_adoption_decisions(
                 work_id,
                 row.session_id,
                 [],
                 []
               )

      assert decision["artifact_ref"] == "artifact:#{artifact_id}"
      assert decision["delivery_status"] == "ACCEPTED"

      assert NovelPersistence.InteractionRepo.committed_adoption_decisions(
               work_id,
               row.session_id,
               [],
               [decision["artifact_ref"]]
             ) == []
    after
      Repo.query!("DROP TRIGGER IF EXISTS reject_candidate_decision")

      if independent do
        Repo.delete_all(from(i in Interaction, where: i.workspace_id == ^work_id))

        for schema <- [
              Draft,
              SceneSlot,
              ChapterSlot,
              VolumeSlot,
              Scene,
              Chapter,
              Volume,
              WorkSession
            ] do
          Repo.delete_all(from(x in schema, where: x.work_id == ^work_id))
        end

        Repo.delete!(work)
      end
    end
  end
end
