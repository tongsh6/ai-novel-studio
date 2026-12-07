import type { KeyboardEvent } from "react";

/**
 * Guards Enter-to-submit handlers against triggering while a CJK IME is actively
 * composing characters (macOS WebKit / Chromium emit keyCode 229 on commit).
 */
export function isImeComposing(event: KeyboardEvent<HTMLElement>): boolean {
  return event.nativeEvent.isComposing || event.keyCode === 229;
}
