// Shared test-only Workbench callback harness for scoped editing and history recovery.
// It is not a native/browser acceptance driver.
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
import { beforeEach, expect, vi } from "vitest";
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
import { WorkspaceChat, type ChatMessage, type TurnResult } from "../components/WorkspaceChat";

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
export const harnessState = state;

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
export function render(results: TurnResult[] = []) {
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

export function elements(tree: ReactNode = state.tree): EditNode[] {
  const found: EditNode[] = [];
  Children.forEach(tree, (node) => {
    if (!isValidElement<EditNode["props"]>(node)) return;
    found.push(node);
    if (node.props.children != null) found.push(...elements(node.props.children));
  });
  return found;
}

export function nodeText(tree: ReactNode): string {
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

export function editor(): EditNode {
  const dialogs = elements().filter((node) => node.type === Dialog.Root && node.props.open);
  expect(dialogs).toHaveLength(1);
  return dialogs[0];
}

export function editorFields() {
  return elements(editor()).filter((node) => node.type === "textarea");
}

export function editorButton(label: string) {
  const button = elements(editor()).find(
    (node) => node.type === "button" && nodeText(node.props.children) === label,
  );
  expect(button).toBeDefined();
  return button!;
}

export function openButton(target: string) {
  const card = elements().find((node) => node.props.card?.candidate_set_ref === target);
  expect(card?.props.renderArtifactActions).toBeTypeOf("function");
  const buttons = elements(card!.props.renderArtifactActions!()).filter(
    (node) => node.type === "button" && nodeText(node.props.children).includes("修改后保存"),
  );
  expect(buttons).toHaveLength(1);
  return buttons[0];
}

export const ORIGINAL_OPENING = "  甲段。\r\n\r\n保留原始空白。\n";
export const ORIGINAL_ENDING = "题字 target_segment_ids 属于故事正文。\n末句。  ";

type RevisionScope = "target_segments" | "whole_chapter";

export function editingTurn(scope: RevisionScope = "target_segments"): TurnResult {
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

export function startEditor(scope: RevisionScope = "target_segments") {
  const value = editingTurn(scope);
  render([value]);
  openButton("draft-a").props.onClick!();
  render([value]);
  return value;
}

export async function deliver(status: "failed" | "duplicate") {
  const pending = state.deliveries[0];
  pending.submission.effects.settle();
  pending.resolve(
    status === "duplicate"
      ? { status, response: { received: true, action_status: "accepted", duplicate: true } }
      : { status },
  );
  await new Promise<void>((resolve) => setTimeout(resolve, 0));
}
