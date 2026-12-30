# Installed tools

Versions are pinned in `rokit.toml`. "Cloud" is the container this was built in; it is thrown away after the session, so on a new one run
`tools/setup-cloud.sh`. A cloud environment named `rblx-v1` runs it by itself, once a session is started there. Nothing was installed on the owner's PC. "Windows" is a fresh Windows machine from GitHub Actions,
set up with `tools/setup-windows.ps1`, the same command the owner runs.

| Tool | Version | Why | Cloud | Windows | Owner's PC |
| --- | --- | --- | --- | --- | --- |
| [Rojo](https://github.com/rojo-rbx/rojo) | 7.8.1 | Code in files and Git, synced into Studio | Verified: build, sourcemap | Verified: build, sourcemap | REQUIRES OWNER ACTION; live sync UNVERIFIED |
| [Lune](https://github.com/lune-org/lune) | 0.11.2 | Runs Luau outside Roblox: tests and tools | Verified | Verified | REQUIRES OWNER ACTION |
| [Selene](https://github.com/Kampfkarren/selene) | 0.33.0 | Finds mistakes | Verified, also with planted mistakes | Verified | REQUIRES OWNER ACTION |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | 2.7.0 | Formatting | Verified | Verified | REQUIRES OWNER ACTION |
| [Luau LSP](https://github.com/JohnnyMorganz/luau-lsp) | 1.71.0 | Strict type checking against Roblox's API | Verified, also with planted mistakes | Verified | REQUIRES OWNER ACTION |
| [Wally](https://github.com/UpliftGames/wally) | 0.3.2 | Packages, if a game ever needs one | Verified: installed a real package. Cloud sessions need `api.wally.run` allowed | Verified: starts | REQUIRES OWNER ACTION |
| [Rokit](https://github.com/rojo-rbx/rokit) | 1.2.0, checksum checked | Installs all of the above | Not used: it needs GitHub's API, which is blocked | Verified | REQUIRES OWNER ACTION |
| Blender (`bpy`) | 5.3.1 | Makes, checks, exports and renders models | Verified | UNVERIFIED | Optional |

## Included in this repository

| Part | Version or source | State |
| --- | --- | --- |
| [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | commit `45c9847`, unmodified, checksum checked by the gate | Verified against a simulated data store; real data stores UNVERIFIED |
| Tools in `tools/` | this repository | Verified, except `tools/studio/`, which needs Studio |
| Skills in `.claude/skills/` | this repository | Verified: found, load, install as a plugin |

## Added by Studio itself

| Part | Get it | State |
| --- | --- | --- |
| Studio MCP server | Built into Studio. [Setup](STUDIO_SETUP.md) | REQUIRES OWNER ACTION |
| Rojo plugin | `tools/setup-windows.ps1` installs it when Studio is there | UNVERIFIED |

## Removing

Cloud tools live in `/usr/local/bin` or `~/.local/bin`. On a PC, delete the `.rokit` folder in your user folder. Uninstall the skills with
`/plugin uninstall roblox-dev@rblx-v1`.
