import { describe, it, expect, vi } from "vitest";
import { parseIncomingTurnResult } from "../turnResultWire";

describe("turnResultWire", () => {
  it("validates a well-formed TurnResult with tentative adoption entry", () => {
    const payload = {
      schema_version: "3.0",
      turn_id: "turn-1",
      phase: "thinking",
      status: "running",
      assistant_message: { text: "" },
      adoption_state: {
        pending: [
          {
            artifact_id: "art-1",
            artifact_type: "prose_fragment",
            adoption_status: "TENTATIVE",
            requires_adoption: true,
            payload: { body: "风雪压城。" },
          },
        ],
        resolved: [],
      },
    };

    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    try {
      expect(parseIncomingTurnResult(payload)).toBe(payload);
      expect(warn).not.toHaveBeenCalled();
    } finally {
      warn.mockRestore();
    }
  });

  it("reports validation issues when required turn_id or assistant_message is missing", () => {
    const payload = { status: "completed", actual_extension: "保留原始事实" };
    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    try {
      expect(parseIncomingTurnResult(payload)).toBe(payload);
      expect(parseIncomingTurnResult(payload)).toBe(payload);
      expect(warn).toHaveBeenCalledTimes(1);
      const diagnostic = warn.mock.calls[0]?.[1] as {
        turn_id: string;
        issues: { path: string }[];
      };
      expect(diagnostic.turn_id).toBe("(missing turn_id)");
      const paths = diagnostic.issues.map((issue) => issue.path);
      expect(paths).toContain("turn_id");
      expect(paths).toContain("assistant_message");
    } finally {
      warn.mockRestore();
    }
  });
});
