import { describe, it, expect, vi } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";
import { createElement } from "react";
import { AdoptionCards } from "./AdoptionCards";
import { AdoptionEditor } from "./AdoptionEditor";
import { AdoptionDecisionInbox } from "./AdoptionDecisionInbox";
import { AdoptionInboxEntrySchema, type AdoptionInboxEntry } from "../../lib/schemas";

const candidate: AdoptionInboxEntry = {
  artifact_id: "art-1",
  decision_group_ref: "artifact:art-1",
  artifact_type: "prose_fragment",
  title: "第一章 寒夜",
  adoption_status: "TENTATIVE",
  requires_adoption: true,
  source_interaction_id: "row-1",
  source_session_id: "session-1",
  source_turn_ref: "turn-1",
  source_delivered_at: "2026-12-11T04:32:49.109729Z",
  payload: { schema_version: "prose-candidate/v3", mode: "create", body: "雪落无声。" },
  available_actions: [
    {
      action_id: "real-accept",
      action_type: "accept",
      enabled: true,
      source_turn_ref: "turn-1",
      target_ref: "art-1",
    },
  ],
};

function markup(entries: AdoptionInboxEntry[], readOnly = false, compact = false) {
  return renderToStaticMarkup(
    createElement(AdoptionCards, { entries, readOnly, compact, onAction: vi.fn() }),
  );
}

describe("AdoptionCards", () => {
  it("正文交付在对话只留原件入口，未发审阅与活跃操作留给底部问答", () => {
    const html = renderToStaticMarkup(createElement(AdoptionCards, {
      entries: [{...candidate, draft_number: 1}], onReview:vi.fn(), onAction:vi.fn(),
    }));
    expect(html).toContain("查看原稿");
    expect(html).not.toContain("雪落无声。");
    expect(html).not.toContain("采纳</button>");
  });
  it("已由正式修改满足的方案显示实际处理来源，无需重复采纳", () => {
    const entry = AdoptionInboxEntrySchema.parse({
      ...candidate, artifact_type: "work_profile", title: "全书规划",
      payload: { planned_volumes: 2 }, adoption_status: "ACCEPTED",
      adopted_effect: {kind: "work_profile", fulfilled_by: "saved-record"},
      available_actions: [],
    });
    const html = markup([entry]);
    expect(html).toContain("已随创作采纳");
    expect(html).toContain("已保存的作品资料");
    expect(html).not.toContain("saved-record");
    expect(html).not.toMatch(/<button[^>]*>采纳/);
  });
  it("档案中的长概况完整披露规划值和单位，未给出的值不补造", () => {
    const entry = { ...candidate, artifact_type: "work_profile", title: "全书规划",
      payload: { premise: "伞柄上的字。".repeat(45), planned_volumes: 3, serial_form: "分卷连载" } };
    const html = markup([entry], false, true);
    expect(html).toContain("3 卷");
    expect(html).toContain("分卷连载");
    expect(html).not.toContain("目标篇幅");
    expect(markup([{...entry, payload: {target_length: 180000}}])).toContain("180,000 字");
  });
  it("shows an application-generated formatting preview without granting text editing", () => {
    const html = markup([{
      ...candidate,
      payload: {
        schema_version: "prose-candidate/v3", mode: "format_only",
        line_break_changes: [{ boundary_id: "f1", lines: 2 }],
        formatting_preview: "雪落无声。\r\n\r\n灯亮了。",
        preview_hash: "source-bound-preview",
      },
      available_actions: candidate.available_actions,
    }]);
    expect(html).toContain("排版预览（应用生成）");
    expect(html).toContain("雪落无声。");
    expect(html).toContain("灯亮了。");
    expect(html).toContain("全部字句和其他位置保持原样");
    expect(html).not.toContain("修改后采纳");
  });

  it("shows the explicit adopted solution choice and preserves the closed original", () => {
    const solution = {
      artifact_ref: "artifact:new", title: "新方案", decision_ref: "interaction:adopted",
      source_delivered_at: "2026-12-11T12:00:00Z",
    };
    const close = {
      action_id: "close_candidate:art-1", action_type: "close_candidate" as const,
      target_ref: candidate.artifact_id, source_turn_ref: candidate.source_turn_ref,
      enabled: true as const, solution,
    };
    expect(markup([{ ...candidate, available_actions: [...candidate.available_actions, close] }]))
      .toContain("结束原事项");
    const closed: AdoptionInboxEntry = {
      ...candidate, attention_reason: "author_resolved_by_successor",
      author_attention: {
        action_id: close.action_id, action_type: "close_candidate", deferred: false,
        revision: 1, decision_ref: "interaction:closure", session_id: "session-1", solution,
      },
      available_actions: [{
        action_id: "discuss_candidate:art-1", action_type: "discuss_candidate",
        target_ref: candidate.artifact_id, source_turn_ref: candidate.source_turn_ref, enabled: true,
      }],
    };
    const html = markup([closed]);
    expect(html).toContain("事项已结束");
    expect(html).toContain("新方案");
    expect(html).toContain("雪落无声。");
    expect(html).toContain("重新讨论");
    expect(html).not.toContain("创建本章正文。");
    expect(html.match(/<button\b/g)).toHaveLength(1);
  });

  it("separates author-deferred candidates from historical references and preserves their actual actions", () => {
    const deferred: AdoptionInboxEntry = {
      ...candidate,
      artifact_id: "paused",
      decision_group_ref: "artifact:paused",
      attention_reason: "author_deferred",
      title: "待以后处理",
      payload: { body: "仍然保留的原稿。" },
      available_actions: [{
        action_id: "resume_candidate:paused:interaction:real",
        action_type: "resume_candidate", target_ref: "paused",
        source_turn_ref: candidate.source_turn_ref, enabled: true,
      }],
    };
    const html = renderToStaticMarkup(createElement(AdoptionDecisionInbox, {
      entries: [candidate, deferred], onAction: vi.fn(), compact: true,
    }));
    expect(html).toContain("已暂缓（1 份）");
    expect(html).toContain("已暂缓 · 尚未采纳");
    expect(html).toContain("恢复待处理");
    expect(html).toContain("仍然保留的原稿。");
    expect(html).not.toContain("历史参考（1 份）");
    expect(markup([deferred], true)).not.toContain("<button");
  });

  it("groups actual revision siblings without hiding independent decisions and keeps occupied references discussion-only", () => {
    const sibling: AdoptionInboxEntry = {
      ...candidate,
      artifact_id: "art-sibling",
      title: "第一章 寒夜（修订稿）",
      payload: { ...candidate.payload, body: "独立修订稿。" },
      available_actions: [{ ...candidate.available_actions[0], action_id: "accept:art-sibling", target_ref: "art-sibling" }],
    };
    const independent: AdoptionInboxEntry = {
      ...candidate, artifact_id: "art-independent", decision_group_ref: "artifact:art-independent",
      payload: { ...candidate.payload, body: "同名独立创意。" },
    };
    const historical: AdoptionInboxEntry = {
      ...candidate, artifact_id: "art-old", decision_group_ref: "artifact:art-old",
      title: "旧稿参考", attention_reason: "prose_creation_target_occupied",
      payload: { ...candidate.payload, body: "旧稿仍保留。" },
      available_actions: [{
        action_id: "discuss_candidate:art-old", action_type: "discuss_candidate",
        source_turn_ref: "turn-1", target_ref: "art-old", enabled: true,
      }],
    };
    const html = renderToStaticMarkup(createElement(AdoptionDecisionInbox, {
      entries: [candidate, sibling, independent, historical], onAction: vi.fn(), compact: true,
    }));
    expect(html).toContain("第一章 寒夜（2 个版本）");
    expect(html).toContain("独立修订稿。");
    expect(html).toContain("同名独立创意。");
    expect(html).toContain("历史参考（1 份）");
    expect(html).toContain("旧稿仍保留。");
    const collapsed = [...html.matchAll(/<details(?![^>]*\bopen\b)[^>]*><summary>([^<]+)/g)];
    expect(collapsed.map((match) => match[1])).toEqual(["第一章 寒夜（2 个版本）", "历史参考（1 份）"]);
    expect(html).not.toContain("（1 个版本）");
    expect(html).toMatch(/<details open=""><summary hidden=""><\/summary>[^]*?同名独立创意。/);
    const reference = markup([historical]);
    expect(reference).toContain("历史参考 · 尚未采纳");
    expect(reference).toContain("重新讨论");
    expect(reference).not.toContain("创建本章正文。");
    expect(reference.match(/<button\b/g)).toHaveLength(1);
  });

  it("同名分组折叠时可以从各自的稿件开头分辨", () => {
    const entries = ["她把铜钱递过去。", "她看见了一只纸船。"].flatMap((body, group) =>
      [body, "另一版。"].map((text, version) => ({
        ...candidate,
        artifact_id: "art-" + group + "-" + version,
        decision_group_ref: "artifact:art-" + group + "-0",
        payload: { ...candidate.payload, body: text },
      })),
    );
    const html = renderToStaticMarkup(createElement(AdoptionDecisionInbox, { entries }));
    const summaries = [...html.matchAll(/<summary>(.*?)<\/summary>/g)];
    expect(summaries).toHaveLength(2);
    expect(summaries[0][1]).toContain("她把铜钱递过去。");
    expect(summaries[1][1]).toContain("她看见了一只纸船。");
  });

  it("可以展开上一个版本，讨论中顺带出现的想法单列", () => {
    const parent = { ...candidate, title: "阿芦", artifact_type: "character_seed",
      payload: { summary: "她欠一笔旧债。", mode: "create" } };
    const source = { artifact_ref: "artifact:" + parent.artifact_id, title: parent.title,
      source_delivered_at: parent.source_delivered_at };
    const versions = ["替父还债。", "她欠的是一条命。"].map((summary, i) => ({
      ...parent, artifact_id: "draft-" + i, payload: { summary, mode: "create" }, revision_source: source,
    }));
    const related = { ...parent, artifact_id: "other", decision_group_ref: "artifact:other",
      payload: { summary: "她会吹骨笛。", mode: "create" }, discussion_source: source };
    const html = renderToStaticMarkup(createElement(AdoptionDecisionInbox, {
      entries: [...versions, related], draftSources: new Map([[source.artifact_ref, parent]]),
    }));
    expect(html).toContain("从同一稿改出的 2 种写法");
    expect(html).toContain("修订自《阿芦》");
    expect(html).toContain("她欠一笔旧债。");
    expect(html).toContain("讨论《阿芦》时提出，单独考虑");
    expect(html).not.toContain("3 个版本");
  });

  it("追问后只有作者能决定是否一起比较，原件仍可对照", () => {
    const item = AdoptionInboxEntrySchema.parse({
      ...candidate,
      comparison_source: { artifact_ref: "artifact:prior", title: "阿芦" },
      available_actions: [{
        ...candidate.available_actions[0], action_type: "join_revision", action_id: "link",
      }],
    });
    const html = markup([item]);
    expect(html).toContain("一起比较");
    expect(html).toContain("可对照《阿芦》");
    expect(html).not.toContain("修订自");
    expect(markup([item], true)).not.toContain("<button");
  });

  it("人物提案之后规则变化，先说明还要讨论，作者仍能修改小传", () => {
    const old = AdoptionInboxEntrySchema.parse({
      ...candidate, artifact_type: "character_seed", title: "阿芦",
      payload: { name: "阿芦", mode: "create", summary: "她还欠着一条命。" },
      available_actions: ["accept", "edit_then_accept"].map((action_type) => ({
        ...candidate.available_actions[0], action_type, action_id: action_type + ":art-1",
        discussion_reason: "formal_context_basis_changed", changed_scopes: ["rules", "prose"],
      })),
    });
    const html = markup([old]);
    expect(html).toContain("正文");
    expect(html).toContain("设定");
    expect(html).toContain("重新讨论");
    expect(html).toContain("先修改再讨论");
    expect(html).not.toContain("修改后采纳");
    expect(html).not.toContain("将新建人物");
    expect(html).not.toContain(">采纳</button>");
    expect(markup([old], true)).not.toContain("<button");
    const pending = renderToStaticMarkup(createElement(AdoptionCards, {
      entries: [old], onAction: vi.fn(),
      editing: { draftFor: () => undefined, change: vi.fn(), discussionBlock: "这轮正在等你回答" },
    }));
    expect(pending).toMatch(/<button[^>]*disabled[^>]*>重新讨论<\/button>/);
    expect(pending).not.toMatch(/<button[^>]*disabled[^>]*>[^]*?先修改再讨论/);
  });

  it("正文版本变化时保留原稿和重议入口，撤下原来的写入承诺", () => {
    const older = AdoptionInboxEntrySchema.parse({
      ...candidate,
      payload: { ...candidate.payload, mode: "append" },
      available_actions: [{
        ...candidate.available_actions[0],
        action_type: "discuss_candidate",
        action_id: "discuss_candidate:art-1",
        discussion_reason: "prose_base_changed",
      }],
    });
    const html = markup([older]);
    expect(html).toContain("雪落无声。");
    expect(html).toContain("待重新讨论");
    expect(html).toContain("原稿所依据的正文版本");
    expect(html).toContain(">重新讨论</button>");
    expect(html).not.toContain("追加到当前正文末尾");
    expect(html).not.toContain(">采纳</button>");
    expect(html).not.toContain("修改后采纳");
    expect(markup([older], true)).not.toContain("<button");

    const editing = (discussionBlock: string | null) => renderToStaticMarkup(createElement(AdoptionCards, {
      entries: [older], onAction: vi.fn(),
      editing: { draftFor: () => "她收起了船票。", change: vi.fn(), discussionBlock },
    }));
    const ready = editing(null);
    expect(ready).toContain("她收起了船票。");
    expect(ready).toContain("带着修改讨论");
    expect(ready).not.toContain("保存修改并采纳");
    expect(ready).not.toContain("disabled");
    const waiting = editing("这轮创作还没结束");
    expect(waiting).toContain("这轮创作还没结束");
    expect(waiting).toContain("她收起了船票。");
    expect(waiting).toMatch(/<button[^>]*disabled[^>]*>[^]*?带着修改讨论/);
    expect(waiting).not.toContain("readOnly");
  });

  it("编辑中的原句只在仍有修改权限时可以提交，失去资格后仍可复制", () => {
    const props = {
      draft: "芦花里传来她的乳名。",
      items: null,
      onChange: vi.fn(),
      actionInProgress: false,
      busy: false,
    };
    const editing = renderToStaticMarkup(createElement(AdoptionEditor, { ...props, onSave: vi.fn() }));
    expect(editing).toContain(props.draft);
    expect(editing).toContain("保存修改并采纳");
    expect(editing).not.toContain("disabled");
    expect(editing).not.toContain("readOnly");
    expect(editing).not.toContain("尚未提交的修改");

    const retained = renderToStaticMarkup(createElement(AdoptionEditor, props));
    expect(retained).toContain(props.draft);
    expect(retained).toContain("readOnly");
    expect(retained).toContain("尚未提交的修改");
    expect(retained).toContain("取消编辑");
    expect(retained).not.toContain("保存修改并采纳");
  });

  it("局部编辑按原修改范围判断能否保存，允许删掉纯分隔，不能把改字变成换段", () => {
    const items = [
      { item_id: "word", scene_seq: 1, target_segment_refs: ["t1"], operation: "replace_text" as const, before: "她低头。", body: "她停住。" },
      { item_id: "gap", scene_seq: 1, target_segment_refs: ["b1"], operation: "replace_range" as const, before: "\n\n", body: "" },
    ];
    const editor = (text: string, before = "\n\n", body = "") => renderToStaticMarkup(createElement(AdoptionEditor, {
      items: [items[0], { ...items[1], before }],
      draft: [{ item_id: "word", body: text }, { item_id: "gap", body }],
      onChange: vi.fn(), onSave: vi.fn(), actionInProgress: false, busy: false,
    }));
    const valid = editor("她驻足。");
    expect(valid).toContain("她低头。");
    expect(valid).toContain("她驻足。");
    expect(valid).toContain("修改内容 1 · 仅改文字，保留分隔");
    expect(valid).toContain("修改内容 2</span>");
    expect(valid).not.toContain("disabled");
    expect(editor("她驻足。\n船开了。")).toContain("disabled");
    expect(editor(" ")).toContain("disabled");
    expect(editor("她驻足。", "船开了。")).toContain("disabled");
    expect(editor("她驻足。", "船开了。", "船离了岸。")).not.toContain("disabled");
  });

  it("identifies the intended setting before adoption and the actual receipt afterwards", () => {
    const entry: AdoptionInboxEntry = {
      ...candidate,
      artifact_type: "world_setting",
      payload: { category: "foreshadowing", content: "城里的钟倒着走。" },
    };
    for (const compact of [false, true]) {
      expect(markup([entry], false, compact)).toContain("采纳后记为伏笔");
      const accepted: AdoptionInboxEntry = {
        ...entry,
        adoption_status: "ACCEPTED",
        adopted_effect: { type: "PLOT_FACT" },
        available_actions: [],
      };
      const html = markup([accepted], true, compact);
      expect(html).toContain("已记为剧情事实");
      expect(html).not.toContain("采纳后记为伏笔");
    }
  });

  it("shows a real discussion action for an unqualified idea without inventing adoption", () => {
    const idea: AdoptionInboxEntry = {
      ...candidate,
      artifact_type: "world_setting",
      title: "未定谜底",
      payload: { content: "原始创意保留。" },
      available_actions: [{
        action_id: "discuss_candidate:art-1",
        action_type: "discuss_candidate",
        discussion_reason: "setting_category_required",
        enabled: true,
        source_turn_ref: "turn-1",
        target_ref: "art-1",
      }],
    };
    for (const compact of [false, true]) {
      const html = markup([idea], false, compact);
      expect(html).toContain("原始创意保留。");
      expect(html).toContain("设定类别未明确");
      expect(html).toMatch(/<button[^>]*>[^<]*重新讨论/);
      expect(html.match(/<button\b/g)).toHaveLength(1);
      expect(markup([idea], true, compact)).not.toContain("<button");
    }
  });

  it("首次小传展示对应的作者设定，同名或改名也能看出这份稿给谁", () => {
    const entry = AdoptionInboxEntrySchema.parse({
      ...candidate, artifact_type: "character_seed", title: "柳娘子",
      payload: {
        mode: "create", name: "柳娘子", summary: "她守着船。",
        profile_for: { ref: "character:north", name: "柳三娘", preview: "北岸的柳三娘是船娘" },
      },
    });
    for (const compact of [false, true]) {
      const html = markup([entry], false, compact);
      expect(html).toContain("北岸的柳三娘是船娘");
      expect(html).toContain("柳娘子");
      expect(html).not.toContain("新建人物");
      expect(html).not.toContain("character:north");
    }
  });

  it("取舍改口后说明旧稿的依据已变，保留重新讨论", () => {
    const prior = AdoptionInboxEntrySchema.parse({
      ...candidate, artifact_type: "character_seed", title: "沈怀舟",
      payload: {mode: "create", name: "沈怀舟", summary: "渡口的旧事，他从不辩白。"},
      available_actions: [{
        action_id: "discuss_candidate:art-1", action_type: "discuss_candidate",
        source_turn_ref: "turn-1", target_ref: "art-1", enabled: true,
        discussion_reason: "work_decision_changed",
      }],
    });
    for (const compact of [false, true]) {
      const html = markup([prior], false, compact);
      expect(html).toContain("渡口的旧事，他从不辩白。");
      expect(html).toContain("这份稿采用的取舍已变");
      expect(html).toMatch(/<button[^>]*>[^<]*重新讨论/);
      expect(html).not.toMatch(/<button[^>]*>[^<]*>采纳/);
    }
  });

  it("keeps the author's exact words and identifies the old comparison after a profile change", () => {
    const original = AdoptionInboxEntrySchema.parse({
      ...candidate,
      artifact_type: "character_seed",
      title: "周苇的身份",
      payload: {
        mode: "revise", origin: "author_verbatim", role: "渡口最后一名邮差",
        revision: { target_name: "周苇", before: { role: "送信人" } },
      },
      available_actions: [{
        action_id: "discuss_candidate:art-1", action_type: "discuss_candidate",
        source_turn_ref: "turn-1", target_ref: "art-1", enabled: true,
        discussion_reason: "character_revision_target_changed",
      }],
    });
    for (const compact of [false, true]) {
      const html = markup([original], false, compact);
      expect(html).toContain("人物档案已变");
      expect(html).toContain("待重新讨论");
      expect(html).not.toContain("待采纳");
      expect(html).toContain("提案时的档案");
      expect(html).toContain("送信人");
      expect(html).toContain("你的原句");
      expect(html).toContain("渡口最后一名邮差");
      expect(html).toMatch(/<button[^>]*>[^<]*重新讨论/);
      expect(html.match(/<button\b/g)).toHaveLength(1);
      const history = markup([original], true, compact);
      expect(history).toContain("人物档案已变");
      expect(history).not.toContain("<button");
    }
  });

  it("distinguishes candidate deliveries without inventing a revision chain", () => {
    const later: AdoptionInboxEntry = {
      ...candidate,
      artifact_id: "independent-later",
      source_delivered_at: "2026-12-11T05:35:24.058450Z",
    };
    const revision: AdoptionInboxEntry = {
      ...later,
      artifact_id: "revision",
      source_delivered_at: "2026-12-11T08:06:12.833535Z",
      revision_source: {
        artifact_ref: "artifact:independent-later",
        title: "第一章 寒夜",
        source_delivered_at: later.source_delivered_at,
      },
    };
    for (const compact of [false, true]) {
      const independent = markup([candidate, later], false, compact);
      expect(independent).toContain('dateTime="2026-12-11T04:32:49.109729Z"');
      expect(independent).toContain('dateTime="2026-12-11T05:35:24.058450Z"');
      expect(independent).not.toContain("修订自");
      const revised = markup([revision], false, compact);
      expect(revised).toContain('dateTime="2026-12-11T08:06:12.833535Z"');
      expect(revised).toContain("修订自《第一章 寒夜》");
      expect(revised).not.toContain("artifact:independent-later");
    }
  });

  it("distinguishes free creation, historical unknown evidence, and bound material", () => {
    const setting: AdoptionInboxEntry = {
      ...candidate,
      artifact_type: "world_setting",
      payload: { content: "挂桨风俗" },
    };
    for (const compact of [false, true]) {
      expect(markup([setting], false, compact)).toContain("此历史候选没有可核实的材料绑定");
      const free = { ...setting, payload: { ...setting.payload, material_basis: [] } };
      expect(markup([free], false, compact)).toContain("未绑定已有作品材料，可由作者确认此构想");
      const bound = {
        ...setting,
        payload: {
          ...setting.payload,
          material_basis: [
            {
              kind: "chapter",
              ref: "chapter:c1",
              version: "v1",
              observation_refs: ["observation:read1"],
            },
          ],
        },
      };
      const html = markup([bound], false, compact);
      expect(html).toContain("已绑定 1 项创作材料");
      expect(html).not.toContain("observation:read1");
      expect(markup([{ ...bound, adoption_status: "EDITED_ACCEPTED" }], true, compact)).toContain(
        "不是作者编辑后文字的逐字出处",
      );
    }
  });

  it("exposes the inherited and current literary basis of a prose candidate on both surfaces", () => {
    const revised = {
      ...candidate,
      payload: {
        ...candidate.payload,
        material_basis: [
          { kind: "chapter", ref: "chapter:old", version: "v1", observation_refs: ["observation:old"], source_session_id: "old-session" },
          { kind: "chapter", ref: "chapter:new", version: "v2", observation_refs: ["observation:new"], source_session_id: "new-session" },
        ],
      },
    };
    for (const compact of [false, true]) {
      const html = markup([revised], false, compact);
      expect(html).toContain("已绑定 2 项创作材料");
      expect(html).not.toContain("old-session");
      expect(html).not.toContain("observation:old");
      expect(markup([{ ...revised, adoption_status: "EDITED_ACCEPTED" }], true, compact)).toContain("不是作者编辑后文字的逐字出处");
    }
  });

  it("only offers actual available author actions, in both discussion and archive", () => {
    for (const compact of [false, true]) {
      const html = markup([candidate], false, compact);
      expect(html).toContain("雪落无声。");
      expect(html).toContain("待采纳");
      expect(html).toContain("<button");
      expect(html).not.toContain("修改后采纳");
      expect(html).not.toContain("舍弃");
      expect(markup([{ ...candidate, available_actions: [] }], false, compact)).not.toContain(
        "<button",
      );
      expect(markup([candidate], true, compact)).not.toContain("<button");
    }
  });

  it("discloses both complete rule versions in the archive and conversation before adoption", () => {
    const before = "城门规则：" + "旧规则。".repeat(80);
    const after = "城门规则：" + "新规则。".repeat(80) + "完整新值末尾";
    const entry: AdoptionInboxEntry = {
      ...candidate,
      artifact_type: "world_setting",
      payload: { content: after, category: "world_rule", material_basis: [], replacement: { before, version: 1 } },
    };
    for (const compact of [false, true]) {
      const html = markup([entry], false, compact);
      expect(html).toContain("替代目标（第1版）");
      expect(html).toContain(before);
      expect(html).toContain(after);
      expect(html).toContain("旧版保留为历史");
      expect(html).not.toContain("未绑定已有作品材料");

      const stale = markup([{
        ...entry,
        available_actions: [{
          ...candidate.available_actions[0],
          action_id: "discuss_candidate:art-1",
          action_type: "discuss_candidate",
          discussion_reason: "setting_revision_target_changed",
        }],
      }], false, compact);
      expect(stale).toContain("原规则已变化");
      expect(stale).toContain("重新讨论");
      expect(stale).toContain(before);
      expect(stale).toContain(after);
      expect(stale).toContain("提案时的规则（第1版）");
      expect(stale).not.toContain("旧版保留为历史");
    }
  });

  it("discloses the actual character patch in both author decision surfaces", () => {
    const entry: AdoptionInboxEntry = {
      ...candidate,
      artifact_type: "character_seed",
      title: "沈砚",
      payload: {
        mode: "revise",
        summary: "修订简介",
        narrative_role: "PROTAGONIST",
        revision: {
          target_name: "沈砚",
          before: { summary: "原简介", narrative_role: "SUPPORTING" },
        },
      },
    };
    for (const compact of [false, true]) {
      const html = markup([entry], false, compact);
      expect(html).toContain("仅修改以下字段");
      for (const value of ["原简介", "修订简介", "叙事角色", "配角", "主角"])
        expect(html).toContain(value);
      expect(html).not.toContain("别名");
    }
    const accepted = markup([
      {
        ...entry,
        adoption_status: "EDITED_ACCEPTED",
        available_actions: [],
        edited_content: "作者最终简介",
        adopted_effect: {
          changes: {
            before: { summary: "原简介", narrative_role: "SUPPORTING" },
            after: { summary: "作者最终简介", narrative_role: "PROTAGONIST" },
          },
        },
      },
    ]);
    expect(accepted).toContain("作者最终简介");
    expect(accepted).not.toContain("修订简介");
  });

  it("renders server-provided actions without interpreting candidate implementation versions", () => {
    const next = {
      ...candidate,
      payload: { ...candidate.payload, schema_version: "server-owned-future-version" },
    };
    expect(markup([next])).toContain("<button");
    expect(markup([next])).not.toContain("请重新提出或舍弃");
    const unavailable = { ...candidate, available_actions: [] };
    expect(markup([unavailable])).toContain("请重新提出或舍弃");
    expect(markup([unavailable])).not.toContain("<button");
    expect(markup([next], true)).not.toContain("请重新提出或舍弃");
  });

  it("renders the authoritative outline preview and does not invent old chapter numbers", () => {
    const outline: AdoptionInboxEntry = {
      ...candidate,
      artifact_type: "outline",
      payload: {
        schema_version: "outline-candidate/v4",
        preview: "仅修改规划，不创建章节。",
        basis: [{ target_ref: "hidden-owner" }],
      },
    };
    const html = markup([outline]);
    expect(html).toContain("仅修改规划，不创建章节。");
    expect(html).not.toContain("hidden-owner");
    const committed = markup([
      {
        ...outline,
        adoption_status: "ACCEPTED",
        available_actions: [],
        adopted_effect: { preview: "实际采纳时的位置与设计" },
      },
    ]);
    expect(committed).toContain("实际采纳时的位置与设计");
    expect(committed).not.toContain("仅修改规划，不创建章节。");
    const history = markup([
      {
        ...outline,
        adoption_status: "ACCEPTED",
        available_actions: [],
        payload: { schema_version: "outline-candidate/v2", preview: "原采纳大纲预览" },
      },
    ]);
    expect(history).toContain("原采纳大纲预览");
    expect(history).not.toContain("请重新提出或舍弃");
    const legacy = markup([
      {
        ...outline,
        title: "历史大纲",
        available_actions: [],
        payload: { chapters: [{ title: "旧章" }] },
      },
    ]);
    expect(legacy).toContain("章号未确定");
    expect(legacy).toContain("请重新提出或舍弃");
    expect(legacy).not.toContain("第1章");
    expect(legacy).not.toContain("<button");
  });

  it("shows structure proposal preview and actual accepted effect without machine coordinates", () => {
    const entry: AdoptionInboxEntry = {
      ...candidate,
      artifact_type: "structure",
      title: "调整结构",
      payload: {
        schema_version: "structure-candidate/v1",
        preview: "拟填空位置",
        operations: [{ slot_ref: "slot:chapter:machine-id" }],
      },
    };
    const pending = markup([entry]);
    expect(pending).toContain("拟填空位置");
    expect(pending).not.toContain("machine-id");
    const accepted = markup([
      {
        ...entry,
        adoption_status: "ACCEPTED",
        available_actions: [],
        adopted_effect: { preview: "实际已填第3章" },
      },
    ]);
    expect(accepted).toContain("实际已填第3章");
    expect(accepted).not.toContain("拟填空位置");
  });

  it("keeps composed structure preview separate from the author prose and preserves history", () => {
    const composed: AdoptionInboxEntry = {
      ...candidate,
      payload: {
        ...candidate.payload,
        structure: { preview: "拟填空章与场位置" },
      },
    };
    const pending = markup([composed]);
    expect(pending).toContain("拟填空章与场位置");
    expect(pending).toContain("雪落无声。");
    const accepted = markup([
      {
        ...composed,
        adoption_status: "EDITED_ACCEPTED",
        edited_content: "作者正文。",
        adopted_effect: { structure_effect: { preview: "实际已填位置" } },
        available_actions: [],
      },
    ]);
    expect(accepted).toContain("实际已填位置");
    expect(accepted).toContain("作者正文。");
    expect(accepted).not.toContain("拟填空章与场位置");
    const legacy = markup([
      {
        ...candidate,
        payload: { mode: "create", body: "旧正文保留。" },
        available_actions: [],
      },
    ]);
    expect(legacy).toContain("请重新提出或舍弃");
    expect(legacy).toContain("旧正文保留。");
    expect(legacy).not.toContain("<button");
    for (const mode of ["append", "replace_scope", "replace_segments"]) {
      const old = markup([
        {
          ...candidate,
          payload: { mode, body: "历史修订正文。" },
          available_actions: [],
        },
      ]);
      expect(old).toContain("请重新提出或舍弃");
      expect(old).not.toContain("<button");
    }
  });

  it("explains a shared structure prerequisite without hiding independent author actions", () => {
    const pending = markup([
      {
        ...candidate,
        payload: { ...candidate.payload, reservation_ref: "artifact:shared-private-id" },
      },
    ]);
    expect(pending).toContain("采纳前须确认共同结构规划已采纳");
    expect(pending).toContain("无需等待其他正文候选");
    expect(pending).toContain("雪落无声。");
    expect(pending).toContain("<button");
    expect(pending).not.toContain("shared-private-id");
  });

  it("discloses exact local changes without exposing machine coordinates", () => {
    const local: AdoptionInboxEntry = {
      ...candidate,
      payload: {
        schema_version: "prose-candidate/v3",
        mode: "replace_segments",
        base_hash: "internal-base",
        items: [
          {
            item_id: "hidden-item-1",
            scene_seq: 1,
            target_segment_refs: ["hidden-source"],
            operation: "replace_text",
            before: "旧句一。",
            body: "新句一。",
          },
          {
            item_id: "hidden-item-2",
            scene_seq: 2,
            target_segment_refs: ["hidden-source-2"],
            operation: "replace_range",
            before: "旧句二。",
            body: "新句二。",
          },
        ],
      },
    };
    for (const compact of [false, true]) {
      const html = markup([local], false, compact);
      expect(html).toContain("只替换下列原文区间，其他正文保持不变。");
      expect(html).toContain("仅改文字，保留分隔");
      expect(html).toContain("明确修改范围，可改变分隔");
      for (const value of ["旧句一。", "新句一。", "旧句二。", "新句二。"])
        expect(html).toContain(value);
      expect(html).not.toContain("internal-base");
      expect(html).not.toContain("hidden-source");
      expect(html).not.toContain("hidden-item");
    }
    const resolved = markup([
      {
        ...local,
        adoption_status: "EDITED_ACCEPTED",
        edited_items: [
          { item_id: "hidden-item-1", body: "作者新句。" },
          { item_id: "hidden-item-2", body: "新句二。" },
        ],
        available_actions: [],
      },
    ]);
    expect(resolved).toContain("作者新句。");
    expect(resolved).not.toContain("新句一。");
    expect(resolved).not.toContain("<button");
  });

  it("displays the actual author edit after resolution, with no further decision buttons", () => {
    const html = markup([
      {
        ...candidate,
        adoption_status: "EDITED_ACCEPTED",
        edited_content: "作者亲笔定稿。",
        available_actions: [],
      },
    ]);
    expect(html).toContain("修改后已采纳");
    expect(html).toContain("作者亲笔定稿。");
    expect(html).not.toContain("雪落无声。");
    expect(html).not.toContain("<button");
  });
});
