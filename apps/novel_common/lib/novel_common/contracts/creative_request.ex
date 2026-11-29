defmodule NovelCommon.Contracts.CreativeRequest do
  @moduledoc """
  Provider-facing creative generation request.

  This envelope carries the creative task, material scope, and an optional preceding
  Request IR for canonical multi-turn authoring. Original author words belong to task
  and pair with source_input_ref; the application-derived creative brief stays separate.
  It does not authorize adoption or carry provider-session data for display.
  """

  @type t :: %__MODULE__{
          request_id: String.t(),
          tool_name: String.t(),
          artifact_type: atom(),
          creative_brief: String.t(),
          context_text: String.t(),
          material_coverage: map(),
          source_turn_ref: String.t(),
          source_input_ref: String.t() | nil,
          decision_packet: map() | nil,
          execution_brief: String.t() | nil,
          progress_state: String.t() | nil,
          planning_mission: String.t() | nil,
          revision: String.t() | nil,
          task: NovelCommon.Contracts.AuthoringTask.t() | nil,
          run: map() | nil,
          request_ir: map() | nil,
          provider_hints: map()
        }

  @enforce_keys [:request_id, :tool_name, :artifact_type, :creative_brief, :source_turn_ref]
  defstruct [
    :request_id,
    :tool_name,
    :artifact_type,
    :creative_brief,
    :source_turn_ref,
    source_input_ref: nil,
    context_text: "",
    material_coverage: %{},
    # VS-00E：execution_brief 为已渲染的场级执行简述文本（进 provider message），
    # decision_packet 为决策包摘要（trace 用）；动态材料由原生 Scope 字段承载。
    decision_packet: nil,
    execution_brief: nil,
    # VS-00F CP1（ADR-0026）：progress_state 为账面投影文本（progress_state_packet
    # 的传输载体，VS-00C §3.0 既有槽），仅 prose_writing 路径非空。默认 nil 不变。
    progress_state: nil,
    # WR02（VS-00E §16.9）：planning_mission 为已渲染的「本轮规划使命」文本
    # （规划前推理结论，进 provider message），仅 plot_outline 路径非空。默认 nil 不变。
    planning_mission: nil,
    # VS-00E CP3 / BIZ-06：revision 为应用层渲染的修订要求（进 provider message），
    # 支持质量发现重写和已有候选修订。默认 nil 保持原有新建内容路径。
    revision: nil,
    # B27 CP3：专业调用共同任务语义（作者目标/来源、对象与范围、材料完整性、保留项、
    # 输出契约）。专业 Provider 在派发前校验 task 必须存在。
    task: nil,
    run: nil,
    request_ir: nil,
    provider_hints: %{}
  ]
end
