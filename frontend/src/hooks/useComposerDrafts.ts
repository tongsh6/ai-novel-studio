// Design: docs/design/ui/46-state-and-feedback.md 决策的等待与恢复，41-workbench-layout.md §6.3
import { useCallback, useEffect, useState } from "react";
import {
  EMPTY_COMPOSER_DRAFTS,
  editInput,
  editPage,
  editReply,
  settleDraft,
  readComposerDrafts,
  saveComposerDrafts,
} from "../lib/composerDrafts";
import { type ComposerDrafts, type ReadingPage, type MaterialReference } from "../lib/schemas";
type Notebook = { notes: ComposerDrafts; error?: boolean; dirty?: boolean; unreadable?: boolean };
type Session = ComposerDrafts["sessions"][string];
const start: Session = {};

function useNotebook(workId: string | null) {
  const [books, setBooks] = useState<Record<string, Notebook>>({});
  const book = workId ? books[workId] : undefined;
  const ready = !!book;
  useEffect(() => {
    if (!workId || ready) return;
    let active = true;
    void readComposerDrafts(workId)
      .then((notes) => {
        if (active) setBooks((all) => ({ ...all, [workId]: { notes } }));
      })
      .catch(() => {
        if (active)
          setBooks((all) => ({
            ...all,
            [workId]: { notes: EMPTY_COMPOSER_DRAFTS, error: true, unreadable: true },
          }));
      });
    return () => {
      active = false;
    };
  }, [workId, ready]);
  useEffect(() => {
    if (!workId || !book?.dirty || book.unreadable) return;
    const notes = book.notes;
    void saveComposerDrafts(workId, notes).catch(() => {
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
  return { notes: book?.notes ?? EMPTY_COMPOSER_DRAFTS, ready, update, error: book?.error };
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
    (id: string, change: Partial<ReadingPage>) => update((old) => editPage(old, id, change)),
    [update],
  );

  function changeReply(origin: string, text: string) {
    setSession((old) => editReply(old, origin, text));
  }

  function replyDraft(
    origin: string,
    actionId: string,
    materialRef: string | undefined,
    clearText: boolean,
  ) {
    const linked = session.submittedReplies?.[origin];
    return {
      submittedTurnId: linked?.actionId === actionId ? linked.turnId : undefined,
      submitting: (turnId: string) =>
        setSession((old) =>
          old === session
            ? {
                ...old,
                submittedReplies: {
                  ...old.submittedReplies,
                  [origin]: { turnId, actionId, materialRef, clearText },
                },
              }
            : old,
        ),
    };
  }

  function closeAnsweredPage(materials?: string[]) {
    setSession((old) =>
      old.reading && old.reading === session.reading && materials?.includes(old.reading)
        ? { ...old, reading: undefined }
        : old,
    );
  }
  const setInputText = (text: string) => setSession((old) => editInput(old, { text }));
  const open = (reading?: string) => setSession((old) => ({ ...old, reading }));
  const attach = (material?: MaterialReference) =>
    setSession((old) => editInput(old, { material }));
  const clearEdit = (id: string) =>
    update((old) => {
      const page = old.pages[id];
      if (!page || page !== notes.pages[id]) return old;
      return {
        ...old,
        pages: { ...old.pages, [id]: { ...page, edit: undefined, chapterTitle: undefined } },
      };
    });
  const clearFields = (id: string, key: "profileEdit" | "volumePlan" | "designFields") =>
    update((old) => {
      const page = old.pages[id];
      if (!page?.[key] || page !== notes.pages[id]) return old;
      return { ...old, pages: { ...old.pages, [id]: { ...page, [key]: undefined } } };
    });
  // 即时回执和重开后核实的回执共用原投递身份，阅读位置和题内回复独立保留。
  const submitting = (turnId: string, materialRef?: string) =>
    setSession((old) =>
      old === session
        ? { ...old, submittedTurnId: turnId, submittedMaterialRef: materialRef }
        : old,
    );
  const sent = useCallback(
    (turnId: string) => setSession((old) => settleDraft(old, turnId)),
    [setSession],
  );
  return {
    ready,
    error,
    pages: notes.pages,
    changePage,
    changeReply,
    replyDraft,
    closeAnsweredPage,
    open,
    attach,
    clearEdit,
    clearProfileEdit: (id: string) => clearFields(id, "profileEdit"),
    clearDesignFields: (id: string) => clearFields(id, "designFields"),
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
