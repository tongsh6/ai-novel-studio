defmodule NovelAgent.Application do
  @moduledoc """
  模型供应商执行层 OTP application，启动运行配置与遥测。
  """

  use Application

  require Logger

  @impl true
  def start(_type, _args) do
    NovelAgent.Telemetry.attach_all()

    children = [
      NovelAgent.Provider.RuntimeConfig,
      NovelAgent.Provider.ModelAdmission
    ]

    opts = [strategy: :one_for_one, name: NovelAgent.Supervisor]

    with {:ok, pid} <- Supervisor.start_link(children, opts) do
      Logger.info("[NovelAgent] Application started")
      {:ok, pid}
    end
  end
end
