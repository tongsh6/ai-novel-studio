defmodule NovelDomain.WorkDecision do
  @moduledoc "作者的一项决定。身份跨修订不变，内容、范围与每次变更的原始依据分别保留。"

  alias NovelDomain.AuthorLiteral
  alias NovelFoundation.ID

  @kind "work_decision"
  @prefix @kind <> ":"
  @record "record"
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
  def operations, do: [@record, @adjust, @withdraw]
  def active?(%__MODULE__{operation: operation}), do: operation != @withdraw

  def record(statement, subject, scope, source) do
    id = ID.uuid()

    %__MODULE__{
      ref: @prefix <> id,
      version: id,
      operation: @record,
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
             source: source,
             key: source_key(source),
             previous: decision.version,
             version: ID.uuid()
         }}
    end
  end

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

  def material(item) do
    %{
      "ref" => item.ref,
      "material_version" => item.version,
      "data" => %{"statement" => item.statement, "subject" => item.subject, "scope" => item.scope}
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
      "effect" => if(active?(item), do: "本书作者已调整这项取舍", else: "本书作者已撤销这项取舍，不再按旧版执行")
    }
  end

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
