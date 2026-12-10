defmodule NovelCommon.RequestIR.MessageCoverage do
  @moduledoc """
  R03 以现有 run/message 坐标解析消息覆盖；只消费可信会话视图，不读库。

  canonical_ref 是派生定位事实，持久化前移除。选择器只引用旧 Scope 或已结束
  run 的纯模型讨论；作者、当前范围、活动 run 和工具组由各自契约保护。
  """
  alias NovelCommon.RequestIR

  @selector_keys ~w(run_id run_sequence role source_refs versions)a
  @identity_keys ~w(run_id workspace_id work_id session_id parent_turn_ref)a
  @execution_ref_keys ~w(provider_call_ref provider_run_ref)a

  def annotate(messages, run) do
    owner = field(run, :run_id)

    {annotated, _sequence} =
      Enum.map_reduce(messages, 0, fn message, sequence ->
        case identity(message) do
          %{run_id: ^owner, run_sequence: position} ->
            {message, max(sequence, position)}

          %{run_id: _foreign} ->
            {message, sequence}

          nil ->
            position = sequence + 1
            reference = Map.new(@identity_keys, &{&1, field(run, &1)})

            reference =
              Map.merge(reference, %{run_sequence: position, run_status: field(run, :status)})

            {Map.put(message, :canonical_ref, reference), position}
        end
      end)

    annotated
  end

  def strip(message) when is_map(message), do: Map.delete(message, :canonical_ref)
  def strip(message), do: message

  @doc "保留已提交坐标与真实状态（含本段）；仅重建本段未提交消息坐标，写入执行段前统一 strip/1。"
  def strip(message, current_run_id) do
    case identity(message) do
      %{run_id: id} when id != current_run_id ->
        message

      %{run_id: ^current_run_id} ->
        if is_binary(get_in(message, [:canonical_ref, :run_status])),
          do: message,
          else: strip(message)

      _ ->
        strip(message)
    end
  end

  def identity(%{canonical_ref: %{run_id: id, run_sequence: sequence}})
      when is_binary(id) and id != "" and is_integer(sequence) and sequence > 0,
      do: %{run_id: id, run_sequence: sequence}

  def identity(_message), do: nil

  @doc "真实作者原文及其来源身份；不从目录、目标或消息顺序猜测。"
  def author_source(%{role: "user", provenance: "author"} = message, run) do
    with %{} <- identity(message),
         true <- same_author_session?(field(message, :canonical_ref), run),
         [source] <- field(message, :source_refs),
         ref when is_binary(ref) <- field(source, :ref),
         true <- String.trim(ref) != "",
         [_ | _] = blocks <- field(message, :blocks),
         true <- Enum.all?(blocks, &match?(%{type: "text", text: text} when is_binary(text), &1)) do
      text = Enum.map_join(blocks, "", & &1.text)

      if String.valid?(text) and String.trim(text) != "", do: %{ref: ref, text: text}
    else
      _ -> nil
    end
  end

  def author_source(_message, _run), do: nil

  defp same_author_session?(source, run) do
    Enum.all?([:workspace_id, :work_id, :session_id], fn key ->
      actual = field(source, key)
      is_binary(actual) and String.trim(actual) != "" and actual == field(run, key)
    end)
  end

  def key(%{run_id: id, run_sequence: sequence}), do: {id, sequence}
  def key(_reference), do: nil

  def selector(message) do
    case identity(message) do
      nil ->
        nil

      reference ->
        Map.merge(reference, %{
          role: message.role,
          source_refs: Map.get(message, :source_refs, []),
          versions: Map.get(message, :versions, %{})
        })
    end
  end

  def valid_selector?(reference) when is_map(reference) do
    Enum.sort(Map.keys(reference)) == Enum.sort(@selector_keys) and
      is_binary(reference.run_id) and String.trim(reference.run_id) != "" and
      is_integer(reference.run_sequence) and reference.run_sequence > 0 and
      reference.role in ["scope_update", "assistant"] and
      is_list(reference.source_refs) and is_map(reference.versions)
  end

  def valid_selector?(_reference), do: false

  def resolve(messages, references) do
    indexed = Enum.with_index(messages)

    Enum.reduce_while(references, {:ok, []}, fn reference, {:ok, found} ->
      matches =
        Enum.filter(indexed, fn {message, _} -> key(identity(message)) == key(reference) end)

      with [{message, index}] <- matches,
           true <- same_evidence?(message, reference) do
        {:cont, {:ok, found ++ [%{message: message, index: index, reference: reference}]}}
      else
        [] -> {:halt, {:error, :checkpoint_unknown_message}}
        false -> {:halt, {:error, :checkpoint_message_evidence_mismatch}}
        [_ | _] -> {:halt, {:error, :checkpoint_ambiguous_message}}
      end
    end)
  end

  # Scope replacement does not prove release of independent operation material.
  def eligible?(
        %{
          message: %{
            role: "scope_update",
            blocks: [%{content: %{"operation_materials" => materials}}]
          }
        },
        _messages,
        _owner
      )
      when is_map(materials) and map_size(materials) > 0,
      do: false

  # A later Base does not replace a committed author action or run transition.
  def eligible?(
        %{
          message: %{
            role: "scope_update",
            versions: %{"change_reason" => reason}
          }
        },
        _messages,
        _owner
      )
      when reason in [
             "author_decision_committed",
             "run_transition_committed",
             "author_question_resolved"
           ],
      do: false

  def eligible?(%{message: %{role: "scope_update"} = message, index: index}, messages, owner) do
    source_run = get_in(message, [:canonical_ref, :run_id])
    completed = get_in(message, [:canonical_ref, :run_status]) == "completed"

    replacement_run =
      cond do
        source_run == owner -> owner
        completed -> owner
        true -> nil
      end

    not is_nil(replacement_run) and
      Enum.any?(Enum.drop(messages, index + 1), fn candidate ->
        candidate.role == "scope_update" and
          get_in(candidate, [:versions, "change_reason"]) not in [
            "run_transition_committed",
            "author_question_resolved"
          ] and
          get_in(candidate, [:canonical_ref, :run_id]) == replacement_run
      end)
  end

  def eligible?(%{message: message}, _messages, owner) do
    discussion?(message) and
      get_in(message, [:canonical_ref, :run_status]) == "completed" and
      get_in(message, [:canonical_ref, :run_id]) != owner
  end

  def discussion?(%{role: "assistant", provenance: "model", blocks: [_ | _] = blocks}),
    do: Enum.all?(blocks, &match?(%{type: "text", text: text} when is_binary(text), &1))

  def discussion?(_message), do: false

  @doc "收集现有执行引用；保持缺失未知及原字段错误，不修剪或制造身份。"
  def execution_refs(map) when is_map(map) do
    Enum.reduce_while(@execution_ref_keys, {:ok, %{}}, fn key, {:ok, refs} ->
      ref = Map.get(map, key, Map.get(map, to_string(key)))

      cond do
        is_nil(ref) -> {:cont, {:ok, refs}}
        valid_identity?(ref) -> {:cont, {:ok, Map.put(refs, key, ref)}}
        true -> {:halt, {:error, {:invalid_execution_ref, key}}}
      end
    end)
  end

  defp valid_identity?(value) when is_binary(value),
    do: String.valid?(value) and String.trim(value) != ""

  defp valid_identity?(_value), do: false

  @doc "Group selected discussion sources by their real author turn; other interaction facts are context, not additional coverage."
  def work_unit_sources(messages, selected) do
    discussions = Enum.filter(selected, &discussion?(&1.message))

    with {:ok, positions} <- turn_positions(messages, discussions) do
      discussions
      |> Enum.zip(positions)
      |> Enum.with_index()
      |> Enum.group_by(fn {{_source, {author_index, _ref}}, _index} -> author_index end)
      |> Enum.sort_by(&elem(&1, 0))
      |> Enum.reduce_while({:ok, []}, fn {author_index, entries}, {:ok, units} ->
        indices = Map.new(entries, fn {{source, _turn}, index} -> {source.index, index} end)

        case work_unit(messages, author_index, indices) do
          {:ok, unit} -> {:cont, {:ok, [unit | units]}}
          error -> {:halt, error}
        end
      end)
      |> case do
        {:ok, units} -> {:ok, Enum.reverse(units)}
        error -> error
      end
    end
  end

  defp work_unit(messages, author_index, selected) do
    author = Enum.at(messages, author_index)
    owner = Map.take(author.canonical_ref, @identity_keys)

    same_owner? = fn message ->
      Map.take(Map.get(message, :canonical_ref, %{}), @identity_keys) == owner
    end

    records =
      messages
      |> Enum.with_index()
      |> Enum.drop(author_index + 1)
      |> Enum.take_while(fn {message, _} ->
        not (same_owner?.(message) and message.role == "user" and message.provenance == "author")
      end)
      |> Enum.filter(fn {message, _} -> same_owner?.(message) and work_material?(message) end)
      |> Enum.map(fn {message, index} ->
        record =
          message
          |> Map.take([:role, :provenance, :blocks, :source_refs, :versions])
          |> Map.put(:source, identity(message))

        case Map.fetch(selected, index) do
          {:ok, source_index} -> Map.put(record, :source_index, source_index)
          :error -> record
        end
      end)

    with %{ref: ref, text: text} <- author_source(author, author.canonical_ref),
         true <- Enum.all?(records, &is_map(&1.source)),
         true <- Enum.count(records, &Map.has_key?(&1, :source_index)) == map_size(selected) do
      {:ok, %{author: %{source: identity(author), ref: ref, text: text}, messages: records}}
    else
      _ -> {:error, :discussion_work_unit_source_unavailable}
    end
  end

  defp work_material?(%{role: role})
       when role in ["assistant", "tool"],
       do: true

  defp work_material?(%{
         role: "scope_update",
         blocks: [%{content: %{"operation_materials" => materials}}]
       })
       when is_map(materials) and map_size(materials) > 0, do: true

  defp work_material?(_message), do: false

  @doc "在调用方给定历史时点定位本 run 当前作者回合；不能借后续消息追溯授权。"
  def current_turn_position(messages, %{operation_kind: "compaction", parent_turn_ref: nil}) do
    messages
    |> Enum.with_index()
    |> Enum.filter(fn {message, _} ->
      message.role == "user" and message.provenance == "author"
    end)
    |> List.last()
    |> author_position()
  end

  def current_turn_position(messages, %{run_id: owner}) do
    messages |> authors_for(owner) |> List.last() |> author_position()
  end

  def current_turn_position(_messages, _owner), do: {:error, :checkpoint_turn_range_unavailable}

  @doc "所有选中来源必须有真实作者归属，且不能属于 checkpoint 当时的当前回合。"
  def validate_turn_coverage(messages, selected, owner) do
    with {:ok, {current_index, _}} <- current_turn_position(messages, owner),
         {:ok, turns} <- turn_positions(messages, selected) do
      if Enum.any?(turns, &(elem(&1, 0) == current_index)),
        do: {:error, :checkpoint_current_turn_protected},
        else: :ok
    end
  end

  @doc "Resolve author positions in the same order as the selected sources."
  def turn_positions(messages, selected) do
    Enum.reduce_while(selected, {:ok, []}, fn %{message: message, index: index}, {:ok, turns} ->
      case messages |> author_for(message, index) |> author_position() do
        {:ok, turn} -> {:cont, {:ok, [turn | turns]}}
        {:error, _} = error -> {:halt, error}
      end
    end)
    |> case do
      {:ok, turns} -> {:ok, Enum.reverse(turns)}
      error -> error
    end
  end

  defp author_position({%{source_refs: [ref]} = author, index}) do
    id = field(ref, :ref)

    if identity(author) != nil and is_binary(id) and String.trim(id) != "",
      do: {:ok, {index, id}},
      else: {:error, :checkpoint_turn_range_unavailable}
  end

  defp author_position(_author), do: {:error, :checkpoint_turn_range_unavailable}

  def source_ref(reference),
    do: %{ref: "session_message:#{reference.run_id}:#{reference.run_sequence}", version: 1}

  defp same_evidence?(message, reference) do
    actual = Map.take(selector(message), @selector_keys)
    RequestIR.json_value(actual) == RequestIR.json_value(reference)
  end

  defp author_for(messages, message, index) do
    authors = authors_for(messages, get_in(message, [:canonical_ref, :run_id]))
    preceding = Enum.filter(authors, &(elem(&1, 1) < index))
    List.last(preceding) || if(message.role == "scope_update", do: List.first(authors))
  end

  defp authors_for(messages, owner) when is_binary(owner) and owner != "" do
    messages
    |> Enum.with_index()
    |> Enum.filter(fn {candidate, _} ->
      candidate.role == "user" and candidate.provenance == "author" and
        get_in(candidate, [:canonical_ref, :run_id]) == owner
    end)
  end

  defp authors_for(_messages, _owner), do: []

  defp field(map, key) when is_map(map), do: Map.get(map, key) || Map.get(map, to_string(key))
  defp field(_map, _key), do: nil
end
