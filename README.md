# Bloodsport

Make your coding agents fight over the same task. Watch the race live, keep the
winner's code.

```sh
bloodsport "fix the login bug" --agents claude,codex --check "npm test"
```

Each agent gets its own git worktree and its own live terminal. The first one to
pass your check wins. You review the diff and decide whether to keep it.

Written in [Blood](https://github.com/anomalyco/blood). **Under construction:**
see [the build plan](docs/PLAN.md) for what works so far.

## Build from source

You need git, [Blood](https://github.com/anomalyco/blood) 0.0.28 and Clang 16 or newer.

```sh
blood build bloodsport.main --release -o bloodsport
```

## License

MIT
