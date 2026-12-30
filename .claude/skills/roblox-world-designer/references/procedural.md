# Procedural worlds

Generate when you need variety, scale or replay value. Generation multiplies a good kit; it does not replace one. For a single
map that everyone sees, use generation as a tool in Studio, then fix the result by hand and save it.

## Rules

- **One seed.** Every random choice comes from `Random.new(seed)`. The same seed gives the same world, which makes bugs repeatable.
- **Plan, check, build.** First compute a plan as plain data. Check it: is every room reachable, does the exit exist, is the
  distance right? Then create instances. The first two steps are pure functions with tests.
- **A limit on tries.** If no valid plan appears after a set number of attempts, use a hand-made one. Never loop forever on a
  live server.
- **Spread the work.** Create instances over several frames, and wait when a frame's share is used up.
- **The server decides** anything players can touch. Clients may generate pure decoration from the same seed.

```luau
--!strict
-- Points with a minimum distance: natural looking, never overlapping.
type Point = { x: number, z: number }

local function scatter(seed: number, size: number, spacing: number, tries: number): { Point }
	local random = Random.new(seed)
	local points: { Point } = {}
	for _ = 1, tries do
		local candidate = { x = random:NextNumber(0, size), z = random:NextNumber(0, size) }
		local clear = true
		for _, point in points do
			local dx, dz = point.x - candidate.x, point.z - candidate.z
			if dx * dx + dz * dz < spacing * spacing then
				clear = false
				break
			end
		end
		if clear then
			table.insert(points, candidate)
		end
	end
	return points
end

return scatter
```

For more than about a thousand points, look up neighbours in a grid instead of comparing with every point.

## Techniques

| Need | Technique |
| --- | --- |
| Hills, biomes | `math.noise` in several layers of falling strength. Offset the coordinates by the seed; whole numbers always give 0 |
| Terrain | `Terrain:WriteVoxels` in chunks of the 4-stud grid. Much faster than many `FillBlock` calls |
| Rooms and corridors | Place rooms from a hand-made kit, connect with a spanning tree, then add a few extra links for loops |
| Dungeon with a story | Generate the order first (key before lock), then the space |
| Props on the ground | Scatter, then raycast down, then reject by slope, height and distance to paths |
| Obstacle courses | Chain hand-made pieces with known difficulty, and check each jump against the character's real reach |

## Making it feel designed

- Mix fixed landmarks into generated space, so that players have something to remember.
- Vary density: crowded, then open. Even spacing looks artificial.
- Have a person look at twenty seeds, not one. Keep the bad ones as tests.
