defmodule NovelApplication.TestTranscriptCompaction do
  @moduledoc """
  讨论摘要测试的 Provider 执行环境：共享注册、Sandbox 与退出恢复。
  只提供运行依赖，不实现摘要、选择、维护或持久判定。
  """
  import ExUnit.Callbacks, only: [on_exit: 1]
  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelDomain.AgentRun
  alias NovelPersistence.Repo

  defmodule CaptureProvider do
    @behaviour NovelAgent.Provider
    defstruct []

    @impl true
    def execute(_state, _model, ir, params, ctx),
      do:
        Application.fetch_env!(:novel_application, :compaction_summary_test_provider).(
          ir,
          params,
          ctx
        )

    @impl true
    def health_check(_state), do: :ok
    @impl true
    def name, do: "compaction_summary_test"
    @impl true
    def projection_target(_state), do: "chat_completions"
    @impl true
    def capabilities(_state) do
      %{
        native_multi_turn: true,
        tool_calls: true,
        tool_results: true,
        streaming: true,
        structured_output: true,
        usage: true
      }
    end
  end

  def setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    extra = Application.get_env(:novel_agent, :extra_providers)
    callback = Application.get_env(:novel_application, :compaction_summary_test_provider)
    maintenance = Application.get_env(:novel_application, :auto_maintenance)
    Application.put_env(:novel_application, :auto_maintenance, %{enabled: false})

    Application.put_env(
      :novel_agent,
      :extra_providers,
      Map.put(Map.new(extra || []), :compaction_summary_test, CaptureProvider)
    )

    on_exit(fn ->
      restore_env(:novel_agent, :extra_providers, extra)
      restore_env(:novel_application, :compaction_summary_test_provider, callback)
      restore_env(:novel_application, :auto_maintenance, maintenance)
    end)

    {:ok, run} =
      AgentRun.new(%{
        run_id: "run-summary",
        workspace_id: "ws-summary",
        work_id: "work-summary",
        session_id: "session-summary",
        parent_turn_ref: "turn-current",
        origin_frame_ref: "frame-summary",
        profile_ref: "conversation_turn_v1",
        goal: %{text: "讨论动机", version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["read_character"]},
        status: :running
      })

    {:ok, token} = Execution.start_cancellation_token(%{run_id: run.run_id})
    parent = self()

    snapshot = %{
      run: run,
      provider_cancellation_token: token,
      # 此处只测 Summary 与持久事务边界；Server 命令序由 runtime 测试覆盖。
      provider_admission: fn initialized, context, source_check ->
        NovelPersistence.ProviderRunLog.admit_operation(
          initialized,
          context,
          run.budget.max_provider_calls,
          source_check
        )
      end,
      stage_sink: fn event -> send(parent, {:summary_stage, event}) end
    }

    %{
      run: run,
      snapshot: snapshot,
      dependency:
        Execution.dependency(
          provider: :compaction_summary_test,
          model: "summary-model",
          purpose: :conversation
        )
    }
  end

  def deterministic_maintenance_dependency do
    measured_dependency(
      fn body -> max(1, div(byte_size(Jason.encode!(body)), 4)) end,
      fn _, _, _, _ -> ExUnit.Assertions.flunk("deterministic maintenance must not dispatch") end
    )
  end

  @doc "Use the actual prepared Splash route with a deterministic transport fixture."
  def measured_dependency(count_fn, eventsource_fn) when is_function(count_fn, 1) do
    alias NovelAgent.Provider.{InferenceParams, RuntimeConfig}

    prior = RuntimeConfig.provider_config(:splash)
    on_exit(fn -> RuntimeConfig.put_provider_config(:splash, prior) end)

    RuntimeConfig.put_provider_config(:splash,
      endpoint: "http://fixture.invalid/v1",
      model: "fixture",
      timeout: 1000,
      max_tokens: 100,
      log_fn: nil,
      get_fn: fn _, _ ->
        {:ok, 200, %{"data" => [%{"id" => "fixture", "context_length" => 65_536}]}}
      end,
      http_fn: fn _, body, _ -> {:ok, 200, %{"input_tokens" => count_fn.(body)}} end,
      eventsource_fn: eventsource_fn
    )

    Execution.dependency(provider: :splash, params: InferenceParams.new(max_tokens: 100))
  end

  defp restore_env(app, key, nil), do: Application.delete_env(app, key)
  defp restore_env(app, key, value), do: Application.put_env(app, key, value)
end
