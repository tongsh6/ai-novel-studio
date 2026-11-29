defmodule NovelDomain.TentativeArtifactSetTest do
  use ExUnit.Case, async: true

  alias NovelDomain.TentativeArtifactSet

  defp set(artifact_type, items) do
    %TentativeArtifactSet{
      artifact_set_id: "as_1",
      artifact_type: artifact_type,
      items: items,
      source_turn_ref: "turn_1",
      source_tool_result_ref: "tr_1"
    }
  end

  defp item(id, title), do: %{item_id: id, title: title, body: "档案#{id}", rationale: nil}

  test "新候选默认使用 canonical 初态，旧枚举不进入领域消费" do
    artifact = set(:character_seed, [item("i1", "沈砚")])
    assert artifact.adoption_status == NovelDomain.AdoptionStatus.initial()
    assert NovelFoundation.Enums.AdoptionStatus.valid?(artifact.adoption_status)
    assert TentativeArtifactSet.tentative?(artifact)
    refute TentativeArtifactSet.tentative?(%{artifact | adoption_status: :tentative})
    refute TentativeArtifactSet.tentative?(%{artifact | adoption_status: "ACCEPTED"})
  end
end
