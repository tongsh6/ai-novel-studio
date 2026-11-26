defmodule NovelPersistence.Schemas.AgentEventRecord do
  @moduledoc """
  Persisted author-safe AgentEvent stream item.
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias NovelCommon.Contracts.AgentEvent

  @primary_key {:id, :string, autogenerate: false}
  @foreign_key_type :string

  schema "agent_events" do
    field(:run_id, :string)
    field(:step_id, :string)
    field(:sequence, :integer)
    field(:event_type, :string)
    field(:visibility, :string, default: "author")
    field(:summary, :string)
    field(:reason_codes, {:array, :string}, default: [])
    field(:refs, {:array, :string}, default: [])
    field(:payload, :map)

    timestamps(type: :utc_datetime_usec)
  end

  @type t :: %__MODULE__{}

  @required_fields [:id, :run_id, :sequence, :event_type, :visibility, :summary]
  @optional_fields [:step_id, :reason_codes, :refs, :payload]

  @doc "将已经裁决的 bounded runtime loss 投影为唯一终态事件行，不自行查询或提交。"
  def runtime_lost_attrs(record, events, failure_ref) do
    sequence =
      case List.last(events) do
        nil -> 1
        event -> event.sequence + 1
      end

    reasons = [failure_ref, "agent_run_runtime_lost"]

    payload =
      AgentEvent.round_payload(
        :run_failed,
        sequence,
        reasons,
        %{
          run_id: record.id,
          previous_status: record.status,
          failure_ref: failure_ref,
          run_mode: record.run_mode,
          status: "failed",
          work_id: record.work_id,
          session_id: record.session_id
        },
        events,
        record.goal_version
      )

    %{
      id: "evt_#{record.id}_runtime_lost_#{sequence}",
      run_id: record.id,
      step_id: record.current_step_ref,
      sequence: sequence,
      event_type: "run_failed",
      visibility: "developer",
      summary: "后端重启后 runtime 已不存在，bounded run 已收口为 failed（历史记录保留可查）。",
      reason_codes: reasons,
      refs: [record.id],
      payload: payload
    }
  end

  def changeset(record, attrs) do
    record
    |> cast(attrs, @required_fields ++ @optional_fields)
    |> validate_required(@required_fields)
    |> validate_number(:sequence, greater_than: 0)
    |> validate_inclusion(:visibility, ["author", "developer", "internal"])
    |> unique_constraint([:run_id, :sequence])
  end
end
