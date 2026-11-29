defmodule NovelWeb.AuthorActionAdmissionTestProvider do
  @moduledoc false
  @behaviour NovelAgent.Provider

  alias NovelAgent.Provider.Stub
  alias NovelCommon.RequestIR

  defstruct []

  @impl true
  def name, do: "admission_test"

  @impl true
  def health_check(_state), do: :ok

  # 测试 provider 自己声明能力事实，委托 Stub 的确定性输出；不要求生产 registry
  # 为 fake 注册兜底，也不把测试替身伪装成「未声明能力」而被 Gateway 门槛拒绝。
  @impl true
  def capabilities(_state),
    do: Map.new(RequestIR.required_capabilities(), &{&1, true})

  @impl true
  def projection_target(_state), do: "chat_completions"

  @impl true
  def execute(_state, _model, prompt, params, ctx) do
    if pid = Application.get_env(:novel_agent, :author_action_admission_test_pid) do
      signal =
        if RequestIR.Tools.tool_choice(prompt) == "report_quality_findings",
          do: :evaluator_executed,
          else: :provider_executed

      send(pid, signal)

      if Application.get_env(:novel_agent, :author_action_admission_block_provider, false) do
        send(pid, {:provider_waiting, self()})

        receive do
          :provider_release -> :ok
        after
          10_000 -> :ok
        end
      end
    end

    if Application.get_env(:novel_agent, :author_action_admission_fail_provider, false) do
      {:error, :injected_provider_failure}
    else
      Stub.execute(%Stub{}, nil, prompt, params, ctx)
    end
  end
end

defmodule NovelWeb.AuthorActionAdmissionTestFixture do
  @moduledoc false
  import ExUnit.Assertions
  alias NovelPersistence.AgentRunLog

  def await_terminal!(run_id) do
    deadline = System.monotonic_time(:millisecond) + 10_000
    status = do_await_terminal!(run_id, deadline)

    if status == "completed" do
      assert_receive :evaluator_executed, 1_000
      refute_receive :evaluator_executed, 50

      assert Enum.count(
               NovelPersistence.ProviderRunLog.list_runs(run_id),
               &(&1.purpose == "evaluator")
             ) == 1
    else
      refute_receive :evaluator_executed, 50
    end

    status
  end

  defp do_await_terminal!(run_id, deadline) do
    case AgentRunLog.get_run(run_id) do
      %{status: status} when status in ["completed", "failed", "cancelled"] ->
        status

      _ ->
        if System.monotonic_time(:millisecond) >= deadline do
          flunk("run #{run_id} did not reach a terminal status")
        else
          Process.sleep(50)
          do_await_terminal!(run_id, deadline)
        end
    end
  end
end
