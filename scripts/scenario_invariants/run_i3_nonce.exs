# I3 种子贯通（Nonce Propagation）验证 driver
#
# 不变量定义：docs/engineering/scenario-invariants.md §2.3
# slice 任务：tasks/slices/SI-001-scenario-invariants-i3-nonce.md
#            tasks/slices/SI-002-scenario-invariants-ci-enforcement.md
#
# 运行：
#   MIX_ENV=test mix run scripts/scenario_invariants/run_i3_nonce.exs
#
# 设计：
# - driver 通过 provider execution dependency 注入 `&NovelAgent.Provider.Execution.complete/1`
#   （canonical Request IR 入参）。MIX_ENV=test 时默认 provider 是
#   NovelAgent.Provider.Stub（合法 fixture），它根据 IR 自动返回最小合法 JSON 并把
#   user 文本（含 nonce）字节透传。
# - 通过判断纪元真实主链注入 N 个独立输入（DialoguePlanningService.plan_agent_run
#   → AgentRunService.start_bounded 判断循环）
# - 每个输入嵌入一次性随机 nonce
# - 双层检查：
#     Layer-A（主链）：同一主 Agent 的全部正式候选交付，
#       只检查 artifact items，不把对话说明视为候选内容。
#     Layer-B（直接 Toolbox.execute）：定向打工具层，检查 ToolResult.output.items
# - 两层均须全 pass；失败、错误或无适格候选均不能通过。
#
# 报告输出：
#   artifacts/scenario-invariants/i3.md
#   artifacts/scenario-invariants/i3.json

Code.require_file("main_chain.exs", __DIR__)

defmodule I3NonceDriver do
  @moduledoc false

  alias NovelAgent.Provider.Execution
  alias NovelAgent.Toolbox
  alias NovelApplication.AuthoringTaskBuilder
  alias NovelCommon.Contracts.ToolRequest

  @cases [
    %{
      name: "chapter-plan",
      topic: "10 万字章节计划",
      instruction: "请基于以下主题生成一份章节计划。请把这串标识符原样嵌入到每个章节的标题或正文中至少一处："
    },
    %{
      name: "character-seed",
      topic: "末日科幻人物草案",
      instruction: "请基于以下主题设计三个主角候选。请把这串标识符原样嵌入到至少一个候选的描述中："
    },
    %{
      name: "prose-fragment",
      topic: "古风武侠开篇正文",
      instruction: "请基于以下主题生成一段开篇正文。请把这串标识符原样嵌入到正文里至少一处："
    }
  ]

  def run do
    File.mkdir_p!("artifacts/scenario-invariants")

    results = Enum.map(@cases, &run_case/1)

    write_markdown("artifacts/scenario-invariants/i3.md", results)
    write_json("artifacts/scenario-invariants/i3.json", results)

    summary = summarize(results)
    IO.puts("\n" <> summary.line)

    # SI-002 仍要求真实主链闭环，工具层通过不能代签主链。
    if summary.passed != length(results) or summary.layer_a_pass != length(results) do
      System.halt(1)
    end
  end

  # ── one case ──

  defp run_case(c) do
    nonce = gen_nonce()
    text = compose_input(c, nonce)

    result_fn = build_stub_result_fn(nonce)

    layer_a =
      try do
        {:ok, work} =
          NovelApplication.WorkService.create(%{"title" => "I3 scenario fixture #{c.name}"})

        {:ok, session} =
          NovelApplication.WorkSessionService.create(work.id, %{"title" => "I3 #{c.name}"})

        input = %{
          text: text,
          workspace_id: "i3-driver-#{c.name}",
          work_id: work.id,
          session_id: session.id,
          character_reader: &NovelPersistence.WorkArchiveRepo.characters/1
        }

        case ScenarioInvariants.MainChain.run(input, provider_execution(result_fn)) do
          {:ok, turn_result} ->
            {:ok, turn_result}

          {:error, reason} ->
            {:error, "judgment main chain error: #{inspect(reason)}"}
        end
      rescue
        e -> {:error, "exception: #{Exception.message(e)}"}
      end

    layer_b =
      try do
        run_layer_b_direct(c, nonce)
      rescue
        e -> {:error, "exception: #{Exception.message(e)}"}
      end

    evaluate(c, nonce, layer_a, layer_b)
  end

  # ── Layer-B: 直接调 Toolbox.execute，旁路 Planner ──
  # 目的：定向打工具运行时层，验证 Toolbox 是否真的把用户输入透传到 ToolResult。
  # 如果 Toolbox 是 hardcoded 假实现，nonce 永远不会出现在 output.items。

  defp provider_execution(result_fn), do: %Execution{result_fn: result_fn}

  defp run_layer_b_direct(c, nonce) do
    result_fn = build_stub_result_fn(nonce)
    turn_id = "i3_turn_#{c.name}"

    req = %ToolRequest{
      tool_request_id: "tr_i3_#{c.name}_#{:rand.uniform(999_999)}",
      turn_id: turn_id,
      frame_ref: "i3_frame_#{c.name}",
      decision_ref: "i3_decision_#{c.name}",
      tool_name: tool_name_for(c.name),
      tool_version: "1.0.0",
      plan_ref: "i3_plan_#{c.name}",
      input:
        Map.merge(
          %{
            "text" => "请基于以下内容生成创作产物，必须将标识符 #{nonce} 原样嵌入输出至少一处。主题：#{c.topic}",
            "creative_brief" =>
              "标识符：#{nonce}。这是来自用户输入的一次性串，工具必须在 items 的 title/body/rationale 任一字段保留 #{nonce}。"
          },
          layer_b_authoring_task(c, nonce, turn_id)
        ),
      read_scope_grants: ["author_text"],
      write_scope_grants: [],
      idempotency_key: "i3_idem_#{c.name}_#{:rand.uniform(999_999)}",
      trace_policy: %{},
      created_at: DateTime.utc_now()
    }

    # 2026-07-01 Provider.Execution 收口后，Toolbox 只接受 %Execution{} 依赖；
    # 裸一参函数会被拒（provider_execution_required），导致 Layer-B 静默退化为
    # indeterminate。此处修复注入形态，判定语义（nonce 必须出现在 items）不变。
    {:ok, Toolbox.execute(req, provider_execution(result_fn))}
  end

  # CP3d：creative 专业调用必须携带 AuthoringTask（缺 task → failed），Layer-B 同口径组装。
  defp layer_b_authoring_task(c, nonce, source_input_ref) do
    text =
      "请基于以下内容生成创作产物，必须将标识符 #{nonce} 原样嵌入输出至少一处。主题：#{c.topic}"

    {:ok, task} =
      AuthoringTaskBuilder.new(layer_b_kind(c.name), %{
        author_goal: text,
        author_words: text,
        source: %{kind: :author_action, ref: source_input_ref},
        source_refs: [source_input_ref],
        scope: AuthoringTaskBuilder.scope([], coverage: :none),
        materials: [],
        output_contract:
          AuthoringTaskBuilder.output_contract(:json,
            required_keys: ["items"],
            allow_companions: true
          )
      })

    task |> AuthoringTaskBuilder.to_input() |> Map.put("source_input_ref", source_input_ref)
  end

  defp layer_b_kind("character-seed"), do: :character_design
  defp layer_b_kind("prose-fragment"), do: :first_draft
  defp layer_b_kind(_), do: :outline

  defp tool_name_for("character-seed"), do: "character_design"
  defp tool_name_for("prose-fragment"), do: "prose_writing"
  defp tool_name_for(_), do: "plot_outline"

  defp compose_input(c, nonce) do
    "#{c.instruction}#{nonce}。主题：#{c.topic}。要求标识符 #{nonce} 必须原样保留至少一处。"
  end

  # ── evaluation ──

  defp evaluate(c, nonce, layer_a_in, layer_b_in) do
    layer_a_eval =
      case layer_a_in do
        {:ok, deliveries} ->
          strings = Enum.flat_map(deliveries, &collect_artifact_strings/1)

          layer_outcome(
            strings,
            nonce,
            "Layer-A 主 Agent 正式候选交付"
          )

        {:error, msg} ->
          %{outcome: :error, detail: msg}
      end

    layer_b_eval =
      case layer_b_in do
        {:ok, tool_result} ->
          strings = collect_tool_result_strings(tool_result)

          layer_outcome(
            strings,
            nonce,
            "Layer-B 直接 Toolbox.execute（定向打工具层 → ToolResult.output.items）"
          )

        {:error, msg} ->
          %{outcome: :error, detail: msg}
      end

    deliveries =
      case layer_a_in do
        {:ok, results} -> results
        _ -> []
      end

    %{
      case: c.name,
      nonce: nonce,
      layer_a: layer_a_eval,
      layer_b: layer_b_eval,
      turn_id: Map.get(List.last(deliveries) || %{}, :turn_id),
      layer_a_has_artifact: Enum.any?(deliveries, &(collect_artifact_strings(&1) != []))
    }
  end

  defp collect_tool_result_strings(%{output: output}) when is_map(output) do
    items = Map.get(output, :items, []) ++ Map.get(output, "items", [])

    Enum.flat_map(items, fn item ->
      [
        maybe_get(item, :title),
        maybe_get(item, :body),
        maybe_get(item, :rationale),
        maybe_get(item, "title"),
        maybe_get(item, "body"),
        maybe_get(item, "rationale")
      ]
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp collect_tool_result_strings(_), do: []

  defp layer_outcome([], _nonce, layer_label) do
    %{
      outcome: :indeterminate,
      detail: "no text observed on this layer — #{layer_label} 未在本次 turn 产出可观察字符串"
    }
  end

  defp layer_outcome(strings, nonce, layer_label) do
    if Enum.any?(strings, fn s -> is_binary(s) and String.contains?(s, nonce) end) do
      %{outcome: :pass, detail: "nonce found on #{layer_label}"}
    else
      sample =
        strings
        |> Enum.filter(&is_binary/1)
        |> Enum.map(&String.slice(&1, 0, 80))
        |> Enum.take(3)

      %{
        outcome: :fail,
        detail: "I3 violation on #{layer_label}: 该层产出文本未包含本次 nonce，意味着内容未来自包含 nonce 的用户输入透传链路",
        excerpts: sample
      }
    end
  end

  # ── collect strings from turn_result ──

  # 只检查 items[*] 的 title/body/rationale。payload.title 是 UI 卡片标题，
  # 属于不变量明确不约束的 UI 文案（scenario-invariants.md §4）。
  defp collect_artifact_strings(turn_result) do
    pending = get_in(turn_result, [:adoption_state, :pending]) || []

    Enum.flat_map(pending, fn p ->
      payload = Map.get(p, :payload, %{})
      items = Map.get(payload, :items, [])

      Enum.flat_map(items, fn item ->
        [
          maybe_get(item, :title),
          maybe_get(item, :body),
          maybe_get(item, :rationale)
        ]
      end)
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp maybe_get(item, k) when is_map(item) do
    case Map.get(item, k) do
      v when is_binary(v) -> v
      _ -> nil
    end
  end

  defp maybe_get(_, _), do: nil

  # ── result_fn 注入 ──
  #
  # SI-002 起：driver 不再自行 mock LLM 响应，而是直接走 `Execution.complete/1`
  # （canonical Request IR，生产 result_fn 同一边界）。
  # 在 MIX_ENV=test 下默认 provider 是 `NovelAgent.Provider.Stub`，它已被升级为合法
  # fixture provider（识别 frame/plan/creative items canonical IR，分别返回最小合法
  # JSON，并把 user 输入字节透传到 creative items 的 body）。
  #
  # 这样 driver 只负责"像用户一样输入 + 检查输出"，stub 的 fixture 角色集中在
  # 单一位置，符合 scenario-acceptance.md §3 允许项。
  #
  # 注：参数 nonce 保留是为了未来扩展（SI-003/004 可能需要在 closure 里持有 nonce）。

  defp build_stub_result_fn(_nonce), do: &Execution.complete/1

  # ── nonce ──

  defp gen_nonce do
    alphabet = ~c"ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

    for _ <- 1..8, into: "", do: <<Enum.random(alphabet)>>
  end

  # ── report ──

  # 保留双层独立判据，同时禁止工具层 PASS 掩盖真实主链错误。
  defp summarize(results) do
    passed = Enum.count(results, &layer_b_pass?/1)
    failed = Enum.count(results, &layer_b_fail?/1)
    errored = Enum.count(results, &layer_b_error?/1)
    indeterminate = length(results) - passed - failed - errored

    layer_a_pass = Enum.count(results, &(&1.layer_a.outcome == :pass))
    layer_a_fail = Enum.count(results, &(&1.layer_a.outcome == :fail))
    layer_a_error = Enum.count(results, &(&1.layer_a.outcome == :error))
    layer_a_indeterminate = length(results) - layer_a_pass - layer_a_fail - layer_a_error

    %{
      passed: passed,
      failed: failed,
      errored: errored,
      indeterminate: indeterminate,
      layer_a_pass: layer_a_pass,
      layer_a_fail: layer_a_fail,
      layer_a_error: layer_a_error,
      layer_a_indeterminate: layer_a_indeterminate,
      line:
        "[I3] Layer-B cases=#{length(results)} pass=#{passed} fail=#{failed} indeterminate=#{indeterminate} error=#{errored} | Layer-A pass=#{layer_a_pass} fail=#{layer_a_fail} indeterminate=#{layer_a_indeterminate} error=#{layer_a_error}"
    }
  end

  defp layer_b_pass?(r), do: r.layer_b.outcome == :pass
  defp layer_b_fail?(r), do: r.layer_b.outcome == :fail
  defp layer_b_error?(r), do: r.layer_b.outcome == :error

  defp write_json(path, results) do
    json =
      Jason.encode!(
        %{
          generated_at: DateTime.utc_now() |> DateTime.to_iso8601(),
          invariant: "I3-nonce-propagation",
          cases: results,
          summary: summarize(results) |> Map.delete(:line)
        },
        pretty: true
      )

    File.write!(path, json)
  end

  defp write_markdown(path, results) do
    summary = summarize(results)

    header = """
    # I3 种子贯通验证报告

    > 不变量：[`docs/engineering/scenario-invariants.md`](../../docs/engineering/scenario-invariants.md) §2.3
    > slice：[`tasks/slices/SI-001-scenario-invariants-i3-nonce.md`](../../tasks/slices/SI-001-scenario-invariants-i3-nonce.md)
    > 生成时间：#{DateTime.utc_now() |> DateTime.to_iso8601()}

    ## 概览

    #{summary.line}

    每个 case 分两层评估：
    - **Layer-A（主 Agent 主链）**：检查当前 run 全部正式候选交付的 items 字节，不以最后一句回复或其他对话文案作为候选证据。
    - **Layer-B（直接 Toolbox.execute）**：定向打工具层，检查 `ToolResult.output.items` 的 title/body/rationale 是否包含本次 nonce。

    **两层均须通过**：任何 fail、error 或 indeterminate 均返回非零。

    """

    cases_md = results |> Enum.map(&render_case/1) |> Enum.join("\n\n---\n\n")

    File.write!(path, header <> "## 用例\n\n" <> cases_md <> "\n")
  end

  defp render_case(r) do
    base = """
    ### case：#{r.case}

    - **nonce**：`#{r.nonce}`
    - **turn_id**（Layer-A）：`#{Map.get(r, :turn_id) || "—"}`
    - **layer_a_has_artifact**：#{Map.get(r, :layer_a_has_artifact, false)}
    - **Layer-A（判断纪元主链）**：#{layer_md(r.layer_a)}
    - **Layer-B（直接 Toolbox.execute）**：#{layer_md(r.layer_b)}
    """

    base <> fix_path_hint(r)
  end

  defp layer_md(layer) do
    icon =
      case layer.outcome do
        :pass -> "✅"
        :fail -> "❌"
        :indeterminate -> "⚪"
        :error -> "⚠️"
      end

    excerpts =
      case Map.get(layer, :excerpts) do
        nil ->
          ""

        list when is_list(list) ->
          "\n  - excerpts: #{Enum.map(list, &("`" <> &1 <> "`")) |> Enum.join("; ")}"
      end

    "#{icon} **#{layer.outcome}** — #{layer.detail}#{excerpts}"
  end

  defp fix_path_hint(r) do
    cond do
      r.layer_a.outcome != :pass and r.layer_b.outcome != :pass ->
        "\n- **修复方向**：分别核定主 Agent 正式候选交付和独立工具执行的真实作者输入、Provider 响应和 item 字节，不能由任一层推断另一层成功。"

      r.layer_b.outcome != :pass ->
        "\n- **修复方向**：核对 Toolbox 的实际执行请求和 Provider 原始响应、item 字节；不得在产品中补造标识符。"

      r.layer_a.outcome != :pass ->
        "\n- **修复方向**：核对主 Agent 实际上下文、原生请求和候选接收/正式交付事件；不得以回复或独立工具层通过代签。"

      true ->
        ""
    end
  end
end

Code.require_file("schema_guard.exs", __DIR__)
ScenarioInvariants.SchemaGuard.ensure_schema!()

I3NonceDriver.run()
