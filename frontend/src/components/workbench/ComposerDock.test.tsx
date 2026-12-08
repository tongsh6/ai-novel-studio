// Direct rendering of the production composer; native desktop acceptance is separate.
import { createRef } from "react";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it } from "vitest";
import { SessionCompactionStateSchema } from "../../lib/schemas";
import { ComposerDock, type ComposerDockProps } from "./ComposerDock";

type Compaction = NonNullable<ComposerDockProps["compactionState"]>;

function render(state: Compaction, readOnlySession = false) {
  const canCompact = !readOnlySession && !state.runtime_live;
  return renderToStaticMarkup(
    <ComposerDock
      composerRef={createRef<HTMLTextAreaElement>()}
      inputText=""
      onInputChange={() => {}}
      statusNotice={null}
      runtimeNotice={null}
      onDismissStatusNotice={() => {}}
      openQuestionTurn={null}
      readOnlySession={readOnlySession}
      socketConnected={true}
      isRunning={false}
      isCancelling={false}
      sending={false}
      canSend={canCompact}
      compactionState={state}
      canCompact={canCompact}
      onCompact={() => {}}
      onSend={() => {}}
      onCancel={() => {}}
      onStartNewDiscussion={() => {}}
    />,
  );
}

const terminal = (result: Compaction["operation_result"]) =>
  SessionCompactionStateSchema.parse({
    run_id: "compact-1",
    operation_kind: "compaction",
    state_sequence: 2,
    work_id: "work-1",
    session_id: "session-1",
    status: "completed",
    phase: "completed",
    runtime_live: false,
    operation_result: result,
  });

describe("ComposerDock manual compaction", () => {
  it("shows the actual successful outcome and re-enables the operation", () => {
    const html = render(terminal("compacted"));
    expect(html).toContain("上下文已整理，原始讨论记录仍然保留。");
    expect(html).not.toContain('aria-label="停止整理"');
    const button = html.match(/<button\b[^>]*>整理上下文<\/button>/)?.[0];
    expect(button).toBeDefined();
    expect(button).not.toContain("disabled");
  });

  it("shows a repeat without net benefit or unavailable measurement as no change, not success", () => {
    const repeat = render(terminal("no_change"));
    expect(repeat).toContain("没有可安全整理且能节省上下文空间的内容。");
    expect(repeat).not.toContain("上下文已整理");
    const unavailable = render(terminal("count_unavailable"));
    expect(unavailable).toContain("当前模型无法提供可靠的上下文计量，本次未整理。");
    expect(unavailable).not.toContain("上下文已整理");
  });

  it("offers only stop while measuring and no compaction action in read-only history", () => {
    const running = render(
      SessionCompactionStateSchema.parse({
        ...terminal(null),
        status: "running",
        phase: "compacting",
        state_sequence: 1,
        runtime_live: true,
      }),
    );
    expect(running).toContain("正在整理上下文…");
    expect(running).toContain('aria-label="停止整理"');
    expect(running).not.toMatch(/<button\b[^>]*>整理上下文<\/button>/);
    expect(render(terminal("no_change"), true)).not.toMatch(/<button\b[^>]*>整理上下文<\/button>/);
  });
});
