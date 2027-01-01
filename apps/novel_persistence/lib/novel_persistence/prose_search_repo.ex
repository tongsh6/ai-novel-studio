defmodule NovelPersistence.ProseSearchRepo do
  @moduledoc """
  CP5 探索内部翼 `prose_search` 读模型：已采纳正文的 FTS5 trigram 全文索引。

  - 索引是机械导出物：按实际已采纳来源的确定性指纹惰性重建；资格复核只读，
    采纳写路径零耦合；删索引不失任何真源数据。
  - 正文选取语义与阅读投影一致（每 scene 取最高 revision 的 accepted draft，
    tentative 候选绝不进索引），按章聚合为一行。
  - 查询整形（选型见 UA01 CP5a）：≥3 字走 MATCH（bm25
    排序 + snippet 引用片段）；<3 字回退 LIKE（2 字仍走 trigram 索引）。
  """

  alias NovelPersistence.{ReadingProjectionRepo, Repo}

  @author_page 20
  @default_limit 5
  @snippet_tokens 24
  @like_excerpt_chars 36
  @literal_preview_limit 4
  @preview_before_bytes 72
  @preview_max_bytes 240

  @type hit :: %{
          chapter_id: String.t(),
          chapter_title: String.t(),
          chapter_seq: pos_integer(),
          chapter_seq_complete: boolean(),
          position_label: String.t(),
          slot_ref: String.t(),
          snippet: String.t(),
          version: String.t(),
          source_hash: String.t(),
          prose_total_chars: non_neg_integer(),
          literal_match_count: non_neg_integer(),
          literal_matches: [map()]
        }

  @type result :: %{
          hits: [hit()],
          more_chapters: boolean(),
          source_version: String.t(),
          order_version: String.t(),
          next_offset: non_neg_integer() | nil
        }
  @spec search(String.t(), String.t(), keyword()) :: {:ok, result()} | {:error, term()}
  def search(work_id, query, opts \\ []) do
    limit = Keyword.get(opts, :limit, @default_limit)
    offset = Keyword.get(opts, :offset, 0)
    query = String.trim(query || "")

    with {:ok, work_uuid} <- cast_work_id(work_id),
         :ok <- validate_query(query),
         :ok <- validate_limit(limit),
         true <- (is_integer(offset) and offset >= 0) || {:error, :invalid_search_offset} do
      # One database snapshot for the source, derived index and result. The
      # qualification mode must not write even the rebuildable search index.
      Repo.transaction(fn ->
        search_snapshot(
          work_uuid,
          query,
          limit,
          offset,
          Keyword.get(opts, :scope, %{}),
          Keyword.get(opts, :qualification, false)
        )
      end)
    end
  end

  @doc """
  作者查字样按目录分批核对，不套用模型的相关性排名或预览上限。
  续页凭检索词、实际章位和稿件版本核对。只统计原文字样，不作人物归属判断。
  """
  def mentions(work_id, query, cursor \\ nil)

  def mentions(work_id, query, cursor) when is_binary(query) do
    term = String.trim(query)

    with {:ok, id} <- cast_work_id(work_id),
         :ok <- validate_query(term),
         {:ok, offset, expected} <- continuation(cursor),
         {:ok, window} <- ReadingProjectionRepo.prose_window(id, offset, @author_page) do
      version = fingerprint({id, term, window.positions})

      if expected != nil and expected != version do
        {:error, :stale_prose_search}
      else
        {:ok, mention_page(window, id, term, offset, version)}
      end
    end
  end

  def mentions(_, _, _), do: {:error, :invalid_search}

  defp continuation(nil), do: {:ok, 0, nil}

  defp continuation(%{"offset" => offset, "version" => version})
       when is_integer(offset) and offset > 0 and is_binary(version), do: {:ok, offset, version}

  defp continuation(_), do: {:error, :invalid_search}

  defp mention_page(window, id, term, offset, version) do
    scanned = offset + length(window.chapters)
    total = length(window.positions)

    hits =
      for chapter <- window.chapters,
          matches = literal_positions(chapter.content, term),
          matches != [] do
        first = literal_match(chapter.content, hd(matches))

        %{
          chapter_id: chapter.id,
          title: chapter.title,
          position_label: chapter.position_label,
          source_hash: chapter.source_hash,
          count: length(matches),
          preview: first.preview
        }
      end

    %{
      work_id: id,
      query: term,
      total_chapters: total,
      scanned: scanned,
      hits: hits,
      next: if(scanned < total, do: %{"offset" => scanned, "version" => version})
    }
  end

  defp literal_positions(body, term), do: :binary.matches(body, term)

  defp search_snapshot(work_uuid, query, limit, offset, scope, qualification?) do
    with {:ok, %{chapters: chapters, toc: toc}} <- ReadingProjectionRepo.snapshot(work_uuid),
         {:ok, ids} <- scope_ids(toc, scope),
         rows = projection_rows(chapters),
         scoped = scope_rows(rows, ids),
         :ok <- ensure_fresh(work_uuid, rows, fingerprint(rows), qualification?),
         {:ok, ordered} <- ordered_hits(work_uuid, query, ids),
         page_ids = Enum.slice(ordered, offset, limit),
         {:ok, hits} <- indexed_search(work_uuid, query, page_ids) do
      sources =
        Map.new(scoped, fn {id, _title, position, body, version} ->
          {id, {position, body, version}}
        end)

      more? = offset + length(page_ids) < length(ordered)

      %{
        hits: Enum.map(hits, &with_navigation(&1, sources, query)),
        more_chapters: more?,
        next_offset: if(more?, do: offset + length(page_ids)),
        source_version: fingerprint(scoped),
        order_version: fingerprint(ordered)
      }
    else
      {:error, reason} -> Repo.rollback(reason)
    end
  end

  @doc "正文检索的权威范围版本；包含零命中的情况，不读取或刷新派生索引。"
  def source_version(work_id, scope \\ %{}) do
    with {:ok, work_uuid} <- cast_work_id(work_id),
         {:ok, %{chapters: chapters, toc: toc}} <- ReadingProjectionRepo.snapshot(work_uuid),
         {:ok, ids} <- scope_ids(toc, scope),
         do: {:ok, chapters |> projection_rows() |> scope_rows(ids) |> fingerprint()}
  end

  defp scope_ids(_, scope) when scope == %{}, do: {:ok, nil}

  defp scope_ids(toc, %{"volume_ref" => "volume:" <> id} = scope) when map_size(scope) == 1 do
    case Enum.find(toc.volumes, &(&1.id == id and &1.children_known)) do
      nil -> {:error, :invalid_search_scope}
      volume -> {:ok, Enum.flat_map(volume.chapters, &List.wrap(&1.id))}
    end
  end

  defp scope_ids(toc, %{"from_chapter_seq" => first, "to_chapter_seq" => last} = scope)
       when map_size(scope) == 2 and is_integer(first) and is_integer(last) and first > 0 and
              last >= first do
    positions =
      for volume <- toc.volumes,
          chapter <- volume.chapters,
          chapter.chapter_seq_complete and chapter.seq >= first and chapter.seq <= last,
          do: chapter

    if last <= toc.known_chapter_positions and
         Enum.map(positions, & &1.seq) == Enum.to_list(first..last),
       do: {:ok, Enum.flat_map(positions, &List.wrap(&1.id))},
       else: {:error, :invalid_search_scope}
  end

  defp scope_ids(_, _), do: {:error, :invalid_search_scope}

  defp scope_rows(rows, nil), do: rows

  defp scope_rows(rows, ids) do
    selected = MapSet.new(ids)
    Enum.filter(rows, &MapSet.member?(selected, elem(&1, 0)))
  end

  defp cast_work_id(work_id) when is_binary(work_id) do
    case Ecto.UUID.cast(work_id) do
      {:ok, uuid} -> {:ok, uuid}
      :error -> {:error, :invalid_work_id}
    end
  end

  defp cast_work_id(_work_id), do: {:error, :invalid_work_id}

  defp validate_query(""), do: {:error, :empty_query}
  defp validate_query(_query), do: :ok

  defp validate_limit(limit) when is_integer(limit) and limit > 0, do: :ok
  defp validate_limit(_limit), do: {:error, :invalid_search_limit}

  # ── 派生索引来源指纹 ──

  defp ensure_fresh(work_uuid, rows, fingerprint, qualification?) do
    case indexed_fingerprint(work_uuid) do
      ^fingerprint -> :ok
      _ when qualification? -> {:error, :stale_search_index}
      _ -> rebuild(work_uuid, rows, fingerprint)
    end
  end

  defp indexed_fingerprint(work_uuid) do
    case Repo.query!(
           "SELECT source_fingerprint FROM prose_search_watermarks WHERE work_id = ?",
           [work_uuid]
         ) do
      %{rows: [[value]]} -> value
      _ -> :missing
    end
  end

  defp fingerprint(value),
    do:
      :crypto.hash(:sha256, :erlang.term_to_binary(value, [:deterministic]))
      |> Base.encode16(case: :lower)

  # Caller owns the source/index transaction. Only explicit search refreshes it.
  defp rebuild(work_uuid, rows, fingerprint) do
    Repo.query!("DELETE FROM prose_search_index WHERE work_id = ?", [work_uuid])

    Enum.each(rows, fn {chapter_id, chapter_title, _seq, content, _version} ->
      Repo.query!(
        "INSERT INTO prose_search_index(work_id, chapter_id, chapter_title, content) VALUES (?, ?, ?, ?)",
        [work_uuid, chapter_id, chapter_title || "", content]
      )
    end)

    Repo.query!(
      "INSERT INTO prose_search_watermarks(work_id, indexed_at, source_fingerprint) VALUES (?, ?, ?) " <>
        "ON CONFLICT(work_id) DO UPDATE SET indexed_at = excluded.indexed_at, source_fingerprint = excluded.source_fingerprint",
      [work_uuid, DateTime.utc_now(), fingerprint]
    )

    :ok
  end

  # Capture the actual ordered IDs before slicing. BM25 statistics include the
  # global FTS corpus, so a different work may change ordering without changing
  # this work's source fingerprint. The cursor binds both independently.
  defp ordered_hits(work_uuid, query, ids) do
    {where, parameters, order} = search_condition(work_uuid, query, ids)

    %{rows: rows} =
      Repo.query!(
        "SELECT chapter_id FROM prose_search_index " <> where <> " ORDER BY " <> order,
        parameters
      )

    {:ok, Enum.map(rows, &hd/1)}
  end

  defp indexed_search(_, _, []), do: {:ok, []}

  defp indexed_search(work_uuid, query, ids) do
    {where, parameters, order} = search_condition(work_uuid, query, ids)

    if String.length(query) >= 3 do
      %{rows: rows} =
        Repo.query!(
          "SELECT chapter_id, chapter_title, snippet(prose_search_index, 3, '「', '」', '…', ?) FROM prose_search_index " <>
            where <> " ORDER BY " <> order,
          [@snippet_tokens | parameters]
        )

      {:ok, Enum.map(rows, fn [id, title, snippet] -> hit(id, title, snippet) end)}
    else
      %{rows: rows} =
        Repo.query!(
          "SELECT chapter_id, chapter_title, content FROM prose_search_index " <>
            where <> " ORDER BY " <> order,
          parameters
        )

      {:ok,
       Enum.map(rows, fn [id, title, content] -> hit(id, title, excerpt(content, query)) end)}
    end
  end

  defp search_condition(work_uuid, query, ids) do
    {where, params, order} =
      if String.length(query) >= 3 do
        {"WHERE work_id = ? AND prose_search_index MATCH ?", [work_uuid, fts_phrase(query)],
         "rank, chapter_id"}
      else
        pattern = "%" <> String.replace(query, ~r/[%_\\]/, fn c -> "\\" <> c end) <> "%"
        {"WHERE work_id = ? AND content LIKE ? ESCAPE '\\'", [work_uuid, pattern], "chapter_id"}
      end

    if is_nil(ids),
      do: {where, params, order},
      else:
        {where <> " AND chapter_id IN (SELECT value FROM json_each(?))",
         params ++ [Jason.encode!(ids)], order}
  end

  @doc "Derive index rows and actual source versions from canonical reading materials."
  def projection_rows(chapters) do
    chapters
    |> Enum.filter(& &1.has_prose)
    |> Enum.map(fn chapter ->
      # Source fingerprints identify the actual text and ownership, not its storage encoding.
      version =
        fingerprint(
          {chapter.id, chapter.title, chapter.seq, chapter.chapter_seq_complete,
           chapter.volume_ref, chapter.slot_ref, chapter.base_hash,
           Enum.map(chapter.scenes, &Map.delete(&1, :document))}
        )

      position = %{
        chapter_seq: chapter.seq,
        chapter_seq_complete: chapter.chapter_seq_complete,
        position_label: chapter.position_label,
        slot_ref: chapter.slot_ref
      }

      {chapter.id, chapter.title, position, chapter.content, version}
    end)
    |> Enum.sort_by(&elem(&1, 0))
  end

  # Index ranking/case folding discovers a chapter; exact byte coordinates
  # come only from its actual canonical body in the same snapshot. Count is
  # literal, case-sensitive, non-overlapping; a case-folded hit may have zero.
  defp with_navigation(hit, sources, query) do
    {position, body, version} = Map.fetch!(sources, hit.chapter_id)
    matches = literal_positions(body, query)

    hit
    |> Map.merge(position)
    |> Map.merge(%{
      version: version,
      source_hash: :crypto.hash(:sha256, body) |> Base.encode16(case: :lower),
      prose_total_chars: String.length(body),
      literal_match_count: length(matches),
      literal_matches:
        matches |> Enum.take(@literal_preview_limit) |> Enum.map(&literal_match(body, &1))
    })
  end

  defp literal_match(body, {start, length}) do
    from = body |> align_forward(max(start - @preview_before_bytes, 0))
    stop = body |> align_backward(min(byte_size(body), from + @preview_max_bytes))
    text = binary_part(body, from, stop - from)
    prefix = if from > 0, do: "…", else: ""
    suffix = if stop < byte_size(body), do: "…", else: ""

    %{
      byte_range: %{start: start, end: start + length},
      excerpt: %{byte_range: %{start: from, end: stop}, text: text},
      preview: prefix <> text <> suffix
    }
  end

  # Align only the window edges; keep every actual source byte between them.
  # The display ellipses are never part of the source excerpt.
  defp align_forward(body, offset) do
    if continuation_byte?(body, offset), do: align_forward(body, offset + 1), else: offset
  end

  defp align_backward(body, offset) do
    if continuation_byte?(body, offset), do: align_backward(body, offset - 1), else: offset
  end

  defp continuation_byte?(body, offset) when offset >= 0 and offset < byte_size(body),
    do: :binary.at(body, offset) in 128..191

  defp continuation_byte?(_body, _offset), do: false

  # ── 查询整形 ──

  # FTS5 查询语法转短语（引号内双引号转义）：trigram 下短语=子串匹配，
  # 同时中和用户输入里的 FTS 运算符。
  defp fts_phrase(query), do: "\"" <> String.replace(query, "\"", "\"\"") <> "\""

  defp excerpt(content, query) do
    case :binary.match(content, query) do
      {start, _len} ->
        from = max(start - @like_excerpt_chars, 0)
        prefix = if from > 0, do: "…", else: ""

        window =
          binary_part(content, from, min(byte_size(content) - from, @like_excerpt_chars * 3))

        prefix <> sanitize_utf8(window) <> "…"

      :nomatch ->
        String.slice(content, 0, @like_excerpt_chars)
    end
  end

  # binary_part 可能切在多字节中间：丢弃首尾坏字节，保住 UTF-8 合法性。
  defp sanitize_utf8(binary) do
    binary
    |> String.chunk(:valid)
    |> Enum.filter(&String.valid?/1)
    |> Enum.join()
  end

  defp hit(chapter_id, chapter_title, snippet) do
    %{chapter_id: chapter_id, chapter_title: chapter_title, snippet: snippet}
  end
end
