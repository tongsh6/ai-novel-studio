defmodule NovelPersistence.CharacterConfirmation do
  @moduledoc """
  从首题和原作者输入还原同组人物的版本。确认只是会话事实，
  写入人物及记录正式效果仍由 AdoptionRepository 在原事务内办理。
  """
  import Ecto.Query
  alias NovelPersistence.{Repo, InteractionRepo}
  alias NovelPersistence.Schemas.{Character, Interaction}
  alias NovelDomain.AuthorActionInput

  # 首题的顺序是完整范围。等待、停止和重开只改变题目，不改变本次交付。
  def members(rows) do
    for row <- rows,
        %{"confirmation_order" => order, "confirmation_ref" => ref, "question_ref" => ref} <-
          [get_in(row.content, ["turn_result", "author_question"])],
        "artifact:" <> id <- order,
        into: %{},
        do: {{row.session_id, row.turn_id, id}, %{ref: ref, order: order}}
  end

  def project(%{ref: ref, order: order}, entry, decisions) do
    item = "artifact:" <> entry["artifact_id"]
    base = %{"confirmation_ref" => ref, "order" => order, "status" => "undecided"}

    progress =
      case decisions[{ref, item}] do
        nil ->
          base

        decision ->
          fact = Map.take(decision, ~w(status author_input_ref))

          if decision["status"] == "discarded" do
            Map.merge(base, fact)
          else
            version =
              entry["payload"]
              |> Map.take(Character.profile_keys())
              |> Map.merge(decision["patch"])

            base |> Map.merge(fact) |> Map.put("profile", version)
          end
      end

    Map.put(entry, "character_confirmation", progress)
  end

  def decisions(_work, []), do: %{}

  def decisions(work, groups) do
    rows =
      from(i in Interaction,
        where: i.workspace_id == ^work and i.role == "user",
        where:
          fragment("json_extract(?, '$.character_decision.confirmation_ref')", i.content) in ^groups,
        select: {i.turn_id, i.content}
      )
      |> Repo.all()

    facts =
      for {turn, content} <- rows,
          %{"confirmation_ref" => group, "items" => items} = content["character_decision"],
          decision <- items do
        patch = decision["patch"] || content["submission"]["profile_edit"] || %{}

        Map.merge(decision, %{
          "confirmation_ref" => group,
          "patch" => patch,
          "author_input_ref" => "author_input:" <> turn
        })
      end

    replaced = MapSet.new(facts, &{&1["artifact_ref"], &1["replaces"]})

    for fact <- facts,
        not MapSet.member?(replaced, {fact["artifact_ref"], fact["author_input_ref"]}),
        into: %{},
        do: {{fact["confirmation_ref"], fact["artifact_ref"]}, fact}
  end

  def valid_edit?(patch) when is_map(patch) and map_size(patch) > 0,
    do: match?({:ok, _}, Character.profile_patch(patch))

  def valid_edit?(_), do: false

  def eligible?(%{
        "artifact_type" => "character_seed",
        "payload" => %{"mode" => "create"} = payload,
        "eligible_effects" => choices
      }) do
    is_nil(payload["origin"]) and
      Enum.all?(~w(accept edit_then_accept discard), fn type ->
        Enum.any?(
          choices,
          &(&1["action_type"] == type and &1["enabled"] == true and
              is_nil(&1["discussion_reason"]))
        )
      end)
  end

  def eligible?(_), do: false

  # 只根据有原件的确认或舍弃决定整组是否可办。全组共用同一份写入前快照。
  def plan!(work, session, group, records) do
    by_ref = Map.new(records, fn {_, entry} -> {"artifact:" <> entry["artifact_id"], entry} end)

    items =
      Enum.map(group["order"], fn ref ->
        entry = by_ref[ref]
        fact = entry["character_confirmation"]

        unless entry["source_session_id"] == session and
                 fact["confirmation_ref"] == group["confirmation_ref"] and
                 AuthorActionInput.pending_delivery?(entry),
               do: Repo.rollback(:question_changed)

        {entry, fact}
      end)

    if Enum.all?(items, fn {_, fact} -> fact["status"] in ["confirmed", "discarded"] end) do
      targets =
        for {entry, %{"status" => "confirmed"}} <- items,
            target = get_in(entry, ["payload", "profile_for", "ref"]),
            do: target

      if targets != Enum.uniq(targets), do: Repo.rollback(:adoption_action_unavailable)
      Enum.map(items, fn {entry, fact} -> prepare!(work, entry, fact) end)
    else
      :pending
    end
  end

  defp prepare!(_, entry, %{"status" => "discarded"} = fact) do
    {entry, action!(entry, "discard"), fact, nil}
  end

  defp prepare!(work, entry, fact) do
    payload = entry["payload"]

    with true <- eligible?(entry),
         {:ok, %{"name" => _} = profile} <- Character.profile_patch(fact["profile"]),
         :ok <- NovelPersistence.CreativeMaterialRepo.verify(work, payload["material_basis"]) do
      kind =
        if profile == Map.take(payload, Character.profile_keys()),
          do: "accept",
          else: "edit_then_accept"

      {entry, action!(entry, kind), fact, Map.merge(payload, profile)}
    else
      {:error, reason} -> Repo.rollback(reason)
      _ -> Repo.rollback(:adoption_action_unavailable)
    end
  end

  defp action!(entry, kind) do
    Enum.find(entry["eligible_effects"], &(&1["action_type"] == kind and &1["enabled"] == true)) ||
      Repo.rollback(:adoption_action_unavailable)
  end

  # 已经确认的版本可以被同一句话再次指明，但这不替换它的原授权。
  def shared!(targets, records, row) do
    by_id = Map.new(records, fn {_, entry} -> {entry["artifact_id"], entry} end)

    all =
      for {id, turn, call, type} <- targets do
        with %{
               "character_confirmation" => %{"confirmation_ref" => ref} = progress,
               "source_turn_ref" => ^turn,
               "source_session_id" => session,
               "source_delivered_at" => time
             } = entry <- by_id[id],
             true <- AuthorActionInput.pending_delivery?(entry),
             true <-
               session == row.session_id and
                 (is_nil(call) or entry["source_tool_result_ref"] == call),
             {:ok, delivered, _} <- DateTime.from_iso8601(time),
             :lt <- DateTime.compare(delivered, row.inserted_at),
             true <- type in ["accept", "discard"] do
          action!(entry, type)
          kind = if type == "accept", do: "confirmed", else: "discarded"
          {ref, if(progress["status"] != kind, do: {entry, kind, nil})}
        else
          _ -> Repo.rollback(:adoption_action_unavailable)
        end
      end

    choices = for {_, choice} <- all, not is_nil(choice), do: choice

    if choices == [] or length(Enum.uniq_by(all, &elem(&1, 0))) != 1 or
         Enum.uniq_by(targets, &elem(&1, 0)) != targets,
       do: Repo.rollback(:submission_conflict)

    choices
  end

  # 按已有输入记录取舍，不能用另一个会话的答复、重复输入或模型复述替代。
  def record!(work, session, turn, ref, choices) do
    with %Interaction{content: content} = row <-
           InteractionRepo.author_submission({work, session}, turn),
         nil <- content["character_decision"],
         true <- is_nil(content["answer_scope"]) do
      items =
        for {entry, kind, change} <- choices do
          progress = entry["character_confirmation"]

          unless session == entry["source_session_id"] and progress["confirmation_ref"] == ref and
                   AuthorActionInput.pending_delivery?(entry),
                 do: Repo.rollback(:question_changed)

          decision = %{"artifact_ref" => "artifact:" <> entry["artifact_id"], "status" => kind}

          case {progress["status"], change} do
            {"undecided", nil} ->
              decision

            {"discussing", nil} when kind != "discussing" ->
              previous = Map.take(progress["profile"], Character.profile_keys())

              Map.merge(decision, %{
                "replaces" => progress["author_input_ref"],
                "patch" => previous
              })

            {"confirmed", %{"confirmed_by" => prior, "changes" => patch}}
            when kind == "confirmed" ->
              with true <- prior == progress["author_input_ref"],
                   true <- is_map(patch) and map_size(patch) > 0,
                   {:ok, updates} <- Character.profile_patch(patch) do
                Map.merge(decision, %{
                  "replaces" => prior,
                  "patch" => Map.merge(progress["profile"], updates)
                })
              else
                _ -> Repo.rollback(:adoption_action_unavailable)
              end

            _ ->
              Repo.rollback(:adoption_action_unavailable)
          end
        end

      decision = %{"confirmation_ref" => ref, "items" => items}

      row
      |> Ecto.Changeset.change(content: Map.put(content, "character_decision", decision))
      |> Repo.update!()
    else
      _ -> Repo.rollback(:question_changed)
    end
  end
end
