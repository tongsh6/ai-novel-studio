defmodule NovelDomain.CandidateAttention do
  @moduledoc """
  作者对一份交付的关注选择。比较、暂缓、收起互不代替，也不产生文学裁决。
  在解读已有回执时核对原件身份，按有效选择生成动作和下一条记录。
  """
  alias NovelDomain.CandidateVersion, as: Version

  @defer "defer_candidate"
  @resume "resume_candidate"
  @close "close_candidate"
  @join "join_revision"
  @separate "separate_revision"
  @closed_reason "author_resolved_by_successor"
  @deferred_reason "author_deferred"
  @occupied_reason "prose_creation_target_occupied"
  @initial "initial"
  @results %{
    @defer => "deferred",
    @resume => "resumed",
    @close => "closed",
    @join => "joined",
    @separate => "separated"
  }

  @enforce_keys [:source]
  defstruct [
    :source,
    :last,
    :action_id,
    :decision_ref,
    :solution,
    :review,
    :comparison,
    :session,
    revision: 0
  ]

  def focus_actions, do: [@defer, @resume]
  def actions, do: Map.keys(@results)
  def closing_action, do: @close
  def closed_reason, do: @closed_reason
  def deferred_reason, do: @deferred_reason
  def occupied_reason, do: @occupied_reason
  def closed?(%__MODULE__{last: @close, solution: solution}), do: is_map(solution)
  def closed?(%__MODULE__{}), do: false

  def load(source, record) do
    case record do
      %{
        "artifact_ref" => ref,
        "source_interaction_id" => id,
        "source_session_id" => session,
        "source_turn_ref" => turn
      }
      when ref == source.ref and id == source.interaction and
             session == source.session and turn == source.turn ->
        restore(source, record)

      _ ->
        %__MODULE__{source: source}
    end
  end

  defp restore(source, nil), do: %__MODULE__{source: source}

  defp restore(source, record) do
    %__MODULE__{
      source: source,
      last: record["action_type"],
      action_id: record["action_id"],
      decision_ref: record["decision_ref"],
      revision: record["revision"],
      session: record["session_id"],
      solution: record["solution"],
      review: record["review"],
      comparison: comparison(record)
    }
  end

  defp comparison(%{"comparison" => %{"parent" => ref, "together" => together}}),
    do: {ref, together}

  defp comparison(_), do: nil

  defp attrs(choice) do
    %{
      "action_type" => choice.last,
      "action_id" => choice.action_id,
      "revision" => choice.revision,
      "deferred" => choice.last == @defer,
      "decision_ref" => choice.decision_ref,
      "session_id" => choice.session,
      "solution" => choice.solution,
      "review" => choice.review,
      "comparison" => selection(choice.comparison)
    }
    |> Map.reject(fn {_, value} -> is_nil(value) end)
  end

  defp selection({ref, together}), do: %{"parent" => ref, "together" => together}
  defp selection(nil), do: nil

  def record(%__MODULE__{source: source} = choice) do
    Map.merge(attrs(choice), %{
      "material_kind" => "committed_candidate_attention",
      "artifact_ref" => source.ref,
      "source_interaction_id" => source.interaction,
      "source_session_id" => source.session,
      "source_turn_ref" => source.turn
    })
  end

  def present(%__MODULE__{} = choice, entry, solutions) do
    entry = if choice.last, do: Map.put(entry, "author_attention", attrs(choice)), else: entry

    cond do
      closed?(choice) ->
        entry

      entry["attention_reason"] == @occupied_reason ->
        add_closures(entry, choice, solutions)

      not actionable?(entry) ->
        entry

      true ->
        entry |> focus(choice) |> add_closures(choice, solutions)
    end
  end

  def actionable?(%{"requires_adoption" => true, "available_actions" => [_ | _]}), do: true
  def actionable?(_), do: false

  defp focus(entry, %__MODULE__{last: @defer} = choice) do
    entry |> Map.put("attention_reason", @deferred_reason) |> offer(choice, @resume)
  end

  defp focus(entry, choice), do: offer(entry, choice, @defer)

  def offer_comparison(entry, choice, %NovelDomain.CandidateLineage.Link{
        parent: ref,
        together: together
      }) do
    offer(entry, choice, if(together, do: @separate, else: @join), [ref])
  end

  defp add_closures(entry, choice, solutions) do
    Enum.reduce(solutions, entry, fn solution, current ->
      offer(
        current,
        choice,
        @close,
        [solution["artifact_ref"], solution["decision_ref"]],
        solution
      )
    end)
  end

  defp offer(entry, choice, kind, refs \\ [], solution \\ nil) do
    id = entry["artifact_id"]
    identity = [kind, id] ++ refs ++ [choice.decision_ref || @initial]

    action = %{
      "action_type" => kind,
      "action_id" => Enum.join(identity, ":"),
      "source_turn_ref" => choice.source.turn,
      "target_ref" => id,
      "enabled" => true
    }

    action = if solution, do: Map.put(action, "solution", solution), else: action
    Map.update!(entry, "available_actions", &(&1 ++ [action]))
  end

  def decide(entry, command) do
    current = restore(Version.source(entry), entry["author_attention"])
    identity = identity(command)
    offered = Enum.find(entry["available_actions"], &(identity(&1) == identity))

    cond do
      command["payload"] != nil or command["discussion_submission_id"] != nil ->
        {:error, :adoption_action_unavailable}

      {current.last, current.action_id, current.solution} == identity ->
        {:replayed, current}

      offered ->
        {:ok, next(current, entry, offered)}

      true ->
        {:error, :adoption_action_unavailable}
    end
  end

  defp identity(command), do: {command["action_type"], command["action_id"], command["solution"]}

  defp next(current, entry, action) do
    {kind, id, solution} = identity(action)

    comparison =
      case kind do
        type when type in [@join, @separate] ->
          source = entry["revision_source"] || entry["comparison_source"]
          {source["artifact_ref"], type == @join}

        _ ->
          current.comparison
      end

    %__MODULE__{
      source: current.source,
      revision: current.revision + 1,
      last: kind,
      action_id: id,
      solution: solution,
      comparison: comparison
    }
  end

  def receipt(%__MODULE__{} = choice, decision_ref, duplicate) do
    %{
      action_status: Map.fetch!(@results, choice.last),
      decision_ref: decision_ref,
      duplicate: duplicate
    }
  end
end
