--!strict
--[[
	Client entry point: builds the interface and connects it to the state the
	server publishes. Nothing here decides an outcome.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local BeaconView = require("./BeaconView")
local ClientNet = require("./Net/ClientNet")
local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Controls = require("./Controls")
local Hud = require("./Ui/Hud")
local Notices = require("./Ui/Notices")

local player = Players.LocalPlayer
local hud = Hud.new(player:WaitForChild("PlayerGui"))
local beacon = Workspace:WaitForChild("Beacon")

local function read(source: Instance, name: string): number
	local value = source:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function showBeacon()
	local energy, goal = read(beacon, "Energy"), read(beacon, "Goal")
	hud:setBeacon(read(beacon, "Level"), energy, goal)
	BeaconView.show(beacon, if goal > 0 then math.clamp(energy / goal, 0, 1) else 0)
end

local function showEmbers()
	hud:setEmbers(read(player, "Embers"))
end

beacon.AttributeChanged:Connect(showBeacon)
player:GetAttributeChangedSignal("Embers"):Connect(showEmbers)
showBeacon()
showEmbers()

ClientNet.on("Notice", function(code: string, details: Notices.Details)
	if code == "Sparked" then
		hud:coolDown(Config.Beacon.sparkCooldown)
	end
	local message = Notices.describe(code, details)
	if message ~= nil then
		hud:notify(message)
	end
end)

Controls.watchKeyHint(function(hint)
	hud:setKeyHint(hint)
end)

Controls.createSparkAction(hud.sparkButton).Pressed:Connect(function()
	ClientNet.send("FeedBeacon")
end)
