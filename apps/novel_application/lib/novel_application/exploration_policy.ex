defmodule NovelApplication.ExplorationPolicy do
  @moduledoc """
  判断探索与只读计划共用的纯读取资格政策。

  从当前 run grant 的统一投影与真实已完成观察派生读取额度及下一页资格，不读取作品、不持有状态，
  也不把计划包装或预计分页视为授权。工具定义与查询坐标比较仍归实际读口。
  """

  alias NovelApplication.AgentRunBudget
  alias NovelApplication.ExplorationService
  alias NovelCommon.RequestIR

  @read_only_plan_targets ~w(context_assemble character_roster prose_search chapter_read archive_read memory_recall)
  @exploration_plan_targets ~w(prose_search chapter_read archive_read memory_recall)

  @doc """
  A Scope is a projection of the current run grant, not an authorization.
  The caller may subtract actions just successfully admitted by its current task
  when constructing the receipt for that observation. Never derive consumption
  from the number of observations (one batch or failed action may differ).
  """
  def budget(run, explorations, admitted \\ 0) do
    remaining =
      case AgentRunBudget.remaining_tool_calls(run) do
        value when is_integer(value) -> max(value - admitted, 0)
        nil -> nil
      end

    open? = is_integer(remaining) and remaining > 0

    continuation =
      case List.last(explorations) do
        nil ->
          nil

        observation ->
          observation |> ExplorationService.request_observation() |> continuation_target()
      end

    %{
      open?: open?,
      remaining_tool_calls: remaining,
      continuation_open?: open? and not is_nil(continuation),
      continuation: continuation,
      total: length(explorations)
    }
  end

  @doc "The actual visible canonical observation, not a caller-declared page or hidden history, qualifies continuation."
  def request_budget(options, request) do
    budget =
      Keyword.get_lazy(options, :exploration_budget, fn ->
        budget(Keyword.get(options, :plan_run, %{}), [])
      end)

    continuation =
      request
      |> RequestIR.visible_observations()
      |> List.last()
      |> continuation_target()

    Map.merge(budget, %{
      continuation: continuation,
      continuation_open?: Map.get(budget, :open?, false) and not is_nil(continuation)
    })
  end

  defp continuation_target(nil), do: nil

  defp continuation_target(observation) do
    case RequestIR.json_value(observation) do
      %{
        "status" => status,
        "next_offset" => offset,
        "coverage" => coverage,
        "content" => %{"tool" => tool, "facts" => facts}
      }
      when status in ["ok", "partial", "truncated"] and is_integer(offset) and offset > 0 ->
        continuation_coordinate(tool, offset, coverage, facts)

      _ ->
        nil
    end
  end

  defp continuation_coordinate(
         "session_message_read",
         offset,
         %{"total_graphemes" => total, "range" => %{"end_exclusive" => stop}},
         %{"run_id" => run_id, "run_sequence" => sequence}
       )
       when offset == stop and offset < total do
    %{
      tool: "session_message_read",
      run_id: run_id,
      run_sequence: sequence,
      next_offset: offset,
      total: total,
      read_end: stop
    }
  end

  defp continuation_coordinate(
         "chapter_read",
         offset,
         %{"chapter_ref" => ref, "prose_total_chars" => total, "prose_range" => %{"end" => stop}},
         _facts
       )
       when is_binary(ref) and is_integer(total) and offset == stop and offset < total do
    %{tool: "chapter_read", chapter_ref: ref, next_offset: offset, total: total, read_end: stop}
  end

  defp continuation_coordinate(
         "archive_read",
         offset,
         %{
           "kind" => "directory",
           "facet" => facet,
           "offset" => start,
           "returned_items" => returned,
           "total_items" => total
         },
         _facts
       )
       when offset == start + returned and offset > start and offset < total do
    %{
      tool: "archive_read",
      kind: "directory",
      facet: facet,
      ref: nil,
      next_offset: offset,
      total: total,
      read_end: offset,
      offset_unit: "item"
    }
  end

  defp continuation_coordinate(
         "archive_read",
         offset,
         %{
           "kind" => kind,
           "facet" => facet,
           "summary" => %{
             "offset" => start,
             "returned_graphemes" => returned,
             "total_graphemes" => total
           }
         } = coverage,
         _facts
       )
       when kind in ["detail", "facet"] and offset == start + returned and offset > start and
              offset < total do
    %{
      tool: "archive_read",
      kind: kind,
      facet: facet,
      ref: Map.get(coverage, "ref"),
      next_offset: offset,
      total: total,
      read_end: offset,
      offset_unit: "unicode_grapheme"
    }
  end

  defp continuation_coordinate(
         tool,
         offset,
         %{
           "kind" => "directory",
           "query" => query,
           "offset" => start,
           "returned_items" => returned,
           "total_items" => total
         },
         _facts
       )
       when tool in ["session_adoptions", "session_message_search"] and
              offset == start + returned and offset > start and offset < total do
    %{
      tool: tool,
      kind: "directory",
      query: query,
      next_offset: offset,
      total: total,
      read_start: start,
      read_end: offset,
      offset_unit: "item"
    }
  end

  defp continuation_coordinate(
         tool,
         offset,
         %{
           "kind" => "detail",
           "summary" => %{
             "offset" => start,
             "returned_graphemes" => returned,
             "total_graphemes" => total
           }
         } = coverage,
         _facts
       )
       when tool in ["session_adoptions", "memory_recall"] and offset == start + returned and
              offset > start and offset < total do
    %{
      tool: tool,
      kind: "detail",
      next_offset: offset,
      total: total,
      read_start: start,
      read_end: offset,
      offset_unit: "unicode_grapheme"
    }
    |> Map.merge(detail_identity(tool, coverage))
  end

  defp continuation_coordinate(_tool, _offset, _coverage, _facts), do: nil

  defp detail_identity("session_adoptions", coverage),
    do: %{artifact_ref: coverage["artifact_ref"]}

  defp detail_identity("memory_recall", coverage), do: %{memory_ref: coverage["memory_ref"]}

  def allowed_tools(%{open?: true}), do: ExplorationService.tool_names()
  def allowed_tools(_budget), do: []

  @doc "返回纯只读计划将实际读取的步骤；上下文和阵容已经准备，不重复执行。"
  def inline_plan_steps(%{steps: steps}) when is_list(steps) do
    if steps != [] and Enum.all?(steps, &(&1.target_tool_ref in @read_only_plan_targets)) do
      Enum.filter(steps, &(&1.target_tool_ref in @exploration_plan_targets))
    end
  end

  @doc "计划内联与单次探索复用当前 Scope 的同一读取资格，不把计划当授权。"
  def validate_inline_plan(plan, options) do
    case inline_plan_steps(plan) do
      nil ->
        :ok

      steps ->
        steps
        |> Enum.map(&%{tool: &1.target_tool_ref, query: &1.exploration_query || ""})
        |> validate_requests(options)
    end
  end

  @doc "在任何读取前校验整组请求；未来观察尚未授予的续页不能预支。"
  def validate_requests([], _options), do: :ok

  def validate_requests(requests, options) when is_list(requests) do
    budget =
      Keyword.get_lazy(options, :exploration_budget, fn ->
        budget(Keyword.get(options, :plan_run, %{}), [])
      end)

    remaining = Map.get(budget, :remaining_tool_calls)

    cond do
      not Keyword.get(options, :explore, false) or not Map.get(budget, :open?, false) or
          Enum.any?(requests, &(&1.tool not in Keyword.get(options, :explore_tools, []))) ->
        {:error, :exploration_not_available}

      Enum.any?(requests, &unqualified_continuation?(&1, budget)) ->
        {:error, :exploration_continuation_mismatch}

      not is_integer(remaining) or length(requests) > remaining ->
        {:error, :exploration_budget_exceeded}

      true ->
        :ok
    end
  end

  @doc "只认上一真实页的同源下一坐标；复用各读口解析规则，不执行读取或推断目标。"
  @spec continuation_offset?(String.t(), String.t()) :: boolean()
  def continuation_offset?("chapter_read", query) do
    case ExplorationService.selector("chapter_read", query) do
      {:ok, {_target, offset}} -> offset > 0
      _ -> false
    end
  end

  def continuation_offset?("session_message_read", query),
    do: positive_offset?(ExplorationService.selector("session_message_read", query))

  def continuation_offset?("archive_read", query),
    do: positive_offset?(ExplorationService.selector("archive_read", String.trim(query)))

  def continuation_offset?(tool, query)
      when tool in ["session_adoptions", "session_message_search"],
      do: positive_offset?(ExplorationService.selector(tool, query))

  def continuation_offset?("memory_recall", query),
    do: positive_offset?(ExplorationService.selector("memory_recall", query))

  def continuation_offset?(_tool, _query), do: false

  defp positive_offset?({:ok, %{offset: offset}}), do: offset > 0
  defp positive_offset?(_selector), do: false

  @spec continuation_request?(String.t(), String.t(), map() | nil) :: boolean()
  def continuation_request?(
        "chapter_read",
        query,
        %{tool: "chapter_read", chapter_ref: ref, next_offset: offset}
      )
      when is_binary(query) and is_integer(offset) and offset > 0 do
    case ExplorationService.selector("chapter_read", query) do
      {:ok, {{:ref, uuid}, ^offset}} -> ExplorationService.chapter_ref_id(ref) == uuid
      _ -> false
    end
  end

  def continuation_request?(
        "session_message_read",
        query,
        %{
          tool: "session_message_read",
          run_id: run_id,
          run_sequence: sequence,
          next_offset: offset
        }
      )
      when is_integer(offset) and offset > 0 do
    ExplorationService.selector("session_message_read", query) ==
      {:ok, %{run_id: run_id, run_sequence: sequence, offset: offset}}
  end

  def continuation_request?(
        "archive_read",
        query,
        %{tool: "archive_read", facet: facet, ref: ref, next_offset: offset}
      )
      when is_binary(query) and is_integer(offset) and offset > 0 do
    ExplorationService.selector("archive_read", String.trim(query)) ==
      {:ok, %{facet: facet, ref: ref, offset: offset}}
  end

  def continuation_request?(tool, query, %{
        tool: tool,
        kind: "directory",
        query: search,
        next_offset: offset
      })
      when tool in ["session_adoptions", "session_message_search"] and is_integer(offset) and
             offset > 0 do
    ExplorationService.selector(tool, query) ==
      {:ok, %{kind: "directory", query: search, offset: offset}}
  end

  def continuation_request?("session_adoptions", query, %{
        tool: "session_adoptions",
        kind: "detail",
        artifact_ref: ref,
        next_offset: offset
      })
      when is_integer(offset) and offset > 0 do
    ExplorationService.selector("session_adoptions", query) ==
      {:ok, %{kind: "detail", artifact_ref: ref, offset: offset}}
  end

  def continuation_request?("memory_recall", query, %{
        tool: "memory_recall",
        memory_ref: ref,
        next_offset: offset
      })
      when is_integer(offset) and offset > 0 do
    ExplorationService.selector("memory_recall", query) ==
      {:ok, %{kind: "detail", memory_ref: ref, offset: offset}}
  end

  def continuation_request?(_tool, _query, _continuation), do: false

  defp unqualified_continuation?(%{tool: tool, query: query}, budget) do
    continuation_offset?(tool, query) and
      not continuation_request?(tool, query, Map.get(budget, :continuation))
  end

  @doc "Progress identifies actual observation evidence, not request/step IDs or count."
  def progress_signature(run, observation) do
    evidence =
      observation
      |> ExplorationService.observation_metadata()
      |> Map.drop([:query, :observation_ref, :coverage_note, :continue_hint])
      |> Map.put(:summary, observation.summary)

    digest =
      :crypto.hash(:sha256, :erlang.term_to_binary(evidence)) |> Base.encode16(case: :lower)

    "#{run.run_id}:goal_v#{run.goal.version}:explore:#{digest}"
  end
end
