// Design: docs/design/ui/41-workbench-layout.md §4.1, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 41§3-main-workbench (ZOwOi)
import { useState } from "react";
import { BookOpen, ChevronDown, Download, FolderOpen, Pencil, Plus, Trash2 } from "lucide-react";
import type { ProviderHealth } from "../../lib/providerHealth";
import type { CreationTarget } from "../../lib/schemas";
import type { SessionSearchHit, WorkSessionDto } from "../../lib/sessions";
import type { WorkDto } from "../../lib/works";
import { COMMON, WORKBENCH } from "../../lib/copy";
import {
  Badge,
  Button,
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
  IconButton,
  StatusDot,
} from "../ui";
import { SessionPopover } from "./SessionPopover";
import styles from "./WorkbenchTopBar.module.css";

export interface WorkbenchTopBarProps {
  works: WorkDto[];
  activeWork: WorkDto | null;
  creationTarget: Pick<CreationTarget, "position_label" | "title"> | null;
  socketConnected: boolean;
  providerHealth: ProviderHealth | null;
  drawerOpen: boolean;
  pendingCount: number;
  exportBusy: boolean;
  sessionPopoverOpen: boolean;
  onSessionPopoverOpenChange: (open: boolean) => void;
  activeSession: WorkSessionDto | null;
  sessions: WorkSessionDto[];
  sessionSearch: string;
  searchHits: SessionSearchHit[];
  creatingSession: boolean;
  onSelectWork: (workId: string) => void;
  onRequestCreateWork: () => void;
  onRequestRenameWork: (work: WorkDto) => void;
  onRequestDiscardWork: (work: WorkDto) => void;
  onSessionSearch: (query: string) => void;
  onOpenSearchHit: (hit: SessionSearchHit) => void;
  onOpenSession: (session: WorkSessionDto) => void;
  onCreateSession: () => void;
  onArchiveSession: (session: WorkSessionDto) => void;
  onOpenReading: () => void;
  onExportBook: () => void;
  onOpenProviderSettings: () => void;
  onToggleDrawer: () => void;
}

export function WorkbenchTopBar({
  works,
  activeWork,
  creationTarget,
  socketConnected,
  providerHealth,
  drawerOpen,
  pendingCount,
  exportBusy,
  sessionPopoverOpen,
  onSessionPopoverOpenChange,
  activeSession,
  sessions,
  sessionSearch,
  searchHits,
  creatingSession,
  onSelectWork,
  onRequestCreateWork,
  onRequestRenameWork,
  onRequestDiscardWork,
  onSessionSearch,
  onOpenSearchHit,
  onOpenSession,
  onCreateSession,
  onArchiveSession,
  onOpenReading,
  onExportBook,
  onOpenProviderSettings,
  onToggleDrawer,
}: WorkbenchTopBarProps) {
  const [workMenuOpen, setWorkMenuOpen] = useState(false);

  return (
    <header className={styles.topBar}>
      <div className={styles.contextGroup}>
        <DropdownMenu open={workMenuOpen} onOpenChange={setWorkMenuOpen}>
          <DropdownMenuTrigger>
            <button
              type="button"
              className={styles.workSwitcher}
              title={WORKBENCH.workSwitcherTitle}
            >
              <span className={styles.workTitle}>{activeWork?.title ?? WORKBENCH.workLoading}</span>
              <ChevronDown size={14} aria-hidden="true" />
            </button>
          </DropdownMenuTrigger>
          <DropdownMenuContent align="start">
            {works.map((work) => (
              <div key={work.id} className={styles.workMenuRow}>
                <DropdownMenuItem
                  className={styles.workMenuItem}
                  active={work.id === activeWork?.id}
                  onSelect={() => onSelectWork(work.id)}
                >
                  <span className={styles.workMenuItemTitle}>{work.title}</span>
                </DropdownMenuItem>
                <IconButton
                  label={WORKBENCH.workRenameItem(work.title)}
                  onClick={() => {
                    setWorkMenuOpen(false);
                    onRequestRenameWork(work);
                  }}
                >
                  <Pencil size={13} aria-hidden="true" />
                </IconButton>
                <IconButton
                  label={WORKBENCH.workDiscardItem(work.title)}
                  tone="danger"
                  onClick={() => {
                    setWorkMenuOpen(false);
                    onRequestDiscardWork(work);
                  }}
                >
                  <Trash2 size={13} aria-hidden="true" />
                </IconButton>
              </div>
            ))}
            <DropdownMenuSeparator />
            <DropdownMenuItem tone="accent" onSelect={onRequestCreateWork}>
              <Plus size={14} aria-hidden="true" />
              <span>{WORKBENCH.workCreate}</span>
            </DropdownMenuItem>
          </DropdownMenuContent>
        </DropdownMenu>

        <span className={styles.slash} aria-hidden="true">
          /
        </span>
        {creationTarget ? (
          <div
            className={styles.coordinate}
            title={COMMON.positionedTitle(creationTarget.position_label, creationTarget.title)}
          >
            <span className={styles.coordinatePosition}>
              {WORKBENCH.creationTargetLabel(creationTarget.position_label)}
            </span>
            <span className={styles.coordinateTitle}>{creationTarget.title}</span>
          </div>
        ) : (
          <span className={styles.coordinate}>{COMMON.fullBookScope}</span>
        )}

        <SessionPopover
          open={sessionPopoverOpen}
          onOpenChange={onSessionPopoverOpenChange}
          activeSession={activeSession}
          sessions={sessions}
          sessionSearch={sessionSearch}
          searchHits={searchHits}
          canCreateSession={Boolean(activeWork)}
          creatingSession={creatingSession}
          onSessionSearch={onSessionSearch}
          onOpenSearchHit={onOpenSearchHit}
          onOpenSession={onOpenSession}
          onCreateSession={onCreateSession}
          onArchiveSession={onArchiveSession}
        />
      </div>

      <div className={styles.statusGroup}>
        <Button
          variant="ghost"
          size="md"
          leadingIcon={<BookOpen size={14} aria-hidden="true" />}
          title={WORKBENCH.topBarReadingModeTitle}
          onClick={onOpenReading}
        >
          {WORKBENCH.topBarReadingMode}
        </Button>

        <Button
          variant="ghost"
          size="md"
          disabled={!socketConnected || !activeWork || exportBusy}
          leadingIcon={<Download size={14} aria-hidden="true" />}
          title={WORKBENCH.topBarExportTitle}
          onClick={onExportBook}
        >
          {WORKBENCH.topBarExport}
        </Button>

        <span className={styles.toolbarDivider} aria-hidden="true" />

        {!socketConnected && (
          <span className={styles.syncStatus} role="status">
            <StatusDot tone="warn" />
            <span>{WORKBENCH.topBarConnecting}</span>
          </span>
        )}

        <Button
          variant="secondary"
          size="md"
          className={styles.modelButton}
          title={
            providerHealth?.connected
              ? WORKBENCH.topBarModelConnectedTitle
              : WORKBENCH.topBarModelDisconnectedTitle
          }
          onClick={onOpenProviderSettings}
        >
          <StatusDot tone={providerHealth?.connected ? "ok" : "muted"} />
          <span className={styles.modelLabel}>
            {providerHealth?.provider_display_name ?? WORKBENCH.topBarModelSettings}
            {providerHealth?.connected === false ? WORKBENCH.topBarModelDisconnectedSuffix : ""}
          </span>
        </Button>

        <Button
          variant="ghost"
          size="md"
          active={drawerOpen}
          aria-pressed={drawerOpen}
          leadingIcon={<FolderOpen size={14} aria-hidden="true" />}
          title={WORKBENCH.topBarArchiveTitle}
          onClick={onToggleDrawer}
        >
          <span>{WORKBENCH.topBarArchive}</span>
          {!drawerOpen && pendingCount > 0 && <Badge tone="tentative">{pendingCount}</Badge>}
        </Button>
      </div>
    </header>
  );
}
