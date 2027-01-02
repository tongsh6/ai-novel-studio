defmodule NovelApplication.VerbatimTarget do
  @moduledoc "具体原文稿去向复用现有正文、人物、设定、概况的业务资格，不凭作者原句猜目标。"
  alias NovelApplication.{CharacterProposal, CreativeMaterialBasis, MaterialPage, ProseInput}
  alias NovelCommon.RequestIR
  alias NovelDomain.{ProseCreation, WorkProfile, WorldSetting}
  alias NovelPersistence.CreativeMaterialRepo

  @setting_labels %{
    "world_rule" => "世界规则",
    "style_rule" => "写作风格",
    "constraint" => "创作约束",
    "plot_fact" => "关键剧情事实",
    "foreshadowing" => "伏笔与悬念"
  }

  @doc "Only offer actual business targets, each bound to a distinct operation and version."
  def catalog(request, ordinary_prose, receipts, target, material \\ nil)

  def catalog(
        %RequestIR{supply: %{}, run: run} = request,
        ordinary_prose,
        receipts,
        target,
        material
      ) do
    tools = Enum.map(request.tools, &RequestIR.Tools.name/1)
    material = material || CreativeMaterialBasis.choices(request)

    entries =
      prose(request, ordinary_prose, receipts, target) ++
        if("propose_new_character" in tools, do: characters(run.work_id, material), else: []) ++
        if("propose_world_setting" in tools,
          do:
            settings(
              run.work_id,
              material,
              WorldSetting.categories() -- ~w(world_rule style_rule constraint),
              false
            ),
          else: []
        ) ++
        if("propose_new_world_rule" in tools or "propose_world_rule_replacement" in tools,
          do: settings(run.work_id, material, ["world_rule"], true),
          else: []
        ) ++
        if("propose_style_rule" in tools,
          do: settings(run.work_id, material, ["style_rule"], false),
          else: []
        ) ++
        if("propose_writing_constraint" in tools,
          do: settings(run.work_id, material, ["constraint"], false),
          else: []
        ) ++
        if("propose_work_profile" in tools, do: [profile()], else: [])

    # A short reference always names one precise target within the actual author goal.
    choices =
      for option <- entries,
          key =
            "T" <>
              String.slice(
                MaterialPage.version(
                  {run.work_id, run.session_id, run[:goal], option.type, option.payload,
                   option.materials}
                ),
                0,
                12
              ),
          do: {key, option}

    for {key, [option]} <- Enum.group_by(Enum.uniq(choices), &elem(&1, 0), &elem(&1, 1)),
        into: %{},
        do: {key, option}
  end

  def catalog(_, _, _, _, _), do: %{}

  defp prose(request, ordinary_prose, receipts, target) do
    for route <- ProseInput.literal_target_options(request, ordinary_prose, receipts, target) do
      {required, optional} =
        case route.payload do
          %{"mode" => "create", "target" => %{"kind" => kind} = t} ->
            {_, fields} = List.keyfind(ProseCreation.target_fields(), kind, 0)

            titles =
              Enum.filter(
                fields,
                &(&1 in ~w(chapter_title volume_title) and not Map.has_key?(t, &1))
              )

            {["body" | titles], ProseCreation.optional_target_fields(kind) -- Map.keys(t)}

          %{"mode" => "replace_segments"} ->
            {["items"], []}

          _ ->
            {["body"], []}
        end

      option("prose_fragment", route.payload, route.label, required, optional)
      |> Map.put(:segments, Map.get(route, :segments, []))
    end
  end

  defp characters(work, materials) do
    new =
      option(
        "character_seed",
        %{"profile_for" => "new"},
        "新增人物档案",
        ["name"],
        ~w(role summary aliases)
      )

    targets = CharacterProposal.targets(work, materials)

    revisions =
      for {_, %{old: old, selection: selection}} <- targets do
        # Literal selections still resolve through the separately verified source.
        # Existing alias additions are not offered until each original value can be preserved.
        option(
          "character_seed",
          %{"revision" => selection},
          "修订人物《#{old.name}》",
          [],
          ~w(name role summary)
        )
      end

    first =
      for {ref, %{person: person, material_key: key}} <- targets do
        option(
          "character_seed",
          %{"profile_for" => ref, "name" => person["name"]},
          "为已有身份《#{person["name"]}》补首次小传",
          [],
          ~w(name role summary aliases)
        )
        |> Map.put(:materials, [key])
      end

    [new | revisions ++ first]
  end

  defp settings(work, materials, categories, replacements?) do
    new =
      for category <- Enum.sort(categories),
          do:
            option(
              "world_setting",
              %{"category" => category},
              "新增" <> Map.fetch!(@setting_labels, category),
              ["content"],
              ~w(title tags)
            )

    replacements =
      if replacements? do
        for %{
              basis: %{"kind" => "rules"} = basis,
              selection: %{"observation_ref" => _} = selection,
              data_type: type
            } <-
              unique_materials(materials, "rules"),
            type in [nil, "WORLD_RULE"],
            {:ok, old} <- [CreativeMaterialRepo.world_rule_target(work, basis)] do
          option(
            "world_setting",
            %{"replacement" => selection},
            "完整替换世界规则《#{old.summary}》",
            ["content"],
            []
          )
        end
      else
        []
      end

    new ++ replacements
  end

  defp profile do
    optional = (WorkProfile.keys() -- ["synopsis"]) ++ ["reader_blurb"]
    option("work_profile", %{}, "修改作品概况", [], Enum.sort(optional))
  end

  defp unique_materials(materials, kind) do
    materials
    |> Map.values()
    |> Enum.filter(&(&1.basis["kind"] == kind and is_map_key(&1.selection, "observation_ref")))
    |> Enum.sort_by(& &1.selection["observation_ref"])
    |> Enum.uniq_by(&{&1.basis["ref"], &1.basis["version"]})
  end

  defp option(type, payload, label, required, optional),
    do: %{
      type: type,
      payload: payload,
      label: label,
      required: required,
      optional: optional,
      materials: []
    }
end
