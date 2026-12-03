#!/usr/bin/env bash
#
# Native Tauri desktop slice verification entrypoint (100% Native Desktop — NO browser/Chromium fallback).
#
# Usage:
#   bash scripts/tauri_slice_verify.sh --list
#   bash scripts/tauri_slice_verify.sh pr-smoke-core-reply
#   bash scripts/tauri_slice_verify.sh au02-candidate-adoption-bridge
#   bash scripts/tauri_slice_verify.sh b26-author-question-roundtrip
#   bash scripts/tauri_slice_verify.sh q3d-message-delivery-recovery
#   bash scripts/tauri_slice_verify.sh p1-chapter-draft-generation --provider strata
#   bash scripts/tauri_slice_verify.sh b33-authoring-intent-judgment-reliability --provider splash
#   bash scripts/tauri_slice_verify.sh desktop-stage-process-ownership
#
# Starts an isolated slice backend and a real Tauri macOS desktop application.
# UI actions are driven exclusively by external macOS Accessibility / CGEvent native
# drivers against the real Tauri window — never by Playwright/Chromium or product hooks.

set -euo pipefail
# Background Phoenix/Tauri jobs must own process groups so the shared
# process-tree cleanup can reap their real beam/native descendants.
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

# R17 CP2: two independent single-work native consumers.
is_r17_auxiliary_slice() {
  case "$1" in
    r17-auxiliary-inventory | r17-auxiliary-summary) return 0 ;;
    *) return 1 ;;
  esac
}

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

is_registered_native_slice() {
  local id="$1"
  if is_r17_auxiliary_slice "$id" || is_b71_family_slice "$id" || is_b40_family_native_slice "$id"; then
    return 0
  fi
  case "$id" in
    su01-local-secret-file-roundtrip | \
      su01-keychain-webview-capability | \
      desktop-stage-process-ownership | \
      au02-candidate-adoption-bridge | \
      b26-author-question-roundtrip | \
      b26-business-output-roundtrip | \
      b31-author-reply-run-binding | \
      q3d-message-delivery-recovery | \
      au07-tooltrace-registry-redacted-io | \
      e2e-01-readonly-tool-trace | \
      e2e-01-replay-report | \
      au08-reading-projection-failure-recovery | \
      au11-quality-diagnosis-message-envelope | \
      au11-missing-workstate-policy | \
      au12-correction-intent-roundtrip | \
      q1c-adopted-content-revision | \
      ua01-agent-run-failed-log-join | \
      vs00g-trigger-c | \
      agentic-loop-budget-deviation-replan | \
      p1-chapter-draft-generation | \
      b28-whole-chapter-revision | \
      b28-scope-authorization | \
      b29-existing-character-role-revision | \
      b30-chapter-renumber-roundtrip | \
      b30-volume-blueprint-kind-boundary | \
      b33-authoring-intent-judgment-reliability | \
      au03-context-read-failure | \
      b27-request-source-native | \
      au15-evidence-seeking-native | \
      author-behavior-real-llm-subset | \
      b87-r01-request-cost)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

SLICE_ID=""
B71_QUALITY_REVISION_RETRY=0
NATIVE_SYSTEM_DRIVER="${TAURI_NATIVE_SYSTEM_DRIVER:-1}"
SLICE_VERIFY_PROVIDER="${SLICE_VERIFY_PROVIDER:-slice_verify}"
PHOENIX_PORT="${PHOENIX_PORT:-4657}"
VITE_PORT="${VITE_DEV_PORT:-5769}"
API_URL="http://127.0.0.1:${PHOENIX_PORT}"
UI_PROXY_TARGET="$API_URL"
VITE_WS_URL="ws://localhost:${VITE_PORT}/socket"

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
  pr-smoke-core-reply
  au01-ordinary-chat-two-turn-roundtrip
  au01-empty-message-guard
  au01-frame-validation-friendly-error
  au02-natural-exploration-no-slot-form
  agent-step-regate
  su01-local-secret-file-roundtrip
  au02-candidate-adoption-bridge
  b26-author-question-roundtrip
  b26-business-output-roundtrip
  b31-author-reply-run-binding
  q3d-message-delivery-recovery
  b71-first-consumer
  b71-authoring-transcript
  b71-authoring-profiles
  au09-character-evolution-roundtrip
  b71-authoring-planning
  b71-authoring-revision
  b71-authoring-pending
  wr01-chapter-mission-before-prose
  wr02-planning-mission-before-outline
  au07-tooltrace-registry-redacted-io
  e2e-01-readonly-tool-trace
  e2e-01-replay-report
  au08-reading-projection-failure-recovery
  au11-quality-diagnosis-message-envelope
  au11-missing-workstate-policy
  au12-correction-intent-roundtrip
  q1c-adopted-content-revision
  ua01-agent-run-failed-log-join
  vs00g-trigger-c
  agentic-loop-budget-deviation-replan
  p1-chapter-draft-generation
  b28-whole-chapter-revision
  b28-scope-authorization
  b29-existing-character-role-revision
  b30-chapter-renumber-roundtrip
  b30-volume-blueprint-kind-boundary
  b33-authoring-intent-judgment-reliability
  au03-context-read-failure
  b27-request-source-native
  au15-evidence-seeking-native
  author-behavior-real-llm-subset
  r17-auxiliary-inventory
  r17-auxiliary-summary
  b87-r01-request-cost
  desktop-stage-process-ownership

Native capability probes:
  su01-keychain-webview-capability

Native automation:
  Builds and launches the real AI Novel Studio macOS desktop app and drives it
  exclusively through external macOS Accessibility / CGEvent native drivers.
  Browser / Headless Chromium drivers are retired and forbidden.
EOF
}

if [[ -z "$SLICE_ID" || "$SLICE_ID" == "-h" || "$SLICE_ID" == "--help" || "$SLICE_ID" == "--list" ]]; then
  usage
  exit 0
fi

if [[ "$NATIVE_SYSTEM_DRIVER" != "1" ]]; then
  echo "Non-native browser/Chromium mode is retired; tauri_slice_verify.sh runs native Tauri only." >&2
  exit 64
fi

if ! is_registered_native_slice "$SLICE_ID"; then
  echo "Unknown native Tauri slice verification id: $SLICE_ID" >&2
  usage >&2
  exit 64
fi

if [[ "$SLICE_VERIFY_PROVIDER" != "slice_verify" && "$SLICE_VERIFY_PROVIDER" != "streaming_slice_verify" && "$SLICE_VERIFY_PROVIDER" != "lmstudio" && "$SLICE_VERIFY_PROVIDER" != "deepseek" && "$SLICE_VERIFY_PROVIDER" != "strata" && "$SLICE_VERIFY_PROVIDER" != "splash" ]]; then
  echo "Unsupported slice verify provider: $SLICE_VERIFY_PROVIDER" >&2
  exit 64
fi

if [[ "$SLICE_ID" == "su01-local-secret-file-roundtrip" ]]; then
  USE_EMBEDDED_BUNDLE=0
else
  USE_EMBEDDED_BUNDLE=1
  export TAURI_NATIVE_TRANSPORT_PROXY="${TAURI_NATIVE_TRANSPORT_PROXY:-1}"
fi

if [[ "$SLICE_ID" == "au02-candidate-adoption-bridge" || "$SLICE_ID" == "b26-author-question-roundtrip" || "$SLICE_ID" == "b31-author-reply-run-binding" || "$SLICE_ID" == "q3d-message-delivery-recovery" ]] &&
   [[ "${TAURI_NATIVE_TRANSPORT_PROXY:-0}" != "1" || "$SLICE_VERIFY_PROVIDER" != "slice_verify" ]]; then
  echo "AU02/B26/B31/Q3D require native Tauri UI, external transport proxy and slice_verify provider." >&2
  exit 64
fi

if is_r17_auxiliary_slice "$SLICE_ID"; then
  if [[ "$SLICE_VERIFY_PROVIDER" != "slice_verify" ]]; then
    if [[ "$SLICE_ID" != "r17-auxiliary-inventory" || "$SLICE_VERIFY_PROVIDER" != "splash" || ! -f "${R17_AUXILIARY_LIVE_PREREGISTRATION:-}" ]]; then
      echo "R17 auxiliary live inventory requires frozen Splash preregistration" >&2
      exit 64
    fi
  fi
fi

# R03 B29 候选正例沿既有 runtime recipe；mode 只属于外部 driver，产品不读取。
if [[ -n "${B29_NATIVE_MODE:-}" ]]; then
  if [[ "$B29_NATIVE_MODE" != "r03-candidate" || "$SLICE_ID" != "b29-existing-character-role-revision" ||
        "$SLICE_VERIFY_PROVIDER" != "splash" ]]; then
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

if [[ "$SLICE_VERIFY_PROVIDER" == "strata" ]]; then
  STRATA_ENDPOINT="${NOVEL_STRATA_ENDPOINT:-http://127.0.0.1:47831/v1}"
  if ! curl -s --max-time 3 "${STRATA_ENDPOINT%/}/models" >/dev/null 2>&1; then
    echo "Strata live verification requires the Strata App unified backend at ${STRATA_ENDPOINT} (GET /models unreachable)" >&2
    exit 65
  fi
fi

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

# Tauri dev/native build 启动前的必要工具链预检。必须在创建/清理 artifact 目录、
# 安装 EXIT cleanup、DB 重置、seed、Phoenix/proxy 之前完成；失败直接退出。
if [[ "$SLICE_ID" != "su01-keychain-webview-capability" ]]; then
  if ! tauri_toolchain_ensure "$ORIGINAL_HOME" "${CARGO_HOME:-}"; then
    echo "[tauri-slice-verify] Rust toolchain unavailable; Tauri dev/build was not started." >&2
    exit 1
  fi
fi

ARTIFACT_SUFFIX="-tauri"
case "$SLICE_VERIFY_PROVIDER" in
  lmstudio) ARTIFACT_SUFFIX="-tauri-lmstudio" ;;
  deepseek) ARTIFACT_SUFFIX="-tauri-deepseek" ;;
  strata) ARTIFACT_SUFFIX="-tauri-strata" ;;
  splash) ARTIFACT_SUFFIX="-tauri-splash" ;;
esac

NATIVE_ARTIFACT_TAG="${TAURI_NATIVE_ARTIFACT_TAG:-}"
if [[ -n "$NATIVE_ARTIFACT_TAG" ]]; then
  if [[ ! "$NATIVE_ARTIFACT_TAG" =~ ^[a-z0-9-]+$ || ${#NATIVE_ARTIFACT_TAG} -gt 32 ]]; then
    echo "Native artifact tag must use at most 32 lowercase letters, digits or hyphens" >&2
    exit 64
  fi
  ARTIFACT_SUFFIX="${ARTIFACT_SUFFIX}-native-${NATIVE_ARTIFACT_TAG}"
elif [[ -n "${TAURI_NATIVE_ARTIFACT_DIR:-}" ]]; then
  ARTIFACT_SUFFIX="${ARTIFACT_SUFFIX}-native"
fi

ARTIFACT_DIR="$PROJECT_ROOT/artifacts/slice-verify/${SLICE_ID}${ARTIFACT_SUFFIX}"
if [[ -n "$NATIVE_ARTIFACT_TAG" || -n "${TAURI_NATIVE_ARTIFACT_DIR:-}" ]]; then
  ARTIFACT_DIR="${TAURI_NATIVE_ARTIFACT_DIR:-$ARTIFACT_DIR}"
  if [[ "$ARTIFACT_DIR" != "$PROJECT_ROOT/artifacts/"* || -e "$ARTIFACT_DIR" ]]; then
    echo "Native evidence needs a new directory under project artifacts; prior batches are immutable" >&2
    exit 64
  fi
else
  novel_artifact_archive "$ARTIFACT_DIR" "$PROJECT_ROOT/artifacts/slice-verify" || exit $?
fi

mkdir -p "$(dirname "$ARTIFACT_DIR")"
mkdir "$ARTIFACT_DIR"
if [[ -n "${TAURI_NATIVE_ARTIFACT_RECEIPT:-}" ]]; then
  # mkdir 成功才拥有本次目录；前置失败不能把既有批次回报给签收方。
  printf '%s\n' "$ARTIFACT_DIR" > "$TAURI_NATIVE_ARTIFACT_RECEIPT"
fi
export NOVEL_TEST_DB_DIR="$ARTIFACT_DIR/database"
APP_LOG_DIR="$ARTIFACT_DIR/app-log"
LLM_LOG_DIR="$ARTIFACT_DIR/llm-calls"
TAURI_SLICE_HOME="$ARTIFACT_DIR/tauri-home"
mkdir -p "$APP_LOG_DIR" "$LLM_LOG_DIR" "$TAURI_SLICE_HOME" "$NOVEL_TEST_DB_DIR"

if [[ "${B29_NATIVE_MODE:-}" == "r03-candidate" ]]; then
  if [[ -z "${B29_NATIVE_PREREGISTRATION:-}" || ! -f "$B29_NATIVE_PREREGISTRATION" ]]; then
    echo "R03 B29 requires its frozen B29_NATIVE_PREREGISTRATION" >&2
    exit 64
  fi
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
const readText = (filePath) => (fs.existsSync(filePath) ? fs.readFileSync(filePath, "utf8") : "");
const readExitCode = (label) => {
  const raw = readText(path.join(artifactDir, `${label}.exit-code`)).trim();
  const parsed = Number.parseInt(raw, 10);
  return Number.isNaN(parsed) ? null : parsed;
};
const command = (label, commandLine) => {
  const stdout = readText(path.join(artifactDir, `${label}.stdout`));
  const stderr = readText(path.join(artifactDir, `${label}.stderr`));
  const timeout = readText(path.join(artifactDir, `${label}.timeout`)).trim();
  return {
    command: commandLine,
    exit_code: readExitCode(label),
    timed_out: Boolean(timeout),
    timeout,
    stdout: stdout.trim().slice(0, 2000),
    stderr: stderr.trim().slice(0, 2000),
  };
};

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
const tauriDriverPlatformSupported =
  tauriDriverAvailable && !/not supported on this platform/i.test(checks.tauri_driver_binary.stdout);
const nativeSystemUiAvailable =
  checks.system_events.exit_code === 0 &&
  checks.swift_ax.exit_code === 0 &&
  checks.swift_ax.stdout.trim() === "true";
const canDriveTauriWebview =
  tauriCliDriverAvailable || tauriDriverPlatformSupported || nativeSystemUiAvailable;

const summary = {
  slice_id: "su01-keychain-webview-capability",
  surface: "tauri",
  target_surface: "tauri-native-webview",
  status: canDriveTauriWebview ? "available" : "blocked",
  product_code_acceptance_hooks_added: false,
  acceptance_evidence: false,
  checked_at: new Date().toISOString(),
  checks,
};

fs.writeFileSync(path.join(artifactDir, "summary.json"), JSON.stringify(summary, null, 2));
console.log(`[tauri-slice-verify] capability status=${summary.status}`);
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
  reap_process_tree "${UI_DRIVER_PID:-}" 3 3 || cleanup_failed=1
  reap_process_tree "${NATIVE_CUA_PID:-}" 3 3 || cleanup_failed=1
  if [[ "$NATIVE_SYSTEM_DRIVER" == "1" && "${USE_EMBEDDED_BUNDLE:-1}" == "1" ]]; then
    # macOS重开可能归launchd；独立包路径维持本批归属，不对同名作者实例发信号。
    node "$PROJECT_ROOT/scripts/lib/native_app_ownership.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-app-cleanup.log" 2>&1 || cleanup_failed=1
  fi
  reap_process_tree "${NATIVE_PROXY_PID:-}" 3 3 || cleanup_failed=1
  reap_process_tree "${TAURI_PID:-}" 3 3 || cleanup_failed=1
  reap_process_tree "${PHX_PID:-}" 3 3 || cleanup_failed=1
  reap_process_tree "${PROVIDER_STREAM_PID:-}" 3 3 || cleanup_failed=1
  if [[ -n "${TAURI_CONFIG_OVERRIDE:-}" ]]; then
    rm -f "$TAURI_CONFIG_OVERRIDE" 2>/dev/null || cleanup_failed=1
  fi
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
  if [[ "$USE_EMBEDDED_BUNDLE" == "1" ]]; then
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
  echo "native Tauri window -> external macOS AX/CGEvent driver for $SLICE_ID"
}

spawn_managed_native_driver() {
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
    au11-quality-diagnosis-message-envelope | au11-missing-workstate-policy)
      node "$PROJECT_ROOT/scripts/native_au11_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    au07-tooltrace-registry-redacted-io | e2e-01-readonly-tool-trace | e2e-01-replay-report)
      node "$PROJECT_ROOT/scripts/native_au07_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    au08-reading-projection-failure-recovery)
      node "$PROJECT_ROOT/scripts/native_au08_projection_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    au12-correction-intent-roundtrip)
      node "$PROJECT_ROOT/scripts/native_au12_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    q1c-adopted-content-revision)
      node "$PROJECT_ROOT/scripts/native_q1c_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    ua01-agent-run-failed-log-join)
      node "$PROJECT_ROOT/scripts/native_ua01_run_failed_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    vs00g-trigger-c)
      node "$PROJECT_ROOT/scripts/native_vs00g_trigger_c_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    agentic-loop-budget-deviation-replan)
      node "$PROJECT_ROOT/scripts/native_agent_budget_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    p1-chapter-draft-generation)
      node "$PROJECT_ROOT/scripts/native_p1_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    b28-scope-authorization)
      node "$PROJECT_ROOT/scripts/native_b28_scope_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    b29-existing-character-role-revision)
      node "$PROJECT_ROOT/scripts/native_b29_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    b30-chapter-renumber-roundtrip | b30-volume-blueprint-kind-boundary)
      node "$PROJECT_ROOT/scripts/native_b30_drive.mjs" "$ARTIFACT_DIR" "$SLICE_ID" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    b33-authoring-intent-judgment-reliability)
      node "$PROJECT_ROOT/scripts/native_b33_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    au03-context-read-failure)
      node "$PROJECT_ROOT/scripts/native_au03_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    b27-request-source-native)
      node "$PROJECT_ROOT/scripts/native_b27_request_source_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    au15-evidence-seeking-native)
      node "$PROJECT_ROOT/scripts/native_au15_evidence_seeking_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    author-behavior-real-llm-subset)
      node "$PROJECT_ROOT/scripts/native_b71_behavior_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    r17-auxiliary-inventory | r17-auxiliary-summary)
      node "$PROJECT_ROOT/scripts/native_r17_auxiliary.mjs" drive "$ARTIFACT_DIR" "$SLICE_ID" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
      NATIVE_CUA_PID=$!
      ;;
    *)
      if is_b40_family_native_slice "$SLICE_ID"; then
        node "$PROJECT_ROOT/scripts/native_b40_family_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
        NATIVE_CUA_PID=$!
      elif is_b71_family_slice "$SLICE_ID"; then
        node "$PROJECT_ROOT/scripts/native_b71_drive.mjs" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/native-driver.log" 2>&1 &
        NATIVE_CUA_PID=$!
      fi
      ;;
  esac
}

drive_external_ui() {
  cd "$PROJECT_ROOT/frontend"
  if [[ "$USE_EMBEDDED_BUNDLE" == "0" && "$SLICE_ID" == "su01-local-secret-file-roundtrip" ]]; then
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

  node --input-type=module - "$ARTIFACT_DIR" "$API_URL" "$TAURI_SLICE_HOME" "$SLICE_VERIFY_PROVIDER" "$SLICE_ID" "$PHOENIX_PORT" "${NATIVE_PROXY_PID:+$NATIVE_PROXY_PORT}" "$$" "$PHX_PID" "$NOVEL_TEST_DB_DIR" "$PROVIDER_STREAM_PORT" "$PROVIDER_STREAM_CONTROL_PORT" <<'READY'
import fs from "node:fs";
import path from "node:path";
import { randomUUID } from "node:crypto";
const [dir, api, home, provider, sliceId, backendPort, transportPort, runnerPid, backendPid, databaseDir, providerStreamPort, providerStreamControlPort] = process.argv.slice(2);
const ownedPorts = { backend: Number(backendPort), transport: transportPort ? Number(transportPort) : null,
  provider_stream: providerStreamPort ? Number(providerStreamPort) : null,
  provider_stream_control: providerStreamControlPort ? Number(providerStreamControlPort) : null };
if (!Object.values(ownedPorts).filter((port) => port !== null).every((port) => Number.isInteger(port) && port > 0 && port <= 65535)) throw new Error("invalid owned port");
const runRef = randomUUID();
const bundle = path.join(dir, "AI Novel Studio.app");
const profile = `b26-native-${Date.now()}`;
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
  local native_watch_pids=("$PHX_PID")
  if [[ -n "$NATIVE_PROXY_PID" ]]; then native_watch_pids+=("$NATIVE_PROXY_PID"); fi
  if [[ -n "$PROVIDER_STREAM_PID" ]]; then native_watch_pids+=("$PROVIDER_STREAM_PID"); fi
  node "$PROJECT_ROOT/scripts/native_ui_wait.mjs" wait "$ARTIFACT_DIR" "$API_URL" "${native_watch_pids[@]}" &
  UI_DRIVER_PID=$!

  if [[ "${TAURI_NATIVE_EXTERNAL_DRIVER:-0}" != "1" ]]; then
    spawn_managed_native_driver
  fi

  local driver_rc=0
  while kill -0 "$UI_DRIVER_PID" 2>/dev/null; do
    if [[ -n "$NATIVE_CUA_PID" ]] && ! kill -0 "$NATIVE_CUA_PID" 2>/dev/null; then
      wait "$NATIVE_CUA_PID" || driver_rc=$?
      NATIVE_CUA_PID=""
      if (( driver_rc != 0 )); then
        tail -n 20 "$ARTIFACT_DIR/native-driver.log" >&2 || true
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
}

verify_native_slice() {
  if [[ "$SLICE_ID" == "su01-local-secret-file-roundtrip" ]]; then
    node --input-type=module - "$ARTIFACT_DIR" "$SLICE_VERIFY_PROVIDER" <<'SECRET_VERIFY'
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
const [dir, provider] = process.argv.slice(2);
const uiStates = JSON.parse(fs.readFileSync(path.join(dir, "ui-state.json"), "utf8"));
const s = Array.isArray(uiStates) ? uiStates.at(-1) : null;
assert(s && s.slice_id === "su01-local-secret-file-roundtrip", "missing ui-state");
for (const key of [
  "socket_connected",
  "provider_switch_saved",
  "webview_reload_performed",
  "runtime_reset_before_reload",
  "post_reload_api_key_configured",
  "provider_secrets_file_exists",
  "provider_secrets_file_contains_expected_key",
  "preferences_file_exists",
  "preferences_selected_provider",
  "preferences_model_saved",
  "preferences_omits_api_key",
  "provider_options_omits_api_key",
  "app_log_omits_api_key",
  "backend_log_omits_api_key",
]) {
  assert.equal(s[key], true, `su01 secret roundtrip failed: ${key}`);
}
assert.equal(s.secret_storage_kind, "local_file");
assert.equal(s.provider_secrets_file_mode, "600");
fs.writeFileSync(
  path.join(dir, "summary.json"),
  JSON.stringify(
    {
      slice_id: "su01-local-secret-file-roundtrip",
      status: "passed",
      all_checks_passed: true,
      provider,
      surface: "tauri",
      requested_surface: "tauri",
      driver: "native-system-ui",
      tauri_window_launched: true,
      ui_state: s,
    },
    null,
    2,
  ),
);
SECRET_VERIFY
  elif [[ "$SLICE_ID" == "b26-business-output-roundtrip" ]]; then
    node "$PROJECT_ROOT/scripts/native_business_evidence_check.mjs" "$ARTIFACT_DIR" "$APP_LOG_DIR"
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
  elif is_b71_family_slice "$SLICE_ID" || [[ "$SLICE_ID" == "author-behavior-real-llm-subset" ]]; then
    if node -e 'const j=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));process.exit(["confirmation","memory-detail","auto-maintenance","answer-mode"].includes(j.journey)?0:1)' "$ARTIFACT_DIR/native-b71-config.json" 2>/dev/null; then
      stop_owned_runtime || return $?
      sleep 1
    fi
    node "$PROJECT_ROOT/scripts/native_b71_evidence.mjs" verify "$ARTIFACT_DIR"
  elif is_b40_family_native_slice "$SLICE_ID"; then
    node "$PROJECT_ROOT/scripts/native_b40_family_evidence.mjs" verify "$ARTIFACT_DIR" "$SLICE_ID"
  else
    node "$PROJECT_ROOT/scripts/native_question_evidence_check.mjs" "$ARTIFACT_DIR" "$APP_LOG_DIR"
  fi
}

print_native_slice_diagnostics() {
  node --input-type=module - "$APP_LOG_DIR" "$SLICE_VERIFY_PROVIDER" "$LLM_LOG_DIR" <<'NODE'
import fs from "node:fs";
import path from "node:path";

const [appLogDir, provider, llmLogDir] = process.argv.slice(2);
const latestJsonl = (dir) => {
  if (!fs.existsSync(dir)) return null;
  const files = fs
    .readdirSync(dir)
    .filter((file) => file.endsWith(".jsonl"))
    .map((file) => ({ fullPath: path.join(dir, file), mtimeMs: fs.statSync(path.join(dir, file)).mtimeMs }))
    .sort((a, b) => b.mtimeMs - a.mtimeMs);
  return files[0]?.fullPath ?? null;
};

const appPath = latestJsonl(appLogDir);
console.error(`[tauri-slice-verify] app JSONL: ${appPath ?? "(missing)"}`);
if (appPath) {
  const lines = fs.readFileSync(appPath, "utf8").split("\n").filter(Boolean);
  console.error(`  records: ${lines.length}`);
}
const llmPath = latestJsonl(llmLogDir);
console.error(`[tauri-slice-verify] ${provider} JSONL: ${llmPath ?? "(missing)"}`);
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
if [[ "$USE_EMBEDDED_BUNDLE" == "0" ]] && curl -s --max-time 1 "http://127.0.0.1:${VITE_PORT}" >/dev/null 2>&1; then
  echo "[tauri-slice-verify] Vite port is already occupied: $VITE_PORT" >&2
  exit 1
fi

if [[ -n "${TAURI_NATIVE_REPLAY_SOURCE_DIR:-}" ]]; then
  if [[ "$SLICE_ID" == "b71-first-consumer" && -n "${B71_RESTORED_PENDING_PLAN:-}" && "$SLICE_VERIFY_PROVIDER" == "slice_verify" ]]; then
    node "$PROJECT_ROOT/scripts/native_b71_evidence.mjs" restore-pending "$ARTIFACT_DIR" "$TAURI_NATIVE_REPLAY_SOURCE_DIR" "$B71_RESTORED_PENDING_PLAN"
  elif [[ "$SLICE_ID" == "b28-whole-chapter-revision" ]]; then
    node "$PROJECT_ROOT/scripts/native_b28_evidence.mjs" copy-source "$ARTIFACT_DIR" "$TAURI_NATIVE_REPLAY_SOURCE_DIR"
  else
    echo "Scoped source copy requires a registered native verification and frozen source" >&2
    exit 64
  fi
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
  b87-r01-request-cost) SEED_SCRIPT="scripts/seed_request_cost_work.exs" ;;
  au12-correction-intent-roundtrip) SEED_SCRIPT="scripts/seed_ca04_carry_gaps.exs" ;;
  q1c-adopted-content-revision | b31-author-reply-run-binding | q3d-message-delivery-recovery | au11-missing-workstate-policy | au01-ordinary-chat-two-turn-roundtrip | agent-step-regate | agentic-loop-budget-deviation-replan)
    SEED_SCRIPT=""
    ;;
  r17-auxiliary-inventory) SEED_SCRIPT="scripts/seed_au14_fact_inventory.exs" ;;
  r17-auxiliary-summary | b28-scope-authorization) SEED_SCRIPT="scripts/seed_b28_scope_authorization.exs" ;;
  vs00g-trigger-c) SEED_SCRIPT="scripts/seed_vs00g_trigger_c.exs" ;;
  p1-chapter-draft-generation | b26-business-output-roundtrip | ua01-agent-run-failed-log-join | au08-reading-projection-failure-recovery)
    SEED_SCRIPT="scripts/seed_p1_chapter_draft_generation.exs"
    ;;
  b27-request-source-native) SEED_SCRIPT="scripts/seed_b27_request_source.exs" ;;
  au15-evidence-seeking-native) SEED_SCRIPT="scripts/seed_au15_evidence_seeking.exs" ;;
  author-behavior-real-llm-subset) SEED_SCRIPT="scripts/seed_author_behavior_states.exs" ;;
  b28-whole-chapter-revision) SEED_SCRIPT="scripts/seed_b28_whole_chapter_revision.exs" ;;
  b33-authoring-intent-judgment-reliability) SEED_SCRIPT="scripts/seed_b33_authoring_intent.exs" ;;
  au03-context-read-failure) SEED_SCRIPT="scripts/seed_au03_context_status.exs" ;;
  b30-chapter-renumber-roundtrip | b30-volume-blueprint-kind-boundary) SEED_SCRIPT="scripts/seed_b30_chapter_structure.exs" ;;
  b29-existing-character-role-revision) SEED_SCRIPT="scripts/seed_b29_character_role_revision.exs" ;;
  e2e-01-readonly-tool-trace | e2e-01-replay-report | au07-tooltrace-registry-redacted-io)
    SEED_SCRIPT="scripts/seed_e2e_01_readonly_tool_trace.exs"
    ;;
  au11-quality-diagnosis-message-envelope) SEED_SCRIPT="scripts/seed_au11_quality_diagnosis_message_envelope.exs" ;;
  *) SEED_SCRIPT="scripts/seed_au03_long_session_compression.exs" ;;
esac

if is_b71_family_slice "$SLICE_ID"; then
  B71_ROUTE="$(b71_route_value "$SLICE_ID")"
  SEED_SCRIPT="$(b71_route_field "$B71_ROUTE" seed)"
  B71_QUALITY_REVISION_RETRY="$(b71_route_field "$B71_ROUTE" quality_revision_retry)"
fi

if [[ -n "${TAURI_NATIVE_SEED_SCRIPT:-}" ]]; then
  SEED_SCRIPT="$TAURI_NATIVE_SEED_SCRIPT"
fi

if [[ -n "${TAURI_NATIVE_REPLAY_SOURCE_DIR:-}" ]]; then
  echo "[tauri-slice-verify] scoped replay uses copied test data; original source remains read-only"
elif [[ -n "$SEED_SCRIPT" ]]; then
  MIX_ENV=test \
    P1_SCENE_PLAN_SEED=0 \
    mix run --eval ':ok = :io.setopts(:standard_io, encoding: :unicode)' \
      --require "$SEED_SCRIPT" >"$ARTIFACT_DIR/seed.log" 2>&1
else
  echo "[tauri-slice-verify] seed: none" >"$ARTIFACT_DIR/seed.log"
fi

LMSTUDIO_TIMEOUT_MS="${NOVEL_LMSTUDIO_TIMEOUT_MS:-300000}"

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
    if [[ "$SLICE_ID" == "b71-authoring-planning" && "$SLICE_VERIFY_PROVIDER" == "slice_verify" ]]; then
      export B71_PLANNING_CONTROL_DIR="$ARTIFACT_DIR/planning-control"
    else
      unset B71_PLANNING_CONTROL_DIR
    fi
    MIX_ENV=test \
      PHOENIX_TEST_PORT="$PHOENIX_PORT" \
      PHOENIX_PORT="$PHOENIX_PORT" \
      LLM_LOG_DIR="$LLM_LOG_DIR" \
      SLICE_VERIFY_APP_LOG_DIR="$APP_LOG_DIR" \
      SLICE_VERIFY_LLM_LOG_DIR="$LLM_LOG_DIR" \
      SLICE_VERIFY_PROVIDER="$SLICE_VERIFY_PROVIDER" \
      SLICE_VERIFY_RUNTIME_FACTS_PATH="$runtime_facts" \
      SLICE_VERIFY_PROVIDER_LATENCY_MS="$([[ "$SLICE_ID" == "au01-ordinary-chat-two-turn-roundtrip" || "$SLICE_ID" == "pr-smoke-core-reply" ]] && echo 2500 || echo 0)" \
      SLICE_VERIFY_QUALITY_REVISION_RETRY="$B71_QUALITY_REVISION_RETRY" \
      SLICE_VERIFY_DEEPSEEK_HTTP_FIXTURE="$([[ "$SLICE_ID" == "su01-local-secret-file-roundtrip" ]] && echo 1 || echo 0)" \
      SLICE_VERIFY_WRITER_TIMEOUT="$([[ "$SLICE_ID" == "b71-authoring-transcript" && "$SLICE_VERIFY_PROVIDER" != "streaming_slice_verify" ]] && echo 1 || echo 0)" \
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
   [[ "$SLICE_ID" == "b71-authoring-planning" && "$SLICE_VERIFY_PROVIDER" == "slice_verify" ]] ||
   [[ ( "$SLICE_ID" == "b33-authoring-intent-judgment-reliability" || "$SLICE_ID" == "b28-scope-authorization" || "$SLICE_ID" == "r17-auxiliary-inventory" ) && "$SLICE_VERIFY_PROVIDER" == "splash" ]] ||
   { [[ "$SLICE_VERIFY_PROVIDER" == "splash" ]] && is_b71_family_slice "$SLICE_ID"; }; then
  RUNTIME_FACTS_PATH="$ARTIFACT_DIR/runtime-facts.json"
fi
start_owned_provider_stream_proxy
start_owned_backend "$ARTIFACT_DIR/backend.log" "$RUNTIME_FACTS_PATH"

if [[ "$USE_EMBEDDED_BUNDLE" == "1" && "${TAURI_NATIVE_TRANSPORT_PROXY:-0}" == "1" ]]; then
  NATIVE_PROXY_PORT="${TAURI_NATIVE_PROXY_PORT:-4661}"
  node "$PROJECT_ROOT/scripts/native_question_transport_proxy.mjs" "$API_URL" "$NATIVE_PROXY_PORT" "$ARTIFACT_DIR" >"$ARTIFACT_DIR/transport-proxy.log" 2>&1 &
  NATIVE_PROXY_PID=$!
  UI_PROXY_TARGET="http://127.0.0.1:${NATIVE_PROXY_PORT}"
  wait_for_url "$UI_PROXY_TARGET/health" "External transport proxy"
fi

cd "$PROJECT_ROOT/frontend"
start_tauri_app "$ARTIFACT_DIR/tauri.log"

cat <<EOF
[tauri-slice-verify] Native window is starting.
[tauri-slice-verify] External UI driver is driving:
[tauri-slice-verify]   $(native_action_description)
[tauri-slice-verify] Waiting policy: external typed wait ledger with heartbeat and fail-fast
EOF

drive_external_ui

if verify_native_slice; then
  echo "[tauri-slice-verify] passed: $SLICE_ID"
  exit 0
fi
print_native_slice_diagnostics
node -e 'require("fs").writeFileSync(process.argv[1], JSON.stringify({at:new Date().toISOString(),reason:"native_evidence_verification_failed"}))' "$ARTIFACT_DIR/failure.json"
exit 1
