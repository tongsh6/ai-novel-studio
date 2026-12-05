defmodule NovelApplication.CompactionRecord do
  @moduledoc """
  显式压缩的作者安全整理记录边界（VS-00L §16.2/§16.4；B87 R03）。

  只负责压缩成功后的三件事：构造 `checkpoint_created` 作者安全事件、与 checkpoint
  同一边界**先提交后发布**、投影作者可见回执。它不选择压缩范围、不读写 transcript、
  不改变运行状态；压缩派生仍由 `TranscriptCompaction` 负责。

  事件 payload 只含真实覆盖类别计数、来源显示名、原文导航坐标与保留项数；作者可见
  文案仍由前端 copy 渲染，导航坐标不作显示。事件与 checkpoint 必须共同成功：构造或
  提交失败都不广播、不推进内存，不允许无作者记录的整理单独生效。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelApplication.{
    AgentEventPublisher,
    AgentRunPersistence,
    AuthoringCheckpoint,
    AuthoringReplay,
    TranscriptCompaction
  }

  alias NovelCommon.Contracts.AgentEvent
  alias NovelCommon.RequestIR
  alias NovelDomain.AgentRun

  @doc """
  提交压缩结果并投影作者回执。

  `state` 是已合并压缩后 transcript 的 AgentRunServer 状态 map。成功返回
  `{:ok, receipt, committed_state}`（committed 的 event_sequence/events 已含新事件）；
  失败返回 `{:error, :checkpoint_persistence_failed}`，不发布、不推进内存。
  """
  @spec commit(map(), map(), map(), RequestIR.t() | nil) ::
          {:ok, map(), map()} | {:error, atom()}
  def commit(state, plan, compacted, expected_request \\ nil)

  def commit(%{run: %AgentRun{} = run} = state, plan, compacted, expected_request) do
    with {:ok, event} <- event(state, plan, compacted),
         :ok <- persist(run, state, [event], expected_request) do
      {:ok, receipt(plan, compacted), publish(state, event)}
    else
      {:error, reason} -> commit_error(reason, expected_request)
    end
  end

  def commit(_state, _plan, _compacted, _expected), do: {:error, :checkpoint_persistence_failed}

  @doc "作者可见回执：整理项数 + 摘要/省略说明/来源显示名（AuthoringReplay 投影）。"
  @spec receipt(map(), map()) :: map()
  def receipt(plan, compacted) do
    Map.merge(TranscriptCompaction.receipt(plan), author_view(compacted))
  end

  # ── 提交（同一 snapshot 边界）────────────────────────────────────────────

  # 显式压缩承诺可恢复历史：bounded/durable 都用同一 snapshot 事务提交 run、
  # 私有 checkpoint 与新增 author-safe 事件；这里**不能**使用运行日志的
  # best-effort 写入语义（提交失败必须不广播、不推进内存）。
  defp persist(%AgentRun{} = run, state, events, expected_request) do
    with {:ok, snapshot} <- AgentRunPersistence.snapshot(run, state, :compaction, events: events),
         snapshot =
           Map.put(
             snapshot,
             :authoring_validator,
             &AuthoringCheckpoint.validate_segment(&1, &2, expected_request)
           ),
         {:ok, _run} <- AgentRunPersistence.commit(snapshot) do
      :ok
    else
      {:error, reason} -> commit_error(reason, expected_request)
    end
  rescue
    error ->
      LogEmit.emit(:agent_run, :checkpoint_persistence, :error, %{
        run_id: run.run_id,
        error_type: inspect(error.__struct__)
      })

      {:error, :checkpoint_persistence_failed}
  catch
    :exit, _reason -> {:error, :checkpoint_persistence_failed}
  end

  # ── 发布（commit 成功后）────────────────────────────────────────────────

  # A prepared request that failed semantic/prefix validation is no longer an
  # admissible fallback. Storage exceptions still use the established failure
  # receipt; explicit/safe-point compaction keeps its original public contract.
  defp commit_error(%module{}, _expected)
       when module in [Exqlite.Error, DBConnection.ConnectionError, DBConnection.OwnershipError],
       do: {:error, :checkpoint_persistence_failed}

  defp commit_error(reason, %RequestIR{}) when is_atom(reason),
    do: {:error, reason}

  defp commit_error(_reason, %RequestIR{}),
    do: {:error, :maintenance_candidate_invalid}

  defp commit_error(_reason, nil), do: {:error, :checkpoint_persistence_failed}

  defp publish(state, event) do
    committed = %{state | event_sequence: event.sequence, events: state.events ++ [event]}
    AgentEventPublisher.publish(event, committed.run)
    committed
  end

  # ── 事件构造 / 作者可见投影 ─────────────────────────────────────────────

  # 覆盖数量与 receipt 共用规划器计数，不能让零工具的范围/讨论整理消失。
  # 真实来源坐标只用于既有 Interaction 原文导航，不含原文、调用号或模型私有内容。
  defp event(state, plan, compacted) do
    with %{session_id: session_id, turn_id: turn_id} = target <- Map.get(plan, :history_target),
         true <- session_id == state.run.session_id,
         true <- is_binary(turn_id) and String.trim(turn_id) != "",
         %{call_ids: call_ids, message_refs: message_refs} = covers <- Map.get(plan, :covers),
         true <- is_list(call_ids) and is_list(message_refs),
         counts <- TranscriptCompaction.counts(covers),
         covered when covered > 0 <- Enum.sum(Map.values(counts)) do
      sequence = state.event_sequence + 1
      view = author_view(compacted)

      payload =
        %{
          covered_counts: counts,
          history_target: Map.take(target, [:session_id, :turn_id]),
          sources: Map.get(view, :sources, [])
        }
        |> put_present(:retained_items, Map.get(plan, :retained_items))
        |> put_present(:scope, Map.get(plan, :scope))

      AgentEvent.new(%{
        event_id: "evt_#{state.run.run_id}_#{sequence}",
        run_ref: state.run.run_id,
        step_ref: state.run.current_step_ref,
        sequence: sequence,
        event_type: :checkpoint_created,
        visibility: :author,
        summary: "较早的 #{covered} 项创作过程已整理",
        reason_codes: ["transcript_compaction"],
        refs: [],
        payload: payload,
        emitted_at: DateTime.utc_now()
      })
    else
      _invalid -> {:error, :checkpoint_event_invalid}
    end
  end

  # 作者可见面只经既有 AuthoringReplay 边界投影：摘要、省略说明与来源显示名，
  # 不含 call_id、ref 原值、版本或 canonical 内容。
  defp author_view(compacted) do
    case compacted |> AuthoringReplay.checkpoint_summaries() |> List.last() do
      %{} = summary ->
        %{
          summary: Map.get(summary, :summary),
          omissions: Map.get(summary, :omissions, []),
          sources: Map.get(summary, :source_names, [])
        }

      nil ->
        %{}
    end
  end

  defp put_present(map, _key, nil), do: map
  defp put_present(map, key, value), do: Map.put(map, key, value)
end
