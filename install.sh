#!/usr/bin/env bash
# Installs git-airlock as `git airlock` (any dir in PATH named git-airlock works).
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd -P)/git-airlock
dst="${1:-$HOME/.local/bin}"
mkdir -p "$dst"
install -m 755 "$src" "$dst/git-airlock"
echo "installed: $dst/git-airlock"
case ":$PATH:" in *":$dst:"*) ;; *) echo "add to PATH: export PATH=\"$dst:\$PATH\"";; esac
echo "try: git airlock selftest"
