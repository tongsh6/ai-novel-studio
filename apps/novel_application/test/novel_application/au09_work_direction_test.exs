defmodule NovelApplication.AU09WorkDirectionTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{AuthorActionCommit, DialogueGateway, WorkService}
  alias NovelDomain.AuthorActionInput
  alias NovelFoundation.Enums.MemoryType
  alias NovelPersistence.{MemoryLog, MemoryRecallRepo, Repo, WorkSessionRepo}
  alias NovelPersistence.Schemas.MemoryItem

  import Ecto.Query

  setup do
    :ok = Sandbox.checkout(Repo)
    {:ok, work} = WorkService.create(%{title: "方向召回作品"})
    previous = Application.fetch_env(:novel_web, :persistence)

    Application.put_env(
      :novel_web,
      :persistence,
      Keyword.put(
        Application.get_env(:novel_web, :persistence, []),
        :inject_real_persistence,
        true
      )
    )

    on_exit(fn ->
      case previous do
        {:ok, value} -> Application.put_env(:novel_web, :persistence, value)
        :error -> Application.delete_env(:novel_web, :persistence)
      end
    end)

    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "方向"})
    source = direction_source(work.id)

    {:ok, _} =
      MemoryLog.record(%{
        workspace_id: work.id,
        session_id: session.id,
        turn_id: source.turn_id,
        role: "assistant",
        content: %{text: "候选方向", turn_result: source},
        source_ref: source.turn_id,
        scope_ref: work.id
      })

    %{work: work, scope: %{work_id: work.id, session_id: session.id}}
  end

  test "choose_candidate adopt_tentative writes exactly one WORK_DIRECTION memory and recalls it",
       %{
         work: work,
         scope: scope
       } do
    input = direction_input()

    assert {:ok, action_result, turn_result} = AuthorActionCommit.execute(input, scope)

    assert action_result.status == "accepted"
    assert turn_result.adoption_decision.decision_type == :adopt_tentative

    [memory] = direction_memories(work.id)
    assert memory.type == MemoryType.work_direction()
    assert memory.status == "CONFIRMED"
    assert memory.scope == "WORK"
    assert memory.summary == "让主角主动追查旧账"
    assert memory.content =~ "从被动卷入转向主动查账"
    assert "candidate:dir-au09" in memory.tags
    assert "candidate_set:candidate_set:turn-au09" in memory.tags
    assert Enum.any?(memory.tags, &String.starts_with?(&1, "decision:"))
    assert "risk:low" in memory.tags
    assert memory.source_id != nil

    recalled = MemoryRecallRepo.recall(work.id, "追查旧账", limit: 10)
    assert Enum.any?(recalled, &(&1.id == memory.id and &1.type == MemoryType.work_direction()))

    # 重复采纳（幂等）：不重复写 mutation/memory。
    assert {:duplicate, entry} = AuthorActionCommit.execute(%{input | input_id: "retry"}, scope)
    assert entry.result.receipt_id == action_result.receipt_id
    assert entry.result.turn_id == turn_result.turn_id
    assert [replayed] = entry.turn_results

    assert replayed["adoption_decision"]["adoption_decision_id"] ==
             turn_result.adoption_decision.adoption_decision_id

    assert length(direction_memories(work.id)) == 1
  end

  test "non-adopted or non-direction actions do not write", %{work: work, scope: scope} do
    rejected_input = %{direction_input() | candidate_ref: "dir-other"}
    assert {:error, _reason} = AuthorActionCommit.execute(rejected_input, scope)
    assert direction_memories(work.id) == []
  end

  test "direction memory is work-scoped and not recalled by another work", %{
    work: work,
    scope: scope
  } do
    assert {:ok, _action, _turn} = AuthorActionCommit.execute(direction_input(), scope)
    assert [_] = direction_memories(work.id)

    {:ok, other_work} = WorkService.create(%{title: "另一部作品"})
    other_recalled = MemoryRecallRepo.recall(other_work.id, "追查旧账", limit: 10)
    refute Enum.any?(other_recalled, &(&1.type == MemoryType.work_direction()))
    assert direction_memories(other_work.id) == []
  end

  test "a direct production gateway invocation cannot bypass formal action commit", %{work: work} do
    assert {:error, :direction_requires_author_action_commit} =
             DialogueGateway.handle_action(direction_input(), direction_source(work.id))

    assert direction_memories(work.id) == []
  end

  defp direction_input do
    %AuthorActionInput{
      input_id: "input-au09",
      source_turn_ref: "turn-au09",
      action_id: "choose_candidate:dir-au09",
      action_type: "choose_candidate",
      target_ref: "dir-au09",
      candidate_set_ref: "candidate_set:turn-au09",
      idempotency_key: "idem-au09-direction",
      candidate_ref: "dir-au09"
    }
  end

  defp direction_source(work_id) do
    %{
      turn_id: "turn-au09",
      work_id: work_id,
      frame_ref: "frame-au09",
      frame_summary: %{frame_type: "creative_exploration"},
      candidate_directions: [
        %{
          direction_id: "dir-au09",
          kind: "creative_direction",
          title: "让主角主动追查旧账",
          pitch: "从被动卷入转向主动查账。",
          work_id: work_id,
          risk_hint: "low"
        }
      ],
      available_actions: [
        %{
          action_id: "choose_candidate:dir-au09",
          action_type: "choose_candidate",
          target_ref: "dir-au09",
          candidate_set_ref: "candidate_set:turn-au09",
          candidate_ref: "dir-au09",
          idempotency_key: "idem-au09-direction",
          enabled: true
        }
      ]
    }
  end

  defp direction_memories(work_id) do
    MemoryItem
    |> where([m], m.work_id == ^work_id and m.type == ^MemoryType.work_direction())
    |> Repo.all()
  end
end
