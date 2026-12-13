// Design: docs/design/ui/42-card-system.md §4、§4.4 及实际材料依据, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 42§4-adoption-card-states (PZAVY)
import { useState } from "react";
import { ARCHIVE, WORKBENCH } from "../../lib/copy";
import { candidateBody, groupDecisions } from "../../lib/candidateDecision";
import type { AdoptionInboxEntry } from "../../lib/schemas";
import { AdoptionCards, type AdoptionCardCallbacks } from "./AdoptionCards";
import styles from "./AdoptionDecisionInbox.module.css";

// 版本增减时保持展开状态，避免打断同组正在进行的编辑。
function DecisionVersions({
  entries,
  ...props
}: { entries: AdoptionInboxEntry[] } & AdoptionCardCallbacks) {
  const single = entries.length === 1;
  const branches = new Map<string, number>();
  for (const { revision_source: source } of entries) {
    if (source) branches.set(source.artifact_ref, (branches.get(source.artifact_ref) ?? 0) + 1);
  }
  const alternateCount = Math.max(0, ...branches.values());
  const [expanded, setExpanded] = useState(false);
  return (
    <details
      className={single ? undefined : styles.decisionGroup}
      open={single || expanded}
      onToggle={(event) => setExpanded(event.currentTarget.open)}
    >
      <summary hidden={single}>
        {!single && (
          <>
            {ARCHIVE.decisionVersions(entries[0].title || WORKBENCH.adoptionDefaultType, entries.length)}
            <span className={styles.decisionExcerpt}>{ARCHIVE.decisionExcerpt(candidateBody(entries[0]))}</span>
            {alternateCount > 1 && <span className={styles.branchNote}>{WORKBENCH.branchCount(alternateCount)}</span>}
          </>
        )}
      </summary>
      <AdoptionCards entries={entries} {...props} />
    </details>
  );
}

// 只按服务端确认的修订关系分组，每份稿件保留独立的裁决入口。
export function AdoptionDecisionInbox({
  entries,
  ...props
}: { entries: AdoptionInboxEntry[] } & AdoptionCardCallbacks) {
  const { current, reference, deferred } = groupDecisions(entries);
  const groups = (byDecision: Map<string, AdoptionInboxEntry[]>) => {
    return [...byDecision.entries()].map(([key, family]) => (
      <DecisionVersions key={key} entries={family} {...props} />
    ));
  };

  return (
    <div className={styles.cardsStack}>
      {current.size ? groups(current) : <p className={styles.decisionEmpty}>{ARCHIVE.currentDecisionsEmpty}</p>}
      {deferred.size > 0 && (
        <details className={styles.decisionGroup}>
          <summary>{ARCHIVE.deferredCandidates([...deferred.values()].flat().length)}</summary>
          {groups(deferred)}
        </details>
      )}
      {reference.size > 0 && (
        <details className={styles.decisionGroup}>
          <summary>{ARCHIVE.referenceCandidates([...reference.values()].flat().length)}</summary>
          {groups(reference)}
        </details>
      )}
    </div>
  );
}
