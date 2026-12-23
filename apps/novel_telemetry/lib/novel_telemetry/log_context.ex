defmodule NovelTelemetry.LogContext do
  require Logger

  @moduledoc "实际模型请求的作品、会话、执行与调用关联；私有请求证据不进入 Logger metadata。"

  @provider_request_binding {__MODULE__, :provider_request_binding}

  @doc "仅在实际请求的运行身份范围内附带日志关联；缺失身份如实留空。"
  def with_request_owner(run, fun) when is_map(run) and is_function(fun, 0) do
    owner = [
      work_id: run[:work_id],
      session_id: run[:session_id],
      turn_id: run[:parent_turn_ref],
      agent_run_id: run[:run_id]
    ]

    previous = Logger.metadata()
    Logger.metadata(owner)

    try do
      fun.()
    after
      Logger.metadata(Enum.map(owner, fn {key, _} -> {key, previous[key]} end))
    end
  end

  @doc """
  `current_step` 记录此次模型调用所属的语义步骤，供 `LLMLog.record/5` 区分调用来源。

  写入 `Logger.metadata` 而非进程字典，因此能随 `snapshot/0` + `restore/1` 或 OTP Task
  继承跨进程传递——工具执行常在 `Task` 中发生，这是 `step` 不丢失的关键。
  """
  @spec put_step(String.t()) :: :ok
  def put_step(step) when is_binary(step) do
    Logger.metadata(current_step: step)
  end

  @doc "Clear `current_step`（步骤结束后）。"
  @spec clear_step() :: :ok
  def clear_step do
    Logger.metadata(current_step: nil)
  end

  @doc "在 `step` 上下文中执行 `fun`，结束后恢复上一个 step（支持嵌套）。"
  @spec with_step(String.t(), (-> result)) :: result when result: var
  def with_step(step, fun) when is_binary(step) and is_function(fun, 0) do
    previous = Logger.metadata()[:current_step]
    put_step(step)

    try do
      fun.()
    after
      Logger.metadata(current_step: previous)
    end
  end

  @doc """
  在一次已分配的 Provider 调用/运行及请求材料引用下执行 `fun`，结束后恢复
  先前的绑定（支持嵌套、并行与异常退出）。

  Gateway 提供实际交给 adapter 的 IR.refs plain map；请求证据仅在当前调用进程
  私有作用域内保存，不进入 Logger metadata/snapshot。LLMLog 同步消费，不复制正文
  或 owner_refs，不改 HTTP body；nil 表示未知，真实空 map 仍是已知值。
  """
  @spec with_provider_call(String.t(), String.t(), map() | nil, (-> result)) :: result
        when result: var
  def with_provider_call(call_ref, run_ref, request_refs, fun)
      when is_binary(call_ref) and is_binary(run_ref) and
             (is_map(request_refs) or is_nil(request_refs)) and is_function(fun, 0) do
    previous = Logger.metadata()
    previous_binding = Process.get(@provider_request_binding)
    Process.put(@provider_request_binding, {call_ref, run_ref, request_refs})
    Logger.metadata(provider_call_ref: call_ref, provider_run_ref: run_ref)

    try do
      fun.()
    after
      # A turn switch or explicit restore invalidates the whole former scope stack.
      # Only the still-owned binding may restore its parent on unwind.
      if Process.get(@provider_request_binding) == {call_ref, run_ref, request_refs} do
        restore_request_binding(previous_binding)

        Logger.metadata(
          provider_call_ref: Keyword.get(previous, :provider_call_ref),
          provider_run_ref: Keyword.get(previous, :provider_run_ref)
        )
      end
    end
  end

  @doc "当前真实调用的私有请求证据；关联键错绑或无调用作用域时返回未知。"
  @spec provider_request_refs() :: map() | nil
  def provider_request_refs do
    metadata = Logger.metadata()

    case Process.get(@provider_request_binding) do
      {call_ref, run_ref, refs} ->
        if metadata[:provider_call_ref] == call_ref and metadata[:provider_run_ref] == run_ref,
          do: refs

      _ ->
        nil
    end
  end

  defp restore_request_binding(nil), do: Process.delete(@provider_request_binding)
  defp restore_request_binding(binding), do: Process.put(@provider_request_binding, binding)

  @doc """
  Snapshot current metadata into a kw list that can be `restore/1`d in a
  plain `spawn`-ed process (not `Task` — Elixir Task already inherits parent
  metadata automatically since OTP 25).  Use only for `Kernel.spawn/1` or
  `GenServer.start_link` where the new process does NOT share the caller's
  process dictionary. Private request evidence is deliberately excluded: the target
  process must enter its own actual Provider call boundary to bind request material.
  """
  @spec snapshot() :: keyword()
  def snapshot do
    Logger.metadata()
  end

  @doc "Restore a snapshot from `snapshot/0` in the target process."
  @spec restore(keyword()) :: :ok
  def restore(kw) when is_list(kw) do
    Process.delete(@provider_request_binding)
    Logger.reset_metadata([])
    Logger.metadata(kw)
    :ok
  end
end
