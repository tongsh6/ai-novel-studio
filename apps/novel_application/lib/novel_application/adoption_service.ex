defmodule NovelApplication.AdoptionService do
  @moduledoc """
  作者采纳门禁（Tentative-First）的唯一应用边界。
  处理 `accept` / `edit_then_accept` / `discard`：
  - `accept` / `edit_then_accept` 经 `AdoptionRepository.adopt/3` 原子落入权威表；
  - 正文采纳成功后异步触发 `ChapterSummaryMaintenance.schedule/1`；
  - `discard` 仅更新候选状态为 `DISCARDED`，零权威表写入；
  - 重复点击同一已裁决候选保持幂等。
  """

  alias NovelApplication.ChapterSummaryMaintenance
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.ID
  alias NovelPersistence.{AdoptionRepository, InteractionRepo}

  @spec handle_action(String.t(), String.t() | nil, map()) :: {:ok, map()} | {:error, term()}
  def handle_action(work_id, _session_id, action) when is_binary(work_id) and is_map(action) do
    action_type = to_string(field(action, :action_type) || "")
    artifact_id = field(action, :target_ref) || field(action, :artifact_id)
    source_turn_ref = field(action, :source_turn_ref)

    with true <-
           action_type in ["accept", "edit_then_accept", "discard"] ||
             {:error, {:unsupported_action_type, action_type}},
         true <- (is_binary(artifact_id) and artifact_id != "") || {:error, :target_ref_required},
         %{} = interaction <-
           find_interaction(work_id, source_turn_ref, artifact_id) ||
             {:error, :artifact_not_found} do
      tr = get_in(interaction.content || %{}, ["turn_result"]) || %{}
      adoption = Map.get(tr, "adoption_state") || %{"pending" => [], "resolved" => []}

      case Enum.find(
             Map.get(adoption, "pending", []),
             &(Map.get(&1, "artifact_id") == artifact_id)
           ) do
        nil ->
          if Enum.any?(
               Map.get(adoption, "resolved", []),
               &(Map.get(&1, "artifact_id") == artifact_id)
             ) do
            {:ok,
             %{
               received: true,
               action_status: "already_resolved",
               duplicate: true,
               receipt_id: ID.unique("rcpt"),
               source_turn_ref: interaction.turn_id,
               target_artifact_ref: artifact_id,
               turn_results: [tr]
             }}
          else
            {:error, :artifact_not_found}
          end

        artifact ->
          apply_decision(work_id, interaction, artifact, action_type, action)
      end
    end
  end

  defp apply_decision(_work_id, interaction, artifact, "discard", _action) do
    artifact_id = artifact["artifact_id"]

    case InteractionRepo.update_artifact_status(
           interaction,
           artifact_id,
           AdoptionStatus.discarded()
         ) do
      {:ok, _saved, updated_tr} ->
        {:ok,
         %{
           received: true,
           action_status: "discarded",
           duplicate: false,
           receipt_id: ID.unique("rcpt"),
           source_turn_ref: interaction.turn_id,
           target_artifact_ref: artifact_id,
           turn_results: [updated_tr]
         }}

      {:already_resolved, _saved, tr} ->
        {:ok,
         %{
           received: true,
           action_status: "already_resolved",
           duplicate: true,
           receipt_id: ID.unique("rcpt"),
           source_turn_ref: interaction.turn_id,
           target_artifact_ref: artifact_id,
           turn_results: [tr]
         }}

      error ->
        error
    end
  end

  defp apply_decision(work_id, interaction, artifact, action_type, action) do
    artifact_id = artifact["artifact_id"]

    {adoption_status, effective_artifact} =
      if action_type == "edit_then_accept" do
        {AdoptionStatus.edited_accepted(),
         merge_edited_payload(artifact, field(action, :payload))}
      else
        {AdoptionStatus.accepted(), artifact}
      end

    with {:ok, effect} <-
           AdoptionRepository.adopt(work_id, effective_artifact, adoption_status: adoption_status),
         {:ok, _saved, updated_tr} <-
           InteractionRepo.update_artifact_status(interaction, artifact_id, adoption_status, %{
             "adopted_effect" => effect
           }) do
      maybe_schedule_summary(work_id, effect)

      {:ok,
       %{
         received: true,
         action_status: "adopted",
         duplicate: false,
         receipt_id: ID.unique("rcpt"),
         source_turn_ref: interaction.turn_id,
         target_artifact_ref: artifact_id,
         effect: effect,
         turn_results: [updated_tr]
       }}
    else
      {:already_resolved, _saved, tr} ->
        {:ok,
         %{
           received: true,
           action_status: "already_resolved",
           duplicate: true,
           receipt_id: ID.unique("rcpt"),
           source_turn_ref: interaction.turn_id,
           target_artifact_ref: artifact_id,
           turn_results: [tr]
         }}

      error ->
        error
    end
  end

  defp maybe_schedule_summary(
         work_id,
         %{kind: :prose, chapter_id: ch_id, prose_text: text} = effect
       ) do
    ChapterSummaryMaintenance.schedule(%{
      work_id: work_id,
      chapter_id: ch_id,
      chapter_title: Map.get(effect, :chapter_title),
      prose_text: text
    })
  end

  defp maybe_schedule_summary(_work_id, _effect), do: :ok

  defp merge_edited_payload(artifact, action_payload) when is_map(action_payload) do
    base = artifact["payload"] || %{}

    edited_text =
      field(action_payload, :edited_content) || field(action_payload, :content) ||
        field(action_payload, :body)

    extra = field(action_payload, :edited_payload) || %{}

    updated =
      base
      |> Map.merge(stringify_keys(extra))
      |> then(fn payload ->
        if is_binary(edited_text) and String.trim(edited_text) != "" do
          case artifact["artifact_type"] do
            "prose_fragment" -> Map.put(payload, "body", edited_text)
            "world_setting" -> Map.put(payload, "content", edited_text)
            "character_seed" -> Map.put(payload, "summary", edited_text)
            _ -> Map.put(payload, "body", edited_text)
          end
        else
          payload
        end
      end)

    Map.put(artifact, "payload", updated)
  end

  defp merge_edited_payload(artifact, _), do: artifact

  defp find_interaction(work_id, source_turn_ref, artifact_id) do
    case is_binary(source_turn_ref) and
           InteractionRepo.find_turn_interaction(work_id, source_turn_ref) do
      %{} = row -> row
      _ -> InteractionRepo.find_interaction_for_artifact(work_id, artifact_id)
    end
  end

  defp stringify_keys(map) when is_map(map), do: Map.new(map, fn {k, v} -> {to_string(k), v} end)
  defp stringify_keys(_), do: %{}

  defp field(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp field(_, _), do: nil
end
