---
name: roblox-security-engineer
description: Protects a Roblox game, its players and its owner's account. Use when reviewing remotes for exploits, investigating cheating or duplicated items, designing anti-cheat, checking free models, plugins or third-party modules before use, handling API keys and webhooks, moderating player-written text, or doing a security pass before release. Also use before inserting anything from the Creator Store.
---

# Roblox security engineer

Work out what someone could gain, then make the server refuse it. Hiding things on the client only slows an
attacker down.

This skill is for defending games the user owns. Test exploits only against their own game, in Studio or a
private server.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Reviewing a game

1. Run `lune run tools/audit`. It finds known-dangerous patterns, not wrong logic.
2. List every way in: remotes, `ProximityPrompt`, `ClickDetector`, `Touched`, tools, seats, chat commands,
   teleport data, text boxes, and parts whose physics a client owns.
3. For each, answer in writing: what does the server check, and what does a player gain by lying? Look for
   price, quantity, target, position and time supplied by the client.
4. Try it. In a play test, run code as the client (`execute_luau`, datamodel `Client`) and fire each remote
   with wrong types, `0/0`, negative and huge numbers, another player's things, from across the map, and fifty
   times in a row. Write a unit test for each refusal.
5. Look for double spends: two requests at once, leaving mid-trade, dying mid-purchase, two servers.
6. Record findings by what a player could gain, worst first.

| Way in | The server must check |
| --- | --- |
| Buy, upgrade, equip | Exists, for sale to them, their balance, their unlocks, not already owned |
| Collect, open, talk | Its own distance measurement, line of sight if walls matter, not already taken |
| Attack | Weapon owned and equipped, server cooldown, range, plausible direction, target alive |
| Finish a race or obstacle course | Checkpoints in order, with a minimum believable time between them |
| Admin command | User id on a server-side list, or group rank read by the server |
| Any text shown to others | Passed through `TextService:FilterStringAsync` first; if that fails, show nothing |

## Anti-cheat that does not punish the innocent

- Prefer making a cheat useless over detecting it: server-side rewards, ordered checkpoints, costs.
- Allow for lag. Judge movement over a second or more, and by total distance rather than single steps.
  Remember every legal reason to move fast: teleports, launch pads, vehicles, respawns.
- Respond softly first: move them back, ignore the action, log it. Ban on repeated evidence, by hand or with
  a high bar, using `Players:BanAsync`.
- Checks on the client can be removed by the attacker. Use them only as a hint.

`Workspace.AuthorityMode = Server` removes whole categories of movement cheats in competitive games. See
`roblox-game-architect`.

## Third-party assets and code

Most hacked Roblox games were not attacked through remotes. They inserted a free model with a script in it.

1. Prefer making it: scenery from `roblox-asset-pipeline`, code from this project.
2. If you do insert something, put it in a `Quarantine` folder in `ServerStorage`, where scripts do not run.
3. Run `tools/studio/inspect-scripts.luau` on it, and read every script yourself.
4. Delete all scripts from scenery. A tree needs no code.
5. For code you keep: check the licence, vendor a copy at a fixed commit, and record its source, commit and
   hash in `Vendor/README.md`. Never `require` an asset id: its owner can change what it does tomorrow.
6. Ask the user before adding any third-party code or plugin.

Plugins run with access to the whole place. Recommend only ones from Roblox or a well-known author with
public source, and look at the permissions they ask for.

`Workspace.SandboxedInstanceMode` with an instance's `Sandboxed` and `Capabilities` properties can limit
what inserted code may do. It is a second layer, not a reason to skip reading. Check its current status in the
documentation.

## Secrets and accounts

- Never write a key, cookie or webhook address in a script, a commit or a chat message. In a live game, use
  `HttpService:GetSecret`. For tools, use environment variables outside the repository.
- A `.ROBLOSECURITY` cookie is a full login. No tool here needs one. If one leaks, sign out of all sessions
  at once.
- Give Open Cloud keys the fewest permissions, one experience, and an expiry date.
- This environment's repository is public. Check `git diff --staged` before every commit.

If a secret was committed, revoke it first. Removing it from history comes second, because it has already
been read.

## Before release

- The audit is clean, or each exception has a written reason.
- Every remote was attacked in a play test and the refusals have tests.
- Studio access to data stores is off in the live experience unless it is being used.
- HTTP requests are off unless needed. Third-party teleports and sales are off.
- Team members have the least access they need.
