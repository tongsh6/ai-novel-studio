// Design: docs/design/ui/41-workbench-layout.md §6.3、42-card-system.md
import { useRef, useLayoutEffect, useState, type ReactNode } from "react";
import type { Channel } from "phoenix";
import type { ComposerDraftController } from "../../hooks/useComposerDrafts";
import { MATERIALS as copy, WORKBENCH } from "../../lib/copy";
import { candidateDecision, characterFieldValue } from "../../lib/candidateDecision";
import { ProfileSections } from "../../lib/workProfile";
import {
  label,
  compareDrafts,
  comparisonOrder,
  manuscript,
  reference,
  materialReference,
  canQuote,
  versions,
  volumePlan,
  volumeText,
} from "../../lib/manuscript";
import type { AdoptionInboxEntry as Entry } from "../../lib/schemas";
import { Button, Select } from "../ui";
import { CandidateMaterialDisclosure } from "../shared/CandidateMaterialDisclosure";
import { AdoptionCards } from "../shared/AdoptionCards";
import styles from "./MaterialReader.module.css";

export interface ReaderContext {
  controller: Pick<
    ComposerDraftController,
    "ready" | "error" | "pages" | "changePage" | "open" | "attach" | "reading" | "material"
  >;
  workId: string | null;
  channel: Channel | null;
}
type ReaderProps = {
  active: string;
  onClose: () => void;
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
              <span>
                {original.draft_number ? copy.version(original.draft_number) : label(original)}
              </span>
              <del>{change.before}</del>
            </div>
          )}
          {change.after && (
            <div>
              <span>
                {revised.draft_number ? copy.version(revised.draft_number) : label(revised)}
              </span>
              <ins>{change.after}</ins>
            </div>
          )}
          {change.trailing}
        </div>
      ))
    : copy.unchanged;
}

function ReadProfile({ entry, edited }: { entry: Entry; edited: boolean }) {
  const original = entry.payload ?? {};
  const fields = edited ? { ...original, ...entry.edited_profile_fields } : original;
  const person = entry.artifact_type === "character_seed";
  const labels = person
    ? WORKBENCH.characterProfileFields
    : Object.values(ProfileSections).flatMap((section) =>
        section.fields.map((field) => [field.key, field.label] as const),
      );
  return (
    <>
      {labels
        .filter(([key]) => key in fields)
        .map(([key, label]) => {
          const value = fields[key];
          return (
            <div key={key}>
              <strong>{label}</strong>
              <p>
                {person
                  ? characterFieldValue(key, value)
                  : typeof value === "number" || typeof value === "string"
                    ? String(value)
                    : WORKBENCH.characterFieldEmpty}
              </p>
            </div>
          );
        })}
    </>
  );
}

function Reading({
  entry,
  context,
  sources,
  allowQuote,
  heading,
}: Pick<ReaderProps, "context" | "sources" | "allowQuote"> & { entry: Entry; heading: ReactNode }) {
  const { body, materials, proposalNote } = candidateDecision(entry);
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
  const showSource = materials && (materials.basis !== 0 || materials.original);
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
  if (
    !prose &&
    !volumePlan(entry) &&
    !entry.editable_design_fields?.length &&
    !entry.edited_profile_fields
  )
    return (
      <>
        <div className={styles.tabs}>{heading}</div>
        <div className={styles.body}>
          <AdoptionCards
            entries={[entry]}
            draftSources={sources}
            channel={context?.channel}
            workId={context?.workId}
          />
        </div>
      </>
    );
  return (
    <>
      <div className={styles.tabs}>
        {heading}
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
        {compare && compareTo.length > 1 && (
          <Select
            compact
            className={styles.select}
            aria-label={copy.compare}
            value={comparison}
            onChange={(ev) => setComparison(ev.target.value)}
          >
            {compareTo.map((other) => (
              <option key={reference(other)} value={reference(other)}>
                {label(other, true, sources)}
              </option>
            ))}
          </Select>
        )}
        {(entry.edited_content ||
          entry.edited_volume_plan ||
          entry.edited_design_fields ||
          entry.edited_profile_fields) &&
          !compare && (
            <Button variant="ghost" size="sm" onClick={() => setEdited(!edited)}>
              {edited
                ? copy.origin
                : entry.edited_volume_plan
                  ? copy.planEdited
                  : entry.edited_design_fields
                    ? copy.designEdited
                    : entry.edited_profile_fields
                      ? copy.profileEdited
                      : copy.finalEdit}
            </Button>
          )}
        {showSource && (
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
              quote.open();
            }}
          >
            {selection ? copy.excerpt : copy.quote}
          </Button>
        )}
      </div>
      {edited && entry.edited_chapter_title && (
        <strong>{copy.committedChapter(entry.edited_chapter_title)}</strong>
      )}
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
          ) : entry.edited_profile_fields ? (
            <ReadProfile entry={entry} edited={edited} />
          ) : edited ? (
            entry.edited_volume_plan ? (
              volumeText(entry.edited_volume_plan)
            ) : entry.edited_design_fields && entry.editable_design_fields ? (
              <>
                {entry.outcome === "edited_accepted" &&
                  typeof entry.adopted_effect?.preview === "string" && (
                    <p>{entry.adopted_effect.preview}</p>
                  )}
                {entry.editable_design_fields.map((field) => {
                  const edits = entry.edited_design_fields!;
                  const value = field.id in edits ? edits[field.id] : field.value;
                  return (
                    <div key={field.id}>
                      <strong>{field.label}</strong>
                      <p>
                        {field.choices.find((choice) => choice.value === value)?.label ?? value}
                      </p>
                    </div>
                  );
                })}
              </>
            ) : (
              body
            )
          ) : entry.editable_design_fields?.length && typeof entry.payload?.preview === "string" ? (
            entry.payload.preview
          ) : (
            manuscript(entry)
          )}
        </div>
        {!compare && proposalNote && (
          <aside aria-label={WORKBENCH.proposalNote}>
            <strong>{WORKBENCH.proposalNote}</strong>
            <p>{proposalNote}</p>
          </aside>
        )}
      </div>
    </>
  );
}

// 只显示当前问题关联的原件，或作者主动打开的版本。阅读和引用相互独立。
export function MaterialReader({
  active,
  onClose,
  refs,
  sources,
  context,
  question,
  allowQuote,
}: ReaderProps) {
  const entry = sources?.get(active);
  const choices = question
    ? refs.flatMap((ref) => sources?.get(ref) ?? [])
    : entry && sources
      ? versions(entry, sources)
      : [];
  const heading = (
    <>
      {entry ? (
        choices.length > 1 ? (
          <Select
            compact
            className={styles.select}
            aria-label={copy.original}
            value={active}
            onChange={(event) => context?.controller.open(event.target.value)}
          >
            {choices.map((v) => (
              <option key={reference(v)} value={reference(v)}>
                {question && refs.length > 1
                  ? copy.indexedOriginal(refs.indexOf(reference(v)) + 1, label(v, true, sources))
                  : label(v, true, sources)}
              </option>
            ))}
          </Select>
        ) : (
          <strong>{label(entry)}</strong>
        )
      ) : (
        <span role="status">{WORKBENCH.adoptionMaterialUnavailable}</span>
      )}
      <Button variant="ghost" size="sm" onClick={onClose}>
        {question ? copy.shrink : copy.close}
      </Button>
    </>
  );
  return (
    <section className={styles.reader}>
      {entry ? (
        <Reading
          key={active}
          entry={entry}
          heading={heading}
          sources={sources}
          context={context}
          allowQuote={allowQuote}
        />
      ) : (
        <div className={styles.tabs}>{heading}</div>
      )}
    </section>
  );
}
