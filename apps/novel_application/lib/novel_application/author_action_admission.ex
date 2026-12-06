defmodule NovelApplication.AuthorActionAdmission do
  @moduledoc """
  作者动作的原子受理边界（VS-00L §16.10）。

  调用顺序固定为两步：

  1. `prepare/2` 在拥有运行的进程内生成不可变 receipt 身份、完整动作语义摘要，
     并把 receipt 身份写回 run trigger；此时不写库、不发布。
  2. `admit/2` 在 `AgentRunServer.init/1` 内、同一数据库事务中核验当前持久
     source Interaction、执行 `ActionValidator`、插入 receipt、提交初始 run 与
     `run_started` 事件。只有事务成功返回后，调用方才发布启动事件并继续执行。

  重复/冲突只回滚候选事务，不留下新 run 或事件；旧 payload-only receipt 保留
  历史边界，不补造完整摘要。
  """

  alias NovelApplication.ActionIdempotencyLedger
  alias NovelApplication.ActionValidator
  alias NovelApplication.AgentRunPersistence
  alias NovelDomain.AgentRun
  alias NovelDomain.AuthorActionInput
  alias NovelPersistence.{AgentRunLog, AuthorActionReceiptRepo, WorkSessionRepo}

  @type context :: %{
          required(:action_input) => AuthorActionInput.t(),
          required(:source_turn_ref) => String.t(),
          optional(:source_turn_result) => map() | nil,
          optional(:work_id) => String.t() | nil,
          optional(:session_id) => String.t() | nil
        }

  @type plan :: %{
          run: AgentRun.t(),
          action_input: AuthorActionInput.t(),
          key_attrs: map(),
          receipt_id: String.t(),
          semantic_digest: String.t(),
          result: map(),
          expected_source: map() | nil
        }

  @doc """
  读取当前 work/session/source turn 的持久 assistant TurnResult。

  只使用精确 work+session+turn 作用域；不会回退到 work-only 查询或 socket 缓存。
  """
  @spec source_turn_result(String.t(), String.t(), String.t()) ::
          {:ok, map()} | {:error, atom()}
  def source_turn_result(work_id, session_id, source_turn_ref) do
    with {:ok, entry} <- source_interaction(work_id, session_id, source_turn_ref) do
      {:ok, NovelPersistence.InteractionLifecycle.project_result(entry)}
    end
  end

  @doc "Resolve exactly one persisted assistant source without collapsing equal payloads."
  def source_interaction(work_id, session_id, source_turn_ref)
      when is_binary(work_id) and is_binary(session_id) and is_binary(source_turn_ref) do
    entries =
      WorkSessionRepo.assistant_entries(work_id, session_id, [source_turn_ref])
      |> Enum.filter(&is_map(&1.content["turn_result"]))

    case entries do
      [entry] ->
        if entry.content["turn_result"]["turn_id"] == source_turn_ref,
          do: {:ok, entry},
          else: {:error, :source_turn_identity_mismatch}

      [] ->
        {:error, :source_turn_result_missing}

      _many ->
        {:error, :source_turn_result_ambiguous}
    end
  end

  def source_interaction(_work_id, _session_id, _source_turn_ref),
    do: {:error, :source_turn_scope_unavailable}

  @doc "生成候选受理计划（纯内存）；不验证 source、不写库、不发布。"
  @spec prepare(AgentRun.t(), context()) :: {:ok, plan()} | {:error, term()}
  def prepare(%AgentRun{} = run, %{action_input: %AuthorActionInput{} = input} = spec) do
    with :ok <- ensure_context(run, input, spec),
         {:ok, key_attrs} <- key_attrs(run, input) do
      receipt_id = Ecto.UUID.generate()
      digest = ActionIdempotencyLedger.action_semantic_digest(input)
      # The transaction below proves this exact source before the run is
      # persisted or published. Caller-supplied lineage is not a source.
      run = %{run | origin_turn_ref: input.source_turn_ref, origin_frame_ref: nil}
      run = put_receipt_identity(run, receipt_id)

      {:ok,
       %{
         run: run,
         action_input: input,
         key_attrs: Map.put(key_attrs, :id, receipt_id),
         receipt_id: receipt_id,
         semantic_digest: digest,
         result: admission_result(run, input, receipt_id, digest, spec),
         expected_source: Map.get(spec, :source_turn_result)
       }}
    end
  end

  @doc """
  同一事务内完成 source 核验、receipt 严格插入、run 与 run_started 提交。

  返回 `{:ok, receipt, run}` 表示已提交；`{:duplicate, receipt}` 表示同键同语义
  已有受理；`{:conflict, receipt}` 表示同键异语义；`{:error, reason}` 表示候选
  事务已回滚。
  """
  @spec admit(plan(), map()) ::
          {:ok, struct(), AgentRun.t()}
          | {:duplicate, struct()}
          | {:conflict, struct()}
          | {:error, term()}
  def admit(plan, state) when is_map(plan) and is_map(state) do
    transaction =
      AgentRunLog.transaction(fn ->
        with {:ok, source} <- load_source(plan.run, plan.action_input),
             :ok <- ensure_expected_source(plan.expected_source, source),
             :ok <- ActionValidator.validate(plan.action_input, source),
             {:ok, receipt} <-
               AuthorActionReceiptRepo.insert_strict(plan.key_attrs, plan.result),
             :ok <- ensure_current_quality_target(plan.run, plan.action_input, source),
             {:ok, snapshot} <- AgentRunPersistence.snapshot(plan.run, state, :delivery),
             {:ok, _run} <- AgentRunPersistence.commit(snapshot) do
          {:ok, receipt}
        end
      end)

    case transaction do
      {:ok, receipt} ->
        {:ok, receipt, plan.run}

      {:error, :duplicate} ->
        classify_existing(plan)

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp classify_existing(plan) do
    case AuthorActionReceiptRepo.get(plan.key_attrs) do
      nil ->
        {:error, :receipt_duplicate_not_found}

      receipt ->
        case same_semantics(receipt, plan) do
          {:ok, true} -> {:duplicate, receipt}
          {:ok, false} -> {:conflict, receipt}
          {:error, reason} -> {:error, reason}
        end
    end
  end

  defp same_semantics(receipt, plan) do
    result = receipt.result || %{}

    case ActionIdempotencyLedger.admission_version(result) do
      {:supported, _version} ->
        {:ok, result["semantic_digest"] == plan.semantic_digest}

      {:unsupported, version} ->
        {:error, {:unsupported_admission_version, version}}
    end
  end

  # First admission only: the original historical card cannot revive a resolved draft.
  # The strict insert above is rolled back on failure; duplicate receipts keep their replay semantics.
  defp ensure_current_quality_target(run, %{action_type: "revise_from_findings"} = input, source) do
    pending = WorkSessionRepo.adoption_inbox(run.work_id).pending_adoptions

    case ActionValidator.select_current_quality_findings(input, source, pending, run.session_id) do
      {:ok, _selection} -> :ok
      {:error, _reason} = error -> error
    end
  end

  defp ensure_current_quality_target(_run, _input, _source), do: :ok

  @doc "The original author action stays bound to its committed receipt and live candidate."
  def current_quality_selection(
        %{goal: %{version: 1}} = run,
        %AuthorActionInput{action_type: "revise_from_findings"} = input
      ) do
    with {:ok, receipt} <- quality_action_receipt(run, input),
         {:ok, source} <- load_source(run, input),
         {:ok, %{read_only: false, inbox_pending_adoptions: pending}} <-
           NovelApplication.WorkSessionService.show(run.work_id, run.session_id),
         {:ok, selection} <-
           ActionValidator.select_current_quality_findings(input, source, pending, run.session_id) do
      {:ok, Map.put(selection, :receipt, receipt)}
    else
      {:error, _} = error -> error
      _ -> {:error, :quality_revision_target_not_current}
    end
  end

  def current_quality_selection(_run, _input), do: {:error, :quality_revision_target_not_current}

  def quality_action_receipt(
        %{goal: %{version: 1}, trigger: trigger} = run,
        %AuthorActionInput{action_type: "revise_from_findings"} = input
      ) do
    with :ok <- ensure_context(run, input, %{}),
         {:ok, keys} <- key_attrs(run, input),
         %{id: id, status: "accepted", result: result} = receipt <-
           AuthorActionReceiptRepo.get(keys),
         true <- field(trigger, :kind) == "author_action" and field(trigger, :receipt_id) == id,
         true <-
           field(trigger, :action_id) == input.action_id and
             field(trigger, :action_type) == input.action_type,
         true <-
           field(trigger, :source_turn_ref) == input.source_turn_ref and
             field(trigger, :target_artifact_ref) == input.target_ref,
         true <- result["run_id"] == run.run_id and result["receipt_id"] == id,
         true <-
           result["semantic_digest"] == ActionIdempotencyLedger.action_semantic_digest(input),
         {:supported, _} <- ActionIdempotencyLedger.admission_version(result),
         true <- result["trigger"] == AgentRunPersistence.json_safe(trigger) do
      {:ok, receipt}
    else
      _ -> {:error, :quality_revision_receipt_mismatch}
    end
  end

  def quality_action_receipt(_run, _input), do: {:error, :quality_revision_receipt_mismatch}

  defp load_source(run, input) do
    case source_turn_result(run.work_id, run.session_id, input.source_turn_ref) do
      {:ok, source} -> {:ok, source}
      {:error, reason} -> {:error, reason}
    end
  end

  defp ensure_expected_source(nil, _source), do: :ok

  defp ensure_expected_source(expected, source) when is_map(expected) do
    if expected == source, do: :ok, else: {:error, :source_turn_changed}
  end

  defp ensure_expected_source(_expected, _source), do: {:error, :source_turn_changed}

  defp ensure_context(run, input, spec) do
    cond do
      input.source_turn_ref != Map.get(spec, :source_turn_ref, input.source_turn_ref) ->
        {:error, :author_action_source_mismatch}

      run.parent_turn_ref != input.source_turn_ref ->
        {:error, :author_action_source_mismatch}

      Map.get(spec, :work_id, run.work_id) != run.work_id ->
        {:error, :author_action_scope_mismatch}

      Map.get(spec, :session_id, run.session_id) != run.session_id ->
        {:error, :author_action_scope_mismatch}

      not is_binary(run.workspace_id) or String.trim(run.workspace_id) == "" ->
        {:error, :author_action_scope_mismatch}

      true ->
        :ok
    end
  end

  defp key_attrs(run, input) do
    case ActionIdempotencyLedger.key_attrs(input, %{
           work_id: run.work_id,
           session_id: run.session_id
         }) do
      {:ok, attrs} -> {:ok, attrs}
      :skip -> {:error, :author_action_idempotency_key_required}
    end
  end

  defp put_receipt_identity(run, receipt_id) do
    trigger =
      (run.trigger || %{})
      |> Map.delete("receipt_id")
      |> Map.delete(:receipt_id)
      |> Map.put(:receipt_id, receipt_id)

    %{run | trigger: trigger}
  end

  defp admission_result(run, input, receipt_id, digest, spec) do
    trigger = run.trigger || %{}

    %{
      "action_id" => input.action_id,
      "action_type" => input.action_type,
      "idempotency_key" => input.idempotency_key,
      "status" => "accepted",
      "receipt_id" => receipt_id,
      "run_id" => run.run_id,
      "run_mode" => AgentRunPersistence.atom_string(run.run_mode),
      "long_run_task_ref" => run.long_run_task_ref,
      "source_turn_ref" => input.source_turn_ref,
      "source_surface_ref" => trigger_value(trigger, :source_surface_ref),
      "target_artifact_ref" => trigger_value(trigger, :target_artifact_ref) || input.target_ref,
      "profile_ref" => run.profile_ref,
      "goal" => AgentRunPersistence.json_safe(run.goal),
      "trigger" => AgentRunPersistence.json_safe(trigger),
      "source_agent_run_id" => source_agent_run_id(Map.get(spec, :source_turn_result)),
      "admission_version" => ActionIdempotencyLedger.action_semantic_version(),
      "semantic_digest" => digest
    }
  end

  defp source_agent_run_id(source) when is_map(source) do
    source
    |> field(:agent_run)
    |> field(:run_id)
  end

  defp source_agent_run_id(_source), do: nil

  defp trigger_value(trigger, key), do: field(trigger, key)

  defp field(map, key) when is_map(map) do
    Map.get(map, key) || Map.get(map, Atom.to_string(key))
  end

  defp field(_map, _key), do: nil
end
