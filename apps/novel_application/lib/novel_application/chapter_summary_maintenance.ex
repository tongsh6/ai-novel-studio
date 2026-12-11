defmodule NovelApplication.ChapterSummaryMaintenance do
  @moduledoc """
  实际正文版本变更后的章摘要自动维护（异步、失败容忍，不阻断作者采纳主链）。
  通过统一 Provider.Execution 与明确选定的 RequestIR 生成摘要并落 ChapterSummaryRepo。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.{Execution, InferenceParams}
  alias NovelCommon.RequestIR
  alias NovelPersistence.{ChapterSummaryRepo, ReadingProjectionRepo}

  @instructions """
  你负责为已采纳的小说章节正文提炼简洁、忠实于原文的连续性章摘要（120-260字）。
  只陈述原文已发生的关键人物行动、信息揭露、局势变化与章尾状态；不要杜撰原文没有的情节，不要输出标题或客套话。
  """

  @doc "按配置异步（生产）或同步（测试）调度章摘要更新。"
  @spec schedule(map()) :: :ok
  def schedule(%{work_id: work_id, chapter_id: chapter_id, source_hash: hash} = input)
      when is_binary(work_id) and is_binary(chapter_id) and is_binary(hash) do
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
  def run(%{work_id: work_id, chapter_id: chapter_id, source_hash: source_hash}, opts \\ [])
      when is_binary(work_id) and is_binary(chapter_id) and is_binary(source_hash) do
    with {:ok, chapter} <- ReadingProjectionRepo.chapter_content(chapter_id, work_id),
         {:ok, input} <- maintenance_input(chapter, source_hash) do
      generator = Keyword.get(opts, :generator, &generate_summary/1)
      %{chapter_title: chapter_title, prose_text: prose, source_ref: source_ref} = input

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

  @doc "Do not consume model resources for a superseded, empty or already summarized version."
  def maintenance_input(
        %{id: id, title: title, source_hash: expected, content: text, chapter_summary: nil},
        expected
      ) do
    if String.trim(text) == "",
      do: {:error, :empty_prose},
      else:
        {:ok,
         %{
           chapter_title: title,
           prose_text: text,
           source_ref: "chapter:#{id}",
           source_hash: expected
         }}
  end

  def maintenance_input(%{source_hash: expected}, expected),
    do: {:error, :summary_already_current}

  def maintenance_input(_, _), do: {:error, :stale_prose_base}

  @doc "摘要的应用任务与实际正文来源；不构造不存在的作者发言。"
  def summary_request(%{
        chapter_title: title,
        prose_text: prose,
        source_ref: ref,
        source_hash: hash
      }) do
    RequestIR.Operation.request(%{
      profile_ref: "chapter_summarizer",
      system: [run_role: "chapter_summarizer", instructions: @instructions],
      material: %{
        "facts" => %{
          "chapters" => [
            %{
              "ref" => ref,
              "title" => title,
              "source_hash" => hash,
              "prose_text" => prose
            }
          ]
        },
        "coverage" => %{ref => %{"status" => "complete"}}
      },
      source_refs: [%{ref: ref, label: title, version: hash}]
    })
  end

  defp generate_summary(input) do
    ir = summary_request(input)

    with {:ok, prepared} <- RequestIR.select_supply(ir),
         {:ok, %{result: %{content: text}}} <-
           Execution.execute(prepared,
             params: InferenceParams.new(max_tokens: 600),
             purpose: :other
           ) do
      {:ok, text || ""}
    else
      {:error, %{error: err}} -> {:error, err}
      {:error, reason} -> {:error, reason}
    end
  end
end
