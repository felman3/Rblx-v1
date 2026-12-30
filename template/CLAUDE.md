# GAME_NAME

A Roblox game built from the environment at github.com/felman3/Rblx-v1. Its skills are
the `roblox-dev` plugin; `.claude/settings.json` asks for it.

## Start of a session

1. Read `docs/PROJECT_STATUS.md`, `docs/NEXT_TASKS.md` and `docs/features.toml`.
2. Run `lune run tools/check`. If it fails, fix that before anything else.
3. If Studio is needed, call `list_roblox_studios` and confirm the place name.
4. Do not trust "done" in old notes. Only `verified` in `features.toml` counts, and
   re-test it if the code changed since.

## Where things live

- `src/shared`, `src/server`, `src/client`: all code. Git is the source of truth. Edit files,
  never the copies in Studio: Rojo overwrites them.
- The place file: map, lighting, art, interface instances. Studio is the source of truth.
  Save it, and publish only when the user asks.
- `src/shared/Config.luau`: numbers to tune. `src/shared/Net/Contract.luau`: every remote.
- `docs/`: design, architecture, status. `docs/features.toml`: what is really finished.
- `docs/QUALITY_STANDARDS.md`: the bar each feature and each release must meet.

## Rules

- The server decides everything. A client may only ask. Every request goes through `ServerNet`
  and is checked again in the service: ownership, distance, cooldown, price.
- Player data changes only through `PlayerData:transact`. Purchases only through `Receipts`.
- Rules that can be pure functions go in `src/shared/Logic` with tests.
- A feature is finished when its behaviour was tested in Studio and the evidence is written in
  `features.toml`, not when the code exists.
- Ask before publishing, spending Robux, changing live data, deleting work, or adding third-party code.

## Commands

```bash
lune run tools/check            # the gate; run before every commit
lune run tests/run beacon       # only test files whose name contains "beacon"
rojo serve                      # live sync into Studio (press Connect in the Rojo plugin)
lune run tools/rbxdocs search "words"   # official documentation, offline
```

## End of a session

Update `PROJECT_STATUS.md` (completed, tested, failed, unfinished, files changed, next task),
`NEXT_TASKS.md`, `features.toml` and `CHANGELOG.md`. Then run the gate and commit.
