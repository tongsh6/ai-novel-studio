defmodule NovelApplication.WritingRuleProposal do
  @moduledoc "新增全书风格规则稿与创作约束稿的声明、供给和执行准备；沿用统一交付、确认与采用。"
  alias NovelApplication.{CreativeMaterialBasis, DeliveryRead, QuestionInput}
  alias NovelCommon.RequestIR
  alias NovelDomain.CandidateVersion
  alias NovelPersistence.{CreativeMaterialRepo, WorkDecisionRepo}

  @style "propose_style_rule"
  @constraint "propose_writing_constraint"

  @shared_operation "先核已有要求和作者原话。已说定的持续要求沿作者取舍处理，除非另要规则稿，不重复提案。引用正文先读原章。作者要求逐字登记规则时走原文登记。沿稿先核指定版本，保留作者手改。每稿一条，不重复交付，不用新增代替修改或撤下。两项可分别决定时才分稿，作者要求一起决定时不拆开采用。"

  @shared_result "delivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。"

  def names, do: [@style, @constraint]

  def category(@style), do: "style_rule"
  def category(@constraint), do: "constraint"

  def spec(name, can_confirm) when name in [@style, @constraint] do
    %{
      name: name,
      schema_version: name <> "/v1",
      description: description(name),
      input_schema:
        %{
          "type" => "object",
          "properties" => Map.merge(fields(name), shared_fields()),
          "required" => ["content", "used_materials"],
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

  defp description(@style) do
    Enum.join(
      [
        "给作者一份可以单独审阅的全书表达规则稿，说明本书在什么情况下采用怎样的写法。",
        "需要为本书拟一条持续适用的叙述、视角、语言、节奏或对白写法时使用。只改本稿、试一种写法、参考样本或调整整体文风摘要时不用。若要拟定情节取舍或解决冲突的限制，用创作约束稿。",
        "写清适用情境、希望保留的表达、要避免的写法和已知例外。保留“尽量”“只在”等分寸。不要把一次润色、反复出现的写法或对一稿的认可推成长期偏好，也不要把“克制些”擅自改成字数或比例。\n" <>
          @shared_operation,
        "核对交付的是一条表达规则稿。交稿不改变作品概况、正式规则或正文，也不把样本中的人物、事实和其他写法带进本书。\n" <>
          @shared_result
      ],
      "\n\n"
    )
  end

  defp description(@constraint) do
    Enum.join(
      [
        "给作者一份可以单独审阅的全书创作约束稿，说明情节构思、内容取舍或冲突解决方式应守的边界。",
        "需要为本书拟一条持续适用的内容限制时使用。只限制怎么讲述，用风格规则稿。只讨论、试写或修改本稿时不用。世界里什么能发生、人物知道什么、这一章先不揭开什么，各按相应设定、经历或当前要求处理。",
        "写清限制的是哪类内容、做法或结果，保留适用条件、允许的做法和已知例外。例如禁止靠失忆解围，仍可允许人物失忆。不要把一次纠偏扩大为全书禁令，也不要借约束替作者决定谜底或结局。\n" <>
          @shared_operation,
        "核对交付的是一条创作约束稿。交稿不改变世界规律、人物经历、揭示安排或已写正文，也不说明已经查完所有受影响的章节。\n" <>
          @shared_result
      ],
      "\n\n"
    )
  end

  defp fields(@style) do
    %{
      "title" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "用短标题说明这条要求管什么。"
      },
      "content" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "写成可独立阅读的全书表达要求，保留条件和例外。说明与备选留在稿外。"
      },
      "tags" => tags_field()
    }
  end

  defp fields(@constraint) do
    %{
      "title" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "用短标题说明这条要求管什么。"
      },
      "content" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "写成可独立阅读的全书创作边界。明确限制到哪一步，不扩大原意，拟稿理由与备选留在稿外。"
      },
      "tags" => tags_field()
    }
  end

  defp tags_field do
    %{
      "type" => "array",
      "items" => %{"type" => "string", "minLength" => 1},
      "uniqueItems" => true,
      "description" => "只填有助于查找的词。标签不能代替条文中的范围或例外。"
    }
  end

  defp shared_fields do
    %{
      "used_materials" => CreativeMaterialBasis.selection_schema(),
      "proposal_note" => %{
        "type" => "string",
        "minLength" => 1,
        "description" => "简述依据、建议、例外或影响，说明不随规则入书。"
      }
    }
  end

  @doc "按本次真实已读写作要求与完整未采用资料稿版本供给动态选项。"
  def supply(%{name: name} = spec, request) do
    cat = category(name)

    bases =
      draft_bases(request, fn original ->
        match?({:new, ^cat, _}, CandidateVersion.rule_intent(original))
      end)

    if map_size(bases) == 0, do: [spec], else: [put_draft_options(spec, bases)]
  end

  def supply(_, _), do: []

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
        "选作者指定的同类未采用稿。仅参考时不填，不能用它替换正式条目。可选版本（数据）" <>
          Jason.encode!(labels)
    }

    branches =
      [%{"not" => %{"required" => ["base_delivery_ref"]}}] ++
        for {version, _base} <- bases do
          %{
            "required" => ["base_delivery_ref"],
            "properties" => %{"base_delivery_ref" => %{"enum" => [version]}}
          }
        end

    spec
    |> put_in([:input_schema, "properties", "base_delivery_ref"], field)
    |> put_in([:input_schema, "anyOf"], branches)
  end

  defp draft_bases(%RequestIR{supply: %{}} = request, keep?) do
    request
    |> DeliveryRead.complete_structured_bases("world_setting")
    |> Enum.filter(fn {_version, base} -> keep?.(base.original) end)
    |> Map.new()
  end

  defp draft_bases(_, _), do: %{}

  @doc "回执说明已交稿与底稿关系，不把交稿当作要求生效。"
  def receipt_text(payload, title) do
    kind = if payload["category"] == "constraint", do: "创作约束稿", else: "风格规则稿"

    intent =
      if is_map(payload["revision_of"]),
        do: "沿未采用#{kind} #{payload["revision_of"]["artifact_ref"]} 修订，尚未写入作品",
        else: "新增#{kind}，尚未写入作品"

    "「#{title}」#{intent}。已交稿，未登记确认题；交稿不改变作品概况、正式规则或正文。实际依据和旧值按 read_delivery 回读。"
  end

  @doc "按本次真实依据准备写作要求交付 payload；不写入作品。"
  def prepare(name, args, materials, context) when name in [@style, @constraint] do
    with true <- Map.keys(args) -- ~w(title content tags base_delivery_ref proposal_note) == [],
         content when is_binary(content) <- args["content"],
         true <- String.trim(content) != "",
         {:ok, title} <- optional_text(args["title"]),
         {:ok, tags} <- optional_tags(args["tags"]),
         {:ok, note} <- optional_note(args),
         {:ok, base} <- base(args, context, category(name)) do
      result =
        if is_nil(base) do
          payload = %{
            "content" => content,
            "category" => category(name),
            "material_basis" => materials
          }

          payload = if title, do: Map.put(payload, "title", title), else: payload
          payload = if tags, do: Map.put(payload, "tags", tags), else: payload
          {:ok, payload}
        else
          draft_payload(content, title, tags, base, materials, context.work_id, category(name))
        end

      attach_note(result, note)
    else
      {:error, code, message} -> {:error, code, message}
      _ -> {:error, :invalid_writing_rule_proposal, "本次未交稿。请按当前工具给出的字段提交完整要求。"}
    end
  end

  defp base(%{"base_delivery_ref" => ref}, context, category) when is_binary(ref) do
    bases =
      draft_bases(
        context.actual_request,
        &match?({:new, ^category, _}, CandidateVersion.rule_intent(&1))
      )

    case bases[ref] do
      nil ->
        {:error, :writing_rule_revision_base_unavailable, "未能沿稿修订。先回读指定原件和手改版本，不要改用最近一稿。"}

      base ->
        {:ok, base}
    end
  end

  defp base(%{"base_delivery_ref" => _}, _context, _category),
    do: {:error, :invalid_writing_rule_proposal, "底稿引用需为文字。"}

  defp base(_, _context, _category), do: {:ok, nil}

  defp draft_payload(content, title, tags, base, materials, work, category) do
    original = base.original
    selected = base.selected
    choice = base.choice
    selected_payload = selected["payload"] || %{}

    cond do
      content == selected_payload["content"] ->
        {:error, :setting_revision_unchanged, "新内容与指定稿件相同，没有新变更，不必重交。"}

      not match?({:new, ^category, _}, CandidateVersion.rule_intent(original)) ->
        {:error, :writing_rule_revision_base_unavailable, "未能沿稿修订。先回读指定原件和手改版本，不要改用最近一稿。"}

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
              "observation_refs" => base.observation_refs,
              "creation_intent_ref" => root
            }

            payload =
              %{
                "title" => title || selected_payload["title"],
                "content" => content,
                "category" => category,
                "tags" => tags || selected_payload["tags"] || [],
                "material_basis" => inherited,
                "revision_of" => revision
              }
              |> Map.reject(fn {_, value} -> is_nil(value) end)

            {:ok, payload}

          {:error, _} ->
            {:error, :creative_material_stale,
             CreativeMaterialBasis.error_message(:creative_material_stale)}
        end
    end
  end

  defp optional_note(%{"proposal_note" => note}) when is_binary(note) do
    if String.trim(note) == "",
      do: {:error, :invalid_writing_rule_proposal, "稿外说明需有实际内容。"},
      else: {:ok, note}
  end

  defp optional_note(%{"proposal_note" => _}),
    do: {:error, :invalid_writing_rule_proposal, "稿外说明需为文字。"}

  defp optional_note(_), do: {:ok, nil}

  defp attach_note({:ok, payload}, note) when is_binary(note),
    do: {:ok, Map.put(payload, "proposal_note", note)}

  defp attach_note(result, _), do: result

  defp optional_text(nil), do: {:ok, nil}

  defp optional_text(text) when is_binary(text) do
    trimmed = String.trim(text)

    if trimmed == "",
      do: {:error, :invalid_writing_rule_proposal, "标题需有内容。"},
      else: {:ok, trimmed}
  end

  defp optional_text(_), do: {:error, :invalid_writing_rule_proposal, "标题需为文字。"}

  defp optional_tags(nil), do: {:ok, nil}

  defp optional_tags(tags) when is_list(tags) do
    valid =
      Enum.all?(tags, &(is_binary(&1) and String.trim(&1) != "")) and Enum.uniq(tags) == tags

    cond do
      not valid -> {:error, :invalid_writing_rule_proposal, "标签需为不重复的非空文字。"}
      tags == [] -> {:ok, nil}
      true -> {:ok, tags}
    end
  end

  defp optional_tags(_), do: {:error, :invalid_writing_rule_proposal, "标签需为文字数组。"}
end
