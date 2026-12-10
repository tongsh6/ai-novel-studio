// 作者可见展示名映射表（前端唯一入口由 authorVisible.ts 消费）。

export const DISPLAY_NAMES = {
  action: {
    accept: "采纳",
    discard: "放弃",
    edit_then_accept: "修改后采纳",
    "author_question.option": "选择",
    "author_question.reply": "回复",
  },
  artifact_type: {
    prose_fragment: "正文草稿",
    character_seed: "角色设定",
    world_setting: "世界观设定",
    outline: "大纲",
    chapter_plan: "章节计划",
    work_profile: "作品概况",
  },
  error_code: {
    target_missing: "未找到目标对象",
    timeout: "模型响应超时",
    auth: "模型服务需要重新登录",
    rate_limit: "模型服务请求过于频繁",
    invalid_request: "模型服务拒绝了这次请求",
    invalid_response: "模型返回内容不完整",
    connection_refused: "无法连接模型服务",
    provider_internal: "模型服务暂时不可用",
  },
  narrative_role: {
    PROTAGONIST: "主角",
    ANTAGONIST: "反派",
    SUPPORTING: "配角",
    MINOR: "次要角色",
    ENSEMBLE_POV: "群像视角",
  },
  provider: {
    lmstudio: "LM Studio",
    strata: "Strata",
    splash: "Splash",
    anthropic: "Anthropic",
    deepseek: "DeepSeek",
    openai: "OpenAI",
    openai_subscription: "OpenAI（订阅）",
    minimax: "Minimax",
    minimax_cn: "Minimax（国内）",
    zhipu: "智谱",
    kimi: "Kimi",
    gemini: "Gemini",
  },
  session_status: {
    ACTIVE: "当前",
    EXITED: "历史",
    ARCHIVED: "已归档",
  },
  tool: {
    read_archive: "查阅作品档案",
    read_chapter: "读取章节正文",
    search_prose: "检索已采纳正文",
    propose_prose: "起草正文候选",
    propose_outline: "规划章节大纲",
    propose_structure: "调整作品结构",
    propose_character: "拟定人物档案",
    propose_world_setting: "拟定世界观与伏笔",
    propose_work_profile: "更新作品概况",
    register_author_content: "登记作者原文",
    ask_author: "向作者确认",
    wait_for_author: "等待作者答复",
  },
} as const;

export type DisplayKind = keyof typeof DISPLAY_NAMES;

export const FALLBACKS: Record<DisplayKind, string> = {
  action: "操作",
  artifact_type: "创作候选",
  error_code: "请求未能完成",
  narrative_role: "角色",
  provider: "当前模型服务",
  session_status: "会话",
  tool: "处理本轮操作",
};

export const FORBIDDEN_TOKENS = {
  protocol_codes: ["TENTATIVE", "ACCEPTED", "EDITED_ACCEPTED", "DISCARDED"],
  internal_terms: ["RequestIR", "ProviderRun", "DecisionTrace"],
} as const;
