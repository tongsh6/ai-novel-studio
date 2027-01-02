defmodule NovelApplication.WorldRuleProposal do
  @moduledoc "新增世界规则稿与世界规则替换稿的声明、供给和执行准备；沿用统一交付、确认与采用。"
  alias NovelApplication.{ArchiveReadBasis, CreativeMaterialBasis, DeliveryRead, QuestionInput}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.CandidateVersion
  alias NovelPersistence.{CreativeMaterialRepo, WorkDecisionRepo}

  @new "propose_new_world_rule"
  @replacement "propose_world_rule_replacement"

  @shared_operation "只用本书本次有效的目标和材料。引用正文先读原章。作者要求逐字保留时走原文登记。沿稿先读准指定版本，保留作者手改。条文写全一次即可，不另抄分项。"

  @shared_result "delivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。"

  def names, do: [@new, @replacement]

  def spec(name, can_confirm) when name in [@new, @replacement] do
    %{
      name: name,
      schema_version: name <> "/v1",
      description: description(name),
      input_schema:
        %{
          "type" => "object",
          "properties" => Map.merge(fields(name), shared_fields()),
          "required" => required(name),
          "additionalProperties" => false
        }
        |> confirmation(can_confirm)
    }
  end

  defp confirmation(schema, can_confirm) do
    schema = QuestionInput.with_confirmation(schema, can_confirm)

    if can_confirm do
      schema
    else
      put_in(
        schema,
        ["properties", "request_confirmation", "description"],
        "当前只交稿，填 false，不传 after_answer。"
      )
    end
  end

  defp description(@new) do
    Enum.join(
      [
        "给作者一份可以单独审阅的新世界规则稿。原有规则继续保留。",
        "需要提出一条可独立成立的新规律、制度或风俗约定时使用。只讨论、查证或写一场戏时不用。可以从已有材料提炼，也可以按委托为尚未写出的世界构思。普通背景、一次事件、人物传闻或写法要求不自动成为规则。改同一条正式规则时不要用新增。",
        "先辨清已有依据和新设想。把本次要确定的内容写成一条完整条文，写清已知的适用对象、条件、后果、代价和例外，保留否定和留白。不为凑齐分项补设数值或原因。\n" <>
          @shared_operation,
        "核对所交的新条文、稿件引用和实际依据。交稿不会使规则生效，也不会改动原章、已有规则或人物认知。\n" <>
          @shared_result
      ],
      "\n\n"
    )
  end

  defp description(@replacement) do
    Enum.join(
      [
        "给作者一份完整替换稿，只改本书一条已确认世界规则的内容，供作者对照新旧条文。",
        "作者明确要改定原规则，且本次已读齐同一有效版本、原规则列在可替换目标中时使用。不要用替换处理一次通融、人物违规、故事中后来变法、独立新增或整条撤下。只改待审稿时沿指定原稿办理。",
        "核准要改的原句。若查证后仍分不清是改正原设定还是从某时起改制，且会影响旧事，只问清这一点。即使只改一个词也交完整新稿，保留未改的对象、时地、条件、代价和例外。目标不明或失效就重查，不能改走新增。旧章如受影响可指出，不顺带改写。\n" <>
          @shared_operation,
        "核对原规则、原内容、完整新稿及稿件引用。交稿后原规则仍有效。只有正式替换成功的回执才能说明新版已生效。旧稿、旧分项和旧计算不能覆盖新版，规则换版也不表示旧章已经改写。\n" <>
          @shared_result
      ],
      "\n\n"
    )
  end

  defp fields(@new) do
    %{
      "title" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "用便于辨认的短标题说明这条规则管什么。"
      },
      "content" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "写一条可独立阅读的完整规则。区分客观规律、明文规定和惯常做法，说明和备选留在稿外。"
      },
      "tags" => %{
        "type" => "array",
        "items" => %{"type" => "string", "minLength" => 1},
        "uniqueItems" => true,
        "description" => "只选有助于检索的词。标签不能代替条文中的对象、地域和时期。"
      }
    }
  end

  defp fields(@replacement) do
    %{
      "replacement" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "从本工具当次列出的目标中选原规则，核准原文。不能只看同名标题，也不要填取材引用、底稿引用或旧会话的编号。"
      },
      "content" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "填替换后的整条规则，保留作者未要求改变的内容。不要只写差异、修改命令、理由或省略号。"
      }
    }
  end

  defp shared_fields do
    %{
      "used_materials" => CreativeMaterialBasis.selection_schema(),
      "proposal_note" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "简述原有依据、本次新意、留白或对旧章的影响。说明不随条文入书。"
      }
    }
  end

  defp required(@new), do: ["content", "used_materials"]
  defp required(@replacement), do: ["replacement", "content", "used_materials"]

  @doc "按本次真实已读规则与完整未采用资料稿版本供给动态选项；没有可替换目标时不发 11B。"
  def supply(%{name: @new} = spec, request) do
    bases =
      draft_bases(request, &match?({:new, "world_rule", _}, CandidateVersion.rule_intent(&1)))

    if map_size(bases) == 0 do
      [spec]
    else
      [put_draft_options(spec, bases)]
    end
  end

  def supply(%{name: @replacement} = spec, request) do
    work = request.run.work_id
    targets = replacement_targets(work, request)

    if map_size(targets) == 0 do
      []
    else
      bases =
        draft_bases(request, fn original ->
          case CandidateVersion.rule_intent(original) do
            {:replace, ref} when is_map_key(targets, ref) ->
              target = targets[ref]

              get_in(original, ["payload", "replacement", "basis", "version"]) ==
                target.basis["version"]

            _ ->
              false
          end
        end)

      [put_replacement_options(spec, targets, bases)]
    end
  end

  def supply(_, _), do: []

  defp put_replacement_options(spec, targets, bases) do
    labels = Map.new(targets, fn {ref, target} -> {ref, target.old.summary || ref} end)

    replacement =
      %{
        "type" => "string",
        "enum" => labels |> Map.keys() |> Enum.sort(),
        "description" =>
          "从本工具当次列出的目标中选原规则，核准原文。不能只看同名标题，也不要填取材引用、底稿引用或旧会话的编号。本次可替换目标（数据）" <>
            Jason.encode!(labels)
      }

    spec = put_in(spec, [:input_schema, "properties", "replacement"], replacement)

    if map_size(bases) == 0 do
      spec
    else
      put_draft_options(spec, bases)
    end
  end

  defp put_draft_options(spec, bases) do
    labels =
      Map.new(bases, fn {version, base} ->
        {version,
         base.original["title"] <>
           " · " <>
           base.choice.label <>
           " · " <>
           base.original["artifact_id"]}
      end)

    field = %{
      "type" => "string",
      "enum" => labels |> Map.keys() |> Enum.sort(),
      "description" =>
        "选作者指定的、同一用途的未采用稿。仅参考时不填。底稿不能代替正式规则目标。可选版本（数据）" <>
          Jason.encode!(labels)
    }

    branches =
      [%{"not" => %{"required" => ["base_delivery_ref"]}}] ++
        for {version, base} <- bases do
          branch = %{
            "required" => ["base_delivery_ref"],
            "properties" => %{"base_delivery_ref" => %{"enum" => [version]}}
          }

          if spec.name == @replacement do
            {:replace, ref} = CandidateVersion.rule_intent(base.original)
            put_in(branch, ["properties", "replacement"], %{"enum" => [ref]})
          else
            branch
          end
        end

    spec
    |> put_in([:input_schema, "properties", "base_delivery_ref"], field)
    |> put_in([:input_schema, "anyOf"], branches)
  end

  @doc "本次请求真正读全且仍有效的世界规则，可供 11B 选择原条。"
  def replacement_targets(work, %RequestIR{supply: %{}} = request) do
    for obs <- Observation.usable_observations(request),
        obs.content["tool"] in ["read_world_rules", "read_archive"],
        facts = List.wrap(obs.content["facts"]),
        %{"ref" => ref, "data" => %{"type" => "WORLD_RULE"}} <- facts,
        {:ok, version, refs} <- [ArchiveReadBasis.asset_refs(request, obs, ref)],
        basis = %{
          "kind" => "rules",
          "ref" => ref,
          "version" => version,
          "observation_refs" => refs
        },
        {:ok, old} <- [CreativeMaterialRepo.world_rule_target(work, basis)] do
      {ref, %{old: old, basis: basis}}
    end
    |> Enum.uniq_by(&elem(&1, 0))
    |> Map.new()
  end

  def replacement_targets(_, _), do: %{}

  @doc "回执说明已交稿与原条、底稿关系，不把交稿当作规则生效。"
  def receipt_text(payload, title) do
    intent =
      cond do
        is_map(payload["revision_of"]) ->
          "沿未采用世界规则稿 #{payload["revision_of"]["artifact_ref"]} 修订，尚未写入作品"

        is_map(payload["replacement"]) ->
          "对《#{title}》原条的完整替换稿，尚未写入作品"

        true ->
          "新增世界规则稿，尚未写入作品"
      end

    "「#{title}」#{intent}。已交稿，未登记确认题；交稿不会使规则生效，也不会改动原章、已有规则或人物认知。实际依据和旧值按 read_delivery 回读。"
  end

  defp draft_bases(%RequestIR{supply: %{}} = request, keep?) do
    request
    |> DeliveryRead.complete_structured_bases("world_setting")
    |> Enum.filter(fn {_version, base} -> keep?.(base.original) end)
    |> Map.new()
  end

  defp draft_bases(_, _), do: %{}

  @doc "按本次真实依据准备世界规则交付 payload；不写入作品。"
  def prepare(@new, args, materials, context) do
    with true <- Map.keys(args) -- ~w(title content tags base_delivery_ref proposal_note) == [],
         content when is_binary(content) <- args["content"],
         true <- String.trim(content) != "",
         {:ok, title} <- optional_text(args["title"]),
         {:ok, tags} <- optional_tags(args["tags"]),
         {:ok, note} <- optional_note(args),
         {:ok, base} <- new_base(args, context) do
      result =
        if is_nil(base) do
          payload =
            %{"content" => content, "category" => "world_rule", "material_basis" => materials}

          payload = if title, do: Map.put(payload, "title", title), else: payload
          payload = if tags, do: Map.put(payload, "tags", tags), else: payload
          {:ok, payload}
        else
          draft_payload(content, title, tags, base, materials, context.work_id, true)
        end

      attach_note(result, note)
    else
      {:error, code, message} -> {:error, code, message}
      _ -> {:error, :invalid_world_rule_proposal, "本次未交稿。请按当前工具给出的字段提交完整条文。"}
    end
  end

  def prepare(@replacement, args, materials, context) do
    with true <-
           Map.keys(args) -- ~w(replacement content base_delivery_ref proposal_note) == [],
         replacement when is_binary(replacement) <- args["replacement"],
         content when is_binary(content) <- args["content"],
         true <- String.trim(content) != "",
         {:ok, note} <- optional_note(args) do
      targets = replacement_targets(context.work_id, context.actual_request)

      result =
        case targets[replacement] do
          nil ->
            {:error, :setting_revision_source_required, "本次没有交付替换稿。请重新读齐同一条有效规则，再选可替换目标，不要改用新增。"}

          %{old: old, basis: basis} ->
            cond do
              content == old.content ->
                {:error, :setting_revision_unchanged, "新内容与原条文相同，没有新变更，不必重交。"}

              true ->
                case replacement_base(args, context, replacement) do
                  {:ok, nil} ->
                    payload = %{
                      "title" => old.summary,
                      "content" => content,
                      "category" => "world_rule",
                      "tags" => old.tags || [],
                      "replacement" => %{
                        "basis" => basis,
                        "before" => old.content,
                        "version" => old.version
                      },
                      "material_basis" => materials
                    }

                    {:ok, payload}

                  {:ok, base} ->
                    draft_payload(
                      content,
                      old.summary,
                      old.tags || [],
                      base,
                      materials,
                      context.work_id,
                      false
                    )

                  {:error, code, message} ->
                    {:error, code, message}
                end
            end
        end

      attach_note(result, note)
    else
      _ ->
        {:error, :invalid_world_rule_proposal, "本次未交稿。请按当前工具给出的字段提交原条引用和完整新条文。"}
    end
  end

  defp optional_note(%{"proposal_note" => note}) when is_binary(note) do
    if String.trim(note) == "",
      do: {:error, :invalid_world_rule_proposal, "稿外说明需有实际内容。"},
      else: {:ok, note}
  end

  defp optional_note(%{"proposal_note" => _}),
    do: {:error, :invalid_world_rule_proposal, "稿外说明需为文字。"}

  defp optional_note(_), do: {:ok, nil}

  defp attach_note({:ok, payload}, note) when is_binary(note),
    do: {:ok, Map.put(payload, "proposal_note", note)}

  defp attach_note(result, _), do: result

  defp optional_text(nil), do: {:ok, nil}

  defp optional_text(text) when is_binary(text) do
    trimmed = String.trim(text)
    if trimmed == "", do: {:error, :invalid_world_rule_proposal, "标题需有内容。"}, else: {:ok, trimmed}
  end

  defp optional_text(_), do: {:error, :invalid_world_rule_proposal, "标题需为文字。"}

  defp optional_tags(nil), do: {:ok, nil}

  defp optional_tags(tags) when is_list(tags) do
    valid =
      Enum.all?(tags, &(is_binary(&1) and String.trim(&1) != "")) and Enum.uniq(tags) == tags

    cond do
      not valid -> {:error, :invalid_world_rule_proposal, "标签需为不重复的非空文字。"}
      tags == [] -> {:ok, nil}
      true -> {:ok, tags}
    end
  end

  defp optional_tags(_), do: {:error, :invalid_world_rule_proposal, "标签需为文字数组。"}

  defp new_base(%{"base_delivery_ref" => ref}, context) when is_binary(ref) do
    bases =
      draft_bases(
        context.actual_request,
        &match?({:new, "world_rule", _}, CandidateVersion.rule_intent(&1))
      )

    case bases[ref] do
      nil -> {:error, :world_rule_revision_base_unavailable, "未能沿稿修订。请读回作者指定的实际版本，不要自行换成最近一稿。"}
      base -> {:ok, base}
    end
  end

  defp new_base(%{"base_delivery_ref" => _}, _),
    do: {:error, :invalid_world_rule_proposal, "底稿引用需为文字。"}

  defp new_base(_, _), do: {:ok, nil}

  defp replacement_base(%{"base_delivery_ref" => ref}, context, target_ref)
       when is_binary(ref) do
    bases =
      draft_bases(
        context.actual_request,
        &match?({:replace, _}, CandidateVersion.rule_intent(&1))
      )

    case bases[ref] do
      nil ->
        {:error, :world_rule_revision_base_unavailable, "未能沿稿修订。请读回作者指定的实际版本，不要自行换成最近一稿。"}

      %{original: original} = base ->
        if get_in(original, ["payload", "replacement", "basis", "ref"]) == target_ref do
          {:ok, base}
        else
          {:error, :world_rule_revision_base_unavailable, "未能沿稿修订。请读回作者指定的实际版本，不要自行换成最近一稿。"}
        end
    end
  end

  defp replacement_base(%{"base_delivery_ref" => _}, _, _),
    do: {:error, :invalid_world_rule_proposal, "底稿引用需为文字。"}

  defp replacement_base(_, _, _), do: {:ok, nil}

  defp draft_payload(content, title, tags, base, materials, work, new_rule?) do
    original = base.original
    selected = base.selected
    choice = base.choice
    selected_payload = selected["payload"] || %{}

    cond do
      content == selected_payload["content"] ->
        {:error, :setting_revision_unchanged, "新内容与指定稿件相同，没有新变更，不必重交。"}

      new_rule? and not match?({:new, "world_rule", _}, CandidateVersion.rule_intent(original)) ->
        {:error, :world_rule_revision_base_unavailable, "未能沿稿修订。请读回作者指定的实际版本，不要自行换成最近一稿。"}

      true ->
        previous = selected_payload["material_basis"] || []

        inherited =
          CreativeMaterialBasis.revision(
            previous,
            original["source_session_id"],
            materials,
            WorkDecisionRepo.withdrawn_dependencies(work, selected_payload)
          )

        case CreativeMaterialRepo.verify(work, inherited) do
          :ok ->
            root =
              if new_rule?,
                do:
                  get_in(original["payload"], ["revision_of", "creation_intent_ref"]) ||
                    CandidateVersion.reference(original["artifact_id"])

            revision = %{
              "artifact_ref" => "artifact:" <> original["artifact_id"],
              "original_hash" =>
                CandidateVersion.structured_hash(
                  original["artifact_id"],
                  original["payload"],
                  %{"kind" => "original"},
                  nil
                ),
              "base_hash" => choice.hash,
              "edit_source" => choice.source,
              "source_session_id" => original["source_session_id"],
              "source_turn_ref" => original["source_turn_ref"],
              "source_tool_result_ref" => original["source_tool_result_ref"],
              "observation_refs" => base.observation_refs
            }

            revision = if root, do: Map.put(revision, "creation_intent_ref", root), else: revision

            payload =
              %{
                "title" => title || selected_payload["title"],
                "content" => content,
                "category" => "world_rule",
                "tags" => tags || selected_payload["tags"] || [],
                "material_basis" => inherited,
                "revision_of" => revision
              }
              |> Map.reject(fn {_, value} -> is_nil(value) end)

            payload =
              if new_rule? do
                payload
              else
                Map.put(
                  payload,
                  "replacement",
                  Map.take(selected_payload["replacement"], ~w(basis before version))
                )
              end

            {:ok, payload}

          {:error, _} ->
            {:error, :creative_material_stale,
             CreativeMaterialBasis.error_message(:creative_material_stale)}
        end
    end
  end
end
