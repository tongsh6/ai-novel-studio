// Design: docs/design/ui/43-structure-panel.md §5.2、48-design-system-and-tokens.md §4
// Prototype: novel-studio.pen → 43§5.2 查人物与原文（wxnp9）、人物小传与经历（YuHsU）
import { useState, useRef, useLayoutEffect } from "react";
import { ArrowLeft, ChevronRight, Search, Users, X } from "lucide-react";
import type { DraftSelection, PeopleScope, PeopleView } from "../../hooks/usePeople";
import type { WorkDecisionsController } from "../../hooks/useWorkDecisions";
import { ARCHIVE, COMMON, PEOPLE as copy, WORK_DECISIONS } from "../../lib/copy";
import type { Person, CharacterPassage } from "../../lib/schemas";
import { useAppStore } from "../../lib/store";
import { hasProfile, TextLocation, type CharacterEntry } from "../../lib/people";
import { DecisionLookup } from "../../lib/workDecisions";
import { Button, EmptyState, IconButton, Input } from "../ui";
import { DecisionResults } from "./DecisionShelf";
import { ProseMentions } from "./ProseMentions";
import styles from "./PeoplePanel.module.css";

type Props = PeopleScope & {
  view: PeopleView;
  prepareDiscussion?: (text: string) => void;
  hasDraft?: boolean;
  decisions?: WorkDecisionsController;
  openDrafts: (focus: DraftSelection) => void;
};

function SearchNames({ view }: { view: PeopleView }) {
  const input = useRef<HTMLInputElement>(null);
  return (
    <div className={styles.search}>
      <Search size={15} aria-hidden="true" />
      <Input
        ref={input}
        placeholder={copy.search}
        aria-label={copy.search}
        value={view.text}
        onChange={(e) => view.setText(e.target.value)}
      />
      {view.text && (
        <IconButton
          size="sm"
          label={copy.clear}
          onClick={() => {
            view.setText("");
            input.current?.focus();
          }}
        >
          <X size={14} />
        </IconButton>
      )}
    </div>
  );
}

function rowSummary(person: CharacterEntry) {
  if (!hasProfile(person)) return person.sketch ?? person.preview;
  const role = person.narrative_role && ARCHIVE.narrativeRoleLabels[person.narrative_role];
  return person.role || person.summary || role;
}

function ProfileRow({ person, view }: { person: CharacterEntry; view: PeopleView }) {
  const description = rowSummary(person);
  const revisions = view.directory.forCharacter(person.id);
  return (
    <button
      type="button"
      className={styles.row}
      onClick={() => view.select({ characterId: person.id, name: person.name })}
    >
      <div>
        <strong>{person.name}</strong>
        {!hasProfile(person) && <small>{copy.fromAuthor(person.count)}</small>}
        {!!revisions.length && <small>{copy.edits(revisions.length)}</small>}
        {description && <span>{description}</span>}
      </div>
      <ChevronRight size={16} />
    </button>
  );
}

function NameClues({ view }: { view: PeopleView }) {
  const names = view.directory.clues.filter(
    (name) => name.includes(view.term) && name !== view.term,
  );
  if (!names.length) return null;
  return (
    <section>
      <h4>{copy.clues}</h4>
      <div className={styles.clues}>
        {names.map((name) => (
          <Button size="sm" key={name} onClick={() => view.select({ name })}>
            {name}
          </Button>
        ))}
      </div>
      <p className={styles.muted}>{copy.clueHint}</p>
    </section>
  );
}

function DiscoveredRow({ view, name }: { view: PeopleView; name: string }) {
  return (
    <button type="button" className={styles.row} onClick={() => view.select({ name })}>
      <div>
        <strong>{name}</strong>
        <small>{copy.fromText}</small>
        <span>{view.directory.passages(name)[0].event}</span>
      </div>
      <ChevronRight size={16} />
    </button>
  );
}

function EmptyDirectory({ view }: { view: PeopleView }) {
  if (view.term || !view.query.isSuccess || !view.notes.isSuccess) return null;
  return (
    <EmptyState
      compact
      icon={<Users size={20} />}
      title={ARCHIVE.charactersEmptyTitle}
      description={ARCHIVE.charactersEmptyDesc}
    />
  );
}

function Directory({ view }: { view: PeopleView }) {
  const { query, directory, term } = view;
  const rows = directory.find(term);
  const discovered = directory.discovered(term).filter((name) => name !== term);
  const empty = !rows.length && !discovered.length && !directory.clues.length;
  return (
    <>
      <SearchNames view={view} />
      {query.isError && (
        <div role="alert">
          {ARCHIVE.charactersUnavailable}{" "}
          <Button size="sm" onClick={() => void query.refetch()}>
            {copy.retry}
          </Button>
        </div>
      )}
      {query.isPending && <span>{ARCHIVE.charactersLoading}</span>}
      {(rows.length > 0 || discovered.length > 0) && (
        <div>
          {discovered.map((name) => (
            <DiscoveredRow key={name} name={name} view={view} />
          ))}
          {rows.map((person) => (
            <ProfileRow key={person.id} person={person} view={view} />
          ))}
        </div>
      )}
      {empty && <EmptyDirectory view={view} />}
      <NameClues view={view} />
    </>
  );
}

function Biography({ summary, derived = false }: { summary: string; derived?: boolean }) {
  const [open, setOpen] = useState(false);
  const long = summary.length > 90;
  return (
    <div className={styles.bio}>
      <div className={styles.title}>
        <strong>
          {copy.profile} · {derived ? copy.automatic : copy.confirmed}
        </strong>
        {long && (
          <Button variant="ghost" size="sm" onClick={() => setOpen(!open)} aria-expanded={open}>
            {open ? copy.fold : copy.expand}
          </Button>
        )}
      </div>
      <div className={long && !open ? styles.clamp : styles.prose}>{summary}</div>
    </div>
  );
}
function Profile({ person }: { person: Person }) {
  const role = person.narrative_role && ARCHIVE.narrativeRoleLabels[person.narrative_role];
  return (
    <section className={styles.profile}>
      <h3>
        {person.name} {role && <span>{role}</span>}
      </h3>
      {person.role && <div>{person.role}</div>}
      {person.aliases.length > 0 && (
        <div className={styles.muted}>
          {copy.aliases} · {person.aliases.join("、")}
        </div>
      )}
      {person.summary && <Biography summary={person.summary} />}
    </section>
  );
}

function DraftLinks({ view, openDrafts }: Pick<Props, "view" | "openDrafts">) {
  const { person, term, directory } = view;
  const edits = person ? directory.forCharacter(person.id) : [];
  const proposals = directory.forName(term);
  if (!edits.length && !proposals.length) return null;
  return (
    <div className={styles.links}>
      {person && !!edits.length && (
        <Button
          variant="ghost"
          size="sm"
          onClick={() => openDrafts({ characterId: person.id, name: person.name })}
        >
          {copy.edits(edits.length)} <ChevronRight size={14} />
        </Button>
      )}
      {!!proposals.length && (
        <Button variant="ghost" size="sm" onClick={() => openDrafts({ name: term })}>
          {person ? copy.sameName(proposals.length) : copy.drafts(proposals.length)}{" "}
          <ChevronRight size={14} />
        </Button>
      )}
    </div>
  );
}

function sourceHint({ selection, directory, term, person }: PeopleView) {
  if (person) return copy.settingsHint;
  if (selection?.characterId) return copy.noEntry;
  if (directory.passages(term).length) return copy.unbound;
  return directory.forName(term).length ? copy.draftsOnly : copy.noEntry;
}

function Selected({ view }: { view: PeopleView }) {
  const back = useRef<HTMLButtonElement>(null);
  useLayoutEffect(() => {
    back.current?.focus();
  }, []);
  return (
    <>
      <Button
        size="sm"
        ref={back}
        variant="ghost"
        leadingIcon={<ArrowLeft size={14} />}
        onClick={() => view.select(null)}
      >
        {copy.back}
      </Button>
      {view.person && hasProfile(view.person) ? (
        <Profile person={view.person} />
      ) : (
        <div className={styles.profile}>
          <h3>{view.term}</h3>
          {view.person?.sketch ? (
            <>
              <Biography summary={view.person.sketch} derived />
              <span className={styles.muted}>{copy.sketchSource(view.person.count)}</span>
            </>
          ) : (
            <span className={styles.muted}>{sourceHint(view)}</span>
          )}
        </div>
      )}
    </>
  );
}

function PersonDecisions({
  person,
  controller,
}: {
  person: CharacterEntry;
  controller: WorkDecisionsController;
}) {
  const profiled = hasProfile(person);
  const lookup = DecisionLookup.character(person.id, profiled ? person.name : undefined);
  return (
    <DecisionResults
      controller={controller}
      empty={null}
      lookup={lookup}
      label={profiled ? WORK_DECISIONS.related : copy.settings}
    />
  );
}

function PassageSource({ note }: { note: CharacterPassage }) {
  const read = useAppStore((s) => s.openReading);
  const location = new TextLocation(note.chapter_id, note.source_hash, note.name, note.ordinal);
  return (
    <div className={styles.entry}>
      <div className={styles.muted}>{COMMON.positionedTitle(note.position_label, note.title)}</div>
      <div>{note.event}</div>
      <details>
        <summary>{copy.source}</summary>
        <blockquote>{note.quote}</blockquote>
        <Button size="sm" onClick={() => read(note.chapter_id, location)}>
          {copy.read}
        </Button>
      </details>
    </div>
  );
}

function InBook({ view }: { view: PeopleView }) {
  const [all, showAll] = useState(false);
  const notes = view.directory.passages(view.term);
  const visible = all ? notes : notes.slice(0, 2);
  if (!notes.length) return null;
  return (
    <section className={styles.notes}>
      <div className={styles.title}>
        <strong>{copy.eventHeading}</strong>
        <span className={styles.muted}>{copy.excerptCount(notes.length)}</span>
      </div>
      {view.person && <div className={styles.muted}>{copy.byText}</div>}
      {visible.map((note) => (
        <PassageSource note={note} key={note.ref} />
      ))}
      {notes.length > 2 && (
        <Button size="sm" variant="ghost" aria-expanded={all} onClick={() => showAll(!all)}>
          {all ? copy.fewerExcerpts : copy.allExcerpts(notes.length)}
        </Button>
      )}
    </section>
  );
}

function PeopleResources({ view, openDrafts, decisions, prepareDiscussion, hasDraft }: Props) {
  const { term } = view;
  return (
    <>
      {decisions && view.person && (
        <PersonDecisions key={view.person.id} person={view.person} controller={decisions} />
      )}
      <DraftLinks view={view} openDrafts={openDrafts} />
      <InBook key={term} view={view} />
      {prepareDiscussion && (
        <Button
          variant="secondary"
          size="sm"
          disabled={hasDraft}
          title={hasDraft ? copy.draftReady : copy.outlinePrompt(term)}
          onClick={() => prepareDiscussion(copy.outlinePrompt(term))}
        >
          {copy.prepare}
        </Button>
      )}
    </>
  );
}

export function PeoplePanel(props: Props) {
  const { view, channel, workId } = props;
  const [spot, move] = useState<TextLocation | null>(null);
  const { term, selection } = view;
  return (
    <div className={styles.panel}>
      {!spot && (selection ? <Selected view={view} /> : <Directory view={view} />)}
      {view.notes.isError && (
        <div role="alert">
          {copy.excerptFailed}{" "}
          <Button size="sm" onClick={() => void view.notes.refetch()}>
            {copy.retry}
          </Button>
        </div>
      )}
      {!!term && (
        <>
          {!spot && <PeopleResources {...props} />}
          <ProseMentions key={term} scope={{ channel, workId, term }} location={spot} move={move} />
        </>
      )}
    </div>
  );
}

export function FocusedDrafts({
  focus,
  back,
  clear,
}: {
  focus: DraftSelection;
  back: () => void;
  clear: () => void;
}) {
  return (
    <div className={styles.focus}>
      <Button size="sm" variant="ghost" leadingIcon={<ArrowLeft size={14} />} onClick={back}>
        {copy.backTo(focus.name)}
      </Button>
      <Button size="sm" variant="ghost" onClick={clear}>
        {copy.allDrafts}
      </Button>
      <strong>{copy.draftHeading(focus.name)}</strong>
      {!focus.characterId && <span className={styles.muted}>{copy.draftsOnly}</span>}
    </div>
  );
}
