---
name: roblox-performance-engineer
description: Finds and fixes performance problems in Roblox games - low frame rate, stutter, memory growth, lag, long loading, server slowdowns, crashes on phones and heavy network use - by measuring first. Use when a game is slow, laggy or crashes on mobile, when adding many parts, NPCs, effects or players, when profiling, setting budgets, configuring streaming, or before release.
---

# Roblox performance engineer

Measure, find the largest cost, change one thing, measure again. Guessing wastes time and makes code harder to read.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Method

1. **Describe the problem**: which device, where, after how long, with how many players? Frame rate, stutter, memory, delay
   or loading?
2. **Get a baseline** at the worst place, during a play test:
   - `tools/studio/performance-snapshot.luau` in `Client`: draw calls, triangles, frame times, memory, traffic.
   - `tools/studio/census.luau` in `Edit`: what the place contains.
3. **Decide which side is slow.** Lower the graphics level to 1. If it becomes fast, rendering is the problem. If not, look at
   scripts and physics. If only other players' movement is bad, look at the server and network.
4. **Find the cause** with the tools below.
5. **Fix the biggest one.** Measure at the same spot, and record both numbers in `docs/TESTING_REPORT.md`.
6. **Stop** when within budget. Then check that the game still looks and works the same.

| Tool | Open with | Shows |
| --- | --- | --- |
| MicroProfiler | Ctrl+Alt+F6 | What each thread does in each frame |
| Developer Console | F9 | Memory by category, network, script errors, server figures |
| Render statistics | Shift+F2 in Studio | Draw calls and triangles |
| Scene Analysis | Studio | Which objects cost the most |
| Creator Dashboard | Website | Real players: frame rate, memory and crashes by device |

## Budgets

Measured at the busiest place that players really reach, for a low-end phone:

| What | Limit |
| --- | --- |
| Draw calls | Below 1,000; aim for 500 |
| Triangles in view | Below 1,000,000; aim for 500,000 |
| Frame | 16.67 ms for 60 frames a second. Keep your own scripts under 3 ms |
| Client memory | Level after 15 minutes. Test on a real phone with 3 to 4 GB |
| Server heartbeat | 60 a second with a full server |
| Server memory | Below half of 6.25 GB plus 100 MB per player |
| Traffic to each player | Tens of KB a second in normal play |

A PC in Studio is far faster than a phone. Trust counts more than times, and call phone performance UNVERIFIED until a real
phone has run it.

## Usual causes, by symptom

**Low frame rate everywhere**
- Many different meshes and materials. Share one mesh and one material; identical ones are drawn together.
- Layers of transparency: leaves, smoke, glass, big particles.
- Shadows: turn `CastShadow` off for small props and most lights.
- Work in `RenderStepped` or `Heartbeat` that could react to an event.

**Stutter**
- Creating or destroying many instances in one frame. Spread them out, or reuse them from a pool.
- Changing the size, colour or hierarchy of a character or a large model often.
- Large tables created every frame, which must be cleaned up.
- A remote that carries far too much at once.

**Memory grows**
- Connections to things that live on, tables keyed by player, tracks and sounds loaded each time.
- Compare two LuaHeap snapshots in the Developer Console, ten minutes apart, and look at what grew.
- Turn on `Workspace.PlayerCharacterDestroyBehavior`.
- Textures: 1024 pixels cost four times as much as 512. Use 512 or less except for large surfaces close to the player.

**Server slow, or players jump about**
- Too many unanchored parts. Anchor what does not need to move, and let still things sleep.
- `Touched` on many parts, precise collision on meshes, NPCs all thinking every frame.
- Animations and tweens run on the server. Move them to clients.

**Slow to load**
- `StreamingEnabled` off. It is the most effective single change for a large place, but client code must stop assuming that
  distant parts exist, so test it as a feature.
- Preloading everything. Preload only what the first screen needs.

## Streaming

Recommended: `StreamingEnabled` on, `StreamingMinRadius` 64, `StreamingTargetRadius` 1024, `StreamOutBehavior` opportunistic,
`ModelStreamingBehavior` improved, `StreamingIntegrityMode` pause outside loaded area. Set them in the Properties window.

In client code: use `WaitForChild` with a time limit or `CollectionService` signals instead of direct paths, and be ready for any
part to disappear. Set `LevelOfDetail` to `SLIM` for scenery that should be visible far away. Use `Atomic` for models that only make
sense whole. Before a teleport, call `Player:RequestStreamAroundAsync`.

## Scripts

- `--!native` and `buffer` for heavy number work that the profiler points to. They do nothing for code that waits on the engine.
- Update far things less often: NPCs near a player ten times a second, distant ones once.
- Use spatial queries (`GetPartBoundsInRadius` with a filter) or a grid instead of comparing everything with everything.
- Label your own work with `debug.profilebegin("name")` and `debug.profileend()` to find it in the MicroProfiler.

## Do not

- Remove visual quality before finding out whether rendering is the problem.
- Change effects from a script by quality level. The engine scales by itself, and your changes confuse it.
- Accept a fix without measuring it. If the number did not move, take the change out.
