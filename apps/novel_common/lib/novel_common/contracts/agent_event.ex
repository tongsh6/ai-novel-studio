defmodule NovelCommon.Contracts.AgentEvent do
  @moduledoc """
  Author-safe activity emitted by the live authoring run.

  It is not a persisted TurnResult or provider trace. Only actual run activity
  enters this stream; raw prompts, private provider details and uncommitted
  business effects do not.
  """

  @type event_type ::
          :run_started
          | :tool_started
          | :tool_completed
          | :turn_result_ready
          | :provider_progress
          | :interrupt_requested
          | :awaiting_author
          | :checkpoint_created
          | :run_resumed
          | :run_completed
          | :run_cancelled
          | :run_failed

  @type t :: %__MODULE__{
          event_id: String.t(),
          run_ref: String.t(),
          sequence: pos_integer(),
          event_type: event_type(),
          visibility: :author,
          summary: String.t(),
          payload: map(),
          emitted_at: DateTime.t() | nil
        }

  @event_types [
    :run_started,
    :tool_started,
    :tool_completed,
    :turn_result_ready,
    :provider_progress,
    :interrupt_requested,
    :awaiting_author,
    :checkpoint_created,
    :run_resumed,
    :run_completed,
    :run_cancelled,
    :run_failed
  ]

  @enforce_keys [:event_id, :run_ref, :sequence, :event_type, :summary]
  defstruct [
    :event_id,
    :run_ref,
    :sequence,
    :event_type,
    :summary,
    visibility: :author,
    payload: %{},
    emitted_at: nil
  ]

  @spec new(map()) :: {:ok, t()} | {:error, [String.t()]}
  def new(attrs) when is_map(attrs) do
    event = struct(__MODULE__, attrs)

    case validate(event) do
      [] -> {:ok, event}
      errors -> {:error, errors}
    end
  end

  defp validate(event) do
    []
    |> require_present(:event_id, event.event_id)
    |> require_present(:run_ref, event.run_ref)
    |> require_present(:summary, event.summary)
    |> require_positive(:sequence, event.sequence)
    |> validate_event_type(event.event_type)
    |> validate_visibility(event.visibility)
    |> validate_payload(event.payload)
  end

  defp require_present(errors, _field, value) when is_binary(value) and value != "", do: errors
  defp require_present(errors, field, _value), do: ["#{field} is required" | errors]

  defp require_positive(errors, _field, value) when is_integer(value) and value > 0, do: errors
  defp require_positive(errors, field, _value), do: ["#{field} must be positive" | errors]

  defp validate_event_type(errors, type) when type in @event_types, do: errors
  defp validate_event_type(errors, _type), do: ["event_type is invalid" | errors]

  defp validate_visibility(errors, :author), do: errors
  defp validate_visibility(errors, _visibility), do: ["visibility is invalid" | errors]

  defp validate_payload(errors, payload) when is_map(payload), do: errors
  defp validate_payload(errors, _payload), do: ["payload is invalid" | errors]
end
