# Tools

Run these from the root of a game (or of this repository, naming the game folder).
They need the programs in `rokit.toml`; Blender and audio tools need only Python.

| Command | What it does |
| --- | --- |
| `lune run tools/check [game] [--fix]` | The quality gate: format, lint, types, tests, build, security, vendored files, feature list. Run before every commit. |
| `lune run tools/audit [game]` | Only the security scan. Works on any Rojo project. |
| `lune run tools/inspect-place file.rbxl` | Counts and warnings for a place or model file, and a backdoor scan of its scripts. Read-only. |
| `lune run tools/rbxdocs sync` / `search` / `class` / `page` | Roblox's official documentation, offline. |
| `lune run tools/simulate-economy run design.luau` / `odds 0.01 90` | When players can afford things, where they get stuck, and what odds really cost. |
| `lune run tools/new-game "Name" folder` | Starts a game from the template. Only in the environment repository. |
| `lune run tools/selftest` | Tests the tools themselves. Only in the environment repository. |
| `lune run tools/check-skills` | Checks the skills: headers, links, engine names, code examples. Only in the environment repository. |
| `powershell -ExecutionPolicy Bypass -File tools\setup-windows.ps1 [-CheckOnly]` | Sets up and checks a Windows PC, and writes `build/windows-report.txt`. Only in the environment repository. |
| `python tools/audio/sfx.py list` | Original sound effects from code. |
| `blender --background --python tools/blender/example_brazier.py -- build/assets` | Original mesh, checked, exported and rendered. |

`studio/` holds scripts for Claude to run inside Studio with `execute_luau`:

| Script | Runs in | Answers |
| --- | --- | --- |
| `verify-environment.luau` | Edit | Can Claude create, change, run and remove things here? |
| `census.luau` | Edit | What is in this place, and what looks expensive? |
| `inspect-scripts.luau` | Edit | Does this inserted asset hide a backdoor? |
| `performance-snapshot.luau` | Client, playing | Frame time, draw calls, triangles, memory, network |
| `ui-audit.luau` | Client, playing | Off-screen, tiny, cut-off or overlapping interface elements |
| `multiplayer-test.luau` | Edit | Does the game work with several players? |
