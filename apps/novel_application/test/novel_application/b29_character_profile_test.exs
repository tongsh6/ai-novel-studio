defmodule NovelApplication.B29CharacterProfileTest do
  use ExUnit.Case, async: true

  alias NovelApplication.{CapabilityRegistry, CharacterProfile}
  alias NovelFoundation.Enums.NarrativeRole

  @shen_ref "character:11111111-1111-1111-1111-111111111111"
  @gu_ref "character:22222222-2222-2222-2222-222222222222"
  @shen2_ref "character:33333333-3333-3333-3333-333333333333"

  defp target(ref, name, aliases, role, summary \\ "角色摘要") do
    %{
      character_ref: ref,
      name: name,
      aliases: aliases,
      role: "身份",
      summary: summary,
      narrative_role: role,
      status: "ACCEPTED",
      updated_at: "2026-10-24T22:24:08Z",
      base_fingerprint: "fp-#{ref}"
    }
  end

  defp roster do
    [
      target(@shen_ref, "沈砚", ["老沈"], "ENSEMBLE_POV"),
      target(@gu_ref, "顾青", [], "PROTAGONIST"),
      target(@shen2_ref, "沈砚", ["小沈"], "MINOR")
    ]
  end

  test "能力注册：revise_character_profile 与 design/evolution 严格区分" do
    entry = CapabilityRegistry.get("revise_character_profile")

    assert entry
    assert entry.provider_dependency == :none
    assert entry.write_scopes == ["character_dossier"]
    assert entry.status == :active
    assert entry.effect_summary =~ "修订既有角色主档案字段"
    assert entry.effect_summary =~ "不新建角色"
    assert entry.effect_summary =~ "不写正文"
    assert entry.effect_summary =~ "不冒充角色演化记忆"
    assert "revise_character_profile" in CapabilityRegistry.list()

    refute entry == CapabilityRegistry.get("character_design")
    refute entry == CapabilityRegistry.get("character_evolution")
  end

  test "结构化身份意图校验：枚举、显式布尔值和排他组合" do
    for role <- NarrativeRole.values() do
      assert :ok = CharacterProfile.validate_role_intent(role, false)
    end

    assert :ok = CharacterProfile.validate_role_intent("PROTAGONIST", true)

    for {role, exclusive} <- [
          {nil, false},
          {"VILLAIN", false},
          {"PROTAGONIST", nil},
          {"PROTAGONIST", "true"},
          {"SUPPORTING", true}
        ] do
      assert {:error, :invalid_character_role} =
               CharacterProfile.validate_role_intent(role, exclusive)
    end
  end

  test "候选 payload：目标旧→新 + 唯一主角时其它角色变化供裁决（不默认应用）" do
    shen = target(@shen_ref, "沈砚", ["老沈"], "ENSEMBLE_POV")

    assert {:ok, payload} =
             CharacterProfile.build_candidate(
               shen,
               "PROTAGONIST",
               true,
               roster()
             )

    assert payload.object_kind == "character_profile_revision"
    assert payload.character_ref == @shen_ref
    assert payload.character_name == "沈砚"
    assert payload.base_fingerprint == "fp-#{@shen_ref}"
    assert payload.effects == ["character_field_update"]

    assert payload.changes == [
             %{field: "narrative_role", old: "ENSEMBLE_POV", new: "PROTAGONIST"}
           ]

    assert payload.adoption_effect == %{
             mode: "character_field_update",
             character_ref: @shen_ref
           }

    # 采纳 payload 首闭环只改目标；既有另一个 PROTAGONIST（顾青）只作建议展示
    assert payload.other_character_changes == []

    assert [%{character_ref: @gu_ref, character_name: "顾青"}] =
             payload.suggested_other_character_changes

    assert :ok = CharacterProfile.validate_changes(payload)

    # 普通指定（非唯一）不生成其它角色变化建议
    {:ok, normal} = CharacterProfile.build_candidate(shen, "PROTAGONIST", false, roster())
    assert normal.other_character_changes == []
    assert normal.suggested_other_character_changes == []

    # 白名单/枚举校验
    assert {:error, :unsupported_field} =
             CharacterProfile.validate_changes(%{changes: [%{field: "aliases", new: "x"}]})

    assert {:error, :invalid_character_role} =
             CharacterProfile.validate_changes(%{
               changes: [%{field: "narrative_role", old: "MINOR", new: "VILLAIN"}],
               effects: ["character_field_update"]
             })

    assert {:error, :invalid_character_role} =
             CharacterProfile.build_candidate(shen, "VILLAIN", false, roster())
  end

  # B48 CP1（C04=A）：old==new 不产生候选；合法无变化出口用普通说明，保留真实检查事实。
  test "B48 no-op：old==new 返回 no_change 事实，不生成候选变化" do
    protagonist = target(@gu_ref, "顾青", [], "PROTAGONIST")

    assert {:no_change,
            %{character_ref: @gu_ref, old_role: "PROTAGONIST", desired_role: "PROTAGONIST"}} =
             CharacterProfile.build_candidate(
               protagonist,
               "PROTAGONIST",
               false,
               roster()
             )

    # 真实修订仍走候选链（不得被 no-op 守卫误伤）
    ensemble = target(@shen_ref, "沈砚", ["老沈"], "ENSEMBLE_POV")

    assert {:ok, %{changes: [%{old: "ENSEMBLE_POV", new: "PROTAGONIST"}]}} =
             CharacterProfile.build_candidate(
               ensemble,
               "PROTAGONIST",
               false,
               roster()
             )
  end
end
