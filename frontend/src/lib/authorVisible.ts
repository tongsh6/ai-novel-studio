// 作者可见文本的唯一转换入口：内部 code 必须经 displayName 转成作者可读文本。
// 未登记的 code 使用 domain 兜底文案（绝不展示内部 code 本身）。

import { DISPLAY_NAMES, FALLBACKS, type DisplayKind } from "./displayNames";

const importMeta = import.meta as ImportMeta & { env?: { DEV?: boolean } };
const isDev = importMeta.env?.DEV === true;

/** 内部 code → 作者显示名；未登记 code 返回 domain 兜底文案。 */
export function displayName(kind: DisplayKind, code: string | null | undefined): string {
  const table = DISPLAY_NAMES[kind] as Record<string, string>;
  const key = typeof code === "string" ? code : "";
  const value =
    key !== "" && Object.prototype.hasOwnProperty.call(table, key) ? table[key] : undefined;

  if (typeof value === "string") return value;

  if (isDev) {
    console.warn(`[authorVisible] missing display name for ${kind}:${key || "(empty)"}`);
  }

  return FALLBACKS[kind];
}
