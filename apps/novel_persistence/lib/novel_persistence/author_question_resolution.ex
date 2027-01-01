defmodule NovelPersistence.AuthorQuestionResolution do
  @moduledoc """
  在会话已有的写事务内，按实际交付问题绑定答复、办理稿件或作品取舍并闭题。
  不单独开启事务。任一记录失效或写入失败都交给同一事务回滚。
  """

  import Ecto.Query
  alias NovelDomain.WorkDecision
  alias NovelPersistence.{AdoptionRepository, InteractionRepo, Repo, WorkDecisionRepo}
  alias NovelPersistence.Schemas.Interaction

  @defer WorkDecision.defer_operation()

  @doc "Resolve the exact delivered question records inside the owner's existing commit transaction."
  def commit(
        %{
          work_id: work_id,
          session_id: session_id,
          run_id: run_id,
          parent_turn_ref: turn_id,
          resolutions: resolutions
        },
        hooks
      ) do
    by_ref = Map.new(resolutions, &{&1["question_ref"], &1})

    rows =
      Interaction
      |> where(
        [i],
        i.work_id == ^work_id and i.session_id == ^session_id and
          i.turn_id == ^turn_id and i.role == "assistant"
      )
      |> Repo.all()

    matched =
      for row <- rows,
          %{
            "author_question" =>
              %{"run_id" => ^run_id, "status" => "open", "question_ref" => ref} = question
          } = result <-
            [get_in(row.content, ["turn_result"])],
          resolution = by_ref[ref],
          not is_nil(resolution),
          do: {row, result, question, resolution}

    if MapSet.new(matched, fn {_, _, q, _} -> q["question_ref"] end) !=
         MapSet.new(Map.keys(by_ref)) do
      {:error, :question_changed}
    else
      Enum.reduce_while(matched, {:ok, {[], false}}, fn {row, result, question, resolution},
                                                        {:ok, {saved, ready}} ->
        committed_effect =
          AdoptionRepository.commit_question_effect!(
            work_id,
            session_id,
            question,
            resolution,
            hooks
          )

        {effect_ready, committed_effect} =
          if committed_effect,
            do: pop_in(committed_effect, ["receipt", "review_ready"]),
            else: {false, nil}

        question =
          if committed_effect,
            do: Map.put(question, "committed_candidate_effect", committed_effect),
            else: question

        commit_reply!(work_id, session_id, resolution, question)

        updated_question =
          case resolution do
            %{"options" => options} when is_list(options) ->
              Map.put(question, "options", options)

            _ ->
              Map.merge(
                question,
                Map.take(resolution, ["status", "close_reason", "submission_id"])
              )
          end

        updated =
          result
          |> Map.put("author_question", updated_question)
          |> Map.update("available_actions", [], fn actions ->
            case resolution do
              %{"actions" => new_actions} when is_list(new_actions) ->
                new_actions

              _ ->
                Enum.reject(actions, &(&1["question_ref"] == question["question_ref"]))
            end
          end)

        case row
             |> Ecto.Changeset.change(content: Map.put(row.content, "turn_result", updated))
             |> Repo.update() do
          {:ok, record} -> {:cont, {:ok, {[record | saved], ready or effect_ready == true}}}
          {:error, reason} -> {:halt, {:error, reason}}
        end
      end)
    end
  end

  # 只有已授权的显式点选直接更新取舍，自由答复保留给主 Agent 按需提取。
  defp commit_reply!(
         work,
         session,
         %{"submission_id" => turn} = answer,
         %{"question_ref" => id} = question
       ) do
    case {answer["response_kind"], question["later_ref"]} do
      {@defer, nil} ->
        source = %{
          "session_id" => session,
          "submission_id" => turn,
          "action_id" => answer["action_id"],
          "question_ref" => id,
          "options" => Enum.map(question["options"], & &1["label"])
        }

        source =
          case question["material_refs"] do
            [_ | _] = refs ->
              effects = Enum.flat_map(question["options"], &List.wrap(&1["candidate_effect"]))
              Map.merge(source, %{"material_refs" => refs, "candidate_effects" => effects})

            _ ->
              source
          end

        item = WorkDecision.defer(question["question"], %{"kind" => "work"}, source)
        WorkDecisionRepo.commit!(work, session, [item])

      {_, ref} when is_binary(ref) and is_map_key(question, "committed_candidate_effect") ->
        :ok

      {kind, ref}
      when is_binary(ref) and
             (kind != "choice" or is_map_key(question, "answer_scope") or
                is_map_key(answer, "answer_scope")) ->
        unless AdoptionRepository.current_question?(work, question),
          do: Repo.rollback(:question_changed)

      {_, ref} when is_binary(ref) ->
        with %WorkDecision{version: version} = item <- WorkDecisionRepo.deferred(work, ref),
             true <- version == question["later_version"],
             %Interaction{content: %{"text" => text, "author_question_ref" => ^id}} = row <-
               InteractionRepo.author_submission({work, session}, turn) do
          source = %{
            "work_id" => work,
            "session_id" => session,
            "input_ref" => "author_input:" <> turn,
            "input_id" => row.id,
            "start_byte" => 0,
            "end_byte" => byte_size(text),
            "question_ref" => id,
            "question" => question["question"]
          }

          case WorkDecision.change(item, WorkDecision.adjust_operation(), text, source) do
            {:ok, settled} -> WorkDecisionRepo.commit!(work, session, [settled])
            {:error, reason} -> Repo.rollback(reason)
          end
        else
          _ -> Repo.rollback(:question_changed)
        end

      _ ->
        :ok
    end
  end

  defp commit_reply!(_, _, _, _), do: :ok
end
