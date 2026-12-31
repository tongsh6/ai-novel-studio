defmodule NovelAgent.Provider.Stub do
  @moduledoc """
  测试环境专用的最小确定性 Provider 替身。
  通过 `set_handler/1` 返回指定文本或原生 tool_calls，不内置业务启发式或验收脚本逻辑。
  """

  @behaviour NovelAgent.Provider

  alias NovelAgent.Provider.{AdapterExecution, InferenceParams, Result, Usage}

  defstruct model: nil

  @table :novel_agent_provider_stub_handlers

  @impl true
  def name, do: "stub"

  @impl true
  def projection_target(_state), do: "chat_completions"

  @impl true
  def capabilities(_state) do
    Map.new(NovelCommon.RequestIR.required_capabilities(), &{&1, true})
  end

  @impl true
  def health_check(_state), do: :ok

  @impl true
  def list_models(_state), do: {:ok, [%{id: "stub-model", label: "Stub", owned_by: "stub"}]}

  @doc "注册测试回调 `(request_ir) -> {:ok, map()} | {:error, term()}`。"
  def set_handler(fun) when is_function(fun, 1) or is_function(fun, 2) do
    ensure_table()
    :ets.insert(@table, {:handler, fun})
    :ok
  end

  def clear_handler do
    ensure_table()
    :ets.delete(@table, :handler)
    :ok
  end

  @doc "供业务用例在实际收到待交稿时提交固定的同版复核结果。"
  def chapter_review(id) do
    elements = for n <- 1..37, do: "E" <> String.pad_leading(Integer.to_string(n), 2, "0")

    %{
      id: id,
      name: "submit_chapter_self_check",
      arguments: %{
        "checks" => [
          %{"elements" => elements, "refs" => ["本稿"], "checked" => "当前章稿和原场衔接，仍沿本次所指版本。"}
        ]
      }
    }
  end

  @impl true
  def execute(state, model, request_ir, %InferenceParams{} = _params, ctx) do
    with :ok <- check_cancelled_stub(ctx),
         {:ok, ctx} <- AdapterExecution.admit(ctx) do
      response =
        case current_handler() do
          fun when is_function(fun, 2) -> fun.(request_ir, state)
          fun when is_function(fun, 1) -> fun.(request_ir)
          nil -> {:ok, %{content: default_echo(request_ir), tool_calls: []}}
        end

      case response do
        {:ok, reply} when is_map(reply) ->
          usage =
            Map.get(reply, :usage) ||
              Usage.new(120, 40, model || state.model || "stub-model", 1)

          result =
            Result.new(
              Map.get(reply, :content, ""),
              usage,
              tool_calls: Map.get(reply, :tool_calls, []),
              termination:
                Map.get(reply, :termination, %{reason: Map.get(reply, :finish_reason, "stop")})
            )

          initial =
            AdapterExecution.initial_events(ctx) ++
              text_event(ctx, result.content || "")

          AdapterExecution.materialize_result({:ok, result}, ctx, initial_events: initial)

        {:error, reason} ->
          AdapterExecution.materialize_result({:error, reason}, ctx,
            initial_events: AdapterExecution.initial_events(ctx)
          )
      end
    end
  end

  # This transport fixture returns a complete result, not an SSE stream.
  defp text_event(_ctx, ""), do: []

  defp text_event(ctx, content) do
    length = String.length(content)

    [
      AdapterExecution.chunk_event!(ctx, 4,
        chunk_index: 1,
        content_length: length,
        accumulated_content_length: length,
        author_narrative_delta: AdapterExecution.author_narrative_delta(ctx, content)
      )
    ]
  end

  defp check_cancelled_stub(ctx) do
    if AdapterExecution.cancelled?(ctx) do
      AdapterExecution.materialize_cancelled(ctx)
    else
      :ok
    end
  end

  defp default_echo(%{messages: messages}) when is_list(messages) do
    text =
      messages
      |> Enum.reverse()
      |> Enum.find_value(fn
        %{role: "user", blocks: blocks} ->
          blocks |> Enum.map_join("", &Map.get(&1, :text, "")) |> String.trim()

        _ ->
          nil
      end)

    if is_binary(text) and text != "", do: "收到：#{text}", else: "好的，我来协助你继续创作。"
  end

  defp default_echo(_), do: "好的，我来协助你继续创作。"

  defp current_handler do
    ensure_table()

    case :ets.lookup(@table, :handler) do
      [{:handler, fun}] -> fun
      _ -> nil
    end
  end

  defp ensure_table do
    case :ets.whereis(@table) do
      :undefined -> :ets.new(@table, [:named_table, :public, :set])
      _ -> @table
    end
  end
end
