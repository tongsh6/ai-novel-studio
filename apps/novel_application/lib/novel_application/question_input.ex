defmodule NovelApplication.QuestionInput do
  @moduledoc "普通创作提问的声明与供给。只从当前请求投影实际可用的分支、附件与问答引用，不读取作品或执行裁决。"
  alias NovelApplication.{AuthorDecisionRead, QuestionWait, WorkArchiveService}
  alias NovelCommon.RequestIR

  @name "ask_author"
  @register "register"
  @wait "wait"
  @new "new"

  @summary [
    "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。",
    "作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。",
    "一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。",
    "先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。"
  ]

  def tool, do: @name

  # 单题立即等答（不填 mode）、备题（mode=register）、等已备题（mode=wait）、换题（replace_question_ref）。
  def valid_wait?(%{"mode" => @register} = args), do: not Map.has_key?(args, "after_answer")
  def valid_wait?(%{"mode" => _}), do: false
  def valid_wait?(%{"after_answer" => mode}), do: QuestionWait.valid_mode?(mode)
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
  def supply(request, receipts, resolved, spec, manuscript \\ %{}) do
    fields = RequestIR.Tools.input_schema(spec)["properties"] || %{}
    can_wait = Map.has_key?(fields, "after_answer")
    wait_refs = if can_wait, do: declarable_wait_refs(fields, request), else: []
    replace_refs = get_in(fields, ["replace_question_ref", "enum"]) || []
    questions = Map.get(manuscript, :questions, [])

    from_receipts = for r <- receipts, r.artifact_ref not in resolved, do: r.artifact_ref

    from_reads =
      for observation <- RequestIR.Observation.usable_observations(request),
          fact <- AuthorDecisionRead.facts(observation, "later"),
          "artifact:" <> _ = ref <- materials("later", fact),
          ref not in resolved,
          do: ref

    from_originals =
      for %{
            content: %{
              "tool" => "read_delivery",
              "artifact_ref" => "artifact:" <> _ = ref,
              "decision_state" => "pending",
              "source_session_id" => session,
              "source_turn_ref" => turn
            }
          } <-
            RequestIR.Observation.usable_observations(request),
          is_binary(session) and is_binary(turn),
          ref not in resolved,
          do: ref

    {later, later_details} = later(request)

    built =
      spec(
        Enum.uniq(from_receipts ++ from_reads ++ from_originals),
        not can_wait,
        %{
          wait_items: label_items(wait_refs, questions),
          wait_optional:
            wait_refs != [] and wait_refs == Enum.map(questions, & &1["question_ref"]) and
              Map.get(manuscript, :saved_answers, []) == [],
          prerequisite: Enum.any?(questions, &Map.has_key?(&1, "later_ref")),
          replace_items: label_items(replace_refs, questions),
          later: later,
          later_details: later_details,
          preview: Map.get(manuscript, :preview_only, false)
        }
      )

    List.wrap(built)
  end

  defp declarable_wait_refs(fields, request) do
    refs = get_in(fields, ["question_refs", "items", "enum"]) || []
    if refs != [] and refs -- QuestionWait.registered_refs(request) == [], do: refs, else: []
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

  @doc "按当前状态给主 Agent 的 ask_author 声明。等待与换题的候选引用由状态给出。"
  def spec_for(refs, state, open_refs) do
    can_wait = is_nil(Map.get(state, :waiting))
    questions = Map.get(state, :open_questions, [])

    spec(refs, not can_wait, %{
      wait_items: if(can_wait, do: label_items(open_refs, questions), else: []),
      wait_optional:
        can_wait and open_refs != [] and
          open_refs == Enum.map(questions, & &1["question_ref"]) and
          Map.get(state, :saved_answers, []) == [],
      prerequisite: Enum.any?(questions, &Map.has_key?(&1, "later_ref")),
      replace_items:
        for(
          q <- replaceable(state),
          do: %{"value" => q["question_ref"], "label" => q["question"]}
        ),
      later: :none,
      preview: Map.get(state, :preview_only, false)
    })
  end

  def spec(refs, can_wait), do: spec(refs, not can_wait, %{})

  def spec(refs, waiting, opts) do
    can_wait = not waiting
    wait_items = Map.get(opts, :wait_items, [])
    replace_items = Map.get(opts, :replace_items, [])
    later = Map.get(opts, :later, :none)
    later_details = Map.get(opts, :later_details, %{timing: false, bound: false})
    later_items = if match?({:options, _}, later), do: elem(later, 1), else: []
    later_ready = later == :none or later_items != []

    ctx = %{
      refs: refs,
      can_wait: can_wait,
      waiting: waiting,
      wait_items: wait_items,
      replace_items: replace_items,
      later: if(match?({:options, _}, later), do: :options, else: later),
      later_items: later_items,
      later_timing: Map.get(later_details, :timing, false),
      later_bound: Map.get(later_details, :bound, false),
      wait_optional: Map.get(opts, :wait_optional, false),
      prerequisite: Map.get(opts, :prerequisite, false),
      preview: Map.get(opts, :preview, false),
      immediate: can_wait and wait_items == [] and later_ready,
      register: later_ready,
      wait: can_wait and wait_items != [],
      replace: replace_items != []
    }

    if not (ctx.immediate or ctx.register or ctx.wait or ctx.replace) do
      nil
    else
      %{
        name: @name,
        schema_version: "ask_author/v13",
        description: description(ctx),
        input_schema: input_schema(ctx)
      }
    end
  end

  defp label_items(refs, questions) do
    index = Map.new(questions, &{&1["question_ref"], &1})

    for ref <- refs do
      label =
        case index[ref] do
          %{"question" => text} when is_binary(text) -> text
          _ -> ref
        end

      %{"value" => ref, "label" => label}
    end
  end

  # 只列本次实际读到的暂缓来源与可独立的新题。未读时不给新题分支。
  defp later(%RequestIR{run: %{work_id: work}} = request) when is_binary(work) do
    entries = WorkArchiveService.later_entries(work)

    if entries == [] do
      {:none, %{timing: false, bound: false}}
    else
      observations = RequestIR.Observation.usable_observations(request)

      read =
        Enum.filter(entries, fn entry ->
          Enum.any?(observations, &AuthorDecisionRead.supplies_later?(&1, entry))
        end)

      newest =
        if AuthorDecisionRead.complete_later?(work, request),
          do: [%{"value" => @new, "label" => "与原事项无关的新问题"}],
          else: []

      items = newest ++ Enum.map(read, &%{"value" => &1["ref"], "label" => later_label(&1)})

      if items == [] do
        {:unread, %{timing: false, bound: false}}
      else
        details = %{
          timing: Enum.any?(read, &is_binary(get_in(&1, ["data", "timing"]))),
          bound:
            Enum.any?(read, fn entry ->
              data = entry["data"]
              is_list(data["material_refs"]) or is_list(data["options"])
            end)
        }

        {{:options, items}, details}
      end
    end
  end

  defp later(_), do: {:none, %{timing: false, bound: false}}

  defp later_label(entry) do
    statement = get_in(entry, ["data", "statement"]) || entry["ref"]

    case get_in(entry, ["data", "timing"]) do
      timing when is_binary(timing) -> statement <> " · " <> timing
      _ -> statement
    end
  end

  defp input_schema(ctx) do
    creating = ctx.immediate or ctx.register or ctx.replace

    modes =
      for {active, mode} <- [{ctx.register, @register}, {ctx.wait, @wait}], active, do: mode

    later_ref? = ctx.later_items != []
    omit_optional = ctx.wait_optional and not ctx.prerequisite

    properties =
      %{}
      |> put_if(creating, "question", question_schema())
      |> put_if(creating, "replies", replies_schema())
      |> put_if(ctx.immediate or ctx.wait, "after_answer", after_answer_schema())
      |> put_if(modes != [], "mode", mode_schema(modes))
      |> put_if(ctx.register, "independent", independent_schema(ctx.waiting))
      |> put_if(later_ref?, "later_ref", later_schema(ctx.later_items))
      |> put_if(ctx.wait, "question_refs", question_refs_schema(ctx.wait_items, omit_optional))
      |> put_if(ctx.replace, "replace_question_ref", replace_schema(ctx.replace_items))
      |> put_if(ctx.refs != [], "material_refs", material_refs_schema(ctx.refs))

    branches =
      List.flatten([
        if(ctx.register, do: [register_branch(ctx.waiting, later_ref?)], else: []),
        if(ctx.immediate, do: [immediate_branch(later_ref?)], else: []),
        if(ctx.wait, do: [wait_branch(omit_optional)], else: []),
        if(ctx.replace, do: [replace_branch()], else: [])
      ])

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

  defp put_if(map, true, key, value), do: Map.put(map, key, value)
  defp put_if(map, _, _, _), do: map

  defp question_schema do
    %{
      "type" => "string",
      "minLength" => 1,
      "description" => "直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"
    }
  end

  defp after_answer_schema do
    %{
      "type" => "string",
      "enum" => ["continue", "finish"],
      "description" => "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
    }
  end

  defp mode_schema(modes) do
    %{
      "type" => "string",
      "enum" => modes,
      "description" => Enum.map_join(modes, "", &mode_text/1)
    }
  end

  defp mode_text(@register), do: "register 只登记本题，不等答，不填 after_answer。"
  defp mode_text(@wait), do: "wait 只等已经核齐的普通题，填写 after_answer。"

  defp independent_schema(true) do
    %{
      "type" => "boolean",
      "enum" => [true],
      "description" => "这题须能不依赖当前答案独立回答，填 true。"
    }
  end

  defp independent_schema(_) do
    %{
      "type" => "boolean",
      "description" => "前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"
    }
  end

  defp later_schema(items) do
    values = Enum.map(items, & &1["value"])

    description =
      case values do
        [@new] ->
          "本次只可提出已确认与暂缓事项无关的新问题，填 new。"

        _ ->
          lead =
            if @new in values,
              do: "新问题填 new，重提选对应的未决事项。不能用 new 绕过原问题。",
              else: "选本次要重提的未决事项。"

          lead <> "本次可选来源（数据）" <> Jason.encode!(items)
      end

    %{"type" => "string", "enum" => values, "description" => description}
  end

  defp question_refs_schema(items, optional?) do
    %{
      "type" => "array",
      "minItems" => 1,
      "uniqueItems" => true,
      "items" => %{"type" => "string", "enum" => Enum.map(items, & &1["value"])},
      "description" =>
        "按等答顺序列已登记的 question_ref。不要填暂缓事项或稿件引用。" <>
          if(optional?,
            do: "核实要按现有顺序等待本组全部未答题时才可省略。",
            else: "本次须明确列出等答题目。"
          ) <> "本次可等问题（数据）" <> Jason.encode!(items)
    }
  end

  defp replace_schema(items) do
    %{
      "type" => "string",
      "enum" => Enum.map(items, & &1["value"]),
      "description" =>
        "选要被完整新题替换的已展示普通题。沿原顺位、来源及答后安排，不再填 mode 或 after_answer。本次可换问题（数据）" <>
          Jason.encode!(items)
    }
  end

  defp material_refs_schema(refs) do
    %{
      "type" => "array",
      "items" => %{"type" => "string", "enum" => refs},
      "uniqueItems" => true,
      "minItems" => 1,
      "description" =>
        "只选这次需要作者对照的已交付原件。单份也用数组，按希望阅读的顺序列出。普通讨论只附原件，不提供采用或舍弃操作，也不赋予写入资格。本次可选原件（数据）" <>
          Jason.encode!(Enum.map(refs, &%{"value" => &1}))
    }
  end

  defp replies_schema do
    %{
      "type" => "array",
      "description" => "有助于选择时才给选项。开放题省略，始终允许自由回答。",
      "items" => %{
        "type" => "object",
        "additionalProperties" => false,
        "required" => ["answer"],
        "properties" => %{
          "answer" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"
          },
          "effect" => %{
            "type" => "string",
            "minLength" => 1,
            "description" => "用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"
          }
        }
      }
    }
  end

  defp required(keys), do: %{"required" => keys}
  defp forbid(keys), do: %{"not" => %{"anyOf" => Enum.map(keys, &%{"required" => [&1]})}}

  defp immediate_branch(later?) do
    required(["question", "after_answer"] ++ if(later?, do: ["later_ref"], else: []))
    |> Map.merge(
      forbid(~w(mode independent question_refs replace_question_ref confirmation_mode))
    )
  end

  defp register_branch(waiting, later?) do
    required(
      ["question", "mode"] ++
        if(waiting, do: ["independent"], else: []) ++ if(later?, do: ["later_ref"], else: [])
    )
    |> Map.merge(%{"properties" => %{"mode" => %{"enum" => [@register]}}})
    |> Map.merge(forbid(~w(after_answer question_refs replace_question_ref confirmation_mode)))
  end

  defp wait_branch(optional?) do
    required(["mode", "after_answer"] ++ if(optional?, do: [], else: ["question_refs"]))
    |> Map.merge(%{"properties" => %{"mode" => %{"enum" => [@wait]}}})
    |> Map.merge(
      forbid(
        ~w(question replies independent replace_question_ref confirmation_mode later_ref material_refs)
      )
    )
  end

  defp replace_branch do
    required(["replace_question_ref", "question"])
    |> Map.merge(
      forbid(
        ~w(mode after_answer independent question_refs confirmation_mode later_ref material_refs)
      )
    )
  end

  defp description(ctx) do
    [
      @summary,
      if(ctx.immediate,
        do: ["现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。"],
        else: []
      ),
      register_notes(ctx),
      if(ctx.wait,
        do: [
          "已核齐登记结果才用 mode=wait 等已备好的题。只指定答后安排和必要的范围、顺序，不重发题干。不能在新增本组问题的同一批另行等答。"
        ],
        else: []
      ),
      if(ctx.wait and ctx.prerequisite,
        do: ["本组仍有必须回答的前提，不能靠省略引用跳过。实际等答范围看回执。"],
        else: []
      ),
      if(ctx.later_items != [],
        do: [
          "先核对原问题和最新再谈约定。重提时说明为什么这一步必须选。能保留分歧并完整写好时继续写，不为避问删掉作者要求的后果。"
        ],
        else: []
      ),
      if(ctx.later_timing,
        do: [
          "作者改过再谈时机，按新约定处理。若要求等他主动提，不因旧节点到达而追问。若当前必须提前定案，先说明冲突，不擅自选边。"
        ],
        else: []
      ),
      if(ctx.later_bound,
        do: ["原事项的关联稿件由应用带回，不能另换版本。已绑定的选项是否形成取舍，以实际说明和回执为准。"],
        else: []
      ),
      if(ctx.refs != [],
        do: [
          "只附实际需要对照的稿。普通选稿可以问接着读、试或改哪稿。要作者决定已有稿是否正式写入，用正式确认入口。"
        ],
        else: []
      ),
      if(ctx.replace,
        do: [
          "已展示的普通题因新信息无法再选，且作者仍要亲选时，用 replace_question_ref 选旧题并一次提交完整新题。不要先关旧题或重排其他问题。"
        ],
        else: []
      ),
      if(ctx.later == :unread,
        do: [
          "本次只处理已登记的问题。新问题所需的暂缓依据还不完整，请先查作者取舍中的暂缓事项。",
          "本书有稍后决定。发新题或重提前，先查作者取舍中的暂缓事项，用 read_author_decisions 的 {\"view\":\"later\"} 查阅。"
        ],
        else: []
      ),
      if(ctx.preview,
        do: ["这次只供讨论或试读。答复只用于当前委托，不登记为长期取舍，不交稿或写入作品。"],
        else: []
      ),
      if(ctx.can_wait and (ctx.immediate or ctx.wait),
        do: ["自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。"],
        else: []
      )
    ]
    |> List.flatten()
    |> Enum.join("\n")
  end

  defp register_notes(%{register: false}), do: []

  defp register_notes(%{can_wait: false}) do
    ["正在等作者回答。只可用 mode=register 另备不依赖当前答案的新题，不抢占原题。"]
  end

  defp register_notes(_) do
    [
      "一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。"
    ]
  end

  @doc "当前主输入下可原位替换的已展示普通题。只要求同组、待答且未被暂存答复占用。"
  def replaceable(%{supplement: _, open_questions: _, run_id: _, goal_version: _} = state) do
    saved = MapSet.new(Map.get(state, :saved_answers, []), & &1["origin"])

    for q <- state.open_questions,
        q["status"] == "open",
        q["run_id"] == state.run_id,
        q["goal_version"] == state.goal_version,
        not MapSet.member?(saved, QuestionWait.origin(q)),
        ordinary?(q),
        do: q
  end

  def replaceable(_), do: []

  defp ordinary?(question) do
    is_nil(question["confirmation_ref"]) and
      not Enum.any?(question["options"] || [], & &1["candidate_effect"])
  end
end
