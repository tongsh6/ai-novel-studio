defmodule NovelCommon.RequestIR.Projection do
  @moduledoc """
  B71 CP2：Request IR v1 → Provider HTTP body 的投影入口（VS-00L §6）。

  规则（VS-00L §6.4）：
  - 投影无损；能力不足必须显式 `finite_mode` 或 `reject`，不得静默丢字段后宣称完整 AgentRun。
  - Provider 私有回放状态不进入 run 事实或默认 wire；只有来源 adapter 可按来源绑定回投。
  - 候选与作者控制事实沿实际工具回执和已提交的 application Scope 供应，不造额外模型或作者消息。
  """

  alias NovelCommon.RequestIR

  @targets %{
    "chat_completions" => NovelCommon.RequestIR.Projection.ChatCompletions,
    "anthropic_messages" => NovelCommon.RequestIR.Projection.AnthropicMessages,
    "responses_api" => NovelCommon.RequestIR.Projection.ResponsesAPI
  }

  @doc """
  按实际 adapter 的 wire 目标显式投影；target 由 adapter state 决定，不做默认 route 查询。
  """
  @spec project(RequestIR.t(), String.t(), keyword()) ::
          {:ok, map()} | {:error, term()}
  def project(ir, target, opts \\ [])

  def project(%RequestIR{supply: %{}} = request, target, opts) do
    module = Map.fetch!(@targets, target)

    case module.project(request, opts) do
      {:error, _reason} = error -> error
      body when is_map(body) -> {:ok, body}
    end
  end

  def project(%RequestIR{supply: nil}, _target, _opts), do: {:error, :unselected_request}
end
