# Build plan

Bloodsport gives several coding agents the same task, runs them side by side in
real terminals, and lets you keep the code of whichever one wins.

```sh
bloodsport "fix the login bug" --agents claude,codex --check "npm test"
```

## Rules that hold in every phase

1. **Your code is safe.** Each agent works in its own git worktree. Nothing is
   merged, committed to your branch, or deleted without a yes from you.
2. **Agents keep their own permission prompts.** Bloodsport never passes a
   "skip permissions" flag. A worktree is separation, not a sandbox.
3. **Nothing leaves the machine.** No telemetry and no uploads.
4. **Every cell is on purpose.** Layout is a pure function from size to
   rectangles, and tests prove the rectangles tile the screen with no gap and no
   overlap at every size.
5. **Tests come first.** Races are tested with scripted agents, so the test suite
   never spends a token.

## How it works

```text
 agent process --pty--> reader task --channel--> vt terminal --+
 agent process --pty--> reader task --channel--> vt terminal --+-> grid -> diff -> your terminal
 git / check jobs ------------------- channel -> race state  --+
 keyboard, mouse, resize ---------------------> race state   --+
```

- One thread owns all state and all drawing, so there are no locks around either.
- Reader tasks block on their agent's output, then wake the main loop. An idle
  race uses no CPU.
- Frames are capped at 60 per second. Only changed cells are sent.
- Checks and git commands run on background tasks and never hold up a frame.

## Phases

### 1. Live race

- [x] Command line: task, `--agents`, `--check`, helpful errors
- [x] Agent registry: Claude Code, Codex, Gemini, OpenCode, or any command
- [x] One worktree per agent, created from the current commit
- [x] Agents running in real terminals, drawn side by side
- [x] Header with the task and a race clock
- [x] Focus, typing into an agent, scrollback, mouse, resize
- [x] Clean shutdown that always restores your terminal

**Done when** two scripted agents race on screen, every layout test passes from
40x12 to 300x100, and quitting leaves no process behind.

### 2. Pick a winner

- [x] Referee: working, quiet, needs you, checking, passed, failed, exited
- [x] Runs `--check` when an agent goes quiet after changing files
- [x] Scoreboard: place, time, check result, lines and files changed
- [x] Flags agents that are stuck or waiting for your answer
- [x] Winner banner

**Done when** the first agent to pass the check is named winner, and the time
counts the agent's work rather than the check's.

### 3. Keep the winner

- [x] Diff viewer for each agent, inside the app
- [x] Keep: applies the winner's changes to your working tree, all or nothing
- [x] Every agent's result is saved to a git ref before any cleanup
- [x] `bloodsport clean` lists old races, then asks before removing them

**Done when** a conflicting change is refused without touching a file, and a
removed worktree can still be recovered.

### 4. Shareable replay

- [x] Records every race with timing
- [x] `bloodsport replay` writes one self-contained HTML file
- [x] Idle time cut, playback sped up, likely secrets masked
- [x] Lists what was masked and asks you to look before you share

**Done when** the replay matches the live screen cell for cell and planted
secrets never reach the file.

### 5. Launch

- [x] `bloodsport demo`: a full race with scripted agents, no accounts, no tokens
- [x] `bloodsport stats`: wins and times from your own races
- [x] CI on macOS and Linux, release builds, one-line install with checksums
- [x] First release published, and the one-line install tried from it
- [x] README with a real recording and measured speed
- [x] Public leaderboard format, filled only with real submitted races

**Done when** someone with nothing but git can install it and watch a race in
under a minute.

### 6. The ring

The race becomes a boxing match you can read at a glance. Every move stands for something Bloodsport
measured: changed files are punches, the check is the big swing, a failed check is a knockdown, and
the winning check is the knockout.

- [x] Drawing: pixel canvas, lettering, one skeleton, a character for each agent, the arena
- [x] Fight director: turns race events into moves; the same race always gives the same fight
- [x] Live screen: the ring is the default view, and one key shows the full terminals
- [x] Corner: answer an agent on its stool, and send a failed check's output back to it
- [x] More agents: Antigravity, Copilot, Kimi and Cursor
- [x] Replays, poster, demo and README show the ring
- [ ] Checked in real terminals, on macOS and Linux, and measured

Done when: someone who has never seen Bloodsport can tell who is ahead without reading a word.

## Speed targets

Measured on an Apple M2 Pro and published with the commands to repeat them.

| What | Target |
|---|---|
| Drawing one 200x50 frame | under 1 ms |
| Key press to agent | under 5 ms |
| CPU while agents are idle, full terminals | under 1% |
| CPU while the ring is showing | under 5% |
| Binary size | under 5 MB |

## Risks

| Risk | Plan |
|---|---|
| Blood is pre-alpha and changes daily | Pin 0.0.28 and lock every package |
| Agent tools change their screens | Judge by activity, files and the check, never by reading their text |
| Races cost tokens | Two agents by default, and a confirmation before starting |
| Replays leak secrets | Mask before writing, never upload, ask for a look first |
