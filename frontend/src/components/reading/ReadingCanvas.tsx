// Design: docs/design/ui/44-reading-mode.md §3, 48-design-system-and-tokens.md §2–§3
import type { RefObject } from "react";
import type { ReadingPosition } from "../../lib/people";
import { BookOpen } from "lucide-react";
import type { ChapterContent } from "../../lib/socket";
import { formatWordCount, type ReadingChapterView } from "../../lib/readingProjection";
import { COMMON, READING } from "../../lib/copy";
import { EmptyState } from "../ui";
import styles from "./ReadingCanvas.module.css";

export function ReadingCanvas({
  containerRef,
  highlight,
  onScroll,
  chapters,
  chaptersContent,
  contentLoading,
  unavailable,
  empty,
}: {
  containerRef: RefObject<HTMLDivElement | null>;
  highlight?: { chapter: string; position: ReadingPosition; ref: RefObject<HTMLElement | null> };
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

            return (
              <article
                key={ch.id}
                id={`chapter-${ch.id}`}
                data-chapter-id={ch.id}
                className={styles.chapterSection}
              >
                <header className={styles.chapterHeader}>
                  <h1 className={styles.chapterTitle}>{ch.title}</h1>
                  {ch.wordCount > 0 ? (
                    <div className={styles.chapterMeta}>
                      {READING.chapterWordsLabel} {formatWordCount(ch.wordCount)}
                    </div>
                  ) : null}
                </header>

                {!content ? (
                  <div className={styles.statusText}>{COMMON.loading}</div>
                ) : !content.has_prose ? (
                  <div className={styles.statusText}>{READING.emptyChapterBody}</div>
                ) : (
                  <div>
                    {content.content.split("\n").map((para, pi) =>
                      para !== "" ? (
                        <div key={pi} className={styles.paragraph}>
                          {highlight?.chapter === ch.id && highlight.position.line === pi ? (
                            <>
                              {highlight.position.before}
                              <mark ref={highlight.ref} className={styles.match}>
                                {highlight.position.match}
                              </mark>
                              {highlight.position.after}
                            </>
                          ) : (
                            para
                          )}
                        </div>
                      ) : (
                        <br key={pi} />
                      ),
                    )}
                  </div>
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
