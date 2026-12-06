defmodule NovelApplication.SessionMessageRead do
  @moduledoc """
  当前可信会话的历史发现和原文读取适配器。

  发现按字面词或目录提供有限预览及真实读取坐标，不授予原文来源资格；原文读取
  仍须明确 run/段内序号与 Unicode grapheme offset。作品与会话作用域来自调用方，
  身份、版本和顺序由 AuthoringSessionLog 校验；作者与模型纯文本逐字读取，实际
  scope/checkpoint 与原生工具交换按原记录结构读取，不以历史内容授予当前授权。
  """

  alias NovelApplication.AuthoringTranscript.Codec
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelPersistence.{AuthoringSessionLog, WorkSessionRepo}

  @page_graphemes 6000

  @spec run(String.t(), String.t(), String.t()) :: {:ok, map()} | {:error, term()}
  def run(work_id, query, session_id) when is_binary(work_id) and is_binary(session_id) do
    with {:ok, locator} <- parse_query(query),
         :ok <- validate_session(work_id, session_id),
         {:ok, %{rows: rows}} <- AuthoringSessionLog.fetch_session(session_id),
         {:ok, row, index} <- find_message(rows, work_id, session_id, locator),
         {:ok, validation} <- response_validation(rows, index),
         {:ok, text, format} <- visible_text(row),
         :ok <- validate_offset(locator.offset, text) do
      {:ok, observation(row, text, query, locator.offset, validation) |> describe_format(format)}
    end
  end

  def run(_work_id, _query, _session_id), do: {:error, :session_message_session_not_found}

  @discovery_page_size 8
  @discovery_query_bytes 256
  @discovery_preview_bytes 1024

  @doc "在可信会话原始历史中按字面词或目录发现有界消息坐标，不授予原文读取资格。"
  def search(work_id, query, session_id) when is_binary(work_id) and is_binary(session_id) do
    with {:ok, selector} <- parse_search_query(query),
         :ok <- validate_session(work_id, session_id),
         {:ok, %{rows: rows}} <- AuthoringSessionLog.fetch_session(session_id),
         :ok <- validate_search_scope(rows, work_id, session_id),
         {:ok, page, total} <- search_page(rows, selector),
         {:ok, items} <- discovery_items(rows, page, selector.query) do
      {:ok, discovery_observation(work_id, session_id, query, selector, items, total)}
    end
  end

  def search(_work_id, _query, _session_id), do: {:error, :session_message_session_not_found}

  @doc "发现查询只接受字面查询词和目录页坐标；空词表示目录。"
  def parse_search_query(query) when is_binary(query) and byte_size(query) <= 2048 do
    case Jason.decode(query) do
      {:ok, %{"query" => needle, "offset" => offset} = decoded}
      when map_size(decoded) == 2 and is_binary(needle) and
             byte_size(needle) <= @discovery_query_bytes and is_integer(offset) and offset >= 0 ->
        {:ok, %{kind: "directory", query: needle, offset: offset}}

      _ ->
        {:error, :invalid_session_message_search_query}
    end
  end

  def parse_search_query(_query), do: {:error, :invalid_session_message_search_query}

  defp validate_search_scope(rows, work_id, session_id) do
    if Enum.all?(rows, &(&1.work_id == work_id and &1.session_id == session_id)),
      do: :ok,
      else: {:error, :session_message_scope_mismatch}
  end

  defp search_page(rows, selector) do
    matches =
      rows
      |> Enum.with_index()
      |> Enum.flat_map(&search_match(&1, selector.query))

    total = length(matches)

    if selector.offset <= total,
      do: {:ok, Enum.slice(matches, selector.offset, @discovery_page_size), total},
      else: {:error, :session_message_offset_out_of_range}
  end

  defp search_match({row, index}, needle) do
    case visible_text(row) do
      {:ok, text, format} ->
        if needle == "" or String.contains?(text, needle),
          do: [{row, index, text, format}],
          else: []

      {:error, :session_message_not_readable} ->
        []
    end
  end

  defp discovery_items(rows, page, needle) do
    messages = validation_messages(rows)

    Enum.reduce_while(page, {:ok, []}, fn {row, index, text, format}, {:ok, items} ->
      case MessageCoverage.response_validation(messages, index) do
        {:ok, validation} ->
          item = discovery_item(row, text, needle, validation)

          item =
            if format == :canonical_json,
              do: Map.put(item, :material_format, "canonical_json"),
              else: item

          {:cont, {:ok, [item | items]}}

        error ->
          {:halt, error}
      end
    end)
    |> case do
      {:ok, items} -> {:ok, Enum.reverse(items)}
      error -> error
    end
  end

  defp discovery_item(row, text, needle, validation) do
    %{ref: ref, version: version} = MessageCoverage.source_ref(row)

    %{
      source_ref: ref,
      version: version,
      source_hash: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower),
      role: row.role,
      provenance: row.message["provenance"],
      run_status: row.run_status,
      session_sequence: row.sequence,
      response_validation_status: if(validation, do: validation.status, else: nil),
      preview: discovery_preview(text, needle),
      read_request: %{
        tool: "session_message_read",
        query: Jason.encode!(%{run_id: row.run_id, run_sequence: row.run_sequence, offset: 0})
      }
    }
  end

  defp discovery_preview(text, "") do
    bounded_preview(String.slice(text, 0, 120))
  end

  defp discovery_preview(text, needle) do
    [_before, suffix] = String.split(text, needle, parts: 2)
    bounded_preview(needle <> String.slice(suffix, 0, 80))
  end

  defp bounded_preview(preview) when byte_size(preview) <= @discovery_preview_bytes, do: preview
  defp bounded_preview(_preview), do: ""

  defp discovery_observation(work_id, session_id, query, selector, items, total) do
    stop = selector.offset + length(items)

    %{
      tool: "session_message_search",
      query: query,
      summary: "本页提供 #{length(items)} 个历史消息定位线索（共 #{total} 条字面命中或目录项）；不是完整原文。",
      refs: [],
      versions: %{},
      outcome: :partial,
      coverage: %{
        kind: "directory",
        query: selector.query,
        offset: selector.offset,
        returned_items: length(items),
        total_items: total,
        work_id: work_id,
        session_id: session_id,
        exhaustive: false
      },
      omissions: ["预览与字面命中不是完整原文或语义结论；未命中不能证明相关内容不存在。"],
      next_offset: if(stop < total, do: stop, else: nil),
      facts: %{items: items},
      activity_summary: "已查找会话历史消息。"
    }
  end

  @doc "原文读取与续读门禁共用的严格消息坐标解析；不访问持久层。"
  @spec parse_query(term()) :: {:ok, map()} | {:error, :invalid_session_message_query}
  def parse_query(query) when is_binary(query) do
    case Jason.decode(query) do
      {:ok, %{"run_id" => run_id, "run_sequence" => sequence, "offset" => offset} = decoded}
      when map_size(decoded) == 3 and is_binary(run_id) and byte_size(run_id) > 0 and
             is_integer(sequence) and sequence > 0 and is_integer(offset) and offset >= 0 ->
        {:ok, %{run_id: run_id, run_sequence: sequence, offset: offset}}

      _ ->
        {:error, :invalid_session_message_query}
    end
  end

  def parse_query(_query), do: {:error, :invalid_session_message_query}

  defp validate_session(work_id, session_id) do
    case WorkSessionRepo.get_by_work(work_id, session_id) do
      nil -> {:error, :session_message_session_not_found}
      _session -> :ok
    end
  end

  defp find_message(rows, work_id, session_id, locator) do
    case Enum.find(
           Enum.with_index(rows),
           fn {row, _index} ->
             row.run_id == locator.run_id and row.run_sequence == locator.run_sequence
           end
         ) do
      nil ->
        {:error, :session_message_not_found}

      {%{work_id: ^work_id, session_id: ^session_id} = row, index} ->
        {:ok, row, index}

      _row ->
        {:error, :session_message_scope_mismatch}
    end
  end

  # 坐标和顺序来自同一 fetch_session 的原行；共同 binding owner 核拒收身份，
  # 不从 run 状态、通知文字或当前页面反推响应是否曾经发布。
  defp response_validation(rows, index) do
    MessageCoverage.response_validation(validation_messages(rows), index)
  end

  defp validation_messages(rows) do
    rows
    |> Enum.map(& &1.message)
    |> Codec.normalize_messages()
    |> Enum.zip(rows)
    |> Enum.map(fn {message, row} ->
      owner =
        Map.take(row, [
          :run_id,
          :run_sequence,
          :workspace_id,
          :work_id,
          :session_id,
          :parent_turn_ref,
          :run_status
        ])

      Map.put(message, :canonical_ref, owner)
    end)
  end

  defp visible_text(
         %{
           role: role,
           message: %{"role" => role, "provenance" => provenance, "blocks" => [_ | _] = blocks}
         } = row
       )
       when (role == "user" and provenance == "author") or
              (role == "assistant" and provenance == "model") do
    cond do
      Enum.all?(blocks, &match?(%{"type" => "text", "text" => text} when is_binary(text), &1)) ->
        {:ok, Enum.map_join(blocks, "", &Map.fetch!(&1, "text")), :original_text}

      role == "assistant" and Enum.any?(blocks, &match?(%{"type" => "tool_call"}, &1)) ->
        structured_text(row)

      true ->
        {:error, :session_message_not_readable}
    end
  end

  defp visible_text(
         %{
           role: role,
           message: %{"role" => role, "provenance" => provenance, "blocks" => [_ | _]}
         } = row
       )
       when (role in ["scope_update", "checkpoint"] and provenance == "application") or
              (role == "tool" and provenance == "tool_result"),
       do: structured_text(row)

  defp visible_text(_row), do: {:error, :session_message_not_readable}

  # Only the public canonical message contract is read. Provider-private
  # continuation state is not history material for another model request.
  defp structured_text(%{message: message}) do
    fields = Map.take(message, ~w(role provenance blocks source_refs versions base_refs))
    {:ok, Jason.encode!(fields), :canonical_json}
  end

  defp describe_format(observation, :original_text), do: observation

  defp describe_format(observation, :canonical_json) do
    observation
    |> put_in([:coverage, :material_format], "canonical_json")
    |> put_in([:facts, :material_format], "canonical_json")
    |> put_in([:facts, :authority], "historical_only")
  end

  defp validate_offset(offset, text) do
    if offset <= String.length(text),
      do: :ok,
      else: {:error, :session_message_offset_out_of_range}
  end

  defp observation(row, text, query, offset, validation) do
    page = String.slice(text, offset, @page_graphemes)
    total = String.length(text)
    stop = offset + String.length(page)
    byte_start = text |> String.slice(0, offset) |> byte_size()
    %{ref: source_ref, version: source_version} = MessageCoverage.source_ref(row)
    omissions = omissions(offset, stop, total)

    %{
      tool: "session_message_read",
      query: query,
      summary: page,
      refs: [source_ref],
      versions: %{source_ref => source_version},
      source_hash: :crypto.hash(:sha256, text) |> Base.encode16(case: :lower),
      outcome: if(omissions == [], do: :observed, else: :partial),
      coverage: %{
        offset_unit: "unicode_grapheme",
        range: %{start: offset, end_exclusive: stop},
        total_graphemes: total,
        byte_range: %{start: byte_start, end_exclusive: byte_start + byte_size(page)},
        total_bytes: byte_size(text)
      },
      omissions: omissions,
      next_offset: if(stop < total, do: stop, else: nil),
      facts: %{
        run_id: row.run_id,
        run_sequence: row.run_sequence,
        session_sequence: row.sequence,
        parent_turn_ref: row.parent_turn_ref,
        run_status: row.run_status,
        role: row.role,
        provenance: row.message["provenance"],
        source_refs: row.message["source_refs"] || [],
        workspace_id: row.workspace_id,
        work_id: row.work_id,
        session_id: row.session_id,
        format_version: row.format_version
      },
      activity_summary: "已回查会话原文。"
    }
    |> put_validation_result(validation)
  end

  defp put_validation_result(observation, nil), do: observation

  defp put_validation_result(observation, validation),
    do: put_in(observation, [:facts, :validation_result], RequestIR.json_value(validation))

  defp omissions(offset, stop, total) do
    prefix =
      if offset > 0,
        do: ["原文 Unicode grapheme 区间 [0, #{offset}) 未包含在本页；可用 offset=0 回查。"],
        else: []

    suffix =
      if stop < total,
        do: ["原文 Unicode grapheme 区间 [#{stop}, #{total}) 未包含在本页；按 next_offset 续读。"],
        else: []

    prefix ++ suffix
  end
end
