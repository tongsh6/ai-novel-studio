// Design: docs/design/ui/41-workbench-layout.md §2 (session navigation)
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { Archive, Plus } from "lucide-react";
import { displayName } from "../lib/authorVisible";
import { WORKBENCH } from "../lib/copy";
import type { SessionSearchHit, WorkSessionDto } from "../lib/sessions";
import styles from "./WorkspaceChat.module.css";

export interface WorkspaceSessionListProps {
  sessions: WorkSessionDto[];
  activeSessionId: string | null;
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

export function WorkspaceSessionList({
  sessions,
  activeSessionId,
  sessionSearch,
  searchHits,
  canCreateSession,
  creatingSession,
  onSessionSearch,
  onOpenSearchHit,
  onOpenSession,
  onCreateSession,
  onArchiveSession,
}: WorkspaceSessionListProps) {
  return (
    <div className={styles.sessionList}>
      <div className={styles.sessionTools}>
        <input
          className={styles.sessionSearch}
          value={sessionSearch}
          onChange={(event) => onSessionSearch(event.target.value)}
          placeholder={WORKBENCH.sessionSearchPlaceholder}
        />
        <button
          type="button"
          className={styles.sessionIconAction}
          aria-label={WORKBENCH.sessionCreate}
          title={WORKBENCH.sessionCreate}
          disabled={!canCreateSession || creatingSession}
          onClick={onCreateSession}
        >
          <Plus size={14} aria-hidden="true" />
        </button>
      </div>
      {sessionSearch.trim() !== "" && (
        <div className={styles.sessionHits}>
          <div className={styles.sessionHitsTitle}>{WORKBENCH.sessionSearchHitsTitle}</div>
          {searchHits.length === 0 ? (
            <div className={styles.sessionHitEmpty}>{WORKBENCH.sessionSearchEmpty}</div>
          ) : (
            searchHits.map((hit) => (
              <button
                key={`${hit.session_id}:${hit.turn_id}`}
                type="button"
                className={styles.sessionHit}
                onClick={() => onOpenSearchHit(hit)}
              >
                <span className={styles.sessionHitTitle}>
                  {hit.session_title?.trim() || WORKBENCH.sessionNewTitle}
                </span>
                <span className={styles.sessionHitSnippet}>{hit.snippet}</span>
              </button>
            ))
          )}
        </div>
      )}
      {sessions.slice(0, 5).map((session) => (
        <div key={session.id} className={styles.sessionItemShell}>
          <button
            type="button"
            className={
              session.id === activeSessionId ? styles.sessionItemActive : styles.sessionItem
            }
            onClick={() => onOpenSession(session)}
          >
            <span className={styles.sessionTitle}>{session.title}</span>
            <span className={styles.sessionStatus}>
              {displayName("session_status", session.status)}
            </span>
          </button>
          {session.status !== "ACTIVE" && session.status !== "ARCHIVED" && (
            <button
              type="button"
              className={styles.sessionIconAction}
              aria-label={WORKBENCH.sessionArchive}
              title={WORKBENCH.sessionArchive}
              onClick={() => onArchiveSession(session)}
            >
              <Archive size={14} aria-hidden="true" />
            </button>
          )}
        </div>
      ))}
    </div>
  );
}
