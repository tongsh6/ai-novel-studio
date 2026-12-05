defmodule NovelApplication.ContextPressure do
  @moduledoc """
  应用上下文容量与维护策略的唯一派生边界（VS-00L §20.2）。

  B94：以本次准备完成的 ProviderRun 容量事实判定输入预算及维护线，
  不把应用维护窗口或估算冒充供应商硬容量。当前准入在物理 grant 前记录判定。
  B71 的最近业务 usage 安全点观察仍由 AgentRunMaintenance 消费，CP2 迁移时退役；
  它不是本次发送前的容量证明。不在本模块写库、执行整理或丢弃历史。
  """

  alias NovelCommon.Contracts.ProviderRun
  alias NovelPersistence.ProviderRunLog

  # 保守窗口（token）：真实模型窗口通常更大，这里取低于实际能力的值，让维护更早发生。
  # 测试替身（stub/slice_verify）不是供应商事实，不进入该表：未知 provider 用保守窗口兜底。
  @default_windows %{
    "lmstudio" => 32_000,
    "strata" => 32_000,
    "splash" => 32_000,
    "openai" => 128_000,
    "openai_subscription" => 128_000,
    "anthropic" => 200_000,
    "deepseek" => 64_000
  }
  @conservative_window 32_000
  @default_maintenance_ratio 0.70
  @default_hard_ratio 0.90
  @maintenance_hysteresis 0.10
  @safety_margin_divisor 100

  @type signal :: %{
          input_tokens: pos_integer(),
          provider: String.t() | nil,
          model: String.t() | nil
        }

  @type pressure :: %{
          available: boolean(),
          input_tokens: non_neg_integer() | nil,
          provider: String.t() | nil,
          model: String.t() | nil,
          window: pos_integer(),
          ratio: float() | nil,
          maintenance_due?: boolean(),
          hard_due?: boolean()
        }

  @doc """
  最近一次真实 Provider 请求的输入规模（只读）。

  usage 缺失（测试替身、未落库或全部为 0）时返回 `:unavailable`，调用方必须按
  「未知」处理，不得猜测或按消息数估算。
  """
  @spec latest_usage(String.t()) :: {:ok, signal()} | :unavailable
  def latest_usage(run_id) when is_binary(run_id) do
    run_id
    |> ProviderRunLog.list_usage_summaries()
    |> Enum.reject(
      &(Map.get(&1, :operation) == NovelApplication.TranscriptCompactionSummary.operation())
    )
    |> Enum.reverse()
    |> Enum.find_value(:unavailable, fn summary ->
      case input_tokens(summary) do
        nil ->
          nil

        tokens ->
          {:ok,
           %{
             input_tokens: tokens,
             provider: Map.get(summary, :provider_id),
             model: Map.get(summary, :model)
           }}
      end
    end)
  end

  def latest_usage(_run_id), do: :unavailable

  @doc """
  解析运维窗口覆盖配置（产品化配置，非验收专用）。

  环境变量 `NOVEL_CONTEXT_WINDOW_OVERRIDES` 的格式为 `provider:window` 逗号分隔，
  如 `"strata:4096,openai:8192"`；空项/非法项忽略（不猜测），nil 或全部非法返回
  `%{}`。覆盖只影响安全点自动维护的压力阈值判定，设置可读取其实际窗口来源。
  """
  @spec parse_window_overrides(String.t() | nil) :: %{optional(String.t()) => pos_integer()}
  def parse_window_overrides(nil), do: %{}

  def parse_window_overrides(text) when is_binary(text) do
    text
    |> String.split(",", trim: true)
    |> Enum.reduce(%{}, fn entry, acc ->
      case parse_window_entry(entry) do
        nil -> acc
        {provider, window} -> Map.put(acc, provider, window)
      end
    end)
  end

  def parse_window_overrides(_other), do: %{}

  # 单条 `provider:window` 解析；非法项返回 nil 由调用方忽略（不猜测）。
  defp parse_window_entry(entry) do
    case String.split(entry, ":", parts: 2) do
      [provider, window] ->
        provider = String.trim(provider)

        with true <- provider != "",
             {value, ""} <- Integer.parse(String.trim(window)),
             true <- value > 0 do
          {provider, value}
        else
          _ -> nil
        end

      _other ->
        nil
    end
  end

  @doc "保守模型窗口（token）；provider 未知时返回保守默认。"
  @spec window(String.t() | nil) :: pos_integer()
  def window(provider) do
    case window_info(provider) do
      %{effective_tokens: tokens} -> tokens
      nil -> raise ArgumentError, "invalid runtime context window configuration"
    end
  end

  @doc "同一运行窗口解析的只读事实；非法内部配置返回 nil，不伪造默认生效。"
  @spec window_info(String.t() | nil) :: map() | nil
  def window_info(provider) do
    config = Application.get_env(:novel_application, :context_window_overrides, %{})
    default = Map.get(@default_windows, provider, @conservative_window)

    overrides = window_overrides(config)

    if is_map(overrides) do
      case Map.fetch(overrides, provider) do
        :error ->
          %{effective_tokens: default, default_tokens: default, source: :conservative_default}

        {:ok, value} when is_integer(value) and value > 0 ->
          %{effective_tokens: value, default_tokens: default, source: :runtime_override}

        {:ok, _invalid} ->
          nil
      end
    end
  end

  @doc """
  派生当前 run 的上下文压力（只读）。

  `maintenance_due?` 只表示「可以进入安全点维护」，不授权压缩本身；真正执行仍由后续
  评审通过的自动维护触发点决定。
  """
  @spec pressure(String.t()) :: pressure()
  def pressure(run_id) when is_binary(run_id) do
    {maintenance_ratio, hard_ratio} = ratios()

    case latest_usage(run_id) do
      :unavailable ->
        %{
          available: false,
          input_tokens: nil,
          provider: nil,
          model: nil,
          window: window(nil),
          ratio: nil,
          maintenance_due?: false,
          hard_due?: false
        }

      {:ok, signal} ->
        model_window = window(signal.provider)
        ratio = signal.input_tokens / model_window

        %{
          available: true,
          input_tokens: signal.input_tokens,
          provider: signal.provider,
          model: signal.model,
          window: model_window,
          ratio: ratio,
          maintenance_due?: ratio >= maintenance_ratio,
          hard_due?: ratio >= hard_ratio
        }
    end
  end

  def pressure(_run_id) do
    %{
      available: false,
      input_tokens: nil,
      provider: nil,
      model: nil,
      window: window(nil),
      ratio: nil,
      maintenance_due?: false,
      hard_due?: false
    }
  end

  @doc "是否到达安全点维护线（只读；不执行压缩）。"
  @spec maintenance_due?(String.t()) :: boolean()
  def maintenance_due?(run_id) when is_binary(run_id), do: pressure(run_id).maintenance_due?
  def maintenance_due?(_run_id), do: false

  @doc """
  从当前实际准备请求派生容量政策，不查询历史 usage。
  缺少容量事实的既有扩展 adapter 明确 unavailable；身份冲突不是未知计量。
  """
  def prepared(%ProviderRun{} = run) do
    case Map.get(run.metadata, :request_capacity) do
      nil ->
        :unavailable

      %{provider: provider, model: model} = facts ->
        if provider == run.provider_id and model_bound?(model, run.model),
          do: {:ok, prepared_policy(facts)},
          else: {:error, :request_capacity_identity_mismatch}

      _ ->
        {:error, :request_capacity_identity_mismatch}
    end
  end

  @doc """
  AgentRun 物理准入消费同次准备事实；记录政策而不改变实际 usage。
  CP2 前软压力与未知仍沿现有 grant 继续，已知超界不取得执行权。
  """
  def admit_prepared(%ProviderRun{} = run) do
    case prepared(run) do
      :unavailable ->
        {:ok, run}

      {:ok, %{hard_status: :exceeded}} ->
        {:error, :context_capacity_exceeded}

      {:ok, policy} ->
        {:ok, %{run | metadata: Map.put(run.metadata, :context_pressure, policy)}}

      {:error, _reason} = error ->
        error
    end
  end

  defp model_bound?(nil, model), do: model in [nil, "unconfigured"]
  defp model_bound?(model, actual), do: model == actual

  defp prepared_policy(facts) do
    window =
      case window_info(facts.provider) do
        %{effective_tokens: value} -> value
        nil -> nil
      end

    base = physical_input_limit(facts)
    margin = safety_margin(base)
    hard_limit = if is_integer(base), do: base - margin
    {trigger, target} = maintenance_bounds(effective_window(window, hard_limit))
    input = Map.get(facts, :input_tokens)
    hard_status = hard_status(facts, hard_limit)
    due? = if is_integer(input) and is_integer(trigger), do: input >= trigger

    %{
      window: window,
      hard_input_limit: hard_limit,
      safety_margin: margin,
      maintenance_trigger: trigger,
      maintenance_target: target,
      maintenance_due?: due?,
      hard_status: hard_status,
      decision: prepared_decision(hard_status, due?)
    }
  end

  # 供应商总窗口须扣实际输出；独立输入上限本身不再扣输出。
  defp physical_input_limit(facts) do
    total = Map.get(facts, :context_window)
    reserve = Map.get(facts, :output_reserve)
    remaining = if is_integer(total) and is_integer(reserve), do: total - reserve
    smaller_limit(remaining, Map.get(facts, :input_limit))
  end

  # Invalid application policy cannot borrow the physical limit as its maintenance window.
  defp effective_window(nil, _hard_limit), do: nil
  defp effective_window(window, hard_limit), do: smaller_limit(window, hard_limit)

  defp smaller_limit(nil, right), do: right
  defp smaller_limit(left, nil), do: left
  defp smaller_limit(left, right), do: min(left, right)

  # 正余量是保守应用政策，不是估算计量误差的数学上界。
  defp safety_margin(nil), do: nil

  defp safety_margin(base),
    do: max(1, div(max(0, base) + @safety_margin_divisor - 1, @safety_margin_divisor))

  defp maintenance_bounds(window) when is_integer(window) and window > 0 do
    {ratio, _legacy_hard_ratio} = ratios()

    if is_number(ratio) and ratio > 0 and ratio <= 1 do
      trigger = max(1, ceil(window * ratio))
      target = min(trigger - 1, floor(window * max(0, ratio - @maintenance_hysteresis)))
      {trigger, target}
    else
      {nil, nil}
    end
  end

  defp maintenance_bounds(_window), do: {nil, nil}

  defp hard_status(%{assessment: :exceeded}, _limit), do: :exceeded
  defp hard_status(_facts, limit) when is_integer(limit) and limit <= 0, do: :exceeded

  defp hard_status(%{quality: :exact, input_tokens: tokens}, limit)
       when is_integer(tokens) and is_integer(limit) and tokens > limit,
       do: :exceeded

  defp hard_status(
         %{assessment: :within_reported_limit, quality: quality, input_tokens: tokens},
         limit
       )
       when quality in [:exact, :upper_bound] and is_integer(tokens) and is_integer(limit) and
              tokens <= limit,
       do: :within_reported_limit

  defp hard_status(_facts, _limit), do: :unknown

  defp prepared_decision(:exceeded, _due?), do: :blocked
  defp prepared_decision(_status, true), do: :maintenance_due
  defp prepared_decision(:within_reported_limit, _due?), do: :admit
  defp prepared_decision(_status, _due?), do: :unverified

  defp ratios do
    config =
      :novel_application
      |> Application.get_env(:context_pressure, %{})
      |> config_map()

    {Map.get(config, :maintenance_ratio, @default_maintenance_ratio),
     Map.get(config, :hard_ratio, @default_hard_ratio)}
  end

  # 窗口读取不能沿用其它配置的损坏即空 map 策略，否则会伪称默认正在生效。
  defp window_overrides(config) when is_map(config), do: config

  defp window_overrides(config) when is_list(config) do
    if Enum.all?(config, &match?({_, _}, &1)), do: Map.new(config)
  end

  defp window_overrides(_config), do: nil

  defp config_map(value) do
    case value do
      config when is_list(config) -> Map.new(config)
      config when is_map(config) -> config
      _other -> %{}
    end
  end

  defp input_tokens(summary) do
    case Map.get(summary, :usage) do
      usage when is_map(usage) ->
        value = Map.get(usage, :input_tokens) || Map.get(usage, "input_tokens")

        if is_integer(value) and value > 0, do: value, else: nil

      _usage ->
        nil
    end
  end
end
