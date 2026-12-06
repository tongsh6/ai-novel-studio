defmodule NovelApplication do
  require NovelTelemetry.LogEmit

  @moduledoc """
  Application 层根模块，提供现役 AgentRun 与作品持久化的业务接线。

  依赖：novel_agent、novel_domain、novel_persistence；不依赖 novel_web。
  """

  alias NovelAgent.Provider.Gateway
  alias NovelApplication.AuthorVisible.Presenter

  @doc """
  检查 LLM provider 连接状态。
  """
  @spec provider_health() :: {:ok, map()} | {:error, map()}
  def provider_health do
    metadata = Presenter.provider_health_metadata(Gateway.provider_metadata())

    case Gateway.health_check() do
      :ok -> {:ok, metadata}
      {:error, error} -> {:error, Map.put(metadata, :error, error)}
    end
  end

  @doc """
  返回可配置 provider 列表和当前运行时选择。

  返回值不包含 API key 等 secret。
  """
  @spec provider_options() :: %{current_provider: atom(), providers: [map()]}
  def provider_options do
    options = Gateway.provider_options() |> Presenter.provider_options()

    providers =
      Enum.map(options.providers, fn provider ->
        Map.put(
          provider,
          :context_window,
          NovelApplication.ContextPressure.window_info(to_string(provider.id))
        )
      end)

    %{options | providers: providers}
  end

  @doc """
  按当前运行时 provider 解析创作执行的上下文组装策略（VS-00C CP1）。

  在应用边界集中解析 provider→profile，挂到 DialogueContext envelope（`06` §5.3）；
  ContextAssembler 与 TurnExecutionService 只读 envelope，不直接够 provider 运行时。
  Gateway 不可用时安全回落地板档。
  """
  @spec current_assembly_policy() :: NovelDomain.AssemblyPolicy.t()
  def current_assembly_policy do
    provider =
      try do
        Gateway.provider_options() |> Map.get(:current_provider)
      rescue
        _ -> nil
      end

    NovelDomain.AssemblyPolicy.for_provider(provider)
  end

  @doc """
  保存当前运行时 provider 选择与配置。
  """
  @spec configure_provider(map()) ::
          {:ok, %{provider: atom(), model: String.t() | nil}} | {:error, map()}
  def configure_provider(attrs) when is_map(attrs) do
    Gateway.configure_provider(attrs)
  end

  @doc """
  使用传入 provider 配置做轻量连接测试，不改变当前运行时选择。
  """
  @spec test_provider(map()) ::
          {:ok, %{provider: atom(), model: String.t() | nil}} | {:error, map()}
  def test_provider(attrs) when is_map(attrs) do
    Gateway.test_provider(attrs)
  end

  @doc """
  使用传入 provider 配置实时拉取模型列表，不改变当前运行时选择。
  """
  @spec provider_models(map()) ::
          {:ok, %{provider: atom(), models: [map()]}} | {:error, map()}
  def provider_models(attrs) when is_map(attrs) do
    Gateway.provider_models(attrs)
  end

  @doc "返回 AgentRun 的作品上下文读取端口。"
  def persistence_fetcher, do: NovelPersistence.WorkspaceContext.context_fetcher_with_query()

  @doc "Current unresolved author questions from their existing lifecycle owner."
  def persistence_author_question_context_reader,
    do: &NovelApplication.AuthorQuestionService.open_context/2

  @doc "当前作品/会话的明确行为快照，与作者动作受理共用现有持久读取契约。"
  def persistence_behavior_snapshot_reader,
    do: &NovelPersistence.WorkSessionRepo.latest_behavior_snapshot/2

  @doc "返回现役 trace 持久化端口。"
  def persistence_tracer, do: NovelPersistence.WorkspaceContext.trace_persister()

  @doc "返回作者消息与结果登记所需的 interaction recorder。"
  def persistence_interaction_recorder,
    do: NovelPersistence.WorkspaceContext.interaction_recorder()

  @doc "ADR-0027 消息处置存储入口；测试可显式注入同形回调。"
  def persistence_interaction_lifecycle, do: &NovelPersistence.InteractionLifecycle.call/2

  @doc "返回 adoption writer 用于把作者采纳动作写入 authoritative state 证据。"
  def persistence_adoption_writer, do: NovelPersistence.AdoptionRepository.writer()

  @doc "返回 overwrite reader 用于采纳边界判断「同 title 章节是否已有已采纳正文」。"
  def persistence_overwrite_reader, do: NovelPersistence.AdoptionRepository.overwrite_reader()

  @doc """
  返回当前 canon 版本读端口（B47）：`(work_id, {:chapter_prose | :character_profile, ref}) ->
  {:ok, snapshot} | {:error, reason}`。采纳边界用它从持久事实自动发现 stale/冲突
  （`NovelDomain.CanonFreshness`），而不是依赖候选自报。
  """
  def persistence_canon_reader, do: &NovelPersistence.AdoptionRepository.canon_snapshot/2

  @doc "返回章节正文读端口：(work_id, chapter_ref) -> {:ok, current accepted material} | {:error, reason}。"
  def persistence_chapter_prose_reader,
    do: &NovelPersistence.ReadingProjectionRepo.accepted_chapter_material/2

  @doc "返回设定盘点材料读端口：`work_id -> [%{seq, title, prose}]`（优先章摘要，无摘要时回退已采纳正文）。"
  def persistence_fact_inventory_material_reader,
    do: &NovelPersistence.FactInventoryMaterialRepo.read/1

  @doc "返回工作假定物化写端口（VS-00G CP5b）：盘点产出的主角候选 → tentative Character。"
  def persistence_assumption_character_writer,
    do: &NovelPersistence.AssumptionRepo.materialize_character/1

  @doc "返回工作假定读端口（VS-00G CP5c）：「暂定设定」角色清单。"
  def persistence_assumption_character_reader,
    do: &NovelPersistence.AssumptionRepo.list_assumption_characters/1

  @doc "返回同名已确认角色检查端口（AU12 CP2：返回规范行主名与别名命中详情，未命中返回 nil）。"
  def persistence_accepted_character_name_checker,
    do: &NovelPersistence.AssumptionRepo.accepted_character_matching/2

  @doc """
  返回章摘要 maintainer：正文采纳完成后产连续性摘要（VS-00C CP2.1 / contract §5.3）。
  默认异步执行，测试环境可配置同步；失败容忍，绝不阻断正文采纳主链。
  """
  def chapter_summary_maintainer do
    generator = default_summary_generator()
    repo = default_summary_repo()
    fn input -> run_summary_maintenance_async(input, generator, repo) end
  end

  defp run_summary_maintenance_async(input, generator, repo) do
    task = fn ->
      NovelApplication.ChapterSummaryMaintenance.run_with_ledger(
        input,
        generator,
        repo,
        &ledger_maintenance_deps/0
      )
    end

    if sync_chapter_summary_maintenance?() do
      _ = task.()
      :ok
    else
      start_background_task(task)
    end
  end

  defp ledger_maintenance_deps do
    %{
      roster: &NovelPersistence.WorkArchiveRepo.characters/1,
      chapter_index: &NovelPersistence.LedgerRepository.chapter_index/1,
      summaries: &NovelPersistence.LedgerRepository.accepted_summaries_by_seq/1,
      profile: &NovelPersistence.WorkArchiveRepo.profile/1,
      # CP2b 节拍端口：达到章数节拍时全量对账并物化报告（TENTATIVE 作者裁决）。
      reconcile: fn work_id, current_seq ->
        NovelApplication.LedgerReconciliationService.materialize(
          work_id,
          NovelApplication.LedgerReconciliationService.persistence_deps(),
          NovelApplication.LedgerReconciliationService.persistence_report_repo(),
          current_seq
        )
      end,
      repo: %{
        list: &NovelPersistence.LedgerRepository.list_all/1,
        upsert: &NovelPersistence.LedgerRepository.upsert/1
      }
    }
  end

  @doc "账面读取端口（VS-00F CP1 / ADR-0026）：供写作上下文 progress_state 投影与探索面消费弧光账。"
  def persistence_ledger_reader, do: &NovelPersistence.LedgerRepository.list_all/1

  @doc "已写进度读取端口（WR01 写前推理 / R9 同源口径）：`%{chapter_seq, volume_seq}`。"
  def persistence_written_progress_reader,
    do: &NovelPersistence.LedgerRepository.written_progress/1

  @doc "本章使命暂定写入端口（WR01b）：按 work_id + chapter_id 落 `chapters.plan_direction`（作者版在场不覆盖）。"
  def persistence_chapter_mission_writer,
    do: &NovelPersistence.ChapterMissionRepo.put_tentative/3

  # WR01c：规划使命的 work 级持久写/读端口（plot flow 暂定落库与作者版直取）。
  def persistence_planning_mission_writer,
    do: &NovelPersistence.PlanningMissionRepo.put_tentative/2

  def persistence_planning_mission_reader,
    do: &NovelPersistence.PlanningMissionRepo.get_mission/1

  defp sync_chapter_summary_maintenance? do
    Application.get_env(:novel_application, :sync_chapter_summary_maintenance, false)
  end

  # D3：后台任务失败可观测——start 失败与任务内崩溃都留业务日志（此前双双静默，
  # fire-and-forget 丢摘要只能靠 carry 日志 prior_summaries empty 间接发现）。
  # 失败容忍语义不变：只记录，绝不上抛、绝不影响调用方主链。
  defp start_background_task(task) do
    observed = fn ->
      try do
        task.()
      rescue
        error ->
          NovelTelemetry.LogEmit.emit(:background_task, :run, :error, %{
            reason: inspect(error)
          })

          :error
      end
    end

    case Process.whereis(NovelApplication.BackgroundTaskSupervisor) do
      nil ->
        _ = observed.()

      _pid ->
        case Task.Supervisor.start_child(NovelApplication.BackgroundTaskSupervisor, observed) do
          {:ok, _pid} ->
            :ok

          {:error, reason} ->
            NovelTelemetry.LogEmit.emit(:background_task, :start, :error, %{
              reason: inspect(reason)
            })

            :ok
        end
    end

    :ok
  end

  defp default_summary_generator do
    &NovelApplication.ChapterSummaryGenerator.generate/1
  end

  defp default_summary_repo do
    %{
      supersede: &NovelPersistence.ChapterSummaryRepo.supersede_prior_accepted/2,
      insert: &NovelPersistence.ChapterSummaryRepo.insert/1,
      update_status: &NovelPersistence.ChapterSummaryRepo.update_status/2
    }
  end

  @doc "返回章摘要 reader port（VS-00C CP2.2）：`%{by_ref, previous}`，读取带来源的本章及前序摘要窗口。"
  def persistence_chapter_summary_reader do
    reader = NovelPersistence.WorkspaceContext.chapter_summary_reader()

    # D3：读取侧惰性补做——组装读摘要时顺带调度一次断供扫描（仅异步模式；同步测试环境不变）。
    # 只挂 previous（每次组装恰一次窗口读）；by_ref 定点读不触发后台补做。
    %{
      by_ref: reader.by_ref,
      previous: fn work_id, target, n ->
        maybe_schedule_summary_repair(work_id)
        reader.previous.(work_id, target, n)
      end
    }
  end

  defp maybe_schedule_summary_repair(work_id) do
    if not sync_chapter_summary_maintenance?() and
         is_pid(Process.whereis(NovelApplication.BackgroundTaskSupervisor)) do
      start_background_task(fn -> run_chapter_summary_repair(work_id) end)
    end

    :ok
  end

  @doc """
  D3 断供补做：找出「有 ACCEPTED 正文但无当前摘要」的章（cap 2/次防风暴），
  逐章重跑摘要维护（supersede+insert 单当前语义天然幂等）。失败容忍。
  """
  def run_chapter_summary_repair(work_id) when is_binary(work_id) do
    NovelApplication.ChapterSummaryMaintenance.repair(work_id, %{
      generator: default_summary_generator(),
      repo: default_summary_repo(),
      missing: &NovelPersistence.ChapterSummaryRepo.chapters_missing_summary/1,
      ledger_deps: &ledger_maintenance_deps/0
    })
  end

  def run_chapter_summary_repair(_work_id), do: :ok

  @doc "返回章节标题读端口：`(work_id) -> 当前作品章节全名列表`（供规划期 target_chapter 精确匹配）。"
  def persistence_chapter_titles_reader,
    do: NovelPersistence.WorkspaceContext.chapter_titles_reader()

  @doc "返回章索引读端口（B24 CP2）：`(work_id) -> [%{id, seq, title, has_prose}]`。"
  @spec persistence_chapter_index_reader() :: (String.t() -> [map()])
  def persistence_chapter_index_reader,
    do: NovelPersistence.WorkspaceContext.chapter_index_reader()

  @doc "B67 CP2：结构变更后重算机械账面（B30 重编号等）；失败只记业务日志，不影响已成功采纳。"
  def recompute_ledgers_after_structure_change(work_id) when is_binary(work_id) do
    NovelApplication.LedgerMaintenance.recompute_work(work_id, ledger_maintenance_deps())
  end

  @doc "返回角色主档案读端口：`(work_id) -> 当前作品已采纳角色列表`（设计 21 §7.2 主档案层）。"
  def persistence_character_reader, do: &NovelPersistence.WorkArchiveRepo.characters/1

  @doc "确认记忆读端口（CA02 / VS-00C §3.1）：`(work_id, opts) -> 分组确认记忆`，供写作事实/风格段与 evaluator 消费。"
  def persistence_memory_reader do
    fn work_id, opts -> NovelPersistence.WorkArchiveRepo.creative_facts(work_id, opts) end
  end
end
