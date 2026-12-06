#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT_PATH="$PROJECT_ROOT/scripts/quality_accept.sh"
source "$PROJECT_ROOT/scripts/lib/test_env.sh"
ORIGINAL_ARGS=("$@")

SCENARIO_ID=""
SURFACE=""
PROVIDER="${SLICE_VERIFY_PROVIDER:-slice_verify}"
PROVIDER_SET=false
LIST=false

usage() {
  cat <<'EOF'
Usage:
  bash scripts/quality_accept.sh --list
  bash scripts/quality_accept.sh <scenario-id>
  bash scripts/quality_accept.sh <scenario-id> --surface tauri
  bash scripts/quality_accept.sh <scenario-id> --provider slice_verify
  bash scripts/quality_accept.sh <scenario-id> --provider lmstudio
  bash scripts/quality_accept.sh <scenario-id> --provider deepseek
  bash scripts/quality_accept.sh <scenario-id> --provider strata
  bash scripts/quality_accept.sh <scenario-id> --provider splash
Exit codes:
  0   pass
  1   fail（runner/断言失败）
  64  usage/config error
  65  blocked（场景未执行）
  66  manifest/gate 配置错误（执行前 manifest 校验失败）
  67  evidence_missing（runner 通过但缺必要证据）
EOF
}

query_scenarios() {
  # B41 CP1：统一经 manifest CLI 读取 registry（单一解析源，不做正则 YAML 解析）。
  node "$PROJECT_ROOT/scripts/lib/quality/manifest_cli.mjs" "$@" --root "$PROJECT_ROOT"
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list)
      LIST=true
      shift
      ;;
    --surface)
      SURFACE="${2:-}"
      shift 2
      ;;
    --provider)
      PROVIDER="${2:-}"
      PROVIDER_SET=true
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --*)
      echo "Unknown option: $1" >&2
      exit 64
      ;;
    *)
      if [[ -z "$SCENARIO_ID" ]]; then
        SCENARIO_ID="$1"
      else
        echo "Unexpected argument: $1" >&2
        usage >&2
        exit 64
      fi
      shift
      ;;
  esac
done

# 单场景执行在现有统一 run scope 内进行；列表查询不申请执行资源。
if [[ "$LIST" == false ]]; then
  if [[ -z "$SCENARIO_ID" ]]; then
    usage >&2
    exit 64
  fi
  novel_node_test_scope_ensure bash "$SCRIPT_PATH" "${ORIGINAL_ARGS[@]}" || exit $?
fi

# 执行/查询均校验现役 manifest；不接受环境变量代签。
if ! query_scenarios validate >/dev/null 2>&1; then
  echo "[quality-accept] manifest 校验失败，拒绝执行；运行 bash scripts/quality_manifest_check.sh 查看详情" >&2
  exit 66
fi

if [[ "$LIST" == true ]]; then
  query_scenarios list
  exit 0
fi

run_scenario() {
  local scenario_id="$1"
  local scenario_surface="$SURFACE"
  local scenario_status
  local blocked_reason
  local manifest
  local artifact_dir=""
  local scenario_runner
  local scenario_default_provider
  local scenario_provider="$PROVIDER"
  local entrypoint
  local mission_timeout_ms
  local native_desktop_tag=""

  if [[ -z "$scenario_surface" ]]; then
    scenario_surface="$(query_scenarios field "$scenario_id" surface)"
  fi

  if [[ "$scenario_surface" != "tauri" ]]; then
    echo "[quality-accept] Unsupported surface: ${scenario_surface}（桌面应用仅支持 surface=tauri）" >&2
    exit 64
  fi

  scenario_runner="$(query_scenarios field "$scenario_id" runner)"
  if [[ -z "$scenario_runner" ]]; then
    scenario_runner="tauri_slice_verify"
  fi

  scenario_default_provider="$(query_scenarios field "$scenario_id" default_provider)"
  if [[ "$PROVIDER_SET" == false && -n "$scenario_default_provider" ]]; then
    scenario_provider="$scenario_default_provider"
  fi

  entrypoint="$(query_scenarios field "$scenario_id" entrypoint)"

  scenario_status="$(query_scenarios field "$scenario_id" status)"
  if [[ "$scenario_status" == "blocked" ]]; then
    blocked_reason="$(query_scenarios field "$scenario_id" blocked_reason)"
    echo "[quality-accept] blocked scenario: $scenario_id" >&2
    echo "[quality-accept] reason: ${blocked_reason:-not specified}" >&2
    exit 65
  fi

  manifest="$(query_scenarios field "$scenario_id" manifest)"
  if [[ ! -f "$PROJECT_ROOT/$manifest" ]]; then
    echo "[quality-accept] Missing manifest for $scenario_id: $manifest" >&2
    exit 66
  fi

  # The current desktop composer scenarios have native-only drivers.
  case "$scenario_id" in
    au02-candidate-adoption-bridge|b26-author-question-roundtrip|b31-author-reply-run-binding|q3d-message-delivery-recovery)
      if [[ "$scenario_surface" != "tauri" || "$scenario_provider" != "slice_verify" ]]; then
        echo "[quality-accept] $scenario_id requires tauri/slice_verify" >&2
        exit 64
      fi
      native_desktop_tag="quality-$(date -u +%Y%m%d%H%M%S)-$$"
      ;;
  esac

  # 使命场景由原生采集 owner 唯一登记；这里只读路由与冻结预算，不执行 YAML entrypoint。
  if ! mission_timeout_ms="$(node --input-type=module - "$PROJECT_ROOT" "$scenario_id" <<'NODE'
import { pathToFileURL } from "node:url";
const { authorVisibleScenarioSpec } = await import(
  pathToFileURL(`${process.argv[2]}/scripts/lib/native_ui/authoring_capture_evidence.mjs`).href
);
const spec = authorVisibleScenarioSpec(process.argv[3]);
if (spec?.mode === "mission") {
  const seconds = spec.budget?.scenario_seconds;
  if (!Number.isSafeInteger(seconds) || seconds <= 0 || !Number.isSafeInteger(seconds * 1000)) {
    throw new Error("mission scenario requires a bounded scenario_seconds budget");
  }
  console.log(seconds * 1000);
}
NODE
)"; then
    echo "[quality-accept] 无法读取原生使命场景登记或预算: $scenario_id" >&2
    exit 64
  fi

  if [[ -n "$mission_timeout_ms" ]]; then
    if [[ "$scenario_surface" != "tauri" || "$scenario_runner" != "tauri_slice_verify" ]]; then
      echo "[quality-accept] mission scenario requires surface=tauri and runner=tauri_slice_verify" >&2
      exit 64
    fi
    scenario_runner="native_b71_batch"
  fi

  cat <<EOF
[quality-accept] scenario: $scenario_id
[quality-accept] surface: $scenario_surface
[quality-accept] runner: $scenario_runner
[quality-accept] provider: $scenario_provider
[quality-accept] entrypoint: $entrypoint
[quality-accept] manifest: $manifest
EOF

  case "$scenario_runner" in
    native_b71_batch)
      local native_tag native_output native_rc=0
      native_tag="${TAURI_NATIVE_ARTIFACT_TAG-quality-$(date -u +%Y%m%d%H%M%S)-$$}"
      native_output="$(
        B71_SLICE="$scenario_id" B71_PROVIDER="$scenario_provider" \
          novel_node_test_scope --timeout-ms "$mission_timeout_ms" -- \
          bash "$PROJECT_ROOT/scripts/native_b71_batch.sh" "$native_tag" 2>&1
      )" || native_rc=$?
      printf '%s\n' "$native_output"
      artifact_dir="$(printf '%s\n' "$native_output" |
        sed -n -E 's/^\[b71-native\] (PASS|FAIL.*) dir=(.*)$/\2/p' | tail -n 1)"
      if [[ -n "$artifact_dir" ]]; then
        echo "[quality-accept] artifacts: $artifact_dir"
      fi
      if [[ "$native_rc" -ne 0 ]]; then
        exit "$native_rc"
      fi
      if [[ -z "$artifact_dir" ]]; then
        echo "[quality-accept] evidence_missing: ${scenario_id}（原生批次未返回证据目录）" >&2
        exit 67
      fi
      ;;
    tauri_slice_verify)
      if [[ "$scenario_surface" != "tauri" ]]; then
        echo "[quality-accept] runner tauri_slice_verify requires surface=tauri, got $scenario_surface" >&2
        exit 64
      fi
      local desktop_rc=0 receipt
      receipt="$(mktemp "${TMPDIR%/}/tauri-artifacts.XXXXXX")"
      if [[ -n "$native_desktop_tag" ]]; then
        local -x TAURI_NATIVE_TRANSPORT_PROXY=1
        local -x TAURI_NATIVE_ARTIFACT_TAG="$native_desktop_tag" TAURI_NATIVE_ARTIFACT_DIR=""
      fi
      TAURI_NATIVE_ARTIFACT_RECEIPT="$receipt" \
        bash "$PROJECT_ROOT/scripts/tauri_slice_verify.sh" --provider "$scenario_provider" "$scenario_id" || desktop_rc=$?
      IFS= read -r artifact_dir < "$receipt" || artifact_dir=""
      rm -f "$receipt"
      if [[ -n "$artifact_dir" ]]; then
        echo "[quality-accept] artifacts: $artifact_dir"
      fi
      if (( desktop_rc != 0 )); then
        echo "[quality-accept] failed: $scenario_id" >&2
        if [[ -n "$artifact_dir" ]]; then
          echo "[quality-accept] inspect artifacts: $artifact_dir" >&2
        fi
        exit 1
      fi
      if [[ -z "$artifact_dir" ]]; then
        echo "[quality-accept] evidence_missing: ${scenario_id}（原生驱动未返回本次证据目录）" >&2
        exit 67
      fi
      ;;
    *)
      echo "[quality-accept] Unsupported runner: $scenario_runner" >&2
      exit 64
      ;;
  esac

  # 本次 runner 的非零退出已拒绝；原始证据必须完整，不产生第二份判定文件。
  if ! query_scenarios evidence "$scenario_id" "$artifact_dir"; then
    echo "[quality-accept] evidence_missing: $scenario_id" >&2
    exit 67
  fi
  if [[ "$scenario_provider" != "slice_verify" ]]; then
    echo "[quality-accept] evidence_missing（真实 provider 需独立模型行为证据，不自动签收）：$scenario_id" >&2
    exit 67
  fi

  echo "[quality-accept] passed: $scenario_id"
}

run_scenario "$SCENARIO_ID"
