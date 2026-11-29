defmodule NovelApplication.ChapterSummaryGenerator do
  @moduledoc """
  章摘要默认生成器（VS-00C CP2.1 / contract §6.3；B27 CP3c 迁移）。

  消费 `NovelCommon.Contracts.AuthoringTask`（kind `:chapter_summary`）：

  - 材料范围/版本/完整度由 application 在 `task.materials` 中如实标注（片段 vs 整章）；
  - 规则文本唯一真源为 `NovelCommon.AuthoringSemantics`（shared/operation/output + dynamic）；
  - 四栏领域标签仍取 `NovelDomain.ChapterSummary`（单一真源，渲染/解析同源）；
  - 这是独立摘要 prompt，不复用、不触碰 prose_writing 的 real.ex 三锚点模板（契约 §6 边界）。

  失败一律返回 `{:error, reason}`，由 maintenance 降级，不抛错。解析不出四栏标签时
  诚实失败，不把整段模型输出或整章原文塞进摘要栏（B27 CP3c / C1 P0）。
  """

  alias NovelAgent.Provider.Execution
  alias NovelCommon.AuthoringSemantics
  alias NovelCommon.Contracts.AuthoringTask
  alias NovelCommon.RequestIR.Operation
  alias NovelDomain.ChapterSummary
  alias NovelTelemetry.LogContext

  @doc "从 maintenance 输入生成四栏摘要 map；失败返回 `{:error, reason}`。"
  @spec generate(map()) :: {:ok, map()} | {:error, term()}
  def generate(input) when is_map(input), do: generate(input, nil)

  @doc false
  @spec generate(map(), NovelAgent.Provider.Execution.dependency() | nil) ::
          {:ok, map()} | {:error, term()}
  def generate(input, provider_execution) when is_map(input) do
    prose = input |> Map.get(:prose_text) |> normalize()

    cond do
      prose == "" ->
        {:error, :empty_prose}

      not match?(%AuthoringTask{}, Map.get(input, :task)) ->
        {:error, :authoring_task_missing}

      true ->
        task = Map.fetch!(input, :task)
        request = summary_request(task, prose)

        LogContext.with_step("chapter_summary", fn ->
          request
          |> complete(provider_execution)
          |> handle_completion()
        end)
    end
  end

  # 独立文本操作没有 AgentRun：以真实操作 profile 与任务来源构造 canonical IR，
  # 材料作为 application_base 进入统一投影，不伪造 run/session 或作者消息。
  defp summary_request(%AuthoringTask{} = task, prose) do
    {instructions, material} = build_prompt_parts(task, prose)

    Operation.text_operation(%{
      profile_ref: "chapter_summary",
      text: material,
      source_refs: task.source_refs,
      system: [
        run_role: "chapter_summary",
        instructions: instructions,
        constitution_version: NovelApplication.AuthoringTaskPolicy.version(),
        output_protocol_version: AuthoringSemantics.version()
      ]
    })
  end

  # 生产走统一 provider execution（purpose :narration）；测试可注入 execution 捕获
  # 真实构造的 canonical 请求（不改变生产路径）。
  defp complete(request, nil), do: Execution.complete(request, purpose: :narration)

  defp complete(request, provider_execution) do
    case Execution.result_fn(provider_execution) do
      result_fn when is_function(result_fn, 1) -> result_fn.(request)
      _ -> {:error, :provider_execution_missing}
    end
  end

  # Provider execution 的完成形态只有 `{:ok, %Result{}}` / `{:error, map()}`
  # （Execution.complete/2 契约）。
  defp handle_completion({:ok, %{tool_calls: [_ | _]}}),
    do: {:error, :unexpected_summary_tool_call}

  defp handle_completion({:ok, %{content: text}}) when is_binary(text),
    do: parse_sections(text)

  defp handle_completion({:error, reason}), do: {:error, reason}

  # 2026-11-06 裁决 A：角色规则/输出协议进入 canonical system 前缀；材料单独进
  # application_base。两者拼起来仍是同一条文本任务（规则真源不变）。
  defp build_prompt_parts(%AuthoringTask{} = task, prose) do
    labels = ChapterSummary.section_labels()

    sections_spec =
      Enum.map_join(ChapterSummary.section_order(), "\n", fn key ->
        "【#{labels[key]}】<这一栏的内容>"
      end)

    instructions =
      """
      本次你承担连续性维护助手的角色。

      #{AuthoringSemantics.static_block(task)}

      ## 角色输出格式
      严格按以下四栏输出，每栏一行，保留方括号标签；摘要不是全文，不要输出正文原句、
      不要加额外说明。目标 200~400 字。
      #{sections_spec}
      """
      |> String.trim()

    material =
      """
      #{AuthoringSemantics.dynamic_block(task)}


      ## 本次材料正文
      已采纳正文：
      #{prose}
      """
      |> String.trim()

    {instructions, material}
  end

  # 接收门只核四栏文本形状；正文提取与明确「（无）」的语义仍由 Domain 唯一负责。
  defp parse_sections(text) do
    if complete_section_lines?(text),
      do: {:ok, ChapterSummary.parse_sections(text)},
      else: {:error, :summary_sections_unparseable}
  end

  defp complete_section_lines?(text) do
    labels = ChapterSummary.section_labels()
    order = ChapterSummary.section_order()
    lines = String.split(text, ~r/\r?\n/u)
    lines = if List.last(lines) == "", do: Enum.drop(lines, -1), else: lines

    length(lines) == length(order) and
      Enum.all?(Enum.zip(lines, order), fn {line, key} ->
        prefix = "【#{labels[key]}】"
        line = String.trim(line)

        String.starts_with?(line, prefix) and
          String.trim(String.replace_prefix(line, prefix, "")) != ""
      end)
  end

  defp normalize(value) when is_binary(value), do: String.trim(value)
  defp normalize(_), do: ""
end
