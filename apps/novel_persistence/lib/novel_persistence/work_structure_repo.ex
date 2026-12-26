defmodule NovelPersistence.WorkStructureRepo do
  @moduledoc """
  作品结构变更的唯一写入组件。消费已由 WorkStructure 计算的真实前后目录，
  不理解模型工具、候选或规划字段；由现 AdoptionRepository 决议事务组合调用。
  不另开事务、不独立提交。
  """

  alias NovelDomain.{StructureProposal, WorkStructure}
  alias NovelPersistence.Repo
  alias NovelPersistence.WorkStructureRepo.SlotStore

  @doc "读取实际槽位及独立内容对象，未切换的旧 schema 不会被解释为新槽位。"
  def slot_snapshot(work_id) do
    if Repo.in_transaction?() do
      SlotStore.load(work_id)
    else
      Repo.transaction(fn ->
        case SlotStore.load(work_id) do
          {:ok, snapshot} -> snapshot
          {:error, reason} -> Repo.rollback(reason)
        end
      end)
    end
  end

  @doc """
  同一作者裁决事务内，基于实际当前槽位重新计算、应用并核实最终效果。
  不独立提交，不接受调用者直接提供的伪造差异或旧章号。
  """
  def apply_slots(work_id, operations, expected_bindings) do
    if Repo.in_transaction?() do
      with {:ok, before} <- SlotStore.load(work_id),
           {:ok, plan} <- WorkStructure.apply_slots(before, operations, expected_bindings) do
        persist_slot_plan(before, plan)
      end
    else
      {:error, :structure_transaction_required}
    end
  end

  @doc "Replay a real persisted structure proposal and return its verified effect in the same author decision transaction."
  def adopt_structure(work_id, payload, use_case \\ :archive) do
    if Repo.in_transaction?() do
      with true <-
             StructureProposal.qualified_candidate?(payload, use_case) ||
               {:error, :invalid_structure_candidate},
           {:ok, before} <- SlotStore.load(work_id),
           {:ok, plan} <- StructureProposal.replay(before, payload) do
        persist_slot_plan(before, plan)
      end
    else
      {:error, :structure_transaction_required}
    end
  end

  @doc "A composition may have no structural change; a supplied proposal uses the strict write path."
  def adopt_optional_structure(work_id, payload, use_case \\ :archive)
  def adopt_optional_structure(_work_id, nil, _use_case), do: {:ok, nil}

  def adopt_optional_structure(work_id, payload, use_case),
    do: adopt_structure(work_id, payload, use_case)

  defp persist_slot_plan(before, plan) do
    with {:ok, steps} <- SlotStore.write_plan(before, plan) do
      case commit_slots(before, plan, steps) do
        {:ok, result} -> {:ok, result}
        {:error, reason} -> Repo.rollback(reason)
      end
    end
  end

  defp commit_slots(before, plan, steps) do
    with :ok <- SlotStore.persist(before.work_id, steps),
         {:ok, committed} <- SlotStore.load(before.work_id),
         true <-
           committed == SlotStore.canonical_snapshot(plan.next) ||
             {:error, :structure_commit_mismatch} do
      {:ok,
       StructureProposal.effect(before, %{
         next: committed,
         slot_changes: plan.slot_changes,
         created_objects: plan.created_objects,
         updated_objects: plan.updated_objects
       })}
    end
  end
end
