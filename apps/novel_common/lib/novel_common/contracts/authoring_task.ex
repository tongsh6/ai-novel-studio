defmodule NovelCommon.Contracts.AuthoringTask do
  @moduledoc """
  B27 CP3：专业调用的共同任务语义（纯 DTO）。

  application 负责把真实业务事实（原话、对象/范围/版本、材料与省略、操作效果、
  上一轮结果、可用操作）组装成本结构；agent 消费本结构渲染角色专属输出契约，
  **不重新解释作者目标、权限或事实地位**（B27 §3.1）。

  既有 `CreativeRequest` / `QualityEvaluationRequest` 的专业调用必须携带本契约；
  缺失任务直接失败。规则文本真源为 `NovelCommon.AuthoringSemantics`。
  作者原文与同一任务的作者动作来源分别保留，不以应用目标或材料来源补原文。
  """

  alias NovelCommon.RequestIR.Scope

  @kinds [
    :first_draft,
    :continuation,
    :rewrite,
    :revision,
    :character_design,
    :character_evolution,
    :outline,
    :world_building,
    :chapter_mission,
    :quality_evaluation,
    :chapter_summary,
    :fact_inventory,
    :ledger_reconcile,
    :result_narration
  ]

  # 作者驱动的任务：必须有 author_goal/author_words 的真实来源，不能由应用虚构。
  @author_driven_kinds [
    :first_draft,
    :continuation,
    :rewrite,
    :revision,
    :character_design,
    :character_evolution,
    :outline,
    :world_building
  ]

  # 需要明确目标对象/范围/基线身份的任务（修订/重写类）。
  @scoped_kinds [:revision, :rewrite]

  # 允许的「来源非作者原话」但仍有真实作者动作/确认依据的来源类型。
  @action_source_kinds [:author_action, :quality_finding, :quality_gate_revision]

  @coverage_values [:single, :chapter, :multi, :none]

  @operation_effects [
    :create_candidate,
    :revise_candidate,
    :format_only,
    :evaluate,
    :extract_facts,
    :reconcile,
    :narrate,
    :design_object
  ]

  @type kind :: atom()
  @type coverage :: :single | :chapter | :multi | :none

  @type scope :: %{
          optional(:object_kind) => atom() | String.t(),
          optional(:refs) => [String.t()],
          optional(:coverage) => coverage(),
          optional(:base_ref) => String.t() | nil,
          optional(:base_hash) => String.t() | nil,
          optional(:target_chapter_ref) => String.t() | nil
        }

  @type material :: %{
          optional(:kind) => atom() | String.t(),
          optional(:ref) => String.t(),
          optional(:version) => integer() | String.t() | nil,
          optional(:complete?) => boolean(),
          optional(:omission_note) => String.t() | nil
        }

  @type output_contract :: %{
          optional(:kind) => atom() | String.t(),
          optional(:schema_ref) => String.t() | nil,
          optional(:artifact_type) => atom() | String.t() | nil,
          optional(:target_word_count) => pos_integer() | nil,
          optional(:required_keys) => [String.t()],
          optional(:allow_companions) => boolean()
        }

  @type prior_result :: %{
          optional(:run_ref) => String.t() | nil,
          optional(:turn_ref) => String.t() | nil,
          optional(:status) => atom() | String.t() | nil,
          optional(:pending_refs) => [String.t()],
          optional(:summary) => String.t() | nil
        }

  @type t :: %__MODULE__{
          kind: kind(),
          author_goal: String.t() | nil,
          goal_source_ref: String.t() | nil,
          author_words: String.t() | nil,
          scope: scope(),
          materials: [material()],
          preserve: [String.t()],
          operation_effect: atom() | String.t(),
          prior_result: prior_result() | nil,
          source: %{optional(:kind) => atom(), optional(:ref) => String.t()} | nil,
          output_contract: output_contract(),
          source_refs: [String.t()],
          semantic_version: String.t()
        }

  @enforce_keys [:kind, :operation_effect, :output_contract]

  # B28 CP0：章节修订范围（additive；format_only 为「只排版不改字句」的机械可校验模式）。
  @modification_scopes [:format_only, :target_segments, :whole_chapter, :whole_candidate]
  defstruct [
    :kind,
    :author_goal,
    :goal_source_ref,
    :author_words,
    :operation_effect,
    :prior_result,
    :source,
    scope: %{refs: [], coverage: :none, base_ref: nil, base_hash: nil, target_chapter_ref: nil},
    materials: [],
    preserve: [],
    output_contract: %{kind: :json, required_keys: [], allow_companions: false},
    source_refs: [],
    semantic_version: "b27-semantics-v7"
  ]

  @doc "全部合法任务类型（单一真源）。"
  def kinds, do: @kinds

  @doc "B28 CP0：章节修订范围枚举。"
  def modification_scopes, do: @modification_scopes

  @doc "coverage 合法值。"
  def coverage_values, do: @coverage_values

  @doc "合法操作效果。"
  def operation_effects, do: @operation_effects

  @doc "作者驱动任务：必须保留作者原话/目标来源。"
  def author_driven_kinds, do: @author_driven_kinds

  def author_driven?(kind), do: kind in @author_driven_kinds

  @doc "需要明确对象/范围/基线身份的修订/重写类任务。"
  def scoped_kinds, do: @scoped_kinds

  @doc "可按已验证作者动作/质量修订动作作为来源的任务来源类型。"
  def action_source_kinds, do: @action_source_kinds

  @doc "作者原文只使用同一任务的显式作者动作来源；材料与质量触发来源不能替代。"
  @spec author_source_ref(t()) :: String.t() | nil
  def author_source_ref(%__MODULE__{
        author_words: words,
        source: %{kind: :author_action, ref: ref}
      })
      when is_binary(words) and is_binary(ref),
      do: ref

  def author_source_ref(%__MODULE__{}), do: nil

  @doc "仅投影显式 materials 的来源；任务来源与目标范围不自动成为已供应材料。"
  @spec material_refs(t()) :: [map()]
  def material_refs(%__MODULE__{materials: materials}) do
    materials
    |> Enum.map(fn material ->
      %{ref: Map.get(material, :ref)}
      |> maybe_put(:version, Map.get(material, :version))
    end)
    |> Enum.uniq()
  end

  @doc """
  JSON-safe 序列化（用于 ToolRequest.input / trace）；语义字段保持原样，便于
  `from_map/1` 无损恢复并由 AuthoringSemantics.validate/1 校验。
  """
  def to_map(%__MODULE__{} = task) do
    %{
      "kind" => task.kind,
      "author_goal" => task.author_goal,
      "goal_source_ref" => task.goal_source_ref,
      "author_words" => task.author_words,
      "source" => map_or_nil(task.source),
      "scope" => map_or_empty(task.scope),
      "materials" => Enum.map(List.wrap(task.materials), &map_or_empty/1),
      "preserve" => List.wrap(task.preserve),
      "operation_effect" => task.operation_effect,
      "prior_result" => map_or_nil(task.prior_result),
      "output_contract" => map_or_empty(task.output_contract),
      "source_refs" => List.wrap(task.source_refs),
      "semantic_version" => task.semantic_version
    }
  end

  @doc "专业请求只引用已绑定的作者目标来源；内部目标全文保留用于授权和任务校验。"
  @spec to_request_map(t()) :: map()
  def to_request_map(%__MODULE__{} = task) do
    goal =
      case Scope.goal(%{source_ref: task.goal_source_ref}) do
        %{"source_input_ref" => _ref} = source -> source
        _ -> task.author_goal
      end

    task
    |> to_map()
    |> Map.drop(["author_words", "goal_source_ref"])
    |> Map.put("author_goal", goal)
  end

  @doc "从 JSON-safe map 恢复（atom/string 键均可）；未知/缺失字段保持安全默认，校验归 semantics。"
  def from_map(map) when is_map(map) do
    %__MODULE__{
      kind: atom_field(map, :kind),
      author_goal: optional_string(fetch(map, :author_goal)),
      goal_source_ref: optional_string(fetch(map, :goal_source_ref)),
      author_words: optional_string(fetch(map, :author_words)),
      source: normalize_source(fetch(map, :source)),
      scope: normalize_scope(fetch(map, :scope)),
      materials: normalize_materials(fetch(map, :materials)),
      preserve: string_list(fetch(map, :preserve)),
      operation_effect: atom_field(map, :operation_effect),
      prior_result: normalize_prior_result(fetch(map, :prior_result)),
      output_contract: normalize_output_contract(fetch(map, :output_contract)),
      source_refs: string_list(fetch(map, :source_refs)),
      # Unversioned historical maps retain their original v1 identity; only newly
      # constructed tasks use the current default. Reading does not authorize execution.
      semantic_version: optional_string(fetch(map, :semantic_version)) || "b27-semantics-v1"
    }
  end

  def from_map(_other), do: nil

  defp fetch(map, key) when is_map(map),
    do: Map.get(map, key, Map.get(map, Atom.to_string(key)))

  defp atom_field(map, key) do
    case fetch(map, key) do
      value when is_atom(value) and not is_nil(value) -> value
      value when is_binary(value) -> existing_atom(value)
      _ -> nil
    end
  end

  defp existing_atom(value) do
    String.to_existing_atom(value)
  rescue
    ArgumentError -> nil
  end

  defp optional_string(value) when is_binary(value), do: value
  defp optional_string(_value), do: nil

  defp normalize_source(source) when is_map(source) do
    case atom_field(source, :kind) do
      nil ->
        nil

      kind ->
        %{kind: kind}
        |> maybe_put(:ref, optional_string(fetch(source, :ref)))
    end
  end

  defp normalize_source(_source), do: nil

  defp normalize_scope(scope) when is_map(scope) do
    coverage = atom_field(scope, :coverage) || :none

    %{refs: string_list(fetch(scope, :refs)), coverage: coverage}
    |> maybe_put(:object_kind, field_or_string(scope, :object_kind))
    |> maybe_put(:base_ref, optional_string(fetch(scope, :base_ref)))
    |> maybe_put(:base_hash, optional_string(fetch(scope, :base_hash)))
    |> maybe_put(:target_chapter_ref, optional_string(fetch(scope, :target_chapter_ref)))
    |> maybe_put(:modification_scope, modification_scope_field(fetch(scope, :modification_scope)))
    |> maybe_put(
      :expected_base_versions,
      normalize_expected_base_versions(fetch(scope, :expected_base_versions))
    )
  end

  defp normalize_scope(_scope), do: %{refs: [], coverage: :none}

  defp modification_scope_field(nil), do: nil
  defp modification_scope_field(value) when value in @modification_scopes, do: value

  defp modification_scope_field(value) when is_binary(value) do
    Enum.find(@modification_scopes, &(Atom.to_string(&1) == value))
  end

  defp modification_scope_field(_value), do: nil

  defp normalize_expected_base_versions(versions) when is_list(versions) do
    versions
    |> Enum.filter(&is_map/1)
    |> Enum.map(fn version ->
      %{ref: optional_string(fetch(version, :ref)), version: fetch(version, :version)}
    end)
    |> Enum.reject(&(is_nil(&1.ref) or not is_integer(&1.version)))
  end

  defp normalize_expected_base_versions(_versions), do: []

  defp normalize_materials(materials) when is_list(materials) do
    materials
    |> Enum.filter(&is_map/1)
    |> Enum.map(fn material ->
      %{
        kind: field_or_string(material, :kind) || :material,
        ref: optional_string(fetch(material, :ref))
      }
      |> maybe_put(:version, fetch(material, :version))
      |> maybe_put(:complete?, fetch(material, :complete?))
      |> maybe_put(:omission_note, optional_string(fetch(material, :omission_note)))
    end)
  end

  defp normalize_materials(_materials), do: []

  defp normalize_prior_result(prior) when is_map(prior) do
    %{}
    |> maybe_put(:run_ref, optional_string(fetch(prior, :run_ref)))
    |> maybe_put(:turn_ref, optional_string(fetch(prior, :turn_ref)))
    |> maybe_put(:status, field_or_string(prior, :status))
    |> maybe_put(:summary, optional_string(fetch(prior, :summary)))
    |> maybe_put(:pending_refs, string_list(fetch(prior, :pending_refs)))
  end

  defp normalize_prior_result(_prior), do: nil

  defp normalize_output_contract(contract) when is_map(contract) do
    %{
      kind: field_or_string(contract, :kind) || :json,
      required_keys: string_list(fetch(contract, :required_keys)),
      allow_companions: fetch(contract, :allow_companions) == true
    }
    |> maybe_put(:schema_ref, optional_string(fetch(contract, :schema_ref)))
    |> maybe_put(:artifact_type, field_or_string(contract, :artifact_type))
    |> maybe_put(:target_word_count, fetch(contract, :target_word_count))
  end

  defp normalize_output_contract(_contract),
    do: %{kind: :json, required_keys: [], allow_companions: false}

  defp field_or_string(map, key) do
    case fetch(map, key) do
      value when is_atom(value) and not is_nil(value) -> value
      value when is_binary(value) -> value
      _ -> nil
    end
  end

  defp string_list(value) when is_list(value), do: Enum.filter(value, &is_binary/1)
  defp string_list(_value), do: []

  defp map_or_nil(value) when is_map(value), do: value
  defp map_or_nil(_value), do: nil

  defp map_or_empty(value) when is_map(value), do: value
  defp map_or_empty(_value), do: %{}

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, _key, []), do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)
end
