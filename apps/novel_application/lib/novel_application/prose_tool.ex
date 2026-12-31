defmodule NovelApplication.ProseTool do
  @moduledoc """
  Preparation of prose proposals from admitted inputs.
  Compose first-prose or revision rules, actual read coverage, position and
  selected literary material. The generic tool dispatcher only delivers
  the resulting tentative artifact.
  """

  alias NovelApplication.{
    MaterialPage,
    MaterialSource,
    ManuscriptContext,
    ChapterWork,
    ProseCreationTool,
    ProseInput,
    DraftDiscussion,
    CreativeMaterialBasis,
    ReadingProjectionService,
    SessionHistory,
    StructureTool
  }

  alias NovelCommon.RequestIR
  alias NovelDomain.{ProseCandidate, ProseCreation, ProseRevision, ProseText}
  alias NovelPersistence.{CreativeMaterialRepo, ProseRepository, WorkDecisionRepo}

  def prepare(args, context, author_source \\ nil)

  def prepare(
        %{"mode" => "replace_selection"} = args,
        %{material_reference: %{"selection" => range, "candidate_ref" => ref, "version" => hash}} =
          context,
        nil
      )
      when is_map(range) do
    with :ok <- ProseInput.validate_selection(args),
         true <- is_binary(args["body"]) || {:error, :outside_review_selection},
         {:ok, entry} <- DraftDiscussion.candidate(context, ref, hash),
         {:ok, body} <- ProseCandidate.revision_body(entry["payload"]),
         true <-
           NovelDomain.CandidateVersion.prose_hash(entry) == hash ||
             {:error, :stale_candidate_base} do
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
        entry,
        ManuscriptContext.selection_source(context[:actual_request], context.material_reference)
      )
    end
  end

  def prepare(_, %{material_reference: %{"selection" => range}}, _) when is_map(range),
    do: {:error, :outside_review_selection}

  def prepare(%{"mode" => "reuse_draft"} = args, context, nil) do
    with :ok <- ProseInput.validate_input(args),
         {:ok, payload} <- restore_trial(args["draft_ref"], context) do
      bind_trial_materials(payload, args["used_materials"], context)
    end
  end

  def prepare(%{"mode" => "revise_trial", "target_ref" => ref} = args, context, nil) do
    request = context.actual_request

    with {:ok, payload} <- restore_trial(ref, context),
         {:ok, body} <- ProseCandidate.revision_body(payload) do
      hash = ProseCandidate.body_hash(body)

      seen =
        for %{content: %{"draft_ref" => ^ref, "segments" => segments}} = page <-
              RequestIR.Observation.current_turn_observations(request),
            page.status in ["ok", "partial"],
            RequestIR.Observation.source_version(page) == hash,
            %{"ref" => part} <- segments,
            do: part

      revise_trial(payload, args, seen, context)
    end
  end

  def prepare(%{"mode" => mode} = args, context, nil)
      when mode in ["revise_candidate_segments", "replace_candidate", "retitle_candidate"] do
    with {:ok, entry} <-
           DraftDiscussion.candidate(context, args["candidate_ref"], args["candidate_base_hash"]),
         do: prepare_bound(args, context, entry)
  end

  def prepare(%{"mode" => mode}, _context, _source)
      when mode in ["revise_candidate_segments", "replace_candidate", "retitle_candidate"],
      do: {:error, :candidate_revision_unavailable}

  def prepare(args, context, _author_source) do
    with :ok <- DraftDiscussion.check_base(context, args),
         :ok <- ProseInput.validate_proposal(args),
         {:ok, basis} <-
           CreativeMaterialBasis.bind_used(
             context.work_id,
             context[:actual_request],
             args["used_materials"]
           ),
         {:ok, plan} <-
           prepare_prose(Map.drop(args, ["used_materials", "working_design_ref"]), context),
         {:ok, plan, design_basis} <- ChapterWork.bind(args, plan, context),
         basis = Enum.uniq(basis ++ design_basis),
         {:ok, plan} <- bind_prose_position(plan, context[:actual_request]),
         :ok <-
           verify_position_context(context.work_id, plan, context[:actual_request]),
         :ok <- CreativeMaterialRepo.verify(context.work_id, basis),
         {:ok, candidate} <- ProseCandidate.build(plan, basis) do
      {:ok, candidate}
    end
  end

  defp prepare_bound(args, context, entry, selection \\ nil) do
    with :ok <- DraftDiscussion.check_base(context, args),
         :ok <- ProseInput.validate_input(args),
         {:ok, basis} <-
           CreativeMaterialBasis.bind_used(
             context.work_id,
             context[:actual_request],
             args["used_materials"]
           ),
         {:ok, candidate} <-
           prepare_candidate_revision(args, entry, context[:actual_request], basis, selection),
         :ok <- CreativeMaterialRepo.verify(context.work_id, candidate["material_basis"]),
         :ok <-
           ReadingProjectionService.verify_prose_position(
             context.work_id,
             candidate["position_basis"]
           ) do
      {:ok, candidate}
    end
  end

  @doc "只把准备成功的事实交还主循环。沿原生调用取原文，不生成可采纳稿或复制正文。"
  def trial(args, call_id, context) do
    with {:ok, payload} <- prepare(args, context),
         {:ok, _body} <- ProseCandidate.revision_body(payload) do
      ref = RequestIR.Observation.identity(%{type: "observation", call_id: call_id})
      goal = Map.take(context.actual_request.run.goal, ~w(source_ref version))

      {:ok,
       %{
         call_id: call_id,
         status: "ok",
         source_refs: [],
         versions: RequestIR.Observation.version_binding(call_id, trial_version(payload)),
         content:
           Map.merge(
             %{
               "material_kind" => "internal_prose",
               "draft_ref" => ref,
               "draft_goal" => goal,
               "summary" =>
                 "已内部试写，尚未交稿。可用 read_delivery 的 draft_ref 读这一版。修改用 revise_prose，原样准备交出用 reuse_draft。"
             },
             trial_position(payload, goal, ref)
           )
       }}
    end
  end

  defp trial_position(
         %{
           "mode" => "create",
           "chapter_target" => %{"kind" => kind} = target,
           "structure" => structure
         } = payload,
         goal,
         ref
       )
       when kind not in ["chapter", "reserved_chapter", "chapter_slot"] do
    signature = ProseCreationTool.structure_signature(structure)

    if is_binary(signature) and is_binary(goal["source_ref"]) and is_integer(goal["version"]) do
      %{
        "creation_target" => %{
          "observation_ref" => ref,
          "goal_version" => goal["version"],
          "goal_source_ref" => goal["source_ref"],
          "position_label" =>
            if(payload["chapter_seq_complete"], do: "第#{payload["chapter_seq"]}章", else: "拟建章"),
          "title" => payload["chapter_title"],
          "chapter_target" => ProseCreation.chapter_target_identity(target),
          "structure_signature" => signature,
          "expected_chapter_seq" => payload["expected_chapter_seq"]
        }
      }
    else
      %{}
    end
  end

  defp trial_position(_, _, _), do: %{}

  # 新建章场仅在交付时保留拟建标识。原调用绑定目标，复算时核实既有位置、底稿与取材。
  defp trial_version(payload) do
    basis =
      Map.take(
        payload,
        ~w(mode body join base_hash material_basis revision_of position_basis working_design chapter_target expected_chapter_seq)
      )

    MaterialPage.version({basis, get_in(payload, ["structure", "basis"])})
  end

  defp restore_trial(ref, %{work_id: work, actual_request: request} = context) do
    with true <- request.run.work_id == work,
         {:ok, input, version, historical} <- SessionHistory.prose_trial(request, ref),
         {:ok, payload} <- prepare(input, %{context | actual_request: historical}),
         true <- trial_version(payload) == version do
      {:ok, payload}
    else
      {:error, _} = error -> error
      _ -> {:error, :trial_unavailable}
    end
  end

  def revise_reviewed(payload, {chapter, refs}, args, context) do
    positions = ProseRevision.references(chapter)

    with {:ok, changes} <- revision_items(args["items"], positions, MapSet.new(refs)),
         {:ok, revised} <- ProseRevision.apply(chapter, changes),
         true <- revised != chapter || {:error, :candidate_revision_no_change} do
      prefix = byte_size(chapter) - byte_size(payload["body"])
      replacement = binary_part(revised, prefix, byte_size(revised) - prefix)
      revised_candidate(Map.put(payload, "body", replacement), args["used_materials"], context)
    end
  end

  def verify_prepared(work, payload, request) do
    with :ok <- verify_position_context(work, payload, request),
         :ok <- verify_revision_source(work, payload["revision_of"], request.run.session_id),
         do: ProseRepository.confirmation_qualification(work, payload)
  end

  defp verify_revision_source(
         work,
         %{"artifact_ref" => ref, "base_hash" => hash, "source_turn_ref" => turn},
         session
       ) do
    case DraftDiscussion.candidate(%{work_id: work, session_id: session}, ref, hash) do
      {:ok, %{"pending" => true, "source_turn_ref" => ^turn}} -> :ok
      _ -> {:error, :stale_candidate_base}
    end
  end

  defp verify_revision_source(_, nil, _), do: :ok

  def review_body(
        work,
        %{"mode" => "create", "body" => body, "chapter_id" => chapter, "scene_id" => scene} =
          payload
      ) do
    if ("chapter:" <> chapter) in (get_in(payload, ["structure", "created_objects"]) || []) do
      {:ok, body}
    else
      case ReadingProjectionService.chapter_content(chapter, work) do
        {:ok, %{has_prose: false}} ->
          {:ok, body}

        {:ok, %{scenes: scenes}} ->
          if Enum.any?(scenes, &(&1.id == scene and not &1.has_prose)) do
            parts =
              Enum.map(scenes, &if(&1.id == scene, do: Map.put(&1, :content, body), else: &1))

            {:ok, ProseText.join(parts)}
          else
            {:error, :prose_review_full_chapter_unavailable}
          end

        _ ->
          {:error, :prose_review_full_chapter_unavailable}
      end
    end
  end

  def review_body(work, %{"chapter_id" => id, "base_hash" => base} = payload) do
    case ReadingProjectionService.chapter_content(id, work) do
      {:ok, %{base_hash: ^base, has_prose: true} = before} ->
        review_revision(before, payload)

      _ ->
        {:error, :prose_review_full_chapter_unavailable}
    end
  end

  def review_body(_, _), do: {:error, :prose_review_full_chapter_unavailable}

  defp review_revision(before, %{"mode" => "append"} = payload),
    do: {:ok, ProseRevision.preview(before, ProseRevision.append(before, payload))}

  defp review_revision(before, %{"mode" => "replace_segments", "items" => items}) do
    with {:ok, documents} <- ProseRevision.apply(before, items),
         do: {:ok, ProseRevision.preview(before, documents)}
  end

  defp review_revision(_, %{"mode" => "replace_scope", "body" => body}), do: {:ok, body}

  defp review_revision(_, %{"mode" => "format_only", "formatting_preview" => preview}),
    do: {:ok, preview}

  defp bind_trial_materials(payload, sources, context) do
    with {:ok, payload} <- bind_prose_position(payload, context.actual_request),
         {:ok, candidate} <- revised_candidate(payload, sources, context),
         :ok <- verify_prepared(context.work_id, candidate, context.actual_request) do
      {:ok, candidate}
    end
  end

  defp revised_candidate(payload, sources, context) do
    with {:ok, extra} <-
           CreativeMaterialBasis.bind_used(context.work_id, context.actual_request, sources),
         do: ProseCandidate.build(payload, Enum.uniq(payload["material_basis"] ++ extra))
  end

  defp revise_trial(payload, %{"items" => items, "used_materials" => sources}, seen, context) do
    with {:ok, body} <- ProseCandidate.revision_body(payload),
         {:ok, changes} <- revision_items(items, ProseRevision.references(body), MapSet.new(seen)),
         {:ok, revised} <- ProseRevision.apply(body, changes),
         true <- revised != body || {:error, :candidate_revision_no_change} do
      bind_trial_materials(Map.put(payload, "body", revised), sources, context)
    end
  end

  defp revision_items(items, positions, seen) do
    Enum.reduce_while(items, {:ok, []}, fn item, {:ok, changes} ->
      start = Enum.find_index(positions, &(&1 == item["ref"]))
      finish = Enum.find_index(positions, &(&1 == (item["end_ref"] || item["ref"])))

      if is_integer(start) and is_integer(finish) and start <= finish do
        refs = Enum.slice(positions, start..finish)

        if Enum.all?(refs, &MapSet.member?(seen, &1)) do
          operation =
            item["operation"] || if(item["end_ref"], do: "replace_range", else: "replace_text")

          change = %{
            "operation" => operation,
            "target_segment_refs" => refs,
            "body" => item["body"]
          }

          {:cont, {:ok, [change | changes]}}
        else
          {:halt, {:error, :trial_read_required}}
        end
      else
        {:halt, {:error, :trial_read_required}}
      end
    end)
    |> case do
      {:ok, changes} -> {:ok, Enum.reverse(changes)}
      error -> error
    end
  end

  def read_candidate(%{"draft_ref" => ref} = args, call_id, context) do
    with true <-
           Map.keys(args) -- ["draft_ref", "offset", "view"] == [] ||
             {:error, :invalid_prose_input},
         {:ok, payload} <- restore_trial(ref, context),
         {:ok, body} <- ProseCandidate.revision_body(payload),
         hash = ProseCandidate.body_hash(body),
         {:ok, page, content} <-
           read_page(
             {:body, body},
             Map.get(args, "offset", 0),
             hash,
             payload["chapter_title"],
             Map.get(args, "view", "content")
           ) do
      {:ok,
       Map.merge(page, %{
         call_id: call_id,
         source_refs: [],
         versions: RequestIR.Observation.version_binding(call_id, hash),
         content:
           Map.merge(content, %{
             "tool" => "read_delivery",
             "material_kind" => "internal_prose_page",
             "draft_ref" => ref,
             "summary" =>
               "本次内部稿，尚未交付。修改用 revise_prose，原样准备交出用 reuse_draft。" <>
                 if(args["view"] == "ending", do: "这里只是实际末尾，不算读全。", else: "")
           })
       })}
    end
  end

  @doc "Read the original proposal without inventing a chapter or granting write coordinates."
  def candidate_observation(entry, call_id, offset, view \\ "content") do
    with {:ok, material, version} <- MaterialSource.candidate_material(entry),
         {:ok, page, content} <- read_page(material, offset, version, entry["title"], view) do
      ref = "artifact:" <> entry["artifact_id"]

      {:ok,
       Map.merge(page, %{
         call_id: call_id,
         source_refs: [%{ref: ref, label: entry["title"]}],
         versions: RequestIR.Observation.version_binding(call_id, version),
         content:
           Map.merge(content, %{
             "tool" => "read_delivery",
             "artifact_ref" => ref,
             "view" => view,
             "decision_state" => NovelDomain.AuthorActionInput.delivery_state(entry),
             "artifact_type" => entry["artifact_type"],
             "chapter_title" => entry["payload"]["chapter_title"],
             "editable_chapter_title" =>
               if(entry["pending"] == true, do: ProseCreation.new_chapter_title(entry["payload"])),
             "edit_source" => entry["edit_source"],
             "source_session_id" => entry["source_session_id"],
             "source_turn_ref" => entry["source_turn_ref"],
             "source_tool_result_ref" => entry["source_tool_result_ref"]
           })
           |> Map.merge(Map.take(entry, ~w(revision_source)))
       })}
    end
  end

  # Selection is a separate bounded read, never a page of the entire body.
  # Actual editable range stays in ManuscriptContext's author-source proof.
  def selection_observation(entry, review, call_id, offset) do
    ref = "artifact:" <> entry["artifact_id"]

    with %{"candidate_ref" => ^ref, "version" => hash, "selection" => %{} = range} <- review,
         {:ok, body} <- ProseCandidate.revision_body(entry["payload"]),
         true <- NovelDomain.CandidateVersion.prose_hash(entry) == hash,
         {:ok, selected, _} <- DraftDiscussion.selected_text(body, range),
         {:ok, page} <- ProseRevision.page(selected, offset) do
      span = ProseRevision.selection(body, range)

      version =
        MaterialPage.version({ref, hash, Map.take(range, ~w(start_byte end_byte))})

      text = Enum.map_join(page.segments, & &1.text)

      {:ok,
       %{
         call_id: call_id,
         status: if(offset == 0 and is_nil(page.next_offset), do: "ok", else: "partial"),
         source_refs: [],
         versions: RequestIR.Observation.version_binding(call_id, version),
         coverage: %{
           "kind" => "selection_character_range",
           "offset" => offset,
           "returned" => (page.next_offset || page.total_chars) - offset,
           "total" => page.total_chars
         },
         next_offset: page.next_offset,
         content: %{
           "tool" => "read_delivery",
           "artifact_ref" => ref,
           "view" => "selection",
           "material_kind" => "delivery_selection",
           "title" => entry["title"],
           "selected_range" => Map.take(range, ~w(start_byte end_byte)),
           "selected_text" => text,
           "prefix" => if(offset == 0, do: span.prefix, else: nil),
           "suffix" => if(is_nil(page.next_offset), do: span.suffix, else: nil),
           "summary" => "作者圈定的实际原字。prefix、suffix 仅供理解，不扩大修改范围；不是整稿读页。"
         }
       }}
    else
      _ -> {:error, :outside_review_selection}
    end
  end

  defp read_page(material, offset, version, title, "content"),
    do: candidate_page(material, offset, version, title)

  defp read_page({:body, body} = material, 0, version, title, "ending") do
    with {:ok, page, content} <-
           candidate_page(material, ProseRevision.ending_offset(body), version, title) do
      {:ok, page, Map.put(content, "summary", "读到《#{title}》的实际末尾，不作为整稿阅读覆盖。")}
    end
  end

  defp read_page(_, _, _, _, _), do: {:error, :invalid_delivery_read}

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
         "summary" => "已交付局部试稿《#{title}》。before 为交付时的原文，body 为拟改文字。当前正文另查。"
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
         "summary" => "交付正文原件《#{title}》。"
       }}
    end
  end

  @doc "Derive a candidate using current source, actual selected observation pages and the unchanged execution plan."
  def prepare_candidate_revision(args, entry, request, basis),
    do: prepare_candidate_revision(args, entry, request, basis, nil)

  defp prepare_candidate_revision(
         args,
         entry,
         %RequestIR{supply: %{}} = request,
         basis,
         selection
       ) do
    with :ok <- ProseInput.validate_input(args),
         true <-
           entry["work_id"] == request.run[:work_id] || {:error, :candidate_revision_unavailable},
         true <-
           (entry["pending"] == true and entry["artifact_type"] == "prose_fragment") ||
             {:error, :candidate_revision_unavailable},
         true <-
           args["candidate_ref"] == "artifact:" <> entry["artifact_id"] ||
             {:error, :candidate_revision_unavailable},
         payload = entry["payload"],
         {:ok, original} <- ProseCandidate.revision_body(payload),
         hash = NovelDomain.CandidateVersion.prose_hash(entry),
         true <- hash == args["candidate_base_hash"] || {:error, :stale_candidate_base},
         seen = supplied_candidate_refs(request, entry, hash, args["mode"]),
         true <-
           (args["mode"] != "retitle_candidate" or basis == []) || {:error, :invalid_prose_input},
         {:ok, revised, refs} <- candidate_change(args, payload, original, seen, selection) do
      plan =
        revised
        |> Map.drop(["origin", "author_source"])
        |> Map.put(
          "revision_of",
          %{
            "artifact_ref" => args["candidate_ref"],
            "edit_source" => entry["edit_source"],
            "base_hash" => hash,
            "source_session_id" => entry["source_session_id"],
            "source_turn_ref" => entry["source_turn_ref"],
            "source_tool_result_ref" => entry["source_tool_result_ref"],
            "observation_refs" => refs
          }
          |> with_selection_source(selection)
        )

      materials =
        if args["mode"] == "retitle_candidate" do
          payload["material_basis"]
        else
          CreativeMaterialBasis.revision(
            payload["material_basis"],
            entry["source_session_id"],
            basis,
            WorkDecisionRepo.withdrawn_dependencies(entry["work_id"], payload)
          )
        end

      ProseCandidate.build(plan, materials)
    end
  end

  defp prepare_candidate_revision(_, _, _, _, _), do: {:error, :candidate_read_required}

  defp with_selection_source(revision, nil), do: revision

  defp with_selection_source(revision, source),
    do:
      Map.put(
        revision,
        "author_selection",
        Map.take(source, ~w(author_source_ref start_byte end_byte))
      )

  # 只改新章题名不要求逐字重读或重传正文。读取任一实际原件页提供精确身份与版本，
  # 领域函数核定确实是本稿创建的章；其他字段与原始依据不变。
  defp candidate_change(
         %{"mode" => "retitle_candidate", "chapter_title" => title},
         payload,
         _original,
         seen,
         nil
       ) do
    with true <- map_size(seen) > 0 || {:error, :candidate_read_required},
         true <- title != payload["chapter_title"] || {:error, :candidate_revision_no_change},
         {:ok, revised} <- ProseCreation.retitle(payload, title) do
      {:ok, revised, seen |> Map.values() |> Enum.uniq() |> Enum.sort()}
    end
  end

  defp candidate_change(args, payload, original, seen, selection) do
    with {:ok, body, refs} <- candidate_replacement(args, original, seen, selection),
         true <- body != original || {:error, :candidate_revision_no_change} do
      {:ok, Map.put(payload, "body", body), refs}
    end
  end

  defp candidate_replacement(
         %{"mode" => "revise_candidate_segments", "items" => items},
         original,
         seen,
         selection
       ) do
    required = Enum.flat_map(items, & &1["target_segment_refs"])
    read = Enum.filter(required, &Map.has_key?(seen, &1))

    # A selection is supplied exclusively by prepare/3's strict, application
    # calculated range. Ordinary segment revisions still require real pages.
    qualified =
      read == required or
        (match?(%{"author_source_ref" => "author_input:" <> _}, selection) and length(items) == 1)

    with {:ok, body} <- ProseRevision.apply(original, items),
         true <- qualified || {:error, :candidate_read_required} do
      {:ok, body, read_refs(seen, read)}
    end
  end

  defp candidate_replacement(
         %{"mode" => "replace_candidate", "body" => body},
         original,
         seen,
         nil
       ) do
    required = ProseRevision.references(original)

    with true <- ProseText.present?(body) || {:error, :empty_prose},
         true <-
           Enum.all?(required, &Map.has_key?(seen, &1)) || {:error, :candidate_read_required} do
      {:ok, body, read_refs(seen, required)}
    end
  end

  defp supplied_candidate_refs(request, entry, hash, mode) do
    ref = "artifact:" <> entry["artifact_id"]

    request
    |> RequestIR.Observation.current_turn_observations()
    |> Enum.flat_map(fn
      %{
        status: status,
        content: %{
          "tool" => "read_delivery",
          "artifact_ref" => ^ref,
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
             RequestIR.Observation.source_version(observation) == hash and
             (mode != "replace_candidate" or
                Map.get(observation.content, "view", "content") == "content") do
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
  defp verify_position_context(_work_id, %{"mode" => "format_only"}, _request), do: :ok

  defp verify_position_context(work_id, payload, request) do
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

  @doc "Match the resolved chapter before binding position evidence. Material reads never change the target."

  def bind_prose_position(payload, %RequestIR{supply: %{}} = request) do
    {chapter_ref, slot_ref} = position_target(payload)
    target = SessionHistory.supplied_creation_target(request, request)
    matches = is_map(target) and position_matches?(target["basis"], chapter_ref, slot_ref)

    cond do
      is_map(target) and target["stale"] == true ->
        {:error, :prose_target_stale}

      is_map(target) and is_map(target["chapter_target"]) ->
        bind_prospective_position(payload, target)

      is_map(target) and not matches ->
        expected = target["basis"]["object_ref"] || target["basis"]["slot_ref"]
        {:error, {:prose_target_conflict, {expected, chapter_ref}}}

      payload["mode"] == "format_only" ->
        {:ok, payload}

      matches ->
        basis = Map.put(target["basis"], "observation_ref", target["observation_ref"])
        {:ok, Map.put(payload, "position_basis", basis)}

      true ->
        basis = observed_position(request, chapter_ref, slot_ref)
        {:ok, if(basis, do: Map.put(payload, "position_basis", basis), else: payload)}
    end
  end

  def bind_prose_position(payload, _), do: {:ok, payload}

  defp bind_prospective_position(payload, target) do
    expected = target["expected_chapter_seq"]

    cond do
      payload["mode"] != "create" or
          ProseCreation.chapter_target_identity(payload["chapter_target"]) !=
            target["chapter_target"] ->
        {:error,
         {:prose_target_conflict,
          {target["position_label"], payload["chapter_title"] || payload["chapter_id"]}}}

      target["structure_signature"] != ProseCreationTool.structure_signature(payload["structure"]) ->
        {:error, :prose_target_stale}

      is_integer(expected) and
          (not payload["chapter_seq_complete"] or payload["chapter_seq"] != expected) ->
        {:error, :prose_target_stale}

      is_integer(expected) ->
        {:ok, Map.put(payload, "expected_chapter_seq", expected)}

      true ->
        {:ok, payload}
    end
  end

  defp observed_position(request, chapter_ref, slot_ref) do
    request
    |> RequestIR.Observation.usable_observations()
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

  defp position_matches?(%{"object_ref" => ref}, chapter_ref, _) when is_binary(ref),
    do: ref == chapter_ref

  defp position_matches?(basis, _, slot_ref),
    do: is_binary(slot_ref) and basis["slot_ref"] == slot_ref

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
         true <- refs != [] || missing_revision(chapter, request),
         {:ok, material} <- revision_material(mode, args, chapter, seen, refs, request) do
      {:ok,
       prose_identity(chapter)
       |> Map.merge(material)
       |> Map.put_new("mode", mode)}
    end
  end

  def prepare_revision(_args, _chapter, _request), do: {:error, :invalid_prose_mode}

  defp missing_revision(%{reachable: true, scene_positions: []} = chapter, request) do
    case ProseCreationTool.qualify_prior(chapter.work_id, chapter, request) do
      {:ok, _} -> {:error, {:prose_creation_required, "chapter:" <> chapter.id}}
      error -> error
    end
  end

  defp missing_revision(_, _), do: {:error, :prose_read_required}

  defp prose_identity(chapter) do
    %{
      "chapter_id" => chapter.id,
      "chapter_seq" => chapter.seq,
      "chapter_seq_complete" => Map.get(chapter, :chapter_seq_complete, false),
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

  defp revision_material(
         "replace_scope",
         %{"scene_replacements" => replacements},
         chapter,
         seen,
         refs,
         request
       ) do
    with true <- Enum.all?(refs, &Map.has_key?(seen, &1)) || {:error, :prose_read_required},
         {:ok, items} <- ProseRevision.whole_chapter_items(chapter, replacements),
         {:ok, plan} <-
           revision_material(
             "replace_segments",
             %{"items" => items},
             chapter,
             seen,
             refs,
             request
           ) do
      {:ok, Map.merge(plan, %{"mode" => "replace_segments", "revision_scope" => "whole_chapter"})}
    end
  end

  defp revision_material(mode, args, chapter, seen, refs, _request) do
    required = if mode == "append", do: [List.last(refs)], else: refs

    cond do
      mode == "replace_scope" and length(ProseText.sections(chapter.scenes)) != 1 ->
        {:error, :multi_scene_scope_required}

      not ProseText.present?(args["body"]) or not is_nil(args["items"]) ->
        {:error, :empty_prose}

      not Enum.all?(required, &Map.has_key?(seen, &1)) ->
        {:error, :prose_read_required}

      true ->
        plan = %{"body" => args["body"], "observation_refs" => read_refs(seen, required)}
        {:ok, if(mode == "append", do: Map.put(plan, "join", "paragraph"), else: plan)}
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

  # Only compare explicit destinations. A draft reference is resolved after the selection returns.
  def batch_target_conflict(%{"mode" => mode}, _)
      when mode in [
             "revise_candidate_segments",
             "replace_candidate",
             "retitle_candidate",
             "replace_selection"
           ],
      do: nil

  def batch_target_conflict(args, refs) do
    destination =
      case args do
        %{"chapter_id" => id} -> "chapter:" <> id
        %{"target" => %{"chapter_ref" => ref}} -> ref
        %{"target" => %{"slot_ref" => ref}} -> ref
        _ -> nil
      end

    if selected = Enum.find(refs, &(&1 != destination)),
      do: {:prose_target_conflict, {selected, destination}}
  end

  @doc "Keep the actual deterministic rejection code and specific correction feedback."
  def error_feedback({code, _} = reason) when is_atom(code), do: {error_message(reason), code}
  def error_feedback(code) when is_atom(code), do: {error_message(code), code}
  def error_feedback(reason), do: {error_message(reason), nil}

  def error_message({:prose_target_conflict, {selected, actual}}) do
    "未生成正文稿。拟写位置为 #{selected}，本次提交为 #{actual || "尚未核定的位置"}。请按作者要求核对，读准目标章底稿后再提。若需换章，先单独用 read_archive 的 chapters 显式定位已有章或拟写位置，收到实际位置后再提交。"
  end

  def error_message({:candidate_version_required, choices}),
    do: "同稿有手改。核对作者所指的版本，传 candidate_base_hash，不能猜用原稿或最近一次编辑。" <> Enum.join(choices, "；")

  def error_message(:working_design_unavailable), do: "工作设计引用与本次实际供应或拟写章不符。回查对应设计/章位，或者省略引用直接交稿。"
  def error_message(:trial_unavailable), do: "本次没有可复核的这份内部稿。按当前委托、底稿和材料重新准备。"

  def error_message(:invalid_delivery_read),
    do: "未读取。请选本次提供的实际原件和版本；查找用 search_deliveries，续读只传 cursor。不能根据失败推断原稿不存在。"

  def error_message(:trial_read_required),
    do: "先用 read_delivery 的 draft_ref 读取这份内部稿的对应段落，再用 reuse_draft 修改。"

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

  def error_message(reason)
      when reason in [:creative_material_required, :creative_material_stale],
      do: CreativeMaterialBasis.error_message(reason)

  def error_message({:structure_kind_mismatch, _} = reason),
    do: StructureTool.kind_error_message(reason)

  def error_message({:structure_read_required, target}),
    do: "请先完整读取实际结构目标 #{target}，再组合正文候选的结构操作。"

  def error_message(:invalid_prose_mode),
    do: "请选择与真实创作意图及目标一致的正文操作 mode；沿既有交付稿使用原稿修订，不使用正式章场引用。"

  def error_message(:stale_prose_base),
    do: "目标章正文基线不匹配，或指定场已有正式正文。请读取目标章，核对实际 base_hash 和场状态；不要凭空改用修订模式。"

  def error_message({:prose_creation_required, ref}),
    do:
      "已读空章，没有可修订的正文。用 mode=create，target.kind=empty_chapter，target.chapter_ref=#{ref}，在 target 中填已读 base_hash 和 scene_title，保留原章。"

  def error_message(:prose_read_required), do: "尚未读取完整目标区间，请通过 read_chapter 取得实际原文及引用。"

  def error_message(:invalid_formatting_plan),
    do: "排版计划必须选择本次实际提供的不同换行边界，行数仅允许 0、1、2；不能提交替换字句。"

  def error_message(:formatting_read_required),
    do: "请用 read_chapter(formatting=true) 读取完整当前章及所选换行边界，不可使用未供应的边界。"

  def error_message(:formatting_no_change), do: "所选分隔已经符合计划，没有实际排版变化，未生成候选。"

  def error_message(:multi_scene_scope_required),
    do:
      "目标章含多个已有正文的场。整章改写用 scene_replacements 为 read_chapter 的每个 prose_sections.scene_ref 提供完整新正文，应用保留原场身份与次序。不要用一个 body 把多场合并。若作者明确要求改结构，另行核定结构变更。"

  def error_message(:invalid_scene_replacements),
    do: "整章改写必须覆盖 read_chapter 返回的全部 prose_sections，每个已有正文的场只给一次 scene_ref 和非空完整新正文，不添加新场，也不改空位。"

  def error_message(:invalid_prose_segments),
    do:
      "修订项须绑定同场连续、非重复实际引用并明确 operation。replace_text 仅选择 t 文字引用且新文字不含 CR/LF；需改变分隔或删除范围时选择 replace_range 和实际范围。不同区域分别提交。"

  def error_message(:invalid_prose_create), do: "首稿目标或正文有误，请核对 target 与 body。"
  def error_message(:invalid_creation_target), do: "请按 target.kind 指定一个创作位置及其对应字段。"
  def error_message(:work_not_empty), do: "作品已有结构，请重读 structure 后明确已有卷、章或空位。"
  def error_message(:volume_position_changed), do: "前卷已不是末卷，或所选卷并非空卷。请重读 structure 核实。"

  def error_message(:chapter_position_changed),
    do: "拟写位置未成立。请按实际章序或卷内相邻关系重新核定；顺序新章不能跨过未知章位，插章必须指明同卷相邻两章。"

  def error_message(:chapter_slot_unavailable), do: "章位不存在或已占用，请重读 structure 核对真实空位。"

  def error_message(:chapter_not_empty),
    do: "所选章已有正文或场位置，不能自动覆盖或另建同号章。请核对已有章，按作者意图选择确切的修订或其他新章位置。"

  def error_message(:invalid_prose_target),
    do: "请按实际目录或 read_chapter 回执选择当前目标。要修改待确认稿，先 read_delivery。"

  def error_message(:candidate_revision_unavailable),
    do: "未找到当前可修订的交付正文。已有正式结果时按当前正文或新方案处理；结构化替换项不属于普通正文稿。"

  def error_message(:stale_candidate_base),
    do: "未能核实所指候选正文版本。请重新读取 read_delivery，核对作者所指底稿及实际版本后再提交。"

  def error_message(:candidate_read_required),
    do: "请先在本轮 read_delivery 读取确切候选和实际选段；整稿替换须读全同一版本。"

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
  def error_message(:prose_target_stale), do: "拟写目标或实际位置依据已经失效。请按当前作者委托重新定位，不能改投其他章。"
  def error_message(:invalid_prose_candidate), do: "正文候选缺少当前契约所需的实际依据，请重新提出。"

  def error_message(code) when is_atom(code),
    do: "正文候选未能形成：#{code}。请核对实际目标、读取依据及操作契约。"

  def error_message(_), do: "正文候选未能形成；无法核定具体原因。"
end
