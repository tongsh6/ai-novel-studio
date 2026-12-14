defmodule NovelApplication.DecisionDependencies do
  @moduledoc """
  本轮实际查到的暂缓问题和选稿。只记录待判断的引用和版本，既不读懂剧情也不替作者选稿。
  模型可继续查证、重提原题或说明本轮为何无须选择。换目标重新判断。
  """
  alias NovelApplication.{CreativeMaterialBasis, LaterQuestion}
  alias NovelDomain.AuthorSelection
  @later NovelDomain.WorkDecision.later_facet()
  @tool "continue_without_choice"
  @same_text "same_text"
  @by_author ~w(compare specified)
  @settled "settled"
  @disposition [@tool, "ask_author"]
  def tool, do: @tool

  defp choices(%{content: %{"tool" => "read_archive", "facet" => @later, "facts" => facts}}),
    do: facts

  defp choices(%{content: %{"tool" => "read_archive", "facet" => "pending", "facts" => facts}}),
    do: for(%{"data" => %{"review" => item}} <- facts, do: item)

  defp choices(_), do: []

  def advance(checks, obs, questions) do
    checks =
      for block <- obs,
          %{"ref" => ref, "revision_ref" => version} <- choices(block),
          reduce: checks do
        acc ->
          case acc[ref] do
            {^version, _} -> acc
            _ -> Map.put(acc, ref, {version, :pending})
          end
      end

    done =
      for %{content: %{"tool" => @tool, "later_ref" => ref, "revision_ref" => version}} <- obs,
          do: {ref, version}

    asked = for %{"later_ref" => ref, "later_version" => version} <- questions, do: {ref, version}

    Enum.reduce(done ++ asked, checks, fn {ref, version}, acc ->
      if acc[ref] == {version, :pending}, do: Map.put(acc, ref, {version, :checked}), else: acc
    end)
  end

  @doc "收到答复后，其他文学判断必须结合新答案再核。已经解决或版本已变的项不能继续阻塞。"
  def answer(%{decision_checks: checks, work_id: work}, %{"later_ref" => _} = question) do
    answered(checks, question, NovelApplication.WorkArchiveService.later_entries(work))
  end

  def answer(state, _), do: state.decision_checks

  def answered(checks, %{"later_ref" => key, "later_version" => version}, current) do
    versions = Map.new(current, &{&1["ref"], &1["revision_ref"]})

    for {ref, {stored, status}} <- checks,
        versions[ref] == stored,
        into: %{key => {version, :answered}} do
      next = if ref == key or status == :answered, do: :answered, else: :pending
      {ref, {stored, next}}
    end
  end

  def can_ask?(checks, %{"later_ref" => ref, "later_version" => version}),
    do: checks[ref] != {version, :answered}

  def can_ask?(_, _), do: true

  def postponed?(%{"later_ref" => ref, "later_version" => version}, context) do
    case get_in(context, [:skipped_questions, ref]) do
      %{"version" => ^version, "next" => next, "next_version" => v} ->
        context.decision_checks[next] == {v, :pending}

      _ ->
        false
    end
  end

  def postponed?(_, _), do: false

  @states %{"answered" => :answered, "checked" => :checked, "pending" => :pending}
  def save(checks) do
    Enum.map(checks, fn {ref, {version, status}} ->
      %{"ref" => ref, "version" => version, "status" => Atom.to_string(status)}
    end)
  end

  def restore(saved),
    do:
      Map.new(saved, fn row ->
        {row["ref"], {row["version"], Map.fetch!(@states, row["status"])}}
      end)

  def pending(checks), do: for({ref, {_, :pending}} <- checks, do: ref)

  def candidates(context) do
    checks = Map.get(context, :decision_checks, %{})
    skipped = Map.get(context, :skipped_questions, %{})

    for {ref, {version, :pending}} <- checks,
        get_in(skipped, [ref, "version"]) != version,
        do: ref
  end

  # 等答期间只回应作者的临时查证。选定底稿不代表其他分歧已有答案。
  def checking?(state), do: is_nil(state.inquiry) and pending(state.decision_checks) != []

  def permitted(state, fallback) do
    if checking?(state), do: @disposition ++ LaterQuestion.read_tools(), else: fallback
  end

  def tools(state, specs, read_only) do
    cond do
      checking?(state) ->
        allowed = permitted(state, [])

        refs = candidates(state)
        tools = for tool <- specs, tool.name in allowed, do: LaterQuestion.order_spec(tool, refs)
        {[spec(pending(state.decision_checks)) | tools], "required"}

      true ->
        {LaterQuestion.tools(specs, read_only), "auto"}
    end
  end

  defp spec(refs) do
    %{
      name: @tool,
      schema_version: "continue_without_choice/v2",
      description:
        "逐项核对原请求。把这项选择的答案反过来，同一段文字仍能完整交代作者要求的所有结果吗？若必须改写又没有作者指定或正式答案，先用 ask_author 带原 later_ref 问一件，答后再核其余。可继续查证。仅当确实无须问时用本工具。",
      input_schema: %{
        "type" => "object",
        "additionalProperties" => false,
        "properties" => %{
          "later_ref" => %{"type" => "string", "enum" => refs},
          "delivery" => LaterQuestion.delivery_schema(),
          "basis" => %{
            "type" => "string",
            "enum" => [@same_text, @settled | @by_author],
            "description" =>
              "same_text 两种答案下同一份内容都成立，不能删掉要求或分写几版。settled 已有正式依据。specified 作者指定本次走向。compare 作者要求并列比较。"
          },
          "author_quote" => %{
            "type" => "string",
            "description" => "specified 或 compare 时摘录作者本次明确指定走向或要求比较的原话。"
          },
          "used_materials" =>
            Map.merge(CreativeMaterialBasis.selection_schema(), %{
              "minItems" => 1,
              "description" => "settled 时引用已读并确实回答本项的正式材料。暂缓记录、未定稿和操作回执都不能作答。"
            }),
          "reason" => %{"type" => "string", "description" => "怎样满足原请求的全部要求，为什么无须再问这一项？"}
        },
        "required" => ~w(later_ref delivery basis reason)
      }
    }
  end

  def assess(
        %{"later_ref" => ref, "reason" => reason} = args,
        %{decision_checks: checks} = context
      )
      when is_binary(reason) do
    with {version, :pending} <- checks[ref],
         true <- String.trim(reason) != "",
         true <- LaterQuestion.valid_delivery?(args["delivery"]),
         {:ok, %{"later_version" => ^version}} <-
           LaterQuestion.link(%{"later_ref" => ref}, context),
         {:ok, proof} <- justification(args, context) do
      {:ok,
       Map.merge(proof, %{
         "tool" => @tool,
         "later_ref" => ref,
         "revision_ref" => version,
         "basis" => args["basis"],
         "delivery" => args["delivery"],
         "summary" => "本项不阻断这次创作，不改变作者的取舍。其余前提仍须分别核实。"
       })}
    else
      {:error, _} = error -> error
      _ -> :unavailable
    end
  end

  def assess(_, _), do: :unavailable

  # 应用核对模型声明和真实出处是否相符。材料能否回答这个问题仍由模型判断。
  defp justification(%{"basis" => @same_text}, _),
    do: {:ok, %{}}

  defp justification(%{"basis" => basis} = args, context) when basis in @by_author do
    case AuthorSelection.excerpt(context.goal_text, %{"quote" => args["author_quote"]}) do
      {:ok, quote, _} -> {:ok, %{"author_quote" => quote}}
      _ -> {:error, :decision_quote_required}
    end
  end

  defp justification(%{"basis" => @settled} = args, context) do
    work = context.work_id

    with {:ok, [_ | _] = evidence} <-
           CreativeMaterialBasis.bind(work, context.actual_request, args["used_materials"]),
         :ok <- NovelPersistence.CreativeMaterialRepo.verify(work, evidence) do
      {:ok, %{"evidence" => evidence}}
    else
      _ -> {:error, :decision_evidence_required}
    end
  end

  defp justification(_, _), do: :unavailable

  def feedback(:decision_quote_required),
    do: "请从原请求引用明确指定走向或要求比较的原话。若无对应原话，核实正式依据或用 ask_author 重提原问题。"

  def feedback(:decision_evidence_required),
    do: "缺少实际已读且仍有效的正式依据。请查证并用 used_materials 引用。暂缓本身没有给出答案，仍需选择时用 ask_author 带原 later_ref 询问。"
end
