defmodule NovelApplication.DeliveryRead do
  @moduledoc "Native exact delivery reading. Only actual supplied locators and same-goal continuations are callable."
  alias NovelApplication.MaterialPage
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelPersistence.AdoptionRepository

  @tool "read_delivery"
  @version @tool <> "/v4"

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

    shapes =
      Enum.map(entries, fn {ref, item} ->
        versions = Map.keys(item.versions)
        require_version = length(versions) > 1 and is_nil(item.default)

        base = %{
          "type" => "object",
          "properties" => %{"artifact_ref" => %{"type" => "string", "enum" => [ref]}},
          "required" => ["artifact_ref"],
          "additionalProperties" => false
        }

        if length(versions) > 1 do
          base
          |> put_in(["properties", "version_ref"], %{"type" => "string", "enum" => versions})
          |> Map.update!("required", fn fields ->
            if require_version, do: fields ++ ["version_ref"], else: fields
          end)
        else
          base
        end
      end) ++
        for field <- ~w(draft_ref cursor), Map.has_key?(properties, field) do
          %{
            "type" => "object",
            "properties" => %{field => Map.fetch!(properties, field)},
            "required" => [field],
            "additionalProperties" => false
          }
        end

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
                "如回执有 next_cursor，续读只传 cursor，不拼接不同稿或版本。",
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
      versions =
        AdoptionRepository.prose_version_choices(
          work,
          [session, entry["source_session_id"]],
          entry
        )

      versions = Map.new(versions, fn {hash, choice} -> {version_ref(ref, hash), choice} end)

      selected =
        if is_map(material) and material["candidate_ref"] == ref and
             is_binary(material["version"]),
           do: version_ref(ref, material["version"])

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

      {ref, %{entry: entry, versions: versions, default: default, label: label}}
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
        selector = Map.take(obs.content, ~w(artifact_ref draft_ref version_ref)),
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
         {:ok, observation} <- project.(source, offset, call_id),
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
       when is_binary(ref) and map_size(args) in [1, 2] do
    if Map.keys(args) -- ~w(artifact_ref version_ref) == [],
      do: {:ok, args, 0, nil},
      else: {:error, :invalid_delivery_read}
  end

  defp select(%{"draft_ref" => ref} = args, _) when is_binary(ref) and map_size(args) == 1,
    do: {:ok, args, 0, nil}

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
         {:ok, entry, selected} <- read_version(%{item | entry: original}, selector, context) do
      {:ok, {:original, entry}, selected}
    else
      {:error, _} = error -> error
      _ -> {:error, :candidate_detail_unavailable}
    end
  end

  defp read_version(%{entry: entry, versions: versions}, selector, _)
       when map_size(versions) == 0 do
    if Map.has_key?(selector, "version_ref"),
      do: {:error, :invalid_delivery_read},
      else: {:ok, entry, selector}
  end

  defp read_version(item, selector, context) do
    short = selector["version_ref"] || item.default

    with %{hash: hash, session: session} <- Map.get(item.versions, short),
         {:ok, entry} <-
           AdoptionRepository.prose_version(context.work_id, session, item.entry, hash) do
      {:ok, entry, Map.put(selector, "version_ref", short)}
    else
      {:error, _} = error -> error
      _ -> {:error, :stale_candidate_base}
    end
  end
end
