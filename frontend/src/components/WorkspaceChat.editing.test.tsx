// Design: UI42 §4.4 / UI46 §6.1. Real Workbench callbacks; not native/browser acceptance.
import {
  harnessState as state,
  render,
  elements,
  nodeText,
  editor,
  editorFields,
  editorButton,
  openButton,
  ORIGINAL_OPENING,
  ORIGINAL_ENDING,
  editingTurn,
  startEditor,
  deliver,
} from "../test-support/workspaceChatTestHarness.test.fixture";
import { describe, expect, it } from "vitest";
import * as Dialog from "@radix-ui/react-dialog";
import { renderToStaticMarkup } from "react-dom/server";
import type { TurnResult } from "./WorkspaceChat";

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
});
