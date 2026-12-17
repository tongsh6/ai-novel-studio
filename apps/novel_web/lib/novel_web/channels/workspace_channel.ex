defmodule NovelWeb.WorkspaceChannel do
  @moduledoc """
  工作台实时通信通道：桥接桌面前端与 `NovelApplication`（统一主 Agent、采纳门禁、阅读投影、作品档案与导出）。
  """

  use Phoenix.Channel

  @skip_question NovelApplication.QuestionWait.skip_command()

  alias NovelApplication.{
    AdoptionService,
    AuthoringAgent,
    ExportService,
    ReadingProjectionService,
    WorkArchiveService,
    WorkService,
    WorkSessionService
  }

  alias NovelFoundation.ID

  @impl true
  def join("workspace:" <> work_id, %{"work_id" => work_id, "session_id" => session_id}, socket)
      when is_binary(session_id) and session_id != "" and work_id != "" do
    case WorkSessionService.get(work_id, session_id) do
      %{} ->
        _ = WorkService.mark_opened(work_id)
        {:ok, _} = AuthoringAgent.subscribe(work_id)

        socket =
          socket
          |> assign(:work_id, work_id)
          |> assign(:session_id, session_id)
          |> assign(:runtime_cursor, nil)

        send(self(), :after_join)
        {:ok, %{work_id: work_id, session_id: session_id}, socket}

      nil ->
        {:error, %{reason: "session_not_found"}}
    end
  end

  def join(_topic, _params, _socket), do: {:error, %{reason: "scope_mismatch"}}

  @impl true
  def handle_info(:after_join, socket), do: {:noreply, attach_runtime(socket)}

  def handle_info(
        {:agent_event, %{session_id: sid, run_ref: run_id} = event},
        %{assigns: %{session_id: sid}} = socket
      ) do
    case socket.assigns.runtime_cursor do
      %{run_id: ^run_id, state_sequence: seq, event_sequence: delivered} = cursor
      when is_integer(seq) and event.sequence > delivered ->
        push(socket, "agent_runtime", %{kind: "event", event: event})
        {:noreply, assign(socket, :runtime_cursor, %{cursor | event_sequence: event.sequence})}

      %{run_id: ^run_id} ->
        {:noreply, socket}

      _ ->
        {:noreply, attach_runtime(socket, run_id)}
    end
  end

  def handle_info(
        {:agent_run_state, %{"session_id" => sid, "run_id" => run_id} = state},
        %{assigns: %{session_id: sid}} = socket
      ) do
    case socket.assigns.runtime_cursor do
      %{run_id: ^run_id, state_sequence: delivered} = cursor when is_integer(delivered) ->
        if state["state_sequence"] > delivered do
          push(socket, "agent_runtime", %{kind: "state", state: state})

          {:noreply,
           assign(socket, :runtime_cursor, %{
             cursor
             | state_sequence: state["state_sequence"],
               live: state["runtime_live"]
           })}
        else
          {:noreply, socket}
        end

      _ ->
        {:noreply, attach_runtime(socket, run_id)}
    end
  end

  def handle_info(
        {:DOWN, ref, :process, _pid, _reason},
        %{assigns: %{runtime_cursor: %{monitor: ref, live: live}}} = socket
      ) do
    # A terminal result remains reviewable until a new owner takes over.
    # Losing an owner without a delivered terminal is not proof of completion.
    if live != false do
      push(socket, "agent_control_error", %{reason: "runtime_lost"})
    end

    {:noreply, socket |> assign(:runtime_cursor, nil) |> attach_runtime(nil, live == false)}
  end

  # The committed row is the authority, not its realtime delivery. The work-wide
  # inbox may change even when the author is browsing a different session.
  def handle_info({:turn_result, %{"agent_run" => %{"session_id" => sid}}}, socket) do
    push(socket, "session_facts_changed", %{kind: "result", session_id: sid})
    {:noreply, socket}
  end

  def handle_info({:work_reviewed, work}, socket) do
    if work == socket.assigns.work_id,
      do: push(socket, "session_facts_changed", %{kind: "work_review"})

    {:noreply, socket}
  end

  def handle_info({:work_decisions_changed, work}, socket) do
    if elem(scope(socket), 0) == work,
      do: push(socket, "session_facts_changed", %{kind: "work_decisions"})

    {:noreply, socket}
  end

  def handle_info({:session_facts_changed, sid}, socket) do
    push(socket, "session_facts_changed", %{kind: "author_input", session_id: sid})
    {:noreply, socket}
  end

  def handle_info(_other, socket), do: {:noreply, socket}

  @impl true
  def handle_in("ping", payload, socket) do
    {:reply, {:ok, %{event: "pong", echo: payload}}, socket}
  end

  def handle_in("get_submission_receipt", input, socket) when is_map(input) do
    action = input["author_action"]

    with true <- scope_matches?(input, socket) || {:error, :scope_mismatch},
         true <-
           is_nil(action) or
             (is_map(action) and is_map(action["payload"]) and
                action["action_type"] == "author_choice" and
                action["payload"]["run_id"] == input["run_id"]),
         answer = if(action, do: decode_answer(action)),
         {:ok, receipt} <- AuthoringAgent.submission_receipt(scope(socket), input, answer) do
      {:reply,
       {:ok,
        %{turn_id: receipt.turn_id, action_status: Map.get(receipt, :action_status, "received")}},
       socket}
    else
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
      _ -> {:reply, {:error, %{reason: "submission_conflict"}}, socket}
    end
  end

  def handle_in("user_message", payload, socket) when is_map(payload) do
    {work_id, session_id} = scope(socket)

    with true <- scope_matches?(payload, socket) || {:error, :scope_mismatch},
         {:ok, res} <-
           AuthoringAgent.start_turn(
             Map.merge(payload, %{
               "work_id" => work_id,
               "session_id" => session_id
             })
           ) do
      {:reply,
       {:ok,
        %{
          received: true,
          turn_id: res.turn_id,
          run_id: res.run_id,
          run_mode: "bounded",
          agent_run_state: res.agent_run_state,
          runtime_live: get_in(res.agent_run_state, ["runtime_live"]) == true
        }}, socket}
    else
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  def handle_in("author_action", payload, socket) when is_map(payload) do
    action = Map.get(payload, "action") || payload
    {work_id, session_id} = scope(socket)

    if scope_matches?(action, socket) do
      case Map.get(action, "action_type") do
        "author_choice" ->
          handle_author_choice(work_id, session_id, action, socket)

        _ ->
          case AdoptionService.handle_action(work_id, session_id, action) do
            {:ok, receipt} ->
              broadcast!(socket, "session_facts_changed", %{kind: "adoption"})
              {:reply, {:ok, receipt}, socket}

            {:error, reason} ->
              {:reply, {:error, %{reason: format_reason(reason)}}, socket}
          end
      end
    else
      {:reply, {:error, %{reason: "scope_mismatch"}}, socket}
    end
  end

  def handle_in("agent_command", payload, socket) when is_map(payload) do
    command = to_string(Map.get(payload, "command") || "")
    run_id = Map.get(payload, "run_id")
    scope = scope(socket)

    if not scope_matches?(payload, socket) do
      {:reply, {:error, %{reason: "scope_mismatch"}}, socket}
    else
      case command do
        @skip_question when is_binary(run_id) ->
          action = %{
            "action_type" => command,
            "question_ref" => payload["question_ref"],
            "expected_goal_version" => payload["expected_goal_version"]
          }

          case AuthoringAgent.skip_question(run_id, action, scope) do
            {:ok, _} ->
              {:reply, {:ok, %{received: true, command: command, run_id: run_id}}, socket}

            {:error, reason} ->
              {:reply, {:error, %{reason: format_reason(reason)}}, socket}
          end

        "resume_questions" when is_binary(run_id) ->
          case AuthoringAgent.resume_questions(run_id, scope) do
            {:ok, state} ->
              {:reply, {:ok, %{received: true, command: command, run_id: state["run_id"]}},
               attach_runtime(socket)}

            {:error, reason} ->
              {:reply, {:error, %{reason: format_reason(reason)}}, socket}
          end

        "cancel" ->
          case run_id && AuthoringAgent.cancel(run_id, scope) do
            {:ok, _state} ->
              {:reply, {:ok, %{received: true, run_id: run_id, command: "cancel"}}, socket}

            {:error, reason} ->
              {:reply, {:error, %{reason: format_reason(reason)}}, socket}

            nil ->
              {:reply, {:error, %{reason: "run_id_required"}}, socket}
          end

        "steer" ->
          text = to_string(Map.get(payload, "text") || "")

          case run_id && AuthoringAgent.steer(run_id, text, payload, scope) do
            {:ok, res} ->
              {:reply,
               {:ok,
                %{
                  received: true,
                  turn_id: Map.get(payload, "turn_id"),
                  run_id: res.run_id,
                  resolved_run_id: res.run_id,
                  goal_version: res.goal_version,
                  agent_run_state: res.agent_run_state,
                  runtime_live: get_in(res.agent_run_state, ["runtime_live"]) == true
                }}, socket}

            {:error, reason} ->
              {:reply, {:error, %{reason: format_reason(reason)}}, socket}

            nil ->
              {:reply, {:error, %{reason: "run_id_required"}}, socket}
          end

        "compact" ->
          {work_id, session_id} = scope

          case AuthoringAgent.start_compaction(work_id, session_id) do
            {:ok, %{operation_id: id, pid: pid, state: state}} ->
              # The initiating socket already has the authoritative start
              # snapshot; bind it before queued terminal notifications arrive.
              socket = socket |> watch_runtime(pid, id) |> deliver_snapshot(state, [])
              {:reply, {:ok, %{received: true, operation_id: id}}, socket}

            {:error, reason} ->
              {:reply, {:error, %{reason: format_reason(reason)}}, socket}
          end

        other ->
          {:reply, {:error, %{reason: "unsupported_command:#{other}"}}, socket}
      end
    end
  end

  def handle_in("get_toc", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, ReadingProjectionService.toc_for_display(work_id)}, socket}
    end
  end

  def handle_in("get_chapter_content", payload, socket) do
    chapter_id = Map.get(payload, "chapter_id")

    with {:ok, work_id} <- require_work_id(payload, socket),
         true <- is_binary(chapter_id) and chapter_id != "" do
      case ReadingProjectionService.chapter_content(chapter_id, work_id) do
        {:ok, content} ->
          {:reply,
           {:ok,
            Map.take(content, [
              :id,
              :work_id,
              :title,
              :reachable,
              :position_label,
              :word_count,
              :has_prose,
              :source_hash,
              :content
            ])}, socket}

        {:error, :not_found} ->
          {:reply, {:error, %{reason: "chapter_not_found"}}, socket}
      end
    else
      {:reply, _, _} = err -> err
      _ -> {:reply, {:error, %{reason: "chapter_id_required"}}, socket}
    end
  end

  def handle_in("get_candidate_materials", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket),
         id when is_binary(id) and id != "" <- payload["artifact_id"],
         {:ok, evidence} <- AdoptionService.materials(work_id, id) do
      {:reply, {:ok, evidence}, socket}
    else
      {:reply, _, _} = err -> err
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
      _ -> {:reply, {:error, %{reason: "artifact_id_required"}}, socket}
    end
  end

  def handle_in("get_work_profile", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {_, session_id} = scope(socket)
      {:reply, {:ok, WorkArchiveService.overview(work_id, session_id)}, socket}
    end
  end

  def handle_in("get_work_cover", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, %{work_id: work_id, cover: WorkArchiveService.cover(work_id)}}, socket}
    end
  end

  def handle_in("get_main_outline", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      outline = WorkArchiveService.profile(work_id) |> Map.take([:id, :main_outline_text])
      {:reply, {:ok, outline}, socket}
    end
  end

  def handle_in("get_work_decisions", payload, socket) do
    {_, session_id} = scope(socket)

    with {:ok, work_id} <- require_work_id(payload, socket),
         {:ok, page} <- WorkArchiveService.decisions(work_id, session_id, payload["selection"]) do
      {:reply, {:ok, Map.merge(page, %{work_id: work_id, session_id: session_id})}, socket}
    else
      {:reply, _, _} = error -> error
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  def handle_in("get_work_decision_source", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket),
         {:ok, original} <- WorkArchiveService.decision_source(work_id, payload["revision_ref"]) do
      {:reply,
       {:ok, %{work_id: work_id, revision_ref: payload["revision_ref"], original: original}},
       socket}
    else
      {:reply, _, _} = error -> error
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  def handle_in("find_prose_mentions", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket),
         {:ok, page} <- WorkArchiveService.mentions(work_id, payload["query"], payload["cursor"]) do
      {:reply, {:ok, page}, socket}
    else
      {:reply, _, _} = error -> error
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  def handle_in("get_character_passages", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket),
         {:ok, entries} <- WorkArchiveService.character_passages(work_id) do
      {:reply, {:ok, %{work_id: work_id, entries: entries}}, socket}
    else
      {:reply, _, _} = error -> error
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  def handle_in("get_characters", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, WorkArchiveService.character_directory(work_id)}, socket}
    end
  end

  def handle_in("get_foreshadowing", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, WorkArchiveService.foreshadowing(work_id)}, socket}
    end
  end

  def handle_in("get_rules", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, WorkArchiveService.rules(work_id)}, socket}
    end
  end

  def handle_in("get_work_stats", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, WorkArchiveService.stats(work_id)}, socket}
    end
  end

  def handle_in("export_work", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      task_id = ID.unique("export")
      export_dir = Map.get(payload, "export_dir")

      on_progress = fn progress, step ->
        push(socket, "task_state", %{
          task_id: task_id,
          task_type: "export_work",
          phase: "running",
          status: "running",
          progress: progress,
          step: step
        })
      end

      case ExportService.export(work_id, export_dir: export_dir, on_progress: on_progress) do
        {:ok, result} ->
          push(socket, "task_state", %{
            task_id: task_id,
            task_type: "export_work",
            phase: "completed",
            status: "completed",
            progress: 100,
            step: "导出完成"
          })

          {:reply, {:ok, result}, socket}

        {:error, reason} ->
          {:reply, {:error, %{reason: format_reason(reason)}}, socket}
      end
    end
  end

  defp decode_answer(action) do
    payload = Map.get(action, "payload") || %{}
    turn_id = Map.get(payload, "submission_id")

    %{
      turn_id: turn_id,
      text: Map.get(payload, "text") || Map.get(action, "candidate_ref") || "",
      candidate_ref: Map.get(action, "candidate_ref"),
      prose_edit: Map.get(payload, "prose_edit"),
      outline_edit: Map.get(payload, "outline_edit"),
      profile_edit: Map.get(payload, "profile_edit"),
      action_id: Map.get(action, "action_id"),
      question_ref: Map.get(payload, "question_ref"),
      expected_goal_version: Map.get(payload, "expected_goal_version"),
      source_turn_ref: Map.get(action, "source_turn_ref"),
      target_ref: Map.get(action, "target_ref")
    }
  end

  defp handle_author_choice(work_id, session_id, action, socket) do
    answer = decode_answer(action)
    run_id = get_in(action, ["payload", "run_id"])
    turn_id = answer.turn_id

    with true <- (is_binary(run_id) and is_binary(turn_id)) || {:error, :question_changed},
         {:ok, res} <- AuthoringAgent.answer_question(run_id, answer, {work_id, session_id}) do
      {:reply,
       {:ok,
        %{
          received: true,
          action_status: Map.get(res, :action_status, "answered"),
          turn_id: turn_id,
          run_id: res.run_id,
          agent_run_state: res.agent_run_state,
          runtime_live: get_in(res.agent_run_state, ["runtime_live"]) == true
        }}, socket}
    else
      {:error, reason} -> {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  # The channel owns delivery, not creation state. Initial and replacement
  # snapshots come from the actual registered process. Its mailbox orders both
  # cursors against the activities already included in that snapshot.
  defp attach_runtime(socket, expected_run \\ nil, keep_terminal \\ false) do
    case AuthoringAgent.runtime_owner(scope(socket)) do
      {pid, run_id} when is_nil(expected_run) or expected_run == run_id ->
        socket = watch_runtime(socket, pid, run_id)

        case AuthoringAgent.runtime_snapshot(pid) do
          %{state: state, events: events} ->
            deliver_snapshot(socket, state, events)

          {:error, reason} ->
            push(socket, "agent_control_error", %{reason: format_reason(reason)})
            socket
        end

      nil when is_nil(expected_run) ->
        socket = clear_runtime_watch(socket)

        unless keep_terminal do
          push(socket, "agent_runtime", %{kind: "snapshot", state: nil, events: []})
        end

        socket

      _ ->
        # A notification from a previous owner cannot take over the current one.
        socket
    end
  end

  defp watch_runtime(socket, pid, run_id) do
    socket
    |> clear_runtime_watch()
    |> assign(:runtime_cursor, %{
      run_id: run_id,
      monitor: Process.monitor(pid),
      state_sequence: nil,
      event_sequence: 0,
      live: nil
    })
  end

  defp deliver_snapshot(socket, state, events) do
    push(socket, "agent_runtime", %{kind: "snapshot", state: state, events: events})

    assign(socket, :runtime_cursor, %{
      socket.assigns.runtime_cursor
      | state_sequence: state["state_sequence"],
        event_sequence: (List.last(events) || %{sequence: 0}).sequence,
        live: state["runtime_live"]
    })
  end

  defp clear_runtime_watch(socket) do
    if socket.assigns.runtime_cursor do
      Process.demonitor(socket.assigns.runtime_cursor.monitor, [:flush])
    end

    assign(socket, :runtime_cursor, nil)
  end

  defp scope(socket), do: {socket.assigns.work_id, socket.assigns.session_id}

  defp scope_matches?(payload, socket) do
    {work_id, session_id} = scope(socket)

    Map.get(payload, "work_id", work_id) == work_id and
      Map.get(payload, "session_id", session_id) == session_id
  end

  defp require_work_id(payload, socket) do
    if scope_matches?(payload, socket),
      do: {:ok, socket.assigns.work_id},
      else: {:reply, {:error, %{reason: "scope_mismatch"}}, socket}
  end

  defp format_reason(reason) when is_atom(reason), do: Atom.to_string(reason)
  defp format_reason(reason) when is_binary(reason), do: reason
  defp format_reason(reason), do: inspect(reason)
end
