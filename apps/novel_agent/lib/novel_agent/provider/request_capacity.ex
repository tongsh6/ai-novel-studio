defmodule NovelAgent.Provider.RequestCapacity do
  @moduledoc """
  Capacity evidence for the actual prepared wire body, before execution admission.
  Provider-reported limits are not application maintenance targets. Unverified routes
  remain unknown; neither token estimates nor missing facts prove hard capacity.
  """

  alias NovelAgent.Provider.AdapterExecution

  @doc false
  def attach(%{
        ctx: ctx,
        state: state,
        body: body,
        wire: wire,
        url: url,
        request_opts: request_opts
      }) do
    facts =
      %{
        provider: to_string(ctx.provider_name),
        model: model(body),
        wire: wire,
        body_sha256: digest(Jason.encode!(body)),
        endpoint_sha256: digest(url),
        output_reserve: output_reserve(body, wire)
      }
      |> Map.merge(measure(state, wire, body, request_opts))
      |> assess()

    Map.put(ctx, :request_capacity, facts)
  end

  def attach(%{ctx: ctx}), do: ctx

  @doc false
  def check(%{request_capacity: %{assessment: :exceeded} = facts} = ctx) do
    AdapterExecution.reject_admission(
      AdapterExecution.initialized_run(ctx),
      :context_capacity_exceeded,
      %{
        message: "当前请求及预留输出超过模型声明的上下文容量。",
        details: Map.take(facts, [:input_tokens, :output_reserve, :context_window])
      }
    )
  end

  def check(_ctx), do: :ok

  defp measure(%module{} = state, wire, body, opts) do
    if function_exported?(module, :request_capacity, 4),
      do: normalize(module.request_capacity(state, wire, body, opts)),
      else: unknown(:unsupported)
  end

  defp measure(_state, _wire, _body, _opts), do: unknown(:unsupported)

  defp normalize(facts) when is_map(facts) do
    tokens = Map.get(facts, :input_tokens)
    quality = Map.get(facts, :quality)

    measured =
      if is_integer(tokens) and tokens >= 0 and quality in [:exact, :upper_bound, :estimate],
        do: %{quality: quality, input_tokens: tokens},
        else: %{quality: :unknown, input_tokens: nil}

    measured
    |> Map.put(:context_window, positive(Map.get(facts, :context_window)))
    |> Map.merge(Map.take(facts, [:source, :reason]))
  end

  defp normalize(_facts), do: unknown(:invalid_measurement)

  defp unknown(reason),
    do: %{quality: :unknown, input_tokens: nil, context_window: nil, reason: reason}

  defp assess(
         %{context_window: window, input_tokens: input, output_reserve: reserve, quality: quality} =
           facts
       )
       when is_integer(window) and is_integer(input) and is_integer(reserve) do
    assessment =
      cond do
        quality == :exact and input + reserve > window -> :exceeded
        quality in [:exact, :upper_bound] and input + reserve <= window -> :within_reported_limit
        true -> :unknown
      end

    Map.put(facts, :assessment, assessment)
  end

  defp assess(facts), do: Map.put(facts, :assessment, :unknown)

  defp model(body) do
    case Map.get(body, :model) do
      model when is_binary(model) and model != "" -> model
      _ -> nil
    end
  end

  defp output_reserve(body, "responses_api"), do: positive(Map.get(body, :max_output_tokens))
  defp output_reserve(body, _wire), do: positive(Map.get(body, :max_tokens))

  defp positive(value) when is_integer(value) and value > 0, do: value
  defp positive(_value), do: nil

  defp digest(bytes), do: :crypto.hash(:sha256, bytes) |> Base.encode16(case: :lower)
end
