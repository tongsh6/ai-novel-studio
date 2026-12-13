// Design: docs/design/ui/43-structure-panel.md §4.1，docs/design/07-workbench-ui-contract.md §2.6
import { useRef, useState } from "react";
import { useQueryClient } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { PROFILE as copy } from "../lib/copy";
import type { WorkProfile } from "../lib/schemas";
import { agentCommandErrorReason, newUserMessageId, saveWorkProfile } from "../lib/socket";
import { ProfileDraft, type ProfileSection } from "../lib/workProfile";
import { refreshWorkFacts } from "../lib/works";
import { refreshSessionFacts } from "../lib/sessions";
import { pickWorkCover } from "../lib/workCover";

type Attempt = { draft: ProfileDraft; id: string };

function failureText(error: unknown) {
  switch (agentCommandErrorReason(error)) {
    case "revision_conflict":
      return copy.conflict;
    case "invalid_work_profile":
      return copy.invalid;
    default:
      return copy.failed;
  }
}

function useProfileCommit(book: WorkProfile, channel: Channel | null, session: string | null) {
  const client = useQueryClient();
  const attempt = useRef<Attempt | null>(null);

  return async (draft: ProfileDraft) => {
    if (!channel || !session) throw new Error(copy.failed);
    if (attempt.current?.draft !== draft) attempt.current = { draft, id: newUserMessageId() };
    try {
      await saveWorkProfile(
        channel,
        book.id,
        session,
        draft.action,
        attempt.current.id,
        draft.fields(),
      );
      attempt.current = null;
    } finally {
      await Promise.all([refreshWorkFacts(client, book.id), refreshSessionFacts(client, book.id)]);
    }
  };
}

export function useProfileEditor(
  book: WorkProfile,
  channel: Channel | null,
  session: string | null,
  cover: string | null,
) {
  const commit = useProfileCommit(book, channel, session);
  const [draft, setDraft] = useState<ProfileDraft | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const [saved, setSaved] = useState<ProfileSection | null>(null);

  function change(value: ProfileDraft | null) {
    setDraft(value);
    setError("");
    setSaved(null);
  }
  function start(section: ProfileSection) {
    const draft = ProfileDraft.begin(section, book, section.withCover ? cover : null);
    change(draft);
    return draft;
  }

  async function choose(active: ProfileDraft) {
    if (busy) return;
    setBusy(true);
    try {
      const url = await pickWorkCover();
      if (url) change(active.withCover(url));
    } catch {
      setError(copy.imageError);
    } finally {
      setBusy(false);
    }
  }

  async function save() {
    if (!draft || busy || draft.stale(book)) return;
    setBusy(true);
    try {
      await commit(draft);
      setDraft(null);
      setSaved(draft.section);
    } catch (error) {
      setError(failureText(error));
    } finally {
      setBusy(false);
    }
  }

  return { draft, busy, error, saved, start, change, choose, save };
}

export type ProfileEditor = ReturnType<typeof useProfileEditor>;
