// Design: docs/design/ui/48-design-system-and-tokens.md §4–§5
import { X } from "lucide-react";
import type { BookExportState } from "../../hooks/useBookExport";
import { READING } from "../../lib/copy";
import { Button, Dialog, DialogBody, DialogFooter, DialogHeader, IconButton } from "../ui";
import styles from "./ExportBookDialog.module.css";

export function ExportBookDialog({ state }: { state: BookExportState }) {
  const { open, progress, step, result, error, inProgress, closeDialog, handleOpenChange } = state;

  const title = error
    ? READING.exportErrorTitle
    : result
      ? READING.exportSuccessTitle
      : READING.exportDialogTitle;

  const message = error
    ? `${READING.exportFailurePrefix}${error}`
    : result
      ? READING.exportSuccessSummary(result.work_title, result.chapter_count, result.path)
      : step || READING.exportInProgress;

  return (
    <Dialog open={open} onOpenChange={handleOpenChange} size="sm">
      <DialogHeader
        title={title}
        trailing={
          !inProgress ? (
            <IconButton label={READING.exportCloseLabel} onClick={closeDialog}>
              <X size={15} aria-hidden="true" />
            </IconButton>
          ) : null
        }
      />
      <DialogBody>
        <p className={error ? `${styles.description} ${styles.error}` : styles.description}>
          {message}
        </p>
        {inProgress && (
          <div className={styles.progressWrap}>
            <progress
              className={styles.progressBar}
              max={100}
              value={Math.max(0, Math.min(100, progress))}
              aria-label={READING.exportProgressLabel}
            />
            <div className={styles.progressMeta}>
              {READING.exportProgressLabel} {progress}%
            </div>
          </div>
        )}
      </DialogBody>
      <DialogFooter>
        <Button variant="primary" size="md" onClick={closeDialog} disabled={inProgress}>
          {READING.exportCloseLabel}
        </Button>
      </DialogFooter>
    </Dialog>
  );
}
