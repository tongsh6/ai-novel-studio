// Design: docs/design/ui/44-reading-mode.md §3 (accepted projection display)
import type { TocData } from "./schemas";
import { COMMON, READING } from "./copy";

export interface ReadingChapterView {
  id: string;
  title: string;
  wordCount: number;
  hasProse: boolean;
}

export interface ReadingVolumeView {
  id: string;
  title: string;
  chapters: ReadingChapterView[];
}

export interface ReadingTocView {
  totalWordCount: number;
  volumes: ReadingVolumeView[];
  chapters: ReadingChapterView[];
}

export function readingWorkTitle(title: string | null): string {
  return title?.trim() ? title : READING.currentWorkTitle;
}

export function normalizeReadingToc(toc: TocData | null): ReadingTocView | null {
  if (!toc) return null;

  const volumes = toc.volumes.flatMap((volume): ReadingVolumeView[] => {
    if (volume.occupancy === "empty") return [];
    return [
      {
        id: volume.id,
        title: COMMON.positionedTitle(volume.position_label, volume.title),
        chapters: volume.chapters.flatMap((chapter): ReadingChapterView[] =>
          chapter.occupancy === "empty"
            ? []
            : [
                {
                  id: chapter.id,
                  title: COMMON.positionedTitle(chapter.position_label, chapter.title),
                  wordCount: chapter.word_count,
                  hasProse: chapter.has_prose,
                },
              ],
        ),
      },
    ];
  });

  return {
    totalWordCount: toc.total_word_count,
    volumes,
    chapters: volumes.flatMap((volume) => volume.chapters),
  };
}

export function formatWordCount(value: number): string {
  return `${value.toLocaleString()} ${READING.wordsUnit}`;
}
