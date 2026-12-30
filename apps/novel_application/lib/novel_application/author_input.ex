defmodule NovelApplication.AuthorInput do
  @moduledoc "在本次实际请求与原会话提交之间核实作者输入。"
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelDomain.{AuthorLiteral, AuthorSelection}
  alias NovelPersistence.InteractionRepo

  @goal_only "current_goal"
  def goal_only, do: @goal_only

  # 提取原话和登记取舍共用真实输入资格。试接一稿及中途查证只供本次问答。
  defp registration(%{"answer_scope" => @goal_only}), do: {:error, :current_goal_only}
  defp registration(_), do: :ok

  @doc "执行段可以更换。只继承当前创作要求及这个目标实际收到的答复，跨目标重新授权。"
  def for_goal?(data, run, answers, purpose \\ :registration) do
    with :ok <- registration(data),
         %{"agent_run_id" => id, "submission_id" => turn, "submission" => submission} <- data do
      current = run.goal["source_ref"] == "author_input:" <> turn

      case submission do
        %{"kind" => kind, "material" => material} when kind in ["start", "steer"] ->
          current and purpose == :decision and
            not NovelApplication.DraftDiscussion.consulting?(material)

        %{"kind" => kind} when kind in ["start", "steer"] ->
          current

        %{"kind" => "answer", "question_ref" => question, "expected_goal_version" => version} ->
          is_binary(question) and version == run.goal["version"] and
            (id == run.run_id or turn in answers)

        _ ->
          false
      end
    else
      _ -> false
    end
  end

  def committed(
        %{
          work_id: work,
          session_id: session,
          actual_request: %RequestIR{run: %{work_id: work, session_id: session}} = request
        },
        "author_input:" <> turn = ref
      ) do
    with {:ok, source} <- supplied_author_source(request, ref) do
      verify_committed(source, InteractionRepo.author_submission({work, session}, turn))
    end
  end

  def committed(_, _), do: {:error, :author_source_required}

  @doc "Batch verified original author inputs selected in the actual request."
  def committed_sources(%RequestIR{run: %{work_id: work, session_id: session}} = request) do
    sources = supplied_sources(request)
    turns = for {"author_input:" <> turn, _} <- sources, do: turn
    rows = InteractionRepo.author_submissions({work, session}, turns)

    for {"author_input:" <> turn = ref, source} <- sources,
        {:ok, verified, row} <- [verify_committed(source, Map.get(rows, turn))],
        into: %{},
        do: {ref, {verified, row}}
  end

  def committed_sources(_), do: %{}

  defp verify_committed(source, %{content: %{"text" => committed}} = row) do
    with true <- source.text == committed || {:error, :author_source_changed},
         :ok <- registration(row.content) do
      {:ok, source, row}
    end
  end

  defp verify_committed(_, _), do: {:error, :author_source_required}

  @doc "Resolve a committed author source that is eligible for an independent current decision."
  def committed_decision(context, ref) do
    with {:ok, input, row} <- committed(context, ref),
         true <-
           for_goal?(
             row.content,
             context.actual_request.run,
             Map.get(context, :answer_refs, []),
             :decision
           ) do
      {:ok, input, row}
    else
      {:error, _} = error -> error
      _ -> {:error, :author_source_required}
    end
  end

  @history_tool "session_message_read"

  @doc "Enumerate complete actual supplied author messages, excluding ambiguous identities and non-author records."
  def supplied_sources(request), do: supplied_sources(request, :all)

  defp supplied_sources(%RequestIR{supply: %{}, context_scope: :session} = request, selector) do
    direct =
      for message <- RequestIR.supplied_messages(request),
          %{ref: "author_input:" <> turn = ref} = source <- [
            MessageCoverage.author_source(message, request.run)
          ],
          turn != "" and (selector == :all or ref == selector),
          do: source

    for {ref, [source]} <-
          Enum.group_by(
            Enum.uniq(direct ++ historical_author_sources(request, selector)),
            & &1.ref
          ),
        into: %{},
        do: {ref, source}
  end

  defp supplied_sources(_, _), do: %{}

  @doc "Use the actual selected RequestIR, never the full unsupplied session or an assistant quote."
  def supplied_author_source(request, "author_input:" <> turn = ref) when turn != "" do
    case Map.fetch(supplied_sources(request, ref), ref) do
      {:ok, source} -> {:ok, source}
      :error -> {:error, :author_source_required}
    end
  end

  def supplied_author_source(_, _), do: {:error, :author_source_required}

  # Only complete, actually supplied same-record history may supply original author text.
  defp historical_author_sources(request, selector) do
    request
    |> RequestIR.Observation.usable_observations()
    |> Enum.flat_map(&historical_page/1)
    |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
    |> Enum.flat_map(fn {{run_id, sequence, _version, total}, pages} ->
      with {:ok, [record | entries]} <- complete_history_entries(pages, total),
           %{
             "kind" => "record",
             "block_count" => count,
             "covered_source_count" => 0,
             "data" => %{
               "role" => "user",
               "provenance" => "author",
               "source_refs" => [%{"ref" => ref}]
             }
           } <- record,
           true <- is_integer(count) and count > 0,
           "author_input:" <> turn <- ref,
           true <- turn != "" and (selector == :all or ref == selector),
           groups = Enum.chunk_by(entries, & &1["index"]),
           true <- length(groups) == count,
           {:ok, blocks} <- author_blocks(groups),
           message = %{
             role: "user",
             provenance: "author",
             source_refs: [%{ref: ref}],
             blocks: blocks,
             canonical_ref:
               Map.merge(Map.take(request.run, [:work_id, :session_id]), %{
                 run_id: run_id,
                 run_sequence: sequence
               })
           },
           %{ref: ^ref} = source <- MessageCoverage.author_source(message, request.run) do
        [source]
      else
        _ -> []
      end
    end)
  end

  defp historical_page(
         %{
           content: %{
             "tool" => @history_tool,
             "run_id" => run,
             "run_sequence" => seq,
             "offset" => offset,
             "returned" => returned,
             "total" => total,
             "entries" => entries
           },
           coverage: %{
             "kind" => "history_entry_range",
             "offset" => offset,
             "returned" => returned,
             "total" => total
           }
         } = obs
       )
       when is_binary(run) and is_integer(seq) and seq > 0 and
              is_integer(offset) and offset >= 0 and is_integer(returned) and returned > 0 and
              is_integer(total) and offset + returned <= total and is_list(entries) and
              length(entries) == returned do
    locator = "session_message:#{run}:#{seq}"
    version = RequestIR.Observation.source_version(obs)

    if is_binary(version) and
         Enum.any?(RequestIR.json_value(obs.source_refs), &match?(%{"ref" => ^locator}, &1)),
       do: [{{run, seq, version, total}, {offset, entries}}],
       else: []
  end

  defp historical_page(_), do: []

  defp complete_history_entries(pages, total) do
    pages
    |> Enum.uniq()
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.reduce_while({0, []}, fn {offset, entries}, {covered, acc} ->
      if offset == covered,
        do: {:cont, {offset + length(entries), [entries | acc]}},
        else: {:halt, :incomplete}
    end)
    |> case do
      {^total, chunks} -> {:ok, chunks |> Enum.reverse() |> Enum.concat()}
      _ -> {:error, :author_source_required}
    end
  end

  defp author_blocks(groups) do
    groups
    |> Enum.with_index()
    |> Enum.reduce_while({:ok, []}, fn {group, index}, {:ok, acc} ->
      if Enum.all?(group, &(&1["kind"] == "block" and &1["index"] == index)) do
        case author_block(group) do
          {:ok, text} -> {:cont, {:ok, [RequestIR.text_block(text) | acc]}}
          _ -> {:halt, :error}
        end
      else
        {:halt, :error}
      end
    end)
    |> case do
      {:ok, blocks} -> {:ok, Enum.reverse(blocks)}
      _ -> :error
    end
  end

  defp author_block([%{"data" => %{"type" => "text", "text" => text}}]) when is_binary(text),
    do: {:ok, text}

  defp author_block([%{"part_count" => count} | _] = parts)
       when is_integer(count) and count > 0 do
    {type, text} = Enum.split_with(parts, &(&1["path"] == ["type"]))

    with true <- length(parts) == count,
         true <- Enum.map(parts, & &1["part_index"]) == Enum.to_list(0..(count - 1)),
         true <- Enum.all?(parts, &(&1["part_count"] == count)),
         [%{"value" => "text"}] <- type,
         true <- Enum.all?(text, &(&1["path"] == ["text"])) do
      author_text_fragments(text)
    else
      _ -> :error
    end
  end

  defp author_block(_), do: :error

  defp author_text_fragments([%{"value" => text} = part])
       when is_binary(text) and not is_map_key(part, "text_offset"),
       do: {:ok, text}

  defp author_text_fragments([%{"text_total" => total} | _] = parts)
       when is_integer(total) and total > 0 do
    parts
    |> Enum.reduce_while({0, []}, fn
      %{"text_offset" => offset, "text_total" => ^total, "value" => text}, {offset, chunks}
      when is_binary(text) and byte_size(text) > 0 and offset + byte_size(text) <= total ->
        {:cont, {offset + byte_size(text), [text | chunks]}}

      _, _ ->
        {:halt, :error}
    end)
    |> case do
      {^total, chunks} -> {:ok, chunks |> Enum.reverse() |> IO.iodata_to_binary()}
      _ -> :error
    end
  end

  defp author_text_fragments(_), do: :error

  @doc "Bind an excerpt to its previously verified committed input and exact original byte range."
  def excerpt_reference(input, row, selector) do
    with {:ok, statement, span} <- AuthorSelection.excerpt(input.text, selector) do
      source =
        Map.merge(Map.take(span, ~w(start_byte end_byte)), %{
          "work_id" => row.work_id,
          "input_id" => row.id,
          "input_ref" => input.ref,
          "session_id" => row.session_id,
          "message_hash" => AuthorLiteral.hash(input.text)
        })

      {:ok, statement, source}
    end
  end

  def selector_schema do
    %{
      "anyOf" =>
        [
          %{
            "type" => "object",
            "properties" => %{"whole" => %{"const" => true}},
            "required" => ["whole"],
            "additionalProperties" => false
          },
          %{
            "type" => "object",
            "properties" => %{"lines" => range_schema(1)},
            "required" => ["lines"],
            "additionalProperties" => false
          }
        ] ++ excerpt_schema()["anyOf"]
    }
  end

  @doc "一次只取明确的一处原文。重复引文可按出现次序或实际字节范围消歧。"
  def excerpt_schema do
    %{
      "anyOf" => [
        %{
          "type" => "object",
          "properties" => %{
            "quote" => %{"type" => "string", "minLength" => 1},
            "occurrence" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "引文重复时选择第几次出现，从 1 开始，重叠也计入。"
            }
          },
          "required" => ["quote"],
          "additionalProperties" => false
        },
        %{
          "type" => "object",
          "properties" => %{"byte_range" => range_schema(0)},
          "required" => ["byte_range"],
          "additionalProperties" => false
        }
      ]
    }
  end

  defp range_schema(minimum),
    do: %{
      "type" => "array",
      "items" => %{"type" => "integer", "minimum" => minimum},
      "minItems" => 2,
      "maxItems" => 2
    }
end
