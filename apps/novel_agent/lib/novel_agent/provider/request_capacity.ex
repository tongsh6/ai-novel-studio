defmodule NovelAgent.Provider.RequestCapacity do
  @moduledoc """
  Capacity evidence for the actual prepared wire body, before execution admission.
  Provider-reported limits are not application maintenance targets. Unverified routes
  remain unknown; neither token estimates nor missing facts prove hard capacity.
  """

  alias NovelAgent.Provider.AdapterExecution
  alias NovelAgent.Provider.CancellationToken
  alias NovelAgent.Provider.TimeoutPolicy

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
      |> Map.merge(measure(state, wire, body, request_opts, ctx[:cancellation_token]))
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
        message: "当前请求的输入或预留输出超过模型声明的容量限制。",
        details:
          Map.take(facts, [
            :input_tokens,
            :output_reserve,
            :context_window,
            :input_limit,
            :output_limit
          ])
      }
    )
  end

  def check(_ctx), do: :ok

  @doc false
  def probe_options(state, request_opts) do
    timeout = TimeoutPolicy.probe_timeout(Map.get(state, :timeout))

    [
      headers: Keyword.get(request_opts, :headers, []),
      receive_timeout: timeout,
      connect_timeout: timeout
    ]
  end

  @doc false
  def count_body(body, generation_fields, count_fields) do
    input = Map.drop(body, generation_fields)

    if Enum.all?(Map.keys(input), &(&1 in count_fields)),
      do: {:ok, input},
      else: {:error, :unsupported_count_fields}
  end

  @doc false
  def reported_count({:ok, status, %{"input_tokens" => tokens}}, quality)
      when status in 200..299 and is_integer(tokens) and tokens >= 0,
      do: %{quality: quality, input_tokens: tokens, source: :provider_count}

  def reported_count(_result, _quality),
    do: %{quality: :unknown, reason: :count_unavailable}

  @doc false
  def model_entry({:ok, status, %{"data" => models}}, model)
      when status in 200..299 and is_list(models) do
    case Enum.filter(models, &match?(%{"id" => ^model}, &1)) do
      [entry] -> entry
      _ -> %{}
    end
  end

  def model_entry(_result, _model), do: %{}

  defp measure(%module{} = state, wire, body, opts, token) do
    if function_exported?(module, :request_capacity, 4) do
      probe(fn -> module.request_capacity(state, wire, body, opts) end, token)
      |> normalize()
    else
      unknown(:unsupported)
    end
  end

  defp measure(_state, _wire, _body, _opts, _token), do: unknown(:unsupported)

  # Same ownership rule as the existing stream transport: a linked worker is
  # stopped and joined before the caller can proceed. No model grant is reserved.
  defp probe(fun, nil), do: fun.()

  defp probe(fun, token) do
    case CancellationToken.subscribe(token) do
      {:ok, subscription} ->
        try do
          if CancellationToken.cancelled?(token),
            do: unknown(:cancelled),
            else: await_probe(fun, subscription)
        after
          CancellationToken.unsubscribe(token, subscription)

          receive do
            {:provider_cancelled, ^subscription} -> :ok
          after
            0 -> :ok
          end
        end

      {:error, _reason} ->
        unknown(:cancelled)
    end
  end

  defp await_probe(fun, subscription) do
    task = Task.async(fun)

    try do
      receive do
        {:provider_cancelled, ^subscription} ->
          unknown(:cancelled)

        {ref, result} when ref == task.ref ->
          Process.demonitor(ref, [:flush])
          result

        {:DOWN, ref, :process, _pid, _reason} when ref == task.ref ->
          unknown(:probe_unavailable)
      end
    after
      Task.shutdown(task, :brutal_kill)
    end
  end

  defp normalize(facts) when is_map(facts) do
    tokens = Map.get(facts, :input_tokens)
    quality = Map.get(facts, :quality)

    measured =
      if is_integer(tokens) and tokens >= 0 and quality in [:exact, :upper_bound, :estimate],
        do: %{quality: quality, input_tokens: tokens},
        else: %{quality: :unknown, input_tokens: nil}

    limits =
      Map.new([:context_window, :input_limit, :output_limit], &{&1, positive(Map.get(facts, &1))})

    measured
    |> Map.merge(limits)
    |> Map.merge(Map.take(facts, [:source, :capacity_source, :reason]))
  end

  defp normalize(_facts), do: unknown(:invalid_measurement)

  defp unknown(reason),
    do: %{
      quality: :unknown,
      input_tokens: nil,
      context_window: nil,
      input_limit: nil,
      output_limit: nil,
      reason: reason
    }

  defp assess(facts) do
    total = total_tokens(facts.input_tokens, facts.output_reserve)

    assessment =
      cond do
        known_exceeded?(facts, total) -> :exceeded
        known_within?(facts, total) -> :within_reported_limit
        true -> :unknown
      end

    Map.put(facts, :assessment, assessment)
  end

  defp known_exceeded?(facts, total) do
    output_exceeds?(facts) or (facts.quality == :exact and input_exceeds?(facts, total))
  end

  defp known_within?(facts, total) do
    facts.quality in [:exact, :upper_bound] and is_integer(total) and limits_known?(facts) and
      not (output_exceeds?(facts) or input_exceeds?(facts, total))
  end

  defp limits_known?(facts) do
    is_integer(facts.context_window) or
      (is_integer(facts.input_limit) and is_integer(facts.output_limit))
  end

  defp output_exceeds?(facts) do
    exceeds?(facts.output_reserve, facts.output_limit) or
      exceeds?(facts.output_reserve, facts.context_window)
  end

  defp input_exceeds?(facts, total) do
    exceeds?(facts.input_tokens, facts.input_limit) or exceeds?(total, facts.context_window)
  end

  defp total_tokens(input, reserve) when is_integer(input) and is_integer(reserve),
    do: input + reserve

  defp total_tokens(_input, _reserve), do: nil

  defp exceeds?(value, limit) when is_integer(value) and is_integer(limit), do: value > limit
  defp exceeds?(_value, _limit), do: false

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
