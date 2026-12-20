import { describe, it, expect, vi } from "vitest";
import { parseIncomingTurnResult } from "../turnResultWire";

describe("turnResultWire", () => {
  it("validates pending and resolved deliveries while waiting for an author decision", () => {
    const payload = {
      schema_version: "3.0",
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
      adoption_state: {
        pending: [
          {
            artifact_id: "art-1",
            artifact_type: "prose_fragment",
            payload: { body: "风雪压城。" },
          },
        ],
        resolved: [
          {
            artifact_id: "art-2",
            artifact_type: "prose_fragment",
            payload: { body: "远处传来钟声。" },
            outcome: "edited_accepted",
          },
        ],
      },
    };

    const warn = vi.spyOn(console, "warn").mockImplementation(() => {});
    try {
      expect(parseIncomingTurnResult(payload)).toBe(payload);
      expect(warn).not.toHaveBeenCalled();

      const missingOutcome = {
        ...payload,
        turn_id: "turn-missing-outcome",
        adoption_state: { pending: [], resolved: payload.adoption_state.pending },
      };
      expect(parseIncomingTurnResult(missingOutcome)).toBe(missingOutcome);
      expect(warn.mock.calls[0]?.[1]).toMatchObject({
        issues: [{ path: "adoption_state.resolved.0.outcome" }],
      });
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
