defmodule LintEnumLiterals do
  @moduledoc """
  禁止 ADR-0002 冻结的枚举值出现为裸字符串字面量。

  必须通过 `NovelFoundation.Enums.<Module>.<value>()` 引用，否则失败。

  扫描范围：apps/novel_*/lib/**/*.ex
  豁免：
    - apps/novel_foundation/lib/novel_foundation/enums/*.ex （生成产物）
    - apps/novel_foundation/lib/novel_foundation/turn_result_validator.ex
      （为可读性允许在错误消息列表里包含终态值字符串）
    - apps/novel_foundation/lib/mix/tasks/codegen.enums.ex （生成器自身）
    - 任何 *_test.exs / test/ 路径（测试可对照断言）
    - apps/novel_persistence/priv/repo/migrations/*.exs（数据迁移历史）
  """

  @enum_files [
    "docs/design/schemas/foundation/enums/status.json",
    "docs/design/schemas/foundation/enums/turn_phase.json",
    "docs/design/schemas/foundation/enums/task_phase.json",
    "docs/design/schemas/foundation/enums/adoption_status.json",
    "docs/design/schemas/foundation/enums/next_action.json",
    "docs/design/schemas/foundation/enums/behavior_status.json",
    "docs/design/schemas/foundation/enums/memory_class.json",
    "docs/design/schemas/foundation/enums/retention_tier.json",
    "docs/design/schemas/foundation/enums/source_type.json",
    "docs/design/schemas/foundation/enums/requiredness.json",
    "docs/design/schemas/foundation/enums/inferability.json",
    "docs/design/schemas/foundation/enums/defaultability.json",
    "docs/design/schemas/foundation/enums/mutation_status.json",
    "docs/design/schemas/foundation/enums/memory_type.json",
    "docs/design/schemas/foundation/enums/memory_scope.json",
    "docs/design/schemas/foundation/enums/memory_status.json",
    "docs/design/schemas/foundation/enums/memory_source_type.json"
  ]

  @exempt_paths [
    "apps/novel_foundation/lib/novel_foundation/enums/",
    "apps/novel_foundation/lib/novel_foundation/turn_result_validator.ex",
    "apps/novel_foundation/lib/novel_foundation/phase_next_action_compat.ex",
    "apps/novel_foundation/lib/mix/tasks/codegen.enums.ex",
    "apps/novel_persistence/priv/repo/migrations/",
    "apps/novel_application/lib/novel_application/prose_execution_brief_builder.ex",
    "apps/novel_common/lib/novel_common/contracts/tool_output_contract.ex",
    "apps/novel_domain/lib/novel_domain/adoption_status.ex",
    "apps/novel_domain/lib/novel_domain/prose_execution_brief.ex",
    "apps/novel_persistence/lib/novel_persistence/adoption_repository.ex",
    "apps/novel_web/lib/novel_web/channels/workspace_channel.ex",
    # codegen 产物（作者可见展示名数据，来源 docs/design/schemas/author_visible/display_names.json），
    # 与 foundation enums 生成物同类；其字符串是展示名数据而非枚举契约使用点。
    "apps/novel_common/lib/novel_common/author_visible/display_names_gen.ex"
  ]

  # 精确到 (文件, 值) 的豁免：这些字面量命中的不是被守护枚举，而是同名 token。
  # 只豁免该文件中的该值，同一文件其它枚举值仍受检查；每条附理由，避免整文件豁免。
  @value_exemptions [
    # OpenAI 兼容 /v1/models 响应的 JSON 字段名 "meta"，非 memory_class 枚举值。
    {"apps/novel_agent/lib/novel_agent/provider/openai_compatible.ex", "meta"},
    # turn id 前缀 ID.unique("turn")，非 source_type 枚举值。
    {"apps/novel_application/lib/novel_application/dialogue_gateway.ex", "turn"},
    {"apps/novel_application/lib/novel_application/dialogue_planning_service.ex", "turn"},
    # 章计划场次子槽 key（"转折"/"turn"），非 source_type 枚举值。
    {"apps/novel_domain/lib/novel_domain/chapter_plan_direction.ex", "turn"},
    # 运行 turn id 前缀 ID.unique("turn")，非 source_type 枚举值。
    {"apps/novel_application/lib/novel_application/agent_run_flows/tool_confirmation_run.ex", "turn"},
    # 作者审批审计决定的标签（CONFIRMED/CANCELLED 是 approval decision 值域，不是
    # behavior_status/mutation_status 字段写入）；对应字段 decision 由 ApprovalAudit 生成。
    {"apps/novel_application/lib/novel_application/approval_audit.ex", "CONFIRMED"},
    {"apps/novel_application/lib/novel_application/approval_audit.ex", "CANCELLED"},
    # direction_scope 的 "WORK" 是方向作用域标签，不是 memory_scope 枚举字段。
    {"apps/novel_application/lib/novel_application/dialogue_gateway.ex", "WORK"},
    {"apps/novel_persistence/lib/novel_persistence/chapter_plan_parser.ex", "turn"},
    # trace/event ref 的命名空间前缀（同函数还有 revision_base/tool_result 前缀），非 source_type 枚举值。
    {"apps/novel_application/lib/novel_application/agent_run_flows/prose_revision_from_findings.ex",
     "artifact"},
    # 伏笔账（promise）状态 OPEN，非 behavior_status 枚举值。
    {"apps/novel_application/lib/novel_application/ledger_adjudication_service.ex", "OPEN"},
    {"apps/novel_application/lib/novel_application/ledger_maintenance.ex", "OPEN"},
    {"apps/novel_domain/lib/novel_domain/ledger_entry.ex", "OPEN"},
    # work_direction_adoption 中 "turn" 是运行 ID 前缀、"WORK" 是方向作用域标签，
    # 非 source_type/memory_scope 枚举字段写入。
    {"apps/novel_application/lib/novel_application/work_direction_adoption.ex", "turn"},
    {"apps/novel_application/lib/novel_application/work_direction_adoption.ex", "WORK"}
  ]

  def run do
    forbidden = collect_forbidden_values()
    files = Path.wildcard("apps/novel_*/lib/**/*.ex")

    violations =
      files
      |> Enum.reject(&exempt?/1)
      |> Enum.flat_map(&scan(&1, forbidden))

    if violations == [] do
      IO.puts("✅ enum literal lint: clean (#{length(forbidden)} canonical values guarded)")
    else
      IO.puts("❌ enum literal lint: #{length(violations)} violation(s)")
      IO.puts("Use NovelFoundation.Enums.<Module>.<value>() instead of bare strings.")
      IO.puts("")
      Enum.each(violations, &IO.puts("  - #{&1}"))
      System.halt(1)
    end
  end

  defp collect_forbidden_values do
    @enum_files
    |> Enum.flat_map(fn path ->
      path
      |> File.read!()
      |> Jason.decode!()
      |> Map.fetch!("enum")
    end)
    |> Enum.uniq()

    # 去掉过短或与英文常用词冲突的值（如 "READY" / "RUNNING" 在 docstring 里很常见）
    # 保留完整白名单进 grep；命中后让人审。这里不去掉。
  end

  defp exempt?(path) do
    Enum.any?(@exempt_paths, &String.contains?(path, &1))
  end

  defp value_exempt?(file, value) do
    Enum.any?(@value_exemptions, fn {exempt_file, exempt_value} ->
      file == exempt_file and value == exempt_value
    end)
  end

  defp scan(file, forbidden) do
    content = File.read!(file)
    lines = String.split(content, "\n")

    lines
    |> Enum.with_index(1)
    |> Enum.flat_map(fn {line, lineno} -> scan_line(file, lineno, line, forbidden) end)
  end

  # 只查"双引号包起来的精确等值"——比如 "ASK_USER"、"TENTATIVE"
  # 不抓子串，不抓 docstring 里的 `ASK_USER` 反引号
  defp scan_line(file, lineno, line, forbidden) do
    # 跳过 Elixir 注释整行
    if String.match?(line, ~r/^\s*#/) do
      []
    else
      forbidden
      |> Enum.reject(&value_exempt?(file, &1))
      |> Enum.flat_map(fn value ->
        if String.contains?(line, ~s("#{value}")) do
          [
            "#{file}:#{lineno}: forbidden literal \"#{value}\" — use Enums.*.#{String.downcase(value)}()"
          ]
        else
          []
        end
      end)
    end
  end
end

LintEnumLiterals.run()
