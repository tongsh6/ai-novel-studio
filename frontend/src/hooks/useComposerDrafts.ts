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
  // 一旦作者重新编辑，哪怕改回相同文字，也不再属于上次发送。
  const setInputText = (text: string) =>
    setSession((old) => ({ ...old, text, submittedTurnId: undefined }));
  const open = (reading?: string) => setSession((old) => ({ ...old, reading }));
  const attach = (material?: MaterialReference) =>
    setSession((old) => ({ ...old, material, submittedTurnId: undefined }));
  const changeEdit = (id: string, draft: AdoptionEdit | null) =>
    changePage(id, { edit: draft ?? undefined });
  const clearEdit = (id: string, value: AdoptionEdit) =>
    update((old) => {
      const page = old.pages[id];
      if (!page || page !== notes.pages[id] || page.edit !== value) return old;
      return { ...old, pages: { ...old.pages, [id]: { ...page, edit: undefined, chapterTitle: undefined } } };
    });
  const clearFields = (id: string, key: "profileEdit" | "volumePlan") =>
    update((old) => {
      const page = old.pages[id];
      if (!page?.[key] || page !== notes.pages[id]) return old;
      return { ...old, pages: { ...old.pages, [id]: { ...page, [key]: undefined } } };
    });
  // 即时回执和重开后核实的回执共用原投递身份，阅读位置和题内回复独立保留。
  const submitting = (turnId: string) =>
    setSession((old) => old === session ? { ...old, submittedTurnId: turnId } : old);
  const sent = useCallback(
    (turnId: string) =>
      setSession((old) => old.submittedTurnId === turnId
        ? { ...old, text: "", material: undefined, submittedTurnId: undefined }
        : old),
    [setSession],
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
    clearProfileEdit: (id: string) => clearFields(id, "profileEdit"),
    clearVolumePlan: (id: string) => clearFields(id, "volumePlan"),
    submittedTurnId: session.submittedTurnId,
    submitting,
    sent,
    replies: session.replies,
    reading: session.reading,
    material: session.material,
    inputText: session.text ?? "",
    setInputText,
  };
}
export type ComposerDraftController = ReturnType<typeof useComposerDrafts>;
