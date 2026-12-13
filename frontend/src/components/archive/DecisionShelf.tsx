// Design: docs/design/07-workbench-ui-contract.md §2.5、§4.1，docs/design/ui/43-structure-panel.md §5.2，48-design-system-and-tokens.md §4
import { useState, type ReactNode } from "react";
import { useDecisionView, type WorkDecisionsController } from "../../hooks/useWorkDecisions";
import { DecisionLookup } from "../../lib/workDecisions";
import { WORK_DECISIONS as copy } from "../../lib/copy";
import { Button, Input, Tabs, TabsContent, TabsList, TabsTrigger } from "../ui";
import { WorkDecisions } from "../shared/WorkDecisions";
import styles from "./DecisionShelf.module.css";

type Source = { controller: WorkDecisionsController };
type Results = Source & { lookup: DecisionLookup };

function DecisionResults({
  controller,
  lookup,
  empty = copy.noMatch,
  label,
}: Results & { empty?: string; label?: string }) {
  const [page, setPage] = useState(0);
  const view = useDecisionView(controller, lookup.page(page));
  const rows = view.book.entries(lookup);
  return (
    <>
      <WorkDecisions controller={view} selection={rows} label={label} />
      {!rows.length && !view.loading && !view.failed && <span>{empty}</span>}
      {(page > 0 || view.more) && (
        <div className={styles.pages}>
          <Button variant="ghost" size="sm" disabled={!page} onClick={() => setPage(page - 1)}>
            {copy.previous}
          </Button>
          <Button variant="ghost" size="sm" disabled={!view.more} onClick={() => setPage(page + 1)}>
            {copy.next}
          </Button>
        </div>
      )}
    </>
  );
}

export function RelatedDecisions({ controller, lookup }: Results) {
  const [open, setOpen] = useState(false);
  return (
    <details className={styles.related} onToggle={(event) => setOpen(event.currentTarget.open)}>
      <summary>{copy.related}</summary>
      {open && <DecisionResults controller={controller} lookup={lookup} />}
    </details>
  );
}

export function DecisionSearch({ controller, byName = false }: Source & { byName?: boolean }) {
  const [query, setQuery] = useState("");
  const needle = query.trim();
  const label = byName ? copy.byName : copy.find;
  return (
    <div className={styles.search}>
      <Input
        value={query}
        aria-label={label}
        placeholder={label}
        onChange={(e) => setQuery(e.target.value)}
      />
      {(!byName || needle) && (
        <DecisionResults
          key={needle}
          controller={controller}
          lookup={DecisionLookup.search(needle)}
          empty={needle ? copy.noMatch : copy.empty}
          label={byName ? copy.mentions(needle) : copy.title}
        />
      )}
    </div>
  );
}

export function DecisionShelf({
  controller,
  hasProposals,
  children,
}: {
  controller?: WorkDecisionsController;
  hasProposals: boolean;
  children: ReactNode;
}) {
  const [selected, setSelected] = useState(hasProposals ? "proposals" : "saved");
  if (!controller) return <>{children}</>;
  return (
    <Tabs value={selected} onValueChange={setSelected}>
      <TabsList className={styles.switcher}>
        <TabsTrigger value="proposals">{copy.choices}</TabsTrigger>
        <TabsTrigger value="saved">{copy.title}</TabsTrigger>
      </TabsList>
      <TabsContent value="proposals">{children}</TabsContent>
      <TabsContent value="saved">
        <DecisionSearch controller={controller} />
      </TabsContent>
    </Tabs>
  );
}
