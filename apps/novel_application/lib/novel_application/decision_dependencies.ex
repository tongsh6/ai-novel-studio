defmodule NovelApplication.DecisionDependencies do
  @moduledoc """
  本轮实际查到的暂缓问题和选稿。只记录待判断的引用和版本，既不读懂剧情也不替作者选稿。
  模型可继续查证、重提原题或说明本轮为何无须选择。换目标重新判断。
  """
  alias NovelApplication.LaterQuestion
  alias NovelDomain.AuthorSelection
  @later NovelDomain.WorkDecision.later_facet()
  @tool "continue_without_choice"
  @basis ~w(common independent compare specified settled)
  @specified "specified"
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

  def checking?(state),
    do:
      pending(state.decision_checks) != [] and is_nil(state.inquiry) and
        is_nil(state.draft_review)

  def permitted(state, fallback) do
    if checking?(state), do: @disposition ++ LaterQuestion.read_tools(), else: fallback
  end

  def tools(state, specs, read_only) do
    cond do
      checking?(state) ->
        allowed = permitted(state, [])

        {[spec(pending(state.decision_checks)) | Enum.filter(specs, &(&1.name in allowed))],
         "required"}

      true ->
        {LaterQuestion.tools(specs, read_only), "auto"}
    end
  end

  defp spec(refs) do
    %{
      name: @tool,
      schema_version: "continue_without_choice/v1",
      description:
        "你查到作者暂缓的问题或选稿。逐项判断哪些答案会改变当前创作。如果必须选一边，用 ask_author 带 later_ref，不要先写。还不清楚可继续读原稿。只有无需替作者选边时才用本工具说明理由，再继续原任务。不能用自己假设的一稿、最新稿或偏好代替作者指定，试读也一样。先提出决定下一步的那一问，回答后再核其余事项。",
      input_schema: %{
        "type" => "object",
        "additionalProperties" => false,
        "properties" => %{
          "later_ref" => %{"type" => "string", "enum" => refs},
          "basis" => %{
            "type" => "string",
            "enum" => @basis,
            "description" =>
              "common 只写各稿共同部分，independent 无关，compare 只做核对或并列比较，specified 作者已明确指定本次走向，settled 已有正式结果或取舍。"
          },
          "author_quote" => %{
            "type" => "string",
            "description" => "specified 时复制本次原请求里明确指定写法的原话。"
          },
          "reason" => %{"type" => "string", "description" => "哪些实际依据表明这次不用作者决定？"}
        },
        "required" => ~w(later_ref basis reason)
      }
    }
  end

  def assess(
        %{"later_ref" => ref, "basis" => basis, "reason" => reason} = args,
        %{decision_checks: checks, goal_text: text} = context
      )
      when basis in @basis and is_binary(reason) do
    with {version, :pending} <- checks[ref],
         true <- String.trim(reason) != "",
         true <-
           basis != @specified or
             match?(
               {:ok, _, _},
               AuthorSelection.excerpt(text, %{"quote" => args["author_quote"]})
             ),
         {:ok, %{"later_version" => ^version}} <-
           LaterQuestion.link(%{"later_ref" => ref}, context) do
      {:ok,
       %{
         "tool" => @tool,
         "later_ref" => ref,
         "revision_ref" => version,
         "basis" => basis,
         "summary" => "本项不阻断这次创作，不改变作者的取舍。其余前提仍须分别核实。"
       }}
    else
      _ -> :unavailable
    end
  end

  def assess(_, _), do: :unavailable
end
