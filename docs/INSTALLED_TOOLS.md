# Installed tools

Versions are pinned in `rokit.toml`. "Cloud" is the container this was built in; it is thrown away after the session, so on a new one run
`tools/setup-cloud.sh`. A cloud environment named `rblx-v1` runs it by itself, once a session is started there. "Windows" is a fresh
Windows machine from GitHub Actions. It and the owner's PC were set up with the same command, `tools/setup-windows.ps1`.

| Tool | Version | Why | Cloud | Windows | Owner's PC |
| --- | --- | --- | --- | --- | --- |
| [Rojo](https://github.com/rojo-rbx/rojo) | 7.8.1 | Code in files and Git, synced into Studio | Verified: build, sourcemap | Verified: build, sourcemap | Verified: build, live sync |
| [Lune](https://github.com/lune-org/lune) | 0.11.2 | Runs Luau outside Roblox: tests and tools | Verified | Verified | Verified |
| [Selene](https://github.com/Kampfkarren/selene) | 0.33.0 | Finds mistakes | Verified, also with planted mistakes | Verified | Verified |
| [StyLua](https://github.com/JohnnyMorganz/StyLua) | 2.7.0 | Formatting | Verified | Verified | Verified |
| [Luau LSP](https://github.com/JohnnyMorganz/luau-lsp) | 1.71.0 | Strict type checking against Roblox's API | Verified, also with planted mistakes | Verified | Verified |
| [Wally](https://github.com/UpliftGames/wally) | 0.3.2 | Packages, if a game ever needs one | Verified: installed a real package. Cloud sessions need `api.wally.run` allowed | Verified: starts | Verified: starts |
| [Rokit](https://github.com/rojo-rbx/rokit) | 1.2.0, checksum checked | Installs all of the above | Not used: it needs GitHub's API, which is blocked | Verified | Verified |
| Blender (`bpy`) | 5.3.1 | Makes, checks, exports and renders models | Verified | UNVERIFIED | Blender 5.2.2 was already there; the model tools were not run |

## Included in this repository

| Part | Version or source | State |
| --- | --- | --- |
| [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | commit `45c9847`, unmodified, checksum checked by the gate | Verified against a simulated data store; real data stores UNVERIFIED |
| Tools in `tools/` | this repository | Verified. In Studio: all but `inspect-scripts.luau`, which was only run on files |
| Skills in `.claude/skills/` | this repository | Verified: found, load, install as a plugin |

## Added by Studio itself

| Part | Get it | State |
| --- | --- | --- |
| Studio MCP server | Built into Studio 0.751. [Setup](STUDIO_SETUP.md) | Verified: connected once, all 14 tests |
| Rojo plugin | `tools/setup-windows.ps1` installs it when Studio is there | Verified: 7.8.1, live sync |

## Removing

Cloud tools live in `/usr/local/bin` or `~/.local/bin`. On a PC, delete the `.rokit` folder in your user folder. Uninstall the skills with
`/plugin uninstall roblox-dev@rblx-v1`.
