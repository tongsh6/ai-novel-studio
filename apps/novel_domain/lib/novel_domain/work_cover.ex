defmodule NovelDomain.WorkCover do
  @moduledoc "作者选取的封面原件。仅保存受支持的本地图像内容，不接收文件路径。"
  @max_bytes 5 * 1024 * 1024

  def decode("data:image/" <> data) do
    with [type, encoded] <- String.split(data, ";base64,", parts: 2),
         {:ok, bytes} <- Base.decode64(encoded),
         true <- byte_size(bytes) <= @max_bytes,
         ^type <- image_type(bytes) do
      {:ok, bytes}
    else
      _ -> :invalid
    end
  end

  def decode(_), do: :invalid

  def encode(nil), do: nil
  def encode(bytes), do: "data:image/" <> image_type(bytes) <> ";base64," <> Base.encode64(bytes)

  defp image_type(<<137, "PNG", 13, 10, 26, 10, _::binary>>), do: "png"
  defp image_type(<<255, 216, 255, _::binary>>), do: "jpeg"
  defp image_type(<<"RIFF", _::32, "WEBP", _::binary>>), do: "webp"
  defp image_type(_), do: nil
end
