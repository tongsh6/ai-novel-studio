// Design: docs/design/ui/44-reading-mode.md §3, 48-design-system-and-tokens.md §5
import { formatWordCount, type ReadingTocView } from "../../lib/readingProjection";
import { READING } from "../../lib/copy";
import { Badge } from "../ui";
import styles from "./ReadingTocSidebar.module.css";

export function ReadingTocSidebar({
  tocView,
  activeChapterId,
  contentLoading,
  unavailable,
  empty,
  onSelectChapter,
}: {
  tocView: ReadingTocView | null;
  activeChapterId: string | null;
  contentLoading: boolean;
  unavailable: boolean;
  empty: boolean;
  onSelectChapter: (chapterId: string) => void;
}) {
  return (
    <aside className={styles.sidebar} aria-label={READING.tocHeading}>
      <div className={styles.heading}>{READING.tocHeading}</div>
      {unavailable || empty ? (
        <div className={styles.empty}>
          {contentLoading
            ? READING.projectionRebuildingDescription
            : unavailable
              ? READING.projectionUnavailable
              : READING.noAcceptedChapters}
        </div>
      ) : (
        <div className={styles.list}>
          {tocView?.volumes.map((vol) => (
            <div key={vol.id} className={styles.volumeGroup}>
              <div className={styles.volumeTitle}>{vol.title}</div>
              {vol.chapters.map((ch) => (
                <button
                  key={ch.id}
                  type="button"
                  className={styles.chapterBtn}
                  data-active={ch.id === activeChapterId ? "true" : undefined}
                  aria-current={ch.id === activeChapterId ? "location" : undefined}
                  onClick={() => onSelectChapter(ch.id)}
                >
                  <span className={styles.chapterTitle}>{ch.title}</span>
                  <span className={styles.chapterMeta}>
                    {ch.status === "empty" && (
                      <Badge tone="warning">{READING.emptyChapterBadge}</Badge>
                    )}
                    {ch.status === "short" && (
                      <Badge tone="tentative">{READING.shortChapterBadge}</Badge>
                    )}
                    {ch.wordCount > 0 && (
                      <span className={styles.wordCount}>{formatWordCount(ch.wordCount)}</span>
                    )}
                  </span>
                </button>
              ))}
            </div>
          ))}
        </div>
      )}
    </aside>
  );
}
