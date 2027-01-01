defmodule NovelApplication.OutlineTool do
  @moduledoc """
  大纲候选的实际工具适配：由领域字段派生 schema，核实际已供给材料，
  组合已验证的候选计划。不直接写入作品，也不持有独立裁决状态。
  """
  alias NovelDomain.{Outline, OutlineProposal, ProseCreation}
  alias NovelApplication.CreativeMaterialBasis

  alias NovelApplication.{
    DeliveryRead,
    ManuscriptContext,
    QuestionInput,
    StructureTool,
    WorkArchiveService
  }

  alias NovelPersistence.WorkArchiveRepo
  alias NovelApplication.ArchiveReadBasis

  def spec(can_confirm, scope) do
    %{
      name: "propose_outline",
      schema_version: "propose_outline/v13",
      description:
        "整卷分章大纲用 volume_plan，和其他设计或目录操作分开提交。卷名放在 volume_plan.title，chapters 按序只放每章内容，序号由应用显示。修订待定整卷稿时沿作者指定版。未随本次发言附上整卷时，先用 read_delivery 读全所指版本。只填本次给出的 base_delivery_ref 和 changes 中需要改变的章，未改章由应用保留。大纲交付的确认意图按本次实际 request_confirmation 参数声明填写。main_outline 提交全书大纲，target_ref 用本次声明的唯一值。改待定全书稿时用 read_delivery 按 artifact:ref 读作者指定原件，保留未改部分，按相对正式大纲的完整变更重交一稿。designs 按真实 volume_blueprint/chapter 对象引用修改卷蓝图、章纲和细纲，纯设计不创建位置。只有作者明确要求独立结构变化时才组合 structure，读完整结构后才提供该字段；写章正文不先组合目录操作。其操作复用 propose_structure；同稿新建对象用 local:key 引用设计目标。修改已有设计前先完整读取实际 outline 材料；首次确无整书大纲由应用核定真实缺席，无需额外读取。结构变更先读取 structure 材料。名称与位置分别由 rename_object 和位置操作表达，不传旧章号或推断父级，不改正文。需要为本次整章创作准备临时设计时使用 prepare_chapter_work，不在正式大纲提案中混合工作设计。",
      input_schema: schema(scope) |> QuestionInput.with_confirmation(can_confirm)
    }
  end

  def prepare(work_id, args, request) do
    with {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(work_id),
         do: prepare_snapshot(snapshot, args, request)
  end

  def prepare_snapshot(snapshot, args, request) do
    case OutlineProposal.prepare(snapshot, args) do
      {:ok, :no_change} ->
        {:ok, :no_change}

      {:ok, %{payload: payload} = plan} ->
        with {:ok, basis} <- bind_basis(snapshot, payload["basis"], request),
             {:ok, structure} <- bind_structure(snapshot, payload["structure"], request) do
          payload = Map.put(payload, "basis", basis)
          payload = if structure, do: Map.put(payload, "structure", structure), else: payload
          {:ok, %{plan | payload: payload}}
        end

      error ->
        error
    end
  end

  defp bind_structure(_, nil, _), do: {:ok, nil}

  defp bind_structure(snapshot, structure, request) do
    with {:ok, basis} <- StructureTool.bind_basis(snapshot, structure["basis"], request),
         do: {:ok, Map.put(structure, "basis", basis)}
  end

  defp schema(scope) do
    volume =
      object(%{"target_ref" => string(), "blueprint" => object(design_fields(:volume))}, [
        "target_ref",
        "blueprint"
      ])

    chapter =
      object(
        %{
          "target_ref" => string(),
          "summary" => nullable(string()),
          "plan_direction" => object(design_fields(:chapter))
        },
        ["target_ref"]
      )

    fields = %{
      "volume_plan" => plan_schema(),
      "title" => Map.put(string(), "description", "候选的展示标题，不改变正式设计内容"),
      "designs" => array(%{"anyOf" => [volume, chapter]}),
      "structure" => StructureTool.operation_schema()
    }

    if Map.get(scope, :work_id) do
      target = enum([Outline.main_ref(scope)])
      main = object(Map.put(design_fields(:main), "target_ref", target), ["target_ref"])
      object(Map.put(fields, "main_outline", main))
    else
      object(fields)
    end
  end

  @doc "The working chapter design is preparation, not a proposal for formal outline adoption."
  def working_spec do
    %{
      name: "prepare_chapter_work",
      schema_version: "prepare_chapter_work/v3",
      description:
        "按需为一整章组织目标、冲突、情绪与相互承接的文学场景。新章可按明确章序或实际相邻位置定位，应用核定；已有章按实际 read_chapter 取得底稿。先想清这一章要发生什么。卷章暂名可省略，不用为定位起名。已有卷章沿用原名。填写 target、design 和 used_materials（未采用已读材料填 []）。不创建卷章场，不产生正式交付，不改变正式大纲。成功回执的 working_design_ref 可用于同一章 propose_prose 随稿保留工作设计；直接交稿也合法。与正式大纲提案分开。",
      input_schema: working_schema()
    }
  end

  defp working_schema do
    targets =
      NovelApplication.ProseInput.creation_target_schema(
        Enum.reject(ProseCreation.chapter_target_fields(), &(elem(&1, 0) == "opening")),
        :position
      )["anyOf"] ++
        [
          %{"type" => "integer", "minimum" => 1, "description" => "明确的全书章号"},
          %{"type" => "string", "const" => "opening", "description" => "空书开篇"},
          %{"type" => "string", "const" => "next", "description" => "已核定的接写位置"}
        ]

    design =
      text_fields(Outline.fields(:chapter) ++ ["summary"])
      |> Map.put(
        "scene_plans",
        array(
          object(text_fields(Outline.fields(:scene)) |> Map.put("title", string()), ["title"])
        )
      )

    object(
      %{
        "target" => %{"oneOf" => targets},
        "chapter_title" => Map.put(string(), "description", "仅拟建新章时按需暂拟章名；未想好可省略。"),
        "volume_title" => Map.put(string(), "description", "仅空书开篇或另开新卷时按需暂拟卷名。"),
        "design" => object(design),
        "used_materials" => CreativeMaterialBasis.selection_schema()
      },
      ~w(target design used_materials)
    )
  end

  defp plan_schema do
    object(
      %{
        "title" => string(),
        "chapters" => array(string()),
        "target_ref" => Map.put(string(), "description", "只在重写已正式写入的整卷规划时传入实际 volume_plan: 引用")
      },
      ~w(title chapters)
    )
  end

  @doc "作者已随本次发言附上整卷时只允许沿该版改。未绑定时只给本次读全的待定稿。"
  def supply_volume(spec, request, material) do
    bases = volume_bases(request, material)

    if map_size(bases) == 0 do
      spec
    else
      choices =
        Map.new(bases, fn {short, base} ->
          {short,
           %{
             "title" => base.selected["title"],
             "source" => base.choice.label,
             "artifact_ref" => "artifact:" <> base.original["artifact_id"]
           }}
        end)

      key =
        Map.put(
          enum(Map.keys(bases) |> Enum.sort()),
          "description",
          "指定原稿或手改的版本引用。只选作者要改的那一版。" <> Jason.encode!(choices)
        )

      change =
        object(
          %{
            "chapter" => %{
              "type" => "integer",
              "minimum" => 1,
              "description" => "这版大纲中从 1 开始的序号，不是正式章号"
            },
            "content" => string()
          },
          ~w(chapter content)
        )

      revision =
        object(
          %{"base_delivery_ref" => key, "changes" => array(change)},
          ~w(base_delivery_ref changes)
        )

      update_in(spec, [:input_schema, "properties", "volume_plan"], fn original ->
        if material, do: revision, else: %{"anyOf" => [original, revision]}
      end)
    end
  end

  defp volume_bases(request, nil) do
    DeliveryRead.complete_structured_bases(request, "outline")
    |> Map.filter(fn {_, base} ->
      is_map(OutlineProposal.volume_plan(base.selected["payload"]))
    end)
  end

  defp volume_bases(
         request,
         %{"candidate_ref" => ref, "volume_plan" => _, "version" => version} = material
       ) do
    short = DeliveryRead.version_ref(ref, version)

    with {:ok, original, choice, selected} <-
           DeliveryRead.pending_structured_version(
             request.run.work_id,
             ref,
             request.run.session_id,
             short
           ),
         true <-
           ManuscriptContext.attachment_supplied?(
             request,
             material,
             choice.source["author_input_ref"]
           ) do
      %{short => %{original: original, choice: choice, selected: selected, observation_refs: []}}
    else
      _ -> Map.take(volume_bases(request, nil), [short])
    end
  end

  defp volume_bases(_, _), do: %{}

  # 由应用把尚无目录的分章设计定位到本书。模型不能为未来章分配正式身份。
  def prepare_volume(%{"title" => title, "chapters" => chapters} = input, label, context) do
    with true <- Map.keys(input) -- ~w(title chapters target_ref) == [],
         {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(context.work_id) do
      operation =
        if Map.has_key?(input, "target_ref"),
          do: %{"mode" => "update", "target_ref" => input["target_ref"]},
          else: %{"mode" => "create"}

      plan = Map.merge(operation, %{"title" => title, "chapters" => chapters})

      args = %{
        "title" => label || title,
        "main_outline" => %{"target_ref" => Outline.main_ref(snapshot), "volume_plans" => [plan]}
      }

      prepare_snapshot(snapshot, args, context.actual_request)
    else
      false -> {:error, :invalid_volume_plan}
      error -> error
    end
  end

  def prepare_volume(
        %{"base_delivery_ref" => short, "changes" => changes} = input,
        label,
        context
      )
      when map_size(input) == 2 and is_list(changes) and changes != [] do
    with %{original: entry, selected: selected, choice: choice, observation_refs: refs} <-
           volume_bases(context.actual_request, context[:material_reference])[short],
         base when is_map(base) <- OutlineProposal.volume_plan(selected["payload"]),
         {:ok, edit} <- replace_chapters(base, changes),
         {:ok, updated} <- OutlineProposal.edit_volume(entry["payload"], edit),
         updated = if(is_nil(label), do: updated, else: Map.put(updated, "title", label)),
         {:ok, snapshot} <- WorkArchiveRepo.outline_snapshot(context.work_id),
         {:ok, plan} <- OutlineProposal.replay(snapshot, updated) do
      source = %{
        "artifact_ref" => "artifact:" <> entry["artifact_id"],
        "source_turn_ref" => entry["source_turn_ref"],
        "source_session_id" => entry["source_session_id"],
        "source_tool_result_ref" => entry["source_tool_result_ref"],
        "base_hash" => choice.hash,
        "edit_source" => choice.source,
        "observation_refs" => refs
      }

      revised =
        updated |> Map.put("preview", plan.payload["preview"]) |> Map.put("revision_of", source)

      {:ok, %{plan | payload: revised}}
    else
      {:error, :outline_basis_stale} = error -> error
      _ -> {:error, :invalid_volume_revision}
    end
  end

  def prepare_volume(_, _, _), do: {:error, :invalid_volume_plan}

  defp replace_chapters(%{"chapters" => chapters} = base, changes) do
    count = length(chapters)

    with true <-
           Enum.all?(changes, fn
             %{"chapter" => index, "content" => text} = change ->
               map_size(change) == 2 and is_integer(index) and index in 1..count and
                 is_binary(text)

             _ ->
               false
           end),
         patch = Map.new(changes, &{&1["chapter"], &1["content"]}),
         true <- map_size(patch) == length(changes) do
      {:ok,
       %{
         base
         | "chapters" => Enum.with_index(chapters, fn line, i -> Map.get(patch, i + 1, line) end)
       }}
    end
  end

  defp design_fields(type) do
    nodes =
      Map.new(Map.delete(Outline.node_specs(type), "volume_plans"), fn {key, {prefix, fields}} ->
        {key, array(node_operation(prefix, fields))}
      end)

    Map.merge(text_fields(Outline.fields(type)), nodes)
  end

  def node_help do
    "新节点用 create，不传 target_ref，改稿时尚未正式写入的新节点仍用 create。update、delete 只用已读正式节点的 target_ref"
  end

  defp node_operation(prefix, fields) do
    required = Outline.required_node_field(prefix)

    values =
      text_fields(fields)
      |> Map.put(required, string())
      |> Map.put("after_ref", nullable(string()))

    target = %{"target_ref" => string()}

    %{
      "description" => node_help() <> "。after_ref 只引用已有节点，置顶用 null。",
      "oneOf" => [
        object(Map.put(values, "mode", enum(["create"])), ["mode", required]),
        object(Map.merge(values, Map.put(target, "mode", enum(["update"]))), ~w(mode target_ref)),
        object(Map.put(target, "mode", enum(["delete"])), ~w(mode target_ref))
      ]
    }
  end

  defp object(properties, required \\ []),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  defp string, do: %{"type" => "string", "minLength" => 1}
  defp nullable(s), do: %{"anyOf" => [s, %{"type" => "null"}]}
  defp enum(values), do: %{"type" => "string", "enum" => values}
  defp array(items), do: %{"type" => "array", "items" => items, "minItems" => 1}
  defp text_fields(keys), do: Map.new(keys, &{&1, nullable(string())})

  # Only material actually supplied to this provider request can authorize a
  # proposal's reading basis. Reading a fresh snapshot in the background
  # cannot confer that qualification on the model.
  def bind_basis(snapshot, basis, request) do
    Enum.reduce_while(basis, {:ok, []}, fn %{"target_ref" => ref} = item, {:ok, acc} ->
      initial = ref == Outline.main_ref(snapshot) and snapshot.main_outline == %{}

      with {:ok, page} <- WorkArchiveService.outline_page(snapshot, ref, 0),
           refs when is_list(refs) <-
             if(initial,
               do: [],
               else: ArchiveReadBasis.refs(request, snapshot.work_id, "outline", ref, page)
             ) do
        {:cont, {:ok, acc ++ [Map.put(item, "observation_refs", refs)]}}
      else
        _ -> {:halt, {:error, {:outline_read_required, ref}}}
      end
    end)
  end
end
