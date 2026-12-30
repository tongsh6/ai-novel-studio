defmodule NovelApplication.AuthoringHooks do
  @moduledoc "实际创作取舍的静态执行器挂接：提交后即时重读与可恢复的独立整理。"
  @person_decision %{kind: :decision, executor: :person, immediate: :work_decisions_changed}

  def person_job, do: @person_decision.kind

  def review_scope(%{kind: kind, target: ref}) when kind == @person_decision.kind,
    do: {@person_decision.executor, ref}

  def review_scope(_), do: nil

  @doc "提交后通知即时重读，并返回是否有新登记的后台工作。"
  def publish_committed(_, []), do: false

  def publish_committed(work, changes) do
    publish(work, @person_decision.immediate)
    Enum.any?(changes, &(&1.job_kind == @person_decision.kind))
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
