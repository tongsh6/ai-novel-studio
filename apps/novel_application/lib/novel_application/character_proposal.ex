defmodule NovelApplication.CharacterProposal do
  @moduledoc "区分新人物、给已知人物补第一份小传、修订已有小传。目标来自这次真正读过的资料。"
  alias NovelApplication.{CreativeMaterialBasis, QuestionInput}
  alias NovelPersistence.{CreativeMaterialRepo, WorkDecisionRepo}
  alias NovelPersistence.Schemas.Character

  def spec(can_confirm) do
    %{
      name: "propose_character",
      schema_version: "propose_character/v4",
      description:
        "交付人物资料。确认意图按本次实际 request_confirmation 参数声明填写。多份需要逐项确认时先交付，再使用之后实际提供的问答参数。作者仅在主对话表达明确决定或回答当前问题，不需要另行操作。给已有设定的人物首次拟小传时，profile_for 填实际已供应取舍的 subject.ref，在 used_materials 选对应决定的材料短引用。本轮刚记住的决定可直接选，缺少材料时用 read_author_decisions。另创新人时 profile_for 填 new。首次小传和新人均提供 name。修改必须先 read_character_profile 读取完整目标，revision 选择实际 observation_ref 与 character:source_ref，只提交作者要求改变的字段。未提供的字段保持不变；role、summary、narrative_role 的 null 或 aliases 的空数组明确清除对应字段。不能仅凭同名更新、目标不明先查证或问作者；故事中的时间演化不是全局身份修订。逐字登记使用 propose_verbatim_content。依据正文提炼须读取实际原文，摘要、未写入的交付稿不授予正式正文依据。used_materials 只填本次实际采用的材料短引用。",
      input_schema:
        %{
          "type" => "object",
          "properties" => %{
            "profile_for" => %{
              "type" => "string",
              "description" =>
                "首次小传选所采用取舍中的 subject.ref（character:编号，不是材料短引用或决定编号），独立新人填 new。只在尚无小传时使用。"
            },
            "revision" =>
              CreativeMaterialBasis.target_schema("实际 read_character_profile 观察供应的 character:ref"),
            "name" => %{"type" => "string"},
            "used_materials" => CreativeMaterialBasis.selection_schema(),
            "role" => %{"type" => ["string", "null"]},
            "narrative_role" => %{
              "enum" => NovelFoundation.Enums.NarrativeRole.values() ++ [nil]
            },
            "summary" => %{"type" => ["string", "null"]},
            "aliases" => %{"type" => "array", "items" => %{"type" => "string"}}
          },
          "required" => ["used_materials"],
          "additionalProperties" => false
        }
        |> QuestionInput.with_confirmation(can_confirm)
    }
  end

  def prepare(args, materials, context) do
    with true <- Map.keys(args) -- (Character.profile_keys() ++ ~w(revision profile_for)) == [],
         {:ok, patch} <- Character.profile_patch(Map.take(args, Character.profile_keys())),
         true <- map_size(patch) > 0,
         {:ok, payload} <- target(args, patch, materials, context) do
      {:ok, Map.put(payload, "material_basis", materials)}
    else
      {:error, _, _} = error -> error
      _ -> {:error, :invalid_character_fields, "人物提案字段不符合当前契约，请明确新建或真实来源修订。"}
    end
  end

  defp target(%{"revision" => choice} = args, patch, _, context) do
    with false <- Map.has_key?(args, "profile_for"),
         {:ok, [basis]} <-
           CreativeMaterialBasis.bind(context.work_id, context[:actual_request], [choice]),
         {:ok, old} <- CreativeMaterialRepo.character_target(context.work_id, basis) do
      before = Map.take(Character.profile_values(old), Map.keys(patch))

      if before == patch do
        {:error, :character_revision_unchanged, "人物档案已是该内容，无需修改。"}
      else
        revision = %{"basis" => basis, "before" => before, "target_name" => old.name}
        {:ok, Map.merge(patch, %{"mode" => "revise", "revision" => revision})}
      end
    else
      _ ->
        {:error, :character_revision_source_required, "请先读取已有小传，revision 选实际人物观察和人物编号，只提交要改的字段。"}
    end
  end

  defp target(args, %{"name" => _} = patch, materials, context) do
    payload = Map.put(patch, "mode", "create")

    case first_profile(context.work_id, materials, args["profile_for"]) do
      :new ->
        {:ok, payload}

      {:ok, person} ->
        {:ok, Map.put(payload, "profile_for", person)}

      :missing ->
        {:error, :character_identity_required,
         "请用已供应取舍的 subject.ref 填 profile_for，在 used_materials 选该决定的材料短引用；若缺少依据再读 decisions。确实另创新人才填 new。"}

      :exists ->
        {:error, :character_revision_source_required,
         "该人物已有小传。请用 read_character_profile 核实当前档案，用 revision 选择原人物。"}
    end
  end

  defp target(_, _, _, _), do: {:error, :character_name_required, "新建人物必须有名称。已有角色请绑定实际人物来源。"}

  defp first_profile(_, _, "new"), do: :new

  defp first_profile(work, materials, selected) do
    people = WorkDecisionRepo.profile_sources(work, materials)

    case Map.fetch(people, selected) do
      :error when is_nil(selected) and map_size(people) == 0 ->
        :new

      :error ->
        :missing

      {:ok, person} ->
        id = NovelDomain.WorkDecisionSubject.character_id(selected)

        if NovelPersistence.WorkArchiveRepo.characters(work, id) == [],
          do: {:ok, person},
          else: :exists
    end
  end
end
