# Project status

Last updated: 30 December 2026.

**The tools, skills and starter game work in the cloud and on a fresh Windows machine. Studio, and the owner's own PC, are unproven.**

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

## Tested

See [TESTING_REPORT.md](TESTING_REPORT.md). In short: tools 81 of 81, starter game 8 of 8 with 45 tests, skills without problems, on
Linux and Windows. The whole workflow was run once in a temporary game, up to the point where Studio is needed.

## Failed

Nothing is failing now. Problems that were found and fixed are listed in the testing report.

## Unfinished

- Every check that needs Studio, the owner's PC, a phone or a Roblox account.
- The starter game's three features are `built`, not `verified`.

## Files changed in the last session

`tools/setup-windows.ps1` and `.github/workflows/checks.yml` (new); `tools/check-skills.luau`, `tools/check.luau`, `tools/lib/robloxStd.luau`,
`tools/studio/ui-audit.luau`, `tools/selftest.luau`, `tools/new-game.luau`; one paragraph in eleven skills; the setup guide and the reports.

## Next

Parts 1 and 2 of [STUDIO_SETUP.md](STUDIO_SETUP.md), on the PC with Studio.
