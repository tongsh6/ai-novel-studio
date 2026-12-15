defmodule NovelPersistence.WorkDecisionRepo do
  @moduledoc "按作品保存作者决定。每次变更追加一条有前序的记录，撤销也参与当前版本选择。"
  import Ecto.Query
  alias NovelDomain.{WorkDecision, WorkDecisionAction}
  alias NovelPersistence.{Repo, WorkSessionRepo}
  alias NovelPersistence.Schemas.Interaction

  @kind WorkDecision.kind()
  @system "system"
  @audit "audit_event"
  @withdraw WorkDecision.withdraw_operation()
  @defer WorkDecision.defer_operation()

  defp records(work) do
    from(i in Interaction,
      where: i.workspace_id == ^work and i.role == @system and i.source_type == @audit,
      where: fragment("json_extract(?, '$.author_decision.material_kind')", i.content) == @kind
    )
  end

  defp heads(work) do
    successors =
      from(later in records(work),
        where: later.scope_ref == parent_as(:revision).scope_ref,
        where:
          fragment(
            "json_extract(?, '$.author_decision.previous_ref') = json_extract(?, '$.author_decision.revision_ref')",
            later.content,
            parent_as(:revision).content
          )
      )

    from(i in records(work),
      as: :revision,
      where: not exists(subquery(successors)),
      order_by: [asc: i.inserted_at, asc: i.id]
    )
  end

  defp active(work) do
    from(i in heads(work),
      where: fragment("json_extract(?, '$.author_decision.operation')", i.content) != @withdraw
    )
  end

  # 已定取舍和稍后决定共享版本链，按最新版本的用途分别查阅。
  defp current(work),
    do:
      from(i in active(work),
        where: fragment("json_extract(?, '$.author_decision.operation')", i.content) != @defer
      )

  defp later(work),
    do:
      from(i in heads(work),
        where: fragment("json_extract(?, '$.author_decision.operation')", i.content) == @defer
      )

  def later_count(work), do: Repo.aggregate(later(work), :count)
  def deferred(work), do: later(work) |> Repo.all() |> Enum.map(&restore/1)

  def deferred(work, ref),
    do: later(work) |> where([i], i.scope_ref == ^ref) |> Repo.one() |> restore()

  @doc "只推送当前会话尚未收到的调整和撤销。新会话仍按作品查阅。"
  def changes(work, session, delivered) do
    query =
      from(i in heads(work),
        where:
          i.session_id == ^session and
            not is_nil(fragment("json_extract(?, '$.author_decision.previous_ref')", i.content))
      )

    for row <- Repo.all(query),
        fact = WorkDecision.committed_change(restore(row)),
        fact["decision_ref"] not in delivered,
        do: Map.put(fact, "occurred_at", DateTime.to_iso8601(row.inserted_at))
  end

  defp restore(nil), do: nil
  defp restore(row), do: WorkDecision.restore(row.content["author_decision"], row.turn_id)

  def all(work), do: current(work) |> Repo.all() |> Enum.map(&restore/1)

  @doc "模型按已确认的档案引用读取。名称命中仅供作者查找，不转成对象关联。"
  def selected(work, target) do
    cond do
      WorkDecision.reference?(target) ->
        case find(work, target) do
          nil -> {:error, :decision_inactive}
          item -> {:ok, [item]}
        end

      String.starts_with?(target, ~w(character: memory: chapter:)) ->
        {:ok, query} = filter(current(work), %{"target" => target})
        {:ok, Enum.map(Repo.all(query), &restore/1)}

      true ->
        {:error, :invalid_archive_target}
    end
  end

  @doc "修订旧稿只解除本书明确撤销的取舍。查不到记录或仅有改口都不算撤销。"
  def withdrawn_dependencies(work, payload) do
    refs = Enum.map(WorkDecision.dependencies(payload), &elem(&1, 0))

    if refs == [] do
      MapSet.new()
    else
      from(i in heads(work),
        where: i.scope_ref in ^refs,
        where: fragment("json_extract(?, '$.author_decision.operation')", i.content) == @withdraw,
        select: i.scope_ref
      )
      |> Repo.all()
      |> MapSet.new()
    end
  end

  @doc "一次批量比较本页各稿依赖的取舍版本。撤销和调整都会使原依据失效。"
  def affected_proposals(work, entries) do
    dependencies =
      for entry <- entries,
          {ref, version} <- WorkDecision.dependencies(entry["payload"]),
          do: {entry["artifact_id"], ref, version}

    refs = Enum.uniq(for {_, ref, _} <- dependencies, do: ref)
    versions = current_versions(work, refs)
    for {id, ref, version} <- dependencies, versions[ref] != version, into: MapSet.new(), do: id
  end

  defp current_versions(_, []), do: %{}

  defp current_versions(work, refs) do
    current(work)
    |> where([i], i.scope_ref in ^refs)
    |> select([i], {i.scope_ref, i.id})
    |> Repo.all()
    |> Map.new()
  end

  @person_kind NovelDomain.WorkDecisionSubject.character_kind()

  # 先选择未被撤销或替代的最新版本，再按全书姓名线索归集。章节要求仍在原范围中查阅。
  defp named_people(work_query) do
    from(i in work_query,
      where:
        fragment("json_extract(?, '$.author_decision.subject.kind')", i.content) == @person_kind,
      where: fragment("json_extract(?, '$.author_decision.scope.kind')", i.content) == "work"
    )
  end

  @doc "只用于导航数量，不将设定正文加载到概况。"
  def person_ids(work) do
    from(i in named_people(current(work)),
      distinct: true,
      select: fragment("json_extract(?, '$.author_decision.subject.ref')", i.content)
    )
    |> Repo.all()
    |> Enum.map(&NovelDomain.WorkDecisionSubject.character_id/1)
  end

  @doc "按人物编号读取有效作者设定。姓名用来提示作者，不参与归属。"
  def person_settings(work) do
    sketches = NovelPersistence.ReviewFindings.sketches(work)

    rows =
      from(i in named_people(current(work)),
        select:
          {fragment("json_extract(?, '$.author_decision.subject.ref')", i.content),
           fragment("json_extract(?, '$.author_decision.subject.name')", i.content),
           fragment("substr(json_extract(?, '$.author_decision.statement'), 1, 96)", i.content)}
      )

    rows
    |> Repo.all()
    |> Enum.group_by(&elem(&1, 0))
    |> Enum.map(fn {ref, entries} ->
      {_, name, preview} = List.last(entries)

      %{
        id: NovelDomain.WorkDecisionSubject.character_id(ref),
        name: name,
        count: length(entries),
        preview: preview,
        sketch: sketches[ref]
      }
    end)
    |> Enum.sort_by(&{&1.name, &1.id})
  end

  @doc "从已核验的决定取首次小传的目标和出处，不能仅凭同名或模型填的编号指定写入。"
  def profile_sources(work, bases) do
    versions =
      for {_, version} <- WorkDecision.material_refs(bases), do: version

    profile_sources_for_versions(work, versions)
  end

  defp profile_sources_for_versions(_, []), do: %{}

  defp profile_sources_for_versions(work, versions) do
    from(i in named_people(current(work)), where: i.id in ^versions)
    |> Repo.all()
    |> Map.new(fn row ->
      item = restore(row)
      ref = item.subject["ref"]

      {ref,
       %{
         "ref" => ref,
         "name" => item.subject["name"],
         "preview" => String.slice(item.statement, 0, 96)
       }}
    end)
  end

  @page_size 10

  @doc "过程按可见回执核对，档案按对象或作者搜索分页查。两者都不读取整段来源。"
  def read(work, %{"refs" => refs}, writable) when is_list(refs) do
    if Enum.all?(refs, &is_binary/1) do
      rows = active(work) |> where([i], i.scope_ref in ^refs) |> Repo.all()
      present(rows, false, writable)
    else
      {:error, :invalid_decision_query}
    end
  end

  def read(work, %{"page" => page} = selection, writable)
      when is_integer(page) and page >= 0 do
    source = if selection["later"] == true, do: later(work), else: current(work)

    with {:ok, query} <- filter(source, selection) do
      {rows, more} =
        query
        |> offset(^(page * @page_size))
        |> limit(^(@page_size + 1))
        |> Repo.all()
        |> Enum.split(@page_size)

      present(rows, more != [], writable)
    end
  end

  def read(_, _, _), do: {:error, :invalid_decision_query}

  defp present(rows, more, writable) do
    decisions = Enum.map(rows, &WorkDecisionAction.view(restore(&1), writable))
    {:ok, %{decisions: decisions, more: more}}
  end

  defp filter(query, %{"later" => true}), do: {:ok, query}
  defp filter(query, %{"search" => ""}), do: {:ok, query}

  defp filter(query, %{"search" => text}) when is_binary(text) do
    {:ok,
     where(
       query,
       [i],
       fragment(
         "instr(lower(json_extract(?, '$.author_decision.statement')), lower(?)) > 0 OR instr(lower(json_extract(?, '$.author_decision.subject.name')), lower(?)) > 0",
         i.content,
         ^text,
         i.content,
         ^text
       )
     )}
  end

  defp filter(query, %{"target" => target} = selection) when is_binary(target) do
    linked =
      dynamic(
        [i],
        fragment(
          "json_extract(?, '$.author_decision.subject.ref') = ? OR json_extract(?, '$.author_decision.scope.ref') = ?",
          i.content,
          ^target,
          i.content,
          ^target
        )
      )

    match =
      case selection["mention"] do
        name when is_binary(name) and name != "" ->
          dynamic(
            [i],
            ^linked or
              fragment(
                "json_extract(?, '$.author_decision.subject.ref') IS NULL AND (json_extract(?, '$.author_decision.subject.name') = ? OR instr(json_extract(?, '$.author_decision.statement'), ?) > 0)",
                i.content,
                i.content,
                ^name,
                i.content,
                ^name
              )
          )

        _ ->
          linked
      end

    {:ok, where(query, ^match)}
  end

  defp filter(_, _), do: {:error, :invalid_decision_query}

  @doc "从该版本已绑定的输入回查作者原话，不能由客户端指定任意消息。"
  def source(work, revision) do
    with {:ok, id} <- Ecto.UUID.cast(revision),
         %Interaction{} = row <- records(work) |> where([i], i.id == ^id) |> Repo.one(),
         %{"input_id" => ref} <- restore(row).source,
         %{"text" => original} <-
           Repo.one(
             from(i in Interaction,
               where: i.workspace_id == ^work and i.role == "user" and i.id == ^ref,
               select: i.content
             )
           ) do
      {:ok, original}
    else
      _ -> {:error, :decision_not_found}
    end
  end

  def count(work), do: Repo.aggregate(current(work), :count)

  def find(work, ref),
    do: current(work) |> where([i], i.scope_ref == ^ref) |> Repo.one() |> restore()

  def latest(work, ref),
    do: active(work) |> where([i], i.scope_ref == ^ref) |> Repo.one() |> restore()

  defp previous(work, key),
    do: records(work) |> where([i], i.turn_id == ^key) |> Repo.one() |> restore()

  defp overlapping?(work, %{source: %{"input_id" => id}} = item) do
    records(work)
    |> where([i], i.source_ref == ^id)
    |> Repo.all()
    |> Enum.any?(&WorkDecision.overlaps?(item, restore(&1)))
  end

  defp overlapping?(_, _), do: false

  @doc "准备时只读。提交时在实际写事务内再次核定。"
  def prepare(work, %WorkDecision{} = item) do
    case previous(work, item.key) do
      nil ->
        cond do
          overlapping?(work, item) -> {:error, :overlapping_decision}
          WorkDecision.current?(item, latest(work, item.ref)) -> {:ok, item, :committed}
          true -> {:error, :work_decision_changed}
        end

      old ->
        if WorkDecision.same_change?(old, item),
          do: {:ok, old, :replayed},
          else: {:error, :submission_conflict}
    end
  end

  defp insert!(work, session, item) do
    %Interaction{id: item.version}
    |> Interaction.changeset(%{
      workspace_id: work,
      session_id: session,
      role: @system,
      source_type: @audit,
      turn_id: item.key,
      scope_ref: item.ref,
      source_ref: item.source["input_id"] || item.source["action_id"],
      content: %{"author_decision" => WorkDecision.fact(item)}
    })
    |> Repo.insert()
    |> NovelPersistence.WorkReviewQueue.record()
    |> case do
      {:ok, _} -> :ok
      {:error, reason} -> Repo.rollback(reason)
    end
  end

  def commit!(work, session, items) do
    case WorkSessionRepo.get_by_work(work, session) do
      %{status: "ACTIVE"} -> Enum.each(items, &commit_one!(work, session, &1))
      _ -> Repo.rollback(:session_read_only)
    end
  end

  defp commit_one!(work, session, item) do
    case prepare(work, item) do
      {:ok, ^item, :committed} -> insert!(work, session, item)
      {:ok, ^item, :replayed} -> :ok
      _ -> Repo.rollback(:work_decision_changed)
    end
  end

  @doc "恢复和提交都要核对原问题版本，以及题中仍能执行的真实动作。"
  def current_question?(work, %{"later_ref" => ref, "later_version" => version} = question, inbox) do
    match?(%WorkDecision{version: ^version}, deferred(work, ref)) and
      NovelPersistence.AdoptionRepository.question_effects_current?(work, question, inbox)
  end

  def current_question?(work, question, inbox),
    do: NovelPersistence.AdoptionRepository.question_effects_current?(work, question, inbox)

  # 明确的正式效果已解决所指的选稿问题。结束该问题，不把操作名当作创作事实。
  def settle_candidate!(work, session, action_id, receipt) do
    # 原样采用与手改定稿都产生正式正文。以实际提交的稿件和交付回合核对原题，不靠标题或稿号。
    kind = if receipt.action_status == "adopted", do: "accept", else: "discard"

    for item <- deferred(work),
        Enum.any?(item.source["candidate_effects"] || [], fn effect ->
          effect["target_ref"] == receipt.target_artifact_ref and
            effect["source_turn_ref"] == receipt.source_turn_ref and
            effect["action_type"] == kind
        end),
        kind == "accept" or length(item.source["material_refs"]) == 1 do
      source = %{
        "session_id" => session,
        "submission_id" => receipt.decision_ref <> ":" <> item.ref,
        "action_id" => action_id,
        "candidate_decision" => receipt.decision_ref
      }

      {:ok, closed} = WorkDecision.change(item, @withdraw, nil, source)
      commit!(work, session, [closed])
    end
  end

  @doc "提交时核对原题版本。只有已授权的显式点选直接更新取舍，自由答复保留给主模型按需提取。"
  def commit_reply!(
        work,
        session,
        %{"submission_id" => turn} = answer,
        %{"question_ref" => id} = question
      ) do
    case {answer["response_kind"], question["later_ref"]} do
      {@defer, nil} ->
        source = %{
          "session_id" => session,
          "submission_id" => turn,
          "action_id" => answer["action_id"],
          "question_ref" => id,
          "options" => Enum.map(question["options"], & &1["label"])
        }

        source =
          case question["material_refs"] do
            [_ | _] = refs ->
              effects = Enum.flat_map(question["options"], &List.wrap(&1["candidate_effect"]))
              Map.merge(source, %{"material_refs" => refs, "candidate_effects" => effects})

            _ ->
              source
          end

        item = WorkDecision.defer(question["question"], %{"kind" => "work"}, source)
        commit!(work, session, [item])

      {_, ref} when is_binary(ref) and is_map_key(question, "committed_candidate_effect") ->
        :ok

      {kind, ref}
      when is_binary(ref) and
             (kind != "choice" or is_map_key(question, "answer_scope") or
                is_map_key(answer, "answer_scope")) ->
        unless current_question?(work, question, nil), do: Repo.rollback(:question_changed)

      {_, ref} when is_binary(ref) ->
        with %WorkDecision{version: version} = item <- deferred(work, ref),
             true <- version == question["later_version"],
             %Interaction{content: %{"text" => text, "author_question_ref" => ^id}} = row <-
               NovelPersistence.InteractionRepo.author_submission({work, session}, turn) do
          source = %{
            "work_id" => work,
            "session_id" => session,
            "input_ref" => "author_input:" <> turn,
            "input_id" => row.id,
            "start_byte" => 0,
            "end_byte" => byte_size(text),
            "message_hash" => NovelDomain.AuthorLiteral.hash(text),
            "question_ref" => id,
            "question" => question["question"]
          }

          case WorkDecision.change(item, WorkDecision.adjust_operation(), text, source) do
            {:ok, settled} -> commit!(work, session, [settled])
            {:error, reason} -> Repo.rollback(reason)
          end
        else
          _ -> Repo.rollback(:question_changed)
        end

      _ ->
        :ok
    end
  end

  def commit_reply!(_, _, _, _), do: :ok

  @doc "调用者已持有作者动作写事务。按所见版本核对动作，旧操作重放只恢复回执。"
  def act(
        %{status: "ACTIVE", work_id: work, id: session},
        %{"revision_ref" => version, "target_ref" => ref} = action
      )
      when is_binary(ref) do
    with {:ok, uuid} <- Ecto.UUID.cast(version),
         %Interaction{scope_ref: ^ref} = row <-
           records(work) |> where([i], i.id == ^uuid) |> Repo.one(),
         {:ok, item} <- WorkDecisionAction.action(restore(row), action, session),
         {:ok, saved, status} <- prepare(work, item) do
      if status == :committed, do: insert!(work, session, saved)

      {:ok,
       %{
         action_status: "work_decision",
         duplicate: status == :replayed,
         receipt_id: saved.version,
         decision_ref: saved.ref,
         current: current_view(work, saved.ref)
       }}
    else
      {:error, _} = error -> error
      _ -> {:error, :work_decision_changed}
    end
  end

  def act(%{status: "ACTIVE"}, _), do: {:error, :invalid_work_decision_action}
  def act(_, _), do: {:error, :session_read_only}

  defp current_view(work, ref) do
    if item = find(work, ref), do: WorkDecisionAction.view(item)
  end
end
