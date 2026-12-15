// Design: docs/design/ui/41-workbench-layout.md §6.3、42-card-system.md
import { useRef, useLayoutEffect, useState } from "react";
import type { Channel } from "phoenix";
import type { ComposerDraftController } from "../../hooks/useComposerDrafts";
import { MATERIALS as copy, WORKBENCH } from "../../lib/copy";
import { candidateDecision } from "../../lib/candidateDecision";
import {
  label,
  compareDrafts,
  comparisonOrder,
  manuscript,
  reference,
  materialReference,
  canQuote,
  versions,
} from "../../lib/manuscript";
import type { AdoptionInboxEntry as Entry } from "../../lib/schemas";
import { Button } from "../ui";
import { CandidateMaterialDisclosure } from "../shared/CandidateMaterialDisclosure";
import { AdoptionCards } from "../shared/AdoptionCards";
import styles from "./MaterialReader.module.css";

export interface ReaderContext {
  controller: ComposerDraftController;
  workId: string | null;
  channel: Channel | null;
}
type ReaderProps = {
  refs: string[];
  sources?: ReadonlyMap<string, Entry>;
  context?: ReaderContext;
  question: boolean;
  allowQuote: boolean;
};

function DraftChanges({ current, other }: { current: Entry; other: Entry }) {
  const [original, revised] = comparisonOrder(current, other);
  const differences = compareDrafts(manuscript(original), manuscript(revised));
  return differences.length
    ? differences.map((change, index) => (
        <div key={index} className={styles.change}>
          {change.leading}
          {change.before && (
            <div>
              <span>{original.draft_number ? copy.version(original.draft_number) : label(original)}</span>
              <del>{change.before}</del>
            </div>
          )}
          {change.after && (
            <div>
              <span>{revised.draft_number ? copy.version(revised.draft_number) : label(revised)}</span>
              <ins>{change.after}</ins>
            </div>
          )}
          {change.trailing}
        </div>
      ))
    : copy.unchanged;
}

function Reading({
  entry,
  context,
  sources,
  allowQuote,
  question,
}: Omit<ReaderProps, "refs"> & { entry: Entry }) {
  const { body, materials, notice } = candidateDecision(entry, false);
  const controller = context?.controller;
  const [comparison, setComparison] = useState<string>();
  const [edited, setEdited] = useState(false);
  const [selection, setSelection] = useState<[number, number]>();
  const area = useRef<HTMLDivElement>(null);
  const scroller = useRef<HTMLDivElement>(null);
  const prose = entry.artifact_type === "prose_fragment" && typeof entry.payload?.body === "string";
  const compareTo =
    sources && prose
      ? versions(entry, sources).filter(
          (other) =>
            reference(other) !== reference(entry) && typeof other.payload?.body === "string",
        )
      : [];
  const parent =
    compareTo.find((e) => reference(e) === entry.revision_source?.artifact_ref) ?? compareTo.at(-1);
  const compare = compareTo.find((e) => reference(e) === comparison);
  const quote = allowQuote && !edited && !compare && canQuote(entry) && controller;
  const pos = compare ? "changeTop" : "top";
  const page = controller?.pages[entry.artifact_id];
  const initial = useRef(page);
  useLayoutEffect(() => {
    if (scroller.current) scroller.current.scrollTop = initial.current?.[pos] ?? 0;
  }, [pos, comparison, edited]);
  const capture = () => {
    if (!quote || !area.current) return;
    const selected = window.getSelection();
    if (!selected?.rangeCount || selected.isCollapsed) return setSelection(undefined);
    const range = selected.getRangeAt(0);
    if (!area.current.contains(range.commonAncestorContainer)) return setSelection(undefined);
    const prefix = range.cloneRange();
    prefix.selectNodeContents(area.current);
    prefix.setEnd(range.startContainer, range.startOffset);
    const start = prefix.toString().length;
    setSelection(range.toString().trim() ? [start, start + range.toString().length] : undefined);
  };
  if (!prose)
    return (
      <div className={styles.body}>
        <AdoptionCards
          entries={[entry]}
          draftSources={sources}
          channel={context?.channel}
          workId={context?.workId}
          readOnly
        />
      </div>
    );
  return (
    <>
      {(parent || quote || entry.edited_content || materials) && (
        <div className={styles.tabs}>
          {parent && !edited && (
            <Button
              variant="ghost"
              size="sm"
              onClick={() => {
                setSelection(undefined);
                setComparison(compare ? undefined : reference(parent));
              }}
            >
              {compare ? copy.read : copy.change}
            </Button>
          )}
          {compare && (
            <select
              aria-label={copy.compare}
              value={comparison}
              onChange={(ev) => setComparison(ev.target.value)}
            >
              {compareTo.map((other) => (
                <option key={reference(other)} value={reference(other)}>
                  {label(other)}
                </option>
              ))}
            </select>
          )}
          {entry.edited_content && !compare && (
            <Button variant="ghost" size="sm" onClick={() => setEdited(!edited)}>
              {edited ? copy.origin : copy.finalEdit}
            </Button>
          )}
          {materials && (
            <CandidateMaterialDisclosure
              material={materials}
              channel={context?.channel}
              workId={context?.workId}
            />
          )}
          {quote && (
            <Button
              variant="ghost"
              size="sm"
              onMouseDown={(event) => event.preventDefault()}
              onClick={() => {
                quote.attach(materialReference(entry, selection));
                if (!question) quote.open();
              }}
            >
              {selection ? copy.excerpt : copy.quote}
            </Button>
          )}
        </div>
      )}
      {notice && <span role="status">{notice}</span>}
      <div
        ref={scroller}
        className={styles.body}
        onScroll={(event) => {
          if (edited) return;
          const top = event.currentTarget.scrollTop;
          initial.current = { ...initial.current, [pos]: top };
          controller?.changePage(entry.artifact_id, { [pos]: top });
        }}
      >
        <div
          className={styles.prose}
          ref={area}
          tabIndex={0}
          aria-label={copy.scroll}
          onMouseUp={capture}
          onKeyUp={capture}
        >
          {compare ? (
            <DraftChanges current={entry} other={compare} />
          ) : edited ? (
            body
          ) : (
            manuscript(entry)
          )}
        </div>
      </div>
    </>
  );
}

// 只显示当前问题关联的原件，或作者主动打开的版本。阅读和引用相互独立。
export function MaterialReader({ refs, sources, context, question, allowQuote }: ReaderProps) {
  const [viewed, setViewed] = useState(refs[0]);
  const [collapsed, setCollapsed] = useState(false);
  const active = question && refs.includes(viewed) ? viewed : refs[0];
  const entry = sources?.get(active);
  const choices = question
    ? refs.flatMap((ref) => sources?.get(ref) ?? [])
    : entry && sources
      ? versions(entry, sources)
      : [];
  return (
    <section className={styles.reader}>
      <div className={styles.tabs}>
        {entry ? (
          choices.length > 1 ? (
            <select
              aria-label={copy.original}
              value={active}
              onChange={(event) => {
                if (question) setViewed(event.target.value);
                else context?.controller.open(event.target.value);
              }}
            >
              {choices.map((v) => (
                <option key={reference(v)} value={reference(v)}>
                  {label(v)}
                </option>
              ))}
            </select>
          ) : (
            <strong>{label(entry)}</strong>
          )
        ) : (
          <span role="status">{WORKBENCH.adoptionMaterialUnavailable}</span>
        )}
        {question ? (
          <Button variant="ghost" size="sm" onClick={() => setCollapsed(!collapsed)}>
            {collapsed ? copy.expand : copy.shrink}
          </Button>
        ) : (
          <Button variant="ghost" size="sm" onClick={() => context?.controller.open()}>
            {copy.close}
          </Button>
        )}
      </div>
      {!collapsed && entry && (
        <Reading
          key={active}
          entry={entry}
          sources={sources}
          context={context}
          allowQuote={allowQuote}
          question={question}
        />
      )}
    </section>
  );
}
