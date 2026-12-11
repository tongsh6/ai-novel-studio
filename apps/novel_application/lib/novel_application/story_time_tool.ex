defmodule NovelApplication.StoryTimeTool do
  @moduledoc """
  Analyze explicitly interpreted local story-time relations against actual
  supplied prose segments. No extraction is promoted to canonical fact.
  """

  alias NovelApplication.MaterialPage
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.StoryTimeline

  @assertions ~w(narrated reported planned hypothesis)
  @result_bytes 18_000

  def spec do
    limits = StoryTimeline.limits()

    evidence =
      array(
        object(
          %{
            "observation_ref" => string("真实 read_chapter/read_prose_candidate 观察身份"),
            "segment_refs" => array(string("本观察实际完整 text 段 ref"), 1, 16)
          },
          ~w(observation_ref segment_refs)
        ),
        1,
        4
      )

    endpoints = %{"from" => string("局部事件 id"), "to" => string("局部事件 id")}

    order =
      object(
        Map.merge(endpoints, %{
          "kind" => %{"type" => "string", "enum" => ~w(before same_time)},
          "evidence" => evidence
        }),
        ~w(from to kind evidence)
      )

    elapsed =
      object(
        Map.merge(endpoints, %{
          "kind" => %{"type" => "string", "enum" => ["elapsed"]},
          "minimum" => %{"type" => "integer", "minimum" => 0, "maximum" => 1_000_000},
          "maximum" => %{"type" => ["integer", "null"], "minimum" => 0, "maximum" => 1_000_000},
          "unit" => %{"type" => "string", "enum" => ~w(day week)},
          "evidence" => evidence
        }),
        ~w(from to kind minimum unit evidence)
      )

    %{
      name: "analyze_story_time",
      schema_version: "analyze_story_time/v1",
      description:
        "只读比较局部故事事件的相对时间。先实际读取正式章或待采纳候选原文，逐事件、逐关系选择真实完整 text 段作证据。事件 id 仅本次分析，assertion 区分叙述、人物陈述、计划、假设；关系均是条件解释，计算结果不证明解释真实、不写作品。before 严格先后不等于至少一天；same_time 是同一时点而非同日；elapsed 仅确定的经过时长或有依据的界限，maximum 省略/空表示无已知上界，不能把次日或几天硬换成精确天数。week 仅明确 days_per_week 假设时换算。返回 to-from 有符号天数界限、未知或冲突及所用约束。候选只用于比较，不是正式事实；不提交自报原文、版本、摘要或目录。",
      input_schema:
        object(
          %{
            "events" =>
              array(
                object(
                  %{
                    "id" => %{"type" => "string", "maxLength" => 80},
                    "description" => %{"type" => "string", "maxLength" => 300},
                    "assertion" => %{"type" => "string", "enum" => @assertions},
                    "evidence" => evidence
                  },
                  ~w(id description assertion evidence)
                ),
                2,
                limits.events
              ),
            "relations" => array(%{"anyOf" => [order, elapsed]}, 0, limits.relations),
            "query" => object(endpoints, ~w(from to)),
            "days_per_week" => %{
              "type" => "integer",
              "minimum" => 1,
              "maximum" => 366,
              "description" => "明确的单位换算假设；不代表作品世界规则已确认"
            }
          },
          ~w(events relations query)
        )
    }
  end

  @doc "Bind actual evidence, verify all current source versions, and execute the pure comparison."
  def analyze(
        args,
        call_id,
        %{work_id: work, actual_request: %RequestIR{supply: %{}} = request},
        resolve
      )
      when is_map(args) and is_function(resolve, 2) do
    with true <- request.run[:work_id] == work || {:error, :story_time_source_required},
         :ok <- validate_input(args),
         {:ok, timeline} <-
           StoryTimeline.new(
             Enum.map(args["events"], & &1["id"]),
             Enum.map(args["relations"], &Map.delete(&1, "evidence")),
             args["days_per_week"]
           ),
         {:ok, result} <-
           StoryTimeline.compare(timeline, args["query"]["from"], args["query"]["to"]),
         observations <-
           Map.new(Observation.usable_observations(request), &{Observation.identity(&1), &1}),
         {:ok, events} <- bind_entries(args["events"], observations),
         {:ok, relations} <- bind_entries(args["relations"], observations),
         {:ok, versions} <- evidence_versions(events ++ relations),
         dependencies <- Map.keys(versions) |> Enum.sort(),
         {:ok, current} <- resolve_versions(work, dependencies, resolve),
         true <- versions == current || {:error, :story_time_source_stale},
         content <- %{
           "tool" => "analyze_story_time",
           "material_kind" => "conditional_time_analysis",
           "summary" => "局部时间关系的条件计算。实际证据已核版，但事件描述、关系解释及历法假设尚非作品确认事实；未知或冲突需要继续查证或作者裁决。",
           "events" => events,
           "relations" =>
             Enum.with_index(relations, 1)
             |> Enum.map(fn {r, i} -> Map.put(r, "constraint_ref", "r#{i}") end),
           "query" => args["query"],
           "days_per_week_assumption" => args["days_per_week"],
           "result" => RequestIR.json_value(result),
           "source_dependencies" => dependencies
         },
         true <-
           byte_size(Jason.encode!(content)) <= @result_bytes ||
             {:error, :story_time_analysis_too_large} do
      {:ok,
       %{
         call_id: call_id,
         status: "ok",
         # The original observations own material qualification. This is an
         # interpretation, not another read of those source documents.
         source_refs: [],
         versions: Observation.version_binding(call_id, MaterialPage.version(current)),
         content: content
       }}
    end
  end

  def analyze(_, _, _, _), do: {:error, :story_time_source_required}

  @doc "Revalidate the exact dependencies through the existing source owners."
  def source_version(work, dependencies, resolve) do
    with {:ok, versions} <- resolve_versions(work, dependencies, resolve),
         do: {:ok, MaterialPage.version(versions)}
  end

  def error_message(:story_time_source_required),
    do: "时间关系分析须绑定当前作品实际已供应的完整正文文字段；请先读取正式章/待采纳正文候选，并选择实际 observation_ref 与 segment_refs。"

  def error_message(:story_time_source_stale),
    do: "时间分析的实际原文或候选版本已变化/不可用，请重新读取受影响材料，不使用旧推导。"

  def error_message(:week_length_required),
    do: "星期换算须明确 days_per_week 假设；世界时间单位不明时保留定性关系，不强填天数。"

  def error_message(:story_time_analysis_too_large),
    do: "本次局部分析超过供给边界，请按相关事件缩小范围；没有截断结果。"

  def error_message(_),
    do: "时间分析的事件身份、关系类型、时长或证据形状不合法。请按实际来源和工具契约修正，不编造确定日期。"

  defp validate_input(%{"events" => events, "relations" => relations, "query" => query} = args)
       when is_list(events) and is_list(relations) and is_map(query) do
    limits = StoryTimeline.limits()

    if Map.keys(args) -- ~w(events relations query days_per_week) == [] and
         length(events) in 2..limits.events and length(relations) <= limits.relations and
         Map.keys(query) |> Enum.sort() == ~w(from to) and
         Enum.all?(events, &valid_event?/1) and Enum.all?(relations, &is_map/1) do
      :ok
    else
      {:error, :invalid_story_timeline}
    end
  end

  defp validate_input(_), do: {:error, :invalid_story_timeline}

  defp valid_event?(
         %{"id" => id, "description" => desc, "assertion" => assertion, "evidence" => _} = event
       ),
       do:
         map_size(event) == 4 and is_binary(id) and is_binary(desc) and
           byte_size(desc) in 1..1200 and String.trim(desc) != "" and assertion in @assertions

  defp valid_event?(_), do: false

  defp bind_entries(entries, observations) do
    entries
    |> Enum.reduce_while({:ok, []}, fn entry, {:ok, acc} ->
      case bind_evidence(entry["evidence"], observations) do
        {:ok, sources} -> {:cont, {:ok, [Map.put(entry, "evidence", sources) | acc]}}
        error -> {:halt, error}
      end
    end)
    |> case do
      {:ok, reversed} -> {:ok, Enum.reverse(reversed)}
      error -> error
    end
  end

  defp bind_evidence(evidence, observations)
       when is_list(evidence) and length(evidence) in 1..4 do
    evidence
    |> Enum.reduce_while({:ok, []}, fn selection, {:ok, acc} ->
      case bind_selection(selection, observations) do
        {:ok, source} -> {:cont, {:ok, [source | acc]}}
        error -> {:halt, error}
      end
    end)
    |> case do
      {:ok, reversed} -> {:ok, Enum.reverse(reversed)}
      error -> error
    end
  end

  defp bind_evidence(_, _), do: {:error, :story_time_source_required}

  defp bind_selection(
         %{"observation_ref" => ref, "segment_refs" => refs} = selection,
         observations
       )
       when map_size(selection) == 2 and is_binary(ref) and is_list(refs) and
              length(refs) in 1..16 do
    with %{status: status, content: content} = observation <- Map.get(observations, ref),
         true <- status in ["ok", "partial"],
         {:ok, source, source_kind} <- prose_source(content),
         base when is_binary(base) and base != "" <- content["base_hash"],
         version when is_binary(version) and version != "" <-
           Observation.source_version(observation),
         true <-
           Enum.any?(
             RequestIR.json_value(observation.source_refs),
             &match?(%{"ref" => ^source}, &1)
           ),
         segments when is_list(segments) <- content["segments"],
         supplied <-
           MapSet.new(
             for %{"kind" => "text", "ref" => id, "text" => text} <- segments,
                 is_binary(id) and id != "" and is_binary(text) and text != "",
                 do: id
           ),
         true <- Enum.uniq(refs) == refs and Enum.all?(refs, &MapSet.member?(supplied, &1)) do
      {:ok,
       %{
         "observation_ref" => ref,
         "source_ref" => source,
         "source_kind" => source_kind,
         "source_version" => version,
         "base_hash" => base,
         "segment_refs" => refs
       }}
    else
      _ -> {:error, :story_time_source_required}
    end
  end

  defp bind_selection(_, _), do: {:error, :story_time_source_required}

  defp prose_source(%{"tool" => "read_chapter", "chapter_id" => id} = content)
       when is_binary(id) and id != "",
       do:
         {:ok, "chapter:" <> id,
          if(content["reachable"] == false, do: "detached_prose", else: "formal_prose")}

  defp prose_source(%{
         "tool" => "read_prose_candidate",
         "candidate_ref" => "artifact:" <> id = ref
       })
       when id != "",
       do: {:ok, ref, "pending_prose"}

  defp prose_source(_), do: {:error, :story_time_source_required}

  defp evidence_versions(entries) do
    entries
    |> Enum.flat_map(& &1["evidence"])
    |> Enum.reduce_while({:ok, %{}}, fn source, {:ok, acc} ->
      ref = source["source_ref"]
      version = source["source_version"]

      case Map.fetch(acc, ref) do
        {:ok, prior} when prior != version -> {:halt, {:error, :story_time_source_stale}}
        _ -> {:cont, {:ok, Map.put(acc, ref, version)}}
      end
    end)
  end

  defp resolve_versions(work, dependencies, resolve)
       when is_list(dependencies) and dependencies != [] do
    dependencies
    |> Enum.uniq()
    |> Enum.reduce_while({:ok, %{}}, fn ref, {:ok, acc} ->
      key =
        case ref do
          "chapter:" <> id when id != "" -> {:chapter, id}
          "artifact:" <> id when id != "" -> {:prose_candidate, ref}
          _ -> nil
        end

      case key && resolve.(work, key) do
        {:ok, version} when is_binary(version) and version != "" ->
          {:cont, {:ok, Map.put(acc, ref, version)}}

        _ ->
          {:halt, {:error, :story_time_source_stale}}
      end
    end)
  end

  defp resolve_versions(_, _, _), do: {:error, :story_time_source_required}

  defp string(description), do: %{"type" => "string", "description" => description}

  defp array(items, min, max),
    do: %{"type" => "array", "items" => items, "minItems" => min, "maxItems" => max}

  defp object(properties, required),
    do: %{
      "type" => "object",
      "properties" => properties,
      "required" => required,
      "additionalProperties" => false
    }
end
