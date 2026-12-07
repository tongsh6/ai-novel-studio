// Design: docs/design/ui/48-design-system-and-tokens.md §4–§5
import { COMMON, WORKBENCH } from "../../lib/copy";
import { isImeComposing } from "../../lib/ime";
import type { WorkDto } from "../../lib/works";
import {
  Button,
  Dialog,
  DialogBody,
  DialogDescription,
  DialogFooter,
  DialogHeader,
  Field,
  Input,
} from "../ui";

export interface WorkManageDialogsProps {
  mode: "create" | "rename" | null;
  titleInput: string;
  onTitleChange: (value: string) => void;
  onCloseEdit: () => void;
  onSubmitEdit: () => void;
  confirmDiscardWork: WorkDto | null;
  onCloseDiscard: () => void;
  onConfirmDiscard: (work: WorkDto) => void;
}

export function WorkManageDialogs({
  mode,
  titleInput,
  onTitleChange,
  onCloseEdit,
  onSubmitEdit,
  confirmDiscardWork,
  onCloseDiscard,
  onConfirmDiscard,
}: WorkManageDialogsProps) {
  return (
    <>
      <Dialog open={mode !== null} onOpenChange={(open) => !open && onCloseEdit()} size="sm">
        <DialogHeader title={mode === "create" ? WORKBENCH.workCreate : WORKBENCH.workRename} />
        <DialogBody>
          <Field label={WORKBENCH.workTitleLabel} htmlFor="work-title-input">
            <Input
              id="work-title-input"
              value={titleInput}
              onChange={(event) => onTitleChange(event.target.value)}
              onKeyDown={(event) => {
                if (event.key === "Enter" && !isImeComposing(event) && titleInput.trim() !== "") {
                  event.preventDefault();
                  onSubmitEdit();
                }
              }}
              placeholder={WORKBENCH.workTitlePlaceholder}
              autoFocus
            />
          </Field>
        </DialogBody>
        <DialogFooter>
          <Button variant="secondary" size="md" onClick={onCloseEdit}>
            {COMMON.cancel}
          </Button>
          <Button
            variant="primary"
            size="md"
            disabled={titleInput.trim() === ""}
            onClick={onSubmitEdit}
          >
            {COMMON.confirm}
          </Button>
        </DialogFooter>
      </Dialog>

      <Dialog
        open={confirmDiscardWork !== null}
        onOpenChange={(open) => !open && onCloseDiscard()}
        size="sm"
      >
        <DialogHeader title={WORKBENCH.workDiscardTitle} />
        <DialogBody>
          <DialogDescription>
            {confirmDiscardWork ? WORKBENCH.workDiscardDesc(confirmDiscardWork.title) : ""}
          </DialogDescription>
        </DialogBody>
        <DialogFooter>
          <Button variant="secondary" size="md" onClick={onCloseDiscard}>
            {COMMON.cancel}
          </Button>
          <Button
            variant="dangerSolid"
            size="md"
            onClick={() => confirmDiscardWork && onConfirmDiscard(confirmDiscardWork)}
          >
            {WORKBENCH.workDiscardConfirm}
          </Button>
        </DialogFooter>
      </Dialog>
    </>
  );
}
