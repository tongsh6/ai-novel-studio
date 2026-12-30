defmodule NovelPersistence.AuthoringSessionLog do
  @moduledoc """
  会话级 canonical 创作历史（`authoring_session_messages` + `authoring_run_segments`）的唯一持久化边界。
  """

  import Ecto.Query

  alias NovelPersistence.{InteractionRepo, Repo}
  alias NovelPersistence.Schemas.{AuthoringRunSegment, AuthoringSessionMessage, WorkSession}

  @message_format_version "authoring-session-message/v2"
  @segment_format_version "authoring-run-segment/v2"

  @doc "真实消息、执行段状态及本次作者可见交互在同一短事务中提交。"
  @spec append_messages(map(), [map()], map(), term(), atom() | nil) ::
          {:ok, map()} | {:error, term()}
  def append_messages(scope, messages, header, interaction \\ nil, person_job \\ nil) do
    %{work_id: work_id, session_id: session_id, run_id: run_id, parent_turn_ref: parent_turn_ref} =
      scope

    manual? = scope[:operation_kind] == "compaction"
    header = if manual?, do: Map.put(header, :operation_kind, "compaction"), else: header

    Repo.transaction(
      fn ->
        # Recheck the real owner inside the same write transaction.
        session = Repo.one(WorkSession.scoped(work_id, session_id))
        if is_nil(session), do: Repo.rollback(:session_scope_mismatch)

        # Manual compaction of an exited session is not admitted; an in-flight
        # authoring run may still close its own history when the author switches.
        if manual? and session.status != "ACTIVE", do: Repo.rollback(:session_read_only)

        segment = Repo.get(AuthoringRunSegment, run_id)

        case segment do
          nil ->
            :ok

          %AuthoringRunSegment{
            work_id: ^work_id,
            session_id: ^session_id,
            parent_turn_ref: ^parent_turn_ref
          } ->
            :ok

          _ ->
            Repo.rollback(:run_scope_mismatch)
        end

        existing_max =
          AuthoringSessionMessage
          |> where([m], m.session_id == ^session_id)
          |> select([m], max(m.sequence))
          |> Repo.one() || 0

        # Only an adopted, premeasured replacement depends on the exact session prefix.
        case Map.fetch(scope, :expected_sequence) do
          {:ok, expected} when expected != existing_max -> Repo.rollback(:session_history_changed)
          _ -> :ok
        end

        run_existing =
          AuthoringSessionMessage
          |> where([m], m.run_id == ^run_id)
          |> select([m], max(m.run_sequence))
          |> Repo.one() || 0

        inserted =
          messages
          |> Enum.with_index(1)
          |> Enum.map(fn {msg, offset} ->
            %AuthoringSessionMessage{}
            |> AuthoringSessionMessage.changeset(%{
              work_id: work_id,
              session_id: session_id,
              run_id: run_id,
              sequence: existing_max + offset,
              run_sequence: run_existing + offset,
              role: msg.role,
              message: stringify_map(msg),
              format_version: @message_format_version
            })
            |> Repo.insert()
            |> written()
          end)

        review_ready = NovelPersistence.WorkReviewQueue.observed(work_id, inserted)
        last_seq = if inserted != [], do: List.last(inserted).sequence, else: nil

        case segment do
          nil ->
            %AuthoringRunSegment{}
            |> AuthoringRunSegment.changeset(%{
              run_id: run_id,
              work_id: work_id,
              session_id: session_id,
              parent_turn_ref: parent_turn_ref,
              header: stringify_map(header),
              last_sequence: last_seq,
              format_version: @segment_format_version
            })
            |> Repo.insert()
            |> written()

          %AuthoringRunSegment{} = seg ->
            seg
            |> AuthoringRunSegment.changeset(%{
              header: Map.merge(seg.header, stringify_map(header)),
              last_sequence: last_seq || seg.last_sequence
            })
            |> Repo.update()
            |> written()
        end

        changes =
          Enum.flat_map(List.wrap(interaction), fn
            {:check_questions, questions} ->
              unless Enum.all?(
                       questions,
                       &NovelPersistence.AdoptionRepository.current_question?(work_id, &1)
                     ),
                     do: Repo.rollback(:question_changed)

              []

            {:work_decisions, items} ->
              NovelPersistence.WorkDecisionRepo.commit!(work_id, session_id, items, person_job)

            {:author, attrs} ->
              attrs |> InteractionRepo.record_user_message() |> written()
              []

            {:result, attrs} ->
              attrs |> InteractionRepo.record_turn_result() |> written()
              []

            {:take_over_questions, prior} ->
              with %WorkSession{status: "ACTIVE"} <- Repo.get(WorkSession, session_id),
                   %AuthoringRunSegment{work_id: ^work_id, session_id: ^session_id} = previous <-
                     Repo.get(AuthoringRunSegment, prior),
                   %{} <- previous.header["question_wait"] do
                header =
                  Map.merge(previous.header, %{
                    "status" => "cancelled",
                    "question_wait" => nil,
                    "transition_reason" => %{
                      "code" => "questions_transferred",
                      "successor_run_id" => run_id
                    }
                  })

                previous
                |> AuthoringRunSegment.changeset(%{header: header})
                |> Repo.update()
                |> written()
              else
                _ -> Repo.rollback(:question_changed)
              end

              []

            {:question_resolutions, attrs} ->
              attrs |> NovelPersistence.AuthorQuestionResolution.commit() |> written()
              []
          end)

        %{inserted: length(inserted), committed_decisions: changes, review_ready: review_ready}
      end,
      mode: :immediate
    )
  end

  @doc "按原会话回查工具记录及其记录时间，不把回查元数据带入创作请求。"
  @spec fetch_tool_records(String.t(), [String.t()]) :: %{String.t() => [map()]}
  def fetch_tool_records(work_id, session_ids) do
    AuthoringSessionMessage
    |> where([m], m.work_id == ^work_id and m.session_id in ^session_ids and m.role == "tool")
    |> order_by([m], asc: m.sequence)
    |> select([m], {m.session_id, m.message, m.inserted_at})
    |> Repo.all()
    |> Enum.group_by(&elem(&1, 0), fn {_, message, at} -> Map.put(message, :recorded_at, at) end)
  end

  @doc "Only read the exact application scope records cited by the candidate, within the original work/session."
  def fetch_scope_records(work_id, bases) do
    coordinates =
      for %{
            "source_session_id" => session,
            "scope_ref" => %{"run_id" => run, "run_sequence" => sequence}
          } <- bases,
          do: {session, run, sequence}

    coordinates
    |> Enum.uniq()
    |> Enum.flat_map(fn {session, run, sequence} ->
      query =
        from(m in AuthoringSessionMessage,
          where:
            m.work_id == ^work_id and m.session_id == ^session and m.run_id == ^run and
              m.run_sequence == ^sequence and m.role == "scope_update",
          select: {m.message, m.inserted_at}
        )

      case Repo.one(query) do
        {message, at} ->
          coordinate = %{"run_id" => run, "run_sequence" => sequence}
          [{session, message |> Map.put(:scope_ref, coordinate) |> Map.put(:recorded_at, at)}]

        nil ->
          []
      end
    end)
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
  end

  @doc "读取完整历史，并从已持久化的行与执行段恢复真实归属。"
  @spec fetch_session_messages(String.t(), String.t()) :: [map()]
  def fetch_session_messages(work_id, session_id) do
    AuthoringSessionMessage
    |> where([m], m.work_id == ^work_id and m.session_id == ^session_id)
    |> join(:left, [m], s in AuthoringRunSegment, on: s.run_id == m.run_id)
    |> order_by([m], asc: m.sequence)
    |> select([m, s], {m, s})
    |> Repo.all()
    |> Enum.map(fn {row, %AuthoringRunSegment{} = segment} ->
      ref = %{
        work_id: row.work_id,
        session_id: row.session_id,
        run_id: row.run_id,
        run_sequence: row.run_sequence,
        sequence: row.sequence,
        parent_turn_ref: segment.parent_turn_ref,
        run_status: segment.header["status"]
      }

      ref =
        case segment.header["operation_kind"] do
          "compaction" -> Map.put(ref, :operation_kind, "compaction")
          nil -> ref
        end

      Map.put(row.message, :canonical_ref, ref)
    end)
  end

  defp written({:ok, row}), do: row
  defp written({:error, reason}), do: Repo.rollback(reason)
  @doc "只取本会话最后一轮创作。整理上下文不关闭问题。"
  def last_creative_segment(work, session) do
    from(s in AuthoringRunSegment,
      where: s.work_id == ^work and s.session_id == ^session and not is_nil(s.parent_turn_ref),
      order_by: [desc: s.last_sequence],
      limit: 1
    )
    |> Repo.one()
  end

  @spec fetch_segment(String.t()) :: AuthoringRunSegment.t() | nil
  def fetch_segment(run_id) when is_binary(run_id), do: Repo.get(AuthoringRunSegment, run_id)

  defp stringify_map(%DateTime{} = dt), do: DateTime.to_iso8601(dt)
  defp stringify_map(%{__struct__: _} = s), do: s |> Map.from_struct() |> stringify_map()

  defp stringify_map(map) when is_map(map),
    do: Map.new(map, fn {k, v} -> {to_string(k), stringify_map(v)} end)

  defp stringify_map(list) when is_list(list), do: Enum.map(list, &stringify_map/1)

  defp stringify_map(atom) when is_atom(atom) and not is_boolean(atom) and not is_nil(atom),
    do: Atom.to_string(atom)

  defp stringify_map(other), do: other
end
