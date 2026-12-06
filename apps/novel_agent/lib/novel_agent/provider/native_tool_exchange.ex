defmodule NovelAgent.Provider.NativeToolExchange do
  @moduledoc """
  B71 原生单工具交换：保留响应事实、整体验证调用集合，再解析业务结果。

  Run-owned exchanges use actual Gateway admission and evidence of progress, not
  an arbitrary local two-call ceiling. Detached operations retain their finite
  allowance. Valid responses remain pending for application result closure.
  """

  alias NovelAgent.Provider.Execution
  alias NovelCommon.RequestIR

  @standalone_provider_calls 2
  @invalid_validation_callback_result "invalid_validation_callback_result"
  @invalid_validation_callback_message "validate_result callback returned an unsupported result"
  @invalid_validate_result_option_message "validate_result must be nil or a function of arity 1"

  @doc """
  执行一次原生交换并返回业务结果与会话。

  默认具名工具调用、传输失败不重试；tool_choice、retry_transport 可由消费者
  显式选择。解析器按消费者需要接收 (result)、(result, attempt) 或
  (result, attempt, actual_request_ir)；后者是同次真正发送的请求，尚未追加当前响应。
  feedback.(parsed) 返回 reason_code/detail/message，供原生失败结果或应用通知使用。
  validate_result 只接受 nil 或 arity 1 回调，入口即校验；回调只在协议解析成功后
  执行，返回 :ok 或 {:error, %{reason_code: binary, detail: map, message: binary}}。
  失败按原 call_id 回流并复用同一重试循环；回调返回坏形状属于程序契约故障，保留
  真实响应、闭合原 call、以固定安全原因结束且不重试，也不把回调返回值 inspect 回
  模型。实际 Gateway 准入绑定且无显式局部额度时，反馈继续由所属 grant 裁决；
  独立操作仍使用原有限额度，0 不调用 provider。on_retry 只报告准备请求的意图，
  实际派发以 Gateway 的持久事实为准。
  """
  @spec run(
          RequestIR.t(),
          Execution.dependency() | function(),
          String.t() | [String.t()],
          function(),
          function()
        ) :: {map(), map()}
  @spec run(
          RequestIR.t(),
          Execution.dependency() | function(),
          String.t() | [String.t()],
          function(),
          function(),
          keyword()
        ) ::
          {map(), map()}
  def run(ir, provider, tool_name, parse_result, error_result, opts \\ []) do
    operation = %{
      provider: execution_dependency(provider),
      runtime_owned?: Execution.admission_bound?(provider),
      tool: tool_name,
      parse: parse_result,
      error: error_result,
      tool_choice:
        Keyword.get(opts, :tool_choice, if(is_list(tool_name), do: "auto", else: tool_name)),
      retry_transport: Keyword.get(opts, :retry_transport, false),
      feedback: Keyword.get(opts, :feedback),
      on_retry: Keyword.get(opts, :on_retry),
      validate_result: Keyword.get(opts, :validate_result)
    }

    case effective_limit(provider, opts) do
      {:ok, max_calls} ->
        exchange(
          %{ir: ir, result: nil, count: 0, max_calls: max_calls, rejected: MapSet.new()},
          operation
        )

      {:error, code, message} ->
        finish(error_result.(code, message), %{ir: ir, result: nil, count: 0, max_calls: 0})
    end
  end

  @doc """
  统一校验原生交换选项：validate_result 只能是 nil 或 arity 1 回调，
  max_provider_calls 显式出现时必须是非负整数；缺省预算为 2，有效上限仍为 2。
  """
  @spec validate_options(keyword()) :: {:ok, non_neg_integer()} | {:error, String.t(), String.t()}
  def validate_options(opts) when is_list(opts) do
    with :ok <- validate_validate_result(Keyword.get(opts, :validate_result)) do
      case Keyword.fetch(opts, :max_provider_calls) do
        :error -> {:ok, @standalone_provider_calls}
        {:ok, value} -> normalize_max_provider_calls(value)
      end
    end
  end

  @doc "Actual exchange limit; nil means the real owner grant, not an unlimited local grant."
  def effective_limit(provider, opts \\ []) do
    with {:ok, limit} <- validate_options(opts) do
      if Execution.admission_bound?(provider) and not Keyword.has_key?(opts, :max_provider_calls),
        do: {:ok, nil},
        else: {:ok, limit}
    end
  end

  defp execution_dependency(fun) when is_function(fun, 1), do: %Execution{result_fn: fun}
  defp execution_dependency(provider), do: provider

  defp exchange(state, operation, retry_notice \\ nil)

  defp exchange(%{count: count, max_calls: max} = state, operation, _retry_notice)
       when is_integer(max) and count >= max do
    finish(
      operation.error.("provider_call_budget_exhausted", %{max_provider_calls: max}),
      state
    )
  end

  defp exchange(state, operation, retry_notice) do
    case RequestIR.prepare_request(state.ir,
           tool_names: List.wrap(operation.tool),
           tool_choice: operation.tool_choice
         ) do
      {:ok, ir} ->
        notify_retry(operation.on_retry, retry_notice)
        execution = Execution.execute(operation.provider, state.ir, ir)
        actual = Execution.actual_request(execution, ir)

        next = %{
          state
          | ir:
              RequestIR.append_committed_messages(
                state.ir,
                Execution.committed_messages(execution)
              ),
            count: state.count + 1,
            result: nil
        }

        consume(Execution.result(execution), next, operation, actual)

      {:error, reason} ->
        finish(operation.error.("invalid_request_ir", reason), state)
    end
  end

  defp consume({:ok, text}, state, operation, actual_request) when is_binary(text),
    do: accept_response(%{content: text, tool_calls: []}, state, operation, actual_request)

  defp consume({:ok, result}, state, operation, actual_request) when is_map(result),
    do: accept_response(result, state, operation, actual_request)

  # Admission rejection has no actual dispatch/response and must never start a retry.
  defp consume(
         {:error, %{type: :provider_execution_not_admitted} = reason},
         state,
         operation,
         _request
       ) do
    finish(operation.error.("provider_error", reason), %{state | count: state.count - 1})
  end

  defp consume({:error, reason}, state, operation, _actual_request) do
    parsed = operation.error.("provider_error", reason)

    retry_or_finish(
      %{
        retryable:
          operation.retry_transport == true and not operation.runtime_owned? and
            transport_retryable?(reason),
        notice: {:provider, reason, state.count},
        final: parsed
      },
      state,
      operation
    )
  end

  defp consume(other, state, operation, _actual_request),
    do: finish(operation.error.("provider_response_unexpected", other), state)

  defp accept_response(result, state, operation, actual_request) do
    {ir, result} = RequestIR.append_assistant_result(state.ir, result)
    state = %{state | ir: ir, result: result}

    case argument_feedback(result) do
      nil -> accept_parsed_response(state, operation, actual_request)
      feedback -> reject_validation(feedback, state, operation)
    end
  end

  defp accept_parsed_response(state, operation, actual_request) do
    parsed = parse_response(state, operation, actual_request)

    case parsed.status do
      :ok ->
        validate_parsed_result(parsed, state, operation)

      :error ->
        reject_protocol(parsed, response_feedback(operation, parsed), state, operation)
    end
  end

  @doc "Structural parameter rejection shared by native and judgment exchanges."
  def argument_feedback(result) do
    indexes =
      result
      |> field(:tool_calls)
      |> List.wrap()
      |> Enum.with_index()
      |> Enum.reject(fn {call, _index} -> is_map(field(call, :arguments)) end)
      |> Enum.map(&elem(&1, 1))

    case indexes do
      [] ->
        nil

      _ ->
        %{
          reason_code: "invalid_native_tool_arguments",
          detail: %{invalid_call_indexes: indexes},
          message: "原生工具参数不是有效 JSON 对象。请按当前工具参数契约重新提交完整对象，保持原作者目标、来源、范围与权限不变。"
        }
    end
  end

  # 应用校验回调只在原生协议解析成功后执行。回调返回失败时，按原始 call_id
  # 追加 failed validation，并复用同一个重试预算；末次也先闭合再返回应用错误。
  # 回调返回坏形状属于程序契约故障：保留真实响应、闭合原 call、固定安全原因结束，
  # 不重试，也不把回调返回值（可能是函数或私有数据）inspect 后回流模型。
  defp validate_parsed_result(parsed, state, %{validate_result: validator} = operation)
       when is_function(validator, 1) do
    case validator.(parsed) do
      :ok ->
        finish(parsed, state)

      {:error, %{reason_code: code, detail: detail, message: message}}
      when is_binary(code) and is_map(detail) and is_binary(message) ->
        reject_validation(
          %{reason_code: code, detail: detail, message: message},
          state,
          operation
        )

      _other ->
        reject_validation(invalid_callback_feedback(), state, operation, false)
    end
  end

  defp validate_parsed_result(parsed, state, _operation), do: finish(parsed, state)

  defp reject_protocol(parsed, feedback, state, operation) do
    reject(feedback, state, operation, %{
      retryable: true,
      notice: {:validation, error_reason(parsed), state.count},
      final: parsed
    })
  end

  defp reject_validation(feedback, state, operation, retryable \\ true) do
    reject(feedback, state, operation, %{
      retryable: retryable,
      notice: {:validation, %{code: feedback.reason_code, detail: feedback.detail}, state.count},
      final: operation.error.(feedback.reason_code, feedback.message)
    })
  end

  defp invalid_callback_feedback do
    %{
      reason_code: @invalid_validation_callback_result,
      detail: %{},
      message: @invalid_validation_callback_message
    }
  end

  defp parse_response(state, operation, actual_request) do
    calls = Map.get(state.result, :tool_calls, [])

    if allowed_response?(calls, state.ir, operation.tool) do
      parse_result(operation.parse, state.result, state.count, actual_request)
    else
      code = if calls == [], do: "native_tool_call_required", else: "unexpected_tool_calls"

      operation.error.(code, %{
        expected: operation.tool,
        cardinality: 1,
        received_count: length(calls),
        received_calls: calls
      })
    end
  end

  defp allowed_response?([call], _ir, tool), do: field(call, :name) in List.wrap(tool)

  defp allowed_response?(_calls, _ir, _tool), do: false

  defp parse_result(parse, result, attempt, actual_request) when is_function(parse, 3),
    do: parse.(result, attempt, actual_request)

  defp parse_result(parse, result, attempt, _actual_request) when is_function(parse, 2),
    do: parse.(result, attempt)

  defp parse_result(parse, result, _attempt, _actual_request), do: parse.(result)

  defp response_feedback(%{feedback: feedback}, parsed) when is_function(feedback, 1),
    do: feedback.(parsed)

  defp response_feedback(operation, parsed) do
    reason = parsed |> error_reason() |> field(:code) || "invalid_tool_result"

    %{
      reason_code: reason,
      detail: %{
        expected_tool: operation.tool,
        expected_calls: 1,
        correction: "请只调用指定工具一次并满足其参数契约。"
      },
      message:
        "原生工具响应不符合契约：#{reason}；请从 #{Enum.join(List.wrap(operation.tool), " / ")} 选择一个工具调用一次并满足其参数契约。"
    }
  end

  @doc "Close rejected response evidence against its original physical response or tool calls."
  def reject_response(ir, result, feedback, receipt_context) do
    case Map.get(result, :tool_calls, []) do
      [] ->
        RequestIR.append_validation_result(
          ir,
          %{
            provider_call_ref: field(result, :provider_call_ref),
            provider_run_ref: field(result, :provider_run_ref)
          },
          "failed",
          feedback.reason_code,
          validation_detail(feedback),
          receipt_context
        )

      calls ->
        detail = validation_detail(feedback)

        Enum.reduce(calls, ir, fn call, current ->
          RequestIR.append_validation_result(
            current,
            field(call, :id),
            "failed",
            feedback.reason_code,
            detail,
            receipt_context
          )
        end)
    end
  end

  # feedback.message 是模型可用的纠正指令，必须随原 call_id 的 validation 结果
  # 一起回流；detail 其它字段保持不变。atom/string 同名 message 冲突时只保留
  # 唯一一条明确 message，避免 JSON 序列化后出现重复键。
  defp validation_detail(%{detail: detail, message: message}) when is_map(detail) do
    detail
    |> Map.delete(:message)
    |> Map.delete("message")
    |> Map.put(:message, message)
  end

  defp validation_detail(%{message: message}), do: %{message: message}

  defp reject(feedback, state, operation, decision) do
    signature = rejection_signature(state.result, feedback)

    outcome =
      correction_outcome(
        operation.runtime_owned?,
        state.max_calls,
        state.count,
        state.rejected,
        signature
      )

    retryable = decision.retryable and outcome == :retry
    receipt_context = feedback_receipt_context(state.max_calls, state.count, retryable)

    state = %{
      state
      | ir: reject_response(state.ir, state.result, feedback, receipt_context),
        rejected: MapSet.put(state.rejected, signature)
    }

    decision =
      if outcome == :no_progress and decision.retryable,
        do: %{
          decision
          | final: operation.error.("no_progress", %{reason_code: feedback.reason_code})
        },
        else: decision

    retry_or_finish(%{decision | retryable: retryable}, state, operation)
  end

  # 唯一重试/结束决定：协议、应用校验、程序契约故障与传输失败都构造同一种
  # 拒绝记录（retryable/notice/final），由这里统一决定是否发起下一次真实调用。
  defp retry_or_finish(%{retryable: true, notice: notice, final: final}, state, operation) do
    if capacity_possible?(state),
      do: exchange(state, operation, notice),
      else: finish(final, state)
  end

  defp retry_or_finish(%{final: final}, state, _operation), do: finish(final, state)

  defp capacity_possible?(state), do: capacity_possible?(state.max_calls, state.count)

  @doc "An explicit non-retryable provider fact cannot be overridden by an independent exchange."
  def transport_retryable?(reason), do: field(reason, :retryable) != false

  @doc "Capacity for a further logical request; runtime nil delegates to actual Gateway admission."
  def capacity_possible?(nil, _count), do: true
  def capacity_possible?(max, count), do: count < max

  @doc "One correction policy for native single-tool and multi-operation judgment exchanges."
  def correction_outcome(runtime_owned?, limit, count, rejected, signature) do
    cond do
      runtime_owned? and no_defect_progress?(rejected, signature) -> :no_progress
      capacity_possible?(limit, count) -> :retry
      true -> :exhausted
    end
  end

  @doc "Preserve finite exchange limits; never substitute a local number for the run grant."
  def feedback_receipt_context(limit, count, retryable) do
    budget_after =
      if is_integer(limit),
        do: %{exchange: %{provider_call_budget: limit, provider_call_count: count}},
        else: nil

    %{retryable: retryable, budget_after: budget_after}
  end

  # Only a receiver that supplies an explicit defect measure can establish
  # comparable defect progress. Without it, different rejected evidence must
  # remain distinguishable; the actual run grant still bounds correction.
  @doc "Comparable rejection evidence excludes physical response identity."
  def rejection_signature(result, feedback) do
    detail = RequestIR.json_value(feedback.detail || %{})
    count = defect_count(detail)

    %{
      reason_code: to_string(feedback.reason_code),
      defect_count: count,
      detail: rejection_detail(detail, count),
      evidence: rejected_evidence(result, count)
    }
  end

  defp rejection_detail(detail, count) when is_integer(count),
    do: normalized_defect_detail(detail)

  defp rejection_detail(%{"received_calls" => values} = detail, nil),
    do: Map.put(detail, "received_calls", Enum.map(List.wrap(values), &call_signature/1))

  defp rejection_detail(detail, nil), do: detail

  defp rejected_evidence(_result, count) when is_integer(count), do: nil

  defp rejected_evidence(result, nil) do
    {field(result, :content), Enum.map(List.wrap(field(result, :tool_calls)), &call_signature/1)}
  end

  defp call_signature(call) do
    arguments = field(call, :arguments)

    evidence =
      if is_map(arguments),
        do: RequestIR.json_value(arguments),
        else: {:invalid_raw, field(call, :raw_arguments)}

    {field(call, :name), evidence}
  end

  defp no_defect_progress?(rejected, signature) do
    if MapSet.member?(rejected, signature) do
      true
    else
      prior_comparable = Enum.filter(rejected, &comparable_defects?(&1, signature))
      non_decreasing_defect_count?(prior_comparable, signature.defect_count)
    end
  end

  defp comparable_defects?(prior, current) do
    is_integer(prior.defect_count) and is_integer(current.defect_count) and
      prior.reason_code == current.reason_code and
      Map.delete(prior.detail, "defect_count") == Map.delete(current.detail, "defect_count")
  end

  defp non_decreasing_defect_count?([], _count), do: false

  defp non_decreasing_defect_count?(prior, count) when is_integer(count) do
    if Enum.all?(prior, &is_integer(&1.defect_count)) do
      count >= Enum.min(Enum.map(prior, & &1.defect_count))
    else
      false
    end
  end

  defp non_decreasing_defect_count?(_prior, _count), do: false

  defp normalized_defect_detail(detail) do
    case RequestIR.json_value(detail || %{}) do
      raw when is_map(raw) ->
        raw
        |> Map.drop(["message", "correction"])
        |> normalize_received_calls()
        |> normalize_error_entries()

      other ->
        other
    end
  end

  defp normalize_received_calls(%{"received_calls" => values} = detail) do
    Map.put(detail, "received_calls", Enum.map(List.wrap(values), &field(&1, :name)))
  end

  defp normalize_received_calls(detail), do: detail

  defp normalize_error_entries(%{"errors" => values} = detail) when is_list(values) do
    Map.put(detail, "errors", Enum.map(values, &field(&1, :code)))
  end

  defp normalize_error_entries(detail), do: detail

  defp defect_count(%{"defect_count" => count}) when is_integer(count) and count > 0, do: count
  defp defect_count(_detail), do: nil

  defp normalize_max_provider_calls(value) when is_integer(value) and value >= 0,
    do: {:ok, min(@standalone_provider_calls, value)}

  defp normalize_max_provider_calls(value) do
    {:error, "invalid_max_provider_calls",
     "max_provider_calls must be a non-negative integer, got: #{inspect(value)}"}
  end

  defp validate_validate_result(nil), do: :ok
  defp validate_validate_result(validator) when is_function(validator, 1), do: :ok

  defp validate_validate_result(_value) do
    {:error, "invalid_validate_result_option", @invalid_validate_result_option_message}
  end

  defp notify_retry(callback, {kind, reason, attempt}) when is_function(callback, 3),
    do: callback.(kind, reason, attempt)

  defp notify_retry(_callback, _notice), do: :ok

  defp error_reason(parsed) do
    errors = List.wrap(Map.get(parsed, :errors))
    Map.get(parsed, :error) || List.first(errors) || %{}
  end

  defp finish(parsed, state) do
    {parsed,
     %{
       request_ir: state.ir,
       provider_result: state.result,
       provider_call_budget: state.max_calls,
       provider_call_count: state.count
     }}
  end

  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, to_string(key)))
  defp field(_value, _key), do: nil
end
