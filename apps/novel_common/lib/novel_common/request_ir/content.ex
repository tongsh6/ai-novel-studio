defmodule NovelCommon.RequestIR.Content do
  @moduledoc """
  从已供应的结构生成共享消息内容。保留作者字节、来源、整理范围和工具结果，
  供上下文整理和各供应商的请求投影直接使用。这里不选择协议或执行工具。
  """

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage

  @doc "发言序号只由这一次请求实际带上的作者消息决定。"
  def author_source_labels(request) do
    request
    |> MessageCoverage.author_sources()
    |> Enum.map(& &1.ref)
    |> Enum.uniq()
    |> Enum.with_index(1)
    |> Map.new()
  end

  @doc "Render the current author submission's provenance without repeating its text."
  def author_source_text(message, %{context_scope: :session, run: run}, labels) do
    with %{ref: ref} <- MessageCoverage.author_source(message, run),
         {:ok, ordinal} <- Map.fetch(labels, ref) do
      facts = Map.get(message, :author_turn, %{})
      kind = facts["kind"]

      label = Enum.join(Enum.reject(["发言#{ordinal}", author_kind(kind)], &is_nil/1), "　")

      related =
        case Map.fetch(labels, facts["prior_author_ref"]) do
          {:ok, related_ordinal} ->
            ["提交时正在处理的发言　发言#{related_ordinal}"]

          :error ->
            []
        end

      question =
        if is_binary(facts["question_ref"]) do
          label = if kind == "inquiry", do: "追问原题", else: "所答原题"
          [label <> "　" <> facts["question_ref"]]
        else
          []
        end

      # Present the current business reference separately; current tools still consume its exact value.
      Enum.join(["【应用数据 · 作者原文来源】", label, "来源引用　" <> ref] ++ related ++ question, "\n")
    else
      _ -> nil
    end
  end

  def author_source_text(_message, _request, _labels), do: nil

  defp author_kind("start"), do: "主对话"
  defp author_kind("steer"), do: "主对话补充"
  defp author_kind("inquiry"), do: "主对话补充"
  defp author_kind("free_text"), do: "自由答复"
  defp author_kind("choice"), do: "题内点选"
  defp author_kind(_), do: nil

  @doc "拼接消息中的文本块（作者消息保持原字节；不插入分隔符）。"
  def text_of(blocks) when is_list(blocks) do
    blocks
    |> Enum.filter(&(Map.get(&1, :type) == "text"))
    |> Enum.map_join("", &Map.get(&1, :text, ""))
  end

  def text_of(_blocks), do: ""

  @doc "非作者消息投影时的 provenance 标记（VS-00L §6.1：作者原话永远独立）。"
  def provenance_header(kind), do: "【应用数据 · #{kind} · 非作者原话】\n"

  @doc "所有 Provider 共用的版本化 scope 供给；资格更新不重复主动 Base。"
  def scope_update_text(message) do
    header = scope_header(message)
    body = scope_body(Map.get(message, :blocks, []))

    header <>
      "版本：" <>
      Jason.encode!(RequestIR.json_value(Map.get(message, :versions, %{}))) <>
      "\n来源：" <>
      Jason.encode!(RequestIR.json_value(Map.get(message, :source_refs, []))) <>
      "\n" <> body
  end

  defp scope_body([%{type: "scope", content: %{"current_work_direction" => direction} = content}]) do
    text =
      direction["text"] ||
        "【应用数据 · 当前作品与创作方向】\n当前正式方向未能核实，请按现有档案入口重新查证，不沿用旧快照。"

    sources =
      for fact <-
            [direction["profile"], direction["outline"]] ++
              List.wrap(direction["rules"]) ++ List.wrap(direction["decisions"]),
          is_map(fact),
          do: Map.take(fact, ["ref", "material_version"])

    manuscript = content["current_manuscript_text"]
    review = get_in(content, ["current_prose_review", "text"])

    content =
      content
      |> Map.drop([
        "current_work_direction",
        "current_manuscript_text",
        "current_manuscript_selection",
        "current_prose_review"
      ])
      |> Map.put("current_work_direction_sources", sources)
      |> Map.put("same_version_observations", Map.get(direction, "already_supplied", []))

    Enum.join(Enum.reject([Jason.encode!(content), text, manuscript, review], &is_nil/1), "\n\n")
  end

  defp scope_body([%{type: "scope", content: content}]), do: Jason.encode!(content)

  defp scope_header(%{versions: %{"change_reason" => "observation_qualification_changed"}}),
    do: "【应用数据 · scope_update · 仅更新观察资格，不替换当前主动范围或授权；版本号不跨运行排序】\n"

  defp scope_header(%{versions: %{"change_reason" => "prose_delivery_committed"}}),
    do: "【应用数据 · 同版复核后实际交付】\n作者可读这份原件。交稿不等于入书。\n"

  defp scope_header(%{versions: %{"change_reason" => "author_decision_committed"}} = message) do
    facts =
      case message.blocks do
        [%{content: %{"author_decisions" => rows}}] -> rows
        _ -> []
      end

    fulfillment =
      if Enum.any?(facts, &is_binary(get_in(&1, ["adopted_effect", "fulfilled_by"]))) do
        "fulfilled_elsewhere 或 fulfilled_by 表示另有实际提交已兑现整稿，不是作者采用此稿。"
      else
        ""
      end

    "【应用数据 · 已提交的作者动作、取舍与交付处置结果 · 仅为历史动作及当时效果，不是当前版本或新授权。未记录的操作未知】\n" <>
      fulfillment <>
      if(fulfillment == "", do: "", else: "\n")
  end

  defp scope_header(%{versions: %{"change_reason" => "run_transition_committed"}}),
    do:
      "【应用数据 · 当前作者委托】\n已提交的运行状态变化和已核实的进度，只对应所指原委托。已交稿和正式处置分别查原件及回执。模型回复结束不等于作者目标达成，本记录不授予新权限。\n"

  defp scope_header(%{versions: %{"change_reason" => "author_question_resolved"}}),
    do: "【应用数据 · 当前作者委托】\n已提交的问题裁决或关闭事实，与原问题及真实提交绑定，不是新授权。\n"

  defp scope_header(%{blocks: [%{content: %{"historical_origin" => _}}]}),
    do: "【应用数据 · scope_update · 历史操作材料 · 非当前授权】\n"

  defp scope_header(%{
         blocks: [%{content: %{"context" => %{"material" => %{"candidate_ref" => _}}}}]
       }),
       do: "【应用数据 · 作者实际提交的附稿 · 当时范围，不等于当前委托或新授权】\n"

  defp scope_header(message) do
    if get_in(message, [:versions, "change_reason"]) == MessageCoverage.question_progress() do
      "【应用数据 · 当前作者委托】\n问答进度：仅描述当时的处理范围，不替换创作目标或新增授权。\n"
    else
      "【应用数据 · scope_update · 后续范围更新优先；版本号不跨运行排序】\n"
    end
  end

  @doc """
  压缩 checkpoint 投影文本：显式携带覆盖范围与省略声明（I-ART-7），
  不把不可见截断当成正常历史。
  """
  def checkpoint_text(blocks, locator \\ nil)

  def checkpoint_text(blocks, locator) when is_list(blocks) do
    case Enum.find(blocks, &(Map.get(&1, :type) == "checkpoint")) do
      nil ->
        text_of(blocks)

      block ->
        omissions =
          case Map.get(block, :omissions, []) do
            [] -> ""
            list -> "省略：" <> Enum.join(list, "; ") <> "\n"
          end

        checkpoint_coverage_text(block, locator) <>
          omissions <> Map.get(block, :summary, "")
    end
  end

  def checkpoint_text(_blocks, _locator), do: ""

  # Coverage and evidence remain in the canonical checkpoint. A trusted
  # session coordinate makes the exact record independently retrievable.
  defp checkpoint_coverage_text(block, %{run_id: _, run_sequence: _} = locator) do
    covers = block.covers

    descriptor = %{
      tool_exchanges: length(Map.get(covers, :call_ids, [])),
      message_count: length(Map.get(covers, :message_refs, [])),
      turn_range: Map.get(covers, :turn_range),
      read_request: %{
        tool: "session_message_read",
        arguments: Map.put(locator, :offset, 0)
      }
    }

    "【应用数据 · checkpoint · 覆盖摘要】\n" <>
      Jason.encode!(descriptor) <>
      "\n范围仅表示包围回合，不是精确选择器。按 read_request 分页读取原整理记录及 covered_sources；" <>
      "目录 locator 定位原消息，不是已读原文、当前材料资格或授权。\n"
  end

  defp checkpoint_coverage_text(block, nil) do
    covers = block |> Map.fetch!(:covers) |> RequestIR.json_value() |> Jason.encode!()

    "【应用数据 · checkpoint · 覆盖 #{covers}】\n" <>
      "来源：" <>
      Jason.encode!(RequestIR.json_value(Map.get(block, :source_refs, []))) <>
      "\n版本：" <>
      Jason.encode!(RequestIR.json_value(Map.get(block, :versions, %{}))) <> "\n"
  end

  @doc "原生工具结果统一七字段视图；typed 事实与当时恢复快照仍由 canonical 块持有。"
  def structured_content(block) do
    block = RequestIR.json_value(block)

    payload =
      case block do
        %{"type" => "observation", "status" => status} ->
          ok? = status in ["ok", "partial", "truncated"]

          result_envelope(
            block,
            ok?,
            if(ok?, do: nil, else: status),
            if(ok?, do: nil, else: result_text(block["content"], "summary")),
            RequestIR.Observation.identity(block)
          )

        _ ->
          block
      end

    Jason.encode!(payload)
  end

  defp result_envelope(block, ok?, error_code, message, observation_ref) do
    %{
      ok: ok?,
      data: result_data(block),
      error_code: error_code,
      message: message,
      retryable: block["retryable"],
      observation_ref: observation_ref,
      budget_after: block["budget_after"]
    }
  end

  # Each author-decision fact is sent once, in its actual category, with the cursor as the only continuation coordinate.
  defp result_data(%{"content" => %{"prose_review_snapshot" => _} = content} = block) do
    result_data(Map.put(block, "content", Map.delete(content, "prose_review_snapshot")))
  end

  defp result_data(
         %{"content" => %{"tool" => "read_author_decisions", "facts" => facts} = content} = block
       ) do
    categories =
      for view <- ~w(decisions later history),
          get_in(block, ["coverage", "views", view, "status"]) != "not_queried",
          into: %{} do
        {view, for(fact <- facts, fact["view"] == view, do: Map.delete(fact, "view"))}
      end

    data = block |> Map.drop(~w(call_id retryable budget_after next_offset))

    data =
      Map.put(
        data,
        "content",
        content |> Map.drop(~w(facts next_cursor)) |> Map.merge(categories)
      )

    if is_binary(content["next_cursor"]),
      do: Map.put(data, "next_cursor", content["next_cursor"]),
      else: data
  end

  # The model-facing read contracts expose only the actual continuation token.
  # Canonical offsets and material coverage remain available to qualification.
  defp result_data(%{"content" => %{"tool" => tool} = content} = block)
       when tool in ~w(read_archive read_chapter search_prose session_message_read find_characters read_character_profile read_character_experiences read_world_rules read_writing_rules search_deliveries read_delivery) do
    data =
      block
      |> Map.drop(~w(call_id retryable budget_after next_offset))
      |> Map.put("content", Map.drop(content, ~w(next_offset next_cursor)))

    if is_binary(content["next_cursor"]),
      do: Map.put(data, "next_cursor", content["next_cursor"]),
      else: data
  end

  defp result_data(block), do: Map.drop(block, ~w(call_id retryable budget_after))

  defp result_text(value, key) when is_map(value) do
    case Map.get(value, key) do
      text when is_binary(text) -> text
      _ -> nil
    end
  end

  defp result_text(_value, _key), do: nil
end
