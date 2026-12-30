# Project status

Last updated: 30 December 2026.

**The tools, the Studio connection and the starter game work on the owner's PC. A real phone, real saving and real purchases are unproven.**

## Completed

- Audit and research ([report](ENVIRONMENT_REPORT.md))
- Pinned toolchain, with a setup script for cloud sessions
- Starter game with saving, remotes, purchases, interface, controls and tests
- Quality gate, security scan, place inspector, offline documentation, economy simulator, model and sound tools
- 15 skills, with a checker
- Documentation, and a setup guide for the PC
- One-command setup and report for a Windows PC, `tools/setup-windows.ps1`
- Every check on Windows and Linux after each push
- A cloud environment, `rblx-v1`, that installs the tools for new sessions
- The owner's PC: set up, connected to Studio, and all 14 Studio tests run

## Tested

See [TESTING_REPORT.md](TESTING_REPORT.md). In short: tools 94 of 94, starter game 8 of 8 with 45 tests, skills without problems, and 14
of 14 Studio tests, two of them after a fix. The whole workflow was run once in a temporary game, up to the point where Studio is needed.

## Failed

Nothing is failing now. The Studio tests led to seven fixes: in the starter game's project file, two Studio scripts and the security scan. All are
listed in the testing report.

## Unfinished

- Every check that needs a real phone, a published test game or a Roblox purchase.
- The starter game's three features are `built`, not `verified`: the beacon lacks a real phone, saving a real data store, purchases a test in Studio.

## Files changed in the last session

`template/starter-place.project.json`, `template/docs/features.toml`; `tools/studio/performance-snapshot.luau`,
`tools/studio/multiplayer-test.luau`, `tools/lib/audit.luau`, `tools/selftest.luau`; one table in the `roblox-studio-operator` skill; the setup guide and the reports.

## Next

Task 1 in [NEXT_TASKS.md](NEXT_TASKS.md): finish the evidence for the starter game, beginning with a real phone.
