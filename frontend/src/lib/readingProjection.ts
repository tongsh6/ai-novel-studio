// Design: docs/design/ui/44-reading-mode.md §3 (accepted projection display)
// Prototype: novel-studio.pen → 44§3-reading-mode-stale (hEGz0)
import type { TocData, WorkAudit, ChapterContent } from "./socket";
import { READING } from "./copy";

export type ReadingChapterStatus = "empty" | "short" | "ok";

export interface ReadingChapterView {
  id: string;
  title: string;
  seq: number;
  wordCount: number;
  status: ReadingChapterStatus | null;
}

export interface ReadingVolumeView {
  id: string;
  title: string;
  seq: number;
  chapters: ReadingChapterView[];
}

export interface ReadingWorkAudit {
  totalWordCount: number;
  totalTarget: number;
  minChapterWords: number;
  chapterCount: number;
  shortChapterCount: number;
  emptyChapterCount: number;
  meetsThreshold: boolean;
  plannedChapterCount: number;
  missingChapterCount: number;
  missingChapterRate: number;
  missingNotApplicable: boolean;
  duplicateParagraphCount: number;
  duplicateChapterCount: number;
}

export interface ReadingTocView {
  totalWordCount: number;
  audit: ReadingWorkAudit | null;
  volumes: ReadingVolumeView[];
}

export function readingWorkTitle(title: string | null): string {
  // The selected work title is an author fact, not an internal state label.
  return title?.trim() ? title : READING.currentWorkTitle;
}

export function normalizeReadingToc(toc: TocData | null): ReadingTocView | null {
  if (!toc) return null;

  return {
    totalWordCount: safeWordCount(toc.total_word_count),
    audit: normalizeWorkAudit(toc.audit),
    volumes: toc.volumes.map((volume) => ({
      ...volume,
      title: readableTitle(volume.title, "已采纳内容"),
      chapters: volume.chapters.map((chapter) => ({
        ...chapter,
        title: readableTitle(chapter.title, `已采纳片段 ${chapter.seq || 1}`),
        wordCount: safeWordCount(chapter.word_count),
        status: normalizeChapterStatus(chapter.audit_status),
      })),
    })),
  };
}

function normalizeWorkAudit(audit: WorkAudit | null | undefined): ReadingWorkAudit | null {
  if (!audit) return null;

  return {
    totalWordCount: safeWordCount(audit.total_word_count),
    totalTarget: safeWordCount(audit.total_target),
    minChapterWords: safeWordCount(audit.min_chapter_words),
    chapterCount: safeWordCount(audit.chapter_count),
    shortChapterCount: safeWordCount(audit.short_chapter_count),
    emptyChapterCount: safeWordCount(audit.empty_chapter_count),
    meetsThreshold: audit.meets_threshold === true,
    plannedChapterCount: safeWordCount(audit.planned_chapter_count),
    missingChapterCount: safeWordCount(audit.missing_chapter_count),
    missingChapterRate:
      typeof audit.missing_chapter_rate === "number" && Number.isFinite(audit.missing_chapter_rate)
        ? audit.missing_chapter_rate
        : 0,
    missingNotApplicable: audit.missing_not_applicable === true,
    duplicateParagraphCount: safeWordCount(audit.duplicate_paragraph_count),
    duplicateChapterCount: safeWordCount(audit.duplicate_chapter_count),
  };
}

function normalizeChapterStatus(value: unknown): ReadingChapterStatus | null {
  return value === "empty" || value === "short" || value === "ok" ? value : null;
}

function safeWordCount(value: number | null | undefined): number {
  return typeof value === "number" && Number.isFinite(value) && value > 0 ? value : 0;
}

export function formatWordCount(value: number): string {
  return `${value.toLocaleString()} ${READING.wordsUnit}`;
}

export function normalizeChapterContentTitle(
  chapterContent: ChapterContent,
  selectedChapter?: ReadingChapterView,
): ChapterContent {
  return {
    ...chapterContent,
    title: selectedChapter?.title ?? readableTitle(chapterContent.title, "已采纳片段"),
    scenes: chapterContent.scenes.map((scene) => ({
      ...scene,
      title: readableSceneTitle(scene.title, chapterContent.title, selectedChapter),
    })),
  };
}

function readableSceneTitle(
  sceneTitle: string | null | undefined,
  chapterTitle: string | null | undefined,
  selectedChapter?: ReadingChapterView,
): string {
  const normalized = sceneTitle?.trim();
  if (
    !normalized ||
    isInternalProjectionTitle(normalized) ||
    isGeneratedScenePlaceholder(normalized)
  ) {
    return "";
  }

  return normalized === chapterTitle
    ? (selectedChapter?.title ?? readableTitle(normalized, "已采纳片段"))
    : normalized;
}

function readableTitle(title: string | null | undefined, fallback: string): string {
  const normalized = title?.trim();
  if (!normalized || isInternalProjectionTitle(normalized)) return fallback;
  return normalized;
}

function isInternalProjectionTitle(title: string): boolean {
  return /^as_\d+$/i.test(title);
}

function isGeneratedScenePlaceholder(title: string): boolean {
  return (
    /^(?:场景\s*)?[0-9]+$/u.test(title) ||
    /^场景\s*[一二三四五六七八九十百]+$/u.test(title) ||
    /^第\s*(?:[0-9]+|[一二三四五六七八九十百]+)\s*场$/u.test(title)
  );
}
