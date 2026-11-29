// Design: UI42 §4.4 / UI46 §6.1. Real Workbench callbacks; not native/browser acceptance.
import {
  harnessState as state,
  render,
  elements,
  nodeText,
  editorFields,
  editorButton,
  openButton,
  editingTurn,
} from "../test-support/workspaceChatTestHarness.test.fixture";
import { describe, expect, it } from "vitest";
import * as Dialog from "@radix-ui/react-dialog";
import type { ChatMessage, TurnResult } from "./WorkspaceChat";
import { useAppStore } from "../lib/store";
import type { WorkSessionDto, WorkspaceResumeSnapshot } from "../lib/sessions";
describe("WorkspaceChat history recovery ownership", () => {
  it("keeps active results out of history and reconciles a result committed during return", async () => {
    const work = {
      id: "work-edit",
      title: "测试作品",
      genre: null,
      status: "ACTIVE",
      updated_at: null,
      inserted_at: null,
    };
    const active: WorkSessionDto = {
      id: "active-session",
      work_id: work.id,
      title: "活动会话",
      status: "ACTIVE",
      summary: null,
      source_session_ref: null,
      source_turn_ref: null,
      last_opened_at: null,
      updated_at: null,
      inserted_at: null,
    };
    const history: WorkSessionDto = {
      ...active,
      id: "history-session",
      title: "旧会话",
      status: "EXITED",
    };
    const entry = (turn_id: string, text: string, turn_result: TurnResult | null = null) => ({
      id: turn_result?.interaction_id ?? "interaction:" + turn_id,
      session_id: typeof turn_result?.session_id === "string" ? turn_result.session_id : active.id,
      turn_id,
      role: turn_result ? ("assistant" as const) : ("user" as const),
      text,
      turn_result,
    });
    const old = { ...entry("old-turn", "只读历史原文。"), session_id: history.id };
    const initial = entry("active-turn", "活动原文。");
    const base = { work, pending_adoptions: [], resolved_adoptions: [], resume_trace_refs: [] };
    const page = (count: number) => ({
      limit: 20,
      returned_count: count,
      has_more_before: false,
      before_id: null,
      after_id: null,
    });
    const resume = (transcript: ReturnType<typeof entry>[]): WorkspaceResumeSnapshot => ({
      ...base,
      active_session: active,
      sessions: [active, history],
      transcript,
      transcript_page: page(transcript.length),
    });
    const flush = () => new Promise<void>((resolve) => setTimeout(resolve, 0));
    useAppStore.getState().setContext({ workId: work.id });
    render();
    // The existing component probe controls the connection boundary; execute only the
    // first WorkspaceChat effect, which binds its actual shared result callback.
    const connection = [...state.refs.values()].find(
      ({ current }) =>
        typeof current === "object" &&
        current !== null &&
        "token" in current &&
        "workId" in current,
    );
    expect(connection).toBeDefined();
    connection!.current = { token: 1, workId: work.id };
    const deliverResult = (result: TurnResult) => {
      const before = new Map([...state.refs.values()].map((ref) => [ref, ref.current]));
      state.effects[0]();
      const callback = [...state.refs.values()].find(
        (ref) => typeof ref.current === "function" && ref.current !== before.get(ref),
      );
      expect(callback).toBeDefined();
      (callback!.current as (result: TurnResult) => void)(result);
    };
    const openHistory = async () => {
      const menu = elements().find((node) => typeof node.props.onOpenSession === "function");
      expect(menu).toBeDefined();
      menu!.props.onOpenSession!(history);
      state.resolveSnapshot!({
        ...base,
        session: history,
        read_only: true,
        transcript: [old],
        transcript_page: page(1),
      });
      await flush();
      expect(render()).toContain(old.text);
    };
    const returnActive = () => {
      const button = elements().find(
        (node) => node.type === "button" && nodeText(node.props.children) === "返回当前会话",
      );
      expect(button).toBeDefined();
      button!.props.onClick!();
    };
    await openHistory();
    returnActive();
    state.resumes.shift()!(resume([initial]));
    await flush();
    expect(render()).toContain(initial.text);
    const result = (id: string, text: string): TurnResult => ({
      turn_id: id,
      interaction_id: "interaction:" + id,
      work_id: work.id,
      session_id: active.id,
      phase: "completed",
      status: "conversational",
      assistant_message: { text },
    });
    const first = result("first-result", "活动结果一。");
    deliverResult(first);
    expect(render()).toContain(first.assistant_message.text);
    deliverResult({
      ...first,
      interaction_id: undefined,
      assistant_message: { text: "没有持久身份的结果" },
    });
    expect(render()).not.toContain("没有持久身份的结果");
    await openHistory();
    const second = result("second-result", "活动结果二。");
    deliverResult(second);
    expect(render()).not.toContain(second.assistant_message.text);
    returnActive();
    const staleResume = state.resumes.shift()!;
    const third = result("third-result", "活动结果三。");
    deliverResult(third);
    expect(render()).not.toContain(third.assistant_message.text);
    staleResume(
      resume([
        initial,
        entry(first.turn_id, first.assistant_message.text, first),
        entry(second.turn_id, second.assistant_message.text, second),
      ]),
    );
    await flush();
    expect(state.resumes).toHaveLength(1);
    state.resumes.shift()!(
      resume([
        initial,
        entry(first.turn_id, first.assistant_message.text, first),
        entry(second.turn_id, second.assistant_message.text, second),
        entry(third.turn_id, third.assistant_message.text, third),
      ]),
    );
    await flush();
    const html = render();
    expect(html).not.toContain(old.text);
    for (const value of [first, second, third]) {
      expect(
        (state.cells.get(0) as ChatMessage[]).filter(
          (message) => message.turnResult?.turn_id === value.turn_id,
        ),
      ).toHaveLength(1);
    }
  });

  it("invalidates the old edit when delayed history commits and ignores the old null delivery", async () => {
    useAppStore.getState().setContext({ workId: "work-edit" });
    const value = editingTurn();
    render([value]);
    const history = elements().find((node) => typeof node.props.onOpenSearchHit === "function");
    expect(history).toBeDefined();
    history!.props.onOpenSearchHit!({
      session_id: "history-session",
      turn_id: "history-turn",
      session_title: "历史会话",
      role: "user",
      snippet: "历史正文",
      inserted_at: null,
    });
    expect(state.historyCalls).toEqual([
      ["snapshot", "work-edit", "history-session"],
      ["page", "work-edit", "history-session", { aroundTurnId: "history-turn" }],
    ]);
    openButton("draft-a").props.onClick!();
    render();
    editorFields()[0].props.onChange!({ target: { value: "仍属于原候选的编辑。" } });
    render();
    editorButton("保存修改后的版本").props.onClick!();
    render();
    expect(editorButton("取消").props.disabled).toBe(true);

    const session = {
      id: "history-session",
      work_id: "work-edit",
      title: "历史会话",
      summary: null,
      status: "ARCHIVED" as const,
      source_session_ref: null,
      source_turn_ref: null,
      last_opened_at: null,
      updated_at: null,
      inserted_at: null,
    };
    const transcript = [
      {
        turn_id: "history-turn",
        role: "user" as const,
        text: "已加载的只读历史正文。",
        turn_result: null,
      },
    ];
    const page = {
      limit: 20,
      returned_count: 1,
      has_more_before: false,
      before_id: null,
      after_id: null,
    };
    state.resolveSnapshot!({
      work: {
        id: "work-edit",
        title: "测试作品",
        genre: null,
        status: "ACTIVE",
        updated_at: null,
        inserted_at: null,
      },
      session,
      read_only: true,
      transcript,
      transcript_page: page,
      pending_adoptions: [],
      resolved_adoptions: [],
      resume_trace_refs: [],
    });
    state.resolvePage!({
      work_id: "work-edit",
      session,
      read_only: true,
      transcript,
      transcript_page: page,
    });
    await new Promise<void>((resolve) => setTimeout(resolve, 0));
    const beforeDelivery = render();
    expect(elements().filter((node) => node.type === Dialog.Root && node.props.open)).toEqual([]);
    expect(beforeDelivery).toContain("已加载的只读历史正文。");
    expect(state.deliveries[0].submission.getCurrentScope().sessionId).toBe("history-session");

    // The existing submission owner returns null for this changed session; it owns that verdict.
    state.deliveries[0].resolve(null);
    await new Promise<void>((resolve) => setTimeout(resolve, 0));
    const afterDelivery = render();
    expect(elements().filter((node) => node.type === Dialog.Root && node.props.open)).toEqual([]);
    expect(afterDelivery).toContain("已加载的只读历史正文。");
    expect(afterDelivery).not.toContain("你的编辑内容已保留");
    expect(state.deliveries).toHaveLength(1);
  });
});
