defmodule NovelApplication.DeliveryRead do
  @moduledoc "Native exact delivery reading. Only actual supplied locators and same-goal continuations are callable."
  alias NovelApplication.{ArchiveReadBasis, MaterialPage, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelPersistence.AdoptionRepository

  @tool "read_delivery"
  @version @tool <> "/v4"

  @doc "按已实际读到的版本引用还原待处置结构稿，不把最新手改当作所指。"
  def pending_structured_version(work, "artifact:" <> id = ref, session, short) do
    with {:ok, %{"pending" => true} = original} <- AdoptionRepository.delivery_original(work, id),
         {_hash, choice} <-
           Enum.find(
             AdoptionRepository.structured_version_choices(
               work,
               [session, original["source_session_id"]],
               original
             ),
             fn {hash, _} -> version_ref(ref, hash) == short end
           ) do
      {:ok, original, choice, AdoptionRepository.structured_read_version(original, choice)}
    else
      _ -> {:error, :candidate_detail_unavailable}
    end
  end

  @doc "只提供本次确实读全、仍待处置的指定资料原件版本；不另查未读取的稿。"
  def complete_structured_bases(%RequestIR{supply: %{}, run: run} = request, type) do
    observations = Observation.usable_observations(request)
    coverage = ArchiveReadBasis.delivery_refs(observations)

    candidates =
      for obs <- observations,
          %{
            "tool" => @tool,
            "view" => "content",
            "material_kind" => "delivery_original",
            "decision_state" => "pending",
            "artifact_type" => ^type,
            "version_ref" => short,
            "artifact_ref" => ref
          } <- [obs.content],
          %{"total" => total} <- [obs.coverage],
          version = Observation.source_version(obs),
          refs when is_list(refs) <- [Map.get(coverage, {{ref, short}, version, total})],
          do: {ref, short, version, total, refs}

    for {ref, short, version, total, refs} <- Enum.uniq(candidates),
        {:ok, original, choice, selected} <- [
          pending_structured_version(run.work_id, ref, run.session_id, short)
        ],
        Enum.any?(original["eligible_effects"], &(&1["action_type"] == "accept")),
        {:ok, page} <- [WorkArchiveService.delivery_detail_page(selected, 0)],
        page.source_version == version and page.total == total,
        into: %{},
        do:
          {short,
           %{original: original, choice: choice, selected: selected, observation_refs: refs}}
  end

  def complete_structured_bases(_, _), do: %{}

  def template,
    do: %{
      name: @tool,
      schema_version: @version,
      description: "按实际原件读取。",
      input_schema: %{"type" => "object", "properties" => %{}, "additionalProperties" => false}
    }

  def supply(request, receipts, drafts, material) do
    entries = entries(request, receipts, material)
    pages = cursor_pages(request)

    shapes =
      Enum.flat_map(entries, fn {ref, item} -> artifact_shapes(ref, item) end) ++
        if(drafts == [],
          do: [],
          else: [shape(%{"draft_ref" => enum(drafts)}, ["draft_ref"], ["content", "ending"])]
        ) ++
        if(pages == [],
          do: [],
          else: [shape(%{"cursor" => enum(Enum.map(pages, &elem(&1, 0)))}, ["cursor"], [])]
        )

    views =
      shapes
      |> Enum.flat_map(&(get_in(&1, ["properties", "view", "enum"]) || []))
      |> Enum.uniq()

    properties =
      %{}
      |> option(
        "artifact_ref",
        Map.new(entries, fn {ref, item} -> {ref, item.label} end),
        "选择实际交付原件。"
      )
      |> option("draft_ref", Map.new(drafts, &{&1, "本次内部试稿"}), "选择当前委托内真实试稿。")
      |> option("version_ref", version_labels(entries), "仅选择属于所指原稿的版本。已明确绑定版本可省略。")
      |> option(
        "cursor",
        Map.new(pages, fn {cursor, selector, _, _} -> {cursor, selector} end),
        "续读只传上页标记。"
      )
      |> view_property(views)

    if shapes == [] do
      []
    else
      [
        %{
          template()
          | description:
              "只读本书指定真实交付。未知原件用 search_deliveries 定位；已有准确引用直接读，不改变所指底稿，不授权写入。正文、资料、排版预览和局部对照按实际原件供应。局部对照与预览不是完整底稿。阅读整稿须核齐同版实际内容；选段不扩大写入范围。revision_source 只证明直接前版，不能证明本稿已兑现；fulfilled_by 是实际后续提交已兑现整份效果，不代表作者采用原稿。查正式现状另读对应正式作品。" <>
                if(Map.has_key?(properties, "version_ref"),
                  do: "同稿有多版时只用这份稿的 version_ref；明确绑定版可省略，未明确时不能默认用最近稿。",
                  else: ""
                ) <>
                if(Map.has_key?(properties, "draft_ref"), do: "可另选本次委托内可读回的内部稿；它尚未交付。", else: "") <>
                "sources 和 result 只沿实际交付编号，不带 version_ref；历史依据与处置仅供回查，不代替当前有效材料或原件读稿。按需查，不自动要求看完各种读法。如回执有 next_cursor，续读只传 cursor，不拼接不同稿、版本或读法。",
            input_schema: %{
              "type" => "object",
              "properties" => properties,
              "additionalProperties" => false,
              "oneOf" => shapes
            }
        }
      ]
    end
  end

  defp enum(values), do: %{"type" => "string", "enum" => Enum.sort(values)}

  defp shape(properties, required, views) do
    properties = if views == [], do: properties, else: Map.put(properties, "view", enum(views))

    %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }
  end

  defp view_property(properties, views) do
    if Enum.any?(views, &(&1 != "content")) do
      words = %{
        "content" => "普通正文或资料（省略 view 即可）",
        "ending" => "只读连续正文实际末尾，不能算整稿读全",
        "selection" => "已提交选段和相邻原文，不扩大修改范围",
        "sources" => "回查该稿交付时的实际历史依据",
        "result" => "核该稿实际处置与当时落点"
      }

      option(properties, "view", Map.take(words, views), "按需要选择查阅范围。")
    else
      properties
    end
  end

  defp artifact_shapes(ref, item) do
    fields = %{"artifact_ref" => enum([ref])}

    default =
      if map_size(item.versions) == 0 or item.default do
        [shape(fields, ["artifact_ref"], content_views(item, item.default))]
      else
        []
      end

    explicit =
      if map_size(item.versions) > 1 do
        item.versions
        |> Map.keys()
        |> Enum.group_by(&content_views(item, &1))
        |> Enum.map(fn {views, versions} ->
          shape(
            Map.put(fields, "version_ref", enum(versions)),
            ~w(artifact_ref version_ref),
            views
          )
        end)
      else
        []
      end

    # Metadata belongs to the actual delivery, not a selected text version.
    default ++ explicit ++ [shape(fields, ["artifact_ref", "view"], ["sources", "result"])]
  end

  defp content_views(item, version) do
    ["content"] ++
      if(item.continuous, do: ["ending"], else: []) ++
      if(is_binary(version) and item.selection_version == version, do: ["selection"], else: [])
  end

  def version_ref(ref, hash),
    do: "delivery-version:" <> String.slice(MaterialPage.version({ref, hash}), 0, 24)

  defp option(properties, _, values, _) when map_size(values) == 0, do: properties

  defp option(properties, field, values, description),
    do:
      Map.put(properties, field, %{
        "type" => "string",
        "enum" => Map.keys(values) |> Enum.sort(),
        "description" => description <> "（实际选项）" <> Jason.encode!(values)
      })

  defp version_labels(entries) do
    for {ref, item} <- entries,
        map_size(item.versions) > 1,
        {short, version} <- item.versions,
        into: %{},
        do: {short, %{artifact_ref: ref, title: item.label, version: version.label}}
  end

  defp entries(
         %RequestIR{supply: %{}, run: %{work_id: work, session_id: session}} = request,
         receipts,
         material
       ) do
    observations = Observation.usable_observations(request)

    lookup =
      for obs <- observations,
          obs.content["tool"] == "search_deliveries",
          %{"artifact_ref" => ref} <- List.wrap(obs.content["matches"]),
          do: ref

    read =
      for obs <- observations,
          obs.content["tool"] == @tool,
          ref <- [
            obs.content["artifact_ref"],
            get_in(obs.content, ["revision_source", "artifact_ref"])
          ],
          is_binary(ref),
          do: ref

    old =
      for obs <- Observation.visible_observations(request),
          obs.status in ["stale", "unavailable"],
          "artifact:" <> _ = ref <- obs.source_refs,
          do: ref

    later =
      for obs <- observations,
          fact <- NovelApplication.AuthorDecisionRead.facts(obs, "later"),
          ref <- List.wrap(get_in(fact, ["data", "material_refs"])),
          do: ref

    bound = if is_map(material), do: [material["candidate_ref"]], else: []

    question_refs =
      for %{
            role: "scope_update",
            provenance: "application",
            blocks: blocks,
            versions: %{"change_reason" => reason}
          } <- RequestIR.supplied_messages(request),
          reason == RequestIR.MessageCoverage.question_progress(),
          %{content: %{"context" => %{} = question}} <- blocks,
          ref <- [question["artifact_ref"] | List.wrap(question["material_refs"])],
          is_binary(ref),
          do: ref

    refs =
      Enum.uniq(
        Enum.map(receipts, & &1.artifact_ref) ++
          lookup ++ read ++ old ++ later ++ bound ++ question_refs
      )

    originals =
      for "artifact:" <> id = ref <- refs,
          id != "",
          {:ok, entry} <- [AdoptionRepository.delivery_context(work, id)],
          into: %{},
          do: {ref, entry}

    parents =
      for {_, entry} <- originals,
          "artifact:" <> id = ref <- [get_in(entry, ["revision_source", "artifact_ref"])],
          not Map.has_key?(originals, ref),
          {:ok, parent} <- [AdoptionRepository.delivery_context(work, id)],
          into: %{},
          do: {ref, parent}

    for {ref, entry} <- Map.merge(originals, parents), into: %{} do
      sessions = [session, entry["source_session_id"]]
      versions = AdoptionRepository.prose_version_choices(work, sessions, entry)

      versions =
        if versions == %{},
          do: AdoptionRepository.structured_version_choices(work, sessions, entry),
          else: versions

      versions = Map.new(versions, fn {hash, choice} -> {version_ref(ref, hash), choice} end)

      selected =
        cond do
          not is_map(material) or material["candidate_ref"] != ref ->
            nil

          is_binary(material["version"]) ->
            version_ref(ref, material["version"])

          is_map(material["volume_plan"]) ->
            matches =
              for {short, %{edit: %{"volume_plan" => plan}, source: source}} <- versions,
                  plan == material["volume_plan"],
                  source["session_id"] == session,
                  is_binary(request.run[:parent_turn_ref]),
                  source["author_input_ref"] == "author_input:" <> request.run.parent_turn_ref,
                  do: short

            case matches do
              [short] -> short
              _ -> :unresolved
            end

          true ->
            nil
        end

      default =
        cond do
          selected && Map.has_key?(versions, selected) -> selected
          selected -> nil
          map_size(versions) == 1 -> hd(Map.keys(versions))
          true -> nil
        end

      label =
        (entry["title"] || entry["artifact_type"] || "交付") <>
          if(default && map_size(versions) > 1, do: "（本次默认所指版本：" <> default <> "）", else: "")

      continuous = match?({:ok, _}, NovelDomain.ProseCandidate.revision_body(entry["payload"]))

      selection_version =
        if continuous and is_binary(selected) and Map.has_key?(versions, selected) and
             is_map(material["selection"]),
           do: selected

      {ref,
       %{
         entry: entry,
         versions: versions,
         default: default,
         label: label,
         continuous: continuous,
         selection_version: selection_version
       }}
    end
  end

  defp entries(_, _, _), do: %{}

  defp cursor_ref(request, selector, version, offset) do
    "delivery-read-page:" <>
      String.slice(
        MaterialPage.version({
          request.run.work_id,
          request.run.session_id,
          Map.take(request.run[:goal] || %{}, ~w(source_ref version)),
          selector,
          version,
          offset
        }),
        0,
        24
      )
  end

  defp cursor_pages(%RequestIR{supply: %{}} = request) do
    for obs <- Observation.usable_observations(request),
        %{"tool" => @tool, "next_cursor" => cursor} <- [obs.content],
        selector = Map.take(obs.content, ~w(artifact_ref draft_ref version_ref view)),
        is_integer(obs.next_offset),
        version = Observation.source_version(obs),
        cursor == cursor_ref(request, selector, version, obs.next_offset),
        do: {cursor, selector, obs.next_offset, version}
  end

  defp cursor_pages(_), do: []

  def read(
        args,
        call_id,
        %{actual_request: %RequestIR{supply: %{}} = request} = context,
        %{receipts: receipts, drafts: drafts, project: project}
      ) do
    with true <-
           context.work_id == request.run.work_id and context.session_id == request.run.session_id,
         true <- RequestIR.Tools.schema_version(request, @tool) == @version,
         :ok <-
           NovelCommon.Contracts.ToolArgumentSchema.validate(
             %{name: @tool, arguments: args},
             RequestIR.Tools.tool_specs(request)
           ),
         {:ok, selector, offset, prior} <- select(args, request),
         {:ok, source, selected} <- resolve_selected(selector, request, context, receipts, drafts),
         {:ok, observation} <- project.(source, selected["view"], offset, call_id),
         source_version = Observation.source_version(Map.put(observation, :type, "observation")),
         true <- is_nil(prior) or prior == source_version do
      content = Map.merge(observation.content, selected)

      content =
        if is_integer(observation.next_offset),
          do:
            Map.put(
              content,
              "next_cursor",
              cursor_ref(request, selected, source_version, observation.next_offset)
            ),
          else: content

      {:ok, %{observation | content: content}}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_delivery_read}
    end
  end

  def read(_, _, _, _), do: {:error, :invalid_delivery_read}

  defp select(%{"cursor" => cursor} = args, request) when map_size(args) == 1 do
    case Enum.find(cursor_pages(request), fn {ref, _, _, _} -> ref == cursor end) do
      {_, selector, offset, version} -> {:ok, selector, offset, version}
      _ -> {:error, :invalid_delivery_read}
    end
  end

  defp select(%{"artifact_ref" => ref} = args, _request)
       when is_binary(ref) and map_size(args) in [1, 2, 3] do
    if Map.keys(args) -- ~w(artifact_ref version_ref view) == [],
      do: {:ok, Map.put_new(args, "view", "content"), 0, nil},
      else: {:error, :invalid_delivery_read}
  end

  defp select(%{"draft_ref" => ref} = args, _) when is_binary(ref) and map_size(args) in [1, 2],
    do: {:ok, Map.put_new(args, "view", "content"), 0, nil}

  defp select(_, _), do: {:error, :invalid_delivery_read}

  defp resolve_selected(%{"draft_ref" => ref} = selector, _, _, _, drafts) do
    if Map.has_key?(drafts, ref),
      do: {:ok, {:draft, ref}, selector},
      else: {:error, :trial_unavailable}
  end

  defp resolve_selected(%{"artifact_ref" => ref} = selector, request, context, receipts, _) do
    entries = entries(request, receipts, context[:material_reference])

    with %{entry: %{"artifact_id" => id}} = item <- Map.get(entries, ref),
         {:ok, original} <- AdoptionRepository.delivery_original(context.work_id, id),
         {:ok, entry, selected} <- read_version(%{item | entry: original}, selector, context),
         true <-
           selected["view"] in ~w(sources result) or
             selected["view"] in content_views(item, selected["version_ref"]) do
      {:ok, {:original, entry}, selected}
    else
      {:error, _} = error -> error
      _ -> {:error, :candidate_detail_unavailable}
    end
  end

  defp read_version(%{entry: entry}, %{"view" => view} = selector, _)
       when view in ~w(sources result) do
    if Map.has_key?(selector, "version_ref"),
      do: {:error, :invalid_delivery_read},
      else: {:ok, entry, selector}
  end

  defp read_version(%{entry: entry, versions: versions}, selector, _)
       when map_size(versions) == 0 do
    if Map.has_key?(selector, "version_ref"),
      do: {:error, :invalid_delivery_read},
      else: {:ok, entry, selector}
  end

  defp read_version(item, selector, context) do
    short = selector["version_ref"] || item.default

    with %{hash: hash, session: session} = choice <- Map.get(item.versions, short),
         {:ok, entry} <-
           if(choice[:structured],
             do: {:ok, AdoptionRepository.structured_read_version(item.entry, choice)},
             else: AdoptionRepository.prose_version(context.work_id, session, item.entry, hash)
           ) do
      {:ok, entry, Map.put(selector, "version_ref", short)}
    else
      {:error, _} = error -> error
      _ -> {:error, :stale_candidate_base}
    end
  end

  # Historical evidence is intentionally not a current material qualification.
  # Only the actual recorded scope is supplied, never the original prose body.
  def history_observation(entry, view, offset, call_id) do
    ref = "artifact:" <> entry["artifact_id"]
    {data, omissions, summary} = delivery_history_data(entry, view)
    facts = [%{"ref" => ref, "data" => data}]

    with {:ok, page} <- MaterialPage.page(facts, offset) do
      {:ok,
       %{
         call_id: call_id,
         status: if(omissions != [], do: "partial", else: page.status),
         source_refs: [],
         versions:
           RequestIR.Observation.version_binding(
             call_id,
             MaterialPage.version({view, facts, omissions})
           ),
         coverage: %{
           "kind" => "delivery_history_range",
           "offset" => page.offset,
           "returned" => page.returned,
           "total" => page.total
         },
         next_offset: page.next_offset,
         omissions: omissions,
         content: %{
           "tool" => "read_delivery",
           "artifact_ref" => ref,
           "view" => view,
           "material_kind" => "delivery_history_" <> view,
           "facts" => page.entries,
           "summary" => summary
         }
       }}
    end
  end

  defp delivery_history_data(entry, "sources") do
    payload = entry["payload"] || %{}
    basis = payload["material_basis"]

    data =
      Map.take(
        entry,
        ~w(title artifact_type source_session_id source_turn_ref source_tool_result_ref revision_source)
      )
      |> Map.merge(Map.take(payload, ~w(material_basis working_design)))

    omissions =
      cond do
        not is_list(basis) or basis == [] ->
          [%{"reason" => "historical_material_detail_unavailable"}]

        is_map(entry["revision_source"]) ->
          [%{"reason" => "inherited_vs_new_selection_not_separately_recorded"}]

        true ->
          []
      end

    {data, omissions, "仅是交付时实际登记的历史依据及工作设计。不能作为本次新的取材或现行事实；没有记录不等于创作时没有参考。"}
  end

  defp delivery_history_data(entry, "result") do
    effect = entry["adopted_effect"] || %{}

    data =
      Map.take(
        entry,
        ~w(title artifact_type pending outcome source_session_id source_turn_ref source_tool_result_ref source_interaction_id source_delivered_at confirmation_ref author_input_ref discussion_reason discussion_only_reason changed_scopes)
      )

    effect_scope =
      Map.take(
        effect,
        ~w(kind mode chapter_id chapter_title draft_ids source_hash character_id memory_id work_id name title type material_versions fulfilled_by changes structure_changes created_objects updated_objects before_version after_version)
      )

    effect_scope =
      Enum.reduce(~w(profile), effect_scope, fn field, acc ->
        if is_map(effect[field]),
          do: Map.put(acc, field <> "_fields", Map.keys(effect[field])),
          else: acc
      end)

    effect_scope =
      if is_map(effect["structure_effect"]) do
        Map.put(
          effect_scope,
          "structure_effect",
          Map.take(
            effect["structure_effect"],
            ~w(kind structure_changes created_objects updated_objects before_version after_version)
          )
        )
      else
        effect_scope
      end

    version = adopted_delivery_version(entry)
    state = NovelDomain.AuthorActionInput.delivery_state(entry)

    data =
      data
      |> then(fn data ->
        if state == "fulfilled_elsewhere", do: Map.delete(data, "outcome"), else: data
      end)
      |> Map.put("decision_state", state)
      |> Map.put("effect_scope", effect_scope)
      |> Map.put("adopted_version", version)

    missing =
      entry["pending"] != true and entry["outcome"] not in ~w(accepted edited_accepted discarded)

    omissions = if missing, do: [%{"reason" => "delivery_disposition_unavailable"}], else: []

    summary =
      cond do
        state == "fulfilled_elsewhere" -> "另有真实提交兑现本稿全部效果；不代表作者采用该原稿。不要重复办理。"
        entry["pending"] == true -> "尚未采用或舍弃，不代表正在等待作者决定。此处不办理任何决定。"
        entry["outcome"] == "discarded" -> "该原稿已舍弃，历史原件保留，不因此回滚正式内容。"
        entry["outcome"] == "edited_accepted" -> "实际采用的是手改版；所列正式落点是当时结果，现行内容另查。"
        entry["outcome"] == "accepted" -> "已按原件采用；所列正式落点是当时结果，现行内容另查。"
        true -> "尚未核实该稿实际处置，不能重做决定。"
      end

    {data, omissions, summary}
  end

  defp adopted_delivery_version(
         %{"artifact_id" => id, "outcome" => "edited_accepted", "edited_content" => body} = entry
       )
       when is_binary(body) do
    if entry["artifact_type"] == "prose_fragment" do
      hash =
        NovelDomain.ProseCandidate.edit_hash(
          Map.take(entry, ~w(edited_content edited_chapter_title))
        )

      %{
        "kind" => "submitted_edit",
        "version_ref" => version_ref("artifact:" <> id, hash)
      }
    else
      structured_adopted_version(entry)
    end
  end

  defp adopted_delivery_version(%{"outcome" => "edited_accepted"} = entry),
    do: structured_adopted_version(entry)

  defp adopted_delivery_version(%{"adopted_effect" => %{"fulfilled_by" => source}}),
    do: %{"kind" => "fulfilled_elsewhere", "source" => source}

  defp adopted_delivery_version(%{
         "artifact_id" => id,
         "outcome" => "accepted",
         "payload" => %{"body" => body}
       })
       when is_binary(body),
       do: %{
         "kind" => "original",
         "version_ref" =>
           version_ref(
             "artifact:" <> id,
             NovelDomain.ProseCandidate.body_hash(body)
           )
       }

  defp adopted_delivery_version(%{"outcome" => "accepted"} = entry) do
    case structured_result_ref(entry, "original") do
      nil -> %{"kind" => "original"}
      ref -> %{"kind" => "original", "version_ref" => ref}
    end
  end

  defp adopted_delivery_version(_), do: nil

  defp structured_adopted_version(entry) do
    case structured_result_ref(entry, "adopted_edit") do
      nil -> %{"kind" => "edited", "version_status" => "detail_unverified"}
      ref -> %{"kind" => "edited", "version_ref" => ref}
    end
  end

  defp structured_result_ref(%{"artifact_id" => id, "work_id" => work} = entry, kind)
       when is_binary(id) and is_binary(work) do
    with {:ok, exact} <- AdoptionRepository.delivery_context(entry["work_id"], id),
         {hash, _} <-
           Enum.find(
             AdoptionRepository.structured_version_choices(
               entry["work_id"],
               [entry["source_session_id"]],
               exact
             ),
             fn {_, choice} -> choice.source["kind"] == kind end
           ) do
      version_ref("artifact:" <> id, hash)
    else
      _ -> nil
    end
  end

  defp structured_result_ref(_, _), do: nil
end
