defmodule NovelApplication.AuthoringTranscript do
  @moduledoc """
  B71 CP2：Authoring Run Transcript 的 application 层组装器（VS-00L §3–§5）。

  职责边界（ADR-0033 §6）：application 负责 AgentRun/transcript 与编排；IR/投影在
  `NovelCommon.RequestIR`；本模块只把 run 事实（Base、作者原话、模型 tool_call、
  真实观察、校验结果、作者出口）有序组装为 transcript，并产出 Request IR。

  不变量（可机械检查部分由 `RequestIR.validate/1` 承担）：
  - 作者原话独立消息、字节不变（I-ART-2）。
  - application_base 标记 application provenance（I-ART-3）。
  - 观察按 call_id 关联真实 tool_call，status 如实（I-ART-4）。
  - 校验失败作为 tool 原生结果回流，不追加 user 纠错（I-ART-5）。
  - observation_refs 只来自真实观察；used_refs ⊆ base_refs ∪ observation_refs（I-ART-9）。

  本模块不发起 provider 调用、不执行工具、不写库；执行与真实页面证据归 CP3 首个消费者。
  """

  alias NovelApplication.AuthoringTranscript.Codec
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Compaction
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelCommon.RequestIR.Projection
  alias NovelCommon.RequestIR.Scope

  @type t :: %{
          run: map(),
          system: map(),
          messages: [map()],
          tools: [map()],
          base_refs: [map()],
          observation_refs: [map()],
          used_refs: [String.t()],
          projection: map(),
          call_ids: [String.t()]
        }

  @doc """
  创建 transcript 骨架：application_base + 可选的作者原话。

  opts:
  - `:base_text`（必须）应用提供的 Base 说明文本
  - `:author_text` 本轮作者原话（字节不变）；应用续行 goal 可为 nil
  - `:allow_authorless` 无作者 turn 的续行允许省略 user，默认 false
  - `:author_turn_ref` 作者消息来源
  - `:author_turn` 作者回合元数据（origin/question_ref）
  - `:initial_scope` 首次快照的实际 scope（`content`/`versions`/`source_refs`）；
    存在时按 application_base → scope_update → user 一次构造，无该选项维持原语义
  - `:base_refs` 应用主动提供的 refs
  - `:tools` run 角色工具目录（`RequestIR` 期望的 tool_spec 形状）
  - `:projection` 投影配置（默认空；目标由实际 adapter 显式选择）
  """
  @spec new(map(), keyword()) :: t()
  def new(run, opts) when is_map(run) do
    base_text = Keyword.fetch!(opts, :base_text)
    base_refs = Keyword.get(opts, :base_refs, [])
    initial_scope = Keyword.get(opts, :initial_scope)
    base_text_refs = if is_nil(initial_scope), do: base_refs, else: []

    messages =
      [
        RequestIR.message(:application_base, :application, [RequestIR.text_block(base_text)], %{
          source_refs: base_refs,
          base_refs: base_text_refs
        })
      ] ++
        initial_scope_messages(initial_scope, base_refs) ++ author_messages(opts)

    %{
      run: RequestIR.run_envelope(run),
      system: Keyword.get(opts, :system, %{}),
      messages: messages,
      tools: Keyword.get(opts, :tools, []),
      base_refs: base_refs,
      observation_refs: [],
      used_refs: [],
      projection: Keyword.get(opts, :projection, %{}),
      call_ids: []
    }
  end

  defp initial_scope_messages(nil, _base_refs), do: []

  defp initial_scope_messages(
         %{content: content, versions: versions, source_refs: source_refs},
         base_refs
       ),
       do: [scope_message(content, versions, source_refs, base_refs)]

  defp author_messages(opts) do
    case RequestIR.author_input_messages(
           Keyword.get(opts, :author_text),
           Keyword.get(opts, :author_turn_ref)
         ) do
      {:ok, []} ->
        if Keyword.get(opts, :allow_authorless, false),
          do: [],
          else: raise(ArgumentError, "author_text is required for an authoring run")

      {:ok, [message]} ->
        [put_author_turn_origin(message, Keyword.get(opts, :author_turn))]

      {:error, :invalid_author_input} ->
        raise ArgumentError, "invalid_author_input"
    end
  end

  @doc "追加模型产出的 assistant 消息（可见叙事 + 可选 tool_call 与 Provider 私有回放数据）。"
  @spec append_assistant(t(), String.t(), [map()], map()) :: t()
  def append_assistant(transcript, narrative, tool_calls \\ [], provider_state \\ %{}) do
    blocks =
      case {narrative, tool_calls} do
        {"", []} -> []
        {"", calls} -> calls
        {text, calls} -> [RequestIR.text_block(text) | calls]
      end

    if blocks == [] and provider_state == %{} do
      transcript
    else
      message = RequestIR.message(:assistant, :model, blocks, %{provider_state: provider_state})
      call_ids = Enum.map(tool_calls, &Map.get(&1, :call_id))

      %{
        transcript
        | messages: transcript.messages ++ [message],
          call_ids: transcript.call_ids ++ call_ids
      }
    end
  end

  @checkpoint_version "authoring-transcript/v1"

  @doc """
  transcript 结构 codec 版本（checkpoint/restore 的 `version` 字段）。

  这是 application 内存结构的 JSON codec 版本，不是会话 canonical 的持久化格式
  版本；后者由 `NovelApplication.AuthoringCheckpoint.format_version/0`（持久层
  `AuthoringSessionLog`）唯一持有。
  """
  @spec checkpoint_version() :: String.t()
  def checkpoint_version, do: @checkpoint_version

  @doc "追加版本化 scope 更新；初始 Base 和既有消息永远不变。"
  @spec append_scope_update(t(), map(), map(), [map()], [map()]) :: t()
  def append_scope_update(transcript, content, versions, source_refs, base_refs)
      when is_map(content) and is_list(source_refs) and is_list(base_refs) do
    message = scope_message(content, versions, source_refs, base_refs)

    %{
      transcript
      | messages: transcript.messages ++ [message],
        base_refs: Enum.uniq(transcript.base_refs ++ base_refs)
    }
  end

  defp scope_message(content, versions, source_refs, base_refs) do
    RequestIR.message(:scope_update, :application, [RequestIR.scope_block(content)], %{
      versions: versions,
      source_refs: source_refs,
      base_refs: base_refs
    })
  end

  @doc "追加新的作者 turn；同一 turn 重复构造保持幂等，作者字节不被改写。"
  @spec append_author_turn(t(), String.t(), String.t()) :: t()
  def append_author_turn(transcript, author_text, turn_ref, opts \\ []) do
    case record_author_turn(transcript, author_text, turn_ref, opts) do
      {:ok, updated} -> updated
      {:error, reason} -> raise ArgumentError, Atom.to_string(reason)
    end
  end

  @doc "以真实来源追加作者原文；相同身份的不同字节返回冲突。"
  @spec record_author_turn(t(), String.t(), String.t(), keyword()) ::
          {:ok, t()} | {:error, :author_input_conflict | :invalid_author_input}
  def record_author_turn(transcript, author_text, turn_ref, opts) do
    existing = Enum.find(transcript.messages, &(&1.role == "user" and author_ref(&1) == turn_ref))

    case {RequestIR.author_input_messages(author_text, turn_ref), existing} do
      {{:ok, [raw]}, nil} ->
        message = put_author_turn_origin(raw, Keyword.get(opts, :author_turn))
        {:ok, %{transcript | messages: transcript.messages ++ [message]}}

      {{:ok, [_]}, previous} ->
        if Projection.text_of(previous.blocks) == author_text,
          do: {:ok, transcript},
          else: {:error, :author_input_conflict}

      _ ->
        {:error, :invalid_author_input}
    end
  end

  # 回答回合来源：写入消息元数据供回放/审计区分「回答」与普通作者请求；
  # 不改变消息文本与 Provider 投影（投影只读取 role/blocks）。
  defp put_author_turn_origin(message, nil), do: message

  defp put_author_turn_origin(message, %{} = author_turn) do
    Map.put(message, :author_turn, %{
      "origin" =>
        to_string(Map.get(author_turn, :origin) || Map.get(author_turn, "origin") || ""),
      "question_ref" =>
        to_string(
          Map.get(author_turn, :question_ref) || Map.get(author_turn, "question_ref") || ""
        )
    })
  end

  @doc "当前生效的主动 scope；观察资格/计划读取不是主动范围。"
  @spec current_scope(t() | RequestIR.t()) ::
          %{content: map(), versions: map(), source_refs: [map()], base_refs: [map()]} | nil
  def current_scope(%RequestIR{supply: %{}} = request),
    do: scope_content(Scope.active_supply(request))

  def current_scope(%{messages: messages, run: run}),
    do: scope_content(Scope.current_base_supply(messages, run[:run_id]))

  defp scope_content(
         %{role: "scope_update", blocks: [%{type: "scope", content: content}]} = message
       ) do
    %{
      content: content,
      versions: Map.get(message, :versions, %{}),
      source_refs: Map.get(message, :source_refs, []),
      base_refs: Map.get(message, :base_refs, [])
    }
  end

  defp scope_content(_message), do: nil

  defp author_ref(message) do
    case Map.get(message, :source_refs, []) do
      [%{ref: ref} | _] -> ref
      _ -> nil
    end
  end

  @doc "从 JSON 检查点恢复 canonical transcript；只校验和重建，不调用 Provider。"
  @spec restore(map()) :: {:ok, t()} | {:error, term()}
  def restore(%{"version" => @checkpoint_version, "transcript" => data}) when is_map(data),
    do: restore_transcript(data)

  def restore(%{version: @checkpoint_version, transcript: data}) when is_map(data),
    do: restore_transcript(data)

  def restore(_), do: {:error, :unsupported_transcript_checkpoint}

  defp restore_transcript(data) do
    with {:ok, transcript} <- Codec.decode_transcript(data),
         {:ok, ir} <- to_request_ir(transcript) do
      from_request_ir(ir)
    end
  end

  @doc """
  追加只读观察（真实工具查询结果，按 call_id 关联）。

  `observation` 至少含 `:status`（ok/partial/truncated/unavailable/stale）；可含
  `:source_refs`、`:versions`、`:coverage`、`:omissions`、`:next_offset`、`:content`。
  来源 refs 同步进入 observation_refs，供 `used_refs` 越界校验（I-ART-9）。
  """
  @spec append_observation(t(), String.t(), map()) :: t()
  def append_observation(transcript, call_id, observation) when is_binary(call_id) do
    block = RequestIR.observation_block(call_id, observation)

    message =
      RequestIR.message(:tool, :tool_result, [block], %{
        source_refs: Map.get(block, :source_refs, [])
      })

    observation_refs =
      Map.get(block, :source_refs, []) ++ observation_identities(block)

    %{
      transcript
      | messages: transcript.messages ++ [message],
        observation_refs: transcript.observation_refs ++ observation_refs
    }
  end

  @doc "沿 RequestIR 追加原生工具校验或同源响应拒收，不追加作者纠错输入。"
  @spec append_validation(t(), String.t() | map(), String.t(), String.t(), map(), map()) :: t()
  def append_validation(
        transcript,
        subject,
        status,
        reason_code,
        detail \\ %{},
        receipt_context \\ %{}
      ) do
    with {:ok, ir} <- to_request_ir(transcript),
         ir =
           RequestIR.append_validation_result(
             ir,
             subject,
             status,
             reason_code,
             detail,
             receipt_context
           ),
         {:ok, restored} <- from_request_ir(ir) do
      restored
    end
  end

  @doc "追加一次真实 Provider 响应，保留原生工具调用及无效参数原文供校验纠错。"
  @spec append_provider_result(t(), map()) :: t()
  def append_provider_result(transcript, result) do
    with {:ok, ir} <- to_request_ir(transcript),
         {ir, _result} <- RequestIR.append_assistant_result(ir, result),
         {:ok, restored} <- from_request_ir(ir) do
      restored
    end
  end

  @doc "从跨层 Request IR 恢复 application canonical transcript，不调用 Provider。"
  @spec from_request_ir(RequestIR.t()) :: {:ok, t()} | {:error, term()}
  def from_request_ir(%RequestIR{} = ir) do
    with :ok <- RequestIR.validate(ir) do
      {:ok,
       %{
         run: ir.run,
         system: system_run_rules(ir.system),
         messages: Enum.map(ir.messages, &MessageCoverage.strip(&1, Map.get(ir.run, :run_id))),
         tools: ir.tools,
         base_refs: Map.get(ir.refs, :base_refs, []),
         observation_refs: Map.get(ir.refs, :observation_refs, []),
         used_refs: Map.get(ir.refs, :used_refs, []),
         projection: ir.projection,
         call_ids: RequestIR.call_ids(ir.messages)
       }}
    end
  end

  @doc "追加作者出口（机器消息链结束；不投影为 provider 消息）。"
  @spec append_author_exit(t(), String.t(), map()) :: t()
  def append_author_exit(transcript, kind, refs \\ %{}) do
    block = RequestIR.author_exit_block(kind, refs)
    message = RequestIR.message(:author_exit, :application, [block])
    %{transcript | messages: transcript.messages ++ [message]}
  end

  @doc "追加按调用号绑定的压缩事件；canonical 原文保留，只有 Provider 投影折叠历史。"
  @spec compact(t(), map(), [map()], map(), [String.t()], String.t()) ::
          {:ok, t()} | {:error, term()}
  def compact(transcript, covers, source_refs, versions, omissions, summary, discussion \\ nil) do
    with :ok <- Compaction.require_selection(covers) do
      block =
        RequestIR.checkpoint_block(covers, source_refs, versions, omissions, summary, discussion)

      checkpoint = RequestIR.message(:checkpoint, :application, [block])

      if checkpoint in transcript.messages,
        do: {:ok, transcript},
        else: append_compaction(transcript, checkpoint)
    end
  end

  defp append_compaction(transcript, checkpoint) do
    compacted = %{transcript | messages: transcript.messages ++ [checkpoint]}

    with {:ok, _ir} <- to_request_ir(compacted) do
      {:ok, compacted}
    end
  end

  @doc "声明模型对来源的使用（机械校验 ⊆ Base ∪ 观察）。"
  @spec declare_used_refs(t(), [String.t()]) :: t()
  def declare_used_refs(transcript, refs) when is_list(refs) do
    %{transcript | used_refs: refs}
  end

  @doc "组装 Request IR v1（校验在 `RequestIR.validate/1` 与调用方一起完成）。"
  @spec to_request_ir(t(), keyword()) :: {:ok, RequestIR.t()} | {:error, term()}
  def to_request_ir(transcript, opts \\ []) do
    ir =
      RequestIR.new(%{
        run: transcript.run,
        system: system_envelope(transcript.system),
        context_scope: RequestIR.session_scope(transcript.run),
        messages: MessageCoverage.annotate(transcript.messages, transcript.run),
        tools: transcript.tools,
        projection: Map.merge(transcript.projection, Map.new(opts)),
        refs: %{
          base_refs: transcript.base_refs,
          observation_refs: transcript.observation_refs,
          used_refs: transcript.used_refs
        }
      })

    case RequestIR.validate(ir) do
      :ok -> {:ok, ir}
      error -> error
    end
  end

  # 产品身份（SystemIdentity 真源）是运行时常量，不随 transcript/checkpoint 持久化；
  # 持久化与恢复保留当前操作的角色规则和版本原字节，不重新组合共享规则。
  @system_run_fields [
    :instructions,
    :run_role,
    :constitution_version,
    :output_protocol_version,
    :output_schema_ref
  ]

  @doc "只保留当前操作 system 规则（checkpoint 编码用；不含动态 system 文本）。"
  def system_run_rules(system) when is_map(system) do
    Map.take(system, @system_run_fields)
  end

  def system_run_rules(_system), do: %{}

  defp system_envelope(system) when is_map(system) do
    RequestIR.system_envelope(
      instructions: system_field(system, :instructions),
      run_role: system_field(system, :run_role),
      constitution_version: system_field(system, :constitution_version),
      output_protocol_version: system_field(system, :output_protocol_version),
      output_schema_ref: system_field(system, :output_schema_ref)
    )
  end

  defp system_envelope(_system), do: RequestIR.system_envelope()

  defp system_field(system, key), do: Map.get(system, key) || Map.get(system, to_string(key))

  # 父观察的 source_refs 已在聚合时去重；这里只从真实 observation payload 收集
  # 身份（直接为自身，计划聚合为一层叶），不重复派生叶来源。
  defp observation_identities(block) do
    block
    |> RequestIR.observation_payloads()
    |> Enum.map(&observation_ref(content_of(&1)))
    |> Enum.reject(&is_nil/1)
  end

  defp content_of(map), do: Map.get(map, :content) || Map.get(map, "content")

  defp observation_ref(%{} = content),
    do: Map.get(content, :observation_ref) || Map.get(content, "observation_ref")

  defp observation_ref(_content), do: nil
end
