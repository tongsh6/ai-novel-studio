defmodule NovelApplication.AgentTools do
  @moduledoc """
  统一主 Agent 的原生工具目录与执行器。

  严格边界：
  - 只读工具（`read_archive` / `read_chapter` / `search_prose`）强制绑定当前 `work_id`；
  - 提案工具（`propose_*` / `register_author_content`）只产出 `TENTATIVE` 候选，绝不直接写入正式作品表；
  - `ask_author` 交付问题；只有 `wait_for_author` 请求当前 Run 等待真实答复；
  - 绝不向模型暴露任何采纳或直接写 canon 的工具。
  """

  alias NovelApplication.{ReadingProjectionService, SessionHistory, WorkArchiveService}
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.ID
  alias NovelPersistence.ProseSearchRepo

  alias NovelDomain.ProseRevision

  @doc "提供给 Provider 投影层的原生 tool schema 列表。"
  @spec specs() :: [map()]
  def specs do
    [
      %{
        name: "read_archive",
        schema_version: "read_archive/v2",
        description:
          "按需读取当前作品的已采纳档案面。chapters 提供实际卷章身份、全书章序、卷归属与章纲/正文状态。按 next_offset 续读；版本相同的实际覆盖区间才可合并，最后一页不代表整份档案。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "facet" => %{
              "type" => "string",
              "enum" => WorkArchiveService.facets(),
              "description" => "要查阅的档案类别"
            },
            "offset" => %{
              "type" => "integer",
              "minimum" => 0,
              "description" => "字符分页起始偏移，默认 0"
            }
          },
          "required" => ["facet"]
        }
      },
      %{
        name: "read_chapter",
        description:
          "读取当前作品指定章节的已采纳正文与章摘要；segments 按原文顺序供应精确片段，ref 仅在同一章节 base_hash 下可用于修订，ref 为空的片段只读。按 next_offset 续读；最后一页不代表整章，只有同版本的实际覆盖区间可合并。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "chapter_id" => %{
              "type" => "string",
              "description" => "章节 UUID；档案或检索的 source_refs 中 chapter:<uuid> 的 UUID 部分"
            },
            "chapter_seq" => %{"type" => "integer", "minimum" => 1, "description" => "章节序号"},
            "offset" => %{"type" => "integer", "minimum" => 0, "description" => "正文分页偏移，默认 0"}
          }
        }
      },
      %{
        name: "search_prose",
        description: "在当前作品已采纳正文中全文检索关键词，返回命中章节与上下文片段。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "query" => %{"type" => "string", "description" => "搜索关键词"},
            "limit" => %{"type" => "integer", "minimum" => 1, "maximum" => 10}
          },
          "required" => ["query"]
        }
      },
      %{
        name: "session_message_read",
        description:
          "在当前会话按 query 查找历史消息坐标，或用 run_id、run_sequence、offset 分页读取确切原文。读取 checkpoint 返回原记录及 covered_sources 原始消息目录，locator 是精确读取坐标；目录不是已读原文，历史原文也不自动成为当前作品事实。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "query" => %{"type" => "string", "description" => "发现历史材料的关键词"},
            "run_id" => %{"type" => "string"},
            "run_sequence" => %{"type" => "integer", "minimum" => 1},
            "offset" => %{"type" => "integer", "minimum" => 0}
          }
        }
      },
      %{
        name: "propose_prose",
        description:
          "提交正文候选而非直接写入。create 创建新章或为空章写正文，append 追加到已有正文末尾，replace_scope 明确替换整章，replace_segments 只替换实际读取的原文区间。已有正文操作须复制 read_chapter 的 chapter_id 与 base_hash；局部操作用 items，每项选择同一场景中连续的 target_segment_refs，其他原文由应用保留。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "chapter_id" => %{"type" => "string"},
            "chapter_seq" => %{"type" => "integer", "minimum" => 1},
            "chapter_title" => %{"type" => "string"},
            "base_hash" => %{"type" => "string"},
            "body" => %{"type" => "string", "description" => "创建、追加或明确整章替换时的正文；局部替换使用 items"},
            "mode" => %{
              "type" => "string",
              "enum" => ["create", "append", "replace_scope", "replace_segments"]
            },
            "items" => %{
              "type" => "array",
              "items" => %{
                "type" => "object",
                "properties" => %{
                  "target_segment_refs" => %{"type" => "array", "items" => %{"type" => "string"}},
                  "body" => %{"type" => "string", "description" => "仅生成这些连续源区间的替换正文，保留需要的换行"}
                },
                "required" => ["target_segment_refs", "body"]
              }
            }
          },
          "required" => ["mode"]
        }
      },
      %{
        name: "propose_outline",
        description: "提交章节大纲或细纲候选供作者审阅与采纳。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "title" => %{"type" => "string"},
            "volume_title" => %{"type" => "string"},
            "chapters" => %{
              "type" => "array",
              "items" => %{
                "type" => "object",
                "properties" => %{
                  "seq" => %{"type" => "integer", "minimum" => 1},
                  "title" => %{"type" => "string"},
                  "summary" => %{"type" => "string"}
                },
                "required" => ["title"]
              }
            }
          },
          "required" => ["chapters"]
        }
      },
      %{
        name: "propose_character",
        description: "提交新建或更新人物档案的候选供作者审阅与采纳。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "character_id" => %{"type" => "string"},
            "name" => %{"type" => "string"},
            "role" => %{"type" => "string"},
            "narrative_role" => %{
              "type" => "string",
              "enum" => ["PROTAGONIST", "ANTAGONIST", "SUPPORTING", "MINOR", "ENSEMBLE_POV"]
            },
            "summary" => %{"type" => "string"},
            "aliases" => %{"type" => "array", "items" => %{"type" => "string"}}
          },
          "required" => ["name"]
        }
      },
      %{
        name: "propose_world_setting",
        description: "提交世界观规则、伏笔、关键剧情事实或风格约束候选供作者审阅与采纳。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "title" => %{"type" => "string"},
            "content" => %{"type" => "string"},
            "category" => %{
              "type" => "string",
              "enum" => ["world_rule", "foreshadowing", "plot_fact", "style_rule", "constraint"]
            },
            "tags" => %{"type" => "array", "items" => %{"type" => "string"}}
          },
          "required" => ["content"]
        }
      },
      %{
        name: "propose_work_profile",
        description: "提交作品概况（书名、题材、核心卖点、前提、主题、主线目标、基调等）候选供作者采纳。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "title" => %{"type" => "string"},
            "genre" => %{"type" => "string"},
            "core_selling_point" => %{"type" => "string"},
            "premise" => %{"type" => "string"},
            "theme" => %{"type" => "string"},
            "main_goal" => %{"type" => "string"},
            "target_reader" => %{"type" => "string"},
            "tone_preference" => %{"type" => "string"}
          }
        }
      },
      %{
        name: "register_author_content",
        description: "将作者直接提供的原文正文/大纲/人物/设定原样登记为待确认候选（不擅自改写）。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "artifact_type" => %{
              "type" => "string",
              "enum" => [
                "prose_fragment",
                "outline",
                "character_seed",
                "world_setting",
                "work_profile"
              ]
            },
            "title" => %{"type" => "string"},
            "payload" => %{"type" => "object"}
          },
          "required" => ["artifact_type", "payload"]
        }
      },
      %{
        name: "ask_author",
        description: "向作者提出真实问题并交付可选答案，不暂停执行。可在同一工具组提出多个问题；仍有独立工作时继续执行。回执返回 question_ref。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "question" => %{"type" => "string"},
            "options" => %{
              "type" => "array",
              "items" => %{
                "type" => "object",
                "properties" => %{
                  "label" => %{"type" => "string"},
                  "value" => %{"type" => "string"}
                },
                "required" => ["label", "value"]
              }
            }
          },
          "required" => ["question"]
        }
      },
      %{
        name: "wait_for_author",
        description:
          "仅当剩余工作确实依赖作者答复时请求等待。先交付问题；省略 question_refs 表示当前所有未回答问题，包括同组此前提出的问题。after_answer=resume 表示答复后继续创作；finish 仅用于剩余工作就是记录全部作者答复、无需再生成内容的情况。若还有其他未回答问题，不能直接结束。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "question_refs" => %{
              "type" => "array",
              "items" => %{"type" => "string"},
              "minItems" => 1
            },
            "after_answer" => %{"type" => "string", "enum" => ["resume", "finish"]}
          },
          "required" => ["after_answer"]
        }
      }
    ]
  end

  @doc """
  执行单个原生工具调用。
  返回 `%{observation: map(), artifact: map() | nil, question: map() | nil}`，等待动作额外返回 `wait`。
  """
  @spec execute(String.t(), map(), String.t(), map()) :: map()
  def execute(name, args, call_id, context) when is_binary(name) and is_map(context) do
    args = normalize_args(args)
    work_id = context.work_id

    case name do
      "read_archive" -> exec_read_archive(work_id, args, call_id)
      "read_chapter" -> exec_read_chapter(work_id, args, call_id)
      "search_prose" -> exec_search_prose(work_id, args, call_id)
      "session_message_read" -> exec_history_read(context, args, call_id)
      "propose_prose" -> exec_propose_prose(args, call_id, context)
      "propose_outline" -> exec_propose("outline", args, call_id, context)
      "propose_character" -> exec_propose("character_seed", args, call_id, context)
      "propose_world_setting" -> exec_propose("world_setting", args, call_id, context)
      "propose_work_profile" -> exec_propose("work_profile", args, call_id, context)
      "register_author_content" -> exec_register_author_content(args, call_id, context)
      "ask_author" -> exec_ask_author(args, call_id)
      "wait_for_author" -> exec_wait_for_author(args, call_id, context)
      other -> error_result(call_id, "未知工具：#{other}", :unknown_tool)
    end
  end

  defp exec_history_read(context, args, call_id) do
    case SessionHistory.read_history(context.work_id, context.session_id, args) do
      {:ok, page} ->
        observation = Map.update!(page, :content, &Map.put(&1, "material_kind", "historical"))
        %{observation: Map.put(observation, :call_id, call_id), artifact: nil, question: nil}

      {:error, _reason} ->
        error_result(call_id, "无法读取指定会话历史，请核对消息坐标或检索条件。")
    end
  end

  defp exec_read_archive(work_id, args, call_id) do
    facet = to_string(args["facet"] || "")
    offset = parse_non_neg_int(args["offset"], 0)

    case WorkArchiveService.read(work_id, facet, offset) do
      {:ok, page} ->
        %{
          observation: %{
            call_id: call_id,
            status: page.status,
            source_refs: page.refs,
            versions:
              NovelCommon.RequestIR.Observation.version_binding(call_id, page.source_version),
            coverage: page_coverage(page.offset, page.returned_chars, page.total_chars),
            next_offset: page.next_offset,
            content: %{
              "tool" => "read_archive",
              "facet" => page.facet,
              "summary" => page.text,
              "offset" => page.offset,
              "returned_chars" => page.returned_chars,
              "total_chars" => page.total_chars
            }
          },
          artifact: nil,
          question: nil
        }

      {:error, {:unknown_facet, _, _} = reason} ->
        error_result(call_id, "读取档案失败：#{inspect(reason)}", :unknown_facet)

      {:error, reason} ->
        error_result(call_id, "读取档案失败：#{inspect(reason)}")
    end
  end

  defp exec_read_chapter(work_id, args, call_id) do
    offset = Map.get(args, "offset", 0)
    chapter_id = resolve_chapter_id(work_id, args)

    with {:ok, ch} <- chapter_id && ReadingProjectionService.chapter_content(chapter_id, work_id),
         {:ok, page} <- ProseRevision.page(ch, offset) do
      header =
        "《第#{ch.seq}章 #{ch.title}》" <>
          if(ch.chapter_summary, do: "\n【章摘要】#{ch.chapter_summary}", else: "") <>
          if(ch.summary, do: "\n【大纲】#{ch.summary}", else: "")

      summary =
        if page.segments == [],
          do: header <> "\n（本章暂无已采纳正文）",
          else: header <> "\n【正文】按 segments 顺序读取原文。"

      %{
        observation: %{
          call_id: call_id,
          status: if(page.offset == 0 and is_nil(page.next_offset), do: "ok", else: "partial"),
          source_refs: [%{ref: "chapter:#{ch.id}", label: ch.title, chapter_seq: ch.seq}],
          versions:
            NovelCommon.RequestIR.Observation.version_binding(
              call_id,
              chapter_material_version(ch)
            ),
          coverage:
            page_coverage(
              page.offset,
              (page.next_offset || page.total_chars) - page.offset,
              page.total_chars
            ),
          next_offset: page.next_offset,
          content: %{
            "tool" => "read_chapter",
            "chapter_id" => ch.id,
            "chapter_seq" => ch.seq,
            "source_hash" => ch.source_hash,
            "base_hash" => ch.base_hash,
            "segments" =>
              Enum.map(page.segments, &Map.new(&1, fn {k, v} -> {Atom.to_string(k), v} end)),
            "summary" => summary,
            "offset" => page.offset,
            "total_chars" => page.total_chars,
            "next_offset" => page.next_offset
          }
        },
        artifact: nil,
        question: nil
      }
    else
      {:error, :invalid_prose_offset} ->
        error_result(call_id, "正文分页坐标无效，请从实际已返回的 next_offset 继续读取。")

      _ ->
        error_result(call_id, "未找到指定章节，请先调用 read_archive(facet: \"chapters\") 确认章节列表。")
    end
  end

  defp exec_search_prose(work_id, args, call_id) do
    query = to_string(args["query"] || "")
    limit = parse_pos_int(args["limit"], 5) |> min(10)

    case ProseSearchRepo.search(work_id, query, limit: limit) do
      {:ok, result} ->
        %{observation: search_observation(query, call_id, result), artifact: nil, question: nil}

      {:error, :empty_query} ->
        error_result(call_id, "正文检索词不能为空。", :empty_query)

      {:error, reason} ->
        error_result(call_id, "正文检索失败：#{inspect(reason)}")
    end
  end

  @doc "实际搜索结果的结构化材料；来源引用与逐条片段同源，不把命中冒充全章。"
  def search_observation(query, call_id, %{
        hits: hits,
        more_chapters: more?,
        source_version: version
      }) do
    summary =
      if hits == [] do
        "未在已采纳正文中检索到「#{query}」。"
      else
        "已在 #{length(hits)} 个章节中找到匹配材料；以下仅为实际命中片段，不是完整章节正文。"
      end

    %{
      call_id: call_id,
      status: if(more?, do: "partial", else: "ok"),
      source_refs:
        Enum.map(hits, fn h ->
          %{ref: "chapter:#{h.chapter_id}", label: h.chapter_title, chapter_seq: h.chapter_seq}
        end),
      versions: NovelCommon.RequestIR.Observation.version_binding(call_id, version),
      coverage: %{
        "kind" => "search_snippets",
        "returned" => length(hits),
        "more_chapters" => more?
      },
      content: %{
        "tool" => "search_prose",
        "query" => query,
        "hit_count" => length(hits),
        "summary" => summary,
        "hits" =>
          Enum.map(hits, fn h ->
            %{
              "ref" => "chapter:#{h.chapter_id}",
              "literal_match_count" => h.literal_match_count,
              "snippet" => h.snippet
            }
          end)
      }
    }
  end

  # Current source qualification uses the same owners as the actual read,
  # never model-supplied refs or a second version registry.
  @doc "可变观察的实际来源键；历史会话原文及候选回执不属于当前作品事实。"
  def mutable_source(%{content: %{"tool" => "read_archive", "facet" => facet}}),
    do: {:archive, facet}

  def mutable_source(%{content: %{"tool" => "read_chapter", "chapter_id" => id}}),
    do: {:chapter, id}

  def mutable_source(%{content: %{"tool" => "search_prose"}}), do: :prose_search
  def mutable_source(_), do: nil

  @doc """
  Compare only with the immediately preceding native exchange actually supplied to
  this invocation. A confirmation is allowed. Stop evidence requires that the
  preceding whole exchange already carried unchanged feedback and the model
  nevertheless repeats only those unchanged operations.
  """
  def repeat_feedback(
        %NovelCommon.RequestIR{supply: %{}, run: %{run_id: run_id}, messages: messages},
        calls,
        observations
      ) do
    case Enum.take(messages, -2) do
      [
        %{
          role: "assistant",
          provenance: "model",
          canonical_ref: %{run_id: ^run_id, run_sequence: a},
          blocks: prior_calls
        },
        %{
          role: "tool",
          provenance: "tool_result",
          canonical_ref: %{run_id: ^run_id, run_sequence: b},
          blocks: prior_obs
        }
      ]
      when b == a + 1 ->
        previous =
          for %{type: "tool_call", call_id: id} = call <- prior_calls,
              %{type: "observation", call_id: ^id} = obs <- prior_obs,
              do: {call, obs}

        marked =
          Enum.zip_with(calls, observations, fn call, obs ->
            case Enum.find_value(previous, fn {old_call, old_obs} ->
                   if same_operation?(call, old_call) do
                     case unchanged_kind(obs, old_obs) do
                       nil -> nil
                       kind -> {kind, old_obs}
                     end
                   end
                 end) do
              {kind, old} ->
                feedback = %{
                  "kind" => kind,
                  "previous_call_ref" => old.call_id,
                  "summary" => "该操作的实际结果与已供应的上一次结果一致；请使用已有材料、纠正参数或继续其他工作。"
                }

                proof =
                  if get_in(old, [:content, "progress_feedback", "kind"]) == kind do
                    %{
                      "tool" => call.name,
                      "call_ref" => call.call_id,
                      "previous_call_ref" => old.call_id,
                      "kind" => kind
                    }
                  end

                {put_in(obs, [:content, "progress_feedback"], feedback), proof}

              nil ->
                {obs, nil}
            end
          end)

        observations = Enum.map(marked, &elem(&1, 0))
        proofs = Enum.map(marked, &elem(&1, 1))

        # Public narration, a different tool outcome or a new author/application
        # fact is not mechanically equivalent to a repeated read-only exchange.
        prior_unchanged =
          previous != [] and
            Enum.all?(prior_calls, &(&1.type == "tool_call")) and
            Enum.all?(prior_obs, &is_map(get_in(&1, [:content, "progress_feedback"])))

        if prior_unchanged and proofs != [] and Enum.all?(proofs, &is_map/1),
          do: {observations, proofs},
          else: {observations, nil}

      _ ->
        {observations, nil}
    end
  end

  def repeat_feedback(_request, _calls, observations), do: {observations, nil}

  defp same_operation?(a, b), do: a.name == b.name and a.arguments == b.arguments

  defp unchanged_kind(a, b) do
    alias NovelCommon.RequestIR.Observation

    cond do
      a.status == "unavailable" and b.status == "unavailable" and
        a.retryable == false and b.retryable == false and
        is_binary(a.content["error_code"]) and
        a.content["error_code"] == b.content["error_code"] and same_material?(a, b) ->
        "unchanged_rejection"

      Observation.usable?(a) and Observation.usable?(b) and
        mutable_source(a) != nil and mutable_source(a) == mutable_source(b) and
        is_binary(Observation.source_version(a)) and
        Observation.source_version(a) != "" and
        Observation.source_version(a) == Observation.source_version(b) and
          same_material?(a, b) ->
        "unchanged_read"

      true ->
        nil
    end
  end

  defp same_material?(a, b) do
    material = fn obs ->
      obs
      |> Map.take([:status, :source_refs, :coverage, :omissions, :next_offset, :content])
      |> Map.update!(:content, &Map.delete(&1, "progress_feedback"))
      |> NovelCommon.RequestIR.json_value()
    end

    material.(a) == material.(b)
  end

  @doc "按实际读口核定当前来源版本；搜索资格核定不触发派生索引写入。"
  def source_version(work_id, {:archive, facet}),
    do: WorkArchiveService.source_version(work_id, facet)

  def source_version(work_id, {:chapter, id}) do
    with {:ok, chapter} <- ReadingProjectionService.chapter_content(id, work_id),
         do: {:ok, chapter_material_version(chapter)}
  end

  def source_version(work_id, :prose_search), do: ProseSearchRepo.source_version(work_id)

  @doc "正文观察版本覆盖实际供应的正文、场序、标题、大纲及章摘要。"
  def chapter_material_version(chapter) do
    material = {
      chapter.base_hash,
      chapter.seq,
      chapter.title,
      chapter.summary,
      chapter.chapter_summary,
      Enum.map(chapter.scenes, &{&1.id, &1.seq})
    }

    :crypto.hash(:sha256, :erlang.term_to_binary(material, [:deterministic]))
    |> Base.encode16(case: :lower)
  end

  defp page_coverage(offset, returned, total),
    do: %{
      "kind" => "character_range",
      "offset" => offset,
      "returned" => returned,
      "total" => total
    }

  defp exec_propose_prose(args, call_id, context, origin \\ nil) do
    with {:ok, chapter} <- prose_target(args, context.work_id),
         {:ok, payload} <- prose_payload(args, chapter, Map.get(context, :actual_request)) do
      payload = if origin, do: Map.put(payload, "origin", origin), else: payload
      exec_propose("prose_fragment", payload, call_id, context)
    else
      {:error, reason} ->
        error_result(call_id, prose_error(reason))
    end
  end

  defp prose_target(args, work_id) do
    case resolve_chapter_id(work_id, args) do
      id when is_binary(id) ->
        ReadingProjectionService.chapter_content(id, work_id)

      nil ->
        if args["mode"] == "create" and is_nil(args["chapter_id"]) and
             is_integer(args["chapter_seq"]) and args["chapter_seq"] > 0,
           do: {:ok, nil},
           else: {:error, :chapter_not_found}
    end
  end

  defp prose_payload(%{"mode" => "create"} = args, chapter, _request) do
    if valid_body?(args["body"]) and is_nil(args["items"]) and
         (is_nil(chapter) or Enum.all?(chapter.scenes, &is_nil(&1.draft_id))) do
      {:ok,
       Map.merge(prose_identity(args, chapter), %{"mode" => "create", "body" => args["body"]})}
    else
      {:error, :invalid_prose_create}
    end
  end

  defp prose_payload(%{"mode" => mode} = args, %{base_hash: hash} = chapter, request)
       when mode in ["append", "replace_scope", "replace_segments"] do
    with true <- args["base_hash"] == hash || {:error, :stale_prose_base},
         true <- args["chapter_id"] == chapter.id || {:error, :chapter_not_found},
         seen = supplied_prose_refs(request, chapter),
         refs = ProseRevision.references(chapter),
         true <- refs != [] || {:error, :prose_read_required},
         {:ok, material} <- revision_material(mode, args, chapter, seen, refs) do
      {:ok, Map.merge(prose_identity(args, chapter), Map.put(material, "mode", mode))}
    end
  end

  defp prose_payload(_args, _chapter, _request), do: {:error, :invalid_prose_mode}

  defp prose_identity(args, nil) do
    %{
      "chapter_seq" => args["chapter_seq"],
      "chapter_title" => args["chapter_title"],
      "chapter_id" => nil,
      "base_hash" => nil
    }
  end

  defp prose_identity(_args, chapter) do
    %{
      "chapter_id" => chapter.id,
      "chapter_seq" => chapter.seq,
      "chapter_title" => chapter.title,
      "base_hash" => chapter.base_hash
    }
  end

  defp revision_material("replace_segments", args, chapter, seen, _refs) do
    with true <- is_nil(args["body"]) || {:error, :invalid_prose_segments},
         {:ok, items} <- ProseRevision.prepare(chapter, args["items"]),
         true <-
           Enum.all?(items, fn item ->
             Enum.all?(item.target_segment_refs, &MapSet.member?(seen, &1))
           end) || {:error, :prose_read_required} do
      normalized =
        Enum.with_index(items, 1)
        |> Enum.map(fn {item, index} ->
          item
          |> Map.take([:target_segment_refs, :body, :before, :scene_seq])
          |> Map.put(:item_id, "item-#{index}")
          |> NovelCommon.RequestIR.json_value()
        end)

      {:ok, %{"items" => normalized}}
    end
  end

  defp revision_material(mode, args, _chapter, seen, refs) do
    required = if mode == "append", do: [List.last(refs)], else: refs

    cond do
      not valid_body?(args["body"]) or not is_nil(args["items"]) ->
        {:error, :empty_prose}

      not Enum.all?(required, &MapSet.member?(seen, &1)) ->
        {:error, :prose_read_required}

      true ->
        {:ok, %{"body" => args["body"]}}
    end
  end

  defp supplied_prose_refs(%NovelCommon.RequestIR{} = request, chapter) do
    request
    |> NovelCommon.RequestIR.Observation.current_turn_observations()
    |> Enum.flat_map(fn
      %{
        status: status,
        content: %{
          "tool" => "read_chapter",
          "chapter_id" => id,
          "base_hash" => hash,
          "segments" => parts
        }
      }
      when status in ["ok", "partial"] and id == chapter.id and hash == chapter.base_hash ->
        for %{"ref" => ref} <- parts, is_binary(ref), do: ref

      _ ->
        []
    end)
    |> MapSet.new()
  end

  defp supplied_prose_refs(_request, _chapter), do: MapSet.new()

  defp valid_body?(body), do: is_binary(body) and String.trim(body) != ""

  defp prose_error(:stale_prose_base), do: "正文版本已变化，请重新读取目标章节后再提出修订。"
  defp prose_error(:prose_read_required), do: "尚未读取完整目标区间，请通过 read_chapter 取得实际原文及引用。"
  defp prose_error(:invalid_prose_segments), do: "修订项必须绑定同一场景内连续、非重复的原文区间；不同区域分别提供 items。"
  defp prose_error(:invalid_prose_create), do: "创建正文只能用于新章或尚无已采纳正文的章节，已有正文请明确选择追加或修订。"
  defp prose_error(:empty_prose), do: "正文候选不能为空，且须使用与操作类型一致的内容字段。"
  defp prose_error(:chapter_not_found), do: "未找到指定章节，请先核对当前作品的章节目录。"
  defp prose_error(:not_found), do: prose_error(:chapter_not_found)
  defp prose_error(_), do: "请明确正文候选的操作类型、章节与必要的原文基线。"

  defp exec_propose(artifact_type, args, call_id, context) do
    artifact_id = ID.unique("art")
    title = artifact_title(artifact_type, args)

    artifact = %{
      "artifact_id" => artifact_id,
      "artifact_type" => artifact_type,
      "title" => title,
      "adoption_status" => AdoptionStatus.tentative(),
      "requires_adoption" => true,
      "source_turn_ref" => context.turn_id,
      "source_tool_result_ref" => call_id,
      "payload" => args
    }

    %{
      observation: %{
        call_id: call_id,
        status: "ok",
        source_refs: [%{ref: "artifact:#{artifact_id}", label: title}],
        content: %{
          "material_kind" => "proposal_receipt",
          "artifact_type" => artifact_type,
          "artifact_id" => artifact_id,
          "status" => "tentative_created",
          "summary" => "已生成候选「#{title}」，提交时为待采纳。作者可在界面中决定采纳、修改后采纳或舍弃；本回执仅描述生成动作。"
        }
      },
      artifact: artifact,
      question: nil
    }
  end

  defp exec_register_author_content(args, call_id, context) do
    artifact_type = to_string(args["artifact_type"] || "prose_fragment")
    payload = if is_map(args["payload"]), do: args["payload"], else: %{}

    merged =
      if is_binary(args["title"]), do: Map.put_new(payload, "title", args["title"]), else: payload

    if artifact_type == "prose_fragment",
      do: exec_propose_prose(merged, call_id, context, "author_verbatim"),
      else:
        exec_propose(
          artifact_type,
          Map.put(merged, "origin", "author_verbatim"),
          call_id,
          context
        )
  end

  defp exec_ask_author(args, call_id) do
    question_text = String.trim(to_string(args["question"] || ""))

    if question_text == "" do
      error_result(call_id, "ask_author 必须提供非空 question。", :empty_question)
    else
      options =
        args["options"]
        |> List.wrap()
        |> Enum.filter(&is_map/1)
        |> Enum.map(fn opt ->
          label = String.trim(to_string(opt["label"] || opt["value"] || ""))
          value = String.trim(to_string(opt["value"] || label))
          %{"label" => label, "value" => value, "kind" => "choice"}
        end)
        |> Enum.reject(&(&1["label"] == ""))

      question_ref = ID.unique("q")

      %{
        observation: %{
          call_id: call_id,
          status: "ok",
          source_refs: [%{ref: "question:#{question_ref}"}],
          content: %{
            "tool" => "ask_author",
            "question_ref" => question_ref,
            "status" => "open",
            "summary" => "已向作者交付问题；提问本身不暂停运行。"
          }
        },
        artifact: nil,
        question: %{
          "question_ref" => question_ref,
          "source_tool_result_ref" => call_id,
          "question" => question_text,
          "options" => options
        }
      }
    end
  end

  defp exec_wait_for_author(args, call_id, context) do
    open_refs = Map.get(context, :open_question_refs, [])
    refs = Map.get(args, "question_refs", open_refs)
    after_answer = args["after_answer"]

    cond do
      Map.get(context, :wait_requested, false) ->
        error_result(call_id, "本组已有等待请求，请使用一个明确的等待条件。")

      after_answer not in ["resume", "finish"] ->
        error_result(call_id, "after_answer 必须为 resume 或 finish。", :invalid_wait_mode)

      not is_list(refs) or refs == [] or Enum.uniq(refs) != refs or
          not Enum.all?(refs, &(&1 in open_refs)) ->
        error_result(call_id, "等待必须绑定当前真实未回答的问题，请核对 question_ref。")

      true ->
        wait = %{"question_refs" => refs, "after_answer" => after_answer}

        %{
          observation: %{
            call_id: call_id,
            status: "ok",
            source_refs: Enum.map(refs, &%{ref: "question:#{&1}"}),
            content:
              Map.merge(wait, %{
                "tool" => "wait_for_author",
                "status" => "wait_requested",
                "summary" => "已请求在本组工具交换提交后等待指定问题的答复。"
              })
          },
          artifact: nil,
          question: nil,
          wait: wait
        }
    end
  end

  defp error_result(call_id, message, code \\ nil) do
    content = %{"summary" => message}
    content = if code, do: Map.put(content, "error_code", Atom.to_string(code)), else: content

    %{
      observation: %{
        call_id: call_id,
        status: "unavailable",
        source_refs: [],
        retryable: if(code, do: false),
        content: content
      },
      artifact: nil,
      question: nil
    }
  end

  defp resolve_chapter_id(work_id, args) do
    cond do
      is_binary(args["chapter_id"]) and args["chapter_id"] != "" ->
        args["chapter_id"]

      seq = parse_pos_int(args["chapter_seq"], nil) ->
        work_id
        |> ReadingProjectionService.chapter_directory()
        |> Enum.find(&(&1.seq == seq))
        |> case do
          %{id: id} -> id
          _ -> nil
        end

      true ->
        nil
    end
  end

  defp artifact_title("prose_fragment", args),
    do:
      args["chapter_title"] || (args["chapter_seq"] && "第#{args["chapter_seq"]}章 正文候选") || "正文候选"

  defp artifact_title("outline", args), do: args["title"] || "大纲规划候选"
  defp artifact_title("character_seed", args), do: args["name"] || "人物档案候选"
  defp artifact_title("world_setting", args), do: args["title"] || "世界观与设定候选"
  defp artifact_title("work_profile", args), do: args["title"] || "作品概况候选"
  defp artifact_title(_, args), do: args["title"] || "创作候选"

  defp normalize_args(args) when is_map(args),
    do: Map.new(args, fn {k, v} -> {to_string(k), v} end)

  defp normalize_args(args) when is_binary(args) do
    case Jason.decode(args) do
      {:ok, map} when is_map(map) -> map
      _ -> %{}
    end
  end

  defp normalize_args(_), do: %{}

  defp parse_non_neg_int(v, _default) when is_integer(v) and v >= 0, do: v
  defp parse_non_neg_int(_, default), do: default

  defp parse_pos_int(v, _default) when is_integer(v) and v > 0, do: v
  defp parse_pos_int(_, default), do: default
end
