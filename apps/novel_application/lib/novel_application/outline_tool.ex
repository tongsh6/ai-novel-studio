defmodule NovelApplication.OutlineTool do
  @moduledoc """
  大纲候选的实际工具适配：由领域字段派生 schema，核实际已供给材料，
  组合已验证的候选计划。不直接写入作品，也不持有独立裁决状态。
  """
  alias NovelDomain.{Outline, OutlineProposal}
  alias NovelApplication.{StructureTool, WorkArchiveService}
  alias NovelPersistence.WorkArchiveRepo
  alias NovelApplication.ArchiveReadBasis

  def spec do
    %{
      name: "propose_outline",
      schema_version: "propose_outline/v4",
      description:
        "提交创作设计候选。main_outline 修改整书大纲；designs 按真实 volume_blueprint/chapter 对象引用修改卷蓝图、章纲和细纲，纯设计不创建位置。只有明确要求结构变化时才组合 structure，其操作完全复用 propose_structure；同候选新建对象用 local:key 引用其设计目标。修改已有设计前先完整读取实际 outline 材料；首次确无整书大纲由应用核定真实缺席，无需额外读取。结构变更先读取 structure 材料。名称与位置分别由 rename_object 和位置操作表达，不传旧章号或推断父级，不改正文。",
      input_schema: schema()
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

  defp schema do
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

    object(%{
      "title" => string(),
      "main_outline" =>
        object(Map.put(design_fields(:main), "target_ref", string()), ["target_ref"]),
      "designs" => array(%{"anyOf" => [volume, chapter]}),
      "structure" => StructureTool.spec().input_schema
    })
  end

  defp design_fields(type) do
    nodes =
      Map.new(Outline.node_specs(type), fn {key, {_prefix, fields}} ->
        {key,
         array(
           object(
             Map.merge(text_fields(fields), %{
               "mode" => enum(~w(create update delete)),
               "target_ref" => string(),
               "after_ref" => nullable(string())
             }),
             ["mode"]
           )
         )}
      end)

    Map.merge(text_fields(Outline.fields(type)), nodes)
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
