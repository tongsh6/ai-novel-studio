import { describe, it, expect } from "vitest";
import { parseIncomingTurnResult, validateTurnResultPayload } from "../turnResultWire";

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

    expect(validateTurnResultPayload(payload)).toEqual([]);
    const parsed = parseIncomingTurnResult(payload);
    expect(parsed.turn_id).toBe("turn-1");
  });

  it("reports validation issues when required turn_id or assistant_message is missing", () => {
    const issues = validateTurnResultPayload({ status: "completed" });
    expect(issues.length).toBeGreaterThan(0);
  });
});
