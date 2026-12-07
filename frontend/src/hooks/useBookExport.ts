import { useCallback, useState } from "react";
import type { Channel } from "phoenix";
import { exportBook, pickExportDirectory } from "../lib/export";
import type { ExportProgress, ExportResult } from "../lib/socket";

export interface BookExportState {
  open: boolean;
  progress: number;
  step: string;
  result: ExportResult | null;
  error: string | null;
  inProgress: boolean;
  startExport: () => Promise<void>;
  closeDialog: () => void;
  handleOpenChange: (nextOpen: boolean) => void;
}

/**
 * Shared full-book export controller used by both Workbench and Reading Mode
 * so authors receive identical directory selection, progress and outcome feedback.
 */
export function useBookExport(channel: Channel | null, workId: string | null): BookExportState {
  const [open, setOpen] = useState(false);
  const [progress, setProgress] = useState(0);
  const [step, setStep] = useState("");
  const [result, setResult] = useState<ExportResult | null>(null);
  const [error, setError] = useState<string | null>(null);

  const inProgress = open && !result && !error;

  const reset = useCallback(() => {
    setProgress(0);
    setStep("");
    setResult(null);
    setError(null);
  }, []);

  const closeDialog = useCallback(() => {
    setOpen(false);
    reset();
  }, [reset]);

  const handleOpenChange = useCallback(
    (nextOpen: boolean) => {
      // Do not dismiss while export is actively writing files.
      if (!nextOpen && !result && !error) return;
      setOpen(nextOpen);
      if (!nextOpen) reset();
    },
    [result, error, reset],
  );

  const startExport = useCallback(async () => {
    if (!channel || !workId || open) return;

    reset();
    const exportDir = await pickExportDirectory();
    if (exportDir === null) return;

    setOpen(true);
    try {
      const res = await exportBook(channel, workId, {
        exportDir,
        onProgress: (p: ExportProgress) => {
          setProgress(p.progress);
          setStep(p.step);
        },
      });
      setResult(res);
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err));
    }
  }, [channel, workId, open, reset]);

  return {
    open,
    progress,
    step,
    result,
    error,
    inProgress,
    startExport,
    closeDialog,
    handleOpenChange,
  };
}
