#!/usr/bin/env bash
#
# AI 静态扫描闭环入口。
#
# 用法:
#   bash scripts/ai_static_scan.sh --top 10
#   bash scripts/ai_static_scan.sh --top 10 --quick
#   bash scripts/ai_static_scan.sh --static-only --top 10

#   bash scripts/ai_static_scan.sh --write-baseline
#
# 输出:
#   artifacts/static-scan/report.json
#   artifacts/static-scan/top10.md
#   artifacts/static-scan/disposition.md
#   artifacts/static-scan/raw/*

set -uo pipefail

ORIGINAL_ARGS=("$@")
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_PATH="$SCRIPT_DIR/$(basename "${BASH_SOURCE[0]}")"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
source "$ROOT_DIR/scripts/lib/test_env.sh"

TOP=10
QUICK=false
STATIC_ONLY=false

WRITE_BASELINE=false
BASELINE="reports/static-scan/baseline.json"
DISPOSITIONS="reports/static-scan/dispositions.json"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --top)
      TOP="${2:-10}"
      shift 2
      ;;
    --static-only)
      STATIC_ONLY=true
      shift
      ;;
    --quick)
      QUICK=true
      shift
      ;;
    --baseline)
      BASELINE="${2:-}"
      shift 2
      ;;
    --write-baseline)
      WRITE_BASELINE=true
      shift
      ;;
    --dispositions)
      DISPOSITIONS="${2:-}"
      shift 2
      ;;
    -h|--help)
      sed -n '1,32p' "$0"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

if [[ "$WRITE_BASELINE" == true && ( "$STATIC_ONLY" == true || "$QUICK" == true ) ]]; then
  echo "A partial scan cannot replace the full finding baseline." >&2
  exit 2
fi

# 资源初始化前确保 run scope；--help/非法参数已提前退出，不构造资源。
# 最外层创建一次 owned run，嵌套入口继承父 scope；原始 argv 完整传给被委托入口。
if [[ ${#ORIGINAL_ARGS[@]} -gt 0 ]]; then
  novel_node_test_scope_ensure bash "$SCRIPT_PATH" "${ORIGINAL_ARGS[@]}" || exit $?
else
  novel_node_test_scope_ensure bash "$SCRIPT_PATH" || exit $?
fi

# Static feedback has no database prerequisite. Full closure retains all
# runtime invariants, with admission deferred until their execution group.
cd "$ROOT_DIR" || exit 1
# Direct scans are whole-tree inventory, never task completion evidence.
if [[ -z "${TASK_DONE_MANIFEST:-}" ]]; then
  export TASK_DONE_CHECK_PURPOSE=whole-tree-inventory
fi

SCAN_DIR="$ROOT_DIR/artifacts/static-scan"
SCAN_SCOPE="full"
if [[ "$STATIC_ONLY" == true ]]; then
  SCAN_SCOPE="static-only"
  SCAN_DIR="$SCAN_DIR/static-only"
fi
RAW_DIR="$SCAN_DIR/raw"
MANIFEST="$SCAN_DIR/manifest.tsv"

mkdir -p "$RAW_DIR"
rm -f "$RAW_DIR"/* "$MANIFEST" "$SCAN_DIR/report.json" "$SCAN_DIR/top10.md"
rm -f "$SCAN_DIR/disposition.md"
: > "$MANIFEST"

export RAW_DIR

has_mix_task() {
  mix help "$1" >/dev/null 2>&1
}

now_ms() {
  node -e 'console.log(Date.now())'
}

append_manifest() {
  local id="$1"
  local name="$2"
  local category="$3"
  local severity="$4"
  local status="$5"
  local duration_ms="$6"
  local raw_file="$7"
  local command="$8"

  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
    "$id" "$name" "$category" "$severity" "$status" "$duration_ms" "$raw_file" "$command" >> "$MANIFEST"
}

run_check() {
  local id="$1"
  local name="$2"
  local category="$3"
  local severity="$4"
  local command="$5"
  local raw_file="$RAW_DIR/$id.log"
  local start
  local end
  local status

  echo "==> $name"
  start="$(now_ms)"
  (cd "$ROOT_DIR" && bash -c "$command") > "$raw_file" 2>&1
  status=$?
  end="$(now_ms)"

  append_manifest "$id" "$name" "$category" "$severity" "$status" "$((end - start))" "$raw_file" "$command"

  if [[ $status -eq 0 ]]; then
    echo "    PASS"
  else
    echo "    FAIL ($status)"
  fi
}

record_unexecuted_check() {
  local id="$1" name="$2" category="$3" severity="$4" status="$5" reason="$6"
  local raw_file="$RAW_DIR/$id.log"
  echo "==> $name"
  printf '%s: %s\n' "$status" "$reason" > "$raw_file"
  append_manifest "$id" "$name" "$category" "$severity" "$status" "0" "$raw_file" "$reason"
  echo "    $status: $reason"
}

skip_check() {
  record_unexecuted_check "$1" "$2" "$3" "$4" "skipped" "$5"
}

# 扫描只消费已安装的工具。依赖缺失必须记为失败，避免 pnpm 在运行前自动补装。
run_frontend_check() {
  local id="$1" name="$2" category="$3" severity="$4" executable="$5" task="$6"

  if [[ ! -x "$ROOT_DIR/frontend/node_modules/.bin/$executable" ]]; then
    run_check "$id" "$name" "$category" "$severity" \
      "echo 'Missing frontend local executable: $executable; dependencies must be restored separately.' >&2; exit 69"
    return
  fi

  run_check "$id" "$name" "$category" "$severity" "cd frontend && pnpm $task"
}

run_check "mix-compile" "Mix compile warnings-as-errors" "correctness" "critical" \
  "mix compile --warnings-as-errors"

run_check "xref-cycles" "Compile dependency cycle check" "architecture" "high" \
  "mix xref graph --format cycles --label compile-connected --fail-above 0"

run_check "arch-check" "Umbrella architecture boundary check" "architecture" "high" \
  "mix run --no-start scripts/arch_check.exs"

run_check "credo" "Credo strict static analysis" "maintainability" "medium" \
  "mix credo suggest --strict --format json"

run_check "module-size" "Module size responsibility review signals" "maintainability" "medium" \
  "node scripts/check_module_size.mjs --check"

if has_mix_task "sobelow"; then
  run_check "sobelow" "Sobelow Phoenix security scan" "security" "high" \
    "mix sobelow --exit --format json"
else
  skip_check "sobelow" "Sobelow Phoenix security scan" "security" "high" \
    "mix task sobelow is unavailable; run mix deps.get after adding sobelow"
fi

if has_mix_task "deps.audit"; then
  run_check "mix-audit" "Hex dependency vulnerability scan" "security" "high" \
    "mix deps.audit"
else
  skip_check "mix-audit" "Hex dependency vulnerability scan" "security" "high" \
    "mix task deps.audit is unavailable; run mix deps.get after adding mix_audit"
fi

if [[ -f "$ROOT_DIR/frontend/package.json" ]]; then
  run_frontend_check "frontend-typecheck" "Frontend TypeScript typecheck" "correctness" "high" \
    "tsc" "typecheck"
  run_frontend_check "frontend-lint" "Frontend ESLint" "maintainability" "medium" \
    "eslint" "lint"

  if [[ "$QUICK" == true ]]; then
    skip_check "frontend-test" "Frontend unit tests" "correctness" "high" \
      "quick mode"
  else
    run_frontend_check "frontend-test" "Frontend unit tests" "correctness" "high" \
      "vitest" "test"
  fi

  run_check "frontend-audit" "Frontend stack and Tauri audit" "architecture" "high" \
    "bash scripts/frontend_audit.sh --quick"
  run_check "design-trace" "Frontend design traceability check" "architecture" "medium" \
    "bash scripts/check_design_trace.sh"
  run_check "task-done-manifest" "Task completion manifest and UI evidence check" "process" "high" \
    "node scripts/task_done_check.mjs"
  run_check "next-task-check" "Task source and NEXT scheduling integrity check" "process" "high" \
    "node scripts/next_task_check.mjs"
else
  skip_check "frontend-typecheck" "Frontend TypeScript typecheck" "correctness" "high" \
    "frontend/package.json not found"
  skip_check "frontend-lint" "Frontend ESLint" "maintainability" "medium" \
    "frontend/package.json not found"
  skip_check "frontend-test" "Frontend unit tests" "correctness" "high" \
    "frontend/package.json not found"
  skip_check "frontend-audit" "Frontend stack and Tauri audit" "architecture" "high" \
    "frontend/package.json not found"
  skip_check "design-trace" "Frontend design traceability check" "architecture" "medium" \
    "frontend/package.json not found"
  run_check "task-done-manifest" "Task completion manifest and UI evidence check" "process" "high" \
    "node scripts/task_done_check.mjs"
  run_check "next-task-check" "Task source and NEXT scheduling integrity check" "process" "high" \
    "node scripts/next_task_check.mjs"
fi

if command -v gitleaks >/dev/null 2>&1; then
  run_check "gitleaks" "Secret leak scan" "security" "critical" \
    "gitleaks detect --source . --no-banner --redact --report-format json --report-path \"$RAW_DIR/gitleaks.json\""
else
  skip_check "gitleaks" "Secret leak scan" "security" "critical" \
    "gitleaks executable not found"
fi

if command -v semgrep >/dev/null 2>&1; then
  run_check "semgrep" "Semgrep static security scan" "security" "high" \
    "semgrep scan --config auto --json --output \"$RAW_DIR/semgrep.json\""
else
  skip_check "semgrep" "Semgrep static security scan" "security" "high" \
    "semgrep executable not found"
fi

# The five required runtime groups still belong to the full gate. Neither
# an unavailable grant nor a failed migration may turn them into PASS.
INVARIANT_STATUS="not_selected"
INVARIANT_REASON="static-only scope"
if [[ "$STATIC_ONLY" == false ]]; then
  RESOURCE_LOG="$RAW_DIR/scenario-resource.log"
  INVARIANT_STATUS="blocked"
  if ! novel_test_db_path >/dev/null 2>"$RESOURCE_LOG"; then
    INVARIANT_REASON="database admission failed; see scenario-resource.log"
    cat "$RESOURCE_LOG" >&2
  elif ! novel_test_db_prepare --quiet --root "$ROOT_DIR" >>"$RESOURCE_LOG" 2>&1; then
    INVARIANT_REASON="approved database preparation failed; see scenario-resource.log"
    cat "$RESOURCE_LOG" >&2
  else
    INVARIANT_STATUS="ready"
  fi
fi

run_invariant_check() {
  if [[ "$INVARIANT_STATUS" == ready ]]; then
    run_check "$@"
  else
    record_unexecuted_check "$1" "$2" "$3" "$4" "$INVARIANT_STATUS" "$INVARIANT_REASON"
  fi
}

run_invariant_check "scenario-invariants-i3" "Scenario invariants - I3 nonce propagation" "correctness" "critical" \
  "MIX_ENV=test mix run scripts/scenario_invariants/run_i3_nonce.exs"
run_invariant_check "scenario-invariants-i1" "Scenario invariants - I1 causal binding" "correctness" "critical" \
  "MIX_ENV=test mix run scripts/scenario_invariants/run_i1_causal.exs"
run_invariant_check "scenario-invariants-i2" "Scenario invariants - I2 input variation" "correctness" "critical" \
  "MIX_ENV=test mix run scripts/scenario_invariants/run_i2_variation.exs"
run_invariant_check "scenario-invariants-n-narr" "Scenario invariants - N-NARR narrative source binding" "correctness" "critical" \
  "MIX_ENV=test mix run scripts/scenario_invariants/run_n_narr.exs"
run_invariant_check "scenario-invariants-i-cache" "Scenario invariants - I-CACHE-1 prompt prefix sharing" "correctness" "critical" \
  "MIX_ENV=test mix run scripts/scenario_invariants/run_icache_prefix.exs"

if [[ "$BASELINE" == /* ]]; then
  BASELINE_PATH="$BASELINE"
else
  BASELINE_PATH="$ROOT_DIR/$BASELINE"
fi

if [[ "$DISPOSITIONS" == /* ]]; then
  DISPOSITIONS_PATH="$DISPOSITIONS"
else
  DISPOSITIONS_PATH="$ROOT_DIR/$DISPOSITIONS"
fi

REPORT_ARGS=(
  "$ROOT_DIR/scripts/ai_static_scan_report.mjs"
  "--scan-dir" "$SCAN_DIR"
  "--scope" "$SCAN_SCOPE"

  "--top" "$TOP"
  "--baseline" "$BASELINE_PATH"
  "--dispositions" "$DISPOSITIONS_PATH"
)

if [[ "$QUICK" == true ]]; then REPORT_ARGS+=(--quick); fi
if [[ "$WRITE_BASELINE" == true ]]; then REPORT_ARGS+=("--write-baseline"); fi

node "${REPORT_ARGS[@]}"
REPORT_STATUS=$?

echo ""
echo "Report: $SCAN_DIR/top10.md"
echo "Triage: $SCAN_DIR/disposition.md"
echo "JSON:   $SCAN_DIR/report.json"

exit "$REPORT_STATUS"
