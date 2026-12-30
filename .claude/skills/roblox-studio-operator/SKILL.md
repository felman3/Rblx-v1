---
name: roblox-studio-operator
description: Operates a live Roblox Studio through its built-in MCP server - inspecting the game tree, creating and editing instances and scripts, inserting assets, running play tests, sending keyboard and mouse input, taking screenshots and reading the console. Use whenever a task involves Studio itself, when tools named Roblox_Studio or roblox studio are available, when connecting Claude to Studio, or when a Studio tool call fails or behaves strangely.
---

# Studio operator

Studio's own MCP server gives direct control of whatever place is open. That includes the power to damage it.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Connecting

If no Studio tools are available, Studio is not connected to this session. A cloud session cannot reach it.
Give the user the steps in [references/connection.md](references/connection.md) and continue with work that
does not need Studio.

## First calls in every session

1. `list_roblox_studios`. Every other call needs its `studio_id`. If several are open, confirm which place by
   name. Ids can change after a place closes, so list again then.
2. `get_studio_state`: editing or playing?
3. `search_game_tree` at the top level, to see what kind of project it is.
4. The first time on a PC, run `tools/studio/verify-environment.luau` through `execute_luau` in `Edit`. All
   values should be true.

If the place is one players use, say so before changing it. Prefer a separate development experience.

## Which copy is the real one?

| Setup | Scripts | Everything else |
| --- | --- | --- |
| Rojo connected | Edit files. Changes made in Studio are overwritten | Edit in Studio |
| Script Sync on | Edit files | Edit in Studio |
| Neither | `multi_edit` in Studio | Edit in Studio |

## Building

- Do repetitive construction with one `execute_luau` script in `Edit`, not dozens of calls. Create, set
  properties, and set `Parent` last.
- Keep the script that built something in `tools/build/`, so that it can be changed and run again. Have it
  replace its own folder by name and touch nothing else.
- Wrap a batch in one undo step:

```luau
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local recording = ChangeHistoryService:TryBeginRecording("Build dock")
local folder = Instance.new("Folder")
folder.Name = "Dock"
-- ...build into folder...
folder.Parent = workspace
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
return #folder:GetDescendants()
```

- Read back what you made (`inspect_instance`) and look at it (`screen_capture`). A call that returned
  without error is not proof.
- `generate_mesh`, `generate_material` and `generate_procedural_model` are good for drafts and background
  pieces. Wait with `wait_job_finished`, then check triangles and style against the art direction.
- Before inserting from the Creator Store, follow the quarantine steps in `roblox-security-engineer`.

## Playing

1. Set up the device simulator before starting. Its settings fail during play.
2. `start_stop_play`, then wait until `get_studio_state` says it is running.
3. Act as a player: `character_navigation`, `user_keyboard_input`, `user_mouse_input`. Changing values with
   `execute_luau` is fine for reaching a situation quickly, but the behaviour under test must be triggered
   through real input at least once.
4. `get_console_output`. Read everything, not only the last lines. Warnings count.
5. `screen_capture` at the moments that matter. Request video only for motion that stills cannot show.
6. Stop, and confirm that Studio is editing again before changing anything. Changes made during play are
   thrown away.

`execute_luau` takes a data model: `Edit` when stopped; `Server` or `Client` while playing. Attributes set on
the server appear on the client; the opposite is not true. Return a value to see it, and use JSON for tables.

For several players, use `tools/studio/multiplayer-test.luau`. Warn the user first: the test windows take
keyboard focus.

## Things that go wrong

| What you see | Why, and what to do |
| --- | --- |
| Screenshots time out | Several at once. Take one at a time |
| Clicks land in the wrong place with a simulated device | The mapping is off. Test taps at the normal window size, layout in the simulator |
| `TextChatService.ChatVersion` will not change | Scripts cannot set it. Set it in the Rojo project file, or ask the user |
| A place built by Rojo opens with `Soft` lighting or the old chat | Studio converts what the file leaves out. Copy the `Lighting` and `TextChatService` parts of the template's `starter-place.project.json` |
| Closing a place asks to save, though you changed nothing | Studio converted something on opening. For a local build file, `save_place`, then close |
| Upload is refused | The folder is not approved in Studio's MCP permissions. Ask the user to approve it |
| `save_place` worked but players see nothing | Saving is not publishing |
| Data store calls fail in Studio | "Enable Studio Access to API Services" is off. Good: leave it off in the live game |
| Everything fails after a restart | Studio or the client lost the connection. Restart both, and list the studios again |
| `StreamingEnabled` will not change from a script | It can only be set in the Properties window. Give the user the exact clicks |

## Ask first

Publishing. `open_cloud_invoke` calls that change a live experience, products or data. Closing a place with
unsaved work. Deleting anything you did not create in this session. Replacing terrain. Turning on API access
or HTTP requests.

Before a large change, ask the user to save a copy (File, Save to File As), or save the place yourself and
note the time so they can restore that version.
