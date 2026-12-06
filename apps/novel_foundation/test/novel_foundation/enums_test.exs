defmodule NovelFoundation.EnumsTest do
  use ExUnit.Case, async: true

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.Enums.Status
  alias NovelFoundation.Enums.StructureStatus

  test "canonical enum sets and valid?/1" do
    assert Status.values() ==
             ~w(READY WAITING_USER WAITING_SYSTEM RUNNING PAUSED DONE ERROR CANCELLED)

    assert AdoptionStatus.values() ==
             ~w(TENTATIVE ACCEPTED EDITED_ACCEPTED DISCARDED SUPERSEDED INVALIDATED ARCHIVED)

    assert StructureStatus.values() == ~w(PLANNED DRAFTING COMPLETED ARCHIVED)
    assert AdoptionStatus.valid?("TENTATIVE")
    refute AdoptionStatus.valid?("tentative")
  end
end
