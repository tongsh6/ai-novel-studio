// Design: docs/design/ui/41-workbench-layout.md §4.1, 48-design-system-and-tokens.md §4–§5
// Prototype: novel-studio.pen → 41§3-workbench-default (WBd01)
import { useEffect, useRef } from "react";
import { Archive, ChevronDown, Plus } from "lucide-react";
import { displayName } from "../../lib/authorVisible";
import { WORKBENCH } from "../../lib/copy";
import type { SessionSearchHit, WorkSessionDto } from "../../lib/sessions";
import { IconButton, Input } from "../ui";
import styles from "./SessionPopover.module.css";

export interface SessionPopoverProps {
  open: boolean;
  onOpenChange: (open: boolean) => void;
  activeSession: WorkSessionDto | null;
  sessions: WorkSessionDto[];
  sessionSearch: string;
  searchHits: SessionSearchHit[];
  canCreateSession: boolean;
  creatingSession: boolean;
  onSessionSearch: (query: string) => void;
  onOpenSearchHit: (hit: SessionSearchHit) => void;
  onOpenSession: (session: WorkSessionDto) => void;
  onCreateSession: () => void;
  onArchiveSession: (session: WorkSessionDto) => void;
}

export function SessionPopover({
  open,
  onOpenChange,
  activeSession,
  sessions,
  sessionSearch,
  searchHits,
  canCreateSession,
  creatingSession,
  onSessionSearch,
  onOpenSearchHit,
  onOpenSession,
  onCreateSession,
  onArchiveSession,
}: SessionPopoverProps) {
  const wrapRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    if (!open) return;
    const onMouseDown = (event: MouseEvent) => {
      if (wrapRef.current && !wrapRef.current.contains(event.target as Node)) {
        onOpenChange(false);
      }
    };
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") onOpenChange(false);
    };
    document.addEventListener("mousedown", onMouseDown);
    window.addEventListener("keydown", onKeyDown);
    return () => {
      document.removeEventListener("mousedown", onMouseDown);
      window.removeEventListener("keydown", onKeyDown);
    };
  }, [open, onOpenChange]);

  return (
    <div className={styles.wrap} ref={wrapRef}>
      <button
        type="button"
        className={styles.trigger}
        aria-expanded={open}
        aria-haspopup="dialog"
        title={WORKBENCH.topBarSessionTitle}
        onClick={() => onOpenChange(!open)}
      >
        <span className={styles.triggerText}>
          {activeSession?.title ?? WORKBENCH.topBarSessionFallback}
        </span>
        <ChevronDown size={13} aria-hidden="true" />
      </button>

      {open && (
        <div className={styles.popover} role="dialog" aria-label={WORKBENCH.topBarSessionFallback}>
          <div className={styles.list}>
            <div className={styles.tools}>
              <Input
                compact
                value={sessionSearch}
                onChange={(event) => onSessionSearch(event.target.value)}
                placeholder={WORKBENCH.sessionSearchPlaceholder}
              />
              <IconButton
                label={WORKBENCH.sessionCreate}
                tone="subtle"
                size="md"
                disabled={!canCreateSession || creatingSession}
                onClick={onCreateSession}
              >
                <Plus size={14} aria-hidden="true" />
              </IconButton>
            </div>

            {sessionSearch.trim() !== "" && (
              <div className={styles.hits}>
                <div className={styles.hitsTitle}>{WORKBENCH.sessionSearchHitsTitle}</div>
                {searchHits.length === 0 ? (
                  <div className={styles.hitEmpty}>{WORKBENCH.sessionSearchEmpty}</div>
                ) : (
                  searchHits.map((hit) => (
                    <button
                      key={`${hit.session_id}:${hit.turn_id}`}
                      type="button"
                      className={styles.hit}
                      onClick={() => onOpenSearchHit(hit)}
                    >
                      <span className={styles.hitTitle}>
                        {hit.session_title?.trim() || WORKBENCH.sessionNewTitle}
                      </span>
                      <span className={styles.hitSnippet}>{hit.snippet}</span>
                    </button>
                  ))
                )}
              </div>
            )}

            {sessions.slice(0, 5).map((session) => (
              <div key={session.id} className={styles.itemShell}>
                <button
                  type="button"
                  className={styles.item}
                  data-active={session.id === activeSession?.id ? "true" : undefined}
                  onClick={() => onOpenSession(session)}
                >
                  <span className={styles.itemTitle}>{session.title}</span>
                  <span className={styles.itemStatus}>
                    {displayName("session_status", session.status)}
                  </span>
                </button>
                {session.status !== "ACTIVE" && session.status !== "ARCHIVED" && (
                  <IconButton
                    label={WORKBENCH.sessionArchive}
                    onClick={() => onArchiveSession(session)}
                  >
                    <Archive size={14} aria-hidden="true" />
                  </IconButton>
                )}
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
