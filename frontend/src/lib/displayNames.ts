// 前端仅保留会话选择器的本地状态名称。运行过程与交付展示由服务端提供。
export const DISPLAY_NAMES = {
  session_status: {
    ACTIVE: "当前",
    EXITED: "历史",
    ARCHIVED: "已归档",
  },
} as const;

export type DisplayKind = keyof typeof DISPLAY_NAMES;

export const FALLBACKS: Record<DisplayKind, string> = {
  session_status: "会话",
};
