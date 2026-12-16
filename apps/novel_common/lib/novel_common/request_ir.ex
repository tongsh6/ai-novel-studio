defmodule NovelCommon.RequestIR do
  @moduledoc """
  B71 CP2：Authoring Run Transcript / Request IR v1（VS-00L §3–§4）。

  契约：
  - AgentRun 是唯一运行事实源；本结构是每次 Provider 请求的内部中间表示。
  - HTTP body 只是 Provider 执行边界的投影；投影不是事实源。
  - 消息/工具/观察/校验/候选/作者出口/checkpoint 语义与不变量见 VS-00L §3–§5。

  `messages` 使用 map 列表（role/provenance/blocks/source_refs/versions），
  由 `RequestIR.Transcript.validate/1` 做数据边界校验；投影层不可见字段不进入 body。
  """

  @ir_version "authoring-request-ir/v1"

  alias NovelCommon.RequestIR.SystemEnvelope

  @run_fields ~w(run_id work_id workspace_id session_id parent_turn_ref profile_ref goal operation_kind)a
  @goal_fields ~w(text source_ref version)a

  @required_capabilities [
    :native_multi_turn,
    :tool_calls,
    :tool_results,
    :streaming,
    :structured_output,
    :usage
  ]

  defstruct ir_version: @ir_version,
            context_scope: :operation,
            run: %{},
            system: %{},
            messages: [],
            tools: [],
            projection: %{},
            refs: %{},
            supply: nil

  @type t :: %__MODULE__{
          ir_version: String.t(),
          context_scope: :session | :operation,
          run: map(),
          system: map(),
          messages: [map()],
          tools: [map()],
          projection: map(),
          refs: map(),
          supply:
            nil
            | %{
                base_refs: [map() | String.t()],
                observation_coverage: map(),
                active_base_index: non_neg_integer() | nil
              }
        }

  def required_capabilities, do: @required_capabilities

  @doc "构造 IR（只做 envelope；完整校验用 RequestIR.Transcript.validate/1）。"
  @spec new(map()) :: t()
  def new(attrs \\ %{}) do
    struct(
      __MODULE__,
      attrs
      |> Map.take([:run, :system, :messages, :tools, :projection, :refs, :context_scope])
      |> Map.update(:run, %{}, &run_envelope/1)
    )
  end

  @doc "Context ownership comes from the authoring constructor, not a model purpose or a run_id alone."
  def session_scope(run) do
    envelope = run_envelope(run)
    keys = [:workspace_id, :work_id, :session_id, :run_id]
    parent = envelope[:parent_turn_ref]

    valid_trigger =
      if envelope[:operation_kind] == "compaction",
        do: is_nil(parent),
        else: is_binary(parent) and parent != ""

    if valid_trigger and Enum.all?(keys, &(is_binary(envelope[&1]) and envelope[&1] != "")),
      do: :session,
      else: :operation
  end

  @doc "Read only the already selected messages; a source has no actual supply."
  def supplied_messages(%__MODULE__{supply: %{}, messages: messages}), do: messages

  @doc """
  canonical system envelope（VS-00L §3.2/§4）。

  产品身份只由 `SystemIdentity` 单一真源派生；调用方提供本次 run 的角色规则
  （`instructions` 或 `run_role`）与规则/协议版本引用（`constitution_version` /
  `output_protocol_version` / `output_schema_ref`，值来自各自唯一真源），不能自造
  身份引用。投影时身份正文、版本引用与角色规则形成稳定 system 前缀（§19.1）。
  """
  @spec system_envelope(keyword()) :: map()
  defdelegate system_envelope(opts \\ []), to: SystemEnvelope, as: :envelope

  @doc """
  canonical application_base 声明（VS-00L §3.2）。

  只声明应用数据职责与来源边界，不承载角色规则/输出协议——后者进入 system 前缀
  （2026-11-06 作者裁决 A）。目标/坐标/权限/预算/Base refs 由消息结构化字段与
  scope_update 给出。
  """
  @spec application_base_text() :: String.t()
  defdelegate application_base_text(), to: SystemEnvelope

  @doc "从运行快照提取 canonical 身份与目标；不携带运行时 struct、策略或执行函数。"
  @spec run_envelope(map()) :: map()
  def run_envelope(run) when is_map(run) do
    envelope = envelope_fields(run, @run_fields)

    case Map.fetch(envelope, :goal) do
      {:ok, goal} -> Map.put(envelope, :goal, goal_envelope(goal))
      :error -> envelope
    end
  end

  def run_envelope(_run), do: %{}

  defp goal_envelope(goal) when is_map(goal),
    do: goal |> envelope_fields(@goal_fields) |> json_value()

  defp goal_envelope(goal), do: goal

  defp envelope_fields(map, keys) do
    Enum.reduce(keys, %{}, fn key, result ->
      case Map.fetch(map, key) do
        {:ok, value} -> Map.put(result, key, value)
        :error -> copy_string_field(result, map, key)
      end
    end)
  end

  defp copy_string_field(result, map, key) do
    case Map.fetch(map, to_string(key)) do
      {:ok, value} -> Map.put(result, key, value)
      :error -> result
    end
  end

  @doc """
  IR 的 JSON 值边界：对象键规范为字符串，数组逐项保留，标量/结构体原样传递。

  构造器、投影与消费方只在数据进入 IR 时经过这里；不在这里做业务校验或
  字段裁剪。
  """
  @spec json_value(term()) :: term()
  def json_value(%_{} = struct), do: struct

  def json_value(value) when is_map(value),
    do: Map.new(value, fn {key, item} -> {json_key(key), json_value(item)} end)

  def json_value(value) when is_list(value), do: Enum.map(value, &json_value/1)
  def json_value(value), do: value

  defp json_key(key) when is_atom(key), do: Atom.to_string(key)
  defp json_key(key) when is_binary(key), do: key
  defp json_key(key) when is_integer(key), do: Integer.to_string(key)
  defp json_key(key) when is_float(key), do: :erlang.float_to_binary(key, [:compact])
  defp json_key(key), do: key

  @doc "构造一条 transcript 消息。"
  @spec message(atom() | String.t(), atom() | String.t(), [map()], map()) :: map()
  def message(role, provenance, blocks, extra \\ %{}) do
    extra =
      Enum.reduce([:versions, :provider_state], extra, fn key, acc ->
        case Map.fetch(acc, key) do
          {:ok, value} -> Map.put(acc, key, json_value(value))
          :error -> acc
        end
      end)

    Map.merge(
      %{
        role: to_string(role),
        provenance: to_string(provenance),
        blocks: List.wrap(blocks),
        source_refs: [],
        base_refs: [],
        versions: %{}
      },
      extra
    )
  end

  @doc "文本块。"
  def text_block(text) when is_binary(text), do: %{type: "text", text: text}

  @doc "assistant 工具调用块（call_id 关联后续 observation/validation）。"
  def tool_call_block(name, arguments, call_id, schema_version \\ "tools/v1") do
    %{
      type: "tool_call",
      call_id: call_id,
      name: to_string(name),
      arguments: json_value(arguments),
      schema_version: schema_version
    }
  end

  @doc "显式压缩 checkpoint 块（I-ART-7）。"
  def checkpoint_block(covers, source_refs, versions, omissions, summary) do
    %{
      type: "checkpoint",
      covers: covers,
      source_refs: source_refs,
      versions: json_value(versions),
      omissions: omissions,
      summary: summary
    }
  end

  def usage_streaming?(ir), do: Map.get(ir.projection, :usage_streaming, false) == true

  def call_ids(messages) do
    for message <- messages,
        block <- Map.get(message, :blocks, []),
        Map.get(block, :type) == "tool_call",
        do: Map.get(block, :call_id)
  end
end
