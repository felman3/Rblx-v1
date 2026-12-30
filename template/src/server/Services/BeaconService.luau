--!strict
--[[
	Connects the beacon's rules to the world: checks that the player is really
	standing there, publishes the state as attributes, pays rewards.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BeaconLogic = require(ReplicatedStorage.Shared.Logic.BeaconLogic)
local Config = require(ReplicatedStorage.Shared.Config)
local PlayerData = require("../Data/PlayerData")
local ServerNet = require("../Net/ServerNet")

export type BeaconService = {
	feed: (self: BeaconService, player: Player) -> BeaconLogic.FeedResult?,
	step: (self: BeaconService, seconds: number) -> (),
	forget: (self: BeaconService, player: Player) -> (),
	start: (self: BeaconService) -> (),
}

export type Options = {
	beacon: Model,
	net: ServerNet.ServerNet,
	playerData: PlayerData.PlayerData,
	rules: typeof(Config.Beacon)?,
	clock: (() -> number)?,
}

local BeaconService = {}

local STEP_SECONDS = 0.5

local function distanceTo(player: Player, position: Vector3): number
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root == nil or not root:IsA("BasePart") then
		return math.huge
	end
	return (root.Position - position).Magnitude
end

function BeaconService.new(options: Options): BeaconService
	local rules = options.rules or Config.Beacon
	local clock = options.clock or os.clock
	local beacon = options.beacon
	local net = options.net
	local playerData = options.playerData
	local state = BeaconLogic.create(rules)

	-- Attributes replicate by themselves, including to players who join late.
	local function publish()
		beacon:SetAttribute("Level", state.level)
		beacon:SetAttribute("Energy", math.floor(state.energy))
		beacon:SetAttribute("Goal", state.goal)
	end

	local function payRewards(rewards: { [number]: number })
		for userId, embers in rewards do
			local player = Players:GetPlayerByUserId(userId)
			if player ~= nil then
				local paid = playerData:transact(player, function(data)
					data.embers += embers
					data.beaconsLit += 1
				end)
				if paid then
					net:send(player, "Notice", "BeaconLit", { embers = embers })
				end
			end
		end
	end

	local self = {}

	function self:feed(player: Player): BeaconLogic.FeedResult?
		if playerData:read(player) == nil then
			return nil
		end
		if distanceTo(player, beacon:GetPivot().Position) > rules.reach then
			net:send(player, "Notice", "TooFar")
			return nil
		end

		local result = BeaconLogic.feed(state, rules, player.UserId, clock())
		if result.accepted then
			publish()
			net:send(player, "Notice", "Sparked", { gained = result.gained, chorus = result.chorus })
			if result.rewards ~= nil then
				payRewards(result.rewards)
			end
		end
		return result
	end

	function self:step(seconds: number)
		BeaconLogic.decay(state, rules, seconds)
		publish()
	end

	function self:forget(player: Player)
		BeaconLogic.forget(state, player.UserId)
	end

	function self:start()
		publish()
		net:on("FeedBeacon", function(player)
			self:feed(player)
		end)
		task.spawn(function()
			while true do
				self:step(task.wait(STEP_SECONDS))
			end
		end)
	end

	return self :: any
end

return table.freeze(BeaconService)
