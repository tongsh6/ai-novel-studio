defmodule AiNovelStudio.MixProject do
  use Mix.Project

  def project do
    [
      apps_path: "apps",
      elixir: "~> 1.19",
      version: "0.1.0",
      test_coverage: [tool: ExCoveralls],
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      dialyzer: dialyzer(),
      releases: releases()
    ]
  end

  # 各 app 的 `lib/mix/tasks/*.ex` 里会调用 `Mix.*` API，但默认 PLT 不包含 :mix
  # 应用，导致 dialyzer 把 `Mix.Task.run/1` 等报成 unknown_function，并因拿不到
  # `Mix.Task` behaviour 信息报 callback_info_missing。把 :mix 应用加入 PLT 修复。
  defp dialyzer do
    [
      plt_add_apps: [:mix]
    ]
  end

  # 桌面应用 sidecar 后端：把整条 umbrella 生产链路（novel_web 顶层入口 + 全部
  # downstream app + ERTS）组装成一个自包含 release，由 Tauri 作为 sidecar 启动。
  # 用 `MIX_ENV=prod mix release sidecar` 构建，产物在 _build/prod/rel/sidecar。
  # 详见 docs/design/tech-stack/05-desktop.md。
  defp releases do
    [
      sidecar: [
        applications: [
          novel_foundation: :permanent,
          novel_common: :permanent,
          novel_telemetry: :permanent,
          novel_domain: :permanent,
          novel_persistence: :permanent,
          novel_agent: :permanent,
          novel_application: :permanent,
          novel_web: :permanent
        ],
        include_executables_for: [:unix, :windows],
        strip_beams: true
      ]
    ]
  end

  def cli do
    [
      preferred_envs: [check: :test]
    ]
  end

  defp aliases do
    [
      "ecto.create": [&reject_storage_mutation/1],
      "ecto.drop": [&reject_storage_mutation/1],
      "ecto.setup": [&reject_storage_mutation/1],
      "ecto.reset": [&reject_storage_mutation/1],
      check: [
        # 增量编译会用 manifest 跳过未变文件，从而漏掉既有文件里的编译警告
        # （2026-11-08 实测：`sse_stream/result.ex` 的重复 clause 在增量编译下
        # 不告警、干净编译下 `--warnings-as-errors` 直接失败）。零警告门禁必须
        # 覆盖全部文件，故这里强制全量编译；测试与其它门禁仍在后续步骤。
        "compile --warnings-as-errors --force",
        "codegen.enums --check",
        "codegen.author_visible --check",
        "run --no-start scripts/lint_enum_literals.exs",
        "xref graph --format cycles --label compile-connected --fail-above 0",
        "test apps/novel_agent/test apps/novel_application/test apps/novel_common/test apps/novel_domain/test apps/novel_foundation/test apps/novel_persistence/test apps/novel_telemetry/test apps/novel_web/test",
        "run --no-start scripts/arch_check.exs",
        "run --no-start scripts/adr_trace.exs",
        # 2026-11-07 作者裁决：I-CACHE-1（含三 wire 投影）加入本地 mix check，
        # 提交前即可发现稳定前缀回归；CI 仍按 scenario invariants step 强制。
        # `mix check` 经 preferred_envs 在 test env 执行，故此处直接 run。
        "run scripts/scenario_invariants/run_icache_prefix.exs"
      ]
    ]
  end

  defp reject_storage_mutation(_args) do
    Mix.raise(
      "Database creation/reset is not a Mix default. Use an explicitly approved resource owner."
    )
  end

  # Dependencies listed here are available only for this
  # project and cannot be accessed from applications inside
  # the apps folder.
  #
  # Run "mix help deps" for examples and options.
  defp deps do
    [
      {:dialyxir, "~> 1.4", only: [:dev, :test], runtime: false},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:sobelow, "~> 0.14.1", only: [:dev, :test], runtime: false},
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false},
      {:excoveralls, "~> 0.18", only: :test, runtime: false}
    ]
  end
end
