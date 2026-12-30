--!strict
--[[
	Makes the beacon glow with its energy. Purely cosmetic, so it runs on each
	client: tweening on the server would send every step over the network.
]]

local TweenService = game:GetService("TweenService")

local Theme = require("./Ui/Theme")

local BeaconView = {}

local GLOW = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local DIM_BRIGHTNESS = 0.4
local FULL_BRIGHTNESS = 4

--- `portion` runs from 0 (cold) to 1 (about to light).
function BeaconView.show(beacon: Instance, portion: number)
	-- With streaming on, the core may not be on this client right now.
	local core = beacon:FindFirstChild("Core")
	if core == nil or not core:IsA("BasePart") then
		return
	end
	local color = Theme.color.beaconCold:Lerp(Theme.color.accent, portion)
	TweenService:Create(core, GLOW, { Color = color }):Play()

	local glow = core:FindFirstChild("Glow")
	if glow ~= nil and glow:IsA("PointLight") then
		local brightness = DIM_BRIGHTNESS + (FULL_BRIGHTNESS - DIM_BRIGHTNESS) * portion
		TweenService:Create(glow, GLOW, { Brightness = brightness }):Play()
	end
end

return table.freeze(BeaconView)
