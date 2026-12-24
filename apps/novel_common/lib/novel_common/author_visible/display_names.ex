defmodule NovelCommon.AuthorVisible.DisplayNames do
  @moduledoc """
  作者可见展示名映射表。只通过 `NovelCommon.AuthorVisible.Display` 查询。
  """

  @domains %{
    "action" => %{
      "accept" => "确认写入",
      "artifact.accept" => "确认写入",
      "artifact.discard" => "放弃",
      "artifact.edit" => "修改",
      "author_question.option" => "选择",
      "author_question.reply" => "回复",
      "discard" => "放弃",
      "edit" => "修改",
      "edit_then_accept" => "修改后确认"
    },
    "artifact_type" => %{
      "chapter_plan" => "章节计划",
      "character_seed" => "角色设定",
      "outline" => "大纲",
      "prose_fragment" => "正文草稿",
      "work_profile" => "作品概况",
      "world_setting" => "世界观设定"
    },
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
    "narrative_role" => %{
      "ANTAGONIST" => "反派",
      "ENSEMBLE_POV" => "群像视角",
      "MINOR" => "次要角色",
      "PROTAGONIST" => "主角",
      "SUPPORTING" => "配角"
    },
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
    "run_status" => %{
      "awaiting_author" => "等待你回复",
      "cancelled" => "已停止",
      "cancelling" => "正在停止",
      "completed" => "已完成",
      "created" => "已创建",
      "failed" => "失败",
      "pending" => "待处理",
      "running" => "进行中"
    },
    "session_status" => %{"ACTIVE" => "进行中", "ARCHIVED" => "已归档", "EXITED" => "已退出"},
    "status" => %{
      "ACCEPTED" => "已写入",
      "ARCHIVED" => "已归档",
      "CANCELLED" => "已取消",
      "DISCARDED" => "已放弃",
      "EDITED_ACCEPTED" => "修订后已写入",
      "SUPERSEDED" => "已被新版本替代",
      "TENTATIVE" => "交付原件"
    },
    "tool" => %{
      "ask_author" => "向作者确认",
      "apply_author_answer" => "执行作者决定",
      "resolve_author_question" => "核对作者答复",
      "wait_for_author" => "等待作者答复",
      "propose_character" => "交付人物资料",
      "propose_outline" => "交付大纲规划",
      "prepare_chapter_work" => "准备本章工作设计",
      "propose_structure" => "交付作品结构",
      "propose_prose" => "交付正文稿",
      "propose_work_profile" => "交付作品概况",
      "propose_world_setting" => "交付世界设定",
      "read_archive" => "查阅作品档案",
      "read_chapter" => "阅读章节正文",
      "read_delivery" => "阅读交付原件",
      "record_character_passage" => "整理人物经历",
      "correct_character_passage" => "纠正人物经历归属",
      "identify_author_decisions" => "核对作者取舍",
      "register_author_content" => "登记作者原文",
      "search_prose" => "检索正式正文"
    },
    "tool_status" => %{
      "cancelled" => "已取消",
      "failed" => "执行失败",
      "succeeded" => "已完成"
    }
  }

  @fallbacks %{
    "action" => "操作",
    "artifact_type" => "创作内容",
    "error_code" => "处理遇到问题",
    "model" => "当前模型",
    "narrative_role" => "角色定位未知",
    "provider" => "当前模型服务",
    "run_status" => "处理中",
    "session_status" => "状态未知",
    "status" => "处理中",
    "tool" => "创作操作",
    "tool_status" => "状态未知"
  }

  @forbidden_tokens %{
    "internal_identifiers" => ["Strata"],
    "internal_terms_zh" => ["工作过程", "确认回合", "创作执行", "任务控制", "结构化回放", "持久 trace"],
    "protocol_codes" => [
      "request_ir",
      "provider_session",
      "reasoning_content",
      "call_id",
      "narrative_role",
      "provider_run_ref",
      "provider_call_ref"
    ],
    "ref_patterns" => [
      "(?:character|chapter|work|artifact|trace|pcall|prun|pevt|turn|run|draft):[0-9A-Za-z_-]{6,}",
      "\\b(?:as|pcall|prun|pevt|run|turn|trace)_[0-9a-z]+_[0-9a-z]+\\b",
      "\\bmessage_[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\\b",
      "\\b[0-9a-f]{64}\\b"
    ]
  }

  @spec domains() :: %{String.t() => %{String.t() => String.t()}}
  def domains, do: @domains

  @spec fallbacks() :: %{String.t() => String.t()}
  def fallbacks, do: @fallbacks

  @spec forbidden_tokens() :: %{String.t() => [String.t()]}
  def forbidden_tokens, do: @forbidden_tokens
end
