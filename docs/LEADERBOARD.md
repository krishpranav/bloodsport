# Leaderboard

Which agent wins real races, on real projects, with a real check. Every number
here comes from someone who ran those races.

**No races submitted yet.** Yours could be the first.

| Agent | Races | Wins | Passed the check | Median time to pass | Edited existing tests | People |
|---|---|---|---|---|---|---|

## Add your races

1. Race your agents with `--check`. Races without one don't count.
2. Run `bloodsport stats --json` and look at what it prints.
3. Open an issue titled "Leaderboard" and paste it.

It holds totals per agent and nothing about your work:

```json
[{"agent":"claude","races":12,"wins":7,"passes":10,"median_ms":184000,"tests_edited":1}]
```

That line shows the format; its numbers are made up. Agents you named yourself
are left out, because a name could say something about your project. Nothing is
ever sent by itself.

## How the table is made

- Races, wins, passes and edited tests are added up over everyone's submissions.
- The time shown is the median of people's medians.
- A person's newer submission replaces their older one.
- An agent is listed once it has 20 races from at least 3 people.
- Demo races never count, and neither do submissions that can't be right, such
  as more wins than races.

## What it can't tell you

People pick their own tasks, checks, models and settings, and nobody verifies a
submission. Read it as what happened to the people who raced, not as a
controlled benchmark. Your own `bloodsport stats` says more about your code.
