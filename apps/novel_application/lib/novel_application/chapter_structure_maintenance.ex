defmodule NovelApplication.ChapterStructureMaintenance do
  @moduledoc """
  B30 / B87 S1：根据模型明确提出的结构化范围和置换意图，使用当前卷章事实生成
  可审阅变更计划。只做确定性计算，不写库，不重新解释作者原话或标题。
  """

  alias NovelCommon.Contracts.ToolArgumentSchema

  @effect "display_number_only"
  @operation "renumber_chapters"

  @doc "模型提议的唯一原生输入合同；旧编号、版本、效果与基线由应用计算。"
  def request_schema do
    %{
      type: "object",
      additionalProperties: false,
      required: ~w(operation volume_ref mode),
      description:
        "仅 execute + maintain_chapter_structure 必填。先读取 archive_read chapters 的实际目录，覆盖所有受影响章节；从目录复制真实卷/章引用。volume_ref 仅明确整部作品范围时为 null；dense 按当前顺序连续编号，不带 mapping；explicit 提交每个目标 chapter_ref/to_seq 的明确新号，不提供旧号、版本、效果。缺目标、范围或置换意图有歧义先 ask_author；其他能力不提供此字段。",
      properties: %{
        operation: %{type: "string", enum: [@operation]},
        volume_ref: %{anyOf: [%{type: "string", minLength: 1}, %{type: "null"}]},
        mode: %{type: "string", enum: ["dense", "explicit"]},
        mapping: %{
          type: "array",
          minItems: 1,
          uniqueItems: true,
          items: %{
            type: "object",
            additionalProperties: false,
            required: ~w(chapter_ref to_seq),
            properties: %{
              chapter_ref: %{type: "string", minLength: 1},
              to_seq: %{type: "integer", minimum: 1}
            }
          }
        }
      }
    }
  end

  @doc "原始模型参数在归一化前校验字段适用性及互斥模式。"
  def validate_judgment(args) do
    capability = field(args, :capability)
    present? = has_field?(args, :change_plan)

    cond do
      capability == "maintain_chapter_structure" and not present? ->
        {:error, :chapter_change_plan_required}

      capability == "maintain_chapter_structure" ->
        validate_request(field(args, :change_plan))

      present? ->
        {:error, :chapter_change_plan_field_conflict}

      true ->
        :ok
    end
  end

  def validate_request(proposal) when is_map(proposal) do
    if ToolArgumentSchema.valid?(proposal, request_schema()) do
      case {field(proposal, :mode), has_field?(proposal, :mapping)} do
        {"dense", false} -> :ok
        {"explicit", true} -> :ok
        _ -> {:error, :invalid_change_plan}
      end
    else
      {:error, :invalid_change_plan}
    end
  end

  def validate_request(_proposal), do: {:error, :invalid_change_plan}

  @doc "从实际供应的 RequestIR 观察绑定目录证据；业务边界按真实当前事实复核。"
  def bind_judgment(
        %{action: "execute", capability: "maintain_chapter_structure"} = judgment,
        work_id,
        observations
      ) do
    entries =
      observations
      |> Enum.reduce(%{}, fn
        %{
          status: status,
          content: %{"tool" => "archive_read", "facts" => %{"chapters" => rows}},
          coverage: %{"kind" => "directory", "facet" => "chapters", "work_id" => ^work_id},
          source_refs: refs
        },
        acc
        when status in ["ok", "partial", "truncated"] and is_list(rows) ->
          Enum.reduce(rows, acc, fn row, entries ->
            ref = field(row, :ref)
            if ref in refs, do: Map.put(entries, ref, row), else: entries
          end)

        _, acc ->
          acc
      end)

    {:ok, Map.put(judgment, :chapter_structure_observations, entries)}
  end

  def bind_judgment(judgment, _work_id, _observations), do: {:ok, judgment}

  @doc "从结构化提议与全作品真实结构事实构造候选；不访问 DB。"
  def change_plan(proposal, facts) when is_map(facts) do
    chapters = field(facts, :chapters) || []
    volumes = field(facts, :volumes) || []
    scope = field(proposal, :volume_ref)

    with :ok <- validate_request(proposal),
         :ok <- validate_scope(scope, facts, volumes),
         {:ok, scoped} <- scoped_chapters(chapters, scope),
         {:ok, mapping} <- mapping_for(proposal, scoped, chapters, volumes, scope),
         :ok <- validate_mapping(mapping, chapters) do
      mapping = Enum.sort_by(mapping, & &1.from_seq)

      {:ok,
       %{
         operation: @operation,
         volume_ref: scope,
         base_revision: field(facts, :base_revision),
         mapping: mapping,
         object_count: length(mapping),
         effects: [@effect],
         base_versions:
           Enum.map(mapping, &%{chapter_ref: &1.chapter_ref, version: &1.expected_version}),
         warnings: warnings(mapping, scoped)
       }}
    end
  end

  @doc "候选实际涉及的每章必须在供应目录出现且仍是同一卷、同一当前章号。"
  def validate_observed(plan, facts, observed) when is_map(observed) do
    current = Map.new(field(facts, :chapters) || [], &{chapter_ref(&1), &1})

    Enum.reduce_while(plan.mapping, :ok, fn entry, :ok ->
      chapter = Map.get(current, entry.chapter_ref)

      case Map.get(observed, entry.chapter_ref) do
        nil ->
          {:halt, {:error, :not_observed}}

        row ->
          if field(row, :seq) == entry.from_seq and
               field(row, :volume_ref) == field(chapter, :volume_ref) do
            {:cont, :ok}
          else
            {:halt, {:error, :stale_base_version}}
          end
      end
    end)
  end

  def validate_observed(_plan, _facts, _observed), do: {:error, :not_observed}

  @doc "读取既有章结构事实（只读；aux task-61 提供读端口）。"
  def load_context(work_id, volume_ref \\ nil) do
    NovelPersistence.AdoptionRepository.chapter_structure_context(work_id, volume_ref)
  end

  defp validate_scope(scope, facts, volumes) do
    cond do
      not is_nil(field(facts, :volume_ref)) -> {:error, :incomplete_structure_context}
      is_nil(scope) -> :ok
      Enum.any?(volumes, &(volume_ref(&1) == scope)) -> :ok
      true -> {:error, :out_of_range}
    end
  end

  defp scoped_chapters(chapters, scope) do
    scoped =
      chapters
      |> Enum.filter(&(is_nil(scope) or field(&1, :volume_ref) == scope))
      |> Enum.sort_by(&{seq(&1), chapter_ref(&1)})

    if scoped == [], do: {:error, :no_target}, else: {:ok, scoped}
  end

  defp mapping_for(proposal, scoped, chapters, volumes, scope) do
    case field(proposal, :mode) do
      "dense" ->
        start = scope_start_seq(scope, chapters, volumes)

        {:ok,
         Enum.with_index(scoped, start)
         |> Enum.map(fn {chapter, new_seq} -> mapping_entry(chapter, new_seq) end)}

      "explicit" ->
        explicit_mapping(field(proposal, :mapping), scoped)
    end
  end

  defp explicit_mapping(entries, scoped) do
    by_ref = Map.new(scoped, &{chapter_ref(&1), &1})

    Enum.reduce_while(entries, {:ok, []}, fn item, {:ok, acc} ->
      case Map.get(by_ref, field(item, :chapter_ref)) do
        nil -> {:halt, {:error, :no_target}}
        chapter -> {:cont, {:ok, [mapping_entry(chapter, field(item, :to_seq)) | acc]}}
      end
    end)
  end

  defp validate_mapping(mapping, chapters) do
    refs = Enum.map(mapping, & &1.chapter_ref)
    new_seqs = Enum.map(mapping, & &1.to_seq)
    occupied = chapters |> Enum.reject(&(chapter_ref(&1) in refs)) |> MapSet.new(&seq/1)

    cond do
      refs == [] -> {:error, :no_target}
      length(Enum.uniq(refs)) != length(refs) -> {:error, :target_ambiguous}
      length(Enum.uniq(new_seqs)) != length(new_seqs) -> {:error, :duplicate_seq}
      Enum.any?(new_seqs, &MapSet.member?(occupied, &1)) -> {:error, :duplicate_seq}
      true -> :ok
    end
  end

  defp scope_start_seq(nil, _chapters, _volumes), do: 1

  defp scope_start_seq(scope, chapters, volumes) do
    volume_order = Map.new(volumes, &{volume_ref(&1), field(&1, :seq)})
    selected = Map.fetch!(volume_order, scope)
    Enum.count(chapters, &(Map.get(volume_order, field(&1, :volume_ref), 0) < selected)) + 1
  end

  defp mapping_entry(chapter, to_seq) do
    %{
      chapter_ref: chapter_ref(chapter),
      expected_seq: seq(chapter),
      expected_version: field(chapter, :version),
      from_seq: seq(chapter),
      to_seq: to_seq
    }
  end

  # 历史 title 的编号仅用于诊断/展示 warning，绝不参与身份或排序。
  defp warnings(mapping, scoped) do
    mismatch_warnings =
      Enum.flat_map(scoped, fn chapter ->
        title_no = title_number(field(chapter, :title))
        actual = seq(chapter)

        if is_integer(title_no) and title_no != actual do
          [
            "title_number_mismatch: #{chapter_ref(chapter)} 标题章号=#{title_no} 但 seq=#{actual}；" <>
              "展示以 seq 为准，历史 title 不改写"
          ]
        else
          []
        end
      end)

    change_warnings =
      if Enum.all?(mapping, &(&1.from_seq == &1.to_seq)), do: ["nothing_to_change"], else: []

    mismatch_warnings ++ change_warnings
  end

  defp title_number(title) do
    case Regex.run(~r/第\s*(\d+)\s*章/u, to_string(title)) do
      [_, n] -> String.to_integer(n)
      _ -> nil
    end
  end

  defp chapter_ref(chapter), do: field(chapter, :chapter_ref)
  defp volume_ref(volume), do: field(volume, :volume_ref)
  defp seq(chapter), do: field(chapter, :seq)
  defp field(map, key) when is_map(map), do: Map.get(map, key, Map.get(map, Atom.to_string(key)))
  defp field(_map, _key), do: nil
  defp has_field?(map, key), do: Map.has_key?(map, key) or Map.has_key?(map, Atom.to_string(key))
end
