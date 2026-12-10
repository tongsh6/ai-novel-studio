defmodule NovelApplication.StructureTool do
  @moduledoc """
  Actual structure proposal adapter. Qualifies complete, actually supplied structure
  material; uses the same domain proposal and existing author-decision persistence.
  """
  alias NovelApplication.{ArchiveReadBasis, WorkArchiveService}
  alias NovelDomain.StructureProposal
  alias NovelPersistence.WorkStructureRepo

  def spec do
    fields = %{
      "owner_ref" => string(),
      "slot_ref" => string(),
      "object_ref" => string(),
      "source_slot_ref" => string(),
      "target_slot_ref" => string(),
      "first_slot_ref" => string(),
      "second_slot_ref" => string(),
      "as" => string(),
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

    %{
      name: "propose_structure",
      schema_version: "propose_structure/v1",
      description:
        "提交明确的卷、章、场结构候选，不写正文、不采纳。先 read_archive facet=structure 读取实际位置或父对象。reserve 建空位置；create_attach 在空位置创建并挂接实际对象；attach 挂接已有未挂接对象；detach 保留对象与子结构；move_slot 移动位置及占用对象；move_attachment 移动对象到空位；swap_attachments 交换两个占用对象；remove_slot 仅移除空位。使用真实 slot:kind:uuid 和对象 ref，当前号不是身份。reserve/create_attach 可用 as 声明本候选内新对象的 local:key 引用，不能猜新持久ID。应用分配身份、版本并计算实际效果。",
      input_schema:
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
    }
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
