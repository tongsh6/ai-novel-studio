defmodule AiNovelStudio.MixProject do
  use Mix.Project

  def project do
    # Native Mix commands must not allocate an alternate environment by override.
    if Mix.env() not in [:dev, :test, :prod] do
      Mix.raise("Unsupported build environment; use dev, test or prod")
    end

    for name <- ["MIX_BUILD_PATH", "MIX_DEPS_PATH"],
        System.get_env(name) not in [nil, ""] do
      Mix.raise("#{name} must be unset; use the existing project build paths")
    end

    [
      apps_path: "apps",
      elixir: "~> 1.19",
      version: "0.1.0",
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
  # 仅正式版本 Tag CI 构建，产物在 _build/prod/rel/sidecar。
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
      test: [&prepare_regression/1, "test"],
      release: [&require_release_ci/1, "release"],
      "ecto.create": [&reject_storage_mutation/1],
      "ecto.drop": [&reject_storage_mutation/1],
      "ecto.setup": [&reject_storage_mutation/1],
      "ecto.reset": [&reject_storage_mutation/1],
      "check.cycles": "xref graph --format cycles --fail-above 0",
      check: [
        "compile --warnings-as-errors --force",
        "run --no-start scripts/arch_check.exs",
        "test apps/novel_agent/test apps/novel_application/test apps/novel_common/test apps/novel_domain/test apps/novel_foundation/test apps/novel_persistence/test apps/novel_telemetry/test apps/novel_web/test"
      ]
    ]
  end

  # A direct Mix release must obey the same admission as Tauri beforeBuild.
  # Delegate to the existing entry-point guard rather than duplicating policy.
  defp require_release_ci(_args) do
    {output, status} =
      System.cmd("bash", [Path.expand("scripts/build_sidecar.sh", __DIR__), "--check"],
        stderr_to_stdout: true
      )

    if status != 0, do: Mix.raise(String.trim(output))
    if Mix.env() != :prod, do: Mix.raise("Formal release requires MIX_ENV=prod")
  end

  defp prepare_regression(args) do
    if Mix.env() == :test and is_nil(System.get_env("NOVEL_DB_PATH")) and
         "--no-start" not in args do
      Mix.Task.run("app.config", Enum.filter(args, &(&1 == "--no-compile")))
      adapter = Application.fetch_env!(:novel_persistence, :database_admission)
      adapter.borrow_development!()
    end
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
      {:mix_audit, "~> 2.1", only: [:dev, :test], runtime: false}
    ]
  end
end
