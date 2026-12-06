defmodule NovelApplication.AuthoringAgent do
  @moduledoc """
  统一单主 Agent 运行时（Codex-isomorphic 原生循环）。

  每轮对话启动一个受 `NovelApplication.AgentRunSupervisor` 监督的 GenServer：
  1. 从 `SessionHistory` 加载会话级 canonical 历史 + 最小可信底座 + 本轮作者原话；
  2. 在有界步数内循环调用 `NovelAgent.Provider.Gateway.execute/4`；
  3. 原生执行模型返回的 tool_calls（只读探索 / 暂定提案 / 向作者提问）；
  4. 实时通过 `AgentEventRegistry` 推送 `%AgentEvent{}` 与 `agent_run_state`；
  5. 终态或等待作者时落库 canonical 历史与 `TurnResult` 并广播给前端。
  """

  use GenServer, restart: :temporary

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.{CancellationToken, Gateway, InferenceParams}
  alias NovelApplication.AuthorVisible.Presenter
  alias NovelApplication.{AgentTools, SessionHistory, WorkSessionService}
  alias NovelCommon.Contracts.AgentEvent
  alias NovelCommon.RequestIR
  alias NovelFoundation.ID
  alias NovelPersistence.InteractionRepo

  @default_max_steps 8
  @awaiting_author_timeout_ms 30 * 60 * 1_000

  defstruct [
    :run_id,
    :work_id,
    :session_id,
    :turn_id,
    :goal_text,
    :max_steps,
    :cancel_token,
    :open_question,
    :last_turn_result,
    goal_version: 1,
    status: "running",
    phase: "thinking",
    step_count: 0,
    event_seq: 0,
    events: [],
    history_messages: [],
    new_messages: [],
    artifacts: [],
    steer_queue: []
  ]

  # ── Public API ────────────────────────────────────────────────

  @doc "订阅指定作品的实时运行事件（`:agent_event` / `:agent_run_state` / `:turn_result`）。"
  @spec subscribe(String.t()) :: {:ok, pid()} | {:error, term()}
  def subscribe(work_id) when is_binary(work_id) do
    Registry.register(NovelApplication.AgentEventRegistry, {:workspace, work_id}, [])
  end

  @doc "发起新一轮主 Agent 创作对话。"
  @spec start_turn(map()) :: {:ok, map()} | {:error, term()}
  def start_turn(params) when is_map(params) do
    work_id = field(params, :work_id)
    text = String.trim(to_string(field(params, :text) || ""))
    turn_id = field(params, :turn_id) || ID.unique("turn")
    sync? = field(params, :sync) == true

    with true <- (is_binary(work_id) and work_id != "") || {:error, :work_id_required},
         true <- text != "" || {:error, :empty_message},
         {:ok, session_id} <- resolve_session_id(work_id, field(params, :session_id)) do
      {:ok, _} =
        InteractionRepo.record_user_message(%{
          work_id: work_id,
          session_id: session_id,
          turn_id: turn_id,
          text: text,
          metadata: %{}
        })

      run_id = ID.unique("run")

      max_steps =
        parse_max_steps(
          field(params, :max_steps) || get_in(params, ["author_limits", "max_steps"])
        )

      init_args = %{
        run_id: run_id,
        work_id: work_id,
        session_id: session_id,
        turn_id: turn_id,
        text: text,
        max_steps: max_steps
      }

      if sync? do
        run_synchronously(init_args)
      else
        case DynamicSupervisor.start_child(
               NovelApplication.AgentRunSupervisor,
               {__MODULE__, init_args}
             ) do
          {:ok, pid} ->
            state = GenServer.call(pid, :begin)

            {:ok,
             %{run_id: run_id, turn_id: turn_id, session_id: session_id, agent_run_state: state}}

          {:error, reason} ->
            {:error, reason}
        end
      end
    end
  end

  @doc "回复处于 awaiting_author 状态的提问。"
  @spec answer_question(String.t(), map()) :: {:ok, map()} | {:error, term()}
  def answer_question(run_id, answer) when is_binary(run_id) and is_map(answer) do
    case lookup_pid(run_id) do
      {:ok, pid} -> GenServer.call(pid, {:answer_question, answer}, 30_000)
      :error -> {:error, :not_found}
    end
  end

  @doc "向运行中的 Agent 注入作者补充引导。"
  @spec steer(String.t(), String.t(), map()) :: {:ok, map()} | {:error, term()}
  def steer(run_id, text, opts \\ %{}) when is_binary(run_id) and is_binary(text) do
    trimmed = String.trim(text)

    if trimmed == "" do
      {:error, :steer_requires_text}
    else
      case lookup_pid(run_id) do
        {:ok, pid} -> GenServer.call(pid, {:steer, trimmed, opts}, 10_000)
        :error -> {:error, :not_found}
      end
    end
  end

  @doc "取消正在运行的 Agent。"
  @spec cancel(String.t()) :: {:ok, map()} | {:error, term()}
  def cancel(run_id) when is_binary(run_id) do
    case lookup_pid(run_id) do
      {:ok, pid} -> GenServer.call(pid, :cancel, 10_000)
      :error -> {:error, :not_found}
    end
  end

  @doc "显式压缩当前会话的 canonical 历史。"
  @spec compact_session(String.t(), String.t()) :: {:ok, map()}
  def compact_session(work_id, session_id) when is_binary(work_id) and is_binary(session_id) do
    existing = SessionHistory.load_messages(work_id, session_id)
    {compacted?, _all, added} = SessionHistory.maybe_compact(existing, force: true)

    if compacted? and added != [] do
      run_id = ID.unique("compact")

      {:ok, _} =
        SessionHistory.persist_messages(
          %{work_id: work_id, session_id: session_id, run_id: run_id, parent_turn_ref: run_id},
          added,
          %{kind: "manual_compaction"}
        )
    end

    {:ok, %{compacted: compacted?, added_checkpoints: length(added)}}
  end

  @doc "查询指定作品/会话下当前活跃的 Agent 运行状态。"
  @spec active_run_state(String.t(), String.t() | nil) :: map() | nil
  def active_run_state(work_id, session_id \\ nil) when is_binary(work_id) do
    NovelApplication.AgentRunRegistry
    |> Registry.select([{{:"$1", :"$2", :"$3"}, [], [{{:"$1", :"$2", :"$3"}}]}])
    |> Enum.find_value(fn {_run_id, pid, meta} ->
      if is_map(meta) and meta[:work_id] == work_id and
           (is_nil(session_id) or meta[:session_id] == session_id) and Process.alive?(pid) do
        try do
          GenServer.call(pid, :snapshot, 2_000)
        catch
          :exit, _ -> nil
        end
      end
    end)
  end

  @doc "断线补拉某 run 指定 sequence 之后的作者可见事件。"
  @spec events_since(String.t(), non_neg_integer()) :: [map()]
  def events_since(run_id, since_seq) when is_binary(run_id) do
    case lookup_pid(run_id) do
      {:ok, pid} ->
        try do
          GenServer.call(pid, {:events_since, since_seq}, 2_000)
        catch
          :exit, _ -> []
        end

      :error ->
        []
    end
  end

  # ── GenServer Lifecycle ───────────────────────────────────────

  def start_link(init_args) do
    via =
      {:via, Registry,
       {NovelApplication.AgentRunRegistry, init_args.run_id,
        %{work_id: init_args.work_id, session_id: init_args.session_id}}}

    GenServer.start_link(__MODULE__, init_args, name: via)
  end

  @impl true
  def init(args) do
    {:ok, build_initial_state(args)}
  end

  @impl true
  def handle_call(:begin, _from, state) do
    send(self(), :execute_step)
    {:reply, run_state_dto(state), state}
  end

  def handle_call(:snapshot, _from, state), do: {:reply, run_state_dto(state), state}

  def handle_call({:events_since, since_seq}, _from, state) do
    filtered =
      state.events
      |> Enum.filter(&(&1.sequence > since_seq))
      |> Enum.map(&serialize_event/1)

    {:reply, filtered, state}
  end

  def handle_call(:cancel, _from, state) do
    CancellationToken.cancel(state.cancel_token, :author_cancelled)
    state = finalize_cancelled(state)
    {:stop, :normal, {:ok, run_state_dto(state)}, state}
  end

  def handle_call({:steer, text, _opts}, _from, %{status: "running"} = state) do
    state = %{
      state
      | steer_queue: state.steer_queue ++ [text],
        goal_version: state.goal_version + 1
    }

    {:reply,
     {:ok,
      %{
        run_id: state.run_id,
        goal_version: state.goal_version,
        agent_run_state: run_state_dto(state)
      }}, state}
  end

  def handle_call({:steer, _text, _opts}, _from, state) do
    {:reply, {:error, :run_not_running}, state}
  end

  def handle_call({:answer_question, answer}, _from, %{status: "awaiting_author"} = state) do
    reply_text =
      String.trim(
        to_string(
          field(answer, :text) ||
            field(answer, :candidate_ref) ||
            get_in(answer, ["payload", "text"]) ||
            ""
        )
      )

    if reply_text == "" do
      {:reply, {:error, :answer_text_required}, state}
    else
      reply_turn_id = field(answer, :turn_id) || ID.unique("turn")

      {:ok, _} =
        InteractionRepo.record_user_message(%{
          work_id: state.work_id,
          session_id: state.session_id,
          turn_id: reply_turn_id,
          text: reply_text,
          metadata: %{"agent_run_id" => state.run_id}
        })

      user_msg =
        RequestIR.message(:user, :author, [RequestIR.text_block(reply_text)], %{
          source_refs: [%{ref: "author_answer:#{reply_turn_id}"}]
        })

      state =
        %{
          state
          | status: "running",
            phase: "thinking",
            open_question: nil,
            goal_version: state.goal_version + 1,
            history_messages: state.history_messages ++ [user_msg],
            new_messages: state.new_messages ++ [user_msg]
        }
        |> emit_event(:run_resumed, "已收到作者答复，继续创作。")
        |> broadcast_run_state()

      send(self(), :execute_step)
      {:reply, {:ok, %{run_id: state.run_id, agent_run_state: run_state_dto(state)}}, state}
    end
  end

  def handle_call({:answer_question, _answer}, _from, state) do
    {:reply, {:error, :not_awaiting_author}, state}
  end

  @impl true
  def handle_info(:execute_step, %{status: "running"} = state) do
    case step_once(state) do
      {:continue, next_state} ->
        send(self(), :execute_step)
        {:noreply, next_state}

      {:awaiting_author, next_state} ->
        {:noreply, next_state, @awaiting_author_timeout_ms}

      {:done, next_state} ->
        {:stop, :normal, next_state}
    end
  end

  def handle_info(:execute_step, state), do: {:noreply, state}

  def handle_info(:timeout, %{status: "awaiting_author"} = state) do
    {:stop, :normal, finalize_cancelled(state)}
  end

  # ── Synchronous Execution Path (Tests) ────────────────────────

  defp run_synchronously(args) do
    state = build_initial_state(args)

    final_state =
      Stream.iterate({:continue, state}, fn
        {:continue, s} -> step_once(s)
        other -> other
      end)
      |> Enum.find(fn {tag, _} -> tag != :continue end)
      |> elem(1)

    {:ok,
     %{
       run_id: final_state.run_id,
       turn_id: final_state.turn_id,
       session_id: final_state.session_id,
       agent_run_state: run_state_dto(final_state),
       turn_result: final_state.last_turn_result
     }}
  end

  # ── Core Native Tool-Calling Loop ─────────────────────────────

  defp build_initial_state(args) do
    existing = SessionHistory.load_messages(args.work_id, args.session_id)
    base_msgs = SessionHistory.minimal_base_messages(args.work_id, args.turn_id)

    user_msg =
      RequestIR.message(:user, :author, [RequestIR.text_block(args.text)], %{
        source_refs: [%{ref: "author_input:#{args.turn_id}"}]
      })

    initial_new = base_msgs ++ [user_msg]
    all_messages = existing ++ initial_new

    {:ok, cancel_token} = CancellationToken.start_link(%{run_id: args.run_id})

    %__MODULE__{
      run_id: args.run_id,
      work_id: args.work_id,
      session_id: args.session_id,
      turn_id: args.turn_id,
      goal_text: args.text,
      max_steps: args.max_steps,
      cancel_token: cancel_token,
      history_messages: all_messages,
      new_messages: initial_new
    }
    |> emit_event(:run_started, "开始处理本轮创作请求。")
    |> broadcast_run_state()
  end

  defp step_once(state) do
    cond do
      cancelled?(state) ->
        {:done, finalize_cancelled(state)}

      state.step_count >= state.max_steps ->
        {:done, finalize_completed(state, "已达到本轮最大工具步数，以上为当前阶段的全部候选与进展。")}

      true ->
        state = drain_steer_queue(state)
        state = maybe_auto_compact(state)
        state = %{state | step_count: state.step_count + 1, phase: "calling_model"}

        run_scope = %{
          run_id: state.run_id,
          workspace_id: state.work_id,
          work_id: state.work_id,
          session_id: state.session_id,
          parent_turn_ref: state.turn_id
        }

        ir =
          SessionHistory.build_request_ir(run_scope, state.history_messages, AgentTools.specs())

        with {:ok, prepared} <- RequestIR.select_supply(ir),
             {:ok, %{result: result, provider_run: provider_run}} <-
               call_provider(prepared, state) do
          handle_model_result(state, result, provider_run)
        else
          {:error, %{error: err}} ->
            {:done, finalize_failed(state, err)}

          {:error, reason} ->
            {:done, finalize_failed(state, reason)}
        end
    end
  end

  defp call_provider(prepared_ir, state) do
    run_id = state.run_id
    work_id = state.work_id

    event_sink = fn provider_event ->
      case provider_event do
        %{event_type: :content_delta, payload: %{delta: delta}}
        when is_binary(delta) and delta != "" ->
          broadcast(
            work_id,
            {:agent_event,
             %{
               event_id: ID.unique("evt"),
               run_id: run_id,
               run_ref: run_id,
               sequence: state.event_seq + 1,
               event_type: "provider_progress",
               visibility: "author",
               summary: "正在生成回复",
               payload: %{delta: delta}
             }}
          )

        _ ->
          :ok
      end
    end

    Gateway.execute(
      prepared_ir,
      nil,
      InferenceParams.new(),
      purpose: :conversation,
      owner_refs: %{work_id: work_id, session_id: state.session_id, run_id: run_id},
      event_sink: event_sink,
      cancellation_token: state.cancel_token
    )
  end

  defp handle_model_result(state, result, provider_run) do
    content = String.trim(to_string(result.content || ""))
    tool_calls = List.wrap(result.tool_calls)

    if tool_calls == [] do
      assistant_msg =
        if content == "" do
          nil
        else
          RequestIR.message(:assistant, :model, [RequestIR.text_block(content)])
        end

      state = append_canonical(state, List.wrap(assistant_msg))
      {:done, finalize_completed(state, content)}
    else
      execute_tool_calls(state, content, tool_calls, provider_run)
    end
  end

  defp execute_tool_calls(state, content, tool_calls, provider_run) do
    normalized_calls =
      Enum.map(tool_calls, fn tc ->
        %{
          call_id: to_string(field(tc, :id) || field(tc, :call_id) || ID.unique("call")),
          name: to_string(field(tc, :name) || ""),
          arguments: field(tc, :arguments) || %{}
        }
      end)

    text_blocks = if content == "", do: [], else: [RequestIR.text_block(content)]

    call_blocks =
      Enum.map(normalized_calls, fn tc ->
        RequestIR.tool_call_block(tc.name, tc.arguments, tc.call_id)
      end)

    assistant_msg = RequestIR.message(:assistant, :model, text_blocks ++ call_blocks)

    {state, obs_blocks, artifacts, question} =
      Enum.reduce(normalized_calls, {state, [], [], nil}, fn tc, {acc_state, obs, arts, q} ->
        label = Presenter.tool_label(tc.name)
        acc_state = emit_event(acc_state, :tool_started, "正在执行：#{label}", %{tool: tc.name})

        tool_out =
          AgentTools.execute(tc.name, tc.arguments, tc.call_id, %{
            work_id: acc_state.work_id,
            session_id: acc_state.session_id,
            turn_id: acc_state.turn_id
          })

        acc_state = emit_event(acc_state, :tool_completed, "已完成：#{label}", %{tool: tc.name})
        block = RequestIR.observation_block(tc.call_id, tool_out.observation)
        next_arts = if tool_out.artifact, do: arts ++ [tool_out.artifact], else: arts
        next_q = tool_out.question || q
        {acc_state, obs ++ [block], next_arts, next_q}
      end)

    tool_msg = RequestIR.message(:tool, :tool_result, obs_blocks)

    state =
      state
      |> append_canonical([assistant_msg, tool_msg])
      |> Map.update!(:artifacts, &(&1 ++ artifacts))

    if question do
      {:awaiting_author, pause_for_author_question(state, question, provider_run)}
    else
      {:continue, broadcast_run_state(%{state | phase: "thinking"})}
    end
  end

  defp pause_for_author_question(state, question, provider_run) do
    question_ref = ID.unique("q")
    provider_call_ref = (provider_run && provider_run.provider_call_ref) || ID.unique("call")

    author_question = %{
      "question_ref" => question_ref,
      "run_id" => state.run_id,
      "goal_version" => state.goal_version,
      "source_turn_ref" => state.turn_id,
      "question" => question["question"],
      "options" => question["options"],
      "status" => "open",
      "provider_call_ref" => provider_call_ref
    }

    actions = build_question_actions(state, author_question)

    turn_result =
      build_turn_result(state, %{
        status: "awaiting_author",
        phase: "awaiting_author",
        assistant_text: question["question"],
        available_actions: actions,
        author_question: author_question,
        runtime_live: true
      })

    persist_progress(state, turn_result)

    %{
      state
      | status: "awaiting_author",
        phase: "awaiting_author",
        open_question: author_question,
        last_turn_result: turn_result,
        new_messages: []
    }
    |> emit_event(:awaiting_author, "等待作者确认方向。")
    |> broadcast_turn_result(turn_result)
    |> broadcast_run_state()
  end

  defp finalize_completed(state, assistant_text) do
    text =
      cond do
        assistant_text != "" -> assistant_text
        state.artifacts != [] -> "已生成 #{length(state.artifacts)} 项待采纳候选，请查看并决定是否采纳。"
        true -> "本轮处理已完成。"
      end

    turn_result =
      build_turn_result(state, %{
        status: "completed",
        phase: "completed",
        assistant_text: text,
        available_actions: build_adoption_actions(state),
        runtime_live: false
      })

    persist_progress(state, turn_result)

    %{
      state
      | status: "completed",
        phase: "completed",
        last_turn_result: turn_result,
        new_messages: []
    }
    |> emit_event(:run_completed, "本轮创作已完成。")
    |> broadcast_turn_result(turn_result)
    |> broadcast_run_state()
  end

  defp finalize_cancelled(state) do
    turn_result =
      build_turn_result(state, %{
        status: "cancelled",
        phase: "cancelled",
        assistant_text: "本轮创作已取消。",
        available_actions: build_adoption_actions(state),
        runtime_live: false
      })

    persist_progress(state, turn_result)

    %{
      state
      | status: "cancelled",
        phase: "cancelled",
        last_turn_result: turn_result,
        new_messages: []
    }
    |> emit_event(:run_cancelled, "本轮创作已取消。")
    |> broadcast_turn_result(turn_result)
    |> broadcast_run_state()
  end

  defp finalize_failed(state, reason) do
    LogEmit.emit(:authoring_agent, :run, :error, %{
      run_id: state.run_id,
      work_id: state.work_id,
      reason: inspect(reason)
    })

    turn_result =
      build_turn_result(state, %{
        status: "failed",
        phase: "failed",
        assistant_text: Presenter.error_message(reason),
        available_actions: build_adoption_actions(state),
        runtime_live: false
      })

    persist_progress(state, turn_result)

    %{state | status: "failed", phase: "failed", last_turn_result: turn_result, new_messages: []}
    |> emit_event(:run_failed, Presenter.error_message(reason))
    |> broadcast_turn_result(turn_result)
    |> broadcast_run_state()
  end

  # ── Helpers ───────────────────────────────────────────────────

  defp persist_progress(state, turn_result) do
    if state.new_messages != [] do
      _ =
        SessionHistory.persist_messages(
          %{
            work_id: state.work_id,
            session_id: state.session_id,
            run_id: state.run_id,
            parent_turn_ref: state.turn_id
          },
          state.new_messages,
          %{status: state.status}
        )
    end

    {:ok, _} =
      InteractionRepo.record_turn_result(%{
        work_id: state.work_id,
        session_id: state.session_id,
        turn_id: state.turn_id,
        turn_result: turn_result
      })

    :ok
  end

  defp build_turn_result(state, opts) do
    cards = Enum.map(state.artifacts, &artifact_to_card/1)

    base = %{
      "schema_version" => "3.0",
      "turn_id" => state.turn_id,
      "phase" => opts.phase,
      "status" => opts.status,
      "assistant_message" => %{"text" => opts.assistant_text},
      "ui_cards" => cards,
      "available_actions" => opts.available_actions,
      "adoption_state" => %{
        "pending" => state.artifacts,
        "resolved" => []
      },
      "agent_run" => %{
        "run_id" => state.run_id,
        "run_mode" => "bounded",
        "status" => opts.status,
        "phase" => opts.phase,
        "parent_turn_ref" => state.turn_id,
        "runtime_live" => opts.runtime_live
      },
      "truthfulness" => %{
        "tool_called" => state.step_count > 1 or state.artifacts != [],
        "artifact_adopted" => false,
        "production_write_performed" => false
      },
      "produced_at" => DateTime.utc_now() |> DateTime.truncate(:second) |> DateTime.to_iso8601()
    }

    case Map.get(opts, :author_question) do
      nil -> base
      q -> Map.put(base, "author_question", q)
    end
  end

  defp artifact_to_card(art) do
    payload = art["payload"] || %{}
    body = payload["body"] || payload["content"] || payload["summary"] || Jason.encode!(payload)

    %{
      "card_type" => "result_card",
      "title" => art["title"] || "创作候选",
      "body" => to_string(body),
      "artifact_refs" => [art["artifact_id"]],
      "artifact_type" => art["artifact_type"],
      "tentative" => true
    }
  end

  defp build_adoption_actions(state) do
    Enum.flat_map(state.artifacts, fn art ->
      art_id = art["artifact_id"]

      [
        %{
          "action_id" => "accept:#{art_id}",
          "action_type" => "accept",
          "label_key" => "adoption.accept",
          "source_turn_ref" => state.turn_id,
          "target_ref" => art_id,
          "enabled" => true,
          "idempotency_key" => "accept:#{state.turn_id}:#{art_id}"
        },
        %{
          "action_id" => "edit_then_accept:#{art_id}",
          "action_type" => "edit_then_accept",
          "label_key" => "adoption.edit_then_accept",
          "source_turn_ref" => state.turn_id,
          "target_ref" => art_id,
          "enabled" => true,
          "idempotency_key" => "edit_accept:#{state.turn_id}:#{art_id}"
        },
        %{
          "action_id" => "discard:#{art_id}",
          "action_type" => "discard",
          "label_key" => "adoption.discard",
          "source_turn_ref" => state.turn_id,
          "target_ref" => art_id,
          "enabled" => true,
          "idempotency_key" => "discard:#{state.turn_id}:#{art_id}"
        }
      ]
    end)
  end

  defp build_question_actions(state, question) do
    q_ref = question["question_ref"]

    option_actions =
      question["options"]
      |> Enum.with_index(1)
      |> Enum.map(fn {opt, idx} ->
        %{
          "action_id" => "choice:#{q_ref}:#{idx}",
          "action_type" => "author_choice",
          "label_key" => "author_question.option",
          "source_turn_ref" => state.turn_id,
          "target_ref" => q_ref,
          "enabled" => true,
          "idempotency_key" => "choice:#{q_ref}:#{idx}",
          "question_ref" => q_ref,
          "expected_goal_version" => state.goal_version,
          "response_kind" => "choice",
          "label" => opt["label"],
          "candidate_ref" => opt["value"]
        }
      end)

    reply_action = %{
      "action_id" => "reply:#{q_ref}",
      "action_type" => "author_choice",
      "label_key" => "author_question.reply",
      "source_turn_ref" => state.turn_id,
      "target_ref" => q_ref,
      "enabled" => true,
      "idempotency_key" => "reply:#{q_ref}",
      "question_ref" => q_ref,
      "expected_goal_version" => state.goal_version,
      "response_kind" => "free_text"
    }

    option_actions ++ [reply_action]
  end

  defp drain_steer_queue(%{steer_queue: []} = state), do: state

  defp drain_steer_queue(%{steer_queue: notes} = state) do
    msgs =
      Enum.map(notes, fn note ->
        RequestIR.message(:user, :author, [RequestIR.text_block(note)], %{
          source_refs: [%{ref: "author_steer:#{ID.unique("steer")}"}]
        })
      end)

    %{state | steer_queue: []} |> append_canonical(msgs)
  end

  defp maybe_auto_compact(state) do
    case SessionHistory.maybe_compact(state.history_messages) do
      {true, all, added} ->
        %{state | history_messages: all, new_messages: state.new_messages ++ added}
        |> emit_event(:checkpoint_created, "已自动整理较早会话上下文。")

      _ ->
        state
    end
  end

  defp append_canonical(state, msgs) do
    %{
      state
      | history_messages: state.history_messages ++ msgs,
        new_messages: state.new_messages ++ msgs
    }
  end

  defp emit_event(state, event_type, summary, payload \\ %{}) do
    seq = state.event_seq + 1

    {:ok, event} =
      AgentEvent.new(%{
        event_id: ID.unique("evt"),
        run_ref: state.run_id,
        sequence: seq,
        event_type: event_type,
        visibility: :author,
        summary: summary,
        payload: payload,
        emitted_at: DateTime.utc_now()
      })

    broadcast(state.work_id, {:agent_event, serialize_event(event)})
    %{state | event_seq: seq, events: state.events ++ [event]}
  end

  defp broadcast_run_state(state) do
    broadcast(state.work_id, {:agent_run_state, run_state_dto(state)})
    state
  end

  defp broadcast_turn_result(state, turn_result) do
    broadcast(state.work_id, {:turn_result, turn_result})
    state
  end

  defp broadcast(work_id, message) do
    Registry.dispatch(NovelApplication.AgentEventRegistry, {:workspace, work_id}, fn entries ->
      for {pid, _} <- entries, do: send(pid, message)
    end)
  end

  defp run_state_dto(state) do
    %{
      "run_id" => state.run_id,
      "run_mode" => "bounded",
      "status" => state.status,
      "phase" => state.phase,
      "workspace_id" => state.work_id,
      "work_id" => state.work_id,
      "session_id" => state.session_id,
      "parent_turn_ref" => state.turn_id,
      "goal" => %{"text" => state.goal_text, "version" => state.goal_version},
      "pending_artifact_refs" => Enum.map(state.artifacts, & &1["artifact_id"]),
      "remaining_steps" => max(state.max_steps - state.step_count, 0),
      "runtime_live" => state.status in ["running", "awaiting_author"]
    }
  end

  defp serialize_event(%AgentEvent{} = e) do
    %{
      event_id: e.event_id,
      run_id: e.run_ref,
      run_ref: e.run_ref,
      sequence: e.sequence,
      event_type: Atom.to_string(e.event_type),
      visibility: Atom.to_string(e.visibility),
      summary: e.summary,
      payload: e.payload,
      emitted_at: e.emitted_at && DateTime.to_iso8601(e.emitted_at)
    }
  end

  defp cancelled?(state), do: CancellationToken.cancelled?(state.cancel_token)

  defp lookup_pid(run_id) do
    case Registry.lookup(NovelApplication.AgentRunRegistry, run_id) do
      [{pid, _meta}] when is_pid(pid) -> {:ok, pid}
      _ -> :error
    end
  end

  defp resolve_session_id(_work_id, sid) when is_binary(sid) and sid != "", do: {:ok, sid}

  defp resolve_session_id(work_id, _sid) do
    case WorkSessionService.ensure_active(work_id) do
      {:ok, session} -> {:ok, session.id}
      error -> error
    end
  end

  defp parse_max_steps(v) when is_integer(v) and v > 0, do: min(v, 20)
  defp parse_max_steps(_), do: @default_max_steps

  defp field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp field(_, _), do: nil
end
