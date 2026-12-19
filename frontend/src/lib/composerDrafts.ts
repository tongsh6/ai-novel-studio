// Design: docs/design/tech-stack/05-desktop.md，docs/design/ui/46-state-and-feedback.md 决策的等待与恢复
import { invoke } from "@tauri-apps/api/core";
import { isTauri } from "./env";
import { ComposerDraftsSchema, type ComposerDrafts } from "./schemas";

export const EMPTY_COMPOSER_DRAFTS: ComposerDrafts = { sessions: {}, pages: {} };

// 同一窗口的异步写按提交顺序落盘，重开先读最后一次完成的手记，不覆盖读失败的文件。
let pendingWrite = Promise.resolve();

export async function readComposerDrafts(workId: string): Promise<ComposerDrafts> {
  await pendingWrite;
  const value = isTauri ? await invoke<unknown>("read_composer_drafts", { workId }) : null;
  return ComposerDraftsSchema.parse(value ?? EMPTY_COMPOSER_DRAFTS);
}

export function saveComposerDrafts(workId: string, notes: ComposerDrafts): Promise<void> {
  if (!isTauri) return Promise.resolve();
  const write = pendingWrite.then(() => invoke<void>("save_composer_drafts", { workId, notes }));
  pendingWrite = write.catch(() => {});
  return write;
}
