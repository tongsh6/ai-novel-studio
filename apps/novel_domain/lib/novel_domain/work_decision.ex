defmodule NovelDomain.WorkDecision do
  @moduledoc "作者的一项决定。身份跨修订不变，内容、范围与每次变更的原始依据分别保留。"

  alias NovelDomain.AuthorLiteral
  alias NovelFoundation.ID

  @kind "work_decision"
  @prefix @kind <> ":"
  @record "record"
  @defer "defer"
  @later "later"
  @adjust "adjust"
  @withdraw "withdraw"
  @facet "decisions"
  @tool "identify_author_decisions"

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
  def tool, do: @tool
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

  defp source_key(%{"input_id" => id, "start_byte" => start, "end_byte" => stop}),
    do: key({:author, id, start, stop})

  defp source_key(%{"submission_id" => id, "session_id" => session}),
    do: key({:action, session, id})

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

  def competes?(a, b), do: overlaps?(a, b) or (a.ref == b.ref and a.previous == b.previous)

  @doc "未决原话只供发现和重提，不提供可用作正式材料的版本。"
  def later_entry(%__MODULE__{operation: @defer} = item) do
    %{
      "ref" => item.ref,
      "revision_ref" => item.version,
      "data" =>
        Map.merge(
          %{"statement" => item.statement, "scope" => item.scope},
          Map.take(item.source, ["options", "material_refs"])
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
