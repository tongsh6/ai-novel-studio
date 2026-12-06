defmodule NovelFoundation.EnumsTest do
  use ExUnit.Case, async: true

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.Enums.BehaviorStatus
  alias NovelFoundation.Enums.Status
  alias NovelFoundation.Enums.TaskPhase

  describe "ADR-0002 canonical sets" do
    test "Status family has the 8 fixed values from §2" do
      assert Status.values() ==
               ~w(READY WAITING_USER WAITING_SYSTEM RUNNING PAUSED DONE ERROR CANCELLED)
    end

    test "TaskPhase has the 11 fixed values from §4 (CHECKPOINT not merged into PAUSED)" do
      assert length(TaskPhase.values()) == 11
      assert TaskPhase.checkpoint() == "CHECKPOINT"
      assert TaskPhase.branched() == "BRANCHED"
    end

    test "AdoptionStatus has the 7 lifecycle values from 30 §3.2" do
      assert AdoptionStatus.values() ==
               ~w(TENTATIVE ACCEPTED EDITED_ACCEPTED DISCARDED SUPERSEDED INVALIDATED ARCHIVED)
    end

    test "BehaviorStatus has the 5 values from §8" do
      assert BehaviorStatus.values() == ~w(OPEN WAITING_USER RESOLVED CANCELLED EXPIRED)
    end
  end

  describe "valid?/1" do
    test "rejects unknown values" do
      refute AdoptionStatus.valid?("tentative")
    end

    test "accepts canonical values" do
      assert AdoptionStatus.valid?("TENTATIVE")
    end
  end
end
