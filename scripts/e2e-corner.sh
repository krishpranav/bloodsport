#!/usr/bin/env bash
# Checks what happens between rounds, in a real terminal: a failed check's output goes back to its
# agent, and an agent that takes no task at start gets it later without Bloodsport answering for you.
# Usage: scripts/e2e-corner.sh PATH_TO_BLOODSPORT. Needs git, tmux and python3; takes about 20 seconds.
set -euo pipefail

bin=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
work=$(mktemp -d)
# A copy of its own, so that finding a leftover agent means this race left it.
agents=$work/agents
cp -R "$(cd "$(dirname "$0")/e2e" && pwd)" "$agents"
repo=$work/repo
sock=bloodsport-corner-$$
export XDG_DATA_HOME=$work/data KIMI_LOG=$work/kimi.log

mux() { tmux -L "$sock" -f /dev/null "$@"; }
screen() { mux capture-pane -t race -p; }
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

mkdir "$repo"
cd "$repo"
git init -q -b main
git config user.name e2e
git config user.email e2e@example.com
printf 'function add(a, b) {\n  // TODO\n}\n\nmodule.exports = { add }\n' > calc.js
printf 'grep -q "a + b" calc.js && exit 0\necho "add(2, 3): wanted 5, got something else"\nexit 1\n' > check.sh
git add -A
git commit -qm start

mux new-session -d -s race -x 160 -y 45 -c "$repo" /bin/sh
mux send-keys -t race "clear; PATH='$agents/bin':\"\$PATH\" '$bin' 'make add work' -y --agents 'coached=$agents/coached.sh,kimi' --check 'sh check.sh'" Enter
expect "any key skips this" 50
mux send-keys -t race Space
expect "ROUND 1" 20

# The fighter goes down, and r sends it back in with what its check printed.
expect "✗ failed (1)" 100
# A message may cover the keys for five seconds.
expect "send it the failure" 80
mux send-keys -t race r
expect "Right, that should be a plus." 60
expect "COACHED WINS" 120

# Kimi is still waiting for its question to be answered: by the user, and nobody else.
if grep "^trust" "$KIMI_LOG" | grep -qF "b'\\r'"; then fail "Bloodsport answered Kimi's question"; fi
pass "nobody answered for the user"
mux send-keys -t race 2
mux send-keys -t race Enter
expect "Trust and continue" 20
expect "typing to kimi" 10
mux send-keys -t race Enter
expect "Got the task: make add work" 60
[ "$(grep -c "^ready b'\\\\r'" "$KIMI_LOG")" = 1 ] || fail "the task was sent more than once"
pass "the task was sent once"
mux send-keys -t race C-]
expect "t  terminals" 20
mux send-keys -t race q
expect "Stop the race?" 20
mux send-keys -t race y
expect "coached won in" 60
if pgrep -f "$agents" > /dev/null; then fail "agents are still running"; fi
pass "no agent left running"
echo "all good"
