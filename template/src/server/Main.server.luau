--!strict
--[[
	Server entry point: builds each system, connects them, then lets players in.
	Keep game rules out of this file.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local BeaconService = require("./Services/BeaconService")
local PlayerData = require("./Data/PlayerData")
local Receipts = require("./Monetization/Receipts")
local ServerNet = require("./Net/ServerNet")

local net = ServerNet.new()
local playerData = PlayerData.new()

playerData:onChanged(function(player, data)
	player:SetAttribute("Embers", data.embers)
end)

local beacon = Workspace:WaitForChild("Beacon") :: Model
local beaconService = BeaconService.new({ beacon = beacon, net = net, playerData = playerData })
beaconService:start()

-- Only one script in the game may set this.
MarketplaceService.ProcessReceipt = Receipts.new(playerData) :: any

local function onPlayerAdded(player: Player)
	playerData:load(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
	playerData:release(player)
	beaconService:forget(player)
	net:forget(player)
end)

net:open()

-- Players can join before this script runs, most often in Studio.
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
