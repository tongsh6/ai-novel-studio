defmodule NovelCommon.RequestIR.Projection do
  @moduledoc """
  B71 CP2：Request IR v1 → Provider HTTP body 的投影入口（VS-00L §6）。

  规则（VS-00L §6.4）：
  - 投影无损；能力不足必须显式 `finite_mode` 或 `reject`，不得静默丢字段后宣称完整 AgentRun。
  - Provider 私有回放状态不进入 run 事实或默认 wire；只有来源 adapter 可按来源绑定回投。
  - `tentative_artifact` / `author_exit` 是应用侧事实，不直接投影为 provider 消息；
    其 refs 由 application_base 的 base_refs 承载（VS-00L §3.5/G4）。
  """

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.DiscussionSummary
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.SystemEnvelope

  @targets %{
    "chat_completions" => NovelCommon.RequestIR.Projection.ChatCompletions,
    "anthropic_messages" => NovelCommon.RequestIR.Projection.AnthropicMessages,
    "responses_api" => NovelCommon.RequestIR.Projection.ResponsesAPI
  }

  @doc """
  按实际 adapter 的 wire 目标显式投影；target 由 adapter state 决定，不做默认 route 查询。
  """
  @spec project(RequestIR.t(), String.t(), keyword()) ::
          {:ok, map()} | {:error, term()}
  def project(ir, target, opts \\ [])

  def project(%RequestIR{} = ir, target, opts) do
    module = Map.fetch!(@targets, target)

    with {:ok, request} <- RequestIR.select_supply(ir) do
      case module.project(request, opts) do
        {:error, _reason} = error -> error
        body when is_map(body) -> {:ok, body}
      end
    end
  end

  # ── 投影公共语义（三个 provider 共用，不改变字节/顺序）────────────────────────

  @doc """
  稳定 system 前缀；唯一实现在 `NovelCommon.RequestIR.SystemEnvelope.system_text/1`。

  wire 投影只消费 canonical system 事实，不在投影层重写身份、规则或版本。
  """
  defdelegate system_text(system), to: SystemEnvelope

  @doc "Serialize the address already attached to a supplied session author message."
  def author_source_text(message, %{context_scope: :session, run: run}) do
    case MessageCoverage.author_source(message, run) do
      %{ref: ref} -> "【应用数据·作者原文来源】" <> Jason.encode!(ref)
      nil -> nil
    end
  end

  def author_source_text(_message, _request), do: nil

  @doc "拼接消息中的文本块（作者消息保持原字节；不插入分隔符）。"
  def text_of(blocks) when is_list(blocks) do
    blocks
    |> Enum.filter(&(Map.get(&1, :type) == "text"))
    |> Enum.map_join("", &Map.get(&1, :text, ""))
  end

  def text_of(_blocks), do: ""

  @doc "应用材料的通用块投影；原 text 证据保留原字节，结构块只由 IR 派生。"
  def content_of(blocks) when is_list(blocks) do
    Enum.map_join(blocks, "", fn
      %{type: "text", text: text} -> text
      %{type: "scope", content: content} -> Jason.encode!(content)
      block -> structured_content(block)
    end)
  end

  @doc "非作者消息投影时的 provenance 标记（VS-00L §6.1：作者原话永远独立）。"
  def provenance_header(kind), do: "【应用数据 · #{kind} · 非作者原话】\n"

  @doc "所有 Provider 共用的版本化 scope 供给；资格更新不重复主动 Base。"
  def scope_update_text(message) do
    header = scope_header(message)
    body = content_of(Map.get(message, :blocks, []))

    header <>
      "版本：" <>
      Jason.encode!(json_value(Map.get(message, :versions, %{}))) <>
      "\n来源：" <>
      Jason.encode!(json_value(Map.get(message, :source_refs, []))) <>
      "\n" <> body
  end

  defp scope_header(%{versions: %{"change_reason" => "observation_qualification_changed"}}),
    do: "【应用数据 · scope_update · 仅更新观察资格，不替换当前主动范围或授权；版本号不跨运行排序】\n"

  defp scope_header(%{versions: %{"change_reason" => "author_decision_committed"}}),
    do: "【应用数据 · 已提交的真实作者裁决 · 历史动作或已存裁决及提交时效果，不是当前作品版本或授权；未记录的操作元数据未知】\n"

  defp scope_header(%{versions: %{"change_reason" => "run_transition_committed"}}),
    do: "【应用数据 · 已提交的运行状态变化 · 仅说明当时为何等待或停止；模型回复结束不等于作者目标达成，不构成新授权】\n"

  defp scope_header(%{versions: %{"change_reason" => "author_question_resolved"}}),
    do: "【应用数据 · 已提交的问题裁决/关闭事实 · 与原问题及真实作者输入绑定，不是新授权】\n"

  defp scope_header(%{blocks: [%{content: %{"historical_origin" => _}}]}),
    do: "【应用数据 · scope_update · 历史操作材料 · 非当前授权】\n"

  defp scope_header(_message),
    do: "【应用数据 · scope_update · 后续范围更新优先；版本号不跨运行排序】\n"

  @doc """
  压缩 checkpoint 投影文本：显式携带覆盖范围与省略声明（I-ART-7），
  不把不可见截断当成正常历史。
  """
  def checkpoint_text(blocks, sources \\ [], locator \\ nil)

  def checkpoint_text(blocks, sources, locator) when is_list(blocks) do
    case Enum.find(blocks, &(Map.get(&1, :type) == "checkpoint")) do
      nil ->
        text_of(blocks)

      block ->
        omissions =
          case Map.get(block, :omissions, []) do
            [] -> ""
            list -> "省略：" <> Enum.join(list, "; ") <> "\n"
          end

        checkpoint_coverage_text(block, locator) <>
          omissions <> Map.get(block, :summary, "") <> discussion_text(block, sources)
    end
  end

  def checkpoint_text(_blocks, _sources, _locator), do: ""

  # Coverage and evidence remain in the canonical checkpoint. A trusted
  # session coordinate makes the exact record independently retrievable.
  defp checkpoint_coverage_text(block, %{run_id: _, run_sequence: _} = locator) do
    covers = block.covers

    descriptor = %{
      tool_exchanges: length(Map.get(covers, :call_ids, [])),
      message_count: length(Map.get(covers, :message_refs, [])),
      turn_range: Map.get(covers, :turn_range),
      read_request: %{
        tool: "session_message_read",
        arguments: Map.put(locator, :offset, 0)
      }
    }

    "【应用数据 · checkpoint · 覆盖摘要】\n" <>
      Jason.encode!(descriptor) <>
      "\n范围仅表示包围回合，不是精确选择器。按 read_request 分页读取原整理记录及 covered_sources；" <>
      "目录 locator 定位原消息，不是已读原文、当前材料资格或授权。\n"
  end

  defp checkpoint_coverage_text(block, nil) do
    covers = block |> Map.fetch!(:covers) |> json_value() |> Jason.encode!()

    "【应用数据 · checkpoint · 覆盖 #{covers}】\n" <>
      "来源：" <>
      Jason.encode!(json_value(Map.get(block, :source_refs, []))) <>
      "\n版本：" <>
      Jason.encode!(json_value(Map.get(block, :versions, %{}))) <> "\n"
  end

  defp discussion_text(block, sources) do
    case DiscussionSummary.projection(
           Map.get(block, :discussion),
           sources
         ) do
      nil ->
        ""

      value ->
        "\n【模型派生的历史讨论摘要 · 非当前事实、非执行结果、非授权】\n" <>
          "摘要与保留片段不是穷尽清单，未提及不证明原文不存在；" <>
          "需要核对历史材料时，沿整理记录 read_request 或实际 source/locator 用 session_message_read 按需回查，" <>
          "以实际原文及 coverage/omissions 限定结论。\n" <>
          Jason.encode!(json_value(value))
    end
  end

  @doc "原生工具结果统一七字段视图；typed 事实与当时恢复快照仍由 canonical 块持有。"
  def structured_content(block) do
    block = json_value(block)

    payload =
      case block do
        %{"type" => "observation", "status" => status} ->
          ok? = status in ["ok", "partial", "truncated"]

          result_envelope(
            block,
            ok?,
            if(ok?, do: nil, else: status),
            if(ok?, do: nil, else: result_text(block["content"], "summary")),
            RequestIR.Observation.identity(block)
          )

        %{"type" => "validation_result", "status" => status} ->
          ok? = status == "passed"

          result_envelope(
            block,
            ok?,
            if(ok?, do: nil, else: block["reason_code"]),
            result_text(block["detail"], "message"),
            nil
          )

        _ ->
          block
      end

    Jason.encode!(payload)
  end

  defp result_envelope(block, ok?, error_code, message, observation_ref) do
    %{
      ok: ok?,
      data: Map.drop(block, ["call_id", "retryable", "budget_after"]),
      error_code: error_code,
      message: message,
      retryable: block["retryable"],
      observation_ref: observation_ref,
      budget_after: block["budget_after"]
    }
  end

  defp result_text(value, key) when is_map(value) do
    case Map.get(value, key) do
      text when is_binary(text) -> text
      _ -> nil
    end
  end

  defp result_text(_value, _key), do: nil

  @doc "IR 的 JSON 值边界；单一实现在 `RequestIR.json_value/1`，投影不复制。"
  defdelegate json_value(value), to: RequestIR

  def usage_streaming?(ir), do: Map.get(ir.projection, :usage_streaming, false) == true

  def tool_name(tool), do: Map.get(tool, :name) || Map.get(tool, "name")

  def tool_description(tool) do
    to_string(Map.get(tool, :description) || Map.get(tool, "description") || "")
  end

  def tool_schema(tool) do
    (Map.get(tool, :input_schema) || Map.get(tool, "input_schema") || %{})
    |> json_value()
  end
end
