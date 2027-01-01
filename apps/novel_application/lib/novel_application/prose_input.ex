defmodule NovelApplication.ProseInput do
  @moduledoc """
  正文工具的原生输入契约。只按本次请求实际获得的依据声明操作和位置，
  执行时复核同一份声明。作品当前状态和具体写入范围仍由正文用例核定。
  """
  alias NovelApplication.{
    ArchiveReadBasis,
    CreativeMaterialBasis,
    MaterialSource,
    StructureMaterial
  }

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.ProseCreation

  @common_required ~w(mode used_materials)
  @mode_fields [
    {"create", ~w(target body), ["working_design_ref"]},
    {"append", ~w(chapter_id base_hash body), ["working_design_ref"]},
    {"replace_scope", ~w(chapter_id base_hash), ~w(body scene_replacements working_design_ref)},
    {"replace_segments", ~w(chapter_id base_hash items), []},
    {"format_only", ~w(chapter_id base_hash line_break_changes), []},
    {"revise_candidate_segments", ~w(candidate_ref candidate_base_hash items), []},
    {"replace_candidate", ~w(candidate_ref candidate_base_hash body), []},
    {"retitle_candidate", ~w(candidate_ref candidate_base_hash chapter_title), []}
  ]

  @reuse {"reuse_draft", ["draft_ref"], []}
  @draft_modes ~w(create append replace_scope revise_candidate_segments replace_candidate)
  @selection_mode "replace_selection"
  @selection_fields @common_required ++ ~w(body)
  @delivery_required ~w(purpose request_confirmation)
  @delivery_fields @delivery_required ++ ~w(after_answer)
  @delivery_help "交稿填 purpose=deliver。交给作者看或接着修改，填 request_confirmation=false，省略 after_answer。需要当场决定是否写入作品才填 true 并指定 after_answer，应用随稿等待，无需另行发题。已有正文确认题时，只有修订作者当前所指的这份稿件才可用新确认题替换原题。"
  @revision_basis "used_materials 只引实际采用的有效文学材料。修订底稿由应用记录，交付稿和交付回执不能当正式材料。原稿取舍有变时，用 read_author_decisions 核对当前决定，再引用本稿实际使用的依据，不沿用失效取舍。"
  defp delivery_help(true), do: @delivery_help

  defp delivery_help(false),
    do: "已有待答问题。可交稿供读，填 purpose=deliver、request_confirmation=false，不再发起等待。"

  def spec(review \\ nil, can_confirm \\ true)

  def spec(%{"selection" => selection}, can_confirm) when is_map(selection) do
    %{
      name: "propose_prose",
      schema_version: "propose_prose/selection-v4",
      description:
        "底稿、版本和选段已由作者操作确定。选段内容字段为 #{Enum.join(@selection_fields, "、")}。body 写所有 selected_text 合起来的替换文字，包含所需换行。应用原样保留选区外文字并生成修订稿。" <>
          @revision_basis,
      input_schema:
        object(
          %{
            "mode" => %{"type" => "string", "enum" => [@selection_mode]},
            "body" => %{"type" => "string", "description" => "选段的新文字。不重复选段外的原文。"},
            "used_materials" => CreativeMaterialBasis.selection_schema()
          },
          @selection_fields
        )
        |> delivery_schema(can_confirm)
    }
  end

  def spec(_, can_confirm), do: proposal(@mode_fields, target_fields(), can_confirm)

  defp target_fields,
    do: ProseCreation.target_fields() ++ [{"chapter_seq", ~w(chapter_seq chapter_title)}]

  @doc "工具权限已经限定，按窗口进一步收窄。没有可执行操作时不提供普通交稿。"
  def supply(
        request,
        receipts,
        can_confirm \\ true,
        drafts \\ [],
        target \\ nil,
        review \\ nil,
        delivered_refs \\ []
      )

  def supply(_, _, _, _, %{"stale" => true}, _, _), do: []

  def supply(request, receipts, can_confirm, drafts, target, review, delivered_refs) do
    selected = selected_chapter(target)
    {kinds, chapters} = position_basis(request, receipts, selected)
    prospective = if is_map(target), do: target["chapter_target"]

    kinds =
      if is_map(prospective),
        do: Enum.filter(kinds, &(&1 in [prospective["kind"], "chapter_seq"])),
        else: kinds

    context = %{
      material_reference: review,
      actual_request: request,
      work_id: request.run[:work_id],
      session_id: request.run[:session_id]
    }

    targets =
      if NovelApplication.DraftDiscussion.check_base(context, %{"mode" => "create"}) == :ok,
        do: Enum.filter(target_fields(), fn {kind, _} -> kind in kinds end),
        else: []

    observations =
      request
      |> Observation.current_turn_observations()
      |> Enum.reject(&(&1.content["artifact_ref"] in delivered_refs))

    edits = revision_options(observations, selected, review)

    edits =
      if is_map(prospective),
        do:
          Enum.filter(
            edits,
            &(&1.mode in ~w(revise_candidate_segments replace_candidate retitle_candidate))
          ),
        else: edits

    modes =
      Enum.filter(@mode_fields, fn
        {"create", _, _} -> targets != []
        {mode, _, _} -> Enum.any?(edits, &(&1.mode == mode))
      end)

    if modes == [] and drafts == [] do
      []
    else
      options = edits ++ Enum.map(drafts, &option("reuse_draft", %{"draft_ref" => enum([&1])}))

      [
        proposal(modes, targets, can_confirm, drafts)
        |> restrict_options(options)
        |> restrict_creation_targets(chapters, receipts, request.run[:session_id])
        |> offer_working_designs(request, target)
      ]
    end
  end

  defp offer_working_designs(
         %{input_schema: %{"properties" => %{"working_design_ref" => field}}} = spec,
         request,
         target
       ) do
    case NovelApplication.ChapterWorkBasis.available_refs(request, target) do
      [] ->
        spec
        |> update_in([:input_schema, "properties"], &Map.delete(&1, "working_design_ref"))
        |> update_in([:input_schema, "anyOf"], fn variants ->
          Enum.map(
            variants,
            &update_in(&1, ["properties"], fn props -> Map.delete(props, "working_design_ref") end)
          )
        end)

      refs ->
        put_in(
          spec,
          [:input_schema, "properties", "working_design_ref"],
          Map.put(field, "enum", Enum.sort(refs))
        )
    end
  end

  defp offer_working_designs(spec, _, _), do: spec

  # Only positions that require an actual prior read/receipt are enumeration
  # bound. Explicit chapter ordinals remain application-resolved selectors.
  defp restrict_creation_targets(
         %{input_schema: %{"properties" => %{"target" => _}}} = spec,
         chapters,
         receipts,
         session
       ) do
    chapters = Enum.uniq_by(chapters, &{&1["chapter_id"], &1["base_hash"]})

    slots =
      for r <- receipts,
          r.source_session_id == session,
          r.content["artifact_type"] == "structure",
          %{"slot_ref" => slot} <- r.content["reserved_chapters"] || [],
          do: slot

    update_in(spec.input_schema["properties"]["target"]["anyOf"], fn variants ->
      Enum.flat_map(variants, fn variant ->
        [kind] = variant["properties"]["kind"]["enum"]

        case kind do
          "empty_chapter" ->
            for %{"reachable" => true, "scene_positions" => [], "owner_path" => [_ | _]} = ch <-
                  chapters,
                do: bind_chapter_target(variant, ch)

          "existing_scene" ->
            for %{"reachable" => true, "empty_scene_refs" => [_ | _] = refs} = ch <- chapters do
              variant
              |> bind_chapter_target(ch)
              |> put_in(["properties", "scene_ref"], enum(refs))
            end

          "reserved_chapter" ->
            if slots == [],
              do: [],
              else: [put_in(variant, ["properties", "slot_ref"], enum(slots))]

          _ ->
            [variant]
        end
      end)
    end)
  end

  defp restrict_creation_targets(spec, _, _, _), do: spec

  defp bind_chapter_target(variant, ch) do
    variant
    |> put_in(["properties", "chapter_ref"], enum(["chapter:" <> ch["chapter_id"]]))
    |> put_in(["properties", "base_hash"], enum([ch["base_hash"]]))
  end

  @doc "Concrete business destinations for author-original prose, using the ordinary actual routes."
  def literal_target_options(request, [%{input_schema: schema}], receipts, target) do
    selected = selected_chapter(target)
    visible = Observation.usable_observations(request)
    chapters = chapter_bases(visible, selected)
    pages = if selected, do: %{}, else: ArchiveReadBasis.complete_pages(visible, "structure")
    prospective = if is_map(target), do: target["chapter_target"]

    creation =
      cond do
        is_map(prospective) ->
          [%{target: prospective, label: target["position_label"]}]

        true ->
          positions = StructureMaterial.prose_target_options(pages, chapters)

          # A partial root read cannot prove there are no detached objects.
          positions =
            Enum.reject(positions, fn
              %{target: %{"kind" => "opening"}} ->
                not match?([%{"data" => %{"object_ref" => "work:" <> _}}], pages[nil])

              _ ->
                false
            end)

          reservations =
            for receipt <- receipts,
                receipt.source_session_id == request.run[:session_id],
                receipt.content["artifact_type"] == "structure",
                %{"slot_ref" => slot} = reserved <- receipt.content["reserved_chapters"] || [] do
              %{
                target: %{"kind" => "reserved_chapter", "slot_ref" => slot},
                label: "已预留章位 #{reserved["position"]}"
              }
            end

          positions ++ reservations
      end

    creation =
      for %{target: t, label: label} <- creation,
          allowed_creation?(schema, t),
          do: %{payload: %{"mode" => "create", "target" => t}, label: label}

    current =
      request
      |> Observation.current_turn_observations()
      |> Enum.filter(&Observation.usable?/1)
      |> chapter_bases(selected)

    revisions =
      for variant <- schema["anyOf"] || [],
          [mode] <- [get_in(variant, ["properties", "mode", "enum"])],
          mode in ~w(append replace_scope replace_segments),
          "scene_replacements" not in variant["required"],
          [chapter] <- [get_in(variant, ["properties", "chapter_id", "enum"])],
          [hash] <- [get_in(variant, ["properties", "base_hash", "enum"])],
          reads = Enum.filter(current, &(&1["chapter_id"] == chapter and &1["base_hash"] == hash)),
          reads != [] do
        label = hd(reads)["chapter_title"] || "已读章"

        action =
          %{"append" => "章末追加", "replace_scope" => "整章替换", "replace_segments" => "局部替换"}[mode]

        fields = %{"mode" => mode, "chapter_id" => chapter, "base_hash" => hash}
        segments = if mode == "replace_segments", do: literal_segments(reads), else: []
        %{payload: fields, label: "《#{label}》#{action}", segments: segments}
      end

    (creation ++ revisions)
    |> Enum.uniq_by(& &1.payload)
    |> Enum.reject(&(&1.payload["mode"] == "replace_segments" and &1.segments == []))
  end

  def literal_target_options(_, _, _, _), do: []

  defp allowed_creation?(schema, target) do
    allowed =
      Enum.any?(
        schema["anyOf"] || [],
        &(get_in(&1, ["properties", "mode", "enum"]) == ["create"])
      )

    allowed and
      Enum.any?(get_in(schema, ["properties", "target", "anyOf"]) || [], fn variant ->
        fields = variant["properties"]

        target["kind"] in (get_in(fields, ["kind", "enum"]) || []) and
          Enum.all?(target, fn {key, value} ->
            Map.has_key?(fields, key) and
              (is_nil(fields[key]["enum"]) or value in fields[key]["enum"])
          end)
      end)
  end

  # Each supplied contiguous run retains order and scene identity. A split or unread
  # segment is a fence, not an invitation to expand a range over unseen text.
  defp literal_segments(reads) do
    reads
    |> Enum.sort_by(& &1["offset"])
    |> Enum.reduce({[], nil}, fn page, {acc, prior_end} ->
      segments = page["segments"] || []
      join = prior_end == page["offset"] and prior_end != nil
      {acc ++ if(join, do: segments, else: [nil | segments]), page["next_offset"]}
    end)
    |> elem(0)
    |> Enum.chunk_by(fn
      %{"ref" => ref, "scene_seq" => seq} when is_binary(ref) -> {:scene, seq}
      _ -> :unavailable
    end)
    |> Enum.filter(fn run -> match?([%{"ref" => ref} | _] when is_binary(ref), run) end)
    |> Enum.map(fn run -> Enum.map(run, &Map.take(&1, ~w(ref kind text))) end)
    |> Enum.uniq()
  end

  @doc "工作设计和正文共用实际章位置依据，已有章还可单独准备工作设计。"
  def supply_working(spec, request, receipts, target) do
    # A working design explicitly expresses a new intended chapter, unlike ordinary material reads.
    {kinds, chapters} =
      position_basis(
        request,
        receipts,
        if(application_target?(request), do: nil, else: selected_chapter(target))
      )

    kinds = if chapters == [], do: kinds, else: ["chapter" | kinds]
    path = [:input_schema, "properties", "target", "oneOf"]

    targets =
      Enum.flat_map(get_in(spec, path), fn
        %{"type" => "integer"} = selector ->
          if "chapter_seq" in kinds, do: [selector], else: []

        %{"const" => "opening"} = selector ->
          if "opening" in kinds, do: [selector], else: []

        %{"const" => "next"} = selector ->
          if NovelApplication.ChapterWorkBasis.next_target(target), do: [selector], else: []

        %{"properties" => %{"kind" => %{"enum" => ["chapter"]}}} = selector ->
          refs = Enum.map(chapters, &("chapter:" <> &1["chapter_id"])) |> Enum.uniq()

          if refs == [],
            do: [],
            else: [put_in(selector, ["properties", "chapter_ref"], enum(refs))]

        %{"properties" => %{"kind" => %{"enum" => ["reserved_chapter"]}}} = selector ->
          slots =
            for r <- receipts,
                r.source_session_id == request.run[:session_id],
                r.content["artifact_type"] == "structure",
                %{"slot_ref" => slot} <- r.content["reserved_chapters"] || [],
                do: slot

          if slots == [],
            do: [],
            else: [put_in(selector, ["properties", "slot_ref"], enum(Enum.uniq(slots)))]

        %{"properties" => %{"kind" => %{"enum" => [kind]}}} = selector ->
          if kind in kinds, do: [selector], else: []
      end)

    if targets == [] do
      []
    else
      [spec |> put_in(path, targets) |> working_title_scope(targets, target)]
    end
  end

  defp working_title_scope(spec, targets, position) do
    chapter_targets =
      Enum.reject(targets, &(get_in(&1, ["properties", "kind", "enum"]) == ["chapter"]))

    volume_targets =
      Enum.filter(targets, fn
        %{"type" => "integer"} ->
          true

        %{"const" => "opening"} ->
          true

        %{"const" => "next"} ->
          NovelApplication.ChapterWorkBasis.next_target(position)["kind"] == "after_volume"

        variant ->
          get_in(variant, ["properties", "kind", "enum"]) == ["after_volume"]
      end)

    permissions = [
      {targets -- chapter_targets, []},
      {chapter_targets -- volume_targets, ["chapter_title"]},
      {volume_targets, ~w(chapter_title volume_title)}
    ]

    variants =
      for {allowed_targets, names} <- permissions, allowed_targets != [] do
        fields = Map.new(~w(design used_materials) ++ names, &{&1, %{}})

        object(
          Map.put(fields, "target", %{"anyOf" => allowed_targets}),
          ~w(target design used_materials)
        )
      end

    spec
    |> update_in([:input_schema, "properties"], fn properties ->
      properties
      |> then(&if(chapter_targets == [], do: Map.delete(&1, "chapter_title"), else: &1))
      |> then(&if(volume_targets == [], do: Map.delete(&1, "volume_title"), else: &1))
    end)
    |> put_in([:input_schema, "anyOf"], variants)
  end

  defp position_basis(request, receipts, selected) do
    visible = Observation.usable_observations(request)

    chapters = chapter_bases(visible, selected)

    # 拟写已有章时，其他章仍能取材。整书目录和预留章位不作为另建卷章的入口。
    pages = if selected, do: %{}, else: ArchiveReadBasis.complete_pages(visible, "structure")
    positions = StructureMaterial.prose_targets(pages, chapters)

    positions =
      if is_nil(selected) and application_target?(request) do
        Enum.uniq(
          positions ++
            ~w(chapter_seq opening after_chapter after_volume between_chapters chapter_slot empty_volume)
        )
      else
        positions
      end

    reserved =
      is_nil(selected) and
        Enum.any?(receipts, fn receipt ->
          receipt.source_session_id == request.run[:session_id] and
            match?(
              %{"artifact_type" => "structure", "reserved_chapters" => [%{"slot_ref" => _} | _]},
              receipt.content
            )
        end)

    kinds = if reserved, do: ["reserved_chapter" | positions], else: positions
    {kinds, chapters}
  end

  defp application_target?(%RequestIR{supply: %{}, run: run}) do
    goal = run[:goal] || %{}

    is_binary(run[:run_id]) and is_binary(goal["source_ref"]) and is_integer(goal["version"]) and
      goal["version"] > 0
  end

  defp application_target?(_), do: false

  defp chapter_bases(visible, selected) do
    for %{
          content: %{"tool" => "read_chapter", "chapter_id" => id, "base_hash" => hash} = chapter,
          source_refs: refs
        } <- visible,
        is_binary(id) and is_binary(hash),
        is_nil(selected) or selected == id do
      label =
        Enum.find_value(RequestIR.json_value(refs), fn
          %{"ref" => "chapter:" <> ^id, "label" => title} -> title
          _ -> nil
        end)

      Map.put(chapter, "chapter_title", label)
    end
  end

  defp selected_chapter(%{"basis" => %{"object_ref" => "chapter:" <> id}}), do: id
  defp selected_chapter(_), do: nil

  # 本章追加要有末页，整稿替换要读全同一版，局部修订只绑定实际读过的段落。
  defp revision_options(observations, selected, review) do
    pages =
      for %{
            status: status,
            content: %{"tool" => tool, "base_hash" => hash, "segments" => [_ | _]} = c
          } = obs <- observations,
          status in ["ok", "partial"] and is_binary(hash),
          tool in ["read_chapter", "read_delivery"],
          tool != "read_chapter" or is_nil(selected) or c["chapter_id"] == selected,
          c["mode"] != "format_only" and is_nil(c["draft_ref"]),
          tool == "read_chapter" or
            (is_binary(c["artifact_ref"]) and c["decision_state"] == "pending" and
               Observation.source_version(obs) == hash),
          review_allows?(review, c),
          do: c

    pages
    |> Enum.group_by(
      &{&1["tool"], &1["chapter_id"] || &1["artifact_ref"], &1["base_hash"], &1["total_chars"]}
    )
    |> Enum.flat_map(fn {{tool, ref, hash, total}, group} ->
      full = complete?(Enum.filter(group, &(Map.get(&1, "view", "content") == "content")), total)
      segments = Enum.flat_map(group, & &1["segments"]) |> Enum.uniq_by(& &1["ref"])
      item_scope = segment_scope(segments)

      case tool do
        "read_delivery" ->
          base = %{"candidate_ref" => enum([ref]), "candidate_base_hash" => enum([hash])}

          [option("revise_candidate_segments", Map.put(base, "items", item_scope))] ++
            if(full, do: [option("replace_candidate", base)], else: []) ++
            if(Enum.any?(group, &is_binary(&1["editable_chapter_title"])),
              do: [option("retitle_candidate", base)],
              else: []
            )

        "read_chapter" ->
          base = %{"chapter_id" => enum([ref]), "base_hash" => enum([hash])}
          sections = hd(group)["prose_sections"] || []

          boundaries =
            for page <- group, b <- page["formatting_boundaries"] || [], do: b["boundary_id"]

          [option("replace_segments", Map.put(base, "items", item_scope))] ++
            if(Enum.any?(group, &is_nil(&1["next_offset"])),
              do: [option("append", base)],
              else: []
            ) ++
            whole_scope_options(full, sections, base) ++
            if(full and boundaries != [],
              do: [
                option(
                  "format_only",
                  Map.put(base, "line_break_changes", %{
                    "items" => %{"properties" => %{"boundary_id" => enum(boundaries)}}
                  })
                )
              ],
              else: []
            )
      end
    end)
  end

  # A real submitted reference narrows ordinary revisions; a reference read alone does not select a draft.
  defp review_allows?(nil, _), do: true

  defp review_allows?(
         %{"read_only" => false, "selection" => nil, "candidate_ref" => ref, "version" => hash},
         c
       ),
       do: c["tool"] == "read_delivery" and c["artifact_ref"] == ref and c["base_hash"] == hash

  defp review_allows?(_, _), do: false

  defp option(mode, fields, form \\ nil), do: %{mode: mode, fields: fields, form: form}

  defp enum(values), do: %{"enum" => Enum.uniq(values)}

  defp segment_scope(segments) do
    all = Enum.map(segments, & &1["ref"])
    text = for %{"kind" => "text", "ref" => ref} <- segments, do: ref

    variants =
      for {operation, refs} <- [{"replace_text", text}, {"replace_range", all}], refs != [] do
        %{
          "properties" => %{
            "operation" => enum([operation]),
            "target_segment_refs" => %{"items" => enum(refs)}
          }
        }
      end

    %{"items" => %{"anyOf" => variants}}
  end

  defp whole_scope_options(true, [_], base), do: [option("replace_scope", base, "body")]

  defp whole_scope_options(true, [_, _ | _] = sections, base) do
    refs = Enum.map(sections, & &1["scene_ref"])

    scope = %{
      "minItems" => length(refs),
      "maxItems" => length(refs),
      "items" => %{"properties" => %{"scene_ref" => enum(refs)}}
    }

    [option("replace_scope", Map.put(base, "scene_replacements", scope), "scene_replacements")]
  end

  defp whole_scope_options(_, _, _), do: []

  def revision_template(can_confirm) do
    %{
      name: "revise_prose",
      schema_version: "revise_prose/v1",
      can_confirm: can_confirm,
      description: "修改已读的本次内部稿，只提交确实变化的片段。提交交付要求后，先核对合并后的最后一版。",
      input_schema: object(%{}, [])
    }
  end

  def supply_revision(spec, request, drafts) do
    seen =
      for %{content: %{"draft_ref" => ref, "segments" => parts}} <-
            Observation.current_turn_observations(request),
          Map.has_key?(drafts, ref),
          part <- parts,
          do: {ref, part["ref"]}

    if seen == [] do
      []
    else
      refs = seen |> Enum.map(&elem(&1, 1)) |> Enum.uniq()
      drafts = seen |> Enum.map(&elem(&1, 0)) |> Enum.uniq()
      fixed = Map.put(revision_fields(refs), "target_ref", enum(drafts))
      required = ~w(target_ref items used_materials purpose)
      draft = object(Map.put(fixed, "purpose", enum(["draft"])), required)

      read =
        Map.merge(fixed, %{
          "purpose" => enum(["deliver"]),
          "request_confirmation" => %{"const" => false}
        })

      variants = [draft, object(read, required ++ ["request_confirmation"])]

      variants =
        if spec.can_confirm do
          confirm =
            Map.merge(read, %{
              "request_confirmation" => %{"const" => true},
              "after_answer" => enum(~w(continue finish))
            })

          variants ++ [object(confirm, required ++ ~w(request_confirmation after_answer))]
        else
          variants
        end

      fields = Enum.reduce(variants, %{}, &Map.merge(&2, &1["properties"]))

      fields =
        Map.merge(fields, %{
          "purpose" => enum(~w(draft deliver)),
          "request_confirmation" => %{"type" => "boolean"}
        })

      [%{spec | input_schema: Map.put(object(fields, required), "oneOf", variants)}]
    end
  end

  def review_revision(spec, %{"revision_of" => %{"author_selection" => _}}, _refs) do
    %{
      spec
      | description: "本次只修正作者原选区内的替换文字。区外保持原样。改后复核，沿用原交付要求。",
        input_schema:
          object(
            %{
              "body" => %{"type" => "string", "description" => "原选区改好后的全部文字。"},
              "used_materials" => CreativeMaterialBasis.selection_schema()
            },
            ~w(body used_materials)
          )
    }
  end

  def review_revision(spec, payload, refs) do
    scope =
      if payload["mode"] == "append", do: "这份待交稿新增的段落", else: "这份待交新章"

    %{
      spec
      | description: "只改#{scope}中已标明的可改位置。沿用原交稿要求与位置。修改后复核新版。",
        input_schema: object(revision_fields(refs), ~w(items used_materials))
    }
  end

  defp revision_fields(refs) do
    %{
      "items" => %{
        "type" => "array",
        "minItems" => 1,
        "items" =>
          object(
            %{
              "ref" => enum(refs),
              "end_ref" => enum(refs),
              "operation" => enum(~w(replace_text replace_range)),
              "body" => %{"type" => "string"}
            },
            ~w(ref body)
          )
      },
      "used_materials" => CreativeMaterialBasis.selection_schema()
    }
  end

  # The existing mode branches are the contract, not a parallel capability list.
  # Pair exact identity, version and available ranges in the same branch.
  defp restrict_options(spec, options) do
    update_in(spec.input_schema["anyOf"], fn variants ->
      Enum.flat_map(variants, fn variant ->
        [mode] = variant["properties"]["mode"]["enum"]

        if mode == "create" do
          [variant]
        else
          for %{mode: ^mode, fields: fields, form: form} <- options,
              is_nil(form) or form in variant["required"] do
            update_in(variant["properties"], &Map.merge(&1, fields))
          end
        end
      end)
    end)
  end

  @doc "Exact read coverage of a bound delivery in the actual selected window, without granting edit eligibility."
  def manuscript_read_coverage(request, ref, version) when is_binary(version) do
    matches = fn obs ->
      obs.content["tool"] == "read_delivery" and obs.content["artifact_ref"] == ref and
        obs.content["base_hash"] == version and Observation.source_version(obs) == version and
        Map.get(obs.content, "view", "content") == "content"
    end

    visible = Enum.filter(Observation.usable_observations(request), matches)

    current =
      for obs <- Observation.current_turn_observations(request),
          Observation.usable?(obs) and matches.(obs),
          do: obs.content

    pages = Enum.map(visible, & &1.content)

    case pages do
      [] ->
        nil

      [first | _] ->
        total = first["total_chars"]

        timing =
          cond do
            current == [] -> :none
            complete?(current, total) -> :complete
            true -> :partial
          end

        %{complete: complete?(pages, total), current: timing}
    end
  end

  def manuscript_read_coverage(_, _, _), do: nil

  defp complete?(pages, total) do
    is_integer(total) and total > 0 and
      pages
      |> Enum.sort_by(& &1["offset"])
      |> Enum.reduce(0, fn page, upto ->
        if page["offset"] <= upto, do: max(upto, page["next_offset"] || total), else: upto
      end) == total
  end

  @locations %{
    "chapter_seq" => "按明确全书章序拟写：应用核对已有章或合法新章位置",
    "opening" => "空书开篇",
    "after_chapter" => "在卷末新建章，引用该卷末章",
    "between_chapters" => "同卷插章，引用相邻的前后两章",
    "after_volume" => "在书末另开新卷，引用末卷",
    "empty_chapter" => "已有空章首次写入，target 填 chapter_ref、base_hash，沿用原章，不另建章",
    "empty_volume" => "空卷首章",
    "existing_scene" => "已读章中未写的场",
    "chapter_slot" => "已有空章位",
    "reserved_chapter" => "本会话回执 reserved_chapters 中的预留章位"
  }

  defp help("create", targets) do
    choices =
      Enum.map_join(targets, "、", fn {kind, _} -> "#{kind}（#{Map.fetch!(@locations, kind)}）" end)

    "create 以 target.kind 选择#{choices}，随稿准备所需目录。交完整章不必提供 scene_title，应用准备正文承载位置。请求交稿后先读回并复核实际待交章稿，应用按原要求交付。"
  end

  defp help("append", _), do: "append 仅用于已有正文的章末，不用于空章或新章。"

  defp help("replace_scope", _),
    do:
      "replace_scope 重写已有章的全部正文。read_chapter 的 prose_sections 只有一项时填 body；有多项时用 scene_replacements，给每个已有正文的场一次 scene_ref 和完整新正文，应用组成同一稿并保留场次序。多场只交稿 purpose=deliver，不用 draft。文学场景无需等同存储场。"

  defp help("replace_segments", _), do: "replace_segments 局部改正式章，只提交 items。"
  defp help("format_only", _), do: "format_only 只提交 line_break_changes，按已读边界保留原文。"

  defp help("revise_candidate_segments", _),
    do: "revise_candidate_segments 局部修改已读候选，只提交 items。请求交稿时，先准备合成稿，按实际合成结果复核后再交付。"

  defp help("replace_candidate", _), do: "replace_candidate 仅用于作者明确要求整稿重写的已读候选。"

  defp help("retitle_candidate", _),
    do:
      "retitle_candidate 仅修改已读交付原件所拟建的新章章名，填 chapter_title、原件引用和版本；正文、章位、工作设计及取材原样保留，used_materials 填 []。不传 body 或 target，不用于已经存在的正式章。"

  defp help("reuse_draft", _),
    do: "原样准备交出指定内部稿用 reuse_draft，填写 draft_ref。要改内容先读稿，再用 revise_prose。交付前核对最后一版。"

  defp proposal(operations, targets, can_confirm, drafts \\ []) do
    operations = if drafts == [], do: operations, else: operations ++ [@reuse]

    fields = %{
      "draft_ref" => %{"type" => "string", "enum" => drafts},
      "chapter_id" => string("仅用于修改已有正文，复制 read_chapter 返回的 chapter_id。"),
      "target" => creation_target_schema(targets),
      "base_hash" => string("已有章必须复制本次 read_chapter 的 base_hash；同候选新建章时省略。"),
      "candidate_ref" => string("read_delivery 返回的实际 artifact:ref；不是拟建章场。"),
      "candidate_base_hash" => string("复制本轮 read_delivery 返回的 base_hash。"),
      "chapter_title" => string("拟建新章的新章名，不是章序；仅改名时不传正文。"),
      "used_materials" => CreativeMaterialBasis.selection_schema(),
      "body" => string("创建、追加、单正文场的整章或整份候选替换的正文。"),
      "scene_replacements" => %{
        "type" => "array",
        "minItems" => 2,
        "description" => "多正文场的整章替换。每个实际 prose_sections.scene_ref 提交一次完整正文，不新建、合并或排序。",
        "items" =>
          object(
            %{"scene_ref" => string("实际 prose_sections.scene_ref"), "body" => string("该场完整的新正文")},
            ~w(scene_ref body)
          )
      },
      "working_design_ref" =>
        string("可选：本次实际可见的 prepare_chapter_work 成功回执引用；绑定同一拟写章，随稿保留，不自动写入正式章纲。"),
      "mode" => %{"type" => "string", "enum" => Enum.map(operations, &elem(&1, 0))},
      "line_break_changes" => %{
        "type" => "array",
        "minItems" => 1,
        "items" =>
          object(
            %{
              "boundary_id" => string("复制 read_chapter(formatting=true) 的实际 boundary_id。"),
              "lines" => %{"type" => "integer", "enum" => [0, 1, 2]}
            },
            ~w(boundary_id lines)
          )
      },
      "items" => %{
        "type" => "array",
        "minItems" => 1,
        "items" =>
          object(
            %{
              "operation" => %{
                "type" => "string",
                "enum" => NovelDomain.ProseDocument.operations(),
                "description" =>
                  "replace_text 只改文字(t引用)，保留分隔，不含CR/LF；replace_range 明确改写范围结构，可选实际b分隔引用或插入换行，删除可用空串。"
              },
              "target_segment_refs" => %{
                "type" => "array",
                "minItems" => 1,
                "items" => string("复制对应原文读取的 segments.ref。")
              },
              "body" => %{
                "type" => "string",
                "description" => "替换实际选择的区间。文字操作只提交新文字，不复制分隔；范围操作明确给出新范围内容。"
              }
            },
            ~w(operation target_segment_refs body)
          )
      }
    }

    fields =
      Map.take(
        fields,
        Enum.flat_map(operations, fn {_, req, opt} -> req ++ opt end) ++ @common_required
      )

    modes =
      Enum.flat_map(operations, fn {mode, required, optional} ->
        variants =
          if mode == "replace_scope",
            do:
              Enum.map(
                ~w(body scene_replacements),
                &{required ++ [&1], optional -- ~w(body scene_replacements)}
              ),
            else: [{required, optional}]

        Enum.map(variants, fn {req, opt} ->
          req = @common_required ++ req
          allowed = req ++ opt ++ if(can_confirm, do: @delivery_fields, else: @delivery_required)

          object(
            Map.new(allowed, &{&1, %{}})
            |> Map.put("mode", %{"type" => "string", "enum" => [mode]})
            |> then(fn properties ->
              if mode == "retitle_candidate",
                do: Map.put(properties, "used_materials", %{"maxItems" => 0}),
                else: properties
            end),
            req
          )
        end)
      end)

    %{
      name: "propose_prose",
      requires: :prose_target,
      schema_version: "propose_prose/v18",
      description:
        "按需内部试写或向作者交稿，不直接写入。交稿请求先准备实际成稿，读完合并稿后提交自检，应用按原要求交付。只用本次列出的操作。先分清拟写章和取材章。目录中已有拟写章，缺底稿就用 read_chapter 读该章，空章也要读。另建新章用 create，可用 target.kind=chapter_seq 表达明确章序，或按真实相邻位置表达；应用核定位置，不要求读全底层目录。不要用追加前章代替写下一章。沿交付稿修改须先 read_delivery。read_chapter 只提供正式正文，不能代替交付原稿。排版用 formatting=true。" <>
          Enum.map_join(operations, fn {mode, _, _} -> help(mode, targets) end) <>
          "跨缺口或非顺序写作，先查 chapters 并用 for_operation=propose_prose 取得前后关系。章号不是身份。" <>
          "写一整章可以先用 prepare_chapter_work 准备可选的章目标与场景设计，再引用其 working_design_ref；没有工作设计也可直接交稿。 " <>
          @revision_basis,
      input_schema:
        object(fields, @common_required)
        |> Map.put("anyOf", modes)
        |> delivery_schema(can_confirm)
    }
  end

  defp delivery_schema(schema, can_confirm) do
    draft_modes = Enum.filter(schema["properties"]["mode"]["enum"], &(&1 in @draft_modes))
    purposes = if draft_modes == [], do: ["deliver"], else: ["deliver", "draft"]

    fields =
      NovelApplication.QuestionInput.confirmation_fields(can_confirm)
      |> put_in(["request_confirmation", "description"], delivery_help(can_confirm))
      |> Map.put("purpose", %{
        "type" => "string",
        "enum" => purposes,
        "description" =>
          if(draft_modes == [],
            do: "此操作只能交付。",
            else: "deliver 交给作者。draft 只在内部准备正文，不传 request_confirmation 或 after_answer，不让作者选择。"
          )
      })

    schema =
      schema
      |> Map.update!("properties", &Map.merge(&1, fields))
      |> Map.update!("required", &(&1 ++ ["purpose"]))

    choices =
      Enum.map(NovelApplication.QuestionInput.confirmation_choices(can_confirm), fn choice ->
        put_in(choice, ["properties", "purpose"], %{"enum" => ["deliver"]})
      end)

    if draft_modes == [] do
      schema
      |> Map.put("oneOf", choices)
      |> Map.update!("required", &(&1 ++ ["request_confirmation"]))
    else
      internal = %{
        "properties" => %{
          "purpose" => %{"enum" => ["draft"]},
          "mode" => %{"enum" => draft_modes}
        },
        "not" => %{
          "anyOf" => [
            %{"required" => ["request_confirmation"]},
            %{"required" => ["after_answer"]},
            %{"required" => ["scene_replacements"]}
          ]
        }
      }

      Map.put(schema, "oneOf", choices ++ [internal])
    end
  end

  @target_help "本次未交稿，未提供该正文操作。沿当前作者所指目标继续；改已交草稿用 read_delivery 读实际版本，改正式章用 read_chapter。只有确实要独立新写且具备实际条件时才使用 create，不以另起一稿绕开原目标。"

  @doc "Explain which qualification was absent from the actual offered schema, not that a source necessarily changed."
  def argument_feedback(issues) do
    cond do
      Enum.any?(
        issues,
        &(&1["path"] in [["candidate_ref"], ["candidate_base_hash"]] and &1["rule"] == "enum")
      ) ->
        "未执行。交付稿身份与版本不在本次合法组合内。按作者所指原件用 read_delivery 核对，不改投其他稿。"

      Enum.any?(issues, &(&1["path"] in [["chapter_id"], ["base_hash"]] and &1["rule"] == "enum")) ->
        "未执行。正式章及版本不在本次合法组合内。按拟写目标用 read_chapter 核对，不改投参考章。"

      Enum.any?(issues, fn issue ->
        "target_segment_refs" in issue["path"] or "boundary_id" in issue["path"]
      end) ->
        "未执行。核对所指版本中实际读过的片段或换行位置；只补需要的原文范围。"

      true ->
        "未执行。请按本次工具声明修正参数，数组下标从零开始。"
    end
  end

  @doc "只有原章写作缺底稿时才指向该章。未采纳稿和内部试稿有各自的读取入口。"
  def target_help(_, _, %{"stale" => true}),
    do: %{"summary" => "拟写目标依据失效，请用 chapters 的显式拟写位置查询重新核定目标，不能改投其他章。"}

  def target_help(%{"mode" => mode}, _, _)
      when mode in ~w(revise_candidate_segments replace_candidate retitle_candidate reuse_draft) or
             mode == @selection_mode,
      do: %{"summary" => @target_help}

  def target_help(args, _, _)
      when is_map_key(args, "candidate_ref") or is_map_key(args, "draft_ref") or
             is_map_key(args, "correction_of"),
      do: %{"summary" => @target_help}

  def target_help(_, request, target) do
    if id = missing_chapter(request, target) do
      %{
        "summary" =>
          "本次未交稿。已定位#{target["position_label"]}，还缺该章底稿。请按 chapter_source 调用 read_chapter，空章也要读。取得本章版本后再按可用操作交稿。",
        "chapter_source" => MaterialSource.chapter_path(id)
      }
    else
      %{"summary" => @target_help}
    end
  end

  @doc "只投影本次拟写章的导航说明。下一次供给仍从原始读取和整批结果重新核定。"
  def guide_chapter_source(request, target) do
    if missing_chapter(request, target) do
      selected = fn
        %{type: "observation", content: %{"chapter_source" => %{}}} = obs ->
          Observation.identity(obs) == target["observation_ref"]

        _ ->
          false
      end

      path = [
        Access.all(),
        :blocks,
        Access.filter(selected),
        :content,
        "chapter_source",
        "meaning"
      ]

      meaning =
        "已定位#{target["position_label"]}，交本章正文还缺该章底稿和版本。请按这里的参数调用 read_chapter，空章也要读。无正文场景时可在本章创建首场。"

      %{request | messages: put_in(request.messages, path, meaning)}
    else
      request
    end
  end

  defp missing_chapter(_request, %{"stale" => true}), do: nil

  defp missing_chapter(request, target) do
    with id when is_binary(id) <- selected_chapter(target),
         current =
           Enum.filter(Observation.current_turn_observations(request), &Observation.usable?/1),
         [] <- chapter_bases(current, id),
         # 已有空章的创建依据可来自窗口内仍有效的早前读取。修订正文则须本轮读过。
         visible = chapter_bases(Observation.usable_observations(request), id),
         [] <- StructureMaterial.prose_targets(%{}, visible) do
      id
    else
      _ -> nil
    end
  end

  @doc "先核本次发出的声明，再解释交稿意图。未声明的操作不能借同批新读取放行。"
  def delivery(args, %RequestIR{supply: %{}} = request) do
    case Enum.find(request.tools, &(RequestIR.Tools.name(&1) == "propose_prose")) do
      nil ->
        {:error, :prose_target_required, @target_help}

      spec ->
        properties = RequestIR.Tools.input_schema(spec)["properties"]
        mode = args["mode"]
        target = args["target"]

        cond do
          mode not in (properties["mode"]["enum"] || []) ->
            {:error, :prose_mode_unavailable, "本次没有此正文操作。写新章按真实章序或相邻位置选择，改写先查相应原稿。"}

          mode == "create" and is_map(target) and
              not Enum.any?(
                properties["target"]["anyOf"] || [],
                &(target["kind"] in &1["properties"]["kind"]["enum"])
              ) ->
            {:error, :prose_target_required, "本次尚未提供此位置。核对已读目录、空章或预留章位。"}

          true ->
            delivery(args)
        end
    end
  end

  def delivery(_, _), do: {:error, :prose_target_required, "请先取得当前请求中的正文交付依据。"}

  defp delivery(%{"purpose" => "draft", "mode" => mode} = args)
       when mode in @draft_modes and not is_map_key(args, "request_confirmation") and
              not is_map_key(args, "after_answer") and not is_map_key(args, "scene_replacements"),
       do: {:draft, Map.delete(args, "purpose")}

  # 交稿选择只控制本次对话，不能混入稿件内容或成为写入权限。
  defp delivery(%{"purpose" => "deliver"} = args) do
    case NovelApplication.QuestionInput.confirmation_intent(Map.delete(args, "purpose")) do
      {:ok, _, _} = result -> result
      {:error, _} -> invalid_delivery()
    end
  end

  defp delivery(_), do: invalid_delivery()
  defp invalid_delivery, do: {:error, :invalid_prose_delivery, @delivery_help}

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  defp string(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  def creation_target_schema(targets, purpose \\ :prose) do
    variants =
      Enum.flat_map(targets, fn {kind, fields} ->
        if kind == "chapter_seq" do
          [ordinal_target_schema(purpose)]
        else
          optional =
            if purpose == :prose, do: ProseCreation.optional_target_fields(kind), else: []

          properties = Map.new(fields ++ optional, &{&1, %{"type" => "string", "minLength" => 1}})

          primary =
            object(Map.put(properties, "kind", %{"type" => "string", "enum" => [kind]}), [
              "kind" | fields
            ])

          case kind do
            "after_chapter" ->
              [primary, relative_ordinal_schema(kind, ~w(after_chapter_seq), optional, purpose)]

            "between_chapters" ->
              [
                primary,
                relative_ordinal_schema(
                  kind,
                  ~w(after_chapter_seq before_chapter_seq),
                  optional,
                  purpose
                )
              ]

            _ ->
              [primary]
          end
        end
      end)

    %{"type" => "object", "anyOf" => variants}
  end

  defp relative_ordinal_schema(kind, numbers, optional, purpose) do
    titles = if purpose == :position, do: [], else: ["chapter_title"]

    properties =
      Map.new(numbers, &{&1, %{"type" => "integer", "minimum" => 1}})
      |> Map.merge(Map.new(titles ++ optional, &{&1, %{"type" => "string", "minLength" => 1}}))
      |> Map.put("kind", %{"type" => "string", "enum" => [kind]})

    object(properties, ["kind" | titles ++ numbers])
  end

  @doc "Chapter ordinal is a selector only. The application resolves actual identity."
  def ordinal_target_schema(purpose \\ :prose)

  def ordinal_target_schema(:position) do
    object(
      %{
        "kind" => %{"type" => "string", "enum" => ["chapter_seq"]},
        "chapter_seq" => %{"type" => "integer", "minimum" => 1}
      },
      ~w(kind chapter_seq)
    )
  end

  def ordinal_target_schema(_) do
    object(
      %{
        "kind" => %{"type" => "string", "enum" => ["chapter_seq"]},
        "chapter_seq" => %{"type" => "integer", "minimum" => 1},
        "chapter_title" => string("拟写的新章名，不能用标题作为实际身份。"),
        "volume_title" => string("空书开篇时明确首卷名称。")
      },
      ~w(kind chapter_seq chapter_title)
    )
  end

  def validate_proposal(%{"mode" => "create", "target" => %{} = target} = args) do
    with :ok <- validate_input(args) do
      if is_integer(ProseCreation.expected_chapter_seq(target)),
        do: :ok,
        else: ProseCreation.validate_target(target)
    end
  end

  def validate_proposal(args), do: validate_input(args)

  def validate_selection(args), do: validate_fields(args, @selection_fields, [])

  def validate_input(%{"mode" => "replace_scope"} = args) do
    field = if Map.has_key?(args, "scene_replacements"), do: "scene_replacements", else: "body"

    validate_fields(args, @common_required ++ ~w(chapter_id base_hash) ++ [field], [
      "working_design_ref"
    ])
  end

  def validate_input(args) do
    case Enum.find([@reuse | @mode_fields], &(elem(&1, 0) == args["mode"])) do
      {_mode, required, optional} ->
        validate_fields(args, @common_required ++ required, optional)

      nil ->
        {:error, :invalid_prose_mode}
    end
  end

  defp validate_fields(args, required, optional) do
    supplied = Map.keys(args)
    missing = Enum.sort(required -- supplied)
    unexpected = Enum.sort(supplied -- (required ++ optional))

    if missing == [] and unexpected == [],
      do: :ok,
      else: {:error, {:invalid_prose_input, %{missing: missing, unexpected: unexpected}}}
  end
end
