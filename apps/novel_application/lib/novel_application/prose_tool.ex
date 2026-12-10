defmodule NovelApplication.ProseTool do
  @moduledoc """
  The current native prose proposal contract and preparation use case.
  Compose first-prose or revision rules, actual read coverage, position and
  selected literary material. The generic tool dispatcher only delivers
  the resulting tentative artifact.
  """

  alias NovelApplication.{
    ProseCreationTool,
    CreativeMaterialBasis,
    ReadingProjectionService,
    SessionHistory,
    StructureTool
  }

  alias NovelCommon.RequestIR
  alias NovelDomain.{ProseCandidate, ProseRevision, ProseText}
  alias NovelPersistence.CreativeMaterialRepo

  # One operation contract drives both the advertised shapes and native
  # admission. A position label or a revision-only field is never a creation
  # coordinate.
  @common_required ~w(mode used_materials)
  @common_optional ~w(position_observation_ref)
  @mode_fields [
    {"create", ~w(chapter_ref scene_ref body), ~w(base_hash structure reservation_ref)},
    {"append", ~w(chapter_id base_hash body), []},
    {"replace_scope", ~w(chapter_id base_hash body), []},
    {"replace_segments", ~w(chapter_id base_hash items), []}
  ]

  def spec do
    fields = %{
      "chapter_id" => string("仅用于修改已有正文，复制 read_chapter 返回的 chapter_id。"),
      "chapter_ref" => string("create 的目标章：实际 chapter:ref 或同候选新建的 local:key。"),
      "scene_ref" => string("create 的目标场：实际 scene:ref 或同候选新建场的 local:key；不是 slot:scene。"),
      "reservation_ref" => string("仅当填充实际未采纳的共同空章位置提案时，复制 artifact:ref。"),
      "structure" => creation_structure_schema(),
      "base_hash" => string("已有章必须复制本次 read_chapter 的 base_hash；同候选新建章时省略。"),
      "position_observation_ref" => string("实际定点创作位置读取回执的 observation:ref；位置不是文学材料。"),
      "used_materials" => %{
        "type" => "array",
        "items" =>
          object(
            %{
              "observation_ref" => string("实际供应的文学材料观察回执。"),
              "source_ref" => string("该回执的真实 source_refs.ref；不是正文 segments.ref 或自造片段 ref。")
            },
            ~w(observation_ref source_ref)
          )
      },
      "body" => string("创建、追加或整章替换的正文。"),
      "mode" => %{"type" => "string", "enum" => Enum.map(@mode_fields, &elem(&1, 0))},
      "items" => %{
        "type" => "array",
        "minItems" => 1,
        "items" =>
          object(
            %{
              "target_segment_refs" => %{
                "type" => "array",
                "minItems" => 1,
                "items" => string("复制 read_chapter 的 segments.ref。")
              },
              "body" => string("只替换这些连续源区间的正文，保留需要的换行。")
            },
            ~w(target_segment_refs body)
          )
      }
    }

    modes =
      Enum.map(@mode_fields, fn {mode, required, optional} ->
        required = @common_required ++ required
        allowed = required ++ @common_optional ++ optional

        object(
          Map.new(allowed, &{&1, %{}})
          |> Map.put("mode", %{"type" => "string", "enum" => [mode]}),
          required
        )
      end)

    %{
      name: "propose_prose",
      schema_version: "propose_prose/v4",
      description:
        "提交正文候选，不直接写入。每次只选一个 mode，严格按其字段提交。create 写一个明确场的首份正文；已有章先 read_chapter，使用 chapter_ref 和实际 base_hash。若目标章没有场，在同一个 structure.operations 中 reserve（owner_ref 为目标 chapter_ref，position.kind 为 last，as 为新场位置别名）及 create_attach（slot_ref 为 local:位置别名，object.title 为场名，as 为新场对象别名），scene_ref 为 local:场对象别名，不单独提交场结构候选。先读取所需实际 structure 目标。已有空场使用其真实 scene:ref。同候选新建章/场使用对应 local:key。明确连续创作范围且尚无章位置时，才使用共同空章位置预留提案；create 的 reservation_ref 绑定实际待采纳结构候选，structure 填充其一个拟建空章并明确新场；正文采纳前先采纳共同规划。已采纳规划走普通 create。append/replace_scope/replace_segments 修改已有正文，使用 chapter_id 与实际 base_hash，局部替换只提交 items。used_materials 声明实际采用的正文、搜索、完整定点设计、人物、规则、伏笔或概况：复制对应观察 observation_ref 及实际 source_refs.ref（定点大纲用 target_ref）；不包含目录、位置、历史摘要、未采纳候选或自造片段 ref。未采用文学材料时为空数组。位置观察仅放 position_observation_ref，不放 used_materials。实际目标存在前序未写缺口、已有后文或未知位置范围时，先用 read_archive 的 chapters 定点读取并提供 for_operation=propose_prose，取得当前拟写目标与真实前后关系后再生成正文；依据相关性读取已写前后文。普通顺序创作和尚未建立的独立新位置不新增固定步骤。章号不是身份。",
      input_schema: Map.put(object(fields, @common_required), "anyOf", modes)
    }
  end

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  defp string(description),
    do: %{"type" => "string", "minLength" => 1, "description" => description}

  defp creation_structure_schema do
    update_in(
      StructureTool.spec().input_schema,
      ["properties", "operations", "items", "anyOf"],
      fn modes ->
        Enum.filter(
          modes,
          &(get_in(&1, ["properties", "op", "enum"]) in [["reserve"], ["create_attach"]])
        )
      end
    )
  end

  defp validate_input(args) do
    case Enum.find(@mode_fields, &(elem(&1, 0) == args["mode"])) do
      {_mode, required, optional} ->
        required = @common_required ++ required
        allowed = required ++ @common_optional ++ optional
        missing = Enum.sort(required -- Map.keys(args))
        unexpected = Enum.sort(Map.keys(args) -- allowed)

        if missing == [] and unexpected == [],
          do: :ok,
          else: {:error, {:invalid_prose_input, %{missing: missing, unexpected: unexpected}}}

      nil ->
        {:error, :invalid_prose_mode}
    end
  end

  def prepare(args, context, author_source \\ nil) do
    with :ok <- validate_input(args),
         {:ok, basis} <-
           CreativeMaterialBasis.bind(
             context.work_id,
             context[:actual_request],
             args["used_materials"]
           ),
         {:ok, plan} <-
           prepare_prose(Map.drop(args, ["position_observation_ref", "used_materials"]), context),
         {:ok, plan} <-
           bind_prose_position(plan, context[:actual_request], args["position_observation_ref"]),
         :ok <-
           verify_position_context(context.work_id, plan, context[:actual_request], author_source),
         :ok <- CreativeMaterialRepo.verify(context.work_id, basis),
         {:ok, candidate} <- ProseCandidate.build(plan, basis) do
      {:ok, candidate}
    end
  end

  # Verbatim author content is not a new literary generation. Preserve its
  # actual author-source proof and the existing structural/version checks.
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
        if match?(%RequestIR{}, request),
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

  @doc "Bind only a complete, actually supplied target position for this candidate."
  def bind_prose_position(payload, %RequestIR{} = request, requested_ref) do
    {chapter_ref, slot_ref} = position_target(payload)

    goal = request.run[:goal] || %{}

    candidates =
      request
      |> RequestIR.usable_observations()
      |> Enum.reverse()
      |> Enum.flat_map(fn obs ->
        ref = RequestIR.Observation.identity(obs)

        case obs do
          %{
            status: "ok",
            content:
              %{"tool" => "read_archive", "facet" => "chapters", "target_ref" => target} = content,
            source_refs: [source]
          }
          when is_binary(target) ->
            source = RequestIR.json_value(source)
            explicit = content["creation_target"]

            current_goal? =
              explicit && explicit["goal_version"] == goal["version"] &&
                explicit["goal_source_ref"] == goal["source_ref"]

            basis = if current_goal?, do: explicit["basis"], else: source["position_basis"]

            if is_map(basis) and
                 (basis["object_ref"] == chapter_ref or
                    (is_binary(slot_ref) and basis["slot_ref"] == slot_ref)) and
                 (is_nil(requested_ref) or (requested_ref == ref and current_goal?)) do
              [Map.put(basis, "observation_ref", ref)]
            else
              []
            end

          _ ->
            []
        end
      end)

    case {List.first(candidates), requested_ref} do
      {%{} = basis, _} -> {:ok, Map.put(payload, "position_basis", basis)}
      {nil, nil} -> {:ok, payload}
      _ -> {:error, :prose_position_stale}
    end
  end

  def bind_prose_position(payload, _, nil), do: {:ok, payload}
  def bind_prose_position(_, _, _), do: {:error, :prose_position_stale}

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
      when mode in ["append", "replace_scope", "replace_segments"] do
    with true <- args["base_hash"] == hash || {:error, :stale_prose_base},
         true <- args["chapter_id"] == chapter.id || {:error, :chapter_not_found},
         seen = supplied_prose_refs(request, chapter),
         refs = ProseRevision.references(chapter),
         true <- refs != [] || {:error, :prose_read_required},
         {:ok, material} <- revision_material(mode, args, chapter, seen, refs) do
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

  defp revision_material("replace_segments", args, chapter, seen, _refs) do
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
          |> Map.take([:target_segment_refs, :body, :before, :scene_seq])
          |> Map.put(:item_id, "item-#{index}")
          |> NovelCommon.RequestIR.json_value()
        end)

      required = Enum.flat_map(items, & &1.target_segment_refs)
      {:ok, %{"items" => normalized, "observation_refs" => read_refs(seen, required)}}
    end
  end

  defp revision_material(mode, args, _chapter, seen, refs) do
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
  defp supplied_prose_refs(%RequestIR{supply: %{}} = request, chapter) do
    if request.run[:work_id] == chapter.work_id do
      request
      |> RequestIR.Observation.current_turn_observations()
      |> Enum.flat_map(fn
        %{
          status: status,
          content: %{
            "tool" => "read_chapter",
            "chapter_id" => id,
            "base_hash" => hash,
            "segments" => parts
          }
        } = observation
        when status in ["ok", "partial"] and id == chapter.id and hash == chapter.base_hash ->
          observation_ref = RequestIR.Observation.identity(observation)

          for %{"ref" => ref} <- parts,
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

  defp supplied_prose_refs(_, _), do: %{}

  defp read_refs(seen, required), do: required |> Enum.map(&Map.fetch!(seen, &1)) |> Enum.uniq()

  @doc "Keep the actual deterministic rejection code and specific correction feedback."
  def error_feedback({code, _} = reason) when is_atom(code), do: {error_message(reason), code}
  def error_feedback(code) when is_atom(code), do: {error_message(code), code}
  def error_feedback(reason), do: {error_message(reason), nil}

  def error_message({:invalid_prose_input, %{missing: missing, unexpected: unexpected}}) do
    "正文操作字段不符合所选 mode。缺少：#{Enum.join(missing, ", ")}；不适用：#{Enum.join(unexpected, ", ")}。按该 mode 的 schema 补齐或移除字段；chapter_seq 不是写入参数。"
  end

  def error_message({:creative_material_required, issues}) do
    details =
      Enum.map_join(issues, "；", fn {index, reason} ->
        "used_materials[#{index}]：" <> CreativeMaterialBasis.selection_error_message(reason)
      end)

    "文学材料资格不满足：#{details}。仅修正实际采用的来源，不丢弃已采用材料的依赖。"
  end

  def error_message({:structure_read_required, target}),
    do: "请先完整读取实际结构目标 #{target}，再组合正文候选的结构操作。"

  def error_message(:invalid_prose_mode),
    do: "请选择 create、append、replace_scope 或 replace_segments 中与真实创作意图一致的一项。"

  def error_message(:stale_prose_base),
    do: "目标章正文基线不匹配，或指定场已有采纳稿。请读取目标章，核对实际 base_hash 和场状态；不要凭空改用修订模式。"

  def error_message(:prose_read_required), do: "尚未读取完整目标区间，请通过 read_chapter 取得实际原文及引用。"
  def error_message(:invalid_prose_segments), do: "修订项必须绑定同一场景内连续、非重复的原文区间；不同区域分别提供 items。"

  def error_message(:invalid_prose_create),
    do: "create 的输入或拟议目标不符合首份正文契约；核对 chapter_ref、scene_ref、结构和正文。此错误不表示该章已有正文。"

  def error_message(:invalid_prose_target),
    do:
      "未找到同一目标章内的明确场对象；scene_ref 使用实际 scene:ref 或同一 structure.create_attach 定义的 local:key，不使用槽位 ref。"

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
