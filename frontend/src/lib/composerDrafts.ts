// Design: docs/design/tech-stack/05-desktop.md，docs/design/ui/46-state-and-feedback.md 决策的等待与恢复
import { invoke } from "@tauri-apps/api/core";
import { isTauri } from "./env";
import { ComposerDraftsSchema, type ComposerDrafts, type ReadingPage } from "./schemas";

export const EMPTY_COMPOSER_DRAFTS: ComposerDrafts = { sessions: {}, pages: {} };

type Session = ComposerDrafts["sessions"][string];

// 文字、引文或附稿选择只要编辑过，就和上次投递分开。即使作者后来又改回原文。
export function editInput(old: Session, change: Pick<Session, "text" | "material">): Session {
  return { ...old, ...change, submittedTurnId: undefined, submittedMaterialRef: undefined };
}

export function editPage(
  old: ComposerDrafts,
  id: string,
  change: Partial<ReadingPage>,
): ComposerDrafts {
  const pages = { ...old.pages, [id]: { ...old.pages[id], ...change } };
  if (Object.keys(change).every((key) => key === "top" || key === "changeTop")) {
    return { ...old, pages };
  }

  // 同一原件的正文、题名和规划手改都会产生新的编辑，滚动阅读不影响提交。
  const ref = "artifact:" + id;
  const sessions = { ...old.sessions };
  for (const [key, entry] of Object.entries(old.sessions)) {
    if (entry.submittedMaterialRef === ref) {
      sessions[key] = editInput(entry, {});
    }
    for (const [origin, pending] of Object.entries(entry.submittedReplies ?? {})) {
      if (pending.materialRef !== ref) continue;
      const submittedReplies = { ...sessions[key].submittedReplies };
      delete submittedReplies[origin];
      sessions[key] = { ...sessions[key], submittedReplies };
    }
  }
  return { sessions, pages };
}

export function editReply(old: Session, origin: string, text: string): Session {
  const replies = { ...old.replies };
  const submittedReplies = { ...old.submittedReplies };
  delete submittedReplies[origin];
  if (text) replies[origin] = text;
  else delete replies[origin];
  return { ...old, replies, submittedReplies };
}

// 即时回执和重连查实的回执都只清除仍关联原投递的草稿。
export function settleDraft(old: Session, turnId: string): Session {
  if (old.submittedTurnId === turnId) {
    return editInput(old, { text: "", material: undefined });
  }
  const match = Object.entries(old.submittedReplies ?? {}).find(
    ([, action]) => action.turnId === turnId,
  );
  if (!match) return old;
  const [origin, action] = match;
  const submittedReplies = { ...old.submittedReplies };
  delete submittedReplies[origin];
  const replies = { ...old.replies };
  if (action.clearText) delete replies[origin];
  return { ...old, replies, submittedReplies };
}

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
