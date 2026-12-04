defmodule NovelAgent.Provider.Splash do
  @moduledoc """
  Splash 本地推理 provider adapter（Splash App / `splash serve` 管理的本机服务）。

  Splash 负责本机模型的加载与卸载，并对外提供一个 **OpenAI 兼容入口**（默认
  `http://127.0.0.1:8000/v1`，`splash serve --port` 可改）。本 adapter 只连接这一个
  OpenAI 兼容入口：`/chat/completions` 与 `/models`，不管理引擎生命周期。

  ## 模型

  `NOVEL_SPLASH_MODEL` 未配置时 adapter **不向请求体发送 `model` 字段**，由 Splash 把
  请求路由到当前已加载模型（Splash 的 `/models` 是真实模型来源）；设置页刷新模型列表
  后由作者显式选择并保存模型 id。Splash 之后若切换加载模型，陈旧模型 id 会被 Splash 的
  `404 model ... not found` 如实拒绝，不静默改写。

  ## 认证

  Splash 默认无鉴权；如部署侧配置了访问 Key（`splash serve --api-key`），可经
  `NOVEL_SPLASH_API_KEY`（或运行时 provider 配置 api_key）携带
  `Authorization: Bearer <key>`。因此本 adapter 声明 `api_key_required: false`，且
  `health_check/1` 走真实 GET `/models` 探活，而不是只看本地配置。

  ## 思考控制

  Splash 接受请求级顶层 `reasoning_effort`（`"none"` 关闭思考，`low`/`medium`/`xhigh`
  等显式选择深度），不接受 `thinking` 对象——本 adapter 声明
  `thinking_style: :reasoning_effort`，任何情况下都不向 body 发送 `thinking` 字段。
  作者关思考（默认）→ 发 `"none"`。

  ## 端点

  与 Strata App 的固定统一入口不同，Splash 端口由本机 `splash serve --port`（或 Splash
  App）决定，因此端点可由作者在设置页配置（默认 `http://127.0.0.1:8000/v1`），部署侧
  也可用 `NOVEL_SPLASH_ENDPOINT` 覆盖。
  """

  use NovelAgent.Provider.OpenAICompatible,
    vendor: "splash",
    label: "Splash",
    default_endpoint: "http://127.0.0.1:8000/v1",
    # 模型由 Splash 管理：未配置时请求体不带 model，由服务路由当前加载模型。
    default_model: nil,
    env_key: "NOVEL_SPLASH_API_KEY",
    supports_thinking: true,
    api_key_required: false,
    thinking_style: :reasoning_effort

  alias NovelAgent.Provider.TimeoutPolicy

  @impl true
  def request_capacity(
        %__MODULE__{model: model, endpoint: endpoint, get_fn: get, http_fn: post} = state,
        "chat_completions",
        %{model: model} = body,
        request_opts
      )
      when is_binary(model) and model != "" and is_function(get, 2) and is_function(post, 3) do
    base = String.trim_trailing(endpoint, "/")
    timeout = TimeoutPolicy.probe_timeout(state.timeout)

    opts = [
      headers: Keyword.get(request_opts, :headers, []),
      receive_timeout: timeout,
      connect_timeout: timeout
    ]

    case model_window(get.(base <> "/models", opts), model) do
      nil ->
        %{quality: :unknown, reason: :model_capacity_unavailable}

      window ->
        count = post.(base <> "/chat/completions/count_tokens", body, opts)
        count_facts(count, window)
    end
  end

  def request_capacity(_state, _wire, _body, _opts),
    do: %{quality: :unknown, reason: :unbound_or_unsupported_request}

  defp model_window({:ok, status, %{"data" => models}}, model)
       when status in 200..299 and is_list(models) do
    case Enum.filter(models, &match?(%{"id" => ^model}, &1)) do
      [entry] ->
        values = Map.take(entry, ["context_length", "max_model_len"]) |> Map.values()

        case Enum.uniq(values) do
          [window] when is_integer(window) and window > 0 -> window
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp model_window(_result, _model), do: nil

  defp count_facts({:ok, status, %{"input_tokens" => tokens}}, window)
       when status in 200..299 and is_integer(tokens) and tokens >= 0,
       do: %{
         quality: :exact,
         input_tokens: tokens,
         context_window: window,
         source: :provider_count
       }

  defp count_facts(_result, window),
    do: %{quality: :unknown, context_window: window, reason: :count_unavailable}
end
