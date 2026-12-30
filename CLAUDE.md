# Roblox development environment

This repository is the workshop, not a game. Games live in their own folders and repositories, made with
`lune run tools/new-game "Name" path`.

## Start of a session

1. Read `docs/PROJECT_STATUS.md` and `docs/NEXT_TASKS.md`.
2. Tools missing (a cloud session)? Run `tools/setup-cloud.sh`.
3. Run the three checks below. Fix a failure before anything else.
4. An earlier note saying that something works is not proof. `docs/TESTING_REPORT.md` says what was run.

For game work, start with the `roblox-dev-manager` skill. It holds the 14-step workflow, from understanding the
request to the checkpoint, and says which skill does what.

## Checks

```bash
lune run tools/selftest
lune run tools/check template
lune run tools/check-skills
```

GitHub Actions also runs them on Windows and Linux after a push (`.github/workflows/checks.yml`). Run them yourself first.

## Rules

- A feature is finished when its behaviour was tested, not when its code was written.
- If something could not be tested, label it UNVERIFIED and say why.
- Existing games are not touched without the user asking for work on that game. Back up before changing.
- Ask before anything that publishes, pays, deletes, needs an account or extra permission, uploads assets, changes
  live player data, or adds third-party code or plugins.
- This repository is public. No keys, cookies, personal details or private game content.
- Add a tool, server or library only if it does something that nothing here does.
- Pin every version, and record the source and checksum of anything vendored.

The bar for games is `template/docs/QUALITY_STANDARDS.md`.

## Conventions

- Luau is formatted with `template/stylua.toml`. Tools run on Lune and must work on Windows, macOS and Linux.
- Skills: under 500 lines, details in `references/`, API facts taken from `tools/rbxdocs`, not from memory.
- New tool behaviour gets a check in `tools/selftest.luau`.

## End of a session

Update `docs/PROJECT_STATUS.md` (completed, tested, failed, unfinished, files changed, next task),
`docs/NEXT_TASKS.md`, `docs/TESTING_REPORT.md` and `docs/CHANGELOG.md`. Run the checks, then commit.
