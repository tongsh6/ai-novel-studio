// 作者可见文案统一真源（按 COMMON / WORKBENCH / ARCHIVE / READING / SETTINGS 分域，遵循 docs/design/ui/47-ui-copy-guidelines.md）。
import {ProfileKey, type AuthorEdit, type ChangedScope, type CreationTarget, type WorkProfile, type WorkStats} from "./schemas";

const scopeNames: Record<ChangedScope, string> = {
  prose: "正文", profile: "作品概况", characters: "人物档案", rules: "设定",
  foreshadowing: "伏笔与剧情事实", outline: "大纲",
};

export function profileValue(field: string, value: unknown): string | null {
  const text = typeof value === "number" ? value.toLocaleString("zh-CN") : value;
  if (typeof text !== "string" || !text.trim()) return null;
  if (field === ProfileKey.target_length) return `${text} 字`;
  if (field === ProfileKey.planned_volumes) return `${text} 卷`;
  return text;
}

export function bookPlanSummary(profile: WorkProfile, stats: WorkStats): string {
  const details: string[] = [];
  if (profile.planned_volumes != null)
    details.push(`预计 ${profile.planned_volumes} 卷，已有 ${stats.volumes} 卷`);
  if (profile.target_length != null)
    details.push(`目标 ${profileValue(ProfileKey.target_length, profile.target_length)}，正文 ${profileValue(ProfileKey.target_length, stats.words_total)}`);
  if (profile.serial_form) details.push(profile.serial_form);
  return details.join(" · ");
}

function deliveryTime(value: string, seconds=true): string {
  return new Date(value).toLocaleString("zh-CN", {
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    second: seconds?"2-digit":undefined,
    hourCycle: "h23",
  });
}

const settingCategories = new Map([
  ["world_rule", "全书世界规则"],
  ["foreshadowing", "伏笔"],
  ["plot_fact", "剧情事实"],
  ["style_rule", "风格规则"],
  ["constraint", "创作约束"],
]);

// Confirmed memories and adoption receipts carry the archive type.
export function settingTypeName(type: unknown) {
  return typeof type === "string" ? settingCategories.get(type.toLowerCase()) : undefined;
}

export const COMMON = {
  cancel: "取消",
  confirm: "确认",
  close: "关闭",
  save: "保存",
  loading: "加载中…",
  dismissNotice: "关闭提示",
  untitledWork: "未命名作品",
  fullBookScope: "全书",
  positionedTitle: (position: string | null | undefined, title: string) =>
    [position, title].filter(Boolean).join(" "),
} as const;

export const DRAFT_REVIEW = {
  independent:"单独", original: "查看原稿", expand: "展开", shrink: "收起", read: "全文", change:"看改动",
  changedBasis: "取舍已变，仍可继续改。原样采用需重新讨论。",
  basis:"版本与依据", choose:"以这稿继续改", compare:"对照", more:"更多操作",
  compareWith: (name:string)=>"对照"+name,
  authoring: (name:string)=>"基于"+name+"修改", returnToBase:"回到底稿",
  version:(n:number)=>"第"+n+"稿", revision:(name:string)=>"从"+name+"改来",
  selected:(name:string)=>"正在看"+name, draft:"正文稿",
  adoption:(name:string)=>"采用"+name, edit:"手动修改", later:"稍后决定", resume:"继续审阅",
  group:(n:number)=>n>1?"这 "+n+" 稿稍后决定":"稍后决定",
  justOne:"只暂缓这一稿", count:(n:number)=>n+" 个版本",
  unsent:"有未发手改", keepEdit:"保留手改，查看原稿", returnEdit:"继续手改",
  submitEdit:(name:string)=>"修改后采用"+name,
  consult:"查证或试读", revise:"发送", pick:"仅改选段", clearSelection:"取消选段",
  selection:(excerpt:string)=>"选段「"+excerpt+"」",
  input:(name:string)=>"就"+name+"提问，或说说想怎么改…",
  note:"这份稿的未发意见", finalEdit:"查看实际采用的手改正文", origin:"查看交付原文", context:"查看提问时的说明", trial:"只在对话里试读", deliver:"另交新稿", keepOriginals:"选择只用于这次创作，原稿仍保留。",
  delivery:"回答后怎么继续",
  unavailable:"这些稿件的状态已改变，请停止本轮后重新核对。",
  scroll:"稿件正文",
  before:"原写法", after:"新写法", unchanged:"这两稿的正文相同。",
  discussion:"回到对话", review:"回到审稿",
  paused:(n:number)=>"已保留 "+n+" 份稿件，可在「稍后决定」继续审阅。",
  ready:"已恢复审阅，尚未定稿。",
  saveFailed:"未能在本机保存审阅进度。请先保留手改和未发的内容。",
  last:(name:string)=>"上次看到"+name,
  viewDrafts:"对照原稿", showQuestion:"返回问题",
} as const;

export const WORKBENCH = {
  userDisplayName: "你",
  authorRoleLabel: "作者",
  assistantDisplayNameDefault: "AI 助手",
  creationSystemNotice: "创作提示",
  discussionLoading: "正在读取创作记录…",
  discussionReadFailed: "暂时无法读取最新讨论记录，请重新打开当前会话。",
  discussionCreateFailed: "未能开启新会话，请稍后再试。",
  discussionArchiveFailed: "未能归档这段讨论，请稍后再试。",
  discussionEarlierReadOnly: "正在查看较早的讨论记录（只读）",
  discussionHistoryReadOnly: "正在查看历史会话（只读）",
  discussionReturnLatest: "返回本会话最新讨论",
  discussionReturnActive: "返回当前活跃会话",
  discussionLoadOlder: "加载更早消息",
  discussionRegionLabel: "会话消息",
  creationAssistantLabel: "创作助手",
  creationWorkingLabel: "创作助手 · 处理中",
  creationStop: "停止",
  creationStopping: "正在停止",
  creationStopLabel: "停止创作",
  compactSession: "整理上下文",
  compactSessionHint: "整理较早的只读资料，保留原始讨论和最近创作要求。",
  compactSessionRunning: "正在整理上下文…",
  compactSessionStopping: "正在停止整理…",
  compactSessionStop: "停止整理",
  compactSessionResults: {
    compacted: "上下文已整理，原始讨论记录仍然保留。",
    no_change: "没有可安全整理且能节省上下文空间的内容。",
    count_unavailable: "当前模型无法提供可靠的上下文计量，本次未整理。",
    cancelled: "已停止整理，原始讨论记录仍然保留。",
    session_read_only: "当前会话已不再可写，本次未整理。",
    failed: "本次整理未能完成，请查看当前会话。",
  },
  compactSessionUnknown: "暂时无法确认整理操作的状态，请查看当前会话。",

  creationSupplement: "补充",
  creationSend: "发送",
  creationSupplementHint: "补充你的创作要求，调整这轮创作…",
  composerDefaultPlaceholder: "告诉助手接下来要规划、起草、修改或查证什么…",
  composerShortcutHint: "Enter 发送 · Shift+Enter 换行",

  // Top bar & Work management
  workLoading: "加载作品中…",
  workSwitcherTitle: "切换或管理作品",
  workCreate: "新建作品",
  workRename: "重命名作品",
  workRenameItem: (title: string) => `重命名 ${title}`,
  workDiscardItem: (title: string) => `移除 ${title}`,
  workTitleLabel: "作品书名",
  workTitlePlaceholder: "输入作品书名",
  workDiscardTitle: "移除作品",
  workDiscardConfirm: "确认移除",
  workDiscardDesc: (title: string) =>
    `确定要从作品列表中移除《${title}》吗？移除后该作品将不再显示在工作台中。`,
  workOpenFailed: "暂时无法打开作品，请重新打开创作工作台。",
  workOperationFailed: "未能完成作品操作，请查看最新作品列表。",
  workDiscardFailed: "未能移除作品，请查看最新作品列表。",

  creationTargetLabel: (target: string) => `拟写：${target}`,
  creationPositionHint: (position: CreationTarget["relative_position"]): string | null => {
    const {
      prior_empty,
      prior_unwritten,
      following_with_prose,
      unknown_volumes_before,
      unknown_volumes_after,
      nearest_prior_prose,
      nearest_following_prose,
    } = position;
    if (
      prior_empty === 0 &&
      prior_unwritten === 0 &&
      following_with_prose === 0 &&
      unknown_volumes_before === 0 &&
      unknown_volumes_after === 0
    ) {
      return null;
    }
    return [
      prior_empty > 0 ? `前方 ${prior_empty} 个空章位` : null,
      prior_unwritten > 0 ? `前方 ${prior_unwritten} 章暂无正文` : null,
      unknown_volumes_before > 0 ? `前方 ${unknown_volumes_before} 个空卷的章数未定` : null,
      nearest_prior_prose ? `最近前文：${nearest_prior_prose.position_label}` : null,
      following_with_prose > 0
        ? `后方 ${following_with_prose} 章已有正文${nearest_following_prose ? `（最近：${nearest_following_prose.position_label}）` : ""}`
        : null,
      unknown_volumes_after > 0 ? `后方 ${unknown_volumes_after} 个空卷的章数未定` : null,
    ]
      .filter(Boolean)
      .join(" · ");
  },
  topBarReadingMode: "阅读模式",
  topBarReadingModeTitle: "阅读模式 (⌘⇧R)",
  topBarExport: "导出",
  topBarExportTitle: "导出全书 (⌘E)",
  topBarConnecting: "连接中",
  topBarArchive: "档案",
  topBarArchiveTitle: "切换作品档案 (⌘\\)",
  topBarSessionFallback: "会话",
  topBarSessionTitle: "切换或新建会话 (⌘N)",
  topBarModelSettings: "模型设置",
  topBarModelDisconnectedSuffix: " · 未连接",
  topBarModelConnectedTitle: "模型服务已连接，点击打开设置 (⌘,)",
  topBarModelDisconnectedTitle: "模型服务未连接，点击打开设置 (⌘,)",

  // Empty conversation is not evidence of an empty work.
  sessionWelcomeTitle: (workTitle: string) => `《${workTitle}》的新会话`,
  continueWelcomeTitle: (workTitle: string) => `继续《${workTitle}》的创作`,
  welcomeDescription:
    "你可以直接用自然语言和助手讨论设定、人物、大纲或起草章节。需要你决定时可以直接回答，也可以先放一放。正式改稿由你确认。",
  hasCreativeAssets: (overview: { profile_configured: boolean; volume_positions: number; chapter_positions: number; characters: number; memory_items: number }, pendingCount: number) =>
    overview.profile_configured || overview.volume_positions > 0 || overview.chapter_positions > 0 ||
    overview.characters > 0 || overview.memory_items > 0 || pendingCount > 0,
  sessionStarterPrompts: (
    overview: { profile_configured: boolean; volume_positions: number; chapter_positions: number; characters: number; memory_items: number } | null,
    pendingCount: number | null,
  ) => {
    const hasAssets = overview && pendingCount !== null && WORKBENCH.hasCreativeAssets(overview, pendingCount);
    if (!overview || pendingCount === null || hasAssets) {
      return [
        { label: "梳理创作进度", prompt: "咱们之前写到哪儿了？帮我捋一下。" },
        { label: "聊聊接下来的方向", prompt: "我们接下来可以怎么写？" },
        ...(pendingCount !== null && pendingCount > 0
          ? [{ label: "回看之前的稿件", prompt: "我们之前留了哪些写法？先看看，不改作品。" }]
          : []),
      ];
    }
    return [
      { label: "聊聊故事前提与基调", prompt: "我想先聊聊这部小说的故事前提和基调。" },
      { label: "构思人物", prompt: "帮我一起想想人物应该是什么样的。" },
      { label: "讨论故事开篇", prompt: "我们来聊聊这个故事怎么开头吧。" },
    ];
  },

  // Adoption feedback & card labels
  adoptionAdoptedNotice: "已采纳并写入作品档案。",
  adoptionEditedNotice: "该候选已修改后采纳，实际内容见最新记录。",
  adoptionDiscardedNotice: "已舍弃该候选。",
  adoptionAlreadyResolvedNotice: "该候选已经处理，请查看最新记录。",
  adoptionDiscussionRequired: "这份稿需要先讨论，尚未采纳。等当前对话空闲、处理好未发草稿后，可以再试。",
  discussionBusy: "这轮创作结束后可以再讨论，不会自动发送。",
  discussionWaiting: "助手在等你回答下方的问题。这轮结束后可以再讨论。",
  discussionHasDraft: "输入框里还有未发的内容。处理好后再讨论。",
  adoptionDiscussEdit: "带着修改讨论",
  adoptionEditBeforeDiscussion: "先修改再讨论",
  adoptionDiscussEditHint: "把下面的修改发给助手一起商量。不会直接改写作品。",
  contextChanged: (scopes: ChangedScope[]) =>
    `从构思这版到现在，${scopes.map((scope) => scopeNames[scope]).join("、")}有了变化。先讨论一下是否还合适。`,
  submittedEdit: (edit: AuthorEdit) => {
    const body = "edited_content" in edit
      ? edit.edited_content
      : edit.edited_items.map((item, index) =>
          `修改内容 ${index + 1}\n${item.body || "（删除分隔）"}`).join("\n\n");
    return "【作者实际编辑内容】\n" + body;
  },
  adoptionDiscussionStarted: "已将该候选及你的处理意愿带入对话，尚未采纳。",
  adoptionUnknownNotice: "暂时无法确认候选是否已处理，请查看最新记录。",
  adoptionDefaultType: "创作候选",
  adoptionDeliveredAt: (value: string) => `交付于 ${deliveryTime(value)}`,
  adoptionRevisionSource: (title?: string, deliveredAt?: string) =>
    deliveredAt
      ? `修订自${title ? `《${title}》` : "候选稿"}（${deliveryTime(deliveredAt)} 交付）`
      : "修订自已有候选（来源交付记录不可回查）",
  adoptionEditAriaLabel: "编辑候选内容",
  adoptionCancelEdit: "取消编辑",
  adoptionSaveAndAccept: "保存修改并采纳",
  adoptionAccept: "采纳",
  adoptionDiscussCandidate: "重新讨论",
  adoptionOccupiedReference: "历史参考 · 尚未采纳",
  adoptionDeferred: "已暂缓 · 尚未采纳",
  adoptionDeferredEffect: "此候选由你暂缓处理，原内容与裁决状态保留。恢复关注不等于采纳。",
  adoptionDefer: "暂缓",
  adoptionResume: "恢复待处理",
  adoptionDeferredNotice: "已暂缓该候选，未改变作品或采纳状态。",
  adoptionResumedNotice: "已恢复该候选的关注，采纳仍需核定当前资格。",
  fulfilled: "已随创作采纳",
  fulfilledProfile: "已保存的作品资料包含这份方案的全部内容，无需再次保存。",
  fulfilledCharacter: "人物档案已包含这份方案的全部改动，未覆盖其他内容。",
  adoptionClosed: "事项已结束 · 原稿保留",
  adoptionClosedNotice: "选中的旧稿已收进历史，仍可查看和重新讨论。",
  closeOriginal: "收起这份旧稿",
  originalAfterAdoption: (title: string, excerpt: string) =>
    `新方案已采纳。可把旧稿《${title}》收进历史。${excerpt ? "「" + excerpt + "」" : ""}`,
  originalsAfterAdoption: (count: number) => `这版已采纳。之前的 ${count} 份旧稿可以留着比较，也可以收进历史。`,
  reviewOriginals: (count: number) => `查看旧稿（${count}）`,
  originalSelection: "把哪些旧稿收进历史？",
  originalSelectionHint: "这里只列出这一版的前稿。收起后仍能查阅原文，没选的和其他写法留在原处。",
  keepOriginals: "先留着",
  confirmOriginals: (count: number) => count ? `收起选中的 ${count} 份` : "收起选中的旧稿",
  discussionSource: (title: string) => `讨论《${title}》时提出，单独考虑`,
  comparisonSource: (title: string) => `可对照《${title}》的另一稿`,
  joinRevision: "一起比较",
  separateRevision: "单独考虑",
  joinedRevision: "已放到同一组比较。每一稿都还在，可以分别决定。",
  separatedRevision: "这条写法已单独列出，原文和其他稿件都没有改动。",
  branchCount: (count: number) => `从同一稿改出的 ${count} 种写法`,
  adoptionCloseWith: (title: string, deliveredAt: string) =>
    `以《${title}》（${deliveryTime(deliveredAt)}）结束原事项`,
  adoptionClosedEffect: (title: string, deliveredAt: string) =>
    `你已选择已采纳方案《${title}》（${deliveryTime(deliveredAt)} 交付）结束此事项。原稿尚未采纳，仍可重新讨论。`,
  adoptionOccupiedEffect: "原创建场景已有正式正文，此稿仅保留参考，可重新讨论。",
  adoptionEditThenAccept: "修改后采纳",
  adoptionDiscard: "舍弃",
  adoptionFormattingPreview: "排版预览（应用生成）",
  adoptionProseEffects: {
    create: "创建本章正文。",
    append: "追加到当前正文末尾，原正文保持不变。",
    replace_scope: "采纳后替换整章正文，原稿保留在历史版本中。",
    format_only: "只调整选定分隔处的换行，全部字句和其他位置保持原样。",
    replace_segments: "只替换下列原文区间，其他正文保持不变。",
  } as Record<string, string>,
  adoptionInvalidProse: "该正文候选缺少有效修改范围，请舍弃后重新生成。",
  adoptionNotExecutable: "该候选暂无可用的采纳操作，请重新提出或舍弃。",
  adoptionNeedsDiscussion: "该候选暂无直接采纳资格，可保留原内容并重新讨论。",
  adoptionPendingDiscussion: "待重新讨论",
  adoptionUnsentEdit: "下方是你尚未提交的修改。",
  discussionReasons: {
    formal_context_basis_changed: "作品有了变化。先讨论一下这份稿是否还合适。",
    formal_context_basis_unknown: "还不能确认这份稿是否适用于现在的作品，可以先和助手核对。",
    prose_base_changed: "原稿所依据的正文版本与当前章不符，无法直接采纳。可以对照最新正文重新讨论。",
    work_decision_changed: "这份稿采用的取舍已变。原稿已保留，可以对照现在的想法重新讨论。",
    work_profile_review_required: "无法确认这份提案仍适用于当前作品概况。原稿已保留，可以对照最新概况重新讨论。",
    setting_category_required: "设定类别未明确，原稿已保留。可以重新讨论它在作品中的用途。",
    setting_revision_target_changed: "原规则已变化，这份旧稿不能直接采纳。可以对照当时的版本重新讨论。",
    character_revision_target_changed: "人物档案已变，不能直接采纳这份旧稿。你的原句已保留，可以重新讨论。",
  },
  characterAtProposal: "提案时的档案",
  characterOriginalWords: "你的原句",
  emptyList: "（空列表）",
  emptyObject: "（空对象）",
  emptyString: "（空字符串）",
  itemPosition: (position: number) => ` · 第${position}项`,
  adoptionMaterialCount: (count: number) => `已绑定 ${count} 项创作材料`,
  adoptionMaterialNone: "未绑定已有作品材料，可由作者确认此构想。",
  adoptionMaterialHistoricalUnknown: "此历史候选没有可核实的材料绑定。",
  adoptionMaterialAuthorText: "来源：作者原文登记",
  adoptionMaterialShow: "查看实际依据",
  adoptionMaterialHide: "收起实际依据",
  adoptionMaterialLoading: "正在读取创作时的材料…",
  adoptionMaterialUnavailable: "原始材料暂不可回查，不能据此核实出处。",
  adoptionMaterialHistorical: "这里保留了当时读取的材料，后续改动不会改写这份记录。",
  adoptionMaterialChapterCaution: "章节说明可能有误，请对照原文判断。",
  adoptionMaterialRecordedAt: (value: string) => `记录于 ${deliveryTime(value)}`,
  adoptionMaterialEdited: "这些是原提案的依据，不是作者编辑后文字的逐字出处。",
  adoptionMaterialPartial: "仅读取部分内容",
  adoptionAssetPart: (index: number, total: number) => ` · 对象片段 ${index}/${total}`,
  adoptionMaterialRange: (offset: number, returned: number, total: number) => {
    if (returned === 0) return `未读取正文，共 ${total} 个字符`;
    if (offset === 0 && returned === total) return `全文共 ${total} 个字符`;
    return `第 ${offset + 1}–${offset + returned} 个字符，共 ${total} 个`;
  },
  adoptionMaterialChapterContext: "取材时的章节说明（仅供回查）",
  adoptionMaterialChapterEmpty: "这次取材没有正文片段。",
  adoptionMaterialKinds: {
    decisions: "作者取舍",
    chapter: "章节正文",
    search_excerpt: "正文检索片段",
    character: "人物档案",
    rules: "规则与约束",
    foreshadowing: "伏笔与剧情事实",
    profile: "作品概况",
    outline: "大纲设计",
  } as Record<string, string>,
  adoptionNoDisplayableContent: "暂无可展示的候选正文或预览。",
  adoptionHistoricalPositionUnknown: "章号未确定",
  adoptionHistoricalChapterNumber: (seq: number) => `第${seq}章`,
  adoptionStructureChange: "结构变更",
  adoptionSharedStructure: "采纳前须确认共同结构规划已采纳；无需等待其他正文候选。",
  adoptionRevisionItem: (index: number) => `修改内容 ${index}`,
  adoptionRevisionText: "仅改文字，保留分隔",
  adoptionRevisionRange: "明确修改范围，可改变分隔",
  adoptionRevisionBefore: "修改前",
  adoptionRevisionAfter: "修改后",
  characterCreateEffect: "此候选将新建人物，不修改已有档案。",
  characterFirstProfile: (name: string, preview: string) =>
    "采纳后为" + name + "补上小传。作者原话 · " + preview,
  characterRevisionEffect: "此候选修订现有人物，仅修改以下字段。",
  characterProfileFields: [
    ["name", "姓名"],
    ["role", "身份"],
    ["narrative_role", "叙事角色"],
    ["summary", "简介"],
    ["aliases", "别名"],
  ] as const,
  characterFieldEmpty: "未设置",
  settingEffect: (category: unknown, receipt: Record<string, unknown> | null | undefined) => {
    if (receipt) {
      const name = settingTypeName(receipt.type);
      return name ? `已记为${name}。` : null;
    }
    const name = typeof category === "string" ? settingCategories.get(category) : undefined;
    return name ? `采纳后记为${name}，收入作品档案。` : null;
  },
  settingReplacementEffect: "只替换这条全书世界规则的内容，沿用名称和标签，旧版保留为历史。",
  settingReplaced: "已替换全书世界规则的内容，旧版保留为历史。",
  settingAtProposal: (version: number) => `提案时的规则（第${version}版）`,
  settingProposedText: "当时的替换稿",
  settingReplacementBefore: (version: number) => `替代目标（第${version}版）`,
  adoptionStaleProse: "正文已经发生变化，本次未采纳。请重新读取并生成候选。",
  adoptionStaleMaterial: "创作时采用的材料已变化，本次未采纳。请重新核对材料并生成候选。",
  adoptionEditRejected: "无法核定修改内容，本次未采纳。请核对候选后重试。",
  structureCorrectionSucceeded: "已将所选空章移出当前目录，原章节资产与历史仍保留。",
  structureCorrectionUnavailable: "目录已更新，原操作已不可用，请查看最新目录。",
  structureCorrectionUnknown: "暂时无法确认目录操作是否已完成，请查看最新目录。",
  structureCorrectionFailureNotice: (reason: string): string | undefined => {
    switch (reason.replace(/^:/, "")) {
      case "slot_binding_stale":
      case "chapter_correction_unavailable":
      case "not_found":
        return "章节位置或正文已变化，本次未移除。请核对最新目录。";
      case "session_read_only":
        return "当前会话不可修改作品结构，请返回活跃会话。";
      case "submission_conflict":
        return "本次操作与已提交记录不一致，请查看最新目录。";
      default:
        return undefined;
    }
  },
  adoptionStalePosition: "实际创作位置或相关前后关系已变化，请重新读取并生成候选。",
  adoptionReservationRequired: "请先采纳共同结构规划；若规划已舍弃，请重新提出正文候选。",
  adoptionFailureNotice: (reason: string): string => {
    switch (reason.replace(/^:/, "")) {
      case "prose_position_stale":
        return WORKBENCH.adoptionStalePosition;
      case "creative_material_stale":
        return WORKBENCH.adoptionStaleMaterial;
      case "stale_prose_base":
        return WORKBENCH.adoptionStaleProse;
      case "stale_formatting_preview":
        return "排版预览与当前正文不一致，本次未采纳。请重新生成排版方案。";
      case "invalid_formatting_plan":
        return "排版位置或换行数量不符合要求，本次未采纳。";
      case "formatting_no_change":
        return "排版方案未产生实际变化，本次没有生成新版本。";
      case "structure_reservation_not_accepted":
        return WORKBENCH.adoptionReservationRequired;
      case "adoption_action_unavailable":
      case "adoption_source_changed":
      case "artifact_not_found":
        return "该候选的原操作已不可用，本次未处理。请查看最新记录。";
      case "setting_revision_unchanged":
        return "设定内容未变化，本次没有产生新版本。";
      case "setting_revision_source_required":
        return "设定替代目标未核定，本次未采纳。请重新读取原设定。";
      case "character_revision_unchanged":
        return "人物档案内容未变化，本次未修改。";
      case "character_revision_source_required":
        return "人物修订目标未核定，本次未采纳。请重新读取原档案。";
      case "invalid_character_fields":
      case "character_name_required":
        return "人物档案字段不符合要求，本次未采纳。";
      case "adoption_edit_unavailable":
        return WORKBENCH.adoptionEditRejected;
      default:
        return WORKBENCH.adoptionUnknownNotice;
    }
  },
  adoptionTypeLabels: {
    prose_fragment: "正文候选",
    outline: "大纲规划候选",
    structure: "作品结构候选",
    chapter_plan: "章节计划候选",
    character_seed: "人物档案候选",
    world_setting: "世界观与设定候选",
    work_profile: "作品概况候选",
  } as Record<string, string>,
  adoptionStatusLabels: {
    TENTATIVE: "待采纳",
    ACCEPTED: "已采纳",
    EDITED_ACCEPTED: "修改后已采纳",
    DISCARDED: "已舍弃",
    SUPERSEDED: "已替代",
    INVALIDATED: "已失效",
    ARCHIVED: "已归档",
  } as Record<string, string>,
  workProfileFields: [
    ["title", "书名"],
    ["genre", "题材"],
    ["tags","标签"],
    ["style_summary","写作风格"],
    ["synopsis","作品简介"],
    ["core_selling_point", "核心卖点"],
    ["premise", "前提"],
    ["theme", "主题"],
    ["main_goal", "主线目标"],
    ["target_reader", "目标读者"],
    ["tone_preference", "基调"],
    ["planned_volumes", "预计卷数"],
    ["serial_form", "连载形态"],
    ["target_length", "目标篇幅"],
  ] as const,

  creationControlNotice: (reason: string, operation: "send" | "stop" | "restore" | "skip") => {
    switch (reason) {
      case "storage":
        return "这条创作要求未能保存，尚未发送。请确认工作台能够正常保存记录后再试。";
      case "goal_version_changed":
        return "这轮创作的要求已经变化，请根据最新讨论继续提出要求。";
      case "question_changed":
        return "这道创作问题已经变化，请根据当前讨论中的问题回复。";
      case "session_busy":
        return "这段讨论还有一轮创作正在进行或收尾，请查看当前创作进度。";
      case "session_read_only":
        return "当前查看的是历史讨论，请返回正在进行的会话继续创作。";
      case "scope_mismatch":
        return "当前作品或讨论已切换，请确认创作要求的归属后再提交。";
      case "runtime_lost":
        return "这轮创作的实时进度已结束，请查看最新讨论记录。";

      case "not_found":
        return "暂时找不到这轮创作，请查看最新讨论记录。";
      case "run_not_running":
        return "这轮创作暂时不能接收补充要求，请查看最新讨论记录。";
      case "submission_conflict":
        return "这条提交身份已被其他内容使用，请查看已提交记录。";
      case "not_awaiting_author":
        return "这轮讨论已不再等待回复，请根据最新讨论继续提出要求。";
      case "empty_message":
      case "steer_requires_text":
      case "answer_text_required":
        return "请填写创作要求或回复后再发送。";
      case "session_not_found":
        return "这段讨论暂时无法找到，请重新打开作品中的会话。";
      case "work_id_required":
        return "请先打开要创作的作品。";
      default:
        // A timed-out command may already have taken effect. Do not encourage
        // another submission or display internal reason strings as copy.
        if (operation === "stop") return "暂时无法确认本轮创作是否已经停止，请查看当前创作状态。";
        if (operation === "skip") return "暂时无法确认是否已跳过，请查看当前问题。";
        if (operation === "restore") return "暂时无法恢复创作进度，请重新打开当前会话查看。";
        return "暂时无法确认这条消息是否已送达，请先查看当前讨论。";
    }
  },
  desktopSidecarStarting: "桌面后端仍在启动，请稍候后重试。",
  desktopSidecarFailed:
    "桌面后端未启动成功；请重启应用。若持续失败，查看数据目录下 log/sidecar.out。",

  // Author Question
  resumeAnswer: "继续回答",
  resumeQuestion: "上次停在这里",
  revisitQuestion: "这个问题的依据已经变化",
  recheckQuestion: "重新核对",
  recheckHint: "会按当前作品和原来的要求再核对一次。未发的意见不会自动提交。",
  unsentReply: "未发送的回答",
  skipQuestion: "跳过本题",
  skipQuestionHint: "先回答下一题，这一题仍保留。",
  changeGoal: "改做别的",
  returnToQuestion: "返回问题",
  replaceGoalHint: "发送新要求会结束本轮未答问题，已作出的决定仍保留。",
  authorQuestionAnswered: "已收到回复",
  authorQuestionClosed: "此问题已结束",
  authorQuestionDecisionNeeded: "需要你决定",
  authorQuestionOptional: "可稍后回答",
  authorQuestionAnswerModeNewDiscussion: "开始新讨论",
  authorQuestionAnswerModeOnlyChoices: "请选择上方选项。",
  authorQuestionReplyLabel: "回复此问题",
  authorQuestionResume: "回答并继续",
  authorQuestionRequired: "需要先决定",
  discussionOnly: "只用于本次讨论",
  trialAnswer: {
    badge: "只用于本次试读，原问题保留",
    input: "先查证，或写下这次想试的走向…",
    submit: "按此试读",
  },
  groupFirst: { hint: "答齐后一起提交", submit: "下一题" },
  groupNext: { hint: "前面的答案已保存，答齐后一起提交", submit: "下一题" },
  groupLast: { hint: "前面的答案已保存，回答本题将提交整组", submit: "提交整组" },
  decisionAnswer: {
    badge: "明确的决定可记入「已定取舍」",
    input: "先查证，或写下你对这件事的决定…",
    submit: "提交答复",
  },
  laterPauseHint: "可以停止本轮，原问题会保留。",
  authorQuestionDeferred: "已放到稍后决定",
  questionLater: "稍后决定",
  questionLaterHint: "放入作品档案的「稍后决定」，留到以后的创作再处理。",
  laterCheck: "先查证",
  laterAnswerHint: "输入问题先查证，或写下你的决定…",
  authorQuestionReplyPlaceholder: "输入对此问题的答复…",

  // Transcript Compaction
  transcriptCompactionSummary: (count: number) =>
    `较早的 ${count.toLocaleString("zh-CN")} 项创作过程已整理`,
  transcriptCompactionExpandLabel: "查看已整理的较早创作过程",
  transcriptCompactionTitle: "已整理的较早记录",
  transcriptCompactionReason: (toolExchanges: number, scopeUpdates: number) => {
    const categories = [
      toolExchanges > 0 ? `已完成操作 ${toolExchanges.toLocaleString("zh-CN")} 项` : null,
      scopeUpdates > 0 ? `工作范围记录 ${scopeUpdates.toLocaleString("zh-CN")} 条` : null,
    ].filter((category) => category !== null);
    return `为了保持这次创作始终清晰连贯，系统整理了较早的记录：${categories.join("、")}。`;
  },
  transcriptCompactionKept: "原始记录仍然保留，不会被删除或改写。",
  transcriptCompactionSources: (list: string) => `涉及：${list}`,
  transcriptCompactionOpenHistory: "查看完整记录",

  // Context Window Settings (preserved on WORKBENCH for existing consumers/tests)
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

export const PROFILE = {
  basic: "基本资料",
  plan: "创作进度",
  direction: "创作方向",
  editBasic: "编辑资料",
  editPlan: "设置目标",
  editDirection: "编辑方向",
  labels: {
    ...Object.fromEntries(WORKBENCH.workProfileFields),
    pen_name: "署名",
    writing_status: "创作状态",
  } as Record<ProfileKey, string>,
  hints: {
    pen_name: "作者名或笔名",
    genre: "如历史悬疑",
    tags: "用顿号分隔",
    style_summary: "如白描、短句、少议论",
    tone_preference: "如冷峻、克制",
    synopsis: "向读者介绍这部作品",
    serial_form: "如连载、短篇",
    writing_status: "如构思中、连载中、修订中",
    main_goal: "主线最终要走向哪里",
    premise: "故事从怎样的局面开始",
    theme: "想通过这个故事表达什么",
    core_selling_point: "故事最吸引读者的地方",
    target_reader: "希望谁来读",
    planned_volumes: "卷",
    target_length: "字",
  } as Partial<Record<ProfileKey, string>>,
  missing: "未填写",
  noBasics: "可补充署名、题材、文风和简介。",
  noDirection: "可记录故事前提、主题和主线目标。",
  noTime: "暂无创作记录",
  cover: "作品封面",
  addCover: "添加封面",
  chooseCover: "选择封面",
  replaceCover: "更换封面",
  removeCover: "移除封面",
  imageHint: "PNG、JPG 或 WebP，最多 5 MB",
  imageError: "这张图片无法使用，请选择 5 MB 以内的 PNG、JPG 或 WebP 图片。",
  coverUnavailable: "封面读取失败",
  retry: "重试",
  loading: "正在读取作品资料…",
  error: "作品资料暂时无法读取。",
  saved: "已保存",
  free: "按需填写，留空不设目标。",
  conflict: "作品资料已有新版。你的输入已保留，请核对更改后再保存。",
  recheck: "核对新版",
  latest: "当前内容",
  failed: "还无法确认保存结果，输入已保留，请重试。",
  invalid: "请检查书名和目标数值，修改后再保存。",
  badTitle: "书名需为 1 至 120 个字。",
  badCount: "请输入正整数，或留空。",
  progress: "正文",
  chapters: "卷章",
  recent: "最近创作",
  timestamp: (date: string) => deliveryTime(date, false),
  words: (n: number) => n.toLocaleString("zh-CN") + " 字",
  volumes: (n: number) => n.toLocaleString("zh-CN") + " 卷",
  chaptersCount: (n: number) => n.toLocaleString("zh-CN") + " 章",
  proseChapters: (n: number) => n + " 章有正文",
  target: (s: string) => "目标 " + s,
  author: (name: string) => name + " 著",
  more: "展开全文",
  less: "收起",
  discuss: "和助手梳理",
  prompt:
    "请结合这本书已有的作品资料和正文，和我一起梳理故事的核心卖点、前提、主题与主线目标。先讨论，不改作品。",
  existingDraft: "输入区已有草稿，请先处理草稿。",
} as const;

export const WORK_DECISIONS = {
  title: "已定取舍",
  linked: "已关联档案",
  unspecified: "未指定",
  mentioned: "按字样找到，尚未确认归属",
  previous: "上一页",
  next: "下一页",
  choices: "查找全部原稿",
  later: "稍后决定",
  answeredTopic: "当时的问题",
  laterEmpty: "还没有暂缓的问题。",
  currentQuestion: "现在需要决定的问题已在对话下方展开。",
  answer: "现在决定",
  settle: "确定",
  answerLabel: "写下你的决定",
  leave: "不再考虑",
  related: "相关取舍",
  find: "查找已定取舍",
  noMatch: "没有找到相关取舍。",
  feedback: "本次取舍",
  remembered: (count: number) => `已记住 ${count} 项取舍`,
  chapterScope: (title?: string) => (title ? `仅《${title}》` : "仅限指定章节"),
  active: "已记住",
  changed: "后来已调整",
  withdrawn: "已撤销",
  unknown: "当前状态待核实",
  unresolved: "这项取舍还没有记下，请再明确一下原话或范围。",
  loading: "正在读取本书的取舍…",
  failed: "暂时无法读取本书的取舍。",
  original: "查看原话",
  adjust: "调整",
  withdraw: "撤销",
  cancel: "取消",
  save: "保存调整",
  retry: "重新读取",
  editLabel: "调整这项取舍",
  conflict: "这项取舍已变化，请核对最新内容。你的修改仍保留在这里。",
  error: "还无法确认是否保存，请核对最新结果。",
  scope: "本书",
  chapter: "仅限指定章节",
  empty: "尚无已记住的取舍。",
} as const;

export const PEOPLE = {
  eventHeading: "书中经历 · AI 整理",
  byText: "按原文字样查阅，尚未确认人物归属。",
  allExcerpts: (n: number) => "查看全部 " + n + " 处",
  fewerExcerpts: "收起其余经历",
  source: "查看原句",
  prepare: "请助手整理",
  draftReady: "输入区已有草稿，请先处理草稿。",
  excerptFailed: "暂时无法核对已有的人物选段。",
  excerptCount: (n: number) => "已整理 " + n + " 处原文",
  fromText: "书中提及",
  fromAuthor: (count: number) => "对话已定 " + count + " 项",
  settings: "对话中已定",
  settingsHint: "已有对话设定，尚未采纳小传。",
  automatic: "AI 整理",
  sketchSource: (count: number) => "根据下方 " + count + " 项对话设定整理，可在原话处调整。",
  unbound: "按原文字样查阅，整理内容不会自动写入小传。",
  outlinePrompt: (name: string) =>
    "请从已采纳正文中整理“" +
    name +
    "”的书中经历，选出能看出人物言行的原句，并告诉我依据在哪一章。分清同名和转述，未交代的动机留空。仅整理正文，不拟小传、不改稿。",
  search: "查人物或搜索正文",
  clear: "清空查找",
  back: "返回人物",
  backTo: (name: string) => "返回“" + name + "”",
  clues: "未定稿中的名字",
  clueHint: "点名字查原文。未采纳的内容不会写进小传。",
  drafts: (n: number) => n + " 份人物稿",
  edits: (n: number) => n + " 份相关稿",
  sameName: (n: number) => "同名新建稿 " + n + " 份",
  draftHeading: (name: string) => "“" + name + "”的人物稿",
  draftsOnly: "只按稿件中的姓名查找，未认定为同一个人。",
  noDrafts: "这里已没有待处理的人物稿。",
  allDrafts: "查看全部决策",
  noProfile: "还没有已采纳的小传。可以先查正文，也可以看看以前拟过的稿件。",
  notFound: "没有同名档案，也可以换个称呼查正文。",
  profile: "人物小传",
  confirmed: "作者已定",
  aliases: "已定别名",
  fold: "收起",
  expand: "展开全文",
  lookup: (text: string) => "原文查找 · " + text,
  searching: "正在查找当前正文…",
  counts: (chapters: number, count: number) => chapters + " 章 · " + count + " 处",
  hits: (count: number) => count + " 处",
  scope: (n: number) => "已查全部 " + n + " 章正文，按字面计数。",
  partial: (n: number, total: number) => "已查 " + n + " / " + total + " 章正文，仅统计已查部分。",
  empty: "还没有已采纳的正文。",
  noHit: (text: string) => "没有找到“" + text + "”这个字样，可以换个称呼。",
  more: "继续查后面的章节",
  failed: "正文暂时无法读取，查找内容已保留。",
  retry: "重试",
  updated: "书稿已有变化，请重新查找。",
  restart: "重新查找",
  previous: "上一处",
  next: "下一处",
  index: (i: number, n: number) => "第 " + i + " / " + n + " 处",
  read: "阅读此处",
  context: "原文上下文",
  textChanged: "这处原文已变化，请返回人物页重新查找。",
  noEntry: "这份人物档案已经变化。",
  backToSearch: "回到查找",
} as const;

export const ARCHIVE = {
  panelLabel: "作品档案",
  tabOverview: "概览",
  tabToc: "目录",
  tabCharacters: "人物",
  tabSettings: "设定与伏笔",
  tabPending: "创作决策",

  tocLoading: "正在读取目录…",
  tocUnavailable: "暂时无法读取目录。",
  tocNoAcceptedProse: "暂无已采纳正文",
  tocUnknownVolume: "尚未挂接卷对象，章位置数量未知",
  tocVolumeBlueprint: "卷纲",
  tocEmptyChapterPosition: "尚未挂接章节对象",
  removeEmptyChapter: "移出目录",
  removeEmptyChapterTitle: "移出空章",
  removeEmptyChapterDescription: (title: string) =>
    `将「${title}」移出当前目录，并重新排列后续章节位置。章对象、章纲、场景、稿件及历史记录仍保留。`,
  removeEmptyChapterConfirm: "确认移出",
  removeEmptyChapterChanged: "所选章节的当前操作已变化，请关闭后重新选择。",
  tocWordsSuffix: (count: number) => `${count.toLocaleString()} 字`,
  tocEmptyTitle: "暂无已采纳目录",
  tocEmptyDesc: "在对话中规划大纲或撰写正文并采纳后，将显示在这里。",

  charactersLoading: "正在读取人物档案…",
  charactersUnavailable: "暂时无法读取人物档案。",
  charactersEmptyTitle: "还没有人物资料",
  charactersEmptyDesc: "在对话里说定人物设定后，就能在这里查到。也可以输入名字查找正文。",
  narrativeRoleLabels: {
    PROTAGONIST: "主角",
    ANTAGONIST: "反派",
    SUPPORTING: "配角",
    MINOR: "次要",
    ENSEMBLE_POV: "群像视角",
  } as Record<string, string>,

  foreshadowingHeading: "伏笔与剧情事实",
  foreshadowingLoading: "正在读取伏笔…",
  foreshadowingUnavailable: "暂时无法读取伏笔。",
  foreshadowingEmpty: "暂无已确认伏笔或剧情事实。",

  settingName: (name: string) => `沿用名称 · ${name}`,
  currentSetting: (version: number) => `当前内容（第${version}版）`,
  rulesHeading: "世界观规则与风格约束",
  rulesLoading: "正在读取作品设定…",
  rulesUnavailable: "暂时无法读取作品设定。",
  rulesEmpty: "暂无已确认规则或风格约束。",

  overviewUnavailable: "暂未取得完整作品概况。",
  profileMainOutline: "全书大纲",
  outlineLoading:"正在读取全书大纲…",
  outlineFailed:"读取失败，点此重试",

  pendingNotReady: "尚未确认最新待采纳内容，请查看当前讨论。",
  pendingEmptyTitle: "暂无待采纳候选",
  currentDecisionsEmpty: "暂无当前待决定事项",
  referenceCandidates: (count: number) => `历史参考（${count} 份）`,
  deferredCandidates: (count: number) => `已暂缓（${count} 份）`,
  decisionVersions: (title: string, count: number) => `${title}（${count} 个版本）`,
  decisionExcerpt: (body: string) => {
    const text = Array.from(body.trim().replace(/\s+/g, " "));
    return text.length > 24 ? text.slice(0, 24).join("") + "…" : text.join("");
  },
} as const;

export const SETTINGS = {
  dialogTitle: "模型服务设置",
  providerLabel: "服务商",
  localProviderGroup: "本地模型",
  localBackendLabel: "本地推理服务",
  endpointLabel: "端点地址",
  endpointPlaceholder: "例如 http://127.0.0.1:8000/v1",
  apiKeyLabel: "API Key",
  apiKeyConfiguredHint: "（已配置，留空保持不变）",
  apiKeyPlaceholder: "输入 API Key",
  modelLabel: "模型",
  modelPlaceholder: "输入或拉取模型名",
  fetchModels: "拉取",
  advancedHeading: "高级设置",
  testConnection: "测试连接",
  serviceDisconnected: "服务未连接",
  loadFailed: (reason: string) => `加载模型配置失败：${reason}`,
  fetchModelsFailed: "模型列表拉取失败",
  connectionOk: "连接测试通过",
  connectionFailed: "连接失败",
  savedNotice: "配置已保存",
  runtimeAppliedSaveFailed:
    "当前运行配置已应用，但未能确认本地保存完成。请重试；重启后的配置以本地实际保存结果为准。",
  invalidKeyChange: "不能同时更新和清除 API Key。",
  restoreFailed: "未能恢复已保存的模型配置，请打开模型服务设置重新核对。",
  saveFailed: (reason: string) => `保存失败：${reason}`,
} as const;

export const READING = {
  currentWorkTitle: "当前作品",
  projectionUnavailable: "暂时无法读取已采纳的章节，请返回创作工作台或刷新后再试。",
  noAcceptedChapters: "暂无已采纳的章节内容",
  noAcceptedChaptersHint: "返回工作台，在对话中生成并采纳草稿后，即可在此阅读。",
  modeTitle: "阅读模式",
  backToWorkbench: "返回工作台",
  backToWorkbenchTitle: "返回工作台 (Esc / ⌘⇧R)",
  tocHeading: "目录",
  connectionRequired: "连接作品后才能读取正文。",
  projectionStale: "尚未确认最新章节",
  projectionStaleDescription: "当前阅读的内容可能不是最新版本。",
  refreshProjection: "刷新正文",
  projectionRebuilding: "正在更新正文",
  projectionRebuildingDescription: "正在读取最新章节，请稍候。",
  projectionFailed: "暂时无法读取正文",
  projectionFailedDescription: "未能完整读取最新章节，请重试。已采纳正文没有被改动。",
  retryProjection: "重试",
  totalWordsLabel: "全书有效字数",
  chapterWordsLabel: "本章有效字数",
  wordsUnit: "字",
  emptyChapterBadge: "待补足",
  emptyChapterBody: "本章尚无已采纳正文，待补足。",
  exportLabel: "导出全书",
  exportButtonShort: "导出",
  exportInProgress: "导出中…",
  exportSuccessPrefix: "已导出到",
  exportSuccessSummary: (title: string, chapterCount: number, path: string) =>
    `已导出《${title}》（${chapterCount} 章）至 ${path}`,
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

export const assetFieldLabels: Record<string, string> = {
  statement: "作者原话", subject: "相关对象",
  ...Object.fromEntries(WORKBENCH.characterProfileFields),
  ...Object.fromEntries(WORKBENCH.workProfileFields),
  type: "类型",
  scope: "适用范围",
  content: "内容",
  tags: "标签",
};
