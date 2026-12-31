defmodule NovelApplication.DeliveryConfirmationTool do
  @moduledoc """
  请求正式确认：替已交付原稿按真实版本生成确认题并等答。应用给出正式题面与合法操作，
  发题不写入作品、不舍弃稿件。原件资格在执行时按真实交付与当前依据复核。
  """
  alias NovelApplication.{AuthorDecisionRead, QuestionWait, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelDomain.AuthorActionInput
  alias NovelPersistence.{AdoptionRepository, WorkDecisionRepo}

  @tool "request_delivery_confirmation"
  @each "each"
  @choose_one "choose_one"
  @new "new"

  @modes [@each, @choose_one]

  @summary [
    "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。",
    "只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。",
    "核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。",
    "先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。"
  ]

  @after_answer %{
    "type" => "string",
    "enum" => ["continue", "finish"],
    "description" => "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
  }

  def tool, do: @tool

  @doc "主 Agent 工具目录中的声明骨架；实际可选原件与暂缓来源由 supply 按当前请求投影。"
  def offer(state) do
    can_wait = is_nil(Map.get(state, :waiting))
    free = Map.get(state, :open_questions, []) == []
    preview = Map.get(state, :preview_only, false) == true

    if can_wait and free and not preview, do: placeholder()
  end

  defp placeholder do
    ctx = %{confirm_new: false, multi: false, reask: false, new_allowed: false, later_values: []}

    %{
      name: @tool,
      schema_version: "request_delivery_confirmation/v1",
      description: description(ctx),
      input_schema: %{
        "type" => "object",
        "properties" => %{"after_answer" => @after_answer},
        "required" => ["after_answer"],
        "additionalProperties" => false
      }
    }
  end

  # 可选原件来自本次实际交付回执或刚查阅的原件；暂缓来源只列已读到且确为正式确认的未决项。
  def supply(_spec, %RequestIR{run: %{work_id: work}} = request, receipts, resolved)
      when is_binary(work) do
    items =
      request
      |> candidates(work, receipts, resolved)
      |> Enum.map(&item/1)

    case spec(items, %{later: later(request, work)}) do
      nil -> []
      built -> [built]
    end
  end

  def supply(_, _, _, _), do: []

  def spec(items, opts) do
    later = Map.get(opts, :later, :none)
    no_later = later == :none

    {new_allowed?, reask_items} =
      case later do
        {:options, %{new: new?, reask: reask}} -> {new?, reask}
        _ -> {false, []}
      end

    confirm_new = items != [] and (no_later or new_allowed?)
    reask = reask_items != []

    if confirm_new or reask do
      new_ref = confirm_new and new_allowed?
      reask_values = Enum.map(reask_items, & &1["value"])

      ctx = %{
        items: items,
        confirm_new: confirm_new,
        multi: confirm_new and length(items) >= 2,
        reask: reask,
        new_allowed: new_ref,
        later_required: confirm_new and not no_later,
        later_values: if(new_ref, do: [@new], else: []) ++ reask_values,
        reask_values: reask_values,
        later_items:
          if(new_ref, do: [%{"value" => @new, "label" => "本次独立新问题"}], else: []) ++
            reask_items
      }

      %{
        name: @tool,
        schema_version: "request_delivery_confirmation/v1",
        description: description(ctx),
        input_schema: input_schema(ctx)
      }
    end
  end

  ## 声明

  defp input_schema(ctx) do
    properties =
      %{"after_answer" => @after_answer}
      |> put_if(ctx.confirm_new, "material_refs", material_refs_schema(ctx.items))
      |> put_if(ctx.multi, "confirmation_mode", confirmation_mode_schema())
      |> put_if(ctx.reask or ctx.later_required, "later_ref", later_schema(ctx))

    branches =
      [
        if(ctx.confirm_new, do: [single_branch(ctx), multi_branch(ctx)], else: []),
        if(ctx.reask, do: [reask_branch(ctx)], else: [])
      ]
      |> List.flatten()
      |> Enum.reject(&is_nil/1)

    schema = %{
      "type" => "object",
      "properties" => properties,
      "additionalProperties" => false
    }

    case branches do
      [single] ->
        schema
        |> Map.merge(Map.take(single, ["required", "not"]))
        |> Map.update!("properties", &Map.merge(&1, Map.get(single, "properties", %{})))

      _ ->
        Map.put(schema, "oneOf", branches)
    end
  end

  defp single_branch(%{confirm_new: true} = ctx) do
    extra =
      %{"material_refs" => %{"maxItems" => 1}}
      |> then(
        &if(ctx.later_required, do: Map.put(&1, "later_ref", %{"enum" => [@new]}), else: &1)
      )

    %{
      "required" => ["after_answer", "material_refs"] ++ later_required(ctx),
      "properties" => extra
    }
    |> Map.merge(forbid(if(ctx.multi, do: ["confirmation_mode"], else: [])))
  end

  defp multi_branch(%{multi: true} = ctx) do
    extra =
      %{"material_refs" => %{"minItems" => 2}}
      |> then(
        &if(ctx.later_required, do: Map.put(&1, "later_ref", %{"enum" => [@new]}), else: &1)
      )

    %{
      "required" => ["after_answer", "material_refs", "confirmation_mode"] ++ later_required(ctx),
      "properties" => extra
    }
  end

  defp multi_branch(_), do: nil

  defp reask_branch(%{reask: true} = ctx) do
    %{
      "required" => ["after_answer", "later_ref"],
      "properties" => %{"later_ref" => %{"enum" => ctx.reask_values}}
    }
    |> Map.merge(forbid(["material_refs", "confirmation_mode"]))
  end

  defp reask_branch(_), do: nil

  defp later_required(%{later_required: true}), do: ["later_ref"]
  defp later_required(_), do: []

  defp forbid([]), do: %{}

  defp forbid(keys),
    do: %{"not" => %{"anyOf" => Enum.map(keys, &%{"required" => [&1]})}}

  defp material_refs_schema(items) do
    %{
      "type" => "array",
      "minItems" => 1,
      "uniqueItems" => true,
      "items" => %{"type" => "string", "enum" => Enum.map(items, & &1["value"])},
      "description" =>
        "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）" <>
          Jason.encode!(items)
    }
  end

  defp confirmation_mode_schema do
    %{
      "type" => "string",
      "enum" => @modes,
      "description" => "each 逐件确认，每件单独生效。choose_one 用一道题从互斥的几稿中选一稿正式采用。"
    }
  end

  defp later_schema(ctx) do
    description =
      cond do
        ctx.new_allowed and ctx.reask ->
          "独立新问题填 new，重提选对应的原事项。本次可选来源（数据）" <> Jason.encode!(ctx.later_items)

        ctx.new_allowed ->
          "本次只可确认与暂缓事项无关的新问题，填 new。"

        true ->
          "选本次要重提的原事项。本次可重提（数据）" <> Jason.encode!(ctx.later_items)
      end

    %{"type" => "string", "enum" => ctx.later_values, "description" => description}
  end

  defp put_if(map, true, key, value), do: Map.put(map, key, value)
  defp put_if(map, _, _, _), do: map

  defp description(ctx) do
    [
      @summary,
      if(ctx.confirm_new,
        do: ["新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。"],
        else: []
      ),
      if(ctx.multi,
        do: [
          "新增确认选多份时必须填 confirmation_mode。能逐件决定用 each，同一选择只能正式采用其中一稿用 choose_one。不要按稿件数量或同名猜。"
        ],
        else: []
      ),
      if(ctx.confirm_new,
        do: [
          "先备齐作者要求的整组内容。只有能分别生效的事项才逐件确认，不能把同一个决定拆开。",
          "择一必须包括这次要选的全部版本。选定一稿不会自动舍弃其余稿。"
        ],
        else: []
      ),
      if(ctx.reask or ctx.new_allowed,
        do: ["先看原问题和最新再谈约定。只在作者现在要定或当前委托确实要先定时重提，说明为什么现在需要选。"],
        else: []
      ),
      if(ctx.reask,
        do: [
          "重提已绑定原稿的同一选择，只选 later_ref 和 after_answer。不要重新列稿、改变次序或换稿。",
          "对约定等作者主动再谈的事项，不按旧提醒催问。"
        ],
        else: []
      ),
      "核对作者所指的是交付原稿还是已提交的手改版。所指有误或不清楚时先查原件。",
      "同名稿按来源、改动和实际内容分清。阅读时打开的稿件不代表作者已选。"
    ]
    |> List.flatten()
    |> Enum.join("\n")
  end

  ## 供给投影

  defp candidates(request, work, receipts, resolved) do
    from_receipts = for r <- receipts, r.artifact_ref not in resolved, do: r.artifact_ref

    from_reads =
      for %{
            content: %{
              "tool" => "read_delivery",
              "artifact_ref" => "artifact:" <> _ = ref,
              "decision_state" => "pending"
            }
          } <-
            RequestIR.Observation.usable_observations(request),
          ref not in resolved,
          do: ref

    (from_receipts ++ from_reads)
    |> Enum.uniq()
    |> Enum.flat_map(fn ref -> List.wrap(pending_entry(work, ref)) end)
  end

  defp pending_entry(work, "artifact:" <> id) do
    case AdoptionRepository.delivery_for_decision(work, id) do
      {:ok, %{"pending" => true} = entry} -> entry
      _ -> nil
    end
  end

  defp pending_entry(_work, _), do: nil

  defp item(entry) do
    %{"value" => "artifact:" <> entry["artifact_id"], "label" => label(entry)}
  end

  defp label(entry) do
    title = entry["title"] || get_in(entry, ["payload", "chapter_title"]) || "未命名原稿"
    draft = if number = entry["draft_number"], do: "第#{number}稿，", else: ""
    type(entry["artifact_type"]) <> "《#{title}》" <> draft <> action_hint(entry)
  end

  # 反馈里按原件称呼，不带操作提示。
  defp name(entry) do
    title = entry["title"] || get_in(entry, ["payload", "chapter_title"]) || "未命名原稿"
    draft = if number = entry["draft_number"], do: "第#{number}稿", else: ""
    "《#{title}》" <> draft
  end

  defp type("prose_fragment"), do: "正文稿"
  defp type("character_seed"), do: "人物小传"
  defp type("world_setting"), do: "世界规则"
  defp type("outline"), do: "规划稿"
  defp type("structure"), do: "结构稿"
  defp type("work_profile"), do: "作品概况"
  defp type(_), do: "原稿"

  defp action_hint(%{
         "artifact_type" => "prose_fragment",
         "payload" => %{"mode" => "replace_scope", "chapter_title" => title}
       }),
       do: "拟替换《#{title}》的整章正文"

  defp action_hint(%{
         "artifact_type" => "prose_fragment",
         "payload" => %{"mode" => "append", "chapter_title" => title}
       }),
       do: "拟追加到《#{title}》末尾"

  defp action_hint(_), do: "待作者决定是否写入"

  defp later(%RequestIR{} = request, work) do
    entries = WorkArchiveService.later_entries(work)

    if entries == [] do
      :none
    else
      observations = RequestIR.Observation.usable_observations(request)

      read =
        Enum.filter(entries, fn entry ->
          Enum.any?(observations, &AuthorDecisionRead.supplies_later?(&1, entry))
        end)

      new? = AuthorDecisionRead.complete_later?(work, request)

      reask =
        read
        |> Enum.filter(&confirm_bound?(work, &1))
        |> Enum.map(fn entry -> %{"value" => entry["ref"], "label" => later_label(entry)} end)

      if new? or reask != [] do
        {:options, %{new: new?, reask: reask}}
      else
        :unread
      end
    end
  end

  defp later_label(entry) do
    statement = get_in(entry, ["data", "statement"]) || entry["ref"]

    case get_in(entry, ["data", "timing"]) do
      timing when is_binary(timing) -> statement <> " · " <> timing
      _ -> statement
    end
  end

  # 只有绑定确切原件且来自正式确认题的暂缓事项才可重提。
  defp confirm_bound?(work, entry) do
    refs = get_in(entry, ["data", "material_refs"]) || []

    refs != [] and
      match?(
        %{source: %{"candidate_effects" => [_ | _]}},
        WorkDecisionRepo.deferred(work, entry["ref"])
      )
  end

  ## 执行

  def execute(args, call_id, %{work_id: work} = context) do
    cond do
      is_list(args["material_refs"]) and args["material_refs"] != [] ->
        new_confirmation(args, call_id, work, context)

      is_binary(args["later_ref"]) ->
        reask_confirmation(args, call_id, work, context)

      true ->
        error(
          call_id,
          "本次调用未执行。用 material_refs 选本次新增确认的原件，或选已核的 later_ref 重提。",
          :invalid_confirmation_input
        )
    end
  end

  def execute(_args, call_id, _context) do
    error(call_id, "本次没有可核实的确认权限，未登记确认题。", :confirmation_unavailable)
  end

  defp new_confirmation(args, call_id, work, context) do
    refs = args["material_refs"]
    mode = args["confirmation_mode"]
    after_answer = args["after_answer"]
    later_ref = args["later_ref"]

    with :ok <- confirmation_available?(context),
         :ok <- valid_after_answer?(after_answer),
         :ok <- valid_new_shape?(refs, mode),
         :ok <- check_later(later_ref, work, context),
         {:ok, entries} <- locate(refs, context, nil) do
      outcome(confirm_group(refs, mode, after_answer, %{}, entries, call_id, context), call_id)
    else
      {:error, reason, message} -> error(call_id, message, reason)
    end
  end

  defp reask_confirmation(args, call_id, work, context) do
    later_ref = args["later_ref"]
    after_answer = args["after_answer"]

    with true <- Map.get(args, "material_refs") in [nil, []],
         true <- Map.get(args, "confirmation_mode") == nil,
         :ok <- confirmation_available?(context),
         :ok <- valid_after_answer?(after_answer),
         {:ok, entry} <- supplied_deferred(work, later_ref, context),
         {:ok, link} <- bound_link(work, entry),
         refs <- link["material_refs"],
         mode <- if(length(refs) > 1, do: @choose_one, else: nil),
         {:ok, entries} <- locate(refs, context, link) do
      outcome(confirm_group(refs, mode, after_answer, link, entries, call_id, context), call_id)
    else
      {:error, reason, message} ->
        error(call_id, message, reason)

      _ ->
        error(call_id, "重提沿原稿件和原选择。请勿另列稿件或改变确认方式。未发题。", :invalid_confirmation_input)
    end
  end

  defp outcome({:error, reason, message}, call_id), do: error(call_id, message, reason)
  defp outcome(result, _call_id), do: result

  defp confirmation_available?(context) do
    cond do
      context[:preview_only] == true ->
        {:error, :confirmation_unavailable, "这里只能阅读或试写，不能请求正式确认。"}

      Map.get(context, :open_questions, []) != [] or context[:wait_requested] == true ->
        {:error, :confirmation_unavailable, "当前已有问题，未新增确认。请沿原问题接续。"}

      Map.get(context, :new_question_count, 1) != 1 ->
        {:error, :confirmation_unavailable, "本次未登记这组确认。请先核对已有问题和等待结果，不要同批另发问题或请求等待。"}

      true ->
        :ok
    end
  end

  defp valid_after_answer?(mode) when mode in ["continue", "finish"], do: :ok

  defp valid_after_answer?(_),
    do: {:error, :invalid_confirmation_input, "请填写 after_answer，说明答后还要继续还是收齐即止。未发题。"}

  defp valid_new_shape?(refs, mode) do
    cond do
      not Enum.all?(refs, &is_binary/1) or Enum.uniq(refs) != refs ->
        {:error, :question_material_unavailable, "原件引用重复或无效。请查实际交付和版本，未发题。"}

      length(refs) == 1 and not is_nil(mode) ->
        {:error, :invalid_confirmation_input, "单份只列一份原件，省略 confirmation_mode，未发题。"}

      length(refs) > 1 and mode not in @modes ->
        {:error, :invalid_confirmation_input,
         "多份原件须说明逐件决定还是互斥择一。请按本次可选方式填写 confirmation_mode，未发题。"}

      true ->
        :ok
    end
  end

  defp check_later(nil, work, _context) do
    if WorkArchiveService.later_entries(work) == [] do
      :ok
    else
      {:error, :later_changed, "请核对当前暂缓事项，重提选原项，确实无关且提供 new 时才选 new。未发题。"}
    end
  end

  defp check_later(@new, work, context) do
    if AuthorDecisionRead.complete_later?(work, context[:actual_request]) do
      :ok
    else
      {:error, :later_changed, "请核对当前暂缓事项，重提选原项，确实无关且提供 new 时才选 new。未发题。"}
    end
  end

  defp check_later(_, _work, _context) do
    {:error, :invalid_confirmation_input, "新增确认的 later_ref 只填 new；重提只用 later_ref。未发题。"}
  end

  defp supplied_deferred(work, ref, context) do
    entry = Enum.find(WorkArchiveService.later_entries(work), &(&1["ref"] == ref))

    cond do
      entry == nil ->
        {:error, :later_changed, "原事项已变化或结束。请核对最新取舍和再谈时机，不要改填 new 重问。未发题。"}

      not Enum.any?(
        RequestIR.Observation.usable_observations(context.actual_request),
        &AuthorDecisionRead.supplies_later?(&1, entry)
      ) ->
        {:error, :later_changed, "请核对当前暂缓事项，重提选原项，确实无关且提供 new 时才选 new。未发题。"}

      true ->
        {:ok, entry}
    end
  end

  defp bound_link(work, entry) do
    refs = get_in(entry, ["data", "material_refs"]) || []

    if refs != [] and confirm_bound?(work, entry) do
      binding = %{
        "later_ref" => entry["ref"],
        "later_version" => entry["revision_ref"],
        "later_statement" => entry["data"]["statement"],
        "material_refs" => refs
      }

      binding =
        case entry["data"]["timing"] do
          text when is_binary(text) -> Map.put(binding, "later_timing", text)
          _ -> binding
        end

      {:ok, binding}
    else
      {:error, :confirmation_unavailable, "原选择的稿件范围或版本尚未核齐。先查原事项及原件，不要改成新问题绕过。未发题。"}
    end
  end

  # 只有本次真实供给的原件可确认；已绑定暂缓原项按原范围重提。
  defp locate(refs, context, link) do
    entries = delivery_entries(context.work_id, refs)

    missing =
      Enum.filter(refs, fn ref ->
        case entries[ref] do
          nil ->
            true

          entry ->
            not (link["material_refs"] == refs or
                   supplied_candidate?(context.actual_request, ref, entry))
        end
      end)

    if missing == [] do
      {:ok, entries}
    else
      {:error, :question_material_unavailable,
       Enum.map_join(missing, "、", & &1) <> " 不在本次可确认的原件中。请查实际交付和版本，未发题。"}
    end
  end

  defp confirm_group(refs, mode, after_answer, link, entries, call_id, context) do
    family = mode || @each

    selected =
      Enum.map(refs, &AdoptionRepository.confirmation_entry(context.work_id, entries[&1]))

    {eligible, blocked} = Enum.split_with(selected, &confirmable?/1)
    unavailable = Enum.map(blocked, &unavailable_delivery/1)
    eligible_refs = Enum.map(eligible, &("artifact:" <> &1["artifact_id"]))

    cond do
      eligible != [] and (family == @each or blocked == []) ->
        {:ok, questions} = formal_questions(family, eligible, call_id)

        questions =
          questions
          |> Enum.map(&Map.merge(link, &1))
          |> ordered_confirmation(family, eligible_refs)

        first = hd(questions)["question_ref"]

        content =
          %{
            "tool" => @tool,
            "question_ref" => first,
            "material_refs" => eligible_refs,
            "confirmation_mode" => family,
            "after_answer" => after_answer,
            "status" => "open",
            "production_write_performed" => false,
            "summary" => summary(family, eligible, blocked, link, length(eligible_refs) == 1),
            "unavailable_deliveries" => unavailable
          }
          |> put_optional("later_ref", link["later_ref"])

        %{
          question: if(family == @choose_one, do: hd(questions), else: questions),
          artifact: nil,
          observation: %{
            call_id: call_id,
            status: "ok",
            source_refs: Enum.map(questions, &%{ref: &1["question_ref"]}),
            content: content
          }
        }
        |> QuestionWait.attach(after_answer, [])

      family == @choose_one and blocked != [] ->
        first = hd(blocked)
        reason = reason_text(unavailable_delivery(first)["reason"])

        {:error, :question_material_unavailable,
         "#{name(first)}不能按原依据确认。#{reason}整组选稿未发题，不能删去这一稿或替作者选。"}

      true ->
        details =
          Enum.map_join(blocked, "", fn entry ->
            "#{name(entry)}当前不能正式确认。#{reason_text(unavailable_delivery(entry)["reason"])}"
          end)

        {:error, :question_material_unavailable, details <> "未发题，保留原件。先核对当前依据和原件，不要改选其他版本。"}
    end
  end

  defp summary(family, eligible, blocked, link, single?) do
    names = Enum.map_join(eligible, "、", &name/1)

    base =
      cond do
        family == @choose_one ->
          "已为#{names}登记一道择一确认题，已请求等答。未写入作品，未舍弃任何一稿。"

        single? ->
          "已登记#{names}的确认题，已请求等答。未写入作品。"

        true ->
          "已按顺序登记#{names}的确认题，已请求逐件等答。各项分别生效，本次未写入作品。"
      end

    linked =
      case link["later_ref"] do
        ref when is_binary(ref) ->
          "已关联“#{link["later_statement"] || ref}”。发题没有解决原事项。"

        _ ->
          ""
      end

    partial =
      if blocked == [] do
        ""
      else
        Enum.map_join(blocked, "", fn entry ->
          "#{name(entry)}未发题。#{reason_text(unavailable_delivery(entry)["reason"])}"
        end) <> "原件保留，不要重提已登记的部分。"
      end

    base <> linked <> partial
  end

  defp reason_text(reason) do
    "原件当前不能按原依据正式写入（#{reason}）。请先核对当前依据与原件。"
  end

  defp put_optional(map, _key, nil), do: map
  defp put_optional(map, key, value), do: Map.put(map, key, value)

  ## 正式题面与效果（与随稿确认共用）

  def confirmable?(entry),
    do:
      Enum.any?(
        entry["eligible_effects"] || [],
        &(&1["action_type"] == "accept" and &1["enabled"] == true and
            is_nil(&1["discussion_reason"]))
      )

  def unavailable_delivery(entry) do
    %{
      "artifact_ref" => "artifact:" <> entry["artifact_id"],
      "reason" =>
        entry["discussion_reason"] || entry["discussion_only_reason"] ||
          "candidate_execution_unqualified"
    }
  end

  @doc "按真实可执行效果生成正式确认题。单份/逐件一稿一题，择一为一道题。"
  def formal_questions(@each, entries, call_id) do
    questions =
      Enum.map(entries, fn entry ->
        ref = QuestionWait.new_ref()
        material = "artifact:" <> entry["artifact_id"]

        case effect_option(entry, "accept", %{"kind" => "choice", "value" => "choice:#{ref}:1"}) do
          %{} = accept ->
            options = single_choices(accept, entry, ref)

            %{
              "question_ref" => ref,
              "source_tool_result_ref" => call_id,
              "independent" => true,
              "material_refs" => [material],
              "question" => question_text(options, accept["label"]),
              "options" => options
            }

          _ ->
            nil
        end
      end)

    if Enum.any?(questions, &is_nil/1), do: :error, else: {:ok, questions}
  end

  def formal_questions(@choose_one, entries, call_id) do
    ref = QuestionWait.new_ref()

    choices =
      entries
      |> Enum.with_index(1)
      |> Enum.map(fn {entry, index} ->
        case effect_option(entry, "accept", %{
               "kind" => "choice",
               "value" => "choice:#{ref}:#{index}"
             }) do
          %{} = option -> Map.update!(option, "label", &("原稿 #{index} · " <> &1))
          nil -> nil
        end
      end)

    if Enum.any?(choices, &is_nil/1) do
      :error
    else
      {:ok,
       [
         %{
           "question_ref" => ref,
           "source_tool_result_ref" => call_id,
           "independent" => true,
           "material_refs" => Enum.map(entries, &("artifact:" <> &1["artifact_id"])),
           "question" => "以下写法中，你要正式采用哪一稿？",
           "options" =>
             choices ++ [%{"kind" => "choice", "value" => "discuss:" <> ref, "label" => "继续讨论"}]
         }
       ]}
    end
  end

  def delivery_entries(work_id, refs) do
    for "artifact:" <> id = ref <- refs,
        {:ok, entry} <- [AdoptionRepository.delivery_for_decision(work_id, id)],
        into: %{},
        do: {ref, entry}
  end

  # 顺序是本次每项独立决定的完整实际范围，不依赖稿件种类或数量猜测。
  def ordered_confirmation([first, _ | _] = questions, @each, refs) do
    group = first["question_ref"]

    questions
    |> Enum.with_index(1)
    |> Enum.map(fn {question, index} ->
      question
      |> Map.delete("independent")
      |> Map.put("confirmation_ref", group)
      |> Map.update!("question", &("#{index}/#{length(refs)} · " <> &1))
    end)
  end

  def ordered_confirmation(questions, _, _), do: questions

  # 单稿题的题干与动作取同一份已核定效果，避免问到实际没有的选项。
  def question_text([%{"label" => label}, %{"value" => "discuss:" <> _} | _], _),
    do: label <> "？"

  def question_text(_, question), do: String.trim(question)

  def single_choices(accept, entry, ref) do
    discuss = %{"kind" => "choice", "value" => "discuss:" <> ref, "label" => "继续讨论"}
    discard = effect_option(entry, "discard", %{"kind" => "choice", "value" => "choice:#{ref}:3"})
    [accept, discuss] ++ List.wrap(discard)
  end

  def supplied_candidate?(request, ref, entry) do
    session = entry["source_session_id"]
    turn = entry["source_turn_ref"]
    call = entry["source_tool_result_ref"]

    Enum.any?(proposal_receipts(request), fn receipt ->
      receipt.artifact_ref == ref and receipt.source_session_id == session and
        receipt.source_turn_ref == turn and receipt.source_tool_result_ref == call
    end) or
      Enum.any?(RequestIR.Observation.usable_observations(request), fn
        %{
          content: %{
            "tool" => "read_delivery",
            "artifact_ref" => ^ref,
            "decision_state" => "pending",
            "source_session_id" => ^session,
            "source_turn_ref" => ^turn,
            "source_tool_result_ref" => ^call
          }
        } ->
          true

        _ ->
          false
      end)
  end

  # 本次请求中真实交付回执的来源身份；与登记读取共用，不另查交付库。
  defp proposal_receipts(%RequestIR{supply: %{}} = request) do
    messages = RequestIR.supplied_messages(request)

    from_tools =
      for %{
            role: "tool",
            provenance: "tool_result",
            canonical_ref: %{session_id: session, parent_turn_ref: turn},
            blocks: blocks
          } <- messages,
          %{
            type: "observation",
            status: "ok",
            call_id: call,
            content: %{
              "material_kind" => "proposal_receipt",
              "status" => "delivered",
              "artifact_id" => id
            }
          } <- blocks,
          is_binary(id) and is_binary(session) and is_binary(turn) and is_binary(call) do
        %{
          artifact_ref: "artifact:" <> id,
          source_session_id: session,
          source_turn_ref: turn,
          source_tool_result_ref: call
        }
      end

    reviewed =
      for %{
            role: "scope_update",
            provenance: "application",
            canonical_ref: %{session_id: session, parent_turn_ref: turn},
            versions: %{"change_reason" => "prose_delivery_committed"},
            blocks: [
              %{
                content: %{
                  "reviewed_delivery" => %{
                    "artifact_id" => id,
                    "source_tool_result_ref" => call
                  }
                }
              }
            ]
          } <- messages,
          is_binary(id) and is_binary(session) and is_binary(turn) do
        %{
          artifact_ref: "artifact:" <> id,
          source_session_id: session,
          source_turn_ref: turn,
          source_tool_result_ref: call
        }
      end

    from_tools ++ reviewed
  end

  defp proposal_receipts(_), do: []

  def effect_option(entry, type, option) do
    with %{} = action <-
           Enum.find(
             entry["eligible_effects"] || AuthorActionInput.content_actions(entry),
             &(&1["action_type"] == type and is_nil(&1["discussion_reason"]) and
                 &1["enabled"] != false)
           ) do
      name = entry["title"] || get_in(entry, ["payload", "chapter_title"]) || "原稿"
      version = if entry["draft_number"], do: " · 第#{entry["draft_number"]}稿", else: ""

      label =
        case {type, entry["artifact_type"], entry["payload"]} do
          {"accept", "prose_fragment", %{"mode" => "replace_scope", "chapter_title" => title}} ->
            "替换《#{title}》的整章正文"

          {"accept", "prose_fragment", %{"mode" => "append", "chapter_title" => title}} ->
            "追加到《#{title}》末尾"

          {"accept", _, _} ->
            "确认写入「#{name}」"

          _ ->
            "舍弃「#{name}」"
        end

      option
      |> Map.put("label", label <> version)
      |> Map.put("candidate_effect", action)
    else
      _ -> nil
    end
  end

  defp error(call_id, message, code) do
    %{
      observation: %{
        call_id: call_id,
        status: "unavailable",
        source_refs: [],
        retryable: false,
        content: %{
          "tool" => @tool,
          "summary" => message,
          "error_code" => Atom.to_string(code)
        }
      },
      artifact: nil,
      question: nil
    }
  end
end
