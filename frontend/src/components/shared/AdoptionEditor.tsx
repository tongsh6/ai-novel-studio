// Design: docs/design/ui/42-card-system.md §4、§4.4 及实际材料依据, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
import { Check } from "lucide-react";
import { WORKBENCH } from "../../lib/copy";
import { validEdit, changeLabel, type RevisionItems } from "../../lib/candidateDecision";
import type { AdoptionEdit } from "../../lib/schemas";
import { Button, Textarea } from "../ui";
import styles from "./AdoptionEditor.module.css";

// 修改资格在编辑中途失效时，让作者仍能看到并复制自己的原稿。
export function AdoptionEditor({
  draft,
  items,
  onChange,
  onSave,
  onDiscuss,
  discussionBlock,
  actionInProgress,
  busy,
}: {
  draft: AdoptionEdit;
  items: RevisionItems | null;
  onChange: (value: AdoptionEdit | null) => void;
  onSave?: () => void;
  onDiscuss?: () => void;
  discussionBlock?: string | null;
  actionInProgress: boolean;
  busy: boolean;
}) {
  const submit = onSave ?? onDiscuss;
  const readOnly = !submit;
  return (
    <div className={styles.body}>
      {readOnly && <div className={styles.effect}>{WORKBENCH.adoptionUnsentEdit}</div>}
      {onDiscuss && (
        <div className={styles.effect}>{discussionBlock ?? WORKBENCH.adoptionDiscussEditHint}</div>
      )}
      {Array.isArray(draft) ? (
        draft.map((item, index) => {
          const original = items?.find((value) => value.item_id === item.item_id);
          const { label, caption, textOnly } = changeLabel(original, index);
          return (
            <div key={item.item_id} className={styles.revisionItem}>
              <span className={styles.revisionLabel}>{textOnly ? caption : label}</span>
              <span className={styles.revisionLabel}>{WORKBENCH.adoptionRevisionBefore}</span>
              <div className={styles.proseText}>{original?.before}</div>
              <Textarea
                value={item.body}
                readOnly={readOnly}
                onChange={(event) => {
                  const body = event.target.value;
                  onChange(
                    draft.map((value) =>
                      value.item_id === item.item_id ? { ...value, body } : value,
                    ),
                  );
                }}
                rows={5}
                aria-label={label}
              />
            </div>
          );
        })
      ) : (
        <Textarea
          value={draft}
          readOnly={readOnly}
          onChange={(event) => onChange(event.target.value)}
          rows={8}
          aria-label={WORKBENCH.adoptionEditAriaLabel}
        />
      )}
      <div className={styles.editActions}>
        <Button
          variant="secondary"
          size="sm"
          disabled={actionInProgress}
          onClick={() => onChange(null)}
        >
          {WORKBENCH.adoptionCancelEdit}
        </Button>
        {submit && (
          <Button
            variant="accent"
            size="sm"
            loading={busy}
            disabled={
              actionInProgress || Boolean(onDiscuss && discussionBlock) || !validEdit(draft, items)
            }
            leadingIcon={<Check size={14} aria-hidden="true" />}
            onClick={submit}
          >
            {onDiscuss ? WORKBENCH.adoptionDiscussEdit : WORKBENCH.adoptionSaveAndAccept}
          </Button>
        )}
      </div>
    </div>
  );
}
