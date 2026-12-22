#!/usr/bin/env bash
# Installs git-devcon: copies the script with lib/ and test/ to $PREFIX/share/git-devcon
# and links it into $PREFIX/bin, so it works as `git-devcon` and `git devcon`.
#   ./install.sh [PREFIX]      default PREFIX: ~/.local
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd -P)
prefix="${1:-$HOME/.local}"
share="$prefix/share/git-devcon" bin="$prefix/bin"
mkdir -p "$share" "$bin"
rm -rf "${share:?}/lib" "${share:?}/test"
cp -R "$src/lib" "$src/test" "$share/"
install -m 755 "$src/git-devcon" "$share/git-devcon"
ln -sfn "$share/git-devcon" "$bin/git-devcon"
echo "installed: $bin/git-devcon -> $share/git-devcon"
case ":$PATH:" in *":$bin:"*) ;; *) echo "add to PATH: export PATH=\"$bin:\$PATH\"";; esac
echo "try: git devcon selftest"
