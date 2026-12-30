# Setting up your PC

These steps connect Claude to Roblox Studio. They need your computer, so a cloud session cannot do them. Written for Windows; differences on a
Mac are at the end.

**Use Claude on the PC itself**: the Claude desktop app (**Code**, with a folder on this computer) or Claude Code in a terminal. Studio only
talks to programs on the same computer. A Claude session in the browser or the cloud cannot reach it.

## 1. Connect Studio (you, about 5 minutes)

1. Open Roblox Studio, let it update, and open a **new Baseplate**.
2. Click **Assistant**, then the **...** menu, then **Manage MCP Servers**.
3. Turn on **Enable Studio as MCP server**.
4. Under quick connect, choose the Claude you use: **Claude Code**, **Claude Desktop**, or both.
5. Close Claude completely and open it again.

It works when Studio's MCP panel shows a green light. If the light is already green, change nothing.

## 2. Let Claude do the rest

Keep **only** the empty Baseplate open in Studio. Make a folder for Roblox work, open Claude on it, and paste:

```text
Set up and verify my Roblox environment on this PC.

1. If this folder is not the Rblx-v1 repository and does not contain it, clone https://github.com/felman3/Rblx-v1 here.
   If it is already here, pull. Do not overwrite local changes.
2. In Rblx-v1, run: powershell -ExecutionPolicy Bypass -File tools\setup-windows.ps1
   Show me the result, and fix what failed.
3. Follow "The Studio test" in docs/STUDIO_SETUP.md, with the roblox-studio-operator skill.

Work only in the empty Baseplate and in the starter game built from this repository. Do not open my other games, and do not
publish, upload or use live data. Tell me before test windows open, and wait for me when I have to click something.
```

The setup script installs Rokit, the pinned tools and Rojo's Studio plugin, runs every check, and writes `build/windows-report.txt`. It does not
change Claude's settings.

## The Studio test

For Claude. Record what really happened for each line in `docs/TESTING_REPORT.md`: VERIFIED, FAILED, or UNVERIFIED with the reason. Fix this
repository's own scripts when they fail, and run the line again.

| # | Do | Expect |
| --- | --- | --- |
| 1 | `list_roblox_studios`, `get_studio_state` | One Studio, editing, and it is the empty Baseplate. On the start page: open the Baseplate template with `list_place` and `open_place`. Anything else: stop and ask |
| 2 | `search_game_tree`, `inspect_instance` on the Baseplate part | Workspace with Baseplate, SpawnLocation, Camera, Terrain |
| 3 | `tools/studio/verify-environment.luau` with `execute_luau`, `Edit` | All six values are `true`: create, change, script, edit, run, clean up |
| 4 | `multi_edit`: make a script `ServerScriptService.TemporaryTest` that prints a word. Read it, change the word, read it again | The new text |
| 5 | `start_stop_play`, `get_studio_state`, `get_console_output`, wait for the character, one `screen_capture`, stop | The changed word in the console; a picture of a character on the plate; editing again after |
| 6 | Delete `TemporaryTest`, then search for it | Gone |
| 7 | `rojo build template/starter-place.project.json -o build/starter-place.rbxl`. **Ask the user to open it**, then list the Studios again | The starter place is found by name |
| 8 | `tools/studio/census.luau` in `Edit` | Valid JSON, streaming on, lighting style `Realistic` |
| 9 | Play it as a player: `character_navigation` to the beacon, then the real key and a real click on the button, about 18 sparks in all | Energy rises with each spark. When the beacon lights, embers rise and a notice appears. No errors or warnings on client and server |
| 10 | Move far away and try again | Refused with "Move closer to the beacon" |
| 11 | `tools/studio/ui-audit.luau` in `Client`, at desktop size and with a phone in the device simulator | No problems, or real ones to fix |
| 12 | `tools/studio/performance-snapshot.luau` in `Client`, next to the beacon | Valid JSON and nothing over budget |
| 13 | **Warn the user that windows will open**, and ask them to close other Roblox windows: each player is a whole Studio. `tools/studio/multiplayer-test.luau` in `Edit` | Every value is `true`, and no `timedOut` |
| 14 | `rojo serve` in `template`. **Ask the user to press Connect** in the Rojo plugin, then change a comment in a file and undo it | The change appears in Studio, and the file is clean in Git afterwards |

Then update `template/docs/features.toml` (only with evidence), `docs/TESTING_REPORT.md`, `docs/INSTALLED_TOOLS.md`,
`docs/ENVIRONMENT_REPORT.md` and `docs/PROJECT_STATUS.md`, run the checks, and commit. Ask before pushing if Git wants a sign-in.

## Permissions

Click **MCP** at the bottom right of Studio, then **MCP Permissions**. Keep your live game on **Safe**.

## By hand instead

1. Install [Git](https://git-scm.com/downloads) if you do not have it.
2. In PowerShell:

```powershell
git clone https://github.com/felman3/Rblx-v1.git
```

```powershell
cd Rblx-v1
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\setup-windows.ps1
```

You should see `0 failed`. Lines that say `YOUR ACTION` tell you what is left.

## Optional

- **Blender.** Only needed if you want to see or edit models yourself. Install [Blender](https://www.blender.org/download/) 5.1 or later, and add
  the Blender connector from Claude's connector directory. Roblox also has its own
  [Blender plugin](https://github.com/Roblox/roblox-blender-plugin) that sends objects straight to Studio.
- **Older skills.** If your account already has general Roblox skills, the new ones cover the same ground in more depth, and having both can make
  Claude pick the older one. In Claude's settings, consider turning off `roblox-game-engineer`, `roblox-studio-builder`, `roblox-qa-engineer` and
  `autonomous-game-developer`. Keep any skill that was written for one particular game.

## On a Mac

- The Studio command is `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`, without arguments.
- Download the Rokit file for macOS from its [releases page](https://github.com/rojo-rbx/rokit/releases/latest), run `./rokit self-install`
  in the unpacked folder, then `rokit install` in `Rblx-v1`.

## If something fails

| What you see | Do this |
| --- | --- |
| No quick connect button | In PowerShell, run the command below this table |
| No green light | Restart Studio and Claude. Check that only one Roblox server is in Claude's settings |
| No green light, and your Windows user name contains a space | Studio's usual start command breaks at the space. In Claude's settings, replace `%LOCALAPPDATA%` with the full path, such as `C:\\Users\\Two Words\\AppData\\Local`. Save a copy of the file first |
| Studio tools work in one folder but not in another | The connection was added for one folder. Add it with the command below |
| "No Studio found" | Open a place, not only Studio's start page |
| `rokit` is not recognised | Open a new terminal |
| Rojo's Connect does nothing | `rojo serve` must be running in the game's folder. Its version and the plugin's must match |
| The lint or types check cannot download | A firewall blocks `raw.githubusercontent.com` |

To see what is connected already:

```powershell
claude mcp list
```

To connect Studio to Claude Code in every folder, if it is not in that list:

```powershell
claude mcp add --scope user Roblox_Studio -- cmd.exe /c "$env:LOCALAPPDATA\Roblox\mcp.bat"
```

For Claude Desktop, open **Settings > Developer > Edit Config**. Save a copy of that file first. Then add this next to any servers that are
already there:

```json
{
  "mcpServers": {
    "Roblox_Studio": {
      "command": "cmd.exe",
      "args": ["/c", "%LOCALAPPDATA%\\Roblox\\mcp.bat"]
    }
  }
}
```
