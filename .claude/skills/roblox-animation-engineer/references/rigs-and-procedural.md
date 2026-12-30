# Rigs, IK and procedural motion

## Joints

R15 characters are joined by `AnimationConstraint`. Older and custom rigs may still use `Motor6D`. Code that supports both
should look for either class and write to `Transform`, which both have. Never animate `C0`, `C1` or the attachments: that forces
the engine to rebuild the rig.

## Procedural offsets

Each frame, the `Animator` writes the pose, then your callback adjusts it, then physics moves the parts. That is why the callback
must be `RunService:BindToSimulation`: in `RenderStepped` or `Heartbeat` the change is overwritten or late.

```luau
--!strict
-- Turns the head towards a yaw angle that the server stores on the character.
local RunService = game:GetService("RunService")

local function followLookAngle(character: Model): RBXScriptConnection?
	local animator = character:FindFirstChildWhichIsA("Animator", true)
	local neck = character:FindFirstChild("Neck", true)
	if animator == nil or neck == nil or not neck:IsA("AnimationConstraint") then
		return nil
	end

	local current = 0
	return RunService:BindToSimulation(function(deltaTime: number)
		-- On skipped frames Transform still holds the last result, and offsets would pile up.
		if animator.EvaluationThrottled then
			return
		end
		local wanted = character:GetAttribute("LookYaw")
		local target = if type(wanted) == "number" then math.clamp(wanted, -1.2, 1.2) else 0
		current += (target - current) * (1 - math.exp(-12 * deltaTime))
		neck.Transform = CFrame.Angles(0, current, 0) * neck.Transform
	end)
end

return followLookAngle
```

- Multiply onto the pose; do not replace it.
- `Transform` does not replicate. Send the small input behind it (an angle), let the server check it and store it as an attribute,
  and let each client build the pose.
- Smooth with `1 - math.exp(-rate * deltaTime)`, which behaves the same at 30 and 120 frames a second.
- Do not add offsets to joints that an `IKControl` drives.

## Inverse kinematics

An `IKControl` goes under the `Humanoid` or `AnimationController`. Set `ChainRoot` (upper arm), `EndEffector` (hand), `Target` (an
attachment or part) and `Type`. Add a `Pole` so that elbows and knees bend the right way. Fade `Weight` in and out instead of
toggling `Enabled`.

Good uses: hands on a wheel or a two-handed tool, feet on uneven ground, heads following something. Run them for nearby characters
only.

## Custom characters

1. Model in a T-pose or A-pose, facing the right way, with scale applied (`roblox-asset-pipeline`).
2. At most four bone influences per vertex. The root bone sits at the origin and moves no vertices.
3. Import with the 3D Importer. For a humanoid shape choose the **Custom** rig type, then use Adaptive Animation to map its joints.
   After that it can play any R15 animation.
4. Creatures without a human shape need an `AnimationController` with an `Animator` inside it.
5. Test the extremes first: arms up, deep crouch, full twist. Fix weights before making animations.

Animating a few joints well beats a complicated rig. Most Roblox characters are seen from ten studs away.

## Ragdolls

Set `IsKinematic = false` on the joints so that they follow physics, with `BallSocketConstraint` limits so that they do not fold the
wrong way. Raise `MaxTorque` for a stunned character that still tries to stand. The simulation belongs to whoever owns the parts, so set
network ownership deliberately, and put the character back with one tested function.
