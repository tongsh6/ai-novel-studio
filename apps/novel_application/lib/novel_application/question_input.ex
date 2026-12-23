defmodule NovelApplication.QuestionInput do
  @moduledoc "普通提问的原生参数。只从当前请求投影附件候选，不读取作品或执行裁决。"
  alias NovelApplication.QuestionWait
  alias NovelCommon.RequestIR
  @name "ask_author"
  @preview "preview"
  @limits ["unchanged", @preview]
  @register "register"
  @immediate "ask_and_wait"

  # 模型可把当前目标收窄到试读，不能替作者开启新的写入权限。
  def delivery_help do
    "delivery 决定答复的用途。作者要为作品定下方向、设定或今后沿用的写法，用 unchanged，暂不写正文也一样。交付未定稿也用 unchanged，只保留原权限。仅限当场讨论、比较或试读才用 preview，之后只能查阅和问答，答复不会记入作品取舍。"
  end

  defp delivery_schema,
    do: %{"type" => "string", "enum" => @limits, "description" => delivery_help()}

  def valid_delivery?(delivery), do: delivery in @limits

  def preview?(%{"delivery" => @preview}), do: true
  def preview?(_), do: false

  def valid_wait?(%{"mode" => @register} = args), do: not Map.has_key?(args, "after_answer")

  def valid_wait?(%{"mode" => @immediate, "after_answer" => mode}),
    do: QuestionWait.valid_mode?(mode)

  def valid_wait?(_), do: false

  # 创作交付的确认意图与领域数据分离。正文和其他交付使用同一条件。
  def confirmation_fields(can_confirm) do
    request = %{
      "type" => "boolean",
      "description" =>
        if(can_confirm,
          do: "false 只交稿供作者阅读或修改；true 随本稿产生统一确认题，填写 after_answer。不存在另行点击采纳的操作。",
          else: "当前不能新增等待，只交稿供读，填 false。"
        )
    }

    if can_confirm do
      %{"request_confirmation" => request, "after_answer" => QuestionWait.after_answer_schema()}
    else
      %{"request_confirmation" => Map.put(request, "enum", [false])}
    end
  end

  def confirmation_choices(can_confirm) do
    direct = %{
      "properties" => %{"request_confirmation" => %{"enum" => [false]}},
      "required" => ["request_confirmation"],
      "not" => %{"required" => ["after_answer"]}
    }

    confirm = %{
      "properties" => %{"request_confirmation" => %{"enum" => [true]}},
      "required" => ["request_confirmation", "after_answer"]
    }

    if can_confirm, do: [direct, confirm], else: [direct]
  end

  def with_confirmation(schema, can_confirm) do
    schema
    |> Map.update!("properties", &Map.merge(&1, confirmation_fields(can_confirm)))
    |> Map.update("required", ["request_confirmation"], &(&1 ++ ["request_confirmation"]))
    |> Map.put("oneOf", confirmation_choices(can_confirm))
  end

  def confirmation_intent(%{"request_confirmation" => false} = args)
      when not is_map_key(args, "after_answer"),
      do: {:ok, Map.delete(args, "request_confirmation"), nil}

  def confirmation_intent(%{"request_confirmation" => true, "after_answer" => mode} = args) do
    if QuestionWait.valid_mode?(mode),
      do: {:ok, Map.drop(args, ["request_confirmation", "after_answer"]), mode},
      else: {:error, :invalid_delivery_confirmation}
  end

  def confirmation_intent(_), do: {:error, :invalid_delivery_confirmation}

  # 历史交付记录不是当前待决定的证明。排除已决项。实际执行还会按原件复核版本和动作。
  def supply(request, receipts, resolved, can_wait) do
    from_receipts = for r <- receipts, r.artifact_ref not in resolved, do: r.artifact_ref

    from_reads =
      for %{content: %{"tool" => "read_archive", "facet" => facet, "facts" => facts}} <-
            RequestIR.Observation.usable_observations(request),
          facet == "later",
          is_list(facts),
          fact <- facts,
          "artifact:" <> _ = ref <- materials(facet, fact),
          ref not in resolved,
          do: ref

    from_originals =
      for %{
            content: %{
              "tool" => "read_delivery",
              "candidate_ref" => "artifact:" <> _ = ref,
              "decision_state" => "pending",
              "source_session_id" => session,
              "source_turn_ref" => turn
            }
          } <-
            RequestIR.Observation.usable_observations(request),
          is_binary(session) and is_binary(turn),
          ref not in resolved,
          do: ref

    spec(Enum.uniq(from_receipts ++ from_reads ++ from_originals), can_wait)
  end

  defp materials("later", %{"data" => %{"material_refs" => refs}}) when is_list(refs), do: refs
  defp materials(_, _), do: []

  def allowed?(args, %RequestIR{supply: %{}} = request) do
    with %{} = actual <- Enum.find(request.tools, &(RequestIR.Tools.name(&1) == @name)),
         %{} = fields <- RequestIR.Tools.input_schema(actual)["properties"] do
      refs = get_in(fields, ["material_refs", "items", "enum"]) || []
      selected = Map.get(args, "material_refs", [])

      Map.keys(args) -- Map.keys(fields) == [] and is_list(selected) and
        (not Map.has_key?(args, "material_refs") or selected != []) and
        Enum.all?(selected, &(&1 in refs)) and
        Enum.all?(List.wrap(args["replies"]), fn
          %{} = reply -> Map.keys(reply) -- ~w(answer effect) == []
          _ -> false
        end)
    else
      _ -> false
    end
  end

  def allowed?(_, _), do: false

  def spec(refs, can_wait) do
    candidate_help =
      cond do
        refs == [] ->
          "需要引用已交付稿件时先核对真实原件。"

        not can_wait ->
          "已有等待。本次只能登记尚需讨论的独立问题，不重新登记正式确认，不抢占当前问题。"

        true ->
          "确认已经交付的原稿时，ask_and_wait：独立事项用 confirmation_mode=each，按实际顺序逐项生效；只有明确需要从真正互斥的已交付写法中选一份才用 choose_one。两者都填 material_refs，省略 replies。已经随稿登记确认题时不重问。普通讨论可附原稿，不表示授权。"
      end

    properties = %{
      "mode" => %{
        "type" => "string",
        "enum" => [@register, @immediate],
        "description" =>
          "register 仅登记普通讨论问题，需要一起准备的普通问题逐题登记后再统一等待。正式确认已交付原稿，无论一份或多份，都用 ask_and_wait 和 confirmation_mode，不用 register。"
      },
      "delivery" => delivery_schema(),
      "after_answer" => QuestionWait.after_answer_schema(),
      "independent" => %{
        "type" => "boolean",
        "description" => "本组前面的题暂时跳过时，这题仍可独立回答就填 true。依赖前题答案填 false。"
      },
      "later_ref" => %{
        "type" => "string",
        "description" => "有稍后决定时，先读 read_archive 的 later。重提原问题填其 ref，独立新问题填 new。"
      },
      "question" => %{
        "type" => "string",
        "description" => "直接问作者要决定的那件事。重提时交代为什么现在需要选。各选项的影响写在各自的 effect 里。"
      },
      "replies" => replies_schema()
    }

    properties =
      if refs == [],
        do: properties,
        else:
          properties
          |> Map.put("confirmation_mode", %{
            "type" => "string",
            "enum" => ["each", "choose_one"],
            "description" => "each 逐份独立决定；choose_one 仅比较两份以上互斥原稿，选择其中一份，不自动舍弃其余稿件。普通讨论或试读省略。"
          })
          |> Map.put("material_refs", %{
            "type" => "array",
            "items" => %{"type" => "string", "enum" => refs},
            "uniqueItems" => true,
            "minItems" => 1,
            "description" => "实际已交付原件的引用。带 confirmation_mode 时应用据此生成正式确认选项；普通讨论只附原件，不提供采用或舍弃操作。"
          })

    schema = %{
      "type" => "object",
      "properties" => properties,
      "required" => ~w(mode delivery question),
      "additionalProperties" => false
    }

    %{
      name: @name,
      schema_version: "ask_author/v10",
      description:
        "确需作者决定时提问。正式确认既有原稿与普通讨论是两种契约：正式确认必须选 confirmation_mode，应用生成实际写入选项；普通讨论可以只问题目，不预设选项。重提原事项带已读 later_ref。" <>
          mode_help(can_wait) <> candidate_help,
      input_schema: wait_schema(schema, can_wait)
    }
  end

  defp mode_help(false), do: "已在等答。能按作者补充直接修改时，继续改稿。只在确有新决定时登记独立问题。"

  defp mode_help(true),
    do:
      "多道普通讨论问题用 register 先备齐，再用 wait_for_author。正式确认原稿不走这条路径，需 ask_and_wait + confirmation_mode（本次已经交付）或 request_confirmation（随新稿发题）。"

  defp wait_schema(schema, false) do
    schema
    |> update_in(["properties"], &Map.drop(&1, ["after_answer", "confirmation_mode"]))
    |> put_in(["properties", "mode"], %{"type" => "string", "enum" => [@register]})
  end

  defp wait_schema(schema, true) do
    normal = [
      %{
        "properties" => %{"mode" => %{"enum" => [@register]}},
        "not" => %{
          "anyOf" => [%{"required" => ["after_answer"]}, %{"required" => ["confirmation_mode"]}]
        }
      },
      %{
        "properties" => %{"mode" => %{"enum" => [@immediate]}},
        "required" => ["after_answer"],
        "not" => %{"required" => ["confirmation_mode"]}
      }
    ]

    confirmation = %{
      "properties" => %{
        "mode" => %{"enum" => [@immediate]},
        "delivery" => %{"enum" => ["unchanged"]},
        "replies" => %{"maxItems" => 0}
      },
      "required" => ["confirmation_mode", "material_refs", "after_answer"]
    }

    choices =
      if Map.has_key?(schema["properties"], "confirmation_mode"),
        do:
          normal ++
            [
              put_in(confirmation, ["properties", "confirmation_mode"], %{"enum" => ["each"]}),
              confirmation
              |> put_in(["properties", "confirmation_mode"], %{"enum" => ["choose_one"]})
              |> put_in(["properties", "material_refs"], %{"minItems" => 2})
            ],
        else: normal

    Map.put(schema, "oneOf", choices)
  end

  defp replies_schema do
    %{
      "type" => "array",
      "description" => "每个 answer 单独拿出来都要直接回答题干。普通问答不赋予原稿写入权限。",
      "items" => %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ["answer"],
        "properties" => %{
          "answer" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "作者点选后实际提交的回答。只写题目所问的内容。"
          },
          "effect" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "可选。用一句话解释这种写法的影响，不当作作者答复。"
          }
        }
      }
    }
  end
end
