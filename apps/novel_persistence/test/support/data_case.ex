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

  # A fixture supplies an actual delivery and explicit author input.
  # Its decision uses the same source-bound transaction as the main conversation.
  def adopt_fixture(work_id, artifact, hooks \\ %{}) do
    {row, action} = propose_fixture(work_id, artifact)
    decide = delivery_decision_fixture(work_id, row.session_id, action, nil, hooks)

    with {:ok, %{"action_status" => "adopted", "effect" => effect}} <- decide.(),
         do: {:ok, effect}
  end

  # 重试复用同一条作者输入，和真实的决定事务一致。正文手改仍引用准确原件与版本。
  def delivery_decision_fixture(work, session, action, edit \\ nil, hooks \\ %{}) do
    id = action["target_ref"]
    turn = action["source_turn_ref"]
    input = ID.unique("turn")
    material = %{"candidate_ref" => "artifact:" <> id, "source_turn_ref" => turn}
    material = if edit, do: Map.put(material, "edited_content", edit), else: material
    type = if action["action_type"] == "discard", do: "discard", else: "accept"

    quote =
      cond do
        type == "discard" -> "舍弃这份稿件。"
        edit -> "采用我改过的这一稿。"
        true -> "原样采用这份稿件。"
      end

    {:ok, author} =
      InteractionRepo.record_user_message(%{
        work_id: work,
        session_id: session,
        turn_id: input,
        text: quote,
        metadata: %{"submission" => %{"kind" => "start", "material" => material}}
      })

    hash = if edit, do: NovelDomain.CandidateVersion.submitted_key(id, session, input)

    fn ->
      AdoptionRepository.apply_dialogue_decision(
        work,
        session,
        author,
        id,
        {turn, nil},
        type,
        hash,
        hooks
      )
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
        "source_turn_ref" => turn_id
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
          "deliveries" => [entry],
          "available_actions" => []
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
  def initial_prose_args(_work_id, title, body) do
    %{
      "mode" => "create",
      "purpose" => "deliver",
      "request_confirmation" => false,
      "target" => %{
        "kind" => "opening",
        "volume_title" => "卷",
        "chapter_title" => title,
        "scene_title" => "开场"
      },
      "body" => body,
      "used_materials" => []
    }
  end

  def initial_prose_fixture(work_id, title, body) when is_binary(title) do
    alias NovelDomain.StructureProposal
    alias NovelPersistence.WorkStructureRepo

    {:ok, state} = WorkStructureRepo.slot_snapshot(work_id)
    input = initial_prose_args(work_id, title, body) |> Map.drop(~w(purpose request_confirmation))
    {:ok, %{volumes: volumes}} = NovelDomain.WorkStructure.slot_directory(state)

    target =
      case List.last(volumes) do
        nil ->
          input["target"]

        last ->
          Map.merge(input["target"], %{
            "kind" => "after_volume",
            "after_volume_ref" => StructureProposal.wire(last.object_ref)
          })
      end

    prose_creation_fixture(state, Map.put(input, "target", target), nil)
  end

  def initial_prose_fixture(
        work_id,
        %{"kind" => "empty_chapter", "chapter_ref" => "chapter:" <> id} = target,
        body
      ) do
    alias NovelPersistence.{ReadingProjectionRepo, WorkStructureRepo}

    {:ok, state} = WorkStructureRepo.slot_snapshot(work_id)
    {:ok, prior} = ReadingProjectionRepo.chapter_content(id, work_id)
    target = Map.put(target, "base_hash", prior.base_hash)

    prose_creation_fixture(
      state,
      %{"mode" => "create", "target" => target, "body" => body},
      prior
    )
  end

  defp prose_creation_fixture(state, input, prior) do
    alias NovelDomain.{ProseCandidate, ProseCreation, StructureProposal}

    {:ok, args} = ProseCreation.creation_input(state, input)
    {:ok, structure} = StructureProposal.prepare(state, args["structure"])
    structure = %{structure | payload: qualify_structure_fixture(structure.payload)}

    {:ok, plan} =
      ProseCreation.prepare(state, Map.delete(args, "used_materials"), structure, prior)

    refs = if prior, do: ["observation:fixture-chapter"], else: []
    {:ok, candidate} = ProseCandidate.build(Map.put(plan, "observation_refs", refs), [])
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
