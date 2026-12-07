// Design: docs/design/ui/44-reading-mode.md §3
// Prototype: novel-studio.pen → 44§3-reading-mode-stale (hEGz0)
import { useState, useRef, useEffect } from "react";
import { useQuery } from "@tanstack/react-query";
import { ArrowLeft, Download } from "lucide-react";
import { readingContentQuery, workTocQuery } from "../lib/readingProjectionQuery";
import { worksQuery } from "../lib/works";
import * as Dialog from "@radix-ui/react-dialog";
import { useAppStore } from "../lib/store";
import type { ExportResult, ExportProgress } from "../lib/socket";
import { exportBook, pickExportDirectory } from "../lib/export";
import {
  formatWordCount,
  normalizeChapterContentTitle,
  normalizeReadingToc,
  readingWorkTitle,
} from "../lib/readingProjection";
import { READING } from "../lib/copy";
import styles from "./ReadingMode.module.css";

export function ReadingMode() {
  const { setMode, workId, readingChapterId, connection } = useAppStore();
  const channel = connection?.workId === workId ? connection.channel : null;
  const works = useQuery(worksQuery()).data;
  const title = works?.find((work) => work.id === workId)?.title ?? null;
  const tocQuery = useQuery(workTocQuery(channel, workId));
  const toc = tocQuery.data ?? null;
  const chapterIds = toc
    ? toc.volumes.flatMap((volume) => volume.chapters.map((chapter) => chapter.id))
    : null;
  const contentQuery = useQuery(readingContentQuery(channel, workId, chapterIds));
  const chaptersContent = contentQuery.data ?? {};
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

  const [exportDialogOpen, setExportDialogOpen] = useState(false);
  const [exportProgress, setExportProgress] = useState<number>(0);
  const [exportStep, setExportStep] = useState<string>("");
  const [exportResult, setExportResult] = useState<ExportResult | null>(null);
  const [exportError, setExportError] = useState<string | null>(null);

  const tocView = normalizeReadingToc(toc);
  const totalWordCount = tocView?.totalWordCount ?? 0;
  const audit = tocView?.audit ?? null;
  const belowMinCount = audit ? audit.shortChapterCount + audit.emptyChapterCount : 0;
  const chapters = tocView?.volumes.flatMap((volume) => volume.chapters) ?? [];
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
      if (exportDialogOpen) return;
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
  }, [exportDialogOpen, setMode]);

  useEffect(() => {
    if (!hasContent || !initialChapter.current) return;
    const element = document.getElementById(`chapter-${initialChapter.current}`);
    if (element) element.scrollIntoView({ block: "start" });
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
    const chList = tocView?.volumes.flatMap((v) => v.chapters) ?? [];
    let foundActiveId = activeChapterId;

    for (const ch of chList) {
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

  const handleRefreshProjection = () => {
    void tocQuery.refetch();
    if (chapterIds) void contentQuery.refetch();
  };

  const resetExportDialog = () => {
    setExportProgress(0);
    setExportStep("");
    setExportResult(null);
    setExportError(null);
  };

  const handleExportProgress = (progress: ExportProgress) => {
    setExportProgress(progress.progress);
    setExportStep(progress.step);
  };

  // 导出全书：先让用户选择保存目录（桌面系统目录选择器），再显示进度弹窗，最后展示结果。
  const handleExport = async () => {
    if (!channel || !workId || exportDialogOpen) return;

    resetExportDialog();
    const exportDir = await pickExportDirectory();
    if (exportDir === null) {
      // 用户在系统目录选择器中取消，静默放弃。
      return;
    }

    setExportDialogOpen(true);

    try {
      const result = await exportBook(channel, workId, {
        exportDir,
        onProgress: handleExportProgress,
      });
      setExportResult(result);
    } catch (error) {
      setExportError(error instanceof Error ? error.message : String(error));
    }
  };

  const handleCloseExportDialog = () => {
    setExportDialogOpen(false);
    resetExportDialog();
  };

  const handleRetryProjection = () => {
    void tocQuery.refetch();
    if (chapterIds) void contentQuery.refetch();
  };

  return (
    <div className={styles.container}>
      {/* Projection status banners (VS-005) */}
      {projectionStatus === "STALE" && (
        <div className={styles.staleBanner}>
          <div className={styles.bannerLeft}>
            <span className={styles.bannerStatus}>{READING.projectionStale}</span>
            <span className={styles.bannerDesc}>{READING.projectionStaleDescription}</span>
          </div>
          <button className={styles.refreshBtn} onClick={handleRefreshProjection}>
            {READING.refreshProjection}
          </button>
        </div>
      )}
      {projectionStatus === "REBUILDING" && (
        <div className={styles.staleBanner}>
          <div className={styles.bannerLeft}>
            <span className={styles.bannerStatus}>{READING.projectionRebuilding}</span>
            <span className={styles.bannerDesc}>{READING.projectionRebuildingDescription}</span>
          </div>
        </div>
      )}
      {projectionStatus === "FAILED" && (
        <div className={styles.staleBanner}>
          <div className={styles.bannerLeft}>
            <span className={styles.bannerStatus}>{READING.projectionFailed}</span>
            <span className={styles.bannerDesc}>{READING.projectionFailedDescription}</span>
          </div>
          <button className={styles.refreshBtn} onClick={handleRetryProjection}>
            {READING.retryProjection}
          </button>
        </div>
      )}

      {/* Top bar — unified 52px desktop toolbar: Back on far left, actions on far right */}
      <header className={styles.topBar}>
        <div className={styles.contextGroup}>
          <button
            type="button"
            className={styles.backBtn}
            onClick={() => setMode("workbench")}
            title="返回工作台 (Esc / ⌘⇧R)"
          >
            <ArrowLeft size={14} aria-hidden="true" />
            <span>{READING.backToWorkbench}</span>
          </button>
          <span className={styles.divider} aria-hidden="true">
            /
          </span>
          <span className={styles.titleText}>{readingWorkTitle(title)}</span>
          {hasContent && totalWordCount > 0 && (
            <>
              <span className={styles.divider} aria-hidden="true">
                /
              </span>
              <span className={styles.totalWords}>
                {READING.totalWordsLabel} {formatWordCount(totalWordCount)}
              </span>
            </>
          )}
          {hasContent && audit && audit.chapterCount > 0 && (
            <>
              <span className={styles.divider} aria-hidden="true">
                /
              </span>
              {audit.meetsThreshold ? (
                <span className={styles.milestoneMet}>{READING.milestoneMetLabel}</span>
              ) : (
                <span className={styles.milestoneProgress}>
                  {READING.milestoneProgressLabel} {audit.totalWordCount.toLocaleString()} /{" "}
                  {audit.totalTarget.toLocaleString()} {READING.wordsUnit}
                  {belowMinCount > 0 ? ` · ${belowMinCount} ${READING.chaptersBelowMinSuffix}` : ""}
                </span>
              )}
            </>
          )}
        </div>
        <div className={styles.actionsGroup}>
          {hasContent && audit && (
            <span className={styles.auditSummary}>
              {audit.missingNotApplicable
                ? READING.auditClean
                : [
                    READING.auditMissingChapters(
                      audit.missingChapterCount,
                      audit.plannedChapterCount,
                    ),
                    audit.duplicateParagraphCount > 0
                      ? READING.auditDuplicateParagraphs(audit.duplicateParagraphCount)
                      : null,
                    audit.duplicateChapterCount > 0
                      ? READING.auditDuplicateChapters(audit.duplicateChapterCount)
                      : null,
                  ]
                    .filter(Boolean)
                    .join(" · ")}
            </span>
          )}
          <button
            type="button"
            className={styles.exportBtn}
            onClick={() => void handleExport()}
            disabled={!hasContent || exportDialogOpen}
            title="导出全书"
          >
            <Download size={14} aria-hidden="true" />
            <span>{exportDialogOpen ? READING.exportInProgress : "导出"}</span>
          </button>
        </div>
      </header>

      <Dialog.Root
        open={exportDialogOpen}
        onOpenChange={(open) => {
          // 导出进行中禁止通过 Esc / 点击遮罩 / 关闭按钮关闭弹窗。
          if (!open && !exportResult && !exportError) return;
          setExportDialogOpen(open);
          if (!open) resetExportDialog();
        }}
      >
        <Dialog.Portal>
          <Dialog.Overlay className={styles.dialogOverlay} />
          <Dialog.Content
            className={styles.dialogContent}
            aria-describedby="export-dialog-description"
          >
            <Dialog.Title className={styles.dialogTitle}>
              {exportError
                ? READING.exportErrorTitle
                : exportResult
                  ? READING.exportSuccessTitle
                  : READING.exportDialogTitle}
            </Dialog.Title>
            <p id="export-dialog-description" className={styles.dialogDescription}>
              {exportError
                ? `${READING.exportFailurePrefix}${exportError}`
                : exportResult
                  ? `${READING.exportSuccessPrefix} ${exportResult.path}`
                  : exportStep || READING.exportInProgress}
            </p>
            {!exportResult && !exportError && (
              <>
                <progress
                  className={styles.progressBar}
                  max={100}
                  value={Math.max(0, Math.min(100, exportProgress))}
                  aria-label={READING.exportProgressLabel}
                />
                <div className={styles.dialogProgressMeta}>
                  {READING.exportProgressLabel} {exportProgress}%
                </div>
              </>
            )}
            <div className={styles.dialogActions}>
              <button
                className={styles.dialogPrimaryBtn}
                onClick={handleCloseExportDialog}
                disabled={!exportResult && !exportError}
              >
                {READING.exportCloseLabel}
              </button>
            </div>
            {(exportResult || exportError) && (
              <Dialog.Close asChild>
                <button
                  className={styles.dialogCloseBtn}
                  onClick={handleCloseExportDialog}
                  aria-label={READING.exportCloseLabel}
                >
                  ×
                </button>
              </Dialog.Close>
            )}
          </Dialog.Content>
        </Dialog.Portal>
      </Dialog.Root>

      {/* Main reading area */}
      <div className={styles.mainArea}>
        {/* TOC sidebar */}
        <div className={styles.tocSidebar}>
          <div className={styles.tocTitle}>目录</div>
          {unavailable || empty ? (
            <div className={styles.tocEmpty}>
              {contentLoading
                ? READING.projectionRebuildingDescription
                : unavailable
                  ? READING.projectionUnavailable
                  : READING.noAcceptedChapters}
            </div>
          ) : (
            <div className={styles.tocList}>
              {tocView?.volumes.map((vol) => (
                <div key={vol.id}>
                  <div className={styles.tocVolume}>{vol.title}</div>
                  {vol.chapters.map((ch) => (
                    <button
                      type="button"
                      key={ch.id}
                      className={
                        ch.id === activeChapterId ? styles.tocChapterActive : styles.tocChapter
                      }
                      aria-current={ch.id === activeChapterId ? "location" : undefined}
                      onClick={() => handleChapterClick(ch.id)}
                    >
                      <span className={styles.tocChapterTitle}>{ch.title}</span>
                      {ch.status === "empty" && (
                        <span className={styles.auditBadge}>{READING.emptyChapterBadge}</span>
                      )}
                      {ch.status === "short" && (
                        <span className={styles.auditBadge}>{READING.shortChapterBadge}</span>
                      )}
                      {ch.wordCount > 0 && (
                        <span className={styles.tocChapterWords}>
                          {formatWordCount(ch.wordCount)}
                        </span>
                      )}
                    </button>
                  ))}
                </div>
              ))}
            </div>
          )}
        </div>

        {/* Reading content area */}
        <div className={styles.readingContentArea} ref={contentAreaRef} onScroll={handleScroll}>
          {contentLoading ? (
            <div className={styles.contentBlock}>
              <p>加载中…</p>
            </div>
          ) : unavailable ? (
            <div className={styles.contentBlock}>{READING.projectionUnavailable}</div>
          ) : empty ? (
            <div className={styles.contentBlock}>{READING.noAcceptedChaptersHint}</div>
          ) : (
            <div className={styles.contentBlock}>
              {chapters.map((ch) => {
                const content = chaptersContent[ch.id];
                const readable = content ? normalizeChapterContentTitle(content, ch) : null;

                return (
                  <div
                    key={ch.id}
                    id={`chapter-${ch.id}`}
                    data-chapter-id={ch.id}
                    className={styles.chapterSection}
                  >
                    <h1 className={styles.chapterTitle}>{readable?.title || ch.title}</h1>
                    {ch.wordCount && ch.wordCount > 0 ? (
                      <div className={styles.chapterMeta}>
                        {READING.chapterWordsLabel} {formatWordCount(ch.wordCount)}
                      </div>
                    ) : null}

                    {!readable ? (
                      <div className={styles.paragraph}>加载中…</div>
                    ) : readable.scenes.length === 0 ? (
                      <div className={styles.paragraph}>{READING.emptyChapterBody}</div>
                    ) : (
                      readable.scenes.map((scene, si) => (
                        <div key={si}>
                          {scene.title && scene.title !== readable.title && (
                            <h3 className={styles.sceneTitle}>{scene.title}</h3>
                          )}
                          {scene.content ? (
                            scene.content.split("\n").map((para, pi) =>
                              para.trim() ? (
                                <div key={pi} className={styles.paragraph}>
                                  {para}
                                </div>
                              ) : (
                                <br key={pi} />
                              ),
                            )
                          ) : (
                            <div className={styles.paragraph}>{READING.sceneEmptyBody}</div>
                          )}
                        </div>
                      ))
                    )}
                    {/* Visual spacer between chapters */}
                    <div className={styles.chapterDivider} />
                  </div>
                );
              })}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
