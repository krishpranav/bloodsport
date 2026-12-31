#!/usr/bin/env bash
# Installs the Blood version this package is pinned to, with Blood's own installer. The installer is
# taken from a fixed commit, and checks what it downloads against Blood's published checksums.
set -euo pipefail

commit=c3b7430d145ebedb7248e0b92a86780d14c8c211
version=$(sed -n 's/^ *toolchain: "\(.*\)"$/\1/p' "$(dirname "$0")/../package.blood")
script=$(mktemp)
trap 'rm -f "$script"' EXIT
curl -fsSL --retry 3 -o "$script" "https://raw.githubusercontent.com/anomalyco/blood/$commit/tools/install/install.sh"
sh "$script" --version "$version"
if [ -n "${GITHUB_PATH:-}" ]; then echo "$HOME/.blood/bin" >> "$GITHUB_PATH"; fi
