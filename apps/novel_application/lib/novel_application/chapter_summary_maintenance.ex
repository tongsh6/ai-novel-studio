defmodule NovelApplication.ChapterSummaryMaintenance do
  @moduledoc """
  章摘要 maintenance 用例（VS-00C CP2.1 / contract §5.3）。

  正文采纳完成后产出该章的写后内容压缩摘要：
  旧 ACCEPTED 摘要 → SUPERSEDED，新 tentative → 自动 ACCEPTED（契约 §6.2 采纳档位=自动采纳）。

  **失败容忍**是硬不变量：生成器异常、持久化失败、任何 raise 都降级为
  `{:degraded, reason}` + `chapter_summary_maintenance.run.error` 业务日志（ADR-0018），
  **绝不抛错、绝不阻断正文采纳主链**（契约 §5.3）。

  生成器与仓储均为注入端口（house style：与 `adoption_writer` 同型），
  领域状态机 `NovelDomain.ChapterSummary` 是转换 SSOT，本用例只编排。
  """

  require NovelTelemetry.LogEmit

  alias NovelApplication.AuxTaskBuilder
  alias NovelApplication.LedgerMaintenance
  alias NovelDomain.ChapterSummary
  alias NovelTelemetry.LogEmit

  @typedoc "maintenance 输入：本次采纳的章锚点与正文。"
  @type input :: %{
          required(:work_id) => String.t(),
          required(:chapter_id) => String.t(),
          required(:prose_text) => String.t(),
          optional(:chapter_title) => String.t() | nil,
          optional(:source_ref) => String.t() | nil,
          optional(:revision_base) => String.t() | nil,
          # B27 CP3c/D4：摘要材料范围（整章 accepted 正文 vs 本次采纳片段）。
          # 采纳主链与断供补做都会显式传入，见 AuxTaskBuilder.for_chapter_summary/1。
          optional(:material_scope) => :chapter | :fragment
        }

  @typedoc "生成器：拿到正文，产出四栏 map（推荐）或整段文本。"
  @type generator :: (input() -> {:ok, map() | String.t()} | {:error, term()})

  @typedoc "仓储端口（注入持久化时由 NovelApplication 提供，对应 ChapterSummaryRepo）。"
  @type repo :: %{
          required(:supersede) => (String.t(), String.t() -> {:ok, non_neg_integer()}),
          required(:insert) => (map() -> {:ok, term()} | {:error, term()}),
          required(:update_status) => (term(), String.t() -> {:ok, term()} | {:error, term()})
        }

  @doc """
  产章摘要：supersede 旧 ACCEPTED → 生成 tentative（四栏）→ insert → 自动 accept。

  返回 `{:ok, ChapterSummary.t()}`（已 ACCEPTED）或 `{:degraded, reason}`。任何路径都不抛错。
  """
  @spec run(input(), generator(), repo()) :: {:ok, ChapterSummary.t()} | {:degraded, term()}
  def run(input, generator, repo) when is_function(generator, 1) and is_map(repo) do
    work_id = Map.get(input, :work_id)
    chapter_id = Map.get(input, :chapter_id)

    try do
      do_run(input, generator, repo, work_id, chapter_id)
    rescue
      error -> degrade(work_id, chapter_id, error)
    end
  end

  @doc """
  Post-adoption maintenance: finish the actual summary result before ledger update.
  Keep the original summary result even when ledger maintenance degrades.
  """
  @spec run_with_ledger(input(), generator(), repo(), (-> LedgerMaintenance.deps())) ::
          {:ok, ChapterSummary.t()} | {:degraded, term()}
  def run_with_ledger(input, generator, repo, ledger_deps) do
    result = run(input, generator, repo)
    maintain_ledger(input, result, ledger_deps.())
    result
  end

  @doc """
  Repair at most two missing current summaries from accepted chapter prose.
  Use the same post-adoption maintenance path and the supplied persistence ports.
  """
  def repair(work_id, %{
        generator: generator,
        repo: repo,
        missing: missing,
        ledger_deps: ledger_deps
      })
      when is_binary(work_id) do
    work_id
    |> missing.()
    |> Enum.take(2)
    |> Enum.each(fn %{chapter_id: chapter_id, prose_text: prose_text} ->
      LogEmit.emit(:chapter_summary_repair, :run, :start, %{
        work_id: work_id,
        chapter_id: chapter_id
      })

      input = %{
        work_id: work_id,
        chapter_id: chapter_id,
        prose_text: prose_text,
        source_ref: "summary_repair:#{chapter_id}",
        # B27 CP3c/D4：断供补做路径读取的是整章已采纳正文 → complete?=true；
        # 与采纳主路径的片段语义区分，二者共用同一摘要任务/生成器。
        material_scope: :chapter
      }

      result = run_with_ledger(input, generator, repo, ledger_deps)

      case result do
        {:ok, _summary} ->
          LogEmit.emit(:chapter_summary_repair, :run, :done, %{
            work_id: work_id,
            chapter_id: chapter_id
          })

        _degraded ->
          LogEmit.emit(:chapter_summary_repair, :run, :error, %{
            work_id: work_id,
            chapter_id: chapter_id
          })
      end
    end)

    :ok
  end

  # VS-00F CP1（ADR-0026 hook.UPDATE_LEDGERS）：章摘要产出后同任务串行更新弧光账
  # （提炼输入直接吃摘要文本，无回读竞态）。摘要降级则以空文本进入维护用例，由其
  # 降级路径登记 ledger.update.error；账面维护自身失败容忍，绝不影响采纳主链。
  defp maintain_ledger(input, {:ok, summary}, deps) do
    LedgerMaintenance.run(
      %{
        work_id: Map.get(input, :work_id),
        chapter_id: Map.get(input, :chapter_id),
        summary_text: summary.summary_text,
        prose_text: Map.get(input, :prose_text),
        # B27 CP3c：账面出处带真实摘要版本（revision_base），不带则保持旧默认 ref。
        summary_version: Map.get(input, :revision_base)
      },
      deps
    )
  end

  defp maintain_ledger(input, _degraded, deps) do
    LedgerMaintenance.run(
      %{
        work_id: Map.get(input, :work_id),
        chapter_id: Map.get(input, :chapter_id),
        summary_text: ""
      },
      deps
    )
  end

  defp do_run(input, generator, repo, work_id, chapter_id) do
    with :ok <- validate_anchor(work_id, chapter_id),
         {:ok, task} <- build_task(input),
         {:ok, summary_text} <- generate(generator, Map.put(input, :task, task)),
         tentative <- build_tentative(input, summary_text, task),
         {:ok, _superseded} <- repo.supersede.(work_id, chapter_id),
         {:ok, persisted} <- repo.insert.(to_attrs(tentative)),
         {:ok, accepted} <- ChapterSummary.accept(tentative),
         {:ok, _updated} <- repo.update_status.(persisted, accepted.status) do
      LogEmit.emit(:chapter_summary_maintenance, :run, :done, %{
        work_id: work_id,
        chapter_id: chapter_id,
        status: accepted.status,
        four_column: ChapterSummary.four_column?(summary_text)
      })

      {:ok, accepted}
    else
      {:error, reason} -> degrade(work_id, chapter_id, reason)
    end
  end

  # B27 CP3c：摘要任务语义由 application 组装（真实材料范围/版本），生成器只消费 task。
  defp build_task(input) do
    case AuxTaskBuilder.for_chapter_summary(input) do
      {:ok, task} -> {:ok, task}
      {:error, reason} -> {:error, {:authoring_task_invalid, reason}}
    end
  end

  defp validate_anchor(work_id, chapter_id)
       when is_binary(work_id) and is_binary(chapter_id),
       do: :ok

  defp validate_anchor(_work_id, _chapter_id), do: {:error, :missing_chapter_anchor}

  # 生成器既可返回四栏 map（推荐，render 保证四栏齐全），也可返回整段文本（兜底）。
  defp generate(generator, input) do
    case generator.(input) do
      {:ok, sections} when is_map(sections) ->
        {:ok, ChapterSummary.render_sections(sections)}

      {:ok, text} when is_binary(text) ->
        if ChapterSummary.four_column?(text) do
          {:ok, text}
        else
          {:ok, ChapterSummary.render_sections(%{plot: text})}
        end

      {:error, reason} ->
        {:error, reason}

      other ->
        {:error, {:bad_generator_output, other}}
    end
  end

  defp build_tentative(input, summary_text, task) do
    material_scope =
      case task.scope.coverage do
        :chapter -> "chapter"
        :single -> "fragment"
      end

    ChapterSummary.new(%{
      work_id: Map.get(input, :work_id),
      chapter_id: Map.get(input, :chapter_id),
      summary_text: summary_text,
      source_ref: Map.get(input, :source_ref),
      revision_base: Map.get(input, :revision_base),
      material_scope: material_scope
    })
  end

  defp to_attrs(%ChapterSummary{} = summary) do
    %{
      work_id: summary.work_id,
      chapter_id: summary.chapter_id,
      status: summary.status,
      summary_text: summary.summary_text,
      source_ref: summary.source_ref,
      revision_base: summary.revision_base,
      material_scope: summary.material_scope
    }
  end

  defp degrade(work_id, chapter_id, reason) do
    LogEmit.emit(:chapter_summary_maintenance, :run, :error, %{
      work_id: work_id,
      chapter_id: chapter_id,
      # D3 排查判例：此前所有失败一律标 :persistence_failed（provider 错也算），
      # 直接误导归因——按失败层诚实分类。
      reason_code: degrade_reason_code(reason),
      outcome_detail: inspect(reason)
    })

    {:degraded, reason}
  end

  defp degrade_reason_code(%{type: :provider_error}), do: :generation_failed
  defp degrade_reason_code(%{type: :timeout}), do: :generation_failed
  defp degrade_reason_code(:empty_prose), do: :empty_prose
  defp degrade_reason_code({:authoring_task_invalid, _reason}), do: :authoring_task_invalid
  defp degrade_reason_code(:summary_sections_unparseable), do: :generation_failed
  defp degrade_reason_code(_reason), do: :persistence_failed
end
