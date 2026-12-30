defmodule NovelDomain.AuthorActionInput do
  @moduledoc """
  确定性作者动作的实际资格与输入契约。
  不生成模型候选、伪造消息身份或独立写入。结构变化组合既有位置操作。
  """
  alias NovelDomain.{OutlineProposal, ProseCandidate, StructureProposal, WorldSetting}

  @decisions ~w(accept edit_then_accept discard)
  def decision_types, do: @decisions

  @doc "交付的实际处置语义；另有提交实现整份效果，不等于作者采用原稿。"
  def delivery_state(%{"outcome" => "accepted", "adopted_effect" => %{"fulfilled_by" => source}})
      when is_binary(source),
      do: "fulfilled_elsewhere"

  def delivery_state(%{"pending" => true}), do: "pending"

  def delivery_state(%{"outcome" => outcome})
      when outcome in ~w(accepted edited_accepted discarded),
      do: outcome

  def delivery_state(_), do: "unknown"

  @doc "只按真实交付内容核定可办效果；是否仍待决定由调用方的当前事实决定。"
  def content_actions(entry) do
    actions(entry, content_types(entry))
  end

  defp actions(entry, types) do
    turn = entry["source_turn_ref"]
    id = entry["artifact_id"]

    for type <- types do
      key = if type == "edit_then_accept", do: "edit_accept", else: type

      %{
        "action_id" => "#{type}:#{id}",
        "action_type" => type,
        "label_key" => "adoption.#{type}",
        "source_turn_ref" => turn,
        "target_ref" => id,
        "enabled" => true,
        "idempotency_key" => "#{key}:#{turn}:#{id}"
      }
    end
  end

  defp content_types(entry) do
    cond do
      not qualified?(entry["artifact_type"], entry["payload"]) ->
        ["discard"]

      is_nil(editable_field(entry)) and not profile_editable?(entry) and
          design_fields(entry) == [] ->
        ["accept", "discard"]

      true ->
        @decisions
    end
  end

  def design_fields(%{"artifact_type" => "outline", "payload" => payload} = entry) do
    if editable_field(entry) == "volume_plan",
      do: [],
      else: OutlineProposal.editable_fields(payload)
  end

  def design_fields(%{"artifact_type" => "structure", "payload" => payload}),
    do: StructureProposal.editable_fields(payload)

  def design_fields(_), do: []

  defp qualified?(type, %{"origin" => "author_verbatim"} = payload) do
    get_in(payload, ["author_source", "version"]) == 1 and qualified_payload?(type, payload)
  end

  defp qualified?(type, payload), do: qualified_payload?(type, payload)

  defp qualified_payload?("prose_fragment", payload), do: ProseCandidate.qualified?(payload)
  defp qualified_payload?("outline", payload), do: OutlineProposal.qualified_candidate?(payload)

  defp qualified_payload?("structure", payload),
    do: StructureProposal.qualified_candidate?(payload)

  defp qualified_payload?("work_profile", payload), do: is_map(payload)

  defp qualified_payload?("character_seed", %{"material_basis" => basis, "mode" => mode}),
    do: is_list(basis) and mode in ["create", "revise"]

  defp qualified_payload?("world_setting", %{"material_basis" => basis} = payload),
    do: is_list(basis) and not is_nil(WorldSetting.memory_type(payload))

  defp qualified_payload?(_, _), do: false

  @doc "将本次业务写入的状态转换为交付回执的 outcome。"
  def outcome_for("ACCEPTED"), do: "accepted"
  def outcome_for("EDITED_ACCEPTED"), do: "edited_accepted"
  def outcome_for("DISCARDED"), do: "discarded"
  def outcome_for("SUPERSEDED"), do: "superseded"
  def outcome_for("ARCHIVED"), do: "archived"
  def outcome_for(_), do: nil

  @doc "读取时派生：真实交付是否仍有可办效果。不是待答义务或写入授权。"
  def pending_delivery?(%{"eligible_effects" => effects}) when is_list(effects), do: effects != []
  def pending_delivery?(_), do: false

  @doc "结构化概况/人物资料可编辑实际交付字段，不把内部身份或作者原话当编辑目标。"
  def profile_editable?(%{"artifact_type" => "work_profile", "payload" => payload})
      when is_map(payload),
      do: is_nil(payload["origin"])

  def profile_editable?(%{
        "artifact_type" => "character_seed",
        "payload" => %{"mode" => mode} = payload
      }),
      do: mode in ["create", "revise"] and is_nil(payload["origin"])

  def profile_editable?(_), do: false

  @doc "作者修改后采纳时允许编辑的字段。"
  def editable_field(%{
        "artifact_type" => "prose_fragment",
        "payload" => %{"mode" => "format_only"}
      }),
      do: nil

  def editable_field(%{"artifact_type" => "prose_fragment"}), do: "body"
  def editable_field(%{"artifact_type" => "world_setting"}), do: "content"

  def editable_field(%{"artifact_type" => "outline", "payload" => payload}) do
    if OutlineProposal.volume_plan(payload), do: "volume_plan"
  end

  def editable_field(%{"artifact_type" => "character_seed", "payload" => %{"mode" => "create"}}),
    do: "summary"

  def editable_field(%{
        "artifact_type" => "character_seed",
        "payload" => %{"mode" => "revise", "summary" => _}
      }),
      do: "summary"

  def editable_field(_), do: nil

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
