// Design: docs/design/07-workbench-ui-contract.md §2.6
// One channel-owned runtime stream: a mailbox-consistent snapshot, followed by
// deltas already ordered by the channel's owner and delivery cursors.
import { AgentRuntimeStateSchema, type AgentRuntimeState } from "./schemas";
import type { AgentEventData } from "./socket";

export type AgentRuntimeFrame =
  | { kind: "snapshot"; state: unknown; events: AgentEventData[] }
  | { kind: "state"; state: unknown }
  | { kind: "event"; event: AgentEventData };

export interface AgentRuntimeView {
  state: AgentRuntimeState | null;
  events: AgentEventData[];
}

// null view = unknown; a view with state:null = confirmed absence of an owner.
// The channel has already filtered duplicate and superseded deliveries.
export function applyAgentRuntimeFrame(
  view: AgentRuntimeView | null,
  frame: AgentRuntimeFrame,
): AgentRuntimeView | null {
  switch (frame.kind) {
    case "snapshot": {
      if (frame.state === null) return { state: null, events: [] };
      const parsed = AgentRuntimeStateSchema.safeParse(frame.state);
      return parsed.success ? { state: parsed.data, events: frame.events } : null;
    }
    case "state": {
      if (!view) return null;
      const parsed = AgentRuntimeStateSchema.safeParse(frame.state);
      return parsed.success ? { state: parsed.data, events: view.events } : null;
    }
    case "event":
      return view ? { ...view, events: [...view.events, frame.event] } : null;
  }
}
