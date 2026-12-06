// 作者可见文案统一真源（仅保留现役界面文案）。

export const WORKBENCH = {
  userDisplayName: "你",
  assistantDisplayNameDefault: "AI 助手",
  desktopSidecarStarting: "桌面后端仍在启动，请稍候后重试。",
  desktopSidecarFailed:
    "桌面后端未启动成功；请重启应用。若持续失败，查看数据目录下 log/sidecar.out。",

  // Author Question
  authorQuestionAnswered: "已收到回复",
  authorQuestionClosed: "此问题已结束",
  authorQuestionAnswerModeLabel: "回答当前问题",
  authorQuestionDecisionNeeded: "需要你决定",
  authorQuestionAnswerModeHint: "也可以直接在下方输入回复。",
  authorQuestionAnswerModeNewDiscussion: "开始新讨论",
  authorQuestionAnswerModeOnlyChoices: "请选择上方选项继续。",
  authorQuestionAbandon: "放弃此问题",
  authorQuestionWaitingFor: (minutes: number) => `已等待 ${minutes} 分钟`,
  authorQuestionWaitingForHours: (hours: number) => `已等待 ${hours} 小时`,
  authorQuestionReadOnlyPending: "等待你的回答",
  authorQuestionRecordLabel: "创作问题记录",

  // Transcript Compaction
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

  // Context Window Settings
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

  // Sessions
  sessionSearchPlaceholder: "搜索会话",
  sessionSearchHitsTitle: "匹配消息",
  sessionSearchEmpty: "没有匹配消息",
  sessionCreate: "新建会话",
  sessionNewTitle: "新会话",
  sessionArchive: "归档会话",
} as const;

export const WORKSPACE_RUNTIME = {
  currentWorkTitle: "当前作品",
  connectionBooting: "启动中",
  connectionConnecting: "正在连接",
  connectionConnected: "已连接",
  connectionDegraded: "连接不稳定",
  connectionFailed: "离线",
} as const;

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
