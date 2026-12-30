# Changelog

## 1.1.1 - 30 December 2026

First run on the owner's PC with Studio. All 14 Studio tests pass.

- Fixed in the starter game: Studio replaced its lighting when it opened the file, and it used Roblox's old chat. Games made with 1.1.0 or earlier have
  both problems: copy the `Lighting` and `TextChatService` parts of `template/starter-place.project.json`, or set `LightingStyle` and `ChatVersion` in
  Studio.
- Fixed in the Studio scripts: the performance snapshot gave seconds as milliseconds and had too tight a frame limit; the multiplayer test gave up before
  the players had loaded, and two of its checks could pass without them.
- The security scan accepts the lighting setting that Studio uses now, and still reports the old ones.
- Thirteen new checks for the tools, 94 in all.
- The setup guide says what the tests really show.

## 1.1.0 - 30 December 2026

- `tools/setup-windows.ps1`: sets up and checks a Windows PC with one command, and writes a report.
- Every check runs on Windows and Linux after each push.
- Fixed: the skill check on normal computers; the interface audit's bottom edge and text size; the connection command, which reached one folder
  only and broke on user names with a space; new games from the packaged plugin.
- Skills say where to find their tools.
- The PC guide is one paste for Claude, with 14 Studio tests and what each should show.

## 1.0.0 - 30 December 2026

- Starter game: saving with session locks, checked remotes, purchases that survive crashes, interface for touch, keyboard and gamepad, 45 tests.
- Tools: quality gate, security scan, place inspector, offline Roblox documentation, economy simulator, new-game command, model and sound makers, six
  Studio scripts.
- 15 skills with nine reference files, and a checker for them.
- Setup guide, reports, and the working rules in `CLAUDE.md`.
