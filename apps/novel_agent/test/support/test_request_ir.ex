defmodule NovelAgent.Test.RequestIRFixture do
  @moduledoc false

  alias NovelCommon.RequestIR

  @type message :: map()

  @spec system(String.t()) :: message()
  def system(text) when is_binary(text) do
    RequestIR.message(:system, :application, [RequestIR.text_block(text)])
  end

  @spec author(String.t(), String.t()) :: message()
  def author(text, ref \\ "author_turn:current") when is_binary(text) do
    RequestIR.message(:user, :author, [RequestIR.text_block(text)], %{
      source_refs: [%{ref: ref}]
    })
  end

  @spec assistant(String.t(), [map()]) :: message()
  def assistant(text, tool_calls \\ []) when is_binary(text) do
    blocks =
      case {text, tool_calls} do
        {"", []} -> []
        {"", calls} -> calls
        {value, calls} -> [RequestIR.text_block(value) | calls]
      end

    RequestIR.message(:assistant, :model, blocks)
  end

  @spec tool(String.t(), map()) :: map()
  def tool(name, input_schema \\ %{type: "object"}) when is_binary(name) do
    %{name: name, description: "", input_schema: input_schema}
  end

  @spec ir([message()], keyword()) :: RequestIR.t()
  def ir(messages, opts \\ []) do
    RequestIR.new(%{
      run: Keyword.get(opts, :run, %{run_id: "test-run"}),
      system: Keyword.get(opts, :system, RequestIR.system_envelope()),
      messages: messages,
      tools: Keyword.get(opts, :tools, []),
      projection: Keyword.get(opts, :projection, %{}),
      refs: Keyword.get(opts, :refs, %{})
    })
  end

  @doc "为直接测试真实传输边界准备已选定请求；无效来源不伪造可用输入。"
  def selected(source) do
    {:ok, request} = RequestIR.Transcript.select_supply(source)
    request
  end
end
