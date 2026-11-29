ExUnit.start(exclude: [:integration, :real_llm])

Ecto.Adapters.SQL.Sandbox.mode(NovelPersistence.Repo, :manual)

Code.require_file(Path.expand("support/agent_run_cleanup_helper.exs", __DIR__))
Code.require_file(Path.expand("support/agent_event_relay_helper.exs", __DIR__))
Code.require_file(Path.expand("support/chapter_read_fixtures.exs", __DIR__))
Code.require_file(Path.expand("support/provider_fact_fixtures.exs", __DIR__))

defmodule NovelApplication.TestAssertions do
  @moduledoc false

  import ExUnit.Assertions

  def assert_provider_output_narrative_source(source, source_type \\ "provider_output")
      when is_map(source) do
    assert source.source_type == source_type
    assert is_binary(source.provider_run_ref)
    assert is_binary(source.provider_call_ref)
    assert is_binary(source.provider_output_ref)
    assert is_binary(source.source_hash)
    assert is_binary(source.narrative_hash)
    assert %{start: start, length: length} = source.source_byte_range
    assert is_integer(start) and start >= 0
    assert is_integer(length) and length > 0
  end

  def find_event!(events, type) do
    case Enum.find(events, fn {event_type, _event} -> event_type == type end) do
      {^type, event} -> event
      nil -> flunk("expected collected event #{inspect(type)}")
    end
  end

  def assert_bound_narrative(
        source,
        raw,
        %NovelCommon.Contracts.ProviderOutput{} = output,
        tool_fields \\ %{}
      ) do
    source_type =
      case tool_fields do
        fields when fields == %{} ->
          "provider_output"

        %{tool_call_name: name, tool_call_narrative_field: field} = fields
        when is_binary(name) and is_binary(field) and map_size(fields) == 2 ->
          "provider_output_tool_narrative"
      end

    hash = :crypto.hash(:sha256, raw) |> Base.encode16(case: :lower)

    expected =
      Map.merge(
        %{
          source_type: source_type,
          provider_run_ref: output.provider_run_ref,
          provider_call_ref: output.provider_call_ref,
          provider_output_ref: output.provider_run_ref,
          source_hash: hash,
          source_byte_range: %{start: 0, length: byte_size(raw)},
          narrative_hash: hash
        },
        tool_fields
      )

    assert source == expected

    assert :ok =
             NovelApplication.AgentNarrativeSource.verify(raw, source, %{
               output.provider_run_ref => output
             })
  end
end

Code.require_file(Path.expand("support/authoring_session_fixtures.exs", __DIR__))
Code.require_file(Path.expand("support/agentic_loop_fixtures.exs", __DIR__))
Code.require_file(Path.expand("support/prose_revision_evidence_fixtures.exs", __DIR__))
