// Design: docs/design/07-workbench-ui-contract.md §2.6，docs/design/ui/42-card-system.md 统一问答中的稿件
import { attentionView, candidateBody, candidateDecision } from "./candidateDecision";
import { DRAFT_REVIEW as copy } from "./copy";
import {
  CandidateAction,
  CandidateStatus,
  DiscussionReason,
  type AdoptionAction,
  type AdoptionInboxEntry as Entry,
  type DraftRequest,
} from "./schemas";

export type Reading = { viewing: string; base: string };
export type Selection = [number, number];
export const reference = (entry: Entry) => "artifact:" + entry.artifact_id;
export function laterKey(entry: Entry) {
  if (!attentionView(entry).deferred) return undefined;
  return entry.author_attention?.review?.ref ?? "review:" + entry.author_attention?.decision_ref;
}
export function manuscript(entry: Entry) {
  const original = entry.payload?.body;
  return typeof original === "string" ? original : candidateBody(entry);
}
function pending(entry: Entry) {
  return entry.adoption_status === CandidateStatus.TENTATIVE && !attentionView(entry).historical;
}
// 选择底稿只改变下一次修改的来源。采用、暂缓和重新讨论各自沿用服务端动作。
function revisable(entry: Entry) {
  return pending(entry) && !laterKey(entry);
}
function chronological(a: Entry, b: Entry) {
  return (
    a.source_delivered_at.localeCompare(b.source_delivered_at) ||
    a.artifact_id.localeCompare(b.artifact_id)
  );
}

// 版本号只用于阅读。来源、暂缓范围、当前可用操作都取真实交付。
export class DraftBook {
  private readonly groups = new Map<string, Entry[]>();
  private readonly byId = new Map<string, Entry>();
  readonly later = new Map<string, Entry[]>();
  readonly current: Entry[] = [];
  constructor(entries: Iterable<Entry>) {
    for (const entry of Array.from(entries)
      .filter((e) => e.draft_number !== undefined)
      .sort(chronological)) {
      const group = this.groups.get(entry.draft_origin!) ?? [];
      group.push(entry);
      this.groups.set(entry.draft_origin!, group);
      this.byId.set(entry.artifact_id, entry);
      if (!pending(entry)) continue;
      const key = laterKey(entry);
      if (key) {
        const list = this.later.get(key) ?? [];
        list.push(entry);
        this.later.set(key, list);
      } else this.current.push(entry);
    }
  }
  get(id?: string) {
    return id ? this.byId.get(id) : undefined;
  }
  family(entry: Entry) {
    return this.groups.get(entry.draft_origin!) ?? [entry];
  }
  label(entry: Entry) {
    return copy.version(entry.draft_number!);
  }
  title(entry: Entry) {
    const p = entry.payload;
    if (typeof p?.chapter_title === "string" && p.chapter_title) {
      return p.chapter_title;
    }
    return entry.title || copy.draft;
  }
  parent(entry: Entry) {
    const ref = entry.revision_source?.artifact_ref;
    return ref ? this.family(entry).find((e) => reference(e) === ref) : undefined;
  }
  saved(group: Entry[]): Reading {
    const saved = group[0].author_attention?.review;
    const viewing = group.find((e) => e.artifact_id === saved?.viewing) ?? group[0];
    const base = group.find((e) => e.artifact_id === saved?.base) ?? viewing;
    return { viewing: viewing.artifact_id, base: base.artifact_id };
  }
  active(reading: Reading, required?: string) {
    const viewed = this.get(reading.viewing);
    if (!viewed) return null;
    const later = laterKey(viewed);
    const versions = required ? this.later.get(required) : this.family(viewed);
    if (!versions?.includes(viewed)) return null;
    const base = versions.find((e) => e.artifact_id === reading.base) ?? viewed;
    const rights = candidateDecision(viewed, !required);
    const canRevise = !required && revisable(viewed);
    const changed = rights.actions.discuss?.discussion_reason === DiscussionReason.work_decision_changed;
    return {
      viewed,
      original: manuscript(viewed),
      base,
      versions,
      editable: !required && revisable(base),
      canChoose: viewed !== base && canRevise,
      notice: canRevise && changed ? copy.changedBasis : rights.notice,
      later,
      rights,
    };
  }
  focus(reading: Reading, single = false): AdoptionAction | undefined {
    const entry = this.get(reading.viewing);
    if (!entry || !pending(entry)) return;
    const ref = laterKey(entry);
    const kind = ref ? CandidateAction.resume_candidate : CandidateAction.defer_candidate;
    const eligible = ref
      ? this.later.get(ref)
      : this.family(entry).filter(
          (e) => e.decision_group_ref === entry.decision_group_ref && revisable(e),
        );
    const selected = single ? [entry] : eligible;
    const action = (e: Entry) => e.available_actions.find((a) => a.action_type === kind);
    const primary = action(entry);
    if (!primary || !selected?.length) return;
    const also = [];
    for (const e of selected) {
      if (e === entry) continue;
      const extra = action(e);
      if (!extra) return;
      const { action_id, target_ref, source_turn_ref } = extra;
      also.push({ action_id, target_ref, source_turn_ref });
    }
    const base_id = selected.some((e) => e.artifact_id === reading.base)
      ? reading.base
      : entry.artifact_id;
    return { ...primary, review: { base_id, also } };
  }
}

export function reviewRequest(
  base: Entry,
  purpose: DraftRequest["purpose"],
  selection?: Selection,
): DraftRequest {
  const request = {
    source_turn_ref: base.source_turn_ref,
    candidate_ref: reference(base),
    purpose,
  };
  if (!selection) return request;
  const text = candidateBody(base);
  const offset = (index: number) => new TextEncoder().encode(text.slice(0, index)).byteLength;
  return { ...request, byte_range: [offset(selection[0]), offset(selection[1])] };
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
