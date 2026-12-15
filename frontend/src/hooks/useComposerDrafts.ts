// Design: docs/design/ui/46-state-and-feedback.md 决策的等待与恢复，41-workbench-layout.md §6.3
import { invoke } from "@tauri-apps/api/core";
import { useCallback, useEffect, useState } from "react";
import { isTauri } from "../lib/env";
import {
  ComposerDraftsSchema,
  type ComposerDrafts,
  type ReadingPage,
  type MaterialReference,
  type AdoptionEdit,
} from "../lib/schemas";
type Notebook = { notes: ComposerDrafts; error?: boolean; dirty?: boolean; unreadable?: boolean };
type Session = ComposerDrafts["sessions"][string];
const empty: ComposerDrafts = { sessions: {}, pages: {} };
const start: Session = {};

// 同一窗口的异步写按提交顺序落盘，重开先读最后一次完成的手记，不覆盖读失败的文件。
let saved = Promise.resolve();
function useNotebook(workId: string | null) {
  const [books, setBooks] = useState<Record<string, Notebook>>({});
  const book = workId ? books[workId] : undefined;
  const ready = !!book;
  useEffect(() => {
    if (!workId || ready) return;
    let active = true;
    const restore = async () => {
      await saved;
      const value = isTauri ? await invoke<unknown>("read_composer_drafts", { workId }) : null;
      const notes = ComposerDraftsSchema.parse(value ?? empty);
      if (active) setBooks((all) => ({ ...all, [workId]: { notes } }));
    };
    void restore().catch(() => {
      if (active)
        setBooks((all) => ({ ...all, [workId]: { notes: empty, error: true, unreadable: true } }));
    });
    return () => {
      active = false;
    };
  }, [workId, ready]);
  useEffect(() => {
    if (!workId || !isTauri || !book?.dirty || book.unreadable) return;
    const notes = book.notes;
    saved = saved
      .then(() => invoke<void>("save_composer_drafts", { workId, notes }))
      .catch(() => {
        setBooks((all) => ({ ...all, [workId]: { ...all[workId], error: true, dirty: false } }));
      });
  }, [book, workId]);
  const update = useCallback(
    (apply: (notes: ComposerDrafts) => ComposerDrafts) => {
      if (!workId) return;
      setBooks((all) => {
        const current = all[workId];
        if (!current) return all;
        const notes = apply(current.notes);
        return notes === current.notes
          ? all
          : { ...all, [workId]: { ...current, notes, dirty: true } };
      });
    },
    [workId],
  );
  return { notes: book?.notes ?? empty, ready, update, error: book?.error };
}

export function useComposerDrafts(workId: string | null, sessionId: string | null) {
  const { notes, ready, update, error } = useNotebook(workId);
  const session = sessionId ? (notes.sessions[sessionId] ?? start) : start;
  const setSession = useCallback(
    (apply: (old: Session) => Session) => {
      if (!sessionId) return;
      update((old) => {
        const last = old.sessions[sessionId] ?? start,
          next = apply(last);
        if (next === last) return old;
        return { ...old, sessions: { ...old.sessions, [sessionId]: next } };
      });
    },
    [sessionId, update],
  );
  const changePage = useCallback(
    (id: string, change: Partial<ReadingPage>) => {
      update((old) => ({ ...old, pages: { ...old.pages, [id]: { ...old.pages[id], ...change } } }));
    },
    [update],
  );
  // 问题引用随重新交付而变，未发草稿只按原问题在原会话内找回。
  function changeReply(origin: string, text: string) {
    setSession((old) => {
      const replies = { ...old.replies };
      if (text) replies[origin] = text;
      else delete replies[origin];
      return { ...old, replies };
    });
  }
  // 回复途中切换到别的原件或继续打字，旧回执均不能清掉新内容。
  function answered(origin: string, submitted: string, materials?: string[]) {
    setSession((old) => {
      const clearText = old.replies === session.replies && old.replies?.[origin] === submitted;
      const close =
        old.reading && old.reading === session.reading && materials?.includes(old.reading);
      if (!clearText && !close) return old;
      const replies = { ...old.replies };
      if (clearText) delete replies[origin];
      return { ...old, replies, reading: close ? undefined : old.reading };
    });
  }
  const setInputText = (text: string) => setSession((old) => ({ ...old, text }));
  const open = (reading?: string) => setSession((old) => ({ ...old, reading }));
  const attach = (material?: MaterialReference) => setSession((old) => ({ ...old, material }));
  const changeEdit = (id: string, draft: AdoptionEdit | null) =>
    changePage(id, { edit: draft ?? undefined });
  const clearEdit = (id: string, value: AdoptionEdit) =>
    update((old) => {
      const page = old.pages[id];
      if (!page || page !== notes.pages[id] || page.edit !== value) return old;
      return { ...old, pages: { ...old.pages, [id]: { ...page, edit: undefined } } };
    });
  // 回执只清除实际发送的那份输入，期间继续打的字和新引用都保留。
  const sent = (text: string, material?: MaterialReference) =>
    setSession((old) =>
      old === session && old.text === text && old.material === material
        ? { ...old, text: "", material: undefined }
        : old,
    );
  return {
    ready,
    error,
    pages: notes.pages,
    changePage,
    changeReply,
    answered,
    open,
    attach,
    changeEdit,
    clearEdit,
    sent,
    replies: session.replies,
    reading: session.reading,
    material: session.material,
    inputText: session.text ?? "",
    setInputText,
  };
}
export type ComposerDraftController = ReturnType<typeof useComposerDrafts>;
