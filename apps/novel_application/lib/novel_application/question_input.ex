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

  # 历史交付记录不是当前待决定的证明。排除已决项。实际执行还会按原件复核版本和动作。
  def supply(request, receipts, resolved, can_wait) do
    from_receipts = for r <- receipts, r.artifact_ref not in resolved, do: r.artifact_ref

    from_reads =
      for %{content: %{"tool" => "read_archive", "facet" => facet, "facts" => facts}} <-
            RequestIR.Observation.usable_observations(request),
          facet in ["pending", "later"],
          is_list(facts),
          fact <- facts,
          "artifact:" <> _ = ref <- materials(facet, fact),
          ref not in resolved,
          do: ref

    spec(Enum.uniq(from_receipts ++ from_reads), can_wait)
  end

  defp materials("pending", %{
         "ref" => ref,
         "data" => %{"source_session_id" => _, "source_turn_ref" => _}
       }),
       do: [ref]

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
          %{"candidate_effect" => %{"artifact_ref" => ref}} -> ref in refs
          _ -> true
        end)
    else
      _ -> false
    end
  end

  def allowed?(_, _), do: false

  def spec(refs, can_wait) do
    candidate_help =
      if refs == [],
        do: "需对待定稿件发题时先查 pending 或取得本次交付回执。",
        else:
          "同组新人物逐人确认入档用一次 ask_and_wait，confirm_separately=true，material_refs 按序列全组，省略 replies。其他稿件用 material_refs 附稿。要让作者点选或手写答复即正式采用或舍弃，须在 replies 中为相应稿件提供 candidate_effect。仅附稿可以讨论，不能承诺直接生效。单份可编辑正文给出 accept 即可，应用提供确认、修改后确认、舍弃和继续讨论。"

    properties = %{
      "mode" => %{
        "type" => "string",
        "enum" => [@register, @immediate],
        "description" =>
          "register 只登记本题。需要一起准备的多道独立题逐题用 register，全部登记后再统一等待。ask_and_wait 立即展示并等待本题，适用于单题或后题依赖本题答复。"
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
      "replies" => replies_schema(refs)
    }

    properties =
      if refs == [],
        do: properties,
        else:
          properties
          |> Map.put("confirm_separately", %{
            "type" => "boolean",
            "description" => "本次已交付的多名新人物逐人确认、确认即入档。互斥选稿、试读、一般提问均省略。"
          })
          |> Map.put("material_refs", %{
            "type" => "array",
            "items" => %{"type" => "string", "enum" => refs},
            "uniqueItems" => true,
            "minItems" => 1,
            "description" => "附上需要作者阅读或决定的待定稿件。只引用原件不提供采用或舍弃操作。"
          })

    schema = %{
      "type" => "object",
      "properties" => properties,
      "required" => ~w(mode delivery question),
      "additionalProperties" => false
    }

    %{
      name: @name,
      schema_version: "ask_author/v8",
      description:
        "作者要求你问，或确实需要作者做决定时使用。普通讨论直接回应，受托创作的细节自行拟定。可以只问问题，不预设选项。重提原事项带已读 later_ref。" <>
          mode_help(can_wait) <> candidate_help,
      input_schema: wait_schema(schema, can_wait)
    }
  end

  defp mode_help(false), do: "已在等答。能按作者补充直接修改时，继续改稿。只在确有新决定时登记独立问题。"

  defp mode_help(true),
    do:
      "多题用 register 先备齐，收到真实回执后用 wait_for_author 指定顺序。单题立即等答用 ask_and_wait 并填 after_answer。正文随稿请求确认用 propose_prose。"

  defp wait_schema(schema, false) do
    schema
    |> update_in(["properties"], &Map.delete(&1, "after_answer"))
    |> put_in(["properties", "mode"], %{"type" => "string", "enum" => [@register]})
  end

  defp wait_schema(schema, true) do
    Map.put(schema, "oneOf", [
      %{
        "properties" => %{"mode" => %{"enum" => [@register]}},
        "not" => %{"required" => ["after_answer"]}
      },
      %{
        "properties" => %{"mode" => %{"enum" => [@immediate]}},
        "required" => ["after_answer"]
      }
    ])
  end

  defp replies_schema(refs) do
    schema = %{
      "type" => "array",
      "description" => "每个 answer 单独拿出来都要直接回答题干。遵守作者要求的选项数，没有合适选项或重提选稿时省略。",
      "items" => %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ["answer"],
        "properties" => %{
          "answer" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "作者点选后实际提交的回答。只写题目所问的内容，不用写法的意义或后续动作代替。"
          },
          "effect" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "可选。用一句话解释这种写法的影响，不当作作者答复。"
          },
          "candidate_effect" => %{
            "type" => "object",
            "additionalProperties" => false,
            "required" => ["artifact_ref", "action_type"],
            "properties" => %{
              "artifact_ref" => %{"type" => "string", "enum" => refs},
              "action_type" => %{"enum" => ["accept", "discard"]}
            },
            "description" => "对本题展示的原稿提供采用或舍弃操作。点选和题内明确的自由答复都以此为限。试读、评价、改稿不填。应用核对可用操作并生成标签。"
          }
        }
      }
    }

    if refs == [],
      do: update_in(schema, ["items", "properties"], &Map.delete(&1, "candidate_effect")),
      else: schema
  end
end
