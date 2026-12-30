local FakeRoblox = require("./support/fakeRoblox")
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local GRANTED = roblox.Enum.ProductPurchaseDecision.PurchaseGranted
local LATER = roblox.Enum.ProductPurchaseDecision.NotProcessedYet

local products = {
	[10] = {
		name = "Pouch",
		grant = function(data)
			data.embers += 500
		end,
	},
	[11] = {
		name = "Broken",
		grant = function(data)
			data.embers += 500
			error("bad product")
		end,
	},
}

local function boot(cloud)
	local server = FakeRoblox.newServer({ cloud = cloud })
	local data = server.require("server/Data/PlayerData").new({ retrySeconds = 0.2 })
	return server, data, server.require("server/Monetization/Receipts").new(data, products)
end

local function receipt(id, product)
	return { PurchaseId = id, PlayerId = 1, ProductId = product or 10 }
end

local function saved(cloud)
	return cloud.stores.PlayerData.User_1.data.Data
end

return function(test, expect)
	test("a purchase is granted only once it is stored", function()
		local cloud = FakeRoblox.newCloud()
		local server, data, process = boot(cloud)
		data:load(server.addPlayer(1))
		expect.equal(process(receipt("a")), GRANTED)
		expect.equal(saved(cloud).embers, 500)
		expect.equal(saved(cloud).purchases, { "a" })
		server.crash()
	end)

	test("a repeated receipt is confirmed but not granted twice", function()
		local cloud = FakeRoblox.newCloud()
		local server, data, process = boot(cloud)
		local player = server.addPlayer(1)
		data:load(player)
		process(receipt("a"))
		expect.equal(process(receipt("a")), GRANTED)
		expect.equal(data:read(player).embers, 500)
		expect.equal(process(receipt("b")), GRANTED)
		expect.equal(data:read(player).embers, 1000)
		server.crash()
	end)

	test("a receipt repeated on another server is not granted twice", function()
		local cloud = FakeRoblox.newCloud()
		local server, data, process = boot(cloud)
		local player = server.addPlayer(1)
		data:load(player)
		process(receipt("a"))
		data:release(player)
		task.wait(0.1)
		server.crash()

		local later, laterData, laterProcess = boot(cloud)
		local again = later.addPlayer(1)
		laterData:load(again)
		expect.equal(laterProcess(receipt("a")), GRANTED)
		expect.equal(laterData:read(again).embers, 500)
		later.crash()
	end)

	test("while saving fails the purchase stays open, then succeeds", function()
		local cloud = FakeRoblox.newCloud()
		local server, data, process = boot(cloud)
		data:load(server.addPlayer(1))
		cloud.failing = true
		local decision
		task.spawn(function()
			decision = process(receipt("a"))
		end)
		task.wait(0.5)
		expect.equal(decision, nil, "no answer before the save is confirmed")
		cloud.failing = false
		expect.eventually(function()
			return decision ~= nil
		end, "a decision after recovery", 15)
		expect.equal(decision, GRANTED)
		expect.equal(saved(cloud).embers, 500)
		server.crash()
	end)

	test("a product that errors gives nothing and stays open", function()
		local server, data, process = boot(FakeRoblox.newCloud())
		local player = server.addPlayer(1)
		data:load(player)
		expect.equal(process(receipt("x", 11)), LATER)
		expect.equal(data:read(player).embers, 0)
		expect.equal(data:read(player).purchases, {})
		server.crash()
	end)

	test("unknown products and absent players stay open", function()
		local server, _, process = boot(FakeRoblox.newCloud())
		expect.equal(process(receipt("a", 999)), LATER)
		expect.equal(process(receipt("a")), LATER)
		server.crash()
	end)
end
