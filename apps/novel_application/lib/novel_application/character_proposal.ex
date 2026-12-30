defmodule NovelApplication.CharacterProposal do
  @moduledoc "另创新人与已有身份补传/修订的独立交付入口，共用人物资料及正式采用机制。"
  alias NovelApplication.{CreativeMaterialBasis, DeliveryRead, QuestionInput}
  alias NovelDomain.CandidateVersion
  alias NovelPersistence.{CreativeMaterialRepo, WorkArchiveRepo, WorkDecisionRepo}
  alias NovelPersistence.Schemas.Character

  @new "propose_new_character"
  @existing "propose_existing_character_profile"
  @common "每次只交一份能让作者单独取舍的稿。只想讨论、查证或整理已有言行时不交提案。只用本书本次提供且仍有效的目标和材料。分清作者已定、书中已写、你的解释和这次新拟的内容，保留限定、否定与留白。用正文作依据先读有关原文。要求逐字保留作者文字时走原文登记。沿指定未采用稿修改时，只有本次实际读全且仍有效的指定版本才会提供 base_delivery_ref，保留原创建意图或已有身份、作者手改及未要求改变的内容；没有可选版本就补读或核原件，不把沿稿请求当成独立新稿。只看稿就交稿。确需作者决定时才请求确认，已有问题或明确决定不要重复询问。交稿不代表已经入书。根据实际回执说明结果，目标或依据失效就重查，结果未知先查原件，不要重复提交或改换对象。"

  def spec(@new, can_confirm) do
    proposal_spec(
      @new,
      can_confirm,
      %{
        "changes" => changes_schema(nil, true)
      },
      ["changes"],
      "为本书另创一个独立人物，交一份可供作者阅读和继续修改的人物资料稿。让作者看得出这个人有什么特点、为什么值得写。作者要看新人物方案，或当前创作委托确有必要提出一个独立人物时使用。已有身份即使没有小传，也用已有人物资料工具。只需要让一个人在正文里出场，可以直接写戏。找不到旧档、同名没分清或修订失败，都不能据此另创新人。有重名或已有身份的可能时，先查人物和有关出处。确定另一个同名人物时，写出能分辨两人的身份或经历。首稿给出姓名或稳定称呼，只写已有依据或这次真正想提议的部分。可以从一个鲜明细节开始，不补满所有资料。看交付原件、拟用姓名和辨认线索。已经交付新人稿，只表示作者有了这份稿，不能说已建立正式人物、合并身份、确认关系或安排出场。若实际已有这个人的身份，核实后沿原人处理。"
    )
  end

  def spec(@existing, can_confirm) do
    proposal_spec(
      @existing,
      can_confirm,
      %{
        "character_ref" => text_schema("选本次读准的已有身份，不能用姓名、原文称呼、材料引用或待定稿件代替。"),
        "changes" => changes_schema(nil, false)
      },
      ~w(character_ref changes),
      "沿用本书已经确认的人物身份，给他补第一份人物资料稿，或交一份对现有长期资料的修改稿。一次只处理这个人。已认准人物，作者想看一版资料，或你在委托中发现值得交付的人物方案时使用。只调整作者说定的事项，按作者决定处理。改正文、改一处言行归属、改变两人关系，各走相应入口。一次受伤、改口或临场反应不自动改写长期人设。先核对人物及当前资料。只有身份、尚无正式档案时，沿用已定身份和姓名，选能指明此人的有效作者取舍作依据。已有正式档案时，即使小传正文为空，也先读全同版资料，核对原值，只交要改的部分。增删别名要核对完整旧名单，改名沿用原人。目标状态或版本不符时重查原对象，不能换人或转为新建。核对回执中的人物、首次补传或修订、实际拟改范围和原件。补传不会另建一个人，改名不会替换身份；已交修改稿不表示旧档、作者取舍或正文已经改变。"
    )
  end

  defp proposal_spec(name, confirm, props, required, description) do
    %{
      name: name,
      schema_version: name <> "/v3",
      description: description <> "\n" <> @common,
      input_schema:
        %{
          "type" => "object",
          "properties" =>
            props
            |> Map.put("used_materials", CreativeMaterialBasis.selection_schema())
            |> Map.put(
              "proposal_note",
              text_schema("仅在有区分价值时填写：哪些沿用已有内容、哪些是本次解释或建议、哪些仍未确定。说明留在稿外，不写入正式人物资料。")
            ),
          "required" => required ++ ["used_materials"],
          "additionalProperties" => false
        }
        |> QuestionInput.with_confirmation(confirm)
    }
  end

  # Actual material and exact draft versions are distinct application targets.
  def supply(spec, request, material, candidates) do
    tool = spec.name
    targets = if tool == @existing, do: targets(request.run.work_id, material || %{}), else: %{}
    bases = draft_bases(tool, candidates, targets)

    direct =
      if tool == @new do
        [%{"properties" => %{"changes" => changes_schema(nil, true)}}]
      else
        for {ref, target} <- targets do
          %{
            "required" => ["character_ref"],
            "properties" => %{
              "character_ref" => %{"enum" => [ref]},
              "changes" => changes_schema(target[:old], false)
            }
          }
          |> require_identity_material(target)
        end
      end

    labels =
      Map.new(targets, fn {ref, target} ->
        {ref,
         if(target[:old], do: "修订 " <> target.old.name, else: "首次补传 " <> target.person["name"])}
      end)

    cond do
      tool == @new and bases == %{} ->
        [spec]

      direct == [] and bases == %{} ->
        []

      true ->
        schema = spec.input_schema
        props = schema["properties"]

        props =
          cond do
            tool == @new ->
              props

            targets == %{} ->
              Map.delete(props, "character_ref")

            true ->
              Map.update!(props, "character_ref", fn field ->
                field
                |> Map.put("enum", Map.keys(targets))
                |> Map.update!("description", &(&1 <> " 可选人物（数据）" <> Jason.encode!(labels)))
              end)
          end

        props = Map.put(props, "changes", common_changes_schema())

        {props, branches} =
          if bases == %{} do
            {props, direct}
          else
            labels =
              Map.new(bases, fn {version, base} ->
                {version,
                 base.original["title"] <>
                   " · " <> base.choice.label <> " · " <> base.original["artifact_id"]}
              end)

            base_field = %{
              "type" => "string",
              "enum" => Map.keys(bases),
              "description" =>
                "只选作者要沿用的已读完整未采用稿版本，保留原目标、手改及未涉及内容。只参考不填；不再另选人物。可选版本（数据）" <> Jason.encode!(labels)
            }

            draft_branches =
              for {version, base} <- bases do
                %{
                  "required" => ["base_delivery_ref"],
                  "not" => %{"required" => ["character_ref"]},
                  "properties" => %{
                    "base_delivery_ref" => %{"enum" => [version]},
                    "changes" => changes_schema(base.values, false)
                  }
                }
                |> require_identity_material(base.target)
              end

            {Map.put(props, "base_delivery_ref", base_field),
             Enum.map(direct, &Map.put(&1, "not", %{"required" => ["base_delivery_ref"]})) ++
               draft_branches}
          end

        [
          %{
            spec
            | input_schema:
                schema
                |> Map.put("properties", props)
                |> Map.put("required", schema["required"] -- ["character_ref"])
                |> Map.put("anyOf", branches)
          }
        ]
    end
  end

  defp require_identity_material(branch, %{person: _}),
    do: put_in(branch, ["properties", "used_materials"], %{"minItems" => 1})

  defp require_identity_material(branch, _), do: branch

  defp draft_bases(tool, candidates, targets) do
    for {version, base} <- candidates,
        intent = CandidateVersion.character_intent(base.original),
        {:ok, target} <- [draft_target(tool, intent, targets, base.original)],
        into: %{} do
      payload = base.selected["payload"]
      original_values = if target[:old], do: Character.profile_values(target.old), else: %{}

      values =
        original_values
        |> Map.merge(Map.take(payload, Character.profile_keys()))
        |> Map.new(fn {key, value} -> {String.to_existing_atom(key), value} end)

      {version, Map.merge(base, %{target: target, intent: intent, values: values})}
    end
  end

  defp draft_target(@new, {:new, _}, _, _), do: {:ok, %{}}

  defp draft_target(@existing, {:existing, id, :first_profile}, targets, _) do
    case targets["character:" <> id] do
      %{person: _} = target -> {:ok, target}
      _ -> :error
    end
  end

  defp draft_target(@existing, {:existing, id, version}, targets, _) do
    case targets["character:" <> id] do
      %{old: _, basis: %{"version" => ^version}} = target -> {:ok, target}
      _ -> :error
    end
  end

  defp draft_target(_, _, _, _), do: :error

  @doc "业务目标资格由真实完整资料或有效作者取舍建立；普通提案和作者原文稿共用。"
  def targets(work, material) do
    formal =
      for {_,
           %{
             basis: %{"kind" => "character", "ref" => ref} = basis,
             selection: %{"observation_ref" => _} = selection
           }} <- Enum.sort(material),
          {:ok, old} <- [CreativeMaterialRepo.character_target(work, basis)],
          into: %{},
          do: {ref, %{old: old, basis: basis, selection: selection}}

    decisions =
      for {key, %{basis: %{"kind" => kind}, subject_ref: "character:" <> _}} = item <-
            Enum.sort(material),
          kind == NovelDomain.WorkDecision.facet(),
          do: {key, elem(item, 1)}

    people =
      WorkDecisionRepo.profile_sources(work, Enum.map(decisions, fn {_, item} -> item.basis end))

    Enum.reduce(people, formal, fn {ref, person}, acc ->
      if WorkArchiveRepo.characters(work, NovelDomain.WorkDecisionSubject.character_id(ref)) == [] do
        key =
          Enum.find_value(decisions, fn {key, item} ->
            if item.subject_ref == ref and :ok == CreativeMaterialRepo.verify(work, [item.basis]),
              do: key
          end)

        if key, do: Map.put(acc, ref, %{person: person, material_key: key}), else: acc
      else
        acc
      end
    end)
  end

  @doc "回执来自实际稿件目标与变化字段，不把交付当作已写入。"
  def receipt_text(payload, title) do
    intent =
      case payload do
        %{"mode" => "revise", "revision" => %{"basis" => %{"ref" => ref}}} -> "修订已有角色 #{ref}"
        %{"profile_for" => %{"ref" => ref}} -> "为已有身份 #{ref} 首次补传"
        %{"revision_of" => %{"artifact_ref" => ref}} -> "沿未采用人物稿 #{ref} 修订，未建立正式身份"
        _ -> "另创新人物方案，未建立正式身份"
      end

    fields =
      payload |> Map.take(Character.profile_keys()) |> Map.keys() |> Enum.sort() |> Enum.join("、")

    "「#{title}」#{intent}；拟变更字段：#{fields}。已交稿，尚未写入作品，未登记确认题。只需看稿就停在交付；确需决定时沿实际原件办理。具体旧值与新值按 read_delivery 回读。"
  end

  defp text_schema(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  defp common_changes_schema do
    %{
      "type" => "object",
      "minProperties" => 1,
      "description" => "只交这次要提出或修改的人物资料；未提及的保持不变。"
    }
  end

  defp changes_schema(old, new?) do
    fields = %{
      "name" => text_schema("姓名或稳定称呼；只在需要改名时改已有姓名。"),
      "role" => nullable("role", text_schema("人物的身份、职业或长期职责。"), old),
      "narrative_role" =>
        nullable("narrative_role", %{"enum" => NovelFoundation.Enums.NarrativeRole.values()}, old),
      "summary" => nullable("summary", text_schema("拟定的小传全文；沿旧文修改先读全，保留未涉及文字和手改。"), old),
      "aliases" => alias_schema(old)
    }

    common_changes_schema()
    |> Map.merge(%{
      "properties" => fields,
      "required" => if(new?, do: ["name"], else: []),
      "additionalProperties" => false
    })
  end

  defp nullable(key, schema, old) do
    if old && not is_nil(Character.profile_values(old)[key]) do
      case schema do
        %{"enum" => values} ->
          %{schema | "enum" => values ++ [nil]}

        %{"type" => "string"} ->
          schema
          |> Map.put("type", ["string", "null"])
          |> Map.update!("description", &(&1 <> " 只有作者明确要求清除才填 null。"))
      end
    else
      schema
    end
  end

  defp alias_schema(old) do
    items = %{
      "type" => "array",
      "minItems" => 1,
      "uniqueItems" => true,
      "items" => %{"type" => "string", "minLength" => 1}
    }

    add = %{"add" => Map.put(items, "description", "只填本次增加的长期别名，未提及的保留。")}
    old_aliases = if old, do: Character.profile_values(old)["aliases"], else: []

    props =
      if old_aliases == [],
        do: add,
        else:
          Map.merge(add, %{
            "remove" => put_in(items, ["items", "enum"], old_aliases),
            "clear" => %{"enum" => [true], "description" => "作者明确要求清除全部长期别名才用，不与增删并用。"}
          })

    %{
      "type" => "object",
      "minProperties" => 1,
      "properties" => props,
      "additionalProperties" => false
    }
    |> then(fn schema ->
      if old_aliases == [],
        do: schema,
        else:
          Map.put(schema, "not", %{
            "required" => ["clear"],
            "anyOf" => [%{"required" => ["add"]}, %{"required" => ["remove"]}]
          })
    end)
  end

  def prepare(tool, args, materials, context) when is_map(args) do
    {note, fields} = Map.pop(args, "proposal_note")

    with true <-
           not Map.has_key?(args, "proposal_note") or
             (is_binary(note) and String.trim(note) != ""),
         {:ok, payload} <- prepare_profile(tool, fields, materials, context) do
      {:ok, if(note, do: Map.put(payload, "proposal_note", note), else: payload)}
    else
      {:error, _, _} = error -> error
      _ -> invalid()
    end
  end

  defp prepare_profile(@new, %{"changes" => changes} = args, materials, _)
       when map_size(args) == 1 do
    with {:ok, %{"name" => _} = patch} <- patch(changes, nil) do
      {:ok, patch |> Map.put("mode", "create") |> Map.put("material_basis", materials)}
    else
      _ -> invalid()
    end
  end

  defp prepare_profile(
         @existing,
         %{"character_ref" => ref, "changes" => changes} = args,
         materials,
         context
       )
       when map_size(args) == 2 and is_binary(ref) do
    request = context[:actual_request]
    choices = if request, do: CreativeMaterialBasis.choices(request), else: %{}

    case Map.get(targets(context.work_id, choices), ref) do
      %{old: old, basis: basis} ->
        with {:ok, patch} <- patch(changes, old),
             {:ok, payload} <- revision(old, basis, patch) do
          {:ok, Map.put(payload, "material_basis", materials)}
        else
          {:error, _, _} = error -> error
          _ -> invalid()
        end

      %{person: _} ->
        with {:ok, patch} <- patch(changes, nil),
             {:ok, person} <- first_profile(context.work_id, materials, ref) do
          {:ok,
           patch
           |> Map.put_new("name", person["name"])
           |> Map.put("mode", "create")
           |> Map.put("profile_for", person)
           |> Map.put("material_basis", materials)}
        else
          {:error, _, _} = error -> error
          _ -> identity_error()
        end

      _ ->
        revision_error()
    end
  end

  defp prepare_profile(
         tool,
         %{"base_delivery_ref" => short, "changes" => changes} = args,
         materials,
         context
       )
       when map_size(args) == 2 and is_binary(short) do
    request = context[:actual_request]
    choices = if request, do: CreativeMaterialBasis.choices(request), else: %{}
    targets = if tool == @existing, do: targets(context.work_id, choices), else: %{}

    with %{
           original: original,
           selected: selected,
           choice: choice,
           intent: intent,
           target: target,
           values: values,
           observation_refs: refs
         } <-
           Map.get(
             draft_bases(
               tool,
               DeliveryRead.complete_structured_bases(request, "character_seed"),
               targets
             ),
             short
           ),
         {:ok, patch} <- patch(changes, values),
         prior = Map.take(selected["payload"], Character.profile_keys()),
         merged = Map.merge(prior, patch),
         true <- merged != prior || {:error, :character_revision_unchanged, "本次修改没有改变指定稿件。"},
         {:ok, payload} <- draft_payload(intent, target, merged, materials, context),
         previous when is_list(previous) <- selected["payload"]["material_basis"],
         inherited =
           CreativeMaterialBasis.revision(
             previous,
             original["source_session_id"],
             materials,
             WorkDecisionRepo.withdrawn_dependencies(context.work_id, selected["payload"])
           ),
         :ok <- CreativeMaterialRepo.verify(context.work_id, inherited) do
      revision = %{
        "artifact_ref" => "artifact:" <> original["artifact_id"],
        "original_hash" =>
          CandidateVersion.structured_hash(
            original["artifact_id"],
            original["payload"],
            %{"kind" => "original"},
            nil
          ),
        "base_hash" => choice.hash,
        "edit_source" => choice.source,
        "source_session_id" => original["source_session_id"],
        "source_turn_ref" => original["source_turn_ref"],
        "source_tool_result_ref" => original["source_tool_result_ref"],
        "observation_refs" => refs
      }

      revision =
        case intent do
          {:new, root} -> Map.put(revision, "creation_intent_ref", root)
          _ -> revision
        end

      {:ok, payload |> Map.put("revision_of", revision) |> Map.put("material_basis", inherited)}
    else
      {:error, _, _} = error ->
        error

      {:error, reason} ->
        {:error, :creative_material_stale, CreativeMaterialBasis.error_message(reason)}

      _ ->
        {:error, :candidate_revision_unavailable, "指定人物稿的完整版本、原身份或当前依据未成立。请核原稿及正式资料，不另创新人。"}
    end
  end

  defp prepare_profile(_, _, _, _), do: invalid()

  defp draft_payload({:new, _}, _, merged, _, _), do: {:ok, Map.put(merged, "mode", "create")}

  defp draft_payload({:existing, id, :first_profile}, _, merged, materials, context) do
    with {:ok, person} <- first_profile(context.work_id, materials, "character:" <> id) do
      {:ok, merged |> Map.put("profile_for", person) |> Map.put("mode", "create")}
    end
  end

  defp draft_payload({:existing, _, _}, %{old: old, basis: basis}, merged, _, _),
    do: revision(old, basis, merged)

  # 26 already supplies an explicit target verified by the original-author selection
  # contract. Its internal route is not an alternative model-facing tool.
  def prepare_verbatim(args, materials, context) do
    with true <- Map.keys(args) -- (Character.profile_keys() ++ ~w(revision profile_for)) == [],
         {:ok, patch} <- Character.profile_patch(Map.take(args, Character.profile_keys())),
         true <- map_size(patch) > 0,
         {:ok, payload} <- verbatim_target(args, patch, materials, context) do
      {:ok, Map.put(payload, "material_basis", materials)}
    else
      {:error, _, _} = error -> error
      _ -> invalid()
    end
  end

  defp verbatim_target(%{"revision" => choice} = args, patch, _, context) do
    with false <- Map.has_key?(args, "profile_for"),
         {:ok, [basis]} <-
           CreativeMaterialBasis.bind(context.work_id, context[:actual_request], [choice]),
         {:ok, old} <- CreativeMaterialRepo.character_target(context.work_id, basis) do
      revision(old, basis, patch)
    else
      _ -> revision_error()
    end
  end

  defp verbatim_target(%{"profile_for" => "new"}, %{"name" => _} = patch, _, _),
    do: {:ok, Map.put(patch, "mode", "create")}

  defp verbatim_target(%{"profile_for" => ref}, %{"name" => _} = patch, materials, context) do
    with {:ok, person} <- first_profile(context.work_id, materials, ref) do
      {:ok, Map.merge(patch, %{"mode" => "create", "profile_for" => person})}
    end
  end

  defp verbatim_target(_, _, _, _), do: invalid()

  defp revision(old, basis, patch) do
    before = Map.take(Character.profile_values(old), Map.keys(patch))

    if before == patch do
      {:error, :character_revision_unchanged, "人物档案已是该内容，无需修改。"}
    else
      {:ok,
       Map.merge(patch, %{
         "mode" => "revise",
         "revision" => %{"basis" => basis, "before" => before, "target_name" => old.name}
       })}
    end
  end

  defp first_profile(work, materials, ref) do
    with {:ok, person} <- Map.fetch(WorkDecisionRepo.profile_sources(work, materials), ref),
         [] <- WorkArchiveRepo.characters(work, NovelDomain.WorkDecisionSubject.character_id(ref)) do
      {:ok, person}
    else
      _ -> identity_error()
    end
  end

  defp patch(changes, old) when is_map(changes) and map_size(changes) > 0 do
    values = if old, do: Character.profile_values(old), else: %{}
    {aliases, fields} = Map.pop(changes, "aliases")

    with true <-
           Enum.all?(fields, fn
             {key, nil} -> key in ~w(role narrative_role summary) and not is_nil(values[key])
             {_, value} -> is_binary(value) and String.trim(value) != ""
           end),
         {:ok, fields} <- Character.profile_patch(fields),
         {:ok, fields} <-
           alias_patch(fields, Map.has_key?(changes, "aliases"), aliases, values["aliases"] || []) do
      {:ok, fields}
    else
      _ -> invalid()
    end
  end

  defp patch(_, _), do: invalid()
  defp alias_patch(fields, false, _, _), do: {:ok, fields}

  defp alias_patch(fields, true, %{"clear" => true} = aliases, old)
       when map_size(aliases) == 1 and old != [],
       do: {:ok, Map.put(fields, "aliases", [])}

  defp alias_patch(fields, true, aliases, old) when is_map(aliases) and map_size(aliases) > 0 do
    add = Map.get(aliases, "add", [])
    remove = Map.get(aliases, "remove", [])

    with true <- Map.keys(aliases) -- ~w(add remove) == [],
         true <- valid_aliases?(add, Map.has_key?(aliases, "add")),
         true <- valid_aliases?(remove, Map.has_key?(aliases, "remove")),
         true <- remove -- old == [],
         true <- Enum.all?(add, &(&1 not in remove)) do
      {:ok, Map.put(fields, "aliases", Enum.uniq((old -- remove) ++ add))}
    else
      _ -> invalid()
    end
  end

  defp alias_patch(_, _, _, _), do: invalid()

  defp valid_aliases?(list, present) when is_list(list),
    do:
      (not present or list != []) and
        Enum.all?(list, &(is_binary(&1) and String.trim(&1) == &1 and &1 != "")) and
        Enum.uniq(list) == list

  defp valid_aliases?(_, _), do: false

  defp invalid, do: {:error, :invalid_character_fields, "人物提案字段不符合当前契约；仅提交实际允许的变更。"}

  defp identity_error,
    do:
      {:error, :character_identity_required,
       "首次补传须选本次有效且指向该人的作者取舍；若缺少依据，再读 read_author_decisions，不另建人物。"}

  defp revision_error,
    do: {:error, :character_revision_source_required, "请认准同一人物并读取完整当前资料，或核实尚无小传身份的有效取舍，不改换目标。"}
end
