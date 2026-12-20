defmodule NovelAgent.Provider.TimeoutPolicy do
  @moduledoc """
  Gateway 为每次模型调用解析连接、流式静默窗口和可选总时限。
  持续收到数据的长篇生成默认没有总时限。探活和容量查询单独使用短窗口。
  """

  @type profile :: :local | :hosted
  @type t :: %__MODULE__{
          provider: atom(),
          profile: profile(),
          connect_ms: pos_integer(),
          response_ms: pos_integer(),
          deadline_ms: pos_integer() | nil
        }

  defstruct [:provider, :profile, :connect_ms, :response_ms, :deadline_ms]

  @local_providers [:lmstudio, :strata, :splash]
  @response_ms %{local: 900_000, hosted: 300_000}

  @spec resolve(atom(), keyword(), keyword()) :: t()
  def resolve(provider, config, opts \\ []) when is_atom(provider) and is_list(config) do
    env = Keyword.get(opts, :env)
    profile = if provider in @local_providers, do: :local, else: :hosted

    %__MODULE__{
      provider: provider,
      profile: profile,
      connect_ms:
        positive(config[:connect_timeout]) ||
          positive(env_get(env, provider_env(provider, "CONNECT_TIMEOUT_MS"))) || 15_000,
      response_ms:
        positive(config[:response_timeout]) ||
          positive(env_get(env, provider_env(provider, "RESPONSE_TIMEOUT_MS"))) ||
          positive(env_get(env, provider_env(profile, "RESPONSE_TIMEOUT_MS"))) ||
          Map.fetch!(@response_ms, profile),
      deadline_ms:
        deadline([
          config[:deadline_timeout],
          env_get(env, provider_env(provider, "DEADLINE_TIMEOUT_MS")),
          env_get(env, provider_env(profile, "DEADLINE_TIMEOUT_MS"))
        ])
    }
  end

  @spec probe_timeout() :: pos_integer()
  def probe_timeout, do: 15_000

  # 显式关闭优先于分组配置，无效值则继续查找有效配置。
  defp deadline([]), do: nil
  defp deadline([off | _]) when off in [0, "0", "off", "disabled"], do: nil
  defp deadline([value | rest]), do: positive(value) || deadline(rest)

  defp provider_env(provider, suffix) do
    prefix = provider |> Atom.to_string() |> String.upcase()
    "NOVEL_#{prefix}_#{suffix}"
  end

  defp env_get(nil, key), do: System.get_env(key)
  defp env_get(env, key) when is_map(env), do: Map.get(env, key)

  defp positive(value) when is_integer(value) and value > 0, do: value

  defp positive(value) when is_binary(value) do
    case Integer.parse(String.trim(value)) do
      {int, ""} when int > 0 -> int
      _ -> nil
    end
  end

  defp positive(_value), do: nil
end
