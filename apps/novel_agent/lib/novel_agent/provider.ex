defmodule NovelAgent.Provider do
  @moduledoc """
  Provider behaviour — LLM 能力提供者的统一抽象。

  唯一执行入口是 `execute/5`：adapter 必须直接消费 canonical `RequestIR` 并把本次
  调用物化为同一套 ProviderRun / ProviderEvent / ProviderOutput 事实（VS-00L §19）。
  不存在第二条 `complete/4` 终态回调或 final-only 兼容投影；应用层只能经 Gateway
  的同一 execution stream 消费结果。
  """

  alias NovelAgent.Provider.AdapterExecution
  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.Result
  alias NovelCommon.RequestIR

  @type message :: %{required(:role) => String.t(), required(:content) => String.t()}
  @type tool_call :: %{
          required(:name) => String.t(),
          required(:arguments) => map(),
          optional(:id) => String.t()
        }
  @type request_ir :: RequestIR.t()
  @type model :: String.t()
  @type model_option :: %{
          required(:id) => String.t(),
          optional(:label) => String.t(),
          optional(:owned_by) => String.t()
        }

  @type result :: {:ok, Result.t()} | {:error, reason :: term()}

  @doc """
  通过 provider execution stream 执行一次 provider 调用（唯一执行入口）。

  adapter 直接消费 canonical `RequestIR`，在自己的 wire 上执行并把终态物化为
  同一套 ProviderRun / ProviderEvent / ProviderOutput 事实；SSE 生命周期由
  `NovelAgent.Provider.SSEStream` 统一承载（VS-00L §19.3）。
  """
  @callback execute(
              state :: term(),
              model :: model() | nil,
              request_ir :: request_ir(),
              params :: InferenceParams.t(),
              ctx :: AdapterExecution.context()
            ) :: AdapterExecution.execution_result()

  @doc """
  轻量健康检查——不调用 LLM，不消耗 token。

  LM Studio: GET /v1/models
  Strata: GET /v1/models（本地，无 Key 也做真实网络探测）
  Anthropic: 仅检查 API key 是否配置
  """
  @callback health_check(state :: term()) :: :ok | {:error, term()}

  @doc """
  返回 provider 当前可用模型列表。

  云端 provider 必须实时调用供应商模型列表 API；本地 provider 调本地服务
  可见模型列表。该回调不应返回硬编码模型名。
  """
  @callback list_models(state :: term()) :: {:ok, [model_option()]} | {:error, term()}

  @doc """
  返回 provider 名称（用于日志和 audit）。
  """
  @callback name() :: String.t()

  @doc """
  声明本 adapter 在当前 state（含选定 model/wire 配置）下真实可证的传输能力。

  事实来源是 adapter 自身实现而不是 provider descriptor：只有 adapter 真正发送并
  解析的能力才能声明为 true（VS-00L §6.4）。未实现该回调的 adapter 视为全部不可证，
  能力门槛会显式拒绝路由而不是静默降级。保守/最小实现直接返回空 map。
  """
  @callback capabilities(state :: term()) :: %{optional(atom()) => boolean()}

  @doc """
  声明本次 route 的真实 wire 投影目标（`chat_completions` / `anthropic_messages` /
  `responses_api`）。IR 投影按此事实选择，而不是由调用方猜测。
  """
  @callback projection_target(state :: term()) :: String.t()

  @doc "是否在真实请求准备完成后由 adapter 的共享传输边界消费准入。"
  @callback prepared_request_admission?() :: boolean()

  @doc "可选的同 wire 请求计量；只返回容量/计数事实，不生成内容或消费执行准入。"
  @callback request_capacity(term(), String.t(), map(), keyword()) :: map()

  @optional_callbacks list_models: 1,
                      capabilities: 1,
                      projection_target: 1,
                      prepared_request_admission?: 0,
                      request_capacity: 4
  @doc "逐项归一原生调用，不过滤非法成员、不伪造身份；原始参数字符串逐字保留。"
  def native_tool_call(id, name, arguments) do
    call = %{"id" => id, "name" => name, "arguments" => decode_tool_arguments(arguments)}
    if is_binary(arguments), do: Map.put(call, "raw_arguments", arguments), else: call
  end

  @doc "只解析真实对象参数；非法 JSON 或非对象不冒充空对象。"
  @spec decode_tool_arguments(term()) :: map() | nil
  def decode_tool_arguments(arguments) when is_map(arguments), do: arguments

  def decode_tool_arguments(arguments) when is_binary(arguments) do
    case Jason.decode(arguments) do
      {:ok, decoded} when is_map(decoded) -> decoded
      _other -> nil
    end
  end

  def decode_tool_arguments(_arguments), do: nil

  @doc "原生调用组的共同结构判据；错误仅携带安全结构事实，不携带正文或参数。"
  def native_tool_group_error(calls, termination) when is_list(calls) do
    invalid_indexes =
      calls
      |> Enum.with_index()
      |> Enum.reject(fn {call, _index} ->
        native_tool_call_representable?(call, termination.wire)
      end)
      |> Enum.map(&elem(&1, 1))

    cond do
      invalid_indexes != [] ->
        %{
          failure_kind: "invalid_native_tool_group",
          native_tool_call_count: length(calls),
          invalid_call_indexes: invalid_indexes
        }

      duplicate_native_call_ids?(calls) ->
        %{
          failure_kind: "invalid_native_tool_group",
          native_identity_violation: "duplicate_call_id",
          native_tool_call_count: length(calls)
        }

      calls != [] and termination.completion == "incomplete" ->
        %{failure_kind: "incomplete_native_tool_group", native_tool_call_count: length(calls)}

      true ->
        nil
    end
  end

  defp duplicate_native_call_ids?(calls) do
    ids = Enum.map(calls, & &1["id"])
    MapSet.size(MapSet.new(ids)) != length(ids)
  end

  # String-argument wires can describe a rejected request verbatim. That
  # does not authorize the business parser to consume its invalid arguments.
  defp native_tool_call_representable?(%{"id" => id, "name" => name} = call, wire) do
    present_native_string?(id) and present_native_string?(name) and
      (is_map(call["arguments"]) or
         (wire in ["chat_completions", "responses"] and is_binary(call["raw_arguments"])))
  end

  defp native_tool_call_representable?(_call, _wire), do: false

  defp present_native_string?(value) when is_binary(value),
    do: String.valid?(value) and String.trim(value) != ""

  defp present_native_string?(_value), do: false

  # 缺陷十（2026-07-20，与缺陷九同批发现但成因独立）：写作调用现场实测抓到
  # gpt-oss-120b 采样退化——2000 token 上限内全部 1999 字符输出就是同一个字符
  # 重复（"@" 连续刷满），HTTP 200 正常返回，下游只是因为凑巧不是合法 JSON 才
  # 暴露。这与 max_tokens 无关：预算再大也只是刷更多同一个字符，任何一个
  # provider/model 都可能在退化采样下产出这种低熵内容，是内容有效性问题不是
  # 时长/预算问题，因此判定放在跨 adapter 共享层，和"内容为空"判定同一位置、
  # 同一优先级。
  @degenerate_min_length 40
  @degenerate_window_length 256
  @degenerate_unique_ratio_threshold 0.05

  @spec degenerate_content?(String.t()) :: boolean()
  def degenerate_content?(content) when is_binary(content) do
    # 在固定窗口内识别单字符/极短循环。不能用全文unique/length：字符集有上限，
    # 合法长英文、代码或JSON随长度增长必然被旧比例误拒绝（B28实模CP0）。
    content
    |> String.graphemes()
    |> Enum.chunk_every(@degenerate_window_length, div(@degenerate_window_length, 2))
    |> Enum.any?(fn window ->
      size = length(window)

      size >= @degenerate_min_length and
        MapSet.size(MapSet.new(window)) / size < @degenerate_unique_ratio_threshold
    end)
  end

  def degenerate_content?(_content), do: false

  # M2 长跑实测（2026-07-20）：正文起草 10/12 次 JSON 解析失败的具体成因——模型把
  # 多段正文塞进 JSON 字符串值时，偶发漏转义段落换行（裸 0x0A 字节），JSON 语法
  # 要求字符串内换行必须写成 \n，出现裸字节即解析失败。creative_provider/real.ex
  # 与 prose_quality_evaluator.ex 都要求模型产出"含长文本字段的 JSON"，同一风险面，
  # 收口到这里共享，而不是各自重试一次 LLM 调用（重试要多烧 60-90s 一次生成）。
  #
  # 只处理"字符串值内部的裸控制字符"：跟踪引号开合状态（尊重已有转义），只在
  # 字符串内部把裸 \n \r \t 转成合法转义序列；字符串外部的结构空白（JSON 语法本身
  # 允许 token 间换行）原样不动。对已经合法的 JSON 是纯粹的 no-op（合法 JSON 的
  # 字符串内本来就没有裸控制字符——已经是 \n 两字符序列会被转义状态机原样放行）。
  @spec repair_unescaped_control_chars(String.t()) :: String.t()
  def repair_unescaped_control_chars(content) when is_binary(content) do
    content
    |> String.graphemes()
    |> Enum.reduce({[], false, false}, &repair_char/2)
    |> elem(0)
    |> Enum.reverse()
    |> IO.iodata_to_binary()
  end

  # 已被上一个字符的反斜杠标记为"转义中"：不管这个字符是什么，原样放行，
  # 消费掉这一次转义（下一个字符恢复非转义状态）。
  defp repair_char(char, {acc, in_string?, true}), do: {[char | acc], in_string?, false}

  defp repair_char("\\", {acc, true = in_string?, false}), do: {["\\" | acc], in_string?, true}

  defp repair_char("\"", {acc, in_string?, false}), do: {["\"" | acc], not in_string?, false}

  defp repair_char("\n", {acc, true = in_string?, false}), do: {["\\n" | acc], in_string?, false}
  defp repair_char("\r", {acc, true = in_string?, false}), do: {["\\r" | acc], in_string?, false}
  defp repair_char("\t", {acc, true = in_string?, false}), do: {["\\t" | acc], in_string?, false}

  defp repair_char(char, {acc, in_string?, false}), do: {[char | acc], in_string?, false}
end
