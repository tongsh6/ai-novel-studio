defmodule NovelApplication do
  @moduledoc """
  Application 层根模块：Provider 运行时配置外观与后台任务调度。
  """

  require NovelTelemetry.LogEmit

  alias NovelAgent.Provider.Gateway
  alias NovelApplication.AuthorVisible.Presenter
  alias NovelApplication.ContextPressure

  @spec provider_health() :: {:ok, map()} | {:error, map()}
  def provider_health do
    metadata = Presenter.provider_health_metadata(Gateway.provider_metadata())

    case Gateway.health_check() do
      :ok -> {:ok, metadata}
      {:error, error} -> {:error, Map.put(metadata, :error, error)}
    end
  end

  @spec provider_options() :: %{current_provider: atom(), providers: [map()]}
  def provider_options do
    options = Gateway.provider_options() |> Presenter.provider_options()

    providers =
      Enum.map(options.providers, fn provider ->
        Map.put(provider, :context_window, ContextPressure.window_info(to_string(provider.id)))
      end)

    %{options | providers: providers}
  end

  @spec configure_provider(map()) ::
          {:ok, %{provider: atom(), model: String.t() | nil}} | {:error, map()}
  def configure_provider(attrs) when is_map(attrs), do: Gateway.configure_provider(attrs)

  @spec test_provider(map()) ::
          {:ok, %{provider: atom(), model: String.t() | nil}} | {:error, map()}
  def test_provider(attrs) when is_map(attrs), do: Gateway.test_provider(attrs)

  @spec provider_models(map()) ::
          {:ok, %{provider: atom(), models: [map()]}} | {:error, map()}
  def provider_models(attrs) when is_map(attrs), do: Gateway.provider_models(attrs)

  @doc "失败容忍的后台任务执行（如正文采纳后自动生成章摘要）。"
  @spec start_background_task((-> any())) :: :ok
  def start_background_task(task) when is_function(task, 0) do
    observed = fn ->
      try do
        task.()
      rescue
        error ->
          NovelTelemetry.LogEmit.emit(:background_task, :run, :error, %{reason: inspect(error)})
          :error
      end
    end

    case Process.whereis(NovelApplication.BackgroundTaskSupervisor) do
      nil ->
        _ = observed.()
        :ok

      _pid ->
        case Task.Supervisor.start_child(NovelApplication.BackgroundTaskSupervisor, observed) do
          {:ok, _pid} ->
            :ok

          {:error, reason} ->
            NovelTelemetry.LogEmit.emit(:background_task, :start, :error, %{
              reason: inspect(reason)
            })

            :ok
        end
    end
  end
end
