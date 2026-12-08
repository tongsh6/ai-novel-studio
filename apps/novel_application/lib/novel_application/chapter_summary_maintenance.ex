defmodule NovelApplication.ChapterSummaryMaintenance do
  @moduledoc """
  正文采纳后的章摘要自动维护（异步、失败容忍，绝不阻断正文采纳主链）。
  直接通过 `NovelAgent.Provider.Gateway.execute/4` + `NovelCommon.RequestIR` 生成摘要并落 `ChapterSummaryRepo`。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.{Gateway, InferenceParams}
  alias NovelCommon.RequestIR
  alias NovelPersistence.ChapterSummaryRepo

  @instructions """
  你负责为已采纳的小说章节正文提炼简洁、忠实于原文的连续性章摘要（120-260字）。
  只陈述原文已发生的关键人物行动、信息揭露、局势变化与章尾状态；不要杜撰原文没有的情节，不要输出标题或客套话。
  """

  @doc "按配置异步（生产）或同步（测试）调度章摘要更新。"
  @spec schedule(map()) :: :ok
  def schedule(%{work_id: work_id, chapter_id: chapter_id, prose_text: prose} = input)
      when is_binary(work_id) and is_binary(chapter_id) and is_binary(prose) do
    if Application.get_env(:novel_application, :sync_chapter_summary_maintenance, false) do
      _ = run(input)
      :ok
    else
      NovelApplication.start_background_task(fn -> run(input) end)
    end
  end

  def schedule(_input), do: :ok

  @doc "同步生成并替换该章当前 ACCEPTED 摘要。"
  @spec run(map(), keyword()) :: {:ok, map()} | {:error, term()}
  def run(%{work_id: work_id, chapter_id: chapter_id, prose_text: prose} = input, opts \\ [])
      when is_binary(work_id) and is_binary(chapter_id) and is_binary(prose) do
    if String.trim(prose) == "" do
      {:error, :empty_prose}
    else
      generator = Keyword.get(opts, :generator, &generate_summary/1)
      chapter_title = Map.get(input, :chapter_title) || "当前章节"
      source_ref = Map.get(input, :source_ref) || "chapter:#{chapter_id}"

      source_hash = :crypto.hash(:sha256, prose) |> Base.encode16(case: :lower)

      with {:ok, summary_text} <-
             generator.(%{
               chapter_title: chapter_title,
               prose_text: prose,
               source_ref: source_ref,
               source_hash: source_hash
             }),
           summary_text <- String.trim(summary_text),
           true <- summary_text != "" || {:error, :empty_summary},
           {:ok, accepted} <-
             ChapterSummaryRepo.replace_if_current(
               work_id,
               chapter_id,
               source_hash,
               source_ref,
               summary_text
             ) do
        LogEmit.emit(:chapter_summary, :maintain, :done, %{
          work_id: work_id,
          chapter_id: chapter_id,
          summary_id: accepted.id
        })

        {:ok, accepted}
      else
        {:error, reason} ->
          LogEmit.emit(:chapter_summary, :maintain, :error, %{
            work_id: work_id,
            chapter_id: chapter_id,
            reason: inspect(reason)
          })

          {:error, reason}
      end
    end
  end

  @doc "摘要的应用任务与实际正文来源；不构造不存在的作者发言。"
  def summary_request(%{
        chapter_title: title,
        prose_text: prose,
        source_ref: ref,
        source_hash: hash
      }) do
    RequestIR.Operation.text_operation(%{
      profile_ref: "chapter_summarizer",
      system: [run_role: "chapter_summarizer", instructions: @instructions],
      text: "已采纳章节《#{title}》的正文：\n\n#{prose}",
      source_refs: [%{ref: ref, label: title, version: hash}]
    })
  end

  defp generate_summary(input) do
    ir = summary_request(input)

    with {:ok, prepared} <- RequestIR.select_supply(ir),
         {:ok, %{result: %{content: text}}} <-
           Gateway.execute(prepared, nil, InferenceParams.new(max_tokens: 600), purpose: :other) do
      {:ok, text || ""}
    else
      {:error, %{error: err}} -> {:error, err}
      {:error, reason} -> {:error, reason}
    end
  end
end
