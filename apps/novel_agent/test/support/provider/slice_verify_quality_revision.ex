defmodule NovelAgent.Test.Provider.SliceVerifyQualityRevision do
  @moduledoc """
  Test-only quality revision stimulus. Match the current operation and its
  genuine rejection receipts, not time, global counters, or earlier scopes.
  Mode 2 exercises a single safe transport replay before two distinct rejected
  native responses. The real Gateway owns all attempt identity and accounting.
  """

  alias NovelAgent.Test.WireToolFacts
  alias NovelTest.TestProviderPrompt

  @quality_revision_retry_env "SLICE_VERIFY_QUALITY_REVISION_RETRY"

  def transport_failure(prompt, %{owner_refs: %{attempt_index: 1}}) do
    if System.get_env(@quality_revision_retry_env) == "2" and
         matches?(prompt) and quality_revision_failures(prompt) == 0 do
      {:error,
       %{
         type: :connection_refused,
         message: "fixture: connection not established",
         retryable: true,
         details: %{transport_outcome: :connection_not_established}
       }}
    end
  end

  def transport_failure(_prompt, _ctx), do: nil

  defp quality_revision_retry_limit do
    case System.get_env(@quality_revision_retry_env) do
      "1" -> 1
      "2" -> 2
      _ -> 0
    end
  end

  def rejection(prompt) do
    count = quality_revision_failures(prompt)

    if matches?(prompt) and count < quality_revision_retry_limit(),
      do: Enum.at([%{}, %{"items" => []}], count)
  end

  def matches?(prompt) do
    operation = get_in(TestProviderPrompt.scope_content(prompt) || %{}, ["operation"]) || %{}
    native = operation["quality_revision"]

    is_map(native) and native["modification_scope"] == "target_segments" and
      Enum.any?(
        WireToolFacts.specs(prompt),
        &(&1.name == "revise_pending_artifact")
      )
  end

  # 只在最新 scope_update 之后找同 operation 的调用与 validation；更早阶段的失败不计数。
  # 只有 canonical IR 有 block/validation 事实；普通 wire 文本请求没有此结构，不探测形状。
  defp quality_revision_failures(%NovelCommon.RequestIR{} = prompt) do
    history = TestProviderPrompt.current_operation_messages(prompt)

    call_ids =
      for message <- history,
          block <- message.blocks,
          block.type == "tool_call",
          block.name == "revise_pending_artifact",
          is_binary(block.call_id),
          do: block.call_id

    history
    |> Enum.flat_map(& &1.blocks)
    |> Enum.count(fn
      %{type: "validation_result", call_id: call_id, status: "failed", reason_code: reason} ->
        call_id in call_ids and
          reason in [
            "provider_response_invalid",
            "capability_not_available",
            "invalid_native_tool_arguments",
            "invalid_tool_arguments"
          ]

      _block ->
        false
    end)
  end

  defp quality_revision_failures(_prompt), do: 0
end
