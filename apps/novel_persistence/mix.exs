defmodule NovelPersistence.MixProject do
  use Mix.Project

  def project do
    [
      app: :novel_persistence,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.19",
      test_coverage: [tool: ExCoveralls],
      elixirc_paths: elixirc_paths(Mix.env()),
      aliases: aliases(),
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  defp aliases do
    [
      "ecto.create": [&reject_storage_mutation/1],
      "ecto.drop": [&reject_storage_mutation/1],
      "ecto.setup": [&reject_storage_mutation/1],
      "ecto.reset": [&reject_storage_mutation/1]
    ]
  end

  defp reject_storage_mutation(_args) do
    Mix.raise("Database creation/reset is not a Mix default. Use an explicitly approved resource owner.")
  end

  def application do
    [
      extra_applications: [:logger],
      mod: {NovelPersistence.Application, []}
    ]
  end

  defp deps do
    [
      {:novel_foundation, in_umbrella: true},
      {:novel_common, in_umbrella: true},
      {:novel_telemetry, in_umbrella: true},
      {:novel_domain, in_umbrella: true},
      {:decimal, "~> 3.0", override: true},
      {:ecto, "~> 3.13"},
      {:ecto_sql, "~> 3.13"},
      {:ecto_sqlite3, "~> 0.22"},
      {:jason, "~> 1.4"},
      {:excoveralls, "~> 0.18", only: :test, runtime: false}
    ]
  end
end
