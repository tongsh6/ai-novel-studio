defmodule NovelApplication.ProseReview do
  @moduledoc "沿原会话记录绑定待交章稿、实际审读、接续和最终交付。"
  alias NovelApplication.{CreativeMaterialBasis, MaterialPage}
  alias NovelCommon.RequestIR
  alias NovelDomain.ProseRevision

  @tool "submit_chapter_self_check"
  # 小说要素模型 §4。作者和正文不承担填写这些名称的义务。
  @elements ~w(前提 主题 类型契约 定位 世界观 核心设定 人物体系 主线架构 成长体系 叙述策略 语言风格 命名体系 母题与意象 卷目标 支线编织 节奏蓝图 新要素释放 章功能 情节人物信息与伏笔 情绪定位 章首章尾 篇幅场次 场景因果 人物议程 场内信息差 时空感官 对白 动作 内心 场间过渡 连续性 伏笔 弧光 冲突 信息 情绪曲线 承诺)
            |> Enum.with_index(1)
            |> Map.new(fn {name, number} ->
              {"E" <> String.pad_leading(Integer.to_string(number), 2, "0"), name}
            end)
  @ids @elements |> Map.keys() |> Enum.sort()

  def template do
    %{name: @tool, schema_version: @tool <> "/v1", description: "", input_schema: object(%{}, [])}
  end

  def prepare(payload, chapter, confirmation, call_id, request, previous \\ nil) do
    data = %{
      "origin" => if(previous, do: previous["origin"], else: call_id),
      "goal" => goal(request),
      "confirmation" => confirmation,
      "payload" => payload,
      "version" => MaterialPage.version({payload, chapter}),
      "revisions" => if(previous, do: previous["revisions"] + 1, else: 0)
    }

    data = if chapter == payload["body"], do: data, else: Map.put(data, "chapter", chapter)

    observation(call_id, %{
      "material_kind" => "prose_prepared",
      "prose_review_snapshot" => data,
      "summary" => "已准备这一版，尚未交付。读完实际合并稿后提交自检。原交付选择已保留。"
    })
  end

  def current(%RequestIR{supply: %{}, run: %{goal: %{}}} = request) do
    {entries, _} = reviews(request)
    active(entries, request)
  end

  def current(_), do: nil

  def context(
        %RequestIR{run: %{goal: %{"source_ref" => "author_input:" <> _}}} = request,
        manuscript
      ) do
    {entries, completed} = reviews(request)
    current = active(entries, request)

    candidates =
      if is_nil(current) and manuscript[:preview_only] != true and
           is_nil(manuscript[:supplement]) and manuscript[:questions] in [nil, []],
         do: recoverable(entries, request, manuscript[:material]),
         else: %{}

    %{
      current: current,
      candidates: candidates,
      delivered_refs: Map.get(completed, {request.run[:run_id], goal(request)}, [])
    }
  end

  # 单独整理历史没有当前作者发言，只计算可整理范围。
  def context(_, _), do: %{current: nil, candidates: %{}, delivered_refs: []}

  # 每个运行只有一份正在复核的稿。接回记录转接原版而不重存正文，交付记录结清对应原调用。
  defp reviews(request) do
    messages = RequestIR.supplied_messages(request)
    completed = completed_recoveries(messages)

    entries =
      messages
      |> Enum.reduce(%{}, &replay/2)
      |> Map.reject(fn {run, entry} ->
        ref = get_in(entry.snapshot, ["payload", "revision_of", "artifact_ref"])
        ref in Map.get(completed, {run, entry.snapshot["goal"]}, [])
      end)

    {entries, completed}
  end

  # 同一委托接回后已经交付的版本仍可读。要再改该版本须有新的作者委托。
  defp completed_recoveries(messages) do
    delivered =
      for %{
            role: "scope_update",
            provenance: "application",
            canonical_ref: %{run_id: run},
            blocks: [
              %{
                content: %{
                  "reviewed_delivery" => %{
                    "artifact_id" => id,
                    "source_tool_result_ref" => origin
                  }
                }
              }
            ]
          } <- messages,
          into: %{},
          do: {{run, origin}, "artifact:" <> id}

    resumes =
      for %{
            role: "tool",
            provenance: "tool_result",
            canonical_ref: %{run_id: run},
            blocks: blocks
          } <- messages,
          %{
            status: "ok",
            content: %{"prose_review_resume" => %{"origin" => origin, "goal" => scope}}
          } <- blocks,
          ref when is_binary(ref) <- [delivered[{run, origin}]],
          do: {{run, scope}, ref}

    Enum.group_by(resumes, &elem(&1, 0), &elem(&1, 1))
  end

  defp replay(
         %{role: "tool", provenance: "tool_result", canonical_ref: owner, blocks: blocks},
         entries
       ) do
    Enum.reduce(blocks, entries, &record_observation(&1, owner, &2))
  end

  defp replay(
         %{
           role: "scope_update",
           provenance: "application",
           blocks: [%{content: %{"reviewed_delivery" => %{"source_tool_result_ref" => origin}}}]
         },
         entries
       ),
       do: Map.reject(entries, fn {_run, entry} -> entry.snapshot["origin"] == origin end)

  defp replay(
         %{role: "user", author_turn: %{"kind" => "steer"}, canonical_ref: %{run_id: run}},
         entries
       )
       when is_map_key(entries, run),
       do: put_in(entries[run].steered, true)

  defp replay(
         %{
           role: "scope_update",
           provenance: "application",
           canonical_ref: %{run_id: run},
           blocks: [%{content: %{"run_transition" => %{"goal_source_ref" => source}}}]
         },
         entries
       )
       when is_map_key(entries, run) do
    if entries[run].snapshot["goal"]["source_ref"] == source,
      do: put_in(entries[run].steered, false),
      else: Map.delete(entries, run)
  end

  defp replay(_, entries), do: entries

  defp record_observation(
         %{status: "ok", content: %{"prose_review_snapshot" => %{"origin" => origin} = snapshot}},
         owner,
         entries
       ) do
    original =
      case entries[owner.run_id] do
        %{original: original, snapshot: %{"origin" => ^origin}} ->
          original

        _ ->
          Map.put(owner, :goal, snapshot["goal"])
      end

    Map.put(entries, owner.run_id, %{
      owner: owner,
      original: original,
      snapshot: snapshot,
      checks: [],
      steered: false
    })
  end

  defp record_observation(
         %{status: "ok", content: %{"prose_review_resume" => resume}},
         owner,
         entries
       ) do
    case Enum.find(entries, fn {_run, entry} ->
           Map.take(entry.snapshot, ~w(origin version)) == Map.take(resume, ~w(origin version))
         end) do
      {prior, entry} ->
        snapshot = Map.put(entry.snapshot, "goal", resume["goal"])

        entries
        |> Map.delete(prior)
        |> Map.put(owner.run_id, %{entry | owner: owner, snapshot: snapshot, steered: false})

      nil ->
        entries
    end
  end

  defp record_observation(
         %{
           call_id: call_id,
           status: "ok",
           content: %{"prose_review_version" => version, "prose_review_checks" => checks}
         },
         %{run_id: run},
         entries
       ) do
    case entries[run] do
      %{snapshot: %{"version" => ^version}} ->
        update_in(entries[run].checks, &(&1 ++ reference_checks(checks, call_id)))

      _ ->
        entries
    end
  end

  defp record_observation(_, _, entries), do: entries

  defp active(entries, request) do
    case entries[request.run[:run_id]] do
      %{snapshot: %{"goal" => active}} = entry -> if active == goal(request), do: entry
      nil -> nil
    end
  end

  defp recoverable(entries, request, material) do
    for {run, %{owner: owner, snapshot: snapshot, steered: false} = entry} <- entries,
        run != request.run[:run_id],
        owner.work_id == request.run[:work_id] and owner.session_id == request.run[:session_id],
        owner.run_status in ~w(running failed cancelled),
        same_material?(material, snapshot["payload"]["revision_of"]),
        into: %{},
        do: {"observation:" <> snapshot["origin"], entry}
  end

  defp same_material?(nil, _), do: true

  defp same_material?(%{"candidate_ref" => ref, "version" => version, "selection" => nil}, %{
         "artifact_ref" => ref,
         "base_hash" => version
       }),
       do: true

  defp same_material?(
         %{
           "candidate_ref" => ref,
           "version" => version,
           "selection" => %{"start_byte" => first, "end_byte" => last}
         },
         %{
           "artifact_ref" => ref,
           "base_hash" => version,
           "author_selection" => %{"start_byte" => first, "end_byte" => last}
         }
       ),
       do: true

  defp same_material?(_, _), do: false

  def supply(request, %{current: nil, candidates: candidates}, _) do
    tools =
      Enum.flat_map(request.tools, fn
        %{name: @tool} = spec when map_size(candidates) > 0 -> [recovery_spec(spec, candidates)]
        %{name: @tool} -> []
        spec -> [spec]
      end)

    %{request | tools: tools}
  end

  def supply(request, %{current: entry}, can_revise) do
    pending = entry.snapshot
    prior = judgments(request, entry)
    remaining = @ids -- Enum.flat_map(prior, & &1["elements"])
    material_refs = Map.keys(CreativeMaterialBasis.choices(request))
    outstanding = blockers(prior, material_refs)

    review =
      pending
      |> Map.take(~w(origin version))
      |> Map.put("text", render(pending))

    messages =
      Enum.map(request.messages, fn
        %{
          role: "scope_update",
          provenance: "application",
          blocks: [%{type: "scope", content: %{"current_work_direction" => _} = content} = block]
        } = message ->
          %{
            message
            | blocks: [%{block | content: Map.put(content, "current_prose_review", review)}]
          }

        message ->
          message
      end)

    tools =
      Enum.flat_map(request.tools, fn
        %{name: @tool} = spec ->
          ids =
            if remaining == [],
              do: Enum.flat_map(outstanding, & &1["elements"]) |> Enum.uniq(),
              else: remaining

          if ids == [],
            do: [],
            else: [
              specification(
                spec,
                ids,
                material_refs,
                pending,
                outstanding,
                remaining == [],
                prior != []
              )
            ]

        %{name: "revise_prose"} = spec ->
          if can_revise and revision_allowed?(entry, prior) do
            {_body, refs} = revision_source(pending)
            [NovelApplication.ProseInput.review_revision(spec, pending["payload"], refs)]
          else
            []
          end

        %{name: "propose_prose"} ->
          []

        spec ->
          [spec]
      end)

    %{request | messages: messages, tools: tools}
  end

  def submit(%{"checks" => checks}, call_id, request) do
    with %{snapshot: pending} = entry <- current(request),
         true <- supplied?(request, pending),
         true <- Enum.all?(checks, &meaningful?/1),
         prior = judgments(request, entry),
         material_refs = Map.keys(CreativeMaterialBasis.choices(request)),
         {:ok, checks} <- bind_corrections(checks, blockers(prior, material_refs)) do
      all = effective_checks(prior ++ reference_checks(checks, call_id))
      missing = @ids -- Enum.flat_map(all, & &1["elements"])
      issues = blockers(all, material_refs)

      result =
        observation(call_id, %{
          "tool" => @tool,
          "prose_review_version" => pending["version"],
          "prose_review_checks" => checks,
          "missing_elements" => missing,
          "blocking_checks" => issues,
          "summary" => summary(missing, issues)
        })

      {:ok, result, if(missing == [] and issues == [], do: entry)}
    else
      {:error, _} = error -> error
      _ -> {:error, :prose_review_not_supplied}
    end
  end

  defp reference_checks(checks, call_id) do
    Enum.with_index(checks, 1)
    |> Enum.map(fn {check, index} -> Map.put(check, "check_ref", "#{call_id}:#{index}") end)
  end

  defp bind_corrections(checks, outstanding) do
    choices = Map.new(correctable_checks(outstanding), &{&1["check_ref"], &1})
    corrected = for %{"corrects" => ref} <- checks, do: ref

    if corrected == Enum.uniq(corrected) and Enum.all?(corrected, &Map.has_key?(choices, &1)) do
      {:ok,
       Enum.map(checks, fn
         %{"corrects" => ref} = check -> Map.put(check, "elements", choices[ref]["elements"])
         check -> check
       end)}
    else
      {:error, :prose_review_correction_unavailable}
    end
  end

  defp effective_checks(checks) do
    corrected = MapSet.new(for %{"corrects" => ref} <- checks, do: ref)
    Enum.reject(checks, &MapSet.member?(corrected, &1["check_ref"]))
  end

  def revision(request) do
    with %{snapshot: pending} = entry <- current(request),
         true <-
           supplied?(request, pending) and revision_allowed?(entry, judgments(request, entry)),
         do: {:ok, entry}
  end

  def resume_entry(request, manuscript, ref),
    do: Map.fetch(context(request, manuscript).candidates, ref)

  def resume(entry, call_id, request) do
    checks = judgments(request, entry)
    missing = @ids -- Enum.flat_map(checks, & &1["elements"])
    issues = blockers(checks, Map.keys(CreativeMaterialBasis.choices(request)))
    resume = entry.snapshot |> Map.take(~w(origin version)) |> Map.put("goal", goal(request))

    result =
      observation(call_id, %{
        "prose_review_resume" => resume,
        "summary" => "已接回实际保存的同版待交稿，保留已收判断和修订轮次。按真实进度补核或接续交付。"
      })

    {result, if(missing == [] and issues == [], do: entry)}
  end

  @doc "只为核实原稿位置使用当时有效的真实定位；本次写作和问答仍沿当前委托。"
  def position_request(request, %{original: origin}),
    do: %{request | run: Map.merge(request.run, Map.take(origin, [:run_id, :goal]))}

  def references(body), do: ProseRevision.references(body)
  def body(pending), do: pending["chapter"] || pending["payload"]["body"]

  def revision_source(%{"payload" => %{"mode" => "append", "body" => added}} = pending) do
    chapter = body(pending)
    start = byte_size(chapter) - byte_size(added)
    {chapter, ProseRevision.references(chapter, start)}
  end

  def revision_source(pending) do
    chapter = body(pending)
    {chapter, references(chapter)}
  end

  defp revision_allowed?(%{snapshot: pending, owner: owner, original: original}, checks) do
    payload = pending["payload"]

    # 受托新增的正文与作者明确圈选的范围才有待交自修资格。
    writable =
      (is_nil(payload["revision_of"]) and
         (payload["mode"] == "append" or
            (payload["mode"] == "create" and is_nil(pending["chapter"])))) or
        (owner.run_id == original.run_id and
           is_map(get_in(payload, ["revision_of", "author_selection"])))

    writable and pending["revisions"] < 2 and Enum.any?(checks, &(&1["impact"] == "revise"))
  end

  defp supplied?(request, %{"origin" => origin, "version" => version}) do
    Enum.any?(RequestIR.supplied_messages(request), fn
      %{
        role: "scope_update",
        provenance: "application",
        blocks: [
          %{
            type: "scope",
            content: %{"current_prose_review" => %{"origin" => ^origin, "version" => ^version}}
          }
        ]
      } ->
        true

      _ ->
        false
    end)
  end

  defp render(%{"payload" => payload} = pending) do
    body = body(pending)

    locations =
      Enum.map_join(
        ProseRevision.text_segments(body),
        "\n",
        &"#{&1.ref} #{String.slice(&1.text, 0, 32)}"
      )

    "【当前待交章稿 · 全章引用：本稿】\n《#{payload["chapter_title"]}》\n#{body}\n\n原文定位（仅复核或获准修订时使用）\n#{locations}"
  end

  defp judgments(request, entry) do
    material = CreativeMaterialBasis.choices(request)

    entry.checks
    |> Enum.filter(fn check ->
      check["impact"] in ~w(revise choice verify) or
        Enum.all?(check["refs"], fn
          "M" <> _ = ref -> Map.has_key?(material, ref)
          _ -> true
        end)
    end)
    |> effective_checks()
  end

  defp recovery_spec(spec, entries) do
    choices =
      Map.new(entries, fn {ref, entry} ->
        payload = entry.snapshot["payload"]

        {ref,
         Map.take(payload, ~w(chapter_seq chapter_title))
         |> Map.put("原委托", entry.original.goal["source_ref"])}
      end)

    %{
      spec
      | schema_version: @tool <> "/resume-v1",
        description:
          "作者当前明确要继续复核同一份未交稿且原交付要求仍适用时，选唯一符合原话的 resume_from。对话已有依据就直接选，缺依据就回查原委托；如果仍有两份可能，用当时谈过的章名、修改或先后问清哪一稿。普通续写、只问进度、改换底稿或只讨论时不用。应用接回已保存的同版原件和已收判断，再按反馈继续。待交原件索引（数据）" <>
            Jason.encode!(choices),
        input_schema:
          object(%{"resume_from" => %{"type" => "string", "enum" => Map.keys(choices)}}, [
            "resume_from"
          ])
    }
  end

  # 同一版的另一个判断不能盖掉已确认的问题。补查可以更新缺证项。
  defp blockers(checks, material_refs) do
    for {check, index} <- Enum.with_index(checks),
        check["impact"] in ~w(revise choice) or
          (check["impact"] == "verify" and
             not resolved_by_read?(check, Enum.drop(checks, index + 1), material_refs)),
        do: check
  end

  defp resolved_by_read?(check, later, material_refs) do
    Enum.any?(later, fn other ->
      settled =
        Map.has_key?(other, "checked") or Map.has_key?(other, "unrelated") or
          other["impact"] == "notice"

      evidence = other["refs"] -- check["refs"]

      settled and check["elements"] -- other["elements"] == [] and
        Enum.any?(evidence, &(&1 in material_refs))
    end)
  end

  defp specification(spec, ids, material_refs, pending, outstanding, verify, partial) do
    manuscript_refs = ["本稿" | references(body(pending))]

    fields = %{
      "elements" => values(ids, "本条实际回答的要素编号。"),
      "refs" => values(manuscript_refs ++ material_refs, "选择实际可见依据。只有整章判断使用“本稿”。")
    }

    branches =
      for {field, impacts} <- [
            {"checked", []},
            {"unrelated", []},
            {"missing", ~w(notice verify)},
            {"issue", ~w(notice revise choice)}
          ] do
        properties = Map.put(fields, field, %{"type" => "string", "minLength" => 1})

        properties =
          if impacts == [],
            do: properties,
            else: Map.put(properties, "impact", %{"enum" => impacts})

        object(properties, Map.keys(properties))
      end

    branches = branches ++ correction_branch(outstanding, manuscript_refs)

    prompt =
      cond do
        verify ->
          "按本次实际列出的未解事项补查或更正。若已经供给的同版原文证实需改或缺证判断是误判，使用实际开放的 corrects 分支指明原判断；普通 checked 不会自动取消旧问题。仍成立的问题照实保留。"

        partial ->
          "只补本次列出的缺项。已收且仍有效的判断不用重交。"

        pending["revisions"] >= 2 ->
          "最后复核。逐处看最后改动及前后牵连，仍有问题就如实指出。"

        pending["revisions"] > 0 ->
          "复核本次列出的变化和未解问题。逐处看改后效果及前后牵连，仍有问题就如实指出。"

        true ->
          "首次自检，逐项考虑列出的要素。能一起交的判断一起交。"
      end

    revision_note =
      cond do
        pending["revisions"] >= 2 ->
          "已用完两轮自主修订。照实报告需要修正的地方，不再自行改写。"

        pending["revisions"] == 1 ->
          "已自主修订一轮。只有仍有明确遗漏或改出了新问题，且有依据在授权内改准时，才考虑第二轮。"

        true ->
          ""
      end

    %{
      spec
      | description:
          "交回你对本次待交章稿的自检判断和依据。这里不改稿、不交稿、不提问、不入书。\n" <>
            "读完这一版合并后的完整章稿再提交。缺正文先补读。前文、作者要求或作品资料会改变判断时，能查的先查。\n" <>
            "从读者的位置连起来看，核对作者现在要的效果、前后因果和全书走向。尊重作者改向和有意留白，不为凑齐要素加戏。#{prompt}#{revision_note}\n" <>
            "checked 说清为何成立；unrelated 说明本章为何无关；missing 说清还缺的依据；issue 指明问题及影响。按回执看哪些已收、还缺哪些、什么问题没解决。只补仍需核对的部分，应用核齐后沿原交付继续，不用重投正文。有交付回执才能说已交稿。要素：" <>
            Enum.map_join(ids, "；", &"#{&1} #{@elements[&1]}"),
        input_schema:
          object(
            %{
              "checks" => %{"type" => "array", "minItems" => 1, "items" => %{"oneOf" => branches}}
            },
            ["checks"]
          )
    }
  end

  defp correctable_checks(checks), do: Enum.filter(checks, &(&1["impact"] in ~w(revise verify)))

  defp correction_branch(outstanding, manuscript_refs) do
    case correctable_checks(outstanding) do
      [] ->
        []

      checks ->
        choices =
          Map.new(checks, &{&1["check_ref"], String.slice(&1["issue"] || &1["missing"], 0, 96)})

        [
          object(
            %{
              "corrects" => %{
                "enum" => Map.keys(choices),
                "description" =>
                  "同版原文证实某条需改或缺证判断是误判时，选该判断并解释依据。已经供给的完整稿可直接核；外部依据仍缺时先查证，不可用本稿代替。仍成立的问题继续处理。可更正的判断（数据）" <>
                    Jason.encode!(choices)
              },
              "refs" => values(manuscript_refs, "指向证实这项需改或缺证误判的实际同版原文。"),
              "checked" => %{"type" => "string", "minLength" => 1}
            },
            ~w(corrects refs checked)
          )
        ]
    end
  end

  defp values(options, description) do
    %{
      "type" => "array",
      "minItems" => 1,
      "uniqueItems" => true,
      "items" => %{"enum" => options},
      "description" => description
    }
  end

  defp object(fields, required),
    do: %{
      "type" => "object",
      "properties" => fields,
      "required" => required,
      "additionalProperties" => false
    }

  defp meaningful?(check),
    do:
      Enum.any?(
        ~w(checked unrelated missing issue),
        &(is_binary(check[&1]) and String.trim(check[&1]) != "")
      )

  defp summary([], []), do: "已收到同版自检结果。沿原交付核对真实回执，不用重投正文。"

  defp summary([], _),
    do: "这版仍有影响交付的问题。按本次实际提供的操作补查、修订，或说明需要作者决定的事项。"

  defp summary(ids, issues) do
    outstanding =
      if issues == [],
        do: "",
        else: "仍有影响交付的问题，请按实际可用操作办理。"

    "已收本版判断，还缺 #{Enum.join(ids, "、")}。只补这些缺项，已收且仍有效的判断不用重交。#{outstanding}尚未交稿。"
  end

  defp goal(request), do: Map.take(request.run.goal || %{}, ~w(source_ref version))

  defp observation(call_id, content),
    do: %{call_id: call_id, status: "ok", content: content, source_refs: []}
end
