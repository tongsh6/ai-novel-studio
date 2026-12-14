defmodule NovelDomain.DraftReview do
  @moduledoc """
  一次审稿只含作者明确选入的写法。比较来路由 CandidateLineage 决定，
  逐稿关注选择仍由 CandidateAttention 负责。审稿不授予正式写入。
  """
  alias NovelDomain.{CandidateAttention, CandidateVersion}
  @actions CandidateAttention.focus_actions()
  @unavailable {:error, :adoption_action_unavailable}
  @deferred CandidateAttention.deferred_reason()
  @prefix "review:"
  @identity ~w(target_ref action_id source_turn_ref)

  @doc "先按真实来路分组，组内按交付次序编号。对话、档案和模型均用此号，操作只按原件定位。"
  def number(entries, %{versions: versions} = lineage) do
    numbers =
      entries
      |> Enum.filter(fn entry ->
        ref = CandidateVersion.reference(entry["artifact_id"])
        match?(%CandidateVersion{kind: :prose, text: text} when is_binary(text), versions[ref])
      end)
      |> Enum.group_by(
        &NovelDomain.CandidateLineage.draft_origin(
          lineage,
          CandidateVersion.reference(&1["artifact_id"])
        )
      )
      |> Enum.flat_map(fn {origin, group} ->
        group
        |> Enum.sort_by(&{&1["source_delivered_at"], &1["artifact_id"]})
        |> Enum.with_index(1)
        |> Enum.map(fn {entry, index} ->
          {entry["artifact_id"], %{"draft_origin" => origin, "draft_number" => index}}
        end)
      end)
      |> Map.new()

    Enum.map(entries, fn entry ->
      case numbers[entry["artifact_id"]] do
        nil -> entry
        identity -> Map.merge(entry, identity)
      end
    end)
  end

  @doc "同一写入事务内，按本次明确的成员核对全部动作。不能把后到的稿件追加进来。"
  def decide(
        entries,
        %{
          "action_type" => kind,
          "target_ref" => viewing,
          "review" => %{"base_id" => base, "also" => rest}
        } = command
      )
      when kind in @actions and is_list(rest) and is_binary(viewing) and is_binary(base) do
    actions = [command | rest]
    by_id = Map.new(entries, &{&1["artifact_id"], &1})

    with true <- Enum.all?(actions, &is_map/1),
         selected = Enum.map(actions, &by_id[&1["target_ref"]]),
         true <- Enum.all?(selected, &match?(%{"draft_number" => _}, &1)),
         true <- Enum.uniq_by(selected, & &1["artifact_id"]) == selected,
         true <- by_id[base] in selected,
         true <- length(Enum.uniq_by(selected, & &1["decision_group_ref"])) == 1 do
      ids = Enum.map(actions, &Map.take(&1, @identity))
      review = %{"ref" => @prefix <> digest({base, ids}), "viewing" => viewing, "base" => base}

      choices =
        Enum.zip_with(selected, actions, fn entry, action ->
          if entry["source_turn_ref"] == action["source_turn_ref"] do
            CandidateAttention.decide(entry, Map.put(action, "action_type", kind))
          end
        end)

      batch(choices, review, selected)
    else
      _ -> @unavailable
    end
  end

  def decide(_, _), do: @unavailable

  defp batch([{:replayed, prior} | _] = choices, review, _) do
    if Enum.all?(choices, &match?({:replayed, %{review: ^review}}, &1)),
      do: {:replayed, prior},
      else: @unavailable
  end

  defp batch(choices, review, selected) do
    if Enum.all?(choices, &match?({:ok, _}, &1)) and
         length(Enum.uniq_by(selected, &later_ref/1)) == 1 do
      {:ok, Enum.map(choices, fn {:ok, choice} -> %{choice | review: review} end)}
    else
      @unavailable
    end
  end

  defp digest(value),
    do: :crypto.hash(:sha256, :erlang.term_to_binary(value)) |> Base.encode16(case: :lower)

  def prefix, do: @prefix

  defp later_ref(%{"attention_reason" => @deferred, "author_attention" => attention}),
    do: get_in(attention, ["review", "ref"]) || @prefix <> attention["decision_ref"]

  defp later_ref(_), do: nil

  @doc "同一批被明确暂缓的稿件才共同恢复。后续另交付的稿件仍单列。"
  def groups(entries) do
    entries
    |> Enum.filter(&(&1["draft_number"] && later_ref(&1)))
    |> Enum.group_by(&later_ref/1)
  end

  def version(entries),
    do: digest(Enum.map(entries, &{&1["draft_number"], &1["author_attention"]["decision_ref"]}))

  def later(entries) do
    entries
    |> groups()
    |> Enum.sort_by(&elem(&1, 0))
    |> Enum.map(fn {ref, versions} -> later_item(ref, versions) end)
  end

  # 只比较有真实来源的前后两稿，标出改动原句，不推断剧情。阅读位置只供作者恢复。
  defp later_item(ref, entries) do
    [first | _] = versions = Enum.sort_by(entries, & &1["draft_number"])

    by_ref =
      Map.new(versions, &{CandidateVersion.reference(&1["artifact_id"]), &1["payload"]["body"]})

    drafts =
      Enum.map(versions, fn entry ->
        parent = get_in(entry, ["revision_source", "artifact_ref"])

        detail = %{
          "ref" => CandidateVersion.reference(entry["artifact_id"]),
          "draft_number" => entry["draft_number"],
          "revision_of" => parent
        }

        case by_ref[parent] do
          nil -> detail
          before -> Map.put(detail, "changes", changes(before, entry["payload"]["body"]))
        end
      end)

    %{
      "ref" => ref,
      "revision_ref" => version(entries),
      "data" => %{
        "title" => first["payload"]["chapter_title"] || first["title"],
        "drafts" => drafts,
        "statement" =>
          "作者尚未决定采用哪种写法。changes 是相对上一稿实际改掉的原句，仍未定稿。需要上下文时用 read_prose_candidate 查对应原件。"
      }
    }
  end

  defp lines(text), do: Regex.split(~r/(?<=\n)|(?<=\r)(?!\n)/, text, trim: true)

  defp changes(before, after_text) do
    List.myers_difference(lines(before), lines(after_text))
    |> Enum.chunk_by(fn {kind, _} -> kind == :eq end)
    |> Enum.reject(&Keyword.has_key?(&1, :eq))
    |> Enum.map(fn change ->
      %{
        "before" => IO.iodata_to_binary(Keyword.get(change, :del, [])),
        "after" => IO.iodata_to_binary(Keyword.get(change, :ins, []))
      }
    end)
  end
end
