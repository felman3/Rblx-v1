--[[
	Runs a real multiplayer test: one server and several clients.

	Run with execute_luau, datamodel_type "Edit", while no play test is running.
	Edit SERVER and CLIENT for the feature under test; the pair below checks the
	starter game's beacon. Returns JSON with one entry per check.

	The two temporary scripts are removed afterwards. They do nothing unless the
	test arguments name them, so a leftover copy could never act in a live game.
	Test windows take keyboard focus while they open: warn the user first.
]]

local PLAYERS = 2
local TIMEOUT = 200 -- seconds the server waits before it gives up

local SERVER = [==[
local Players = game:GetService("Players")
local StudioTestService = game:GetService("StudioTestService")
local args = StudioTestService:GetTestArgs()
if type(args) ~= "table" or args.id ~= "claude-multiplayer" then return end

local results = {}
local function eventually(name, seconds, condition)
	local deadline = os.clock() + seconds
	while not condition() and os.clock() < deadline do task.wait(0.1) end
	results[name] = condition() == true
	return results[name]
end

task.delay(args.timeout, function()
	results.timedOut = true
	StudioTestService:EndTest(results)
end)

-- Every window is a whole Studio: on a busy PC the last one joins after 20 seconds
-- or more. Without everyone here the other checks mean nothing, so stop.
local ready = eventually("everyone joined", 90, function()
	return #Players:GetPlayers() == args.players
end) and eventually("everyone loaded", 30, function()
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Embers") == nil or player.Character == nil then return false end
	end
	return #Players:GetPlayers() == args.players
end)
if not ready then
	StudioTestService:EndTest(results)
	return
end

-- One player alone adds 10 at a time. A bigger step can only come from a chorus.
local beacon = workspace:WaitForChild("Beacon")
local energy, biggestStep = beacon:GetAttribute("Energy"), 0
beacon:GetAttributeChangedSignal("Energy"):Connect(function()
	local now = beacon:GetAttribute("Energy")
	biggestStep = math.max(biggestStep, now - energy)
	energy = now
end)

for _, player in Players:GetPlayers() do
	player.Character:PivotTo(beacon:GetPivot() * CFrame.new(10, 3, 0))
end
workspace:SetAttribute("__TestFeed", true) -- tells the clients to begin

eventually("sparks from several players form a chorus", 20, function()
	return biggestStep > 10
end)
eventually("the beacon lights and pays everyone", 40, function()
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Embers") <= 0 then return false end
	end
	return beacon:GetAttribute("Level") >= 2
end)
StudioTestService:EndTest(results)
]==]

local CLIENT = [==[
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("FeedBeacon")
while not workspace:GetAttribute("__TestFeed") do task.wait(0.1) end
while workspace:GetAttribute("__TestFeed") do
	remote:FireServer()
	task.wait(2.1)
end
]==]

local StudioTestService = game:GetService("StudioTestService")

local serverScript = Instance.new("Script")
serverScript.Name = "__MultiplayerTestServer"
serverScript.Source = SERVER
serverScript.Parent = game:GetService("ServerScriptService")

local clientScript = Instance.new("LocalScript")
clientScript.Name = "__MultiplayerTestClient"
clientScript.Source = CLIENT
clientScript.Parent = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local ok, results = pcall(function()
	return StudioTestService:ExecuteMultiplayerTestAsync(PLAYERS, {
		id = "claude-multiplayer",
		players = PLAYERS,
		timeout = TIMEOUT,
	})
end)
serverScript:Destroy()
clientScript:Destroy()

return game:GetService("HttpService"):JSONEncode(if ok then results else { error = tostring(results) })
