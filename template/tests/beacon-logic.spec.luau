local BeaconLogic = require("../src/shared/Logic/BeaconLogic")

local rules = {
	baseGoal = 100,
	goalGrowth = 1.5,
	maxGoal = 200,
	sparkEnergy = 10,
	sparkCooldown = 2,
	chorusWindow = 3,
	chorusBonusPerPlayer = 0.5,
	chorusMaxBonus = 1,
	decayPerSecond = 5,
	emberPool = 60,
	minimumReward = 5,
}

return function(test, expect)
	test("a lone spark adds the base energy", function()
		local state = BeaconLogic.create(rules)
		local result = BeaconLogic.feed(state, rules, 1, 0)
		expect.equal(result.accepted, true)
		expect.equal(result.chorus, 1)
		expect.equal(state.energy, 10)
	end)

	test("cooldown refuses early sparks and reports the wait", function()
		local state = BeaconLogic.create(rules)
		BeaconLogic.feed(state, rules, 1, 0)
		local early = BeaconLogic.feed(state, rules, 1, 1.5)
		expect.equal(early.accepted, false)
		expect.near(early.waitFor, 0.5)
		expect.equal(state.energy, 10)
		expect.equal(BeaconLogic.feed(state, rules, 1, 2).accepted, true)
	end)

	test("different players inside the window form a capped chorus", function()
		local state = BeaconLogic.create(rules)
		BeaconLogic.feed(state, rules, 1, 0)
		expect.equal(BeaconLogic.feed(state, rules, 2, 1).gained, 15)
		expect.equal(BeaconLogic.feed(state, rules, 3, 2).gained, 20)
		expect.equal(BeaconLogic.feed(state, rules, 4, 2).gained, 20, "bonus is capped")
	end)

	test("one player alone cannot build a chorus", function()
		local state = BeaconLogic.create(rules)
		BeaconLogic.feed(state, rules, 1, 0)
		expect.equal(BeaconLogic.feed(state, rules, 1, 2).chorus, 1)
	end)

	test("energy decays but never below zero", function()
		local state = BeaconLogic.create(rules)
		BeaconLogic.feed(state, rules, 1, 0)
		BeaconLogic.decay(state, rules, 1)
		expect.equal(state.energy, 5)
		BeaconLogic.decay(state, rules, 100)
		expect.equal(state.energy, 0)
	end)

	test("lighting the beacon pays contributors by share and raises the goal", function()
		local state = BeaconLogic.create(rules)
		state.energy = 90
		state.contributed = { [1] = 88, [2] = 2 }
		local result = BeaconLogic.feed(state, rules, 1, 0)
		expect.equal(result.rewards, { [1] = 58, [2] = 5 })
		expect.equal(state.level, 2)
		expect.equal(state.goal, 150)
		expect.equal(state.energy, 0)
		expect.equal(state.contributed, {})
	end)

	test("the goal stops growing at its maximum", function()
		expect.equal(BeaconLogic.goalFor(rules, 1), 100)
		expect.equal(BeaconLogic.goalFor(rules, 50), 200)
	end)
end
