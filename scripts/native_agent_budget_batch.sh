#!/usr/bin/env bash
# D5 original scenario: existing Tauri runner owns backend/app; external driver owns UI input.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/scripts/lib/test_env.sh"
SLICE=agentic-loop-budget-deviation-replan
TAG="${1:-}"
[[ "$TAG" =~ ^[a-z0-9-]{1,32}$ ]] || { echo "usage: bash scripts/native_agent_budget_batch.sh <tag>" >&2; exit 64; }
novel_node_test_scope_ensure bash "$ROOT/scripts/native_agent_budget_batch.sh" "$TAG" || exit $?
DIR="$ROOT/artifacts/slice-verify/$SLICE-tauri-native-$TAG"
LOG="$ROOT/artifacts/slice-verify/$SLICE-native-$TAG.runner.log"
[[ ! -e "$DIR" && ! -e "$LOG" ]] || { echo "prior evidence is immutable" >&2; exit 64; }
export TAURI_NATIVE_SYSTEM_DRIVER=1 TAURI_NATIVE_TRANSPORT_PROXY=1 TAURI_NATIVE_ARTIFACT_TAG="$TAG"
export SLICE_VERIFY_PROVIDER=slice_verify
export TAURI_NATIVE_EXTERNAL_DRIVER=1
bash "$ROOT/scripts/tauri_slice_verify.sh" "$SLICE" >"$LOG" 2>&1 &
RUNNER=$!
cleanup() {
  if [[ -n "${RUNNER:-}" ]]; then
    kill "$RUNNER" 2>/dev/null || true
    wait "$RUNNER" 2>/dev/null || true
  fi
}
trap cleanup EXIT
for _ in $(seq 1 180); do
  [[ ! -f "$DIR/native-driver-ready.json" ]] || break
  kill -0 "$RUNNER" 2>/dev/null || { tail -35 "$LOG" >&2; exit 1; }
  sleep 2
done
[[ -f "$DIR/native-driver-ready.json" ]] || { echo "native driver ready timeout" >&2; exit 1; }
node "$ROOT/scripts/native_agent_budget_drive.mjs" "$DIR" >"$DIR/native-driver.log" 2>&1 || { tail -35 "$DIR/native-driver.log" >&2; exit 1; }
set +e
wait "$RUNNER"
RC=$?
RUNNER=""
set -e
tail -15 "$LOG"
[[ "$RC" == 0 && -f "$DIR/summary.json" ]] || exit 1
node -e 'if (require(process.argv[1]).all_checks_passed !== true) process.exit(1)' "$DIR/summary.json"
echo "[native-budget] PASS $DIR"
