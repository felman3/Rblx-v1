local FakeRoblox = require("./support/fakeRoblox")
local task = require("@lune/task")

local function boot(cloud, options)
	options = options or {}
	options.cloud = cloud
	local server = FakeRoblox.newServer(options)
	local store = server.require("server/Vendor/ProfileStore")
	-- Same logic, shorter waits.
	store.SetConstant("FIRST_LOAD_REPEAT", 0.1)
	store.SetConstant("LOAD_REPEAT_PERIOD", 0.1)
	store.SetConstant("SESSION_STEAL", 0.5)
	return server,
		server.require("server/Data/PlayerData").new({
			loadSeconds = options.loadSeconds,
			retrySeconds = 0.2,
		})
end

local function savedData(cloud, userId)
	local entry = cloud.stores.PlayerData and cloud.stores.PlayerData[`User_{userId}`]
	return entry and entry.data.Data
end

return function(test, expect)
	test("a new player starts from the template and progress survives a rejoin", function()
		local cloud = FakeRoblox.newCloud()
		local server, data = boot(cloud)
		local player = server.addPlayer(1)
		expect.equal(data:load(player), true)
		expect.equal(data:read(player).embers, 0)
		data:transact(player, function(draft)
			draft.embers += 25
		end)
		data:release(player)
		expect.eventually(function()
			return savedData(cloud, 1).embers == 25
		end, "saved on release")
		server.crash()

		local later, laterData = boot(cloud)
		local again = later.addPlayer(1)
		laterData:load(again)
		expect.equal(laterData:read(again).embers, 25)
		later.crash()
	end)

	test("a failed change leaves the data untouched", function()
		local server, data = boot(FakeRoblox.newCloud())
		local player = server.addPlayer(1)
		data:load(player)
		local ok, message = data:transact(player, function(draft)
			draft.embers = 999
			error("ran out of stock")
		end)
		expect.equal(ok, false)
		expect.ok(message:find("ran out of stock", 1, true) ~= nil)
		expect.equal(data:read(player).embers, 0)
		server.crash()
	end)

	test("a change that yields is refused", function()
		local server, data = boot(FakeRoblox.newCloud())
		local player = server.addPlayer(1)
		data:load(player)
		local ok, message = data:transact(player, function(draft)
			draft.embers = 5
			coroutine.yield()
		end)
		expect.equal(ok, false)
		expect.ok(message:find("must not yield", 1, true) ~= nil)
		expect.equal(data:read(player).embers, 0)
		server.crash()
	end)

	test("shutting the server down saves everyone", function()
		local cloud = FakeRoblox.newCloud()
		cloud.latency = 0.05
		local server, data = boot(cloud)
		for userId = 1, 5 do
			local player = server.addPlayer(userId)
			data:load(player)
			data:transact(player, function(draft)
				draft.embers = userId * 10
			end)
		end
		task.wait() -- lets ProfileStore register its shutdown callback
		server.shutDown()
		for userId = 1, 5 do
			expect.equal(savedData(cloud, userId).embers, userId * 10)
		end
	end)

	test("two servers never own the same save at once", function()
		local cloud = FakeRoblox.newCloud()
		local first, firstData = boot(cloud)
		local second, secondData = boot(cloud)
		local here = first.addPlayer(1)
		firstData:load(here)
		firstData:transact(here, function(draft)
			draft.embers = 40
		end)

		local there = second.addPlayer(1)
		expect.equal(secondData:load(there), true)
		expect.equal(secondData:read(there).embers, 40, "the newer server sees the latest save")
		expect.equal(firstData:read(here), nil, "the older server has let go")
		expect.ok(here.Kicked ~= false, "the older session ends")
		first.crash()
		second.crash()
	end)

	test("a crashed server's lock is taken over without losing the last save", function()
		local cloud = FakeRoblox.newCloud()
		local server, data = boot(cloud)
		local player = server.addPlayer(1)
		data:load(player)
		data:transact(player, function(draft)
			draft.embers = 12
		end)
		expect.equal(
			data:saveUntil(player, function(saved)
				return saved.embers == 12
			end),
			true
		)
		server.crash()
		cloud.topics = {} -- a dead server no longer listens

		local later, laterData = boot(cloud)
		local again = later.addPlayer(1)
		expect.equal(laterData:load(again), true)
		expect.equal(laterData:read(again).embers, 12)
		later.crash()
	end)

	test("during an outage the player is removed, never given blank data", function()
		local cloud = FakeRoblox.newCloud()
		local seed, seedData = boot(cloud)
		local player = seed.addPlayer(1)
		seedData:load(player)
		seedData:transact(player, function(draft)
			draft.embers = 77
		end)
		seedData:release(player)
		expect.eventually(function()
			return savedData(cloud, 1).embers == 77
		end)
		seed.crash()

		cloud.failing = true
		local server, data = boot(cloud, { loadSeconds = 0.5 })
		local visitor = server.addPlayer(1)
		expect.equal(data:load(visitor), false)
		expect.ok(visitor.Kicked ~= false, "told to rejoin")
		expect.equal(savedData(cloud, 1).embers, 77, "the save is untouched")
		server.crash()
	end)

	test("a player who leaves while loading is not kept", function()
		local cloud = FakeRoblox.newCloud()
		cloud.held = true
		local server, data = boot(cloud)
		local player = server.addPlayer(1)
		local result
		task.spawn(function()
			result = data:load(player)
		end)
		server.removePlayer(player)
		cloud.held = false
		expect.eventually(function()
			return result ~= nil
		end, "loading ends")
		expect.equal(result, false)
		expect.equal(data:read(player), nil)
		server.crash()
	end)

	test("old saves migrate step by step and newer saves are refused", function()
		local server = FakeRoblox.newServer()
		local Schema = server.require("server/Data/Schema")
		local steps = {
			[1] = function(data)
				data.embers = data.coins
				data.coins = nil
			end,
			[2] = function(data)
				data.beaconsLit = 0
			end,
		}
		local old = { version = 1, coins = 30 }
		Schema.migrate(old, steps, 3)
		expect.equal(old, { version = 3, embers = 30, beaconsLit = 0 })
		expect.fails(function()
			Schema.migrate({ version = 99 })
		end, "only knows version")
		server.crash()
	end)

	test("Studio play tests never touch the live store", function()
		local cloud = FakeRoblox.newCloud()
		local server, data = boot(cloud, { studio = true })
		local player = server.addPlayer(1)
		data:load(player)
		data:transact(player, function(draft)
			draft.embers = 1000
		end)
		data:release(player)
		task.wait(0.2)
		expect.equal(cloud.stores.PlayerData or {}, {})
		server.crash()
	end)
end
