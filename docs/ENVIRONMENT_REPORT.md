# Environment report

30 December 2026. Labels: **VERIFIED** means that it was run and gave the right result. **UNVERIFIED** means that it could not be run here.
**REQUIRES OWNER ACTION** means that only a person at the PC can start it.

**The environment is not complete.** The tools, skills and starter game are VERIFIED in the cloud and on a fresh Windows machine. The Studio
connection, the Studio tests and the owner's own PC are not.

## 1. Initial audit

The work ran in a cloud container. The owner's PC could not be inspected: no computer was connected to the session. So nothing here describes what is installed on it.

| Area | Found |
| --- | --- |
| Present in the cloud | Git, GitHub access, Node.js, Python, Rust, Go, Java, FFmpeg, ImageMagick, a browser for tests |
| Missing | All Roblox tools, and Blender |
| Outdated | Nothing relevant |
| Broken | Several account plugins cannot connect from the cloud, because their addresses are blocked. None matter for Roblox |
| Skills | Older general Roblox skills: short instructions, no references, no tests |
| Repository | Empty |
| Compatibility | Rokit cannot reach GitHub's API from the cloud, so `tools/setup-cloud.sh` replaces it there. Wally's server was blocked until the owner allowed it. The linter cannot download its Roblox definitions through the proxy |

## 2. Everything researched

### Connecting to Studio

| Option | Decision |
| --- | --- |
| [Studio's built-in MCP server](https://create.roblox.com/docs/studio/mcp) | **Use.** Official; reads and edits the game, runs code and play tests, sends input, takes screenshots, inserts and generates assets |
| [studio-rust-mcp-server](https://github.com/Roblox/studio-rust-mcp-server) | No. Roblox's first version, no longer developed |
| [robloxstudio-mcp](https://github.com/boshyxd/robloxstudio-mcp) and forks | No. The original is archived, and it repeats the built-in server |
| Studio Script Sync | For small or existing games, instead of Rojo |

### Other connections for Claude

| Option | Decision |
| --- | --- |
| [Blender's own MCP server](https://projects.blender.org/lab/blender_mcp) | Optional, on the PC. Needed only to watch or steer work in Blender |
| [Community Blender MCP](https://github.com/ahujasid/blender-mcp) | No. Security problems have been reported, and the official one exists |
| Documentation servers such as Context7 | No. Roblox's own documentation is searched offline with `tools/rbxdocs` |
| GitHub, Figma, Canva | Already available to the owner. Useful for code, interface sketches and thumbnails |
| Roblox Open Cloud | Through Studio's server, with approval each time. No separate key to protect |

### Tools and libraries

| Option | Decision |
| --- | --- |
| Rojo, Lune, Selene, StyLua, Luau LSP | **Use** |
| Wally | Installed and working, not needed yet |
| [Rokit](https://github.com/rojo-rbx/rokit) | **Use** on the PC. Replaces Foreman and Aftman |
| [TestEZ](https://github.com/Roblox/testez) | No. Not maintained since January 2023 |
| [Jest-Roblox](https://github.com/Roblox/jest-roblox) | Later, if tests need it |
| StudioTestService | **Use**, for tests with several players |
| [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | **Use** |
| [Knit](https://github.com/Sleitnick/Knit) | No. Archived |
| [Zap](https://github.com/red-blox/zap), [Blink](https://github.com/1Axen/blink) | Only if network traffic becomes a measured problem |
| React-lua, [Fusion](https://github.com/dphfox/Fusion), [Vide](https://github.com/centau/vide) | Only for interfaces with a lot of changing state |
| Tarmac, Asphalt, Mantle | Not needed |

### Studio plugins

| Option | Decision |
| --- | --- |
| Rojo's plugin | **Use** |
| Luau LSP Companion | Optional, for people who edit in VS Code |
| [Roblox Blender plugin](https://github.com/Roblox/roblox-blender-plugin) | Optional, official |
| General building plugins | None recommended. A plugin can see and change the entire place, and Claude can build without them |

### Making assets

Blender through Python for models, Python for sound effects, Studio's generators for drafts, Roblox's licensed sound library for music. Free models are not used as finished
art, and are quarantined and read if used at all.

## 3. Installed and verified

In the cloud container: Rojo, Lune, Selene, StyLua, Luau LSP, Wally, Blender's Python module, ProfileStore, the starter game, the tools, and the 15 skills.
On a fresh Windows machine: the same, except Blender, set up by `tools/setup-windows.ps1`. GitHub Actions repeats both after every push.

Versions are in [INSTALLED_TOOLS.md](INSTALLED_TOOLS.md), and proof in [TESTING_REPORT.md](TESTING_REPORT.md).

## 4. Prepared but UNVERIFIED

- The six Studio scripts in `tools/studio/`.
- Rojo live sync.
- Blender on Windows, and Rojo's plugin in Studio.
- The cloud environment `rblx-v1` preparing a new session by itself.

## 5. Needs the owner

Exact steps are in [STUDIO_SETUP.md](STUDIO_SETUP.md):

1. Turn on Studio's MCP server, and connect Claude.
2. In Claude on the PC, paste the prepared prompt. It installs the tools, checks them, and runs the 14 Studio tests.
3. Click when asked: open the starter place, press Connect in Rojo, leave the test windows alone.
4. Optional: Blender connector; turning off older skills that overlap.

## 6. Skills

Fifteen, in `.claude/skills/`. See [SKILLS_INDEX.md](SKILLS_INDEX.md). VERIFIED: they pass the checker, and load from the owner's Claude account.

## 7. Studio connection test

**Not done.** Studio runs only on Windows and Mac, and no computer was connected. No claim is made that it works from this environment. The test is prepared in the setup
guide, "The Studio test". VERIFIED around it: the setting is saved correctly from three Windows terminals, and the start command answers, with a
stand-in for Studio's file. It fails for a Windows user name with a space unless the full path is used.

## 8. Toolchain

VERIFIED on Linux and Windows. All checks pass: 81 of 81 for the tools, 8 of 8 for the starter game including 45 tests, and no problems in the skills.

## 9. Security

- No keys, cookies or passwords were used, asked for or stored. The gate refuses code that contains any.
- Nothing was published, uploaded to Roblox, bought or deleted.
- Existing games were read but not changed.
- Downloads are pinned to a version and a checksum. No install script from the internet was run.
- One third-party module is included: ProfileStore, unmodified, with its licence and checksum.
- The automatic runs on GitHub can only read this repository, and hold no keys. They were added on 30 December 2026.
- Studio's cloud features always ask for permission in projects made from the template.
- In Studio, the starter game saves to memory and not to live data.
- **This repository is public.** Keep games in their own repositories.

## 10. Recommendations

1. Do the Studio test first. Until then, half of the workflow is unproven.
2. Use a separate experience for development. Studio play tests can write to the live data of the game that is open.
3. Start with one small game, and play the grey-box version before making art.
4. Try every release on a real phone.
5. Run the checks after Studio updates. The engine changes every week.
