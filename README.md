# Bloodsport

Make your coding agents fight over the same task. Watch the race live, keep the
winner's code.

![A pixel-art boxing match in a terminal. Jab swings first, misses and goes down. Hook passes the check and wins by knockout.](docs/demo.gif)

*The built-in demo, `bloodsport demo`: two scripted agents, a real repository and a real check.*

```sh
bloodsport "fix the login bug" --agents claude,codex --check "npm test"
```

Each agent gets its own git worktree and its own live terminal, and the race is
shown as a boxing match right in your terminal. Nothing in the ring is made up:

| In the ring | In the race |
|---|---|
| A punch | The agent changed files. More files, bigger combination |
| Lights down, a wind-up | Its work is being checked with your command |
| A miss and a knockdown | The check failed |
| A knockout | The check passed. It won |
| A yellow card | It edited existing tests |
| Sitting on the stool | It needs an answer from you |

You read the winner's diff and decide whether to keep it.

## Install

The first release isn't out yet, so for now [build it from source](#build-from-source).
After that, this will be enough:

```sh
curl -fsSL https://raw.githubusercontent.com/krishpranav/bloodsport/main/install.sh | sh
bloodsport demo
```

The script checks the download against its published checksum, puts one program
in `~/.local/bin`, and changes nothing else. There are builds for Macs with Apple
silicon and for Linux on x86-64 and ARM. You need git, and an agent or two for
real races. The demo needs no agents, accounts or tokens.

## Race

```sh
bloodsport "add dark mode"                                  # the first two agents you have
bloodsport "fix the flaky test" -c "npm test" --setup "npm ci"
bloodsport "speed up parse()" -a claude:opus,claude:sonnet  # two models of one agent
bloodsport "port this to Go" -a claude,mine=./my-agent.sh   # your own command
```

Bloodsport knows `claude`, `codex`, `agy` (Antigravity), `gemini`, `opencode`,
`copilot`, `cursor` and `kimi`, and runs up to four at once. Your own command gets
the task as its last argument. None of them is ever told to skip its permission
prompts: when an agent asks something, the fight cuts to its corner and you answer.

| Key | |
|---|---|
| `enter` | Type to the agent, for example to answer its questions. `ctrl-]` stops typing |
| `r` | After a failed check, send the agent what the check printed |
| `tab`, `1`–`4` | Choose an agent |
| `t` | Switch between the ring and the agents' full terminals |
| `z` | Fill the screen with one agent (in the terminals view) |
| `d` | Read an agent's changes |
| `k` | Keep an agent's code |
| `q` | Stop the race |

The ring needs a window of at least 80×24 and a terminal with 256 colours; anything
less shows the terminals. `--terminals` starts there, and `--calm` turns off the
intro, flashes and shaking.

**How a winner is chosen.** When an agent goes quiet, its files are checked with
your command. The first agent to pass wins, and its time stops. An agent that
edited existing tests is marked, since that's one way to pass. Without `--check`
there's no automatic winner: you pick.

**What happens to the code.** The code you keep is put in your folder, staged but
not committed. Everyone else's is saved in git too, under `refs/bloodsport/`.
`bloodsport clean` deletes finished races' folders and leaves that saved work alone.

## Share

```sh
bloodsport replay               # the newest fight as one web page, about 45 seconds long
bloodsport replay --terminals   # what the agents' terminals showed instead
bloodsport stats                # who wins your races, and how fast
```

A replay is a single file of 3 to 4 MB that works offline. Open it to watch the
fight, save it as a video, or save the winner's poster. Bloodsport uploads nothing. It
hides what looks like a secret, tells you what it hid, and **can miss some, so
watch a replay through before you share it.**

Got a few races behind you? Add them to the [leaderboard](docs/LEADERBOARD.md).

## Before you race

- **Races cost tokens.** Every agent does the whole task. Bloodsport asks before it starts.
- **A worktree isn't a sandbox.** It keeps agents out of each other's files, but
  they run as you and can reach the rest of your computer. Each agent keeps its
  own permission prompts, and Bloodsport never turns them off.
- **Only committed work takes part.** Agents start from your last commit.
- **Races are recorded** in `.bloodsport/` in your project, which git ignores.
  What the agents print is in there, secrets included, until you run `bloodsport clean`.

## Speed

Measured on an Apple M2 Pro in a 200x50 terminal with two agents:

| | In the ring | With the full terminals |
|---|---|---|
| Typing a letter to an agent and seeing it | 2.6 ms, 5.4 ms at worst | 2.3 ms, 2.9 ms at worst |
| Pressing a key such as `q` and seeing the result | 0.9 ms, 2.4 ms at worst | 0.4 ms, 2.6 ms at worst |
| Waiting on quiet agents | 2.7% of one core | 0.4% of one core |

The ring moves 30 times a second and takes 0.12 ms to paint. In a very large window
(240x67) a fight takes 4.6% of one core. The program is 3.2 MB and uses 6 MB of memory.

These are medians without your terminal's own drawing time. Repeat them with
`scripts/speed.py build/bloodsport` and `blood bench`.

## Build from source

Bloodsport is written in [Blood](https://github.com/anomalyco/blood). You need
git, Blood 0.0.28 and Clang 16 or newer.

```sh
git clone https://github.com/krishpranav/bloodsport && cd bloodsport
scripts/install-blood.sh           # skip this if you have Blood
export PATH="$HOME/.blood/bin:$PATH"
blood build --release -o bloodsport
./bloodsport demo
```

If the build picks up an old Clang on a Mac, put `BLOOD_CC=/usr/bin/clang` in front.
Run the tests with `blood test`, `scripts/e2e.sh ./bloodsport`,
`scripts/e2e-demo.sh ./bloodsport` and `scripts/e2e-corner.sh ./bloodsport`; the scripts need tmux.

## Not affiliated

The fighters are original drawings. Bloodsport isn't made or endorsed by the
companies behind the agents it runs, and their names belong to them.

## License

MIT
