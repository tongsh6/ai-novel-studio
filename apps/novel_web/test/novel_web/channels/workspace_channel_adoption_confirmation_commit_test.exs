defmodule NovelWeb.WorkspaceChannelAdoptionConfirmationCommitTest do
  use NovelPersistence.DataCase, async: false
  import Ecto.Query
  import Phoenix.ChannelTest
  alias NovelApplication.{ArtifactAssembler, TurnResultBuilder, WorkSessionService}
  alias NovelCommon.Contracts.ToolResult
  alias NovelPersistence.{LocalizedRevision, MemoryLog, TraceRepository, WorkSessionRepo}

  alias NovelPersistence.Schemas.{
    AuthorActionReceipt,
    Chapter,
    Character,
    Draft,
    MemoryItem,
    Mutation,
    Scene,
    Volume,
    Work
  }

  alias NovelWeb.{UserSocket, WorkspaceChannel}
  @endpoint NovelWeb.Endpoint

  setup do
    previous = Application.fetch_env(:novel_web, :persistence)

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(
        Application.get_env(:novel_web, :persistence, []),
        :inject_real_persistence,
        true
      )
    )

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:novel_web, :persistence, value)
        :error -> Application.delete_env(:novel_web, :persistence)
      end
    end)

    :ok
  end

  test "cancel and reoffer the same pending draft on a new actual authorization; old grant stays closed" do
    c = seed(:prose_fragment, "第一章", "正文草稿：林舟合上账册。")
    {first, socket} = accepted(c.socket, offered(c.source, "accept"), "needs_confirmation")
    opened = turn(c, first.turn_id)
    old_behavior = get_in(opened, ["behavior_state", "active", "behavior_id"])
    old_confirm = offered(opened, "confirm_before_execute")

    assert {:reply, {:error, %{reason: :adoption_confirmation_requires_decision}}, _} =
             submit(socket, offered(opened, "accept"))

    {cancel, socket} =
      accepted(socket, offered(opened, "reject_or_cancel_confirmation"), "cancelled")

    cancelled = turn(c, cancel.turn_id)
    assert {:ok, nil} = WorkSessionRepo.latest_behavior_snapshot(c.work.id, c.session.id)
    assert mutation_count(c) == 0

    assert [%{"artifact_id" => id, "source_turn_ref" => source_ref}] =
             WorkSessionRepo.adoption_inbox(c.work.id).pending_adoptions

    assert id == c.artifact_id
    assert source_ref == cancelled["turn_id"]
    next_action = offered(cancelled, "accept")
    refute next_action["idempotency_key"] == offered(c.source, "accept")["idempotency_key"]
    assert {:reply, {:error, _}, _} = submit(socket, old_confirm)
    {second, socket} = accepted(socket, next_action, "needs_confirmation")
    reopened = turn(c, second.turn_id)
    new_behavior = get_in(reopened, ["behavior_state", "active", "behavior_id"])
    refute new_behavior == old_behavior

    assert {:reply, {:ok, %{duplicate: true, turn_results: []}}, _} =
             submit(socket, offered(c.source, "accept"))

    assert {:reply, {:ok, %{duplicate: true, turn_results: []}}, _} =
             submit(socket, offered(opened, "reject_or_cancel_confirmation"))

    {committed, socket} =
      accepted(socket, offered(reopened, "confirm_before_execute"), "accepted")

    assert mutation_count(c) == 1
    assert {:ok, nil} = WorkSessionRepo.latest_behavior_snapshot(c.work.id, c.session.id)
    result = turn(c, committed.turn_id)
    assert result["parent_turn_id"] == reopened["turn_id"]

    assert Enum.any?(
             get_in(result, ["behavior_state", "history"]),
             &(&1["behavior_id"] == new_behavior and &1["status"] == "RESOLVED")
           )

    assert WorkSessionRepo.adoption_inbox(c.work.id).pending_adoptions == []

    assert {:reply, {:ok, %{duplicate: true, receipt_id: receipt_id, turn_id: child}}, _} =
             submit(socket, offered(reopened, "confirm_before_execute"))

    assert receipt_id == committed.receipt_id
    assert child == committed.turn_id
    assert mutation_count(c) == 1
  end

  test "editing an existing character name must disclose the same conflict and commit exact edited value only on confirm" do
    c = seed(:character_seed, "沈洛", "追查账册。")

    Repo.insert!(
      Character.changeset(%Character{}, %{
        work_id: c.work.id,
        name: "沈洛",
        summary: "已有角色",
        status: "ACCEPTED"
      })
    )

    edit =
      Map.put(offered(c.source, "edit_then_accept"), "payload", %{
        "edited_content" => "  作者编辑后的身份描述。\n"
      })

    {opening, socket} = accepted(c.socket, edit, "needs_confirmation")
    opened = turn(c, opening.turn_id)
    assert "duplicate_character_name" in opened["adoption_decision"]["reason_codes"]
    assert character_count(c) == 1
    assert mutation_count(c) == 0
    assert [pending] = opened["adoption_state"]["pending"]
    assert pending["payload"]["content"] == edit["payload"]["edited_content"]
    {committed, _socket} = accepted(socket, offered(opened, "confirm_before_execute"), "accepted")
    result = turn(c, committed.turn_id)

    assert [%{"adoption_status" => "EDITED_ACCEPTED", "payload" => payload}] =
             result["adoption_state"]["resolved"]

    assert payload["content"] == edit["payload"]["edited_content"]
    assert character_count(c) == 2
    assert mutation_count(c) == 1
    assert %{} = TraceRepository.get_by_trace_id(result["trace_summary"]["trace_ref"])
  end

  test "scoped edit confirms the persisted edited items, preserves unselected bytes and commits only once" do
    base = "旧开篇。\n\n未授权的中段。\n\n旧结尾。"
    c = seed(:prose_fragment, "第一章", "模型建议。", base)
    [artifact] = c.source["adoption_state"]["pending"]
    [first, last] = artifact["payload"]["items"]
    first_body = "  作者开篇。\r\n\r\n另起一段。\t "
    last_body = "\r\n作者结尾。🌧️ "

    edits = [
      %{"item_id" => last["item_id"], "body" => last_body},
      %{"item_id" => first["item_id"], "body" => first_body}
    ]

    expected_items = [Map.put(first, "body", first_body), Map.put(last, "body", last_body)]
    edit = Map.put(offered(c.source, "edit_then_accept"), "payload", %{"edited_items" => edits})
    {opening, socket} = accepted(c.socket, edit, "needs_confirmation")
    opened = turn(c, opening.turn_id)
    assert "overwrite_existing_canon" in opened["adoption_decision"]["reason_codes"]
    assert mutation_count(c) == 0
    assert Repo.get!(Draft, c.base_draft.id).content == base
    assert Repo.get!(Draft, c.base_draft.id).status == "ACCEPTED"
    assert [pending] = opened["adoption_state"]["pending"]
    assert pending["payload"]["items"] == expected_items
    assert pending["payload"]["scope"] == artifact["payload"]["scope"]
    assert pending["payload"]["adoption_effect"] == artifact["payload"]["adoption_effect"]
    refute Map.has_key?(pending["payload"], "content")

    confirm = offered(opened, "confirm_before_execute")
    {committed, socket} = accepted(socket, confirm, "accepted")
    result = turn(c, committed.turn_id)

    assert [%{"adoption_status" => "EDITED_ACCEPTED", "payload" => payload}] =
             result["adoption_state"]["resolved"]

    assert payload["items"] == expected_items
    assert payload["scope"] == artifact["payload"]["scope"]
    assert payload["adoption_effect"] == artifact["payload"]["adoption_effect"]
    refute Map.has_key?(payload, "content")
    assert Repo.get!(Draft, c.base_draft.id).content == base
    assert Repo.get!(Draft, c.base_draft.id).status == "SUPERSEDED"

    assert [draft] =
             Repo.all(from(d in Draft, where: d.work_id == ^c.work.id and d.status == "ACCEPTED"))

    assert draft.content == first_body <> "\n\n未授权的中段。\n\n" <> last_body
    assert mutation_count(c) == 1
    assert {:reply, {:ok, %{duplicate: true}}, _} = submit(socket, confirm)
    assert mutation_count(c) == 1
  end

  test "switching to a new active session retains actionable pending material, not the old confirmation" do
    c = seed(:prose_fragment, "第一章", "正文草稿：林舟合上账册。")
    {opening, socket} = accepted(c.socket, offered(c.source, "accept"), "needs_confirmation")
    opened = turn(c, opening.turn_id)
    # A real new session replaces the old active session (B46).
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: c.work.id, title: "继续创作"})
    assert {:reply, {:error, _}, _} = submit(socket, offered(opened, "confirm_before_execute"))

    {:ok, _, next_socket} =
      UserSocket
      |> socket("author", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:" <> c.work.id, %{
        "work_id" => c.work.id,
        "session_id" => session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(next_socket.channel_pid)

    {reopened, next_socket} =
      accepted(next_socket, offered(opened, "accept"), "needs_confirmation")

    fresh = turn(c, reopened.turn_id)

    refute get_in(fresh, ["behavior_state", "active", "behavior_id"]) ==
             get_in(opened, ["behavior_state", "active", "behavior_id"])

    {_, _} = accepted(next_socket, offered(fresh, "confirm_before_execute"), "accepted")
    assert mutation_count(c) == 1
  end

  test "cancelled edited confirmation retains exact author content in current pending material" do
    c = seed(:character_seed, "沈洛", "原始角色。")

    Repo.insert!(
      Character.changeset(%Character{}, %{
        work_id: c.work.id,
        name: "沈洛",
        summary: "已有角色",
        status: "ACCEPTED"
      })
    )

    body = "  作者完整编辑。\r\n\t "
    edit = Map.put(offered(c.source, "edit_then_accept"), "payload", %{"edited_content" => body})
    {opening, socket} = accepted(c.socket, edit, "needs_confirmation")
    opened = turn(c, opening.turn_id)

    {cancel, socket} =
      accepted(socket, offered(opened, "reject_or_cancel_confirmation"), "cancelled")

    cancelled = turn(c, cancel.turn_id)
    assert [%{"payload" => %{"content" => ^body}}] = cancelled["adoption_state"]["pending"]
    assert character_count(c) == 1
    assert mutation_count(c) == 0
    {reopened, socket} = accepted(socket, offered(cancelled, "accept"), "needs_confirmation")

    {committed, _} =
      accepted(socket, offered(turn(c, reopened.turn_id), "confirm_before_execute"), "accepted")

    assert [%{"payload" => %{"content" => ^body}}] =
             turn(c, committed.turn_id)["adoption_state"]["resolved"]

    assert character_count(c) == 2
  end

  test "receipt failure on a necessary confirmation preserves the real open authorization and zero mutations" do
    c = seed(:prose_fragment, "第一章", "正文草稿：林舟合上账册。")
    {opening, socket} = accepted(c.socket, offered(c.source, "accept"), "needs_confirmation")
    source = turn(c, opening.turn_id)
    action = offered(source, "confirm_before_execute")
    before = facts(c)

    Repo.query!(
      "CREATE TEMP TRIGGER ac01_reject_receipt BEFORE INSERT ON author_action_receipts WHEN NEW.action_type = 'confirm_before_execute' BEGIN SELECT RAISE(ABORT, 'AC01 failure'); END"
    )

    outcome =
      try do
        submit(socket, action)
      rescue
        error -> {:raised, error.__struct__}
      after
        Repo.query!("DROP TRIGGER ac01_reject_receipt")
      end

    assert {:reply, {:error, _}, _} = outcome
    assert facts(c) == before
    {_, _socket} = accepted(socket, action, "accepted")
    assert mutation_count(c) == 1
  end

  for action_type <- ["accept", "edit_then_accept"] do
    @tag :ac01_replacement
    test "Q1c explicitly bound setting revision saves once through #{action_type}" do
      c = seed(:world_setting, "岑舟年龄", "岑舟今年二十五岁。")
      {old, socket} = accepted(c.socket, offered(c.source, "accept"), "accepted")
      [resolved] = turn(c, old.turn_id)["adoption_state"]["resolved"]
      old_memory = Repo.get!(MemoryItem, resolved["adopted_state_ref"])
      assert old_memory.status == "CONFIRMED"
      assert old_memory.content =~ "二十五岁"
      next_source = revision_candidate(c, resolved, "岑舟今年三十岁。")
      stale_source = revision_candidate(c, resolved, "岑舟今年三十一岁。")
      action = offered(next_source, unquote(action_type))
      body = "  作者修订：岑舟今年三十岁。\r\n "

      action =
        if unquote(action_type) == "edit_then_accept",
          do: Map.put(action, "payload", %{"edited_content" => body}),
          else: action

      {saved, socket} = accepted(socket, action, "accepted")
      result = turn(c, saved.turn_id)
      [new] = result["adoption_state"]["resolved"]
      new_memory = Repo.get!(MemoryItem, new["adopted_state_ref"])
      previous = Repo.get!(MemoryItem, old_memory.id)
      assert previous.status == "SUPERSEDED"
      assert previous.content == old_memory.content
      assert previous.superseded_by_ref == new_memory.id
      assert new_memory.supersedes_ref == previous.id
      assert new_memory.status == "CONFIRMED"
      assert new_memory.content =~ "三十岁"

      if unquote(action_type) == "edit_then_accept" do
        assert new_memory.content == body
        assert new["adoption_status"] == "EDITED_ACCEPTED"
      end

      refute result["truthfulness"]["durable_behavior_opened"]
      assert mutation_count(c) == 2
      assert {:ok, nil} = WorkSessionRepo.latest_behavior_snapshot(c.work.id, c.session.id)
      before = Repo.all(from(m in MemoryItem, where: m.work_id == ^c.work.id))
      {failed, _socket} = accepted(socket, offered(stale_source, "accept"), "failed")
      failure = turn(c, failed.turn_id)
      refute failure["truthfulness"]["production_write_performed"]
      assert "stale_base_version" in failure["truthfulness"]["reason_codes"]
      assert Repo.all(from(m in MemoryItem, where: m.work_id == ^c.work.id)) == before
      assert mutation_count(c) == 2
    end
  end

  defp revision_candidate(c, resolved, body) do
    tid = NovelFoundation.ID.unique("turn_ac01_revision")

    tool = %ToolResult{
      tool_result_id: "tr:" <> tid,
      tool_request_ref: "req:" <> tid,
      tool_name: "world_building",
      status: :succeeded,
      output: %{
        artifact_type: :world_setting,
        items: [%{item_id: "revision", title: "岑舟年龄", body: body}]
      }
    }

    {:ok, set} = ArtifactAssembler.assemble(tool, tid)

    source =
      TurnResultBuilder.attach_author_artifact(
        %{
          turn_id: tid,
          work_id: c.work.id,
          session_id: c.session.id,
          assistant_message: %{text: "设定修订候选"},
          ui_cards: [],
          available_actions: []
        },
        set
      )
      |> Jason.encode!()
      |> Jason.decode!()

    # Exact existing Q1c producer bindings from the actual committed old source.
    source =
      update_in(source, ["adoption_state", "pending", Access.at(0), "payload"], fn payload ->
        Map.merge(payload, %{
          "revision_of" => resolved["artifact_id"],
          "supersedes_ref" => resolved["adopted_state_ref"],
          "revision_target_status" => "ACCEPTED"
        })
      end)

    {:ok, _} =
      MemoryLog.record(%{
        workspace_id: c.work.id,
        session_id: c.session.id,
        turn_id: tid,
        role: "assistant",
        content: %{text: "设定修订候选", turn_result: source},
        source_ref: tid,
        scope_ref: c.work.id
      })

    source
  end

  defp seed(type, title, body, base \\ nil) do
    work = Repo.insert!(%Work{title: "AC01"})
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "创作"})
    tid = NovelFoundation.ID.unique("turn_ac01")

    tool = %ToolResult{
      tool_result_id: "tr:" <> tid,
      tool_request_ref: "req:" <> tid,
      tool_name:
        case type do
          :character_seed -> "character_design"
          :world_setting -> "world_building"
          _ -> "prose_writing"
        end,
      status: :succeeded,
      output: %{artifact_type: type, items: [%{item_id: "p1", title: title, body: body}]}
    }

    {:ok, set} = ArtifactAssembler.assemble(tool, tid)

    source =
      TurnResultBuilder.attach_author_artifact(
        %{
          turn_id: tid,
          work_id: work.id,
          session_id: session.id,
          assistant_message: %{text: "待保存"},
          ui_cards: [],
          available_actions: []
        },
        set
      )

    source = Jason.decode!(Jason.encode!(source))

    {source, base_draft} =
      if base, do: bind_scoped_chapter(source, work, base), else: {source, nil}

    [artifact] = source["adoption_state"]["pending"]

    {:ok, _} =
      MemoryLog.record(%{
        workspace_id: work.id,
        session_id: session.id,
        turn_id: tid,
        role: "assistant",
        content: %{text: "待保存", turn_result: source},
        source_ref: tid,
        scope_ref: work.id
      })

    {:ok, _, socket} =
      UserSocket
      |> socket("author", %{})
      |> subscribe_and_join(WorkspaceChannel, "workspace:" <> work.id, %{
        "work_id" => work.id,
        "session_id" => session.id
      })

    NovelApplication.TestAgentRunCleanup.register_task_caller(socket.channel_pid)

    %{
      work: work,
      session: session,
      source: source,
      artifact_id: artifact["artifact_id"],
      base_draft: base_draft,
      socket: socket
    }
  end

  defp bind_scoped_chapter(source, work, base) do
    volume = Repo.insert!(%Volume{work_id: work.id, title: "第一卷", seq: 1})
    chapter = Repo.insert!(%Chapter{work_id: work.id, volume_id: volume.id, title: "第一章", seq: 1})
    scene = Repo.insert!(%Scene{work_id: work.id, chapter_id: chapter.id, title: "场景", seq: 1})

    draft =
      Repo.insert!(%Draft{
        work_id: work.id,
        scene_id: scene.id,
        content: base,
        revision: 5,
        status: "ACCEPTED"
      })

    ref = "draft:#{draft.id}"
    chapter_ref = "chapter:#{chapter.id}"
    [first, _middle, last] = LocalizedRevision.segment(base)
    targets = [first, last]
    ids = Enum.map(targets, & &1.segment_id)
    hashes = Enum.map(targets, &%{"segment_id" => &1.segment_id, "sha256" => &1.sha256})

    binding = %{
      "covered" => ["#{ref}:#{draft.revision}"],
      "base_versions" => [%{"ref" => ref, "version" => draft.revision}],
      "base_draft_ref" => ref,
      "base_version" => draft.revision,
      "target_segment_ids" => ids,
      "expected_segment_hashes" => hashes
    }

    source =
      update_in(source["adoption_state"]["pending"], fn [artifact] ->
        payload =
          Map.merge(artifact["payload"], %{
            "target_chapter_ref" => chapter_ref,
            "modification_scope" => "target_segments",
            "scope" =>
              Map.merge(binding, %{
                "kind" => "target_segments",
                "target_chapter_ref" => chapter_ref,
                "covered_refs" => binding["covered"],
                "preserve_unmentioned_verbatim" => true
              }),
            "adoption_effect" => Map.put(binding, "mode", "replace_segments"),
            "items" => [
              %{
                "item_id" => "first",
                "title" => "开篇",
                "body" => "建议开篇。",
                "target_segment_ids" => [first.segment_id]
              },
              %{
                "item_id" => "last",
                "title" => "结尾",
                "body" => "建议结尾。",
                "target_segment_ids" => [last.segment_id]
              }
            ]
          })
          |> Map.delete("content")

        [
          artifact
          |> Map.put("payload", payload)
          |> Map.put("target_chapter_ref", chapter_ref)
          |> Map.put("authoring_intent", nil)
        ]
      end)

    {source, draft}
  end

  defp offered(source, type) do
    action = Enum.find(source["available_actions"], &(&1["action_type"] == type))
    assert is_map(action)

    action
    |> Map.take(
      ~w(action_id action_type target_ref behavior_ref candidate_ref candidate_set_ref idempotency_key source_turn_ref)
    )
    |> Map.put_new("source_turn_ref", source["turn_id"])
  end

  defp submit(socket, action),
    do: WorkspaceChannel.handle_in("author_action", %{"action" => action}, socket)

  defp accepted(socket, action, status) do
    assert {:reply, {:ok, %{action_status: ^status, turn_id: child, receipt_id: receipt} = ack},
            next} = submit(socket, action)

    assert is_binary(child) and is_binary(receipt)
    {ack, next}
  end

  defp turn(c, id), do: WorkSessionService.turn_result(c.work.id, id)

  defp mutation_count(c),
    do:
      Repo.aggregate(
        from(m in Mutation, where: m.target_scope == ^("work:" <> c.work.id)),
        :count
      )

  defp character_count(c),
    do: Repo.aggregate(from(ch in Character, where: ch.work_id == ^c.work.id), :count)

  defp facts(c) do
    %{
      mutations: mutation_count(c),
      pending: WorkSessionRepo.adoption_inbox(c.work.id),
      behavior: WorkSessionRepo.latest_behavior_snapshot(c.work.id, c.session.id),
      receipts: Repo.all(from(r in AuthorActionReceipt, where: r.work_id == ^c.work.id)),
      transcript: MemoryLog.transcript(c.session.id),
      traces: TraceRepository.list_by_workspace(c.work.id)
    }
  end
end
