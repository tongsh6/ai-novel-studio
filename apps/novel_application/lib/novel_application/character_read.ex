defmodule NovelApplication.CharacterRead do
  @moduledoc "现役人物身份查找及指定人物长期资料：只从已供应身份选择人，目录和原文材料资格分开。"
  alias NovelApplication.{ArchiveReadBasis, MaterialPage, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.{Observation, Scope}
  alias NovelPersistence.{CreativeMaterialRepo, WorkArchiveRepo}
  alias NovelPersistence.Schemas.Character

  @find "find_characters"
  @profile "read_character_profile"
  @experiences "read_character_experiences"
  @topics ~w(identity background motives values behavior voice biography)

  def spec(tool, request \\ nil) when tool in [@find, @profile, @experiences] do
    cursors = cursors(tool, request)

    {props, required, description} =
      case tool do
        @find ->
          {%{
             "query" => %{
               "type" => "string",
               "minLength" => 1,
               "description" => "一次填一个姓名、别名或称呼，只按字面查目录和已有称呼线索。省略时浏览名单。"
             }
           }, [],
           "在本书人物名单里找人，区分同名、别名、已有身份和尚无小传。facts 供选择人物；clues 仅为原文称呼及出处，不授予身份或写入资格。不能因没有命中另建人物；查正文其他出现位置用 search_prose/read_chapter。"}

        @experiences ->
          {%{
             "chapter_ref" => %{
               "type" => "string",
               "minLength" => 1,
               "description" => "可选：实际正式章 chapter:ref，只限定材料出处，不代表故事发生时点。"
             },
             "query" => %{
               "type" => "string",
               "minLength" => 1,
               "description" => "可选：原称、原句、概括或纠正文字中的一个词句，仅查已有整理。"
             }
           }, [],
           "查本书已有的人物经历及言行出处。facts 按章列出有效 passages 和已撤下的 rejected_attributions。authority 区分归属裁决来自 AI 或作者，event_source 区分 AI 概括与作者原话，author_operations 表明该处当前允许的作者归属操作，summary_editable 表明是否有独立可更正的 AI 概括。按章或整理文字查，不凭姓名认定正式身份、同章推定共同参与或以目录顺序代替故事先后。只有现有记录、不是全书覆盖；核实际动作、听闻、条件和进展时回读原章。AI 误归用 retract_ai_attribution，作者纠正用 apply_author_attribution，概括失真且仍可独立改动时用 correct_character_passage_summary。"}

        @profile ->
          targets = targets(request)

          ref = %{
            "type" => "string",
            "minLength" => 1,
            "description" => "选本次实际认准的人物引用；不填姓名、言行记录或取材编号。"
          }

          ref =
            if targets == %{},
              do: Map.update!(ref, "description", &(&1 <> " 当前尚无可选身份，先查 find_characters。")),
              else:
                ref
                |> Map.put("enum", Map.keys(targets))
                |> Map.update!("description", &(&1 <> " 可选人物（数据）" <> Jason.encode!(targets)))

          {%{
             "character_ref" => ref,
             "topics" => %{
               "type" => "array",
               "minItems" => 1,
               "uniqueItems" => true,
               "items" => %{"enum" => @topics},
               "description" =>
                 "只选有关主题：identity 身份，background 来历，motives 动机，values 价值，behavior 行动习惯，voice 声口，biography 小传。省略查已有全部长期资料。"
             }
           }, ["character_ref"],
           "查已认准的一位人物的长期设定、正式小传和有出处的整理。summary 是正式小传原文，derived_summary 是 AI 整理，decision_preview 只是取舍定位线索；核作者最新原意与条件用 read_author_decisions。没有分项时按原文理解，不推断不存在。完整正式资料才可作小传修订依据；读另一人不会改变稿件目标。"}
      end

    cursor_props =
      %{
        "cursor" => %{
          "type" => "string",
          "enum" => Map.keys(cursors),
          "description" => "只传上页真实 next_cursor，换条件重新查。可续读（数据）" <> Jason.encode!(cursors)
        }
      }

    branches =
      [shape(props, required)] ++
        if(cursors == %{}, do: [], else: [shape(cursor_props, ["cursor"])])

    %{
      name: tool,
      schema_version: tool <> "/v1",
      description: description,
      input_schema:
        shape(if(cursors == %{}, do: props, else: Map.merge(props, cursor_props)), [])
        |> Map.put("oneOf", branches)
    }
  end

  defp shape(props, required),
    do: %{
      "type" => "object",
      "properties" => props,
      "required" => required,
      "additionalProperties" => false
    }

  defp targets(%RequestIR{supply: %{}, run: %{work_id: _}} = request) do
    direction = Scope.current_work_direction(RequestIR.supplied_messages(request)) || %{}

    facts =
      Enum.flat_map(Observation.usable_observations(request), fn obs ->
        List.wrap(obs.content["facts"])
      end) ++ List.wrap(direction["decisions"])

    locators =
      for obs <- Observation.visible_observations(request),
          obs.status == "stale",
          ref <- obs.source_refs,
          is_binary(ref) and String.starts_with?(ref, "character:"),
          into: %{},
          do: {ref, ref}

    Enum.reduce(facts, locators, fn
      %{"ref" => "character:" <> _ = ref, "data" => %{"name" => name}}, acc ->
        Map.put(acc, ref, name)

      %{"data" => %{"subject" => %{"ref" => "character:" <> _ = ref} = person}}, acc ->
        Map.put(acc, ref, person["name"] || ref)

      _, acc ->
        acc
    end)
  end

  defp targets(_), do: %{}

  defp cursors(tool, %RequestIR{supply: %{}} = request) do
    for obs <- Observation.usable_observations(request),
        %{"tool" => ^tool, "next_cursor" => cursor, "selector" => selector} <- [obs.content],
        is_binary(cursor),
        into: %{},
        do: {cursor, selector}
  end

  defp cursors(_, _), do: %{}

  def read(tool, work, args, %RequestIR{supply: %{}, run: %{work_id: work}} = request, call_id)
      when tool in [@find, @profile, @experiences] do
    with true <- RequestIR.Tools.schema_version(request, tool) == tool <> "/v1",
         {:ok, selector, offset, prior} <- selection(tool, args, request),
         {:ok, entries} <- entries(work, tool, selector),
         version = MaterialPage.version(entries),
         true <- (is_nil(prior) or prior == version) || {:error, :character_read_changed},
         {:ok, page} <- MaterialPage.page(entries, offset) do
      {:ok, observation(tool, page, selector, version, request, call_id)}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_character_read}
    end
  end

  def read(_, _, _, _, _), do: {:error, :invalid_character_read}

  def version(work, tool, selector) do
    with {:ok, entries} <- entries(work, tool, selector),
         do: {:ok, MaterialPage.version(entries)}
  end

  defp selection(tool, %{"cursor" => cursor} = args, request)
       when map_size(args) == 1 and is_binary(cursor) do
    case Enum.find(Observation.usable_observations(request), fn obs ->
           obs.content["tool"] == tool and obs.content["next_cursor"] == cursor
         end) do
      %{content: %{"selector" => selector}, next_offset: offset} = obs when is_integer(offset) ->
        {:ok, selector, offset, Observation.source_version(obs)}

      _ ->
        {:error, :invalid_character_cursor}
    end
  end

  defp selection(@find, args, _) do
    case args do
      %{} when map_size(args) == 0 ->
        {:ok, args, 0, nil}

      %{"query" => q} when map_size(args) == 1 and is_binary(q) ->
        if String.trim(q) != "",
          do: {:ok, %{"query" => String.trim(q)}, 0, nil},
          else: {:error, :invalid_character_read}

      _ ->
        {:error, :invalid_character_read}
    end
  end

  defp selection(@profile, %{"character_ref" => ref} = args, request) do
    topics = args["topics"]

    valid_topics =
      not Map.has_key?(args, "topics") or
        (is_list(topics) and topics != [] and topics -- @topics == [] and
           Enum.uniq(topics) == topics)

    if Map.keys(args) -- ~w(character_ref topics) == [] and valid_topics and
         Map.has_key?(targets(request), ref),
       do: {:ok, args, 0, nil},
       else: {:error, :invalid_character_target}
  end

  defp selection(@experiences, args, _) when is_map(args) do
    valid_chapter =
      not Map.has_key?(args, "chapter_ref") or
        match?("chapter:" <> _ = ref when byte_size(ref) > 8, args["chapter_ref"])

    query = args["query"]

    valid_query =
      not Map.has_key?(args, "query") or (is_binary(query) and String.trim(query) != "")

    if Map.keys(args) -- ~w(chapter_ref query) == [] and valid_chapter and valid_query do
      selector = if is_binary(query), do: Map.put(args, "query", String.trim(query)), else: args
      {:ok, selector, 0, nil}
    else
      {:error, :invalid_character_read}
    end
  end

  defp selection(_, _, _), do: {:error, :invalid_character_read}

  defp entries(work, @find, selector) do
    query = selector["query"]

    with {:ok, snapshot} <- WorkArchiveRepo.character_read_snapshot(work, nil, query) do
      settings = Map.new(snapshot.settings, &{&1.id, &1})
      names = MapSet.new(snapshot.profiles, & &1.id)

      candidates =
        Enum.map(snapshot.profiles, fn person ->
          identity(person.id, identity_data(person, settings[person.id]))
        end) ++
          for person <- snapshot.settings, not MapSet.member?(names, person.id) do
            identity(person.id, identity_data(nil, person))
          end

      matched =
        candidates
        |> Enum.filter(fn %{"data" => data} ->
          is_nil(query) or
            Enum.any?(
              [data["name"], data["decision_name"] | List.wrap(data["aliases"])],
              fn name ->
                is_binary(name) and String.contains?(name, query)
              end
            )
        end)
        |> Enum.sort_by(&{get_in(&1, ["data", "name"]), &1["ref"]})

      clues = Enum.map(snapshot.clues, &Map.put(&1, "kind", "clue"))
      {:ok, matched ++ clues}
    end
  end

  defp entries(work, @profile, %{"character_ref" => "character:" <> id} = selector) do
    with {:ok, snapshot} <- WorkArchiveRepo.character_read_snapshot(work, id, nil),
         profile = Enum.find(snapshot.profiles, &(&1.id == id)),
         setting = Enum.find(snapshot.settings, &(&1.id == id)),
         true <- not is_nil(profile) or not is_nil(setting) do
      {:ok, [profile_fact(profile, setting, selector["topics"] != ["identity"])]}
    else
      {:error, _} = error -> error
      _ -> {:error, :invalid_character_target}
    end
  end

  defp entries(work, @experiences, selector) do
    with {:ok, {_, entries}} <- experience_snapshot(work, selector), do: {:ok, entries}
  end

  defp entries(_, _, _), do: {:error, :invalid_character_read}

  @doc "同一读口与纠正使用同一过滤范围、事实版本，不从姓名建立身份关联。"
  def experience_snapshot(work, selector) when is_map(selector) do
    with {:ok, {records, entries}} <-
           WorkArchiveService.passage_snapshot(work, selector["chapter_ref"], selector["query"]) do
      entries = Enum.map(entries, &Map.put(&1, "material_version", MaterialPage.version(&1)))
      {:ok, {records, entries}}
    end
  end

  @doc "将实际已供给的现行或已撤下的一处归属定位到当前同版完整出处。"
  def supplied_experience(
        %RequestIR{supply: %{}, run: %{work_id: work}} = request,
        work,
        target,
        observation_ref \\ nil
      )
      when is_binary(target) do
    Enum.find_value(Observation.usable_observations(request), :invalid, fn reading ->
      with %{"tool" => @experiences, "selector" => selector, "facts" => facts} <- reading.content,
           true <- is_nil(observation_ref) or Observation.identity(reading) == observation_ref,
           %{"ref" => chapter_ref} <- Enum.find(facts, &supplied_passage?(&1, target)),
           {:ok, _, _} <- ArchiveReadBasis.asset_refs(request, reading, chapter_ref),
           {:ok, {records, entries}} <- experience_snapshot(work, selector),
           version = MaterialPage.version(entries),
           true <- Observation.source_version(reading) == version,
           %{passage: %{"ref" => ^target}} = record <-
             Enum.find(records, &(&1.passage["ref"] == target)) do
        {:ok, record, records, version}
      else
        _ -> nil
      end
    end)
  end

  defp supplied_passage?(%{"data" => data}, target) do
    Enum.any?(
      (data["passages"] || []) ++ (data["rejected_attributions"] || []),
      &(&1["ref"] == target)
    )
  end

  defp supplied_passage?(%{"path" => [kind, index, "ref"], "value" => target}, target)
       when kind in ["passages", "rejected_attributions"] and is_integer(index), do: true

  defp supplied_passage?(_, _), do: false

  @doc "只投影真实身份和所读原件；未取得完整正式小传版本的资料不授予文学材料资格。"
  def profile_fact(profile, setting, complete) do
    base = identity_data(profile, setting)

    data =
      if complete do
        data = Map.merge(base, if(profile, do: Character.profile_values(profile), else: %{}))

        if setting && is_binary(setting.sketch),
          do: Map.put(data, "derived_summary", setting.sketch),
          else: data
      else
        base
      end

    fact = identity((profile || setting).id, data)

    if complete and profile,
      do: Map.put(fact, "material_version", CreativeMaterialRepo.version("character", profile)),
      else: fact
  end

  defp identity(id, data), do: %{"kind" => "person", "ref" => "character:" <> id, "data" => data}

  defp identity_data(profile, setting) when is_map(profile) do
    data =
      profile
      |> Map.take([:name, :role, :narrative_role, :aliases])
      |> RequestIR.json_value()
      |> Map.put("profile_state", "written")

    if setting,
      do:
        Map.merge(data, %{
          "decision_name" => setting.name,
          "decision_count" => setting.count,
          "decision_preview" => setting.preview
        }),
      else: data
  end

  defp identity_data(nil, setting) do
    %{
      "name" => setting.name,
      "profile_state" => "unwritten",
      "decision_count" => setting.count,
      "decision_preview" => setting.preview
    }
  end

  @doc "将实际分页投影为单一人物读取或目录观察，与模型实发格式一致。"
  def observation(tool, page, selector, version, request, call_id) do
    {clues, people} = Enum.split_with(page.entries, &(&1["kind"] == "clue"))
    facts = Enum.map(people, &Map.delete(&1, "kind"))

    content = %{
      "tool" => tool,
      "selector" => selector,
      "facts" => facts,
      "summary" => summary(tool, selector, facts, clues, page)
    }

    content =
      if tool == @find,
        do:
          Map.merge(content, %{
            "clues" => Enum.map(clues, & &1["data"]),
            "clue_scope" =>
              if(is_binary(selector["query"]),
                do: "existing_verified_name_clues",
                else: "not_requested"
              )
          }),
        else: content

    content =
      if page.next_offset do
        cursor =
          "character-page:" <>
            MaterialPage.version(
              {tool, request.run.work_id, request.run.session_id, selector, version,
               page.next_offset}
            )

        Map.put(content, "next_cursor", cursor)
      else
        content
      end

    refs =
      for %{"ref" => ref, "data" => _} = fact <- facts do
        if fact["material_version"],
          do: Map.take(fact, ["ref", "material_version"]),
          else: %{"ref" => ref}
      end

    %{
      call_id: call_id,
      status: page.status,
      source_refs: refs,
      next_offset: page.next_offset,
      versions: Observation.version_binding(call_id, version),
      coverage: %{
        "kind" => "character_read_range",
        "offset" => page.offset,
        "returned" => page.returned,
        "total" => page.total
      },
      content: content
    }
  end

  defp summary(@find, selector, facts, clues, page) do
    base =
      cond do
        facts == [] and clues == [] ->
          "本页未找到相应记录。不能据此认定没有这个人物或另建人物。"

        facts == [] ->
          "这里只有书中称呼与出处，不证明人物身份或长期别名。"

        is_binary(selector["query"]) and length(facts) > 1 ->
          "这里有多个可能对象。按身份线索或出处分清所指，不用第一条代替作者所指。"

        true ->
          "目录只供选择人物，不是已经读过小传。"
      end

    base <> continuation_hint(page)
  end

  defp summary(@experiences, _selector, facts, _, page) do
    base =
      if facts == [],
        do: "所查范围没有相应整理，并不代表正文没有此人或经历。",
        else: "按实际出处查阅整理；姓名不等同正式身份，同章不证明共同参与。event 及原文性质分别核对。"

    base <> continuation_hint(page)
  end

  defp summary(@profile, selector, facts, _, page) do
    base =
      if Enum.any?(facts, &(get_in(&1, ["data", "profile_state"]) == "unwritten")),
        do: "该身份已存在，尚无正式小传。沿人物引用核作者取舍；缺小传不等于新人。",
        else: "只按实际返回的正式字段、小传原文和独立整理理解。未有结构化主题的资料仍为未知，作者决定原话需从 read_author_decisions 核对。"

    base =
      if selector["topics"] == ["identity"],
        do: base <> " 本次只查身份，未读完整小传。",
        else: base

    base <> continuation_hint(page)
  end

  defp continuation_hint(page) do
    if page.next_offset, do: " 还有材料未读；只传 next_cursor 沿同版继续。", else: ""
  end
end
