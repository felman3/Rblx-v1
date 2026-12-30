---
name: roblox-game-architect
description: Designs the structure of a Roblox game before code is written - which systems exist, what runs on the server and what on the client, how state replicates, how data is saved, how places and servers divide, and how modules depend on each other. Use when starting a game, adding a system that touches several others, planning multiplayer, matchmaking, lobbies, rounds or cross-server features, choosing frameworks or Rojo setup, or when a codebase has become hard to change.
---

# Roblox game architect

Produce a design another session could build from, written in `docs/TECHNICAL_ARCHITECTURE.md`.
Decide the few things that are expensive to change later, and leave the rest open.

Expensive to change: who has authority over what, the saved data's shape, how the world is split into
places, streaming on or off, and the network contract. Cheap: folder names, class patterns.

## Method

1. **Read the design** (`docs/GAME_DESIGN.md`) and the existing code. List the nouns that hold state
   and the verbs that change it.
2. **Give every piece of state one owner.** For each: who may change it, who needs to see it, how it
   gets there, whether it is saved. If two systems write the same state, the design is wrong.
3. **Choose authority** per action, using the table below.
4. **Draw the dependencies.** Shared logic knows nothing about services; services may know each
   other in one direction only. Break a loop with an event or by moving the shared part down.
5. **Plan for failure**: data store outage, player leaves mid-action, player joins mid-round, server
   shuts down, two servers, an exploiter calling every remote.
6. **Write it down** with the reason for each decision and when to revisit it.

## Authority

| Kind of action | Model | Why |
| --- | --- | --- |
| Currency, inventory, rewards, purchases, progression | Server decides, client asks | Anything the client decides will be forged |
| Interactions (pick up, open, feed) | Server checks distance, line of sight, cooldown | Prompts and touches can be fired from any distance |
| Movement in a casual game | Client owns its character; server checks for the impossible | Feels instant, and cheating has little value |
| Movement and hits in competitive play | `Workspace.AuthorityMode = Server` with prediction | Built for this; costs more design effort. Check its current status in the docs first |
| Physics toys | Automatic network ownership | Smooth for whoever is near |
| Physics that decides a result | Server owns it, or server validates the result | The owner of a part controls its position |
| Effects, camera, interface, ambient motion | Client only | Saves bandwidth, runs at full frame rate |

## Structure

The template's shape suits most games, and existing projects should keep their own.

```text
src/shared/Logic      pure rules, no engine calls, unit tested
src/shared/Net        the contract: every message, its arguments, its rate limit
src/shared/Config     numbers to tune
src/server/Services   connect rules to the world; one per system
src/server/Data       the only code that touches saved data
src/client/Ui         draws what it is told, reports presses
src/client            input, effects, views of replicated state
```

- Entry points (`Main`) build the systems and connect them. Passing dependencies in, instead of
  requiring them everywhere, is what makes services testable outside Studio.
- Put a rule in `Logic` when you would want to know that it is right. Leave wiring in services.
- Avoid general frameworks. Knit is archived; plain modules with a small `Main` do the same job.
  Libraries worth their weight: ProfileStore for saving; Zap or Blink only when remote traffic is a
  measured problem; React-lua, Fusion or Vide only for interfaces with lots of changing state.

## How state reaches players

Pick the first that fits:

1. **Attributes** on an instance everyone can already see: simple values, handles late joiners.
2. **Attributes on the Player**: per-player values that are fine for all to see.
3. **A remote event to one player**: private or one-off information. Send a full snapshot when they
   load, then changes.
4. **Unreliable remote events**: frequent, disposable updates under 1,000 bytes.

Never use a server tween or a per-frame remote to every player.

## Rojo or not

| Project | Use |
| --- | --- |
| New game, more than a few scripts | Rojo, partially managed: Git owns code, the place owns the world, art and interface instances |
| Small or existing game built in Studio | Studio's Script Sync (File, Beta Features), or edit through the Studio connection |
| Existing Rojo game | Its own layout. Do not migrate it as a side effect |

Never run Rojo and Script Sync over the same scripts: each overwrites the other.

Keep the development game and the live game as separate experiences. Data stores belong to the
experience and are shared by all its places and by Studio, so a test place inside the live
experience can damage real saves.

## Before calling the design finished

- Every saved field has an owner, a default and a migration path.
- Every remote is in the contract with a limit, and says what the server checks.
- You can say what a player sees when they join in the middle of anything.
- You can say what happens to each in-progress action when its player leaves.
- Streaming is on, and nothing on the client assumes a distant part exists.
- The list of places, and why each one has to be separate, fits in a few lines.

For lobbies, rounds, matchmaking, teleports and cross-server state, read
[references/multiplayer-patterns.md](references/multiplayer-patterns.md).
