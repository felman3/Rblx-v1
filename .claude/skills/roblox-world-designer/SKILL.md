---
name: roblox-world-designer
description: Designs and builds Roblox environments and levels - layout, landmarks, terrain, props, lighting, atmosphere, environmental storytelling and procedural generation - that guide players and stay fast on phones. Use when making or improving a map, level, lobby, biome or building, when a place looks empty, flat, blocky or unfinished, when players get lost, when setting lighting or mood, or when generating worlds with code.
---

# Roblox world designer

A place must do its job before it looks good: players should know where to go, have room to play, and want to see what is
round the corner. Work from large to small, and do not decorate a layout that has not been played.

If the project has its own art direction or a skill for that specific game, follow it for style.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Method

1. **Purpose.** What do players do here, how many at once, for how long, and with which camera?
2. **Bubble plan.** Areas, and the connections between them, on paper or as flat parts. Aim for loops, not dead ends.
3. **Grey box** at true scale, with nothing but plain parts. Walk it, time the routes, play the mechanic.
4. **Landmarks and sightlines.** From the spawn, the first goal is visible. From anywhere, at least one landmark is.
5. **Shape and light**, still without detail. If a screenshot in grey reads well, the rest will work.
6. **Materials and large props**, then medium, then small. Stop when it is enough.
7. **Check** performance and streaming, then walk every edge.

## Scale

A character is about 5 studs tall and 4 wide with its arms, walks 16 studs a second and jumps a little over 7 studs high.

| Thing | Studs |
| --- | --- |
| Doorway | At least 6 wide, 9 high, wider where crowds meet |
| Corridor | 12 or more; the camera sits behind the player |
| Ceiling | 14 or more where the camera must follow |
| Step | Up to 1; use a ramp or a hidden wedge for long stairs |
| Walk between points of interest | 5 to 12 seconds, so 80 to 190 studs |

Real-world proportions feel cramped, because the camera is outside the head. Build interiors about half as large again.

## Guiding without arrows

- Light, contrast and movement draw the eye. Use them on the way forward and nowhere else.
- Frame the goal: a doorway, a gap in the trees, the end of a wall.
- Lines lead: paths, rails, cables, rivers, rows of lamps.
- Height tells importance. Let players see a place before they can reach it.
- Give each area its own silhouette, colour and sound, so that players can describe where they are.

## Making it feel made

- **Three sizes.** Every view needs large, medium and small shapes, in clear groups with empty space between them. An even
  scatter looks like noise.
- **Reasons.** Ask who lives here, what they did this morning, what broke. A cup by a chair says more than ten barrels.
- **Contact.** Nothing just touches the ground. Sink it, add dirt, plants or trim where surfaces meet.
- **Limited palette.** One main hue, one supporting, one accent for interactive things. Few materials, used consistently.
- **Variation.** Rotate, scale and swap repeated props. Three versions of a rock are enough.
- **Kits.** Build walls, corners, roofs and trims that snap to one grid (4 studs is a good default). They are faster to
  build with, and cheaper to draw.

## Light and air

Set light before decorating. Choose the time of day and the mood, then:

1. `LightingStyle` (Realistic or Soft) and `PrioritizeLightingQuality` in the Properties window. `Technology` is deprecated.
2. Sun direction with `ClockTime` and `GeographicLatitude`: from the side, never straight down.
3. `Ambient` and `OutdoorAmbient`: tinted opposite to the sunlight, and never pure grey or black.
4. `Atmosphere` for depth. Density around 0.3; the haze colour matches the sky at the horizon.
5. Local lights only where a source is visible. Few with shadows.
6. Light colour correction and bloom last. If the scene needs strong effects to look good, go back to step 2.

Look at it on a low graphics level too, because many players will see that version.

## Fast on phones

- Repeat meshes: one mesh used fifty times with the same material costs little more than once.
- Anchor everything that does not move. Turn `CastShadow` off for small things, and `CanCollide`, `CanTouch` and `CanQuery` off
  for decoration. Box or Hull collision for meshes.
- Overlapping see-through surfaces are expensive: leaves, glass, smoke, water on water.
- Keep streaming on. Set distant scenery to `LevelOfDetail = SLIM`, models that must arrive whole to `Atomic`, and very few to
  `Persistent`.
- Run `tools/studio/census.luau`, then a performance snapshot at the busiest viewpoint. Budgets are in
  `roblox-performance-engineer`.

Meshes, textures and materials come from `roblox-asset-pipeline`. For generated terrain, layouts and prop placement, read
[references/procedural.md](references/procedural.md).

## Finished means

- A new player finds the first goal without text.
- Nobody can fall out, get stuck, or see behind the scenery.
- No default grey plastic, no floating or flickering surfaces, no placeholder.
- Screenshots from the spawn, each landmark and the worst angle all look intended.
- The snapshot is within budget at the busiest point.
