// Regression for SU-03 model nickname: UI label preference only.
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";

const displayNameStore = vi.hoisted((): { names: Record<string, string> } => ({
  names: {},
}));

vi.mock("@tauri-apps/api/core", () => ({
  invoke: vi.fn((command: string, args?: Record<string, unknown>) => {
    const workId = typeof args?.workId === "string" ? args.workId : "";
    if (command === "get_assistant_display_name") {
      return Promise.resolve(displayNameStore.names[workId] ?? null);
    }
    if (command === "set_assistant_display_name") {
      const displayName = typeof args?.displayName === "string" ? args.displayName.trim() : "";
      if (displayName) {
        displayNameStore.names[workId] = displayName;
      } else {
        delete displayNameStore.names[workId];
      }
      return Promise.resolve(displayName || null);
    }
    return Promise.reject(new Error(`unexpected command: ${command}`));
  }),
}));

import {
  DEFAULT_ASSISTANT_DISPLAY_NAME,
  assistantRoleLabel,
  getAssistantDisplayName,
  normalizeAssistantDisplayName,
  resetAssistantDisplayName,
  resolveAssistantDisplayName,
  setAssistantDisplayName,
} from "../assistantDisplayName";

describe("assistant display name normalization", () => {
  it("falls back to the stable default for blank values", () => {
    expect(normalizeAssistantDisplayName("  ")).toBeNull();
    expect(resolveAssistantDisplayName("  ")).toBe(DEFAULT_ASSISTANT_DISPLAY_NAME);
  });

  it("trims and caps display names to 20 visible characters", () => {
    expect(normalizeAssistantDisplayName("  创作助手  ")).toBe("创作助手");
    expect(normalizeAssistantDisplayName("一二三四五六七八九十一二三四五六七八九十甲乙")).toBe(
      "一二三四五六七八九十一二三四五六七八九十",
    );
  });

  it("does not rewrite canonical roles, only labels assistant messages", () => {
    expect(assistantRoleLabel("user", "创作助手")).toBe("你");
    expect(assistantRoleLabel("assistant", "创作助手")).toBe("创作助手");
    expect(assistantRoleLabel("assistant", "")).toBe(DEFAULT_ASSISTANT_DISPLAY_NAME);
  });
});

describe("assistant display name desktop preference", () => {
  beforeEach(() => {
    displayNameStore.names = {};
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  it("persists names per work in the desktop preference store", async () => {
    await setAssistantDisplayName("work-a", "创作助手");
    await setAssistantDisplayName("work-b", "编辑");

    expect(await getAssistantDisplayName("work-a")).toBe("创作助手");
    expect(await getAssistantDisplayName("work-b")).toBe("编辑");
  });

  it("resets blank names to the default without contaminating other works", async () => {
    await setAssistantDisplayName("work-a", "创作助手");
    await setAssistantDisplayName("work-b", "编辑");
    await resetAssistantDisplayName("work-a");

    expect(await getAssistantDisplayName("work-a")).toBe(DEFAULT_ASSISTANT_DISPLAY_NAME);
    expect(await getAssistantDisplayName("work-b")).toBe("编辑");
  });

  it("ignores fallback workspace ids", async () => {
    expect(await setAssistantDisplayName("lobby", "创作助手")).toBe(DEFAULT_ASSISTANT_DISPLAY_NAME);
    expect(await getAssistantDisplayName(null)).toBe(DEFAULT_ASSISTANT_DISPLAY_NAME);
  });
});
