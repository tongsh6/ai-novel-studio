import type { ReviewFinding, ReviewReportView } from "./socket";
import { STRUCTURE_PANEL } from "./copy";

export const reviewReportQueryKey = (workId: string | null, sessionId: string | null) =>
  ["archive-review-report", workId, sessionId] as const;

const PROTAGONIST_UNDERMATERIALIZED_RULE = "protagonist_undermaterialized";

export async function readAdjudicatedRevision(
  receiptId: string | null | undefined,
  isCurrentScope: () => boolean,
  refresh: () => Promise<ReviewReportView>,
) {
  if (!isCurrentScope()) return;
  const view = await refresh();
  if (isCurrentScope()) return view.revision_follow_ups.find((row) => row.receipt_id === receiptId);
}

export function isFindingFactInventoryAction(finding: ReviewFinding, disposition: string): boolean {
  return (
    finding.rule === PROTAGONIST_UNDERMATERIALIZED_RULE &&
    finding.proposed_disposition === "revise_design" &&
    disposition === "revise_design"
  );
}

export function reviewFindingDispositionLabel(finding: ReviewFinding, disposition: string): string {
  if (isFindingFactInventoryAction(finding, disposition)) {
    return STRUCTURE_PANEL.ledger.protagonistInventoryLabel;
  }

  return (
    (STRUCTURE_PANEL.ledger.dispositions as Record<string, string>)[disposition] ?? disposition
  );
}
