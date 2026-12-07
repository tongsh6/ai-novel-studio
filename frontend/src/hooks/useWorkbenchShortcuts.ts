import { useEffect } from "react";
import { useAppStore } from "../lib/store";

export interface WorkbenchShortcutHandlers {
  onOpenSettings: () => void;
  onToggleArchive: () => void;
  onOpenReading: () => void;
  onCreateSession: () => void;
  onExportBook: () => void;
}

/**
 * Registers desktop keyboard shortcuts (macOS Cmd / Win-Linux Ctrl)
 * active while the user is in the Workbench mode.
 */
export function useWorkbenchShortcuts({
  onOpenSettings,
  onToggleArchive,
  onOpenReading,
  onCreateSession,
  onExportBook,
}: WorkbenchShortcutHandlers) {
  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (useAppStore.getState().mode !== "workbench") return;
      const mod = event.metaKey || event.ctrlKey;
      if (!mod) return;
      const key = event.key.toLowerCase();
      if (key === ",") {
        event.preventDefault();
        onOpenSettings();
      } else if (key === "\\") {
        event.preventDefault();
        onToggleArchive();
      } else if (event.shiftKey && key === "r") {
        event.preventDefault();
        onOpenReading();
      } else if (!event.shiftKey && key === "n") {
        event.preventDefault();
        onCreateSession();
      } else if (!event.shiftKey && key === "e") {
        const tag = (event.target as HTMLElement | null)?.tagName;
        if (tag !== "INPUT" && tag !== "TEXTAREA") {
          event.preventDefault();
          onExportBook();
        }
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [onOpenSettings, onToggleArchive, onOpenReading, onCreateSession, onExportBook]);
}
