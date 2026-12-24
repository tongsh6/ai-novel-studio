defmodule NovelTelemetry.LLMLogTest do
  use ExUnit.Case, async: false

  alias NovelTelemetry.LLMLog
  alias NovelTelemetry.LogContext

  setup do
    old_dir = Application.get_env(:novel_telemetry, :llm_log_dir)
    dir = Path.join(System.tmp_dir!(), "novel-llm-log-test-#{System.unique_integer([:positive])}")

    Application.put_env(:novel_telemetry, :llm_log_dir, dir)
    Logger.reset_metadata([])

    on_exit(fn ->
      Logger.reset_metadata([])

      if old_dir do
        Application.put_env(:novel_telemetry, :llm_log_dir, old_dir)
      else
        Application.delete_env(:novel_telemetry, :llm_log_dir)
      end

      File.rm_rf!(dir)
    end)

    %{dir: dir}
  end

  test "explicitly disabled or missing LLM log owner does not write a fallback file", %{dir: dir} do
    entry = %{
      provider: "test-provider",
      request: %{body: %{}},
      response: %{status: 200}
    }

    Application.put_env(:novel_telemetry, :llm_log_dir, :disabled)
    assert :ok = LLMLog.append(entry)
    refute File.exists?(dir)

    Application.delete_env(:novel_telemetry, :llm_log_dir)

    assert ExUnit.CaptureLog.capture_log(fn -> assert :ok = LLMLog.append(entry) end) =~
             "LLM JSONL log directory is not configured"

    refute File.exists?(dir)
  end

  test "an actual model invocation is recorded regardless of its literal input", %{dir: dir} do
    body = %{"messages" => [%{"role" => "user", "content" => "ping"}]}

    start = System.monotonic_time(:millisecond)

    assert :ok =
             LLMLog.record(
               "test-provider",
               "http://llm.test/v1/chat",
               body,
               {:ok, "pong", %{status: 200, usage: %{}, duration: 1, resp_body: "pong"}},
               start
             )

    assert [record] = read_records(dir)
    assert record["request"]["body"] == body
    assert record["response"]["body"] == "pong"
  end

  test "writes shared turn correlation keys into LLM JSONL", %{dir: dir} do
    LogContext.restore(
      work_id: "work-llm",
      turn_id: "turn-llm",
      session_id: "session-llm",
      agent_run_id: "run-llm"
    )

    :ok =
      LLMLog.append(%{
        provider: "test-provider",
        request: %{
          method: "POST",
          url: "http://llm.test/v1/chat",
          body: %{"messages" => [%{"content" => "hello with context"}]}
        },
        response: %{status: 200, body: "ok", usage: %{}, duration_ms: 12}
      })

    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")
    [_prefix, json] = path |> File.read!() |> String.trim() |> String.split("] ", parts: 2)
    record = Jason.decode!(json)

    assert record["agent_run_id"] == "run-llm"
    refute Map.has_key?(record, "workspace_id")
    assert record["work_id"] == "work-llm"
    assert record["session_id"] == "session-llm"
    assert record["turn_id"] == "turn-llm"
  end

  # 回归守卫：成功调用的 usage 是一个结构体（provider 把原生 usage 归一化成 %Usage{}）。
  # 日志层不依赖该业务类型，但必须对任意结构体免疫——否则 Jason.encode 失败、整行被静默丢弃，
  # 正是"成功调用没有日志"的根因。
  defmodule FakeUsage do
    defstruct input_tokens: 0, output_tokens: 0, model: nil, latency_ms: 0
  end

  test "serializes a struct-typed usage instead of silently dropping the line", %{dir: dir} do
    :ok =
      LLMLog.append(%{
        provider: "deepseek",
        request: %{
          method: "POST",
          url: "http://llm.test/v1/chat",
          body: %{"messages" => [%{"content" => "一段足够长的真实创作输入"}]}
        },
        response: %{
          status: 200,
          body: "ok",
          usage: %FakeUsage{input_tokens: 1172, output_tokens: 182, model: "deepseek-v4-pro"},
          duration_ms: 5374
        }
      })

    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")
    assert File.exists?(path)

    [_prefix, json] = path |> File.read!() |> String.trim() |> String.split("] ", parts: 2)
    record = Jason.decode!(json)

    assert record["response"]["usage"]["input_tokens"] == 1172
    assert record["response"]["usage"]["output_tokens"] == 182
  end

  test "records an actual adapter call with its owner, request and response", %{dir: dir} do
    owner = %{
      work_id: "work-record",
      session_id: "session-record",
      parent_turn_ref: "turn-record",
      run_id: "run-record"
    }

    LogContext.with_request_owner(owner, fn ->
      LogContext.with_provider_call("pcall-record", "prun-record", nil, fn ->
        LLMLog.record(
          "test-provider",
          "http://llm.test/v1/chat",
          %{
            "model" => "requested-model",
            "messages" => [%{"content" => "一段足够长的真实创作输入，用于跳过健康检查"}]
          },
          {:ok, %{content: "正文"},
           %{
             status: 200,
             usage: %{model: "reported-model"},
             duration: 12,
             resp_body: ~s({"model":"reported-model"})
           }},
          System.monotonic_time(:millisecond)
        )
      end)
    end)

    [record] = read_records(dir)

    assert record["work_id"] == "work-record"
    assert record["session_id"] == "session-record"
    assert record["turn_id"] == "turn-record"
    assert record["agent_run_id"] == "run-record"
    assert record["provider_call_ref"] == "pcall-record"
    assert record["provider_run_ref"] == "prun-record"
    assert record["provider"] == "test-provider"
    assert record["request"]["body"]["model"] == "requested-model"
    assert Jason.decode!(record["response"]["body"])["model"] == "reported-model"
    assert record["response"]["usage"]["model"] == "reported-model"
    refute Map.has_key?(record["response"], "model")
    assert record["response"]["status"] == 200
    assert record["response"]["duration_ms"] == 12
    refute Map.has_key?(record, "step")
  end

  test "captures provider execution refs from the active call scope", %{dir: dir} do
    :ok =
      LogContext.with_provider_call("pcall-llm", "prun-llm", nil, fn ->
        LLMLog.append(%{
          provider: "test-provider",
          request: %{
            method: "POST",
            url: "http://llm.test/v1/chat",
            body: %{"messages" => [%{"content" => "一段足够长的真实创作输入"}]}
          },
          response: %{
            status: 200,
            body: "ok",
            usage: %{},
            duration_ms: 12
          }
        })
      end)

    [record] = read_records(dir)

    assert record["provider_call_ref"] == "pcall-llm"
    assert record["provider_run_ref"] == "prun-llm"
    refute Map.has_key?(record["request"], "refs")
  end

  test "leaves provider execution refs unbound without an execution boundary", %{dir: dir} do
    :ok =
      LLMLog.append(%{
        provider: "test-provider",
        request: %{
          method: "POST",
          url: "http://llm.test/v1/chat",
          body: %{"messages" => [%{"content" => "一段足够长的真实创作输入"}]}
        },
        response: %{status: 200, body: "ok", usage: %{}, duration_ms: 12}
      })

    [record] = read_records(dir)

    refute Map.has_key?(record, "provider_call_ref")
    refute Map.has_key?(record, "provider_run_ref")
    refute Map.has_key?(record["request"], "refs")
  end

  test "encode failure fallback keeps execution refs and marks missing evidence", %{dir: dir} do
    :ok =
      LogContext.with_provider_call("pcall-fallback", "prun-fallback", nil, fn ->
        LLMLog.append(%{
          provider: "test-provider",
          request: %{
            method: "POST",
            url: "http://llm.test/v1/chat",
            body: %{"messages" => [%{"content" => "一段足够长的真实创作输入"}], "bad" => make_ref()}
          },
          response: %{
            status: 200,
            body: "ok",
            usage: %{},
            duration_ms: 12
          }
        })
      end)

    [record] = read_records(dir)

    assert record["provider_call_ref"] == "pcall-fallback"
    assert record["provider_run_ref"] == "prun-fallback"
    assert record["evidence_status"] == "encode_failed"
    assert is_binary(record["encode_error"])
    refute Map.has_key?(record, "response")
  end

  test "directory creation failure reports missing LLM evidence without raising", %{dir: dir} do
    File.mkdir_p!(dir)
    blocked = Path.join(dir, "occupied")
    File.write!(blocked, "existing file")
    app_log_dir = Path.join(dir, "app")

    for {key, value} <- [log_jsonl_enabled: true, log_jsonl_dir: app_log_dir] do
      old = Application.get_env(:novel_telemetry, key)

      on_exit(fn ->
        if is_nil(old),
          do: Application.delete_env(:novel_telemetry, key),
          else: Application.put_env(:novel_telemetry, key, old)
      end)

      Application.put_env(:novel_telemetry, key, value)
    end

    Application.put_env(:novel_telemetry, :llm_log_dir, blocked)

    assert :ok =
             LogContext.with_provider_call("pcall-unwritable", "prun-unwritable", nil, fn ->
               LLMLog.record(
                 "test-provider",
                 "http://llm.test/v1/chat",
                 %{"messages" => []},
                 {:ok, :response, %{status: 200, usage: %{}, duration: 12, resp_body: "ok"}},
                 System.monotonic_time(:millisecond)
               )
             end)

    assert File.read!(blocked) == "existing file"

    record =
      Path.join(app_log_dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")
      |> File.read!()
      |> String.trim()
      |> Jason.decode!()

    assert record["event"] == "llm_log.append.error"
    assert record["reason_code"] == "write_failed"
    assert record["provider_call_ref"] == "pcall-unwritable"
    assert record["provider_run_ref"] == "prun-unwritable"
  end

  defp read_records(dir) do
    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")

    path
    |> File.read!()
    |> String.split("\n", trim: true)
    |> Enum.map(fn line ->
      [_prefix, json] = String.split(line, "] ", parts: 2)
      Jason.decode!(json)
    end)
  end
end
