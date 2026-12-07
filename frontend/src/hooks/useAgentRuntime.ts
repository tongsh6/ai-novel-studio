import { useCallback, useMemo, useState } from "react";
import type { Channel } from "phoenix";
import {
  applyAgentRuntimeFrame,
  type AgentRuntimeFrame,
  type AgentRuntimeView,
} from "../lib/agentRunStateWire";
import type { AgentEventData } from "../lib/socket";
import { transcriptCompactionView } from "../lib/transcriptCompactionView";

const NO_ACTIVITY: AgentEventData[] = [];

/**
 * Channel-scoped live AgentRun projection (07 §2.6 S2).
 * Belongs strictly to the joined Channel instance; stale channels never grant control.
 */
export function useAgentRuntime(channel: Channel | null) {
  const [runtime, setRuntime] = useState<{ channel: Channel; view: AgentRuntimeView } | null>(null);

  const handleFrame = useCallback((ch: Channel, frame: AgentRuntimeFrame) => {
    setRuntime((previous) => {
      const view = applyAgentRuntimeFrame(previous?.channel === ch ? previous.view : null, frame);
      return view ? { channel: ch, view } : null;
    });
  }, []);

  const clearRuntime = useCallback(() => {
    setRuntime(null);
  }, []);

  const currentRuntime = runtime?.channel === channel ? runtime.view : null;
  const runtimeState = currentRuntime?.state;
  const compactionState = runtimeState?.operation_kind === "compaction" ? runtimeState : null;
  const agentRunState = runtimeState?.operation_kind === "compaction" ? null : runtimeState;
  const runtimeKnown = currentRuntime !== null;
  const agentEvents = currentRuntime?.events ?? NO_ACTIVITY;

  const isRunning = agentRunState?.status === "running" && agentRunState?.runtime_live === true;
  const isCompacting = compactionState?.runtime_live === true;
  const isCancelling = runtimeState?.runtime_live === true && runtimeState.phase === "cancelling";

  const streamingText = useMemo(() => {
    if (!isRunning) return "";
    const chunks: string[] = [];
    for (const evt of agentEvents) {
      if (
        [
          "interrupt_requested",
          "run_completed",
          "run_cancelled",
          "run_failed",
          "awaiting_author",
        ].includes(evt.event_type)
      ) {
        chunks.length = 0;
      } else if (evt.event_type === "provider_progress" && typeof evt.payload?.delta === "string") {
        chunks.push(evt.payload.delta);
      }
    }
    return chunks.join("");
  }, [agentEvents, isRunning]);

  const latestActivity = useMemo(
    () => agentEvents.findLast((evt) => evt.event_type !== "provider_progress"),
    [agentEvents],
  );

  const runtimeNotice = useMemo(
    () =>
      agentEvents.findLast(
        (event) => event.event_type === "run_failed" && event.payload?.uncommitted === true,
      )?.summary ?? null,
    [agentEvents],
  );

  const compactionView = useMemo(() => transcriptCompactionView(agentEvents), [agentEvents]);

  return {
    runtimeState,
    compactionState,
    isCompacting,
    agentRunState,
    runtimeKnown,
    agentEvents,
    isRunning,
    isCancelling,
    streamingText,
    latestActivity,
    runtimeNotice,
    compactionView,
    handleFrame,
    clearRuntime,
  };
}
