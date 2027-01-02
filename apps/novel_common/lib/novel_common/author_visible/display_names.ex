defmodule NovelCommon.AuthorVisible.DisplayNames do
  @moduledoc """
  作者可见展示名映射表。只通过 `NovelCommon.AuthorVisible.Display` 查询。
  """

  @domains %{
    "error_code" => %{
      "auth" => "模型服务需要重新登录",
      "checkpoint_persistence_failed" => "整理失败，请稍后重试",
      "connection_refused" => "无法连接模型服务",
      "execution_in_progress" => "当前有任务在执行",
      "invalid_request" => "模型服务拒绝了这次请求",
      "invalid_response" => "模型返回内容不完整",
      "provider_internal" => "模型服务暂时不可用",
      "rate_limit" => "模型服务请求过于频繁",
      "target_missing" => "未找到目标对象",
      "timeout" => "模型响应超时",
      "transcript_not_found" => "会话记录未找到"
    },
    "model" => %{"__default__" => "当前模型"},
    "provider" => %{
      "anthropic" => "Anthropic",
      "deepseek" => "DeepSeek",
      "gemini" => "Gemini",
      "kimi" => "Kimi",
      "lmstudio" => "本地模型",
      "minimax" => "Minimax",
      "minimax_cn" => "Minimax（国内版）",
      "openai" => "OpenAI",
      "openai_subscription" => "OpenAI（订阅）",
      "splash" => "本地模型",
      "strata" => "本地模型",
      "zhipu" => "智谱"
    },
    "tool" => %{
      "ask_author" => "向作者确认",
      "request_delivery_confirmation" => "请求正式确认",
      "accept_delivery" => "正式采用指定稿",
      "discard_delivery" => "舍弃指定稿",
      "resolve_author_question" => "核对作者答复",
      "propose_new_character" => "交付新人物资料",
      "propose_existing_character_profile" => "交付已有角色资料",
      "propose_outline" => "交付大纲规划",
      "prepare_chapter_work" => "准备本章工作设计",
      "propose_structure" => "交付作品结构",
      "propose_prose" => "拟定正文稿",
      "submit_chapter_self_check" => "复核待交稿",
      "propose_work_profile" => "交付作品概况",
      "propose_world_setting" => "交付世界设定",
      "propose_new_world_rule" => "交付新增世界规则",
      "propose_world_rule_replacement" => "交付世界规则替换稿",
      "propose_style_rule" => "交付新增风格规则",
      "propose_writing_constraint" => "交付新增创作约束",
      "find_characters" => "查找人物",
      "read_character_profile" => "查阅人物长期资料",
      "read_world_rules" => "查阅世界规则",
      "read_writing_rules" => "查阅写作要求",
      "read_archive" => "查阅作品档案",
      "read_author_decisions" => "查阅作者取舍",
      "read_chapter" => "阅读章节正文",
      "read_delivery" => "阅读交付原件",
      "search_deliveries" => "查找交付稿",
      "read_character_experiences" => "查阅人物经历",
      "record_character_passage" => "整理人物经历",
      "correct_character_passage_summary" => "更正人物经历概括",
      "retract_ai_attribution" => "撤下 AI 人物误归",
      "apply_author_attribution" => "按作者纠正人物归属",
      "record_author_decisions" => "记下作者取舍",
      "revise_author_decisions" => "修订作者取舍",
      "withdraw_author_decisions" => "撤回作者取舍",
      "defer_author_choice" => "记录暂缓事项",
      "withdraw_deferred_choice" => "撤下暂缓事项",
      "revise_deferred_timing" => "调整再谈时机",
      "propose_verbatim_content" => "交付作者原文",
      "search_prose" => "检索正式正文"
    }
  }

  @fallbacks %{
    "error_code" => "处理遇到问题",
    "model" => "当前模型",
    "provider" => "当前模型服务",
    "tool" => "创作操作"
  }

  @spec domains() :: %{String.t() => %{String.t() => String.t()}}
  def domains, do: @domains

  @spec fallbacks() :: %{String.t() => String.t()}
  def fallbacks, do: @fallbacks
end
