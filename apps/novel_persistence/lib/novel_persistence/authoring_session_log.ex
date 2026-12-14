defmodule NovelPersistence.AuthoringSessionLog do
  @moduledoc """
  会话级 canonical 创作历史（`authoring_session_messages` + `authoring_run_segments`）的唯一持久化边界。
  """

  import Ecto.Query

  alias NovelPersistence.{InteractionRepo, Repo}
  alias NovelPersistence.Schemas.{AuthoringRunSegment, AuthoringSessionMessage, WorkSession}

  @message_format_version "authoring-session-message/v1"
  @segment_format_version "authoring-run-segment/v1"

  @doc "真实消息、执行段状态及本次作者可见交互在同一短事务中提交。"
  @spec append_messages(map(), [map()], map(), term()) ::
          {:ok, non_neg_integer()} | {:error, term()}
  def append_messages(scope, messages, header, interaction \\ nil) do
    %{work_id: work_id, session_id: session_id, run_id: run_id, parent_turn_ref: parent_turn_ref} =
      scope

    manual? = scope[:operation_kind] == "compaction"
    header = if manual?, do: Map.put(header, :operation_kind, "compaction"), else: header

    Repo.transaction(
      fn ->
        # The session may have been exited while the owner was measuring.
        # Recheck only at the actual write boundary, in the same transaction.
        if manual? do
          case Repo.get(WorkSession, session_id) do
            %WorkSession{status: "ACTIVE"} -> :ok
            _ -> Repo.rollback(:session_read_only)
          end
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
              workspace_id: work_id,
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

        NovelPersistence.WorkReviewQueue.observed(work_id, inserted)
        total_count = run_existing + length(inserted)
        first_seq = if inserted != [], do: hd(inserted).sequence, else: nil
        last_seq = if inserted != [], do: List.last(inserted).sequence, else: nil

        case Repo.get(AuthoringRunSegment, run_id) do
          nil ->
            %AuthoringRunSegment{}
            |> AuthoringRunSegment.changeset(%{
              run_id: run_id,
              workspace_id: work_id,
              work_id: work_id,
              session_id: session_id,
              parent_turn_ref: parent_turn_ref,
              header: Map.put(stringify_map(header), "version", @segment_format_version),
              message_count: total_count,
              first_sequence: first_seq,
              last_sequence: last_seq,
              format_version: @segment_format_version
            })
            |> Repo.insert()
            |> written()

          %AuthoringRunSegment{} = seg ->
            seg
            |> AuthoringRunSegment.changeset(%{
              header: Map.merge(seg.header, stringify_map(header)),
              message_count: total_count,
              first_sequence: seg.first_sequence || first_seq,
              last_sequence: last_seq || seg.last_sequence
            })
            |> Repo.update()
            |> written()
        end

        Enum.each(List.wrap(interaction), fn
          {:check_questions, questions} ->
            unless Enum.all?(
                     questions,
                     &NovelPersistence.WorkDecisionRepo.current_question?(work_id, &1, nil)
                   ),
                   do: Repo.rollback(:question_changed)

          {:work_decisions, items} ->
            NovelPersistence.WorkDecisionRepo.commit!(work_id, session_id, items)

          {:author, attrs} ->
            attrs |> InteractionRepo.record_user_message() |> written()

          {:result, attrs} ->
            attrs
            |> InteractionRepo.record_turn_result()
            |> NovelPersistence.WorkReviewQueue.record()
            |> written()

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

          {:question_resolutions, attrs} ->
            attrs |> InteractionRepo.resolve_author_questions() |> written()
        end)

        length(inserted)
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

  @doc "仅投影已经提交的选段工具结果。一次调用的正文、候选与讨论不作为整理记录。"
  def character_passages(work_id) do
    rows =
      Repo.query!(
        """
        SELECT json_extract(b.value,'$.content')
        FROM authoring_session_messages AS m, json_each(m.message,'$.blocks') AS b
        WHERE m.work_id = ? AND m.role = 'tool'
          AND json_extract(m.message,'$.provenance') = 'tool_result'
          AND json_extract(b.value,'$.type') = 'observation'
          AND json_extract(b.value,'$.status') = 'ok'
          AND json_extract(b.value,'$.content.tool') = ?
        ORDER BY m.inserted_at DESC, m.sequence DESC, b.key DESC
        """,
        [work_id, NovelDomain.CharacterPassage.tool()]
      ).rows

    Enum.map(rows, fn [data] -> Jason.decode!(data) end)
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
        workspace_id: row.workspace_id,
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
