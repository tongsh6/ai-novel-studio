defmodule NovelPersistence.WorkReviewQueue do
  @moduledoc "作品变化随原事务入队。按作品、任务种类与目标领取，消费者只能在有效领取范围内提交和确认。"
  import Ecto.Query
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.WorkReviewJob, as: Job
  alias NovelFoundation.ID
  alias NovelDomain.{WorkProfile, WorkProfileEdit}
  @profile_edit WorkProfileEdit.type()
  @select_passage NovelDomain.CharacterPassage.tool()
  @batch_size 32
  @lease_ms :timer.minutes(10)
  @retry_delays [:timer.seconds(15), :timer.minutes(1), :timer.minutes(5)]
  @enforce_keys [:work_id, :token, :jobs, :expires_at]
  defstruct @enforce_keys

  def record({:ok, row} = result) do
    for {kind, target} <- changes(row.content) do
      if kind in [:unread_chapter, :character],
        do: NovelPersistence.ReviewFindings.clear(row.work_id, target)

      # 旧章已读、等重试或正在核对时，重写后都要等新章被读到。原提交出处继续保留。
      if kind == :unread_chapter do
        Repo.update_all(chapter_jobs(row.work_id, target),
          set: [kind: :unread_chapter, available_at: 0, attempts: 0, claim: nil]
        )
      end

      enqueue(row, kind, target)
    end

    result
  end

  def record({:error, _} = error), do: error

  @doc "登记应用已选定的工作，来源仍是本事务内实际保存的原件。"
  def enqueue(row, kind, target) do
    Repo.insert!(%Job{work_id: row.work_id, source_id: row.id, kind: kind, target: target},
      on_conflict: :nothing,
      conflict_target: [:source_id, :kind, :target]
    )
  end

  defp changes(%{"author_decision" => fact}), do: effect(fact)
  defp changes(_), do: []

  defp effect(%{"material_kind" => @profile_edit, "before" => before, "after" => after_edit}) do
    if Enum.any?(WorkProfile.keys(), &(before[&1] != after_edit[&1])),
      do: [{:profile, "profile"}],
      else: []
  end

  defp effect(%{"adopted_effect" => %{"kind" => "prose", "chapter_id" => chapter}}),
    do: [{:unread_chapter, "chapter:" <> chapter}]

  defp effect(%{"adopted_effect" => %{"kind" => "work_profile"}}), do: [{:profile, "profile"}]

  defp effect(%{"adopted_effect" => %{"kind" => "character", "character_id" => id}}),
    do: [{:character, "character:" <> id}]

  defp effect(_), do: []

  @doc "只在前台创作实际读到变动章节时补查。已经当场选过原文就沿用，不为同一需求再调用模型。"
  def observed(work, messages) do
    results =
      for %{role: "tool", message: %{"blocks" => blocks}} <- messages,
          %{"type" => "observation", "status" => status, "content" => content} <- blocks,
          status in ["ok", "partial", "truncated"] do
        observation(work, content)
      end

    Enum.any?(results, &(&1 == :ready))
  end

  defp chapter_jobs(work, target),
    do: from(j in Job, where: j.work_id == ^work and j.target == ^target and j.kind == :chapter)

  defp observation(work, %{"tool" => "read_chapter", "chapter_id" => id, "reachable" => true}) do
    target = "chapter:" <> id

    {count, _} =
      Repo.update_all(
        from(j in Job,
          where: j.work_id == ^work and j.target == ^target and j.kind == :unread_chapter
        ),
        set: [kind: :chapter, available_at: 0]
      )

    if count > 0, do: :ready, else: :unchanged
  end

  defp observation(work, %{"tool" => @select_passage, "chapter_id" => id} = note)
       when not is_map_key(note, "operation") do
    target = "chapter:" <> id

    Repo.delete_all(from(j in chapter_jobs(work, target), where: is_nil(j.claim)))
  end

  defp observation(_, _), do: :ok

  @ready_kinds [:profile, :character, :decision, :chapter]

  defp scheduled(kinds),
    do: from(j in Job, where: j.kind in ^kinds and not is_nil(j.available_at))

  def claim(now \\ System.system_time(:millisecond), kinds \\ @ready_kinds) do
    {:ok, batch} =
      Repo.transaction(
        fn ->
          busy =
            from(j in Job,
              where: not is_nil(j.claim) and j.available_at > ^now,
              where:
                j.work_id == parent_as(:ready).work_id and j.kind == parent_as(:ready).kind and
                  j.target == parent_as(:ready).target
            )

          ready =
            from(j in scheduled(kinds),
              as: :ready,
              where: j.available_at <= ^now and not exists(subquery(busy)),
              order_by: j.id
            )

          case Repo.one(from(j in ready, limit: 1)) do
            nil ->
              nil

            first ->
              jobs =
                Repo.all(
                  from(j in ready,
                    where:
                      j.work_id == ^first.work_id and j.kind == ^first.kind and
                        j.target == ^first.target,
                    limit: @batch_size
                  )
                )

              batch = %__MODULE__{
                work_id: first.work_id,
                token: ID.uuid(),
                jobs: jobs,
                expires_at: now + @lease_ms
              }

              ids = Enum.map(jobs, & &1.id)

              Repo.update_all(from(j in Job, where: j.id in ^ids),
                set: [claim: batch.token, available_at: batch.expires_at]
              )

              batch
          end
        end,
        mode: :immediate
      )

    batch
  end

  def sources(batch, kinds) do
    ids = for job <- batch.jobs, job.kind in kinds, do: job.source_id

    from(i in NovelPersistence.Schemas.Interaction,
      where: i.work_id == ^batch.work_id and i.id in ^ids,
      order_by: [desc: i.inserted_at]
    )
    |> Repo.all()
  end

  # A new source behind a live claim cannot become ready before that scope's lease.
  def next_time(now \\ System.system_time(:millisecond), kinds \\ @ready_kinds) do
    scopes =
      from(j in scheduled(kinds),
        group_by: [j.work_id, j.kind, j.target],
        select: %{
          at: min(j.available_at),
          busy_until:
            max(
              fragment(
                "CASE WHEN ? IS NOT NULL AND ? > ? THEN ? ELSE 0 END",
                j.claim,
                j.available_at,
                ^now,
                j.available_at
              )
            )
        }
      )

    Repo.one(from(s in subquery(scopes), select: min(fragment("max(?, ?)", s.at, s.busy_until))))
  end

  def owned?(batch) do
    System.system_time(:millisecond) < batch.expires_at and
      Repo.aggregate(owned_jobs(batch), :count) == length(batch.jobs)
  end

  defp owned_jobs(batch) do
    ids = Enum.map(batch.jobs, & &1.id)

    from(j in Job,
      where: j.claim == ^batch.token and j.work_id == ^batch.work_id and j.id in ^ids
    )
  end

  def finish(batch, commit) do
    Repo.transaction(
      fn ->
        owned = owned_jobs(batch)

        unless owned?(batch), do: Repo.rollback(:lease_lost)

        result = commit.()

        case result do
          :continue -> Repo.update_all(owned, set: [claim: nil, available_at: 0, attempts: 0])
          _ -> Repo.delete_all(owned)
        end

        result
      end,
      mode: :immediate
    )
  end

  def release(batch, reason) do
    now = System.system_time(:millisecond)

    Repo.transaction(
      fn ->
        for job <- batch.jobs do
          {attempts, at} =
            case reason do
              :yield ->
                {job.attempts, 0}

              :offline ->
                {job.attempts, nil}

              :retry ->
                delay = Enum.at(@retry_delays, job.attempts)
                {job.attempts + 1, if(delay, do: now + delay)}
            end

          Repo.update_all(from(j in Job, where: j.id == ^job.id and j.claim == ^batch.token),
            set: [claim: nil, available_at: at, attempts: attempts]
          )
        end
      end,
      mode: :immediate
    )
  end

  def resume do
    Repo.update_all(from(j in Job, where: is_nil(j.available_at)),
      set: [attempts: 0, available_at: 0]
    )
  end
end
