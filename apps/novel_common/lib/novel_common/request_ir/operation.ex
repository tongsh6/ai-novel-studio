defmodule NovelCommon.RequestIR.Operation do
  @moduledoc """
  独立应用文本操作的真实请求构造边界（当前用于章节摘要维护）。
  材料由实际 owner 显式供应；作者原文只在明确存在时绑定，不伪造会话身份。
  """

  alias NovelCommon.RequestIR

  @doc """
  有界的独立应用文本请求（当前实际消费者为章摘要维护）。

  属于现有 AgentRun 的操作显式携带其真实 run envelope；无 run 的辅助操作只携带
  实际 profile 与来源 refs，不伪造 run_id/session_id 或作者消息。材料由应用作为
  `application_base` 提供，
  显式 author_text/source_input_ref 必须成对提供，以独立 `author` provenance 保留原字节；
  作者来源不加入 Base/Observation，也不从 run、目标或工具来源推导。请求仍走同一 IR 投影边界
  （VS-00L §19.1），不再经 giant prompt 形态转译。
  """
  @spec text_operation(map()) :: RequestIR.t()
  def text_operation(attrs) when is_map(attrs) do
    text = Map.fetch!(attrs, :text)
    profile_ref = Map.fetch!(attrs, :profile_ref)
    refs = Map.get(attrs, :source_refs, [])

    author_messages =
      case RequestIR.author_input_messages(
             Map.get(attrs, :author_text),
             Map.get(attrs, :source_input_ref)
           ) do
        {:ok, messages} -> messages
        {:error, _reason} -> raise ArgumentError, "invalid text operation author input"
      end

    request =
      RequestIR.new(%{
        run: Map.get(attrs, :run) || %{profile_ref: profile_ref},
        system: RequestIR.system_envelope(Map.get(attrs, :system, [])),
        messages: [
          RequestIR.message(:application_base, :application, [RequestIR.text_block(text)], %{
            source_refs: refs,
            base_refs: refs
          })
          | author_messages
        ],
        tools: [],
        projection: %{},
        refs: %{base_refs: refs, observation_refs: []}
      })

    case RequestIR.validate(request) do
      :ok ->
        request

      {:error, reason} ->
        raise ArgumentError, "invalid text operation request: #{inspect(reason)}"
    end
  end
end
