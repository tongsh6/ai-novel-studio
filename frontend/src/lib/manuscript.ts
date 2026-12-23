// Design: docs/design/07-workbench-ui-contract.md §2.6，docs/design/ui/42-card-system.md 统一问答中的稿件
import { ARCHIVE, MATERIALS as copy, WORKBENCH } from "./copy";
import { attentionView, candidateBody, candidateDecision } from "./candidateDecision";
import {
  VolumePlanSchema,
  type VolumePlan,
  type AdoptionInboxEntry as Entry,
  type MaterialReference,
} from "./schemas";

export function label(entry: Entry, withDelivery = true, sources?: ReadonlyMap<string, Entry>) {
  const title = entry.title || candidateDecision(entry).header.typeLabel;
  const prose = entry.artifact_type === "prose_fragment";
  // A draft that creates a chapter is delivered as a whole chapter; its internal
  // carrying scene is not a second author-facing title.
  const scene = prose && !entry.editable_chapter_title && entry.payload?.scene_title;
  const scope = prose && copy.proseOperation(entry.payload?.mode);
  const seq = entry.payload?.chapter_seq;
  const position =
    prose &&
    entry.payload?.chapter_seq_complete === true &&
    typeof seq === "number" &&
    Number.isSafeInteger(seq) &&
    seq > 0 &&
    copy.chapterPosition(seq);
  return [
    position,
    title,
    typeof scene === "string" && scene !== title && scene,
    scope,
    entry.draft_number && copy.version(entry.draft_number),
    prose &&
      entry.draft_number &&
      withDelivery &&
      WORKBENCH.adoptionDeliveredAt(entry.source_delivered_at),
    sources && draftExcerpt(entry, sources),
  ]
    .filter(Boolean)
    .join(" · ");
}
export const reference = (entry: Entry) => "artifact:" + entry.artifact_id;
export function manuscript(entry: Entry) {
  const plan = volumePlan(entry);
  if (plan) return volumeText(plan);
  const original = entry.payload?.body;
  return typeof original === "string" ? original : candidateBody(entry);
}
export function volumeText({ title, chapters }: VolumePlan) {
  return [title, ...chapters.map((text, i) => copy.planChapter(i + 1) + "　" + text)].join("\n");
}
export function volumePlan(entry: Entry) {
  if (entry.artifact_type !== "outline") return;
  const main = entry.payload?.main_outline;
  if (!main || typeof main !== "object" || !("volume_plans" in main)) return;
  if (!Array.isArray(main.volume_plans) || main.volume_plans.length !== 1) return;
  return VolumePlanSchema.safeParse(main.volume_plans[0]).data;
}
export function validVolume(plan: VolumePlan) {
  return !!plan.title.trim() && plan.chapters.every((line) => line.trim());
}
export function canQuote(entry: Entry) {
  return (
    entry.artifact_type === "prose_fragment" &&
    typeof entry.payload?.body === "string" &&
    entry.pending &&
    !attentionView(entry).historical
  );
}
export function versions(current: Entry, sources: ReadonlyMap<string, Entry>) {
  if (!current.draft_origin) return [current];
  return Array.from(sources.values())
    .filter((e) => e.draft_origin === current.draft_origin)
    .sort((a, b) => (a.draft_number ?? 0) - (b.draft_number ?? 0));
}
// 仅从真实交付原文中截取可辨认片段，不据此归组或改变来源。
export function draftExcerpt(entry: Entry, sources?: ReadonlyMap<string, Entry>) {
  if (
    entry.artifact_type !== "prose_fragment" ||
    typeof entry.payload?.body !== "string" ||
    !sources
  )
    return;
  const parent = entry.revision_source
    ? sources.get(entry.revision_source.artifact_ref)
    : entry.draft_origin === reference(entry) && typeof entry.payload.chapter_id === "string"
      ? Array.from(sources.values()).find(
          (other) =>
            other.artifact_type === "prose_fragment" &&
            other.draft_origin === reference(other) &&
            other.draft_origin !== entry.draft_origin &&
            other.source_session_id === entry.source_session_id &&
            other.source_turn_ref === entry.source_turn_ref &&
            other.payload?.chapter_id === entry.payload?.chapter_id &&
            other.payload?.mode === entry.payload?.mode &&
            typeof other.payload?.body === "string",
        )
      : undefined;
  if (!parent || typeof parent.payload?.body !== "string") return;
  const change = compareDrafts(parent.payload.body, entry.payload.body).find((item) =>
    item.after.trim(),
  );
  if (!change) return;
  // 同一段也可能有很长的共同开头，裁切到实际不同文字附近。
  const before = Array.from(change.before.trim());
  const after = Array.from(change.after.trim());
  let i = 0;
  while (i < before.length && i < after.length && before[i] === after[i]) i++;
  const start = Math.max(0, i - 8);
  const text = after.slice(start).join("");
  return (start ? "…" : "") + ARCHIVE.decisionExcerpt(text, 48);
}
export function comparisonOrder(current: Entry, other: Entry): [Entry, Entry] {
  return current.draft_number && other.draft_number && current.draft_number < other.draft_number
    ? [current, other]
    : [other, current];
}
export function materialReference(
  entry: Entry,
  selection?: [number, number],
  edit?: string,
  chapterTitle?: string,
): MaterialReference {
  const request: MaterialReference = {
    source_turn_ref: entry.source_turn_ref,
    candidate_ref: reference(entry),
  };
  const body = edit ?? manuscript(entry);
  if (
    chapterTitle !== undefined &&
    entry.editable_chapter_title &&
    chapterTitle !== entry.editable_chapter_title
  ) {
    request.edited_chapter_title = chapterTitle;
    request.edited_content = body;
  } else if (edit !== undefined && edit !== manuscript(entry)) request.edited_content = edit;
  if (!selection) return request;
  const offset = (i: number) => new TextEncoder().encode(body.slice(0, i)).byteLength;
  return { ...request, byte_range: [offset(selection[0]), offset(selection[1])] };
}
export function availableMaterial(ref: MaterialReference, sources?: ReadonlyMap<string, Entry>) {
  const entry = sources?.get(ref.candidate_ref);
  const plan = ref.volume_plan && entry && entry.pending && volumePlan(entry);
  return entry && (plan || canQuote(entry)) && ref.source_turn_ref === entry.source_turn_ref
    ? entry
    : undefined;
}

export type Difference = { before: string; after: string; leading: string; trailing: string };
// 按整行核对，保留原字、空行和换行符。相同段落作为锚点，分开呈现不相邻的修改。
function lines(text: string) {
  return text.match(/[^\r\n]*(?:\r\n?|\n)|[^\r\n]+$/g) ?? [];
}
function neighbor(parts: string[], i: number, step: number) {
  const from = i;
  while (i >= 0 && i < parts.length && !parts[i].trim()) i += step;
  return step < 0
    ? parts.slice(Math.max(0, i), from + 1).join("")
    : parts.slice(from, i + 1).join("");
}
export function compareDrafts(before: string, after: string): Difference[] {
  const left = lines(before),
    right = lines(after);
  const indices = new Map<string, number[]>();
  right.forEach((line, i) => {
    if (!line.trim()) return;
    const at = indices.get(line) ?? [];
    at.push(i);
    indices.set(line, at);
  });
  const result: Difference[] = [];
  let a = 0,
    b = 0;
  function change(x: number, y: number) {
    // 两稿共有的段间空行保留在上下文里，避免把整行空白标成改写。
    while (a < x && b < y && left[a] === right[b] && !left[a].trim()) {
      a++;
      b++;
    }
    const original = left.slice(a, x).join(""),
      replacement = right.slice(b, y).join("");
    if (original !== replacement)
      result.push({
        before: original,
        after: replacement,
        leading: neighbor(right, b - 1, -1),
        trailing: neighbor(right, y, 1),
      });
    a = x + 1;
    b = y + 1;
  }
  left.forEach((line, i) => {
    const match = indices.get(line)?.find((j) => j >= b);
    if (match !== undefined) change(i, match);
  });
  change(left.length, right.length);
  return result;
}
