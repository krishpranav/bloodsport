#!/usr/bin/env bash
# Plays the built-in demo from an empty folder and checks how it goes.
# Usage: scripts/e2e-demo.sh PATH_TO_BLOODSPORT. Needs git and tmux; takes about 25 seconds.
# DEMO_REPLAY=FILE keeps the replay page the demo makes.
set -euo pipefail

bin=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
work=$(mktemp -d)
sock=bloodsport-demo-$$
export TMPDIR=$work XDG_DATA_HOME=$work/data

# The least a tmux says about its colours, here and in the pane below: older ones do this by themselves.
echo 'set -g default-terminal screen' > "$work/tmux.conf"
mux() { tmux -L "$sock" -f "$work/tmux.conf" "$@"; }
screen() { mux capture-pane -t demo -p -J; }
cleanup() { mux kill-server 2>/dev/null || true; rm -rf "$work"; }
trap cleanup EXIT
fail() { printf 'FAIL: %s\n--- screen ---\n' "$1" >&2; screen >&2 || true; exit 1; }
pass() { printf 'ok   %s\n' "$1"; }
expect() {
  for _ in $(seq 1 "$2"); do
    if screen | grep -qF -- "$1"; then pass "shows \"$1\""; return; fi
    sleep 0.1
  done
  fail "never showed \"$1\""
}

mkdir "$work/empty"
mux new-session -d -s demo -x 120 -y 34 -c "$work/empty" /bin/sh
mux send-keys -t demo "unset COLORTERM; clear; '$bin' demo; echo \"exit \$?\"" Enter
expect "any key skips this" 50
expect "ROUND 1" 80
expect "✗ failed (2)" 120
expect "HOOK WINS" 150
expect "Now it's done. Really." 80
expect "2nd  jab" 80
mux send-keys -t demo q
expect "Stop the race?" 20
mux send-keys -t demo y
expect "exit 0" 80
expect "hook won in" 10
expect "no tokens were spent" 10
page=$(find "$work" -name replay.html | head -1)
[ -n "$page" ] || fail "the demo made no replay"
grep -q '"winner":"hook"' "$page" || fail "the demo's replay has no winner"
if [ -n "${DEMO_REPLAY:-}" ]; then cp "$page" "$DEMO_REPLAY"; fi
pass "the demo leaves a replay"
[ -z "$(ls -A "$work/empty")" ] || fail "the demo wrote in the folder it was started from"
[ ! -e "$work/data" ] || fail "the demo counted in the stats"
pass "the demo touches nothing else"
echo "all good"
