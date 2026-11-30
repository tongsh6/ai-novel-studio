// Contract: docs/design/acceptance/system/SU-03-model-nickname.md
// Design: docs/design/ui/41-workbench-layout.md §4.2
//
// Work-scoped desktop UI preference only. This module must not influence provider,
// prompt, canonical message role, or TurnResult shape.

import { WORKBENCH } from "./copy";

const MAX_DISPLAY_NAME_LENGTH = 20;

export const DEFAULT_ASSISTANT_DISPLAY_NAME = WORKBENCH.assistantDisplayNameDefault;

async function invokeTauri<T>(command: string, args?: Record<string, unknown>): Promise<T> {
  const { invoke } = await import("@tauri-apps/api/core");
  return invoke<T>(command, args);
}

export function normalizeAssistantDisplayName(value: string | null | undefined): string | null {
  const trimmed = value?.trim() ?? "";
  if (!trimmed) return null;
  return Array.from(trimmed).slice(0, MAX_DISPLAY_NAME_LENGTH).join("");
}

export function resolveAssistantDisplayName(value: string | null | undefined): string {
  return normalizeAssistantDisplayName(value) ?? DEFAULT_ASSISTANT_DISPLAY_NAME;
}

export function assistantRoleLabel(
  role: "user" | "assistant",
  assistantDisplayName: string | null | undefined,
): string {
  return role === "user"
    ? WORKBENCH.userDisplayName
    : resolveAssistantDisplayName(assistantDisplayName);
}

export async function getAssistantDisplayName(workId: string | null | undefined): Promise<string> {
  if (!isRealWorkId(workId)) return DEFAULT_ASSISTANT_DISPLAY_NAME;

  try {
    const value = await invokeTauri<string | null>("get_assistant_display_name", {
      workId,
    });
    return resolveAssistantDisplayName(value);
  } catch {
    return DEFAULT_ASSISTANT_DISPLAY_NAME;
  }
}

export async function setAssistantDisplayName(
  workId: string | null | undefined,
  value: string,
): Promise<string> {
  if (!isRealWorkId(workId)) return DEFAULT_ASSISTANT_DISPLAY_NAME;

  const normalized = normalizeAssistantDisplayName(value);

  try {
    await invokeTauri<string | null>("set_assistant_display_name", {
      workId,
      displayName: normalized ?? "",
    });
  } catch (error) {
    if (error instanceof Error) throw error;
    throw new Error("assistant display name persistence failed", { cause: error });
  }

  return normalized ?? DEFAULT_ASSISTANT_DISPLAY_NAME;
}

export async function resetAssistantDisplayName(
  workId: string | null | undefined,
): Promise<string> {
  return setAssistantDisplayName(workId, "");
}

function isRealWorkId(workId: string | null | undefined): workId is string {
  return typeof workId === "string" && workId.trim().length > 0 && workId !== "lobby";
}
