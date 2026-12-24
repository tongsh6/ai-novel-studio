import { describe, it, expect, vi } from "vitest";
import { parseIncomingTurnResult } from "../turnResultWire";

describe("turnResultWire", () => {
  it("accepts the current waiting result with question state, not a second delivery list", () => {
    const payload = {
      turn_id: "turn-1",
      phase: "awaiting_author",
      status: "awaiting_author",
      agent_run: {
        transition_reason: {
          code: "author_decision_required",
          question_refs: ["question:q1"],
          after_answer: "continue",
        },
      },
      assistant_message: { text: "" },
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
