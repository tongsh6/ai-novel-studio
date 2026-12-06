defmodule NovelApplication.ExplorationService do
  @moduledoc """
  CP5 探索内部翼：判断循环的按需只读检索面（ADR-0025 §5a）。

  原子工具按**数据面**组织（组合归模型，app 不预制用途）：

  - `prose_search`  已采纳正文全文检索（FTS5 trigram；选型结论见 UA01 CP5a）
  - `chapter_read`  按章名读已采纳正文（阅读投影同源）
  - `archive_read`  作品档案面读取（profile/characters/foreshadowing/rules/stats）
  - `memory_recall` 治理记忆检索

  全部包既有服务 API（`ProseSearchRepo` / `ReadingProjectionService` /
  `WorkArchiveService` / `MemoryManagementService`），不建平行读路径。观察
  summary 是检索结果的机械渲染（结构词家族 + 出处 refs），不产生系统代笔叙述。
  """

  alias NovelApplication.{
    ChapterDisplay,
    ChapterListBudget,
    MemoryManagementService,
    ReadingProjectionService,
    SessionMessageRead,
    TurnInteractionService,
    WorkArchiveService
  }

  alias NovelDomain.{ProseFormatting, ProseWordCount}

  alias NovelPersistence.{
    LocalizedRevision,
    ProseSearchRepo,
    ReadingProjectionRepo,
    WorkSessionRepo
  }

  # 观察 v2（B24）：基础形状不变（tool/query/summary/refs），chapter_read 观察
  # additive 携带续读/身份元数据（I-EXPLORE-READ-3/7/9）。
  #
  # B28 T4 R10（观察分类）：`outcome` 区分「检索完成的观察」与「工具失败」——
  # target_not_found / ambiguous_target / invalid_query / empty_content / empty_result
  # 都是**已完成**的只读检索结果（informational），不得渲染为「检索未完成」；
  # `:failed` 只由调用方在工具执行出错时标记。`facts` 是澄清派生用的机械事实
  # （章数/命中数/字符数），只进 developer 面，作者面仍只用 activity_summary。
  @type observation_outcome ::
          :observed
          | :partial
          | :empty_result
          | :target_not_found
          | :ambiguous_target
          | :invalid_query
          | :empty_content
          | :out_of_range
          | :end_of_content
          | :failed

  @type observation :: %{
          required(:tool) => String.t(),
          required(:query) => String.t(),
          required(:summary) => String.t(),
          required(:refs) => [String.t()],
          optional(:versions) => %{String.t() => pos_integer() | String.t()},
          optional(:draft_version_facts) => map(),
          optional(:coverage) => map(),
          optional(:omissions) => [String.t()],
          required(:outcome) => observation_outcome(),
          required(:facts) => map(),
          optional(:activity_summary) => String.t(),
          optional(:chapter_ref) => String.t(),
          optional(:chapter_seq) => integer() | nil,
          optional(:next_offset) => non_neg_integer() | nil,
          optional(:prose_total_chars) => non_neg_integer(),
          optional(:prose_range) => %{start: pos_integer(), end: non_neg_integer()} | nil,
          optional(:source_hash) => String.t(),
          optional(:prose_byte_range) => %{start: non_neg_integer(), end: non_neg_integer()},
          optional(:target_segments) => [map()]
        }

  @observation_statuses %{
    "failed" => "unavailable",
    "partial" => "partial",
    "truncated" => "truncated",
    "stale" => "stale"
  }
  @summary_max_chars 1500
  # B24（I-EXPLORE-READ-2）：观察 v2 分段预算——设计态材料另计上限，正文单页 6000
  # 字符。旧口径把三段拼成一条 1500 clip，设计态材料加料后正文只剩 216/4398 字
  # （2026-10-23 stage 实锤），故计划/摘要不再与正文共享同一条预算。
  @chapter_page_chars 6000
  @adoption_page_size 3

  @catalog [
    %{
      tool: "prose_search",
      query_help: "检索词（人物、物件、事件等正文用语）",
      description:
        "全文检索已采纳正文，返回有界命中章节集合及字面匹配位置、片段、more_chapters 和 read_request；不是完整正文或作者历史原话。按实际 read_request 读取相关章节，比较来源、内容及版本后自主判断；无须按命中数量确认，仅确有未决歧义或合法来源缺失才澄清。"
    },
    %{
      tool: "chapter_read",
      # I-EXPLORE-READ-7：章标识作品无关——query 是作品目录里的真实章标题，不假设
      # 任何编号格式；长章分页，续读用 JSON offset（I-EXPLORE-READ-3）。
      query_help:
        ~s(从 prose_search 的 read_request 或 archive_read 的 chapters 目录取得真实章身份；复制真实标题，或 JSON {"chapter_ref":"<ref>","offset":0}；续读采用 next_offset),
      description:
        "读取某一章的设计计划、章摘要与当前已采纳正文（长章分页，按观察内【续读】继续）。draft_version_facts 给出当前稿的采纳状态；versions 是一致性核验用的乐观锁令牌，并非作者版本序号；author_version_ordinal 为 null 表示没有已记录的作者版本序号，不应把技术修订号或历史稿数换算成第几版。"
    },
    %{
      tool: "archive_read",
      query_help:
        ~s(档案面 profile｜chapters｜characters｜foreshadowing｜rules｜stats｜current_state｜relationships｜preferences｜ledgers；chapters/characters 无 ref 时返回目录；详情用 JSON {"facet":"chapters","ref":"<目录ref>","offset":0}（角色详情改用 characters），chapters 详情读取完整计划/卷蓝图/已采纳章摘要；按 next_offset 续读，目录用 {"facet":"<目录面>","offset":<next_offset>}),
      description: "按需发现对象并读取作品档案；目录不等于已读正文或角色修订基线"
    },
    %{
      tool: "session_adoptions",
      query_help:
        ~s(关键词或 artifact_ref 查目录，空串查全部；目录翻页 {"query":"关键词","offset":3}；全文详情 {"artifact_ref":"<真实ref>","offset":0}，按 next_offset 续读),
      description: "查询当前会话完整待采纳/已处置候选，返回实际数量、来源和下一页，不受聊天窗口限制"
    },
    %{
      tool: "session_message_search",
      query_help: ~s(JSON {"query":"字面检索词，空串为目录","offset":0}；目录续页按 next_offset),
      description: "在当前会话发现原始历史消息的有界定位线索；预览和命中不是全文或事实结论，未命中不证明不存在。按真实 read_request 读取原文。"
    },
    %{
      tool: "session_message_read",
      query_help:
        ~s(JSON {"run_id":"<来源 run_id>","run_sequence":<来源消息序号>,"offset":0}；续读采用 next_offset，offset 单位为 Unicode grapheme),
      description:
        "按实际 source/locator 回查当前会话作者原话、模型回复、原生调用/结果、Scope 或整理记录；run_id/run_sequence 来自真实消息坐标。结构化历史只表示原记录，不是新读取作品、当前授权或当前版本；完整整理记录可提供精确覆盖坐标，call_id 可继续用 session_message_search 查找原交换。保留来源与分页范围"
    },
    %{
      tool: "memory_recall",
      query_help:
        ~s(检索词返回有界摘要和真实 memory_ref；完整正文用 {"memory_ref":"memory:<id>","offset":0}，按 next_offset 续读),
      description: "检索治理记忆（已确认的设定、约束、方向），摘要与完整正文覆盖分开"
    }
  ]

  @spec catalog() :: [map()]
  def catalog, do: @catalog

  @spec tool_names() :: [String.t()]
  def tool_names, do: Enum.map(@catalog, & &1.tool)

  @doc "判断 prompt 的探索目录段（与能力目录同段机械渲染，真源单点）。"
  @spec catalog_section() :: String.t()
  def catalog_section do
    lines =
      Enum.map_join(@catalog, "\n", fn entry ->
        "- #{entry.tool}：#{entry.description}（query 填#{entry.query_help}）"
      end)

    "## 探索目录（explore 时 explore_request.tool 从此列表选择）\n" <> lines
  end

  @doc "Normalize a read coordinate using the actual read owner; no work read is performed."
  def selector("archive_read", query) do
    case WorkArchiveService.selector(query) do
      {:ok, selector} -> {:ok, selector}
      _ -> :error
    end
  end

  def selector("chapter_read", query) do
    case chapter_query(query) do
      {:ok, spec, offset} -> {:ok, {spec, offset}}
      _ -> :error
    end
  end

  def selector("memory_recall", query),
    do: normalize_selector(MemoryManagementService.recall_selector(query))

  def selector("prose_search", query),
    do: {:ok, String.trim(query)}

  def selector("session_adoptions", query),
    do: normalize_selector(adoption_query(query))

  def selector("session_message_search", query),
    do: normalize_selector(SessionMessageRead.parse_search_query(query))

  def selector("session_message_read", query),
    do: normalize_selector(SessionMessageRead.parse_query(query))

  def selector(_tool, _query), do: :unsupported

  defp normalize_selector({:ok, selector}), do: {:ok, selector}
  defp normalize_selector(_), do: :error

  @doc "Re-read the actual page for qualification without refreshing a derived search index."
  def read_for_qualification(work_id, session_id, tool, query) do
    read =
      if tool == "prose_search",
        do: prose_search(work_id, String.trim(query), qualification: true),
        else: run(work_id, tool, query, session_id)

    with {:ok, result} <- read do
      {:ok, result |> request_observation() |> NovelCommon.RequestIR.json_value()}
    end
  rescue
    _ -> {:error, :read_unavailable}
  end

  @spec run(String.t(), String.t(), String.t()) :: {:ok, observation()} | {:error, term()}
  def run(work_id, tool, query) when is_binary(work_id) and is_binary(tool) do
    query = String.trim(query || "")

    case tool do
      "prose_search" ->
        prose_search(work_id, query)

      "chapter_read" ->
        with {:ok, result} <- chapter_read(work_id, query) do
          {:ok,
           Map.update(result, :coverage, %{work_id: work_id}, &Map.put(&1, :work_id, work_id))}
        end

      "archive_read" ->
        archive_read(work_id, query)

      "memory_recall" ->
        memory_recall(work_id, query)

      other ->
        {:error, {:unknown_exploration_tool, other}}
    end
  end

  def run(_work_id, tool, _query), do: {:error, {:unknown_exploration_tool, tool}}

  @doc "会话探索使用本轮可信 session 作用域，不接受模型指定其它会话。"
  def run(work_id, "session_adoptions", query, session_id) when is_binary(session_id) do
    with session when not is_nil(session) <- WorkSessionRepo.get_by_work(work_id, session_id),
         "ACTIVE" <- session.status,
         {:ok, selector} <- adoption_query(query) do
      state = WorkSessionRepo.adoption_state(work_id, session_id)
      adoption_read(state, selector, %{work_id: work_id, session_id: session_id}, query || "")
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :active_session_not_found}
    end
  end

  def run(_work_id, "session_adoptions", _query, _session_id),
    do: {:error, :active_session_not_found}

  def run(work_id, "session_message_search", query, session_id),
    do: SessionMessageRead.search(work_id, query, session_id)

  def run(work_id, "session_message_read", query, session_id),
    do: SessionMessageRead.run(work_id, query, session_id)

  def run(work_id, tool, query, _session_id), do: run(work_id, tool, query)

  defp adoption_query(query) do
    text = String.trim(query || "")

    if String.starts_with?(text, "{") do
      text |> Jason.decode() |> adoption_selector()
    else
      {:ok, %{kind: "directory", query: text, offset: 0}}
    end
  end

  defp adoption_selector({:ok, %{"query" => search, "offset" => offset} = decoded})
       when map_size(decoded) == 2 and is_binary(search) and is_integer(offset) and offset >= 0,
       do: {:ok, %{kind: "directory", query: search, offset: offset}}

  defp adoption_selector({:ok, %{"artifact_ref" => ref, "offset" => offset} = decoded})
       when map_size(decoded) == 2 and is_binary(ref) and ref != "" and is_integer(offset) and
              offset >= 0,
       do: {:ok, %{kind: "detail", artifact_ref: ref, offset: offset}}

  defp adoption_selector(_decoded), do: {:error, :invalid_adoption_query}

  defp adoption_read(state, %{kind: "directory", query: search, offset: offset}, scope, query) do
    matches = matching_adoptions(state.pending_adoptions ++ state.resolved_adoptions, search)

    with :ok <- read_offset(offset, length(matches), :adoption_offset_out_of_range) do
      page = Enum.slice(matches, offset, @adoption_page_size)
      next = offset + length(page)
      next_offset = if next < length(matches), do: next, else: nil

      summary = %{
        pending_count: length(state.pending_adoptions),
        resolved_count: length(state.resolved_adoptions),
        matched_count: length(matches),
        offset: offset,
        next_offset: next_offset,
        items: Enum.map(page, &TurnInteractionService.adoption_summary/1)
      }

      coverage =
        Map.merge(scope, %{
          kind: "directory",
          query: search,
          offset: offset,
          returned_items: length(page),
          total_items: length(matches),
          offset_unit: "item"
        })

      {:ok,
       observation(
         "session_adoptions",
         query,
         Jason.encode!(summary),
         Enum.map(page, & &1["artifact_id"]),
         clip: false,
         outcome:
           if(matches == [],
             do: :empty_result,
             else: if(next_offset, do: :partial, else: :observed)
           ),
         facts: Map.take(summary, [:matched_count, :pending_count]),
         extra: %{
           versions: %{},
           coverage: coverage,
           next_offset: next_offset,
           omissions: ["目录仅供定位、状态与来源，未读取候选正文；全文使用 artifact_ref/offset 详情。"]
         }
       )}
    end
  end

  defp adoption_read(state, %{artifact_ref: ref, offset: offset}, scope, query) do
    entry =
      Enum.find(state.pending_adoptions ++ state.resolved_adoptions, &(&1["artifact_id"] == ref))

    with entry when not is_nil(entry) <- entry,
         body = TurnInteractionService.artifact_body(entry),
         {:ok, page} <- source_page(body, offset, :adoption_offset_out_of_range) do
      coverage = Map.merge(scope, %{kind: "detail", artifact_ref: ref, summary: page.range})

      extra =
        page
        |> Map.drop([:text, :range, :outcome])
        |> Map.merge(%{versions: %{}, coverage: coverage})
        |> Map.merge(pending_prose_coordinates(entry, body, offset, page.text))

      {:ok,
       observation("session_adoptions", query, page.text, [ref],
         clip: false,
         outcome: page.outcome,
         facts: %{artifact: TurnInteractionService.adoption_summary(entry)},
         extra: extra
       )}
    else
      nil -> {:error, :adoption_not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  defp pending_prose_coordinates(entry, body, offset, page_text) do
    if NovelApplication.PendingArtifactWorkflow.plain_pending_prose?(entry),
      do: prose_page_coordinates(body, offset, page_text),
      else: %{}
  end

  # Chapter and candidate pages share one byte/segment projection. Ref and coverage
  # remain supplied by the actual source owner.
  defp prose_page_coordinates(body, offset, page_text) do
    start_byte = byte_size(String.slice(body, 0, offset))
    end_byte = start_byte + byte_size(page_text)

    %{
      prose_total_chars: String.length(body),
      prose_range: %{start: offset + 1, end: offset + String.length(page_text)},
      source_hash: ProseFormatting.source_hash(body),
      prose_byte_range: %{start: start_byte, end: end_byte},
      target_segments: LocalizedRevision.page_segments(body, start_byte, end_byte)
    }
  end

  defp matching_adoptions(entries, query) do
    case Enum.find(entries, &(&1["artifact_id"] == query)) do
      nil -> Enum.filter(entries, &adoption_matches?(&1, query))
      entry -> [entry]
    end
  end

  defp adoption_matches?(entry, query) do
    String.contains?(String.downcase(Jason.encode!(entry)), String.downcase(query))
  end

  # ── prose_search ──

  defp prose_search(work_id, query, opts \\ [])
  defp prose_search(_work_id, "", _opts), do: {:error, :empty_query}

  defp prose_search(work_id, query, opts) do
    case ProseSearchRepo.search(work_id, query, opts) do
      {:ok, %{hits: []} = result} ->
        {:ok,
         observation("prose_search", query, "正文中未检索到「#{query}」。", [],
           outcome: :empty_result,
           facts: %{hit_count: 0},
           extra: %{coverage: prose_search_coverage(work_id, result)},
           activity_summary: "已检索正文「#{query}」：没有命中任何章节。"
         )}

      {:ok, %{hits: hits} = result} ->
        summary = Enum.map_join(hits, "\n", &prose_search_preview/1)

        {:ok,
         observation(
           "prose_search",
           query,
           "正文检索「#{query}」本次返回 #{length(hits)} 个命中章节（不是命中次数）：\n" <> summary,
           Enum.map(hits, &"chapter:#{&1.chapter_id}"),
           clip: false,
           facts: %{hit_count: length(hits)},
           extra: %{
             versions: Map.new(hits, &{"chapter:#{&1.chapter_id}", &1.version}),
             coverage: prose_search_coverage(work_id, result),
             omissions: [
               "仅供应有界 excerpts 原文范围，不代表已读整章或完整命中集合；已有原文足够支持当前局部结论时不必重复全文读取，否则按各章 read_request 补足。"
             ]
           }
         )}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp prose_search_preview(hit) do
    previews = Enum.map_join(hit.literal_matches, "\n", & &1.preview)
    preview = if previews == "", do: hit.snippet, else: previews
    "「#{hit.chapter_title}」字面匹配 #{hit.literal_match_count} 处（非重叠）：\n" <> preview
  end

  defp prose_search_coverage(work_id, %{hits: hits, more_chapters: more}) do
    %{
      kind: "search",
      work_id: work_id,
      count_unit: "chapter",
      returned_items: length(hits),
      more_chapters: more,
      exhaustive: false,
      items: Enum.map(hits, &prose_search_locator/1)
    }
  end

  # Read request uses the actual chapter identity; no title/ordinal guessing
  # and no permission to skip the existing sequential-page gate.
  defp prose_search_locator(hit) do
    ref = "chapter:#{hit.chapter_id}"

    %{
      chapter_ref: ref,
      source_kind: "accepted_prose",
      source_hash: hit.source_hash,
      prose_total_chars: hit.prose_total_chars,
      literal_match_count: hit.literal_match_count,
      literal_matches_truncated: hit.literal_match_count > length(hit.literal_matches),
      literal_match_ranges: Enum.map(hit.literal_matches, & &1.byte_range),
      excerpts: Enum.map(hit.literal_matches, & &1.excerpt),
      read_request: %{tool: "chapter_read", query: Jason.encode!(%{chapter_ref: ref, offset: 0})}
    }
  end

  # ── chapter_read（B24 观察 v2：分段预算 + JSON offset 续读） ──
  #
  # 契约：tasks/slices/B24-exploration-chapter-full-read.md §1.1。旧观察把
  # 【计划】【摘要】【正文】拼成一条 1500 字符 clip——设计态材料持续加料把正文挤到
  # 4.9%（2026-10-23 stage 实锤）。v2 分段预算：设计态材料另计上限、正文单页
  # 6000 字符、续读页不重复计划/摘要；同章身份与下页起点由结构观察供应。
  #
  # query 语法（B24 CP0 §1.1(a)，I-EXPLORE-READ-7 唯一编码寻址）：
  #   - 规范     JSON {"chapter_ref":"chapter:<uuid>","offset":<n>}（唯一寻址）
  #   - 便利别名 JSON {"chapter_seq":<n>,"offset":<n>}（必须 work 内唯一命中）
  #   - 名称别名 纯章标题 / JSON {"chapter":<TOC 真实标题>,"offset":<n>}
  #              （必须唯一命中；歧义即错误并列出候选 ref，禁止 first-match）
  # 分页续读复用观察 coverage 中同一 chapter_ref 与 next_offset。

  defp chapter_read(_work_id, ""), do: {:error, :empty_query}

  defp chapter_read(work_id, query) do
    volumes = work_id |> ReadingProjectionService.toc() |> Map.get(:volumes, [])
    chapters = Enum.flat_map(volumes, &Map.get(&1, :chapters, []))

    case chapter_query(query) do
      {:ok, spec, offset} ->
        case resolve_chapter(chapters, spec) do
          {:ok, chapter} ->
            volume = chapter_volume(volumes, chapter)
            chapter_read_page(work_id, chapter, volume, query, offset)

          {:error, {:ambiguous, candidates}} ->
            {:ok, ambiguous_chapter_observation(query, spec, candidates)}

          {:error, :not_found} ->
            {:ok, not_found_chapter_observation(query, spec, chapters)}
        end

      :error ->
        {:ok, invalid_chapter_query_observation(query, chapters)}
    end
  end

  defp chapter_query(query) do
    text = String.trim(query)

    if String.starts_with?(text, "{") do
      decode_chapter_query(text)
    else
      chapter_query_from_text(text)
    end
  end

  defp chapter_query_from_text(text) do
    case chapter_ref_id(text) do
      nil -> {:ok, {:title, text}, 0}
      uuid -> {:ok, {:ref, uuid}, 0}
    end
  end

  defp decode_chapter_query(text) do
    with {:ok, %{} = payload} <- Jason.decode(text),
         {:ok, offset} <- chapter_query_offset(payload),
         {:ok, spec} <- chapter_query_spec(payload) do
      {:ok, spec, offset}
    else
      _ -> :error
    end
  end

  defp chapter_query_offset(payload) do
    case Map.get(payload, "offset", 0) do
      offset when is_integer(offset) and offset >= 0 -> {:ok, offset}
      _ -> :error
    end
  end

  defp chapter_query_spec(payload) do
    cond do
      Map.has_key?(payload, "chapter_ref") -> chapter_ref_query_spec(payload)
      Map.has_key?(payload, "chapter_seq") -> chapter_seq_query_spec(payload)
      Map.has_key?(payload, "chapter") -> chapter_title_query_spec(payload)
      true -> :error
    end
  end

  defp chapter_ref_query_spec(payload) do
    case chapter_ref_id(Map.get(payload, "chapter_ref")) do
      nil -> :error
      uuid -> {:ok, {:ref, uuid}}
    end
  end

  defp chapter_seq_query_spec(payload) do
    case Map.get(payload, "chapter_seq") do
      seq when is_integer(seq) and seq >= 0 -> {:ok, {:seq, seq}}
      _ -> :error
    end
  end

  defp chapter_title_query_spec(payload) do
    case Map.get(payload, "chapter") do
      title when is_binary(title) ->
        case String.trim(title) do
          "" -> :error
          trimmed -> {:ok, {:title, trimmed}}
        end

      _ ->
        :error
    end
  end

  # `chapter:<uuid>`（或裸 UUID）→ 小写规范 UUID 字符串；格式非法返回 nil。
  # 不引入 Ecto 依赖（application 层不直接依赖持久化库），用 UUID 形态校验。
  @uuid_pattern ~r/^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/

  def chapter_ref_id(value) when is_binary(value) do
    candidate =
      case String.trim(value) do
        "chapter:" <> uuid -> String.trim(uuid)
        uuid -> uuid
      end

    if Regex.match?(@uuid_pattern, candidate), do: String.downcase(candidate), else: nil
  end

  def chapter_ref_id(_value), do: nil

  # 解析顺序固定（I-EXPLORE-READ-7）：ref（唯一）→ seq（work 内唯一）→ 标题
  # （精确优先、唯一子串；任何多候选都返回歧义，禁止按 TOC 顺序 first-match）。
  defp resolve_chapter(chapters, {:ref, uuid}) do
    case Enum.find(chapters, &(chapter_uuid(&1) == uuid)) do
      nil -> {:error, :not_found}
      chapter -> {:ok, chapter}
    end
  end

  defp resolve_chapter(chapters, {:seq, seq}) do
    case Enum.filter(chapters, &(Map.get(&1, :seq) == seq)) do
      [chapter] -> {:ok, chapter}
      [] -> {:error, :not_found}
      many -> {:error, {:ambiguous, many}}
    end
  end

  # B30 CP3-P（Q06/Q07）：标题/展示名只是唯一命中时的别名，按当前 seq + title core 解析；
  # 历史「第NN章：」前缀不参与身份匹配（数字以当前 seq 为准，多候选不猜）。
  defp resolve_chapter(chapters, {:title, title}) do
    exact = Enum.filter(chapters, &chapter_exact_title_match?(&1, title))

    cond do
      length(exact) == 1 -> {:ok, hd(exact)}
      length(exact) > 1 -> {:error, {:ambiguous, exact}}
      conflicting_title_number?(chapters, title) -> {:error, :not_found}
      true -> resolve_chapter_by_display(chapters, title)
    end
  end

  defp chapter_exact_title_match?(chapter, title) do
    core = ChapterDisplay.core_title(chapter_title(chapter))
    title in [core, ChapterDisplay.display_title(chapter)]
  end

  # A known title with a contradictory explicit number cannot identify a
  # chapter by either its stored historical prefix or the number alone.
  defp conflicting_title_number?(chapters, title) do
    with number when is_integer(number) <- ChapterDisplay.title_number(title),
         core when core != "" <- ChapterDisplay.core_title(title),
         [_ | _] = named <-
           Enum.filter(chapters, &(ChapterDisplay.core_title(chapter_title(&1)) == core)) do
      not Enum.any?(named, &(&1.seq == number))
    else
      _ -> false
    end
  end

  defp resolve_chapter_by_display(chapters, title) do
    case Enum.filter(chapters, &ChapterDisplay.text_matches?(&1, title)) do
      [chapter] -> {:ok, chapter}
      [] -> {:error, :not_found}
      many -> {:error, {:ambiguous, many}}
    end
  end

  defp chapter_title(chapter) do
    case Map.get(chapter, :title) do
      title when is_binary(title) -> String.trim(title)
      _ -> ""
    end
  end

  defp chapter_uuid(chapter) do
    case Map.get(chapter, :id) do
      nil -> ""
      id -> id |> to_string() |> String.downcase()
    end
  end

  defp chapter_ref(chapter), do: "chapter:#{chapter_uuid(chapter)}"

  # 候选身份只进入结构事实；完整条目与自然摘要共同遵守原错误观察预算。
  defp chapter_index_material(summary, chapters, counts) do
    entries = ChapterListBudget.project_index(chapters, summary, counts, @summary_max_chars)

    returned = length(entries)
    total = length(chapters)

    %{
      summary: summary,
      facts: Map.put(counts, :chapters, entries),
      coverage: %{
        chapters: %{
          status: if(returned == total, do: "complete", else: "partial"),
          returned: returned,
          total: total,
          read_query: Jason.encode!(%{facet: "chapters", offset: 0})
        }
      },
      omissions:
        if(returned == total,
          do: [],
          else: ["候选名单受读取预算限制，尚有 #{total - returned} 章未列出；完整章节目录需继续查阅。"]
        )
    }
  end

  defp chapter_index_note([]), do: "（当前作品还没有章节）"

  defp chapter_index_note(chapters),
    do: "当前作品共有 #{length(chapters)} 章，可从候选名单重新选择。"

  # 未找到、歧义和参数不可识别都是已完成检索的事实，不是工具执行失败。
  defp ambiguous_chapter_observation(query, spec, candidates) do
    material =
      chapter_index_material(
        "匹配到 #{length(candidates)} 章，存在歧义；请先确定要读取的章节。",
        candidates,
        %{matched_count: length(candidates)}
      )

    observation(
      "chapter_read",
      query,
      material.summary,
      Enum.map(material.facts.chapters, & &1.ref),
      outcome: :ambiguous_target,
      facts: material.facts,
      extra: Map.take(material, [:coverage, :omissions]),
      activity_summary:
        "已检索#{chapter_activity_target(spec)}：匹配到 #{length(candidates)} 章，需要先确定唯一章节。"
    )
  end

  defp not_found_chapter_observation(query, spec, chapters) do
    material =
      chapter_index_material(
        "没有找到指定章节。" <> chapter_index_note(chapters),
        chapters,
        %{chapter_count: length(chapters)}
      )

    observation(
      "chapter_read",
      query,
      material.summary,
      [],
      outcome: :target_not_found,
      facts: material.facts,
      extra: Map.take(material, [:coverage, :omissions]),
      activity_summary: chapter_not_found_activity(spec, length(chapters))
    )
  end

  defp invalid_chapter_query_observation(query, chapters) do
    material =
      chapter_index_material(
        "章节检索参数无法识别；请根据候选名单选择唯一章节，续读时保持同一章节。" <>
          chapter_index_note(chapters),
        chapters,
        %{chapter_count: length(chapters)}
      )

    observation(
      "chapter_read",
      query,
      material.summary,
      [],
      outcome: :invalid_query,
      facts: material.facts,
      extra: Map.take(material, [:coverage, :omissions]),
      activity_summary: "已检索章节：检索参数无法识别，没能定位到章节。"
    )
  end

  # 未定位的查询只留在结构观察；活动说明只消费明确序号，不把查询当作章名。
  defp chapter_activity_target({:seq, seq}), do: "章节「第 #{seq} 章」"
  defp chapter_activity_target(_spec), do: "指定章节"

  defp chapter_not_found_activity(spec, 0),
    do: "已检索#{chapter_activity_target(spec)}：作品当前还没有章节。"

  defp chapter_not_found_activity(spec, chapter_count) do
    "已检索#{chapter_activity_target(spec)}：当前作品有 #{chapter_count} 章，但没有找到匹配章节。"
  end

  defp chapter_read_page(work_id, chapter, volume, query, offset) do
    case ReadingProjectionService.chapter_content(chapter.id, work_id) do
      {:ok, content} ->
        # 与阅读投影/B28/B36 同一 canonical 正文（双 LF、剔除未写/空场），
        # 分页与版本选择都基于同一正文快照及其字节区间；当前稿状态与同场
        # 历史替换数也取该快照，分页不再查询 DB。
        {prose, spans} = ReadingProjectionRepo.assemble_chapter_prose(content.scenes)
        total = String.length(prose)

        facts = %{
          prose_chars: total,
          effective_word_count: content.word_count,
          word_count_basis: ProseWordCount.counting_basis()
        }

        cond do
          total == 0 and offset == 0 ->
            empty_chapter_observation(work_id, chapter, volume, query, facts)

          offset > total ->
            out_of_range_observation(chapter, query, facts)

          offset == total ->
            end_of_chapter_observation(chapter, query, offset, facts)

          true ->
            paged_chapter_observation(
              work_id,
              chapter,
              volume,
              query,
              offset,
              {prose, spans, content.scenes},
              facts
            )
        end

      {:error, :not_found} = error ->
        error
    end
  end

  defp empty_chapter_observation(work_id, chapter, volume, query, facts) do
    header = header_sections(work_id, chapter, volume, 0)
    sections = header.sections ++ ["【正文】还没有已采纳正文。"]

    {:ok,
     observation(
       "chapter_read",
       query,
       chapter_title_line(chapter) <> "\n" <> Enum.join(sections, "\n"),
       [chapter_ref(chapter) | header.refs],
       clip: false,
       outcome: :empty_content,
       facts: facts,
       activity_summary: "已核查章节#{chapter_title_line(chapter)}：本章尚无已采纳正文。",
       extra: Map.merge(chapter_identity_keys(chapter), Map.take(header, [:coverage, :omissions]))
     )}
  end

  defp out_of_range_observation(chapter, query, %{prose_chars: total} = facts) do
    {:ok,
     observation(
       "chapter_read",
       query,
       chapter_title_line(chapter) <>
         "\noffset 超出正文范围（共 #{total} 字符）；" <>
         ~s(从头读用 offset=0，或使用上一页给出的 next_offset。),
       [chapter_ref(chapter)],
       outcome: :out_of_range,
       facts: facts,
       activity_summary: "已核查章节#{chapter_title_line(chapter)}：读取位置超出正文范围（共 #{total} 字符）。",
       extra: chapter_identity_keys(chapter)
     )}
  end

  defp end_of_chapter_observation(chapter, query, offset, %{prose_chars: total} = facts) do
    range = if offset > 0, do: "（第 #{offset} 字符之后）", else: ""

    {:ok,
     observation(
       "chapter_read",
       query,
       chapter_title_line(chapter) <>
         "\noffset 到达正文末尾（共 #{total} 字符）#{range}，已无更多内容。",
       [chapter_ref(chapter)],
       outcome: :end_of_content,
       facts: facts,
       activity_summary:
         "已阅读章节正文「#{chapter_title(chapter)}」#{chapter_seq_text(chapter)}（已到正文末尾，共 #{total} 字符）。",
       extra: chapter_identity_keys(chapter)
     )}
  end

  defp paged_chapter_observation(
         work_id,
         chapter,
         volume,
         query,
         offset,
         {prose, spans, scenes},
         %{prose_chars: total, effective_word_count: word_count} = facts
       ) do
    {page_text, page_end, next_offset} = chapter_page(prose, offset, total)
    coordinates = prose_page_coordinates(prose, offset, page_text)
    %{start: start_byte, end: page_byte_end} = coordinates.prose_byte_range
    versions = chapter_page_versions(spans, start_byte, page_byte_end)

    header = header_sections(work_id, chapter, volume, offset)

    sections =
      header.sections ++
        [prose_page_section(offset, page_end, total, word_count, page_text)] ++
        continue_section(next_offset, total, page_end)

    {:ok,
     observation(
       "chapter_read",
       query,
       chapter_title_line(chapter) <> "\n" <> Enum.join(sections, "\n"),
       [chapter_ref(chapter) | header.refs],
       clip: false,
       facts: facts,
       activity_summary: chapter_activity_summary(chapter, offset, page_end, total, word_count),
       extra:
         chapter_identity_keys(chapter)
         |> Map.merge(%{
           versions: versions,
           draft_version_facts: chapter_page_version_facts(scenes, versions),
           coverage: header.coverage,
           omissions: header.omissions,
           next_offset: next_offset
         })
         |> Map.merge(coordinates)
     )}
  end

  # 只有实际写入 canonical 正文的段才有 span：空/未写场没有字节，也不贡献版本。
  # 以页面字节半开区间与段区间实际相交选版本；双 LF 分隔符不属于任何段。
  defp chapter_page_versions(spans, page_start, page_end) do
    Enum.reduce(spans, %{}, fn
      {start_byte, end_byte, {ref, revision}}, versions
      when start_byte < page_end and end_byte > page_start ->
        Map.put(versions, ref, revision)

      _no_version_or_outside_page, versions ->
        versions
    end)
  end

  # Only the draft versions actually intersecting this page carry status
  # facts. Historical counts do not supply historical prose or authorize reads.
  defp chapter_page_version_facts(scenes, versions) do
    for %{draft_version: {ref, revision}, draft_version_facts: facts} <- scenes,
        Map.get(versions, ref) == revision,
        into: %{},
        do: {ref, facts}
  end

  # 【计划】【摘要】只在首页（offset=0）返回；续读页不重复（I-EXPLORE-READ-3 的
  # 省流约定，D4）。
  defp header_sections(work_id, chapter, volume, 0) do
    ReadingProjectionService.chapter_material_preview(
      work_id,
      chapter,
      volume,
      chapter_ref(chapter)
    )
  end

  defp header_sections(_work_id, _chapter, _volume, _offset),
    do: %{sections: [], refs: [], coverage: %{}, omissions: []}

  # I-EXPLORE-READ-1：页范围首尾相接、无重叠、无缺口；优先在 ≤ offset+6000 内最靠后
  # 的 "\n\n" 段落边界切页（不把段落劈开），无段落边界按 6000 硬切。
  defp chapter_page(prose, offset, total) do
    hard_end = min(offset + @chapter_page_chars, total)

    page_end =
      if hard_end < total,
        do: paragraph_boundary(prose, offset, hard_end) || hard_end,
        else: hard_end

    page_text = String.slice(prose, offset, page_end - offset)
    next_offset = if page_end < total, do: page_end, else: nil

    {page_text, page_end, next_offset}
  end

  defp paragraph_boundary(prose, offset, hard_end) do
    window = String.slice(prose, offset, hard_end - offset)

    case String.split(window, "\n\n") do
      [_single] ->
        nil

      parts ->
        boundary = String.length(window) - String.length(List.last(parts)) - 2
        # boundary == 0 会让本页为空，退回硬切（页从 offset 开始）。
        if boundary > 0, do: offset + boundary, else: nil
    end
  end

  defp prose_page_section(offset, page_end, total, word_count, page_text) do
    "【正文】第 #{offset + 1}–#{page_end} 字符 / 共 #{total} 字符（有效字数 #{word_count}）\n#{page_text}"
  end

  defp continue_section(nil, _total, _page_end), do: []

  defp continue_section(_next_offset, total, page_end) do
    ["【续读】剩余 #{total - page_end} 字符，可继续阅读本章。"]
  end

  # 所有成功正文页都从本页实际分页范围给作者可辨认读证；首页额外保留整章
  # 有效字数，续页沿用同一范围格式（与 prose_page_section 一致），不做首页特判。
  defp chapter_activity_summary(chapter, offset, page_end, total, word_count) do
    detail = "第 #{offset + 1}–#{page_end} 字符 / 共 #{total} 字符"
    detail = if offset == 0, do: detail <> "；有效字数 #{word_count}", else: detail

    "已阅读章节正文「#{chapter_read_display_title(chapter)}」" <>
      chapter_detail_text(chapter, detail) <> "。"
  end

  # 作者可见标题行（模型面）：seq + title 双面身份；作者面只从 activity_summary 取。
  defp chapter_title_line(chapter) do
    core = ChapterDisplay.core_title(chapter_title(chapter))
    core = if core == "", do: chapter_title(chapter), else: core

    case Map.get(chapter, :seq) do
      seq when is_integer(seq) -> "「#{core}」（第 #{seq} 章）"
      _ -> "「#{chapter_title(chapter)}」"
    end
  end

  defp chapter_read_display_title(chapter) do
    raw = chapter_title(chapter)
    core = ChapterDisplay.core_title(raw)
    if core == "", do: raw, else: core
  end

  defp chapter_seq_text(chapter) do
    case Map.get(chapter, :seq) do
      seq when is_integer(seq) -> "（第 #{seq} 章）"
      _ -> ""
    end
  end

  defp chapter_detail_text(chapter, detail) do
    case Map.get(chapter, :seq) do
      seq when is_integer(seq) -> "（第 #{seq} 章；#{detail}）"
      _ -> "（#{detail}）"
    end
  end

  defp chapter_identity_keys(chapter) do
    %{chapter_ref: chapter_ref(chapter), chapter_seq: Map.get(chapter, :seq)}
  end

  # 本章所属卷（按 TOC 卷节点反查：章的 volume_id / 章 id 归组）。
  defp chapter_volume(volumes, chapter) do
    Enum.find(volumes, fn volume ->
      Enum.any?(Map.get(volume, :chapters, []), &(&1.id == Map.get(chapter, :id)))
    end)
  end

  # ── archive_read ──

  defp archive_read(work_id, query) do
    with {:ok, material} <- WorkArchiveService.read(work_id, query) do
      {:ok,
       observation("archive_read", query, material.summary, material.refs,
         clip: false,
         facts: material.facts,
         outcome: material.outcome,
         activity_summary: activity_text("archive_read", material.coverage.facet),
         extra: Map.drop(material, [:summary, :refs, :facts, :outcome])
       )}
    end
  end

  # ── memory_recall ──

  defp memory_recall(_work_id, ""), do: {:error, :empty_query}

  defp memory_recall(work_id, query) do
    with {:ok, selector} <- MemoryManagementService.recall_selector(query) do
      params =
        case selector do
          %{kind: "recall", query: search} -> %{"query" => search}
          %{memory_ref: "memory:" <> id} -> %{"memory_id" => id}
        end

      with {:ok, %{items: items}} <- MemoryManagementService.recall(work_id, params) do
        memory_observation(items, selector, work_id, query)
      end
    end
  end

  defp memory_observation(items, %{kind: "recall"}, work_id, query) do
    rows = Enum.map(items, &MemoryManagementService.recall_preview/1)
    refs = Enum.map(items, &"memory:#{&1.id}")
    versions = Map.new(items, &{"memory:#{&1.id}", &1.version})

    summary =
      if items == [],
        do: "记忆中未检索到「#{query}」。",
        else: Jason.encode!(%{returned_count: length(items), items: rows})

    {:ok,
     observation("memory_recall", query, summary, refs,
       clip: false,
       outcome: if(items == [], do: :empty_result, else: :observed),
       activity_summary: if(items == [], do: "已检索记忆「#{query}」：没有命中任何记忆条目。"),
       facts: %{hit_count: length(items)},
       extra: %{
         versions: versions,
         next_offset: nil,
         coverage: %{
           kind: "recall",
           work_id: work_id,
           returned_items: length(items),
           exhaustive: false,
           items: Enum.map(rows, &Map.drop(&1, [:text]))
         },
         omissions: ["本次仅供应有界召回摘要/预览，不代表全部记忆；完整正文请按 memory_ref/offset 读取。"]
       }
     )}
  end

  defp memory_observation([], %{kind: "detail"}, _work_id, _query),
    do: {:error, :memory_not_found}

  defp memory_observation([item], %{memory_ref: ref, offset: offset}, work_id, query) do
    with {:ok, page} <- source_page(item.content, offset, :memory_offset_out_of_range) do
      coverage = %{kind: "detail", work_id: work_id, memory_ref: ref, summary: page.range}

      {:ok,
       observation("memory_recall", query, page.text, [ref],
         clip: false,
         outcome: page.outcome,
         facts: %{
           memory:
             Map.take(item, [
               :id,
               :work_id,
               :version,
               :type,
               :scope,
               :status,
               :source_type,
               :source_id
             ])
         },
         extra:
           Map.merge(Map.drop(page, [:text, :range, :outcome]), %{
             versions: %{ref => item.version},
             coverage: coverage
           })
       )}
    end
  end

  defp source_page(text, offset, error) do
    total = String.length(text)

    with :ok <- read_offset(offset, total, error) do
      body = String.slice(text, offset, @chapter_page_chars)
      stop = offset + String.length(body)
      next = if stop < total, do: stop, else: nil
      partial = offset > 0 or not is_nil(next)

      {:ok,
       %{
         text: body,
         next_offset: next,
         source_hash: ProseFormatting.source_hash(text),
         range: %{
           offset: offset,
           returned_graphemes: String.length(body),
           total_graphemes: total,
           offset_unit: "unicode_grapheme"
         },
         omissions:
           if(partial,
             do: ["本页仅含原文 [#{offset}, #{stop}) / #{total} grapheme；其余范围未在本页供应。"],
             else: []
           ),
         outcome: if(partial, do: :partial, else: :observed)
       }}
    end
  end

  defp read_offset(0, 0, _error), do: :ok
  defp read_offset(offset, total, _error) when offset >= 0 and offset < total, do: :ok
  defp read_offset(_offset, _total, error), do: {:error, error}

  # ── 公共 ──

  # B24（I-EXPLORE-READ-8）：作者可见活动文案集中映射。内部工具 id、原始 query
  # JSON、offset 字段只留在 payload / trace / developer 面，作者面只看到人话。
  # 页面（agentic loop 时间线）与 app 事件 summary 都从 observation.activity_summary 取。
  @spec activity_summary(map()) :: String.t()
  def activity_summary(%{activity_summary: text}) when is_binary(text), do: text

  def activity_summary(%{tool: tool, query: query}),
    do: activity_text(to_string(tool), query || "")

  def activity_summary(_observation), do: "已完成一次作品检索。"

  @doc "探索工具失败时给作者的诚实人话（不含内部工具 id / inspect 结构）。"
  @spec activity_failure_summary(String.t() | nil) :: String.t()
  def activity_failure_summary("chapter_read"), do: "章节检索未完成，可换个章名再试。"
  def activity_failure_summary("session_message_search"), do: "会话历史查找未完成，请核对检索条件后重试。"
  def activity_failure_summary("session_message_read"), do: "会话原文回查未完成，请核对消息来源后重试。"
  def activity_failure_summary(_tool), do: "作品检索未完成，可换个检索词再试。"

  @doc """
  探索观察的结构化分类元数据（developer face）。

  进 `AgentObservation.structured_payload` 与 `exploration_observed` 事件 payload，
  供 no_progress 终止澄清机械派生「缺什么/为何不能执行/可做什么」；作者面仍只用
  activity_summary，不直接渲染本元数据（B24 I-EXPLORE-READ-8）。

  `outcome` 的 `:failed` 只由调用方在工具执行出错时标记；其余取值都是已完成观察。
  """
  @spec observation_metadata(map()) :: map()
  def observation_metadata(observation) when is_map(observation) do
    %{
      tool: observation |> Map.get(:tool) |> normalize_metadata_text(),
      query: observation |> Map.get(:query) |> normalize_metadata_text(),
      outcome: observation |> Map.get(:outcome) |> normalize_metadata_outcome(),
      facts: Map.get(observation, :facts) || %{},
      source_refs: Map.get(observation, :refs) || []
    }
    |> Map.merge(
      Map.take(observation, [
        :versions,
        :draft_version_facts,
        :coverage,
        :omissions,
        :next_offset,
        :prose_range,
        :prose_byte_range,
        :prose_total_chars,
        :chapter_ref,
        :observation_ref,
        :source_hash,
        :target_segments,
        :coverage_note,
        :continue_hint
      ])
    )
  end

  @doc "同次真实读取进入 RequestIR 的唯一观察投影；来源、覆盖与可选身份保持原值。"
  @spec request_observation(map()) :: map()
  def request_observation(observation) do
    %{
      status:
        Map.get(@observation_statuses, to_string(observation_field(observation, :outcome)), "ok"),
      source_refs: observation_field(observation, :refs) || [],
      versions: observation_field(observation, :versions) || %{},
      coverage: request_coverage(observation),
      omissions: observation_field(observation, :omissions) || [],
      next_offset: observation_field(observation, :next_offset),
      retryable: observation_field(observation, :retryable),
      budget_after: observation_field(observation, :budget_after),
      content:
        %{
          summary: observation_field(observation, :summary),
          tool: observation_field(observation, :tool),
          query: observation_field(observation, :query),
          facts: observation_field(observation, :facts) || %{}
        }
        |> put_present(:observation_ref, observation_field(observation, :observation_ref))
        |> put_present(:source_hash, observation_field(observation, :source_hash))
        |> put_present(:target_segments, observation_field(observation, :target_segments))
        |> put_present(:draft_version_facts, observation_field(observation, :draft_version_facts))
    }
  end

  # Coverage of this actual page, not of a sequence inferred from its final offset.
  # Keep the annotation with the shared observation projection, including planned reads.
  defp request_coverage(observation) do
    coverage =
      observation
      |> Map.take([:prose_range, :prose_byte_range, :prose_total_chars, :chapter_ref])
      |> Map.merge(observation_field(observation, :coverage) || %{})

    Map.merge(coverage, %{
      coverage_note:
        observation_coverage_note(
          observation_field(observation, :tool),
          NovelCommon.RequestIR.json_value(coverage),
          observation_field(observation, :coverage_note)
        ),
      continuation_hint: observation_field(observation, :continue_hint)
    })
  end

  defp observation_coverage_note(
         "chapter_read",
         %{"prose_range" => %{"start" => first, "end" => last}, "prose_total_chars" => total},
         _note
       )
       when is_integer(first) and is_integer(last) and is_integer(total) and
              first >= 1 and last >= first and last <= total do
    boundary =
      if first == 1 and last == total,
        do: "本页覆盖该版本的全章正文，不代表计划或其它材料完整。",
        else: "本页不覆盖全章；须按实际可见同源同版本的各页核定，不得仅凭本页声称已读全章。"

    "覆盖事实：本页供应 #{first}–#{last}/#{total} 字符；" <> boundary
  end

  defp observation_coverage_note("session_message_search", _coverage, _note),
    do: "本次只提供字面匹配或目录中的定位与有限预览；按 read_request 回查实际原文，未命中不能证明相关内容不存在。"

  defp observation_coverage_note(
         "session_message_read",
         %{
           "material_format" => "canonical_json",
           "range" => %{"start" => first, "end_exclusive" => last},
           "total_graphemes" => total
         },
         _note
       ) do
    "覆盖事实：历史结构化原记录的 JSON 表达 Unicode grapheme [#{first}, #{last}) / #{total}；" <>
      "仅为该历史消息的实际读取，不恢复其内部旧材料资格、当前作品版本或执行授权。"
  end

  defp observation_coverage_note(
         "session_message_read",
         %{"range" => %{"start" => first, "end_exclusive" => last}, "total_graphemes" => total},
         _note
       )
       when is_integer(first) and is_integer(last) and is_integer(total) and
              first >= 0 and last >= first and last <= total do
    boundary =
      if first == 0 and last == total,
        do: "本页覆盖这条消息的完整可见原文。",
        else: "本页未覆盖全文；其它范围以实际同源同版本供应页为准。"

    "覆盖事实：本页读取会话原文 Unicode grapheme [#{first}, #{last}) / #{total}；" <>
      boundary
  end

  defp observation_coverage_note(tool, _coverage, _note)
       when tool in ["chapter_read", "session_message_read"],
       do: nil

  defp observation_coverage_note(
         "prose_search",
         %{"kind" => "search", "exhaustive" => false},
         _note
       ),
       do:
         "本次仅证明该字面查询词在已采纳正文索引中的非穷尽返回结果；未命中不证明对象或情节不存在。未通读相关章节正文前，零命中不能证明人物未出场、无戏份或正文中看不到该人物（含代称、职务称谓或未命中文本）；命中片段不是全文。 returned_items 按章计；more_chapters 指本次还有未返回的索引命中章；literal_match_count 是章内精确字面非重叠匹配数，literal_match_ranges 为有界 UTF-8 半开区间，索引折叠命中可能无精确位置。excerpts 中 text 为该 UTF-8 byte_range 的真实未加工原文字节；局部结论只在实际供应范围内成立。需要更多材料时使用各章 read_request 读取正文，再按实际 next_offset 续读。"

  defp observation_coverage_note(
         "memory_recall",
         %{"kind" => "recall", "exhaustive" => false},
         _note
       ),
       do: "本次只供应该查询的有界召回结果；未召回不证明相关记忆或约束不存在。"

  defp observation_coverage_note("archive_read", %{"kind" => "directory"}, _note),
    do: "本次只供应目录所列对象、字段与范围，不代表对象详情、正文或其它档案面已读。"

  defp observation_coverage_note("archive_read", %{"kind" => "facet"}, _note),
    do: "本次只供应所列档案面及其范围；未返回条目不证明其它资料或约束不存在。"

  defp observation_coverage_note(_tool, _coverage, note), do: note

  defp put_present(map, _key, nil), do: map
  defp put_present(map, key, value), do: Map.put(map, key, value)
  defp observation_field(map, key), do: Map.get(map, key, Map.get(map, to_string(key)))

  defp normalize_metadata_text(nil), do: ""
  defp normalize_metadata_text(value) when is_binary(value), do: value
  defp normalize_metadata_text(value), do: to_string(value)

  defp normalize_metadata_outcome(nil), do: "observed"
  defp normalize_metadata_outcome(value) when is_atom(value), do: Atom.to_string(value)
  defp normalize_metadata_outcome(value) when is_binary(value), do: value
  defp normalize_metadata_outcome(_value), do: "observed"

  defp activity_text("chapter_read", _query), do: "已完成章节检索。"

  defp activity_text("prose_search", query), do: "已检索正文「#{query}」。"
  defp activity_text("session_adoptions", _query), do: "已查询当前会话候选。"
  defp activity_text("memory_recall", query), do: "已检索记忆「#{query}」。"

  defp activity_text("archive_read", facet),
    do: "已查阅作品档案：#{archive_facet_label(facet)}。"

  defp activity_text(_tool, _query), do: "已完成一次作品检索。"

  defp archive_facet_label("profile"), do: "作品简介"
  defp archive_facet_label("characters"), do: "角色档案"
  defp archive_facet_label("chapters"), do: "章节目录"
  defp archive_facet_label("foreshadowing"), do: "伏笔"
  defp archive_facet_label("rules"), do: "写作规则"
  defp archive_facet_label("stats"), do: "作品统计"
  defp archive_facet_label("current_state"), do: "当前状态"
  defp archive_facet_label("relationships"), do: "人物关系"
  defp archive_facet_label("preferences"), do: "作者偏好"
  defp archive_facet_label("ledgers"), do: "脉络账本"
  defp archive_facet_label(_facet), do: "作品档案"

  defp observation(tool, query, summary, refs, opts) do
    summary = observation_summary(summary, Keyword.get(opts, :clip, true))

    base = %{
      tool: tool,
      query: query,
      summary: summary,
      refs: refs,
      outcome: Keyword.get(opts, :outcome, :observed),
      facts: Keyword.get(opts, :facts) || %{},
      activity_summary: observation_activity_value(tool, query, opts)
    }

    observation_extra(base, Keyword.get(opts, :extra))
  end

  defp observation_summary(summary, false), do: summary
  defp observation_summary(summary, _clip), do: clip(summary, @summary_max_chars)

  defp observation_activity_value(tool, query, opts) do
    case Keyword.get(opts, :activity_summary) do
      activity when is_binary(activity) -> activity
      _ -> activity_text(tool, query)
    end
  end

  defp observation_extra(base, extra) when is_map(extra), do: Map.merge(base, extra)
  defp observation_extra(base, _extra), do: base

  defp clip(text, max) do
    if String.length(text) > max do
      String.slice(text, 0, max) <> "…（截断）"
    else
      text
    end
  end
end
