# How the environment fits together

```text
You ask Claude for something
   |
   v
Skills (.claude/skills)            how to think and what to check
   |                 \
   v                  v
Files in Git          Roblox Studio, through its built-in MCP server
  src/ tests/ docs/     world, art, interface instances, play tests
   |                    ^
   |  rojo serve -------|   code goes one way: files to Studio
   v
tools/check                        format, lint, types, tests, build, security
```

## Decisions

| Decision | Reason | Look again when |
| --- | --- | --- |
| Only Roblox's own Studio MCP server | It covers reading, editing, running, testing, input, screenshots and uploads, and is maintained with Studio. Community servers repeat it with wider permissions | It lacks something that a game needs |
| Partially managed Rojo: Git owns code, the place owns the world | Code gets history, tests and review. Maps and art are easier to make in Studio | A game has only a few scripts: use Studio's Script Sync instead |
| Tests run outside Studio on Lune | About 2 seconds, on any computer, with simulated data stores, players and crashes | Roblox offers something equal that runs without Studio |
| Own small test runner instead of TestEZ | TestEZ has had no update since January 2023. Jest-Roblox is active, but heavy for this | The tests need mocking or snapshots |
| No game framework | Knit is archived. Plain modules with a `Main` do the job | Never needed so far |
| ProfileStore, copied in | Session locking is hard to get right. A copy at a fixed commit cannot change by itself | A fix is released |
| Skills as a plugin from this repository | One source for all games, updated in one place | |
| Tools are copied into each game | A game keeps working if this repository changes or disappears | |

## Parts

- `template/`: the starting point for a game, itself a small working game. A player spends embers to light a beacon together with others. It exercises saving,
  remotes, purchases, interface and controls, so that there is a tested example of each.
- `tools/check.luau`: eight checks. It also reads `docs/features.toml` and refuses a feature marked `verified` without evidence.
- `tools/studio/`: scripts that Claude runs inside Studio. They return JSON and clean up after themselves.
- `tools/lib/robloxStd.luau`: builds the linter's knowledge of Roblox from the published API, because the linter's own download fails behind some
  company and cloud proxies.

## Limits to know about

- Play tests, looks, sound and real phones can only be judged in Studio or in the published game.
- A cloud session cannot reach Studio unless Remote Control is set up on the PC.
- The simulated data store imitates ProfileStore's own expectations, not every limit of Roblox's service.
