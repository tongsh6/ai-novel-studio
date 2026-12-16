defmodule NovelApplication.ProseTool do
  @moduledoc """
  The current native prose proposal contract and preparation use case.
  Compose first-prose or revision rules, actual read coverage, position and
  selected literary material. The generic tool dispatcher only delivers
  the resulting tentative artifact.
  """

  alias NovelApplication.{
    MaterialPage,
    ProseCreationTool,
    DraftDiscussion,
    CreativeMaterialBasis,
    ReadingProjectionService,
    SessionHistory,
    StructureTool
  }

  alias NovelCommon.RequestIR
  alias NovelDomain.{ProseCandidate, ProseRevision, ProseText}
  alias NovelPersistence.{AdoptionRepository, CreativeMaterialRepo, WorkDecisionRepo}

  # One operation contract drives both the advertised shapes and native
  # admission. A position label or a revision-only field is never a creation
  # coordinate.
  @common_required ~w(mode used_materials)
  @mode_fields [
    {"create", ~w(target body), []},
    {"append", ~w(chapter_id base_hash body), []},
    {"replace_scope", ~w(chapter_id base_hash body), []},
    {"replace_segments", ~w(chapter_id base_hash items), []},
    {"format_only", ~w(chapter_id base_hash line_break_changes), []},
    {"revise_candidate_segments", ~w(candidate_ref candidate_base_hash items), []},
    {"replace_candidate", ~w(candidate_ref candidate_base_hash body), []}
  ]

  @selection_mode "replace_selection"
  @selection_fields @common_required ++ ~w(body)
  @delivery_required ~w(purpose request_confirmation)
  @delivery_fields @delivery_required ++ ~w(after_answer)
  @after_answer ~w(finish continue)
  @delivery_help "交稿填 purpose=deliver，并明确 request_confirmation。只交稿填 false，省略 after_answer。请作者裁决本稿填 true，并用 after_answer 指明答后结束 finish 或继续创作 continue，应用随稿等待，无需另行发题或等待。"
  @revision_basis "按 used_materials 说明引用实际采用的有效材料。底稿来历由应用保留。原稿取舍有变时，用 read_archive 的 decisions 核对当前决定，再引用本稿实际使用的依据，不沿用失效取舍。"
  def spec(review \\ nil)

  def spec(%{"selection" => selection}) when is_map(selection) do
    %{
      name: "propose_prose",
      schema_version: "propose_prose/selection-v2",
      description:
        "底稿、版本和选段已由作者操作确定。选段内容字段为 #{Enum.join(@selection_fields, "、")}。body 写所有 selected_text 合起来的替换文字，包含所需换行。应用原样保留选区外文字并生成修订稿。" <>
          @revision_basis <> @delivery_help,
      input_schema:
        object(
          %{
            "mode" => %{"type" => "string", "enum" => [@selection_mode]},
            "body" => %{"type" => "string", "description" => "选段的新文字。不重复选段外的原文。"},
            "used_materials" => CreativeMaterialBasis.selection_schema()
          },
          @selection_fields
        )
        |> delivery_schema()
    }
  end

  def spec(_) do
    fields = %{
      "chapter_id" => string("仅用于修改已有正文，复制 read_chapter 返回的 chapter_id。"),
      "target" => creation_target_schema(),
      "base_hash" => string("已有章必须复制本次 read_chapter 的 base_hash；同候选新建章时省略。"),
      "candidate_ref" => string("read_prose_candidate 返回的实际 artifact:ref；不是拟建章场。"),
      "candidate_base_hash" => string("复制本轮 read_prose_candidate 返回的 base_hash。"),
      "used_materials" => CreativeMaterialBasis.selection_schema(),
      "body" => string("创建、追加、整章或整份候选替换的正文。"),
      "mode" => %{"type" => "string", "enum" => Enum.map(@mode_fields, &elem(&1, 0))},
      "line_break_changes" => %{
        "type" => "array",
        "minItems" => 1,
        "items" =>
          object(
            %{
              "boundary_id" => string("复制 read_chapter(formatting=true) 的实际 boundary_id。"),
              "lines" => %{"type" => "integer", "enum" => [0, 1, 2]}
            },
            ~w(boundary_id lines)
          )
      },
      "items" => %{
        "type" => "array",
        "minItems" => 1,
        "items" =>
          object(
            %{
              "operation" => %{
                "type" => "string",
                "enum" => NovelDomain.ProseDocument.operations(),
                "description" =>
                  "replace_text 只改文字(t引用)，保留分隔，不含CR/LF；replace_range 明确改写范围结构，可选实际b分隔引用或插入换行，删除可用空串。"
              },
              "target_segment_refs" => %{
                "type" => "array",
                "minItems" => 1,
                "items" => string("复制对应原文读取的 segments.ref。")
              },
              "body" => %{
                "type" => "string",
                "description" => "替换实际选择的区间。文字操作只提交新文字，不复制分隔；范围操作明确给出新范围内容。"
              }
            },
            ~w(operation target_segment_refs body)
          )
      }
    }

    modes =
      Enum.map(@mode_fields, fn {mode, required, optional} ->
        required = @common_required ++ required
        allowed = required ++ optional ++ @delivery_fields

        object(
          Map.new(allowed, &{&1, %{}})
          |> Map.put("mode", %{"type" => "string", "enum" => [mode]}),
          required
        )
      end)

    %{
      name: "propose_prose",
      schema_version: "propose_prose/v10",
      description:
        "提交正文候选，不直接写入。每次只选一个 mode。create 先读实际目录，再按 target 指定首份正文位置和所需名称。空书开篇用 opening；同卷紧接前章用 after_chapter；空章首场用 empty_chapter；紧接前卷开卷用 after_volume；相邻两章之间用 between_chapters；已有空位用 chapter_slot；共同预留用 reserved_chapter 和回执 reserved_chapters 中的章位；已有空卷用 empty_volume；已有空场用 existing_scene。已有章先读 read_chapter 取真实引用和 base_hash。应用随稿准备所需结构，无需另提建卷建章。append/replace_scope/replace_segments 修改已有正式正文，使用 chapter_id 与实际 base_hash，局部替换仅 items。仅调整分段、不改字句时使用 format_only：先 read_chapter(formatting=true) 按 next_offset 读全，再提交 line_break_changes（实际 boundary_id 与 lines：0无换行、1换行、2空行）；只提交边界计划，不提交 body/items，应用计算保真预览。已有待采纳普通正文的修改先 read_prose_candidate 读取指定候选，局部使用 revise_candidate_segments（candidate_ref、candidate_base_hash、items），只替换指定段；作者明确要求整稿重写才使用 replace_candidate（candidate_ref、candidate_base_hash、body），须本轮实际读全。两者保留原候选及其合法写入目标，交付独立新候选，不自动采纳。新方案仍可 create，不用拟建章场冒充正式章场。未采纳稿、对话、结构、目录、位置和历史摘要不作为正式材料引用。文学创作或改写的已有目标存在前序未写缺口、已有后文或未知位置范围时，先 read_archive facet=chapters 定点 for_operation=propose_prose 取得真实前后关系；应用自动按目标与当前实际请求绑定位置依据。普通顺序或独立新位置不增加固定步骤。章号不是身份。" <>
          @revision_basis <> @delivery_help,
      input_schema:
        object(fields, @common_required) |> Map.put("anyOf", modes) |> delivery_schema()
    }
  end

  defp delivery_schema(schema) do
    fields = %{
      "purpose" => %{"type" => "string", "enum" => ["deliver"]},
      "request_confirmation" => %{"type" => "boolean"},
      "after_answer" => %{"type" => "string", "enum" => @after_answer}
    }

    schema
    |> Map.update!("properties", &Map.merge(&1, fields))
    |> Map.update!("required", &(&1 ++ @delivery_required))
    |> Map.put("oneOf", [
      %{
        "properties" => %{"request_confirmation" => %{"enum" => [true]}},
        "required" => ["after_answer"]
      },
      %{
        "properties" => %{"request_confirmation" => %{"enum" => [false]}},
        "not" => %{"required" => ["after_answer"]}
      }
    ])
  end

  # 交稿选择只控制本次对话，不能混入稿件内容或成为写入权限。
  def delivery(%{"purpose" => "deliver", "request_confirmation" => false} = args)
      when not is_map_key(args, "after_answer"),
      do: {:ok, Map.drop(args, @delivery_fields), nil}

  def delivery(
        %{"purpose" => "deliver", "request_confirmation" => true, "after_answer" => mode} = args
      )
      when mode in @after_answer,
      do: {:ok, Map.drop(args, @delivery_fields), mode}

  def delivery(_), do: {:error, :invalid_prose_delivery, @delivery_help}

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  defp string(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  defp creation_target_schema do
    variants =
      for {kind, fields} <- NovelDomain.ProseCreation.target_fields() do
        properties = Map.new(fields, &{&1, %{"type" => "string", "minLength" => 1}})

        object(Map.put(properties, "kind", %{"type" => "string", "enum" => [kind]}), [
          "kind" | fields
        ])
      end

    %{"type" => "object", "anyOf" => variants}
  end

  defp validate_proposal(%{"mode" => "create"} = args, author_source)
       when not is_nil(author_source) do
    validate_fields(
      args,
      @common_required ++ ~w(chapter_ref scene_ref body),
      ~w(base_hash structure reservation_ref)
    )
  end

  defp validate_proposal(%{"mode" => "create"} = args, nil) do
    with :ok <- validate_input(args),
         do: NovelDomain.ProseCreation.validate_target(args["target"])
  end

  defp validate_proposal(args, _), do: validate_input(args)

  defp validate_input(args) do
    case Enum.find(@mode_fields, &(elem(&1, 0) == args["mode"])) do
      {_mode, required, optional} ->
        validate_fields(args, @common_required ++ required, optional)

      nil ->
        {:error, :invalid_prose_mode}
    end
  end

  defp validate_fields(args, required, optional) do
    supplied = Map.keys(args)
    missing = Enum.sort(required -- supplied)
    unexpected = Enum.sort(supplied -- (required ++ optional))

    if missing == [] and unexpected == [],
      do: :ok,
      else: {:error, {:invalid_prose_input, %{missing: missing, unexpected: unexpected}}}
  end

  def prepare(args, context, author_source \\ nil)

  def prepare(
        %{"mode" => @selection_mode} = args,
        %{material_reference: %{"selection" => range, "candidate_ref" => ref, "version" => hash}} =
          context,
        nil
      )
      when is_map(range) do
    with :ok <- validate_fields(args, @selection_fields, []),
         true <- is_binary(args["body"]) || {:error, :outside_review_selection},
         {:ok, entry} <- candidate_source(context.work_id, ref),
         body = entry["payload"]["body"],
         true <- ProseCandidate.body_hash(body) == hash || {:error, :stale_candidate_base} do
      span = ProseRevision.selection(body, range)

      item = %{
        "operation" => "replace_range",
        "target_segment_refs" => span.refs,
        "body" => span.prefix <> args["body"] <> span.suffix
      }

      prepare_bound(
        %{
          "mode" => "revise_candidate_segments",
          "items" => [item],
          "used_materials" => args["used_materials"],
          "candidate_ref" => ref,
          "candidate_base_hash" => hash
        },
        context,
        entry
      )
    end
  end

  def prepare(_, %{material_reference: %{"selection" => range}}, _) when is_map(range),
    do: {:error, :outside_review_selection}

  def prepare(%{"mode" => mode} = args, context, nil)
      when mode in ["revise_candidate_segments", "replace_candidate"] do
    with {:ok, entry} <- candidate_source(context.work_id, args["candidate_ref"]),
         do: prepare_bound(args, context, entry)
  end

  def prepare(%{"mode" => mode}, _context, _source)
      when mode in ["revise_candidate_segments", "replace_candidate"],
      do: {:error, :candidate_revision_unavailable}

  def prepare(args, context, author_source) do
    with :ok <- DraftDiscussion.check_base(context[:material_reference], args),
         :ok <- validate_proposal(args, author_source),
         {:ok, basis} <-
           CreativeMaterialBasis.bind(
             context.work_id,
             context[:actual_request],
             args["used_materials"]
           ),
         {:ok, plan} <- prepare_prose(Map.delete(args, "used_materials"), context),
         {:ok, plan} <- bind_prose_position(plan, context[:actual_request]),
         :ok <-
           verify_position_context(context.work_id, plan, context[:actual_request], author_source),
         :ok <- CreativeMaterialRepo.verify(context.work_id, basis),
         {:ok, candidate} <- ProseCandidate.build(plan, basis) do
      {:ok, candidate}
    end
  end

  defp prepare_bound(args, context, entry) do
    with :ok <- DraftDiscussion.check_base(context[:material_reference], args),
         :ok <- validate_input(args),
         {:ok, basis} <-
           CreativeMaterialBasis.bind(
             context.work_id,
             context[:actual_request],
             args["used_materials"]
           ),
         {:ok, candidate} <-
           prepare_candidate_revision(args, entry, context[:actual_request], basis),
         :ok <- CreativeMaterialRepo.verify(context.work_id, candidate["material_basis"]),
         :ok <-
           ReadingProjectionService.verify_prose_position(
             context.work_id,
             candidate["position_basis"]
           ) do
      {:ok, candidate}
    end
  end

  @doc "Resolve identity and pending status. Each operation checks its own material requirements."
  def candidate_source(work_id, "artifact:" <> id) when id != "",
    do: AdoptionRepository.pending_prose_candidate(work_id, id)

  def candidate_source(_, _), do: {:error, :candidate_revision_unavailable}

  def candidate_read_spec do
    %{
      name: "read_prose_candidate",
      schema_version: "read_prose_candidate/v3",
      description:
        "按实际 artifact:ref 读取本作品待采纳正文。普通稿按 segments 读取，text 与 line_break 分别为文字和分隔，t 和 b 引用仅当前 base_hash 有效，整稿替换须本轮读全。排版预览 format_only 按 segments 只读对照。局部试稿 replace_segments 按 facts 逐项核对提案时的原文 before 和拟改文字 body，长项依 part_index/part_count 拼读。预览与局部试稿均不可作整稿修订来源。按 next_offset 续读，候选均未写入正式稿。",
      input_schema:
        object(
          %{
            "candidate_ref" => string("实际 artifact:ref"),
            "offset" => %{"type" => "integer", "minimum" => 0}
          },
          ["candidate_ref"]
        )
    }
  end

  def read_candidate(args, call_id, context) do
    with true <-
           Map.keys(args) -- ["candidate_ref", "offset"] == [] || {:error, :invalid_prose_input},
         {:ok, entry} <- candidate_source(context.work_id, args["candidate_ref"]),
         {:ok, observation} <- candidate_observation(entry, call_id, Map.get(args, "offset", 0)) do
      {:ok, DraftDiscussion.annotate(observation, context[:material_reference], entry)}
    end
  end

  @doc "Recheck the original proposal, independently of a later revision of the formal chapter."
  def candidate_version(work_id, ref) do
    with {:ok, entry} <- candidate_source(work_id, ref),
         {:ok, _, version} <- candidate_material(entry),
         do: {:ok, version}
  end

  defp candidate_material(%{"payload" => %{"mode" => "replace_segments"} = payload} = entry) do
    if ProseCandidate.qualified?(payload) do
      changes = %{
        "chapter_id" => payload["chapter_id"],
        "chapter_base_hash" => payload["base_hash"],
        "items" =>
          Enum.map(
            payload["items"],
            &Map.take(&1, ~w(item_id scene_seq operation target_segment_refs before body))
          )
      }

      facts = [%{"ref" => "artifact:" <> entry["artifact_id"], "data" => changes}]
      {:ok, {:changes, facts}, MaterialPage.version(facts)}
    else
      {:error, :invalid_prose_candidate}
    end
  end

  defp candidate_material(%{"payload" => %{"mode" => "format_only"} = payload}) do
    if ProseCandidate.qualified?(payload) do
      {:ok, {:preview, payload["formatting_preview"]}, payload["preview_hash"]}
    else
      {:error, :invalid_prose_candidate}
    end
  end

  defp candidate_material(entry) do
    with {:ok, body} <- ProseCandidate.revision_body(entry["payload"]),
         do: {:ok, {:body, body}, ProseCandidate.body_hash(body)}
  end

  @doc "Read the original proposal without inventing a chapter or granting write coordinates."
  def candidate_observation(entry, call_id, offset) do
    with {:ok, material, version} <- candidate_material(entry),
         {:ok, page, content} <- candidate_page(material, offset, version, entry["title"]) do
      ref = "artifact:" <> entry["artifact_id"]

      {:ok,
       Map.merge(page, %{
         call_id: call_id,
         source_refs: [%{ref: ref, label: entry["title"]}],
         versions: RequestIR.Observation.version_binding(call_id, version),
         content:
           Map.merge(content, %{
             "tool" => "read_prose_candidate",
             "candidate_ref" => ref,
             "source_session_id" => entry["source_session_id"],
             "source_turn_ref" => entry["source_turn_ref"],
             "source_tool_result_ref" => entry["source_tool_result_ref"]
           })
       })}
    end
  end

  defp candidate_page(_, offset, _, _) when not is_integer(offset) or offset < 0,
    do: {:error, :invalid_prose_offset}

  # The persisted before/after pairs are the evidence. They do not form a
  # single body, even when this particular proposal has only one change.

  defp candidate_page({:changes, facts}, offset, _version, title) do
    with {:ok, page} <- MaterialPage.page(facts, offset) do
      {:ok,
       %{
         status: page.status,
         coverage: %{
           "kind" => "candidate_change_range",
           "offset" => page.offset,
           "returned" => page.returned,
           "total" => page.total
         },
         next_offset: page.next_offset
       },
       %{
         "material_kind" => "pending_prose_changes",
         "facts" => page.entries,
         "summary" => "待采纳局部试稿《#{title}》。before 为提案时的原文，body 为拟改文字。当前正文另查。"
       }}
    end
  end

  defp candidate_page({:preview, preview}, offset, hash, title) do
    with {:ok, page, content} <- candidate_page({:body, preview}, offset, hash, title) do
      {:ok, page,
       Map.merge(content, %{"mode" => "format_only", "summary" => "《#{title}》提案时的排版预览，仅供对照。"})}
    end
  end

  defp candidate_page({:body, body}, offset, hash, title) do
    with {:ok, page} <- ProseRevision.page(body, offset) do
      {:ok,
       %{
         status: if(page.offset == 0 and is_nil(page.next_offset), do: "ok", else: "partial"),
         coverage: %{
           "kind" => "character_range",
           "offset" => page.offset,
           "returned" => (page.next_offset || page.total_chars) - page.offset,
           "total" => page.total_chars
         },
         next_offset: page.next_offset
       },
       %{
         "material_kind" => "pending_prose",
         "base_hash" => hash,
         "segments" =>
           RequestIR.json_value(Enum.map(page.segments, &Map.take(&1, [:ref, :kind, :text]))),
         "offset" => page.offset,
         "total_chars" => page.total_chars,
         "next_offset" => page.next_offset,
         "summary" => "待采纳正文《#{title}》。"
       }}
    end
  end

  @doc "Derive a candidate using current source, actual selected observation pages and the unchanged execution plan."
  def prepare_candidate_revision(args, entry, %RequestIR{supply: %{}} = request, basis) do
    with :ok <- validate_input(args),
         true <-
           entry["work_id"] == request.run[:work_id] || {:error, :candidate_revision_unavailable},
         true <-
           (entry["adoption_status"] == "TENTATIVE" and entry["artifact_type"] == "prose_fragment") ||
             {:error, :candidate_revision_unavailable},
         true <-
           args["candidate_ref"] == "artifact:" <> entry["artifact_id"] ||
             {:error, :candidate_revision_unavailable},
         payload = entry["payload"],
         {:ok, original} <- ProseCandidate.revision_body(payload),
         hash = ProseCandidate.body_hash(original),
         true <- hash == args["candidate_base_hash"] || {:error, :stale_candidate_base},
         seen = supplied_candidate_refs(request, entry, hash),
         {:ok, body, refs} <- candidate_replacement(args, original, seen),
         true <- body != original || {:error, :candidate_revision_no_change} do
      plan =
        payload
        |> Map.drop(["origin", "author_source"])
        |> Map.put("body", body)
        |> Map.put("revision_of", %{
          "artifact_ref" => args["candidate_ref"],
          "base_hash" => hash,
          "source_session_id" => entry["source_session_id"],
          "source_turn_ref" => entry["source_turn_ref"],
          "source_tool_result_ref" => entry["source_tool_result_ref"],
          "observation_refs" => refs
        })

      materials =
        CreativeMaterialBasis.revision(
          payload["material_basis"],
          entry["source_session_id"],
          basis,
          WorkDecisionRepo.withdrawn_dependencies(entry["work_id"], payload)
        )

      ProseCandidate.build(plan, materials)
    end
  end

  def prepare_candidate_revision(_, _, _, _), do: {:error, :candidate_read_required}

  defp candidate_replacement(
         %{"mode" => "revise_candidate_segments", "items" => items},
         original,
         seen
       ) do
    with {:ok, body} <- ProseRevision.apply(original, items),
         required = Enum.flat_map(items, & &1["target_segment_refs"]),
         true <-
           Enum.all?(required, &Map.has_key?(seen, &1)) || {:error, :candidate_read_required} do
      {:ok, body, read_refs(seen, required)}
    end
  end

  defp candidate_replacement(%{"mode" => "replace_candidate", "body" => body}, original, seen) do
    required = ProseRevision.references(original)

    with true <- ProseText.present?(body) || {:error, :empty_prose},
         true <-
           Enum.all?(required, &Map.has_key?(seen, &1)) || {:error, :candidate_read_required} do
      {:ok, body, read_refs(seen, required)}
    end
  end

  defp supplied_candidate_refs(request, entry, hash) do
    ref = "artifact:" <> entry["artifact_id"]

    request
    |> RequestIR.Observation.current_turn_observations()
    |> Enum.flat_map(fn
      %{
        status: status,
        content: %{
          "tool" => "read_prose_candidate",
          "candidate_ref" => ^ref,
          "base_hash" => ^hash,
          "source_session_id" => session,
          "source_turn_ref" => turn,
          "source_tool_result_ref" => result,
          "segments" => parts
        }
      } = observation
      when status in ["ok", "partial"] ->
        if session == entry["source_session_id"] and turn == entry["source_turn_ref"] and
             result == entry["source_tool_result_ref"] and
             RequestIR.Observation.source_version(observation) == hash do
          for %{"ref" => segment} <- parts,
              is_binary(segment),
              do: {segment, RequestIR.Observation.identity(observation)}
        else
          []
        end

      _ ->
        []
    end)
    |> Map.new()
  end

  # Verbatim author content is not a new literary generation. Preserve its
  # actual author-source proof and the existing structural/version checks.
  # Formatting acts on exact current draft bytes, not literary position.
  defp verify_position_context(_work_id, %{"mode" => "format_only"}, _request, nil), do: :ok

  defp verify_position_context(work_id, payload, _request, %{}),
    do: ReadingProjectionService.verify_prose_position(work_id, payload["position_basis"])

  defp verify_position_context(work_id, payload, request, nil) do
    with {:ok, snapshot} <- ReadingProjectionService.position_snapshot(work_id),
         do: qualify_position_context(snapshot, payload, request)
  end

  @doc "Check the actual position context before delivering a model-written candidate."
  def qualify_position_context(snapshot, payload, request) do
    {chapter_ref, slot_ref} = position_target(payload)

    facts =
      case ReadingProjectionService.relative_position(snapshot, chapter_ref) do
        {:error, :structure_target_unavailable} when is_binary(slot_ref) ->
          ReadingProjectionService.relative_position(snapshot, slot_ref)

        result ->
          result
      end

    basis = payload["position_basis"]

    with :ok <- verify_supplied_position(snapshot, basis),
         :ok <- require_current_position(facts, basis, request, chapter_ref) do
      :ok
    end
  end

  defp position_target(payload) do
    chapter_ref = "chapter:" <> payload["chapter_id"]

    slot_ref =
      Enum.find_value(payload["target_path"] || [], fn step ->
        if step["object_ref"] == chapter_ref, do: get_in(step, ["binding", "slot_ref"])
      end)

    {chapter_ref, slot_ref}
  end

  defp verify_supplied_position(_snapshot, nil), do: :ok

  defp verify_supplied_position(snapshot, basis),
    do: ReadingProjectionService.verify_position_basis(snapshot, basis)

  # A genuinely new, not-yet-established position (including a pending
  # reservation) has no canonical neighbors to pretend to have read.
  defp require_current_position({:error, :structure_target_unavailable}, _basis, _request, _ref),
    do: :ok

  defp require_current_position({:ok, facts}, basis, request, ref) do
    required? =
      facts.prior_empty > 0 or facts.prior_unwritten > 0 or
        facts.following_with_prose > 0 or facts.unknown_volumes_before > 0 or
        facts.unknown_volumes_after > 0

    if required? do
      target =
        if match?(%RequestIR{supply: %{}}, request),
          do: SessionHistory.supplied_creation_target(request, request)

      if is_map(basis) and is_map(target) and
           target["observation_ref"] == basis["observation_ref"] and
           target["basis"] == Map.delete(basis, "observation_ref"),
         do: :ok,
         else: {:error, {:prose_position_required, facts.target.slot_ref || ref}}
    else
      :ok
    end
  end

  defp require_current_position({:error, reason}, _basis, _request, _ref), do: {:error, reason}

  @doc "The application binds the actual supplied position; the model supplies only the target."
  def bind_prose_position(%{"mode" => "format_only"} = payload, _), do: {:ok, payload}

  def bind_prose_position(payload, %RequestIR{supply: %{}} = request) do
    {chapter_ref, slot_ref} = position_target(payload)
    target = SessionHistory.supplied_creation_target(request, request)

    basis =
      if is_map(target) and position_matches?(target["basis"], chapter_ref, slot_ref) do
        Map.put(target["basis"], "observation_ref", target["observation_ref"])
      else
        request
        |> RequestIR.usable_observations()
        |> Enum.reverse()
        |> Enum.find_value(fn
          %{
            status: "ok",
            content: %{
              "tool" => "read_archive",
              "facet" => "chapters",
              "target_ref" => ref,
              "facts" => [%{"data" => %{"position_basis" => basis}}]
            }
          } = observation
          when is_binary(ref) ->
            if position_matches?(basis, chapter_ref, slot_ref),
              do: Map.put(basis, "observation_ref", RequestIR.Observation.identity(observation))

          _ ->
            nil
        end)
      end

    {:ok, if(is_map(basis), do: Map.put(payload, "position_basis", basis), else: payload)}
  end

  def bind_prose_position(payload, _), do: {:ok, payload}

  defp position_matches?(basis, chapter_ref, slot_ref) do
    is_map(basis) and
      (basis["object_ref"] == chapter_ref or
         (is_binary(slot_ref) and basis["slot_ref"] == slot_ref))
  end

  defp prose_target(%{"chapter_id" => id}, work_id) when is_binary(id),
    do: ReadingProjectionService.chapter_content(id, work_id)

  defp prose_target(_, _), do: {:error, :chapter_not_found}

  defp prepare_prose(%{"mode" => "create"} = args, context),
    do: ProseCreationTool.prepare(context.work_id, args, context[:actual_request])

  defp prepare_prose(args, context) do
    with {:ok, chapter} <- prose_target(args, context.work_id) do
      prepare_revision(args, chapter, context[:actual_request])
    end
  end

  @doc "Prepare the revision against the real chapter and its supplied source ranges."
  def prepare_revision(%{"mode" => mode} = args, %{base_hash: hash} = chapter, request)
      when mode in ["append", "replace_scope", "replace_segments", "format_only"] do
    with true <- args["base_hash"] == hash || {:error, :stale_prose_base},
         true <- args["chapter_id"] == chapter.id || {:error, :chapter_not_found},
         seen = supplied_prose_refs(request, chapter),
         refs = ProseRevision.references(chapter),
         true <- refs != [] || {:error, :prose_read_required},
         {:ok, material} <- revision_material(mode, args, chapter, seen, refs, request) do
      {:ok,
       prose_identity(chapter)
       |> Map.merge(material)
       |> Map.put("mode", mode)}
    end
  end

  def prepare_revision(_args, _chapter, _request), do: {:error, :invalid_prose_mode}

  defp prose_identity(chapter) do
    %{
      "chapter_id" => chapter.id,
      "chapter_seq" => chapter.seq,
      "chapter_title" => chapter.title,
      "base_hash" => chapter.base_hash
    }
  end

  defp revision_material("format_only", args, chapter, seen, refs, request) do
    changes = args["line_break_changes"]
    boundary_refs = supplied_prose_refs(request, chapter, "formatting_boundaries", "boundary_id")

    with true <- ProseRevision.formatting_changes?(changes) || {:error, :invalid_formatting_plan},
         selected = Enum.map(changes, & &1["boundary_id"]),
         true <- Enum.all?(refs, &Map.has_key?(seen, &1)) || {:error, :formatting_read_required},
         true <-
           Enum.all?(selected, &Map.has_key?(boundary_refs, &1)) ||
             {:error, :formatting_read_required},
         {:ok, %{preview: preview}} <- ProseRevision.format(chapter, changes) do
      {:ok,
       %{
         "line_break_changes" => changes,
         "formatting_preview" => preview,
         "preview_hash" => ProseCandidate.body_hash(preview),
         "observation_refs" =>
           Enum.uniq(read_refs(seen, refs) ++ read_refs(boundary_refs, selected))
       }}
    end
  end

  defp revision_material("replace_segments", args, chapter, seen, _refs, _request) do
    with true <- is_nil(args["body"]) || {:error, :invalid_prose_segments},
         {:ok, items} <- ProseRevision.prepare(chapter, args["items"]),
         true <-
           Enum.all?(items, fn item ->
             Enum.all?(item.target_segment_refs, &Map.has_key?(seen, &1))
           end) || {:error, :prose_read_required} do
      normalized =
        Enum.with_index(items, 1)
        |> Enum.map(fn {item, index} ->
          item
          |> Map.take([:operation, :target_segment_refs, :body, :before, :scene_seq])
          |> Map.put(:item_id, "item-#{index}")
          |> NovelCommon.RequestIR.json_value()
        end)

      required = Enum.flat_map(items, & &1.target_segment_refs)
      {:ok, %{"items" => normalized, "observation_refs" => read_refs(seen, required)}}
    end
  end

  defp revision_material(mode, args, _chapter, seen, refs, _request) do
    required = if mode == "append", do: [List.last(refs)], else: refs

    cond do
      not ProseText.present?(args["body"]) or not is_nil(args["items"]) ->
        {:error, :empty_prose}

      not Enum.all?(required, &Map.has_key?(seen, &1)) ->
        {:error, :prose_read_required}

      true ->
        {:ok, %{"body" => args["body"], "observation_refs" => read_refs(seen, required)}}
    end
  end

  # The exact source coverage is already a write qualification, not an inferred
  # literary dependency. Keep the actual read identities used by the plan.
  defp supplied_prose_refs(request, chapter, field \\ "segments", key \\ "ref")

  defp supplied_prose_refs(%RequestIR{supply: %{}} = request, chapter, field, key) do
    if request.run[:work_id] == chapter.work_id do
      request
      |> RequestIR.Observation.current_turn_observations()
      |> Enum.flat_map(fn
        %{
          status: status,
          content:
            %{
              "tool" => "read_chapter",
              "chapter_id" => id,
              "base_hash" => hash,
              "segments" => _parts
            } = content
        } = observation
        when status in ["ok", "partial"] and id == chapter.id and hash == chapter.base_hash ->
          observation_ref = RequestIR.Observation.identity(observation)

          for part <- Map.get(content, field, []),
              ref = Map.get(part, key),
              is_binary(ref),
              is_binary(observation_ref),
              do: {ref, observation_ref}

        _ ->
          []
      end)
      |> Map.new()
    else
      %{}
    end
  end

  defp supplied_prose_refs(_, _, _, _), do: %{}

  defp read_refs(seen, required), do: required |> Enum.map(&Map.fetch!(seen, &1)) |> Enum.uniq()

  @doc "Keep the actual deterministic rejection code and specific correction feedback."
  def error_feedback({code, _} = reason) when is_atom(code), do: {error_message(reason), code}
  def error_feedback(code) when is_atom(code), do: {error_message(code), code}
  def error_feedback(reason), do: {error_message(reason), nil}

  def error_message(:wrong_review_base), do: "修改须使用作者选定的 candidate_ref，先读对应原稿，再修订候选。"

  def error_message(:outside_review_selection),
    do: "作者已选定范围。只用 replace_selection 提交选段新文字、mode 和 used_materials。"

  def error_message({:invalid_prose_input, %{missing: missing, unexpected: unexpected}}) do
    instructions = [
      if(missing != [], do: "请补齐字段 #{Enum.join(missing, ", ")}。"),
      if(unexpected != [], do: "请移除多余字段 #{Enum.join(unexpected, ", ")}。")
    ]

    "正文操作未执行。" <> Enum.join(instructions)
  end

  def error_message({:creative_material_required, _} = reason),
    do: CreativeMaterialBasis.error_message(reason)

  def error_message({:structure_kind_mismatch, _} = reason),
    do: StructureTool.kind_error_message(reason)

  def error_message({:structure_read_required, target}),
    do: "请先完整读取实际结构目标 #{target}，再组合正文候选的结构操作。"

  def error_message(:invalid_prose_mode),
    do: "请选择与真实创作意图及目标一致的正文操作 mode；待采纳稿使用候选修订，不使用正式章场引用。"

  def error_message(:stale_prose_base),
    do: "目标章正文基线不匹配，或指定场已有采纳稿。请读取目标章，核对实际 base_hash 和场状态；不要凭空改用修订模式。"

  def error_message(:prose_read_required), do: "尚未读取完整目标区间，请通过 read_chapter 取得实际原文及引用。"

  def error_message(:invalid_formatting_plan),
    do: "排版计划必须选择本次实际提供的不同换行边界，行数仅允许 0、1、2；不能提交替换字句。"

  def error_message(:formatting_read_required),
    do: "请用 read_chapter(formatting=true) 读取完整当前章及所选换行边界，不可使用未供应的边界。"

  def error_message(:formatting_no_change), do: "所选分隔已经符合计划，没有实际排版变化，未生成候选。"

  def error_message(:invalid_prose_segments),
    do:
      "修订项须绑定同场连续、非重复实际引用并明确 operation。replace_text 仅选择 t 文字引用且新文字不含 CR/LF；需改变分隔或删除范围时选择 replace_range 和实际范围。不同区域分别提交。"

  def error_message(:invalid_prose_create), do: "首稿目标或正文有误，请核对 target 与 body。"
  def error_message(:invalid_creation_target), do: "请按 target.kind 指定一个创作位置及其对应字段。"
  def error_message(:work_not_empty), do: "作品已有结构，请重读 structure 后明确已有卷、章或空位。"
  def error_message(:volume_position_changed), do: "前卷已不是末卷，或所选卷并非空卷。请重读 structure 核实。"
  def error_message(:chapter_position_changed), do: "请重读 structure。顺序续章须紧接卷内末章；插章须给出同卷相邻的前后两章。"
  def error_message(:chapter_slot_unavailable), do: "章位不存在或已占用，请重读 structure 核对真实空位。"
  def error_message(:chapter_not_empty), do: "该章已有场位置，请重读章节，核对实际场和正文。"

  def error_message(:invalid_prose_target),
    do: "请按实际目录或 read_chapter 回执选择当前目标。要修改待确认稿，先 read_prose_candidate。"

  def error_message(:candidate_revision_unavailable),
    do: "未找到当前可修订的普通待采纳正文。已裁决稿按正式正文或新方案处理；结构化替换项不是普通正文候选。"

  def error_message(:stale_candidate_base),
    do: "候选正文基线已变化，请重新读取真实待采纳候选。"

  def error_message(:candidate_read_required),
    do: "请先在本轮 read_prose_candidate 读取确切候选和实际选段；整稿替换须读全同一版本。"

  def error_message(:candidate_revision_no_change), do: "此次修订没有改变候选正文。"

  def error_message(:invalid_prose_input), do: "正文读取参数不符合实际工具契约。"

  def error_message(:invalid_local_structure_ref),
    do:
      "local:key 必须先由同一候选此前操作声明；reserve.as 是 slot 位置，create_attach.as 是对象，owner_ref 必须用父对象。不要互换位置和对象别名。"

  def error_message(:invalid_prose_structure_operation),
    do: "正文创建只组合 reserve 和 create_attach；不要移动、删除或重排其他结构。"

  def error_message(:empty_prose), do: "正文候选不能为空，且须使用与操作类型一致的内容字段。"
  def error_message(:chapter_not_found), do: "未找到指定章节，请先核对当前作品的章节目录。"
  def error_message(:not_found), do: error_message(:chapter_not_found)
  def error_message(:structure_reservation_not_pending_read_current), do: "结构候选已裁决，请读取实际结构后再提出正文。"
  def error_message(:structure_reservation_read_required), do: "未取得当前真实结构提案回执，请使用实际已交付的预留位置。"
  def error_message(:invalid_reserved_prose_target), do: "正文只能填充共同结构提案中的一个明确拟建空章位置及其新场。"
  def error_message(:structure_basis_stale), do: "结构规划的实际基础已变化，请重新读取并提出明确规划。"

  def error_message({:prose_position_required, target}),
    do:
      "目标章存在前序未写缺口、已有后文或未知位置范围。先用 read_archive(facet=chapters, target_ref=#{target}, for_operation=propose_prose) 取得当前创作目标及前后关系；按实际相关材料读取正文后再生成。"

  def error_message(:prose_position_stale), do: "实际创作位置或相关前后关系已经变化，请重新读取并核定目标。"
  def error_message(:creative_material_required), do: "文学材料必须来自本次实际供应的可用观察，请核对来源或重新读取。"
  def error_message(:creative_material_stale), do: "采用的文学材料已变化，请重新读取并核定正文。"
  def error_message(:invalid_prose_candidate), do: "正文候选缺少当前契约所需的实际依据，请重新提出。"

  def error_message(code) when is_atom(code),
    do: "正文候选未能形成：#{code}。请核对实际目标、读取依据及操作契约。"

  def error_message(_), do: "正文候选未能形成；无法核定具体原因。"
end
