Code.require_file("main_chain.exs", __DIR__)
ExUnit.start()

defmodule ScenarioInvariants.MainChainTest do
  use ExUnit.Case, async: true
  alias ScenarioInvariants.MainChain

  defp emit(run, type, attrs \\ %{}) do
    send(self(), {:agent_event, Map.merge(%{run_ref: run, event_type: type}, attrs)})
  end

  test "收集当前 run 的多个正式交付，最终说明不能替换早期候选" do
    first = %{adoption_state: %{pending: [%{artifact_id: "candidate-1"}]}}
    second = %{adoption_state: %{pending: [%{artifact_id: "candidate-2"}]}}
    reply = %{assistant_message: %{text: "已结束"}}

    emit("other", :artifact_created, %{payload: %{turn_result: %{foreign: true}}})
    emit("other", :run_completed)
    emit("current", :artifact_created, %{payload: %{turn_result: first}})
    emit("current", :artifact_created, %{payload: %{turn_result: second}})
    emit("current", :turn_result_ready, %{payload: %{turn_result: reply}})
    emit("current", :run_completed)

    assert {:ok, [^first, ^second, ^reply]} = MainChain.await_deliveries("current", 100)
  end

  test "正式交付缺结果拒绝，不被后续终态掩盖" do
    emit("current", :artifact_created)
    emit("current", :run_completed)
    assert {:error, :missing_delivery_result} = MainChain.await_deliveries("current", 100)
  end

  test "运行失败不被早期候选掩盖" do
    emit("current", :artifact_created, %{payload: %{turn_result: %{candidate: true}}})
    emit("current", :run_failed, %{summary: "failure"})
    assert {:error, {:run_failed, "failure"}} = MainChain.await_deliveries("current", 100)
  end

  test "取消不是成功" do
    emit("current", :run_cancelled)
    assert {:error, {:run_cancelled, nil}} = MainChain.await_deliveries("current", 100)
  end

  test "其它 run 的终态不能结束当前 run" do
    emit("other", :run_completed)
    assert {:error, :agent_run_timeout} = MainChain.await_deliveries("current", 10)
  end
end
