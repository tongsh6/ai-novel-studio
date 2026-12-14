import { afterEach, describe, expect, it, vi } from "vitest";
import { InfiniteQueryObserver, QueryClient, QueryObserver } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { closuresAfterAdoption, closeOriginals, submitAuthorDecision } from "../authorDecision";
import { WORKBENCH } from "../copy";
import { workTocQuery } from "../readingProjectionQuery";
import type {
  AdoptionAction,
  AdoptionEdit,
  AdoptionInboxEntry,
  StructureCorrectionAction,
  TocData,
} from "../schemas";
import { refreshSessionFacts, sessionFactsQuery, type WorkspaceSessionSnapshot } from "../sessions";
import { refreshWorkFacts } from "../works";

const action = (id: string, type: AdoptionAction["action_type"] = "accept"): AdoptionAction => ({
  action_id: type + ":" + id,
  action_type: type,
  source_turn_ref: "turn:" + id,
  target_ref: id,
  enabled: true,
});
function entry(id: string, status: AdoptionInboxEntry["adoption_status"]): AdoptionInboxEntry {
  return {
    artifact_id: id,
    decision_group_ref: "artifact:" + id,
    artifact_type: "world_setting",
    adoption_status: status,
    requires_adoption: true,
    source_interaction_id: "row:" + id,
    source_session_id: "s1",
    source_turn_ref: "turn:" + id,
    source_delivered_at: "2026-12-11T04:32:49.109729Z",
    available_actions: status === "TENTATIVE" ? [action(id)] : [],
  };
}
function snapshot(
  a: AdoptionInboxEntry["adoption_status"] = "TENTATIVE",
  b: AdoptionInboxEntry["adoption_status"] = "TENTATIVE",
): WorkspaceSessionSnapshot {
  const entries = [entry("a", a), entry("b", b)];
  return {
    work_id: "w1",
    session: {
      id: "s1",
      work_id: "w1",
      title: "讨论",
      status: "ACTIVE",
      summary: null,
      source_session_ref: null,
      source_turn_ref: null,
      last_opened_at: null,
      updated_at: null,
      inserted_at: null,
    },
    read_only: false,
    transcript: [],
    transcript_page: {
      limit: 30,
      returned_count: 0,
      has_more_before: false,
      before_id: null,
      after_id: null,
    },
    work_overview: { title: "测试作品", genre: null, profile_configured: false, volumes: 0, volume_positions: 0, chapters: 0, chapter_positions: 0, unknown_volume_positions: 0, chapters_with_prose: 0, characters: 0, memory_items: 0 },
    open_author_question_turn_results: [],
    inbox_pending_adoptions: entries.filter((e) => e.adoption_status === "TENTATIVE"),
    inbox_current_decision_count: entries.filter((e) => e.adoption_status === "TENTATIVE").length,
    inbox_resolved_adoptions: entries.filter((e) => e.adoption_status !== "TENTATIVE"),
  };
}

function wire() {
  let next = 0;
  const bindings = new Map<number, { event: string; cb: () => void }>();
  const frames: {
    event: string;
    payload: unknown;
    replies: Map<string, (payload: unknown) => void>;
  }[] = [];
  let toc: TocData | undefined;
  const channel = {
    state: "joined",
    on(event: string, cb: () => void) {
      const id = ++next;
      bindings.set(id, { event, cb });
      return id;
    },
    off(event: string, id: number) {
      if (bindings.get(id)?.event === event) bindings.delete(id);
    },
    push(event: string, payload: unknown) {
      const replies = new Map<string, (payload: unknown) => void>();
      frames.push({ event, payload, replies });
      const push = {
        receive(status: string, cb: (payload: unknown) => void) {
          replies.set(status, cb);
          if (event === "get_toc" && status === "ok" && toc) cb(toc);
          return push;
        },
      };
      return push;
    },
  } as unknown as Channel;
  return {
    channel,
    frames,
    bindings,
    setToc: (value: TocData) => {
      toc = value;
    },
    disconnect() {
      channel.state = "errored";
      for (const item of [...bindings.values()]) if (item.event === "phx_error") item.cb();
    },
    rejoin() {
      channel.state = "joined";
    },
    reply(index: number, status: string, payload: unknown) {
      frames.filter((f) => f.event === "author_action")[index]?.replies.get(status)?.(payload);
    },
    actionFrames: () => frames.filter((f) => f.event === "author_action"),
  };
}
const cleanup: (() => void)[] = [];
afterEach(() => {
  cleanup.splice(0).forEach((fn) => fn());
  vi.unstubAllGlobals();
});
function setup() {
  const w = wire(),
    client = new QueryClient({ defaultOptions: { queries: { retry: false, gcTime: 0 } } });
  let server = snapshot();
  const options = sessionFactsQuery("w1", "s1", null, true);
  vi.stubGlobal(
    "fetch",
    vi.fn(() =>
      Promise.resolve(
        new Response(JSON.stringify(server), { headers: { "Content-Type": "application/json" } }),
      ),
    ),
  );
  client.setQueryData(options.queryKey, { pages: [server], pageParams: [null] });
  const observer = new InfiniteQueryObserver(client, options);
  cleanup.push(
    observer.subscribe(() => {}),
    () => client.clear(),
  );
  const scope = { channel: w.channel, workId: "w1", sessionId: "s1", aroundTurnId: null };
  const start = (
    a: AdoptionAction | StructureCorrectionAction,
    controller = new AbortController(),
    editedContent?: AdoptionEdit,
    discussionSubmissionId?: string,
  ) => submitAuthorDecision(client, scope, a, editedContent, controller.signal, discussionSubmissionId);
  return {
    w,
    client,
    start,
    setServer: (value: WorkspaceSessionSnapshot) => {
      server = value;
    },
    options,
  };
}
const ack = (status: "adopted" | "discarded" | "corrected") => ({
  received: true,
  action_status: status,
  duplicate: false,
  receipt_id: "real-decision",
});

describe("author decision wait follows real scoped facts", () => {
  it("recovers the exact closed-original receipt and never reports it as adoption", async () => {
    const { w, client, start, setServer } = setup();
    const solution = { artifact_ref: "artifact:new", title: "新方案",
      decision_ref: "interaction:adopted", source_delivered_at: "2026-12-11T12:00:00Z" };
    const close = { ...action("a", "close_candidate"), solution };
    const original = { ...entry("a", "TENTATIVE"), title: "同名", available_actions: [close] };
    const other = { ...entry("b", "TENTATIVE"), title: "同名" };
    expect(closuresAfterAdoption([other, original], "new", () => undefined)).toEqual([{ original, action: close }]);
    expect(closuresAfterAdoption([other, original], "b", () => undefined)).toEqual([]);
    const result = start(close);
    expect(w.actionFrames()[0].payload).toMatchObject({ action: {
      action_id: close.action_id, action_type: close.action_type,
      target_ref: close.target_ref, source_turn_ref: close.source_turn_ref, solution,
    } });
    expect(w.actionFrames()[0].payload).not.toHaveProperty("action.enabled");
    w.disconnect();
    await Promise.resolve();
    const current = snapshot();
    current.inbox_pending_adoptions[0] = {
      ...current.inbox_pending_adoptions[0],
      attention_reason: "author_resolved_by_successor",
      author_attention: { action_id: close.action_id, action_type: "close_candidate",
        deferred: false, revision: 1, decision_ref: "interaction:closure", session_id: "s1", solution },
    };
    current.inbox_current_decision_count = 1;
    setServer(current);
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionClosedNotice,
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it.each([true, false])("只收起作者选中的原稿，重连须核对全部回执（完整 %s）", async (complete) => {
    const { w, client, start, setServer } = setup();
    const solution = { artifact_ref: "artifact:final", title: "阿芦",
      decision_ref: "interaction:adopted", source_delivered_at: "2026-12-11T12:00:00Z" };
    const originals = ["parent", "root", "paused", "editing", "branch"].map((id) => ({
      ...entry(id, "TENTATIVE"), title: "阿芦",
      attention_reason: id === "paused" ? "author_deferred" as const : undefined,
      available_actions: id === "branch" ? [] : [{ ...action(id, "close_candidate"), solution }],
    }));
    const offers = closuresAfterAdoption(originals, "final", (id) => id === "editing" ? "" : undefined);
    expect(offers.map(({ original }) => original.artifact_id)).toEqual(["parent", "root"]);
    const single = closeOriginals([offers[1]]);
    expect(single.target_ref).toBe("root");
    expect(single.also_close).toBeUndefined();
    const result = start(closeOriginals(offers));
    expect(w.actionFrames()[0].payload).toMatchObject({ action: {
      target_ref: "parent", solution,
      also_close: [{ target_ref: "root", source_turn_ref: "turn:root", action_id: "close_candidate:root" }],
    } });
    w.disconnect();
    await Promise.resolve();
    const current = snapshot();
    current.inbox_pending_adoptions = offers.map(({ original, action }, index) => complete || index === 0
      ? { ...original, available_actions: [], attention_reason: "author_resolved_by_successor",
        author_attention: { action_id: action.action_id, action_type: "close_candidate", solution,
          deferred: false, revision: 1, decision_ref: "interaction:" + index, session_id: "s1" } }
      : original);
    setServer(current);
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await result).toEqual({
      notice: complete ? WORKBENCH.adoptionClosedNotice : WORKBENCH.adoptionUnknownNotice,
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("recovers an actual attention choice without treating the candidate as adopted or sending a model turn", async () => {
    const { w, client, start, setServer } = setup();
    const defer = action("a", "defer_candidate");
    const result = start(defer);
    expect(w.actionFrames()[0].payload).toMatchObject({ action: {
      action_type: "defer_candidate", target_ref: "a",
    } });
    expect(w.actionFrames()[0].payload).not.toHaveProperty("action.discussion_submission_id");
    w.disconnect();
    await Promise.resolve();
    const current = snapshot();
    current.inbox_pending_adoptions[0] = {
      ...current.inbox_pending_adoptions[0],
      attention_reason: "author_deferred",
      author_attention: {
        action_id: defer.action_id, action_type: "defer_candidate", deferred: true,
        revision: 1, decision_ref: "interaction:attention", session_id: "s1",
      },
    };
    current.inbox_current_decision_count = 1;
    setServer(current);
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionDeferredNotice,
      focus: "deferred",
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("receives a dialogue handoff without treating the still-pending candidate as adopted", async () => {
    const { w, start } = setup();
    const result = start({
      ...action("a"), discussion_reason: "formal_context_basis_changed", changed_scopes: ["rules"],
    }, new AbortController(), undefined, "message-review");
    expect(w.actionFrames()[0].payload).toMatchObject({
      action: {
        action_type: "accept", target_ref: "a", discussion_submission_id: "message-review",
        discussion_reason: "formal_context_basis_changed",
      },
    });
    w.reply(0, "ok", {
      received: true, action_status: "discussion_started", duplicate: false,
      receipt_id: "message-review", turn_id: "message-review", run_id: "run-review",
    });
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionDiscussionStarted,
      followDiscussion: true,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("preserves actual edited bytes and handoff identity on an edited adoption", async () => {
    const { w, start } = setup();
    const edited = "作者实际修改。\r\n\r\n保留段落。 ";
    const result = start(action("a", "edit_then_accept"), new AbortController(), edited, "message-edited");
    expect(w.actionFrames()[0].payload).toMatchObject({
      action: {
        action_type: "edit_then_accept", target_ref: "a",
        discussion_submission_id: "message-edited",
        payload: { edited_content: edited },
      },
    });
    w.reply(0, "ok", {
      received: true, action_status: "discussion_started", duplicate: false,
      receipt_id: "message-edited", turn_id: "message-edited", run_id: "run-edited",
    });
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionDiscussionStarted,
      followDiscussion: true,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it.each([
    ["整段", true], ["局部", true], ["整段", false], ["局部", false],
  ] as const)("重连核对%s修改与实际提交是否相同（%s），不重发", async (kind, same) => {
    const { w, start, setServer, client } = setup();
    const edited = kind === "整段" ? "她倚着桥栏。\r\n\r\n风停了。 " :
      [{ item_id: "one", body: "她倚着桥栏。" }, { item_id: "two", body: "" }];
    const payload = typeof edited === "string" ? { edited_content: edited } : { edited_items: edited };
    const command = action("a", "discuss_candidate");
    const result = start(command, new AbortController(), edited, "talk-about-edit");
    expect(w.actionFrames()[0].payload).toMatchObject({
      action: { action_type: "discuss_candidate", target_ref: "a", payload },
    });
    w.disconnect();
    await Promise.resolve();
    const current = snapshot();
    current.transcript = [{
      id: "edited-discussion", turn_id: "talk-about-edit", submission_id: "talk-about-edit",
      role: "user", text: "带着修改讨论", agent_run_id: "run-edit", turn_result: null,
      author_adoption_intent: {
        candidate_ref: "artifact:a", source_turn_ref: command.source_turn_ref,
        action_id: command.action_id, action_type: "discuss_candidate",
        author_edit: same ? payload : typeof edited === "string"
          ? { edited_content: edited.trim() }
          : { edited_items: [{ ...edited[0], body: "她离开了桥栏。" }, edited[1]] },
      },
    }];
    setServer(current);
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await result).toMatchObject({ followDiscussion: same });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("distinguishes a deferred handoff from an adoption and does not send another request", async () => {
    const { w, start } = setup();
    // 两种结果即便使用相同文案，也只有真正发起重议时才能切换到对话。
    const previous = WORKBENCH.adoptionDiscussionRequired;
    cleanup.push(() => Object.assign(WORKBENCH, { adoptionDiscussionRequired: previous }));
    Object.assign(WORKBENCH, { adoptionDiscussionRequired: WORKBENCH.adoptionDiscussionStarted });
    const result = start(action("a", "edit_then_accept"), new AbortController(), "作者编辑");
    expect(w.actionFrames()[0].payload).toMatchObject({
      action: { action_type: "edit_then_accept", payload: { edited_content: "作者编辑" } },
    });
    expect(w.actionFrames()[0].payload).not.toHaveProperty("action.discussion_submission_id");
    w.reply(0, "ok", {
      received: true, action_status: "discussion_required", duplicate: false,
      receipt_id: "receipt-deferred",
    });
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionDiscussionRequired,
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("recovers a lost handoff reply from the exact committed author submission without replay", async () => {
    const { w, client, start, setServer } = setup();
    const result = start(action("a"), new AbortController(), undefined, "message-review");
    w.disconnect();
    await Promise.resolve();
    const current = snapshot();
    current.transcript = [{
      id: "author-row", turn_id: "message-review", submission_id: "message-review",
      agent_run_id: "run-review", role: "user", text: "【候选操作】采纳：旧稿",
      author_adoption_intent: {
        candidate_ref: "artifact:a", source_turn_ref: "turn:a",
        action_id: "accept:a", action_type: "accept",
      },
      turn_result: null,
    }];
    setServer(current);
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionDiscussionStarted,
      followDiscussion: true,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("does not reconcile an unrelated author submission as a transferred adoption", async () => {
    const { w, client, start, setServer } = setup();
    const result = start(action("a"), new AbortController(), undefined, "message-review");
    w.disconnect();
    await Promise.resolve();
    const current = snapshot();
    current.transcript = [{
      id: "unrelated-row", turn_id: "message-review", submission_id: "message-review",
      agent_run_id: "unrelated-run", role: "user", text: "普通作者消息",
      turn_result: null,
    }];
    setServer(current);
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionUnknownNotice,
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("ends A on committed facts after lost connection, and late A cannot affect B", async () => {
    const { w, client, start, setServer } = setup();
    const first = start(action("a"));
    expect(w.actionFrames()).toHaveLength(1);
    w.disconnect();
    await Promise.resolve();
    expect(w.bindings.size).toBe(0);
    setServer(snapshot("ACCEPTED"));
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await first).toEqual({
      notice: WORKBENCH.adoptionAdoptedNotice,
      resolved: "adopted",
      followDiscussion: false,
    });
    const second = start(action("b", "discard"));
    w.reply(0, "timeout", {}); // an old transport callback cannot own the next wait
    setServer(snapshot("ACCEPTED", "DISCARDED"));
    w.reply(1, "ok", ack("discarded"));
    expect(await second).toEqual({
      notice: WORKBENCH.adoptionDiscardedNotice,
      resolved: "discarded",
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(2);
    expect(w.bindings.size).toBe(0);
  });

  it("can finish an actual edited decision on committed facts even when the reply never arrives", async () => {
    const { w, client, start, setServer } = setup();
    const editedContent = "作者原样\r\n修改。";
    const result = start(action("a", "edit_then_accept"), new AbortController(), editedContent);
    expect(w.actionFrames()[0].payload).toMatchObject({
      action: { action_type: "edit_then_accept", payload: { edited_content: editedContent } },
    });
    setServer(snapshot("EDITED_ACCEPTED"));
    await refreshSessionFacts(client, "w1");
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionEditedNotice,
      resolved: "adopted",
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(1);
    expect(w.bindings.size).toBe(0);
  });

  it("断线期间由其他保存完成的方案不能当作本次提交成功", async () => {
    const { w, client, start, setServer } = setup();
    const result = start(action("a"));
    const state = snapshot("ACCEPTED");
    state.inbox_resolved_adoptions[0].adopted_effect = { fulfilled_by: "other" };
    setServer(state);
    await refreshSessionFacts(client, "w1");
    expect(await result).toMatchObject({ resolved: "already_resolved", followDiscussion: false });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("a fresh still-pending fact after interruption is unknown, not a failure or a replay", async () => {
    const { w, client, start } = setup();
    const result = start(action("a"));
    w.disconnect();
    await Promise.resolve();
    w.rejoin();
    await refreshSessionFacts(client, "w1");
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionUnknownNotice,
      followDiscussion: false,
    });
    expect(w.actionFrames()).toHaveLength(1);
  });

  it("keeps explicit rejection distinct and releases an abandoned scope", async () => {
    const { w, start } = setup();
    const result = start(action("a"));
    w.reply(0, "error", { reason: "adoption_edit_unavailable" });
    expect(await result).toEqual({
      notice: WORKBENCH.adoptionEditRejected,
      followDiscussion: false,
    });
    const scope = new AbortController();
    const abandoned = start(action("b"), scope);
    scope.abort();
    expect(await abandoned).toBeNull();
    expect(w.bindings.size).toBe(0);
    w.reply(1, "ok", ack("adopted"));
    expect(w.actionFrames()).toHaveLength(2);
  });

  it.each([
    ["corrected", false, WORKBENCH.structureCorrectionSucceeded],
    ["slot_binding_stale", false, WORKBENCH.structureCorrectionFailureNotice("slot_binding_stale")],
    ["directory_first", false, WORKBENCH.structureCorrectionUnavailable],
    ["disconnected", false, WORKBENCH.structureCorrectionUnavailable],
    ["disconnected", true, WORKBENCH.structureCorrectionUnknown],
  ] as const)("移除空章后依据回执 %s 和原动作是否可用 %s 给出反馈", async (reply, offered, notice) => {
    const { w, client, start } = setup();
    const correction: StructureCorrectionAction = {
      action_id: "correct:c1",
      action_type: "remove_empty_chapter",
      target_ref: "chapter:c1",
      work_id: "w1",
      payload: { slot_ref: "slot:chapter:p1", owner_ref: "volume:v1", binding_revision: 1 },
    };
    const initial: TocData = {
      work_id: "w1",
      work_title: "作品",
      total_word_count: 0,
      known_chapter_positions: 1,
      unknown_volume_positions: 0,
      volumes: [
        {
          id: "v1",
          slot_ref: "slot:volume:v1",
          occupancy: "occupied",
          children_known: true,
          title: "卷",
          position_label: "第1卷",
          seq: 1,
          blueprint_text: "",
          chapters: [
            {
              id: "c1",
              slot_ref: "slot:chapter:p1",
              volume_ref: "volume:v1",
              occupancy: "occupied",
              title: "空章",
              position_label: "第1章",
              seq: 1,
              local_seq: 1,
              chapter_seq_complete: true,
              word_count: 0,
              has_prose: false,
              summary: null,
              plan_text: "",
              available_actions: [correction],
            },
          ],
        },
      ],
    };
    const options = workTocQuery(w.channel, "w1");
    w.setToc(initial);
    client.setQueryData(options.queryKey, initial);
    const observer = new QueryObserver(client, options);
    cleanup.push(observer.subscribe(() => {}));
    const result = start(correction);
    if (!offered) {
      w.setToc({
        ...initial,
        known_chapter_positions: 0,
        volumes: [{ ...initial.volumes[0], chapters: [] }],
      });
    }
    if (reply === "corrected") {
      w.reply(0, "ok", ack("corrected"));
    } else if (reply === "slot_binding_stale") {
      w.reply(0, "error", { reason: reply });
    } else if (reply === "directory_first") {
      // 目录通知可能先于操作回执。已结束的等待不能再被迟到的回执改成成功。
      await refreshWorkFacts(client, "w1");
      w.reply(0, "ok", ack("corrected"));
    } else {
      w.disconnect();
      await Promise.resolve();
      w.rejoin();
      await refreshWorkFacts(client, "w1");
    }
    expect(await result).toEqual({ notice, followDiscussion: false });
    expect(w.actionFrames()).toHaveLength(1);
  });
});
