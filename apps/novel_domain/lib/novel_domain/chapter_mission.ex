defmodule NovelDomain.ChapterMission do
  @moduledoc """
  本章使命（WR01，`ChapterMissionV1`）：写前推理步的输出值对象。

  - `statement`：一句话使命（模型原话）
  - `must_advance`：本章必须推进的条目，每条带 `basis_ref`（依据）
  - `must_avoid`：本章不得做的条目，每条带 `basis_ref`
  - `dropped`：依据不在携带材料 ref 集合内、被机械丢弃的条目（I-M1）

  设计态、随 run 消失（用户拍板本期不持久化）；进 `ProseExecutionBrief.chapter_context`
  与 trace ref，不进任何权威层（I-M2）。纯函数（domain 纪律）。
  """

  @type item :: %{
          required(String.t()) => String.t() | nil
        }

  @type t :: %__MODULE__{
          mission_id: String.t() | nil,
          statement: String.t() | nil,
          must_advance: [item()],
          must_avoid: [item()],
          dropped: [item()],
          confidence: float() | nil,
          provider_call_ref: String.t() | nil,
          degraded: boolean(),
          degraded_reason: String.t() | nil,
          status: String.t() | nil,
          source: String.t() | nil
        }

  # status / source（WR01b）：落章计划后的裁决状态（`ChapterMissionStatus`）与来源
  # （"model" 推导 / "author" 确认或改写）。随 run 消失的一期使命两者皆 nil。
  defstruct mission_id: nil,
            statement: nil,
            must_advance: [],
            must_avoid: [],
            dropped: [],
            confidence: nil,
            provider_call_ref: nil,
            degraded: false,
            degraded_reason: nil,
            status: nil,
            source: nil

  alias NovelFoundation.Enums.ChapterMissionStatus

  @source_model "model"
  @source_author "author"

  @max_items 6

  @doc "从模型结构化输出（tool-call arguments）归一化；不做依据校验，见 `bind/2`。"
  @spec new(map()) :: t()
  def new(attrs) when is_map(attrs) do
    %__MODULE__{
      mission_id: clean(get(attrs, :mission_id)),
      statement: content_text(get(attrs, :statement)),
      must_advance: attrs |> get(:must_advance) |> normalize_items(),
      must_avoid: attrs |> get(:must_avoid) |> normalize_items(),
      confidence: normalize_confidence(get(attrs, :confidence)),
      provider_call_ref: clean(get(attrs, :provider_call_ref))
    }
  end

  @doc "降级占位：推理失败/缺席时仍让下游拿到「有标记的缺席」而非真空。"
  @spec degraded(String.t(), String.t() | nil) :: t()
  def degraded(reason, mission_id \\ nil) when is_binary(reason) do
    %__MODULE__{mission_id: mission_id, degraded: true, degraded_reason: reason}
  end

  @doc """
  依据绑定（I-M1）：ref 与具体依据来自同一批实际材料条目。
  未供应的 ref 进入 dropped；已供应且被引用的材料缺依据时返回装配错误。
  同 ref 各份来源保序保留，不用后一份的名称、版本或完整度覆盖前一份。
  """
  @spec bind(t(), [map()]) :: {:ok, t()} | {:error, {:mission_material_label_missing, String.t()}}
  def bind(%__MODULE__{} = mission, materials) do
    sources = Enum.group_by(materials, & &1.ref)

    with {:ok, advance, dropped_a} <- split_bound(mission.must_advance, sources),
         {:ok, avoid, dropped_b} <- split_bound(mission.must_avoid, sources) do
      mission = %{
        mission
        | must_advance: Enum.take(advance, @max_items),
          must_avoid: Enum.take(avoid, @max_items),
          dropped: dropped_a ++ dropped_b
      }

      if advance == [] and avoid == [] and is_nil(mission.statement) do
        {:ok, %{mission | degraded: true, degraded_reason: "mission_unbound"}}
      else
        {:ok, mission}
      end
    end
  end

  @doc "作者版（已确认 / 作者改写）：推理步直接采用、不再调模型、不被覆盖（I-M6）。"
  @spec author_version?(t() | map() | nil) :: boolean()
  def author_version?(%__MODULE__{status: status}),
    do: status in [ChapterMissionStatus.confirmed(), ChapterMissionStatus.author_edited()]

  def author_version?(%{} = map), do: map |> from_map() |> author_version?()
  def author_version?(_), do: false

  @doc "落章计划的暂定版：模型推导产出，作者未裁决。"
  @spec as_tentative(t()) :: t()
  def as_tentative(%__MODULE__{} = mission),
    do: %{mission | status: ChapterMissionStatus.tentative(), source: @source_model}

  @doc "作者改写版：statement 必填，条目只有 text（依据归作者本人）。"
  @spec from_author(map()) :: {:ok, t()} | {:error, :statement_required}
  def from_author(attrs) when is_map(attrs) do
    statement = content_text(get(attrs, :statement))

    if is_nil(statement) do
      {:error, :statement_required}
    else
      {:ok,
       %__MODULE__{
         mission_id: NovelFoundation.ID.unique("cm_author"),
         statement: statement,
         must_advance: attrs |> get(:must_advance) |> normalize_items() |> Enum.take(@max_items),
         must_avoid: attrs |> get(:must_avoid) |> normalize_items() |> Enum.take(@max_items),
         status: ChapterMissionStatus.author_edited(),
         source: @source_author
       }}
    end
  end

  @doc "存进 plan_direction 的 chapter_mission 键的形状：去掉 dropped 与降级字段。"
  @spec persisted_map(t()) :: map()
  def persisted_map(%__MODULE__{} = mission) do
    mission
    |> execution_material()
    |> Map.drop(["degraded", "degraded_reason"])
    |> Enum.reject(fn {_k, v} -> is_nil(v) end)
    |> Map.new()
  end

  @doc "供创作请求消费的使命，只包含已接收条目并保留降级事实。"
  @spec execution_material(t()) :: map()
  def execution_material(%__MODULE__{} = mission), do: Map.delete(to_map(mission), "dropped")

  @doc "是否有可用内容（非降级且至少一句使命或一条条目）。"
  @spec present?(t() | map() | nil) :: boolean()
  def present?(%__MODULE__{degraded: true}), do: false

  def present?(%__MODULE__{} = mission),
    do: not is_nil(mission.statement) or mission.must_advance != [] or mission.must_avoid != []

  def present?(%{} = map), do: map |> from_map() |> present?()
  def present?(_), do: false

  @doc "稳定引用 `mission:<id>`。"
  @spec ref(t() | map() | nil) :: String.t() | nil
  def ref(%__MODULE__{mission_id: id}),
    do: if(is_binary(id) and id != "", do: "mission:#{id}", else: nil)

  def ref(%{} = map), do: map |> from_map() |> ref()
  def ref(_), do: nil

  @doc "全部被引用的依据 ref（去重、保序）。"
  @spec basis_refs(t()) :: [String.t()]
  def basis_refs(%__MODULE__{} = mission) do
    (mission.must_advance ++ mission.must_avoid)
    |> Enum.map(& &1["basis_ref"])
    |> Enum.reject(&is_nil/1)
    |> Enum.uniq()
  end

  @doc "序列化为 string-keyed plain map（stage_state / packet / brief 传输用）。"
  @spec to_map(t() | nil) :: map() | nil
  def to_map(nil), do: nil

  def to_map(%__MODULE__{} = mission) do
    %{
      "mission_id" => mission.mission_id,
      "statement" => mission.statement,
      "must_advance" => mission.must_advance,
      "must_avoid" => mission.must_avoid,
      "dropped" => mission.dropped,
      "confidence" => mission.confidence,
      "provider_call_ref" => mission.provider_call_ref,
      "degraded" => mission.degraded,
      "degraded_reason" => mission.degraded_reason,
      "status" => mission.status,
      "source" => mission.source
    }
  end

  @spec from_map(map() | t() | nil) :: t() | nil
  def from_map(nil), do: nil
  def from_map(%__MODULE__{} = mission), do: mission

  def from_map(%{} = map) do
    %__MODULE__{
      mission_id: clean(get(map, :mission_id)),
      statement: content_text(get(map, :statement)),
      must_advance: map |> get(:must_advance) |> normalize_items(),
      must_avoid: map |> get(:must_avoid) |> normalize_items(),
      dropped: map |> get(:dropped) |> normalize_items(),
      confidence: normalize_confidence(get(map, :confidence)),
      provider_call_ref: clean(get(map, :provider_call_ref)),
      degraded: get(map, :degraded) == true,
      degraded_reason: clean(get(map, :degraded_reason)),
      status: clean(get(map, :status)),
      source: clean(get(map, :source))
    }
  end

  @doc """
  渲染进 writer prompt 的行（随执行简报进入 provider message，VS-00E §5 结构化段落）。
  降级/空使命返回 []。不输出 ref 内部 id，只输出依据的材料文本。
  """
  @spec to_prompt_lines(t() | map() | nil) :: [String.t()]
  def to_prompt_lines(mission), do: to_prompt_lines(mission, "本章使命")

  @doc "同 `to_prompt_lines/1`，但可换首行标签（WR02 规划路径用「本轮规划使命」）。"
  @spec to_prompt_lines(t() | map() | nil, String.t()) :: [String.t()]
  def to_prompt_lines(%__MODULE__{degraded: true}, _base_label), do: []

  def to_prompt_lines(%__MODULE__{} = mission, base_label) do
    label =
      if mission.source == @source_author, do: "#{base_label}（作者已定）", else: base_label

    statement = if mission.statement, do: ["#{label}：#{mission.statement}"], else: []

    advance =
      Enum.map(mission.must_advance, fn item ->
        "· 必须推进：#{item["text"]}#{basis_suffix(item)}"
      end)

    avoid =
      Enum.map(mission.must_avoid, fn item ->
        "· 不得：#{item["text"]}#{basis_suffix(item)}"
      end)

    statement ++ advance ++ avoid
  end

  def to_prompt_lines(%{} = map, base_label), do: map |> from_map() |> to_prompt_lines(base_label)
  def to_prompt_lines(_, _base_label), do: []

  # ── helpers ─────────────────────────────────────────

  defp split_bound(items, sources) do
    Enum.reduce_while(items, {:ok, [], []}, fn item, {:ok, kept, dropped} ->
      case bind_item(item, sources) do
        {:ok, bound} -> {:cont, {:ok, kept ++ [bound], dropped}}
        :unbound -> {:cont, {:ok, kept, dropped ++ [item]}}
        {:error, _reason} = error -> {:halt, error}
      end
    end)
  end

  defp bind_item(%{"basis_ref" => ref} = item, sources) when is_binary(ref) do
    case Map.fetch(sources, ref) do
      :error ->
        :unbound

      {:ok, materials} ->
        labels = Enum.map(materials, &content_text(Map.get(&1, :basis_label)))

        if Enum.any?(labels, &is_nil/1),
          do: {:error, {:mission_material_label_missing, ref}},
          else: {:ok, Map.put(item, "basis_label", Enum.join(labels, "\n"))}
    end
  end

  defp bind_item(_item, _sources), do: :unbound

  defp basis_suffix(%{"basis_label" => label}) when is_binary(label) and label != "",
    do: "（依据：#{label}）"

  defp basis_suffix(_item), do: ""

  defp normalize_items(items) when is_list(items) do
    items
    |> Enum.map(&normalize_item/1)
    |> Enum.reject(&is_nil/1)
  end

  defp normalize_items(_), do: []

  defp normalize_item(%{} = item) do
    text = content_text(get(item, :text))

    if text do
      %{
        "text" => text,
        "basis_ref" => clean(get(item, :basis_ref)),
        "basis_label" => content_text(get(item, :basis_label))
      }
      |> Enum.reject(fn {_k, v} -> is_nil(v) end)
      |> Map.new()
    end
  end

  defp normalize_item(text) when is_binary(text) do
    case content_text(text) do
      nil -> nil
      value -> %{"text" => value}
    end
  end

  defp normalize_item(_), do: nil

  defp normalize_confidence(value) when is_float(value) and value >= 0.0 and value <= 1.0,
    do: value

  defp normalize_confidence(value) when is_integer(value) and value in 0..1, do: value * 1.0
  defp normalize_confidence(_), do: nil

  defp get(map, key) when is_map(map), do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  # 内容只判空；模型、作者与来源材料的非空字节不得在值对象中被改写。
  defp content_text(value) when is_binary(value),
    do: if(String.trim(value) == "", do: nil, else: value)

  defp content_text(_), do: nil

  defp clean(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp clean(_), do: nil
end
