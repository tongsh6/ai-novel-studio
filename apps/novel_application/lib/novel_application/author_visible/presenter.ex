defmodule NovelApplication.AuthorVisible.Presenter do
  @moduledoc """
  作者可见字段投影出口：将内部 provider/model/tool/error code 映射为作者安全文案。
  """

  alias NovelCommon.AuthorVisible.Display

  @spec provider_status(term(), term()) :: %{
          provider_display_name: String.t(),
          model_display_name: String.t() | nil
        }
  def provider_status(provider, model) do
    %{
      provider_display_name: Display.label(:provider, provider),
      model_display_name:
        if(Display.known?(:model, model), do: Display.label(:model, model), else: nil)
    }
  end

  @spec provider_health_metadata(map()) :: map()
  def provider_health_metadata(metadata) when is_map(metadata) do
    Map.merge(metadata, provider_status(Map.get(metadata, :provider), Map.get(metadata, :model)))
  end

  @spec provider_options(map()) :: map()
  def provider_options(%{providers: providers} = options) do
    updated =
      Enum.map(providers, fn provider ->
        Map.put(provider, :display_name, Display.label(:provider, Map.get(provider, :id)))
      end)

    %{options | providers: updated}
  end

  @spec tool_label(term()) :: String.t()
  def tool_label(code) when is_binary(code) and code != "" do
    cond do
      Display.known?(:tool, code) -> Display.label(:tool, code)
      true -> Display.fallback(:tool)
    end
  end

  def tool_label(_code), do: Display.fallback(:tool)

  @doc "工具已返回不等于执行成功或正式写入。只依据实际观察状态呈现。"
  def tool_result_message(label, "ok"), do: "已取得结果：#{label}"
  def tool_result_message(label, "partial"), do: "已取得部分结果：#{label}"
  def tool_result_message(label, "truncated"), do: "结果有省略：#{label}"
  def tool_result_message(label, "unavailable"), do: "本次未完成：#{label}"
  def tool_result_message(label, "stale"), do: "结果已失效，需重新核对：#{label}"
  def tool_result_message(label, _), do: "结果尚未确认：#{label}"

  # System notices describe the actual interruption or known service error.
  # Provider message/details remain diagnostic data, never author-facing copy.
  @spec error_message(term()) :: String.t()
  def error_message(:prose_review_incomplete),
    do: "这份章稿的末版复核或交付尚未办结，未交稿。"

  def error_message(%{type: :provider_execution_not_admitted, reason: reason}),
    do: error_message(reason)

  def error_message(%{type: :timeout, details: %{timeout_kind: :connection_stall}}),
    do: "模型长时间没有给出回复，本轮创作未能完成。你可以稍后再试。"

  def error_message(%{type: :timeout, details: %{timeout_kind: :stream_interrupted}}),
    do: "模型的回复在生成途中中断了。你可以在当前会话继续讨论。"

  def error_message(%{type: :timeout, details: %{timeout_kind: :deadline}}),
    do: "本轮创作超过了设定的等待时长，尚未完成。可以缩小讨论范围后再试。"

  def error_message(%{type: type}), do: error_message(type)

  # A supervised worker can receive shutdown for several reasons. Do not
  # attribute it to an App-close action that this boundary did not observe.
  def error_message({:execution_exit, :shutdown}),
    do: "本轮创作已中断，尚未完成。你可以在当前会话继续讨论。"

  def error_message({kind, _reason}) when kind in [:execution_exit, :cancellation_token_exit],
    do: "创作助手遇到意外，未能完成本轮创作。你可以在当前会话继续讨论。"

  def error_message(:author_cancelled),
    do: "已按你的要求停止本轮创作。你可以继续提出创作要求。"

  def error_message(:awaiting_author_timeout),
    do: "这轮讨论因长时间没有收到回复而结束等待。你可以重新提出创作要求。"

  def error_message(:cancelled), do: "本轮创作已停止。你可以在当前会话继续讨论。"

  def error_message(:connection_refused),
    do: Display.label(:error_code, :connection_refused) <> "，请确认模型服务可用后继续。"

  def error_message(:auth),
    do: "模型服务未接受当前授权，请检查模型设置中的账号和访问权限。"

  def error_message(:rate_limit),
    do: "模型服务暂时限制了请求次数，你可以稍后继续创作。"

  def error_message(:timeout),
    do: Display.label(:error_code, :timeout) <> "，你可以稍后继续讨论。"

  def error_message(:invalid_request),
    do: "模型服务未能接受这次创作请求。你可以稍后再试，或在设置中更换模型。"

  def error_message(type) when type in [:invalid_response, :parse],
    do: "模型未能返回完整可用的回复。你可以在当前会话继续讨论。"

  def error_message(type) when type in [:provider_internal, :provider_error],
    do: "模型未能完成这次回复。你可以稍后继续讨论。"

  def error_message({:incomplete_model_response, %{reason: reason}})
      when reason in ["length", "max_tokens", "max_output_tokens"],
      do: "模型本次输出达到长度上限，回复尚未完整结束。已收到的内容仍然保留。"

  def error_message({:incomplete_model_response, _termination}),
    do: "模型未完整结束本次回复。已收到的内容仍然保留。"

  def error_message({:no_progress, repeated_calls}) do
    if Enum.any?(repeated_calls, &match?(%{"kind" => "unchanged_proposal"}, &1)) do
      "创作助手收到提醒后仍重复提交待审方案，本轮停止。交付记录里保留了原稿，没有新增重复稿。你可以继续讨论或提出修改意见。"
    else
      "连续操作返回相同材料或相同不可重试的错误，已提示模型仍未取得新结果，本轮停止。此前已交付的内容仍然保留，你可以继续提出要求。"
    end
  end

  def error_message(:context_capacity_exceeded),
    do: "本轮创作所需的资料和预期回复超过当前模型能处理的长度，尚未完成。可以尝试整理当前会话、缩小讨论范围，或更换支持更长内容的模型。也可新开会话，从已保存的作品资料和稿件接续。"

  def error_message(:checkpoint_turn_range_unavailable),
    do: "较早的讨论记录暂时无法整理，本轮创作未能继续。"

  def error_message(:session_history_changed),
    do: "讨论记录刚刚发生变化，本轮创作未能继续。请根据最新讨论继续提出要求。"

  def error_message(_reason),
    do: "本轮创作未能完成。你可以在当前会话继续讨论。"

  @doc "终态、已经保存的交付与已办结的作者决定分开表达；失败不撤销实际回执。"
  def stopped_message(reason, receipts, delivery_refs) do
    adopted = Enum.count(receipts, &(&1["action_status"] == "adopted"))
    discarded = Enum.count(receipts, &(&1["action_status"] == "discarded"))

    effects =
      [
        if(adopted > 0, do: "已正式写入 #{adopted} 份交付"),
        if(discarded > 0, do: "已舍弃 #{discarded} 份交付")
      ]
      |> Enum.reject(&is_nil/1)

    saved =
      case delivery_refs do
        [] -> "本轮尚未交出新的稿件或资料。"
        [_ | _] -> "本轮已经交出的稿件或资料仍保留，可在当前对话查阅。"
      end

    decisions =
      if effects != [],
        do: Enum.join(effects, "，") <> "。这些决定已生效，无需重复操作。"

    [saved, decisions, error_message(reason)]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("\n\n")
  end
end
