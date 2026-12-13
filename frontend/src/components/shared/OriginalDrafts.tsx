// Design: docs/design/ui/42-card-system.md §4、§4.4 及实际材料依据, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 42§4-adoption-card-states (PZAVY)
import { useState } from "react";
import type { OriginalOffer } from "../../lib/authorDecision";
import { originalText } from "../../lib/candidateDecision";
import { WORKBENCH, ARCHIVE } from "../../lib/copy";
import { Button, Dialog, DialogBody, DialogDescription, DialogFooter, DialogHeader } from "../ui";
import styles from "./OriginalDrafts.module.css";

export function OriginalDraftsNotice({ offers }: { offers: OriginalOffer[] }) {
  if (offers.length > 1) return WORKBENCH.originalsAfterAdoption(offers.length);
  const { original } = offers[0];
  return WORKBENCH.originalAfterAdoption(
    original.title || WORKBENCH.adoptionDefaultType,
    ARCHIVE.decisionExcerpt(originalText(original)),
  );
}

export function OriginalDraftsAction({ offers, onClose }: {
  offers: OriginalOffer[];
  onClose: (selection: OriginalOffer[]) => void;
}) {
  const [selected, setSelected] = useState<string[] | null>(null);
  if (offers.length === 1) {
    return <Button size="sm" onClick={() => onClose(offers)}>{WORKBENCH.closeOriginal}</Button>;
  }
  const chosen = offers.filter(({ action }) => selected?.includes(action.action_id));
  return (
    <>
      <Button size="sm" onClick={() => setSelected([])}>{WORKBENCH.reviewOriginals(offers.length)}</Button>
      <Dialog open={selected !== null} onOpenChange={() => setSelected(null)} size="md" ariaLabel={WORKBENCH.originalSelection}>
        <DialogHeader title={WORKBENCH.originalSelection} />
        <DialogBody>
          <DialogDescription>{WORKBENCH.originalSelectionHint}</DialogDescription>
          {offers.map(({ original, action }) => {
            const id = action.action_id;
            return (
              <label key={id} className={styles.originalChoice}>
                <input
                  type="checkbox"
                  checked={selected?.includes(id) ?? false}
                  onChange={(event) => setSelected(event.target.checked
                    ? [...(selected ?? []), id] : (selected ?? []).filter((item) => item !== id))}
                />
                <span>
                  <strong>{original.title || WORKBENCH.adoptionDefaultType}</strong>
                  <time className={styles.originalDate} dateTime={original.source_delivered_at}>
                    {WORKBENCH.adoptionDeliveredAt(original.source_delivered_at)}
                  </time>
                  <span className={styles.originalText}>{originalText(original)}</span>
                </span>
              </label>
            );
          })}
        </DialogBody>
        <DialogFooter>
          <Button onClick={() => setSelected(null)}>{WORKBENCH.keepOriginals}</Button>
          <Button variant="primary" disabled={!chosen.length} onClick={() => onClose(chosen)}>
            {WORKBENCH.confirmOriginals(chosen.length)}
          </Button>
        </DialogFooter>
      </Dialog>
    </>
  );
}
