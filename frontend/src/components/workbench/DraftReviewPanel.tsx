// Design: docs/design/ui/41-workbench-layout.md §6.3，42-card-system.md 统一问答中的稿件，48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { useLayoutEffect, useRef, useState } from "react";
import { ChevronsDownUp, ChevronsUpDown, MoreHorizontal, Send } from "lucide-react";
import type { Channel } from "phoenix";
import type { DraftReviewController } from "../../hooks/useDraftReview";
import { DRAFT_REVIEW as copy, WORKBENCH } from "../../lib/copy";
import { manuscript } from "../../lib/draftReview";
import { candidateBody } from "../../lib/candidateDecision";
import {
  compareDrafts,
  laterKey,
  reviewRequest,
  type Reading,
  type Selection,
} from "../../lib/draftReview";
import { DraftPurpose } from "../../lib/schemas";
import type {
  AdoptionAction,
  DraftRequest,
  AdoptionInboxEntry as Entry,
  ReviewPage,
} from "../../lib/schemas";
import { isImeComposing } from "../../lib/ime";
import { CandidateMaterialDisclosure } from "../shared/CandidateMaterialDisclosure";
import {
  Button,
  DropdownMenu,
  DropdownMenuTrigger,
  DropdownMenuContent,
  DropdownMenuItem,
  Textarea,
} from "../ui";
import styles from "./DraftReviewPanel.module.css";

export type ReviewProps = {
  controller: DraftReviewController;
  readOnly: boolean;
  channel: Channel | null;
  workId: string | null;
  disabled: boolean;
  live: boolean;
  onAction: (action: AdoptionAction, edited?: string) => void;
  onSend: (request: DraftRequest, text: string) => void;
  onStop: () => void;
};

function Changes({ original, revised }: { original: Entry; revised: Entry }) {
  const differences = compareDrafts(manuscript(original), manuscript(revised));
  return differences.length
    ? differences.map((change, index) => (
        <div key={index} className={styles.change}>
          {change.leading}
          {change.before && (
            <div>
              <span>{copy.before}</span>
              <del>{change.before}</del>
            </div>
          )}
          {change.after && (
            <div>
              <span>{copy.after}</span>
              <ins>{change.after}</ins>
            </div>
          )}
          {change.trailing}
        </div>
      ))
    : copy.unchanged;
}

function Reader({
  viewed,
  compare,
  page,
  update,
  select,
  editing,
  body,
}: {
  viewed: Entry;
  compare?: Entry;
  page: ReviewPage;
  update: (value: Partial<ReviewPage>) => void;
  select: boolean;
  editing: boolean;
  body: string;
}) {
  const area = useRef<HTMLDivElement>(null);
  const position = compare ? "changeTop" : "top";
  const firstTop = useRef(page[position] ?? 0);
  useLayoutEffect(() => {
    if (area.current) area.current.scrollTop = firstTop.current;
  }, []);
  const capture = () => {
    const selection = window.getSelection();
    if (!select || !area.current || !selection?.rangeCount || selection.isCollapsed) return;
    const range = selection.getRangeAt(0);
    if (!area.current.contains(range.commonAncestorContainer)) return;
    const prefix = range.cloneRange();
    prefix.selectNodeContents(area.current);
    prefix.setEnd(range.startContainer, range.startOffset);
    const start = prefix.toString().length;
    if (range.toString().trim()) update({ selection: [start, start + range.toString().length] });
  };
  if (editing)
    return (
      <Textarea
        aria-label={WORKBENCH.adoptionEditAriaLabel}
        autoCorrect="off"
        autoCapitalize="off"
        spellCheck={false}
        className={styles.editor}
        value={page.edit ?? body}
        onChange={(e) => update({ edit: e.target.value })}
      />
    );
  return (
    <div
      ref={area}
      className={styles.reader}
      tabIndex={0}
      role="region"
      aria-label={copy.scroll}
      onScroll={(e) => update({ [position]: e.currentTarget.scrollTop })}
      onMouseUp={capture}
      onKeyUp={capture}
    >
      {compare ? <Changes original={compare} revised={viewed} /> : body}
    </div>
  );
}

function ReviewInput({
  base,
  label,
  disabled,
  send,
  page,
  update,
}: {
  base: Entry;
  label: string;
  disabled: boolean;
  send: ReviewProps["onSend"];
  page: ReviewPage;
  update: (value: Partial<ReviewPage>) => void;
}) {
  const comment = page.comment ?? "";
  const selection: Selection | undefined = page.selection;
  const action = (purpose: DraftRequest["purpose"]) => {
    if (comment.trim() && !disabled) send(reviewRequest(base, purpose, selection), comment);
  };
  return (
    <>
      {selection && (
        <div className={styles.row}>
          <span className={styles.excerpt}>
            {copy.selection(candidateBody(base).slice(...selection))}
          </span>
          <Button variant="ghost" size="sm" onClick={() => update({ selection: undefined })}>
            {copy.clearSelection}
          </Button>
        </div>
      )}
      <div className={styles.reply}>
        <Textarea
          aria-label={copy.input(label)}
          placeholder={copy.input(label)}
          rows={1}
          value={comment}
          onChange={(e) => update({ comment: e.target.value })}
          onKeyDown={(e) => {
            if (e.key === "Enter" && !e.shiftKey && !isImeComposing(e)) {
              e.preventDefault();
              action(DraftPurpose.revise);
            }
          }}
        />
        <Button
          size="sm"
          disabled={disabled || !comment.trim()}
          onClick={() => action(DraftPurpose.consult)}
        >
          {copy.consult}
        </Button>
        <Button
          variant="primary"
          size="sm"
          leadingIcon={<Send size={14} />}
          disabled={disabled || !comment.trim()}
          onClick={() => action(DraftPurpose.revise)}
        >
          {selection ? copy.pick : copy.revise}
        </Button>
      </div>
    </>
  );
}

type ActionProps = {
  view: NonNullable<ReturnType<DraftReviewController["book"]["active"]>>;
  book: DraftReviewController["book"];
  cursor: Reading;
  waiting: boolean;
  onAction: ReviewProps["onAction"];
  move: (entry: Entry, base?: boolean) => void;
  page: ReviewPage;
  update: (value: Partial<ReviewPage>) => void;
};
function MoreActions({
  view,
  waiting,
  book,
  cursor,
  onAction,
  count,
}: ActionProps & { count: number }) {
  const { discard, comparison, joining, closureActions } = view.rights.actions;
  const { later } = view;
  if (!discard && !comparison && !closureActions.length) return null;
  return (
    <DropdownMenu>
      <DropdownMenuTrigger>
        <Button size="sm" variant="ghost" aria-label={copy.more} disabled={waiting}>
          <MoreHorizontal size={16} />
        </Button>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end">
        {count > 1 && !later && (
          <DropdownMenuItem
            onSelect={() => {
              const one = book.focus(cursor, true);
              if (one) onAction(one);
            }}
          >
            {copy.justOne}
          </DropdownMenuItem>
        )}
        {comparison && (
          <DropdownMenuItem onSelect={() => onAction(comparison)}>
            {joining ? WORKBENCH.joinRevision : WORKBENCH.separateRevision}
          </DropdownMenuItem>
        )}
        {closureActions.map((action) => (
          <DropdownMenuItem key={action.action_id} onSelect={() => onAction(action)}>
            {WORKBENCH.adoptionCloseWith(
              action.solution!.title,
              action.solution!.source_delivered_at,
            )}
          </DropdownMenuItem>
        ))}
        {discard && (
          <DropdownMenuItem tone="danger" onSelect={() => onAction(discard)}>
            {WORKBENCH.adoptionDiscard}
          </DropdownMenuItem>
        )}
      </DropdownMenuContent>
    </DropdownMenu>
  );
}

function EditActions({ view, page, book, waiting, update, onAction }: ActionProps) {
  const { edit, discussEdit } = view.rights.actions;
  const label = book.label(view.viewed);
  const commit = edit ?? discussEdit;
  const sendChange = () => {
    if (commit && page.edit !== undefined) onAction(commit, page.edit);
  };
  return (
    <>
      <Button size="sm" onClick={() => update({ editing: false })}>
        {copy.keepEdit}
      </Button>
      <Button size="sm" variant="ghost" onClick={() => update({ edit: undefined, editing: false })}>
        {WORKBENCH.adoptionCancelEdit}
      </Button>
      {commit && (
        <Button
          size="sm"
          variant="primary"
          disabled={waiting || !page.edit?.trim()}
          onClick={sendChange}
        >
          {edit ? copy.submitEdit(label) : WORKBENCH.adoptionDiscussEdit}
        </Button>
      )}
      {!commit && <span>{WORKBENCH.adoptionUnsentEdit}</span>}
    </>
  );
}

function DraftActions(props: ActionProps) {
  const { view, book, cursor, page, move, waiting, onAction, update } = props;
  const { base, viewed, rights, later } = view;
  const current = base === viewed;
  const label = book.label(viewed);
  const { edit, accept, attention, discuss } = rights.actions;
  const focus = book.focus(cursor);
  const count = (focus?.review?.also.length ?? 0) + 1;
  return (
    <>
      <span className={styles.effect}>
        {rights.pending
          ? (rights.notice ?? rights.proseNotice ?? rights.header.statusLabel)
          : rights.header.statusLabel}
      </span>
      {!current && (
        <Button size="sm" onClick={() => move(base)}>
          {copy.returnToBase}
        </Button>
      )}
      {!current && !later && attention && (
        <Button size="sm" onClick={() => move(viewed, true)}>
          {copy.choose}
        </Button>
      )}
      {(page.edit !== undefined || edit) && (
        <Button
          size="sm"
          disabled={waiting}
          onClick={() => update({ editing: true, edit: page.edit ?? rights.body })}
        >
          {page.edit !== undefined ? copy.returnEdit : copy.edit}
        </Button>
      )}
      {focus && (
        <Button size="sm" disabled={waiting} onClick={() => onAction(focus)}>
          {later ? copy.resume : copy.group(count)}
        </Button>
      )}
      {accept && page.edit === undefined && (
        <Button size="sm" variant="accent" disabled={waiting} onClick={() => onAction(accept)}>
          {copy.adoption(label)}
        </Button>
      )}
      {discuss && (
        <Button size="sm" disabled={waiting} onClick={() => onAction(discuss)}>
          {WORKBENCH.adoptionDiscussCandidate}
        </Button>
      )}
      <MoreActions {...props} count={count} />
    </>
  );
}

function ComparisonBar({
  view,
  book,
  update,
  compare,
  editing,
  details,
  setDetails,
}: Pick<ActionProps, "view" | "book" | "update"> & {
  compare?: Entry;
  editing: boolean;
  details: boolean;
  setDetails: (open: boolean) => void;
}) {
  const { viewed, base, versions, editable } = view;
  const current = viewed === base;
  const parent = book.parent(viewed);
  const label = book.label(viewed);
  return (
    <div className={styles.row}>
      <span>
        {copy.selected(label)}
        {parent ? " · " + copy.revision(book.label(parent)) : ""}
      </span>
      {!current && editable && <span>{copy.authoring(book.label(base))}</span>}
      {!editing && (
        <>
          {compare ? (
            <Button
              size="sm"
              variant="ghost"
              onClick={() => {
                update({ compare: null });
                setDetails(false);
              }}
            >
              {copy.read}
            </Button>
          ) : (
            parent &&
            versions.includes(parent) && (
              <Button
                size="sm"
                variant="ghost"
                onClick={() => {
                  update({ compare: parent.artifact_id });
                  setDetails(false);
                }}
              >
                {copy.change}
              </Button>
            )
          )}
          {versions.length > 1 && (
            <DropdownMenu>
              <DropdownMenuTrigger>
                <Button size="sm" variant="ghost">
                  {compare ? copy.compareWith(book.label(compare)) : copy.compare}
                </Button>
              </DropdownMenuTrigger>
              <DropdownMenuContent>
                {versions
                  .filter((e) => e !== viewed)
                  .map((e) => (
                    <DropdownMenuItem
                      key={e.artifact_id}
                      onSelect={() => {
                        update({ compare: e.artifact_id });
                        setDetails(false);
                      }}
                    >
                      {copy.compareWith(book.label(e))}
                    </DropdownMenuItem>
                  ))}
              </DropdownMenuContent>
            </DropdownMenu>
          )}
          <Button size="sm" variant="ghost" active={details} onClick={() => setDetails(!details)}>
            {copy.basis}
          </Button>
        </>
      )}
    </div>
  );
}

export function DraftReviewPanel({
  controller,
  channel,
  workId,
  disabled,
  live,
  onAction,
  onSend,
  onStop,
  required,
  readOnly,
}: ReviewProps & { required?: string }) {
  const { book, reading, show, changePage, pages } = controller;
  const usage = copy.keepOriginals;
  const group = required ? book.later.get(required) : undefined;
  const [preview, setPreview] = useState<Reading | null>(null);
  const [expanded, setExpanded] = useState(false);
  const [formal, setFormal] = useState(false);
  const [details, setDetails] = useState(false);
  const [collapsed, setCollapsed] = useState(!!required);
  const cursor = required ? (preview ?? (group && book.saved(group))) : reading;
  const view = cursor && book.active(cursor, required);
  if (!view || !cursor) return required ? <p role="status">{copy.unavailable}</p> : null;
  const { viewed, base, versions, rights, editable } = view;
  const id = viewed.artifact_id;
  const current = base === viewed;
  const page = pages[id] ?? {};
  const update = (value: Partial<ReviewPage>) => changePage(id, value);
  const parent = book.parent(viewed);
  const earlier = page.compare === undefined ? parent : book.get(page.compare ?? undefined);
  const compare = earlier && versions.includes(earlier) && earlier !== viewed ? earlier : undefined;
  const editing = page.edit !== undefined && page.editing && !required && !readOnly;
  const edited = rights.body !== view.original;
  const waiting = disabled || live;
  const move = (entry: Entry, rebase = false) => {
    const next = {
      viewing: entry.artifact_id,
      base: rebase ? entry.artifact_id : base.artifact_id,
    };
    if (required) setPreview(next);
    else show(next);
    setDetails(false);
    setFormal(false);
  };
  const commands = { view, book, cursor, waiting, onAction, move, page, update };
  const toggle = (
    <Button
      variant="ghost"
      size="sm"
      aria-expanded={expanded}
      leadingIcon={expanded ? <ChevronsDownUp size={15} /> : <ChevronsUpDown size={15} />}
      onClick={() => setExpanded(!expanded)}
    >
      {expanded ? copy.shrink : copy.expand}
    </Button>
  );
  if (collapsed)
    return (
      <div className={styles.row}>
        <strong>
          {book.title(viewed)} · {copy.count(versions.length)}
        </strong>
        <Button size="sm" onClick={() => setCollapsed(false)}>
          {copy.viewDrafts}
        </Button>
        <span>{usage}</span>
      </div>
    );
  return (
    <section
      className={styles.panel}
      data-expanded={expanded}
      data-required={!!required}
      aria-label={book.title(viewed)}
    >
      <header className={styles.row}>
        <strong className={styles.title}>{book.title(viewed)}</strong>
        <div className={styles.versions}>
          {versions.map((e) => (
            <Button
              key={e.artifact_id}
              size="sm"
              variant="ghost"
              active={viewed === e}
              aria-pressed={viewed === e}
              onClick={() => move(e)}
            >
              {book.label(e)}
              {e.draft_origin !== e.decision_group_ref && " · " + copy.independent}
              {pages[e.artifact_id]?.edit !== undefined && " · " + copy.unsent}
            </Button>
          ))}
        </div>
        {edited && (
          <Button
            size="sm"
            onClick={() => {
              setDetails(false);
              setFormal(!formal);
            }}
          >
            {formal ? copy.origin : copy.finalEdit}
          </Button>
        )}
        {toggle}
        <Button
          size="sm"
          variant="ghost"
          onClick={() => (required ? setCollapsed(true) : controller.minimize())}
        >
          {required ? copy.showQuestion : copy.discussion}
        </Button>
      </header>
      <ComparisonBar
        view={view}
        book={book}
        update={update}
        compare={compare}
        editing={!!editing}
        details={details}
        setDetails={setDetails}
      />
      {details && !editing ? (
        <div className={styles.reader} tabIndex={0}>
          {WORKBENCH.adoptionDeliveredAt(viewed.source_delivered_at)}
          {"\n"}
          {rights.structurePreview}
          {"\n"}
          {rights.proseNotice}
          {rights.materials && (
            <CandidateMaterialDisclosure
              material={rights.materials}
              channel={channel}
              workId={workId}
            />
          )}
        </div>
      ) : (
        <Reader
          key={JSON.stringify([id, compare?.artifact_id, editing])}
          viewed={viewed}
          compare={formal ? undefined : compare}
          page={page}
          update={update}
          editing={!!editing}
          select={editable && current && !compare}
          body={formal ? rights.body : view.original}
        />
      )}
      {!required && !editing && (!editable || readOnly) && page.comment && (
        <Textarea aria-label={copy.note} readOnly value={page.comment} rows={1} />
      )}
      {required || readOnly ? (
        <div className={styles.row}>{required ? usage : rights.header.statusLabel}</div>
      ) : (
        <>
          <div className={styles.row}>
            {editing ? <EditActions {...commands} /> : <DraftActions {...commands} />}
            {live && (
              <Button size="sm" variant="danger" onClick={onStop}>
                {WORKBENCH.creationStop}
              </Button>
            )}
          </div>
          {editable && !editing && !laterKey(viewed) && (
            <ReviewInput
              base={base}
              label={book.label(base)}
              disabled={waiting}
              send={onSend}
              page={pages[base.artifact_id] ?? {}}
              update={(value) => changePage(base.artifact_id, value)}
            />
          )}
        </>
      )}
    </section>
  );
}
