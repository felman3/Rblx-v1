local FakeRoblox = require("./support/fakeRoblox")

local function setUp(contract)
	local server = FakeRoblox.newServer()
	local Validate = server.require("shared/Lib/Validate")
	local now = { value = 0 }
	local net = server.require("server/Net/ServerNet").new({
		contract = contract or {
			Buy = {
				direction = "toServer",
				args = { Validate.oneOf({ "hat" }), Validate.integer(1, 10) },
				limit = { capacity = 3, refillPerSecond = 1 },
			},
			Notice = { direction = "toClient" },
			Sparkle = { direction = "toClient", unreliable = true },
		},
		clock = function()
			return now.value
		end,
	})
	return server, net, now
end

return function(test, expect)
	test("well-formed messages reach the handler", function()
		local server, net = setUp()
		local seen
		net:on("Buy", function(player, item, count)
			seen = { player.UserId, item, count }
		end)
		net:open()
		server.fire(server.addPlayer(7), "Buy", "hat", 2)
		expect.equal(seen, { 7, "hat", 2 })
		server.crash()
	end)

	test("hostile arguments never reach the handler", function()
		local server, net, now = setUp()
		local calls = 0
		net:on("Buy", function()
			calls += 1
		end)
		net:open()
		local player = server.addPlayer(7)
		local attacks = {
			{ "crown", 1 },
			{ "hat", 0 / 0 },
			{ "hat", math.huge },
			{ "hat", -5 },
			{ "hat", 1.5 },
			{ "hat" },
			{},
			{ "hat", 1, "extra" },
			{ { "hat" }, 1 },
		}
		for index, args in attacks do
			now.value = index * 10
			server.fire(player, "Buy", table.unpack(args))
		end
		expect.equal(calls, 0)
		expect.equal(net:rejections(player), #attacks)
		server.crash()
	end)

	test("floods are cut off without flooding the log", function()
		local server, net, now = setUp()
		local calls = 0
		net:on("Buy", function()
			calls += 1
		end)
		net:open()
		local player = server.addPlayer(7)
		for _ = 1, 1000 do
			server.fire(player, "Buy", "hat", 1)
		end
		expect.equal(calls, 3)
		expect.ok(#server.warnings <= 10, `{#server.warnings} log lines`)
		now.value = 1
		server.fire(player, "Buy", "hat", 1)
		expect.equal(calls, 4, "the player recovers after waiting")
		server.crash()
	end)

	test("a failing handler does not stop later messages", function()
		local server, net = setUp()
		local calls = 0
		net:on("Buy", function()
			calls += 1
			error("boom")
		end)
		net:open()
		local player = server.addPlayer(7)
		server.fire(player, "Buy", "hat", 1)
		server.fire(player, "Buy", "hat", 1)
		expect.equal(calls, 2)
		expect.ok(server.warnings[1]:find("boom", 1, true) ~= nil)
		server.crash()
	end)

	test("names outside the contract are programming errors", function()
		local server, net = setUp()
		expect.fails(function()
			net:on("Notice", function() end)
		end, "not a message to the server")
		expect.fails(function()
			net:sendAll("Buy")
		end, "not a message to clients")
		server.crash()
	end)

	test("unreliable messages use the unreliable remote class", function()
		local server, net = setUp()
		net:open()
		local remotes = server.service("ReplicatedStorage").Remotes
		expect.equal(remotes.Sparkle.ClassName, "UnreliableRemoteEvent")
		expect.equal(remotes.Notice.ClassName, "RemoteEvent")
		server.crash()
	end)
end
