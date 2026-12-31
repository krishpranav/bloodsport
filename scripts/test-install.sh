#!/usr/bin/env bash
# Checks install.sh against a packed program, without the network.
# Usage: scripts/test-install.sh build/bloodsport-PLATFORM.tar.gz
set -euo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
name=$(basename "$1")
site=$work/site/latest/download
mkdir -p "$site" "$work/site/download/v9.9.9"
cp "$1" "$site/$name"
hash() { if command -v sha256sum > /dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d ' ' -f 1; }
printf '%s  %s\n' "$(hash "$site/$name")" "$name" > "$site/SHA256SUMS.txt"

install() { BLOODSPORT_RELEASES=file://$work/site BLOODSPORT_DIR="$work/my bin" sh "$here/install.sh"; }
fail() { echo "FAIL: $1" >&2; exit 1; }

install > "$work/out.txt"
grep -q "Installed Bloodsport 0" "$work/out.txt" || fail "no message"
grep -q "is not on your PATH" "$work/out.txt" || fail "no word about PATH"
"$work/my bin/bloodsport" --version > /dev/null || fail "the installed program doesn't run"
echo "ok   installs"

rm "$work/my bin/bloodsport"
printf 'x' >> "$site/$name"
if install > /dev/null 2> "$work/err.txt"; then fail "installed a changed download"; fi
grep -q "doesn't match its checksum" "$work/err.txt" || fail "no reason given"
[ -z "$(ls -A "$work/my bin")" ] || fail "left something behind"
echo "ok   refuses a changed download"

printf 'abc  other.tar.gz\n' > "$site/SHA256SUMS.txt"
if install > /dev/null 2> "$work/err.txt"; then fail "installed without a checksum"; fi
echo "ok   refuses a download with no checksum"
if BLOODSPORT_VERSION=9.9.9 install > /dev/null 2>&1; then fail "installed a version that isn't there"; fi
echo "ok   refuses a version that isn't there"

# Cut off anywhere before the last line, the script must do nothing.
head -n "$(($(wc -l < "$here/install.sh") - 1))" "$here/install.sh" > "$work/half.sh"
BLOODSPORT_RELEASES=file://$work/site BLOODSPORT_DIR="$work/half" sh "$work/half.sh"
[ ! -e "$work/half" ] || fail "half a script installed something"
echo "ok   half a script does nothing"
