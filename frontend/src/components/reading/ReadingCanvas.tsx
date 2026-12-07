// Design: docs/design/ui/44-reading-mode.md §3, 48-design-system-and-tokens.md §2–§3
import type { RefObject } from "react";
import { BookOpen } from "lucide-react";
import type { ChapterContent } from "../../lib/socket";
import {
  formatWordCount,
  normalizeChapterContentTitle,
  type ReadingChapterView,
} from "../../lib/readingProjection";
import { COMMON, READING } from "../../lib/copy";
import { EmptyState } from "../ui";
import styles from "./ReadingCanvas.module.css";

export function ReadingCanvas({
  containerRef,
  onScroll,
  chapters,
  chaptersContent,
  contentLoading,
  unavailable,
  empty,
}: {
  containerRef: RefObject<HTMLDivElement | null>;
  onScroll: () => void;
  chapters: ReadingChapterView[];
  chaptersContent: Record<string, ChapterContent>;
  contentLoading: boolean;
  unavailable: boolean;
  empty: boolean;
}) {
  return (
    <div className={styles.canvas} ref={containerRef} onScroll={onScroll}>
      {contentLoading ? (
        <div className={styles.column}>
          <p className={styles.statusText}>{COMMON.loading}</p>
        </div>
      ) : unavailable ? (
        <EmptyState
          icon={<BookOpen size={24} />}
          title={READING.projectionFailed}
          description={READING.projectionUnavailable}
        />
      ) : empty ? (
        <EmptyState
          icon={<BookOpen size={24} />}
          title={READING.noAcceptedChapters}
          description={READING.noAcceptedChaptersHint}
        />
      ) : (
        <div className={styles.column}>
          {chapters.map((ch) => {
            const content = chaptersContent[ch.id];
            const readable = content ? normalizeChapterContentTitle(content, ch) : null;

            return (
              <article
                key={ch.id}
                id={`chapter-${ch.id}`}
                data-chapter-id={ch.id}
                className={styles.chapterSection}
              >
                <header className={styles.chapterHeader}>
                  <h1 className={styles.chapterTitle}>{readable?.title || ch.title}</h1>
                  {ch.wordCount > 0 ? (
                    <div className={styles.chapterMeta}>
                      {READING.chapterWordsLabel} {formatWordCount(ch.wordCount)}
                    </div>
                  ) : null}
                </header>

                {!readable ? (
                  <div className={styles.statusText}>{COMMON.loading}</div>
                ) : readable.scenes.length === 0 ? (
                  <div className={styles.statusText}>{READING.emptyChapterBody}</div>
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
                        <div className={styles.statusText}>{READING.sceneEmptyBody}</div>
                      )}
                    </div>
                  ))
                )}

                <div className={styles.chapterDivider} />
              </article>
            );
          })}
        </div>
      )}
    </div>
  );
}
