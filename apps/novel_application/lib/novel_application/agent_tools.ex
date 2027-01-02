defmodule NovelApplication.AgentTools do
  @moduledoc """
  统一主 Agent 的原生工具目录与执行器。

  严格边界：
  - 只读工具（`read_archive` / `read_chapter` / `search_prose`）强制绑定当前 `work_id`；
  - 提案工具交付候选，正式写入需核对作者授权和当前交付资格。
  - 普通提问与等待由 `ask_author` 的登记、单题等答、核齐后等答及换题分支办理；未决问题只限制真正依赖该选择的当前委托，
    作者可以改口或发出不依赖该问题的新要求。
  - 问答裁决只执行实际题内效果；普通对话的明确作者决定由同一实际原件、作者输入、
    版本与资格核定，不能以候选身份自我授权或绕过正式写入边界。
  """

  alias NovelApplication.{
    AuthorContentTool,
    AuthorQuestionTool,
    CharacterProposal,
    CreativeMaterialBasis,
    LaterQuestion,
    OutlineTool,
    ProseCorrection,
    ProseInput,
    ProseReview,
    ProseTool,
    QuestionAnswers,
    QuestionWait,
    ReadingProjectionService,
    SessionHistory,
    StoryTimeTool,
    StructureTool,
    WorkArchiveService,
    WorldRuleProposal,
    WorldRuleRead,
    WritingRuleProposal,
    WritingRuleRead
  }

  alias NovelFoundation.ID
  alias NovelPersistence.{CreativeMaterialRepo, ProseSearchRepo}

  alias NovelDomain.{OutlineProposal, WorkProfile, WorldSetting}
  alias NovelCommon.RequestIR
  alias NovelApplication.{MaterialPage, MaterialSource}
  alias NovelCommon.RequestIR.Observation
  alias NovelApplication.{WorkDecisionBatch, WorkDecisionTool}
  @decision_tools NovelDomain.WorkDecision.tools()
  @passage_tool NovelDomain.CharacterPassage.tool()
  @retract_attribution_tool NovelApplication.CharacterPassageCorrection.retract_tool()
  @author_attribution_tool NovelApplication.CharacterPassageCorrection.author_tool()
  @summary_correction_tool NovelApplication.CharacterPassageCorrection.summary_tool()
  @archive_version "read_archive/v18"

  @doc "提供给 Provider 投影层的原生 tool schema 列表。"
  @spec specs(map() | nil, [String.t()], map()) :: [map()]
  def specs(review \\ nil, open_refs \\ [], state \\ %{}) do
    can_wait = is_nil(Map.get(state, :waiting))
    confirmation = AuthorQuestionTool.visible_confirmation(state)
    can_confirm_new = can_wait and Map.get(state, :open_questions, []) == []

    can_confirm =
      can_confirm_new or
        not is_nil(confirmation)

    setting_metadata = %{
      "category" => %{
        "type" => "string",
        "enum" => WorldSetting.categories() -- ~w(world_rule style_rule constraint)
      }
    }

    [
      NovelApplication.CharacterRead.spec("find_characters"),
      NovelApplication.CharacterRead.spec("read_character_profile"),
      NovelApplication.CharacterRead.spec("read_character_experiences"),
      WorldRuleRead.spec(),
      WritingRuleRead.spec(),
      NovelApplication.AuthorDecisionRead.spec(),
      %{
        name: "read_archive",
        schema_version: @archive_version,
        description:
          "按需读取作品档案。profile 是当前正式作品资料（书名、简介、预计卷数、创作方向等），核对已保存的作品资料或旧规划是否已实现时读取 profile；它与 outline 大纲、structure 目录以及 stats 统计不同。新章可在 propose_prose 中表达明确章序或实际相邻位置，由应用定位并随稿准备目录。无需先读取完整底层结构或另建卷章。作者明确要求独立调整目录时也先读 structure，完整供给后才提供结构变更工具。作者取舍和暂缓用 read_author_decisions 查阅。人物识别和长期资料分别用 find_characters 与 read_character_profile。人物经历用 read_character_experiences 查阅，不能以姓名或同章推定正式身份、共同参与。拟稿时仍按章核原文与实际采用的材料。全部类别供应真实对象 facts；完整对象以 data 表达，过长对象以同 ref 的 part_index/part_count 字段片段表达，向本工具仅传实际返回的 next_cursor 续读同版本全部片段。structure 为实际卷章场位置与挂接关系；chapters 为章位及正文存在事实，不等于已读或已完成；children_known=false 表示章位置未知，chapter_seq_complete=false 表示全书章号未确定。普通读取不改变目标；需要明确选择已有章时 chapters 可带 for_operation=propose_prose 和 target_ref，明确章号带 expected_chapter_seq；拟写新章可用同一 for_operation 加 chapter_target 表达位置，只核位置，不提供卷名、章名或场名；查询不是交稿必经步骤。outline 省略 target_ref 查设计目录，按返回的 ref 读取整书大纲、卷章设计或节点。节点 ref 在 design 中，design_state=absent 表示尚未规划，不是正式剧情。查找历史交付用 search_deliveries 定位；已知正确原件用 read_delivery 的 artifact_ref 直接读取。依赖不同写法且作者没有指定时，必须先问，不能用最新一稿作默认。明确授权且核实真实原件才可按作者决定执行。带 discussion_reason 的原稿暂不能直接采用。changed_scopes 仅供按需查阅，表示其他档案有变化，空数组表示范围未知。不要单凭它中止、重交或索要再次确认。discussion_only_reason 表示原写入目标已占用，稿件仍作为历史原件保留，可在主对话重新讨论；不代表作者舍弃稿件。实际交付原件统一用 read_delivery 的 artifact_ref（artifact:ref）按身份查阅，含历史已决原稿。目录、交稿索引、统计及结构位置不授文学资格，不按标题猜身份。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "facet" => %{
              "type" => "string",
              "enum" => WorkArchiveService.facets() -- ~w(decisions later characters rules),
              "description" => "要查阅的档案类别"
            },
            "target_ref" => %{
              "type" => "string",
              "description" =>
                "structure 使用实际 slot:kind:uuid 或 work/volume/chapter/scene ref；chapters 使用实际 chapter slot 或 chapter ref；outline 使用 main_outline/volume_plan/volume_blueprint/chapter/plot_point/revelation/scene_plan ref。原稿引用不属于正式档案目标，统一用 read_delivery。"
            }
          },
          "required" => ["facet"],
          "oneOf" => [
            %{
              "properties" => %{"facet" => %{}, "target_ref" => %{}},
              "additionalProperties" => false
            },
            %{
              "properties" => %{
                "facet" => %{"enum" => ["chapters"]},
                "target_ref" => %{"type" => "string", "minLength" => 1},
                "for_operation" => %{
                  "type" => "string",
                  "enum" => ["propose_prose"],
                  "description" => "显式定位已有章或章位；与 chapter_target 的拟写位置查询分开。"
                },
                "expected_chapter_seq" => %{
                  "type" => "integer",
                  "minimum" => 1,
                  "description" => "核对已指定的真实章位是否对应作者给出的全书章号。"
                }
              },
              "required" => ~w(facet target_ref for_operation),
              "additionalProperties" => false
            },
            %{
              "properties" => %{
                "facet" => %{"enum" => ["chapters"]},
                "for_operation" => %{"enum" => ["propose_prose"]},
                "chapter_target" =>
                  ProseInput.creation_target_schema(
                    NovelDomain.ProseCreation.position_fields() ++
                      [{"chapter_seq", ~w(chapter_seq)}],
                    :position
                  )
              },
              "required" => ~w(facet for_operation chapter_target),
              "additionalProperties" => false
            }
          ]
        }
      },
      %{
        name: "read_chapter",
        schema_version: "read_chapter/v6",
        description:
          "读取已有章的底稿和版本，segments 只含正式写入原文。author_attributions 是该页作者明确纠正的有效或已否定归属，独立于正文；回答所指人物时核对作者原话和原文，不能称作者纠正已写入正文。已有章即使还没有正文，写首场前也要读该章。目录、章设计和前章原文不能代替拟写章底稿。修改已交付但尚未入书的原稿请用 read_delivery。修改或追加正式章，须在作者最新发言后用本工具取底稿，之前读过也要重读。局部修改读到所改部分，追加读到末页，整章替换读全同一版，再按新提供的操作交稿。prose_sections 只列已有正式正文的真实场引用和顺序，多项时用各 scene_ref 提交完整场正文，应用保留场结构；这些是底稿组织，不是要写进正文的标题。章纲如有则标为【大纲】。chapter_design_source 可按需查本章的正式规划。作者询问曾随稿准备的工作设计时可用 working_design_only=true，返回历史交付所依据的设计，不是正式章纲或可修订正文。入口不代表读过设计，规划不代表已经发生。已知准确全书章号就直接传 chapter_seq；目录或检索提供 chapter_source 时直接使用其 arguments，不自行截取或拼接 UUID。chapter_id 只使用已核的真实章节编号，两者同时给出须同一章。segments 按原文顺序供应文字(text)、真实分隔(line_break)、合成场间分隔(scene_separator)。t引用仅文字、b引用为实际分隔，合成场间分隔或未完整供给片段 ref 为空、不可编辑；引用仅同一实际 base_hash 有效。向本工具仅传实际返回的 next_cursor 续读；最后页不代表整章。局部改字不重写分隔，改变范围结构须明确操作。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "chapter_id" => %{
              "type" => "string",
              "description" => "本书真实章节编号；直接使用已提供的 chapter_source.arguments.chapter_id"
            },
            "chapter_seq" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "已知准确全书章号时直接使用；与 chapter_id 同时提供时必须指向同一真实章节"
            },
            "formatting" => %{"type" => "boolean", "description" => "仅排版时设 true，返回实际页可选换行边界。"},
            "working_design_only" => %{
              "type" => "boolean",
              "description" => "按需回查已入书稿件所关联的历史工作设计，不返回正式正文或扩大修订资格。"
            }
          },
          "anyOf" => [%{"required" => ["chapter_id"]}, %{"required" => ["chapter_seq"]}],
          "oneOf" => [
            %{
              "required" => ["working_design_only"],
              "properties" => %{"working_design_only" => %{"const" => true}},
              "not" => %{"required" => ["formatting"]}
            },
            %{"properties" => %{"working_design_only" => %{"const" => false}}}
          ],
          "additionalProperties" => false
        }
      },
      %{
        name: "search_prose",
        schema_version: "search_prose/v4",
        description:
          "在当前作品正式正文中全文检索关键词，返回实际命中章节和上下文片段。可限定一个实际卷或全书章序区间，不同时传两类范围。未返回全部命中时仅传本工具给出的 next_cursor 继续，换条件重新查。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "query" => %{"type" => "string", "description" => "搜索关键词"},
            "limit" => %{"type" => "integer", "minimum" => 1, "maximum" => 10},
            "volume_ref" => %{
              "type" => "string",
              "minLength" => 1,
              "description" => "实际已核的本书卷引用，仅查此卷。"
            },
            "from_chapter_seq" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "全书起章号（含）。"
            },
            "to_chapter_seq" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "全书止章号（含），不得早于起章。"
            }
          },
          "required" => ["query"],
          "oneOf" => [
            %{
              "not" => %{
                "anyOf" => [
                  %{"required" => ["volume_ref"]},
                  %{"required" => ["from_chapter_seq"]},
                  %{"required" => ["to_chapter_seq"]}
                ]
              }
            },
            %{
              "required" => ["volume_ref"],
              "not" => %{
                "anyOf" => [
                  %{"required" => ["from_chapter_seq"]},
                  %{"required" => ["to_chapter_seq"]}
                ]
              }
            },
            %{
              "required" => ["from_chapter_seq", "to_chapter_seq"],
              "not" => %{"required" => ["volume_ref"]}
            }
          ],
          "additionalProperties" => false
        }
      },
      %{
        name: SessionHistory.history_tool(),
        schema_version: "session_message_read/v3",
        description:
          "在当前会话按 query 查原始内容，不重复搜索回查参数和结果副本。命中只给坐标和路径。或使用目录返回的 run_id、run_sequence 定位原记录。entries 依序为 record 元数据、block 原内容块、checkpoint 的 covered_source 覆盖目录。完整 data 保留对象，超长项用同 kind/index 的 part_index、part_count、path/value 及 text_offset/text_total 字节分片。向本工具仅传实际返回的 next_cursor 继续，最后页不代表全记录。covered_source 仅为真实原消息导航，须另读 locator；历史不自动成为当前事实或授权。",
        input_schema: %{
          "type" => "object",
          "properties" => %{
            "query" => %{"type" => "string", "description" => "发现历史材料的字面关键词"},
            "run_id" => %{"type" => "string"},
            "run_sequence" => %{"type" => "integer", "minimum" => 1}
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
      NovelApplication.DeliverySearch.spec(),
      NovelApplication.DeliveryRead.template(),
      ProseInput.spec(review, can_confirm),
      OutlineTool.spec(can_confirm, state),
      OutlineTool.working_spec(),
      StructureTool.spec(can_confirm_new),
      CharacterProposal.spec("propose_new_character", can_confirm_new),
      CharacterProposal.spec("propose_existing_character_profile", can_confirm_new),
      WorldRuleProposal.spec("propose_new_world_rule", can_confirm_new),
      WorldRuleProposal.spec("propose_world_rule_replacement", can_confirm_new),
      WritingRuleProposal.spec("propose_style_rule", can_confirm_new),
      WritingRuleProposal.spec("propose_writing_constraint", can_confirm_new),
      %{
        name: "propose_world_setting",
        schema_version: "propose_world_setting/v4",
        description:
          "交付伏笔与悬念、关键剧情事实等设定稿供作者阅读。确认意图按本次实际 request_confirmation 参数声明填写，不存在另行点击采纳。新增必须明确 category。用途未定时先讨论。世界规则的新增和替换分别用 propose_new_world_rule 和 propose_world_rule_replacement；全书风格规则和创作约束分别用 propose_style_rule 和 propose_writing_constraint，不在此工具中办理。作者指定原文时使用 propose_verbatim_content。依据正文提炼须读实际原文，不把目录、摘要或尚未入书的交付原稿当作正文。used_materials 只填本次实际采用的材料短引用，未解之事保持未定。",
        input_schema:
          %{
            "type" => "object",
            "properties" =>
              Map.merge(setting_metadata, %{
                "title" => %{"type" => "string"},
                "content" => %{"type" => "string"},
                "tags" => %{"type" => "array", "items" => %{"type" => "string"}},
                "used_materials" => CreativeMaterialBasis.selection_schema()
              }),
            "required" => ["category", "content", "used_materials"],
            "additionalProperties" => false
          }
          |> NovelApplication.QuestionInput.with_confirmation(can_confirm_new)
      },
      %{
        name: "propose_work_profile",
        schema_version: "propose_work_profile/v5",
        description:
          "交付作品概况或全书规划的变更，只提交拟变更的字段；确认意图按本次实际 request_confirmation 参数声明填写。synopsis 为给读者的作品简介，tags 为标签文本，style_summary 为整体文风，具体规则另用设定。预计卷数 planned_volumes、连载形态 serial_form、目标篇幅 target_length（字）均可留待作者决定，不设默认值。叙事大纲另用 propose_outline。",
        input_schema:
          %{
            "type" => "object",
            "properties" =>
              Map.new(WorkProfile.fields(), fn field ->
                schema =
                  if WorkProfile.quantity?(field),
                    do: %{"type" => "integer", "minimum" => 1},
                    else: %{"type" => "string", "minLength" => 1}

                {Atom.to_string(field), schema}
              end),
            "anyOf" => Enum.map(WorkProfile.fields(), &%{"required" => [Atom.to_string(&1)]}),
            "additionalProperties" => false
          }
          |> NovelApplication.QuestionInput.with_confirmation(can_confirm_new)
      },
      NovelApplication.CharacterPassageTool.spec(),
      NovelApplication.CharacterPassageCorrection.retract_spec(),
      NovelApplication.CharacterPassageCorrection.author_spec(),
      NovelApplication.CharacterPassageCorrection.summary_spec(),
      AuthorContentTool.spec()
    ] ++
      List.wrap(NovelApplication.QuestionInput.spec_for([], state, open_refs)) ++
      List.wrap(NovelApplication.DeliveryConfirmationTool.offer(state)) ++
      [ProseReview.template(), ProseInput.revision_template(can_confirm)] ++
      WorkDecisionTool.specs() ++
      NovelApplication.DeliveryDecisionTool.specs() ++
      QuestionAnswers.resolution_specs(state, confirmation)
  end

  @doc "校验原始调用后，只在执行批次还原补正。题数与实际授权按还原后的请求核对。"
  def prepare_calls(request, calls, permitted) do
    rejected = rejected_calls(request, calls, permitted)

    patches =
      for %{name: "propose_prose", arguments: %{"correction_of" => ref}, call_id: id} <- calls,
          not Map.has_key?(rejected, id),
          do: ref

    if patches == [] do
      {calls, rejected}
    else
      pending = SessionHistory.prose_corrections(request)
      counts = Enum.frequencies(patches)
      specs = RequestIR.Tools.tool_specs(request)

      Enum.map_reduce(calls, rejected, fn
        %{name: "propose_prose", arguments: %{"correction_of" => ref} = patch, call_id: id} = call,
        errors
        when not is_map_key(errors, id) ->
          if counts[ref] == 1 and Map.has_key?(pending, ref) do
            effective = %{call | arguments: ProseCorrection.restore(pending, patch)}

            case NovelCommon.Contracts.ToolArgumentSchema.validate(effective, specs) do
              :ok -> {effective, errors}
              error -> {effective, Map.put(errors, id, rejection(effective, error))}
            end
          else
            result = error_result(id, "未交稿。请只引用一份本次可核实的失败输入，同一稿一次只补正一笔。", :invalid_correction)
            {call, Map.put(errors, id, result)}
          end

        call, errors ->
          {call, errors}
      end)
    end
    |> then(fn {effective, errors} ->
      check_batch_targets({effective, separate_review_steps(errors, effective)})
    end)
  end

  defp separate_review_steps(rejected, calls) do
    steps =
      Enum.filter(calls, fn call ->
        not Map.has_key?(rejected, call.call_id) and
          (call.name in ~w(revise_prose submit_chapter_self_check) or
             match?(
               %{name: "propose_prose", arguments: %{"purpose" => "deliver"}},
               call
             ))
      end)

    case steps do
      [_, _ | _] ->
        Enum.reduce(steps, rejected, fn call, acc ->
          Map.put(
            acc,
            call.call_id,
            error_result(call.call_id, "先完成本次稿件操作。按实际回执复核新版本。", :prose_review_step_conflict)
          )
        end)

      _ ->
        rejected
    end
  end

  # A location selected in this batch cannot supply evidence to its sibling calls.
  defp check_batch_targets({calls, rejected}) do
    refs =
      for %{
            name: "read_archive",
            call_id: id,
            arguments: %{
              "facet" => "chapters",
              "for_operation" => "propose_prose",
              "target_ref" => ref
            }
          } <- calls,
          not Map.has_key?(rejected, id),
          do: ref

    pending_placement =
      Enum.any?(calls, fn
        %{
          name: "read_archive",
          call_id: id,
          arguments: %{"for_operation" => "propose_prose", "chapter_target" => %{}}
        } ->
          not Map.has_key?(rejected, id)

        _ ->
          false
      end)

    refs = if pending_placement, do: ["本批拟写位置尚未返回" | refs], else: refs

    errors =
      Enum.reduce(calls, rejected, fn
        %{name: "propose_prose", call_id: id, arguments: args}, errors
        when refs != [] and not is_map_key(errors, id) ->
          case ProseTool.batch_target_conflict(args, refs) do
            nil ->
              errors

            reason ->
              Map.put(
                errors,
                id,
                error_result(id, ProseTool.error_message(reason), :prose_target_conflict)
              )
          end

        _, errors ->
          errors
      end)

    {calls, errors}
  end

  @doc "在任何业务准备之前核对本次输入。原批次仍用于权限、冲突和题数判定。"
  def rejected_calls(request, calls, permitted \\ :all) do
    specs = RequestIR.Tools.tool_specs(request)

    rejected =
      for call <- calls,
          result = NovelCommon.Contracts.ToolArgumentSchema.validate(call, specs),
          result != :ok,
          into: %{},
          do: {call.call_id, rejected_tool(call, result, permitted, request)}

    rejected = reject_conflicting_answers(calls, rejected)

    rejected =
      Enum.reduce(
        NovelApplication.DeliveryDecisionTool.conflicting_accepts(
          request.run[:work_id],
          calls,
          rejected
        ),
        rejected,
        fn call, acc ->
          Map.put(acc, call.call_id, rejection(call, :conflicting_answer) |> decision_feedback())
        end
      )

    # 同批登记的创作方向可能竞争同一原话，保留对登记工具的完整性检查。
    decisions = for %{name: name} = call <- calls, name in @decision_tools, do: call

    if Enum.any?(decisions, &Map.has_key?(rejected, &1.call_id)) do
      Enum.reduce(decisions, rejected, fn call, acc ->
        Map.put_new_lazy(acc, call.call_id, fn ->
          rejection(call, :incomplete_batch)
        end)
      end)
    else
      rejected
    end
  end

  defp rejected_tool(%{name: "propose_verbatim_content"} = call, reason, permitted, request),
    do: rejection(call, reason, permitted, request) |> verbatim_receipt(%{})

  defp rejected_tool(%{name: name} = call, reason, permitted, request)
       when name in ["accept_delivery", "discard_delivery"],
       do: rejection(call, reason, permitted, request) |> decision_feedback()

  defp rejected_tool(call, reason, permitted, request),
    do: rejection(call, reason, permitted, request)

  # 同一句原话可以办理多个原件。只拦截对同一原件互相冲突的指令。
  defp reject_conflicting_answers(calls, rejected) do
    calls
    |> Enum.filter(&(&1.name in ["accept_delivery", "discard_delivery"] and is_map(&1.arguments)))
    |> Enum.group_by(& &1.arguments["artifact_ref"])
    |> Enum.reduce(rejected, fn {_, group}, errors ->
      case Enum.uniq_by(group, &{&1.name, &1.arguments}) do
        [_] ->
          errors

        _ ->
          Enum.reduce(group, errors, fn call, acc ->
            Map.put_new_lazy(acc, call.call_id, fn ->
              rejection(call, :conflicting_answer) |> decision_feedback()
            end)
          end)
      end
    end)
  end

  @read_only "本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。"

  defp rejection(call, :not_offered, permitted, request) do
    help =
      cond do
        permitted != :all and call.name not in permitted ->
          %{"summary" => @read_only}

        call.name == "read_delivery" ->
          %{"summary" => "还缺准确原件。可用 search_deliveries 按本书稿名、原词、当时章号或已知范围查找。"}

        call.name in ~w(propose_prose revise_prose) and not is_nil(ProseReview.current(request)) and
            Enum.any?(request.tools, &(&1.name == "submit_chapter_self_check")) ->
          %{
            "summary" =>
              "当前待交章稿已保存，尚未交付。本次正文操作未执行。按实际提供的 submit_chapter_self_check 核对已供给的同版稿及未解判断，不重投正文；需要修改时仅使用本次实际开放的修订操作。"
          }

        call.name == "propose_prose" ->
          target = SessionHistory.supplied_creation_target(request, request)
          ProseInput.target_help(call.arguments, request, target)

        true ->
          %{"summary" => "本次未提供该工具，调用未执行。请核对当前工具说明，缺少依据时先补读，再按实际可用操作继续。"}
      end

    result = error_result(call.call_id, help["summary"], :tool_not_offered)
    details = Map.merge(help, %{"tool" => call.name, "errors" => []})
    update_in(result.observation.content, &Map.merge(&1, details))
  end

  defp rejection(call, reason, _permitted, _request), do: rejection(call, reason)

  defp rejection(call, reason) do
    {code, message, errors} =
      case reason do
        :conflicting_answer ->
          {:submission_conflict, "同一原件的决定或底稿不一致，本项未执行。请核对作者原话与实际版本。", []}

        :incomplete_batch ->
          {:incomplete_decision_batch, "同批取舍参数有误，尚未登记。请核对后一起重提。", []}

        {:error, issues} ->
          message =
            if call.name == "propose_prose",
              do: ProseInput.argument_feedback(issues),
              else: "未执行。请按本次工具声明修正参数，数组下标从零开始。"

          {:invalid_tool_arguments, message, issues}
      end

    error_result(call.call_id, message, code)
    |> update_in(
      [:observation, :content],
      fn content ->
        ProseCorrection.feedback(
          call,
          Map.merge(content, %{"tool" => call.name, "errors" => errors})
        )
      end
    )
  end

  # 按整个回复预先核对，等待不能因调用的排列顺序而纳入尚未回传的新题。
  def question_count(calls) do
    Enum.count(calls, fn
      %{name: "ask_author", arguments: %{"mode" => "wait"}} ->
        false

      %{name: "ask_author"} ->
        true

      %{name: "request_delivery_confirmation"} ->
        true

      %{name: name, arguments: %{"request_confirmation" => true}}
      when name in ~w(propose_prose propose_new_character propose_existing_character_profile propose_world_setting propose_new_world_rule propose_world_rule_replacement propose_style_rule propose_writing_constraint propose_work_profile propose_outline propose_structure) ->
        true

      _ ->
        false
    end)
  end

  @doc """
  执行单个原生工具调用。
  返回 `%{observation: map(), artifact: map() | nil, question: map() | nil}`，等待动作额外返回 `wait`。
  """
  @spec execute(String.t(), map() | nil, String.t(), map()) :: map()
  def execute(name, args, call_id, context)
      when is_binary(name) and is_map(args) and is_map(context) do
    allowed = Map.get(context, :permitted_calls, :all)

    cond do
      allowed != :all and name not in allowed ->
        error_result(call_id, @read_only, :awaiting_author)

      true ->
        dispatch(name, args, call_id, context)
    end
  end

  def execute(name, _invalid_args, call_id, context)
      when is_binary(name) and is_map(context) do
    error_result(call_id, "工具参数必须是 JSON 对象，请纠正参数。", :invalid_tool_arguments)
  end

  defp dispatch(name, args, call_id, context) do
    args = normalize_args(args)
    work_id = context.work_id

    history_read = SessionHistory.history_tool()

    case name do
      @passage_tool ->
        case NovelApplication.CharacterPassageTool.select(args, context, call_id) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          :rejected ->
            error_result(
              call_id,
              "这处已被作者纠正。用 apply_author_attribution 办理明确归属纠正，不要重复选段或登记独立取舍。",
              :passage_rejected
            )

          :invalid ->
            error_result(
              call_id,
              "未整理此处。新增选段须从当前 read_chapter 选择原段和真实姓名依据。若是纠正已整理的一处归属，请读 read_character_experiences，再按来源使用 retract_ai_attribution 或 apply_author_attribution；概括有误用 correct_character_passage_summary；作者明确指出另一人物时不要求正文含新称呼。",
              :passage_unavailable
            )
        end

      @retract_attribution_tool ->
        case NovelApplication.CharacterPassageCorrection.retract_ai(args, context, call_id) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          :invalid ->
            error_result(
              call_id,
              "未撤下此处。只有有效 AI 误归且当前原文与称呼依据已核实才能撤下；作者归属用 apply_author_attribution。",
              :passage_unavailable
            )
        end

      @author_attribution_tool ->
        case NovelApplication.CharacterPassageCorrection.apply_author(args, context, call_id) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          :invalid ->
            error_result(
              call_id,
              "未纠正此处。先读最新 read_character_experiences，选择具体归属 ref。须引用本轮作者实际原话；replace 的 replacement_name 仅填写新人物称呼。已有有效替代时改口选择当前归属。",
              :passage_unavailable
            )
        end

      @summary_correction_tool ->
        case NovelApplication.CharacterPassageCorrection.correct_summary(args, context, call_id) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          :invalid ->
            error_result(
              call_id,
              "未更正概括。先用 read_character_experiences 查明一处仍有效且 summary_editable=true 的独立 AI 概括，再读当前原段和必要称呼依据。不能修改作者原话或撤下的归属。",
              :passage_summary_unavailable
            )
        end

      tool when tool in @decision_tools ->
        batch =
          Map.get_lazy(context, :decision_batch, fn ->
            WorkDecisionBatch.prepare([%{name: name, call_id: call_id, arguments: args}], context)
          end)

        WorkDecisionBatch.tool_result(batch, call_id, tool)

      "read_author_decisions" ->
        case NovelApplication.AuthorDecisionRead.read(
               work_id,
               args,
               context[:actual_request],
               call_id
             ) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          {:error, :decision_read_changed} ->
            error_result(call_id, "资料已变化，旧结果不能与当前内容拼接。请重新查原范围。", :decision_read_changed)

          {:error, :invalid_decision_cursor} ->
            error_result(call_id, "这次不能沿用该续读值。请从原工具按原条件重新查询。", :invalid_decision_cursor)

          {:error, :invalid_decision_target} ->
            error_result(call_id, "本次无法核实所选目标。请从当前选项重新选择，不能按同名替换。", :invalid_decision_target)

          {:error, reason} ->
            error_result(call_id, "未读取。请核对本次作者取舍查阅参数及有效范围。", reason)
        end

      tool
      when tool in ["find_characters", "read_character_profile", "read_character_experiences"] ->
        case NovelApplication.CharacterRead.read(
               tool,
               work_id,
               args,
               context[:actual_request],
               call_id
             ) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          {:error, :character_read_changed} ->
            error_result(call_id, "人物资料版本已变化，请按原条件重新定位，不要拼接两版。", :character_read_changed)

          {:error, reason} ->
            error_result(call_id, "本次未能读取人物资料。请核对当前人物引用或续读标记，不要按同名替换。", reason)
        end

      "read_archive" ->
        read_with_cursor(
          name,
          args,
          call_id,
          context,
          &exec_declared_archive(work_id, &1, call_id, context)
        )

      "read_world_rules" ->
        case WorldRuleRead.read(
               work_id,
               args,
               context[:actual_request],
               call_id
             ) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          {:error, :world_rule_read_changed} ->
            error_result(call_id, "世界规则版本已变化，请按原条件重新定位，不要拼接两版。", :world_rule_read_changed)

          {:error, reason} ->
            error_result(call_id, "本次未能读取世界规则。请核对本次规则引用或续读标记，不要按同名替换。", reason)
        end

      "read_writing_rules" ->
        case WritingRuleRead.read(
               work_id,
               args,
               context[:actual_request],
               call_id
             ) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          {:error, :writing_rule_read_changed} ->
            error_result(call_id, "写作要求版本已变化，请按原条件重新定位，不要拼接两版。", :writing_rule_read_changed)

          {:error, reason} ->
            error_result(call_id, "本次未能读取写作要求。请核对本次规则引用、类别或续读标记，不要按同名替换。", reason)
        end

      "read_chapter" ->
        read_with_cursor(name, args, call_id, context, &exec_read_chapter(work_id, &1, call_id))

      "search_deliveries" ->
        case NovelApplication.DeliverySearch.read(
               work_id,
               args,
               context[:actual_request],
               call_id
             ) do
          {:ok, observation} ->
            %{observation: observation, artifact: nil, question: nil}

          {:error, reason} ->
            error_result(call_id, NovelApplication.DeliverySearch.error_message(reason), reason)
        end

      "read_delivery" ->
        exec_read_delivery(args, call_id, context)

      "search_prose" ->
        read_with_cursor(name, args, call_id, context, &exec_search_prose(work_id, &1, call_id))

      ^history_read ->
        read_with_cursor(name, args, call_id, context, &exec_history_read(context, &1, call_id))

      "analyze_story_time" ->
        exec_story_time(args, call_id, context)

      "propose_prose" ->
        exec_propose_prose(args, call_id, context)

      "revise_prose" ->
        exec_revise_prose(args, call_id, context)

      "submit_chapter_self_check" ->
        exec_chapter_review(args, call_id, context)

      "propose_outline" ->
        with_delivery_confirmation(args, call_id, context, fn input, mode ->
          exec_propose_outline(input, call_id, context, mode)
        end)

      "prepare_chapter_work" ->
        exec_prepare_chapter_work(args, call_id, context)

      "propose_structure" ->
        with_delivery_confirmation(args, call_id, context, fn input, _mode ->
          exec_propose_structure(input, call_id, context)
        end)

      tool when tool in ["propose_new_character", "propose_existing_character_profile"] ->
        with_delivery_confirmation(args, call_id, context, fn input, _mode ->
          exec_material_proposal(tool, input, call_id, context)
        end)

      "propose_world_setting" ->
        with_delivery_confirmation(args, call_id, context, fn input, _mode ->
          exec_material_proposal("world_setting", input, call_id, context)
        end)

      tool when tool in ["propose_new_world_rule", "propose_world_rule_replacement"] ->
        with_delivery_confirmation(args, call_id, context, fn input, _mode ->
          exec_world_rule_proposal(tool, input, call_id, context)
        end)

      tool when tool in ["propose_style_rule", "propose_writing_constraint"] ->
        with_delivery_confirmation(args, call_id, context, fn input, _mode ->
          exec_writing_rule_proposal(tool, input, call_id, context)
        end)

      "propose_work_profile" ->
        with_delivery_confirmation(args, call_id, context, fn input, _mode ->
          propose_profile(input, call_id, context, nil)
        end)

      "propose_verbatim_content" ->
        exec_propose_verbatim_content(args, call_id, context) |> verbatim_receipt(args)

      "ask_author" ->
        exec_ask_author(args, call_id, context)

      "request_delivery_confirmation" ->
        NovelApplication.DeliveryConfirmationTool.execute(args, call_id, context)

      "resolve_author_question" ->
        case QuestionAnswers.resolve(args, call_id, context) do
          {:error, reason, message} -> error_result(call_id, message, reason)
          result -> result
        end

      delivery_tool when delivery_tool in ["accept_delivery", "discard_delivery"] ->
        result =
          case NovelApplication.DeliveryDecisionTool.apply(
                 delivery_tool,
                 args,
                 context,
                 if(match?(%RequestIR{supply: %{}}, context[:actual_request]),
                   do: SessionHistory.proposal_receipts(context.actual_request),
                   else: []
                 )
               ) do
            {:ok, receipt} ->
              %{
                author_effect_committed:
                  receipt["action_status"] in ["adopted", "discarded"] and
                    not receipt["duplicate"],
                observation: %{
                  call_id: call_id,
                  status: "ok",
                  source_refs: [%{ref: args["artifact_ref"]}],
                  content: Map.merge(receipt, %{tool: name})
                },
                artifact: nil,
                question: nil
              }

            {:error, {:candidate_version_required, _} = reason} ->
              error_result(call_id, ProseTool.error_message(reason), :candidate_version_required)

            {:error, :creative_material_stale} ->
              error_result(
                call_id,
                ProseTool.error_message(:creative_material_stale),
                :creative_material_stale
              )

            {:error, :stale_candidate_base} ->
              error_result(call_id, "未写入。所选正文与提交时的版本不一致，请核对作者所指底稿。", :stale_candidate_base)

            {:error, {:adoption_action_unavailable, review}} ->
              ref = args["artifact_ref"]

              error_result(
                call_id,
                "这份原稿须重议，未写入。用 read_delivery 的 artifact_ref=#{ref} 读原稿，核对相关档案，向作者说明实际影响。保留原件和采用意愿，不要重交、重试或要求点击采用。",
                :adoption_action_unavailable
              )
              |> update_in([:observation, :content], fn content ->
                content |> Map.merge(review) |> Map.put("artifact_ref", ref)
              end)

            {:error, :question_effect_not_offered} ->
              error_result(
                call_id,
                "未写入。原题没有提供对该稿的这项操作，读取原件不能补授权。核对原题的稿件和效果，不要原样重试。若当时只附稿讨论，向作者说明实际状态。",
                :question_effect_not_offered
              )

            {:error, :adoption_action_unavailable} ->
              error_result(
                call_id,
                "该稿当前不能执行这项操作，本次未写入。用 read_delivery 核对实际原件与重议原因，必要时查现行档案。不要原样重试，也不要让作者点击只读交付卡。",
                :adoption_action_unavailable
              )

            {:error, reason} ->
              error_result(
                call_id,
                "本次未执行正式处置。核对当前作者原话及实际原件/版本；缺依据先查原件。原题仅办理实际提供的效果，不重复询问。",
                reason
              )
          end

        decision_feedback(result)

      other ->
        error_result(call_id, "未知工具：#{other}", :unknown_tool)
    end
  end

  defp exec_story_time(args, call_id, context) do
    case StoryTimeTool.analyze(args, call_id, context, &MaterialSource.version/2) do
      {:ok, observation} -> %{observation: observation, artifact: nil, question: nil}
      {:error, reason} -> error_result(call_id, StoryTimeTool.error_message(reason), reason)
    end
  end

  defp exec_read_delivery(
         args,
         call_id,
         %{actual_request: %RequestIR{supply: %{}} = request} = context
       ) do
    sources = %{
      receipts: SessionHistory.proposal_receipts(request),
      drafts: SessionHistory.prose_drafts(request),
      project: fn source, view, offset, id ->
        project_delivery(source, view, offset, id, context)
      end
    }

    NovelApplication.DeliveryRead.read(args, call_id, context, sources)
    |> prose_observation(call_id)
  end

  defp exec_read_delivery(_, call_id, _),
    do: error_result(call_id, "本次没有实际供给的原件查阅入口，请先查找原稿。", :invalid_delivery_read)

  defp project_delivery({:draft, ref}, view, offset, call_id, context),
    do:
      ProseTool.read_candidate(
        %{"draft_ref" => ref, "offset" => offset, "view" => view},
        call_id,
        context
      )

  defp project_delivery({:original, entry}, view, offset, call_id, _context)
       when view in ["sources", "result"],
       do: NovelApplication.DeliveryRead.history_observation(entry, view, offset, call_id)

  defp project_delivery(
         {:original, %{"artifact_type" => "prose_fragment"} = entry},
         "selection",
         offset,
         call_id,
         context
       ),
       do: ProseTool.selection_observation(entry, context[:material_reference], call_id, offset)

  defp project_delivery(
         {:original, %{"artifact_type" => "prose_fragment"} = entry},
         view,
         offset,
         call_id,
         context
       )
       when view in ["content", "ending"] do
    # Only annotate the bound version; a comparison must never change its target.
    with {:ok, observation} <- ProseTool.candidate_observation(entry, call_id, offset, view) do
      review = context[:material_reference]

      if is_map(review) and review["version"] == observation.content["base_hash"],
        do: {:ok, NovelApplication.DraftDiscussion.annotate(observation, review, entry)},
        else: {:ok, observation}
    end
  end

  defp project_delivery({:original, entry}, "content", offset, call_id, context),
    do:
      structured_delivery_observation(
        entry,
        %{"offset" => offset},
        context.actual_request,
        call_id
      )

  defp project_delivery(_, _, _, _, _), do: {:error, :invalid_delivery_read}

  @doc "Project the selected structured original without author action controls."
  def structured_delivery_observation(entry, args, request, call_id) do
    offset = Map.get(args, "offset", 0)
    ref = "artifact:" <> entry["artifact_id"]

    with {:ok, page} <- WorkArchiveService.delivery_detail_page(entry, offset),
         page = Map.merge(page, %{facet: "delivery", work_id: entry["work_id"], target_ref: ref}),
         :ok <- fact_continuation(page, request) do
      content = %{
        "tool" => "read_delivery",
        "artifact_ref" => ref,
        "artifact_type" => entry["artifact_type"],
        "material_kind" => "delivery_original",
        "decision_state" => NovelDomain.AuthorActionInput.delivery_state(entry),
        "source_session_id" => entry["source_session_id"],
        "source_turn_ref" => entry["source_turn_ref"],
        "source_tool_result_ref" => entry["source_tool_result_ref"],
        "facts" => page.facts,
        "changed_scopes" => entry["changed_scopes"]
      }

      content =
        if is_map(entry["edit_source"]) do
          source = entry["edit_source"]

          summary =
            case source["kind"] do
              "original" -> "读到实际交付原文。"
              "adopted_edit" -> "读到实际采用的手改内容；现行正式内容另查。"
              _ -> "读到本次选定的已提交手改；没有切换底稿或办理决定。"
            end

          summary =
            if entry["edit_kind"] in ~w(design_fields volume_plan),
              do: summary <> " 仅还原原件上当时提交的字段，不重建已无法核实的历史衍生预览与正式效果。",
              else: summary

          content |> Map.put("edit_source", source) |> Map.put("summary", summary)
        else
          content
        end

      content =
        case get_in(entry, ["adopted_effect", "fulfilled_by"]) do
          source when is_binary(source) ->
            content
            |> Map.put("fulfilled_by", source)
            |> Map.update("summary", "另有实际提交已兑现整稿，不是作者采用此稿。", &(&1 <> " 另有实际提交已兑现整稿，不是作者采用此稿。"))

          _ ->
            content
        end

      {:ok, fact_observation(page, content, call_id)}
    end
  end

  defp prose_observation(result, call_id) do
    case result do
      {:ok, observation} ->
        %{observation: observation, artifact: nil, question: nil}

      {:error, reason} ->
        {message, code} = ProseTool.error_feedback(reason)
        error_result(call_id, message, code)
    end
  end

  # 模型只提交原业务条件或同源游标；底层偏移、来源及续页版本由应用还原。
  defp read_with_cursor(tool, args, call_id, context, read) do
    request = context[:actual_request]

    cond do
      map_size(args) == 1 and is_binary(args["cursor"]) ->
        case Map.fetch(MaterialPage.continuations(request, tool), args["cursor"]) do
          {:ok, {selector, offset, version}} ->
            result = read.(Map.put(selector, "offset", offset))
            observation = result.observation

            if observation.status in ["ok", "partial"] do
              if MaterialPage.continuation_version(observation) == version do
                %{
                  result
                  | observation: MaterialPage.attach_cursor(observation, request, selector)
                }
              else
                error_result(call_id, "原读取来源已变化。请用实际原条件重新查询，不拼接不同版本。", :read_source_changed)
              end
            else
              result
            end

          :error ->
            error_result(call_id, "续读只传原工具本次可用的 next_cursor；请按原条件重新查询。", :invalid_read_cursor)
        end

      Map.has_key?(args, "cursor") or Map.has_key?(args, "offset") ->
        error_result(call_id, "首次查阅表达业务条件；续页仅提交原工具提供的 cursor。", :invalid_read_cursor)

      true ->
        result = read.(args)

        selector =
          case result.observation.content do
            %{"tool" => "read_chapter", "chapter_id" => id} -> Map.put(args, "chapter_id", id)
            %{"tool" => "search_prose", "selector" => selector} -> selector
            _ -> args
          end

        %{result | observation: MaterialPage.attach_cursor(result.observation, request, selector)}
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
        error_result(call_id, "无法读取指定会话历史，请核对当前会话的消息坐标、原检索条件或实际返回的续读游标。", reason)
    end
  end

  # New structure/targeted position reads use the actual supplied tool contract.
  defp exec_declared_archive(work_id, %{"facet" => facet} = args, call_id, context)
       when facet in ["structure", "chapters"] do
    if declared_version?(context, "read_archive", @archive_version) do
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

  defp exec_read_archive(
         work_id,
         %{"facet" => "chapters", "for_operation" => "propose_prose", "chapter_target" => target} =
           args,
         call_id,
         context
       )
       when map_size(args) == 3 do
    case NovelApplication.ProseCreationTool.select_position(
           work_id,
           target,
           context[:actual_request],
           call_id
         ) do
      {:existing, ref} ->
        selection = %{
          "facet" => "chapters",
          "target_ref" => ref,
          "for_operation" => "propose_prose"
        }

        selection =
          if target["kind"] == "chapter_seq",
            do: Map.put(selection, "expected_chapter_seq", target["chapter_seq"]),
            else: selection

        exec_read_archive(work_id, selection, call_id, context)

      {:ok, position} ->
        %{
          observation: %{
            call_id: call_id,
            status: "ok",
            source_refs: [],
            versions:
              Observation.version_binding(
                call_id,
                NovelApplication.MaterialPage.version(position)
              ),
            content: %{
              "material_kind" => "chapter_position_target",
              "creation_target" => position,
              "summary" => "已核定拟写位置，尚未创建章或交稿。可按此位置用 propose_prose 交独立新章；其他章仍可取材。"
            }
          },
          artifact: nil,
          question: nil
        }

      {:error, reason} ->
        {message, code} = ProseTool.error_feedback(reason)
        error_result(call_id, "拟写位置未成立。#{message}", code)
    end
  end

  defp exec_read_archive(work_id, args, call_id, context) do
    facet = args["facet"]
    offset = parse_non_neg_int(args["offset"], 0)

    with :ok <- archive_input(args),
         {:ok, page} <- WorkArchiveService.read(work_id, facet, offset, args["target_ref"]),
         {:ok, observation} <- archive_observation(page, args, context[:actual_request], call_id) do
      %{observation: observation, artifact: nil, question: nil}
    else
      {:error, :invalid_archive_position} ->
        error_result(
          call_id,
          "未读取。for_operation 可用于 chapters 的已有章位定点定位或 chapter_target 拟写位置查询。另写新章用 create，append 只会改动旧章。",
          :invalid_archive_position
        )

      {:error, :outline_target_unavailable} ->
        error_result(
          call_id,
          "找不到这项大纲。仅传 {\"facet\":\"outline\"} 查目录，再用返回的 ref 定点读取。",
          :outline_target_unavailable
        )

      {:error, :structure_target_unavailable} ->
        error_result(
          call_id,
          "此范围内没有可定位的对象。先省略 target_ref 读目录，再复制真实位置引用。",
          :structure_target_unavailable
        )

      {:error, :prose_position_stale} ->
        error_result(call_id, "指定章位与实际序号或版本不符，请重新核对 chapters，再按实际位置读取。", :prose_position_stale)

      {:error, {:unknown_facet, _, _} = reason} ->
        error_result(call_id, "读取档案失败：#{inspect(reason)}", :unknown_facet)

      {:error, :decision_inactive} ->
        error_result(call_id, "本书没有这项仍有效的决定。旧版不能继续作为依据，可重新查阅本书取舍。", :decision_inactive)

      {:error, :invalid_archive_target} ->
        error_result(call_id, "该档案类别不支持这个目标引用。可省略 target_ref 分页核对实际对象。", :invalid_archive_target)

      {:error, reason} ->
        error_result(call_id, "读取档案失败：#{inspect(reason)}")
    end
  end

  # 普通查阅不声明拟写目标。只有 chapters 的定点读取才能绑定已有位置。
  defp archive_input(%{"facet" => facet} = args) when is_binary(facet) do
    extra = Map.keys(args) -- ~w(facet target_ref offset)

    cond do
      facet in ~w(pending decisions later characters character_passages rules) ->
        {:error, :invalid_archive_target}

      extra -- ~w(for_operation expected_chapter_seq) != [] ->
        {:error, :invalid_archive_target}

      extra == [] ->
        :ok

      facet == "chapters" and is_binary(args["target_ref"]) and args["target_ref"] != "" and
        args["for_operation"] == "propose_prose" and
          (not Map.has_key?(args, "expected_chapter_seq") or
             (is_integer(args["expected_chapter_seq"]) and args["expected_chapter_seq"] > 0)) ->
        :ok

      true ->
        {:error, :invalid_archive_position}
    end
  end

  defp archive_input(_), do: {:error, :invalid_archive_target}

  @doc "Project actual archive material and an optional explicit creative target, never a hidden target inference."
  def archive_observation(%{facts: facts} = page, args, request, call_id) do
    with {:ok, target} <- creation_target(page, args, request, call_id),
         :ok <- fact_continuation(page, request) do
      content =
        %{"tool" => "read_archive", "facet" => page.facet, "facts" => facts}
        |> Map.merge(archive_material_metadata(page))

      content = with_chapter_source(content)
      content = if target, do: Map.put(content, "creation_target", target), else: content
      content = if facts == [], do: Map.put(content, "summary", "当前范围没有对象或位置。"), else: content

      {:ok, fact_observation(page, content, call_id)}
    end
  end

  defp fact_observation(page, content, call_id) do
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
    }
  end

  defp with_chapter_source(
         %{
           "facet" => "chapters",
           "facts" => [%{"data" => %{"position_basis" => %{"object_ref" => "chapter:" <> id}}}]
         } = content
       ) do
    source =
      MaterialSource.chapter_path(id)
      |> Map.put("meaning", "读取这章的底稿、场景位置和已有设计入口。无正文场景时可在本章创建首场。")

    Map.put(content, "chapter_source", source)
  end

  defp with_chapter_source(%{"facet" => facet, "facts" => facts} = content)
       when facet in ["structure", "chapters"] do
    # 导航是当前真实对象的读取入口，不改变档案原件或写作目标。
    facts =
      Enum.map(facts, fn
        %{"data" => %{"object_ref" => "chapter:" <> id}} = fact ->
          Map.put(fact, "chapter_source", MaterialSource.chapter_path(id))

        fact ->
          fact
      end)

    Map.put(content, "facts", facts)
  end

  defp with_chapter_source(content), do: content

  defp fact_continuation(%{offset: 0}, _), do: :ok

  defp fact_continuation(page, %RequestIR{supply: %{}} = request) do
    if request.run[:work_id] == page.work_id and
         Enum.any?(RequestIR.Observation.usable_observations(request), fn obs ->
           same_fact_source?(obs.content, page) and
             obs.coverage["kind"] == "archive_fact_range" and obs[:next_offset] == page.offset and
             Observation.source_version(obs) == page.source_version
         end) do
      :ok
    else
      {:error, :archive_continuation_unavailable}
    end
  end

  defp fact_continuation(_, _), do: {:error, :archive_continuation_unavailable}

  defp same_fact_source?(%{"tool" => "read_delivery", "artifact_ref" => ref}, %{
         facet: "delivery",
         target_ref: ref
       }),
       do: true

  defp same_fact_source?(
         %{"tool" => "read_archive", "facet" => facet} = content,
         %{facet: facet} = page
       ),
       do: content["target_ref"] == page[:target_ref]

  defp same_fact_source?(_, _), do: false

  defp creation_target(_page, %{"for_operation" => nil}, _request, _call_id), do: {:ok, nil}

  defp creation_target(_page, args, _request, _call_id)
       when not is_map_key(args, "for_operation"), do: {:ok, nil}

  defp creation_target(
         page,
         %{"for_operation" => "propose_prose"} = args,
         %RequestIR{} = request,
         call_id
       ),
       do:
         NovelApplication.ProseCreationTool.existing_position_target(
           page,
           args["expected_chapter_seq"],
           request,
           call_id
         )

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

  defp archive_material_metadata(_), do: %{}

  defp exec_read_chapter(_, %{"working_design_only" => true} = args, call_id)
       when is_map_key(args, "formatting") do
    error_result(call_id, "历史工作设计与正式正文排版分别查阅，不能同时请求。", :invalid_chapter_read_view)
  end

  defp exec_read_chapter(work_id, %{"working_design_only" => true} = args, call_id) do
    case ReadingProjectionService.working_design_observation(work_id, args, call_id) do
      {:ok, observation} ->
        %{observation: observation, artifact: nil, question: nil}

      {:error, reason} ->
        {_, code} = ProseTool.error_feedback(reason)
        error_result(call_id, "未找到所指章节或工作设计，请核对实际章节。", code)
    end
  end

  defp exec_read_chapter(work_id, args, call_id) do
    case ReadingProjectionService.authoring_chapter_observation(work_id, args, call_id) do
      {:ok, observation, presence} ->
        %{
          observation: with_chapter_design_source(observation, presence),
          artifact: nil,
          question: nil
        }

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
        error_result(call_id, "正文续读不可用，请重新查阅实际章节，不拼接不同版本。")

      _ ->
        error_result(
          call_id,
          "未找到指定章节。已知准确全书章号可直接传 chapter_seq；否则请查 read_archive(facet: \"chapters\")，使用返回的实际 chapter_source.arguments，不拼接章节编号。"
        )
    end
  end

  # 主创可按需查设计。后台核对只消费原文，不能调用这个导航入口。
  defp with_chapter_design_source(obs, %{has_chapter_plan: false, has_scene_plans: false}),
    do: obs

  defp with_chapter_design_source(%{source_refs: [%{ref: ref}]} = obs, presence) do
    available =
      cond do
        presence.has_chapter_plan and presence.has_scene_plans -> "章规划和场景设计"
        presence.has_chapter_plan -> "章规划"
        true -> "场景设计"
      end

    source =
      WorkArchiveService.archive_path("outline", ref)
      |> Map.merge(RequestIR.json_value(presence))
      |> Map.put("meaning", "本章另有#{available}，属于写前设计。")

    put_in(obs, [:content, "chapter_design_source"], source)
  end

  defp exec_search_prose(work_id, args, call_id) do
    query = to_string(args["query"] || "")
    limit = parse_pos_int(args["limit"], 5) |> min(10)

    scope = Map.take(args, ~w(volume_ref from_chapter_seq to_chapter_seq))
    selector = Map.merge(scope, %{"query" => String.trim(query), "limit" => limit})

    case ProseSearchRepo.search(work_id, query,
           limit: limit,
           offset: Map.get(args, "offset", 0),
           scope: scope
         ) do
      {:ok, result} ->
        %{
          observation:
            search_observation(selector["query"], call_id, result)
            |> Map.put(:next_offset, result.next_offset)
            |> put_in([:content, "selector"], selector)
            |> put_in([:coverage, "order_version"], result.order_version),
          artifact: nil,
          question: nil
        }

      {:error, :invalid_search_scope} ->
        error_result(call_id, "未核定所选卷或全书章序范围。请核对目录；没有扩大到全书检索。", :invalid_search_scope)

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
        "未在正式正文中检索到「#{query}」。"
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
              "chapter_source" => MaterialSource.chapter_path(h.chapter_id),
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
        MaterialSource.key(a) != nil and MaterialSource.key(a) == MaterialSource.key(b) and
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
      |> Map.update!(:content, &Map.drop(&1, ~w(progress_feedback correction_ref)))
      |> NovelCommon.RequestIR.json_value()
    end

    material.(a) == material.(b)
  end

  defp exec_propose_prose(args, call_id, context) do
    case ProseInput.delivery(args, context[:actual_request]) do
      {:draft, input} ->
        prose_observation(ProseTool.trial(input, call_id, context), call_id)

      {:ok, input, mode} ->
        prepare_review(input, mode, call_id, context)

      {:error, code, message} ->
        error_result(call_id, message, code)
    end
  end

  defp exec_revise_prose(%{"target_ref" => _} = args, call_id, context) do
    input = args |> Map.delete("purpose") |> Map.put("mode", "revise_trial")

    case args["purpose"] do
      "draft" ->
        prose_observation(ProseTool.trial(input, call_id, context), call_id)

      "deliver" ->
        case NovelApplication.QuestionInput.confirmation_intent(input) do
          {:ok, proposal, mode} -> prepare_review(proposal, mode, call_id, context)
          {:error, _} -> error_result(call_id, "交稿选择不完整。按实际委托核对是否需要确认。", :invalid_prose_delivery)
        end
    end
  end

  defp exec_revise_prose(args, call_id, context) do
    with {:ok, %{snapshot: pending} = entry} <- ProseReview.revision(context.actual_request),
         :ok <- verify_review_base(context, entry),
         {:ok, payload} <- revise_pending(pending, args, context),
         {:ok, chapter} <- ProseTool.review_body(context.work_id, payload) do
      observation =
        ProseReview.prepare(
          payload,
          chapter,
          pending["confirmation"],
          call_id,
          context.actual_request,
          pending
        )

      %{observation: observation, artifact: nil, question: nil}
    else
      {:error, reason} ->
        prose_observation({:error, reason}, call_id)

      _ ->
        error_result(call_id, "当前这版没有可以自行修订的范围或轮次。按实际未解问题继续。", :prose_review_revision_unavailable)
    end
  end

  defp revise_pending(
         %{"payload" => %{"revision_of" => %{"author_selection" => source}} = previous},
         args,
         context
       ) do
    with {:ok, updated} <- ProseTool.prepare(Map.put(args, "mode", "replace_selection"), context),
         true <- source == get_in(updated, ["revision_of", "author_selection"]),
         true <- previous["body"] != updated["body"] do
      {:ok, updated}
    else
      {:error, _} = error -> error
      _ -> {:error, :candidate_revision_no_change}
    end
  end

  defp revise_pending(pending, args, context),
    do:
      ProseTool.revise_reviewed(
        pending["payload"],
        ProseReview.revision_source(pending),
        args,
        context
      )

  defp prepare_review(input, mode, call_id, context) do
    with true <- is_nil(mode) or confirmation_available?(context, mode),
         {:ok, payload} <- ProseTool.prepare(input, context),
         {:ok, chapter} <- ProseTool.review_body(context.work_id, payload) do
      case existing_creative_proposal(
             %{"artifact_type" => "prose_fragment", "payload" => payload},
             context,
             nil
           ) do
        nil ->
          observation =
            ProseReview.prepare(payload, chapter, mode, call_id, context.actual_request)

          %{observation: observation, artifact: nil, question: nil}

        existing ->
          reused_creative_proposal(existing, call_id)
      end
    else
      false ->
        error_result(call_id, "当前交付所需的确认条件未成立，稿件未交付。", :confirmation_unavailable)

      {:error, :prose_review_full_chapter_unavailable} ->
        error_result(call_id, "当前无法还原这份稿的完整章稿供复核，原稿仍保留。", :prose_review_full_chapter_unavailable)

      {:error, reason} ->
        prose_observation({:error, reason}, call_id)
    end
  end

  defp exec_chapter_review(%{"resume_from" => ref}, call_id, context) do
    request = context.actual_request

    manuscript = %{
      preview_only: context[:preview_only],
      supplement: context[:supplement],
      questions: context[:open_questions],
      material: context[:material_reference]
    }

    with {:ok, _, _} <-
           NovelApplication.AuthorInput.committed(context, request.run.goal["source_ref"]),
         {:ok, entry} <- ProseReview.resume_entry(request, manuscript, ref),
         :ok <- verify_review_base(context, entry) do
      {observation, ready} = ProseReview.resume(entry, call_id, request)
      finish_review(context, observation, ready)
    else
      _ -> error_result(call_id, "未接回原待交稿。请核对当前委托、同一原稿和底稿版本。", :prose_review_resume_unavailable)
    end
  end

  defp exec_chapter_review(args, call_id, context) do
    case ProseReview.submit(args, call_id, context.actual_request) do
      {:ok, observation, nil} ->
        finish_review(context, observation, nil)

      {:ok, observation, entry} ->
        if verify_review_base(context, entry) == :ok,
          do: finish_review(context, observation, entry),
          else: unfulfilled_review(observation)

      {:error, :prose_review_correction_unavailable} ->
        error_result(
          call_id,
          "这条判断已更正或不属于当前待交版。请按本次提供的同版判断继续。",
          :prose_review_correction_unavailable
        )

      {:error, _} ->
        error_result(call_id, "当前实际请求没有这一版完整章稿，不能提交整章自检。", :prose_review_not_supplied)
    end
  end

  defp verify_review_base(context, %{snapshot: snapshot} = entry) do
    position = ProseReview.position_request(context.actual_request, entry)
    ProseTool.verify_prepared(context.work_id, snapshot["payload"], position)
  end

  defp finish_review(_context, observation, nil),
    do: %{observation: observation, artifact: nil, question: nil}

  defp finish_review(context, observation, %{snapshot: snapshot}) do
    case reviewed_delivery(context, snapshot, snapshot["payload"], snapshot["origin"]) do
      %{artifact: %{} = artifact} = delivery ->
        %{
          delivery
          | observation: observation,
            artifact: Map.put(artifact, "reviewed_delivery", delivery.observation.content)
        }

      _ ->
        unfulfilled_review(observation)
    end
  end

  defp unfulfilled_review(observation) do
    blocked = put_in(observation.content["summary"], "本版判断已收，原交付条件需要重新核对，稿件尚未交给作者。")
    %{observation: blocked, artifact: nil, question: nil}
  end

  defp reviewed_delivery(context, pending, payload, origin) do
    deliver = fn -> deliver_prose_payload(payload, origin, context, nil) end

    case pending["confirmation"] do
      nil ->
        deliver.()

      mode ->
        confirm_delivery(
          Map.update(context, :new_question_count, 1, &(&1 + 1)),
          origin,
          mode,
          deliver
        )
    end
  end

  defp confirm_delivery(context, call_id, mode, deliver) do
    replacement = context[:replacement]

    with true <- confirmation_available?(context, mode),
         %{artifact: %{}} = result <- deliver.(),
         %{question: %{}} = delivery <-
           AuthorQuestionTool.confirm_delivery(result, context.work_id, mode, replacement) do
      delivery
    else
      %{observation: _} = error ->
        error

      _ ->
        error_result(call_id, "未交稿。已有等待时仅可用本题原稿的修订版替换本题，不能另加等待。", :confirmation_unavailable)
    end
  end

  defp confirmation_available?(context, mode) do
    free = context[:wait_requested] != true and Map.get(context, :open_questions, []) == []

    QuestionWait.valid_mode?(mode) and context[:preview_only] != true and
      Map.get(context, :new_question_count, 1) == 1 and
      (free or not is_nil(context[:replacement]))
  end

  defp deliver_author_prose(args, call_id, context, source) do
    case ProseTool.prepare(args, context, source) do
      {:ok, payload} ->
        deliver_prose_payload(payload, call_id, context, source)

      {:error, reason} ->
        {message, code} = ProseTool.error_feedback(reason)
        error_result(call_id, message, code)
    end
  end

  defp deliver_prose_payload(payload, call_id, context, source) do
    result = exec_propose("prose_fragment", payload, call_id, context, source)

    update_in(result, [:observation, :content], fn content ->
      # 交付时的底稿关系供后续定位。正式章仍需单独读取，不能从回执取得写入依据。
      content =
        Map.merge(
          content,
          Map.take(
            payload,
            ~w(mode chapter_id chapter_seq chapter_title revision_of revision_scope)
          )
        )

      content =
        if design = payload["working_design"] do
          Map.put(content, "working_design", Map.take(design, ~w(ref version target)))
        else
          content
        end

      if payload["mode"] == "create" do
        content
        |> Map.put("scene_title", payload["scene_title"])
        |> Map.put("structure_preview", get_in(payload, ["structure", "preview"]))
      else
        content
      end
    end)
  end

  defp exec_propose(artifact_type, args, call_id, context, source \\ nil) do
    if is_nil(source) do
      deliver_proposal(artifact_type, args, call_id, context, nil)
    else
      case AuthorContentTool.verify_delivery(args, source, context) do
        {:ok, proof} -> deliver_proposal(artifact_type, args, call_id, context, proof)
        {:error, reason} -> error_result(call_id, "准备后的稿件不再逐字匹配作者原文，未交付。", reason)
      end
    end
  end

  defp deliver_proposal(artifact_type, args, call_id, context, source) do
    args = Map.drop(args, ["origin", "author_source"])
    {note, args} = Map.pop(args, "proposal_note")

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
      "source_turn_ref" => context.turn_id,
      "source_tool_result_ref" => call_id,
      "payload" => args
    }

    artifact = if is_binary(note), do: Map.put(artifact, "proposal_note", note), else: artifact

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
              "status" => "delivered",
              "summary" =>
                cond do
                  args["mode"] == "format_only" ->
                    "「#{title}」的排版预览已交付，尚未写入正文。若需要作者正式决定，请通过统一问答或明确原话办理。"

                  artifact_type == "prose_fragment" and is_nil(source) ->
                    "正文「#{title}」已交付供作者阅读，尚未写入作品，也未登记确认题。此稿为 artifact:#{artifact_id}。作者能直接阅读这一版，通常无需在聊天重抄。此回执只证明实际交稿，可说明已提交的修改；若要断言合成后某处原文或文意已核对，用 read_delivery 读取本次新原件，不以修改参数或旧稿代替。只有实际稿件位置及操作与本次委托一致时，才说明该项交稿完成；单纯交稿、读稿或继续修改无需追加确认问题。只有当前委托仍明确需要作者决定是否写入时，才用 ask_author 引用此稿，不重交。"

                  artifact_type == "character_seed" ->
                    CharacterProposal.receipt_text(args, title) <>
                      if(note, do: "稿外说明已随稿交付，不进入正式人物资料。", else: "")

                  artifact_type == "world_setting" and args["category"] == "world_rule" ->
                    WorldRuleProposal.receipt_text(args, title) <>
                      if(note, do: "稿外说明已随稿交付，不随条文入书。", else: "")

                  artifact_type == "world_setting" and
                      args["category"] in ["style_rule", "constraint"] ->
                    WritingRuleProposal.receipt_text(args, title) <>
                      if(note, do: "稿外说明已随稿交付，不随条文入书。", else: "")

                  true ->
                    "「#{title}」已交付，尚未写入作品。此回执只证明交稿，未登记确认题。若确需作者决定，请通过统一问答引用该原件；作者已明确授权时直接按原话办理，不要让作者寻找其它按钮。原件按需回读。"
                end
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
         artifact,
         %{actual_request: %RequestIR{supply: %{}, run: run} = request} = context,
         nil
       ) do
    goal = get_in(run, [:goal, "source_ref"])

    identity = proposal_identity(artifact)

    if not is_nil(identity) and is_binary(goal) and run.work_id == context.work_id and
         run.session_id == context[:session_id] and
         run.parent_turn_ref == context.turn_id and
         Enum.any?(request.messages, fn m ->
           get_in(m, [:canonical_ref, :run_id]) == run.run_id and
             match?(%{ref: ^goal}, RequestIR.MessageCoverage.author_source(m, run))
         end) do
      match = fn entry ->
        entry["pending"] != false and entry["artifact_type"] == artifact["artifact_type"] and
          proposal_identity(entry) == identity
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

  defp proposal_identity(%{"artifact_type" => "outline", "payload" => payload}),
    do: OutlineProposal.chapter_design_identity(payload)

  # 同一作者选区、同一底稿和相同结果的重复执行沿用已经交付的修订稿。
  defp proposal_identity(%{
         "artifact_type" => "prose_fragment",
         "payload" =>
           %{"revision_of" => %{"author_selection" => %{"author_source_ref" => _}}} = payload
       }),
       do: {"prose_fragment", payload}

  defp proposal_identity(%{
         "artifact_type" => type,
         "formal_context_basis" => %{} = basis,
         "payload" => payload
       })
       when type in ["character_seed", "world_setting"] do
    if CreativeMaterialRepo.formal_context_changes(basis, {:ok, basis}) == :unchanged,
      do: {type, basis, payload}
  end

  defp proposal_identity(_), do: nil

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
          "pending" => true,
          "summary" => "同一作者目标下已交付相同材料及完整依据，复用原件，本次没有新增交付或确认题。若需要决定，先读取该真实原件并按统一问答办理，不重交。"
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
           CreativeMaterialBasis.bind_used(context.work_id, context[:actual_request], selected),
         :ok <- CreativeMaterialRepo.verify(context.work_id, materials) do
      case type do
        tool
        when tool in [
               "propose_new_character",
               "propose_existing_character_profile",
               "character_seed"
             ] ->
          exec_propose_character(tool, args, call_id, context, source, materials)

        "world_setting" ->
          exec_propose_world_setting(args, call_id, context, source, materials)
      end
    else
      {:error, reason} ->
        code = if is_tuple(reason), do: elem(reason, 0), else: reason
        error_result(call_id, CreativeMaterialBasis.error_message(reason), code)
    end
  end

  defp exec_propose_character(tool, args, call_id, context, source, materials) do
    proposal =
      if tool == "character_seed" and source != nil,
        do: CharacterProposal.prepare_verbatim(args, materials, context),
        else: CharacterProposal.prepare(tool, args, materials, context)

    case proposal do
      {:ok, payload} -> exec_propose("character_seed", payload, call_id, context, source)
      {:error, code, message} -> error_result(call_id, message, code)
    end
  end

  defp exec_world_rule_proposal(tool, input, call_id, context) do
    {selected, args} = Map.pop(input, "used_materials")

    with {:ok, materials} <-
           CreativeMaterialBasis.bind_used(context.work_id, context[:actual_request], selected),
         :ok <- CreativeMaterialRepo.verify(context.work_id, materials),
         {:ok, payload} <-
           WorldRuleProposal.prepare(tool, args, materials, context) do
      exec_propose("world_setting", payload, call_id, context)
    else
      {:error, code, message} when is_atom(code) ->
        error_result(call_id, message, code)

      {:error, reason} ->
        code = if is_tuple(reason), do: elem(reason, 0), else: reason
        error_result(call_id, CreativeMaterialBasis.error_message(reason), code)
    end
  end

  defp exec_writing_rule_proposal(tool, input, call_id, context) do
    {selected, args} = Map.pop(input, "used_materials")

    with {:ok, materials} <-
           CreativeMaterialBasis.bind_used(context.work_id, context[:actual_request], selected),
         :ok <- CreativeMaterialRepo.verify(context.work_id, materials),
         {:ok, payload} <-
           WritingRuleProposal.prepare(tool, args, materials, context) do
      exec_propose("world_setting", payload, call_id, context)
    else
      {:error, code, message} when is_atom(code) ->
        error_result(call_id, message, code)

      {:error, reason} ->
        code = if is_tuple(reason), do: elem(reason, 0), else: reason
        error_result(call_id, CreativeMaterialBasis.error_message(reason), code)
    end
  end

  defp exec_propose_world_setting(args, call_id, context, source, materials) do
    allowed = ~w(title content category tags replacement)

    cond do
      Map.keys(args) -- allowed != [] or not is_binary(args["content"]) or
          String.trim(args["content"]) == "" ->
        error_result(call_id, "设定提案必须有实际内容，并仅使用当前设定字段。", :invalid_setting_fields)

      is_nil(source) and Map.get(args, "category") in ["world_rule", "style_rule", "constraint"] ->
        error_result(
          call_id,
          "世界规则的新增和替换分别用 propose_new_world_rule 和 propose_world_rule_replacement；全书风格规则和创作约束分别用 propose_style_rule 和 propose_writing_constraint。此工具只受理伏笔与关键剧情事实。",
          :invalid_setting_fields
        )

      is_nil(source) and Map.has_key?(args, "replacement") ->
        error_result(
          call_id,
          "世界规则的替换用 propose_world_rule_replacement，此工具不接受 replacement。",
          :invalid_setting_fields
        )

      Map.has_key?(args, "replacement") ->
        with {:ok, [basis]} <-
               CreativeMaterialBasis.bind(context.work_id, context[:actual_request], [
                 args["replacement"]
               ]),
             {:ok, old} <- CreativeMaterialRepo.world_rule_target(context.work_id, basis),
             content when is_binary(content) <- args["content"],
             true <- String.trim(content) != "",
             true <- Map.get(args, "category", "world_rule") == "world_rule",
             true <- Map.get(args, "title", old.summary) == old.summary,
             true <- Map.get(args, "tags", old.tags || []) == (old.tags || []) do
          if content == old.content do
            error_result(call_id, "当前这条世界规则已经是所选内容，没有产生新稿或正式写入。", :setting_revision_unchanged)
          else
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
          end
        else
          _ ->
            error_result(
              call_id,
              "设定替代未形成交付：请读取当前作品完整的有效全书世界规则，使用实际 observation_ref 和 memory:ref，提供不同的完整新内容；原标题、标签和适用范围保持不变。若目标已变化请重新核对。",
              :setting_revision_source_required
            )
        end

      is_nil(WorldSetting.memory_type(args)) ->
        error_result(
          call_id,
          "未形成设定稿。新增设定须明确 category（#{Enum.join(WorldSetting.categories() -- ~w(world_rule style_rule constraint), "、")}）。世界规则用 propose_new_world_rule；风格规则和创作约束分别用 propose_style_rule 和 propose_writing_constraint。用途未定时保留原文，先与作者讨论。",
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

  defp exec_prepare_chapter_work(args, call_id, context) do
    case NovelApplication.ChapterWork.observe(args, call_id, context) do
      {:ok, observation} ->
        %{observation: observation, artifact: nil, question: nil}

      {:error, reason} ->
        {message, code} = ProseTool.error_feedback(reason)
        error_result(call_id, "未准备章设计，#{message}。此操作不会创建位置或正式章纲。", code)

      _ ->
        error_result(call_id, "章设计目标不可用。请先读取实际目录或目标章。", :invalid_creation_target)
    end
  end

  defp with_delivery_confirmation(args, call_id, context, deliver) do
    case NovelApplication.QuestionInput.confirmation_intent(args) do
      {:ok, input, nil} ->
        deliver.(input, nil)

      {:ok, input, mode} ->
        confirm_delivery(context, call_id, mode, fn -> deliver.(input, mode) end)

      {:error, reason} ->
        error_result(
          call_id,
          "请明确本次是只交稿（request_confirmation=false），还是随稿提问（true，并填写 after_answer）。",
          reason
        )
    end
  end

  defp exec_propose_outline(%{"volume_plan" => plan} = args, call_id, context, mode)
       when is_map(plan) do
    cond do
      Map.keys(args) -- ~w(title volume_plan) != [] ->
        error_result(call_id, "整卷规划只带标题和 volume_plan，不能合并其他规划或目录操作。", :invalid_volume_plan)

      context[:replacement] && plan["base_delivery_ref"] && is_nil(mode) ->
        error_result(
          call_id,
          "修订正在确认的整卷大纲时请用 request_confirmation=true 随新稿替换原题。",
          :confirmation_unavailable
        )

      true ->
        outline_result(OutlineTool.prepare_volume(plan, args["title"], context), call_id, context)
    end
  end

  defp exec_propose_outline(args, call_id, context, _mode) do
    outline_result(
      OutlineTool.prepare(context.work_id, args, context[:actual_request]),
      call_id,
      context
    )
  end

  defp outline_result(prepared, call_id, context) do
    case prepared do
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
              "summary" => "当前规划已包含该设计，没有新交付。"
            }
          }
        }

      {:ok, %{payload: payload, changes: changes}} ->
        result = exec_propose("outline", payload, call_id, context)

        if result.artifact do
          update_in(result, [:observation, :content], fn content ->
            content
            |> Map.put("summary", "大纲已交付，尚未入书。拟建节点的编号只能核对本稿，正式写入前不能用于更新或删除。")
            |> Map.put("proposed_effects", RequestIR.json_value(OutlineProposal.effects(changes)))
            |> Map.put("structure_changes", payload["structure_changes"])
          end)
        else
          result
        end

      {:error, :invalid_volume_revision} ->
        error_result(
          call_id,
          "未修订。用 read_delivery 查当前整卷原稿，按原稿序号各交一次改动，不能改动其他稿件或越界。",
          :invalid_volume_revision
        )

      {:error, :outline_basis_stale} ->
        error_result(call_id, "规划依据已变化。请重新读取当前正式大纲，不能沿旧稿覆盖。", :outline_basis_stale)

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
            :outline_target_unavailable ->
              "请用 read_archive 的 outline 核对正式目标。若在改待定全书稿，用 read_delivery 按 artifact:ref 读原件，保留其余内容重交 main_outline。" <>
                OutlineTool.node_help()

            :invalid_outline_position ->
              "使用合法的卷内首尾或真实同卷章节前后位置，不使用章号或虚构锚点"

            _ ->
              "请按工具契约仅提交本次实际需要修改的字段"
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
                "summary" => "没有实际结构变化，未产生新的交付。"
              }
            }
          }

        {:ok, %{payload: payload}} ->
          result = exec_propose("structure", payload, call_id, context)
          # The candidate receipt describes a prospective effect, not canon.
          update_in(result, [:observation, :content], fn content ->
            content
            |> Map.put("summary", "结构方案已交付；尚未建立或改变正式位置。交付不产生待办。")
            |> Map.put(
              "reserved_chapters",
              NovelApplication.ProseCreationTool.reserved_chapters(payload)
            )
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
        error_result(call_id, "概况稿未生成。只填写要改的概况字段，预计卷数和目标字数用正整数，文字字段需有内容。未定字段请省略。", reason)
    end
  end

  defp exec_propose_verbatim_content(
         args,
         call_id,
         %{actual_request: %RequestIR{} = request} = context
       ) do
    ordinary = Enum.filter(request.tools, &(RequestIR.Tools.name(&1) == "propose_prose"))
    receipts = SessionHistory.proposal_receipts(request)
    target = SessionHistory.supplied_creation_target(request, request)

    case AuthorContentTool.prepare(args, context, ordinary, receipts, target) do
      {:ok, type, payload, source, materials} ->
        key = source["registration_key"]

        existing =
          Enum.find(context[:new_artifacts] || [], fn artifact ->
            get_in(artifact, ["payload", "author_source", "registration_key"]) == key
          end) || NovelPersistence.AdoptionRepository.author_registration(context.work_id, key)

        cond do
          existing != nil ->
            existing_registration(existing, call_id)

          type == "prose_fragment" ->
            deliver_author_prose(
              Map.put(payload, "used_materials", materials),
              call_id,
              context,
              source
            )

          type in ["character_seed", "world_setting"] ->
            exec_material_proposal(
              type,
              Map.put(payload, "used_materials", materials),
              call_id,
              context,
              source
            )

          type == "work_profile" ->
            propose_profile(payload, call_id, context, source)
        end

      {:error, {:ambiguous_author_selection, details}} ->
        result =
          error_result(call_id, "原文引文出现多次，请使用本次返回的实际片段引用选定，不猜顺序。", :ambiguous_author_selection)

        put_in(result.observation.content["verbatim_ambiguity"], details)

      {:error, :instruction_in_content = reason} ->
        error_result(call_id, "作品内容包含整条登记指令。请只选实际要交付的作品内容。", reason)

      _ ->
        error_result(
          call_id,
          "原文交付未完成。请核对本次实际委托、原文引用、具体目标与字段，不以模型文字代替。",
          :invalid_author_selection
        )
    end
  end

  defp exec_propose_verbatim_content(_, call_id, _),
    do: error_result(call_id, "本次没有实际原文交稿契约。", :author_source_required)

  defp verbatim_receipt(result, args) do
    update_in(result, [:observation, :content], fn content ->
      status =
        cond do
          content["status"] in ~w(delivered reused) ->
            content["status"]

          content["error_code"] in ~w(character_revision_unchanged setting_revision_unchanged candidate_revision_no_change) ->
            "no_change"

          true ->
            "not_done"
        end

      content = Map.merge(content, %{"status" => status, "production_write_performed" => false})

      if status in ~w(delivered reused) do
        Map.merge(content, %{
          "origin" => "author_verbatim",
          "artifact_ref" => "artifact:" <> content["artifact_id"],
          "target" => args["target"],
          "selected_fields" => Map.keys(args["source_fields"]) |> Enum.sort()
        })
      else
        content
      end
    end)
  end

  defp existing_registration(entry, call_id) do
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
          "status" => "reused",
          "artifact_ref" => "artifact:#{id}",
          "production_write_performed" => false,
          "artifact_id" => id,
          "artifact_type" => entry["artifact_type"],
          "pending" => entry["pending"] == true,
          "outcome" => entry["outcome"],
          "summary" => "此原文与目标已经登记，保留实际原件及决定记录，不重复生成。"
        }
      }
    }
  end

  # 只等已备题或原位换题不重选暂缓来源，先按形状分流，再校验新题的来源绑定。
  defp exec_ask_author(%{"mode" => "wait"} = args, call_id, context) do
    prepare_ask_author(args, call_id, %{}, context)
  end

  defp exec_ask_author(%{"replace_question_ref" => ref} = args, call_id, context)
       when is_binary(ref) do
    prepare_ask_author(args, call_id, %{}, context)
  end

  defp exec_ask_author(args, call_id, context) do
    case LaterQuestion.link(args, context) do
      {:ok, link} ->
        prepare_ask_author(args, call_id, link, context)

      :missing_origin ->
        error_result(
          call_id,
          "请先查作者取舍中的暂缓事项，核清原题后再问。未登记新题。",
          :question_origin_required
        )

      :unavailable ->
        error_result(
          call_id,
          "原暂缓事项已变化或已结束。请先核对现行取舍与再谈约定，不要改填 new 重问。",
          :later_question_unavailable
        )
    end
  end

  defp prepare_ask_author(args, call_id, link, context) do
    case AuthorQuestionTool.prepare(args, call_id, link, context) do
      {:error, reason, message} -> error_result(call_id, message, reason)
      result -> result
    end
  end

  defp decision_feedback(result) do
    if result.observation.status == "ok",
      do: result,
      else:
        update_in(
          result,
          [:observation, :content],
          &Map.merge(&1, %{"action_status" => "not_done", "production_write_performed" => false})
        )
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

  defp artifact_title("prose_fragment", args) do
    title =
      args["chapter_title"] || (args["chapter_seq"] && "第#{args["chapter_seq"]}章 正文稿") || "正文稿"

    cond do
      args["mode"] == "format_only" -> title <> "（排版方案）"
      is_map(args["revision_of"]) -> title <> "（修订稿）"
      true -> title
    end
  end

  defp artifact_title("outline", args), do: args["title"] || "大纲规划稿"
  defp artifact_title("structure", args), do: args["title"] || "作品结构稿"

  defp artifact_title("character_seed", args),
    do: get_in(args, ["revision", "target_name"]) || args["name"] || "人物资料稿"

  defp artifact_title("world_setting", args), do: args["title"] || "世界观与设定稿"
  defp artifact_title("work_profile", args), do: args["title"] || "作品概况稿"
  defp artifact_title(_, args), do: args["title"] || "创作原稿"

  defp normalize_args(args) when is_map(args),
    do: Map.new(args, fn {k, v} -> {to_string(k), v} end)

  defp parse_non_neg_int(v, _default) when is_integer(v) and v >= 0, do: v
  defp parse_non_neg_int(_, default), do: default

  defp parse_pos_int(v, _default) when is_integer(v) and v > 0, do: v
  defp parse_pos_int(_, default), do: default
end
