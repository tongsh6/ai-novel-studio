import { describe, it, expect } from "vitest";
import { evidenceValue } from "../candidateDecision";
import {
  DecisionEdit,
  DecisionLookup,
  WorkDecisionBook,
  decisionReceiptsForTimeline,
} from "../workDecisions";
import { WorkDecisionSchema, WorkDecisionReceiptSchema } from "../schemas";

const saved = {
  decision_ref: "one",
  revision_ref: "first",
  operation: "record",
  statement: "沈怀舟不是反派",
  scope: { kind: "work" },
  subject: null,
};
const receipt = WorkDecisionReceiptSchema.parse({ ...saved, outcome: "committed", active: true });
const current = WorkDecisionSchema.parse({
  ...saved,
  has_original: true,
  available_actions: [
    {
      action_type: "withdraw_work_decision",
      target_ref: "one",
      revision_ref: "first",
      action_id: "undo",
    },
  ],
});

describe("作品取舍", () => {
  it("稍后事项保留所指，作者回答后原回执显示已经决定", () => {
    const topic = "船家是否答应改期？";
    const open = WorkDecisionSchema.parse({ ...current, operation: "defer", statement: topic });
    const then = WorkDecisionReceiptSchema.parse({ ...open, outcome: "committed", active: true });
    const lookup = DecisionLookup.later();
    expect(lookup.page(0)).toEqual({ later: true, page: 0 });
    expect(new WorkDecisionBook([open]).forMessage([then])).toMatchObject([
      { later: true, status: "active" },
    ]);
    const answer = WorkDecisionSchema.parse({
      ...current,
      operation: "adjust",
      revision_ref: "second",
      question: topic,
      statement: "他答应了。",
      available_actions: [],
    });
    const updated = new WorkDecisionBook([answer]);
    expect(updated.forMessage([then])).toMatchObject([{ status: "changed" }]);
    expect(updated.entries(DecisionLookup.search(""))).toMatchObject([
      { question: topic, later: false },
    ]);
  });
  it("省略主语的原话仍看得出说的是谁，开写前已按人物编号查阅", () => {
    const item = WorkDecisionSchema.parse({
      ...current,
      subject: { kind: "character", name: "沈砚", ref: "character:a" },
      statement: "他一直给父亲寄信。",
    });
    const name = DecisionLookup.character("a");
    expect(name.page(0)).toEqual({ target: "character:a", page: 0 });
    const book = new WorkDecisionBook([item]);
    expect(book.entries(name)).toMatchObject([
      { person: "沈砚", statement: "他一直给父亲寄信。", mentioned: false },
    ]);
    const named = new WorkDecisionBook([{ ...item, statement: "沈砚寄过信。" }]);
    expect(named.entries(name)[0].person).toBeUndefined();
    const unnamed = new WorkDecisionBook([{ ...item, subject: null }]);
    expect(unnamed.entries(name)[0].person).toBeUndefined();
    expect(DecisionLookup.character("a", "沈砚").mentionedOnly(item)).toBe(false);
  });
  it("稿件依据只展示作者能核对的取舍、对象与范围", () => {
    expect(evidenceValue("decisions", "scope", saved.scope)).toBe("全书");
    expect(
      evidenceValue("decisions", "scope", { kind: "chapter", ref: "chapter:123", title: "还" }),
    ).toBe("仅《还》");
    expect(evidenceValue("decisions", "subject", { name: "柳三娘" })).toBe("柳三娘");
    expect(evidenceValue("decisions", "subject", { ref: "character:123" })).toBe("已关联档案");
    expect(evidenceValue("decisions", "statement", saved.statement)).toBe(saved.statement);
  });
  it("按对象查询，姓名相同也只显示为原话提及", () => {
    const lookup = DecisionLookup.character("one", "沈怀舟");
    expect(lookup.page(1)).toEqual({ page: 1, target: "character:one", mention: "沈怀舟" });
    expect(new WorkDecisionBook(undefined).entries(lookup)).toEqual([]);
    expect(new WorkDecisionBook([current]).entries(lookup)).toMatchObject([
      { mentioned: true, key: "one", status: "active" },
    ]);
    expect(DecisionLookup.setting("m").page(0)).toEqual({ page: 0, target: "memory:m" });
    expect(lookup.mentionedOnly(current)).toBe(true);
    expect(lookup.mentionedOnly({ ...current, subject: { ref: "character:one" } })).toBe(false);
    expect(DecisionLookup.chapter("c").page(0)).toEqual({ page: 0, target: "chapter:c" });
    expect(DecisionLookup.chapter("c").mentionedOnly(current)).toBe(false);
    expect(DecisionLookup.setting("m", " 北坡 ").page(0)).toEqual({
      page: 0,
      target: "memory:m",
      mention: "北坡",
    });
    expect(DecisionLookup.search(" 柳三娘 ").page(0)).toEqual({ page: 0, search: "柳三娘" });
    expect(DecisionLookup.search("").mentionedOnly(current)).toBe(false);
  });
  it("只为当前过程里的有效回执请求版本，核对前不宣称已撤销", () => {
    const missing = WorkDecisionReceiptSchema.parse({
      outcome: "unresolved",
      reason: "no_selection",
    });
    expect(WorkDecisionBook.references([receipt, missing, receipt])).toEqual(["one"]);
    expect(WorkDecisionBook.references([missing])).toEqual([]);
    expect(new WorkDecisionBook([current]).forMessage([receipt])[0].origin).toBe("first");
    expect(
      new WorkDecisionBook([{ ...current, has_original: false }]).forMessage([receipt])[0].origin,
    ).toBeUndefined();
  });
  it("手改只针对开始编辑的版本，不对新版本复用操作", () => {
    const action = {
      ...current.available_actions[0],
      action_type: "adjust_work_decision" as const,
    };
    const edit = new DecisionEdit(action, "柳三娘还没定年龄");
    expect(edit.ready(action)).toBe(false);
    const draft = edit.update("柳三娘四十七岁");
    expect(draft.ready(action)).toBe(true);
    expect(draft.ready({ ...action, revision_ref: "new" })).toBe(false);
    expect(draft.ready(undefined)).toBe(false);
    expect(draft.ready({ ...action, target_ref: "other" })).toBe(false);
    expect(draft.original).toBe("柳三娘还没定年龄");
    expect(draft.update("   ").ready(action)).toBe(false);
    expect(draft.text).toBe("柳三娘四十七岁");
  });
  it("只显示当前版本提供的操作，旧答复不恢复撤销权限", () => {
    const book = new WorkDecisionBook([current]);
    const [row] = book.forMessage([receipt]);
    expect(row.statement).toBe(saved.statement);
    expect(row.adjust).toBeUndefined();
    expect(row.withdraw?.action_id).toBe("undo");
    const updated = new WorkDecisionBook([
      { ...current, revision_ref: "next", statement: "另一个决定", available_actions: [] },
    ]);
    const [old] = updated.forMessage([receipt]);
    expect(old.withdraw).toBeUndefined();
    expect(old.statement).toBe(saved.statement);
    expect(old.status).toBe("changed");
    expect(new WorkDecisionBook([]).forMessage([receipt])[0].status).toBe("withdrawn");
  });
  it("未读取当前结果时不推断已撤销，未确认的取舍不显示成已记住", () => {
    expect(new WorkDecisionBook(undefined).forMessage([receipt])[0].status).toBe("unknown");
    const error = WorkDecisionReceiptSchema.parse({
      outcome: "unresolved",
      reason: "invalid_decision_input",
    });
    expect(new WorkDecisionBook([current]).forMessage([error])[0].status).toBe("unresolved");
  });
});

describe("作者时间线", () => {
  it("运行期间不催作者纠正内部失败，结束后按运行显示一次提示并保留成功回执", () => {
    const rejected = WorkDecisionReceiptSchema.parse({
      outcome: "unresolved",
      reason: "no_selection",
    });
    const make = (
      interactionId: string,
      run_id: string,
      work_decisions: import("../schemas").WorkDecisionReceipt[],
    ) =>
      ({
        role: "assistant",
        interactionId,
        text: "",
        turnResult: { agent_run: { run_id }, work_decisions },
      }) as unknown as import("../sessions").ChatMessageFromTranscript;
    const messages = [
      make("old", "older", [rejected]),
      make("a", "current", [rejected]),
      make("b", "current", [receipt, rejected, rejected]),
    ];
    const running = decisionReceiptsForTimeline(messages, "current");
    expect(running.get("a")).toEqual([]);
    expect(running.get("b")).toEqual([receipt]);
    expect(running.get("old")).toEqual([rejected]);
    const completed = decisionReceiptsForTimeline(messages, null);
    expect(completed.get("a")).toEqual([]);
    expect(completed.get("b")).toEqual([receipt, rejected]);
    expect(completed.get("old")).toEqual([rejected]);
    expect(messages[2].turnResult?.work_decisions).toEqual([receipt, rejected, rejected]);
  });
});
