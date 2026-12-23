import {
  WorkDecisionActionKind as Kind,
  WorkDecisionOperation,
  type WorkDecision,
  type WorkDecisionAction,
  type WorkDecisionReceipt,
} from "./schemas";

import type { ChatMessageFromTranscript } from "./sessions";

// 运行过程中的失败可能被助手自行纠正。仅折叠未保存提示，不改变实际回执或问题。
export function decisionReceiptsForTimeline(
  messages: ChatMessageFromTranscript[],
  activeRun: string | null,
): Map<string, WorkDecisionReceipt[]> {
  const result = new Map<string, WorkDecisionReceipt[]>();
  const reported = new Set<string>();
  for (const message of [...messages].reverse()) {
    const receipts = message.turnResult?.work_decisions;
    if (!receipts?.length) continue;
    const run = message.turnResult?.agent_run?.run_id;
    const key = run ?? message.turnId ?? message.interactionId;
    result.set(
      message.interactionId,
      receipts.filter((receipt) => {
        if (receipt.outcome !== "unresolved") return true;
        if ((run && run === activeRun) || reported.has(key)) return false;
        reported.add(key);
        return true;
      }),
    );
  }
  return result;
}

// 草稿保留编辑基线。决定被改过时只允许核对，不替作者改投新版本。
export class DecisionEdit {
  readonly action: WorkDecisionAction;
  readonly original: string;
  readonly text: string;
  constructor(action: WorkDecisionAction, original: string, text = original) {
    this.action = action;
    this.original = original;
    this.text = text;
  }
  update(value: string) {
    return new DecisionEdit(this.action, this.original, value);
  }
  matches(action?: WorkDecisionAction) {
    return (
      this.action.revision_ref === action?.revision_ref &&
      this.action.target_ref === action.target_ref
    );
  }
  ready(action?: WorkDecisionAction) {
    return this.matches(action) && !!this.text.trim() && this.original !== this.text;
  }
}

export type DecisionRow = {
  key: string;
  statement: string;
  origin?: string;
  later?: boolean;
  question?: string;
  options?: string[];
  mentioned?: boolean;
  person?: string;
  scope?: WorkDecision["scope"];
  status: "active" | "withdrawn" | "changed" | "unknown" | "unresolved";
  adjust?: WorkDecisionAction;
  withdraw?: WorkDecisionAction;
};

export function characterRef(id: string) {
  return "character:" + id;
}

type Search = { search: string } | { target: string; mention?: string } | { later: true };
export type DecisionSelection = { refs: string[] } | (Search & { page: number });

// 引用可以确认对象，称呼只能帮助查找。两种结果在同一位置分开标识。
export class DecisionLookup {
  private readonly filter: Search;
  private constructor(filter: Search) {
    this.filter = filter;
  }
  static later() {
    return new DecisionLookup({ later: true });
  }
  static search(text: string) {
    return new DecisionLookup({ search: text.trim() });
  }
  static character(id: string, mention?: string) {
    return new DecisionLookup({ target: characterRef(id), mention: mention?.trim() });
  }
  static chapter(id: string) {
    return new DecisionLookup({ target: "chapter:" + id });
  }
  static setting(id: string, name?: string | null) {
    return new DecisionLookup({ target: "memory:" + id, mention: name?.trim() });
  }
  page(page: number): DecisionSelection {
    return { ...this.filter, page };
  }
  mentionedOnly(item: WorkDecision) {
    return "mention" in this.filter && !!this.filter.mention && !item.subject?.ref;
  }
}

function subjectLabel({ subject, statement }: Pick<WorkDecision, "subject" | "statement">) {
  const name = subject?.kind === "character" ? subject.name : undefined;
  if (!name || statement.includes(name)) return;
  return name;
}

// 对话保留当时的结果，只有当前版本能提供操作。
export class WorkDecisionBook {
  private readonly current: Map<string, WorkDecision> | undefined;

  constructor(items: WorkDecision[] | undefined) {
    this.current = items && new Map(items.map((item) => [item.decision_ref, item]));
  }

  static references(receipts: WorkDecisionReceipt[]) {
    return Array.from(
      new Set(receipts.flatMap((r) => (r.outcome === "unresolved" ? [] : [r.decision_ref]))),
    );
  }

  entries(lookup: DecisionLookup): DecisionRow[] {
    if (!this.current) return [];
    return Array.from(this.current.values(), (item) => ({
      ...this.row(item),
      mentioned: lookup.mentionedOnly(item),
    }));
  }

  forMessage(receipts: WorkDecisionReceipt[]): DecisionRow[] {
    return receipts.map((receipt, index) =>
      receipt.outcome === "unresolved"
        ? { key: String(index), statement: "", status: "unresolved" }
        : this.row(receipt),
    );
  }

  private row(
    item: Pick<
      WorkDecision,
      | "decision_ref"
      | "revision_ref"
      | "statement"
      | "scope"
      | "operation"
      | "subject"
      | "question"
      | "options"
    >,
  ): DecisionRow {
    const now = this.current?.get(item.decision_ref);
    const base = {
      key: item.decision_ref,
      statement: item.statement,
      later: item.operation === WorkDecisionOperation.defer,
      question: item.question,
      options: item.options,
      scope: item.scope,
      person: subjectLabel(item),
    };
    if (!this.current) return { ...base, status: "unknown" };
    if (!now) return { ...base, status: "withdrawn" };
    if (now.revision_ref !== item.revision_ref) return { ...base, status: "changed" };
    return {
      ...base,
      status: "active",
      origin: now.has_original ? now.revision_ref : undefined,
      adjust: now.available_actions.find((a) => a.action_type === Kind.adjust_work_decision),
      withdraw: now.available_actions.find((a) => a.action_type === Kind.withdraw_work_decision),
    };
  }
}
