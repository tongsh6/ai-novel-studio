defmodule NovelPersistence.DataCase do
  @moduledoc """
  测试基类：约定每个测试用例从 SQL Sandbox 拿到独立连接，结束自动 rollback。
  """

  use ExUnit.CaseTemplate

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelFoundation.ID
  alias NovelPersistence.{AdoptionRepository, InteractionRepo, WorkSessionRepo}

  using do
    quote do
      alias NovelPersistence.Repo

      import Ecto
      import Ecto.Changeset
      import Ecto.Query
      import NovelPersistence.DataCase
    end
  end

  setup tags do
    NovelPersistence.DataCase.setup_sandbox(tags)
    :ok
  end

  # A fixture supplies an actual proposed candidate and uses the production
  # decision boundary; no test-only path writes canon in production code.
  def adopt_fixture(work_id, artifact) do
    {row, action} = propose_fixture(work_id, artifact)

    case AdoptionRepository.decide(work_id, row.session_id, action) do
      {:ok, %{action_status: "adopted", effect: effect}} -> {:ok, effect}
      error -> error
    end
  end

  def propose_fixture(work_id, artifact) do
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work_id)
    turn_id = ID.unique("turn")
    artifact_id = ID.unique("art")

    entry =
      artifact
      |> InteractionRepo.stringify_keys()
      |> Map.merge(%{
        "artifact_id" => artifact_id,
        "source_turn_ref" => turn_id,
        "adoption_status" => "TENTATIVE",
        "requires_adoption" => true
      })

    action = %{
      "action_id" => "accept:#{artifact_id}",
      "action_type" => "accept",
      "source_turn_ref" => turn_id,
      "target_ref" => artifact_id,
      "enabled" => true
    }

    {:ok, row} =
      InteractionRepo.record_turn_result(%{
        work_id: work_id,
        session_id: session.id,
        turn_id: turn_id,
        turn_result: %{
          "turn_id" => turn_id,
          "status" => "completed",
          "phase" => "completed",
          "assistant_message" => %{"text" => "候选已生成"},
          "adoption_state" => %{"pending" => [entry], "resolved" => []},
          "available_actions" => [action]
        }
      })

    {row, action}
  end

  def setup_sandbox(tags) do
    pid = Sandbox.start_owner!(NovelPersistence.Repo, shared: not tags[:async])
    on_exit(fn -> Sandbox.stop_owner(pid) end)
  end
end
