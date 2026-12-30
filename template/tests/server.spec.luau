--[[
	Starts the real server script, with real players joining, playing, cheating
	and leaving. Catches wiring mistakes the smaller tests cannot see.
]]

local FakeRoblox = require("./support/fakeRoblox")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local function boot(cloud)
	local server = FakeRoblox.newServer({ cloud = cloud })
	local beacon = server.instance("Model", {
		Name = "Beacon",
		CFrame = roblox.CFrame.new(0, 5, 0),
		Parent = server.service("Workspace"),
	})
	server.require("server/Main")
	return server, beacon
end

local function join(server, expect, userId, position)
	local player = server.addPlayer(userId, position)
	expect.eventually(function()
		return player:GetAttribute("Embers") ~= nil
	end, "data loads")
	return player
end

local function codes(server, player)
	local list = {}
	for _, args in server.received(player, "Notice") do
		table.insert(list, args[1])
	end
	return list
end

return function(test, expect)
	test("a spark near the beacon raises its energy", function()
		local server, beacon = boot()
		local player = join(server, expect, 1)
		expect.equal(beacon:GetAttribute("Goal"), 100)
		server.fire(player, "FeedBeacon")
		expect.equal(beacon:GetAttribute("Energy"), 10)
		expect.equal(codes(server, player), { "Sparked" })
		server.crash()
	end)

	test("cheats fail: too far, too fast, extra arguments", function()
		local server, beacon = boot()
		local far = join(server, expect, 1, roblox.Vector3.new(500, 0, 0))
		server.fire(far, "FeedBeacon")
		expect.equal(beacon:GetAttribute("Energy"), 0)
		expect.equal(codes(server, far), { "TooFar" })

		local fast = join(server, expect, 2)
		for _ = 1, 50 do
			server.fire(fast, "FeedBeacon")
		end
		expect.equal(beacon:GetAttribute("Energy"), 10, "only the first counts")

		local forger = join(server, expect, 3)
		server.fire(forger, "FeedBeacon", 1e9)
		expect.equal(beacon:GetAttribute("Energy"), 10)
		server.crash()
	end)

	test("players without loaded data or a character are ignored", function()
		local cloud = FakeRoblox.newCloud()
		cloud.held = true
		local server, beacon = boot(cloud)
		local loading = server.addPlayer(1)
		server.fire(loading, "FeedBeacon")
		expect.equal(beacon:GetAttribute("Energy"), 0)
		cloud.held = false
		local ghost = join(server, expect, 2)
		ghost.Character = nil
		server.fire(ghost, "FeedBeacon")
		expect.equal(beacon:GetAttribute("Energy"), 0)
		server.crash()
	end)

	test("lighting the beacon together pays everyone and is saved", function()
		local cloud = FakeRoblox.newCloud()
		local server, beacon = boot(cloud)
		local players = {}
		for userId = 1, 5 do
			table.insert(players, join(server, expect, userId))
		end
		for _, player in players do
			server.fire(player, "FeedBeacon")
		end
		expect.equal(beacon:GetAttribute("Level"), 2)
		for _, player in players do
			expect.ok(player:GetAttribute("Embers") >= 5, `{player.Name} was paid`)
		end
		local owed = players[1]:GetAttribute("Embers")
		server.removePlayer(players[1])
		expect.eventually(function()
			return cloud.stores.PlayerData.User_1.data.Data.embers == owed
		end, "embers saved on leaving")
		server.crash()
	end)

	test("energy drains over time", function()
		local server, beacon = boot()
		local player = join(server, expect, 1)
		server.fire(player, "FeedBeacon")
		task.wait(1.6)
		expect.ok(beacon:GetAttribute("Energy") < 10, "some energy drained")
		server.crash()
	end)

	test("purchases are connected and refuse unknown products", function()
		local server = boot()
		join(server, expect, 1)
		local decision = server.service("MarketplaceService").ProcessReceipt({
			PurchaseId = "a",
			PlayerId = 1,
			ProductId = 1,
		})
		expect.equal(decision, roblox.Enum.ProductPurchaseDecision.NotProcessedYet)
		server.crash()
	end)

	test("a clean run logs no warnings", function()
		local server = boot()
		local player = join(server, expect, 1)
		server.fire(player, "FeedBeacon")
		server.removePlayer(player)
		task.wait(0.2)
		expect.equal(server.warnings, {})
		server.crash()
	end)
end
