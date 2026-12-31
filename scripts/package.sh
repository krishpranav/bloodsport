#!/usr/bin/env bash
# Builds the release program and packs it. Usage: scripts/package.sh PLATFORM, like macos-arm64.
# Leaves build/bloodsport and build/bloodsport-PLATFORM.tar.gz.
set -euo pipefail
cd "$(dirname "$0")/.."

max_bytes=5000000
mkdir -p build
# Linux programs are linked statically with musl, so they run on any distribution, old or new.
target=()
if [ "$(uname -s)" = Linux ]; then target=(--target "$(uname -m)-unknown-linux-musl"); fi
# A plain CPU target, so the program runs on other computers than the one that built it.
BLOOD_CPU=generic blood build --release ${target[@]+"${target[@]}"} -o build/bloodsport
bytes=$(wc -c < build/bloodsport | tr -d ' ')
[ "$bytes" -le "$max_bytes" ] || { echo "the program is $bytes bytes, over $max_bytes" >&2; exit 1; }
if [ "$(uname -s)" = Linux ] && objdump -p build/bloodsport | grep NEEDED; then
  echo "the program needs the shared libraries above; it should need none" >&2
  exit 1
fi
tar -czf "build/bloodsport-$1.tar.gz" -C build bloodsport -C .. LICENSE README.md
echo "$bytes bytes, build/bloodsport-$1.tar.gz"
