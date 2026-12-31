defmodule NovelPersistence.WorkDecisionRepo do
  @moduledoc "按作品保存作者决定。每次变更追加一条有前序的记录，撤销也参与当前版本选择。"
  import Ecto.Query
  alias NovelDomain.{WorkDecision, WorkDecisionAction}
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{Interaction, WorkSession}

  @kind WorkDecision.kind()
  @system "system"
  @audit "audit_event"
  @withdraw WorkDecision.withdraw_operation()
  @defer WorkDecision.defer_operation()

  defp records(work) do
    from(i in Interaction,
      where: i.work_id == ^work and i.role == @system and i.source_type == @audit,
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

  def all(work), do: current(work) |> Repo.all() |> for_reading(work)

  @doc "One consistent snapshot of the requested author-decision categories, with historical facts isolated from live material."
  def authoring_entries(work, selector) do
    read = fn ->
      views =
        case selector["view"] do
          nil -> ["decisions", "later"]
          view -> [view]
        end

      Enum.flat_map(views, fn view ->
        rows =
          case view do
            "decisions" -> current(work)
            "later" -> later(work)
            "history" -> records(work) |> order_by([i], asc: i.inserted_at, asc: i.id)
          end

        heads =
          if view == "history",
            do: heads(work) |> Repo.all() |> Map.new(&{&1.scope_ref, &1.id}),
            else: %{}

        items =
          rows
          |> Repo.all()
          |> for_reading(work)
          |> Enum.filter(&authoring_match?(&1, work, selector))

        origins = authoring_origins(work, items)
        Enum.map(items, &authoring_entry(&1, view, heads, origins))
      end)
    end

    if Repo.in_transaction?(), do: {:ok, read.()}, else: Repo.transaction(read)
  end

  defp authoring_match?(item, work, %{"target_ref" => target}) do
    cond do
      target == "work:" <> work -> item.scope["kind"] == "work"
      WorkDecision.reference?(target) -> item.ref == target
      true -> item.scope["ref"] == target or get_in(item.subject, ["ref"]) == target
    end
  end

  defp authoring_match?(item, _work, %{"query" => text}) do
    needle = String.downcase(text)

    Enum.any?([item.statement, get_in(item.subject, ["name"]), item.source["question"]], fn
      value when is_binary(value) -> String.contains?(String.downcase(value), needle)
      _ -> false
    end)
  end

  defp authoring_match?(_item, _work, _selector), do: true

  defp authoring_entry(item, "decisions", _, origins),
    do: item |> WorkDecision.material() |> authoring_source(item, "decisions", origins)

  defp authoring_entry(item, "later", _, origins),
    do: item |> WorkDecision.later_entry() |> authoring_source(item, "later", origins)

  defp authoring_entry(item, "history", heads, origins) do
    data =
      WorkDecision.fact(item)
      |> Map.take(~w(statement subject scope question options operation previous_ref))

    data =
      Map.put(
        data,
        "state",
        if(heads[item.ref] == item.version, do: "latest_revision", else: "historical_revision")
      )

    %{"ref" => item.ref, "revision_ref" => item.version, "data" => data}
    |> authoring_source(item, "history", origins)
  end

  # 来源方式取自真实提交。撤回时保留的是前版取舍，撤回操作另有自己的发言。
  defp authoring_origins(work, items) do
    ids =
      for item <- items,
          {:ok, id} <- [Ecto.UUID.cast(item.source["input_id"])],
          uniq: true,
          do: id

    if ids == [] do
      %{}
    else
      from(i in Interaction,
        where: i.work_id == ^work and i.role == "user" and i.id in ^ids,
        select: {{i.id, i.session_id, i.turn_id}, i.content}
      )
      |> Repo.all()
      |> Map.new()
    end
  end

  defp authoring_source(entry, item, view, origins) do
    source = item.source |> Map.take(~w(input_ref question_ref start_byte end_byte))

    response_method =
      case item.source do
        %{"input_id" => id, "session_id" => session, "input_ref" => "author_input:" <> turn} ->
          authoring_response(origins[{id, session, turn}])

        _ ->
          "unverified"
      end

    source = Map.put(source, "response_method", response_method)

    entry
    |> Map.put("view", view)
    |> put_in(["data", "source"], source)
    |> then(fn value ->
      if item.operation == @withdraw,
        do: put_in(value, ["data", "statement_meaning"], "withdrawn_previous_content"),
        else: value
    end)
  end

  defp authoring_response(%{"submission" => %{"kind" => kind}}) when kind in ["start", "steer"],
    do: "written"

  defp authoring_response(%{
         "submission" => %{"kind" => "answer"},
         "author_question_ref" => ref,
         "action_id" => action
       })
       when is_binary(ref) and is_binary(action) do
    cond do
      action == "reply:" <> ref -> "free_text"
      String.starts_with?(action, "choice:" <> ref <> ":") -> "choice"
      true -> "unverified"
    end
  end

  defp authoring_response(_), do: "unverified"

  @doc "Current unbound work-wide decisions and decisions linked to the exact qualified chapter."
  def direction_decisions(work, target_ref) do
    broad =
      dynamic(
        [i],
        fragment("json_extract(?, '$.author_decision.scope.kind')", i.content) == "work" and
          is_nil(fragment("json_extract(?, '$.author_decision.subject.ref')", i.content))
      )

    current(work)
    |> direction_scope(broad, target_ref)
    |> Repo.all()
    |> for_reading(work)
  end

  @doc "Current unresolved work-wide and directly linked chapter choices for discovery only."
  def direction_later(work, target_ref) do
    broad =
      dynamic(
        [i],
        fragment("json_extract(?, '$.author_decision.scope.kind')", i.content) == "work"
      )

    later(work)
    |> direction_scope(broad, target_ref)
    |> Repo.all()
    |> Enum.map(&restore/1)
  end

  defp direction_scope(query, broad, nil), do: where(query, ^broad)

  defp direction_scope(query, broad, "chapter:" <> _ = ref) do
    match =
      dynamic(
        [i],
        ^broad or
          (fragment("json_extract(?, '$.author_decision.scope.kind')", i.content) == "chapter" and
             fragment("json_extract(?, '$.author_decision.scope.ref')", i.content) == ^ref)
      )

    where(query, ^match)
  end

  # 题面仅解释原话所指。已绑定原题的稍后决定保留自己的题面，不取重提时的改写。
  defp for_reading(rows, work), do: rows |> Enum.map(&restore/1) |> with_topics(work)

  defp with_topics(items, work) do
    unbound =
      for %{operation: op, source: source} = item <- items,
          op != @defer and not is_map_key(source, "question"),
          do: item

    revised = for %{ref: ref, previous: prev} <- unbound, not is_nil(prev), do: ref
    sources = revision_inputs(work, revised)
    direct = for %{source: %{"input_id" => id}} <- unbound, do: id
    inputs = Enum.uniq(direct ++ List.flatten(Map.values(sources)))
    topics = NovelPersistence.InteractionRepo.answered_topics(work, inputs)

    Enum.map(items, fn
      %{operation: @defer} = item ->
        item

      item ->
        topic =
          Map.get_lazy(topics, item.source["input_id"], fn ->
            unique_topic(topics, Map.get(sources, item.ref, []))
          end)

        if topic, do: %{item | source: Map.put_new(item.source, "question", topic)}, else: item
    end)
  end

  # 本次是答复时只用本次题面。其他改口只能继承同一取舍唯一可核实的答题背景。
  defp unique_topic(topics, inputs) do
    case Map.values(Map.take(topics, inputs)) do
      [topic] -> topic
      _ -> nil
    end
  end

  # 只查来源编号，不载入旧决定正文或把旧答复当成本次来源。
  defp revision_inputs(_, []), do: %{}

  defp revision_inputs(work, refs) do
    from(i in records(work),
      where: i.scope_ref in ^refs,
      where:
        not is_nil(fragment("json_extract(?, '$.author_decision.source.input_id')", i.content)),
      select: {i.scope_ref, i.source_ref}
    )
    |> Repo.all()
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
  end

  @doc "模型按已确认的档案引用读取。名称命中仅供作者查找，不转成对象关联。"
  def selected(work, target) do
    cond do
      WorkDecision.reference?(target) ->
        case find(work, target) do
          nil -> {:error, :decision_inactive}
          item -> {:ok, with_topics([item], work)}
        end

      String.starts_with?(target, ~w(character: memory: chapter:)) ->
        {:ok, query} = filter(current(work), %{"target" => target})
        {:ok, for_reading(Repo.all(query), work)}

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
  def person_settings(work, id \\ nil, view \\ :profile) do
    ref = if is_binary(id), do: NovelDomain.WorkDecisionSubject.character_ref(id)

    sketches =
      cond do
        view == :directory ->
          %{}

        ref ->
          case NovelPersistence.ReviewFindings.for_target(work, ref) do
            %{result: %{"summary" => summary}} -> %{ref => summary}
            _ -> %{}
          end

        true ->
          NovelPersistence.ReviewFindings.sketches(work)
      end

    scope = named_people(current(work))

    scope =
      if ref,
        do:
          where(
            scope,
            [i],
            fragment("json_extract(?, '$.author_decision.subject.ref')", i.content) == ^ref
          ),
        else: scope

    rows =
      from(i in scope,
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
      present(work, rows, false, writable)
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

      present(work, rows, more != [], writable)
    end
  end

  def read(_, _, _), do: {:error, :invalid_decision_query}

  defp present(work, rows, more, writable) do
    decisions = rows |> for_reading(work) |> Enum.map(&WorkDecisionAction.view(&1, writable))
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
               where: i.work_id == ^work and i.role == "user" and i.id == ^ref,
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
    |> Enum.any?(fn row ->
      other = restore(row)

      not WorkDecision.independent_withdrawals?(item, other) and
        WorkDecision.overlaps?(item, other)
    end)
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

  defp insert!(work, session, item, person_job) do
    %Interaction{id: item.version}
    |> Interaction.changeset(%{
      work_id: work,
      session_id: session,
      role: @system,
      source_type: @audit,
      turn_id: item.key,
      scope_ref: item.ref,
      source_ref: item.source["input_id"] || item.source["action_id"],
      content: %{"author_decision" => WorkDecision.fact(item)}
    })
    |> Repo.insert()
    |> case do
      {:ok, row} ->
        target = get_in(item.subject, ["ref"])

        job =
          case target do
            "character:" <> _ ->
              # Invalidating stale author-derived material belongs to the write itself.
              NovelPersistence.ReviewFindings.clear(work, target)
              if person_job, do: NovelPersistence.WorkReviewQueue.enqueue(row, person_job, target)
              person_job

            _ ->
              nil
          end

        %{source_id: row.id, target: target, job_kind: job}

      {:error, reason} ->
        Repo.rollback(reason)
    end
  end

  def commit!(work, session, items, person_job \\ nil) do
    if WorkSession.scoped(work, session) |> where([s], s.status == "ACTIVE") |> Repo.exists?() do
      Enum.flat_map(items, &commit_one!(work, session, &1, person_job))
    else
      Repo.rollback(:session_read_only)
    end
  end

  @doc "保留项只从改口指向的同书同项前版取原文，不能以旧消息另行登记。"
  def retained(work, %WorkDecision{source: %{"kept_ranges" => _}} = item) do
    records(work)
    |> where([i], i.scope_ref == ^item.ref and i.id == ^item.previous)
    |> Repo.one!()
    |> restore()
    |> WorkDecision.retained(item)
  end

  def retained(_, _), do: []

  defp commit_one!(work, session, item, person_job) do
    case prepare(work, item) do
      {:ok, ^item, :committed} ->
        # 保留项是这次替换的一部分，原输入的区间与旧项重叠。只随首次提交一起写入。
        Enum.map([item | retained(work, item)], &insert!(work, session, &1, person_job))

      {:ok, ^item, :replayed} ->
        []

      _ ->
        Repo.rollback(:work_decision_changed)
    end
  end

  @doc "已暂缓的问题只核对原取舍版本。稿件资格由实际采纳入口复核。"
  def current_version?(work, %{"later_ref" => ref, "later_version" => version}),
    do: match?(%WorkDecision{version: ^version}, deferred(work, ref))

  def current_version?(_work, _question), do: true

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

  @doc "按原作用域和提交号查直接调整或撤销的真实结果，不恢复旧取舍。"
  def receipt(work, session, id) when is_binary(id) and byte_size(id) in 1..128 do
    case previous(work, WorkDecision.action_key(session, id)) do
      %WorkDecision{operation: operation} = saved when operation != @defer ->
        {:ok, action_receipt(work, saved, true)}

      _ ->
        {:error, :not_found}
    end
  end

  def receipt(_, _, _), do: {:error, :invalid_work_decision_action}

  @doc "只办理新提交，调用者已持有作者动作写事务。"
  def act(
        %{status: "ACTIVE", work_id: work, id: session},
        %{"revision_ref" => version, "target_ref" => ref} = action,
        person_job
      )
      when is_binary(ref) do
    with {:ok, uuid} <- Ecto.UUID.cast(version),
         %Interaction{scope_ref: ^ref} = row <-
           records(work) |> where([i], i.id == ^uuid) |> Repo.one(),
         {:ok, item} <- WorkDecisionAction.action(restore(row), action, session),
         true <- is_nil(previous(work, item.key)) || {:error, :submission_conflict},
         true <- WorkDecision.current?(item, latest(work, ref)) do
      change = insert!(work, session, item, person_job)
      {:ok, Map.put(action_receipt(work, item, false), :committed_decisions, [change])}
    else
      {:error, _} = error -> error
      _ -> {:error, :work_decision_changed}
    end
  end

  def act(%{status: "ACTIVE"}, _, _), do: {:error, :invalid_work_decision_action}
  def act(_, _, _), do: {:error, :session_read_only}

  defp action_receipt(work, saved, duplicate) do
    %{
      action_status: "work_decision",
      duplicate: duplicate,
      receipt_id: saved.version,
      decision_ref: saved.ref,
      current: current_view(work, saved.ref)
    }
  end

  defp current_view(work, ref) do
    case selected(work, ref) do
      {:ok, [item]} -> WorkDecisionAction.view(item)
      _ -> nil
    end
  end
end
