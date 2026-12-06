defmodule NovelApplication.SessionHistory do
  @moduledoc """
  会话级 canonical 历史（`AuthoringSessionLog`）与 `NovelCommon.RequestIR` 的唯一装配边界。
  负责加载历史、构造最小可信底座（元原则 §2.4）、显式有界压缩与追加落库。
  """

  alias NovelApplication.{ContextPressure, ReadingProjectionService, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelPersistence.AuthoringSessionLog

  @main_agent_instructions """
  你是 AI Novel Studio 的统一主创作 Agent，直接与作者在长篇小说工作台中协同创作。

  工作准则：
  1. 信息按需探索：你默认只看到作品标题、章节数与当前坐标。需要设定、大纲、人物、伏笔、规则或已采纳正文时，主动调用 read_archive / read_chapter / search_prose 查证，绝不编造作品里未读到的事实。
  2. 先暂定后采纳：你产出的所有正文、大纲、人物、世界观设定与作品概况都必须通过 propose_* 或 register_author_content 工具以 TENTATIVE 候选交付作者裁决；你没有任何直接写入正式作品事实的工具。
  3. 尊重作者原文：作者直接给出希望登记的正文、人物或设定时，优先保留作者原文语义，不要擅自改写。
  4. 清晰直截了当：只在存在真实分歧或关键信息缺失时使用 ask_author 向作者提问；常规推进直接给出高质量建议或候选，并在最终答复中简洁说明完成了什么。
  """

  @doc "加载整条会话的 canonical 消息列表，并还原为 RequestIR 认可的结构化消息。"
  @spec load_messages(String.t(), String.t()) :: [map()]
  def load_messages(work_id, session_id) when is_binary(work_id) and is_binary(session_id) do
    work_id
    |> AuthoringSessionLog.fetch_session_messages(session_id)
    |> Enum.map(&hydrate_message/1)
  end

  @doc "持久化本轮新增的 canonical 消息（只追加，不改写历史）。"
  @spec persist_messages(map(), [map()], map()) :: {:ok, non_neg_integer()} | {:error, term()}
  def persist_messages(scope, messages, header \\ %{}) do
    stripped = Enum.map(messages, &MessageCoverage.strip/1)
    AuthoringSessionLog.append_messages(scope, stripped, header)
  end

  @doc "构造最小可信底座的 scope_update 消息（仅作品标识、书名、章节数与当前坐标）。"
  @spec minimal_base_messages(String.t(), String.t()) :: [map()]
  def minimal_base_messages(work_id, turn_id) when is_binary(work_id) do
    profile = WorkArchiveService.profile(work_id)
    stats = WorkArchiveService.stats(work_id)
    coord = ReadingProjectionService.current_writing_coordinate(work_id)

    work_ref = "work:#{work_id}"

    facts = %{
      "work" => %{
        "ref" => work_ref,
        "work_id" => work_id,
        "title" => profile[:title] || "未命名作品",
        "genre" => profile[:genre],
        "chapter_count" => stats.chapters,
        "accepted_words" => stats.words_total
      },
      "writing_coordinate" => coord
    }

    [
      RequestIR.message(:application_base, :application, [
        RequestIR.text_block(RequestIR.application_base_text())
      ]),
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.scope_block(%{
            "work_id" => work_id,
            "turn_id" => turn_id,
            "facts" => facts
          })
        ],
        %{
          source_refs: [%{ref: work_ref}],
          base_refs: [%{ref: work_ref}]
        }
      )
    ]
  end

  @doc "从当前会话历史与工具目录构造 canonical RequestIR。"
  @spec build_request_ir(map(), [map()], [map()], keyword()) :: RequestIR.t()
  def build_request_ir(run_scope, messages, tools, opts \\ []) do
    tool_choice = Keyword.get(opts, :tool_choice, if(tools == [], do: "none", else: "auto"))
    base_refs = messages |> Enum.flat_map(&Map.get(&1, :base_refs, [])) |> Enum.uniq()

    RequestIR.new(%{
      context_scope: RequestIR.session_scope(run_scope),
      run: run_scope,
      system:
        RequestIR.system_envelope(
          run_role: "authoring_agent",
          instructions: @main_agent_instructions
        ),
      messages: messages,
      tools: tools,
      refs: %{base_refs: base_refs, observation_refs: [], used_refs: []},
      projection: %{tool_choice: tool_choice}
    })
  end

  @doc """
  基于当前消息估算决定是否追加显式压缩 checkpoint（保留最近 `keep_recent` 条消息及全部作者原话，
  将较早的完整工具交换压缩为一条 checkpoint 块，原文永久保留）。
  """
  @spec maybe_compact([map()], keyword()) :: {boolean(), [map()], [map()]}
  def maybe_compact(messages, opts \\ []) when is_list(messages) do
    force? = Keyword.get(opts, :force, false)
    auto_cfg = Application.get_env(:novel_application, :auto_maintenance, [])
    enabled? = Keyword.get(auto_cfg, :enabled, false)
    keep_recent = Keyword.get(opts, :keep_recent, Keyword.get(auto_cfg, :keep_recent_items, 6))
    provider = Keyword.get(opts, :provider)

    if force? or (enabled? and over_maintenance_threshold?(messages, provider)) do
      compact_tool_exchanges(messages, keep_recent)
    else
      {false, messages, []}
    end
  end

  defp over_maintenance_threshold?(messages, provider) do
    window = ContextPressure.window(provider && to_string(provider))
    approx_tokens = messages |> Jason.encode!() |> byte_size() |> div(3)
    approx_tokens >= trunc(window * 0.70)
  end

  defp compact_tool_exchanges(messages, keep_recent) do
    cutoff = max(length(messages) - keep_recent, 0)
    older = Enum.take(messages, cutoff)

    already_covered =
      messages
      |> Enum.flat_map(fn msg ->
        for %{type: "checkpoint", covers: %{call_ids: ids}} <- Map.get(msg, :blocks, []),
            id <- ids,
            do: id
      end)
      |> MapSet.new()

    completed_older_calls =
      older
      |> RequestIR.call_ids()
      |> Enum.filter(fn cid ->
        not MapSet.member?(already_covered, cid) and
          has_result_for?(older, cid)
      end)
      |> Enum.uniq()

    if completed_older_calls == [] do
      {false, messages, []}
    else
      refs =
        older
        |> Enum.flat_map(fn msg ->
          for %{type: "observation", call_id: cid, source_refs: srefs} <-
                Map.get(msg, :blocks, []),
              cid in completed_older_calls,
              ref <- srefs,
              do: ref
        end)
        |> Enum.uniq()

      summary =
        "已整理较早的 #{length(completed_older_calls)} 次只读查阅与提案工具交换（涉及 #{length(refs)} 处引用），原文仍保留在会话记录中。"

      checkpoint_msg =
        RequestIR.message(:checkpoint, :application, [
          RequestIR.checkpoint_block(
            %{call_ids: completed_older_calls, message_refs: []},
            refs,
            %{},
            ["较早工具详细输出已折叠，如需核实可再次调用只读工具查阅。"],
            summary
          )
        ])

      {true, messages ++ [checkpoint_msg], [checkpoint_msg]}
    end
  end

  defp has_result_for?(messages, call_id) do
    Enum.any?(messages, fn
      %{role: "tool", blocks: blocks} ->
        Enum.any?(blocks, &(Map.get(&1, :call_id) == call_id))

      _ ->
        false
    end)
  end

  # ── Hydration from JSON storage ───────────────────────────────

  defp hydrate_message(msg) when is_map(msg) do
    %{
      role: to_string(fetch(msg, :role) || "user"),
      provenance: to_string(fetch(msg, :provenance) || "author"),
      blocks: msg |> fetch(:blocks) |> List.wrap() |> Enum.map(&hydrate_block/1),
      source_refs: msg |> fetch(:source_refs) |> List.wrap() |> Enum.map(&hydrate_ref/1),
      base_refs: msg |> fetch(:base_refs) |> List.wrap() |> Enum.map(&hydrate_ref/1),
      versions: fetch(msg, :versions) || %{}
    }
    |> maybe_put(:provider_state, fetch(msg, :provider_state))
  end

  defp hydrate_block(block) when is_map(block) do
    case to_string(fetch(block, :type) || "") do
      "text" ->
        %{type: "text", text: to_string(fetch(block, :text) || "")}

      "scope" ->
        %{type: "scope", content: fetch(block, :content) || %{}}

      "tool_call" ->
        %{
          type: "tool_call",
          call_id: to_string(fetch(block, :call_id) || ""),
          name: to_string(fetch(block, :name) || ""),
          arguments: fetch(block, :arguments) || %{},
          schema_version: to_string(fetch(block, :schema_version) || "tools/v1")
        }

      "observation" ->
        %{
          type: "observation",
          call_id: to_string(fetch(block, :call_id) || ""),
          status: to_string(fetch(block, :status) || "ok"),
          source_refs: block |> fetch(:source_refs) |> List.wrap() |> Enum.map(&hydrate_ref/1),
          versions: fetch(block, :versions) || %{},
          coverage: fetch(block, :coverage) || %{},
          omissions: block |> fetch(:omissions) |> List.wrap(),
          next_offset: fetch(block, :next_offset),
          content: fetch(block, :content) || %{},
          retryable: fetch(block, :retryable),
          budget_after: fetch(block, :budget_after)
        }

      "validation_result" ->
        %{
          type: "validation_result",
          call_id: to_string(fetch(block, :call_id) || ""),
          status: to_string(fetch(block, :status) || "passed"),
          reason_code: to_string(fetch(block, :reason_code) || "ok"),
          detail: fetch(block, :detail) || %{},
          retryable: fetch(block, :retryable),
          budget_after: fetch(block, :budget_after)
        }

      "tentative_artifact" ->
        %{
          type: "tentative_artifact",
          artifact_type: to_string(fetch(block, :artifact_type) || ""),
          items: block |> fetch(:items) |> List.wrap(),
          adoption_required: true
        }

      "author_exit" ->
        %{
          type: "author_exit",
          kind: to_string(fetch(block, :kind) || ""),
          refs: fetch(block, :refs) || %{}
        }

      "checkpoint" ->
        covers = fetch(block, :covers) || %{}

        %{
          type: "checkpoint",
          covers: %{
            call_ids: covers |> fetch(:call_ids) |> List.wrap(),
            message_refs:
              covers |> fetch(:message_refs) |> List.wrap() |> Enum.map(&hydrate_selector/1)
          },
          source_refs: block |> fetch(:source_refs) |> List.wrap() |> Enum.map(&hydrate_ref/1),
          versions: fetch(block, :versions) || %{},
          omissions: block |> fetch(:omissions) |> List.wrap(),
          summary: to_string(fetch(block, :summary) || "")
        }

      other ->
        %{type: other}
    end
  end

  defp hydrate_selector(sel) when is_map(sel) do
    %{
      run_id: fetch(sel, :run_id),
      run_sequence: fetch(sel, :run_sequence),
      role: fetch(sel, :role),
      source_refs: sel |> fetch(:source_refs) |> List.wrap(),
      versions: fetch(sel, :versions) || %{}
    }
  end

  defp hydrate_ref(%{"ref" => ref} = map), do: Map.put(map, :ref, ref)
  defp hydrate_ref(ref), do: ref

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, key, val), do: Map.put(map, key, val)

  defp fetch(map, key) when is_map(map),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))
end
