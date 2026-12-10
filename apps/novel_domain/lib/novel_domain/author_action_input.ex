defmodule NovelDomain.AuthorActionInput do
  @moduledoc """
  确定性作者动作的实际资格与输入契约。
  不生成模型候选、伪造消息身份或独立写入。结构变化组合既有位置操作。
  """
  alias NovelDomain.StructureProposal

  @remove_empty_chapter "remove_empty_chapter"

  def remove_empty_chapter_type, do: @remove_empty_chapter

  @doc "Only a real reachable chapter with no current accepted prose can offer correction."
  def empty_chapter_action(%{
        work_id: work_id,
        id: id,
        reachable: true,
        has_prose: false,
        slot_ref: slot,
        volume_ref: owner,
        binding_revision: revision
      })
      when is_binary(id) and is_binary(slot) and is_binary(owner) and is_integer(revision) do
    %{
      "action_type" => @remove_empty_chapter,
      "action_id" => "#{@remove_empty_chapter}:#{slot}:#{revision}",
      "work_id" => work_id,
      "target_ref" => "chapter:#{id}",
      "payload" => %{
        "slot_ref" => slot,
        "owner_ref" => owner,
        "binding_revision" => revision
      }
    }
  end

  def empty_chapter_action(_), do: nil

  @doc "Compare the actual current action and return its normal structural operations."
  def empty_chapter_plan(chapter, action) do
    with %{} = current <-
           empty_chapter_action(chapter) || {:error, :chapter_correction_unavailable},
         true <- current == action || {:error, :slot_binding_stale},
         {:ok, {:slot, :chapter, _} = slot} <- StructureProposal.parse_ref(chapter.slot_ref),
         {:ok, {:volume, _} = owner} <- StructureProposal.parse_ref(chapter.volume_ref) do
      {:ok,
       %{
         operations: [{:detach, slot}, {:remove_slot, slot}],
         expected_bindings: [
           %{
             slot_ref: slot,
             work_id: chapter.work_id,
             owner_ref: owner,
             object_ref: {:chapter, chapter.id},
             binding_revision: chapter.binding_revision
           }
         ]
       }}
    end
  end
end
