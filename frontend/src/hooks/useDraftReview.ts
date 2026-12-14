// Design: docs/design/ui/46-state-and-feedback.md 决策的等待与恢复，41-workbench-layout.md §6.3
import { invoke } from "@tauri-apps/api/core";
import { useCallback, useEffect, useMemo, useState, useRef } from "react";
import { isTauri } from "../lib/env";
import { DraftBook, type Reading } from "../lib/draftReview";
import {
  ReviewNotesSchema,
  type AdoptionInboxEntry as Entry,
  type ReviewNotes,
  type ReviewPage,
} from "../lib/schemas";

type Notebook = { notes: ReviewNotes; error?: boolean; dirty?: boolean; unreadable?: boolean };
type Session = ReviewNotes["sessions"][string];
const empty: ReviewNotes = { sessions: {}, pages: {} };
const start: Session = { reading: null, queue: [] };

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
      const value = isTauri ? await invoke<unknown>("read_review_notes", { workId }) : null;
      const notes = ReviewNotesSchema.parse(value ?? empty);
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
      .then(() => invoke<void>("save_review_notes", { workId, notes }))
      .catch(() => {
        setBooks((all) => ({ ...all, [workId]: { ...all[workId], error: true, dirty: false } }));
      });
  }, [book, workId]);
  const update = useCallback(
    (apply: (notes: ReviewNotes) => ReviewNotes) => {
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

type Seen = { session: string; ids: Set<string> };

function reconcile(old: Session, book: DraftBook, arrived: Entry[]): Session {
  const active = new Set(book.current.map((e) => e.artifact_id));
  const queue = old.queue.filter((id) => active.has(id));
  const groups = new Set(queue.map((id) => book.get(id)?.decision_group_ref));
  for (const entry of arrived) {
    if (groups.has(entry.decision_group_ref)) continue;
    groups.add(entry.decision_group_ref);
    queue.push(entry.artifact_id);
  }
  const id = old.reading?.base;
  const reset = id && old.queue.includes(id) && !active.has(id);
  let reading = reset ? null : old.reading;
  if (!reading && queue.length) reading = { viewing: queue[0], base: queue[0] };
  if (
    reading === old.reading &&
    queue.length === old.queue.length &&
    queue.every((key, i) => key === old.queue[i])
  )
    return old;
  return { reading, queue, minimized: reading === old.reading && old.minimized };
}

// 只接本会话新增交付。存量原稿可查，重开只恢复先前实际停下的位置。
export function useDraftReview(
  workId: string | null,
  sessionId: string | null,
  sources: ReadonlyMap<string, Entry>,
  loaded: boolean,
) {
  const book = useMemo(() => new DraftBook(sources.values()), [sources]);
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
    (id: string, change: Partial<ReviewPage>) => {
      update((old) => ({ ...old, pages: { ...old.pages, [id]: { ...old.pages[id], ...change } } }));
    },
    [update],
  );
  const seen = useRef<Seen | null>(null);
  useEffect(() => {
    if (!ready || !sessionId || !loaded) return;
    const local = book.current.filter((entry) => entry.source_session_id === sessionId);
    const arrived = local.filter(
      (entry) => seen.current?.session === sessionId && !seen.current.ids.has(entry.artifact_id),
    );
    seen.current = { session: sessionId, ids: new Set(local.map((entry) => entry.artifact_id)) };
    setSession((old) => reconcile(old, book, arrived));
  }, [book, loaded, ready, sessionId, setSession]);
  function show(reading: Reading | null, resumed = false) {
    setSession((old) => {
      if (!reading)
        return {
          ...old,
          reading: null,
          queue: old.queue.filter((id) => id !== old.reading?.base),
          minimized: false,
        };
      const queue = old.queue.filter(
        (id) =>
          id !== reading.base &&
          book.get(id)?.decision_group_ref !== book.get(reading.base)?.decision_group_ref,
      );
      if (resumed || book.current.some((e) => e.artifact_id === reading.base))
        queue.unshift(reading.base);
      return { reading, queue, minimized: false };
    });
  }
  function open(entry: Entry) {
    show({ viewing: entry.artifact_id, base: entry.artifact_id });
  }
  function complete(id: string) {
    setSession((old) =>
      old.reading?.viewing === id
        ? { ...old, reading: null, queue: old.queue.filter((key) => key !== id), minimized: false }
        : old,
    );
  }
  function minimize() {
    setSession((old) => ({ ...old, minimized: true }));
  }
  // 问题引用随重新交付而变，未发草稿只按原问题在原会话内找回。
  function changeReply(origin: string, text: string, submitted?: string) {
    setSession((old) => {
      const replies = { ...old.replies };
      if (submitted !== undefined && replies[origin] !== submitted) return old;
      if (text) replies[origin] = text;
      else delete replies[origin];
      return { ...old, replies };
    });
  }
  const reading = session.reading;
  const minimized = !!session.minimized;
  const clearEdit = (id: string, value: unknown) =>
    update((old) => {
      const page = old.pages[id];
      if (!page || page.edit !== value) return old;
      return {
        ...old,
        pages: { ...old.pages, [id]: { ...page, edit: undefined, editing: false } },
      };
    });
  const sent = (id: string, text: string) =>
    update((old) => {
      const page = old.pages[id];
      if (page?.comment !== text) return old;
      return {
        ...old,
        pages: { ...old.pages, [id]: { ...page, comment: "", selection: undefined } },
      };
    });
  return {
    book,
    reading,
    open,
    show,
    minimized,
    minimize,
    ready,
    error,
    changePage,
    pages: notes.pages,
    replies: session.replies,
    changeReply,
    clearEdit,
    complete,
    sent,
  };
}
export type DraftReviewController = ReturnType<typeof useDraftReview>;
