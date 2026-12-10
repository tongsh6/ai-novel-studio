defmodule NovelAgent.Provider.Result do
  @moduledoc """
  Provider 调用统一结果。

  只承载 adapter 的实际输出内容、用量、终止与工具事实；
  ProviderRun / ProviderOutput / ProviderEvent 由同一执行结果独立承载。
  """

  alias NovelAgent.Provider.Usage

  defstruct [
    :content,
    :usage,
    :termination,
    tool_calls: [],
    provider_state: %{}
  ]

  @type t :: %__MODULE__{
          content: String.t(),
          usage: Usage.t() | nil,
          termination: map() | nil,
          tool_calls: [map()],
          provider_state: map()
        }

  @doc "创建一个 Result。"
  @spec new(String.t(), Usage.t() | nil, keyword()) :: t()
  def new(content, usage \\ nil, opts \\ []) do
    %__MODULE__{
      content: content,
      usage: usage,
      termination: Keyword.get(opts, :termination),
      tool_calls: normalize_tool_calls(Keyword.get(opts, :tool_calls, [])),
      provider_state: Keyword.get(opts, :provider_state, %{})
    }
  end

  defp normalize_tool_calls(calls) when is_list(calls) do
    Enum.filter(calls, &is_map/1)
  end

  defp normalize_tool_calls(_calls), do: []
end
