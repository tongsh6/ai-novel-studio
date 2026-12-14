// Design: docs/design/07-workbench-ui-contract.md §2.5、§4.1，docs/design/ui/43-structure-panel.md §5.2，48-design-system-and-tokens.md §4
import { useQuery } from "@tanstack/react-query";
import { useState } from "react";
import type { DecisionView } from "../../hooks/useWorkDecisions";
import { WORK_DECISIONS as copy } from "../../lib/copy";
import type { WorkDecisionReceipt } from "../../lib/schemas";
import { DecisionEdit, type DecisionRow } from "../../lib/workDecisions";
import { Button, Textarea } from "../ui";
import styles from "./WorkDecisions.module.css";

type Props = {
  controller: DecisionView;
  receipts?: WorkDecisionReceipt[];
  selection?: DecisionRow[];
  label?: string;
};
type LineProps = { row: DecisionRow; controller: DecisionView };

function DecisionEditor({
  row,
  controller,
  draft,
  change,
}: LineProps & { draft: DecisionEdit; change: (draft: DecisionEdit | null) => void }) {
  const save = async () => {
    if (await controller.submit(draft.action, draft.text)) change(null);
  };
  return (
    <div className={styles.editor}>
      <Textarea
        aria-label={row.later ? copy.answerLabel : copy.editLabel}
        rows={3}
        value={draft.text}
        disabled={controller.busy}
        onChange={(event) => change(draft.update(event.target.value))}
      />
      {!draft.matches(row.adjust) && <span role="status">{copy.conflict}</span>}
      <div className={styles.tools}>
        <Button
          size="sm"
          variant="primary"
          disabled={!controller.enabled || !draft.ready(row.adjust)}
          onClick={() => void save()}
        >
          {row.later ? copy.settle : copy.save}
        </Button>
        <Button size="sm" disabled={controller.busy} onClick={() => change(null)}>
          {copy.cancel}
        </Button>
      </div>
    </div>
  );
}

function DecisionActions({
  row,
  controller,
  edit,
}: LineProps & { edit: (draft: DecisionEdit) => void }) {
  const { adjust, withdraw } = row;
  return (
    <div className={styles.tools}>
      {adjust && (
        <Button
          size="sm"
          variant="ghost"
          disabled={!controller.enabled}
          onClick={() =>
            edit(new DecisionEdit(adjust, row.statement, row.later ? "" : row.statement))
          }
        >
          {row.later ? copy.answer : copy.adjust}
        </Button>
      )}
      {withdraw && (
        <Button
          size="sm"
          variant="ghost"
          disabled={!controller.enabled}
          onClick={() => void controller.submit(withdraw)}
        >
          {row.later ? copy.leave : copy.withdraw}
        </Button>
      )}
    </div>
  );
}

function SourceText({ revision, controller }: { revision: string; controller: DecisionView }) {
  const source = useQuery(controller.source(revision));
  if (source.isError)
    return (
      <Button size="sm" variant="ghost" onClick={() => void source.refetch()}>
        {copy.retry}
      </Button>
    );
  return <div>{source.data ?? copy.loading}</div>;
}

function DecisionSource({ revision, controller }: { revision: string; controller: DecisionView }) {
  const [open, setOpen] = useState(false);
  return (
    <details className={styles.original} onToggle={(event) => setOpen(event.currentTarget.open)}>
      <summary>{copy.original}</summary>
      {open && <SourceText revision={revision} controller={controller} />}
    </details>
  );
}

function DecisionLine({ row, controller }: LineProps) {
  const [draft, setDraft] = useState<DecisionEdit | null>(null);
  return (
    <div className={styles.line}>
      <div className={styles.summary}>
        {row.person && <span className={styles.scope}>{row.person}</span>}
        <div className={row.later || row.question ? styles.topic : styles.text}>
          {row.question && (
            <details className={styles.original}>
              <summary>{copy.answeredTopic}</summary>
              {row.question}
            </details>
          )}
          {row.statement}
          {row.options && row.options.length > 0 && (
            <ul className={styles.options}>
              {row.options.map((option, index) => (
                <li key={index}>{option}</li>
              ))}
            </ul>
          )}
        </div>
        {row.scope?.kind === "chapter" && (
          <span className={styles.scope}>{copy.chapterScope(row.scope.title)}</span>
        )}
        {!draft && <DecisionActions row={row} controller={controller} edit={setDraft} />}
      </div>
      {row.mentioned && <span className={styles.state}>{copy.mentioned}</span>}
      {row.status !== "active" && <span className={styles.state}>{copy[row.status]}</span>}
      {draft && (
        <DecisionEditor row={row} controller={controller} draft={draft} change={setDraft} />
      )}
      {row.origin && (
        <DecisionSource key={row.origin} revision={row.origin} controller={controller} />
      )}
    </div>
  );
}

function DecisionStatus({ controller }: { controller: DecisionView }) {
  if (controller.failed)
    return (
      <div role="alert">
        {copy.failed}{" "}
        <Button variant="ghost" size="sm" onClick={() => void controller.refresh()}>
          {copy.retry}
        </Button>
      </div>
    );
  if (controller.loading) return <div>{copy.loading}</div>;
  return controller.notice ? <div role="status">{controller.notice}</div> : null;
}

function titleFor(rows: DecisionRow[], inMessage: boolean) {
  if (!inMessage) return copy.title;
  if (rows.every((row) => row.later && row.status === "active")) return copy.later;
  if (rows.some((row) => row.later)) return copy.feedback;
  return rows.every((r) => r.status === "active") ? copy.remembered(rows.length) : copy.feedback;
}

export function WorkDecisions({ controller, receipts, selection, label }: Props) {
  const rows = receipts ? controller.book.forMessage(receipts) : (selection ?? []);
  if (!rows.length && !controller.failed && !controller.notice && !controller.loading) return null;
  const title = label ?? titleFor(rows, !!receipts);
  return (
    <section className={styles.panel} aria-label={title}>
      <strong>{title}</strong>
      <DecisionStatus controller={controller} />
      {rows.map((row) => (
        <DecisionLine key={row.key} row={row} controller={controller} />
      ))}
    </section>
  );
}
