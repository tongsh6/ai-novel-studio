defmodule NovelApplication.ReviewDispatch do
  @moduledoc "作品核对的本机调度。事务已保存工作，通知只负责唤醒。前台创作随时可取回模型。"
  use GenServer
  require Logger
  alias NovelAgent.Provider.CancellationToken
  alias NovelApplication.WorkReview
  alias NovelPersistence.WorkReviewQueue, as: Queue

  @merge_ms 800
  defstruct [:timer, :running, owners: %{}]

  def start_link(_) do
    if Application.get_env(:novel_application, :review_dispatch, :automatic) == :automatic,
      do: GenServer.start_link(__MODULE__, [], name: __MODULE__),
      else: :ignore
  end

  def wake, do: GenServer.cast(__MODULE__, :wake)
  def configured, do: GenServer.cast(__MODULE__, :configured)
  def foreground, do: GenServer.cast(__MODULE__, {:busy, self()})
  def waiting, do: GenServer.cast(__MODULE__, {:idle, self()})

  @impl true
  def init(_) do
    Process.flag(:trap_exit, true)
    {:ok, schedule(%__MODULE__{}, @merge_ms)}
  end

  @impl true
  def handle_cast(:wake, state), do: {:noreply, schedule(state, @merge_ms)}

  def handle_cast(:configured, state) do
    Queue.resume()
    {:noreply, schedule(state, @merge_ms)}
  end

  def handle_cast({:busy, pid}, state) do
    if state.running, do: CancellationToken.cancel(state.running.token, :foreground)
    owners = Map.put_new_lazy(state.owners, pid, fn -> Process.monitor(pid) end)
    {:noreply, %{state | owners: owners}}
  end

  def handle_cast({:idle, pid}, state), do: {:noreply, release_owner(state, pid)}

  defp release_owner(state, pid) do
    {monitor, owners} = Map.pop(state.owners, pid)
    if monitor, do: Process.demonitor(monitor, [:flush])
    schedule(%{state | owners: owners}, @merge_ms)
  end

  defp schedule(%{running: running, owners: owners} = state, _)
       when not is_nil(running) or map_size(owners) > 0, do: state

  defp schedule(state, ms) do
    if state.timer, do: Process.cancel_timer(state.timer)
    %{state | timer: :erlang.start_timer(ms, self(), :poll)}
  end

  @impl true
  def handle_info({:timeout, timer, :poll}, %{timer: timer} = state) do
    state = %{state | timer: nil}
    if map_size(state.owners) == 0, do: {:noreply, take(state)}, else: {:noreply, state}
  end

  def handle_info({:timeout, _, :poll}, state), do: {:noreply, state}

  def handle_info({ref, result}, %{running: %{task: %Task{ref: ref}}} = state) do
    Process.demonitor(ref, [:flush])
    {:noreply, completed(state, result)}
  end

  def handle_info({:DOWN, ref, :process, _, _}, %{running: %{task: %Task{ref: ref}}} = state),
    do: {:noreply, completed(state, {:error, :retry})}

  def handle_info({:DOWN, _, :process, pid, _}, state), do: {:noreply, release_owner(state, pid)}
  def handle_info({:EXIT, _, _}, state), do: {:noreply, state}

  defp take(state) do
    case Queue.claim() do
      nil ->
        case Queue.next_time() do
          nil -> state
          at -> schedule(state, max(at - System.system_time(:millisecond), @merge_ms))
        end

      batch ->
        {:ok, token} = CancellationToken.start_link()

        task =
          Task.Supervisor.async_nolink(NovelApplication.BackgroundTaskSupervisor, fn ->
            WorkReview.run(batch, &WorkReview.local_request(&1, token))
          end)

        %{state | running: %{token: token, task: task, batch: batch}}
    end
  end

  defp completed(%{running: %{batch: batch, token: token}} = state, result) do
    case result do
      {:ok, outcomes} ->
        if :retry in outcomes, do: Logger.warning("部分作品整理未完成，将单独重试")

      {:error, :lease_lost} ->
        Queue.release(batch, :yield)

      {:error, reason} ->
        disposition = if CancellationToken.cancelled?(token), do: :yield, else: reason
        Queue.release(batch, disposition)
        if disposition == :retry, do: Logger.warning("作品整理未完成，将按重试策略恢复")
    end

    GenServer.stop(token)

    Registry.dispatch(
      NovelApplication.AgentEventRegistry,
      {:workspace, batch.work_id},
      fn entries ->
        for {pid, _} <- entries, do: send(pid, {:work_reviewed, batch.work_id})
      end
    )

    schedule(%{state | running: nil}, @merge_ms)
  end

  @impl true
  def terminate(_, %{running: nil}), do: :ok

  def terminate(_, %{running: active}) do
    CancellationToken.cancel(active.token, :shutdown)
    Task.shutdown(active.task, :brutal_kill)
    Queue.release(active.batch, :yield)
    GenServer.stop(active.token)
  end
end
