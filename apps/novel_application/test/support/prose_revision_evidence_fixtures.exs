defmodule NovelApplication.TestProseRevisionEvidenceFixtures do
  @moduledoc false
  import ExUnit.Assertions
  alias NovelAgent.Provider.Execution
  alias NovelApplication.TestAgenticLoopFixtures

  def prose_body(pending) do
    pending.payload.items |> hd() |> Map.get(:body)
  end

  def revision_writer_records(dir) do
    dir
    |> llm_records()
    |> Enum.filter(
      &(&1["tool_choice"] == "submit_tentative_artifact" and
          String.contains?(request_text(&1), "[质量修订要求]"))
    )
  end

  # canonical IR 请求记录的 `prompt` 字段为 nil：正文材料在 `request_body` 的
  # canonical messages/blocks 中。只读实际落盘的请求字节，不重建旧 prompt。
  def request_text(record) do
    case Map.get(record, "prompt") do
      text when is_binary(text) -> text
      _ -> record |> Map.get("request_body", %{}) |> Map.get("messages", []) |> Jason.encode!()
    end
  end

  def llm_records(dir) do
    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")

    path
    |> File.read!()
    |> String.split("\n", trim: true)
    |> Enum.map(fn
      "[" <> _ = line ->
        [_prefix, json] = String.split(line, "] ", parts: 2)
        Jason.decode!(json)

      line ->
        Jason.decode!(line)
    end)
  end

  def revision_evaluator_execution do
    %Execution{
      result_fn: fn _ ->
        {:ok,
         %{
           provider_call_ref: "pc-agent-revision-evaluator",
           content: "",
           tool_calls:
             TestAgenticLoopFixtures.native_tool_calls("report_quality_findings", %{
               "findings" => []
             })
         }}
      end
    }
  end

  def revision_evaluator_records(dir, run_id) do
    Enum.filter(llm_records(dir), fn record ->
      record["tool_choice"] == "report_quality_findings" and
        get_in(record, ["request_body", "run", "run_id"]) == run_id
    end)
  end

  def assert_real_revision_review(revision, run_id, assistant, dir) do
    assert revision.quality_review.review_status == "completed"
    [pending] = revision.adoption_state.pending
    assert [record] = revision_evaluator_records(dir, run_id)
    assert real_execution_refs?(record)
    assert assistant.provider_call_ref == record["provider_call_ref"]
    assert assistant.provider_run_ref == record["provider_run_ref"]
    assert revision.trace_summary.evaluator_provider_call_ref == record["provider_call_ref"]
    refute revision.trace_summary.revision_provider_call_ref == record["provider_call_ref"]
    assert revision.trace_summary.quality_review_source.artifact_ref == pending.artifact_id

    assert revision.trace_summary.quality_review_source.prose_sha256 ==
             :crypto.hash(:sha256, prose_body(pending)) |> Base.encode16(case: :lower)
  end

  def real_execution_refs?(record) do
    is_binary(record["provider_call_ref"]) and record["provider_call_ref"] != "" and
      is_binary(record["provider_run_ref"]) and record["provider_run_ref"] != ""
  end
end
