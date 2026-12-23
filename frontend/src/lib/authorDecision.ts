// 目录直接操作只依据真实回执和重新读取的正式目录，断线不自动重放。
import type { QueryClient } from "@tanstack/react-query";
import type { Channel } from "phoenix";
import { WORKBENCH } from "./copy";
import { workTocQuery } from "./readingProjectionQuery";
import type { StructureCorrectionReceipt, StructureCorrectionAction, TocData } from "./schemas";
import { refreshSessionFacts } from "./sessions";
import { agentCommandErrorReason, sendStructureCorrection } from "./socket";
import { refreshWorkFacts } from "./works";

type DecisionScope = {
  channel: Channel;
  workId: string;
};
type TransportResult = { receipt: StructureCorrectionReceipt } | { reason: string };
type DecisionFeedback = { notice: string };

function noticeOnly(notice: string): DecisionFeedback {
  return { notice };
}

// 目录里原动作消失，只证明不能再操作。只有本次成功回执能说明是谁改了目录。
function correctionFeedback(
  result: TransportResult | null,
  unavailable: boolean,
): DecisionFeedback {
  const fallback = unavailable
    ? WORKBENCH.structureCorrectionUnavailable
    : WORKBENCH.structureCorrectionUnknown;
  if (result && "reason" in result) {
    return noticeOnly(WORKBENCH.structureCorrectionFailureNotice(result.reason) ?? fallback);
  }
  const corrected = result?.receipt.received && result.receipt.action_status === "corrected";
  return noticeOnly(corrected ? WORKBENCH.structureCorrectionSucceeded : fallback);
}

export function submitStructureCorrection(
  client: QueryClient,
  scope: DecisionScope,
  action: StructureCorrectionAction,
  signal: AbortSignal,
): Promise<DecisionFeedback | null> {
  if (signal.aborted) return Promise.resolve(null);
  const { channel, workId } = scope;
  const factKey = workTocQuery(channel, workId).queryKey;
  const initialVersion = client.getQueryState(factKey)?.dataUpdateCount ?? 0;

  return new Promise((resolve) => {
    const transport = new AbortController();
    let finished = false;
    let result: TransportResult | null = null;
    let readVersion = initialVersion;
    let errorVersion = 0;
    let readInvalidated = false;
    let unsubscribe = () => {};

    const finish = (feedback: DecisionFeedback | null) => {
      if (finished) return;
      finished = true;
      unsubscribe();
      signal.removeEventListener("abort", abandon);
      transport.abort();
      resolve(feedback);
    };
    const abandon = () => finish(null);

    const inspect = () => {
      if (finished) return;
      const state = client.getQueryState(factKey);
      if (result && state?.isInvalidated) readInvalidated = true;
      const fresh =
        state?.status === "success" && state.fetchStatus === "idle" && !state.isInvalidated;
      if (fresh && state.dataUpdateCount > initialVersion) {
        const toc = client.getQueryData<TocData>(factKey);
        if (
          toc?.work_id === workId &&
          !toc.volumes.some((volume) =>
            volume.chapters.some((chapter) =>
              chapter.available_actions.some(
                (available) => available.action_id === action.action_id,
              ),
            ),
          )
        ) {
          finish(correctionFeedback(result, true));
          return;
        }
      }
      if (!result || !readInvalidated) return;
      // A new successful read or a real read failure ends reconciliation.
      // 不因未收到回执或目录动作消失推定本次操作成功。
      if (
        (fresh && state.dataUpdateCount > readVersion) ||
        (state?.status === "error" &&
          state.fetchStatus === "idle" &&
          state.errorUpdateCount > errorVersion)
      ) {
        finish(correctionFeedback(result, false));
      }
    };

    const settleTransport = (outcome: TransportResult) => {
      if (finished) return;
      result = outcome;
      const state = client.getQueryState(factKey);
      readVersion = state?.dataUpdateCount ?? 0;
      errorVersion = state?.errorUpdateCount ?? 0;
      readInvalidated = state?.isInvalidated === true;
      inspect();
      if (finished) return;
      // A live connection can explicitly reconcile a missed notification or a
      // rejected action. Rejoin already invalidates and reads the same facts.
      if (channel.state === "joined") {
        void refreshSessionFacts(client, workId);
        void refreshWorkFacts(client, workId);
      }
    };

    unsubscribe = client.getQueryCache().subscribe(inspect);
    signal.addEventListener("abort", abandon, { once: true });
    void sendStructureCorrection(channel, action, transport.signal).then(
      (receipt) => settleTransport({ receipt }),
      (error: unknown) => settleTransport({ reason: agentCommandErrorReason(error) }),
    );
  });
}
