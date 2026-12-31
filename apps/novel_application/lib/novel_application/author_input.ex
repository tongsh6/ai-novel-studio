defmodule NovelApplication.AuthorInput do
  @moduledoc "从实际供给取得会话原文，按同次提交查交互记录和用途。"
  alias NovelApplication.DraftDiscussion
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelDomain.AuthorSelection
  alias NovelFoundation.ID
  alias NovelPersistence.InteractionRepo

  @enforce_keys [:work_id, :session_id, :turn_id, :text, :submission]
  defstruct @enforce_keys ++ [:run_id, :created_at]

  def start(scope, params) do
    new(scope, nil, params, DraftDiscussion.submission(field(params, :material)))
  end

  def steer(scope, run, params) do
    submission =
      DraftDiscussion.submission(field(params, :material), "steer")
      |> Map.put("expected_goal_version", field(params, :expected_goal_version))
      |> Map.put("visible_material_ref", field(params, :visible_material_ref))

    new(scope, run, params, submission)
  end

  def answer(scope, run, params) do
    fields =
      ~w(question_ref source_turn_ref target_ref action_id candidate_ref expected_goal_version)a

    action = Map.new(fields, &{Atom.to_string(&1), field(params, &1)})

    submission =
      for key <- [:profile_edit, :content_edit, :outline_edit],
          edit = field(params, key),
          not is_nil(edit),
          into: Map.put(action, "kind", "answer"),
          do: {Atom.to_string(key), edit}

    new(scope, run, params, submission)
  end

  defp new({work, session}, run, params, submission) do
    %__MODULE__{
      work_id: work,
      session_id: session,
      run_id: run,
      turn_id: field(params, :turn_id) || ID.unique("turn"),
      text: field(params, :text) || "",
      created_at: field(params, :created_at),
      submission: submission
    }
  end

  defp field(params, key), do: Map.get(params, key) || Map.get(params, Atom.to_string(key))

  def scope(%__MODULE__{work_id: work, session_id: session}), do: {work, session}

  # 一组问答可能跨运行提交，保留作答当时的身份和实际接收这次提交的执行段。
  def from_reply(state, item) do
    %__MODULE__{
      work_id: state.work_id,
      session_id: state.session_id,
      turn_id: item["turn"],
      run_id: item["run_id"],
      text: item["text"],
      created_at: item["created_at"],
      submission: item["submission"]
    }
  end

  def message(%__MODULE__{} = input, kind, relations \\ %{}) do
    RequestIR.message(:user, :author, [RequestIR.text_block(input.text)], %{
      source_refs: [%{ref: "author_input:" <> input.turn_id}],
      author_turn: Map.put(relations, "kind", kind)
    })
  end

  def interaction(%__MODULE__{} = input, run_id, extra \\ %{}) do
    metadata =
      Map.merge(extra, %{
        "agent_run_id" => run_id,
        "submission_id" => input.turn_id,
        "submission" => input.submission
      })

    # 客户端时间随原投递保留。提交顺序和操作先后沿用服务端序号及入库时间。
    metadata =
      if is_binary(input.created_at),
        do: Map.put(metadata, "client_created_at", input.created_at),
        else: metadata

    {:author,
     input |> Map.take([:work_id, :session_id, :turn_id, :text]) |> Map.put(:metadata, metadata)}
  end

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

  # 外层已按作品、会话和提交号取唯一记录。接续旧答复时核对的是原提交所在的执行段。
  defp verify_committed(
         %{ref: "author_input:" <> turn, origin: %{run_id: run}} = source,
         %{turn_id: turn, content: %{"submission_id" => turn, "agent_run_id" => run}} = row
       ) do
    with :ok <- registration(row.content), do: {:ok, source, row}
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
    direct = MessageCoverage.author_sources(request)
    history = historical_author_sources(request, selector)

    # 原消息和完整回查可以同时在场，按原消息坐标合并；不同发言即使同文也各自保留。
    sources =
      (direct ++ history)
      |> Enum.uniq_by(& &1.origin)
      |> Enum.group_by(& &1.ref)

    for {"author_input:" <> turn = ref, [source]} <- sources,
        turn != "" and (selector == :all or ref == selector),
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
          "session_id" => row.session_id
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
  def quote_schema do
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
    }
  end

  def excerpt_schema do
    %{
      "anyOf" => [
        quote_schema(),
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
