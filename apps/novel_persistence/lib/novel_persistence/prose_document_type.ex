defmodule NovelPersistence.ProseDocumentType do
  @moduledoc "Map the domain document value to the only persisted JSON representation."
  use Ecto.Type

  alias NovelDomain.ProseDocument

  def type, do: :map

  def cast(%ProseDocument{} = document), do: {:ok, document}
  def cast(_), do: :error

  def load(data), do: ProseDocument.from_data(data)

  def dump(%ProseDocument{} = document), do: {:ok, ProseDocument.to_data(document)}
  def dump(_), do: :error
end
