defmodule NovelAgent.Provider.SliceVerifyLogTest do
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.Result
  alias NovelAgent.Test.Provider.SliceVerify
  alias NovelTest.TestProviderPrompt

  @author_behavior_env "AUTHOR_BEHAVIOR_CORPUS_JSON"

  setup do
    old_dir = Application.get_env(:novel_telemetry, :llm_log_dir)
    dir = Path.join(System.tmp_dir!(), "slice-verify-log-#{System.unique_integer([:positive])}")
    Application.put_env(:novel_telemetry, :llm_log_dir, dir)
    Logger.reset_metadata([])

    on_exit(fn ->
      Logger.reset_metadata([])
      restore_env(:llm_log_dir, old_dir)
      File.rm_rf!(dir)
    end)

    %{dir: dir}
  end

  @tag :planning_control
  test "只扣住实际角色响应，发布同次身份后等待放行且不覆盖首份证据", %{dir: scratch} do
    dir = Path.join(scratch, "planning-control")
    File.mkdir_p!(dir)
    alias NovelTest.TestRequestIR, as: IR
    env = "B71_PLANNING_CONTROL_DIR"
    old = System.get_env(env)
    System.put_env(env, dir)
    on_exit(fn -> if old, do: System.put_env(env, old), else: System.delete_env(env) end)

    make = fn author ->
      IR.ir(
        [
          IR.author(author, "author"),
          IR.scope(%{goal: %{source_input_ref: "author", version: 1}})
        ],
        run: %{run_id: "main-run", work_id: "work", session_id: "session", goal: %{version: 1}},
        tools: Enum.map(["judgment_decision", "character_design"], &IR.tool/1)
      )
    end

    ctx = %{provider_call_ref: "pc-main", provider_run_id: "pr-main"}

    result = fn text, context ->
      SliceVerify.fixture_result(nil, nil, make.(text), %{}, context)
    end

    ready = Path.join(dir, "planning-character-ready.json")
    release = Path.join(dir, "planning-character-release")
    assert {:ok, _} = result.("先聊人物的选择，不写角色。", ctx)
    refute File.exists?(ready)
    task = Task.async(fn -> result.("设计一个新角色，她叫林渡。", ctx) end)

    try do
      metadata = wait_for_planning_ready(ready, 100)
      assert metadata["provider_call_ref"] == "pc-main"
      assert metadata["provider_run_ref"] == "pr-main"
      assert metadata["run_id"] == "main-run"
      assert metadata["goal_version"] == 1
      assert metadata["tool_name"] == "character_design"
      assert Task.yield(task, 0) == nil
      assert {:error, _} = result.("设计一个新角色，她叫林渡。", %{ctx | provider_call_ref: "other"})
      File.touch!(release)
      assert {:ok, result} = Task.await(task, 2_000)

      assert [%{"id" => id, "name" => "character_design"}] =
               Jason.decode!(Jason.encode!(result.tool_calls))

      assert metadata["tool_call_id"] == id

      assert {:ok, later} =
               SliceVerify.fixture_result(nil, nil, make.("请设计一个新角色。"), %{}, %{
                 ctx
                 | provider_call_ref: "later"
               })

      assert [%{"id" => later_id, "name" => "character_design"}] =
               Jason.decode!(Jason.encode!(later.tool_calls))

      refute later_id == id
      assert Jason.decode!(File.read!(ready)) == metadata
    after
      File.touch!(release)
      Task.shutdown(task, :brutal_kill)
    end
  end

  for phase <- ["world", "owner-loss"] do
    @tag :planning_control
    test "只有已 arm 的当前作品会话世界设定在途挂起（#{phase}）；新目标不再产出设定", %{dir: scratch} do
      phase = unquote(phase)
      alias NovelTest.TestRequestIR, as: IR
      dir = Path.join(scratch, "planning-world")
      File.mkdir_p!(dir)
      env = "B71_PLANNING_CONTROL_DIR"
      previous = System.get_env(env)
      System.put_env(env, dir)

      on_exit(fn ->
        if previous, do: System.put_env(env, previous), else: System.delete_env(env)
      end)

      author = "请给我一个世界设定。"
      text = "取消尚未交付的世界设定，保留已给出的角色候选。只用一句话确认这次调整。"
      run = %{work_id: "work", session_id: "session", run_id: "world-run"}

      result = fn work, version, author ->
        prompt =
          IR.ir(
            [
              IR.author(author, "bound"),
              IR.scope(%{goal: %{source_input_ref: "bound", version: version}})
            ],
            run: Map.merge(run, %{work_id: work, goal: %{version: version}}),
            tools: Enum.map(["judgment_decision", "world_building", "ask_author"], &IR.tool/1)
          )

        SliceVerify.fixture_result(nil, nil, prompt, %{}, %{
          provider_call_ref: "world-call",
          provider_run_id: "world-transport"
        })
      end

      ready = Path.join(dir, "planning-#{phase}-ready.json")
      release = Path.join(dir, "planning-#{phase}-release")
      assert {:ok, _} = result.("work", 1, author)

      File.write!(
        Path.join(dir, "planning-#{phase}-arm.json"),
        Jason.encode!(%{work_id: "work", session_id: "session"})
      )

      assert {:ok, _} = result.("other", 1, author)
      assert {:ok, _} = result.("work", 2, author)
      refute File.exists?(ready)
      task = Task.async(fn -> result.("work", 1, author) end)

      try do
        assert %{"tool_name" => "world_building", "run_id" => "world-run", "tool_call_id" => id} =
                 wait_for_planning_ready(ready, 100)

        assert Task.yield(task, 0) == nil
        assert {:ok, %{content: reply, tool_calls: []}} = result.("work", 2, text)
        assert reply =~ "角色候选"
        File.touch!(release)
        assert {:ok, answer} = Task.await(task, 2_000)

        assert [%{"id" => ^id, "name" => "world_building"}] =
                 Jason.decode!(Jason.encode!(answer.tool_calls))
      after
        File.touch!(release)
        Task.shutdown(task, :brutal_kill)
      end
    end
  end

  defp wait_for_planning_ready(_path, 0), do: flunk("未收到真实角色响应就绪回执")

  defp wait_for_planning_ready(path, left) do
    case File.read(path) do
      {:ok, json} ->
        Jason.decode!(json)

      {:error, :enoent} ->
        Process.sleep(20)
        wait_for_planning_ready(path, left - 1)
    end
  end

  test "complete writes one request/response pair with the fixture formats", %{dir: dir} do
    prompt = "请回一句收到"
    params = %InferenceParams{temperature: 0.2}

    Logger.metadata(
      work_id: "work-log",
      session_id: "session-log",
      turn_id: "turn-log",
      provider_call_ref: "pcall-stale",
      provider_run_ref: "prun-stale"
    )

    assert {:ok, %Result{} = result} =
             SliceVerify.complete(%SliceVerify{}, "fixture-model", prompt, params)

    [record] = read_records(dir)

    assert record["provider"] == "slice_verify"
    assert record["request_format"] == "text/v1"
    assert record["response_format"] == "fixture_provider_result/v1"
    assert record["prompt"] == TestProviderPrompt.text(prompt)

    assert record["request_body"] == %{"text" => prompt}
    assert record["tools"] == []
    assert record["tool_choice"] == nil
    assert record["work_id"] == "work-log"
    assert record["session_id"] == "session-log"
    assert record["turn_id"] == "turn-log"
    assert record["model"] == "fixture-model"
    assert record["inference_params"]["temperature"] == 0.2

    assert record["provider_call_ref"] == nil
    assert record["provider_run_ref"] == nil

    assert record["response"]["status"] == "ok"
    assert record["response"]["body"]["content"] == result.content
    assert record["response"]["body"]["tool_calls"] == []
    assert record["response"]["body"]["usage"]["model"] == "slice-verify-model"
  end

  test "canonical IR logs blocks and selected tool without wire content", %{dir: dir} do
    prompt =
      NovelTest.TestRequestIR.ir(
        [
          NovelTest.TestRequestIR.base("本次你承担创作判断器的角色。"),
          NovelTest.TestRequestIR.author("请按另行起草计划设计一个角色。")
        ],
        tools:
          Enum.map(["judgment_decision", "agent_plan_draft"], &NovelTest.TestRequestIR.tool/1),
        projection: %{tool_choice: "auto"}
      )

    assert {:ok, %Result{}} =
             SliceVerify.complete(%SliceVerify{}, "fixture-model", prompt, %InferenceParams{})

    [record] = read_records(dir)

    assert record["request_format"] == "authoring-request-ir/v1"
    assert record["prompt"] == nil

    assert record["request_body"]["messages"] ==
             prompt.messages |> Jason.encode!() |> Jason.decode!()

    assert record["tool_choice"] == "auto"
    assert record["request_body"]["projection"] == %{"tool_choice" => "auto"}

    assert Enum.map(record["request_body"]["tools"], & &1["name"]) ==
             ["judgment_decision", "agent_plan_draft"]

    assert record["response"]["body"]["content"] == ""
    assert [%{"name" => "agent_plan_draft"}] = record["response"]["body"]["tool_calls"]

    refute Enum.any?(record["request_body"]["messages"], &Map.has_key?(&1, "content"))
  end

  test "complete writes one error pair without a fake assistant or HTTP 200", %{dir: dir} do
    prompt = "请回一句收到 UA01PROVIDERFAIL"

    assert {:error, %{type: :provider_error}} =
             SliceVerify.complete(%SliceVerify{}, nil, prompt, %InferenceParams{})

    [record] = read_records(dir)

    assert record["response"]["status"] == "error"
    assert record["response"]["body"]["error"]["message"] =~ "UA01PROVIDERFAIL"
    refute Map.has_key?(record["response"]["body"], "content")
    refute Map.has_key?(record["response"]["body"], "tool_calls")
    refute Map.has_key?(record["response"], "http_status")
  end

  test "author behavior branch still writes exactly one pair", %{dir: dir} do
    corpus = Path.join(dir, "corpus.json")
    File.mkdir_p!(dir)

    File.write!(
      corpus,
      Jason.encode!(%{
        "fixtures" => [
          %{
            "case_id" => "C-LOG-001",
            "expression" => "把第02章补完，接上现在的结尾。",
            "action" => "reply",
            "reply_text" => "日志配对的确定性回复。"
          }
        ]
      })
    )

    previous = System.get_env(@author_behavior_env)
    System.put_env(@author_behavior_env, corpus)

    on_exit(fn ->
      if previous,
        do: System.put_env(@author_behavior_env, previous),
        else: System.delete_env(@author_behavior_env)
    end)

    prompt = "创作判断器\n## 作者输入\n把第02章补完，接上现在的结尾。"

    assert {:ok, %Result{} = result} =
             SliceVerify.complete(%SliceVerify{}, nil, prompt, %InferenceParams{})

    [record] = read_records(dir)

    assert record["response"]["status"] == "ok"
    assert record["response"]["body"]["content"] == result.content
    assert record["response"]["body"]["content"] == "日志配对的确定性回复。"
  end

  test "duplicate native tool ids and raw arguments are recorded as returned", %{dir: dir} do
    prompt = "创作判断器\n## 作者输入\n仅记录纠正样例"

    assert {:ok, %Result{} = result} =
             SliceVerify.complete(%SliceVerify{}, nil, prompt, %InferenceParams{})

    assert [first, second] = result.tool_calls
    assert first["id"] == second["id"]
    assert first["name"] == second["name"]

    [record] = read_records(dir)

    assert record["response"]["status"] == "ok"
    assert [logged_first, logged_second] = record["response"]["body"]["tool_calls"]
    assert logged_first["id"] == first["id"]
    assert logged_second["id"] == second["id"]
    assert logged_first["name"] == first["name"]
    assert logged_second["name"] == second["name"]

    assert record["response"]["body"]["content"] == result.content
    assert is_binary(result.content) and result.content != ""
    refute Map.has_key?(logged_first["arguments"], "author_reasoning")

    assert length(argument(logged_first["arguments"], "candidate_directions")) ==
             length(argument(first["arguments"], :candidate_directions))

    assert logged_first["arguments"] == logged_second["arguments"]
  end

  test "execute records the refs supplied by ctx, not a lingering logger ref", %{dir: dir} do
    prompt = [%{role: "user", content: "请回一句收到"}]

    Logger.metadata(provider_call_ref: "pcall-stale", provider_run_ref: "prun-stale")

    ctx = %{
      provider_name: :slice_verify,
      model_name: "fixture-model",
      provider_call_ref: "pcall-exec",
      provider_run_id: "prun-exec",
      purpose: :conversation,
      owner_refs: %{},
      content_visibility: :developer
    }

    assert {:ok, %{result: %Result{}}} =
             SliceVerify.execute(
               %SliceVerify{},
               "fixture-model",
               prompt,
               %InferenceParams{},
               ctx
             )

    [record] = read_records(dir)

    assert record["provider_call_ref"] == "pcall-exec"
    assert record["provider_run_ref"] == "prun-exec"
    refute record["provider_call_ref"] == "pcall-stale"
    assert record["response"]["status"] == "ok"
  end

  test "a log write failure leaves the fixture result unchanged", %{dir: dir} do
    broken_dir = Path.join(dir, "not-a-directory")
    File.mkdir_p!(dir)
    File.write!(broken_dir, "blocked")
    Application.put_env(:novel_telemetry, :llm_log_dir, broken_dir)

    prompt = [%{role: "user", content: "请回一句收到"}]

    assert {:ok, %Result{content: content}} =
             SliceVerify.complete(%SliceVerify{}, nil, prompt, %InferenceParams{})

    assert is_binary(content)
    assert content != ""
  end

  test "记录边界只写实际 IR，并裁剪 message private 字段", %{dir: dir} do
    private_state = %{reasoning_content: "private-capture"}
    private_session = %{handle: "private-session"}

    ir =
      NovelTest.TestRequestIR.ir(
        [
          NovelTest.TestRequestIR.base("记录边界 Base"),
          NovelTest.TestRequestIR.author("记录边界作者原话")
        ],
        tools: [NovelTest.TestRequestIR.tool("judgment_decision")],
        projection: %{tool_choice: "auto"}
      )

    assistant =
      NovelTest.TestRequestIR.assistant("")
      |> Map.put(:provider_state, private_state)
      |> Map.put(:provider_session, private_session)

    ir = %{ir | messages: ir.messages ++ [assistant]}
    assert {:ok, _result} = SliceVerify.complete(nil, nil, ir, %InferenceParams{})
    [record] = read_records(dir)

    assert Enum.any?(record["request_body"]["messages"], fn message ->
             message["role"] == "user" and message["provenance"] == "author" and
               Enum.any?(message["blocks"], &(&1["text"] == "记录边界作者原话"))
           end)

    assert record["request_format"] == NovelCommon.RequestIR.ir_version()
    assert record["prompt"] == nil
    refute Map.has_key?(record["request_body"], "text")
    assert record["request_body"]["ir_version"] == NovelCommon.RequestIR.ir_version()
    assert [%{"role" => "application_base"} | _] = record["request_body"]["messages"]

    refute Enum.any?(record["request_body"]["messages"], fn message ->
             Map.has_key?(message, "provider_state") or Map.has_key?(message, "provider_session")
           end)

    recorded_assistant =
      Enum.find(record["request_body"]["messages"], &(&1["role"] == "assistant"))

    refute Map.has_key?(recorded_assistant, "provider_state")
    refute Map.has_key?(recorded_assistant, "provider_session")

    # 裁剪只发生在记录边界，原请求仍保留私有字段供真实恢复。
    original_assistant = Enum.find(ir.messages, &(&1.role == "assistant"))
    assert original_assistant.provider_state == private_state
    assert original_assistant.provider_session == private_session
  end

  defp read_records(dir) do
    path = Path.join(dir, "#{NovelTelemetry.LogFileDate.today_iso8601()}.jsonl")

    path
    |> File.read!()
    |> String.split("\n", trim: true)
    |> Enum.map(&Jason.decode!/1)
  end

  defp argument(arguments, key) when is_map(arguments) do
    Map.get(arguments, key) || Map.get(arguments, to_string(key))
  end

  defp restore_env(key, nil), do: Application.delete_env(:novel_telemetry, key)
  defp restore_env(key, value), do: Application.put_env(:novel_telemetry, key, value)
end
