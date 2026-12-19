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

export function DecisionResults({
  controller,
  lookup,
  currentQuestions,
  empty = copy.noMatch,
  label,
}: Results & { empty?: string | null; label?: string; currentQuestions?: string[] }) {
  const [page, setPage] = useState(0);
  const view = useDecisionView(controller, lookup.page(page));
  const rows = view.book.entries(lookup).filter((item) => !currentQuestions?.includes(item.key));
  return (
    <>
      <WorkDecisions controller={view} selection={rows} label={label} />
      {empty && !rows.length && !view.loading && !view.failed && <span>{empty}</span>}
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

function DecisionSearch({ controller }: Source) {
  const [query, setQuery] = useState("");
  const needle = query.trim();
  const label = copy.find;
  return (
    <div className={styles.search}>
      <Input
        value={query}
        aria-label={label}
        placeholder={label}
        onChange={(e) => setQuery(e.target.value)}
      />
      <DecisionResults
        key={needle}
        controller={controller}
        lookup={DecisionLookup.search(needle)}
        empty={needle ? copy.noMatch : copy.empty}
        label={copy.title}
      />
    </div>
  );
}

export function DecisionShelf({
  controller,
  hasProposals,
  currentQuestions,
  focused,
  children,
}: {
  controller?: WorkDecisionsController;
  hasProposals: boolean;
  currentQuestions?: string[];
  focused: boolean;
  children: ReactNode;
}) {
  const [selected, setSelected] = useState("later");
  if (!controller || focused) return <>{children}</>;
  return (
    <>
      <Tabs value={selected} onValueChange={setSelected}>
        <TabsList className={styles.switcher}>
          <TabsTrigger value="later">{copy.later}</TabsTrigger>
          <TabsTrigger value="saved">{copy.title}</TabsTrigger>
        </TabsList>
        <TabsContent value="later">
          <DecisionResults
            controller={controller}
            lookup={DecisionLookup.later()}
            currentQuestions={currentQuestions}
            label={copy.later}
            empty={currentQuestions?.length ? copy.currentQuestion : copy.laterEmpty}
          />
        </TabsContent>
        <TabsContent value="saved">
          <DecisionSearch controller={controller} />
        </TabsContent>
      </Tabs>
      {hasProposals && (
        <details className={styles.related}>
          <summary>{copy.choices}</summary>
          {children}
        </details>
      )}
    </>
  );
}
