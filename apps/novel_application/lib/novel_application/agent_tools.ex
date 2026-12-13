defmodule NovelApplication.AgentTools do
  @moduledoc """
  统一主 Agent 的原生工具目录与执行器。

  严格边界：
  - 只读工具（`read_archive` / `read_chapter` / `search_prose`）强制绑定当前 `work_id`；
  - 提案工具（`propose_*` / `register_author_content`）只产出 `TENTATIVE` 候选，绝不直接写入正式作品表；
  - `ask_author` 交付问题；只有 `wait_for_author` 请求当前 Run 等待真实答复；
  - 绝不向模型暴露任何采纳或直接写 canon 的工具。
  """

  alias NovelApplication.{
    AuthorContentTool,
    CreativeMaterialBasis,
    OutlineTool,
    ProseTool,
    ReadingProjectionService,
    SessionHistory,
    StoryTimeTool,
    StructureTool,
    WorkArchiveService
  }

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.ID
  alias NovelPersistence.{CreativeMaterialRepo, ProseSearchRepo}
  alias NovelPersistence.Schemas.Character

  alias NovelDomain.{OutlineProposal, ProseRevision, StructureProposal, WorkProfile, WorldSetting}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation

  @doc "提供给 Provider 投影层的原生 tool schema 列表。"
  @spec specs() :: [map()]
  def specs do
    setting_metadata = %{
      "category" => %{"type" => "string", "enum" => WorldSetting.categories()},
      "replacement" => %{
        "type" => "object",
        "description" => "仅用于明确替换同一全书世界规则；标题、标签与适用范围继承原设定。",
        "properties" => %{
          "observation_ref" => %{"type" => "string"},
          "source_ref" => %{
            "type" => "string",
            "description" => "实际 rules 观察供应的 memory:ref"
          }
        },
        "required" => ["observation_ref", "source_ref"],
        "additionalProperties" => false
      }
    }

    [
      %{
        name: "read_archive",
        schema_version: "read_archive/v7",
        description:
          "按需读取作品档案。全部类别供应真实对象 facts；完整对象以 data 表达，过长对象以同 ref 的 part_index/part_count 字段片段表达，按实际 next_offset 续读同 selector 同版本全部片段。structure 为实际卷章场位置与挂接关系；chapters 为章位及正文存在事实，不等于已读或已完成；children_known=false 表示章位置未知，chapter_seq_complete=false 表示全书章号未确定。普通读取不改变目标；明确拟写位置时 chapters 可带 for_operation=propose_prose，明确章号带 expected_chapter_seq。outline 目录仅发现真实设计 owner，定点读取实际 owner 或节点；节点 ref 在 design 中，design_state=absent 表示尚未规划，不是正式剧情。pending 逐稿列出，decision_group_ref 相同表示放在一起比较，revision_source 指向上一稿，discussion_source 只表示讨论起点，comparison_source 可供作者对照，当前分别处理。available_actions 是作者当下可选操作，带 discussion_reason 时只能讨论，不能授权模型执行；attention_reason 表示历史参考、作者暂缓或已选择后继方案结束原事项；原件仍未采纳，可重新讨论。带实际人物、设定或作品概况候选的 artifact:ref 读取原件，正文候选另用 read_prose_candidate。目录、候选、统计及结构位置不授文学资格，不按标题猜身份。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "facet" => %{
              "type" => "string",
              "enum" => WorkArchiveService.facets(),
              "description" => "要查阅的档案类别"
            },
            "target_ref" => %{
              "type" => "string",
              "description" =>
                "structure 使用实际 slot:kind:uuid 或 work/volume/chapter/scene ref；chapters 使用实际 chapter slot 或 chapter ref；outline 使用 main_outline/volume_blueprint/chapter/plot_point/revelation/scene_plan ref；pending 定点读取使用实际人物、设定或作品概况候选 artifact:ref"
            },
            "for_operation" => %{
              "type" => "string",
              "enum" => ["propose_prose"],
              "description" => "仅在定点读取真实章位置服务于本轮拟写目标时提供；普通查询不提供"
            },
            "expected_chapter_seq" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "作者明确以全书章号指定目标时提供"
            },
            "offset" => %{
              "type" => "integer",
              "minimum" => 0,
              "description" => "默认0；全部类别为实际facts单位偏移，续读仅用同源实际next_offset"
            }
          },
          "required" => ["facet"]
        }
      },
      %{
        name: "read_chapter",
        description:
          "读取当前作品指定章节已采纳正文。章纲如有则标为【大纲】，表示创作设计。chapter_id 取实际 UUID；按位置才用 chapter_seq；两者同时给出须同一章。segments 按原文顺序供应文字(text)、真实分隔(line_break)、合成场间分隔(scene_separator)。t引用仅文字、b引用为实际分隔，合成场间分隔或未完整供给片段 ref 为空、不可编辑；引用仅同一实际 base_hash 有效。按 next_offset 续读；最后页不代表整章。局部改字不重写分隔，改变范围结构须明确操作。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "chapter_id" => %{
              "type" => "string",
              "description" => "章节 UUID；档案或检索的 source_refs 中 chapter:<uuid> 的 UUID 部分"
            },
            "chapter_seq" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "当前全书章节序号；与 chapter_id 同时提供时必须指向同一真实章节"
            },
            "offset" => %{"type" => "integer", "minimum" => 0, "description" => "正文分页偏移，默认 0"},
            "formatting" => %{"type" => "boolean", "description" => "仅排版时设 true，返回实际页可选换行边界。"}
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
        schema_version: "session_message_read/v2",
        description:
          "在当前会话按 query 查真实历史字符串字段，返回消息坐标与命中路径（不是已读原文）；或用 run_id、run_sequence、offset 精确分页读取原记录。entries 依序为 record 元数据、block 原内容块、checkpoint 的 covered_source 覆盖目录。完整 data 保留对象，超长项用同 kind/index 的 part_index、part_count、path/value 及 text_offset/text_total 字节分片。按 next_offset 继续，最后页不代表全记录。covered_source 仅为真实原消息导航，须另读 locator；历史不自动成为当前事实或授权。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "query" => %{"type" => "string", "description" => "发现历史材料的字面关键词"},
            "run_id" => %{"type" => "string"},
            "run_sequence" => %{"type" => "integer", "minimum" => 1},
            "offset" => %{"type" => "integer", "minimum" => 0}
          },
          "anyOf" => [
            %{
              "required" => ["query"],
              "not" => %{
                "anyOf" => [%{"required" => ["run_id"]}, %{"required" => ["run_sequence"]}]
              }
            },
            %{"required" => ["run_id", "run_sequence"], "not" => %{"required" => ["query"]}}
          ],
          "additionalProperties" => false
        }
      },
      StoryTimeTool.spec(),
      ProseTool.candidate_read_spec(),
      ProseTool.spec(),
      OutlineTool.spec(),
      StructureTool.spec(),
      %{
        name: "propose_character",
        description:
          "明确新建人物，或修改已采纳人物主档案。新建不带 revision 并提供 name；修改必须先 read_archive/characters 读取完整目标，revision 选择实际 observation_ref 与 character:source_ref，只提交作者要求改变的字段。未提供的字段保持不变；role、summary、narrative_role 的 null 或 aliases 的空数组明确清除对应字段。不能仅凭同名更新、目标不明先查证或问作者；故事中的时间演化不是全局身份修订。逐字登记使用 register_author_content。used_materials 声明实际采用的材料，依据正文提炼须读取实际原文并选真实观察，摘要、未采纳候选不是已读正文。未采用旧材料的作者主动设定或自由设计填空数组，不强制正文先行。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "revision" => %{
              "type" => "object",
              "properties" => %{
                "observation_ref" => %{"type" => "string"},
                "source_ref" => %{
                  "type" => "string",
                  "description" => "实际 characters 观察供应的 character:ref"
                }
              },
              "required" => ["observation_ref", "source_ref"],
              "additionalProperties" => false
            },
            "name" => %{"type" => "string"},
            "used_materials" => CreativeMaterialBasis.selection_schema(),
            "role" => %{"type" => ["string", "null"]},
            "narrative_role" => %{
              "enum" => ["PROTAGONIST", "ANTAGONIST", "SUPPORTING", "MINOR", "ENSEMBLE_POV", nil]
            },
            "summary" => %{"type" => ["string", "null"]},
            "aliases" => %{"type" => "array", "items" => %{"type" => "string"}}
          },
          "required" => ["used_materials"],
          "additionalProperties" => false
        }
      },
      %{
        name: "propose_world_setting",
        description:
          "提交世界观规则、风俗文化、伏笔、关键剧情事实或风格约束候选供作者审阅与采纳。新增必须明确 category，不带 replacement。用途未定时先讨论。明确替换已采纳的全书世界规则时，先 read_archive/rules 读取完整真实条目，再提供 replacement 选择该来源和完整新 content，仅修改原规则内容。剧情时间推进、补充或例外不是替代。目标不明确先查证或询问，不把替代当新增。作者指定原文时使用 register_author_content。used_materials 声明实际采用的材料；依据正文提炼须读实际原文并选择真实观察，不把目录、摘要或未采纳候选当作正文。作者主动设定和自由设计未采用旧材料时填空数组，未解之事保持未定。",
        input_schema: %{
          "type" => "object",
          "properties" =>
            Map.merge(setting_metadata, %{
              "title" => %{"type" => "string"},
              "content" => %{"type" => "string"},
              "tags" => %{"type" => "array", "items" => %{"type" => "string"}},
              "used_materials" => CreativeMaterialBasis.selection_schema()
            }),
          "required" => ["content", "used_materials"],
          "anyOf" => [%{"required" => ["category"]}, %{"required" => ["replacement"]}],
          "additionalProperties" => false
        }
      },
      %{
        name: "propose_work_profile",
        schema_version: "propose_work_profile/v2",
        description:
          "就作品概况或全书规划提出可采纳的修改，只提交拟变更的字段。预计卷数 planned_volumes、连载形态 serial_form、目标篇幅 target_length（字）均可留待作者决定，不设默认值。叙事大纲另用 propose_outline。",
        input_schema: %{
          "type" => "object",
          "properties" =>
            Map.new(WorkProfile.fields(), fn field ->
              schema =
                if WorkProfile.quantity?(field),
                  do: %{"type" => "integer", "minimum" => 1},
                  else: %{"type" => "string", "minLength" => 1}

              {Atom.to_string(field), schema}
            end),
          "minProperties" => 1,
          "additionalProperties" => false
        }
      },
      AuthorContentTool.spec(setting_metadata),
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
  @spec execute(String.t(), map() | nil, String.t(), map()) :: map()
  def execute(name, args, call_id, context)
      when is_binary(name) and is_map(args) and is_map(context) do
    args = normalize_args(args)
    work_id = context.work_id

    case name do
      "read_archive" -> exec_declared_archive(work_id, args, call_id, context)
      "read_chapter" -> exec_read_chapter(work_id, args, call_id)
      "read_prose_candidate" -> exec_read_prose_candidate(args, call_id, context)
      "search_prose" -> exec_search_prose(work_id, args, call_id)
      "session_message_read" -> exec_history_read(context, args, call_id)
      "analyze_story_time" -> exec_story_time(args, call_id, context)
      "propose_prose" -> exec_propose_prose(args, call_id, context)
      "propose_outline" -> exec_propose_outline(args, call_id, context)
      "propose_structure" -> exec_propose_structure(args, call_id, context)
      "propose_character" -> exec_material_proposal("character_seed", args, call_id, context)
      "propose_world_setting" -> exec_material_proposal("world_setting", args, call_id, context)
      "propose_work_profile" -> propose_profile(args, call_id, context, nil)
      "register_author_content" -> exec_register_author_content(args, call_id, context)
      "ask_author" -> exec_ask_author(args, call_id)
      "wait_for_author" -> exec_wait_for_author(args, call_id, context)
      other -> error_result(call_id, "未知工具：#{other}", :unknown_tool)
    end
  end

  def execute(name, _invalid_args, call_id, context)
      when is_binary(name) and is_map(context) do
    error_result(call_id, "工具参数必须是 JSON 对象，请纠正参数。", :invalid_tool_arguments)
  end

  defp exec_story_time(args, call_id, context) do
    case StoryTimeTool.analyze(args, call_id, context, &source_version/2) do
      {:ok, observation} -> %{observation: observation, artifact: nil, question: nil}
      {:error, reason} -> error_result(call_id, StoryTimeTool.error_message(reason), reason)
    end
  end

  defp exec_read_prose_candidate(args, call_id, context) do
    case ProseTool.read_candidate(args, call_id, context) do
      {:ok, observation} ->
        %{observation: observation, artifact: nil, question: nil}

      {:error, reason} ->
        {message, code} = ProseTool.error_feedback(reason)
        error_result(call_id, message, code)
    end
  end

  defp exec_history_read(context, args, call_id) do
    case SessionHistory.read_history(context.work_id, context.session_id, args) do
      {:ok, page} ->
        {version, page} = Map.pop(page, :source_version)

        observation =
          page
          |> Map.update!(:content, &Map.put(&1, "material_kind", "historical"))
          |> Map.put(:call_id, call_id)

        observation =
          if is_binary(version),
            do:
              Map.put(
                observation,
                :versions,
                RequestIR.Observation.version_binding(call_id, version)
              ),
            else: observation

        %{observation: observation, artifact: nil, question: nil}

      {:error, reason} ->
        error_result(call_id, "无法读取指定会话历史，请核对消息坐标、续读偏移或检索条件。", reason)
    end
  end

  # New structure/targeted position reads use the actual supplied tool contract.
  defp exec_declared_archive(work_id, %{"facet" => facet} = args, call_id, context)
       when facet in ["structure", "chapters"] do
    if declared_version?(context, "read_archive", "read_archive/v7") do
      exec_read_archive(work_id, args, call_id, context)
    else
      error_result(call_id, "本次实际工具契约尚未提供结构位置读取。", :unknown_tool)
    end
  end

  defp exec_declared_archive(work_id, args, call_id, context),
    do: exec_read_archive(work_id, args, call_id, context)

  defp declared_version?(
         %{actual_request: %RequestIR{} = request, work_id: work_id},
         name,
         version
       ),
       do:
         request.run[:work_id] == work_id and
           RequestIR.Tools.schema_version(request, name) == version

  defp declared_version?(_, _, _), do: false

  defp exec_read_archive(work_id, args, call_id, context) do
    facet = to_string(args["facet"] || "")
    offset = parse_non_neg_int(args["offset"], 0)

    with {:ok, page} <- WorkArchiveService.read(work_id, facet, offset, args["target_ref"]),
         {:ok, observation} <- archive_observation(page, args, context[:actual_request], call_id) do
      %{observation: observation, artifact: nil, question: nil}
    else
      {:error, {:unknown_facet, _, _} = reason} ->
        error_result(call_id, "读取档案失败：#{inspect(reason)}", :unknown_facet)

      {:error, :invalid_archive_target} ->
        error_result(call_id, "该档案类别不支持这个目标引用。可省略 target_ref 分页核对实际对象。", :invalid_archive_target)

      {:error, reason} ->
        error_result(call_id, "读取档案失败：#{inspect(reason)}")
    end
  end

  @doc "Project actual archive material and an optional explicit creative target, never a hidden target inference."
  def archive_observation(%{facts: facts} = page, args, request, call_id) do
    with {:ok, target} <- creation_target(page, args, request, call_id),
         :ok <- fact_continuation(page, request) do
      content =
        %{"tool" => "read_archive", "facet" => page.facet, "facts" => facts}
        |> Map.merge(archive_material_metadata(page))

      content = if target, do: Map.put(content, "creation_target", target), else: content
      content = if facts == [], do: Map.put(content, "summary", "当前范围没有对象或位置。"), else: content

      {:ok,
       %{
         call_id: call_id,
         status: page.status,
         source_refs: page.refs,
         versions: RequestIR.Observation.version_binding(call_id, page.source_version),
         coverage: %{
           "kind" => "archive_fact_range",
           "offset" => page.offset,
           "returned" => page.returned,
           "total" => page.total
         },
         next_offset: page.next_offset,
         content: content
       }}
    end
  end

  defp fact_continuation(%{offset: 0}, _), do: :ok

  defp fact_continuation(page, %RequestIR{supply: %{}} = request) do
    if request.run[:work_id] == page.work_id and
         Enum.any?(RequestIR.usable_observations(request), fn obs ->
           obs.content["tool"] == "read_archive" and obs.content["facet"] == page.facet and
             obs.content["target_ref"] == page[:target_ref] and
             obs.coverage["kind"] == "archive_fact_range" and obs[:next_offset] == page.offset and
             Observation.source_version(obs) == page.source_version
         end) do
      :ok
    else
      {:error, :archive_continuation_unavailable}
    end
  end

  defp fact_continuation(_, _), do: {:error, :archive_continuation_unavailable}

  defp creation_target(_page, %{"for_operation" => nil}, _request, _call_id), do: {:ok, nil}

  defp creation_target(_page, args, _request, _call_id)
       when not is_map_key(args, "for_operation"), do: {:ok, nil}

  defp creation_target(
         %{facet: "chapters", target_ref: ref, status: "ok", facts: [%{"data" => position}]} =
           page,
         %{"for_operation" => "propose_prose"} = args,
         %RequestIR{} = request,
         call_id
       )
       when is_binary(ref) do
    goal = request.run[:goal] || %{}
    expected = args["expected_chapter_seq"]

    if page.work_id == request.run[:work_id] and is_integer(goal["version"]) and
         is_binary(goal["source_ref"]) and is_map(position["position_basis"]) and
         (is_nil(expected) or
            (position["chapter_seq_complete"] and position["chapter_seq"] == expected)) do
      {:ok,
       %{
         "observation_ref" => "observation:" <> call_id,
         "goal_version" => goal["version"],
         "goal_source_ref" => goal["source_ref"],
         "position_label" => position["position_label"],
         "title" => position["title"],
         "basis" => Map.put(position["position_basis"], "expected_chapter_seq", expected)
       }}
    else
      {:error, :prose_position_stale}
    end
  end

  defp creation_target(_, _, _, _), do: {:error, :structure_target_unavailable}

  defp archive_material_metadata(%{facet: "outline"} = page),
    do: %{
      "target_ref" => page[:target_ref],
      "material_kind" => if(page[:target_ref], do: "design", else: "design_directory")
    }

  defp archive_material_metadata(%{facet: facet} = page) when facet in ["structure", "chapters"],
    do: %{
      "target_ref" => page[:target_ref],
      "material_kind" => if(facet == "structure", do: "structure", else: "position_progress")
    }

  defp archive_material_metadata(%{facet: "pending"} = page),
    do: %{
      "target_ref" => page[:target_ref],
      "material_kind" =>
        if(page[:target_ref], do: "candidate_detail", else: "candidate_directory")
    }

  defp archive_material_metadata(_), do: %{}

  defp exec_read_chapter(work_id, args, call_id) do
    offset = Map.get(args, "offset", 0)
    chapter_id = resolve_chapter_id(work_id, args)

    with {:ok, ch} <- chapter_id && ReadingProjectionService.chapter_content(chapter_id, work_id),
         :ok <- validate_read_chapter_selector(ch, args),
         {:ok, page} <- ProseRevision.page(ch, offset) do
      header =
        "《#{ch.position_label} #{ch.title}》" <>
          if(ch.summary, do: "\n【大纲】#{ch.summary}", else: "")

      summary =
        if page.segments == [],
          do: header <> "\n（本章暂无已采纳正文）",
          else: header

      %{
        observation: %{
          call_id: call_id,
          status: if(page.offset == 0 and is_nil(page.next_offset), do: "ok", else: "partial"),
          source_refs: [
            %{
              ref: "chapter:#{ch.id}",
              label: ch.title,
              chapter_seq: ch.seq,
              chapter_seq_complete: ch.chapter_seq_complete,
              slot_ref: ch.slot_ref,
              reachable: ch.reachable,
              material_version: CreativeMaterialRepo.version("chapter", ch)
            }
          ],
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
          content:
            %{
              "tool" => "read_chapter",
              "chapter_id" => ch.id,
              "chapter_seq" => ch.seq,
              "chapter_seq_complete" => ch.chapter_seq_complete,
              "slot_ref" => ch.slot_ref,
              "reachable" => ch.reachable,
              "scene_positions" => RequestIR.json_value(ch.scene_positions),
              "source_hash" => ch.source_hash,
              "base_hash" => ch.base_hash,
              "segments" =>
                Enum.map(page.segments, &Map.new(&1, fn {k, v} -> {Atom.to_string(k), v} end)),
              "summary" => summary,
              "offset" => page.offset,
              "total_chars" => page.total_chars,
              "next_offset" => page.next_offset
            }
            |> then(fn content ->
              if args["formatting"] == true,
                do:
                  Map.put(
                    content,
                    "formatting_boundaries",
                    RequestIR.json_value(ProseRevision.formatting_page(ch, page))
                  ),
                else: content
            end)
        },
        artifact: nil,
        question: nil
      }
    else
      {:error, :invalid_chapter_seq} ->
        error_result(
          call_id,
          "chapter_seq 必须是正整数；已提供准确 chapter_id 时可省略 chapter_seq。",
          :invalid_chapter_seq
        )

      {:error, {:chapter_selector_conflict, label}} ->
        error_result(
          call_id,
          "chapter_id 当前指向「#{label}」，与提供的 chapter_seq 不一致或全书章号未确定。请先核对实际章节位置，不能按其中一项静默读取。",
          :chapter_selector_conflict
        )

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
          %{
            ref: "chapter:#{h.chapter_id}",
            label: h.chapter_title,
            chapter_seq: h.chapter_seq,
            chapter_seq_complete: Map.get(h, :chapter_seq_complete),
            position_label: Map.get(h, :position_label),
            slot_ref: Map.get(h, :slot_ref),
            material_version: CreativeMaterialRepo.version("search_excerpt", h)
          }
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
              "position_label" => Map.get(h, :position_label),
              "snippet" => h.snippet
            }
          end)
      }
    }
  end

  # Current source qualification uses the same owners as the actual read,
  # never model-supplied refs or a second version registry.
  @doc "可变观察的实际来源键；历史会话原文及候选回执不属于当前作品事实。"
  def mutable_source(%{content: %{"tool" => "read_archive", "facet" => facet} = content})
      when facet in ["outline", "structure", "chapters"],
      do: {:archive, facet, content["target_ref"]}

  def mutable_source(%{
        content: %{
          "tool" => "read_archive",
          "facet" => "pending",
          "target_ref" => "artifact:" <> _ = ref
        }
      }),
      do: {:archive, "pending", ref}

  def mutable_source(%{content: %{"tool" => "read_archive", "facet" => facet}}),
    do: {:archive, facet}

  def mutable_source(%{content: %{"tool" => "read_chapter", "chapter_id" => id}}),
    do: {:chapter, id}

  def mutable_source(%{content: %{"tool" => "read_prose_candidate", "candidate_ref" => ref}}),
    do: {:prose_candidate, ref}

  def mutable_source(%{
        content: %{"tool" => "analyze_story_time", "source_dependencies" => dependencies}
      }),
      do: {:story_time, dependencies}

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

  defp same_operation?(%{arguments: nil} = a, %{arguments: nil} = b),
    do: a.name == b.name and Map.get(a, :raw_arguments) == Map.get(b, :raw_arguments)

  defp same_operation?(a, b), do: a.name == b.name and a.arguments == b.arguments

  defp unchanged_kind(a, b) do
    alias NovelCommon.RequestIR.Observation

    cond do
      a.status == "unavailable" and b.status == "unavailable" and
        a.retryable == false and b.retryable == false and
        is_binary(a.content["error_code"]) and
        a.content["error_code"] == b.content["error_code"] and same_material?(a, b) ->
        "unchanged_rejection"

      a.status == "ok" and b.status == "ok" and
        a.content["status"] == "proposal_reused" and b.content["status"] == "proposal_reused" and
        is_binary(a.content["artifact_id"]) and
        a.content["artifact_id"] == b.content["artifact_id"] and same_material?(a, b) ->
        "unchanged_proposal"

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
  def source_version(work_id, {:archive, facet, target_ref})
      when facet in ["outline", "structure", "chapters"],
      do: WorkArchiveService.source_version(work_id, facet, target_ref)

  def source_version(work_id, {:archive, "pending", "artifact:" <> _ = ref}),
    do: WorkArchiveService.source_version(work_id, "pending", ref)

  def source_version(work_id, {:archive, facet}),
    do: WorkArchiveService.source_version(work_id, facet)

  def source_version(work_id, {:chapter, id}) do
    with {:ok, chapter} <- ReadingProjectionService.chapter_content(id, work_id),
         do: {:ok, chapter_material_version(chapter)}
  end

  def source_version(work_id, {:prose_candidate, ref}),
    do: ProseTool.candidate_version(work_id, ref)

  def source_version(work_id, {:story_time, dependencies}),
    do: StoryTimeTool.source_version(work_id, dependencies, &source_version/2)

  def source_version(work_id, :prose_search), do: ProseSearchRepo.source_version(work_id)

  @doc "正文观察版本覆盖实际供应的正文、位置、场序、标题及大纲。"
  defdelegate chapter_material_version(chapter),
    to: ReadingProjectionService,
    as: :material_version

  defp page_coverage(offset, returned, total),
    do: %{
      "kind" => "character_range",
      "offset" => offset,
      "returned" => returned,
      "total" => total
    }

  defp exec_propose_prose(args, call_id, context, source \\ nil) do
    case ProseTool.prepare(args, context, source) do
      {:ok, payload} ->
        result = exec_propose("prose_fragment", payload, call_id, context, source)

        result =
          if is_map(payload["revision_of"]) do
            update_in(
              result,
              [:observation, :content],
              &Map.put(&1, "revision_of", payload["revision_of"])
            )
          else
            result
          end

        if payload["mode"] == "create" do
          update_in(result, [:observation, :content], fn content ->
            content
            |> Map.put("proposed_chapter_ref", "chapter:" <> payload["chapter_id"])
            |> Map.put("proposed_scene_ref", "scene:" <> payload["scene_id"])
            |> Map.put(
              "structure_changes",
              get_in(payload, ["structure", "structure_changes"]) || []
            )
          end)
        else
          result
        end

      {:error, reason} ->
        {message, code} = ProseTool.error_feedback(reason)
        error_result(call_id, message, code)
    end
  end

  defp exec_propose(artifact_type, args, call_id, context, source \\ nil) do
    args = Map.drop(args, ["origin", "author_source"])

    args =
      if source,
        do: Map.merge(args, %{"origin" => "author_verbatim", "author_source" => source}),
        else: args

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

    artifact =
      if artifact_type == "work_profile" or
           (artifact_type in ["character_seed", "world_setting"] and is_nil(source)) do
        Map.put(
          artifact,
          "formal_context_basis",
          SessionHistory.supplied_formal_context_basis(context[:actual_request])
        )
      else
        artifact
      end

    # Who supplied the words is independent of which discussion produced the proposal.
    artifact =
      if artifact_type in ["prose_fragment", "character_seed", "world_setting", "work_profile"] do
        case SessionHistory.supplied_reconsideration(context[:actual_request]) do
          %{"work_id" => work, "session_id" => session, "turn_ref" => turn} = origin
          when work == context.work_id and session == context.session_id and
                 turn == context.turn_id ->
            Map.put(artifact, "reconsideration_context", origin)

          _ ->
            artifact
        end
      else
        artifact
      end

    case existing_creative_proposal(artifact, context, source) do
      nil ->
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
              "summary" =>
                if(args["mode"] == "format_only",
                  do: "已生成候选「#{title}」，应用已计算排版预览；作者可采纳或舍弃，尚未写入正文。",
                  else: "已生成候选「#{title}」，提交时为待采纳。此回执仅记录生成，当前作者可用操作见 read_archive 的 pending。"
                )
            }
          },
          artifact: artifact,
          question: nil
        }

      existing ->
        reused_creative_proposal(existing, call_id)
    end
  end

  defp existing_creative_proposal(
         %{"artifact_type" => type, "formal_context_basis" => %{} = basis} = artifact,
         %{actual_request: %RequestIR{supply: %{}, run: run} = request} = context,
         nil
       )
       when type in ["character_seed", "world_setting"] do
    goal = get_in(run, [:goal, "source_ref"])

    if is_binary(goal) and run.work_id == context.work_id and
         run.session_id == context[:session_id] and
         run.parent_turn_ref == context.turn_id and
         Enum.any?(request.messages, fn m ->
           get_in(m, [:canonical_ref, :run_id]) == run.run_id and
             match?(%{ref: ^goal}, RequestIR.MessageCoverage.author_source(m, run))
         end) and CreativeMaterialRepo.formal_context_changes(basis, {:ok, basis}) == :unchanged do
      match = fn entry ->
        entry["adoption_status"] == "TENTATIVE" and
          entry["artifact_type"] == type and
          entry["payload"] == artifact["payload"] and
          entry["formal_context_basis"] == basis
      end

      Enum.find(context[:new_artifacts] || [], match) ||
        request
        |> SessionHistory.current_goal_proposals()
        |> then(
          &NovelPersistence.AdoptionRepository.pending_creative_proposals(context.work_id, &1)
        )
        |> Enum.find(match)
    end
  end

  defp existing_creative_proposal(_, _, _), do: nil

  defp reused_creative_proposal(entry, call_id) do
    id = entry["artifact_id"]

    %{
      artifact: nil,
      question: nil,
      observation: %{
        call_id: call_id,
        status: "ok",
        source_refs: [%{ref: "artifact:#{id}", label: entry["title"]}],
        content: %{
          "material_kind" => "proposal_receipt",
          "status" => "proposal_reused",
          "artifact_id" => id,
          "artifact_type" => entry["artifact_type"],
          "adoption_status" => "TENTATIVE",
          "summary" => "同一作者目标下，该完整方案及实际判断依据已形成待采纳候选；复用原件，不重复生成或采纳。"
        }
      }
    }
  end

  # Both model-created setting families use the same real material binding
  # as prose. Original author selections enter here with an explicit empty
  # dependency list and their separately verified author_source.
  defp exec_material_proposal(type, args, call_id, context, source \\ nil) do
    {selected, args} = Map.pop(args, "used_materials")
    args = Map.drop(args, ["origin", "author_source"])

    with {:ok, materials} <-
           CreativeMaterialBasis.bind(context.work_id, context[:actual_request], selected),
         :ok <- CreativeMaterialRepo.verify(context.work_id, materials) do
      case type do
        "character_seed" -> exec_propose_character(args, call_id, context, source, materials)
        "world_setting" -> exec_propose_world_setting(args, call_id, context, source, materials)
      end
    else
      {:error, reason} ->
        code = if is_tuple(reason), do: elem(reason, 0), else: reason
        error_result(call_id, CreativeMaterialBasis.error_message(reason), code)
    end
  end

  defp exec_propose_character(args, call_id, context, source, materials) do
    with true <- Map.keys(args) -- (Character.profile_keys() ++ ["revision"]) == [],
         {:ok, patch} <- Character.profile_patch(Map.take(args, Character.profile_keys())),
         true <- map_size(patch) > 0 do
      if Map.has_key?(args, "revision") do
        with {:ok, [basis]} <-
               CreativeMaterialBasis.bind(context.work_id, context[:actual_request], [
                 args["revision"]
               ]),
             {:ok, old} <- CreativeMaterialRepo.character_target(context.work_id, basis),
             before = Map.take(Character.profile_values(old), Map.keys(patch)),
             true <- before != patch do
          payload =
            Map.merge(patch, %{
              "mode" => "revise",
              "revision" => %{"basis" => basis, "before" => before, "target_name" => old.name}
            })

          exec_propose(
            "character_seed",
            Map.put(payload, "material_basis", materials),
            call_id,
            context,
            source
          )
        else
          false ->
            error_result(call_id, "人物档案已是该内容，无需修改。", :character_revision_unchanged)

          _ ->
            error_result(
              call_id,
              "人物修订未形成候选：请重新读取当前人物完整档案并选择实际 observation_ref、character:source_ref，只提交作者要求改变的字段。",
              :character_revision_source_required
            )
        end
      else
        if Map.has_key?(patch, "name"),
          do:
            exec_propose(
              "character_seed",
              Map.merge(patch, %{"mode" => "create", "material_basis" => materials}),
              call_id,
              context,
              source
            ),
          else: error_result(call_id, "新建人物必须有名称。已有角色请绑定实际人物来源。", :character_name_required)
      end
    else
      _ -> error_result(call_id, "人物提案字段不符合当前契约，请明确新建或真实来源修订。", :invalid_character_fields)
    end
  end

  defp exec_propose_world_setting(args, call_id, context, source, materials) do
    allowed = ~w(title content category tags replacement)

    cond do
      Map.keys(args) -- allowed != [] or not is_binary(args["content"]) or
          String.trim(args["content"]) == "" ->
        error_result(call_id, "设定提案必须有实际内容，并仅使用当前设定字段。", :invalid_setting_fields)

      Map.has_key?(args, "replacement") ->
        with {:ok, [basis]} <-
               CreativeMaterialBasis.bind(context.work_id, context[:actual_request], [
                 args["replacement"]
               ]),
             {:ok, old} <- CreativeMaterialRepo.world_rule_target(context.work_id, basis),
             content when is_binary(content) <- args["content"],
             true <- String.trim(content) != "" and content != old.content,
             true <- Map.get(args, "category", "world_rule") == "world_rule",
             true <- Map.get(args, "title", old.summary) == old.summary,
             true <- Map.get(args, "tags", old.tags || []) == (old.tags || []) do
          payload = %{
            "title" => old.summary,
            "content" => content,
            "category" => "world_rule",
            "tags" => old.tags || [],
            "replacement" => %{
              "basis" => basis,
              "before" => old.content,
              "version" => old.version
            }
          }

          exec_propose(
            "world_setting",
            Map.put(payload, "material_basis", materials),
            call_id,
            context,
            source
          )
        else
          _ ->
            error_result(
              call_id,
              "设定替代未形成候选：请读取当前作品完整的有效全书世界规则，使用实际 observation_ref 和 memory:ref，提供不同的完整新内容；原标题、标签和适用范围保持不变。若目标已变化请重新核对。",
              :setting_revision_source_required
            )
        end

      is_nil(WorldSetting.memory_type(args)) ->
        error_result(
          call_id,
          "未生成设定候选。新增设定须明确 category（#{Enum.join(WorldSetting.categories(), "、")}）。用途未定时保留原文，先与作者讨论。",
          :setting_category_required
        )

      true ->
        exec_propose(
          "world_setting",
          Map.put(args, "material_basis", materials),
          call_id,
          context,
          source
        )
    end
  end

  defp exec_propose_outline(args, call_id, context) do
    case OutlineTool.prepare(context.work_id, args, context[:actual_request]) do
      {:ok, :no_change} ->
        %{
          artifact: nil,
          question: nil,
          observation: %{
            call_id: call_id,
            status: "ok",
            source_refs: [],
            content: %{
              "material_kind" => "proposal_receipt",
              "status" => "no_change",
              "summary" => "当前规划已包含该设计，没有产生候选。"
            }
          }
        }

      {:ok, %{payload: payload, changes: changes}} ->
        result = exec_propose("outline", payload, call_id, context)

        update_in(result, [:observation, :content], fn content ->
          content
          |> Map.put("summary", "已形成待采纳的大纲候选；尚未写入正式作品。")
          |> Map.put("proposed_effects", RequestIR.json_value(OutlineProposal.effects(changes)))
          |> Map.put("structure_changes", payload["structure_changes"])
        end)

      {:error, {:outline_read_required, ref}} ->
        target = ref

        error_result(
          call_id,
          "请先使用 read_archive 的 outline 完整读取当前目标：#{target}，再提交候选。",
          :outline_read_required
        )

      {:error, {:structure_read_required, target}} ->
        error_result(call_id, "请先完整读取实际结构目标 #{target}，再提交组合候选。", :structure_read_required)

      {:error, {:structure_kind_mismatch, _} = reason} ->
        error_result(call_id, StructureTool.kind_error_message(reason), :structure_kind_mismatch)

      {:error, {code, path}} ->
        detail =
          case code do
            :invalid_outline_position -> "使用合法的卷内首尾或真实同卷章节前后位置，不使用章号或虚构锚点"
            _ -> "请按工具契约仅提交本次实际需要修改的字段"
          end

        result = error_result(call_id, "大纲操作无法执行，请修正 #{path}：#{detail}（#{code}）。", code)
        put_in(result, [:observation, :content, "path"], path)

      {:error, reason} ->
        error_result(call_id, "无法核定当前大纲：#{inspect(reason)}", :outline_target_unavailable)
    end
  end

  defp exec_propose_structure(args, call_id, context) do
    if declared_version?(context, "propose_structure", StructureTool.spec().schema_version) do
      case StructureTool.prepare(context.work_id, args, context[:actual_request]) do
        {:ok, :no_change} ->
          %{
            artifact: nil,
            question: nil,
            observation: %{
              call_id: call_id,
              status: "ok",
              source_refs: [],
              content: %{
                "material_kind" => "proposal_receipt",
                "status" => "no_change",
                "summary" => "没有实际结构变化，未创建候选。"
              }
            }
          }

        {:ok, %{payload: payload} = plan} ->
          result = exec_propose("structure", payload, call_id, context)
          # The candidate receipt describes a prospective effect, not canon.
          update_in(result, [:observation, :content], fn content ->
            content
            |> Map.put("summary", "已形成待采纳的结构候选；尚未建立或改变正式位置。")
            |> Map.put(
              "proposed_slot_refs",
              Enum.map(plan.slot_changes, &StructureProposal.wire(&1.slot_ref))
            )
            |> Map.put("proposed_objects", payload["created_objects"])
            |> Map.put("structure_changes", payload["structure_changes"])
            |> Map.put("preview", payload["preview"])
          end)

        {:error, {:structure_read_required, target}} ->
          error_result(call_id, "请先完整读取实际结构目标 #{target}，再提出候选。", :structure_read_required)

        {:error, {:structure_kind_mismatch, _} = reason} ->
          error_result(
            call_id,
            StructureTool.kind_error_message(reason),
            :structure_kind_mismatch
          )

        {:error, reason} when is_atom(reason) ->
          error_result(call_id, "结构操作无法执行：#{reason}。请核对真实位置和操作契约。", reason)

        {:error, _} ->
          error_result(call_id, "无法核定当前结构。", :structure_target_unavailable)
      end
    else
      error_result(call_id, "本次实际工具契约尚未提供结构提案。", :unknown_tool)
    end
  end

  defp propose_profile(fields, call_id, context, source) do
    case WorkProfile.changes(fields, if(source, do: :author, else: :model)) do
      {:ok, _} ->
        exec_propose("work_profile", fields, call_id, context, source)

      {:error, reason} ->
        error_result(call_id, "概况候选未生成。只填写要改的概况字段，预计卷数和目标字数用正整数，文字字段需有内容。未定字段请省略。", reason)
    end
  end

  defp exec_register_author_content(args, call_id, context) do
    type = args["artifact_type"]

    cond do
      type == "structure" ->
        error_result(call_id, "结构变更不能登记为作者原文，请使用明确结构提案。", :structure_source_required)

      type in ["outline", "chapter_plan"] ->
        error_result(call_id, "大纲的结构化提炼请使用 propose_outline，并保留原作者消息。", :outline_source_required)

      true ->
        case AuthorContentTool.prepare(args, context) do
          {:ok, payload, source} ->
            key = source["registration_key"]

            existing =
              Enum.find(context[:new_artifacts] || [], fn artifact ->
                get_in(artifact, ["payload", "author_source", "registration_key"]) == key
              end) ||
                NovelPersistence.AdoptionRepository.author_registration(context.work_id, key)

            cond do
              existing != nil ->
                existing_registration(existing, call_id)

              type == "prose_fragment" ->
                exec_propose_prose(
                  Map.put(payload, "used_materials", []),
                  call_id,
                  context,
                  source
                )

              type == "character_seed" ->
                exec_material_proposal(
                  type,
                  Map.put(payload, "used_materials", []),
                  call_id,
                  context,
                  source
                )

              type == "world_setting" ->
                exec_material_proposal(
                  type,
                  Map.put(payload, "used_materials", []),
                  call_id,
                  context,
                  source
                )

              type == "work_profile" ->
                propose_profile(payload, call_id, context, source)
            end

          {:error, :invalid_author_registration_fields = reason} ->
            error_result(
              call_id,
              "登记字段位置有误。顶层只接受 artifact_type、author_content_source_ref、source_fields 与 payload。原文选择放在 source_fields，目标和类别放在 payload。",
              reason
            )

          {:error, reason} ->
            error_result(call_id, "原文登记未完成：请提供本次实际供应的作者消息来源及明确的原文范围，不能以模型生成内容代替原文。", reason)
        end
    end
  end

  defp existing_registration(entry, call_id) do
    id = entry["artifact_id"]
    status = entry["adoption_status"]

    %{
      artifact: nil,
      question: nil,
      observation: %{
        call_id: call_id,
        status: "ok",
        source_refs: [%{ref: "artifact:#{id}", label: entry["title"]}],
        content: %{
          "material_kind" => "proposal_receipt",
          "status" => "already_registered",
          "artifact_id" => id,
          "adoption_status" => status,
          "summary" => "此原文与目标已经登记，保留现有候选及实际裁决，不重复生成。"
        }
      }
    }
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

  @doc "An explicit identity and explicit ordinal must describe the same actual read target."
  def validate_read_chapter_selector(chapter, %{"chapter_seq" => seq})
      when is_integer(seq) and seq > 0 do
    if chapter.chapter_seq_complete and seq == chapter.seq,
      do: :ok,
      else: {:error, {:chapter_selector_conflict, "#{chapter.position_label} #{chapter.title}"}}
  end

  def validate_read_chapter_selector(_chapter, %{"chapter_seq" => _}),
    do: {:error, :invalid_chapter_seq}

  def validate_read_chapter_selector(_chapter, _args), do: :ok

  defp resolve_chapter_id(work_id, args) do
    cond do
      is_binary(args["chapter_id"]) and args["chapter_id"] != "" ->
        args["chapter_id"]

      seq = parse_pos_int(args["chapter_seq"], nil) ->
        work_id
        |> ReadingProjectionService.chapter_directory()
        |> Enum.find(&(&1.seq == seq and &1.chapter_seq_complete and is_binary(&1.id)))
        |> case do
          %{id: id} -> id
          _ -> nil
        end

      true ->
        nil
    end
  end

  defp artifact_title("prose_fragment", args) do
    title =
      args["chapter_title"] || (args["chapter_seq"] && "第#{args["chapter_seq"]}章 正文候选") || "正文候选"

    cond do
      args["mode"] == "format_only" -> title <> "（排版方案）"
      is_map(args["revision_of"]) -> title <> "（修订稿）"
      true -> title
    end
  end

  defp artifact_title("outline", args), do: args["title"] || "大纲规划候选"
  defp artifact_title("structure", args), do: args["title"] || "作品结构候选"

  defp artifact_title("character_seed", args),
    do: get_in(args, ["revision", "target_name"]) || args["name"] || "人物档案候选"

  defp artifact_title("world_setting", args), do: args["title"] || "世界观与设定候选"
  defp artifact_title("work_profile", args), do: args["title"] || "作品概况候选"
  defp artifact_title(_, args), do: args["title"] || "创作候选"

  defp normalize_args(args) when is_map(args),
    do: Map.new(args, fn {k, v} -> {to_string(k), v} end)

  defp parse_non_neg_int(v, _default) when is_integer(v) and v >= 0, do: v
  defp parse_non_neg_int(_, default), do: default

  defp parse_pos_int(v, _default) when is_integer(v) and v > 0, do: v
  defp parse_pos_int(_, default), do: default
end
