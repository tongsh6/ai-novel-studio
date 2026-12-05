defmodule NovelAgent.Provider.OpenAI do
  @moduledoc """
  OpenAI（API Key 认证）provider adapter。

  使用平台 API Key（`Authorization: Bearer sk-...`）走 OpenAI 兼容 `/chat/completions`。
  与 `NovelAgent.Provider.OpenAISubscription`（订阅认证）是同一供应商的两种认证方式，
  以独立 vendor id 区分，互不共享 secret。
  """

  use NovelAgent.Provider.OpenAICompatible,
    vendor: "openai",
    label: "OpenAI",
    default_endpoint: "https://api.openai.com/v1",
    default_model: "gpt-4o-mini",
    env_key: "OPENAI_API_KEY"

  alias NovelAgent.Provider.RequestCapacity

  # The public Models API does not declare context capacity. Do not infer it from model names.
  @count_fields [
    :model,
    :input,
    :instructions,
    :tools,
    :tool_choice,
    :parallel_tool_calls,
    :reasoning,
    :text
  ]
  @generation_fields [:stream, :max_output_tokens, :temperature, :top_p]

  @impl true
  def request_capacity(
        %__MODULE__{endpoint: endpoint, model: model, http_fn: post} = state,
        "responses_api",
        %{model: model} = body,
        opts
      )
      when is_binary(endpoint) and is_binary(model) and model != "" and is_function(post, 3) do
    base = String.trim_trailing(endpoint, "/")

    if base == "https://api.openai.com/v1" do
      case RequestCapacity.count_body(body, @generation_fields, @count_fields) do
        {:ok, input} ->
          post.(
            base <> "/responses/input_tokens",
            input,
            RequestCapacity.probe_options(state, opts)
          )
          |> RequestCapacity.reported_count(:estimate)

        {:error, reason} ->
          %{quality: :unknown, reason: reason}
      end
    else
      %{quality: :unknown, reason: :unverified_endpoint}
    end
  end

  def request_capacity(_state, _wire, _body, _opts),
    do: %{quality: :unknown, reason: :unsupported}
end
