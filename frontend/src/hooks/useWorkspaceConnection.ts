import { useEffect } from "react";
import type { QueryClient, QueryFilters } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import type { AgentRuntimeFrame } from "../lib/agentRunStateWire";
import { WORKBENCH } from "../lib/copy";
import { refreshProviderHealth } from "../lib/providerHealth";
import { AgentRuntimeStateSchema } from "../lib/schemas";
import { refreshSessionFacts, sessionFactsKey } from "../lib/sessions";
import { createSocket, reconcileOutbox, joinWorkspace, onAgentRuntime, onSessionFactsChanged } from "../lib/socket";
import { useAppStore } from "../lib/store";
import { refreshWorkFacts, refreshWorkProfile, workFactsKey } from "../lib/works";

export interface WorkspaceConnectionParams {
  workId: string | null;
  sessionId: string | null;
  queryClient: QueryClient;
  onRuntimeFrame: (ch: Channel, frame: AgentRuntimeFrame) => void;
  onRuntimeClear: () => void;
  onStatusNotice: (notice: string) => void;
}

/**
 * Manages the scoped Phoenix Socket/Channel lifecycle for (workId, sessionId).
 * Registers all listeners prior to join and invalidates authoritative queries on
 * committed notifications (07 §2.6 Scheme C).
 */
export function useWorkspaceConnection({
  workId,
  sessionId,
  queryClient,
  onRuntimeFrame,
  onRuntimeClear,
  onStatusNotice,
}: WorkspaceConnectionParams) {
  const setConnection = useAppStore((state) => state.setConnection);

  useEffect(() => {
    if (!workId || !sessionId) return;
    let current = true;
    const socket = createSocket();
    const ch = joinWorkspace(socket, `workspace:${workId}`, {
      work_id: workId,
      session_id: sessionId,
    });

    const clearChannel = () => {
      if (!current) return;
      setConnection(null);
      onRuntimeClear();
    };
    ch.onClose(clearChannel);
    ch.onError(clearChannel);

    onAgentRuntime(ch, (frame) => {
      if (!current) return;
      onRuntimeFrame(ch, frame);
      // A snapshot covers rejoin/return after a Run finished out of view.
      // Terminal delivery rechecks real provider health rather than inferring
      // connectivity from the reason (not every failed Run is a network error).
      if (frame.kind === "snapshot") {
        void refreshProviderHealth(queryClient);
      } else if (frame.kind === "state") {
        const state = AgentRuntimeStateSchema.safeParse(frame.state);
        if (state.success && !state.data.runtime_live) {
          void refreshProviderHealth(queryClient);
        }
      }
    });

    ch.on("agent_control_error", (payload: { reason: string }) => {
      if (!current) return;
      onRuntimeClear();
      onStatusNotice(WORKBENCH.creationControlNotice(payload.reason, "restore"));
      if (payload.reason === "runtime_lost") void refreshSessionFacts(queryClient, workId);
    });

    onSessionFactsChanged(ch, (change) => {
      if (!current) return;
      void refreshSessionFacts(queryClient, workId);
      if (change.kind === "result")
        void queryClient.invalidateQueries({
          queryKey: [...workFactsKey(workId), "character_passages"],
        });
      if (change.kind === "author_input") void refreshWorkProfile(queryClient, workId);
      if (change.kind === "adoption" || change.kind === "work_decisions" || change.kind === "work_review") {
        void refreshWorkFacts(queryClient, workId);
      }
    });

    socket.connect();
    ch.join()
      .receive("ok", async (joined: { work_id: string; session_id: string }) => {
        if (!current || joined.work_id !== workId || joined.session_id !== sessionId) return;
        const filters: QueryFilters[] = [
          { queryKey: sessionFactsKey(workId) },
          { queryKey: workFactsKey(workId) },
        ];
        await Promise.all(filters.map((filter) => queryClient.cancelQueries(filter)));
        await Promise.all(
          filters.map((filter) =>
            queryClient.invalidateQueries({ ...filter, refetchType: "none" }),
          ),
        );
        if (!current || ch.state !== "joined") return;
        setConnection({ channel: ch, socket, workId, sessionId });
        void reconcileOutbox(ch, workId, sessionId).catch(() => false).then((confirmed) => {
          if (current && ch.state === "joined" && !confirmed) onStatusNotice(WORKBENCH.receiptUnknown);
        });
        void refreshWorkFacts(queryClient, workId);
      })
      .receive("error", clearChannel)
      .receive("timeout", clearChannel);

    return () => {
      current = false;
      setConnection(null);
      ch.leave();
      socket.disconnect();
    };
  }, [
    workId,
    sessionId,
    queryClient,
    setConnection,
    onRuntimeFrame,
    onRuntimeClear,
    onStatusNotice,
  ]);
}
