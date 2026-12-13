defmodule NovelApplication do
  @moduledoc """
  Application 层根模块，提供 Provider 运行时配置入口。
  """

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
  def configure_provider(attrs) when is_map(attrs) do
    with {:ok, _} = result <- Gateway.configure_provider(attrs) do
      NovelApplication.ReviewDispatch.configured()
      result
    end
  end

  @spec test_provider(map()) ::
          {:ok, %{provider: atom(), model: String.t() | nil}} | {:error, map()}
  def test_provider(attrs) when is_map(attrs), do: Gateway.test_provider(attrs)

  @spec provider_models(map()) ::
          {:ok, %{provider: atom(), models: [map()]}} | {:error, map()}
  def provider_models(attrs) when is_map(attrs), do: Gateway.provider_models(attrs)
end
