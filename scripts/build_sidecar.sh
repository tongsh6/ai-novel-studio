#!/usr/bin/env bash
#
# 构建 Phoenix sidecar 后端（Mix release），并暂存到 Tauri 资源目录，供
# `pnpm tauri build` 打进桌面应用。每个 OS 在各自原生环境上跑此脚本，产出
# 带本平台 ERTS 的自包含 release（不做交叉编译）。
#
# 用法： bash scripts/build_sidecar.sh
# 产出： frontend/src-tauri/resources/sidecar.tar.gz（已 gitignore）
#
# 打包成单个 tarball 而非原始目录：release 含 1700+ 文件且部分二进制是只读
# (0555)，直接作为 Tauri resource 目录会让构建工具拷贝/复写时报权限错、并拖慢
# 资源扫描。tarball 是单文件、保留权限与可执行位，由 Rust 在首启时解包。
#
# 详见 docs/design/tech-stack/05-desktop.md。

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$PROJECT_ROOT"

# Formal packaging is available only on the existing release-tag workflow.
# This is an engineering entry-point guard, not a substitute for CI permissions.
if [[ "${GITHUB_ACTIONS:-}" != "true" || "${GITHUB_EVENT_NAME:-}" != "push" ||
      "${GITHUB_REF_TYPE:-}" != "tag" || "${GITHUB_REF:-}" != refs/tags/v* ]]; then
  echo "[sidecar] Formal packaging requires the CI release tag; local packaging is disabled." >&2
  exit 65
fi
if [[ "$(git rev-parse HEAD)" != "$(git rev-parse "${GITHUB_REF}^{commit}")" ]]; then
  echo "[sidecar] Checkout does not match the release tag." >&2
  exit 65
fi
if command -v python3 >/dev/null 2>&1; then
  python3 "$PROJECT_ROOT/scripts/resources.py" check
else
  python "$PROJECT_ROOT/scripts/resources.py" check
fi

# The native Mix release alias shares this exact admission check. No build or
# temporary output is produced in check-only mode.
if [[ "${1:-}" == "--check" ]]; then
  exit 0
fi

DEST_DIR="$PROJECT_ROOT/frontend/src-tauri/resources"
ARCHIVE="$DEST_DIR/sidecar.tar.gz"

echo "[sidecar] mix deps.get (MIX_ENV=prod)..."
MIX_ENV=prod mix deps.get --only prod

echo "[sidecar] mix release sidecar (MIX_ENV=prod)..."
MIX_ENV=prod mix release sidecar --overwrite

echo "[sidecar] packing release -> $ARCHIVE"
mkdir -p "$DEST_DIR"
STAGE="$(mktemp "$DEST_DIR/sidecar.tar.gz.XXXXXX")"
trap 'rm -f "$STAGE"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
tar -czf "$STAGE" -C "$PROJECT_ROOT/_build/prod/rel/sidecar" .
mv -f "$STAGE" "$ARCHIVE"

echo "[sidecar] done: $(du -sh "$ARCHIVE" 2>/dev/null | cut -f1) at $ARCHIVE"
