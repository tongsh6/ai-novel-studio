// Design: docs/design/ui/44-reading-mode.md §3, 48-design-system-and-tokens.md §5
// Prototype: novel-studio.pen → 44§3-reading-mode-stale (hEGz0)
import { useEffect, useMemo, useRef, useState } from "react";
import { useQuery } from "@tanstack/react-query";
import { ArrowLeft, Download } from "lucide-react";
import { readingContentQuery, workTocQuery } from "../../lib/readingProjectionQuery";
import { worksQuery } from "../../lib/works";
import { useAppStore } from "../../lib/store";
import {
  formatWordCount,
  normalizeReadingToc,
  readingWorkTitle,
} from "../../lib/readingProjection";
import { READING, PEOPLE } from "../../lib/copy";
import { useBookExport } from "../../hooks/useBookExport";
import { ExportBookDialog } from "../shared/ExportBookDialog";
import { Banner, Button } from "../ui";
import { ReadingTocSidebar } from "./ReadingTocSidebar";
import { ReadingCanvas } from "./ReadingCanvas";
import styles from "./ReadingScreen.module.css";

export function ReadingScreen() {
  const { setMode, workId, readingChapterId, readingLocation, connection } = useAppStore();
  const channel = connection?.workId === workId ? connection.channel : null;
  const works = useQuery(worksQuery()).data;
  const title = works?.find((work) => work.id === workId)?.title ?? null;
  const tocQuery = useQuery(workTocQuery(channel, workId));
  const toc = tocQuery.data ?? null;
  const tocView = normalizeReadingToc(toc);
  const chapters = tocView?.chapters ?? [];
  const chapterIds = tocView?.chapters.map((chapter) => chapter.id) ?? null;
  const contentQuery = useQuery(readingContentQuery(channel, workId, chapterIds));
  const chaptersContent = contentQuery.data ?? {};
  const selectedBody = readingLocation ? chaptersContent[readingLocation.chapter] : undefined;
  const position = useMemo(
    () => readingLocation?.resolve(selectedBody),
    [readingLocation, selectedBody],
  );
  const matchRef = useRef<HTMLElement>(null);
  const failed = tocQuery.isError || contentQuery.isError;
  const fetching = tocQuery.isFetching || contentQuery.isFetching;
  const projectionStatus = failed
    ? "FAILED"
    : fetching
      ? "REBUILDING"
      : !channel || tocQuery.isStale || contentQuery.isStale
        ? "STALE"
        : toc && contentQuery.data
          ? "FRESH"
          : null;

  const [selectedChapterId, setActiveChapterId] = useState<string | null>(readingChapterId);
  const initialChapter = useRef(readingChapterId);
  const [isManualScrolling, setIsManualScrolling] = useState(false);
  const contentAreaRef = useRef<HTMLDivElement>(null);

  const exportState = useBookExport(channel, workId);

  const totalWordCount = tocView?.totalWordCount ?? 0;
  const activeChapterId =
    chapters.find((chapter) => chapter.id === selectedChapterId)?.id ?? chapters[0]?.id ?? null;
  // Only a successfully read projection can establish that a work is empty.
  const hasContent = Boolean(tocView && contentQuery.data) && chapters.length > 0 && !failed;
  const contentLoading = fetching && (!tocView || !contentQuery.data);
  const unavailable =
    failed ||
    !tocView ||
    !contentQuery.data ||
    (chapters.length === 0 && (!channel || tocQuery.isStale || contentQuery.isStale));
  const empty = !unavailable && chapters.length === 0;

  useEffect(() => {
    const onKeyDown = (event: KeyboardEvent) => {
      if (exportState.open) return;
      if (
        event.key === "Escape" ||
        ((event.metaKey || event.ctrlKey) && event.shiftKey && event.key.toLowerCase() === "r")
      ) {
        event.preventDefault();
        setMode("workbench");
      }
    };
    window.addEventListener("keydown", onKeyDown);
    return () => window.removeEventListener("keydown", onKeyDown);
  }, [exportState.open, setMode]);

  useEffect(() => {
    if (!hasContent || !initialChapter.current) return;
    const element = document.getElementById(`chapter-${initialChapter.current}`);
    if (matchRef.current) matchRef.current.scrollIntoView({ block: "center" });
    else if (element) element.scrollIntoView({ block: "start" });
    initialChapter.current = null;
  }, [hasContent]);

  const handleChapterClick = (chapterId: string) => {
    setActiveChapterId(chapterId);
    const element = document.getElementById(`chapter-${chapterId}`);
    if (element && contentAreaRef.current) {
      setIsManualScrolling(true);
      element.scrollIntoView({ behavior: "smooth", block: "start" });
      setTimeout(() => {
        setIsManualScrolling(false);
      }, 800);
    }
  };

  const handleScroll = () => {
    if (isManualScrolling) return;
    const container = contentAreaRef.current;
    if (!container) return;

    const containerTop = container.getBoundingClientRect().top;
    let foundActiveId = activeChapterId;

    for (const ch of chapters) {
      const element = document.getElementById(`chapter-${ch.id}`);
      if (element) {
        const rect = element.getBoundingClientRect();
        if (rect.bottom > containerTop + 100) {
          foundActiveId = ch.id;
          break;
        }
      }
    }

    if (foundActiveId && foundActiveId !== activeChapterId) {
      setActiveChapterId(foundActiveId);
    }
  };

  const handleRefresh = () => {
    void tocQuery.refetch();
    if (chapterIds) void contentQuery.refetch();
  };

  return (
    <div className={styles.screen}>
      {readingLocation && !position && projectionStatus === "FRESH" && (
        <Banner fullWidth tone="warning">
          {PEOPLE.textChanged}
        </Banner>
      )}
      {projectionStatus === "STALE" && (
        <Banner
          fullWidth
          tone="warning"
          title={READING.projectionStale}
          action={
            <Button variant="secondary" size="sm" onClick={handleRefresh}>
              {READING.refreshProjection}
            </Button>
          }
        >
          {READING.projectionStaleDescription}
        </Banner>
      )}
      {projectionStatus === "REBUILDING" && (
        <Banner fullWidth tone="info" title={READING.projectionRebuilding}>
          {READING.projectionRebuildingDescription}
        </Banner>
      )}
      {projectionStatus === "FAILED" && (
        <Banner
          fullWidth
          tone="danger"
          title={READING.projectionFailed}
          action={
            <Button variant="secondary" size="sm" onClick={handleRefresh}>
              {READING.retryProjection}
            </Button>
          }
        >
          {READING.projectionFailedDescription}
        </Banner>
      )}

      <header className={styles.topBar}>
        <div className={styles.contextGroup}>
          <Button
            variant="secondary"
            size="md"
            leadingIcon={<ArrowLeft size={14} aria-hidden="true" />}
            onClick={() => setMode("workbench")}
            title={READING.backToWorkbenchTitle}
          >
            {READING.backToWorkbench}
          </Button>
          <span className={styles.divider} aria-hidden="true">
            /
          </span>
          <span className={styles.titleText}>{readingWorkTitle(title)}</span>
          {hasContent && totalWordCount > 0 && (
            <>
              <span className={styles.divider} aria-hidden="true">
                /
              </span>
              <span className={styles.metaText}>
                {READING.totalWordsLabel} {formatWordCount(totalWordCount)}
              </span>
            </>
          )}
        </div>

        <div className={styles.actionsGroup}>
          <Button
            variant="secondary"
            size="md"
            leadingIcon={<Download size={14} aria-hidden="true" />}
            onClick={() => void exportState.startExport()}
            disabled={!hasContent || exportState.open}
            title={READING.exportLabel}
          >
            {exportState.open ? READING.exportInProgress : READING.exportButtonShort}
          </Button>
        </div>
      </header>

      <div className={styles.mainArea}>
        <ReadingTocSidebar
          tocView={tocView}
          activeChapterId={activeChapterId}
          contentLoading={contentLoading}
          unavailable={unavailable}
          empty={empty}
          onSelectChapter={handleChapterClick}
        />
        <ReadingCanvas
          highlight={
            readingLocation && position
              ? { chapter: readingLocation.chapter, position, ref: matchRef }
              : undefined
          }
          containerRef={contentAreaRef}
          onScroll={handleScroll}
          chapters={chapters}
          chaptersContent={chaptersContent}
          contentLoading={contentLoading}
          unavailable={unavailable}
          empty={empty}
        />
      </div>

      <ExportBookDialog state={exportState} />
    </div>
  );
}
