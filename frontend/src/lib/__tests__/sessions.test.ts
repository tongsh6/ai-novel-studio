import { describe, it, expect } from "vitest";
import {
  resumeSessionPath,
  sessionSnapshotPath,
  sessionTranscriptPagePath,
  searchSessionHitsPath,
  transcriptToChatMessages,
  prependTranscriptMessages,
  snapshotPendingAdoptions,
} from "../sessions";

describe("sessions client helpers", () => {
  it("builds session REST URLs accurately", () => {
    expect(resumeSessionPath("w1")).toBe("/api/works/w1/sessions/resume");
    expect(sessionSnapshotPath("w1", "s1")).toBe("/api/works/w1/sessions/s1");
    expect(sessionTranscriptPagePath("w1", "s1", { beforeId: "m1", limit: 20 })).toBe(
      "/api/works/w1/sessions/s1/transcript?before_id=m1&limit=20",
    );
    expect(searchSessionHitsPath("w1", "伏笔")).toBe(
      "/api/works/w1/sessions/search_hits?query=%E4%BC%8F%E7%AC%94",
    );
  });

  it("maps transcript entries to chat messages and deduplicates prepended older pages", () => {
    const newer = transcriptToChatMessages([
      { id: "2", turn_id: "t2", role: "user", text: "第二句", turn_result: null },
      { id: "3", turn_id: "t2", role: "assistant", text: "回复二", turn_result: null },
    ]);
    const older = transcriptToChatMessages([
      { id: "1", turn_id: "t1", role: "user", text: "第一句", turn_result: null },
      { id: "2", turn_id: "t2", role: "user", text: "第二句", turn_result: null },
    ]);

    const merged = prependTranscriptMessages(older, newer);
    expect(merged.map((m) => m.text)).toEqual(["第一句", "第二句", "回复二"]);
  });

  it("prefers work-wide inbox pending adoptions when present", () => {
    const items = snapshotPendingAdoptions({
      pending_adoptions: [{ artifact_id: "a1" }],
      inbox_pending_adoptions: [{ artifact_id: "a1" }, { artifact_id: "a2" }],
    });
    expect(items).toHaveLength(2);
  });
});
