for {mod, values} <- [
      {NovelFoundation.Enums.AdoptionStatus,
       ~w(TENTATIVE ACCEPTED EDITED_ACCEPTED DISCARDED SUPERSEDED INVALIDATED ARCHIVED)},
      {NovelFoundation.Enums.ArcLedgerStatus,
       ~w(ON_TRACK STALLED DRIFTED RESUMED COMPLETED RETIRED)},
      {NovelFoundation.Enums.BehaviorStatus, ~w(OPEN WAITING_USER RESOLVED CANCELLED EXPIRED)},
      {NovelFoundation.Enums.ChapterMissionStatus, ~w(TENTATIVE CONFIRMED AUTHOR_EDITED)},
      {NovelFoundation.Enums.Ledger, ~w(arc conflict information emotion_curve promise)},
      {NovelFoundation.Enums.MemoryClass, ~w(episodic semantic procedural meta)},
      {NovelFoundation.Enums.MemoryScope, ~w(GLOBAL WORK VOLUME ARC CHAPTER SESSION)},
      {NovelFoundation.Enums.MemorySourceType,
       ~w(AUTHOR_CONFIRMED AUTHOR_CREATED AI_EXTRACTED CHAPTER_EXTRACTED WORK_SETTING_IMPORTED SESSION_CONTEXT)},
      {NovelFoundation.Enums.MemoryStatus,
       ~w(DRAFT CONFIRMED STABILIZED CONFLICTED SUPERSEDED DEPRECATED ARCHIVED)},
      {NovelFoundation.Enums.MemoryType,
       ~w(WORLD_RULE CHARACTER_PROFILE CURRENT_STATE RELATIONSHIP PLOT_FACT FORESHADOWING STYLE_RULE CONSTRAINT AUTHOR_PREFERENCE WORK_DIRECTION IDEA DRAFT_CONTEXT)},
      {NovelFoundation.Enums.MutationStatus,
       ~w(PROPOSED VALIDATING BLOCKED APPLIED SUPERSEDED CANCELLED)},
      {NovelFoundation.Enums.NarrativeRole,
       ~w(PROTAGONIST ANTAGONIST SUPPORTING MINOR ENSEMBLE_POV)},
      {NovelFoundation.Enums.ProvisionalSource, ~w(AI_ASSUMPTION)},
      {NovelFoundation.Enums.RetentionTier, ~w(hot warm cold)},
      {NovelFoundation.Enums.SourceType,
       ~w(turn task_event artifact object_snapshot object_summary registry audit_event external_import)},
      {NovelFoundation.Enums.Status,
       ~w(READY WAITING_USER WAITING_SYSTEM RUNNING PAUSED DONE ERROR CANCELLED)},
      {NovelFoundation.Enums.StructureStatus, ~w(PLANNED DRAFTING COMPLETED ARCHIVED)},
      {NovelFoundation.Enums.TaskPhase,
       ~w(PLANNED ESTIMATED CONFIRMATION_REQUIRED CONFIRMED RUNNING CHECKPOINT RESUMING COMPLETED CANCELLED FAILED BRANCHED)},
      {NovelFoundation.Enums.VolumeBlueprintStatus, ~w(TENTATIVE CONFIRMED AUTHOR_EDITED)}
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
