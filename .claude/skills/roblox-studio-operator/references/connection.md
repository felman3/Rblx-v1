# Connecting Claude to Studio

Source: Roblox's documentation, `studio/mcp`, read in December 2026.

## On the PC with Studio

1. Update Studio, and open any place.
2. Open **Assistant**, then the **...** menu, then **Manage MCP Servers**.
3. Turn on **Enable Studio as MCP server**.
4. Under quick connect, choose **Claude Desktop** or **Claude Code** and accept.
5. Restart Claude. The entry shows a green light when connected.

If quick connect is not offered, add the server by hand. Back the file up first.

Claude Code, on Windows, in PowerShell. `--scope user` makes it available in every folder:

```powershell
claude mcp add --scope user Roblox_Studio -- cmd.exe /c "$env:LOCALAPPDATA\Roblox\mcp.bat"
```

Claude Desktop, in `claude_desktop_config.json` on Windows:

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

`%LOCALAPPDATA%` fails if the Windows user name contains a space. Then write the full path, for example
`C:\\Users\\Two Words\\AppData\\Local\\Roblox\\mcp.bat`.

On macOS the command is `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP`, with no arguments.

## Permissions

Click **MCP** at the bottom right of Studio, then **MCP Permissions**. Cloud features (uploads, products,
publishing) are set per game as Safe, Balanced or Full. Keep the live game on Safe. Folders Claude may upload
from must be approved here.

## Checking it

Ask Claude to list the open Studios, then to run `tools/studio/verify-environment.luau`. Every value in the
result should be `true`.

## Only one server is needed

Older community servers and Roblox's first `studio-rust-mcp-server` did the same job. The first is redundant
and the second is no longer developed. Two servers controlling one Studio get in each other's way.
