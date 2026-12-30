---
name: roblox-audio-designer
description: Designs and builds sound for Roblox games - sound effects, music, ambience, footsteps, interface sounds, 3D audio and mixing - using the current audio objects and original or licensed sounds. Use when a game feels lifeless or silent, when adding feedback to an action, making or choosing sounds or music, setting up spatial audio or volume settings, or when sounds overlap, clip, repeat annoyingly or cut out.
---

# Roblox audio designer

Sound tells players what happened before they see it, and does more for the feel of a game than most visual effects. Many
people play muted, so nothing may depend on it alone.

No `tools` folder in the project? The tools come with these skills: go up from this skill's base directory to the
first folder that holds both `template` and `tools`, and run them from there by full path, in the project's folder.

## Method

1. **List the moments** that need sound: actions, results, warnings, places, rewards. Mark each as common, sometimes or rare.
2. **Choose one sound world.** Which materials would you hear here? Wood, brass, water? Keep to three or four.
3. **Get the sounds** (below), and name them by use: `Pickup`, not `Coin_04`.
4. **Place them** in the graph, with volume, distance and variation.
5. **Listen in play**, with everything happening at once, on phone speakers and on headphones.

You cannot hear. Check length, peak and format with tools, then ask the user to listen, and record the result as UNVERIFIED until
someone has.

## Where sounds come from

1. **Made here.** `tools/audio/sfx.py` creates original effects without licences: clicks, coins, impacts, whooshes and more. Use
   `--seed` and `--pitch` for variations.
2. **The Creator Store**, which has over 100,000 licensed tracks and effects. Search it in Studio's Toolbox.
3. **The user's own recordings.** Ask where they come from.

Never upload music from films, games or streaming services: it can lead to a strike on the account.

Files: mp3, ogg, wav or flac, under 20 MB and 7 minutes, up to 48 kHz. Effects should be mono, trimmed to start at once. Uploading is
permanent and has a monthly limit (100, or 2,000 for ID-verified accounts), so agree on the list with the user first.

## The audio graph

Use the audio objects. `Sound` and `SoundGroup` still work, but are discouraged for new work. A `Wire` connects a source to a target.

```luau
--!strict
-- A sound at a place in the world. It cleans itself up when it has finished.
local function wire(source: Instance, target: Instance)
	local link = Instance.new("Wire")
	link.SourceInstance = source
	link.TargetInstance = target
	link.Parent = target
end

local function playAt(part: BasePart, asset: string, volume: number)
	local holder = Instance.new("Attachment")

	local player = Instance.new("AudioPlayer")
	player.Asset = asset
	player.Volume = volume
	player.PlaybackSpeed = 0.94 + math.random() * 0.12 -- repeated sounds should not be identical
	player.Parent = holder

	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [12] = 0.7, [60] = 0 })
	emitter.Parent = holder
	wire(player, emitter)

	holder.Parent = part
	player.Ended:Once(function()
		holder:Destroy()
	end)
	player:Play()
end

return playAt
```

- **In the world**: `AudioPlayer` → `AudioEmitter`, heard by the `AudioListener` that `SoundService.DefaultListenerLocation` creates.
- **Interface and music**: `AudioPlayer` → `AudioFader` → `AudioDeviceOutput`, with no position.
- Give music, effects and ambience an `AudioFader` each. That is where volume settings and fades belong.
- Play sounds on the client. The server replicates the event, not the sound.
- With streaming on, a sound attached to a part stops when that part is unloaded. Keep ambience in `SoundService`.

## Mixing

- Order of importance: warnings, the player's own actions, other players, ambience, music. Lower the music by a third to a half
  during important moments.
- Peak at about -3 dB in the file, and set the balance in the game. If everything must be louder, something else is too loud.
- Limit copies: at most three or four of the same sound at once, and none within 0.05 seconds of the last.
- Vary common sounds: 3 to 5 versions, and ±6% speed. Footsteps depend on `Humanoid.FloorMaterial`.
- The more often it plays, the shorter and softer it must be. A coin sound heard a thousand times should last 0.1 seconds.
- Low bass disappears on phones. Give impacts some midrange.

## Music and ambience

Music carries the mood and should be able to loop for twenty minutes without annoying anyone. Quiet stretches help. Change with place or
tension by fading two layers rather than cutting. Ambience is a quiet loop, plus single sounds at random moments (a creak, a gull) placed
around the player.

## Finished means

- Every important action and result is heard within a frame of being seen.
- Nothing essential is conveyed by sound alone.
- Volume settings for music and effects exist and are saved.
- Fifty quick repeats do not clip, pile up or leave instances behind.
- The source and licence of every sound is written in the project.
