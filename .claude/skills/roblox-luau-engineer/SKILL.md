---
name: roblox-luau-engineer
description: Writes, reviews, debugs and refactors Luau for Roblox to a production standard - strict typing, modules, remotes and server validation, data stores and saving, purchases, error handling, memory-safe connections and tests. Use for any Roblox scripting task, including "fix this script", "why does this error", RemoteEvents, DataStores, ProcessReceipt, OOP or module structure, converting old code, or reviewing someone else's Luau.
---

# Advanced Luau engineer

Write code the next session can change safely: typed, small, tested where it matters, and suspicious of
clients.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Before writing

1. Find the code that already does something similar and follow its style. A project's own conventions
   win over this file.
2. Look up any engine API you are not certain of. The engine changes weekly and memory is unreliable:
   `lune run tools/rbxdocs class ProximityPrompt`, or `search "words"`.
3. Decide which side runs it. If the answer affects currency, items, progress, health or access, the
   server decides.

## Standards

- `--!strict` at the top. Type the exported functions; let locals be inferred. Do not silence an error
  with `any` until you understand it: strict mode finds real mistakes, mostly missing nil checks.
- One module, one job. Return a frozen table of functions, or a `new` function that closes over its
  state. Metatables are fine where the project already uses them.
- Pass in what a module needs, including the clock. That is what lets tests control it.
- Handle the failure of anything that yields: names ending in `Async`, `WaitForChild` with a timeout,
  HTTP. After every yield, assume the player left and the instance is gone.
- `task.wait`, `task.spawn`, `task.delay`, `task.defer`. The older global versions are throttled.
- Every connection, thread and temporary instance has an owner that cleans it up: use `Cleaner`.
  Remove per-player table entries in `PlayerRemoving`.
- Comments explain why, not what.

```luau
--!strict
-- Waiting safely: a limit, and a check afterwards.
local function getRoot(character: Model): BasePart?
	local root = character:WaitForChild("HumanoidRootPart", 5)
	if root == nil or not root:IsA("BasePart") or not character:IsDescendantOf(workspace) then
		return nil
	end
	return root
end

return getRoot
```

## Remotes

All messages go through one contract with argument checks and a rate limit (`ServerNet` in the
template). Then the handler checks the rules of the game:

1. May this player do this now? (alive, in this round, has the item)
2. Is it possible from where they are? (server's own position, distance, line of sight)
3. Is it too soon? (cooldown measured on the server)
4. Can they pay? (server's own balance)

Send intentions, not results: `"buy", itemId`, never `"buy", itemId, price`. More in
[references/networking.md](references/networking.md).

## Saving and purchases

Do not write a new saving system. Use `PlayerData:transact` and `Receipts`, or ProfileStore in other
projects. The failure cases (outage, two servers, crash mid-save, repeated receipts) are easy to miss
and cost players real progress. Read
[references/data-and-purchases.md](references/data-and-purchases.md) before changing anything near them.

## Debugging

1. Reproduce it, and write down the exact steps and the first error in the output. Later errors are
   often consequences.
2. Say which side it happens on. Check both consoles.
3. Form one explanation, and find the cheapest observation that could prove it wrong.
4. Fix the cause. If the fix is a `task.wait` or a retry, ask what you are waiting for and wait for that.
5. Add a test that fails without the fix. Then look for the same mistake elsewhere.

| Symptom | Usual cause |
| --- | --- |
| Works in Studio, not live | Load order: `PlayerAdded` connected after the player joined; client reads something not replicated yet |
| `attempt to index nil` on the client, far from spawn | Streaming: the part is not on this client |
| Nothing happens and no error | Handler connected twice or never; remote fired before the listener existed; script disabled |
| Slowly rising memory | Connections or tables keyed by player that are never cleared |
| Value resets | The client changed its own copy; the server never knew |
| `Infinite yield possible` | Wrong name, or waiting on the client for something only the server has |

## Performance habits

Do not optimise without a measurement; `roblox-performance-engineer` has the method. A few habits are
free: react to events instead of checking every frame, cache what a loop looks up repeatedly, never
create instances in a per-frame callback, and use `--!native` only on heavy number work you have
profiled.

## Finished means

Run `lune run tools/check`: format, lint, types, tests, build and security all pass. New rules have
tests, including the refusals. Then hand over to `roblox-test-engineer` for the play test. Until then the
feature is `built`, not `verified`.
