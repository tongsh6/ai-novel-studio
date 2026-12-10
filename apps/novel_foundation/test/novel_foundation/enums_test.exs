defmodule NovelFoundation.EnumsTest do
  use ExUnit.Case, async: true

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.Enums.StructureStatus

  test "persisted adoption and structure status contracts" do
    assert AdoptionStatus.values() ==
             ~w(TENTATIVE ACCEPTED EDITED_ACCEPTED DISCARDED SUPERSEDED INVALIDATED ARCHIVED)

    assert StructureStatus.values() == ~w(PLANNED DRAFTING COMPLETED ARCHIVED)
    assert AdoptionStatus.valid?("TENTATIVE")
    refute AdoptionStatus.valid?("tentative")
  end
end
