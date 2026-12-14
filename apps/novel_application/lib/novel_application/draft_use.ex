defmodule NovelApplication.DraftUse do
  @moduledoc """
  本轮实际查到的暂缓选稿。只记录待判断的引用和版本，既不读懂剧情也不替作者选稿。
  模型可继续查证、重提原题或说明本轮为何无须选择。换目标重新判断。
  """
  alias NovelApplication.LaterQuestion
  alias NovelDomain.AuthorSelection
  @ref_prefix NovelDomain.DraftReview.prefix()
  @tool "continue_without_choice"
  @basis ~w(common independent compare specified settled)
  @specified "specified"
  @disposition [@tool, "ask_author"]
  def tool, do: @tool

  defp reviews(%{content: %{"tool" => "read_archive", "facts" => facts}}) do
    Enum.flat_map(facts, fn
      %{"ref" => @ref_prefix <> _} = item -> [item]
      %{"data" => %{"review" => %{"ref" => @ref_prefix <> _} = item}} -> [item]
      _ -> []
    end)
  end

  defp reviews(_), do: []

  def advance(checks, obs, questions) do
    checks =
      for block <- obs,
          %{"ref" => ref, "revision_ref" => version} <- reviews(block),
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

  def pending(checks), do: for({ref, {_, :pending}} <- checks, do: ref)

  def checking?(state),
    do:
      pending(state.draft_checks) != [] and is_nil(state.inquiry) and !state.preview_only and
        is_nil(state.draft_review)

  def permitted(state, fallback) do
    if checking?(state), do: @disposition ++ LaterQuestion.read_tools(), else: fallback
  end

  def tools(state, specs, read_only) do
    cond do
      read_only ->
        {LaterQuestion.tools(specs, true), "auto"}

      checking?(state) ->
        allowed = permitted(state, [])

        {[spec(pending(state.draft_checks)) | Enum.filter(specs, &(&1.name in allowed))],
         "required"}

      true ->
        {specs, "auto"}
    end
  end

  defp spec(refs) do
    %{
      name: @tool,
      schema_version: "continue_without_choice/v1",
      description:
        "你查到作者暂缓的选稿。先判断本次的实际写法是否依赖不同答案。如果必须选一边，用 ask_author 带 later_ref，不要先写。还不清楚可继续读原稿。只有无需替作者选边时才用本工具说明理由，再继续原任务。不能用自己假设的一稿、最新稿或偏好代替作者指定，试读也一样。一次只判一项。",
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
        %{draft_checks: checks, goal_text: text} = context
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
         "summary" => "本次按已说明的范围继续。原选稿仍未定，不改变作者的取舍。"
       }}
    else
      _ -> :unavailable
    end
  end

  def assess(_, _), do: :unavailable
end
