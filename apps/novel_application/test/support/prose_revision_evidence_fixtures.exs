defmodule NovelApplication.TestProseRevisionEvidenceFixtures do
  @moduledoc false
  import ExUnit.Assertions
  alias NovelAgent.Provider.Execution
  alias NovelAgent.Test.Provider.SliceVerify
  alias NovelApplication.AgentRunService
  alias NovelApplication.DialoguePlanningService
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelDomain.{AssemblyPolicy, AuthorActionInput, DialogueContext}
  alias NovelPersistence.{AgentRunLog, InteractionLifecycle, Repo, WorkRepo, WorkSessionRepo}
  alias NovelPersistence.Schemas.{Chapter, Volume}

  @quality_revision_retry_env "SLICE_VERIFY_QUALITY_REVISION_RETRY"

  def setup_revision_fixture do
    old_extra = Application.get_env(:novel_agent, :extra_providers)
    old_log_dir = Application.get_env(:novel_telemetry, :llm_log_dir)
    old_retry = System.get_env(@quality_revision_retry_env)
    dir = Path.join(System.tmp_dir!(), "slice-verify-quality-revision-#{unique_integer()}")

    Application.put_env(
      :novel_agent,
      :extra_providers,
      Map.put(old_extra || %{}, :slice_verify, SliceVerify)
    )

    Application.put_env(:novel_telemetry, :llm_log_dir, dir)
    System.delete_env(@quality_revision_retry_env)

    ExUnit.Callbacks.on_exit(fn ->
      restore_app_env(:novel_agent, :extra_providers, old_extra)
      restore_app_env(:novel_telemetry, :llm_log_dir, old_log_dir)
      restore_system_env(@quality_revision_retry_env, old_retry)
      File.rm_rf!(dir)
    end)

    {:ok, work} = WorkRepo.create(%{title: "B71 修订 trace 交付"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id, title: "修订 trace 会话"})

    %{dir: dir, work: work, session: session}
  end

  def run_persisted_slice_verify_source(work, session) do
    old_persistence = Application.get_env(:novel_web, :persistence)

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(old_persistence || [], :inject_real_persistence, true)
    )

    # 整个父→child 用例共享真实读端口；run 清理先完成，再恢复原配置。
    ExUnit.Callbacks.on_exit(fn -> restore_app_env(:novel_web, :persistence, old_persistence) end)

    parent = self()
    context = slice_verify_context(work.id)
    [chapter_data] = context.structured_chapters
    volume = Repo.insert!(%Volume{work_id: work.id, title: "第一卷", seq: 1})

    chapter =
      Repo.insert!(%Chapter{
        work_id: work.id,
        volume_id: volume.id,
        title: chapter_data.title,
        seq: chapter_data.seq,
        summary: chapter_data.summary
      })

    context = %{context | structured_chapters: [Map.put(chapter_data, :id, chapter.id)]}
    author_text = "　写第02章：矿区追击战正文草稿，短促动作追击。\n保持为待采纳草稿。  "

    input =
      TestAgenticLoopFixtures.prose_drafting_input(work.id, %{
        text: author_text,
        session_id: session.id,
        turn_id: "turn-persisted-source-#{unique_integer()}",
        interaction_store: &InteractionLifecycle.call/2,
        quality_provider_execution: slice_verify_execution(:evaluator),
        chapter_mission_writer: fn _work, _seq, _mission -> :ok end
      })

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :prose_drafting_with_quality,
        input,
        context,
        slice_verify_execution(:writer)
      )

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               NovelApplication.TestAgentEventRelay.observe(planned.run_attrs, fn event ->
                 send(parent, {:persisted_source_event, event.event_type, event})
               end),
               interaction_input: planned.interaction_input,
               interaction_store: planned.interaction_store,
               next_step_planner: planned.next_step_planner
             )

    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)

    assert_receive {:persisted_source_event, :artifact_created, %{run_ref: ^run_id} = artifact},
                   5_000

    assert_receive {:persisted_source_event, :run_completed, %{run_ref: ^run_id}}, 5_000
    assert AgentRunLog.get_run(run_id).status == "completed"
    {run_id, artifact.payload.turn_result, author_text}
  end

  # Use the same committed author-action admission and main-agent profile as the
  # desktop channel. The persisted source is deliberately reloaded by admission.
  def start_slice_verify_revision(source, opts) do
    parent = self()
    revise = revise_action(source)
    work_id = Keyword.fetch!(opts, :work_id)
    session_id = Keyword.fetch!(opts, :session_id)
    refs = revise.quality_finding_refs

    action_input = %AuthorActionInput{
      input_id: "in-slice-verify-revision-#{unique_integer()}",
      source_turn_ref: source.turn_id,
      action_id: revise.action_id,
      action_type: "revise_from_findings",
      target_ref: revise.target_ref,
      payload: %{"quality_finding_refs" => refs},
      idempotency_key: revise.idempotency_key
    }

    assert {:ok, persisted_source} =
             NovelApplication.AuthorActionAdmission.source_turn_result(
               work_id,
               session_id,
               source.turn_id
             )

    input = %{
      text: "按质量发现重写正文草稿",
      workspace_id: work_id,
      work_id: work_id,
      session_id: session_id,
      turn_id: source.turn_id,
      source_turn_result: persisted_source,
      quality_provider_execution: slice_verify_execution(:evaluator),
      action_input: action_input,
      interaction_store: &InteractionLifecycle.call/2,
      trigger: %{
        kind: "author_action",
        action_id: action_input.action_id,
        action_type: action_input.action_type,
        source_turn_ref: action_input.source_turn_ref,
        source_surface_ref: "quality_review:#{action_input.source_turn_ref}",
        target_artifact_ref: action_input.target_ref,
        quality_finding_refs: refs
      }
    }

    planned =
      DialoguePlanningService.run_spec_for_profile(
        :profile_routing,
        input,
        nil,
        slice_verify_execution(:conversation)
      )

    planner_hook = Keyword.get(opts, :planner_hook, fn _run, _sequence, _snapshot -> :ok end)

    planner = fn run, sequence, snapshot ->
      planner_hook.(run, sequence, snapshot)
      planned.next_step_planner.(run, sequence, snapshot)
    end

    forward =
      Keyword.get(opts, :forward, fn event ->
        send(parent, {:agent_event, event.event_type, event})
      end)

    attrs =
      case Keyword.fetch(opts, :provider_budget) do
        {:ok, limit} -> put_in(planned.run_attrs, [:budget, :max_provider_calls], limit)
        :error -> planned.run_attrs
      end

    admission = %{
      action_input: action_input,
      work_id: work_id,
      session_id: session_id,
      source_turn_ref: source.turn_id,
      source_turn_result: persisted_source
    }

    assert {:ok, %{run_id: run_id, receipt: receipt, duplicate?: false}} =
             AgentRunService.start_author_action(
               NovelApplication.TestAgentEventRelay.observe(attrs, forward),
               [
                 interaction_input: planned.interaction_input,
                 interaction_store: planned.interaction_store,
                 provider_execution: planned.provider_execution,
                 next_step_planner: planner
               ],
               admission
             )

    assert receipt.status == "accepted"
    assert receipt.result["run_id"] == run_id
    _run_pid = NovelApplication.TestAgentRunCleanup.register_run(run_id)
    run_id
  end

  def run_slice_verify_revision(source, opts) do
    run_id = start_slice_verify_revision(source, opts)

    assert_receive {:agent_event, :artifact_created,
                    %{run_ref: ^run_id, payload: %{turn_result: revision}}},
                   5_000

    assert_receive {:agent_event, :run_completed, %{run_ref: ^run_id}}, 5_000
    assert {:ok, state} = AgentRunService.state(run_id)
    {run_id, revision, state}
  end

  def revision_patch_records(dir, run_id) do
    Enum.filter(llm_records(dir), fn record ->
      get_in(record, ["request_body", "run", "run_id"]) == run_id and
        Enum.any?(
          get_in(record, ["response", "body", "tool_calls"]) || [],
          &(&1["name"] == "revise_pending_artifact")
        )
    end)
  end

  def quality_grant(record) do
    record["request_body"]["messages"]
    |> Enum.filter(&(&1["role"] == "scope_update"))
    |> List.last()
    |> then(fn message ->
      Enum.find(message["blocks"], &(&1["type"] == "scope"))["content"]["operation"][
        "quality_revision"
      ]
    end)
  end

  defp slice_verify_execution(purpose) do
    Execution.dependency(
      provider: :slice_verify,
      model: "fixture-model",
      purpose: purpose
    )
  end

  def revise_action(turn_result) do
    Enum.find(turn_result.available_actions, &(&1.action_type == "revise_from_findings"))
  end

  def tool_call_blocks(%{messages: messages}) do
    for message <- messages,
        block <- Map.get(message, :blocks, []),
        Map.get(block, :type) == "tool_call",
        do: block
  end

  def validation_blocks(%{messages: messages}) do
    for message <- messages,
        block <- Map.get(message, :blocks, []),
        Map.get(block, :type) == "validation_result",
        do: block
  end

  def prose_body(pending) do
    payload = Map.get(pending, :payload) || Map.fetch!(pending, "payload")
    item = (Map.get(payload, :items) || Map.fetch!(payload, "items")) |> hd()
    Map.get(item, :body) || Map.fetch!(item, "body")
  end

  def llm_records(dir) do
    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")

    path
    |> File.read!()
    |> String.split("\n", trim: true)
    |> Enum.map(fn
      "[" <> _ = line ->
        [_prefix, json] = String.split(line, "] ", parts: 2)
        Jason.decode!(json)

      line ->
        Jason.decode!(line)
    end)
  end

  def revision_evaluator_records(dir, run_id) do
    Enum.filter(llm_records(dir), fn record ->
      get_in(record, ["request_body", "run", "run_id"]) == run_id and
        Enum.any?(
          get_in(record, ["response", "body", "tool_calls"]) || [],
          &(&1["name"] == "report_quality_findings")
        )
    end)
  end

  def assert_real_revision_review(revision, run_id, assistant, dir) do
    assert revision.quality_review.review_status == "completed"
    [pending] = revision.adoption_state.pending
    records = revision_evaluator_records(dir, run_id)

    assert length(records) == 1,
           inspect(
             Enum.map(llm_records(dir), fn rec ->
               {get_in(rec, ["request_body", "run", "run_id"]), rec["provider_call_ref"],
                rec["provider_run_ref"], rec["tool_choice"],
                Enum.map(get_in(rec, ["response", "body", "tool_calls"]) || [], & &1["name"])}
             end),
             limit: :infinity
           )

    [record] = records
    assert real_execution_refs?(record)
    assert assistant.provider_call_ref == record["provider_call_ref"]
    assert assistant.provider_run_ref == record["provider_run_ref"]
    assert revision.trace_summary.evaluator_provider_call_ref == record["provider_call_ref"]
    refute revision.trace_summary.revision_provider_call_ref == record["provider_call_ref"]
    assert revision.trace_summary.quality_review_source.artifact_ref == pending.artifact_id

    assert revision.trace_summary.quality_review_source.prose_sha256 ==
             :crypto.hash(:sha256, prose_body(pending)) |> Base.encode16(case: :lower)
  end

  def real_execution_refs?(record) do
    is_binary(record["provider_call_ref"]) and record["provider_call_ref"] != "" and
      is_binary(record["provider_run_ref"]) and record["provider_run_ref"] != ""
  end

  defp slice_verify_context(work_id) do
    %DialogueContext{
      work_id: work_id,
      current_chapters: ["第02章：矿区追击战"],
      structured_chapters: [
        %{
          title: "第02章：矿区追击战",
          seq: 2,
          summary: "主角在废弃矿区遭遇巡检傀儡，短促的动作追击中且战且退。",
          has_prose: false
        }
      ],
      assembly_policy: AssemblyPolicy.for_tier(:floor)
    }
  end

  defp unique_integer, do: System.unique_integer([:positive, :monotonic])

  defp restore_app_env(app, key, nil), do: Application.delete_env(app, key)
  defp restore_app_env(app, key, value), do: Application.put_env(app, key, value)

  defp restore_system_env(key, nil), do: System.delete_env(key)
  defp restore_system_env(key, value), do: System.put_env(key, value)
end
