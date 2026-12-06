defmodule NovelApplication.ChapterSummaryMaintenance do
  @moduledoc """
  正文采纳后的章摘要自动维护（异步、失败容忍，绝不阻断正文采纳主链）。
  直接通过 `NovelAgent.Provider.Gateway.execute/4` + `NovelCommon.RequestIR` 生成摘要并落 `ChapterSummaryRepo`。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.{Gateway, InferenceParams}
  alias NovelCommon.RequestIR
  alias NovelFoundation.Enums.AdoptionStatus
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
    trimmed = String.trim(prose)

    if trimmed == "" do
      {:error, :empty_prose}
    else
      generator = Keyword.get(opts, :generator, &generate_summary/1)
      chapter_title = Map.get(input, :chapter_title) || "当前章节"
      source_ref = Map.get(input, :source_ref) || "chapter:#{chapter_id}"

      with {:ok, summary_text} <- generator.(%{chapter_title: chapter_title, prose_text: trimmed}),
           summary_text <- String.trim(summary_text),
           true <- summary_text != "" || {:error, :empty_summary},
           {:ok, _} <- ChapterSummaryRepo.supersede_prior_accepted(work_id, chapter_id),
           {:ok, row} <-
             ChapterSummaryRepo.insert(%{
               work_id: work_id,
               chapter_id: chapter_id,
               status: AdoptionStatus.tentative(),
               summary_text: summary_text,
               source_ref: source_ref,
               revision_base: :crypto.hash(:sha256, trimmed) |> Base.encode16(case: :lower),
               material_scope: "chapter"
             }),
           {:ok, accepted} <- ChapterSummaryRepo.update_status(row, AdoptionStatus.accepted()) do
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

  defp generate_summary(%{chapter_title: title, prose_text: prose}) do
    ir =
      RequestIR.new(%{
        context_scope: :operation,
        run: %{run_id: "summary_" <> Ecto.UUID.generate()},
        system:
          RequestIR.system_envelope(run_role: "chapter_summarizer", instructions: @instructions),
        messages: [
          RequestIR.message(:user, :author, [
            RequestIR.text_block("请为《#{title}》提炼章节摘要：\n\n#{prose}")
          ])
        ],
        tools: [],
        projection: %{tool_choice: "none"}
      })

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
