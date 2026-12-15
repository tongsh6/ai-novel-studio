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

  def propose_fixture(work_id, artifact, action_type \\ "accept") do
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

    # Transaction-only fixtures model a proposal with the current formal
    # context; explicit earlier or missing evidence is never filled in.
    entry =
      if entry["artifact_type"] in ["character_seed", "world_setting", "work_profile"] and
           not Map.has_key?(entry, "formal_context_basis") do
        {:ok, basis} = NovelPersistence.CreativeMaterialRepo.formal_context_basis(work_id)
        Map.put(entry, "formal_context_basis", basis)
      else
        entry
      end

    action = %{
      "action_id" => "#{action_type}:#{artifact_id}",
      "action_type" => action_type,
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

  # Persistence tests exercise the real domain plan and decision transaction.
  # These source references are synthetic upstream qualifications, not a
  # claim that the test invoked a provider or performed actual tool reads.
  def qualify_structure_fixture(payload) do
    Map.update!(payload, "basis", fn basis ->
      Enum.map(basis, &Map.put(&1, "observation_refs", ["observation:fixture-structure"]))
    end)
  end

  # A model fixture still has to read the real empty structure before using
  # this wire input. No synthetic observations or writes are generated here.
  def initial_prose_args(work_id, title, body) do
    operations =
      [
        {"work:" <> work_id, "volume", "卷"},
        {"local:volume", "chapter", title},
        {"local:chapter", "scene", "开场"}
      ]
      |> Enum.flat_map(fn {owner, key, name} ->
        [
          %{
            "op" => "reserve",
            "kind" => key,
            "owner_ref" => owner,
            "position" => %{"kind" => "last"},
            "as" => key <> "-slot"
          },
          %{
            "op" => "create_attach",
            "kind" => key,
            "slot_ref" => "local:" <> key <> "-slot",
            "object" => %{"title" => name},
            "as" => key
          }
        ]
      end)

    %{
      "mode" => "create",
      "chapter_ref" => "local:chapter",
      "scene_ref" => "local:scene",
      "structure" => %{"operations" => operations},
      "body" => body,
      "used_materials" => []
    }
  end

  def initial_prose_fixture(work_id, title, body) do
    alias NovelDomain.{ProseCandidate, ProseCreation, StructureProposal}
    alias NovelPersistence.WorkStructureRepo

    {:ok, state} = WorkStructureRepo.slot_snapshot(work_id)
    args = initial_prose_args(work_id, title, body)
    {:ok, structure} = StructureProposal.prepare(state, args["structure"])
    structure = %{structure | payload: qualify_structure_fixture(structure.payload)}

    {:ok, plan} = ProseCreation.prepare(state, Map.delete(args, "used_materials"), structure, nil)
    {:ok, candidate} = ProseCandidate.build(Map.put(plan, "observation_refs", []), [])
    %{artifact_type: "prose_fragment", payload: candidate}
  end

  # 仅用于需要零个活跃作品的场景，在调用者已 checkout 的 Sandbox 事务中隔离。
  def hide_active_works! do
    Ecto.Adapters.SQL.Sandbox = NovelPersistence.Repo.config()[:pool]

    for work <- NovelPersistence.WorkRepo.list() do
      {:ok, _} = NovelPersistence.WorkRepo.discard(work)
    end

    :ok
  end

  def setup_sandbox(tags) do
    pid = Sandbox.start_owner!(NovelPersistence.Repo, shared: not tags[:async])
    on_exit(fn -> Sandbox.stop_owner(pid) end)
  end
end
