# Setting up your PC

These steps connect Claude to Roblox Studio. They need your computer and your Roblox account, so they could not be
done from the cloud session that built this environment. About 15 minutes, once. Written for Windows; differences on a
Mac are at the end.

## 1. Connect Studio (the important one)

1. Open Roblox Studio and let it update.
2. Open any place. A new Baseplate is best for the first test.
3. Click **Assistant**, then the **...** menu, then **Manage MCP Servers**.
4. Turn on **Enable Studio as MCP server**.
5. Under quick connect, choose **Claude Desktop**, **Claude Code**, or both.
6. Close Claude completely and open it again.

It works when Studio's MCP panel shows a green light. If you connected Studio before, it may already be on: check for the
green light and skip the rest.

No quick connect button? For Claude Code, run this in a terminal:

```bash
claude mcp add --scope user Roblox_Studio -- cmd.exe /c "%LOCALAPPDATA%\Roblox\mcp.bat"
```

For Claude Desktop, open **Settings > Developer > Edit Config**. Save a copy of that file first. Then add this next to any
servers that are already there:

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

**Permissions:** click **MCP** at the bottom right of Studio, then **MCP Permissions**. Keep your live game on **Safe**.

## 2. Install the tools

1. Install [Git](https://git-scm.com/downloads) if you do not have it.
2. Install Rokit, which installs the other tools: from its
   [releases page](https://github.com/rojo-rbx/rokit/releases/latest), download the file ending in `windows-x86_64.zip`, open it,
   and double-click `rokit.exe`. Then close and reopen your terminal.
3. Get this repository:

```bash
git clone https://github.com/felman3/Rblx-v1.git
```

```bash
cd Rblx-v1
```

4. Install the pinned tools. Rokit asks whether you trust each one: they are Rojo, Lune, Selene, StyLua, Luau LSP and Wally.

```bash
rokit install
```

5. Add Rojo's plugin to Studio, then restart Studio:

```bash
rojo plugin install
```

6. Check that it all works. You should see `8 of 8 checks passed`.

```bash
lune run tools/check template
```

## 3. Run the Studio test

Open Claude Code in the `Rblx-v1` folder with **one empty Baseplate** open in Studio, and paste:

```text
Finish the Studio verification of this environment. Read docs/TESTING_REPORT.md, section "Not yet tested".

Use the roblox-studio-operator skill. Work only in the empty Baseplate that is open, and confirm its name first.
Do not publish or upload anything, and do not open my other games.

1. List the open Studios and read the state and game tree.
2. Run tools/studio/verify-environment.luau in Edit. It creates, changes and removes its own test objects.
3. Create a temporary script with multi_edit, read it back, change it, then delete it.
4. Start a play test, read the console, take one screenshot, stop.
5. Build the starter game with: rojo build template/starter-place.project.json -o build/starter-place.rbxl
   Ask me to open it. Then light the beacon as a player, through real input, and check the console.
6. Tell me before the test windows open, then run tools/studio/multiplayer-test.luau.
7. Run tools/studio/performance-snapshot.luau and ui-audit.luau during a play test.

Write what really happened in docs/TESTING_REPORT.md, including failures. Fix the environment's own scripts if they
fail, then commit.
```

## 4. Optional

- **Blender.** Only needed if you want to see or edit models yourself. Install [Blender](https://www.blender.org/download/) 5.1 or later, and add
  the Blender connector from Claude's connector directory. Roblox also has its own
  [Blender plugin](https://github.com/Roblox/roblox-blender-plugin) that sends objects straight to Studio.
- **Older skills.** If your account already has general Roblox skills, the new ones cover the same ground in more depth, and having both can make
  Claude pick the older one. In Claude's settings, consider turning off `roblox-game-engineer`, `roblox-studio-builder`, `roblox-qa-engineer` and
  `autonomous-game-developer`. Keep any skill that was written for one particular game.
- **Let cloud sessions reach Studio.** In the Claude desktop app: **Settings > Claude Code > Remote Control**, and choose the folder of your game.
  Without this, run Studio work from Claude on the PC itself.

## On a Mac

- The Studio command is `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`, without arguments.
- In step 2, download the Rokit file for macOS, and run `./rokit self-install` in the unpacked folder.

## If something fails

| What you see | Do this |
| --- | --- |
| No green light | Restart Studio and Claude. Check that only one Roblox server is in Claude's settings |
| "No Studio found" | Open a place, not only Studio's start page |
| `rokit` is not recognised | Open a new terminal |
| Rojo's Connect does nothing | `rojo serve` must be running in the game's folder. Its version and the plugin's must match |
| The lint or types check cannot download | A firewall blocks `raw.githubusercontent.com` |
