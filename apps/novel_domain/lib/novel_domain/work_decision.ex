defmodule NovelDomain.WorkDecision do
  @moduledoc "作者的一项决定。身份跨修订不变，内容、范围与每次变更的原始依据分别保留。"

  alias NovelDomain.{AuthorLiteral, AuthorSelection}
  alias NovelFoundation.ID

  @kind "work_decision"
  @prefix @kind <> ":"
  @record "record"
  @defer "defer"
  @later "later"
  @adjust "adjust"
  @withdraw "withdraw"
  @facet "decisions"

  @enforce_keys [:ref, :version, :operation, :statement, :scope, :source, :key]
  defstruct @enforce_keys ++ [:previous, :subject]

  def kind, do: @kind
  def review_reason, do: "work_decision_changed"

  @doc "只核对稿件真正选用的作者取舍，旧稿中的提名、同名和未使用的资料不构成依赖。"
  def dependencies(%{"material_basis" => bases}) when is_list(bases), do: material_refs(bases)
  def dependencies(_), do: []

  def material_refs(bases) do
    for %{"kind" => @facet, "ref" => ref, "version" => version} <- bases, do: {ref, version}
  end

  def reference?(@prefix <> _), do: true
  def reference?(_), do: false
  def facet, do: @facet
  def record_tool, do: "record_author_decisions"
  def revise_tool, do: "revise_author_decisions"
  def withdraw_tool, do: "withdraw_author_decisions"
  def defer_tool, do: "defer_author_choice"
  def withdraw_deferred_tool, do: "withdraw_deferred_choice"
  def revise_deferred_timing_tool, do: "revise_deferred_timing"

  def tools,
    do: [
      record_tool(),
      revise_tool(),
      withdraw_tool(),
      defer_tool(),
      withdraw_deferred_tool(),
      revise_deferred_timing_tool()
    ]

  def withdraw_operation, do: @withdraw
  def adjust_operation, do: @adjust
  def record_operation, do: @record
  def operations, do: [@record, @adjust, @withdraw, @defer]
  def defer_operation, do: @defer
  def later_facet, do: @later
  def active?(%__MODULE__{operation: operation}), do: operation != @withdraw

  def record(statement, subject, scope, source),
    do: open(@record, statement, subject, scope, source)

  def defer(statement, scope, source), do: open(@defer, statement, nil, scope, source)

  defp open(operation, statement, subject, scope, source) do
    id = ID.uuid()

    %__MODULE__{
      ref: @prefix <> id,
      version: id,
      operation: operation,
      statement: statement,
      subject: subject,
      scope: scope,
      source: source,
      key: source_key(source)
    }
  end

  @doc "仅在已经核实的旧项内选择仍有效的独立原话。位置相对旧项，不授予整条旧消息的写入权。"
  def change(decision, op, text, source, []), do: change(decision, op, text, source)

  def change(decision, op, text, source, selectors) when is_list(selectors) do
    ranges =
      for selector <- selectors,
          {:ok, _, span} <- [AuthorSelection.excerpt(decision.statement, selector)],
          do: [span["start_byte"], span["end_byte"]]

    sorted = Enum.sort(ranges)

    if length(ranges) == length(selectors) and disjoint?(sorted, 0) and
         Enum.sum(for [a, b] <- sorted, do: b - a) < byte_size(decision.statement) do
      change(decision, op, text, Map.put(source, "kept_ranges", sorted))
    else
      {:error, :invalid_kept_selection}
    end
  end

  def change(_, _, _, _, _), do: {:error, :invalid_kept_selection}

  @doc "局部修订：明确被替代的一处旧意，其余实质原话按原话保留。连接处的空白与分隔标点无需单列。"
  def revise(%__MODULE__{} = decision, text, source, replace, selectors)
      when is_list(selectors) and selectors != [] do
    with {:ok, replace_span} <- replace_span(decision.statement, replace),
         {:ok, spans} <- keep_spans(decision.statement, selectors),
         true <- disjoint_all?([replace_span | spans]) || {:error, :invalid_kept_selection},
         true <-
           covered?(decision.statement, Enum.sort([replace_span | spans])) ||
             {:error, :incomplete_kept_selection} do
      change(decision, @adjust, text, source, selectors)
    else
      {:error, _} = error -> error
    end
  end

  def revise(_decision, _text, _source, _replace, _selectors),
    do: {:error, :invalid_kept_selection}

  @doc "局部撤回：明确要撤的几处旧话，其余仍独立成立的原话按原话保留。"
  def withdraw(%__MODULE__{} = decision, text, source, removes, selectors)
      when is_list(removes) and removes != [] and is_list(selectors) and selectors != [] do
    with {:ok, spans} <- withdraw_spans(decision.statement, removes),
         {:ok, keeps} <- keep_spans(decision.statement, selectors),
         true <- disjoint_all?(spans ++ keeps) || {:error, :invalid_kept_selection},
         true <-
           covered?(decision.statement, Enum.sort(spans ++ keeps)) ||
             {:error, :incomplete_kept_selection} do
      change(decision, @withdraw, text, source, selectors)
    else
      {:error, _} = error -> error
    end
  end

  def withdraw(_decision, _text, _source, _removes, _selectors),
    do: {:error, :invalid_kept_selection}

  # 要撤的旧话必须是有实质内容的连续原话，不能只撤分隔标点。
  defp withdraw_spans(statement, selectors) do
    Enum.reduce_while(selectors, {:ok, []}, fn selector, {:ok, acc} ->
      case excerpt(statement, selector) do
        {:ok, value, span} ->
          if separators?(value),
            do: {:halt, {:error, :invalid_withdrawn_selection}},
            else: {:cont, {:ok, [range(span) | acc]}}

        {:error, :ambiguous_author_selection} ->
          {:halt, {:error, :ambiguous_author_selection}}

        _ ->
          {:halt, {:error, :invalid_withdrawn_selection}}
      end
    end)
  end

  @doc "调整暂缓事项的再谈时机：原问题、范围和原件关系保留，记录作者这次的新约定原文与出处。"
  def retime(%__MODULE__{operation: @defer} = decision, text, source) do
    inherited =
      Map.take(decision.source, ~w(question question_ref options material_refs candidate_effects))

    source = inherited |> Map.merge(source) |> Map.put("timing", text)

    {:ok,
     %{
       decision
       | previous: decision.version,
         version: ID.uuid(),
         source: source,
         key: source_key(source)
     }}
  end

  def retime(_decision, _text, _source), do: {:error, :not_deferred}

  # 指明被替代的旧意，不能只取标点或空白，也不能是未定位的旧引文。
  defp replace_span(statement, selector) do
    case excerpt(statement, selector) do
      {:ok, value, span} when is_binary(value) ->
        if separators?(value), do: {:error, :invalid_replaced_selection}, else: {:ok, range(span)}

      {:error, :ambiguous_author_selection} ->
        {:error, :ambiguous_author_selection}

      _ ->
        {:error, :invalid_replaced_selection}
    end
  end

  defp excerpt(statement, selector) do
    case AuthorSelection.excerpt(statement, selector) do
      {:ok, value, span} -> {:ok, value, span}
      {:error, {:ambiguous_author_selection, _}} -> {:error, :ambiguous_author_selection}
      _ -> {:error, :invalid_author_selection}
    end
  end

  defp keep_spans(statement, selectors) do
    Enum.reduce_while(selectors, {:ok, []}, fn selector, {:ok, acc} ->
      case excerpt(statement, selector) do
        {:ok, _value, span} ->
          {:cont, {:ok, [range(span) | acc]}}

        {:error, :ambiguous_author_selection} ->
          {:halt, {:error, :ambiguous_author_selection}}

        _ ->
          {:halt, {:error, :invalid_kept_selection}}
      end
    end)
  end

  defp range(span), do: [span["start_byte"], span["end_byte"]]

  defp disjoint_all?(ranges) do
    ranges
    |> Enum.sort()
    |> Enum.reduce_while(0, fn [a, b], stop ->
      if a >= stop and b > a, do: {:cont, b}, else: {:halt, false}
    end)
    |> is_integer()
  end

  defp covered?(statement, ranges) do
    statement
    |> remainder(ranges)
    |> Enum.all?(&separators?/1)
  end

  defp remainder(statement, ranges) do
    {gaps, stop} =
      Enum.reduce(ranges, {[], 0}, fn [a, b], {acc, pos} ->
        {[binary_part(statement, pos, a - pos) | acc], b}
      end)

    [binary_part(statement, stop, byte_size(statement) - stop) | gaps]
  end

  defp separators?(text), do: Regex.match?(~r/\A[\s\p{P}]*\z/u, text)

  defp disjoint?([], _), do: true
  defp disjoint?([[a, b] | rest], offset), do: a >= offset and disjoint?(rest, b)

  @doc "回执和写入从同一改口版本派生独立编号。原文坐标回到最初的作者输入。"
  def retained(%__MODULE__{version: version} = old, %__MODULE__{previous: version} = change) do
    offset = Map.get(old.source, "start_byte", 0)

    for [first, last] <- change.source["kept_ranges"] do
      origin =
        old.source
        |> Map.delete("kept_ranges")
        |> Map.merge(%{
          "start_byte" => offset + first,
          "end_byte" => offset + last,
          "retained_from" => old.version,
          "retained_by" => change.version
        })

      identity = {:retained, change.version, first, last}
      id = ID.derived_uuid(identity)

      %__MODULE__{
        ref: @prefix <> id,
        version: id,
        operation: @record,
        statement: binary_part(old.statement, first, last - first),
        scope: old.scope,
        subject: old.subject,
        source: origin,
        key: key(identity)
      }
    end
  end

  def change(%__MODULE__{} = decision, op, text, source) when op in [@adjust, @withdraw] do
    cond do
      not active?(decision) ->
        {:error, :work_decision_changed}

      op == @adjust and (not is_binary(text) or String.trim(text) == "") ->
        {:error, :decision_text_required}

      op == @adjust and text == decision.statement ->
        {:error, :work_decision_unchanged}

      true ->
        {:ok,
         %{
           decision
           | operation: op,
             statement: if(op == @adjust, do: text, else: decision.statement),
             source: include_question(source, decision),
             key: source_key(source),
             previous: decision.version,
             version: ID.uuid()
         }}
    end
  end

  defp include_question(source, %{operation: @defer, statement: topic}),
    do: Map.put_new(source, "question", topic)

  defp include_question(source, %{source: %{"question" => question}}),
    do: Map.put(source, "question", question)

  defp include_question(source, _), do: source

  @doc "同次提交的原话或改口目标只用于收拢回执，不代替提交和取材资格。"
  def receipt_source(source, target) do
    location = Map.take(source, ~w(input_id start_byte end_byte))

    case target do
      %{"source_ref" => @prefix <> _ = ref} -> Map.put(location, "target", ref)
      _ -> location
    end
  end

  # 与写入时的互斥规则相同。重选同一处原话时，模型可能改变句首或句尾。
  def same_selection?(%{"target" => ref} = a, %{"target" => ref} = b),
    do: a["input_id"] == b["input_id"]

  def same_selection?(a, b), do: overlaps?(%{source: a}, %{source: b})

  defp source_key(%{"input_id" => id, "start_byte" => start, "end_byte" => stop} = source) do
    case source do
      %{"target_ref" => ref} -> key({:author, id, start, stop, ref})
      _ -> key({:author, id, start, stop})
    end
  end

  defp source_key(%{"submission_id" => id, "session_id" => session}),
    do: action_key(session, id)

  def action_key(session, id), do: key({:action, session, id})

  defp key(value),
    do: @prefix <> AuthorLiteral.hash(:erlang.term_to_binary(value, [:deterministic]))

  # 一次问题答复已经在作者提交时生效。后来模型从同一输入选择整句，沿用实际答复的回执。
  def same_change?(
        %__MODULE__{operation: @adjust, source: %{"question_ref" => id, "question" => _}} = stored,
        %__MODULE__{operation: @record, source: %{"question_ref" => id}} = proposal
      )
      when is_binary(id) do
    stored.key == proposal.key and stored.statement == proposal.statement and
      stored.scope == proposal.scope and stored.subject == proposal.subject
  end

  def same_change?(a, b) do
    a.key == b.key and a.operation == b.operation and a.previous == b.previous and
      a.source["kept_ranges"] == b.source["kept_ranges"] and
      a.statement == b.statement and a.scope == b.scope and a.subject == b.subject and
      (is_nil(a.previous) or a.ref == b.ref)
  end

  def overlaps?(%{source: %{"input_id" => id} = a}, %{source: %{"input_id" => id} = b}),
    do: a["start_byte"] < b["end_byte"] and b["start_byte"] < a["end_byte"]

  def overlaps?(_, _), do: false

  def current?(%__MODULE__{previous: nil}, nil), do: true

  def current?(%__MODULE__{previous: previous}, %__MODULE__{version: previous} = item),
    do: active?(item)

  def current?(_, _), do: false

  @doc "同一句明确约定可以对多个不同旧项分别办理整项撤回或调整再谈时机；不同目标不因共用同一原话区间而竞争。"
  def independent_targets?(%__MODULE__{operation: op, ref: left}, %__MODULE__{
        operation: op,
        ref: right
      })
      when op in [@withdraw, @defer],
      do: left != right

  def independent_targets?(_, _), do: false

  def competes?(a, b),
    do:
      not independent_targets?(a, b) and
        (overlaps?(a, b) or (a.ref == b.ref and a.previous == b.previous))

  @doc "未决原话只供发现和重提，不提供可用作正式材料的版本。"
  def later_entry(%__MODULE__{operation: @defer} = item) do
    %{
      "ref" => item.ref,
      "revision_ref" => item.version,
      "data" =>
        Map.merge(
          %{"statement" => item.statement, "scope" => item.scope},
          Map.take(item.source, ["options", "material_refs", "timing"])
        )
    }
  end

  defp with_question(values, %{source: %{"question" => question}}),
    do: Map.put(values, "question", question)

  defp with_question(values, _), do: values

  def material(item) do
    %{
      "ref" => item.ref,
      "material_version" => item.version,
      "data" =>
        with_question(
          %{"statement" => item.statement, "subject" => item.subject, "scope" => item.scope},
          item
        )
    }
  end

  def statement_view(item) do
    %{
      "decision_ref" => item.ref,
      "revision_ref" => item.version,
      "statement" => item.statement,
      "operation" => item.operation,
      "subject" => item.subject,
      "scope" => item.scope
    }
    |> with_question(item)
    |> Map.merge(Map.take(item.source, ["options"]))
  end

  @doc "给当前会话提供刚刚生效的变更。回执按版本交付，历史回执不等于材料授权。"
  def committed_change(item) do
    %{
      "material_kind" => @kind,
      "decision_ref" => @prefix <> "revision:" <> item.version,
      "decision_id" => item.version,
      "target_ref" => item.ref,
      "operation" => item.operation,
      "scope" => item.scope,
      "effect" => effect(item)
    }
  end

  defp effect(%{source: %{"candidate_decision" => _}}), do: "作者已作出稿件决定，原待选问题已结束。"
  defp effect(%{operation: @withdraw}), do: "本书作者已撤销这项取舍，不再按旧版执行"
  defp effect(%{source: %{"question" => _}}), do: "作者已回答这个稍后决定的问题，答复已作为本书取舍生效，请继续完成原请求。"
  defp effect(_), do: "本书作者已调整这项取舍"

  def fact(item) do
    Map.merge(statement_view(item), %{
      "previous_ref" => item.previous,
      "material_kind" => @kind,
      "source" => item.source
    })
  end

  def restore(%{"material_kind" => @kind} = data, key) do
    %__MODULE__{
      ref: data["decision_ref"],
      version: data["revision_ref"],
      operation: data["operation"],
      statement: data["statement"],
      scope: data["scope"],
      subject: data["subject"],
      source: data["source"],
      previous: data["previous_ref"],
      key: key
    }
  end
end
