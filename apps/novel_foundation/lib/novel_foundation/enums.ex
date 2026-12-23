for {mod, values} <- [
      {NovelFoundation.Enums.AdoptionStatus,
       ~w(TENTATIVE ACCEPTED EDITED_ACCEPTED DISCARDED SUPERSEDED INVALIDATED ARCHIVED)},
      {NovelFoundation.Enums.MemoryScope, ~w(WORK)},
      {NovelFoundation.Enums.MemorySourceType, ~w(AUTHOR_CONFIRMED)},
      {NovelFoundation.Enums.MemoryStatus, ~w(CONFIRMED SUPERSEDED)},
      {NovelFoundation.Enums.MemoryType,
       ~w(WORLD_RULE PLOT_FACT FORESHADOWING STYLE_RULE CONSTRAINT)},
      {NovelFoundation.Enums.NarrativeRole,
       ~w(PROTAGONIST ANTAGONIST SUPPORTING MINOR ENSEMBLE_POV)},
      {NovelFoundation.Enums.SourceType,
       ~w(turn task_event artifact object_snapshot object_summary registry audit_event external_import)},
      {NovelFoundation.Enums.StructureStatus, ~w(PLANNED DRAFTING COMPLETED ARCHIVED)}
    ] do
  defmodule mod do
    @values values
    @type t :: String.t()

    @spec values() :: [t()]
    def values, do: @values

    @spec valid?(any()) :: boolean()
    def valid?(v) when is_binary(v), do: v in @values
    def valid?(_), do: false

    for value <- values do
      def unquote(value |> String.downcase() |> String.to_atom())(), do: unquote(value)
    end
  end
end
