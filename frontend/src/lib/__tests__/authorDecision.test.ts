import { afterEach, describe, expect, it, vi } from "vitest";
import { QueryClient, QueryObserver } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { submitStructureCorrection } from "../authorDecision";
import { WORKBENCH } from "../copy";
import { workTocQuery } from "../readingProjectionQuery";
import type { StructureCorrectionAction, TocData } from "../schemas";
import { refreshWorkFacts } from "../works";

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
  cleanup.push(() => client.clear());
  const start = (a: StructureCorrectionAction, controller = new AbortController()) =>
    submitStructureCorrection(client, { channel: w.channel, workId: "w1" }, a, controller.signal);
  return { w, client, start };
}
const ack = (status: "adopted" | "discarded" | "corrected") => ({
  received: true,
  action_status: status,
  duplicate: false,
  receipt_id: "real-decision",
});

describe("author decision wait follows real scoped facts", () => {
  it.each([
    ["corrected", false, WORKBENCH.structureCorrectionSucceeded],
    ["slot_binding_stale", false, WORKBENCH.structureCorrectionFailureNotice("slot_binding_stale")],
    ["directory_first", false, WORKBENCH.structureCorrectionUnavailable],
    ["disconnected", false, WORKBENCH.structureCorrectionUnavailable],
    ["disconnected", true, WORKBENCH.structureCorrectionUnknown],
  ] as const)(
    "移除空章后依据回执 %s 和原动作是否可用 %s 给出反馈",
    async (reply, offered, notice) => {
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
      expect(await result).toEqual({ notice });
      expect(w.actionFrames()).toHaveLength(1);
    },
  );
});
