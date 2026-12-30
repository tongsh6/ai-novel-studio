defmodule NovelApplication.AuthoringHooks do
  @moduledoc "实际创作取舍的静态执行器挂接：提交后即时重读与可恢复的独立整理。"
  @work %{
    person: %{kind: :decision, executor: :person, resource: :model},
    profile: %{kind: :profile, executor: :fulfilled, resource: :direct},
    character: %{kind: :character, executor: :fulfilled, resource: :direct},
    chapter: %{kind: :chapter, waiting: :unread_chapter, executor: :chapter, resource: :model}
  }

  @doc "原事务只接收静态声明的工作种类；不从持久层调用执行器。"
  def registration do
    Map.new(@work, fn {fact, entry} -> {fact, entry.kind} end)
    |> Map.put(:chapter_wait, @work.chapter.waiting)
  end

  def kinds(resource) do
    for {_, entry} <- @work, entry.resource == resource, do: entry.kind
  end

  def review_scope(%{kind: kind, target: ref}) do
    case Enum.find_value(@work, fn {_, entry} -> if entry.kind == kind, do: entry.executor end) do
      :fulfilled -> :direct
      nil -> nil
      executor -> {executor, ref}
    end
  end

  @doc "提交后通知即时重读，并返回是否有新登记的后台工作。"
  def publish_committed(_, []), do: false

  def publish_committed(work, changes) do
    publish(work, :work_decisions_changed)
    Enum.any?(changes, &(&1.job_kind == @work.person.kind))
  end

  # Each completed transaction owns its result. Skipped/stale work publishes no update.
  def publish_result(work, outcome)
      when outcome in [:updated, :continue] or (is_list(outcome) and outcome != []),
      do: publish(work, :work_reviewed)

  def publish_result(_, _), do: :ok

  defp publish(work, event) do
    Registry.dispatch(NovelApplication.AgentEventRegistry, {:workspace, work}, fn entries ->
      for {pid, _} <- entries, do: send(pid, {event, work})
    end)
  end
end
