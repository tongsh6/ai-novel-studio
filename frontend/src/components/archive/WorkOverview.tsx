// Design: docs/design/ui/43-structure-panel.md §4.1，48-design-system-and-tokens.md §3–§4
import { useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { ImagePlus, Pencil, MessagesSquare } from "lucide-react";
import type { Channel } from "phoenix";
import { ARCHIVE, PROFILE as copy, profileValue } from "../../lib/copy";
import { ProfileKey as Key, type WorkProfile, type WorkStats } from "../../lib/schemas";
import { getMainOutline, getWorkCover } from "../../lib/socket";
import { workFactQuery } from "../../lib/works";
import { ProfileSections as sections, type ProfileSection } from "../../lib/workProfile";
import { useProfileEditor, type ProfileEditor } from "../../hooks/useProfileEditor";
import { Button } from "../ui";
import { MarkdownText } from "../shared/MarkdownText";
import { ProfileDialog } from "./ProfileDialog";
import styles from "./WorkOverview.module.css";

type Props = {
  book: WorkProfile;
  stats?: WorkStats;
  channel: Channel | null;
  session: string | null;
  writable: boolean;
  ready: boolean;
  onDiscuss?: () => void;
  hasDraft?: boolean;
};

function MainOutline({ channel, book }: Pick<Props, "channel" | "book">) {
  const [open, setOpen] = useState(false);
  const outline = useQuery(
    workFactQuery(open ? channel : null, book.id, "main_outline", getMainOutline),
  );
  return (
    <details className={styles.outline} onToggle={(e) => setOpen(e.currentTarget.open)}>
      <summary>{ARCHIVE.profileMainOutline}</summary>
      {open &&
        (outline.isError ? (
          <Button variant="ghost" size="sm" onClick={() => void outline.refetch()}>
            {ARCHIVE.outlineFailed}
          </Button>
        ) : outline.data ? (
          <MarkdownText text={outline.data} />
        ) : (
          ARCHIVE.outlineLoading
        ))}
    </details>
  );
}

function Content({ text, markdown = false }: { text: string; markdown?: boolean }) {
  const [open, setOpen] = useState(false);
  const expandable = text.length > 85 || text.split("\n").length > 3;
  return (
    <>
      <div className={expandable && !open ? styles.clamp : styles.full}>
        {markdown ? <MarkdownText text={text} /> : text}
      </div>
      {expandable && (
        <Button size="sm" variant="ghost" aria-expanded={open} onClick={() => setOpen(!open)}>
          {open ? copy.less : copy.more}
        </Button>
      )}
    </>
  );
}

function DetailRows({ book, keys }: { book: WorkProfile; keys: Key[] }) {
  const visible = keys.filter((key) => !!book[key]);
  if (!visible.length) return null;
  return (
    <dl className={styles.details}>
      {visible.map((key) => (
        <div key={key}>
          <dt>{copy.labels[key]}</dt>
          <dd>
            <Content text={String(book[key])} markdown={key === Key.theme} />
          </dd>
        </div>
      ))}
    </dl>
  );
}

function Cover({ url, add }: { url: string | null; add?: () => void }) {
  if (url) return <img className={styles.cover} src={url} alt={copy.cover} />;
  if (!add) return null;
  return (
    <Button className={styles.binding} variant="ghost" onClick={add}>
      <ImagePlus size={20} />
      <span>{copy.addCover}</span>
    </Button>
  );
}

function needsIntroduction(book: WorkProfile) {
  return ![
    book.pen_name,
    book.genre,
    book.writing_status,
    book.serial_form,
    book.tags,
    book.synopsis,
  ].some(Boolean);
}

function BookIdentity({
  book,
  cover,
  addCover,
}: {
  book: WorkProfile;
  cover: string | null;
  addCover?: () => void;
}) {
  const details = [book.genre, book.writing_status, book.serial_form].filter(Boolean);
  return (
    <>
      <div className={cover || addCover ? styles.identity : undefined}>
        <Cover url={cover} add={addCover} />
        <div className={styles.info}>
          <h2>{book.title}</h2>
          {book.pen_name && <div>{copy.author(book.pen_name)}</div>}
          {!!details.length && <div>{details.join(" · ")}</div>}
          {book.tags && <div className={styles.tags}>{book.tags}</div>}
          {needsIntroduction(book) && <div>{copy.noBasics}</div>}
        </div>
      </div>
      {book.synopsis && (
        <div className={styles.synopsis}>
          <Content text={book.synopsis} />
        </div>
      )}
      <DetailRows book={book} keys={[Key.tone_preference, Key.style_summary, Key.target_reader]} />
    </>
  );
}

function Progress({ book, stats }: Pick<Props, "book" | "stats">) {
  if (!stats) return <p className={styles.hint}>{ARCHIVE.overviewUnavailable}</p>;
  return (
    <dl className={styles.details}>
      <div>
        <dt>{copy.progress}</dt>
        <dd>
          <b>{copy.words(stats.words_total)}</b>
          {book.target_length && (
            <span className={styles.goal}>
              {copy.target(profileValue(Key.target_length, book.target_length)!)}
            </span>
          )}
        </dd>
      </div>
      <div>
        <dt>{copy.chapters}</dt>
        <dd>
          {copy.volumes(stats.volumes)} · {copy.chaptersCount(stats.chapters)}
          {book.planned_volumes && (
            <span className={styles.goal}>{copy.target(copy.volumes(book.planned_volumes))}</span>
          )}
          {stats.chapters_with_prose !== stats.chapters && (
            <div className={styles.hint}>{copy.proseChapters(stats.chapters_with_prose)}</div>
          )}
        </dd>
      </div>
      <div>
        <dt>{copy.recent}</dt>
        <dd>{book.last_created_at ? copy.timestamp(book.last_created_at) : copy.noTime}</dd>
      </div>
    </dl>
  );
}

function SectionTitle({
  section,
  edit,
  disabled,
  saved,
}: {
  section: ProfileSection;
  saved: ProfileSection | null;
  edit?: (section: ProfileSection) => void;
  disabled: boolean;
}) {
  return (
    <div className={styles.heading}>
      <h3>{section.heading}</h3>
      {saved === section && (
        <span role="status" className={styles.saved}>
          {copy.saved}
        </span>
      )}
      {edit && (
        <Button
          variant="ghost"
          size="sm"
          disabled={disabled}
          leadingIcon={<Pencil size={13} />}
          onClick={() => edit(section)}
        >
          {section.edit}
        </Button>
      )}
    </div>
  );
}

function Direction({
  book,
  channel,
  onDiscuss,
  hasDraft,
}: Pick<Props, "book" | "channel" | "onDiscuss" | "hasDraft">) {
  const keys = sections.direction.fields.map((field) => field.key);
  return (
    <>
      <DetailRows book={book} keys={keys} />
      {book.has_main_outline && <MainOutline book={book} channel={channel} />}
      {!book.has_main_outline && keys.every((key) => !book[key]) && (
        <p className={styles.hint}>{copy.noDirection}</p>
      )}
      {onDiscuss && (
        <Button
          size="sm"
          disabled={hasDraft}
          title={hasDraft ? copy.existingDraft : copy.prompt}
          leadingIcon={<MessagesSquare size={14} />}
          onClick={onDiscuss}
        >
          {copy.discuss}
        </Button>
      )}
    </>
  );
}

function useCover(book: WorkProfile, channel: Channel | null) {
  const cover = useQuery(
    workFactQuery(
      book.has_cover ? channel : null,
      book.id,
      ["cover", String(book.revision)],
      getWorkCover,
    ),
  );
  return {
    url: cover.data ?? null,
    failed: book.has_cover && cover.isError,
    ready: !book.has_cover || cover.isSuccess,
    refetch: cover.refetch,
  };
}

function Basic({
  book,
  editor,
  cover,
  edit,
  ready,
}: {
  book: WorkProfile;
  editor: ProfileEditor;
  cover: ReturnType<typeof useCover>;
  edit?: ProfileEditor["start"];
  ready: boolean;
}) {
  const canEdit = ready && cover.ready;
  const addCover = edit && canEdit ? () => void editor.choose(edit(sections.basic)) : undefined;
  return (
    <section>
      <SectionTitle section={sections.basic} edit={edit} disabled={!canEdit} saved={editor.saved} />
      {cover.failed && (
        <div role="alert">
          {copy.coverUnavailable}{" "}
          <Button size="sm" onClick={() => void cover.refetch()}>
            {copy.retry}
          </Button>
        </div>
      )}
      <BookIdentity book={book} cover={cover.url} addCover={addCover} />
    </section>
  );
}

export function WorkOverview({
  book,
  stats,
  channel,
  session,
  writable,
  ready,
  onDiscuss,
  hasDraft,
}: Props) {
  const cover = useCover(book, channel);
  const editor = useProfileEditor(book, channel, session, cover.url);
  const enabled = writable && !!book.available_actions.length;
  const edit = enabled ? editor.start : undefined;
  return (
    <div className={styles.overview}>
      <Basic book={book} editor={editor} cover={cover} edit={edit} ready={ready} />
      <section>
        <SectionTitle section={sections.plan} saved={editor.saved} edit={edit} disabled={!ready} />
        <Progress book={book} stats={stats} />
      </section>
      <section>
        <SectionTitle
          section={sections.direction}
          saved={editor.saved}
          edit={edit}
          disabled={!ready}
        />
        <Direction
          book={book}
          channel={channel}
          onDiscuss={enabled ? onDiscuss : undefined}
          hasDraft={hasDraft}
        />
      </section>
      {editor.draft && (
        <ProfileDialog
          editor={editor}
          draft={editor.draft}
          book={book}
          cover={cover.url}
          ready={ready && enabled && cover.ready}
        />
      )}
    </div>
  );
}
