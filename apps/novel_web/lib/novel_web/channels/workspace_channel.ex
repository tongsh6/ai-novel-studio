defmodule NovelWeb.WorkspaceChannel do
  @moduledoc """
  工作台实时通信通道：桥接桌面前端与 `NovelApplication`（统一主 Agent、采纳门禁、阅读投影、作品档案与导出）。
  """

  use Phoenix.Channel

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
  def join("workspace:" <> topic_id, params, socket) do
    work_id = resolve_join_work_id(topic_id, params)
    session_id = Map.get(params, "session_id")

    {effective_work_id, effective_session_id} =
      if is_binary(work_id) and work_id != "" do
        _ = WorkService.mark_opened(work_id)
        _ = AuthoringAgent.subscribe(work_id)

        resolved_session =
          case session_id do
            sid when is_binary(sid) and sid != "" ->
              sid

            _ ->
              case WorkSessionService.ensure_active(work_id) do
                {:ok, session} -> session.id
                _ -> nil
              end
          end

        {work_id, resolved_session}
      else
        {nil, nil}
      end

    socket =
      socket
      |> assign(:work_id, effective_work_id)
      |> assign(:session_id, effective_session_id)

    send(self(), :after_join)
    {:ok, %{work_id: effective_work_id, session_id: effective_session_id}, socket}
  end

  def join(_topic, _params, _socket), do: {:error, %{reason: "unauthorized"}}

  @impl true
  def handle_info(:after_join, socket) do
    if is_binary(socket.assigns[:work_id]) do
      case AuthoringAgent.active_run_state(socket.assigns.work_id, socket.assigns[:session_id]) do
        %{} = state -> push(socket, "agent_run_state", state)
        nil -> :ok
      end
    end

    {:noreply, socket}
  end

  def handle_info({:agent_event, event}, socket) do
    push(socket, "agent_event", event)
    {:noreply, socket}
  end

  def handle_info({:agent_run_state, state}, socket) do
    push(socket, "agent_run_state", state)
    {:noreply, socket}
  end

  def handle_info({:turn_result, turn_result}, socket) do
    push(socket, "turn_result", turn_result)
    {:noreply, socket}
  end

  def handle_info(_other, socket), do: {:noreply, socket}

  @impl true
  def handle_in("ping", payload, socket) do
    {:reply, {:ok, %{event: "pong", echo: payload}}, socket}
  end

  def handle_in("user_message", payload, socket) when is_map(payload) do
    work_id = effective_work_id(payload, socket)
    session_id = Map.get(payload, "session_id") || socket.assigns[:session_id]

    params =
      payload
      |> Map.put("work_id", work_id)
      |> Map.put("session_id", session_id)

    case AuthoringAgent.start_turn(params) do
      {:ok, res} ->
        socket =
          socket
          |> assign(:work_id, work_id)
          |> assign(:session_id, res.session_id)

        reply = %{
          received: true,
          turn_id: res.turn_id,
          run_id: res.run_id,
          run_mode: "bounded",
          agent_run_state: res.agent_run_state,
          runtime_live: true
        }

        {:reply, {:ok, reply}, socket}

      {:error, reason} ->
        {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  def handle_in("author_action", payload, socket) when is_map(payload) do
    action = Map.get(payload, "action") || payload
    work_id = effective_work_id(action, socket)
    session_id = Map.get(action, "session_id") || socket.assigns[:session_id]

    case Map.get(action, "action_type") do
      "author_choice" ->
        handle_author_choice(work_id, session_id, action, socket)

      _ ->
        case AdoptionService.handle_action(work_id || "", session_id, action) do
          {:ok, receipt} ->
            broadcast!(socket, "action_result", receipt)
            {:reply, {:ok, receipt}, socket}

          {:error, reason} ->
            {:reply, {:error, %{reason: format_reason(reason)}}, socket}
        end
    end
  end

  def handle_in("agent_command", payload, socket) when is_map(payload) do
    command = to_string(Map.get(payload, "command") || "")
    run_id = Map.get(payload, "run_id")
    work_id = effective_work_id(payload, socket)
    session_id = Map.get(payload, "session_id") || socket.assigns[:session_id]

    case command do
      "cancel" ->
        case run_id && AuthoringAgent.cancel(run_id) do
          {:ok, _state} ->
            {:reply, {:ok, %{received: true, run_id: run_id, command: "cancel"}}, socket}

          {:error, reason} ->
            {:reply, {:error, %{reason: format_reason(reason)}}, socket}

          nil ->
            {:reply, {:error, %{reason: "run_id_required"}}, socket}
        end

      "steer" ->
        text = to_string(Map.get(payload, "text") || "")

        case run_id && AuthoringAgent.steer(run_id, text, payload) do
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
                runtime_live: true
              }}, socket}

          {:error, reason} ->
            {:reply, {:error, %{reason: format_reason(reason)}}, socket}

          nil ->
            {:reply, {:error, %{reason: "run_id_required"}}, socket}
        end

      "compact" ->
        if is_binary(work_id) and is_binary(session_id) do
          {:ok, res} = AuthoringAgent.compact_session(work_id, session_id)
          {:reply, {:ok, Map.put(res, :received, true)}, socket}
        else
          {:reply, {:error, %{reason: "work_and_session_required"}}, socket}
        end

      other ->
        {:reply, {:error, %{reason: "unsupported_command:#{other}"}}, socket}
    end
  end

  def handle_in("agent_events_since", payload, socket) when is_map(payload) do
    run_id = to_string(Map.get(payload, "run_id") || "")
    since = parse_non_neg_int(Map.get(payload, "since_sequence"), 0)
    events = if run_id == "", do: [], else: AuthoringAgent.events_since(run_id, since)
    {:reply, {:ok, %{events: events}}, socket}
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
        {:ok, content} -> {:reply, {:ok, content}, socket}
        {:error, :not_found} -> {:reply, {:error, %{reason: "chapter_not_found"}}, socket}
      end
    else
      {:reply, _, _} = err -> err
      _ -> {:reply, {:error, %{reason: "chapter_id_required"}}, socket}
    end
  end

  def handle_in("get_writing_coordinate", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      session_id = Map.get(payload, "session_id") || socket.assigns[:session_id]

      turns =
        if is_binary(session_id) and session_id != "" do
          WorkSessionService.restore_channel_turn_results(work_id, session_id)
        else
          []
        end

      coord = ReadingProjectionService.current_writing_coordinate(work_id, turns)
      {:reply, {:ok, %{coordinate: coord}}, socket}
    end
  end

  def handle_in("get_work_profile", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, WorkArchiveService.profile(work_id)}, socket}
    end
  end

  def handle_in("get_characters", payload, socket) do
    with {:ok, work_id} <- require_work_id(payload, socket) do
      {:reply, {:ok, WorkArchiveService.characters(work_id)}, socket}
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

  defp handle_author_choice(work_id, session_id, action, socket) do
    payload = Map.get(action, "payload") || %{}
    run_id = Map.get(payload, "run_id") || active_run_id(work_id, session_id)
    turn_id = Map.get(payload, "submission_id") || ID.unique("turn")

    answer = %{
      turn_id: turn_id,
      text: Map.get(payload, "text") || Map.get(action, "candidate_ref") || "",
      candidate_ref: Map.get(action, "candidate_ref")
    }

    result =
      if is_binary(run_id) do
        case AuthoringAgent.answer_question(run_id, answer) do
          {:ok, res} -> {:ok, res}
          {:error, :not_found} -> fallback_start_turn(work_id, session_id, turn_id, answer.text)
          error -> error
        end
      else
        fallback_start_turn(work_id, session_id, turn_id, answer.text)
      end

    case result do
      {:ok, res} ->
        reply = %{
          received: true,
          action_status: "answered",
          turn_id: turn_id,
          run_id: res.run_id,
          agent_run_state: res.agent_run_state,
          runtime_live: true
        }

        {:reply, {:ok, reply}, socket}

      {:error, reason} ->
        {:reply, {:error, %{reason: format_reason(reason)}}, socket}
    end
  end

  defp fallback_start_turn(work_id, session_id, turn_id, text) do
    AuthoringAgent.start_turn(%{
      work_id: work_id,
      session_id: session_id,
      turn_id: turn_id,
      text: text
    })
  end

  defp active_run_id(work_id, session_id) when is_binary(work_id) do
    case AuthoringAgent.active_run_state(work_id, session_id) do
      %{"run_id" => id} -> id
      _ -> nil
    end
  end

  defp active_run_id(_, _), do: nil

  defp resolve_join_work_id(topic_id, params) do
    cond do
      is_binary(params["work_id"]) and params["work_id"] != "" -> params["work_id"]
      topic_id != "lobby" and topic_id != "" -> topic_id
      true -> nil
    end
  end

  defp effective_work_id(payload, socket) do
    case Map.get(payload, "work_id") do
      id when is_binary(id) and id != "" -> id
      _ -> socket.assigns[:work_id]
    end
  end

  defp require_work_id(payload, socket) do
    case effective_work_id(payload, socket) do
      id when is_binary(id) and id != "" -> {:ok, id}
      _ -> {:reply, {:error, %{reason: "work_id_required"}}, socket}
    end
  end

  defp parse_non_neg_int(v, _default) when is_integer(v) and v >= 0, do: v
  defp parse_non_neg_int(_, default), do: default

  defp format_reason(reason) when is_atom(reason), do: Atom.to_string(reason)
  defp format_reason(reason) when is_binary(reason), do: reason
  defp format_reason(reason), do: inspect(reason)
end
