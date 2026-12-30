defmodule NovelApplication.AuthorVisible.PresenterTest do
  use ExUnit.Case, async: true

  alias NovelApplication.AuthorVisible.Presenter

  test "工具返回只按实际观察状态呈现，不将拒绝、部分或失效结果当作完成" do
    label = "交付作品结构"
    assert Presenter.tool_result_message(label, "ok") == "已取得结果：交付作品结构"
    assert Presenter.tool_result_message(label, "unavailable") == "本次未完成：交付作品结构"
    assert Presenter.tool_result_message(label, "partial") == "已取得部分结果：交付作品结构"
    assert Presenter.tool_result_message(label, "truncated") == "结果有省略：交付作品结构"
    assert Presenter.tool_result_message(label, "stale") == "结果已失效，需重新核对：交付作品结构"
    assert Presenter.tool_result_message(label, nil) == "结果尚未确认：交付作品结构"
  end

  test "实际执行退出不冒充模型连接故障，也不推断作者关窗" do
    assert Presenter.error_message({:execution_exit, :shutdown}) ==
             "本轮创作已中断，尚未完成。你可以在当前会话继续讨论。"

    assert Presenter.error_message({:execution_exit, :provider_worker_failed}) ==
             "创作助手遇到意外，未能完成本轮创作。你可以在当前会话继续讨论。"
  end

  test "主动停止和结束等待使用各自真实的创作口径" do
    assert Presenter.error_message(:author_cancelled) ==
             "已按你的要求停止本轮创作。你可以继续提出创作要求。"

    assert Presenter.error_message(:awaiting_author_timeout) ==
             "这轮讨论因长时间没有收到回复而结束等待。你可以重新提出创作要求。"

    assert Presenter.error_message(:cancelled) ==
             "本轮创作已停止。你可以在当前会话继续讨论。"
  end

  test "真实连接失败与未知失败分开，不透传模型服务原始诊断" do
    assert Presenter.error_message(%{
             type: :connection_refused,
             message: "无法连接 Splash"
           }) == "无法连接模型服务，请确认模型服务可用后继续。"

    assert Presenter.error_message(%{
             type: :provider_internal,
             message: "HTTP 500: internal detail"
           }) ==
             "模型未能完成这次回复。你可以稍后继续讨论。"

    assert Presenter.error_message(:unexpected_error) ==
             "本轮创作未能完成。你可以在当前会话继续讨论。"
  end

  test "实际容量拒绝优先于供应商原始错误文字" do
    assert Presenter.error_message(%{
             type: :provider_execution_not_admitted,
             reason: :context_capacity_exceeded,
             message: "当前请求的输入或预留输出超过模型声明的容量限制。"
           }) ==
             "本轮创作所需的资料和预期回复超过当前模型能处理的长度，尚未完成。可以尝试整理当前会话、缩小讨论范围，或更换支持更长内容的模型。也可新开会话，从已保存的作品资料和稿件接续。"
  end

  test "回复尚未开始和途中中断的超时反馈不同" do
    assert Presenter.error_message(%{
             type: :timeout,
             message: "wire timeout",
             details: %{timeout_kind: :connection_stall}
           }) == "模型长时间没有给出回复，本轮创作未能完成。你可以稍后再试。"

    assert Presenter.error_message(%{
             type: :timeout,
             message: "wire timeout",
             details: %{timeout_kind: :stream_interrupted}
           }) == "模型的回复在生成途中中断了。你可以在当前会话继续讨论。"
  end
end
