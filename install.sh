#!/usr/bin/env bash
# Installs git-devcon as `git devcon` (any dir in PATH named git-devcon works).
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd -P)/git-devcon
dst="${1:-$HOME/.local/bin}"
mkdir -p "$dst"
install -m 755 "$src" "$dst/git-devcon"
echo "installed: $dst/git-devcon"
case ":$PATH:" in *":$dst:"*) ;; *) echo "add to PATH: export PATH=\"$dst:\$PATH\"";; esac
echo "try: git devcon selftest"
