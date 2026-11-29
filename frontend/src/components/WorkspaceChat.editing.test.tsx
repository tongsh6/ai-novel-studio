// Design: UI42 §4.4 / UI46 §6.1. Real Workbench callbacks; not native/browser acceptance.
import {
  Children,
  isValidElement,
  type ComponentProps,
  type ReactElement,
  type ReactNode,
} from "react";
import { renderToStaticMarkup } from "react-dom/server";
import * as Dialog from "@radix-ui/react-dialog";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";
import { beforeEach, describe, expect, it, vi } from "vitest";
import type {
  AuthorActionSubmission,
  AuthorActionSubmissionResult,
} from "../lib/authorActionSubmission";
import type {
  SessionSearchHit,
  WorkSessionDto,
  WorkspaceResumeSnapshot,
  WorkspaceSessionSnapshot,
  WorkspaceSessionTranscriptPage,
} from "../lib/sessions";
import { authorQuestionQueryKey } from "../lib/sessions";
import { useAppStore } from "../lib/store";
import { WorkspaceChat, type ChatMessage, type TurnResult } from "./WorkspaceChat";

const state = vi.hoisted(() => ({
  messages: [] as ChatMessage[],
  calls: 0,
  refCalls: 0,
  collect: false,
  cells: new Map<number, unknown>(),
  refs: new Map<number, { current: unknown }>(),
  tree: null as ReactNode,
  client: null as QueryClient | null,
  deliveries: [] as Array<{
    submission: AuthorActionSubmission;
    resolve: (result: AuthorActionSubmissionResult | null) => void;
  }>,
  historyCalls: [] as unknown[][],
  effects: [] as Array<() => void | (() => void)>,
  resumes: [] as Array<(snapshot: WorkspaceResumeSnapshot) => void>,
  resolveSnapshot: null as ((snapshot: WorkspaceSessionSnapshot) => void) | null,
  resolvePage: null as ((page: WorkspaceSessionTranscriptPage) => void) | null,
}));
vi.mock("react", async (importOriginal) => {
  const actual = await importOriginal<typeof import("react")>();
  return {
    ...actual,
    useState: (initial: unknown) => {
      if (!state.collect) return actual.useState(initial);
      const index = state.calls++;
      const value = index === 0 ? state.messages : initial;
      if (!state.cells.has(index)) {
        state.cells.set(index, typeof value === "function" ? (value as () => unknown)() : value);
      }
      return [
        state.cells.get(index),
        (update: unknown) => {
          const previous = state.cells.get(index);
          state.cells.set(
            index,
            typeof update === "function"
              ? (update as (previous: unknown) => unknown)(previous)
              : update,
          );
        },
      ];
    },
    useEffect: (effect: () => void | (() => void), deps?: readonly unknown[]) => {
      if (!state.collect) return actual.useEffect(effect, deps);
      state.effects.push(effect);
    },
    useRef: (initial: unknown) => {
      if (!state.collect) return actual.useRef(initial);
      const index = state.refCalls++;
      if (!state.refs.has(index)) {
        // Supply the existing channel boundary; no editing-state slot is injected.
        state.refs.set(index, { current: index === 2 ? { topic: "editor-test" } : initial });
      }
      return state.refs.get(index)!;
    },
  };
});
vi.mock("@radix-ui/react-dialog", async (importOriginal) => {
  const actual = await importOriginal<typeof import("@radix-ui/react-dialog")>();
  return {
    ...actual,
    Portal: (props: ComponentProps<typeof actual.Portal>) => <>{props.children}</>,
  };
});
vi.mock("../lib/store", async (importOriginal) => {
  const actual = await importOriginal<typeof import("../lib/store")>();
  return {
    ...actual,
    // Server rendering otherwise always selects Zustand's startup snapshot.
    useAppStore: Object.assign(
      (selector: (value: ReturnType<typeof actual.useAppStore.getState>) => unknown) =>
        selector(actual.useAppStore.getState()),
      actual.useAppStore,
    ),
  };
});
vi.mock("../lib/authorActionSubmission", async (importOriginal) => {
  const actual = await importOriginal<typeof import("../lib/authorActionSubmission")>();
  return {
    ...actual,
    submitAndDeliverAuthorAction: (submission: AuthorActionSubmission) =>
      new Promise<AuthorActionSubmissionResult | null>((resolve) => {
        state.deliveries.push({ submission, resolve });
      }),
  };
});
vi.mock("../lib/sessions", async (importOriginal) => {
  const actual = await importOriginal<typeof import("../lib/sessions")>();
  return {
    ...actual,
    resumeWorkspace: () =>
      new Promise<WorkspaceResumeSnapshot>((resolve) => state.resumes.push(resolve)),
    getSessionSnapshot: (...args: Parameters<typeof actual.getSessionSnapshot>) =>
      new Promise<WorkspaceSessionSnapshot>((resolve) => {
        state.historyCalls.push(["snapshot", ...args]);
        state.resolveSnapshot = resolve;
      }),
    getSessionTranscriptPage: (...args: Parameters<typeof actual.getSessionTranscriptPage>) =>
      new Promise<WorkspaceSessionTranscriptPage>((resolve) => {
        state.historyCalls.push(["page", ...args]);
        state.resolvePage = resolve;
      }),
  };
});
function WorkspaceProbe() {
  state.collect = true;
  try {
    state.tree = WorkspaceChat();
    return state.tree;
  } finally {
    state.collect = false;
  }
}
function render(results: TurnResult[] = []) {
  if (!state.cells.has(0)) {
    state.messages = results.map((turnResult) => ({
      role: "assistant",
      text: turnResult.assistant_message?.text ?? "",
      turnId: turnResult.turn_id,
      turnResult,
    }));
  }
  state.calls = 0;
  state.refCalls = 0;
  state.effects = [];
  const client = state.client ?? new QueryClient({ defaultOptions: { queries: { retry: false } } });
  state.client = client;
  client.setQueryData(authorQuestionQueryKey(useAppStore.getState().context.workId, null), []);
  return renderToStaticMarkup(
    <QueryClientProvider client={client}>
      <WorkspaceProbe />
    </QueryClientProvider>,
  );
}
beforeEach(() => {
  state.messages = [];
  state.calls = 0;
  state.refCalls = 0;
  state.collect = false;
  state.cells.clear();
  state.refs.clear();
  state.tree = null;
  state.deliveries = [];
  state.historyCalls = [];
  state.effects = [];
  state.resumes = [];
  state.resolveSnapshot = null;
  state.resolvePage = null;
  state.client?.clear();
  state.client = null;
  useAppStore.setState(useAppStore.getInitialState(), true);
});

type EditNode = ReactElement<{
  children?: ReactNode;
  card?: { candidate_set_ref?: string };
  renderArtifactActions?: () => ReactNode;
  renderItemActions?: (item: Record<string, unknown>, index: number) => ReactNode;
  selectionMode?: boolean;
  open?: boolean;
  disabled?: boolean;
  value?: string;
  onClick?: () => void;
  onChange?: (event: { target: { value: string } }) => void;
  onOpenChange?: (open: boolean) => void;
  onOpenSearchHit?: (hit: SessionSearchHit) => void;
  onOpenSession?: (session: WorkSessionDto) => void;
}>;

function elements(tree: ReactNode = state.tree): EditNode[] {
  const found: EditNode[] = [];
  Children.forEach(tree, (node) => {
    if (!isValidElement<EditNode["props"]>(node)) return;
    found.push(node);
    if (node.props.children != null) found.push(...elements(node.props.children));
  });
  return found;
}

function nodeText(tree: ReactNode): string {
  return Children.toArray(tree)
    .map((node) =>
      isValidElement<{ children?: ReactNode }>(node)
        ? nodeText(node.props.children)
        : typeof node === "string" || typeof node === "number"
          ? String(node)
          : "",
    )
    .join("");
}

function editor(): EditNode {
  const dialogs = elements().filter((node) => node.type === Dialog.Root && node.props.open);
  expect(dialogs).toHaveLength(1);
  return dialogs[0];
}

function editorFields() {
  return elements(editor()).filter((node) => node.type === "textarea");
}

function editorButton(label: string) {
  const button = elements(editor()).find(
    (node) => node.type === "button" && nodeText(node.props.children) === label,
  );
  expect(button).toBeDefined();
  return button!;
}

function openButton(target: string) {
  const card = elements().find((node) => node.props.card?.candidate_set_ref === target);
  expect(card?.props.renderArtifactActions).toBeTypeOf("function");
  const buttons = elements(card!.props.renderArtifactActions!()).filter(
    (node) => node.type === "button" && nodeText(node.props.children).includes("修改后保存"),
  );
  expect(buttons).toHaveLength(1);
  return buttons[0];
}

const ORIGINAL_OPENING = "  甲段。\r\n\r\n保留原始空白。\n";
const ORIGINAL_ENDING = "题字 target_segment_ids 属于故事正文。\n末句。  ";

type RevisionScope = "target_segments" | "whole_chapter";

function editingTurn(scope: RevisionScope = "target_segments"): TurnResult {
  const pending = ["draft-a", "draft-b"].map((id) => {
    const targets = [id + "-PRIVATE-0", id + "-PRIVATE-2"];
    return {
      artifact_id: id,
      artifact_type: "prose_fragment",
      adoption_status: "TENTATIVE" as const,
      requires_adoption: true,
      payload: {
        modification_scope: scope,
        scope:
          scope === "target_segments"
            ? { kind: scope, target_segment_ids: targets }
            : { kind: scope },
        adoption_effect:
          scope === "target_segments"
            ? { mode: "replace_segments", target_segment_ids: targets }
            : { mode: "replace_scope" },
        items:
          scope === "whole_chapter"
            ? [
                {
                  item_id: id + "-whole",
                  title: "整章",
                  body: ORIGINAL_OPENING + "\n\n" + ORIGINAL_ENDING,
                  rationale: "整章修订。",
                },
              ]
            : [
                {
                  item_id: id + "-opening",
                  title: "开端",
                  body: ORIGINAL_OPENING,
                  rationale: "收束重复。",
                  target_segment_ids: [targets[0]],
                },
                {
                  item_id: id + "-ending",
                  title: "结尾",
                  body: ORIGINAL_ENDING,
                  rationale: "保留末句。",
                  target_segment_ids: [targets[1]],
                },
              ],
      },
    };
  });
  return {
    schema_version: "3.0-draft",
    turn_id: "turn-edit",
    phase: "completed",
    status: "completed",
    next_action: "continue",
    assistant_message: { text: "两份独立候选，请分别决定。" },
    adoption_state: { pending, resolved: [] },
    ui_cards: pending.map((entry) => ({
      card_type: "candidate_set" as const,
      candidate_set_ref: entry.artifact_id,
      artifact_refs: [entry.artifact_id],
      artifact_type: "prose_fragment",
      items: entry.payload.items,
    })),
    available_actions: pending.map((entry) => ({
      action_id: "edit-" + entry.artifact_id,
      action_type: "edit_then_accept",
      target_ref: entry.artifact_id,
      enabled: true,
      idempotency_key: "key-" + entry.artifact_id,
    })),
  };
}

function startEditor(scope: RevisionScope = "target_segments") {
  const value = editingTurn(scope);
  render([value]);
  openButton("draft-a").props.onClick!();
  render([value]);
  return value;
}

async function deliver(status: "failed" | "duplicate") {
  const pending = state.deliveries[0];
  pending.submission.effects.settle();
  pending.resolve(
    status === "duplicate"
      ? { status, response: { received: true, action_status: "accepted", duplicate: true } }
      : { status },
  );
  await new Promise<void>((resolve) => setTimeout(resolve, 0));
}

describe("D2 WorkspaceChat world adoption units", () => {
  it("binds the edited world item to its actual server pending identity, not another set's same item id", async () => {
    const items = [
      { item_id: "same", title: "血脉", body: "只有血脉者可施法。" },
      { item_id: "other", title: "契约", body: "人人可以签订契约。" },
    ];
    const unrelated = { item_id: "same", title: "外部候选", body: "不同工具结果。" };
    const pending = [
      {
        artifact_id: "unrelated-set",
        artifact_type: "world_setting",
        adoption_status: "TENTATIVE" as const,
        requires_adoption: true,
        payload: { items: [unrelated] },
      },
      ...items.map((item) => ({
        artifact_id: "world-set::" + item.item_id,
        artifact_type: "world_setting",
        adoption_status: "TENTATIVE" as const,
        requires_adoption: true,
        payload: { items: [item] },
      })),
    ];
    const value: TurnResult = {
      ...editingTurn(),
      adoption_state: { pending, resolved: [] },
      ui_cards: [
        {
          card_type: "candidate_set",
          candidate_set_ref: "unrelated-set",
          artifact_type: "world_setting",
          artifact_refs: ["unrelated-set"],
          items: [unrelated],
        },
        {
          card_type: "candidate_set",
          candidate_set_ref: "world-set",
          artifact_type: "world_setting",
          artifact_refs: ["world-set::same", "world-set::other"],
          items,
        },
      ],
      available_actions: pending.map((entry) => ({
        action_id: "edit-" + entry.artifact_id,
        action_type: "edit_then_accept",
        target_ref: entry.artifact_id,
        enabled: true,
        idempotency_key: "key-" + entry.artifact_id,
      })),
    };
    render([value]);
    const card = elements().find((node) => node.props.card?.candidate_set_ref === "world-set");
    expect(card?.props.selectionMode).toBe(true);
    expect(card?.props.renderArtifactActions).toBeUndefined();
    const buttons = elements(card!.props.renderItemActions!(items[1], 1));
    const edit = buttons.find((node) => node.type === "button");
    expect(edit?.key).toBe("edit-world-set::other");
    edit!.props.onClick!();
    render([value]);
    expect(editorFields()).toHaveLength(1);
    expect(editorFields()[0].props.value).toBe(items[1].body);
    editorFields()[0].props.onChange!({ target: { value: "作者确定的契约设定。" } });
    render([value]);
    editorButton("保存修改后的版本").props.onClick!();
    expect(state.deliveries).toHaveLength(1);
    expect(state.deliveries[0].submission.action.target_ref).toBe("world-set::other");
    expect(state.deliveries[0].submission.action.payload).toEqual({
      edited_content: "作者确定的契约设定。",
    });
    await deliver("duplicate");
  });
});

describe("AC01 current pending authorization", () => {
  it("the old candidate card is historical; only the reoffered source can save after cancellation", () => {
    const original = editingTurn();
    const entry = original.adoption_state!.pending[0];
    const cancelled: TurnResult = {
      ...original,
      turn_id: "turn-cancel",
      parent_turn_id: "turn-confirm",
      status: "cancelled",
      phase: "cancelled",
      assistant_message: { text: "已取消，草稿保留" },
      adoption_state: { pending: [{ ...entry, source_turn_ref: "turn-cancel" }], resolved: [] },
      ui_cards: [original.ui_cards![0]],
      available_actions: [
        {
          action_id: "retry-edit",
          action_type: "edit_then_accept",
          target_ref: entry.artifact_id,
          source_turn_ref: "turn-cancel",
          idempotency_key: "retry-key",
          enabled: true,
        },
      ],
    };
    render([original, cancelled]);
    const cards = elements().filter((node) => node.props.card?.candidate_set_ref === "draft-a");
    expect(cards).toHaveLength(2);
    expect(cards[0].props.renderArtifactActions).toBeUndefined();
    const button = elements(cards[1].props.renderArtifactActions!()).find(
      (node) => node.type === "button",
    );
    expect(button?.key).toBe("retry-edit");
    button!.props.onClick!();
    render([original, cancelled]);
    editorButton("保存修改后的版本").props.onClick!();
    expect(state.deliveries[0].submission.action.source_turn_ref).toBe("turn-cancel");
    expect(state.deliveries[0].submission.action.idempotency_key).toBe("retry-key");
  });

  it("a delivered business failure is not a saved edit", async () => {
    const original = startEditor();
    editorFields()[0].props.onChange!({ target: { value: "作者编辑不能丢。" } });
    render([original]);
    editorButton("保存修改后的版本").props.onClick!();
    state.deliveries[0].submission.effects.settle();
    state.deliveries[0].resolve({
      status: "accepted",
      response: { received: true, action_status: "failed" },
    });
    await new Promise<void>((resolve) => setTimeout(resolve, 0));
    render([original]);
    expect(editorFields()[0].props.value).toBe("作者编辑不能丢。");
    expect(renderToStaticMarkup(editor())).toContain("你的编辑内容已保留");
  });
});

describe("AC01 author-visible actual adoption effect", () => {
  it.each([
    ["target_segments", "替换指定片段", "未列出的正文保持原样"],
    ["whole_chapter", "替换本章正文", "完整的章节候选"],
  ] as const)("discloses %s before the ordinary save action", (scope, effect, detail) => {
    const value = editingTurn(scope);
    value.available_actions!.push({
      action_id: "accept-draft-a",
      action_type: "accept",
      target_ref: "draft-a",
      enabled: true,
      idempotency_key: "accept-key-draft-a",
    });
    const before = JSON.stringify(value);
    render([value]);
    const card = elements().find((node) => node.props.card?.candidate_set_ref === "draft-a");
    const actions = card!.props.renderArtifactActions!();
    const html = renderToStaticMarkup(<>{actions}</>);
    expect(nodeText(actions)).toContain(effect);
    expect(nodeText(actions)).toContain(detail);
    expect(html).not.toContain("PRIVATE");
    expect(html).not.toContain("draft-a-opening");
    expect(JSON.stringify(value)).toBe(before);
    const save = elements(actions).find(
      (node) => node.type === "button" && node.key === "accept-draft-a",
    );
    expect(save).toBeDefined();
    save!.props.onClick!();
    expect(state.deliveries[0].submission.action).toEqual({
      source_turn_ref: "turn-edit",
      action_id: "accept-draft-a",
      action_type: "accept",
      target_ref: "draft-a",
      idempotency_key: "accept-key-draft-a",
    });
  });

  it("discloses replacement of a saved setting in both the action area and edit dialog", () => {
    const value = editingTurn();
    const artifact = value.adoption_state!.pending[0];
    artifact.artifact_type = "world_setting";
    artifact.payload = {
      items: [{ item_id: "setting-one", title: "契约规则", body: "契约仅由本人签订。" }],
      revision_of: "as-old-setting",
      supersedes_ref: "memory:PRIVATE-OLD",
      revision_target_status: "ACCEPTED",
    };
    value.adoption_state!.pending = [artifact];
    value.adoption_state!.resolved = [
      {
        artifact_id: "as-old-setting",
        artifact_type: "world_setting",
        adoption_status: "ACCEPTED",
        adopted_state_ref: "memory:PRIVATE-OLD",
        requires_adoption: false,
        payload: {
          items: [{ item_id: "old-setting", title: "契约规则", body: "契约可由代理人签订。" }],
        },
      },
    ];

    value.ui_cards = [
      {
        card_type: "candidate_set",
        candidate_set_ref: artifact.artifact_id,
        artifact_refs: [artifact.artifact_id],
        artifact_type: artifact.artifact_type,
        items: artifact.payload.items as Array<Record<string, unknown>>,
      },
    ];
    value.available_actions = value.available_actions!.filter(
      (a) => a.target_ref === artifact.artifact_id,
    );
    value.available_actions.push({
      action_id: "accept-draft-a",
      action_type: "accept",
      target_ref: artifact.artifact_id,
      enabled: true,
      idempotency_key: "accept-key-draft-a",
    });
    render([value]);
    const card = elements().find((node) => node.props.card?.candidate_set_ref === "draft-a");
    expect(nodeText(card!.props.renderArtifactActions!())).toContain("替代原已采纳设定");
    expect(nodeText(card!.props.renderArtifactActions!())).toContain("契约可由代理人签订。");
    openButton("draft-a").props.onClick!();
    render([value]);
    expect(nodeText(editor())).toContain("旧版本保留为历史版本");
    expect(nodeText(editor())).toContain("契约可由代理人签订。");
    expect(renderToStaticMarkup(editor())).not.toContain("PRIVATE-OLD");
    expect(editorFields()[0].props.value).toBe("契约仅由本人签订。");
  });
});

describe("WorkspaceChat scoped prose editing ownership", () => {
  it("opens separate body fields for one proposal without exposing its machine bindings", () => {
    const value = startEditor();
    const original = JSON.stringify(value);
    expect(editorFields().map((node) => node.props.value)).toEqual([
      ORIGINAL_OPENING,
      ORIGINAL_ENDING,
    ]);
    const html = renderToStaticMarkup(editor());
    expect(html).toContain("开端");
    expect(html).toContain("结尾");
    expect(html).toContain("题字 target_segment_ids 属于故事正文。");
    expect(html).not.toContain("PRIVATE");
    expect(html).not.toContain("draft-a-opening");
    expect(html).not.toContain('type="radio"');
    expect(
      elements(editor()).filter(
        (node) => node.type === "button" && nodeText(node.props.children) === "保存修改后的版本",
      ),
    ).toHaveLength(1);
    expect(JSON.stringify(value)).toBe(original);
  });

  it.each(["target_segments", "whole_chapter"] as const)(
    "submits one %s proposal with exact body bytes",
    async (scope) => {
      const value = startEditor(scope);
      expect(editorFields()).toHaveLength(scope === "whole_chapter" ? 1 : 2);
      editorFields()[0].props.onChange!({ target: { value: "  改写甲。\n\n新段。\n " } });
      render([value]);
      editorButton("保存修改后的版本").props.onClick!();
      expect(state.deliveries).toHaveLength(1);
      expect(state.deliveries[0].submission.action).toEqual({
        source_turn_ref: "turn-edit",
        action_id: "edit-draft-a",
        action_type: "edit_then_accept",
        target_ref: "draft-a",
        idempotency_key: "key-draft-a",
        payload: {
          edited_items:
            scope === "whole_chapter"
              ? [{ item_id: "draft-a-whole", body: "  改写甲。\n\n新段。\n " }]
              : [
                  { item_id: "draft-a-opening", body: "  改写甲。\n\n新段。\n " },
                  {
                    item_id: "draft-a-ending",
                    body: "题字 target_segment_ids 属于故事正文。\n末句。  ",
                  },
                ],
        },
      });
      await deliver("duplicate");
      render([value]);
      expect(elements().filter((node) => node.type === Dialog.Root && node.props.open)).toEqual([]);
    },
  );

  it("rejects an existing invalid two-item whole proposal without inventing an editable merged body", () => {
    const value = editingTurn("whole_chapter");
    const items = value.adoption_state!.pending[0].payload.items as Array<Record<string, unknown>>;
    items.push({ ...items[0], item_id: "other-whole", body: "另一份整章替换稿。" });
    const original = JSON.stringify(value);
    render([value]);
    openButton("draft-a").props.onClick!();
    render();
    expect(elements().filter((node) => node.type === Dialog.Root && node.props.open)).toEqual([]);
    expect(state.deliveries).toHaveLength(0);
    expect(JSON.stringify(value)).toBe(original);
  });

  it("retains every failed edit, then cancels and reopens from the original candidate", async () => {
    const value = startEditor();
    expect(editorFields()).toHaveLength(2);
    editorFields()[0].props.onChange!({ target: { value: "  作者的新开端。\n " } });
    render([value]);
    editorFields()[1].props.onChange!({ target: { value: "\n作者的新结尾。  " } });
    render([value]);
    editorButton("保存修改后的版本").props.onClick!();
    await deliver("failed");
    render([value]);
    expect(editorFields().map((node) => node.props.value)).toEqual([
      "  作者的新开端。\n ",
      "\n作者的新结尾。  ",
    ]);
    expect(renderToStaticMarkup(editor())).toContain("你的编辑内容已保留");
    editorButton("取消").props.onClick!();
    render([value]);
    openButton("draft-a").props.onClick!();
    render([value]);
    expect(editorFields().map((node) => node.props.value)).toEqual([
      ORIGINAL_OPENING,
      ORIGINAL_ENDING,
    ]);
    expect(state.deliveries).toHaveLength(1);
  });

  it("blocks controlled dismissal and a queued other-target opener during submission", async () => {
    const value = startEditor();
    const openOther = openButton("draft-b").props.onClick!;
    editorFields()[0].props.onChange!({ target: { value: "A 的提交正文。" } });
    render([value]);
    editorButton("保存修改后的版本").props.onClick!();
    render([value]);
    expect(editorButton("取消").props.disabled).toBe(true);
    expect(editorButton("保存修改后的版本").props.disabled).toBe(true);
    editor().props.onOpenChange!(false);
    openOther();
    render([value]);
    expect(editorFields()[0].props.value).toBe("A 的提交正文。");
    expect(state.deliveries).toHaveLength(1);
    await deliver("failed");
  });

  it.each(["target_segments", "whole_chapter"] as const)(
    "rejects invalid item mapping for %s without opening a flat editor",
    (scope) => {
      const value = editingTurn(scope);
      const items = value.adoption_state!.pending[0].payload.items as Array<
        Record<string, unknown>
      >;
      const first = items[0];
      if (scope === "target_segments") {
        delete first.target_segment_ids;
      } else {
        first.target_segment_ids = null;
      }
      render([value]);
      openButton("draft-a").props.onClick!();
      render();
      expect(elements().filter((node) => node.type === Dialog.Root && node.props.open)).toEqual([]);
      expect(state.deliveries).toHaveLength(0);
    },
  );

  it.each(["failed", "duplicate"] as const)(
    "keeps the edit locked through early settle until the %s delivery is terminal",
    async (status) => {
      const value = startEditor();
      const openOther = openButton("draft-b").props.onClick!;
      editorFields()[0].props.onChange!({ target: { value: "A 的未完成提交。" } });
      render([value]);
      editorButton("保存修改后的版本").props.onClick!();
      const pending = state.deliveries[0];
      // Settling transport is not the final delivery consumed by the editing Dialog.
      pending.submission.effects.settle();
      render([value]);
      expect(editorButton("取消").props.disabled).toBe(true);
      editorButton("取消").props.onClick!();
      openOther();
      render([value]);
      expect(editorFields()[0].props.value).toBe("A 的未完成提交。");
      pending.resolve(
        status === "duplicate"
          ? { status, response: { received: true, action_status: "accepted", duplicate: true } }
          : { status },
      );
      await new Promise<void>((resolve) => setTimeout(resolve, 0));
      render([value]);
      if (status === "failed") {
        expect(editorFields()[0].props.value).toBe("A 的未完成提交。");
        expect(renderToStaticMarkup(editor())).toContain("你的编辑内容已保留");
        editorButton("取消").props.onClick!();
        render([value]);
      } else {
        expect(elements().filter((node) => node.type === Dialog.Root && node.props.open)).toEqual(
          [],
        );
      }
      openButton("draft-b").props.onClick!();
      render([value]);
      expect(editorFields().map((node) => node.props.value)).toEqual([
        ORIGINAL_OPENING,
        ORIGINAL_ENDING,
      ]);
      expect(renderToStaticMarkup(editor())).not.toContain("你的编辑内容已保留");
      expect(state.deliveries).toHaveLength(1);
    },
  );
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
