// Design: docs/design/ui/43-structure-panel.md §4.1，48-design-system-and-tokens.md §4
import { useId } from "react";
import { ImagePlus } from "lucide-react";
import type { ProfileEditor } from "../../hooks/useProfileEditor";
import { PROFILE as copy, COMMON, profileValue } from "../../lib/copy";
import type { ProfileDraft, ProfileField } from "../../lib/workProfile";
import type { WorkProfile } from "../../lib/schemas";
import {
  Button,
  Dialog,
  DialogBody,
  DialogFooter,
  DialogHeader,
  Field,
  Input,
  Textarea,
} from "../ui";
import styles from "./ProfileDialog.module.css";

type InputProps = { draft: ProfileDraft; editor: ProfileEditor };
function CoverPicker({ draft, editor }: InputProps) {
  return (
    <div className={styles.picker}>
      {draft.cover ? (
        <img src={draft.cover} alt={copy.cover} />
      ) : (
        <span className={styles.placeholder}>
          <ImagePlus size={22} />
        </span>
      )}
      <div>
        <div className={styles.buttons}>
          <Button size="sm" disabled={editor.busy} onClick={() => void editor.choose(draft)}>
            {draft.cover ? copy.replaceCover : copy.chooseCover}
          </Button>
          {draft.cover && (
            <Button
              variant="ghost"
              size="sm"
              disabled={editor.busy}
              onClick={() => editor.change(draft.withCover(null))}
            >
              {copy.removeCover}
            </Button>
          )}
        </div>
        <div className={styles.hint}>{copy.imageHint}</div>
      </div>
    </div>
  );
}

function EditorField({ draft, editor, field }: { field: ProfileField } & InputProps) {
  const id = useId();
  const value = draft.value(field.key);
  const error = field.error(value);
  const props = { id, value, placeholder: field.hint, disabled: editor.busy, invalid: !!error };
  const change = (text: string) => editor.change(draft.write(field.key, text));
  return (
    <Field
      className={field.multiline ? styles.wide : undefined}
      label={field.label}
      htmlFor={id}
      error={error}
    >
      {field.multiline ? (
        <Textarea {...props} rows={3} onChange={(e) => change(e.target.value)} />
      ) : (
        <Input
          {...props}
          inputMode={field.quantity ? "numeric" : "text"}
          onChange={(e) => change(e.target.value)}
        />
      )}
    </Field>
  );
}

type Props = InputProps & { ready: boolean; book: WorkProfile; cover: string | null };

function Review({ draft, editor, book, cover, ready }: Props) {
  const changed = draft.fields();
  return (
    <div className={styles.review} role="alert">
      <strong>{copy.conflict}</strong>
      {draft.section.fields
        .filter((f) => f.key in changed)
        .map((field) => (
          <div key={field.key}>
            {copy.latest} · {field.label}{" "}
            {profileValue(field.key, field.read(book)) ?? copy.missing}
          </div>
        ))}
      {"cover" in changed &&
        (cover ? (
          <img src={cover} alt={copy.latest} />
        ) : (
          <div>
            {copy.cover} · {copy.missing}
          </div>
        ))}
      <Button size="sm" disabled={!ready} onClick={() => editor.change(draft.review(book, cover))}>
        {copy.recheck}
      </Button>
    </div>
  );
}

function Feedback({ stale, error }: { stale: boolean; error: string }) {
  if (stale || !error) return null;
  return (
    <div role="alert" className={styles.error}>
      {error}
    </div>
  );
}

export function ProfileDialog(props: Props) {
  const { editor, draft, book, ready } = props;
  const close = () => editor.change(null);
  const stale = draft.stale(book);
  const canSave = ready && !stale && draft.valid && draft.changed;
  return (
    <Dialog
      size="md"
      open
      onOpenChange={(open) => {
        if (!open && !editor.busy) close();
      }}
    >
      <DialogHeader title={draft.section.edit} />
      <DialogBody>
        {draft.section.withCover && <CoverPicker draft={draft} editor={editor} />}
        <div className={styles.fields}>
          {draft.section.fields.map((field) => (
            <EditorField key={field.key} field={field} draft={draft} editor={editor} />
          ))}
        </div>
        {draft.section.fields.some((f) => f.quantity) && (
          <div className={styles.hint}>{copy.free}</div>
        )}
        {stale && <Review {...props} />}
      </DialogBody>
      <DialogFooter status={<Feedback stale={stale} error={editor.error} />}>
        <Button onClick={close} disabled={editor.busy}>
          {COMMON.cancel}
        </Button>
        <Button
          disabled={!canSave}
          loading={editor.busy}
          variant="primary"
          onClick={() => void editor.save()}
        >
          {COMMON.save}
        </Button>
      </DialogFooter>
    </Dialog>
  );
}
