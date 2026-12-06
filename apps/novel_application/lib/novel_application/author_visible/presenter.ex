defmodule NovelApplication.AuthorVisible.Presenter do
  @moduledoc """
  作者可见字段投影出口：将内部 provider/model/tool/error code 映射为作者安全文案。
  """

  alias NovelCommon.AuthorVisible.Display

  @spec provider_status(term(), term()) :: %{
          provider_display_name: String.t(),
          model_display_name: String.t() | nil
        }
  def provider_status(provider, model) do
    %{
      provider_display_name: Display.label(:provider, provider),
      model_display_name:
        if(Display.known?(:model, model), do: Display.label(:model, model), else: nil)
    }
  end

  @spec provider_health_metadata(map()) :: map()
  def provider_health_metadata(metadata) when is_map(metadata) do
    Map.merge(metadata, provider_status(Map.get(metadata, :provider), Map.get(metadata, :model)))
  end

  @spec provider_options(map()) :: map()
  def provider_options(%{providers: providers} = options) do
    updated =
      Enum.map(providers, fn provider ->
        Map.put(provider, :display_name, Display.label(:provider, Map.get(provider, :id)))
      end)

    %{options | providers: updated}
  end

  @spec tool_label(term()) :: String.t()
  def tool_label(code) when is_binary(code) and code != "" do
    cond do
      Display.known?(:tool, code) -> Display.label(:tool, code)
      true -> Display.fallback(:tool)
    end
  end

  def tool_label(_code), do: Display.fallback(:tool)

  @spec error_message(term()) :: String.t()
  def error_message(%{message: msg}) when is_binary(msg) and msg != "", do: msg
  def error_message(%{"message" => msg}) when is_binary(msg) and msg != "", do: msg
  def error_message(:cancelled), do: "本轮创作已取消。"
  def error_message(:context_capacity_exceeded), do: "当前对话上下文超出模型可用容量，请先整理会话后重试。"
  def error_message(_reason), do: "模型调用暂时不可用，请检查服务连接后重试。"
end
