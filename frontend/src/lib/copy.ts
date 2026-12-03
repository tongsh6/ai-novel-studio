/**
 * 集中化文案管理
 *
 * 规则来源：
 *   - docs/design/ui/47-ui-copy-guidelines.md（UI 文案指南）
 *   - AGENTS.md § UI 设计驱动（Design-Driven）
 *
 * 约束：
 *   - 所有用户可见文字必须集中在此文件
 *   - 组件中禁止硬编码中文或英文 UI 文案
 *   - Canonical 英文术语（card_type / intent / state）不出现在面向作者的 UI 中
 *   - 新增文案前先核对 47-ui-copy-guidelines.md 的禁止用语表
 */

// ============================================================
// 通用
// ============================================================

// 文案三层术语见 docs/design/ui/47-ui-copy-guidelines.md §2.3（承重定义）：
// - 展示文案：作者只读的界面文字（本文件非 prompt 字段）
// - 动作指令：`*.prompt`/`*Prompt` 字段族——点按钮后代作者发进对话主链的 user_message，
//   双重身份（用户可见 + 模型真实输入），改动=产品行为改动，按 prompt 工程标准评审
// - 系统口径文案：后端机械渲染字串（不在本文件），与此处保持同一命名口径

export const APP_NAME = "AI Novel Studio";

export const BUTTON = {
  confirm: "确认",
  cancel: "取消",
  close: "关闭",
  save: "保存",
  delete: "删除",
  edit: "编辑",
  back: "返回",
  next: "下一步",
  submit: "提交",
  retry: "重试",
  copy: "复制",
  export: "导出",
  import: "导入",
  search: "搜索",
  filter: "筛选",
  reset: "重置",
  refresh: "刷新",
  more: "更多",
  expand: "展开",
  collapse: "收起",
  add: "添加",
  remove: "移除",
  create: "创建",
  update: "更新",
  archive: "归档",
  restore: "恢复",
  deprecate: "标记过期",
  lock: "锁定",
  unlock: "解锁",
} as const;

// ============================================================
// 状态
// ============================================================

export const STATUS = {
  loading: "加载中...",
  error: "出错了",
  empty: "暂无内容",
  noResults: "未找到匹配结果",
  connecting: "正在连接...",
  connected: "已连接",
  disconnected: "连接已断开",
  saving: "保存中...",
  saved: "已保存",
  deleting: "删除中...",
  deleted: "已删除",
  processing: "处理中...",
  completed: "已完成",
  failed: "失败",
  pending: "待处理",
  active: "进行中",
  archived: "已归档",
  deprecated: "已过期",
  locked: "已锁定",
} as const;

// ============================================================
// 卡片系统（docs/design/ui/42-card-system.md）
// ============================================================

export const CARD = {
  clarification: {
    title: "需要澄清",
    description: "AI 需要更多信息才能继续",
  },
  qualityReview: {
    title: (count: number) => `质量复核：发现 ${count} 项可改进问题`,
    evidencePrefix: "原句",
    positionLabel: "位置",
    reasoningLabel: "判断理由",
    reasoningFallback: "评审结果未提供更详细的判断理由，请结合原文人工复核。",
    suggestionLabel: "修订建议",
    positionSentences: (start: number, end: number) =>
      start === end ? `第 ${start} 句` : `第 ${start}–${end} 句`,
    positionFallback: "正文中的命中表达",
    confidenceLabel: (percent: number) => `置信度 ${percent}%`,
    impactLabel: "影响范围",
    impactScopeLabels: {
      local: "局部",
      paragraph: "相关段落",
      chapter: "整章",
    } as Record<string, string>,
    // B11D（质量场粒度）：finding 的场归属与关联设计字段（值由服务端给，前端不猜场）。
    sceneLabel: "场",
    scenePosition: (index: number, title: string | null | undefined) =>
      title ? `${title}（第 ${index} 场）` : `第 ${index} 场`,
    briefFieldRefsLabel: "关联设计字段",
    briefFieldLabels: {
      target_change: "目标变化",
      causal_spine: "因果骨架",
      character_agendas: "人物议程",
      information_delta: "信息变化",
      emotion_transition: "情绪迁移",
      dialogue_intent: "对白意图",
      sensory_anchor: "感官锚点",
    } as Record<string, string>,
    sceneScopeNote:
      "场级信息只用于约束修订范围；修订候选仍是整章草稿，采纳仍按整章生效（只替换单场归后续章修订能力）。",
    unavailableTitle: "本次质量复核未完成",
    unavailableBody:
      "质量评审未能完成，以下原稿仍可由你审阅与采纳；系统不会据此自动改写或判定通过。",
    selectAll: "全选所有可改进问题",
    selectProblemFirst: "请选择要修订的问题",
    reviseButton: "局部修订所选问题",
    reviseButtons: {
      local: "局部修订所选问题",
      paragraph: "修订相关段落",
      chapter: "按所选问题修订整章",
    } as Record<string, string>,
    reviseSelected: (count: number, action: string) => `${action} · ${count} 项`,
    reviseHint: "将按所选问题的影响范围修订；局部问题只改命中句段。原稿保留，不会自动采纳。",
    revisionStartedButton: "修订稿生成已提交",
    revisionSubmittedSummary: (count: number) => `质量复核：${count} 项建议 · 修订任务已提交`,
    revisionSubmittedExpand: "展开查看",
    revisionSubmittedCollapse: "收起详情",
    revisingButton: "正在生成修订草稿...",
    revisingButtonPartial: (count: number) => `正在按所选 ${count} 项问题修订...`,
    unknownGateLabel: "质量问题",
    gateLabels: {
      "quality_gate.worldrule_conflict": "设定冲突",
      "quality_gate.character_logic": "人物逻辑",
      "quality_gate.timeline_and_state": "时间线与状态",
      "quality_gate.foreshadowing": "伏笔设定",
      "quality_gate.knowledge_boundary": "信息越界",
      "quality_gate.pacing": "故事节奏",
      "quality_gate.payoff_validity": "爽点成立",
      "quality_gate.web_hook_strength": "Hook 强度",
      "quality_gate.power_scaling": "战力膨胀",
      "quality_gate.serialization_retention": "网文留存",
      "quality_gate.style_fit": "风格与句式",
    } as Record<string, string>,
  },
  confirmation: {
    title: "请确认",
    description: "请确认以下内容是否符合预期",
    confirmLabel: "确认执行",
    rejectLabel: "取消",
  },
  warning: {
    title: "注意",
    description: "以下内容可能存在问题",
  },
  checkpoint: {
    title: "检查点",
    description: "长跑任务已暂停，请决定下一步",
    resumeLabel: "继续执行",
    cancelLabel: "取消任务",
    branchLabel: "创建分支",
    pendingArtifacts: "待处理产物",
  },
  tentativeArtifact: {
    title: "待采纳",
    description: "AI 建议进行以下改动",
    acceptLabel: "保存到作品",
    acceptProseLabel: "保存为章节正文",
    applyFormattingLabel: "应用分段方案",
    discardFormattingLabel: "放弃分段方案",
    applyFormattingHint: "应用预览中的分段，保留正文的所有文字、空格和标点。",
    acceptOutlineLabel: "保存到大纲",
    acceptArchiveLabel: "保存到作品档案",
    acceptWorkSkeletonLabel: "采纳为全书规划",
    // VS00F 刀④：伏笔回收提案采纳=账面收束，不是档案对象写入（文案按类型分派）。
    acceptForeshadowResolutionLabel: "确认伏笔已回收",
    discardLabel: "不保存",
    editThenAcceptLabel: "修改后保存",
    editProseThenAcceptLabel: "修改后保存正文",
    saveOriginalLabel: "保存原稿",
    discardOriginalLabel: "放弃原稿",
    editOriginalLabel: "编辑原稿后保存",
    saveRevisionLabel: "保存修订稿",
    discardRevisionLabel: "放弃修订稿",
    editRevisionLabel: "编辑修订稿后保存",
    editDialogTitle: "修改后保存",
    editDialogDescription: "编辑这段正文后再保存；保存的是你修改后的版本。",
    editItemsDescription:
      "以下修改内容属于同一份正文候选，保存时会一起替换指定片段；未列出的正文保持原样。",
    editWholeItemsDescription: "以下修改内容组成完整的章节候选，保存时会一起替换本章正文。",
    appendProseEffect: "保存时追加到本章正文，不替换已保存内容。",
    supersedeSettingEffect: "保存时以这份修订替代原已采纳设定，旧版本保留为历史版本。",
    supersedeSettingPrevious: (body: string) => `原已采纳设定：\n${body}`,
    supersedeSettingTargetUnavailable: "原设定暂不可读取，核对原设定后才能保存修订。",
    editItemLabel: (number: number) => `修改内容 ${number}`,
    editPlaceholder: "在此修改正文…",
    editConfirmLabel: "保存修改后的版本",
    editCancelLabel: "取消",
    editFailureHint: "保存未完成，你的编辑内容已保留。请核对候选状态后再试，或复制内容后取消。",
    originalActionGroupTitle: "原稿候选",
    revisionActionGroupTitle: "修订稿候选",
    actionGroupHint: "建议编辑后保存或直接保存；放弃不会影响另一份候选",
    discardDialogTitle: "放弃这份候选？",
    discardDialogDescription: "放弃后不会写入作品；另一份独立候选不会受到影响。",
    discardDialogConfirm: "确认放弃",
    // 多个角色候选逐项采纳时，把候选名拼到按钮文案，区分采纳的是哪一个候选。
    candidateNameSuffix: (label: string, name: string) => `${label}：${name}`,
    candidateOptionLabel: (index: number) =>
      `方案 ${index >= 0 && index < 26 ? String.fromCharCode(65 + index) : index + 1}`,
    candidateSelectionInstruction: "先选择一个方案进行操作；保存或放弃后，其他候选仍保留待处理。",
    candidateSelectionAriaLabel: (optionLabel: string, title: string) =>
      `选择${optionLabel}：${title}`,
    candidateSelectedSummary: (optionLabel: string, title: string) =>
      `已选择：${optionLabel} · ${title}`,
    candidateSelectionRequired: "尚未选择方案",
    candidateHandledLabel: "已处理",
    candidateEmptyDiscardLabel: "不保存所选方案",
    candidateEmptyEditLabel: "编辑所选方案",
    candidateEmptyAcceptLabel: "保存所选方案到作品档案",
    // VS-00G CP4d（M4 狗粮实锤）：候选组此前无视 artifact 类型统一说「保存到作品
    // 档案」——全书规划建议写的是立项规划字段而非档案对象，文案语义错误。
    candidateEmptyAcceptWorkSkeletonLabel: "采纳所选方案为全书规划",
    candidateSelectedAcceptWorkSkeletonLabel: (optionLabel: string) =>
      `采纳${optionLabel} 为全书规划`,
    candidateSelectedDiscardLabel: (optionLabel: string) => `不保存${optionLabel}`,
    candidateSelectedEditLabel: (optionLabel: string) => `编辑${optionLabel} 后保存`,
    candidateSelectedAcceptLabel: (optionLabel: string) => `保存${optionLabel} 到作品档案`,
  },
  artifactDraft: {
    formattingTitle: "分段方案",
    formattingDescription: "方案待采纳。预览仅改变换行，应用后保留原文和历史版本。",
    formattingPreviewLabel: "排版预览",
    formattingPreviewHint: "以下是按方案调整换行后的完整正文；需要调整方案时可以继续对话。",
    proseTitle: "章节正文草稿",
    proseDescription:
      "这是待保存章节草稿。保存后会写入章节正文并进入阅读模式；未保存前不会进入作品事实。",
    outlineTitle: "大纲草稿",
    outlineDescription:
      "这是待保存大纲草稿。保存后会进入作品档案的大纲与结构；未保存前只保留为本轮草稿。",
    characterTitle: "角色设定草稿",
    characterEvolutionTitle: "角色演化记忆草稿",
    characterEvolutionDescription:
      "这是待保存的角色演化记忆（成长/当前状态/关系变化）。保存后写入角色记忆并可被后续创作召回，不会改写角色主档案；未保存前不会写入作品事实。",
    worldTitle: "世界设定草稿",
    foreshadowingTitle: "伏笔草稿",
    ruleTitle: "规则草稿",
    constraintTitle: "约束草稿",
    // VS-00G CP4d：全书规划建议（OQ7 用户可见词「全书规划」；采纳=立项字段回写）
    workSkeletonTitle: "全书规划建议",
    workSkeletonDescription:
      "这是全书规划建议（目标体量/预计卷数/连载形态）。采纳后写入作品的立项规划；未采纳前不会改变全书规划。",
    archiveDescription: "这是待保存设定草稿。保存后会进入作品档案；未保存前不会写入作品事实。",
    fallbackTitle: "待保存草稿",
    fallbackDescription: "这是待保存草稿。保存后才会进入作品档案；未保存前不会写入作品事实。",
    rationalePrefix: "创作依据：",
  },
  adoption: {
    title: "已采纳",
    description: "改动已应用到作品",
  },
  result: {
    title: "执行完成",
    description: "操作已完成",
  },
  failure: {
    title: "执行失败",
    description: "操作未能完成",
    retryLabel: "重试",
    discardLabel: "放弃",
  },
  escalation: {
    title: "需要关注",
    description: "此操作需要你的特别关注",
  },
} as const;

// ============================================================
// 工作台（docs/design/ui/41-workbench-layout.md）
// ============================================================

export const WORKBENCH = {
  authorQuestionUseSourceHint: "输入会作为新讨论。",
  authorQuestionPending: "仍待回复的问题",
  authorQuestionAnswered: "已收到回复",
  authorQuestionClosed: "此问题已结束",
  authorQuestionUnavailable: "此问题暂不可回复",
  // 46 §9.7（2026-11-04 修订）：等待即回答——主输入区接管为回答入口；新讨论是显式动作。
  authorQuestionAnswerModeLabel: "回答当前问题",
  authorQuestionDecisionNeeded: "需要你决定",
  authorQuestionAnswerModeHint: "也可以直接在下方输入回复。",
  authorQuestionAnswerModeNewDiscussion: "开始新讨论",
  archiveGoalDraftPreserved: "已保留未发送的内容，未填入快捷请求。",
  revisionDraftPreserved:
    "已保留草稿和原发送方式。清空输入后，可在「作品档案 → 脉络 → 修订回执」重新准备。",
  findingRevisionSource: (signal: string) => `修订来源：${signal}`,
  removeFindingRevision: "解除修订来源，返回原输入方式",
  findingRevisionSourceUnavailable:
    "这条修订回执已无法使用。可解除修订来源，或从作品档案重新准备。",
  newGoalDraftNotice: "新讨论：编辑并发送后才会开始，当前任务不会被调整。",
  newGoalReturnToDefault: "返回原输入方式",
  chapterDraftGoal: (title: string, summary: string | null | undefined) =>
    `请根据已采纳章节计划生成${title}：${summary ?? ""}正文草稿，保持为待采纳草稿。`,
  chapterDraftTarget: (seq: number, title: string) => `目标章节：第 ${seq} 章 · ${title}`,
  chapterDraftRemoveTarget: "取消选章，保留文字",
  nextVolumeGoal: (seq: number) => `请规划下一卷（第${seq}卷）的卷蓝图与该卷开篇章节大纲。`,
  nextVolumeTarget: (seq: number, chapter: number) =>
    `目标卷：第 ${seq} 卷 · 从第 ${chapter} 章开始`,
  nextVolumeRemoveTarget: "取消卷目标，保留文字",
  nextVolumeScopeStale: "卷章结构已经变化。原话已保留，可取消卷目标或从作品档案重新准备。",
  authorQuestionAbandon: "放弃此问题",
  // 正文流式预览（B71：正文 token 流开放显示；生成中未保存）
  agentRunProseStreamLabel: "正文生成中",
  agentRunProseStreaming: "正在生成正文…",
  agentRunProseStreamUnsaved: "生成中，尚未保存为候选。",
  authorQuestionWaitingFor: (minutes: number) => `已等待 ${minutes} 分钟`,
  authorQuestionWaitingForHours: (hours: number) => `已等待 ${hours} 小时`,
  authorQuestionAnswerPlaceholder: "回答当前问题…",
  authorQuestionAnswerSend: "回答并继续",
  authorQuestionAnswerModeOnlyChoices: "请选择上方选项继续。",
  authorQuestionReadOnlyPending: "等待你的回答",
  authorQuestionRecordLabel: "创作问题记录",
  userDisplayName: "你",
  assistantDisplayNameDefault: "AI 助手",
  assistantDisplayNameAction: "助手名称",
  assistantDisplayNameTitle: "AI 显示名",
  assistantDisplayNameDescription: "只改变当前作品里的界面称呼。",
  assistantDisplayNameField: "显示名",
  assistantDisplayNamePlaceholder: "AI",
  assistantDisplayNameSave: "保存名称",
  assistantDisplayNameReset: "恢复默认",
  assistantDisplayNameSaving: "保存中",
  assistantDisplayNameFailure: "名称保存失败，请重试。",
  inputPlaceholder: "输入你的想法、问题或指令...",
  send: "发送",
  emptyState: "开始对话，创作你的作品",
  welcomeMessage:
    "欢迎使用 AI Novel Studio！\n\n本产品需要连接大语言模型（LLM）才能工作。\n请先在顶栏「模型设置」中配置并连接你的模型服务（本地模型或云端供应商）。\n\n你可以这样开始：\n• 「我想创建一部玄幻小说」\n• 「写一本都市小说，核心卖点是商战复仇」\n• 「帮我创作一部科幻小说，目标读者是大学生」\n\n输入你的想法，我们开始创作吧！",
  startupConnecting: "正在连接工作台，请稍候…",
  startupFailurePrefix: "作品上下文加载失败，工作台未连接。",
  startupFailureLoadWork: "无法获取或创建作品：",
  desktopSidecarStarting: "桌面后端仍在启动，请稍候后重试。",
  desktopSidecarFailed:
    "桌面后端未启动成功；请重启应用。若持续失败，查看数据目录下 log/sidecar.out。",
  startupFailureResumeSession: "无法恢复作品会话：",
  startupFailureJoinMismatch: "Channel 返回的作品/会话与启动上下文不一致：",
  sendRejectedRetained: "有消息未被接受，原文已保留；系统不会自动重试这些消息，请修改后重新发送。",
  sendStorageFailure: "未能在本机保留这条消息，尚未发送。原文已放回输入框，请稍后重试。",
  sendUnconfirmed: "消息结果尚未确认，原文已保留；连接恢复或刷新后会继续核对，请勿重复发送。",
  sendRuntimeUnavailable:
    "这条消息已收到，但处理进程已不可用。本次没有重新启动任务；如需继续，请重新发起。",
  sendFailure: "发送失败，请重试。",
  candidatePanelTitle: "可讨论方向",
  candidateContinueLabel: "继续讨论",
  candidateContinueTitle: "把这个方向作为下一轮讨论上下文，不会写入作品档案或章节正文。",
  candidateCollapsedExpandLabel: "展开",
  candidateAdoptLabel: "设为后续方向",
  candidateAdoptTitle: "把这个方向写入创作方向记忆，后续创作可召回；不会直接写入章节正文。",
  conversationRegion: "会话消息",
  frameBadges: {
    creativeExploration: "探索方向",
    executionCandidate: "生成草稿",
    downgrade: "降级为对话",
    casualReply: "AI 回应",
    questionAnswer: "回答问题",
    metaDiscussion: "创作讨论",
    capabilityGap: "能力缺口",
    confirmationAnswer: "确认操作",
    fallback: "本轮回应",
  },
  workMenuTitle: "作品",
  workMenuCurrent: "当前",
  workMenuCreate: "新建作品",
  workMenuQuickCreate: "快速新建未命名作品",
  workMenuRename: "重命名",
  workMenuDelete: "删除作品",
  workMenuRefresh: "刷新作品列表",
  workMenuSwitching: "切换中",
  workMenuEmpty: "暂无作品",
  workMenuDuplicateIndex: (index: number) => `第 ${index} 个`,
  unnamedWorkTitle: "未命名作品",
  workCreateDialogTitle: "新建作品",
  workRenameDialogTitle: "修改作品名",
  workDeleteDialogTitle: "删除作品",
  workTitleField: "作品名",
  workTitlePlaceholder: "输入作品名",
  workDeleteDescription: (title: string) => `确认删除「${title}」？`,
  workDeleteDetail: "作品会从默认列表移出，当前窗口会切换到其它作品。",
  workTitleRequired: "请输入 1-120 个字符的作品名。",
  workUpdateFailure: "作品更新失败，请重试。",
  workDeleteFailure: "作品删除失败，请重试。",
  switchFailurePrefix: "作品切换失败：",
  createWorkFailure: "新建作品失败，请重试。",
  adoptionIncomplete: "采纳未完成，请查看系统提示后重试。",
  actionFailure: "操作失败，请重试。",
  actionDuplicate: "该操作已处理，系统已避免重复执行。",
  actionReceiptUnverifiable: "操作回执暂不可核验；请查看当前状态后再决定是否重试。",
  actionUnavailable: "当前动作不可用，请刷新或继续对话。",
  actionConfirm: "确认执行",
  actionReject: "拒绝",
  actionCancel: "取消",
  actionAnswer: "回答",
  acceptProseActionTitle: "保存后会写入章节正文，并出现在阅读模式。",
  acceptOutlineActionTitle: "保存后会进入作品档案的大纲与结构。",
  acceptArchiveActionTitle: "保存后会进入作品档案，不会直接写章节正文。",
  acceptGenericActionTitle: "保存后才会进入作品档案或作品事实。",
  discardActionTitle: "不保存这份草稿，不会写入作品。",
  editProseActionTitle: "先修改正文，再保存为章节正文。",
  editGenericActionTitle: "先修改内容，再保存到作品。",
  saveOriginalActionTitle: "保存原稿为章节正文；修订稿仍保持独立待处理。",
  discardOriginalActionTitle: "放弃原稿；不会影响独立的修订稿。",
  editOriginalActionTitle: "编辑原稿后保存；修订稿仍保持独立待处理。",
  saveRevisionActionTitle: "保存修订稿为章节正文；原稿仍保持独立待处理。",
  discardRevisionActionTitle: "放弃修订稿；不会影响原稿。",
  editRevisionActionTitle: "编辑修订稿后保存；原稿仍保持独立待处理。",
  readingModeLabel: "阅读",
  wholeBookLabel: "全书",
  taskIdleLabel: "无任务",
  taskRunningLabel: (progress: number) => `任务 ${progress}%`,
  taskCheckpointLabel: "任务检查点",
  taskCompletedLabel: "任务完成",
  taskFailedLabel: "任务失败",
  taskAgentRunRunningLabel: "1 个任务进行中",
  taskAgentRunPausingLabel: "1 个任务暂停中",
  taskAgentRunPausedLabel: "1 个任务已暂停",
  taskAgentRunAwaitingLabel: "1 个任务等待回复",
  taskAgentRunCancellingLabel: "1 个任务终止中",
  taskMultiAgentRunLabel: (count: number) => `${count} 个任务进行中`,
  agentRunTitle: "创作",
  agentRunStatus: (status: string) => `状态：${status}`,
  agentRunInlineTitle: "创作",
  agentRunFallbackStatus: (status: string) => `当前创作请求${status}`,
  agentRunFlowAriaLabel: "本轮创作过程",
  agentRunControlsLabel: "当前创作任务操作",
  agentRunWorkspaceLabel: "当前创作任务工作区",
  agentRunDockTitle: (status: string) => `${status} · 创作`,
  qualityRevisionDockTitle: (status: string) => `${status} · 修订原稿`,
  agentRunDockDetailsToggle: "展开或收起运行详情",
  agentRunDockBoundToRevision: "来源：质量复核 · 同一修订任务",
  qualityRevisionRunLabel: "修订原稿",
  qualityRevisionActivity: "正在生成修订稿…",
  qualityRevisionPausedActivity: "修订已暂停，继续后会从当前步骤恢复。",
  agentRunPausedActivity: "任务已暂停，继续后会从当前步骤恢复。",
  // B23 CP2：awaiting_author 的真实出口是「打字回复/补充」（或预算动作的「选择」），
  // 不是「确认」——兜底句必须与页面上唯一可做的动作一致。
  agentRunAwaitingActivity: "任务正在等待你的回复或补充。",
  qualityRevisionReceipt: (count: number) => `你选择了：按 ${count} 项质量问题生成修订稿`,
  qualityRevisionReceiptSource: "来源：质量复核 · 原稿保留",
  agenticLoopPlanLabel: "计划",
  agenticLoopPlanVersion: (version: number) => `v${version}`,
  agenticLoopEventLabels: {
    judgment_decided: "判断",
    plan_drafted: "计划",
    plan_revised: "修订",
    artifact_superseded: "已替代",
    exploration_observed: "观察",
    evaluation_made: "评估",
    mission_derived: "本章使命",
    provider_progress: "推理",
  } as Record<string, string>,
  // 46§9.4.4：活动行仅承担进行中指示（spinner 文字形态）；完成后的动作描述
  // 让位给模型阶段结论段，系统不复述。结构词，不是叙述。
  agenticLoopActivityDrafting: "正在起草…",
  agenticLoopActivityReviewing: "正在复核质量…",
  agenticLoopActivityReading: "正在查阅…",
  agenticLoopActivityWorking: "正在执行…",
  agenticLoopActivityReasoning: "正在推理…",
  // 46§9.4：轻量进度行（纯计数骨架词）。
  agenticLoopProgressStep: (done: number, total: number) => `第 ${done}/${total} 步`,
  agenticLoopCompletedSteps: (done: number) => `已完成 ${done} 步`,
  agenticLoopProgressPending: (count: number) => `${count} 份草稿待采纳`,
  agenticLoopProgressChars: (chars: number) => `约 ${chars.toLocaleString("zh-CN")} 字`,
  agentRunProviderUsage: (consumed: number, reserved: number, available: number | null) => {
    const parts = [`已调用模型 ${consumed} 次`];
    if (reserved > 0) parts.push(`预留 ${reserved} 次`);
    if (available !== null) parts.push(`剩余额度 ${available} 次`);
    return parts.join(" · ");
  },
  agentRunMainInputSteerPlaceholder: "输入调整方向，引导当前任务…",
  agentRunAwaitingInputPlaceholder: "在下方输入框回复或补充，发送后任务继续…",
  agentRunMainInputUnavailablePlaceholder: "当前任务处理中...",
  agentRunWorkspaceInputLabel: "调整当前任务",
  agentRunWorkspaceInputHint: "将应用到当前创作",
  agentRunSteerSend: "发送调整",
  // B31 §6.2 Q05：多 live run 时作者可见「输入将发给哪个任务」，歧义时提示选择；
  // 主输入在不能确定性 steer 时按新请求处理（B31 §6.2 Q02）。
  agentRunWorkspaceInputTarget: (goalText: string) =>
    goalText.trim() !== "" ? `将发给：「${goalText}」` : "将发给当前任务",
  // 46 §9.7（2026-11-04 修订）：当前任务的模型问题由底部回答区直接接管；
  // 该提示只用于「其它任务持有未答问题」时，提示作者切换任务后再回答。
  agentRunWorkspaceInputQuestionNotice: "当前任务在等待你的回答。",
  agentRunWorkspaceInputUnconfirmedNotice:
    "正在确认任务状态；下方发送将开启新讨论，不会调整原任务。",
  agentRunWorkspaceInputAmbiguousNotice:
    "当前有多个任务在进行；请选择要继续的任务，下方输入会作为新请求发送。",
  agentRunWorkspaceInputRunSelectorLabel: "选择要继续的任务",
  // DS03 状态矩阵：awaiting_author 必须提交具体补充，不提供裸「继续」。
  agentRunAwaitingInputHint: "等待你的回复：在下方输入框补充方向后发送，任务才会继续。",
  agentRunBudgetShortfallHint: "预算不足：请选择恢复动作，或终止任务。",
  agentRunBudgetShortfallPlaceholder: "预算不足：请使用恢复动作或终止任务",
  authorStepLimit: "本次只做一步",
  authorStepLimitOn: "已设为只做一步",
  authorDurableRun: "可恢复运行",
  authorDurableRunOn: "已选可恢复运行",
  authorDurableRunHint: "应用重启后可从检查点恢复，须经作者确认；不增加预算或写入权限。",
  agentRunBudgetNextStep: "只执行下一步",
  agentRunBudgetNextSteps: (count: number) => `接下来 ${count} 步`,
  agentRunBudgetSingleStep: (index: number) => `只执行第 ${index} 步`,
  agentRunBudgetSelectedSteps: "执行选中的步骤",
  planStepSelectionTitle: "选择要执行的步骤",
  planStepSelectionHint: "未选中的步骤本次跳过。",
  planStepSelectionExecute: (count: number) => `执行选中的 ${count} 步`,
  agentRunBudgetRemainingPlan: "允许执行剩余计划",
  // 正文写作连续超时后的恢复出口：仍走非空 steer，不新增裸继续命令。
  agentRunWriterTimeoutHint: "正文写作调用超时。可以先缩小范围重试：只写当前章第一场，500 字以内。",
  agentRunWriterTimeoutRetry: "先写第一场（500 字）",
  agentRunWriterTimeoutRetryPrompt:
    "缩小范围重试：先只写当前章的第一个场景，500 字以内；写完就停，不要一次写完整章，等我确认后再继续下一个场景。",
  // B87 R03：46 §9.9 / 47 §7.9 整理记录（作者零操作；真实类别计数与原文导航）。
  // 禁用词：作者界面不出现“上下文/压缩/token/窗口/checkpoint”等内部词或百分比。
  transcriptCompactionSummary: (count: number) =>
    `较早的 ${count.toLocaleString("zh-CN")} 项创作过程已整理`,
  transcriptCompactionExpandLabel: "查看已整理的较早创作过程",
  transcriptCompactionTitle: "已整理的较早记录",
  transcriptCompactionReason: (
    toolExchanges: number,
    scopeUpdates: number,
    discussionMessages: number,
  ) => {
    const categories = [
      toolExchanges > 0 ? `已完成操作 ${toolExchanges.toLocaleString("zh-CN")} 项` : null,
      scopeUpdates > 0 ? `工作范围记录 ${scopeUpdates.toLocaleString("zh-CN")} 条` : null,
      discussionMessages > 0 ? `讨论回复 ${discussionMessages.toLocaleString("zh-CN")} 条` : null,
    ].filter((category) => category !== null);
    return `为了保持这次创作始终清晰连贯，系统整理了较早的记录：${categories.join("、")}。`;
  },
  transcriptCompactionKept: "原始记录仍然保留，不会被删除或改写。",
  transcriptCompactionSources: (list: string) => `涉及：${list}`,
  transcriptCompactionOpenHistory: "查看完整记录",
  agentRunAuthorityUnknownDetail: "正在确认任务状态…",
  agentRunExpiredTitle: "原任务已失效",
  agentRunExpiredDetail: "后台运行已结束，历史记录仍可查看。可重新发起任务继续。",
  agentRunRestartTask: "重新发起任务",
  agentRunCheckpointNoLiveControl: "已从检查点恢复，实时控制不可用。",
  agentRunCommandNotices: {
    not_found: "原任务已失效，无法继续；请重新发起任务。",
    awaiting_author_requires_input: "任务正在等待你的回复或补充，请输入具体方向后发送。",
    steer_requires_text: "补充内容不能为空。",
    not_resumable: "当前状态无法继续，请稍后重试。",
    run_scope_mismatch: "该任务不属于当前会话，无法操作。",
    timeout: "操作暂时未能送达，请稍后重试。",
  } as Record<string, string>,
  agentRunCommandNoticeFallback: (reason: string) => `操作未完成（${reason}）。`,
  agentRunPause: "暂停",
  agentRunPausing: "暂停中…",
  agentRunResume: "继续",
  agentRunCommandProcessing: "处理中…",
  agentRunTerminate: "终止任务",
  agentRunTerminateTitle: "停止当前任务；已写入作品的内容不会删除。",
  agentRunTerminateDialogTitle: "终止当前创作任务？",
  agentRunTerminateDialogDescription:
    "尚未完成的生成会停止；已经写入作品档案或正文的内容不会删除，待处理候选也不会被自动采纳。",
  agentRunTerminateBack: "返回",
  agentRunTerminateConfirm: "确认终止",
  agentRunSteer: "调整方向",
  agentRunSteerPlaceholder: "输入新的创作方向",
  agentRunEmptyEvent: "等待下一步活动",
  agentRunPreparingStatus: "准备中",
  agentRunPreparingEvent: "正在启动创作…",
  agentRunUserFacingName: "这次创作请求",
  agentRunStartedSummary: "我已开始处理这次创作请求。",
  // 46 §9.5（第 4 条）执行中标识必须全程连续：等待时长只报真实墙钟（run_started 起算），
  // 不做合成进度或百分比。
  agentRunElapsedLabel: (seconds: number) => {
    const totalSeconds = Math.max(0, Math.floor(seconds));
    const hours = Math.floor(totalSeconds / 3600);
    const minutes = Math.floor((totalSeconds % 3600) / 60);
    const remainingSeconds = totalSeconds % 60;

    if (hours > 0) {
      return minutes > 0 ? `已运行 ${hours} 小时 ${minutes} 分` : `已运行 ${hours} 小时`;
    }
    if (minutes > 0) {
      return remainingSeconds > 0
        ? `已运行 ${minutes} 分 ${remainingSeconds} 秒`
        : `已运行 ${minutes} 分`;
    }
    return `已运行 ${remainingSeconds} 秒`;
  },
  agentRunCompletedSummary: "这次创作请求已完成。",
  agentRunResumedSummary: "这次创作请求已恢复。",
  agentRunCancellingSummary: "正在停止这次创作任务。",
  agentRunNoProgressSummary: "这次请求未取得新进展，已停止等待你的回复。",
  agentRunDurableLabel: "可恢复长任务",
  agentRunRecoveredLabel: "已恢复检查点",
  agentRunStatusLabels: {
    running: "进行中",
    pausing: "暂停中",
    cancelling: "正在停止",
    paused: "已暂停",
    awaiting_author: "等待你回复",
    completed: "已完成",
    cancelled: "已停止",
    failed: "失败",
    created: "已创建",
  } as Record<string, string>,
  taskSwitchingLabel: "切换中",
  modelCheckingLabel: "模型检测中",
  modelConnectedLabel: "模型已连接",
  modelDisconnectedLabel: "模型未连接",
  modelStatusTitle: (modelName: string) => (modelName ? `当前模型：${modelName}` : "当前模型"),
  modelDisconnectedTitle: "请检查当前模型供应商配置和连接状态",
  modelProviderAction: "模型设置",
  contextWindowTitle: "上下文窗口",
  contextWindowCurrent: (value: number) => `当前生效：${value.toLocaleString("en-US")} tokens`,
  contextWindowRuntimeUnknown: "当前生效：暂时无法读取",
  contextWindowOverride: "来源：运行配置覆盖",
  contextWindowDefault: (value: number) =>
    `来源：保守默认（${value.toLocaleString("en-US")}）；不是模型能力上限。`,
  contextWindowSavedUnknown: "已保存覆盖：暂时无法读取",
  contextWindowNoSaved: "已保存覆盖：未设置",
  contextWindowSavedValue: (value: number) => `已保存覆盖：${value.toLocaleString("en-US")}`,
  contextWindowInput: "应用覆盖（留空使用启动配置）",
  contextWindowRestart:
    "桌面应用下次启动时读取，不会切换供应商。外接运行服务不会随此更新；清除应用覆盖后，实际值仍取决于启动配置。",
  contextWindowClear: "清除应用覆盖",
  contextWindowSave: "保存窗口",
  contextWindowSaving: "保存中…",
  contextWindowSaved: "已保存，桌面应用下次启动时读取。",
  contextWindowUnconfirmed: "保存未确认，编辑内容已保留；已尝试重新读取保存状态。",
  contextWindowInvalid: "请输入 1 到 4294967295 之间的整数，或留空清除应用覆盖。",
  modelProviderTitle: "模型供应商",
  modelProviderDescription: "选择当前作品对话使用的模型供应商。",
  modelProviderField: "供应商",
  modelProviderSubscriptionHint:
    "订阅认证使用 ChatGPT 订阅令牌，与 OpenAI（API Key）是同一供应商的两种认证方式，密钥分别保存。",
  modelProviderModelField: "模型",
  modelProviderEndpointField: "端点",
  modelProviderEndpointInvalid: "端点必须是完整的 http(s) URL。",
  modelProviderApiKeyField: "API Key",
  modelProviderApiKeyPlaceholder: "保留已保存的 Key",
  modelProviderApiKeyConfigured: "已保存 Key",
  modelProviderClearApiKey: "清除已保存 Key",
  modelProviderThinkingField: "思考模式",
  modelProviderThinkingDisabled: "关闭",
  modelProviderThinkingEnabled: "开启",
  modelProviderReasoningField: "推理强度",
  modelProviderReasoningDefault: "默认（不指定）",
  modelProviderReasoningLow: "低",
  modelProviderReasoningMedium: "中",
  modelProviderReasoningHigh: "高",
  modelProviderTest: "测试连接",
  modelProviderTesting: "测试中",
  modelProviderSave: "保存并切换",
  modelProviderSaving: "保存中",
  modelProviderRefreshModels: "刷新模型列表",
  modelProviderPurposeSection: "按用途指定模型",
  modelProviderPurposeHint:
    "默认全部跟随上方全局模型；为某类工作单独指定后，仅该类调用改用所选模型。",
  modelProviderPurposeFollowGlobal: "跟随全局",
  modelProviderPurposeWriter: "正文写作",
  modelProviderPurposePlanner: "规划",
  modelProviderPurposeEvaluator: "质量评审",
  modelProviderPurposeFactInventory: "设定盘点",
  modelProviderModelsLoading: "模型加载中",
  modelProviderNoModels: "暂无可选模型",
  modelProviderLoadFailure: "模型设置加载失败。",
  modelProviderLoadFailureDetail: (detail: string) => `模型设置加载失败：${detail}`,
  modelProviderSaveFailure: "模型设置保存失败。",
  modelProviderSaveFailureDetail: (detail: string) => `模型设置保存失败：${detail}`,
  modelProviderTestSuccess: "连接可用。",
  modelProviderTestFailure: "连接不可用，请检查配置。",
  modelProviderTestFailureDetail: (detail: string) => `连接不可用：${detail}`,
  modelProviderModelsLoadFailure: "模型列表加载失败。",
  modelProviderModelsLoadFailureDetail: (detail: string) => `模型列表加载失败：${detail}`,
  syncStatusLabel: (label: string) => `同步${label}`,
  archiveRailTitle: "作品档案",
  archiveRailOpen: "打开档案",
  archiveRailLabel: "档案",
  pendingAdoptionsPrefix: "待采纳",
  reviewPendingPrefix: "审读待处置",
  sessionRailSummary: "会话",
  sessionSearchPlaceholder: "搜索会话",
  sessionSearchHitsTitle: "匹配消息",
  sessionSearchEmpty: "没有匹配消息",
  sessionSearchHitOpen: "定位此消息",
  sessionSearchHitHighlight: "定位命中",
  sessionCreate: "新建会话",
  sessionNewTitle: "新会话",
  sessionCreateFailure: "新建会话失败，请重试。",
  sessionReadOnlyTitle: "历史会话",
  sessionReadOnlyDescription: "正在只读查看历史 transcript。新输入仍会回到当前活跃会话。",
  sessionBackToActive: "返回当前会话",
  sessionBranchFromHistory: "从这里继续",
  sessionBranchTitle: (title: string) => `${title} 的延续`,
  sessionBranchFailure: "从历史会话继续失败，请重试。",
  sessionArchive: "归档会话",
  sessionArchiveFailure: "会话归档失败，请重试。",
  sessionOpenFailure: "会话打开失败，请重试。",
  sessionLoadOlder: "加载更早对话",
  sessionLoadOlderLoading: "正在加载更早对话",
  sessionOlderLoadFailure: "更早对话加载失败，请重试。",
} as const;

// ============================================================
// 决策溯源（docs/design/acceptance/author/AU-07-trace-and-replay.md）
// ============================================================

export const TRACE = {
  actionLabel: "为什么",
  actionTitle: "查看这轮回应的依据",
  contextLabel: "参考来源",
  noContext: "本轮没有使用额外作品上下文。",
  detailLabel: "补充说明",
  integrityNote: "说明来自本轮已保存的推理记录，不会重新调用模型或改写作品。",
  approvals: {
    prefix: "批准依据",
    policies: {
      "approval_policy.high_risk_canon_change": "作品变更采纳",
      "approval_policy.long_run_budget_gate": "高预算执行确认",
    } as Record<string, string>,
    policyFallback: "其他授权依据",
    riskLabels: {
      HIGH: "高风险",
      MEDIUM: "中风险",
      LOW: "低风险",
    } as Record<string, string>,
    decisions: {
      ACCEPTED: "已采纳",
      EDITED_ACCEPTED: "编辑后采纳",
      DISCARDED: "已放弃",
      REJECTED: "已拒绝",
      CANCELLED: "已取消",
      CONFIRMED: "已确认",
    } as Record<string, string>,
    fallback: "已记录",
  },
  replayUnavailable: "这轮没有可显示的已保存解释。",
  replayComplete: "基于本轮已保存的推理记录生成回放。",
  replayPartial: "这轮运行记录不完整，只展示已保存的部分说明。",
  replayNoProvider: "回放只读取已保存记录，不会重新调用模型。",
  authoringHistory: {
    summary: (summary: string) => `较早创作过程：${summary}`,
    omissions: (omissions: string) => `省略说明：${omissions}`,
    sources: (sources: string) => `参考来源：${sources}。`,
  },
  memoryWindow: {
    applied: (chapter: string) => `作品事实已按目标章过滤：${chapter}。`,
    noTarget: "本轮未定位目标章，作品事实未按有效窗过滤。",
    unknownTarget: "目标章未知，作品事实沿用既有回退（未知不约束）。",
  },
  previousDialogueSummary: (topic: string) => `上一轮围绕「${topic}」展开，AI 已给出回应。`,
  previousAuthorMention: (topic: string) => `上一轮作者提到「${topic}」。`,
  previousAssistantReply: "上一轮 AI 已给出回应。",
  reasons: {
    noToolNeeded: "本轮由 AgentRun 对话模式处理，不需要调用工具或写入作品状态。",
    exploratoryOnly: "本轮是在探索创作方向，候选内容不会自动写入作品档案、设定或正文。",
    userRequestedDiscussion: "你提出的是讨论或解释请求，系统没有执行写入动作。",
    profileExecution: "本轮执行了已记录的任务步骤；执行结果不等于作品内容已采纳。",
    runFailed: "本轮运行失败，未交付正式工具结果；实际执行记录仍独立保留。",
    toolWasDispatched: "本轮实际调用了工具；调用本身不表示草稿已生成或内容已采纳。",
    toolNotDispatched: "本轮请求未通过调用前检查，未调用工具，也没有因此写入作品。",
    microPlanEvaluated: "系统先评估了执行计划，再按权限和范围决定是否继续。",
    microPlanFailed: "执行计划生成失败，系统已降级为安全的 AI 回应。",
    confirmationRequired: "本轮需要你的确认，系统不会在确认前执行高影响操作。",
    clarificationRequired: "系统缺少必要信息，需补充后才能继续推进。",
    rejected: "系统拒绝执行本轮请求，并保留了拒绝原因摘要。",
    safeFallback: "系统保留了本轮的安全解释摘要。",
  },
  evidenceUsage: {
    supplyCounts: (baseCount: number, observationCount: number) =>
      `本轮供给材料：基础背景 ${baseCount} 项，按需求证观察 ${observationCount} 项。`,
    usedValid: (usedCount: number) =>
      `证据引用核对：模型声明使用 ${usedCount} 项，全部在已供给范围内。`,
    unknown: "材料使用声明：尚无可核定的声明，不能据此判断模型实际使用了哪些材料。",
    noClaim: "材料使用声明：模型明确提交了空声明，不代表系统证明未使用材料。",
    executionSource: (count: number) =>
      `执行来源：系统核定目标材料的真实读取依据 ${count} 项（不等同于模型使用声明）。`,
    unboundDetected: (unboundCount: number) =>
      `证据引用核对：发现 ${unboundCount} 项超出本轮供给范围的引用，系统已标记未绑定。`,
  },
  qualityReview: {
    passed: "正文质量复核：已完成，未发现需提示的问题。",
    warnings: "正文质量复核：已完成，已随草稿附上复核提示。",
    unavailable: "正文质量复核：未能完成，不影响原稿审阅。",
  },
  omissionPrefix: (summary: string) => `材料裁剪说明：${summary}。`,
  replayMissing: {
    prefix: (items: string) => `回放缺失项：${items}。`,
    labels: {
      turn_result_ref: "本轮结果快照",
      tool_trace_refs: "工具执行记录",
      authoring_transcript: "对话历史记录",
    } as Record<string, string>,
    fallback: "部分运行记录",
  },
  executionCounts: {
    run: (count: number) => `该运行已记录累计调用模型 ${count} 次。`,
    step: (count: number) => `生成此结果的步骤实际调用模型 ${count} 次。`,
    operation: (count: number) => `本次操作实际调用模型 ${count} 次。`,
  },
  profileExecution: {
    materials: (count: number) => `本轮盘点读取了 ${count} 项材料。`,
    batchFallback: "本轮采用分批盘点，结论按实际分批材料范围解释。",
    coverage: (evaluated: number, skipped: number) =>
      `审读规则：已执行 ${evaluated} 项，未执行 ${skipped} 项。`,
    incompleteCoverage: "未执行的规则不构成已检查且无偏离的结论。",
    findings: (count: number) => `已执行的规则发现 ${count} 项偏离。`,
  },
  recoveryApplied: "系统已使用降级恢复策略。",
  // WR01c：why 弹窗结构化使命区块（一句话行升区块，statement+逐条+依据标签）。
  missionSection: {
    chapterLabel: "本章使命",
    planningLabel: "本轮规划使命",
    advancePrefix: "必须推进：",
    avoidPrefix: "不得：",
    basisPrefix: "依据：",
  },
  toolNotCalled: (name: string) => `本轮未调用工具：${name}。`,
  toolUsed: (name: string) => `本轮使用了工具：${name}。`,
  toolWithStatus: (name: string, status: string) =>
    `本轮使用了工具：${name}，结果状态为 ${status}。`,
} as const;

export function candidateContinuationText(title: string, pitch: string): string {
  return `继续聊「${title}」这个方向：${pitch}`;
}

export function candidateDiscussionCollapsedText(title: string): string {
  return `已沿「${title}」继续讨论`;
}

export const WORKSPACE_RUNTIME = {
  currentWorkTitle: "当前作品",
  connectionBooting: "启动中",
  connectionConnecting: "正在连接",
  connectionConnected: "已连接",
  connectionDegraded: "连接不稳定",
  connectionFailed: "离线",
} as const;

// ============================================================
// 作品档案（docs/design/ui/43-structure-panel.md）
// ============================================================

export const STRUCTURE_PANEL = {
  title: "作品档案",
  noWork: "尚未创建设定",
  unnamedWork: "未命名作品",
  stats: {
    volumes: "卷",
    drafts: "草稿",
    characters: "角色",
    memories: "设定",
    pending: "待采纳",
  },
  tabs: {
    overview: "概览",
    outline: "大纲与结构",
    character: "角色",
    foreshadowing: "伏笔",
    rule: "经验规则",
    memory: "记忆",
    ledger: "脉络",
  },
  // VS-00G CP5d（OQ7 用户可见名）：AI 工作假定的可见裁决面。
  assumptions: {
    sectionTitle: "暂定设定",
    badge: "【暂定】",
    hint: "这些是 AI 从盘点中暂用的设定，创作时会带【暂定】标注参考；确认后进入正式档案，否决后停止使用。",
    confirmLabel: "确认",
    discardLabel: "否决",
    actionFailed: "暂定设定操作失败，请重试。",
    roleLabels: {
      PROTAGONIST: "主角",
      ANTAGONIST: "反派",
      SUPPORTING: "配角",
      MINOR: "次要角色",
      ENSEMBLE_POV: "群像视角",
    } as Record<string, string>,
  },
  profile: {
    sectionTitle: "立项设定",
    title: "作品名",
    genre: "题材",
    premise: "前提",
    theme: "主题",
    mainGoal: "主线目标",
    coreSellingPoint: "核心卖点",
    targetReader: "目标读者",
    tonePreference: "基调",
    // VS-00G CP4d：全书规划三字段（契约 §2.4；用户可见词「全书规划」）
    targetLength: "目标体量",
    plannedVolumes: "预计卷数",
    serialForm: "连载形态",
    revision: "修订号",
    updatedAt: "最后更新",
    emptyValue: "暂未填写",
    statusAccepted: "已确认",
    statusTentative: "待确认",
    statusDiscarded: "已废弃",
    statusUnknown: "状态未明",
    readonlyHint: "这些字段来自当前作品档案，只读展示；需要修改时请回到工作台对话提出修订。",
    reviseLabel: "提出立项修订",
    revisePrompt:
      "我想修订当前作品的立项设定，包括题材、核心卖点、目标读者和基调。请先生成一份待采纳的设定修订草稿，不要直接写入作品档案。",
    readFailureTitle: "作品档案读取失败",
    readFailureDescription:
      "当前无法读取作品立项设定。请检查同步状态后重试，失败期间不会编造档案内容。",
    readFailureRetryLabel: "重试读取",
  },
  // 模型执行/并发读取期间的档案读取状态：显示加载或读取失败，但保留上次已知快照不空白
  archiveStatus: {
    loading: "正在读取作品档案…",
    refreshing: "正在更新作品档案，先显示上次已知内容…",
    readFailed: "档案读取失败，下面是上次已知内容；模型执行结束后可重试刷新。",
    retryLabel: "重新读取",
  },
  pendingSection: "待采纳内容",
  pendingLabel: "待采纳",
  pendingFallbackTitle: "待审核内容",
  pendingFallbackContent: "这份草稿缺少可预览正文，请回到对话区查看原消息。",
  pendingSections: {
    overview: "待处理内容",
    outline: "待保存大纲",
    character: "待保存角色",
    foreshadowing: "待收录伏笔",
    rule: "待启用规则",
    memory: "待处理设定",
    ledger: "待处理内容",
  },
  pendingBadges: {
    overview: "待处理",
    outline: "大纲草稿",
    character: "角色草稿",
    foreshadowing: "伏笔草稿",
    rule: "规则草稿",
    memory: "设定草稿",
    ledger: "待处理",
  },
  pendingFallbackTitles: {
    overview: "待保存草稿",
    outline: "章节大纲草稿",
    character: "角色草稿",
    foreshadowing: "伏笔草稿",
    rule: "规则草稿",
    memory: "设定草稿",
    ledger: "待处理草稿",
  },
  pendingDestinations: {
    overview: "保存后进入对应作品档案。",
    outline: "保存后进入作品档案的大纲与结构，并作为后续章节生成依据。",
    character: "保存后进入角色档案。",
    foreshadowing: "保存后进入伏笔追踪。",
    rule: "保存后进入经验规则。",
    memory: "保存后进入作品记忆档案。",
    ledger: "保存后进入对应作品档案。",
  },
  pendingAcceptLabels: {
    overview: "保存到作品档案",
    outline: "保存到大纲",
    character: "保存角色",
    foreshadowing: "收入伏笔",
    rule: "启用规则",
    memory: "保存设定",
    ledger: "保存",
  },
  confirmedForeshadowingSection: "已确认设定",
  newForeshadowing: "新增伏笔",
  newForeshadowingPrompt:
    "请基于当前作品背景、设定和剧情走向，帮我想一个能贯穿多章的伏笔或悬念设定。",
  confirmedRulesSection: "已启用规则",
  ruleCountUnit: "条规则",
  newRule: "新建规则",
  newRulePrompt: "请基于当前作品风格和设定，帮我制定一条能约束后续创作的写作规则或风格规则。",
  acceptSetting: "采纳设定",
  requestRevision: "提出修改",
  discardPending: "放弃候选",
  detailTitle: "详情",
  detailHint: "详情为当前作品的只读档案，修改需回到工作台对话处理。",
  viewDetail: "查看详情",
  selected: "已选中",
  close: "关闭档案",
  detailRows: {
    narrativeRole: "叙事角色",
    role: "身份",
    aliases: "别名",
    state: "状态",
    recall: "召回",
    createdAt: "创建",
    updatedAt: "更新",
    lastReferencedAt: "最近引用",
    type: "类型",
    scope: "范围",
    source: "来源类型",
    weight: "权重",
    confidence: "置信度",
    referenceCount: "引用次数",
    version: "版本",
    tags: "标签",
    protection: "保护",
  },
  detailValues: {
    adopted: "已采纳",
    recallable: "可召回",
    notRecallable: "不召回",
    locked: "已锁定",
  },
  memory: {
    sectionTitle: "记忆治理",
    detailTitle: "记忆详情",
    countUnit: "条记忆",
    keywordPlaceholder: "搜索记忆…",
    allStatuses: "全部状态",
    emptyTitle: "暂无已收录记忆",
    emptyDesc:
      "所有记忆均由对话与设定盘点经作者确认后进入档案；在此可查看来源并执行锁定、标记过期或归档。",
    filteredEmptyDesc: "没有符合筛选条件的记忆。",
    lockAction: "锁定",
    unlockAction: "解锁",
    deprecateAction: "标记过期",
    archiveAction: "归档",
    actionPending: "处理中…",
    actionFailed: "记忆状态更新失败，请重试。",
    lockedHint: "已锁定记忆不可直接归档或标记过期，请先解锁。",
    revisionRelationTitle: "版本关系",
    supersededByNewer: "已被新版替代",
    supersedesOlder: "替代了旧版",
    traceTitle: "引用记录",
    traceLoading: "正在读取引用记录…",
    traceEmpty: "暂无引用",
    traceNoReason: "未记录说明",
    traceDialogueMatched: (snippet: string) => `对话匹配：「${snippet}」`,
    traceDialogueRecall: "对话上下文召回",
    traceSceneLabels: {
      memory_lifecycle: "治理动作",
      memory_lifecycle_blocked: "治理阻止",
      dialogue_context: "对话引用",
      recall: "召回引用",
    } as Record<string, string>,
    traceSceneFallback: "引用记录",
  },
  outlineEmptyTitle: "大纲与结构",
  // VS-00G §2.4：全书规划进度摘要——与收官守则注入 prompt 的口径同源（当前
  // N/M、全书 P%），作者看到的进度就是系统判断能否收官、R7 是否报提前收官的依据。
  // 只放摘要，权威字段仍在「概览 → 立项设定」（进度态不复制对象列表）。
  skeletonProgress: {
    label: "全书规划",
    words: (current: number, target: number, percent: number) =>
      `目标 ${target.toLocaleString("zh-CN")} 字 · 当前 ${current.toLocaleString("zh-CN")} 字（${percent}%）`,
    wordsWithoutTarget: (current: number) =>
      `当前 ${current.toLocaleString("zh-CN")} 字 · 目标体量未设定`,
    volumes: (current: number, planned: number) => `计划 ${planned} 卷 · 当前 ${current} 卷`,
    serialForm: (form: string) => form,
    missingHint:
      "尚未设定全书规划；可在概览发起设定盘点或补立项，规划到位后系统才会按目标体量约束收官。",
  },
  acceptedChapterPlanSection: "已采纳章节计划",
  chapterCountUnit: "章",
  generateChapterDraft: "生成正文草稿",
  // WR01b（43 §5.0.3）：落章计划的本章使命与作者裁决面；文案与暂定设定的「确认/否决」区分。
  chapterMission: {
    label: "本章使命",
    statusUnknown: "使命状态未知",
    statusLabels: {
      TENTATIVE: "【暂定】",
      CONFIRMED: "【已确认】",
      AUTHOR_EDITED: "【作者改写】",
    } as Record<string, string>,
    advancePrefix: "必须推进：",
    avoidPrefix: "不得：",
    basisPrefix: "依据：",
    confirmLabel: "确认使命",
    rewriteLabel: "改写使命",
    discardLabel: "作废使命",
    saveLabel: "保存改写",
    cancelLabel: "取消",
    statementLabel: "一句使命",
    advanceLabel: "必须推进（每行一条）",
    avoidLabel: "不得（每行一条）",
    hint: "写这一章之前 AI 推导的使命。确认或改写后，下次写这章直接按你的版本执行；作废后下次重新推导。",
    actionFailed: "本章使命操作失败，请重试。",
  },
  // WR01c（ADR-0024 S9）：工作级规划使命裁决块（大纲与结构 tab 顶部）。
  planningMission: {
    label: "本轮规划使命",
    statusUnknown: "使命状态未知",
    statusLabels: {
      TENTATIVE: "【暂定】",
      CONFIRMED: "【已确认】",
      AUTHOR_EDITED: "【作者改写】",
    } as Record<string, string>,
    advancePrefix: "必须推进：",
    avoidPrefix: "不得：",
    basisPrefix: "依据：",
    confirmLabel: "确认规划使命",
    rewriteLabel: "改写规划使命",
    discardLabel: "作废规划使命",
    saveLabel: "保存改写",
    cancelLabel: "取消",
    statementLabel: "一句使命",
    advanceLabel: "必须推进（每行一条）",
    avoidLabel: "不得（每行一条）",
    hint: "规划章节大纲之前 AI 推导的本轮使命。确认或改写后，下次规划直接按你的版本执行；作废后下次重新推导。",
    actionFailed: "规划使命操作失败，请重试。",
  },
  chapterPendingBadge: "待补足",
  chapterWrittenPrefix: "已写",
  chapterWordsUnit: "字",
  // B11C（43 §5.0.5）：大纲与结构 tab 逐章「场次计划」只读块。数据来自 `get_toc`
  // 章节投影 `plan_direction.scene_plans`（NEM04 三槽 + B11C 八槽）；只读展示，
  // 不新增 author_action。缺字段整行不渲染，无场次计划的章整块不渲染。
  scenePlans: {
    heading: (count: number) => `场次计划（${count} 场）`,
    sceneTitle: (seq: number, title: string) => `${seq}. ${title}`,
    // 基础三槽与组行标签（含全角冒号，与章节使命块的标签口径一致）。
    fieldLabels: {
      goal: "目标：",
      agendas: "议程：",
      emotion: "情绪：",
      causal: "因果：",
      information: "信息差：",
      dialogue: "对白：",
      sensory: "感官：",
    } as Record<string, string>,
    // 组内子槽标签（含全角冒号）：因果 / 信息差 / 对白三组按「子槽：值」内联。
    partLabels: {
      opposition: "阻力：",
      turn: "转折：",
      consequence: "后果：",
      reader_learns: "读者得知：",
      protagonist_learns: "主角得知：",
      remains_hidden: "仍隐藏：",
      surface_topic: "表面谈：",
      hidden_conflict: "暗里争：",
    } as Record<string, string>,
    partsLine: (parts: string[]) => parts.join("；"),
  },
  // B11A CP4-lite（43 §5.0.6 / VS-00J §2.1）：大纲与结构 tab 卷蓝图只读块。数据来自
  // `get_toc.volumes[].blueprint`（volumes.blueprint map 列）；只读展示，不新增
  // author_action。缺字段整行不渲染，无可显示内容的 blueprint 整块不渲染。
  volumeBlueprint: {
    heading: "卷蓝图",
    // 三态徽标口径与本章使命/规划使命一致；未知状态不显示（不暴露内部枚举）。
    statusLabels: {
      TENTATIVE: "【暂定】",
      CONFIRMED: "【已确认】",
      AUTHOR_EDITED: "【作者改写】",
    } as Record<string, string>,
    // 六个可见行标签（含全角冒号）；支线/高潮与节奏/新要素三组各自合并为一行。
    fieldLabels: {
      goal_conflict: "目标冲突：",
      arc_stage: "弧光阶段：",
      map_boundary: "地图边界：",
      subplots: "支线：",
      pacing: "高潮与节奏：",
      new_elements: "新要素：",
    } as Record<string, string>,
    // 组内子槽标签（含全角冒号）：按「子槽：值」内联，缺子槽不拼空洞。
    partLabels: {
      subplots_start: "启动：",
      subplots_advance: "推进：",
      subplots_close: "收束：",
      climaxes: "高潮章：",
      payoff_density: "爽点密度：",
      buffers: "缓冲章：",
      new_characters: "新人物：",
      new_settings: "新设定：",
      new_maps: "新地图：",
    } as Record<string, string>,
    partsLine: (parts: string[]) => parts.join("；"),
  },
  outlineEmptyWithWork: "用于把当前作品整理成卷纲和章纲。点击后会在对话区生成规划请求。",
  outlineEmptyNoWork: "先在工作台创建作品，AI 会帮你搭建大纲和分卷结构。",
  startPlanning: "规划卷章结构",
  startPlanningPrompt: "请基于当前作品规划卷章结构，并生成章节大纲。",
  noChapter: "暂无章节",
  acceptedCharactersSection: "已确认角色",
  characterCountUnit: "个角色",
  // 叙事角色分类标签（与后端 NarrativeRole 枚举对齐）
  // 已有角色但无人标记主角时的诚实提示
  protagonistUnsetHint: "尚未标注主角",
  characterEmptyTitle: "角色档案",
  characterEmptyWithWork:
    "在对话中说「创建角色」或「分析已有角色」，AI 会基于当前作品设计角色草稿。",
  characterEmptyNoWork: "先在工作台创建作品，AI 会在创作过程中自动提取角色信息。",
  createCharacter: "创建角色",
  createCharacterPrompt: "请基于当前作品背景、设定和已有角色，和我一起设计一个新角色。",
  foreshadowingEmptyTitle: "暂无伏笔设定",
  foreshadowingEmptyDesc: "在对话中说「创建主线大纲」或「构建世界观」，AI 会生成设定内容。",
  ruleEmptyTitle: "经验规则",
  ruleEmptyDesc: "在对话中说「导入风格样本」或「构建世界观」，AI 会生成写作规则和设定约束。",
  // 模块 9「脉络」（VS-00F CP4c / ui43 §5.0.1 命名拍板）：五账进度态 + 审读报告。
  // 只放进度与跳转，不复制伏笔/角色 tab 的对象列表（整合红线）。
  ledger: {
    threadsSectionTitle: "五条脉络",
    threadNames: {
      arc: "角色弧光",
      conflict: "主线冲突",
      promise: "题材承诺",
      information: "信息与伏笔",
      emotion_curve: "情绪曲线",
    },
    statusUnknown: "状态未知",
    statusLabels: {
      ON_TRACK: "延续中",
      STALLED: "停滞",
      DRIFTED: "已接受偏离",
      RESUMED: "回归",
      ACTIVE: "推进中",
      DORMANT: "搁置",
      OPEN: "待兑现",
      KEPT: "已兑现",
      BROKEN: "失守",
      LEAKED: "提前泄底",
      HIDDEN: "未揭示",
      PARTIALLY_REVEALED: "部分揭示",
      REVEALED: "已揭示",
      MATCHED: "相符",
      DEVIATED: "偏离",
      UNPLANNED: "计划外",
    },
    emptyThreads: "尚无脉络记录；采纳章节正文后系统会自动维护。",
    threadEmpty: "暂无记录",
    revisionReceipts: "修订回执",
    reviewReadFailed: "审读记录暂时无法读取，请重新打开作品档案。",
    prepareRevision: "准备修订",
    adjudicateFailed: "处置失败，请重试。",
    reviewStartFailed: "发起全书审读失败，请重试。",
    jumpHint: "角色与伏笔的对象详情在「角色」「伏笔」页查看；此处只看进度。",
    reportTitle: "审读报告",
    reportUpTo: (seq: number) => `截至第 ${seq} 章`,
    reportPendingChip: "待处置",
    reportResolvedChip: "已处置",
    reportEmpty: "暂无待处置的审读报告；系统每 10 章自动审读一次。",
    evidencePrefix: "证据：",
    dispositions: {
      revise_design: "修订设定",
      revise_prose: "修订正文",
      accept_drift: "接受走向",
      dismiss: "标记误报",
    },
    protagonistInventoryLabel: "发起盘点",
    protagonistInventoryStartFailed: "未能从这条审读结果发起设定盘点，请刷新后重试。",
    dispositionDone: "已处置",
    boundaryHint: "处置回对话区确认执行，不静默改写设定或正文；误报进入经验回路。",
    overviewLine: (count: number) => `最新审读：${count} 处偏离待处置`,
    overviewLineClear: "最新审读：无偏离",
    reviseDesignPrompt: (signal: string) =>
      `审读报告发现「${signal}」，我选择修订设定：请根据这条偏离生成待采纳的设定修订草稿，不要直接写入档案。`,
    reviseProsePrompt: (signal: string) =>
      `审读报告发现「${signal}」，我选择修订正文：请改写相关章节的正文，生成待采纳的正文草稿作为修订候选，保留原稿不覆盖。`,
  },
  factInventory: {
    label: "发起设定盘点",
    hint: "从已采纳正文提炼角色、规则与伏笔；提案逐项确认后才进入档案。",
    startFailed: "发起设定盘点失败，请重试。",
  },
  panelActions: {
    overview: {
      label: "发起综合修订",
      hint: "先在对话区表达需要调整的地方。",
      prompt: "我想梳理当前作品需要调整的地方。",
    },
    outline: {
      label: "发起大纲调整",
      hint: "新增、重排或修改卷章，转到对话区确认。",
      prompt: "我想调整作品的大纲与卷章结构。请先和我确认要改的范围，再生成方案。",
    },
    character: {
      label: "发起角色调整",
      hint: "新增或修改角色档案，转到对话区确认。",
      prompt: "我想新增或调整角色档案。请先根据当前作品设定帮我梳理修改方案。",
    },
    foreshadowing: {
      label: "发起伏笔调整",
      hint: "新增或调整伏笔，转到对话区确认。",
      prompt: "我想调整或新增伏笔",
    },
    rule: {
      label: "发起规则修订",
      hint: "新增或修订经验规则，转到对话区确认。",
      prompt: "我想新增或修订一条经验规则。请先根据当前作品风格和设定给出建议。",
    },
    memory: {
      label: "发起设定修订",
      hint: "新增或修订作品记忆须经对话候选采纳，不提供旁路手写写入。",
      prompt:
        "我想新增或修订当前作品的一条设定或记忆。请先结合现有档案生成待采纳草稿，不要直接写入作品事实。",
    },
    ledger: {
      label: "发起全书审读",
      hint: "审读在后台运行，结论回到对话区；脉络与报告只读。",
      prompt:
        "请对全书做一次审读：对照设计核查五条脉络（角色弧光、主线冲突、题材承诺、信息与伏笔、情绪曲线），产出审读报告，不要改动任何设定或正文。",
    },
  },
  aliasPrefix: "别名：",
  // AU12 角色身份归并（43 §5.0.2）：同名是同一人/别名/改名还是真重名只能由作者裁决。
  characterMerge: {
    openLabel: "并入其他角色…",
    dialogTitle: "并入其他角色",
    dialogHint:
      "同名可能是同一个人、别名或改名，也可能确实是两个同名角色。并入会把当前角色的档案行归并进所选角色，称呼保留为别名；此操作只整理档案，不修改任何正文。",
    targetLabel: "并入到",
    targetPlaceholder: "选择要保留的角色",
    keepNameLabel: "保留哪个主名？",
    keepTargetName: (name: string) => `保留「${name}」（当前名转为别名）`,
    keepSourceName: (name: string) => `改用「${name}」（原主名转为别名）`,
    consequence: (source: string, target: string) =>
      `「${source}」的档案行将并入「${target}」并从角色列表隐藏；弧光记录随之归一。`,
    confirmLabel: "确认并入",
    cancelLabel: "取消",
    actionFailed: "并入失败，角色状态可能已变化，请刷新后重试",
    noTargets: "没有可并入的其他角色",
  },
  // U3-B4（43 §5.0.7）：只准备可编辑的下一卷目标，发送仍由主输入框负责。
  planNextVolume: {
    sectionTitle: "后续卷规划",
    label: "规划下一卷",
    hint: "将下一卷目标准备到输入框，确认发送后才开始规划。采纳前不改动档案。",
  },
} as const;

// ============================================================
// 阅读模式
// ============================================================

export const READING = {
  modeTitle: "阅读模式",
  backToWorkbench: "返回工作台",
  connectionRequired: "连接作品后才能读取正文。",
  projectionStale: "投影状态：已过期",
  projectionStaleDescription: "底层设定已有变更，当前阅读的可能不是最新版本。",
  refreshProjection: "刷新投影",
  projectionRebuilding: "投影状态：重建中",
  projectionRebuildingDescription: "正在读取最新章节，请稍候。",
  projectionFailed: "投影状态：重建失败",
  projectionFailedDescription: "未能完整读取最新章节，请重试。正文没有被改动。",
  retryProjection: "重试",
  totalWordsLabel: "全书有效字数",
  chapterWordsLabel: "本章有效字数",
  wordsUnit: "字",
  shortChapterBadge: "短章",
  emptyChapterBadge: "待补足",
  milestoneProgressLabel: "P1 进度",
  milestoneMetLabel: "已达 P1 目标",
  chaptersBelowMinSuffix: "章待补足",
  auditMissingChapters: (missing: number, planned: number) => `缺章 ${missing}/${planned}`,
  auditDuplicateParagraphs: (count: number) => `重复段落 ${count}`,
  auditDuplicateChapters: (count: number) => `重复章 ${count}`,
  auditClean: "缺章与重复结构未检出",
  emptyChapterBody: "本章尚无已采纳正文，待补足。",
  sceneEmptyBody: "（该场景暂无已采纳正文）",
  exportLabel: "导出全书",
  exportInProgress: "导出中…",
  exportSuccessPrefix: "已导出到",
  exportFailurePrefix: "导出失败：",
  exportDialogTitle: "导出全书",
  exportSelectDirectoryLabel: "选择导出目录",
  exportSelectDirectoryPrompt: "请选择保存导出文件的文件夹",
  exportProgressLabel: "导出进度",
  exportSuccessTitle: "导出完成",
  exportErrorTitle: "导出失败",
  exportCloseLabel: "关闭",
  exportConfirmLabel: "确定",
} as const;
