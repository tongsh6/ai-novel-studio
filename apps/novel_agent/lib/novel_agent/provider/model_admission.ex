defmodule NovelAgent.Provider.ModelAdmission do
  @moduledoc "本机模型的单一请求准入点。领取归属与传输寿命分开；让路不等于释放。"
  use GenServer
  alias NovelAgent.Provider.CancellationToken

  def start_link(_), do: GenServer.start_link(__MODULE__, [], name: __MODULE__)

  def with_resource(%{model_resource: resource} = ctx, execute) when not is_nil(resource) do
    token = ctx[:cancellation_token]

    case CancellationToken.subscribe(token) do
      {:ok, subscription} ->
        ref = make_ref()

        try do
          :ok =
            GenServer.call(__MODULE__, {:request, ref, resource, ctx[:resource_priority], token})

          receive do
            {:model_granted, ^ref} ->
              if CancellationToken.cancelled?(token), do: :not_admitted, else: execute.(ref)

            {:provider_cancelled, ^subscription} ->
              :not_admitted
          end
        after
          GenServer.call(__MODULE__, {:release, ref})
          CancellationToken.unsubscribe(token, subscription)
          flush(ref, subscription)
        end

      {:error, _} ->
        :not_admitted
    end
  end

  def with_resource(_, execute), do: execute.(nil)

  # HTTP must bind the actual linked transport worker before allowing it to send.
  def bind_transport(nil, _pid), do: :ok
  def bind_transport(ref, pid), do: GenServer.call(__MODULE__, {:transport, ref, pid})

  @impl true
  def init(_), do: {:ok, %{active: %{}, waiting: []}}

  @impl true
  def handle_call({:request, ref, resource, priority, token}, {owner, _}, state) do
    request = %{
      ref: ref,
      resource: resource,
      priority: priority,
      token: token,
      owner: owner,
      owner_monitor: Process.monitor(owner),
      transport: nil
    }

    if priority == :foreground do
      for {_, active} <- state.active,
          active.priority == :background and conflict?(resource, active.resource),
          do: CancellationToken.cancel(active.token, :foreground)
    end

    {:reply, :ok, grant(%{state | waiting: state.waiting ++ [request]})}
  end

  def handle_call({:transport, ref, pid}, {owner, _}, state) do
    case state.active[ref] do
      %{owner: ^owner, transport: nil} = request ->
        bound = %{request | transport: {pid, Process.monitor(pid)}}
        {:reply, :ok, put_in(state.active[ref], bound)}

      _ ->
        {:reply, {:error, :lease_lost}, state}
    end
  end

  def handle_call({:release, ref}, {owner, _}, state) do
    next =
      case state.active[ref] do
        %{owner: ^owner} = request ->
          Process.demonitor(request.owner_monitor, [:flush])
          finish_owner(state, request)

        _ ->
          drop_waiting(state, &(&1.ref == ref and &1.owner == owner))
      end

    {:reply, :ok, grant(next)}
  end

  @impl true
  def handle_info({:DOWN, monitor, :process, _, _}, state) do
    next =
      case Enum.find(Map.values(state.active), &(&1.owner_monitor == monitor)) do
        nil ->
          case Enum.find(Map.values(state.active), &match?({_, ^monitor}, &1.transport)) do
            %{owner: nil, ref: ref} -> %{state | active: Map.delete(state.active, ref)}
            %{ref: ref} = request -> put_in(state.active[ref], %{request | transport: nil})
            nil -> drop_waiting(state, &(&1.owner_monitor == monitor))
          end

        request ->
          if request.transport, do: Process.exit(elem(request.transport, 0), :kill)
          finish_owner(state, request)
      end

    {:noreply, grant(next)}
  end

  defp finish_owner(state, %{transport: nil, ref: ref}),
    do: %{state | active: Map.delete(state.active, ref)}

  defp finish_owner(state, %{ref: ref} = request),
    do: put_in(state.active[ref], %{request | owner: nil, owner_monitor: nil})

  defp drop_waiting(state, matches) do
    {discarded, waiting} = Enum.split_with(state.waiting, matches)
    for request <- discarded, do: Process.demonitor(request.owner_monitor, [:flush])
    %{state | waiting: waiting}
  end

  defp grant(state) do
    ordered = Enum.sort_by(state.waiting, &if(&1.priority == :foreground, do: 0, else: 1))

    {active, blocked} =
      Enum.reduce(ordered, {state.active, []}, fn request, {active, blocked} ->
        if Enum.any?(Map.values(active) ++ blocked, &conflict?(request.resource, &1.resource)) do
          {active, blocked ++ [request]}
        else
          send(request.owner, {:model_granted, request.ref})
          {Map.put(active, request.ref, request), blocked}
        end
      end)

    %{state | active: active, waiting: blocked}
  end

  defp conflict?({service, left}, {service, right}),
    do: is_nil(left) or is_nil(right) or left == right

  defp conflict?(_, _), do: false

  defp flush(ref, subscription) do
    receive do
      {:model_granted, ^ref} -> flush(ref, subscription)
      {:provider_cancelled, ^subscription} -> flush(ref, subscription)
    after
      0 -> :ok
    end
  end
end
