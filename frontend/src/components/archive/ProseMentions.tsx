// Design: docs/design/ui/43-structure-panel.md §5.2、44-reading-mode.md §3，48-design-system-and-tokens.md §4
// Prototype: novel-studio.pen → 43§5-archive-panels (wxnp9)
import { useState, useLayoutEffect, useRef } from "react";
import { useQuery } from "@tanstack/react-query";
import { ArrowLeft, BookOpen, ChevronUp, ChevronDown, ChevronRight } from "lucide-react";
import { type PeopleScope, useMentionPages } from "../../hooks/usePeople";
import { COMMON, PEOPLE as copy } from "../../lib/copy";
import { TextLocation, type MentionResults } from "../../lib/people";
import { readingContentQuery } from "../../lib/readingProjectionQuery";
import type { MentionHit } from "../../lib/schemas";
import { useAppStore } from "../../lib/store";
import { Button, IconButton } from "../ui";
import styles from "./ProseMentions.module.css";

type Props = PeopleScope & { term: string };
type CursorProps = { location: TextLocation; hit: MentionHit; move: (spot: TextLocation) => void };

function Controls({ location, hit, move }: CursorProps) {
  return (
    <div className={styles.controls}>
      <span aria-live="polite">{copy.index(location.ordinal + 1, hit.count)}</span>
      <IconButton
        label={copy.previous}
        size="sm"
        disabled={location.ordinal === 0}
        onClick={() => move(location.step(-1))}
      >
        <ChevronUp size={16} />
      </IconButton>
      <IconButton
        label={copy.next}
        size="sm"
        disabled={location.ordinal + 1 >= hit.count}
        onClick={() => move(location.step(1))}
      >
        <ChevronDown size={16} />
      </IconButton>
    </div>
  );
}

function ReadingLink({ location }: { location: TextLocation }) {
  const mode = useAppStore((s) => s.mode);
  const read = useAppStore((s) => s.openReading);
  const button = useRef<HTMLButtonElement>(null);
  const returning = useRef(false);
  useLayoutEffect(() => {
    if (mode === "workbench" && returning.current) {
      button.current?.focus({ preventScroll: true });
      returning.current = false;
    }
  }, [mode]);
  return (
    <Button
      ref={button}
      variant="primary"
      size="sm"
      leadingIcon={<BookOpen size={14} />}
      onClick={() => {
        returning.current = true;
        read(location.chapter, location);
      }}
    >
      {copy.read}
    </Button>
  );
}

function Passage({
  channel,
  workId,
  location,
  hit,
  move,
  back,
}: PeopleScope & CursorProps & { back: () => void }) {
  const query = useQuery(readingContentQuery(channel, workId, [location.chapter]));
  const passage = location.resolve(query.data?.[location.chapter]);
  return (
    <div className={styles.panel}>
      <Button variant="ghost" size="sm" leadingIcon={<ArrowLeft size={14} />} onClick={back}>
        {copy.backTo(location.term)}
      </Button>
      <div className={styles.header}>
        <h3>{COMMON.positionedTitle(hit.position_label, hit.title)}</h3>
        <Controls location={location} hit={hit} move={move} />
      </div>
      {query.isError ? (
        <Problem retry={() => void query.refetch()} />
      ) : query.isPending ? (
        <span>{COMMON.loading}</span>
      ) : passage && !query.isStale ? (
        <>
          <div className={styles.passage} aria-label={copy.context}>
            {passage.lead.length > 110 ? "…" : ""}
            {Array.from(passage.lead).slice(-110).join("").trimStart()}
            <mark>{passage.match}</mark>
            {Array.from(passage.tail).slice(0, 150).join("").trimEnd()}
            {passage.tail.length > 150 ? "…" : ""}
          </div>
          <ReadingLink location={location} />
        </>
      ) : (
        <p role="status">{copy.textChanged}</p>
      )}
    </div>
  );
}

function Problem({ changed = false, retry }: { changed?: boolean; retry: () => void }) {
  return (
    <div role="alert" className={styles.hint}>
      {changed ? copy.updated : copy.failed}
      <Button size="sm" variant="ghost" onClick={retry}>
        {changed ? copy.restart : copy.retry}
      </Button>
    </div>
  );
}

function FirstPreview({ text, term }: { text: string; term: string }) {
  const idx = text.indexOf(term);
  if (idx === -1) return <>{text}</>;
  return (
    <>
      {text.slice(0, idx)}
      <mark>{term}</mark>
      {text.slice(idx + term.length)}
    </>
  );
}

function ChapterList({
  term,
  results,
  choose,
  restore,
}: {
  term: string;
  results: MentionResults;
  choose: (where: TextLocation) => void;
  restore: string | null;
}) {
  const focus = useRef<HTMLButtonElement>(null);
  useLayoutEffect(() => {
    if (restore) focus.current?.focus();
  }, [restore]);
  return (
    <>
      <div className={styles.header}>
        <strong>{copy.lookup(term)}</strong>
        <span>{copy.counts(results.hits.length, results.count)}</span>
      </div>
      <p className={styles.hint}>
        {results.complete
          ? copy.scope(results.total)
          : copy.partial(results.scanned, results.total)}
      </p>
      {results.hits.map((hit) => (
        <button
          type="button"
          className={styles.chapter}
          key={hit.chapter_id}
          ref={hit.chapter_id === restore ? focus : undefined}
          onClick={() => choose(TextLocation.first(hit, term))}
        >
          <span className={styles.line}>
            <strong>{COMMON.positionedTitle(hit.position_label, hit.title)}</strong>
            <span>{copy.hits(hit.count)}</span>
            <ChevronRight size={14} />
          </span>
          <span className={styles.quote}>
            <FirstPreview term={term} text={hit.preview} />
          </span>
        </button>
      ))}
      {results.complete && !results.count && <p className={styles.hint}>{copy.noHit(term)}</p>}
    </>
  );
}

function ContinueSearch({
  query,
  changed,
}: Pick<ReturnType<typeof useMentionPages>, "query" | "changed">) {
  return (
    <>
      {" "}
      {query.isFetchNextPageError ? (
        <Problem
          changed={changed}
          retry={() => void (changed ? query.refetch() : query.fetchNextPage())}
        />
      ) : (
        query.hasNextPage && (
          <Button size="sm" disabled={query.isFetching} onClick={() => void query.fetchNextPage()}>
            {copy.more}
          </Button>
        )
      )}
    </>
  );
}

function SelectedPassage({
  scope,
  location,
  results,
  move,
  back,
}: {
  scope: Props;
  location: TextLocation;
  results: MentionResults;
  move: (location: TextLocation) => void;
  back: () => void;
}) {
  const hit = results.hits.find(
    (h) => h.chapter_id === location.chapter && h.source_hash === location.source,
  );
  return hit ? (
    <Passage {...scope} location={location} hit={hit} move={move} back={back} />
  ) : (
    <Problem changed retry={back} />
  );
}

export function ProseMentions({
  scope,
  location,
  move,
}: {
  scope: Props;
  location: TextLocation | null;
  move: (value: TextLocation | null) => void;
}) {
  const { term } = scope;
  const { query, results, changed } = useMentionPages(scope, term);
  const [restore, setRestore] = useState<string | null>(null);
  if (!scope.channel) return <p className={styles.hint}>{copy.failed}</p>;
  if (query.isError && !query.isFetchNextPageError)
    return <Problem retry={() => void query.refetch()} />;
  if (!results) return <span className={styles.hint}>{copy.searching}</span>;
  if (!results.total && !location) return <p className={styles.hint}>{copy.empty}</p>;
  if (location)
    return (
      <SelectedPassage
        scope={scope}
        results={results}
        location={location}
        move={move}
        back={() => {
          setRestore(location.chapter);
          move(null);
        }}
      />
    );
  return (
    <section className={styles.panel}>
      <ChapterList results={results} term={term} choose={move} restore={restore} />
      <ContinueSearch query={query} changed={changed} />
    </section>
  );
}
