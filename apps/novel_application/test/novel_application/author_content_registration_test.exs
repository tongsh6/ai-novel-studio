defmodule NovelApplication.AuthorContentRegistrationTest do
  use ExUnit.Case, async: false

  import NovelApplication.TestAgenticLoopFixtures,
    only: [drive_judgment: 3, drive_judgment: 4, drive_judgment_result: 3]

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.ArtifactAssembler
  alias NovelApplication.AuthorContentRegistration
  alias NovelApplication.AuthoringTranscript
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.JudgmentProtocol
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TestAuthoringSessionFixtures
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.Projection
  alias NovelDomain.AgentRun
  alias NovelDomain.DialogueContext
  alias NovelPersistence.{InteractionLifecycle, Repo, WorkRepo, WorkSessionRepo, WorkspaceContext}

  setup do
    :ok = Sandbox.checkout(Repo)
  end

  test "待采纳和已采纳来源阻止重复物化，放弃后允许重新提出" do
    item = %{provider_call_ref: "author_input:source-1", body: "原文"}

    pending = %{
      artifact_id: "a1",
      source_tool_result_ref: "author_input:source-1",
      payload: %{items: [item]}
    }

    context = %DialogueContext{
      work_id: "w",
      interaction_state: %{pending_adoptions: [pending]}
    }

    assert AuthorContentRegistration.materialized_source?(context, "source-1")
    resolved = %{artifact_id: "a1", adoption_status: "ACCEPTED", payload: %{items: [item]}}
    context = %{context | interaction_state: %{resolved_adoptions: [resolved]}}
    assert AuthorContentRegistration.materialized_source?(context, "source-1")

    context = %{
      context
      | interaction_state: %{resolved_adoptions: [%{resolved | adoption_status: "DISCARDED"}]}
    }

    refute AuthorContentRegistration.materialized_source?(context, "source-1")
  end

  @tag :r08_author_sources
  test "R08 来源目录名单不能把未供应的作者原文升级为可登记证据" do
    source_ref = "r08-unread-author-input"

    input = TestAgenticLoopFixtures.judgment_input(author_content_sources: [source_ref])

    execution =
      registration_execution(source_ref,
        dialogue_goal: "登记指定的作者原文",
        narrative: "形成待采纳候选。"
      )

    assert {:error, {:author_content_registration_invalid, :source_not_available}, _state} =
             JudgmentProtocol.request_judgment(execution, %{}, input)
  end

  test "已选择登记的真实寻源保持操作约束，禁止生成回退；普通读取不增加创作门槛" do
    input = registration_seek_input()
    ordinary = registration_read_call(false)
    selected = registration_read_call(true)

    for {call, constrained?} <- [{ordinary, false}, {selected, true}] do
      assert {:ok, read} = request_once(input, "", [call])
      assert read.action == "explore"
      transcript = close_registration_read(read, input)
      input_with_read = Map.put(input, :transcript, transcript)
      parent = self()

      result =
        request_once(input_with_read, "", [world_creation_call()], fn request ->
          send(parent, {:source_seek_request, request})
        end)

      assert_receive {:source_seek_request, request}
      tools = Enum.map(request.tools, & &1.name)

      if constrained? do
        refute "world_building" in tools
        assert "register_author_content" in tools
        assert "judgment_decision" in tools
        assert "ask_author" in tools

        assert {:error, {:author_content_registration_invalid, :operation_conflict}, _} =
                 result

        assert %{
                 goal_version: 1,
                 source_input_ref: "seek-author-turn",
                 initiated_by_call_ref: "seek-read",
                 cause: "exploration"
               } =
                 AuthorContentRegistration.source_resolution(request)

        assert_registration_resolution_wire(request)

        assert {:ok, reply} =
                 request_once(input_with_read, "正文有相关资料，但原作者消息尚未找到。", [])

        assert reply.action == "reply"

        assert {:error, {:author_content_registration_invalid, :operation_conflict}, _} =
                 request_once(input_with_read, "", [
                   TestAgenticLoopFixtures.judgment_call("judgment_decision", %{
                     action: "execute",
                     capability: "revise_adopted_content",
                     dialogue_goal: "改写已有设定。",
                     adopted_content_ref: "unrelated"
                   })
                 ])

        assert {:ok, continued} =
                 request_once(input_with_read, "", [registration_read_call(false)])

        assert continued.action == "explore"
      else
        assert "world_building" in tools
        assert {:ok, %{action: "submit_candidate"}} = result
      end
    end
  end

  test "已选择登记但来源被拒，纠错不得切换为创作；新作者目标不继承旧操作约束" do
    input = registration_seek_input()
    parent = self()

    invalid =
      TestAgenticLoopFixtures.judgment_call("register_author_content", %{
        author_content_source_ref: "unavailable-original",
        dialogue_goal: "登记之前的真实原文"
      })

    execution = %Execution{
      result_fn: fn request ->
        send(parent, {:registration_attempt, request})

        calls =
          if Enum.any?(request.messages, fn message ->
               Enum.any?(
                 message.blocks,
                 &(&1.type == "validation_result" and
                     Map.get(&1, :reason_code) == "source_not_available")
               )
             end), do: [world_creation_call()], else: [invalid]

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           if(calls == [invalid], do: "尝试登记原资料。", else: ""),
           calls,
           TestAgenticLoopFixtures.unique_provider_call_id("seek-retry")
         )}
      end
    }

    assert {:error, {:author_content_registration_invalid, :operation_conflict}, _} =
             JudgmentProtocol.request_judgment(execution, %{}, input)

    assert_receive {:registration_attempt, first}
    assert "world_building" in Enum.map(first.tools, & &1.name)
    assert_receive {:registration_attempt, correction}
    refute "world_building" in Enum.map(correction.tools, & &1.name)
    assert %{cause: "source_rejected"} = AuthorContentRegistration.source_resolution(correction)

    assert {:ok, read} = request_once(input, "", [registration_read_call(true)])
    transcript = close_registration_read(read, input)
    {:ok, request} = AuthoringTranscript.to_request_ir(transcript)
    assert %{goal_version: 1} = AuthorContentRegistration.source_resolution(request)

    run = input.options[:plan_run]
    next_goal = %{text: "现在设计一条新的世界规则。", version: 2, source_ref: "seek-author-next"}
    next_run = %{run | goal: next_goal}

    next_input =
      input
      |> Map.merge(%{
        author_text: next_goal.text,
        source_input_ref: next_goal.source_ref,
        transcript: transcript
      })
      |> Map.update!(:options, &Keyword.put(&1, :plan_run, next_run))

    assert {:ok, %{action: "submit_candidate"}} =
             request_once(next_input, "", [world_creation_call()], fn request ->
               assert is_nil(AuthorContentRegistration.source_resolution(request))
               assert "world_building" in Enum.map(request.tools, & &1.name)
             end)
  end

  test "寻源约束只绑定真实当前目标的已闭合读取，不信任孤立标记或伪造范围" do
    input = registration_seek_input()
    assert {:ok, read} = request_once(input, "", [registration_read_call(true)])
    assert {:ok, open} = AuthoringTranscript.to_request_ir(read.transcript)
    assert is_nil(AuthorContentRegistration.source_resolution(open))

    transcript = close_registration_read(read, input)
    assert {:ok, request} = AuthoringTranscript.to_request_ir(transcript)

    assert %{goal_version: 1, source_input_ref: "seek-author-turn"} =
             AuthorContentRegistration.source_resolution(request)

    # A different run or goal must not inherit a prior operation selection,
    # even if the old transcript still contains the real read.
    assert is_nil(
             AuthorContentRegistration.source_resolution(%{
               request
               | run: Map.put(request.run, :run_id, "foreign-run")
             })
           )

    assert is_nil(
             AuthorContentRegistration.source_resolution(%{
               request
               | run: put_in(request.run, [:goal, "version"], 2)
             })
           )

    foreign_receipt =
      Enum.map(request.messages, fn message ->
        if message.role == "tool",
          do: put_in(message, [:canonical_ref, :session_id], "other-session"),
          else: message
      end)

    assert is_nil(
             AuthorContentRegistration.source_resolution(%{request | messages: foreign_receipt})
           )

    wrong_read =
      Enum.map(request.messages, fn message ->
        if message.role == "tool" do
          Map.update!(message, :blocks, fn blocks ->
            Enum.map(blocks, fn block ->
              if block.type == "observation",
                do: put_in(block, [:content, "tool"], "chapter_read"),
                else: block
            end)
          end)
        else
          message
        end
      end)

    assert is_nil(AuthorContentRegistration.source_resolution(%{request | messages: wrong_read}))

    restored =
      transcript
      |> NovelApplication.AuthoringCheckpoint.checkpoint()
      |> Jason.encode!()
      |> Jason.decode!()

    assert {:ok, recovered} = AuthoringTranscript.restore(restored)
    assert {:ok, recovered_request} = AuthoringTranscript.to_request_ir(recovered)

    assert AuthorContentRegistration.source_resolution(recovered_request) ==
             AuthorContentRegistration.source_resolution(request)

    # A real empty lookup does not resolve the source obligation.
    empty_call =
      put_in(registration_read_call(true), [:arguments, :explore_request, :query], "没有的资料")

    assert {:ok, empty_read} = request_once(input, "", [empty_call])
    empty_transcript = close_registration_read(empty_read, input)
    assert {:ok, empty_request} = AuthoringTranscript.to_request_ir(empty_transcript)
    assert %{cause: "exploration"} = AuthorContentRegistration.source_resolution(empty_request)
  end

  test "寻源期间完整作者来源仍可逐字登记，正文ref没有作者来源资格" do
    input = registration_seek_input()
    original = "完整作者资料：谷中物资按原账核对。"
    run = input.options[:plan_run]
    original_ref = "actual-original"
    earlier_goal = %{text: original, version: 1, source_ref: original_ref}

    earlier =
      input
      |> Map.merge(%{author_text: original, source_input_ref: original_ref})
      |> Map.update!(:options, &Keyword.put(&1, :plan_run, %{run | goal: earlier_goal}))

    assert {:ok, prior} = request_once(earlier, "已收到资料。", [])
    current_goal = %{run.goal | version: 2}

    seeking =
      input
      |> Map.put(:transcript, prior.transcript)
      |> Map.update!(:options, &Keyword.put(&1, :plan_run, %{run | goal: current_goal}))

    assert {:ok, read} = request_once(seeking, "", [registration_read_call(true)])
    transcript = close_registration_read(read, seeking)
    assert {:ok, request} = AuthoringTranscript.to_request_ir(transcript)
    [page] = RequestIR.usable_observations(request)
    [chapter_ref] = page.source_refs
    assert %{goal_version: 2} = AuthorContentRegistration.source_resolution(request)

    assert {:error, {:author_content_registration_invalid, :source_not_available}} =
             AuthorContentRegistration.bind_judgment(registration(chapter_ref), request)

    call =
      TestAgenticLoopFixtures.judgment_call("register_author_content", %{
        author_content_source_ref: original_ref,
        dialogue_goal: "登记此前完整作者资料"
      })

    assert {:ok, bound} =
             request_once(
               Map.put(seeking, :transcript, transcript),
               "已找到原资料，形成待采纳候选。",
               [call],
               &assert_registration_resolution_wire/1
             )

    assert bound.action == "author_content_registration"
    assert bound.author_content_source == %{ref: original_ref, source_hash: sha256(original)}

    assert {:ok, ^original_ref, ^original} =
             AuthorContentRegistration.source_text(
               bound.author_content_source,
               original_ref,
               original
             )
  end

  test "只有明确登记操作绑定来源；缺失和未供应来源保持失败" do
    request = source_request()
    reply = %{action: "reply"}
    assert {:ok, ^reply} = AuthorContentRegistration.bind_judgment(reply, request)

    assert {:error, {:author_content_registration_invalid, :source_required}} =
             AuthorContentRegistration.bind_judgment(
               %{action: "author_content_registration"},
               request
             )

    assert {:error, {:author_content_registration_invalid, :source_not_available}} =
             AuthorContentRegistration.bind_judgment(registration("unread"), request)
  end

  test "来源精确绑定真实 ref，同文多条作者消息也不按 goal、parent 或末条猜选" do
    original = "  上次潮来。\r\n"

    request =
      source_request(original, "actual-current")
      |> append_author(original, "later-visible-input")

    proposal =
      registration("actual-current")
      |> Map.put(:author_content_source, %{ref: "self-reported", source_hash: sha256("伪造")})

    assert {:ok, bound} = AuthorContentRegistration.bind_judgment(proposal, request)
    assert bound.author_content_source_ref == "actual-current"
    assert bound.author_content_source == %{ref: "actual-current", source_hash: sha256(original)}
    refute bound.author_content_source.ref == request.run.parent_turn_ref
    refute bound.author_content_source.ref == "later-visible-input"

    assert {:ok, sources} = AuthorContentRegistration.author_sources(request)

    assert MapSet.new(sources) ==
             MapSet.new([
               %{ref: "actual-current", source_hash: sha256(original)},
               %{ref: "later-visible-input", source_hash: sha256(original)}
             ])

    for ref <- ["current", " actual-current ", "unread"] do
      assert {:error, {:author_content_registration_invalid, :source_not_available}} =
               AuthorContentRegistration.bind_judgment(registration(ref), request)
    end
  end

  test "current 若是真实来源 ID 就按该条原文绑定，不借本轮 goal 解析" do
    raw = "  这条来源的真实标识恰好是 current。\r\n"

    request =
      source_request("本轮 goal 指向另一条原文。", "actual-current")
      |> append_author(raw, "current")

    assert {:ok, bound} =
             AuthorContentRegistration.bind_judgment(registration("current"), request)

    assert bound.author_content_source == %{ref: "current", source_hash: sha256(raw)}
  end

  test "Scope 中宣称的来源和 goal 不能给未供应的作者原文授信" do
    request = source_request()

    messages =
      Enum.map(request.messages, fn
        %{role: "scope_update", blocks: [block]} = message ->
          content =
            block.content
            |> put_in(["goal", "source_input_ref"], "unread")
            |> Map.put("operation", %{
              "author_content_sources" => [%{"ref" => "unread", "source_hash" => sha256("伪造")}]
            })

          %{message | blocks: [%{block | content: content}]}

        message ->
          message
      end)

    assert {:error, {:author_content_registration_invalid, :source_not_available}} =
             AuthorContentRegistration.bind_judgment(
               registration("unread"),
               %{request | messages: messages}
             )
  end

  test "完整来源只来自同作品会话的 user author 原文" do
    request = source_request()
    ref = "disallowed-source"

    for change <- [
          %{role: "assistant", provenance: "model"},
          %{provenance: "application"},
          %{canonical_ref: %{work_id: "different-work"}},
          %{canonical_ref: %{workspace_id: "different-workspace"}},
          %{canonical_ref: %{session_id: "different-session"}}
        ] do
      supplied = append_author(request, "完整但不合法的作者来源", ref)
      [candidate | previous] = Enum.reverse(supplied.messages)

      changed =
        case Map.pop(change, :canonical_ref) do
          {nil, rest} ->
            Map.merge(candidate, rest)

          {owner, rest} ->
            candidate
            |> Map.merge(rest)
            |> Map.update!(:canonical_ref, &Map.merge(&1, owner))
        end

      supplied = %{supplied | messages: Enum.reverse([changed | previous])}

      assert {:error, {:author_content_registration_invalid, :source_not_available}} =
               AuthorContentRegistration.bind_judgment(registration(ref), supplied)
    end
  end

  test "实际正文导航和完整读页不能取得历史作者原话登记资格" do
    {work_id, chapter_id} =
      NovelApplication.TestChapterReadFixtures.seed_work_with_chapter(
        "谷中旧账",
        "旧账记载：两份菜籽油兑一份芝麻油。"
      )

    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work_id)
    author_ref = "source-request-not-original"
    author_text = "把之前的资料存进设定。"

    transcript =
      AuthoringTranscript.new(
        %{
          run_id: "source-navigation",
          work_id: work_id,
          workspace_id: work_id,
          session_id: session.id,
          parent_turn_ref: author_ref
        },
        base_text: "依据真实来源判断。",
        author_text: author_text,
        author_turn_ref: author_ref
      )

    assert {:ok, search} = NovelApplication.ExplorationService.run(work_id, "prose_search", "旧账")
    [hit] = search.coverage.items

    assert {:ok, page} =
             NovelApplication.ExplorationService.run(
               work_id,
               "chapter_read",
               hit.read_request.query
             )

    transcript =
      Enum.reduce([search, page], transcript, fn observation, acc ->
        call_id = "read-" <> observation.tool

        acc
        |> AuthoringTranscript.append_assistant("", [
          RequestIR.tool_call_block(
            "judgment_decision",
            %{
              action: "explore",
              explore_request: %{tool: observation.tool, query: observation.query}
            },
            call_id
          )
        ])
        |> JudgmentProtocol.observation_transcript(%{tool_call_id: call_id}, observation)
      end)

    assert {:ok, request} = AuthoringTranscript.to_request_ir(transcript)
    assert {:ok, sources} = AuthorContentRegistration.author_sources(request)
    assert Enum.map(sources, & &1.ref) == [author_ref]

    for ref <- ["chapter:#{chapter_id}", "turn_m18_prev", hit.source_hash] do
      assert {:error, {:author_content_registration_invalid, :source_not_available}} =
               AuthorContentRegistration.bind_judgment(registration(ref), request)
    end
  end

  test "同 ref 的不同原文显式冲突，不能覆盖较早来源" do
    request =
      source_request()
      |> append_author("第一条原文。", "conflicting-source")
      |> append_author("内容不同的另一条原文。", "conflicting-source")

    assert {:error, {:author_content_registration_invalid, :source_identity_conflict}} =
             AuthorContentRegistration.author_sources(request)

    assert {:error, {:author_content_registration_invalid, :source_identity_conflict}} =
             AuthorContentRegistration.bind_judgment(registration("conflicting-source"), request)
  end

  test "来源绑定要求实际物化身份及完整原字节一致" do
    raw = "  原文\r\n第二行 e\u0301 👩‍💻  "
    binding = %{ref: "source-1", source_hash: sha256(raw)}

    assert {:ok, "source-1", ^raw} =
             AuthorContentRegistration.source_text(binding, "source-1", raw)

    assert {:error, {:author_content_registration_invalid, :source_required}} =
             AuthorContentRegistration.source_text(nil, "source-1", raw)

    assert {:error, {:author_content_registration_invalid, :source_not_available}} =
             AuthorContentRegistration.source_text(binding, nil, nil)

    assert {:error, {:author_content_registration_invalid, :source_identity_mismatch}} =
             AuthorContentRegistration.source_text(binding, "source-2", raw)

    assert {:error, {:author_content_registration_invalid, :source_content_mismatch}} =
             AuthorContentRegistration.source_text(binding, "source-1", String.trim(raw))

    assert {:ok, artifact} = ArtifactAssembler.assemble_author_content("source-1", raw)
    assert hd(artifact.items).body == raw
    assert artifact.source_tool_result_ref == "author_input:source-1"

    assert {:ok, linked} =
             ArtifactAssembler.assemble_author_content("save-request-2", raw, "source-1")

    assert linked.source_turn_ref == "save-request-2"
    assert linked.source_tool_result_ref == "author_input:source-1"
    assert hd(linked.items).provider_call_ref == "author_input:source-1"
    assert hd(linked.items).body == raw
  end

  @tag :r08_author_sources
  test "当前真实来源进入公开目录并绑定完整原字节，首轮只构造一个 Scope" do
    parent = self()
    raw = "  之前的海。\n"
    source_ref = "r08-current-author"
    source_hash = sha256(raw)

    input =
      TestAgenticLoopFixtures.judgment_input()
      |> Map.put(:author_text, raw)
      |> Map.put(:source_input_ref, source_ref)

    execution =
      registration_execution(source_ref,
        dialogue_goal: "登记本条原文",
        narrative: "按原文形成待采纳候选。",
        on_prompt: fn request -> send(parent, {:provider_request, request}) end
      )

    assert {:ok, judgment} = JudgmentProtocol.request_judgment(execution, %{}, input)
    assert judgment.author_content_source_ref == source_ref
    assert judgment.author_content_source == %{ref: source_ref, source_hash: source_hash}
    assert judgment.provider_call_count == 1
    assert_receive {:provider_request, request}
    refute_receive {:provider_request, _}, 10

    assert [base, scope, author] = request.messages
    assert base.role == "application_base"
    assert base.source_refs == [%{ref: "work:work-judgment-fixture"}]
    assert base.base_refs == []
    assert author.role == "user"
    assert author.provenance == "author"
    assert author.source_refs == [%{ref: source_ref}]
    assert author.blocks == [%{type: "text", text: raw}]
    assert author.canonical_ref.run_id == request.run.run_id
    assert author.canonical_ref.run_sequence == 3
    assert scope.role == "scope_update"
    assert scope.versions["scope_revision"] == 1
    assert [%{type: "scope", content: content}] = scope.blocks
    assert content["goal"]["source_input_ref"] == source_ref

    assert content["operation"]["author_content_sources"] == [%{"ref" => source_ref}]

    refute judgment.author_content_source.ref == request.run.parent_turn_ref
  end

  @tag :r08_author_sources
  test "公开目录保留同文不同来源，内部 hash 仍分别绑定真实身份" do
    raw = "  两条消息有相同原文。\r\n"

    first_input =
      TestAgenticLoopFixtures.judgment_input()
      |> Map.put(:author_text, raw)
      |> Map.put(:source_input_ref, "same-text-first")

    assert {:ok, first_transcript} = JudgmentProtocol.transcript_for_production(first_input)

    next_input =
      first_input
      |> Map.put(:source_input_ref, "same-text-second")
      |> Map.put(:transcript, first_transcript)

    assert {:ok, next_transcript} = JudgmentProtocol.transcript_for_production(next_input)
    request = JudgmentProtocol.request_for_production(next_input)
    scope = AuthoringTranscript.current_scope(next_transcript)

    assert scope.content["goal"]["source_input_ref"] == "same-text-second"

    assert scope.content["operation"]["author_content_sources"] == [
             %{"ref" => "same-text-first"},
             %{"ref" => "same-text-second"}
           ]

    authors = Enum.filter(request.messages, &(&1.role == "user" and &1.provenance == "author"))
    assert Enum.map(authors, & &1.blocks) == List.duplicate([%{type: "text", text: raw}], 2)

    assert Enum.map(authors, & &1.source_refs) == [
             [%{ref: "same-text-first"}],
             [%{ref: "same-text-second"}]
           ]

    for ref <- ["same-text-first", "same-text-second"] do
      assert {:ok, bound} = AuthorContentRegistration.bind_judgment(registration(ref), request)
      assert bound.author_content_source == %{ref: ref, source_hash: sha256(raw)}
    end
  end

  test "原文登记缺来源或动作矛盾时不返回产物或创作 profile" do
    for {source, duplicate_call, reason} <- [
          {nil, false, {:author_content_registration_invalid, :source_required}},
          {"foreign", false, {:author_content_registration_invalid, :source_not_available}},
          {"guard-source", true, {:judgment_protocol_violation, :invalid_tool_combination}}
        ] do
      execution = registration_execution(source, duplicate_call: duplicate_call)

      {:ok, spec} =
        DialoguePlanningService.plan_agent_run(
          %{
            text: "把上一条原文保存为作品设定",
            workspace_id: "ws-guard",
            work_id: "work-guard",
            session_id: "session-guard",
            turn_id: "guard-#{inspect(reason)}"
          },
          nil,
          execution
        )

      {:ok, run} = AgentRun.new(spec.run_attrs)

      assert {_context, {:error, ^reason, _state}} =
               drive_judgment_result(spec, run, fn _ -> :ok end)
    end
  end

  @tag :r08_author_sources
  test "R08 按真实 ref 取本条原文，短句含过去词也不能由机械词法拒绝" do
    original = "  将本条原文登记为候选：上次潮来。\r\n"
    source_ref = "r08-current-original"

    execution =
      registration_execution(source_ref, narrative: "这条原文已形成待采纳候选。")

    {:ok, spec} =
      DialoguePlanningService.plan_agent_run(
        %{
          text: original,
          workspace_id: "r08-current-work",
          work_id: "r08-current-work",
          session_id: "r08-current-session",
          turn_id: source_ref
        },
        nil,
        execution
      )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    {_context, result} = drive_judgment(spec, run, fn _ -> :ok end)

    assert [pending] = result.turn_result.adoption_state.pending
    assert pending.requires_adoption
    assert [%{body: ^original, provider_call_ref: provenance}] = pending.payload.items
    assert provenance == "author_input:" <> source_ref
  end

  @tag :r08_author_sources
  test "R08 最近十条目录外的完整 canonical 作者原文仍可登记，物化绑定真实原字节" do
    parent = self()
    {:ok, work} = WorkRepo.create(%{title: "R08 历史作者来源"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id})
    original = "  山城的旧钟只在退潮时鸣响。\r\n保留 e\u0301 与 👩‍💻。  "
    source_ref = "r08-original-author-input"

    for index <- 0..12 do
      run_id = "r08-source-run-#{index}"
      ref = if index == 0, do: source_ref, else: "r08-later-input-#{index}"
      text = if index == 0, do: original, else: "第 #{index} 条讨论，尚未成为作品事实。"

      assert {:ok, _} =
               InteractionLifecycle.call(:receive, %{
                 workspace_id: work.id,
                 session_id: session.id,
                 run_id: run_id,
                 turn_id: ref,
                 text: text
               })

      transcript =
        AuthoringTranscript.new(
          %{
            run_id: run_id,
            workspace_id: work.id,
            work_id: work.id,
            session_id: session.id,
            parent_turn_ref: "run-parent-#{index}"
          },
          base_text: "创作会话",
          author_text: text,
          author_turn_ref: ref
        )

      assert :ok =
               TestAuthoringSessionFixtures.append_segment!(
                 transcript,
                 status: "completed"
               )
    end

    recent = InteractionLifecycle.context(work.id, session.id).author_inputs
    assert length(recent) == 10
    refute Enum.any?(recent, &(&1.turn_ref == source_ref))

    execution =
      registration_execution(source_ref,
        narrative: "已将你指定的原文形成待采纳候选。",
        on_prompt: fn request -> send(parent, {:r08_history_request, request}) end
      )

    {:ok, spec} =
      DialoguePlanningService.plan_agent_run(
        %{
          text: "请将那条山城旧钟的原文登记为候选。",
          workspace_id: work.id,
          work_id: work.id,
          session_id: session.id,
          turn_id: "r08-register-history"
        },
        WorkspaceContext.context_fetcher_with_query(),
        execution
      )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    {_context, result} = drive_judgment(spec, run, fn _ -> :ok end, session_history: true)

    assert_receive {:r08_history_request, request}

    assert Enum.any?(request.messages, fn message ->
             message.role == "user" and message.provenance == "author" and
               message.source_refs == [%{ref: source_ref}] and
               message.blocks == [%{type: "text", text: original}]
           end)

    assert [pending] = result.turn_result.adoption_state.pending
    assert pending.requires_adoption
    assert [%{body: ^original, provider_call_ref: provenance}] = pending.payload.items
    assert provenance == "author_input:" <> source_ref
    assert WorkSessionRepo.user_entry(work.id, session.id, source_ref).content["text"] == original
  end

  test "Q3c 作者内容物化：注册信号把作者消息字节变成待采纳 world_setting 候选" do
    author_text = "把这份大纲直接存档为作品设定：主角李衡靠账单推演天机，第一卷从记账学徒写到执掌灵市。"

    provider_execution =
      registration_execution("turn-acr",
        narrative: "我没有直接写入档案的能力；已把你的原文整理成待采纳候选，采纳后入档。",
        dialogue_goal: "把作者提供的内容登记进作品档案"
      )

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: author_text,
                 workspace_id: "ws-acr",
                 work_id: "work-acr",
                 session_id: "session-acr",
                 turn_id: "turn-acr"
               },
               nil,
               provider_execution
             )

    {:ok, run} = AgentRun.new(spec.run_attrs)
    sink = fn _event -> :ok end
    {_context_result, judgment_result} = drive_judgment(spec, run, sink)

    turn_result = judgment_result.turn_result
    assert turn_result.frame_summary.frame_type == :casual_reply

    # 字节纯度：body 精确等于作者消息、title 是 body 字符前缀、来源 ref 结构化
    assert [pending] = turn_result.adoption_state.pending
    assert pending.artifact_type == :world_setting
    assert pending.requires_adoption == true

    item = pending.payload.items |> List.first()
    assert item.body == author_text
    assert String.starts_with?(item.body, item.title)
    assert item.provider_call_ref == "author_input:turn-acr"
    assert item.rationale == nil

    # 采纳动作在场（AU-09 组装复用）；未采纳零写入由采纳链既有边界保证
    assert Enum.any?(turn_result.available_actions, &(&1.action_type == "accept"))
  end

  test "原文登记不依赖模型额外过程说明，候选仍保留作者原字节" do
    author_text = "请登记原文：灯油按两份菜籽油、一份芝麻油调配。\r\n保留领用记录。"

    for narrative <- [nil, ""] do
      provider_execution = registration_execution("turn-acr-no-narrative", narrative: narrative)

      assert {:ok, spec} =
               DialoguePlanningService.plan_agent_run(
                 %{
                   text: author_text,
                   workspace_id: "ws-acr",
                   work_id: "work-acr",
                   session_id: "session-acr",
                   turn_id: "turn-acr-no-narrative"
                 },
                 nil,
                 provider_execution
               )

      {:ok, run} = AgentRun.new(spec.run_attrs)
      {_context, result} = drive_judgment(spec, run, fn _ -> :ok end)
      turn = result.turn_result
      assert turn.outcome == "author_content_registration"
      assert turn.assistant_message.text == ""
      assert turn.trace_summary.reply_record.author_narrative_source == nil
      assert turn.trace_summary.reply_record.response_kind == "structured_tool"
      assert [pending] = turn.adoption_state.pending
      assert pending.requires_adoption

      assert [%{body: ^author_text, provider_call_ref: "author_input:turn-acr-no-narrative"}] =
               pending.payload.items

      assert Enum.any?(turn.available_actions, &(&1.action_type == "accept"))
    end
  end

  defp assert_registration_resolution_wire(request) do
    expected = Enum.sort(Enum.map(request.tools, & &1.name))

    assert expected ==
             Enum.sort(
               ~w(judgment_decision register_author_content ask_author report_capability_gap)
             )

    for target <- ~w(chat_completions anthropic_messages responses_api) do
      assert {:ok, projected} = Projection.project(request, target)

      tools =
        Enum.map(projected.tools, fn tool ->
          Map.get(tool, :name) || get_in(tool, [:function, :name])
        end)

      assert Enum.sort(tools) == expected
      messages = Map.get(projected, :messages) || Map.fetch!(projected, :input)

      scopes =
        for %{role: "user", content: content} <- messages,
            text <- wire_content_texts(content),
            is_binary(text),
            String.starts_with?(text, "【应用数据 · scope_update ·"),
            [_header, _version, _sources, json] = String.split(text, "\n", parts: 4),
            do: Jason.decode!(json)

      scope = List.last(scopes)
      assert get_in(scope, ["operation", "available_operations"]) == []

      assert %{
               "state" => "resolving",
               "operation" => "register_author_content",
               "goal_version" => version
             } = get_in(scope, ["operation", "source_registration"])

      assert version == request.run.goal["version"]
    end
  end

  defp wire_content_texts(content) when is_binary(content), do: [content]
  defp wire_content_texts(content), do: Enum.map(content, &Map.get(&1, :text))

  defp registration_seek_input do
    {work_id, _chapter_id} =
      NovelApplication.TestChapterReadFixtures.seed_work_with_chapter("旧账", "旧账记载某种配方。")

    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work_id)
    ref = "seek-author-turn"

    {:ok, run} =
      AgentRun.new(%{
        run_id: "registration-seek-run",
        work_id: work_id,
        workspace_id: work_id,
        session_id: session.id,
        parent_turn_ref: ref,
        profile_ref: "judgment_loop_v1",
        goal: %{text: "请将之前那份原资料保存到档案。", version: 1, source_ref: ref},
        authority_scope: %{production_write: false, allowed_tools: ["world_building"]},
        budget: %{
          max_steps: 8,
          max_tool_calls: 8,
          max_provider_calls: 12,
          max_replans: 1,
          max_pending_artifacts: 4
        }
      })

    TestAgenticLoopFixtures.judgment_input(
      plan_run: run,
      capabilities: ["world_building"],
      explore: true,
      explore_tools: ["prose_search"]
    )
  end

  defp registration_read_call(marked?) do
    args = %{action: "explore", explore_request: %{tool: "prose_search", query: "旧账"}}
    args = if marked?, do: Map.put(args, :for_operation, "register_author_content"), else: args
    %{id: "seek-read", name: "judgment_decision", arguments: args}
  end

  defp world_creation_call do
    TestAgenticLoopFixtures.judgment_call("world_building", %{
      artifact_type: "world_setting",
      items: [%{item_id: "new-setting", title: "新设定", body: "新生成的内容。"}]
    })
  end

  defp request_once(input, text, calls, inspect_request \\ fn _ -> :ok end) do
    execution = %Execution{
      result_fn: fn request ->
        inspect_request.(request)

        {:ok,
         TestAgenticLoopFixtures.judgment_response(
           text,
           calls,
           TestAgenticLoopFixtures.unique_provider_call_id("source-operation")
         )}
      end
    }

    JudgmentProtocol.request_judgment(execution, %{}, input)
  end

  defp close_registration_read(read, input) do
    [request] = read.explore_requests

    assert {:ok, observation} =
             NovelApplication.ExplorationService.run(
               input.scope.work_id,
               request.tool,
               request.query
             )

    JudgmentProtocol.observation_transcript(read.transcript, request, observation)
  end

  defp registration_execution(source_ref, opts) do
    narrative = Keyword.get(opts, :narrative, "这是一个明确的创作动作，准备生成待采纳候选。")
    goal = Keyword.get(opts, :dialogue_goal, "推进作者本轮创作目标")
    on_prompt = Keyword.get(opts, :on_prompt, fn _ -> :ok end)

    call =
      TestAgenticLoopFixtures.judgment_call("register_author_content", %{
        author_content_source_ref: source_ref,
        dialogue_goal: goal
      })

    calls =
      if Keyword.get(opts, :duplicate_call, false),
        do: [call, %{call | id: call.id <> "-second"}],
        else: [call]

    %Execution{
      result_fn: fn request ->
        on_prompt.(request)
        ref = TestAgenticLoopFixtures.unique_provider_call_id("registration")
        {:ok, TestAgenticLoopFixtures.judgment_response(narrative, calls, ref)}
      end
    }
  end

  defp source_request(text \\ "当前完整作者原文。", ref \\ "current-source") do
    transcript =
      AuthoringTranscript.new(
        %{
          run_id: "registration-run",
          workspace_id: "registration-work",
          work_id: "registration-work",
          session_id: "registration-session",
          parent_turn_ref: "run-parent-is-not-author-ref"
        },
        base_text: "依据实际作者原文判断。",
        initial_scope: %{
          content: %{
            work_id: "registration-work",
            goal: %{provenance: "application", version: 1, source_input_ref: ref}
          },
          versions: %{},
          source_refs: []
        },
        author_text: text,
        author_turn_ref: ref
      )

    assert {:ok, request} = AuthoringTranscript.to_request_ir(transcript)
    request
  end

  defp append_author(request, text, ref) do
    assert {:ok, [message]} = RequestIR.author_input_messages(text, ref)
    messages = MessageCoverage.annotate(request.messages ++ [message], request.run)
    %{request | messages: messages}
  end

  defp registration(ref),
    do: %{action: "author_content_registration", author_content_source_ref: ref}

  defp sha256(text), do: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower)
end
