--!nocheck
--[[
	Plays an economy before it is built, and works out the true cost of odds.

		lune run tools/simulate-economy run economy.luau [days]
		lune run tools/simulate-economy odds 0.01 [pity]

	`run` needs a file that returns the design; see tools/examples/economy.luau.
	It simulates each kind of player minute by minute, buying whatever pays back
	soonest, and reports when things happen and where nothing happens.

	`odds` tells you how many tries a drop really takes, including for the
	unlucky. `pity` is the try on which the drop is guaranteed.
]]

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")

local Simulation = {}

--- Chance of having succeeded within each number of tries, as a list.
function Simulation.odds(chance, pity)
	assert(chance > 0 and chance <= 1, "the chance must be above 0 and at most 1")
	assert(pity == nil or (pity >= 1 and pity % 1 == 0), "pity must be a whole number of tries")
	local failed, expected, tries = 1, 0, 0
	local percentiles = {}
	while failed > 1e-9 and tries < 10 ^ 7 do
		tries += 1
		local now = if pity ~= nil and tries >= pity then 1 else chance
		expected += tries * failed * now
		failed *= 1 - now
		for _, share in { 0.5, 0.9, 0.99 } do
			if percentiles[share] == nil and 1 - failed >= share - 1e-12 then
				percentiles[share] = tries
			end
		end
	end
	return {
		average = expected,
		median = percentiles[0.5],
		unlucky = percentiles[0.9],
		veryUnlucky = percentiles[0.99],
		trueRate = 1 / expected,
	}
end

--- Plays `design` as `player` for `days`. Returns purchases and gaps, in play minutes.
function Simulation.play(design, player, days)
	local state = { balance = 0, earned = 0, minutes = 0, levels = {} }
	local log, totalMinutes = {}, player.minutesPerDay * days

	local function costOf(purchase)
		local level = state.levels[purchase.id] or 0
		if level >= (purchase.maxLevel or 1) then
			return nil
		end
		return if type(purchase.cost) == "function" then purchase.cost(level) else purchase.cost
	end

	-- Buy what repays itself soonest. Items that add no income come after those that do.
	local function best()
		local choice, choiceScore = nil, math.huge
		local before = design.income(state.levels, player)
		for _, purchase in design.purchases do
			local cost = costOf(purchase)
			if cost ~= nil then
				local trial = table.clone(state.levels)
				trial[purchase.id] = (trial[purchase.id] or 0) + 1
				local gain = design.income(trial, player) - before
				local score = if gain > 0 then cost / gain else 1e6 + cost
				if score < choiceScore then
					choice, choiceScore = purchase, score
				end
			end
		end
		return choice
	end

	local target = best()
	for minute = 1, totalMinutes do
		local income = design.income(state.levels, player)
		if (minute - 1) % player.minutesPerDay == 0 then
			income += if design.dailyBonus then design.dailyBonus else 0
		end
		state.balance += income
		state.earned += income
		state.minutes = minute
		while target ~= nil and state.balance >= costOf(target) do
			local cost = costOf(target)
			state.balance -= cost
			state.levels[target.id] = (state.levels[target.id] or 0) + 1
			table.insert(
				log,
				{ minute = minute, id = target.id, level = state.levels[target.id], cost = cost }
			)
			target = best()
		end
	end

	local longest, from = 0, 0
	local previous = 0
	for _, entry in log do
		if entry.minute - previous > longest then
			longest, from = entry.minute - previous, previous
		end
		previous = entry.minute
	end
	return {
		log = log,
		earned = state.earned,
		balance = state.balance,
		longestGap = longest,
		longestGapFrom = from,
		finishedAt = if target == nil then previous else nil,
	}
end

local function clock(minutes)
	return if minutes < 120 then `{minutes} min` else string.format("%.1f h", minutes / 60)
end

local command = process.args[1]
if command == "odds" then
	local chance, pity = tonumber(process.args[2]), tonumber(process.args[3])
	if chance == nil then
		print("Give a chance between 0 and 1, for example: odds 0.01 90")
		process.exit(1)
	end
	local result = Simulation.odds(chance, pity)
	print(
		`Listed chance {string.format("%.3g", chance * 100)}%{if pity
			then `, guaranteed on try {pity}`
			else ""}`
	)
	print(`  average          {string.format("%.1f", result.average)} tries`)
	print(`  half have it by  {result.median}`)
	print(`  1 in 10 need     more than {result.unlucky - 1}`)
	print(`  1 in 100 need    more than {result.veryUnlucky - 1}`)
	print(`  true rate        {string.format("%.3g", result.trueRate * 100)}%`)
	if not pity then
		print("  There is no upper limit without a guarantee.")
	end
elseif command == "run" then
	local path, days = process.args[2], tonumber(process.args[3]) or 14
	if path == nil or not fs.isFile(path) then
		print("Give the file that describes the economy, for example: run tools/examples/economy.luau")
		process.exit(1)
	end
	local design = luau.load(fs.readFile(path), { debugName = path })()
	for _, player in design.players do
		local result = Simulation.play(design, player, days)
		print(`\n{player.name}: {player.minutesPerDay} min a day for {days} days`)
		for index, entry in result.log do
			if index <= 5 or index == #result.log or index % math.max(1, #result.log // 8) == 0 then
				local day = (entry.minute - 1) // player.minutesPerDay + 1
				print(
					`  {string.format("%8s", clock(entry.minute))}  day {day}  {entry.id} {entry.level}  ({math.floor(
						entry.cost
					)})`
				)
			end
		end
		print(
			`  {#result.log} purchases. Longest wait: {clock(result.longestGap)}, starting at {clock(
				result.longestGapFrom
			)}.`
		)
		if result.finishedAt then
			print(
				`  Runs out of things to buy at {clock(result.finishedAt)}, holding {math.floor(
					result.balance
				)}.`
			)
		end
	end
elseif command ~= nil then
	print("Use one of: run, odds. See the top of tools/simulate-economy.luau.")
	process.exit(1)
end

return Simulation
