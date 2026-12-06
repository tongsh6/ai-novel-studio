defmodule NovelPersistence.AuthoringSessionLog do
  @moduledoc """
  会话级 canonical 创作历史（`authoring_session_messages` + `authoring_run_segments`）的唯一持久化边界。
  """

  import Ecto.Query

  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{AuthoringRunSegment, AuthoringSessionMessage}

  @message_format_version "authoring-session-message/v1"
  @segment_format_version "authoring-run-segment/v1"

  @doc "追加本次运行新增的 canonical 消息到会话流并更新段头。"
  @spec append_messages(map(), [map()], map()) :: {:ok, non_neg_integer()} | {:error, term()}
  def append_messages(scope, messages, header \\ %{}) when is_map(scope) and is_list(messages) do
    work_id = scope.work_id
    session_id = scope.session_id
    run_id = scope.run_id
    parent_turn_ref = Map.get(scope, :parent_turn_ref) || scope[:turn_id] || run_id

    Repo.transaction(
      fn ->
        existing_max =
          AuthoringSessionMessage
          |> where([m], m.session_id == ^session_id)
          |> select([m], max(m.sequence))
          |> Repo.one() || 0

        run_existing =
          AuthoringSessionMessage
          |> where([m], m.run_id == ^run_id)
          |> select([m], max(m.run_sequence))
          |> Repo.one() || 0

        inserted =
          messages
          |> Enum.with_index(1)
          |> Enum.map(fn {msg, offset} ->
            seq = existing_max + offset
            run_seq = run_existing + offset
            role = Map.get(msg, "role") || Map.get(msg, :role) || "user"

            {:ok, row} =
              %AuthoringSessionMessage{}
              |> AuthoringSessionMessage.changeset(%{
                workspace_id: work_id,
                work_id: work_id,
                session_id: session_id,
                run_id: run_id,
                sequence: seq,
                run_sequence: run_seq,
                role: to_string(role),
                message: stringify_map(msg),
                format_version: @message_format_version
              })
              |> Repo.insert()

            row
          end)

        total_count = run_existing + length(inserted)
        first_seq = if inserted != [], do: hd(inserted).sequence, else: nil
        last_seq = if inserted != [], do: List.last(inserted).sequence, else: nil

        case Repo.get(AuthoringRunSegment, run_id) do
          nil ->
            {:ok, _} =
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

          %AuthoringRunSegment{} = seg ->
            {:ok, _} =
              seg
              |> AuthoringRunSegment.changeset(%{
                header: Map.merge(seg.header || %{}, stringify_map(header)),
                message_count: total_count,
                first_sequence: seg.first_sequence || first_seq,
                last_sequence: last_seq || seg.last_sequence
              })
              |> Repo.update()
        end

        length(inserted)
      end,
      mode: :immediate
    )
  end

  @doc "按时间与序列顺序读取整条会话的 canonical 消息列表。"
  @spec fetch_session_messages(String.t(), String.t()) :: [map()]
  def fetch_session_messages(work_id, session_id)
      when is_binary(work_id) and is_binary(session_id) do
    AuthoringSessionMessage
    |> where([m], m.work_id == ^work_id and m.session_id == ^session_id)
    |> order_by([m], asc: m.sequence)
    |> select([m], m.message)
    |> Repo.all()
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
