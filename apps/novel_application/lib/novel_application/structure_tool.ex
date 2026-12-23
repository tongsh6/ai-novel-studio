defmodule NovelApplication.StructureTool do
  @moduledoc """
  Actual structure proposal adapter. Qualifies complete, actually supplied structure
  material; uses the same domain proposal and existing author-decision persistence.
  """
  alias NovelApplication.{ArchiveReadBasis, WorkArchiveService}
  alias NovelDomain.StructureProposal
  alias NovelPersistence.WorkStructureRepo

  def operation_schema do
    fields = %{
      "kind" =>
        Map.put(
          enum(~w(volume chapter scene)),
          "description",
          "明确拟建的卷/章/场类型；reserve 与父对象匹配，create_attach 与目标位置匹配。"
        ),
      "owner_ref" =>
        Map.put(
          string(),
          "description",
          "父对象引用，不是槽位。work 只容纳卷位置，volume 只容纳章位置，chapter 只容纳场位置。新建父对象使用其 create_attach.as 的 local:key。"
        ),
      "slot_ref" =>
        Map.put(
          string(),
          "description",
          "实际 slot:kind:uuid 或本候选 reserve.as 声明的 local:key；不是对象引用。"
        ),
      "object_ref" => string(),
      "source_slot_ref" => string(),
      "target_slot_ref" => string(),
      "first_slot_ref" => string(),
      "second_slot_ref" => string(),
      "as" =>
        Map.put(
          string(),
          "description",
          "候选内局部别名。reserve 声明位置；create_attach 声明已拟建对象。必须先声明再引用，不同位置和对象使用不同别名。"
        ),
      "title" => string(),
      "position" => %{
        "anyOf" => [
          object(%{"kind" => enum(~w(first last))}, ["kind"]),
          object(%{"kind" => enum(~w(before after)), "anchor_slot_ref" => string()}, [
            "kind",
            "anchor_slot_ref"
          ])
        ]
      },
      "object" => object(%{"title" => string()}, ["title"])
    }

    operations =
      StructureProposal.operation_fields()
      |> Enum.sort_by(&elem(&1, 0))
      |> Enum.map(fn {name, {required, optional}} ->
        object(fields |> Map.take(required ++ optional) |> Map.put("op", enum([name])), [
          "op" | required
        ])
      end)

    object(
      %{
        "title" => string(),
        "operations" => %{
          "type" => "array",
          "minItems" => 1,
          "items" => %{"anyOf" => operations}
        }
      },
      ["operations"]
    )
  end

  def spec(can_confirm \\ true) do
    %{
      name: "propose_structure",
      schema_version: "propose_structure/v4",
      description:
        "用于作者明确委托独立目录变更（如预留空位置、重排、移动、重命名或删除空位），不写正文。写新章、整章或补正文时使用 read_archive/read_chapter 再 propose_prose，应用自行组合所需结构，不先拆卷章场操作。实际层级 work→volume→chapter→scene；work 下只能建卷，不能直接建章。先 read_archive facet=structure 读取实际父对象或位置。reserve 指明 kind 并建空位置，as 是位置别名；create_attach 指明相同 kind，在该空位置创建并挂接对象，as 是对象别名。新父对象后续用 create_attach 的 local:key，不用 reserve 的位置别名。attach 挂接已有未挂接对象；detach 保留对象与子结构；move_slot 移动位置及占用对象；move_attachment 移动对象到空位；swap_attachments 交换两个占用对象；remove_slot 仅移除空位。真实 slot:kind:uuid、对象 ref 或已声明 local:key 才是身份，章号和标题不是类型。应用分配身份、版本并计算实际效果。确认意图按本次实际 request_confirmation 参数声明填写。",
      input_schema:
        operation_schema() |> NovelApplication.QuestionInput.with_confirmation(can_confirm)
    }
  end

  @doc "Shared correction feedback for structure, outline and prose consumers."
  def kind_error_message({:structure_kind_mismatch, detail}) do
    "#{detail.operation} 请求 #{detail.requested}，但实际目标 #{detail.ref} 仅支持 #{detail.actual}。核对 work→volume→chapter→scene：缺少父对象时先在同一候选建立对应类型的父级；reserve.as 是位置，create_attach.as 是对象。不要仅改 kind 来迁就错误目标。"
  end

  def prepare(work_id, args, request) do
    with {:ok, snapshot} <- WorkStructureRepo.slot_snapshot(work_id),
         do: prepare_snapshot(snapshot, args, request)
  end

  def prepare_snapshot(snapshot, args, request) do
    case StructureProposal.prepare(snapshot, args) do
      {:ok, :no_change} ->
        {:ok, :no_change}

      {:ok, %{payload: payload} = plan} ->
        with {:ok, basis} <- bind_basis(snapshot, payload["basis"], request),
             do: {:ok, %{plan | payload: Map.put(payload, "basis", basis)}}

      error ->
        error
    end
  end

  @doc "Use a complete whole structure read or the actual complete selector, never a fresh hidden read."
  def bind_basis(snapshot, basis, request) do
    full_refs =
      case WorkArchiveService.structure_page(snapshot, nil, 0) do
        {:ok, page} -> ArchiveReadBasis.refs(request, snapshot.work_id, "structure", nil, page)
        _ -> nil
      end

    targets = basis |> Enum.map(& &1["target_ref"]) |> Enum.uniq()

    Enum.reduce_while(targets, {:ok, %{}}, fn target, {:ok, acc} ->
      with {:ok, page} <- WorkArchiveService.structure_page(snapshot, target, 0),
           refs when is_list(refs) and refs != [] <-
             full_refs ||
               ArchiveReadBasis.refs(request, snapshot.work_id, "structure", target, page) do
        {:cont, {:ok, Map.put(acc, target, refs)}}
      else
        _ -> {:halt, {:error, {:structure_read_required, target}}}
      end
    end)
    |> case do
      {:ok, sources} ->
        {:ok,
         Enum.map(basis, &Map.put(&1, "observation_refs", Map.fetch!(sources, &1["target_ref"])))}

      error ->
        error
    end
  end

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }

  defp string, do: %{"type" => "string", "minLength" => 1}
  defp enum(values), do: %{"type" => "string", "enum" => values}
end
