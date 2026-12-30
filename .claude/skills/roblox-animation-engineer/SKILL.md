---
name: roblox-animation-engineer
description: Builds Roblox character movement and animation - playing and blending animations, rigs, custom characters, IK, procedural motion, animation graphs, tools and combat timing, NPC movement, ragdolls and game feel. Use when a character moves stiffly, slides, snaps, floats or plays the wrong animation, when adding an attack, emote, vehicle pose or creature, when rigging a model, or when movement needs to feel better.
---

# Roblox animation engineer

Motion must read clearly, respond at once, and look the same to everyone. Get the timing right with rough poses
before polishing anything.

If the project has its own character style guide, follow it for appearance and personality.

## Choosing the technique

| Need | Use |
| --- | --- |
| Walk, run, jump on a normal character | Roblox's default animations, or replace their ids |
| One-off action: swing, wave, open | An animation clip, played through `Animator` |
| Movement that blends by speed or direction | An animation graph, driven with `AnimationTrack:SetParameter` |
| A hand or foot that must reach a point; looking at something | `IKControl` |
| Lean, recoil, breathing, aim: depends on live values | A procedural offset on `AnimationConstraint.Transform` |
| Knock-down, limp bodies | Physics: `AnimationConstraint.IsKinematic = false` with joint limits |
| Doors, lifts, props | `TweenService` on the client, driven by a replicated state |
| Entirely different movement: gliding, wall running | A server-aware controller. Roblox's Character Controller Library is in beta; check its status first |

## Playing animations

```luau
--!strict
-- One owner for a character's action animations: loads each once, and never stacks tracks.
local ActionAnimator = {}

function ActionAnimator.new(animator: Animator, ids: { [string]: string })
	local tracks: { [string]: AnimationTrack } = {}
	for name, id in ids do
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local track = animator:LoadAnimation(animation)
		track.Priority = Enum.AnimationPriority.Action
		track.Looped = false
		tracks[name] = track
	end

	local self = {}

	function self.play(name: string, speed: number?): AnimationTrack?
		local track = tracks[name]
		if track == nil then
			warn(`No animation called {name}`)
			return nil
		end
		for other, otherTrack in tracks do
			if other ~= name and otherTrack.IsPlaying then
				otherTrack:Stop(0.1)
			end
		end
		track:Play(0.08, 1, speed or 1)
		return track
	end

	function self.destroy()
		for _, track in tracks do
			track:Stop(0)
			track:Destroy()
		end
		table.clear(tracks)
	end

	return self
end

return ActionAnimator
```

- Load through `Animator`, once per character. Loading on every use leaks tracks until none will play.
- Play the player's own animations from their client: they replicate to everyone. Play NPC animations on each client
  too, from a replicated state, so that the server does not pay for them.
- `Priority`: `Idle` < `Movement` < `Action` to `Action4`. If an action is invisible, its priority is too low.
- Time effects with markers (`GetMarkerReachedSignal`), not `task.wait`. They stay right when the speed changes.
- Animations only play in games owned by the same user or group that owns the animation. If one works in Studio for you
  and not in the live game, check ownership first.

## Making it feel good

- **Respond now.** Start the motion on the same frame as the press. Put the wind-up in the first 2 to 4 frames.
- **Anticipation, action, recovery.** Give most of the time to the ends and very little to the action itself. An even
  speed looks robotic.
- **Overlap.** Hips lead, then chest, arms, hands. Nothing starts and stops at the same moment.
- **Weight.** Heavy things take time to start and stop, and lower the body on contact.
- **Impact.** Hold the pose for 0.04 to 0.08 seconds, then follow with a small camera kick and a sound. Do this for
  important hits only.
- **Cancel.** Let players move or dodge out of the recovery. Being stuck in an animation feels like lag.
- Fade 0.1 to 0.2 seconds between movements, and under 0.1 into actions.

Match the feet to the ground: play the walk at `speed / speed the clip was made for`.

## Fair combat

The animation is a picture; the server decides. The client plays the swing at once and sends "swing". The server checks
the weapon, cooldown and distance, and applies the hit at the time the marker would be reached. Show the damage only after
the server confirms it. See `roblox-security-engineer`.

## NPCs

Move them on the server at a low rate, and animate them on the clients. Turn off the `Humanoid` states they do not need. For
crowds, drop `Humanoid` and use an `AnimationController`. `PathfindingService` finds the route once; recompute it when
blocked, not every frame.

For joints, procedural offsets, IK, custom rigs and ragdolls, read
[references/rigs-and-procedural.md](references/rigs-and-procedural.md).

## Finished means

- Tried while walking, jumping, turning, falling and dying, and interrupted by every other action.
- Seen from a second player's screen, with simulated lag.
- Feet do not slide, hands do not pass through what they hold, and nothing snaps.
- Works on R15 bodies of different heights and widths.
- `Animator:GetPlayingAnimationTracks()` does not grow after a hundred uses.
