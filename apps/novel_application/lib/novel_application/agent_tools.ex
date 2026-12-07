defmodule NovelApplication.AgentTools do
  @moduledoc """
  统一主 Agent 的原生工具目录与执行器。

  严格边界：
  - 只读工具（`read_archive` / `read_chapter` / `search_prose`）强制绑定当前 `work_id`；
  - 提案工具（`propose_*` / `register_author_content`）只产出 `TENTATIVE` 候选，绝不直接写入正式作品表；
  - 询问工具（`ask_author`）暂停运行等待作者选择或回复；
  - 绝不向模型暴露任何采纳或直接写 canon 的工具。
  """

  alias NovelApplication.{ReadingProjectionService, SessionHistory, WorkArchiveService}
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.ID
  alias NovelPersistence.ProseSearchRepo

  @chapter_page_chars 6_000

  @doc "提供给 Provider 投影层的原生 tool schema 列表。"
  @spec specs() :: [map()]
  def specs do
    [
      %{
        name: "read_archive",
        description: "按需读取当前作品的已采纳档案面（profile/chapters/characters/foreshadowing/rules/stats）。",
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
        description: "读取当前作品指定章节的已采纳正文与章摘要（可按 chapter_id 或 chapter_seq 指定）。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "chapter_id" => %{"type" => "string", "description" => "章节 UUID"},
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
          "在当前会话按 query 查找历史消息坐标，或用 run_id、run_sequence、offset 分页读取确切原文。读取 checkpoint 返回原记录及 covered_sources 原始消息目录，locator 是精确读取坐标；目录不是已读原文。",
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
        description: "提交一段章节正文候选供作者审阅与采纳（不会直接写入正文）。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "chapter_id" => %{"type" => "string"},
            "chapter_seq" => %{"type" => "integer", "minimum" => 1},
            "chapter_title" => %{"type" => "string"},
            "body" => %{"type" => "string", "description" => "完整的章节正文内容"},
            "mode" => %{"type" => "string", "enum" => ["replace", "append"]}
          },
          "required" => ["body"]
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
        description: "当存在关键创作分歧或缺失必要决策时，向作者提出清晰问题并暂停等待答复。",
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
      }
    ]
  end

  @doc """
  执行单个原生工具调用。
  返回 `%{observation: map(), artifact: map() | nil, question: map() | nil}`。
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
      "propose_prose" -> exec_propose("prose_fragment", args, call_id, context)
      "propose_outline" -> exec_propose("outline", args, call_id, context)
      "propose_character" -> exec_propose("character_seed", args, call_id, context)
      "propose_world_setting" -> exec_propose("world_setting", args, call_id, context)
      "propose_work_profile" -> exec_propose("work_profile", args, call_id, context)
      "register_author_content" -> exec_register_author_content(args, call_id, context)
      "ask_author" -> exec_ask_author(args, call_id)
      other -> error_result(call_id, "未知工具：#{other}")
    end
  end

  defp exec_history_read(context, args, call_id) do
    case SessionHistory.read_history(context.work_id, context.session_id, args) do
      {:ok, page} ->
        %{observation: Map.put(page, :call_id, call_id), artifact: nil, question: nil}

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
            next_offset: page.next_offset,
            content: %{
              "tool" => "read_archive",
              "facet" => page.facet,
              "summary" => page.text,
              "offset" => page.offset,
              "total_chars" => page.total_chars
            }
          },
          artifact: nil,
          question: nil
        }

      {:error, reason} ->
        error_result(call_id, "读取档案失败：#{inspect(reason)}")
    end
  end

  defp exec_read_chapter(work_id, args, call_id) do
    offset = parse_non_neg_int(args["offset"], 0)
    chapter_id = resolve_chapter_id(work_id, args)

    case chapter_id && ReadingProjectionService.chapter_content(chapter_id, work_id) do
      {:ok, ch} ->
        body = ch.content || ""
        total = String.length(body)
        slice = String.slice(body, offset, @chapter_page_chars)
        returned = String.length(slice)
        next_offset = if offset + returned < total, do: offset + returned, else: nil

        header =
          "《第#{ch.seq}章 #{ch.title}》" <>
            if(ch.chapter_summary, do: "\n【章摘要】#{ch.chapter_summary}", else: "") <>
            if(ch.summary, do: "\n【大纲】#{ch.summary}", else: "")

        text =
          if slice == "" do
            header <> "\n（本章暂无已采纳正文）"
          else
            header <> "\n\n【正文】\n" <> slice
          end

        %{
          observation: %{
            call_id: call_id,
            status: if(next_offset, do: "partial", else: "ok"),
            source_refs: ["chapter:#{ch.id}"],
            next_offset: next_offset,
            content: %{
              "tool" => "read_chapter",
              "chapter_id" => ch.id,
              "chapter_seq" => ch.seq,
              "summary" => text,
              "offset" => offset,
              "total_chars" => total
            }
          },
          artifact: nil,
          question: nil
        }

      _ ->
        error_result(call_id, "未找到指定章节，请先调用 read_archive(facet: \"chapters\") 确认章节列表。")
    end
  end

  defp exec_search_prose(work_id, args, call_id) do
    query = to_string(args["query"] || "")
    limit = parse_pos_int(args["limit"], 5) |> min(10)

    case ProseSearchRepo.search(work_id, query, limit: limit) do
      {:ok, %{hits: hits, more_chapters: more?}} ->
        summary =
          if hits == [] do
            "未在已采纳正文中检索到「#{query}」。"
          else
            Enum.map_join(hits, "\n\n", fn h ->
              "【#{h.chapter_title}】(id=#{h.chapter_id}, 命中 #{h.literal_match_count} 处)\n#{h.snippet}"
            end)
          end

        %{
          observation: %{
            call_id: call_id,
            status: if(more?, do: "partial", else: "ok"),
            source_refs: Enum.map(hits, &"chapter:#{&1.chapter_id}"),
            content: %{
              "tool" => "search_prose",
              "query" => query,
              "hit_count" => length(hits),
              "summary" => summary
            }
          },
          artifact: nil,
          question: nil
        }

      {:error, reason} ->
        error_result(call_id, "正文检索失败：#{inspect(reason)}")
    end
  end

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
        source_refs: ["artifact:#{artifact_id}"],
        content: %{
          "tool" => "propose_#{artifact_type}",
          "artifact_id" => artifact_id,
          "status" => "tentative_created",
          "summary" => "已生成待采纳候选「#{title}」，等待作者在界面中决定采纳、修改后采纳或舍弃。"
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

    exec_propose(artifact_type, Map.put(merged, "origin", "author_verbatim"), call_id, context)
  end

  defp exec_ask_author(args, call_id) do
    question_text = String.trim(to_string(args["question"] || ""))

    if question_text == "" do
      error_result(call_id, "ask_author 必须提供非空 question。")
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

      %{
        observation: %{
          call_id: call_id,
          status: "ok",
          source_refs: [],
          content: %{
            "tool" => "ask_author",
            "summary" => "已向作者发出问题，当前运行已暂停等待作者回复。"
          }
        },
        artifact: nil,
        question: %{
          "question" => question_text,
          "options" => options
        }
      }
    end
  end

  defp error_result(call_id, message) do
    %{
      observation: %{
        call_id: call_id,
        status: "unavailable",
        source_refs: [],
        content: %{"summary" => message}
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
