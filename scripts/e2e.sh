#!/usr/bin/env bash
# Plays a whole race in a real terminal (tmux) with scripted agents and checks what's on screen.
# Usage: scripts/e2e.sh PATH_TO_BLOODSPORT. Needs git and tmux; takes about 20 seconds.
set -euo pipefail

bin=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
work=$(mktemp -d)
# A copy of its own, so that finding a leftover agent means this race left it.
agents=$work/agents
cp -R "$(cd "$(dirname "$0")/e2e" && pwd)" "$agents"
repo=$work/repo
sock=bloodsport-e2e-$$

mux() { tmux -L "$sock" -f /dev/null "$@"; }
screen() { mux capture-pane -t race -p; }
cleanup() { mux kill-server 2>/dev/null || true; rm -rf "$work"; }
trap cleanup EXIT

fail() { printf 'FAIL: %s\n--- screen ---\n' "$1" >&2; screen >&2 || true; exit 1; }
pass() { printf 'ok   %s\n' "$1"; }

# Waits up to $2 tenths of a second for the text $1 to be on screen.
expect() {
  for _ in $(seq 1 "$2"); do
    if screen | grep -qF -- "$1"; then pass "shows \"$1\""; return; fi
    sleep 0.1
  done
  fail "never showed \"$1\""
}

# Resizes to $1 x $2 and waits until the footer sits on the new last row. tmux passes quick
# resizes on a little late.
resize() {
  mux resize-window -t race -x "$1" -y "$2"
  for _ in $(seq 1 30); do
    if screen | sed -n "$2p" | grep -qF "enter  type"; then pass "fills $1x$2"; return; fi
    sleep 0.1
  done
  fail "never filled $1x$2"
}

# Keeps this fake race out of the real stats.
export XDG_DATA_HOME=$work/data

mkdir "$repo"
cd "$repo"
git init -q -b main
git config user.name e2e
git config user.email e2e@example.com
printf 'function add(a, b) {\n  // TODO\n}\n\nmodule.exports = { add }\n' > calc.js
git add -A
git commit -qm start

mux new-session -d -s race -x 140 -y 36 -c "$repo" /bin/sh
mux send-keys -t race "clear; '$bin' 'make add work' --agents 'fast=$agents/fast.sh,slow=$agents/slow.sh' --check 'grep -q \"a + b\" calc.js'" Enter
expect "Start the race? [Y/n]" 50
mux send-keys -t race Enter
expect "any key skips this" 50
mux send-keys -t race Space
expect "ROUND 1" 20
expect "“make add work”" 10
mux send-keys -t race t
expect "BLOODSPORT  make add work" 20
expect "Fast agent" 30
expect "thinking step 2" 30
mux send-keys -t race t
expect "t  terminals" 20
expect "✗ failed (1)" 80
expect "ROUND 2" 50
expect "FAST WINS" 130
expect "1 FAST  1st" 10
expect "keep fast" 10
if [ -n "${E2E_RING:-}" ]; then mux capture-pane -t race -N -e -p > "$E2E_RING"; fi

mux send-keys -t race Enter
mux send-keys -t race -l "good work"
mux send-keys -t race Enter
expect "heard: good work" 30
mux send-keys -t race C-]
expect "enter  type" 10

resize 70 18
resize 140 36
mux send-keys -t race d
expect "file 1 of 2" 30
if [ -n "${E2E_SHOT:-}" ]; then mux capture-pane -t race -N -e -p > "$E2E_SHOT"; fi
mux send-keys -t race k
expect "Keep fast's code?" 20
mux send-keys -t race y
expect "fast's changes are in " 50
expect "fast won in" 10

[ "$(git diff --cached --name-only | tr '\n' ' ')" = "README.md calc.js " ] || fail "kept files aren't staged"
grep -q "a + b" calc.js || fail "the kept file is wrong"
pass "kept code is staged"
[ "$(git log --oneline | wc -l | tr -d ' ')" = 1 ] || fail "something was committed"
pass "nothing was committed"
git show "$(git for-each-ref --format='%(refname)' refs/bloodsport | grep fast)":calc.js | grep -q "a + b" || fail "the result wasn't saved"
pass "the work is saved in git"
if pgrep -f "$agents" > /dev/null; then fail "agents are still running"; fi
pass "no agent left running"

"$bin" stats > "$work/stats.txt"
grep -q "fast   1 of 1" "$work/stats.txt" || fail "the win isn't in the stats"
if grep -q "make add work" "$work/data/bloodsport/races.jsonl"; then fail "the stats hold the task"; fi
[ "$("$bin" stats --json)" = "[]" ] || fail "shared stats include custom agents"
pass "the win counts in the stats"

"$bin" replay --out "$work/replay.html" > "$work/replay.txt"
grep -q "Watch it through before you share it" "$work/replay.txt" || fail "replay didn't warn"
grep -q '"winner":"fast"' "$work/replay.html" || fail "the replay has no winner"
if "$bin" replay --out "$work/replay.html" 2> /dev/null; then fail "replay overwrote a file"; fi
if [ -n "${E2E_REPLAY:-}" ]; then cp "$work/replay.html" "$E2E_REPLAY"; fi
pass "the race becomes one web page"

"$bin" clean --yes > "$work/clean.txt"
grep -q "Deleted 1 race folder" "$work/clean.txt" || fail "clean didn't report"
[ -z "$(ls .bloodsport/races)" ] || fail "clean left folders behind"
[ "$(git worktree list | wc -l | tr -d ' ')" = 1 ] || fail "clean left worktrees behind"
pass "clean removes the race's folders"
echo "all good"
