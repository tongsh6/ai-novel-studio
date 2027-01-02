defmodule NovelApplication.DeliveryDecisionTool do
  @moduledoc "只供给本次实际作者提交、可办原件及版本。主创判断语义，应用还原并事务核验。"
  alias NovelApplication.{AuthorInput, DeliveryRead}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelCommon.Contracts.ToolArgumentSchema
  alias NovelPersistence.AdoptionRepository

  @actions %{"accept_delivery" => "accept", "discard_delivery" => "discard"}
  def names, do: Map.keys(@actions)

  def specs do
    for name <- Enum.sort(names()),
        do: %{
          name: name,
          schema_version: name <> "/v1",
          description: description(name),
          input_schema: %{"type" => "object", "additionalProperties" => false}
        }
  end

  defp description("accept_delivery"),
    do:
      "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。"

  defp description("discard_delivery"),
    do:
      "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。"

  @doc "One actual source and one business effect per offered artifact; ambiguous source bindings are not offered."
  def catalog(request, receipts, scope, replay? \\ false)

  def catalog(
        %RequestIR{supply: %{}, run: %{work_id: work, session_id: session, goal: goal}} = request,
        receipts,
        scope,
        replay?
      )
      when is_map(goal) do
    sources = AuthorInput.committed_sources(request)

    bindings =
      for {_ref, {source, row}} <- sources,
          binding <- source_bindings(request, receipts, scope, source, row),
          do: Map.put(binding, :row, row)

    originals =
      for "artifact:" <> id = ref <- Enum.uniq(Enum.map(bindings, & &1.ref)),
          {:ok, entry} <- [AdoptionRepository.delivery_for_decision(work, id)],
          into: %{},
          do: {ref, entry}

    # Preserve independent effect eligibility; never infer discard from failed acceptance.
    choices =
      for binding <- bindings,
          entry when is_map(entry) <- [originals[binding.ref]],
          entry["pending"] == true or replay?,
          AdoptionRepository.delivery_precedes?(entry, binding.row, binding.type),
          valid_origin?(binding, entry),
          option when is_map(option) <- [eligible_option(work, session, entry, binding, replay?)],
          do: {{binding.type, binding.ref}, option}

    for {key, [option]} <- Enum.group_by(Enum.uniq(choices), &elem(&1, 0), &elem(&1, 1)),
        into: %{},
        do: {key, option}
  end

  def catalog(_, _, _, _), do: %{}

  defp source_bindings(request, receipts, scope, source, row) do
    answers = scope[:answer_refs] || []
    questions = scope[:questions] || []
    supplement = scope[:supplement]
    run = request.run
    submission = row.content["submission"] || %{}

    cond do
      scope[:preview_only] == true ->
        []

      not is_nil(supplement) and row.turn_id == supplement and
          row.content["agent_run_id"] == run.run_id ->
        supplement_bindings(request, receipts, scope, submission, questions)

      not AuthorInput.for_goal?(row.content, run, answers, :decision) ->
        []

      submission["kind"] == "answer" and is_nil(supplement) and row.turn_id in answers and
          is_nil(row.content["candidate_ref"]) ->
        question_bindings(request, source, row.content["author_question_ref"])

      submission["kind"] in ["start", "steer"] and is_nil(supplement) and answers == [] and
          questions == [] ->
        dialogue_bindings(request, receipts, submission)

      true ->
        []
    end
  end

  defp dialogue_bindings(request, receipts, submission) do
    origins = origins(request, receipts, submission["material"])

    for {ref, origin} <- origins,
        submission["visible_material_ref"] != ref,
        type <- ~w(accept discard),
        do: %{ref: ref, type: type, origin: origin, question: nil, kind: :dialogue}
  end

  defp supplement_bindings(request, receipts, scope, submission, questions) do
    with %{
           "kind" => "steer",
           "visible_material_ref" => visible,
           "expected_goal_version" => version
         } <- submission,
         true <-
           is_binary(visible) and version == request.run.goal["version"] and
             scope[:saved_answers] in [nil, []],
         [%{"question_ref" => question, "material_refs" => [ref]} = current | _] <- questions,
         true <-
           visible == ref or
             (is_binary(current["confirmation_ref"]) and is_nil(submission["material"]) and
                Map.has_key?(origins(request, receipts, nil), ref)),
         true <-
           is_nil(submission["material"]) or
             Map.has_key?(origins(request, receipts, submission["material"]), ref) do
      for option <- current["options"] || [],
          %{"target_ref" => id, "action_type" => type} <- [option["candidate_effect"]],
          "artifact:" <> id == ref and type in ~w(accept discard),
          do: %{ref: ref, type: type, origin: nil, question: question, kind: :question}
    else
      _ -> []
    end
  end

  defp question_bindings(request, source, question) when is_binary(question) do
    for data <- question_progress(request),
        data["answer_source"] == source.ref and data["reply_to"] == question,
        %{"artifact_ref" => "artifact:" <> _ = ref, "action_type" => type} <-
          data["candidate_effects"] || [],
        type in ~w(accept discard),
        do: %{ref: ref, type: type, origin: nil, question: nil, kind: :question}
  end

  defp question_bindings(_, _, _), do: []

  defp question_progress(request) do
    for %{
          role: "scope_update",
          provenance: "application",
          blocks: blocks,
          versions: %{"change_reason" => reason}
        } <- RequestIR.supplied_messages(request),
        reason == RequestIR.MessageCoverage.question_progress(),
        %{content: %{"context" => context}} <- blocks,
        is_map(context),
        do: context
  end

  defp origins(
         _,
         _,
         %{"candidate_ref" => "artifact:" <> _ = ref, "source_turn_ref" => turn} = material
       ) do
    if material["read_only"] != true and not is_map(material["selection"]) and
         is_nil(material["byte_range"]), do: %{ref => {turn, nil}}, else: %{}
  end

  defp origins(request, receipts, nil) do
    direct =
      for receipt <- receipts,
          receipt.source_session_id == request.run.session_id,
          do: {receipt.artifact_ref, {receipt.source_turn_ref, receipt.source_tool_result_ref}}

    read =
      for obs <- Observation.usable_observations(request),
          %{
            "tool" => "read_delivery",
            "artifact_ref" => "artifact:" <> _ = ref,
            "decision_state" => "pending",
            "source_turn_ref" => turn,
            "source_tool_result_ref" => call
          } <- [obs.content],
          is_binary(turn),
          do: {ref, {turn, call}}

    for {ref, [origin]} <- Enum.group_by(Enum.uniq(direct ++ read), &elem(&1, 0), &elem(&1, 1)),
        into: %{},
        do: {ref, origin}
  end

  defp origins(_, _, _), do: %{}

  defp valid_origin?(%{kind: :question}, _), do: true

  defp valid_origin?(%{origin: {turn, call}}, entry),
    do:
      entry["source_turn_ref"] == turn and
        (is_nil(call) or entry["source_tool_result_ref"] == call)

  defp eligible_option(work, session, entry, binding, replay?) do
    effect =
      if binding.type == "accept",
        do: AdoptionRepository.confirmation_entry(work, entry),
        else: entry

    permitted =
      Enum.any?(effect["eligible_effects"] || [], fn action ->
        action["action_type"] == binding.type and action["enabled"] == true and
          (binding.type == "discard" or is_nil(action["discussion_reason"]))
      end)

    versions = AdoptionRepository.decision_version_options(work, session, entry, binding.row)

    cond do
      not permitted and not (replay? and entry["pending"] != true) ->
        nil

      binding.type == "accept" and map_size(versions.versions) == 0 ->
        nil

      binding.type == "discard" and versions.later_versions and entry["pending"] == true ->
        nil

      true ->
        Map.merge(binding, %{
          entry: entry,
          versions: versions,
          label: label(entry, binding.type, versions)
        })
    end
  end

  defp label(entry, type, versions) do
    payload = entry["payload"]

    scope =
      Map.take(
        payload,
        ~w(mode chapter_title chapter_seq chapter_target target_path category name title)
      )

    scope =
      Map.merge(scope, %{
        "person" =>
          get_in(payload, ["profile_for", "ref"]) || get_in(payload, ["revision", "target_name"]),
        "replaces" => get_in(payload, ["replacement", "basis", "ref"])
      })

    scope =
      if entry["artifact_type"] == "work_profile",
        do: %{"fields" => Map.keys(Map.take(payload, NovelDomain.WorkProfile.keys()))},
        else: scope

    %{
      "title" => entry["title"],
      "type" => entry["artifact_type"],
      "delivered_at" => entry["source_delivered_at"],
      "scope" => Map.reject(scope, fn {_, value} -> is_nil(value) end)
    }
    |> then(fn label ->
      if type == "accept" and not versions.required and map_size(versions.versions) == 1 do
        Map.put(label, "version", versions.versions |> Map.values() |> hd() |> Map.fetch!(:label))
      else
        label
      end
    end)
  end

  @doc "Reject different admitted acceptances that actually change the same formal target before either writes."
  def conflicting_accepts(work, calls, rejected) do
    accepted =
      Enum.filter(
        calls,
        &(&1.name == "accept_delivery" and not Map.has_key?(rejected, &1.call_id))
      )

    distinct = Enum.uniq_by(accepted, & &1.arguments["artifact_ref"])

    if length(distinct) > 1 do
      keys =
        for %{arguments: %{"artifact_ref" => "artifact:" <> id = ref}} <- distinct,
            {:ok, entry} <- [AdoptionRepository.delivery_for_decision(work, id)],
            key <- target_keys(entry, work),
            do: {key, ref}

      refs =
        for {_, pairs} <- Enum.group_by(Enum.uniq(keys), &elem(&1, 0)),
            length(pairs) > 1,
            {_, ref} <- pairs,
            into: MapSet.new(),
            do: ref

      Enum.filter(accepted, &MapSet.member?(refs, &1.arguments["artifact_ref"]))
    else
      []
    end
  end

  defp target_keys(%{"artifact_type" => type, "payload" => payload} = entry, work) do
    direct =
      case type do
        "prose_fragment" ->
          case payload["mode"] do
            "create" ->
              case NovelDomain.ProseCreation.chapter_target_identity(payload["chapter_target"]) do
                nil -> key(:chapter, payload["chapter_id"])
                target -> [{:chapter_position, target}]
              end

            _ ->
              key(:chapter, payload["chapter_id"])
          end

        "character_seed" ->
          key(:person, NovelDomain.CandidateVersion.character_target_id(work, entry))

        "world_setting" ->
          case NovelDomain.CandidateVersion.rule_intent(entry) do
            {:replace, ref} ->
              key(:rule, ref)

            {:new, category, _} ->
              key(
                {:rule_intent, category},
                NovelDomain.CandidateVersion.rule_creation_target(work, entry)
              )

            _ ->
              []
          end

        "work_profile" ->
          Enum.map(Map.keys(Map.take(payload, NovelDomain.WorkProfile.keys())), &{:profile, &1})

        "outline" ->
          for %{"target_ref" => ref} <- payload["designs"] || [],
              is_binary(ref),
              do: {:outline, ref}

        _ ->
          []
      end

    direct =
      if type == "outline" and Map.has_key?(payload, "main_outline"),
        do: [{:outline, :main} | direct],
        else: direct

    operations =
      if type == "structure",
        do: payload["operations"],
        else: get_in(payload, ["structure", "operations"])

    direct ++
      Enum.flat_map(operations || [], fn op ->
        case op do
          %{"op" => "reserve", "owner_ref" => owner, "position" => position} ->
            [{:structure_position, owner, position}]

          %{"slot_ref" => slot} ->
            key(:structure_slot, slot)

          _ ->
            []
        end
      end)
  end

  defp target_keys(_, _), do: []
  defp key(type, ref) when is_binary(ref), do: [{type, ref}]
  defp key(_, _), do: []

  def supply(spec, catalog) do
    type = @actions[spec.name]
    options = for {{^type, ref}, item} <- catalog, into: %{}, do: {ref, item}

    if map_size(options) == 0 do
      []
    else
      artifacts = Map.new(options, fn {ref, item} -> {ref, item.label} end)

      versions =
        for {ref, item} <- options,
            type == "accept",
            item.versions.required,
            {hash, version} <- item.versions.versions,
            into: %{},
            do:
              {DeliveryRead.version_ref(ref, hash),
               %{"artifact_ref" => ref, "label" => version.label}}

      properties = %{
        "artifact_ref" => %{
          "type" => "string",
          "enum" => Enum.sort(Map.keys(artifacts)),
          "description" => "本次可选原件（数据）" <> Jason.encode!(artifacts)
        }
      }

      properties =
        if versions == %{},
          do: properties,
          else:
            Map.put(properties, "version_ref", %{
              "type" => "string",
              "enum" => Enum.sort(Map.keys(versions)),
              "description" => "选择所属稿件的实际版本（数据）" <> Jason.encode!(versions)
            })

      variants =
        for {ref, item} <- Enum.sort(options) do
          branch = %{"properties" => %{"artifact_ref" => %{"enum" => [ref]}}}

          if type == "accept" and item.versions.required do
            choices =
              Enum.map(Map.keys(item.versions.versions), &DeliveryRead.version_ref(ref, &1))

            branch
            |> put_in(["properties", "version_ref"], %{"enum" => choices})
            |> Map.put("required", ["version_ref"])
          else
            Map.put(branch, "not", %{"required" => ["version_ref"]})
          end
        end

      schema = %{
        "type" => "object",
        "properties" => properties,
        "required" => ["artifact_ref"],
        "additionalProperties" => false,
        "oneOf" => variants
      }

      hints =
        if type == "accept",
          do:
            "\n同一回复逐份办理独立决定，互斥稿不同时采用；有顺序先看前项真实结果。只有同次明确指定照原文正式写入且实际原文稿已交付才可直接采用。已有手改按作者指明的版本；有选版要求核清原件再填。采用一份不会自动舍弃其他稿。先看 summary 和实际回执，只报告已生效范围；已有结果不重办，结果不明先回查。",
          else:
            "\n舍弃整份交付及其手改的采用资格，不删除原件，不撤销正式作品，不等于暂时不用。多项明确放弃逐件办理，不按当前可选列表猜原比较集合。先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿。"

      unavailable =
        if Enum.any?(options, fn {_, item} -> item.versions.unavailable_versions end),
          do: "\n有不可直接采用的其他会话已提交手改；不能把作者指定的手改换成原稿。",
          else: ""

      [%{spec | input_schema: schema, description: spec.description <> hints <> unavailable}]
    end
  end

  def apply(
        name,
        args,
        %{actual_request: %RequestIR{} = request, work_id: work, session_id: session} = context,
        receipts
      ) do
    scope = Map.put(context, :questions, context[:open_questions] || [])

    with :ok <-
           ToolArgumentSchema.validate(
             %{name: name, arguments: args},
             RequestIR.Tools.tool_specs(request)
           ),
         %{} = binding <-
           catalog(request, receipts, scope, true)[{@actions[name], args["artifact_ref"]}],
         {:ok, hash} <- version(binding, args["version_ref"]) do
      id = String.replace_prefix(binding.ref, "artifact:", "")

      result =
        case binding.kind do
          :dialogue ->
            AdoptionRepository.apply_dialogue_decision(
              work,
              session,
              binding.row,
              id,
              binding.origin,
              binding.type,
              hash,
              NovelApplication.AuthoringHooks.registration()
            )

          :question ->
            AdoptionRepository.apply_question_answer(
              work,
              session,
              binding.row.turn_id,
              id,
              binding.type,
              binding.question,
              hash,
              NovelApplication.AuthoringHooks.registration()
            )
        end

      case result do
        {:ok, receipt} ->
          {ready, receipt} = Map.pop(receipt, "review_ready", false)
          if ready and not receipt["duplicate"], do: NovelApplication.ReviewDispatch.wake()

          {:ok,
           receipt
           |> Map.delete("target_artifact_ref")
           |> Map.put("artifact_ref", binding.ref)
           |> Map.put(
             "production_write_performed",
             receipt["action_status"] == "adopted" and not receipt["duplicate"]
           )
           |> Map.put("summary", result_summary(receipt, binding.entry))
           |> then(fn value ->
             if is_binary(hash) and binding.type == "accept",
               do: Map.put(value, "version_ref", DeliveryRead.version_ref(binding.ref, hash)),
               else: value
           end)}

        {:error, :adoption_action_unavailable} = failed ->
          case AdoptionRepository.delivery_for_decision(work, id) do
            {:ok, %{"pending" => false, "outcome" => outcome} = prior} when is_binary(outcome) ->
              state = NovelDomain.AuthorActionInput.delivery_state(prior)

              result =
                %{
                  "action_status" => "already_resolved",
                  "duplicate" => false,
                  "artifact_ref" => binding.ref,
                  "prior_outcome" => state,
                  "production_write_performed" => false,
                  "summary" => "这份稿已有实际处置，本次没有再次办理。请查原回执。"
                }
                |> Map.merge(Map.take(prior, ~w(decision_ref)))

              result =
                if state == "fulfilled_elsewhere" do
                  result
                  |> Map.put("fulfilled_by", get_in(prior, ["adopted_effect", "fulfilled_by"]))
                  |> Map.put("summary", "另有真实提交已兑现整份稿件，作者未因此采用本稿，本次没有写入。")
                else
                  result
                end

              {:ok, result}

            _ ->
              failed
          end

        other ->
          other
      end
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :author_source_required}
    end
  end

  def apply(_, _, _, _), do: {:error, :author_source_required}

  defp result_summary(receipt, entry) do
    title = entry["title"] || "所指稿件"

    cond do
      receipt["duplicate"] -> "这次决定已办理过，沿原回执核对《#{title}》，本次没有重复写入。"
      receipt["action_status"] == "adopted" -> "已正式采用《#{title}》，实际变化见 effect。"
      receipt["action_status"] == "discarded" -> "已舍弃《#{title}》，原件保留，正式作品未因此改动。"
      true -> "本次未重复办理《#{title}》，请核对原回执。"
    end
  end

  defp version(%{type: "discard"}, nil), do: {:ok, nil}

  defp version(%{versions: %{required: false, versions: choices}}, nil)
       when map_size(choices) == 1, do: {:ok, hd(Map.keys(choices))}

  defp version(%{ref: ref, versions: %{required: true, versions: choices}}, short)
       when is_binary(short) do
    case Enum.filter(Map.keys(choices), &(DeliveryRead.version_ref(ref, &1) == short)) do
      [hash] -> {:ok, hash}
      _ -> {:error, :stale_candidate_base}
    end
  end

  defp version(_, _), do: {:error, :candidate_version_required}
end
