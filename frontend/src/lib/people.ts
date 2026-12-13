// Design: docs/design/ui/43-structure-panel.md §5.2，44-reading-mode.md §3
import type {
  AdoptionInboxEntry,
  Person,
  PersonSetting,
  ChapterContent,
  MentionPage,
  MentionHit,
  CharacterPassage,
} from "./schemas";
import { CharacterDraft } from "./candidateDecision";
import { characterRef } from "./workDecisions";

export type CharacterEntry = Person | PersonSetting;

export function hasProfile(entry: CharacterEntry): entry is Person {
  return "aliases" in entry;
}

// 人物编号贯穿设定和小传。未确认归属的稿件和原文仍只提供字面查找。
export class CharacterIndex {
  readonly people: CharacterEntry[];
  private readonly discoveredNames: string[];
  readonly clues: string[];
  private readonly names = new Map<string, AdoptionInboxEntry[]>();
  private readonly targeted = new Map<string, AdoptionInboxEntry[]>();

  private readonly excerpts = new Map<string, CharacterPassage[]>();
  constructor(
    people: Person[],
    drafts: AdoptionInboxEntry[],
    passages: CharacterPassage[] = [],
    settings: PersonSetting[] = [],
  ) {
    const profiled = new Set(people.map((row) => row.id));
    for (const note of passages) this.collect(this.excerpts, note.name, note);
    this.people = [...people, ...settings.filter((entry) => !profiled.has(entry.id))];
    const names = new Set(this.people.map((row) => row.name));
    this.discoveredNames = [...this.excerpts.keys()].filter((name) => !names.has(name));
    for (const draft of drafts) {
      const target = CharacterDraft.from(draft)?.target;
      if (target?.name) this.collect(this.names, target.name, draft);
      if (target?.ref) this.collect(this.targeted, target.ref, draft);
    }
    this.clues = [...this.names.keys()].filter(
      (name) => !names.has(name) && !this.excerpts.has(name),
    );
  }
  private collect<T>(group: Map<string, T[]>, key: string, draft: T) {
    const existing = group.get(key);
    if (existing) existing.push(draft);
    else group.set(key, [draft]);
  }
  private entries<T>(group: Map<string, T[]>, key: string) {
    const rows = group.get(key);
    return rows === undefined ? [] : rows;
  }
  get size() {
    return this.people.length + this.discoveredNames.length;
  }
  passages(term: string) {
    return this.entries(this.excerpts, term);
  }
  discovered(term: string) {
    return this.discoveredNames.filter((name) => name.includes(term));
  }
  find(text: string) {
    const term = text.trim();
    return this.people.filter(
      (p) =>
        p.name.includes(term) || (hasProfile(p) && p.aliases.some((alias) => alias.includes(term))),
    );
  }
  forCharacter(id: string) {
    return this.entries(this.targeted, characterRef(id));
  }
  forName(name: string) {
    return this.entries(this.names, name);
  }
}

export class MentionResults {
  readonly hits: MentionHit[];
  readonly count: number;
  readonly scanned: number;
  readonly total: number;
  readonly complete: boolean;
  constructor(pages: MentionPage[]) {
    this.hits = pages.flatMap((p) => p.hits);
    this.count = this.hits.reduce((n, hit) => n + hit.count, 0);
    const last = pages[pages.length - 1];
    this.scanned = last.scanned;
    this.total = last.total_chapters;
    this.complete = last.next === null;
  }
}

export type ReadingPosition = { line: number; before: string; match: string; after: string };

// 同一份阅读正文里的字面定位。版本变化后不在新稿上沿用旧序号。
export class TextLocation {
  readonly chapter: string;
  readonly source: string;
  readonly term: string;
  readonly ordinal: number;
  constructor(chapter: string, source: string, term: string, ordinal: number) {
    this.chapter = chapter;
    this.source = source;
    this.term = term;
    this.ordinal = ordinal;
  }
  static first(hit: MentionHit, term: string) {
    return new TextLocation(hit.chapter_id, hit.source_hash, term, 0);
  }
  step(delta: number) {
    return new TextLocation(this.chapter, this.source, this.term, this.ordinal + delta);
  }
  resolve(body?: ChapterContent) {
    if (!body?.reachable || body.id !== this.chapter || body.source_hash !== this.source)
      return null;
    const pos = this.offset(body.content);
    if (pos === -1) return null;
    return this.locate(body.content, pos);
  }
  private offset(text: string) {
    let pos = text.indexOf(this.term);
    for (let i = 0; i < this.ordinal && pos !== -1; i++)
      pos = text.indexOf(this.term, pos + this.term.length);
    return pos;
  }
  private locate(text: string, pos: number) {
    const prefix = text.slice(0, pos);
    const suffix = text.slice(pos + this.term.length);
    const lines = prefix.split("\n");
    const start = lines.length - 1;
    const position: ReadingPosition = {
      line: start,
      before: lines[start],
      match: this.term,
      after: suffix.split("\n", 1)[0],
    };
    return { ...position, lead: prefix, tail: suffix };
  }
}
