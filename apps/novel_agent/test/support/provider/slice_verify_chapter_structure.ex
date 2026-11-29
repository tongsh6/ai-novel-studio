defmodule NovelAgent.Test.Provider.SliceVerifyChapterStructure do
  @moduledoc """
  B30 deterministic test-only chapter structure decisions from actual supplied
  directory observations. Native response dispatch remains with SliceVerify;
  production never consumes these fixture interpretation rules.
  """

  alias NovelAgent.Test.Support.PendingDialogueInput
  alias NovelCommon.RequestIR
  alias NovelTest.TestProviderPrompt

  @doc """
  B30 test-support：仅模拟模型从实际目录理解维护范围、选择对象与提出映射；
  产品不消费此测试语义规则。预计卷数不证明实际卷身份。
  """
  def arguments(%RequestIR{} = prompt) do
    author_text = PendingDialogueInput.author_text(prompt)

    if maintenance_intent?(author_text) do
      case TestProviderPrompt.archive_directory_entries(prompt, "chapters") do
        nil ->
          %{mode: :explore, explore_request: %{"tool" => "archive_read", "query" => "chapters"}}

        chapters ->
          build_chapter_structure_decision(
            author_text,
            chapters,
            chapter_volume_number(author_text)
          )
      end
    end
  end

  def arguments(_prompt), do: nil

  defp build_chapter_structure_decision(author_text, [], _named) do
    structure_clarify(author_text, "当前作品还没有可维护的章节结构；请先确认要维护哪一卷的编号。")
  end

  defp build_chapter_structure_decision(author_text, chapters, named) do
    volumes =
      chapters
      |> Enum.filter(&(is_binary(&1["volume_ref"]) and is_integer(&1["volume_seq"])))
      |> Enum.uniq_by(& &1["volume_ref"])

    matches =
      if is_integer(named), do: Enum.filter(volumes, &(&1["volume_seq"] == named)), else: volumes

    case matches do
      [volume] ->
        scoped = Enum.filter(chapters, &(&1["volume_ref"] == volume["volume_ref"]))
        structure_mapping(author_text, volume["volume_ref"], scoped)

      [] when is_integer(named) ->
        structure_clarify(
          author_text,
          "没有找到第#{named}卷；当前目录有 #{length(volumes)} 卷。请确认要维护哪一卷的章节编号。"
        )

      [] ->
        structure_clarify(author_text, "无法从当前作品信息确认卷范围；请先确认要维护哪一卷的章节编号。")

      _ ->
        structure_clarify(author_text, "当前作品登记多卷；请指出要维护哪一卷的章节编号，我不会猜。")
    end
  end

  defp structure_mapping(author_text, volume_ref, scoped) do
    numbers =
      Regex.scan(~r/第\s*(\d+)\s*章/u, author_text)
      |> Enum.map(fn [_, raw] -> String.to_integer(raw) end)

    proposal = %{
      "operation" => "renumber_chapters",
      "volume_ref" => volume_ref,
      "mode" => "dense"
    }

    case numbers do
      [] ->
        structure_execute(author_text, proposal)

      [a, b] when a != b ->
        first = fixture_chapter_number_matches(scoped, a)
        second = fixture_chapter_number_matches(scoped, b)

        case {first, second} do
          {[%{"ref" => x_ref} = x], [%{"ref" => y_ref} = y]} when x_ref != y_ref ->
            mapping = [
              %{"chapter_ref" => x["ref"], "to_seq" => y["seq"]},
              %{"chapter_ref" => y["ref"], "to_seq" => x["seq"]}
            ]

            structure_execute(
              author_text,
              Map.merge(proposal, %{"mode" => "explicit", "mapping" => mapping})
            )

          _ ->
            structure_clarify(author_text, "无法确定要重编号的目标章节，请确认当前章节名称或章号。")
        end

      _ ->
        structure_clarify(author_text, "无法确定要重编号的目标章节，请确认当前章节名称或章号。")
    end
  end

  defp fixture_chapter_number_matches(scoped, number) do
    Enum.filter(scoped, fn chapter ->
      title_no =
        case Regex.run(~r/第\s*(\d+)\s*章/u, chapter["title"] || "") do
          [_, raw] -> String.to_integer(raw)
          _ -> nil
        end

      chapter["seq"] == number or title_no == number
    end)
  end

  defp structure_execute(author_text, proposal) do
    %{
      mode: :execute,
      capability: "maintain_chapter_structure",
      dialogue_goal: author_text,
      change_plan: proposal
    }
  end

  defp structure_clarify(author_text, question) do
    %{
      mode: :clarify,
      capability: "maintain_chapter_structure",
      dialogue_goal: author_text,
      question: question
    }
  end

  def matches?(prompt), do: arguments(prompt) != nil

  def maintenance_intent?(text) do
    (String.contains?(text, ["编号", "序号", "章号", "重编号", "列表编号", "编号理顺", "章节顺序", "结构编号"]) or
       String.contains?(text, ["编号", "序号"])) and
      String.contains?(text, ["卷", "章", "章节", "目录", "列表"])
  end

  defp chapter_volume_number(text) do
    case Regex.run(~r/第\s*([0-9一二三四五六七八九十]+)\s*卷/u, text) do
      [_, raw] -> chapter_volume_number_value(raw)
      _ -> nil
    end
  end

  @chapter_volume_digits %{
    "一" => 1,
    "二" => 2,
    "三" => 3,
    "四" => 4,
    "五" => 5,
    "六" => 6,
    "七" => 7,
    "八" => 8,
    "九" => 9,
    "十" => 10
  }

  defp chapter_volume_number_value(raw) do
    case Integer.parse(raw) do
      {n, ""} -> n
      _ -> Map.get(@chapter_volume_digits, raw)
    end
  end
end
