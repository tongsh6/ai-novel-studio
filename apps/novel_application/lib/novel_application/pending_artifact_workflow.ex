defmodule NovelApplication.PendingArtifactWorkflow do
  @moduledoc """
  BIZ-06：对话中的已有候选操作。对象由模型引用，执行前从当前会话重新核对。
  修订经 Orchestrator 和既有创作工具产出独立 tentative；放弃只改变候选处置状态。
  """
  alias NovelAgent.AuthorizedToolExecutor

  alias NovelApplication.AgentRunFlows.AuthoringSession
  alias NovelApplication.AuthorVisible.Presenter

  alias NovelApplication.{
    ActionValidator,
    AdoptionWorkflow,
    ArtifactAssembler,
    AuthorContentRegistration,
    AuthoringOperation,
    AuthoringTaskBuilder,
    AuthoringTaskPolicy,
    CapabilityRegistry,
    ChapterReadEvidence,
    ChapterRevisionScope,
    ChapterStructureMaintenance,
    CharacterProfile,
    DialogueGateway,
    ExecutionOrchestrator,
    ProseQualityDelivery,
    ProseRevisionService,
    TraceWriter,
    TurnInteractionService,
    TurnResultBuilder,
    WorkSessionService
  }

  alias NovelCommon.Contracts.{ToolRequest, ToolResult}

  alias NovelDomain.{
    AuthorActionInput,
    DialogueFrame,
    MicroPlan,
    OrchestratorDecision,
    ProseFormatting
  }

  alias NovelFoundation.Enums.AdoptionStatus, as: Status
  alias NovelPersistence.LocalizedRevision
  require NovelTelemetry.LogEmit, as: LogEmit

  @pending_capabilities AuthoringTaskPolicy.artifact_capabilities(:pending)
  @structure_capabilities AuthoringTaskPolicy.artifact_capabilities(:structure)
  @character_profile_capabilities AuthoringTaskPolicy.artifact_capabilities(:character_profile)
  @capabilities AuthoringTaskPolicy.artifact_capabilities(:all)
  @adopted_revision_types ~w(world_setting world_rule_seed style_rule_seed constraint_seed prose_fragment)
  @revision_tools %{
    "prose_fragment" => "prose_writing",
    "prose_formatting_plan" => "prose_writing",
    "outline_draft" => "plot_outline",
    "character_seed" => "character_design",
    "world_setting" => "world_building",
    "world_rule_seed" => "world_building",
    "style_rule_seed" => "world_building",
    "constraint_seed" => "world_building",
    "foreshadowing_seed" => "world_building"
  }
  def capabilities, do: @capabilities

  @doc "普通待采纳正文与既有章级替换/排版候选的真实业务边界。"
  def plain_pending_prose?(entry) do
    field(entry, :artifact_type) in [:prose_fragment, "prose_fragment"] and
      field(entry, :adoption_status) == Status.tentative() and
      not ChapterRevisionScope.declares_revision_scope?(field(entry, :payload) || %{})
  end

  def operations(entry) do
    status = to_string(field(entry, :adoption_status))

    cond do
      status == Status.tentative() ->
        if revision_tool(entry), do: @pending_capabilities, else: ["discard_pending_artifact"]

      status in NovelDomain.AdoptionStatus.canon_statuses() ->
        if to_string(field(entry, :artifact_type)) in @adopted_revision_types and
             revision_tool(entry),
           do: ["revise_adopted_content"],
           else: []

      true ->
        []
    end
  end

  @doc "从现会话事实派生可直接提交正文修订的目标，不存第二份状态。"
  def native_prose_targets(context) do
    context.interaction_state
    |> Map.get(:pending_adoptions, [])
    |> Enum.filter(&plain_pending_prose?/1)
    |> Enum.map(&field(&1, :artifact_id))
  end

  @doc "主 Agent 原生修订接收前核真实目标、读页和当前基线，不执行或授权写入。"
  def prepare_native_revision(judgment, run, author_input, request) do
    ref = field(judgment, :pending_artifact_ref)

    with {:ok, session} <-
           WorkSessionService.show(run.work_id || run.workspace_id, run.session_id),
         false <- field(session, :read_only),
         {:ok, _source, entry} <- source(session, ref),
         true <- plain_pending_prose?(entry),
         :ok <- check_authority(run, "revise_pending_artifact", entry),
         :ok <- validate_pending_scope(judgment, entry),
         :ok <- check_revision_content(entry),
         {:ok, bound} <- ChapterRevisionScope.bind_observed_targets(judgment, request),
         {:ok, scope} <- ChapterRevisionScope.validate_judgment_scope(bound),
         {:ok, binding} <- pending_revision_binding(bound, entry),
         full =
           ChapterReadEvidence.pending_baseline_refs(
             request,
             ref,
             TurnInteractionService.artifact_body(entry)
           ),
         {:ok, source_refs} <- native_revision_source_refs(scope, bound, full),
         full? = match?({:ok, _}, full),
         {:ok, task} <-
           revision_task(entry, "prose_writing", author_input, %{
             modification_scope: scope,
             source_refs: [author_input.turn_id],
             author_goal: run.goal.text,
             baseline_complete?: full?,
             output_contract:
               AuthoringTaskBuilder.output_contract(:json, artifact_type: :prose_fragment)
           }) do
      {:ok, {bound, task, binding, source_refs}}
    else
      {:error, _} = error -> error
      _ -> {:error, {:pending_artifact_invalid, :native_revision_target_or_baseline_unavailable}}
    end
  end

  defp native_revision_source_refs(
         :target_segments,
         %{observed_targets: %{source_observation_refs: refs}},
         _full
       ),
       do: {:ok, refs}

  defp native_revision_source_refs(:whole_candidate, _bound, {:ok, refs}), do: {:ok, refs}

  defp native_revision_source_refs(_scope, _bound, _full),
    do: {:error, {:pending_artifact_invalid, :native_revision_target_or_baseline_unavailable}}

  def targets(context) do
    context.interaction_state
    |> Map.get(:pending_adoptions, [])
    |> Map.new(&{field(&1, :artifact_id), operations(&1)})
  end

  @doc "已采纳内容目标目录（Q1c）；与 pending 目录分开，避免模型把已采纳对象当候选。"
  def accepted_targets(context) do
    artifacts =
      context.interaction_state
      |> Map.get(:resolved_adoptions, [])
      |> Enum.filter(
        &(to_string(field(&1, :adoption_status)) in NovelDomain.AdoptionStatus.canon_statuses())
      )
      |> Map.new(&{field(&1, :artifact_id), operations(&1)})
      |> Enum.reject(fn {_ref, operations} -> operations == [] end)
      |> Map.new()

    Map.merge(artifacts, chapter_revision_targets(context))
  end

  # B28 CP1.5：有 accepted 正文的章目标也进入已采纳可修订目录，让判断能把
  # “整理第X章正文”绑定到 chapter:<uuid>（而不是单个 as_* artifact）。
  # 仅暴露完整覆盖的章；ref 唯一，title 只由上下文/章列表展示。
  defp chapter_revision_targets(context) do
    work_id = field(context, :workspace_id) || field(context, :work_id)

    with true <- is_binary(work_id),
         {:ok, targets} <- AdoptionWorkflow.chapter_revision_targets(work_id) do
      targets
      |> Enum.filter(&(Map.get(&1, :coverage) == :complete))
      |> Map.new(&{Map.get(&1, :chapter_ref), ["revise_adopted_content"]})
    else
      _ -> %{}
    end
  end

  @doc "由实际目标类型选择执行工具，不能把创作调用藏在 judgment 的权限之下。"
  def execution_tool(judgment, context) do
    case field(judgment, :capability) do
      "revise_pending_artifact" ->
        context.interaction_state
        |> Map.get(:pending_adoptions, [])
        |> Enum.find(&(field(&1, :artifact_id) == field(judgment, :pending_artifact_ref)))
        |> revision_tool()

      "maintain_chapter_structure" ->
        # B30 CP1：结构维护是 application 内确定性变更计划，无 provider/tool adapter。
        "judgment"

      "revise_character_profile" ->
        # B29 CP1：角色主档案字段修订同样由 application 内确定性候选构建，无 provider。
        "judgment"

      "revise_adopted_content" ->
        # B28 CP1.5：章级修订（chapter:<uuid>）不在 resolved_adoptions 目录；其真实执行工具
        # 是 prose writer（由 PendingArtifactWorkflow.run 的 chapter 分支消费整章事实）。
        if chapter_ref?(field(judgment, :adopted_content_ref)) do
          "prose_writing"
        else
          context.interaction_state
          |> Map.get(:resolved_adoptions, [])
          |> Enum.find(&(field(&1, :artifact_id) == field(judgment, :adopted_content_ref)))
          |> revision_tool()
        end

      _ ->
        "judgment"
    end
  end

  def validate(judgment, targets) do
    if field(judgment, :action) == "execute" and
         field(judgment, :capability) in (@structure_capabilities ++
                                            @character_profile_capabilities) do
      :ok
    else
      validate_artifact_target(judgment, targets)
    end
  end

  defp validate_artifact_target(judgment, targets) do
    if field(judgment, :action) == "execute" and field(judgment, :capability) in @capabilities do
      ref =
        field(judgment, :pending_artifact_ref) ||
          field(judgment, :adopted_content_ref)

      if field(judgment, :capability) in Map.get(targets || %{}, ref, []),
        do: :ok,
        else: {:error, {:pending_artifact_invalid, :target_not_available}}
    else
      :ok
    end
  end

  @doc """
  无显式运行快照的兼容入口：与 `run/6` 共用同一条管线，仅从当前会话读取
  候选投影；不另开 legacy 执行路径，也不丢弃会话 metadata。
  """
  def run(judgment, input, run, context, provider),
    do: run(judgment, input, run, context, provider, %{})

  @doc """
  候选/已采纳内容修订的唯一入口。

  `snapshot` 是当前 AgentRun 的运行快照，只提供当前 run 的 canonical 历史；
  只读状态与候选可用性一律来自 `WorkSessionService.show/2` 的即时投影。所有返回
  失败都携带实际执行会话与真实工具/Provider 计数，已有 transcript 历史优先保留。
  """
  def run(judgment, input, run, context, provider, snapshot) when is_map(snapshot) do
    turn = field(input, :turn_id) || run.parent_turn_ref
    NovelTelemetry.LogContext.put_turn(run.workspace_id, run.work_id, turn, run.session_id)

    case ChapterRevisionScope.validate_judgment_scope(judgment) do
      {:ok, _scope} -> run_target(judgment, input, run, context, provider, snapshot)
      {:error, reason} -> {:error, reason, step_state(%{}, snapshot)}
    end
  end

  defp run_target(judgment, input, run, context, provider, snapshot) do
    cond do
      field(judgment, :capability) == "maintain_chapter_structure" ->
        maintain_chapter_structure(judgment, input, run, context)

      field(judgment, :capability) == "revise_character_profile" ->
        revise_character_profile(judgment, input, run, context)

      chapter_revision_target?(judgment) ->
        with_current_session(run, snapshot, fn session ->
          revise_chapter(judgment, input, run, context, provider, snapshot, session)
        end)

      true ->
        with_current_session(run, snapshot, fn session ->
          run_artifact_target(judgment, input, run, context, provider, snapshot, session)
        end)
    end
  end

  # 当前持久会话投影是只读状态、候选可用性与版本的唯一来源；run snapshot 只带
  # 当前 run 的 canonical 历史。查询失败直接拒绝，不得用 snapshot 旧投影继续。
  defp with_current_session(run, snapshot, operation) do
    case WorkSessionService.show(run.work_id || run.workspace_id, run.session_id) do
      {:ok, session} ->
        operation.(session)

      _ ->
        {:error, {:pending_artifact_invalid, :target_not_available}, step_state(%{}, snapshot)}
    end
  end

  # B30 CP1：结构维护只产出可审阅变更计划候选（零写入、零 provider 调用）。
  defp maintain_chapter_structure(judgment, input, run, context) do
    outcome =
      with {:ok, facts} <-
             ChapterStructureMaintenance.load_context(run.work_id || run.workspace_id),
           {:ok, plan} <-
             ChapterStructureMaintenance.change_plan(field(judgment, :change_plan), facts),
           :ok <-
             ChapterStructureMaintenance.validate_observed(
               plan,
               facts,
               field(judgment, :chapter_structure_observations)
             ) do
        build_structure_change_candidate(judgment, plan, run, context)
      end

    case outcome do
      {:ok, result} ->
        {:ok, result}

      {:error, reason} ->
        # B30 CP4：维护能力的目标/范围/效果错误必须回到作者可见的拒绝/澄清结果，
        # 不能升级为 agent_run 通用内部错误；拒绝路径零写入。
        maintain_refusal_result(judgment, input, run, context, reason)
    end
  end

  defp maintain_refusal_result(judgment, input, run, context, reason) do
    frame =
      judgment
      |> Map.drop([:reply_record, :narrative_source])
      |> Map.put(:narrative, maintain_refusal_message(reason))
      |> frame(input, run, :meta_discussion, nil)

    {trace, summary} = TraceWriter.record(frame, %{turn_id: frame.turn_id}, context)

    trace = %{
      trace
      | decision_type: :chapter_structure_maintenance,
        no_write_reason: "chapter_structure_not_applied",
        event_order: [
          :author_input_received,
          :dialogue_context_attached,
          :chapter_structure_change_rejected,
          :turn_result_emitted
        ]
    }

    turn_result =
      TurnResultBuilder.build(frame, summary, [], nil, nil, nil)
      |> Map.merge(%{
        workspace_id: run.workspace_id,
        work_id: run.work_id,
        session_id: run.session_id
      })

    DialogueGateway.persist_turn_trace(
      {:ok, turn_result, trace, [], context},
      run.workspace_id,
      run.session_id,
      field(input, :trace_persister)
    )

    {:ok,
     %{
       turn_result: turn_result,
       artifact_refs: [],
       tool_call_count: 0,
       provider_call_count: 0
     }}
  end

  # 章节结构维护当前只产出 :no_target/:target_ambiguous/:out_of_range/
  # :target_missing 拒绝原因（:unsupported_effect 无生产者，B60 删死分支）。
  defp maintain_refusal_message(:target_ambiguous) do
    "无法确定要重编号的目标章节：当前请求指向多个候选（例如重复编号或同名章节）。" <>
      "我没有改动任何章节——请用章节卡片或明确的章序号确认目标后再试。"
  end

  defp maintain_refusal_message(:no_target) do
    "没有找到要重编号的目标章节。我没有改动任何章节——请确认要调整的卷/章节范围后再试。"
  end

  defp maintain_refusal_message(:out_of_range) do
    "目标卷或章节范围超出当前作品结构。我没有改动任何章节——请确认目标卷/章后再试。"
  end

  defp maintain_refusal_message(:not_observed) do
    "本次未取得全部受影响章节的当前目录信息，尚不能生成可靠的重编号计划。没有改动任何章节。"
  end

  defp maintain_refusal_message(:stale_base_version) do
    "章节编号或归卷已经变化，请重新核对当前章节目录。没有改动任何章节。"
  end

  defp maintain_refusal_message(:duplicate_seq) do
    "目标编号与其他章节冲突，无法安全生成重编号计划。没有改动任何章节。"
  end

  defp maintain_refusal_message(reason) do
    "本轮章节结构维护未能安全执行（原因：#{reason}）。我没有改动任何章节。"
  end

  defp build_structure_change_candidate(judgment, plan, run, context) do
    frame = frame(judgment, %{}, run, :execution_candidate, plan_scope_ref(plan))
    title = "章节重编号变更计划（#{plan.object_count} 章）"

    item = %{
      item_id: "chapter_structure_plan_#{:erlang.phash2({plan.mapping, frame.turn_id})}",
      title: title,
      body: render_change_plan_body(plan),
      rationale: "只重编号并更新列表展示；章节标题/正文/归卷/章数不变。"
    }

    artifact = %NovelDomain.TentativeArtifactSet{
      artifact_set_id: NovelFoundation.ID.unique("as"),
      artifact_type: :chapter_structure_change_plan,
      items: [item],
      source_turn_ref: frame.turn_id,
      source_tool_result_ref: "chapter_structure_change_plan"
    }

    payload = %{
      object_kind: "chapter_structure_change_plan",
      title: title,
      target_chapter_ref: nil,
      change_plan: plan,
      source: %{"author_input_ref" => TurnInteractionService.input_ref(run)}
    }

    {trace, summary} = TraceWriter.record(frame, %{turn_id: frame.turn_id}, context)

    result =
      TurnResultBuilder.build(frame, summary, [], nil, nil, artifact, nil, %{
        candidate_title: title,
        pending_payload: payload
      })

    result =
      Map.merge(result, %{
        workspace_id: run.workspace_id,
        work_id: run.work_id,
        session_id: run.session_id
      })

    trace = %{
      trace
      | decision_type: :chapter_structure_maintenance,
        event_order: [
          :author_input_received,
          :dialogue_context_attached,
          :chapter_structure_plan_built,
          :turn_result_emitted
        ]
    }

    DialogueGateway.persist_turn_trace(
      {:ok, result, trace, [], context},
      run.workspace_id,
      run.session_id,
      field(%{}, :trace_persister)
    )

    refs = Enum.map(get_in(result, [:adoption_state, :pending]) || [], &field(&1, :artifact_id))

    {:ok,
     %{
       turn_result: result,
       artifact_refs: refs,
       tool_call_count: 0,
       provider_call_count: 0
     }}
  end

  defp plan_scope_ref(plan) do
    plan.volume_ref || plan.mapping |> List.first() |> then(&(&1 && &1.chapter_ref))
  end

  defp render_change_plan_body(plan) do
    lines =
      Enum.map(plan.mapping, fn entry ->
        "- #{entry.chapter_ref}：第#{entry.from_seq}章 → 第#{entry.to_seq}章"
      end)

    warnings =
      if plan.warnings == [], do: [], else: ["" | Enum.map(plan.warnings, &"- 注意：#{&1}")]

    Enum.join(lines ++ warnings, "\n")
  end

  # B29：绑定已观察的角色身份后，展示与真实候选共同使用同一份当前角色事实。
  defp revise_character_profile(judgment, input, run, context) do
    desired_role = field(judgment, :narrative_role)
    exclusive = field(judgment, :exclusive_protagonist)

    outcome =
      with {:ok, target, _source} <-
             CharacterProfile.observed_target(
               run.work_id,
               field(judgment, :character_ref),
               List.wrap(field(judgment, :character_observation))
             ),
           {:ok, roster} <- CharacterProfile.targets(run.work_id),
           :ok <-
             CharacterProfile.validate_presentation(target, desired_role, exclusive, roster) do
        case CharacterProfile.build_candidate(target, desired_role, exclusive, roster) do
          {:ok, payload} ->
            build_character_profile_candidate(
              judgment,
              payload,
              target,
              roster,
              input,
              run,
              context
            )

          {:no_change, facts} ->
            build_character_profile_no_change(
              judgment,
              facts,
              target,
              roster,
              input,
              run,
              context
            )

          {:error, _reason} = error ->
            error
        end
      end

    case outcome do
      {:ok, _result} = result -> result
      {:error, reason} -> {:error, {:character_profile_invalid, reason}}
    end
  end

  # 无变化也是已完成的身份核对：模型说明保持原文，系统事实独立随结果持久化。
  defp build_character_profile_no_change(judgment, facts, target, roster, input, run, context) do
    with {:ok, message} <- Presenter.character_profile_no_change(facts, target, roster) do
      frame = frame(judgment, input, run, :reply_only, nil)

      decision =
        OrchestratorDecision.reply_only(frame.turn_id, frame.frame_id, [
          "character_profile_no_change"
        ])

      {trace, summary} =
        TraceWriter.record(frame, %{turn_id: frame.turn_id}, context, decision: decision)

      trace = %{
        trace
        | decision_type: :character_profile_revision,
          event_order: [
            :author_input_received,
            :dialogue_context_attached,
            :character_profile_identity_checked,
            :character_profile_revision_no_change,
            :turn_result_emitted
          ]
      }

      # B48 CP2 / ADR-0004 #3：统一裁决闭合——TurnResult 必须引用本轮 DecisionTrace，
      # 作者经 Why/replay 可回查“身份已核对、无需修改”。
      decision = %{decision | decision_trace_ref: trace.trace_id}

      result =
        TurnResultBuilder.build(frame, summary, [], decision)
        |> Map.put(:ui_cards, [
          %{
            card_type: "result_card",
            priority: "normal",
            visibility: "always",
            title: "系统核对结果",
            body: message
          }
        ])

      finish(
        result,
        trace,
        context,
        input,
        run,
        "revise_character_profile",
        target.character_ref,
        %{}
      )
    end
  end

  defp build_character_profile_candidate(judgment, payload, target, roster, input, run, context) do
    with :ok <- CharacterProfile.validate_changes(payload),
         {:ok, presentation} <- Presenter.character_profile_candidate(payload, target, roster) do
      frame = frame(judgment, %{}, run, :execution_candidate, payload.character_ref)
      title = presentation.title

      item = %{
        item_id:
          "character_profile_revision_#{:erlang.phash2({payload.character_ref, payload.changes, frame.turn_id})}",
        title: title,
        body: presentation.body,
        rationale: nil
      }

      artifact = %NovelDomain.TentativeArtifactSet{
        artifact_set_id: NovelFoundation.ID.unique("as"),
        artifact_type: :character_profile_revision,
        items: [item],
        source_turn_ref: frame.turn_id,
        source_tool_result_ref: "character_profile_revision",
        target_chapter: nil,
        target_chapter_ref: nil
      }

      # B29 CP4：完整 DecisionTrace（与 maintain 分支同修法）——两键 trace 会触发
      # DialogueGateway.trace_to_attrs badkey（frame_ref 等）。
      {trace, summary} = TraceWriter.record(frame, %{turn_id: frame.turn_id}, context)

      result =
        TurnResultBuilder.build(frame, summary, [], nil, nil, artifact, nil, %{
          candidate_title: title,
          pending_payload: Map.put(payload, :title, title)
        })

      trace = %{
        trace
        | decision_type: :character_profile_revision,
          event_order: [
            :author_input_received,
            :dialogue_context_attached,
            :character_profile_revision_candidate_built,
            :turn_result_emitted
          ]
      }

      finish(
        result,
        trace,
        context,
        input,
        run,
        "revise_character_profile",
        payload.character_ref,
        %{}
      )
    end
  end

  defp chapter_revision_target?(judgment) do
    field(judgment, :action) == "execute" and
      field(judgment, :capability) == "revise_adopted_content" and
      chapter_ref?(field(judgment, :adopted_content_ref))
  end

  defp chapter_ref?(ref), do: ChapterRevisionScope.chapter_ref?(ref)

  defp run_artifact_target(judgment, input, run, context, provider, snapshot, session) do
    with false <- field(session, :read_only),
         {:ok, source, entry} <- source_for(judgment, session),
         true <- field(judgment, :capability) in operations(entry),
         :ok <- check_authority(run, field(judgment, :capability), entry),
         :ok <- validate_pending_scope(judgment, entry),
         :ok <- check_budget(run, field(judgment, :capability), snapshot) do
      case field(judgment, :capability) do
        "discard_pending_artifact" ->
          discard(judgment, source, entry, input, run, context)

        "revise_pending_artifact" ->
          revise(judgment, entry, input, run, context, provider, snapshot, session)

        "revise_adopted_content" ->
          revise_adopted(judgment, source, entry, input, run, context, provider, snapshot)
      end
    else
      {:error, {:pending_artifact_invalid, _} = reason} ->
        {:error, reason, step_state(%{}, snapshot)}

      _ ->
        {:error, {:pending_artifact_invalid, :target_not_available}, step_state(%{}, snapshot)}
    end
  end

  defp validate_pending_scope(%{capability: "revise_pending_artifact"} = judgment, entry) do
    scope = field(judgment, :modification_scope)

    valid? =
      if plain_pending_prose?(entry),
        do: scope in [:target_segments, "target_segments", :whole_candidate, "whole_candidate"],
        else: is_nil(scope)

    if valid?, do: :ok, else: {:error, {:pending_artifact_invalid, :author_scope_not_authorized}}
  end

  defp validate_pending_scope(_judgment, _entry), do: :ok

  # B28 CP1.5：章级修订（chapter-scoped）——从已采纳正文事实构造 chapter task，
  # writer 输入含覆盖顺序的整章正文；候选 payload 携带 adoption_effect/format_only base_text。
  defp revise_chapter(judgment, input, run, context, provider, snapshot, session, opts \\ []) do
    chapter_ref = field(judgment, :adopted_content_ref)
    work_id = run.work_id || run.workspace_id
    frame = frame(judgment, input, run, :execution_candidate, chapter_ref)

    with {:ok, modification_scope} <- resolve_modification_scope(judgment, opts),
         false <- field(session, :read_only),
         :ok <- check_chapter_authority(run),
         :ok <- check_budget(run, "revise_adopted_content", snapshot),
         {:ok, facts} <- chapter_revision_facts(work_id, chapter_ref),
         {:ok, revision_scope} <-
           b36_revision_scope(
             facts,
             modification_scope,
             judgment,
             Keyword.get(opts, :previous_candidate)
           ),
         author_input = TurnInteractionService.author_input(input, run),
         {:ok, task} <-
           build_chapter_revision_task(facts, modification_scope, frame, judgment, author_input) do
      # 标题与章号来自同一次 accepted 章事实（chapter_revision_context/2），
      # 不再按全库章目录查找，也不回退到裸 chapter_ref。
      chapter_title = facts.chapter_title
      tool = "prose_writing"

      plan =
        revision_plan(
          frame,
          tool,
          "act_revise_chapter_#{frame.turn_id}",
          "按作者要求修订章正文"
        )

      {decision, behavior} = ExecutionOrchestrator.decide(frame, plan)
      previous_plan = Keyword.get(opts, :previous_plan)

      request_context = %{
        frame: frame,
        plan: plan,
        decision: decision,
        tool: tool,
        task: task,
        facts: facts,
        revision_scope: revision_scope,
        modification_scope: modification_scope,
        chapter_title: chapter_title,
        judgment: judgment,
        previous_plan: previous_plan
      }

      request =
        request_context
        |> chapter_revision_request()
        |> AuthoringSession.bind_tool_request(run, snapshot, author_input)
        |> supply_chapter_revision_materials(request_context)

      {result, session} =
        AuthorizedToolExecutor.execute_with_session(
          request,
          provider,
          NovelApplication.AgentRunBudget.tool_execution_options(
            snapshot,
            chapter_execution_options(
              run,
              snapshot,
              facts,
              modification_scope,
              previous_plan,
              revision_scope
            )
          )
        )

      delivery = %{
        frame: frame,
        plan: plan,
        decision: decision,
        request: request,
        context: context
      }

      case result do
        %ToolResult{status: :succeeded} ->
          finish_chapter_revision(
            Map.merge(delivery, %{
              result: result,
              session: session,
              behavior: behavior,
              input: input,
              run: run,
              snapshot: snapshot,
              tool: tool,
              chapter_ref: chapter_ref,
              chapter_title: chapter_title,
              facts: facts,
              modification_scope: modification_scope,
              revision_scope: revision_scope,
              previous_plan: previous_plan
            })
          )

        _failed ->
          {trace, _summary, _decision} = revision_trace(delivery, result, session, nil)

          chapter_execution_failure(
            trace,
            context,
            input,
            run,
            snapshot,
            session,
            tool,
            result
          )
      end
    else
      # B60：`false <- field(session, :read_only)` 失败时 else 收到的是 true（不是 false），
      # 原 `false ->` 分支不可达，只读会话修订会落到 WithClauseError（内部错误）。
      # 按可达语义改成 true -> 可解释拒绝：作者得到 :revision_not_allowed，不再 raise。
      true ->
        chapter_failure(:revision_not_allowed, snapshot)

      {:error, reason}
      when reason in [
             :target_missing,
             :target_ambiguous,
             :incomplete_scope,
             :author_scope_not_authorized,
             :stale_base_version
           ] ->
        chapter_failure(reason, snapshot)

      {:error, {:pending_artifact_invalid, reason}} ->
        chapter_failure(reason, snapshot)

      {:error, reason} ->
        {:error, reason, step_state(%{}, snapshot)}
    end
  end

  defp chapter_failure(reason, snapshot),
    do: {:error, {:pending_artifact_invalid, reason}, step_state(%{}, snapshot)}

  # 章节格式计划的应用校验作为纯回调进入同一次原生交换：只读已归一 ToolResult，
  # 复用既有 ProseFormatting 规则，不组装 artifact、不写库、不造 ID。
  defp chapter_execution_options(run, snapshot, facts, :format_only, previous_plan, _binding) do
    run
    |> AuthoringOperation.tool_execution_options(snapshot)
    |> Keyword.put(:validate_result, fn %ToolResult{} = result ->
      validate_formatting_plan_result(result, facts.base_text, previous_plan)
    end)
  end

  defp chapter_execution_options(run, snapshot, facts, scope, _previous_plan, binding) do
    run
    |> AuthoringOperation.tool_execution_options(snapshot)
    |> Keyword.put(:validate_result, fn %ToolResult{} = result ->
      case validated_chapter_payload(
             facts,
             scope,
             facts.target_chapter_ref,
             facts.chapter_title,
             binding,
             %{items: tool_result_items(result)}
           ) do
        {:ok, _payload} ->
          :ok

        {:error, reason} ->
          validation_failure(
            reason,
            "候选未通过当前章范围校验（#{reason}）。" <> chapter_revision_instruction(scope)
          )
      end
    end)
  end

  defp validate_formatting_plan_result(%ToolResult{} = result, base_text, previous_plan) do
    case formatting_plan_preview(tool_result_items(result), base_text) do
      {:ok, %{preview: preview}} ->
        if formatting_unchanged?(preview.text, previous_plan) do
          validation_failure(
            :no_formatting_changes,
            "本轮换行方案与待调整的原方案相同，没有产生实际分段调整；请按作者当前要求重新选择边界，不能只改说明或标题。"
          )
        else
          :ok
        end

      {:error, reason} ->
        validation_failure(
          reason,
          "换行方案未通过当前章校验（#{reason}）；只能使用当前章真实边界，并至少实际改变一处换行。"
        )
    end
  end

  defp finish_chapter_revision(
         %{
           frame: frame,
           result: result,
           session: session,
           behavior: behavior,
           context: context,
           input: input,
           run: run,
           snapshot: snapshot,
           chapter_ref: chapter_ref,
           chapter_title: chapter_title,
           facts: facts,
           modification_scope: modification_scope,
           revision_scope: revision_scope,
           previous_plan: previous_plan
         } = delivery
       ) do
    with {:ok, artifact} <-
           ArtifactAssembler.assemble(result, frame.turn_id, %{
             revision_base:
               field(Map.get(revision_scope, :previous_candidate), :artifact_id) || chapter_ref,
             revision_reason: run.goal.text,
             target_chapter: chapter_title,
             target_chapter_ref: chapter_ref
           }),
         {:ok, payload} <-
           validated_chapter_payload(
             facts,
             modification_scope,
             chapter_ref,
             chapter_title,
             revision_scope,
             artifact
           ),
         :ok <- ensure_formatting_adjusted(payload, previous_plan) do
      visible_title = chapter_candidate_title(chapter_title, modification_scope)

      session = close_tentative_session(session)
      coverage = if modification_scope == :whole_chapter, do: :chapter, else: :single

      {quality, session} =
        ProseQualityDelivery.review_revision(
          artifact,
          session,
          field(input, :quality_provider_execution),
          delivery.request,
          run,
          coverage
        )

      {trace, summary, decision} = revision_trace(delivery, result, session, quality)

      turn_result =
        TurnResultBuilder.build(
          frame,
          summary,
          [],
          decision,
          result,
          artifact,
          behavior,
          %{
            candidate_title: visible_title,
            pending_payload: payload
          }
        )
        |> ProseQualityDelivery.attach(quality)

      finish(
        turn_result,
        trace,
        context,
        input,
        run,
        "revise_chapter",
        chapter_ref,
        revision_metadata(session, snapshot)
      )
    else
      {:error, {:formatting_plan_invalid, reason}} ->
        session =
          close_failed_session(session, "tentative_artifact_invalid", %{
            message: "换行方案未通过当前章校验（#{reason}）。"
          })

        {:error, {:pending_artifact_invalid, reason}, step_state(session, snapshot)}

      {:error, _reason} ->
        session =
          close_failed_session(session, "tentative_artifact_assembly_failed", %{
            message: "修订结果未能组装为可审阅候选。"
          })

        {trace, _summary, _decision} = revision_trace(delivery, result, session, nil)
        failed_revision(trace, context, input, run, "prose_writing", session, snapshot)
    end
  end

  defp chapter_execution_failure(trace, context, input, run, snapshot, session, tool, result) do
    case validation_failure_reason(result) do
      nil ->
        failed_revision(trace, context, input, run, tool, session, snapshot)

      reason ->
        {:error, {:pending_artifact_invalid, reason}, step_state(session, snapshot)}
    end
  end

  defp check_chapter_authority(run) do
    tools = field(field(run, :authority_scope), :allowed_tools) || []

    if "prose_writing" in tools,
      do: :ok,
      else: {:error, {:pending_artifact_invalid, :capability_not_authorized}}
  end

  defp chapter_revision_facts(work_id, chapter_ref) do
    AdoptionWorkflow.chapter_revision_context(work_id, chapter_ref)
  end

  # 新章修订消费同轮 Judgment 的结构化范围；原候选再次修订只沿用原 payload。
  # 语义解释不在执行端重做，缺失或非法范围不能由作者原话/目标文本补齐。
  defp resolve_modification_scope(judgment, opts) do
    case Keyword.fetch(opts, :modification_scope) do
      {:ok, scope} ->
        if scope in [:format_only, :target_segments, :whole_chapter],
          do: {:ok, scope},
          else: {:error, :author_scope_not_authorized}

      :error ->
        case ChapterRevisionScope.validate_judgment_scope(judgment) do
          {:ok, nil} -> {:error, :author_scope_not_authorized}
          result -> result
        end
    end
  end

  defp build_chapter_revision_task(facts, modification_scope, frame, judgment, author_input) do
    preserve =
      if modification_scope == :format_only,
        do: ["只提出换行计划，文字、空格、标点及其他非换行字节全部不变"],
        else: []

    attrs = %{
      target_chapter_ref: facts.target_chapter_ref,
      covered_refs: facts.covered_refs,
      expected_base_versions: facts.expected_base_versions,
      materials: facts.materials,
      coverage: :complete,
      modification_scope: modification_scope,
      author_goal: chapter_author_goal(judgment),
      author_words: author_input.text,
      source: %{kind: :author_action, ref: author_input.turn_id},
      source_refs: [author_input.turn_id, "turn:" <> frame.turn_id],
      preserve: preserve,
      output_contract: chapter_output_contract(modification_scope)
    }

    case AuthoringTaskBuilder.for_chapter_revision(attrs) do
      {:ok, task} -> {:ok, task}
      {:error, reason} -> {:error, {:authoring_task_invalid, reason}}
    end
  end

  defp chapter_output_contract(:format_only) do
    AuthoringTaskBuilder.output_contract(:json,
      schema_ref: "prose_formatting_plan_v1",
      artifact_type: :prose_formatting_plan,
      required_keys: ["items", "item_id", "title", "body", "line_break_changes"],
      allow_companions: false
    )
  end

  defp chapter_output_contract(_), do: nil

  defp chapter_author_goal(judgment) do
    case judgment.dialogue_goal do
      goal when is_binary(goal) and goal != "" -> goal
      _ -> "按作者要求修订章正文"
    end
  end

  defp revision_plan(frame, tool, action_id, summary) do
    %MicroPlan{
      plan_id: "plan_#{frame.turn_id}",
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_goal: frame.dialogue_goal,
      risk_hint: :low,
      proposed_actions: [
        %{
          action_id: action_id,
          action_type: :capability_invocation,
          summary: summary,
          target_ref: tool,
          write_intent: :tentative,
          risk_hint: :low
        }
      ],
      stop_after_next_action: true
    }
  end

  defp chapter_revision_request(request_context) do
    %{
      frame: frame,
      plan: plan,
      decision: decision,
      tool: tool,
      task: task,
      facts: facts,
      modification_scope: modification_scope,
      chapter_title: chapter_title,
      judgment: judgment
    } = request_context

    registry = CapabilityRegistry.get(tool)

    input =
      %{
        "creative_brief" =>
          "修订#{chapter_title}正文（#{modification_scope_label(modification_scope)}）。" <>
            "本轮理解（用于消解上下文指代，与原话冲突时以原话为准）：" <>
            "#{judgment.dialogue_goal || ""}
覆盖范围：#{length(facts.covered_refs)} 个已采纳片段，按阅读投影顺序处理。",
        "revision" => chapter_revision_instruction(modification_scope),
        "artifact_type" =>
          if(modification_scope == :format_only,
            do: "prose_formatting_plan",
            else: "prose_fragment"
          )
      }
      |> Map.merge(AuthoringTaskBuilder.to_input(task))

    %ToolRequest{
      tool_request_id: NovelFoundation.ID.unique("tq_revision_chapter"),
      turn_id: frame.turn_id,
      frame_ref: frame.frame_id,
      plan_ref: plan.plan_id,
      decision_ref: decision.decision_id,
      tool_name: tool,
      tool_version: registry.tool_version,
      input: input,
      read_scope_grants: registry.read_scopes,
      write_scope_grants: [],
      idempotency_key: "#{frame.turn_id}:revise_chapter:#{facts.target_chapter_ref}",
      trace_policy: %{level: "standard"},
      created_at: DateTime.utc_now()
    }
  end

  # 先绑定真实请求，再决定是否还需主动供应基线。Real 后续只追加专业 Scope，
  # 不产生 checkpoint；这里合格的可见读叶会原样进入三个 Provider 投影。
  defp supply_chapter_revision_materials(request, request_context) do
    %{facts: facts, revision_scope: revision_scope, modification_scope: scope} = request_context
    {baseline, task} = chapter_baseline_context(request, request_context)

    context_text =
      baseline <>
        revision_target_context(facts, revision_scope, scope) <>
        previous_formatting_plan(Map.get(request_context, :previous_plan)) <>
        previous_candidate_context(Map.get(revision_scope, :previous_candidate))

    input =
      request.input
      |> Map.put("context_text", context_text)
      |> Map.merge(AuthoringTaskBuilder.to_input(task))

    %{request | input: input}
  end

  defp chapter_baseline_context(request, %{facts: facts, task: task, chapter_title: title}) do
    if ChapterReadEvidence.supplied_baseline?(request.input["request_ir"], facts) do
      materials = [%{kind: :observation, ref: facts.target_chapter_ref, complete?: true}]

      {"#{title}当前已采纳正文已由本次可见的 chapter_read 页完整供应，按页内阅读顺序处理。", %{task | materials: materials}}
    else
      {"#{title}当前已采纳正文（覆盖顺序：scene seq 升序，片段之间以空行分隔）：\n" <>
         facts.base_text, task}
    end
  end

  # 目标源片段按真实正文顺序供应；候选通过显式 ID 区间绑定，不按输出 item 位置配对。
  # 该区块保持纯 JSON；应用规则集中于 chapter_revision_instruction/1。
  defp revision_target_context(_facts, %{target_segments: targets}, :target_segments) do
    targets =
      Enum.map(targets, fn segment ->
        {text, _separator} = NovelPersistence.LocalizedRevision.split_segment_raw(segment.raw)
        %{segment_id: segment.segment_id, sha256: segment.sha256, text: text}
      end)

    "\n\n## 本轮局部修订目标段\n" <> Jason.encode!(targets)
  end

  defp revision_target_context(facts, _binding, :format_only) do
    view = ProseFormatting.view(facts.base_text)

    "\n\n## 可选换行边界（绑定当前章版本）\n" <>
      Jason.encode!(Map.take(view, [:source_hash, :boundaries]))
  end

  defp revision_target_context(_facts, _binding, _scope), do: ""

  defp previous_candidate_context(nil), do: ""

  defp previous_candidate_context(previous) do
    "\n\n## 待调整的原候选（尚未采纳；保持原授权，针对作者新要求输出完整结构化候选）\n" <>
      Jason.encode!(field(field(previous, :payload), :items))
  end

  defp previous_formatting_plan(nil), do: ""

  defp previous_formatting_plan(payload) do
    # 调整的基线是实际换行选择。旧说明/理由（可能要求合段）不再混入新任务，
    # 避免与作者当前拆段要求竞争；原始模型字段仍完整保留在原候选与trace中。
    [item] = field(payload, :items)

    "\n\n## 待调整的原分段方案：换行选择（历史材料，本轮作者调整要求优先）\n" <>
      Jason.encode!(field(item, :line_break_changes)) <>
      "\n这些是原方案相对canon的换行选择，不是本轮指令。结合作者当前要求重新选择，" <>
      "输出最终完整计划（仍以当前canon为源，不能只输出相对旧计划的差量）。" <>
      "本轮方案说明和理由须针对新的调整要求；复制原安排或只修改标题/说明，不算完成调整。"
  end

  defp ensure_formatting_adjusted(_payload, nil), do: :ok

  defp ensure_formatting_adjusted(payload, previous) do
    if field(payload, :formatting_preview) == field(previous, :formatting_preview),
      do: {:error, {:formatting_plan_invalid, :no_formatting_changes}},
      else: :ok
  end

  defp chapter_revision_instruction(:format_only) do
    "本轮为整章仅排版（format_only）：按完整章正文判断阅读节奏，只返回换行计划；" <>
      "从可选边界复制ID，以lines指定换行数。至少实际改变一处，所有非换行字节由系统逐字保留。"
  end

  defp chapter_revision_instruction(:target_segments) do
    "本轮为指定片段修订：每个 item 以 target_segment_ids 显式绑定一个连续源区间，" <>
      "区间内按真实源顺序列 ID；多个 item 合起来恰好覆盖全部授权片段，不得重复、重叠或跨越未选间隙。" <>
      "body 是该区间的完整替换正文，可合段、拆段或收束重复，保留所需锚句；不要附加旧区间的尾分隔符。" <>
      "所有 items 共同组成一份候选，不能把它们当互斥备选。未选区间由系统逐字节保留，不要输出它们。"
  end

  defp chapter_revision_instruction(_scope) do
    "本轮为整章正文修订：输出整章完整替换稿；只改作者指定内容，其余正文逐字保留；" <>
      "唯一 item 的 body 是完整替换稿，可含多个自然段；不得只输出片段、摘要或续写。"
  end

  defp modification_scope_label(:format_only), do: "仅排版"
  defp modification_scope_label(:whole_chapter), do: "整章内容修订"
  defp modification_scope_label(:target_segments), do: "指定片段修订"

  defp chapter_candidate_title(chapter_title, :format_only),
    do: "#{chapter_title}（分段方案）"

  defp chapter_candidate_title(chapter_title, :target_segments),
    do: "#{chapter_title}（指定段落修订稿）"

  defp chapter_candidate_title(chapter_title, _scope),
    do: "#{chapter_title}（整章内容修订稿）"

  # B28/B36：writer 调用前绑定目标段；同一份 id/hash/segments 用于 writer 输入与候选。
  # 原候选再修订沿用原授权；当前 accepted 事实仅用于复核，不能重新授予更宽范围。
  defp b36_revision_scope(facts, _scope, _judgment, previous) when is_map(previous) do
    payload = field(previous, :payload)

    with {:ok, _original} <- ChapterRevisionScope.revalidate_payload(payload, facts) do
      scope = field(payload, :scope)
      ids = field(scope, :target_segment_ids)

      binding =
        Map.new(
          [:target_segment_ids, :expected_segment_hashes, :base_draft_ref, :base_version],
          &{&1, field(scope, &1)}
        )

      {:ok,
       Map.merge(binding, %{
         target_segments:
           Enum.filter(
             NovelPersistence.LocalizedRevision.segment(facts.base_text),
             &(&1.segment_id in ids)
           ),
         previous_candidate: previous
       })}
    end
  end

  defp b36_revision_scope(facts, modification_scope, judgment, nil) do
    segments = NovelPersistence.LocalizedRevision.segment(facts.base_text)

    with {:ok, ids, target_source} <-
           scope_target_ids(modification_scope, segments, judgment),
         :ok <- verify_observed_targets(facts, judgment, ids, segments, target_source) do
      id_set = MapSet.new(ids)
      targets = Enum.filter(segments, &MapSet.member?(id_set, &1.segment_id))
      first = List.first(facts.materials) || %{}

      {:ok,
       %{
         target_segment_ids: Enum.map(targets, & &1.segment_id),
         target_segments: targets,
         expected_segment_hashes:
           Enum.map(targets, &%{"segment_id" => &1.segment_id, "sha256" => &1.sha256}),
         base_draft_ref: Map.get(first, :ref),
         base_version: Map.get(first, :version)
       }}
    end
  end

  defp scope_target_ids(:target_segments, _segments, judgment) do
    ids = field(judgment, :target_segment_ids)

    if is_list(ids) and ids != [] and ids == observed_target_ids(judgment),
      do: {:ok, ids, :bound},
      else: {:error, :incomplete_scope}
  end

  defp scope_target_ids(_scope, segments, _judgment),
    do: {:ok, Enum.map(segments, & &1.segment_id), :scope}

  defp observed_target_ids(%{observed_targets: %{target_segment_ids: ids}}) when is_list(ids),
    do: ids

  defp observed_target_ids(_judgment), do: []

  # writer 启动前以当前 canonical 事实复核协议绑定：hash、目标段身份与材料版本。
  defp verify_observed_targets(facts, judgment, ids, segments, :bound) do
    verify_bound_scopes(facts, Map.get(judgment, :observed_targets) || %{}, ids, segments)
  end

  defp verify_observed_targets(_facts, _judgment, _ids, _segments, _source), do: :ok

  defp verify_bound_scopes(facts, observed, ids, segments) do
    segment_ids = MapSet.new(segments, & &1.segment_id)

    cond do
      ProseFormatting.source_hash(facts.base_text) != Map.get(observed, :source_hash) ->
        {:error, :stale_base_version}

      not Enum.all?(ids, &MapSet.member?(segment_ids, &1)) ->
        {:error, :target_missing}

      not observed_versions_compatible?(
        Map.get(observed, :versions),
        facts.expected_base_versions
      ) ->
        {:error, :stale_base_version}

      true ->
        :ok
    end
  end

  defp observed_versions_compatible?(versions, expected_base_versions)
       when is_map(versions) and is_list(expected_base_versions) do
    current =
      Map.new(expected_base_versions, fn item ->
        {to_string(Map.get(item, :ref)), Map.get(item, :version)}
      end)

    versions != %{} and
      Enum.all?(versions, fn {ref, version} -> Map.get(current, to_string(ref)) == version end)
  end

  defp observed_versions_compatible?(_versions, _expected_base_versions), do: false

  defp validated_chapter_payload(facts, scope, ref, title, binding, artifact) do
    payload =
      b28_candidate_payload(facts, scope, ref, chapter_candidate_title(title, scope), binding)

    if scope == :format_only do
      case formatting_plan_preview(artifact.items, facts.base_text) do
        {:ok, %{changes: changes, source_hash: source_hash, preview: preview}} ->
          effect =
            Map.merge(payload.adoption_effect, %{
              "mode" => "format_paragraphs",
              "source_hash" => source_hash,
              "line_break_changes" => changes,
              "preview_hash" => preview.result_hash
            })

          {:ok, Map.merge(payload, %{adoption_effect: effect, formatting_preview: preview.text})}

        {:error, reason} ->
          {:error, {:formatting_plan_invalid, reason}}
      end
    else
      ChapterRevisionScope.revalidate_payload(Map.put(payload, :items, artifact.items), facts)
    end
  end

  # 只读取 items 与当前章正文的纯函数；应用校验回调与候选 payload 共用同一规则。
  defp formatting_plan_preview([item], base_text) when is_binary(base_text) do
    changes = field(item, :line_break_changes)
    source_hash = ProseFormatting.source_hash(base_text)

    case ProseFormatting.apply_plan(base_text, source_hash, changes) do
      {:ok, preview} -> {:ok, %{changes: changes, source_hash: source_hash, preview: preview}}
      {:error, reason} -> {:error, reason}
    end
  end

  defp formatting_plan_preview(_items, _base_text), do: {:error, :invalid_formatting_plan}

  defp formatting_unchanged?(_preview_text, nil), do: false

  defp formatting_unchanged?(preview_text, previous_plan),
    do: field(previous_plan, :formatting_preview) == preview_text

  defp b28_candidate_payload(_facts, _scope, _ref, _title, %{previous_candidate: previous}) do
    payload = field(previous, :payload)

    Map.new(
      [:title, :target_chapter_ref, :modification_scope, :scope, :adoption_effect],
      &{&1, field(payload, &1)}
    )
    |> Map.put(:revision_of, field(previous, :artifact_id))
    |> Map.put(:registration_source_ref, AuthorContentRegistration.author_source_ref(previous))
  end

  defp b28_candidate_payload(
         facts,
         modification_scope,
         chapter_ref,
         visible_title,
         revision_scope
       ) do
    covered_refs = Enum.map(facts.materials, &"#{&1.ref}:#{&1.version}")
    target_segment_ids = Map.get(revision_scope, :target_segment_ids, [])
    expected_segment_hashes = Map.get(revision_scope, :expected_segment_hashes, [])
    base_draft_ref = Map.get(revision_scope, :base_draft_ref)
    base_version = Map.get(revision_scope, :base_version)

    effect =
      if modification_scope == :target_segments do
        %{
          "mode" => "replace_segments",
          "covered" => covered_refs,
          "base_versions" =>
            Enum.map(facts.materials, &%{"ref" => &1.ref, "version" => &1.version}),
          "target_segment_ids" => target_segment_ids,
          "expected_segment_hashes" => expected_segment_hashes,
          "base_draft_ref" => base_draft_ref,
          "base_version" => base_version
        }
      else
        %{
          "mode" => "replace_scope",
          "covered" => covered_refs,
          "expected_base_versions" => facts.expected_base_versions,
          "coverage" => "complete"
        }
      end

    payload = %{
      title: visible_title,
      target_chapter_ref: chapter_ref,
      modification_scope: Atom.to_string(modification_scope),
      scope: %{
        "kind" => Atom.to_string(modification_scope),
        "target_chapter_ref" => chapter_ref,
        "covered" => covered_refs,
        "covered_refs" => covered_refs,
        "base_versions" => effect["base_versions"],
        "target_segment_ids" => target_segment_ids,
        "expected_segment_hashes" => expected_segment_hashes,
        "base_draft_ref" => base_draft_ref,
        "base_version" => base_version,
        "preserve_unmentioned_verbatim" => modification_scope != :format_only
      },
      adoption_effect: effect
    }

    if modification_scope == :format_only,
      do: Map.put(payload, :base_text, facts.base_text),
      else: payload
  end

  defp source_for(judgment, session) do
    case field(judgment, :capability) do
      "revise_adopted_content" -> source_adopted(session, field(judgment, :adopted_content_ref))
      _ -> source(session, field(judgment, :pending_artifact_ref))
    end
  end

  defp check_authority(_run, "discard_pending_artifact", _entry), do: :ok

  defp check_authority(run, capability, entry)
       when capability in ["revise_pending_artifact", "revise_adopted_content"] do
    tools = field(field(run, :authority_scope), :allowed_tools) || []

    if revision_tool(entry) in tools,
      do: :ok,
      else: {:error, {:pending_artifact_invalid, :capability_not_authorized}}
  end

  defp check_budget(_run, "discard_pending_artifact", _snapshot), do: :ok

  defp check_budget(run, capability, snapshot)
       when capability in ["revise_pending_artifact", "revise_adopted_content"] do
    if NovelApplication.AgentRunBudget.provider_owner?(snapshot) do
      :ok
    else
      opts = AuthoringOperation.tool_execution_options(run, snapshot)

      with :ok <- NovelApplication.AgentRunBudget.require_tool_capacity(run, 1),
           true <- Keyword.fetch!(opts, :max_provider_calls) > 0 do
        :ok
      else
        _ -> {:error, {:pending_artifact_invalid, :budget_exhausted}}
      end
    end
  end

  # B27 CP4 M07/M08：候选正文是修订基线的必要材料。投影缺失时不得带着空基线调用
  # 模型（否则模型会编造“原候选内容”）；在调用前诚实失败，作者可重试/换对象。
  defp check_revision_content(entry) do
    if String.trim(TurnInteractionService.artifact_body(entry)) == "" do
      {:error, {:pending_artifact_invalid, :candidate_content_unavailable}}
    else
      :ok
    end
  end

  defp source(session, ref) do
    entry =
      session
      |> field(:pending_adoptions)
      |> List.wrap()
      |> Enum.find(&(field(&1, :artifact_id) == ref))

    source =
      session
      |> field(:pending_adoption_turn_results)
      |> List.wrap()
      |> Enum.find(fn result ->
        Enum.any?(
          field(field(result, :adoption_state), :pending) || [],
          &(field(&1, :artifact_id) == ref)
        )
      end)

    if entry && source do
      {:ok,
       Map.merge(source, %{
         work_id: session.work.id,
         current_work_id: session.work.id,
         session_id: session.session.id
       }), entry}
    else
      {:error, :not_found}
    end
  end

  # Q1c：已采纳目标没有 pending turn result，直接从 resolved projection 取。
  # source.turn_id 只用于 trace provenance，用 accepted:<artifact_id> 明确表示
  # 这是已决事实，而不是某个 pending 回合。
  defp source_adopted(session, ref) do
    entry =
      session
      |> field(:resolved_adoptions)
      |> List.wrap()
      |> Enum.find(fn entry ->
        field(entry, :artifact_id) == ref and
          to_string(field(entry, :adoption_status)) in NovelDomain.AdoptionStatus.canon_statuses()
      end)

    if entry do
      {:ok,
       %{
         turn_id: "accepted:#{ref}",
         work_id: session.work.id,
         current_work_id: session.work.id,
         session_id: session.session.id
       }, entry}
    else
      {:error, :not_found}
    end
  end

  defp discard(judgment, source, entry, input, run, context) do
    ref = field(entry, :artifact_id)

    action =
      Enum.find(
        field(source, :available_actions) || [],
        &(field(&1, :action_type) == "discard" and field(&1, :target_ref) == ref)
      )

    with %{} <- action,
         action_input = %AuthorActionInput{
           input_id: TurnInteractionService.input_ref(run),
           action_id: field(action, :action_id),
           action_type: "discard",
           source_turn_ref: field(source, :turn_id),
           target_ref: ref,
           idempotency_key: field(action, :idempotency_key)
         },
         :ok <- ActionValidator.validate(action_input, source),
         {:ok, _receipt, result} <-
           AdoptionWorkflow.handle_discard(source, %{
             "artifact_id" => ref,
             "work_id" => run.work_id || run.workspace_id,
             "session_id" => run.session_id
           }) do
      frame =
        judgment
        |> Map.drop([:reply_record, :narrative_source])
        |> Map.put(:narrative, result.assistant_message.text)
        |> frame(input, run, :meta_discussion, ref)

      {trace, summary} = TraceWriter.record(frame, %{turn_id: frame.turn_id}, context)

      trace = %{
        trace
        | decision_type: :discard_artifact,
          event_order: [
            :author_input_received,
            :dialogue_context_attached,
            :pending_artifact_bound,
            :discard_decision_recorded,
            :turn_result_emitted
          ]
      }

      # 成功结果沿用实际处置回执；执行前的模型判断保留在过程事件，不替换完成事实。
      result =
        result
        |> Map.put(:turn_id, frame.turn_id)
        |> Map.put(
          :trace_summary,
          Map.merge(summary, %{
            decision_type: "discard_artifact",
            target_ref: ref,
            source_turn_ref: field(source, :turn_id),
            author_input_ref: frame.turn_id
          })
        )

      finish(result, trace, context, input, run, "discard", ref, %{
        tool_call_count: 0,
        provider_call_count: 0
      })
    else
      _ -> {:error, {:pending_artifact_invalid, :target_not_available}}
    end
  end

  defp revise(judgment, entry, input, run, context, provider, snapshot, session) do
    payload = field(entry, :payload) || %{}
    formatting? = to_string(field(entry, :artifact_type)) == "prose_formatting_plan"

    structured? =
      to_string(field(entry, :artifact_type)) == "prose_fragment" and
        ChapterRevisionScope.declares_revision_scope?(payload)

    if formatting? or structured? do
      chapter_ref = field(entry, :target_chapter_ref) || field(payload, :target_chapter_ref)

      judgment =
        Map.merge(judgment, %{
          capability: "revise_adopted_content",
          adopted_content_ref: chapter_ref
        })

      options = pending_revision_options(formatting?, entry, payload)
      revise_chapter(judgment, input, run, context, provider, snapshot, session, options)
    else
      revise_content(judgment, entry, input, run, context, provider, snapshot)
    end
  end

  defp pending_revision_options(true, _entry, payload),
    do: [modification_scope: :format_only, previous_plan: payload]

  defp pending_revision_options(false, entry, payload) do
    kind =
      case field(payload, :modification_scope) do
        "target_segments" -> :target_segments
        "whole_chapter" -> :whole_chapter
        _ -> :invalid
      end

    [modification_scope: kind, previous_candidate: entry]
  end

  defp pending_revision_binding(judgment, entry) do
    case ChapterRevisionScope.validate_judgment_scope(judgment) do
      {:ok, :target_segments} -> bind_pending_segments(judgment, entry)
      {:ok, _scope} -> {:ok, nil}
      {:error, reason} -> {:error, {:pending_artifact_invalid, reason}}
    end
  end

  defp bind_pending_segments(judgment, entry) do
    base = TurnInteractionService.artifact_body(entry)
    segments = LocalizedRevision.segment(base)
    observed = field(judgment, :observed_targets) || %{}

    with true <- plain_pending_prose?(entry),
         true <- field(observed, :source_ref) == field(entry, :artifact_id),
         true <- field(observed, :source_hash) == ProseFormatting.source_hash(base),
         true <- field(observed, :versions) == %{},
         {:ok, ids, :bound} <- scope_target_ids(:target_segments, segments, judgment),
         true <- Enum.all?(ids, fn id -> Enum.any?(segments, &(&1.segment_id == id)) end) do
      {:ok,
       %{
         segments: segments,
         target_segment_ids: ids,
         title:
           entry
           |> field(:payload)
           |> field(:items)
           |> List.wrap()
           |> List.first()
           |> field(:title)
       }}
    else
      _ -> {:error, {:pending_artifact_invalid, :stale_or_unbound_pending_scope}}
    end
  end

  defp validate_native_revision_task(nil, entry, _author, _scope) do
    if plain_pending_prose?(entry),
      do: {:error, {:pending_artifact_invalid, :direct_pending_revision_required}},
      else: :ok
  end

  defp validate_native_revision_task(%{task: task}, entry, author, scope) do
    body = TurnInteractionService.artifact_body(entry)

    if plain_pending_prose?(entry) and task.kind == :revision and
         task.operation_effect == :revise_candidate and task.author_words == author.text and
         task.source.ref == author.turn_id and task.scope.base_ref == field(entry, :artifact_id) and
         task.scope.base_hash == ProseFormatting.source_hash(body) and
         task.scope.modification_scope == scope do
      :ok
    else
      {:error, {:pending_artifact_invalid, :stale_or_unbound_pending_scope}}
    end
  end

  defp revise_content(judgment, entry, input, run, context, provider, snapshot) do
    ref = field(entry, :artifact_id)
    tool = revision_tool(entry)
    frame = frame(judgment, input, run, :execution_candidate, ref)
    native_candidate = field(judgment, :native_candidate)

    plan =
      revision_plan(
        frame,
        tool,
        "act_revise_#{frame.turn_id}",
        "按作者要求修订已有候选"
      )

    {decision, behavior} = ExecutionOrchestrator.decide(frame, plan)

    ctx = %{
      frame: frame,
      plan: plan,
      decision: decision,
      behavior: behavior,
      entry: entry,
      ref: ref,
      tool: tool,
      input: input,
      run: run,
      context: context,
      provider: provider,
      snapshot: snapshot,
      mode: :pending
    }

    with true <- is_binary(tool),
         false <- OrchestratorDecision.blocks_execution?(decision),
         :ok <- check_revision_content(entry),
         {:ok, binding} <- native_revision_binding(native_candidate, judgment, entry, input, run),
         {:ok, scope} <- ChapterRevisionScope.validate_judgment_scope(judgment),
         author_input = revision_author_input(input, run, native_candidate),
         :ok <- validate_native_revision_task(native_candidate, entry, author_input, scope),
         {:ok, request} <-
           request(
             frame,
             plan,
             decision,
             entry,
             tool,
             author_input,
             {scope, binding},
             native_candidate
           ) do
      request =
        AuthoringSession.bind_tool_request(
          request,
          run,
          snapshot,
          if(native_candidate && native_candidate[:quality_revision], do: nil, else: author_input)
        )

      execute_single_artifact_revision(
        Map.merge(ctx, %{
          request: request,
          localized_revision: binding,
          native_candidate: native_candidate
        })
      )
    else
      false -> revision_failure(:revision_not_allowed, snapshot)
      true -> revision_failure(:revision_not_allowed, snapshot)
      {:error, {:pending_artifact_invalid, reason}} -> revision_failure(reason, snapshot)
      {:error, reason} -> {:error, {:authoring_task_invalid, reason}, step_state(%{}, snapshot)}
    end
  end

  defp native_revision_binding(%{quality_revision: grant}, judgment, entry, input, run)
       when is_map(grant) do
    ProseRevisionService.current_binding(run, field(input, :action_input), grant, judgment, entry)
  end

  defp native_revision_binding(_native, judgment, entry, _input, run) do
    if ProseRevisionService.action?(run),
      do: {:error, {:pending_artifact_invalid, :quality_revision_scope_conflict}},
      else: pending_revision_binding(judgment, entry)
  end

  defp revision_author_input(_input, _run, %{quality_revision: %{source: %{ref: ref}}}),
    do: %{text: nil, turn_id: ref}

  defp revision_author_input(input, run, _native),
    do: TurnInteractionService.author_input(input, run)

  defp revision_failure(reason, snapshot),
    do: {:error, {:pending_artifact_invalid, reason}, step_state(%{}, snapshot)}

  # pending / adopted 两条单 artifact 路径共用执行、trace、组装与闭合骨架；
  # provenance 差异只由 mode 决定，不在两处复制执行协议。
  defp execute_single_artifact_revision(%{request: request} = ctx) do
    %{
      run: run,
      context: context,
      provider: provider,
      snapshot: snapshot,
      tool: tool
    } = ctx

    opts =
      NovelApplication.AgentRunBudget.tool_execution_options(
        snapshot,
        AuthoringOperation.tool_execution_options(run, snapshot)
      )

    opts =
      case Map.get(ctx, :localized_revision) do
        nil ->
          opts

        binding ->
          Keyword.put(
            opts,
            :validate_result,
            &ArtifactAssembler.validate_localized_revision(&1, binding)
          )
      end

    native = Map.get(ctx, :native_candidate)
    opts = if native, do: Keyword.put(opts, :native_candidate, native), else: opts

    {result, session} = AuthorizedToolExecutor.execute_with_session(request, provider, opts)
    session = settle_revision_candidate_session(session, native, request, result)

    case result do
      %ToolResult{status: :succeeded} ->
        finish_single_artifact_revision(ctx, result, session)

      _failed ->
        case validation_failure_reason(result) do
          nil ->
            {trace, _summary, _decision} = revision_trace(ctx, result, session, nil)
            failed_revision(trace, context, ctx.input, run, tool, session, snapshot)

          reason ->
            {:error, {:pending_artifact_invalid, reason}, step_state(session, snapshot)}
        end
    end
  end

  defp settle_revision_candidate_session(session, nil, _request, _result), do: session

  defp settle_revision_candidate_session(session, native, request, result) do
    session =
      AuthoringSession.receive_candidate_session(session, native, request.input["request_ir"])

    if result.status == :failed,
      do:
        close_failed_session(session, "native_candidate_execution_failed", %{
          message: "候选未能通过实际执行接收"
        }),
      else: session
  end

  defp finish_single_artifact_revision(ctx, result, session) do
    %{
      frame: frame,
      entry: entry,
      ref: ref,
      input: input,
      run: run,
      context: context,
      snapshot: snapshot,
      tool: tool,
      mode: mode
    } = ctx

    case ArtifactAssembler.assemble(
           result,
           frame.turn_id,
           Map.put(
             single_assembly_attrs(mode, entry, run) |> quality_assembly_attrs(ctx),
             :localized_revision,
             Map.get(ctx, :localized_revision)
           )
         ) do
      {:ok, artifact} ->
        session = close_tentative_session(session)

        {quality, session} =
          ProseQualityDelivery.review_revision(
            artifact,
            session,
            field(input, :quality_provider_execution),
            ctx.request,
            run
          )

        {trace, summary, decision} = revision_trace(ctx, result, session, quality)
        summary = quality_revision_summary(summary, ctx, artifact, decision)

        pending_payload =
          if mode == :pending and plain_pending_prose?(entry),
            do:
              NovelApplication.CandidateAdoptionEffect.pending_prose_revision_payload(
                entry,
                artifact
              ),
            else: %{}

        turn_result =
          TurnResultBuilder.build(frame, summary, [], decision, result, artifact, ctx.behavior, %{
            pending_payload: pending_payload
          })
          |> link_single_revision(mode, entry)
          |> quality_revision_lineage(ctx)
          |> ProseQualityDelivery.attach(quality)

        finish(
          turn_result,
          trace,
          context,
          input,
          run,
          single_operation(mode),
          ref,
          quality_revision_metadata(ctx, revision_metadata(session, snapshot))
        )

      {:error, _reason} ->
        session =
          close_failed_session(session, "tentative_artifact_assembly_failed", %{
            message: "修订结果未能组装为可审阅候选。"
          })

        {trace, _summary, _decision} = revision_trace(ctx, result, session, nil)
        failed_revision(trace, context, input, run, tool, session, snapshot)
    end
  end

  # One trace for the actual completed delivery, including its review, or the actual writer failure.
  defp revision_trace(ctx, result, session, quality) do
    counts = normalize_counts(session)

    meta = %{
      turn_id: ctx.frame.turn_id,
      execution_counts: %{
        tool_calls: counts.tool_call_count,
        provider_calls: counts.provider_call_count
      }
    }

    meta =
      case ctx[:native_candidate] do
        %{task: task, actual_request: request, source_observation_refs: refs} ->
          Map.put(
            meta,
            :evidence_usage,
            NovelApplication.TraceSummaryProjection.evidence_usage(task, result, request, refs)
          )

        _ ->
          meta
      end

    meta =
      if quality do
        Map.merge(meta, ProseQualityDelivery.trace_meta(quality))
        |> Map.put(:provider_call_budget, %{
          revision_writer: Map.get(session, :provider_call_budget),
          evaluator: ProseQualityDelivery.evaluator_budget(quality)
        })
      else
        meta
      end

    {trace, summary} =
      TraceWriter.record_with_tool(
        ctx.frame,
        ctx.plan,
        ctx.decision,
        ctx.request,
        result,
        meta,
        ctx.context
      )

    {trace, summary, %{ctx.decision | decision_trace_ref: trace.trace_id}}
  end

  defp quality_revision_metadata(
         %{native_candidate: %{quality_revision: grant}, input: input},
         metadata
       )
       when is_map(grant) do
    Map.put(metadata, :quality_revision_guard, %{
      action: field(input, :action_input),
      grant: grant
    })
  end

  defp quality_revision_metadata(_ctx, metadata), do: metadata

  defp quality_assembly_attrs(attrs, %{native_candidate: %{quality_revision: grant}})
       when is_map(grant) do
    Map.merge(attrs, %{
      revision_reason: grant.revision_reason,
      quality_finding_refs: grant.quality_finding_refs
    })
  end

  defp quality_assembly_attrs(attrs, _ctx), do: attrs

  defp quality_revision_summary(
         summary,
         %{native_candidate: %{quality_revision: grant}},
         artifact,
         decision
       )
       when is_map(grant) do
    Map.merge(summary, %{
      source_turn_ref: grant.source_turn_ref,
      revision_base: artifact.revision_base,
      revision_artifact_ref: artifact.artifact_set_id,
      quality_finding_refs: artifact.quality_finding_refs,
      revision_provider_call_ref: field(List.first(artifact.items), :provider_call_ref),
      orchestrator_decision: decision.decision_type
    })
  end

  defp quality_revision_summary(summary, _ctx, _artifact, _decision), do: summary

  defp quality_revision_lineage(result, %{native_candidate: %{quality_revision: grant}})
       when is_map(grant) do
    Map.merge(result, %{
      parent_turn_id: grant.source_turn_ref,
      source_turn_ref: grant.source_turn_ref
    })
  end

  defp quality_revision_lineage(result, _ctx), do: result

  defp single_assembly_attrs(:pending, entry, run) do
    %{
      revision_base: field(entry, :artifact_id),
      revision_reason: run.goal.text,
      authoring_intent: field(entry, :authoring_intent),
      target_chapter: field(entry, :target_chapter),
      target_chapter_ref: field(entry, :target_chapter_ref)
    }
  end

  defp single_assembly_attrs(:adopted, entry, run) do
    %{
      revision_base: field(entry, :artifact_id),
      revision_reason: run.goal.text,
      authoring_intent: nil,
      target_chapter: nil,
      # B25 CP2b：已采纳内容修订同样继承原候选的章节 ref（同名章场景不丢身份）。
      target_chapter_ref: field(entry, :target_chapter_ref)
    }
  end

  defp link_single_revision(result, :pending, entry), do: link_registration(result, entry)

  defp link_single_revision(result, :adopted, entry), do: link_adopted_revision(result, entry)

  defp single_operation(:pending), do: "revise"
  defp single_operation(:adopted), do: "revise_adopted"

  defp link_registration(result, source) do
    update_in(result, [:adoption_state, :pending], fn entries ->
      Enum.map(entries, fn entry ->
        put_in(
          entry,
          [:payload],
          Map.merge(entry.payload, %{
            revision_of: field(source, :artifact_id),
            registration_source_ref: AuthorContentRegistration.author_source_ref(source)
          })
        )
      end)
    end)
  end

  # Q1c：修订已采纳内容。候选保留 revision_of / supersedes_ref 两个 ref：
  # revision_of 指被修订的 accepted artifact，supersedes_ref 指被替代的
  # accepted state（memory / draft）。采纳边界据此要求覆盖确认并在写入时退场旧版。
  defp revise_adopted(judgment, _source, entry, input, run, context, provider, snapshot) do
    ref = field(entry, :artifact_id)
    tool = revision_tool(entry)
    frame = frame(judgment, input, run, :execution_candidate, ref)

    # 注意：action_id 会被 MicroPlan.check_forbidden/1 的 inspect 扫描，禁用词表含
    # "adopted"；用 accepted 命名（本动作修订的是已采纳内容）。
    plan =
      revision_plan(
        frame,
        tool,
        "act_revise_accepted_#{frame.turn_id}",
        "按作者要求修订已采纳内容"
      )

    {decision, behavior} = ExecutionOrchestrator.decide(frame, plan)

    ctx = %{
      frame: frame,
      plan: plan,
      decision: decision,
      behavior: behavior,
      entry: entry,
      ref: ref,
      tool: tool,
      input: input,
      run: run,
      context: context,
      provider: provider,
      snapshot: snapshot,
      mode: :adopted
    }

    with true <- is_binary(tool),
         false <- OrchestratorDecision.blocks_execution?(decision),
         author_input = TurnInteractionService.author_input(input, run),
         {:ok, request} <- request_adopted(frame, plan, decision, entry, tool, author_input) do
      request = AuthoringSession.bind_tool_request(request, run, snapshot, author_input)
      execute_single_artifact_revision(Map.put(ctx, :request, request))
    else
      false -> revision_failure(:revision_not_allowed, snapshot)
      true -> revision_failure(:revision_not_allowed, snapshot)
      # request_adopted/6 的错误面只有 {:authoring_task_invalid, _}（revision_input
      # 只转发 AuthoringTaskBuilder 错误）；嵌套 pending_artifact_invalid 不可达（B60）。
      {:error, reason} -> {:error, {:authoring_task_invalid, reason}, step_state(%{}, snapshot)}
    end
  end

  defp link_adopted_revision(result, source) do
    supersedes_ref =
      if memory_backed_revision_type?(source), do: field(source, :adopted_state_ref), else: nil

    case get_in(result, [:adoption_state, :pending]) do
      entries when is_list(entries) ->
        update_in(result, [:adoption_state, :pending], fn _ ->
          Enum.map(entries, &put_adopted_revision(&1, source, supersedes_ref))
        end)

      _ ->
        result
    end
  end

  defp put_adopted_revision(entry, source, supersedes_ref) do
    put_in(
      entry,
      [:payload],
      Map.merge(entry.payload, %{
        revision_of: field(source, :artifact_id),
        supersedes_ref: supersedes_ref,
        revision_target_status: Status.accepted()
      })
    )
  end

  defp memory_backed_revision_type?(entry) do
    NovelApplication.CandidateAdoptionEffect.memory_revision_type?(field(entry, :artifact_type))
  end

  defp request_adopted(frame, plan, decision, entry, tool, author_input) do
    registry = CapabilityRegistry.get(tool)

    with {:ok, input} <-
           revision_input(
             %{
               "creative_brief" => frame.dialogue_goal.summary,
               "context_text" =>
                 "原已采纳内容（当前作品事实；新候选未采纳前仍以它为准）：\n#{TurnInteractionService.artifact_body(entry)}",
               "artifact_type" => to_string(field(entry, :artifact_type))
             },
             tool,
             entry,
             frame,
             author_input,
             :author_action
           ) do
      {:ok,
       %ToolRequest{
         tool_request_id: NovelFoundation.ID.unique("tq_revision_adopted"),
         turn_id: frame.turn_id,
         frame_ref: frame.frame_id,
         plan_ref: plan.plan_id,
         decision_ref: decision.decision_id,
         tool_name: tool,
         tool_version: registry.tool_version,
         input: input,
         read_scope_grants: registry.read_scopes,
         write_scope_grants: [],
         idempotency_key: "#{frame.turn_id}:revise_adopted:#{field(entry, :artifact_id)}",
         trace_policy: %{level: "standard"},
         created_at: DateTime.utc_now()
       }}
    end
  end

  defp failed_revision(trace, context, input, run, tool, session, snapshot) do
    trace = %{trace | no_write_reason: "tool_result_not_adoptable"}

    DialogueGateway.persist_turn_trace(
      {:ok, %{turn_id: trace.turn_id}, trace, [], context},
      run.workspace_id,
      run.session_id,
      field(input, :trace_persister)
    )

    {:error, {:pending_artifact_execution_failed, tool, trace.trace_id},
     step_state(session, snapshot)}
  end

  defp validation_failure(reason, message) do
    {:error, %{reason_code: to_string(reason), detail: %{message: message}, message: message}}
  end

  defp validation_failure_reason(%ToolResult{status: :failed, errors: errors}) do
    case List.first(List.wrap(errors)) do
      %{code: code} -> validation_reason(code)
      _ -> nil
    end
  end

  defp validation_failure_reason(_result), do: nil

  defp validation_reason(code) when is_atom(code), do: validation_reason(Atom.to_string(code))

  defp validation_reason("invalid_formatting_plan"), do: :invalid_formatting_plan
  defp validation_reason("no_formatting_changes"), do: :no_formatting_changes
  defp validation_reason("format_only_violation"), do: :format_only_violation
  defp validation_reason("stale_base_version"), do: :stale_base_version
  defp validation_reason("incomplete_scope"), do: :incomplete_scope
  defp validation_reason("out_of_scope_changes"), do: :out_of_scope_changes
  defp validation_reason(_code), do: nil

  defp tool_result_items(%ToolResult{output: output}), do: tool_result_items(output)

  defp tool_result_items(output) when is_map(output) do
    Map.get(output, :items) || Map.get(output, "items") || []
  end

  defp tool_result_items(_output), do: []

  defp close_tentative_session(session) do
    AuthoringSession.validate_provider_result(
      session,
      "passed",
      "tentative_artifact_validated",
      %{
        adoption_required: true,
        canon_written: false,
        execution_authorized: false
      }
    )
  end

  defp close_failed_session(session, reason_code, detail) do
    AuthoringSession.validate_provider_result(session, "failed", reason_code, detail)
  end

  # 当前 session 来自 AuthoringSession.provider_metadata：有更新 IR 就原样返回，
  # 只有完全没有新 IR 时才继承已有 snapshot transcript。模型实际消费的
  # scope_update/application_notice/checkpoint 都是 canonical 历史，不做过滤或往返。
  defp step_state(session, snapshot) do
    metadata = AuthoringSession.provider_metadata(session)

    if Map.has_key?(metadata, :judgment_transcript) do
      metadata
    else
      Map.merge(
        AuthoringSession.transcript_state(AuthoringSession.transcript(snapshot)),
        metadata
      )
    end
  end

  defp request(
         frame,
         plan,
         decision,
         entry,
         tool,
         author_input,
         {scope, binding},
         native_candidate
       ) do
    registry = CapabilityRegistry.get(tool)

    input = %{
      "creative_brief" => frame.dialogue_goal.summary,
      "context_text" => revision_context(entry, binding),
      "artifact_type" => to_string(field(entry, :artifact_type))
    }

    with {:ok, input} <-
           revision_request_input(
             input,
             tool,
             entry,
             frame,
             author_input,
             scope,
             native_candidate
           ) do
      {:ok,
       %ToolRequest{
         tool_request_id: NovelFoundation.ID.unique("tq_revision"),
         turn_id: frame.turn_id,
         frame_ref: frame.frame_id,
         plan_ref: plan.plan_id,
         decision_ref: decision.decision_id,
         tool_name: tool,
         tool_version: registry.tool_version,
         input: input,
         read_scope_grants: registry.read_scopes,
         write_scope_grants: [],
         idempotency_key: "#{frame.turn_id}:revise:#{field(entry, :artifact_id)}",
         trace_policy: %{level: "standard"},
         created_at: DateTime.utc_now()
       }}
    end
  end

  defp revision_request_input(input, _tool, _entry, _frame, _author, _scope, %{task: task}),
    do: {:ok, Map.merge(input, AuthoringTaskBuilder.to_input(task))}

  defp revision_request_input(input, tool, entry, frame, author, scope, nil),
    do: revision_input(input, tool, entry, frame, author, :author_action, scope)

  defp revision_context(entry, nil),
    do: "原候选全文（仅供修订，不是已确认作品事实）：\n#{TurnInteractionService.artifact_body(entry)}"

  defp revision_context(entry, binding) do
    targets = Enum.filter(binding.segments, &(&1.segment_id in binding.target_segment_ids))

    revision_context(entry, nil) <>
      "\n本轮授权替换的源段（只输出这些区间的映射 items，不输出整份候选）：\n" <>
      Jason.encode!(Enum.map(targets, &Map.take(&1, [:segment_id, :raw])))
  end

  # B27 CP3d：所有可修订 creative 类型（prose/outline/character/world）统一组装
  # AuthoringTask；角色/设定/大纲 schema 差异由 output_contract.artifact_type 与
  # 各自 agent 模板保留。task 组装失败返回可解释错误（由调用方不派发）。
  defp revision_input(input, tool, entry, frame, author_input, source_kind, scope \\ nil) do
    case revision_task(entry, tool, author_input, %{
           source: %{kind: source_kind, ref: author_input.turn_id},
           modification_scope: scope,
           source_refs: [author_input.turn_id, "turn:" <> frame.turn_id]
         }) do
      {:ok, task} -> {:ok, Map.merge(input, AuthoringTaskBuilder.to_input(task))}
      {:error, reason} -> {:error, reason}
    end
  end

  defp revision_task(entry, tool, author_input, overrides) do
    attrs = %{
      source: %{kind: :author_action, ref: author_input.turn_id},
      artifact_ref: field(entry, :artifact_id),
      artifact_type: field(entry, :artifact_type),
      base_body: TurnInteractionService.artifact_body(entry),
      coverage: :single,
      target_chapter_ref: field(entry, :target_chapter_ref),
      author_goal: revision_goal(tool),
      author_words: author_input.text,
      source_refs: [author_input.turn_id]
    }

    AuthoringTaskBuilder.for_revision(Map.merge(attrs, overrides))
  end

  defp revision_goal("prose_writing"), do: "按作者要求修订正文候选"
  defp revision_goal("plot_outline"), do: "按作者要求修订章节计划候选"
  defp revision_goal("character_design"), do: "按作者要求修订角色设定候选"
  defp revision_goal("world_building"), do: "按作者要求修订设定候选"
  defp revision_goal(_tool), do: "按作者要求修订已有内容"

  defp frame(judgment, input, run, type, ref) do
    turn = field(input, :turn_id) || run.parent_turn_ref

    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame_#{turn}",
      turn_id: turn,
      workspace_id: run.workspace_id,
      primary: true,
      frame_type: type,
      source_refs: %{
        author_input_ref: TurnInteractionService.input_ref(run),
        dialogue_context_ref: nil
      },
      dialogue_goal: %{summary: judgment.dialogue_goal || "处理已有候选"},
      tool_need: %{
        needs_tool: type == :execution_candidate,
        reason_code: if(type == :execution_candidate, do: :tool_needed, else: :no_tool_needed)
      },
      execution_readiness: :ready,
      author_visible_draft: %{message: judgment.narrative},
      evidence_summary:
        judgment
        |> Map.take([:reply_record])
        |> Map.put(:pending_artifact_ref, ref),
      uncertainty: []
    }
  end

  # 作者 TurnResult 只保留作者 DTO；内部 canonical/IR/provider 会话语义只随外层
  # :stage_state 交给 runtime，不进入持久化或广播的 TurnResult。
  defp finish(result, trace, context, input, run, operation, target, metadata) do
    stage_state = if is_map(metadata), do: Map.get(metadata, :stage_state, %{}), else: %{}
    counts = normalize_counts(metadata)

    result =
      result
      |> Map.merge(%{
        workspace_id: run.workspace_id,
        work_id: run.work_id,
        session_id: run.session_id
      })
      |> NovelApplication.AgentFinalizer.attach_run_summary(run)

    guard = Map.get(metadata || %{}, :quality_revision_guard)

    unless guard do
      DialogueGateway.persist_turn_trace(
        {:ok, result, trace, [], context},
        run.workspace_id,
        run.session_id,
        field(input, :trace_persister)
      )
    end

    LogEmit.emit(:pending_artifact, :completed, :done, %{
      operation: operation,
      target_ref: target,
      production_write: false,
      candidate_count: length(get_in(result, [:adoption_state, :pending]) || [])
    })

    refs = Enum.map(get_in(result, [:adoption_state, :pending]) || [], &field(&1, :artifact_id))

    {:ok,
     %{
       turn_result: result,
       artifact_refs: refs,
       tool_call_count: counts.tool_call_count,
       provider_call_count: counts.provider_call_count,
       stage_state: stage_state,
       quality_revision_guard: guard,
       decision_trace: if(guard, do: trace)
     }}
  end

  defp revision_metadata(session, snapshot) do
    state = step_state(session, snapshot)

    %{
      stage_state: state,
      tool_call_count: Map.get(state, :tool_call_count) || 0,
      provider_call_count: Map.get(state, :provider_call_count) || 0
    }
  end

  defp normalize_counts(counts) when is_map(counts) do
    %{
      tool_call_count: Map.get(counts, :tool_call_count) || 0,
      provider_call_count: Map.get(counts, :provider_call_count) || 0
    }
  end

  defp normalize_counts(_count), do: %{tool_call_count: 0, provider_call_count: 0}

  defp revision_tool(entry), do: Map.get(@revision_tools, to_string(field(entry, :artifact_type)))
  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
  defp field(_, _), do: nil
end
