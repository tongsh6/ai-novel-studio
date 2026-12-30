defmodule NovelApplication.ReviewDispatch do
  @moduledoc "已提交的作品核对按处理范围独立领取；真实模型资源由传输准入协调。"
  use GenServer
  require Logger
  alias NovelAgent.Provider.{CancellationToken, Gateway, ModelAdmission}
  alias NovelApplication.{AuthoringHooks, WorkReview}
  alias NovelPersistence.WorkReviewQueue, as: Queue

  @merge_ms 800
  defstruct [:timer, running: %{}]

  def start_link(_) do
    if Application.get_env(:novel_application, :review_dispatch, :automatic) == :automatic,
      do: GenServer.start_link(__MODULE__, [], name: __MODULE__),
      else: :ignore
  end

  def wake, do: GenServer.cast(__MODULE__, :wake)
  def configured, do: GenServer.cast(__MODULE__, :configured)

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

  defp schedule(state, ms) do
    if state.timer, do: Process.cancel_timer(state.timer)
    %{state | timer: :erlang.start_timer(ms, self(), :poll)}
  end

  @impl true
  def handle_info({:timeout, timer, :poll}, %{timer: timer} = state),
    do: {:noreply, take(%{state | timer: nil})}

  def handle_info({:timeout, _, :poll}, state), do: {:noreply, state}

  def handle_info({ref, result}, %{running: running} = state) when is_map_key(running, ref) do
    Process.demonitor(ref, [:flush])
    {:noreply, completed(state, ref, result)}
  end

  def handle_info({:DOWN, ref, :process, _, _}, %{running: running} = state)
      when is_map_key(running, ref),
      do: {:noreply, completed(state, ref, {:error, :retry})}

  def handle_info({:EXIT, _, _}, state), do: {:noreply, state}

  defp model_kinds, do: AuthoringHooks.kinds(:model)
  defp direct_kinds, do: AuthoringHooks.kinds(:direct)

  # The application may prepare one background item for each conflicting frozen route.
  # Only the transport grants model use. Direct work neither waits for nor owns a model.
  defp take(state) do
    now = System.system_time(:millisecond)
    state = launch(state, Queue.claim(now, direct_kinds()), nil)
    selection = Gateway.select_route()

    state =
      if model_available?(state, selection.resource),
        do: launch(state, Queue.claim(now, model_kinds()), selection),
        else: state

    kinds =
      if model_available?(state, selection.resource),
        do: direct_kinds() ++ model_kinds(),
        else: direct_kinds()

    case Queue.next_time(now, kinds) do
      nil -> state
      at -> schedule(state, max(at - now, @merge_ms))
    end
  end

  defp model_available?(state, resource) do
    Enum.all?(state.running, fn
      {_, %{selection: nil}} ->
        true

      {_, %{selection: %{resource: other}}} ->
        not (resource == nil and other == nil) and not ModelAdmission.conflict?(resource, other)
    end)
  end

  defp launch(state, nil, _selection), do: state

  defp launch(state, batch, selection) do
    token =
      if selection do
        {:ok, token} = CancellationToken.start_link()
        token
      end

    task =
      Task.Supervisor.async_nolink(NovelApplication.BackgroundTaskSupervisor, fn ->
        WorkReview.run(batch, &WorkReview.local_request(&1, token, &2, selection))
      end)

    put_in(state.running[task.ref], %{
      token: token,
      task: task,
      batch: batch,
      selection: selection
    })
  end

  defp completed(state, ref, result) do
    {%{batch: batch, token: token}, running} = Map.pop(state.running, ref)

    case result do
      {:ok, :retry} ->
        Logger.warning("作品整理未完成，将单独重试")

      {:ok, _} ->
        :ok

      {:error, :lease_lost} ->
        Queue.release(batch, :yield)

      {:error, reason} ->
        disposition = if CancellationToken.cancelled?(token), do: :yield, else: reason
        Queue.release(batch, disposition)
        if disposition == :retry, do: Logger.warning("作品整理未完成，将按重试策略恢复")
    end

    if token, do: GenServer.stop(token)
    schedule(%{state | running: running}, @merge_ms)
  end

  @impl true
  def terminate(_, %{running: running}) do
    for {_, active} <- running, do: CancellationToken.cancel(active.token, :shutdown)

    for {_, active} <- running do
      Task.shutdown(active.task, :brutal_kill)
      Queue.release(active.batch, :yield)
      if active.token, do: GenServer.stop(active.token)
    end

    :ok
  end
end
