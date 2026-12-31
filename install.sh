#!/bin/sh
# Installs Bloodsport: downloads the newest release, checks it against its published checksum and
# puts one program in ~/.local/bin. Nothing else is changed, and it never asks for root.
#
#   curl -fsSL https://raw.githubusercontent.com/krishpranav/bloodsport/main/install.sh | sh
#
# BLOODSPORT_VERSION=0.1.0   install that version instead of the newest
# BLOODSPORT_DIR=/some/bin   install there instead
set -eu

RELEASES=${BLOODSPORT_RELEASES:-https://github.com/krishpranav/bloodsport/releases}

die() { printf 'bloodsport: %s\n' "$1" >&2; exit 1; }

platform() {
  case "$(uname -s)/$(uname -m)" in
    Darwin/arm64) echo macos-arm64 ;;
    Linux/x86_64) echo linux-x86_64 ;;
    Linux/aarch64 | Linux/arm64) echo linux-arm64 ;;
    Darwin/x86_64) die "there's no build for Intel Macs yet" ;;
    *) die "there's no build for $(uname -s) on $(uname -m) yet" ;;
  esac
}

sha256_of() {
  if command -v sha256sum > /dev/null 2>&1; then sha256sum "$1" | cut -d ' ' -f 1
  elif command -v shasum > /dev/null 2>&1; then shasum -a 256 "$1" | cut -d ' ' -f 1
  else die "need sha256sum or shasum to check the download"
  fi
}

fetch() { curl -fsSL --retry 3 -o "$2" "$1" || die "couldn't download $1"; }

main() {
  command -v curl > /dev/null 2>&1 || die "need curl"
  name=bloodsport-$(platform).tar.gz
  version=${BLOODSPORT_VERSION:-}
  if [ -n "$version" ]; then from=$RELEASES/download/v${version#v}; else from=$RELEASES/latest/download; fi
  into=${BLOODSPORT_DIR:-$HOME/.local/bin}

  work=$(mktemp -d)
  trap 'rm -rf "$work"' EXIT
  fetch "$from/$name" "$work/$name"
  fetch "$from/SHA256SUMS.txt" "$work/SHA256SUMS.txt"
  want=$(awk -v name="$name" '$2 == name { print $1 }' "$work/SHA256SUMS.txt")
  [ -n "$want" ] || die "SHA256SUMS.txt doesn't list $name"
  [ "$(sha256_of "$work/$name")" = "$want" ] || die "the download doesn't match its checksum, so nothing was installed"

  tar -xzf "$work/$name" -C "$work" bloodsport
  "$work/bloodsport" --version > /dev/null || die "the program doesn't run on this computer"
  mkdir -p "$into"
  # Moved into place in one step, so a race that's running keeps its own copy.
  cp "$work/bloodsport" "$into/.bloodsport.new"
  chmod 755 "$into/.bloodsport.new"
  mv -f "$into/.bloodsport.new" "$into/bloodsport"

  printf '\n  Installed Bloodsport %s in %s\n' "$("$into/bloodsport" --version)" "$into"
  case ":$PATH:" in
    *":$into:"*) printf '\n  Try it:  bloodsport demo\n\n' ;;
    *) printf '\n  That folder is not on your PATH. Add this line to your shell profile:\n  export PATH="%s:$PATH"\n\n  Or try it now:  %s/bloodsport demo\n\n' "$into" "$into" ;;
  esac
  command -v git > /dev/null 2>&1 || printf '  You also need git.\n\n'
}

# Everything is in a function, so a download that stops halfway runs nothing.
main
