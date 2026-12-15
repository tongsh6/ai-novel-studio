# This file is responsible for configuring your umbrella
# and **all applications** and their dependencies with the
# help of the Config module.
#
# Note that all applications in your umbrella share the
# same configuration and dependencies, which is why they
# all use the same configuration file. If you want different
# configurations or dependencies per app, it is best to
# move said applications out of the umbrella.
import Config

config :logger,
  metadata: [
    workspace_id: nil,
    work_id: nil,
    session_id: nil,
    turn_id: nil,
    frame_id: nil,
    behavior_id: nil,
    decision_id: nil,
    tool_request_id: nil,
    current_step: nil,
    provider_call_ref: nil,
    provider_run_ref: nil
  ]

config :logger, :default_formatter,
  metadata: [
    :workspace_id,
    :work_id,
    :session_id,
    :turn_id,
    :frame_id,
    :behavior_id,
    :decision_id,
    :tool_request_id,
    :current_step,
    :provider_call_ref,
    :provider_run_ref
  ]

# ── B71 上下文维护（VS-00L §16.16 第 2 类入口；2026-11-04 作者批准方案 A）──
# 安全点按真实上下文压力自动整理较早的已完成创作过程：阈值只决定触发时机，
# 不决定整理范围；保留最近 K 项为运行策略参数，不向作者暴露。
# test 环境默认关闭（见 config/test.exs），专测用 Application.put_env 局部开启。
config :novel_application, :auto_maintenance,
  enabled: true,
  keep_recent_turns: 4

config :novel_application, :context_pressure, maintenance_ratio: 0.70

# ── Provider 通用配置 ──────────────────────────
# 各环境可通过 import_config "#{config_env()}.exs" 覆盖。
#
# B22（2026-10-22 作者拍板）：本地模型单次调用可能合法运行 10–60 分钟，**不再给
# 本地 provider 配置总时长 `timeout`**；存活判定由 NovelAgent.Provider.TimeoutPolicy
# 统一解析（流式 = 最长 wire 静默窗口；总时长兜底默认关闭）。云端 provider 的
# legacy `timeout` 仍作为静默窗口/非流式等待的兜底保留，但不再承担本地总时长杀灭。
llm_timeout_ms = System.get_env("NOVEL_LLM_TIMEOUT_MS", "300000") |> String.to_integer()

anthropic_timeout_ms =
  System.get_env("NOVEL_ANTHROPIC_TIMEOUT_MS", "#{llm_timeout_ms}") |> String.to_integer()

deepseek_timeout_ms =
  System.get_env("NOVEL_DEEPSEEK_TIMEOUT_MS", "#{llm_timeout_ms}") |> String.to_integer()

config :novel_agent, :provider, default: :lmstudio

config :novel_agent, NovelAgent.Provider.LMStudio,
  endpoint: System.get_env("NOVEL_LMSTUDIO_ENDPOINT", "http://localhost:1234/v1"),
  model: System.get_env("NOVEL_LMSTUDIO_MODEL", "qwen/qwen3.8-27b"),
  reasoning_effort: System.get_env("NOVEL_LMSTUDIO_REASONING_EFFORT"),
  # 存活时限见 TimeoutPolicy：本地 profile 默认"15 分钟无 wire 数据"才判挂死、
  # 无总时长杀灭；可用 NOVEL_LMSTUDIO_RESPONSE_TIMEOUT_MS /
  # NOVEL_LMSTUDIO_NON_STREAM_TIMEOUT_MS / NOVEL_LMSTUDIO_DEADLINE_TIMEOUT_MS 覆盖。
  # 缺陷九（2026-07-20）：无界生成由 max_tokens 预算兜住，换模型/量化后按
  # scripts/probe_run.sh 实测复核这个数字（见 InferenceParams moduledoc）。
  max_tokens: System.get_env("NOVEL_LMSTUDIO_MAX_TOKENS", "32000") |> String.to_integer()

# Strata —— Strata App 管理的本机统一推理后台（唯一一套，2026-10-22 方案修正）：
# 固定 OpenAI 兼容入口 http://127.0.0.1:47831/v1，App 负责引擎/模型的启动与切换。
# 模型由 App 管理：未设 NOVEL_STRATA_MODEL 时请求不带 model，由 App 路由到当前已
# 加载模型；设置页刷新 /models 后可由作者显式选择。端点不在设置页配置
# （descriptor supports_endpoint=false），NOVEL_STRATA_ENDPOINT 仅供部署侧覆盖。
# 思考控制走请求级顶层 reasoning_effort，thinking 默认 disabled → adapter 发 "none"。
config :novel_agent, NovelAgent.Provider.Strata,
  api_key: System.get_env("NOVEL_STRATA_API_KEY"),
  endpoint: System.get_env("NOVEL_STRATA_ENDPOINT", "http://127.0.0.1:47831/v1"),
  model: System.get_env("NOVEL_STRATA_MODEL"),
  thinking: System.get_env("NOVEL_STRATA_THINKING", "disabled"),
  reasoning_effort: System.get_env("NOVEL_STRATA_REASONING_EFFORT"),
  # 存活时限见 TimeoutPolicy（本地 profile，无总时长杀灭）。
  max_tokens: System.get_env("NOVEL_STRATA_MAX_TOKENS", "32000") |> String.to_integer()

# Splash —— Splash App / `splash serve` 管理的本机 OpenAI 兼容服务（默认
# http://127.0.0.1:8000/v1）。模型由 Splash 管理：未设 NOVEL_SPLASH_MODEL 时请求不带
# model，由服务路由到当前已加载模型；设置页刷新 /models 后可由作者显式选择。
# 与 Strata 不同，Splash 端口可由本机 `splash serve --port` 调整，因此端点允许作者在
# 设置页配置；部署侧可用 NOVEL_SPLASH_ENDPOINT 覆盖。默认无 Key，也支持部署侧访问 Key。
# 思考控制走请求级顶层 reasoning_effort，thinking 默认 disabled → adapter 发 "none"。
config :novel_agent, NovelAgent.Provider.Splash,
  api_key: System.get_env("NOVEL_SPLASH_API_KEY"),
  endpoint: System.get_env("NOVEL_SPLASH_ENDPOINT", "http://127.0.0.1:8000/v1"),
  model: System.get_env("NOVEL_SPLASH_MODEL"),
  thinking: System.get_env("NOVEL_SPLASH_THINKING", "disabled"),
  reasoning_effort: System.get_env("NOVEL_SPLASH_REASONING_EFFORT"),
  max_tokens: System.get_env("NOVEL_SPLASH_MAX_TOKENS", "32000") |> String.to_integer()

config :novel_agent, NovelAgent.Provider.Anthropic,
  api_key: System.get_env("NOVEL_ANTHROPIC_API_KEY"),
  model: System.get_env("NOVEL_ANTHROPIC_MODEL", "claude-sonnet-4-6"),
  timeout: anthropic_timeout_ms

config :novel_agent, NovelAgent.Provider.DeepSeek,
  api_key: System.get_env("NOVEL_DEEPSEEK_API_KEY"),
  endpoint: System.get_env("NOVEL_DEEPSEEK_ENDPOINT", "https://api.deepseek.com"),
  model: System.get_env("NOVEL_DEEPSEEK_MODEL", "deepseek-v4-flash"),
  timeout: deepseek_timeout_ms,
  max_tokens: System.get_env("NOVEL_DEEPSEEK_MAX_TOKENS", "16000") |> String.to_integer(),
  thinking: System.get_env("NOVEL_DEEPSEEK_THINKING", "disabled"),
  reasoning_effort: System.get_env("NOVEL_DEEPSEEK_REASONING_EFFORT")

# ── OpenAI 兼容供应商矩阵 ──
# OpenAI（API Key / 订阅两种认证方式）、Minimax、智谱、Kimi、Gemini 均经 OpenAI 兼容协议接入。
# 端点/模型可经 env 覆盖；API Key 由桌面 secret 存储或 env 提供，默认不在仓库内固化 secret。
config :novel_agent, NovelAgent.Provider.OpenAI,
  api_key: System.get_env("NOVEL_OPENAI_API_KEY"),
  endpoint: System.get_env("NOVEL_OPENAI_ENDPOINT", "https://api.openai.com/v1"),
  model: System.get_env("NOVEL_OPENAI_MODEL", "gpt-4o-mini"),
  timeout: llm_timeout_ms

config :novel_agent, NovelAgent.Provider.OpenAISubscription,
  api_key: System.get_env("NOVEL_OPENAI_SUBSCRIPTION_TOKEN"),
  endpoint: System.get_env("NOVEL_OPENAI_SUBSCRIPTION_ENDPOINT", "https://api.openai.com/v1"),
  model: System.get_env("NOVEL_OPENAI_SUBSCRIPTION_MODEL", "gpt-4o-mini"),
  timeout: llm_timeout_ms

config :novel_agent, NovelAgent.Provider.Minimax,
  api_key: System.get_env("NOVEL_MINIMAX_API_KEY"),
  endpoint: System.get_env("NOVEL_MINIMAX_ENDPOINT", "https://api.minimax.io/v1"),
  model: System.get_env("NOVEL_MINIMAX_MODEL", "MiniMax-Text-01"),
  timeout: llm_timeout_ms

config :novel_agent, NovelAgent.Provider.MinimaxCN,
  api_key: System.get_env("NOVEL_MINIMAX_CN_API_KEY"),
  endpoint: System.get_env("NOVEL_MINIMAX_CN_ENDPOINT", "https://api.minimaxi.com/v1"),
  model: System.get_env("NOVEL_MINIMAX_CN_MODEL", "MiniMax-Text-01"),
  timeout: llm_timeout_ms

config :novel_agent, NovelAgent.Provider.Zhipu,
  api_key: System.get_env("NOVEL_ZHIPU_API_KEY"),
  endpoint: System.get_env("NOVEL_ZHIPU_ENDPOINT", "https://open.bigmodel.cn/api/paas/v4"),
  model: System.get_env("NOVEL_ZHIPU_MODEL", "glm-4"),
  timeout: llm_timeout_ms

config :novel_agent, NovelAgent.Provider.Kimi,
  api_key: System.get_env("NOVEL_KIMI_API_KEY"),
  endpoint: System.get_env("NOVEL_KIMI_ENDPOINT", "https://api.moonshot.cn/v1"),
  model: System.get_env("NOVEL_KIMI_MODEL", "moonshot-v1-8k"),
  timeout: llm_timeout_ms

config :novel_agent, NovelAgent.Provider.Gemini,
  api_key: System.get_env("NOVEL_GEMINI_API_KEY"),
  endpoint:
    System.get_env(
      "NOVEL_GEMINI_ENDPOINT",
      "https://generativelanguage.googleapis.com/v1beta/openai"
    ),
  model: System.get_env("NOVEL_GEMINI_MODEL", "gemini-2.0-flash"),
  timeout: llm_timeout_ms

config :novel_web, NovelWeb.Endpoint,
  url: [host: "localhost"],
  http: [ip: {127, 0, 0, 1}, port: System.get_env("PHOENIX_PORT", "4657") |> String.to_integer()],
  adapter: Bandit.PhoenixAdapter,
  server: true,
  pubsub_server: NovelWeb.PubSub,
  render_errors: [formats: [json: NovelWeb.ErrorJSON], layout: false],
  secret_key_base: "dev_only_64_byte_secret_replaceme_dev_only_64_byte_secret_replaceme"

config :phoenix,
  json_library: Jason,
  filter_parameters: ["password", "api_key", "apiKey", "authorization", "secret", "cover"]

# Ecto: novel_persistence Repo 注册 + 默认 migrations 路径。
# 数据库连接细节按环境拆到 dev.exs / test.exs / runtime.exs。
config :novel_persistence,
  ecto_repos: [NovelPersistence.Repo]

if config_env() in [:dev, :test] do
  config :novel_persistence, database_path: Path.expand("../priv/ai_novel_studio_dev.db", __DIR__)
end

import_config "#{config_env()}.exs"
