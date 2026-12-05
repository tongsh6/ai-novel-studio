defmodule NovelApplication.ContextPressureTest do
  @moduledoc """
  B71 上下文压力只读派生（阶段 4 基础设施；自动触发门控于 VS-00L §18 评审）。

  只验证「真实 usage → 保守窗口 → 压力线」的只读派生；不验证也不触发任何压缩。
  """

  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.ContextPressure
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.{ProviderOutputRecord, ProviderRunRecord}

  setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})

    on_exit(fn ->
      Application.delete_env(:novel_application, :context_window_overrides)
      Application.delete_env(:novel_application, :context_pressure)
    end)

    :ok
  end

  test "window：默认保守值、未知 provider 兜底、应用配置可覆盖且不改变压力策略" do
    assert ContextPressure.window("deepseek") == 64_000
    assert ContextPressure.window("anthropic") == 200_000
    assert ContextPressure.window("splash") == 32_000
    assert ContextPressure.window("unknown-provider") == 32_000
    assert ContextPressure.window(nil) == 32_000

    Application.put_env(:novel_application, :context_window_overrides, %{"deepseek" => 40_000})
    assert ContextPressure.window("deepseek") == 40_000
  end

  test "window_info：运行来源与保守默认分离，未知 provider 不扩大可配置集合" do
    Application.put_env(:novel_application, :context_window_overrides, %{})

    assert ContextPressure.window_info("deepseek") ==
             %{effective_tokens: 64_000, default_tokens: 64_000, source: :conservative_default}

    for provider <- ["splash", "unknown-provider", nil] do
      assert ContextPressure.window_info(provider) ==
               %{effective_tokens: 32_000, default_tokens: 32_000, source: :conservative_default}
    end

    Application.put_env(:novel_application, :context_window_overrides, %{"deepseek" => 40_000})

    assert ContextPressure.window_info("deepseek") ==
             %{effective_tokens: 40_000, default_tokens: 64_000, source: :runtime_override}

    assert ContextPressure.window("deepseek") == 40_000

    for invalid <- [0, -1, 1.5, "64000", nil, false] do
      Application.put_env(:novel_application, :context_window_overrides, %{"deepseek" => invalid})
      assert ContextPressure.window_info("deepseek") == nil
      assert_raise ArgumentError, fn -> ContextPressure.window("deepseek") end
    end

    Application.put_env(:novel_application, :context_window_overrides, :invalid)
    assert ContextPressure.window_info("deepseek") == nil
  end

  test "parse_window_overrides：产品化 provider:window 覆盖解析，非法项忽略" do
    assert ContextPressure.parse_window_overrides(nil) == %{}
    assert ContextPressure.parse_window_overrides("") == %{}
    assert ContextPressure.parse_window_overrides("strata:4096") == %{"strata" => 4096}

    assert ContextPressure.parse_window_overrides("strata:4096, openai:8192") == %{
             "strata" => 4096,
             "openai" => 8192
           }

    assert ContextPressure.parse_window_overrides("strata:0,openai:-3,bad,tool:abc,:4096") == %{}
    assert ContextPressure.parse_window_overrides("strata:4096,bad") == %{"strata" => 4096}
  end

  test "没有真实 usage 时压力未知，不按消息数猜测" do
    pressure = ContextPressure.pressure("run_no_usage")

    assert pressure.available == false
    assert pressure.input_tokens == nil
    assert pressure.ratio == nil
    refute pressure.maintenance_due?
    refute pressure.hard_due?

    assert ContextPressure.latest_usage("run_no_usage") == :unavailable
    refute ContextPressure.maintenance_due?("run_no_usage")
  end

  test "真实 usage 驱动维护线与硬线（只读派生，不执行压缩）" do
    run_id = unique_run_id()
    insert_provider_usage(run_id, 48_000, "deepseek", "deepseek-chat")

    pressure = ContextPressure.pressure(run_id)

    assert pressure.available
    assert pressure.input_tokens == 48_000
    assert pressure.provider == "deepseek"
    assert pressure.window == 64_000
    assert_in_delta pressure.ratio, 0.75, 0.0001
    assert pressure.maintenance_due?
    refute pressure.hard_due?

    assert {:ok, %{input_tokens: 48_000, provider: "deepseek"}} =
             ContextPressure.latest_usage(run_id)
  end

  test "低压力不触发维护线；最近一次 usage 优先" do
    run_id = unique_run_id()
    insert_provider_usage(run_id, 10_000, "openai", "gpt-x")
    insert_provider_usage(run_id, 20_000, "openai", "gpt-x")

    pressure = ContextPressure.pressure(run_id)

    assert pressure.input_tokens == 20_000
    refute pressure.maintenance_due?

    assert 20_000 / 128_000 < 0.70
  end

  test "usage 为 0 或缺 input_tokens 时按未知处理" do
    run_id = unique_run_id()
    insert_provider_usage(run_id, 0, "stub", "stub")

    assert ContextPressure.latest_usage(run_id) == :unavailable
    refute ContextPressure.pressure(run_id).available
  end

  test "discussion maintenance usage cannot replace the conversation pressure signal" do
    run_id = unique_run_id()
    insert_provider_usage(run_id, 48_000, "deepseek", "deepseek-chat")

    insert_provider_usage(run_id, 900, "deepseek", "deepseek-chat",
      purpose: "other",
      operation: "transcript_compaction"
    )

    assert {:ok, %{input_tokens: 48_000}} = ContextPressure.latest_usage(run_id)
    assert ContextPressure.maintenance_due?(run_id)

    insert_provider_usage(run_id, 12_000, "deepseek", "deepseek-chat", purpose: "narration")
    assert {:ok, %{input_tokens: 12_000}} = ContextPressure.latest_usage(run_id)
  end

  describe "prepared request pressure (B94)" do
    test "actual model capacity and output reserve are independent of the maintenance window" do
      assert {:ok, policy} = ContextPressure.prepared(prepared_run(%{input_tokens: 16_382}))
      assert policy.window == 32_000
      assert policy.hard_input_limit == 227_842
      assert policy.safety_margin == 2_302
      assert policy.maintenance_trigger == 22_400
      assert policy.maintenance_target == 19_200
      assert policy.hard_status == :within_reported_limit
      assert policy.decision == :admit

      assert {:ok, larger} =
               ContextPressure.prepared(prepared_run(%{output_reserve: 200_000}))

      assert larger.hard_input_limit == 61_522
      assert larger.safety_margin == 622
      assert larger.maintenance_trigger == 22_400
    end

    test "smaller actual capacity clamps the maintenance policy, not the other way around" do
      Application.put_env(:novel_application, :context_window_overrides, %{"splash" => 80_000})

      assert {:ok, policy} =
               ContextPressure.prepared(
                 prepared_run(%{
                   context_window: 10_000,
                   output_reserve: 2_000,
                   input_tokens: 5_600
                 })
               )

      assert policy.window == 80_000
      assert policy.hard_input_limit == 7_920
      assert policy.maintenance_trigger == 5_544
      assert policy.maintenance_target == 4_752
      assert policy.decision == :maintenance_due
    end

    test "independent input and output limits do not subtract the output twice" do
      assert {:ok, policy} =
               ContextPressure.prepared(
                 prepared_run(%{
                   context_window: nil,
                   input_limit: 10_000,
                   output_limit: 2_000,
                   output_reserve: 1_500,
                   input_tokens: 6_000
                 })
               )

      assert policy.hard_input_limit == 9_900
      assert policy.safety_margin == 100
      assert policy.maintenance_trigger == 6_930
      assert policy.maintenance_target == 5_940
      assert policy.decision == :admit
    end

    test "known overflow into safety margin and exhausted input capacity reject admission" do
      for capacity <- [
            %{context_window: 1_000, output_reserve: 100, input_tokens: 895},
            %{context_window: 1_000, output_reserve: 1_000, input_tokens: 0}
          ] do
        initialized = prepared_run(capacity)

        assert {:ok, %{hard_status: :exceeded, decision: :blocked}} =
                 ContextPressure.prepared(initialized)

        assert {:error, :context_capacity_exceeded} = ContextPressure.admit_prepared(initialized)
      end
    end

    test "unverified estimates, upper bounds, and unknown do not falsely prove hard overflow or safety" do
      for quality <- [:estimate, :upper_bound] do
        run =
          prepared_run(%{
            quality: quality,
            assessment: :unknown,
            context_window: 10_000,
            output_reserve: 1_000,
            input_tokens: 9_100
          })

        assert {:ok, policy} = ContextPressure.prepared(run)
        assert policy.hard_status == :unknown
        assert policy.decision == :maintenance_due
        assert {:ok, admitted} = ContextPressure.admit_prepared(run)
        assert admitted.metadata.context_pressure == policy
      end

      run =
        prepared_run(%{
          quality: :unknown,
          assessment: :unknown,
          input_tokens: nil,
          context_window: nil
        })

      assert {:ok, policy} = ContextPressure.prepared(run)
      assert policy.hard_input_limit == nil
      assert policy.safety_margin == nil
      assert policy.maintenance_trigger == 22_400
      assert policy.maintenance_due? == nil
      assert policy.decision == :unverified
      assert {:ok, _} = ContextPressure.admit_prepared(run)
    end

    test "identity mismatch fails closed and missing facts are not invented" do
      run = prepared_run(%{model: "other-model"})
      assert {:error, :request_capacity_identity_mismatch} = ContextPressure.admit_prepared(run)
      no_facts = %{run | metadata: %{}}
      assert :unavailable = ContextPressure.prepared(no_facts)
      assert {:ok, ^no_facts} = ContextPressure.admit_prepared(no_facts)
    end

    test "unknown current count does not borrow a previous real usage" do
      insert_provider_usage("same-run", 59_381, "splash", "fixture")
      run = prepared_run(%{input_tokens: nil, quality: :unknown, assessment: :unknown})
      assert {:ok, policy} = ContextPressure.prepared(run)
      assert policy.decision == :unverified
      assert policy.maintenance_due? == nil
    end

    test "invalid W is not silently replaced; hard proof remains independent" do
      Application.put_env(:novel_application, :context_window_overrides, %{"splash" => 0})
      assert {:ok, policy} = ContextPressure.prepared(prepared_run(%{input_tokens: 10_000}))
      assert policy.window == nil
      assert policy.maintenance_trigger == nil
      assert policy.maintenance_target == nil
      assert policy.hard_status == :within_reported_limit
    end
  end

  defp prepared_run(overrides) do
    facts =
      Map.merge(
        %{
          provider: "splash",
          model: "fixture",
          wire: "chat_completions",
          body_sha256: String.duplicate("a", 64),
          endpoint_sha256: String.duplicate("b", 64),
          quality: :exact,
          assessment: :within_reported_limit,
          context_window: 262_144,
          input_tokens: 16_382,
          output_reserve: 32_000,
          input_limit: nil,
          output_limit: nil
        },
        overrides
      )

    %NovelCommon.Contracts.ProviderRun{
      provider_run_id: "fixture-prepared-run",
      provider_call_ref: "fixture-prepared-call",
      purpose: :planner,
      execution_mode: :event_stream,
      provider_id: "splash",
      model: "fixture",
      status: :initialized,
      metadata: %{request_capacity: facts}
    }
  end

  defp unique_run_id do
    "run_pressure_#{System.unique_integer([:positive, :monotonic])}"
  end

  defp insert_provider_usage(run_id, tokens, provider, model, opts \\ []) do
    run_ref = "prun_#{System.unique_integer([:positive, :monotonic])}"
    call_ref = "pcall_#{System.unique_integer([:positive, :monotonic])}"
    now = DateTime.utc_now()

    Repo.insert!(%ProviderRunRecord{
      id: run_ref,
      provider_call_ref: call_ref,
      agent_run_id: run_id,
      purpose: Keyword.get(opts, :purpose, "writer"),
      owner_refs: Map.new(Keyword.take(opts, [:operation])),
      execution_mode: "event_stream",
      status: "completed",
      provider_id: provider,
      model: model,
      started_at: now,
      completed_at: now
    })

    Repo.insert!(%ProviderOutputRecord{
      provider_run_id: run_ref,
      provider_call_ref: call_ref,
      agent_run_id: run_id,
      status: "ok",
      output_type: "text",
      usage: %{"input_tokens" => tokens, "output_tokens" => 120}
    })

    :ok
  end
end
