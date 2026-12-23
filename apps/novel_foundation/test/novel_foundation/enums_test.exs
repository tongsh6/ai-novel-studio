defmodule NovelFoundation.EnumsTest do
  use ExUnit.Case, async: true

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.Enums.StructureStatus
  alias NovelFoundation.Enums.SourceType

  test "interaction source kinds have current producers" do
    assert SourceType.values() == ~w(turn artifact audit_event)
  end

  test "persisted adoption and structure status contracts" do
    assert AdoptionStatus.values() ==
             ~w(TENTATIVE ACCEPTED EDITED_ACCEPTED DISCARDED SUPERSEDED INVALIDATED ARCHIVED)

    assert StructureStatus.values() == ~w(PLANNED DRAFTING COMPLETED ARCHIVED)
    assert AdoptionStatus.valid?("TENTATIVE")
    refute AdoptionStatus.valid?("tentative")
  end
end
