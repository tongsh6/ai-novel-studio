defmodule NovelApplication.TestAuthoringSessionFixtures do
  @moduledoc """
  Persist and restore explicit canonical session segments for recovery and
  history tests. Use the actual checkpoint and persistence owners; never
  start a run, infer a terminal status, or fabricate a replay result.
  """

  @doc "从会话 canonical 存储重建本 run 执行段（B81 CP1）。"
  def persisted_transcript(run_or_id) do
    run =
      if is_binary(run_or_id),
        do: NovelPersistence.AgentRunLog.get_run(run_or_id),
        else: run_or_id

    {:ok, transcript, :session_segment} = NovelApplication.AuthoringCheckpoint.restore(run, nil)
    transcript
  end

  @doc "按 run 读取会话执行段（段头 + 消息）。"
  def persisted_segment(run_id) do
    {:ok, segment} = NovelPersistence.AuthoringSessionLog.fetch_run_segment(run_id)
    segment
  end

  @doc """
  把内存 canonical 播种为真实 run 的会话段（恢复/回查夹具，不启动执行）。

  既有 run 沿用已持久化状态；创建新 run 必须显式传入 status，活动历史不得
  被缺省当作已完成。显式 status 也可推进交错写入夹具的真实运行状态。
  """
  def append_segment!(transcript, opts \\ []) do
    {:ok, segment} =
      NovelApplication.AuthoringCheckpoint.encode_segment_for_write(transcript)

    {:ok, _state} =
      NovelPersistence.Repo.transaction(fn ->
        record = fixture_run!(transcript.run, opts)
        {:ok, state} = NovelPersistence.AuthoringSessionLog.append_run(record, segment)
        state
      end)

    :ok
  end

  defp fixture_run!(run, opts) do
    case NovelPersistence.AgentRunLog.get_run(run.run_id) do
      nil ->
        status = Keyword.fetch!(opts, :status)

        attrs = %{
          id: run.run_id,
          workspace_id: run.workspace_id,
          work_id: run.work_id,
          session_id: run.session_id,
          parent_turn_ref: run.parent_turn_ref,
          origin_frame_ref: "fixture:" <> run.parent_turn_ref,
          run_mode: "bounded",
          profile_ref: "judgment_loop_v1",
          status: status,
          phase: fixture_phase(status)
        }

        {:ok, record} = NovelPersistence.AgentRunLog.upsert_run(attrs)
        record

      record ->
        case Keyword.fetch(opts, :status) do
          :error ->
            record

          {:ok, status} ->
            {:ok, updated} =
              NovelPersistence.AgentRunLog.upsert_run(%{
                id: record.id,
                status: status,
                phase: fixture_phase(status)
              })

            updated
        end
    end
  end

  defp fixture_phase(status) when status in ~w(completed cancelled failed), do: "stopped"
  defp fixture_phase(_status), do: "executing"
end
