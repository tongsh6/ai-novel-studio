// Design: docs/design/ui/43-structure-panel.md §5.2，07-workbench-ui-contract.md §2.6
import { useState, useMemo, useEffect } from "react";
import { useInfiniteQuery, useQuery } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { workFactQuery, workFactsKey } from "../lib/works";
import {
  getCharacters,
  getCharacterPassages,
  findProseMentions,
  agentCommandErrorReason,
} from "../lib/socket";
import { CharacterIndex, MentionResults } from "../lib/people";
import type { AdoptionInboxEntry, MentionPage } from "../lib/schemas";

export type PeopleScope = { channel: Channel | null; workId: string | null };
export type DraftSelection = { name: string; characterId?: string };
function focusedDrafts(focus: DraftSelection, directory: CharacterIndex) {
  return focus.characterId
    ? directory.forCharacter(focus.characterId)
    : directory.forName(focus.name);
}

function currentTerm(
  person: { name: string } | undefined,
  selection: DraftSelection | null,
  text: string,
) {
  return person?.name ?? selection?.name ?? text.trim();
}

export function usePeople(scope: PeopleScope, entries: AdoptionInboxEntry[]) {
  const { channel, workId } = scope;
  const query = useQuery(workFactQuery(channel, workId, "characters", getCharacters));
  const notes = useQuery(
    workFactQuery(channel, workId, "character_passages", getCharacterPassages),
  );
  const directory = useMemo(
    () =>
      new CharacterIndex(
        query.data?.profiles ?? [],
        entries,
        notes.isError ? undefined : notes.data,
        query.data?.settings,
      ),
    [query.data, entries, notes.data, notes.isError],
  );
  const [text, setText] = useState("");
  const [selection, select] = useState<DraftSelection | null>(null);
  const [focus, focusDrafts] = useState<DraftSelection | null>(null);
  const person = directory.people.find((row) => row.id === selection?.characterId);
  const term = currentTerm(person, selection, text);
  const filtered = focus ? focusedDrafts(focus, directory) : entries;
  function returnFromDrafts() {
    focusDrafts(null);
    if (!selection || selection.characterId || directory.settingsFor(selection.name)) return;
    setText(selection.name);
    select(null);
  }
  const count = query.isSuccess && notes.isSuccess ? directory.size : null;
  return {
    query,
    notes,
    directory,
    count,
    text,
    setText,
    selection,
    select,
    person,
    term,
    filtered,
    focus,
    focusDrafts,
    returnFromDrafts,
  };
}
export type PeopleView = ReturnType<typeof usePeople>;

export function useMentionPages({ channel, workId }: PeopleScope, term: string) {
  const [ready, setReady] = useState("");
  useEffect(() => {
    const timer = setTimeout(() => setReady(term), 220);
    return () => clearTimeout(timer);
  }, [term]);
  const query = useInfiniteQuery({
    queryKey: [...workFactsKey(workId), "mentions", term],
    initialPageParam: null as MentionPage["next"],
    getNextPageParam: (last: MentionPage) => last.next,
    enabled: !!channel && !!workId && !!term && term === ready,
    queryFn: async ({ pageParam, signal }) => {
      const page = await findProseMentions(channel!, workId!, term, pageParam);
      signal.throwIfAborted();
      return page;
    },
    staleTime: Infinity,
    retry: false,
    refetchOnWindowFocus: false,
    refetchOnReconnect: false,
  });
  const results = useMemo(() => query.data && new MentionResults(query.data.pages), [query.data]);
  return { query, results, changed: agentCommandErrorReason(query.error) === "stale_prose_search" };
}
