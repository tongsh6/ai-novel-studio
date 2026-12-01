defmodule NovelApplication.B29CharacterProfileObservedDispatchTest do
  use ExUnit.Case, async: false

  import NovelApplication.TestAgenticLoopFixtures,
    only: [judgment_response: 2, judgment_call: 2, judgment_input: 1]

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution

  alias NovelApplication.{
    ExplorationService,
    JudgmentProtocol,
    PendingArtifactWorkflow,
    WorkService
  }

  alias NovelDomain.DialogueContext
  alias NovelPersistence.{AdoptionRepository, Repo}
  alias NovelPersistence.Schemas.Character

  setup do
    :ok = Sandbox.checkout(Repo)
    {:ok, work} = WorkService.create(%{"title" => "角色求证派发"})

    character =
      Repo.insert!(%Character{
        work_id: work.id,
        name: "林澈",
        aliases: ["老林"],
        role: "调查员",
        summary: "作者确认的基线",
        narrative_role: "ENSEMBLE_POV",
        status: "ACCEPTED"
      })

    ref = "character:#{character.id}"
    {:ok, fact} = AdoptionRepository.character_profile_context(work.id, ref)
    %{work: work, character: character, ref: ref, fact: fact}
  end

  @tag :scope_archive
  test "实际派发拒绝猜中的未读角色与仅目录观察", ctx do
    assert {:error, {:character_profile_invalid, :not_observed}} = dispatch(ctx, nil)
    assert {:ok, directory} = ExplorationService.run(ctx.work.id, "archive_read", "characters")

    assert {:error, {:character_profile_invalid, :not_observed}} =
             dispatch(ctx, canonical_observation(directory))
  end

  @tag :scope_archive
  test "协议后作者改写基线，派发不能悄悄采用重新读取的新指纹", ctx do
    observed = source_observation(ctx)
    ctx.character |> Ecto.Changeset.change(summary: "作者刚写入的新事实") |> Repo.update!()
    {:ok, latest} = AdoptionRepository.character_profile_context(ctx.work.id, ctx.ref)
    refute latest.base_fingerprint == ctx.fact.base_fingerprint

    assert {:error, {:character_profile_invalid, :stale_base}} = dispatch(ctx, observed)
    assert Repo.get!(Character, ctx.character.id).narrative_role == "ENSEMBLE_POV"
  end

  @tag :scope_archive
  test "实际派发只用同一次详情观察基线生成候选，零模型调用且未采纳零作品写入", ctx do
    previous =
      Repo.insert!(%Character{
        work_id: ctx.work.id,
        name: "顾青",
        narrative_role: "PROTAGONIST",
        status: "ACCEPTED"
      })

    assert {:ok, result} =
             dispatch(ctx, source_observation(ctx),
               author_text: "把林澈定为唯一主角，替换原主角",
               exclusive_protagonist: true
             )

    assert result.provider_call_count == 0
    assert [pending] = result.turn_result.adoption_state.pending
    assert pending.payload.base_fingerprint == ctx.fact.base_fingerprint
    assert pending.payload.character_ref == ctx.ref
    assert pending.adoption_status == NovelDomain.AdoptionStatus.initial()
    assert pending.payload.effects == ["character_field_update"]

    assert pending.payload.adoption_effect == %{
             mode: "character_field_update",
             character_ref: ctx.ref
           }

    assert pending.payload.other_character_changes == []

    assert Enum.map(pending.payload.suggested_other_character_changes, & &1.character_ref) ==
             ["character:#{previous.id}"]

    assert [item] = pending.payload.items
    assert item.rationale == nil
    assert item.body =~ "叙事身份：群像视角 → 主角"
    assert item.body =~ "候选尚未采纳，角色档案尚未修改。"
    assert item.body =~ "其它角色（需作者逐项裁决"
    assert item.body =~ "顾青（当前：主角）；未自动修改"
    refute item.body =~ "character:"
    refute item.body =~ "narrative_role"
    refute item.body =~ "PROTAGONIST"
    assert pending.payload.title =~ "林澈"
    assert Repo.get!(Character, previous.id).narrative_role == "PROTAGONIST"

    assert pending.payload.changes == [
             %{field: "narrative_role", old: "ENSEMBLE_POV", new: "PROTAGONIST"}
           ]

    assert Repo.get!(Character, ctx.character.id).narrative_role == "ENSEMBLE_POV"
  end

  test "同名对象只绑定已读详情的精确 ref；缺 ref 不再按作者名字猜测", ctx do
    duplicate =
      Repo.insert!(%Character{
        work_id: ctx.work.id,
        name: "林澈",
        aliases: ["小林"],
        narrative_role: "MINOR",
        status: "ACCEPTED"
      })

    duplicate_ref = "character:#{duplicate.id}"
    observed = source_observation(ctx)

    assert {:error, {:character_profile_invalid, :not_observed}} =
             dispatch(ctx, observed, character_ref: duplicate_ref)

    assert {:error, {:character_profile_invalid, :target_missing}} =
             dispatch(ctx, observed, character_ref: nil)

    assert {:error, {:character_profile_invalid, :target_missing}} =
             dispatch(ctx, observed, character_ref: "character:#{Ecto.UUID.generate()}")

    query = Jason.encode!(%{facet: "characters", ref: duplicate_ref, offset: 0})
    assert {:ok, detail} = ExplorationService.run(ctx.work.id, "archive_read", query)

    assert {:ok, result} =
             dispatch(ctx, canonical_observation(detail),
               character_ref: duplicate_ref,
               author_text: "把小林改为配角",
               narrative_role: "SUPPORTING"
             )

    [pending] = result.turn_result.adoption_state.pending
    assert pending.payload.character_ref == duplicate_ref

    assert pending.payload.changes == [
             %{field: "narrative_role", old: "MINOR", new: "SUPPORTING"}
           ]
  end

  test "已读同值修订仍是普通说明且每次留下实际裁决 trace，零候选零作品写入", ctx do
    ctx.character |> Ecto.Changeset.change(narrative_role: "PROTAGONIST") |> Repo.update!()
    {:ok, current} = AdoptionRepository.character_profile_context(ctx.work.id, ctx.ref)
    ctx = %{ctx | fact: current}
    parent = self()

    persist = fn _work, attrs ->
      send(parent, {:trace, attrs})
      :ok
    end

    for _attempt <- 1..2 do
      assert {:ok, result} = dispatch(ctx, source_observation(ctx), trace_persister: persist)
      assert result.provider_call_count == 0
      assert result.artifact_refs == []
      refute Map.get(result.turn_result, :adoption_state)
      assert result.turn_result.frame_summary.frame_type == :reply_only
      assert result.turn_result.available_actions == []
      assert result.turn_result.assistant_message.text == "按已读档案提出叙事身份候选。"
      assert [card] = result.turn_result.ui_cards
      assert card.card_type == "result_card"
      assert card.title == "系统核对结果"
      assert card.body =~ "林澈（别名：老林；身份：调查员；当前：主角）"
      assert card.body =~ "本次无需修改"
      refute card.body =~ "PROTAGONIST"
      assert result.turn_result.truthfulness.production_write_performed == false
      trace_ref = result.turn_result.orchestrator_decision.decision_trace_ref
      assert_receive {:trace, attrs}
      assert attrs.trace_id == trace_ref
      assert to_string(attrs.decision_type) == "character_profile_revision"
    end

    assert Repo.get!(Character, ctx.character.id).narrative_role == "PROTAGONIST"
  end

  test "派发只消费结构化角色目标，否定原话不反向扩大授权，缺失/冲突拒绝", ctx do
    observed = source_observation(ctx)
    author_text = "别把林澈改成主角，只调整为配角，不替换任何原主角。"

    assert {:ok, result} =
             dispatch(ctx, observed,
               author_text: author_text,
               narrative_role: "SUPPORTING",
               exclusive_protagonist: false
             )

    assert [pending] = result.turn_result.adoption_state.pending

    assert [%{field: "narrative_role", old: "ENSEMBLE_POV", new: "SUPPORTING"}] =
             pending.payload.changes

    assert pending.payload.suggested_other_character_changes == []
    assert pending.payload.other_character_changes == []

    for opts <- [
          [narrative_role: nil],
          [exclusive_protagonist: nil],
          [narrative_role: "SUPPORTING", exclusive_protagonist: true]
        ] do
      assert {:error, {:character_profile_invalid, :invalid_character_role}} =
               dispatch(ctx, observed, opts)
    end

    assert Repo.get!(Character, ctx.character.id).narrative_role == "ENSEMBLE_POV"
  end

  test "判断接收在作者可辨认性缺失时拒绝，隐藏身份和摘要不能代替可见区别", ctx do
    duplicate_role(ctx)
    observed = source_observation(ctx)

    judgment = %{
      action: "execute",
      capability: "revise_character_profile",
      character_ref: ctx.ref,
      author_input: "把老林设为主角",
      narrative_role: "PROTAGONIST",
      exclusive_protagonist: false
    }

    assert {:error, {:character_profile_invalid, :display_identity_ambiguous}} =
             NovelApplication.CharacterProfile.bind_judgment(judgment, ctx.work.id, [observed])

    assert {:error, {:character_profile_invalid, :display_identity_ambiguous}} =
             dispatch(ctx, observed)

    assert Repo.get!(Character, ctx.character.id).narrative_role == "ENSEMBLE_POV"
  end

  test "JP 的未决显示歧义不能被普通回复、无关执行或再次无效执行当作已解决", ctx do
    duplicate_role(ctx)

    input =
      role_judgment_input(ctx, [source_observation(ctx)])
      |> Map.update!(:options, fn opts ->
        Keyword.update!(opts, :plan_run, fn run ->
          put_in(run.authority_scope.allowed_tools, [
            "revise_character_profile",
            "character_design"
          ])
        end)
      end)

    initial = role_decision(ctx.ref, "role-initial")

    unrelated = %{
      id: "role-unrelated",
      name: "character_design",
      arguments: %{
        items: [
          %{item_id: "unrelated", title: "另一个角色", body: "不相关的角色。", narrative_role: "SUPPORTING"}
        ]
      }
    }

    for {text, calls} <- [
          {"已经处理好了。", []},
          {"", [unrelated]},
          {"根据已读档案提出角色修订。", [role_decision(ctx.ref, "role-invalid-again")]}
        ] do
      provider =
        role_execution([
          role_response("根据已读档案提出角色修订。", [initial], "first"),
          role_response(text, calls, "second")
        ])

      assert {:error,
              {:judgment_protocol_violation,
               {:character_profile_invalid, :display_identity_ambiguous}}, state} =
               NovelApplication.JudgmentProtocol.request_judgment(provider, %{}, input)

      assert state.provider_call_count == 2

      assert Enum.any?(state.judgment_transcript.messages, fn message ->
               Enum.any?(message.blocks, fn block ->
                 block[:type] == "validation_result" and block[:call_id] == "role-initial" and
                   block[:status] == "failed"
               end)
             end)
    end

    assert Repo.get!(Character, ctx.character.id).narrative_role == "ENSEMBLE_POV"
  end

  test "不可辨认角色不能用同可见标签的不同目标选项伪装已澄清", ctx do
    other = duplicate_role(ctx)
    input = role_judgment_input(ctx, [source_observation(ctx)])

    # 空白标签属于既有非空 schema；其它反例补可见投影的选择唯一性。
    for {labels, reason} <- [
          {["林澈", "林澈"], :question_option_labels_invalid},
          {["  林澈 ", "林澈"], :question_option_labels_invalid},
          {["林澈\t调查员", "林澈 调查员"], :question_option_labels_invalid},
          {["林澈\r\n调查员", "林澈 调查员"], :question_option_labels_invalid},
          {[" \t\r\n\f "], :invalid_tool_arguments}
        ] do
      options =
        Enum.zip_with([ctx.ref, "character:#{other.id}"], labels, &%{value: &1, label: &2})

      ask = %{
        id: "role-ambiguous-choice",
        name: "ask_author",
        arguments: %{
          question: "哪位林澈需要修订？",
          options: options
        }
      }

      provider =
        role_execution([
          role_response("根据已读档案提出角色修订。", [role_decision(ctx.ref, "role-initial")], "first"),
          role_response("", [ask], "second")
        ])

      assert {:error, {:judgment_protocol_violation, ^reason}, state} =
               NovelApplication.JudgmentProtocol.request_judgment(provider, %{}, input)

      assert state.provider_call_count == 2

      assert Enum.any?(state.judgment_transcript.messages, fn message ->
               Enum.any?(message.blocks, fn block ->
                 block[:type] == "validation_result" and block[:status] == "failed" and
                   block[:call_id] == "role-ambiguous-choice" and
                   block[:reason_code] == Atom.to_string(reason)
               end)
             end)
    end

    assert Repo.get!(Character, ctx.character.id).narrative_role == "ENSEMBLE_POV"
  end

  test "同标签首答纠错后才交付可区分选项，question和label原字节保持", ctx do
    input = role_judgment_input(ctx, [source_observation(ctx)])
    question = "  先补充身份信息，还是暂缓本次修订？\n"
    bad_options = [%{value: "clarify", label: "继续"}, %{value: "pause", label: "继续"}]
    options = [%{value: "clarify", label: "  补充身份说明\n"}, %{value: "pause", label: " 暂缓修订\t"}]

    bad = %{
      id: "role-ambiguous-choice",
      name: "ask_author",
      arguments: %{question: question, options: bad_options}
    }

    good = %{
      id: "role-clear-choice",
      name: "ask_author",
      arguments: %{question: question, options: options}
    }

    provider =
      role_execution([
        role_response("", [bad], "labels-first"),
        role_response("", [good], "labels-second")
      ])

    assert {:ok, judgment} =
             NovelApplication.JudgmentProtocol.request_judgment(provider, %{}, input)

    assert judgment.provider_call_count == 2
    assert judgment.question == question
    assert judgment.options == options
    assert judgment.narrative_source.provider_call_ref == "pcall-role-observed-2"

    result =
      NovelApplication.AuthorQuestion.attach(
        %{turn_id: "role-choice-turn"},
        judgment,
        input.options[:plan_run]
      )

    assert result.author_question.options == options

    assert Enum.map(Enum.take(result.available_actions, 2), &{&1.candidate_ref, &1.label}) ==
             [{"clarify", "  补充身份说明\n"}, {"pause", " 暂缓修订\t"}]
  end

  test "JP 真实 ask_author 才能把不可辨认角色交给作者决定，保留原失败回执", ctx do
    duplicate_role(ctx)
    question = "两份林澈档案的姓名、别名和身份相同，请先补充能区分他们的信息。"
    ask = %{id: "role-ask", name: "ask_author", arguments: %{question: question, options: []}}

    provider =
      role_execution([
        role_response("根据已读档案提出角色修订。", [role_decision(ctx.ref, "role-initial")], "first"),
        role_response("", [ask], "second")
      ])

    assert {:ok, judgment} =
             NovelApplication.JudgmentProtocol.request_judgment(
               provider,
               %{},
               role_judgment_input(ctx, [source_observation(ctx)])
             )

    assert judgment.action == "await_author"
    assert judgment.question == question
    assert judgment.narrative == question
    assert judgment.provider_call_count == 2
    refute Map.has_key?(judgment, :character_observation)

    assert Enum.any?(judgment.transcript.messages, fn message ->
             Enum.any?(
               message.blocks,
               &(&1[:call_id] == "role-initial" and &1[:status] == "failed")
             )
           end)
  end

  test "JP 可接受重新绑定到作者指明且已读、可辨认的实际角色", ctx do
    duplicate_role(ctx)

    intended =
      Repo.insert!(%Character{
        work_id: ctx.work.id,
        name: "林澈",
        aliases: ["老林"],
        role: "调查主管",
        summary: "作者明确指定的主管",
        narrative_role: "SUPPORTING",
        status: "ACCEPTED"
      })

    ref = "character:#{intended.id}"
    {:ok, fact} = AdoptionRepository.character_profile_context(ctx.work.id, ref)
    intended_ctx = %{ctx | character: intended, ref: ref, fact: fact}

    input =
      role_judgment_input(
        ctx,
        [source_observation(ctx), source_observation(intended_ctx)],
        "把调查主管老林设为主角"
      )

    provider =
      role_execution([
        role_response("根据已读档案提出角色修订。", [role_decision(ctx.ref, "role-initial")], "first"),
        role_response("根据已读档案提出角色修订。", [role_decision(ref, "role-corrected")], "second")
      ])

    assert {:ok, judgment} =
             NovelApplication.JudgmentProtocol.request_judgment(provider, %{}, input)

    assert judgment.action == "execute"
    assert judgment.capability == "revise_character_profile"
    assert judgment.character_ref == ref
    assert judgment.character_observation.coverage["ref"] == ref
    assert judgment.provider_call_count == 2
    assert Repo.get!(Character, intended.id).narrative_role == "SUPPORTING"
    assert Repo.get!(Character, ctx.character.id).narrative_role == "ENSEMBLE_POV"
  end

  test "B29 CP1：同名歧义不猜 → 纠错为 ask_author；设计新主角仍走 character_design" do
    author = "有两个沈砚，一个是查账人老沈，一个是学徒小沈。把沈砚指定为主角。"

    prompt_input =
      judgment_input(capabilities: ["revise_character_profile", "character_design"])
      |> Map.put(:author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               role_execution([
                 judgment_response("绑定", [
                   judgment_call("judgment_decision", %{
                     "action" => "execute",
                     "capability" => "revise_character_profile",
                     "character_ref" => nil,
                     "narrative_role" => "PROTAGONIST",
                     "exclusive_protagonist" => false,
                     "dialogue_goal" => author
                   })
                 ]),
                 judgment_response("", [
                   judgment_call("ask_author", %{
                     "question" => "你指的是哪个沈砚？",
                     "options" => [
                       %{
                         "label" => "老沈（查账人）",
                         "value" => "老沈（查账人）"
                       },
                       %{
                         "label" => "小沈（学徒）",
                         "value" => "小沈（学徒）"
                       }
                     ]
                   })
                 ])
               ]),
               %{},
               prompt_input
             )

    assert judgment.action == "await_author"
    assert judgment.question == "你指的是哪个沈砚？"

    # 设计新主角：不是已有角色修订意图，仍走 character_design
    design_author = "帮我设计一个新主角"

    design_input =
      judgment_input(capabilities: ["revise_character_profile", "character_design"])
      |> Map.put(:author_text, design_author)
      |> Map.update!(:options, fn opts ->
        Keyword.update!(opts, :plan_run, fn run ->
          put_in(run.authority_scope.allowed_tools, ["judgment", "character_design"])
        end)
      end)

    assert {:ok, design} =
             JudgmentProtocol.request_judgment(
               role_execution([
                 judgment_response("", [
                   judgment_call("character_design", %{
                     items: [
                       %{
                         item_id: "new-main",
                         title: "新主角",
                         body: "新角色档案。",
                         narrative_role: "PROTAGONIST"
                       }
                     ]
                   })
                 ])
               ]),
               %{},
               design_input
             )

    assert design.action == "submit_candidate"
    assert design.capability == "character_design"
  end

  defp duplicate_role(ctx) do
    Repo.insert!(%Character{
      work_id: ctx.work.id,
      name: ctx.character.name,
      aliases: ctx.character.aliases,
      role: ctx.character.role,
      narrative_role: ctx.character.narrative_role,
      status: "ACCEPTED",
      summary: "另一份隐藏摘要，不能当成可见区分"
    })
  end

  defp role_judgment_input(ctx, observations, author_text \\ "把老林设为主角") do
    {:ok, run} =
      NovelDomain.AgentRun.new(%{
        run_id: "run-role-display",
        work_id: ctx.work.id,
        workspace_id: ctx.work.id,
        session_id: "session-role-display",
        parent_turn_ref: "role-author-turn",
        origin_frame_ref: "frame-role-display",
        profile_ref: "judgment_plan_v1",
        goal: %{text: author_text, version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["revise_character_profile"]}
      })

    input = %{
      author_text: author_text,
      source_input_ref: "role-author-turn",
      scope: %{
        work_id: ctx.work.id,
        facts: %{work: %{ref: "work:#{ctx.work.id}", work_id: ctx.work.id, title: "角色可辨认性"}},
        context: %{},
        coverage: %{}
      },
      supplied_context_refs: ["work:#{ctx.work.id}"],
      options: [plan_run: run, capabilities: ["revise_character_profile", "character_design"]]
    }

    {:ok, transcript} = NovelApplication.JudgmentProtocol.transcript_for_production(input)

    transcript =
      Enum.reduce(Enum.with_index(observations), transcript, fn {observation, index}, acc ->
        call_id = "role-read-#{index}"

        call =
          NovelCommon.RequestIR.tool_call_block(
            "judgment_decision",
            %{
              action: "explore",
              dialogue_goal: "读取角色档案",
              author_reasoning: "核对角色身份。",
              explore_request: %{tool: "archive_read", query: "characters"}
            },
            call_id
          )

        acc
        |> NovelApplication.AuthoringTranscript.append_assistant("", [call])
        |> NovelApplication.AuthoringTranscript.append_observation(call_id, observation)
      end)

    Map.put(input, :transcript, transcript)
  end

  defp role_decision(ref, id) do
    %{
      id: id,
      name: "judgment_decision",
      arguments: %{
        action: "execute",
        capability: "revise_character_profile",
        character_ref: ref,
        dialogue_goal: "指定老林为主角",
        narrative_role: "PROTAGONIST",
        exclusive_protagonist: false
      }
    }
  end

  defp role_response(text, calls, ref) do
    %{
      content: text,
      tool_calls: calls,
      provider_output: %NovelCommon.Contracts.ProviderOutput{
        provider_run_ref: "run-role-#{ref}",
        provider_call_ref: "call-role-#{ref}",
        status: :ok,
        content: %{text: text, tool_calls: calls}
      }
    }
  end

  defp role_execution(responses) do
    key = make_ref()
    Process.put(key, {responses, 0})

    %Execution{
      result_fn: fn _request ->
        {[response | rest], previous} = Process.get(key)
        sequence = previous + 1
        Process.put(key, {rest, sequence})

        case response do
          {:error, _reason} = error ->
            error

          response ->
            refs = %{
              provider_call_ref: "pcall-role-observed-#{sequence}",
              provider_run_ref: "prun-role-observed-#{sequence}"
            }

            response =
              response
              |> Map.merge(refs)
              |> Map.update!(:provider_output, &Map.merge(&1, refs))

            {:ok, response}
        end
      end
    }
  end

  defp dispatch(ctx, observation, opts \\ []) do
    {:ok, run} =
      NovelDomain.AgentRun.new(%{
        run_id: "run-observed-role",
        run_mode: :bounded,
        profile_ref: "judgment_loop_v1",
        origin_frame_ref: "frame-observed-role",
        status: :running,
        phase: :executing,
        workspace_id: ctx.work.id,
        work_id: ctx.work.id,
        session_id: "session-observed-role",
        parent_turn_ref: "turn-observed-role",
        goal: %{text: Keyword.get(opts, :author_text, "把林澈改为主角"), version: 1},
        budget: %{
          max_steps: 5,
          max_tool_calls: 2,
          max_provider_calls: 2,
          max_replans: 1,
          max_pending_artifacts: 3
        },
        consumed_budget: %{
          steps: 0,
          execution_steps: 0,
          tool_calls: 0,
          provider_calls: 0,
          replans: 0
        },
        authority_scope: %{production_write: false, allowed_tools: ["judgment"]}
      })

    judgment = %{
      action: "execute",
      capability: "revise_character_profile",
      character_ref: Keyword.get(opts, :character_ref, ctx.ref),
      narrative_role: Keyword.get(opts, :narrative_role, "PROTAGONIST"),
      exclusive_protagonist: Keyword.get(opts, :exclusive_protagonist, false),
      dialogue_goal: run.goal.text,
      narrative: "按已读档案提出叙事身份候选。",
      reason: "character_profile_revision",
      frame_type: "execution_candidate",
      candidate_directions: [],
      options: [],
      question: nil,
      reason_codes: [],
      pending_artifact_ref: nil,
      adopted_content_ref: nil,
      character_observation: observation
    }

    input = %{
      trace_persister: Keyword.get(opts, :trace_persister, fn _work, _attrs -> :ok end)
    }

    context = %DialogueContext{work_id: ctx.work.id, interaction_state: %{}}
    provider = %Execution{result_fn: fn _ -> flunk("角色字段候选不得调用模型") end}
    PendingArtifactWorkflow.run(judgment, input, run, context, provider)
  end

  # 独立使用持久读端口取得的已读事实；不从被测派发或新 reader 反推预期。
  defp source_observation(ctx) do
    %{
      tool: "archive_read",
      query: Jason.encode!(%{facet: "characters", ref: ctx.ref, offset: 0}),
      outcome: :observed,
      summary: ctx.fact.summary,
      refs: [ctx.ref],
      versions: %{ctx.ref => ctx.fact.base_fingerprint},
      facts: %{character: Map.delete(ctx.fact, :summary)},
      coverage: %{
        kind: "detail",
        facet: "characters",
        work_id: ctx.work.id,
        ref: ctx.ref,
        complete_fields: [
          "character_ref",
          "name",
          "aliases",
          "role",
          "narrative_role",
          "status",
          "updated_at",
          "base_fingerprint"
        ],
        summary: %{
          offset: 0,
          returned_graphemes: String.length(ctx.fact.summary),
          total_graphemes: String.length(ctx.fact.summary),
          offset_unit: "unicode_grapheme"
        }
      },
      omissions: [],
      next_offset: nil
    }
    |> canonical_observation()
  end

  defp canonical_observation(raw) do
    %{messages: [%{blocks: [leaf]}]} =
      NovelApplication.JudgmentProtocol.observation_transcript(
        %{messages: [], observation_refs: []},
        %{tool_call_id: "observed-role-read"},
        raw
      )

    leaf
  end
end
