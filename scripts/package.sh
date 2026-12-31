#!/usr/bin/env bash
# Builds the release program and packs it. Usage: scripts/package.sh PLATFORM, like macos-arm64.
# Leaves build/bloodsport and build/bloodsport-PLATFORM.tar.gz.
set -euo pipefail
cd "$(dirname "$0")/.."

max_bytes=5000000
mkdir -p build
# A plain CPU target, so the program runs on other computers than the one that built it.
BLOOD_CPU=generic blood build --release -o build/bloodsport
bytes=$(wc -c < build/bloodsport | tr -d ' ')
[ "$bytes" -le "$max_bytes" ] || { echo "the program is $bytes bytes, over $max_bytes" >&2; exit 1; }

if [ "$(uname -s)" = Linux ]; then
  # Ubuntu 22.04 has glibc 2.35; anything newer would shut out many computers.
  newest=$(objdump -T build/bloodsport | grep -o 'GLIBC_[0-9.]*' | sort -Vu | tail -1)
  echo "needs $newest"
  [ "$(printf '%s\nGLIBC_2.35\n' "$newest" | sort -V | tail -1)" = GLIBC_2.35 ] || { echo "needs a newer glibc than 2.35" >&2; exit 1; }
fi
tar -czf "build/bloodsport-$1.tar.gz" -C build bloodsport -C .. LICENSE README.md
echo "$bytes bytes, build/bloodsport-$1.tar.gz"
