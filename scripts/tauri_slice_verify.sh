#!/usr/bin/env bash
#
# Native Tauri slice verification entrypoint.
#
# Usage:
#   bash scripts/tauri_slice_verify.sh --list
#   bash scripts/tauri_slice_verify.sh au03-long-session-compression
#   bash scripts/tauri_slice_verify.sh au03-context-source-ui
#   bash scripts/tauri_slice_verify.sh su01-model-provider-switching
#   bash scripts/tauri_slice_verify.sh au02-candidate-continuation
#   bash scripts/tauri_slice_verify.sh gap-wt04-non-exploration-frame-badges
#   bash scripts/tauri_slice_verify.sh au02-candidate-adoption-bridge
#   bash scripts/tauri_slice_verify.sh au05-adoption-safety-freshness
#   bash scripts/tauri_slice_verify.sh au05-stale-conflict-cross-work-freshness
#   bash scripts/tauri_slice_verify.sh au05-conflict-cross-work-recovery
#   bash scripts/tauri_slice_verify.sh au05-canon-conflict-recovery
#   bash scripts/tauri_slice_verify.sh p1-chapter-plan-minimum
#   bash scripts/tauri_slice_verify.sh p1-chapter-draft-generation
#   bash scripts/tauri_slice_verify.sh --real-lmstudio au03-long-session-compression
#   bash scripts/tauri_slice_verify.sh --provider deepseek agent-provider-execution-stream-unified
#   bash scripts/tauri_slice_verify.sh --provider strata su01-provider-strata-local
#   bash scripts/tauri_slice_verify.sh desktop-stage-process-ownership
#
# The script starts a slice backend and a native Tauri dev window. UI actions
# are driven by an external Playwright driver against the real workbench DOM,
# not by product-code autorun hooks. By default the backend uses a deterministic
# provider; with --real-lmstudio it calls the local LM Studio OpenAI-compatible
# endpoint and verifies the LLM HTTP log.

set -euo pipefail
# Background Phoenix/Tauri jobs must own process groups so the shared
# process-tree cleanup can reap their real beam/vite/native descendants.
set -m

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ORIGINAL_HOME="${HOME:-}"
source "$PROJECT_ROOT/scripts/lib/process_tree.sh"
source "$PROJECT_ROOT/scripts/lib/tauri_dev_config.sh"
source "$PROJECT_ROOT/scripts/lib/tauri_toolchain.sh"
source "$PROJECT_ROOT/scripts/lib/test_env.sh"
source "$PROJECT_ROOT/scripts/lib/artifact_history.sh"

# B71 family/route 的单一来源在 scripts/native_b71_batch.sh；这里只调用，
# 不在 runner 内再复制一份 slice 名单/seed/env 映射。
is_b71_family_slice() {
  bash "$PROJECT_ROOT/scripts/native_b71_batch.sh" --family-check "${1:-}" >/dev/null 2>&1
}
b71_route_value() {
  bash "$PROJECT_ROOT/scripts/native_b71_batch.sh" --route "${1:-}" 2>/dev/null
}
b71_route_field() {
  local route="$1" key="$2" field
  for field in $route; do
    case "$field" in
      "$key="*) echo "${field#*=}"; return 0 ;;
    esac
  done
  return 1
}

# R17 CP2: two independent single-work native consumers, without changing AU14/VS00G or B28 matrices.
is_r17_auxiliary_slice() {
  case "$1" in
    r17-auxiliary-inventory | r17-auxiliary-summary) return 0 ;;
    *) return 1 ;;
  esac
}

SLICE_ID=""
B71_QUALITY_REVISION_RETRY=0
NATIVE_SYSTEM_DRIVER="${TAURI_NATIVE_SYSTEM_DRIVER:-0}"
SLICE_VERIFY_PROVIDER="${SLICE_VERIFY_PROVIDER:-slice_verify}"
PHOENIX_PORT="${PHOENIX_PORT:-4657}"
VITE_PORT="${VITE_DEV_PORT:-5769}"
API_URL="http://127.0.0.1:${PHOENIX_PORT}"
UI_PROXY_TARGET="$API_URL"
WS_URL="ws://127.0.0.1:${PHOENIX_PORT}/socket"
VITE_WS_URL="ws://localhost:${VITE_PORT}/socket"
# Order 62 CP1 两段式规划后单场景真实链路（run + driver 收尾 + 证据落盘）普遍超过
# 180s（实测 roster 家族 ~200s），默认轮询窗按当前链路口径上调；env 仍可覆盖。
TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-360}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --real-lmstudio)
      SLICE_VERIFY_PROVIDER="lmstudio"
      shift
      ;;
    --provider)
      SLICE_VERIFY_PROVIDER="${2:-}"
      shift 2
      ;;
    *)
      if [[ -z "$SLICE_ID" ]]; then
        SLICE_ID="$1"
      else
        echo "Unexpected argument: $1" >&2
        exit 64
      fi
      shift
      ;;
  esac
done

usage() {
  cat <<'EOF'
Usage:
  bash scripts/tauri_slice_verify.sh --list
  bash scripts/tauri_slice_verify.sh <slice-id>
  bash scripts/tauri_slice_verify.sh --real-lmstudio <slice-id>
  bash scripts/tauri_slice_verify.sh --provider deepseek <slice-id>
  bash scripts/tauri_slice_verify.sh --provider strata <slice-id>
  bash scripts/tauri_slice_verify.sh --provider splash <slice-id>

Implemented external UI driver slice ids:
  su01-provider-health-model
  su01-lmstudio-disconnected-health
  su01-provider-endpoint-validation
  su01-provider-model-list-success
  su01-provider-test-failure-ui
  su01-api-key-secret-redaction
  su01-provider-vendor-matrix
  su01-provider-strata-local
  su01-provider-splash-local
  su01-local-secret-file-roundtrip
  q1b-candidate-revision-adoption
  q1b-candidate-stale-modal
  q1b-candidate-lifecycle
  q1b-live-archive-roundtrip
  q3d-message-delivery-recovery
  q3d-long-session-adoption-state
  b46-cross-session-inbox
  q3d-candidate-semantics
  q3d-author-registration-guards
  q3d-message-outcome-roundtrip
  au02-candidate-continuation
  au02-natural-exploration-no-slot-form
  au02-candidate-multiturn-context
  au02-freeform-followup-after-candidate
  au02-unadopted-candidate-no-reading-fact
  au02-candidate-adoption-bridge
  su01-model-provider-switching
  su02-work-switching
  su02-artifact-projection-trace-isolation
  su02-empty-start-unnamed-work
  su02-pending-result-work-isolation
  su02-work-lifecycle-management
  su02-work-restart-recovery
  su03-assistant-display-name
  au01-ordinary-chat-two-turn-roundtrip
  b57-injection-boundary
  pr-smoke-core-reply
  au01-empty-message-guard
  au01-frame-validation-friendly-error
  au01-turnresult-recorder-ui-consistency
  au05-stale-conflict-cross-work-freshness
  au05-conflict-cross-work-recovery
  au05-canon-conflict-recovery
  au05-discard-author-action
  p1-chapter-plan-minimum
  au08-volume-structured-planning
  p1-chapter-draft-generation
  p1-prose-execution-brief
  p1-prose-revision-candidate
  quality-revision-action-run-anchoring
  p1-prose-quality-finding-roundtrip
  p1-prose-quality-evaluator-degrade
  p1-prose-quality-adoption-boundary
  agent-prose-drafting-with-quality
  p1-prose-companion-artifacts
  wr01-chapter-mission-before-prose
  wr01-chapter-mission-author-decision
  wr02-planning-mission-before-outline
  ca03-carry-registry-observability
  ca04-carry-gap-closure
  wr01c-planning-mission-decision
  d1-character-vacuum-to-named-roster
  d3-summary-lazy-repair
  d4-planner-transient-retry
  d6-purpose-model-routing
  agent-conversation-turn
  b26-author-question-roundtrip
  b27-prompt-lifecycle-consistency
  b31-author-reply-run-binding
  b28-whole-chapter-revision
  b30-chapter-renumber-roundtrip
  b30-volume-blueprint-kind-boundary
  b29-existing-character-role-revision
  b33-authoring-intent-judgment-reliability
  b28-scope-authorization
  au03-context-read-failure
  b27-request-source-native
  au15-evidence-seeking-native
  b64-coordinate-memory
  b47-c07-character-freshness
  agentic-loop-plan-replan-reasoning
  agentic-loop-no-deviation-direct
  agent-plan-native-tool-calling-protocol
  agentic-loop-budget-deviation-replan
  agentic-loop-tool-failure-replan
  agentic-loop-quality-deviation-replan
  agentic-loop-gate-deviation-replan
  agentic-loop-deterministic-gap-replan
  agent-plot-outline-with-context
  agent-world-building-with-context
  agent-world-building-style-rule-with-context
  agent-character-evolution-with-context
  ua01-agent-bounded-roster-to-character-design
  agent-bounded-roster-to-character-design
  agent-step-regate
  agent-no-multistep-plan-bypass
  judgment-plan-multi-step
  agent-event-author-safe
  agent-channel-fast-ack
  agent-interrupt-safe-point
  agent-cancel-target-binding
  agent-steer-replan
  agent-natural-language-steer
  agent-awaiting-author-steer-resume
  agent-awaiting-author-input-required
  agent-bounded-refresh-live-resume
  agent-dead-bounded-run-expiry
  agent-loop-budget-limit
  agent-no-progress-stop
  agent-plan-exhausted-awaiting-reason
  agent-archive-read-during-run
  agent-tentative-boundary
  agent-revision-orchestrator-boundary
  agent-replay-no-provider
  agent-work-isolation
  agent-provider-call-budget
  agent-durable-resume-long-run-task
  agent-provider-execution-stream-unified
  agent-provider-execution-activity-restored
  agent-session-transcript-lazy-page
  agent-provider-execution-error-author-safe
  agent-provider-cancel-honest-boundary
  agent-readonly-batch-profile
  p1-chapter-adoption-reading
  p1-word-count-audit
  p1-chapter-edit-then-accept
  p1-chapter-overwrite-confirm
  p1-chapter-expansion
  p1-chapter-expansion-multichapter
  p1-chapter-word-count-target
  judgment-explore-internal
  au13-arc-ledger-roundtrip
  au13-review-adjudication-roundtrip
  au13-revise-prose-sibling
  au14-fact-inventory-roundtrip
  au14-finding-inventory-arc-loop
  vs00g-trigger-c
  au14-assumption-confirm-roundtrip
  au14-assumption-provisional-injection
  au12-character-identity-merge
  au14-foreshadow-resolution-roundtrip
  judgment-explore-chapter-plan
  judgment-explore-chapter-full-read
  b71-first-consumer
  b71-authoring-transcript
  b71-authoring-profiles
  b71-authoring-planning
  b71-authoring-revision
  b71-authoring-pending
  b25-chapter-identity-unification
  p1-export-minimum
  ua01-agent-run-failed-log-join
  au08-reading-projection-failure-recovery
  au08-reading-readonly-no-write
  au08-reading-return-context
  p1-plan-incremental
  au04-confirm-before-execute
  au04-confirmation-tool-failure-recovery
  au04-confirm-idempotency-ui
  au04-stale-confirmation-ui
  au06-single-active-confirmation
  au04-confirmation-ttl-ui
  au04-disabled-confirmation-action-ui
  au04-history-confirmation-readonly
  au04-cross-work-confirmation-guard
  au04-latest-context-rebase-confirmation
  vs00c-cp0-missing-chapter-block
  vs00c-cp3-structured-context
  vs00c-cp4-chapter-plan-structure
  vs00c-cp5-reader-effect-brief
  au09-memory-create-recall
  au09-archive-stats-current
  au09-memory-management-entry
  au09-memory-management-filter-matrix
  au09-memory-list-ux-redesign
  au09-memory-trace-roundtrip
  au09-adopt-setting-recall
  au09-memory-taxonomy-write-policy
  au09-character-dossier-roundtrip
  au09-character-role-taxonomy-protagonist-policy
  au09-character-candidate-per-item-adoption
  au09-validity-window-recall
  au09-cross-work-memory-isolation
  au09-au03-session-memory-layering
  au03-session-history-readonly
  au03-session-new-active
  au03-branch-from-history
  au03-archive-session-filter
  au03-current-work-context-ssot
  au11-quality-diagnosis-message-envelope
  au11-missing-workstate-policy
  au03-long-session-compression
  au03-context-source-ui
  au07-trace-why-entry
  au07-persisted-trace-query
  au07-partial-replay-ui
  au07-trace-query-scope-negative-matrix
  au07-tooltrace-registry-redacted-io
  au07-state-trace-adoption-replay
  au07-behavior-trace-terminal-replay
  au10-workbench-matrix-layout
  au10-workbench-recovery-taskstate
  au10-workbench-recovery-disconnect-timeout
  au10-workbench-recovery-provider-timeout
  agent-provider-slow-stream-liveness
  au10-workbench-recovery-reconnect
  au10-workbench-recovery-cancel-waiting
  au10-workbench-render-stability
  b17-writer-timeout-steer
  e2e-01-readonly-tool-trace
  e2e-01-replay-report
  e2e-01-channel-action-security
  au12-work-profile-overview
  au12-profile-read-failure-degrade
  au12-correction-intent-roundtrip
  q1c-adopted-content-revision
  b47-canon-freshness
  au12-archive-concurrent-model-run-read-snapshot
  au12-work-profile-status-isolation
  desktop-stage-process-ownership

Native capability probes:
  su01-keychain-webview-capability

Legacy slice ids must get an external driver before this script can run them.
Do not add product-code autorun hooks to make a slice pass.

Native automation:
  The script opens the AI Novel Studio Tauri window and runs an external
  Playwright UI driver against the real workbench DOM. Product React code does
  not know the slice id and does not auto-fill, auto-click, or report verifier
  state. The script exits only after correlated logs and external UI evidence
  are verified.

Real LM Studio mode:
  --real-lmstudio uses NovelAgent.Provider.LMStudio and verifies that the
  correlated turn_id has a POST /v1/chat/completions log with HTTP 2xx under
  artifacts/slice-verify/<slice-id>-tauri-lmstudio/llm-calls/.

Real DeepSeek mode:
  --provider deepseek uses NovelAgent.Provider.DeepSeek through the same
  ProviderExecution runtime and verifies a correlated POST /chat/completions
  log with HTTP 2xx. It requires NOVEL_DEEPSEEK_API_KEY or DEEPSEEK_API_KEY.

Real Strata mode (nightly / live, not deterministic CI):
  --provider strata uses NovelAgent.Provider.Strata, the single Strata-App-managed
  inference backend at http://127.0.0.1:47831/v1 (one unified endpoint, models are
  managed by the Strata app) and no API key. The Strata app must already be running
  on this machine. The scenario verifies the real POST /v1/chat/completions log with
  HTTP 2xx under artifacts/slice-verify/<slice-id>-tauri-strata/llm-calls/.
EOF
}

is_ua01_acceptance_alias() {
  case "$1" in
    pr-smoke-core-reply | \
    agent-bounded-roster-to-character-design | \
      judgment-plan-multi-step | \
      agent-step-regate | \
      agent-no-multistep-plan-bypass | \
      agent-event-author-safe | \
      agent-channel-fast-ack | \
      agent-interrupt-safe-point | \
      agent-cancel-target-binding | \
      agent-steer-replan | \
      agent-natural-language-steer | \
      agent-awaiting-author-steer-resume | \
      agent-awaiting-author-input-required | \
      agent-bounded-refresh-live-resume | \
      agent-dead-bounded-run-expiry | \
      agent-loop-budget-limit | \
      agent-no-progress-stop | \
      agent-plan-exhausted-awaiting-reason | \
      agent-archive-read-during-run | \
      agent-tentative-boundary | \
      agent-revision-orchestrator-boundary | \
      quality-revision-action-run-anchoring | \
      agent-replay-no-provider | \
      agent-work-isolation | \
      agent-provider-call-budget | \
      agent-durable-resume-long-run-task | \
      agent-provider-execution-stream-unified | \
      agent-provider-execution-activity-restored | \
      agent-session-transcript-lazy-page | \
      agent-provider-execution-error-author-safe | \
      agent-provider-streaming-progress | \
      agent-provider-cancel-honest-boundary | \
      agent-readonly-batch-profile | \
      agent-conversation-turn | \
      b26-author-question-roundtrip | \
      b26-business-output-roundtrip | \
      agentic-loop-plan-replan-reasoning | \
      agentic-loop-no-deviation-direct | \
      agent-plan-native-tool-calling-protocol | \
      agentic-loop-budget-deviation-replan | \
      agentic-loop-tool-failure-replan | \
      agentic-loop-quality-deviation-replan | \
      agentic-loop-gate-deviation-replan | \
      agentic-loop-deterministic-gap-replan | \
      agent-plot-outline-with-context | \
      agent-world-building-with-context | \
      agent-world-building-style-rule-with-context | \
      agent-character-evolution-with-context)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# B62：B40 CP3 家族 6 个 tauri 场景的 native 证据核验器（scripts/native_b40_family_evidence.mjs）。
# 判据与 browser-surface canonical driver/verifier 同源，只把驱动面换成真实 Tauri 窗口。
is_b40_family_native_slice() {
  case "$1" in
    au01-ordinary-chat-two-turn-roundtrip | \
      au01-empty-message-guard | \
      au01-frame-validation-friendly-error | \
      pr-smoke-core-reply | \
      au02-natural-exploration-no-slot-form | \
      agent-step-regate)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

if [[ -z "$SLICE_ID" || "$SLICE_ID" == "-h" || "$SLICE_ID" == "--help" ]]; then
  usage
  exit 0
fi

if [[ "$SLICE_ID" == "--list" ]]; then
  usage
  exit 0
fi

# R08: these current desktop cases have one native driver, never Chromium fallback.
if [[ "$SLICE_ID" == "au02-candidate-adoption-bridge" || "$SLICE_ID" == "b26-author-question-roundtrip" || "$SLICE_ID" == "b31-author-reply-run-binding" || "$SLICE_ID" == "q3d-message-delivery-recovery" ]] &&
   [[ "$NATIVE_SYSTEM_DRIVER" != "1" || "${TAURI_NATIVE_TRANSPORT_PROXY:-0}" != "1" || "$SLICE_VERIFY_PROVIDER" != "slice_verify" ]]; then
  echo "AU02/B26/B31/Q3D require native Tauri UI, external transport proxy and slice_verify provider." >&2
  exit 64
fi

if ! is_r17_auxiliary_slice "$SLICE_ID" && ! is_b71_family_slice "$SLICE_ID" && [[ "$SLICE_ID" != "judgment-explore-chapter-full-read" && "$SLICE_ID" != "au14-fact-inventory-roundtrip" && "$SLICE_ID" != "au14-finding-inventory-arc-loop" && "$SLICE_ID" != "vs00g-trigger-c" && "$SLICE_ID" != "au14-assumption-confirm-roundtrip" && "$SLICE_ID" != "au14-assumption-provisional-injection" && "$SLICE_ID" != "au08-volume-structured-planning" && "$SLICE_ID" != "au12-character-identity-merge" && "$SLICE_ID" != "au14-foreshadow-resolution-roundtrip" ]] && [[ "$SLICE_ID" != "b87-r01-request-cost" ]]; then
if [[ "$SLICE_ID" != "au05-discard-author-action" && "$SLICE_ID" != "au06-single-active-confirmation" && "$SLICE_ID" != "au07-trace-why-entry" && "$SLICE_ID" != "au07-persisted-trace-query" && "$SLICE_ID" != "au07-partial-replay-ui" && "$SLICE_ID" != "au07-trace-query-scope-negative-matrix" && "$SLICE_ID" != "au07-tooltrace-registry-redacted-io" && "$SLICE_ID" != "au07-state-trace-adoption-replay" && "$SLICE_ID" != "au07-behavior-trace-terminal-replay" && "$SLICE_ID" != "agentic-loop-no-deviation-direct" ]]; then
if [[ "$SLICE_ID" != "b47-canon-freshness" && "$SLICE_ID" != "su01-provider-health-model" && "$SLICE_ID" != "su01-lmstudio-disconnected-health" && "$SLICE_ID" != "su01-provider-endpoint-validation" && "$SLICE_ID" != "su01-provider-model-list-success" && "$SLICE_ID" != "su01-provider-test-failure-ui" && "$SLICE_ID" != "su01-api-key-secret-redaction" && "$SLICE_ID" != "su01-provider-vendor-matrix" && "$SLICE_ID" != "su01-provider-strata-local" && "$SLICE_ID" != "su01-provider-splash-local" && "$SLICE_ID" != "su01-local-secret-file-roundtrip" && "$SLICE_ID" != "su01-keychain-webview-capability" && "$SLICE_ID" != "au02-candidate-continuation" && "$SLICE_ID" != "au02-natural-exploration-no-slot-form" && "$SLICE_ID" != "au02-candidate-multiturn-context" && "$SLICE_ID" != "au02-freeform-followup-after-candidate" && "$SLICE_ID" != "au02-unadopted-candidate-no-reading-fact" && "$SLICE_ID" != "au02-candidate-adoption-bridge" && "$SLICE_ID" != "su01-model-provider-switching" && "$SLICE_ID" != "su02-work-switching" && "$SLICE_ID" != "su02-artifact-projection-trace-isolation" && "$SLICE_ID" != "su02-empty-start-unnamed-work" && "$SLICE_ID" != "su02-pending-result-work-isolation" && "$SLICE_ID" != "su02-work-lifecycle-management" && "$SLICE_ID" != "su02-work-restart-recovery" && "$SLICE_ID" != "su03-assistant-display-name" && "$SLICE_ID" != "au01-ordinary-chat-two-turn-roundtrip" && "$SLICE_ID" != "b57-injection-boundary" && "$SLICE_ID" != "au01-empty-message-guard" && "$SLICE_ID" != "au01-frame-validation-friendly-error" && "$SLICE_ID" != "au01-turnresult-recorder-ui-consistency" && "$SLICE_ID" != "au05-adoption-safety-freshness" && "$SLICE_ID" != "au05-stale-conflict-cross-work-freshness" && "$SLICE_ID" != "au05-conflict-cross-work-recovery" && "$SLICE_ID" != "au05-canon-conflict-recovery" && "$SLICE_ID" != "p1-chapter-plan-minimum" && "$SLICE_ID" != "p1-chapter-draft-generation" && "$SLICE_ID" != "p1-chapter-adoption-reading" && "$SLICE_ID" != "p1-word-count-audit" && "$SLICE_ID" != "p1-chapter-edit-then-accept" && "$SLICE_ID" != "p1-chapter-overwrite-confirm" && "$SLICE_ID" != "p1-chapter-expansion" && "$SLICE_ID" != "p1-chapter-expansion-multichapter" && "$SLICE_ID" != "p1-chapter-word-count-target" && "$SLICE_ID" != "judgment-explore-internal" && "$SLICE_ID" != "au13-arc-ledger-roundtrip" && "$SLICE_ID" != "au13-review-adjudication-roundtrip" && "$SLICE_ID" != "au13-revise-prose-sibling" && "$SLICE_ID" != "judgment-explore-chapter-plan" && "$SLICE_ID" != "p1-export-minimum" && "$SLICE_ID" != "ua01-agent-run-failed-log-join" && "$SLICE_ID" != "au08-reading-projection-failure-recovery" && "$SLICE_ID" != "au08-reading-readonly-no-write" && "$SLICE_ID" != "au08-reading-return-context" && "$SLICE_ID" != "p1-plan-incremental" && "$SLICE_ID" != "au04-confirm-before-execute" && "$SLICE_ID" != "au04-confirmation-tool-failure-recovery" && "$SLICE_ID" != "au04-confirm-idempotency-ui" && "$SLICE_ID" != "au04-stale-confirmation-ui" && "$SLICE_ID" != "au04-confirmation-ttl-ui" && "$SLICE_ID" != "au04-disabled-confirmation-action-ui" && "$SLICE_ID" != "au04-history-confirmation-readonly" && "$SLICE_ID" != "au04-cross-work-confirmation-guard" && "$SLICE_ID" != "au04-latest-context-rebase-confirmation" && "$SLICE_ID" != "vs00c-cp0-missing-chapter-block" && "$SLICE_ID" != "vs00c-cp3-structured-context" && "$SLICE_ID" != "vs00c-cp4-chapter-plan-structure" && "$SLICE_ID" != "vs00c-cp5-reader-effect-brief" && "$SLICE_ID" != "au09-memory-create-recall" && "$SLICE_ID" != "au09-archive-stats-current" && "$SLICE_ID" != "au09-memory-management-entry" && "$SLICE_ID" != "au09-memory-management-filter-matrix" && "$SLICE_ID" != "au09-memory-list-ux-redesign" && "$SLICE_ID" != "au09-memory-trace-roundtrip" && "$SLICE_ID" != "au09-adopt-setting-recall" && "$SLICE_ID" != "au09-memory-taxonomy-write-policy" && "$SLICE_ID" != "au09-work-direction-memory-recall" && "$SLICE_ID" != "au09-character-dossier-roundtrip" && "$SLICE_ID" != "au09-character-role-taxonomy-protagonist-policy" && "$SLICE_ID" != "au09-character-candidate-per-item-adoption" && "$SLICE_ID" != "au09-validity-window-recall" && "$SLICE_ID" != "au09-cross-work-memory-isolation" && "$SLICE_ID" != "au09-au03-session-memory-layering" && "$SLICE_ID" != "au03-session-history-readonly" && "$SLICE_ID" != "au03-session-new-active" && "$SLICE_ID" != "au03-branch-from-history" && "$SLICE_ID" != "au03-archive-session-filter" && "$SLICE_ID" != "au03-current-work-context-ssot" && "$SLICE_ID" != "au11-quality-diagnosis-message-envelope" && "$SLICE_ID" != "au11-missing-workstate-policy" && "$SLICE_ID" != "au03-long-session-compression" && "$SLICE_ID" != "au03-context-source-ui" && "$SLICE_ID" != "au10-workbench-matrix-layout" && "$SLICE_ID" != "au10-workbench-recovery-taskstate" && "$SLICE_ID" != "au10-workbench-recovery-disconnect-timeout" && "$SLICE_ID" != "au10-workbench-recovery-provider-timeout" && "$SLICE_ID" != "au10-workbench-recovery-reconnect" && "$SLICE_ID" != "au10-workbench-recovery-cancel-waiting" && "$SLICE_ID" != "au10-workbench-render-stability" && "$SLICE_ID" != "b17-writer-timeout-steer" && "$SLICE_ID" != "e2e-01-readonly-tool-trace" && "$SLICE_ID" != "e2e-01-replay-report" && "$SLICE_ID" != "e2e-01-channel-action-security" && "$SLICE_ID" != "au12-work-profile-overview" && "$SLICE_ID" != "au12-archive-concurrent-model-run-read-snapshot" && "$SLICE_ID" != "au12-profile-read-failure-degrade" && "$SLICE_ID" != "au12-correction-intent-roundtrip" && "$SLICE_ID" != "q1c-adopted-content-revision" && "$SLICE_ID" != "au12-work-profile-status-isolation" && "$SLICE_ID" != "desktop-stage-process-ownership" && "$SLICE_ID" != "p1-prose-execution-brief" && "$SLICE_ID" != "p1-prose-revision-candidate" && "$SLICE_ID" != "p1-prose-quality-finding-roundtrip" && "$SLICE_ID" != "p1-prose-quality-evaluator-degrade" && "$SLICE_ID" != "p1-prose-quality-adoption-boundary" && "$SLICE_ID" != "agent-prose-drafting-with-quality" && "$SLICE_ID" != "p1-prose-companion-artifacts" && "$SLICE_ID" != "wr01-chapter-mission-before-prose" && "$SLICE_ID" != "wr01-chapter-mission-author-decision" && "$SLICE_ID" != "wr02-planning-mission-before-outline" && "$SLICE_ID" != "ca03-carry-registry-observability" && "$SLICE_ID" != "ca04-carry-gap-closure" && "$SLICE_ID" != "wr01c-planning-mission-decision" && "$SLICE_ID" != "d1-character-vacuum-to-named-roster" && "$SLICE_ID" != "d3-summary-lazy-repair" && "$SLICE_ID" != "d4-planner-transient-retry" && "$SLICE_ID" != "q1b-candidate-revision-adoption" && "$SLICE_ID" != "q1b-candidate-stale-modal" && "$SLICE_ID" != "q1b-candidate-lifecycle" && "$SLICE_ID" != "q1b-live-archive-roundtrip" && "$SLICE_ID" != "q3d-message-delivery-recovery" && "$SLICE_ID" != "q3d-long-session-adoption-state" && "$SLICE_ID" != "b46-cross-session-inbox" && "$SLICE_ID" != "q3d-candidate-semantics" && "$SLICE_ID" != "q3d-author-registration-guards" && "$SLICE_ID" != "q3d-message-outcome-roundtrip" && "$SLICE_ID" != "q3c-author-content-materialization" && "$SLICE_ID" != "q3b-capability-gap-honest-reply" && "$SLICE_ID" != "d6-purpose-model-routing" && "$SLICE_ID" != "agent-conversation-turn" && "$SLICE_ID" != "b26-author-question-roundtrip" && "$SLICE_ID" != "agentic-loop-plan-replan-reasoning" && "$SLICE_ID" != "ua01-agent-bounded-roster-to-character-design" && "$SLICE_ID" != "agent-provider-slow-stream-liveness" && "$SLICE_ID" != "b25-chapter-identity-unification" && "$SLICE_ID" != "b27-prompt-lifecycle-consistency" && "$SLICE_ID" != "b31-author-reply-run-binding" && "$SLICE_ID" != "b28-whole-chapter-revision" && "$SLICE_ID" != "b30-chapter-renumber-roundtrip" && "$SLICE_ID" != "b30-volume-blueprint-kind-boundary" && "$SLICE_ID" != "b29-existing-character-role-revision" && "$SLICE_ID" != "b33-authoring-intent-judgment-reliability" && "$SLICE_ID" != "b28-scope-authorization" && "$SLICE_ID" != "au03-context-read-failure" && "$SLICE_ID" != "b27-request-source-native" && "$SLICE_ID" != "au15-evidence-seeking-native" && "$SLICE_ID" != "b64-coordinate-memory" && "$SLICE_ID" != "b47-c07-character-freshness" ]] && ! is_ua01_acceptance_alias "$SLICE_ID"; then
  echo "Unknown native Tauri slice verification id: $SLICE_ID" >&2
  usage >&2
  exit 64
fi
fi
fi
if [[ "$SLICE_VERIFY_PROVIDER" != "slice_verify" && "$SLICE_VERIFY_PROVIDER" != "streaming_slice_verify" && "$SLICE_VERIFY_PROVIDER" != "lmstudio" && "$SLICE_VERIFY_PROVIDER" != "deepseek" && "$SLICE_VERIFY_PROVIDER" != "strata" && "$SLICE_VERIFY_PROVIDER" != "splash" ]]; then
  echo "Unsupported slice verify provider: $SLICE_VERIFY_PROVIDER" >&2
  exit 64
fi

# R03 B29 候选正例沿既有 runtime recipe；mode 只属于外部 driver，产品不读取。
if [[ -n "${B29_NATIVE_MODE:-}" ]]; then
  if [[ "$B29_NATIVE_MODE" != "r03-candidate" || "$SLICE_ID" != "b29-existing-character-role-revision" ||
        "$NATIVE_SYSTEM_DRIVER" != "1" || "$SLICE_VERIFY_PROVIDER" != "splash" ]]; then
    echo "B29_NATIVE_MODE=r03-candidate requires the native B29 Splash route" >&2
    exit 64
  fi
  B29_RUNTIME_ENV="$(node --input-type=module - "$PROJECT_ROOT/scripts/lib/native_ui/request_cost_runtime_recipe.mjs" <<'RECIPE'
import { pathToFileURL } from "node:url";
const { COMPACTION_RUNTIME_PROFILE_ID, runtimeEnvLines } = await import(pathToFileURL(process.argv[2]).href);
console.log(runtimeEnvLines(COMPACTION_RUNTIME_PROFILE_ID).join("\n"));
RECIPE
)" || exit 1
  while IFS= read -r assignment; do export "$assignment"; done <<<"$B29_RUNTIME_ENV"
fi

if [[ "$SLICE_VERIFY_PROVIDER" == "deepseek" && -z "${NOVEL_DEEPSEEK_API_KEY:-}${DEEPSEEK_API_KEY:-}" ]]; then
  echo "DeepSeek live verification requires NOVEL_DEEPSEEK_API_KEY or DEEPSEEK_API_KEY" >&2
  exit 65
fi

# Strata App 管理的统一推理后台是本机 live 服务而不是 CI 替身：启动 Tauri 前先确认
# 统一入口真的在跑，否则失败会埋在页面错误里，无法区分“基础设施没起”和“产品链路坏了”。
if [[ "$SLICE_VERIFY_PROVIDER" == "strata" ]]; then
  STRATA_ENDPOINT="${NOVEL_STRATA_ENDPOINT:-http://127.0.0.1:47831/v1}"
  if ! curl -s --max-time 3 "${STRATA_ENDPOINT%/}/models" >/dev/null 2>&1; then
    echo "Strata live verification requires the Strata App unified backend at ${STRATA_ENDPOINT} (GET /models unreachable)" >&2
    exit 65
  fi
fi

# Splash 同理：本机 `splash serve` 是 live 服务而不是 CI 替身；启动 Tauri 前先确认
# 入口可达且报告了模型，否则失败会埋在页面错误里，无法区分基础设施与产品链路。
if [[ "$SLICE_VERIFY_PROVIDER" == "splash" ]]; then
  SPLASH_ENDPOINT="${NOVEL_SPLASH_ENDPOINT:-http://127.0.0.1:8000/v1}"
  if ! curl -s --max-time 5 "${SPLASH_ENDPOINT%/}/models" >/dev/null 2>&1; then
    echo "Splash live verification requires the local Splash server at ${SPLASH_ENDPOINT} (GET /models unreachable)" >&2
    exit 65
  fi
fi

if [[ "$SLICE_ID" == "desktop-stage-process-ownership" ]]; then
  bash "$PROJECT_ROOT/scripts/verify_stage_process_ownership.sh"
  exit 0
fi

if ! is_r17_auxiliary_slice "$SLICE_ID" && ! is_b71_family_slice "$SLICE_ID" && [[ "$SLICE_ID" != "judgment-explore-chapter-full-read" && "$SLICE_ID" != "au14-fact-inventory-roundtrip" && "$SLICE_ID" != "au14-finding-inventory-arc-loop" && "$SLICE_ID" != "vs00g-trigger-c" && "$SLICE_ID" != "au14-assumption-confirm-roundtrip" && "$SLICE_ID" != "au14-assumption-provisional-injection" && "$SLICE_ID" != "au08-volume-structured-planning" && "$SLICE_ID" != "au12-character-identity-merge" && "$SLICE_ID" != "au14-foreshadow-resolution-roundtrip" ]] && [[ "$SLICE_ID" != "b87-r01-request-cost" ]]; then
if [[ "$SLICE_ID" != "au05-discard-author-action" && "$SLICE_ID" != "au06-single-active-confirmation" && "$SLICE_ID" != "au07-trace-why-entry" && "$SLICE_ID" != "au07-persisted-trace-query" && "$SLICE_ID" != "au07-partial-replay-ui" && "$SLICE_ID" != "au07-trace-query-scope-negative-matrix" && "$SLICE_ID" != "au07-tooltrace-registry-redacted-io" && "$SLICE_ID" != "au07-state-trace-adoption-replay" && "$SLICE_ID" != "au07-behavior-trace-terminal-replay" ]]; then
if [[ "$SLICE_ID" != "b47-canon-freshness" && "$SLICE_ID" != "su01-provider-health-model" && "$SLICE_ID" != "su01-lmstudio-disconnected-health" && "$SLICE_ID" != "su01-provider-endpoint-validation" && "$SLICE_ID" != "su01-provider-model-list-success" && "$SLICE_ID" != "su01-provider-test-failure-ui" && "$SLICE_ID" != "su01-api-key-secret-redaction" && "$SLICE_ID" != "su01-provider-vendor-matrix" && "$SLICE_ID" != "su01-provider-strata-local" && "$SLICE_ID" != "su01-provider-splash-local" && "$SLICE_ID" != "su01-local-secret-file-roundtrip" && "$SLICE_ID" != "su01-keychain-webview-capability" && "$SLICE_ID" != "au02-candidate-continuation" && "$SLICE_ID" != "au02-natural-exploration-no-slot-form" && "$SLICE_ID" != "au02-candidate-multiturn-context" && "$SLICE_ID" != "au02-freeform-followup-after-candidate" && "$SLICE_ID" != "au02-unadopted-candidate-no-reading-fact" && "$SLICE_ID" != "au02-candidate-adoption-bridge" && "$SLICE_ID" != "su01-model-provider-switching" && "$SLICE_ID" != "su02-work-switching" && "$SLICE_ID" != "su02-artifact-projection-trace-isolation" && "$SLICE_ID" != "su02-empty-start-unnamed-work" && "$SLICE_ID" != "su02-pending-result-work-isolation" && "$SLICE_ID" != "su02-work-lifecycle-management" && "$SLICE_ID" != "su02-work-restart-recovery" && "$SLICE_ID" != "su03-assistant-display-name" && "$SLICE_ID" != "au01-ordinary-chat-two-turn-roundtrip" && "$SLICE_ID" != "b57-injection-boundary" && "$SLICE_ID" != "au01-empty-message-guard" && "$SLICE_ID" != "au01-frame-validation-friendly-error" && "$SLICE_ID" != "au01-turnresult-recorder-ui-consistency" && "$SLICE_ID" != "au05-adoption-safety-freshness" && "$SLICE_ID" != "au05-stale-conflict-cross-work-freshness" && "$SLICE_ID" != "au05-conflict-cross-work-recovery" && "$SLICE_ID" != "au05-canon-conflict-recovery" && "$SLICE_ID" != "p1-chapter-plan-minimum" && "$SLICE_ID" != "p1-chapter-draft-generation" && "$SLICE_ID" != "p1-chapter-adoption-reading" && "$SLICE_ID" != "p1-word-count-audit" && "$SLICE_ID" != "p1-chapter-edit-then-accept" && "$SLICE_ID" != "p1-chapter-overwrite-confirm" && "$SLICE_ID" != "p1-chapter-expansion" && "$SLICE_ID" != "p1-chapter-expansion-multichapter" && "$SLICE_ID" != "p1-chapter-word-count-target" && "$SLICE_ID" != "judgment-explore-internal" && "$SLICE_ID" != "au13-arc-ledger-roundtrip" && "$SLICE_ID" != "au13-review-adjudication-roundtrip" && "$SLICE_ID" != "au13-revise-prose-sibling" && "$SLICE_ID" != "judgment-explore-chapter-plan" && "$SLICE_ID" != "p1-export-minimum" && "$SLICE_ID" != "ua01-agent-run-failed-log-join" && "$SLICE_ID" != "au08-reading-projection-failure-recovery" && "$SLICE_ID" != "au08-reading-readonly-no-write" && "$SLICE_ID" != "au08-reading-return-context" && "$SLICE_ID" != "p1-plan-incremental" && "$SLICE_ID" != "au04-confirm-before-execute" && "$SLICE_ID" != "au04-confirmation-tool-failure-recovery" && "$SLICE_ID" != "au04-confirm-idempotency-ui" && "$SLICE_ID" != "au04-stale-confirmation-ui" && "$SLICE_ID" != "au04-confirmation-ttl-ui" && "$SLICE_ID" != "au04-disabled-confirmation-action-ui" && "$SLICE_ID" != "au04-history-confirmation-readonly" && "$SLICE_ID" != "au04-cross-work-confirmation-guard" && "$SLICE_ID" != "au04-latest-context-rebase-confirmation" && "$SLICE_ID" != "vs00c-cp0-missing-chapter-block" && "$SLICE_ID" != "vs00c-cp3-structured-context" && "$SLICE_ID" != "vs00c-cp4-chapter-plan-structure" && "$SLICE_ID" != "vs00c-cp5-reader-effect-brief" && "$SLICE_ID" != "au09-memory-create-recall" && "$SLICE_ID" != "au09-archive-stats-current" && "$SLICE_ID" != "au09-memory-management-entry" && "$SLICE_ID" != "au09-memory-management-filter-matrix" && "$SLICE_ID" != "au09-memory-list-ux-redesign" && "$SLICE_ID" != "au09-memory-trace-roundtrip" && "$SLICE_ID" != "au09-adopt-setting-recall" && "$SLICE_ID" != "au09-memory-taxonomy-write-policy" && "$SLICE_ID" != "au09-work-direction-memory-recall" && "$SLICE_ID" != "au09-character-dossier-roundtrip" && "$SLICE_ID" != "au09-character-role-taxonomy-protagonist-policy" && "$SLICE_ID" != "au09-character-candidate-per-item-adoption" && "$SLICE_ID" != "au09-validity-window-recall" && "$SLICE_ID" != "au09-cross-work-memory-isolation" && "$SLICE_ID" != "au09-au03-session-memory-layering" && "$SLICE_ID" != "au03-session-history-readonly" && "$SLICE_ID" != "au03-session-new-active" && "$SLICE_ID" != "au03-branch-from-history" && "$SLICE_ID" != "au03-archive-session-filter" && "$SLICE_ID" != "au03-current-work-context-ssot" && "$SLICE_ID" != "au11-quality-diagnosis-message-envelope" && "$SLICE_ID" != "au11-missing-workstate-policy" && "$SLICE_ID" != "au03-long-session-compression" && "$SLICE_ID" != "au03-context-source-ui" && "$SLICE_ID" != "au10-workbench-matrix-layout" && "$SLICE_ID" != "au10-workbench-recovery-taskstate" && "$SLICE_ID" != "au10-workbench-recovery-disconnect-timeout" && "$SLICE_ID" != "au10-workbench-recovery-provider-timeout" && "$SLICE_ID" != "au10-workbench-recovery-reconnect" && "$SLICE_ID" != "au10-workbench-recovery-cancel-waiting" && "$SLICE_ID" != "au10-workbench-render-stability" && "$SLICE_ID" != "b17-writer-timeout-steer" && "$SLICE_ID" != "e2e-01-readonly-tool-trace" && "$SLICE_ID" != "e2e-01-replay-report" && "$SLICE_ID" != "e2e-01-channel-action-security" && "$SLICE_ID" != "au12-work-profile-overview" && "$SLICE_ID" != "au12-archive-concurrent-model-run-read-snapshot" && "$SLICE_ID" != "au12-profile-read-failure-degrade" && "$SLICE_ID" != "au12-correction-intent-roundtrip" && "$SLICE_ID" != "q1c-adopted-content-revision" && "$SLICE_ID" != "au12-work-profile-status-isolation" && "$SLICE_ID" != "p1-prose-execution-brief" && "$SLICE_ID" != "p1-prose-revision-candidate" && "$SLICE_ID" != "p1-prose-quality-finding-roundtrip" && "$SLICE_ID" != "p1-prose-quality-evaluator-degrade" && "$SLICE_ID" != "p1-prose-quality-adoption-boundary" && "$SLICE_ID" != "agent-prose-drafting-with-quality" && "$SLICE_ID" != "p1-prose-companion-artifacts" && "$SLICE_ID" != "wr01-chapter-mission-before-prose" && "$SLICE_ID" != "wr01-chapter-mission-author-decision" && "$SLICE_ID" != "wr02-planning-mission-before-outline" && "$SLICE_ID" != "ca03-carry-registry-observability" && "$SLICE_ID" != "ca04-carry-gap-closure" && "$SLICE_ID" != "wr01c-planning-mission-decision" && "$SLICE_ID" != "d1-character-vacuum-to-named-roster" && "$SLICE_ID" != "d3-summary-lazy-repair" && "$SLICE_ID" != "d4-planner-transient-retry" && "$SLICE_ID" != "q1b-candidate-revision-adoption" && "$SLICE_ID" != "q1b-candidate-stale-modal" && "$SLICE_ID" != "q1b-candidate-lifecycle" && "$SLICE_ID" != "q1b-live-archive-roundtrip" && "$SLICE_ID" != "q3d-message-delivery-recovery" && "$SLICE_ID" != "q3d-long-session-adoption-state" && "$SLICE_ID" != "b46-cross-session-inbox" && "$SLICE_ID" != "q3d-candidate-semantics" && "$SLICE_ID" != "q3d-author-registration-guards" && "$SLICE_ID" != "q3d-message-outcome-roundtrip" && "$SLICE_ID" != "q3c-author-content-materialization" && "$SLICE_ID" != "q3b-capability-gap-honest-reply" && "$SLICE_ID" != "d6-purpose-model-routing" && "$SLICE_ID" != "ua01-agent-bounded-roster-to-character-design" && "$SLICE_ID" != "agent-provider-slow-stream-liveness" && "$SLICE_ID" != "b25-chapter-identity-unification" && "$SLICE_ID" != "b27-prompt-lifecycle-consistency" && "$SLICE_ID" != "b31-author-reply-run-binding" && "$SLICE_ID" != "b28-whole-chapter-revision" && "$SLICE_ID" != "b30-chapter-renumber-roundtrip" && "$SLICE_ID" != "b30-volume-blueprint-kind-boundary" && "$SLICE_ID" != "b29-existing-character-role-revision" && "$SLICE_ID" != "b33-authoring-intent-judgment-reliability" && "$SLICE_ID" != "b28-scope-authorization" && "$SLICE_ID" != "au03-context-read-failure" && "$SLICE_ID" != "b27-request-source-native" && "$SLICE_ID" != "au15-evidence-seeking-native" && "$SLICE_ID" != "b64-coordinate-memory" && "$SLICE_ID" != "b47-c07-character-freshness" ]] && ! is_ua01_acceptance_alias "$SLICE_ID"; then
  echo "No external UI driver is implemented for: $SLICE_ID" >&2
  echo "Add a Playwright driver in frontend/slice-verify/external-ui-driver.mjs; do not add product-code autorun hooks." >&2
  exit 65
fi
fi
fi
if is_r17_auxiliary_slice "$SLICE_ID"; then
  if [[ "$NATIVE_SYSTEM_DRIVER" != "1" ]]; then exit 64; fi
  if [[ "$SLICE_VERIFY_PROVIDER" != "slice_verify" ]]; then
    if [[ "$SLICE_ID" != "r17-auxiliary-inventory" || "$SLICE_VERIFY_PROVIDER" != "splash" || ! -f "${R17_AUXILIARY_LIVE_PREREGISTRATION:-}" ]]; then
      echo "R17 auxiliary live inventory requires frozen Splash preregistration" >&2
      exit 64
    fi
  fi
fi
ARTIFACT_SUFFIX="-tauri"
case "$SLICE_VERIFY_PROVIDER" in
  lmstudio)
    ARTIFACT_SUFFIX="-tauri-lmstudio"
    ;;
  deepseek)
    ARTIFACT_SUFFIX="-tauri-deepseek"
    ;;
  strata)
    ARTIFACT_SUFFIX="-tauri-strata"
    ;;
  splash)
    ARTIFACT_SUFFIX="-tauri-splash"
    ;;
esac

if [[ "$NATIVE_SYSTEM_DRIVER" == "1" ]]; then
  if ! is_r17_auxiliary_slice "$SLICE_ID" && ! is_b71_family_slice "$SLICE_ID" && [[ "$SLICE_ID" != "au02-candidate-adoption-bridge" && "$SLICE_ID" != "q3d-message-delivery-recovery" && "$SLICE_ID" != "b26-author-question-roundtrip" && "$SLICE_ID" != "b26-business-output-roundtrip" && "$SLICE_ID" != "judgment-plan-multi-step" && "$SLICE_ID" != "b31-author-reply-run-binding" && "$SLICE_ID" != "b28-whole-chapter-revision" && "$SLICE_ID" != "b30-chapter-renumber-roundtrip" && "$SLICE_ID" != "b30-volume-blueprint-kind-boundary" && "$SLICE_ID" != "b29-existing-character-role-revision" && "$SLICE_ID" != "p1-chapter-draft-generation" && "$SLICE_ID" != "au11-quality-diagnosis-message-envelope" && "$SLICE_ID" != "au11-missing-workstate-policy" && "$SLICE_ID" != "au07-tooltrace-registry-redacted-io" && "$SLICE_ID" != "e2e-01-readonly-tool-trace" && "$SLICE_ID" != "e2e-01-replay-report" && "$SLICE_ID" != "b33-authoring-intent-judgment-reliability" && "$SLICE_ID" != "b28-scope-authorization" && "$SLICE_ID" != "au03-context-read-failure" && "$SLICE_ID" != "b27-request-source-native" && "$SLICE_ID" != "au15-evidence-seeking-native" && "$SLICE_ID" != "b64-coordinate-memory" && "$SLICE_ID" != "b47-c07-character-freshness" && "$SLICE_ID" != "au12-correction-intent-roundtrip" && "$SLICE_ID" != "q1c-adopted-content-revision" && "$SLICE_ID" != "ua01-agent-run-failed-log-join" && "$SLICE_ID" != "au08-reading-projection-failure-recovery" && "$SLICE_ID" != "vs00g-trigger-c" ]] && ! is_b40_family_native_slice "$SLICE_ID" && [[ "$SLICE_ID" != "b87-r01-request-cost" && "$SLICE_ID" != "agentic-loop-budget-deviation-replan" ]]; then
    echo "Native system driver is registered for the native roundtrip family listed in this script" >&2
    exit 64
  fi
  ARTIFACT_SUFFIX="${ARTIFACT_SUFFIX}-native"
  NATIVE_ARTIFACT_TAG="${TAURI_NATIVE_ARTIFACT_TAG:-}"
  if [[ -n "$NATIVE_ARTIFACT_TAG" ]]; then
    if [[ ! "$NATIVE_ARTIFACT_TAG" =~ ^[a-z0-9-]+$ || ${#NATIVE_ARTIFACT_TAG} -gt 32 ]]; then
      echo "Native artifact tag must use at most 32 lowercase letters, digits or hyphens" >&2
      exit 64
    fi
    ARTIFACT_SUFFIX="${ARTIFACT_SUFFIX}-${NATIVE_ARTIFACT_TAG}"
  fi
fi
# Tauri dev/native build 启动前的必要工具链预检。必须在创建/清理 artifact 目录、
# 安装 EXIT cleanup、DB 重置、seed、Phoenix/proxy 之前完成；失败直接退出，
# 不消耗原生批次目录，也不触发 cleanup 的 test DB 重置。
# 能力探针只读 CLI、不构建，因此不要求构建工具链。
if [[ "$SLICE_ID" != "su01-keychain-webview-capability" ]]; then
  if ! tauri_toolchain_ensure "$ORIGINAL_HOME" "${CARGO_HOME:-}"; then
    echo "[tauri-slice-verify] Rust toolchain unavailable; Tauri dev/build was not started." >&2
    exit 1
  fi
fi

ARTIFACT_DIR="$PROJECT_ROOT/artifacts/slice-verify/${SLICE_ID}${ARTIFACT_SUFFIX}"
if [[ "$NATIVE_SYSTEM_DRIVER" == "1" ]]; then
  ARTIFACT_DIR="${TAURI_NATIVE_ARTIFACT_DIR:-$ARTIFACT_DIR}"
  if [[ "$ARTIFACT_DIR" != "$PROJECT_ROOT/artifacts/"* || -e "$ARTIFACT_DIR" ]]; then
    echo "Native evidence needs a new directory under project artifacts; prior batches are immutable" >&2
    exit 64
  fi
  export NOVEL_TEST_DB_DIR="$ARTIFACT_DIR/database"
fi
APP_LOG_DIR="$ARTIFACT_DIR/app-log"
LLM_LOG_DIR="$ARTIFACT_DIR/llm-calls"
TAURI_SLICE_HOME="$ARTIFACT_DIR/tauri-home"
if [[ "$NATIVE_SYSTEM_DRIVER" != "1" ]]; then
  # B84 A4：默认固定目录覆盖前归档旧证据；显式 TAURI_NATIVE_ARTIFACT_DIR 由调用方管理。
  if [[ -n "${TAURI_NATIVE_ARTIFACT_DIR:-}" ]]; then
    rm -rf "$ARTIFACT_DIR"
  else
    novel_artifact_archive "$ARTIFACT_DIR" "$PROJECT_ROOT/artifacts/slice-verify" || exit $?
  fi
fi
# 普通页面批次同样使用固定测试库：默认库名带 mix 进程 token，若不固定，
# reset_test_db/seed/后端会各自落到不同库，seed 因缺表失败（2026-11-06 修复）。
if [[ "$NATIVE_SYSTEM_DRIVER" != "1" ]]; then
  export NOVEL_TEST_DB_DIR="$ARTIFACT_DIR/database"
fi
mkdir -p "$APP_LOG_DIR" "$LLM_LOG_DIR" "$TAURI_SLICE_HOME" "$NOVEL_TEST_DB_DIR"

if [[ "${B29_NATIVE_MODE:-}" == "r03-candidate" ]]; then
  if [[ -z "${B29_NATIVE_PREREGISTRATION:-}" || ! -f "$B29_NATIVE_PREREGISTRATION" ]]; then
    echo "R03 B29 requires its frozen B29_NATIVE_PREREGISTRATION" >&2
    exit 64
  fi
  # 只读一次来源封存到既有文件；所有后续核验都读同一冻结副本。
  cp "$B29_NATIVE_PREREGISTRATION" "$ARTIFACT_DIR/preregistration.json"
  node "$PROJECT_ROOT/scripts/lib/native_ui/authoring_capture_evidence.mjs" \
    validate-preregistration "$ARTIFACT_DIR/preregistration.json" "$ARTIFACT_DIR" splash b29-r03-candidate
fi

run_capability_command() {
  local label="$1"
  local seconds="$2"
  shift 2

  local stdout_file="$ARTIFACT_DIR/${label}.stdout"
  local stderr_file="$ARTIFACT_DIR/${label}.stderr"
  local status_file="$ARTIFACT_DIR/${label}.exit-code"
  local timeout_file="$ARTIFACT_DIR/${label}.timeout"

  rm -f "$stdout_file" "$stderr_file" "$status_file" "$timeout_file"

  "$@" >"$stdout_file" 2>"$stderr_file" &
  local cmd_pid=$!

  (
    sleep "$seconds"
    if kill -0 "$cmd_pid" 2>/dev/null; then
      echo "timed_out_after_${seconds}s" >"$timeout_file"
      kill "$cmd_pid" 2>/dev/null || true
    fi
  ) &
  local watchdog_pid=$!

  set +e
  wait "$cmd_pid"
  local status=$?
  set -e

  kill "$watchdog_pid" 2>/dev/null || true
  wait "$watchdog_pid" 2>/dev/null || true

  if [[ -f "$timeout_file" ]]; then
    status=124
  fi

  printf '%s\n' "$status" >"$status_file"
}

run_keychain_webview_capability_probe() {
  echo "[tauri-slice-verify] native capability probe: $SLICE_ID"

  run_capability_command "tauri-cli-version" 5 "$PROJECT_ROOT/frontend/node_modules/.bin/tauri" --version
  run_capability_command "tauri-cli-driver-help" 5 "$PROJECT_ROOT/frontend/node_modules/.bin/tauri" driver --help
  run_capability_command "tauri-driver-version" 5 tauri-driver --version
  run_capability_command "safaridriver-version" 5 safaridriver --version
  run_capability_command "security-cli-help" 5 /usr/bin/security -h
  run_capability_command "system-events-count" 6 osascript -e 'tell application "System Events" to count processes'
  run_capability_command "swift-ax-trusted" 8 env CLANG_MODULE_CACHE_PATH=/private/tmp/ans-keychain-probe-clang swift -e 'import ApplicationServices; print(AXIsProcessTrusted())'

  node --input-type=module - "$ARTIFACT_DIR" <<'NODE'
import fs from "node:fs";
import path from "node:path";

const artifactDir = process.argv[2];

function readText(filePath) {
  return fs.existsSync(filePath) ? fs.readFileSync(filePath, "utf8") : "";
}

function readExitCode(label) {
  const raw = readText(path.join(artifactDir, `${label}.exit-code`)).trim();
  const parsed = Number.parseInt(raw, 10);
  return Number.isNaN(parsed) ? null : parsed;
}

function command(label, commandLine) {
  const stdout = readText(path.join(artifactDir, `${label}.stdout`));
  const stderr = readText(path.join(artifactDir, `${label}.stderr`));
  const timeout = readText(path.join(artifactDir, `${label}.timeout`)).trim();
  const exitCode = readExitCode(label);

  return {
    command: commandLine,
    exit_code: exitCode,
    timed_out: Boolean(timeout),
    timeout,
    stdout: stdout.trim().slice(0, 2000),
    stderr: stderr.trim().slice(0, 2000),
  };
}

const checks = {
  tauri_cli_version: command("tauri-cli-version", "frontend/node_modules/.bin/tauri --version"),
  tauri_cli_driver_help: command("tauri-cli-driver-help", "frontend/node_modules/.bin/tauri driver --help"),
  tauri_driver_binary: command("tauri-driver-version", "tauri-driver --version"),
  safaridriver: command("safaridriver-version", "safaridriver --version"),
  security_cli: command("security-cli-help", "/usr/bin/security -h"),
  system_events: command("system-events-count", "osascript System Events count processes"),
  swift_ax: command("swift-ax-trusted", "swift AXIsProcessTrusted"),
};

const tauriCliDriverAvailable = checks.tauri_cli_driver_help.exit_code === 0;
const tauriDriverAvailable = checks.tauri_driver_binary.exit_code === 0;
const tauriDriverBinaryFound =
  checks.tauri_driver_binary.exit_code !== 127 &&
  !/command not found|No such file or directory/i.test(
    `${checks.tauri_driver_binary.stdout}\n${checks.tauri_driver_binary.stderr}`,
  );
const tauriDriverPlatformSupported =
  tauriDriverAvailable &&
  !/not supported on this platform/i.test(checks.tauri_driver_binary.stdout);
const systemEventsResponsive = checks.system_events.exit_code === 0;
const swiftAxTrusted = checks.swift_ax.exit_code === 0 && checks.swift_ax.stdout.trim() === "true";
const nativeSystemUiAvailable = systemEventsResponsive && swiftAxTrusted;
const canDriveTauriWebview =
  tauriCliDriverAvailable || tauriDriverPlatformSupported || nativeSystemUiAvailable;

const summary = {
  slice_id: "su01-keychain-webview-capability",
  target_slice_id: "su01-keychain-webview-roundtrip",
  surface: "tauri",
  target_surface: "tauri-native-webview",
  status: canDriveTauriWebview ? "available" : "blocked",
  can_verify_keychain_webview_roundtrip: canDriveTauriWebview,
  product_code_acceptance_hooks_added: false,
  acceptance_evidence: false,
  checked_at: new Date().toISOString(),
  capability_decision: {
    tauri_cli_driver_available: tauriCliDriverAvailable,
    tauri_driver_binary_found: tauriDriverBinaryFound,
    tauri_driver_binary_available: tauriDriverAvailable,
    tauri_driver_platform_supported: tauriDriverPlatformSupported,
    system_events_responsive: systemEventsResponsive,
    swift_ax_trusted: swiftAxTrusted,
    native_system_ui_available: nativeSystemUiAvailable,
    safaridriver_available: checks.safaridriver.exit_code === 0,
    safaridriver_usable_for_tauri_webview: false,
    security_cli_available: checks.security_cli.exit_code === 0,
  },
  blocker_reason: canDriveTauriWebview
    ? null
    : "No approved native WebView automation path is currently available. Browser Playwright can exercise the Vite DOM but cannot prove isTauri=true, @tauri-apps/api/core.invoke, or macOS Keychain write/read from the Tauri WebView. tauri-driver may be installed but is only usable here if it reports platform support; macOS support is not available in tauri-driver 2.0.6.",
  required_next_steps: canDriveTauriWebview
    ? [
        "Add an external native WebView driver that opens the real Tauri window, performs the model settings API key save/read flow, and records Keychain and UI/log redaction evidence without product hooks.",
      ]
    : [
        "Install or enable an approved native driver such as tauri-driver/Appium, or grant a responsive macOS Accessibility/System Events path for this runner.",
        "Then implement su01-keychain-webview-roundtrip as a real Tauri WebView scenario, not as a browser-side Playwright scenario.",
      ],
  checks,
};

fs.writeFileSync(path.join(artifactDir, "summary.json"), JSON.stringify(summary, null, 2));
console.log(`[tauri-slice-verify] capability status=${summary.status}`);
console.log(`[tauri-slice-verify] summary=${path.join(artifactDir, "summary.json")}`);
NODE
}

if [[ "$SLICE_ID" == "su01-keychain-webview-capability" ]]; then
  run_keychain_webview_capability_probe
  exit 0
fi

PHX_PID=""
TAURI_PID=""
UI_DRIVER_PID=""
NATIVE_PROXY_PID=""
NATIVE_CUA_PID=""
PROVIDER_STREAM_PID=""
PROVIDER_STREAM_ENDPOINT=""
PROVIDER_STREAM_PORT=""
PROVIDER_STREAM_CONTROL_PORT=""
TAURI_CONFIG_OVERRIDE=""

reset_test_db() {
  cd "$PROJECT_ROOT"
  novel_test_db_prepare --reset --quiet --root "$PROJECT_ROOT"
}

setup_isolated_macos_keychain() {
  if [[ "$SLICE_ID" != "su01-keychain-webview-roundtrip" ]]; then
    return 0
  fi
  if [[ "$(uname -s)" != "Darwin" ]]; then
    return 0
  fi

  local keychain_dir="$TAURI_SLICE_HOME/Library/Keychains"
  local keychain_path="$keychain_dir/login.keychain-db"
  local log_path="$ARTIFACT_DIR/keychain-setup.log"
  mkdir -p "$keychain_dir"

  {
    echo "[tauri-slice-verify] creating isolated macOS keychain: $keychain_path"
    HOME="$TAURI_SLICE_HOME" security create-keychain -p "" "$keychain_path" 2>/dev/null || true
    HOME="$TAURI_SLICE_HOME" security list-keychains -d user -s "$keychain_path"
    HOME="$TAURI_SLICE_HOME" security default-keychain -d user -s "$keychain_path"
    HOME="$TAURI_SLICE_HOME" security unlock-keychain -p "" "$keychain_path"
    HOME="$TAURI_SLICE_HOME" security set-keychain-settings -lut 21600 "$keychain_path"
  } >"$log_path" 2>&1
}

cleanup() {
  local original=$?
  # EXIT清理必须完整执行；监督已失败后再次stop不能用TERM打断剩余资源回收。
  trap '' TERM INT
  if (( original != 0 )) && [[ "$NATIVE_SYSTEM_DRIVER" == "1" && "$SLICE_ID" == "b87-r01-request-cost" ]]; then
    node "$PROJECT_ROOT/scripts/native_request_cost_drive.mjs" "$ARTIFACT_DIR" --failure-evidence >"$ARTIFACT_DIR/failure-capture-cleanup.log" 2>&1 || true
  fi
  if ! stop_owned_runtime; then
    echo "[tauri-slice-verify] cleanup failed (original exit=$original)" >&2
    if (( original == 0 )); then original=1; fi
  fi
  exit "$original"
}

stop_owned_runtime() {
  # 成功的前置回收保留首次动作证据；EXIT不重复覆盖native-app-cleanup.json。
  if (( OWNED_RUNTIME_STOPPED == 1 )); then return 0; fi
  local cleanup_failed=0
  # 整棵进程树回收：pnpm tauri dev 之下的 vite node、cargo、target/debug/app
  # 与 mix 之下的 beam.smp 必须一并终止，否则会留下孤儿 Tauri 窗口/端口。
  reap_process_tree "$UI_DRIVER_PID" 3 3 || cleanup_failed=1
  reap_process_tree "$NATIVE_CUA_PID" 3 3 || cleanup_failed=1
  if [[ "$NATIVE_SYSTEM_DRIVER" == "1" ]]; then
    # macOS重开可能归launchd；独立包路径维持本批归属，不对同名作者实例发信号。
    node "$PROJECT_ROOT/scripts/lib/native_app_ownership.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-app-cleanup.log" 2>&1 || cleanup_failed=1
  fi
  reap_process_tree "$NATIVE_PROXY_PID" 3 3 || cleanup_failed=1
  reap_process_tree "$TAURI_PID" 3 3 || cleanup_failed=1
  reap_process_tree "$PHX_PID" 3 3 || cleanup_failed=1
  reap_process_tree "$PROVIDER_STREAM_PID" 3 3 || cleanup_failed=1
  if [[ -n "$TAURI_CONFIG_OVERRIDE" ]]; then
    rm -f "$TAURI_CONFIG_OVERRIDE" 2>/dev/null || cleanup_failed=1
  fi
  # 原生批次使用独立 DB；失败也保留完整数据，不在退出时抹掉证据。
  if [[ "$NATIVE_SYSTEM_DRIVER" != "1" ]]; then reset_test_db >/dev/null 2>&1 || cleanup_failed=1; fi
  if (( cleanup_failed == 0 )); then OWNED_RUNTIME_STOPPED=1; fi
  return "$cleanup_failed"
}
OWNED_RUNTIME_STOPPED=0
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT

wait_for_url() {
  local url="$1"
  local label="$2"
  local max="${3:-30}"

  for _ in $(seq 1 "$max"); do
    if curl -s "$url" >/dev/null 2>&1; then
      echo "[tauri-slice-verify] $label ready: $url"
      return 0
    fi
    sleep 1
  done

  echo "[tauri-slice-verify] $label did not become ready: $url" >&2
  return 1
}

wait_for_tauri_dev_app() {
  local log_file="$1"
  local max="${2:-120}"

  for _ in $(seq 1 "$max"); do
    if grep -q 'Running.*target/debug/app' "$log_file" 2>/dev/null; then
      echo "[tauri-slice-verify] Tauri native app launched"
      return 0
    fi
    sleep 1
  done

  echo "[tauri-slice-verify] Tauri native app did not launch" >&2
  tail -80 "$log_file" >&2 || true
  return 1
}

start_tauri_app() {
  local log_file="$1"

  # dev 与 native build 共用的工具链定位；主流程已提前预检，这里保持幂等。
  if ! tauri_toolchain_ensure "$ORIGINAL_HOME" "${CARGO_HOME:-}"; then
    echo "[tauri-slice-verify] Rust toolchain unavailable; Tauri launch aborted." >&2
    return 1
  fi

  cd "$PROJECT_ROOT/frontend"
  if [[ "$NATIVE_SYSTEM_DRIVER" == "1" ]]; then
    # 原生自动化只运行一个独立应用。嵌入当前前端资源，不让关窗退出tauri dev后连带杀Vite。
    # 测试端点用标准部署env/config传入；产品identifier/窗口/业务代码保持原样。
    node --input-type=module - "$TAURI_CONFIG_OVERRIDE" "$UI_PROXY_TARGET" <<'NATIVE_CONFIG'
import fs from "node:fs";
const [file, endpoint] = process.argv.slice(2);
const config = JSON.parse(fs.readFileSync(file, "utf8"));
config.app.security.csp = `default-src 'self'; connect-src 'self' ${endpoint} ${endpoint.replace(/^http/, "ws")}`;
fs.writeFileSync(file, JSON.stringify(config, null, 2));
NATIVE_CONFIG
    HOME="$TAURI_SLICE_HOME" \
      COREPACK_HOME="${COREPACK_HOME:-${ORIGINAL_HOME}/.cache/node/corepack}" \
      CARGO_HOME="${CARGO_HOME:-${ORIGINAL_HOME}/.cargo}" \
      RUSTUP_HOME="${RUSTUP_HOME:-${ORIGINAL_HOME}/.rustup}" \
      VITE_API_ENDPOINT="$UI_PROXY_TARGET" \
      VITE_WS_ENDPOINT="${UI_PROXY_TARGET/http:/ws:}/socket" \
      pnpm tauri build --debug --bundles app --config "$TAURI_CONFIG_OVERRIDE" >"$log_file" 2>&1 &
    TAURI_PID=$!
    wait "$TAURI_PID"
    TAURI_PID=""
    echo "[tauri-slice-verify] Standalone native binary built with current embedded frontend."
    return
  fi
  HOME="$TAURI_SLICE_HOME" \
  COREPACK_HOME="${COREPACK_HOME:-${ORIGINAL_HOME}/.cache/node/corepack}" \
  AI_NOVEL_DESKTOP_PROFILE="slice-verify" \
  CARGO_HOME="${CARGO_HOME:-${ORIGINAL_HOME}/.cargo}" \
  RUSTUP_HOME="${RUSTUP_HOME:-${ORIGINAL_HOME}/.rustup}" \
  VITE_API_ENDPOINT="" \
    VITE_PROXY_TARGET="$UI_PROXY_TARGET" \
    VITE_WS_ENDPOINT="$VITE_WS_URL" \
    VITE_DEV_PORT="$VITE_PORT" \
    pnpm tauri dev --config "$TAURI_CONFIG_OVERRIDE" >"$log_file" 2>&1 &
  TAURI_PID=$!

  wait_for_tauri_dev_app "$log_file" 120
  wait_for_url "http://127.0.0.1:${VITE_PORT}" "Vite"
}

native_action_description() {
  case "$SLICE_ID" in
    r17-auxiliary-inventory)
      echo "single-work archive overview -> explicit inventory -> actual auxiliary request and tentative candidates, no canon adoption"
      ;;
    r17-auxiliary-summary)
      echo "single-work author rewrite -> visible pending prose -> author adoption -> actual summary request and persisted summary"
      ;;
    b87-r01-request-cost)
      echo "real workbench -> cycle three frozen author inputs for 3/10/20 independent batches -> visible completed/waiting terminal -> visible new discussion when needed -> per-call request cost/replay/usage evidence"
      ;;
    b26-business-output-roundtrip)
      echo "native workbench -> directions -> source registration/reuse/discard/adoption -> result-loss recovery -> honest capability gap -> continuation question reply"
      ;;
    su01-provider-health-model)
      echo "launch real workbench -> wait for backend provider health polling -> verify the model/provider badge displays backend health metadata"
      ;;
    su01-lmstudio-disconnected-health)
      echo "configure runtime provider to unreachable LM Studio -> reload real workbench -> verify visible disconnected model badge and author-readable reason"
      ;;
    su01-provider-endpoint-validation)
      echo "open model settings from real workbench -> select LM Studio -> enter an invalid endpoint -> verify visible validation and no provider model request"
      ;;
    su01-provider-model-list-success)
      echo "open model settings from real workbench -> load selectable model lists for DeepSeek, Anthropic, and LM Studio through provider adapter boundaries"
      ;;
    su01-provider-test-failure-ui)
      echo "open model settings from real workbench -> load an LM Studio model -> test an unreachable endpoint -> verify author-readable failure, preserved draft, and successful retry"
      ;;
    su01-api-key-secret-redaction)
      echo "open model settings from real workbench -> select DeepSeek -> enter API key -> load model list through adapter HTTP boundary -> save -> verify provider options, UI, browser settings, business logs, and backend logs do not expose the secret"
      ;;
    su01-provider-vendor-matrix)
      echo "open model settings from real workbench -> verify OpenAI/Minimax/Zhipu/Kimi/Gemini come from the backend registry -> confirm the OpenAI subscription auth hint -> enter a fake OpenAI key -> failing test connection keeps runtime unchanged -> save -> verify provider options redact the secret and distinguish both OpenAI auth methods"
      ;;
    su01-provider-strata-local)
      echo "open model settings from real workbench -> select the Strata provider from the backend registry -> verify the single Strata-App-managed unified endpoint http://127.0.0.1:47831/v1 and that no per-profile endpoint input exists -> refresh the real unified /v1/models list and select the Strata-App-managed model -> test connection -> save and switch -> verify the top bar shows Strata and the model -> send one chat message -> verify a real Strata turn_result and POST /v1/chat/completions 2xx"
      ;;
    su01-local-secret-file-roundtrip)
      echo "drive the real Tauri WebView with macOS CGEvent -> select DeepSeek -> save a fake API key -> verify provider-secrets.json 0600 storage, restart readback, and redaction without product hooks"
      ;;
    su01-provider-splash-local)
      echo "open model settings from real workbench -> select the Splash provider from the backend registry -> verify the configurable default endpoint http://127.0.0.1:8000/v1 keeps an editable endpoint input (unlike Strata) -> refresh the real /v1/models list and select the Splash-managed model -> test connection -> save and switch -> verify the top bar shows Splash and the model -> send one chat message -> verify a real Splash turn_result and POST /v1/chat/completions 2xx"
      ;;
    su01-model-provider-switching)
      echo "open model settings from real workbench -> select Stub provider -> test connection -> save -> send the next message -> verify provider_gateway routed that turn through stub without losing the dialogue"
      ;;
    su02-work-switching)
      echo "select a persisted source work -> send a message -> create a second work from the visible work menu -> verify the workbench rejoins the new workspace channel and does not show the previous work message"
      ;;
    su02-artifact-projection-trace-isolation)
      echo "seed an adopted chapter plan -> generate a source-work prose artifact -> switch to a second work -> verify pending artifact, reading projection, and trace/why stay scoped to their work_id"
      ;;
    su02-empty-start-unnamed-work)
      echo "start from an empty Work database -> verify the real workbench creates an unnamed work, keeps its messages through rename, and distinguishes duplicate unnamed works"
      ;;
    su02-pending-result-work-isolation)
      echo "select a persisted source work -> send a deliberately slow message -> switch to a second work before completion -> verify the delayed result does not pollute the target work and is restored when returning to the source"
      ;;
    su02-work-lifecycle-management)
      echo "select a persisted source work -> create a named work from the visible work menu -> rename it -> delete it with confirmation -> verify fallback work and default list filtering"
      ;;
    su02-work-restart-recovery)
      echo "select a persisted work -> reload the workbench and restore it from lastOpened -> make that stored work stale/discarded -> reload again and verify fallback to a real available work"
      ;;
    su03-assistant-display-name)
      echo "select a persisted work -> set AI display name from the real dialog -> create another work -> verify default name there -> switch back and verify the original work-scoped name is restored"
      ;;
    b57-injection-boundary)
      echo "send author-override/secret/normal prompts -> verify no auto action/write/secret leak and normal reply"
      ;;
    au01-ordinary-chat-two-turn-roundtrip)
      echo "open real workbench -> send two ordinary creative chat messages -> verify visible user/assistant order, thinking clears, no micro-plan, no action/candidate/adoption cards"
      ;;
    pr-smoke-core-reply)
      echo "open real workbench -> send two ordinary creative chat messages -> verify the judgment-era reply chain renders two user/assistant turns in order without micro-plan, tools, candidate, or adoption cards"
      ;;
    gap-wt04-non-exploration-frame-badges)
      echo "open real workbench -> send a question-answer turn and a meta-discussion turn -> verify distinct visible frame badges inside the assistant rail without MicroPlan, action, adoption, or production write"
      ;;
    au01-empty-message-guard)
      echo "open real workbench -> try to send blank chat input -> verify no user_message frame or visible message is created -> send a valid follow-up chat message successfully"
      ;;
    au01-garbage-json-recovery)
      echo "open real workbench -> trigger malformed provider frame JSON -> verify friendly fallback, no raw payload, input/channel recovery, and a following ordinary chat turn"
      ;;
    au01-frame-validation-friendly-error)
      echo "open real workbench -> trigger provider frame with forbidden execution semantics -> verify friendly fallback, no internal validation reason in UI or turn_result, and a following ordinary chat turn"
      ;;
    au01-turnresult-recorder-ui-consistency)
      echo "open real workbench -> send ordinary chat -> verify websocket turn_result, interaction recorder transcript, and reloaded UI all show the same assistant text"
      ;;
    au02-candidate-continuation)
      echo "send fuzzy creative input -> click visible candidate continuation -> verify user_message carries candidate_selection without adoption or production write"
      ;;
    q1b-candidate-revision-adoption)
      echo "discuss without execution -> revise using prior requirements -> adopt revision -> explicitly discard original with completion receipt"
      ;;
    q1b-candidate-stale-modal)
      echo "open editor -> discard target from another real page -> reject stale save and retain edited text"
      ;;
    q1b-candidate-lifecycle)
      echo "revise existing candidate -> discard exact target -> re-register only after discard -> edit and adopt -> query real state"
      ;;
    q1b-live-archive-roundtrip)
      echo "real model: record original -> save prior input -> verify pending -> author adopts -> reload and query actual result"
      ;;
    q3d-message-delivery-recovery)
      echo "drop receipts/results -> reload/reconnect/restart -> same message and run -> truthful terminal receipt"
      ;;
    q3d-long-session-adoption-state)
      echo "create 15 pending originals -> 45 chat rounds -> reload and query omitted candidate -> adopt old candidate -> 45 rounds -> terminal recovery"
      ;;
    b46-cross-session-inbox)
      echo "create pending candidate -> new session -> work-wide inbox shows it with source turn -> adopt from archive -> reload: inbox pending removed/resolved kept"
      ;;
    q3d-candidate-semantics)
      echo "record-only and workflow guards -> restore legacy suggestions -> discuss creative directions -> accept/edit/discard real artifacts"
      ;;
    q3d-author-registration-guards)
      echo "reject missing/foreign source and contradictory operation -> reload failed input/results -> correct retry -> adopt preserved original"
      ;;
    q3d-message-outcome-roundtrip)
      echo "record author input -> reference prior original -> reload -> inspect pending state -> adopt -> inspect resolved state; readonly result also survives reload and feeds the next judgment"
      ;;
    q3c-author-content-materialization)
      echo "send archive request carrying original content -> verify author bytes surface as pending world_setting candidate, explicit registration keeps the source and adoption boundary, author adoption resolves it into the archive with no pre-adoption write"
      ;;
    q3b-capability-gap-honest-reply)
      echo "send archive-write request without write capability -> verify honest capability_gap reply admits the gap, nearest-path guidance stays in the reply with no creative direction action, and no execution/adoption/production write happens"
      ;;
    au02-natural-exploration-no-slot-form)
      echo "send fuzzy creative input -> verify natural creative_exploration reply, candidate panel, no slot form, no MicroPlan, and no execution/adoption write"
      ;;
    au02-candidate-multiturn-context)
      echo "send nonce candidate prompt -> click candidate continuation -> type a plain follow-up -> verify the reply reflects prior candidate context without action/adoption/write"
      ;;
    au02-freeform-followup-after-candidate)
      echo "send fuzzy creative input -> leave candidate buttons untouched -> type a freeform follow-up -> verify plain user_message without candidate_selection, adoption, or production write"
      ;;
    au02-unadopted-candidate-no-reading-fact)
      echo "send fuzzy creative input -> do not click candidate actions -> open reading mode -> verify empty TOC and candidate text stays out of reading/work facts"
      ;;
    au02-candidate-adoption-bridge)
      echo "send fuzzy creative input -> click authorized candidate adoption -> verify adoption boundary decision without production write"
      ;;
    au05-adoption-safety-freshness)
      echo "send high-risk exploratory candidate request -> click visible authorized adoption -> verify AdoptionBoundary returns needs_confirmation without production write"
      ;;
    au05-stale-conflict-cross-work-freshness)
      echo "seed restored stale candidate -> click visible authorized adoption -> verify adoption boundary rejects without production write"
      ;;
    au05-conflict-cross-work-recovery)
      echo "seed cross-work candidate -> click visible authorized adoption -> verify adoption boundary fails with recovery without production write"
      ;;
    au05-canon-conflict-recovery)
      echo "seed canon-conflict candidate -> click visible authorized adoption -> verify adoption boundary fails with recovery without production write"
      ;;
    au05-discard-author-action)
      echo "seed adopted chapter plan -> generate chapter 1 prose draft -> click visible discard action -> verify author_action discard resolves DISCARDED without reading projection or production write"
      ;;
    p1-chapter-plan-minimum)
      echo "open real archive outline -> click start planning -> generate 12 chapter plan -> adopt -> reopen archive outline and verify adopted chapter plan"
      ;;
    au08-volume-structured-planning)
      echo "seed a work whose skeleton declares 2 planned volumes -> open real archive outline -> click start planning -> the plan comes back with a per-chapter 所属卷 assignment -> adopt -> reopen archive outline and verify two volume headers (卷名 · N章) with the chapters grouped exactly as the adopted plan assigned them -> start a real prose draft for a volume-1 chapter and verify the workbench header shows the real current volume resolved from the turn writing coordinate (never a 未定卷 placeholder) -> open reading mode and verify the TOC shows the same two volume headers while get_toc reports volume_count=2"
      ;;
    p1-chapter-draft-generation)
      echo "seed adopted chapter plan -> open real archive outline -> click generate draft for chapter 1 -> verify tentative prose draft and empty reading mode"
      ;;
    p1-prose-execution-brief)
      echo "seed chapter plan with structured chapter-2 direction -> open real archive outline -> generate chapter 2 draft -> verify scene execution brief projected (has_plan_direction + prose_execution_brief.built non-degraded with stable brief_ref) entered the prose request/trace, draft stays tentative"
      ;;
    p1-prose-revision-candidate)
      echo "seed chapter plan with an action chapter -> open real archive outline -> generate the action-chapter draft -> verify quality review surfaces evidence/reason/scope/confidence + 局部修订所选问题 action -> click it -> verify a sibling tentative revision draft is generated (revision_base points at the original), original retained, nothing auto-adopted"
      ;;
    quality-revision-action-run-anchoring)
      echo "seed a slow revision provider window -> click quality revision -> verify stable receipt + one assistant work turn + one run-bound dock -> pause -> refresh -> reconnect and resume the same bounded run -> verify independent original/revision actions"
      ;;
    p1-prose-quality-finding-roundtrip)
      echo "seed chapter plan with an action chapter carrying two planned scenes -> open real archive outline -> generate the action-chapter draft -> verify the quality review completes, the finding is attributed to planned scene 撤退（第 2 场）with brief_field_refs shown as 关联设计字段, the card states the honest scene-scope boundary, selecting it and 局部修订所选问题 produces a tentative whole-chapter revision candidate whose prompt carries 场级作用域：第 2 场（撤退）and other-scene byte-preservation instruction, and no adoption is triggered"
      ;;
    p1-prose-quality-evaluator-degrade)
      echo "seed chapter plan with a degrade chapter (summary carries a CN degrade marker) -> open real archive outline -> generate that chapter's draft -> verify the independent evaluator fails and the review honestly degrades to unavailable (本次质量复核未完成) without faking a completed/passed verdict or fabricating findings, the marker never leaks into the prose body, and the draft still stays tentative"
      ;;
    p1-prose-quality-adoption-boundary)
      echo "seed chapter plan with an action chapter -> open real archive outline -> generate the draft (finding) -> 局部修订所选问题 to get a sibling revision draft -> with both drafts pending, adopt the revision through the real adoption boundary and verify the original is NOT auto-resolved (stays independently tentative, one accept action left): revision and original each traverse their own adoption states"
      ;;
    ua01-agent-bounded-roster-to-character-design)
      echo "send compound author request from the real workbench -> verify bounded AgentRun fast ack, roster observation, re-gated character_design step, author-visible run events, and tentative character_seed without production write"
      ;;
    agent-bounded-roster-to-character-design)
      echo "run the UA-01 bounded roster-to-character-design scene and verify the observation handoff into character_design"
      ;;
    agent-step-regate)
      echo "run the UA-01 bounded scene and verify each AgentStep re-enters ExecutionOrchestrator as allow_tool before Toolbox execution"
      ;;
    agent-no-multistep-plan-bypass)
      echo "run the UA-01 bounded scene and verify the parent AgentRun is not executed as a multi-tool batch"
      ;;
    judgment-plan-multi-step)
      echo "send a complex cross-capability author request from the real workbench -> verify judgment decides plan, the model drafts a >=3-step plan spanning >=2 creative capabilities, steps execute through orchestrator gates, and the run completes with multiple pending artifacts awaiting author adoption"
      ;;
    agent-event-author-safe)
      echo "run the UA-01 bounded scene and verify agent_event payloads expose author-safe summaries/refs only"
      ;;
    agent-channel-fast-ack)
      echo "run the UA-01 bounded scene and verify user_message returns run_id before the final TurnResult"
      ;;
    agent-interrupt-safe-point)
      echo "send a slow bounded AgentRun from the real workbench -> click pause -> verify interrupt_requested and paused state for the same run_id without requesting provider execution cancel"
      ;;
    agent-cancel-target-binding)
      echo "send a slow bounded AgentRun from the real workbench -> click cancel -> verify the command targets the active run_id and requests provider execution cancel"
      ;;
    agent-steer-replan)
      echo "send a slow bounded AgentRun from the real workbench -> submit a visible steer command -> verify plan_adjusted and adjusted run goal state for the same run_id"
      ;;
    agent-natural-language-steer)
      echo "send a slow bounded AgentRun from the real workbench -> submit steering text through the main chat input -> verify it becomes agent_command steer for the active run_id without creating a second user_message or run"
      ;;
    agent-awaiting-author-steer-resume)
      echo "send an ambiguous expansion request -> open its explicit question reply -> verify blank replies are disabled -> submit author_choice with immutable source binding -> verify the same run resumes and the answered question and exact reply persist once"
      ;;
    agent-awaiting-author-input-required)
      echo "send an ambiguous expansion request -> open its explicit question reply -> verify no bare resume action and disabled empty/whitespace send -> submit author_choice -> verify same-run completion and unique answered question/reply after reload"
      ;;
    agent-bounded-refresh-live-resume)
      echo "send a slow bounded AgentRun -> pause it -> reload the workbench -> verify the channel reconnects the same live run (recovered + runtime_live) -> click resume -> verify run_resumed with resume_requested and completion without a second run or run restart"
      ;;
    agent-dead-bounded-run-expiry)
      echo "send an awaiting_author bounded AgentRun -> restart Phoenix externally -> reload -> verify the dead run degrades honestly (expired copy, restart-only action, no live commands) -> restart the task from the prefilled goal -> verify a new run_id and no agent_command to the dead run"
      ;;
    agent-loop-budget-limit)
      echo "send a bounded AgentRun request with an explicit one-step author budget -> verify the run stops awaiting_author at budget_exhausted before character_design"
      ;;
    agent-no-progress-stop)
      echo "send an author request whose diagnosis marker makes the deterministic provider explore the same read-only archive face twice -> verify two byte-identical exploration observations (same tool + query), then awaiting_author with reason_code no_progress and no final TurnResult or production write"
      ;;
    agent-plan-exhausted-awaiting-reason)
      echo "send a complex cross-capability request -> verify judgment_plan_v1 drafts an all-read-only plan, exhausts the replan budget into awaiting_author with a structural reason (plan/completed/unmet goal/checked steps/next step) -> reload keeps the reason -> reply-semantics hint/placeholder -> author supplement steers the same run to completion without a new run"
      ;;
    agent-archive-read-during-run)
      echo "send a slow bounded AgentRun from the real workbench -> open the work archive before final TurnResult -> verify the archive snapshot remains readable and read-only"
      ;;
    agent-tentative-boundary)
      echo "run the UA-01 bounded scene and verify generated character_seed remains tentative without auto adoption or production write"
      ;;
    agent-revision-orchestrator-boundary)
      echo "run the VS-00E revision candidate scene and verify revise_from_findings re-enters Orchestrator before revision Toolbox execution"
      ;;
    agent-replay-no-provider)
      echo "run the VS-00E revision candidate scene and verify revision replay_policy uses recorded frame with recall_provider=false"
      ;;
    agent-work-isolation)
      echo "send a slow bounded AgentRun from a source work -> switch to a target work before source completion -> verify late source output does not pollute the target UI"
      ;;
    agent-provider-call-budget)
      echo "run the UA-01 bounded scene and verify consumed step/tool/provider call budget counters"
      ;;
    agent-durable-resume-long-run-task)
      echo "send a durable AgentRun request from the real workbench -> checkpoint at one-step budget -> restart Phoenix -> verify recovered run_state carries LongRunTask ref and stale resume does not rerun tools"
      ;;
    agent-provider-streaming-progress)
      echo "send a provider progress AgentRun from the real workbench -> verify author-safe provider execution progress events on the unified runtime"
      ;;
    agent-provider-execution-stream-unified)
      echo "send a plain conversation AgentRun from the real workbench -> verify provider execution facts project into author-safe activity without using the historical provider_progress profile"
      ;;
    agent-provider-execution-activity-restored)
      echo "send a plain conversation AgentRun -> restore the workbench session -> verify persisted provider execution activity remains visible in the same assistant dialogue flow"
      ;;
    agent-session-transcript-lazy-page)
      echo "send a long conversation from the real workbench -> reload -> verify session transcript restores only the latest page and older messages load on author action"
      ;;
    agent-provider-execution-error-author-safe)
      echo "send a plain conversation AgentRun that hits a provider error -> verify provider error facts project into author-safe activity and the final TurnResult stays safe"
      ;;
    agent-provider-cancel-honest-boundary)
      echo "send an author-reachable slow prose provider step -> confirm termination -> verify run_id binding, cancelling state, provider execution cancel request, and terminal cancelled state"
      ;;
    agent-readonly-batch-profile)
      echo "send a readonly batch AgentRun from the real workbench -> verify batch item events, no provider calls, no artifact/adoption, and replay recall_provider=false"
      ;;
    agent-prose-drafting-with-quality)
      echo "seed chapter plan -> send direct prose request from the real workbench -> verify bounded AgentRun fast ack, next-step planning, re-gated prose-quality execution, provider usage UI, and tentative prose_fragment without production write"
      ;;
    p1-prose-companion-artifacts)
      echo "send one prose request from the real workbench -> verify prose plus character/foreshadow/world-rule/constraint candidates share one provider call, remain tentative, and selective character adoption reaches the archive"
      ;;
    wr01-chapter-mission-before-prose)
      echo "seed plan + ledgers -> send chapter-3 continuation from the real workbench -> verify the model plan schedules chapter_mission before prose_writing, the reasoning area shows 本章使命, mission basis refs stay inside the selected materials, the brief sources from chapter_mission, and no production write happens"
      ;;
    wr01-chapter-mission-author-decision)
      echo "write chapter 3 (mission stored as TENTATIVE on the chapter plan) -> open archive outline, rewrite the mission in place -> write chapter 3 again -> verify the author version is used with zero mission provider calls, the brief sources from it, and nothing is written to production"
      ;;
    wr02-planning-mission-before-outline)
      echo "seed plan + ledgers -> ask the real workbench to plan the next chapters -> verify the mechanical step order runs planning_mission before plot_outline, the reasoning area shows the planning mission narrative, basis refs stay inside the selected materials, and the outline draft stays tentative with no production write"
      ;;
    ca03-carry-registry-observability)
      echo "send one prose request and one planning request from the real workbench -> verify each creative call logs context.carry.done whose carried/gated/empty split matches the carry registry for its capability, and both artifacts stay tentative with no production write"
      ;;
    ca04-carry-gap-closure)
      echo "seed skeleton + confirmed facts/style + protagonist -> drive prose, planning and world_building from the real workbench -> verify the three newly approved carriers are actually carried (prose: work_skeleton; planning: creative_facts/style_guide; world_building: character_roster) with tentative artifacts and no production write"
      ;;
    wr01c-planning-mission-decision)
      echo "plan next chapters (mission stored as TENTATIVE on the work) -> open archive outline, rewrite the work-level mission in place -> plan again -> verify the author version is used with zero mission provider calls, the why dialog shows the structured mission block, and nothing is written to production"
      ;;
    d1-character-vacuum-to-named-roster)
      echo "seed a work with zero characters -> first prose request carries the vacuum naming directive and emits a companion character_seed -> adopt it from the candidate card -> second prose request carries the adopted name in 现有角色 roster with the directive switched to unmarked-protagonist"
      ;;
    d3-summary-lazy-repair)
      echo "adopt chapter 1 whose summary generation fails async (D3SUMFAIL) -> chapter-2 assembly read schedules lazy repair -> repair completes -> a following prose prompt carries the repaired chapter-1 summary; adoption main chain never blocked"
      ;;
    d4-planner-transient-retry)
      echo "send a chapter-3 prose request carrying D4PLANFAIL -> the plan draft first call fails transiently -> the planner retries the same prompt once and succeeds -> run completes with a tentative prose_fragment and plan_draft.retry.start logged"
      ;;
    d6-purpose-model-routing)
      echo "configure a writer purpose override through the public provider config API -> open real model settings and see the per-purpose section defaulting to follow-global -> send a prose request -> the writer provider call logs the override model while other calls keep the global model"
      ;;
    b26-author-question-roundtrip)
      echo "send real author questions -> reload stable source actions -> choose or type an answer -> verify same-run continuation, immutable input and persistent closure"
      ;;
    b27-prompt-lifecycle-consistency)
      echo "seed an adopted chapter plan -> ask for the next chapter (judgment executes to prose; writer + evaluator leave a tentative candidate, zero auto-adoption/write) -> reload and ask processing status (TENTATIVE) -> author explicitly adopts the candidate card -> reload and ask again (ACCEPTED, persisted trace + four-column chapter summary) -> reading projection shows the adopted prose -> final judgment question explores the adopted chapter plan and cites it (last round keeps deterministic-helper history from masquerading as an exploration loop)"
      ;;
    b30-chapter-renumber-roundtrip)
      echo "B30 CP4 chapter-renumber roundtrip on the real workbench: seed a two-volume work (volume 2 has three chapters whose title numbers 第11/12/13 correspond to real seq 3/4/5, each with accepted prose + accepted chapter summary) -> [T1] send the natural request '把第2卷章节编号理顺，内容不要动' and verify judgment binds maintain_chapter_structure, the candidate card shows old→new mapping (display_number_only), 保存到作品 applies the atomic seq renumber with committed_mapping/object_count/warnings while chapter id set/count/volume/title text/prose hashes/summary refs stay unchanged -> [T2] swap two named chapters 第11/12 and verify two-phase seq exchange -> [T3] re-apply dense renumber and verify idempotent no-move -> [T4] refresh and verify TOC/per-chapter reading consume the new seq with no duplicate adoption entry -> [T5] negatives (no volume named in a multi-volume work, out-of-range 第九卷, duplicate chapter numbers) clarify or reject explainably with zero write and no fallback to plot_outline/prose_writing -> [T6] on the skeleton-only work plan volumes and next volume, adopt, and verify volume blueprint stays volumes.blueprint with no Chapter row/seq; the seed harness outline-adoption with a 卷蓝图 chapter block must be rejected type_mismatch with zero rows."
      ;;
    b29-existing-character-role-revision)
      if [[ "${B29_NATIVE_MODE:-}" == "r03-candidate" ]]; then
        echo "B29 R03 candidate-only on the real workbench: send the single frozen input '指定老沈为主角'; read the actual character directory and detail, bind the unique alias target and propose ENSEMBLE_POV→PROTAGONIST. Keep the existing other protagonist and all formal facts unchanged. Capture the actual pending candidate and its same-turn identity; do not adopt or run T2–T5. Model services remain externally managed."
        return
      fi
      echo "B29 CP4 existing-character narrative-role revision on the real workbench: seed 沈砚 (ENSEMBLE_POV, alias 老沈), 顾青 (already PROTAGONIST), a second same-name 沈砚 (MINOR, alias 小沈) and 阿鸢 (SUPPORTING) plus accepted prose -> [T1] send '指定老沈为主角' and verify judgment binds revise_character_profile + character_ref, the candidate card shows the target and narrative_role ENSEMBLE_POV→PROTAGONIST, 保存到作品 updates the same character_id with receipt committed_changes/character_ref/old value/base+current fingerprint while character count/id set/other characters (顾青 PROTAGONIST)/prose hashes/memory stay unchanged -> [T2] '指定沈砚为主角' with two same-name characters asks the author for the concrete candidate with zero write -> [T3] '老沈适合当主角吗？只讨论' replies with no candidate and zero write -> [T4] refresh and reopen the real archive character roster, then ask '现在谁是主角？' and verify the multi-protagonist answer reads the updated Character.narrative_role field (memory must not substitute) -> [T5] discard a candidate keeps original values, repeat adoption is idempotent, cross-work/invalid target zeroes writes."
      ;;
    b33-authoring-intent-judgment-reliability)
      echo "B33 intent semantics on the real workbench: fixed S1 conditional no-change, S2 explanation, S3 character discussion, S6 ending discussion require a real reply with zero candidates and unchanged full canon content. No scripted author supplements or automatic question choices. S5 explicit chapter renumbering and S4 explicit prose writing require the actual execution capability, a candidate and its uniquely bound author acceptance. Results must belong to the same run/turn/topic. Seed and original six inputs remain fixed; provider/model identity is bound to observed runtime and actual Provider call logs. Model services remain externally managed and are never loaded or unloaded by this driver."
      ;;
    b28-scope-authorization)
      echo "B28-SCOPE CP3 author-scope authorization on the real workbench with the real model: seed a control chapter 第01章 + target chapter 第03章 with two accepted prose paragraphs (contains 二十五岁 in the first paragraph) -> P3 literal replace 二十五岁→三十岁 -> N1 negated whole-chapter + first-paragraph-only -> N2 read-whole-then-second-paragraph-only -> N3 read-only check with explicit no-change -> N4 conditional whole-chapter -> P1 whole-chapter rewrite -> P2 format-only plan; verify judgment/candidate payload scope/effect, adoption receipts, byte-exact target-out preservation and stable chapter identity. N3 is read-only; N4 requires independent review of the actual condition and never adopts. Keep replies, clarification and missing execution coverage distinct. Model services remain externally managed and are never loaded or unloaded by this driver."
      ;;
    au03-context-read-failure)
      echo "AU03-CONTEXT CP3 read-failure/unknown on the real workbench with the real model: seed a work with 第03章 accepted prose -> H3 baseline factual question (prompt has real facts, no availability note) -> external harness renames the SQLite chapter_summaries projection table -> H1 question in the same session: the actual provider request must carry the app availability section (read failure / unknown) and must not claim new conversation/0 chapters; author-facing result and trace observation carry the same safe status; zero canon write -> harness restores the table -> H2 question: the following request carries real work/chapter facts again with no availability note; strata real-model single-slot lifecycle unloaded after the batch."
      ;;
    b30-volume-blueprint-kind-boundary)
      echo "B30 CP4 volume blueprint/chapter type boundary on the real workbench: on the skeleton-only seed work use the real 规划卷章结构 action -> adopt the plan (volume blueprint lines must land in volumes.blueprint, Chapter rows only real chapters, no blueprint chapter/seq) -> close/reopen archive and use 规划下一卷 when visible -> adopt the scoped next-volume plan -> verify a further volume gets its own blueprint and still no Chapter row with 卷蓝图/蓝图 or blueprint-occupied seq -> read the seed harness result for an outline adoption whose chapter block title contains 卷蓝图: the persistence type guard must reject with type_mismatch and roll back with zero chapter/volume rows."
      ;;
    b28-whole-chapter-revision)
      echo "B28 CP2 whole-chapter revision on the real workbench: seed an adopted two-chapter plan plus a same-title distractor -> build two accepted prose fragments in chapter 1 through real UI generate/edit_then_accept (2517-char initial + 1075-char zero-newline continuation) -> [T0] same-title edit_then_accept binds chapter_ref without ambiguous_chapter_title or cross-chapter write -> [T1] ask '把第一章正文整理一下，只调整分段和排版，不要改字句。' and verify judgment binds chapter_ref + full coverage, writer prompt contains both fragments in order, candidate carries prose_formatting_plan + target_chapter_ref/modification_scope=format_only/adoption_effect=format_paragraphs/covered refs/expected_base_versions/source_hash and separate formatting_preview; preview adds a paragraph boundary while preserving every non-newline byte, adoption replaces the same chapter (chapter_id/seq/count unchanged, old drafts superseded, reading/refresh consume new version) -> [T2] ask to change only 二十五岁 to 三十岁 and verify whole-chapter candidate/only that spot changed/replace_scope same chapter -> [T3] refresh and duplicate-adoption idempotency -> [T4] missing accepted ref request clarifies or rejects with zero write and no new chapter."
      ;;
    b31-author-reply-run-binding)
      echo "B31/R08 native: two current live no-progress tasks -> independent discussion -> reopen Tauri -> explicitly select target -> version-bound steer -> lose committed ACK, inspect actual desktop outbox -> reopen -> identical replay, unique persistent input, other run unchanged."
      ;;
    agent-conversation-turn)
      echo "send plain conversation input from the real workbench -> verify bounded AgentRun fast ack, conversation_turn_v1 profile, final TurnResult, and no tool/write/adoption"
      ;;
    agentic-loop-plan-replan-reasoning)
      echo "send a D6 conversation AgentRun from the real workbench -> verify initial short AgentPlan, provider-sourced plan_revised, one replan budget consumed, and completed no-tool TurnResult"
      ;;
    agentic-loop-no-deviation-direct)
      echo "send a normal conversation AgentRun from the real workbench -> verify one complete AgentPlan, zero plan_revised events, zero replans, and completed no-tool TurnResult"
      ;;
    agent-plan-native-tool-calling-protocol)
      echo "send a D6 conversation AgentRun from the real workbench -> verify AgentPlan draft and revision structures are carried by provider-native tool calls"
      ;;
    agentic-loop-budget-deviation-replan)
      echo "send a budget-limited conversation AgentRun from the real workbench -> verify D5 shortfall TurnResult offers step choices, and checking two steps in the selection panel expands budget and resumes the same run"
      ;;
    agentic-loop-tool-failure-replan)
      echo "send a prose AgentRun whose writer provider fails -> verify D1 tool failure triggers provider-sourced plan_revised before awaiting author"
      ;;
    agentic-loop-quality-deviation-replan)
      echo "send a prose AgentRun with an actionable quality finding -> verify D2 quality deviation triggers provider-sourced plan_revised before awaiting author"
      ;;
    agentic-loop-gate-deviation-replan)
      echo "send a high-risk prose AgentRun -> verify D4 Orchestrator gate deny triggers provider-sourced plan_revised without dispatching the writer"
      ;;
    agentic-loop-deterministic-gap-replan)
      echo "send a prose continuation for a missing chapter -> verify D7 deterministic gap triggers provider-sourced plan_revised without provider writer dispatch"
      ;;
    agent-plot-outline-with-context)
      echo "send a chapter outline request from the real workbench -> verify bounded AgentRun fast ack, plot_outline_with_context_v1 profile, re-gated plot_outline execution, and tentative outline_draft without production write"
      ;;
    agent-world-building-with-context)
      echo "send a world-building foreshadowing request from the real workbench -> verify bounded AgentRun fast ack, world_building_with_context_v1 profile, re-gated world_building execution, and tentative foreshadowing_seed without production write"
      ;;
    agent-world-building-style-rule-with-context)
      echo "send a writing-rule world-building request from the real workbench -> verify bounded AgentRun fast ack, world_building_with_context_v1 profile, re-gated world_building execution, and tentative style_rule_seed without production write"
      ;;
    agent-character-evolution-with-context)
      echo "create an existing character, then send a character evolution request from the real workbench -> verify bounded AgentRun fast ack, character_evolution_with_context_v1 profile, re-gated character_evolution execution, and tentative character_evolution_seed without production write"
      ;;
    b25-chapter-identity-unification)
      echo "seed two same-title chapters + one continuation candidate whose target_chapter_ref points at the second chapter -> open real workbench, accept the restored candidate -> verify archive outline keeps two same-title chapters, reading mode renders both with only the ref-target chapter carrying legacy+continuation prose, and TOC/word counts reflect the target chapter only"
      ;;
    p1-chapter-adoption-reading)
      echo "seed a two-scene chapter-1 plan -> generate chapter 1 prose draft -> click accept -> open reading mode -> verify chapter prose and effective word counts (book total + chapter) match the visible adopted prose, and the planned first scene title is never used as the whole-chapter scene row title or rendered as a fake reading heading"
      ;;
    au07-state-trace-adoption-replay)
      echo "seed adopted chapter plan -> generate chapter 1 prose draft -> click accept through adoption boundary -> verify adoption/projection carry replayable StateTrace refs"
      ;;
    au07-behavior-trace-terminal-replay)
      echo "seed adopted chapter plan -> request high-risk rewrite -> click visible reject/cancel -> verify cancelled action turn records terminal BehaviorTrace close/resolution refs for replay"
      ;;
    p1-word-count-audit)
      echo "seed adopted chapter plan -> generate and adopt a sub-1000-word chapter -> open reading mode -> verify the chapter is marked 短章 and the P1 milestone progress shows not-met"
      ;;
    p1-chapter-word-count-target)
      echo "seed adopted chapter plan -> type a chapter-1 prose request with an explicit target length -> planner recognizes target_word_count -> generate + adopt -> reading mode shows chapter effective word count close to the requested target"
      ;;
    au13-arc-ledger-roundtrip)
      echo "seed adopted chapter plan + adopted character roster -> generate + adopt chapter-1 prose (roster character woven) -> arc ledger auto-updates (ledger.update.done) -> ask the ledger question in chat -> judgment explores archive_read(ledgers) and the reply cites the real arc entry visibly -> chapter-2 prose request carries the progress_state projection (context.progress_state.done)"
      ;;
    au13-review-adjudication-roundtrip)
      echo "seed 4 adopted characters with STALLED arc entries plus a target length, a 第一卷终局 chapter-4 plan, planned_volumes=4 and 3 fact volumes with 2 missing blueprints -> threads panel readonly view (five threads + honest empty report) -> click full-review action to start the real ledger_reconciliation_v1 run -> report materialized with 8 findings (4 arc stalled + VS-00G R7 premature finale + VS-00J R10 volume plan mismatch + 2x R11 volume missing blueprint carrying source refs/revise_design) -> adjudicate each finding with a distinct disposition (accept_drift / dismiss evidence log / revise_design + revise_prose correction intents via real user_message, premature finale and 3 volume-debt findings via revise_design) -> report turns fully dispositioned"
      ;;
    au13-revise-prose-sibling)
      echo "seed adopted chapter-1 prose + STALLED arc entry -> full review report -> revise_prose disposition sends the rewrite correction intent -> high-risk confirm -> sibling revision candidate stays pending prose_fragment -> reading projection still shows the original seeded prose (original preserved)"
      ;;
    au14-fact-inventory-roundtrip)
      echo "seed accepted chapter prose with empty setting archives -> open the real archive -> click fact inventory -> fact_inventory_v1 reads accepted material and returns character/rule/foreshadowing/planning tentative candidates -> adopt one character and one rule -> pick 目标体量 in the multi-suggestion planning candidate group and verify the accept button says 采纳方案 A 为全书规划 (never 保存…到作品档案) -> verify only adopted items enter archive projections while the rest stay pending -> run fact inventory again so the model re-proposes the already accepted 沈砚 -> adopting the same name raises require_confirmation with a card that names the existing role and explains 别名/改名 -> archive still holds one 沈砚 row until the author confirms, then two"
      ;;
    au14-finding-inventory-arc-loop)
      echo "seed 10 accepted chapters with an empty character archive -> full review materializes protagonist_undermaterialized -> click the finding-bound fact inventory action -> adopt the proposed protagonist -> generate and adopt chapter 11 -> verify the protagonist arc ledger starts without history backfill"
      ;;
    vs00g-trigger-c)
      echo "two independent ten-chapter works -> R5 dialogue proposal once while open -> dismiss and rebind active finding -> no proposal after native restore/rescan -> second work starts fact inventory only after explicit click"
      ;;
    au14-assumption-confirm-roundtrip)
      echo "seed accepted chapter prose with an empty character archive -> start fact inventory from the archive overview -> completion auto-materializes the protagonist as a provisional assumption with a visible notice -> overview shows the provisional section with badge, protagonist row, and confirm/discard actions -> click confirm -> assumption converts in place into exactly one accepted character and the provisional section disappears"
      ;;
    au14-assumption-provisional-injection)
      echo "seed 10 accepted chapters with an empty character archive -> start fact inventory to activate the provisional protagonist assumption -> generate the next chapter and verify mechanical preparation counts the active assumption as protagonist presence (design_missing without protagonist, provisional prompt marker) -> discard the assumption from the overview -> generate another chapter and verify the protagonist absence directive is restored"
      ;;
    au12-character-identity-merge)
      echo "seed duplicate same-name character rows plus an alias row with two arc ledger entries (m4b specimen shape) -> open the real archive character tab -> author merges the duplicate row then the alias row through the merge dialog (target choice, keep-name choice, consequence copy) -> roster collapses to a single row showing the absorbed alias -> threads panel arc summary unifies to a single subject -> merging performs no adoption/prose/memory write -> fact inventory re-proposes the merged alias as a new character -> adopting it hits the alias-aware duplicate confirmation naming the canonical row -> author rejects and the archive stays a single aliased row with zero accepted adoption"
      ;;
    au14-foreshadow-resolution-roundtrip)
      echo "seed a three-chapter plan with two written chapters and an adopted foreshadow expected to resolve by chapter 1 (overdue) -> threads panel shows the hidden foreshadow with zero arc entries -> full review reports foreshadowing_overdue naming the expectation -> a chapter-3 prose request injects the information progress_state section (zero arc entries prove the info section) -> fact inventory checks the unresolved list and proposes a resolution anchored to the ledger ref -> author clicks 确认伏笔已回收 -> ledger entry turns REVEALED through the adoption boundary and the threads panel shows 已揭示"
      ;;
    judgment-explore-internal)
      echo "seed adopted chapter plan -> generate + adopt a chapter-1 prose draft -> ask a prose-only fact question in chat -> judgment decides explore -> prose_search retrieves adopted prose -> reply cites the fact with its source chapter"
      ;;
    judgment-explore-chapter-plan)
      echo "seed adopted chapter plan (no prose) -> ask what a chapter is planned to cover -> judgment decides explore -> chapter_read retrieves design-state plan -> reply cites the plan content with its chapter"
      ;;
    judgment-explore-chapter-full-read)
      echo "seed two same-title chapters (one planned distractor + one adopted 7000-char target) -> author asks to review the whole chapter for duplicates -> judgment decides explore with the unique chapter_ref from the chapter index -> chapter_read returns page 1 (chars 1-6000) -> judgment copies the continuation footer JSON verbatim -> chapter_read returns page 2 (chars 6001-7000, no footer) -> reply cites the last-page-only fact; author-visible feedback stays human readable (no internal tool id / chapter_ref / UUID / JSON / offset)"
      ;;
    b71-first-consumer)
      echo "reuse the full-read author journey -> verify the actual provider request body keeps assistant tool_call and tool observation linked by call_id -> observation carries chapter refs and next_offset -> application_base does not duplicate observation content -> exploration stays read-only"
      ;;
    b71-authoring-planning)
      echo "真实工作台发起可恢复的跨能力计划 -> 独立起草短计划 -> 重规划补齐角色/世界设定 -> 同一run两类待采纳候选 -> 打开为什么；验证原生历史、阶段工具、逐call闭合、durable重规划预算和零canon写入"
      ;;
    b71-authoring-transcript)
      echo "seed chapter plan -> external writer timeout -> author chooses a scoped retry on the real workbench -> same run continues -> native tentative/quality calls and application results accumulate in one durable authoring transcript"
      ;;
    b71-authoring-revision)
      echo "真实档案里语义定位第02章：矿区追击战 -> 从页面生成源正文并等待质量发现 -> 点击局部修订所选问题 -> 提交新 bounded 修订 run -> 两次真实原生调用（首轮 arguments={} 产生 provider_response_invalid failed validation、次轮合法 local 修订） -> 原稿保留、修订候选独立、Why 零 Provider 调用且 canon 仅新增受理回执"
      ;;
    b71-authoring-pending)
      echo "空作品/活动会话 -> 输入带随机 nonce 的 Q1B 原文登记原稿 -> 输入只改沈砚为林渡的修订请求 -> 两稿同会话并存并查看修订 Why（持久 replay/0 Provider） -> 按修订稿可见标题/正文所属 AX 结构保存 -> 原稿仍待采纳后按语义放弃并确认 -> 关闭重启本批精确应用并恢复同 work/session -> 新问句进入新 run，实际请求消费 ACCEPTED/DISCARDED refs/状态与 judgment-only 权限"
      ;;
    au04-confirm-before-execute)
      echo "seed adopted chapter plan -> type a high-risk rewrite request in chat -> confirmation card arrives over the real wire (no tool call, no production write) -> click confirm -> ConfirmationBinding re-gate allows -> prose_writing produces a tentative draft pending adoption"
      ;;
    au04-confirmation-tool-failure-recovery)
      echo "seed adopted chapter plan -> type a high-risk rewrite request that makes the test provider fail during confirmed prose_writing -> click confirm -> verify failed TurnResult is visible and no pending draft or production write is created"
      ;;
    au04-confirm-idempotency-ui)
      echo "seed adopted chapter plan -> type a high-risk rewrite request in chat -> confirmation card arrives -> rapidly click confirm twice -> verify duplicate confirm is suppressed or deduped and prose_writing/pending artifact stay single-shot"
      ;;
    au04-stale-confirmation-ui)
      echo "seed adopted chapter plan -> type a high-risk rewrite request in chat -> confirmation card arrives -> send a follow-up message before confirming -> click old confirm if visible -> verify stale confirm cannot dispatch prose_writing or create a pending draft"
      ;;
    au06-single-active-confirmation)
      echo "seed adopted chapter plan -> open two overwrite confirmations before acting -> verify the old behavior is explicitly superseded (history/resolution ref) and only the latest confirmation adopts once"
      ;;
    au04-confirmation-ttl-ui)
      echo "seed an expired confirmation turn_result -> restore it in the real workbench -> click visible confirm -> verify expired confirm is rejected without prose_writing or pending draft"
      ;;
    au04-disabled-confirmation-action-ui)
      echo "seed a confirmation turn_result with disabled confirm action -> restore it in the real workbench -> verify confirm is visible but disabled and no author_action/tool/pending draft is produced"
      ;;
    au04-history-confirmation-readonly)
      echo "seed a historical exited session containing a live confirmation turn_result -> open it from the real workbench read-only view -> verify confirmation actions are hidden and no author_action/tool/pending draft is produced"
      ;;
    au04-cross-work-confirmation-guard)
      echo "seed source and target works -> verify source confirmation is visible in source work -> switch to target work through real menu -> verify source confirmation is hidden and no author_action/tool/pending draft is produced -> return to source work"
      ;;
    au04-latest-context-rebase-confirmation)
      echo "seed a restored confirmation turn_result -> select it in the real workbench -> rename the current work through the real work menu -> click confirm -> verify ConfirmationBinding and trace consume the renamed work revision/title"
      ;;
    au10-workbench-matrix-layout)
      echo "seed adopted chapter plan -> launch real workbench at 1280x800 -> verify top/status/input/rail layout -> send ordinary message and open why -> drive candidate authorized action -> save prose draft -> read adopted projection"
      ;;
    au10-workbench-recovery-taskstate)
      echo "seed adopted chapter plan -> generate and adopt prose from real workbench -> click real export button -> verify task_state RUNNING/CHECKPOINT/COMPLETED streams to the workbench status bar"
      ;;
    au10-workbench-recovery-disconnect-timeout)
      echo "configure an unreachable provider through the product provider API -> send a real workbench message -> verify recoverable failure clears loading and the following turn succeeds after provider recovery"
      ;;
    au10-workbench-recovery-provider-timeout)
      echo "start a hanging OpenAI-compatible endpoint -> configure LM Studio runtime to it -> send real workbench message -> verify provider timeout clears loading and following turn succeeds after provider recovery"
      ;;
    agent-provider-slow-stream-liveness)
      echo "start a slow-but-continuously-streaming OpenAI-compatible endpoint (700ms per chunk, ~8.4s total) -> configure LM Studio runtime to it with a 3s legacy timeout window -> send a real workbench message -> verify the live stream is not killed, author-visible elapsed time appears, and a normal reply TurnResult is produced"
      ;;
    au10-workbench-recovery-reconnect)
      echo "stop the slice Phoenix service from the external driver -> verify the real workbench disables input and shows offline -> restart the service -> verify websocket rejoins and a following turn succeeds"
      ;;
    au10-workbench-recovery-cancel-waiting)
      echo "seed adopted chapter plan -> type a high-risk rewrite request -> verify confirmation waiting state -> click visible reject/cancel -> verify cancelled TurnResult closes behavior without writes and a following turn succeeds"
      ;;
    au10-workbench-render-stability)
      echo "launch real workbench -> send ordinary turn through real input -> open/close archive -> create a second work and send a turn -> switch back through the real work menu -> verify no blank frames, no message remounts, no non-user scroll jumps, and stable chat/input/composer geometry"
      ;;
    b17-writer-timeout-steer)
      echo "seed adopted chapter plan -> click real generate-prose action -> writer provider times out twice -> verify assistant activity line shows the real timeout summary and control dock offers scoped retry -> click retry -> verify non-empty steer on the same run recovers it to completed with pending prose"
      ;;
    e2e-01-downgrade-real-page)
      echo "seed adopted chapter plan -> open real archive -> click visible new action -> real planner returns a multi-step MicroPlan -> orchestrator downgrades at action_scope with no tool, author_action, adoption, or production write"
      ;;
    e2e-01-readonly-tool-trace)
      echo "seed accepted character dossier -> type a visible read-only character list request -> planner allows character_roster -> toolbox succeeds without writes -> external query proves TraceRepository.list_by_turn contains tool trace refs"
      ;;
    e2e-01-replay-report)
      echo "seed accepted character dossier -> type a visible read-only character list request -> build ReplayReport from persisted trace -> verify no-provider structural replay and VS-06 six required questions"
      ;;
    au07-tooltrace-registry-redacted-io)
      echo "seed accepted character dossier -> type a visible read-only character list request -> verify persisted ToolTrace carries registry snapshot, contract/grant summary, redacted IO summaries, and no-provider ReplayReport chain"
      ;;
    e2e-01-channel-action-security)
      echo "open a real Tauri workbench -> join the same work/session with an external protocol socket -> send forged author_action payloads -> verify server-held turn_result rejects invented and stale actions"
      ;;
    au12-work-profile-overview)
      echo "create a real work with seed profile fields -> open real workbench archive -> click profile overview -> verify work genre/selling point/target reader/tone render from get_work_profile without leaking internal ids"
      ;;
    au12-profile-read-failure-degrade)
      echo "create a real work with seed profile fields -> externally stop the slice Phoenix service -> open real archive overview -> verify honest profile read failure and no-write boundary -> restart service -> click retry -> verify real fields recover"
      ;;
    au12-correction-intent-roundtrip)
      echo "create a real work -> open real archive profile overview -> click visible profile correction action -> verify explicit field/value work_skeleton_suggestion pending -> accept writes works.main_goal -> overview/API/new-session request consume it, no world_setting memory"
      ;;
    b47-canon-freshness)
      echo "seed three real works (stale / conflict / fresh) -> open each from the real workbench work menu -> click the pending prose revision 保存为章节正文 -> verify stale/conflict are blocked with zero write and author-safe recovery copy, fresh adoption supersedes old drafts and materializes the candidate as the single accepted prose"
      ;;

    au12-work-profile-status-isolation)
      echo "seed accepted and empty works -> switch through the real work menu -> verify profile status, missing fields, archive tab isolation, UUID redaction, and no-write boundary"
      ;;
    vs00c-cp0-missing-chapter-block)
      echo "seed adopted chapter plan (has chapter 1, no chapter 99) -> type a natural-language continuation request for a non-existent chapter -> planner names the chapter but cannot match it -> WritingCoordinate + MissingPolicyResult block before tool dispatch -> honest 'chapter not found' reply with no provider call and no creative card"
      ;;
    vs00c-cp3-structured-context)
      echo "seed adopted chapter plan -> open real archive outline -> click generate draft for chapter 2 -> verify structured chapter plan context (target summary + previous/next position) reaches prose_writing before provider call"
      ;;
    vs00c-cp4-chapter-plan-structure)
      echo "open real archive outline -> generate structured chapter plan -> adopt -> click generated chapter draft -> verify E18-E22 plan_direction materializes and reaches prose_writing before provider call"
      ;;
    vs00c-cp5-reader-effect-brief)
      echo "open real archive outline -> generate structured chapter plan -> adopt -> click generated chapter draft -> verify ReaderEffectBrief and non-authoritative self_report reach prose_writing"
      ;;
    p1-export-minimum)
      echo "seed adopted chapter plan -> generate + adopt chapter 1 prose -> reading mode -> click export -> backend assembles full markdown from accepted work facts and writes the file -> driver reads the real exported file and verifies ordered toc, adopted prose and honest placeholders"
      ;;
    ua01-agent-run-failed-log-join)
      echo "seed chapter plan -> send existing UA01PROVIDERFAIL creation request -> final run_failed with author-safe fallback -> verify wire/app-log/DB turn/work/session/run join and zero adoption/write"
      ;;
    au08-reading-projection-failure-recovery)
      echo "seed chapter plan -> generate + adopt chapter 1 prose -> reading STALE -> inject one get_chapter_content error -> FAILED without stale-as-latest -> manual retry restores accepted prose with no production write"
      ;;
    au08-reading-readonly-no-write)
      echo "seed adopted chapter plan -> generate + adopt chapter 1 prose -> enter reading mode -> verify export/return stay readonly with no author_action, adoption, tool execution, user_message, or production write"
      ;;
    au08-reading-return-context)
      echo "seed adopted chapter plan -> generate + adopt chapter 1 prose -> enter reading mode -> return to workbench -> send follow-up and verify same work/session context"
      ;;
    p1-plan-incremental)
      echo "seed adopted 12-chapter plan -> type a natural-language request to continue planning -> outline_draft with continuing chapter numbers -> adopt -> toc appends new planned chapters in seq order without touching existing chapters"
      ;;
    p1-chapter-edit-then-accept)
      echo "seed adopted chapter plan -> generate chapter 1 prose draft -> click edit-then-accept -> rewrite prose in dialog -> adopt edited -> open reading mode -> verify edited prose shown and word count equals edited text"
      ;;
    p1-chapter-overwrite-confirm)
      echo "seed adopted chapter plan -> adopt chapter 1 prose -> re-generate + adopt same chapter -> overwrite requires confirmation -> click confirm -> re-gate adopts in place -> reading mode shows single chapter (no duplicate)"
      ;;
    p1-chapter-expansion)
      echo "seed adopted chapter plan -> generate + adopt chapter 1 (short) -> natural-language multi-turn continuation (AI recognizes continuation intent + target chapter) -> each continuation appends a new scene -> reading mode shows single chapter accumulating past 1000 words (短章 -> 达标)"
      ;;
    p1-chapter-expansion-multichapter)
      echo "seed adopted chapter plan -> type natural-language draft requests for chapters 1/2/3 in turn -> each chapter's prose files into its own planned chapter (no cross-chapter contamination) -> reading mode TOC shows full plan with chapters 1/2/3 written in order"
      ;;
    au09-memory-create-recall)
      echo "open memory page from real workbench -> create + confirm a governed memory -> back to workbench -> send a related message -> memory recalled into context/prompt -> why panel shows the confirmed memory as an author-safe source"
      ;;
    au09-archive-stats-current)
      echo "seed a current work with accepted character, confirmed memories, structure, and drafts -> open real workbench archive -> verify overview stats, foreshadowing detail, rule tab, and foreign-work exclusion from current archive"
      ;;
    au09-memory-management-entry)
      echo "open memory page from real workbench -> create + confirm + lock memory -> locked memory still recalls -> unlock + deprecate it, create + archive another memory -> later related message excludes deprecated/archived memories from context and why"
      ;;
    au09-memory-management-filter-matrix)
      echo "open memory page from real workbench -> create distinct current-work memories -> drive visible keyword/type/scope/status/locked filters -> verify each filter and a combined matrix isolate only the matching rows"
      ;;
    au09-memory-trace-roundtrip)
      echo "open memory page from real workbench -> create + confirm + lock memory -> view lifecycle trace -> recall locked memory -> unlock + deprecate and archive memories -> verify trace explains terminal exclusion and why omits terminal content"
      ;;
    au09-adopt-setting-recall)
      echo "generate an explicit foreshadowing/rule artifact from the archive -> adopt it into confirmed recallable governed memory -> send a related message -> setting recalled into context/prompt -> why panel shows it as an author-safe source"
      ;;
    au09-character-dossier-roundtrip)
      echo "open real archive character tab -> click create character -> generate character_seed -> adopt through the adoption boundary -> reopen character tab and verify the Character dossier is visible -> click create again and verify the next role-design turn receives existing Character context"
      ;;
    au09-character-role-taxonomy-protagonist-policy)
      echo "ask 'who is the protagonist' before any protagonist -> assistant honestly reports a missing protagonist with no write -> design a protagonist character with structured narrative_role and adopt it -> archive character tab shows the 主角 label -> ask 'who is the protagonist' again -> assistant answers the protagonist name, still read-only"
      ;;
    au09-work-direction-memory-recall)
      echo "adopt a real candidate direction -> verify WORK_DIRECTION memory + new-session recall prompt -> deprecate in memory page -> verify no later recall"
      ;;
    au09-memory-taxonomy-write-policy)
      echo "design a character and adopt it into the Character dossier (writes no memory) -> memory page has no character memory -> update the character's current state and adopt the character_evolution_seed -> a typed character memory (当前状态) is written and shown in the memory page with the input nonce preserved"
      ;;
    au09-memory-list-ux-redesign)
      echo "create memories of different types and confirm one / deprecate another -> the memory list renders on the global light theme with semantic status labels (已确认/已弃用 not raw enums), type labels, per-row recall value, de-emphasized terminal rows, and no overlap"
      ;;
    au09-character-candidate-per-item-adoption)
      echo "design two character candidates in one turn -> each candidate gets its own selector and action target -> select and adopt only the second candidate -> the first candidate stays selectable and never enters the work -> archive character tab shows only the adopted candidate"
      ;;
    au12-archive-concurrent-model-run-read-snapshot)
      echo "load the work archive once -> send a deliberately slow chat turn -> open the archive during model execution -> overview keeps the last-known work profile snapshot (not blank) with an honest loading indicator and no extra user_message/author_action -> archive refreshes after the turn completes"
      ;;
    au09-validity-window-recall)
      echo "seed current position=chapter 5 + an out-of-window memory (ch1-2) + an unwindowed memory -> send a message matching both -> only the in-window memory recalls -> why panel shows the in-window source and excludes the out-of-window one"
      ;;
    b64-coordinate-memory)
      echo "seed chapters 1-10 (position=10, chapter 3 empty) + early-window/future-window/unwindowed memories -> write chapter 3 -> writer prompt contains only early+unwindowed facts and Why shows target-chapter filter -> new session write chapter 3 -> new chapter 11 -> writer prompt contains future+unwindowed, excludes expired early"
      ;;
    b47-c07-character-freshness)
      echo "seed two works with pending character narrative-role revisions: stale (overall fingerprint changed by summary update, old_role still matches) and fresh -> real workbench click 保存到作品 -> stale rejected with zero character write; fresh updates role to PROTAGONIST only"
      ;;
    au09-cross-work-memory-isolation)
      echo "seed two works with conflicting memory keywords -> switch A then B from the real work menu -> verify B archive/memory page/recall/why only show current-work memories and exclude A"
      ;;
    au09-au03-session-memory-layering)
      echo "seed active/historical canonical history and confirmed memory -> open history read-only -> return active -> bind the provider request to the author turn and verify history, work and memory layering"
      ;;
    au03-session-history-readonly)
      echo "search historical session from real workbench -> open read-only transcript -> verify input/send disabled and pending adoption not restored -> return to active session"
      ;;
    au03-session-new-active)
      echo "seed active session -> click new session from real workbench -> verify previous active exits/read-only -> send first new-session turn with empty conversation context"
      ;;
    au03-branch-from-history)
      echo "search historical session from real workbench -> open read-only transcript -> click from-here continue -> verify a new active branch session records source_session_ref/source_turn_ref without copying old transcript"
      ;;
    au03-archive-session-filter)
      echo "search historical session from real workbench -> open read-only transcript -> archive it -> verify default list hides archived session while explicit search can reopen it read-only"
      ;;
    au03-current-work-context-ssot)
      echo "open a historical read-only session, return to active session, send a work-fact question -> verify latest Work snapshot and active session transcript enter prompt without historical transcript leakage"
      ;;
    au11-quality-diagnosis-message-envelope)
      echo "seed work with adopted chapter context -> send a quality diagnosis request from the real workbench -> open why -> verify VS-00D three-layer envelope, concrete tradeoffs, and no tool/adoption/write"
      ;;
    au11-missing-workstate-policy)
      echo "create a real work with no chapter/prose/person state -> send missing-context quality diagnosis from the real workbench -> verify explicit WorkState missing, honest assistant response, why summary, and no tool/adoption/write"
      ;;
    au03-context-source-ui)
      echo "seed work/session/memory context -> send real workbench turn -> open why panel -> verify author-safe source summaries"
      ;;
    au07-trace-why-entry)
      echo "send real workbench discussion turn -> open why panel from the message stream -> verify author-safe trace summary, no provider replay, and no production write"
      ;;
    au07-gate-reason-why)
      echo "seed adopted chapter plan -> open real archive -> click visible multi-step revision action -> verify action_scope downgrade -> open why panel -> verify author-safe gate/reason explanation, no provider replay, and no production write"
      ;;
    au07-persisted-trace-query)
      echo "send real workbench discussion turn -> persist trace -> reload restored old turn -> open why panel -> verify scoped persisted replay query, no provider replay, and no production write"
      ;;
    au07-partial-replay-ui)
      echo "send real workbench discussion turn -> insert an incomplete persisted trace in the same work/session/turn scope from the external harness -> reload restored old turn -> open why panel -> verify partial replay warning, missing refs, no provider replay, and no production write"
      ;;
    au07-trace-query-scope-negative-matrix)
      echo "send real workbench discussion turn -> persist trace -> reload restored old turn -> verify valid replay works and cross-work/cross-session/missing-turn replay API requests return 404 without trace body or UI side effects"
      ;;
    au07-tooltrace-registry-redacted-io)
      echo "seed accepted character dossier -> type a visible read-only character list request -> verify persisted ToolTrace carries registry snapshot, contract/grant summary, redacted IO summaries, and no-provider ReplayReport chain"
      ;;
    *)
      echo "seed long active session -> send real workbench turn -> verify prompt uses early summary plus latest transcript window"
      ;;
  esac
}

drive_external_ui() {
  cd "$PROJECT_ROOT/frontend"
  if [[ "$NATIVE_SYSTEM_DRIVER" == "1" ]]; then
    node --input-type=module - "$ARTIFACT_DIR" "$API_URL" "$TAURI_SLICE_HOME" "$SLICE_VERIFY_PROVIDER" "$SLICE_ID" "$PHOENIX_PORT" "${NATIVE_PROXY_PID:+$NATIVE_PROXY_PORT}" "$$" "$PHX_PID" "$NOVEL_TEST_DB_DIR" "$PROVIDER_STREAM_PORT" "$PROVIDER_STREAM_CONTROL_PORT" <<'READY'
import fs from "node:fs";
import path from "node:path";
import { randomUUID } from "node:crypto";
const [dir, api, home, provider, sliceId, backendPort, transportPort, runnerPid, backendPid, databaseDir, providerStreamPort, providerStreamControlPort] = process.argv.slice(2);
const ownedPorts = { backend: Number(backendPort), transport: transportPort ? Number(transportPort) : null,
  provider_stream: providerStreamPort ? Number(providerStreamPort) : null,
  provider_stream_control: providerStreamControlPort ? Number(providerStreamControlPort) : null };
if (!Object.values(ownedPorts).filter((port) => port !== null).every((port) => Number.isInteger(port) && port > 0 && port <= 65535)) throw new Error("invalid owned port");
// 开发 CLI 运行无 app 包元数据的二进制，macOS 应用发现无法按路径定位。
// 仅为同一二进制补包装，供外部系统 UI 驱动；不改变产品代码。
const runRef = randomUUID();
const bundle = path.join(dir, "AI Novel Studio.app");
const profile = `b26-native-${Date.now()}`;
// 直接使用Tauri产出的原生bundle，保留原生CFBundleExecutable；不再用shell充当应用入口。
fs.cpSync(path.resolve("src-tauri/target/debug/bundle/macos/AI Novel Studio.app"), bundle,
  { recursive: true, force: false, errorOnExist: true, verbatimSymlinks: true });
const { execFileSync } = await import("node:child_process");
const plistPath = path.join(bundle, "Contents", "Info.plist");
const plist = JSON.parse(execFileSync("plutil", ["-convert", "json", "-o", "-", plistPath], { encoding: "utf8" }));
plist.LSEnvironment = { ...(plist.LSEnvironment ?? {}), AI_NOVEL_DESKTOP_PROFILE: profile };
const plistJson = path.join(dir, "native-info.json");
fs.writeFileSync(plistJson, JSON.stringify(plist));
execFileSync("plutil", ["-convert", "xml1", "-o", plistPath, plistJson]);
execFileSync("codesign", ["--force", "--deep", "--preserve-metadata=entitlements,requirements,flags", "--sign", "-", bundle]);
const bundleIdentifier = plist.CFBundleIdentifier;
const nativeExecutable = plist.CFBundleExecutable;
if (nativeExecutable !== "app") throw new Error("unexpected native executable");
fs.writeFileSync(path.join(dir, "native-driver-ready.json"), JSON.stringify({ run_ref: runRef, bundle_identifier: bundleIdentifier,
  app_path: bundle, native_executable: nativeExecutable, app_mode: "embedded-native", desktop_profile: profile, provider,
  slice_id: sliceId, ready_at: new Date().toISOString(), api_url: api, tauri_home: home, driver: "external-system-ui",
  browser_driver_started: false, owned_ports: ownedPorts,
  backend_owner: { runner_pid: Number(runnerPid), backend_pid: Number(backendPid),
    database_path: fs.realpathSync(path.join(databaseDir, "ai_novel_studio_test.sqlite3")) } }, null, 2));
READY
    echo "[tauri-slice-verify] Native driver bundle/resources ready for external system UI driver (app window not observed yet)."
    # 与浏览器 driver 同样由 builtin wait 接住信号，避免 Bash 等前台 node 结束后才执行 TERM trap。
    local native_watch_pids=("$PHX_PID")
    if [[ -n "$NATIVE_PROXY_PID" ]]; then native_watch_pids+=("$NATIVE_PROXY_PID"); fi
    if [[ -n "$PROVIDER_STREAM_PID" ]]; then native_watch_pids+=("$PROVIDER_STREAM_PID"); fi
    node "$PROJECT_ROOT/scripts/native_ui_wait.mjs" wait "$ARTIFACT_DIR" "$API_URL" "${native_watch_pids[@]}" &
    UI_DRIVER_PID=$!
    # Managed desktop cases share the original supervisor and owned cleanup.
    case "$SLICE_ID" in
      au02-candidate-adoption-bridge)
        node "$PROJECT_ROOT/scripts/native_au02_direction.mjs" drive "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
        NATIVE_CUA_PID=$!
        ;;
      b26-author-question-roundtrip)
        node "$PROJECT_ROOT/scripts/native_b26_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
        NATIVE_CUA_PID=$!
        ;;
      q3d-message-delivery-recovery)
        node "$PROJECT_ROOT/scripts/native_q3d_delivery.mjs" drive "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
        NATIVE_CUA_PID=$!
        ;;
      b31-author-reply-run-binding)
        node "$PROJECT_ROOT/scripts/native_b31_evidence.mjs" drive "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
        NATIVE_CUA_PID=$!
        ;;
    esac
    local driver_rc=0
    while kill -0 "$UI_DRIVER_PID" 2>/dev/null; do
      if [[ -n "$NATIVE_CUA_PID" ]] && ! kill -0 "$NATIVE_CUA_PID" 2>/dev/null; then
        wait "$NATIVE_CUA_PID" || driver_rc=$?
        NATIVE_CUA_PID=""
        if (( driver_rc != 0 )); then
          tail -n 20 "$ARTIFACT_DIR/native-driver.log" >&2
          return "$driver_rc"
        fi
        [[ -f "$ARTIFACT_DIR/native-ui-complete.json" ]] || { echo "native driver exited without completion" >&2; return 1; }
      fi
      if [[ -f "$ARTIFACT_DIR/native-backend-restart-request.json" && ! -e "$ARTIFACT_DIR/native-backend-restart-accepted.json" ]]; then
        restart_owned_backend
      fi
      sleep 0.25
    done
    wait "$UI_DRIVER_PID"
    UI_DRIVER_PID=""
    if [[ -n "$NATIVE_CUA_PID" ]]; then
      wait "$NATIVE_CUA_PID"
      NATIVE_CUA_PID=""
    fi
    return
  fi
  if [[ "$SLICE_ID" == "su01-local-secret-file-roundtrip" ]]; then
    CLANG_MODULE_CACHE_PATH=/private/tmp/ans-local-secret-file-clang \
      HOME="$TAURI_SLICE_HOME" \
      SLICE_VERIFY_SECRET_FILE_PHASE="save" \
      SLICE_VERIFY_BASE_URL="http://127.0.0.1:${VITE_PORT}" \
      SLICE_VERIFY_API_URL="$API_URL" \
      SLICE_VERIFY_ARTIFACT_DIR="$ARTIFACT_DIR" \
      SLICE_VERIFY_PROJECT_ROOT="$PROJECT_ROOT" \
      SLICE_VERIFY_PHOENIX_PID="$PHX_PID" \
      SLICE_VERIFY_PHOENIX_PORT="$PHOENIX_PORT" \
      SLICE_VERIFY_APP_LOG_DIR="$APP_LOG_DIR" \
      SLICE_VERIFY_LLM_LOG_DIR="$LLM_LOG_DIR" \
      SLICE_VERIFY_PROVIDER="$SLICE_VERIFY_PROVIDER" \
      SLICE_VERIFY_TAURI_HOME="$TAURI_SLICE_HOME" \
      SLICE_VERIFY_BACKEND_LOG="$ARTIFACT_DIR/backend.log" \
      AI_NOVEL_DESKTOP_PROFILE="slice-verify" \
      swift "$PROJECT_ROOT/scripts/macos_cgevent_local_secret_file_driver.swift"

    echo "[tauri-slice-verify] Restarting Tauri app to verify local secret file readback."
    kill_process_tree "$TAURI_PID" || true
    wait "$TAURI_PID" 2>/dev/null || true
    start_tauri_app "$ARTIFACT_DIR/tauri-restart.log"

    CLANG_MODULE_CACHE_PATH=/private/tmp/ans-local-secret-file-clang \
      HOME="$TAURI_SLICE_HOME" \
      SLICE_VERIFY_SECRET_FILE_PHASE="readback" \
      SLICE_VERIFY_BASE_URL="http://127.0.0.1:${VITE_PORT}" \
      SLICE_VERIFY_API_URL="$API_URL" \
      SLICE_VERIFY_ARTIFACT_DIR="$ARTIFACT_DIR" \
      SLICE_VERIFY_PROJECT_ROOT="$PROJECT_ROOT" \
      SLICE_VERIFY_PHOENIX_PID="$PHX_PID" \
      SLICE_VERIFY_PHOENIX_PORT="$PHOENIX_PORT" \
      SLICE_VERIFY_APP_LOG_DIR="$APP_LOG_DIR" \
      SLICE_VERIFY_LLM_LOG_DIR="$LLM_LOG_DIR" \
      SLICE_VERIFY_PROVIDER="$SLICE_VERIFY_PROVIDER" \
      SLICE_VERIFY_TAURI_HOME="$TAURI_SLICE_HOME" \
      SLICE_VERIFY_BACKEND_LOG="$ARTIFACT_DIR/backend.log" \
      AI_NOVEL_DESKTOP_PROFILE="slice-verify" \
      swift "$PROJECT_ROOT/scripts/macos_cgevent_local_secret_file_driver.swift"
    return
  fi

  SLICE_VERIFY_BASE_URL="http://127.0.0.1:${VITE_PORT}" \
    SLICE_VERIFY_API_URL="$API_URL" \
    SLICE_VERIFY_ARTIFACT_DIR="$ARTIFACT_DIR" \
    SLICE_VERIFY_PROJECT_ROOT="$PROJECT_ROOT" \
    SLICE_VERIFY_PHOENIX_PID="$PHX_PID" \
    SLICE_VERIFY_PHOENIX_PORT="$PHOENIX_PORT" \
    SLICE_VERIFY_APP_LOG_DIR="$APP_LOG_DIR" \
    SLICE_VERIFY_LLM_LOG_DIR="$LLM_LOG_DIR" \
    SLICE_VERIFY_PROVIDER="$SLICE_VERIFY_PROVIDER" \
    SLICE_VERIFY_TAURI_HOME="$TAURI_SLICE_HOME" \
    SLICE_VERIFY_BACKEND_LOG="$ARTIFACT_DIR/backend.log" \
    node slice-verify/external-ui-driver.mjs "$SLICE_ID" &
  UI_DRIVER_PID=$!
  wait "$UI_DRIVER_PID"
  UI_DRIVER_PID=""
}

verify_native_slice() {
  if [[ "$NATIVE_SYSTEM_DRIVER" == "1" ]]; then
    if [[ "$SLICE_ID" == "b26-business-output-roundtrip" ]]; then
      node "$PROJECT_ROOT/scripts/native_business_evidence_check.mjs" "$ARTIFACT_DIR" "$APP_LOG_DIR"
    elif [[ "$SLICE_ID" == "judgment-plan-multi-step" ]]; then
      node "$PROJECT_ROOT/scripts/native_plan_evidence_check.mjs" "$ARTIFACT_DIR" "$APP_LOG_DIR" "$LLM_LOG_DIR"
    elif [[ "$SLICE_ID" == "au02-candidate-adoption-bridge" ]]; then
      node "$PROJECT_ROOT/scripts/native_au02_direction.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "q3d-message-delivery-recovery" ]]; then
      node "$PROJECT_ROOT/scripts/native_q3d_delivery.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "b31-author-reply-run-binding" ]]; then
      node "$PROJECT_ROOT/scripts/native_b31_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "b28-whole-chapter-revision" ]]; then
      node "$PROJECT_ROOT/scripts/native_b28_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "b30-chapter-renumber-roundtrip" || "$SLICE_ID" == "b30-volume-blueprint-kind-boundary" ]]; then
      node "$PROJECT_ROOT/scripts/native_b30_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "b29-existing-character-role-revision" ]]; then
      node "$PROJECT_ROOT/scripts/native_b29_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "b33-authoring-intent-judgment-reliability" ]]; then
      node "$PROJECT_ROOT/scripts/native_b33_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "b28-scope-authorization" ]]; then
      node "$PROJECT_ROOT/scripts/native_b28_scope_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "au03-context-read-failure" ]]; then
      node "$PROJECT_ROOT/scripts/native_au03_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "b27-request-source-native" ]]; then
      node "$PROJECT_ROOT/scripts/native_b27_request_source_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "au15-evidence-seeking-native" ]]; then
      node "$PROJECT_ROOT/scripts/native_au15_evidence_seeking_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "p1-chapter-draft-generation" ]]; then
      node "$PROJECT_ROOT/scripts/native_p1_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "au11-quality-diagnosis-message-envelope" || "$SLICE_ID" == "au11-missing-workstate-policy" ]]; then
      node "$PROJECT_ROOT/scripts/native_au11_evidence.mjs" verify "$ARTIFACT_DIR" "$SLICE_ID"
    elif [[ "$SLICE_ID" == "au07-tooltrace-registry-redacted-io" || "$SLICE_ID" == "e2e-01-readonly-tool-trace" || "$SLICE_ID" == "e2e-01-replay-report" ]]; then
      node "$PROJECT_ROOT/scripts/native_au07_evidence.mjs" verify "$ARTIFACT_DIR" "$SLICE_ID"
    elif [[ "$SLICE_ID" == "au12-correction-intent-roundtrip" ]]; then
      node "$PROJECT_ROOT/scripts/native_au12_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "ua01-agent-run-failed-log-join" ]]; then
      node "$PROJECT_ROOT/scripts/native_ua01_run_failed_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "vs00g-trigger-c" && "${VS00G_VERIFY_MODE:-}" == "input" ]]; then
      node "$PROJECT_ROOT/scripts/native_vs00g_trigger_c_input_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "vs00g-trigger-c" && "${VS00G_VERIFY_MODE:-}" == "observe" ]]; then
      node "$PROJECT_ROOT/scripts/native_vs00g_trigger_c_observe_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "vs00g-trigger-c" && "${VS00G_VERIFY_MODE:-}" == "startup" ]]; then
      node "$PROJECT_ROOT/scripts/native_vs00g_trigger_c_startup_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "vs00g-trigger-c" ]]; then
      node "$PROJECT_ROOT/scripts/native_vs00g_trigger_c_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "au08-reading-projection-failure-recovery" ]]; then
      node "$PROJECT_ROOT/scripts/native_au08_projection_evidence.mjs" verify "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "agentic-loop-budget-deviation-replan" ]]; then
      node "$PROJECT_ROOT/scripts/native_agent_budget_evidence.mjs" "$ARTIFACT_DIR"
    elif [[ "$SLICE_ID" == "q1c-adopted-content-revision" ]]; then
      node "$PROJECT_ROOT/scripts/native_q1c_evidence.mjs" verify "$ARTIFACT_DIR"
    elif is_r17_auxiliary_slice "$SLICE_ID"; then
      node "$PROJECT_ROOT/scripts/native_r17_auxiliary.mjs" verify "$ARTIFACT_DIR" "$SLICE_ID"
    elif [[ "$SLICE_ID" == "b87-r01-request-cost" ]]; then
      node "$PROJECT_ROOT/scripts/model_contracts/request_cost_baseline.mjs" verify "$ARTIFACT_DIR"
    elif is_b71_family_slice "$SLICE_ID"; then
      # 批次运行态停止必须在 verify 之前采集——EXIT cleanup 在 verify 之后执行，
      # 届时 app/后端仍在运行。需要运行态停止判据的 journey 前置可返回的回收
      # （confirmation=C11；memory-detail=D8；auto-maintenance=C10；answer-mode=D5；
      # 均检查 app/端口/llm-calls 停止；2026-11-08 补 auto-maintenance，2026-11-10 补
      # answer-mode，此前该 journey 的 D5 因 verify 时 app 仍运行而必然 fail）。
      if node -e 'const j=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));process.exit(["confirmation","memory-detail","auto-maintenance","answer-mode"].includes(j.journey)?0:1)' "$ARTIFACT_DIR/native-b71-config.json" 2>/dev/null; then
        # 本函数由if调用，不能依赖set -e；回收失败必须显式阻断验收。
        stop_owned_runtime || return $?
        sleep 1
      fi
      node "$PROJECT_ROOT/scripts/native_b71_evidence.mjs" verify "$ARTIFACT_DIR"
    elif is_b40_family_native_slice "$SLICE_ID"; then
      node "$PROJECT_ROOT/scripts/native_b40_family_evidence.mjs" verify "$ARTIFACT_DIR" "$SLICE_ID"
    else
      node "$PROJECT_ROOT/scripts/native_question_evidence_check.mjs" "$ARTIFACT_DIR" "$APP_LOG_DIR"
    fi
    return
  fi
  node --input-type=module - "$SLICE_ID" "$APP_LOG_DIR" "$ARTIFACT_DIR" "$SLICE_VERIFY_PROVIDER" "$LLM_LOG_DIR" <<'NODE'
import fs from "node:fs";
import path from "node:path";
import {
  evaluateAppLogNoise,
  findLiveProviderEvidence,
  findLmStudioEvidence,
  findNativeSliceEvidence,
  findSliceBehaviorEvidence,
  keyEventsForSlice,
} from "./slice-verify/native-tauri-verifier.mjs";

const [sliceId, appLogDir, artifactDir, provider, llmLogDir] = process.argv.slice(2);
const localDate = new Date();
const today = `${localDate.getFullYear()}-${String(localDate.getMonth() + 1).padStart(2, "0")}-${String(localDate.getDate()).padStart(2, "0")}`;
const jsonlPath = latestJsonlPath(appLogDir, today);

if (!jsonlPath) {
  process.exit(1);
}

const records = fs
  .readFileSync(jsonlPath, "utf8")
  .split("\n")
  .filter(Boolean)
  .map((line) => JSON.parse(line));

const uiStatePath = path.join(artifactDir, "ui-state.json");
if (fs.existsSync(uiStatePath)) {
  const uiRecords = JSON.parse(fs.readFileSync(uiStatePath, "utf8"));
  if (Array.isArray(uiRecords)) records.push(...uiRecords);
}

// B24 CP3（judgment-explore-chapter-full-read）：把真实 WS 帧里的 agent_event
// （尤其 exploration_observed）注入 records 作为独立外部证据——verifier 直接解析
// 帧内 observation summary / query，不依赖 driver 摘要。其它场景的 finder 只按
// 自己的 event 名过滤，注入记录不改变既有行为。
const uiFramesPath = path.join(artifactDir, "ui-frames.json");
if (fs.existsSync(uiFramesPath)) {
  try {
    const uiFrames = JSON.parse(fs.readFileSync(uiFramesPath, "utf8"));

    for (const frame of Array.isArray(uiFrames) ? uiFrames : []) {
      if (frame?.direction !== "received" || frame?.event !== "agent_event") continue;

      records.push({
        event: "slice_verify.ws_agent_event",
        slice_id: sliceId,
        agent_event_type: frame.body?.event_type,
        event_id: frame.body?.event_id,
        sequence: frame.body?.sequence,
        run_ref: frame.body?.run_ref,
        summary: frame.body?.summary,
        reason_codes: frame.body?.reason_codes,
        payload: frame.body?.payload,
        work_id: frame.body?.work_id,
        session_id: frame.body?.session_id,
        emitted_at: frame.body?.emitted_at,
      });
    }
  } catch (error) {
    console.error(`[tauri-slice-verify] failed to parse ui-frames.json: ${error.message}`);
  }
}

const evidence = findNativeSliceEvidence(sliceId, records);

if (evidence) {
  const keyEvents = keyEventsForSlice(sliceId);
  const evidenceTurnIds = evidence.turn_ids ?? [evidence.turn_id];
  const allTurnRecords = records.filter((record) => evidenceTurnIds.includes(record.turn_id));
  const keyTurnRecords = allTurnRecords.filter((record) => keyEvents.includes(record.event));
  fs.writeFileSync(path.join(artifactDir, "app-log.json"), JSON.stringify(keyTurnRecords, null, 2));

  let liveProviderEvidence = null;
  let lmstudioEvidence = null;
  let llmRecords = [];
  if (["lmstudio", "deepseek", "strata", "splash"].includes(provider)) {
    const llmPath = latestJsonlPath(llmLogDir, today);
    if (!llmPath) {
      process.exit(1);
    }

    llmRecords = fs
      .readFileSync(llmPath, "utf8")
      .split("\n")
      .filter(Boolean)
      .map((line) => JSON.parse(line.replace(/^\[[^\]]+\]\s+/, "")));

    liveProviderEvidence = findLiveProviderEvidence(provider, evidenceTurnIds, llmRecords);
    if (!liveProviderEvidence) {
      process.exit(1);
    }

    if (provider === "lmstudio") {
      lmstudioEvidence = findLmStudioEvidence(evidenceTurnIds, llmRecords);
    }

    const matchedRecords = llmRecords.filter((record) => evidenceTurnIds.includes(record.turn_id));
    fs.writeFileSync(
      path.join(artifactDir, `${provider}-log.json`),
      JSON.stringify(matchedRecords, null, 2),
    );
  }

  // B24 CP3：判断 prompt 级外部证据（章节索引的 chapter_ref 是否真对模型可见）。
  // slice_verify 替身也把收到的 prompt 落到 llm 日志（{ts, provider, prompt}）。
  let promptRecords = [];
  const promptLogPath = latestJsonlPath(llmLogDir, today);
  if (promptLogPath) {
    promptRecords = fs
      .readFileSync(promptLogPath, "utf8")
      .split("\n")
      .filter(Boolean)
      .flatMap((line) => {
        try {
          const record = JSON.parse(line.replace(/^\[[^\]]+\]\s+/, ""));
          return typeof record.prompt === "string" || record.request_format === "authoring-request-ir/v1" ? [record] : [];
        } catch {
          return [];
        }
      });
  }

  if (sliceId === "judgment-explore-chapter-full-read") {
    fs.writeFileSync(
      path.join(artifactDir, "judgment-prompts.json"),
      JSON.stringify(promptRecords, null, 2),
    );
    fs.writeFileSync(
      path.join(artifactDir, "exploration-frames.json"),
      JSON.stringify(
        records.filter((record) => record.event === "slice_verify.ws_agent_event"),
        null,
        2,
      ),
    );
  }

  const behaviorEvidence = findSliceBehaviorEvidence(sliceId, records, evidence, {
    provider,
    llmRecords,
    promptRecords,
  });
  if (!behaviorEvidence) {
    process.exit(1);
  }

  // ADR-0018 §6（B13b BB-10）：业务日志噪声通用断言——正常路径 0 error 级 + 行数
  // 预算；失败恢复路径 ≤60 行。统计口径见 native-tauri-verifier.mjs
  // evaluateAppLogNoise；结果进 summary.json 供 manifest data 断言引用。
  const logNoise = evaluateAppLogNoise(records, evidence);
  fs.writeFileSync(
    path.join(artifactDir, "log-noise.json"),
    JSON.stringify(logNoise, null, 2),
  );
  if (!logNoise.ok) {
    console.error(
      `[tauri-slice-verify] log noise gate failed: ${JSON.stringify(logNoise.violations)}`,
    );
    process.exit(1);
  }

  fs.writeFileSync(
    path.join(artifactDir, "summary.json"),
    JSON.stringify(
      {
        ...evidence,
        provider,
        behavior: behaviorEvidence,
        live_provider: liveProviderEvidence,
        lmstudio: lmstudioEvidence,
        log_noise: logNoise,
        surface: sliceId === "su01-local-secret-file-roundtrip" ? "tauri" : "browser",
        requested_surface: "tauri",
        driver: sliceId === "su01-local-secret-file-roundtrip" ? "native-system-ui" : "headless-chromium",
        tauri_window_launched: true,
      },
      null,
      2,
    ),
  );
  const displayedTurnId = evidence.turn_id ?? evidence.turn_ids?.[0] ?? "n/a";
  console.log(`[tauri-slice-verify] verified ${sliceId} turn_id=${displayedTurnId}`);
  process.exit(0);
}

process.exit(1);

function latestJsonlPath(dir, preferredDate) {
  const preferred = path.join(dir, `${preferredDate}.jsonl`);
  if (fs.existsSync(preferred)) return preferred;
  if (!fs.existsSync(dir)) return null;

  const files = fs
    .readdirSync(dir)
    .filter((file) => file.endsWith(".jsonl"))
    .map((file) => {
      const fullPath = path.join(dir, file);
      const stat = fs.statSync(fullPath);
      return { file, fullPath, mtimeMs: stat.mtimeMs };
    })
    .sort((a, b) => b.mtimeMs - a.mtimeMs || b.file.localeCompare(a.file));

  return files[0]?.fullPath ?? null;
}
NODE
}

print_native_slice_diagnostics() {
  node --input-type=module - "$SLICE_ID" "$APP_LOG_DIR" "$SLICE_VERIFY_PROVIDER" "$LLM_LOG_DIR" <<'NODE'
import fs from "node:fs";
import path from "node:path";
import { keyEventsForSlice } from "./slice-verify/native-tauri-verifier.mjs";

const [sliceId, appLogDir, provider, llmLogDir] = process.argv.slice(2);
const localDate = new Date();
const today = `${localDate.getFullYear()}-${String(localDate.getMonth() + 1).padStart(2, "0")}-${String(localDate.getDate()).padStart(2, "0")}`;
const expectedJsonlPath = path.join(appLogDir, `${today}.jsonl`);
const jsonlPath = latestJsonlPath(appLogDir, today);
const keyEvents = keyEventsForSlice(sliceId);

console.error("[tauri-slice-verify] app JSONL diagnostics:");
console.error(`  path: ${expectedJsonlPath}`);

if (!jsonlPath) {
  console.error("  status: missing app JSONL file");
  const files = fs.existsSync(appLogDir) ? fs.readdirSync(appLogDir) : [];
  console.error(`  app-log files: ${files.length > 0 ? files.join(", ") : "(none)"}`);
  process.exit(0);
}

if (jsonlPath !== expectedJsonlPath) {
  console.error(`  selected_fallback_path: ${jsonlPath}`);
}

const lines = fs.readFileSync(jsonlPath, "utf8").split("\n").filter(Boolean);
const records = lines.flatMap((line, index) => {
  try {
    return [JSON.parse(line)];
  } catch (error) {
    console.error(`  parse_error: line=${index + 1} ${error.message}`);
    return [];
  }
});

console.error(`  records: ${records.length}`);

const eventCounts = new Map();
for (const record of records) {
  eventCounts.set(record.event ?? "(missing)", (eventCounts.get(record.event ?? "(missing)") ?? 0) + 1);
}

const topEvents = [...eventCounts.entries()]
  .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0]))
  .slice(0, 20)
  .map(([event, count]) => `${event}=${count}`);
console.error(`  top_events: ${topEvents.length > 0 ? topEvents.join(", ") : "(none)"}`);

const keyEventCounts = keyEvents.map((event) => `${event}=${eventCounts.get(event) ?? 0}`);
console.error(`  key_events: ${keyEventCounts.length > 0 ? keyEventCounts.join(", ") : "(none)"}`);

const errorRecords = records.filter((record) => String(record.event ?? "").endsWith(".error"));
console.error(`  error_events: ${errorRecords.length}`);
for (const record of errorRecords.slice(-10)) {
  console.error(
    `    ${record.timestamp ?? ""} ${record.event} turn_id=${record.turn_id ?? ""} reason=${record.reason_code ?? ""} detail=${record.outcome_detail ?? ""}`,
  );
}

const byTurn = new Map();
for (const record of records) {
  if (!record.turn_id) continue;
  if (!byTurn.has(record.turn_id)) byTurn.set(record.turn_id, []);
  byTurn.get(record.turn_id).push(record);
}

const candidateTurns = [...byTurn.entries()]
  .filter(([, turnRecords]) => turnRecords.some((record) => record.event === "channel.user_message.start"))
  .slice(-5);

if (candidateTurns.length === 0) {
  console.error("  candidate_turns: none with channel.user_message.start");
} else {
  console.error("  candidate_turns:");
  for (const [turnId, turnRecords] of candidateTurns) {
    const turnEvents = new Set(turnRecords.map((record) => record.event));
    const missing = keyEvents.filter((event) => !turnEvents.has(event));
    const start = turnRecords.find((record) => record.event === "channel.user_message.start");
    console.error(
      `    turn_id=${turnId} generate_micro_plan=${start?.generate_micro_plan ?? ""} records=${turnRecords.length} missing_key_events=${missing.length > 0 ? missing.join(",") : "(none)"}`,
    );
  }
}

console.error("  recent_records:");
for (const record of records.slice(-20)) {
  console.error(
    `    ${record.timestamp ?? ""} ${record.event ?? ""} turn_id=${record.turn_id ?? ""} work_id=${record.work_id ?? ""} session_id=${record.session_id ?? ""} status=${record.action_status ?? record.status ?? ""}`,
  );
}

if (["lmstudio", "deepseek", "strata"].includes(provider)) {
  const llmPath = latestJsonlPath(llmLogDir, today);
  const llmLines = llmPath
    ? fs.readFileSync(llmPath, "utf8").split("\n").filter(Boolean)
    : [];
  console.error(`  ${provider}_jsonl: ${llmPath ?? "(missing)"}`);
  console.error(`  ${provider}_records: ${llmLines.length}`);
}

function latestJsonlPath(dir, preferredDate) {
  const preferred = path.join(dir, `${preferredDate}.jsonl`);
  if (fs.existsSync(preferred)) return preferred;
  if (!fs.existsSync(dir)) return null;

  const files = fs
    .readdirSync(dir)
    .filter((file) => file.endsWith(".jsonl"))
    .map((file) => {
      const fullPath = path.join(dir, file);
      const stat = fs.statSync(fullPath);
      return { file, fullPath, mtimeMs: stat.mtimeMs };
    })
    .sort((a, b) => b.mtimeMs - a.mtimeMs || b.file.localeCompare(a.file));

  return files[0]?.fullPath ?? null;
}
NODE
}

echo "[tauri-slice-verify] slice: $SLICE_ID"
echo "[tauri-slice-verify] provider: $SLICE_VERIFY_PROVIDER"
echo "[tauri-slice-verify] artifacts: $ARTIFACT_DIR"
echo "[tauri-slice-verify] isolated Tauri home: $TAURI_SLICE_HOME"

cd "$PROJECT_ROOT"
if curl -s --max-time 1 "$API_URL/health" >/dev/null 2>&1; then
  echo "[tauri-slice-verify] Phoenix port is already occupied: $PHOENIX_PORT" >&2
  exit 1
fi
# 只有非原生模式的 pnpm tauri dev 会启动并消费 Vite；NATIVE_SYSTEM_DRIVER=1 走
# pnpm tauri build 把前端嵌入应用后直接返回，不启动 Vite，因此不检查该端口。
# Phoenix 端口两种模式都需要，检查保持不变。
if [[ "$NATIVE_SYSTEM_DRIVER" != "1" ]] && curl -s --max-time 1 "http://127.0.0.1:${VITE_PORT}" >/dev/null 2>&1; then
  echo "[tauri-slice-verify] Vite port is already occupied: $VITE_PORT" >&2
  exit 1
fi
if [[ -n "${TAURI_NATIVE_REPLAY_SOURCE_DIR:-}" ]]; then
  if [[ "$NATIVE_SYSTEM_DRIVER" != "1" || "$SLICE_ID" != "b28-whole-chapter-revision" ]]; then
    echo "Scoped source copy is registered only for B28 native verification" >&2
    exit 64
  fi
  node "$PROJECT_ROOT/scripts/native_b28_evidence.mjs" copy-source "$ARTIFACT_DIR" "$TAURI_NATIVE_REPLAY_SOURCE_DIR"
elif [[ "$SLICE_ID" == "b87-r01-request-cost" ]]; then
  if [[ -z "${REQUEST_COST_SNAPSHOT:-}" ]]; then
    echo "R01 native batch requires REQUEST_COST_SNAPSHOT" >&2
    exit 64
  fi
  node "$PROJECT_ROOT/scripts/model_contracts/request_cost_baseline.mjs" \
    restore-snapshot "$ARTIFACT_DIR" "$REQUEST_COST_SNAPSHOT"
  (cd "$PROJECT_ROOT" && MIX_ENV=test NOVEL_TEST_DB_DIR="$NOVEL_TEST_DB_DIR" mix ecto.migrate --quiet)
else
  reset_test_db
fi
TAURI_CONFIG_OVERRIDE="$(mktemp -t ai-novel-tauri-slice-conf.XXXXXX.json)"
write_tauri_dev_config \
  "$TAURI_CONFIG_OVERRIDE" \
  "$VITE_PORT" \
  "$PHOENIX_PORT" \
  "bash $PROJECT_ROOT/scripts/before-tauri-dev.sh"

case "$SLICE_ID" in
  b87-r01-request-cost)
    SEED_SCRIPT="scripts/seed_request_cost_work.exs"
    ;;
  au12-correction-intent-roundtrip)
    # AU12 原生批次：由驱动通过产品 HTTP API 创建带立项字段作品，无 seed 脚本。
    SEED_SCRIPT=""
    ;;
  q1c-adopted-content-revision)
    # Q1c 原生批次：由驱动/evidence prepare 通过产品 HTTP API 创建作品，无 seed 脚本。
    SEED_SCRIPT=""
    ;;
  su02-empty-start-unnamed-work)
    SEED_SCRIPT=""
    ;;
  su01-provider-strata-local)
    # 本地 Strata live 场景只需要真实工作台默认 seeded work，不注入长会话语义。
    SEED_SCRIPT=""
    ;;
  su01-provider-splash-local)
    # 本地 Splash live 场景同样只需要真实工作台默认 seeded work。
    SEED_SCRIPT=""
    ;;
  su02-artifact-projection-trace-isolation)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au03-context-source-ui)
    SEED_SCRIPT="scripts/seed_au03_context_source_ui.exs"
    ;;
  au05-stale-conflict-cross-work-freshness)
    SEED_SCRIPT="scripts/seed_au05_stale_conflict_cross_work_freshness.exs"
    ;;
  au05-conflict-cross-work-recovery)
    SEED_SCRIPT="scripts/seed_au05_conflict_cross_work_recovery.exs"
    ;;
  au05-canon-conflict-recovery)
    SEED_SCRIPT="scripts/seed_au05_canon_conflict_recovery.exs"
    ;;
  au05-discard-author-action)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au13-arc-ledger-roundtrip)
    SEED_SCRIPT="scripts/seed_au13_arc_ledger.exs"
    ;;
  au13-review-adjudication-roundtrip)
    SEED_SCRIPT="scripts/seed_au13_review_adjudication.exs"
    ;;
  b47-canon-freshness)
    SEED_SCRIPT="scripts/seed_b47_canon_freshness.exs"
    ;;
  b47-c07-character-freshness)
    SEED_SCRIPT="scripts/seed_b47_c07_character_freshness.exs"
    ;;
  au13-revise-prose-sibling)
    SEED_SCRIPT="scripts/seed_au13_revise_prose.exs"
    ;;
  r17-auxiliary-inventory)
    SEED_SCRIPT="scripts/seed_au14_fact_inventory.exs"
    ;;
  r17-auxiliary-summary)
    SEED_SCRIPT="scripts/seed_b28_scope_authorization.exs"
    ;;
  au14-fact-inventory-roundtrip)
    SEED_SCRIPT="scripts/seed_au14_fact_inventory.exs"
    ;;
  au14-finding-inventory-arc-loop)
    SEED_SCRIPT="scripts/seed_au14_finding_inventory_arc.exs"
    ;;
  vs00g-trigger-c)
    SEED_SCRIPT="scripts/seed_vs00g_trigger_c.exs"
    ;;
  au14-assumption-confirm-roundtrip)
    SEED_SCRIPT="scripts/seed_au14_fact_inventory.exs"
    ;;
  au14-assumption-provisional-injection)
    SEED_SCRIPT="scripts/seed_au14_finding_inventory_arc.exs"
    ;;
  au08-volume-structured-planning)
    SEED_SCRIPT="scripts/seed_au08_volume_planning.exs"
    ;;
  au12-character-identity-merge)
    SEED_SCRIPT="scripts/seed_au12_character_merge.exs"
    ;;
  au14-foreshadow-resolution-roundtrip)
    SEED_SCRIPT="scripts/seed_au14_foreshadow_resolution.exs"
    ;;
  p1-chapter-draft-generation)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-prose-execution-brief)
    SEED_SCRIPT="scripts/seed_p1_prose_execution_brief.exs"
    ;;
  p1-prose-revision-candidate)
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  quality-revision-action-run-anchoring)
    SEED_SCRIPT="scripts/seed_quality_revision_action_run_anchoring.exs"
    ;;
  p1-prose-quality-finding-roundtrip)
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  p1-prose-quality-evaluator-degrade)
    SEED_SCRIPT="scripts/seed_p1_prose_quality_evaluator_degrade.exs"
    ;;
  p1-prose-quality-adoption-boundary)
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  agent-prose-drafting-with-quality)
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  p1-prose-companion-artifacts)
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  wr01-chapter-mission-before-prose)
    SEED_SCRIPT="scripts/seed_wr01_chapter_mission.exs"
    ;;
  wr01-chapter-mission-author-decision)
    SEED_SCRIPT="scripts/seed_wr01_chapter_mission.exs"
    ;;
  wr02-planning-mission-before-outline)
    SEED_SCRIPT="scripts/seed_wr01_chapter_mission.exs"
    ;;
  ca03-carry-registry-observability)
    SEED_SCRIPT="scripts/seed_wr01_chapter_mission.exs"
    ;;
  ca04-carry-gap-closure)
    SEED_SCRIPT="scripts/seed_ca04_carry_gaps.exs"
    ;;
  wr01c-planning-mission-decision)
    SEED_SCRIPT="scripts/seed_wr01_chapter_mission.exs"
    ;;
  d1-character-vacuum-to-named-roster)
    SEED_SCRIPT="scripts/seed_d1_character_vacuum.exs"
    ;;
  d3-summary-lazy-repair)
    SEED_SCRIPT="scripts/seed_d3_summary_repair.exs"
    export NOVEL_SYNC_SUMMARY_MAINTENANCE=false
    ;;
  d4-planner-transient-retry)
    SEED_SCRIPT="scripts/seed_wr01_chapter_mission.exs"
    ;;
  d6-purpose-model-routing)
    SEED_SCRIPT="scripts/seed_wr01_chapter_mission.exs"
    ;;
  agent-conversation-turn)
    SEED_SCRIPT=""
    ;;
  agentic-loop-plan-replan-reasoning)
    SEED_SCRIPT=""
    ;;
  agentic-loop-no-deviation-direct)
    SEED_SCRIPT=""
    ;;
  agent-plan-native-tool-calling-protocol)
    SEED_SCRIPT=""
    ;;
  agentic-loop-budget-deviation-replan)
    SEED_SCRIPT=""
    ;;
  b26-business-output-roundtrip)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  b27-prompt-lifecycle-consistency)
    # B27 CP4 联合生命周期：复用 VS-00E 修订候选种子（已采纳 4 章章计划、无正文），
    # 由真实工作台完成 判断/计划→writer/evaluator→待采纳→显式采纳→摘要/trace→刷新→下一轮。
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  b27-request-source-native)
    # B27 §9 CP3：合成作品 + 已确认 memory + 1 章 accepted 正文；真实模型 M1/M2。
    SEED_SCRIPT="scripts/seed_b27_request_source.exs"
    ;;
  au15-evidence-seeking-native)
    # B39 CP1 AU-15：第01章 accepted 承诺正文 + 第02章 accepted 时间事实 + 第03/04章 planned；
    # 隔离 fixture（非 D6-A 真实创作/采纳），setup 与测量分账。
    SEED_SCRIPT="scripts/seed_au15_evidence_seeking.exs"
    ;;
  b31-author-reply-run-binding)
    # 原生驱动创建隔离作品并通过公开协议准备两个当前 no-progress live run。
    SEED_SCRIPT=""
    ;;
  b28-whole-chapter-revision)
    # B28 CP0：已采纳两章章节计划 + 同名 planned 干扰章；两段 accepted 正文由 driver
    # 经真实 UI 生成/edit_then_accept 写入。
    SEED_SCRIPT="scripts/seed_b28_whole_chapter_revision.exs"
    ;;
  b33-authoring-intent-judgment-reliability)
    # B33 §CP3：4 章 seq 1/3/5/7（第03章有 accepted 正文、第07章 planned 无正文）+ 顾青/陆晨，
    # 真实模型串行跑条件性 no-op/讨论/守卫/重编号/写章。
    SEED_SCRIPT="scripts/seed_b33_authoring_intent.exs"
    ;;
  b28-scope-authorization)
    # B28-SCOPE CP3：两章（第01章对照章 + 第03章两段 accepted 正文，含「二十五岁」字面锚点），
    # 真实模型串行跑否定/读取/只读/条件/字面替换/整章重写/仅排版对照矩阵。
    SEED_SCRIPT="scripts/seed_b28_scope_authorization.exs"
    ;;
  au03-context-read-failure)
    # AU03-CONTEXT CP3：作品 + 第03章 accepted 正文；运行中由外部 harness 重命名投影表注入读取失败，
    # 覆盖 baseline/故障/恢复三场景。
    SEED_SCRIPT="scripts/seed_au03_context_status.exs"
    ;;
  b30-chapter-renumber-roundtrip)
    # B30 CP0：两卷结构（第二卷 3 章含 accepted 正文/摘要，标题编号与真实 seq 混杂）
    # + AU08 同款「只有骨架」作品（真实页面规划卷章/规划下一卷，观察卷蓝图类型边界）。
    SEED_SCRIPT="scripts/seed_b30_chapter_structure.exs"
    ;;
  b30-volume-blueprint-kind-boundary)
    # B30 CP4：同一 seed 的骨架作品（真实页面规划卷章/规划下一卷）+ work C 混排 harness。
    SEED_SCRIPT="scripts/seed_b30_chapter_structure.exs"
    ;;
  b29-existing-character-role-revision)
    # B29 CP0：已有角色（沈砚 ENSEMBLE_POV/顾青 PROTAGONIST/同名沈砚/阿鸢）+ 正文关联，
    # 真实输入观察现有角色叙事身份修订的真实绑定/候选/字段/记忆/消费者。
    SEED_SCRIPT="scripts/seed_b29_character_role_revision.exs"
    ;;
  agentic-loop-tool-failure-replan)
    SEED_SCRIPT=""
    ;;
  agentic-loop-quality-deviation-replan)
    SEED_SCRIPT=""
    ;;
  agentic-loop-gate-deviation-replan)
    SEED_SCRIPT=""
    ;;
  agentic-loop-deterministic-gap-replan)
    SEED_SCRIPT=""
    ;;
  au01-ordinary-chat-two-turn-roundtrip)
    SEED_SCRIPT=""
    ;;
  agent-plot-outline-with-context)
    SEED_SCRIPT=""
    ;;
  agent-world-building-with-context)
    SEED_SCRIPT=""
    ;;
  agent-world-building-style-rule-with-context)
    SEED_SCRIPT=""
    ;;
  agent-character-evolution-with-context)
    SEED_SCRIPT=""
    ;;
  ua01-agent-bounded-roster-to-character-design)
    SEED_SCRIPT=""
    ;;
  judgment-plan-multi-step)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  agent-bounded-roster-to-character-design | \
    agent-step-regate | \
    agent-no-multistep-plan-bypass | \
    agent-event-author-safe | \
    agent-channel-fast-ack | \
    agent-interrupt-safe-point | \
    agent-cancel-target-binding | \
    agent-steer-replan | \
    agent-natural-language-steer | \
    agent-awaiting-author-steer-resume | \
    agent-awaiting-author-input-required | \
    agent-bounded-refresh-live-resume | \
    agent-dead-bounded-run-expiry | \
    agent-loop-budget-limit | \
    agent-no-progress-stop | \
    agent-plan-exhausted-awaiting-reason | \
    agent-archive-read-during-run | \
    agent-work-isolation | \
    agent-tentative-boundary | \
    agent-provider-call-budget | \
    agent-durable-resume-long-run-task | \
    agent-provider-execution-stream-unified | \
    agent-provider-execution-activity-restored | \
    agent-session-transcript-lazy-page | \
    agent-provider-execution-error-author-safe | \
    agent-provider-streaming-progress | \
    agent-provider-cancel-honest-boundary | \
    agent-readonly-batch-profile)
    SEED_SCRIPT=""
    ;;
  agent-revision-orchestrator-boundary)
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  agent-replay-no-provider)
    SEED_SCRIPT="scripts/seed_p1_prose_revision_candidate.exs"
    ;;
  p1-chapter-adoption-reading)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au07-state-trace-adoption-replay)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-word-count-audit)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-chapter-edit-then-accept)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-chapter-overwrite-confirm)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-chapter-expansion)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-chapter-expansion-multichapter)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-chapter-word-count-target)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  judgment-explore-internal)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  judgment-explore-chapter-plan)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  judgment-explore-chapter-full-read)
    SEED_SCRIPT="scripts/seed_judgment_explore_chapter_full_read.exs"
    ;;
  au04-confirm-before-execute)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au04-confirmation-tool-failure-recovery)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au04-confirm-idempotency-ui)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au04-stale-confirmation-ui)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au06-single-active-confirmation)
    SEED_SCRIPT="scripts/seed_au06_single_active_confirmation.exs"
    ;;
  au04-confirmation-ttl-ui)
    SEED_SCRIPT="scripts/seed_au04_confirmation_ttl_ui.exs"
    ;;
  au04-disabled-confirmation-action-ui)
    SEED_SCRIPT="scripts/seed_au04_disabled_confirmation_action_ui.exs"
    ;;
  au04-history-confirmation-readonly)
    SEED_SCRIPT="scripts/seed_au04_history_confirmation_readonly.exs"
    ;;
  au04-cross-work-confirmation-guard)
    SEED_SCRIPT="scripts/seed_au04_cross_work_confirmation_guard.exs"
    ;;
  au04-latest-context-rebase-confirmation)
    SEED_SCRIPT="scripts/seed_au04_latest_context_rebase_confirmation.exs"
    ;;
  au10-workbench-matrix-layout)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au10-workbench-recovery-taskstate)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au10-workbench-recovery-cancel-waiting)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au10-workbench-render-stability)
    SEED_SCRIPT=""
    ;;
  b17-writer-timeout-steer)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  e2e-01-downgrade-real-page)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au07-gate-reason-why)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  e2e-01-readonly-tool-trace)
    SEED_SCRIPT="scripts/seed_e2e_01_readonly_tool_trace.exs"
    ;;
  e2e-01-replay-report)
    SEED_SCRIPT="scripts/seed_e2e_01_readonly_tool_trace.exs"
    ;;
  au07-tooltrace-registry-redacted-io)
    SEED_SCRIPT="scripts/seed_e2e_01_readonly_tool_trace.exs"
    ;;
  e2e-01-channel-action-security)
    SEED_SCRIPT=""
    ;;
  au07-behavior-trace-terminal-replay)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  vs00c-cp0-missing-chapter-block)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  vs00c-cp3-structured-context)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-export-minimum)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  ua01-agent-run-failed-log-join)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au08-reading-projection-failure-recovery)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au08-reading-readonly-no-write)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au08-reading-return-context)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  p1-plan-incremental)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-memory-create-recall)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-archive-stats-current)
    SEED_SCRIPT="scripts/seed_au09_archive_stats_current.exs"
    ;;
  au09-memory-management-entry)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-memory-management-filter-matrix)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-memory-trace-roundtrip)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-adopt-setting-recall)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-character-dossier-roundtrip)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-character-role-taxonomy-protagonist-policy)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-memory-taxonomy-write-policy)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-memory-list-ux-redesign)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-character-candidate-per-item-adoption)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  au09-validity-window-recall)
    SEED_SCRIPT="scripts/seed_au09_validity_window.exs"
    ;;
  b64-coordinate-memory)
    SEED_SCRIPT="scripts/seed_b64_coordinate_memory.exs"
    ;;
  au09-cross-work-memory-isolation)
    SEED_SCRIPT="scripts/seed_au09_cross_work_memory_isolation.exs"
    ;;
  au09-au03-session-memory-layering)
    SEED_SCRIPT="scripts/seed_au09_au03_session_memory_layering.exs"
    ;;
  au03-session-history-readonly)
    SEED_SCRIPT="scripts/seed_au03_session_history_readonly.exs"
    ;;
  au03-session-new-active)
    SEED_SCRIPT="scripts/seed_au03_session_history_readonly.exs"
    ;;
  au03-branch-from-history)
    SEED_SCRIPT="scripts/seed_au03_session_history_readonly.exs"
    ;;
  au03-archive-session-filter)
    SEED_SCRIPT="scripts/seed_au03_session_history_readonly.exs"
    ;;
  au03-current-work-context-ssot)
    SEED_SCRIPT="scripts/seed_au03_current_work_context_ssot.exs"
    ;;
  au11-quality-diagnosis-message-envelope)
    SEED_SCRIPT="scripts/seed_au11_quality_diagnosis_message_envelope.exs"
    ;;
  q1b-candidate-revision-adoption|q1b-candidate-stale-modal|q1b-candidate-lifecycle|q1b-live-archive-roundtrip|q3d-message-delivery-recovery|q3d-long-session-adoption-state|b46-cross-session-inbox|q3d-candidate-semantics|q3d-author-registration-guards|q3d-message-outcome-roundtrip|au11-missing-workstate-policy)
    SEED_SCRIPT=""
    ;;
  au12-work-profile-status-isolation)
    SEED_SCRIPT="scripts/seed_au12_work_profile_status_isolation.exs"
    ;;
  au12-archive-concurrent-model-run-read-snapshot)
    SEED_SCRIPT=""
    ;;
  b25-chapter-identity-unification)
    SEED_SCRIPT="scripts/seed_b25_chapter_identity_unification.exs"
    ;;
  *)
    SEED_SCRIPT="scripts/seed_au03_long_session_compression.exs"
    ;;
esac

# B71 family 的 journey/seed/quality-revision retry env 由 batch 入口单点返回。
if is_b71_family_slice "$SLICE_ID"; then
  B71_ROUTE="$(b71_route_value "$SLICE_ID")"
  SEED_SCRIPT="$(b71_route_field "$B71_ROUTE" seed)"
  B71_QUALITY_REVISION_RETRY="$(b71_route_field "$B71_ROUTE" quality_revision_retry)"
fi

# B70 作者行为覆盖批次：用状态夹具替换 B71 默认 seed（产品外脚本，隔离测试库）。
if [[ -n "${TAURI_NATIVE_SEED_SCRIPT:-}" ]]; then
  SEED_SCRIPT="$TAURI_NATIVE_SEED_SCRIPT"
fi

if [[ -n "${TAURI_NATIVE_REPLAY_SOURCE_DIR:-}" ]]; then
  echo "[tauri-slice-verify] scoped replay uses copied test data; original source remains read-only"
elif [[ -n "$SEED_SCRIPT" ]]; then
  # B21：只有「多场计划首次 append 场名」场景需要在共用种子上追加第01章的场次计划行；
  # 其它共用该种子的场景保持原计划字节，避免影响既有断言口径。
  # 全部 seed 的机器记录由 Node 按 UTF-8 读取；无 locale 时也不能由 stdio 转成 Latin-1。
  MIX_ENV=test \
    P1_SCENE_PLAN_SEED="$([[ "$SLICE_ID" == "p1-chapter-adoption-reading" ]] && echo 1 || echo 0)" \
    mix run --eval ':ok = :io.setopts(:standard_io, encoding: :unicode)' \
      --require "$SEED_SCRIPT" >"$ARTIFACT_DIR/seed.log" 2>&1
else
  echo "[tauri-slice-verify] seed: none" >"$ARTIFACT_DIR/seed.log"
fi

LMSTUDIO_TIMEOUT_MS="${NOVEL_LMSTUDIO_TIMEOUT_MS:-300000}"
if [[ "$SLICE_ID" == "au10-workbench-recovery-provider-timeout" ]]; then
  LMSTUDIO_TIMEOUT_MS="${NOVEL_LMSTUDIO_TIMEOUT_MS:-750}"
fi

# B22 CP4：slow-stream 场景用 3s legacy timeout 语义——B22 后它只是「最长 wire 静默」
# 窗口（每 700ms 出字即续命），不再是总挂钟；若旧语义复活会在 3s 处误杀慢流。
if [[ "$SLICE_ID" == "agent-provider-slow-stream-liveness" ]]; then
  LMSTUDIO_TIMEOUT_MS="${NOVEL_LMSTUDIO_TIMEOUT_MS:-3000}"
fi

# C8 只临时路由隔离后端；上游 Splash 不属于本 runner，绝不停止或改配置。
start_owned_provider_stream_proxy() {
  if [[ "$NATIVE_SYSTEM_DRIVER" != "1" ]]; then return 0; fi
  local mode="gate"
  if [[ "$SLICE_ID" == "b87-r01-request-cost" && ( "${REQUEST_COST_LENGTH:-}" == "10" || "${REQUEST_COST_LENGTH:-}" == "20" ) ]]; then
    if [[ "${B71_AUTO_MAINTENANCE:-0}" == "1" ]]; then return 1; fi
    mode="observe"
  elif [[ "${B71_AUTO_MAINTENANCE:-0}" != "1" ]]; then return 0
  elif [[ "$SLICE_ID" != "b71-first-consumer" ]]; then return 1
  fi
  if [[ "$SLICE_VERIFY_PROVIDER" != "splash" ]]; then
    echo "[tauri-slice-verify] provider stream proxy requires native Splash auto-maintenance" >&2
    return 1
  fi
  local upstream="${NOVEL_SPLASH_ENDPOINT:-http://127.0.0.1:8000/v1}"
  local ready="$ARTIFACT_DIR/provider-stream-ready.json"
  if [[ -e "$ready" ]]; then
    echo "[tauri-slice-verify] refusing stale provider stream ready" >&2
    return 1
  fi
  node "$PROJECT_ROOT/scripts/native_provider_stream_proxy.mjs" "$upstream" "$ARTIFACT_DIR" "$mode" >"$ARTIFACT_DIR/provider-stream-proxy.log" 2>&1 &
  PROVIDER_STREAM_PID=$!
  local deadline=$((SECONDS + 10))
  while (( SECONDS < deadline )); do
    if ! kill -0 "$PROVIDER_STREAM_PID" 2>/dev/null; then
      echo "[tauri-slice-verify] provider stream proxy exited before ready" >&2
      return 1
    fi
    if [[ -f "$ready" ]]; then break; fi
    sleep 0.1
  done
  if [[ ! -f "$ready" ]]; then
    echo "[tauri-slice-verify] provider stream proxy ready timeout" >&2
    return 1
  fi
  local fields
  fields="$(node --input-type=module - "$ready" "$PROVIDER_STREAM_PID" "$upstream" "$mode" <<'PROVIDER_READY'
import fs from "node:fs";
const [file, pid, upstream, mode] = process.argv.slice(2);
const ready = JSON.parse(fs.readFileSync(file, "utf8"));
const endpoint = new URL(ready.endpoint);
const control = new URL(ready.control_endpoint);
const original = new URL(upstream);
const loopback = (url) => url.protocol === "http:" && url.hostname === "127.0.0.1" &&
  !url.username && !url.password && !url.search && !url.hash &&
  Number.isInteger(Number(url.port)) && Number(url.port) > 0 && Number(url.port) <= 65535;
if (ready.mode !== mode || ready.pid !== Number(pid) || ready.upstream_endpoint !== upstream ||
    !loopback(endpoint) || !loopback(control) || endpoint.port === control.port ||
    endpoint.pathname !== original.pathname || control.pathname !== "/") {
  throw new Error("provider stream ready identity/endpoint mismatch");
}
process.stdout.write([ready.endpoint, endpoint.port, control.port].join("\t"));
PROVIDER_READY
)" || return 1
  IFS=$'\t' read -r PROVIDER_STREAM_ENDPOINT PROVIDER_STREAM_PORT PROVIDER_STREAM_CONTROL_PORT <<<"$fields"
  kill -0 "$PROVIDER_STREAM_PID"
}


start_owned_backend() {
  local backend_log="$1"
  local runtime_facts="$2"
  (
    cd "$PROJECT_ROOT"
    if [[ -n "$PROVIDER_STREAM_ENDPOINT" ]]; then export NOVEL_SPLASH_ENDPOINT="$PROVIDER_STREAM_ENDPOINT"; fi
    MIX_ENV=test \
      PHOENIX_TEST_PORT="$PHOENIX_PORT" \
      PHOENIX_PORT="$PHOENIX_PORT" \
      LLM_LOG_DIR="$LLM_LOG_DIR" \
      SLICE_VERIFY_APP_LOG_DIR="$APP_LOG_DIR" \
      SLICE_VERIFY_LLM_LOG_DIR="$LLM_LOG_DIR" \
      SLICE_VERIFY_PROVIDER="$SLICE_VERIFY_PROVIDER" \
      SLICE_VERIFY_RUNTIME_FACTS_PATH="$runtime_facts" \
      SLICE_VERIFY_QUALITY_REVISION_RETRY="$B71_QUALITY_REVISION_RETRY" \
      SLICE_VERIFY_SKIP_DEFAULT_WORK_SEED="$([[ "$SLICE_ID" == "su02-empty-start-unnamed-work" ]] && echo 1 || echo 0)" \
      SLICE_VERIFY_DEEPSEEK_HTTP_FIXTURE="$([[ "$SLICE_ID" == "su01-api-key-secret-redaction" || "$SLICE_ID" == "su01-local-secret-file-roundtrip" ]] && echo 1 || echo 0)" \
      SLICE_VERIFY_PROVIDER_MODELS_FIXTURE="$([[ "$SLICE_ID" == "su01-provider-model-list-success" || "$SLICE_ID" == "su01-provider-test-failure-ui" ]] && echo 1 || echo 0)" \
      SLICE_VERIFY_WRITER_TIMEOUT="$([[ "$SLICE_ID" == "b17-writer-timeout-steer" || "$SLICE_ID" == "b71-authoring-transcript" ]] && [[ "$SLICE_VERIFY_PROVIDER" != "streaming_slice_verify" ]] && echo 1 || echo 0)" \
      SLICE_VERIFY_PLAN_EXHAUST="$([[ "$SLICE_ID" == "agent-plan-exhausted-awaiting-reason" ]] && echo 1 || echo 0)" \
      NOVEL_LMSTUDIO_TIMEOUT_MS="$LMSTUDIO_TIMEOUT_MS" \
      AI_NOVEL_DESKTOP_PROFILE="slice-verify" \
      exec mix run --no-start --no-halt scripts/slice_verify_server.exs
  ) >"$backend_log" 2>&1 &
  PHX_PID=$!
  wait_for_url "$API_URL/health" "Phoenix"
}

restart_owned_backend() {
  node "$PROJECT_ROOT/scripts/native_ui_wait.mjs" backend-restart-claim "$ARTIFACT_DIR" "$$" "$PHX_PID" "$UI_DRIVER_PID"
  local previous_pid="$PHX_PID"
  reap_process_tree "$previous_pid" 3 3
  wait "$previous_pid" 2>/dev/null || true
  PHX_PID=""
  start_owned_backend "$ARTIFACT_DIR/backend-restart.log" "$ARTIFACT_DIR/runtime-facts-backend-restart.json"
  node "$PROJECT_ROOT/scripts/native_ui_wait.mjs" backend-restart-complete "$ARTIFACT_DIR" "$$" "$PHX_PID"
}

RUNTIME_FACTS_PATH=""
if [[ "$SLICE_ID" == "b87-r01-request-cost" || "$SLICE_ID" == "q3d-message-delivery-recovery" || "${B29_NATIVE_MODE:-}" == "r03-candidate" ]] ||
   [[ ( "$SLICE_ID" == "b33-authoring-intent-judgment-reliability" || "$SLICE_ID" == "b28-scope-authorization" || "$SLICE_ID" == "r17-auxiliary-inventory" ) && "$SLICE_VERIFY_PROVIDER" == "splash" ]] ||
   { [[ "$SLICE_VERIFY_PROVIDER" == "splash" ]] && is_b71_family_slice "$SLICE_ID"; }; then
  RUNTIME_FACTS_PATH="$ARTIFACT_DIR/runtime-facts.json"
fi
start_owned_provider_stream_proxy
start_owned_backend "$ARTIFACT_DIR/backend.log" "$RUNTIME_FACTS_PATH"

if [[ "$NATIVE_SYSTEM_DRIVER" == "1" && "${TAURI_NATIVE_TRANSPORT_PROXY:-0}" == "1" ]]; then
  NATIVE_PROXY_PORT="${TAURI_NATIVE_PROXY_PORT:-4661}"
  node "$PROJECT_ROOT/scripts/native_question_transport_proxy.mjs" "$API_URL" "$NATIVE_PROXY_PORT" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/transport-proxy.log" 2>&1 &
  NATIVE_PROXY_PID=$!
  UI_PROXY_TARGET="http://127.0.0.1:${NATIVE_PROXY_PORT}"
  wait_for_url "$UI_PROXY_TARGET/health" "External transport proxy"
fi

cd "$PROJECT_ROOT/frontend"
setup_isolated_macos_keychain
start_tauri_app "$ARTIFACT_DIR/tauri.log"

# D5 预算恢复是本地确定性链路：driver 自身已等待完整事件链，证据落盘后
# 通常首轮即可命中。单 slice 收紧轮询窗，避免失败场景再挂 360s。
case "$SLICE_ID" in
  agentic-loop-budget-deviation-replan)
    TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-90}"
    ;;
  b30-chapter-renumber-roundtrip)
    # B30 CP4：正例+交换+幂等+刷新消费者+3 负例+卷蓝图/规划下一卷+harness，真实页面
    # 多轮交互总时长约 8–10 分钟，360s 轮询窗不足；仅本 slice 放宽（仍受用户 env 覆盖）。
    TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-900}"
    ;;
  au09-character-role-taxonomy-protagonist-policy)
    # AU09：主角查询→设计主角（真实 AgentRun 异步完成）→档案校验→再问，共 3 次对话+
    # 一次异步 run；360s 轮询窗在多轮下偏紧，仅本 slice 放宽（仍受用户 env 覆盖）。
    TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-900}"
    ;;
  r17-auxiliary-inventory | r17-auxiliary-summary)
    TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-600}"
    ;;
  b71-authoring-revision)
    # B71 修订：源正文+质量复核+新 bounded 子 run+Why，多段真实等待；仅本 slice 放宽。
    TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-900}"
    ;;
  b71-authoring-pending)
    # B71 pending：三次真实对话 + 两个作者动作 + 重启恢复 + Why，多段真实等待。
    TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-1200}"
    ;;
  b47-canon-freshness)
    # B47：三个作品切换 + 三次采纳 + 一次阅读模式检查，360s 轮询窗不足；仅本 slice 放宽。
    TAURI_WAIT_SECONDS="${TAURI_SLICE_VERIFY_TIMEOUT_SECONDS:-600}"
    ;;
esac

cat <<EOF
[tauri-slice-verify] Native window is starting.
[tauri-slice-verify] External UI driver is driving:
[tauri-slice-verify]   $(native_action_description)
[tauri-slice-verify] Waiting policy: $([[ "$NATIVE_SYSTEM_DRIVER" == "1" ]] && echo "external typed wait ledger with heartbeat and fail-fast" || echo "bounded ${TAURI_WAIT_SECONDS}s browser driver")
EOF

drive_external_ui

if [[ "$NATIVE_SYSTEM_DRIVER" == "1" ]]; then
  if verify_native_slice; then
    echo "[tauri-slice-verify] passed: $SLICE_ID"
    exit 0
  fi
  node -e 'require("fs").writeFileSync(process.argv[1], JSON.stringify({at:new Date().toISOString(),reason:"native_evidence_verification_failed"}))' "$ARTIFACT_DIR/failure.json"
  exit 1
fi

for _ in $(seq 1 "$TAURI_WAIT_SECONDS"); do
  if verify_native_slice; then
    echo "[tauri-slice-verify] passed: $SLICE_ID"
    exit 0
  fi
  sleep 1
done

echo "[tauri-slice-verify] timed out waiting for native slice evidence: $SLICE_ID" >&2
print_native_slice_diagnostics
echo "[tauri-slice-verify] recent Tauri log:" >&2
tail -80 "$ARTIFACT_DIR/tauri.log" >&2 || true
echo "[tauri-slice-verify] recent backend log:" >&2
tail -80 "$ARTIFACT_DIR/backend.log" >&2 || true
exit 1
